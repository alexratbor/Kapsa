import SwiftUI
import AppKit

struct ArchiveView: View {
    @ObservedObject var engine: ArchiverEngine
    
    @State private var sourceFolderURL: URL? = nil
    @State private var destinationFolderURL: URL? = nil
    @State private var useCustomDestination: Bool = false
    
    @State private var mode: ArchiveMode = .separateFiles
    @State private var format: ArchiveFormat = .sevenZip
    @State private var compression: CompressionLevel = .normal
    @State private var password: String = ""
    
    @Binding var showProgressSheet: Bool
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Source Drop Zone
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "folder.badge.gearshape")
                            .foregroundColor(Theme.accentRed)
                        Text("Исходная папка")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    
                    DropZoneView(
                        title: "Перетащите папку сюда",
                        subtitle: "или нажмите для выбора директории",
                        icon: "folder.badge.plus",
                        allowsMultiple: false,
                        canChooseDirectories: true,
                        canChooseFiles: false,
                        selectedURL: $sourceFolderURL
                    )
                }
                
                // Section 2: Mode Selector
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "square.split.2x2.fill")
                            .foregroundColor(Theme.accentRed)
                        Text("Режим архивации")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    
                    // Custom Glass Pill Switcher
                    HStack(spacing: 8) {
                        ForEach(ArchiveMode.allCases) { m in
                            Button(action: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    mode = m
                                }
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: m == .singleFolder ? "archivebox.fill" : "doc.on.doc.fill")
                                        .font(.system(size: 13))
                                    Text(m.rawValue)
                                        .font(.system(size: 13, weight: mode == m ? .bold : .medium))
                                }
                                .foregroundColor(mode == m ? .white : Theme.textSecondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .padding(.horizontal, 12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(mode == m ? Theme.accentRed : Theme.glassFill)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(mode == m ? Theme.accentRed : Theme.glassBorder, lineWidth: 1)
                                )
                                .shadow(color: mode == m ? Theme.accentRedGlow : .clear, radius: 8, x: 0, y: 2)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    
                    // Explanatory badge
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(Theme.accentRed)
                            .padding(.top, 1)
                        Text(mode.description)
                            .font(.system(size: 12))
                            .foregroundColor(Theme.textSecondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Theme.glassFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    )
                }
                
                // Section 3: Format & Compression
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundColor(Theme.accentRed)
                        Text("Параметры архивации")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Theme.textPrimary)
                    }
                    
                    VStack(spacing: 12) {
                        // Format Chips
                        HStack(spacing: 12) {
                            Text("Формат:")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.textSecondary)
                                .frame(width: 120, alignment: .leading)
                            
                            HStack(spacing: 8) {
                                ForEach(ArchiveFormat.allCases) { fmt in
                                    Button(action: {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                            format = fmt
                                        }
                                    }) {
                                        HStack(spacing: 6) {
                                            Text(fmt.rawValue)
                                                .font(.system(size: 12, weight: format == fmt ? .bold : .medium))
                                        }
                                        .foregroundColor(format == fmt ? .white : Theme.textSecondary)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(format == fmt ? Theme.accentRed : Theme.glassFill)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(format == fmt ? Theme.accentRed : Theme.glassBorder, lineWidth: 1)
                                        )
                                        .shadow(color: format == fmt ? Theme.accentRedGlow : .clear, radius: 6)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            Spacer()
                        }
                        
                        // Compression Picker
                        HStack(spacing: 12) {
                            Text("Сжатие:")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.textSecondary)
                                .frame(width: 120, alignment: .leading)
                            
                            Picker("", selection: $compression) {
                                ForEach(CompressionLevel.allCases) { lvl in
                                    Text(lvl.rawValue).tag(lvl)
                                }
                            }
                            .frame(maxWidth: 240)
                            
                            Spacer()
                        }
                        
                        // Password input
                        HStack(alignment: .top, spacing: 12) {
                            Text("Пароль:")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.textSecondary)
                                .frame(width: 120, alignment: .leading)
                                .padding(.top, 8)
                            
                            VStack(alignment: .leading, spacing: 6) {
                                PasswordInputField(password: $password, placeholder: "Опционально (единый пароль)")
                                    .frame(maxWidth: 360)
                                
                                if mode == .separateFiles && !password.isEmpty {
                                    Text("Пароль будет одинаковым для всех отдельных архивов.")
                                        .font(.system(size: 11))
                                        .foregroundColor(Theme.accentRed)
                                }
                            }
                            
                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Theme.glassFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Theme.glassBorder, lineWidth: 1)
                    )
                }
                
                // Section 4: Destination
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
                    Button(action: startArchiving) {
                        HStack(spacing: 10) {
                            Image(systemName: "archivebox.fill")
                                .font(.system(size: 15, weight: .bold))
                            Text("Начать архивацию")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(sourceFolderURL == nil ? AnyShapeStyle(Theme.glassFill) : AnyShapeStyle(Theme.redGradient))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(sourceFolderURL == nil ? Theme.glassBorder : Theme.accentRed, lineWidth: 1)
                        )
                        .shadow(color: sourceFolderURL == nil ? .clear : Theme.accentRedGlow, radius: 12, x: 0, y: 4)
                    }
                    .buttonStyle(.plain)
                    .disabled(sourceFolderURL == nil || engine.isRunning)
                }
                .padding(.top, 6)
            }
            .padding(26)
        }
        .background(Theme.backgroundGradient)
    }
    
    private func chooseDestination() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Выбрать папку"
        if panel.runModal() == .OK {
            destinationFolderURL = panel.url
        }
    }
    
    private func startArchiving() {
        guard let source = sourceFolderURL else { return }
        showProgressSheet = true
        
        let dest = useCustomDestination ? destinationFolderURL : nil
        let pwd = password.isEmpty ? nil : password
        
        Task {
            await engine.archive(
                sourceURL: source,
                destinationParentURL: dest,
                mode: mode,
                format: format,
                compression: compression,
                password: pwd
            )
        }
    }
}
