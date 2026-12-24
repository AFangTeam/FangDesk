import AppKit

/// All file-system fixtures live under the per-run directory. No Finder or wallpaper writes.
@MainActor func checkNativeDesktop(_ dest: URL) throws {
  let fm = FileManager.default
  let desk = dest.appendingPathComponent("OnlyFixtures")
  let store = dest.appendingPathComponent("Journal")
  let preexisting = desk.appendingPathComponent(sampleFolders[0].name)
  for dir in [desk, store, preexisting] { try fm.createDirectory(at: dir, withIntermediateDirectories: false) }
  let protected = preexisting.appendingPathComponent("already-here.pdf")
  try Data([8]).write(to: protected)
  let oldID = EntryStamp(protected)
  let raw = Organizer(desktop: desk, storage: store, specs: sampleFolders)
  let org = try raw.resolved()
  assertDesk("new folder names never adopt existing content", org.specs[0].name == sampleFolders[0].name + " 2")
  let files = ["入门.mov", "工坊.zip", "清单.jpeg", "文稿.pdf", "分镜.psd", "镜头.braw"]
  for n in files { try Data(n.utf8).write(to: desk.appendingPathComponent(n)) }
  let link = desk.appendingPathComponent("other-name.pdf")
  try fm.linkItem(at: protected, to: link)
  let list = try org.preview()
  assertDesk(
    "hard links excluded",
    list.files.count == 7 && list.folders == 1 && list.files.allSatisfy { $0.name != "other-name.pdf" })
  let ui = FolderReview(
    list: list, spec: org.specs,
    icons: org.specs.indices.map { FolderArt.make($0, folder: org.specs[$0], theme: .original) })
  let preview = ui.accessory()
  assertDesk(
    "whole folders and files offered together for local approval",
    ui.selection.count == 7 && ui.selection.filter(\.projectSource).count == 2
      && ui.selection.filter(\.isFolder).count == 1)
  assertDesk("review has a destination column", ui.table.numberOfColumns == 2 && ui.table.numberOfRows == 7)
  let chosen = ui.selection.filter { !$0.isFolder && !$0.projectSource }
  ui.excludeAssets()
  assertDesk(
    "one click keeps potential project media in place",
    ui.selection.map(\.name).sorted() == ["工坊.zip", "文稿.pdf"].sorted() && !Organizer.exists(org.ledger))
  let alert = NSAlert()
  alert.messageText = "整理到桌面的四个访达文件夹"
  alert.accessoryView = preview
  alert.layout()
  assertDesk("review fits a small Mac display", alert.window.frame.height <= 600 && ui.table.frame.width > 390)
  let positions = Dictionary(
    uniqueKeysWithValues: chosen.enumerated().map {
      ($0.element.name, DesktopPoint(Pt(x: 214 + 120 * $0.offset, y: 70)))
    })
  let count = try org.apply(chosen, positions: positions)
  let seen = try org.saved()!
  assertDesk(
    "real files reside in four owned directories",
    count == 4 && seen.directories.count == 4
      && chosen.allSatisfy {
        EntryStamp(org.folders[$0.bin].appendingPathComponent($0.name)) == $0.stamp
          && !Organizer.exists(desk.appendingPathComponent($0.name))
      })
  let changed = Organizer(desktop: desk, storage: store, specs: Array(sampleFolders.reversed()))
  let reopened = try changed.resolved()
  assertDesk("switching a visual profile preserves original restore bins", reopened.specs == org.specs)
  let newFile = org.folders[3].appendingPathComponent(".notes")
  try Data([9]).write(to: newFile)
  let back = try reopened.undo()
  assertDesk(
    "empty folders leave, own additions stay",
    back.restored == 4 && back.retired == 3
      && back.foldersLeft == 1 && back.details.count == 1 && (try? Data(contentsOf: newFile)) == Data([9]))
  assertDesk(
    "same bytes and identity after relaunch",
    chosen.allSatisfy {
      let url = desk.appendingPathComponent($0.name)
      return EntryStamp(url) == $0.stamp && (try? Data(contentsOf: url)) == Data($0.name.utf8)
    })
  assertDesk(
    "per-file coordinates preserved for eligible originals",
    back.originals == positions && back.eligibleNames(on: desk).count == 4)
  let editing = desk.appendingPathComponent(chosen[0].name)
  try Data([4]).write(to: editing)
  assertDesk("position restore ignores replacements", back.eligibleNames(on: desk).count == 3)
  try fm.moveItem(at: newFile, to: store.appendingPathComponent("own-notes"))
  let done = try reopened.undo()
  assertDesk(
    "partial recovery can finish without a second file move",
    done.restored == 0 && done.retired == 1 && done.foldersLeft == 0 && !Organizer.exists(org.ledger))
  assertDesk(
    "preexisting folder remains untouched",
    EntryStamp(preexisting, directory: true) != nil
      && (try? Data(contentsOf: protected)) == Data([8]) && oldID != nil)
  let next = try raw.resolved()
  let file = try next.preview().files.first(where: { $0.name == "文稿.pdf" })!
  _ = try next.apply([], positions: [:])
  var log = try next.saved()!
  log.pending = file
  log.positions[file.name] = DesktopPoint(Pt(x: 640, y: 208))
  try next.save(log)
  let moved = try next.move(file, log, reverse: false)
  let interrupted = try changed.resolved().undo()
  assertDesk(
    "recovery after interrupt between rename and acknowledgement",
    moved && interrupted.restored == 1 && interrupted.retired == 4 && !Organizer.exists(next.ledger))
  let intact = try next.apply([file])
  let collision = desk.appendingPathComponent(file.name)
  try Data([0, 1, 0]).write(to: collision)
  let conflicts = try next.undo()
  assertDesk(
    "same-name destination remains on both sides with a local explanation",
    intact == 1
      && conflicts.left == 1 && conflicts.details.first?.contains(file.name) == true
      && (try? Data(contentsOf: collision)) == Data([0, 1, 0])
      && EntryStamp(next.folders[file.bin].appendingPathComponent(file.name)) == file.stamp)
  try fm.moveItem(at: collision, to: store.appendingPathComponent("keep-both"))
  let retry = try next.undo()
  assertDesk("undo retry preserves both files", retry.restored == 1 && retry.foldersLeft == 0)
  let aliasPlan = DeskPlan(
    version: 2, mode: .classic, wallpaper: .keep, chapters: [.folders],
    folders: [FolderSpec(name: "旧入口", shortcut: "downloads")] + Array(sampleFolders.dropFirst()),
    organize: .review)
  assertDesk("a shortcut cannot masquerade as a managed directory", (try? aliasPlan.validate()) == nil)
  for w in [1280, 1512, 1920, 2560] {
    for icon in [32, 64, 112, 128] {
      for side in [false, true] {
        let size = CGSize(width: w, height: w * 10 / 16)
        let g = Guides(screen: size, safe: Box(origin: .zero, size: size).insetBy(dx: 12, dy: 62))
        let metric = FinderMetrics(icon: CGFloat(icon), rightLabel: side)
        let points = g.folderLine(avoiding: [], finder: metric)
        let rects = points.map(metric.box)
        let whole = rects.reduce(Box.null) { $0.union($1) }
        assertDesk(
          "fitted native icons \(w) / \(icon) / \(side)",
          points.count == 4
            && abs(whole.midX - size.width / 2) <= 0.5
            && rects.enumerated().allSatisfy { i, box in
              g.safe.contains(box) && Place.fits(box, Array(rects.prefix(i)), 7)
            })
      }
    }
  }
  let anchors = Guides.current.anchors
  let names = sampleFolders.map(\.name)
  var report = FinderFrames(measured: true)
  for (i, name) in names.enumerated() { report.positions[name] = DesktopPoint(anchors[i]) }
  assertDesk("four measured positions required", report.accepts(names, at: anchors))
  report.positions[names[1]] = DesktopPoint(anchors[0])
  assertDesk("auto-sorted positions do not pass", !report.accepts(names, at: anchors))
  try checkPictureJournal(dest)
  try personalDesktop(dest)
}

