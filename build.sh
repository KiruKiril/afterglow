#!/bin/zsh
# Baut build/Abendrot.app und build/Abendrot.dmg. Mit "test" laufen nur die Tests.
set -e
cd "$(dirname "$0")"
unset SDKROOT
mkdir -p build
SWIFTC=(xcrun --sdk macosx swiftc -swift-version 5)
MIN=14.0
if [[ "$1" == test ]]; then
  $SWIFTC -target arm64-apple-macos$MIN Sources/Core.swift Tests/main.swift -o build/tests && build/tests
  exit
fi
APP=build/Abendrot.app
rm -rf $APP build/AppIcon.iconset
mkdir -p $APP/Contents/{MacOS,Resources} build/AppIcon.iconset
$SWIFTC Tools/icon.swift -o build/icon && build/icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o $APP/Contents/Resources/AppIcon.icns
pids=()
for arch in arm64 x86_64; do
  $SWIFTC -O -parse-as-library -target $arch-apple-macos$MIN Sources/*.swift -o build/Abendrot-$arch & pids+=($!)
done
for pid in $pids; do wait $pid; done
lipo -create build/Abendrot-{arm64,x86_64} -output $APP/Contents/MacOS/Abendrot
cat > $APP/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.abendrot</string>
<key>CFBundleName</key><string>Abendrot</string>
<key>CFBundleExecutable</key><string>Abendrot</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleDevelopmentRegion</key><string>de</string>
<key>CFBundleLocalizations</key><array><string>de</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - $APP

rm -rf build/dmg build/Abendrot.dmg
mkdir build/dmg
ditto $APP build/dmg/Abendrot.app
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname Abendrot -srcfolder build/dmg -format UDZO build/Abendrot.dmg
rm -rf build/dmg build/icon build/AppIcon.iconset build/Abendrot-{arm64,x86_64}
echo "Fertig: $APP und build/Abendrot.dmg"
