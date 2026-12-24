import AppKit

/// Coordinates are screen points measured from the top left of the main display.
struct Guides {
  let screen: CGSize
  let safe: Box
  var anchors: [Pt] {
    let center = min(max(screen.width / 2, safe.minX + 240), safe.maxX - 240)
    let step = min(180, max(116, (safe.width - 886) / 3))
    let y = min(safe.maxY - 94, max(safe.minY + 66, round(screen.height * 848 / 1080)))
    return (0..<4).map { Pt(x: round(center + (CGFloat($0) - 1.5) * step), y: y) }
  }
  var shelf: [Box] { anchors.map { Box(x: $0.x - 68, y: $0.y - 56, width: 136, height: 142) } }
  var top: CGFloat { max((safe.height < 760 ? 46 : 70), safe.minY + 11) }
  var left: CGFloat { max(16, safe.minX + 11) }
  var right: CGFloat { min(screen.width - 360, safe.maxX - 355) }
  @MainActor static var current: Guides {
    let size = NSScreen.screens.first?.frame.size ?? CGSize(width: 1920, height: 1080)
    return Guides(screen: size, safe: Place.screens.first ?? Box(origin: .zero, size: size))
  }
  /// Keep the group centered even with a side Dock. Honor the actual Finder icon and label sizes.
  func folderLine(avoiding blocked: [Box], finder: FinderMetrics? = nil, count: Int = 4) -> [Pt] {
    guard (3...5).contains(count) else { return [] }
    guard screen.width > 0, safe.height > 0 else { return [] }
    let base = anchors
    let center = screen.width / 2 - (finder?.labelShift ?? 0)
    let minimum = finder?.minimumStep ?? 94
    let spacing = max(base[1].x - base[0].x, minimum)
    let origin = min(safe.maxY - 75, base[0].y)
    let offsets: [CGFloat] = [
      0, -16, 16, -32, 32, -48, 48, -64, 64, -80, 80, -96, 96, -112, 112, -128, 128, -144, -160, -176, -192,
    ]
    let steps = [spacing, min(spacing, 148), min(spacing, 132), min(spacing, 112), minimum]
    func fits(_ line: [Pt]) -> Bool {
      let boxes = line.indices.map { finder?.box(line[$0]) ?? FolderSlot.box(line, $0) }
      return boxes.allSatisfy { safe.contains($0) && Place.fits($0, blocked, 8) }
    }
    for step in steps where step >= minimum {
      for change in offsets {
        let y = origin + change
        guard y >= screen.height * 0.62, y <= screen.height * 0.90 else { continue }
        let span = CGFloat(count - 1) / 2
        let line = (0..<count).map { Pt(x: center + (CGFloat($0) - span) * step, y: y) }
        if fits(line) { return line }
      }
    }
    // Wide labels can make a single row impossible. Center each row independently before giving up.
    if let finder {
      let dy = finder.box(.zero).height + 10
      for change in offsets {
        let y = origin + change - dy / 2
        guard y >= screen.height * 0.58, y + dy <= screen.height * 0.91 else { continue }
        func row(_ n: Int, at y: CGFloat) -> [Pt] {
          let span = CGFloat(n - 1) / 2
          return (0..<n).map { Pt(x: center + (CGFloat($0) - span) * spacing, y: y) }
        }
        let line = row((count + 1) / 2, at: y) + row(count / 2, at: y + dy)
        if fits(line) { return line }
      }
    }
    return []
  }

  /// Keep a row of existing Finder items at the outside edge. Move the *whole* card column
  /// together, and only if there is still room between that column and the central interaction.
  func clearingEdgeIcons(_ icons: [Box], centerWidth: CGFloat) -> Guides {
    guard !icons.isEmpty else { return self }
    let mid = screen.width / 2
    let gap = max(148, centerWidth / 2 + 26)
    let upper = min(safe.maxY, top + 530)
    let live = icons.filter { $0.minY < upper && $0.maxY > top && safe.intersects($0) }
    let west = live.filter { $0.minX < safe.minX + 185 && $0.maxX <= safe.minX + 268 }
    let east = live.filter { $0.maxX > safe.maxX - 185 && $0.minX >= safe.maxX - 268 }
    var a = safe.minX
    var b = safe.maxX
    if let x = west.map(\.maxX).max(), x + 16 + 344 <= mid - gap { a = ceil(x + 5) }
    if let x = east.map(\.minX).min(), x - 16 - 344 >= mid + gap { b = floor(x - 5) }
    return Guides(screen: screen, safe: Box(x: a, y: safe.minY, width: b - a, height: safe.height))
  }

