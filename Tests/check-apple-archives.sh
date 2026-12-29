#!/usr/bin/env bash
# Inspect actual Mach-O archives, SDL imports and, with Darwin C headers,
# the callback launcher. Temporary images leave Apple system symbols unbound.
# Never execute or distribute them. Xcode performs the final link.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ $# != 3 ]]; then
  echo 'Use check-apple-archives.sh Bin/Apple SDL3.xcframework SDL3_ttf.xcframework' >&2
  exit 2
fi
temp="$(mktemp -d)"
trap 'rm -rf -- "$temp"' EXIT
for target in iosdevice64 iossimarm64 osxarm64 osx64; do
  arch=arm64
  min=15.0
  os=iOS
  case "$target" in
    iosdevice64) sdk=iphoneos; platform=ios; triple=arm64-apple-ios15.0 ;;
    iossimarm64) sdk=iphonesimulator; platform=ios-simulator; triple=arm64-apple-ios15.0-simulator ;;
    osx*) os=Darwin; sdk=macosx; platform=macos; min=11.0
          if [[ "$target" == osx64 ]]; then arch=x86_64; fi
          triple="$arch-apple-macos$min" ;;
  esac
  case "$target" in
    iosdevice64) slice=ios-arm64 ;;
    iossimarm64) slice=ios-arm64_x86_64-simulator ;;
    osx*) slice=macos-arm64_x86_64 ;;
  esac
  cc=()
  if [[ -n "${PSG_DARWIN_INCLUDE:-}" ]]; then
    cc=(clang -isystem "$PSG_DARWIN_INCLUDE")
  elif [[ "$(uname -s)" == Darwin ]]; then
    cc=(xcrun --sdk "$sdk" clang -isysroot "$(xcrun --sdk "$sdk" --show-sdk-path)")
  fi
  layout="$1/$target/NativeProbeLayout.c"
  if (( ${#cc[@]} )); then
    cc+=(-std=c11 -target "$triple" "-F$2/$slice")
    "${cc[@]}" -c "$root/Source/Native/psg_main.c" -o "$temp/$target.o"
    if [[ -s "$layout" ]]; then
      "${cc[@]}" -fsyntax-only "$layout"
      echo "PASS: $target 514 Delphi SDL sizes and offsets against framework headers"
    else
      echo "SKIP: $target layout source absent. Build the probe with PSG_APPLE_LAYOUT_SRC."
    fi
  elif [[ -s "$layout" ]]; then
    echo "Use Xcode or set PSG_DARWIN_INCLUDE to compile $layout" >&2
    exit 1
  else
    echo "SKIP: $target launcher and layout checks require Darwin C headers"
  fi
  link=(ld64.lld -S -no_fixup_chains -arch "$arch" -platform_version "$platform" "$min" 18.0
    "-F$2/$slice" "-F$3/$slice" -framework SDL3 -framework SDL3_ttf -dead_strip -undefined dynamic_lookup)
  for name in NativeProbe PortableCallbacks; do
    cmake "-DCMAKE_SYSTEM_NAME=$os" "-DCMAKE_OSX_ARCHITECTURES=$arch" "-DCMAKE_OSX_SYSROOT=$sdk" \
      "-DPSG_ARCHIVES=$1" "-DSDL3_XCFRAMEWORK=$2" "-DSDL3_TTF_XCFRAMEWORK=$3" "-DPSG_APP=$name" \
      -P "$root/Examples/06_portable/apple/Slices.cmake" >"$temp/selection"
    grep -Fq "Using $target $name with $slice" "$temp/selection"
    lib="$1/$target/lib$name.a"
    llvm-nm --defined-only --extern-only "$lib" >"$temp/defined"
    symbols=()
    for entry in PSG_Init PSG_Event PSG_Frame PSG_Quit; do
      [[ "$(grep -c " _$entry$" "$temp/defined")" == 1 ]] || { echo "Missing or duplicate $entry in $lib" >&2; exit 1; }
      symbols+=(-u "_$entry")
    done
    "${link[@]}" -dylib "${symbols[@]}" "$lib" -o "$temp/link-check"
    llvm-nm -um "$temp/link-check" >"$temp/imports"
    if grep -E ' (_+SDL_|_+TTF_|_+PSG_|__Z[N0-9]).*dynamically looked up' "$temp/imports"; then
      echo "Unresolved Pascal or SDL symbols for $target" >&2
      exit 1
    fi
    grep -q ' _SDL_Init (from SDL3)' "$temp/imports"
    grep -q ' _TTF_Init (from SDL3_ttf)' "$temp/imports"
    echo "PASS: $target $name, four callbacks and $(grep -c 'from SDL' "$temp/imports") SDL/TTF imports"
    if [[ -f "$temp/$target.o" ]]; then
      # Use the actual entry point without forcing the Pascal symbols into
      # the image. Verify that dead stripping keeps the RTL startup hooks.
      "${link[@]}" -e _main "$temp/$target.o" "$lib" -o "$temp/launcher"
      llvm-nm --defined-only "$temp/launcher" >"$temp/defined"
      for entry in main SDL_main PSG_Init PSG_Event PSG_Frame PSG_Quit; do
        [[ "$(grep -c " _$entry$" "$temp/defined")" == 1 ]] || { echo "Missing or duplicate $entry in launcher" >&2; exit 1; }
      done
      llvm-otool -l "$temp/launcher" >"$temp/load"
      grep -q 'sectname __mod_init_func' "$temp/load"
      grep -q 'sectname __mod_term_func' "$temp/load"
      llvm-nm -um "$temp/launcher" >"$temp/imports"
      grep -q ' _SDL_RunApp (from SDL3)' "$temp/imports"
      if grep -E ' (_+SDL_|_+TTF_|_+PSG_|__Z[N0-9]).*dynamically looked up' "$temp/imports"; then exit 1; fi
      echo "PASS: $target $name C entry point, Pascal callbacks and RTL startup sections"
    fi
  done
done
