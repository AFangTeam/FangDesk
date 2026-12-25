import AppKit

/// Only the placement guide follows the viewer. Content panels belong to the
/// ordinary Space in which the viewer accepts placement. No global settings,
/// Accessibility automation, private Space identifiers or synthetic keystrokes.
@MainActor final class PlacementGuide: NSPanel {
  var place: (() -> Void)?
  var cancel: (() -> Void)?
  let heading = NSTextField(labelWithString: L10n.text("在一个新桌面上打开 FangDesk"))
  init(keep: Bool, readable: Bool, image: Bool = false, rearrange: ReflowProposal? = nil) {
    super.init(
      contentRect: Box(x: 0, y: 0, width: 474, height: rearrange == nil ? 258 : 391),
      styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    collectionBehavior =
      rearrange == nil ? [.canJoinAllSpaces, .stationary, .ignoresCycle] : [.stationary, .ignoresCycle]
    if rearrange != nil { heading.stringValue = L10n.text("先看建议，再调整原生小组件") }
    level = .floating
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    isOpaque = false
    isMovableByWindowBackground = true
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
    heading.frame = Box(x: 25, y: frame.height - 56, width: 425, height: 29)
    content.addSubview(heading)
    var lines = [
      L10n.text("按 ⌃ ↑ 打开调度中心，在主屏顶部点 ＋ 新建桌面。"),
      L10n.text("点进新建的普通桌面，看到这张卡后再继续。"),
      L10n.text("如果新桌面也显示原生小组件，FangDesk 会重新避让。"),
    ]
    if let proposal = rearrange {
      let diagram = ReflowView(proposal, frame: Box(x: 25, y: 185, width: 424, height: 140))
      content.addSubview(diagram)
      lines = [
        proposal.changed ? L10n.text("按编号移动原生组件，浅橙色标出了建议的新位置。") : L10n.text("现有组件可以留在原位，先保留它们。"),
        L10n.text("完成后会重新测量，只在空位补充需要的卡片。"),
      ]
    }
    for (i, line) in lines.enumerated() {
      let label = NSTextField(labelWithString: line)
      label.font = .systemFont(ofSize: 14, weight: i == 1 ? .medium : .regular)
      label.frame = Box(x: 25, y: (rearrange == nil ? 165 : 149) - 26 * i, width: 430, height: 22)
      content.addSubview(label)
    }
    let note =
      image
      ? L10n.text("使用你选择的图片。")
      : keep
        ? L10n.text("保留所选桌面的系统壁纸。") : L10n.text("确认后使用阿方山景。")
    let message = NSTextField(
      wrappingLabelWithString: rearrange == nil
        ? note + L10n.text("组件仅在选定桌面显示。访达文件在各桌面共享。")
        : L10n.text("请手动移动原生组件。授权 Agent 代移需单独同意，每次删除都要另行确认。FangDesk 只移动自己的组件。"))
    message.font = .systemFont(ofSize: 12)
    message.textColor = .secondaryLabelColor
    message.frame = Box(x: 25, y: 64, width: 425, height: 40)
    content.addSubview(message)
    for (title, x, w, act) in [
      (L10n.text("取消"), 23, 83, #selector(leave)),
      (rearrange == nil ? L10n.text("在此桌面打开") : L10n.text("已调整，开始融合"), 301, 150, #selector(confirm)),
    ] {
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
  func beginRearrangement(_ profile: Profile) {
    measureDesktop()
    let g = Guides.current
    beginPlacement(
      profile,
      rearrange: ReflowProposal(
        guide: g, map: deskMap,
        reserved: profile.plan.layout?.clearances(g.screen) ?? [],
        categories: profile.plan.autoFolders == true ? 5 : (profile.plan.folders?.count ?? 0)))
  }
  func beginPlacement(_ profile: Profile, rearrange: ReflowProposal? = nil) {
    waiting = profile
    let saved = UserDefaults(suiteName: profile.suite)?.string(forKey: "wallpaperChoice")
    let selected = saved.flatMap(WallpaperChoice.init(rawValue:)) ?? profile.plan.wallpaper
    let guide = PlacementGuide(
      keep: selected == .keep, readable: selected == .mountain || desktop.wallpaperReadable,
      image: selected == .image, rearrange: rearrange)
    let fullPlan = rearrange?.moves ?? []
    func receipt(_ state: String) {
      try? FD.write(
        [
          "version": FD.version, "profile": profile.id, "session": self.runtimeID,
          "pid": ProcessInfo.processInfo.processIdentifier, "timestamp": Int(Date().timeIntervalSince1970),
          "proposal": fullPlan, "status": state, "wallpaper": selected.rawValue, "visualReady": false,
          "onSelectedDesktop": false,
        ],
        to: profile.folder.appendingPathComponent("status.json"))
    }
    receipt(rearrange == nil ? "choose-desktop" : "rearrange")
    heartbeat = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
      MainActor.assumeIsolated { receipt(rearrange == nil ? "choose-desktop" : "rearrange") }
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
      // Initial choices already define the design. Later explicit style previews remain reversible.
      prefs.set(true, forKey: "styleAccepted")
      pollRequests()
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
    alert.messageText = L10n.text("FangDesk · 还没有完成配置")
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
      a.messageText = L10n.text("没能切回上一个方案")
      a.informativeText = L10n.text("原配置仍保留。退出后可让 Agent 用 activate 切回。")
      a.runModal()
    }
  }
  var obstacles: [Box] { plan.version == 2 ? protectedFrames : Place.readOther() }
  func spaceChanged() {
    guard ready else { return }
    updateMenu()
    if !desktop.onTarget {
      hour.pop.close()
      progress.pop.close()
      if !summit.finale { focus.retire(animated: false) }
      report()
      return
    }
    measureDesktop()
    let next = obstacles
    if pendingScreenRefresh || next != others {
      pendingScreenRefresh = false
      others = next
      refreshComposition(reset: true)
    }
    pollRequests()
    applyLayout()
    syncScene()
    report()
  }
}
