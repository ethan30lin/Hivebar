import Foundation

/// Use the language negotiated by macOS for this app. Keep both translations
/// together so the SwiftPM executable and the packaged app need no resource bundle.
public enum L10n {
    public static let chinese = Bundle.preferredLocalizations(
        from: ["en", "zh-Hans"], forPreferences: Locale.preferredLanguages
    ).first == "zh-Hans"
    public static func text(_ english: String, _ simplifiedChinese: String) -> String {
        chinese ? simplifiedChinese : english
    }
}
