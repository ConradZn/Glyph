import Foundation
import AppKit
import CoreGraphics
import SwiftUI

enum SquircleStyle: String, CaseIterable, Identifiable {
    case classic = "classic"
    case macOS26 = "macos26"

    var id: String { rawValue }
}

enum IconBackdropMode: String, CaseIterable, Identifiable {
    case original = "original"
    case white = "white"
    case dark = "dark"

    var id: String { rawValue }
}

struct InstalledAppItem: Identifiable, Hashable {
    let id: String
    let name: String
    let url: URL
    let isSystemApp: Bool
    var hasCustomBackup: Bool
}

struct BackupRecord: Codable, Identifiable {
    var id: String { targetPath }
    let targetPath: String
    let displayName: String
    let timestamp: Date
}

enum BulkTargetKind: String, Codable, Hashable {
    case ssvSystemApp
    case ssvFinder
    case userApp
}

struct BulkTargetOption: Identifiable, Hashable {
    let id: String          // path or "finder"
    let displayName: String
    let targetPath: String  // original path like "/System/Applications/Notes.app" or "/System/Library/CoreServices/Finder.app"
    let kind: BulkTargetKind
}

struct BulkIconMatch: Identifiable {
    let id: UUID = UUID()
    let sourceURL: URL
    let sourceFileName: String
    var targetId: String?   // matches BulkTargetOption.id, nil = Skip
    var isSelected: Bool
}

struct SSVBatchJob: Codable {
    struct Item: Codable {
        let kind: String          // "ssvSystemApp", "ssvFinder", "userApp"
        let targetPath: String    // e.g. "/System/Applications/Notes.app"
        let renderedPNGPath: String
        let finder1xPNGPath: String?
        let finder2xPNGPath: String?
    }
    let ssvMountPath: String
    let backupDir: String
    let items: [Item]
}

struct SSVRestoreJob: Codable {
    let ssvMountPath: String
    let backupDir: String
    let appPaths: [String]
}

