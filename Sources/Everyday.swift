import AppKit

/// One short title and a civil date. No URL, executable, calendar or service lookup.
struct Milestone: Codable, Equatable {
  var title: String
  var date: String
  static var calendar: Calendar { Calendar(identifier: .gregorian) }
  static func day(_ time: Date) -> String {
    let c = calendar.dateComponents([.year, .month, .day], from: time)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }
  var value: Date? {
    let pieces = date.split(separator: "-").compactMap { Int($0) }
    guard pieces.count == 3, (1900...2199).contains(pieces[0]), (1...12).contains(pieces[1]),
      (1...31).contains(pieces[2]),
      let dateValue = Self.calendar.date(
        from: DateComponents(year: pieces[0], month: pieces[1], day: pieces[2])),
      Self.day(dateValue) == date
    else { return nil }
    return dateValue
  }
  func days(from now: Date) -> Int? {
    guard let value else { return nil }
    return Self.calendar.dateComponents([.day], from: Self.calendar.startOfDay(for: now), to: value).day
  }
}

extension Item {
  static let extras: [Item] = [.resume, .rest, .water, .palette, .habit, .milestone]
  var utility: Bool { Self.extras.contains(self) }
  static func named(_ name: String) -> Item? { allCases.first { $0.styleKey == name } }
}

