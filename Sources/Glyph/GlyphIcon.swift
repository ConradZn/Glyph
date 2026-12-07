import AppKit
import SwiftUI
import CoreGraphics

/// Renders the PrismUI monochrome obsidian + brushed silver "G" + cutout star logo for Glyph.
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

    /// Full-color PrismUI obsidian squircle icon with brushed silver sculpted "G" + star nestled in upper-right bay.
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
                    color: CGColor(colorSpace: cs, components: [0.0, 0.0, 0.0, 0.62])!
                )
                ctx.addPath(bgPath)
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0.035, 0.035, 0.043, 1.0])!)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()

            // Applio monochrome obsidian background (#09090B -> #111114 -> #1A1A1F)
            let bgColors = [
                CGColor(colorSpace: cs, components: [0.102, 0.102, 0.122, 1.0])!, // #1A1A1F top-right subtle lift
                CGColor(colorSpace: cs, components: [0.067, 0.067, 0.078, 1.0])!, // #111114 mid
                CGColor(colorSpace: cs, components: [0.035, 0.035, 0.043, 1.0])!  // #09090B bottom-left deep obsidian
            ] as CFArray
            let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.50, 1.0])!
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: tileRect.maxX, y: tileRect.maxY),
                end: CGPoint(x: tileRect.minX, y: tileRect.minY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )

            // Delicate ambient cool-silver sheen behind the letter
            let mistCenter = mapPoint(36.0, 26.0, in: tileRect)
            let mistColors = [
                CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 0.11])!,
                CGColor(colorSpace: cs, components: [0.831, 0.831, 0.847, 0.04])!,
                CGColor(colorSpace: cs, components: [0.035, 0.035, 0.043, 0.00])!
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

            // Centered sculpted "G" filled with brushed silver chrome gradient (#FFFFFF -> #D4D4D8 -> #8A8A95) + star cutout
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -tileRect.height * 0.014),
                blur: tileRect.width * 0.055,
                color: CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 0.22])!
            )
            ctx.beginTransparencyLayer(in: tileRect, auxiliaryInfo: nil)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 1.0])!)
            strokeSculptedG(in: ctx, rect: tileRect)
            ctx.setBlendMode(.clear)
            ctx.addPath(makeStarPath(cx: 43.2, cy: 20.6, r: 10.6, in: tileRect))
            ctx.fillPath()
            ctx.setBlendMode(.sourceIn)
            let letterCols = [
                CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 1.0])!, // #FFFFFF highlight
                CGColor(colorSpace: cs, components: [0.831, 0.831, 0.847, 1.0])!, // #D4D4D8 brushed silver
                CGColor(colorSpace: cs, components: [0.541, 0.541, 0.584, 1.0])!  // #8A8A95 deep chrome
            ] as CFArray
            let letterGrad = CGGradient(colorsSpace: cs, colors: letterCols, locations: [0.0, 0.52, 1.0])!
            ctx.drawLinearGradient(
                letterGrad,
                start: mapPoint(15, 20, in: tileRect),
                end: mapPoint(49, 46, in: tileRect),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.endTransparencyLayer()
            ctx.restoreGState()

            // Luminous 4-point platinum silver star seated in the upper-right bay of the G
            let starPath = makeStarPath(cx: 43.2, cy: 20.6, r: 8.2, in: tileRect)
            ctx.saveGState()
            ctx.setShadow(
                offset: .zero,
                blur: tileRect.width * 0.055,
                color: CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 0.48])!
            )
            ctx.addPath(starPath)
            ctx.clip()
            let starCols = [
                CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 1.0])!, // #FFFFFF
                CGColor(colorSpace: cs, components: [0.631, 0.631, 0.667, 1.0])!  // #A1A1AA
            ] as CFArray
            let starGrad = CGGradient(colorsSpace: cs, colors: starCols, locations: [0.0, 1.0])!
            ctx.drawLinearGradient(
                starGrad,
                start: mapPoint(35, 12, in: tileRect),
                end: mapPoint(51, 29, in: tileRect),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.restoreGState()

            // Subtle obsidian glass edge rim
            ctx.addPath(bgPath)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.00, 1.00, 1.00, 0.16])!)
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
