#!/bin/bash
# On the Mac: builds test.mm with ar_gl.cpp and runs it in an iOS simulator of its own ("gmar_test_sim").
set -e
cd "$(dirname "$0")"
SRC=../../source/GMAR_gml/extensions/GMAR/source/src
BIN=/tmp/gmar_x/ios_gl_test; mkdir -p /tmp/gmar_x
xcrun -sdk iphonesimulator clang++ -std=c++17 -fobjc-arc -O1 -Wall -DGLES_SILENCE_DEPRECATION -target arm64-apple-ios15.0-simulator \
    -I$SRC -I$SRC/native test.mm $SRC/gl/ar_gl.cpp $SRC/ios/ar_ios_image.mm -framework Foundation -framework CoreVideo -framework OpenGLES -o $BIN
UDID=$(xcrun simctl list devices available | grep " gmar_test_sim (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/') || true
if [ -z "$UDID" ]; then
    RUNTIME=$(xcrun simctl list runtimes | grep -E "^iOS " | grep -v unavailable | tail -1 | sed -E 's/.* - (com\.apple\.[^ ]+).*/\1/')
    TYPE=$(xcrun simctl list devicetypes | grep -E "^iPhone 17 \(" | head -1 | sed -E 's/.*\((com\.apple\.[^)]+)\).*/\1/')
    UDID=$(xcrun simctl create gmar_test_sim "$TYPE" "$RUNTIME")
fi
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl spawn "$UDID" $BIN || true
xcrun simctl shutdown "$UDID"
