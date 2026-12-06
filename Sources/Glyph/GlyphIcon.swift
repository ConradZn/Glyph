import AppKit
import SwiftUI
import CoreGraphics

/// Renders the Tahoe Liquid Glass purple "G" + cutout star logo for Glyph.
enum GlyphIcon {
    private static func mapPoint(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        let sx = rect.width / 64.0
        let sy = rect.height / 64.0
        return CGPoint(x: rect.minX + x * sx, y: rect.minY + (64.0 - y) * sy)
    }

    /// Sculpted modern centered "G" with open upper-right bay embracing the star.
    private static func strokeSculptedG(in ctx: CGContext, rect: CGRect) {
        let center = mapPoint(32.0, 32.0, in: rect)
        let r = rect.width * (16.4 / 64.0)
        let sw = rect.width * (6.7 / 64.0)

        ctx.setLineWidth(sw)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        // CoreGraphics angles are y-up: 0 = right, +pi/2 = top, pi = left, -pi/2 = bottom.
        // Arc runs counter-clockwise from 52° (upper right) over top, left, bottom, up to 0° (mid right)
        let arc = CGMutablePath()
        arc.addArc(
            center: center,
            radius: r,
            startAngle: CGFloat(54.0 * .pi / 180.0),
            endAngle: CGFloat(0.0),
            clockwise: false
        )
        // Clean inward horizontal crossbar at center-right
        arc.addLine(to: mapPoint(33.2, 32.0, in: rect))
        ctx.addPath(arc)
        ctx.strokePath()
    }

    static func makeStarPath(cx: CGFloat, cy: CGFloat, r: CGFloat, in rect: CGRect) -> CGPath {
        let p = CGMutablePath()
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { mapPoint(x, y, in: rect) }
        let k = r * 0.255

        p.move(to: pt(cx, cy - r))
        p.addCurve(to: pt(cx + r, cy), control1: pt(cx, cy - k), control2: pt(cx + k, cy))
        p.addCurve(to: pt(cx, cy + r), control1: pt(cx + k, cy), control2: pt(cx, cy + k))
        p.addCurve(to: pt(cx - r, cy), control1: pt(cx, cy + k), control2: pt(cx - k, cy))
        p.addCurve(to: pt(cx, cy - r), control1: pt(cx - k, cy), control2: pt(cx, cy - k))
        p.closeSubpath()
        return p
    }

