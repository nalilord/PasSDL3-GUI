#!/usr/bin/env bash
# Build an isolated, debug-signed APK with the installed Windows SDK, NDK
# and Delphi compiler from WSL. This script never installs an application.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
case "${1:-probe}" in
  probe) name=NativeProbe; label="PSG text probe" ;;
  journal) name=PortableCallbacks; label="Field notes" ;;
  *) echo 'Use probe or journal.' >&2; exit 2 ;;
esac
: "${ANDROID_SDK_ROOT:?Set ANDROID_SDK_ROOT to the Windows Android SDK in WSL}"
: "${JAVA_HOME:?Set JAVA_HOME to the Windows JDK in WSL}"
studio="${BDS_STUDIO_ROOT:-/mnt/c/Program Files (x86)/Embarcadero/Studio}/${BDS_VERSION:-37.0}"
ndk="${ANDROID_NDK_ROOT:-$ANDROID_SDK_ROOT/ndk/27.1.12297006}"
tools="${ANDROID_BUILD_TOOLS:-$ANDROID_SDK_ROOT/build-tools/36.0.0}"
jdk="$JAVA_HOME/bin"
sdk="$ANDROID_SDK_ROOT/platforms/${ANDROID_PLATFORM:-android-36.1}/android.jar"
toolchain="$ndk/toolchains/llvm/prebuilt/windows-x86_64"
bin="$toolchain/bin"
arch="$toolchain/sysroot/usr/lib/aarch64-linux-android"
rtl="$studio/lib/android64/release"
deps="${PSG_ANDROID_DEPS:-$root/Bin/SDK/Android64}"
sample="$root/Examples/06_portable"
src="$sample/android"
jar="$deps/sdl/share/java/SDL3/SDL3-3.4.4.jar"
output="${OUTPUT_ROOT:-$root/Bin}/Android64"
[[ "$output" == /* ]] || output="$PWD/$output"
win() { wslpath -w "$1"; }
for file in "$sdk" "$jar" "$deps/build-ttf/libSDL3_ttf.so" "$bin/clang.exe" "$bin/ld.lld.exe" "$bin/llvm-ar.exe" \
    "$studio/bin/dccaarm64.exe" "$tools/aapt2.exe" "$tools/lib/d8.jar" "$tools/lib/apksigner.jar" \
    "$jdk/javac.exe" "$arch/23/libc.so"; do
  [[ -f "$file" ]] || { echo "Missing $file. Check the tool paths and run Tools/prepare-portable-android.sh." >&2; exit 1; }
done
if [[ -n "${PSG_ANDROID_DEBUG_KEY:-}" ]]; then
  if [[ "$PSG_ANDROID_DEBUG_KEY" != /* || ! -f "$PSG_ANDROID_DEBUG_KEY" ||
    "$(realpath "$PSG_ANDROID_DEBUG_KEY")" == "$root/"* ]]; then
    echo 'Use an existing, absolute debug keystore path outside the checkout.' >&2
    exit 1
  fi
fi
if [[ -n "${PSG_ANDROID_LAYOUT_SRC:-}" && "$name" == NativeProbe ]]; then
  PSG_ANDROID_LAYOUT_SRC="$(realpath "$PSG_ANDROID_LAYOUT_SRC")"
fi
mkdir -p "$output"
stage="$(mktemp -d "$output/$name.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
mkdir -p units class lib/arm64-v8a assets/licenses
abi="$stage/lib/arm64-v8a"
"$bin/llvm-strip.exe" --strip-unneeded -o "$(win "$abi/libSDL3.so")" \
  "$(win "$deps/sdl/lib/arm64-v8a/libSDL3.so")" </dev/null
"$bin/llvm-strip.exe" --strip-unneeded -o "$(win "$abi/libSDL3_ttf.so")" \
  "$(win "$deps/build-ttf/libSDL3_ttf.so")" </dev/null

compile=("$bin/clang.exe" --target=aarch64-linux-android23 -std=c11 -O2 -Wall -Wextra -Werror -fPIC
  -I"$(win "$deps/sdl/include")")
"${compile[@]}" -c "$(win "$src/psg_android.c")" -o android.o </dev/null
objects=(android.o)
defines=()
if [[ -n "${PSG_ANDROID_LAYOUT_SRC:-}" && "$name" == NativeProbe ]]; then
  python3 "$root/Tests/generate-android-layout.py" "$PSG_ANDROID_LAYOUT_SRC" "$stage"
  "${compile[@]}" -c layout.c -o layout.o </dev/null
  objects+=(layout.o)
  defines+=(-DPSG_ANDROID_LAYOUT)
fi
"$bin/llvm-ar.exe" rcs "$(win "$abi/libpsg_android.a")" "${objects[@]}" </dev/null

sources="$(win "$root/Lib/SDL3/units");$(win "$root/Source");$(win "$sample");$(win "$src");$(win "$rtl")"
dirs="$(win "$abi");$(win "$arch/23");$(win "$arch");$(win "$toolchain/lib/clang/18/lib/linux");$(win "$rtl")"
units="$(win "$stage/units")"
log="$output/$name.log"
# Use a relative script name so the linker's response file works with spaces.
cp "$src/delphi.ld" .
if ! "$studio/bin/dccaarm64.exe" --no-config -B -Q -TX.so "${defines[@]}" "-U$sources" "-I$sources;$(win "$stage")" \
    "-NSSystem;Xml;Data;Posix;Androidapi" "-N0$units" "-NU$units" "-E$(win "$abi")" \
    "--libpath:$dirs" "--linker:$(win "$bin/ld.lld.exe")" --linker-option:--script=delphi.ld \
    --max-page-size:16384 "$(win "$sample/callbacks/$name.dpr")" </dev/null >"$log" 2>&1; then
  tail -n 15 "$log" >&2
  exit 1
fi
"${compile[@]}" -shared "$(win "$root/Source/Native/psg_main.c")" \
  -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384 -Wl,--no-undefined -Wl,-soname,libmain.so \
  "-L$(win "$abi")" -lSDL3 "-l$name" -o "$(win "$abi/libmain.so")" </dev/null

"$jdk/javac.exe" -encoding UTF-8 -source 8 -target 8 -Xlint:-options -bootclasspath "$(win "$sdk")" \
  -classpath "$(win "$jar")" -d class "$(win "$src/FieldNotesActivity.java")" </dev/null
"$jdk/jar.exe" cf app.jar -C class . </dev/null
"$jdk/java.exe" -cp "$(win "$tools/lib/d8.jar")" com.android.tools.r8.D8 --min-api 23 \
  --lib "$(win "$sdk")" --output . app.jar "$(win "$jar")" </dev/null

cp -R "$sample/Portable.assets" assets/
cp "$root/LICENSE" assets/licenses/PSG.txt
cp "$root/Tests/Unicode/LICENSE.txt" assets/licenses/Unicode.txt
cp "$root/THIRD_PARTY_NOTICES.md" assets/licenses/
cp "$root/Lib/SDL3/LICENSE.md" assets/licenses/SDL3-for-Pascal.md
cp "$deps/sdl/share/licenses/SDL3/LICENSE.txt" assets/licenses/SDL3.txt
cp "$deps/ttf/LICENSE.txt" assets/licenses/SDL3_ttf.txt
external="$deps/ttf/external"
cp "$external/freetype/docs/FTL.TXT" assets/licenses/FreeType.txt
cp "$external/harfbuzz/COPYING" assets/licenses/HarfBuzz.txt
cp "$external/plutovg/LICENSE" assets/licenses/PlutoVG.txt
cp "$external/plutosvg/LICENSE" assets/licenses/PlutoSVG.txt
cp -R "$src/res" .
printf '<resources><string name="app_name">%s</string></resources>\n' "$label" >res/values/strings.xml
"$tools/aapt2.exe" compile --dir res -o resources.zip </dev/null
extra=()
if [[ "$name" == NativeProbe ]]; then extra+=(--rename-manifest-package org.passdl3.nativeprobe); fi
"$tools/aapt2.exe" link -I "$(win "$sdk")" --manifest "$(win "$src/AndroidManifest.xml")" \
  --debug-mode "${extra[@]}" -o unsigned.apk resources.zip </dev/null
# Keep POSIX archive names even when aapt2 runs on Windows.
zip -q -0 -r unsigned.apk assets classes.dex lib/arm64-v8a/*.so
"$tools/zipalign.exe" -P 16 -f 4 unsigned.apk aligned.apk </dev/null

# Use a fresh debug signature unless a dedicated debug keystore was supplied
# for a multi-build upgrade test. Do not look up any IDE or release keys.
if [[ -n "${PSG_ANDROID_DEBUG_KEY:-}" ]]; then
  key="$(win "$PSG_ANDROID_DEBUG_KEY")"
else
  temp="$(wslpath -u "$(cd /mnt/c && /mnt/c/Windows/System32/cmd.exe /d /c echo %TEMP% </dev/null | tr -d '\r')")"
  keydir="$(mktemp -d "$temp/PSG-XXXXXXXX")"
  trap 'rm -rf -- "$stage" "$keydir"' EXIT
  key="$(win "$keydir/debug.p12")"
  "$jdk/keytool.exe" -genkeypair -storetype PKCS12 -keystore "$key" -alias androiddebugkey \
    -keyalg RSA -keysize 2048 -validity 365 -dname 'CN=Android Debug,O=Android,C=US' \
    -storepass android -keypass android </dev/null
fi
signer=("$jdk/java.exe" -jar "$(win "$tools/lib/apksigner.jar")")
"${signer[@]}" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android \
  --v4-signing-enabled false --out "$name.apk" aligned.apk </dev/null
"${signer[@]}" verify --verbose "$name.apk" </dev/null
"$tools/zipalign.exe" -c -P 16 4 "$name.apk" </dev/null
python3 "$root/Tests/check-android-package.py" "$name.apk" "$arch/23"
mv "$name.apk" "$output/"
echo "Built debug APK $output/$name.apk"
