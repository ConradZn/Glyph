import SwiftUI

enum GlyphPalette {
    static let obsidian = Color(red: 0.0314, green: 0.0353, blue: 0.0471)   // #08090C
    static let surface = Color(red: 0.0588, green: 0.0667, blue: 0.0863)    // #0F1116
    static let surface2 = Color(red: 0.0784, green: 0.0902, blue: 0.1176)   // #14171E
    static let border = Color(red: 0.880, green: 0.920, blue: 1.0).opacity(0.09)
    static let borderBright = Color(red: 0.880, green: 0.920, blue: 1.0).opacity(0.17)

    static let textPrimary = Color(red: 0.961, green: 0.969, blue: 0.988)   // #F5F7FC
    static let textSecondary = Color(red: 0.612, green: 0.651, blue: 0.729) // #9CA6BA
    static let textMuted = Color(red: 0.424, green: 0.463, blue: 0.545)     // #6C768B

    // PrismUI V3 wallpaper background-only tints (ice-blue, misty sky, warm amber/copper)
    static let prismCyan = Color(red: 0.294, green: 0.659, blue: 1.000)     // #4BA8FF
    static let prismMist = Color(red: 0.860, green: 0.915, blue: 0.985)     // #DBE9FB
    static let prismPeach = Color(red: 0.941, green: 0.573, blue: 0.243)    // #F0923E

    // Brushed Silver Chrome tokens
    static let violet = Color(red: 0.831, green: 0.839, blue: 0.867)        // #D4D6DD brushed silver
    static let indigo = Color(red: 0.541, green: 0.557, blue: 0.616)        // #8A8E9D deep chrome
    static let lilac = Color(red: 0.957, green: 0.965, blue: 0.980)         // #F4F6FA specular platinum
    static let emerald = Color(red: 0.224, green: 0.851, blue: 0.541)
    static let amber = Color(red: 0.980, green: 0.729, blue: 0.278)
    static let rose = Color(red: 0.984, green: 0.400, blue: 0.545)
    static let sky = Color(red: 0.345, green: 0.733, blue: 0.992)
}

struct GlyphBentoCard<Content: View>: View {
    let accentGlow: Color?
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    init(accentGlow: Color? = nil, padding: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.accentGlow = accentGlow
        self.padding = padding
        self.content = content
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(GlyphPalette.surface)
                .overlay {
                    if let glow = accentGlow {
                        RadialGradient(colors: [glow.opacity(0.14), Color.clear], center: .topTrailing, startRadius: 6, endRadius: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [(accentGlow ?? Color.white).opacity(accentGlow != nil ? 0.26 : 0.10), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )

            content().padding(padding)
        }
    }
}

struct GlyphPillToggle: View {
    let isOn: Bool
    var tint: Color = GlyphPalette.violet
    let action: (Bool) -> Void

    var body: some View {
        Button { action(!isOn) } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(
                        isOn
                            ? AnyShapeStyle(LinearGradient(colors: [GlyphPalette.indigo, tint], startPoint: .leading, endPoint: .trailing))
                            : AnyShapeStyle(Color.white.opacity(0.12))
                    )
                    .frame(width: 40, height: 22)
                    .overlay(Capsule().strokeBorder(isOn ? tint.opacity(0.55) : Color.white.opacity(0.10), lineWidth: 0.8))

                Circle()
                    .fill(isOn ? GlyphPalette.obsidian : Color.white)
                    .frame(width: 16, height: 16)
                    .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
                    .padding(3)
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.82), value: isOn)
        }
        .buttonStyle(.plain)
    }
}

struct GlyphStatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6.5, height: 6.5)
                .shadow(color: color.opacity(0.8), radius: 3)
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(GlyphPalette.textPrimary)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 9)
        .padding(.vertical, 4.5)
        .background(
            Capsule(style: .continuous)
                .fill(color.opacity(0.14))
                .overlay(Capsule().strokeBorder(color.opacity(0.34), lineWidth: 0.8))
        )
    }
}
