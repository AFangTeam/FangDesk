import AppKit

/// Workspace policy is independent of the creative route and the user's wallpaper.
enum WorkspaceChoice: String, Codable { case merge, rearrange, new }

extension CGRect {
  var deskNumbers: [CGFloat] { [minX, minY, width, height] }
}

/// Transient geometry only. Never read a window title, image, AX tree or the user's widget database.
/// This is a heuristic for visible windows on the main display, not an inventory of installed widgets.
struct DesktopMap: Equatable {
  var native: [Box] = []
  var other: [Box] = []
  var available = true
  var occupied: [Box] { native + other }
  static func kind(bundle: String, offset: Int, frame: Box, screen: Box, alpha: Double) -> String? {
    guard (1...3).contains(offset), alpha > 0.01, frame.width >= 72, frame.height >= 72,
      frame.width < screen.width * 0.85, frame.height < screen.height * 0.96,
      frame.intersects(screen)
    else { return nil }
    let id = bundle.lowercased()
    if id == "com.apple.notificationcenterui" || id.hasPrefix("com.apple.widgetkit") {
      return "native"
    }
    // Avoid other desktop hosts too. They are not evidence of a native widget.
    return "other"
  }

  @MainActor static func read() -> Self {
    guard let screen = NSScreen.screens.first,
      let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]],
      !list.isEmpty
    else { return Self(available: false) }
    let base = Int(CGWindowLevelForKey(.desktopIconWindow))
    let bounds = Box(origin: .zero, size: screen.frame.size)
    var map = Self()
    var bundles = [Int32: String]()
    for window in list {
      guard let level = window["kCGWindowLayer"] as? Int, (base + 1...base + 3).contains(level),
        let pid = (window["kCGWindowOwnerPID"] as? NSNumber)?.int32Value,
        pid != ProcessInfo.processInfo.processIdentifier,
        let dict = window["kCGWindowBounds"] as? NSDictionary,
        let frame = Box(dictionaryRepresentation: dict)
      else { continue }
      if bundles[pid] == nil {
        bundles[pid] = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier ?? ""
      }
      guard
        let role = kind(
          bundle: bundles[pid] ?? "", offset: level - base, frame: frame,
          screen: bounds, alpha: (window["kCGWindowAlpha"] as? NSNumber)?.doubleValue ?? 1)
      else { continue }
      let box = frame.intersection(bounds)
      if role == "native" { map.native.append(box) } else { map.other.append(box) }
    }
    func order(_ a: Box, _ b: Box) -> Bool {
      [a.minY, a.minX, a.height, a.width].lexicographicallyPrecedes([b.minY, b.minX, b.height, b.width])
    }
    map.native.sort(by: order)
    map.other.sort(by: order)
    return map
  }
}

/// No arbitrary window handles. Coordinates are the top-left corner of the desired card.
/// Use the dimensions of the source screenshot or the logical desktop as the basis, never both.
struct LayoutSpec: Codable, Equatable {
  var basis: [CGFloat]?
  var reserved: [[CGFloat]]?
  var positions: [String: [CGFloat]]?
  var omit: [String]?

