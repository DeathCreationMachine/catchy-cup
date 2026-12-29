import SwiftUI

/// In-app language: follows the iPhone language by default, with a System / English / العربية override that applies instantly.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, ar
    var id: String { rawValue }
}

enum Lang {
    static var override: AppLanguage = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "cc.lang") ?? "system") ?? .system {
        didSet { UserDefaults.standard.set(override.rawValue, forKey: "cc.lang"); bundle = Lang.makeBundle() }
    }
    static var code: String {
        switch override {
        case .en: return "en"
        case .ar: return "ar"
        case .system:
            let pref = Locale.preferredLanguages.first ?? "en"
            return pref.hasPrefix("ar") ? "ar" : "en"
        }
    }
    static var isArabic: Bool { code == "ar" }
    static var bundle: Bundle = Lang.makeBundle()
    static func makeBundle() -> Bundle {
        if let p = Bundle.main.path(forResource: code, ofType: "lproj"), let b = Bundle(path: p) { return b }
        return .main
    }
}

/// Localized string with an English fallback.
func L(_ key: String, _ english: String) -> String {
    let s = Lang.bundle.localizedString(forKey: key, value: "\u{1}", table: nil)
    return s == "\u{1}" ? english : s
}

/// Formats numbers with Western digits in both languages (common in Saudi games and easy to read at speed).
func num(_ n: Int) -> String {
    let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US")
    return f.string(from: NSNumber(value: n)) ?? "\(n)"
}
