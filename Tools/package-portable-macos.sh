#!/usr/bin/env bash
# Stage a local unsigned .app from an already linked macOS executable.
# Requires the release XCFrameworks, lipo and otool (or LLVM equivalents).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
fail() { echo "$*" >&2; exit 1; }
if [[ $# != 5 ]]; then
  echo 'Usage: package-portable-macos.sh arm64|x86_64 executable SDL3.xcframework SDL3_ttf.xcframework output.app' >&2
  exit 2
fi
arch="$1"
binary="$2"
dest="$5"
case "$arch" in arm64|x86_64) ;; *) fail "Unknown macOS architecture: $arch" ;; esac
[[ -f "$binary" && -x "$binary" ]] || fail "Missing linked executable: $binary"
[[ "$dest" == *.app && "$dest" != -* && ! -e "$dest" && ! -L "$dest" ]] || fail "Choose a new .app path"
lipo="${LIPO:-lipo}"
otool="${OTOOL:-otool}"
mkdir -p "$(dirname "$dest")"
stage="$(mktemp -d "$dest.tmp.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
contents="$stage/Contents"
frameworks="$contents/Frameworks"
resources="$contents/Resources"
mkdir -p "$contents/MacOS" "$resources/Licenses" "$frameworks"
cp "$binary" "$contents/MacOS/Portable"
cp -R "$root/Examples/06_portable/Portable.assets" "$resources/"
cp "$root/Examples/06_portable/macos/Info.plist" "$contents/"
cp "$root/LICENSE" "$resources/Licenses/PSG.txt"
cp "$root/Lib/SDL3/LICENSE.md" "$resources/Licenses/SDL3-for-Pascal.md"
cp "$root/Tests/Unicode/LICENSE.txt" "$resources/Licenses/Unicode.txt"
cp "$root/THIRD_PARTY_NOTICES.md" "$resources/Licenses/"

copy_framework() {
  local lib="$1" source="$2/macos-arm64_x86_64/$1.framework"
  [[ -f "$source/$lib" ]] || fail "Expected the macOS framework at $source"
  cp -RP "$source" "$frameworks/"
  [[ -f "$frameworks/$lib.framework/$lib" ]] || fail "Broken framework symlinks for $lib"
}

check_macho() {
  local file="$1" kind="$2" deps headers commands path
  "$lipo" "$file" -verify_arch "$arch" || fail "Missing $arch slice in $file"
  headers="$("$otool" -arch "$arch" -hv "$file")"
  [[ "$headers" == *"$kind"* ]] || fail "Expected $kind in $file"
  commands="$("$otool" -arch "$arch" -l "$file")"
  grep -Eiq 'LC_VERSION_MIN_MACOSX|platform[[:space:]]+(macos|1)[[:space:]]*$' <<<"$commands" ||
    fail "Expected a macOS deployment target in $file"
  deps="$("$otool" -arch "$arch" -L "$file")"
  if [[ "$kind" == EXECUTE ]]; then
    [[ "$commands" == *'path @executable_path/../Frameworks ('* ]] ||
      fail 'Link with -rpath @executable_path/../Frameworks'
    for lib in SDL3 SDL3_ttf; do
      [[ "$deps" == *"@rpath/$lib.framework/"* ]] || fail "Link the $lib framework"
    done
  fi
  while IFS= read -r path; do
    case "$path" in
      /usr/lib/*|/System/Library/*) ;;
      @rpath/*)
        [[ "$path" != *'/../'* && -f "$frameworks/${path#@rpath/}" ]] ||
          fail "Unresolved bundle dependency: $path" ;;
      *) fail "Unexpected dependency in $file: $path" ;;
    esac
  done < <(sed -n 's/^[[:space:]]*\(.*\) (compatibility version .*/\1/p' <<<"$deps")
  echo "Checked $arch $kind: ${file##*/}"
}

copy_framework SDL3 "$3"
copy_framework SDL3_ttf "$4"
check_macho "$contents/MacOS/Portable" EXECUTE
for lib in SDL3 SDL3_ttf; do
  check_macho "$frameworks/$lib.framework/$lib" DYLIB
done
mv "$stage" "$dest"
echo "Staged $dest for local macOS verification. Signing and launch are separate steps."
