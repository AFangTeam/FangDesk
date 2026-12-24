import AppKit
import EventKit
import SwiftUI

@MainActor private func calendarChecks() {
  let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 14))!
  let start = Calendar.current.startOfDay(for: now)
  func event(_ name: String, _ hour: Double, _ length: Double = 1, _ allDay: Bool = false) -> Appointment {
    Appointment(
      title: name, start: start.addingTimeInterval(3600 * hour),
      end: start.addingTimeInterval(3600 * (hour + length)), allDay: allDay)
  }
  let events = [
    event("昨天", -4), event("明天", 24), event("回顾", 9), event("回顾", 12), event("全天", 0, 24, true),
    event("散步", 16), event("晚饭", 19), event("跨天", -1, 2), event("读书", 23, 4), event("会议", 14), event("", 15),
  ]
  let rows = Agenda.options(events, now: now)
  assertDesk(
    "calendar lists every occurrence of today including past",
    rows.count == 9 && rows.map(\.text) == ["全天", "跨天", "回顾", "回顾", "会议", "未命名日程", "散步", "晚饭", "读书"])
  assertDesk(
    "calendar same title has different time ranges",
    rows[2].hint == "09:00 – 10:00" && rows[3].hint == "12:00 – 13:00" && rows.last?.hint == "23:00 – 24:00")
  assertDesk("no made-up event for empty calendar", Agenda.options([], now: now).isEmpty)
  let reader = TodayReader()
  for status in [EKAuthorizationStatus.notDetermined, .fullAccess, .denied, .restricted, .writeOnly] {
    reader.status = status
    assertDesk(
      "calendar route \(status.rawValue)",
      reader.settings == [.denied, .restricted, .writeOnly].contains(status))
  }
}

