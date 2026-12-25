import Cocoa
import ImageIO
import UniformTypeIdentifiers

enum AlbumError: Error { case bad, count, unreadable }
struct Replacement: Codable {
  var slots = [Data?](repeating: nil, count: 5)
  var previous: [Data?]?
  var before = 0
}
enum Importer {
  static func decode(_ source: CGImageSource?) throws -> Data {
    guard let source, CGImageSourceGetCount(source) > 0,
      let img = CGImageSourceCreateThumbnailAtIndex(
        source, 0,
        [
          kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 1600,
          kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    else { throw AlbumError.bad }
    let rep = NSBitmapImageRep(cgImage: img)
    guard
      let bytes = rep.representation(using: rep.hasAlpha ? .png : .jpeg, properties: [.compressionFactor: 0.95])
    else { throw AlbumError.bad }
    return bytes
  }
  static func file(_ url: URL) throws -> Data {
    guard url.isFileURL else { throw AlbumError.bad }
    return try decode(CGImageSourceCreateWithURL(url as CFURL, nil))
  }
}
final class Picture: NSView {
  override var isFlipped: Bool { true }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  static let types: [NSPasteboard.PasteboardType] = [
    .fileURL, .png, .tiff, .init("public.jpeg"), .init("public.heic"), .init("public.webp"),
  ]
  private(set) var library = [NSImage]()
  static let promised = NSFilePromiseReceiver.readableDraggedTypes.map { NSPasteboard.PasteboardType($0) }
  var transfers = [NSFilePromiseReceiver]()
  var transferID: UUID?
  var arrivals = [Int: [Data]]()
  var manuallySet = [NSImage?](repeating: nil, count: 5)
  var page = 4
  var album = Replacement()
  var location: URL!
  var over = false, highlight = false, busy = false, broken = false
  var notice = ""
  var timer: Timer?
  var interaction: NSTrackingArea?
  var picker: NSOpenPanel?
  var changed: (() -> Void)?
  var previousPage: Int?
  var compact: Bool { (window?.frame.width ?? 344) < 250 }
  var dotsX: Double { compact ? 124 : 252 }
  var dotStep: Double { compact ? 24 : 16 }
  var dotsY: Double { compact ? 307 : bounds.height - 26 }

  override init(frame b: Box) {
    super.init(frame: b)
    registerForDraggedTypes(Self.types + Self.promised)
    setAccessibilityLabel(L10n.text("作品相册，拖入照片替换，双击选择照片"))
    toolTip = L10n.text("拖入图片替换本页，双击选照片，点左右两侧翻页")
  }
  required init?(coder: NSCoder) { fatalError() }
  func load(_ url: URL) {
    location = url
    if FileManager.default.fileExists(atPath: url.path) {
      do {
        let a = try PropertyListDecoder().decode(Replacement.self, from: Data(contentsOf: url))
        guard a.slots.count == 5, (a.previous?.count ?? 5) == 5, (0..<5).contains(a.before) else {
          throw AlbumError.bad
        }
        album = a
      } catch {
        broken = true
        flash(L10n.text("相册读取失败，已保留原文件"))
      }
    }
    refresh()
  }
  func setLibrary(_ data: [Data]) {
    library = data.prefix(5).compactMap { NSImage(data: $0) }
    refresh()
  }
  var themedPictures: [NSImage] { Looks.style(.picture)?.pictures ?? [] }
  var baseImages: [NSImage] { themedPictures.isEmpty ? library : themedPictures }
  var indices: [Int] {
    let count = baseImages.count
    return (0..<5).filter { manuallySet[$0] != nil || $0 < count }
  }
  var hasContent: Bool { !indices.isEmpty }
  var sourceKind: String {
    if manuallySet.contains(where: { $0 != nil }) { return "manual" }
    return !themedPictures.isEmpty ? "theme" : library.isEmpty ? "none" : "desktop"
  }
  func refresh() {
    manuallySet = album.slots.map { $0.flatMap { NSImage(data: $0) } }
    if !indices.contains(page) { page = indices.first ?? 0 }
    needsDisplay = true
  }
  func save(_ state: Replacement, to dest: Int, _ message: String) {
    guard !broken else {
      flash(L10n.text("相册只读，原文件已保留"))
      return
    }
    do {
      try FileManager.default.createDirectory(
        at: location.deletingLastPathComponent(), withIntermediateDirectories: true,
        attributes: [.posixPermissions: 0o700])
      let encoder = PropertyListEncoder()
      encoder.outputFormat = .binary
      try encoder.encode(state).write(to: location, options: .atomic)
      album = state
      page = dest
      refresh()
      changed?()
      flash(message)
    } catch { flash(L10n.text("未能保存，已保留原照片")) }
  }
  func replace(_ entries: [Data], at start: Int) {
    guard (1...5).contains(entries.count) else {
      flash(L10n.text("一次可选 1–5 张"))
      return
    }
    var next = album
    next.previous = album.slots
    next.before = start
    for (delta, d) in entries.enumerated() { next.slots[(start + delta) % 5] = d }
    save(next, to: start, L10n.text("已更换 %1$@ 张 · 右键可撤销", String(describing: entries.count)))
  }
  func undo() {
    guard !busy, let p = album.previous else { return }
    var next = album
    next.slots = p
    next.previous = nil
    save(next, to: album.before, L10n.text("已撤销更换"))
  }
  func reset(_ all: Bool = false) {
    guard !busy else { return }
    var next = album
    next.before = page
    next.previous = album.slots
    if all { next.slots = Array(repeating: nil, count: 5) } else { next.slots[page] = nil }
    save(next, to: page, L10n.text("已恢复原图"))
  }
  func ingest(_ files: [URL], blob: Data? = nil, at dest: Int? = nil) {
    guard !busy, !broken else { return }
    guard files.count <= 5 else {
      flash(L10n.text("最多一次更换 5 张"))
      return
    }
    let start = dest ?? page
    busy = true
    needsDisplay = true
    Task { @MainActor in
      defer {
        self.busy = false
        self.needsDisplay = true
      }
      do {
        let data = try await Task.detached(priority: .userInitiated) { () throws -> [Data] in
          if let blob { return [try Importer.decode(CGImageSourceCreateWithData(blob as CFData, nil))] }
          return try files.map { try Importer.file($0) }
        }.value
        self.replace(data, at: start)
      } catch { self.flash(L10n.text("无法打开图片，原照片未变")) }
    }
  }
  func pick() {
    guard !busy else { return }
    if let p = picker {
      p.makeKeyAndOrderFront(nil)
      return
    }
    let p = NSOpenPanel()
    picker = p
    let target = page
    p.allowedContentTypes = [.image]
    p.canChooseDirectories = false
    p.canChooseFiles = true
    p.allowsMultipleSelection = true
    p.title = L10n.text("更换照片")
    p.prompt = L10n.text("更换")
    p.message = L10n.text("从第 %1$@ 张开始，最多选 5 张。到末尾后从第一张继续。", String(describing: target+1))
    NSApp.activate(ignoringOtherApps: true)
    p.begin { [weak self] res in
      self?.picker = nil
      if res == .OK { self?.ingest(p.urls, at: target) }
    }
  }
  func flash(_ value: String) {
    timer?.invalidate()
    notice = value
    needsDisplay = true
    timer = Timer.scheduledTimer(withTimeInterval: 2.4, repeats: false) { [weak self] _ in
      Task { @MainActor in
        self?.notice = ""
        self?.needsDisplay = true
      }
    }
  }
  func step(_ n: Int) {
    guard !busy else { return }
    let available = indices
    guard available.count > 1 else { return }
    let start = available.firstIndex(of: page) ?? 0
    page = available[(start + (n % available.count) + available.count) % available.count]
    changed?()
    needsDisplay = true
  }
  func promisedPhotos(_ sources: [NSFilePromiseReceiver]) -> Bool {
    guard !busy, !sources.isEmpty else { return false }
    let expected = sources.map { max(1, $0.fileTypes.count) }
    let count = expected.reduce(0, +)
    guard count <= 5 else {
      flash(L10n.text("最多一次更换 5 张"))
      return false
    }
    let transfer = UUID()
    let position = page
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(
      "Sunrise-" + transfer.uuidString, isDirectory: true)
    do {
      try FileManager.default.createDirectory(
        at: tmp, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
    } catch {
      flash(L10n.text("无法接收照片"))
      return false
    }
    let queue = OperationQueue()
    queue.maxConcurrentOperationCount = 1
    transfers = sources
    transferID = transfer
    arrivals = [:]
    busy = true
    needsDisplay = true
    func finish(_ valid: Bool) {
      guard self.transferID == transfer else { return }
      self.transferID = nil
      self.busy = false
      self.transfers = []
      let data = sources.indices.flatMap { self.arrivals[$0] ?? [] }
      self.arrivals = [:]
      try? FileManager.default.removeItem(at: tmp)
      if valid && data.count == count { self.replace(data, at: position) } else { self.flash(L10n.text("未能接收，原照片未变")) }
    }
    for (i, src) in sources.enumerated() {
      src.receivePromisedFiles(atDestination: tmp, options: [:], operationQueue: queue) { url, error in
        let bytes =
          error == nil
            && url.resolvingSymlinksInPath().deletingLastPathComponent().standardizedFileURL.path
              == tmp.resolvingSymlinksInPath().standardizedFileURL.path
          ? try? Importer.file(url) : nil
        DispatchQueue.main.async {
          guard self.transferID == transfer else { return }
          guard let bytes else {
            finish(false)
            return
          }
          self.arrivals[i, default: []].append(bytes)
          if sources.indices.allSatisfy({ self.arrivals[$0]?.count == expected[$0] }) { finish(true) }
        }
      }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 60) { finish(false) }
    return true
  }
  func accept(_ board: NSPasteboard) -> Bool {
    guard !busy, !broken else { return false }
    let files =
      (board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
    if !files.isEmpty && files.allSatisfy({ FileManager.default.fileExists(atPath: $0.path) }) {
      ingest(files)
      return files.count <= 5
    }
    if board.availableType(from: Self.promised) != nil,
      let sources = board.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver],
      !sources.isEmpty
    {
      return promisedPhotos(sources)
    }
    if let t = board.availableType(from: Array(Self.types.dropFirst())), let data = board.data(forType: t) {
      ingest([], blob: data)
      return true
    }
    flash(L10n.text("请拖入图片文件"))
    return false
  }
  override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
    guard !busy, !broken, picker == nil,
      sender.draggingPasteboard.availableType(from: Self.types + Self.promised) != nil
    else { return [] }
    highlight = true
    needsDisplay = true
    return .copy
  }
  override func draggingExited(_ sender: NSDraggingInfo?) {
    highlight = false
    needsDisplay = true
  }
  override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { !busy && !broken }
  override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
    highlight = false
    over = false
    needsDisplay = true
    return accept(sender.draggingPasteboard)
  }
  override func draggingEnded(_ sender: NSDraggingInfo) {
    highlight = false
    needsDisplay = true
  }
  override func updateTrackingAreas() {
    if let a = interaction { removeTrackingArea(a) }
    let a = NSTrackingArea(
      rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited], owner: self, userInfo: nil)
    interaction = a
    addTrackingArea(a)
    super.updateTrackingAreas()
  }
  override func mouseEntered(with e: NSEvent) {
    over = true
    needsDisplay = true
  }
  override func mouseExited(with e: NSEvent) {
    over = false
    needsDisplay = true
  }
  override func mouseDown(with e: NSEvent) {
    let p = convert(e.locationInWindow, from: nil)
    if p.y < 66 && p.x > 274 {
      pick()
      return
    }
    let pages = indices
    if pages.isEmpty {
      pick()
      return
    }
    let first = dotsX + dotStep * Double(5 - pages.count)
    if pages.count > 1 && abs(p.y - dotsY) < 23 && p.x > first - dotStep && p.x < dotsX + dotStep * 5 {
      let index = max(0, min(pages.count - 1, Int(((p.x - first) / dotStep).rounded())))
      step(index - (pages.firstIndex(of: page) ?? 0))
      return
    }
    if e.clickCount == 2 {
      if let i = previousPage, let next = pages.firstIndex(of: i), let now = pages.firstIndex(of: page) {
        step(next - now)
      }
      pick()
      return
    }
    previousPage = page
    if p.x < 112 { step(-1) } else if p.x > 232 { step(1) }
  }
  override func draw(_ r: Box) {
    let skin = Looks.style(.picture)
    let pages = indices
    guard let active = pages.contains(page) ? page : pages.first else {
      let paper = DeskTheme.current.paper
      wash(bounds, color(paper[0]), color(paper[1]))
      glyph("photo.badge.plus", bounds.midX, bounds.midY - 14, 29, color(DeskTheme.current.accent))
      label(
        L10n.text("添加我的照片"), bounds.midX, bounds.midY + 24, compact ? 24 : 16, color(DeskTheme.current.foreground),
        .medium, 0.5)
      return
    }
    let list = baseImages
    let im = manuallySet[active] ?? list[active]
    let s = im.size
    let ratio = bounds.width / bounds.height
    let d = min(s.width / ratio, s.height)
    fill(bounds, color(0x292631), 0)
    if let skin {
      wash(bounds, skin.paper[0], skin.paper[1])
      skin.drawImage(im, in: bounds, fraction: skin.spec.opacity ?? 1)
    } else {
      im.draw(
        in: bounds, from: Box(x: (s.width - d * ratio) / 2, y: (s.height - d) / 2, width: d * ratio, height: d),
        operation: .sourceOver, fraction: 1, respectFlipped: true,
        hints: [.interpolation: NSImageInterpolation.high.rawValue])
    }
    wash(Box(x: 0, y: bounds.height - 102, width: 344, height: 102), color(0x150F17, 0), color(0x150F17, 0.60))
    if !compact {
      label(
        manuallySet[active] != nil ? L10n.text("我的照片") : themedPictures.isEmpty ? L10n.text("我的作品") : L10n.text("我的收藏"), 20, dotsY, 15, white,
        .semibold)
    }
    let w: Double = compact ? 11 : 7
    for (i, index) in pages.enumerated() where pages.count > 1 {
      fill(
        Box(x: dotsX + Double(5 - pages.count + i) * dotStep - w / 2, y: dotsY - w / 2, width: w, height: w),
        index == active ? skin?.accent ?? .white : color(0xffffff, 0.50), w / 2)
    }
    if over && !highlight {
      let e: Double = compact ? 45 : 32
      let a: Double = compact ? 26 : 17
      for (x, y, icon) in [
        (e, Double(bounds.midY), "chevron.left"), (344 - e, Double(bounds.midY), "chevron.right"),
        (344 - e, e, "photo.badge.plus"),
      ] {
        fill(Box(x: x - a, y: y - a, width: 2 * a, height: 2 * a), color(0x15151d, 0.52), a)
        glyph(icon, x, y, compact ? 23 : 15, white)
      }
    }
    if highlight || busy {
      fill(bounds, color(0x0c1120, 0.56), 0)
      let outline = NSBezierPath(roundedRect: bounds.insetBy(dx: 7, dy: 7), xRadius: 19, yRadius: 19)
      outline.lineWidth = 2.5
      cream.setStroke()
      outline.stroke()
      glyph("photo.badge.plus", 172, bounds.midY - 19, 28, cream)
      label(busy ? L10n.text("正在保存") : L10n.text("松手更换这张照片"), 172, bounds.midY + 19, compact ? 24 : 17, white, .semibold, 0.5)
    } else if !notice.isEmpty {
      capsule(
        notice, 24, compact ? 85 : 18, 296, compact ? 46 : 32, compact ? 21 : 14, color(0x131220, 0.79), white)
    }
  }
}
