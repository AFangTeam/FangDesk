import AppKit

@MainActor final class FolderReview: NSObject, NSTableViewDataSource, NSTableViewDelegate {
  let snapshot: DeskList
  let spec: [FolderSpec]
  let icons: [NSImage]
  let table = NSTableView()
  let toggle = NSButton()
  var chosen: Set<Int>
  var destinations: [Int]
  var counts = [NSTextField]()
  init(list: DeskList, spec: [FolderSpec], icons: [NSImage]) {
    self.snapshot = list
    self.destinations = list.files.map(\.bin)
    self.spec = spec
    self.icons = icons
    self.chosen = Set(list.files.indices.filter { !list.files[$0].projectSource }.prefix(2000))
    super.init()
  }
  func numberOfRows(in tableView: NSTableView) -> Int { snapshot.files.count }
  func tableView(_ tableView: NSTableView, viewFor col: NSTableColumn?, row: Int) -> NSView? {
    let f = snapshot.files[row]
    if col?.identifier.rawValue == "source" {
      let checkbox = NSButton(
        checkboxWithTitle: (f.projectSource ? "工程素材 · " : "") + f.name,
        target: self, action: #selector(pick(_:)))
      checkbox.tag = row
      checkbox.state = chosen.contains(row) ? .on : .off
      checkbox.toolTip = f.possibleAsset ? f.name + "　如有工程引用，请勿移动。" : f.name
      checkbox.lineBreakMode = .byTruncatingMiddle
      return checkbox
    }
    let picker = NSPopUpButton(frame: .zero, pullsDown: false)
    picker.addItems(withTitles: spec.map(\.name))
    picker.selectItem(at: destinations[row])
    picker.target = self
    picker.action = #selector(changeFolder(_:))
    picker.tag = row
    picker.controlSize = .small
    return picker
  }
  @objc func changeFolder(_ sender: NSPopUpButton) {
    guard destinations.indices.contains(sender.tag), spec.indices.contains(sender.indexOfSelectedItem) else {
      return
    }
    destinations[sender.tag] = sender.indexOfSelectedItem
    updateCount()
  }
  var selection: [MoveItem] {
    chosen.sorted().map {
      let file = snapshot.files[$0]
      return MoveItem(name: file.name, bin: destinations[$0], stamp: file.stamp)
    }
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
  @objc func excludeAssets() {
    chosen = chosen.filter { !snapshot.files[$0].possibleAsset }
    table.reloadData()
    updateCount()
  }
  func updateCount() {
    for i in counts.indices {
      counts[i].stringValue = "\(spec[i].name)  ·  \(chosen.filter { destinations[$0] == i }.count)"
    }
    toggle.title = chosen.isEmpty ? "全选本批文件" : "取消全选（已选 \(chosen.count) 项）"
  }
  func accessory() -> NSView {
    let content = NSView(frame: Box(x: 0, y: 0, width: 496, height: 350))
    counts.removeAll()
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
      label.font = .systemFont(ofSize: 12, weight: .medium)
      counts.append(label)
      content.addSubview(label)
    }
    toggle.frame = Box(x: 0, y: 219, width: 260, height: 30)
    toggle.bezelStyle = .rounded
    toggle.target = self
    toggle.action = #selector(everyone)
    updateCount()
    content.addSubview(toggle)
    let assets = snapshot.files.filter(\.possibleAsset).count
    if assets > 0 {
      let skip = NSButton(
        title: "暂不移动影音、图片和工程素材（\(assets)）", target: self,
        action: #selector(excludeAssets))
      skip.bezelStyle = .rounded
      skip.frame = Box(x: 214, y: 219, width: 282, height: 30)
      toggle.frame.size.width = 210
      content.addSubview(skip)
    }
    let info = NSTextField(
      labelWithString: "候选 \(snapshot.files.count) 项 · 跳过目录、链接、未下载等 \(snapshot.excluded) 项 · 单次最多 2000 项")
    info.frame = Box(x: 0, y: 0, width: 496, height: 18)
    info.textColor = .secondaryLabelColor
    info.alignment = .right
    content.addSubview(info)
    let scroll = NSScrollView(frame: Box(x: 0, y: 22, width: 496, height: 190))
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
    table.rowHeight = 29
    table.delegate = self
    table.dataSource = self
    table.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle
    table.frame.size = scroll.contentSize
    scroll.documentView = table
    content.addSubview(scroll)
    return content
  }
  func confirm(wallpaper: String) -> [MoveItem]? {
    let alert = NSAlert()
    alert.messageText = "整理到桌面的四个访达文件夹"
    let scope =
      snapshot.files.isEmpty
      ? "没有可整理的散文件。保留已有目录，只补齐四个分类文件夹。"
      : "只移动勾选项。可改去向，工程引用的素材请取消勾选。移动会改变路径，可能同步到 iCloud。"
    alert.informativeText = wallpaper + "\n" + scope + "\n所有桌面共享文件。需允许访达记录位置，菜单栏可还原。"
    alert.accessoryView = accessory()
    alert.addButton(withTitle: "整理并应用")
    alert.addButton(withTitle: "取消")
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertFirstButtonReturn else { return nil }
    return selection
  }
}

struct NativeState {
  var realFolders = 0, selected = 0, moved = 0, excluded = 0, recorded = 0
  var icons = false, placed = false
  var wallpaper = "kept"
  var complete: Bool { realFolders == 4 && placed && icons && moved == selected }
  var wallpaperOK: Bool { ["kept", "applied", "restored"].contains(wallpaper) }
  var report: [String: Any] {
    [
      "folderCount": realFolders, "selected": selected, "moved": moved, "skipped": max(0, selected - moved),
      "excluded": excluded, "recorded": recorded, "iconsApplied": icons, "positionsVerified": placed,
      "wallpaper": wallpaper, "systemWallpaper": true,
    ]
  }
}
