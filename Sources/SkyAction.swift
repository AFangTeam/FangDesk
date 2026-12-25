import AppKit
import WebKit

extension Mountain {
  func performSky(_ action: SkyAction) {
    switch action {
    case .focus: summit.begin(summit.minutes)
    case .unfold: summit.previewSunset()
    case .plan:
      if tiles[.hour]?.isVisible != true { visible(.hour, true) }
      guard tiles[.hour]?.isVisible == true else {
        summit.message(L10n.text("给下一小时卡片留个空位"))
        return
      }
      showPlanner()
    case .progress:
      guard let g = wishes.goals?.goals.first else {
        summit.message(L10n.text("请检查心愿卡"))
        return
      }
      if g.count >= g.target {
        summit.message(L10n.text("第一项心愿已经完成"))
        return
      }
      wishes.change(0)
      let newCount = wishes.goals?.goals.first?.count
      if !wishes.error, newCount == g.count + 1 {
        summit.message(String(g.title.prefix(10)) + " +1")
      } else {
        summit.message(L10n.text("还未保存，请再试一次"))
      }
    case .rest:
      if let view = everyday[.rest] {
        summit.message(view.toggleRest(Date()) ? L10n.text("休息 60 秒 · 点按结束") : L10n.text("已结束休息"))
      }
    case .water:
      if let view = everyday[.water] { summit.message(L10n.text("今天已记录 %1$@ 杯", String(describing: view.addCup(1,at:Date())))) }
    case .habit:
      if let view = everyday[.habit] {
        summit.message(view.toggleHabit(Date()) ? L10n.text("%1$@ · 已打卡", String(describing: view.habit)) : L10n.text("已撤销今日打卡"))
      }
    case .reflection:
      DispatchQueue.main.async { [weak self] in self?.noteForTomorrow() }
    case .card:
      guard let card = custom.first(where: { $0.spec.file == plan.target }), card.panel.isVisible,
        card.state == .ready
      else {
        summit.message(L10n.text("请先显示联动卡片"))
        return
      }
      card.web.evaluateJavaScript(
        "!window.dispatchEvent(new CustomEvent('fangdeskactivate',{cancelable:true}))"
      ) {
        [weak self] took, error in
        self?.summit.message(error == nil && took as? Bool == true ? L10n.text("看一眼联动卡片") : L10n.text("卡片还没有响应"))
      }
    }
  }

  func noteForTomorrow() {
    let lines = prefs.stringArray(forKey: "reflections") ?? []
    let dialog = NSAlert()
    dialog.messageText = L10n.text("给明天的自己留一句")
    dialog.informativeText = lines.last.map { L10n.text("上一次写下的那句话\n") + $0 } ?? L10n.text("今天有什么想记住的事？只保存在这个配置里，保留最近 30 条。")
    let text = NSTextField(frame: Box(x: 0, y: 0, width: 336, height: 26))
    text.placeholderString = L10n.text("一件小事就好，最多 80 字")
    dialog.accessoryView = text
    dialog.addButton(withTitle: L10n.text("收好"))
    dialog.addButton(withTitle: L10n.text("取消"))
    if !lines.isEmpty { dialog.addButton(withTitle: L10n.text("回看记录")) }
    dialog.window.initialFirstResponder = text
    let answer = dialog.runModal()
    if answer == .alertThirdButtonReturn {
      let history = NSAlert()
      history.messageText = L10n.text("写给自己的话")
      let scroll = NSScrollView(frame: Box(x: 0, y: 0, width: 376, height: 260))
      let content = NSTextView(frame: scroll.bounds)
      content.string = lines.reversed().joined(separator: "\n\n")
      content.font = .systemFont(ofSize: 14)
      content.isEditable = false
      content.textContainer?.widthTracksTextView = true
      scroll.hasVerticalScroller = true
      scroll.documentView = content
      history.accessoryView = scroll
      history.runModal()
    }
    guard answer == .alertFirstButtonReturn else { return }
    let value = text.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty && value.count <= 80 else {
      summit.message(L10n.text("未保存，请写 1–80 字"))
      return
    }
    let date = DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .none)
    prefs.set(Array((lines + [date + " · " + value]).suffix(30)), forKey: "reflections")
    everyday[.resume]?.needsDisplay = true
    summit.message(L10n.text("已经收好"))
  }
}
