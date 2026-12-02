import SwiftUI
import AppKit

struct HeroDropZoneView: View {
    @Binding var selectedURL: URL?
    let mode: AppOperationMode
    let lang: AppLanguage
    let onBrowse: () -> Void
    
    @AppStorage(Theme.storageKey) private var appearanceRaw: String = AppAppearance.dark.rawValue
    @State private var isTargeted: Bool = false
    
    var body: some View {
        ZStack {
            // Dashed Border Container
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    RadialGradient(
                        colors: [
                            isTargeted ? Theme.accent.opacity(0.12) : Theme.dropZoneTop,
                            Theme.dropZoneBottom
                        ],
                        center: .center,
                        startRadius: 20,
                        endRadius: 260
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(
                            isTargeted ? Theme.dropZoneBorderActive : Theme.dropZoneBorder,
                            style: StrokeStyle(lineWidth: isTargeted ? 2 : 1.35, dash: [7, 5])
                        )
                        .shadow(color: isTargeted ? Theme.accentGlow : .clear, radius: isTargeted ? 10 : 0)
                )
            
            VStack(spacing: 14) {
                if let url = selectedURL {
                    // Selected file/folder display
                    ZStack {
                        Circle()
                            .fill(Theme.neonRed.opacity(0.15))
                            .frame(width: 60, height: 60)
                            .shadow(color: Theme.neonRedGlow, radius: 10)
                        
                        Image(systemName: isDirectory(url) ? "folder.fill" : "doc.zipper")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(Theme.neonRed)
                    }
                    
                    VStack(spacing: 4) {
                        Text(url.lastPathComponent)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Theme.textWhite)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        
                        Text(url.path)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Theme.textSilver)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .padding(.horizontal, 30)
                    }
                    
                    HStack(spacing: 12) {
                        Button(L.tr("Сменить...", "Change...", lang: lang)) {
                            onBrowse()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        
                        Button(L.tr("Очистить", "Clear", lang: lang)) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedURL = nil
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(Theme.textMuted)
                        .font(.system(size: 11))
                    }
                } else {
                    // Animated Hero Illustration showing exact mode behavior
                    ModeHeroAnimationView(mode: mode)
                        .padding(.top, 2)
                    
                    // Main prompt & mode explanation
                    VStack(spacing: 4) {
                        Text(modeHeadline)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.textWhite)
                        
                        Text(modeSubtitle)
                            .font(.system(size: 11.5))
                            .foregroundColor(Theme.textSilver)
                    }
                }
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if selectedURL == nil {
                onBrowse()
            }
        }
        .onDrop(of: ["public.file-url"], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url = url {
                    DispatchQueue.main.async {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            self.selectedURL = url
                        }
                    }
                }
            }
            return true
        }
    }
    
    private var modeHeadline: String {
        switch mode {
        case .singleArchive:
            return L.tr("Вся папка → в один общий архив", "Entire folder → into one single archive", lang: lang)
        case .separateArchives:
            return L.tr("Каждый файл в папке → в отдельный архив", "Each file → into its own separate archive", lang: lang)
        case .extract:
            return L.tr("Распаковка архива с сохранением структуры", "Extract archive preserving folder structure", lang: lang)
        }
    }
    
    private var modeSubtitle: String {
        L.tr("Перетащите файлы или папку сюда, либо нажмите для выбора", "Drag and drop files or a folder here, or click to browse", lang: lang)
    }
    
    private func isDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        return isDir.boolValue
    }
}

