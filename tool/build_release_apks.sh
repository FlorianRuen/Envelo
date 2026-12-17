#!/usr/bin/env bash
# Builds the release APKs exactly as the Release workflow publishes them. The
# Reproducible build check (ci.yml) runs it twice and compares the APKs, and
# an F-Droid recipe should run it too. See docs/RELEASING.md, "Reproducible
# build".
#
#   tool/build_release_apks.sh VERSION BUILD_NUMBER OUTPUT_DIR
#
# Writes envelo-VERSION-{armeabi-v7a,arm64-v8a,x86_64,universal}.apk to
# OUTPUT_DIR. Signs with the release key when Gradle gets one (ENVELO_*
# variables or android/key.properties), with the debug key otherwise.
#
# The Dart compiler writes the absolute path of the app's
# .dart_tool/flutter_build/dart_plugin_registrant.dart into libapp.so, and
# Flutter has no option to remap it. So the build never runs where the
# repository happens to be checked out: the script copies it to a fixed
# directory, ENVELO_BUILD_DIR (default /tmp/envelo-build), and builds there.
# Two checkouts in different places then give the same APKs.
set -euo pipefail

if (($# != 3)); then
  echo "usage: $0 VERSION BUILD_NUMBER OUTPUT_DIR" >&2
  exit 2
fi
version=$1 build_number=$2
mkdir -p "$3"
dist=$(cd "$3" && pwd)
source=$(cd "$(dirname "$0")/.." && pwd)
build_dir=${ENVELO_BUILD_DIR:-/tmp/envelo-build}

# The directory is emptied first: refuse one the script did not create.
marker="$build_dir/.envelo-build"
if [[ -e $build_dir && ! -e $marker ]]; then
  echo "$build_dir exists and was not made by $0: remove it, or set ENVELO_BUILD_DIR." >&2
  exit 1
fi
rm -rf "$build_dir"
mkdir -p "$build_dir"
touch "$marker"
# The files git knows (tracked, or new and not ignored): no build output, no
# .dart_tool, nothing left by an earlier build. Plus the local signing
# settings, if any.
git -C "$source" ls-files -z --cached --others --exclude-standard \
  | tar -C "$source" --null -T - -cf - | tar -C "$build_dir" -xf -
if [[ -f $source/app/android/key.properties ]]; then
  cp "$source/app/android/key.properties" "$build_dir/app/android/"
fi
echo "Building in $build_dir (copied from $source)"

cd "$build_dir"
flutter pub get --enforce-lockfile
cd app
flags=(
  --release
  --build-name="$version"
  --build-number="$build_number"
  --dart-define=ENVELO_VERSION="$version"
  --dart-define=ENVELO_UPDATER=true
)
outputs=build/app/outputs/flutter-apk

# All ABIs in one command: the APK of each ABI lists the ABIs built with it
# (assets/flutter_assets/NativeAssetsManifest.json), so building one ABI on
# its own (--target-platform) gives a different APK.
flutter build apk --split-per-abi "${flags[@]}"
for abi in armeabi-v7a arm64-v8a x86_64; do
  cp "$outputs/app-$abi-release.apk" "$dist/envelo-$version-$abi.apk"
done
flutter build apk "${flags[@]}"
cp "$outputs/app-release.apk" "$dist/envelo-$version-universal.apk"
