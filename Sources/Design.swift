import AppKit

enum Chapter: String, Codable, CaseIterable { case folders, widgets, surprise }
enum FolderChoice: String, Codable { case later, review }
enum CardSide: String, Codable { case auto, left, right }
enum CardSize: String, Codable, CaseIterable {
  case small = "1x1"
  case medium = "2x1"
  case large = "4x4"
  var points: CGSize {
    switch self {
    case .small: return CGSize(width: 164, height: 164)
    case .medium: return CGSize(width: 344, height: 164)
    case .large: return CGSize(width: 344, height: 344)
    }
  }
}
struct Port: Codable, Equatable {
  let id: String
  var action: String?
  var label: String?
}
struct CardSpec: Codable, Equatable {
  let file: String
  let size: CardSize
  var side: CardSide?
  var project: Port?
}
struct FolderSpec: Codable, Equatable {
  var name: String
  var symbol: String?
  var extensions: [String]?
  var keywords: [String]?
  var groups: [Category]?
  // Explicitly reject old shortcut fields even in a manually supplied setup.json.
  var shortcut: String?
}
enum SkyAction: String, Codable, CaseIterable {
  case focus, plan, progress, reflection, unfold, card, rest, water, habit
  func title(_ minutes: Int) -> String {
    switch self {
    case .focus: return L10n.text("专注 %1$@ 分钟", String(describing: minutes))
    case .plan: return L10n.text("写下下一小时")
    case .progress: return L10n.text("点亮一个心愿")
    case .reflection: return L10n.text("给明天留一句")
    case .unfold: return L10n.text("拆开新年信")
    case .card: return L10n.text("轻触联动卡片")
    case .rest: return L10n.text("休息一分钟")
    case .water: return L10n.text("记一杯水")
    case .habit: return L10n.text("今天打个卡")
    }
  }
}
extension DeskPlan {
  var stages: Set<Chapter> { version == 1 ? [.widgets, .surprise] : Set(chapters ?? []) }
  var showSky: Bool { stages.contains(.surprise) }
  var showWishes: Bool { stages.contains(.widgets) || showSky }
  var needsLetter: Bool { version == 1 ? mode == .gift : showSky && action == .unfold }
  var hasLetter: Bool { showSky && message != nil && words?.count == 4 }
  var enablesReading: Bool { rehearse ?? (version == 1 || mode == .classic) }
  var fillers: [Item] {
    if !stages.contains(.widgets) { return [] }
    if let fill { return fill.compactMap(Item.named) }
    var order: [Item] = [.picture]
    if milestone != nil { order.append(.milestone) }
    if habit != nil || action == .habit { order.append(.habit) }
    if action == .water { order.append(.water) }
    if action == .rest { order.append(.rest) }
    switch mode {
    case .classic: order += [.resume, .rest, .water, .palette]
    case .create: order += [.palette, .rest, .resume, .water]
    case .gift: order += [.resume, .rest, .habit, .water]
    }
    var seen = Set<Item>()
    return order.filter { seen.insert($0).inserted }
  }
  var requestsAlbum: Bool { toolsToShow.contains("photo") || (fill ?? ["photo"]).contains("photo") }
  var toolsToShow: Set<String> {
    if !stages.contains(.widgets) { return [] }
    return Set(tools ?? (mode == .classic ? ["hour", "calendar", "photo", "year"] : ["hour"]))
  }
  func validateDesign() throws {
    func require(_ value: Bool, _ msg: String) throws { if !value { throw SetupIssue(msg) } }
    if version == 1 {
      try require(
        chapters == nil && cards == nil && action == nil && folders == nil && tools == nil && organize == nil
          && fill == nil && autoFolders == nil && categoryNames == nil && habit == nil && milestone == nil
          && target == nil && rehearse == nil && workspace == nil && layout == nil && wallpaper != .image,
        L10n.text("新选项需要 version 2。"))
      return
    }
    try require(!stages.isEmpty && stages.count == chapters?.count, L10n.text("请选择章节。"))
    try layout?.validate(for: self)
    let names = tools ?? []
    try require(
      Set(names).isSubset(of: ["hour", "calendar", "photo", "year"] + Item.extras.map(\.styleKey))
        && names.count == Set(names).count,
      L10n.text("系统卡片名称不正确。"))
    try require(
      stages.contains(.widgets)
        || (names.isEmpty && (cards ?? []).isEmpty && fill == nil && milestone == nil && habit == nil),
      L10n.text("先启用组件章节。"))
    let optional = fill ?? []
    try require(
      Set(optional).count == optional.count
        && Set(optional).isSubset(of: ["photo"] + Item.extras.map(\.styleKey)), L10n.text("补位清单只能包含相册或不同的实用工具。"))
    for value in [habit, milestone?.title].compactMap({ $0 }) {
      try require(
        (1...12).contains(value.count) && value.rangeOfCharacter(from: .controlCharacters) == nil
          && !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, L10n.text("习惯与重要日子名称限 1–12 个字。"))
    }
    if let milestone { try require(milestone.value != nil, L10n.text("请检查重要日子的年月日。")) }
    if stages.contains(.folders) {
      guard let folders, (3...5).contains(folders.count), organize != nil else {
        throw SetupIssue(L10n.text("请配置 3 至 5 个分类和整理选项。"))
      }
      if let categoryNames {
        var labels = Set<String>()
        try require(
          autoFolders == true && !categoryNames.isEmpty
            && categoryNames.allSatisfy { key, n in
              Category(rawValue: key) != nil
                && n.range(of: #"^[\p{L}\p{M}\p{N}][\p{L}\p{M}\p{N} _-]{0,15}$"#, options: .regularExpression)
                  != nil
                && n == n.trimmingCharacters(in: .whitespacesAndNewlines)
                && labels.insert(n.precomposedStringWithCanonicalMapping.lowercased()).inserted
            }, L10n.text("请给自动分类提供不同的简短名称。"))
      }
      let roles = folders.flatMap { $0.groups ?? [] }
      try require(roles.count == Set(roles).count, L10n.text("同一类内容只能指定一个去向。"))
      try require(folders.allSatisfy { $0.shortcut == nil }, L10n.text("请使用真实文件夹名称，移除 shortcut 字段。"))
      var unique = Set<String>()
      for folder in folders {
        let n = folder.name
        try require(
          n.range(of: #"^[\p{L}\p{M}\p{N}][\p{L}\p{M}\p{N} _-]{0,15}$"#, options: .regularExpression) != nil
            && n == n.trimmingCharacters(in: .whitespacesAndNewlines)
            && unique.insert(n.precomposedStringWithCanonicalMapping.lowercased()).inserted,
          L10n.text("分类名字须简短、互不重复且不能包含路径。"))
        if let symbol = folder.symbol {
          try require(symbol.range(of: #"^[a-z0-9.]{1,64}$"#, options: .regularExpression) != nil, L10n.text("无效的文件夹符号。"))
        }
        let extensions = folder.extensions ?? []
        let keywords = folder.keywords ?? []
        try require(
          extensions.count <= 32
            && extensions.allSatisfy { $0.range(of: #"^[a-z0-9]{1,14}$"#, options: .regularExpression) != nil }
            && keywords.count <= 12
            && keywords.allSatisfy {
              !$0.isEmpty && $0.count <= 20 && $0.rangeOfCharacter(from: .controlCharacters) == nil
            }, L10n.text("请检查分类规则。"))
      }
    } else {
      try require(
        folders == nil && organize == nil && autoFolders == nil && categoryNames == nil, L10n.text("整理需要启用文件夹章节。"))
    }
    let list = cards ?? []
    try require(
      list.count <= 8 && Set(list.map { $0.file.lowercased() }).count == list.count, L10n.text("最多八个卡片文件，名称不能重复。"))
    for item in list {
      try require(
        item.file.range(of: #"^[A-Za-z0-9_-]{1,64}\.html$"#, options: .regularExpression) != nil, L10n.text("组件文件名不正确。"))
      if let port = item.project {
        try require(
          Port.permitted(port.id) && (port.action == nil || Port.permitted(port.action!)), L10n.text("项目或动作标识无效。"))
        try require(
          (port.action == nil && port.label == nil)
            || (port.action != nil && (1...32).contains(port.label?.count ?? 0)
              && port.label?.rangeOfCharacter(from: .controlCharacters) == nil),
          L10n.text("请给项目动作写一个明白的名称。"))
      }
    }
    if stages.contains(.widgets) && mode != .classic {
      try require(!list.isEmpty || !names.isEmpty, L10n.text("请至少写一件实用工具，或明确选择可复用的工具。"))
      try require(goals != nil, L10n.text("请为观众写三条自己的年度目标。"))
    }
    if showSky {
      try require(
        words?.count == 4
          && Set(words?.map({ $0.lowercased().trimmingCharacters(in: .whitespacesAndNewlines) }) ?? []).count
            == 4,
        L10n.text("请让你的 Agent 提炼四个不同的 2027 关键词。"))
      try require(action != .card || list.contains(where: { $0.file == target }), L10n.text("互动图案需要绑定存在的卡片。"))
      try require(action == .card || target == nil, L10n.text("无效的互动目标。"))
      try require(action != .plan || toolsToShow.contains("hour"), L10n.text("下一小时功能需要 hour 卡片。"))
      try require((message == nil) || words != nil, L10n.text("新年寄语需要四个关键词。"))
    } else {
      try require(
        [
          action == nil, target == nil, message == nil, motif == nil, drawing == nil, placement == nil,
          caption == nil, rehearse == nil, colors == nil, minutes == nil,
        ].allSatisfy { $0 }, L10n.text("互动选项需要第三章。"))
    }
  }
}
extension Port {
  static func permitted(_ id: String) -> Bool {
    id.range(of: #"^[a-z][a-z0-9_-]{0,39}$"#, options: .regularExpression) != nil
      && id.rangeOfCharacter(from: .controlCharacters) == nil
  }
}

extension Profile {
  func restoreInheritedState(_ prefs: UserDefaults) throws {
    let proof = folder.appendingPathComponent("BasedOn")
    guard !prefs.bool(forKey: "inherited"), FileManager.default.fileExists(atPath: proof.path) else { return }
    let parent = String(decoding: try FD.read(proof, maxBytes: 80), as: UTF8.self).trimmingCharacters(
      in: .whitespacesAndNewlines)
    guard let uuid = UUID(uuidString: parent), uuid.uuidString == parent.uppercased(), parent != id,
      FD.isFolder(folder.deletingLastPathComponent().appendingPathComponent(parent))
    else { throw SetupIssue(L10n.text("原配置不可用，新配置未接管。")) }
    let domain = "com.afangteam.FangDesk.series7.profile." + parent
    let keep: Set<String> = [
      "lifeBirth", "lifeYears", "lifeMode", "currentHourV9", "cueSpeed", "cueSize", "sunTypography",
      "sunDuration", "reflections", "albumOptIn", "albumIndex",
    ]
    for (key, value) in UserDefaults.standard.persistentDomain(forName: domain) ?? [:]
    where keep.contains(key) || ["card.", "cups.", "rest.", "daily.", "day."].contains(where: key.hasPrefix) {
      prefs.set(value, forKey: key)
    }
    if let duration = plan.minutes { prefs.set(duration, forKey: "sunDuration") }
    prefs.set(true, forKey: "inherited")
  }
}