private struct ModeHeroAnimationView: View {
    let mode: AppOperationMode
    @AppStorage(Theme.storageKey) private var appearanceRaw: String = AppAppearance.dark.rawValue
    private let cycleDuration: Double = 1.65
    
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let t = (context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycleDuration)) / cycleDuration
            let sourcePulse = pulse(t, start: 0.0, duration: 0.36)
            let particleProgress = linearProgress(t, start: 0.14, duration: 0.36)
            let particleOpacity = pulse(t, start: 0.14, duration: 0.36)
            
            HStack(spacing: 12) {
                // Source card (Folder for archive modes, Archive for extract)
                sourceCard(pulse: sourcePulse)
                
                // Animated transfer arrow + particle
                ZStack {
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Theme.tileStroke.opacity(0.70))
                    
                    Circle()
                        .fill(Theme.tileStroke.opacity(0.95))
                        .frame(width: 5.5, height: 5.5)
                        .offset(x: -14 + 28 * particleProgress)
                        .opacity(particleOpacity)
                }
                .frame(width: 34, height: 24)
                
                // Destination card(s)
                destinationView(t: t)
            }
            .frame(height: 44)
        }
    }
    
    @ViewBuilder
    private func sourceCard(pulse p: Double) -> some View {
        if mode == .extract {
            archiveTile(width: 46, height: 34, iconSize: 18, glow: 0.4 + 0.4 * p)
                .scaleEffect(1.0 - 0.08 * p)
        } else {
            folderTile(width: 46, height: 34, iconSize: 18, highlight: p)
                .scaleEffect(1.0 - 0.08 * p)
        }
    }
    
    @ViewBuilder
    private func destinationView(t: Double) -> some View {
        switch mode {
        case .singleArchive:
            let p = pulse(t, start: 0.42, duration: 0.42)
            archiveTile(width: 48, height: 34, iconSize: 19, glow: 0.5 + 0.5 * p)
                .scaleEffect(1.0 + 0.12 * p)
            
        case .separateArchives:
            let p1 = pulse(t, start: 0.36, duration: 0.30)
            let p2 = pulse(t, start: 0.49, duration: 0.30)
            let p3 = pulse(t, start: 0.62, duration: 0.30)
            
            HStack(spacing: 5) {
                archiveTile(width: 26, height: 24, iconSize: 12, glow: 0.3 + 0.7 * p1)
                    .scaleEffect(1.0 + 0.15 * p1)
                    .offset(y: -3 * p1)
                
                archiveTile(width: 26, height: 24, iconSize: 12, glow: 0.3 + 0.7 * p2)
                    .scaleEffect(1.0 + 0.15 * p2)
                    .offset(y: -3 * p2)
                
                archiveTile(width: 26, height: 24, iconSize: 12, glow: 0.3 + 0.7 * p3)
                    .scaleEffect(1.0 + 0.15 * p3)
                    .offset(y: -3 * p3)
            }
            
        case .extract:
            let p = pulse(t, start: 0.42, duration: 0.42)
            folderTile(width: 48, height: 34, iconSize: 19, highlight: p)
                .scaleEffect(1.0 + 0.12 * p)
        }
    }
    
    private func folderTile(width: CGFloat, height: CGFloat, iconSize: CGFloat, highlight: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .stroke(Theme.tileStroke.opacity(0.26 + 0.32 * highlight), lineWidth: 1.5)
                .background(
                    RoundedRectangle(cornerRadius: 9)
                        .fill(Theme.tileFill.opacity(0.05 + 0.08 * highlight))
                )
                .frame(width: width, height: height)
            
            Image(systemName: highlight > 0.25 ? "folder.fill" : "folder")
                .font(.system(size: iconSize, weight: .medium))
                .foregroundColor(Theme.tileStroke.opacity(0.68 + 0.30 * highlight))
        }
    }
    
    private func archiveTile(width: CGFloat, height: CGFloat, iconSize: CGFloat, glow: Double) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: width < 32 ? 7 : 10)
                .stroke(Theme.tileStroke.opacity(0.32 + 0.38 * glow), lineWidth: 1.5)
                .background(
                    RoundedRectangle(cornerRadius: width < 32 ? 7 : 10)
                        .fill(Theme.tileFill.opacity(0.07 + 0.10 * glow))
                )
                .frame(width: width, height: height)
                .shadow(color: Theme.accentGlow.opacity(glow), radius: width < 32 ? 4 : 6)
            
            Image(systemName: "doc.zipper")
                .font(.system(size: iconSize, weight: .bold))
                .foregroundColor(Theme.tileStroke.opacity(0.82 + 0.18 * glow))
        }
    }
    
    private func pulse(_ t: Double, start: Double, duration: Double) -> Double {
        let local = (t - start) / duration
        guard local >= 0.0 && local <= 1.0 else { return 0.0 }
        return sin(.pi * local)
    }
    
    private func linearProgress(_ t: Double, start: Double, duration: Double) -> Double {
        let local = (t - start) / duration
        return min(max(local, 0.0), 1.0)
    }
}