@MainActor private func checkPictureJournal(_ dest: URL) throws {
  let fm = FileManager.default
  let dir = dest.appendingPathComponent("FakeDisplay")
  try fm.createDirectory(at: dir, withIntermediateDirectories: false)
  let original = dir.appendingPathComponent("stand-in.jpg")
  let raw = try Data(contentsOf: resource("album0", "jpg"))
  try raw.write(to: original)
  let a = resource("album2", "jpg")
  let b = resource("album3", "jpg")
  let color = NSColor(calibratedRed: 65.0 / 255, green: 105.0 / 255, blue: 170.0 / 255, alpha: 1)
  let base = PictureState(
    file: original, screen: 8, scaling: 3, clip: true, fill: PictureState.components(color))
  let copy = try JSONDecoder().decode(PictureState.self, from: JSONEncoder().encode(base))
  assertDesk("calibrated color round trip", copy.background?.isEqual(color) == true && base.sameOptions(copy))
  var current = base
  var writes = 0
  var failing = false
  let system = SystemPicture(
    current: { current },
    write: {
      if failing { throw SetupIssue("mock refused") }
      writes += 1
      current = $0
    })
  let picture = PictureChange(storage: dir, system: system)
  try picture.apply(a)
  let target = current
  assertDesk(
    "managed picture is independent of the bundle",
    picture.installed() && picture.matches(a)
      && writes == 1 && !target.sameFile(a) && target.file.path.hasPrefix(dir.path + "/"))
  try picture.apply(a)
  assertDesk("identical request is a no-op", writes == 1)
  try picture.apply(b)
  let second = current
  current = PictureState(file: original, screen: 7)
  assertDesk("different display blocks restoration", (try? picture.restore()) == nil && writes == 2)
  current = PictureState(file: a, screen: 8)
  assertDesk(
    "manual choice always wins",
    (try? picture.restore()) == nil && (try? picture.apply(b)) == nil && writes == 2)
  current = second
  let restored = try PictureChange(storage: dir, system: system).restore()
  assertDesk(
    "relaunch returns first photo and options",
    restored && writes == 3 && current == base
      && !Organizer.exists(picture.ledger))
  failing = true
  assertDesk(
    "failed system write does not claim success",
    (try? picture.apply(a)) == nil && !Organizer.exists(picture.ledger) && current == base)
  failing = false
  try picture.apply(a)
  try Data([12, 10]).write(to: original)
  let restoredBackup = try picture.restore()
  assertDesk(
    "verified local original covers a missing or changed source",
    restoredBackup && current.sameOptions(base)
      && !current.sameFile(original) && (try? Data(contentsOf: current.file)) == raw)
  current = base
  let before = writes
  assertDesk("unreadable original blocks change", (try? picture.apply(a)) == nil && writes == before)
  let invalid = dir.appendingPathComponent("original-link.jpg")
  try fm.createSymbolicLink(at: invalid, withDestinationURL: a)
  current = PictureState(file: invalid, screen: 8)
  assertDesk("no restore trust through a symlink", (try? picture.apply(a)) == nil && writes == before)
}