@MainActor private func renderStage(_ url: URL, view: FocusView) throws {
  let frame = Box(x: 0, y: 0, width: 1470, height: 956)
  let old = view.sun.summit?.scene
  defer { view.sun.summit?.scene = old }
  guard let plan = view.sun.summit?.plan else { throw SetupIssue("Missing the live clock") }
  let sample = SkySample(resource("album3", "jpg"), canvas: frame.size)
  let cropped = Composition.build(size: frame.size, plan: plan, original: false, sample: sample)
  view.sun.summit?.scene = cropped
  let center = FocusView.placement(in: frame, panorama: false, scene: cropped)
  let words = FocusWords(frame: Box(x: 0, y: 0, width: frame.width, height: frame.height * 0.37))
  words.canvas = frame
  words.ornament = cropped.motif != .glint
  words.task = view.words.task
  words.finale = view.words.finale
  try snapshot(url, size: frame.size) {
    FocusArt.backdrop(frame, image: view.sky.picture, dusk: true, amount: words.finale != nil ? 1 : 0.35)
    let ctx = NSGraphicsContext.current!.cgContext
    if words.finale == nil {
      ctx.saveGState()
      ctx.translateBy(x: center.minX, y: center.minY)
      ctx.scaleBy(x: center.width / 344, y: center.height / 344)
      view.sun.paint()
      ctx.restoreGState()
      let controls = view.controls
      if let rep = controls.bitmapImageRepForCachingDisplay(in: controls.bounds) {
        controls.cacheDisplay(in: controls.bounds, to: rep)
        let image = NSImage(size: controls.bounds.size)
        image.addRepresentation(rep)
        image.draw(
          in: Box(
            x: frame.maxX - controls.bounds.width - 22, y: 50, width: controls.bounds.width,
            height: controls.bounds.height),
          from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
      }
    }
    words.paint()
  }
}

@MainActor func v4Checks(_ dest: URL, examples: URL) async throws {
  calendarChecks()
  let fake = TodayReader()
  fake.simulated = true
  fake.rows = (0..<10).map { i in
    OptionRow(
      text: ["产品需求整理", "午间散步", "设计评审", "项目开发", "阅读学习"][i % 5],
      hint: String(format: "%02d:00 – %02d:00", i + 8, i + 9))
  }
  for (name, state) in [
    ("Today", EKAuthorizationStatus.fullAccess), ("Denied", .denied), ("Request", .notDetermined),
    ("Empty", .fullAccess), ("Error", .fullAccess),
  ] {
    fake.status = state
    if name == "Empty" { fake.rows = [] }
    if name == "Error" { fake.failure = "读取失败，请检查日历权限后重试。" }
    let panel = NSHostingView(
      rootView: Planner(text: "", reader: fake, save: { _ in }).frame(width: 364, height: 352))
    panel.frame = Box(x: 0, y: 0, width: 364, height: 352)
    panel.appearance = NSAppearance(named: .aqua)
    panel.layoutSubtreeIfNeeded()
    if let image = panel.bitmapImageRepForCachingDisplay(in: panel.bounds) {
      panel.cacheDisplay(in: panel.bounds, to: image)
      let data = image.representation(using: .png, properties: [:])!
      try data.write(to: dest.appendingPathComponent(name + ".png"))
      assertDesk("calendar UI renders " + name, data.count > 4000)
    }
  }
  let source = try Data(contentsOf: examples.appendingPathComponent("Theme.json"))
  var look = try LookSpec.parse(source)
  let raw = [
    #"{"version":1,"widgets":{"hour":{"images":["../x.jpg"]}}}"#,
    #"{"version":1,"widgets":{"hour":{"images":["https://example.org/image.jpg"]}}}"#,
    #"{"version":1,"widgets":{"hour":{"images":["a.jpg","b.jpg"]}}}"#,
    #"{"version":1,"widgets":{"hour":{"images":["not.jpg\n"]}}}"#,
    #"{"version":1,"widgets":{"year":{"size":"2x1"}}}"#,
    #"{"version":1,"widgets":{"hour":{"opacity":7}}}"#,
    #"{"version":1,"widgets":{"hour":{"ink":"red"}}}"#,
    #"{"version":1,"widgets":{"wishes":{"crop":[0,7]}}}"#,
    #"{"version":1,"widgets":{"clock":{"pattern":"plain"}}}"#,
    #"{"version":1,"widgets":{"calendar":{"cmd":"test"}}}"#,
    #"{"version":1,"widgets":{},"motif":"lantern"}"#,
    #"{"version":1,"widgets":{},"motif":"drawing"}"#,
    #"{"version":1,"widgets":{},"motif":"kite"}"#,
    #"{"version":1,"widgets":{},"motif":null}"#,
    #"{"version":1,"widgets":{},"placement":[0.65,0.38]}"#,
  ]
  for (index, text) in raw.enumerated() {
    assertDesk("strict native theme contract \(index)", (try? LookSpec.parse(Data(text.utf8))) == nil)
  }
  let test = WidgetLook(
    StyleSpec(paper: ["#FFFFFF", "#FFFFFF"], ink: "#ffffff", accent: "#FFFFFF"), images: [], palette: .original)
  assertDesk(
    "repair low contrast text", WidgetLook.luminance(test.ink) < 0.1 && WidgetLook.luminance(test.accent) < 0.1)
  var plan = DeskPlan(version: 2, mode: .create, wallpaper: .keep)
  plan.chapters = [.folders, .surprise, .widgets]
  plan.tools = ["calendar", "hour", "year", "photo"]
  plan.cards = []
  plan.goals = studyGoals
  plan.folders = sampleFolders
  plan.organize = .review
  plan.action = .focus
  plan.rehearse = true
  plan.motif = .lantern
  plan.placement = [0.63, 0.39]
  assertDesk("new interactive plans need personal words", (try? plan.validate()) == nil)
  plan.words = ["晨跑", "徒步", "重逢", "阅读"]
  let scratch = dest.appendingPathComponent("Restore")
  let a = try stage(scratch, examples: examples, plan: plan)
  let pointer = scratch.appendingPathComponent("Current")
  try Data("none".utf8).write(to: a.folder.appendingPathComponent("Previous"))
  try a.revertPointer()
  assertDesk(
    "first cancel archives the pointer, preserves candidate",
    !Organizer.exists(pointer) && FD.isFolder(a.folder))
  let b = try stage(scratch, examples: examples, plan: plan)
  try Data(a.id.utf8).write(to: b.folder.appendingPathComponent("Previous"))
  try b.revertPointer()
  assertDesk(
    "cancel switches back to old profile",
    (try? Profile.load(home: scratch).id) == a.id && FD.isFolder(b.folder))
  try b.revertPointer()
  assertDesk("cancel cannot undo a later activation", (try? Profile.load(home: scratch).id) == a.id)
  let profile = try stage(dest, examples: examples, plan: plan)
  let prefs = try profile.initialize()
  let host = Mountain()
  let fm = FileManager.default
  defer {
    host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    host.focus.retire(animated: false)
    host.tiles.values.forEach { $0.orderOut(nil) }
    if let status = host.status { NSStatusBar.system.removeStatusItem(status) }
    prefs.removePersistentDomain(forName: profile.suite)
    FD.active = nil
    Looks.current = Looks()
    Ridge.active = nil
  }
  host.desktop.sampleWallpaper = resource("album3", "jpg")
  let guide = PlacementGuide(keep: true, readable: host.desktop.wallpaperReadable)
  var clicked = false
  guide.place = { clicked = true }
  guide.confirm()
  assertDesk(
    "only placement guide follows Spaces",
    clicked && guide.collectionBehavior.contains(.canJoinAllSpaces) && !guide.isVisible)
  host.desktop.sampleWallpaper = resource("album1", "jpg")
  try host.launch(profile, prefs)
  assertDesk("keeps the selected Space system wallpaper", host.desktop.source == resource("album1", "jpg"))
  host.previewDesign()
  let rec = profile.folder.appendingPathComponent("status.json")
  func status() throws -> [String: Any] {
    try JSONSerialization.jsonObject(with: Data(contentsOf: rec)) as! [String: Any]
  }
  let pending = try status()
  assertDesk(
    "no false ready before keep",
    pending["status"] as? String == "preview" && pending["visualReady"] as? Bool == false)
  host.previewPanel?.keep.performClick(nil)
  let accepted = try status()
  assertDesk(
    "accepting only a style does not approve moving files",
    host.previewPanel == nil && accepted["status"] as? String == "review")
  let options = accepted["skyChoices"] as? [String] ?? []
  let actual = accepted["motif"] as? String ?? ""
  let summitFrame = host.tiles[.summit]!.frameOnDesk
  assertDesk(
    "receipt exposes verified clock axis and compatible motifs",
    accepted["clockCentered"] as? Bool == true && accepted["skyAdjusted"] as? Bool == true
      && options.contains(actual) && options.contains("glint") && !options.contains("lantern")
      && actual == accepted["skyRecommendation"] as? String
      && abs((accepted["clockCenterX"] as? Double ?? -1) - (accepted["screenCenterX"] as? Double ?? 0)) <= 0.5)
  let before = host.saved
  host.saved.spots[Item.summit.rawValue] = Spot(x: 137, y: 30, width: 344, pinned: true)
  host.saved.spots[Item.months.rawValue] = Spot(
    x: summitFrame.minX, y: summitFrame.minY, width: 344, pinned: true)
  host.applyLayout()
  assertDesk(
    "restored pins yield to the clock",
    host.tiles[.summit]?.frameOnDesk == summitFrame
      && !(host.tiles[.months]?.frameOnDesk.intersects(summitFrame) ?? true))
  host.saved = before
  host.moved(.summit, Box(x: 812, y: 412, width: 344, height: 344), true)
  assertDesk(
    "dragging cannot move the clock off axis",
    host.spot(.summit).pinned
      && abs(host.tiles[.summit]!.frameOnDesk.midX - Guides.current.screen.width / 2) < 1)
  host.summit.begin(25)
  let deadline = host.summit.deadline
  host.updateMenu()
  let stops = [host.status.menu, host.cardMenu(.summit)].compactMap { $0?.item(withTitle: "结束专注")?.submenu }
  assertDesk(
    "both stop menus need confirmation",
    stops.count == 2
      && stops.allSatisfy {
        $0.item(withTitle: "确认结束") != nil && $0.item(withTitle: "保留计时") != nil
      })
  host.hour.save("把最后一页读完")
  assertDesk(
    "edit updates focus without changing time",
    host.session.title == "把最后一页读完" && host.summit.deadline == deadline)
  let stage = host.focus.scene
  stage.layoutSubtreeIfNeeded()
  assertDesk(
    "focus and desktop use the same approved mark and axis",
    abs(stage.sun.frame.midX - stage.bounds.midX) < 0.1 && host.summit.scene?.motif.rawValue == actual)
  let buttons = stage.controls.arrangedSubviews.compactMap { $0 as? NSButton }
  assertDesk(
    "all focus controls reachable",
    buttons.count == 3 && stage.controls.frame.width > 250 && stage.controls.frame.height >= 26
      && stage.bounds.contains(stage.controls.frame))
  for b in buttons {
    let point = b.convert(Pt(x: b.bounds.midX, y: b.bounds.midY), to: stage.superview)
    assertDesk("hit test reaches \(b.accessibilityLabel() ?? "focus control")", stage.hitTest(point) === b)
  }
  try renderStage(dest.appendingPathComponent("Focus-1470.jpg"), view: stage)
  buttons[1].performClick(nil)
  assertDesk(
    "peek leaves time intact", host.session.peeking && !host.focus.showing && host.summit.deadline == deadline)
  host.togglePeek()
  let escape = NSEvent.keyEvent(
    with: .keyDown, location: .zero, modifierFlags: [], timestamp: 1, windowNumber: host.focus.windowNumber,
    context: nil, characters: "\u{1B}", charactersIgnoringModifiers: "\u{1B}", isARepeat: false, keyCode: 53)!
  stage.keyDown(with: escape)
  assertDesk("Escape is temporary", host.session.peeking && host.summit.deadline == deadline)
  host.togglePeek()
  buttons[0].performClick(nil)
  assertDesk("pause affordance", host.summit.timing && host.summit.deadline == nil)
  host.summit.tap()
  buttons[2].performClick(nil)
  assertDesk("protect accidental end", stage.confirmingEnd && host.summit.timing)
  buttons[0].performClick(nil)
  assertDesk("cancel ending keeps countdown", !stage.confirmingEnd && host.summit.timing)
  buttons[2].performClick(nil)
  buttons[2].performClick(nil)
  assertDesk(
    "ending early cannot trigger 2027", !host.summit.timing && !host.summit.finale && !host.focus.showing)
  for minutes in [5, 15, 25, 45, 60, 90] {
    host.summit.begin(minutes)
    host.summit.deadline = Date().addingTimeInterval(-1)
    host.summit.pulse()
    assertDesk(
      "2027 and personal words on real timer path \(minutes)",
      host.summit.finale && !host.summit.demo && stage.words.finale == "晨跑   徒步   重逢   阅读" && host.focus.showing
        && stage.controls.isHidden && stage.sun.isHidden && stage.accessibilityLabel()?.contains("2027") == true
    )
    if minutes == 25 { try renderStage(dest.appendingPathComponent("Finale-1470.jpg"), view: stage) }
    host.summit.finished = Date().addingTimeInterval(-11)
    host.summit.pulse()
    assertDesk("return to clock \(minutes)", !host.focus.showing && !host.summit.finale)
  }
  let rev = UUID().uuidString
  let candidate = host.lookRoot.appendingPathComponent(rev)
  let photos = candidate.appendingPathComponent("Backgrounds")
  try fm.createDirectory(at: photos, withIntermediateDirectories: true)
  try fm.copyItem(at: resource("album1", "jpg"), to: photos.appendingPathComponent("A.jpg"))
  try fm.copyItem(at: resource("album4", "jpg"), to: photos.appendingPathComponent("B.jpg"))
  look.widgets["hour"]?.images = ["A.jpg"]
  look.widgets["hour"]?.opacity = 0.76
  look.widgets["photo"]?.images = ["B.jpg", "A.jpg"]
  try JSONEncoder().encode(look).write(to: candidate.appendingPathComponent("Theme.json"))
  let initial = host.appearance
  try Data(rev.utf8).write(to: profile.folder.appendingPathComponent("PendingLook"))
  host.tick()
  let hot = try status()
  assertDesk(
    "hot native theme preview",
    host.previewID == rev && hot["status"] as? String == "preview" && Looks.current.spec == look
      && Looks.current.assets.count == 2 && host.custom.isEmpty)
  assertDesk(
    "side rails and all native tools",
    Item.allCases.filter { !$0.utility }.allSatisfy({ host.tiles[$0]?.isVisible == true })
      && host.tiles[.progress]!.frameOnDesk.midX > Guides.current.screen.width / 2)
  host.wishes.change(0)
  host.hour.save("带上相机去散步")
  host.progress.prefs.set(75, forKey: "lifeYears")
  host.switchMonth(1)
  assertDesk(
    "live interactions during preview", host.months.offset == 1 && host.wishes.goals?.goals[0].count == 1)
  host.switchMonth(0)
  try await renderDesktop(dest.appendingPathComponent("Native-theme.jpg"), controller: host)
  let originalPanel = host.previewPanel
  host.revise(.summit, style: nil, motif: .ripple)
  let guarded = try status()
  assertDesk(
    "out of context requests fall back without moving time",
    guarded["skyAdjusted"] as? Bool == true && guarded["motif"] as? String == actual
      && host.tiles[.summit]?.frameOnDesk == summitFrame)
  host.revise(.summit, style: nil, motif: .glint)
  let mini = try status()
  assertDesk(
    "a compatible preference changes only the mark",
    mini["motif"] as? String == "glint" && host.tiles[.summit]?.frameOnDesk == summitFrame
      && host.previewPanel === originalPanel && Looks.current.spec.widgets == look.widgets
      && host.summit.plan?.words == plan.words)
  host.revise(.months, style: StyleSpec(pattern: .ridges))
  host.tick()
  let outstanding = try host.pendingLook()
  assertDesk(
    "local edits stay in the same agent preview",
    host.previewID == rev && outstanding == nil && host.previewPanel === originalPanel
      && Looks.current.spec.widgets["calendar"]?.pattern == .ridges && host.activeLook != rev)
  host.visible(.months, false)
  host.previewPanel?.back.performClick(nil)
  assertDesk(
    "cancel restores layout and retains new task and wish",
    host.activeLook == "base" && host.saved.spots == initial.layout.spots
      && host.summit.scene?.motif.rawValue == actual
      && host.wishes.goals?.goals[0].count == 1 && host.progress.years == 75
      && host.hour.active?.text == "带上相机去散步")
  let rejected = try host.pendingLook()
  assertDesk("no repeat after declining", rejected == nil && !Organizer.exists(host.lookMarker))
  try host.previewLook(rev)
  host.previewPanel?.keep.performClick(nil)
  let committed = try host.storedLook()
  assertDesk("kept revision survives a fresh load", committed == rev && (try? host.readLook(rev).spec) == look)
  host.wishes.change(1)
  host.hour.save("给家里打一个电话")
  host.undoAppearance()
  assertDesk(
    "rollback keeps later progress",
    host.activeLook == "base" && host.wishes.goals?.goals[1].count == 1 && host.hour.active?.text == "给家里打一个电话")
  host.undoAppearance()
  assertDesk("toggle visual revision", host.activeLook == rev)
  let link = candidate.appendingPathComponent("Backgrounds/Bad.jpg")
  try fm.createSymbolicLink(at: link, withDestinationURL: resource("album0", "jpg"))
  assertDesk("symlink photo rejected", (try? Looks.readImage(link)) == nil)
  assertDesk("relative look path rejected", (try? host.readLook("../bad")) == nil)
  let invalid = UUID().uuidString
  let dir = host.lookRoot.appendingPathComponent(invalid)
  try fm.createDirectory(at: dir, withIntermediateDirectories: false)
  try Data(#"{"version":1,"widgets":{"hour":{"images":["Lost.jpg"]}}}"#.utf8).write(
    to: dir.appendingPathComponent("Theme.json"))
  assertDesk(
    "bad reload leaves last good theme",
    (try? host.previewLook(invalid)) == nil && host.activeLook == rev && Looks.current.spec == look)
  host.revise(.months, style: StyleSpec(pattern: .waves), newImage: resource("album4", "jpg"))
  assertDesk(
    "per-widget local background preview",
    Looks.current.spec.widgets["months"] == nil && Looks.current.spec.widgets["calendar"]?.images?.count == 1
      && Looks.current.assets.count == 3)
  host.finishPreview(false)
  let summary = try String(contentsOf: rec, encoding: .utf8)
  assertDesk(
    "receipt has no personal text or paths",
    !["晨跑", "电话", "A.jpg", "album3", dest.path].contains(where: { summary.contains($0) }))
}
