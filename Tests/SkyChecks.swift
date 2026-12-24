import AppKit

var galleryTime: Date {
  Calendar(identifier: .gregorian).date(
    from: DateComponents(
      year: 2027, month: 1, day: 1, hour: 20, minute: 27))!
}

// A test backdrop for moon/stars where the example album has no night photo.
@MainActor func dusk(_ url: URL, stars: Bool) throws {
  let size = CGSize(width: 1920, height: 1080)
  let bounds = Box(origin: .zero, size: size)
  try snapshot(url, size: size) {
    let stops: [Int] =
      stars ? [0x0b1225, 0x1d3558, 0x7b88a5, 0xf5c5a1] : [0x111d38, 0x3b536f, 0x948aa1, 0xfac6a7]
    let gradient = NSGradient(
      colors: stops.map { color($0) }, atLocations: [0, 0.40, 0.65, 1], colorSpace: .sRGB)!
    gradient.draw(in: bounds, angle: 90)
    for i in 1...(stars ? 600 : 120) {
      let x = CGFloat((i * 7919) % 1920)
      let y = CGFloat((i * i * 673 + i * 17 + 619) % 660)
      let r = CGFloat(4 + i % 7) / 12
      color(0xfffbf3, 0.2 + Double(i % 9) * 0.055).setFill()
      NSBezierPath(ovalIn: Box(x: x, y: y, width: r * 2, height: r * 2)).fill()
    }
    for i in 0...4 {
      let path = NSBezierPath()
      path.move(to: Pt(x: 0, y: 1080))
      for index in 0...1920 {
        let x = Double(index)
        let t = x + Double(i) * 147.46 + (stars ? 100 : 0)
        let y0 = 502 + Double(i) * 78 + sin(t * 0.010) * 39 + cos(t * 0.023) * 18
        let y = y0 + sin(t * 0.057) * 7 + sin(t * 0.11) * 3 + sin(t * 0.42) * 1.35
        path.line(to: Pt(x: x, y: y))
      }
      path.line(to: Pt(x: 1920, y: 1080))
      path.close()
      let ink = [0x505c7c, 0x354565, 0x2b3751, 0x14233b, 0x11182a][i]
      NSGradient(starting: color(ink, 0.89), ending: color(ink, 0.3))!.draw(in: path, angle: 90)
    }
  }
}

