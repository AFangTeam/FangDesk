import AppKit
import WebKit

@MainActor func renderDesktop(_ file: URL, controller: Mountain, showReservations: Bool = false) async throws {
  let guide = Guides.current
  let frame = Box(origin: .zero, size: guide.screen)
  guard let source = controller.desktop.source,
    source.deletingLastPathComponent() == resource("album0", "jpg").deletingLastPathComponent(),
    let bg = NSImage(contentsOf: source), let folders = controller.plan.folders
  else {
    throw SetupIssue("Gallery requires a bundled demo wallpaper")
  }
  let anchors = controller.desktop.shelfAnchors
  guard anchors.count == folders.count else { throw SetupIssue("Missing Finder targets") }
  // Public gallery only. Approximate the viewer's Finder size and labels without photographing a desktop.
  let items = folders.indices.map { FolderArt.make($0, folder: folders[$0], theme: DeskTheme.current) }
  var html = [(Box, NSImage)]()
  for card in controller.custom where card.panel.isVisible {
    html.append((Place.flip(card.panel.frame), try await card.web.takeSnapshot(configuration: nil)))
  }
  try snapshot(file, size: guide.screen) {
    let k = max(frame.width / bg.size.width, frame.height / bg.size.height)
    let box = Box(
      x: frame.midX - bg.size.width * k / 2, y: frame.midY - bg.size.height * k / 2, width: bg.size.width * k,
      height: bg.size.height * k)
    bg.draw(
      in: box, from: .zero, operation: .copy, fraction: 1, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
    let ctx = NSGraphicsContext.current!.cgContext
    if showReservations {
      for (i, rect) in controller.deskMap.native.enumerated() {
        let f = rect.insetBy(dx: 8, dy: 8)
        fill(f, color(0x1b3546, 0.65), 23)
        label("保留原生组件  \(i+1)", f.midX, f.midY - 11, 21, .white, .medium, 0.5)
        label("位置示意 · 不显示私人内容", f.midX, f.midY + 20, 13, color(0xf2e8d5), .regular, 0.5)
      }
    }
    for k in Item.allCases {
      guard let tile = controller.tiles[k], tile.isVisible else { continue }
      let frame = tile.frameOnDesk
      let v = tile.inside
      ctx.saveGState()
      ctx.translateBy(x: frame.minX, y: frame.minY)
      ctx.scaleBy(x: frame.width / v.bounds.width, y: frame.height / v.bounds.height)
      if let sun = v as? Summit {
        sun.clockFace()
      } else {
        NSBezierPath(roundedRect: v.bounds, xRadius: 22, yRadius: 22).addClip()
        v.draw(v.bounds)
      }
      ctx.restoreGState()
    }
    if let field = controller.summit.scene?.field, controller.skyLayer.frame != nil {
      paintArtwork(controller.summit, field)
    }
    for (slot, img) in html {
      ctx.saveGState()
      NSBezierPath(roundedRect: slot, xRadius: 22, yRadius: 22).addClip()
      img.draw(in: slot, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
      ctx.restoreGState()
    }
    for (i, item) in items.enumerated() {
      ctx.saveGState()
      let p = anchors[i]
      let box = Box(x: p.x - 40, y: p.y - 40, width: 80, height: 80)
      item.draw(in: box, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
      ctx.setShadow(offset: CGSize(width: 0, height: -1), blur: 4, color: NSColor.black.cgColor)
      label(folders[i].name, p.x, p.y + 42, 13, .white, .medium, 0.5)
      ctx.restoreGState()
    }
  }
}

@MainActor func runDesktops(_ dest: URL, examples: URL) async throws {
  let fm = FileManager.default
  var tests = 0
  for design in ["Classic", "Creative", "Surprise"] {
    for wall in ["mountain", "keep"] {
      let name = design + "-" + wall
      var payload =
        try JSONSerialization.jsonObject(
          with: Data(contentsOf: examples.appendingPathComponent(design + ".json"))) as! [String: Any]
      payload.removeValue(forKey: "scope")
      payload["version"] = 2
      payload["wallpaper"] = wall
      payload["chapters"] = ["folders", "widgets", "surprise"]
      let plan = try JSONDecoder().decode(DeskPlan.self, from: JSONSerialization.data(withJSONObject: payload))
      let profile = try stage(dest, examples: examples, plan: plan)
      let prefs = try profile.initialize()
      let host = Mountain()
      host.desktop.sampleWallpaper = resource(design == "Surprise" ? "album1" : "album0", "jpg")
      try host.launch(profile, prefs)
      for card in host.custom { try await waitForCard(card) }
      if design == "Creative", let old = host.custom.first {
        let request = UUID().uuidString
        try Data(request.utf8).write(to: profile.folder.appendingPathComponent("ReloadCards"), options: .atomic)
        host.tick()
        let next = host.custom.first
        host.tick()
        assertDesk(
          name + " reload exactly once per external request",
          host.cardReload == request && next != nil && next !== old && next === host.custom.first)
        for card in host.custom { try await waitForCard(card) }
      }
      host.report()
      let rec =
        try JSONSerialization.jsonObject(
          with: Data(contentsOf: profile.folder.appendingPathComponent("status.json"))) as! [String: Any]
      assertDesk(
        name + " unified plan",
        rec["status"] as? String == "review" && rec["visualReady"] as? Bool == true
          && rec["annualVisible"] as? Bool == true
          && rec["elementVisible"] as? Bool == true)
      assertDesk(
        name + " folder reservation", host.shelf.count == 4 && rec["folderState"] as? String == "review")
      assertDesk(
        name + " separate Space stack",
        rec["workspace"] as? String == "single-space" && rec["folderShortcuts"] as? Int == 0
          && host.desktop.layer?.ignoresMouseEvents == true
          && host.desktop.layer?.frame.size == CGSize(width: 1, height: 1)
          && DesktopLevel.backdrop.rawValue < Int(CGWindowLevelForKey(.desktopIconWindow))
          && DesktopLevel.backdrop.rawValue < DesktopLevel.tile.rawValue
          && DesktopLevel.tile.rawValue < DesktopLevel.focus.rawValue
          && DesktopLevel.focus.rawValue < NSWindow.Level.normal.rawValue)
      let windows: [NSWindow] =
        [host.desktop.layer!, host.focus] + Array(host.tiles.values)
        + host.custom.map { $0.panel }
      assertDesk(
        name + " all content stays in selected Space",
        windows.allSatisfy({
          $0.collectionBehavior.intersection([.canJoinAllSpaces, .moveToActiveSpace, .fullScreenAuxiliary])
            .isEmpty
        }))
      assertDesk(
        name + " refuses false completion", rec["desktopReady"] as? Bool == false && !host.nativeState.complete)
      assertDesk(name + " own colors", (DeskTheme.current == .original) == (wall == "mountain"))
      assertDesk(name + " annual starts at zero", host.wishes.goals?.goals.allSatisfy { $0.count == 0 } == true)
      var occupied = host.shelf
      let shown =
        host.tiles.values.filter { $0.isVisible }.map { $0.frameOnDesk }
        + host.custom.filter { $0.panel.isVisible }.map { Place.flip($0.panel.frame) }
      for b in shown {
        assertDesk(name + " no overlap", Place.fits(b, occupied, 0.25))
        occupied.append(b)
      }
      for card in host.custom {
        let shape = try await card.web.evaluateJavaScript("[window.innerWidth,window.innerHeight]") as? [Int]
        assertDesk(
          name + " card size " + card.spec.size.rawValue,
          shape == [Int(card.spec.size.points.width), Int(card.spec.size.points.height)])
      }
      // The public renders must not inherit the tester's other desktop widgets or their gaps.
      let originalObstacles = host.others
      host.others = []
      host.applyRails()
      let x =
        host.tiles.filter { $0.key != .summit && $0.value.isVisible }.map { $0.value.frameOnDesk.midX }
        + host.custom.filter { $0.panel.isVisible }.map { $0.panel.frame.midX }
      let left = x.filter { $0 < Guides.current.screen.width / 2 }.count
      assertDesk(name + " balanced clean desktop", abs(x.count - 2 * left) <= 1)
      try await renderDesktop(dest.appendingPathComponent(name + ".jpg"), controller: host)
      if design == "Classic" {
        host.summit.tap()
        assertDesk(name + " native focus preserved", host.summit.timing && host.summit.sceneVisible)
        host.summit.clear()
        assertDesk(name + " prompter can be reused", plan.enablesReading)
      } else {
        assertDesk(
          name + " tools and letter coexist",
          !host.custom.isEmpty && host.summit.hasLetter && !plan.enablesReading)
        let board = NSPasteboard.withUniqueName()
        board.setString("A brief draft", forType: .string)
        assertDesk(name + " opt out of rehearsal", !host.summit.accept(board))
        board.releaseGlobally()
        if design == "Creative" {
          host.summit.tap()
          try await Task.sleep(nanoseconds: 350_000_000)
          let card = host.custom.first { $0.spec.file == "Rest.html" }!
          let holding =
            try await card.web.evaluateJavaScript("document.querySelector('button').classList.contains('hold')")
            as? Bool
          assertDesk(name + " sky click starts viewer card", holding == true && !host.summit.timing)
          let snap = try await card.web.takeSnapshot(configuration: nil)
          try NSBitmapImageRep(data: snap.tiffRepresentation!)!.representation(using: .png, properties: [:])!
            .write(to: dest.appendingPathComponent("rest.png"))
        } else {
          host.summit.demo = true
          host.summit.remaining = 0
          try await renderDesktop(dest.appendingPathComponent(name + "-letter.jpg"), controller: host)
          host.summit.clear()
          assertDesk(name + " keepsake can take a note", host.summit.primaryTitle.contains("明天"))
          var changed = plan
          changed.action = .progress
          host.summit.plan = changed
          host.summit.tap()
          assertDesk(name + " sky can record first goal", host.wishes.goals?.goals.first?.count == 1)
          host.wishes.undoLast()
          assertDesk(name + " reversible", host.wishes.goals?.goals.first?.count == 0)
          changed.action = .unfold
          host.summit.plan = changed
          host.summit.tap()
          assertDesk(name + " custom primary reveal", host.summit.demo)
          host.summit.clear()
        }
      }
      if design == "Surprise" && wall == "keep" {
        let recordKey = "card.test"
        prefs.set("persist", forKey: recordKey)
        _ = prefs.synchronize()
        let next = try stage(dest, examples: examples, plan: plan)
        try Data(profile.id.utf8).write(to: next.folder.appendingPathComponent("BasedOn"))
        let restored = try next.initialize()
        assertDesk("carry across a follow-up chapter", restored.string(forKey: recordKey) == "persist")
        restored.removePersistentDomain(forName: next.suite)
      }
      host.others = originalObstacles
      host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
      host.focus.retire(animated: false)
      for tile in host.tiles.values { tile.orderOut(nil) }
      NSStatusBar.system.removeStatusItem(host.status)
      prefs.removePersistentDomain(forName: profile.suite)
      FD.active = nil
      Ridge.active = nil
      DeskTheme.current = .original
      tests += 1
    }
  }
  assertDesk("all three budgets, both wallpapers", tests == 6)
  assertDesk(
    "no changes to real folder shelf",
    !fm.fileExists(atPath: dest.appendingPathComponent("Organizer-v1.json").path))
}

/// Single chapters must not silently turn on other parts of a desktop.
@MainActor func checkSolo(_ dest: URL, examples: URL) async throws {
  for chapter in Chapter.allCases {
    var plan = DeskPlan(version: 2, mode: .classic, wallpaper: .keep)
    plan.chapters = [chapter]
    switch chapter {
    case .folders:
      plan.folders = sampleFolders
      plan.organize = .review
    case .widgets:
      plan.tools = ["hour"]
      plan.fill = []  // An exact selection is an explicit request to keep the other slots open.
      plan.goals = studyGoals
    case .surprise:
      plan.motif = .kite
      plan.action = .reflection
      plan.goals = studyGoals
      plan.message = "明天也给散步留点时间。"
      plan.words = ["三月", "出门", "晨光", "散步"]
      plan.rehearse = false
    }
    let profile = try stage(dest, examples: examples, plan: plan)
    let prefs = try profile.initialize()
    let host = Mountain()
    host.desktop.sampleWallpaper = resource("album3", "jpg")
    try host.launch(profile, prefs)
    func status() throws -> [String: Any] {
      host.report()
      return try JSONSerialization.jsonObject(
        with: Data(contentsOf: profile.folder.appendingPathComponent("status.json"))) as! [String: Any]
    }
    let r = try status()
    let name = chapter.rawValue
    assertDesk(
      name + " alone has correct visibility",
      r["status"] as? String == (chapter == .folders ? "review" : "ready")
        && r["annualVisible"] as? Bool == (chapter != .folders)
        && r["elementVisible"] as? Bool == (chapter == .surprise)
        && r["folderState"] as? String == (chapter == .folders ? "review" : "off"))
    assertDesk(
      name + " alone has no extra panels",
      host.tiles.values.filter { $0.isVisible }.count == (chapter == .folders ? 0 : 2))
    if chapter == .folders {
      for (pending, expected) in [
        ("review", "review"), ("attention", "attention"), ("partial", "attention"), ("deferred", "attention"),
        ("positioned", "attention"),
      ] {
        host.folderState = pending
        let receipt = try status()
        assertDesk(
          "folder phase " + pending,
          receipt["status"] as? String == expected && receipt["visualReady"] as? Bool == true)
      }
      host.folderState = "attention"
      host.nativeState.wallpaper = "review"
      let denied = try status()
      assertDesk(
        "failed Finder access takes precedence over pending wallpaper",
        denied["status"] as? String == "attention" && denied["desktopReady"] as? Bool == false)
      host.folderState = "positioned"
      host.nativeState = NativeState(
        realFolders: 4, selected: 3, moved: 3, recorded: 3, icons: true, placed: true, remaining: 0,
        remainingFolders: 0, extraIcons: 0, expectedFolders: 4)
      let proof = try status()
      assertDesk("complete receipt requires all native results", proof["desktopReady"] as? Bool == true)
      host.nativeState.moved = 2
      let incomplete = try status()
      assertDesk("skip never counts as a completed desktop", incomplete["desktopReady"] as? Bool == false)
    }
    host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    host.focus.retire(animated: false)
    for tile in host.tiles.values { tile.orderOut(nil) }
    NSStatusBar.system.removeStatusItem(host.status)
    prefs.removePersistentDomain(forName: profile.suite)
    FD.active = nil
    Ridge.active = nil
    DeskTheme.current = .original
  }
}
