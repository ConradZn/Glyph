import AppKit
import SwiftUI
import CoreGraphics

/// Renders the 3D macOS dark-graphite & machined-chrome original Split-Facet Prism Star icon for Glyph:
/// An original architectural 3D split-blade star with a carved diagonal seam and floating core prism
/// — completely distinct from generic 4-point Gemini sparkles, crafted in Reference 1's 3D chrome style.
enum GlyphIcon {
    private static func mapPoint(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        let sx = rect.width / 64.0
        let sy = rect.height / 64.0
        return CGPoint(x: rect.minX + x * sx, y: rect.minY + (64.0 - y) * sy)
    }

    private static func roundedPolyPath(_ pts: [(CGFloat, CGFloat)], radius: CGFloat, in rect: CGRect) -> CGPath {
        let mapped = pts.map { mapPoint($0.0, $0.1, in: rect) }
        let r = radius * (rect.width / 64.0)
        let p = CGMutablePath()
        let n = mapped.count
        guard n >= 3 else { return p }
        for i in 0..<n {
            let prev = mapped[(i - 1 + n) % n]
            let curr = mapped[i]
            let next = mapped[(i + 1) % n]
            let v1 = CGPoint(x: prev.x - curr.x, y: prev.y - curr.y)
            let v2 = CGPoint(x: next.x - curr.x, y: next.y - curr.y)
            let len1 = hypot(v1.x, v1.y)
            let len2 = hypot(v2.x, v2.y)
            let cr = min(r, len1 * 0.35, len2 * 0.35)
            let start = CGPoint(x: curr.x + v1.x / len1 * cr, y: curr.y + v1.y / len1 * cr)
            let end = CGPoint(x: curr.x + v2.x / len2 * cr, y: curr.y + v2.y / len2 * cr)
            if i == 0 {
                p.move(to: start)
            } else {
                p.addLine(to: start)
            }
            p.addQuadCurve(to: end, control: curr)
        }
        p.closeSubpath()
        return p
    }

