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
    pop.behavior = .transient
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
      bounds, title: life ? "人生进度" : String(h.year), ratio: pct, current: index, total: count,
      life: life, yearStart: h.start)

  }
}
private struct LifeEditor: View {
  @State var birthday: Date
  @State var years: Int
  var save: (Date, Int) -> Void
  var body: some View {
    VStack(spacing: 14) {
      DatePicker("生日", selection: $birthday, in: ...Date(), displayedComponents: .date)
      Stepper("人生刻度  \(years) 年", value: $years, in: 10...120)
      HStack {
        Text("仅保存在本机").foregroundStyle(.secondary)
        Spacer()
        Button("显示进度") { save(birthday, years) }.keyboardShortcut(.defaultAction)
      }
    }.padding(20).environment(\.locale, Locale(identifier: "zh_CN"))
  }
}
struct Appointment: Equatable {
  let title: String, start: Date, end: Date, allDay: Bool
}
struct OptionRow: Equatable {
  let text: String, hint: String
}
enum Agenda {
  static func options(_ input: [Appointment], now: Date) -> [OptionRow] {
    let end = now.addingTimeInterval(3600)
    let valid = input.filter { $0.end > now && !$0.title.isEmpty }.sorted { $0.start < $1.start }
    let timed = valid.filter { !$0.allDay }
    var rows = [OptionRow]()
    func add(_ text: String, _ hint: String) {
      if !rows.contains(where: { $0.text == text }) {
        rows.append(OptionRow(text: text, hint: hint))
      }
    }
    for e in timed where e.start <= now { add(e.title, "进行中") }
    for e in timed where e.start > now && e.start < end {
      if rows.isEmpty && e.start.timeIntervalSince(now) >= 600 {
        add("准备" + e.title, "还有 \(Int(e.start.timeIntervalSince(now)/60)) 分钟")
      }
      add(e.title, clockText(e.start))
    }
    if let later = timed.first(where: { $0.start >= end }) {
      add("准备" + later.title, clockText(later.start))
    }
    for e in valid where e.allDay { add(e.title, "全天") }
    if rows.isEmpty {
      add("专心做一件事", "60 分钟")
      add("出去走走", "留点空白")
    } else if rows.count == 1 {
      add("专心做一件事", "60 分钟")
    }
    return Array(rows.prefix(3))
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
  override func accessibilityLabel() -> String? { active?.text ?? "接下来一小时" }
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
    present(
      Planner(text: current ?? active?.text ?? "") { [weak self] in self?.save($0) },
      size: CGSize(width: 344, height: 238), anchor: anchor, area: area)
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
  private let store = EKEventStore()
  @Published var rows = [OptionRow]()
  @Published var status = EKEventStore.authorizationStatus(for: .event)
  @Published var busy = false
  func request() async {
    if status == .denied || status == .restricted {
      NSWorkspace.shared.open(
        URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
      return
    }
    busy = true
    _ = try? await store.requestFullAccessToEvents()
    busy = false
    load()
  }
  func load() {
    status = EKEventStore.authorizationStatus(for: .event)
    let now = Date()
    let today = Calendar.current.dateInterval(of: .day, for: now)!
    guard status == .fullAccess else {
      rows = []
      return
    }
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
private struct Planner: View {
  @State var text: String
  let save: (String) -> Void
  @StateObject var reader = TodayReader()
  @FocusState private var focus: Bool
  @State private var hovering: Int?
  @State private var now = Date()
  @Environment(\.colorScheme) private var scheme
  private var tint: Color {
    scheme == .dark
      ? Color(red: 1, green: 0.77, blue: 0.50) : Color(red: 0.61, green: 0.23, blue: 0.13)
  }
  private var link: String {
    reader.status == .denied || reader.status == .restricted ? "在设置中允许访问日历" : "从今天的日历选"
  }
  private var rows: [OptionRow] {
    reader.status == .fullAccess ? reader.rows : Agenda.options([], now: now)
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
        Text("接下来一小时").font(.system(size: 15, weight: .semibold))
        Spacer()
        Text(clockText(now) + "  →  " + clockText(now.addingTimeInterval(3600)))
          .font(.system(size: 12, weight: .medium)).monospacedDigit().foregroundStyle(tint)
      }.padding(.horizontal, 3)
      HStack(spacing: 8) {
        TextField("想做点什么？", text: $text).textFieldStyle(.plain).font(.system(size: 16)).focused(
          $focus
        )
        .onSubmit { if !empty { save(text) } }
        Button {
          save(text)
        } label: {
          Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(
            empty ? Color.secondary.opacity(0.45) : tint)
        }.accessibilityLabel("保存安排").buttonStyle(.plain).disabled(empty)
      }.padding(.horizontal, 12).frame(height: 44)
        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 13))
      VStack(alignment: .leading, spacing: 2) {
        if reader.status != .fullAccess {
          Button {
            Task { await reader.request() }
          } label: {
            HStack(spacing: 8) {
              Image(systemName: "calendar").font(.system(size: 14))
              Text(link).font(.system(size: 13, weight: .medium))
              Spacer()
              Image(systemName: "chevron.right").font(.system(size: 11))
            }.padding(.horizontal, 8).frame(height: 32).contentShape(Rectangle())
          }.foregroundStyle(tint).buttonStyle(.plain).disabled(reader.busy)
        }
        ForEach(Array(rows.enumerated()), id: \.offset) { i, row in choice(row, i) }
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
