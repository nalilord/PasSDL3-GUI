<h1 align="center">PasSDL3-GUI</h1>
<p align="center"><strong>Build editors, game interfaces and desktop tools in Object Pascal on SDL3.</strong></p>
<p align="center">
  <a href="https://github.com/nalilord/PasSDL3-GUI/actions/workflows/quality.yml"><img alt="Source quality checks" src="https://github.com/nalilord/PasSDL3-GUI/actions/workflows/quality.yml/badge.svg"></a>
  <a href="#quick-start"><img alt="Delphi on Win64" src="https://img.shields.io/badge/Delphi-Win64-b34243.svg"></a>
  <a href="#quick-start"><img alt="Free Pascal on Linux64" src="https://img.shields.io/badge/Free%20Pascal-Linux64-326fa5.svg"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/license-MIT-218467.svg"></a>
</p>
<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#desktop-applications">Folio</a> ·
  <a href="#inside-test-lab">Test Lab</a> ·
  <a href="#form-designer">Form Designer</a> ·
  <a href="Docs/GALLERY.md">Screenshot gallery</a> ·
  <a href="Docs/CONTROLS.md">Control index</a> ·
  <a href="Docs/DEVELOPER_GUIDE.md">Developer guide</a>
</p>

![Studio workspace showing a title beneath two camera previews, a layer inspector and a multitrack timeline](Docs/images/studio-workspace.png)

*Studio theme · A custom layout combining the [composition designer](Examples/01_test_lab/TestLab.Designer.pas) and [timeline](Examples/01_test_lab/TestLab.Timeline.pas). Test Lab presents these as two separate examples.*

PasSDL3-GUI draws a retained control tree into your SDL renderer. Create controls once,
connect their events and let parents manage their children. Your application keeps its
event loop and decides where the UI fits into each frame.

