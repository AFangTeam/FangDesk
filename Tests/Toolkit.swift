import AppKit

@MainActor private func drawUtilities(_ dest: URL, host: Mountain) throws {
  let previous = DeskTheme.current
  DeskTheme.current = .original
  defer { DeskTheme.current = previous }
  let now = galleryTime
  let order: [Item] = [.resume, .water, .habit, .palette, .rest, .milestone]
  let prefs = host.prefs
  prefs.set(["12 月 28 日 · 筛完海边的底片了，明天接着调夜景那一组的颜色。"], forKey: "reflections")
  prefs.set("每天拍一张", forKey: "daily.name")
  let day = Milestone(
    title: "去看雪", date: Milestone.day(Milestone.calendar.date(byAdding: .day, value: 12, to: now)!))
  prefs.set(try JSONEncoder().encode(day), forKey: "day.event")
  prefs.set(now.addingTimeInterval(36), forKey: "rest.end")
  let cups = host.everyday[.water]!
  cups.addCup(3 - cups.cups(now), at: now)
  prefs.set(
    [0, 1, 3, 4, 6].map { Milestone.day(Milestone.calendar.date(byAdding: .day, value: 0 - $0, to: now)!) },
    forKey: "daily.log")
  for width: CGFloat in [344, 164] {
    let frame = Box(x: 0, y: 0, width: (width + 16) * 3 + 16, height: 376)
    try snapshot(
      dest.appendingPathComponent(width > 200 ? "Utilities.jpg" : "Small.jpg"),
      size: CGSize(width: frame.width * 2, height: frame.height * 2)
    ) {
      let ctx = NSGraphicsContext.current!.cgContext
      ctx.scaleBy(x: 2, y: 2)
      NSGradient(starting: color(0x526978), ending: color(0x293e50))!.draw(in: frame, angle: 70)
      for (i, k) in order.enumerated() {
        let v = EverydayCard(k, host: host)
        v.frame = Box(x: 0, y: 0, width: width, height: 164)
        ctx.saveGState()
        ctx.translateBy(x: 16 + CGFloat(i % 3) * (width + 16), y: 16 + CGFloat(i / 3) * 180)
        NSBezierPath(roundedRect: v.bounds, xRadius: 22, yRadius: 22).addClip()
        v.paint(now)
        ctx.restoreGState()
      }
    }
  }
}