    /// Full-color macOS Tahoe Liquid Glass purple squircle icon with centered sculpted "G" + star nestled in upper-right bay.
    static func fullColorNSImage(size: CGFloat, padded: Bool = false) -> NSImage {
        let nsSize = NSSize(width: size, height: size)
        return NSImage(size: nsSize, flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpace(name: CGColorSpace.sRGB)!
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)

            let inset = padded ? rect.width * 0.0975 : 0.5
            let tileRect = rect.insetBy(dx: inset, dy: inset)
            let cornerR = tileRect.width * 0.225
            let bgPath = CGPath(roundedRect: tileRect, cornerWidth: cornerR, cornerHeight: cornerR, transform: nil)

            if padded {
                ctx.saveGState()
                ctx.setShadow(
                    offset: CGSize(width: 0, height: -rect.width * 0.018),
                    blur: rect.width * 0.036,
                    color: CGColor(colorSpace: cs, components: [0.02, 0.01, 0.06, 0.55])!
                )
                ctx.addPath(bgPath)
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0.047, 0.043, 0.075, 1.0])!)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()

            // Deep midnight obsidian-violet background matching PrismUI dark identity (#08070C -> #0D0C14 -> #131020)
            let bgColors = [
                CGColor(colorSpace: cs, components: [0.075, 0.063, 0.125, 1.0])!, // #131020 top-right subtle lift
                CGColor(colorSpace: cs, components: [0.051, 0.047, 0.078, 1.0])!, // #0D0C14 mid
                CGColor(colorSpace: cs, components: [0.031, 0.027, 0.047, 1.0])!  // #08070C bottom-left deep obsidian
            ] as CFArray
            let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.50, 1.0])!
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: tileRect.maxX, y: tileRect.maxY),
                end: CGPoint(x: tileRect.minX, y: tileRect.minY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )

            // Delicate ambient periwinkle-violet mist behind the letter
            let mistCenter = mapPoint(36.0, 26.0, in: tileRect)
            let mistColors = [
                CGColor(colorSpace: cs, components: [0.616, 0.561, 1.000, 0.13])!, // #9D8FFF soft mist
                CGColor(colorSpace: cs, components: [0.520, 0.450, 0.960, 0.04])!,
                CGColor(colorSpace: cs, components: [0.051, 0.047, 0.078, 0.00])!
            ] as CFArray
            let mist = CGGradient(colorsSpace: cs, colors: mistColors, locations: [0.0, 0.52, 1.0])!
            ctx.drawRadialGradient(
                mist,
                startCenter: mistCenter,
                startRadius: 0,
                endCenter: mistCenter,
                endRadius: tileRect.width * 0.62,
                options: [.drawsAfterEndLocation]
            )

            // Centered sculpted "G" filled with soft periwinkle-lavender gradient (#ECE7FF -> #C9C1FA -> #9183FA) + star cutout
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -tileRect.height * 0.014),
                blur: tileRect.width * 0.055,
                color: CGColor(colorSpace: cs, components: [0.553, 0.498, 0.969, 0.30])!
            )
            ctx.beginTransparencyLayer(in: tileRect, auxiliaryInfo: nil)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 1.0])!)
            strokeSculptedG(in: ctx, rect: tileRect)
            ctx.setBlendMode(.clear)
            ctx.addPath(makeStarPath(cx: 43.2, cy: 20.6, r: 10.6, in: tileRect))
            ctx.fillPath()
            ctx.setBlendMode(.sourceIn)
            let letterCols = [
                CGColor(colorSpace: cs, components: [0.925, 0.906, 1.000, 1.0])!, // #ECE7FF left
                CGColor(colorSpace: cs, components: [0.788, 0.757, 0.980, 1.0])!, // #C9C1FA mid
                CGColor(colorSpace: cs, components: [0.569, 0.514, 0.980, 1.0])!  // #9183FA right
            ] as CFArray
            let letterGrad = CGGradient(colorsSpace: cs, colors: letterCols, locations: [0.0, 0.52, 1.0])!
            ctx.drawLinearGradient(
                letterGrad,
                start: mapPoint(15, 22, in: tileRect),
                end: mapPoint(49, 44, in: tileRect),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.endTransparencyLayer()
            ctx.restoreGState()

            // Luminous 4-point lavender-periwinkle star seated in the upper-right bay of the G
            let starPath = makeStarPath(cx: 43.2, cy: 20.6, r: 8.2, in: tileRect)
            ctx.saveGState()
            ctx.setShadow(
                offset: .zero,
                blur: tileRect.width * 0.055,
                color: CGColor(colorSpace: cs, components: [0.616, 0.561, 1.000, 0.55])!
            )
            ctx.addPath(starPath)
            ctx.clip()
            let starCols = [
                CGColor(colorSpace: cs, components: [0.945, 0.929, 1.000, 1.0])!, // #F1EDFF
                CGColor(colorSpace: cs, components: [0.635, 0.576, 1.000, 1.0])!  // #A293FF
            ] as CFArray
            let starGrad = CGGradient(colorsSpace: cs, colors: starCols, locations: [0.0, 1.0])!
            ctx.drawLinearGradient(
                starGrad,
                start: mapPoint(35, 12, in: tileRect),
                end: mapPoint(51, 29, in: tileRect),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.restoreGState()

            // Subtle Tahoe glass edge rim
            ctx.addPath(bgPath)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [0.85, 0.82, 1.00, 0.16])!)
            ctx.setLineWidth(max(1.0, tileRect.width * (1.5 / 64.0)))
            ctx.strokePath()

            ctx.restoreGState()
            return true
        }
    }
}

struct GlyphIconView: View {
    let size: CGFloat

    var body: some View {
        Image(nsImage: GlyphIcon.fullColorNSImage(size: size, padded: false))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
    }
}
