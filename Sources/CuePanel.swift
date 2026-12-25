import AppKit

// A real panel allows the script to grow without resizing the tile, displacing
// desktop widgets, or handing slider gestures to the tile's drag handler.
@MainActor final class CuePanel: NSPanel {
  let surface: CueSurface
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }

  init(_ sun: Summit) {
    surface = CueSurface(sun)
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    title = L10n.text("山间提词器")
    level = .normal
    backgroundColor = .clear
    isOpaque = false
    hasShadow = true
    isReleasedWhenClosed = false
    hidesOnDeactivate = false
    acceptsMouseMovedEvents = true
    collectionBehavior = [.stationary, .ignoresCycle]
    appearance = NSAppearance(named: .darkAqua)
    contentView = surface
    animationBehavior = .none
    #if PREVIEW
      // The test window should never steal the keyboard from a recording.
      level = DesktopLevel.cue
    #endif
  }
  static func region(_ visible: Box, size: Int, keeping old: Box?) -> Box {
    let area = visible.insetBy(dx: 12, dy: 12)
    let w = min(area.width, max(960, CGFloat(size) * 14.5 + 108))
    let h = min(area.height, max(410, 238 + CGFloat(size) * 3.9))
    let x = (old?.midX ?? area.midX) - w / 2
    let top = old?.maxY ?? (area.maxY - min(72, area.height * 0.06))
    return Box(
      x: min(area.maxX - w, max(area.minX, x)).rounded(),
      y: min(area.maxY - h, max(area.minY, top - h)).rounded(),
      width: floor(w), height: floor(h))
  }
  func fit() {
    guard let screen = (isVisible ? screen : nil) ?? surface.sun.window?.screen ?? NSScreen.main else { return }
    let box = Self.region(screen.visibleFrame, size: surface.sun.cueSize, keeping: isVisible ? frame : nil)
    if frame != box { setFrame(box, display: false) }
    surface.arrange()
    refresh()
  }
  func present() {
    surface.script.reset()
    fit()
    surface.displayIfNeeded()
    orderFrontRegardless()
  }
  func dismiss() {
    surface.script.reset()
    orderOut(nil)
  }
  func refresh() { surface.refresh() }
  override func cancelOperation(_ sender: Any?) { surface.sun.eraseText() }
  override func performClose(_ sender: Any?) { surface.sun.eraseText() }
  override func sendEvent(_ event: NSEvent) {
    let sun = surface.sun
    if event.type == .rightMouseDown || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
    {
      if let menu = (sun.window as? Tile)?.context?(.summit) {
        NSMenu.popUpContextMenu(menu, with: event, for: surface)
      }
      return
    }
    if event.type == .leftMouseDown {
      sun.keepDraft()
      #if !PREVIEW
        makeKey()
      #endif
    }
    if event.type == .keyDown && event.modifierFlags.intersection([.command, .control, .option]).isEmpty {
      switch event.keyCode {
      case 49: if !event.isARepeat { sun.tap() }
      case 53: sun.eraseText()
      case 126: sun.step(-1)
      case 125: sun.step(1)
      case 123: sun.changeSpeed(sun.pace - 10)
      case 124: sun.changeSpeed(sun.pace + 10)
      default: super.sendEvent(event)
      }
      return
    }
    super.sendEvent(event)
  }
}

@MainActor final class CueButton: NSButton {
  var handler: (() -> Void)?
  var symbol = "" { didSet { if oldValue != symbol { needsDisplay = true } } }
  var caption = ""
  var size: CGFloat = 16
  var primary = false
  var selected = false { didSet { if oldValue != selected { needsDisplay = true } } }
  private var hovered = false
  private var hover: NSTrackingArea?
  func setup(_ symbol: String, _ hint: String, _ size: CGFloat, _ action: @escaping () -> Void) {
    self.symbol = symbol
    self.size = size
    title = ""
    isBordered = false
    focusRingType = .none
    setButtonType(.momentaryChange)
    handler = action
    toolTip = hint
    setAccessibilityLabel(hint)
    target = self
    self.action = #selector(handleCueClick)
  }
  @objc private func handleCueClick() { handler?() }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let hover { removeTrackingArea(hover) }
    let t = NSTrackingArea(
      rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
      owner: self, userInfo: nil)
    hover = t
    addTrackingArea(t)
  }
  override func mouseEntered(with event: NSEvent) {
    hovered = true
    needsDisplay = true
  }
  override func mouseExited(with event: NSEvent) {
    hovered = false
    needsDisplay = true
  }
  override func draw(_ dirtyRect: Box) {
    let x = bounds.midX
    let y = bounds.midY
    if primary {
      fill(bounds, color(isHighlighted ? 0xe6ac73 : hovered ? 0xffdfab : 0xffcc8d), y)
    } else if (hovered || isHighlighted) && isEnabled {
      fill(bounds.insetBy(dx: 1, dy: 1), color(0xffffff, isHighlighted ? 0.2 : 0.09), y)
    }
    let fg = primary ? color(0x352029) : selected ? color(0xffcd94) : color(0xfff6ec, isEnabled ? 0.96 : 0.28)
    if !caption.isEmpty {
      label(caption, x, y, size, fg, .semibold, 0.5)
    } else {
      glyph(symbol, x + (symbol == "play.fill" ? 1 : 0), y, size, fg)
    }
  }
}

