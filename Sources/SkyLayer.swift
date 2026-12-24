import AppKit

/// The art window passes every mouse event through. Only a small independent
/// control over its focal point is interactive. Neither window spans a display.
@MainActor final class SkyLayer {
  private static func panel(_ content: NSView, passive: Bool) -> NSPanel {
    let p = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered, defer: false)
    p.isOpaque = false
    p.hasShadow = false
    p.backgroundColor = .clear
    p.hidesOnDeactivate = false
    p.isReleasedWhenClosed = false
    p.ignoresMouseEvents = passive
    p.level = DesktopLevel.tile
    p.collectionBehavior = [.stationary, .ignoresCycle]
    p.animationBehavior = .none
    p.contentView = content
    return p
  }

  let art = SkyArtView()
  let target = SkyButton()
  private var paint: NSPanel?
  private var control: NSPanel?
  var frame: Box? {
    guard let paint, paint.isVisible, control?.isVisible == true else { return nil }
    return Place.flip(paint.frame)
  }
  func place(_ field: SkyField, summit: Summit, menu: @escaping () -> NSMenu) {
    if paint == nil {
      paint = Self.panel(art, passive: true)
      control = Self.panel(target, passive: false)
    }
    guard let paint, let control else { return }
    target.art = art
    target.options = menu
    target.setAccessibilityLabel(summit.skyTitle + "，" + summit.primaryTitle)
    target.registerForDraggedTypes(summit.plan?.enablesReading == true ? [.string, .fileURL] : [])
    art.summit = summit
    summit.refreshArt = { [weak self] in self?.update() }
    art.field = field
    paint.setFrame(Place.flip(field.box), display: false)
    art.bounds = Box(origin: .zero, size: SkyField.canvas)
    control.setFrame(Place.flip(field.hit), display: false)
    art.needsDisplay = true
    if !paint.isVisible { paint.orderFrontRegardless() }
    if !control.isVisible { control.orderFrontRegardless() }
    update()
  }
  func hide() {
    art.cancel()
    art.summit?.refreshArt = nil
    control?.orderOut(nil)
    paint?.orderOut(nil)
  }
  func update() {
    guard paint?.isVisible == true, let summit = art.summit else { return }
    let hidden = summit.reading || summit.sceneVisible
    if art.isHidden != hidden {
      art.isHidden = hidden
      target.isHidden = hidden
      control?.ignoresMouseEvents = hidden
      if hidden { art.cancel() }
      art.needsDisplay = true
    }
    if !hidden && (summit.timing || summit.demo || summit.finished != nil || art.lastFraction != 0) {
      art.needsDisplay = true
    }
  }
  func receipt(_ scene: Composition, active: Bool) -> [String: Any] {
    let separate = scene.field != nil
    let shown = active && (!separate || (frame != nil && !art.isHidden)) && !scene.quietMark
    return [
      "mode": separate ? "independent" : scene.ridge || scene.contour != nil ? "ridge" : "inline",
      "customInk": scene.motif == .ink && scene.field?.lines != nil,
      "visible": shown, "backplate": false, "customTrace": scene.motif == .trace && scene.field?.lines != nil,
      "pointerPassThrough": paint?.ignoresMouseEvents == true && separate,
      "frame": separate && shown ? frame?.deskNumbers ?? [] : [],
      "hit": separate && shown ? scene.field?.hit.deskNumbers ?? [] : [],
    ]
  }
}

@MainActor final class SkyArtView: NSView {
  weak var summit: Summit?
  var field: SkyField?
  private var timer: Timer?
  private var start = 0.0
  private var strength = 0.0
  private(set) var lastFraction: Double = 0
  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  func cancel() {
    timer?.invalidate()
    timer = nil
    strength = 0
    summit?.artHover = false
  }
  func stir(_ strong: Bool) {
    timer?.invalidate()
    timer = nil
    strength = 0
    needsDisplay = true
    guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
    start = ProcessInfo.processInfo.systemUptime
    strength = strong ? 1 : 0.53
    let motion = Timer(timeInterval: 1.0 / 30, repeats: true) { [weak self] t in
      MainActor.assumeIsolated {
        guard let self else { t.invalidate(); return }
        if ProcessInfo.processInfo.systemUptime - self.start >= 1.4 {
          t.invalidate()
          self.timer = nil
          self.strength = 0
        }
        self.needsDisplay = true
      }
    }
    timer = motion
    RunLoop.main.add(motion, forMode: .common)
  }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    guard let summit, let field, !summit.reading else { return }
    let progress = summit.demo ? 1 - summit.remaining / 12
      : summit.finished != nil ? 1 : summit.timing ? 1 - summit.remaining / Double(summit.minutes * 60) : 0
    lastFraction = progress
    let age = min(1, max(0, (ProcessInfo.processInfo.systemUptime - start) / 1.4))
    let breeze = strength * sin(.pi * age)
    summit.paintField(field, progress: progress, response: breeze, focus: false)
  }
}

@MainActor final class SkyButton: NSView {
  weak var art: SkyArtView?
  var options: (() -> NSMenu)?
  private var tracker: NSTrackingArea?
  private var armed = false
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func isAccessibilityElement() -> Bool { !isHidden && window?.isVisible == true }
  override func accessibilityRole() -> NSAccessibility.Role? { .button }
  override func accessibilityPerformPress() -> Bool {
    guard !isHidden, window?.isVisible == true, let art, let summit = art.summit, !summit.reading && !summit.sceneVisible else { return false }
    art.stir(true)
    summit.tap()
    return true
  }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    // Make fine lines tappable without blanketing the whole scene with a mouse surface.
    NSColor(white: 0.5, alpha: 0.008).setFill()
    NSBezierPath(ovalIn: bounds).fill()
  }
  override func mouseDown(with e: NSEvent) {
    if e.modifierFlags.contains(.control) { rightMouseDown(with: e); return }
    armed = e.clickCount == 1
  }
  override func mouseUp(with e: NSEvent) {
    defer { armed = false }
    if armed && bounds.contains(convert(e.locationInWindow, from: nil)) { _ = accessibilityPerformPress() }
  }
  override func rightMouseDown(with e: NSEvent) {
    armed = false
    if let menu = options?() { NSMenu.popUpContextMenu(menu, with: e, for: self) }
  }
  override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
  override func updateTrackingAreas() {
    if let tracker { removeTrackingArea(tracker) }
    let next = NSTrackingArea(rect: .zero, options: [.activeAlways,.inVisibleRect,.mouseEnteredAndExited],
                              owner: self, userInfo: nil)
    tracker = next
    addTrackingArea(next)
    super.updateTrackingAreas()
  }
  override func mouseEntered(with event: NSEvent) {
    art?.summit?.artHover = true
    art?.stir(false)
  }
  override func mouseExited(with event: NSEvent) { art?.summit?.artHover = false }
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    art?.summit?.draggingEntered(sender) ?? []
  }
  override func draggingExited(_ sender: NSDraggingInfo?) { art?.summit?.draggingExited(sender) }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    art?.summit?.performDragOperation(sender) ?? false
  }
  override func draggingEnded(_ sender: NSDraggingInfo) { art?.summit?.draggingEnded(sender) }
}
