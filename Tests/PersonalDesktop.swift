import AppKit

@MainActor func personalDesktop(_ dest: URL) throws {
  let fm = FileManager.default
  assertDesk(
    "a project name wins over a generic photo or video clue",
    Category.identify("2026-作品工程", directory: true) == .projects
      && Category.identify("Video Project", directory: true) == .projects)
  func mkdir(_ url: URL) throws { try fm.createDirectory(at: url, withIntermediateDirectories: false) }
  let groups: [Category] = [.media, .projects, .images, .documents, .audio]
  for count in 3...5 {
    let desk = dest.appendingPathComponent("LocalDesktop-\(count)")
    let state = dest.appendingPathComponent("State-\(count)")
    try mkdir(desk)
    try mkdir(state)
    let old = ["剪辑素材", "毕业设计", "旅途照片", "论文", "录音"].prefix(count)
    let files = ["短片.mov", "项目.psd", "设计.jpg", "书.pdf", "吉他.wav"].prefix(count)
    for name in old {
      let folder = desk.appendingPathComponent(name)
      try mkdir(folder)
      let child = folder.appendingPathComponent("第一版")
      try mkdir(child)
      try Data("untouched".utf8).write(to: child.appendingPathComponent("data"))
    }
    for name in files { try Data(name.utf8).write(to: desk.appendingPathComponent(name)) }
    let work = desk.appendingPathComponent("旅途照片")
    try fm.copyItem(at: resource("album0", "jpg"), to: work.appendingPathComponent("IMG_8502.jpg"))
    try fm.copyItem(at: resource("album2", "jpg"), to: work.appendingPathComponent("截图.jpg"))
    try fm.copyItem(at: resource("album2", "jpg"), to: work.appendingPathComponent("passport.jpg"))
    try fm.copyItem(at: resource("album3", "jpg"), to: work.appendingPathComponent("第一版/hidden.jpg"))
    try fm.copyItem(at: resource("album3", "jpg"), to: work.appendingPathComponent(".private.jpg"))
    try fm.createSymbolicLink(
      at: work.appendingPathComponent("IMG_outside.jpg"), withDestinationURL: resource("album3", "jpg"))
    let nested = work.appendingPathComponent("第一版/data")
    let nestedID = EntryStamp(nested)
    let rules = Array(groups.prefix(count)).map { FolderSpec(name: $0.label, groups: [$0]) }
    let auto = Organizer(desktop: desk, storage: state, specs: sampleFolders, adaptive: true)
    var named = auto
    named.categoryNames = ["projects": "正在打样", "images": "旅途底片", "documents": "每周一稿"]
    let tailored = try named.resolved()
    assertDesk(
      "vocabulary plus real desktop mix \(count)",
      tailored.specs.count == count && Set(["正在打样", "旅途底片"]).isSubset(of: Set(tailored.specs.map(\.name))))
    let suggested = try auto.resolved()
    assertDesk("on-device count follows distinct desktop families \(count)", suggested.specs.count == count)
    let org = try Organizer(desktop: desk, storage: state, specs: rules).resolved()
    let list = try org.preview()
    assertDesk(
      "mixed inventory \(count)", list.folders == count && list.files.count == count * 2 && list.excluded == 0)
    let icons = rules.indices.map { FolderArt.make($0, folder: rules[$0], theme: .original) }
    let ui = FolderReview(list: list, spec: rules, icons: icons)
    ui.offerAlbum = true
    ui.previewEngine = org
    let review = ui.accessory()
    let alert = NSAlert()
    alert.messageText = "整理到桌面的 \(count) 个访达文件夹"
    alert.informativeText = "完整项目整夹移动。可取消勾选。\n仅本机整理。选中后可还原。"
    alert.accessoryView = review
    alert.layout()
    assertDesk(
      "variable review fits \(count)",
      ui.selection.count == count * 2 && !ui.useAlbum && ui.counts.count == count
        && alert.window.frame.height <= 660 && ui.counts.allSatisfy { review.bounds.contains($0.frame) })
    func awaitPreview() {
      let end = Date().addingTimeInterval(8)
      while ui.loadingPhotos, Date() < end {
        _ = RunLoop.current.run(mode: .modalPanel, before: Date().addingTimeInterval(0.05))
      }
    }
    assertDesk(
      "private by default, no gallery scan \(count)",
      ui.projected.refs.isEmpty && ui.approved.isEmpty && !ui.loadingPhotos)
    ui.albumOption.state = .on
    ui.requestPhotos()
    awaitPreview()
    assertDesk(
      "seeing a candidate never opts in \(count)",
      ui.projected.refs.count == 1 && ui.approved.isEmpty && !ui.thumbs[0].chosen)
    ui.thumbs[0].performClick(nil)
    let confirmed = ui.approved
    assertDesk(
      "inline review shows eligible photos before any moves \(count)",
      confirmed.count == 1 && confirmed.first?.child == "IMG_8502.jpg" && ui.thumbs[0].photo != nil
        && !ui.thumbs[0].isHidden && !Organizer.exists(org.ledger))
    if count == 5 {
      review.layoutSubtreeIfNeeded()
      let data = review.dataWithPDF(inside: review.bounds)
      try data.write(to: dest.appendingPathComponent("Review.pdf"))
    }
    ui.flipPhoto(ui.thumbs[0])
    assertDesk("individual photo rejection \(count)", ui.approved.isEmpty && !ui.thumbs[0].chosen)
    ui.flipPhoto(ui.thumbs[0])
    ui.albumOption.state = .off
    ui.requestPhotos()
    assertDesk(
      "unchecked photographs leave no retained preview \(count)",
      ui.approved.isEmpty && ui.thumbs.allSatisfy { $0.photo == nil })
    assertDesk(
      "photo opt out leaves organization independent \(count)", !ui.useAlbum && ui.selection.count == count * 2)
    let points = Dictionary(
      uniqueKeysWithValues: ui.selection.enumerated().map {
        ($0.element.name, DesktopPoint(Pt(x: 100 + $0.offset * 100, y: 200)))
      })
    let moved = try org.apply(ui.selection, positions: points)
    let log = try org.saved()!
    let left = try org.remaining()
    let again = try org.preview()
    let names = try fm.contentsOfDirectory(atPath: desk.path)
    assertDesk(
      "only \(count) real folders with mixed files and old folders",
      moved == count * 2 && left.isEmpty && Set(names) == Set(log.names)
        && log.moved.filter(\.isFolder).count == count)
    assertDesk(
      "never reprocess our own categories \(count)",
      again.files.isEmpty && again.excluded == 0 && (try? auto.resolved().specs) == rules)
    let movedChild = org.folders[2].appendingPathComponent("旅途照片")
    assertDesk(
      "nested identity preserved \(count)",
      EntryStamp(movedChild.appendingPathComponent("第一版/data")) == nestedID)
    let saved = LocalAlbum.load(org, approved: confirmed)
    assertDesk(
      "one photo, excludes screenshots, credentials, descendants and links \(count)",
      saved.refs.count == 1 && saved.photos.count == 1 && saved.refs.first?.child == "IMG_8502.jpg")
    let fresh = movedChild.appendingPathComponent("IMG_new.jpg")
    try fm.copyItem(at: resource("album4", "jpg"), to: fresh)
    let after = LocalAlbum.load(org, approved: saved.refs)
    let expanded = LocalAlbum.preview(org, selected: [], prior: saved.refs)
    assertDesk(
      "new photos are never added to a prior approved folder \(count)",
      after.refs == saved.refs && expanded.refs == saved.refs
        && LocalAlbum.load(org, approved: []).photos.isEmpty)
    let sample = Picture(frame: Box(x: 0, y: 0, width: 344, height: 164))
    sample.load(state.appendingPathComponent("Album.plist"))
    assertDesk(
      "no supplied album art in normal state \(count)", sample.sourceKind == "none" && !sample.hasContent)
    sample.setLibrary(saved.photos)
    sample.step(1)
    assertDesk(
      "single photo cannot page into templates \(count)",
      sample.indices == [0] && sample.page == 0 && sample.sourceKind == "desktop")
    sample.replace([expanded.photos.last!], at: 3)
    assertDesk("manual replacement wins \(count)", sample.indices == [0, 3] && sample.sourceKind == "manual")
    sample.undo()
    assertDesk(
      "manual undo returns to owner's photos \(count)", sample.sourceKind == "desktop" && sample.indices == [0])
    if count == 4 {
      let collision = desk.appendingPathComponent("旅途照片")
      try mkdir(collision)
      let separate = EntryStamp(collision, directory: true)
      let warnings = try org.recoveryPreview()
      assertDesk("same-name conflict disclosed before undo", warnings.first?.contains("同名，保留两边") == true)
      let conflict = try org.undo()
      assertDesk(
        "old folder collision preserves both originals",
        conflict.left == 1 && conflict.restored == count * 2 - 1
          && EntryStamp(collision, directory: true) == separate
          && EntryStamp(movedChild.appendingPathComponent("第一版/data")) == nestedID)
      try fm.moveItem(at: collision, to: state.appendingPathComponent("Other"))
    }
    let beforeUndo = try org.recoveryPreview()
    assertDesk(
      "whole-folder returns are disclosed before undo \(count)",
      beforeUndo.contains(where: { $0.contains("含新增内容") && $0.hasSuffix("旅途照片") })
        && !beforeUndo.contains(where: { $0.contains("IMG_new") }))
    let result = try org.undo()
    let expected = count == 4 ? 1 : count * 2
    assertDesk(
      "reversible whole directories and coordinates \(count)",
      result.left == 0 && result.foldersLeft == 0 && result.restored == expected
        && result.eligibleNames(on: desk).count == expected && result.originals["旅途照片"] == points["旅途照片"]
        && EntryStamp(nested) == nestedID && Organizer.exists(work.appendingPathComponent("IMG_new.jpg")))
    assertDesk(
      "expired photo references do not outlive restore \(count)",
      LocalAlbum.load(org, approved: saved.refs).refs.isEmpty)
    for width in [1280, 1440, 1920, 2560] {
      for right in [true, false] {
        let size = CGSize(width: width, height: width * 10 / 16)
        let guide = Guides(screen: size, safe: Box(origin: .zero, size: size).insetBy(dx: 12, dy: 62))
        let metrics = FinderMetrics(icon: 128, rightLabel: right)
        let points = guide.folderLine(avoiding: [], finder: metrics, count: count)
        let rects = points.map(metrics.box)
        let ok = rects.enumerated().allSatisfy { idx, box in
          guide.safe.contains(box) && Place.fits(box, Array(rects.prefix(idx)), 7)
        }
        let centered = Dictionary(grouping: rects, by: \.minY).values.allSatisfy {
          abs($0.reduce(Box.null) { $0.union($1) }.midX - size.width / 2) < 0.51
        }
        assertDesk("Finder row safety \(width) \(right) \(count)", ok && centered && points.count == count)
      }
    }
  }
  do {
    let gallery = dest.appendingPathComponent("PhotoReview")
    let history = dest.appendingPathComponent("PhotoState")
    let folder = gallery.appendingPathComponent("摄影作品")
    try mkdir(gallery)
    try mkdir(history)
    try mkdir(folder)
    for index in 0..<5 {
      try fm.copyItem(
        at: resource("album\(index)", "jpg"), to: folder.appendingPathComponent("IMG_\(index).jpg"))
    }
    let org = Organizer(desktop: gallery, storage: history, specs: Array(sampleFolders.prefix(3)))
    let list = try org.preview()
    let chooser = FolderReview(
      list: list, spec: org.specs,
      icons: org.specs.indices.map { FolderArt.make($0, folder: org.specs[$0], theme: .original) })
    chooser.previewEngine = org
    chooser.offerAlbum = true
    let sheet = chooser.accessory()
    let action = NSButton()
    chooser.confirmButton = action
    chooser.albumOption.performClick(nil)
    let before = !action.isEnabled && chooser.loadingPhotos
    chooser.everyone()
    chooser.everyone()
    let end = Date().addingTimeInterval(8)
    while chooser.loadingPhotos, Date() < end {
      _ = RunLoop.current.run(mode: .modalPanel, before: Date().addingTimeInterval(0.05))
    }
    let samples = chooser.projected
    assertDesk(
      "all five candidates start unchecked and late preview jobs cannot approve",
      before && action.isEnabled && samples.refs.count == 5 && chooser.approved.isEmpty
        && chooser.thumbs.allSatisfy { !$0.isHidden && !$0.chosen && sheet.bounds.contains($0.frame) })
    for button in chooser.thumbs.prefix(4) { chooser.flipPhoto(button) }
    let choices = chooser.approved
    assertDesk(
      "only explicitly clicked photos are checked",
      choices.count == 4 && choices == Array(samples.refs.prefix(4)))
    let victim = choices[0]
    let victimURL = folder.appendingPathComponent(victim.child!)
    try fm.moveItem(at: victimURL, to: history.appendingPathComponent("original.jpg"))
    try fm.copyItem(at: resource("album0", "jpg"), to: victimURL)
    try fm.copyItem(at: resource("album1", "jpg"), to: folder.appendingPathComponent("IMG_new.jpg"))
    _ = try org.apply(chooser.selection)
    let allowed = LocalAlbum.load(org, approved: choices)
    assertDesk(
      "same-name replacement, new arrival and unselected fifth image cannot appear",
      allowed.refs == choices.filter { $0 != victim } && allowed.refs.count == 3)
    var stale = allowed.refs
    stale[0].digest = Data(repeating: 0, count: 32)
    assertDesk(
      "a previewed identity also requires identical bytes",
      LocalAlbum.load(org, approved: stale).refs == Array(allowed.refs.dropFirst()))
    _ = try org.undo()
    assertDesk(
      "image selection never consumes rejected originals",
      Organizer.exists(victimURL) && Organizer.exists(folder.appendingPathComponent("IMG_new.jpg")))
  }
  let desk = dest.appendingPathComponent("Upgrade")
  let state = dest.appendingPathComponent("PriorJournal")
  try mkdir(desk)
  try mkdir(state)
  try Data([1]).write(to: desk.appendingPathComponent("a.pdf"))
  let org = Organizer(desktop: desk, storage: state, specs: sampleFolders)
  _ = try org.apply(org.preview().files)
  var old = try org.saved()!
  old.schema = 2
  try JSONEncoder().encode(old).write(to: org.ledger, options: .atomic)
  try mkdir(desk.appendingPathComponent("会议论文"))
  let next = try Organizer(desktop: desk, storage: state, specs: Array(sampleFolders.prefix(3)), adaptive: true)
    .resolved()
  let scan = try next.preview()
  _ = try next.apply(scan.files)
  let updated = try next.saved()!
  assertDesk(
    "v0.7 migration adds the old directory without another folder set",
    scan.files.count == 1 && scan.folders == 1 && updated.schema == 3 && updated.directories == old.directories
      && updated.moved.count == 2)
  let restored = try next.undo()
  assertDesk("v0.7 and v0.8 share one recovery path", restored.restored == 2 && restored.retired == 4)
  let tailored = Organizer(
    desktop: desk, storage: state,
    specs: [
      FolderSpec(name: "论文", keywords: ["量子"], groups: [.documents]),
      FolderSpec(name: "我拍的", groups: [.images, .media]),
      FolderSpec(name: "课程", keywords: ["量子力学"], groups: [.other]),
    ])
  assertDesk(
    "owner names, most specific keywords, roles and fallback",
    tailored.bucket(for: "量子.mov") == 0 && tailored.bucket(for: "量子力学.pdf") == 2
      && tailored.bucket(for: "旅行照片", directory: true) == 1 && tailored.bucket(for: "notes.txt") == 0
      && tailored.bucket(for: "package.zip") == 2)
  var coversAll = true
  let roles = Category.allCases
  for mask in 0..<(1 << roles.count) {
    var counts = [Category: Int]()
    for i in roles.indices where (mask & (1 << i)) != 0 { counts[roles[i]] = i + 1 }
    let categories = Category.adaptive(counts)
    let routes = categories.flatMap { $0.groups ?? [] }
    coversAll =
      coversAll && categories.count == min(5, max(3, counts.count))
      && Set(categories.map(\.name)).count == categories.count && routes.count == roles.count
      && Set(routes) == Set(roles)
  }
  assertDesk(
    "all 512 mixes of desktop types keep unique 3–5 category labels and one route per family", coversAll)
  for name in ["20261201", "控制工程", "量子力学", "2026.04.03", "u5"] {
    let child = desk.appendingPathComponent(name)
    try mkdir(child)
    for idx in 1...3 { try Data([1]).write(to: child.appendingPathComponent("\(idx).jpg")) }
    if name == "u5" { for i in 1...4 { try Data([2]).write(to: child.appendingPathComponent("\(i).md")) } }
  }
  let probe = Organizer(
    desktop: desk, storage: state,
    specs: [
      FolderSpec(name: "文稿", keywords: ["量子"], groups: [.documents]), FolderSpec(name: "图像", groups: [.images]),
      FolderSpec(name: "项目", groups: [.projects, .other]),
    ])
  let proposed = try probe.preview()
  let byName = Dictionary(uniqueKeysWithValues: proposed.files.map { ($0.name, $0.bin) })
  assertDesk(
    "ambiguous folder suffix sample classifies dominant types, honors owner rules and keeps mixed projects",
    byName["20261201"] == 1 && byName["2026.04.03"] == 1 && byName["量子力学"] == 0 && byName["控制工程"] == 2
      && byName["u5"] == 2)
  try Data([2]).write(to: desk.appendingPathComponent("lock.pem"))
  let why = try probe.leftovers(reviewed: proposed.files, selected: [])
  assertDesk(
    "local leftover list distinguishes exclusions without exporting names",
    why.contains("已取消勾选　20261201") && why.contains("受保护或不可用　lock.pem"))
  var claimed = NativeState(
    realFolders: 3, selected: 7, moved: 7, icons: true, placed: true, remaining: 1, remainingFolders: 1,
    extraIcons: 0, expectedFolders: 3)
  assertDesk("a leftover directory prevents a false completion", !claimed.complete)
  claimed.remaining = 0
  claimed.remainingFolders = 0
  claimed.extraIcons = 1
  assertDesk("a stray Finder icon also blocks completion", !claimed.complete)
  claimed.extraIcons = 0
  assertDesk("clean measured desktop can report completion", claimed.complete)
}
