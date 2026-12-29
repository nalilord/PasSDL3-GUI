#!/usr/bin/env bash
# Build the versions used for the Linux reference run in a private prefix.
# The previous 3.4.4 build refused basic text input on compositors without
# zwp_text_input_v3. Verify both X11 and Wayland with the private runtime.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
prefix="${1:-$root/Bin/SDK/SDL}"
if [[ -e "$prefix" ]]; then
  echo "Output already exists. Choose an empty location for the SDL prefix." >&2
  exit 1
fi
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$prefix"
prefix="$(cd "$prefix" && pwd)"
cd "$stage"
build() {
  local repo=$1 version=$2 sha=$3 target="SDL3${1#SDL}-$2"
  shift 3
  curl --fail --location --retry 3 --silent --show-error \
    "https://github.com/libsdl-org/$repo/releases/download/release-$version/$target.tar.gz" -o "$target.tar.gz"
  echo "$sha  $target.tar.gz" | sha256sum --check
  tar xzf "$target.tar.gz"
  cmake -G Ninja -S "$target" -B "$target-build" -DCMAKE_BUILD_TYPE=Release \
    "-DCMAKE_INSTALL_PREFIX=$prefix" -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=ON "$@"
  cmake --build "$target-build" --parallel "${JOBS:-4}"
  cmake --install "$target-build"
}

build SDL 3.4.20 f3bb06f55bed9557227a700af2ea62e49497ebdf58037732a731a5fb3ef8581f \
  -DSDL_TESTS=OFF -DSDL_TEST_LIBRARY=OFF -DSDL_SHARED=ON -DSDL_STATIC=OFF
build SDL_ttf 3.2.2 63547d58d0185c833213885b635a2c0548201cc8f301e6587c0be1a67e1e045d \
  "-DSDL3_DIR=$prefix/lib/cmake/SDL3" -DSDLTTF_VENDORED=OFF -DSDLTTF_PLUTOSVG=OFF \
  -DSDLTTF_SAMPLES=OFF -DSDLTTF_STRICT=ON
echo "Prepared SDL 3.4.20 and SDL_ttf 3.2.2 in $prefix"
