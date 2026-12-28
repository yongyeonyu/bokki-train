import SwiftUI

enum NoirTheme {
    // Core K-Noir Palette
    static let abyss       = Color(red: 0.039, green: 0.055, blue: 0.098)   // #0A0E19
    static let slate       = Color(red: 0.071, green: 0.098, blue: 0.165)   // #12192A
    static let panel       = Color(red: 0.094, green: 0.129, blue: 0.212)   // #182136
    static let panelGlass  = Color(red: 0.055, green: 0.078, blue: 0.137).opacity(0.86)
    static let border      = Color(red: 0.243, green: 0.310, blue: 0.439)   // #3E4F70
    static let inkPaper    = Color(red: 0.961, green: 0.933, blue: 0.855)   // #F5EEDA

    // Semantic Tactical Accents
    static let sirenBlue   = Color(red: 0.220, green: 0.741, blue: 0.973)   // #38BDF8
    static let policeRoyal = Color(red: 0.145, green: 0.388, blue: 0.922)   // #2563EB
    static let crimson     = Color(red: 0.937, green: 0.267, blue: 0.267)   // #EF4444
    static let magentaClue = Color(red: 0.957, green: 0.247, blue: 0.569)   // #F43F91
    static let amber       = Color(red: 0.961, green: 0.620, blue: 0.043)   // #F59E0B
    static let gold        = Color(red: 0.980, green: 0.800, blue: 0.082)   // #FACC15
    static let teal        = Color(red: 0.078, green: 0.722, blue: 0.651)   // #14B8A6
    static let mutedText   = Color(red: 0.580, green: 0.639, blue: 0.722)   // #94A3B8
    static let paperText   = Color(red: 0.945, green: 0.961, blue: 0.976)   // #F1F5F9

    static func color(hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}

struct NoirCardModifier: ViewModifier {
    var borderColor: Color = NoirTheme.border.opacity(0.65)
    var fillColor: Color = NoirTheme.panelGlass
    var cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fillColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.42), radius: 10, x: 0, y: 4)
            )
    }
}

extension View {
    func noirCard(
        border: Color = NoirTheme.border.opacity(0.65),
        fill: Color = NoirTheme.panelGlass,
        radius: CGFloat = 14
    ) -> some View {
        modifier(NoirCardModifier(borderColor: border, fillColor: fill, cornerRadius: radius))
    }
}

struct NoirPrimaryButtonStyle: ButtonStyle {
    var tint: Color = NoirTheme.amber
    var foreground: Color = NoirTheme.abyss

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .black, design: .rounded))
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(tint.opacity(configuration.isPressed ? 0.78 : 1.0))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(.white.opacity(0.22), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct NoirStampBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .heavy, design: .monospaced))
            .tracking(0.8)
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(color.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(color.opacity(0.7), lineWidth: 1)
                    )
            )
    }
}
