#!/usr/bin/env bash
# Builds the release APKs exactly as the Release workflow publishes them, so
# that the Reproducible build check (ci.yml) builds the same thing. See
# docs/RELEASING.md, "Reproducible build".
#
#   tool/build_release_apks.sh VERSION BUILD_NUMBER OUTPUT_DIR [--one-by-one]
#
# Writes envelo-VERSION-{armeabi-v7a,arm64-v8a,x86_64,universal}.apk to
# OUTPUT_DIR. Signs with the release key when Gradle gets one (ENVELO_*
# variables or android/key.properties), with the debug key otherwise.
#
# --one-by-one builds each ABI on its own (--target-platform), from a clean
# build directory, the way an F-Droid recipe builds one APK per versionCode.
# The APKs must be the same either way.
set -euo pipefail

if (($# < 3 || $# > 4)) || { (($# == 4)) && [[ $4 != --one-by-one ]]; }; then
  echo "usage: $0 VERSION BUILD_NUMBER OUTPUT_DIR [--one-by-one]" >&2
  exit 2
fi
version=$1 build_number=$2 one_by_one=${4:-}
mkdir -p "$3"
dist=$(cd "$3" && pwd)
cd "$(dirname "$0")/../app"

flags=(
  --release
  --build-name="$version"
  --build-number="$build_number"
  --dart-define=ENVELO_VERSION="$version"
  --dart-define=ENVELO_UPDATER=true
)
outputs=build/app/outputs/flutter-apk

# Flutter's name for each ABI's --target-platform.
declare -A platforms=(
  [armeabi-v7a]=android-arm
  [arm64-v8a]=android-arm64
  [x86_64]=android-x64
)

if [[ $one_by_one ]]; then
  for abi in armeabi-v7a arm64-v8a x86_64; do
    flutter clean >/dev/null
    flutter build apk --split-per-abi --target-platform="${platforms[$abi]}" "${flags[@]}"
    cp "$outputs/app-$abi-release.apk" "$dist/envelo-$version-$abi.apk"
  done
  flutter clean >/dev/null
else
  flutter build apk --split-per-abi "${flags[@]}"
  for abi in armeabi-v7a arm64-v8a x86_64; do
    cp "$outputs/app-$abi-release.apk" "$dist/envelo-$version-$abi.apk"
  done
fi
flutter build apk "${flags[@]}"
cp "$outputs/app-release.apk" "$dist/envelo-$version-universal.apk"
