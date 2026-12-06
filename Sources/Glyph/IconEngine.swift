import Foundation
import AppKit
import CoreGraphics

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

/// Core macOS icon customization engine supporting BOTH:
/// 1. Full SIP-Enabled Mode: /Applications, folders, drives (NSWorkspace.setIcon) + SIP-safe Dock Launchers for Apple System Apps
/// 2. SSV System Mode (when SIP & Authenticated Root are disabled): mounts SSV, replaces /System/Applications & Finder Dock icons, blesses snapshot
final class GlyphIconEngine: ObservableObject {
    @Published var language: GlyphLang {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: "Glyph.language") }
    }
    @Published var autoSquircle: Bool = true
    @Published var userApps: [InstalledAppItem] = []
    @Published var systemApps: [InstalledAppItem] = []
    @Published var backups: [BackupRecord] = []

    // SIP / SSV state
    @Published var isSIPDisabled: Bool = false
    @Published var isAuthRootDisabled: Bool = false
    @Published var isSSVMounted: Bool = false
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

    /// Renders any input image into a crisp 1024×1024 macOS Tahoe squircle with HIG padding & subtle glass shadow.
    func prepareIconImage(_ source: NSImage, applySquircle: Bool) -> NSImage {
        let size: CGFloat = 1024
        guard applySquircle else { return source }

        return NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cs = CGColorSpace(name: CGColorSpace.sRGB)!
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            ctx.interpolationQuality = .high

            let inset = rect.width * 0.0975
            let tileRect = rect.insetBy(dx: inset, dy: inset)
            let radius = tileRect.width * 0.225
            let path = CGPath(roundedRect: tileRect, cornerWidth: radius, cornerHeight: radius, transform: nil)

            // Soft macOS drop shadow
            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -rect.width * 0.018),
                blur: rect.width * 0.036,
                color: CGColor(colorSpace: cs, components: [0, 0, 0, 0.36])!
            )
            ctx.addPath(path)
            ctx.setFillColor(CGColor(colorSpace: cs, components: [0.05, 0.05, 0.08, 1.0])!)
            ctx.fillPath()
            ctx.restoreGState()

            // Aspect-fill source image clipped inside squircle
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()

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

            // Subtle Liquid Glass inner rim
            ctx.addPath(path)
            ctx.setStrokeColor(CGColor(colorSpace: cs, components: [1, 1, 1, 0.22])!)
            ctx.setLineWidth(14.0)
            ctx.strokePath()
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
                let finalImg = self.prepareIconImage(sourceImage, applySquircle: applySquircle)
                let tmpICNS = FileManager.default.temporaryDirectory.appendingPathComponent("glyph_ssv_\(UUID().uuidString).icns")
                try self.writeICNS(from: finalImg, to: tmpICNS)

                let relPath = app.url.path
                let mountedApp = "\(self.ssvMountPath)\(relPath)"
                let backupDir = self.supportDir.appendingPathComponent("SSVBackups", isDirectory: true).path
                let cmd = """
                mkdir -p '\(backupDir)' && \
                ICON_NAME=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' '\(mountedApp)/Contents/Info.plist' 2>/dev/null || echo 'AppIcon') && \
                case "$ICON_NAME" in *.icns) ;; *) ICON_NAME="${ICON_NAME}.icns" ;; esac && \
                TARGET="\(mountedApp)/Contents/Resources/$ICON_NAME" && \
                if [ -f "$TARGET" ] && [ ! -f "\(backupDir)/\(app.name).icns" ]; then cp "$TARGET" "\(backupDir)/\(app.name).icns"; fi && \
                cp '\(tmpICNS.path)' "$TARGET" && \
                rm -f '\(tmpICNS.path)'
                """
                let (ok, err) = Self.runAdminShell(cmd)
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback(ok ? "✓ \(app.name) SSV icon replaced (commit snapshot to persist)" : "SSV error: \(err)", isError: !ok)
                }
            } catch {
                DispatchQueue.main.async {
                    self.isBusy = false
                    self.setFeedback("ICNS error: \(error.localizedDescription)", isError: true)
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
            bless --mount '\(self.ssvMountPath)' --bootefi --create-snapshot && \
            rm -rf /Library/Caches/com.apple.iconservices.store && \
            killall Dock || true
            """
            let (ok, err) = Self.runAdminShell(cmd)
            DispatchQueue.main.async {
                self.isBusy = false
                self.setFeedback(ok ? "✓ SSV snapshot created! Reboot to apply system icons." : "Snapshot error: \(err)", isError: !ok)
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
