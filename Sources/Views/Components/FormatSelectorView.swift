import SwiftUI

struct FormatSelectorView: View {
    @Binding var selectedFormat: ArchiveFormat
    @AppStorage(Theme.storageKey) private var appearanceRaw: String = AppAppearance.dark.rawValue
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(ArchiveFormat.allCases) { format in
                let isSelected = (selectedFormat == format)
                
                Button(action: {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
                        selectedFormat = format
                    }
                }) {
                    Text(shortName(for: format))
                        .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                        .foregroundColor(isSelected ? Theme.textOnAccent : Theme.textSilver)
                        .padding(.horizontal, 16)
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
        .padding(4)
        .background(
            Capsule()
                .fill(Theme.pillBg)
        )
        .overlay(
            Capsule()
                .stroke(Theme.pillStroke, lineWidth: 1)
        )
    }
    
    private func shortName(for format: ArchiveFormat) -> String {
        switch format {
        case .zip: return "ZIP"
        case .sevenZip: return "7-Zip"
        case .rar: return "RAR"
        }
    }
}
