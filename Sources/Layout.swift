import AppKit

enum DesktopLevel {
  // The wallpaper is below Finder. Cards also stay below the standard native widget layer (+2).
  private static func level(_ offset: Int) -> NSWindow.Level {
    NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + offset)
  }
  static let backdrop = level(-1)
  static let tile = level(1)
  static let focus = level(7)
  static let cue = level(8)
}

enum Item: Int, CaseIterable, Codable {
  case picture, months, wishes, summit, progress, hour, resume, rest, water, palette, habit, milestone
  var title: String {
    [L10n.text("作品相册"), L10n.text("山景月历"), L10n.text("新年心愿"), L10n.text("互动时钟"), L10n.text("人生进度"), L10n.text("接下来一小时"), L10n.text("上次做到哪"), L10n.text("休息一下"), L10n.text("今天喝水"), L10n.text("桌面配色"), L10n.text("一周一件事"), L10n.text("重要日子")][
      rawValue]
  }
  var symbol: String {
    [
      "photo", "calendar", "target", "sun.horizon", "circle.grid.3x3.fill", "pencil.line", "bookmark.fill",
      "wind", "drop.fill", "paintpalette.fill", "checkmark.circle", "flag.fill",
    ][rawValue]
  }
  var base: CGSize {
    CGSize(width: 344, height: self == .picture || self == .summit || self == .progress ? 344 : 164)
  }
  var sizes: [Family] {
    switch self {
    case .hour: return [.medium]
    case .progress, .summit: return [.large]
    case .picture: return [.small, .medium, .large]
    case .months, .wishes, .resume, .rest, .water, .palette, .habit, .milestone: return [.small, .medium]
    }
  }
}
enum Family: String, CaseIterable {
  case small = "小"
  case medium = "中"
  case large = "大"
  var width: Double { self == .small ? 164 : 344 }
  var height: Double { self == .large ? 344 : 164 }
  var title: String { rawValue + "  ·  " + String(Int(width)) + " × " + String(Int(height)) }
}
enum Ridge {
  static func frame(_ size: CGSize) -> Box {
    let k = max(size.width / 1920, size.height / 1080)
    return Box(x: size.width / 2 - 172 * k, y: size.height / 2 - 350 * k, width: 344 * k, height: 344 * k)
  }
  @MainActor static var active: Box?
  @MainActor static var target: Box {
    active ?? frame(NSScreen.screens.first?.frame.size ?? CGSize(width: 1920, height: 1080))
  }
}
struct Spot: Codable, Equatable {
  var x: Double, y: Double, width: Double
  var hidden = false
  var pinned = false
  var banner: Bool?
  func family(_ type: Item) -> Family {
    if width == 164 && type.sizes.contains(.small) { return .small }
    if type.sizes.contains(.large) && banner != true { return .large }
    return .medium
  }
  @MainActor func rectangle(_ type: Item) -> Box {
    if type == .summit { return Ridge.target }
    let size = family(type)
    return Box(x: x, y: y, width: size.width, height: size.height)
  }
}
struct Arrangement: Codable {
  var spots: [Int: Spot] = [:]
  var page = 4
  var align = true
  var visit: Int?
  var night: Bool?
}
enum Place {
  static var top: CGFloat { NSScreen.screens.first?.frame.maxY ?? 1080 }
  static func flip(_ r: Box) -> Box { Box(x: r.minX, y: top - r.maxY, width: r.width, height: r.height) }
  static var screens: [Box] { NSScreen.screens.map { flip($0.visibleFrame).insetBy(dx: 5, dy: 5) } }
  static func readOther() -> [Box] {
    let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, 0) as? [[String: Any]] ?? []
    let ours = ProcessInfo.processInfo.processIdentifier
    let widgetLayer = Int(CGWindowLevelForKey(.desktopIconWindow)) + 2
    var rects = [Box]()
    for w in list {
      guard let layer = w["kCGWindowLayer"] as? Int, layer == widgetLayer || layer == widgetLayer - 1,
        let pid = (w["kCGWindowOwnerPID"] as? NSNumber)?.int32Value, pid != ours,
        let info = w["kCGWindowBounds"] as? NSDictionary,
        let r = Box(dictionaryRepresentation: info), r.width >= 90, r.height >= 80, r.width < 1300,
        r.height < 1200
      else { continue }
      if layer == widgetLayer { rects.append(r.insetBy(dx: 8, dy: 8)) }

    }
    return rects.sorted { $0.minX == $1.minX ? $0.minY < $1.minY : $0.minX < $1.minX }
  }
  static func fits(_ r: Box, _ avoid: [Box], _ gap: Double = 7) -> Bool {
    !avoid.contains { r.insetBy(dx: -gap, dy: -gap).intersects($0) }
  }
  static func clamp(_ r: Box, _ bounds: Box) -> Box {
    Box(
      x: max(bounds.minX, min(r.minX, bounds.maxX - r.width)),
      y: max(bounds.minY, min(r.minY, bounds.maxY - r.height)), width: r.width, height: r.height)
  }
  static func screen(for box: Box, in options: [Box]) -> Box {
    options.max { a, b in
      let left = a.intersection(box)
      let right = b.intersection(box)
      return (left.isNull ? 0 : left.width * left.height) < (right.isNull ? 0 : right.width * right.height)
    } ?? Box(x: 0, y: 30, width: 1920, height: 980)
  }
  static func locate(_ r: Box, _ obstacles: [Box], snap: Bool = false, limits: [Box] = screens) -> Box {
    guard !limits.isEmpty else { return r }
    var field = screen(for: r, in: limits)
    if !limits.contains(where: { $0.intersects(r) }) { field = limits[0] }
    let rect = clamp(r, field)
    var xs = [field.minX + 11, field.maxX - rect.width - 11]
    var ys = [field.minY + 11, field.maxY - rect.height - 11]
    for n in obstacles where n.intersects(field) {
      xs += [n.minX, n.maxX - rect.width, n.minX - 16 - rect.width, n.maxX + 16]
      ys += [n.minY, n.maxY - rect.height, n.minY - 16 - rect.height, n.maxY + 16]
    }
    for x in stride(from: field.minX + 11, through: field.maxX - rect.width, by: 180) { xs.append(x) }
    for y in stride(from: field.minY + 11, through: field.maxY - rect.height, by: 180) { ys.append(y) }
    func aligned(_ a: [CGFloat], _ x: CGFloat) -> CGFloat {
      guard let v = a.min(by: { abs($0 - x) < abs($1 - x) }), abs(v - x) < 9 else { return x }
      return v
    }
    if snap {
      let moved = Box(
        x: aligned(xs, rect.minX), y: aligned(ys, rect.minY), width: rect.width, height: rect.height)
      if field.contains(moved) && fits(moved, obstacles) { return moved }
    }
    if fits(rect, obstacles, 0.5) { return rect }
    xs.append(rect.minX)
    ys.append(rect.minY)
    var best: Box?
    var score = Double.infinity
    for x in xs {
      for y in ys {
        let candidate = Box(x: x, y: y, width: rect.width, height: rect.height)
        guard field.contains(candidate) else { continue }
        let delta = hypot(x - rect.minX, y - rect.minY)
        if delta >= score { continue }
        if fits(candidate, obstacles, 6) {
          best = candidate
          score = delta
        }
      }
    }
    if let best { return best }
    var smallest = Double.infinity
    var result = rect
    for y in stride(from: field.minY, through: field.maxY - rect.height, by: 12) {
      for x in stride(from: field.minX, through: field.maxX - rect.width, by: 12) {
        let b = Box(x: x, y: y, width: rect.width, height: rect.height)
        let clash = obstacles.reduce(0.0) { v, o in
          let u = b.intersection(o)
          return v + (u.isNull ? 0 : u.width * u.height)
        }
        let cost = clash * 100 + hypot(x - rect.minX, y - rect.minY)
        if cost < smallest {
          smallest = cost
          result = b
        }
      }
    }
    return result
  }
}
final class Tile: NSPanel {
  let item: Item
  let inside: NSView
  let base = NSView()
  var locked = false
  var context: ((Item) -> NSMenu)?
  var move: ((Item, Box, Bool) -> Void)?
  var step: ((Int) -> Void)?
  var pending: NSEvent?
  var root = Pt.zero
  var old = Box.zero
  var dragging = false
  var total = 0.0, lastScroll = 0.0
  var frameOnDesk: Box { Place.flip(frame) }
  var activePointer: Bool { pending != nil }
  override var canBecomeMain: Bool { false }
  override var canBecomeKey: Bool { false }
  init(_ kind: Item, _ v: NSView) {
    inside = v
    item = kind
    let rect = Box(origin: .zero, size: kind.base)
    super.init(
      contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    isOpaque = false
    backgroundColor = .clear
    hasShadow = kind != .summit
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    level = DesktopLevel.tile
    collectionBehavior = [.stationary, .ignoresCycle]
    acceptsMouseMovedEvents = true
    base.frame = rect
    base.wantsLayer = true
    base.layer?.cornerRadius = 23
    base.layer?.cornerCurve = .continuous
    base.layer?.masksToBounds = true
    contentView = base
    base.addSubview(v)
    title = kind.title
    setAccessibilityLabel(kind.title)
  }
  func setBox(_ b: Box) {
    setFrame(Place.flip(b), display: false)
    base.frame = Box(origin: .zero, size: b.size)
    let photoSmall = item == .picture && b.width == 164
    var canvas = photoSmall || item == .summit ? item.base : b.size
    if item == .summit && b.height < b.width { canvas.height = 344 * b.height / b.width }
    base.bounds = Box(origin: .zero, size: canvas)
    inside.frame = base.bounds
    base.layer?.cornerRadius = item == .summit ? 0 : 22 * base.bounds.width / b.width
    if let v = inside as? Summit { v.syncHorizon(b) }
    base.needsDisplay = true
    inside.needsDisplay = true
    invalidateShadow()
  }
  func beginVisual() {
    dragging = true
    NSCursor.closedHand.push()
    alphaValue = 0.87
    base.layer?.borderColor = color(0xfff1c8, 0.98).cgColor
    base.layer?.borderWidth = 2
  }
  func endVisual() {
    if dragging { NSCursor.pop() }
    dragging = false
    alphaValue = 1
    base.layer?.borderWidth = 0
  }
  func cancelDrag() {
    if dragging { setFrameOrigin(old.origin) }
    endVisual()
    pending = nil
  }
  override func sendEvent(_ event: NSEvent) {
    let t = event.type
    if t == .rightMouseDown || (t == .leftMouseDown && event.modifierFlags.contains(.control)) {
      cancelDrag()
      if let m = context?(item) {
        NSMenu.popUpContextMenu(m, with: event, for: inside)
      }
      return
    }
    if t == .scrollWheel && step != nil {
      if !event.momentumPhase.isEmpty { return }
      let raw =
        abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
      if event.timestamp - lastScroll < 0.25 { return }
      total += raw
      if abs(total) >= (event.hasPreciseScrollingDeltas ? 20 : 0.5) {
        step?(total > 0 ? -1 : 1)
        lastScroll = event.timestamp
        total = 0
      }
      return
    }
    if t == .leftMouseDown {
      cancelDrag()
      pending = event
      old = frame
      root = convertPoint(toScreen: event.locationInWindow)
      return
    }
    if let first = pending, t == .leftMouseDragged || t == .leftMouseUp {
      let point = convertPoint(toScreen: event.locationInWindow)
      let dx = point.x - root.x
      let dy = point.y - root.y
      if hypot(dx, dy) > 5 && !dragging {
        if locked || item == .summit {
          pending = nil
          return
        }
        beginVisual()
      }
      if dragging { setFrameOrigin(Pt(x: old.minX + dx, y: old.minY + dy)) }
      if t == .leftMouseUp {
        pending = nil
        if dragging {
          endVisual()
          move?(
            item, frameOnDesk, !event.modifierFlags.contains(.option) && !first.modifierFlags.contains(.option))
        } else if !first.modifierFlags.contains(.option) {
          inside.mouseDown(with: first)
        }
      }
      return
    }
    super.sendEvent(event)
  }
}
