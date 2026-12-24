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
  var kind: String { (name as NSString).pathExtension.lowercased() }
  var projectSource: Bool {
    [
      "fcpxml", "aaf", "mxf", "braw", "r3d", "prproj", "aep", "drp", "drt", "logicx", "blend", "psd",
      "sketch", "indd", "ai", "dng", "cr3", "arw", "nef",
    ].contains(kind)
  }
  var possibleAsset: Bool {
    projectSource
      || [
        "mov", "m4v", "mp4", "mkv", "avi", "aac", "mp3", "m4a", "wav", "aiff", "flac", "jpg", "jpeg", "heic",
        "png", "gif", "svg", "webp", "avif", "tif", "tiff", "obj", "stl", "step", "3mf", "stp",
      ].contains(kind)
  }
}
struct DeskList {
  let files: [MoveItem]
  let excluded: Int
}
struct DesktopPoint: Codable, Equatable {
  let x: Int, y: Int
  init(_ p: Pt) {
    x = Int(p.x.rounded())
    y = Int(p.y.rounded())
  }
  var point: Pt { Pt(x: x, y: y) }
}
struct RecoveryResult {
  var restored = 0
  var left = 0
  var retired = 0
  var foldersLeft = 0
  var details = [String]()
  var originals = [String: DesktopPoint]()
  var identities = [String: EntryStamp]()
  func eligibleNames(on desktop: URL) -> [String] {
    originals.keys.filter { name in
      guard Organizer.safe(name), let identity = identities[name] else { return false }
      return EntryStamp(desktop.appendingPathComponent(name)) == identity
    }.sorted()
  }
}
struct MoveLog: Codable {
  var schema = 2
  var run = UUID().uuidString
  let desktop: EntryStamp
  let names: [String]
  var directories: [EntryStamp] = []
  var moved: [MoveItem] = []
  var pending: MoveItem?
  var positions = [String: DesktopPoint]()
  var categories: [FolderSpec] = []
  var retired = [Int]()
}
struct Organizer {
  let desktop: URL, storage: URL
  let specs: [FolderSpec]
  var ledger: URL { storage.appendingPathComponent("Organizer-v2.json") }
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
  /// Choose unused labels before the viewer sees a plan. Never adopt pre-existing folders.
  /// An active journal always wins over a later visual profile, including during recovery.
  func resolved() throws -> Organizer {
    let root = try rootID()
    if Self.exists(ledger) {
      let log = try JSONDecoder().decode(MoveLog.self, from: FD.read(ledger, maxBytes: 8 * 1024 * 1024))
      guard log.schema == 2, log.desktop == root, log.categories.count == 4,
        log.categories.map(\.name) == log.names, log.categories.allSatisfy({ $0.shortcut == nil })
      else { throw SetupIssue("原整理记录与当前桌面不一致。请检查后再继续。") }
      let engine = Organizer(desktop: desktop, storage: storage, specs: log.categories)
      try engine.validate(log, recovery: true)
      return engine
    }
    var used = Set<String>()
    var result = specs
    for i in result.indices {
      let base = specs[i].name
      var found = false
      for n in 1...1000 {
        let suffix = n == 1 ? "" : " \(n)"
        let label = String(base.prefix(16 - suffix.count)) + suffix
        let key = label.precomposedStringWithCanonicalMapping.lowercased()
        if !used.contains(key) && !Self.exists(desktop.appendingPathComponent(label)) {
          result[i].name = label
          used.insert(key)
          found = true
          break
        }
      }
      guard found else { throw SetupIssue("找不到可用的分类名称。请检查桌面权限或重名项目。") }
    }
    return Organizer(desktop: desktop, storage: storage, specs: result)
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
        "p8", "pfx", "mobileprovision", "cer", "crt", "kdbx", "ovpn", "keyfile", "torrent", "opdownload",
      ].contains(url.pathExtension.lowercased()),
      let stamp = EntryStamp(url),
      !n.hasPrefix("~$"), !n.hasSuffix(".download"), !n.hasSuffix(".icloud"),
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
  func validate(_ log: MoveLog, recovery: Bool = false) throws {
    let root = try rootID()
    guard log.schema == 2, UUID(uuidString: log.run)?.uuidString == log.run, root == log.desktop,
      log.names == specs.map({ $0.name }), log.categories == specs, log.directories.count <= 4,
      log.retired.allSatisfy({ log.directories.indices.contains($0) }),
      Set(log.retired).count == log.retired.count,
      log.moved.allSatisfy({
        Self.safe($0.name) && log.directories.indices.contains($0.bin) && !log.retired.contains($0.bin)
      })
    else { throw SetupIssue("整理记录与这组目录不一致。已保留原件。") }
    if !recovery {
      guard log.retired.isEmpty else { throw SetupIssue("上次有部分文件未还原，请先完成还原。") }
      for (i, id) in log.directories.enumerated() {
        guard EntryStamp(folders[i], directory: true) == id else { throw SetupIssue("有分类目录已被替换或移动，请先检查。") }
      }
    }
  }
  func saved(recovery: Bool = false) throws -> MoveLog? {
    if !Self.exists(ledger) { return nil }
    var log = try JSONDecoder().decode(MoveLog.self, from: FD.read(ledger, maxBytes: 8 * 1024 * 1024))
    try validate(log, recovery: recovery)
    if let move = log.pending {
      guard Self.safe(move.name), log.directories.indices.contains(move.bin),
        EntryStamp(folders[move.bin], directory: true) == log.directories[move.bin]
      else {
        throw SetupIssue("本次整理曾被打断，请检查分类目录。")
      }
      let old = desktop.appendingPathComponent(move.name)
      let new = folders[move.bin].appendingPathComponent(move.name)
      if EntryStamp(new) == move.stamp && EntryStamp(old) != move.stamp {
        if !log.moved.contains(move) { log.moved.append(move) }
      } else if EntryStamp(old) == move.stamp && EntryStamp(new) != move.stamp {
        log.moved.removeAll { $0 == move }
      } else {
        // An edited pending file still belongs to the unresolved list. Never guess its new identity.
        if !log.moved.contains(move) { log.moved.append(move) }
        if !recovery { throw SetupIssue("上次整理被打断，文件有变化，已保留两处原状。") }
      }
      log.pending = nil
    }
    return log
  }
  func save(_ log: MoveLog) throws {
    let bytes = try JSONEncoder().encode(log)
    guard bytes.count < 8 * 1024 * 1024 else { throw SetupIssue("整理记录已满。") }
    try bytes.write(to: ledger, options: .atomic)
    _ = chmod(ledger.path, 0o600)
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
    try validate(log, recovery: reverse)
    guard Self.safe(file.name), log.directories.indices.contains(file.bin),
      EntryStamp(folders[file.bin], directory: true) == log.directories[file.bin]
    else { return false }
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
    let root = open(desktop.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard root >= 0 else { return false }
    defer { close(root) }
    let target = openat(root, log.names[file.bin], O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard target >= 0 else { return false }
    defer { close(target) }
    func same(_ fd: Int32, _ id: EntryStamp) -> Bool {
      var info = stat()
      return fstat(fd, &info) == 0 && id.device == Int64(info.st_dev) && id.node == UInt64(info.st_ino)
    }
    guard same(root, log.desktop), same(target, log.directories[file.bin]), same(input, file.stamp),
      EntryStamp(src) == file.stamp
    else { return false }
    let from = reverse ? target : root
    let to = reverse ? root : target
    guard renameatx_np(from, file.name, to, file.name, UInt32(RENAME_EXCL)) == 0 else { return false }
    // Keep the pending journal intact if a provider or another process replaced a path during the rename.
    guard EntryStamp(dst) == file.stamp, EntryStamp(src) != file.stamp,
      EntryStamp(desktop, directory: true) == log.desktop,
      EntryStamp(folders[file.bin], directory: true) == log.directories[file.bin]
    else { throw SetupIssue("移动后无法核实文件位置。已暂停后续操作，请按本机记录核对。") }
    return true
  }
  func apply(_ selected: [MoveItem], positions: [String: DesktopPoint] = [:]) throws -> Int {
    try lock {
      let root = try rootID()
      var log = try saved() ?? MoveLog(desktop: root, names: specs.map { $0.name }, categories: specs)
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
        guard !log.moved.contains(where: { $0.name == file.name }) else { continue }
        log.positions[file.name] = positions[file.name]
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
  /// Move only our original, otherwise empty directories into local recovery storage.
  /// Neither a user file nor a pre-existing directory is ever deleted.
  private func retire(_ i: Int, log: MoveLog, archive: URL) throws -> Bool {
    let original = folders[i]
    let destination = archive.appendingPathComponent("Folder-\(i)")
    let id = log.directories[i]
    if EntryStamp(destination, directory: true) == id { return true }
    guard EntryStamp(original, directory: true) == id, !Self.exists(destination),
      let contents = try? fm.contentsOfDirectory(atPath: original.path),
      contents.allSatisfy({ $0 == "Icon\r" || $0 == ".DS_Store" }),
      EntryStamp(original, directory: true) == id
    else { return false }
    return renamex_np(original.path, destination.path, UInt32(RENAME_EXCL)) == 0
  }
  func undo() throws -> RecoveryResult {
    try lock {
      guard var log = try saved(recovery: true) else { throw SetupIssue("没有本机的整理记录可撤回。") }
      var result = RecoveryResult()
      for file in Array(log.moved.reversed()) {
        log.pending = file
        try save(log)
        if try move(file, log, reverse: true) {
          log.moved.removeAll { $0 == file }
          if let pt = log.positions.removeValue(forKey: file.name) {
            result.originals[file.name] = pt
            result.identities[file.name] = file.stamp
          }
          result.restored += 1
        }
        log.pending = nil
        try save(log)
      }
      let archive = storage.appendingPathComponent("Recovered-" + log.run, isDirectory: true)
      if !Self.exists(archive) {
        try fm.createDirectory(
          at: archive, withIntermediateDirectories: false,
          attributes: [.posixPermissions: 0o700])
      }
      guard FD.isFolder(archive) else { throw SetupIssue("恢复存放目录不可用。") }
      for i in log.directories.indices
      where !log.retired.contains(i) && !log.moved.contains(where: { $0.bin == i }) {
        if try retire(i, log: log, archive: archive) {
          log.retired.append(i)
          result.retired += 1
          try save(log)
        }
      }
      for file in log.moved {
        let bin = file.bin
        let url = folders[bin].appendingPathComponent(file.name)
        let why: String
        if EntryStamp(folders[bin], directory: true) != log.directories[bin] {
          why = "原分类目录已移动或被替换"
        } else if Self.exists(desktop.appendingPathComponent(file.name)) {
          why = "桌面已有同名项目"
        } else if EntryStamp(url) != file.stamp {
          why = "文件已变化、移动或不可用"
        } else {
          why = "文件被占用或暂不可移动"
        }
        result.details.append("\(log.names[bin]) / \(file.name)　·　\(why)")
      }
      for index in log.directories.indices
      where !log.retired.contains(index) && !log.moved.contains(where: { $0.bin == index }) {
        result.details.append("\(log.names[index])　·　有新增内容或无法核实，已保留目录")
      }
      result.left = log.moved.count
      result.foldersLeft = log.directories.count - log.retired.count
      if result.left == 0 && result.foldersLeft == 0 {
        let target = archive.appendingPathComponent("Complete.json")
        guard renamex_np(ledger.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
          throw SetupIssue("文件已归位，请核对本机整理记录。")
        }
      }
      return result
    }
  }
}
