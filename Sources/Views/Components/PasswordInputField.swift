import SwiftUI

struct PasswordInputField: View {
    @Binding var password: String
    let placeholder: String
    
    @State private var isSecured: Bool = true
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .foregroundColor(password.isEmpty ? Theme.textMuted : Theme.accentRed)
                .font(.system(size: 14))
                .shadow(color: password.isEmpty ? .clear : Theme.accentRedGlow, radius: 4)
            
            if isSecured {
                SecureField(placeholder, text: $password)
                    .textFieldStyle(.plain)
                    .foregroundColor(Theme.textPrimary)
                    .font(.system(size: 13))
            } else {
                TextField(placeholder, text: $password)
                    .textFieldStyle(.plain)
                    .foregroundColor(Theme.textPrimary)
                    .font(.system(size: 13, design: .monospaced))
            }
            
            if !password.isEmpty {
                Button(action: { password = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(Theme.textMuted)
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
            }
            
            Button(action: { isSecured.toggle() }) {
                Image(systemName: isSecured ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(isSecured ? Theme.textMuted : Theme.accentRed)
                    .font(.system(size: 12))
            }
            .buttonStyle(.plain)
            
            // AES-256 Badge
            Text("AES-256")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundColor(Theme.accentRed)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(Theme.accentRed.opacity(0.15))
                )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Theme.glassFill)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Theme.glassGradient)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(password.isEmpty ? Theme.glassBorder : Theme.accentRed.opacity(0.4), lineWidth: 1)
        )
    }
}
