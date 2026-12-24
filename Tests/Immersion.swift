import AppKit

/// Private fixtures are optional and live only in the test output directory.
/// Normal CI uses the bundled photographs plus the synthetic mountain night.
@MainActor func checkImmersion(_ dest: URL) throws {
  let sky = dest.appendingPathComponent("test-night.png")
  try dusk(sky, stars: true)
  let huge = Array(repeating: [[0.0,0.0],[50.0,50.0],[100.0,100.0]], count: 7)
  let route: [[[Double]]] = [
    [[1,73],[21,62],[35,22],[45,45],[59,11],[70,52],[79,39],[99,76]],
    [[24,77],[31,69],[49,76],[57,71],[78,79]],
  ]
  assertDesk("numeric strokes only", SkyField.valid(route) && !SkyField.valid(huge)
    && !SkyField.valid([[[0,0],[101,3]]]) && !SkyField.valid([[[1,1],[1,2]]])
    && !SkyField.valid([[[1,1],[.nan,2]]]) && !SkyField.valid([[[1,1],[83]]]))
  let fixtures: [(Motif, String)] = [
    (.aurora,"stars"),(.meteor,"night_sky"),(.fireflies,"forest"),(.mistbow,"waterfall"),
    (.tide,"river"),(.petals,"flower"),(.trace,"stars"),(.ink,"stars"),(.sail,"lake"),(.constellation,"stars"),
  ]
  let sizes: [CGSize] = [
    CGSize(width: 1280, height: 720), CGSize(width: 1470, height: 956),
    CGSize(width: 1920, height: 1080), CGSize(width: 2560, height: 1440),
  ]
  for size in sizes {
    let screen = Box(origin: .zero, size: size)
    var sample = SkySample(sky, canvas: size, detectFaces: false)!
    sample.hasBrightSource = false
    sample.subject = nil
    sample.skyline = nil
    sample.faces = []
    let dock = Box(x: size.width * 0.28, y: size.height * 0.72,
                   width: size.width * 0.44, height: size.height * 0.19)
    for (name, hint) in fixtures {
      var plan = DeskPlan(version: 2, mode: .create, wallpaper: .keep)
      plan.action = .water
      plan.motif = name
      if name == .trace { plan.skyLines = route }
      if name == .ink {
        plan.skyLines = [
          [[34,43],[73,5],[48,64],[34,43]], [[48,64],[73,5],[56,85],[48,64]],
          [[48,64],[48,96],[52,72],[48,64]], [[4,66],[14,74],[26,76],[42,70]],
        ]
      }
      sample.sceneHints = [hint]
      let scene = Composition.build(
        size: size, plan: plan, original: false, sample: sample, obstacles: [dock], safe: screen)
      let label = "\(name.rawValue) \(Int(size.width))"
      assertDesk(label + " clear of centered clock", scene.motif == name && scene.field != nil
        && abs(scene.clockFrame.midX - screen.midX) < 0.1 && scene.clockFrame.height < scene.frame.height)
      guard let field = scene.field else { continue }
      assertDesk(label + " clear of folders and native widgets", screen.contains(field.box)
        && Place.fits(field.box, [scene.clockFrame, dock], 4) && field.box.contains(field.hit)
        && field.hit.contains(scene.anchor) && field.hit.width <= 106)
      let moved = Composition.build(
        size: size, plan: plan, original: false, sample: sample, obstacles: [field.box, dock], safe: screen)
      assertDesk(label + " occupied patch moves or retires",
                 moved.field.map { Place.fits($0.box, [field.box, dock], 4) } ?? true)
      let focus = FocusView.placement(in: screen, panorama: false, scene: scene)
      assertDesk(label + " focus keeps the same reflection or anchor",
        focus.contains(field.box) && abs(focus.midX-screen.midX) < 0.1)
      if size.width == 1920 {
        try paintSky(dest.appendingPathComponent("design-\(name.rawValue).jpg"), sky, size, plan, scene)
      }
      if name == .trace && size.width == 1280 {
        try checkSkyButton(plan, scene, field)
      }
    }
  }
  let photos = dest.appendingPathComponent("Wallpapers")
  let files = (try? FileManager.default.contentsOfDirectory(at: photos, includingPropertiesForKeys: nil)) ?? []
  for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) where file.pathExtension == "jpg" {
    let size = sizes[2]
    guard let sample = SkySample(file, canvas: size, detectFaces: true) else { continue }
    var plan = DeskPlan(version: 2, mode: .create, wallpaper: .keep)
    plan.action = .focus
    let scene = Composition.build(size: size, plan: plan, original: false, sample: sample)
    let name = "real-" + file.deletingPathExtension().lastPathComponent
    print("PHOTO", name, sample.sceneHints.sorted(), sample.hasBrightSource, scene.motif.rawValue,
          scene.selectable.map(\.rawValue), scene.field?.box as Any)
    try paintSky(dest.appendingPathComponent(name + ".jpg"), file, size, plan, scene)
    for style in scene.selectable {
      plan.motif = style
      let choice = Composition.build(size: size, plan: plan, original: false, sample: sample)
      try paintSky(dest.appendingPathComponent(name + "-" + style.rawValue + ".jpg"), file, size, plan, choice)
    }
  }
}

@MainActor private func checkSkyButton(_ plan: DeskPlan, _ scene: Composition, _ field: SkyField) throws {
  let summit = Summit(frame: Box(x: 0, y: 0, width: 344, height: 168))
  summit.plan = plan
  summit.scene = scene
  summit.detached = true
  var presses = 0
  summit.primaryAction = { if $0 == .water { presses += 1 } }
  let layer = SkyLayer()
  layer.place(field, summit: summit, menu: { NSMenu() })
  defer { layer.hide() }
  let button = layer.target
  let receipt = layer.receipt(scene, active: true)
  assertDesk("independent transparent art and small action", layer.frame == field.box
    && layer.art.window?.isOpaque == false && layer.art.window?.ignoresMouseEvents == true
    && button.window?.ignoresMouseEvents == false && button.window?.frame.size == field.hit.size
    && receipt["visible"] as? Bool == true && receipt["customTrace"] as? Bool == true
    && receipt["backplate"] as? Bool == false && receipt["lines"] == nil)
  func event(_ type: NSEvent.EventType, x: CGFloat) -> NSEvent {
    NSEvent.mouseEvent(
      with: type, location: Pt(x:x,y:button.bounds.midY), modifierFlags: [], timestamp: 1,
      windowNumber: button.window!.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!
  }
  button.mouseDown(with: event(.leftMouseDown, x: button.bounds.midX))
  button.mouseUp(with: event(.leftMouseUp, x: -5))
  button.mouseDown(with: event(.leftMouseDown, x: button.bounds.midX))
  button.mouseUp(with: event(.leftMouseUp, x: button.bounds.midX))
  assertDesk("cancel outside and deliver one tap", presses == 1)
  assertDesk("accessibility press dispatches the same action", button.accessibilityPerformPress() && presses == 2)
  summit.sceneVisible = true
  layer.update()
  assertDesk("no hidden target during focus", layer.art.isHidden && button.window?.ignoresMouseEvents == true
    && !button.accessibilityPerformPress())
  summit.sceneVisible = false
  layer.update()
  assertDesk("restored after focus", !layer.art.isHidden && button.window?.ignoresMouseEvents == false)
  layer.hide()
  assertDesk("retires both surfaces", layer.frame == nil && button.window?.isVisible == false && !button.accessibilityPerformPress())
}
