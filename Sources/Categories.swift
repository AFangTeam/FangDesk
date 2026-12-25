import Darwin
import Foundation

/// The desktop stays local. Rules use names, types and a bounded sample of file suffixes in ambiguous folders.
enum Category: String, Codable, CaseIterable {
  case media, audio, projects, images, captures, documents, admin, archives, other

  var label: String {
    switch self {
    case .media: return L10n.text("影音创作")
    case .audio: return L10n.text("声音素材")
    case .projects: return L10n.text("手头项目")
    case .images: return L10n.text("照片与作品")
    case .captures: return L10n.text("屏幕快照")
    case .documents: return L10n.text("文稿资料")
    case .admin: return L10n.text("票据合同")
    case .archives: return L10n.text("打包归档")
    case .other: return L10n.text("日常收纳")
    }
  }
  var symbol: String {
    switch self {
    case .media: return "movieclapper.fill"
    case .audio: return "waveform"
    case .projects: return "shippingbox.fill"
    case .images: return "camera.fill"
    case .captures: return "viewfinder"
    case .documents: return "book.closed.fill"
    case .admin: return "doc.text.fill"
    case .archives: return "archivebox.fill"
    case .other: return "tray.fill"
    }
  }
  static func identify(_ name: String, directory: Bool) -> Self {
    let suffix = (name as NSString).pathExtension.lowercased()
    func has(_ words: [String]) -> Bool { words.contains { name.localizedCaseInsensitiveContains($0) } }
    if has(["截图", "屏幕快照", "截屏", "screenshot", "screen shot", "screen capture", "cleanshot", "snipaste"]) {
      return .captures
    }
    if has([
      "发票", "报销", "票据", "合同", "账单", "凭证", "收据", "发薪", "invoice", "receipts", "bills", "contract", "payroll",
    ]) {
      return .admin
    }
    if directory && has(["工程", "项目", "源代码", "源码", "开发", "project", "source code", "repository"]) {
      return .projects
    }
    if !directory {
      switch suffix {
      case "mov", "m4v", "mp4", "mxf", "mkv", "avi", "braw", "fcpxml", "r3d", "mts", "webm": return .media
      case "mp3", "aac", "m4a", "wav", "aiff", "flac", "ogg", "caf": return .audio
      case "stl", "stp", "step", "obj", "3mf", "blend", "sketch", "psd", "ai", "swift", "py", "js", "tsx",
        "html", "css", "dwg", "aep", "prproj", "drp", "indd", "fig", "json", "ipynb", "rs", "go", "cpp", "ts":
        return .projects
      case "zip", "7z", "rar", "tar", "gz", "bz2", "xz": return .archives
      case "png", "jpg", "jpeg", "heic", "heif", "gif", "svg", "tif", "tiff", "webp", "avif", "dng", "cr3",
        "arw", "nef":
        return .images
      case "pages", "numbers", "key", "pdf", "txt", "doc", "docx", "xlsx", "xls", "pptx", "ppt", "rtf", "md",
        "csv", "epub", "tex", "webloc":
        return .documents
      default: break
      }
    }
    if has(["视频", "剪辑", "电影", "拍摄", "影像", "成片", "录屏", "video", "footage", "movies", "clips", "renders"]) {
      return .media
    }
    if has(["音频", "录音", "音乐", "音效", "audio", "music", "sound", "podcast"]) { return .audio }
    if has([
      "照片", "图集", "相册", "摄影", "图片", "作品", "壁纸", "插画", "旅行", "photos", "pictures", "dcim", "images", "gallery",
      "artwork", "travel",
    ]) {
      return .images
    }
    if has(["归档", "备份", "存档", "压缩", "archive", "backup"]) { return .archives }
    if has([
      "资料", "文档", "文稿", "学习", "论文", "笔记", "报告", "documents", "notes", "papers", "reports", "docs", "study",
    ]) {
      return .documents
    }
    return directory ? .projects : .other
  }

  static func adaptive(_ counts: [Self: Int]) -> [FolderSpec] {
    // Preserve small, distinct work streams. Collapse the least populated related pair first.
    let families: [([Self], String)] = [
      ([.media, .audio], L10n.text("影音创作")), ([.images, .captures], L10n.text("照片与截图")),
      ([.documents, .admin], L10n.text("文稿与票据")), ([.archives, .other], L10n.text("收纳与归档")), ([.projects], L10n.text("手头项目")),
    ]
    let used = allCases.filter { counts[$0, default: 0] > 0 }
    var bins = used.map { [$0] }
    for role: Self in [.projects, .images, .documents] where bins.count < 3 && !used.contains(role) {
      bins.append([role])
    }
    while bins.count > 5 {
      let pairs = families.map(\.0).filter { pair in pair.count == 2 && pair.allSatisfy { bins.contains([$0]) }
      }
      func weight(_ pair: [Self]) -> Int { pair.reduce(0) { $0 + counts[$1, default: 0] } }
      guard let pair = pairs.min(by: { weight($0) < weight($1) }) else { break }
      bins.removeAll { pair.contains($0[0]) }
      bins.append(pair)
    }
    var result = allCases.compactMap { role -> FolderSpec? in
      guard let group = bins.first(where: { $0.first == role }) else { return nil }
      let name = families.first(where: { $0.0 == group })?.1 ?? role.label
      return FolderSpec(name: name, symbol: role.symbol, groups: group)
    }
    // Route types that were absent at first run into the closest existing destination on later reviews.
    for role in allCases where !bins.joined().contains(role) {
      let neighbors: [Self]
      switch role {
      case .audio, .media: neighbors = [.media, .audio, .images, .projects]
      case .captures, .images: neighbors = [.images, .captures, .media, .documents]
      case .admin, .documents, .other: neighbors = [.documents, .admin, .other, .archives]
      case .projects, .archives: neighbors = [.projects, .archives, .documents, .other]
      }
      let i =
        neighbors.compactMap { key in result.firstIndex { $0.groups?.contains(key) == true } }.first ?? result
        .count - 1
      result[i].groups?.append(role)
    }
    return result
  }
}

