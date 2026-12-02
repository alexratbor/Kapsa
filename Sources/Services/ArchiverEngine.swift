import Foundation

actor WorkerQueue {
    private var nextIndex: Int = 0
    private var completedCount: Int = 0
    private(set) var failedCount: Int = 0
    private(set) var firstErrorMessage: String? = nil
    let total: Int
    
    init(total: Int) {
        self.total = total
    }
    
    func getNextIndex() -> Int? {
        guard nextIndex < total else { return nil }
        let idx = nextIndex
        nextIndex += 1
        return idx
    }
    
    func incrementCompleted() -> Int {
        completedCount += 1
        return completedCount
    }
    
    func getCompletedCount() -> Int {
        return completedCount
    }
    
    func recordFailure(_ message: String) {
        failedCount += 1
        if firstErrorMessage == nil {
            firstErrorMessage = message
        }
    }
}

class ArchiverEngine: ObservableObject {
    @Published var isRunning: Bool = false
    @Published var isPaused: Bool = false
    @Published var isCancelled: Bool = false
    @Published var progressFraction: Double = 0.0
    @Published var currentItemName: String = ""
    @Published var processedCount: Int = 0
    @Published var totalCount: Int = 0
    @Published var statusMessage: String = ""
    @Published var logEntries: [String] = []
    @Published var lastResultDestination: URL? = nil
    @Published var hasError: Bool = false
    @Published var errorMessage: String = ""
    
    // Performance and safety options
    @Published var concurrency: Int = 4
    @Published var verifyIntegrity: Bool = true
    
    // Actor-isolated token: safe to read from any concurrent Task without data race
    private let token = CancellationToken()
    
    private var startTime: Date?
    
    func pause() {
        guard isRunning && !isPaused else { return }
        isPaused = true
        Task { await token.pause() }
        ProcessRunner.shared.pauseCurrent()
        statusMessage = L.tr("Операция приостановлена (Пауза)", "Operation paused", lang: L.current)
        log("Операция приостановлена пользователем (Пауза).")
    }
    
    func resume() {
        guard isRunning && isPaused else { return }
        isPaused = false
        Task { await token.resume() }
        ProcessRunner.shared.resumeCurrent()
        statusMessage = L.tr("Операция возобновлена", "Operation resumed", lang: L.current)
        log("Операция возобновлена пользователем.")
    }
    
    func stop() {
        Task { await token.cancel() }
        ProcessRunner.shared.terminateCurrent()
        DispatchQueue.main.async {
            self.isCancelled = true
            self.isPaused = false
            self.isRunning = false
            self.statusMessage = L.tr("Операция остановлена пользователем", "Operation stopped by user", lang: L.current)
        }
        log("Операция была остановлена пользователем (Stop).")
    }
    
    func cancel() {
        stop()
    }
    
