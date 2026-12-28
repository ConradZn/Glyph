import SwiftUI
import AppKit

/// Native macOS 26 Tahoe adaptive Apple UI palette for Glyph.
enum GlyphPalette {
    static let obsidian = Color(nsColor: .windowBackgroundColor)
    static let surface = Color(nsColor: .controlBackgroundColor).opacity(0.65)
    static let surface2 = Color(nsColor: .quaternaryLabelColor).opacity(0.28)
    static let border = Color(nsColor: .separatorColor).opacity(0.55)
    static let borderBright = Color(nsColor: .separatorColor).opacity(0.85)

    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
    static let textMuted = Color.secondary.opacity(0.75)

    static let prismCyan = Color.accentColor
    static let prismMist = Color.accentColor
    static let prismPeach = Color.accentColor

    static let violet = Color.accentColor
    static let indigo = Color(nsColor: .systemIndigo)
    static let lilac = Color.accentColor
    static let emerald = Color(nsColor: .systemGreen)
    static let amber = Color(nsColor: .systemOrange)
    static let rose = Color(nsColor: .systemRed)
    static let sky = Color(nsColor: .systemBlue)
}

/// Glossy 3D Apple System Settings sidebar icon badge (18×18).
struct GlyphSettingsIconBadge: View {
    let symbol: String
    let topColor: Color
    let bottomColor: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4.8, style: .continuous)
                .fill(LinearGradient(colors: [topColor, bottomColor], startPoint: .top, endPoint: .bottom))
                .overlay(
                    RoundedRectangle(cornerRadius: 4.8, style: .continuous)
                        .fill(LinearGradient(colors: [Color.white.opacity(0.32), Color.clear], startPoint: .top, endPoint: .center))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 4.8, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
                )
                .shadow(color: bottomColor.opacity(0.32), radius: 1.5, y: 0.8)

            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 0.5, y: 0.5)
        }
        .frame(width: 18, height: 18)
    }
}

/// Native Apple System Settings grouped section card.
struct GlyphBentoCard<Content: View>: View {
    let accentGlow: Color?
    let padding: CGFloat
    @ViewBuilder let content: () -> Content

    init(accentGlow: Color? = nil, padding: CGFloat = 14, @ViewBuilder content: @escaping () -> Content) {
        self.accentGlow = accentGlow
        self.padding = padding
        self.content = content
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                shape.fill(GlyphPalette.surface)
            )
            .overlay(
                shape.strokeBorder(
                    accentGlow != nil ? accentGlow!.opacity(0.35) : GlyphPalette.border,
                    lineWidth: 0.75
                )
            )
    }
}

/// Native macOS switch toggle.
struct GlyphPillToggle: View {
    let isOn: Bool
    var tint: Color = Color.accentColor
    let action: (Bool) -> Void

    var body: some View {
        Toggle("", isOn: Binding(get: { isOn }, set: { action($0) }))
            .toggleStyle(.switch)
            .controlSize(.small)
            .labelsHidden()
    }
}

/// Clean native capsule status badge.
struct GlyphStatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6.5, height: 6.5)
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(color.opacity(0.14))
                .overlay(Capsule().strokeBorder(color.opacity(0.32), lineWidth: 0.75))
        )
    }
}
