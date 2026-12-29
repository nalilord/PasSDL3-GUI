#!/usr/bin/env bash
# Launch one or more extracted Field notes builds in the same private profile.
# All keyboard, mouse and clipboard commands run inside an isolated X server.
set -euo pipefail

if (( $# == 0 )); then
  echo 'Supply one or more extracted FieldNotes executables.' >&2
  exit 2
fi
apps=()
for app in "$@"; do
  [[ -f "$app" && -x "$app" ]] || { echo "Missing executable $app" >&2; exit 1; }
  apps+=("$(realpath "$app")")
done

stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
unset DISPLAY WAYLAND_DISPLAY LD_LIBRARY_PATH PSG_PORTABLE_CAPTURE PSG_PORTABLE_ASSETS PSG_PORTABLE_DATA
export HOME="$stage" XDG_RUNTIME_DIR="$stage" XDG_DATA_HOME="$stage/Notes with spaces"
export SDL_VIDEODRIVER=x11 LIBGL_ALWAYS_SOFTWARE=1
cd "$stage"
timeout -k 3 90 xvfb-run -a -s '-screen 0 1680x1050x24 -nolisten tcp' \
  bash -eu -o pipefail -s -- "${apps[@]}" <<'X11'
openbox --sm-disable </dev/null >openbox.log 2>&1 &
wm=$!
trap 'kill "$wm" 2>/dev/null || true' EXIT
journal="$XDG_DATA_HOME/PasSDL3-GUI/FieldNotes/Lake.notes"

# X11 selection ownership can change between frames.
check_copy() {
  printf 'sentinel' | xclip -in -selection clipboard
  xdotool key --delay 35 ctrl+c
  for ((i=0; i<50; i++)); do
    if [[ "$(timeout 2 xclip -out -selection clipboard 2>/dev/null)" == "$text" ]]; then return 0; fi
    sleep 0.1
  done
  echo 'Clipboard contents do not match the saved text.' >&2
  return 1
}

text=
for app in "$@"; do
  echo "Testing input in $app"
  "$app" </dev/null &
  pid=$!
  win="$(timeout 20 xdotool search --sync --onlyvisible --pid "$pid" --limit 1)"
  xdotool windowactivate --sync "$win"
  xdotool getwindowgeometry "$win" | grep '1040x720'
  xdotool mousemove --window "$win" 115 255 click 1
  xdotool mousemove --window "$win" 553 456 click 1
  xdotool key --delay 35 ctrl+a
  if [[ -n "$text" ]]; then
    check_copy
    echo 'PASS: reopened text from the previous build'
  fi
  text="Lake Café · λ — 雪 $pid"
  printf '%s' "$text" | xclip -in -selection clipboard
  xdotool key --delay 35 ctrl+v ctrl+s
  for ((i=0; i<50; i++)); do
    if [[ -s "$journal" ]] && grep -aqF "$text" "$journal"; then break; fi
    sleep 0.1
  done
  grep -aqF "$text" "$journal"
  xdotool key --delay 35 ctrl+a
  check_copy
  xdotool windowsize --sync "$win" 380 620
  xdotool getwindowgeometry "$win" | grep '380x620'
  xdotool key alt+F4
  wait "$pid"
  echo 'PASS: external Unicode paste, save, copy and compact resize'
done
X11
