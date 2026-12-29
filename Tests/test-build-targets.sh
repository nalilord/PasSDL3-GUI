#!/usr/bin/env bash
# Verify dispatch before using an installed compiler. This also runs on the source-only CI job.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/Tools/build-target.sh"
for spec in 'Win32 auto delphi Win32' 'win64 auto delphi Win64' 'Linux64 auto fpc Linux64' \
            'Linux FPC fpc Linux64' 'linux64 Delphi delphi Linux64-Delphi' 'LinuxARM64 auto fpc LinuxARM64'; do
  read -r os compiler expected directory <<< "$spec"
  psg_select_target "$os" "${compiler/auto/}"
  [[ "$COMPILER" == "$expected" && "$TARGET_DIR" == "$directory" ]] || {
    echo "Wrong compiler or output directory for $spec" >&2
    exit 1
  }
done

tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
export OUTPUT_ROOT="$tmp/out"
export DELPHI_LINUX_SDK="$tmp/missing"
export FPC="$tmp/fpc"
cat > "$FPC" <<'FPC'
#!/usr/bin/env bash
case "$1" in
  -iTP) echo aarch64 ;;
  -iTO) echo linux ;;
  *) exit 1 ;;
esac
FPC
chmod +x "$FPC"
unset FPC_EXTRA_ARGS PREBUILD_HOOK POSTBUILD_HOOK PROJECT_ROOT PSG_COMPILER PSG_TEST_RUNNER

expect_error() {
  local error="$1"
  shift
  if bash "$@" >"$tmp/result" 2>&1 || ! grep -Fq "$error" "$tmp/result"; then
    echo "Expected '$error' from $*" >&2
    cat "$tmp/result" >&2
    exit 1
  fi
}

cd "$root"
expect_error 'Unsupported platform' Tests/run-tests.sh invalid
expect_error 'Unsupported compiler' Tests/run-category-import-tests.sh Win64 fpc
PSG_TEST_RUNNER=missing expect_error 'absolute executable path' Tests/run-tests.sh LinuxARM64
expect_error 'Unsupported compiler' build-wsl-generic.sh Tests/SDLTests.dpr LinuxARM64 delphi
expect_error 'got linux/aarch64' build-wsl-generic.sh Tests/SDLTests.dpr Linux64 fpc
expect_error 'prepare-delphi-linux-sdk.sh' build-wsl-generic.sh Tests/SDLTests.dpr Linux64 delphi
expect_error 'already exists' Tools/prepare-delphi-linux-sdk.sh "$tmp"
PSG_SDL_PREFIX="$tmp/missing" expect_error 'private SDL prefix' Tools/prepare-delphi-linux-sdk.sh "$tmp/sdk"
[[ ! -e "$tmp/sdk" ]]
echo 'Build target and compiler dispatch checks passed.'
