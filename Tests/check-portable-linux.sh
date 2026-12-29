#!/usr/bin/env bash
# Run a locally built Portable binary with only its runtime objects, no source
# tree, search paths, compiler, host home or system fonts. Requires bubblewrap.
set -euo pipefail
export LC_ALL=C

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/Tools/build-target.sh"
psg_select_target "${1:-Linux64}" "${2:-${PSG_COMPILER:-}}"
[[ "$PLATFORM" == Linux* ]] || { echo "Use a native Linux target" >&2; exit 2; }
out="${OUTPUT_ROOT:-$root/Bin}"
[[ "$out" == /* ]] || out="$root/$out"
src="$out/$TARGET_DIR"
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
mkdir "$temp/app" "$temp/data"
cp "$src/Portable" "$temp/app/"
cp -R "$src/Portable.assets" "$temp/app/"

bin="$temp/app/Portable"
arch="$(readelf -h "$bin" | awk '/Machine:/ { print $NF }')"
if [[ "$PLATFORM/$arch" != Linux64/X86-64 && "$PLATFORM/$arch" != LinuxARM64/AArch64 ]]; then
  echo "Wrong ELF architecture for $PLATFORM: $arch" >&2
  exit 1
fi
readelf -d "$bin" | grep -E 'NEEDED|RUNPATH|RPATH'
ldd "$bin" >"$temp/objects"
if [[ "$COMPILER" == delphi ]]; then
  # The Delphi Linux RTL loads ICU dynamically, outside DT_NEEDED.
  icu="${ICU_I18N_PATH:-$(ldconfig -p | awk '$1 ~ /^libicui18n\.so\.[0-9]+$/ && /x86-64/ && !path {path=$NF} END {print path}')}"
  [[ -f "$icu" ]] || { echo 'Missing x86-64 libicui18n runtime. Install ICU or set ICU_I18N_PATH.' >&2; exit 1; }
  echo "ICU: $icu"
  echo "$icu" >>"$temp/objects"
  ldd "$icu" >>"$temp/objects"
fi
if grep 'not found' "$temp/objects"; then exit 1; fi

run=(bwrap --unshare-all --die-with-parent --clearenv --setenv SDL_VIDEODRIVER dummy
  --setenv HOME /scratch --setenv LANG C.UTF-8 --setenv PSG_PORTABLE_TEST_DIR /scratch/notes
  --ro-bind "$temp/app" /app --bind "$temp/data" /scratch --chdir /scratch
  --proc /proc --dev /dev --tmpfs /tmp)
if [[ -f /etc/ld.so.cache ]]; then run+=(--ro-bind /etc/ld.so.cache /etc/ld.so.cache); fi
while read -r lib; do
  run+=(--ro-bind "$lib" "$lib")
done < <(awk '/=> \// {print $3} $1 ~ /^\// {print $1}' "$temp/objects" | sort -u)
"${run[@]}" /app/Portable -self-test
"${run[@]}" /app/Portable -verify-restart
echo "Isolated $PLATFORM $COMPILER launch and restart passed."
