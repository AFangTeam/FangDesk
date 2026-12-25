import AppKit

/// Type and illustration are rendered in points, in a flipped view. Never flatten the
/// task into the background: it must stay sharp on the desktop and in a 4K crop.
enum Lettering {
  // The installed Nanxi font spells its PostScript suffix "Regualr".
  // Use the original typography when installed. No font files are bundled.
  static let titleSpacing: CGFloat = 0.12
  static let cardSpacing: CGFloat = 0.078
  static func intention(_ size: CGFloat) -> NSFont {
    NSFont(name: "NanxiChuxiasong-Regualr", size: size)
      ?? NSFont(name: "NanxiChuxiasong-Regular", size: size)
      ?? song(size)
  }
  static func song(_ size: CGFloat) -> NSFont {
    NSFont(name: "STSongti-SC-Bold", size: size) ?? .systemFont(ofSize: size, weight: .medium)
  }
  static func serif(_ size: CGFloat) -> NSFont {
    NSFont(name: "Baskerville", size: size) ?? .systemFont(ofSize: size, weight: .light)
  }
  static func note(_ s: String, _ font: NSFont, _ paint: NSColor, _ tracking: CGFloat = 0)
    -> NSAttributedString
  {
    NSAttributedString(
      string: s, attributes: [.font: font, .foregroundColor: paint, .kern: tracking])
  }
  static func write(
    _ s: String, _ x: CGFloat, _ y: CGFloat, _ font: NSFont, _ paint: NSColor,
    spacing: CGFloat = 0, anchor: CGFloat = 0, limit: CGFloat = 3000
  ) {
    let str = note(s, font, paint, spacing)
    let z = str.size()
    let scale = min(1, limit / max(1, z.width))
    NSGraphicsContext.saveGraphicsState()
    let c = NSGraphicsContext.current!.cgContext
    c.translateBy(x: x, y: y)
    c.scaleBy(x: scale, y: scale)
    str.draw(at: Pt(x: -z.width * anchor, y: -z.height / 2))
    NSGraphicsContext.restoreGraphicsState()
  }

  // A centered text box can still move its colon in a proportional face.
  // Give each numeral its own fixed cell, with the colon on the physical axis.
  static func timeCells(_ text: String, _ font: NSFont, tracking: CGFloat) -> [CGFloat]? {
    let chars = Array(text)
    guard chars.count == 5, chars[2] == ":",
      chars.enumerated().allSatisfy({ $0.offset == 2 || $0.element.isNumber })
    else { return nil }
    let step = note("0", font, .black).size().width + tracking
    let inner = (step + note(":", font, .black).size().width + tracking) / 2
    return [-inner - step, -inner, 0, inner, inner + step]
  }
  @discardableResult static func clock(
    _ text: String, at point: Pt, font: NSFont, color: NSColor, tracking: CGFloat = 0
  ) -> Bool {
    guard let positions = timeCells(text, font, tracking: tracking) else { return false }
    for (letter, offset) in zip(text, positions) {
      let run = note(String(letter), font, color)
      let size = run.size()
      run.draw(at: Pt(x: point.x + offset - size.width / 2, y: point.y - size.height / 2))
    }
    return true
  }

