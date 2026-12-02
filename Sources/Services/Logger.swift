import Foundation

final class AppLogger: @unchecked Sendable {
    static let shared = AppLogger()
    
    private let fileQueue = DispatchQueue(label: "com.antigravity.kapsa.logger")
    private var fileHandle: FileHandle?
    let logFileURL: URL
    
    private init() {
        let logsDir = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first!
            .appendingPathComponent("Logs")
            .appendingPathComponent("Kapsa")
        
        try? FileManager.default.createDirectory(at: logsDir, withIntermediateDirectories: true)
        logFileURL = logsDir.appendingPathComponent("kapsa.log")
        
        if !FileManager.default.fileExists(atPath: logFileURL.path) {
            FileManager.default.createFile(atPath: logFileURL.path, contents: nil)
        }
        
        fileHandle = try? FileHandle(forWritingTo: logFileURL)
        fileHandle?.seekToEndOfFile()
        
        log("=== Kapsa Запущен ===")
    }
    
    func log(_ message: String, level: String = "INFO") {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        let timestamp = formatter.string(from: Date())
        let line = "[\(timestamp)] [\(level)] \(message)\n"
        
        print(line, terminator: "")
        
        fileQueue.async {
            if let data = line.data(using: .utf8), let handle = self.fileHandle {
                handle.write(data)
                try? handle.synchronize()
            }
        }
    }
}
