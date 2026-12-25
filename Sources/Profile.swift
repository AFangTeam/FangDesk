import AppKit
import Foundation

enum Route: String, Codable { case classic, create, gift }
enum WallpaperChoice: String, Codable { case mountain, keep, image }
enum Motif: String, Codable, CaseIterable {
  case auto, sun, moon, constellation, ripple, arc, glint, flight, planet, sprig, sail
  case aurora, meteor, fireflies, mistbow, tide, petals, trace, ink
  // Decode historical profiles so their actions and wishes survive. These objects never render.
  case drawing, kite, lantern
  static let publicSet: [Motif] = [
    .auto, .sun, .moon, .constellation, .ripple, .arc, .glint, .flight, .planet, .sprig, .sail,
    .aurora, .meteor, .fireflies, .mistbow, .tide, .petals, .trace, .ink,
  ]
  var name: String {
    switch self {
    case .auto, .kite, .lantern: return L10n.text("跟随壁纸")
    case .sun: return L10n.text("落日")
    case .moon: return L10n.text("弦月")
    case .constellation: return L10n.text("疏星")
    case .ripple: return L10n.text("涟漪")
    case .arc: return L10n.text("弧光")
    case .glint: return L10n.text("微光")
    case .flight: return L10n.text("归鸟")
    case .planet: return L10n.text("星环")
    case .sprig: return L10n.text("新芽")
    case .sail: return L10n.text("远帆")
    case .aurora: return L10n.text("极光")
    case .meteor: return L10n.text("流星")
    case .fireflies: return L10n.text("林间萤火")
    case .mistbow: return L10n.text("雾虹")
    case .tide: return L10n.text("浮光")
    case .petals: return L10n.text("花信")
    case .trace: return L10n.text("手绘星迹")
    case .ink: return L10n.text("剪影")
    case .drawing: return L10n.text("个人线稿")
    }
  }
}

struct SetupIssue: LocalizedError {
  let reason: String
  init(_ reason: String) { self.reason = reason }
  var errorDescription: String? { reason }
}

struct DeskPlan: Codable {
  let version: Int
  let mode: Route
  var wallpaper: WallpaperChoice
  var motif: Motif?
  var skyLines: [[[Double]]]?
  var message: String?
  var words: [String]?
  var colors: [String]?
  var drawing: [[[Double]]]?
  var goals: [Goal]?
  var minutes: Int?
  var placement: [Double]?
  var caption: String?

