# PasSDL3-GUI

[![Quality checks](https://github.com/nalilord/PasSDL3-GUI/actions/workflows/quality.yml/badge.svg)](https://github.com/nalilord/PasSDL3-GUI/actions/workflows/quality.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Object Pascal](https://img.shields.io/badge/language-Object%20Pascal-e62431.svg)](https://github.com/nalilord/PasSDL3-GUI)
[![SDL3](https://img.shields.io/badge/backend-SDL3-173f5f.svg)](https://www.libsdl.org/)

A native retained-mode GUI toolkit for SDL3 games, tools, menus, overlays, and
HUDs—written in Object Pascal and tested with Delphi Win64 and Free Pascal
Linux64.

PasSDL3-GUI keeps controls as persistent objects owned by their parent. It is
designed for applications that want a conventional control tree and event model
on top of an SDL renderer, rather than an immediate-mode API.

![PasSDL3-GUI Test Lab showing Studio lists, trees, and tables](Docs/images/test-lab-lists-studio.png)

<table>
  <tr>
    <td><img src="Docs/images/test-lab-buttons-dark.png" alt="Buttons and control states using the Dark theme"></td>
    <td><img src="Docs/images/test-lab-pages-reactor.png" alt="Pages, menus, and command bars using the Reactor theme"></td>
  </tr>
  <tr>
    <td align="center">Dark theme controls and states</td>
    <td align="center">Reactor theme pages and menus</td>
  </tr>
</table>

## Highlights

- 64 public visual control classes, from buttons and editors to lists, trees,
  tables, menus, tabs, dialogs, charts, progress controls, and layout containers.
- Media tooling controls: multichannel level meters, timeline/track editing,
  a composition designer, and antialiased 7/9/14/16-segment displays.
- Mouse, keyboard, text-input/composition, clipboard, focus, modal, shortcut,
  tooltip, scrolling, and gamepad routing through SDL3.
- Anchoring, alignment, stack/grid layout, nested scrolling, clipping, layers,
  popups, movable/resizable dialogs, and callback-safe ownership handling.
- Dark, Reactor, and Studio themes, rounded surfaces, gradients, focus treatment,
  drawables, textures, nine-slice resources, and INI theme persistence.
- Ordinary Unicode editing with Unicode 17 grapheme boundaries, selection,
  undo/redo, password input, memo wrapping, and SDL composition previews.
- Responsibility-based control units with a small foundation and enforced acyclic
  dependencies. Import the full facade or only the category you need.
- A comprehensive interactive Test Lab plus repeatable API, behavior, rendering,
  XML, ownership, lifetime, and example smoke tests.

## Status

The control implementation and structural refactor are covered by Delphi Win64
and FPC 3.2.2 Linux64 acceptance suites. The Test Lab exercises all 64 public
visual control classes across 15 sections and three themes, with optional
screenshot capture. Counts vary by platform and capture options because XML
checks run only on Delphi.

The XML loader is intentionally Delphi-only. Automated tests do not claim physical
gamepad, native IME candidate-window, native cursor, clipboard, or mixed-DPI
hardware certification. The Test Lab guide lists the corresponding interactive
checks without treating headless automation as physical-device validation.

## Requirements

- Delphi with a Win32/Win64 command-line compiler, or Free Pascal 3.2.2+
- SDL3 and SDL3_ttf native runtime libraries
- Bash for the supplied build/test scripts; WSL is supported for driving Delphi
  builds from Windows

`Lib/SDL3` is a Git submodule pinned to
[nalilord/SDL3-for-Pascal](https://github.com/nalilord/SDL3-for-Pascal), the
Delphi-capable fork used by this project. PasSDL3-GUI therefore records one exact
binding revision without duplicating its sources. Native DLL/shared libraries are
intentionally not stored in this repository.

On Windows, place `SDL3.dll` and `SDL3_ttf.dll` beside the built executable—for
the default scripts, that is normally `Bin/Win64`. On Linux, install compatible
`libSDL3` and `libSDL3_ttf` libraries in the compiler/runtime search path. Official
native packages are available from the
[SDL releases](https://github.com/libsdl-org/SDL/releases) and
[SDL_ttf releases](https://github.com/libsdl-org/SDL_ttf/releases).

## Quick start

Clone the repository and build the basic example:

```sh
git clone --recurse-submodules https://github.com/nalilord/PasSDL3-GUI.git
cd PasSDL3-GUI

# Delphi Win64 from WSL
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Win64
./Bin/Win64/BasicWindow.exe

# Or native Linux with FPC
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Linux64
./Bin/Linux64/BasicWindow
```

For an existing clone, initialize the binding once with:

```sh
git submodule update --init --recursive
```

The WSL build helper defaults to the Studio `23.0` installation directory.
For a different installation, set `BDS_VERSION` before building or testing;
for example, `export BDS_VERSION=37.0`. Custom compiler/library locations can
instead be supplied through `DCC64` and `DELPHI_LIB_WIN64` (or their Win32 equivalents).

`SOURCE_PATHS` defaults to `Source;Lib/SDL3/units`. Compiler locations, defines,
runtime file copying, and output overrides are documented at the top of
`build-wsl-generic.sh`.

Applications can import the complete facade:

```pascal
uses
  SDL3,
  PasSDL3.GUI,
  PasSDL3.GUI.Fonts.SDLTTF,
  PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Theme;
```

Create a `TGuiContext`, add controls to `Context.Root`, and connect it to an SDL
renderer with `TGuiSDL3Host`. Forward SDL events to `Host.ProcessEvent`, then call
`Host.Render` before `SDL_RenderPresent`. The host does not clear or present your
renderer. See [BasicWindow.dpr](Examples/00_basic_window/BasicWindow.dpr) for a
complete application and the [developer guide](Docs/DEVELOPER_GUIDE.md) for
ownership and integration details.

## Styling

The **Studio** theme takes inspiration from DaVinci Resolve's dark workspace:
neutral charcoal panels, small recessed inputs, restrained coral accents, compact
type, thin slider tracks with circular handles, and finely outlined scrollbars.
Dark and Reactor remain available.

```pascal
uses PasSDL3.GUI.Theme;

// Apply after constructing the controls; also apply to newly created dialogs.
Context.Root.StyleClass:='Window';
GuiApplyTheme(Context.Root, GuiStudioTheme);
```

The Test Lab opens **Segment displays**; **Composition designer**, **Timeline editor**, **VU meters & mixer**, and the compact
**Studio inspector** are also available in the sidebar. Its theme selector switches between all three
presets. [Studio.gui-theme.ini](Themes/Studio.gui-theme.ini) provides the same
preset for `GuiLoadThemeFromIni`. See the [styling reference](Docs/DEVELOPER_GUIDE.md#styling)
for metrics, independent header/selection colours, and focus options.

![Studio theme: compact inspector controls](Docs/images/test-lab-inspector-studio.png)

`TGuiVUMeter` adds mono/stereo/multichannel level displays with segmented
green/yellow/red zones, dB ticks, peak hold/decay, and latched clip indicators.
Feed levels from your application; no audio backend is required by the control.
See the [VU meter API](Docs/DEVELOPER_GUIDE.md#audio-level-meters).

![VU meter gallery in Studio](Docs/images/test-lab-vu-studio.png)

`TGuiTimeline` adds an SDL track editor inspired by AVDesigner: draggable and
trimmable clips, snapping, a scrub ruler, zoom/pan, two-axis scrollbars, track
lock/mute/collapse, selection, copy/paste, and undo/redo. It accepts caller-supplied
thumbnails and waveform peaks, with millisecond timing and a readable day-scale
view. It has no AVDesigner, VCL, Windows API, or media-decoder dependency.
See the [timeline API](Docs/DEVELOPER_GUIDE.md#timeline-and-track-editor).

![Timeline editor in Studio](Docs/images/test-lab-timeline-studio.png)

`TGuiDesignerSurface` brings AVDesigner's composition editing to SDL: layer
selection and marquee, group movement, eight resize handles, snapping guides,
zoom/pan, locking, overlap prevention, copy/paste, and undo/redo. Rectangles,
text labels, and caller-owned textures can be arranged on a scalable canvas.
The original VCL project remains independent.
See the [designer API](Docs/DEVELOPER_GUIDE.md#composition-designer).

![Composition designer in Studio](Docs/images/test-lab-designer-studio.png)

`TGuiSegmentDisplay` provides selectable 7-, 9-, 14-, and 16-segment layouts,
with decimal points, clock colons, brightness, inactive segments, and a lamp test.
It renders tapered geometry without a special font or texture.
See the [segment display API](Docs/DEVELOPER_GUIDE.md#segment-displays).

![Segment displays in Studio](Docs/images/test-lab-segments-studio.png)

## Test Lab and examples

Build the interactive gallery:

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

| Example | Purpose |
| --- | --- |
| [Basic Window](Examples/00_basic_window/BasicWindow.dpr) | Framework integration, common controls, themes, modal dialog |
| [Test Lab](Examples/01_test_lab/README.md) | All visual controls, edge cases, interactive checklists, automated captures |
| [Shop Menu](Examples/02_shop_menu/ShopMenu.dpr) | Game-style shop UI and list/card composition |
| [Reactor HUD](Examples/03_reactor_hud/ReactorHud.dpr) | HUD layout, charts, command/status bars, Reactor theme |

The fourth gallery view below demonstrates dialogs and rendering layers:

![PasSDL3-GUI dialogs and rendering layers](Docs/images/test-lab-dialogs-dark.png)

## Control units

Use `PasSDL3.GUI` for the complete public facade, `PasSDL3.GUI.Controls` for the
control aggregate, or import focused units in libraries and custom controls.

| Unit | Main controls/services |
| --- | --- |
| `PasSDL3.GUI.Core` | Base control/container, popup and context contracts, shared helpers |
| `PasSDL3.GUI.Context` | Runtime context, input routing, focus, capture, layers and modals |
| `Controls.Containers` | Panels, frames, stack/grid/scroll layouts, groups and splitter |
| `Controls.Text` | Labels, links, edit, memo and spin edit |
| `Controls.Images` | Images and icons |
| `Controls.Buttons` | Buttons, check/radio/toggle controls and switches |
| `Controls.Range` | Slider, range slider, knob and scrollbar |
| `Controls.Progress` | Progress bar and activity indicator |
| `Controls.Lists` | Lists, wheel picker, tree, header, list view and combo box |
| `Controls.Pages` | Tabs, pages and page indicator |
| `Controls.Menus` | Menu items, menu/popup bars and dropdown button |
| `Controls.Bars` | Toolbar, command bar, status bar and separator |
| `Controls.Charts` | Dial gauge, scope, and multichannel VU meter |
| `Controls.Displays` | Configurable numeric/alphanumeric segment display |
| `Controls.Timeline` | Timeline editor; tracks, clips, ruler, editing and history |
| `Controls.Designer` | Composition designer; elements, selection, resizing, snapping and history |
| `Controls.Dialogs` | Dialog windows and modal overlay |

See the [architecture guide](Docs/ARCHITECTURE.md) for the exact owner map, dependency rules,
subclass hooks, lifetime contracts, and migration guidance.

## Verification

Run the lightweight source-policy checks on every platform:

```sh
node Tools/check-pascal-style.js
bash Tests/test-unit-dependencies.sh
```

Run the complete compiler/integration suites where the toolchains and native SDL
libraries are available:

```sh
bash Tests/run-tests.sh Win64
bash Tests/run-tests.sh Linux64
```

These include public API and standalone category imports, focused control tests,
Unicode grapheme conformance, Core/SDL integration, Delphi XML coverage, Test Lab,
and all example smoke tests. GitHub Actions runs the portable style/dependency
gate; full Delphi/FPC/SDL suites remain local because they require native
toolchains and runtime libraries.

## Repository layout

| Path | Contents |
| --- | --- |
| `Source/` | Framework, controls, themes, host, renderer and adapters |
| `Lib/SDL3/` | Pinned Git submodule for the nalilord SDL3-for-Pascal fork |
| `Examples/` | Basic Window, Test Lab, Shop Menu and Reactor HUD |
| `Tests/` | API, behavior, dependency, rendering and Unicode checks |
| `Themes/` | Dark, Reactor, and Studio INI theme files |
| `Tools/` | Style, dependency, capture and generation utilities |
| `Docs/` | Architecture, code style, detailed developer guide, and screenshots |

## Documentation

- [Developer and control guide](Docs/DEVELOPER_GUIDE.md)
- [Architecture and migration guide](Docs/ARCHITECTURE.md)
- [Code style guide](Docs/CODE_STYLE.md)
- [Test Lab guide](Examples/01_test_lab/README.md)
- [Contributing](CONTRIBUTING.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## License

Project-owned PasSDL3-GUI code is available under the [MIT License](LICENSE).
The binding submodule and Unicode test data retain their respective licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