  /// Top-left hints are snapped to a rail. The clock, native windows and Finder icons always win.
  func rail(
    _ size: CGSize, side: CardSide = .auto, occupied: [Box], folders: [Box]? = nil,
    preferred: Pt? = nil
  ) -> Box? {
    guard safe.height >= size.height else { return nil }
    var best: Box?
    var price = CGFloat.infinity
    let protected = occupied + (folders ?? shelf)
    let live = occupied.filter {
      ($0.maxX <= left + 380 || $0.minX >= right - 36) && ($0.width >= 164 || $0.height >= 164)
    }
    for edge in [CardSide.left, .right] {
      let west = edge == .left
      let origin = west ? left : min(right, safe.maxX - size.width - 5)
      let load = live.filter { ($0.midX < screen.width / 2) == west }.reduce(0.0) {
        $0 + min(4, max(1, ($1.width * $1.height) / (172 * 172)))
      }
      let columns = size.width < 300 ? (west ? [0, 1] : [1, 0]) : [0]
      let penalty: CGFloat = side == .auto || edge == side ? 0 : 1000
      var rows = (0...Int(safe.height / 180)).map { top + CGFloat($0) * 180 }
      // Native widgets can be between grid lines. Also fit immediately above and below their edges.
      let gridCount = rows.count
      for item in protected {
        // Native widget bounds include an 8 pt shadow. Keep the same 16 pt visible gutter.
        let shadow =
          (abs(item.width - 360) <= 3 || abs(item.width - 180) <= 3)
          && (abs(item.height - 360) <= 3 || abs(item.height - 180) <= 3)
        let gap: CGFloat = shadow ? 8 : 16
        rows.append(item.maxY + gap)
        rows.append(item.minY - size.height - gap)
      }
      if let p = preferred { rows.insert(p.y.rounded(), at: 0) }
      for (row, y) in rows.enumerated() {
        for (index, column) in columns.enumerated() {
          let b = Box(x: origin + CGFloat(column) * 180, y: y, width: size.width, height: size.height)
          guard safe.contains(b), Place.fits(b, protected, 7.8),
            west ? b.maxX <= screen.width / 2 - 12 : b.minX >= screen.width / 2 + 12
          else { continue }
          let cost: CGFloat
          if let preferred {
            cost = hypot(b.minX - preferred.x, b.minY - preferred.y)
          } else {
            cost = penalty + 6 * load + (y - top) / 18 + CGFloat(index) + (row >= gridCount ? 8 : 0)
          }
          if cost < price {
            best = b
            price = cost
          }
        }
      }
    }
    return best
  }
}

/// Four related shades per icon, two paper colors and accessible ink for local HTML.
struct DeskTheme: Equatable {
  static let original = DeskTheme(
    icons: [
      [0xFFE3A1, 0xFFB34C, 0xE98436, 0xB64B20], [0xFFC5AF, 0xFC8972, 0xDE6258, 0xAC3F42],
      [0xC6EAFF, 0x80BDE7, 0x5097C6, 0x396DAD], [0xD9EBB8, 0x93C7A3, 0x58A18E, 0x357F75],
      [0xE8DCF9, 0xC6A3DD, 0x9573BF, 0x674B96],
    ],
    paper: [0xfffcf2, 0xffedd6], foreground: 0x352425, accent: 0x963f23)
  let icons: [[Int]]
  let paper: [Int]
  let foreground: Int
  let accent: Int
  static func colorInt(_ hue: Double, _ sat: Double, _ val: Double) -> Int {
    let h = hue - floor(hue)
    let n = NSColor(calibratedHue: h, saturation: sat, brightness: val, alpha: 1).usingColorSpace(.sRGB)!
    let x = Int(round(n.redComponent * 255))
    let y = Int(round(n.greenComponent * 255))
    let z = Int(round(n.blueComponent * 255))
    return (x << 16) + (y << 8) + z
  }
  static func derive(_ sample: SkySample?, isMountain: Bool) -> DeskTheme {
    if isMountain { return .original }
    let regions = [
      Box(x: 0.12, y: 0.1, width: 0.7, height: 0.44), Box(x: 0.05, y: 0.5, width: 0.6, height: 0.32),
      Box(x: 0.42, y: 0.36, width: 0.55, height: 0.52),
    ]
    let hues = regions.compactMap { rect -> (Double, Double)? in
      guard let a = sample?.measure(rect) else { return nil }
      let color = NSColor(calibratedRed: a.r, green: a.g, blue: a.b, alpha: 1)
      return (color.hueComponent, color.saturationComponent)
    }
    let strongest = hues.max { $0.1 < $1.1 } ?? (0.59, 0.14)
    let primary = hues.first.map { $0.1 > 0.13 ? $0 : strongest } ?? strongest
    let hue = primary.1 < 0.05 ? 0.59 : primary.0
    let strength = min(0.68, max(0.42, 0.25 + primary.1 * 0.86))
    let secondary = hues.first(where: { abs($0.0 - hue) > 0.12 && $0.1 > 0.11 })?.0 ?? (hue + 0.19)
    let centers = [hue, hue - 0.075, secondary, secondary + 0.11, hue + 0.39]
    let sets = centers.map { u in
      [
        colorInt(u, strength * 0.36, 0.99), colorInt(u, strength * 0.78, 0.90),
        colorInt(u + 0.012, strength, 0.73), colorInt(u + 0.025, min(0.86, strength + 0.07), 0.49),
      ]
    }
    return DeskTheme(
      icons: sets, paper: [colorInt(hue, 0.024, 0.996), colorInt(hue, 0.13, 0.948)],
      foreground: colorInt(hue, 0.47, 0.21), accent: colorInt(hue, 0.65, 0.40))
  }
  var css: String {
    let keys = ["paper", "wash", "ink", "accent", "light", "shade"]
    let values = paper + [foreground, accent, icons[0][0], icons[0][3]]
    return ":root{"
      + zip(keys, values).map { "--fd-\($0.0):#" + String(format: "%06X", $0.1) }.joined(separator: ";") + "}"
  }
  @MainActor static var current = DeskTheme.original
  @MainActor static func tone(_ bounds: Box) {
    let theme = current
    guard theme != .original, let gc = NSGraphicsContext.current?.cgContext else { return }
    gc.saveGState()
    gc.setBlendMode(.color)
    color(theme.icons[0][2], 0.87).setFill()
    gc.fill(bounds)
    gc.restoreGState()
  }
}
