import Foundation

enum L10n {
  static let locale = Locale(
    identifier: Bundle.main.preferredLocalizations.first == "zh-Hant-TW" ? "zh_TW" : "zh_CN"
  )

  // Keys double as the app's existing Simplified Chinese fallback.
  // Numbered string arguments let translators move interpolations as needed.
  static func text(_ key: String, _ arguments: String...) -> String {
    let translation = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    guard !arguments.isEmpty else { return translation }
    return String(format: translation, arguments: arguments)
  }
}
