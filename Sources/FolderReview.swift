import AppKit

@MainActor final class FolderReview: NSObject, NSTableViewDataSource, NSTableViewDelegate {
  let snapshot: DeskList
  let spec: [FolderSpec]
  let icons: [NSImage]
  let table = NSTableView()
  let toggle = NSButton()
  let summary = NSTextField(labelWithString: "")
  let albumOption = NSButton(checkboxWithTitle: L10n.text("预览并勾选我的作品"), target: nil, action: nil)
  var offerAlbum = false
  var albumPrompt = L10n.text("预览并勾选我的作品 · 仅本机，最多 5 张")
  var useAlbum: Bool { offerAlbum && albumOption.state == .on }
  var previewEngine: Organizer?
  var previouslyApproved = [AlbumRef]()
  var projected = LocalAlbum.empty
  var selectedPhotos = [AlbumRef]()
  var thumbs = [PhotoChoice]()
  var galleryTicket = 0
  var loadingPhotos = false
  var touchedPhotos = false
  weak var confirmButton: NSButton?
  weak var fileScroll: NSScrollView?
  var approved: [AlbumRef] {
    guard useAlbum, !loadingPhotos else { return touchedPhotos || loadingPhotos ? [] : previouslyApproved }
    return projected.refs.filter { selectedPhotos.contains($0) }
  }
  var chosen: Set<Int>
  var destinations: [Int]
  var counts = [NSTextField]()
  init(list: DeskList, spec: [FolderSpec], icons: [NSImage]) {
    self.snapshot = list
    self.destinations = list.files.map(\.bin)
    self.spec = spec
    self.icons = icons
    self.chosen = Set(list.files.indices.prefix(2000))
    super.init()
    albumOption.state = .off
    albumOption.target = self
    albumOption.action = #selector(requestPhotos)
  }
  func numberOfRows(in tableView: NSTableView) -> Int { snapshot.files.count }
  func tableView(_ tableView: NSTableView, viewFor col: NSTableColumn?, row: Int) -> NSView? {
    let f = snapshot.files[row]
    if col?.identifier.rawValue == "source" {
      let checkbox = NSButton(
        checkboxWithTitle: (f.isFolder ? L10n.text("文件夹 · ") : f.projectSource ? L10n.text("工程素材 · ") : "") + f.name,
        target: self, action: #selector(pick(_:)))
      checkbox.tag = row
      checkbox.state = chosen.contains(row) ? .on : .off
      checkbox.toolTip =
        f.isFolder ? f.name + L10n.text("　整夹移动，保留子目录。外部引用路径可能失效。") : f.possibleAsset ? f.name + L10n.text("　如有工程引用，请勿移动。") : f.name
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
    if useAlbum { requestPhotos() }
  }
  @objc func everyone() {
    if !chosen.isEmpty { chosen.removeAll() } else { chosen = Set(0..<min(snapshot.files.count, 2000)) }
    table.reloadData()
    updateCount()
    if useAlbum { requestPhotos() }
  }
  @objc func excludeAssets() {
    chosen = chosen.filter { !snapshot.files[$0].possibleAsset }
    table.reloadData()
    updateCount()
    if useAlbum { requestPhotos() }
  }
  func updateCount() {
    for i in counts.indices {
      counts[i].stringValue = "\(spec[i].name)  ·  \(chosen.filter { destinations[$0] == i }.count)"
    }
    let left = snapshot.files.count - chosen.count + snapshot.excluded
    let folders = chosen.filter { snapshot.files[$0].isFolder }.count
    summary.stringValue =
      left == 0
      ? L10n.text("选中 %1$@ 个原文件夹、%2$@ 份文件　·　预计只留 %3$@ 个分类", String(describing: folders), String(describing: chosen.count-folders), String(describing: spec.count))
      : L10n.text("预计另留 %1$@ 项　·　未选 %2$@　·　受保护或不可用 %3$@", String(describing: left), String(describing: snapshot.files.count-chosen.count), String(describing: snapshot.excluded))
    toggle.title = chosen.isEmpty ? L10n.text("全选本批项目") : L10n.text("取消全选（已选 %1$@ 项）", String(describing: chosen.count))
  }
  @objc func requestPhotos() {
    if !touchedPhotos { selectedPhotos = previouslyApproved }
    touchedPhotos = true
    if !useAlbum { selectedPhotos.removeAll() }
    galleryTicket += 1
    let token = galleryTicket
    projected = .empty
    thumbs.forEach {
      $0.isHidden = true
      $0.photo = nil
    }
    loadingPhotos = useAlbum && previewEngine != nil
    confirmButton?.isEnabled = !loadingPhotos
    updatePhotos()
    guard loadingPhotos, let org = previewEngine else { return }
    let files = selection
    let prior = previouslyApproved
    // A modal NSAlert runs a separate mode. Deliver the preview there without blocking Finder review.
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let candidates = LocalAlbum.preview(org, selected: files, prior: prior)
      RunLoop.main.perform(inModes: [.modalPanel, .default]) { [weak self] in
        MainActor.assumeIsolated {
          guard let self, token == self.galleryTicket, self.useAlbum else { return }
          self.selectedPhotos.removeAll { !candidates.refs.contains($0) }
          self.projected = candidates
          self.loadingPhotos = false
          self.confirmButton?.isEnabled = true
          self.updatePhotos()
        }
      }
    }
  }
  @objc func flipPhoto(_ sender: PhotoChoice) {
    guard !loadingPhotos, useAlbum, projected.refs.indices.contains(sender.tag) else { return }
    let ref = projected.refs[sender.tag]
    if selectedPhotos.contains(ref) {
      selectedPhotos.removeAll { $0 == ref }
    } else {
      selectedPhotos.append(ref)
    }
    updatePhotos()
  }
  func updatePhotos() {
    let open = useAlbum && !projected.photos.isEmpty
    fileScroll?.frame = Box(x: 0, y: open ? 124 : 61, width: 496, height: open ? 104 : 167)
    albumOption.frame.origin.y = open ? 97 : 34
    for (i, b) in thumbs.enumerated() {
      b.isHidden = !open || !projected.photos.indices.contains(i)
      if !b.isHidden {
        b.photo = NSImage(data: projected.photos[i])
        b.chosen = selectedPhotos.contains(projected.refs[i])
        b.setAccessibilityLabel(L10n.text("照片 %1$@", String(describing: i+1)) + (b.chosen ? L10n.text(" 已选中") : L10n.text(" 未选中")))
        b.toolTip = b.chosen ? L10n.text("点按取消这张照片") : L10n.text("点按展示这张照片")
        b.needsDisplay = true
      }
    }
    albumOption.title =
      !useAlbum
      ? albumPrompt
      : loadingPhotos
        ? L10n.text("正在本机筛选作品…取消勾选可以跳过")
        : open
          ? L10n.text("点照片勾选 · 已选 %1$@ 张，桌面展示时录屏或投屏可见", String(describing: approved.count))
          : L10n.text("没有适合展示的照片 · 留给其他实用工具")
  }
  func accessory() -> NSView {
    let content = NSView(frame: Box(x: 0, y: 0, width: 496, height: 350))
    counts.removeAll()
    for i in spec.indices {
      let cell = 496.0 / Double(spec.count)
      let x = Double(i) * cell
      let image = NSImageView(frame: Box(x: x + cell / 2 - 40, y: 270, width: 80, height: 80))
      image.image = icons[i]
      image.imageScaling = .scaleProportionallyUpOrDown
      content.addSubview(image)
      let label = NSTextField(labelWithString: spec[i].name)
      label.frame = Box(x: x, y: 254, width: cell - 2, height: 18)
      label.alignment = .center
      label.lineBreakMode = .byTruncatingMiddle
      label.toolTip = spec[i].name
      label.font = .systemFont(ofSize: 12, weight: .medium)
      counts.append(label)
      content.addSubview(label)
    }
    toggle.frame = Box(x: 0, y: 0, width: 260, height: 30)
    toggle.bezelStyle = .rounded
    toggle.target = self
    toggle.action = #selector(everyone)
    updateCount()
    content.addSubview(toggle)
    let assets = snapshot.files.filter(\.possibleAsset).count
    if assets > 0 {
      let skip = NSButton(
        title: L10n.text("暂留文件夹、影音和工程素材（%1$@）", String(describing: assets)), target: self,
        action: #selector(excludeAssets))
      skip.bezelStyle = .rounded
      skip.frame = Box(x: 214, y: 0, width: 282, height: 30)
      toggle.frame.size.width = 210
      content.addSubview(skip)
    }
    summary.frame = Box(x: 4, y: 231, width: 488, height: 19)
    summary.font = .systemFont(ofSize: 12, weight: .medium)
    summary.textColor = .secondaryLabelColor
    summary.alignment = .center
    content.addSubview(summary)
    if offerAlbum {
      albumOption.title = albumPrompt
      albumOption.toolTip = L10n.text("候选照片只在这里预览。选中的照片会显示在桌面上，投屏或录屏时他人也能看到。")
      thumbs = (0..<5).map { i in
        let button = PhotoChoice(frame: Box(x: CGFloat(2 + i * 99), y: 33, width: 94, height: 61))
        button.target = self
        button.action = #selector(flipPhoto(_:))
        button.tag = i
        button.isHidden = true
        content.addSubview(button)
        return button
      }
      albumOption.frame = Box(x: 4, y: 34, width: 488, height: 24)
      albumOption.font = .systemFont(ofSize: 12)
      content.addSubview(albumOption)
    }
    let scroll = NSScrollView(
      frame: Box(x: 0, y: offerAlbum ? 61 : 33, width: 496, height: offerAlbum ? 167 : 195))
    fileScroll = scroll
    scroll.borderType = .bezelBorder
    scroll.hasVerticalScroller = true
    let left = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("source"))
    left.title = snapshot.folders > 0 ? L10n.text("前 %1$@ 项为原文件夹 · 移动后路径将改变", String(describing: snapshot.folders)) : L10n.text("桌面文件 · 移动后路径将改变")
    left.width = 322
    let right = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("bin"))
    right.title = L10n.text("移入")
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
    alert.messageText = L10n.text("整理到桌面的 %1$@ 个访达文件夹", String(describing: spec.count))
    let scope =
      snapshot.files.isEmpty
      ? L10n.text("没有可移动项目。只补齐分类，保留受保护的项目。")
      : L10n.text("原文件夹整夹移入。分类参考名称和第一层文件类型。移动会改变路径并可能同步到 iCloud，请取消勾选正在引用的项目。")
    alert.informativeText = wallpaper + "\n" + scope + L10n.text("\n所有桌面共享文件。需允许访达记录位置，菜单栏可还原。")
    alert.accessoryView = accessory()
    confirmButton = alert.addButton(withTitle: L10n.text("整理并应用"))
    alert.addButton(withTitle: L10n.text("取消"))
    // The table recycles buttons while scrolling. Break the old key-view chain while its
    // rows are still alive so AppKit never follows a stale link when the panel is released.
    let panel = alert.window
    if useAlbum { requestPhotos() }
    defer {
      galleryTicket += 1
      panel.autorecalculatesKeyViewLoop = false
      panel.makeFirstResponder(nil)
      panel.initialFirstResponder = nil
      func unlink(_ v: NSView) {
        v.nextKeyView = nil
        v.subviews.forEach { unlink($0) }
      }
      if let content = panel.contentView { unlink(content) }
      table.delegate = nil
      table.dataSource = nil
      alert.accessoryView = nil
    }
    NSApp.activate(ignoringOtherApps: true)
    guard alert.runModal() == .alertFirstButtonReturn else { return nil }
    return selection
  }
}

