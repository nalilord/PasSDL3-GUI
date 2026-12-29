#!/usr/bin/env bash
# Build, extract, and exercise Field notes from a clean working directory.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/Tools/build-target.sh"
psg_select_target "${1:-Win64}" "${2:-${PSG_COMPILER:-}}"
if [[ "$PLATFORM" == Win32 || $# -gt 2 ]]; then
  echo 'Use Win64, Linux64 or LinuxARM64 followed by an optional compiler.' >&2
  exit 2
fi
psg_select_test_runner
out="${PSG_RELEASE_DIR:-$root/Bin/Releases}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
work="$(mktemp -d "$out/build.XXXXXXXX")"
trap 'rm -rf -- "$work"' EXIT
name="FieldNotes-$TARGET_DIR"
base="$work/$name"
build="$work/build/$TARGET_DIR"
mkdir -p "$base/Licenses" "$build"
if [[ "$PLATFORM" == Win64 ]]; then
  bash "$root/Tools/stage-win64-runtime.sh" "$base"
  exe=FieldNotes.exe
  archive="$name.zip"
  temp="$(wslpath -u "$(cd /mnt/c && /mnt/c/Windows/System32/cmd.exe /d /c echo %TEMP% </dev/null | tr -d '\r')")"
else
  prefix="${PSG_SDL_PREFIX:-$root/Bin/SDK/SDL}"
  for lib in SDL3 SDL3_ttf; do
    if [[ ! -s "$prefix/lib/lib$lib.so.0" ]]; then
      echo "Missing lib$lib.so.0. Run Tools/prepare-linux-sdl.sh or set PSG_SDL_PREFIX." >&2
      exit 1
    fi
    cp -L "$prefix/lib/lib$lib.so.0" "$base/"
    cp "$prefix/share/licenses/$lib/LICENSE.txt" "$base/Licenses/$lib.txt"
    # FPC already searches its build directory, including paths with spaces.
    if [[ "$COMPILER" == fpc ]]; then cp "$base/lib$lib.so.0" "$build/lib$lib.so"; fi
  done
  exe=FieldNotes
  archive="$name.tar.gz"
  temp="${TMPDIR:-/tmp}"
fi
OUTPUT_ROOT="$work/build" bash "$root/build-wsl-generic.sh" Examples/06_portable/Portable.dpr "$PLATFORM" "$COMPILER"
cp "$build/${exe/FieldNotes/Portable}" "$base/$exe"
cp -R "$build/Portable.assets" "$base/"
cp "$root/Examples/06_portable/QuickStart.txt" "$base/"
cp "$root/LICENSE" "$base/Licenses/PSG.txt"
cp "$root/Lib/SDL3/LICENSE.md" "$base/Licenses/SDL3-for-Pascal.md"
cp "$root/Tests/Unicode/LICENSE.txt" "$base/Licenses/Unicode.txt"
sed -e 's|(Tests/Unicode/LICENSE.txt)|(Unicode.txt)|' \
    -e 's|(Examples/06_portable/Portable.assets/|(../Portable.assets/|' \
    -e 's|(Examples/06_portable)|(..)|' "$root/THIRD_PARTY_NOTICES.md" > "$base/Licenses/THIRD_PARTY_NOTICES.md"
smoke="$(mktemp -d "$temp/Field notes.XXXXXXXX")"
trap 'rm -rf -- "$work" "$smoke"' EXIT
cd "$work"
if [[ "$PLATFORM" == Win64 ]]; then
  zip -q -r "$archive" "$name"
  unzip -q "$archive" -d "$smoke"
  export WSLENV="${WSLENV:+$WSLENV:}SDL_VIDEODRIVER:PSG_PORTABLE_TEST_DIR/p"
else
  printf '\nLinux requires glibc, FreeType, HarfBuzz and a working SDL video backend.\n' >> "$base/QuickStart.txt"
  if [[ "$COMPILER" == delphi ]]; then
    echo 'The Delphi build also needs the system ICU runtime.' >> "$base/QuickStart.txt"
  fi
  readelf -d "$base/$exe" | grep -F '[$ORIGIN]'
  tar czf "$archive" "$name"
  tar xzf "$archive" -C "$smoke"
fi
mkdir "$smoke/cwd"
(
  cd "$smoke/cwd"
  unset LD_LIBRARY_PATH PSG_PORTABLE_ASSETS PSG_PORTABLE_DATA PSG_PORTABLE_CAPTURE PASSDL3_GUI_FONT PASSDL3_GUI_EMOJI_FONT
  export SDL_VIDEODRIVER=dummy PSG_PORTABLE_TEST_DIR="$smoke/data"
  "${test_runner[@]}" "$smoke/$name/$exe" -self-test
  "${test_runner[@]}" "$smoke/$name/$exe" -verify-restart
  diff -qr "$base" "$smoke/$name"
)
sha256sum "$archive" > "$archive.sha256"
mv "$archive" "$archive.sha256" "$out/"
(cd "$out" && sha256sum -c "$archive.sha256")
