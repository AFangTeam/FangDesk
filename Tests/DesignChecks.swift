import AppKit
import WebKit

let sampleFolders = [
  FolderSpec(name: "影像作品"), FolderSpec(name: "造物工坊", keywords: ["原型"]),
  FolderSpec(name: "灵感收藏"), FolderSpec(name: "工作手记"),
]
let studyGoals = [
  Goal(title: "读完 6 本书", count: 0, target: 6), Goal(title: "和家人出门", count: 0, target: 12),
  Goal(title: "收集日落", count: 0, target: 24),
]
@MainActor func checkOrganizer(_ dest: URL) throws {
  let fm = FileManager.default
  let desk = dest.appendingPathComponent("SampleDesk")
  let storage = dest.appendingPathComponent("Receipts")
  for d in [
    desk, storage, desk.appendingPathComponent("LeaveAlone.app"), desk.appendingPathComponent("Library"),
  ] {
    try fm.createDirectory(at: d, withIntermediateDirectories: false)
  }
  let contents = [
    "a.mp4", "b.stl", "c.jpeg", "d.pdf", "e.zip", "late.txt", "busy.txt", "原型.png", ".hidden.md", "~skip",
    "temp.part", "secret.pem", "run.command",
  ]
  for name in contents { try Data(name.utf8).write(to: desk.appendingPathComponent(name)) }
  try fm.createSymbolicLink(
    at: desk.appendingPathComponent("link.pdf"), withDestinationURL: desk.appendingPathComponent("d.pdf"))
  let org = Organizer(desktop: desk, storage: storage, specs: sampleFolders)
  let preview = try org.preview()
  let script = NSAppleScript(source: FinderDesktop.source)
  var error: NSDictionary?
  assertDesk("Finder geometry compiles without running", script?.compileAndReturnError(&error) == true)
  assertDesk("typed Finder parameters never enter the script", !FinderDesktop.source.contains("影像作品"))
  assertDesk(
    "scope excludes private keys, partial files, symlinks, apps and protected folders",
    preview.files.count == 9 && preview.folders == 1)
  assertDesk(
    "preview is read-only", !Organizer.exists(org.ledger) && org.folders.allSatisfy { !Organizer.exists($0) })
  assertDesk("keywords override default extensions", org.bucket(for: "原型.png") == 1)
  let icons = sampleFolders.indices.map { FolderArt.make($0, folder: sampleFolders[$0], theme: .original) }
  let alternate = FolderSpec(name: "旅行", symbol: "tram.fill")
  let preset = FolderArt.make(0, folder: alternate, theme: .original)
  assertDesk(
    "mountain keeps original icon under renamed categories",
    preset.tiffRepresentation == icons[0].tiffRepresentation)
  let dialog = FolderReview(list: preview, spec: sampleFolders, icons: icons)
  let v = dialog.accessory()
  assertDesk(
    "four real icons and scrollable checkboxes",
    v.subviews.filter { $0 is NSImageView }.count == 4 && dialog.chosen.count == 9)
  dialog.everyone()
  assertDesk("deselect all", dialog.chosen.isEmpty)
  dialog.everyone()
  let choice = NSButton()
  choice.tag = 0
  choice.state = .off
  dialog.pick(choice)
  assertDesk("opt out a row", dialog.chosen.count == 8)
  let picker = NSPopUpButton()
  picker.addItems(withTitles: sampleFolders.map(\.name))
  picker.tag = 1
  let alternateBin = (preview.files[1].bin + 1) % 4
  picker.selectItem(at: alternateBin)
  dialog.changeFolder(picker)
  assertDesk(
    "change destination keeps opt-outs",
    dialog.selection.first?.bin == alternateBin && dialog.selection.count == 8)
  let selected = preview.files.filter { !$0.isFolder && $0.name != "e.zip" }
  try Data("modified after review".utf8).write(to: desk.appendingPathComponent("late.txt"))
  let busy = open(desk.appendingPathComponent("busy.txt").path, O_RDONLY)
  defer { close(busy) }
  _ = flock(busy, LOCK_EX)
  let moved = try org.apply(selected)
  _ = flock(busy, LOCK_UN)
  assertDesk(
    "changed, locked and unchecked items stay put",
    moved == 5
      && ["late.txt", "busy.txt", "e.zip"].allSatisfy { Organizer.exists(desk.appendingPathComponent($0)) })
  let again = try org.apply(selected.filter { $0.name != "busy.txt" })
  assertDesk("idempotent from same approval", again == 0)
  for (index, file) in ["a.mp4", "b.stl", "c.jpeg", "d.pdf"].enumerated() {
    let bin = org.folders[index]
    let same = try Data(contentsOf: bin.appendingPathComponent(file)) == Data(file.utf8)
    assertDesk("native folder receives original \(index)", same)
    let iconOK = NSWorkspace.shared.setIcon(icons[index], forFile: bin.path, options: []) && bin.hasCustomIcon
    assertDesk("system accepts folder art in isolated home \(index)", iconOK)
    let icon = NSWorkspace.shared.icon(forFile: bin.path)
    assertDesk("Finder icon available \(index)", icon.size.width > 0)
  }
  let collision = desk.appendingPathComponent("a.mp4")
  try Data("untouched new file".utf8).write(to: collision)
  try Data("editing in place".utf8).write(to: org.folders[1].appendingPathComponent("b.stl"))
  let after = try org.undo()
  let recovered = try Data(contentsOf: collision)
  assertDesk(
    "rollback skips conflicts and changed files",
    after.restored == 3 && after.left == 2 && recovered == Data("untouched new file".utf8))
  let untouched = try Data(contentsOf: desk.appendingPathComponent("原型.png"))
  assertDesk("rollback restores bytes", untouched == Data("原型.png".utf8))
  let fake = dest.appendingPathComponent("different")
  try fm.createDirectory(at: fake, withIntermediateDirectories: false)
  let other = Organizer(desktop: desk, storage: fake, specs: sampleFolders)
  assertDesk("no reuse of existing folders", (try? other.apply([])) == nil)
  let swap = org.folders[1]
  try fm.moveItem(at: swap, to: desk.appendingPathComponent("Moved"))
  try fm.createSymbolicLink(at: swap, withDestinationURL: desk.appendingPathComponent("Library"))
  let skipped = try org.undo()
  assertDesk(
    "substituted folder left untouched",
    skipped.left == 2 && skipped.restored == 0 && FD.isFolder(desk.appendingPathComponent("Library")))
}

