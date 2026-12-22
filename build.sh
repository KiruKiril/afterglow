#!/bin/zsh
# Builds build/Afterglow.app and build/Afterglow.dmg. "test" only runs the tests.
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
APP=build/Afterglow.app
rm -rf $APP build/AppIcon.iconset
mkdir -p $APP/Contents/{MacOS,Resources} build/AppIcon.iconset
$SWIFTC Tools/icon.swift -o build/icon && build/icon build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o $APP/Contents/Resources/AppIcon.icns
pids=()
for arch in arm64 x86_64; do
  $SWIFTC -O -parse-as-library -target $arch-apple-macos$MIN Sources/*.swift -o build/Afterglow-$arch & pids+=($!)
done
for pid in $pids; do wait $pid; done
lipo -create build/Afterglow-{arm64,x86_64} -output $APP/Contents/MacOS/Afterglow
cat > $APP/Contents/Info.plist <<'P'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.afterglow</string>
<key>CFBundleName</key><string>Afterglow</string>
<key>CFBundleExecutable</key><string>Afterglow</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.1</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleLocalizations</key><array><string>en</string></array>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
codesign --force --sign - $APP

rm -rf build/dmg build/Afterglow.dmg
mkdir build/dmg
ditto $APP build/dmg/Afterglow.app
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname Afterglow -srcfolder build/dmg -format UDZO build/Afterglow.dmg
rm -rf build/dmg build/icon build/AppIcon.iconset build/Afterglow-{arm64,x86_64}
echo "Done: $APP and build/Afterglow.dmg"