// Animate just the three lines, never the whole window. Size, rate and progress
// updates keep the same active line and do not restart the animation.
@MainActor final class CueScript: NSView {
  unowned let sun: Summit
  private var target = -1
  private var position = 0.0
  private var animation: Timer?
  override var isFlipped: Bool { true }
  override func hitTest(_ point: Pt) -> NSView? { nil }
  init(_ sun: Summit) {
    self.sun = sun
    super.init(frame: .zero)
    setAccessibilityElement(true)
    setAccessibilityRole(.staticText)
  }
  required init?(coder: NSCoder) { fatalError() }
  func reset() {
    animation?.invalidate()
    animation = nil
    target = -1
    setAccessibilityValue("")
  }
  func update() {
    let index = sun.phrase
    guard index != target, sun.reading else { return }
    let last = target
    target = index
    setAccessibilityValue(sun.cues[index].phrase)
    animation?.invalidate()
    let first = position
    let to = Double(index)
    if last < 0 || abs(index - last) != 1 || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
      position = to
      needsDisplay = true
      return
    }
    let start = ProcessInfo.processInfo.systemUptime
    let timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] timer in
      MainActor.assumeIsolated {
        guard let self else {
          timer.invalidate()
          return
        }
        let t = min(1, (ProcessInfo.processInfo.systemUptime - start) / 0.20)
        self.position = first + (to - first) * t * t * (3 - 2 * t)
        self.needsDisplay = true
        if t >= 1 {
          timer.invalidate()
          self.animation = nil
        }
      }
    }
    animation = timer
    RunLoop.main.add(timer, forMode: .common)
  }
  override func draw(_ dirtyRect: Box) {
    guard sun.reading else { return }
    let x = bounds.midX
    let y = bounds.midY
    let size = min(CGFloat(sun.cueSize), bounds.height / 3.36)
    let gap = min(bounds.height / 3.05, size * 1.49)
    let amber = color(0xffcb91)
    // Two small index marks hold the reading line steady as the text moves.
    for side in [-1.0, 1.0] {
      let px = x + side * (x - 31)
      let path = NSBezierPath()
      path.move(to: Pt(x: px + side * 4, y: y - 6))
      path.line(to: Pt(x: px - side * 4, y: y))
      path.line(to: Pt(x: px + side * 4, y: y + 6))
      path.lineWidth = 3
      path.lineCapStyle = .round
      path.lineJoinStyle = .round
      amber.setStroke()
      path.stroke()
    }
    let low = max(0, Int(floor(position)) - 1)
    let high = min(sun.cues.count - 1, Int(ceil(position)) + 1)
    guard low <= high else { return }
    for n in low...high {
      let dy = Double(n) - position
      let distance = abs(dy)
      let emphasis = max(0, 1 - distance)
      let opacity = (dy < 0 ? 0.42 : 0.64) * max(0, min(1, 2 - distance))
      let fg = color(0xfff4e1, opacity + (1 - opacity) * emphasis)
      let pts = size * (0.67 + 0.33 * emphasis)
      let weight = NSFont.Weight(rawValue: NSFont.Weight.medium.rawValue * emphasis)
      Lettering.write(
        sun.cues[n].phrase, x, y + gap * dy, .systemFont(ofSize: pts, weight: weight), fg,
        spacing: pts * 0.021, anchor: 0.5, limit: bounds.width - 108)
    }
  }
}

@MainActor final class CueSlider: NSSlider {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func scrollWheel(with event: NSEvent) {}  // don't trigger a line change here
}

