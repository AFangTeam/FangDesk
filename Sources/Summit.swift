import AppKit
import UniformTypeIdentifiers

struct Cue {
  let phrase: String
  let beats: Double
  static func parse(_ text: String) -> [Cue] {
    var list = [Cue]()
    var line = ""
    var units = 0.0
    var word = false
    let stop = "。！？!?；;\n\r"
    let comma = "，、,：:…"
    func add(_ rest: Double) {
      let value = line.trimmingCharacters(in: .whitespacesAndNewlines)
      if !value.isEmpty { list.append(Cue(phrase: value, beats: max(2, units + rest))) }
      line = ""
      units = 0
      word = false
    }
    for c in text.prefix(20000) {
      if c.isNewline {
        add(1.2)
        continue
      }
      if line.count >= 13 && !(c.isPunctuation || (word && c.isASCII && c.isLetter && line.count < 20)) {
        add(0)
      }
      if line.isEmpty && c.isWhitespace { continue }
      line.append(c)
      if c.isASCII && c.isLetter {
        units += word ? 0 : 1.6
        word = true
      } else {
        word = false
        if !c.isWhitespace && !c.isPunctuation { units += 1 }
      }
      if stop.contains(c) {
        add(1.5)
      } else if comma.contains(c) {
        if line.count >= 4 { add(0.85) } else { units += 0.85 }
      } else if c == "." && line.count > 4 {
        add(1)
      }
    }
    add(0.85)
    return list
  }
}

