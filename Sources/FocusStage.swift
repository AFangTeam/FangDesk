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
  var finale: String? { didSet { if oldValue != finale { needsDisplay = true } } }
  var task: String? { didSet { if oldValue != task { needsDisplay = true } } }
  var hover = false { didSet { if oldValue != hover { needsDisplay = true } } }
  var ornament = true { didSet { if oldValue != ornament { needsDisplay = true } } }
  var hit = Box.zero
  var canvas = Box.zero
  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func draw(_ rect: Box) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    paint()
  }
  func paint() {
    if let finale {
      hit = .zero
      let k = min(canvas.height / 1080, canvas.width / 1450)
      let c = canvas.midX
      let y = canvas.height * 0.211
      let ink = color(0xfff4d9)
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      let shade = NSShadow()
      shade.shadowBlurRadius = 28 * k
      shade.shadowColor = color(0x241126, 0.59)
      shade.set()
      FocusArt.emblem(Pt(x: c, y: y - 91 * k), scale: k, paint: color(0xffdc99))
      Lettering.write("2027", c + 5 * k, y, Lettering.serif(128 * k), ink, spacing: 10 * k, anchor: 0.5)
      Lettering.write(
        finale, c + 1.5 * k, y + 91 * k, Lettering.intention(35 * k), ink, spacing: 3 * k,
        anchor: 0.5, limit: canvas.width * 0.84)
      return
    }
    hit = FocusArt.heading(canvas, text: task, dusk: true, serif: true, hover: hover, ornament: ornament)
  }
}

@MainActor final class FocusSun: NSView {
  weak var summit: Summit?
  var amount = 0.0
  var aligned = false
  var field: SkyField?
  var hover = false { didSet { if oldValue != hover { needsDisplay = true } } }
  override var isFlipped: Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? { nil }
  override func draw(_ rect: Box) {
    NSColor.clear.setFill()
    bounds.fill(using: .copy)
    paint()
  }
  func paint() {
    guard let summit else { return }
    if let field {
      let ctx = NSGraphicsContext.current!.cgContext
      ctx.saveGState()
      ctx.translateBy(x: field.box.minX - frame.minX, y: field.box.minY - frame.minY)
      ctx.scaleBy(x: field.box.width / SkyField.canvas.width, y: field.box.height / SkyField.canvas.height)
      summit.paintField(field, progress: amount, response: 0, focus: true)
      ctx.restoreGState()
    } else {
      summit.scenery(amount, aligned: aligned)
    }
    if hover {
      let time = summit.time(summit.remaining)
      let x = field.map { $0.anchor.x - frame.minX } ?? 172
      let y = field.map { max(16, $0.anchor.y - frame.minY - 32) } ?? summit.scene?.markY ?? 220
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      if aligned { fill(Box(x: x - 46, y: y - 15, width: 92, height: 30), color(0x351c28, 0.67), 15) }
      else {
        let shadow = NSShadow()
        shadow.shadowColor = color(0x0b0811, 0.98)
        shadow.shadowBlurRadius = 3
        shadow.set()
      }
      let tone = field?.lightInk == false && amount < 0.25 ? color(0x251823) : color(0xfff8e1)
      Lettering.clock(
        time, at: Pt(x: x, y: y), font: .monospacedDigitSystemFont(ofSize: 15, weight: .semibold), color: tone)
    }
  }
}