@MainActor func paintSky(
  _ file: URL, _ wallpaper: URL, _ size: CGSize, _ plan: DeskPlan, _ scene: Composition,
  phase: Double? = nil, at clock: Date = galleryTime
) throws {
  let bg = NSImage(contentsOf: wallpaper)!
  let sun = Summit(frame: Box(x: 0, y: 0, width: 344, height: 344))
  sun.plan = plan
  sun.scene = scene
  sun.detached = scene.field != nil
  sun.horizon = scene.ridge
  try snapshot(file, size: size) {
    let k = max(size.width / bg.size.width, size.height / bg.size.height)
    let box = Box(
      x: (size.width - bg.size.width * k) / 2, y: (size.height - bg.size.height * k) / 2,
      width: bg.size.width * k, height: bg.size.height * k)
    bg.draw(
      in: box, from: .zero, operation: .copy, fraction: 1, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.clip(to: scene.clockFrame)
    ctx.translateBy(x: scene.frame.minX, y: scene.frame.minY)
    ctx.scaleBy(x: scene.frame.width / 344, y: scene.frame.height / 344)
    if let phase { sun.scenery(phase, aligned: scene.ridge) } else { sun.clockFace(at: clock) }
    ctx.restoreGState()
    if let field = scene.field, phase == nil { paintArtwork(sun, field) }
  }
}

@MainActor func skyChecks(_ dest: URL) async throws {
  let moon = dest.appendingPathComponent("dusk.png")
  let stars = dest.appendingPathComponent("stars.png")
  try dusk(moon, stars: false)
  try dusk(stars, stars: true)
  var tiles = [Motif: (URL, Box)]()
  for dimensions in [(1920.0, 1080.0), (1470, 956), (1280, 720)] {
    let size = CGSize(width: dimensions.0, height: dimensions.1)
    for n in 0..<7 {
      let path = n == 5 ? moon : n == 6 ? stars : resource("album\(n)", "jpg")
      var sample = SkySample(path, canvas: size, detectFaces: true)!

      var plan = DeskPlan(version: 2, mode: .create, wallpaper: .keep)
      let scene = Composition.build(size: size, plan: plan, original: false, sample: sample)
      print(
        "SAMPLE", n, Int(size.width), scene.motif.rawValue, scene.selectable.map(\.rawValue), scene.frame,
        scene.contour != nil, scene.busy, scene.dark)
      let name = "sky-\(Int(size.width))-\(n)"
      if n >= 5 {
        assertDesk(name + " finds night from pixels", scene.motif == (n == 5 ? .moon : .constellation))
      }
      let file = dest.appendingPathComponent(name + ".jpg")
      try paintSky(file, path, size, plan, scene)
      if size.width == 1920 {
        if tiles[scene.motif] == nil { tiles[scene.motif] = (file, scene.clockFrame.union(scene.field?.box ?? scene.frame)) }
        if scene.contour != nil {
          for t in [0.48, 0.9] {
            try paintSky(dest.appendingPathComponent("sun-\(t).jpg"), path, size, plan, scene, phase: t)
          }
        }
      }
      assertDesk(
        name + " clock center and responsive focus",
        abs(scene.frame.midX - size.width / 2) < 0.001 && scene.frame.minY >= 38
          && abs(
            FocusView.placement(in: Box(origin: .zero, size: size), panorama: false, scene: scene).midX - size
              .width / 2) < 0.001
      )
      plan.placement = [0.63, 0.39]
      for motif in Motif.publicSet + [.lantern, .kite, .drawing] {
        plan.motif = motif
        let choice = Composition.build(size: size, plan: plan, original: false, sample: sample)
        assertDesk(
          name + " " + motif.rawValue + " stays in approved set",
          choice.motif == (scene.selectable.contains(motif) ? motif : scene.recommended)
            && choice.frame == scene.frame && choice.adjusted
            && choice.selectable.allSatisfy({ Motif.publicSet.contains($0) }))
      }
      sample.faces = [Box(x: 0.43, y: 0.20, width: 0.14, height: 0.40)]
      let portrait = Composition.build(size: size, plan: plan, original: false, sample: sample)
      assertDesk(name + " face strips figurative marks", portrait.selectable == [.glint])
      sample.faces = []
      sample.hasBrightSource = true
      let hot = Composition.build(size: size, plan: plan, original: false, sample: sample)
      assertDesk(
        name + " does not invent another light source",
        !hot.selectable.contains(.sun) && !hot.selectable.contains(.moon))
    }
  }
  try challengeChecks(dest)
  let grid: [Motif] = [.sun, .moon, .mistbow, .arc, .constellation, .glint]
  if grid.allSatisfy({ tiles[$0] != nil }) {
    let span: CGFloat = 830
    let height: CGFloat = 664
    let size = CGSize(width: span * 3 + 12, height: height * 2 + 6)
    try snapshot(dest.appendingPathComponent("Elements.jpg"), size: size) {
      color(0xfaf8f5).setFill()
      Box(origin: .zero, size: size).fill()
      let ctx = NSGraphicsContext.current!.cgContext
      for (index, motif) in grid.enumerated() {
        let (file, frame) = tiles[motif]!
        let bg = NSImage(contentsOf: file)!
        let box = Box(
          x: CGFloat(index % 3) * (span + 6), y: CGFloat(index / 3) * (height + 6), width: span, height: height)
        ctx.saveGState()
        ctx.clip(to: box)
        let origin = Pt(x: box.midX - frame.midX, y: box.midY - max(height * 0.5, frame.midY))
        bg.draw(
          in: Box(origin: origin, size: bg.size), from: .zero, operation: .copy, fraction: 1,
          respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
        ctx.restoreGState()
      }
    }
  }
}

@MainActor private func challengeChecks(_ dest: URL) throws {
  let screen = CGSize(width: 1470, height: 956)
  let whole = Box(origin: .zero, size: screen)
  let clean = DeskPlan(version: 2, mode: .gift, wallpaper: .keep)
  for kind in [
    "paper", "ink", "daylight", "luminary", "fullmoon", "split", "texture", "portrait", "dusk", "afterglow",
  ] {
    let picture = dest.appendingPathComponent("challenge-" + kind + ".png")
    try snapshot(picture, size: screen) {
      color(
        kind == "paper"
          ? 0xfffcf4
          : kind == "daylight" || kind == "portrait" ? 0x9ed9f4 : kind == "afterglow" ? 0x522623 : 0x182231
      ).setFill()
      whole.fill()
      switch kind {
      case "luminary", "fullmoon":
        color(0xfffcf7).setFill()
        let width = kind == "fullmoon" ? 260.0 : 87.0
        NSBezierPath(ovalIn: Box(x: 360, y: 200, width: width, height: width)).fill()
      case "split":
        color(0xf8f8f8).setFill()
        Box(x: 0, y: 0, width: 735, height: 956).fill()
      case "texture":
        color(0xf8f8f8).setFill()
        for row in 0..<53 {
          for x in 0..<42 {
            Box(x: CGFloat(36 * x + 18 * (row % 2)), y: CGFloat(18 * row), width: 18, height: 18).fill()
          }
        }
      default: break
      }
    }
    var sample = SkySample(picture, canvas: screen, detectFaces: false)!
    if kind == "luminary" || kind == "fullmoon" || kind == "dusk" { sample.sceneHints = ["night_sky"] }
    if kind == "daylight" || kind == "portrait" { sample.sceneHints = ["sky", "blue_sky"] }
    if kind == "portrait" { sample.faces = [Box(x: 0.45, y: 0.15, width: 0.1, height: 0.45)] }
    let scene = Composition.build(size: screen, plan: clean, original: false, sample: sample)
    try paintSky(dest.appendingPathComponent("contrast-" + kind + ".jpg"), picture, screen, clean, scene)
    assertDesk(
      "conservative scene " + kind,
      scene.frame.midX == 735 && scene.selectable.contains(scene.motif)
        && (kind == "dusk"
          ? scene.motif == .moon : kind == "daylight" ? scene.motif == .arc : scene.motif == .glint)
    )
    if kind == "luminary" || kind == "fullmoon" {
      assertDesk(
        "detects a compact existing light without labels",
        sample.hasBrightSource && !scene.selectable.contains(.moon))
    }
    if kind == "portrait" { assertDesk("quiet near overlapping face", scene.quietMark) }
    if kind == "paper" || kind == "ink" {
      assertDesk("automatic text polarity " + kind, scene.dark == (kind == "ink"))
    }
    if kind == "split" { assertDesk("clock changes ink across a sharp boundary", scene.leftInkIsLight == false) }
    if kind == "texture" || kind == "split" {
      assertDesk("extra contrast " + kind, scene.busy && scene.strongContrast && scene.selectable == [.glint])
    }
  }
  // Odd widths, asymmetric menu and Dock insets, and one extreme panorama.
  for (w, h) in [(1365, 767), (1471, 957), (2049, 1153), (5120, 1440)] {
    let size = CGSize(width: w, height: h)
    let safe = Box(x: 93, y: 46, width: w - 120, height: h - 66)
    let frame = Composition.build(size: size, plan: clean, original: true, sample: nil, safe: safe)
    assertDesk(
      "safe original wallpaper fit \(w)",
      safe.contains(frame.frame) && abs(frame.frame.midX - size.width / 2) < 0.001 && !frame.dark)
  }
}

@MainActor func paintArtwork(_ sun: Summit, _ field: SkyField) {
  let ctx = NSGraphicsContext.current!.cgContext
  ctx.saveGState()
  ctx.clip(to: field.box)
  ctx.translateBy(x: field.box.minX, y: field.box.minY)
  ctx.scaleBy(x: field.box.width / SkyField.canvas.width, y: field.box.height / SkyField.canvas.height)
  sun.paintField(field, progress: 0, response: 0, focus: false)
  ctx.restoreGState()
}