  var chapters: [Chapter]?
  var folders: [FolderSpec]?
  var autoFolders: Bool?
  var categoryNames: [String: String]?
  var organize: FolderChoice?
  var tools: [String]?
  var fill: [String]?
  var habit: String?
  var milestone: Milestone?
  var cards: [CardSpec]?
  var action: SkyAction?
  var target: String?
  var rehearse: Bool?
  var workspace: WorkspaceChoice?
  var layout: LayoutSpec?
  var destination: WorkspaceChoice { workspace ?? .merge }
  func validate() throws {
    func valid(_ word: String, _ limit: Int) -> Bool {
      !word.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && word.count <= limit
        && word.rangeOfCharacter(from: .controlCharacters) == nil
    }
    guard [1, 2].contains(version) else { throw SetupIssue(L10n.text("配置版本不匹配，请让 Agent 读取当前安装说明。")) }
    if needsLetter {
      guard let words, words.count == 4, let message, valid(message, 28) else {
        throw SetupIssue(L10n.text("新年惊喜需要四个关键词和一条专属寄语。"))
      }
    }
    if let message, !valid(message, 28) { throw SetupIssue(L10n.text("寄语长度为 1–28 个字符。")) }
    if let caption, !valid(caption, 16) { throw SetupIssue(L10n.text("元素名称长度为 1–16 个字符。")) }
    if let words, words.count != 4 || !words.allSatisfy({ valid($0, 4) }) {
      throw SetupIssue(L10n.text("请写四个关键词，每个最多四字。"))
    }
    if let colors,
      colors.count != 2
        || !colors.allSatisfy({ $0.range(of: "^#[0-9a-fA-F]{6}$", options: .regularExpression) != nil })
    {
      throw SetupIssue(L10n.text("配色需要两种 #RRGGBB 颜色。"))
    }
    if let goals,
      goals.count != 3
        || !goals.allSatisfy({
          valid($0.title, 20) && (1...99999).contains($0.target) && (0...$0.target).contains($0.count)
        })
    {
      throw SetupIssue(L10n.text("需要三项有效目标，请检查目标值和完成数。"))
    }
    if let minutes, ![5, 15, 25, 45, 60, 90].contains(minutes) { throw SetupIssue(L10n.text("专注时长无效。")) }
    if let skyLines {
      guard version == 2 && showSky && SkyField.valid(skyLines) else {
        throw SetupIssue(L10n.text("请检查壁纸星迹的点数、坐标和章节。"))
      }
    }
    try validateDesign()
    if let placement,
      placement.count != 2 || !(0.33...0.67).contains(placement[0]) || !(0.30...0.48).contains(placement[1])
    {
      throw SetupIssue(L10n.text("请将元素放在屏幕中间偏上。"))
    }
    if motif == .drawing || drawing != nil {
      guard motif == .drawing, let drawing, (1...16).contains(drawing.count),
        drawing.allSatisfy({
          (2...60).contains($0.count)
            && $0.allSatisfy({
              $0.count == 2 && $0.allSatisfy { (0...100).contains($0) }
            })
        })
      else { throw SetupIssue(L10n.text("请检查图案的折线与坐标。")) }
    }
  }
}

enum FD {
  static let home = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/FangDesk/Series7", isDirectory: true)
  static var active: Profile?
  static var directory: URL { active?.folder ?? home }
  static var widgets: URL { directory.appendingPathComponent("Widgets", isDirectory: true) }
  static var version: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
  }

  static func read(_ url: URL, maxBytes: Int) throws -> Data {
    let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey, .isSymbolicLinkKey])
    guard values.isRegularFile == true, values.isSymbolicLink != true,
      (values.fileSize ?? Int.max) <= maxBytes
    else { throw SetupIssue(L10n.text("文件过大或类型无效。")) }
    let data = try Data(contentsOf: url)
    guard data.count <= maxBytes else { throw SetupIssue(L10n.text("超过文件大小限制。")) }
    return data
  }
  static func isFolder(_ url: URL) -> Bool {
    guard let meta = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else {
      return false
    }
    return meta.isDirectory == true && meta.isSymbolicLink != true
  }
  static func write(_ json: [String: Any], to url: URL) throws {
    try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys, .prettyPrinted])
      .write(to: url, options: .atomic)
  }
}