[Explore **129 public visual classes**](Docs/CONTROLS.md) across [**33 interactive
Test Lab sections**](Examples/01_test_lab/README.md#section-map). Choose Dark, Reactor,
Studio, [Pixel](Docs/DEVELOPER_GUIDE.md#pixel-theme-and-game-controls), [Wallboard](Examples/05_wallboard/README.md), Win11 Light, Win11 Dark or [Windows 95](Docs/images/folio-win95.png).
You can also follow the system appearance.

| Start with | What you can try |
| --- | --- |
| [Folio](Examples/04_folio/README.md) | Build a desktop notebook with a custom window, adaptive ribbon and keyboard shortcuts. |
| [Wallboard](Examples/05_wallboard/README.md) | Monitor simulated traffic, stream health, host loads and availability on two rotating dashboards. |
| [Ember Camp](Examples/07_ember_camp/README.md) | Try a pixel-art camp menu, then launch Test Lab with `-game` for inventory, movement and dialogue. |
| [Field notes](Examples/06_portable/README.md) | Try a portable journal with bundled assets, touch scrolling, a compact layout and saved Unicode notes. |
| [Basic Window](Examples/00_basic_window/BasicWindow.dpr) | [Add controls to an existing SDL renderer](#add-a-control-to-your-sdl-application) and keep your event loop. |
| [Test Lab](Examples/01_test_lab/README.md) | Rearrange a docking workspace, inspect live controls and switch themes while editing. |
| [Markdown](Docs/DEVELOPER_GUIDE.md#markdown) | Render a document, select text or whole elements and edit the source or the formatted preview. |
| [Shop Menu](Examples/02_shop_menu/ShopMenu.dpr) · [Reactor HUD](Examples/03_reactor_hud/ReactorHud.dpr) | Try a game interface or overlay with the same controls. |

## Desktop applications

[**Folio**](Examples/04_folio/README.md) is a working notebook. Search the title and
body of a note, mark a favorite or save with **Ctrl+S**. The custom title bar keeps
Save, Undo, Redo and search within reach as the ribbon folds into smaller groups.
Click the landscape cover to reveal the contextual **Picture** tab.

| [Light · Home ribbon](Docs/images/folio-ribbon-light.png) | [Dark · Document ribbon](Docs/images/folio-ribbon.png) |
| :---: | :---: |
| [![Folio with Quick Access, search and note previews](Docs/images/folio-ribbon-light.png)](Docs/images/folio-ribbon-light.png) | [![Folio with a custom title bar, command groups and style gallery](Docs/images/folio-ribbon.png)](Docs/images/folio-ribbon.png) |

After [setup](#quick-start), launch Folio with no arguments for the custom frame and Home ribbon.

| Launch option | Effect |
| --- | --- |
| `-dark` or `-system` | Start in dark mode or follow the system appearance. Light is the default. |
| `-win95` | Try the [Windows 95 theme](Docs/DEVELOPER_GUIDE.md#windows-95) with beveled controls and a navy title bar. |
| `-compact` | Use denser spacing. |
| `-simple` | Start with a [single row of actions](Docs/images/folio-light.png). Switch back while editing. |
| `-integrated` | Keep the search and Quick Access strip with Windows caption buttons. |
| `-native` | Use the standard OS frame, the framework default for other applications. |

The window, ribbon and themes work independently. See the [Pascal and Delphi XML examples](Docs/DEVELOPER_GUIDE.md#desktop-windows-and-ribbons)
and [platform fallbacks](Examples/04_folio/README.md#application-window).

## Form Designer

[**Download Form Designer 0.1.0 preview for Windows x64**](https://github.com/nalilord/PasSDL3-GUI/releases/download/form-designer-v0.1.0/PasSDL3-FormDesigner-0.1.0-Win64.zip)
· [Release notes and checksum](https://github.com/nalilord/PasSDL3-GUI/releases/tag/form-designer-v0.1.0)

Extract the ZIP and run `FormDesigner.exe`. Select **File → Try Settings sample**,
press **F9** to preview it, then **Ctrl+S** to save your own copy.
The ZIP includes both SDL runtime libraries and two example forms.

[![Form Designer with a settings form, its structure and properties](Docs/images/form-designer.png)](Tools/FormDesigner/README.md)

Draw forms with the mouse instead of writing their layout in code. The [**Form Designer**](Tools/FormDesigner/README.md)
edits every property the XML loader knows, including title bars, dialogs, menus and docking. It writes a Pascal unit with
your event methods beside each form and previews it in a real window.

```bash
bash build-wsl-generic.sh Tools/FormDesigner/FormDesigner.dpr Win64
```

Designing and previewing forms works without Delphi. Building the designer itself
requires Delphi on Windows. The XML loader and generated forms also run on Delphi Linux64.

## Quick start

```sh
git clone --recurse-submodules https://github.com/nalilord/PasSDL3-GUI.git
cd PasSDL3-GUI
```

Already cloned? Run `git submodule update --init --recursive` to fetch the pinned
[SDL3-for-Pascal fork](https://github.com/nalilord/SDL3-for-Pascal) into `Lib/SDL3`.
Install the native [SDL3](https://github.com/libsdl-org/SDL/releases) and
[SDL3_ttf](https://github.com/libsdl-org/SDL_ttf/releases) libraries separately.

### Windows · Delphi Win64 from WSL

Put the 64-bit `SDL3.dll` and `SDL3_ttf.dll` in `Bin/Win64/`. The build helper
defaults to RAD Studio folder `23.0`. For a different installation, set the folder
before building, for example `export BDS_VERSION=37.0`.

```sh
bash build-wsl-generic.sh Examples/04_folio/Folio.dpr Win64
./Bin/Win64/Folio.exe

bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

### Linux · Free Pascal 3.2.2

Make `libSDL3` and `libSDL3_ttf` available to the linker and runtime loader.

```sh
bash build-wsl-generic.sh Examples/04_folio/Folio.dpr Linux64
./Bin/Linux64/Folio

bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64
./Bin/Linux64/TestLab
```

### Linux · Delphi x86-64 from WSL

Use RAD Studio 37 with the Linux64 compiler, a checkout on a Windows drive
and a glibc x86-64 WSL distribution with GCC, binutils, ICU, SDL3 and SDL3_ttf.
The [Delphi Linux setup](Docs/DEVELOPER_GUIDE.md#delphi-linux-x86-64)
describes the linker inputs, XML startup and Windows-generated test fixtures.

```sh
bash Tools/prepare-delphi-linux-sdk.sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64 delphi
./Bin/Linux64-Delphi/TestLab
```

Test Lab opens on **Desktop ribbon**. Drag the width slider to see how groups fold into flyouts.
For a smaller starting point, build [Basic Window](Examples/00_basic_window/BasicWindow.dpr)
with the same helper. See [build settings and fonts](Docs/DEVELOPER_GUIDE.md#build-and-run)
or the [Test Lab walkthrough](Examples/01_test_lab/README.md).

## Inside Test Lab

| [Arrange a docking workspace](Docs/DEVELOPER_GUIDE.md#docking-workspaces) | [Inspect a running application](Docs/DEVELOPER_GUIDE.md#runtime-developer-tools) |
| :---: | :---: |
| [![Test Lab docking workspace](Docs/images/test-lab-docking-studio.png)](Docs/images/test-lab-docking-studio.png) | [![Runtime control inspector and diagnostics](Docs/images/test-lab-devtools-studio.png)](Docs/images/test-lab-devtools-studio.png) |
| **[Browse and filter stills](Docs/DEVELOPER_GUIDE.md#thumbnail-lists)** | **[Connect typed nodes](Docs/DEVELOPER_GUIDE.md#node-editor)** |
| [![Thumbnail browser with a collection sidebar and preview sizing](Docs/images/test-lab-thumbnails-studio.png)](Docs/images/test-lab-thumbnails-studio.png) | [![Audio routing graph with coloured sockets and curved connections](Docs/images/test-lab-nodes-studio.png)](Docs/images/test-lab-nodes-studio.png) |
| **[Compose a chat message](Docs/DEVELOPER_GUIDE.md#chat-box)** | **[Shape a gradient](Docs/DEVELOPER_GUIDE.md#gradient-editor)** |
| [![Message bubbles, delivery indicators and emoji composer](Docs/images/test-lab-chat-studio.png)](Docs/images/test-lab-chat-studio.png) | [![Colour wheel, XY pad and editable gradient stops](Docs/images/test-lab-grading-studio.png)](Docs/images/test-lab-grading-studio.png) |

[Open the full gallery](Docs/GALLERY.md) · [Browse the section map](Examples/01_test_lab/README.md#section-map) · [Run automated checks](Examples/01_test_lab/README.md#unattended-runs)

## Add a control to your SDL application

Import `PasSDL3.GUI` and `PasSDL3.GUI.Theme`. Create a host with
`TGuiSDL3Host.Create(Renderer)` and call this procedure once during setup.

```pascal
procedure BuildUI(Host: TGuiSDL3Host);
var
  Sign: TGuiLEDMatrix;
begin
  Sign:=TGuiLEDMatrix.Create;
  Host.Context.Root.Add(Sign);
  Sign.Bounds:=GuiRect(24, 24, 492, 76);
  Sign.Text:='STUDIO 04 ON AIR';
  Sign.AutoScroll:=True;
  GuiApplyTheme(Host.Context.Root, GuiStudioTheme);
end;
```

Forward original SDL events to `Host.ProcessEvent(Event)`. Draw your scene, call
`Host.Render`, then call `SDL_RenderPresent(Renderer)`. The sign draws its own LEDs.
For labels and editors, attach a [font renderer](Docs/DEVELOPER_GUIDE.md#integration-and-ownership).

## Documentation

| I want to… | Start here |
| --- | --- |
| Choose a widget and find its source | [Control index](Docs/CONTROLS.md) · [Gallery](Docs/GALLERY.md) |
| Integrate SDL, manage ownership or load XML | [Developer guide](Docs/DEVELOPER_GUIDE.md) · [XML layouts, Delphi only](Docs/DEVELOPER_GUIDE.md#xml-layouts) |
| Build a desktop application | [Windows and ribbons](Docs/DEVELOPER_GUIDE.md#desktop-windows-and-ribbons) · [Folio source](Examples/04_folio/Folio.App.pas) · [Platform checks](Docs/WINDOWS_DESKTOP_PLAN.md#physical-desktop-checklist) |
| Target another operating system | [Cross-platform implementation plan](Docs/PasSDL3-GUI-Cross-Platform-Guide.md) · [Compiler and runtime results](Docs/PasSDL3-GUI-Cross-Platform-Guide.md#test-evidence) |
| Arrange a workspace | [Docking](Docs/DEVELOPER_GUIDE.md#docking-workspaces) · [Floating tool windows](Docs/DEVELOPER_GUIDE.md#desktop-floating) · [Desktop drops](Docs/DEVELOPER_GUIDE.md#desktop-file-drops) |
| Browse large collections | [Virtual rows and selection](Docs/DEVELOPER_GUIDE.md#shared-selection-and-virtual-rows) · [Data grids](Docs/DEVELOPER_GUIDE.md#data-grid) |
| Build a live editor | [Two-way bindings and undo](Docs/DEVELOPER_GUIDE.md#binding-an-inspector) · [Shared actions](Docs/DEVELOPER_GUIDE.md#actions-and-shortcuts) · [Input capture](Docs/DEVELOPER_GUIDE.md#input-capture) |
| Build a game menu or HUD | [Shop Menu](Examples/02_shop_menu/ShopMenu.dpr) · [Reactor HUD](Examples/03_reactor_hud/ReactorHud.dpr) |
| Build an inspector or dashboard | [Vector and transform editors](Docs/DEVELOPER_GUIDE.md#vectors-and-transforms) · [Plots and histograms](Docs/DEVELOPER_GUIDE.md#plots-and-distributions) · [Status and help](Docs/DEVELOPER_GUIDE.md#rich-tooltips-and-status) |
| Add desktop utility controls | [Standard dialogs](Docs/DEVELOPER_GUIDE.md#standard-dialogs) · [Console and log viewer](Docs/DEVELOPER_GUIDE.md#console-and-log-view) · [Texture viewer](Docs/DEVELOPER_GUIDE.md#texture-viewer) |
| Diagnose a layout or shortcut | [Runtime inspector](Docs/DEVELOPER_GUIDE.md#runtime-developer-tools) · [Render profiling](Docs/DEVELOPER_GUIDE.md#profiling-and-repainting) |
| Change the look of a control | [Styling](Docs/DEVELOPER_GUIDE.md#styling) · [Theme files](Themes/) |
| Extend the framework | [Architecture](Docs/ARCHITECTURE.md) · [Code style](Docs/CODE_STYLE.md) · [Framework roadmap](Docs/FRAMEWORK_ROADMAP.md) · [Control roadmap](Docs/CONTROL_ROADMAP.md) |
| Reproduce a problem | [Test Lab checks and captures](Examples/01_test_lab/README.md#unattended-runs) · [Contributing](CONTRIBUTING.md) |

GitHub Actions checks source style and unit dependencies. Run the native suites locally
with `bash Tests/run-tests.sh Win64`, `bash Tests/run-tests.sh Linux64`
or `bash Tests/run-tests.sh Linux64 delphi`.
The [verification guide](Docs/DEVELOPER_GUIDE.md#verification) describes coverage and hardware checks.

## License

PasSDL3-GUI is [MIT licensed](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md)
for the bindings, Unicode data and other dependencies.