@MainActor final class EverydayCard: NSView {
  let kind: Item
  weak var host: Mountain?
  var prefs: UserDefaults { host?.prefs ?? .standard }
  var plan: DeskPlan? { host?.plan }
  private var notice = ""
  private var until = Date.distantPast
  private var tickKey = ""
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  init(_ item: Item, host: Mountain) {
    kind = item
    self.host = host
    super.init(frame: Box(origin: .zero, size: item.base))
    setAccessibilityElement(true)
    setAccessibilityRole(.button)
    setAccessibilityLabel(item.title)
    toolTip = hints
  }
  required init?(coder: NSCoder) { fatalError() }
  var hints: String {
    switch kind {
    case .resume: return L10n.text("写下明天从哪里继续，点开可回看记录")
    case .rest: return L10n.text("点一下休息 60 秒，再点一次提前结束")
    case .water: return L10n.text("点一下记一杯，右键可减一杯")
    case .palette: return L10n.text("点色块复制桌面配色的十六进制色值")
    case .habit: return L10n.text("点一下打卡，再点撤销。右键可以换习惯")
    default: return L10n.text("点一下设置想记住的日子")
    }
  }
  func update(_ now: Date) {
    let clock = Int(now.timeIntervalSince1970)
    let key = kind == .rest && restEnd.timeIntervalSince(now) >= -8 ? String(clock) : String(clock / 60)
    if tickKey != key || (!notice.isEmpty && now >= until) {
      tickKey = key
      if now >= until { notice = "" }
      needsDisplay = true
    }
  }
  func tell(_ text: String) {
    notice = text
    until = Date().addingTimeInterval(2)
    needsDisplay = true
  }
  var lastLine: String? {
    (prefs.stringArray(forKey: "reflections")?.last?.components(separatedBy: " · ").dropFirst().joined(
      separator: " · ")).flatMap { $0.isEmpty ? nil : $0 }
  }
  var habit: String { prefs.string(forKey: "daily.name") ?? plan?.habit ?? L10n.text("出门走走") }
  var checkins: [String] { prefs.stringArray(forKey: "daily.log") ?? [] }
  func toggleHabit(_ now: Date) -> Bool {
    let day = Milestone.day(now)
    var checked = checkins
    let add = !checked.contains(day)
    if add { checked.append(day) } else { checked.removeAll { $0 == day } }
    prefs.set(Array(checked.suffix(370)), forKey: "daily.log")
    needsDisplay = true
    return add
  }
  func cups(_ now: Date) -> Int {
    prefs.string(forKey: "cups.day") == Milestone.day(now) ? prefs.integer(forKey: "cups.value") : 0
  }
  @discardableResult func addCup(_ delta: Int, at now: Date) -> Int {
    let number = min(99, max(0, cups(now) + delta))
    prefs.set(Milestone.day(now), forKey: "cups.day")
    prefs.set(number, forKey: "cups.value")
    needsDisplay = true
    return number
  }
  var restEnd: Date { prefs.object(forKey: "rest.end") as? Date ?? .distantPast }
  func toggleRest(_ now: Date) -> Bool {
    let start = restEnd <= now
    prefs.set(start ? now.addingTimeInterval(60) : nil, forKey: "rest.end")
    needsDisplay = true
    return start
  }
  func event(_ now: Date) -> Milestone {
    if let bytes = prefs.data(forKey: "day.event"),
      let item = try? JSONDecoder().decode(Milestone.self, from: bytes), item.value != nil
    {
      return item
    }
    if let item = plan?.milestone { return item }
    let c = Milestone.calendar
    let add = (7 - c.component(.weekday, from: now)) % 7
    return Milestone(title: L10n.text("周六"), date: Milestone.day(c.date(byAdding: .day, value: add, to: now) ?? now))
  }
  func edit() {
    let daily = kind == .habit
    let current = event(Date())
    let dialog = NSAlert()
    dialog.messageText = daily ? L10n.text("这周，想坚持哪件小事？") : L10n.text("选一个想记住的日子")
    dialog.informativeText = daily ? L10n.text("最多 12 个字。更名会保留以往的打卡。") : L10n.text("例如第一次展览或和家人的旅行，最多 12 个字。")
    let content = NSView(frame: Box(x: 0, y: 0, width: 316, height: daily ? 30 : 68))
    let text = NSTextField(frame: Box(x: 0, y: daily ? 2 : 40, width: 316, height: 24))
    text.stringValue = daily ? habit : current.title
    content.addSubview(text)
    let date = NSDatePicker(frame: Box(x: 0, y: 0, width: 220, height: 28))
    if !daily {
      date.datePickerElements = [.yearMonthDay]
      date.datePickerStyle = .textFieldAndStepper
      date.dateValue = current.value ?? Date()
      content.addSubview(date)
    }
    dialog.accessoryView = content
    dialog.addButton(withTitle: L10n.text("保存"))
    dialog.addButton(withTitle: L10n.text("取消"))
    dialog.window.initialFirstResponder = text
    NSApp.activate(ignoringOtherApps: true)
    guard dialog.runModal() == .alertFirstButtonReturn else { return }
    let value = text.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard (1...12).contains(value.count), value.rangeOfCharacter(from: .controlCharacters) == nil else {
      tell(L10n.text("请填 1–12 个字"))
      return
    }
    if daily {
      prefs.set(value, forKey: "daily.name")
    } else {
      let event = Milestone(title: value, date: Milestone.day(date.dateValue))
      guard event.value != nil else {
        tell(L10n.text("请检查日期"))
        return
      }
      prefs.set(try? JSONEncoder().encode(event), forKey: "day.event")
    }
    needsDisplay = true
  }
  var swatches: [Int] { DeskTheme.current.icons.map { $0[2] } }
  func swatch(_ x: CGFloat) -> String {
    let index = max(0, min(swatches.count - 1, Int((x - 18) / ((bounds.width - 36) / CGFloat(swatches.count)))))
    return String(format: "#%06X", swatches[index])
  }
  func trigger(_ pt: Pt) {
    let now = Date()
    switch kind {
    case .resume: DispatchQueue.main.async { [weak self] in self?.host?.noteForTomorrow() }
    case .rest: _ = toggleRest(now)
    case .habit: _ = toggleHabit(now)
    case .water: addCup(1, at: now)
    case .palette:
      guard (47...116).contains(pt.y), pt.x >= 18, pt.x <= bounds.width - 18 else { return }
      let hex = swatch(pt.x)
      let board = NSPasteboard.general
      board.clearContents()
      tell(board.setString(hex, forType: .string) ? L10n.text("已复制 ") + hex : L10n.text("复制失败"))
    case .milestone: DispatchQueue.main.async { [weak self] in self?.edit() }
    default: return
    }
  }
  override func mouseDown(with e: NSEvent) { trigger(convert(e.locationInWindow, from: nil)) }
  override func accessibilityPerformPress() -> Bool {
    trigger(Pt(x: bounds.midX, y: 80))
    return true
  }

