import AppKit

/// Geometry fixtures only. This suite has no screenshot or UI-automation permission.
@MainActor func checkCoexistence(_ dest: URL, examples: URL) async throws {
  let g = Guides.current
  let width = g.screen.width
  let height = g.screen.height
  let native = [
    Box(x: g.left - 7, y: g.top - 7, width: 360, height: 180),
    Box(x: g.left - 7, y: g.top + 177, width: 360, height: 180),
  ]
  let map = DesktopMap(native: native)
  let scenario = ReflowProposal(guide: g, map: map, reserved: [])
  assertDesk(
    "proposal keeps every native size and original",
    scenario.before == native && scenario.after.map(\.size) == native.map(\.size) && scenario.after.count == 2)
  if width >= 1200 && height >= 720 {
    assertDesk(
      "proposal balances two left widgets without moving the first",
      scenario.before[0] == scenario.after[0] && scenario.after[1].midX > width / 2)
  }
  let guide = PlacementGuide(keep: true, readable: true, rearrange: scenario)
  assertDesk("rearrange preview stays on source Space", !guide.collectionBehavior.contains(.canJoinAllSpaces))
  let diagram = ReflowView(scenario, frame: Box(x: 0, y: 0, width: 424, height: 140))
  try snapshot(dest.appendingPathComponent("preview.png"), size: CGSize(width: 928, height: 360)) {
    fill(Box(x: 0, y: 0, width: 928, height: 360), color(0xF6F5EF), 0)
    let c = NSGraphicsContext.current!.cgContext
    c.saveGState()
    c.translateBy(x: 40, y: 40)
    c.scaleBy(x: 2, y: 2)
    NSAppearance(named: .aqua)?.performAsCurrentDrawingAppearance { diagram.draw(diagram.bounds) }
    c.restoreGState()
  }
  let bounds = Box(origin: .zero, size: g.screen)
  assertDesk(
    "system metadata classifier ignores transparent shadows, windows, full layers and off-main items",
    DesktopMap.kind(
      bundle: "com.apple.notificationcenterui", offset: 2, frame: native[0], screen: bounds, alpha: 1)
      == "native"
      && DesktopMap.kind(
        bundle: "com.apple.notificationcenterui", offset: 1, frame: native[0], screen: bounds, alpha: 0) == nil
      && DesktopMap.kind(bundle: "other", offset: 1, frame: native[0], screen: bounds, alpha: 1) == "other"
      && DesktopMap.kind(bundle: "other", offset: 1, frame: bounds, screen: bounds, alpha: 1) == nil
      && DesktopMap.kind(bundle: "other", offset: 0, frame: native[0], screen: bounds, alpha: 1) == nil
      && DesktopMap.kind(
        bundle: "other", offset: 1, frame: native[0].offsetBy(dx: width, dy: 0), screen: bounds, alpha: 1)
        == nil
  )
  for (w, h) in [
    (1024, 640), (1280, 720), (1366, 768), (1440, 900), (1470, 956), (1512, 982), (1728, 1117), (1920, 1080),
    (2560, 1440), (3440, 1440),
  ] {
    for inset in [0, 68, -68] {
      let size = CGSize(width: w, height: h)
      let guide = Guides(
        screen: size, safe: Box(x: 6 + max(0, inset), y: 36, width: w - 12 - abs(inset), height: h - 100))
      let exclusions = [
        Box(x: 15, y: 40, width: 344, height: 164), Box(x: w - 360, y: 40, width: 164, height: 164),
      ]
      let line = guide.folderLine(avoiding: exclusions)
      let folders = line.indices.map { FolderSlot.box(line, $0) }
      assertDesk(
        "four centered Finder targets \(w) inset \(inset)",
        line.count == 4 && abs((line[0].x + line[3].x) / 2 - size.width / 2) <= 0.5
          && folders.allSatisfy { guide.safe.contains($0) && Place.fits($0, exclusions, 6) })
      var occupied = exclusions + folders
      for j in 0..<8 {
        let shape = j % 3 == 0 ? CardSize.medium.points : CardSize.small.points
        if let rect = guide.rail(shape, occupied: occupied, folders: [], preferred: Pt(x: w / 2, y: h / 2)) {
          assertDesk(
            "hints respect protected regions \(w) inset \(inset)",
            guide.safe.contains(rect) && Place.fits(rect, occupied, 7)
              && (rect.maxX <= guide.left + 345 || rect.minX >= guide.right - 1))
          occupied.append(rect)
        }
      }
    }
  }
  let spec = LayoutSpec(
    basis: [width * 2, height * 2], reserved: [[0, 0, 200, 100]],
    positions: ["hour": [(width - 360) * 2, g.top * 2]], omit: ["calendar"])
  let center = Box(x: width / 2 - 140, y: 0, width: 280, height: height * 0.23)
  let full = Box(x: 0, y: 0, width: width, height: height)
  for (index, wall) in [WallpaperChoice.keep, .mountain, .image].enumerated() {
    let key = wall.rawValue
    var plan = DeskPlan(
      version: 2, mode: .classic, wallpaper: wall, words: ["留白", "步行", "专注", "思考"],
      chapters: [.folders, .widgets, .surprise],
      folders: [
        FolderSpec(name: "影像作品"),
        FolderSpec(name: "造物工坊"), FolderSpec(name: "灵感收藏"),
        FolderSpec(name: "工作手记"),
      ],
      organize: .review, tools: ["hour", "calendar", "photo", "year"], action: .focus,
      workspace: [WorkspaceChoice.merge, .new, .rearrange][index], layout: spec)
    if wall == .image { plan.cards = [CardSpec(file: "Reading.html", size: .medium)] }
    let profile = try stage(dest, examples: examples, plan: plan)
    let defaults = try profile.initialize()
    let host = Mountain()
    host.injectedMap = map
    host.desktop.sampleWallpaper = resource("album0", "jpg")
    try host.launch(profile, defaults)
    for card in host.custom { try await waitForCard(card) }
    host.report()
    func clean(_ message: String) {
      let current = host.panelFrames
      assertDesk(
        key + " " + message,
        host.layoutClashes == 0 && current["calendar"] == nil
          && current.values.allSatisfy { Place.fits($0, host.others, 0) }
          && host.desktop.layer?.ignoresMouseEvents == true
          && host.desktop.layer!.level.rawValue < Int(CGWindowLevelForKey(.desktopIconWindow))
          && host.desktop.layer?.frame.size == CGSize(width: 1, height: 1))
    }
    clean("native and reserved regions survive initial composition")
    assertDesk(
      key + " four Finder targets and no app-owned folder buttons",
      host.desktop.shelfAnchors.count == 4 && !host.panelFrames.keys.contains(where: { $0.hasPrefix("folder") }))
    assertDesk(
      key + " converts screenshot coordinates to points",
      spec.clearances(g.screen) == [Box(x: 0, y: 0, width: 100, height: 50)])
    assertDesk(key + " axis remains centered", abs(host.tiles[.summit]!.frameOnDesk.midX - width / 2) <= 0.5)
    assertDesk(
      key + " wallpaper policy",
      host.desktop.layer?.isOpaque == false
        && (wall != .image || host.desktop.source?.lastPathComponent == "Wallpaper.image"))
    if width >= 1400 && height >= 860 {
      assertDesk(
        key + " respects an available hint",
        host.panelFrames["hour"]?.minX == g.right && host.panelFrames["hour"]?.minY == g.top)
    }
    if wall == .mountain {
      try await renderDesktop(
        dest.appendingPathComponent("Blend.jpg"), controller: host, showReservations: true)
      if width >= 1440, height >= 900 {
        let metric = FinderMetrics(icon: 112)
        let right = (0..<6).map { metric.box(Pt(x: width - 74, y: 99 + CGFloat($0) * 152)) }
        // A whole column of unselected files or existing folders must leave room for our right rail.
        host.adoptFinder(FinderFrames(other: right, measured: true, metrics: metric))
        let mixed = host.panelFrames
        let east = mixed.values.filter { $0.minX > width / 2 + 160 }
        assertDesk("retained right icon column preserves both rails", east.count >= 2
          && east.allSatisfy { $0.maxX <= width - 138 } && mixed["wishes"] != nil
          && mixed["sky"] != nil && host.layoutClashes == 0 && host.desktop.finder.other == right)
        let left = right.map { Box(x: 18, y: $0.minY, width: $0.width, height: $0.height) }
        let rails = g.clearingEdgeIcons(left + right, centerWidth: 344)
        assertDesk("symmetric edge columns preserve a central lane", rails.left >= 138
          && rails.right + 344 <= width - 138 && rails.right - (rails.left + 344) >= 344)
        host.adoptFinder(FinderFrames())
      }
    }
    let request = profile.folder.appendingPathComponent("LayoutRequest.json")
    func patch(_ raw: [String: Any]) throws {
      let id = UUID().uuidString
      var packet = raw
      packet["id"] = id
      packet["profile"] = profile.id
      try FD.write(packet, to: request)
      host.pollRequests()
      assertDesk(key + " request acknowledged", id == host.layoutID)
    }
    let initial = host.panelFrames
    var positions = ["hour": [g.left, g.top + 360]]
    if wall == .image { positions["Reading.html"] = [g.right, g.top] }
    try patch(["layout": ["basis": [width, height], "omit": ["calendar", "year"], "positions": positions]])
    clean("live move and suppression")
    assertDesk(
      key + " actual move in receipt", host.panelFrames["year"] == nil && host.layoutState == "applied")
    if wall == .image, width >= 1400 && height >= 860 {
      assertDesk("custom HTML receives real rail coordinate", host.panelFrames["Reading.html"]?.minX == g.right)
    }
    try patch(["undo": true])
    assertDesk(key + " undo restores exact visible frames", initial == host.panelFrames && host.policy == spec)
    for invalid: [String: Any] in [
      ["system": "delete"], ["omit": ["sky"]], ["reserved": [[1, 1, 1, 1]]],
      ["basis": [10, 10], "reserved": [[8, 2, 5, 3]]], ["positions": ["calendar": [0, 0]]],
      ["omit": ["hour", "hour"]],
    ] {
      try patch(["layout": invalid])
      assertDesk(
        "rejected layout leaves original intact",
        host.layoutState == "rejected" && host.policy == spec && initial == host.panelFrames)
    }
    try patch(["layout": ["omit": ["calendar"]]])
    let again = Mountain()
    again.plan = plan
    again.prefs = defaults
    try again.loadLayout()
    assertDesk(
      "live layout persisted for this profile", again.policy == host.policy && again.layoutID == host.layoutID)
    host.injectedMap = DesktopMap(native: [center])
    host.tick()
    clean("moved native window triggers immediate reflow")
    assertDesk(
      key + " vertical fallback preserves center",
      host.panelFrames["sky"].map { abs($0.midX - width / 2) <= 0.5 } == true)
    host.injectedMap = DesktopMap(native: [full])
    host.tick()
    clean("no free region avoids covering original")
    assertDesk(
      key + " impossible layout is explicitly incomplete",
      host.panelFrames.isEmpty && host.layoutIssues.contains("center-occupied")
        && host.layoutIssues.contains("bottom-occupied"))
    host.injectedMap = DesktopMap()
    host.tick()
    host.tick()
    clean("automatic recovery after removal")
    let frame = host.panelFrames
    assertDesk(
      key + " two columns return",
      frame.values.contains { $0.maxX < width * 0.35 } && frame.values.contains { $0.minX > width * 0.65 }
        && frame["sky"] != nil && host.desktop.shelfCount == 4)
    var crowded: [String: [CGFloat]] = ["wishes": [g.left, g.top], "hour": [g.left, g.top + 180]]
    if wall == .image { crowded["Reading.html"] = [g.left, g.top + 360] }
    try patch([
      "layout": ["basis": [width, height], "positions": crowded, "omit": ["calendar", "photo", "year"]]
    ])
    let active = host.panelFrames.filter { crowded.keys.contains($0.key) }.map(\.value)
    assertDesk(
      key + " one-sided agent placements rebalanced",
      active.contains { $0.midX < width / 2 } && active.contains { $0.midX > width / 2 }
        && host.layoutClashes == 0)
    host.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    host.tiles.values.forEach { $0.orderOut(nil) }
    NSStatusBar.system.removeStatusItem(host.status)
    defaults.removePersistentDomain(forName: profile.suite)
    FD.active = nil
    Ridge.active = nil
    DeskTheme.current = .original
  }
}
