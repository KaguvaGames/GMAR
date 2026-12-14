#!/bin/bash
# Builds GMAR.zip (the iOS xcframework) and links the demo for a real device and for the simulator, without signing.
#     bash tools/mac/ios_build.sh [work folder]
# It proves that everything compiles and links; AR itself only runs on a device (TESTING.md).
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmar_x/ios}"
export PATH="$HOME/tools/bin:$PATH"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
IGOR="$RT/bin/igor/osx/arm64/Igor"
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
OUT="$WORK/out"
rm -rf "$WORK"; mkdir -p "$WORK/proj" "$OUT"

echo "== xcframework"
EXT="$ROOT/source/GMAR_gml/extensions/GMAR/source"
(cd "$EXT" && cmake --preset ios-xcframework-native-release > "$OUT/cmake.log" 2>&1 \
    && cmake --build --preset gmar-ios-xcframework-native-release >> "$OUT/cmake.log" 2>&1) \
    || { echo "XCFRAMEWORK BUILD FAILED"; grep -E "error" "$OUT/cmake.log" | head -20; exit 1; }
grep -E "warning:" "$OUT/cmake.log" | grep -v "has no symbols" | sort -u | head -10

echo "== igor ($(basename "$RT"))"
# build a copy of the project, never the repo folder (Igor writes beside it)
cp -R "$ROOT/source/GMAR_gml/." "$WORK/proj/"
rm -rf "$WORK/proj/extensions/GMAR/source/out"
(cd "$WORK" && "$IGOR" -j=8 "--project=$WORK/proj/GMAR.yyp" --config=Default "--rp=$RT" "--uf=$UF" \
    "--cache=$WORK/cache" "--temp=$WORK/temp" "--of=$WORK/bin/game.ios" "--tf=$WORK/bin/GMAR.ipa" -r=VM -- ios Package \
    > "$OUT/igor.log" 2>&1)
XP="$WORK/bin/GMAR"
[ -d "$XP/GMAR.xcodeproj" ] || { echo "IGOR MADE NO XCODE PROJECT"; grep -iE "error" "$OUT/igor.log" | head -20; exit 1; }
# Igor leaves Fw/ empty when it runs on the Mac itself (the IDE unzips the framework when it builds remotely)
unzip -q -o "$WORK/proj/extensions/GMAR/iOSSourceFromMac/GMAR.zip" -d "$XP/Fw"

for TARGET in iphoneos iphonesimulator; do
    echo "== xcodebuild $TARGET (no signing)"
    PLATFORM="iOS"; [ $TARGET = iphonesimulator ] && PLATFORM="iOS Simulator"
    (cd "$XP" && xcodebuild -project GMAR.xcodeproj -scheme GMAR -configuration Release -sdk $TARGET \
        -destination "generic/platform=$PLATFORM" -derivedDataPath "$WORK/dd" CODE_SIGNING_ALLOWED=NO \
        IPHONEOS_DEPLOYMENT_TARGET=15.0 build > "$OUT/xcodebuild_$TARGET.log" 2>&1)
    if ! grep -q "BUILD SUCCEEDED" "$OUT/xcodebuild_$TARGET.log"; then
        echo "FAILED"; grep -E "error:|Undefined symbols|referenced from" "$OUT/xcodebuild_$TARGET.log" | sort -u | head -30; exit 1
    fi
    APP="$WORK/dd/Build/Products/Release-$TARGET/GMAR.app"
    echo "ok: $APP ($(lipo -archs "$APP/GMAR"))"
    plutil -p "$APP/Info.plist" | grep -E "Camera|arkit|RequiredDevice|MinimumOS"
    otool -L "$APP/GMAR" | grep -E "ARKit|OpenGLES"
    # without the framework in GMAR.yy the app links too, but has no GMAR in it
    nm "$APP/GMAR" 2>/dev/null | grep -q "_gmar_get_frame_api" || { echo "FAILED: GMAR is not in the app"; exit 1; }
    xcrun dyld_info -exports "$APP/GMAR" | grep gmar_get_frame_api
done