/// Draw the uncropped photo so the viewer can see what will be shown before a move.
@MainActor final class PhotoChoice: NSButton {
  var photo: NSImage?
  var chosen = false
  override func draw(_ dirtyRect: NSRect) {
    guard let photo, photo.size.width > 0, photo.size.height > 0 else { return }
    let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: 8, yRadius: 8)
    NSColor.labelColor.withAlphaComponent(0.06).setFill()
    shape.fill()
    let scale = min((bounds.width - 7) / photo.size.width, (bounds.height - 7) / photo.size.height)
    let w = photo.size.width * scale
    let h = photo.size.height * scale
    photo.draw(
      in: Box(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h),
      from: .zero, operation: .sourceOver, fraction: chosen ? 1 : 0.86, respectFlipped: true,
      hints: [.interpolation: NSImageInterpolation.high.rawValue])
    if chosen {
      NSColor.controlAccentColor.setStroke()
      shape.lineWidth = 2
      shape.stroke()
    }
    let center = Pt(x: bounds.width - 11, y: isFlipped ? 11 : bounds.height - 11)
    let disk = NSBezierPath(ovalIn: Box(x: center.x - 8, y: center.y - 8, width: 16, height: 16))
    (chosen ? NSColor.controlAccentColor : NSColor.black.withAlphaComponent(0.35)).setFill()
    disk.fill()
    NSColor.white.setStroke()
    disk.lineWidth = 1.3
    disk.stroke()
    if chosen {
      let down: CGFloat = isFlipped ? 1 : -1
      let mark = NSBezierPath()
      mark.move(to: Pt(x: center.x - 4, y: center.y))
      mark.line(to: Pt(x: center.x - 1, y: center.y + 3 * down))
      mark.line(to: Pt(x: center.x + 4, y: center.y - 3 * down))
      mark.lineWidth = 1.9
      mark.lineCapStyle = .round
      mark.lineJoinStyle = .round
      mark.stroke()
    }
  }
}

struct NativeState {
  var realFolders = 0, selected = 0, moved = 0, excluded = 0, recorded = 0
  var icons = false, placed = false
  var wallpaper = "kept"
  var remaining = -1
  var remainingFolders = -1
  var extraIcons = -1
  var groupedFolders = 0
  var expectedFolders = 0
  var onlyCategories: Bool {
    (3...5).contains(expectedFolders) && realFolders == expectedFolders && remaining == 0 && extraIcons == 0
  }
  var complete: Bool { onlyCategories && placed && icons && moved == selected }
  var wallpaperOK: Bool { ["kept", "applied", "restored"].contains(wallpaper) }
  var report: [String: Any] {
    [
      "folderCount": realFolders, "selected": selected, "moved": moved, "skipped": max(0, selected - moved),
      "excluded": excluded, "recorded": recorded, "iconsApplied": icons, "positionsVerified": placed,
      "wallpaper": wallpaper, "systemWallpaper": true,
      "targetFolders": expectedFolders, "onlyCategories": onlyCategories, "remaining": remaining,
      "remainingFolders": remainingFolders,
      "otherIcons": extraIcons, "groupedFolders": groupedFolders,
    ]
  }
}
