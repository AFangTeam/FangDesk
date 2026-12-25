import AppKit
import Darwin

/// The journal is separate from a visual profile. Switching widgets cannot undo a Finder move.
struct EntryStamp: Codable, Equatable {
  let device: Int64, node: UInt64, bytes: Int64, seconds: Int, fraction: Int
  // v2 stamps for files and owned bins stay byte-compatible. Only movable folders carry a birth date.
  var folderBirth: [Int]?
  var isFolder: Bool { folderBirth != nil }
  func matches(_ url: URL) -> Bool { EntryStamp(url, directory: isFolder, movingFolder: isFolder) == self }
  init?(_ url: URL, directory: Bool = false, movingFolder: Bool = false) {
    var s = stat()
    guard lstat(url.path, &s) == 0 else { return nil }
    let mode = s.st_mode & S_IFMT
    guard directory ? mode == S_IFDIR : (mode == S_IFREG && s.st_nlink == 1) else { return nil }
    if (!directory || movingFolder)
      && (s.st_flags
        & UInt32(
          UF_IMMUTABLE | UF_APPEND | UF_HIDDEN | SF_IMMUTABLE | SF_APPEND | SF_DATALESS | SF_RESTRICTED
            | SF_NOUNLINK | UF_DATAVAULT)) != 0
    {
      return nil
    }
    if movingFolder {
      guard directory else { return nil }
      folderBirth = [s.st_birthtimespec.tv_sec, s.st_birthtimespec.tv_nsec]
    }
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
  var isFolder: Bool { stamp.isFolder }
  var kind: String { (name as NSString).pathExtension.lowercased() }
  var projectSource: Bool {
    [
      "fcpxml", "aaf", "mxf", "braw", "r3d", "prproj", "aep", "drp", "drt", "logicx", "blend", "psd",
      "sketch", "indd", "ai", "dng", "cr3", "arw", "nef",
    ].contains(kind)
  }
  var possibleAsset: Bool {
    isFolder || projectSource
      || [
        "mov", "m4v", "mp4", "mkv", "avi", "aac", "mp3", "m4a", "wav", "aiff", "flac", "jpg", "jpeg", "heic",
        "png", "gif", "svg", "webp", "avif", "tif", "tiff", "obj", "stl", "step", "3mf", "stp",
      ].contains(kind)
  }
}
struct DeskList {
  let files: [MoveItem]
  let excluded: Int
  var folders: Int { files.filter(\.isFolder).count }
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
      return identity.matches(desktop.appendingPathComponent(name))
    }.sorted()
  }
}
struct MoveLog: Codable {
  var schema = 3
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
  var adaptive = false
  var categoryNames = [String: String]()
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
    guard (3...5).contains(specs.count), Set(specs.map { $0.name.lowercased() }).count == specs.count,
      specs.allSatisfy({ Self.safe($0.name) }), let stamp = EntryStamp(desktop, directory: true),
      FD.isFolder(storage)
    else { throw SetupIssue(L10n.text("桌面或分类目录不可用，没有继续整理。")) }
    return stamp
  }
  /// Choose unused labels before the viewer sees a plan. Never adopt pre-existing folders.
  /// An active journal always wins over a later visual profile, including during recovery.
  func resolved() throws -> Organizer {
    let root = try rootID()
    if Self.exists(ledger) {
      let log = try JSONDecoder().decode(MoveLog.self, from: FD.read(ledger, maxBytes: 8 * 1024 * 1024))
      guard [2, 3].contains(log.schema), log.desktop == root, (3...5).contains(log.categories.count),
        log.categories.map(\.name) == log.names, log.categories.allSatisfy({ $0.shortcut == nil })
      else { throw SetupIssue(L10n.text("原整理记录与当前桌面不一致。请检查后再继续。")) }
      let engine = Organizer(desktop: desktop, storage: storage, specs: log.categories)
      try engine.validate(log, recovery: true)
      return engine
    }
    if adaptive {
      return try Organizer(desktop: desktop, storage: storage, specs: suggested()).resolved()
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
      guard found else { throw SetupIssue(L10n.text("找不到可用的分类名称。请检查桌面权限或重名项目。")) }
    }
    return Organizer(desktop: desktop, storage: storage, specs: result)
  }
  func candidate(_ url: URL) -> EntryStamp? {
    let n = url.lastPathComponent
    guard Self.safe(n),
      ![
        "download", "partial", "icloud", "crdownload", "filepart", "part", "tmp", "app", "alias", "dmg", "pkg",
        "command", "sh", "zsh", "p12", "pem", "keychain-db", "keychain", "lock", "exe", "pkgpart",
        "p8", "pfx", "mobileprovision", "cer", "crt", "kdbx", "ovpn", "keyfile", "torrent", "opdownload",
        "bundle", "framework", "plugin", "photolibrary", "photoslibrary", "fcpbundle", "sparsebundle",
        "xcodeproj", "xcworkspace", "rtfd", "backupbundle", "appdownload", "appex", "kext", "wdgt",
      ].contains(url.pathExtension.lowercased()),
      let stamp = EntryStamp(url) ?? EntryStamp(url, directory: true, movingFolder: true),
      stamp.device == EntryStamp(desktop, directory: true)?.device,
      let meta = try? url.resourceValues(forKeys: [
        .isRegularFileKey, .isDirectoryKey, .isAliasFileKey, .isHiddenKey, .isExecutableKey,
        .isUbiquitousItemKey,
        .ubiquitousItemDownloadingStatusKey, .isPackageKey, .isSymbolicLinkKey, .isVolumeKey,
      ]),
      meta.isAliasFile != true, meta.isHidden != true, meta.isPackage != true, meta.isSymbolicLink != true,
      meta.isVolume != true,
      meta.isUbiquitousItem != true || meta.ubiquitousItemDownloadingStatus == .current
    else { return nil }
    if stamp.isFolder {
      // A directory's POSIX execute bit means traversal. A regular executable is still protected.
      guard meta.isDirectory == true,
        !storage.standardizedFileURL.path.hasPrefix(url.standardizedFileURL.path + "/")
      else { return nil }
    } else if meta.isRegularFile != true || meta.isExecutable == true {
      return nil
    }
    return stamp
  }

  // Only top-level entries. Validate by identity as well as label. Never wrap a category in itself.
  func remaining() throws -> [URL] {
    let log = try saved()
    let urls = try fm.contentsOfDirectory(
      at: desktop, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
    guard let log else { return urls }
    return urls.filter { url in
      guard let index = log.names.firstIndex(of: url.lastPathComponent), log.directories.indices.contains(index)
      else { return true }
      return EntryStamp(url, directory: true) != log.directories[index]
    }
  }
  func leftovers(reviewed: [MoveItem], selected: [MoveItem]) throws -> [String] {
    let choices = Set(selected.map(\.name))
    let shown = Set(reviewed.map(\.name))
    let left = try remaining().sorted {
      $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending
    }
    var details = left.prefix(50).map { url -> String in
      let n = url.lastPathComponent
      let reason: String
      if candidate(url) == nil {
        reason = L10n.text("受保护或不可用")
      } else if choices.contains(n) {
        reason = L10n.text("同名、已变化或被占用")
      } else if shown.contains(n) {
        reason = L10n.text("已取消勾选")
      } else {
        reason = L10n.text("待下次整理")
      }
      return reason + "　" + (Self.safe(n) ? n : L10n.text("特殊名称项目"))
    }
    if left.count > 50 { details.append(L10n.text("另有 %1$@ 项，请在访达查看。", String(describing: left.count - 50))) }
    return details
  }
  func preview() throws -> DeskList {
    _ = try rootID()
    let urls = try remaining()
    var list = [MoveItem]()
    var budget = 48
    for url in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
      if let stamp = candidate(url) {
        let n = url.lastPathComponent
        let hint = category(url, stamp: stamp, budget: &budget)
        list.append(MoveItem(name: n, bin: bucket(for: n, directory: stamp.isFolder, hint: hint), stamp: stamp))
      }
    }
    list.sort {
      if $0.isFolder != $1.isFolder { return $0.isFolder }
      return $0.bin == $1.bin ? $0.name.localizedStandardCompare($1.name) == .orderedAscending : $0.bin < $1.bin
    }
    return DeskList(files: list, excluded: urls.count - list.count)
  }
  func validate(_ log: MoveLog, recovery: Bool = false) throws {
    let root = try rootID()
    guard [2, 3].contains(log.schema), UUID(uuidString: log.run)?.uuidString == log.run, root == log.desktop,
      log.names == specs.map({ $0.name }), log.categories == specs, log.directories.count <= specs.count,
      log.retired.allSatisfy({ log.directories.indices.contains($0) }),
      Set(log.retired).count == log.retired.count,
      log.moved.allSatisfy({
        Self.safe($0.name) && !log.names.contains($0.name) && log.directories.indices.contains($0.bin)
          && !log.retired.contains($0.bin)
      })
    else { throw SetupIssue(L10n.text("整理记录与这组目录不一致。已保留原件。")) }
    if !recovery {
      guard log.retired.isEmpty else { throw SetupIssue(L10n.text("上次有部分文件未还原，请先完成还原。")) }
      for (i, id) in log.directories.enumerated() {
        guard EntryStamp(folders[i], directory: true) == id else { throw SetupIssue(L10n.text("有分类目录已被替换或移动，请先检查。")) }
      }
    }
  }
  func saved(recovery: Bool = false) throws -> MoveLog? {
    if !Self.exists(ledger) { return nil }
    var log = try JSONDecoder().decode(MoveLog.self, from: FD.read(ledger, maxBytes: 8 * 1024 * 1024))
    try validate(log, recovery: recovery)
    if let move = log.pending {
      guard Self.safe(move.name), !log.names.contains(move.name), log.directories.indices.contains(move.bin),
        EntryStamp(folders[move.bin], directory: true) == log.directories[move.bin]
      else {
        throw SetupIssue(L10n.text("本次整理曾被打断，请检查分类目录。"))
      }
      let old = desktop.appendingPathComponent(move.name)
      let new = folders[move.bin].appendingPathComponent(move.name)
      if move.stamp.matches(new) && !move.stamp.matches(old) {
        if !log.moved.contains(move) { log.moved.append(move) }
      } else if move.stamp.matches(old) && !move.stamp.matches(new) {
        log.moved.removeAll { $0 == move }
      } else {
        // An edited pending file still belongs to the unresolved list. Never guess its new identity.
        if !log.moved.contains(move) { log.moved.append(move) }
        if !recovery { throw SetupIssue(L10n.text("上次整理被打断，文件有变化，已保留两处原状。")) }
      }
      log.pending = nil
    }
    return log
  }
  func save(_ log: MoveLog) throws {
    var snapshot = log
    // Old clients must not rewrite a journal containing whole directories as a file-only journal.
    snapshot.schema = 3
    let bytes = try JSONEncoder().encode(snapshot)
    guard bytes.count < 8 * 1024 * 1024 else { throw SetupIssue(L10n.text("整理记录已满。")) }
    try bytes.write(to: ledger, options: .atomic)
    _ = chmod(ledger.path, 0o600)
  }
  func lock<T>(_ body: () throws -> T) throws -> T {
    let file = open(storage.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard file >= 0 else { throw SetupIssue(L10n.text("整理记录不可用。")) }
    defer { close(file) }
    guard flock(file, LOCK_EX | LOCK_NB) == 0 else { throw SetupIssue(L10n.text("正在进行另一项整理。")) }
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
    guard !log.names.contains(where: { $0.localizedCaseInsensitiveCompare(file.name) == .orderedSame }),
      candidate(src) == file.stamp, !Self.exists(dst),
      !file.isFolder
        || !log.directories.contains(where: { $0.device == file.stamp.device && $0.node == file.stamp.node })
    else { return false }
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
      file.stamp.matches(src)
    else { return false }
    let from = reverse ? target : root
    let to = reverse ? root : target
    guard renameatx_np(from, file.name, to, file.name, UInt32(RENAME_EXCL)) == 0 else { return false }
    // Keep the pending journal intact if a provider or another process replaced a path during the rename.
    guard file.stamp.matches(dst), !file.stamp.matches(src),
      EntryStamp(desktop, directory: true) == log.desktop,
      EntryStamp(folders[file.bin], directory: true) == log.directories[file.bin]
    else { throw SetupIssue(L10n.text("移动后无法核实文件位置。已暂停后续操作，请按本机记录核对。")) }
    return true
  }
  func apply(_ selected: [MoveItem], positions: [String: DesktopPoint] = [:]) throws -> Int {
    try lock {
      let root = try rootID()
      var log = try saved() ?? MoveLog(desktop: root, names: specs.map { $0.name }, categories: specs)
      guard selected.count <= 2000 && Set(selected.map { $0.name }).count == selected.count else {
        throw SetupIssue(L10n.text("每次最多整理 2000 个不同的文件或文件夹。"))
      }
      if log.schema == 2 {
        log.schema = 3
        try save(log)
      }
      let remaining = Array(folders.dropFirst(log.directories.count))
      guard !remaining.contains(where: Self.exists) else { throw SetupIssue(L10n.text("桌面已有同名项目，请换一个分类名。已保留原文件。")) }
      for url in remaining {
        try fm.createDirectory(at: url, withIntermediateDirectories: false)
        guard let id = EntryStamp(url, directory: true) else { throw SetupIssue(L10n.text("请检查新建文件夹。")) }
        log.directories.append(id)
        try save(log)
      }
      var count = 0
      for file in selected {
        guard Self.safe(file.name), !log.names.contains(file.name), log.directories.indices.contains(file.bin),
          !log.moved.contains(file),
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
  /// Preview the exact parents that would move. Never enumerate the user's nested work.
  func recoveryPreview() throws -> [String] {
    guard let log = try saved(recovery: true) else { return [] }
    var folders = [String]()
    var conflicts = [String]()
    for item in log.moved {
      let source = self.folders[item.bin].appendingPathComponent(item.name)
      let destination = desktop.appendingPathComponent(item.name)
      let label = log.names[item.bin] + " / " + item.name
      if Self.exists(destination) {
        conflicts.append(L10n.text("同名，保留两边　") + label)
      } else if EntryStamp(self.folders[item.bin], directory: true) != log.directories[item.bin]
        || !item.stamp.matches(source)
      {
        conflicts.append(L10n.text("位置或内容有变，保留　") + label)
      } else if item.isFolder {
        folders.append(L10n.text("整夹移回（含新增内容）　") + label)
      }
    }
    return conflicts + folders
  }
  func undo() throws -> RecoveryResult {
    try lock {
      guard var log = try saved(recovery: true) else { throw SetupIssue(L10n.text("没有本机的整理记录可撤回。")) }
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
      guard FD.isFolder(archive) else { throw SetupIssue(L10n.text("恢复存放目录不可用。")) }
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
          why = L10n.text("原分类目录已移动或被替换")
        } else if Self.exists(desktop.appendingPathComponent(file.name)) {
          why = L10n.text("桌面已有同名项目")
        } else if !file.stamp.matches(url) {
          why = L10n.text("项目已变化、移动或不可用")
        } else {
          why = L10n.text("文件被占用或暂不可移动")
        }
        result.details.append("\(log.names[bin]) / \(file.name)　·　\(why)")
      }
      for index in log.directories.indices
      where !log.retired.contains(index) && !log.moved.contains(where: { $0.bin == index }) {
        result.details.append(L10n.text("%1$@　·　有新增内容或无法核实，已保留目录", String(describing: log.names[index])))
      }
      result.left = log.moved.count
      result.foldersLeft = log.directories.count - log.retired.count
      if result.left == 0 && result.foldersLeft == 0 {
        let target = archive.appendingPathComponent("Complete.json")
        guard renamex_np(ledger.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
          throw SetupIssue(L10n.text("文件已归位，请核对本机整理记录。"))
        }
      }
      return result
    }
  }
}
