import AppKit
import Darwin

/// The journal is separate from a visual profile. Switching widgets cannot undo a Finder move.
struct EntryStamp: Codable, Equatable {
  let device: Int64, node: UInt64, bytes: Int64, seconds: Int, fraction: Int
  init?(_ url: URL, directory: Bool = false) {
    var s = stat()
    guard lstat(url.path, &s) == 0 else { return nil }
    let mode = s.st_mode & S_IFMT
    guard directory ? mode == S_IFDIR : (mode == S_IFREG && s.st_nlink == 1) else { return nil }
    if !directory && (s.st_flags & UInt32(UF_IMMUTABLE | UF_APPEND | UF_HIDDEN)) != 0 { return nil }
    device = Int64(s.st_dev)
    node = UInt64(s.st_ino)
    bytes = directory ? 0 : Int64(s.st_size)
    seconds = directory ? 0 : s.st_mtimespec.tv_sec
    fraction = directory ? 0 : s.st_mtimespec.tv_nsec
  }
}
struct MoveItem: Codable, Equatable {
  let name: String
  let bin: Int
  let stamp: EntryStamp
}
struct DeskList {
  let files: [MoveItem]
  let excluded: Int
}
struct MoveLog: Codable {
  var schema = 1
  let desktop: EntryStamp
  let names: [String]
  var directories: [EntryStamp] = []
  var moved: [MoveItem] = []
  var pending: MoveItem?
}
struct Organizer {
  let desktop: URL, storage: URL
  let specs: [FolderSpec]
  var ledger: URL { storage.appendingPathComponent("Organizer-v1.json") }
  var fm: FileManager { .default }
  var folders: [URL] { specs.map { desktop.appendingPathComponent($0.name, isDirectory: true) } }
  static func exists(_ url: URL) -> Bool {
    var s = stat()
    return lstat(url.path, &s) == 0 || errno != ENOENT
  }
  static func safe(_ n: String) -> Bool {
    !n.isEmpty && !n.hasPrefix(".") && !n.hasPrefix("~") && !n.hasSuffix("~")
      && n.rangeOfCharacter(
        from: CharacterSet(charactersIn: "/:").union(.controlCharacters).union(.illegalCharacters)) == nil
      && !n.unicodeScalars.contains(where: {
        (0x202a...0x202e).contains($0.value) || (0x2066...0x2069).contains($0.value)
      })
  }
  func rootID() throws -> EntryStamp {
    guard specs.count == 4, Set(specs.map { $0.name.lowercased() }).count == 4,
      specs.allSatisfy({ Self.safe($0.name) }), let stamp = EntryStamp(desktop, directory: true),
      FD.isFolder(storage)
    else { throw SetupIssue("桌面或分类目录不可用，没有继续整理。") }
    return stamp
  }
  func bucket(for name: String) -> Int {
    let suffix = (name as NSString).pathExtension.lowercased()
    for (i, rule) in specs.enumerated() {
      if rule.keywords?.contains(where: { name.localizedCaseInsensitiveContains($0) }) == true { return i }
    }
    for (i, rule) in specs.enumerated() {
      if rule.extensions?.contains(suffix) == true { return i }
    }
    if ["mov", "m4v", "mp4", "mxf", "mkv", "avi", "mp3", "aac", "m4a", "wav", "aiff", "flac", "braw", "fcpxml"]
      .contains(suffix)
    {
      return 0
    }
    if [
      "stl", "stp", "step", "obj", "3mf", "blend", "sketch", "psd", "ai", "swift", "py", "js", "tsx", "html",
      "css", "zip", "dwg",
    ].contains(suffix) {
      return 1
    }
    if ["png", "jpg", "jpeg", "heic", "gif", "svg", "tif", "tiff", "webp", "avif", "webloc", "dng", "cr3"]
      .contains(suffix)
    {
      return 2
    }
    return 3
  }
  func candidate(_ url: URL) -> EntryStamp? {
    let n = url.lastPathComponent
    guard Self.safe(n),
      ![
        "download", "partial", "icloud", "crdownload", "filepart", "part", "tmp", "app", "alias", "dmg", "pkg",
        "command", "sh", "zsh", "p12", "pem", "keychain-db", "keychain", "lock", "exe", "pkgpart",
      ].contains(url.pathExtension.lowercased()),
      let stamp = EntryStamp(url),
      let meta = try? url.resourceValues(forKeys: [
        .isRegularFileKey, .isAliasFileKey, .isHiddenKey, .isExecutableKey, .isUbiquitousItemKey,
        .ubiquitousItemDownloadingStatusKey, .isPackageKey, .isSymbolicLinkKey,
      ]),
      meta.isRegularFile == true, meta.isAliasFile != true, meta.isHidden != true, meta.isExecutable != true,
      meta.isPackage != true, meta.isSymbolicLink != true,
      meta.isUbiquitousItem != true || meta.ubiquitousItemDownloadingStatus == .current
    else { return nil }
    return stamp
  }
  func preview() throws -> DeskList {
    _ = try rootID()
    let urls = try fm.contentsOfDirectory(
      at: desktop, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
    var list = [MoveItem]()
    for url in urls {
      if let stamp = candidate(url) {
        let n = url.lastPathComponent
        list.append(MoveItem(name: n, bin: bucket(for: n), stamp: stamp))
      }
    }
    list.sort {
      $0.bin == $1.bin ? $0.name.localizedStandardCompare($1.name) == .orderedAscending : $0.bin < $1.bin
    }
    return DeskList(files: list, excluded: urls.count - list.count)
  }
  func validate(_ log: MoveLog) throws {
    let root = try rootID()
    guard log.schema == 1, root == log.desktop, log.names == specs.map({ $0.name }),
      log.directories.count <= 4,
      log.moved.allSatisfy({ Self.safe($0.name) && log.directories.indices.contains($0.bin) })
    else { throw SetupIssue("检测到其他整理记录。请先切回原来的配置核对，不会复用未知目录。") }
    for (i, id) in log.directories.enumerated() {
      guard EntryStamp(folders[i], directory: true) == id else { throw SetupIssue("有分类目录已被替换或移动，请先检查。") }
    }
  }
  func saved() throws -> MoveLog? {
    if !Self.exists(ledger) { return nil }
    var log = try JSONDecoder().decode(MoveLog.self, from: FD.read(ledger, maxBytes: 8 * 1024 * 1024))
    try validate(log)
    if let move = log.pending {
      guard Self.safe(move.name), log.directories.indices.contains(move.bin) else {
        throw SetupIssue("整理日志无效。")
      }
      let old = desktop.appendingPathComponent(move.name)
      let new = folders[move.bin].appendingPathComponent(move.name)
      if EntryStamp(new) == move.stamp && !Self.exists(old) {
        if !log.moved.contains(move) { log.moved.append(move) }
      } else if EntryStamp(old) == move.stamp && !Self.exists(new) {
        log.moved.removeAll { $0 == move }
      } else {
        throw SetupIssue("上次整理被打断，文件有变化，已保留两处原状。")
      }
      log.pending = nil
    }
    return log
  }
  func save(_ log: MoveLog) throws {
    let bytes = try JSONEncoder().encode(log)
    guard bytes.count < 8 * 1024 * 1024 else { throw SetupIssue("整理记录已满。") }
    try bytes.write(to: ledger, options: .atomic)
  }
  func lock<T>(_ body: () throws -> T) throws -> T {
    let file = open(storage.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard file >= 0 else { throw SetupIssue("整理记录不可用。") }
    defer { close(file) }
    guard flock(file, LOCK_EX | LOCK_NB) == 0 else { throw SetupIssue("正在进行另一项整理。") }
    defer { flock(file, LOCK_UN) }
    return try body()
  }
  /// A same-volume exclusive rename fails on collisions and never copies/deletes a file.
  func move(_ file: MoveItem, _ log: MoveLog, reverse: Bool) throws -> Bool {
    try validate(log)
    guard Self.safe(file.name), log.directories.indices.contains(file.bin) else { return false }
    let a = desktop.appendingPathComponent(file.name)
    let b = folders[file.bin].appendingPathComponent(file.name)
    let src = reverse ? b : a
    let dst = reverse ? a : b
    guard candidate(src) == file.stamp, !Self.exists(dst) else { return false }
    let input = open(src.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK)
    guard input >= 0 else { return false }
    defer { close(input) }
    guard flock(input, LOCK_EX | LOCK_NB) == 0 else { return false }
    defer { flock(input, LOCK_UN) }
    guard EntryStamp(src) == file.stamp else { return false }
    return renamex_np(src.path, dst.path, UInt32(RENAME_EXCL)) == 0
  }
  func apply(_ selected: [MoveItem]) throws -> Int {
    try lock {
      let root = try rootID()
      var log = try saved() ?? MoveLog(desktop: root, names: specs.map { $0.name })
      guard selected.count <= 2000 && Set(selected.map { $0.name }).count == selected.count else {
        throw SetupIssue("每次最多整理 2000 个不同的普通文件。")
      }
      let remaining = Array(folders.dropFirst(log.directories.count))
      guard !remaining.contains(where: Self.exists) else { throw SetupIssue("桌面已有同名项目，请换一个分类名。已保留原文件。") }
      for url in remaining {
        try fm.createDirectory(at: url, withIntermediateDirectories: false)
        guard let id = EntryStamp(url, directory: true) else { throw SetupIssue("请检查新建文件夹。") }
        log.directories.append(id)
        try save(log)
      }
      var count = 0
      for file in selected {
        guard Self.safe(file.name), log.directories.indices.contains(file.bin), !log.moved.contains(file),
          candidate(desktop.appendingPathComponent(file.name)) == file.stamp
        else { continue }
        log.pending = file
        try save(log)
        if try move(file, log, reverse: false) {
          log.moved.append(file)
          count += 1
        }
        log.pending = nil
        try save(log)
      }
      return count
    }
  }
  func undo() throws -> (restored: Int, left: Int) {
    try lock {
      guard var log = try saved() else { throw SetupIssue("没有本机的整理记录可撤回。") }
      var count = 0
      for file in Array(log.moved.reversed()) {
        log.pending = file
        try save(log)
        if try move(file, log, reverse: true) {
          log.moved.removeAll { $0 == file }
          count += 1
        }
        log.pending = nil
        try save(log)
      }
      // Leave directories and any newly added or edited contents untouched.
      return (count, log.moved.count)
    }
  }
}
