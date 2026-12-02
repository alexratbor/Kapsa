import SwiftUI
import AppKit

enum AppOperationMode: String, CaseIterable, Identifiable {
    case singleArchive = "Single Archive"
    case separateArchives = "Separate Archives (Preserve Hierarchy)"
    case extract = "Extract Archive"
    
    var id: String { rawValue }
}

struct MainView: View {
    @StateObject private var engine = ArchiverEngine()
    @AppStorage(L.storageKey) private var appLanguageRaw: String = AppLanguage.systemDefault.rawValue
    @AppStorage(Theme.storageKey) private var appearanceRaw: String = AppAppearance.dark.rawValue
    
    private var lang: AppLanguage {
        AppLanguage(rawValue: appLanguageRaw) ?? AppLanguage.systemDefault
    }
    
    private var appearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .dark
    }
    
    @State private var mode: AppOperationMode = .singleArchive
    @State private var format: ArchiveFormat = .sevenZip
    @State private var compression: CompressionLevel = .normal
    @State private var selectedURL: URL? = nil
    @State private var destinationURL: URL? = nil
    
    // Encryption
    @State private var isEncryptionEnabled: Bool = false
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var showPassword: Bool = false
    @State private var encryptHeader: Bool = false
    
    // Performance & Safety
    @State private var threadCount: Int = 4
    @State private var checkIntegrity: Bool = true
    
    // Stats
    @State private var statsText: String = L.tr("Файлы не выбраны", "No files selected")
    
    // Sheet
    @State private var showProgressSheet: Bool = false
    
    // Overwrite confirmation
    @State private var showOverwriteAlert: Bool = false
    @State private var overwriteAlertMessage: String = ""
    @State private var pendingOverwriteAction: (() -> Void)? = nil
    
    // Error alert (blocking, no action — e.g. source == destination)
    @State private var showErrorAlert: Bool = false
    @State private var errorAlertTitle: String = ""
    @State private var errorAlertMessage: String = ""
    
    var body: some View {
        ZStack {
            // Window Canvas with dark angled glass facets
            ZStack {
                Theme.windowBg
                    .ignoresSafeArea()
                
                LinearGradient(
                    colors: [Theme.ambientGlow, Color.clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                RadialGradient(
                    colors: [Theme.ambientGlow, Color.clear],
                    center: .top,
                    startRadius: 10,
                    endRadius: 360
                )
                .ignoresSafeArea()
            }
            
            VStack(spacing: 0) {
                // Top Header / Mode Switcher
                HStack(spacing: 8) {
                    Text("Kapsa")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Theme.textWhite)
                        .padding(.leading, 8)
                    
                    Spacer(minLength: 4)
                    
                    // Unified Top Mode Capsule
                    HStack(spacing: 2) {
                        ForEach([AppOperationMode.singleArchive, AppOperationMode.separateArchives, AppOperationMode.extract]) { m in
                            let isSelected = (mode == m)
                            Button(action: {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                                    mode = m
                                }
                            }) {
                                Text(displayName(for: m))
                                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                                    .foregroundColor(isSelected ? Theme.textOnAccent : Theme.textSilver)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(isSelected ? Theme.activePillFill : Color.clear)
                                    )
                                    .overlay(
                                        Capsule()
                                            .stroke(isSelected ? Theme.activePillStroke : Color.clear, lineWidth: 1.2)
                                    )
                                    .shadow(color: isSelected ? Theme.accentGlow : .clear, radius: 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(
                        Capsule()
                            .fill(Theme.pillBg)
                    )
                    .overlay(
                        Capsule()
                            .stroke(Theme.pillStroke, lineWidth: 1)
                    )
                    
                    Spacer(minLength: 4)
                    
                    // Theme Switcher (Dark / Light)
                    HStack(spacing: 2) {
                        ForEach(AppAppearance.allCases) { item in
                            let isSel = (appearance == item)
                            Button(action: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    appearanceRaw = item.rawValue
                                }
                            }) {
                                Image(systemName: item.iconName)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundColor(isSel ? Theme.textOnAccent : Theme.textSilver)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(isSel ? Theme.activePillFill : Color.clear)
                                    )
                                    .overlay(
                                        Capsule()
                                            .stroke(isSel ? Theme.activePillStroke : Color.clear, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(item == .dark
                                  ? L.tr("Тёмная тема", "Dark Theme", lang: lang)
                                  : L.tr("Светлая тема", "Light Theme", lang: lang))
                        }
                    }
                    .padding(2)
                    .background(Capsule().fill(Theme.pillBg))
                    .overlay(Capsule().stroke(Theme.pillStroke, lineWidth: 1))
                    
                    // Language Switcher (RU / EN)
                    HStack(spacing: 2) {
                        ForEach(AppLanguage.allCases) { item in
                            let isSel = (lang == item)
                            Button(action: {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                    appLanguageRaw = item.rawValue
                                }
                            }) {
                                Text(item.shortLabel)
                                    .font(.system(size: 10.5, weight: isSel ? .bold : .medium))
                                    .foregroundColor(isSel ? Theme.textOnAccent : Theme.textSilver)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 4)
                                    .background(
                                        Capsule()
                                            .fill(isSel ? Theme.activePillFill : Color.clear)
                                    )
                                    .overlay(
                                        Capsule()
                                            .stroke(isSel ? Theme.activePillStroke : Color.clear, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(2)
                    .background(Capsule().fill(Theme.pillBg))
                    .overlay(Capsule().stroke(Theme.pillStroke, lineWidth: 1))
                    .padding(.trailing, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)
                
                // Central Content
                VStack(spacing: 13) {
                    // Hero Drop Zone
                    HeroDropZoneView(
                        selectedURL: $selectedURL,
                        mode: mode,
                        lang: lang,
                        onBrowse: browseFiles
                    )
                    .frame(height: 165)
                    .padding(.horizontal, 22)
                    
                    // Format & Compression Selector Row
                    if mode != .extract {
                        HStack(spacing: 12) {
                            FormatSelectorView(selectedFormat: $format)
                            
                            // Compression Selector Capsule
                            HStack(spacing: 2) {
                                ForEach(CompressionLevel.allCases) { lvl in
                                    let isSel = (compression == lvl)
                                    Button(action: {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                                            compression = lvl
                                        }
                                    }) {
                                        Text(lvl.title(for: lang))
                                            .font(.system(size: 12, weight: isSel ? .bold : .medium))
                                            .foregroundColor(isSel ? Theme.textOnAccent : Theme.textSilver)
                                            .padding(.horizontal, 11)
                                            .padding(.vertical, 6)
                                            .background(
                                                Capsule().fill(isSel ? Theme.activePillFill : Color.clear)
                                            )
                                            .overlay(
                                                Capsule().stroke(isSel ? Theme.activePillStroke : Color.clear, lineWidth: 1.2)
                                            )
                                            .shadow(color: isSel ? Theme.accentGlow : .clear, radius: 6)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(4)
                            .background(Capsule().fill(Theme.pillBg))
                            .overlay(Capsule().stroke(Theme.pillStroke, lineWidth: 1))
                        }
                        .transition(.opacity.combined(with: .scale))
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.up.bin.fill")
                                .foregroundColor(Theme.neonRed)
                            Text(L.tr("Распаковка одного архива или целой папки с архивами", "Extract a single archive or a folder of archives", lang: lang))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Theme.textSilver)
                        }
                        .padding(.vertical, 7)
                        .padding(.horizontal, 16)
                        .background(Capsule().fill(Theme.pillBg))
                        .overlay(Capsule().stroke(Theme.pillStroke, lineWidth: 1))
                        .transition(.opacity.combined(with: .scale))
                    }
                    
                    // Encryption / Password Row
                    if mode == .extract {
                        HStack(spacing: 10) {
                            Image(systemName: "lock.shield")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.neonRed)
                            
                            Text(L.tr("Пароль архива:", "Archive password:", lang: lang))
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Theme.textWhite)
                            
                            HStack(spacing: 8) {
                                if showPassword {
                                    TextField(L.tr("Если задан...", "If protected..."), text: $password)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundColor(Theme.textWhite)
                                        .frame(width: 140)
                                } else {
                                    SecureField(L.tr("Если задан...", "If protected..."), text: $password)
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundColor(Theme.textWhite)
                                        .frame(width: 140)
                                }
                                
                                Button(action: { showPassword.toggle() }) {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(showPassword ? Theme.neonRed : Theme.textSilver)
                                }
                                .buttonStyle(.plain)
                                .help(showPassword ? L.tr("Скрыть пароль", "Hide password", lang: lang) : L.tr("Показать пароль", "Show password", lang: lang))
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Theme.pillBg)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(password.isEmpty ? Theme.pillStroke : Theme.neonRed.opacity(0.8), lineWidth: 1)
                            )
                        }
                    } else {
                        VStack(spacing: 4) {
                            HStack(spacing: 10) {
                                Text(L.tr("Шифрование AES-256", "AES-256 Encryption", lang: lang))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(Theme.textWhite)
                                
                                Toggle("", isOn: $isEncryptionEnabled)
                                    .labelsHidden()
                                    .toggleStyle(SwitchToggleStyle(tint: Theme.neonRed))
                                    .shadow(color: isEncryptionEnabled ? Theme.neonRedGlow : .clear, radius: 6)
                                
                                if isEncryptionEnabled {
                                    // Password Input
                                    HStack(spacing: 6) {
                                        Image(systemName: "lock.fill")
                                            .font(.system(size: 11))
                                            .foregroundColor(Theme.neonRed)
                                        
                                        if showPassword {
                                            TextField(L.tr("Пароль", "Password", lang: lang), text: $password)
                                                .textFieldStyle(.plain)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundColor(Theme.textWhite)
                                                .frame(width: 90)
                                        } else {
                                            SecureField(L.tr("Пароль", "Password", lang: lang), text: $password)
                                                .textFieldStyle(.plain)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundColor(Theme.textWhite)
                                                .frame(width: 90)
                                        }
                                        
                                        Button(action: { showPassword.toggle() }) {
                                            Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                                .font(.system(size: 11))
                                                .foregroundColor(showPassword ? Theme.neonRed : Theme.textSilver)
                                        }
                                        .buttonStyle(.plain)
                                        .help(showPassword ? L.tr("Скрыть пароль", "Hide password", lang: lang) : L.tr("Показать пароль", "Show password", lang: lang))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.pillBg))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(password.isEmpty ? Theme.pillStroke : Theme.neonRed.opacity(0.8), lineWidth: 1)
                                    )
                                    
                                    // Repeat Password Input
                                    HStack(spacing: 6) {
                                        Image(systemName: "arrow.triangle.2.circlepath")
                                            .font(.system(size: 11))
                                            .foregroundColor(confirmPassword.isEmpty ? Theme.textMuted : (passwordsMatch ? .green : Theme.neonRed))
                                        
                                        if showPassword {
                                            TextField(L.tr("Повтор", "Confirm", lang: lang), text: $confirmPassword)
                                                .textFieldStyle(.plain)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundColor(Theme.textWhite)
                                                .frame(width: 90)
                                        } else {
                                            SecureField(L.tr("Повтор", "Confirm", lang: lang), text: $confirmPassword)
                                                .textFieldStyle(.plain)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundColor(Theme.textWhite)
                                                .frame(width: 90)
                                        }
                                        
                                        if !confirmPassword.isEmpty {
                                            Image(systemName: passwordsMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                                                .font(.system(size: 11))
                                                .foregroundColor(passwordsMatch ? .green : Theme.neonRed)
                                        }
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.pillBg))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(
                                                confirmPassword.isEmpty ? Theme.pillStroke : (passwordsMatch ? Color.green.opacity(0.7) : Theme.neonRed.opacity(0.9)),
                                                lineWidth: 1
                                            )
                                    )
                                } else {
                                    HStack(spacing: 6) {
                                        Image(systemName: "lock.fill")
                                            .font(.system(size: 11))
                                            .foregroundColor(Theme.textMuted)
                                        Text("••••••••")
                                            .font(.system(size: 12, design: .monospaced))
                                            .foregroundColor(Theme.textMuted)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(Theme.pillBg.opacity(0.5)))
                                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.pillStroke.opacity(0.4), lineWidth: 1))
                                }
                            }
                            
                            if isEncryptionEnabled && !confirmPassword.isEmpty && !passwordsMatch {
                                HStack(spacing: 4) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.system(size: 10))
                                    Text(L.tr("Пароли не совпадают", "Passwords do not match", lang: lang))
                                        .font(.system(size: 11, weight: .medium))
                                }
                                .foregroundColor(Theme.neonRed)
                                .transition(.opacity)
                            }
                            
                            // Password strength indicator
                            if isEncryptionEnabled && !password.isEmpty {
                                HStack(spacing: 6) {
                                    // 3 segments
                                    ForEach(1...3, id: \.self) { level in
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(passwordStrength >= level ? strengthColor(passwordStrength) : Theme.trackBg)
                                            .frame(width: 28, height: 3)
                                            .animation(.easeInOut(duration: 0.2), value: passwordStrength)
                                    }
                                    Text(strengthLabel(passwordStrength))
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundColor(strengthColor(passwordStrength))
                                        .animation(.easeInOut, value: passwordStrength)
                                    if passwordTooShort {
                                        Text(L.tr("· мин. 8 символов", "· min. 8 chars", lang: lang))
                                            .font(.system(size: 10))
                                            .foregroundColor(Theme.textMuted)
                                    }
                                }
                                .transition(.opacity)
                            }
                            
                            // Header Encryption toggle for 7-Zip
                            if isEncryptionEnabled && format == .sevenZip {
                                HStack(spacing: 8) {
                                    Toggle(isOn: $encryptHeader) {
                                        HStack(spacing: 5) {
                                            Image(systemName: encryptHeader ? "lock.doc.fill" : "iphone.and.arrow.forward")
                                                .font(.system(size: 10))
                                                .foregroundColor(encryptHeader ? Theme.neonRed : .green)
                                            Text(L.tr("Шифровать имена файлов", "Encrypt file names", lang: lang))
                                                .font(.system(size: 11, weight: .medium))
                                                .foregroundColor(Theme.textSilver)
                                            Text(encryptHeader ? L.tr("(скрыть структуру)", "(hide structure)", lang: lang) : L.tr("(совместимо с iOS)", "(iOS compatible)", lang: lang))
                                                .font(.system(size: 10, weight: encryptHeader ? .regular : .semibold))
                                                .foregroundColor(encryptHeader ? Theme.textMuted : .green)
                                        }
                                    }
                                    .toggleStyle(SwitchToggleStyle(tint: Theme.neonRed))
                                    .scaleEffect(0.78)
                                    .help(encryptHeader
                                          ? L.tr("Имена файлов внутри 7z будут зашифрованы (может не открываться встроенным просмотрщиком iOS).", "File names inside 7z will be encrypted (may not open in the built-in iOS Files app).", lang: lang)
                                          : L.tr("Имена файлов видны, но всё содержимое надёжно зашифровано AES-256 (открывается на iPhone и в облаках).", "File names remain visible while contents are encrypted with AES-256 (compatible with iPhone & cloud drives).", lang: lang))
                                }
                                .padding(.top, 1)
                                .transition(.opacity)
                            }
                        }
                    }
                    
                    // Destination Folder Selection Row
                    HStack(spacing: 10) {
                        Image(systemName: destinationURL == nil ? "folder" : "folder.fill")
                            .font(.system(size: 13))
                            .foregroundColor(destinationURL == nil ? Theme.textMuted : Theme.neonRed)
                            .shadow(color: destinationURL == nil ? .clear : Theme.neonRedGlow, radius: 5)
                        
                        Text(L.tr("Сохранить в:", "Save to:", lang: lang))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(Theme.textWhite)
                        
                        HStack(spacing: 8) {
                            Text(destinationURL?.lastPathComponent ?? L.tr("Рядом с исходным файлом", "Next to source item", lang: lang))
                                .font(.system(size: 12, weight: destinationURL != nil ? .semibold : .regular))
                                .foregroundColor(destinationURL != nil ? Theme.textWhite : Theme.textSilver)
                                .lineLimit(1)
                                .truncationMode(.middle)
                            
                            if destinationURL != nil {
                                Button(action: {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        destinationURL = nil
                                    }
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 12))
                                        .foregroundColor(Theme.textMuted)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Theme.pillBg)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(destinationURL != nil ? Theme.neonRed.opacity(0.7) : Theme.pillStroke, lineWidth: 1)
                        )
                        .help(destinationURL?.path ?? L.tr("Сохраняет результат рядом с выбранным файлом или папкой", "Saves output next to the selected file or folder", lang: lang))
                        
                        Button(action: chooseDestinationFolder) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.up.forward.app")
                                    .font(.system(size: 10))
                                Text(destinationURL == nil ? L.tr("Выбрать...", "Choose...", lang: lang) : L.tr("Изменить...", "Change...", lang: lang))
                            }
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Theme.textWhite)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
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
                    }
                    
                    // Multi-threading & Integrity Row
                    HStack(spacing: 16) {
                        // Multi-threading pills
                        HStack(spacing: 6) {
                            Image(systemName: "cpu")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.neonRed)
                            Text(L.tr("Потоки:", "Threads:", lang: lang))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Theme.textSilver)
                            
                            HStack(spacing: 3) {
                                ForEach([1, 2, 4, 8], id: \.self) { count in
                                    let isSel = (threadCount == count)
                                    Button(action: {
                                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                                            threadCount = count
                                        }
                                    }) {
                                        Text("\(count)")
                                            .font(.system(size: 11, weight: isSel ? .bold : .medium))
                                            .foregroundColor(isSel ? Theme.textOnAccent : Theme.textSilver)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background(
                                                Capsule()
                                                    .fill(isSel ? Theme.activePillFill : Color.clear)
                                            )
                                            .overlay(
                                                Capsule()
                                                    .stroke(isSel ? Theme.activePillStroke : Color.clear, lineWidth: 1)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(2)
                            .background(Capsule().fill(Theme.pillBg))
                            .overlay(Capsule().stroke(Theme.pillStroke, lineWidth: 1))
                        }
                        
                        // Integrity Test Toggle
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.shield.fill")
                                .font(.system(size: 12))
                                .foregroundColor(checkIntegrity ? Theme.neonRed : Theme.textMuted)
                                .shadow(color: checkIntegrity ? Theme.neonRedGlow : .clear, radius: 4)
                            
                            Toggle(L.tr("Проверка CRC32 / SHA256", "Verify CRC32 / SHA256", lang: lang), isOn: $checkIntegrity)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(Theme.textSilver)
                                .toggleStyle(SwitchToggleStyle(tint: Theme.neonRed))
                                .scaleEffect(0.85)
                        }
                    }
                    .padding(.top, 2)
                }
                
                Spacer()
                
                // Footer Bar
                VStack(spacing: 0) {
                    Rectangle()
                        .frame(height: 1)
                        .foregroundColor(Theme.divider)
                    
                    HStack(spacing: 16) {
                        // Progress Percentage
                        Text("\(Int(engine.progressFraction * 100))%")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(Theme.textWhite)
                            .frame(width: 40, alignment: .leading)
                        
                        // Progress Line
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Theme.trackBg)
                                    .frame(height: 4)
                                
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Theme.actionButtonGradient)
                                    .frame(width: max(0, min(geo.size.width * CGFloat(engine.progressFraction), geo.size.width)), height: 4)
                                    .shadow(color: Theme.accentGlow, radius: 4, x: 0, y: 1)
                            }
                            .frame(height: 4)
                            .padding(.top, 7)
                        }
                        .frame(maxWidth: 190)
                        .frame(height: 18)
                        
                        Spacer()
                        
                        // File stats
                        Text(statsText)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundColor(Theme.textSilver)
                            .lineLimit(1)
                        
                        // Action Button
                        Button(action: startAction) {
                            Text(mode == .extract ? L.tr("Распаковать", "Extract Now", lang: lang) : L.tr("Архивировать", "Archive Now", lang: lang))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor((selectedURL == nil || !isPasswordValid) ? Theme.textSilver : Theme.textOnAccent)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill((selectedURL == nil || !isPasswordValid) ? AnyShapeStyle(Theme.pillBg) : AnyShapeStyle(Theme.actionButtonGradient))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke((selectedURL == nil || !isPasswordValid) ? Theme.pillStroke : Theme.activePillStroke, lineWidth: 1)
                                )
                                .shadow(color: (selectedURL == nil || !isPasswordValid) ? .clear : Theme.accentGlow, radius: 6, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedURL == nil || engine.isRunning || !isPasswordValid)
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(Theme.footerBg)
                }
            }
        }
        .frame(width: 660, height: 570)
        .preferredColorScheme(appearance == .dark ? .dark : .light)
        .onChange(of: selectedURL) { newURL in
            if let url = newURL, ArchiveFormat.detect(from: url) != nil {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                    mode = .extract
                }
            }
            updateStats()
        }
        .onChange(of: appLanguageRaw) { _ in
            updateStats()
        }
        .sheet(isPresented: $showProgressSheet) {
            ProgressSheetView(engine: engine) {
                showProgressSheet = false
            }
        }
        .alert(L.tr("Файл уже существует", "Already Exists", lang: lang), isPresented: $showOverwriteAlert) {
            Button(L.tr("Перезаписать", "Overwrite", lang: lang), role: .destructive) {
                pendingOverwriteAction?()
                pendingOverwriteAction = nil
            }
            Button(L.tr("Отмена", "Cancel", lang: lang), role: .cancel) {
                pendingOverwriteAction = nil
            }
        } message: {
            Text(overwriteAlertMessage)
        }
        .alert(errorAlertTitle, isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorAlertMessage)
        }
    }
    
    private var passwordsMatch: Bool {
        return !password.isEmpty && password == confirmPassword
    }
    
    private var passwordTooShort: Bool {
        return !password.isEmpty && password.count < 8
    }
    
    /// Strength: 0 = none, 1 = weak, 2 = medium, 3 = strong
    private var passwordStrength: Int {
        guard password.count >= 8 else { return password.isEmpty ? 0 : 1 }
        var score = 1
        if password.count >= 12 { score += 1 }
        let hasUpper = password.range(of: "[A-Z]", options: .regularExpression) != nil
        let hasDigit = password.range(of: "[0-9]", options: .regularExpression) != nil
        let hasSymbol = password.range(of: "[^a-zA-Z0-9]", options: .regularExpression) != nil
        if hasUpper && hasDigit { score += 1 }
        if hasSymbol { score = min(score + 1, 3) }
        return min(score, 3)
    }
    
    private var isPasswordValid: Bool {
        if mode == .extract { return true }
        if !isEncryptionEnabled { return true }
        return passwordsMatch && !passwordTooShort
    }
    
    private func strengthLabel(_ strength: Int) -> String {
        switch strength {
        case 1: return L.tr("Слабый", "Weak", lang: lang)
        case 2: return L.tr("Средний", "Medium", lang: lang)
        case 3: return L.tr("Надёжный", "Strong", lang: lang)
        default: return ""
        }
    }
    
    private func strengthColor(_ strength: Int) -> Color {
        switch strength {
        case 1: return Theme.neonRed
        case 2: return .orange
        case 3: return .green
        default: return .clear
        }
    }
    
    private func displayName(for m: AppOperationMode) -> String {
        switch m {
        case .singleArchive:
            return L.tr("Один архив", "Single Archive", lang: lang)
        case .separateArchives:
            return L.tr("Отдельные архивы", "Separate Archives", lang: lang)
        case .extract:
            return L.tr("Распаковка", "Extract", lang: lang)
        }
    }
    
    private func browseFiles() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        if panel.runModal() == .OK {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                selectedURL = panel.url
                if let url = panel.url, ArchiveFormat.detect(from: url) != nil {
                    mode = .extract
                }
            }
        }
    }
    
    private func chooseDestinationFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = L.tr("Выбрать", "Choose", lang: lang)
        panel.message = L.tr("Выберите папку для сохранения результата", "Choose destination folder", lang: lang)
        if panel.runModal() == .OK {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                destinationURL = panel.url
            }
        }
    }
    
    private func updateStats() {
        guard let url = selectedURL else {
            statsText = L.tr("Файлы не выбраны", "No files selected", lang: lang)
            return
        }
        
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue {
            let subpaths = (try? FileManager.default.subpathsOfDirectory(atPath: url.path)) ?? []
            let fileCount = subpaths.filter { !$0.hasPrefix(".") && !$0.contains("/.") }.count
            
            var totalSize: Int64 = 0
            for rel in subpaths {
                let p = url.appendingPathComponent(rel).path
                if let attrs = try? FileManager.default.attributesOfItem(atPath: p),
                   let s = attrs[.size] as? Int64 {
                    totalSize += s
                }
            }
            let formattedSize = ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
            statsText = "\(L.filesCount(fileCount, lang: lang)) • \(formattedSize)"
        } else {
            let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
            let formattedSize = ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
            statsText = "\(L.filesCount(1, lang: lang)) • \(formattedSize)"
        }
    }
    
    private func startAction() {
        guard let source = selectedURL else { return }
        
        // Check RAR binary before launching progress sheet
        if mode != .extract && format == .rar && ProcessRunner.shared.rarPath == nil {
            errorAlertTitle = L.tr("Утилита RAR не найдена", "RAR Utility Not Found", lang: lang)
            errorAlertMessage = L.tr(
                "Для создания RAR-архивов требуется установленная утилита 'rar' (/usr/local/bin/rar или /opt/homebrew/bin/rar).\n\nВыберите формат 7-Zip или ZIP.",
                "Creating RAR archives requires the 'rar' CLI tool (/usr/local/bin/rar or /opt/homebrew/bin/rar).\n\nPlease select 7-Zip or ZIP instead.",
                lang: lang
            )
            showErrorAlert = true
            return
        }
        
        // In extract mode, password field is always active regardless of isEncryptionEnabled toggle
        let pwd: String? = (mode == .extract ? !password.isEmpty : (isEncryptionEnabled && !password.isEmpty)) ? password : nil
        let targetDest = destinationURL
        let threads = threadCount
        let verify = checkIntegrity
        let encHdr = encryptHeader
        let compr = compression
        let targetDir = destinationURL ?? source.deletingLastPathComponent()
        
        // Check destination folder == source folder (would archive into itself)
        if mode != .extract {
            let normalizedSource = source.standardizedFileURL.path
            let normalizedDest = targetDir.standardizedFileURL.path
            if normalizedDest == normalizedSource || normalizedDest.hasPrefix(normalizedSource + "/") {
                errorAlertTitle = L.tr("Недопустимая папка назначения", "Invalid Destination Folder", lang: lang)
                errorAlertMessage = L.tr(
                    "Папка назначения совпадает с исходной папкой или находится внутри неё.\n\nЭто может привести к ошибке или повреждению данных. Выберите другую папку назначения.",
                    "The destination folder is the same as or inside the source folder.\n\nThis could cause errors or data corruption. Please choose a different destination folder.",
                    lang: lang
                )
                showErrorAlert = true
                return
            }
        }
        
        // Check available disk space
        if let diskError = engine.checkDiskSpace(sourceURL: source, destinationURL: targetDir) {
            errorAlertTitle = L.tr("Недостаточно места на диске", "Insufficient Disk Space", lang: lang)
            errorAlertMessage = diskError
            showErrorAlert = true
            return
        }
        
        // Check for existing output file/folder before launching
        let folderName = source.lastPathComponent
        if mode == .singleArchive {
            let destPath = targetDir.appendingPathComponent("\(folderName).\(format.fileExtension)").path
            if FileManager.default.fileExists(atPath: destPath) {
                overwriteAlertMessage = L.tr(
                    "Архив «\(folderName).\(format.fileExtension)» уже существует в папке назначения.\n\nПерезапись безвозвратно заменит существующий файл.",
                    "Archive \"\(folderName).\(format.fileExtension)\" already exists in the destination folder.\n\nOverwriting will permanently replace the existing file.",
                    lang: lang
                )
                pendingOverwriteAction = {
                    launchArchiving(source: source, pwd: pwd, targetDest: targetDest, threads: threads, verify: verify, encryptHdr: encHdr, compr: compr)
                }
                showOverwriteAlert = true
                return
            }
        } else if mode == .separateArchives {
            let outRoot = targetDir.appendingPathComponent("\(folderName)_archived")
            if let contents = try? FileManager.default.contentsOfDirectory(atPath: outRoot.path), !contents.isEmpty {
                overwriteAlertMessage = L.tr(
                    "Папка «\(outRoot.lastPathComponent)» уже существует и не пуста.\n\nСовпадающие архивы внутри неё будут перезаписаны.",
                    "Folder \"\(outRoot.lastPathComponent)\" already exists and is not empty.\n\nMatching archives inside it will be overwritten.",
                    lang: lang
                )
                pendingOverwriteAction = {
                    launchArchiving(source: source, pwd: pwd, targetDest: targetDest, threads: threads, verify: verify, encryptHdr: encHdr, compr: compr)
                }
                showOverwriteAlert = true
                return
            }
        } else if mode == .extract {
            let baseName = source.deletingPathExtension().lastPathComponent
            var isDir: ObjCBool = false
            FileManager.default.fileExists(atPath: source.path, isDirectory: &isDir)
            let outName = isDir.boolValue ? "\(folderName)_extracted" : "\(baseName)_extracted"
            let outDir = targetDir.appendingPathComponent(outName)
            if let contents = try? FileManager.default.contentsOfDirectory(atPath: outDir.path), !contents.isEmpty {
                overwriteAlertMessage = L.tr(
                    "Папка «\(outDir.lastPathComponent)» уже существует и не пуста.\n\nСовпадающие файлы внутри неё будут перезаписаны.",
                    "Folder \"\(outDir.lastPathComponent)\" already exists and is not empty.\n\nMatching files inside it will be overwritten.",
                    lang: lang
                )
                pendingOverwriteAction = {
                    launchArchiving(source: source, pwd: pwd, targetDest: targetDest, threads: threads, verify: verify, encryptHdr: encHdr, compr: compr)
                }
                showOverwriteAlert = true
                return
            }
        }
        
        launchArchiving(source: source, pwd: pwd, targetDest: targetDest, threads: threads, verify: verify, encryptHdr: encHdr, compr: compr)
    }
    
    private func launchArchiving(source: URL, pwd: String?, targetDest: URL?, threads: Int, verify: Bool, encryptHdr: Bool, compr: CompressionLevel) {
        showProgressSheet = true
        Task {
            if mode == .extract {
                await engine.extract(
                    sourceURL: source,
                    destinationParentURL: targetDest,
                    password: pwd,
                    threadCount: threads,
                    checkIntegrity: verify
                )
            } else {
                let archiveMode: ArchiveMode = (mode == .singleArchive) ? .singleFolder : .separateFiles
                await engine.archive(
                    sourceURL: source,
                    destinationParentURL: targetDest,
                    mode: archiveMode,
                    format: format,
                    compression: compr,
                    password: pwd,
                    threadCount: threads,
                    checkIntegrity: verify,
                    encryptHeader: encryptHdr
                )
            }
        }
    }
}
