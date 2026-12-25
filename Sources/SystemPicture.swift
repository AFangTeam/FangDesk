import AppKit
import CryptoKit
import ImageIO

/// All picture URLs stay in the private support directory or the viewer's macOS preferences.
/// Only the primary display on the selected Space is addressed.
struct PictureState: Codable, Equatable {
  let file: URL
  let screen: UInt32
  var scaling: Int = Int(NSImageScaling.scaleProportionallyUpOrDown.rawValue)
  var clip = true
  // AppKit supplies a calibrated (Generic RGB) desktop fill. Avoid losing components in an sRGB round trip.
  var fill: [Double]?
  static func components(_ color: NSColor) -> [Double]? {
    guard let rgb = color.usingColorSpace(.genericRGB) else { return nil }
    return [rgb.redComponent, rgb.greenComponent, rgb.blueComponent, rgb.alphaComponent]
  }
  var background: NSColor? {
    guard let rgb = fill, rgb.count == 4, rgb.allSatisfy({ $0.isFinite }) else { return nil }
    return NSColor(colorSpace: .genericRGB, components: rgb.map { CGFloat($0) }, count: 4)
  }
  func sameOptions(_ other: PictureState) -> Bool {
    guard scaling == other.scaling, clip == other.clip else { return false }
    if let a = fill {
      guard let b = other.fill, a.count == b.count else { return false }
      return zip(a, b).allSatisfy { abs($0 - $1) <= 1.0 / 65535.0 }
    }
    return true
  }
  func sameFile(_ other: URL) -> Bool {
    file.standardizedFileURL.resolvingSymlinksInPath() == other.standardizedFileURL.resolvingSymlinksInPath()
  }
}

@MainActor struct SystemPicture {
  var current: () -> PictureState?
  var write: (PictureState) throws -> Void
  static var main: SystemPicture {
    let workspace = NSWorkspace.shared
    func number(_ screen: NSScreen) -> UInt32? {
      (screen.deviceDescription[.init("NSScreenNumber")] as? NSNumber)?.uint32Value
    }
    return SystemPicture(
      current: {
        guard let screen = NSScreen.screens.first, let key = number(screen),
          let url = workspace.desktopImageURL(for: screen), url.isFileURL,
          (url.host ?? "").isEmpty || url.host == "localhost"
        else { return nil }
        let options = workspace.desktopImageOptions(for: screen) ?? [:]
        var state = PictureState(file: url, screen: key)
        state.scaling = (options[.imageScaling] as? NSNumber)?.intValue ?? state.scaling
        state.clip = (options[.allowClipping] as? NSNumber)?.boolValue ?? false
        if let color = options[.fillColor] as? NSColor {
          guard let fill = PictureState.components(color) else { return nil }
          state.fill = fill
        }
        return state
      },
      write: { state in
        guard let screen = NSScreen.screens.first, number(screen) == state.screen else {
          throw SetupIssue(L10n.text("主显示器已经变化，请在原显示器上还原壁纸。"))
        }
        var options: [NSWorkspace.DesktopImageOptionKey: Any] = [
          .imageScaling: NSNumber(value: state.scaling), .allowClipping: NSNumber(value: state.clip),
        ]
        if let background = state.background { options[.fillColor] = background }
        try workspace.setDesktopImageURL(state.file, for: screen, options: options)
      })
  }
}

private struct PictureRecord: Codable {
  var id: UUID
  let original: PictureState
  let digest: String
  var target: URL
  var previous: URL?
}