  /// Greedy truncation leaves orphans in Chinese. Pick a balanced pair of lines,
  /// respecting composed characters, punctuation and boundaries of Latin words.
  static func fit(
    _ value: String, width: CGFloat, maxSize: CGFloat, minSize: CGFloat,
    spacing: CGFloat, face: (CGFloat) -> NSFont
  ) -> ([String], CGFloat) {
    let v = value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    let letters = Array(v.prefix(120))
    let text = String(letters) + (v.count > 120 ? "…" : "")
    func measure(_ str: String, _ size: CGFloat) -> CGFloat {
      note(str, face(size), .black, spacing * size).size().width
    }
    let len = measure(text, maxSize)
    if len <= width { return ([text], maxSize) }
    let compact = maxSize * width / len
    if compact >= max(minSize, maxSize * 0.73) { return ([text], compact) }
    let chars = Array(text)
    var best = CGFloat.infinity
    var lines = [text]
    var w = len
    let separators = "，。？！：；、）》”’!?.,:;…"
    for n in 1..<max(1, chars.count) {
      let prev = chars[n - 1]
      let next = chars[n]
      let l = String(chars[..<n]).trimmingCharacters(in: .whitespaces)
      let r = String(chars[n...]).trimmingCharacters(in: .whitespaces)
      if l.isEmpty || r.isEmpty { continue }
      let a = measure(l, maxSize)
      let b = measure(r, maxSize)
      var score = max(a, b)
      if separators.contains(next) || "《（“‘(".contains(prev) { score += maxSize * 5 }
      if prev.isASCII && next.isASCII && !next.isWhitespace && !prev.isWhitespace {
        score += maxSize * 4
      }
      if prev.isWhitespace || next.isWhitespace || separators.contains(prev) {
        score -= maxSize * 0.65
      }
      if score < best {
        best = score
        lines = [l, r]
        w = max(a, b)
      }
    }
    if w * minSize / maxSize <= width { return (lines, min(maxSize, maxSize * width / max(w, 1))) }
    var head = ""
    var tail = ""
    for letter in chars {
      if tail.isEmpty && measure(head + String(letter), minSize) <= width {
        head.append(letter)
      } else if measure(tail + String(letter) + "…", minSize) <= width {
        tail.append(letter)
      } else {
        tail += "…"
        break
      }
    }
    return ([head, tail], minSize)
  }
}

