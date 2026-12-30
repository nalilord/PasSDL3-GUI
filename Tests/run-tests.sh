#!/usr/bin/env bash
set -euo pipefail

task_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$task_root/Tests/test-target.sh"

build_and_run() {
  local project="$1" name="$2"
  shift 2
  bash "$task_root/build-wsl-generic.sh" "$project" "$PLATFORM" "$COMPILER"
  local executable="$target_output/$name"
  if [[ "$PLATFORM" == Win64 ]]; then
    if [[ ! "$task_root/Bin/Win64" -ef "$target_output" ]]; then
      cp "$task_root/Bin/Win64/SDL3.dll" "$task_root/Bin/Win64/SDL3_ttf.dll" "$target_output/"
    fi
    executable="$executable.exe"
  fi
  "${test_runner[@]}" "$executable" "$@"
}

test_generated_units() {
  local build_root="$test_output" fixtures="" file
  local designer_defines="${DELPHI_DEFINES:-}"
  if [[ "$PLATFORM" != Win64 ]]; then
    echo "SKIP: Form Designer is Windows-only. Testing its generated forms on Linux."
    build_root="$target_output/Designer"
    fixtures="${PSG_DESIGNER_FIXTURES:-}"
    # The generator uses the Windows SDL DLLs. Linux ABI switches, such as
    # the extra pen event fields in SDL 3.4.18, belong to the Linux programs.
    designer_defines="${PSG_DESIGNER_DEFINES:-}"
  fi
  if [[ -z "$fixtures" ]]; then
    # Generate with Win64 once, including when WSL runs the Linux suite.
    fixtures="$build_root/Win64"
    OUTPUT_ROOT="$build_root" UNIT_SUBDIR=Units DCC_REUSE_UNITS=0 DELPHI_DEFINES="$designer_defines" \
      bash "$task_root/build-wsl-generic.sh" Tools/FormDesigner/FormDesigner.dpr Win64 delphi
    mkdir -p "$fixtures/Samples"
    cp "$task_root/Tools/FormDesigner/"{Settings.xml,Studio.xml,logo.png} "$fixtures/Samples/"
    if [[ ! "$task_root/Bin/Win64" -ef "$fixtures" ]]; then
      cp "$task_root/Bin/Win64/SDL3.dll" "$task_root/Bin/Win64/SDL3_ttf.dll" "$fixtures/"
    fi
    PSG_DESIGNER_TEST_OUTPUT="$fixtures" WSLENV="${WSLENV:+$WSLENV:}SDL_VIDEODRIVER:PSG_DESIGNER_TEST_OUTPUT/p" \
      "$fixtures/FormDesigner.exe" -self-test
  fi
  # Keep Windows DCUs, DLLs and executables off the Linux unit search path.
  for file in GeneratedForm.pas GeneratedForm.xml.res GeneratedEvents.pas GeneratedEvents.xml; do
    [[ -s "$fixtures/$file" ]] || { echo "Missing generated fixture: $fixtures/$file" >&2; return 1; }
    if [[ ! "$fixtures" -ef "$target_output" ]]; then cp "$fixtures/$file" "$target_output/"; fi
  done
  SOURCE_PATHS="${SOURCE_PATHS:-Source;Lib/SDL3/units};$target_output" \
    build_and_run Tests/GeneratedUnitTests.dpr GeneratedUnitTests
}

bash "$task_root/Tests/test-style-check.sh"
bash "$task_root/Tests/test-unit-dependencies.sh"
build_and_run Tests/PlatformProbe.dpr PlatformProbe
build_and_run Tests/AssetTests.dpr AssetTests
build_and_run Tests/ViewportTests.dpr ViewportTests
build_and_run Tests/LifecycleTests.dpr LifecycleTests
build_and_run Tests/GraphemeTests.dpr GraphemeTests
build_and_run Tests/PublicApiTests.dpr PublicApiTests
build_and_run Tests/BuilderTests.dpr BuilderTests
build_and_run Tests/BindingTests.dpr BindingTests
build_and_run Tests/ActionTests.dpr ActionTests
build_and_run Tests/Win11ThemeTests.dpr Win11ThemeTests
build_and_run Tests/Win95ThemeTests.dpr Win95ThemeTests
build_and_run Tests/PixelThemeTests.dpr PixelThemeTests
build_and_run Tests/GameControlTests.dpr GameControlTests
build_and_run Tests/AppWindowTests.dpr AppWindowTests
build_and_run Tests/RibbonTests.dpr RibbonTests
if [[ "$COMPILER" == delphi ]]; then
  build_and_run Tests/RibbonXmlTests.dpr RibbonXmlTests
  build_and_run Tests/LayoutXmlTests.dpr LayoutXmlTests
  build_and_run Tests/LayoutPropertyTests.dpr LayoutPropertyTests
  test_generated_units
else
  echo "SKIP: XML, generated units and Form Designer require Delphi."
