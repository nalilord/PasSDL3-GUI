#!/usr/bin/env bash
# Build from WSL with the Delphi Win64 compiler and the checked-in icon/version resource.
set -euo pipefail
cd "$(dirname "$0")/../.."
version=0.1.0
name="PasSDL3-FormDesigner-$version-Win64"
out="$PWD/Bin/Releases"
mkdir -p "$out"
work=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
base="$work/$name"
mkdir -p "$base"/{Samples,Licenses}

fetch() {
  local url="$1" path="$2" digest="$3"
  curl --fail --silent --show-error --location --retry 3 "$url" -o "$path"
  printf '%s  %s\n' "$digest" "$path" | sha256sum --check
}

runtime() {
  local repo="$1" lib="$2" release="$3" digest="$4"
  local archive="$lib-$release-win32-x64.zip"
  fetch "https://github.com/libsdl-org/$repo/releases/download/release-$release/$archive" "$work/$archive" "$digest"
  unzip -p "$work/$archive" "$lib.dll" > "$base/$lib.dll"
  unzip -p "$work/$archive" LICENSE.txt > "$base/Licenses/$lib.txt"
}

runtime SDL SDL3 3.4.4 501753053faa70fd4183e5322bbaee460984ead4fd056e334a3088847dad8886
runtime SDL_ttf SDL3_ttf 3.2.2 13455007029cf487c5aacaa6ff84406be78ffdbed08f933aba3668680ff245f8

# Match SDL_ttf's external submodule revisions at release-3.2.2.
notice() {
  fetch "https://raw.githubusercontent.com/libsdl-org/$1/$2/$3" "$base/Licenses/$1.txt" "$4"
}
notice freetype 9973564cfa63763a3e4ac67c09147899539b1e07 docs/FTL.TXT 08c135755dd589039470f1fdbb400daaabaaa50d0b366d19cebff4d22986baa1
notice harfbuzz 564bf9818a18709776856533829c0c04950773d6 COPYING ba8f810f2455c2f08e2d56bb49b72f37fcf68f1f4fade38977cfd7372050ad64
notice plutosvg 2983eb6919feea272d793bc386384e3f5b97b03c LICENSE e008ab9f8b36ec517cc47be20e776e68d69f5ba75f8f774d506ae4696d0e50c4
notice plutovg 3e6f922f453da1c9e7d1d7f66cac1d9724a18b47 LICENSE 308647f12c8111159e299a0aa50161c8b4309c59e58accd52a5f3a0c53702c05
cp LICENSE "$base/Licenses/"
sed 's|(Tests/Unicode/LICENSE.txt)|(Unicode.txt)|' THIRD_PARTY_NOTICES.md > "$base/Licenses/THIRD_PARTY_NOTICES.md"
cp Lib/SDL3/LICENSE.md "$base/Licenses/SDL3-for-Pascal.md"
cp Tests/Unicode/LICENSE.txt "$base/Licenses/Unicode.txt"
cp Tools/FormDesigner/{Settings.xml,Studio.xml,logo.png} "$base/Samples/"
cp Tools/FormDesigner/QuickStart.txt "$base/"
OUTPUT_ROOT="$work" bash build-wsl-generic.sh Tools/FormDesigner/FormDesigner.dpr Win64
cp "$work/Win64/FormDesigner.exe" "$base/"
(
  cd "$work"
  zip -q -r "$name.zip" "$name"
  sha256sum "$name.zip" > "$name.zip.sha256"
)
# Test the extracted artifact outside the checkout with no inherited test output path.
temp=$(wslpath -u "$(/mnt/c/Windows/System32/cmd.exe /d /c 'echo %TEMP%' | tr -d '\r')")
smoke=$(mktemp -d "$temp/PSG Designer.XXXXXX")
trap 'rm -rf -- "$work" "$smoke"' EXIT
unzip -q "$work/$name.zip" -d "$smoke"
(
  cd "$smoke"
  unset PSG_DESIGNER_TEST_OUTPUT
  export SDL_VIDEODRIVER=dummy WSLENV="${WSLENV:+$WSLENV:}SDL_VIDEODRIVER"
  "./$name/FormDesigner.exe" -self-test > "$work/self-test.log" || { tail -12 "$work/self-test.log"; exit 1; }
  grep -c '^PASS:' "$work/self-test.log"
  grep 'All designer checks passed' "$work/self-test.log"
  diff -qr "$base" "$name"
)
mv "$work/$name.zip" "$work/$name.zip.sha256" "$out/"
(cd "$out" && sha256sum -c "$name.zip.sha256")
