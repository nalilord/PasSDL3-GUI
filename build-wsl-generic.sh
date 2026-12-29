#!/usr/bin/env bash
set -euo pipefail

# WSL build helper for Delphi (Windows and Linux) and native Linux FPC.
#
# Typical usage:
#   ./build-wsl-generic.sh Demo/TestApp.dpr Win64
#   ./build-wsl-generic.sh Demo/TestApp.lpr Linux64
#   ./build-wsl-generic.sh Demo/TestApp.dpr Linux64 delphi
#
# Useful environment variables:
#   PROJECT_ROOT=/path/to/root             Override repository/project root
#   DELPHI_PLATFORM=Win64                  Default platform when arg 2 is omitted
#   PSG_COMPILER=delphi                    Compiler override when arg 3 is omitted
#   DELPHI_DEFINES="DEBUG;TRACE"           Extra defines, accepts ; , or spaces
#   BDS_STUDIO_ROOT=/mnt/c/.../Studio      Parent of Delphi version folders
#   BDS_VERSION=23.0                       Studio version (Linux64 defaults to 37.0)
#   DCC32=/mnt/c/.../dcc32.exe             Override Win32 compiler
#   DCC64=/mnt/c/.../dcc64.exe             Override Win64 compiler
#   DCCLINUX64=/mnt/c/.../dcclinux64.exe   Override Delphi Linux compiler
#   DELPHI_LINUX_SDK=Bin/SDK/Linux64       Target ELF linker directory
#   DELPHI_LIB_LINUX64="c:\..."            Override Delphi Linux release RTL
#   FPC=fpc                                Override FPC compiler
#   SOURCE_PATHS="Source;Lib;Shared"       Extra unit/source search paths, repo-relative or absolute
#   DELPHI_LIB_WIN32="c:\\..."             Override Delphi Win32 RTL/VCL library path
#   DELPHI_LIB_WIN64="c:\\..."             Override Delphi Win64 RTL/VCL library path
#   DELPHI_NAMESPACES="Winapi;System;..."  Override namespace set
#   OUTPUT_ROOT=Bin                        Output root, repo-relative or absolute
#   UNIT_SUBDIR=Units                      Unit output subdirectory under platform output
#   RUNTIME_FILES="Runtime/Win64/a.dll"    Files to copy to output after successful build
#   A sibling <project-name>.assets directory is copied beside the executable.
#   PREBUILD_HOOK=./scripts/prebuild.sh    Optional hook called before compile
#   POSTBUILD_HOOK=./scripts/postbuild.sh  Optional hook called after compile
#   FPC_EXTRA_ARGS="-gl -gh"               Additional FPC args
#   DCC_EXTRA_ARGS="-Q"                    Additional DCC args

usage() {
  cat >&2 <<'USAGE'
Usage:
  build-wsl-generic.sh <project-file> [Win32|Win64|Linux64|LinuxARM64] [delphi|fpc]

Examples:
  build-wsl-generic.sh Demo/TestApp.dpr Win64
  build-wsl-generic.sh apps/server.lpr Linux64
  build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64 delphi
  SOURCE_PATHS="Source;ThirdParty/PasUnits" DELPHI_DEFINES="DEBUG;USE_SSL" build-wsl-generic.sh MyApp.dpr Win64

Project file may be .dpr, .dpk, .lpr, or .pas. For Windows targets this script expects Delphi's dcc32/dcc64.exe to be reachable from WSL.
Linux defaults to native FPC. For Linux64 with Delphi, run Tools/prepare-delphi-linux-sdk.sh
or set DELPHI_LINUX_SDK to an x86-64 SDK library directory accessible from Windows.
USAGE
}

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

