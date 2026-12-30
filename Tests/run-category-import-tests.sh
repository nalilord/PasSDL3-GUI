#!/usr/bin/env bash
set -euo pipefail

task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$task_root/Tests/test-target.sh"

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
  GameImportTests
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
  bash "$task_root/build-wsl-generic.sh" \
    "Tests/CategoryImports/$project.dpr" "$PLATFORM" "$COMPILER"
  executable="$target_output/$project"
  if [[ "$PLATFORM" == Win64 ]]; then
    executable="$executable.exe"
  fi
  "${test_runner[@]}" "$executable"
done

printf 'All standalone category import tests passed for %s (%s).\n' "$PLATFORM" "$COMPILER"