@MainActor final class CueMeter: NSView {
  unowned let sun: Summit
  override var isFlipped: Bool { true }
  override func hitTest(_ point: Pt) -> NSView? { nil }
  init(_ sun: Summit) {
    self.sun = sun
    super.init(frame: .zero)
  }
  required init?(coder: NSCoder) { fatalError() }
  override func draw(_ dirtyRect: Box) {
    guard let end = sun.edges.last else { return }
    let w = bounds.width
    let y = bounds.midY
    let length = max(0, w - 153)
    fill(Box(x: 70, y: y - 1.5, width: length, height: 3), color(0xffffff, 0.14), 1.5)
    let done = length * sun.cursor / end
    if done > 0 { fill(Box(x: 70, y: y - 1.5, width: done, height: 3), color(0xffcb91), 1.5) }
    let font = NSFont.monospacedDigitSystemFont(ofSize: 15, weight: .medium)
    Lettering.write(sun.time(floor(sun.readSeconds)), 0, y, font, color(0xffdbac))
    Lettering.write("−" + sun.time(sun.timeLeft), w, y, font, color(0xe0d5d9), anchor: 1)
  }
}

@MainActor final class CueSurface: NSView {
  unowned let sun: Summit
  let script: CueScript
  let meter: CueMeter
  let speed = CueSlider()
  let slower = CueButton(), faster = CueButton(), smaller = CueButton(), larger = CueButton()
  let previous = CueButton(), play = CueButton(), next = CueButton()
  let pin = CueButton(), close = CueButton()
  var lastPaint = ""
  private var scroll = 0.0, lastScroll = 0.0
  private var compact: Bool { bounds.width < 796 }
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