@MainActor func checkPort(_ dest: URL, examples: URL) async throws {
  let fm = FileManager.default
  let ports = dest.appendingPathComponent("Ports")
  let folder = ports.appendingPathComponent("writing")
  for part in ["Replies", "Requests"] {
    try fm.createDirectory(at: folder.appendingPathComponent(part), withIntermediateDirectories: true)
  }
  let spec = Port(id: "writing", action: "finish-step", label: "完成一轮")
  var t = Date().timeIntervalSince1970
  let client = ProjectPort(spec, root: ports, clock: { t })
  let state = folder.appendingPathComponent("state.json")
  let status = try client.send { true }
  assertDesk("offline project cannot be called", status["status"] as? String == "unavailable")
  func refresh(_ id: String = "", _ count: Int = 0) throws {
    try FD.write(
      [
        "version": 1, "updated": Int(t), "actions": ["finish-step"], "lastRequest": id,
        "value": ["count": count, "goal": 8, "title": "写作计划"],
      ], to: state)
  }
  try refresh()
  let cancelled = try client.send { false }
  assertDesk("no request on refusal", cancelled["status"] as? String == "declined")
  let sent = try client.send { true }
  guard let ticket = sent["id"] as? String else { throw SetupIssue("Missing test request") }
  let data = try Data(contentsOf: folder.appendingPathComponent("Requests/" + ticket + ".json"))
  let command = try JSONSerialization.jsonObject(with: data) as! [String: Any]
  assertDesk(
    "only approved fixed command and expiry",
    command.count == 4 && command["action"] as? String == "finish-step")
  let duplicate = try client.send { true }
  assertDesk("one pending action per card", duplicate["status"] as? String == "pending")
  assertDesk("pending is not success", client.receipt(ticket)["status"] as? String == "pending")
  try FD.write(
    ["version": 1, "action": "finish-step", "ok": true, "id": ticket],
    to: folder.appendingPathComponent("Replies/" + ticket + ".json"))
  assertDesk("ack alone is insufficient", client.receipt(ticket)["status"] as? String == "unverified")
  try refresh(ticket, 1)
  assertDesk(
    "receipt with refreshed state confirms action", client.receipt(ticket)["status"] as? String == "confirmed")
  let later = try client.send { true }
  t += 31
  assertDesk(
    "expired action never reported as executed",
    client.receipt(later["id"] as! String)["status"] as? String == "timeout")
  t += 150
  assertDesk(
    "stale port disables action",
    client.state()["status"] as? String == "stale" && client.state()["enabled"] as? Bool == false)
  t = Date().timeIntervalSince1970
  try refresh(ticket, 1)
  let view = try HTMLCard(
    examples.appendingPathComponent("Project.html"), Box(origin: .zero, size: CardSize.large.points),
    definition: CardSpec(file: "Project.html", size: .large, project: spec), portRoot: ports)
  try await waitForCard(view)
  let value = try await view.web.evaluateJavaScript("document.querySelector('h2').textContent") as? String
  assertDesk("WebKit reads live project value", value == "1 / 8 轮")
  let refused = try await view.web.callAsyncJavaScript(
    "try{await FangDesk.request();return false}catch{return true}", arguments: [:], in: nil, contentWorld: .page
  )
  assertDesk("no actions from scripted auto-click", refused as? Bool == true)
  let snapshot = try await view.web.takeSnapshot(configuration: nil)
  try NSBitmapImageRep(data: snapshot.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(
    to: dest.appendingPathComponent("project.png"))
  view.stop()
  let broken = dest.appendingPathComponent("Broken.html")
  for body in ["throw new Error('test')", "Promise.reject(1)"] {
    try Data("<button>test</button><script>\(body)</script>".utf8).write(to: broken)
    let invalid = try HTMLCard(broken, Box(origin: .zero, size: CardSize.medium.points))
    for _ in 0..<60 {
      if invalid.state == .failed { break }
      try await Task.sleep(nanoseconds: 50_000_000)
    }
    try await Task.sleep(nanoseconds: 80_000_000)
    assertDesk("uncaught widget errors never report ready", invalid.state == .failed)
    invalid.stop()
  }
  // Exercise both sides of the optional connection inside a throwaway home.
  let home = dest.appendingPathComponent("DemoHome")
  try fm.createDirectory(at: home, withIntermediateDirectories: false)
  func demo(_ verb: String) throws {
    let process = Process()
    process.environment = ["HOME": home.path, "CFFIXED_USER_HOME": home.path, "PATH": "/usr/bin:/bin"]
    process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    process.arguments = ["-l", "JavaScript", examples.appendingPathComponent("WritingProject.js").path, verb]
    try process.run()
    process.waitUntilExit()
    assertDesk("demo project " + verb, process.terminationStatus == 0)
  }
  let bridge = ProjectPort(
    Port(id: "writing-demo", action: "finish-step", label: "完成一轮"),
    root: home.appendingPathComponent("Library/Application Support/FangDesk/Series7/Ports"))
  try demo("prepare")
  guard let remoteID = try bridge.send(consent: { true })["id"] as? String else {
    throw SetupIssue("Demo port is not in the temporary user directory")
  }
  try demo("consume")
  try demo("consume")
  let reply = bridge.receipt(remoteID)
  assertDesk(
    "JXA project confirmed exactly once by host",
    reply["status"] as? String == "confirmed" && (reply["value"] as? [String: Any])?["count"] as? Int == 1)
  let bad = ProjectPort(Port(id: "../writing"), root: ports)
  assertDesk("project name cannot escape", bad.state()["status"] as? String == "offline")
}

@MainActor func checkRails(_ dest: URL) throws {
  for (label, font, tracking) in [
    ("classic", Lettering.serif(86), -1.8),
    ("digits", NSFont.monospacedDigitSystemFont(ofSize: 86, weight: .light), -1.8),
    ("demo", Lettering.serif(97), -3.0),
    ("timer", NSFont.monospacedDigitSystemFont(ofSize: 50, weight: .regular), -0.6),
    ("hover", NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .medium), 0.0),
  ] {
    let reference = Lettering.timeCells("20:27", font, tracking: tracking)!
    let stable = (0...90).allSatisfy { hour in
      (0...59).allSatisfy { minute in
        Lettering.timeCells(String(format: "%02d:%02d", hour, minute), font, tracking: tracking) == reference
      }
    }
    assertDesk(
      "fixed digit centers and colon \(label)",
      stable && reference[2] == 0 && reference[0] == -reference[4] && reference[1] == -reference[3])
  }
  for (w, h) in [
    (1280, 720), (1366, 768), (1440, 900), (1470, 956), (1512, 982), (1600, 1000), (1920, 1080), (2560, 1440),
    (3440, 1440),
    (1080, 1920),
  ] {
    let size = CGSize(width: w, height: h)
    let guide = Guides(screen: size, safe: Box(x: 5, y: 42, width: w - 10, height: h - 128))
    if w == 1920 {
      assertDesk("measured Finder anchors", guide.anchors == [690, 870, 1050, 1230].map { Pt(x: $0, y: 848) })
    }
    var plan = DeskPlan(version: 2, mode: .gift, wallpaper: .keep)
    plan.placement = [0.67, 0.48]
    for dock in [0, 76] {
      let safe = Box(x: dock, y: 42, width: w - 76, height: h - 92)
      for isOriginal in [true, false] {
        let testScene = Composition.build(size: size, plan: plan, original: isOriginal, sample: nil, safe: safe)
        let focus = FocusView.placement(
          in: Box(origin: .zero, size: size), panorama: testScene.ridge, scene: testScene)
        assertDesk(
          "dock cannot shift the clock \(w) \(dock) \(isOriginal)",
          abs(testScene.frame.midX - size.width / 2) < 0.001 && abs(focus.midX - size.width / 2) < 0.001
            && safe.contains(testScene.frame))
      }
    }
    let sky = Composition.build(size: size, plan: plan, original: false, sample: nil).frame
    let stage = FocusView.placement(in: Box(origin: .zero, size: size), panorama: false)
    let desktop = Composition.build(size: size, plan: plan, original: false, sample: nil).frame
    assertDesk(
      "focus and unblocked desktop upper center \(w)",
      abs(stage.midX - size.width / 2) < 0.001 && abs(desktop.midX - size.width / 2) <= 0.5)
    if w == 1470 { assertDesk("issue 1 focus center at 735, not 924", stage.midX == 735) }
    let left = guide.rail(CardSize.medium.points, occupied: [sky])!
    let right = guide.rail(CardSize.medium.points, occupied: [sky, left])!
    assertDesk(
      "rails symmetric \(w)", abs(left.midX + right.midX - size.width) < 1 && abs(left.minY - right.minY) < 1)
    var used = [sky, left, right]
    for s in [CardSize.small, .small, .large] {
      if let place = guide.rail(s.points, occupied: used) {
        assertDesk(
          "reserved center \(w) \(s.rawValue)",
          Place.fits(place, used + guide.shelf, 7.8) && guide.safe.contains(place))
        used.append(place)
      }
    }
    assertDesk("shelf stays visible \(w)", guide.shelf.allSatisfy { guide.safe.contains($0) })
  }
}