@MainActor private func drawMarks(_ dest: URL) throws {
  let cases: [(Motif, SkyAction, String, Int, Int, Int)] = [
    (.flight, .rest, "blue_sky", 0x96c4dd, 0xffe2bf, 0x466b7b),
    (.sprig, .habit, "forest", 0x214745, 0x44806c, 0x142d30),
    (.sail, .reflection, "lake", 0xf6e3bf, 0x8bc1c9, 0x366778),
    (.planet, .rest, "night_sky", 0x0b1832, 0x344879, 0x0b1424),
  ]
  let field = Box(x: 0, y: 0, width: 308, height: 330)
  var entries = [(Summit, NSImage)]()
  for (motif, action, context, sky, haze, hills) in cases {
    let url = dest.appendingPathComponent("Field-" + motif.rawValue + ".png")
    try snapshot(url, size: CGSize(width: 616, height: 660)) {
      let ctx = NSGraphicsContext.current!.cgContext
      ctx.scaleBy(x: 2, y: 2)
      NSGradient(starting: color(sky), ending: color(haze))!.draw(in: field, angle: 90)
      for i in 0...2 {
        let a = CGFloat(i)
        let line = NSBezierPath()
        let y: CGFloat = 243 + a * 26
        line.move(to: Pt(x: -1, y: 331))
        line.line(to: Pt(x: -1, y: y))
        if motif == .sail {
          if i == 0 {
            line.curve(
              to: Pt(x: 310, y: 241), controlPoint1: Pt(x: 50, y: 224), controlPoint2: Pt(x: 235, y: 298))
          } else {
            line.line(to: Pt(x: 309, y: y - 1))
          }
        } else {
          line.curve(
            to: Pt(x: 310, y: y + 6), controlPoint1: Pt(x: 100, y: y + (i == 1 ? -43 : 59)),
            controlPoint2: Pt(x: 225, y: y + (i == 1 ? 61 : -48)))
        }
        line.line(to: Pt(x: 309, y: 331))
        line.close()
        color(hills, 0.2 + a * 0.16).setFill()
        line.fill()
      }
    }
    let size = CGSize(width: 1536, height: 990)
    var sample = SkySample(url, canvas: size, detectFaces: false)!
    sample.faces = []
    sample.subject = nil
    sample.skyline = nil
    sample.sceneHints = [context]
    sample.hasBrightSource = false
    var plan = DeskPlan(version: 2, mode: .create, wallpaper: .keep)
    plan.action = action
    let composition = Composition.build(size: size, plan: plan, original: false, sample: sample)
    assertDesk(
      "action and scene select " + motif.rawValue + " at center",
      composition.motif == motif && abs(composition.frame.midX - size.width / 2) < 0.1)
    plan.motif = motif
    sample.faces = [Box(x: 0.42, y: 0.22, width: 0.15, height: 0.18)]
    let protected = Composition.build(size: size, plan: plan, original: false, sample: sample)
    assertDesk(
      "face vetoes " + motif.rawValue, protected.motif == .glint && !protected.selectable.contains(motif))
    sample.faces = []
    sample.hasBrightSource = true
    let glare = Composition.build(size: size, plan: plan, original: false, sample: sample)
    assertDesk("existing light vetoes " + motif.rawValue, !glare.selectable.contains(motif))
    let sun = Summit(frame: Box(x: 0, y: 0, width: 344, height: 344))
    sun.plan = plan
    sun.scene = composition
    entries.append((sun, NSImage(contentsOf: url)!))
  }
  try snapshot(dest.appendingPathComponent("Marks.jpg"), size: CGSize(width: 2464, height: 660)) {
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: 2, y: 2)
    for (i, entry) in entries.enumerated() {
      ctx.saveGState()
      ctx.translateBy(x: CGFloat(i) * 308, y: 0)
      ctx.clip(to: field)
      entry.1.draw(in: field, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
      ctx.translateBy(x: field.midX - 172 * 0.85, y: 29)
      ctx.scaleBy(x: 0.85, y: 0.85)
      entry.0.clockFace(at: galleryTime)
      ctx.restoreGState()
    }
  }
}

