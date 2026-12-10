#!/bin/zsh
# Builds build/LightSpot.app with swiftc. No Xcode project needed.
#   UNIVERSAL=1                          build arm64 + x86_64 (for releases)
#   SIGN_IDENTITY="Developer ID ..."     sign with hardened runtime (notarizable); ad-hoc otherwise
set -euo pipefail
cd "$(dirname "$0")/.."

APP_NAME="LightSpot"
BUNDLE_ID="app.lightspot.LightSpot"
VERSION="1.0.0"
BUILD_NUMBER="1"
MIN_MACOS="26.0"

APP="build/$APP_NAME.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" build/obj

compile() {  # $1 = arch
    swiftc -O -wmo -swift-version 5 -target "$1-apple-macos$MIN_MACOS" \
        -framework AppKit -framework Carbon -framework ServiceManagement \
        Sources/*.swift -o "build/obj/LightSpot-$1"
}
if [[ -n "${UNIVERSAL:-}" ]]; then
    compile arm64; compile x86_64
    lipo -create build/obj/LightSpot-arm64 build/obj/LightSpot-x86_64 -output "$APP/Contents/MacOS/LightSpot"
else
    compile "$(uname -m)"
    cp "build/obj/LightSpot-$(uname -m)" "$APP/Contents/MacOS/LightSpot"
fi
# Icon: regenerate with scripts/make-icon.swift after changing Resources/icon-art.png.
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$APP_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleExecutable</key><string>LightSpot</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$BUILD_NUMBER</string>
    <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
    <key>NSHumanReadableCopyright</key><string>© 2026 Çağdaş Ağırtaş. MIT License.</string>
    <!-- No Dock icon, no menu bar. -->
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# Hardened runtime (--options runtime) is required for notarization. No entitlements needed.
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
else
    codesign --force --sign - "$APP"
fi
echo "Architectures: $(lipo -archs "$APP/Contents/MacOS/LightSpot")"
echo "Built $APP ($VERSION)"