fi
build_and_run Examples/04_folio/Folio.dpr Folio -self-test
build_and_run Examples/05_wallboard/Wallboard.dpr Wallboard -self-test
build_and_run Examples/07_ember_camp/EmberCamp.dpr EmberCamp -self-test
(
  PSG_PORTABLE_TEST_DIR="$(mktemp -d "$target_output/notes.XXXXXXXX")"
  export PSG_PORTABLE_TEST_DIR
  trap 'rm -rf -- "$PSG_PORTABLE_TEST_DIR"' EXIT
  if [[ "$PLATFORM" == Win64 ]]; then export WSLENV="$WSLENV:PSG_PORTABLE_TEST_DIR/p"; fi
  build_and_run Examples/06_portable/Portable.dpr Portable -self-test
  # Relaunch from a directory that contains neither the binary nor the assets.
  cd "$PSG_PORTABLE_TEST_DIR"
  if [[ "$PLATFORM" == Win64 ]]; then "$target_output/Portable.exe" -verify-restart
  else "${test_runner[@]}" "$target_output/Portable" -verify-restart; fi
)
build_and_run Tests/DockLayoutTests.dpr DockLayoutTests
build_and_run Tests/DockingTests.dpr DockingTests
build_and_run Tests/DevToolsTests.dpr DevToolsTests
build_and_run Tests/SelectionTests.dpr SelectionTests
build_and_run Tests/ColumnTests.dpr ColumnTests
build_and_run Tests/PageTests.dpr PageTests
build_and_run Tests/FeedbackTests.dpr FeedbackTests
build_and_run Tests/PromptTests.dpr PromptTests
build_and_run Tests/TextureViewerTests.dpr TextureViewerTests
build_and_run Tests/ConsoleTests.dpr ConsoleTests
build_and_run Tests/PlotTests.dpr PlotTests
build_and_run Tests/TransformTests.dpr TransformTests
build_and_run Tests/AllPublicApiTests.dpr AllPublicApiTests
build_and_run Tests/FoundationBoundaryTests.dpr FoundationBoundaryTests
build_and_run Tests/NotificationTests.dpr NotificationTests
build_and_run Tests/TimecodeTests.dpr TimecodeTests
build_and_run Tests/CurveTests.dpr CurveTests
build_and_run Tests/NodeTests.dpr NodeTests
build_and_run Tests/DataGridTests.dpr DataGridTests
build_and_run Tests/NavigationTests.dpr NavigationTests
build_and_run Tests/FileBrowserTests.dpr FileBrowserTests
build_and_run Tests/PickerTests.dpr PickerTests
build_and_run Tests/DocumentTests.dpr DocumentTests
build_and_run Tests/MarkdownTests.dpr MarkdownTests
build_and_run Tests/MediaEditorTests.dpr MediaEditorTests
build_and_run Tests/CreativeTests.dpr CreativeTests
build_and_run Tests/DragDropTests.dpr DragDropTests
build_and_run Tests/ThumbnailTests.dpr ThumbnailTests
build_and_run Tests/CaptionEditTests.dpr CaptionEditTests
build_and_run Tests/ImagesTests.dpr ImagesTests
build_and_run Tests/ImageCompatibilityTests.dpr ImageCompatibilityTests
build_and_run Tests/ProgressCompatibilityTests.dpr ProgressCompatibilityTests
build_and_run Tests/ChartsTests.dpr ChartsTests
build_and_run Tests/VUMeterTests.dpr VUMeterTests
build_and_run Tests/SegmentDisplayTests.dpr SegmentDisplayTests
build_and_run Tests/TimelineTests.dpr TimelineTests
build_and_run Tests/DesignerTests.dpr DesignerTests
SOURCE_PATHS="${SOURCE_PATHS:-Source;Lib/SDL3/units};Examples/01_test_lab" \
  build_and_run Tests/TimelineDemoTests.dpr TimelineDemoTests
build_and_run Tests/ChartsCompatibilityTests.dpr ChartsCompatibilityTests
build_and_run Tests/ContainersTests.dpr ContainersTests
build_and_run Tests/ContainersCompatibilityTests.dpr ContainersCompatibilityTests
build_and_run Tests/ButtonsCompatibilityTests.dpr ButtonsCompatibilityTests
build_and_run Tests/RangeCompatibilityTests.dpr RangeCompatibilityTests
build_and_run Tests/TextCompatibilityTests.dpr TextCompatibilityTests
build_and_run Tests/ListsCompatibilityTests.dpr ListsCompatibilityTests
build_and_run Tests/PagesCompatibilityTests.dpr PagesCompatibilityTests
build_and_run Tests/MenusCompatibilityTests.dpr MenusCompatibilityTests
build_and_run Tests/BarsCompatibilityTests.dpr BarsCompatibilityTests
build_and_run Tests/ToolWindowTests.dpr ToolWindowTests
build_and_run Tests/DialogsCompatibilityTests.dpr DialogsCompatibilityTests
bash "$task_root/Tests/run-category-import-tests.sh" "$PLATFORM" "$COMPILER"
build_and_run Tests/CoreTests.dpr CoreTests
build_and_run Tests/AtlasSamplingTests.dpr AtlasSamplingTests
build_and_run Tests/SDLTests.dpr SDLTests
build_and_run Examples/01_test_lab/TestLab.dpr TestLab -self-test
build_and_run Examples/00_basic_window/BasicWindow.dpr BasicWindow -smoke-test
build_and_run Examples/02_shop_menu/ShopMenu.dpr ShopMenu -smoke-test
build_and_run Examples/03_reactor_hud/ReactorHud.dpr ReactorHud -smoke-test
printf 'All tests and example smoke checks passed for %s (%s).\n' "$PLATFORM" "$COMPILER"
