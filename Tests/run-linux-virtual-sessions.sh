#!/usr/bin/env bash
# Exercise real SDL backends with temporary displays. The native session
# runner is also usable directly from a user's X11 or Wayland desktop.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
run="$root/Tests/run-linux-session.sh"
stage="$(mktemp -d)"
compositor=
stop_weston() {
  if [[ -n "$compositor" ]]; then
    kill "$compositor" 2>/dev/null || true
    wait "$compositor" || true
    compositor=
  fi
}
cleanup() {
  stop_weston
  rm -rf -- "$stage"
}
trap cleanup EXIT
unset DISPLAY WAYLAND_DISPLAY
export XDG_RUNTIME_DIR="$stage" HOME="$stage/home"
mkdir "$HOME"
export LIBGL_ALWAYS_SOFTWARE=1 SDL_RENDER_DRIVER=opengl
timeout -k 5 120 xvfb-run -a -s '-screen 0 1680x1050x24 -nolisten tcp' bash "$run" x11 "$@"

for scale in 1 2; do
  export WAYLAND_DISPLAY="psg-$scale"
  log="$stage/$WAYLAND_DISPLAY.log"
  weston --no-config --backend=headless --socket="$WAYLAND_DISPLAY" --idle-time=0 \
    --renderer=pixman --width=1440 --height=940 --scale="$scale" >"$log" 2>&1 &
  compositor=$!
  for ((i=0; i<100; i++)); do
    if [[ -S "$stage/$WAYLAND_DISPLAY" ]] || ! kill -0 "$compositor" 2>/dev/null; then break; fi
    sleep 0.1
  done
  if [[ ! -S "$stage/$WAYLAND_DISPLAY" ]]; then
    cat "$log" >&2
    exit 1
  fi
  echo "Testing Weston at ${scale}x"
  if ! timeout -k 5 120 bash "$run" wayland "$@" | tee "$stage/session.log"; then
    tail -n 25 "$log" >&2
    exit 1
  fi
  grep -F "pixel density: $scale.00" "$stage/session.log"
  stop_weston
done
