import AppKit
import EventKit
import SwiftUI

func clockText(_ t: Date) -> String {
  let d = Calendar.current.dateComponents([.hour, .minute], from: t)
  return String(format: "%02d:%02d", d.hour!, d.minute!)
}
struct Horizon {
  let start: Date, end: Date, year: Int, days: Int, index: Int
  init(_ now: Date, cal: Calendar = Calendar(identifier: .gregorian)) {
    let range = cal.dateInterval(of: .year, for: now)!
    start = range.start
    end = range.end
    year = cal.component(.year, from: now)
    days = cal.dateComponents([.day], from: start, to: end).day!
    index = cal.ordinality(of: .day, in: .year, for: now)! - 1
  }
}
@MainActor class MomentCard: NSView {
  override var isFlipped: Bool { true }
  let pop = NSPopover()
  func present<V: View>(_ view: V, size: CGSize, anchor: NSView? = nil, area: Box? = nil) {
    if pop.isShown {
      pop.close()
      return
    }
    let host = NSHostingController(rootView: view.frame(width: size.width, height: size.height))
    pop.contentViewController = host
    pop.contentSize = size
    pop.behavior = self is HourCard ? .semitransient : .transient
    pop.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    NSApp.activate(ignoringOtherApps: true)
    let target = anchor ?? self
    guard let window = target.window else { return }
    let side = window.frame.midX > (window.screen?.frame.midX ?? 960)
    pop.show(
      relativeTo: area ?? target.bounds, of: target,
      preferredEdge: anchor == nil ? (side ? .minX : .maxX) : .maxY)
    host.view.window?.makeKey()
  }
}
final class ProgressCard: MomentCard {
  var prefs = UserDefaults.standard
  var birth: Date? { prefs.object(forKey: "lifeBirth") as? Date }
  var years: Int {
    max(1, prefs.integer(forKey: "lifeYears") == 0 ? 90 : prefs.integer(forKey: "lifeYears"))
  }
  var life: Bool { birth != nil && prefs.bool(forKey: "lifeMode") }
  func showYear() {
    prefs.set(false, forKey: "lifeMode")
    needsDisplay = true
  }
  func configure() {
    present(
      LifeEditor(birthday: birth ?? Date(), years: years) { [weak self] date, count in
        guard let self else { return }
        prefs.set(Calendar.current.startOfDay(for: date), forKey: "lifeBirth")
        prefs.set(count, forKey: "lifeYears")
        prefs.set(true, forKey: "lifeMode")
        pop.close()
        needsDisplay = true
      }, size: CGSize(width: 292, height: 178))
  }
  override func mouseDown(with e: NSEvent) {
    if life {
      showYear()
    } else if birth == nil {
      configure()
    } else {
      prefs.set(true, forKey: "lifeMode")
      needsDisplay = true
    }
  }
  override func draw(_ dirtyRect: NSRect) {
    let now = Date()
    let cal = Calendar(identifier: .gregorian)
    let h = Horizon(now)
    let from = life ? birth! : h.start
    let to = life ? cal.date(byAdding: .year, value: years, to: from)! : h.end
    let pct = max(0, min(1, now.timeIntervalSince(from) / to.timeIntervalSince(from)))
    let index = life ? max(0, cal.dateComponents([.year], from: from, to: now).year!) : h.index
    let count = life ? years : h.days
    Landscape.calendar(
      bounds, title: life ? L10n.text("人生进度") : String(h.year), ratio: pct, current: index, total: count,
      life: life, yearStart: h.start)

  }
}
private struct LifeEditor: View {
  @State var birthday: Date
  @State var years: Int
  var save: (Date, Int) -> Void
  var body: some View {
    VStack(spacing: 14) {
      DatePicker(L10n.text("生日"), selection: $birthday, in: ...Date(), displayedComponents: .date)
      Stepper(L10n.text("人生刻度  %1$@ 年", String(describing: years)), value: $years, in: 10...120)
      HStack {
        Text(L10n.text("仅保存在本机")).foregroundStyle(.secondary)
        Spacer()
        Button(L10n.text("显示进度")) { save(birthday, years) }.keyboardShortcut(.defaultAction)
      }
    }.padding(20).environment(\.locale, L10n.locale)
  }
}
struct Appointment: Equatable {
  let title: String, start: Date, end: Date, allDay: Bool
}
struct OptionRow: Equatable {
  let text: String, hint: String
}
enum Agenda {
  /// Calendar choices are real occurrences. A recurring title may appear more than once.
  static func options(_ input: [Appointment], now: Date, calendar: Calendar = .current) -> [OptionRow] {
    guard let day = calendar.dateInterval(of: .day, for: now) else { return [] }
    return input.filter {
      $0.start < day.end && ($0.end > day.start || $0.start >= day.start) && $0.end >= $0.start
    }.sorted {
      if $0.allDay != $1.allDay { return $0.allDay }
      if $0.start != $1.start { return $0.start < $1.start }
      if $0.end != $1.end { return $0.end < $1.end }
      return $0.title.localizedStandardCompare($1.title) == .orderedAscending
    }.map { event in
      let name = event.title.trimmingCharacters(in: .whitespacesAndNewlines)
      let start = event.start < day.start ? L10n.text("昨天") : clockText(event.start)
      let end = event.end >= day.end ? "24:00" : clockText(event.end)
      return OptionRow(
        text: name.isEmpty ? L10n.text("未命名日程") : name,
        hint: event.allDay ? L10n.text("全天") : start + " – " + end)
    }
  }
}
struct OneHour: Codable {
  let text: String, start: Date
  var end: Date { start.addingTimeInterval(3600) }
  func valid(_ now: Date) -> Bool { start <= now && now < end }
}
final class HourCard: MomentCard {
  var prefs = UserDefaults.standard
  var changed: ((String?) -> Void)?
  override func isAccessibilityElement() -> Bool { true }
  override func accessibilityLabel() -> String? { active?.text ?? L10n.text("接下来一小时") }
  override func accessibilityRole() -> NSAccessibility.Role? { .button }
  override func accessibilityPerformPress() -> Bool {
    edit()
    return true
  }
  private let key = "currentHourV9"
  var active: OneHour? {
    guard let data = prefs.data(forKey: key),
      let plan = try? JSONDecoder().decode(OneHour.self, from: data), plan.valid(Date())
    else { return nil }
    return plan
  }
  func save(_ text: String) {
    let value = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    if value.isEmpty {
      prefs.removeObject(forKey: key)
    } else {
      prefs.set(try? JSONEncoder().encode(OneHour(text: value, start: Date())), forKey: key)
    }
    pop.close()
    toolTip = active?.text
    needsDisplay = true
    changed?(active?.text)
  }
  func refresh() {
    if prefs.data(forKey: key) != nil && active == nil {
      prefs.removeObject(forKey: key)
      toolTip = nil
    }
    needsDisplay = true
  }
  override func mouseDown(with event: NSEvent) { edit() }
  func edit(on anchor: NSView? = nil, area: Box? = nil, current: String? = nil) {
    let reader = TodayReader()
    reader.requesting = { [weak self] active in
      guard let self, self.pop.isShown else { return }
      self.pop.behavior = active ? .applicationDefined : .semitransient
    }
    present(
      Planner(text: current ?? active?.text ?? "", reader: reader) { [weak self] in self?.save($0) },
      size: CGSize(width: 364, height: 352), anchor: anchor, area: area)
  }
  override func draw(_ dirtyRect: NSRect) {
    let plan = active
    Landscape.hour(bounds, now: Date(), plan: plan, hover: hovered)
  }
  var hovered = false
  private var tracking: NSTrackingArea?
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if let t = tracking { removeTrackingArea(t) }
    let area = NSTrackingArea(
      rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self,
      userInfo: nil)
    addTrackingArea(area)
    tracking = area
  }
  override func mouseEntered(with e: NSEvent) {
    hovered = true
    needsDisplay = true
  }
  override func mouseExited(with e: NSEvent) {
    hovered = false
    needsDisplay = true
  }
}
@MainActor final class TodayReader: ObservableObject {
  private lazy var store = EKEventStore()
  var requesting: ((Bool) -> Void)?
  #if FD_TEST
    var simulated = false
  #endif
  @Published var rows = [OptionRow]()
  @Published var status = EKEventStore.authorizationStatus(for: .event)
  @Published var busy = false
  @Published var failure: String?
  var settings: Bool { status == .denied || status == .restricted || status == .writeOnly }
  func request() async {
    guard !busy else { return }
    #if FD_TEST
      if simulated { return }
    #endif
    failure = nil
    status = EKEventStore.authorizationStatus(for: .event)
    if settings {
      if !NSWorkspace.shared.open(
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
      {
        failure = L10n.text("请打开系统设置 › 隐私与安全性 › 日历，允许完全访问。")
      }
      return
    }
    busy = true
    requesting?(true)
    defer {
      busy = false
      requesting?(false)
    }
    await Task.yield()
    do {
      if status != .fullAccess {
        let allowed = try await store.requestFullAccessToEvents()
        if !allowed && EKEventStore.authorizationStatus(for: .event) == .notDetermined {
          failure = L10n.text("未取得日历权限。可以重试或直接输入安排。")
          return
        }
      }
      load()
    } catch {
      status = EKEventStore.authorizationStatus(for: .event)
      failure = L10n.text("无法读取日历。%1$@", String(describing: error.localizedDescription))
    }
  }
  func load() {
    #if FD_TEST
      if simulated { return }
    #endif
    let previous = status
    status = EKEventStore.authorizationStatus(for: .event)
    let now = Date()
    let today = Calendar.current.dateInterval(of: .day, for: now)!
    guard status == .fullAccess else {
      rows = []
      return
    }
    if previous != .fullAccess { store.reset() }
    failure = nil
    let predicate = store.predicateForEvents(withStart: today.start, end: today.end, calendars: nil)
    let events = store.events(matching: predicate).compactMap { e -> Appointment? in
      guard e.status != .canceled,
        e.attendees?.contains(where: { $0.isCurrentUser && $0.participantStatus == .declined })
          != true, let s = e.startDate, let t = e.endDate
      else { return nil }
      return Appointment(
        title: (e.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines), start: s, end: t,
        allDay: e.isAllDay)
    }
    rows = Agenda.options(events, now: now)
  }
}
struct Planner: View {
  @State var text: String
  @ObservedObject var reader: TodayReader
  let save: (String) -> Void
  @FocusState private var focus: Bool
  @State private var hovering: Int?
  @State private var now = Date()
  @Environment(\.colorScheme) private var scheme
  private var tint: Color {
    scheme == .dark
      ? Color(red: 1, green: 0.77, blue: 0.50) : Color(red: 0.61, green: 0.23, blue: 0.13)
  }
  private var link: String {
    if reader.busy { return L10n.text("正在读取…") }
    if reader.settings { return L10n.text("打开设置") }
    if reader.failure != nil { return L10n.text("重试") }
    return reader.status == .fullAccess ? L10n.text("刷新") : L10n.text("从今天的日历选")
  }
  private var help: String {
    if let failure = reader.failure { return failure }
    if reader.settings { return L10n.text("日历需要「完全访问」。可在隐私与安全性中开启，也可以直接输入任务。") }
    if reader.status == .fullAccess { return L10n.text("今天没有日程。给自己留一段时间吧。") }
    return L10n.text("选择后会请求日历权限，只在这台 Mac 上读取今天的日程。也可以直接输入。")
  }
  private func choice(_ row: OptionRow, _ index: Int) -> some View {
    Button {
      save(row.text)
    } label: {
      HStack(spacing: 10) {
        Circle().fill(tint.opacity(0.7)).frame(width: 5, height: 5)
        Text(row.text).font(.system(size: 14, weight: .medium)).lineLimit(1)
        Spacer(minLength: 6)
        Text(row.hint).font(.system(size: 12)).monospacedDigit().foregroundStyle(.secondary)
      }
      .padding(.horizontal, 9).frame(height: 34)
      .background(
        hovering == index ? tint.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 9)
      )
      .contentShape(Rectangle())
    }.buttonStyle(.plain).onHover { hovering = $0 ? index : nil }
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 11) {
      HStack {
        Text(L10n.text("接下来一小时")).font(.system(size: 15, weight: .semibold))
        Spacer()
        Text(clockText(now) + "  →  " + clockText(now.addingTimeInterval(3600)))
          .font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(tint)
      }.padding(.horizontal, 3)
      HStack(spacing: 8) {
        TextField(L10n.text("想做点什么？"), text: $text).textFieldStyle(.plain).font(.system(size: 16)).focused(
          $focus
        )
        .onSubmit { if !empty { save(text) } }
        Button {
          save(text)
        } label: {
          Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(
            empty ? Color.secondary.opacity(0.45) : tint)
        }.accessibilityLabel(L10n.text("保存安排")).buttonStyle(.plain).disabled(empty)
      }.padding(.horizontal, 12).frame(height: 44)
        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 13))
      VStack(alignment: .leading, spacing: 2) {
        HStack(spacing: 7) {
          Image(systemName: "calendar")
          Text(reader.status == .fullAccess ? L10n.text("今天的日程  ·  %1$@", String(describing: reader.rows.count)) : L10n.text("Apple 日历"))
            .fontWeight(.medium)
          Spacer()
          if reader.busy { ProgressView().controlSize(.small) }
          Button(link) { Task { await reader.request() } }.buttonStyle(.link).disabled(reader.busy)
        }.font(.system(size: 13)).foregroundStyle(tint).frame(height: 29)
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 1) {
            if !reader.busy && (reader.status != .fullAccess || reader.rows.isEmpty || reader.failure != nil) {
              Text(help).foregroundStyle(.secondary).font(.system(size: 13))
                .fixedSize(horizontal: false, vertical: true).padding(.vertical, 5)
            }
            if reader.status == .fullAccess && reader.failure == nil {
              ForEach(Array(reader.rows.enumerated()), id: \.offset) { i, row in choice(row, i) }
            }
            Divider().padding(.vertical, 4)
            Text(L10n.text("快速安排")).font(.caption).foregroundStyle(.secondary)
            choice(OptionRow(text: L10n.text("专心做一件事"), hint: L10n.text("60 分钟")), -1)
            choice(OptionRow(text: L10n.text("出去走走"), hint: L10n.text("留点空白")), -2)
          }.padding(.trailing, 6)
        }.frame(height: 174).scrollIndicators(.visible)
      }
      Spacer(minLength: 0)
    }.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(
        scheme == .dark
          ? Color(red: 0.12, green: 0.095, blue: 0.13).opacity(0.83)
          : Color(red: 1, green: 0.98, blue: 0.94).opacity(0.92)
      )
      .onAppear {
        reader.load()
        focus = true
      }
      .onReceive(
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
      ) { _ in reader.load() }
      .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
        reader.load()
      }
      .onReceive(Timer.publish(every: 60, on: .main, in: .common).autoconnect()) { time in
        now = time
        reader.load()
      }
  }
  private var empty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}