struct Profile {
  let id: String
  let folder: URL
  let plan: DeskPlan
  var suite: String { "com.afangteam.FangDesk.series7.profile." + id }
  static func load(home: URL = FD.home) throws -> Profile {
    let profiles = home.appendingPathComponent("Profiles")
    guard FD.isFolder(home), FD.isFolder(profiles),
      let data = try? FD.read(home.appendingPathComponent("Current"), maxBytes: 80),
      let id = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
      UUID(uuidString: id)?.uuidString == id.uppercased()
    else {
      throw SetupIssue(L10n.text("请让你的 Agent 参考 GitHub 上的 AFangTeam/FangDesk2027 配置桌面。"))
    }
    let folder = profiles.appendingPathComponent(id)
    guard FD.isFolder(folder), FD.isFolder(folder.appendingPathComponent("Widgets")) else {
      throw SetupIssue(L10n.text("配置目录无效。"))
    }
    let payload = try FD.read(folder.appendingPathComponent("setup.json"), maxBytes: 65536)
    let plan = try JSONDecoder().decode(DeskPlan.self, from: payload)
    try plan.validate()
    if let raw = try JSONSerialization.jsonObject(with: payload) as? [String: Any], let spec = raw["layout"] {
      guard let object = spec as? [String: Any] else { throw SetupIssue(L10n.text("排版格式不正确。")) }
      _ = try LayoutSpec.parse(JSONSerialization.data(withJSONObject: object), for: plan)
    }
    if plan.wallpaper == .image {
      _ = try Looks.readImage(folder.appendingPathComponent("Wallpaper.image"))
    }
    let html = try cards(in: folder.appendingPathComponent("Widgets"))
    if plan.version == 1 && plan.mode == .create && html.isEmpty { throw SetupIssue(L10n.text("请让 Agent 先生成至少一张原创卡片。")) }
    guard html.count <= 8 else { throw SetupIssue(L10n.text("最多 8 张 HTML 卡片。")) }
    if plan.version == 2 {
      guard Set(html.map { $0.lastPathComponent }) == Set((plan.cards ?? []).map { $0.file }) else {
        throw SetupIssue(L10n.text("组件清单与 Widgets 中的文件不一致。"))
      }
    }
    return Profile(id: id, folder: folder, plan: plan)
  }
  static func cards(in directory: URL) throws -> [URL] {
    guard FD.isFolder(directory) else { throw SetupIssue(L10n.text("自定义组件目录不可用。")) }
    return try FileManager.default.contentsOfDirectory(
      at: directory, includingPropertiesForKeys: nil,
      options: .skipsHiddenFiles
    ).filter { $0.pathExtension.lowercased() == "html" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
  }
  func revertPointer() throws {
    let profiles = folder.deletingLastPathComponent()
    let previous = folder.appendingPathComponent("Previous")
    guard Organizer.exists(previous), FD.isFolder(profiles), FD.isFolder(folder) else { return }
    let home = profiles.deletingLastPathComponent()
    let pointer = home.appendingPathComponent("Current")
    let current = String(decoding: try FD.read(pointer, maxBytes: 80), as: UTF8.self)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    guard current == id else { return }
    let raw = String(decoding: try FD.read(previous, maxBytes: 80), as: UTF8.self)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if raw == "none" {
      // There was no active profile. Archive the pointer with the rejected draft.
      try FileManager.default.moveItem(
        at: pointer, to: folder.appendingPathComponent("Cancelled-" + UUID().uuidString))
      return
    }
    guard UUID(uuidString: raw)?.uuidString == raw.uppercased(), raw != id,
      FD.isFolder(profiles.appendingPathComponent(raw))
    else { throw SetupIssue(L10n.text("旧配置目录不可用。")) }
    try Data((raw + "\n").utf8).write(to: pointer, options: .atomic)
  }
  func initialize() throws -> UserDefaults {
    guard let prefs = UserDefaults(suiteName: suite) else { throw SetupIssue(L10n.text("无法载入配置。")) }
    try restoreInheritedState(prefs)
    let store = Store(url: folder.appendingPathComponent("goals.json"))
    if !FileManager.default.fileExists(atPath: store.url.path) {
      try store.update { value in
        if plan.version == 2 || plan.mode != .classic {
          value.goals = [
            Goal(title: L10n.text("读完一本书"), count: 0, target: 1), Goal(title: L10n.text("去散步"), count: 0, target: 12),
            Goal(title: L10n.text("记录开心的瞬间"), count: 0, target: 52),
          ]
          value.weeks = Array(repeating: 0, count: 52)
        }
        if let words = plan.words { value.words = words }
        if let goals = plan.goals {
          value.goals = goals
          value.weeks = Array(repeating: 0, count: 52)
        }
      }
    } else {
      _ = try store.read()
    }
    if prefs.object(forKey: "sunDuration") == nil, let n = plan.minutes { prefs.set(n, forKey: "sunDuration") }
    return prefs
  }
}
