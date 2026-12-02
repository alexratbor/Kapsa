import SwiftUI
import AppKit

struct DropZoneView: View {
    let title: String
    let subtitle: String
    let icon: String
    let allowsMultiple: Bool
    let canChooseDirectories: Bool
    let canChooseFiles: Bool
    @Binding var selectedURL: URL?
    
    @State private var isTargeted: Bool = false
    
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(isTargeted ? Theme.accentRed.opacity(0.08) : Theme.glassFill)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Theme.glassGradient)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            isTargeted ? Theme.accentRed : Theme.glassBorder,
                            style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: isTargeted ? [] : [6, 4])
                        )
                )
                .shadow(
                    color: isTargeted ? Theme.accentRedGlow : Color.black.opacity(0.25),
                    radius: isTargeted ? 16 : 8,
                    x: 0,
                    y: isTargeted ? 4 : 2
                )
            
            VStack(spacing: 14) {
                if let url = selectedURL {
                    ZStack {
                        Circle()
                            .fill(Theme.accentRed.opacity(0.15))
                            .frame(width: 68, height: 68)
                            .shadow(color: Theme.accentRedGlow, radius: 10)
                        
                        Image(systemName: isDirectory(url) ? "folder.fill" : "doc.zipper")
                            .font(.system(size: 32, weight: .semibold))
                            .foregroundColor(Theme.accentRed)
                    }
                    
                    VStack(spacing: 4) {
                        Text(url.lastPathComponent)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        
                        Text(url.path)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Theme.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .padding(.horizontal, 24)
                    }
                    
                    HStack(spacing: 12) {
                        Button("Изменить...") {
                            chooseFile()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        
                        Button("Очистить") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedURL = nil
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(Theme.textMuted)
                        .font(.system(size: 12))
                    }
                    .padding(.top, 2)
                } else {
                    ZStack {
                        Circle()
                            .fill(isTargeted ? Theme.accentRed.opacity(0.2) : Color.white.opacity(0.04))
                            .frame(width: 64, height: 64)
                        
                        Image(systemName: icon)
                            .font(.system(size: 30, weight: .medium))
                            .foregroundColor(isTargeted ? Theme.accentRed : Theme.textSecondary)
                            .shadow(color: isTargeted ? Theme.accentRedGlow : .clear, radius: 8)
                    }
                    
                    VStack(spacing: 4) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.textPrimary)
                        
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textSecondary)
                    }
                    
                    Button(action: chooseFile) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                            Text("Выбрать...")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 7)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Theme.redGradient)
                        )
                        .shadow(color: Theme.accentRedGlow, radius: 8, x: 0, y: 3)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 22)
            .padding(.horizontal, 16)
        }
        .frame(minHeight: 160)
        .onDrop(of: ["public.file-url"], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url = url {
                    DispatchQueue.main.async {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            self.selectedURL = url
                        }
                    }
                }
            }
            return true
        }
    }
    
    private func isDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        return isDir.boolValue
    }
    
    private func chooseFile() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = canChooseDirectories
        panel.canChooseFiles = canChooseFiles
        panel.allowsMultipleSelection = allowsMultiple
        panel.canCreateDirectories = true
        
        if panel.runModal() == .OK {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                selectedURL = panel.url
            }
        }
    }
}
