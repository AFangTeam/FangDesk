import AppKit
import WebKit

@MainActor func assertDesk(_ name: String, _ ok: Bool) {
  print(ok ? "PASS" : "FAIL", name)
  fflush(stdout)
  if !ok { exit(2) }
}

@MainActor func waitForCard(_ card: HTMLCard) async throws {
  for _ in 0..<120 {
    if card.state == .ready,
      let yes = try await card.web.evaluateJavaScript(
        "!!document.querySelector('button') && !document.querySelector('button').disabled") as? Bool, yes
    {
      return
    }
    try await Task.sleep(nanoseconds: 50_000_000)
  }
  throw SetupIssue("Timed out waiting for the sample card")
}

@MainActor func snapshot(_ url: URL, size: CGSize, draw: () -> Void) throws {
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  let ctx = NSGraphicsContext(bitmapImageRep: rep)!
  NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx.cgContext, flipped: true)
  ctx.cgContext.translateBy(x: 0, y: size.height)
  ctx.cgContext.scaleBy(x: 1, y: -1)
  draw()
  NSGraphicsContext.restoreGraphicsState()
  let type: NSBitmapImageRep.FileType = url.pathExtension == "jpg" ? .jpeg : .png
  try rep.representation(using: type, properties: [.compressionFactor: 0.93])!.write(to: url)
}

@MainActor func stage(_ dest: URL, examples: URL, plan: DeskPlan) throws -> Profile {
  let id = UUID().uuidString
  let dir = dest.appendingPathComponent("Profiles/" + id)
  let cards = dir.appendingPathComponent("Widgets")
  try FileManager.default.createDirectory(at: cards, withIntermediateDirectories: true)
  try JSONEncoder().encode(plan).write(to: dir.appendingPathComponent("setup.json"))
  if plan.wallpaper == .image {
    try FileManager.default.copyItem(
      at: resource("album1", "jpg"), to: dir.appendingPathComponent("Wallpaper.image"))
  }
  if let specs = plan.cards {
    for def in specs {
      try FileManager.default.copyItem(
        at: examples.appendingPathComponent(def.file), to: cards.appendingPathComponent(def.file))
    }
  } else if plan.mode == .create && plan.version == 1 {
    try FileManager.default.copyItem(
      at: examples.appendingPathComponent("Reading.html"), to: cards.appendingPathComponent("Reading.html"))
  }
  try id.write(to: dest.appendingPathComponent("Current"), atomically: true, encoding: .utf8)
  return try Profile.load(home: dest)
}

