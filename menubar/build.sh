#!/bin/sh
# Builds Jiggler.app and installs it to ~/Applications.
# Run again after changing mouse_jiggler.py or Jiggler.swift.
set -eu
cd "$(dirname "$0")/.."

python=$(python3 -c 'import sys, pyautogui; print(sys.executable)')
app="$HOME/Applications/Jiggler.app"
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT

mkdir -p "$build/Jiggler.app/Contents/MacOS" "$build/Jiggler.app/Contents/Resources"
swiftc -O menubar/Jiggler.swift -o "$build/Jiggler.app/Contents/MacOS/Jiggler"
cp mouse_jiggler.py "$build/Jiggler.app/Contents/Resources/"
cat > "$build/Jiggler.app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleIdentifier</key><string>local.jiggler.menubar</string>
    <key>CFBundleName</key><string>Jiggler</string>
    <key>CFBundleExecutable</key><string>Jiggler</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>PythonPath</key><string>$python</string>
</dict></plist>
PLIST
codesign --force --sign - "$build/Jiggler.app"

mkdir -p "$HOME/Applications"
pkill -x Jiggler || true
rm -rf "$app"
mv "$build/Jiggler.app" "$app"
echo "Installed $app"
