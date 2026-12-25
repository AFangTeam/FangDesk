import AppKit

/// The canvas is transparent outside the illustration. Coordinates below are
/// relative to the tip of the meteor, a firefly or the mast, never the clock.
extension Summit {
  func paintField(_ field: SkyField, progress: Double, response: Double, focus: Bool) {
    guard let scene else { return }
    let t = min(1, max(0, progress))
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    ctx.translateBy(x: 220, y: 96)
    if demo && t > 0.63 {
      // Leave a quiet echo of the tap beneath the year and its four words.
      let reveal = min(1.0, (t - 0.63) / 0.29)
      if reveal > 0.22 {
        let tone = field.lightInk ? color(0xffefae) : color(field.hue)
        for j in 0..<24 {
          let s = rand(j, 2)
          let spread = 0.5 - 0.5 * cos(.pi * reveal)
          let p = Pt(x: (s - 0.5) * 353 * spread,
                     y: -21 * spread + 32 * sin(s * 5.3 - 2.8 * reveal) + (rand(j, 4) - 0.5) * 39)
          sparkle(p, 1.2 + rand(j, 7) * 3.7, tone, (0.23 + 0.66 * rand(j, 3)) * (reveal - 0.22))
        }
      }
      if reveal >= 1 { return }
      ctx.setAlpha(1 - reveal)
    }
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    defer { ctx.endTransparencyLayer() }
    let bright = focus || field.lightInk
    let ink = color(focus ? 0xfff4dc : field.hue)
    let pulse = min(1.0, max(0, response))
    let phase = t + pulse * 0.21
    ctx.saveGState()
    switch scene.motif {
    case .aurora: aurora(phase, field)
    case .meteor: meteor(phase)
    case .fireflies: fireflies(phase)
    case .mistbow: sprayBow(phase)
    case .tide: reflections(phase, light: bright)
    case .petals: petals(phase, light: bright)
    case .ink: paperCut(field, phase, ink, light: bright)
    case .trace: traceSky(field.lines, phase, ink, light: bright)
    case .flight: swifts(phase, ink)
    case .sail: skiff(phase, ink)
    case .sun:
      let p = Pt(x: 0, y: 18 * t)
      let r = 37.0 * (1 - 0.67 * t)
      ctx.setAlpha(1 - t * t)
      glow(p, 93 - 19 * t, color(0xffc984, 0.55))
      glow(p, r + 22 + pulse * 7, color(0xffeead, 0.90))
      let disk = NSBezierPath(ovalIn: Box(x: -r, y: p.y - r, width: r * 2, height: r * 2))
      NSGradient(starting: color(0xfffee3), ending: color(0xffd995))!.draw(in: disk, angle: 90)
    default:
      ctx.translateBy(x: -172, y: -scene.markY)
      design(scene, min(1, phase), focus: focus, fieldInk: ink)
    }
    ctx.restoreGState()
    if pulse > 0 {
      let tone = color(bright ? 0xffdea1 : 0xfff6d7, 0.28 * pulse)
      glow(field.focalPoint, 31 + 28 * pulse, tone)
    }
  }

  // Deterministic so focus, hover and a later redraw all agree on where each mote was.
  private func rand(_ n: Int, _ salt: Int) -> Double {
    let f = sin(Double(n * 571 + salt * 19) * 97.371) * 79461.5702
    return f - floor(f)
  }
  private func sparkle(_ p: Pt, _ radius: Double, _ hue: NSColor, _ gain: Double) {
    glow(p, radius * 5.5, hue.withAlphaComponent(gain * 0.19))
    glow(p, radius * 2.35, hue.withAlphaComponent(gain * 0.45))
    littleStar(p, radius, hue.withAlphaComponent(gain))
    point(p.x, p.y, min(radius * 0.34, 2.4), color(0xfffeec, gain))
  }