final class Summit: NSView {
  let umber = color(0x512c31), sand = color(0x763b2c)
  var storage: UserDefaults!
  var scene: Composition?
  var detached = false
  var refreshArt: (() -> Void)?
  var artHover = false { didSet { if artHover != oldValue { needsDisplay = true } } }
  var plan: DeskPlan?
  var backdrop: URL?
  var horizon = false, over = false, lit = false, quiet = false
  var minutes = 25, pace = 240
  static let rates = 80...480, sizes = 36...80
  var cueSize = 56
  var reader: CuePanel?
  var readSeconds = 0.0
  var timeLeft: Double { max(0, (edges.last ?? 0) - cursor) * 60 / Double(pace) }
  var atEnd: Bool { reading && cursor >= (edges.last ?? 0) }
  var deadline: Date?, remaining: Double = 0, finished: Date?
  var timing: Bool { deadline != nil || remaining > 0 }
  var cues = [Cue](), edges = [Double]()
  var cursor = 0.0, from: Date?, forget: Date?, clock: Timer?
  var reading: Bool { !cues.isEmpty }
  var playing: Bool { from != nil }
  var phrase: Int { min(cues.count - 1, edges.firstIndex(where: { $0 > cursor }) ?? cues.count) }
  var seconds: Double { (edges.last ?? 0) * 60 / Double(pace) }
  var note = "", noteEnd = Date.distantPast
  var lastMinute = -1
  var giftRect: Box { Box(x: 250, y: 118, width: 62, height: 38) }
  var primaryAction: ((SkyAction) -> Void)?
  var primaryTitle: String {
    if plan?.action == .card {
      switch plan?.target {
      case "Letter.html": return L10n.text("拆信或收好")
      case "NextTrain.html": return L10n.text("切换要赶的班次")
      case "Pack.html": return L10n.text("看看还缺什么")
      case "CallHome.html": return L10n.text("找个时间打回家")
      default: break
      }
    }
    return (plan?.action ?? .focus).title(minutes)
  }
  var hasLetter: Bool { plan?.hasLetter == true && !timing && !demo && !reading && finished == nil }
  var hover: NSTrackingArea?
  var returnToScene: (() -> Void)?
  var sceneVisible = false
  var focusLine: String?
  var finale: Bool { finished != nil && !demo }
  var yearWords = L10n.text("聚焦   造物   出发   留白")
  var effect: ((Bool) -> Void)?
  var style = 0
  var demo = false, demoTimer: Timer?
  var spot: Box = .zero
  static let wall: [Double] = [
    329, 329, 329, 329, 329, 329, 329, 329, 329, 329, 329, 329, 329, 328, 328, 328, 328, 328, 328, 328, 327,
    326, 326, 326, 326, 326, 326, 326, 325, 326, 326, 326, 326, 326, 326, 326, 326, 327, 327, 328, 328, 328,
    327, 327, 326, 326, 325, 325, 325, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324,
    324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 324, 325, 325, 324, 323, 322, 321,
    321, 321, 321, 322, 322, 322, 321, 321, 321, 321, 322, 323, 323, 323, 323, 323, 322, 322, 321, 321, 320,
    319, 318, 317, 317, 317, 316, 316, 316, 315, 315, 315, 314, 314, 314, 314, 314, 314, 314, 314, 315, 316,
    316, 317, 317, 318, 318, 317, 316, 315, 314, 314, 314, 313, 313, 312, 311, 311, 310, 309, 309, 309, 309,
    309, 309, 309, 309, 309, 309, 309, 309, 310, 309, 309, 309, 309, 309, 309, 309, 309, 309, 310, 310, 309,
    309, 310, 310, 312, 313, 315, 315, 315, 316, 317, 318, 320, 322, 323, 323, 324, 325, 326, 327, 330, 332,
    333, 335, 336, 337, 338, 340, 341, 340, 337, 335, 333, 331, 330, 326, 324, 322, 320, 319, 318, 316, 314,
    313, 312, 312, 313, 313, 313, 314, 314, 314, 314, 313, 313, 313, 314, 314, 314, 314, 313, 312, 312, 311,
    311, 310, 310, 309, 309, 308, 308, 308, 307, 307, 307, 307, 307, 307, 307, 307, 306, 306, 305, 305, 304,
    304, 303, 303, 303, 303, 303, 303, 304, 305, 306, 307, 308, 309, 310, 310, 311, 311, 312, 313, 314, 315,
    315, 315, 314, 313, 312, 311, 310, 310, 309, 309, 309, 310, 310, 311, 312, 313, 314, 314, 314, 314, 313,
    312, 312, 311, 311, 311, 311, 311, 311, 310, 309, 308, 308, 308, 307, 305, 304, 302, 301, 301, 301, 301,
    301, 301, 302, 302, 303, 303, 303, 304, 304, 304, 305, 305, 306, 306, 307, 307, 308, 308, 309, 310, 310,
    310, 309, 308, 307, 306, 305, 304, 304, 303,
  ]
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  func prepare(_ defaults: UserDefaults) {
    storage = defaults
    if Self.rates.contains(defaults.integer(forKey: "cueSpeed")) { pace = defaults.integer(forKey: "cueSpeed") }
    if Self.sizes.contains(defaults.integer(forKey: "cueSize")) {
      cueSize = defaults.integer(forKey: "cueSize")
    }
    if [5, 15, 25, 45, 60, 90].contains(defaults.integer(forKey: "sunDuration")) {
      minutes = defaults.integer(forKey: "sunDuration")
    }
    style = defaults.integer(forKey: "sunTypography")
    quiet = false
    if let date = defaults.object(forKey: "sunUntil") as? Date, date > Date() {
      deadline = date
      remaining = date.timeIntervalSinceNow
    } else {
      remaining = defaults.double(forKey: "sunLeft")
    }
    registerForDraggedTypes([.string, .fileURL])
    setAccessibilityElement(true)
    setAccessibilityRole(.button)
    setAccessibilityLabel(skyTitle + "，" + primaryTitle + (plan?.enablesReading == false ? "" : L10n.text("，拖入文案试读")))
    pulse()
  }
  func save() {
    storage.set(style, forKey: "sunTypography")
    storage.set(demo ? nil : deadline, forKey: "sunUntil")
    storage.set(!demo && deadline == nil ? remaining : 0, forKey: "sunLeft")
    storage.set(minutes, forKey: "sunDuration")
    storage.set(pace, forKey: "cueSpeed")
    storage.set(quiet, forKey: "quietSun")
  }
  func syncHorizon(_ b: Box) {
    let screen = NSScreen.screens.first
    let matching =
      scene?.ridge
      ?? (screen.flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }?.lastPathComponent
        == FocusArt.landscape)
    let use = matching && abs(b.minX - Ridge.target.minX) < 1 && abs(b.minY - Ridge.target.minY) < 1
    if horizon != use {
      horizon = use
      needsDisplay = true
    }
    spot = b
  }
  func previewSunset() {
    guard !reading && !timing else { return }
    clear()
    demo = true
    remaining = 12
    deadline = Date().addingTimeInterval(12)
    let t = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated { self?.pulse() }
    }
    demoTimer = t
    RunLoop.main.add(t, forMode: .common)
    pulse()
  }
  func stopDemo() {
    demoTimer?.invalidate()
    demoTimer = nil
    demo = false
  }
  func begin(_ n: Int) {
    guard !reading else { return }
    stopDemo()
    minutes = n
    remaining = Double(n * 60)
    deadline = Date().addingTimeInterval(remaining)
    finished = nil
    note = ""
    save()
    pulse()
    effect?(false)
  }
  func clear() {
    stopDemo()
    deadline = nil
    remaining = 0
    finished = nil
    note = ""
    save()
    needsDisplay = true
    effect?(false)
  }
  func message(_ str: String) {
    note = str
    noteEnd = Date().addingTimeInterval(3)
    needsDisplay = true
    reader?.refresh()
  }
  func pulse() {
    defer { if demo { refreshArt?() } }
    let now = Date()
    let minute = Int(now.timeIntervalSince1970 / 60)
    if let end = deadline {
      remaining = max(0, end.timeIntervalSince(now))
      if remaining <= 0 {
        deadline = nil
        finished = now
        demoTimer?.invalidate()
        demoTimer = nil
        save()
        effect?(true)
        if demo {
          needsDisplay = true
          return
        }
        NSAccessibility.post(
          element: self, notification: .announcementRequested, userInfo: [.announcement: L10n.text("本轮专注结束")])
      }
      needsDisplay = true
    }
    if let d = finished, now.timeIntervalSince(d) > (demo ? (plan?.message == nil ? 3 : 7) : 10) { clear() }
    if !note.isEmpty && now >= noteEnd {
      note = ""
      needsDisplay = true
      reader?.refresh()
    }
    if let f = forget, now > f { eraseText() }
    if minute != lastMinute {
      lastMinute = minute
      needsDisplay = true
    }
  }
  func tap() {
    if demo {
      clear()
      return
    }
    if reading {
      if playing {
        advance()
        pauseReading()
      } else {
        if atEnd {
          cursor = 0
          readSeconds = 0
        }
        from = Date()
        forget = nil
        let t = Timer(timeInterval: 0.06, repeats: true) { [weak self] _ in
          MainActor.assumeIsolated { self?.advance() }
        }
        clock = t
        RunLoop.main.add(t, forMode: .common)
      }
      reader?.refresh()
    } else if let date = deadline {
      remaining = max(0, date.timeIntervalSinceNow)
      deadline = nil
      save()
    } else if remaining > 0 {
      deadline = Date().addingTimeInterval(remaining)
      save()
    } else if finished != nil {
      clear()
    } else {
      if let action = plan?.action, action != .focus, let primaryAction {
        primaryAction(action)
      } else {
        begin(minutes)
      }
    }
    needsDisplay = true
    effect?(false)
  }
  override func accessibilityPerformPress() -> Bool {
    tap()
    return true
  }
  func keepDraft() {
    if reading && !playing { forget = Date().addingTimeInterval(atEnd ? 30 : 180) }
  }
  func pauseReading() {
    clock?.invalidate()
    clock = nil
    from = nil
    keepDraft()
    reader?.refresh()
  }
  func advance() {
    guard let anchor = from, let end = edges.last else { return }
    let now = Date()
    let delta = now.timeIntervalSince(anchor)
    if delta > 6 {
      pauseReading()
      return
    }
    let left = timeLeft
    let step = min(max(0, delta), left)
    readSeconds += step
    cursor = step >= left ? end : min(end, cursor + step * Double(pace) / 60)
    from = now
    if cursor >= end { pauseReading() } else { reader?.refresh() }
  }
  func changeSpeed(_ speed: Int) {
    // First account for playback at the old rate. Never recompute elapsed time
    // from the new rate: doing so would make the time jump during a take.
    if playing { advance() }
    pace = min(Self.rates.upperBound, max(Self.rates.lowerBound, speed))
    storage?.set(pace, forKey: "cueSpeed")
    keepDraft()
    reader?.refresh()
  }
  func changeSize(_ value: Int) {
    cueSize = min(Self.sizes.upperBound, max(Self.sizes.lowerBound, value))
    storage?.set(cueSize, forKey: "cueSize")
    keepDraft()
    reader?.fit()
  }
  func step(_ delta: Int) {
    guard reading else { return }
    let i = min(cues.count - 1, max(0, phrase + delta))
    cursor = i == 0 ? 0 : edges[i - 1]
    readSeconds = cursor * 60 / Double(pace)
    pauseReading()
  }
  func rewind() {
    guard reading else { return }
    cursor = 0
    readSeconds = 0
    pauseReading()
  }
  func eraseText() {
    guard reading else { return }
    pauseReading()
    forget = nil
    cursor = 0
    readSeconds = 0
    cues = []
    edges = []
    reader?.dismiss()
    reader = nil
    window?.ignoresMouseEvents = false
    needsDisplay = true
    effect?(false)
  }
  func read(_ content: String) -> Bool {
    guard !timing else {
      message(L10n.text("请先结束专注"))
      return false
    }
    guard content.utf8.count <= 80000 && content.count <= 20000 else {
      message(L10n.text("请分段拖入，最多两万字"))
      return false
    }
    let lines = Cue.parse(content)
    guard !lines.isEmpty else {
      message(L10n.text("没有可试读的文字"))
      return false
    }
    if reading { pauseReading() } else { clear() }
    cursor = 0
    readSeconds = 0
    note = ""
    var total = 0.0
    cues = lines
    edges = lines.map {
      total += $0.beats
      return total
    }
    keepDraft()
    needsDisplay = true
    if let host = window {
      host.ignoresMouseEvents = true
      if reader == nil { reader = CuePanel(self) }
      reader?.present()
    }
    effect?(false)
    return true
  }
  func paste() {
    if let s = NSPasteboard.general.string(forType: .string) { _ = read(s) } else { message(L10n.text("请先复制文案")) }
  }
  func file(_ board: NSPasteboard) -> URL? {
    guard
      let all = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
      all.count == 1,
      let u = all.first, ["txt", "md", "markdown"].contains(u.pathExtension.lowercased())
    else { return nil }
    return u
  }
  func accept(_ board: NSPasteboard) -> Bool {
    guard plan?.enablesReading != false else { return false }
    if board.types?.contains(.fileURL) == true {
      guard let url = file(board),
        let attr = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
        attr.isRegularFile == true, (attr.fileSize ?? .max) <= 80000,
        let content = try? String(contentsOf: url, encoding: .utf8)
      else {
        message(L10n.text("需要 UTF-8 的短文稿"))
        return false
      }
      return read(content)
    }
    if let s = board.string(forType: .string) { return read(s) }
    return false
  }
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    let pb = sender.draggingPasteboard
    guard plan?.enablesReading != false, !timing,
      pb.types?.contains(.fileURL) == true ? file(pb) != nil : pb.types?.contains(.string) == true
    else { return [] }
    lit = true
    needsDisplay = true
    return .copy
  }
  override func draggingExited(_ sender: NSDraggingInfo?) {
    lit = false
    needsDisplay = true
  }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    lit = false
    over = false
    needsDisplay = true
    return accept(sender.draggingPasteboard)
  }
  override func draggingEnded(_ sender: NSDraggingInfo) {
    lit = false
    needsDisplay = true
  }
  override func mouseDown(with e: NSEvent) {
    guard e.clickCount == 1 else { return }
    let p = convert(e.locationInWindow, from: nil)
    if timing && !demo && deadline != nil && !sceneVisible && p.y < 143, let restore = returnToScene {
      restore()
      return
    }
    guard !reading else { return }
    if hasLetter && giftRect.contains(p) {
      previewSunset()
      return
    }
    if timing || finished != nil || (p.y < 168 && p.x > 32 && p.x < 312) || hypot(p.x - 172, p.y - 234) < 89 {
      tap()
    }
  }
  override func updateTrackingAreas() {
    if let t = hover { removeTrackingArea(t) }
    let t = NSTrackingArea(
      rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self, userInfo: nil)
    hover = t
    addTrackingArea(t)
    super.updateTrackingAreas()
  }
  override func mouseEntered(with e: NSEvent) {
    over = true
    needsDisplay = true
  }
  override func mouseExited(with e: NSEvent) {
    over = false
    needsDisplay = true
  }
  func time(_ seconds: Double) -> String {
    let t = max(0, Int(ceil(seconds)))
    return String(format: "%02d:%02d", t / 60, t % 60)
  }
  func inked(
    _ s: String, _ y: Double, _ font: NSFont, _ tracking: Double, _ paint: NSColor,
    clock: Bool = false, split: Bool? = nil
  ) {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    if split == nil, let left = scene?.leftInkIsLight {
      let ctx = NSGraphicsContext.current!.cgContext
      for (edge, bright) in [(0.0,left),(172.0,!left)] {
        ctx.saveGState()
        ctx.clip(to: Box(x: edge, y: 0, width: 172, height: 344))
        inked(s, y, font, tracking, paint, clock: clock, split: bright)
        ctx.restoreGState()
      }
      return
    }
    let ink = split.map { $0 ? color(0xfff9ee) : color(0x142432) } ?? headline
    let tint = scene?.ridge == false ? ink.withAlphaComponent(paint.alphaComponent) : paint
    let a = NSMutableAttributedString(
      string: s, attributes: [.font: font, .foregroundColor: tint, .kern: tracking])
    if a.length > 0 { a.removeAttribute(.kern, range: NSRange(location: a.length - 1, length: 1)) }
    if scene?.ridge == false {
      // Contrast follows the individual glyphs, even on a patterned wallpaper.
      let busy = scene?.busy == true
      let strong = scene?.strongContrast == true && split == nil
      let contrast = (split ?? lightInk) ? NSColor.black : NSColor.white
      if strong {
        // An optical halo stays soft at all edges, even on a high-frequency pattern.
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.saveGState()
        ctx.translateBy(x: 172, y: y)
        ctx.scaleBy(x: 1, y: min(0.45, font.pointSize * 1.15 / 156 + 0.035))
        NSGradient(colors: [contrast.withAlphaComponent(0.92 * paint.alphaComponent),
                            contrast.withAlphaComponent(0.67 * paint.alphaComponent),
                            contrast.withAlphaComponent(0)],
                   atLocations: [0,0.68,1], colorSpace: .sRGB)!
          .draw(fromCenter: .zero, radius: 0, toCenter: .zero, radius: 170, options: [])
        ctx.restoreGState()
      }
      let shade = NSShadow()
      shade.shadowColor = contrast.withAlphaComponent(strong ? 0.98 : busy ? 0.84 : 0.34)
      shade.shadowBlurRadius = strong ? 3.3 : busy ? 4.5 : 6
      shade.shadowOffset = .zero
      shade.set()
      if strong {
        let edge: [NSAttributedString.Key: Any] = [
          .strokeWidth: -min(1.5, max(0.55, font.pointSize / 65)),
          .strokeColor: contrast.withAlphaComponent(tint.alphaComponent * 0.92),
        ]
        if clock, let offsets = Lettering.timeCells(s, font, tracking: tracking) {
          for (digit, offset) in zip(s, offsets) {
            var attrs = edge
            attrs[.foregroundColor] = tint
            attrs[.font] = font
            let run = NSAttributedString(string: String(digit), attributes: attrs)
            run.draw(at: Pt(x: 172 + offset - run.size().width / 2, y: y - run.size().height / 2))
          }
          return
        }
        a.addAttributes(edge, range: NSRange(location: 0, length: a.length))
      }
    }
    if clock && Lettering.clock(s, at: Pt(x: 172, y: y), font: font, color: tint, tracking: tracking) { return }
    let size = a.size()
    let scale = min(1, 315 / max(1, size.width))
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: 172, y: y)
    ctx.scaleBy(x: scale, y: scale)
    a.draw(at: Pt(x: -size.width / 2, y: -size.height / 2))
    NSGraphicsContext.restoreGraphicsState()
  }
  func bird(_ x: Double, _ y: Double, _ k: Double, _ angle: Double, _ opacity: Double) {
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: x, y: y)
    ctx.rotate(by: angle)
    let beat = demo ? 0.65 + 0.55 * sin((12 - remaining) * 6.0 + k * 48) : 1
    ctx.scaleBy(x: k, y: k * beat)
    let p = NSBezierPath()
    p.move(to: Pt(x: -13, y: -3.6))
    p.curve(to: Pt(x: 0, y: -0.45), controlPoint1: Pt(x: -6, y: -4.1), controlPoint2: Pt(x: -3.5, y: -2.6))
    p.curve(to: Pt(x: 11, y: -6.8), controlPoint1: Pt(x: 2.6, y: -5.1), controlPoint2: Pt(x: 6.2, y: -6.6))
    p.curve(to: Pt(x: 1.0, y: 0.8), controlPoint1: Pt(x: 5, y: -4.3), controlPoint2: Pt(x: 4, y: -0.9))
    p.line(to: Pt(x: -0.1, y: 2.2))
    p.line(to: Pt(x: -1.3, y: 0.6))
    p.curve(to: Pt(x: -13, y: -3.6), controlPoint1: Pt(x: -5, y: -2), controlPoint2: Pt(x: -6.7, y: -2.5))
    color(0x5c3732, opacity).setFill()
    p.fill()
    NSGraphicsContext.restoreGraphicsState()
  }
  func scenery(_ fraction: Double, aligned: Bool? = nil) {
    let horizon = aligned ?? self.horizon
    let t = max(0, min(1, fraction))
    if let scene, !scene.ridge {
      if let field = scene.field {
        let c = NSGraphicsContext.current!.cgContext
        c.saveGState()
        let k = aligned == nil ? 0.755 : 0.77
        c.translateBy(x: 172 - 220 * k, y: scene.markY - 96 * k)
        c.scaleBy(x: k, y: k)
        paintField(field, progress: t, response: 0, focus: aligned != nil)
        c.restoreGState()
        return
      }
      design(scene, t, focus: aligned != nil)
      return
    }
    if demo && plan?.mode == .gift && t > 0.92 { return }
    NSGraphicsContext.saveGraphicsState()
    if horizon {
      let path = NSBezierPath()
      path.move(to: .zero)
      for (i, y) in Self.wall.enumerated() { path.line(to: Pt(x: Double(i), y: y - 0.6)) }
      path.line(to: Pt(x: 344, y: 0))
      path.close()
      path.addClip()
    }
    let x = 172.0
    let y = (horizon ? 236 : 222) + (horizon ? 173 : 42) * pow(t, 1.18)
    let radius = (horizon ? 81.5 : 71.0) * (horizon ? 1 : 1 - t * 0.86)
    let p = Pt(x: x, y: y)
    let halo = NSGradient(colors: [color(0xfff9b9, 0.71), color(0xffef97, 0.43), color(0xffe69c, 0)])!
    halo.draw(fromCenter: p, radius: 0, toCenter: p, radius: 158, options: [])
    let circle = Box(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
    let disc = NSBezierPath(ovalIn: circle)
    let fg = color(scene?.palette.first ?? 0xfffcde).blended(withFraction: 0.64 * t, of: color(0xffdc8a))!
    let bg = color(scene?.palette.last ?? 0xffedab).blended(withFraction: 0.94 * t, of: color(0xff8044))!
    let glow = NSShadow()
    glow.shadowColor = color(0xffed98, 0.93)
    glow.shadowOffset = .zero
    glow.shadowBlurRadius = 15
    glow.set()
    fg.setFill()
    disc.fill()
    NSGradient(starting: fg, ending: bg)!.draw(in: disc, angle: 90)
    NSGraphicsContext.restoreGraphicsState()
    let a = t * 178
    // Let the flock bank below the lettering as the sun drops out of sight.
    let bend = demo ? 84 * t * t : 0
    bird(28 + a, 216 + bend - a * 0.18, 0.39, 0.18, 0.56)
    bird(50 + a, 202 + bend - a * 0.17, 0.60, -0.15, 0.71)
    bird(76 + a, 208 + bend - a * 0.24, 0.83, 0.18, 0.83)
    bird(94 + a, 187 + bend - a * 0.25, 0.56, -0.15, 0.65)
    bird(120 + a, 174 + bend - a * 0.26, 0.36, 0.37, 0.45)
  }
  func clockFace(at now: Date = Date()) {
    let cal = Calendar.current
    let timeLabel = String(
      format: "%02d:%02d", cal.component(.hour, from: now), cal.component(.minute, from: now))
    let date =
      L10n.text("%1$@ 月 %2$@ 日    星期", String(describing: cal.component(.month,from:now)), String(describing: cal.component(.day,from:now)))
      + [L10n.text("日"), L10n.text("一"), L10n.text("二"), L10n.text("三"), L10n.text("四"), L10n.text("五"), L10n.text("六")][cal.component(.weekday, from: now) - 1]
    let complete = finished != nil
    let ratio = demo ? 1 - remaining / 12 : complete ? 1 : (timing ? 1 - remaining / Double(minutes * 60) : 0)
    if !detached { scenery(ratio) }
    let run = deadline != nil
    if demo || complete {
      let progress = complete ? 1 : 1 - remaining / 12
      let out = max(0, min(1, 1 - (progress - 0.05) * 3.6))
      let appear = max(0, min(1, (progress - 0.76) * 4.6))
      let f = NSFont.monospacedDigitSystemFont(ofSize: 97, weight: .light)
      let heading = NSFont.systemFont(ofSize: 16, weight: .medium)
      if out > 0 && !quiet {
        let paint = headline.withAlphaComponent(0.86 * out)
        inked(date, 25 - 7 * (1 - out), heading, 2.2, paint)
        inked(
          timeLabel, 91 - 9 * (1 - out), style == 1 ? NSFont(name: "Baskerville", size: 97) ?? f : f, -3, paint,
          clock: true)
      }
      if appear > 0 {
        let paint = (lightInk ? color(0xfff5e7) : color(0x522c35)).withAlphaComponent(0.94 * appear)
        let compact = detached && demo && plan?.message != nil
        let yearY: Double = compact ? 45 : detached ? 63 : 85
        let textY: Double = compact ? 91 : detached ? 132 : 165
        inked("2027", yearY + 12 * (1 - appear), NSFont(name: "Baskerville", size: compact ? 70 : 108) ?? f, 5, paint)
        inked(yearWords, textY + 12 * (1 - appear), .systemFont(ofSize: 15, weight: .medium), 1.1, paint)
        if demo, let msg = plan?.message {
          let shade = lightInk ? color(0x161b2e, 0.6 * appear) : color(0xffedd6, 0.62 * appear)
          let halo = NSGradient(colors: [shade, shade.withAlphaComponent(0)])!
          if !detached {
            halo.draw(fromCenter: Pt(x: 172, y: 218), radius: 0, toCenter: Pt(x: 172, y: 218), radius: 125, options: [])
          }
          let punctuation = CharacterSet(charactersIn: "，。！、？… ,.")
          let split = (1..<max(1, msg.count)).filter { index in
            guard (msg.count - 15...15).contains(index) else { return false }
            let prior = msg[msg.index(msg.startIndex, offsetBy: index - 1)]
            return prior.unicodeScalars.contains(where: { punctuation.contains($0) })
          }.min { abs($0 - msg.count / 2) < abs($1 - msg.count / 2) }
          let middle = msg.count > 15 ? (split ?? (msg.count + 1) / 2) : msg.count
          let lines = [String(msg.prefix(middle)), String(msg.dropFirst(middle))]
          for (i, s) in lines.enumerated() where !s.isEmpty {
            let lineY = detached ? 122 + Double(i) * 24 : 211 + Double(i) * 29
            inked(s, lineY + 7 * (1 - appear), Lettering.intention(detached ? 17 : 19), 0.25, paint)
          }
        }
      }
      return
    }
    if timing {
      if sceneVisible { return }
      inked(
        time(remaining), 43, .monospacedDigitSystemFont(ofSize: 50, weight: .regular), -0.6, umber, clock: true)
      let line = focusLine ?? (run ? L10n.text("专注") : L10n.text("继续专注"))
      let (parts, size) = Lettering.fit(
        line, width: 302, maxSize: 24, minSize: 16, spacing: Lettering.cardSpacing, face: Lettering.intention)
      for (idx, part) in parts.enumerated() {
        inked(
          part, 110 + (Double(idx) - Double(parts.count - 1) / 2) * size * 1.2, Lettering.intention(size),
          size * Lettering.cardSpacing, umber)
      }
      if over || artHover { glyph(run ? "pause.fill" : "play.fill", 172, detached ? 150 : Double(scene?.markY ?? 222), 16, headline) }
      return
    }
    if !quiet || over || artHover || lit {
      let size = 86.0
      let base = NSFont.monospacedDigitSystemFont(ofSize: size, weight: scene?.busy == true ? .regular : .light)
      let custom = style == 1 ? (NSFont(name: "Baskerville", size: size) ?? base) : base
      let tone = scene?.ridge == false ? headline : (style == 1 ? color(0x70382c, 0.90) : color(0x502936, 0.86))
      inked(date, 26, .systemFont(ofSize: 14, weight: .medium), 1.9, tone)
      inked(timeLabel, 87, custom, -1.8, tone, clock: true)
    }
    if scene?.ridge == false {
      if hasLetter && over { label(L10n.text("拆信"), giftRect.midX, giftRect.midY, 13, headline, .medium, 1) }
      if lit || over || artHover || !note.isEmpty {
        let hint = !note.isEmpty ? note : lit ? L10n.text("松手试读") : primaryTitle
        inked(hint, 149, .systemFont(ofSize: 13, weight: .semibold), 0.5, headline)
      }
      return
    }
    if hasLetter && over {
      let f = giftRect.insetBy(dx: over ? 2 : 12, dy: over ? 5 : 6)
      fill(f, lightInk ? color(0x292436, 0.72) : color(0xfff5dc, 0.85), 13)
      if over {
        label(L10n.text("拆信"), f.midX, f.midY, 14, headline, .semibold, 0.5)
      } else {
        glyph("envelope.fill", f.midX, f.midY, 14, headline)
      }
    }
    if lit || (over && !timing && !complete) || !note.isEmpty {
      let hint = !note.isEmpty ? note : lit ? L10n.text("松手试读") : primaryTitle
      if !note.isEmpty || complete || timing {
        capsule(hint, 56, 165, 232, 31, 14, color(0x51293b, 0.89), white)
      } else {
        let h = horizon ? 235.0 : 220.0
        glyph(lit ? "text.quote" : "play.fill", 172, h - 14, 18, sand)
        label(hint, 172, h + 15, 14, sand, .medium, 0.5)
      }
    }
  }
  override func draw(_ rect: Box) {
    NSColor.clear.set()
    bounds.fill(using: .copy)
    if !reading { clockFace() }
  }
}
