import Foundation

func checkLocalization(_ language: String) -> Never {
  func require(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
      print("FAIL localization: \(message)")
      exit(2)
    }
  }
  func table(_ locale: String, _ name: String) throws -> [String: String] {
    guard let url = Bundle.main.url(forResource: name, withExtension: "strings", subdirectory: nil, localization: locale),
      let strings = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: String]
    else { throw CocoaError(.fileReadCorruptFile) }
    return strings
  }

  do {
    require(Bundle.main.preferredLocalizations.first == language, "selected \(language)")
    let traditional = language == "zh-Hant-TW"
    let hans = try table("zh-Hans", "Localizable")
    let hant = try table("zh-Hant-TW", "Localizable")
    require(!hans.isEmpty && hans.keys.sorted() == hant.keys.sorted(), "matching interface keys")
    let placeholders = try NSRegularExpression(pattern: #"%[1-9]\d*\$@"#)
    func substitutions(_ text: String) -> [String] {
      placeholders.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap {
        Range($0.range, in: text).map { String(text[$0]) }
      }.sorted()
    }
    for (key, value) in hans {
      require(key == value, "Simplified Chinese fallback: \(key)")
      require(substitutions(key) == substitutions(hant[key] ?? ""), "matching substitutions: \(key)")
    }
    require(L10n.text("添加我的照片…") == (traditional ? "選取桌面照片…" : "添加我的照片…"), "photo menu")
    require(
      L10n.text("从第 %1$@ 张开始，最多选 5 张。到末尾后从第一张继续。", "4") ==
        (traditional ? "最多可選 5 張。照片會從相簿的第 4 個位置依序放入，排到最後一格後會從第一格繼續。"
          : "从第 4 张开始，最多选 5 张。到末尾后从第一张继续。"),
      "photo picker position")
    var goals = Goals()
    for title in ["亲手造 12 件实物作品", "親手做 12 件實體作品"] {
      goals.goals[1].title = title
      require(goals.summaryTitle(at: 1) == (traditional ? "實體創作" : "实物创作"), "saved default goal")
    }
    goals.goals[1].title = "自訂目標"
    require(goals.summaryTitle(at: 1) == "自訂目標", "custom goal")
    let permissions = try table(language, "InfoPlist")
    for key in ["NSDesktopFolderUsageDescription", "NSAppleEventsUsageDescription", "NSCalendarsFullAccessUsageDescription"] {
      require(permissions[key] != nil && (Bundle.main.object(forInfoDictionaryKey: key) as? String) == permissions[key],
        "localized permission: \(key)")
    }
    print("PASS localization \(language) (\(hans.count) interface keys)")
    exit(0)
  } catch {
    print("FAIL localization: \(error)")
    exit(2)
  }
}
