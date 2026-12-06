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
                    color: CGColor(colorSpace: cs, components: [0.06, 0.02, 0.14, 0.42])!
                )
                ctx.addPath(bgPath)
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0.35, 0.12, 0.72, 1.0])!)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()

            // Rich vibrant Tahoe purple-violet liquid glass gradient (matching LenSMC & Aera)
            let bgColors = [
                CGColor(colorSpace: cs, components: [0.655, 0.345, 1.000, 1.0])!, // #A758FF top
                CGColor(colorSpace: cs, components: [0.490, 0.184, 0.945, 1.0])!, // #7D2FF1 mid
                CGColor(colorSpace: cs, components: [0.278, 0.086, 0.620, 1.0])!  // #47169E bottom
            ] as CFArray
            let bgGrad = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0.0, 0.48, 1.0])!
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: tileRect.midX, y: tileRect.maxY),
                end: CGPoint(x: tileRect.midX, y: tileRect.minY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )

            // Liquid Glass top specular dome light
            let topHighlightCenter = CGPoint(x: tileRect.midX, y: tileRect.maxY + tileRect.height * 0.12)
            let topGlowColors = [
                CGColor(colorSpace: cs, components: [1.0, 0.96, 1.0, 0.34])!,
                CGColor(colorSpace: cs, components: [0.92, 0.78, 1.0, 0.10])!,
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.0])!
            ] as CFArray
            let topGlow = CGGradient(colorsSpace: cs, colors: topGlowColors, locations: [0.0, 0.52, 1.0])!
            ctx.drawRadialGradient(
                topGlow,
                startCenter: topHighlightCenter,
                startRadius: 0,
                endCenter: topHighlightCenter,
                endRadius: tileRect.width * 0.78,
                options: [.drawsAfterEndLocation]
            )

            // Warm lilac bloom behind the star
            let bloomCenter = mapPoint(43.2, 20.6, in: tileRect)
            let bloomColors = [
                CGColor(colorSpace: cs, components: [0.96, 0.74, 1.0, 0.40])!,
                CGColor(colorSpace: cs, components: [0.75, 0.38, 1.0, 0.0])!
            ] as CFArray
            let bloom = CGGradient(colorsSpace: cs, colors: bloomColors, locations: [0.0, 1.0])!
            ctx.drawRadialGradient(
                bloom,
                startCenter: bloomCenter,
                startRadius: 0,
                endCenter: bloomCenter,
                endRadius: tileRect.width * 0.44,
                options: [.drawsAfterEndLocation]
            )

            // Centered sculpted "G" with subtle cutout breathing room around the star
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -tileRect.height * 0.022),
                blur: tileRect.width * 0.045,
                color: CGColor(colorSpace: cs, components: [0.16, 0.03, 0.36, 0.48])!
            )
            ctx.beginTransparencyLayer(in: tileRect, auxiliaryInfo: nil)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.98])!)
            strokeSculptedG(in: ctx, rect: tileRect)
            ctx.setBlendMode(.clear)
            ctx.addPath(makeStarPath(cx: 43.2, cy: 20.6, r: 10.6, in: tileRect))
            ctx.fillPath()
            ctx.endTransparencyLayer()
            ctx.restoreGState()

            // Luminous 4-point glass star seated in the upper-right bay of the G
            let starPath = makeStarPath(cx: 43.2, cy: 20.6, r: 8.2, in: tileRect)
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -tileRect.height * 0.015),
                blur: tileRect.width * 0.04,
                color: CGColor(colorSpace: cs, components: [0.22, 0.04, 0.45, 0.38])!
            )
            ctx.addPath(starPath)
            ctx.clip()
            let starCols = [
                CGColor(colorSpace: cs, components: [1.00, 1.00, 1.00, 0.98])!,
                CGColor(colorSpace: cs, components: [0.93, 0.82, 1.00, 0.92])!
            ] as CFArray
            let starGrad = CGGradient(colorsSpace: cs, colors: starCols, locations: [0.0, 1.0])!
            ctx.drawLinearGradient(
                starGrad,
                start: mapPoint(35, 12, in: tileRect),
                end: mapPoint(51, 29, in: tileRect),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.restoreGState()

            // Liquid Glass inner edge rim highlight
            ctx.addPath(bgPath)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.28])!)
            ctx.setLineWidth(max(1.0, tileRect.width * (1.8 / 64.0)))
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