  init(_ sun: Summit) {
    self.sun = sun
    script = CueScript(sun)
    meter = CueMeter(sun)
    super.init(frame: .zero)
    wantsLayer = true
    layer?.cornerCurve = .continuous
    layer?.cornerRadius = 29
    layer?.masksToBounds = true
    layer?.borderWidth = 1
    layer?.borderColor = color(0xffedd2, 0.19).cgColor
    registerForDraggedTypes([.string, .fileURL])
    speed.minValue = Double(Summit.rates.lowerBound)
    speed.maxValue = Double(Summit.rates.upperBound)
    speed.isContinuous = true
    speed.controlSize = .large
    speed.trackFillColor = color(0xffcb91)
    speed.target = self
    speed.action = #selector(setRate)
    speed.toolTip = L10n.text("语速 · 每分钟 80 到 480 字")
    speed.setAccessibilityLabel(L10n.text("语速，字每分钟"))
    slower.setup("minus", L10n.text("放慢 10 字/分  ←"), 15) { [weak sun] in if let sun { sun.changeSpeed(sun.pace - 10) } }
    faster.setup("plus", L10n.text("加快 10 字/分  →"), 15) { [weak sun] in if let sun { sun.changeSpeed(sun.pace + 10) } }
    smaller.setup("", L10n.text("缩小文字"), 16) { [weak sun] in if let sun { sun.changeSize(sun.cueSize - 4) } }
    larger.setup("", L10n.text("放大文字"), 20) { [weak sun] in if let sun { sun.changeSize(sun.cueSize + 4) } }
    smaller.caption = "A−"
    larger.caption = "A+"
    previous.setup("backward.end.fill", L10n.text("上一句  ↑"), 20) { [weak sun] in sun?.step(-1) }
    next.setup("forward.end.fill", L10n.text("下一句  ↓"), 20) { [weak sun] in sun?.step(1) }
    play.primary = true
    play.setup("play.fill", L10n.text("播放  空格"), 23) { [weak sun] in sun?.tap() }
    pin.setup("pin", L10n.text("置顶"), 16) { [weak self] in self?.togglePin() }
    close.setup("xmark", L10n.text("关闭并清空文案  Esc"), 16) { [weak sun] in sun?.eraseText() }
    for v: NSView in [script, meter, slower, speed, faster, smaller, larger, previous, play, next, pin, close] {
      addSubview(v)
    }
  }
  required init?(coder: NSCoder) { fatalError() }
  @objc func setRate() {
    sun.changeSpeed(Int((speed.doubleValue / 10).rounded()) * 10)
  }
  private func togglePin() {
    pin.selected.toggle()
    pin.symbol = pin.selected ? "pin.fill" : "pin"
    pin.toolTip = pin.selected ? L10n.text("取消置顶") : L10n.text("置顶")
    pin.setAccessibilityLabel(pin.toolTip)
    window?.level = pin.selected ? .floating : .normal
    window?.orderFrontRegardless()
  }
  func arrange() {
    let w = bounds.width
    let h = bounds.height
    let x = w / 2
    let y = h - 53
    let controlY = compact ? h - 113 : y
    func place(_ v: NSView, _ cx: CGFloat, _ cy: CGFloat, _ width: CGFloat, _ height: CGFloat) {
      v.frame = Box(x: cx - width / 2, y: cy - height / 2, width: width, height: height).integral
    }
    place(close, w - 37, 37, 38, 38)
    place(pin, w - 81, 37, 38, 38)
    place(play, x, y, 60, 60)
    place(previous, x - 84, y, 50, 48)
    place(next, x + 84, y, 50, 48)
    let length = min(152, max(68, (compact ? w - 424 : x - 305)))
    place(slower, 46, controlY, 36, 38)
    place(speed, 70 + length / 2, controlY, length, 32)
    place(faster, 94 + length, controlY, 36, 38)
    place(smaller, w - 163, controlY, 48, 42)
    place(larger, w - 53, controlY, 52, 42)
    meter.frame = Box(x: 35, y: controlY - 71, width: w - 70, height: 26)
    script.frame = Box(x: 0, y: 63, width: w, height: meter.frame.minY - 73)
    script.needsDisplay = true
    needsDisplay = true
  }
  func refresh() {
    guard sun.reading else { return }
    script.update()
    meter.needsDisplay = true
    let state =
      "\(sun.pace) / \(sun.cueSize) / \(sun.phrase) / \(sun.playing) / \(sun.atEnd) / \(sun.note) / \(sun.cues.count)"
    guard state != lastPaint else { return }
    lastPaint = state
    if speed.integerValue != sun.pace { speed.integerValue = sun.pace }
    slower.isEnabled = sun.pace > Summit.rates.lowerBound
    faster.isEnabled = sun.pace < Summit.rates.upperBound
    smaller.isEnabled = sun.cueSize > Summit.sizes.lowerBound
    larger.isEnabled = sun.cueSize < Summit.sizes.upperBound
    previous.isEnabled = sun.phrase > 0 || sun.atEnd
    next.isEnabled = sun.phrase < sun.cues.count - 1
    play.symbol = sun.playing ? "pause.fill" : sun.atEnd ? "arrow.counterclockwise" : "play.fill"
    play.toolTip = (sun.playing ? L10n.text("暂停") : sun.atEnd ? L10n.text("从头播放") : L10n.text("播放")) + L10n.text("  空格")
    play.setAccessibilityLabel(play.toolTip)
    needsDisplay = true
  }
  override func draw(_ dirtyRect: Box) {
    guard sun.reading else { return }
    let w = bounds.width
    let h = bounds.height
    let y = slower.frame.midY
    let amber = color(0xffce94)
    let muted = color(0xe4d8df, 0.78)
    wash(bounds, color(0x191722), color(0x302630))
    let glow = NSGradient(starting: color(0xff9949, 0.125), ending: color(0xff9949, 0))!
    glow.draw(fromCenter: Pt(x: 0, y: 0), radius: 0, toCenter: Pt(x: 0, y: 0), radius: w * 0.53, options: [])
    fill(Box(x: 0, y: y - 42, width: w, height: h - y + 42), color(0x120c17, 0.2), 0)
    glyph("waveform", 44, 37, 19, amber)
    let heading = sun.atEnd ? L10n.text("试读结束") : L10n.text("口播试读")
    label(heading, 67, 37, 17, cream, .semibold)
    let count = String(sun.phrase + 1) + " / " + String(sun.cues.count)
    label(
      sun.note.isEmpty ? count : sun.note, 156, 37, 15, sun.note.isEmpty ? muted : amber, .medium, 0, false,
      w - 287)
    let value = NSFont.monospacedDigitSystemFont(ofSize: 19, weight: .semibold)
    let base = faster.frame.maxX + 10
    Lettering.write(String(sun.pace), base, y, value, amber)
    label(L10n.text("字/分"), base + 43, y + 1, 14, muted)
    Lettering.write(String(sun.cueSize), w - 109, y, value, cream, anchor: 0.5)
  }
  override func mouseDown(with event: NSEvent) {
    let p = convert(event.locationInWindow, from: nil)
    if p.y < 63 {
      window?.performDrag(with: event)
    } else if event.clickCount == 1 && script.frame.contains(p) {
      sun.tap()
    }
  }
  override func scrollWheel(with event: NSEvent) {
    guard event.momentumPhase.isEmpty else { return }
    let raw =
      abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) ? event.scrollingDeltaX : event.scrollingDeltaY
    if event.timestamp - lastScroll < 0.23 { return }
    scroll += raw
    if abs(scroll) >= (event.hasPreciseScrollingDeltas ? 18 : 0.5) {
      sun.step(scroll > 0 ? -1 : 1)
      lastScroll = event.timestamp
      scroll = 0
    }
  }
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    let board = sender.draggingPasteboard
    return
      (board.types?.contains(.fileURL) == true
      ? sun.file(board) != nil : board.types?.contains(.string) == true) ? .copy : []
  }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool { sun.accept(sender.draggingPasteboard) }
}
