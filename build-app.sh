#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/ModuleCache
swiftc -parse-as-library -O -target "$(uname -m)-apple-macos13.0" -module-cache-path .build/ModuleCache Renamer.swift App.swift -o .build/KlasorAdi
BIN_DIR=".build"
APP="dist/Klasör Adı.app"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN_DIR/KlasorAdi" "$APP/Contents/MacOS/KlasorAdi"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>KlasorAdi</string>
<key>CFBundleIdentifier</key><string>local.klasoradi.app</string>
<key>CFBundleName</key><string>Klasör Adı</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --deep --sign - "$APP"
echo "Hazır: $APP"