// Exercise the example with the same WebKit sandbox as a real card, without showing a panel.
@MainActor func checkCallHome(_ dest: URL, examples: URL) async throws {
  let card = try HTMLCard(
    examples.appendingPathComponent("CallHome.html"), Box(origin: .zero, size: CardSize.large.points),
    definition: CardSpec(file: "CallHome.html", size: .large))
  defer { card.stop() }
  try await waitForCard(card)
  let cases = [
    ("2026-12-24T16:12:00Z", "16:12 / 00:12", "11:30 / 19:30"),
    ("2027-03-27T12:10:00Z", "12:10 / 20:10", "11:30 / 18:30"),
    ("2027-10-30T12:10:00Z", "13:10 / 20:10", "11:30 / 19:30"),
  ]
  for (iso, live, next) in cases {
    let values = try await card.web.callAsyncJavaScript(
      """
      const read = () => [...document.querySelectorAll("time")].map(x => x.textContent).join(" / ");
      Date.now = () => Date.parse(iso);
      document.dispatchEvent(new Event("visibilitychange"));
      const a = read();
      document.querySelector("button").click();
      const b = read();
      const linked = !window.dispatchEvent(new CustomEvent("fangdeskactivate",{cancelable:true}));
      return [a,b,linked ? read() : "unhandled"];
      """, arguments: ["iso": iso], in: nil, contentWorld: .page)
    assertDesk("CallHome clocks, suggested overlap and return at \(iso)", values as? [String] == [live,next,live])
    if iso == cases[0].0 {
      let snap = try await card.web.takeSnapshot(configuration: nil)
      try NSBitmapImageRep(data: snap.tiffRepresentation!)!.representation(using: .png, properties: [:])!
        .write(to: dest.appendingPathComponent("call-home.png"))
    }
  }
}