@MainActor func exercise(_ dest: URL, examples: URL) async throws {
  let initial = NSScreen.screens.first.flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }
  var gift = try JSONDecoder().decode(
    DeskPlan.self, from: Data(contentsOf: examples.appendingPathComponent("gift.json")))
  // A legacy profile can still load and open its letter, without painting arbitrary strokes.
  gift.motif = .drawing
  gift.drawing = [[[5, 50], [95, 50]]]
  for mode in [Route.classic, .create, .gift] {
    for wallpaper in [WallpaperChoice.keep, .mountain] {
      var plan = mode == .gift ? gift : DeskPlan(version: 1, mode: mode, wallpaper: wallpaper)
      plan.wallpaper = wallpaper
      let profile = try stage(dest, examples: examples, plan: plan)
      let prefs = try profile.initialize()
      let test = Mountain()
      try test.launch(profile, prefs)
      guard let scene = test.summit.scene else { throw SetupIssue("No scene") }
      let name = mode.rawValue + " " + wallpaper.rawValue
      assertDesk(name + " layer", test.desktop.covered == (wallpaper == .mountain))
      assertDesk(
        name + " loaded", test.ready && test.tiles.count == 6 && test.tiles[.summit]?.isVisible == true)
      if wallpaper == .mountain && mode != .gift && scene.ridge {
        assertDesk(name + " ridge placement", test.summit.horizon)
      }
      if mode == .create {
        guard let card = test.custom.first else { throw SetupIssue("Missing card") }
        try await waitForCard(card)
        assertDesk(name + " web panel", card.panel.isVisible)
        _ = try await card.web.evaluateJavaScript("document.querySelector('button').click()")
        _ = try await card.web.callAsyncJavaScript(
          "return await FangDesk.load()", arguments: [:], in: nil, contentWorld: .page)
        test.reloadCards()
        let next = test.custom[0]
        try await waitForCard(next)
        let value = try await next.web.evaluateJavaScript("document.querySelector('button').textContent")
        assertDesk(name + " JS state across reload", (value as? String)?.hasPrefix("✓") == true)
        let limited = try await next.web.callAsyncJavaScript(
          "try { await FangDesk.save('x'.repeat(20000));return false } catch {return true}",
          arguments: [:], in: nil, contentWorld: .page)
        assertDesk(name + " oversized state rejected", limited as? Bool == true)
        let net = try await next.web.callAsyncJavaScript(
          "try { await fetch('data:text/plain,blocked');return false } catch {return true}",
          arguments: [:], in: nil, contentWorld: .page)
        assertDesk(name + " CSP blocks fetch", net as? Bool == true)
      }
      if mode == .gift {
        assertDesk(
          name + " keeps letter, replaces legacy sticker",
          scene.selectable.contains(scene.motif) && test.summit.plan?.message == gift.message && scene.adjusted)
        assertDesk(name + " words", test.wishes.goals?.words == gift.words)
      }
      let tile = test.tiles[.summit]!
      let p = test.summit.convert(Pt(x: 172, y: 222), to: nil)
      for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let event = NSEvent.mouseEvent(
          with: type, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
          windowNumber: tile.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        tile.sendEvent(event)
      }
      assertDesk(
        name + " real click handler", test.summit.timing && test.focus.showing && test.session.presenting)
      test.togglePeek()
      assertDesk(name + " show desktop", test.summit.deadline != nil && test.session.peeking)
      test.summit.tap()
      assertDesk(name + " pause", test.summit.timing && test.summit.deadline == nil)
      test.summit.tap()
      assertDesk(name + " resume", test.summit.deadline != nil && test.focus.showing)
      test.summit.clear()
      if mode == .gift {
        let mail = test.summit.convert(Pt(x: 281, y: 137), to: nil)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
          let event = NSEvent.mouseEvent(
            with: type, location: mail, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: tile.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
          tile.sendEvent(event)
        }
        assertDesk(name + " envelope click starts gift", test.summit.demo)
      } else {
        test.summit.previewSunset()
      }
      if mode == .gift && wallpaper == .keep {
        try await Task.sleep(nanoseconds: 12_300_000_000)
        assertDesk(
          "real time 12s animation finished",
          test.summit.demo && test.summit.finished != nil && test.summit.remaining == 0)
      }
      test.summit.clear()
      test.chooseWallpaper(wallpaper == .keep ? .mountain : .keep)
      assertDesk(name + " switch layer", test.desktop.covered == (wallpaper == .keep))
      test.chooseWallpaper(wallpaper)
      test.report()
      let status =
        try JSONSerialization.jsonObject(
          with: Data(contentsOf: profile.folder.appendingPathComponent("status.json"))) as! [String: Any]
      assertDesk(
        name + " receipt", status["status"] as? String == "ready" && status["profile"] as? String == profile.id)
      test.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
      test.focus.retire(animated: false)
      for tile in test.tiles.values { tile.orderOut(nil) }
      for card in test.custom { card.stop() }
      NSStatusBar.system.removeStatusItem(test.status)
      assertDesk(
        name + " restored",
        !test.desktop.covered
          && NSScreen.screens.first.flatMap { NSWorkspace.shared.desktopImageURL(for: $0) } == initial)
      prefs.removePersistentDomain(forName: profile.suite)
      FD.active = nil
      Ridge.active = nil
    }
  }
  let invalid = DeskPlan(version: 1, mode: .gift, wallpaper: .keep)
  assertDesk("gift requires a personal message", (try? invalid.validate()) == nil)
  var bad = gift
  bad.drawing = [[[99, 0], [30, 200]]]
  assertDesk("out-of-range drawing rejected", (try? bad.validate()) == nil)
  let link = dest.appendingPathComponent("Link.html")
  try FileManager.default.createSymbolicLink(
    at: link, withDestinationURL: examples.appendingPathComponent("Reading.html"))
  assertDesk("symlink rejected", (try? FD.read(link, maxBytes: 524288)) == nil)
}

