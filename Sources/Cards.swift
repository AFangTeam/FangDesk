import Cocoa
import WebKit

typealias Box = CGRect
typealias Pt = CGPoint
func color(_ h: Int, _ a: Double = 1) -> NSColor {
  NSColor(
    srgbRed: Double(h >> 16) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255, alpha: a)
}
let cream = color(0xFFF6E8)
let ink = color(0x352425)
let orange = color(0xBB4D21)
let white = NSColor.white
func fill(_ box: Box, _ c: NSColor, _ r: Double = 12) {
  c.setFill()
  NSBezierPath(roundedRect: box, xRadius: r, yRadius: r).fill()
}
func wash(_ box: Box, _ a: NSColor, _ b: NSColor, _ angle: Double = 90) {
  NSGradient(starting: a, ending: b)!.draw(in: box, angle: angle)
}
func label(
  _ str: String, _ x: Double, _ y: Double, _ size: Double, _ col: NSColor, _ weight: NSFont.Weight = .medium,
  _ align: Double = 0, _ round: Bool = false, _ width: Double = 330
) {
  var f = NSFont.systemFont(ofSize: size, weight: weight)
  if round, let d = f.fontDescriptor.withDesign(.rounded) { f = NSFont(descriptor: d, size: size)! }
  var opts: [NSAttributedString.Key: Any] = [.font: f, .foregroundColor: col]
  let s = str as NSString
  var sz = s.size(withAttributes: opts)
  if sz.width > width {
    opts[.font] = NSFont.systemFont(ofSize: max(9, size * width / sz.width), weight: weight)
    sz = s.size(withAttributes: opts)
  }
  NSGraphicsContext.saveGraphicsState()
  NSBezierPath(rect: Box(x: x - width * align, y: y - size, width: width + 1, height: 2 * size)).addClip()
  s.draw(at: Pt(x: x - sz.width * align, y: y - sz.height / 2), withAttributes: opts)
  NSGraphicsContext.restoreGraphicsState()
}
func capsule(
  _ str: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double, _ size: Double, _ bg: NSColor,
  _ fg: NSColor
) {
  fill(Box(x: x, y: y, width: w, height: h), bg, h / 2)
  label(str, x + w / 2, y + h / 2 - 0.2, size, fg, .semibold, 0.5, false, w - 6)
}
func resource(_ s: String, _ ext: String) -> URL { Bundle.main.url(forResource: s, withExtension: ext)! }
func mountain(_ x: Double, _ y: Double, _ width: Double, _ height: Double) {
  NSGraphicsContext.saveGraphicsState()
  let b = Box(x: x, y: y, width: width, height: height)
  NSBezierPath(rect: b).addClip()
  wash(b, color(0xFFE2A1), color(0xE67A56))
  let sun = width * 0.40
  color(0xFFFBDF).setFill()
  NSBezierPath(ovalIn: Box(x: x + 0.5 * width - sun / 2, y: y + height * 0.37, width: sun, height: sun)).fill()
  let data = [
    [0.68, 0.59, 0.56, 0.63, 0.58, 0.51, 0.61, 0.64, 0.57, 0.61],
    [0.63, 0.69, 0.62, 0.7, 0.72, 0.67, 0.72, 0.66, 0.64, 0.62],
    [0.77, 0.71, 0.74, 0.81, 0.77, 0.75, 0.7, 0.76, 0.72, 0.66],
    [0.8, 0.82, 0.81, 0.86, 0.88, 0.83, 0.81, 0.8, 0.78, 0.75],
  ]
  for (i, heights) in data.enumerated() {
    let path = NSBezierPath()
    path.move(to: Pt(x: x, y: y + height))
    for (j, v) in heights.enumerated() { path.line(to: Pt(x: x + width * Double(j) / 9, y: y + height * v)) }
    path.line(to: Pt(x: x + width, y: y + height))
    path.close()
    color([0xf1a463, 0xd7755c, 0xa8545a, 0x61384C][i]).setFill()
    path.fill()
  }
  NSGraphicsContext.restoreGraphicsState()
}
final class LocalWeb: WKWebView {
  private var gesture: TimeInterval?
  override func mouseDown(with event: NSEvent) {
    gesture = ProcessInfo.processInfo.systemUptime
    super.mouseDown(with: event)
  }
  func takeGesture() -> Bool {
    defer { gesture = nil }
    guard let gesture else { return false }
    return ProcessInfo.processInfo.systemUptime - gesture < 2
  }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func otherMouseDown(with event: NSEvent) {}
}
final class Months: NSView {
  var offset = 0
  var now = Date()
  var cal = Calendar(identifier: .gregorian)
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func mouseDown(with e: NSEvent) {
    let p = convert(e.locationInWindow, from: nil)
    let small = bounds.width == 164
    if p.x >= (small ? 103 : 264) && p.y < 39 {
      offset += p.x < (small ? 131 : 301) ? -1 : 1
    } else {
      offset = 0
    }
    needsDisplay = true
  }
  override func draw(_ r: Box) {
    let today = cal.startOfDay(for: now)
    let month = cal.date(byAdding: .month, value: offset, to: today)!
    let first = cal.date(from: cal.dateComponents([.year, .month], from: month))!
    let start = (cal.component(.weekday, from: first) + 5) % 7
    let num = cal.range(of: .day, in: .month, for: first)!.count
    let next = cal.date(from: DateComponents(year: cal.component(.year, from: now) + 1, month: 1, day: 1))!
    let left = cal.dateComponents([.day], from: today, to: next).day!
    let skin = Looks.style(.months)
    let ink = skin?.ink ?? color(0x352425)
    let orange = skin?.accent ?? color(0xBB4D21)
    let white = skin?.inverse ?? NSColor.white
    let quiet = skin?.quiet ?? color(0x907572)
    if let skin {
      skin.draw(bounds, item: .months)
      if bounds.width > 164 {
        fill(Box(x: 0, y: 0, width: 119, height: 164), orange.withAlphaComponent(0.10), 0)
      }
    } else {
      fill(bounds, color(0xFFF8ED), 0)
      if bounds.width != 164 { mountain(0, 0, 119, 164) }
    }
    let day = cal.component(.day, from: now)
    let names = [L10n.text("日"), L10n.text("一"), L10n.text("二"), L10n.text("三"), L10n.text("四"), L10n.text("五"), L10n.text("六")]
    if bounds.width == 164 {
      label(
        L10n.text("%1$@ 年 %2$@ 月", String(describing: cal.component(.year,from:month)), String(describing: cal.component(.month,from:month))), 13, 21, 13, ink, .bold, 0,
        false, 85)
      label("‹", 118, 20, 23, orange, .medium, 0.5)
      label("›", 144, 20, 23, orange, .medium, 0.5)
      for i in 0..<7 { label(names[(i + 1) % 7], 18 + 21.3 * Double(i), 43, 10, quiet, .medium, 0.5) }
      let step = Double(start + num > 35 ? 16 : 19)
      for i in 0..<num {
        let x = 18 + 21.3 * Double((i + start) % 7)
        let y = 61 + step * Double((i + start) / 7)
        let selected = i + 1 == day && offset == 0
        if selected { fill(Box(x: x - 8, y: y - 8, width: 16, height: 16), orange, 8) }
        label(String(i + 1), x, y, 11, selected ? white : ink, .semibold, 0.5, true)
      }
      return
    }
    label(L10n.text("星期") + names[cal.component(.weekday, from: today) - 1], 59, 23, 14, ink, .semibold, 0.5)
    label(String(day), 59, 59, 50, ink, .bold, 0.5, true)
    label(L10n.text("距元旦 %1$@ 天", String(describing: left)), 59, 146, 12, skin?.ink ?? white, .semibold, 0.5)
    label(L10n.text("%1$@ 年 %2$@ 月", String(describing: cal.component(.year,from:month)), String(describing: cal.component(.month,from:month))), 134, 22, 14, ink, .bold)
    label("‹", 284, 20, 24, orange, .medium, 0.5)
    label("›", 317, 20, 24, orange, .medium, 0.5)
    for i in 0..<7 { label(names[(i + 1) % 7], 148 + 29 * Double(i), 46, 11, quiet, .medium, 0.5) }
    let step = Double(start + num > 35 ? 16 : 19)
    for i in 0..<num {
      let dx = 148 + 29 * Double((i + start) % 7)
      let dy = 65 + step * Double((i + start) / 7)
      let selected = (i + 1 == day && offset == 0)
      if selected {
        fill(Box(x: dx - 9.5, y: dy - 9.5, width: 19, height: 19), skin?.accent ?? color(0xc55833), 10)
      }
      label(
        String(i + 1), dx, dy, 12,
        selected ? white : ((i + start) % 7 > 4 ? skin?.quiet ?? color(0x997973) : ink), .semibold,
        0.5, true)
    }
  }
}
final class Wishes: NSView {
  var goals: Goals?
  var error = false
  var undoPair: (Goals, Goals)?
  var store = Store.shared
  let hues = [0xe27039, 0xcc615c, 0x438278]
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  func refresh() {
    let g = try? store.read()
    if g != goals {
      goals = g
      if undoPair?.1 != g { undoPair = nil }
      needsDisplay = true
    }
  }
  func undoLast() {
    guard let (old, expected) = undoPair else { return }
    do {
      goals = try store.update { g in
        guard g == expected else { throw CocoaError(.fileWriteFileExists) }
        g = old
      }
      undoPair = nil
      error = false
    } catch {
      self.error = true
      refresh()
    }
    needsDisplay = true
  }
  func change(_ i: Int) {
    do {
      var prior: Goals?
      goals = try store.update { g in
        prior = g
        if i < 3 { g.increment(i) } else { g.focus = i - 3 }
      }
      if let prior, let goals, prior != goals { undoPair = (prior, goals) }
      error = false
    } catch { self.error = true }
    needsDisplay = true
  }
  override func mouseDown(with e: NSEvent) {
    let p = convert(e.locationInWindow, from: nil)
    if bounds.width == 164 {
      for i in 0..<3 where p.x > 114 && abs(p.y - Double(54 + i * 38)) < 16 {
        change(i)
        return
      }
      if p.y < 34, let g = goals { change(3 + (g.focus + 1) % 4) }
      return
    }
    if p.x < 114, let g = goals {
      change(3 + (g.focus + 1) % 4)
      return
    }
    for i in 0..<3 where abs(p.x - 306) < 20 && abs(p.y - (36 + Double(i) * 47)) < 19 {
      change(i)
      return
    }
  }
  override func draw(_ r: Box) {
    let palette = DeskTheme.current
    let skin = Looks.style(.wishes)
    let ink = skin?.ink ?? color(palette.foreground)
    let orange = skin?.accent ?? color(palette.accent)
    let tag = skin?.ink ?? cream
    let low = skin?.line ?? color(0x714132, 0.14)
    let bars = hues.enumerated().map { i, value in
      skin?.accent.blended(withFraction: Double(i) * 0.2, of: ink) ?? color(value)
    }
    if let skin {
      skin.draw(bounds, item: .wishes)
    } else {
      wash(bounds, color(palette.paper[0]), color(palette.paper[1]), 66)
    }
    guard let d = goals else {
      label(L10n.text("请检查愿望配置"), 20, 76, 15, ink)
      return
    }
    if bounds.width == 164 {
      label(L10n.text("新年心愿"), 14, 20, 15, ink, .bold)
      capsule(error ? L10n.text("未保存") : d.words[d.focus], 94, 10, 57, 21, 11, ink, skin?.paper.first ?? cream)
      for (i, g) in d.goals.enumerated() {
        let y = Double(54 + i * 38)
        let name = d.summaryTitle(at: i)
        label(name, 14, y - 6, 12, ink, .semibold, 0, false, 50)
        label("\(g.count)/\(g.target)", 110, y - 6, 11, orange, .bold, 1, true, 46)
        fill(Box(x: 14, y: y + 6, width: 96, height: 4), low, 2)
        fill(Box(x: 14, y: y + 6, width: 96 * Double(g.count) / Double(g.target), height: 4), bars[i], 2)
        capsule(g.count < g.target ? "+1" : "✓", 117, y - 13, 34, 24, 12, skin?.line ?? white, orange)
      }
      return
    }
    // Three counts share one landscape. The sun follows progress on the first goal.
    let primary = d.goals[0]
    let rate = min(1, max(0, Double(primary.count) / Double(primary.target)))
    NSGraphicsContext.saveGraphicsState()
    let inset = Box(x: 0, y: 0, width: 114, height: 164)
    NSBezierPath(rect: inset).addClip()
    if skin == nil {
      wash(inset, color(0xffebbb), color(0xf59662))
      color(0xfff9da).setFill()
      NSBezierPath(ovalIn: Box(x: 28, y: 71 - 29 * rate, width: 58, height: 58)).fill()
      let crests = [
        [104, 97, 100, 90, 85, 92, 88, 82, 78, 83, 88, 86, 93, 91, 86, 82, 84],
        [91, 92, 101, 97, 100, 108, 106, 112, 103, 97, 96, 101, 102, 97, 93, 87, 83],
        [116, 110, 107, 109, 107, 106, 111, 115, 116, 110, 108, 105, 108, 109, 102, 104, 99],
        [124, 121, 116, 118, 120, 121, 122, 124, 121, 119, 116, 119, 115, 111, 112, 109, 110],
      ]
      for (j, list) in crests.enumerated() {
        let path = NSBezierPath()
        path.move(to: Pt(x: 0, y: 165))
        for (i, z) in list.enumerated() { path.line(to: Pt(x: Double(i) * 7.25, y: Double(z))) }
        path.line(to: Pt(x: 116, y: 165))
        path.close()
        color([0xf6b36e, 0xe88758, 0xb4504b, 0x69344a][j]).setFill()
        path.fill()
      }
      DeskTheme.tone(inset)
    } else {
      fill(inset, orange.withAlphaComponent(0.1), 0)
      let y = 100 - 20 * rate
      let c = Box(x: 49, y: y - 8, width: 16, height: 16)
      orange.withAlphaComponent(0.84).setFill()
      NSBezierPath(ovalIn: c).fill()
      orange.withAlphaComponent(0.45).setStroke()
      NSBezierPath(ovalIn: c.insetBy(dx: -4, dy: -4)).stroke()
    }
    let text = "2027" as NSString
    let font = NSFont.systemFont(ofSize: 32, weight: .semibold)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .kern: -1, .foregroundColor: ink]
    text.draw(at: Pt(x: (114 - text.size(withAttributes: attrs).width) / 2, y: 7), withAttributes: attrs)
    label(L10n.text("新 年 心 愿"), 57, 54, 12, ink, .medium, 0.5)
    label(error ? L10n.text("未保存") : d.words[d.focus], 51, 140, 14, tag, .semibold, 0.5, false, 66)
    glyph("arrow.trianglehead.2.clockwise.rotate.90", 86, 140, 10, tag)
    NSGraphicsContext.restoreGraphicsState()
    for (i, g) in d.goals.enumerated() {
      let y = 31 + Double(i) * 47
      let t = d.summaryTitle(at: i)
      label(t, 130, y, 14, ink, .semibold, 0, false, 75)
      label("\(g.count) / \(g.target)", 277, y, 13, skin?.quiet ?? color(0x64423c), .medium, 1, true, 69)
      fill(Box(x: 130, y: y + 15, width: 147, height: 4), skin?.line ?? color(0x714132, 0.12), 2)
      fill(
        Box(x: 130, y: y + 15, width: 147 * Double(g.count) / Double(g.target), height: 4), bars[i], 2)
      fill(Box(x: 290, y: y - 11, width: 32, height: 32), skin?.line ?? color(0x88391c, 0.08), 16)
      glyph(g.count < g.target ? "plus" : "checkmark", 306, y + 5, 13, orange)
    }
  }
}