    /// Renders a single machined 3D chrome facet blade (bevel + extrusion + contact shadow).
    private static func draw3DFacet(_ path: CGPath, in ctx: CGContext, tileRect: CGRect, cs: CGColorSpace, gradStart: CGPoint, gradEnd: CGPoint, colors: [CGColor]) {
        let s = tileRect.width / 64.0

        // Contact drop shadow
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0.5 * s, height: -3.0 * s),
            blur: 5.2 * s,
            color: CGColor(colorSpace: cs, components: [0.0, 0.0, 0.0, 0.72])!
        )
        ctx.addPath(path)
        ctx.setFillColor(CGColor(colorSpace: cs, components: [0.08, 0.08, 0.09, 1.0])!)
        ctx.fillPath()
        ctx.restoreGState()

        // 3D metallic thickness extrusion
        ctx.saveGState()
        ctx.translateBy(x: 0.40 * s, y: -1.25 * s)
        ctx.addPath(path)
        ctx.setFillColor(CGColor(colorSpace: cs, components: [0.27, 0.27, 0.30, 1.0])!)
        ctx.fillPath()
        ctx.restoreGState()

        // Brushed chrome face
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip()
        let grad = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: [0.0, 0.45, 1.0])!
        ctx.drawLinearGradient(grad, start: gradStart, end: gradEnd, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

        // Crisp machined specular rim
        ctx.addPath(path)
        ctx.setLineWidth(1.25 * s)
        ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.52])!)
        ctx.strokePath()
        ctx.restoreGState()
    }

    /// Full-color 3D macOS dark-graphite squircle with custom architectural Split-Facet Prism Star for Glyph.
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
                    offset: CGSize(width: 0, height: -rect.width * 0.020),
                    blur: rect.width * 0.038,
                    color: CGColor(colorSpace: cs, components: [0.0, 0.0, 0.0, 0.58])!
                )
                ctx.addPath(bgPath)
                ctx.setFillColor(CGColor(colorSpace: cs, components: [0.11, 0.11, 0.12, 1.0])!)
                ctx.fillPath()
                ctx.restoreGState()
            }

            ctx.saveGState()
            ctx.addPath(bgPath)
            ctx.clip()

            // Authentic macOS Dark Mode icon graphite grey (#2E2E31 -> #202022 -> #141416)
            let bgCols = [
                CGColor(colorSpace: cs, components: [0.165, 0.165, 0.180, 1.0])!,
                CGColor(colorSpace: cs, components: [0.095, 0.095, 0.106, 1.0])!,
                CGColor(colorSpace: cs, components: [0.038, 0.038, 0.044, 1.0])!
            ] as CFArray
            let bgGrad = CGGradient(colorsSpace: cs, colors: bgCols, locations: [0.0, 0.52, 1.0])!
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: tileRect.midX, y: tileRect.maxY),
                end: CGPoint(x: tileRect.midX, y: tileRect.minY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )

            // Soft overhead satin sheen
            let sheenCenter = CGPoint(x: tileRect.midX, y: tileRect.maxY - tileRect.height * 0.12)
            let sheenCols = [
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.08])!,
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.02])!,
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.00])!
            ] as CFArray
            let sheen = CGGradient(colorsSpace: cs, colors: sheenCols, locations: [0.0, 0.45, 1.0])!
            ctx.drawRadialGradient(
                sheen,
                startCenter: sheenCenter, startRadius: 0,
                endCenter: sheenCenter, endRadius: tileRect.width * 0.65,
                options: [.drawsAfterEndLocation]
            )

            // Subtle PrismUI V3 bottom atmospheric gradient wash (wallpaper ice-blue -> mist -> warm amber, weak & refined)
            let leftGlowCenter = CGPoint(x: tileRect.minX + tileRect.width * 0.22, y: tileRect.minY - tileRect.height * 0.02)
            let leftGlowCols = [
                CGColor(colorSpace: cs, components: [0.29, 0.66, 1.00, 0.00])!,
                CGColor(colorSpace: cs, components: [0.29, 0.66, 1.00, 0.00])!,
                CGColor(colorSpace: cs, components: [0.29, 0.66, 1.00, 0.00])!
            ] as CFArray
            let leftGlow = CGGradient(colorsSpace: cs, colors: leftGlowCols, locations: [0.0, 0.48, 1.0])!
            ctx.drawRadialGradient(
                leftGlow,
                startCenter: leftGlowCenter, startRadius: 0,
                endCenter: leftGlowCenter, endRadius: tileRect.width * 0.56,
                options: [.drawsAfterEndLocation]
            )

            let midGlowCenter = CGPoint(x: tileRect.midX, y: tileRect.minY - tileRect.height * 0.04)
            let midGlowCols = [
                CGColor(colorSpace: cs, components: [0.88, 0.93, 1.00, 0.00])!,
                CGColor(colorSpace: cs, components: [0.88, 0.93, 1.00, 0.00])!
            ] as CFArray
            let midGlow = CGGradient(colorsSpace: cs, colors: midGlowCols, locations: [0.0, 1.0])!
            ctx.drawRadialGradient(
                midGlow,
                startCenter: midGlowCenter, startRadius: 0,
                endCenter: midGlowCenter, endRadius: tileRect.width * 0.40,
                options: [.drawsAfterEndLocation]
            )

            let rightGlowCenter = CGPoint(x: tileRect.maxX - tileRect.width * 0.22, y: tileRect.minY - tileRect.height * 0.02)
            let rightGlowCols = [
                CGColor(colorSpace: cs, components: [0.95, 0.57, 0.24, 0.00])!,
                CGColor(colorSpace: cs, components: [0.95, 0.57, 0.24, 0.00])!,
                CGColor(colorSpace: cs, components: [0.95, 0.57, 0.24, 0.00])!
            ] as CFArray
            let rightGlow = CGGradient(colorsSpace: cs, colors: rightGlowCols, locations: [0.0, 0.48, 1.0])!
            ctx.drawRadialGradient(
                rightGlow,
                startCenter: rightGlowCenter, startRadius: 0,
                endCenter: rightGlowCenter, endRadius: tileRect.width * 0.56,
                options: [.drawsAfterEndLocation]
            )

            // Custom Original Split-Facet Architectural Star (4 precision-separated 3D chevron blades around a floating center prism):
            // Clean, sculptural, bespoke — zero resemblance to a generic Gemini sparkle!
            // 1. Top North-East Crown Wing
            let topBlade = roundedPolyPath([
                (32.0, 10.2), // sharp north spire
                (38.6, 23.2), // right shoulder
                (32.0, 26.8), // inner notch pointing to floating core
                (25.4, 23.2)  // left shoulder
            ], radius: 1.2, in: tileRect)

            // 2. Right East Wing
            let rightBlade = roundedPolyPath([
                (53.8, 32.0), // sharp east spire
                (40.8, 38.6), // bottom shoulder
                (37.2, 32.0), // inner notch
                (40.8, 25.4)  // top shoulder
            ], radius: 1.2, in: tileRect)

            // 3. Bottom South Wing
            let bottomBlade = roundedPolyPath([
                (32.0, 53.8), // sharp south spire
                (25.4, 40.8), // left shoulder
                (32.0, 37.2), // inner notch
                (38.6, 40.8)  // right shoulder
            ], radius: 1.2, in: tileRect)

            // 4. Left West Wing
            let leftBlade = roundedPolyPath([
                (10.2, 32.0), // sharp west spire
                (23.2, 25.4), // top shoulder
                (26.8, 32.0), // inner notch
                (23.2, 38.6)  // bottom shoulder
            ], radius: 1.2, in: tileRect)

            // 5. Floating Center Precision Core Diamond (rotated square prism catching peak white specular)
            let corePrism = roundedPolyPath([
                (32.0, 28.4),
                (35.6, 32.0),
                (32.0, 35.6),
                (28.4, 32.0)
            ], radius: 0.7, in: tileRect)

            // Distinct directional metallic lighting per blade (Reference 1 machined 3D aluminum look)
            let brightFacet = [
                CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 1.0])!,
                CGColor(colorSpace: cs, components: [0.890, 0.895, 0.915, 1.0])!,
                CGColor(colorSpace: cs, components: [0.640, 0.645, 0.680, 1.0])!
            ]
            let midFacet = [
                CGColor(colorSpace: cs, components: [0.960, 0.964, 0.980, 1.0])!,
                CGColor(colorSpace: cs, components: [0.770, 0.776, 0.805, 1.0])!,
                CGColor(colorSpace: cs, components: [0.490, 0.498, 0.538, 1.0])!
            ]
            let deepFacet = [
                CGColor(colorSpace: cs, components: [0.880, 0.886, 0.910, 1.0])!,
                CGColor(colorSpace: cs, components: [0.660, 0.668, 0.705, 1.0])!,
                CGColor(colorSpace: cs, components: [0.390, 0.398, 0.438, 1.0])!
            ]

            draw3DFacet(bottomBlade, in: ctx, tileRect: tileRect, cs: cs, gradStart: mapPoint(38, 38, in: tileRect), gradEnd: mapPoint(26, 54, in: tileRect), colors: deepFacet)
            draw3DFacet(leftBlade,   in: ctx, tileRect: tileRect, cs: cs, gradStart: mapPoint(24, 25, in: tileRect), gradEnd: mapPoint(10, 38, in: tileRect), colors: midFacet)
            draw3DFacet(rightBlade,  in: ctx, tileRect: tileRect, cs: cs, gradStart: mapPoint(40, 25, in: tileRect), gradEnd: mapPoint(54, 38, in: tileRect), colors: midFacet)
            draw3DFacet(topBlade,    in: ctx, tileRect: tileRect, cs: cs, gradStart: mapPoint(35, 10, in: tileRect), gradEnd: mapPoint(26, 27, in: tileRect), colors: brightFacet)
            draw3DFacet(corePrism,   in: ctx, tileRect: tileRect, cs: cs, gradStart: mapPoint(32, 28, in: tileRect), gradEnd: mapPoint(32, 36, in: tileRect), colors: brightFacet)

            // Subtle macOS glass squircle bevel rim
            let rimW = max(1.0, tileRect.width * (1.25 / 64.0))
            ctx.beginTransparencyLayer(in: tileRect, auxiliaryInfo: nil)
            ctx.addPath(bgPath)
            ctx.setLineWidth(rimW * 2.0)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1, 1, 1, 1])!)
            ctx.strokePath()
            ctx.setBlendMode(.sourceIn)
            let rimCols = [
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.24])!,
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.07])!,
                CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.04])!
            ] as CFArray
            let rimGrad = CGGradient(colorsSpace: cs, colors: rimCols, locations: [0.0, 0.45, 1.0])!
            ctx.drawLinearGradient(
                rimGrad,
                start: CGPoint(x: tileRect.midX, y: tileRect.maxY),
                end: CGPoint(x: tileRect.midX, y: tileRect.minY),
                options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
            )
            ctx.endTransparencyLayer()

            ctx.restoreGState()
            return true
        }
    }
}

struct GlyphIconView: View {
    let size: CGFloat

    private static let cachedBundleIcon: NSImage? = {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns") {
            return NSImage(contentsOf: url)
        }
        return nil
    }()

    var body: some View {
        if let img = Self.cachedBundleIcon {
            Image(nsImage: img)
                .resizable()
                .interpolation(.high)
                .frame(width: size / 0.805, height: size / 0.805)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.265, style: .continuous))
        } else {
            Image(nsImage: GlyphIcon.fullColorNSImage(size: max(size * 2, 64), padded: false))
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
        }
    }
}
