#!/bin/bash
# Builds iOSSourceFromMac/GMARMemory.zip (see ar_memory_framework.cpp). On a Mac with Xcode:  bash tools/mac/build_memory_framework.sh
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; N=GMARMemory; OUT="${TMPDIR:-/tmp}/gmar_memory"; rm -rf "$OUT"; mkdir -p "$OUT"
DEST="$ROOT/source/GMAR_gml/extensions/GMAR/iOSSourceFromMac"; ARGS=()
for s in "iphoneos iPhoneOS -miphoneos-version-min=15.0 -arch:arm64" "iphonesimulator iPhoneSimulator -mios-simulator-version-min=15.0 -arch:arm64:-arch:x86_64"; do
  read -r SDK PLAT MIN ARCHS <<< "$s"; F="$OUT/$SDK/$N.framework"; mkdir -p "$F"
  xcrun -sdk $SDK clang++ ${ARCHS//:/ } $MIN -std=c++20 -O2 -fvisibility=hidden -dynamiclib -install_name "@rpath/$N.framework/$N" \
    "$ROOT/tools/mac/ar_memory_framework.cpp" -o "$F/$N"
  cat > "$F/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleExecutable</key><string>$N</string>
<key>CFBundleIdentifier</key><string>com.gamemaker.gmar.memory</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleName</key><string>$N</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleSupportedPlatforms</key><array><string>$PLAT</string></array>
<key>MinimumOSVersion</key><string>15.0</string>
</dict></plist>
P
  plutil -convert binary1 "$F/Info.plist"; codesign -f -s - "$F" 2>/dev/null; ARGS+=(-framework "$F")
done
xcodebuild -create-xcframework "${ARGS[@]}" -output "$OUT/$N.xcframework" > /dev/null
rm -f "$DEST/$N.zip"; (cd "$OUT" && zip -qry "$DEST/$N.zip" "$N.xcframework"); ls -la "$DEST/$N.zip"
xcrun dyld_info -exports "$OUT/iphoneos/$N.framework/$N" | grep -c "__Z"