@MainActor func checkToolkit(_ dest: URL, examples: URL) async throws {
  try drawMarks(dest)
  for design in ["Writer", "Photographer"] {
    var input =
      try JSONSerialization.jsonObject(
        with: Data(contentsOf: examples.appendingPathComponent(design + ".json"))) as! [String: Any]
    input.removeValue(forKey: "scope")
    input["version"] = 2
    input["chapters"] = ["folders", "widgets", "surprise"]
    let plan = try JSONDecoder().decode(DeskPlan.self, from: JSONSerialization.data(withJSONObject: input))
    let profile = try stage(dest, examples: examples, plan: plan)
    let prefs = try profile.initialize()
    let host = Mountain()
    defer {
      host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
      host.focus.retire(animated: false)
      host.tiles.values.forEach { $0.orderOut(nil) }
      if let status = host.status { NSStatusBar.system.removeStatusItem(status) }
      prefs.removePersistentDomain(forName: profile.suite)
      FD.active = nil
      Looks.current = Looks()
      Ridge.active = nil
      DeskTheme.current = .original
    }
    let writer = design == "Writer"
    host.desktop.sampleWallpaper = resource(writer ? "album3" : "album0", "jpg")
    try host.launch(profile, prefs)
    func verifyColumns(_ phase: String) {
      let frames = host.panelFrames
      let ordered = Array(frames.values)
      assertDesk(
        "\(design) \(phase) respects center and Finder",
        frames["sky"]?.midX == Guides.current.screen.width / 2
          && ordered.enumerated().allSatisfy { i, b in
            Place.fits(b, Array(ordered.prefix(i)) + host.shelf, 3.9)
          })
    }
    verifyColumns("initial")
    assertDesk(
      design + " skips empty album and uses ranked fills",
      !host.picture.hasContent && host.tiles[.picture]?.isVisible == false && !host.supplements.isEmpty
        && host.supplements.isSubset(of: Set(plan.fillers)))
    if !writer {
      host.picture.setLibrary([try Data(contentsOf: resource("album4", "jpg"))])
      host.applyLayout()
      assertDesk(
        "available owner photo replaces optional tile",
        host.tiles[.picture]?.isVisible == true && host.picture.sourceKind == "desktop")
    }
    let note = writer ? "第二章写到了渡口。明天从船开走的那刻接着写。" : "从第七卷开始，选出三张夜景。"
    prefs.set(["12 月 24 日 · " + note], forKey: "reflections")
    verifyColumns("resolved")
    try await renderDesktop(dest.appendingPathComponent(design + ".jpg"), controller: host)
    host.report()
    let status = try String(contentsOf: profile.folder.appendingPathComponent("status.json"), encoding: .utf8)
    assertDesk(
      design + " reports album state without private text",
      status.contains("albumSource") && !status.contains(note) && !status.contains("album4.jpg"))
    if !writer { continue }
    if let item = host.supplements.first {
      host.visible(item, false)
      host.applyLayout()
      assertDesk(
        "explicitly removed fillers stay hidden",
        host.tiles[item]?.isVisible != true && !host.supplements.contains(item))
    }
    host.plan.fill = ["milestone", "water"]
    host.policy.omit = ["milestone"]
    host.applyLayout()
    assertDesk(
      "layout omit and ordered supplement list both respected",
      host.supplements == [.water] && host.tiles[.milestone]?.isVisible != true)
    host.plan.fill = []
    host.applyLayout()
    assertDesk(
      "explicit empty fill keeps every spare slot free",
      host.supplements.isEmpty && host.tiles[.water]?.isVisible != true)
    guard let water = host.everyday[.water], let rest = host.everyday[.rest], let habit = host.everyday[.habit],
      let resume = host.everyday[.resume], let palette = host.everyday[.palette],
      let day = host.everyday[.milestone]
    else { throw SetupIssue("Missing toolkit") }
    let now = Date()
    assertDesk("resume reads the same note as the central reflection", resume.lastLine == note)
    host.performSky(.water)
    assertDesk(
      "water tracks today only",
      water.cups(now) == 1 && water.cups(now.addingTimeInterval(100000)) == 0 && water.addCup(-1, at: now) == 0)
    host.performSky(.rest)
    assertDesk(
      "sky starts a real 60 second break",
      rest.restEnd.timeIntervalSince(now) >= 59 && rest.restEnd.timeIntervalSince(now) <= 62)
    host.performSky(.rest)
    assertDesk("sky can cancel a break", rest.restEnd < now)
    host.performSky(.habit)
    assertDesk(
      "sky habit uses the owner's title and stores today's check",
      habit.habit == plan.habit && habit.checkins == [Milestone.day(now)])
    host.performSky(.habit)
    assertDesk("second press undoes check", habit.checkins.isEmpty)
    assertDesk(
      "palette maps the first and last swatches",
      palette.swatches.count == 5 && palette.swatch(0) == String(format: "#%06X", palette.swatches.first!)
        && palette.swatch(344) == String(format: "#%06X", palette.swatches.last!))
    let leap = Milestone(title: "闰日", date: "2028-02-29")
    assertDesk(
      "civil day arithmetic handles leap years, date defaults and invalid dates",
      leap.days(from: Milestone(title: "前一天", date: "2028-02-28").value!) == 1
        && Milestone(title: "无效", date: "2027-02-29").value == nil
        && (0...6).contains(day.event(now).days(from: now)!))
    try drawUtilities(dest, host: host)
  }
}
