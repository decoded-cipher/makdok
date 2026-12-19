#!/bin/bash
# Builds, signs and packages dist/Makdok.app. Pass --zip to also make a release zip.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="1.0.0"
BUNDLE_ID="io.github.decoded-cipher.makdok"
# "-" signs for this Mac only. Set SIGN_IDENTITY to a Developer ID to share the app.
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
APP="dist/Makdok.app"

swift build --configuration release --product Makdok
BINARY="$(swift build --configuration release --show-bin-path)/Makdok"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BINARY" "$APP/Contents/MacOS/Makdok"
strip -x "$APP/Contents/MacOS/Makdok"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleExecutable</key><string>Makdok</string>
	<key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
	<key>CFBundleName</key><string>Makdok</string>
	<key>CFBundlePackageType</key><string>APPL</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$VERSION</string>
	<key>LSMinimumSystemVersion</key><string>14.0</string>
	<key>LSUIElement</key><true/>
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
