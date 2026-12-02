import SwiftUI
import AppKit

struct ExtractView: View {
    @ObservedObject var engine: ArchiverEngine
    
    @State private var sourceURL: URL? = nil
    @State private var destinationFolderURL: URL? = nil
    @State private var useCustomDestination: Bool = false
    @State private var password: String = ""
    
    @Binding var showProgressSheet: Bool
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Drop zone
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "arrow.up.bin.fill")
                            .foregroundColor(Theme.accentRed)
                        Text("Архив или папка с архивами")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    
                    DropZoneView(
                        title: "Перетащите архив или папку с архивами",
                        subtitle: "Поддерживаются .zip, .7z, .rar и целые структуры каталогов",
                        icon: "doc.zipper",
                        allowsMultiple: false,
                        canChooseDirectories: true,
                        canChooseFiles: true,
                        selectedURL: $sourceURL
                    )
                }
                
                // Section 2: Detection Mode Badge
                if let url = sourceURL {
                    let isDir = isDirectory(url)
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: isDir ? "folder.badge.gearshape" : "doc.zipper")
                            .font(.system(size: 20))
                            .foregroundColor(Theme.accentRed)
                            .padding(.top, 2)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(isDir ? "Пакетная распаковка структуры папок" : "Распаковка одиночного архива")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Theme.textPrimary)
                            
                            Text(isDir
                                 ? "Программа автоматически найдет все архивы (.zip, .7z, .rar) в структуре папок и восстановит исходные файлы по подкаталогам."
                                 : "Архив будет распакован в целевую папку.")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.textSecondary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Theme.glassFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.accentRed.opacity(0.4), lineWidth: 1)
                    )
                    .shadow(color: Theme.accentRedGlow, radius: 8, x: 0, y: 2)
                }
                
                // Section 3: Password Section
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "lock.shield")
                            .foregroundColor(Theme.accentRed)
                        Text("Пароль для распаковки")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        PasswordInputField(password: $password, placeholder: "Оставьте пустым, если архив без пароля")
                            .frame(maxWidth: 380)
                        
                        Text("Если архивы защищены единым паролем, укажите его здесь.")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.textSecondary)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Theme.glassFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    )
                }
                
                // Section 4: Destination Location
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Сохранить в другую папку (по умолчанию рядом с исходной)", isOn: $useCustomDestination)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.textPrimary)
                    
                    if useCustomDestination {
                        HStack(spacing: 10) {
                            Text(destinationFolderURL?.path ?? "Папка не выбрана")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(destinationFolderURL != nil ? Theme.textPrimary : Theme.textMuted)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Theme.glassFill)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Theme.glassBorder, lineWidth: 1)
                                )
                            
                            Button("Выбрать...") {
                                chooseDestination()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                
                // Section 5: Action Button
                HStack {
                    Spacer()
                    Button(action: startExtracting) {
                        HStack(spacing: 10) {
                            Image(systemName: "arrow.up.bin.fill")
                                .font(.system(size: 15, weight: .bold))
                            Text("Начать распаковку")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(sourceURL == nil ? AnyShapeStyle(Theme.glassFill) : AnyShapeStyle(Theme.redGradient))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(sourceURL == nil ? Theme.glassBorder : Theme.accentRed, lineWidth: 1)
                        )
                        .shadow(color: sourceURL == nil ? .clear : Theme.accentRedGlow, radius: 12, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)
                    .disabled(sourceURL == nil || engine.isRunning)
                }
                .padding(.top, 6)
            }
            .padding(26)
        }
        .background(Theme.backgroundGradient)
    }
    
    private func isDirectory(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)
        return isDir.boolValue
    }
    
    private func chooseDestination() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Выбрать папку для распаковки"
        if panel.runModal() == .OK {
            destinationFolderURL = panel.url
        }
    }
    
    private func startExtracting() {
        guard let source = sourceURL else { return }
        showProgressSheet = true
        
        let dest = useCustomDestination ? destinationFolderURL : nil
        let pwd = password.isEmpty ? nil : password
        
        Task {
            await engine.extract(
                sourceURL: source,
                destinationParentURL: dest,
                password: pwd
            )
        }
    }
}