/// Core macOS icon customization engine supporting BOTH:
/// 1. Full SIP-Enabled Mode: /Applications, folders, drives (NSWorkspace.setIcon) + SIP-safe Dock Launchers for Apple System Apps
/// 2. SSV System Mode (when SIP & Authenticated Root are disabled): mounts SSV, replaces /System/Applications & Finder Dock icons, blesses snapshot
final class GlyphIconEngine: ObservableObject {
    @Published var language: GlyphLang {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "Glyph.language") }
    }
    @Published var autoSquircle: Bool = true
    @Published var squircleStyle: SquircleStyle {
        didSet { UserDefaults.standard.set(squircleStyle.rawValue, forKey: "Glyph.squircleStyle") }
    }
    @Published var iconBackdrop: IconBackdropMode {
        didSet { UserDefaults.standard.set(iconBackdrop.rawValue, forKey: "Glyph.iconBackdrop") }
    }
    @Published var userApps: [InstalledAppItem] = []
    @Published var systemApps: [InstalledAppItem] = []
    @Published var backups: [BackupRecord] = []

    // Bulk Icon Pack state
    @Published var bulkFolderURL: URL? = nil
    @Published var bulkMatches: [BulkIconMatch] = []
    @Published var bulkApplySquircle: Bool = false

    // SIP / SSV state
    @Published var isSIPDisabled: Bool = false
    @Published var isAuthRootDisabled: Bool = false
    @Published var isSSVMounted: Bool = false
    @Published var needsRebootForSSV: Bool = false
    @Published var sipStatusText: String = ""
    @Published var authRootStatusText: String = ""

    // Feedback banner
    @Published var statusMessage: String = ""
    @Published var statusIsError: Bool = false
    @Published var isBusy: Bool = false

    var canUseSSV: Bool { isSIPDisabled && isAuthRootDisabled }
    var l10n: GlyphL10n { GlyphL10n(lang: language) }

    let ssvMountPath = "/tmp/glyph_mount"

    private var supportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("Glyph", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var backupIndexURL: URL {
        supportDir.appendingPathComponent("backups.json")
    }

    var launchersDir: URL {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications/Glyph Launchers", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() {
        if let saved = UserDefaults.standard.string(forKey: "Glyph.language"),
           let parsed = GlyphLang(rawValue: saved) {
            self.language = parsed
        } else {
            self.language = GlyphLang.defaultForSystem
        }
        if let savedStyle = UserDefaults.standard.string(forKey: "Glyph.squircleStyle"),
           let parsedStyle = SquircleStyle(rawValue: savedStyle) {
            self.squircleStyle = parsedStyle
        } else {
            self.squircleStyle = .macOS26
        }
        if let savedBackdrop = UserDefaults.standard.string(forKey: "Glyph.iconBackdrop"),
           let parsedBackdrop = IconBackdropMode(rawValue: savedBackdrop) {
            self.iconBackdrop = parsedBackdrop
        } else {
            self.iconBackdrop = .original
        }
        loadBackups()
        refreshSIPStatus()
        scanAllApps()
    }

    // MARK: - App & SIP Scanning

    func refreshSIPStatus() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let sipOut = Self.runShell("/usr/bin/csrutil", args: ["status"])
            let arOut = Self.runShell("/usr/bin/csrutil", args: ["authenticated-root", "status"])
            let sipOff = sipOut.lowercased().contains("disabled")
            let arOff = arOut.lowercased().contains("disabled")
            let mounted = FileManager.default.fileExists(atPath: "\(self.ssvMountPath)/System/Applications")

            DispatchQueue.main.async {
                self.isSIPDisabled = sipOff
                self.isAuthRootDisabled = arOff
                self.isSSVMounted = mounted
                self.sipStatusText = sipOut.trimmingCharacters(in: .whitespacesAndNewlines)
                self.authRootStatusText = arOut.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
    }

    func scanAllApps() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let fm = FileManager.default
            let backupPaths = Set(self.backups.map { $0.targetPath })

            func scanDir(_ path: String, isSystem: Bool) -> [InstalledAppItem] {
                let url = URL(fileURLWithPath: path, isDirectory: true)
                guard let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else {
                    return []
                }
                return items.compactMap { item in
                    guard item.pathExtension.lowercased() == "app" else { return nil }
                    let name = item.deletingPathExtension().lastPathComponent
                    return InstalledAppItem(
                        id: item.path,
                        name: name,
                        url: item,
                        isSystemApp: isSystem,
                        hasCustomBackup: backupPaths.contains(item.path)
                    )
                }
            }

            var users = scanDir("/Applications", isSystem: false)
            let homeApps = fm.homeDirectoryForCurrentUser.appendingPathComponent("Applications").path
            users.append(contentsOf: scanDir(homeApps, isSystem: false))
            users.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

            var sys = scanDir("/System/Applications", isSystem: true)
            sys.append(contentsOf: scanDir("/System/Applications/Utilities", isSystem: true))
            sys.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

            DispatchQueue.main.async {
                self.userApps = users
                self.systemApps = sys
            }
        }
    }

    // MARK: - Squircle Icon Processor

    /// Builds Apple's genuine continuous squircle (straight flat sides + G2 continuous corners):
    /// - Classic (macOS 11–15): 22.4% continuous corner radius (Apple Big Sur–Sequoia HIG 184.5/824)
    /// - macOS 26/27 (Rounded): 26.8% continuous corner radius (Apple macOS 26 Tahoe / 27 Icon Composer)
    private func squirclePath(in tileRect: CGRect, style: SquircleStyle) -> CGPath {
        let ratio: CGFloat = (style == .macOS26) ? 0.268 : 0.224
        let radius = tileRect.width * ratio
        return RoundedRectangle(cornerRadius: radius, style: .continuous)
            .path(in: tileRect)
            .cgPath
    }

    /// Crops transparent margins from a PNG so logos sit centered at ideal proportions on White/Black icon tiles.
    private func trimmedCGImage(from source: NSImage) -> CGImage? {
        var proposed = CGRect(origin: .zero, size: source.size)
        guard let cg = source.cgImage(forProposedRect: &proposed, context: nil, hints: nil) else { return nil }
        let w = cg.width, h = cg.height
        guard w > 4 && h > 4 else { return cg }

        // Fast alpha scan on a 256px max proxy to find tight visible bounds in <1 ms
        let maxScan = 256
        let scale = min(1.0, Double(maxScan) / Double(max(w, h)))
        let sw = max(1, Int(round(Double(w) * scale)))
        let sh = max(1, Int(round(Double(h) * scale)))
        var pixels = [UInt8](repeating: 0, count: sw * sh * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let scanCtx = CGContext(
            data: &pixels, width: sw, height: sh, bitsPerComponent: 8, bytesPerRow: sw * 4,
            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return cg }
        scanCtx.draw(cg, in: CGRect(x: 0, y: 0, width: sw, height: sh))

        var minX = sw, maxX = -1, minY = sh, maxY = -1
        for y in 0..<sh {
            let row = y * sw * 4
            for x in 0..<sw {
                if pixels[row + x * 4 + 3] > 12 {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }
        guard maxX >= minX, maxY >= minY else { return cg }
        let cropX = max(0, Int(floor(Double(minX) / scale)) - 1)
        let cropY = max(0, Int(floor(Double(minY) / scale)) - 1)
        let cropW = min(w - cropX, Int(ceil(Double(maxX - minX + 1) / scale)) + 2)
        let cropH = min(h - cropY, Int(ceil(Double(maxY - minY + 1) / scale)) + 2)
        guard cropW > 0, cropH > 0, (cropW < w || cropH < h) else { return cg }
        return cg.cropping(to: CGRect(x: cropX, y: cropY, width: cropW, height: cropH)) ?? cg
    }

    /// Renders any input image into a crisp 1024×1024 Apple continuous squircle with HIG 824/1024 padding,
    /// optional White / Black macOS tile backdrop for transparent PNG logos, & clean shadow.
    func prepareIconImage(_ source: NSImage, applySquircle: Bool, style: SquircleStyle? = nil, backdrop: IconBackdropMode? = nil) -> NSImage {
        let size: CGFloat = 1024
        guard applySquircle else { return source }
        let chosenStyle = style ?? self.squircleStyle
        let chosenBackdrop = backdrop ?? self.iconBackdrop

        return NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpace(name: CGColorSpace.sRGB)!
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            ctx.interpolationQuality = .high

            // Exact Apple HIG 824×824 tile inside 1024×1024 canvas
            let inset = rect.width * 0.09765625
            let tileRect = rect.insetBy(dx: inset, dy: inset)
            let path = self.squirclePath(in: tileRect, style: chosenStyle)
            let shadowPath = self.squirclePath(in: tileRect.insetBy(dx: 1.5, dy: 1.5), style: chosenStyle)

            // Clean macOS drop shadow kept well inside the 100px canvas margin (zero clipped dark box on dark Dock!)
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -rect.width * 0.011),
                blur: rect.width * 0.018,
                color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.28])!
            )
            ctx.addPath(shadowPath)
            ctx.setFillColor(CGColor(colorSpace: cs, components: [0, 0, 0, 1.0])!)
            ctx.fillPath()
            ctx.restoreGState()

            // Clip inside Apple's continuous squircle
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()

            switch chosenBackdrop {
            case .white:
                // Authentic Apple macOS Light tile gradient (#FFFFFF -> #F1F2F6)
                let bgCols = [
                    CGColor(colorSpace: cs, components: [1.000, 1.000, 1.000, 1.0])!,
                    CGColor(colorSpace: cs, components: [0.968, 0.971, 0.980, 1.0])!,
                    CGColor(colorSpace: cs, components: [0.933, 0.938, 0.952, 1.0])!
                ] as CFArray
                let bgGrad = CGGradient(colorsSpace: cs, colors: bgCols, locations: [0.0, 0.55, 1.0])!
                ctx.drawLinearGradient(
                    bgGrad,
                    start: CGPoint(x: tileRect.midX, y: tileRect.maxY),
                    end: CGPoint(x: tileRect.midX, y: tileRect.minY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )

                // Draw trimmed PNG logo centered inside safe padding with subtle depth shadow
                let contentBox = tileRect.insetBy(dx: tileRect.width * 0.16, dy: tileRect.height * 0.16)
                if let trimmed = self.trimmedCGImage(from: source) {
                    let iw = CGFloat(trimmed.width), ih = CGFloat(trimmed.height)
                    let scale = min(contentBox.width / iw, contentBox.height / ih)
                    let drawW = iw * scale, drawH = ih * scale
                    let drawRect = CGRect(
                        x: tileRect.midX - drawW / 2,
                        y: tileRect.midY - drawH / 2,
                        width: drawW,
                        height: drawH
                    )
                    ctx.saveGState()
                    ctx.setShadow(
                        offset: CGSize(width: 0, height: -10),
                        blur: 18,
                        color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.14])!
                    )
                    ctx.draw(trimmed, in: drawRect)
                    ctx.restoreGState()
                }

            case .dark:
                // Authentic Apple macOS Dark Mode obsidian/graphite tile (#2A2A2E -> #19191C -> #0E0E10)
                let bgCols = [
                    CGColor(colorSpace: cs, components: [0.168, 0.168, 0.184, 1.0])!,
                    CGColor(colorSpace: cs, components: [0.102, 0.102, 0.114, 1.0])!,
                    CGColor(colorSpace: cs, components: [0.055, 0.055, 0.063, 1.0])!
                ] as CFArray
                let bgGrad = CGGradient(colorsSpace: cs, colors: bgCols, locations: [0.0, 0.52, 1.0])!
                ctx.drawLinearGradient(
                    bgGrad,
                    start: CGPoint(x: tileRect.midX, y: tileRect.maxY),
                    end: CGPoint(x: tileRect.midX, y: tileRect.minY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
                // Soft overhead satin diffuse sheen
                let sheenCenter = CGPoint(x: tileRect.midX, y: tileRect.maxY - tileRect.height * 0.12)
                let sheenCols = [
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.09])!,
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.00])!
                ] as CFArray
                let sheen = CGGradient(colorsSpace: cs, colors: sheenCols, locations: [0.0, 1.0])!
                ctx.drawRadialGradient(
                    sheen,
                    startCenter: sheenCenter, startRadius: 0,
                    endCenter: sheenCenter, endRadius: tileRect.width * 0.65,
                    options: [.drawsAfterEndLocation]
                )

                // Draw trimmed PNG logo centered inside safe padding with crisp drop shadow
                let contentBox = tileRect.insetBy(dx: tileRect.width * 0.16, dy: tileRect.height * 0.16)
                if let trimmed = self.trimmedCGImage(from: source) {
                    let iw = CGFloat(trimmed.width), ih = CGFloat(trimmed.height)
                    let scale = min(contentBox.width / iw, contentBox.height / ih)
                    let drawW = iw * scale, drawH = ih * scale
                    let drawRect = CGRect(
                        x: tileRect.midX - drawW / 2,
                        y: tileRect.midY - drawH / 2,
                        width: drawW,
                        height: drawH
                    )
                    ctx.saveGState()
                    ctx.setShadow(
                        offset: CGSize(width: 0, height: -14),
                        blur: 24,
                        color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.55])!
                    )
                    ctx.draw(trimmed, in: drawRect)
                    ctx.restoreGState()
                }

            case .original:
                let srcSize = source.size
                if srcSize.width > 0 && srcSize.height > 0 {
                    let scale = max(tileRect.width / srcSize.width, tileRect.height / srcSize.height)
                    let drawW = srcSize.width * scale
                    let drawH = srcSize.height * scale
                    let drawRect = CGRect(
                        x: tileRect.midX - drawW / 2,
                        y: tileRect.midY - drawH / 2,
                        width: drawW,
                        height: drawH
                    )
                    source.draw(in: drawRect, from: .zero, operation: .sourceOver, fraction: 1.0)
                }
            }

            if chosenStyle == .macOS26 {
                // Subtle macOS 26/27 Liquid Glass specular bevel rim
                ctx.beginTransparencyLayer(in: tileRect, auxiliaryInfo: nil)
                ctx.addPath(path)
                ctx.setLineWidth(14.0)
                ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1, 1, 1, 1])!)
                ctx.strokePath()
                ctx.setBlendMode(.sourceIn)
                let rimCols: [CGColor] = chosenBackdrop == .white ? [
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.90])!,
                    CGColor(colorSpace: cs, components: [0.0, 0.0, 0.0, 0.05])!,
                    CGColor(colorSpace: cs, components: [0.0, 0.0, 0.0, 0.12])!
                ] : [
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.42])!,
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.10])!,
                    CGColor(colorSpace: cs, components: [1.0, 1.0, 1.0, 0.24])!
                ]
                let rimGrad = CGGradient(colorsSpace: cs, colors: rimCols as CFArray, locations: [0.0, 0.52, 1.0])!
                ctx.drawLinearGradient(
                    rimGrad,
                    start: CGPoint(x: tileRect.minX, y: tileRect.maxY),
                    end: CGPoint(x: tileRect.maxX, y: tileRect.minY),
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
                ctx.endTransparencyLayer()
            } else {
                // Classic subtle inner rim
                ctx.addPath(path)
                let rimCol = chosenBackdrop == .white
                    ? CGColor(colorSpace: cs, components: [0, 0, 0, 0.09])!
                    : CGColor(colorSpace: cs, components: [1, 1, 1, 0.18])!
                ctx.setStrokeColor(rimCol)
                ctx.setLineWidth(10.0)
                ctx.strokePath()
            }
            ctx.restoreGState()
            return true
        }
    }

    // MARK: - Mode 1: SIP-Safe Icon Replacement (Apps, Folders, Drives)

    func applyCustomIcon(to targetURL: URL, sourceImage: NSImage, applySquircle: Bool) {
        let finalImg = prepareIconImage(sourceImage, applySquircle: applySquircle)
        let ok = NSWorkspace.shared.setIcon(finalImg, forFile: targetURL.path, options: [])
        if ok {
            recordBackup(for: targetURL)
            // Touch target so Finder & Dock notice immediately
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: targetURL.path)
            setFeedback("✓ \(targetURL.lastPathComponent)", isError: false)
            scanAllApps()
        } else {
            setFeedback("Permission denied for \(targetURL.lastPathComponent)", isError: true)
        }
    }

    func restoreOriginalIcon(for targetURL: URL) {
        let ok = NSWorkspace.shared.setIcon(nil, forFile: targetURL.path, options: [])
        if ok {
            removeBackup(for: targetURL.path)
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: targetURL.path)
            setFeedback("↺ \(targetURL.lastPathComponent)", isError: false)
            scanAllApps()
        } else {
            setFeedback("Could not restore \(targetURL.lastPathComponent)", isError: true)
        }
    }

    func restoreAllBackups() {
        for rec in backups {
            _ = NSWorkspace.shared.setIcon(nil, forFile: rec.targetPath, options: [])
        }
        backups = []
        saveBackups()
        scanAllApps()
        flushIconCacheAndRestartDock()
    }

    // MARK: - Mode 1B: SIP-Safe Dock Launcher for Apple System Apps

    func createSystemDockLauncher(for systemApp: InstalledAppItem, sourceImage: NSImage, applySquircle: Bool) {
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let finalImg = self.prepareIconImage(sourceImage, applySquircle: applySquircle)
            let launcherApp = self.launchersDir.appendingPathComponent("\(systemApp.name).app", isDirectory: true)
            let contents = launcherApp.appendingPathComponent("Contents", isDirectory: true)
            let macOSDir = contents.appendingPathComponent("MacOS", isDirectory: true)
            let resDir = contents.appendingPathComponent("Resources", isDirectory: true)
            let fm = FileManager.default

            do {
                try? fm.removeItem(at: launcherApp)
                try fm.createDirectory(at: macOSDir, withIntermediateDirectories: true)
                try fm.createDirectory(at: resDir, withIntermediateDirectories: true)

                // Generate native AppIcon.icns
                let icnsURL = resDir.appendingPathComponent("AppIcon.icns")
                try self.writeICNS(from: finalImg, to: icnsURL)

                // Tiny fast shell trampoline launching the real Apple system app
                let safeExec = systemApp.name.replacingOccurrences(of: " ", with: "")
                let execURL = macOSDir.appendingPathComponent(safeExec)
                let escapedPath = systemApp.url.path.replacingOccurrences(of: "'", with: "'\\''")
                let script = "#!/bin/sh\nexec /usr/bin/open -a '\(escapedPath)' \"$@\"\n"
                try script.write(to: execURL, atomically: true, encoding: .utf8)
                try fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: execURL.path)

                let safeBundleID = "io.github.conradzn.glyph.launcher.\(safeExec.lowercased().filter { $0.isLetter || $0.isNumber })"
                let plist = """
                <?xml version="1.0" encoding="UTF-8"?>
                <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
                <plist version="1.0">
                <dict>
                    <key>CFBundleExecutable</key>
                    <string>\(safeExec)</string>
                    <key>CFBundleIconFile</key>
                    <string>AppIcon</string>
                    <key>CFBundleIdentifier</key>
                    <string>\(safeBundleID)</string>
                    <key>CFBundleName</key>
                    <string>\(systemApp.name)</string>
                    <key>CFBundleDisplayName</key>
                    <string>\(systemApp.name)</string>
                    <key>CFBundlePackageType</key>
                    <string>APPL</string>
                    <key>CFBundleShortVersionString</key>
                    <string>1.0</string>
                </dict>
                </plist>
                """
                try plist.write(to: contents.appendingPathComponent("Info.plist"), atomically: true, encoding: .utf8)
                _ = Self.runShell("/usr/bin/codesign", args: ["--force", "--deep", "--sign", "-", launcherApp.path])

                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("✓ \(systemApp.name).app → ~/Applications/Glyph Launchers", isError: false)
                    NSWorkspace.shared.activateFileViewerSelecting([launcherApp])
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Launcher error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    // MARK: - Mode 2: SSV System Mode (Requires SIP + Authenticated Root Disabled)

    func mountSSVVolume() {
        guard canUseSSV else {
            setFeedback("Disable SIP & Authenticated Root in Recovery Mode first.", isError: true)
            return
        }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let cmd = """
            mkdir -p '\(self.ssvMountPath)' && \
            ROOT_DEV=$(mount | head -n 1 | sed -E 's|^(/dev/disk[0-9]+s[0-9]+).*|\\1|') && \
            mount -o nobrowse -t apfs "$ROOT_DEV" '\(self.ssvMountPath)'
            """
            let (ok, err) = Self.runAdminShell(cmd)
            DispatchQueue.main.async {
                self.isBusy = false
                self.refreshSIPStatus()
                if ok {
                    self.setFeedback("✓ SSV mounted at \(self.ssvMountPath)", isError: false)
                } else {
                    self.setFeedback("Mount failed: \(err)", isError: true)
                }
            }
        }
    }

    func replaceSSVSystemAppIcon(app: InstalledAppItem, sourceImage: NSImage, applySquircle: Bool) {
        guard canUseSSV && isSSVMounted else {
            setFeedback("Mount SSV Root first.", isError: true)
            return
        }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let stageDir = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_ssv_one_\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)
                let finalImg = self.prepareIconImage(sourceImage, applySquircle: applySquircle)
                let pngURL = stageDir.appendingPathComponent("icon.png")
                try self.writePNG(from: finalImg, size: 1024, to: pngURL)

                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                let job = SSVBatchJob(
                    ssvMountPath: self.ssvMountPath,
                    backupDir: backupDir,
                    items: [
                        SSVBatchJob.Item(
                            kind: BulkTargetKind.ssvSystemApp.rawValue,
                            targetPath: app.url.path,
                            renderedPNGPath: pngURL.path,
                            finder1xPNGPath: nil,
                            finder2xPNGPath: nil
                        )
                    ]
                )
                let manifestURL = stageDir.appendingPathComponent("batch.json")
                try JSONEncoder().encode(job).write(to: manifestURL)
                let exePath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments[0]
                let (ok, out) = Self.runAdminShell("'\(exePath)' --apply-ssv-batch '\(manifestURL.path)'; rc=$?; rm -rf '\(stageDir.path)'; exit $rc")
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback(ok ? "✓ \(app.name) SSV icon replaced (commit snapshot to persist)" : "SSV error: \(out)", isError: !ok)
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Icon error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    // MARK: - Mode 2B: Bulk SSV & App Icon Pack Replacement

    /// One-click single system app (or Finder / Safari) replacement: auto-mounts SSV, writes & verifies icon, creates snapshot, flushes caches, unmounts.
    func replaceSingleSSVTarget(_ target: BulkTargetOption, sourceImage: NSImage, applySquircle: Bool) {
        let needsSSV = (target.kind == .ssvSystemApp || target.kind == .ssvFinder)
        if needsSSV && !canUseSSV {
            setFeedback("Disable SIP & Authenticated Root in Recovery Mode first.", isError: true)
            return
        }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let stageDir = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_single_\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)

                let finalImg = self.prepareIconImage(sourceImage, applySquircle: applySquircle)
                let pngURL = stageDir.appendingPathComponent("icon.png")
                try self.writePNG(from: finalImg, size: 1024, to: pngURL)

                var f1x: String? = nil
                var f2x: String? = nil
                if target.kind == .ssvFinder {
                    let u1 = stageDir.appendingPathComponent("finder_1x.png")
                    let u2 = stageDir.appendingPathComponent("finder_2x.png")
                    try self.writePNG(from: finalImg, size: 128, to: u1)
                    try self.writePNG(from: finalImg, size: 256, to: u2)
                    f1x = u1.path
                    f2x = u2.path
                }

                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                let job = SSVBatchJob(
                    ssvMountPath: self.ssvMountPath,
                    backupDir: backupDir,
                    items: [
                        SSVBatchJob.Item(
                            kind: target.kind.rawValue,
                            targetPath: target.targetPath,
                            renderedPNGPath: pngURL.path,
                            finder1xPNGPath: f1x,
                            finder2xPNGPath: f2x
                        )
                    ]
                )
                let manifestURL = stageDir.appendingPathComponent("batch.json")
                try JSONEncoder().encode(job).write(to: manifestURL)

                let exePath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments[0]
                let scriptURL = stageDir.appendingPathComponent("run_single.sh")
                let mountSection = needsSSV ? """
                if [ ! -d '\(self.ssvMountPath)/System/Applications' ]; then
                    mkdir -p '\(self.ssvMountPath)' || exit 1
                    ROOT_DEV=$(mount | head -n 1 | sed -E 's|^(/dev/disk[0-9]+s[0-9]+).*|\\1|')
                    mount -o nobrowse -t apfs "$ROOT_DEV" '\(self.ssvMountPath)' || exit 1
                fi
                """ : ""

                let commitSection = needsSSV ? """
                sync
                BLESS_OUT=$(bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot 2>&1)
                BLESS_RC=$?
                if [ $BLESS_RC -ne 0 ]; then
                    echo "$BATCH_OUT | Snapshot failed: $BLESS_OUT"
                    exit $BLESS_RC
                fi
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                umount '\(self.ssvMountPath)' 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "$BATCH_OUT · Snapshot OK"
                """ : """
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "$BATCH_OUT"
                """

                let scriptContent = """
                #!/bin/bash
                \(mountSection)
                BATCH_OUT=$('\(exePath)' --apply-ssv-batch '\(manifestURL.path)' 2>&1)
                RC=$?
                if [ $RC -ne 0 ]; then
                    echo "$BATCH_OUT"
                    exit $RC
                fi
                \(commitSection)
                """
                try scriptContent.write(to: scriptURL, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

                let (ok, out) = Self.runAdminShell("/bin/bash '\(scriptURL.path)'")
                try? FileManager.default.removeItem(at: stageDir)

                DispatchQueue.main.async {
                    self.isBusy = false
                    self.refreshSIPStatus()
                    if ok {
                        if needsSSV {
                            self.needsRebootForSSV = true
                            self.setFeedback("✓ \(target.displayName) — \(self.l10n.bulkRebootNowHint)", isError: false)
                        } else {
                            self.setFeedback("✓ \(target.displayName)", isError: false)
                            self.scanAllApps()
                        }
                    } else {
                        self.setFeedback("SSV error: \(out)", isError: true)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Icon error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    var systemOnlySSVTargets: [BulkTargetOption] {
        allBulkTargets.filter { $0.kind == .ssvFinder || $0.kind == .ssvSystemApp || $0.targetPath == "/Applications/Safari.app" }
    }

    var allBulkTargets: [BulkTargetOption] {
        var opts: [BulkTargetOption] = [
            BulkTargetOption(
                id: "finder",
                displayName: "Finder (Dock + System)",
                targetPath: "/System/Library/CoreServices/Finder.app",
                kind: .ssvFinder
            )
        ]
        // Include Safari if present in /Applications (symlink to Cryptex on Sequoia)
        let safariPath = "/Applications/Safari.app"
        if FileManager.default.fileExists(atPath: safariPath) {
            opts.append(BulkTargetOption(
                id: safariPath,
                displayName: "Safari (System)",
                targetPath: safariPath,
                kind: .userApp
            ))
        }
        for app in systemApps {
            opts.append(BulkTargetOption(
                id: app.url.path,
                displayName: "\(app.name) (System)",
                targetPath: app.url.path,
                kind: .ssvSystemApp
            ))
        }
        for app in userApps where app.url.path != safariPath {
            opts.append(BulkTargetOption(
                id: app.url.path,
                displayName: app.name,
                targetPath: app.url.path,
                kind: .userApp
            ))
        }
        return opts
    }

    private static func normalizeIconKey(_ raw: String) -> String {
        var s = raw.lowercased()
        // Strip common icon-pack suffixes/prefixes
        let noise = [
            "macos27", "macos26", "macos15", "macos", "tahoe", "sequoia", "sonoma",
            "liquidglass", "liquid_glass", "liquid-glass", "glass", "icon",
            "1024x1024", "512x512", "256x256", "1024", "512", "@2x", "2x",
            "dark", "light", "alt", "new", "apple"
        ]
        for n in noise {
            s = s.replacingOccurrences(of: "_\(n)", with: "")
            s = s.replacingOccurrences(of: "-\(n)", with: "")
            s = s.replacingOccurrences(of: " \(n)", with: "")
            if s.hasPrefix("\(n)_") || s.hasPrefix("\(n)-") || s.hasPrefix("\(n) ") {
                s = String(s.dropFirst(n.count + 1))
            }
        }
        return s.filter { $0.isLetter || $0.isNumber }
    }

    private static let englishAliases: [String: String] = [
        "settings": "systemsettings",
        "preferences": "systemsettings",
        "systempreferences": "systemsettings",
        "systemsettings": "systemsettings",
        "sysprefs": "systemsettings",
        "appstore": "appstore",
        "activitymonitor": "activitymonitor",
        "audiomidi": "audiomidisetup",
        "audiomidisetup": "audiomidisetup",
        "airport": "airportutility",
        "airportutility": "airportutility",
        "bluetooth": "bluetoothfileexchange",
        "bluetoothfileexchange": "bluetoothfileexchange",
        "colorsync": "colorsyncutility",
        "colorsyncutility": "colorsyncutility",
        "digitalcolormeter": "digitalcolormeter",
        "colormeter": "digitalcolormeter",
        "diskutility": "diskutility",
        "findmy": "findmy",
        "fontbook": "fontbook",
        "imagecapture": "imagecapture",
        "imageplayground": "imageplayground",
        "iphonemirroring": "iphonemirroring",
        "keychain": "keychainaccess",
        "keychainaccess": "keychainaccess",
        "migrationassistant": "migrationassistant",
        "missioncontrol": "missioncontrol",
        "photobooth": "photobooth",
        "printcenter": "printcenter",
        "quicktime": "quicktimeplayer",
        "quicktimeplayer": "quicktimeplayer",
        "screensharing": "screensharing",
        "scripteditor": "scripteditor",
        "systeminfo": "systeminformation",
        "systeminformation": "systeminformation",
        "timemachine": "timemachine",
        "videos": "tv",
        "appletv": "tv",
        "tv": "tv",
        "voicememos": "voicememos",
        "voiceover": "voiceoverutility",
        "voiceoverutility": "voiceoverutility",
        "finder": "finder",
        "safari": "safari",
        "imessage": "messages",
        "messages": "messages",
        "facetime": "facetime",
        "calendar": "calendar",
        "ical": "calendar",
        "reminders": "reminders",
        "notes": "notes",
        "mail": "mail",
        "maps": "maps",
        "photos": "photos",
        "music": "music",
        "applemusic": "music",
        "podcasts": "podcasts",
        "books": "books",
        "ibooks": "books",
        "calculator": "calculator",
        "clock": "clock",
        "contacts": "contacts",
        "dictionary": "dictionary",
        "freeform": "freeform",
        "home": "home",
        "news": "news",
        "passwords": "passwords",
        "preview": "preview",
        "shortcuts": "shortcuts",
        "siri": "siri",
        "stickies": "stickies",
        "stocks": "stocks",
        "textedit": "textedit",
        "tips": "tips",
        "weather": "weather",
        "automator": "automator",
        "chess": "chess",
        "console": "console",
        "grapher": "grapher",
        "launchpad": "launchpad",
        "screenshot": "screenshot",
        "terminal": "terminal"
    ]

    func scanBulkIconFolder(_ folderURL: URL) {
        let fm = FileManager.default
        let validExts: Set<String> = ["png", "icns", "jpg", "jpeg", "tiff", "tif", "svg", "webp", "heic"]
        var files: [URL] = []

        if let enumerator = fm.enumerator(
            at: folderURL,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) {
            for case let url as URL in enumerator {
                let depth = url.pathComponents.count - folderURL.pathComponents.count
                if depth > 2 {
                    enumerator.skipDescendants()
                    continue
                }
                if validExts.contains(url.pathExtension.lowercased()) {
                    files.append(url)
                }
            }
        }
        files.sort { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }

        // Build lookup map of normalized target names -> BulkTargetOption
        let targets = allBulkTargets
        var lookup: [String: BulkTargetOption] = [:]
        // Prioritize system apps & Finder first
        for opt in targets where opt.kind != .userApp {
            let cleanName = opt.id == "finder"
                ? "finder"
                : URL(fileURLWithPath: opt.targetPath).deletingPathExtension().lastPathComponent
            let norm = Self.normalizeIconKey(cleanName)
            lookup[norm] = opt
        }
        // Fallback to user apps
        for opt in targets where opt.kind == .userApp {
            let cleanName = URL(fileURLWithPath: opt.targetPath).deletingPathExtension().lastPathComponent
            let norm = Self.normalizeIconKey(cleanName)
            if lookup[norm] == nil {
                lookup[norm] = opt
            }
        }

        var usedTargets: Set<String> = []
        var matches: [BulkIconMatch] = []
        for file in files {
            let stem = file.deletingPathExtension().lastPathComponent
            let rawNorm = Self.normalizeIconKey(stem)
            let canonical = Self.englishAliases[rawNorm] ?? rawNorm
            var matched = lookup[canonical] ?? lookup[rawNorm]

            // Partial prefix/contains fallback only for unambiguous system apps if exact failed
            if matched == nil && canonical.count >= 4 {
                if let exactKey = lookup.keys.first(where: { $0 == canonical }) {
                    matched = lookup[exactKey]
                }
            }

            let targetId: String?
            let autoSelect: Bool
            if let m = matched, !usedTargets.contains(m.id) {
                targetId = m.id
                autoSelect = true
                usedTargets.insert(m.id)
            } else if let m = matched {
                // Duplicate file for same app: show matched target but unchecked so user decides
                targetId = m.id
                autoSelect = false
            } else {
                targetId = nil
                autoSelect = false
            }

            matches.append(BulkIconMatch(
                sourceURL: file,
                sourceFileName: file.lastPathComponent,
                targetId: targetId,
                isSelected: autoSelect
            ))
        }

        // Put matched items at top for quick review
        matches.sort { a, b in
            if a.isSelected != b.isSelected { return a.isSelected && !b.isSelected }
            if (a.targetId != nil) != (b.targetId != nil) { return a.targetId != nil }
            return a.sourceFileName.localizedCaseInsensitiveCompare(b.sourceFileName) == .orderedAscending
        }

        self.bulkFolderURL = folderURL
        self.bulkMatches = matches
        let matchedCount = matches.filter { $0.targetId != nil && $0.isSelected }.count
        setFeedback("✓ \(folderURL.lastPathComponent): \(matchedCount)/\(matches.count) \(l10n.bulkMatchedLabel.lowercased())", isError: false)
    }

    func applyBulkSSVIcons() {
        let targetsById = Dictionary(uniqueKeysWithValues: allBulkTargets.map { ($0.id, $0) })
        let chosen = bulkMatches.compactMap { m -> (BulkIconMatch, BulkTargetOption)? in
            guard m.isSelected, let tid = m.targetId, let opt = targetsById[tid] else { return nil }
            return (m, opt)
        }
        guard !chosen.isEmpty else {
            setFeedback("No icons selected.", isError: true)
            return
        }
        let needsSSV = chosen.contains { $0.1.kind == .ssvSystemApp || $0.1.kind == .ssvFinder }
        if needsSSV && !canUseSSV {
            setFeedback("Disable SIP & Authenticated Root in Recovery Mode first.", isError: true)
            return
        }

        isBusy = true
        let applySquircle = bulkApplySquircle
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let stageDir = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_bulk_\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)

                var batchItems: [SSVBatchJob.Item] = []
                for (idx, pair) in chosen.enumerated() {
                    let (match, target) = pair
                    guard let srcImg = NSImage(contentsOf: match.sourceURL) else { continue }
                    let finalImg = self.prepareIconImage(srcImg, applySquircle: applySquircle)
                    let pngURL = stageDir.appendingPathComponent("icon_\(idx).png")
                    try self.writePNG(from: finalImg, size: 1024, to: pngURL)

                    var f1x: String? = nil
                    var f2x: String? = nil
                    if target.kind == .ssvFinder {
                        let u1 = stageDir.appendingPathComponent("finder_1x.png")
                        let u2 = stageDir.appendingPathComponent("finder_2x.png")
                        try self.writePNG(from: finalImg, size: 128, to: u1)
                        try self.writePNG(from: finalImg, size: 256, to: u2)
                        f1x = u1.path
                        f2x = u2.path
                    }

                    batchItems.append(SSVBatchJob.Item(
                        kind: target.kind.rawValue,
                        targetPath: target.targetPath,
                        renderedPNGPath: pngURL.path,
                        finder1xPNGPath: f1x,
                        finder2xPNGPath: f2x
                    ))
                }

                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                let job = SSVBatchJob(
                    ssvMountPath: self.ssvMountPath,
                    backupDir: backupDir,
                    items: batchItems
                )
                let manifestURL = stageDir.appendingPathComponent("batch.json")
                try JSONEncoder().encode(job).write(to: manifestURL)

                let exePath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments[0]
                let scriptURL = stageDir.appendingPathComponent("run_bulk.sh")
                let mountSection = needsSSV ? """
                if [ ! -d '\(self.ssvMountPath)/System/Applications' ]; then
                    mkdir -p '\(self.ssvMountPath)' || exit 1
                    ROOT_DEV=$(mount | head -n 1 | sed -E 's|^(/dev/disk[0-9]+s[0-9]+).*|\\1|')
                    mount -o nobrowse -t apfs "$ROOT_DEV" '\(self.ssvMountPath)' || exit 1
                fi
                """ : ""

                let commitSection = needsSSV ? """
                sync
                BLESS_OUT=$(bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot 2>&1)
                BLESS_RC=$?
                if [ $BLESS_RC -ne 0 ]; then
                    echo "$BATCH_OUT | Snapshot failed: $BLESS_OUT"
                    exit $BLESS_RC
                fi
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                umount '\(self.ssvMountPath)' 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "$BATCH_OUT · Snapshot OK"
                """ : """
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "$BATCH_OUT"
                """

                let scriptContent = """
                #!/bin/bash
                \(mountSection)
                BATCH_OUT=$('\(exePath)' --apply-ssv-batch '\(manifestURL.path)' 2>&1)
                RC=$?
                if [ $RC -ne 0 ]; then
                    echo "$BATCH_OUT"
                    exit $RC
                fi
                \(commitSection)
                """
                try scriptContent.write(to: scriptURL, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

                let (ok, out) = Self.runAdminShell("/bin/bash '\(scriptURL.path)'")
                try? FileManager.default.removeItem(at: stageDir)

                DispatchQueue.main.async {
                    self.isBusy = false
                    self.refreshSIPStatus()
                    if ok {
                        let summary = out.isEmpty ? "\(batchItems.count) icons applied" : out
                        if needsSSV {
                            self.needsRebootForSSV = true
                            self.setFeedback("✓ \(summary) — \(self.l10n.bulkRebootNowHint)", isError: false)
                        } else {
                            self.setFeedback("✓ \(summary)", isError: false)
                        }
                        self.scanAllApps()
                    } else {
                        self.setFeedback("Batch error: \(out)", isError: true)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Batch staging error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    func restoreAllSSVIcons() {
        guard canUseSSV else {
            setFeedback("Disable SIP & Authenticated Root in Recovery Mode first.", isError: true)
            return
        }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let stageDir = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_restore_\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)
                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                var paths = self.systemApps.map { $0.url.path }
                paths.append("/System/Library/CoreServices/Finder.app")
                let job = SSVRestoreJob(
                    ssvMountPath: self.ssvMountPath,
                    backupDir: backupDir,
                    appPaths: paths
                )
                let manifestURL = stageDir.appendingPathComponent("restore.json")
                try JSONEncoder().encode(job).write(to: manifestURL)

                let exePath = Bundle.main.executablePath ?? ProcessInfo.processInfo.arguments[0]
                let scriptURL = stageDir.appendingPathComponent("run_restore.sh")
                let scriptContent = """
                #!/bin/bash
                if [ ! -d '\(self.ssvMountPath)/System/Applications' ]; then
                    mkdir -p '\(self.ssvMountPath)' || exit 1
                    ROOT_DEV=$(mount | head -n 1 | sed -E 's|^(/dev/disk[0-9]+s[0-9]+).*|\\1|')
                    mount -o nobrowse -t apfs "$ROOT_DEV" '\(self.ssvMountPath)' || exit 1
                fi
                RES_OUT=$('\(exePath)' --restore-ssv-batch '\(manifestURL.path)' 2>&1)
                RC=$?
                if [ $RC -ne 0 ]; then
                    echo "$RES_OUT"
                    exit $RC
                fi
                sync
                BLESS_OUT=$(bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot 2>&1)
                BLESS_RC=$?
                if [ $BLESS_RC -ne 0 ]; then
                    echo "$RES_OUT | Snapshot failed: $BLESS_OUT"
                    exit $BLESS_RC
                fi
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                umount '\(self.ssvMountPath)' 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "$RES_OUT · Snapshot OK"
                """
                try scriptContent.write(to: scriptURL, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

                let (ok, out) = Self.runAdminShell("/bin/bash '\(scriptURL.path)'")
                try? FileManager.default.removeItem(at: stageDir)

                DispatchQueue.main.async {
                    self.isBusy = false
                    self.refreshSIPStatus()
                    if ok {
                        self.needsRebootForSSV = true
                        self.setFeedback("↺ \(out.isEmpty ? "SSV icons restored · Snapshot OK" : out) — \(self.l10n.bulkRebootNowHint)", isError: false)
                    } else {
                        self.setFeedback("Restore error: \(out)", isError: true)
                    }
                    self.scanAllApps()
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Restore error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    func replaceSSVFinderIcon(sourceImage: NSImage, applySquircle: Bool) {
        guard canUseSSV && isSSVMounted else {
            setFeedback("Mount SSV Root first.", isError: true)
            return
        }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let finalImg = self.prepareIconImage(sourceImage, applySquircle: applySquircle)
                let tmp1x = FileManager.default.temporaryDirectory.appendingPathComponent("finder_1x.png")
                let tmp2x = FileManager.default.temporaryDirectory.appendingPathComponent("finder_2x.png")
                try self.writePNG(from: finalImg, size: 128, to: tmp1x)
                try self.writePNG(from: finalImg, size: 256, to: tmp2x)

                let dockRes = "\(self.ssvMountPath)/System/Library/CoreServices/Dock.app/Contents/Resources"
                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                let cmd = """
                mkdir -p '\(backupDir)' && \
                if [ -f '\(dockRes)/finder.png' ] && [ ! -f '\(backupDir)/finder.png' ]; then cp '\(dockRes)/finder.png' '\(backupDir)/finder.png'; fi && \
                if [ -f '\(dockRes)/finder@2x.png' ] && [ ! -f '\(backupDir)/finder@2x.png' ]; then cp '\(dockRes)/finder@2x.png' '\(backupDir)/finder@2x.png'; fi && \
                cp '\(tmp1x.path)' '\(dockRes)/finder.png' && \
                cp '\(tmp2x.path)' '\(dockRes)/finder@2x.png' && \
                rm -f '\(tmp1x.path)' '\(tmp2x.path)'
                """
                let (ok, err) = Self.runAdminShell(cmd)
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback(ok ? "✓ Finder icon staged in SSV (commit snapshot & reboot)" : "Finder SSV error: \(err)", isError: !ok)
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("PNG error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    func commitSSVSnapshotAndFlush() {
        guard canUseSSV && isSSVMounted else { return }
        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let cmd = """
            sync && \
            bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot && \
            (rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true) && \
            (umount '\(self.ssvMountPath)' 2>/dev/null || true) && \
            (killall Dock 2>/dev/null || true)
            """
            let (ok, err) = Self.runAdminShell(cmd)
            DispatchQueue.main.async {
                self.isBusy = false
                self.refreshSIPStatus()
                if ok {
                    self.needsRebootForSSV = true
                    self.setFeedback("✓ SSV snapshot created! Reboot to apply system icons.", isError: false)
                } else {
                    self.setFeedback("Snapshot error: \(err)", isError: true)
                }
            }
        }
    }

    func promptMacReboot() {
        _ = Self.runShell("/usr/bin/osascript", args: ["-e", "tell application \"System Events\" to restart"])
    }

    /// Essential system apps excluded from SSV deletion so macOS stays safely usable.
    static let protectedSystemApps: Set<String> = [
        "System Settings.app", "System Preferences.app", "Finder.app",
        "Terminal.app", "Disk Utility.app", "Activity Monitor.app",
        "Keychain Access.app", "System Information.app", "Console.app"
    ]

    var removableSystemApps: [InstalledAppItem] {
        systemApps.filter { !Self.protectedSystemApps.contains($0.url.lastPathComponent) }
    }

    func removeSSVSystemApps(_ appsToDelete: [InstalledAppItem]) {
        guard canUseSSV else {
            setFeedback("Disable SIP & Authenticated Root in Recovery Mode first.", isError: true)
            return
        }
        let valid = appsToDelete.filter {
            let p = $0.url.path
            return p.hasPrefix("/System/Applications/") && p.hasSuffix(".app") && !p.contains("..") && !Self.protectedSystemApps.contains($0.url.lastPathComponent)
        }
        guard !valid.isEmpty else { return }

        isBusy = true
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            do {
                let stageDir = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_rm_\(UUID().uuidString)", isDirectory: true)
                try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)

                var rmLines: [String] = []
                for app in valid {
                    let esc = app.url.path.replacingOccurrences(of: "'", with: "'\\''")
                    rmLines.append("""
                    TARGET="\(self.ssvMountPath)\(esc)"
                    if [ -e "$TARGET" ]; then
                        chflags -R nouchg,noschg,norestricted "$TARGET" 2>/dev/null || true
                        rm -rf "$TARGET" || { echo "Failed to delete \(app.name)"; exit 1; }
                        if [ -e "$TARGET" ]; then echo "Still exists: \(app.name)"; exit 1; fi
                        DELETED=$((DELETED + 1))
                    fi
                    """)
                }

                let scriptURL = stageDir.appendingPathComponent("run_remove.sh")
                let scriptContent = """
                #!/bin/bash
                if [ ! -d '\(self.ssvMountPath)/System/Applications' ]; then
                    mkdir -p '\(self.ssvMountPath)' || exit 1
                    ROOT_DEV=$(mount | head -n 1 | sed -E 's|^(/dev/disk[0-9]+s[0-9]+).*|\\1|')
                    mount -o nobrowse -t apfs "$ROOT_DEV" '\(self.ssvMountPath)' || exit 1
                fi
                DELETED=0
                \(rmLines.joined(separator: "\n"))
                if [ "$DELETED" -eq 0 ]; then
                    echo "No apps deleted"
                    exit 1
                fi
                sync
                BLESS_OUT=$(bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot 2>&1)
                BLESS_RC=$?
                if [ $BLESS_RC -ne 0 ]; then
                    echo "Deleted $DELETED but snapshot failed: $BLESS_OUT"
                    exit $BLESS_RC
                fi
                rm -rf /Library/Caches/com.apple.iconservices.store /private/var/folders/*/*/C/com.apple.iconservices /private/var/folders/*/*/C/com.apple.dock.iconcache 2>/dev/null || true
                umount '\(self.ssvMountPath)' 2>/dev/null || true
                killall Dock 2>/dev/null || true
                echo "Deleted $DELETED system app(s) · Snapshot OK"
                """
                try scriptContent.write(to: scriptURL, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)

                let (ok, out) = Self.runAdminShell("/bin/bash '\(scriptURL.path)'")
                try? FileManager.default.removeItem(at: stageDir)

                DispatchQueue.main.async {
                    self.isBusy = false
                    self.refreshSIPStatus()
                    if ok {
                        self.needsRebootForSSV = true
                        self.setFeedback("✓ \(out) — \(self.l10n.bulkRebootNowHint)", isError: false)
                    } else {
                        self.setFeedback("Delete error: \(out)", isError: true)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("Delete staging error: \(error.localizedDescription)", isError: true)
                }
            }
        }
    }

    func flushIconCacheAndRestartDock() {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            _ = Self.runShell("/usr/bin/killall", args: ["Dock"])
            DispatchQueue.main.async {
                self?.setFeedback("✓ Dock restarted", isError: false)
            }
        }
    }

    // MARK: - Image Export & Helpers

    private func writePNG(from image: NSImage, size: Int, to url: URL) throws {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { throw NSError(domain: "Glyph", code: 1) }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()

        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "Glyph", code: 2)
        }
        try data.write(to: url)
    }

    private func writeICNS(from image: NSImage, to icnsURL: URL) throws {
        let iconset = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_\(UUID().uuidString).iconset", isDirectory: true)
        try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: iconset) }

        let specs: [(String, Int)] = [
            ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
        ]
        for (name, px) in specs {
            try writePNG(from: image, size: px, to: iconset.appendingPathComponent(name))
        }
        _ = Self.runShell("/usr/bin/iconutil", args: ["-c", "icns", iconset.path, "-o", icnsURL.path])
    }

    private func loadBackups() {
        guard let data = try? Data(contentsOf: backupIndexURL),
              let decoded = try? JSONDecoder().decode([BackupRecord].self, from: data) else { return }
        backups = decoded
    }

    private func saveBackups() {
        if let data = try? JSONEncoder().encode(backups) {
            try? data.write(to: backupIndexURL)
        }
    }

    private func recordBackup(for url: URL) {
        backups.removeAll { $0.targetPath == url.path }
        backups.insert(BackupRecord(targetPath: url.path, displayName: url.lastPathComponent, timestamp: Date()), at: 0)
        saveBackups()
    }

    private func removeBackup(for path: String) {
        backups.removeAll { $0.targetPath == path }
        saveBackups()
    }

    private func setFeedback(_ msg: String, isError: Bool) {
        statusMessage = msg
        statusIsError = isError
    }

    private static func runShell(_ path: String, args: [String]) -> String {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: path)
        proc.arguments = args
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        try? proc.run()
        proc.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8) ?? ""
    }

    private static func runAdminShell(_ shellCommand: String) -> (Bool, String) {
        let escaped = shellCommand
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = "do shell script \"\(escaped)\" with administrator privileges"
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        try? proc.run()
        proc.waitUntilExit()
        let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return (proc.terminationStatus == 0, out.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
