import Foundation

enum ArchiveMode: String, CaseIterable, Identifiable {
    case singleFolder = "Один общий архив"
    case separateFiles = "Каждый файл отдельно (с сохранением иерархии)"
    
    var id: String { rawValue }
    
    var description: String {
        switch self {
        case .singleFolder:
            return "Вся выбранная папка упаковывается в один компактный архив."
        case .separateFiles:
            return "Каждый файл в папке и подпапках упаковывается в свой отдельный архив, полностью сохраняя структуру вложенных папок."
        }
    }
}

enum ExtractMode: String, CaseIterable, Identifiable {
    case automatic = "Автоматически"
    case batchSeparate = "Массовая распаковка папки архивов"
    
    var id: String { rawValue }
}