@MainActor final class FocusView: NSView {
  let sky = FocusSky(), sun = FocusSun(), words = FocusWords()
  private let dusk = NSView()
  private let darkening = CAGradientLayer()
  private var tracker: NSTrackingArea?
  private var idleHide: Timer?
  let controls = NSStackView()
  var end: (() -> Void)?
  var edit: (() -> Void)?
  var pause: (() -> Void)?
  var reveal: (() -> Void)?
  var options: (() -> NSMenu)?
  override var isFlipped: Bool { true }
  override var acceptsFirstResponder: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func hitTest(_ point: NSPoint) -> NSView? {
    let p = convert(point, from: superview)
    if !controls.isHidden, controls.frame.contains(p), let hit = controls.hitTest(p) { return hit }
    return bounds.contains(p) ? self : nil
  }
  private(set) var confirmingEnd = false
  private var resetEnd: Timer?
  func confirmEnd(_ armed: Bool) {
    resetEnd?.invalidate()
    confirmingEnd = armed
    guard let stop = controls.arrangedSubviews.last as? NSButton,
      let pause = controls.arrangedSubviews.first as? NSButton
    else { return }
    let title = armed ? L10n.text("确认结束") : L10n.text("结束专注")
    stop.attributedTitle = Lettering.note(" " + title, stop.font!, armed ? color(0xffbd98) : color(0xfff3d9))
    stop.setAccessibilityLabel(title)
    let first = armed ? L10n.text("继续") : L10n.text("暂停")
    pause.attributedTitle = Lettering.note(" " + first, pause.font!, color(0xfff3d9))
    pause.setAccessibilityLabel(first)
    pause.image = NSImage(systemSymbolName: armed ? "play.fill" : "pause.fill", accessibilityDescription: nil)
    if armed {
      resetEnd = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
        MainActor.assumeIsolated { self?.confirmEnd(false) }
      }
    }
  }
  @objc func pausePressed() {
    if confirmingEnd { confirmEnd(false) } else { pause?() }
  }
  @objc func peekPressed() {
    confirmEnd(false)
    reveal?()
  }
  @objc func endPressed() {
    if confirmingEnd {
      confirmEnd(false)
      end?()
    } else {
      confirmEnd(true)
    }
  }
  override func cancelOperation(_ sender: Any?) {
    if words.finale != nil { end?() } else if confirmingEnd { confirmEnd(false) } else { reveal?() }
  }
  override func keyDown(with event: NSEvent) {
    if event.keyCode == 53 { cancelOperation(self) } else { super.keyDown(with: event) }
  }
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
    controls.orientation = .horizontal
    controls.spacing = 8
    controls.edgeInsets = NSEdgeInsets(top: 5, left: 10, bottom: 5, right: 10)
    controls.wantsLayer = true
    controls.layer?.cornerRadius = 18
    controls.layer?.backgroundColor = color(0x1b1429, 0.58).cgColor
    for (title, icon, action) in [
      (L10n.text("暂停"), "pause.fill", #selector(pausePressed)),
      (L10n.text("暂看桌面"), "rectangle.on.rectangle", #selector(peekPressed)),
      (L10n.text("结束专注"), "xmark", #selector(endPressed)),
    ] {
      let button = NSButton(title: title, target: self, action: action)
      button.isBordered = false
      button.font = .systemFont(ofSize: 13, weight: .medium)
      button.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil)
      button.imagePosition = .imageLeading
      button.contentTintColor = color(0xfff3d9)
      button.attributedTitle = Lettering.note(" " + title, button.font!, color(0xfff3d9))
      button.setAccessibilityLabel(title)
      button.heightAnchor.constraint(equalToConstant: 26).isActive = true
      button.widthAnchor.constraint(equalToConstant: title.count > 2 ? 87 : 57).isActive = true
      controls.addArrangedSubview(button)
    }
    addSubview(controls)
    setAccessibilityElement(true)
    setAccessibilityRole(.group)
    setAccessibilityHelp(L10n.text("点图案暂停，点任务修改，点空白处或按 Esc 暂看桌面，计时继续。"))
  }
  required init?(coder: NSCoder) { fatalError() }
  override func accessibilityPerformPress() -> Bool {
    pause?()
    return true
  }
  static func placement(in bounds: Box, panorama: Bool, scene: Composition? = nil) -> Box {
    if let field = scene?.field, bounds.contains(field.box) {
      // Reuse the desktop's real crop. A reflection must stay on the water throughout focus.
      let half = max(bounds.midX - field.box.minX, field.box.maxX - bounds.midX)
      return Box(x: bounds.midX - half, y: field.box.minY, width: half * 2, height: field.box.height)
    }
    if let scene, scene.contour != nil, abs(scene.frame.midX - bounds.midX) < 0.5 {
      return scene.frame
    }
    let (scale, offset) = FocusArt.fit(bounds)
    let k = panorama ? scale : min(bounds.width / 1450, bounds.height / 1080)
    let centerY = panorama ? offset.y + 426 * k : bounds.height * 0.414
    let anchor: CGFloat = panorama ? 236 : scene?.markY ?? 236
    return Box(x: bounds.midX - 172 * k, y: centerY - anchor * k, width: 344 * k, height: 344 * k)
  }
  func arrange(_ screen: NSScreen, _ summit: Summit) {
    sky.load(summit.backdrop ?? NSWorkspace.shared.desktopImageURL(for: screen))
    sky.frame = bounds
    dusk.frame = bounds
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    darkening.frame = dusk.bounds
    CATransaction.commit()
    let panorama = summit.scene?.ridge ?? (sky.source?.lastPathComponent == FocusArt.landscape)
    sun.frame = Self.placement(in: bounds, panorama: panorama, scene: summit.scene)
    let size = controls.fittingSize
    controls.frame = Box(
      x: screen.visibleFrame.maxX - screen.frame.minX - size.width - 22,
      y: screen.frame.maxY - screen.visibleFrame.maxY + 14, width: size.width, height: size.height)
    sun.field = summit.scene?.field.flatMap { bounds.contains($0.box) ? $0 : nil }
    sun.bounds = Box(origin: .zero, size: sun.field == nil ? CGSize(width: 344, height: 344) : sun.frame.size)
    sun.summit = summit
    sun.aligned = panorama
    words.frame = Box(x: 0, y: 0, width: bounds.width, height: bounds.height * 0.37)
    words.canvas = bounds
    words.ornament = summit.scene?.motif != .glint
    sky.needsDisplay = true
    sun.needsDisplay = true
    words.needsDisplay = true
  }
  func present(_ title: String?, _ amount: Double, finale: String? = nil) {
    let changed = finale != words.finale
    words.finale = finale
    controls.isHidden = finale != nil
    sun.isHidden = finale != nil
    if let finale {
      if confirmingEnd { confirmEnd(false) }
      setAccessibilityLabel("2027，" + finale)
      if changed { animateIn() }
    } else if changed || words.task != title || accessibilityLabel() == nil {
      words.task = title
      setAccessibilityLabel(L10n.text("专注，") + (title ?? L10n.text("点击填写安排")))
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
    if let field = sun.field { return field.hit.insetBy(dx: -10, dy: -10).contains(point) }
    let p = sun.convert(point, from: self)
    return abs(p.x - 172) <= 106 && abs(p.y - (sun.summit?.scene?.markY ?? 222)) <= 89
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
    if words.finale != nil {
      end?()
      return
    }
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
  override var canBecomeKey: Bool { true }
  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    title = L10n.text("山间专注")
    level = DesktopLevel.focus
    collectionBehavior = [.stationary, .ignoresCycle]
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
    scene.present(session.title, min(1, max(0, fraction)), finale: summit.finale ? summit.yearWords : nil)
    guard !showing else { return }
    transition += 1
    showing = true
    if !isVisible { alphaValue = 0 }
    ignoresMouseEvents = false
    scene.displayIfNeeded()
    orderFrontRegardless()
    if !summit.finale {
      makeKey()
      makeFirstResponder(scene)
    }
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
    if isKeyWindow { resignKey() }
    transition += 1
    let token = transition
    scene.quiet()
    scene.confirmEnd(false)
    ignoresMouseEvents = true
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
