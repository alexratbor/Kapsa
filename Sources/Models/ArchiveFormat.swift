import Foundation

enum ArchiveFormat: String, CaseIterable, Identifiable, Codable {
    case zip = "ZIP"
    case sevenZip = "7-Zip (.7z)"
    case rar = "RAR (.rar)"
    
    var id: String { rawValue }
    
    var fileExtension: String {
        switch self {
        case .zip: return "zip"
        case .sevenZip: return "7z"
        case .rar: return "rar"
        }
    }
    
    var supportsCreation: Bool {
        switch self {
        case .zip, .sevenZip:
            return true
        case .rar:
            // RAR creation requires external RARLAB CLI
            return ProcessInfo.processInfo.environment["PATH"]?.components(separatedBy: ":").contains {
                FileManager.default.fileExists(atPath: ($0 as NSString).appendingPathComponent("rar"))
            } ?? false || FileManager.default.fileExists(atPath: "/usr/local/bin/rar") || FileManager.default.fileExists(atPath: "/opt/homebrew/bin/rar")
        }
    }
    
    var supportsEncryption: Bool {
        return true
    }
    
    static func detect(from url: URL) -> ArchiveFormat? {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "zip", "cbz":
            return .zip
        case "7z":
            return .sevenZip
        case "rar", "cbr":
            return .rar
        default:
            return nil
        }
    }
}