@MainActor func gallery(_ dest: URL, examples: URL) throws {
  let size = CGSize(width: 1600, height: 1000)
  let rect = Box(origin: .zero, size: size)
  let example = try JSONDecoder().decode(
    DeskPlan.self, from: Data(contentsOf: examples.appendingPathComponent("gift.json")))
  let sun = Summit(frame: Box(origin: .zero, size: Item.summit.base))
  let suite = "local.FangDesk.test." + UUID().uuidString
  let prefs = UserDefaults(suiteName: suite)!
  defer { prefs.removePersistentDomain(forName: suite) }
  sun.prepare(prefs)
  for (index, motif) in [Motif.sun, .moon, .kite, .lantern, .constellation, .drawing, .drawing].enumerated() {
    let url =
      index == 0
      ? resource("simon-berger-twukN12EN7c-unsplash", "jpg")
      : resource("album" + String([0, 1, 4, 0, 2, 3, 3][index]), "jpg")
    let image = NSImage(contentsOf: url)!
    var plan = motif == .drawing ? example : DeskPlan(version: 1, mode: .classic, wallpaper: .keep)
    plan.motif = motif
    if motif == .drawing { plan.drawing = [[[5, 50], [95, 50]]] }
    let sample = SkySample(url, canvas: size)
    let scene = Composition.build(size: size, plan: plan, original: index == 0, sample: sample)
    sun.scene = scene
    sun.plan = plan
    sun.horizon = scene.ridge
    sun.quiet = false
    sun.demo = index == 6
    sun.remaining = 0
    sun.yearWords = (plan.words ?? Goals().words).joined(separator: "   ")
    try snapshot(dest.appendingPathComponent("design-\(index).jpg"), size: size) {
      let s = image.size
      let k = max(size.width / s.width, size.height / s.height)
      let b = Box(
        x: rect.midX - s.width * k / 2, y: rect.midY - s.height * k / 2, width: s.width * k,
        height: s.height * k)
      image.draw(
        in: b, from: .zero, operation: .copy, fraction: 1, respectFlipped: true,
        hints: [.interpolation: NSImageInterpolation.high.rawValue])
      let ctx = NSGraphicsContext.current!.cgContext
      @MainActor func show(_ card: NSView, _ frame: Box, _ radius: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: frame.minX, y: frame.minY)
        ctx.scaleBy(x: frame.width / card.bounds.width, y: frame.height / card.bounds.height)
        NSBezierPath(roundedRect: card.bounds, xRadius: radius, yRadius: radius).addClip()
        if let s = card as? Summit { s.clockFace() } else { card.draw(card.bounds) }
        ctx.restoreGState()
      }
      show(sun, scene.frame, 0)
      let small = Box(x: 0, y: 0, width: 344, height: 164)
      let big = Box(x: 0, y: 0, width: 344, height: 344)
      let album = Picture(frame: small)
      album.refresh()
      let wishes = Wishes(frame: small)
      wishes.goals = Goals()
      if let goals = plan.goals {
        wishes.goals?.goals = goals
        wishes.goals?.words = plan.words!
      }
      let hour = HourCard(frame: small)
      hour.prefs = prefs
      let progress = ProgressCard(frame: big)
      progress.prefs = prefs
      show(Months(frame: small), small.offsetBy(dx: 16, dy: 70), 22)
      show(hour, small.offsetBy(dx: 16, dy: 250), 22)
      show(album, small.offsetBy(dx: 16, dy: 430), 22)
      show(wishes, small.offsetBy(dx: 16, dy: 610), 22)
      show(progress, big.offsetBy(dx: 1240, dy: 70), 22)
    }
  }
  let keep = DeskPlan(version: 1, mode: .classic, wallpaper: .keep)
  var seen = Set<String>()
  for n in 0..<5 {
    let sample = SkySample(resource("album\(n)", "jpg"), canvas: size)
    let layout = Composition.build(size: size, plan: keep, original: false, sample: sample)
    print("Sample", n, layout.motif.rawValue, layout.dark, layout.frame.origin)
    assertDesk("readable wallpaper \(n)", layout.analyzed && rect.contains(layout.frame))
    seen.insert(layout.motif.rawValue)
  }
  assertDesk("different wallpapers trigger different motifs", seen.count >= 2)
  let noFile = Composition.build(size: size, plan: keep, original: false, sample: nil)
  assertDesk(
    "unreadable wallpaper uses an explicit fallback", !noFile.analyzed && noFile.motif == .glint)
  let blocked = Composition.build(
    size: size, plan: keep, original: false, sample: nil,
    obstacles: [Box(x: noFile.frame.midX - 30, y: noFile.frame.midY - 30, width: 60, height: 60)])
  assertDesk("other widgets cannot push clock sideways", abs(blocked.frame.midX - noFile.frame.midX) < 0.001)
  var letter = example
  letter.placement = [0.57, 0.36]
  let manual = Composition.build(size: size, plan: letter, original: false, sample: nil)
  assertDesk(
    "legacy profile preserves the axis",
    manual.motif == .glint && manual.adjusted && abs(manual.frame.midX - size.width / 2) < 0.001)
  for screen in [
    CGSize(width: 1280, height: 720), CGSize(width: 1440, height: 900), CGSize(width: 1512, height: 982),
    CGSize(width: 1920, height: 1080), CGSize(width: 3440, height: 1440), CGSize(width: 1080, height: 1920),
  ] {
    let scene = Composition.build(size: screen, plan: keep, original: false, sample: nil)
    let whole = Box(origin: .zero, size: screen)
    let pos = (scene.frame.minY + scene.frame.height * 222 / 344) / screen.height
    assertDesk("upper center \(Int(screen.width))", whole.contains(scene.frame) && (0.30...0.48).contains(pos))
  }
}
