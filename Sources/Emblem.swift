import AppKit

/// The clock, the click target and all ten marks share a 344-point optical axis.
/// Ink, scale and motion stay in the host. A remote agent only names a preference.
extension Summit {
  var skyTitle: String {
    return scene?.motif.name ?? "日落"
  }
  var lightInk: Bool { scene?.dark == true }
  var headline: NSColor {
    if let scene, !scene.ridge, let tone = scene.palette.first { return color(tone) }
    return color(0x422432)
  }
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
  private func point(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ ink: NSColor) {
    ink.setFill()
    NSBezierPath(ovalIn: Box(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
  }
  private func glow(_ center: Pt, _ radius: CGFloat, _ ink: NSColor) {
    let c = ink.usingColorSpace(.sRGB) ?? ink
    let wash = NSGradient(
      colors: [c, c.withAlphaComponent(c.alphaComponent * 0.30), c.withAlphaComponent(0)],
      atLocations: [0, 0.47, 1], colorSpace: .sRGB)!
    wash.draw(fromCenter: center, radius: 0, toCenter: center, radius: radius, options: [])
  }
  private func littleStar(_ p: Pt, _ r: CGFloat, _ tone: NSColor) {
    let path = NSBezierPath()
    path.move(to: Pt(x: p.x, y: p.y - r))
    for (x, y, u, v) in [(1.0, 0.0, 0.0, -1.0), (0, 1, 1, 0), (-1, 0, 0, 1), (0, -1, -1, 0)] {
      path.curve(
        to: Pt(x: p.x + x * r * 0.78, y: p.y + y * r),
        controlPoint1: Pt(x: p.x + u * r * 0.78 * 0.31, y: p.y + v * r * 0.31),
        controlPoint2: Pt(x: p.x + x * r * 0.78 * 0.31, y: p.y + y * r * 0.31))
    }
    tone.setFill()
    path.fill()
  }
  private func flight(_ t: CGFloat, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    let positions: [(CGFloat, CGFloat, CGFloat)] = [(-48, 14, 0.54), (0, -4, 1), (46, -18, 0.67)]
    for (x, y, scale) in positions {
      ctx.saveGState()
      ctx.translateBy(x: x + 12 * t, y: y - 9 * sin(t * .pi))
      ctx.rotate(by: -0.13 + 0.15 * cos(scale * 4))
      ctx.scaleBy(x: scale, y: scale * (1 + 0.28 * sin(t * 12 + scale * 3)))
      let wing = NSBezierPath()
      wing.move(to: Pt(x: -28, y: -7))
      wing.curve(to: .zero, controlPoint1: Pt(x: -15, y: -9), controlPoint2: Pt(x: -9, y: -6))
      wing.curve(to: Pt(x: 26, y: -14), controlPoint1: Pt(x: 7, y: -11), controlPoint2: Pt(x: 13, y: -14))
      wing.curve(to: Pt(x: 1, y: 4), controlPoint1: Pt(x: 12, y: -10), controlPoint2: Pt(x: 7, y: -6))
      wing.curve(to: Pt(x: -28, y: -7), controlPoint1: Pt(x: -9, y: -3), controlPoint2: Pt(x: -14, y: -5))
      wing.close()
      ink.withAlphaComponent(0.5 + 0.42 * scale).setFill()
      wing.fill()
      ctx.restoreGState()
    }
  }
  private func planet(_ t: CGFloat, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.rotate(by: -0.37 + 0.15 * t)
    glow(.zero, 65, ink.withAlphaComponent(0.19))
    let orbit = Box(x: -58, y: -13, width: 116, height: 26)
    let far = NSBezierPath(ovalIn: orbit)
    far.lineWidth = 1.15
    ink.withAlphaComponent(0.62).setStroke()
    far.stroke()
    let sphere = NSBezierPath(ovalIn: Box(x: -26, y: -26, width: 52, height: 52))
    NSGradient(colors: [color(0xffefd0), color(0xc2d6dd), color(0x435673)])!.draw(in: sphere, angle: 58)
    let front = NSBezierPath()
    front.move(to: Pt(x: -58, y: 0))
    front.curve(to: Pt(x: 58, y: 0), controlPoint1: Pt(x: -58, y: 17), controlPoint2: Pt(x: 58, y: 17))
    front.lineWidth = 2.6
    color(0xfff4db, 0.96).setStroke()
    front.stroke()
    let phase = t * 2 * .pi + 0.44
    point(58 * cos(phase), 13 * sin(phase), 3.6, color(0xffdfab))
    littleStar(Pt(x: -34, y: -30), 4.7, ink)
  }
  private func sprig(_ t: CGFloat, _ ink: NSColor) {
    let branch = NSBezierPath()
    branch.move(to: Pt(x: -39, y: 23))
    branch.curve(to: Pt(x: 33, y: -25), controlPoint1: Pt(x: -2, y: 19), controlPoint2: Pt(x: 16, y: -6))
    branch.lineCapStyle = .round
    branch.lineWidth = 1.9
    ink.setStroke()
    branch.stroke()
    let ctx = NSGraphicsContext.current!.cgContext
    let leaves: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
      (-12, 15, -2.04, 1.02), (1, 9, 0.18, 1.05), (10, 2, -1.69, 0.82), (21, -11, 0.02, 0.84),
      (30, -21, -0.80, 0.65),
    ]
    for (x, y, angle, k) in leaves {
      ctx.saveGState()
      ctx.translateBy(x: x, y: y)
      ctx.rotate(by: angle + 0.08 * sin(.pi * t))
      ctx.scaleBy(x: k, y: k)
      let path = NSBezierPath()
      path.move(to: .zero)
      path.curve(to: Pt(x: 33, y: -4), controlPoint1: Pt(x: 8, y: -13), controlPoint2: Pt(x: 22, y: -10))
      path.curve(to: .zero, controlPoint1: Pt(x: 23, y: 8), controlPoint2: Pt(x: 10, y: 8))
      path.close()
      ink.withAlphaComponent(0.48 + k * 0.36).setFill()
      path.fill()
      ctx.restoreGState()
    }
  }
  private func sail(_ t: CGFloat, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    for (a, b, y) in [(-76.0, -34.0, 19.0), (36, 76, 19), (-47, 22, 25), (-21, 37, 30)] {
      stroke([Pt(x: a, y: y), Pt(x: b, y: y)], ink.withAlphaComponent(0.48), 1.1)
    }
    ctx.translateBy(x: -4 + t * 15, y: sin(t * .pi) * 2)
    let canvas = NSBezierPath()
    canvas.move(to: Pt(x: 0, y: -35))
    canvas.curve(to: Pt(x: -22, y: 8), controlPoint1: Pt(x: -6, y: -18), controlPoint2: Pt(x: -17, y: -1))
    canvas.line(to: Pt(x: 0, y: 8))
    canvas.close()
    ink.withAlphaComponent(0.91).setFill()
    canvas.fill()
    stroke([Pt(x: 4, y: -24), Pt(x: 23, y: 8), Pt(x: 4, y: 8)], ink.withAlphaComponent(0.65), 1, close: true)
    stroke([Pt(x: -28, y: 12), Pt(x: 29, y: 12), Pt(x: 21, y: 19), Pt(x: -20, y: 19)], ink, 1, close: true)
  }
  private func glint(_ phase: CGFloat, _ ink: NSColor) {
    let gap: CGFloat = 13
    let n: CGFloat = 55
    for sign: CGFloat in [-1, 1] {
      for i in 0..<32 {
        let u = CGFloat(i) / 32.0
        let x = sign * (gap + n * u)
        stroke([Pt(x: x, y: 0), Pt(x: x + sign * n / 32, y: 0)], ink.withAlphaComponent(0.57 * (1 - u)), 1.15)
      }
    }
    littleStar(.zero, 10.6 - 3.5 * phase, ink)
  }
  private func orbit(_ t: CGFloat, _ ink: NSColor) {
    let a = NSBezierPath()
    let r: CGFloat = 66
    func at(_ angle: CGFloat, _ radius: CGFloat) -> Pt {
      Pt(x: sin(angle) * radius, y: radius * (1 - cos(angle)) + 10 - radius)
    }
    for i in 0...80 {
      let p = at((CGFloat(i) / 40 - 1) * 1.37, r)
      let q = Pt(x: p.x, y: p.y + 38)
      if i == 0 { a.move(to: q) } else { a.line(to: q) }
    }
    a.lineWidth = 1.15
    ink.withAlphaComponent(0.54).setStroke()
    a.stroke()
    for i in -6...6 {
      let angle = CGFloat(i) / 6 * 1.18
      let alpha: CGFloat = i % 3 == 0 ? 0.68 : 0.36
      let x = sin(angle) * r
      let y = 48 - cos(angle) * r
      let d: CGFloat = i % 3 == 0 ? 6 : 3
      stroke(
        [
          Pt(x: x + sin(angle) * 5, y: y - cos(angle) * 5),
          Pt(x: x + sin(angle) * (5 + d), y: y - cos(angle) * (5 + d)),
        ], ink.withAlphaComponent(alpha), 1)
    }
    let phase = 1.26 * t
    let x = sin(phase) * r
    let y = 48 - cos(phase) * r
    point(x, y, 5.5, ink)
    stroke([Pt(x: -83, y: 35), Pt(x: 83, y: 35)], ink.withAlphaComponent(0.33), 1.0)
    littleStar(Pt(x: 0, y: 13), 10, ink.withAlphaComponent(0.93))
  }
  private func ripple(_ t: CGFloat, _ ink: NSColor) {
    let v = sin(t * .pi)
    // A single bead approaches still water. Concentric ellipses keep a shared vanishing point.
    let dropY = -18 + t * 32
    point(0, dropY, max(1.5, 7 * (1 - t * 0.75)), ink)
    for i in 0...2 {
      let u = CGFloat(i)
      let r = 22 + u * 22 + v * 6
      let h = r * 0.19
      let path = NSBezierPath(ovalIn: Box(x: -r, y: 14 - h, width: r * 2, height: h * 2))
      path.lineWidth = 1.65 - u * 0.30
      ink.withAlphaComponent(0.91 - u * 0.25).setStroke()
      path.stroke()
    }
    for (a, b, w) in [(3.0, 14.0, 1.7), (8, 18.5, 1.2), (5, 24.0, 1.0)] {
      stroke([Pt(x: -a, y: b), Pt(x: a, y: b)], ink.withAlphaComponent(0.84), w)
    }
  }
  private func night(_ phase: CGFloat) {
    // A slim illuminated limb with a faint, transparent earthshine. It never uses a black cut-out.
    let r: CGFloat = 36
    let warm = color(0xfff5da)
    glow(.zero, 87, color(0xc8deff, 0.14))
    point(0, 0, r, color(0xb4cded, 0.09))
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.rotate(by: -0.52)
    let limb = NSBezierPath()
    for i in 0...90 {
      let angle = CGFloat(i) / 90 * .pi
      let x = -sin(angle) * r
      let y = -cos(angle) * r
      if i == 0 { limb.move(to: Pt(x: x, y: y)) } else { limb.line(to: Pt(x: x, y: y)) }
    }
    for i in (0...90).reversed() {
      let angle = CGFloat(i) / 90 * .pi
      limb.line(to: Pt(x: -sin(angle) * r * (0.40 + 0.56 * phase), y: -cos(angle) * r))
    }
    limb.close()
    NSGradient(starting: warm, ending: color(0xe3edff, 0.78))!.draw(in: limb, angle: 54)
    ctx.restoreGState()
    littleStar(Pt(x: 27, y: -25), 5.8, warm.withAlphaComponent(0.86))
    point(44, -11, 1.45, warm.withAlphaComponent(0.8))
  }
  private func constellation(_ t: CGFloat) {
    let stars = [Pt(x: -73, y: -12), Pt(x: -40, y: 10), Pt(x: -8, y: -13), Pt(x: 27, y: 13), Pt(x: 70, y: -20)]
    stroke(stars, color(0xd7e7ff, 0.43), 1.05)
    for (index, p) in stars.enumerated() {
      let focus = 1 - min(1, abs(CGFloat(index) - 4 * t))
      let star = index % 2 == 0 ? color(0xfff2cc) : color(0xe4f4ff)
      glow(p, 12 + 7 * focus, star.withAlphaComponent(0.20 + 0.13 * focus))
      littleStar(p, (index % 2 == 0 ? 6 : 4) + 2 * focus, star)
      point(p.x, p.y, 1.9, star)
    }
  }
  private func daylight(_ t: CGFloat, _ scene: Composition, focus: Bool) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    if let edge = scene.contour {
      let clip = NSBezierPath()
      clip.move(to: .zero)
      for (i, y) in edge.enumerated() { clip.line(to: Pt(x: CGFloat(i) * 0.5, y: y - 0.4)) }
      clip.line(to: Pt(x: 344, y: 0))
      clip.close()
      clip.addClip()
    }
    let traced = scene.contour != nil
    let p = Pt(x: 172, y: scene.markY + (traced ? 97 : 34) * pow(t, 1.25))
    let r: CGFloat = traced ? 50.5 : 37 * (1 - 0.65 * t)
    if !traced { ctx.setAlpha(1 - t * t) }
    glow(p, 151, color(0xffba80, focus ? 0.45 : 0.42))
    glow(p, 101, color(0xffdaa6, 0.70))
    glow(p, r + 18, color(0xfff1bf, 0.85))
    let disc = NSBezierPath(ovalIn: Box(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r))
    let a = color(0xfffff0).blended(withFraction: 0.64 * t, of: color(0xffcf83))!
    let b = color(0xffe6ad).blended(withFraction: 0.97 * t, of: color(0xff8056))!
    NSGradient(starting: a, ending: b)!.draw(in: disc, angle: 90)
  }

