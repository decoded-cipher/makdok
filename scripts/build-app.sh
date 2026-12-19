#!/bin/bash
# Builds, signs and packages dist/Makdok.app. Pass --zip to also make a release zip.
# SWIFT_BUILD_FLAGS adds options to the build, such as the --disable-sandbox Homebrew needs.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="1.0.0"
BUNDLE_ID="io.github.decoded-cipher.makdok"
# "-" signs for this Mac only. Set SIGN_IDENTITY to a Developer ID to share the app.
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP="dist/Makdok.app"

# Optimize for size. Nearly all the work happens inside macOS, so this costs no speed.
BUILD=(swift build --configuration release --product Makdok -Xswiftc -Osize -Xcc -Oz ${SWIFT_BUILD_FLAGS:-})
"${BUILD[@]}"
BINARY="$("${BUILD[@]}" --show-bin-path)/Makdok"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/Makdok"
strip -rSTx "$APP/Contents/MacOS/Makdok"
cp assets/Makdok.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>Makdok</string>
	<key>CFBundleIconFile</key><string>Makdok</string>
	<key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
	<key>CFBundleName</key><string>Makdok</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$VERSION</string>
	<key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
	<key>LSMinimumSystemVersion</key><string>14.0</string>
	<key>LSUIElement</key><true/>
	<key>NSHumanReadableCopyright</key><string>Copyright © 2026 Arjun Krishna</string>
</dict>
</plist>
PLIST

codesign --force --options runtime --entitlements scripts/Makdok.entitlements --sign "$SIGN_IDENTITY" "$APP"
codesign --verify --strict "$APP"
echo "Built $APP ($VERSION)"

if [[ "${1:-}" == "--zip" ]]; then
    ZIP="dist/Makdok-$VERSION.zip"
    rm -f "$ZIP"
    ditto -c -k --keepParent "$APP" "$ZIP"
    echo "Packed $ZIP"
fi
