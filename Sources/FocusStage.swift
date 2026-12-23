import AppKit
import QuartzCore

/// Keep the frozen intention for the duration of an actual session, including
/// pause/resume, when the original sixty minutes end in the middle of the session.
struct FocusSession {
  var running = false
  var peeking = false
  var title: String?
  var presenting: Bool { running && !peeking }
  private var initialized = false
  private static let key = "sunIntentionV10"
  mutating func sync(timing: Bool, live: Bool, task: String?, defaults: UserDefaults) {
    if !timing {
      if initialized || defaults.object(forKey: Self.key) != nil {
        defaults.removeObject(forKey: Self.key)
      }
      self = Self()
      return
    }
    if !initialized {
      initialized = true
      update(task ?? defaults.string(forKey: Self.key), defaults: defaults)
    }
    if live != running { peeking = false }
    running = live
  }
  mutating func update(_ task: String?, defaults: UserDefaults) {
    guard initialized else { return }
    title = task
    defaults.set(task, forKey: Self.key)
  }
}

/// Only this backing view draws the photographic sky. The small separate sun
/// layer updates independently, without rerendering an entire Retina wallpaper.
@MainActor final class FocusSky: NSView {
  var source: URL?
  var picture: NSImage?
  override var isFlipped: Bool { true }
  override func draw(_ rect: Box) {
    if let picture {
      FocusArt.backdrop(bounds, image: picture, dusk: true, amount: 0)
    } else {
      // Keep live or protected wallpaper visible through a dim, translucent layer.
      color(0x100c25, 0.63).setFill()
      bounds.fill(using: .copy)
      FocusArt.starMap(bounds, amount: 0)
    }
  }
  func load(_ url: URL?) {
    guard source != url || picture == nil else { return }
    source = url
    picture = url.flatMap { $0.isFileURL ? NSImage(contentsOf: $0) : nil }
    needsDisplay = true
  }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

@MainActor final class FocusWords: NSView {
  var task: String? { didSet { if oldValue != task { needsDisplay = true } } }
  var hover = false { didSet { if oldValue != hover { needsDisplay = true } } }
  var hit = Box.zero
  var canvas = Box.zero
  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func draw(_ rect: Box) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    hit = FocusArt.heading(canvas, text: task, dusk: true, serif: true, hover: hover)
  }
}

@MainActor final class FocusSun: NSView {
  weak var summit: Summit?
  var amount = 0.0
  var aligned = false
  var hover = false { didSet { if oldValue != hover { needsDisplay = true } } }
  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func draw(_ rect: Box) {
    guard let summit else { return }
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    summit.scenery(amount, aligned: aligned)
    if hover {
      let time = summit.time(summit.remaining)
      let x = 172.0
      let y = 220.0
      fill(Box(x: x - 46, y: y - 15, width: 92, height: 30), color(0x351c28, 0.67), 15)
      glyph("pause.fill", x - 27, y, 11, color(0xfff8e1))
      Lettering.write(
        time, x + 9, y, .monospacedDigitSystemFont(ofSize: 14, weight: .medium), color(0xfff8e1),
        anchor: 0.5)
    }
  }
}

