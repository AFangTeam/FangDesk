import AppKit

@MainActor final class FolderReview: NSObject, NSTableViewDataSource, NSTableViewDelegate {
  let snapshot: DeskList
  let spec: [FolderSpec]
  let icons: [NSImage]
  let table = NSTableView()
  let toggle = NSButton()
  var chosen: Set<Int>
  init(list: DeskList, spec: [FolderSpec], icons: [NSImage]) {
    self.snapshot = list
    self.spec = spec
    self.icons = icons
    self.chosen = Set(0..<min(list.files.count, 2000))
    super.init()
  }
  func numberOfRows(in tableView: NSTableView) -> Int { snapshot.files.count }
  func tableView(_ tableView: NSTableView, viewFor col: NSTableColumn?, row: Int) -> NSView? {
    let f = snapshot.files[row]
    if col?.identifier.rawValue == "source" {
      let checkbox = NSButton(checkboxWithTitle: f.name, target: self, action: #selector(pick(_:)))
      checkbox.tag = row
      checkbox.state = chosen.contains(row) ? .on : .off
      checkbox.toolTip = f.name
      checkbox.lineBreakMode = .byTruncatingMiddle
      return checkbox
    }
    return NSTextField(labelWithString: spec[f.bin].name)
  }
  @objc func pick(_ button: NSButton) {
    if button.state == .on {
      guard chosen.count < 2000 else {
        button.state = .off
        NSSound.beep()
        return
      }
      chosen.insert(button.tag)
    } else {
      chosen.remove(button.tag)
    }
    updateCount()
  }
  @objc func everyone() {
    if !chosen.isEmpty { chosen.removeAll() } else { chosen = Set(0..<min(snapshot.files.count, 2000)) }
    table.reloadData()
    updateCount()
  }
  func updateCount() {
    toggle.title = chosen.isEmpty ? "全选本批文件" : "取消全选（已选 \(chosen.count) 项）"
  }
  func accessory() -> NSView {
    let content = NSView(frame: Box(x: 0, y: 0, width: 496, height: 350))
    for i in spec.indices {
      let x = Double(i) * 124
      let image = NSImageView(frame: Box(x: x + 22, y: 270, width: 80, height: 80))
      image.image = icons[i]
      image.imageScaling = .scaleProportionallyUpOrDown
      content.addSubview(image)
      let label = NSTextField(labelWithString: spec[i].name)
      label.frame = Box(x: x, y: 254, width: 124, height: 18)
      label.alignment = .center
      label.toolTip = spec[i].name
      content.addSubview(label)
    }
    toggle.frame = Box(x: 0, y: 219, width: 260, height: 30)
    toggle.bezelStyle = .rounded
    toggle.target = self
    toggle.action = #selector(everyone)
    updateCount()
    content.addSubview(toggle)
    let info = NSTextField(labelWithString: "跳过 \(snapshot.excluded) 项 · 单次最多 2000 项")
    info.frame = Box(x: 258, y: 225, width: 236, height: 18)
    info.textColor = .secondaryLabelColor
    info.alignment = .right
    content.addSubview(info)
    let scroll = NSScrollView(frame: Box(x: 0, y: 0, width: 496, height: 212))
    scroll.borderType = .bezelBorder
    scroll.hasVerticalScroller = true
    let left = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("source"))
    left.title = "桌面上的文件"
    left.width = 322
    let right = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("bin"))
    right.title = "移入"
    right.width = 143
    table.addTableColumn(left)
    table.addTableColumn(right)
    table.usesAlternatingRowBackgroundColors = true
    table.rowHeight = 25
    table.delegate = self
    table.dataSource = self
    scroll.documentView = table
    content.addSubview(scroll)
    return content
  }
  func confirm() -> [MoveItem]? {
    let alert = NSAlert()
    alert.messageText = "先看清单，再整理桌面"
    alert.informativeText =
      snapshot.files.isEmpty
      ? "没有可移动的桌面散文件。确认后只创建四个文件夹，已有文件夹不会移动。"
      : "只移动下方勾选的散文件，已有文件夹不动。路径会变化，iCloud 也可能同步。已关联工程的素材请取消勾选。"
    alert.accessoryView = accessory()
    alert.addButton(withTitle: "暂不整理")
    alert.addButton(withTitle: "确认并整理")
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertSecondButtonReturn else { return nil }
    return chosen.sorted().map { snapshot.files[$0] }
  }
}

