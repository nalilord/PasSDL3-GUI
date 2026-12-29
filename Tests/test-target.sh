# shellcheck shell=bash
# Resolve the target in one place for the suite and category-only runner.
: "${task_root:?Missing repository root}"
source "$task_root/Tools/build-target.sh"
if (( $# > 2 )); then
  echo 'Use [Linux64|LinuxARM64|Win64] [fpc|delphi]' >&2
  exit 2
fi
psg_select_target "${1:-Linux64}" "${2:-${PSG_COMPILER:-}}"
if [[ "$PLATFORM" == Win32 ]]; then
  echo "PSG has no Win32 test runtime. Use Win64." >&2
  exit 2
fi
test_output="${OUTPUT_ROOT:-$task_root/Bin/Tests}"
if [[ "$test_output" != /* ]]; then test_output="$task_root/$test_output"; fi
target_output="$test_output/$TARGET_DIR"
export OUTPUT_ROOT="$test_output"
export SDL_VIDEODRIVER=dummy
psg_select_test_runner
if [[ "$PLATFORM" == Win64 ]]; then
  export WSLENV="${WSLENV:+$WSLENV:}SDL_VIDEODRIVER"
elif [[ "$COMPILER" == delphi ]]; then
  export BDS_VERSION="${BDS_VERSION:-37.0}"
  # Share DCUs only among programs in this run. Keep independent builds available.
  export DCC_REUSE_UNITS="${DCC_REUSE_UNITS:-1}"
  if [[ "$DCC_REUSE_UNITS" == 1 ]]; then
    mkdir -p "$target_output"
    units="$(mktemp -d "$target_output/Units.XXXXXXXX")"
    trap 'rm -rf -- "$units"' EXIT
    export UNIT_SUBDIR="${units##*/}"
  fi
fi
printf 'Testing %s with %s in %s\n' "$PLATFORM" "$COMPILER" "$target_output"
