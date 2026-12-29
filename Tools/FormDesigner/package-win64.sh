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

bash Tools/stage-win64-runtime.sh "$base"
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
