import AppKit

/// Focus is a desktop-level view. It does not take a screen capture, move icons,
/// change the wallpaper preference or touch any of the other applications.
@MainActor enum FocusArt {
  static let landscape = "simon-berger-twukN12EN7c-unsplash.jpg"
  static func fit(_ canvas: Box) -> (Double, Pt) {
    let scale = max(canvas.width / 1920, canvas.height / 1080)
    return (scale, Pt(x: canvas.midX - 960 * scale, y: canvas.midY - 540 * scale))
  }
  static func backdrop(_ bounds: Box, image: NSImage?, dusk: Bool, amount: Double) {
    if let image, image.size.width > 0, image.size.height > 0 {
      let factor = max(bounds.width / image.size.width, bounds.height / image.size.height)
      let dst = Box(
        x: bounds.midX - image.size.width * factor / 2,
        y: bounds.midY - image.size.height * factor / 2,
        width: image.size.width * factor, height: image.size.height * factor)
      image.draw(
        in: dst, from: .zero, operation: .copy, fraction: 1, respectFlipped: true,
        hints: [.interpolation: NSImageInterpolation.high.rawValue])
    } else {
      NSGradient(colors: [color(0xa5b1bd), color(0xffcc8b), color(0xe3866d), color(0x372b48)])!
        .draw(in: bounds, angle: 90)
    }
    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    defer { c.restoreGState() }
    if dusk {
      // Darken the sky by multiplying first, keeping the actual cloud detail.
      let top = [
        color(0x242443, 0.64), color(0x402542, 0.50), color(0x733644, 0.46), color(0xc25555, 0.32),
        color(0xf58d54, 0.14), color(0xa4535c, 0.12), color(0x43214b, 0.31), color(0x160c24, 0.50),
      ]
      let pos: [CGFloat] = [0, 0.13, 0.255, 0.342, 0.44, 0.54, 0.78, 1]
      c.setBlendMode(.multiply)
      NSGradient(
        colors: [
          color(0x232549), color(0x50304a), color(0x803e49), color(0xff8957, 0.57),
          color(0xffefd0, 0.16), color(0x5b2842, 0.18),
        ], atLocations: [0, 0.145, 0.255, 0.36, 0.46, 1], colorSpace: .sRGB)!.draw(
          in: bounds, angle: 90)
      c.setBlendMode(.normal)
      NSGradient(colors: top, atLocations: pos, colorSpace: .sRGB)!.draw(in: bounds, angle: 90)
    } else {
      NSGradient(colors: [
        color(0xf0d2bf, 0.17), color(0xffebce, 0.12), color(0xffc688, 0.1), color(0x331635, 0.48),
      ])!.draw(in: bounds, angle: 90)
    }
    let gradient = NSGradient(colors: [
      color(0x240f2f, 0), color(0x260f31, 0.13), color(0x1d102f, 0.66),
    ])!
    let center = Pt(x: bounds.midX, y: bounds.height * 0.4)
    gradient.draw(
      fromCenter: center, radius: bounds.width * 0.13, toCenter: center,
      radius: bounds.width * 0.64, options: [.drawsAfterEndingLocation])
    if dusk {
      NSGradient(colors: [
        color(0x120e28, amount * 0.45), color(0x442343, amount * 0.23),
        color(0x251330, amount * 0.45),
      ])!.draw(in: bounds, angle: 90)
      starMap(bounds, amount: amount)
    }
    Landscape.texture(0.038)
  }
  static func starMap(_ b: Box, amount: Double) {
    var seed: UInt64 = 392957
    func next() -> Double {
      seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return Double(seed >> 32) / 4294967296.0
    }
    let k = min(b.width / 1920, b.height / 1080)
    for _ in 0..<370 {
      let x = next()
      let y = next() * 0.37
      let r = 0.35 + 1.05 * pow(next(), 4)
      let a = next() * max(0, 0.69 + 0.35 * amount - y * 1.96)
      if a < 0.08 || (abs(x - 0.5) < 0.29 && y > 0.115) { continue }
      let p = Pt(x: b.width * x, y: b.height * y)
      color(0xfff7d1, a).setFill()
      NSBezierPath(ovalIn: Box(x: p.x - k * r, y: p.y - k * r, width: k * r * 2, height: k * r * 2))
        .fill()
    }
  }
  static func emblem(_ p: Pt, scale k: Double, paint: NSColor) {
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: p.x, y: p.y)
    ctx.scaleBy(x: k, y: k)
    for sign in [-1.0, 1.0] {
      NSGradient(starting: paint.withAlphaComponent(0.64), ending: paint.withAlphaComponent(0))!
        .draw(
          in: Box(x: sign > 0 ? 18 : -112, y: -0.5, width: 94, height: 1), angle: sign > 0 ? 0 : 180
        )
    }
    let path = NSBezierPath()
    path.move(to: Pt(x: 0, y: -11))
    path.curve(
      to: Pt(x: 9, y: 0), controlPoint1: Pt(x: 1.3, y: -2.8), controlPoint2: Pt(x: 2.6, y: -1.4))
    path.curve(
      to: Pt(x: 0, y: 11), controlPoint1: Pt(x: 2.6, y: 1.4), controlPoint2: Pt(x: 1.3, y: 2.8))
    path.curve(
      to: Pt(x: -9, y: 0), controlPoint1: Pt(x: -1.3, y: 2.8), controlPoint2: Pt(x: -2.6, y: 1.4))
    path.curve(
      to: Pt(x: 0, y: -11), controlPoint1: Pt(x: -2.6, y: -1.4), controlPoint2: Pt(x: -1.3, y: -2.8)
    )
    paint.setFill()
    path.fill()
  }
  static func heading(
    _ bounds: Box, text: String?, dusk: Bool, serif: Bool, hover: Bool = false, ornament: Bool = true
  )
    -> Box
  {
    let k = min(bounds.height / 1080, bounds.width / 1450)
    let copy = text ?? L10n.text("这一刻，做什么？")
    let face: (CGFloat) -> NSFont = {
      serif ? Lettering.intention($0) : .systemFont(ofSize: $0, weight: .medium)
    }
    let maxSize: CGFloat = (text == nil ? 53 : copy.count <= 6 ? 82 : 72) * k
    let width = min(1220 * k, bounds.width * 0.81)
    let spacing = serif ? Lettering.titleSpacing : 0.045
    let (lines, size) = Lettering.fit(
      copy, width: width, maxSize: maxSize, minSize: 32 * k, spacing: spacing, face: face)
    let paint = dusk ? color(0xfff4d9) : color(0x482330)
    let cy = bounds.height * 0.225 - (lines.count > 1 ? 21 * k : 0)
    let height = size * 1.32 * Double(lines.count)
    let headBox = Box(x: bounds.midX - width / 2, y: cy - height / 2, width: width, height: height)
    if ornament {
      emblem(
        Pt(x: bounds.midX, y: headBox.minY - 34 * k), scale: k, paint: dusk ? color(0xffdc99) : color(0x924733))
    }
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    let shadow = NSShadow()
    shadow.shadowBlurRadius = 17 * k
    shadow.shadowColor = dusk ? color(0x240e28, 0.43) : color(0xfff3bb, 0.9)
    shadow.shadowOffset = CGSize(width: 0, height: -2 * k)
    shadow.set()
    var lineWidth: CGFloat = 0
    for (i, s) in lines.enumerated() {
      let y = cy + (Double(i) - Double(lines.count - 1) / 2) * size * 1.32
      let w = Lettering.note(s, face(size), paint, size * spacing).size().width
      lineWidth = max(lineWidth, w)
      Lettering.write(
        s, bounds.midX + size * spacing * 0.5, y, face(size), paint,
        spacing: size * spacing, anchor: 0.5, limit: width)
    }
    let hit = headBox.insetBy(dx: (width - min(width, lineWidth)) / 2 - 46 * k, dy: -8 * k)
    if hover || text == nil { glyph("pencil", hit.maxX - 15 * k, cy, 19 * k, paint) }
    return hit
  }
}
