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
  <a href="Docs/GALLERY.md">Screenshot gallery</a> ·
  <a href="Docs/CONTROLS.md">Control index</a> ·
  <a href="Docs/DEVELOPER_GUIDE.md">Developer guide</a>
</p>

![Studio workspace showing a title beneath two camera previews, a layer inspector and a multitrack timeline](Docs/images/studio-workspace.png)

*Studio theme · A custom layout combining the [composition designer](Examples/01_test_lab/TestLab.Designer.pas) and [timeline](Examples/01_test_lab/TestLab.Timeline.pas). Test Lab presents these as two separate examples.*

PasSDL3-GUI draws a retained control tree into your SDL renderer. Create controls once,
connect their events and let parents manage their children. Your application keeps its
event loop and decides where the UI fits into each frame.

Use the same toolkit for a pause menu, a dockable inspector or a multitrack editor.
[Explore 101 public visual classes](Docs/CONTROLS.md) or try them in **28 interactive
Test Lab sections** with the **Dark**, **Reactor** and **Studio** themes.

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
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

### Linux · Free Pascal 3.2.2

Make `libSDL3` and `libSDL3_ttf` available to the linker and runtime loader.

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64
./Bin/Linux64/TestLab
```

Test Lab opens on **LED matrix**. Type a message, adjust the glow and try scrolling.
For a smaller starting point, build [Basic Window](Examples/00_basic_window/BasicWindow.dpr)
with the same helper. See [build settings and fonts](Docs/DEVELOPER_GUIDE.md#build-and-run)
or the [Test Lab walkthrough](Examples/01_test_lab/README.md).

## Inside Test Lab

| [Browse and filter stills](Docs/DEVELOPER_GUIDE.md#thumbnail-lists) | [Connect typed nodes](Docs/DEVELOPER_GUIDE.md#node-editor) |
| :---: | :---: |
| [![Thumbnail browser with a collection sidebar and preview sizing](Docs/images/test-lab-thumbnails-studio.png)](Docs/images/test-lab-thumbnails-studio.png) | [![Audio routing graph with coloured sockets and curved connections](Docs/images/test-lab-nodes-studio.png)](Docs/images/test-lab-nodes-studio.png) |
| **[Compose a chat message](Docs/DEVELOPER_GUIDE.md#chat-box)** | **[Shape a gradient](Docs/DEVELOPER_GUIDE.md#gradient-editor)** |
| [![Message bubbles, delivery indicators and emoji composer](Docs/images/test-lab-chat-studio.png)](Docs/images/test-lab-chat-studio.png) | [![Colour wheel, XY pad and editable gradient stops](Docs/images/test-lab-grading-studio.png)](Docs/images/test-lab-grading-studio.png) |

[Open the full gallery](Docs/GALLERY.md) · [Floating tool windows](Docs/DEVELOPER_GUIDE.md#desktop-floating) · [Data grids](Docs/DEVELOPER_GUIDE.md#data-grid) · [Audio meters](Docs/DEVELOPER_GUIDE.md#audio-level-meters) · [Themes](Docs/DEVELOPER_GUIDE.md#styling)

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
| Build a game menu or HUD | [Shop Menu](Examples/02_shop_menu/ShopMenu.dpr) · [Reactor HUD](Examples/03_reactor_hud/ReactorHud.dpr) |
| Change the look of a control | [Styling](Docs/DEVELOPER_GUIDE.md#styling) · [Theme files](Themes/) |
| Extend the framework | [Architecture](Docs/ARCHITECTURE.md) · [Code style](Docs/CODE_STYLE.md) · [Roadmap](Docs/CONTROL_ROADMAP.md) |
| Reproduce a problem | [Test Lab checks and captures](Examples/01_test_lab/README.md#unattended-runs) · [Contributing](CONTRIBUTING.md) |

GitHub Actions checks source style and unit dependencies. Run the native suites locally
with `bash Tests/run-tests.sh Win64` or `bash Tests/run-tests.sh Linux64`.
The [verification guide](Docs/DEVELOPER_GUIDE.md#verification) describes coverage and hardware checks.

## License

PasSDL3-GUI is [MIT licensed](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md)
for the bindings, Unicode data and other dependencies.
