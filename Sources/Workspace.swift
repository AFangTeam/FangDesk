import AppKit

/// Only the placement guide follows the viewer. Content panels belong to the
/// ordinary Space in which the viewer accepts placement. No global settings,
/// Accessibility automation, private Space identifiers or synthetic keystrokes.
@MainActor final class PlacementGuide: NSPanel {
  var place: (() -> Void)?
  var cancel: (() -> Void)?
  let heading = NSTextField(labelWithString: "在一个新桌面上打开 FangDesk")
  init(keep: Bool, readable: Bool) {
    super.init(
      contentRect: Box(x: 0, y: 0, width: 474, height: 258), styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    level = .floating
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = true
    let content = NSVisualEffectView(frame: Box(origin: .zero, size: frame.size))
    content.material = .popover
    content.state = .active
    content.wantsLayer = true
    content.layer?.cornerRadius = 22
    content.layer?.masksToBounds = true
    contentView = content
    heading.font = .systemFont(ofSize: 20, weight: .semibold)
    heading.frame = Box(x: 25, y: 202, width: 425, height: 29)
    content.addSubview(heading)
    let lines = [
      "按 ⌃ ↑ 打开调度中心，在主屏顶部点 ＋ 新建桌面。",
      "点进新建的普通桌面，看到这张卡后再继续。",
      "也可以直接切到一个已有的空桌面。请避开全屏应用。",
    ]
    for (i, line) in lines.enumerated() {
      let label = NSTextField(labelWithString: line)
      label.font = .systemFont(ofSize: 14, weight: i == 1 ? .medium : .regular)
      label.frame = Box(x: 25, y: 165 - 26 * i, width: 430, height: 22)
      content.addSubview(label)
    }
    let note = keep ? (readable ? "沿用启动时的壁纸静帧。" : "壁纸无法读取，将预览纯色渐变。") : "使用阿方山景。"
    let message = NSTextField(wrappingLabelWithString: note + "原有图标和小组件仅被遮住，退出即恢复。")
    message.font = .systemFont(ofSize: 12)
    message.textColor = .secondaryLabelColor
    message.frame = Box(x: 25, y: 64, width: 425, height: 40)
    content.addSubview(message)
    for (title, x, w, act) in [("取消", 23, 83, #selector(leave)), ("在此桌面打开", 301, 150, #selector(confirm))] {
      let b = NSButton(title: title, target: self, action: act)
      b.bezelStyle = .rounded
      b.frame = Box(x: x, y: 17, width: w, height: 34)
      if x > 100 { b.bezelColor = .controlAccentColor }
      content.addSubview(b)
    }
    center()
  }
  @objc func confirm() {
    orderOut(nil)
    place?()
  }
  @objc func leave() {
    orderOut(nil)
    cancel?()
  }
}

extension Mountain {
  func beginPlacement(_ profile: Profile) {
    waiting = profile
    let saved = UserDefaults(suiteName: profile.suite)?.string(forKey: "wallpaperChoice")
    let selected = saved.flatMap(WallpaperChoice.init(rawValue:)) ?? profile.plan.wallpaper
    if selected == .keep { desktop.captureSource() }
    let guide = PlacementGuide(
      keep: selected == .keep, readable: selected == .mountain || desktop.wallpaperReadable)
    func receipt(_ state: String) {
      try? FD.write(
        [
          "version": FD.version, "profile": profile.id, "session": self.runtimeID,
          "pid": ProcessInfo.processInfo.processIdentifier, "timestamp": Int(Date().timeIntervalSince1970),
          "status": state, "wallpaper": selected.rawValue, "visualReady": false, "onSelectedDesktop": false,
        ],
        to: profile.folder.appendingPathComponent("status.json"))
    }
    receipt("choose-desktop")
    heartbeat = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
      MainActor.assumeIsolated { receipt("choose-desktop") }
    }
    placement = guide
    guide.cancel = { [weak self] in
      self?.heartbeat?.invalidate()
      receipt("cancelled")
      self?.waiting = nil
      self?.undoActivation(profile)
      NSApp.terminate(nil)
    }
    guide.place = { [weak self] in
      guard let self, self.waiting != nil else { return }
      self.heartbeat?.invalidate()
      self.waiting = nil
      self.placement = nil
      self.openProfile(profile)
    }
    guide.orderFrontRegardless()
  }
  func openProfile(_ profile: Profile) {
    opening = true
    do {
      let defaults = try profile.initialize()
      try launch(profile, defaults)
      if plan.mode == .classic || plan.version == 1 { prefs.set(true, forKey: "styleAccepted") }
      if !prefs.bool(forKey: "styleAccepted") { previewDesign() }
      do {
        if let id = try pendingLook() { try previewLook(id) }
      } catch { styleError(error) }
      if previewPanel == nil { configureFolderReview() }
      opening = false
      report()
    } catch {
      opening = false
      undoActivation(profile)
      showProblem(error)
    }
  }
  func showProblem(_ error: Error) {
    let alert = NSAlert()
    alert.messageText = "FangDesk · 还没有完成配置"
    alert.informativeText = error.localizedDescription
    NSApp.activate(ignoringOtherApps: true)
    alert.runModal()
    NSApp.terminate(nil)
  }
  /// Only a new, unaccepted launch may restore the previous active pointer.
  /// Keep the candidate and every progress file available for later use.
  func undoActivation(_ profile: Profile) {
    guard let prefs = UserDefaults(suiteName: profile.suite), !prefs.bool(forKey: "styleAccepted") else {
      return
    }
    do {
      try profile.revertPointer()
    } catch {
      let a = NSAlert()
      a.messageText = "没能切回上一个方案"
      a.informativeText = "原配置仍保留。退出后可让 Agent 用 activate 切回。"
      a.runModal()
    }
  }
  var obstacles: [Box] { plan.version == 2 ? [] : Place.readOther() }
  func spaceChanged() {
    guard ready else { return }
    updateMenu()
    if !desktop.onTarget {
      hour.pop.close()
      progress.pop.close()
      shelfPopover?.close()
      if !summit.finale { focus.retire(animated: false) }
      report()
      return
    }
    if pendingScreenRefresh {
      pendingScreenRefresh = false
      refreshComposition(reset: true)
    }
    if pendingReload {
      pendingReload = false
      reloadRequest()
    }
    applyLayout()
    syncScene()
    report()
  }
}
