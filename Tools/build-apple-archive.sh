#!/usr/bin/env bash
# Produce a single architecture Pascal archive for the C entry point in
# Source/Native. No Xcode SDK is needed until the final link on the Mac.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
studio="${BDS_STUDIO_ROOT:-/mnt/c/Program Files (x86)/Embarcadero/Studio}/${BDS_VERSION:-37.0}"
target="${1:-}"
case "$target" in
  iosdevice64) compiler=dcciosarm64 ;;
  iossimarm64|osxarm64|osx64) compiler="dcc$target" ;;
  *) echo 'Use iosdevice64, iossimarm64, osxarm64 or osx64 and optionally probe or journal.' >&2; exit 2 ;;
esac
case "${2:-probe}" in
  probe) name=NativeProbe ;;
  journal) name=PortableCallbacks ;;
  *) echo 'Use probe or journal.' >&2; exit 2 ;;
esac
: "${PSG_APPLE_AR:?Set PSG_APPLE_AR to the Windows llvm-ar.exe path in WSL}"
nm="${PSG_APPLE_NM:-$(dirname "$PSG_APPLE_AR")/llvm-nm.exe}"
export PSG_APPLE_AR PSG_APPLE_RTL="$studio/lib/$target/release"
export WSLENV="${WSLENV:+$WSLENV:}PSG_APPLE_AR/p:PSG_APPLE_RTL/p"
output="${OUTPUT_ROOT:-$root/Bin}/Apple/$target"
[[ "$output" == /* ]] || output="$PWD/$output"
if [[ "$name" == NativeProbe && -n "${PSG_APPLE_LAYOUT_SRC:-}" ]]; then
  PSG_APPLE_LAYOUT_SRC="$(realpath "$PSG_APPLE_LAYOUT_SRC")"
fi
mkdir -p "$output"
stage="$(mktemp -d "$output/$name.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT
cd "$stage"
mkdir units
win() { wslpath -w "$1"; }
units="$(win "$stage/units")"
"$studio/bin/dcc64.exe" --no-config -Q -B "-U$(win "$studio/lib/win64/release")" \
  "-E$(win "$stage")" "-NU$units" "$(win "$root/Tools/Apple/AppleArchive.dpr")" </dev/null

sample="$root/Examples/06_portable"
sources="$(win "$root/Lib/SDL3/units");$(win "$root/Source");$(win "$sample");$(win "$PSG_APPLE_RTL")"
compile=("$studio/bin/$compiler.exe" --no-config -B -Q "-U$sources" "-I$sources"
  "-NSSystem;Xml;Data;Posix;Macapi;iOSapi" "-N0$units" "-NU$units" "-E$(win "$stage")")
if [[ "$name" == NativeProbe && -n "${PSG_APPLE_LAYOUT_SRC:-}" ]]; then
  generate=(python3 "$root/Tests/generate-apple-layout.py" "$PSG_APPLE_LAYOUT_SRC")
  "${generate[@]}" >AppleLayouts.pas
  "${compile[@]}" AppleLayouts.pas </dev/null
  "${generate[@]}" units/AppleLayouts.o >NativeProbeLayout.c
fi
log="$output/$name.log"
if ! "${compile[@]}" -TX.a \
    "--linker:$(win "$stage/AppleArchive.exe")" "$(win "$sample/callbacks/$name.dpr")" \
    </dev/null >"$log" 2>&1; then
  tail -n 12 "$log" >&2
  exit 1
fi

lib="lib$name.a"
"$nm" --defined-only --extern-only "$lib" </dev/null | tr -d '\r' >symbols
for entry in PSG_Init PSG_Event PSG_Frame PSG_Quit; do
  if [[ "$(grep -c " _$entry$" symbols)" != 1 ]]; then
    echo "Missing or duplicate callback $entry in $lib" >&2
    exit 1
  fi
done
if [[ "$name" == NativeProbe ]]; then
  if [[ -s NativeProbeLayout.c ]]; then
    mv NativeProbeLayout.c "$output/"
  else
    rm -f -- "$output/NativeProbeLayout.c"
  fi
fi
mv "$lib" "$output/"
echo "Built $output/$lib with all four callbacks. Platform linking runs on the Mac."
