import AppKit
import UniformTypeIdentifiers

struct AppearanceState: Codable {
  var look: String
  var layout: Arrangement
  var flags: [String: Bool]
  var wall: WallpaperChoice
  static let keys = ["hideHTML"] + Item.allCases.flatMap { ["moved.\($0.rawValue)", "exclude.\($0.styleKey)"] }
}

@MainActor final class PreviewPanel: NSPanel {
  var decide: ((Bool) -> Void)?
  let text = NSTextField(labelWithString: "")
  let keep = NSButton(title: L10n.text("保留这套"), target: nil, action: nil)
  let back = NSButton(title: L10n.text("还原"), target: nil, action: nil)
  init(first: Bool) {
    super.init(
      contentRect: Box(x: 0, y: 0, width: 494, height: 58), styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    collectionBehavior = [.stationary, .ignoresCycle]
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hidesOnDeactivate = false
    level = .floating
    isMovableByWindowBackground = true
    let base = NSVisualEffectView(frame: Box(origin: .zero, size: frame.size))
    base.material = .popover
    base.state = .active
    base.wantsLayer = true
    base.layer?.cornerRadius = 19
    base.layer?.masksToBounds = true
    contentView = base
    text.stringValue = L10n.text("预览中 · 可直接告诉 Agent 想改哪里")
    text.font = .systemFont(ofSize: 13, weight: .medium)
    text.frame = Box(x: 19, y: 17, width: 264, height: 23)
    base.addSubview(text)
    back.title = first ? L10n.text("取消预览") : L10n.text("还原")
    back.frame = Box(x: 281, y: 11, width: 92, height: 34)
    back.target = self
    back.action = #selector(reject)
    keep.frame = Box(x: 370, y: 11, width: 112, height: 34)
    keep.bezelColor = .controlAccentColor
    keep.target = self
    keep.action = #selector(accept)
    for b in [back, keep] {
      b.bezelStyle = .rounded
      base.addSubview(b)
    }
    if let screen = NSScreen.screens.first?.visibleFrame {
      setFrameOrigin(Pt(x: screen.midX - frame.width / 2, y: screen.maxY - frame.height - 9))
    }
  }
  @objc func reject() { decide?(false) }
  @objc func accept() { decide?(true) }
  override func cancelOperation(_ sender: Any?) { reject() }
}

extension Mountain {
  var lookRoot: URL { FD.directory.appendingPathComponent("Looks", isDirectory: true) }
  var lookMarker: URL { FD.directory.appendingPathComponent("Look.json") }
  func storedLook() throws -> String {
    if !Organizer.exists(lookMarker) { return "base" }
    let data = try FD.read(lookMarker, maxBytes: 2048)
    guard let dict = try JSONSerialization.jsonObject(with: data) as? [String: String],
      let key = dict["current"]
    else { throw SetupIssue(L10n.text("主题索引无效。")) }
    return key
  }
  func readLook(_ key: String) throws -> Looks {
    if key == "base" { return try Looks.load(FD.directory, allowMissing: true) }
    guard UUID(uuidString: key)?.uuidString == key.uppercased(), FD.isFolder(lookRoot) else {
      throw SetupIssue(L10n.text("找不到这版主题。"))
    }
    return try Looks.load(lookRoot.appendingPathComponent(key))
  }
  func loadAppearance() throws {
    let current = try storedLook()
    Looks.current = try readLook(current)
    activeLook = current
  }
  var appearance: AppearanceState {
    AppearanceState(
      look: activeLook, layout: saved,
      flags: Dictionary(
        uniqueKeysWithValues: AppearanceState.keys.map {
          ($0, prefs.bool(forKey: $0))
        }), wall: plan.wallpaper)
  }
  var priorAppearance: AppearanceState? {
    guard let data = prefs.data(forKey: "previousAppearance") else { return nil }
    return try? JSONDecoder().decode(AppearanceState.self, from: data)
  }
  func restore(_ snapshot: AppearanceState, using looks: Looks) {
    Looks.current = looks
    activeLook = snapshot.look
    saved.spots = snapshot.layout.spots
    saved.align = snapshot.layout.align
    for key in AppearanceState.keys { prefs.set(snapshot.flags[key] == true, forKey: key) }
    // A style-only undo must never retarget the real system wallpaper.
    refreshComposition(reset: true)
    updateMenu()
  }
  func undoAppearance() {
    guard let previous = priorAppearance, previewPanel == nil else { return }
    do {
      let values = try readLook(previous.look)
      let last = try JSONEncoder().encode(appearance)
      try FD.write(["current": previous.look], to: lookMarker)
      prefs.set(last, forKey: "previousAppearance")
      restore(previous, using: values)
      record()
      report()
    } catch { styleError(error) }
  }
  func styleError(_ error: Error) {
    styleStatus = "rejected"
    report()
    let a = NSAlert()
    a.messageText = L10n.text("没有应用这次外观变更")
    a.informativeText = error.localizedDescription
    a.runModal()
  }
  func previewDesign() {
    guard previewPanel == nil else { return }
    let first = !prefs.bool(forKey: "styleAccepted")
    let panel = PreviewPanel(first: first)
    panel.decide = { [weak self] keep in self?.finishPreview(keep) }
    previewPanel = panel
    panel.orderFrontRegardless()
    updateMenu()
    report()
  }
  func finishPreview(_ keep: Bool) {
    guard let panel = previewPanel else { return }
    let first = !prefs.bool(forKey: "styleAccepted")
    do {
      if let before = previewState {
        if keep {
          let data = try JSONEncoder().encode(before)
          try FD.write(["current": activeLook], to: lookMarker)
          prefs.set(data, forKey: "previousAppearance")
        } else {
          let old = try readLook(before.look)
          restore(before, using: old)
        }
      }
      if let pending = previewID { prefs.set(pending, forKey: "seenLook") }
      previewID = nil
      previewState = nil
      panel.orderOut(nil)
      previewPanel = nil
      styleStatus = keep ? "accepted" : "reverted"
      if first && !keep {
        if let profile = FD.active { undoActivation(profile) }
        NSApp.terminate(nil)
        return
      }
      prefs.set(true, forKey: "styleAccepted")
      record()
      if first { configureFolderReview() }
      updateMenu()
      report()
    } catch { styleError(error) }
  }
  func previewLook(_ id: String, localEdit: Bool = false) throws {
    guard desktop.onTarget else { return }
    let candidate = try readLook(id)
    if previewState == nil { previewState = appearance }
    // Several menu edits and agent revisions can belong to one preview.
    // Remember only the last external request so reload cannot undo a local edit.
    if !localEdit { previewID = id }
    let previous = Looks.current.spec
    activeLook = id
    Looks.current = candidate
    for item in Item.allCases where item != .summit && !spot(item).pinned {
      let old = previous.widgets[item.styleKey]
      let style = candidate.spec.widgets[item.styleKey]
      if style?.size != old?.size {
        let ideal = start[item]!
        saved.spots[item.rawValue]?.width = ideal.width
        saved.spots[item.rawValue]?.banner = ideal.banner
      }
    }
    styleStatus = "preview"
    if previous.motif != candidate.spec.motif { refreshComposition(reset: true) }
    for tile in tiles.values { tile.inside.needsDisplay = true }
    previewDesign()
    applyLayout()
    updateMenu()
    report()
  }
  // An external agent writes one small atomic request per profile. Consume the
  // latest UUID on the existing clock tick even when the app is in the background.
  func requestID(_ named: String) throws -> String? {
    let file = FD.directory.appendingPathComponent(named)
    guard Organizer.exists(file) else { return nil }
    let value = String(decoding: try FD.read(file, maxBytes: 80), as: UTF8.self)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard UUID(uuidString: value)?.uuidString == value.uppercased() else { throw SetupIssue(L10n.text("更新请求编号有误。")) }
    return value
  }
  func pendingLook() throws -> String? {
    guard let value = try requestID("PendingLook") else { return nil }
    return value == previewID || value == prefs.string(forKey: "seenLook") ? nil : value
  }
  func pollRequests() {
    guard desktop.onTarget, !applyingDesktop, folderReview == nil, !restoreOnOpen else { return }
    if previewPanel == nil, let id = try? requestID("RestoreRequest"), id != prefs.string(forKey: "seenRestore")
    {
      prefs.set(id, forKey: "seenRestore")
      if opening {
        restoreOnOpen = true
      } else {
        reverseDesktop()
      }
      return
    }
    pollLayout()
    do {
      if let id = try pendingLook() {
        do { try previewLook(id) } catch {
          // A damaged request must not trigger a modal alert every second.
          prefs.set(id, forKey: "seenLook")
          throw error
        }
      }
    } catch {
      if styleStatus != "rejected" { styleError(error) }
    }
    if let id = try? requestID("ReloadCards"), id != cardReload {
      cardReload = id
      reloadCards()
    }
  }
  func revise(_ item: Item, style: StyleSpec?, newImage: URL? = nil, motif: Motif? = nil) {
    do {
      let fm = FileManager.default
      if !Organizer.exists(lookRoot) {
        try fm.createDirectory(at: lookRoot, withIntermediateDirectories: false)
      }
      guard FD.isFolder(lookRoot) else { throw SetupIssue(L10n.text("主题目录不可用。")) }
      let id = UUID().uuidString
      let dir = lookRoot.appendingPathComponent(id)
      let photos = dir.appendingPathComponent("Backgrounds")
      try fm.createDirectory(at: dir, withIntermediateDirectories: false)
      try fm.createDirectory(at: photos, withIntermediateDirectories: false)
      var spec = Looks.current.spec
      if item == .summit {
        guard let motif, Motif.publicSet.contains(motif) else { return }
        spec.motif = motif
      } else {
        spec.widgets[item.styleKey] = style
      }
      if let newImage {
        _ = try Looks.readImage(newImage)
        let file = "Photo-" + id + "." + newImage.pathExtension.lowercased()
        spec.widgets[item.styleKey]?.images = [file]
        try FD.read(newImage, maxBytes: 12 * 1024 * 1024).write(
          to: photos.appendingPathComponent(file), options: .atomic)
      }
      let data = try JSONEncoder().encode(spec)
      _ = try LookSpec.parse(data)
      for leaf in Set(spec.widgets.values.flatMap({ $0.images ?? [] })) where Looks.current.assets[leaf] != nil
      {
        guard let base = Looks.current.root else { throw SetupIssue(L10n.text("旧主题不可用。")) }
        let source = base.appendingPathComponent("Backgrounds")
        guard FD.isFolder(source) else { throw SetupIssue(L10n.text("背景图目录不可用。")) }
        try FD.read(source.appendingPathComponent(leaf), maxBytes: 12 * 1024 * 1024).write(
          to: photos.appendingPathComponent(leaf), options: .atomic)
      }
      try data.write(to: dir.appendingPathComponent("Theme.json"), options: .atomic)
      try previewLook(id, localEdit: true)
    } catch { styleError(error) }
  }
  func chooseImage(_ item: Item) {
    let dialog = NSOpenPanel()
    dialog.allowedContentTypes = [.png, .jpeg, .heic, .webP]
    dialog.allowsMultipleSelection = false
    dialog.canChooseDirectories = false
    dialog.prompt = L10n.text("预览背景")
    guard dialog.runModal() == .OK, let url = dialog.url else { return }
    revise(item, style: Looks.current.spec.widgets[item.styleKey] ?? StyleSpec(), newImage: url)
  }
}
