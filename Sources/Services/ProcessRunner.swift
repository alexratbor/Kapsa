import Foundation
import Darwin

private final class OutputBuffer: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()

    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        data.append(chunk)
        lock.unlock()
    }

    func snapshotString() -> String {
        lock.lock()
        let copy = data
        lock.unlock()
        return String(data: copy, encoding: .utf8) ?? String(decoding: copy, as: UTF8.self)
    }
}

final class ProcessRunner: @unchecked Sendable {
    static let shared = ProcessRunner()
    
    private let lock = NSLock()
    private var activeProcesses: [Process] = []
    private(set) var isPaused: Bool = false
    
    var sevenZipPath: String {
        if let bundlePath = Bundle.main.path(forResource: "7za", ofType: nil),
           FileManager.default.isExecutableFile(atPath: bundlePath) {
            return bundlePath
        }
        let appDir = Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/7za").path
        if FileManager.default.isExecutableFile(atPath: appDir) {
            return appDir
        }
        let localResource = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appendingPathComponent("Resources/7za").path
        if FileManager.default.isExecutableFile(atPath: localResource) {
            return localResource
        }
        let fallbackPaths = [
            "/Applications/Shutter Encoder.app/Contents/Resources/Library/7za",
            "/opt/homebrew/bin/7za",
            "/opt/homebrew/bin/7zz",
            "/usr/local/bin/7za"
        ]
        for path in fallbackPaths {
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }
        return "7za"
    }
    
    var rarPath: String? {
        let candidates = [
            "/usr/local/bin/rar",
            "/opt/homebrew/bin/rar"
        ]
        for path in candidates {
            if FileManager.default.isExecutableFile(atPath: path) {
                return path
            }
        }
        if let paths = ProcessInfo.processInfo.environment["PATH"]?.components(separatedBy: ":") {
            for p in paths {
                let full = (p as NSString).appendingPathComponent("rar")
                if FileManager.default.isExecutableFile(atPath: full) {
                    return full
                }
            }
        }
        return nil
    }
    
    var bsdtarPath: String {
        return "/usr/bin/tar"
    }
    
    func pauseCurrent() {
        lock.lock()
        defer { lock.unlock() }
        
        isPaused = true
        for proc in activeProcesses where proc.isRunning {
            let pid = proc.processIdentifier
            AppLogger.shared.log("Приостановка процесса PID \(pid) (SIGSTOP)")
            kill(pid, SIGSTOP)
        }
    }
    
    func resumeCurrent() {
        lock.lock()
        defer { lock.unlock() }
        
        isPaused = false
        for proc in activeProcesses where proc.isRunning {
            let pid = proc.processIdentifier
            AppLogger.shared.log("Возобновление процесса PID \(pid) (SIGCONT)")
            kill(pid, SIGCONT)
        }
    }
    
    func terminateCurrent() {
        lock.lock()
        defer { lock.unlock() }
        
        isPaused = false
        for proc in activeProcesses where proc.isRunning {
            let pid = proc.processIdentifier
            AppLogger.shared.log("Остановка процесса PID \(pid) (SIGKILL)")
            kill(pid, SIGKILL)
            proc.terminate()
        }
        activeProcesses.removeAll()
    }
    
    func run(executable: String, arguments: [String], currentDirectoryURL: URL? = nil) async throws -> (exitCode: Int32, output: String) {
        // Mask password arguments (-pSECRET → -p***) before logging
        let maskedArgs = arguments.map { arg -> String in
            if arg.hasPrefix("-p") && arg.count > 2 {
                return "-p***"
            }
            return arg
        }
        let cmdSummary = "\(executable.components(separatedBy: "/").last ?? executable) \(maskedArgs.joined(separator: " "))"
        AppLogger.shared.log("Запуск команды: \(cmdSummary)")
        
        return try await withCheckedThrowingContinuation { continuation in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            if let dir = currentDirectoryURL {
                process.currentDirectoryURL = dir
            }
            
            process.standardInput = FileHandle.nullDevice
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            let outputBuffer = OutputBuffer()
            
            pipe.fileHandleForReading.readabilityHandler = { handle in
                let available = handle.availableData
                outputBuffer.append(available)
            }
            
            lock.lock()
            activeProcesses.append(process)
            lock.unlock()
            
            var didResume = false
            let resumeLock = NSLock()
            
            let finish = { (status: Int32) in
                resumeLock.lock()
                defer { resumeLock.unlock() }
                
                guard !didResume else { return }
                didResume = true
                
                // Stop streaming new data first
                pipe.fileHandleForReading.readabilityHandler = nil
                
                // Drain remaining bytes without blocking — availableData is non-blocking.
                // readDataToEndOfFile() can block the terminationHandler thread when the
                // process forked children still hold the pipe write-end open.
                let remaining = pipe.fileHandleForReading.availableData
                outputBuffer.append(remaining)
                let finalString = outputBuffer.snapshotString()
                
                self.lock.lock()
                self.activeProcesses.removeAll { $0 == process }
                self.lock.unlock()
                
                AppLogger.shared.log("Команда завершена (код: \(status)): \(executable.components(separatedBy: "/").last ?? "")")
                continuation.resume(returning: (status, finalString))
            }
            
            process.terminationHandler = { proc in
                finish(proc.terminationStatus)
            }
            
            do {
                try process.run()
                AppLogger.shared.log("Процесс запущен с PID: \(process.processIdentifier)")
            } catch {
                AppLogger.shared.log("Ошибка запуска процесса: \(error.localizedDescription)", level: "ERROR")
                lock.lock()
                self.activeProcesses.removeAll { $0 == process }
                lock.unlock()
                
                resumeLock.lock()
                if !didResume {
                    didResume = true
                    continuation.resume(throwing: error)
                }
                resumeLock.unlock()
            }
        }
    }
}