@MainActor final class FocusView: NSView {
  let sky = FocusSky(), sun = FocusSun(), words = FocusWords()
  private let dusk = NSView()
  private let darkening = CAGradientLayer()
  private var tracker: NSTrackingArea?
  private var idleHide: Timer?
  var edit: (() -> Void)?
  var pause: (() -> Void)?
  var reveal: (() -> Void)?
  var options: (() -> NSMenu)?
  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { false }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { bounds.contains(point) ? self : nil }
  override init(frame: Box) {
    super.init(frame: frame)
    wantsLayer = true
    for v in [sky, dusk, sun, words] as [NSView] {
      v.wantsLayer = true
      v.layerContentsRedrawPolicy = .onSetNeedsDisplay
      addSubview(v)
    }
    darkening.colors = [
      color(0x251330, 0.52).cgColor, color(0x442343, 0.28).cgColor, color(0x120e28, 0.64).cgColor,
    ]
    darkening.opacity = 0
    dusk.layer?.addSublayer(darkening)
    setAccessibilityElement(true)
    setAccessibilityRole(.button)
    setAccessibilityHelp("点图案暂停，点任务修改，点空白处查看桌面。")
  }
  required init?(coder: NSCoder) { fatalError() }
  override func accessibilityPerformPress() -> Bool {
    pause?()
    return true
  }
  func arrange(_ screen: NSScreen, _ summit: Summit) {
    sky.load(summit.backdrop ?? NSWorkspace.shared.desktopImageURL(for: screen))
    sky.frame = bounds
    dusk.frame = bounds
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    darkening.frame = dusk.bounds
    CATransaction.commit()
    let (scale, offset) = FocusArt.fit(bounds)
    let panorama = summit.scene?.ridge ?? (sky.source?.lastPathComponent == FocusArt.landscape)
    let k = panorama ? scale : min(bounds.width / 1450, bounds.height / 1080)
    let centerY = panorama ? offset.y + 426 * k : bounds.height * 0.414
    if let target = summit.scene?.frame, screen == NSScreen.screens.first {
      sun.frame = target
    } else {
      sun.frame = Box(x: bounds.midX - 172 * k, y: centerY - 236 * k, width: 344 * k, height: 344 * k)
    }
    sun.bounds = Box(x: 0, y: 0, width: 344, height: 344)
    sun.summit = summit
    sun.aligned = panorama
    words.frame = Box(x: 0, y: 0, width: bounds.width, height: bounds.height * 0.333)
    words.canvas = bounds
    sky.needsDisplay = true
    sun.needsDisplay = true
    words.needsDisplay = true
  }
  func present(_ title: String?, _ amount: Double) {
    if words.task != title || accessibilityLabel() == nil {
      words.task = title
      setAccessibilityLabel("专注，" + (title ?? "点击填写安排"))
    }
    if sun.amount != amount || sun.needsDisplay {
      sun.amount = amount
      sun.needsDisplay = true
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      darkening.opacity = Float(amount)
      CATransaction.commit()
    }
  }
  func animateIn() {
    quiet()
    words.layer?.removeAllAnimations()
    words.alphaValue = 1
    guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
    let lift = CABasicAnimation(keyPath: "transform.translation.y")
    lift.fromValue = -16
    lift.toValue = 0
    lift.duration = 0.86
    lift.timingFunction = CAMediaTimingFunction(controlPoints: 0.19, 1, 0.25, 1)
    words.layer?.add(lift, forKey: "rise")
    let appear = CAKeyframeAnimation(keyPath: "opacity")
    appear.values = [0, 0, 1]
    appear.keyTimes = [0, 0.18, 1]
    appear.duration = 0.78
    words.layer?.add(appear, forKey: "appear")
  }
  func quiet() {
    idleHide?.invalidate()
    idleHide = nil
    sun.hover = false
    words.hover = false
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let tracker { removeTrackingArea(tracker) }
    let t = NSTrackingArea(
      rect: .zero, options: [.inVisibleRect, .mouseMoved, .mouseEnteredAndExited, .activeAlways],
      owner: self, userInfo: nil)
    addTrackingArea(t)
    tracker = t
  }
  func onSun(_ point: Pt) -> Bool {
    let p = sun.convert(point, from: self)
    return abs(p.x - 172) <= 106 && (137...338).contains(p.y)
  }
  override func mouseMoved(with e: NSEvent) {
    let p = convert(e.locationInWindow, from: nil)
    sun.hover = onSun(p)
    words.hover = words.hit.contains(p)
    idleHide?.invalidate()
    if sun.hover || words.hover {
      idleHide = Timer.scheduledTimer(withTimeInterval: 1.75, repeats: false) { [weak self] _ in
        MainActor.assumeIsolated { self?.quiet() }
      }
    }
  }
  override func mouseExited(with e: NSEvent) { quiet() }
  override func mouseDown(with e: NSEvent) {
    guard e.clickCount == 1 else { return }
    if e.modifierFlags.contains(.control) {
      rightMouseDown(with: e)
      return
    }
    let p = convert(e.locationInWindow, from: nil)
    if words.hit.contains(p) { edit?() } else if onSun(p) { pause?() } else { reveal?() }
  }
  override func rightMouseDown(with e: NSEvent) {
    if let menu = options?() { NSMenu.popUpContextMenu(menu, with: e, for: self) }
  }
}

@MainActor final class FocusStage: NSPanel {
  let scene = FocusView(frame: .zero)
  var showing = false
  private var transition = 0
  override var canBecomeMain: Bool { false }
  override var canBecomeKey: Bool { false }
  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    title = "山间专注"
    level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 3)
    collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    hasShadow = false
    isOpaque = false
    backgroundColor = .clear
    acceptsMouseMovedEvents = true
    contentView = scene
    animationBehavior = .none
  }
  func display(on screen: NSScreen, session: FocusSession, summit: Summit) {
    if frame != screen.frame || !showing {
      setFrame(screen.frame, display: false)
      scene.frame = Box(origin: .zero, size: screen.frame.size)
      scene.arrange(screen, summit)
    }
    let fraction = 1 - summit.remaining / Double(max(1, summit.minutes * 60))
    scene.present(session.title, min(1, max(0, fraction)))
    guard !showing else { return }
    transition += 1
    showing = true
    if !isVisible { alphaValue = 0 }
    ignoresMouseEvents = false
    scene.displayIfNeeded()
    orderFrontRegardless()
    scene.animateIn()
    NSAnimationContext.runAnimationGroup { ctx in
      ctx.duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : 0.64
      ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      animator().alphaValue = 1
    }
  }
  func retire(animated: Bool = true) {
    guard showing else { return }
    showing = false
    transition += 1
    let token = transition
    scene.quiet()
    let motion = animated && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    scene.words.layer?.removeAnimation(forKey: "appear")
    NSAnimationContext.runAnimationGroup { ctx in
      ctx.duration = motion ? 0.17 : 0
      ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
      scene.words.animator().alphaValue = 0
    } completionHandler: { [weak self] in
      Task { @MainActor in self?.fadeBackground(token, motion: motion) }
    }
  }
  private func fadeBackground(_ token: Int, motion: Bool) {
    guard transition == token, !showing else { return }
    NSAnimationContext.runAnimationGroup { ctx in
      ctx.duration = motion ? 0.36 : 0
      ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      animator().alphaValue = 0
    } completionHandler: { [weak self] in
      Task { @MainActor in
        guard let self, self.transition == token, !self.showing else { return }
        self.orderOut(nil)
        self.scene.sky.picture = nil
      }
    }
  }
}
