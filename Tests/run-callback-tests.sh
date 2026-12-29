#!/usr/bin/env bash
# Build the C callback executable and a real Pascal application library.
# Run in a private working directory without relying on process arguments
# or an SDL event loop in a Pascal program.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
cc="${CC:-cc}"
fpc="${FPC:-fpc}"
native=Source/Native
sample=Examples/06_portable
mkdir "$stage/cwd"
export SDL_VIDEODRIVER="${SDL_VIDEODRIVER:-dummy}"
export PSG_PORTABLE_TEST_DIR="$stage/data"
unset PSG_PORTABLE_DATA PSG_PORTABLE_ASSETS PASSDL3_GUI_FONT PASSDL3_GUI_EMOJI_FONT
flags=(-std=c11 -Wall -Wextra -Werror -I"$native")
sdl_flags="$(pkg-config --cflags --libs sdl3)"
read -r -a sdl <<< "$sdl_flags"
sanitizers=()
if [[ "${PSG_SANITIZE:-0}" == 1 ]]; then
  sanitizers=(-g -O1 '-fsanitize=address,undefined' -fno-sanitize-recover=all)
fi
"$cc" "${flags[@]}" "${sanitizers[@]}" -DSDL_MAIN_NOIMPL "$native/psg_main.c" \
  Tests/CallbackBridgeTests.c "${sdl[@]}" -o "$stage/bridge"
"$stage/bridge"

build_app() {
  local name=$1 dir="$stage/$1"
  mkdir -p "$dir/units"
  if ! "$fpc" -B -Cg -O1 -Fl"$(dirname "$("$cc" -print-file-name=crtbegin.o)")" \
      "-Fl$(pkg-config --variable=libdir sdl3)" "-Fl$(pkg-config --variable=libdir sdl3-ttf)" \
      -FuLib/SDL3/units -FuSource -Fu"$sample" -FU"$dir/units" -FE"$dir" \
      -o"$dir/libpsg.so" "$sample/callbacks/$name.dpr" >"$dir/compiler.log" 2>&1; then
    tail -n 25 "$dir/compiler.log" >&2
    return 1
  fi
  "$cc" "${flags[@]}" "$native/psg_main.c" "${sdl[@]}" -L"$dir" -lpsg -Wl,-rpath,'$ORIGIN' -o "$dir/$name"
}

run_app() {
  local name=$1
  shift
  (cd "$stage/cwd" && timeout 45 "$stage/$name/$name" "$@") >"$stage/result" 2>&1
}

check_output() {
  if ! grep -F "$1" "$stage/result"; then
    cat "$stage/result" >&2
    echo "Missing expected diagnostic $1" >&2
    exit 1
  fi
}

for app in NativeProbe PortableCallbacks; do
  build_app "$app"
  # Missing assets exercise cleanup while only some fields are initialized.
  status=0
  run_app "$app" -self-test || status=$?
  if [[ "$status" != 1 ]]; then
    cat "$stage/result" >&2
    echo "$app without a font returned $status. Expected a controlled failure." >&2
    exit 1
  fi
  if [[ "$app" == NativeProbe ]]; then
    check_output 'Native text initialization failed'
    check_output 'PASS: native text shutdown'
  else
    check_output 'PSG startup failed'
  fi
  cp -R "$sample/Portable.assets" "$stage/$app/"
  run_app "$app" -self-test || { cat "$stage/result" >&2; exit 1; }
  if [[ "$app" == NativeProbe ]]; then
    check_output 'PASS: Pascal received the event and presented SDL_ttf text'
    check_output 'PASS: native text shutdown'
  else
    check_output 'PASS: Field notes callbacks'
    run_app "$app" -verify-restart || { cat "$stage/result" >&2; exit 1; }
    check_output 'PASS: Field notes callbacks'
    echo 'PASS: saved notes and selection survive callback app restart'
  fi
done
