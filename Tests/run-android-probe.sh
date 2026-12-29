#!/usr/bin/env bash
# Check the installed probe on one explicitly named device. Never clear the
# device log, read the journal's data, change settings or reinstall a package.
set -euo pipefail

if [[ -z "${1:-}" || $# -gt 2 || ( $# -eq 2 && "$2" != --layout ) ]]; then
  echo 'Use bash Tests/run-android-probe.sh SERIAL [--layout] with NativeProbe.apk installed.' >&2
  exit 2
fi
serial="$1"
package=org.passdl3.nativeprobe
activity=org.passdl3.fieldnotes.FieldNotesActivity
device() {
  "${ADB:-adb}" -s "$serial" "$@" </dev/null | tr -d '\r'
}

[[ "$(device get-state)" == device ]] || { echo "Device $serial unavailable" >&2; exit 1; }
device shell "pm path $package" | grep '^package:' >/dev/null || { echo 'Install NativeProbe.apk first.' >&2; exit 1; }
echo "Android $(device shell getprop ro.build.version.release), API $(device shell getprop ro.build.version.sdk)"
echo "ABIs $(device shell getprop ro.product.cpu.abilist), page size $(device shell getconf PAGE_SIZE)"
device shell "dumpsys package $package" | grep 'primaryCpuAbi=arm64-v8a'
since="$(device shell date +%s.%3N)"
[[ "$since" =~ ^[0-9]+\.[0-9]{3}$ ]] || { echo 'Device clock unavailable' >&2; exit 1; }
device shell am start -W -n "$package/$activity" | grep '^Status: ok'
# SDLActivity can briefly finish its previous process during a relaunch.
for ((i=0; i<30; i++)); do
  pid="$(device shell pidof "$package" || true)"
  if [[ -n "$pid" ]]; then break; fi
  sleep 0.1
done
[[ "$pid" =~ ^[0-9]+$ ]] || { echo 'NativeProbe exited before its PID was recorded' >&2; exit 1; }

for ((i=0; i<30; i++)); do
  log="$(device logcat -d --pid="$pid" -v epoch -s SDL/APP:I AndroidRuntime:E libc:F |
    awk -v since="$since" '$1+0 >= since+0')"
  if [[ "$log" == *'native text shutdown'* || "$log" == *'Fatal signal'* ]]; then break; fi
  sleep 0.25
done
printf '%s\n' "$log"
for expected in 'Pascal native text initialized' 'Pascal received the event and presented SDL_ttf text' 'native text shutdown'; do
  [[ "$log" == *"PASS: $expected"* ]] || { echo "Missing $expected in PID $pid" >&2; exit 1; }
done
if [[ "${2:-}" == --layout ]]; then
  [[ "$log" == *'PASS: 514 Android ARM64 SDL layouts match'* ]] || { echo 'Missing layout check' >&2; exit 1; }
fi
if grep -Eq 'Fatal signal|FATAL EXCEPTION|FAIL:|cleanup failed|initialization failed' <<<"$log"; then exit 1; fi
echo 'PASS: installed Android ARM64 probe'
