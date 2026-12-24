#!/usr/bin/env bash
set -euo pipefail

task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
platform="${1:-Linux64}"

case "$platform" in
  Linux64|Win64) ;;
  *)
    printf 'Use Linux64 or Win64\n' >&2
    exit 1
    ;;
esac

test_output="${OUTPUT_ROOT:-$task_root/Bin/Tests}"
if [[ "$test_output" != /* ]]; then
  test_output="$task_root/$test_output"
fi

projects=(
  BaseImportTests
  ContainersImportTests
  InspectorImportTests
  ImagesImportTests
  TextImportTests
  SearchImportTests
  NotificationsImportTests
  TimecodeImportTests
  CurvesImportTests
  NodesImportTests
  DataGridImportTests
  HotkeysImportTests
  TagsImportTests
  BreadcrumbImportTests
  CommandsImportTests
  DatesImportTests
  FontPickerImportTests
  CodeImportTests
  ChatImportTests
  RichTextImportTests
  MarkdownImportTests
  KeyframesImportTests
  WaveformImportTests
  PadsImportTests
  ColorWheelImportTests
  GradientsImportTests
  FilesImportTests
  EmojiImportTests
  ButtonsImportTests
  ListsImportTests
  RangeImportTests
  ProgressImportTests
  ChartsImportTests
  DisplaysImportTests
  TimelineImportTests
  DesignerImportTests
  PagesImportTests
  MenusImportTests
  BarsImportTests
  DialogsImportTests
  TransformsImportTests
  PlotsImportTests
  ConsoleImportTests
  TexturesImportTests
  PromptsImportTests
  FeedbackImportTests
  DockingImportTests
  ContextImportTests
  LayoutImportTests
)

for project in "${projects[@]}"; do
  OUTPUT_ROOT="$test_output" bash "$task_root/build-wsl-generic.sh" \
    "Tests/CategoryImports/$project.dpr" "$platform"
  executable="$test_output/$platform/$project"
  if [[ "$platform" == Win64 ]]; then
    executable="$executable.exe"
  fi
  "$executable"
done

printf 'All standalone category import tests passed for %s.\n' "$platform"
