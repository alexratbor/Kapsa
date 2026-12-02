import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case ru = "ru"
    case en = "en"
    
    var id: String { rawValue }
    
    var shortLabel: String {
        switch self {
        case .ru: return "RU"
        case .en: return "EN"
        }
    }
    
    static var systemDefault: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier.lowercased() ?? "en"
        return code == "ru" ? .ru : .en
    }
}

enum L {
    static let storageKey = "appLanguage"
    
    static var current: AppLanguage {
        if let raw = UserDefaults.standard.string(forKey: storageKey),
           let lang = AppLanguage(rawValue: raw) {
            return lang
        }
        return AppLanguage.systemDefault
    }
    
    static func tr(_ ru: String, _ en: String, lang: AppLanguage = current) -> String {
        lang == .ru ? ru : en
    }
    
    static func filesCount(_ count: Int, lang: AppLanguage = current) -> String {
        if lang == .en {
            return count == 1 ? "1 file" : "\(count) files"
        }
        let mod100 = count % 100
        let mod10 = count % 10
        let word: String
        if mod100 >= 11 && mod100 <= 14 {
            word = "файлов"
        } else if mod10 == 1 {
            word = "файл"
        } else if mod10 >= 2 && mod10 <= 4 {
            word = "файла"
        } else {
            word = "файлов"
        }
        return "\(count) \(word)"
    }
}