@MainActor enum Landscape {
  static let cocoa = color(0x482a33)
  static let cedar = color(0x85412f)
  private static func ramp(_ box: Box, _ cols: [NSColor]) {
    NSGradient(colors: cols)!.draw(in: box, angle: 90)
  }
  private static func orb(_ center: Pt, _ r: CGFloat) {
    let glow = NSGradient(colors: [color(0xfffde8, 0.95), color(0xffefac, 0.6), color(0xffe7b6, 0)]
    )!
    glow.draw(fromCenter: center, radius: 0, toCenter: center, radius: r * 2.25, options: [])
    let circle = NSBezierPath(
      ovalIn: Box(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
    NSGradient(starting: color(0xfffffa), ending: color(0xffedaf))!.draw(in: circle, angle: 90)
  }
  private static func noise(_ i: Int, _ salt: Int) -> CGFloat {
    var h = UInt64(truncatingIfNeeded: i &* 737281 &+ salt &* 7351)
    h = (h ^ (h >> 15)) &* 0x85eb_ca6b
    h = (h ^ (h >> 13)) &* 0xc2b2_ae35
    return CGFloat((h ^ (h >> 16)) & 65535) / 65535 - 0.5
  }
  private static func ridge(
    _ points: [Double], _ seed: Int, _ top: Int, _ base: Int, _ distance: Double
  ) {
    let edge = NSBezierPath()
    edge.move(to: Pt(x: 0, y: 170))
    for i in 0...688 {
      let x = Double(i) / 2
      let u = x / 344 * Double(points.count - 1)
      let j = min(points.count - 2, Int(u))
      let f = u - Double(j)
      var y = points[j] * (1 - f) + points[j + 1] * f
      for (o, step) in [30.0, 14, 7, 3, 1.4, 0.6].enumerated() {
        let q = x / step
        let k = Int(q)
        let t = q - Double(k)
        let salt = seed * 911 + o * 47
        y += (noise(k, salt) * (1 - t) + noise(k + 1, salt) * t) * pow(step, 0.74) * distance
      }
      edge.line(to: Pt(x: x, y: y))
    }
    edge.line(to: Pt(x: 344, y: 170))
    edge.close()
    NSGradient(starting: color(top), ending: color(base))!.draw(in: edge, angle: 90)
  }
  private static func swift(_ x: Double, _ y: Double, _ k: Double, _ turn: Double) {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: x, y: y)
    ctx.rotate(by: turn)
    ctx.scaleBy(x: k, y: k)
    let path = NSBezierPath()
    path.move(to: Pt(x: -8, y: -3))
    path.curve(
      to: Pt(x: 0, y: -0.7), controlPoint1: Pt(x: -4, y: -3.3), controlPoint2: Pt(x: -2, y: -2))
    path.curve(
      to: Pt(x: 7, y: -4), controlPoint1: Pt(x: 1.4, y: -3), controlPoint2: Pt(x: 3.3, y: -4))
    path.curve(
      to: Pt(x: 0, y: 1.2), controlPoint1: Pt(x: 3, y: -3), controlPoint2: Pt(x: 1.3, y: -1))
    path.curve(
      to: Pt(x: -8, y: -3), controlPoint1: Pt(x: -3, y: -1.9), controlPoint2: Pt(x: -4, y: -2.2))
    color(0x592733, 0.80).setFill()
    path.fill()
  }
  // Print-like grain is a tiny tiled monochrome texture, generated once.
  static let grain: CGImage = {
    var bytes = [UInt8]()
    for i in 0..<128 * 128 { bytes.append(UInt8((noise(i, 42) + 0.5) * 255)) }
    return CGImage(
      width: 128, height: 128, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: 128,
      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [],
      provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil,
      shouldInterpolate: false, intent: .defaultIntent)!
  }()
  static func texture(_ opacity: Double) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.setAlpha(opacity)
    ctx.setBlendMode(.softLight)
    ctx.draw(grain, in: Box(x: 0, y: 0, width: 64, height: 64), byTiling: true)
    ctx.restoreGState()
  }
  private static func art(_ tall: Bool) -> NSImage {
    let height: CGFloat = tall ? 344 : 164
    return NSImage(size: CGSize(width: 344, height: height), flipped: true) { rect in
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      ramp(
        rect,
        tall
          ? [color(0xfffcf4), color(0xfff5e0), color(0xffedcb), color(0xf9ab72)]
          : [color(0xfff6e4), color(0xffe4b4), color(0xffc173), color(0xf37e61)])
      let ctx = NSGraphicsContext.current!.cgContext
      if tall {
        ctx.translateBy(x: 0, y: 204)
        ctx.scaleBy(x: 1, y: 140 / 164)
      }
      let glow = NSGradient(colors: [color(0xfffcf3, 0.72), color(0xfff9ee, 0)])!
      glow.draw(
        fromCenter: Pt(x: 40, y: 12), radius: 0, toCenter: Pt(x: 40, y: 12), radius: 255,
        options: [])
      orb(tall ? Pt(x: 253, y: 105) : Pt(x: 269, y: 91), tall ? 23 : 32)
      ridge(
        [98, 103, 99, 106, 111, 108, 113, 103, 99, 98, 111, 108, 109, 101, 94, 87, 90, 82], 2,
        0xf6ab67, 0xffcf98, 0.7)
      ridge(
        [106, 97, 112, 109, 113, 119, 117, 125, 118, 122, 115, 118, 114, 106, 103, 97, 91, 88], 7,
        0xe88b58, 0xffc591, 0.74)
      ridge(
        [109, 113, 122, 119, 121, 127, 135, 129, 127, 132, 123, 129, 118, 119, 114, 106, 103, 98],
        4, 0xc96353, 0xffaf82, 0.72)
      ridge(
        [106, 121, 132, 135, 133, 137, 143, 138, 140, 135, 132, 127, 136, 125, 124, 119, 111, 106],
        9, 0x9f4651, 0xe28870, 0.8)
      ridge(
        [129, 132, 137, 143, 151, 154, 148, 155, 151, 144, 139, 136, 138, 131, 133, 127, 120, 118],
        18, 0x73374a, 0xac5c5b, 0.66)
      ridge(
        [133, 140, 143, 154, 157, 159, 155, 159, 167, 164, 162, 155, 147, 146, 144, 142, 132, 134],
        35, 0x512941, 0x67324a, 0.86)
      let y = tall ? 100.0 : 71.0
      if !tall { ctx.translateBy(x: 16, y: -2) }
      swift(211, y + 6, 0.46, 0.27)
      swift(224, y, 0.75, -0.11)
      swift(235, y - 9, 0.53, -0.28)
      texture(0.13)
      return true
    }
  }
  private static let sky = art(false), year = art(true)
  static func paint(_ bounds: Box, tall: Bool) {
    (tall ? year : sky).draw(
      in: bounds, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil
    )
    DeskTheme.tone(bounds)
  }
  static func hour(_ bounds: Box, now: Date, plan: OneHour?, hover: Bool) {
    let skin = Looks.style(.hour)
    let cocoa = skin?.ink ?? Self.cocoa
    let cedar = skin?.accent ?? Self.cedar
    if let skin { skin.draw(bounds, item: .hour) } else { paint(bounds, tall: false) }
    let start = plan?.start ?? now
    let end = start.addingTimeInterval(3600)
    let timeFace = NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .medium)
    Lettering.write(clockText(start), 21, 24, timeFace, cedar, spacing: 0.18)
    glyph("arrow.right", 75, 24, 10, cedar)
    Lettering.write(clockText(end), 89, 24, timeFace, cedar, spacing: 0.18)
    let task = plan?.text ?? L10n.text("接下来一小时")
    let tracking = plan == nil ? 0.018 : Lettering.cardSpacing
    let titleFont: (CGFloat) -> NSFont = {
      plan == nil ? .systemFont(ofSize: $0, weight: .medium) : Lettering.intention($0)
    }
    let (lines, size) = Lettering.fit(
      task, width: 198, maxSize: 24, minSize: 15.5, spacing: tracking,
      face: titleFont)
    for (n, line) in lines.enumerated() {
      Lettering.write(
        line, 20, 63 + (Double(n) - Double(lines.count - 1) / 2) * min(size, 20) * 1.20,
        titleFont(min(size, lines.count > 1 ? 19 : 24)), cocoa,
        spacing: size * tracking, limit: 198)
    }
    let center = Pt(x: 308, y: 32)
    (skin?.paper.first ?? color(0xfffcf2)).withAlphaComponent(hover ? 0.97 : 0.62).setFill()
    NSBezierPath(ovalIn: Box(x: center.x - 15, y: center.y - 15, width: 30, height: 30)).fill()
    glyph("pencil", center.x, center.y, 14, cedar)
  }
  static func calendar(
    _ bounds: Box, title: String, ratio: Double, current: Int, total: Int, life: Bool,
    yearStart: Date
  ) {
    let skin = Looks.style(.progress)
    let cocoa = skin?.ink ?? Self.cocoa
    let cedar = skin?.accent ?? Self.cedar
    if let skin { skin.draw(bounds, item: .progress) } else { paint(bounds, tall: true) }
    Lettering.write(
      title, 21, 34, life ? Lettering.song(26) : Lettering.serif(38), cocoa, spacing: 0.6)
    let percent = String(format: "%.1f", ratio * 100)
    Lettering.write(percent, 303, 34, Lettering.serif(29), cedar, anchor: 1)
    Lettering.write("%", 306, 37, Lettering.serif(17), cedar)
    let cal = Calendar(identifier: .gregorian)
    let cols = life ? (total > 100 ? 15 : 10) : 31
    let rows = life ? (total + cols - 1) / cols : 12
    var index = 0
    for row in 0..<rows {
      let n =
        life
        ? min(cols, total - index)
        : cal.range(
          of: .day, in: .month, for: cal.date(byAdding: .month, value: row, to: yearStart)!)!.count
      for col in 0..<n {
        let dx = 304 / CGFloat(cols)
        let dy = min(30, 194 / CGFloat(rows))
        let r = min(dx, dy) * (life ? 0.285 : 0.325)
        let point = Pt(
          x: 20 + (CGFloat(col) + 0.5) * dx, y: 162 + (CGFloat(row) - CGFloat(rows - 1) / 2) * dy)
        func spot(_ size: CGFloat, _ paint: NSColor) {
          paint.setFill()
          NSBezierPath(
            ovalIn: Box(x: point.x - size, y: point.y - size, width: 2 * size, height: 2 * size)
          ).fill()
        }
        let t = CGFloat(row) / CGFloat(max(rows - 1, 1))
        let c =
          skin?.accent.blended(withFraction: t * 0.48, of: cocoa) ?? color(0xd77a2f).blended(
            withFraction: t, of: color(0x913348))!
        if index == current {
          spot(r * 1.57, skin?.accent ?? color(0xffb146))
          spot(r * 1.16, skin?.paper.first ?? color(0xfff7db))
          spot(r * 0.89, cocoa)
        } else {
          spot(r, index < current ? c : skin?.line ?? color(0x74412d, 0.17))
        }
        index += 1
      }
    }
    let info = life ? L10n.text("%1$@ / %2$@ 年", String(describing: min(current,total)), String(describing: total)) : L10n.text("第 %1$@ 天", String(describing: current+1))
    Lettering.write(info, 22, 274, .systemFont(ofSize: 13, weight: .medium), cocoa, spacing: 0.65)
  }
}