  // Only the most difficult crops get a quiet translucent backing. Keep
  // ordinary skies untouched. Match the aperture and ink of the same clock.
  func clockBacking() {
    guard scene?.needsBacking == true, !sceneVisible, !quiet else { return }
    let letter = demo && plan?.message != nil
    let height: CGFloat = letter ? 274 : demo || finished != nil ? 207 : scene?.quietMark == true ? 146 : 193
    let bounds = Box(x: 12, y: 1, width: 320, height: height)
    let path = NSBezierPath(roundedRect: bounds, xRadius: 32, yRadius: 32)
    let start = lightInk ? color(0x17202c, 0.95) : color(0xfffcf6, 0.96)
    let end = lightInk ? color(0x1c2230, 0.90) : color(0xeceff1, 0.91)
    NSGradient(starting: start, ending: end)!.draw(in: path, angle: 90)
    color(0xffffff, lightInk ? 0.16 : 0.46).setStroke()
    path.lineWidth = 0.72
    path.stroke()
  }

  func design(_ scene: Composition, _ fraction: Double, focus: Bool) {
    let t = min(1.0, max(0.0, fraction))
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    if demo && t > 0.58 { ctx.setAlpha(max(0, 1 - (t - 0.58) * 5)) }
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    defer { ctx.endTransparencyLayer() }
    if scene.motif == .sun {
      daylight(t, scene, focus: focus)
      return
    }
    if scene.quietMark && !focus && !over && !lit { return }
    ctx.translateBy(x: 172, y: scene.markY)
    let ink = focus ? color(0xfff4d9) : headline
    if focus || (scene.busy && !scene.needsBacking) {
      let shade = NSShadow()
      shade.shadowOffset = CGSize(width: 0, height: -1)
      shade.shadowBlurRadius = 4
      shade.shadowColor = (focus || lightInk ? NSColor.black : NSColor.white).withAlphaComponent(0.68)
      shade.set()
    }
    if focus { ctx.scaleBy(x: 1.12, y: 1.12) }
    switch scene.motif {
    case .flight: flight(t, ink)
    case .planet: planet(t, ink)
    case .sprig: sprig(t, ink)
    case .sail: sail(t, ink)
    case .arc: orbit(t, ink)
    case .ripple: ripple(t, ink)
    case .moon: night(t)
    case .constellation: constellation(t)
    default: glint(t, ink)
    }
  }
}
