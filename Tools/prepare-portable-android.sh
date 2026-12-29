#!/usr/bin/env bash
# WSL + Windows NDK. Build an arm64-v8a SDL SDK with 16 KiB ELF alignment.
# The prebuilt 3.2.2 SDL3_ttf AAR uses 4 KiB alignment. Build that same
# release with the four submodules recorded by its upstream git tag.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:-${PSG_ANDROID_DEPS:-$root/Bin/SDK/Android64}}"
: "${ANDROID_NDK_ROOT:?Set ANDROID_NDK_ROOT to the Windows NDK r27b directory in WSL}"
: "${CMAKE_WINDOWS:?Set CMAKE_WINDOWS to the WSL path of cmake.exe}"
: "${NINJA_WINDOWS:?Set NINJA_WINDOWS to the WSL path of ninja.exe}"
for tool in "$CMAKE_WINDOWS" "$NINJA_WINDOWS" "$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake"; do
  [[ -f "$tool" ]] || { echo "Missing $tool" >&2; exit 1; }
done
if [[ -e "$dest" ]]; then
  echo "Output already exists. Choose a new directory for the Android SDK." >&2
  exit 1
fi
mkdir -p "$dest"
cd "$dest"
mkdir downloads ttf

fetch() {
  local url=$1 file="downloads/${1##*/}"
  curl --fail --location --retry 3 --silent --show-error --output "$file" "$url"
  echo "$2  $file" | sha256sum --check
}

fetch https://github.com/libsdl-org/SDL/releases/download/release-3.4.4/SDL3-devel-3.4.4-android.zip \
  da67b5a43442e449511399c65aa86b724419f92850cf36a2a8c7de72eb992bc0
unzip -qj downloads/SDL3-devel-3.4.4-android.zip 'SDL3-3.4.4.aar' -d downloads
python3 downloads/SDL3-3.4.4.aar -o sdl
fetch https://github.com/libsdl-org/SDL_ttf/releases/download/release-3.2.2/SDL3_ttf-3.2.2.tar.gz \
  63547d58d0185c833213885b635a2c0548201cc8f301e6587c0be1a67e1e045d
tar xzf downloads/SDL3_ttf-3.2.2.tar.gz --strip-components=1 -C ttf

module() {
  fetch "https://codeload.github.com/libsdl-org/$1/tar.gz/$2" "$3"
  mkdir -p "ttf/external/$1"
  tar xzf "downloads/$2" --strip-components=1 -C "ttf/external/$1" \
    --exclude='*/test/*' --exclude='*/perf/*'
}
module freetype 9973564cfa63763a3e4ac67c09147899539b1e07 026a05a49d114a1235d2926f4c03a9330e4b1a6efe7c217ec9607904c32907d4
module harfbuzz 564bf9818a18709776856533829c0c04950773d6 a448dd6c22d8e1e1cf39438c662251c1f97f810b8780eed4a6d6ada948c99ddc
module plutosvg 2983eb6919feea272d793bc386384e3f5b97b03c cd416a2bbc63f5ca9c7a3582ce0c06e69e15b6087aef991cf36c38f68851dc17
module plutovg 3e6f922f453da1c9e7d1d7f66cac1d9724a18b47 491ee12761688a61f98bf956fa858d4610d106ade950e0530f5b19ce195d0164

"$CMAKE_WINDOWS" -S ttf -B build-ttf -G Ninja "-DCMAKE_MAKE_PROGRAM=$(wslpath -w "$NINJA_WINDOWS")" \
  "-DCMAKE_TOOLCHAIN_FILE=$(wslpath -w "$ANDROID_NDK_ROOT/build/cmake/android.toolchain.cmake")" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-23 -DANDROID_STL=c++_static \
  -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DBUILD_SHARED_LIBS=ON -DSDLTTF_SAMPLES=OFF \
  -DSDLTTF_INSTALL=OFF -DSDLTTF_VENDORED=ON -DSDLTTF_STRICT=ON \
  "-DSDL3_DIR=$(wslpath -w "$PWD/sdl/lib/cmake/SDL3")" </dev/null
"$CMAKE_WINDOWS" --build build-ttf --parallel "${JOBS:-4}" --target SDL3_ttf-shared </dev/null
echo "Prepared SDL 3.4.4 and SDL_ttf 3.2.2 in $PWD"
