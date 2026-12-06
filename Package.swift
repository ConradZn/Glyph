// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Glyph",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Glyph", targets: ["Glyph"])
    ],
    targets: [
        .executableTarget(
            name: "Glyph",
            path: "Sources/Glyph",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("UniformTypeIdentifiers")
            ]
        )
    ]
)
