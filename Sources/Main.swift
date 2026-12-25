import AppKit

@main @MainActor final class Mountain: NSObject, NSApplicationDelegate {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = Mountain()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
  let desktop = DesktopScene()
  var waiting: Profile?
  var placement: PlacementGuide?
  var pendingScreenRefresh = false
  var cardReload = ""
  var spaceObserver: NSObjectProtocol?
  var previewPanel: PreviewPanel?
  var previewState: AppearanceState?
  var previewID: String?
  var activeLook = "base"
  var styleStatus = "loaded"
  var nativeState = NativeState()
  var applyingDesktop = false
  var finderNames = [String]()
  var restoreOnOpen = false
  var plan = DeskPlan(version: 1, mode: .classic, wallpaper: .keep)
  var custom = [HTMLCard]()
  var cardFailures = 0
  var capacityIssues = 0
  var compacted = Set<Item>()
  var folderState = "off"
  var folderDetail = ""
  var folderReview: FolderReview?
  var heartbeat: Timer?
  var ready = false
  var opening = false
  let runtimeID = UUID().uuidString
  let picture = Picture(frame: Box(origin: .zero, size: Item.picture.base))
  let skyLayer = SkyLayer()
  let summit = Summit(frame: Box(origin: .zero, size: Item.summit.base))
  let months = Months(frame: Box(origin: .zero, size: Item.months.base))
  let wishes = Wishes(frame: Box(origin: .zero, size: Item.wishes.base))
  var tiles = [Item: Tile]()
  var supplements = Set<Item>()
  var loadingAlbum = false
  var albumRequest = 0
  var albumUnavailable = 0
  var everyday = [Item: EverydayCard]()
  var status: NSStatusItem!
  var saved = Arrangement()
  var others = [Box]()
  var deskMap = DesktopMap()
  #if FD_TEST
    var injectedMap = DesktopMap()
  #endif
  var policy = LayoutSpec()
  var layoutID = "base"
  var layoutState = "applied"
  var omittedHTML = [String]()
  var tentative: [Box]?
  var elapsed = 0
  var prefs = UserDefaults.standard
  let key = "tilesV11"
  var session = FocusSession()
  lazy var focus = FocusStage()
  func togglePeek() {
    guard session.running else { return }
    session.peeking.toggle()
    updateFocusStatus()
  }
  func showPlanner() {
    if session.presenting && focus.showing {
      let scene = focus.scene
      hour.edit(on: scene, area: scene.words.hit, current: session.title)
    } else {
      hour.edit()
    }
  }
  func syncScene() {
    let actual = summit.timing && !summit.demo
    session.sync(
      timing: actual, live: actual && summit.deadline != nil, task: hour.active?.text, defaults: prefs)
    if summit.focusLine != session.title {
      summit.focusLine = session.title
      summit.needsDisplay = true
    }
    let presenting = session.presenting || summit.finale
    if summit.sceneVisible != presenting {
      summit.sceneVisible = presenting
      summit.needsDisplay = true
    }
    if presenting && desktop.onTarget && tiles[.summit]?.isVisible == true && !spot(.summit).hidden,
      let screen = tiles[.summit]?.screen ?? NSScreen.screens.first
    {
      if !focus.showing || summit.finale {
        hour.pop.close()
        progress.pop.close()
      }
      focus.display(on: screen, session: session, summit: summit)
    } else if focus.showing {
      if hour.pop.isShown { hour.pop.close() }
      focus.retire()
    }
    skyLayer.update()
  }
  let progress = ProgressCard(frame: Box(origin: .zero, size: Item.progress.base))
  let hour = HourCard(frame: Box(origin: .zero, size: Item.hour.base))
  var beforeReset: Arrangement?
  var shelf: [Box] {
    plan.version == 2 ? desktop.shelfBoxes : Guides.current.shelf
  }
  var start: [Item: Spot] {
    let screen = NSScreen.screens.first?.frame.width ?? 1920
    let right = max(376, screen - 360)
    let short = (NSScreen.screens.first?.visibleFrame.height ?? 900) < 760
    let top = short ? max(46, (Place.screens.first?.minY ?? 30) + 7) : 70.0
    if plan.version == 2 {
      let guide = Guides.current
      let tools = plan.toolsToShow
      let full = tools == Set(["calendar", "hour", "photo", "year"])
      var arrangement: [Item: Spot] = [
        .wishes: Spot(x: guide.left, y: guide.top + (full ? 360 : 0), width: 344, hidden: !plan.showWishes),
        .months: Spot(
          x: guide.left, y: guide.top + (full ? 0 : 180), width: 344, hidden: !tools.contains("calendar")),
        .hour: Spot(
          x: full ? guide.left : guide.right, y: guide.top + (full ? 180 : 0), width: 344,
          hidden: !tools.contains("hour")),
        .progress: Spot(x: guide.right, y: guide.top, width: 344, hidden: !tools.contains("year")),
        .picture: Spot(
          x: guide.right, y: guide.top + (full ? 360 : 180), width: 344, hidden: !tools.contains("photo"),
          banner: true),
        .summit: Spot(x: Ridge.target.minX, y: Ridge.target.minY, width: 344, hidden: !plan.showSky),
      ]
      for (i, item) in Item.extras.enumerated() {
        arrangement[item] = Spot(
          x: i % 2 == 0 ? guide.left : guide.right, y: guide.top + CGFloat(i / 2) * 180, width: 344,
          hidden: !tools.contains(item.styleKey))
      }
      for item in Item.allCases {
        guard let size = Looks.current.spec.widgets[item.styleKey]?.size else { continue }
        arrangement[item]?.width = size.points.width
        arrangement[item]?.banner = size == .medium
      }
      return arrangement
    }
    var old: [Item: Spot] = [
      .picture: Spot(x: 16, y: top + 360, width: 344, banner: true),
      .hour: Spot(x: 16, y: top + 180, width: 344),
      .progress: Spot(x: right, y: top, width: 344),
      .months: Spot(x: 16, y: top, width: 344, hidden: short && plan.mode == .create),
      .wishes: Spot(x: short ? right : 16, y: top + (short ? 360 : 540), width: 344),
      .summit: Spot(x: Ridge.target.minX, y: Ridge.target.minY, width: 344),
    ]
    for i in Item.extras { old[i] = Spot(x: 16, y: top, width: 344, hidden: true) }
    return old
  }
  func record() {
    guard previewState == nil else { return }
    saved.page = picture.page
    if let encoded = try? JSONEncoder().encode(saved) { prefs.set(encoded, forKey: key) }
  }
  func spot(_ k: Item) -> Spot { saved.spots[k.rawValue] ?? start[k]! }
  func applyLayout() {
    guard tiles.count == Item.allCases.count, !ready || desktop.onTarget else { return }
    if plan.version == 2 {
      applyRails()
      return
    }
    var fixed = others
    var waiting = [Item]()
    var layout = [Item: Box]()
    let screens = Place.screens
    constrainClock()
    for kind in [Item.summit] + Item.allCases.filter({ $0 != .summit }) {
      let s = spot(kind)
      let tile = tiles[kind]!
      tile.locked = s.pinned
      if s.hidden {
        if tile.isVisible { tile.orderOut(nil) }
        continue
      }
      let box = s.rectangle(kind)
      if kind == .summit || (screens.contains(where: { $0.contains(box) }) && Place.fits(box, fixed, 0.5)) {
        fixed.append(box)
        layout[kind] = box
      } else {
        waiting.append(kind)
      }
    }
    var displaced = [Item]()
    for k in waiting {
      let t = tiles[k]!
      let last = t.frameOnDesk
      if t.isVisible && last.size == spot(k).rectangle(k).size && screens.contains(where: { $0.contains(last) })
        && Place.fits(last, fixed, 0.5)
      {
        layout[k] = last
        fixed.append(last)
      } else {
        displaced.append(k)
      }
    }
    for k in displaced {
      let r = Place.locate(spot(k).rectangle(k), fixed + shelf, limits: screens)
      layout[k] = r
      fixed.append(r)
    }
    for (k, r) in layout {
      let tile = tiles[k]!
      if tile.frameOnDesk != r || !tile.isVisible { tile.setBox(r) }
      if !tile.isVisible { tile.orderFrontRegardless() }
    }
    if spot(.summit).hidden {
      summit.eraseText()
      if summit.demo { summit.clear() }
    }
    if ready { reposition() }
  }
  func moved(_ kind: Item, _ rect: Box, _ snap: Bool) {
    if kind == .summit {
      applyLayout()
      return
    }
    var blocked = others + tiles.compactMap { (k, t) in k != kind && t.isVisible ? t.frameOnDesk : nil }
    if let field = skyLayer.frame { blocked.append(field) }
    let resizing = tiles[kind]?.frameOnDesk.size != rect.size
    let b = Place.locate(rect, resizing ? blocked + shelf : blocked, snap: saved.align && snap)
    if plan.version == 2 { prefs.set(true, forKey: "moved.\(kind.rawValue)") }
    var s = spot(kind)
    s.hidden = false
    s.x = b.minX
    s.y = b.minY
    s.width = b.width
    saved.spots[kind.rawValue] = s
    tiles[kind]?.setBox(b)
    if beforeReset != nil {
      beforeReset = nil
      updateMenu()
    }
    reposition()
    record()
  }
  func resize(_ kind: Item, _ width: Double, banner: Bool = false) {
    guard let box = tiles[kind]?.frameOnDesk else { return }
    saved.spots[kind.rawValue]?.banner = banner
    let n = Spot(x: box.minX, y: box.minY, width: width, banner: banner).rectangle(kind)
    moved(kind, n, false)
  }
  func visible(_ k: Item, _ visible: Bool) {
    var s = spot(k)
    s.hidden = !visible
    prefs.set(!visible, forKey: "exclude.\(k.styleKey)")
    saved.spots[k.rawValue] = s
    beforeReset = nil
    record()
    applyLayout()
    syncScene()
    updateMenu()
  }
  func showAll() {
    for k in Item.allCases {
      saved.spots[k.rawValue]?.hidden = false
      prefs.removeObject(forKey: "exclude.\(k.styleKey)")
    }
    record()
    applyLayout()
    updateMenu()
  }
  func resetPositions() {
    if let b = beforeReset {
      saved.spots = b.spots
      beforeReset = nil
    } else {
      beforeReset = saved
      prefs.removeObject(forKey: "manualPosition")
      for k in Item.allCases {
        var s = start[k]!
        s.hidden = spot(k).hidden
        s.pinned = spot(k).pinned
        if !s.pinned {
          saved.spots[k.rawValue] = s
          prefs.removeObject(forKey: "moved.\(k.rawValue)")
        }
      }
    }
    record()
    applyLayout()
    updateMenu()
  }
  func switchMonth(_ amount: Int) {
    months.now = Date()
    months.offset = amount == 0 ? 0 : max(-1200, min(1200, months.offset + amount))
    months.needsDisplay = true
  }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    if !ready {
      placement?.orderFrontRegardless()
      return true
    }
    if plan.version == 1 && !tiles.values.contains(where: { $0.isVisible }) {
      showAll()
    } else {
      status.button?.performClick(nil)
    }
    return true
  }
  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    applyingDesktop || folderReview != nil ? .terminateCancel : .terminateNow
  }
  func applicationWillTerminate(_ note: Notification) {
    if ready {
      if let old = previewState, let look = try? readLook(old.look) {
        restore(old, using: look)
        previewState = nil
      }
      if let id = previewID { prefs.set(id, forKey: "seenLook") }
      record()
      report(stopped: true)
    }
    if let spaceObserver { NSWorkspace.shared.notificationCenter.removeObserver(spaceObserver) }
    if let profile = waiting {
      undoActivation(profile)
    } else if let profile = FD.active, previewPanel != nil {
      undoActivation(profile)
    }
    heartbeat?.invalidate()
    custom.forEach { $0.stop() }
    skyLayer.hide()
    desktop.stop()
  }
  func applicationDidChangeScreenParameters(_ note: Notification) {
    guard !tiles.isEmpty else { return }
    guard desktop.onTarget else {
      pendingScreenRefresh = true
      return
    }
    for t in tiles.values { t.cancelDrag() }
    measureDesktop()
    others = obstacles
    refreshComposition(reset: true)
    syncScene()
    summit.reader?.fit()
  }
  func applicationDidFinishLaunching(_ note: Notification) {
    #if FD_TEST
      if CommandLine.arguments.dropFirst().first == "--locale-check",
        let language = CommandLine.arguments.dropFirst(2).first
      {
        checkLocalization(language)
      }
      if CommandLine.arguments.contains("--wall-clock") {
        Task { @MainActor in await self.wallClockRun() }
        return
      }
      if CommandLine.arguments.contains("--check") {
        Task { @MainActor in await self.check() }
        return
      }
    #endif
    do {
      restoreOnOpen = CommandLine.arguments.contains("--restore")
      if restoreOnOpen {
        // Recovery must work even if a theme, HTML card or profile is no longer readable.
        if let profile = try? Profile.load(), let suite = UserDefaults(suiteName: profile.suite) {
          FD.active = profile
          prefs = suite
        }
        DispatchQueue.main.async { [weak self] in self?.reverseDesktop() }
        return
      }
      let profile = try Profile.load()
      if profile.plan.version == 2 && profile.plan.destination == .rearrange,
        UserDefaults(suiteName: profile.suite)?.bool(forKey: "styleAccepted") != true
      {
        beginRearrangement(profile)
      } else if profile.plan.version == 2 && profile.plan.destination == .new
        && UserDefaults(suiteName: profile.suite)?.bool(forKey: "styleAccepted") != true
        && !CommandLine.arguments.contains("--here")
      {
        beginPlacement(profile)
      } else {
        openProfile(profile)
      }
    } catch { showProblem(error) }
  }
  func launch(_ profile: Profile, _ defaults: UserDefaults) throws {
    FD.active = profile
    prefs = defaults
    plan = profile.plan
    try loadAppearance()
    try loadLayout()
    measureDesktop()
    if let selected = prefs.string(forKey: "wallpaperChoice").flatMap(WallpaperChoice.init(rawValue:)) {
      plan.wallpaper = selected
    }
    let root = profile.folder
    wishes.store = Store.shared
    others = obstacles
    refreshComposition(reset: false)
    if NSScreen.screens.isEmpty { throw SetupIssue(L10n.text("请在 Mac 图形界面登录后启动。")) }
    if let data = prefs.data(forKey: key),
      let original = try? JSONDecoder().decode(Arrangement.self, from: data)
    {
      saved = original
    }
    let firstRun = saved.spots.isEmpty
    hour.prefs = prefs
    progress.prefs = prefs
    session = FocusSession()
    summit.prepare(prefs)
    summit.primaryAction = { [weak self] action in self?.performSky(action) }
    hour.toolTip = hour.active?.text
    for k in Item.allCases {
      if let s = saved.spots[k.rawValue], s.width == s.family(k).width, s.x.isFinite, s.y.isFinite { continue }
      saved.spots[k.rawValue] = start[k]
    }
    constrainClock()
    picture.page = (0..<5).contains(saved.page) ? saved.page : 4
    picture.load(root.appendingPathComponent("Album.plist"))
    picture.changed = { [weak self] in
      self?.record()
      self?.applyLayout()
      self?.updateMenu()
    }
    wishes.refresh()
    func refreshWords() {
      if let words = wishes.goals?.words {
        summit.yearWords = words.map { String($0.prefix(4)) }.joined(separator: "   ")
      }
    }
    refreshWords()
    months.toolTip = L10n.text("滚动翻月，点日期回到本月")
    wishes.toolTip = L10n.text("点 +1 记录进度，点关键词切换。右键可编辑或撤销。")
    var views: [NSView] = [picture, months, wishes, summit, progress, hour]
    for k in Item.extras {
      let view = EverydayCard(k, host: self)
      everyday[k] = view
      views.append(view)
    }
    for k in Item.allCases {
      let tile = Tile(k, views[k.rawValue])
      tile.context = { [weak self] kind in self?.cardMenu(kind) ?? NSMenu() }
      tile.move = { [weak self] kind, b, a in self?.moved(kind, b, a) }
      tiles[k] = tile
    }
    tiles[.picture]?.step = { [weak self] in self?.picture.step($0) }
    tiles[.months]?.step = { [weak self] in self?.switchMonth($0) }
    tiles[.summit]?.step = { [weak self] n in self?.summit.step(n) }
    status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    status.button?.image = NSImage(systemSymbolName: "sunrise.fill", accessibilityDescription: "FangDesk")
    status.button?.toolTip = L10n.text("FangDesk · 添加或移除单个小组件")
    hour.changed = { [weak self] text in
      guard let self else { return }
      self.session.update(text, defaults: self.prefs)
      if self.session.running { self.session.peeking = false }
      self.updateFocusStatus()
    }
    summit.returnToScene = { [weak self] in if self?.session.peeking == true { self?.togglePeek() } }
    focus.scene.edit = { [weak self] in self?.showPlanner() }
    focus.scene.pause = { [weak self] in self?.summit.tap() }
    focus.scene.end = { [weak self] in self?.summit.clear() }
    focus.scene.reveal = { [weak self] in self?.togglePeek() }
    focus.scene.options = { [weak self] in self?.cardMenu(.summit) ?? NSMenu() }
    summit.effect = { [weak self] _ in self?.updateFocusStatus() }
    applyLayout()
    updateFocusStatus()
    if firstRun {
      for (k, t) in tiles where t.isVisible && !spot(k).pinned {
        let frame = t.frameOnDesk
        saved.spots[k.rawValue]?.x = frame.minX
        saved.spots[k.rawValue]?.y = frame.minY
      }
    }
    ready = true
    #if FD_TEST
      configureFolderReview()
    #else
      folderState = plan.folders == nil ? "off" : "review"
      nativeState.wallpaper = plan.wallpaper == .keep ? "kept" : "review"
      spaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
        forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
      ) { [weak self] _ in Task { @MainActor in self?.spaceChanged() } }
    #endif
    cardReload = (try? requestID("ReloadCards")) ?? ""
    reloadCards()
    updateMenu()
    record()
    heartbeat = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.tick() }
    }
  }
  var lastFocusState = ""
  func updateFocusStatus() {
    syncScene()
    let state =
      "\(session.peeking)-\(summit.reading)-\(summit.playing)-\(summit.timing)-\(summit.deadline != nil)-\(summit.finished != nil)-\(summit.demo)-\(summit.minutes)"
    if lastFocusState != state {
      lastFocusState = state
      updateMenu()
    }
    let label =
      summit.demo
      ? "" : summit.timing ? " " + summit.time(summit.remaining) : summit.finished != nil ? " 2027" : ""
    guard let button = status.button, button.title != label else { return }
    status.length = label.isEmpty ? NSStatusItem.squareLength : NSStatusItem.variableLength
    button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
    button.imagePosition = label.isEmpty ? .imageOnly : .imageLeft
    button.title = label
  }
  func tick() {
    elapsed += 1
    if ready && desktop.onTarget && !applyingDesktop { pollRequests() }
    if elapsed % 10 == 0 {
      hour.refresh()
      progress.needsDisplay = true
      if desktop.onTarget, !applyingDesktop, plan.wallpaper == .keep, desktop.file != desktop.source {
        refreshComposition(reset: true)
      }
      report()
    }
    let now = Date()
    for (key, view) in everyday where tiles[key]?.isVisible == true { view.update(now) }
    if plan.action == .rest, let card = everyday[.rest], !summit.timing, !summit.reading {
      let seconds = Int(ceil(card.restEnd.timeIntervalSince(now)))
      if seconds > 0 { summit.message(L10n.text("休息 %1$@ 秒 · 点按结束", String(describing: seconds))) }
      if seconds == 0 { summit.message(L10n.text("可以继续啦")) }
    }
    summit.pulse()
    skyLayer.update()
    updateFocusStatus()
    if !spot(.wishes).hidden || plan.showSky {
      wishes.refresh()
      if let words = wishes.goals?.words {
        summit.yearWords = words.map { String($0.prefix(4)) }.joined(separator: "   ")
      }
    }
    if !Calendar.current.isDateInToday(months.now) {
      months.now = Date()
      months.needsDisplay = true
    }
    #if FD_TEST
      // Fixture geometry must not depend on someone pressing a physical mouse during the suite.
      let idle = true
    #else
      let idle = NSEvent.pressedMouseButtons == 0
    #endif
    if desktop.onTarget && !applyingDesktop && idle {
      if elapsed % 15 == 0 { refreshFinderFramesIfNeeded() }
      for t in tiles.values where t.activePointer { t.cancelDrag() }
      if elapsed % 5 == 0, let t = tiles[.summit], t.isVisible { summit.syncHorizon(t.frameOnDesk) }
      let before = deskMap.available
      measureDesktop()
      let current = obstacles
      if current == others {
        tentative = nil
        if before != deskMap.available { report() }
      } else if tentative == current || current.contains(where: { !others.contains($0) }) {
        // Add a new exclusion immediately. Wait one more sample before releasing a disappearing one.
        others = current
        tentative = nil
        if plan.version == 2 { refreshComposition(reset: true) } else { applyLayout() }
      } else {
        tentative = current
      }
    }
  }
}