extension Mountain {
  var folderEngine: Organizer? {
    guard let folders = plan.folders,
      let desk = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
    else { return nil }
    return Organizer(desktop: desk, storage: FD.home, specs: folders)
  }
  func configureFolderReview() {
    guard plan.folders != nil else {
      folderState = "off"
      return
    }
    folderState = Organizer.exists(FD.home.appendingPathComponent("Organizer-v1.json")) ? "previous" : "later"
    #if !FD_TEST
      guard plan.organize == .review, !prefs.bool(forKey: "presentedReview") else { return }
      prefs.set(true, forKey: "presentedReview")
      folderState = "review"
      DispatchQueue.main.async { [weak self] in self?.reviewDesktop() }
    #endif
  }
  func notifyFolders(_ message: String, detail: String) {
    let alert = NSAlert()
    alert.messageText = message
    alert.informativeText = detail
    alert.runModal()
  }
  func folderError(_ error: Error) {
    folderState = "attention"
    folderDetail = "check-local-dialog"
    report()
    notifyFolders("整理已停止", detail: error.localizedDescription + " 请检查已完成的部分，菜单栏可撤回未改动的文件。")
  }
  func reviewDesktop() {
    guard let engine = folderEngine, folderReview == nil, engine.specs.allSatisfy({ $0.shortcut == nil }) else {
      return
    }
    do {
      let list = try engine.preview()
      let icons = engine.specs.indices.map {
        FolderArt.make($0, folder: engine.specs[$0], theme: DeskTheme.current)
      }
      let dialog = FolderReview(list: list, spec: engine.specs, icons: icons)
      folderReview = dialog
      defer { folderReview = nil }
      folderState = "review"
      report()
      guard let selected = dialog.confirm() else {
        folderState = "deferred"
        folderDetail = ""
        report()
        return
      }
      let moved = try engine.apply(selected)
      try placeFolders(engine, icons: icons, moved: moved, selected: selected.count)
    } catch { folderError(error) }
  }
  func refreshFolders() {
    guard let engine = folderEngine else { return }
    let dialog = NSAlert()
    dialog.messageText = "按当前壁纸重新配色和排列？"
    dialog.informativeText = "仅更换 FangDesk 创建的四个文件夹的图标和位置，不移动其中的文件。"
    dialog.addButton(withTitle: "取消")
    dialog.addButton(withTitle: "重新排列")
    if dialog.runModal() != .alertSecondButtonReturn { return }
    do {
      let images = engine.specs.indices.map {
        FolderArt.make($0, folder: engine.specs[$0], theme: DeskTheme.current)
      }
      try placeFolders(engine, icons: images, moved: 0, selected: 0)
    } catch { folderError(error) }
  }
  func reverseDesktop() {
    guard let engine = folderEngine else { return }
    do {
      guard let log = try engine.saved(), !log.moved.isEmpty else {
        notifyFolders("还没有要撤回的文件", detail: "仅记录从桌面移入的文件。")
        return
      }
      let dialog = NSAlert()
      dialog.messageText = "将记录中的 \(log.moved.count) 个文件移回桌面？"
      dialog.informativeText = "包含这个分类方案历次整理的文件。遇到内容变化或重名会跳过。四个文件夹与新增内容都会保留。"
      dialog.addButton(withTitle: "取消")
      dialog.addButton(withTitle: "撤回整理")
      guard dialog.runModal() == .alertSecondButtonReturn else { return }
      let result = try engine.undo()
      folderState = result.left == 0 ? "restored" : "partial"
      folderDetail = "restored \(result.restored), skipped \(result.left)"
      report()
      notifyFolders("已移回 \(result.restored) 项", detail: "已保留 \(result.left) 项，请自行核对。")
    } catch { folderError(error) }
  }
  func placeFolders(_ engine: Organizer, icons: [NSImage], moved: Int, selected: Int) throws {
    guard let log = try engine.saved(), log.directories.count == 4, icons.count == 4 else {
      throw SetupIssue("请先从菜单预览并确认创建文件夹。")
    }
    var good = true
    for (i, url) in engine.folders.enumerated() {
      try engine.validate(log)
      if !NSWorkspace.shared.setIcon(icons[i], forFile: url.path, options: []) { good = false }
    }
    let anchors = plan.version == 2 ? desktop.shelfAnchors : Guides.current.anchors
    let verified = try anchors.count == 4 && positionIfAuthorized(engine, log: log, anchors: anchors)
    let skipped = selected - moved
    folderState = good && verified && skipped == 0 ? "positioned" : "partial"
    folderDetail = "moved \(moved), skipped \(skipped), icons \(good), positions \(verified)"
    report()
    if folderState == "positioned" {
      notifyFolders("已整理 \(moved) 个散文件", detail: "四个文件夹已就位。已有文件夹未移动，可从菜单栏撤回未改动的文件。")
    } else {
      var note = "已移动 \(moved) 项，跳过 \(skipped) 项。"
      if !good { note += " 访达未接受部分图标。" }
      if !verified { note += " 未能核对位置。请检查访达是否按名称自动排列、使用叠放或没有权限。可手动放在中下方，也可稍后从菜单重新排列。" }
      notifyFolders("文件夹已建立，仍需核对", detail: note)
    }
  }
  /// Only validated directory labels can enter this script. The test target compiles it without execution.
  static func placementScript(_ names: [String], anchors: [Pt]) -> NSAppleScript? {
    guard names.count == 4 && anchors.count == 4,
      names.allSatisfy({
        $0.range(of: #"^[\p{L}\p{M}\p{N} _-]{1,16}$"#, options: .regularExpression) != nil
          && Organizer.safe($0)
      })
    else { return nil }
    var lines = ["tell application \"Finder\"", "set resultList to {}"]
    for i in 0..<4 {
      lines.append(
        "set desktop position of folder \"\(names[i])\" of desktop to {\(Int(anchors[i].x)), \(Int(anchors[i].y))}"
      )
    }
    lines.append("delay 0.4")
    for name in names {
      lines.append("set end of resultList to desktop position of folder \"\(name)\" of desktop")
    }
    lines += ["return resultList", "end tell"]
    return NSAppleScript(source: lines.joined(separator: "\n"))
  }
  func positionIfAuthorized(_ engine: Organizer, log: MoveLog, anchors: [Pt]) throws -> Bool {
    #if FD_TEST
      return false
    #else
      try engine.validate(log)
      guard let script = Self.placementScript(log.names, anchors: anchors) else { return false }
      var error: NSDictionary?
      let result = script.executeAndReturnError(&error)
      guard error == nil, result.numberOfItems == 4 else { return false }
      for i in 0..<4 {
        guard let row = result.atIndex(i + 1), let x = row.atIndex(1)?.int32Value,
          let y = row.atIndex(2)?.int32Value,
          abs(Double(x) - anchors[i].x) <= 12, abs(Double(y) - anchors[i].y) <= 12
        else { return false }
      }
      return true
    #endif
  }
}