extension Organizer {
  /// Infer a folder like "2026-12-01" only from a clear majority of first-level file extensions.
  /// No recursion, link following, file opens, content reads, retained child names or network requests.
  func category(_ url: URL, stamp: EntryStamp, budget: inout Int) -> Category {
    let name = url.lastPathComponent
    let general = Category.identify(name, directory: stamp.isFolder)
    guard stamp.isFolder, general == .projects, budget > 0,
      !["项目", "工程", "代码", "repo", "project", "source", "code", "开发"].contains(where: {
        name.localizedCaseInsensitiveContains($0)
      })
    else { return general }
    budget -= 1
    let fd = open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard fd >= 0 else { return general }
    var info = stat()
    guard fstat(fd, &info) == 0, Int64(info.st_dev) == stamp.device, UInt64(info.st_ino) == stamp.node,
      stamp.folderBirth == [info.st_birthtimespec.tv_sec, info.st_birthtimespec.tv_nsec],
      let stream = fdopendir(fd)
    else {
      close(fd)
      return general
    }
    defer { closedir(stream) }
    var votes = [Category: Int]()
    var seen = 0
    var regular = 0
    while seen < 50, let entry = readdir(stream) {
      seen += 1
      guard entry.pointee.d_type == DT_REG else { continue }
      let n = Int(entry.pointee.d_namlen)
      let ext: String = withUnsafeBytes(of: entry.pointee.d_name) { raw in
        let bytes = raw.prefix(n)
        guard bytes.first != 46, let dot = bytes.lastIndex(of: 46) else { return "" }
        return String(decoding: bytes.suffix(from: dot + 1), as: UTF8.self)
      }
      guard !ext.isEmpty else { continue }
      let type = Category.identify("sample." + ext, directory: false)
      regular += 1
      votes[type, default: 0] += 1
    }
    guard let top = votes.max(by: { $0.value < $1.value }), top.key != .other, top.value >= 2,
      top.value * 3 >= regular * 2
    else { return general }
    return top.key
  }
  func suggested() throws -> [FolderSpec] {
    var counts = [Category: Int]()
    var budget = 48
    for url in try remaining().sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
      if let stamp = candidate(url) { counts[category(url, stamp: stamp, budget: &budget), default: 0] += 1 }
    }
    var result = Category.adaptive(counts)
    // The agent supplies a private vocabulary without needing a list of the viewer's files.
    for i in result.indices {
      guard let group = result[i].groups, let primary = group.first else { continue }
      let main = group.max { counts[$0, default: 0] < counts[$1, default: 0] } ?? primary
      guard let name = categoryNames[main.rawValue] ?? categoryNames[primary.rawValue],
        !result.indices.contains(where: { $0 != i && result[$0].name.lowercased() == name.lowercased() })
      else { continue }
      result[i].name = name
    }
    return result
  }

  func bucket(for name: String, directory: Bool = false, hint: Category? = nil) -> Int {
    let suffix = (name as NSString).pathExtension.lowercased()
    let rule = specs.enumerated().flatMap { (i, spec) in
      (spec.keywords ?? []).filter { name.localizedCaseInsensitiveContains($0) }.map {
        (bin: i, length: $0.count)
      }
    }.max { a, b in a.length < b.length }
    if let rule { return rule.bin }
    if !directory, let i = specs.firstIndex(where: { $0.extensions?.contains(suffix) == true }) { return i }
    let type = hint ?? Category.identify(name, directory: directory)
    if let i = specs.firstIndex(where: { $0.groups?.contains(type) == true }) { return i }
    if let i = specs.firstIndex(where: { $0.groups?.contains(.other) == true }) { return i }
    // Preserve old four-bin projects with no metadata. Three bins combine media with photos.
    switch type {
    case .media, .audio: return 0
    case .projects, .archives: return 1
    case .images, .captures: return specs.count == 3 ? 0 : 2
    case .admin, .documents: return min(3, specs.count - 1)
    case .other: return specs.count - 1
    }
  }
}
