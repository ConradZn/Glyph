#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="Glyph"
BUNDLE_ID="io.github.conradzn.glyph"
VERSION="1.1.0"

BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
ASSETS_DIR="$ROOT_DIR/assets"

echo "==> Building $APP_NAME (release)..."
cd "$ROOT_DIR"
swift build -c release -j 2

BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
mkdir -p "$ASSETS_DIR"
"$BIN_PATH" --render-icons "$ASSETS_DIR"
iconutil -c icns "$ASSETS_DIR/AppIcon.iconset" -o "$ASSETS_DIR/AppIcon.icns"
rm -rf "$ASSETS_DIR/AppIcon.iconset"

rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"
cp "$BIN_PATH" "$APP_BUNDLE/Contents/MacOS/$APP_NAME"
cp "$ASSETS_DIR/AppIcon.icns" "$APP_BUNDLE/Contents/Resources/AppIcon.icns"

cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>cs</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>$BUNDLE_ID</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSHumanReadableCopyright</key>
    <string>Developed by ConradZn.</string>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_BUNDLE"

rm -f "$BUILD_DIR/Glyph-v1.1.zip" "$BUILD_DIR/Glyph-v1.1.dmg"
ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$BUILD_DIR/Glyph-v1.1.zip"
DMG_STAGING="/tmp/glyph_dmg_stage"
rm -rf "$DMG_STAGING"
mkdir -p "$DMG_STAGING"
cp -R "$APP_BUNDLE" "$DMG_STAGING/Glyph.app"
ln -s /Applications "$DMG_STAGING/Applications"
hdiutil create -volname "Glyph" -srcfolder "$DMG_STAGING" -ov -format UDZO "$BUILD_DIR/Glyph-v1.1.dmg" >/dev/null
rm -rf "$DMG_STAGING"

echo "==> Built successfully: $APP_BUNDLE"