  func validate(for plan: DeskPlan) throws {
    let names = Set(
      ["hour", "calendar", "year", "photo", "wishes"] + Item.extras.map(\.styleKey)
        + (plan.cards ?? []).map(\.file))
    let hidden = Set(omit ?? [])
    let moved = Set(positions?.keys.map { $0 } ?? [])
    guard hidden.isSubset(of: names), hidden.count == (omit ?? []).count, moved.isSubset(of: names),
      moved.isDisjoint(with: hidden), (reserved?.count ?? 0) <= 32,
      !(plan.action == .plan && hidden.contains("hour")),
      !(plan.action == .progress && hidden.contains("wishes")),
      !hidden.contains(plan.target ?? "")
    else {
      throw SetupIssue(L10n.text("只可调整自己的侧栏组件。不能隐藏已绑定的互动，也不能移动时钟。"))
    }
    guard let basis else {
      if !moved.isEmpty || !(reserved ?? []).isEmpty { throw SetupIssue(L10n.text("需要注明原画面宽高。")) }
      return
    }
    guard basis.count == 2, basis.allSatisfy({ $0.isFinite && (1...32768).contains($0) }) else {
      throw SetupIssue(L10n.text("请检查画面宽高。"))
    }
    func inside(_ point: [CGFloat]) -> Bool {
      point.count >= 2 && (0..<basis[0]).contains(point[0]) && (0..<basis[1]).contains(point[1])
    }
    guard
      (reserved ?? []).allSatisfy({ r in
        r.count == 4 && inside(r) && r[2] > 0 && r[3] > 0 && r[0] + r[2] <= basis[0] && r[1] + r[3] <= basis[1]
      }), (positions ?? [:]).values.allSatisfy({ $0.count == 2 && inside($0) })
    else {
      throw SetupIssue(L10n.text("留白和卡片坐标须在主屏范围内。"))
    }
  }
  static func parse(_ data: Data, for plan: DeskPlan) throws -> Self {
    guard let raw = try JSONSerialization.jsonObject(with: data) as? [String: Any],
      Set(raw.keys).isSubset(of: ["basis", "reserved", "positions", "omit"]),
      !raw.values.contains(where: { $0 is NSNull })
    else { throw SetupIssue(L10n.text("不支持的排版参数。")) }
    let spec = try JSONDecoder().decode(Self.self, from: data)
    try spec.validate(for: plan)
    return spec
  }
  func clearances(_ screen: CGSize) -> [Box] {
    guard let basis else { return [] }
    let x = screen.width / basis[0]
    let y = screen.height / basis[1]
    return (reserved ?? []).map {
      Box(x: $0[0] * x, y: $0[1] * y, width: $0[2] * x, height: $0[3] * y).integral
    }
  }
  func preferred(_ name: String, on size: CGSize) -> Pt? {
    guard let basis, let raw = positions?[name] else { return nil }
    return Pt(x: raw[0] * size.width / basis[0], y: raw[1] * size.height / basis[1])
  }
}

extension Mountain {
  func measureDesktop() {
    #if FD_TEST
      let detected = injectedMap
    #else
      let detected = DesktopMap.read()
    #endif
    if detected.available { deskMap = detected } else { deskMap.available = false }
  }
  var protectedFrames: [Box] {
    deskMap.occupied + policy.clearances(Guides.current.screen) + desktop.finder.other
  }

  func loadLayout() throws {
    policy = plan.layout ?? LayoutSpec()
    if let data = prefs.data(forKey: "activeLayout") { policy = try LayoutSpec.parse(data, for: plan) }
    layoutID = prefs.string(forKey: "layoutID") ?? "base"
    layoutState = prefs.string(forKey: "layoutState") ?? "applied"
  }
  /// Atomic, reversible and profile-local. Ignore new edits while the Space is in the background.
  func pollLayout() {
    guard ready, plan.version == 2, desktop.onTarget, previewPanel == nil else { return }
    let request = FD.directory.appendingPathComponent("LayoutRequest.json")
    guard Organizer.exists(request) else { return }
    do {
      let data = try FD.read(request, maxBytes: 65536)
      guard let body = try JSONSerialization.jsonObject(with: data) as? [String: Any],
        let id = body["id"] as? String, UUID(uuidString: id)?.uuidString == id.uppercased(),
        body["profile"] as? String == FD.active?.id, body.count == 3
      else { throw SetupIssue(L10n.text("排版请求不完整。")) }
      if id == layoutID { return }
      layoutID = id
      let next: LayoutSpec
      if body["undo"] as? Bool == true, let prior = prefs.data(forKey: "previousLayout") {
        next = try LayoutSpec.parse(prior, for: plan)
      } else if let raw = body["layout"] as? [String: Any] {
        next = try LayoutSpec.parse(JSONSerialization.data(withJSONObject: raw), for: plan)
      } else {
        throw SetupIssue(L10n.text("没有可还原的排版。"))
      }
      prefs.set(try JSONEncoder().encode(policy), forKey: "previousLayout")
      prefs.set(try JSONEncoder().encode(next), forKey: "activeLayout")
      policy = next
      layoutState = "applied"
      others = obstacles
      refreshComposition(reset: true)
    } catch {
      if layoutState == "rejected" && prefs.string(forKey: "layoutID") == layoutID { return }
      layoutState = "rejected"
    }
    prefs.set(layoutID, forKey: "layoutID")
    prefs.set(layoutState, forKey: "layoutState")
    report()
  }

