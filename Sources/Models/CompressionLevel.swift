import Foundation

enum CompressionLevel: String, CaseIterable, Identifiable {
    case store = "Без сжатия"
    case normal = "Нормальный"
    case maximum = "Максимальный"
    
    var id: String { rawValue }
    
    func title(for lang: AppLanguage) -> String {
        switch self {
        case .store:
            return L.tr("Без сжатия", "Store", lang: lang)
        case .normal:
            return L.tr("Обычное", "Normal", lang: lang)
        case .maximum:
            return L.tr("Максимальное", "Maximum", lang: lang)
        }
    }
    
    var levelNumber: Int {
        sevenZipLevel
    }
    
    var sevenZipLevel: Int {
        switch self {
        case .store: return 0
        case .normal: return 5
        case .maximum: return 9
        }
    }
    
    var rarLevel: Int {
        switch self {
        case .store: return 0
        case .normal: return 3
        case .maximum: return 5
        }
    }
}
