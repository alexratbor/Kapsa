import SwiftUI
import AppKit

struct ProgressSheetView: View {
    @ObservedObject var engine: ArchiverEngine
    let onClose: () -> Void
    
    @AppStorage(L.storageKey) private var appLanguageRaw: String = AppLanguage.systemDefault.rawValue
    @AppStorage(Theme.storageKey) private var appearanceRaw: String = AppAppearance.dark.rawValue
    @State private var showLogs: Bool = false
    
    private var lang: AppLanguage {
        AppLanguage(rawValue: appLanguageRaw) ?? AppLanguage.systemDefault
    }
    
    private var appearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .dark
    }
    
    var body: some View {
        ZStack {
            Theme.windowBg
                .ignoresSafeArea()
            
            // Subtle ambient glow
            RadialGradient(
                colors: [
                    engine.isPaused ? Color.orange.opacity(0.12) : Theme.neonRed.opacity(0.12),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 10,
                endRadius: 360
            )
            .ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Header
                HStack(spacing: 14) {
                    let iconName: String = {
                        if engine.hasError { return "exclamationmark.triangle.fill" }
                        if engine.isCancelled { return "stop.circle.fill" }
                        if engine.isPaused { return "pause.circle.fill" }
                        if engine.isRunning { return "gearshape.2.fill" }
                        return "checkmark.circle.fill"
                    }()
                    
                    let iconColor: Color = {
                        if engine.hasError { return .red }
                        if engine.isCancelled { return .orange }
                        if engine.isPaused { return .yellow }
                        if engine.isRunning { return Theme.neonRed }
                        return .green
                    }()
                    
                    let headerTitle: String = {
                        if engine.hasError { return L.tr("Ошибка выполнения", "Operation Failed", lang: lang) }
                        if engine.isCancelled { return L.tr("Операция остановлена", "Operation Stopped", lang: lang) }
                        if engine.isPaused { return L.tr("На паузе", "Paused", lang: lang) }
                        if engine.isRunning { return L.tr("Выполняется обработка...", "Processing...", lang: lang) }
                        return L.tr("Готово!", "Done!", lang: lang)
                    }()
                    
                    ZStack {
                        Circle()
                            .fill(iconColor.opacity(0.18))
                            .frame(width: 48, height: 48)
                            .shadow(color: iconColor.opacity(0.4), radius: 8)
                        
                        Image(systemName: iconName)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(iconColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 3) {
                        Text(headerTitle)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.textWhite)
                        
                        Text(engine.statusMessage)
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textSilver)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                }
                .padding(.top, 4)
                
                // Progress Bar with neon red fill
                VStack(spacing: 8) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Theme.trackBg)
                                .frame(height: 8)
                            
                            RoundedRectangle(cornerRadius: 6)
                                .fill(engine.isPaused ? LinearGradient(colors: [.orange, .yellow], startPoint: .leading, endPoint: .trailing) : Theme.redButtonGradient)
                                .frame(width: max(0, min(geo.size.width * CGFloat(engine.progressFraction), geo.size.width)), height: 8)
                                .shadow(color: engine.isPaused ? Color.orange.opacity(0.6) : Theme.neonRedGlow, radius: 8, x: 0, y: 1)
                        }
                    }
                    .frame(height: 8)
                    
                    HStack {
                        if engine.totalCount > 0 {
                            Text(L.tr("Файлов: \(engine.processedCount) из \(engine.totalCount)", "Files: \(engine.processedCount) of \(engine.totalCount)", lang: lang))
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(Theme.textSilver)
                        }
                        
                        Spacer()
                        
                        Text("\(Int(engine.progressFraction * 100))%")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(engine.isPaused ? .yellow : Theme.neonRed)
                    }
                }
                
                // Current File info
                if !engine.currentItemName.isEmpty && engine.isRunning && !engine.isCancelled {
                    HStack(spacing: 8) {
                        Text(L.tr("Текущий файл:", "Current item:", lang: lang))
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textMuted)
                        Text(engine.currentItemName)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(Theme.textWhite)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                    }
                    .padding(10)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Theme.pillBg)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Theme.pillStroke, lineWidth: 1)
                    )
                }
                
                // Error banner if any
                if engine.hasError {
                    HStack(spacing: 10) {
                        Image(systemName: "xmark.octagon.fill")
                            .foregroundColor(.red)
                        Text(engine.errorMessage)
                            .font(.system(size: 12))
                            .foregroundColor(.red)
                        Spacer()
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.red.opacity(0.15))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.red.opacity(0.5), lineWidth: 1)
                    )
                }
                
                // Logs section with file link
                VStack(spacing: 8) {
                    HStack {
                        DisclosureGroup(L.tr("Журнал операций (\(engine.logEntries.count))", "Operation Log (\(engine.logEntries.count))", lang: lang), isExpanded: $showLogs) {
                            EmptyView()
                        }
                        .accentColor(Theme.neonRed)
                        .foregroundColor(Theme.textSilver)
                        .font(.system(size: 12))
                        
                        Spacer()
                        
                        Button(action: {
                            NSWorkspace.shared.selectFile(AppLogger.shared.logFileURL.path, inFileViewerRootedAtPath: AppLogger.shared.logFileURL.deletingLastPathComponent().path)
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "doc.text")
                                Text(L.tr("Открыть лог-файл", "Open Log File", lang: lang))
                            }
                            .font(.system(size: 11))
                            .foregroundColor(Theme.neonRed)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    if showLogs {
                        ScrollViewReader { proxy in
                            ScrollView {
                                LazyVStack(alignment: .leading, spacing: 4) {
                                    ForEach(Array(engine.logEntries.enumerated()), id: \.offset) { idx, entry in
                                        Text(entry)
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(Theme.textSilver)
                                            .id(idx)
                                    }
                                }
                                .padding(10)
                            }
                            .frame(height: 120)
                            .background(Theme.pillBg)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Theme.pillStroke, lineWidth: 1)
                            )
                            .onChange(of: engine.logEntries.count) { count in
                                if count > 0 {
                                    proxy.scrollTo(count - 1)
                                }
                            }
                        }
                    }
                }
                
                // Action Buttons
                HStack(spacing: 14) {
                    if let resultURL = engine.lastResultDestination, !engine.isRunning, !engine.isCancelled {
                        Button(action: {
                            NSWorkspace.shared.activateFileViewerSelecting([resultURL])
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "folder.fill")
                                Text(L.tr("Показать в Finder", "Show in Finder", lang: lang))
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Theme.textOnAccent)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Theme.redButtonGradient)
                            )
                            .shadow(color: Theme.neonRedGlow, radius: 8, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                    
                    Spacer()
                    
                    if engine.isRunning && !engine.isCancelled {
                        // Pause / Resume Button
                        Button(action: {
                            if engine.isPaused {
                                engine.resume()
                            } else {
                                engine.pause()
                            }
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: engine.isPaused ? "play.fill" : "pause.fill")
                                Text(engine.isPaused ? L.tr("Возобновить", "Resume", lang: lang) : L.tr("Пауза", "Pause", lang: lang))
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.textWhite)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(engine.isPaused ? Color.orange.opacity(0.2) : Theme.pillBg)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(engine.isPaused ? Color.orange : Theme.pillStroke, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        
                        // Stop Button (Clear, prominent red button)
                        Button(action: {
                            engine.stop()
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "stop.fill")
                                Text(L.tr("Остановить", "Stop", lang: lang))
                            }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(Theme.textOnAccent)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Theme.redButtonGradient)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Theme.activePillStroke, lineWidth: 1)
                            )
                            .shadow(color: Theme.neonRedGlow, radius: 8, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                    } else {
                        // Close Button
                        Button(action: onClose) {
                            Text(L.tr("Закрыть", "Close", lang: lang))
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(Theme.textWhite)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Theme.pillBg)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Theme.pillStroke, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(.defaultAction)
                    }
                }
            }
            .padding(26)
        }
        .frame(width: 540)
        .preferredColorScheme(appearance == .dark ? .dark : .light)
    }
}