  override func draw(_ rect: Box) { paint(Date()) }
  func paint(_ now: Date) {
    let w = bounds.width
    let wide = w > 200
    let accentPair: ([String], String, String)
    switch kind {
    case .water: accentPair = (["#EFF8F9", "#C1DFEE"], "#112E45", "#29638A")
    case .habit: accentPair = (["#F7F6E9", "#D7E6C6"], "#183934", "#3A6B54")
    case .milestone: accentPair = (["#FFF5DF", "#FFD9BC"], "#532632", "#A74422")
    case .rest: accentPair = (["#203C4B", "#192839"], "#FDF8EC", "#A8E3D4")
    case .resume: accentPair = (["#FEFAEB", "#F9E6CE"], "#432830", "#A14F26")
    default: accentPair = (["#FFF9F0", "#EFE9DF"], "#3C3031", "#654D49")
    }
    let fallback = StyleSpec(paper: accentPair.0, ink: accentPair.1, accent: accentPair.2)
    let style = Looks.style(kind) ?? WidgetLook(fallback, images: [], palette: DeskTheme.current)
    style.draw(bounds, item: kind)
    let a = style.accent
    let fg = style.ink
    let sub = style.quiet
    let x: CGFloat = 18
    glyph(kind.symbol, x + 7, 24, 14, a)
    label(kind.title, x + 22, 24, 13, a, .semibold, 0, false, w - 59)
    func tip(_ text: String) {
      label(notice.isEmpty ? text : notice, x, 138, 12, notice.isEmpty ? sub : a, .medium, 0, false, w - 35)
    }
    func button(_ icon: String) {
      let px = w - 35
      fill(Box(x: px - 16, y: 122, width: 32, height: 32), a, 16)
      glyph(icon, px, 138, 14, style.inverse)
    }
    switch kind {
    case .resume:
      let line = lastLine ?? L10n.text("明天，从哪里继续？")
      let maxChars = wide ? 29 : 14
      let short = line.count > maxChars ? String(line.prefix(maxChars - 1)) + "…" : line
      let style = NSMutableParagraphStyle()
      style.lineSpacing = 4
      style.lineBreakMode = .byWordWrapping
      style.lineBreakStrategy = .pushOut
      let f = NSFont.systemFont(ofSize: wide ? 20 : 16, weight: .medium)
      (short as NSString).draw(
        with: Box(x: x, y: wide ? 50 : 47, width: w - 36, height: 63),
        options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
        attributes: [.font: f, .foregroundColor: fg, .paragraphStyle: style])
      a.withAlphaComponent(0.3).setFill()
      NSRect(x: x, y: 116, width: w - 36, height: 0.7).fill()
      tip(lastLine == nil ? L10n.text("留一句话") : L10n.text("接着写"))
      button("pencil")
    case .water:
      let n = cups(now)
      label(String(n), x, 76, 45, fg, .medium, 0, true, 62)
      label(L10n.text("杯"), x + (n < 10 ? 35 : 62), 84, 14, a, .medium)
      let start = wide ? w - 148 : w - 55
      for i in 0..<(wide ? 5 : 1) {
        let height = CGFloat(31 + (i % 3) * 9)
        let marker = Box(x: start + CGFloat(i) * 26, y: 99 - height, width: 18, height: height)
        fill(marker, a.withAlphaComponent(0.18), 9)
        if i < (wide ? min(n, 5) : min(n, 1)) { fill(marker, a.withAlphaComponent(0.85), 9) }
      }
      tip(L10n.text("喝了一杯"))
      button("plus")
    case .habit:
      label(habit, x, 58, wide ? 22 : 17, fg, .semibold, 0, false, w - 36)
      let cal = Milestone.calendar
      let log = checkins
      let hit = log.contains(Milestone.day(now))
      for j in 0..<7 {
        let date = cal.date(byAdding: .day, value: j - 6, to: now) ?? now
        let d: CGFloat = wide ? 22 : 14
        let origin = x + CGFloat(j) * ((w - 36 - d) / 6)
        let active = log.contains(Milestone.day(date))
        fill(Box(x: origin, y: 101 - d / 2, width: d, height: d), active ? a : style.line, d / 2)
        if active {
          glyph("checkmark", origin + d / 2, 101, wide ? 11 : 8, style.inverse)
        } else if j == 6 {
          let ring = NSBezierPath(ovalIn: Box(x: origin, y: 101 - d / 2, width: d, height: d))
          a.setStroke()
          ring.lineWidth = 1.3
          ring.stroke()
        }
      }
      tip(hit ? L10n.text("今日已打卡") : L10n.text("今日打卡"))
      button(hit ? "arrow.uturn.backward" : "checkmark")
    case .milestone:
      let target = event(now)
      let n = target.days(from: now) ?? 0
      label(target.title, x, 53, 16, fg, .medium, 0, false, w - 36)
      label(
        n == 0 ? L10n.text("就是今天") : L10n.text("%1$@ %2$@ 天", String(describing: n > 0 ? L10n.text("还有") : L10n.text("已过")), String(describing: abs(n))), x, 94, wide ? 32 : 22, fg, .semibold, 0, true,
        w - 36)
      tip(target.date.replacingOccurrences(of: "-", with: " · "))
    case .palette:
      let span = (w - 36) / CGFloat(swatches.count)
      for (i, ink) in swatches.enumerated() {
        let col = color(ink)
        let box = Box(x: x + CGFloat(i) * span, y: 47, width: span - 3, height: 68)
        fill(box, col, min(12, span / 2 - 3))
        if wide {
          label(
            String(format: "%06X", ink), box.midX, 94, 10, WidgetLook.contrast(on: col), .semibold, 0.5, true,
            span - 8)
        }
      }
      tip(L10n.text("点色块复制色值"))
    case .rest:
      let remaining = restEnd.timeIntervalSince(now)
      let live = remaining > 0
      let center = Pt(x: wide ? w - 75 : w - 46, y: wide ? 82 : 78)
      let diameter: CGFloat = wide ? 84 : 49
      let phase = live ? remaining / 60 : 1
      for i in 0..<36 {
        let angle = CGFloat(i) * .pi / 18
        let r = diameter / 2
        let p = NSBezierPath()
        p.move(to: Pt(x: center.x + sin(angle) * r, y: center.y - cos(angle) * r))
        p.line(to: Pt(x: center.x + sin(angle) * (r - 7), y: center.y - cos(angle) * (r - 7)))
        p.lineWidth = 2
        p.lineCapStyle = .round
        a.withAlphaComponent(Double(i) / 36 < phase ? 0.9 : 0.18).setStroke()
        p.stroke()
      }
      glyph(live ? "stop.fill" : "play.fill", center.x, center.y, wide ? 18 : 11, a)
      label(
        live ? "\(Int(ceil(remaining)))" : "60", x, 78, wide ? 45 : 36, fg, .medium, 0, true, wide ? 90 : 58)
      label(L10n.text("秒"), x + (wide ? 65 : 51), 86, 13, a, .medium)
      tip(live ? L10n.text("再点提前结束") : remaining > -8 ? L10n.text("可以继续啦") : L10n.text("抬头看一会儿远处"))
    default: break
    }
  }
}
