import SwiftUI

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case dark
    case light
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        }
    }
}

enum Theme {
    static let storageKey = "kapsa_appearance"
    
    static var current: AppAppearance {
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? AppAppearance.dark.rawValue
        return AppAppearance(rawValue: raw) ?? .dark
    }
    
    static var isDark: Bool {
        current == .dark
    }
    
    // MARK: - Window Canvas
    static var windowBg: Color {
        isDark ? Color(hex: "1E2127") : Color(hex: "F5F0E8")
    }
    
    static var windowBgDark: Color {
        isDark ? Color(hex: "16181D") : Color(hex: "EBE3D6")
    }
    
    static var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: "22252C"), Color(hex: "16181D")]
                : [Color(hex: "F7F3EC"), Color(hex: "EDE5D9")],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    static var ambientGlow: Color {
        isDark ? Color.white.opacity(0.03) : Color(hex: "8C6D53").opacity(0.06)
    }
    
    // MARK: - Drop Zone
    static var dropZoneTop: Color {
        isDark ? Color(hex: "1A1D23") : Color(hex: "EFE8DC")
    }
    
    static var dropZoneBottom: Color {
        isDark ? Color(hex: "14161B") : Color(hex: "E6DDD0")
    }
    
    static var dropZoneBorder: Color {
        isDark ? Color.white.opacity(0.28) : Color(hex: "9A8570").opacity(0.45)
    }
    
    static var dropZoneBorderActive: Color {
        isDark ? Color.white.opacity(0.70) : Color(hex: "6E5542").opacity(0.85)
    }
    
    // MARK: - Glass & Pill Surfaces
    static var pillBg: Color {
        isDark ? Color(hex: "262A32").opacity(0.88) : Color(hex: "FBF8F3").opacity(0.92)
    }
    
    static var pillStroke: Color {
        isDark ? Color.white.opacity(0.14) : Color(hex: "C8B9A6").opacity(0.65)
    }
    
    static var glassFill: Color {
        isDark ? Color(hex: "22262E").opacity(0.85) : Color(hex: "F7F2EA").opacity(0.90)
    }
    
    static var glassBorder: Color {
        isDark ? Color.white.opacity(0.13) : Color(hex: "C8B9A6").opacity(0.55)
    }
    
    // MARK: - Accent & Active States
    static var accent: Color {
        isDark ? Color(hex: "8B94A5") : Color(hex: "765A44")
    }
    
    static var activePillFill: Color {
        isDark ? Color(hex: "4C525E").opacity(0.90) : Color(hex: "6E5542")
    }
    
    static var activePillStroke: Color {
        isDark ? Color.white.opacity(0.32) : Color(hex: "584231").opacity(0.75)
    }
    
    static var accentGlow: Color {
        isDark ? Color.black.opacity(0.28) : Color(hex: "6E5542").opacity(0.18)
    }
    
    // Backward-compatible aliases used across views
    static var neonRed: Color { accent }
    static var neonRedDim: Color { isDark ? Color(hex: "646B78") : Color(hex: "947964") }
    static var neonRedGlow: Color { accentGlow }
    static var accentRed: Color { accent }
    static var accentRedGlow: Color { accentGlow }
    
    // MARK: - Gradients
    static var actionButtonGradient: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: "535966"), Color(hex: "3F444F")]
                : [Color(hex: "7B5F49"), Color(hex: "5F4735")],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    static var redButtonGradient: LinearGradient { actionButtonGradient }
    static var redGradient: LinearGradient { actionButtonGradient }
    
    static var neonBorderGradient: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: "7C8596"), Color(hex: "5C6372")]
                : [Color(hex: "8A6D56"), Color(hex: "664E3B")],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    // MARK: - Animation Tiles & Controls
    static var tileStroke: Color {
        isDark ? Color.white : Color(hex: "6A523F")
    }
    
    static var tileFill: Color {
        isDark ? Color.white : Color(hex: "765A44")
    }
    
    static var trackBg: Color {
        isDark ? Color.white.opacity(0.10) : Color(hex: "8A7562").opacity(0.16)
    }
    
    static var divider: Color {
        isDark ? Color.white.opacity(0.08) : Color(hex: "9A8570").opacity(0.20)
    }
    
    static var footerBg: Color {
        isDark ? Color.black.opacity(0.22) : Color(hex: "E4DACE").opacity(0.60)
    }
    
    // MARK: - Typography
    static var textWhite: Color {
        isDark ? Color(hex: "F2F4F8") : Color(hex: "2B2119")
    }
    
    static var textSilver: Color {
        isDark ? Color(hex: "9CA3B0") : Color(hex: "6C5C4E")
    }
    
    static var textMuted: Color {
        isDark ? Color(hex: "6B7280") : Color(hex: "968576")
    }
    
    static var textPrimary: Color { textWhite }
    static var textSecondary: Color { textSilver }
    static var textOnAccent: Color { Color.white }
}
