import AppKit

/// Drawing coordinates follow Summit's flipped 344 point canvas. Every motif
/// shares its keyboard, timer, drop target, preview and teleprompter.
extension Summit {
  var skyTitle: String { plan?.caption ?? scene?.motif.name ?? "太阳" }
  var lightInk: Bool { scene?.dark == true || (scene?.analyzed == false && scene?.ridge == false) }
  var headline: NSColor { lightInk ? color(0xfff6dc) : color(0x422432) }
  func stroke(_ points: [Pt], _ tone: NSColor, _ width: CGFloat, close: Bool = false) {
    guard let p = points.first else { return }
    let path = NSBezierPath()
    path.move(to: p)
    for point in points.dropFirst() { path.line(to: point) }
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    path.lineWidth = width
    if close {
      path.close()
      tone.setFill()
      path.fill()
    } else {
      tone.setStroke()
      path.stroke()
    }
  }
  func sparkle(_ point: Pt, _ radius: CGFloat, _ tone: NSColor) {
    var points = [Pt]()
    for i in 0..<8 {
      let t = Double(i) * Double.pi / 4.0
      let r = (i % 2 == 0 ? radius : radius * 0.24)
      points.append(Pt(x: point.x + cos(t) * r, y: point.y + sin(t) * r * 1.32))
    }
    stroke(points, tone, 0, close: true)
  }
  func design(_ scene: Composition, _ fraction: Double) {
    let t = min(1.0, max(0.0, fraction))
    let presets: [Motif: [Int]] = [
      .kite: [0xffecae, 0xc54d2c], .moon: [0xfcf7d9, 0xafcbff],
      .lantern: [0xffed96, 0xe34e27], .constellation: [0xffedbc, 0xc3dcff],
      .drawing: [0xfff5cc, 0xffab6a],
    ]
    let palette = scene.palette.count == 2 ? scene.palette : presets[scene.motif] ?? [0xffefbb, 0xf69a68]
    let light = color(palette[0])
    let accent = color(palette[1])
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    let hero = Pt(x: 172 + (demo ? sin(t * .pi) * 18 : 0), y: 222 - 42 * t)
    ctx.translateBy(x: hero.x, y: hero.y)
    let glow = NSGradient(colors: [
      light.withAlphaComponent(0.60), accent.withAlphaComponent(0.2), accent.withAlphaComponent(0),
    ])!
    glow.draw(fromCenter: .zero, radius: 2, toCenter: .zero, radius: 128, options: [])
    let shade = NSShadow()
    shade.shadowColor = color(0x34203b, 0.33)
    shade.shadowBlurRadius = 10
    shade.shadowOffset = CGSize(width: 0, height: -2)
    shade.set()
    ctx.saveGState()
    let fade = demo ? max(0.0, 1.0 - max(0.0, t - 0.66) / 0.22) : 1.0
    ctx.setAlpha(fade)
    let scale = 1.0 - 0.12 * t
    ctx.scaleBy(x: scale, y: scale)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    switch scene.motif {
    case .moon:
      let disc = NSBezierPath(ovalIn: Box(x: -62, y: -62, width: 124, height: 124))
      NSGradient(starting: light, ending: accent)!.draw(in: disc, angle: 75)
      NSGraphicsContext.saveGraphicsState()
      disc.addClip()
      accent.withAlphaComponent(0.19).setFill()
      for (x, y, r) in [(-30.0, -16.0, 18.0), (-11, -38, 8), (26, 28, 20), (-18, 34, 9), (34, 1, 9)] {
        NSBezierPath(ovalIn: Box(x: x - r, y: y - r, width: 2 * r, height: 2 * r)).fill()
      }
      let night = Box(x: -31 - 80 * t, y: -74, width: 145, height: 148)
      color(0x18304b, 0.64).setFill()
      NSBezierPath(ovalIn: night).fill()
      NSGraphicsContext.restoreGraphicsState()
    case .lantern:
      let shell = NSBezierPath()
      shell.move(to: Pt(x: -27, y: 51))
      shell.curve(to: Pt(x: -47, y: -43), controlPoint1: Pt(x: -30, y: 27), controlPoint2: Pt(x: -58, y: -7))
      shell.curve(to: Pt(x: 47, y: -43), controlPoint1: Pt(x: -41, y: -65), controlPoint2: Pt(x: 41, y: -65))
      shell.curve(to: Pt(x: 27, y: 51), controlPoint1: Pt(x: 58, y: -7), controlPoint2: Pt(x: 30, y: 27))
      shell.close()
      NSGradient(starting: accent, ending: light)!.draw(in: shell, angle: 90)
      for sign in [-1.0, 1.0] {
        stroke(
          [Pt(x: sign * 26, y: -56), Pt(x: sign * 27, y: 0), Pt(x: sign * 15, y: 49)], color(0xfff4bb, 0.58),
          1.3)
      }
      color(0x92371c).setFill()
      NSBezierPath(ovalIn: Box(x: -27, y: 45, width: 54, height: 12)).fill()
      color(0xffda74).setFill()
      NSBezierPath(ovalIn: Box(x: -21, y: 46, width: 42, height: 8)).fill()
      sparkle(Pt(x: 0, y: 37), 13, .white)
    case .kite:
      ctx.rotate(by: -0.23 + 0.12 * sin(t * 3.14))
      let tips = [Pt(x: 0, y: -70), Pt(x: 56, y: -12), Pt(x: 0, y: 51), Pt(x: -56, y: -12)]
      for i in 0..<4 {
        let inks = [
          light, accent, accent.blended(withFraction: 0.38, of: light)!,
          light.blended(withFraction: 0.35, of: accent)!,
        ]
        stroke([tips[i], tips[(i + 1) % 4], Pt(x: 0, y: -12)], inks[i], 1, close: true)
      }
      let tail = NSBezierPath()
      tail.move(to: Pt(x: 0, y: 50))
      tail.curve(to: Pt(x: -64, y: 93), controlPoint1: Pt(x: -5, y: 91), controlPoint2: Pt(x: -50, y: 56))
      tail.lineWidth = 2
      light.setStroke()
      tail.stroke()
      for p in [Pt(x: -12, y: 69), Pt(x: -44, y: 76)] {
        stroke(
          [
            Pt(x: p.x - 7, y: p.y - 6), Pt(x: p.x + 7, y: p.y + 6), Pt(x: p.x - 4, y: p.y + 8),
            Pt(x: p.x + 5, y: p.y - 7),
          ], accent, 1, close: true)
      }
    case .constellation, .drawing:
      let fallback: [[[Double]]] = [
        [[4, 43], [20, 58], [34, 46], [48, 58], [65, 51], [76, 29], [94, 17]],
        [[34, 46], [39, 22], [52, 16], [76, 29]],
      ]
      for line in plan?.drawing ?? fallback {
        let points = line.map { Pt(x: ($0[0] - 50) * 1.57, y: ($0[1] - 50) * 1.57) }
        stroke(points, color(0x29243e, scene.dark ? 0.4 : 0.74), 5.2)
        stroke(points, light, scene.motif == .drawing ? 2.9 : 2.1)
        for (index, p) in points.enumerated()
        where scene.motif == .constellation || index == 0 || index == points.count - 1 {
          sparkle(p, CGFloat(index % 3 == 0 ? 8 : 4), index % 2 == 0 ? light : accent)
        }
      }
    default: break
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()
    if demo && t > 0.85 { return }
    for i in 0..<13 {
      let phase = Double(i) * 2.39996 + 0.34 * t
      let distance = 79.0 + Double(i % 5) * 7.0
      let p = Pt(x: cos(phase) * distance, y: sin(phase) * distance * 0.79)
      let lit = Double(i) / 13.0 <= t
      sparkle(p, lit ? 4.5 : 2.0, light.withAlphaComponent(lit ? 0.96 : 0.45))
    }
  }
}
