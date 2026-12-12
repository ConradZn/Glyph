import AppKit
import Foundation
import SwiftUI

if CommandLine.arguments.count >= 3 && CommandLine.arguments[1] == "--apply-ssv-batch" {
    let manifestURL = URL(fileURLWithPath: CommandLine.arguments[2])
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)

    do {
        let data = try Data(contentsOf: manifestURL)
        let job = try JSONDecoder().decode(SSVBatchJob.self, from: data)
        let fm = FileManager.default
        try? fm.createDirectory(atPath: job.backupDir, withIntermediateDirectories: true)

        var okCount = 0
        var failNames: [String] = []

        for item in job.items {
            guard let img = NSImage(contentsOfFile: item.renderedPNGPath) else {
                failNames.append(URL(fileURLWithPath: item.targetPath).lastPathComponent)
                continue
            }

            if item.kind == BulkTargetKind.ssvFinder.rawValue {
                let dockRes = "\(job.ssvMountPath)/System/Library/CoreServices/Dock.app/Contents/Resources"
                let f1Dest = "\(dockRes)/finder.png"
                let f2Dest = "\(dockRes)/finder@2x.png"
                let f1Bak = "\(job.backupDir)/finder.png"
                let f2Bak = "\(job.backupDir)/finder@2x.png"
                if fm.fileExists(atPath: f1Dest) && !fm.fileExists(atPath: f1Bak) {
                    try? fm.copyItem(atPath: f1Dest, toPath: f1Bak)
                }
                if fm.fileExists(atPath: f2Dest) && !fm.fileExists(atPath: f2Bak) {
                    try? fm.copyItem(atPath: f2Dest, toPath: f2Bak)
                }
                var finderOK = true
                if let p1 = item.finder1xPNGPath {
                    do {
                        let pngData = try Data(contentsOf: URL(fileURLWithPath: p1))
                        try? fm.removeItem(atPath: f1Dest)
                        try pngData.write(to: URL(fileURLWithPath: f1Dest), options: .atomic)
                        let written = (try? fm.attributesOfItem(atPath: f1Dest)[.size] as? NSNumber)?.intValue ?? 0
                        if written != pngData.count { finderOK = false }
                    } catch { finderOK = false }
                }
                if let p2 = item.finder2xPNGPath {
                    do {
                        let pngData = try Data(contentsOf: URL(fileURLWithPath: p2))
                        try? fm.removeItem(atPath: f2Dest)
                        try pngData.write(to: URL(fileURLWithPath: f2Dest), options: .atomic)
                        let written = (try? fm.attributesOfItem(atPath: f2Dest)[.size] as? NSNumber)?.intValue ?? 0
                        if written != pngData.count { finderOK = false }
                    } catch { finderOK = false }
                }
                let mountedFinderApp = "\(job.ssvMountPath)/System/Library/CoreServices/Finder.app"
                if fm.fileExists(atPath: mountedFinderApp) {
                    _ = NSWorkspace.shared.setIcon(img, forFile: mountedFinderApp, options: [])
                }
                if finderOK { okCount += 1 } else { failNames.append("Finder") }
            } else if item.kind == BulkTargetKind.ssvSystemApp.rawValue {
                let mountedApp = "\(job.ssvMountPath)\(item.targetPath)"
                if fm.fileExists(atPath: mountedApp) {
                    let ok = NSWorkspace.shared.setIcon(img, forFile: mountedApp, options: [])
                    let iconFile = "\(mountedApp)/Icon\r"
                    let rsrcFile = "\(iconFile)/..namedfork/rsrc"
                    let rsrcSize = (try? fm.attributesOfItem(atPath: rsrcFile)[.size] as? NSNumber)?.intValue ?? 0
                    if ok && fm.fileExists(atPath: iconFile) && rsrcSize > 0 {
                        try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: mountedApp)
                        okCount += 1
                    } else {
                        failNames.append(URL(fileURLWithPath: item.targetPath).lastPathComponent)
                    }
                } else {
                    failNames.append(URL(fileURLWithPath: item.targetPath).lastPathComponent)
                }
            } else {
                // User app or /Applications/Safari.app
                var target = item.targetPath
                var ok = NSWorkspace.shared.setIcon(img, forFile: target, options: [])
                if !ok {
                    // Fallback: if symlink (e.g. Safari -> Cryptex), try resolved path
                    let resolved = URL(fileURLWithPath: item.targetPath).resolvingSymlinksInPath().path
                    if resolved != item.targetPath {
                        target = resolved
                        ok = NSWorkspace.shared.setIcon(img, forFile: resolved, options: [])
                    }
                }
                let iconFile = "\(target)/Icon\r"
                let rsrcFile = "\(iconFile)/..namedfork/rsrc"
                let rsrcSize = (try? fm.attributesOfItem(atPath: rsrcFile)[.size] as? NSNumber)?.intValue ?? 0
                if ok && fm.fileExists(atPath: iconFile) && rsrcSize > 0 {
                    try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: target)
                    okCount += 1
                } else {
                    let name = URL(fileURLWithPath: item.targetPath).lastPathComponent
                    if name == "Safari.app" {
                        failNames.append("Safari (Cryptex read-only)")
                    } else {
                        failNames.append(name)
                    }
                }
            }
        }

        if failNames.isEmpty {
            print("\(okCount)/\(job.items.count) icons replaced")
            exit(0)
        } else {
            print("\(okCount)/\(job.items.count) replaced (skipped: \(failNames.joined(separator: ", ")))")
            exit(okCount > 0 ? 0 : 1)
        }
    } catch {
        fputs("Batch failed: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

if CommandLine.arguments.count >= 3 && CommandLine.arguments[1] == "--restore-ssv-batch" {
    let manifestURL = URL(fileURLWithPath: CommandLine.arguments[2])
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)

    do {
        let data = try Data(contentsOf: manifestURL)
        let job = try JSONDecoder().decode(SSVRestoreJob.self, from: data)
        let fm = FileManager.default
        var restored = 0

        for rel in job.appPaths {
            let mountedApp = "\(job.ssvMountPath)\(rel)"
            if fm.fileExists(atPath: mountedApp) {
                if NSWorkspace.shared.setIcon(nil, forFile: mountedApp, options: []) {
                    restored += 1
                }
            }
        }
        // Restore Finder Dock PNGs from backup if present
        let dockRes = "\(job.ssvMountPath)/System/Library/CoreServices/Dock.app/Contents/Resources"
        let f1Bak = "\(job.backupDir)/finder.png"
        let f2Bak = "\(job.backupDir)/finder@2x.png"
        if fm.fileExists(atPath: f1Bak) {
            try? fm.removeItem(atPath: "\(dockRes)/finder.png")
            try? fm.copyItem(atPath: f1Bak, toPath: "\(dockRes)/finder.png")
        }
        if fm.fileExists(atPath: f2Bak) {
            try? fm.removeItem(atPath: "\(dockRes)/finder@2x.png")
            try? fm.copyItem(atPath: f2Bak, toPath: "\(dockRes)/finder@2x.png")
        }
        print("Restored \(restored) system icons")
        exit(0)
    } catch {
        fputs("Restore failed: \(error.localizedDescription)\n", stderr)
        exit(1)
    }
}

if CommandLine.arguments.count >= 3 && CommandLine.arguments[1] == "--render-icons" {
    let outDir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
    let iconsetDir = outDir.appendingPathComponent("AppIcon.iconset", isDirectory: true)
    try? FileManager.default.createDirectory(at: iconsetDir, withIntermediateDirectories: true)

    func savePNG(_ size: Int, padded: Bool, to url: URL) {
        let img = GlyphIcon.fullColorNSImage(size: CGFloat(size), padded: padded)
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        img.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .copy, fraction: 1.0)
        NSGraphicsContext.restoreGraphicsState()
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: url)
        }
    }

    let specs: [(String, Int)] = [
        ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
    ]
    for (name, px) in specs {
        savePNG(px, padded: true, to: iconsetDir.appendingPathComponent(name))
    }
    savePNG(1024, padded: false, to: outDir.appendingPathComponent("icon-1024.png"))
    exit(0)
}

