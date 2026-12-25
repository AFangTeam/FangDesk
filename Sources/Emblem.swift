import AppKit

/// Optical primitives shared by the calibrated summit and the independent artwork.
extension Summit {
  var skyTitle: String {
    return scene?.motif.name ?? L10n.text("日落")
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
  func point(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ ink: NSColor) {
    ink.setFill()
    NSBezierPath(ovalIn: Box(x: x - r, y: y - r, width: r * 2, height: r * 2)).fill()
  }
  func glow(_ center: Pt, _ radius: CGFloat, _ ink: NSColor) {
    let c = ink.usingColorSpace(.sRGB) ?? ink
    let wash = NSGradient(
      colors: [c, c.withAlphaComponent(c.alphaComponent * 0.30), c.withAlphaComponent(0)],
      atLocations: [0, 0.47, 1], colorSpace: .sRGB)!
    wash.draw(fromCenter: center, radius: 0, toCenter: center, radius: radius, options: [])
  }
  func littleStar(_ p: Pt, _ r: CGFloat, _ tone: NSColor) {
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
    let positions: [(CGFloat, CGFloat, CGFloat)] = [(-48, 14, 0.44), (0, -4, 0.82), (44, -17, 0.56)]
    for (x, y, scale) in positions {
      ctx.saveGState()
      ctx.translateBy(x: x + 10 * t, y: y - 7 * sin(t * .pi))
      ctx.rotate(by: -0.13 + 0.14 * cos(scale * 4))
      ctx.scaleBy(x: scale, y: scale * (1 + 0.22 * sin(t * 10 + scale * 3)))
      let wing = NSBezierPath()
      wing.move(to: Pt(x: -26, y: -5))
      wing.curve(to: .zero, controlPoint1: Pt(x: -14, y: -7), controlPoint2: Pt(x: -8, y: -5))
      wing.curve(to: Pt(x: 24, y: -11), controlPoint1: Pt(x: 7, y: -9), controlPoint2: Pt(x: 13, y: -11))
      wing.curve(to: Pt(x: 1, y: 2.5), controlPoint1: Pt(x: 11, y: -7), controlPoint2: Pt(x: 6, y: -4))
      wing.curve(to: Pt(x: -26, y: -5), controlPoint1: Pt(x: -8, y: -2), controlPoint2: Pt(x: -13, y: -3.5))
      wing.close()
      ink.withAlphaComponent(0.24 + 0.42 * scale).setFill()
      wing.fill()
      ctx.restoreGState()
    }
  }
  private func planet(_ t: CGFloat, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.rotate(by: -0.34 + 0.12 * t)
    // Atmospheric celestial aura (Apple Astronomy dial feel)
    glow(.zero, 72, color(0xdbe8ff, 0.22))
    glow(.zero, 42, color(0xfff5db, 0.24))
    let orbit = Box(x: -56, y: -12, width: 112, height: 24)
    let far = NSBezierPath(ovalIn: orbit)
    far.lineWidth = 0.85
    color(0xfff7e6, 0.34).setStroke()
    far.stroke()
    let sphere = NSBezierPath(ovalIn: Box(x: -23, y: -23, width: 46, height: 46))
    NSGradient(
      colors: [color(0xfffaf0, 0.94), color(0xdce6f2, 0.72), color(0x6b82a3, 0.30)],
      atLocations: [0, 0.56, 1], colorSpace: .sRGB)!.draw(in: sphere, angle: 54)
    // Subtle sunlit limb
    sphere.lineWidth = 0.7
    color(0xffffff, 0.46).setStroke()
    sphere.stroke()
    // Gossamer front ring with specular fade
    for k in 0..<24 {
      let u0 = CGFloat(k) / 24, u1 = CGFloat(k + 1) / 24
      let a0 = u0 * .pi, a1 = u1 * .pi
      let p0 = Pt(x: -cos(a0) * 56, y: sin(a0) * 12)
      let p1 = Pt(x: -cos(a1) * 56, y: sin(a1) * 12)
      let fade = sin(Double((u0 + u1) * 0.5) * .pi)
      stroke([p0, p1], color(0xfff9ea, 0.20 + 0.62 * fade), 1.0 + 1.1 * fade)
    }
    let phase = t * 2 * .pi + 0.44
    let moonPt = Pt(x: 56 * cos(phase), y: 12 * sin(phase))
    glow(moonPt, 11, color(0xfff2cc, 0.45))
    point(moonPt.x, moonPt.y, 2.8, color(0xfffaf0, 0.94))
    littleStar(Pt(x: -33, y: -28), 4.2, color(0xfff6dd, 0.78))
  }
  private func sprig(_ t: CGFloat, _ ink: NSColor) {
    // Translucent botanical light shadow with dewdrop bokeh—no heavy opaque clipart leaves.
    glow(Pt(x: 4, y: 0), 56, ink.withAlphaComponent(0.11))
    let stemPts: [Pt] = (0...24).map { i in
      let u = CGFloat(i) / 24
      let x = -38 + u * 72
      let y = 21 - u * 45 + sin(u * .pi) * 6
      return Pt(x: x, y: y)
    }
    for i in 0..<(stemPts.count - 1) {
      let u = Double(i) / Double(stemPts.count - 1)
      let fade = sin(.pi * max(0.08, u))
      stroke([stemPts[i], stemPts[i + 1]], ink.withAlphaComponent(0.42 * fade), 1.35 * (1 - 0.45 * u))
    }
    let ctx = NSGraphicsContext.current!.cgContext
    let leaves: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
      (-12, 13, -1.96, 0.92), (2, 7, 0.22, 0.96), (11, 0, -1.62, 0.76), (22, -12, 0.08, 0.78),
      (31, -21, -0.74, 0.58),
    ]
    for (x, y, angle, k) in leaves {
      ctx.saveGState()
      ctx.translateBy(x: x, y: y)
      ctx.rotate(by: angle + 0.07 * sin(.pi * t))
      ctx.scaleBy(x: k, y: k)
      let path = NSBezierPath()
      path.move(to: .zero)
      path.curve(to: Pt(x: 30, y: -3), controlPoint1: Pt(x: 8, y: -10), controlPoint2: Pt(x: 20, y: -8))
      path.curve(to: .zero, controlPoint1: Pt(x: 21, y: 6.5), controlPoint2: Pt(x: 9, y: 6.5))
      path.close()
      NSGradient(
        starting: ink.withAlphaComponent(0.46 * k),
        ending: ink.withAlphaComponent(0.14 * k))!.draw(in: path, angle: 20)
      path.lineWidth = 0.65
      ink.withAlphaComponent(0.28).setStroke()
      path.stroke()
      ctx.restoreGState()
    }
    glow(Pt(x: 32, y: -22), 10, color(0xfff9e6, 0.36))
    point(32, -22, 1.8, color(0xfffdf5, 0.85))
  }
  private func sail(_ t: CGFloat, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    glow(Pt(x: 0, y: -6), 44, color(0xfff4d6, 0.18))
    for (a, b, y, op) in [(-64.0, -24.0, 18.0, 0.28), (28, 66, 18, 0.28), (-38, 18, 24, 0.22), (-16, 30, 29, 0.16)] {
      stroke([Pt(x: a, y: y), Pt(x: b, y: y)], ink.withAlphaComponent(op), 0.9)
    }
    ctx.translateBy(x: -3 + t * 12, y: sin(t * .pi) * 1.5)
    let canvas = NSBezierPath()
    canvas.move(to: Pt(x: 0, y: -32))
    canvas.curve(to: Pt(x: -20, y: 7), controlPoint1: Pt(x: -5, y: -16), controlPoint2: Pt(x: -16, y: -1))
    canvas.line(to: Pt(x: 0, y: 7))
    canvas.close()
    NSGradient(starting: ink.withAlphaComponent(0.76), ending: ink.withAlphaComponent(0.26))!.draw(in: canvas, angle: -15)
    let jib = NSBezierPath()
    jib.move(to: Pt(x: 3.5, y: -22))
    jib.curve(to: Pt(x: 19, y: 7), controlPoint1: Pt(x: 11, y: -11), controlPoint2: Pt(x: 17, y: 0))
    jib.line(to: Pt(x: 3.5, y: 7))
    jib.close()
    NSGradient(starting: ink.withAlphaComponent(0.52), ending: ink.withAlphaComponent(0.18))!.draw(in: jib, angle: 15)
    stroke([Pt(x: -22, y: 11), Pt(x: 23, y: 11)], ink.withAlphaComponent(0.54), 1.7)
    stroke([Pt(x: -16, y: 14.5), Pt(x: 17, y: 14.5)], ink.withAlphaComponent(0.22), 0.9)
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
    let dropY = -16 + t * 28
    glow(Pt(x: 0, y: dropY), 14, ink.withAlphaComponent(0.24))
    point(0, dropY, max(1.4, 5.2 * (1 - t * 0.72)), ink.withAlphaComponent(0.86))
    for i in 0...2 {
      let u = CGFloat(i)
      let r = 21 + u * 21 + v * 5
      let h = r * 0.18
      let path = NSBezierPath(ovalIn: Box(x: -r, y: 14 - h, width: r * 2, height: h * 2))
      path.lineWidth = 1.25 - u * 0.24
      ink.withAlphaComponent(0.58 - u * 0.17).setStroke()
      path.stroke()
    }
    for (a, b, w) in [(4.0, 14.0, 1.3), (10, 18.5, 0.9), (6, 23.5, 0.7)] {
      stroke([Pt(x: -a, y: b), Pt(x: a, y: b)], ink.withAlphaComponent(0.46), w)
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
    for s in 0..<(stars.count - 1) {
      let a = stars[s], b = stars[s + 1]
      for k in 0..<10 {
        let u0 = CGFloat(k) / 10, u1 = CGFloat(k + 1) / 10
        let p0 = Pt(x: a.x + (b.x - a.x) * u0, y: a.y + (b.y - a.y) * u0)
        let p1 = Pt(x: a.x + (b.x - a.x) * u1, y: a.y + (b.y - a.y) * u1)
        let fade = sin(.pi * Double((u0 + u1) * 0.5))
        stroke([p0, p1], color(0xdcebff, 0.34 * fade), 0.85)
      }
    }
    for (index, p) in stars.enumerated() {
      let focus = 1 - min(1, abs(CGFloat(index) - 4 * t))
      let star = index % 2 == 0 ? color(0xfff4d6) : color(0xe8f5ff)
      glow(p, 14 + 8 * focus, star.withAlphaComponent(0.22 + 0.14 * focus))
      littleStar(p, (index % 2 == 0 ? 5.2 : 3.6) + 1.8 * focus, star)
      point(p.x, p.y, 1.6, star)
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

  func design(_ scene: Composition, _ fraction: Double, focus: Bool, fieldInk: NSColor? = nil) {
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
    let ink = fieldInk ?? (focus ? color(0xfff4d9) : headline)
    if focus || (scene.busy && !scene.strongContrast) {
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
