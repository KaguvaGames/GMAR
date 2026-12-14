#!/bin/bash
# Builds libGMAR.so for Android. Needs cmake and ninja on PATH, ANDROID_NDK_HOME (r27 or newer), and Google's ARCore
# library (python tools/android/fetch_arcore.py).
#     bash tools/android/build_native.sh [arm64-v8a | armeabi-v7a | x86_64]
set -e
: "${ANDROID_NDK_HOME:?set it to the NDK folder}"
cd "$(dirname "$0")/../../source/GMAR_gml/extensions/GMAR/source"
for abi in ${1:-arm64-v8a armeabi-v7a x86_64}; do
    cmake --preset "android-$abi-release"
    cmake --build --preset "android-$abi-release"
done
