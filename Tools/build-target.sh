# shellcheck shell=bash
# Shared by the WSL build helper and the test runners. Existing default targets
# retain their output paths. A different compiler or CPU gets its own directory.
# shellcheck disable=SC2034
psg_select_target() {
  local platform="${1,,}" compiler="${2:-}"
  case "$platform" in
    win32) PLATFORM=Win32 ;;
    win64) PLATFORM=Win64 ;;
    linux|linux64) PLATFORM=Linux64 ;;
    linuxarm64) PLATFORM=LinuxARM64 ;;
    *) echo "Unsupported platform '$1'. Use Win32, Win64, Linux64 or LinuxARM64." >&2; return 2 ;;
  esac
  if [[ -z "$compiler" ]]; then
    case "$PLATFORM" in Win*) compiler=delphi ;; Linux*) compiler=fpc ;; esac
  fi
  COMPILER="${compiler,,}"
  TARGET_DIR="$PLATFORM"
  case "$PLATFORM/$COMPILER" in
    Win32/delphi|Win64/delphi|Linux64/fpc|LinuxARM64/fpc) ;;
    Linux64/delphi) TARGET_DIR=Linux64-Delphi ;;
    *) echo "Unsupported compiler '$compiler' for $PLATFORM." >&2; return 2 ;;
  esac
}

# Optional, single executable wrapper for emulated Linux test programs.
psg_select_test_runner() {
  test_runner=()
  if [[ -n "${PSG_TEST_RUNNER:-}" ]]; then
    if [[ "$PLATFORM" != Linux* || "$PSG_TEST_RUNNER" != /* || ! -x "$PSG_TEST_RUNNER" ]]; then
      echo "PSG_TEST_RUNNER requires a Linux target and an absolute executable path." >&2
      exit 2
    fi
    echo "Using test runner $PSG_TEST_RUNNER"
    test_runner+=("$PSG_TEST_RUNNER")
  fi
}
