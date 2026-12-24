import AppKit
import WebKit

/// The actual one-input draft including the locally filled Letter HTML goes through the
/// Swift decoder, layout, WebKit, native sky control and live wallpaper-change path.
@MainActor func checkComposedScene(_ dest: URL) async throws {
  let draft = dest.appendingPathComponent("Plane")
  let spec = try Data(contentsOf: draft.appendingPathComponent("setup.json"))
  let plan = try JSONDecoder().decode(DeskPlan.self, from: spec)
  let profile = try stage(dest, examples: draft.appendingPathComponent("Widgets"), plan: plan)
  let prefs = try profile.initialize()
  let host = Mountain()
  defer {
    host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    host.focus.retire(animated: false)
    host.tiles.values.forEach { $0.orderOut(nil) }
    if let status = host.status { NSStatusBar.system.removeStatusItem(status) }
    prefs.removePersistentDomain(forName: profile.suite)
    FD.active = nil
    Looks.current = Looks()
    Ridge.active = nil
    DeskTheme.current = .original
  }
  let night = dest.appendingPathComponent("night-scene.png")
  try dusk(night, stars: true)
  host.desktop.sampleWallpaper = night
  try host.launch(profile, prefs)
  guard let letter = host.custom.first else { throw SetupIssue("Missing linked card") }
  try await waitForCard(letter)
  guard let sky = host.summit.scene, let field = sky.field else {
    throw SetupIssue("The private test scene lost its artwork")
  }
  assertDesk("short recipe places a separate shape beside a centered clock",
    sky.motif == .ink && host.panelFrames["artwork"] == field.box
      && host.panelFrames["sky"] == sky.clockFrame && host.layoutClashes == 0
      && host.desktop.shelfCount == 4 && Place.fits(field.box,host.shelf,4))
  assertDesk("short recipe links the shape to its actual card",
    host.skyLayer.target.accessibilityPerformPress() && letter.panel.isVisible)
  for _ in 0..<50 {
    if !host.summit.note.isEmpty { break }
    try await Task.sleep(nanoseconds: 40_000_000)
  }
  let opened = try await letter.web.evaluateJavaScript("document.querySelector('.body').childElementCount")
  assertDesk("active profile opens the personalized note", opened as? Int == 4)
  _ = try await letter.web.evaluateJavaScript("document.querySelector('button').click()")
  host.summit.note = ""
  host.report()
  let status = try String(contentsOf: profile.folder.appendingPathComponent("status.json"), encoding: .utf8)
  assertDesk("receipt omits personal words and shape points",
    !status.contains("留几分钟给自己") && !status.contains("skyLines") && status.contains("independent"))
  host.others = [field.box]
  host.refreshComposition(reset: true)
  assertDesk("new widget at the old anchor displaces only our art",
    host.layoutClashes == 0 && host.skyLayer.frame?.intersects(field.box) != true)
  host.others = []
  host.desktop.sampleWallpaper = resource("album1","jpg")
  host.elapsed = 9
  host.tick()
  assertDesk("kept wallpaper change refreshes the crop", host.desktop.source?.lastPathComponent == "album1.jpg")
  try await renderDesktop(dest.appendingPathComponent("PaperPlane.jpg"), controller: host)
  host.plan.skyLines = nil
  host.plan.motif = .auto
  host.refreshComposition(reset: true)
  try await renderDesktop(dest.appendingPathComponent("Waterfall.jpg"), controller: host)
  host.plan.wallpaper = .mountain
  host.refreshComposition(reset: true)
  assertDesk("mountain reclaims the original sun and removes both extra windows",
    host.summit.scene?.ridge == true && host.skyLayer.frame == nil
      && host.skyLayer.target.window?.isVisible == false && !host.desktop.covered)
}

/// Export the local test gallery with the same composition and actual tap-zone geometry.
/// No raw scene source is committed. Maintainer fixtures are never included in a release.
@MainActor func contactSheet(_ dest: URL) throws {
  let files = ["real-2","real-9","real-0","real-8"].map { dest.appendingPathComponent($0 + ".jpg") }
  guard files.allSatisfy({ FileManager.default.fileExists(atPath: $0.path) }) else { return }
  let size = CGSize(width: 2408, height: 1358)
  try snapshot(dest.appendingPathComponent("immersive.jpg"), size: size) {
    color(0xfffcf4).setFill()
    Box(origin: .zero, size: size).fill()
    for (index,file) in files.enumerated() {
      let rect = Box(x: CGFloat(index % 2) * 1208, y: CGFloat(index / 2) * 683, width: 1200, height: 675)
      NSImage(contentsOf: file)!.draw(in: rect, from: .zero, operation: .copy, fraction: 1,
                                    respectFlipped: true, hints: [.interpolation:NSImageInterpolation.high.rawValue])
    }
  }
}