  var panelFrames: [String: Box] {
    var result = [String: Box]()
    for (k, t) in tiles where t.isVisible { result[k.styleKey] = t.frameOnDesk }
    for card in custom where card.panel.isVisible { result[card.spec.file] = Place.flip(card.panel.frame) }
    if let area = skyLayer.frame { result["artwork"] = area }
    return result
  }
  var layoutClashes: Int {
    var obstacles = others + desktop.finder.own
    var count = 0
    for box in panelFrames.values {
      if !Place.fits(box, obstacles, 0) { count += 1 }
      obstacles.append(box)
    }
    return count
  }
  var layoutIssues: [String] {
    guard plan.version == 2 else { return [] }
    var reasons = [String]()
    if compacted.contains(.summit) { reasons.append("center-occupied") }
    if summit.detached, tiles[.summit]?.isVisible == true, skyLayer.frame == nil {
      reasons.append("artwork-needs-room")
    }
    if compacted.contains(.wishes) { reasons.append("annual-needs-room") }
    if let bins = plan.folders, desktop.shelfCount != bins.count { reasons.append("bottom-occupied") }
    for (i, box) in desktop.finder.own.enumerated() {
      if !Place.fits(box, others + Array(desktop.finder.own.prefix(i)), 0) {
        reasons.append("finder-position-conflict")
        break
      }
    }
    if plan.action == .plan && compacted.contains(.hour) || capacityIssues > 0 {
      reasons.append("linked-card-needs-room")
    }
    if !deskMap.available && (policy.reserved ?? []).isEmpty { reasons.append("geometry-unavailable") }
    if layoutClashes > 0 { reasons.append("overlap") }
    if layoutState == "rejected" { reasons.append("invalid-request") }
    return reasons
  }
  func layoutReport() -> [String: Any] {
    let g = Guides.current
    return [
      "issues": layoutIssues, "policy": plan.destination.rawValue, "revision": layoutID, "state": layoutState,
      "basis": [g.screen.width, g.screen.height], "safe": g.safe.deskNumbers,
      "measured": deskMap.available, "native": deskMap.native.map(\.deskNumbers),
      "other": deskMap.other.map(\.deskNumbers), "reserved": policy.clearances(g.screen).map(\.deskNumbers),
      "omit": policy.omit ?? [], "panels": panelFrames.mapValues(\.deskNumbers),
      "finderMeasured": desktop.finder.measured, "finderFolders": desktop.finder.own.map(\.deskNumbers),
      "otherIconCount": desktop.finder.other.count, "finderIconSize": desktop.finder.metrics.icon,
      "finderAutoSort": desktop.finder.metrics.automatic,
      "finderRightLabels": desktop.finder.metrics.rightLabel,
      "folderTargets": desktop.shelfAnchors.map { [$0.x, $0.y] },
      "fullScreenDesktopLayer": false,
      "overlapCount": layoutClashes, "wallpaperPassThrough": desktop.layer?.ignoresMouseEvents == true,
      "wallpaperBelowIcons": (desktop.layer?.level.rawValue ?? 0)
        < Int(CGWindowLevelForKey(.desktopIconWindow)),
      "spec": (try? JSONSerialization.jsonObject(with: JSONEncoder().encode(policy))) ?? [:],
    ]
  }
}
