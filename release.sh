#!/bin/bash
set -e

APP_NAME="Switchboard"
VERSION="1.1.0"
BUILD_DIR=".build/release"
BUNDLE_DIR="$BUILD_DIR/$APP_NAME.app"
DMG_DIR=".build/dmg"
DMG_PATH=".build/$APP_NAME-$VERSION.dmg"

echo "==> Building release (arm64)..."
swift build -c release --arch arm64

echo "==> Building release (x86_64)..."
swift build -c release --arch x86_64

echo "==> Creating universal binary..."
ARM_BIN=".build/arm64-apple-macosx/release/$APP_NAME"
X86_BIN=".build/x86_64-apple-macosx/release/$APP_NAME"

echo "==> Creating app bundle..."
rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR/Contents/MacOS"
mkdir -p "$BUNDLE_DIR/Contents/Resources"

lipo -create "$ARM_BIN" "$X86_BIN" -output "$BUNDLE_DIR/Contents/MacOS/$APP_NAME"

if [ -f "AppIcon.icns" ]; then
    cp AppIcon.icns "$BUNDLE_DIR/Contents/Resources/AppIcon.icns"
fi

cat > "$BUNDLE_DIR/Contents/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>com.maxswinkels.switchboard</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Max Swinkels. All rights reserved.</string>
</dict>
</plist>
PLIST

echo "==> Signing app bundle..."
codesign --force --deep -s - "$BUNDLE_DIR"

echo "==> Creating DMG..."
rm -rf "$DMG_DIR"
mkdir -p "$DMG_DIR"
cp -R "$BUNDLE_DIR" "$DMG_DIR/"

# Create a symlink to Applications for drag-to-install
ln -s /Applications "$DMG_DIR/Applications"

rm -f "$DMG_PATH"
hdiutil create -volname "$APP_NAME" \
    -srcfolder "$DMG_DIR" \
    -ov -format UDZO \
    "$DMG_PATH"

rm -rf "$DMG_DIR"

echo ""
echo "=============================="
echo "  Release build complete!"
echo "=============================="
echo ""
echo "  App:  $BUNDLE_DIR"
echo "  DMG:  $DMG_PATH"
echo ""
echo "  To install:"
echo "    1. Open the DMG"
echo "    2. Drag Switchboard to Applications"
echo "    3. Right-click > Open (first launch only, to bypass Gatekeeper)"
echo ""
