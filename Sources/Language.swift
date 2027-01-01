import Foundation

enum Language: String, CaseIterable, Identifiable {
    case en, tr
    /// Etkin arayüz dili; `Settings.setLanguage` değiştirir.
    static var current = Language.en
    var id: String { rawValue }
    var name: String { self == .en ? "English" : "Türkçe" }
    var locale: Locale { Locale(identifier: self == .en ? "en_US" : "tr_TR") }
}

/// Arayüz metnini etkin dilde verir.
func L(_ en: String, _ tr: String) -> String { Language.current == .en ? en : tr }
