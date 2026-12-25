import AppKit
import WebKit

@MainActor func renderSet(_ dest: URL, _ bg: NSImage) throws {
  func snap(_ name: String, _ w: Int, _ h: Int, _ draw: () -> Void) throws {
    let b = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
      isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: b)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx.cgContext, flipped: true)
    ctx.cgContext.translateBy(x: 0, y: CGFloat(h))
    ctx.cgContext.scaleBy(x: 1, y: -1)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try b.representation(using: .png, properties: [:])!.write(to: dest.appendingPathComponent(name + ".png"))
  }
  let sun = Summit(frame: Box(x: 0, y: 0, width: 344, height: 344))
  sun.horizon = true
  sun.demo = true
  sun.quiet = true
  for (w, h) in [(1920, 1080), (1440, 900), (1512, 982)] {
    for n in [0, 6, 12] {
      sun.remaining = Double(12 - n)
      sun.finished = n == 12 ? Date() : nil
      try snap("sun-\(w)-\(n)", w, h) {
        let rect = Box(x: 0, y: 0, width: w, height: h)
        FocusArt.backdrop(rect, image: bg, dusk: false, amount: 0)
        #if REFERENCE
          let (k, o) = FocusArt.fit(rect)
        #else
          let frame = Ridge.frame(rect.size)
          let k = frame.width / 344
        #endif
        let c = NSGraphicsContext.current!.cgContext
        #if REFERENCE
          c.translateBy(x: o.x + 788 * k, y: o.y + 190 * k)
        #else
          c.translateBy(x: frame.minX, y: frame.minY)
        #endif
        c.scaleBy(x: k, y: k)
        sun.clockFace()
      }
    }
  }
  let defaults = UserDefaults(suiteName: "local.FangDesk.qa." + UUID().uuidString)!
  let big = Box(x: 0, y: 0, width: 344, height: 344)
  let small = Box(x: 0, y: 0, width: 344, height: 164)
  let album = Picture(frame: small)
  album.refresh()
  let wishes = Wishes(frame: small)
  wishes.goals = Goals()
  let hour = HourCard(frame: small)
  hour.prefs = defaults
  let progress = ProgressCard(frame: big)
  progress.prefs = defaults
  let views: [(String, NSView)] = [
    ("album", album), ("wishes", wishes), ("hour", hour), ("progress", progress),
    ("month", Months(frame: small)),
  ]
  for (name, v) in views { try snap(name, 344, Int(v.bounds.height)) { v.draw(v.bounds) } }
}
#if !REFERENCE
  extension Mountain {
    func check() async {
      do {
        let args = CommandLine.arguments
        guard args.count == 5 || (args.count == 7 && args[5] == "-AppleLanguages") else { exit(64) }
        let dest = URL(fileURLWithPath: args[2], isDirectory: true)
        if args[4] == "--call-home" {
          try await checkCallHome(dest, examples: URL(fileURLWithPath: args[3], isDirectory: true))
          exit(0)
        }
        if args[4] == "--toolkit" {
          try await checkToolkit(dest, examples: URL(fileURLWithPath: args[3]).deletingLastPathComponent())
          exit(0)
        }
        if args[4] == "--desktop" {
          try checkOrganizer(dest)
          try checkNativeDesktop(dest)
          exit(0)
        }
        if args[4] == "--cards" {
          try await checkPersonalCards(dest, examples: URL(fileURLWithPath: args[3]).deletingLastPathComponent())
          exit(0)
        }
        if args[4] == "--immersion" {
          try checkImmersion(dest)
          try contactSheet(dest)
          try await checkComposedScene(dest)
          exit(0)
        }
        if args[4] == "--skies" {
          try await skyChecks(dest)
          exit(0)
        }
        if args[4] == "--experience" {
          try await v4Checks(dest, examples: URL(fileURLWithPath: args[3], isDirectory: true))
          exit(0)
        }
        let bg = NSImage(contentsOf: resource("simon-berger-twukN12EN7c-unsplash", "jpg"))!
        try renderSet(dest, bg)
        func test(_ name: String, _ pass: Bool) {
          print(pass ? "PASS" : "FAIL", name)
          fflush(stdout)
          if !pass { exit(2) }
        }
        print(
          "Screen", NSScreen.screens.first!.frame.size, "Wallpaper",
          NSWorkspace.shared.desktopImageURL(for: NSScreen.screens.first!)?.lastPathComponent
            == FocusArt.landscape, "Font", Lettering.intention(32).fontName)
        let d = UserDefaults(suiteName: "local.FangDesk.qa." + UUID().uuidString)!
        let probe = Summit(frame: Box(origin: .zero, size: Item.summit.base))
        let panel = Tile(.summit, probe)
        panel.setBox(Ridge.target)
        test("desktop alignment", probe.bounds.size == Item.summit.base && panel.frameOnDesk == Ridge.target)
        summit.prepare(d)
        summit.tap()
        test("25 min", summit.timing && summit.remaining > 1498)
        summit.tap()
        test("pause", summit.deadline == nil)
        summit.tap()
        test("resume", summit.deadline != nil)
        summit.clear()
        summit.previewSunset()
        test("12s demo", summit.demo && summit.remaining > 11)
        summit.clear()
        let board = NSPasteboard.withUniqueName()
        let md = dest.appendingPathComponent("test.md")
        try "第一句。第二句。".write(to: md, atomically: true, encoding: .utf8)
        board.writeObjects([md as NSURL])
        test("markdown drop handler", summit.accept(board) && summit.reading)
        board.releaseGlobally()
        summit.tap()
        test("play", summit.playing)
        summit.changeSpeed(300)
        summit.changeSize(60)
        test("cue controls", summit.pace == 300 && summit.cueSize == 60)
        summit.eraseText()
        let path = dest.appendingPathComponent(UUID().uuidString + ".json")
        wishes.store = Store(url: path)
        try wishes.store.update { _ in }
        wishes.refresh()
        wishes.change(0)
        test("goals", wishes.goals?.goals[0].count == 5)
        wishes.undoLast()
        test("undo", wishes.goals?.goals[0].count == 4)
        hour.prefs = d
        hour.save("写稿")
        test("hour", hour.active?.text == "写稿")
        let card = try HTMLCard(
          URL(fileURLWithPath: args[3]), Box(x: 16, y: 50, width: 344, height: 164), prefs: d)
        try await waitForCard(card)
        let title = try await card.web.evaluateJavaScript("document.querySelector('h2').textContent")
        print(title ?? "missing")
        test("external HTML", title as? String == args[4])
        let img = try await card.web.takeSnapshot(configuration: nil)
        try NSBitmapImageRep(data: img.tiffRepresentation!)!.representation(using: .png, properties: [:])!
          .write(to: dest.appendingPathComponent("html.png"))
        let value = try await card.web.evaluateJavaScript(
          "document.querySelector('button').click();document.querySelector('button').textContent")
        test("JS click", (value as? String)?.hasPrefix("✓") == true)
        card.stop()
        let examples = URL(fileURLWithPath: args[3]).deletingLastPathComponent()
        try await checkCallHome(dest, examples: examples)
        try await checkPersonalCards(dest, examples: examples)
        try gallery(dest, examples: examples)
        try checkRails(dest)
        try checkOrganizer(dest)
        try checkNativeDesktop(dest)
        try await checkPort(dest, examples: examples)
        try await exercise(dest, examples: examples)
        try await runDesktops(dest, examples: examples)
        try checkImmersion(dest)
        try await checkComposedScene(dest)
        try await skyChecks(dest)
        try await v4Checks(dest, examples: examples)
        try await checkSolo(dest, examples: examples)
        try await checkCoexistence(dest, examples: examples)
        try await checkToolkit(dest, examples: examples)
        exit(0)
      } catch {
        print(error)
        exit(1)
      }
    }
  }
#endif
