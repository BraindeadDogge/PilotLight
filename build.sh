#!/bin/sh
# Builds a universal (Apple silicon + Intel) build.noindex/PilotLight.app and dist/PilotLight.zip.
set -e
cd "$(dirname "$0")"
VERSION="${1:-0.0.0}"
APP=build.noindex/PilotLight.app # .noindex: keeps dev builds out of Spotlight
BIN="$APP/Contents/MacOS/PilotLight"

rm -rf "$APP" dist
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" dist
cp icon/AppIcon.icns icon/flame-lit.png icon/flame-stale.png "$APP/Contents/Resources/" # regenerate with: swift icon/make_icon.swift && iconutil -c icns icon/AppIcon.iconset -o icon/AppIcon.icns
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos14" PilotLight.swift -o "dist/PilotLight-$arch"
done
lipo -create dist/PilotLight-arm64 dist/PilotLight-x86_64 -output "$BIN"
rm dist/PilotLight-arm64 dist/PilotLight-x86_64

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>PilotLight</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>io.github.braindeaddogge.PilotLight</string>
<key>CFBundleName</key><string>PilotLight</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$VERSION</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
EOF

xattr -cr "$APP" # codesign refuses Finder metadata
codesign --force -s - "$APP" # ad-hoc seal: required for Launch at Login
ditto -c -k --keepParent "$APP" dist/PilotLight.zip
echo "Built $(pwd)/$APP and dist/PilotLight.zip"
