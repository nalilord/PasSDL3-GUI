#!/usr/bin/env bash
# Stage *link inputs* from an x86-64 glibc target. The runtime still uses the
# system's versioned libraries. No glibc or SDK files go beside the executable.
set -euo pipefail
export LC_ALL=C

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:-$root/Bin/SDK/Linux64}"
cc="${CC:-gcc}"
if (( $# > 1 )) || [[ "$dest" == -* ]]; then
  echo "Usage: bash Tools/prepare-delphi-linux-sdk.sh [new-directory]" >&2
  exit 2
fi
if [[ -e "$dest" || -L "$dest" ]]; then
  echo "SDK destination already exists. Choose a new directory: $dest" >&2
  exit 1
fi
mkdir -p "$(dirname "$dest")"
stage="$(mktemp -d "$dest.tmp.XXXXXXXX")"
trap 'rm -rf -- "$stage"' EXIT

if [[ -n "${PSG_SDL_PREFIX:-}" ]]; then
  if [[ ! -d "$PSG_SDL_PREFIX/lib" ]]; then
    echo "Expected a private SDL prefix with a lib directory: $PSG_SDL_PREFIX" >&2
    exit 1
  fi
  sdl_lib="$(cd "$PSG_SDL_PREFIX/lib" && pwd)"
fi

# Unversioned libc.so, libm.so and libgcc_s.so may be GNU linker scripts
# with absolute paths that the Windows-hosted LLVM linker cannot resolve.
for soname in libc.so.6 libm.so.6 libdl.so.2 libpthread.so.0 libgcc_s.so.1 libSDL3.so.0 libSDL3_ttf.so.0; do
  if [[ "$soname" == libSDL* && -n "${PSG_SDL_PREFIX:-}" ]]; then
    file="$sdl_lib/$soname"
    [[ -s "$file" ]] || { echo "Missing private SDL library: $file" >&2; exit 1; }
  else
    file="$("$cc" -print-file-name="$soname")"
  fi
  if [[ "$file" != /* || ! -f "$file" ]]; then
    echo "$cc could not locate $soname. Install the matching x86-64 target libraries." >&2
    exit 1
  fi
  header="$(readelf -h "$file")"
  if [[ "$header" != *ELF64* || "$header" != *X86-64* || "$header" != *DYN* ]]; then
    echo "Expected an x86-64 ELF shared object: $file" >&2
    exit 1
  fi
  lib="${soname%.*}"
  cp -L "$file" "$stage/$lib"
  printf '%s <- %s\n' "$lib" "$file"
done
mv -T "$stage" "$dest"
echo "Prepared Linux64 link inputs in $dest"