@MainActor struct PictureChange {
  let storage: URL
  let system: SystemPicture
  var ledger: URL { storage.appendingPathComponent("SystemPicture.json") }
  private func folder(_ id: UUID) -> URL {
    storage.appendingPathComponent("Pictures-" + id.uuidString, isDirectory: true)
  }
  private func load() throws -> PictureRecord? {
    guard Organizer.exists(ledger) else { return nil }
    let log = try JSONDecoder().decode(PictureRecord.self, from: FD.read(ledger, maxBytes: 65536))
    let root = folder(log.id)
    guard FD.isFolder(root), log.original.file.isFileURL, log.target.isFileURL,
      [log.target, log.previous].compactMap({ $0 }).allSatisfy({
        $0.deletingLastPathComponent().standardizedFileURL.path == root.standardizedFileURL.path
      })
    else { throw SetupIssue(L10n.text("壁纸记录已变化，已保留当前画面。")) }
    return log
  }
  private func save(_ log: PictureRecord) throws {
    try JSONEncoder().encode(log).write(to: ledger, options: .atomic)
    _ = chmod(ledger.path, 0o600)
  }
  private func archive(_ log: PictureRecord) throws {
    let target = folder(log.id).appendingPathComponent("Restored.json")
    guard renamex_np(ledger.path, target.path, UInt32(RENAME_EXCL)) == 0 else {
      throw SetupIssue(L10n.text("壁纸已恢复，请核对本机恢复记录。"))
    }
  }
  private func picture(_ url: URL) throws -> (Data, String) {
    guard url.isFileURL, (url.host ?? "").isEmpty || url.host == "localhost",
      let meta = try? url.resourceValues(forKeys: [.isUbiquitousItemKey, .ubiquitousItemDownloadingStatusKey]),
      meta.isUbiquitousItem != true || meta.ubiquitousItemDownloadingStatus == .current,
      let data = try? FD.read(url, maxBytes: 96 * 1024 * 1024),
      let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) == 1,
      let type = CGImageSourceGetType(source) as String?,
      let ext = [
        "public.jpeg": "jpg", "public.png": "png", "public.heic": "heic", "public.tiff": "tiff",
        "org.webmproject.webp": "webp",
      ][type]
    else { throw SetupIssue(L10n.text("无法可靠还原原壁纸，已保留系统当前画面。")) }
    return (data, ext)
  }
  private func hash(_ bytes: Data) -> String {
    SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
  }
  private func match(_ target: URL, screen: UInt32) -> Bool {
    for round in 0..<15 {
      if let live = system.current(), live.screen == screen, live.sameFile(target) { return true }
      if round < 14 { Thread.sleep(forTimeInterval: 0.08) }
    }
    return false
  }
  func installed() -> Bool {
    guard let record = try? load(), let live = system.current() else { return false }
    return record.original.screen == live.screen && live.sameFile(record.target)
  }
  func matches(_ source: URL) -> Bool {
    guard let record = try? load(), installed(), let original = try? picture(source),
      let result = try? picture(record.target)
    else { return false }
    return hash(original.0) == hash(result.0)
  }

  /// Save a verified local copy of the original *before* making a single system write.
  /// The chosen picture remains outside the versioned app bundle after the app quits.
  func apply(_ source: URL) throws {
    guard FD.isFolder(storage), let live = system.current() else {
      throw SetupIssue(L10n.text("无法读取原壁纸，已保留系统当前画面。"))
    }
    let desired = try picture(source)
    let prior = try load()
    if let prior {
      guard live.screen == prior.original.screen,
        live.sameFile(prior.target) || prior.previous.map(live.sameFile) == true
      else {
        throw SetupIssue(L10n.text("壁纸或桌面已由你更改，已保留现状。"))
      }
      if matches(source) { return }
    }
    let id = prior?.id ?? UUID()
    let root = folder(id)
    let target = root.appendingPathComponent(UUID().uuidString + "." + desired.1)
    var log: PictureRecord
    if var existing = prior {
      existing.previous = live.file
      existing.target = target
      log = existing
    } else {
      let original = try picture(live.file)
      try FileManager.default.createDirectory(
        at: root, withIntermediateDirectories: false,
        attributes: [.posixPermissions: 0o700])
      let backup = root.appendingPathComponent("Original." + original.1)
      try original.0.write(to: backup, options: .withoutOverwriting)
      let digest = hash(original.0)
      guard hash(try picture(backup).0) == digest else { throw SetupIssue(L10n.text("无法验证原图备份，已保留壁纸。")) }
      log = PictureRecord(id: id, original: live, digest: digest, target: target)
    }
    try desired.0.write(to: target, options: .withoutOverwriting)
    guard let stillHere = system.current(), stillHere.screen == live.screen, stillHere.sameFile(live.file),
      hash(try picture(target).0) == hash(desired.0)
    else { throw SetupIssue(L10n.text("桌面在确认期间发生变化。")) }
    try save(log)
    do {
      try system.write(PictureState(file: target, screen: live.screen))
      guard match(target, screen: live.screen) else { throw SetupIssue(L10n.text("系统尚未确认新壁纸，请核对当前桌面。")) }
    } catch {
      if let now = system.current(), now.screen == live.screen, now.sameFile(live.file) {
        if let prior { try save(prior) } else { try archive(log) }
      }
      throw error
    }
    log.previous = nil
    try save(log)
  }

  @discardableResult func restore() throws -> Bool {
    guard let log = try load() else { return false }
    guard let live = system.current(), live.screen == log.original.screen else {
      throw SetupIssue(L10n.text("请在设置壁纸时的主显示器上还原。"))
    }
    if live.sameFile(log.original.file) {
      guard log.original.sameOptions(live) else { throw SetupIssue(L10n.text("原图已恢复，系统显示选项已变化，请核对。")) }
      try archive(log)
      return true
    }
    guard live.sameFile(log.target) || log.previous.map(live.sameFile) == true else {
      throw SetupIssue(L10n.text("当前壁纸已改变。为保留新选择，没有覆盖它。"))
    }
    var state = log.original
    if (try? hash(picture(state.file).0)) != log.digest {
      let dir = folder(log.id)
      guard
        let backup = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)
          .first(where: { $0.deletingPathExtension().lastPathComponent == "Original" }),
        hash(try picture(backup).0) == log.digest
      else { throw SetupIssue(L10n.text("无法核实原壁纸或备份。保留当前画面。")) }
      state = PictureState(
        file: backup, screen: state.screen, scaling: state.scaling, clip: state.clip, fill: state.fill)
    }
    try system.write(state)
    guard match(state.file, screen: state.screen) else { throw SetupIssue(L10n.text("系统尚未确认原壁纸。")) }
    guard let confirmed = system.current(), state.sameOptions(confirmed) else {
      throw SetupIssue(L10n.text("系统已切回原图，显示选项仍需核对。"))
    }
    try archive(log)
    return true
  }
}