  private func aurora(_ t: Double, _ field: SkyField) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    let edge = field.horizon ?? [96,96]
    let mask = NSBezierPath()
    mask.move(to: Pt(x: -220, y: -96))
    mask.line(to: Pt(x: 220, y: -96))
    for i in edge.indices.reversed() {
      mask.line(to: Pt(x: -220 + 440 * CGFloat(i) / CGFloat(edge.count - 1), y: edge[i]))
    }
    mask.close()
    mask.addClip()
    // The rays fall into two folds, with a dim blue fringe above the green line.
    for layer in 0..<2 {
      let front = layer == 1
      let tint = front ? color(0x6affc9) : color(0xb09fff)
      let gradient = NSGradient(colors: [
        tint.withAlphaComponent(0), tint.withAlphaComponent(0.14), tint.withAlphaComponent(0.55),
        front ? color(0x92ffee) : color(0x86c3ff), tint.withAlphaComponent(0),
      ], atLocations: [0, 0.30, 0.67, 0.87, 1], colorSpace: .sRGB)!
      for j in 0...504 {
        let u = Double(j) / 504
        let x = (u - 0.5) * 422
        let fall = pow(max(0,sin(.pi * u)), 0.9)
        let sway = 1.65 * t + (front ? 0 : 2.35)
        let curve = 18 * sin(6 * u + sway) + 10 * cos(15 * u - 2 * t)
        let y = curve + (front ? 16 : -3)
        let h = min(86 + y, (60 + 30 * rand(j, layer) + 16 * sin(u * 24 + sway)) * (0.64 + 0.36 * fall))
        if h < 21 { continue }
        let a = fall * (front ? 0.56 : 0.34) * (0.51 + rand(j, 31) * 0.49)
        ctx.saveGState()
        ctx.translateBy(x: x, y: y)
        ctx.rotate(by: 0.16 * sin(5 * u + sway))
        ctx.setAlpha(a)
        gradient.draw(in: Box(x: -0.79, y: -h, width: 1.58, height: h + 4), angle: 90)
        ctx.restoreGState()
      }
    }
    for i in 0..<36 {
      point(rand(i,1) * 350 - 175, rand(i,3) * 106 - 56, 0.27 + rand(i,4), color(0xd6fffd, 0.77))
    }
    ctx.scaleBy(x: min(1, field.box.height * 440 / (field.box.width * 192)), y: 1)
    sparkle(Pt(x: 0, y: min(1, edge[edge.count / 2] - 3)), 8, color(0xe5fff9), 1)
  }

  // Closed paths become translucent glass/light-folded sheets; open paths become
  // smooth fading atmospheric contrails. No dark outlines or harsh flat fills.
  private func paperCut(_ field: SkyField, _ t: Double, _ ink: NSColor, light: Bool) {
    guard let paths = field.lines else { return }
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.translateBy(x: 0, y: -4.5 * sin(t * 3))
    // Subtle ambient halo behind the focal point so the silhouette breathes with the sky.
    let haloTone = light ? color(0xfff4d6, 0.24) : color(0xffffff, 0.22)
    glow(field.focalPoint, 54, haloTone)
    let highlight = light ? color(0xfffef8) : color(0xffffff)
    let tint = light ? color(0xf3dec0) : ink.blended(withFraction: 0.42, of: color(0xffffff))!
    let shade = light ? color(0xd8c3a5) : ink.blended(withFraction: 0.18, of: color(0xeef4fa))!
    for (index, path) in paths.enumerated() {
      let points = path.map(SkyField.star)
      if points.count > 3, points.last == points.first {
        let p = NSBezierPath()
        p.move(to: points[0])
        for point in points.dropFirst() { p.line(to: point) }
        p.close()
        let layerAlpha = max(0.32, (light ? 0.72 : 0.66) - Double(index) * 0.14)
        let top = (index == 0 ? highlight : tint).withAlphaComponent(layerAlpha)
        let bottom = (index == 0 ? tint : shade).withAlphaComponent(layerAlpha * 0.62)
        NSGradient(starting: top, ending: bottom)!.draw(in: p, angle: 64 + Double(index) * 18)
        // Specular gossamer ridge highlight instead of a dark outline.
        p.lineWidth = 0.8
        p.lineJoinStyle = .round
        highlight.withAlphaComponent(light ? 0.52 : 0.68).setStroke()
        p.stroke()
      } else if points.count >= 2 {
        // Smooth Catmull-Rom / quadratic contrail with tapered opacity and soft glow.
        var dense = [Pt]()
        let stepsPerSeg = 14
        for s in 0..<(points.count - 1) {
          let p0 = points[max(0, s - 1)]
          let p1 = points[s]
          let p2 = points[s + 1]
          let p3 = points[min(points.count - 1, s + 2)]
          for k in 0..<stepsPerSeg {
            let u = CGFloat(k) / CGFloat(stepsPerSeg)
            let u2 = u * u
            let u3 = u2 * u
            let x = 0.5 * ((2 * p1.x) + (-p0.x + p2.x) * u
              + (2 * p0.x - 5 * p1.x + 4 * p2.x - p3.x) * u2
              + (-p0.x + 3 * p1.x - 3 * p2.x + p3.x) * u3)
            let y = 0.5 * ((2 * p1.y) + (-p0.y + p2.y) * u
              + (2 * p0.y - 5 * p1.y + 4 * p2.y - p3.y) * u2
              + (-p0.y + 3 * p1.y - 3 * p2.y + p3.y) * u3)
            dense.append(Pt(x: x, y: y))
          }
        }
        dense.append(points.last!)
        let trailTone = light ? color(0xfff7e2) : highlight
        for k in 0..<(dense.count - 1) {
          let u = Double(k) / Double(max(1, dense.count - 1))
          let fade = pow(sin(.pi * min(1, max(0, u))), 0.85) * (0.35 + 0.65 * u)
          stroke([dense[k], dense[k + 1]], trailTone.withAlphaComponent(0.46 * fade), 0.55 + 1.15 * fade)
          if k % 6 == 0 && u > 0.35 {
            glow(dense[k], 7.5, trailTone.withAlphaComponent(0.11 * fade))
          }
        }
      }
    }
    sparkle(field.focalPoint, 4.2, light ? color(0xfff3cc) : color(0xffffff), (light ? 0.82 : 0.68) + 0.14 * sin(6 * t))
  }

  private func meteor(_ t: Double) {
    let ctx = NSGraphicsContext.current!.cgContext
    for i in 0..<3 {
      ctx.saveGState()
      let a = [1.0,0.52,0.32][i]
      let x = [0.0,-112.0,79.0][i] - 45 * sin(t * 1.6)
      let y = [0.0,-25.0,40.0][i] + 16 * sin(t * 1.6)
      ctx.translateBy(x: x, y: y)
      ctx.rotate(by: -0.315)
      for k in 0...68 {
        let u = Double(k) / 69
        let left = u * 193 * a
        let hue = color(i == 0 ? 0xffe8b6 : 0xb8ddff, a * pow(1-u,1.8))
        stroke([Pt(x: left,y: 0), Pt(x: left + 2.95 * a,y: 0)], hue, a * (2.4 - 1.97 * u))
        if k % 2 == 0 { glow(Pt(x:left,y:0), 10, color(0xffcf8e, 0.225 * pow(1-u,3) * a)) }
      }
      sparkle(.zero, 10 * a, color(i == 0 ? 0xffedbb : 0xe2f5ff), a)
      ctx.restoreGState()
    }
  }

  private func fireflies(_ t: Double) {
    for i in 0..<38 {
      let depth = pow(rand(i, 9), 1.6)
      let u = rand(i, 1)
      let x = (u - 0.5) * 354 + 10 * sin(4.5 * t + Double(i))
      let wave = 25 * sin(5.2 * u + 0.7) + 9 * cos(11 * u)
      let y = wave + (rand(i, 2) - 0.5) * 60 + 9 * cos(t * 6 + 3.6 * Double(i))
      let r = 0.6 + 2.8 * depth
      let gain = 0.51 + 0.42 * sin(9 * t + Double(i * i))
      let ink = color(i % 3 == 1 ? 0xb6f59d : 0xffcd5a)
      let p = Pt(x:x,y:y)
      glow(p, min(90 - abs(y), 6 + r * 5), ink.withAlphaComponent(gain * 0.74))
      glow(p, r * 1.9, color(0xffde71, gain))
      point(x,y,r * 0.61, color(0xfffec9, 0.31 + gain * 0.69))
    }
    let lead = Pt(x:0,y:4 * sin(8*t))
    glow(lead,31,color(0xffc153,0.35))
    sparkle(lead,6.1,color(0xffed9e),0.98)
  }

  private func sprayBow(_ t: Double) {
    // The spectral edge is on the outside, violet on the inside. No solid band.
    let spectrum = [0xff6d65,0xffae64,0xffeb87,0x92f29b,0x6adce6,0x7c99ff,0xc199fd]
    for j in 0...48 {
      let v = Double(j) / 48
      let r = 191 - 25 * v + sin(t * 3.2) * 5
      let tone = color(spectrum[min(6,Int(v * 7))])
      let alpha = pow(sin(v * .pi), 0.68) * 0.31
      for k in 0..<86 {
        func p(_ step: Int) -> Pt {
          let angle = (Double(step)/86 - 0.5) * 2.57
          return Pt(x: r * sin(angle), y: 142 - r * cos(angle))
        }
        let gain = pow(sin(.pi * Double(k)/86), 1.4) * max(0, min(1, (89 - p(k).y) / 32))
        stroke([p(k),p(k+1)],tone.withAlphaComponent(gain * alpha),1.12)
      }
    }
    for i in 0..<51 {
      let x = (rand(i, 9) - 0.5) * 213
      let y = (rand(i, 7) - 0.47) * 103 - 9 * sin(5 * t + Double(i))
      let a = rand(i, 13)
      point(x,y,0.55 + a * 0.91, color(0xfffbed,0.78 * a))
    }
    sparkle(Pt(x: 0, y: -29 + 4 * sin(t * 4)), 6.8, color(0xfff3c6), 0.93)
  }

  private func reflections(_ t: Double, light: Bool) {
    let ink = color(light ? 0xffde91 : 0xfffae3)
    for i in 0..<129 {
      let y = rand(i,1) * 118 - 59
      let spread = (y + 65) * 0.9 + 48
      let x = spread * (rand(i,2) - 0.5) * 2 + sin(y * 2.3 - t * 5) * 11
      let a = rand(i,3) * max(0,1-abs(y)/66)
      let d = (1 + rand(i,5) * 14) * (1 + y / 102)
      stroke([Pt(x:x,y:y), Pt(x:x+d,y:y-0.42)],ink.withAlphaComponent(a),0.45 + a * 1.5)
    }
    for i in 0...9 {
      let x = i == 0 ? 0 : (rand(i,2)-0.5) * 165
      let y = i == 0 ? 0 : (rand(i,6)-0.5) * 76
      sparkle(Pt(x:x,y:y),i == 0 ? 10 : 2 + 3 * rand(i,1), ink, 0.7 + 0.3 * sin(t*11+Double(i)))
    }
  }

  private func petals(_ t: Double, light: Bool) {
    let ctx = NSGraphicsContext.current!.cgContext
    let path = NSBezierPath()
    path.move(to: Pt(x: 0, y: -8))
    path.curve(to: Pt(x: 0.8, y: 10), controlPoint1: Pt(x: -9.5, y: -11), controlPoint2: Pt(x: -7, y: 5))
    path.curve(to: Pt(x: 1.5, y: -8.5), controlPoint1: Pt(x: 5.5, y: 5.5), controlPoint2: Pt(x: 9.5, y: -7))
    path.close()
    for i in 0...14 {
      let u = i == 0 ? 0.5 : rand(i, 4)
      let phase = Double(i) + 2.4 * t
      let x = i == 0 ? 2 : (u - 0.5) * 340 + 13 * sin(phase)
      let y = i == 0 ? 0 : 22 * sin(u * 5.2) + (rand(i, 6) - 0.5) * 74 + 8 * sin(phase)
      let k = i == 0 ? 1.05 : 0.28 + 0.62 * rand(i, 9)
      let blush = color(light ? 0xffd5cc : 0xe8a8a2)
      let cream = color(0xfff9f2)
      // Soft bokeh aura for atmospheric depth.
      glow(Pt(x: x, y: y), 10 + 14 * k, blush.withAlphaComponent(0.14 + 0.10 * k))
      ctx.saveGState()
      ctx.translateBy(x: x, y: y)
      ctx.rotate(by: i == 0 ? 0.62 + 0.30 * t : phase)
      ctx.scaleBy(x: k * (0.72 + 0.28 * cos(phase)), y: k)
      ctx.setAlpha(min(0.76, 0.22 + k * 0.46))
      NSGradient(starting: cream.withAlphaComponent(0.92), ending: blush.withAlphaComponent(0.55))!.draw(in: path, angle: 68)
      ctx.restoreGState()
    }
    sparkle(Pt(x: 2, y: 0), 3.6, color(0xfff6e5), 0.72)
  }

  private func swifts(_ t: Double, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    let flock: [(Double, Double, Double)] = [
      (-164, 10, 0.22), (-126, 20, 0.32), (-92, 9, 0.42), (-54, 15, 0.36), (-28, -8, 0.56),
      (0, 2, 0.84), (44, -18, 0.58), (78, -13, 0.34), (108, -32, 0.36), (144, -39, 0.20),
    ]
    for (i, bird) in flock.enumerated() {
      let (x, y, k) = bird
      let beat = sin(10 * t + Double(i) * 8)
      ctx.saveGState()
      ctx.translateBy(x: x + 24 * t, y: y - 8 * t + 1.8 * beat)
      ctx.scaleBy(x: k, y: k)
      ctx.rotate(by: -0.14 + 0.22 * cos(Double(i)))
      let p = NSBezierPath()
      p.move(to: Pt(x: -28, y: -7 * beat - 5))
      p.curve(to: Pt(x: 0, y: -1), controlPoint1: Pt(x: -15, y: -7 * beat - 3), controlPoint2: Pt(x: -7, y: -8))
      p.curve(to: Pt(x: 28, y: -9 * beat - 7), controlPoint1: Pt(x: 8, y: -9), controlPoint2: Pt(x: 16, y: -9 * beat - 5))
      p.curve(to: Pt(x: 2, y: 1.5), controlPoint1: Pt(x: 11, y: -6 * beat), controlPoint2: Pt(x: 8, y: -0.5))
      p.line(to: Pt(x: -0.5, y: 3.5))
      p.line(to: Pt(x: -3, y: 1.5))
      p.curve(to: Pt(x: -28, y: -7 * beat - 5), controlPoint1: Pt(x: -12, y: -2.5), controlPoint2: Pt(x: -18, y: -3 * beat))
      p.close()
      // Atmospheric perspective: distant birds dissolve softly into the sky.
      ink.withAlphaComponent(0.18 + 0.44 * k).setFill()
      p.fill()
      ctx.restoreGState()
    }
  }

  private func skiff(_ t: Double, _ ink: NSColor) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    defer { ctx.restoreGState() }
    ctx.translateBy(x: 16 * t - 2, y: 8 + 1.2 * sin(8 * t))
    // Soft luminous mist behind a minimalist backlit sail silhouette.
    glow(Pt(x: -4, y: -16), 54, color(0xfff1cf, 0.22))
    let mainSail = NSBezierPath()
    mainSail.move(to: Pt(x: -1, y: -56))
    mainSail.curve(to: Pt(x: -26, y: 4), controlPoint1: Pt(x: -8, y: -32), controlPoint2: Pt(x: -28, y: -13))
    mainSail.line(to: Pt(x: -1, y: 2))
    mainSail.close()
    NSGradient(starting: color(0xfff9ea, 0.78), ending: color(0xf4d2a4, 0.34))!.draw(in: mainSail, angle: -18)
    let jib = NSBezierPath()
    jib.move(to: Pt(x: 3, y: -44))
    jib.curve(to: Pt(x: 20, y: 4), controlPoint1: Pt(x: 12, y: -26), controlPoint2: Pt(x: 19, y: -9))
    jib.line(to: Pt(x: 3, y: 2))
    jib.close()
    NSGradient(starting: color(0xfffdf5, 0.62), ending: color(0xebd8be, 0.22))!.draw(in: jib, angle: 16)
    // Gossamer mast and soft translucent horizon line instead of a heavy solid hull.
    stroke([Pt(x: 0.5, y: -58), Pt(x: 0.5, y: 8)], ink.withAlphaComponent(0.32), 0.9)
    stroke([Pt(x: -27, y: 8.5), Pt(x: 24, y: 8.5)], ink.withAlphaComponent(0.46), 1.8)
    stroke([Pt(x: -22, y: 7.4), Pt(x: 20, y: 7.4)], color(0xfff5dc, 0.52), 0.85)
    // Shimmering water reflection bands fading into the sea.
    for i in 0..<24 {
      let y = 13 + Double(i) * 1.9
      let x = 2.5 * sin(2.6 * y + 4 * t) - 1
      let w = 24 * (1 - Double(i) / 26) * (0.35 + rand(i, 4))
      let a = 0.32 * (1 - Double(i) / 25)
      stroke([Pt(x: x - w, y: y), Pt(x: x + w * 0.5, y: y)], color(0xffe7b8, a), 1.0)
      stroke([Pt(x: x + 2, y: y - 0.9), Pt(x: x + w, y: y - 0.9)], color(0xfffaf0, a * 0.85), 0.65)
    }
    sparkle(Pt(x: 0, y: 9), 3.8, color(0xfff6db), 0.72)
  }

  private func traceSky(_ paths: [[[Double]]]?, _ t: Double, _ ink: NSColor, light: Bool) {
    let lines = paths ?? [
      [[3,65],[22,39],[30,54],[47,11],[62,51],[69,39],[91,68]],
      [[25,81],[42,70],[53,77],[64,72],[97,89]],
    ]
    let stars = light ? color(0xfff3d4) : ink
    let total = lines.reduce(0) { $0 + $1.count }
    var index = 0
    for line in lines {
      let points = line.map(SkyField.star)
      for s in 0..<max(0, points.count - 1) {
        let a = points[s], b = points[s + 1]
        for k in 0..<12 {
          let u0 = CGFloat(k) / 12, u1 = CGFloat(k + 1) / 12
          let p0 = Pt(x: a.x + (b.x - a.x) * u0, y: a.y + (b.y - a.y) * u0)
          let p1 = Pt(x: a.x + (b.x - a.x) * u1, y: a.y + (b.y - a.y) * u1)
          let fade = sin(.pi * Double((u0 + u1) * 0.5))
          stroke([p0, p1], stars.withAlphaComponent(0.38 * fade), 0.9)
        }
      }
      for p in points {
        let gain = max(0, 1 - abs(Double(index) - min(1, t) * Double(total - 1)))
        if light && (index % 3 == 0 || gain > 0.2) {
          sparkle(p, 2.8 + 3.6 * gain, stars, 0.86)
        } else {
          glow(p, 6 + 6 * gain, stars.withAlphaComponent(0.24))
          point(p.x, p.y, 1.8 + 1.8 * gain, stars.withAlphaComponent(0.84))
        }
        index += 1
      }
    }
  }
}
