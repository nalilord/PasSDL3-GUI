#!/usr/bin/env bash
# Drive a GTK sender and one or more PlatformProbe builds inside a private
# X server. The Wayland clients run on a nested Weston compositor.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if (( $# == 0 )); then
  echo 'Supply one or more Linux PlatformProbe executables.' >&2
  exit 2
fi
apps=()
for app in "$@"; do
  [[ -f "$app" && -x "$app" ]] || { echo "Missing executable $app" >&2; exit 1; }
  apps+=("$(realpath "$app")")
done
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
unset DISPLAY WAYLAND_DISPLAY WAYLAND_SOCKET DBUS_SESSION_BUS_ADDRESS
export HOME="$stage" XDG_RUNTIME_DIR="$stage" LIBGL_ALWAYS_SOFTWARE=1
export GTK_THEME=Adwaita GSETTINGS_BACKEND=memory NO_AT_BRIDGE=1
export PASSDL3_GUI_FONT="$root/Examples/06_portable/Portable.assets/LiberationSans-Regular.ttf"
export PSG_PROBE_FILE="$stage/Drop a file Δ.txt" PSG_PROBE_TEXT="Outside text Café λ 雪 $RANDOM"
touch "$PSG_PROBE_FILE"
cd "$stage"
timeout -k 3 120 xvfb-run -a -s '-screen 0 1680x1050x24 -nolisten tcp' \
  bash -eu -o pipefail -s -- "$root/Tests/transfer-source.py" "${apps[@]}" <<'DISPLAY_TEST'
sender="$1"
shift
wm='' compositor='' source_pid='' probe=''
cleanup() {
  local pid
  for pid in "$source_pid" "$probe" "$compositor" "$wm"; do
    if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
  done
  if [[ "$1" != 0 ]]; then tail -n 16 ./*.log >&2; fi
}
trap 'cleanup "$?"' EXIT
openbox --sm-disable </dev/null >openbox.log 2>&1 &
wm=$!

wait_for() {
  local i
  for ((i=0; i<100; i++)); do
    if grep -Fq "$1" probe.log; then return; fi
    if ! kill -0 "$probe" 2>/dev/null; then break; fi
    sleep .1
  done
  echo "Timed out waiting for $1" >&2
  exit 1
}

# Query the private compositor for the two surfaces. A Wayland client
# cannot choose its absolute position, and either window may cover the other.
bounds() {
  awk -v pid="$1" '
    /role xdg_toplevel/ { found = index($0, "PID " pid ",") }
    found && /position:/ { gsub(/[(),]/,""); print $2, $3, $5, $6; exit }
  ' scene
}
place_clients() {
  if [[ "$driver" == x11 ]]; then
    local from to
    from="$(timeout 10 xdotool search --sync --onlyvisible --limit 1 --name 'PSG transfer source')"
    to="$(timeout 10 xdotool search --sync --onlyvisible --limit 1 --pid "$probe")"
    xdotool windowmove "$from" 96 290 windowmove "$to" 540 190
    sx=175 sy=360 tx=810 ty=375
  else
    local ax ay bx by cx cy dx dy i
    for ((i=0; i<100; i++)); do
      weston-debug scene-graph >scene
      if read -r ax ay bx by < <(bounds "$source_pid") && read -r cx cy dx dy < <(bounds "$probe"); then
        sx=$(((ax + bx) / 2))
        sy=$(((ay + by) / 2))
        tx=$((sx < (cx + dx) / 2 ? dx - 70 : cx + 70))
        ty=$((sy < (cy + dy) / 2 ? dy - 70 : cy + 70))
        return
      fi
      sleep .1
    done
    echo 'Could not locate both Wayland surfaces.' >&2
    exit 1
  fi
}

for driver in x11 wayland; do
  export XDG_SESSION_TYPE="$driver" SDL_VIDEODRIVER="$driver" GDK_BACKEND="$driver"
  space=()
  if [[ "$driver" == wayland ]]; then
    # The scene graph is only exposed on the disposable private socket.
    export WAYLAND_DISPLAY=psg-transfer
    weston --debug --no-config --backend=x11 --socket="$WAYLAND_DISPLAY" --idle-time=0 \
      --width=1560 --height=940 --renderer=pixman </dev/null >weston.log 2>&1 &
    compositor=$!
    win="$(timeout 10 xdotool search --sync --onlyvisible --limit 1 --class 'Weston Compositor')"
    for ((i=0; i<100; i++)); do
      if [[ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]]; then break; fi
      sleep .1
    done
    [[ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]] || { echo 'Weston failed to start.' >&2; exit 1; }
    space=(--window "$win")
  fi
  for app in "$@"; do
    echo "Testing $app on $driver"
    "$app" -transfer-test </dev/null >probe.log 2>&1 &
    probe=$!
    wait_for 'Paste text with'
    grep -F "Video driver: $driver" probe.log
    # Present the sender again after pasting, even if the probe covered it.
    for phase in paste drag; do
      python3 "$sender" </dev/null >sender.log 2>&1 &
      source_pid=$!
      place_clients
      sleep .4
      xdotool mousemove "${space[@]}" "$sx" "$sy"
      if [[ "$phase" == paste ]]; then
        # The click that activates a Wayland surface can be consumed by the compositor.
        xdotool click 1 sleep .25 mousemove "${space[@]}" "$tx" "$ty" click 1 sleep .25
        xdotool click 1 sleep .25 key --delay 35 ctrl+v
        wait_for 'PASS: external clipboard'
      else
        xdotool mousedown 1
        for ((i=1; i<=32; i++)); do
          xdotool mousemove "${space[@]}" "$((sx + (tx - sx) * i / 32))" "$((sy + (ty - sy) * i / 32))"
          sleep .05
        done
        xdotool mouseup 1
        wait_for 'PASS: external file'
        grep -F 'GTK supplied file URI' sender.log
      fi
      kill "$source_pid"
      wait "$source_pid" || true
      source_pid=
    done
    wait "$probe"
    probe=
    grep -F 'PASS: external' probe.log
  done
done
DISPLAY_TEST