    private func log(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        let timestamp = formatter.string(from: Date())
        let entry = "[\(timestamp)] \(message)"
        AppLogger.shared.log(message)
        DispatchQueue.main.async {
            self.logEntries.append(entry)
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let mins = Int(duration) / 60
        let secs = Int(duration) % 60
        if mins > 0 {
            return "\(mins) мин \(secs) сек"
        } else {
            return "\(secs) сек"
        }
    }
    
    // MARK: - Disk space check
    
    /// Returns available bytes on the volume containing `url`.
    private func availableBytes(at url: URL) -> Int64? {
        // 1. Standard filesystem attributes (works reliably across all volumes: exFAT, FAT32, APFS, HFS+, external USB)
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: url.path),
           let freeSize = attrs[.systemFreeSize] as? Int64,
           freeSize > 0 {
            return freeSize
        }
        
        // 2. Standard URL resource value for volume free space
        if let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityKey]),
           let capacity = values.volumeAvailableCapacity,
           capacity > 0 {
            return Int64(capacity)
        }
        
        // 3. APFS-specific important usage key (only if positive)
        if let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
           let capacity = values.volumeAvailableCapacityForImportantUsage,
           capacity > 0 {
            return capacity
        }
        
        return nil
    }
    
    /// Returns total size (bytes) of all files under `url` (recursive).
    private func totalSourceSize(at url: URL) -> Int64 {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return 0 }
        if isDir.boolValue {
            let subpaths = (try? FileManager.default.subpathsOfDirectory(atPath: url.path)) ?? []
            return subpaths.reduce(into: Int64(0)) { acc, rel in
                let p = url.appendingPathComponent(rel).path
                if let s = try? FileManager.default.attributesOfItem(atPath: p)[.size] as? Int64 { acc += s }
            }
        } else {
            return (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        }
    }
    
    /// Checks that the destination volume has enough free space.
    /// Returns nil if space is sufficient or cannot be determined.
    func checkDiskSpace(sourceURL: URL, destinationURL: URL) -> String? {
        let sourceSize = totalSourceSize(at: sourceURL)
        guard sourceSize > 0 else { return nil }
        
        // If we cannot determine available free space, do not block the user
        guard let available = availableBytes(at: destinationURL), available > 0 else {
            return nil
        }
        
        if available < sourceSize {
            let fmt = ByteCountFormatter()
            fmt.countStyle = .file
            let needStr = fmt.string(fromByteCount: sourceSize)
            let avStr = fmt.string(fromByteCount: available)
            return L.tr(
                "Недостаточно места на диске.\n\nРазмер исходных данных: \(needStr)\nСвободно на диске назначения: \(avStr)",
                "Insufficient disk space.\n\nSource size: \(needStr)\nAvailable on destination disk: \(avStr)",
                lang: L.current
            )
        }
        return nil
    }
    
    // MARK: - Archiving
    
    func archive(
        sourceURL: URL,
        destinationParentURL: URL?,
        mode: ArchiveMode,
        format: ArchiveFormat,
        compression: CompressionLevel,
        password: String?,
        threadCount: Int = 4,
        checkIntegrity: Bool = true,
        encryptHeader: Bool = false
    ) async {
        await MainActor.run {
            self.isRunning = true
            self.isPaused = false
            self.isCancelled = false
            self.progressFraction = 0.0
            self.processedCount = 0
            self.totalCount = 0
            self.logEntries.removeAll()
            self.hasError = false
            self.errorMessage = ""
            self.lastResultDestination = nil
            self.statusMessage = L.tr("Подготовка к архивации...", "Preparing to archive...", lang: L.current)
            self.concurrency = threadCount
            self.verifyIntegrity = checkIntegrity
            self.startTime = Date()
        }
        await token.reset()
        
        log("=== Начало архивации ===")
        log("Источник: \(sourceURL.path)")
        log("Формат: \(format.rawValue), Сжатие: \(compression.rawValue), Режим: \(mode.rawValue)")
        log("Параллельные потоки: \(threadCount), Авто-проверка целостности: \(checkIntegrity ? "Вкл" : "Выкл")")
        if let pwd = password, !pwd.isEmpty {
            let headerDesc = (format == .sevenZip) ? (encryptHeader ? "Заголовки зашифрованы" : "Заголовки открыты (совместимость с iOS)") : "N/A"
            log("Шифрование: Включено (AES-256), \(headerDesc)")
        } else {
            log("Шифрование: Без пароля")
        }
        
        let folderName = sourceURL.lastPathComponent
        let targetDir = destinationParentURL ?? sourceURL.deletingLastPathComponent()
        
        if format == .rar && ProcessRunner.shared.rarPath == nil {
            await MainActor.run {
                self.isRunning = false
                self.hasError = true
                self.errorMessage = L.tr(
                    "Утилита 'rar' не найдена. Установите RARLAB rar в /usr/local/bin или используйте 7-Zip / ZIP.",
                    "The 'rar' CLI tool was not found. Install RARLAB rar in /usr/local/bin or use 7-Zip / ZIP.",
                    lang: L.current
                )
            }
            log("ОШИБКА: Утилита rar не найдена.")
            return
        }
        
        switch mode {
        case .singleFolder:
            await archiveSingleFolder(
                sourceURL: sourceURL,
                targetDir: targetDir,
                folderName: folderName,
                format: format,
                compression: compression,
                password: password,
                checkIntegrity: checkIntegrity,
                encryptHeader: encryptHeader
            )
            
        case .separateFiles:
            await archiveSeparateFiles(
                sourceURL: sourceURL,
                targetDir: targetDir,
                folderName: folderName,
                format: format,
                compression: compression,
                password: password,
                threadCount: threadCount,
                checkIntegrity: checkIntegrity,
                encryptHeader: encryptHeader
            )
        }
        
        let duration = Date().timeIntervalSince(self.startTime ?? Date())
        let durationStr = formatDuration(duration)
        
        await MainActor.run {
            self.isRunning = false
            self.isPaused = false
            if self.isCancelled {
                self.statusMessage = L.tr("Операция остановлена", "Operation stopped", lang: L.current)
                NotificationManager.shared.notifyCompletion(
                    title: "Kapsa",
                    subtitle: L.tr("Архивация остановлена", "Archiving stopped", lang: L.current),
                    body: L.tr("Обработано \(self.processedCount) из \(self.totalCount) файлов. Время: \(durationStr).", "Processed \(self.processedCount) of \(self.totalCount) files. Time: \(durationStr).", lang: L.current)
                )
            } else if !self.hasError {
                self.statusMessage = L.tr("Архивация успешно завершена! (\(durationStr))", "Archiving completed! (\(durationStr))", lang: L.current)
                self.progressFraction = 1.0
                NotificationManager.shared.notifyCompletion(
                    title: "Kapsa",
                    subtitle: L.tr("Архивация успешно завершена!", "Archiving completed!", lang: L.current),
                    body: L.tr("Успешно упаковано \(self.totalCount) файлов за \(durationStr).", "Successfully archived \(self.totalCount) files in \(durationStr).", lang: L.current)
                )
            }
        }
    }
    
    private func archiveSingleFolder(
        sourceURL: URL,
        targetDir: URL,
        folderName: String,
        format: ArchiveFormat,
        compression: CompressionLevel,
        password: String?,
        checkIntegrity: Bool,
        encryptHeader: Bool
    ) async {
        let destArchiveURL = targetDir.appendingPathComponent("\(folderName).\(format.fileExtension)")
        
        if FileManager.default.fileExists(atPath: destArchiveURL.path) {
            try? FileManager.default.removeItem(at: destArchiveURL)
        }
        
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: sourceURL.path, isDirectory: &isDir)
        let isDirectory = isDir.boolValue
        guard exists else {
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("Исходный файл или папка не найдены: \(sourceURL.lastPathComponent)", "Source file or folder not found: \(sourceURL.lastPathComponent)", lang: L.current)
            }
            log("ОШИБКА: Источник не найден: \(sourceURL.path)")
            return
        }
        
        await MainActor.run {
            self.totalCount = 1
            self.currentItemName = destArchiveURL.lastPathComponent
            self.statusMessage = isDirectory
                ? L.tr("Упаковка всей папки в единый архив...", "Archiving folder into a single archive...", lang: L.current)
                : L.tr("Упаковка файла в архив...", "Archiving file...", lang: L.current)
        }
        
        do {
            let filesToPack = isDirectory ? ["."] : [sourceURL.lastPathComponent]
            let workDir = isDirectory ? sourceURL : sourceURL.deletingLastPathComponent()
            
            try await runArchiveCommand(
                filesToArchive: filesToPack,
                workingDirectory: workDir,
                outputArchiveURL: destArchiveURL,
                format: format,
                compression: compression,
                password: password,
                encryptHeader: encryptHeader
            )
            
            if await token.isCancelled {
                try? FileManager.default.removeItem(at: destArchiveURL)
                return
            }
            
            if checkIntegrity && (format == .sevenZip || format == .zip) {
                await MainActor.run {
                    self.statusMessage = L.tr("Проверка целостности созданного архива...", "Verifying archive integrity...", lang: L.current)
                }
                log("Проверка целостности архива: \(destArchiveURL.lastPathComponent)...")
                let verified = try await testArchiveIntegrity(archiveURL: destArchiveURL, password: password)
                if verified {
                    log("✓ Целостность подтверждена (CRC32/SHA256 OK)")
                } else {
                    try? FileManager.default.removeItem(at: destArchiveURL)
                    throw NSError(domain: "Kapsa", code: 2, userInfo: [NSLocalizedDescriptionKey: "Проверка целостности архива не пройдена (CRC32/SHA256)."])
                }
            }
            
            await MainActor.run {
                self.processedCount = 1
                self.progressFraction = 1.0
                self.lastResultDestination = destArchiveURL
            }
            log("Архив создан: \(destArchiveURL.path)")
        } catch {
            if await token.isCancelled {
                try? FileManager.default.removeItem(at: destArchiveURL)
                return
            }
            // Also clean up partial archive on actual errors
            try? FileManager.default.removeItem(at: destArchiveURL)
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("Ошибка создания архива: \(error.localizedDescription)", "Archive creation error: \(error.localizedDescription)", lang: L.current)
            }
            log("ОШИБКА: \(error.localizedDescription)")
        }
    }
    
    private func archiveSeparateFiles(
        sourceURL: URL,
        targetDir: URL,
        folderName: String,
        format: ArchiveFormat,
        compression: CompressionLevel,
        password: String?,
        threadCount: Int,
        checkIntegrity: Bool,
        encryptHeader: Bool
    ) async {
        let fileManager = FileManager.default
        var sourceIsDir: ObjCBool = false
        guard fileManager.fileExists(atPath: sourceURL.path, isDirectory: &sourceIsDir) else {
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("Исходный файл или папка не найдены: \(sourceURL.lastPathComponent)", "Source file or folder not found: \(sourceURL.lastPathComponent)", lang: L.current)
            }
            log("ОШИБКА: Источник не найден: \(sourceURL.path)")
            return
        }
        
        var files: [(relative: String, source: URL)] = []
        if sourceIsDir.boolValue {
            let subpaths = (try? fileManager.subpathsOfDirectory(atPath: sourceURL.path)) ?? []
            for rel in subpaths {
                if rel.hasPrefix(".") || rel.contains("/.") { continue }
                let fullURL = sourceURL.appendingPathComponent(rel)
                var isDir: ObjCBool = false
                if fileManager.fileExists(atPath: fullURL.path, isDirectory: &isDir), !isDir.boolValue {
                    files.append((relative: rel, source: fullURL))
                }
            }
        } else {
            files.append((relative: sourceURL.lastPathComponent, source: sourceURL))
        }
        
        let total = files.count
        if total == 0 {
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("В выбранной папке не найдено файлов для архивации.", "No files found to archive in the selected folder.", lang: L.current)
            }
            log("ОШИБКА: В выбранной папке нет файлов.")
            return
        }
        
        let outRoot = targetDir.appendingPathComponent("\(folderName)_archived")
        try? fileManager.createDirectory(at: outRoot, withIntermediateDirectories: true)
        
        // Temporarily disable Spotlight indexing while batch archiving to prevent memory exhaustion
        let noIndexURL = outRoot.appendingPathComponent(".metadata_never_index")
        try? "".write(to: noIndexURL, atomically: true, encoding: .utf8)
        
        await MainActor.run {
            self.totalCount = total
            self.processedCount = 0
            self.statusMessage = L.tr("Найдено файлов для упаковки: \(total)", "Files to archive: \(total)", lang: L.current)
        }
        log("Найдено файлов для раздельной архивации: \(total)")
        
        let workerCount = max(1, min(threadCount, total))
        log("Запуск параллельной архивации в \(workerCount) потоков...")
        
        let queue = WorkerQueue(total: total)
        
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<workerCount {
                group.addTask {
                    while true {
                        // Use actor-isolated token — safe from any concurrent Task
                        if await self.token.isCancelled { break }
                        
                        while await self.token.shouldWait() {
                            try? await Task.sleep(nanoseconds: 200_000_000)
                        }
                        if await self.token.isCancelled { break }
                        
                        guard let index = await queue.getNextIndex() else {
                            break
                        }
                        
                        let item = files[index]
                        let destFileURL = outRoot.appendingPathComponent("\(item.relative).\(format.fileExtension)")
                        let destFolderURL = destFileURL.deletingLastPathComponent()
                        
                        try? fileManager.createDirectory(at: destFolderURL, withIntermediateDirectories: true)
                        if fileManager.fileExists(atPath: destFileURL.path) {
                            try? fileManager.removeItem(at: destFileURL)
                        }
                        
                        let currentName = item.source.lastPathComponent
                        await MainActor.run {
                            self.currentItemName = item.relative
                            self.statusMessage = L.tr("Архивация [\(index + 1)/\(total)]: \(currentName)", "Archiving [\(index + 1)/\(total)]: \(currentName)", lang: L.current)
                        }
                        
                        do {
                            try await self.runArchiveCommand(
                                filesToArchive: [currentName],
                                workingDirectory: item.source.deletingLastPathComponent(),
                                outputArchiveURL: destFileURL,
                                format: format,
                                compression: compression,
                                password: password,
                                encryptHeader: encryptHeader
                            )
                            
                            if await self.token.isCancelled {
                                try? fileManager.removeItem(at: destFileURL)
                                break
                            }
                            
                            if checkIntegrity && (format == .sevenZip || format == .zip) {
                                let verified = try await self.testArchiveIntegrity(archiveURL: destFileURL, password: password)
                                if !verified {
                                    try? fileManager.removeItem(at: destFileURL)
                                    let msg = "Ошибка проверки целостности для \(destFileURL.lastPathComponent)"
                                    self.log("⚠️ \(msg)")
                                    await queue.recordFailure(msg)
                                    continue
                                }
                            }
                            
                            let currentDone = await queue.incrementCompleted()
                            let failedSoFar = await queue.failedCount
                            let finishedSoFar = currentDone + failedSoFar
                            
                            await MainActor.run {
                                self.processedCount = currentDone
                                self.progressFraction = Double(finishedSoFar) / Double(max(1, total))
                            }
                        } catch {
                            try? fileManager.removeItem(at: destFileURL)
                            if await self.token.isCancelled {
                                break
                            }
                            let msg = "Ошибка архивации \(item.relative): \(error.localizedDescription)"
                            self.log(msg)
                            await queue.recordFailure(msg)
                            let failedSoFar = await queue.failedCount
                            let doneSoFar = await queue.getCompletedCount()
                            await MainActor.run {
                                self.progressFraction = Double(doneSoFar + failedSoFar) / Double(max(1, total))
                            }
                        }
                    }
                }
            }
        }
        
        // Re-enable indexing for the folder now that batch processing is complete
        try? fileManager.removeItem(at: noIndexURL)
        
        if await token.isCancelled {
            log("Архивация остановлена пользователем.")
            return
        }
        
        let failed = await queue.failedCount
        if failed > 0 {
            let firstErr = await queue.firstErrorMessage ?? ""
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr(
                    "Завершено с ошибками: \(failed) из \(total) файлов не удалось упаковать. \(firstErr)",
                    "Completed with errors: \(failed) of \(total) files failed to archive. \(firstErr)",
                    lang: L.current
                )
                self.lastResultDestination = outRoot
            }
            log("Раздельная архивация завершена с ошибками (\(failed) из \(total)). Результат в: \(outRoot.path)")
        } else {
            await MainActor.run {
                self.lastResultDestination = outRoot
            }
            log("Раздельная архивация завершена. Результат в: \(outRoot.path)")
        }
    }
    
    // MARK: - Integrity Verification (7za t)
    
    private func testArchiveIntegrity(archiveURL: URL, password: String?) async throws -> Bool {
        let sevenZip = ProcessRunner.shared.sevenZipPath
        var args = ["t", archiveURL.path, "-bd", "-y"]
        if let pwd = password, !pwd.isEmpty {
            args.append("-p\(pwd)")
        } else {
            args.append("-p-")
        }
        
        let result = try await ProcessRunner.shared.run(executable: sevenZip, arguments: args)
        return result.exitCode == 0
    }
    
    // MARK: - Extraction
    
    func extract(
        sourceURL: URL,
        destinationParentURL: URL?,
        password: String?,
        threadCount: Int = 4,
        checkIntegrity: Bool = true
    ) async {
        await MainActor.run {
            self.isRunning = true
            self.isPaused = false
            self.isCancelled = false
            self.progressFraction = 0.0
            self.processedCount = 0
            self.totalCount = 0
            self.logEntries.removeAll()
            self.hasError = false
            self.errorMessage = ""
            self.lastResultDestination = nil
            self.statusMessage = L.tr("Подготовка к распаковке...", "Preparing to extract...", lang: L.current)
            self.concurrency = threadCount
            self.verifyIntegrity = checkIntegrity
            self.startTime = Date()
        }
        await token.reset()
        
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: sourceURL.path, isDirectory: &isDir)
        
        let targetDir = destinationParentURL ?? sourceURL.deletingLastPathComponent()
        
        if isDir.boolValue {
            await extractArchivesInFolder(
                sourceDir: sourceURL,
                targetParentDir: targetDir,
                password: password,
                threadCount: threadCount
            )
        } else {
            await extractSingleArchive(
                archiveURL: sourceURL,
                targetParentDir: targetDir,
                password: password
            )
        }
        
        let duration = Date().timeIntervalSince(self.startTime ?? Date())
        let durationStr = formatDuration(duration)
        
        await MainActor.run {
            self.isRunning = false
            self.isPaused = false
            if self.isCancelled {
                self.statusMessage = L.tr("Операция остановлена", "Operation stopped", lang: L.current)
                NotificationManager.shared.notifyCompletion(
                    title: "Kapsa",
                    subtitle: L.tr("Распаковка остановлена", "Extraction stopped", lang: L.current),
                    body: L.tr("Обработано \(self.processedCount) из \(self.totalCount) архивов.", "Processed \(self.processedCount) of \(self.totalCount) archives.", lang: L.current)
                )
            } else if !self.hasError {
                self.statusMessage = L.tr("Распаковка успешно завершена! (\(durationStr))", "Extraction completed! (\(durationStr))", lang: L.current)
                self.progressFraction = 1.0
                NotificationManager.shared.notifyCompletion(
                    title: "Kapsa",
                    subtitle: L.tr("Распаковка успешно завершена!", "Extraction completed!", lang: L.current),
                    body: L.tr("Успешно распаковано \(self.totalCount) архивов за \(durationStr).", "Successfully extracted \(self.totalCount) archives in \(durationStr).", lang: L.current)
                )
            }
        }
    }
    
    private func extractSingleArchive(
        archiveURL: URL,
        targetParentDir: URL,
        password: String?
    ) async {
        let baseName = archiveURL.deletingPathExtension().lastPathComponent
        let outDir = targetParentDir.appendingPathComponent("\(baseName)_extracted")
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        
        await MainActor.run {
            self.totalCount = 1
            self.currentItemName = archiveURL.lastPathComponent
            self.statusMessage = L.tr("Распаковка архива \(archiveURL.lastPathComponent)...", "Extracting \(archiveURL.lastPathComponent)...", lang: L.current)
        }
        log("Распаковка: \(archiveURL.path) -> \(outDir.path)")
        
        do {
            try await runExtractCommand(
                archiveURL: archiveURL,
                destinationURL: outDir,
                password: password
            )
            
            if await token.isCancelled { return }
            
            await MainActor.run {
                self.processedCount = 1
                self.progressFraction = 1.0
                self.lastResultDestination = outDir
            }
            log("Архив успешно распакован в: \(outDir.path)")
        } catch {
            if await token.isCancelled { return }
            // Remove empty output directory on failure
            if let contents = try? FileManager.default.contentsOfDirectory(atPath: outDir.path), contents.isEmpty {
                try? FileManager.default.removeItem(at: outDir)
            }
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("Ошибка распаковки: \(error.localizedDescription)", "Extraction error: \(error.localizedDescription)", lang: L.current)
            }
            log("ОШИБКА: \(error.localizedDescription)")
        }
    }
    
    private func extractArchivesInFolder(
        sourceDir: URL,
        targetParentDir: URL,
        password: String?,
        threadCount: Int
    ) async {
        let baseName = sourceDir.lastPathComponent
        let fileManager = FileManager.default
        let subpaths = (try? fileManager.subpathsOfDirectory(atPath: sourceDir.path)) ?? []
        
        var archives: [(relative: String, url: URL)] = []
        for rel in subpaths {
            if rel.hasPrefix(".") || rel.contains("/.") { continue }
            let fullURL = sourceDir.appendingPathComponent(rel)
            if ArchiveFormat.detect(from: fullURL) != nil {
                archives.append((relative: rel, url: fullURL))
            }
        }
        
        let total = archives.count
        if total == 0 {
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr("В выбранной папке не найдено архивов (.zip, .7z, .rar).", "No archives (.zip, .7z, .rar) found in the selected folder.", lang: L.current)
            }
            log("ОШИБКА: В выбранной папке архивы не найдены.")
            return
        }
        
        let outDir = targetParentDir.appendingPathComponent("\(baseName)_extracted")
        try? fileManager.createDirectory(at: outDir, withIntermediateDirectories: true)
        
        await MainActor.run {
            self.totalCount = total
            self.processedCount = 0
            self.statusMessage = L.tr("Найдено архивов: \(total)", "Archives found: \(total)", lang: L.current)
        }
        log("Найдено архивов для распаковки: \(total)")
        
        let workerCount = max(1, min(threadCount, total))
        log("Запуск параллельной распаковки в \(workerCount) потоков...")
        
        let queue = WorkerQueue(total: total)
        
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<workerCount {
                group.addTask {
                    while true {
                        // Use actor-isolated token — safe from any concurrent Task
                        if await self.token.isCancelled { break }
                        
                        while await self.token.shouldWait() {
                            try? await Task.sleep(nanoseconds: 200_000_000)
                        }
                        if await self.token.isCancelled { break }
                        
                        guard let index = await queue.getNextIndex() else {
                            break
                        }
                        
                        let item = archives[index]
                        let relativeDir = (item.relative as NSString).deletingLastPathComponent
                        let targetSubDir = relativeDir.isEmpty ? outDir : outDir.appendingPathComponent(relativeDir)
                        try? fileManager.createDirectory(at: targetSubDir, withIntermediateDirectories: true)
                        
                        let archName = item.url.lastPathComponent
                        await MainActor.run {
                            self.currentItemName = item.relative
                            self.statusMessage = L.tr("Распаковка [\(index + 1)/\(total)]: \(archName)", "Extracting [\(index + 1)/\(total)]: \(archName)", lang: L.current)
                        }
                        
                        do {
                            try await self.runExtractCommand(
                                archiveURL: item.url,
                                destinationURL: targetSubDir,
                                password: password
                            )
                            
                            if await self.token.isCancelled { break }
                            
                            let currentDone = await queue.incrementCompleted()
                            let failedSoFar = await queue.failedCount
                            
                            await MainActor.run {
                                self.processedCount = currentDone
                                self.progressFraction = Double(currentDone + failedSoFar) / Double(max(1, total))
                            }
                        } catch {
                            if await self.token.isCancelled { break }
                            let msg = "Ошибка распаковки \(item.relative): \(error.localizedDescription)"
                            self.log(msg)
                            await queue.recordFailure(msg)
                            let failedSoFar = await queue.failedCount
                            let doneSoFar = await queue.getCompletedCount()
                            await MainActor.run {
                                self.progressFraction = Double(doneSoFar + failedSoFar) / Double(max(1, total))
                            }
                        }
                    }
                }
            }
        }
        
        if await token.isCancelled {
            log("Распаковка остановлена пользователем.")
            return
        }
        
        let failed = await queue.failedCount
        if failed > 0 {
            let firstErr = await queue.firstErrorMessage ?? ""
            await MainActor.run {
                self.hasError = true
                self.errorMessage = L.tr(
                    "Распаковано с ошибками: \(failed) из \(total) архивов не удалось извлечь. \(firstErr)",
                    "Extracted with errors: \(failed) of \(total) archives failed to extract. \(firstErr)",
                    lang: L.current
                )
                self.lastResultDestination = outDir
            }
            log("Пакетная распаковка завершена с ошибками (\(failed) из \(total)) в: \(outDir.path)")
        } else {
            await MainActor.run {
                self.lastResultDestination = outDir
            }
            log("Пакетная распаковка завершена в: \(outDir.path)")
        }
    }
    
    // MARK: - Command execution helpers
    
    private func runArchiveCommand(
        filesToArchive: [String],
        workingDirectory: URL,
        outputArchiveURL: URL,
        format: ArchiveFormat,
        compression: CompressionLevel,
        password: String?,
        encryptHeader: Bool = false
    ) async throws {
        if format == .rar {
            guard let rarPath = ProcessRunner.shared.rarPath else {
                throw NSError(domain: "Kapsa", code: 1, userInfo: [NSLocalizedDescriptionKey: "Утилита 'rar' не найдена."])
            }
            var args = ["a", "-y", "-m\(compression.rarLevel)"]
            if let pwd = password, !pwd.isEmpty {
                args.append("-p\(pwd)")
            } else {
                args.append("-p-")
            }
            args.append(outputArchiveURL.path)
            args.append(contentsOf: filesToArchive)
            
            let result = try await ProcessRunner.shared.run(executable: rarPath, arguments: args, currentDirectoryURL: workingDirectory)
            if result.exitCode != 0 {
                throw NSError(domain: "Kapsa", code: Int(result.exitCode), userInfo: [NSLocalizedDescriptionKey: result.output])
            }
            return
        }
        
        let sevenZip = ProcessRunner.shared.sevenZipPath
        var args = [
            "a",
            "-t\(format == .zip ? "zip" : "7z")",
            "-mx\(compression.sevenZipLevel)",
            "-aoa",
            "-bd",
            "-y"
        ]
        
        if let pwd = password, !pwd.isEmpty {
            args.append("-p\(pwd)")
            if format == .sevenZip {
                if encryptHeader {
                    args.append("-mhe=on")
                } else {
                    args.append("-mhe=off")
                }
            } else if format == .zip {
                args.append("-mem=AES256")
            }
        }
        
        args.append(outputArchiveURL.path)
        args.append(contentsOf: filesToArchive)
        
        let result = try await ProcessRunner.shared.run(executable: sevenZip, arguments: args, currentDirectoryURL: workingDirectory)
        if result.exitCode != 0 {
            throw NSError(domain: "Kapsa", code: Int(result.exitCode), userInfo: [NSLocalizedDescriptionKey: result.output])
        }
    }
    
    private func friendlyExtractError(from output: String) -> String {
        let lower = output.lowercased()
        if lower.contains("wrong password") || lower.contains("can not open encrypted archive") || lower.contains("data error in encrypted file") {
            return L.tr("Неверный пароль или архив зашифрован", "Wrong password or encrypted archive", lang: L.current)
        }
        if lower.contains("cannot open the file as archive") || lower.contains("is not archive") {
            return L.tr("Файл повреждён или не является поддерживаемым архивом", "File is corrupted or not a supported archive", lang: L.current)
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func runExtractCommand(
        archiveURL: URL,
        destinationURL: URL,
        password: String?
    ) async throws {
        let ext = archiveURL.pathExtension.lowercased()
        
        if ext == "rar" || ext == "cbr" {
            let sevenZip = ProcessRunner.shared.sevenZipPath
            var args = ["x", "-o\(destinationURL.path)", "-aoa", "-bd", "-y"]
            if let pwd = password, !pwd.isEmpty {
                args.append("-p\(pwd)")
            } else {
                args.append("-p-")
            }
            args.append(archiveURL.path)
            
            let result7z = try await ProcessRunner.shared.run(executable: sevenZip, arguments: args)
            if result7z.exitCode == 0 {
                return
            }
            
            var tarArgs = ["-xf", archiveURL.path, "-C", destinationURL.path]
            if let pwd = password, !pwd.isEmpty {
                tarArgs.append("--passphrase=\(pwd)")
            }
            let resultTar = try await ProcessRunner.shared.run(executable: ProcessRunner.shared.bsdtarPath, arguments: tarArgs)
            if resultTar.exitCode != 0 {
                let msg = friendlyExtractError(from: result7z.output + "\n" + resultTar.output)
                throw NSError(domain: "Kapsa", code: Int(resultTar.exitCode), userInfo: [NSLocalizedDescriptionKey: msg])
            }
            return
        }
        
        let sevenZip = ProcessRunner.shared.sevenZipPath
        var args = [
            "x",
            "-o\(destinationURL.path)",
            "-aoa",
            "-bd",
            "-y"
        ]
        if let pwd = password, !pwd.isEmpty {
            args.append("-p\(pwd)")
        } else {
            args.append("-p-")
        }
        args.append(archiveURL.path)
        
        let result = try await ProcessRunner.shared.run(executable: sevenZip, arguments: args)
        if result.exitCode != 0 {
            let msg = friendlyExtractError(from: result.output)
            throw NSError(domain: "Kapsa", code: Int(result.exitCode), userInfo: [NSLocalizedDescriptionKey: msg])
        }
    }
}
