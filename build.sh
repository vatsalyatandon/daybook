#!/bin/bash
# Builds Daybook.app, installs it to ~/Applications, and opens it.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v swiftc >/dev/null 2>&1; then
  echo ""
  echo "Apple's developer tools aren't installed yet."
  echo "Run this, click Install in the popup, then run ./build.sh again:"
  echo ""
  echo "    xcode-select --install"
  echo ""
  exit 1
fi

APP="build/Daybook.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "Compiling…"
swiftc -O -swift-version 5 main.swift -o "$APP/Contents/MacOS/Daybook" -framework Cocoa -framework WebKit

cp index.html "$APP/Contents/Resources/"

echo "Building icon…"
ICONSET="build/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d icon.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Daybook</string>
  <key>CFBundleDisplayName</key><string>Daybook</string>
  <key>CFBundleIdentifier</key><string>local.daybook.app</string>
  <key>CFBundleExecutable</key><string>Daybook</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --deep -s - "$APP" >/dev/null 2>&1 || true

mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/Daybook.app"
cp -R "$APP" "$HOME/Applications/"

echo ""
echo "Installed to ~/Applications/Daybook.app"
echo "Your data lives in ~/Library/Application Support/Daybook"
open "$HOME/Applications/Daybook.app"