is_abs_linux_path() {
  [[ "$1" == /* ]]
}

resolve_path() {
  local path="$1"
  if is_abs_linux_path "$path"; then
    printf '%s\n' "$path"
  else
    printf '%s/%s\n' "$ROOT" "$path"
  fi
}

normalize_list() {
  local value="${1:-}"
  value="${value//,/;}"
  value="${value// /;}"
  printf '%s\n' "$value"
}

append_unique() {
  local item="$1"
  local existing
  for existing in "${SEARCH_PATHS_LINUX[@]}"; do
    [[ "$existing" == "$item" ]] && return
  done
  SEARCH_PATHS_LINUX+=("$item")
}

join_by_semicolon() {
  local IFS=';'
  printf '%s' "$*"
}

linux_paths_to_windows_search_path() {
  local path
  local -a win_paths=()
  for path in "$@"; do
    [[ -d "$path" || -f "$path" ]] || continue
    win_paths+=("$(wslpath -w "$path")")
  done
  join_by_semicolon "${win_paths[@]}"
}

append_defines_to_fpc_args() {
  local normalized define
  normalized="$(normalize_list "$CUSTOM_DEFINES")"
  IFS=';' read -r -a DEFINE_LIST <<< "$normalized"
  for define in "${DEFINE_LIST[@]}"; do
    [[ -n "$define" ]] && FPC_ARGS+=("-d$define")
  done
}

make_delphi_define_set() {
  local normalized define result="PLATFORM_${PLATFORM}"
  normalized="$(normalize_list "$CUSTOM_DEFINES")"
  IFS=';' read -r -a DEFINE_LIST <<< "$normalized"
  for define in "${DEFINE_LIST[@]}"; do
    [[ -n "$define" ]] && result="${result};${define}"
  done
  printf '%s\n' "$result"
}

copy_runtime_files() {
  local normalized runtime_file source target
  source="$PROJECT_DIR/$PROJECT_NAME.assets"
  if [[ -d "$source" && ! "$source" -ef "$BUILD_DIR/$PROJECT_NAME.assets" ]]; then
    cp -R "$source" "$BUILD_DIR/"
  fi
  normalized="${RUNTIME_FILES:-}"
  [[ -z "$normalized" ]] && return
  normalized="${normalized//,/;}"

  IFS=';' read -r -a RUNTIME_LIST <<< "$normalized"
  for runtime_file in "${RUNTIME_LIST[@]}"; do
    [[ -z "$runtime_file" ]] && continue
    source="$(resolve_path "$runtime_file")"
    [[ -f "$source" ]] || fail "Runtime file not found: $runtime_file"
    target="$BUILD_DIR/$(basename "$source")"
    cp -f "$source" "$target"
  done
}

run_hook() {
  local hook="${1:-}"
  [[ -z "$hook" ]] && return
  local hook_path
  hook_path="$(resolve_path "$hook")"
  [[ -x "$hook_path" ]] || fail "Hook is not executable: $hook"
  "$hook_path" "$PROJECT_PATH" "$PLATFORM" "$BUILD_DIR"
}

[[ "${1:-}" == "-h" || "${1:-}" == "--help" ]] && { usage; exit 0; }

SCRIPT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_ROOT/Tools/build-target.sh"
ROOT="${PROJECT_ROOT:-$SCRIPT_ROOT}"
PROJECT_REL="${1:-}"
[[ -n "$PROJECT_REL" ]] || { usage; exit 1; }
PROJECT_REL="${PROJECT_REL#./}"
PROJECT_PATH="$(resolve_path "$PROJECT_REL")"
PROJECT_DIR="$(dirname "$PROJECT_PATH")"
PROJECT_FILE="$(basename "$PROJECT_PATH")"
PROJECT_NAME="$(basename "${PROJECT_FILE%.*}")"
PROJECT_EXT="${PROJECT_FILE##*.}"

(( $# <= 3 )) || { usage; exit 2; }
psg_select_target "${2:-${DELPHI_PLATFORM:-Win64}}" "${3:-${PSG_COMPILER:-}}"
CUSTOM_DEFINES="${DELPHI_DEFINES:-}"
if [[ "$PLATFORM/$COMPILER" == Linux64/delphi ]]; then BDS_VERSION="${BDS_VERSION:-37.0}"; fi
BDS_VERSION="${BDS_VERSION:-23.0}"
OUTPUT_ROOT="$(resolve_path "${OUTPUT_ROOT:-Bin}")"
UNIT_SUBDIR="${UNIT_SUBDIR:-Units}"

[[ -f "$PROJECT_PATH" ]] || fail "Project not found: $PROJECT_REL"

BUILD_DIR="$OUTPUT_ROOT/$TARGET_DIR"
UNIT_DIR="$BUILD_DIR/$UNIT_SUBDIR"
mkdir -p "$BUILD_DIR" "$UNIT_DIR"

SEARCH_PATHS_LINUX=()
append_unique "$PROJECT_DIR"

SOURCE_PATHS_DEFAULT="${SOURCE_PATHS:-Source;Lib/SDL3/units}"
SOURCE_PATHS_DEFAULT="${SOURCE_PATHS_DEFAULT//,/;}"
IFS=';' read -r -a SOURCE_PATH_LIST <<< "$SOURCE_PATHS_DEFAULT"
for source_path in "${SOURCE_PATH_LIST[@]}"; do
  [[ -z "$source_path" ]] && continue
  resolved="$(resolve_path "$source_path")"
  [[ -d "$resolved" ]] && append_unique "$resolved"
done

run_hook "${PREBUILD_HOOK:-}"

if [[ "$COMPILER" == fpc ]]; then
  FPC="${FPC:-fpc}"
  command -v "$FPC" >/dev/null 2>&1 || fail "Compiler not found: $FPC. Set FPC to the compiler you want to use."
  read -r -a EXTRA_ARGS <<< "${FPC_EXTRA_ARGS:-}"
  expected_cpu=x86_64
  if [[ "$PLATFORM" == LinuxARM64 ]]; then expected_cpu=aarch64; fi
  cpu="$("$FPC" "${EXTRA_ARGS[@]}" -iTP)"
  os="$("$FPC" "${EXTRA_ARGS[@]}" -iTO)"
  [[ "$os/$cpu" == "linux/$expected_cpu" ]] || fail "$PLATFORM needs FPC linux/$expected_cpu, got $os/$cpu."

  FPC_ARGS=(
    -B
    "-FU$UNIT_DIR"
    "-FE$BUILD_DIR"
    "-Fl$BUILD_DIR"
    "-k-rpath=\$ORIGIN"
    "-o$BUILD_DIR/$PROJECT_NAME"
  )

  for search_path in "${SEARCH_PATHS_LINUX[@]}"; do
    FPC_ARGS+=("-Fu$search_path")
  done

  append_defines_to_fpc_args

  # Include the target GCC startup objects on distributions where FPC cannot find them.
  if command -v "${CC:-gcc}" >/dev/null && [[ "$(uname -m)" == "$cpu" ]]; then
    crt="$("${CC:-gcc}" -print-file-name=crtbegin.o)"
    if [[ -f "$crt" ]]; then FPC_ARGS+=("-Fl$(dirname "$crt")"); fi
  fi
  FPC_ARGS+=("${EXTRA_ARGS[@]}")

  cd "$ROOT"
  "$FPC" "${FPC_ARGS[@]}" "$PROJECT_PATH"
else
  studio="${BDS_STUDIO_ROOT:-/mnt/c/Program Files (x86)/Embarcadero/Studio}/$BDS_VERSION"
  DCC_ARGS=()
  case "$PLATFORM" in
    Win32)
      DCC="${DCC32:-$studio/bin/dcc32.exe}"
      DELPHI_LIB="${DELPHI_LIB_WIN32:-$(wslpath -w "$studio/lib/win32/release")}"
      ;;
    Win64)
      DCC="${DCC64:-$studio/bin/dcc64.exe}"
      DELPHI_LIB="${DELPHI_LIB_WIN64:-$(wslpath -w "$studio/lib/win64/release")}"
      ;;
    Linux64)
      DCC="${DCCLINUX64:-$studio/bin/dcclinux64.exe}"
      sdk="$(resolve_path "${DELPHI_LINUX_SDK:-Bin/SDK/Linux64}")"
      for lib in libc libm libdl libpthread libgcc_s libSDL3 libSDL3_ttf; do
        [[ -s "$sdk/$lib.so" ]] || fail "Missing $sdk/$lib.so. Run Tools/prepare-delphi-linux-sdk.sh or set DELPHI_LINUX_SDK."
      done
      if [[ -z "${DELPHI_LIB_LINUX64:-}" && ! -d "$studio/lib/linux64/release" ]]; then
        fail "Linux64 release RTL not found under $studio. Set DELPHI_LIB_LINUX64."
      fi
      DELPHI_LIB="${DELPHI_LIB_LINUX64:-$(wslpath -w "$studio/lib/linux64/release")}"
      DELPHI_NAMESPACES="${DELPHI_NAMESPACES:-System;Xml;Data;Posix;Datasnap;Web;Soap}"
      DCC_ARGS+=(--no-config "--libpath:$DELPHI_LIB;$(wslpath -w "$sdk")")
      ;;
  esac

  [[ -x "$DCC" ]] || fail "Compiler not found: $DCC. Set the target compiler or BDS_VERSION."

  BUILD_DIR_WIN="${BUILD_DIR_WIN:-$(wslpath -w "$BUILD_DIR")}"
  UNIT_DIR_WIN="$(wslpath -w "$UNIT_DIR")"
  if [[ "${DCC_REUSE_UNITS:-0}" == 1 ]]; then
    DCC_ARGS+=(-M)
    append_unique "$UNIT_DIR"
  else
    DCC_ARGS+=(-B)
  fi
  SEARCH_PATH_WIN="$(linux_paths_to_windows_search_path "${SEARCH_PATHS_LINUX[@]}")"
  [[ -n "$DELPHI_LIB" ]] && SEARCH_PATH_WIN="${SEARCH_PATH_WIN};${DELPHI_LIB}"

  NAMESPACE_SET="${DELPHI_NAMESPACES:-Winapi;System.Win;Data.Win;Datasnap.Win;Web.Win;Soap.Win;Xml.Win;System;Xml;Data;Datasnap;Web;Soap}"
  DEFINE_SET="$(make_delphi_define_set)"

  DCC_ARGS+=(
    "-U$SEARCH_PATH_WIN"
    "-I$SEARCH_PATH_WIN"
    "-NS$NAMESPACE_SET"
    "-N0$UNIT_DIR_WIN"
    "-NU$UNIT_DIR_WIN"
    "-D$DEFINE_SET"
    "-E$BUILD_DIR_WIN"
  )

  if [[ -n "${DCC_EXTRA_ARGS:-}" ]]; then
    read -r -a EXTRA_ARGS <<< "$DCC_EXTRA_ARGS"
    DCC_ARGS+=("${EXTRA_ARGS[@]}")
  fi

  cd "$PROJECT_DIR"
  "$DCC" "${DCC_ARGS[@]}" "$PROJECT_FILE" </dev/null
  if [[ "$PLATFORM" == Linux64 && "${PROJECT_EXT,,}" == dpr ]]; then
    # ELF64, little-endian, x86-64. Reject an override pointing at the wrong compiler.
    binary="$BUILD_DIR/$PROJECT_NAME"
    [[ -s "$binary" && "$(od -An -tx1 -N6 "$binary" | tr -d ' \n')" == 7f454c460201 &&
       "$(od -An -tx1 -j18 -N2 "$binary" | tr -d ' \n')" == 3e00 ]] ||
      fail "Expected an x86-64 Linux ELF executable at $binary."
  fi
fi

copy_runtime_files
run_hook "${POSTBUILD_HOOK:-}"

printf 'Built %s for %s (%s) in %s\n' "$PROJECT_NAME" "$PLATFORM" "$COMPILER" "$BUILD_DIR"
