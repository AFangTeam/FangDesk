import AppKit

@MainActor private final class Choice: NSMenuItem {
  var handler: (() -> Void)?
  @objc func apply() { handler?() }
}
@MainActor extension NSMenu {
  fileprivate func row(
    _ name: String, _ symbol: String? = nil, enabled: Bool = true, on: Bool = false,
    _ action: @escaping () -> Void
  ) {
    autoenablesItems = false
    let i = Choice(title: name, action: #selector(Choice.apply), keyEquivalent: "")
    i.target = i
    i.handler = action
    i.isEnabled = enabled
    i.state = on ? .on : .off
    if let icon = symbol { i.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil) }
    addItem(i)
  }
  fileprivate func group(_ name: String, _ icon: String, menu: NSMenu) {
    let item = NSMenuItem(title: name, action: nil, keyEquivalent: "")
    item.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil)
    item.submenu = menu
    addItem(item)
  }
  fileprivate func heading(_ text: String) {
    let i = NSMenuItem(title: text, action: nil, keyEquivalent: "")
    i.isEnabled = false
    addItem(i)
  }
}
extension Mountain {
  private func addStopConfirmation(to menu: NSMenu) {
    let stop = NSMenu()
    stop.row(L10n.text("确认结束"), "xmark") { [weak self] in
      if self?.summit.timing == true { self?.summit.clear() }
    }
    stop.row(L10n.text("保留计时"), "arrow.uturn.backward") {}
    menu.group(L10n.text("结束专注"), "stop", menu: stop)
  }
  func updateMenu() {
    let m = NSMenu()
    if applyingDesktop || folderReview != nil {
      m.heading(folderState == "restoring" ? L10n.text("正在还原桌面…") : folderReview != nil ? L10n.text("请核对文件清单") : L10n.text("正在整理桌面…"))
      status.menu = m
      return
    }
    if !desktop.onTarget {
      m.heading(L10n.text("请切回刚才选定的 FangDesk 桌面"))
      if summit.timing { addStopConfirmation(to: m) }
      m.row(L10n.text("退出 FangDesk"), "power") { NSApp.terminate(nil) }
      status.menu = m
      return
    }
    if compacted.contains(.summit) {
      m.heading(L10n.text("中间已有组件，已保留原件。腾出中上方即可恢复时钟"))
    }
    if let bins = plan.folders, desktop.shelfCount != bins.count { m.heading(L10n.text("下方空间不足，已保留原有组件")) }
    if compacted.contains(.wishes) { m.heading(L10n.text("两侧较满，腾出一个小格后心愿卡会重新出现")) }
    let sun = summit
    if session.running && !spot(.summit).hidden {
      m.row(session.peeking ? L10n.text("回到专注画面") : L10n.text("暂时查看桌面"), "rectangle.on.rectangle") { [weak self] in self?.togglePeek()
      }
      m.row(L10n.text("修改这一小时的安排"), "pencil") { [weak self] in self?.showPlanner() }
    }
    if sun.timing || sun.finished != nil || sun.reading || sun.demo {
      if sun.finished == nil && !sun.demo {
        if sun.reading { m.row(L10n.text("显示提词器"), "text.quote") { sun.reader?.orderFrontRegardless() } }
        let live = sun.reading ? sun.playing : sun.deadline != nil
        let name = sun.reading ? L10n.text("试读") : L10n.text("专注")
        m.row((live ? L10n.text("暂停") : L10n.text("继续")) + name, live ? "pause" : "play") { sun.tap() }
      }
      if sun.timing {
        addStopConfirmation(to: m)
      } else {
        m.row(sun.reading ? L10n.text("清空试读文案") : sun.demo ? L10n.text("结束预演") : L10n.text("收起新年画面"), "xmark") {
          sun.eraseText()
          sun.clear()
        }
      }
      m.addItem(.separator())
    } else if !spot(.summit).hidden && !compacted.contains(.summit) {
      m.row(L10n.text("开始专注 · %1$@ 分钟", String(describing: sun.minutes)), "sun.horizon") { sun.begin(sun.minutes) }
      m.row(
        plan.hasLetter ? L10n.text("拆开新年信 · 12 秒") : sun.scene?.motif == .sun ? L10n.text("日落预演 · 12 秒") : L10n.text("新年预演 · 12 秒"), "sunset"
      ) { sun.previewSunset() }
      if plan.enablesReading { m.row(L10n.text("从剪贴板试读文案"), "text.quote") { sun.paste() } }
      m.addItem(.separator())
    }
    if previewPanel == nil {
      if plan.folders != nil {
        if nativeState.realFolders > 0 {
          m.heading(L10n.text("访达 · %1$@ 个文件夹 · 已整理 %2$@ 项", String(describing: nativeState.realFolders), String(describing: nativeState.recorded)))
        }
        if nativeState.remaining > 0 {
          m.heading(L10n.text("另留 %1$@ 项 · 含 %2$@ 个目录", String(describing: nativeState.remaining), String(describing: nativeState.remainingFolders)))
        }
        m.row(nativeState.realFolders > 0 ? L10n.text("整理新增文件与文件夹…") : L10n.text("核对并整理桌面…"), "folder") { [weak self] in
          DispatchQueue.main.async { self?.reviewDesktop() }
        }
        if (3...5).contains(nativeState.realFolders) {
          m.row(L10n.text("匹配壁纸并排好文件夹"), "paintpalette") { [weak self] in
            DispatchQueue.main.async { self?.refreshFolders() }
          }
        }
      }
      if hasRecovery {
        m.row(L10n.text("还原原桌面并退出…"), "arrow.uturn.backward") { [weak self] in
          DispatchQueue.main.async { self?.reverseDesktop() }
        }
      }
      m.addItem(.separator())
      m.row(L10n.text("阿方山景…"), "photo", on: plan.wallpaper == .mountain) { [weak self] in
        self?.chooseWallpaper(.mountain)
      }
      let restoring = Organizer.exists(pictureChange.ledger)
      m.row(restoring ? L10n.text("恢复原系统壁纸…") : L10n.text("保留当前系统壁纸"), "photo.on.rectangle", on: plan.wallpaper == .keep) {
        [weak self] in
        self?.chooseWallpaper(.keep)
      }
      if FD.active?.plan.wallpaper == .image {
        m.row(L10n.text("我选的图片…"), "photo", on: plan.wallpaper == .image) { [weak self] in self?.chooseWallpaper(.image) }
      }
    }
    m.row(L10n.text("重新匹配壁纸"), "viewfinder") { [weak self] in
      self?.recenter()
    }
    if previewPanel != nil {
      m.row(L10n.text("保留这套外观"), "checkmark") { [weak self] in self?.finishPreview(true) }
      m.row(L10n.text("取消预览"), "arrow.uturn.backward") { [weak self] in self?.finishPreview(false) }
    } else if priorAppearance != nil {
      m.row(L10n.text("切回上次的外观与排版"), "arrow.uturn.backward") { [weak self] in self?.undoAppearance() }
    }
    if cardFailures + capacityIssues > 0 { m.heading(L10n.text("有卡片未显示，请检查 HTML 或腾出空间")) }
    if !custom.isEmpty {
      m.row(L10n.text("显示自定义卡片"), "rectangle.stack", on: !prefs.bool(forKey: "hideHTML")) { [weak self] in
        guard let self else { return }
        self.prefs.set(!self.prefs.bool(forKey: "hideHTML"), forKey: "hideHTML")
        self.reposition()
        self.updateMenu()
      }
    }
    m.row(L10n.text("打开自定义组件目录"), "folder") { NSWorkspace.shared.open(FD.widgets) }
    m.row(L10n.text("重新载入 HTML 组件"), "arrow.clockwise") { [weak self] in self?.reloadCards() }
    if plan.stages.contains(.widgets) {
      if albumUnavailable > 0 { m.heading(L10n.text("%1$@ 张作品已变动或无法读取，已跳过", String(describing: albumUnavailable))) }
      m.row(L10n.text("添加我的照片…"), "photo.badge.plus") { [weak self] in
        DispatchQueue.main.async { self?.picture.pick() }
      }
      if prefs.bool(forKey: "albumOptIn") {
        m.row(L10n.text("停止展示桌面作品"), "eye.slash") { [weak self] in self?.hideDesktopPhotos() }
      }
    }
    m.heading(L10n.text("FangDesk  ·  勾选要显示的小组件"))
    for k in Item.allCases {
      let hidden = tiles[k]?.isVisible != true && (spot(k).hidden || (k == .picture && !picture.hasContent))
      m.row(k.title, k.symbol, on: !hidden) { [weak self] in
        guard let self else { return }
        self.visible(k, hidden)
        if hidden && k == .picture && !self.picture.hasContent {
          DispatchQueue.main.async { self.picture.pick() }
        }
      }
    }
    if Item.allCases.contains(where: { spot($0).hidden }) {
      m.row(L10n.text("全部显示"), "square.grid.2x2") { [weak self] in self?.showAll() }
    }
    m.addItem(.separator())
    m.row(L10n.text("靠近时自动对齐"), on: saved.align) { [weak self] in
      self?.saved.align.toggle()
      self?.record()
      self?.updateMenu()
    }
    m.row(beforeReset == nil ? L10n.text("整理未锁定的卡片") : L10n.text("撤销整理"), "rectangle.3.group") { [weak self] in self?.resetPositions()
    }
    m.addItem(.separator())
    m.row(L10n.text("退出 FangDesk"), "power") { NSApp.terminate(nil) }
    status.menu = m
  }
  func cardMenu(_ k: Item) -> NSMenu {
    let m = NSMenu(title: k.title)
    let s = spot(k)
    switch k {
    case .hour:
      m.row(L10n.text("安排下一小时"), "pencil") { [weak self] in self?.hour.edit() }
      m.row(L10n.text("清空本次安排"), "xmark", enabled: hour.active != nil) { [weak self] in self?.hour.save("") }
    case .progress:
      m.row(L10n.text("今年"), "calendar", on: !progress.life) { [weak self] in self?.progress.showYear() }
      m.row(L10n.text("设置人生进度…"), "slider.horizontal.3") { [weak self] in self?.progress.configure() }
    case .summit:
      let sun = summit
      if sun.reading {
        m.row(sun.playing ? L10n.text("暂停试读") : L10n.text("继续试读"), sun.playing ? "pause" : "play") { sun.tap() }
        m.row(L10n.text("从头试读"), "backward.end") { sun.rewind() }
        let speed = NSMenu()
        for n in Set([80, 120, 160, 200, 240, 280, 320, 360, 400, 440, 480, sun.pace]).sorted() {
          speed.row(L10n.text("每分钟 %1$@ 字", String(describing: n)), on: n == sun.pace) { sun.changeSpeed(n) }
        }
        m.group(L10n.text("语速"), "gauge.with.dots.needle.33percent", menu: speed)
        m.row(L10n.text("结束并清空文案"), "xmark") { sun.eraseText() }
      } else if sun.demo {
        m.row(L10n.text("结束预演"), "stop") { sun.clear() }
      } else if sun.timing {
        if session.running {
          m.row(session.peeking ? L10n.text("回到专注画面") : L10n.text("暂时查看桌面"), "rectangle.on.rectangle") { [weak self] in
            self?.togglePeek()
          }
          m.row(L10n.text("修改这一小时的安排"), "pencil") { [weak self] in self?.showPlanner() }
        }
        m.row(sun.deadline != nil ? L10n.text("暂停专注") : L10n.text("继续专注"), sun.deadline != nil ? "pause" : "play") { sun.tap() }
        addStopConfirmation(to: m)
      } else {
        m.row(L10n.text("开始专注 · %1$@ 分钟", String(describing: sun.minutes)), "sun.horizon") { sun.begin(sun.minutes) }
        let choices = NSMenu()
        for n in [5, 15, 25, 45, 60, 90] { choices.row(L10n.text("%1$@ 分钟", String(describing: n)), on: n == sun.minutes) { sun.begin(n) } }
        m.group(L10n.text("按时长开始"), "timer", menu: choices)
        m.row(
          plan.hasLetter ? L10n.text("拆开新年信 · 12 秒") : sun.scene?.motif == .sun ? L10n.text("日落预演 · 12 秒") : L10n.text("新年预演 · 12 秒"),
          "sunset"
        ) { sun.previewSunset() }
        if plan.enablesReading { m.row(L10n.text("从剪贴板试读文案"), "text.quote") { sun.paste() } }
        if plan.enablesReading { m.heading(L10n.text("也可以直接拖入文字或文稿")) }
      }
      m.addItem(.separator())
      m.heading(L10n.text("时钟始终居中"))
      if let scene = sun.scene, scene.selectable.count > 1 {
        let marks = NSMenu()
        for pick in [Motif.auto] + scene.selectable {
          let selected = (Looks.current.spec.motif ?? plan.motif ?? .auto)
          let active = selected == .auto || !scene.choices.contains(selected) ? Motif.auto : selected
          marks.row(pick.name, on: pick == active) { [weak self] in
            self?.revise(.summit, style: nil, motif: pick)
          }
        }
        m.group(L10n.text("壁纸元素 · ") + scene.motif.name, "sparkles", menu: marks)
      }
      let styles = NSMenu()
      for (i, t) in [L10n.text("简约数字"), L10n.text("经典衬线")].enumerated() {
        styles.row(t, on: sun.style == i) {
          sun.style = i
          sun.save()
          sun.needsDisplay = true
        }
      }
      m.group(L10n.text("钟面"), "clock", menu: styles)
    case .resume:
      m.row(L10n.text("给明天留一句…"), "pencil") { [weak self] in DispatchQueue.main.async { self?.noteForTomorrow() } }
    case .habit, .milestone:
      m.row(k == .habit ? L10n.text("修改习惯…") : L10n.text("修改日子…"), "pencil") { [weak self] in
        DispatchQueue.main.async { self?.everyday[k]?.edit() }
      }
    case .rest:
      m.row((everyday[k]?.restEnd ?? .distantPast) > Date() ? L10n.text("提前结束") : L10n.text("休息一分钟"), "wind") { [weak self] in
        _ = self?.everyday[k]?.toggleRest(Date())
      }
    case .water:
      m.row(L10n.text("撤销一杯"), "minus.circle", enabled: (everyday[k]?.cups(Date()) ?? 0) > 0) { [weak self] in
        self?.everyday[k]?.addCup(-1, at: Date())
      }
    case .palette:
      m.heading(L10n.text("点选色块复制色值"))
    case .picture:
      let free = !picture.busy && !picture.broken && picture.picker == nil
      let index = picture.page
      m.row(L10n.text("更换这张照片…"), "photo.badge.plus", enabled: free) { [weak self] in
        DispatchQueue.main.async { self?.picture.pick() }
      }
      m.row(L10n.text("粘贴照片"), "doc.on.clipboard", enabled: free) { [weak self] in _ = self?.picture.accept(.general) }
      m.row(L10n.text("撤销上次更换"), "arrow.uturn.backward", enabled: free && picture.album.previous != nil) { [weak self] in
        self?.picture.undo()
      }
      m.addItem(.separator())
      m.row(L10n.text("上一张"), "chevron.left") { [weak self] in self?.picture.step(-1) }
      m.row(L10n.text("下一张"), "chevron.right") { [weak self] in self?.picture.step(1) }
      m.row(L10n.text("恢复这张原图"), "arrow.counterclockwise", enabled: free && picture.album.slots[index] != nil) {
        [weak self] in self?.picture.reset()
      }
      if picture.album.slots.compactMap({ $0 }).count > 1 {
        m.row(L10n.text("恢复全部原图"), "photo.stack", enabled: free) { [weak self] in self?.picture.reset(true) }
      }
    case .months:
      m.row(L10n.text("回到本月"), "calendar") { [weak self] in self?.switchMonth(0) }
      m.row(L10n.text("上个月"), "chevron.left") { [weak self] in self?.switchMonth(-1) }
      m.row(L10n.text("下个月"), "chevron.right") { [weak self] in self?.switchMonth(1) }
      m.row(L10n.text("打开日历"), "arrow.up.right.square") {
        if let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.iCal") {
          NSWorkspace.shared.open(app)
        }
      }
    case .wishes:
      wishes.refresh()
      m.row(L10n.text("编辑心愿和进度…"), "pencil") { [weak self] in DispatchQueue.main.async { self?.editGoals() } }
      m.row(L10n.text("撤销上次更改"), "arrow.uturn.backward", enabled: wishes.undoPair != nil) { [weak self] in
        self?.wishes.undoLast()
      }
      if let g = wishes.goals {
        let sub = NSMenu()
        for (i, word) in g.words.enumerated() {
          sub.row(word, on: g.focus == i) { [weak self] in self?.wishes.change(i + 3) }
        }
        m.group(L10n.text("切换关键词"), "scope", menu: sub)
      }
    }
    m.addItem(.separator())
    if k != .summit {
      let looks = NSMenu()
      if k != .picture {
        looks.row(L10n.text("选择本机背景图…"), "photo") { [weak self] in DispatchQueue.main.async { self?.chooseImage(k) } }
      }
      for (name, colors, ink, accent, pattern) in [
        (L10n.text("暮蓝星光"), ["#141F38", "#334761"], "#F3F3EB", "#FFCF8A", Pattern.stars),
        (L10n.text("湖岸微风"), ["#F0F6F0", "#B6D8D1"], "#173738", "#176862", Pattern.waves),
        (L10n.text("霞光山影"), ["#FFF7E5", "#F8CB98"], "#472733", "#993B25", Pattern.ridges),
      ] {
        looks.row(name, "paintpalette") { [weak self] in
          var style = Looks.current.spec.widgets[k.styleKey] ?? StyleSpec()
          style.paper = colors
          style.ink = ink
          style.accent = accent
          if k == .picture {
            style.opacity = 0.82
          } else {
            style.pattern = pattern
          }
          self?.revise(k, style: style)
        }
      }
      looks.row(L10n.text("恢复随壁纸配色"), "arrow.counterclockwise") { [weak self] in self?.revise(k, style: nil) }
      m.group(L10n.text("外观与背景"), "paintpalette", menu: looks)
    }
    let sizes = NSMenu()
    for family in k.sizes {
      sizes.row(family.title, on: s.family(k) == family) { [weak self] in
        self?.resize(k, family.width, banner: family == .medium)
      }
    }
    if k.sizes.count > 1 { m.group(L10n.text("调整大小"), "arrow.up.left.and.arrow.down.right", menu: sizes) }
    if k != .summit {
      m.row(s.pinned ? L10n.text("解锁位置") : L10n.text("锁定位置"), s.pinned ? "lock.open" : "lock") { [weak self] in
        if let self, self.supplements.contains(k), let frame = self.tiles[k]?.frameOnDesk {
          self.saved.spots[k.rawValue] = Spot(
            x: frame.minX, y: frame.minY, width: frame.width, hidden: false, banner: frame.height == 164)
        }
        self?.saved.spots[k.rawValue]?.pinned.toggle()
        self?.tiles[k]?.locked = !s.pinned
        self?.beforeReset = nil
        self?.record()
        self?.updateMenu()
      }
    }
    m.row(L10n.text("移除「") + k.title + "」", "minus.circle") { [weak self] in self?.visible(k, false) }
    return m
  }
  func editGoals() {
    let base: Goals
    do { base = try wishes.store.read() } catch {
      guard !FileManager.default.fileExists(atPath: wishes.store.url.path) else {
        let m = NSAlert()
        m.messageText = L10n.text("无法读取原心愿，已保留原文件")
        m.runModal()
        return
      }
      base = Goals()
    }
    let alert = NSAlert()
    alert.messageText = L10n.text("编辑新年心愿")
    alert.informativeText = L10n.text("修改会同步到原来的心愿卡。进度不能超过目标。")
    let form = NSView(frame: Box(x: 0, y: 0, width: 414, height: 198))
    func caption(_ text: String, _ x: Int, _ y: Int, _ w: Int = 95) {
      let f = NSTextField(labelWithString: text)
      f.textColor = .secondaryLabelColor
      f.frame = Box(x: x, y: y, width: w, height: 19)
      form.addSubview(f)
    }
    var fields = [NSTextField]()
    func field(_ text: String, _ x: Int, _ y: Int, _ w: Int) {
      let f = NSTextField(string: text)
      f.frame = Box(x: x, y: y, width: w, height: 24)
      f.isEditable = true
      f.isSelectable = true
      f.lineBreakMode = .byClipping
      form.addSubview(f)
      fields.append(f)
    }
    caption(L10n.text("心愿"), 0, 172)
    caption(L10n.text("已完成"), 248, 172)
    caption(L10n.text("目标"), 334, 172)
    for (i, g) in base.goals.enumerated() {
      let y = 142 - i * 32
      field(g.title, 0, y, 238)
      field(String(g.count), 248, y, 76)
      field(String(g.target), 334, y, 76)
    }
    caption(L10n.text("关键词 · 专注结束最多显示每个词的前 4 个字"), 0, 42, 410)
    for (i, word) in base.words.enumerated() { field(word, 104 * i, 12, 98) }
    alert.accessoryView = form
    alert.addButton(withTitle: L10n.text("保存"))
    alert.addButton(withTitle: L10n.text("取消"))
    alert.window.initialFirstResponder = fields.first
    NSApp.activate(ignoringOtherApps: true)
    while alert.runModal() == .alertFirstButtonReturn {
      let values = fields.map { $0.stringValue.trimmingCharacters(in: .whitespacesAndNewlines) }
      var next = base
      for i in 0..<3 {
        next.goals[i] = Goal(
          title: values[3 * i], count: Int(values[i * 3 + 1]) ?? -1, target: Int(values[i * 3 + 2]) ?? 0)
      }
      next.words = Array(values.suffix(4))
      if (try? next.checked()) == nil {
        alert.informativeText = L10n.text("请填完所有字段。心愿最多 48 字，关键词最多 16 字。目标为 1 至 99999 的整数，进度在 0 和目标之间。")
        continue
      }
      do {
        let result = try wishes.store.update { g in
          guard g == base else { throw CocoaError(.fileWriteFileExists) }
          g = next
        }
        if result != base { wishes.undoPair = (base, result) }
        wishes.error = false
        wishes.refresh()
        wishes.needsDisplay = true
      } catch {
        let info = NSAlert()
        info.messageText = L10n.text("保存未完成")
        info.informativeText = L10n.text("请检查文件是否可写，或重新打开编辑器查看最新的心愿。")
        info.runModal()
        wishes.refresh()
      }
      return
    }
  }
}