if CommandLine.arguments.count >= 3 && CommandLine.arguments[1] == "--render-screenshots" {
    let outDir = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
    try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    app.appearance = NSAppearance(named: .darkAqua)

    let engine = GlyphIconEngine()
    let prevLang = engine.language
    engine.language = .en
    RunLoop.main.run(until: Date().addingTimeInterval(0.35))

    func capture<V: View>(_ view: V, size: NSSize, filename: String) {
        let host = NSHostingView(rootView: view)
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame = NSRect(origin: .zero, size: size)
        let win = NSWindow(contentRect: NSRect(origin: NSPoint(x: -4000, y: -4000), size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        win.isOpaque = false
        win.backgroundColor = .clear
        win.appearance = NSAppearance(named: .darkAqua)
        win.contentView = host
        win.orderBack(nil)
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.30))

        if let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(size.width * 2),
            pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) {
            rep.size = size
            host.cacheDisplay(in: host.bounds, to: rep)
            if let data = rep.representation(using: .png, properties: [:]) {
                try? data.write(to: outDir.appendingPathComponent(filename))
            }
        }
        win.orderOut(nil)
    }

    let winSize = NSSize(width: 960, height: 660)
    capture(MainGlyphView(engine: engine, initialTab: .apps).frame(width: 960, height: 660).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)), size: winSize, filename: "apps.png")
    capture(MainGlyphView(engine: engine, initialTab: .folders).frame(width: 960, height: 660).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)), size: winSize, filename: "folders.png")
    capture(MainGlyphView(engine: engine, initialTab: .systemSSV).frame(width: 960, height: 660).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous)), size: winSize, filename: "ssv.png")

    engine.language = prevLang
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
