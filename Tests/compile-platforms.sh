#!/usr/bin/env bash
# Compile-only compatibility matrix. No SDL libraries, deployment or device needed.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
studio="${BDS_STUDIO_ROOT:-/mnt/c/Program Files (x86)/Embarcadero/Studio}/${BDS_VERSION:-37.0}"
output="${OUTPUT_ROOT:-$root/Bin/PlatformProbes}"
[[ "$output" == /* ]] || output="$root/$output"
sources="$(wslpath -w "$root/Source");$(wslpath -w "$root/Lib/SDL3/units")"
sources+=";$(wslpath -w "$root/Examples/06_portable")"
if (( $# == 0 )); then
  set -- linux64 osxarm64 osx64 android64 iosdevice64 iossimarm64
fi
cd "$root/Tests"
failures=0
for platform in "$@"; do
  target="${platform,,}"
  case "$target" in
    android64) compiler=dccaarm64 ;;
    iosdevice64) compiler=dcciosarm64 ;;
    linux64|osxarm64|osx64|iossimarm64) compiler="dcc$target" ;;
    *) echo "Unsupported probe target $platform" >&2; exit 2 ;;
  esac
  dcc="$studio/bin/$compiler.exe"
  rtl="$studio/lib/$target/release"
  if [[ ! -x "$dcc" || ! -d "$rtl" ]]; then
    echo "Missing Delphi compiler or release RTL for $target under $studio" >&2
    failures=1
    continue
  fi
  dir="$output/$target"
  mkdir -p "$dir"
  out="$(wslpath -w "$dir")"
  if "$dcc" --no-config -B -Q "-U$sources;$(wslpath -w "$rtl")" "-I$sources" \
      "-NSSystem;Xml;Data;Posix;Macapi;iOSapi;Androidapi" "-N0$out" "-NU$out" "-E$out" \
      DelphiHostProbe.pas </dev/null >"$dir/compiler.log" 2>&1; then
    echo "PASS: $target Delphi host, form and portable application imports"
  else
    echo "FAIL: $target (see $dir/compiler.log)" >&2
    grep -m 5 -Ei 'error:|fatal:' "$dir/compiler.log" >&2 || head -n 5 "$dir/compiler.log" >&2
    failures=1
  fi
done
exit "$failures"
