#!/usr/bin/env bash
# Stage binaries from the matching test suite in a disposable directory and
# exercise a named desktop session. No silent fallback to a dummy driver.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/Tools/build-target.sh"
case "${1:-}" in
  x11|wayland) export SDL_VIDEODRIVER="$1" ;;
  *) echo 'Use x11 or wayland followed by [Linux64|LinuxARM64] [fpc|delphi]' >&2; exit 2 ;;
esac
psg_select_target "${2:-Linux64}" "${3:-${PSG_COMPILER:-}}"
[[ "$PLATFORM" == Linux* ]] || { echo "Use a native Linux target" >&2; exit 2; }
psg_select_test_runner
out="${OUTPUT_ROOT:-$root/Bin/Tests}"
[[ "$out" == /* ]] || out="$root/$out"
src="$out/$TARGET_DIR"
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/app" "$stage/cwd"
for name in PlatformProbe AppWindowTests ViewportTests LifecycleTests BasicWindow Folio Portable; do
  if [[ ! -x "$src/$name" ]]; then
    echo "Missing $src/$name. Run bash Tests/run-tests.sh $PLATFORM $COMPILER first." >&2
    exit 1
  fi
  cp "$src/$name" "$stage/app/"
done
cp -R "$src/Portable.assets" "$stage/app/"
cd "$stage/cwd"
echo "Testing $PLATFORM $COMPILER using $SDL_VIDEODRIVER on $(uname -smr)"
readelf -h "$stage/app/Portable" | grep 'Machine:'
export PASSDL3_GUI_FONT="$stage/app/Portable.assets/LiberationSans-Regular.ttf"
export PSG_PORTABLE_TEST_DIR="$stage/data"
"${test_runner[@]}" "$stage/app/PlatformProbe"
"${test_runner[@]}" "$stage/app/AppWindowTests"
"${test_runner[@]}" "$stage/app/ViewportTests"
"${test_runner[@]}" "$stage/app/LifecycleTests"
"${test_runner[@]}" "$stage/app/BasicWindow" -smoke-test
"${test_runner[@]}" "$stage/app/Folio" -self-test
unset PASSDL3_GUI_FONT PASSDL3_GUI_EMOJI_FONT PSG_PORTABLE_ASSETS
"${test_runner[@]}" "$stage/app/Portable" -self-test
"${test_runner[@]}" "$stage/app/Portable" -verify-restart
echo "Desktop session checks passed for $PLATFORM $COMPILER on $SDL_VIDEODRIVER."
