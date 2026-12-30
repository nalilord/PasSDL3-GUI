# Developer guide

[Overview](../README.md) · [Control index](CONTROLS.md) · [Gallery](GALLERY.md) · [Test Lab](../Examples/01_test_lab/README.md) · [Architecture](ARCHITECTURE.md)

| Topic | Jump to |
| --- | --- |
| Getting started | [Build](#build-and-run) · [SDL loop and ownership](#integration-and-ownership) · [UI builder](#building-a-dynamic-panel) · [Profiling](#profiling-and-repainting) · [Runtime inspector](#runtime-developer-tools) · [XML layouts](#xml-layouts) · [Verification](#verification) |
| Live tools | [Bindings and undo](#binding-an-inspector) · [Actions and shortcuts](#actions-and-shortcuts) · [Input capture](#input-capture) |
| Presentation | [Themes](#styling) · [Images](#images-and-icons) · [Fonts](#fonts) · [Emoji fallback](#emoji-font-fallback) |
| Desktop | [Application windows and ribbons](#desktop-windows-and-ribbons) · [Folio](../Examples/04_folio/README.md) |
| Workspace | [Layout](#layout-containers) · [Scrolling](#scrolling) · [Tabs](#tabs-and-pages) · [Menus](#menus) · [Toolbars](#icon-toolbars-and-tool-windows) · [Windows](#dialog-windows) · [Desktop floating](#desktop-floating) |
| Input | [Buttons](#buttons-and-switches) · [Sliders](#sliders-and-knobs) · [Text](#text-fields) · [Numbers](#numeric-editor) · [Dates](#calendar-and-date-picker) · [Colours](#colour-picker) |
| Content | [Selection](#shared-selection-and-virtual-rows) · [Lists](#list-boxes) · [Drag and drop](#drag-and-drop-between-controls) · [Combos](#combo-box-selection-and-navigation) · [Grid](#data-grid) · [Files](#file-browser) · [Code](#code-editor) · [Chat](#chat-box) |
| Creative tools | [Inspector](#property-inspector) · [Designer](#composition-designer) · [Timeline](#timeline-and-track-editor) · [Keyframes](#keyframe-editor) · [Curves](#curve-editor) · [Nodes](#node-editor) · [Waveform](#waveform) |
| Instruments | [Indicators](#indicators) · [Vector animation](#vector-animation) · [Meters](#audio-level-meters) · [Segment displays](#segment-displays) · [LED matrix](#led-matrix) |

## Build and run

Start with the [repository setup](../README.md#quick-start) to fetch the binding
submodule and install the native libraries. Delphi Win64, Delphi Linux64 and
FPC Linux64 use SDL3 and SDL3_ttf. The optional [XML loader](#xml-layouts) requires Delphi.

`uses PasSDL3.GUI;` exposes the visual classes, context, public control enums
and geometry, colour and style factories. The [public API test](../Tests/AllPublicApiTests.dpr)
constructs all 129 visual classes through the facade. Import individual units
for services such as themes and font rendering.

### Basic Window

For Delphi Win64 from WSL, set `BDS_VERSION` to your RAD Studio installation
folder if it differs from `23.0`. Use `DCC64` and `DELPHI_LIB_WIN64` for custom paths.

```sh
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Win64
./Bin/Win64/BasicWindow.exe
```

Build the same example on Linux with FPC.

```sh
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Linux64
./Bin/Linux64/BasicWindow
```

`SOURCE_PATHS` defaults to `Source;Lib/SDL3/units`. Compiler and output overrides
are documented in the [build helper](../build-wsl-generic.sh). Font lookup supports common
Windows, Linux, and macOS locations; set `PASSDL3_GUI_FONT` to a font file to
override it. An executable-local `font.ttf` is another fallback.

Set `PASSDL3_GUI_EMOJI_FONT` separately to choose an [emoji face](#emoji-font-fallback).

### Delphi Linux x86-64

Use a Windows-mounted checkout in a **glibc x86-64 WSL** distribution with
Windows interop, Bash, GCC, binutils and Node.js. Install Delphi's Linux64
compiler and release RTL on Windows. The Linux target defaults to RAD Studio
folder `37.0`. Set `BDS_VERSION` or override `DCCLINUX64` (WSL path to
`dcclinux64.exe`) and `DELPHI_LIB_LINUX64` (Windows path to `lib\linux64\release`).

```sh
bash Tools/prepare-delphi-linux-sdk.sh
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Linux64 delphi
./Bin/Linux64-Delphi/BasicWindow
bash Tests/run-tests.sh Linux64 delphi
bash Tests/run-category-import-tests.sh Linux64 delphi
```

If your distribution does not provide SDL3 and SDL3_ttf, use the same
[private build](../Tools/prepare-linux-sdl.sh) as the desktop package.
Install [the Linux dependencies](../.github/workflows/quality.yml) first.
Run the following from the repository root in place of the system setup.

```sh
export PSG_SDL_PREFIX="$PWD/Bin/SDK/SDL"
bash Tools/prepare-linux-sdl.sh "$PSG_SDL_PREFIX"
export LD_LIBRARY_PATH="$PSG_SDL_PREFIX/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export DELPHI_DEFINES=SDL3_PEN_3_4_18
bash Tools/prepare-delphi-linux-sdk.sh
bash Tests/run-tests.sh Linux64 delphi
```

The SDK helper takes both SDL libraries from `PSG_SDL_PREFIX/lib` when
set. The Linux runtime still needs the versioned shared objects on its
library search path or beside the executable.

The SDK helper stages versioned ELF objects under the link names `libc.so`,
`libm.so`, `libdl.so`, `libpthread.so`, `libgcc_s.so`, `libSDL3.so` and
`libSDL3_ttf.so` in a new `Bin/SDK/Linux64` directory. This avoids GNU
linker scripts with absolute Linux paths. To use an existing target SDK,
set `DELPHI_LINUX_SDK` to a Windows-accessible library directory with these
names. The build passes the release RTL and this directory to the linker.
Keep the SDK out of the installation. Refresh it in a new directory when
changing the target libraries.

Use the system runtime packages on the destination. The tested Gentoo WSL2
environment used glibc 2.43, SDL 3.4.20 and SDL3_ttf 3.2.2. Its TTF package
also loads FreeType, HarfBuzz and PlutoSVG. The oldest tested combination
was Ubuntu 24.04 with glibc 2.39, SDL 3.4.4 and SDL3_ttf 3.2.2 linked to
FreeType and HarfBuzz. Install the ICU runtime as well. Delphi loads ICU
dynamically, so a clean `ldd` report alone can miss this dependency.
The Ubuntu run used `libicu74` and Gentoo used `libicui18n.so.78` with
its matching common and data libraries.
For current Linux packages use SDL 3.4.20. It also supports basic text
input on the tested Weston compositor without `zwp_text_input_v3`.
[Field notes packaging](../Examples/06_portable/README.md#package-field-notes)
uses a private SDL prefix and checks an extracted installation.
Check the actual package dependencies on each distribution.

```sh
readelf -h Bin/Linux64-Delphi/BasicWindow
readelf -d Bin/Linux64-Delphi/BasicWindow
ldd Bin/Linux64-Delphi/BasicWindow
```

Confirm x86-64, a relative `$ORIGIN` run path and no unresolved libraries.
Install a licensed font or ship one with its notices. The optional emoji
checks need a face with the controller symbols.

The Delphi runner exercises the shared tests plus XML and generated forms.
By default it builds the **Win64** designer in a separate directory and
generates the inputs with its self-test. Provide `Bin/Win64/SDL3.dll` and
`Bin/Win64/SDL3_ttf.dll` for that step. Alternatively set `PSG_DESIGNER_FIXTURES`
to a previous Win64 run's directory containing `GeneratedForm.pas`,
`GeneratedForm.xml.res`, `GeneratedEvents.pas` and `GeneratedEvents.xml`.
Missing fixtures fail the run. Only the generated forms run on Linux.
The Win64 fixture build ignores Linux compiler defines. Use
`PSG_DESIGNER_DEFINES` if its Windows runtime needs separate defines.

For the build helper use the third argument or `PSG_COMPILER` to select
`fpc` or `delphi`. Test runners take the compiler as the second argument.
Windows defaults to Delphi. Linux defaults to FPC. The default executable
directories remain `Bin/Win64` and `Bin/Linux64`. Delphi Linux uses
`Bin/Linux64-Delphi`. Use `LinuxARM64` only with an AArch64 Linux FPC.
Tests use the same structure under `Bin/Tests` or `OUTPUT_ROOT`. Delphi
Linux suites start with fresh units and reuse them within that run.
Set `DCC_REUSE_UNITS=0` for full recompilation of each program.

Run these checks after building the suite. The first uses bubblewrap and
user namespaces. For the other two, connect to the requested display first.
The [session runner](../Tests/run-linux-session.sh) stages its executables
and assets outside the checkout. Use `fpc` for the Free Pascal build.

```sh
OUTPUT_ROOT=Bin/Tests bash Tests/check-portable-linux.sh Linux64 delphi
bash Tests/run-linux-session.sh wayland Linux64 delphi
bash Tests/run-linux-session.sh x11 Linux64 delphi
```

### Test Lab and other examples

For a comprehensive interactive gallery, build
[`Examples/01_test_lab/TestLab.dpr`](../Examples/01_test_lab/TestLab.dpr).
The [Test Lab guide](../Examples/01_test_lab/README.md) describes its 33 sections, manual checklists, automated scenarios, screenshots, and reports.

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

The other examples are `Examples/02_shop_menu/ShopMenu.dpr` and
`Examples/03_reactor_hud/ReactorHud.dpr`. Pass `-smoke-test` to render one frame
and shut down. This exercises initialization, layout, rendering, and cleanup.

## Integration and ownership

On Linux x86-64, some Mesa drivers perform floating-point operations during
context creation that trigger Free Pascal's arithmetic traps. The optional
[PasSDL3.GUI.Video.SDL3](../Source/PasSDL3.GUI.Video.SDL3.pas) helpers
`GuiCreateSDLRenderer`, `GuiCreateSDLWindowAndRenderer` and
`GuiGetSDLWindowSurface` use the corresponding SDL signatures. They preserve
ownership, return values and SDL error reporting. They restore the caller's
floating-point environment even on failure. Owned PSG windows and desktop
palettes already use these helpers.

Given a live SDL renderer, create a host with `TGuiSDL3Host.Create(Renderer)`.
Add the controls to `Host.Context.Root`. For an existing context use
`TGuiSDL3Host.Create(Renderer, Context)`. In either case, create the tree once.

Derive custom widgets from `TGuiControl` or group their children in a
`TGuiContainer`. The context creates a `TGuiLayerControl` per rendering layer.
`Root` is the world layer. Use `Context.Layers[glkDialog]` for windows drawn
above that content.

For text, import `PasSDL3.GUI.Fonts` and `PasSDL3.GUI.Fonts.SDLTTF`. Keep the
font renderer alive until the host is finished. This example assumes that
`Renderer` belongs to the calling application.

```pascal
procedure RunUI(Renderer: PSDL_Renderer);
var
  Host: TGuiSDL3Host;
  FontRenderer: TGuiSDLTTFFontRenderer;
  Event: TSDL_Event;
  Button: TGuiButton;
begin
  FontRenderer:=TGuiSDLTTFFontRenderer.Create(GuiDefaultFontFile, 16);
  try
    Host:=TGuiSDL3Host.Create(Renderer);
    try
      Host.FontRenderer:=FontRenderer;
      Button:=TGuiButton.Create;
      Host.Context.Root.Add(Button);
      Button.Bounds:=GuiRect(16, 16, 180, 36);
      Button.Caption:='Preview';
      GuiApplyTheme(Host.Context.Root, GuiStudioTheme);
      while True do
      begin
        while SDL_PollEvent(@Event) do
        begin
          if TSDL_EventType(Event.type_) = SDL_EVENT_QUIT then
            Exit;
          Host.ProcessEvent(Event);
        end;
        SDL_SetRenderDrawColor(Renderer, 32, 33, 36, 255);
        SDL_RenderClear(Renderer);
        Host.Render;
        SDL_RenderPresent(Renderer);
      end;
    finally
      Host.Free;
    end;
  finally
    FontRenderer.Free;
  end;
end;
```

Include `SDL3`, `PasSDL3.GUI` and `PasSDL3.GUI.Theme` alongside the font units.
The button demonstrates painting and focus. See [Basic Window](../Examples/00_basic_window/BasicWindow.dpr)
for click handlers, window creation and shutdown.

Forward SDL events to
`Host.ProcessEvent`, then call `Host.Render` between your scene rendering and
`SDL_RenderPresent`. `ProcessEvent` returns whether the translated GUI event was
handled. The host does not clear or present your renderer.

The host converts window input into rendering coordinates, processes resize and
focus-loss events, and opens/closes connected gamepads. Give it original SDL
events, not coordinates already converted by your application. Call `Host.Resize`
with GUI-coordinate dimensions if you change render scale, viewport, or logical
presentation independently of window resize events.

The host manages SDL text-input activation for focused writable edits/memos.
Set `Host.ManageTextInput := False` if your application manages text input itself.
Include `PasSDL3.GUI.Clipboard.SDL3` to register the OS clipboard provider.

- `Parent.Add(Child)` transfers ownership to that parent. `Remove` detaches
  without freeing; `Clear` frees children. Freeing an attached child detaches it.
- Detaching a subtree clears its context's focus, hover, capture, and modal
  references. Detachment does not invoke application focus callbacks.
- A host owns the context only when it created that context itself.
- Font renderers, font collections, image textures, and the SDL renderer remain
  caller-owned. Release cached fonts/collections before destroying the SDL
  renderer. Call `Font.ClearCache` before destroying a renderer while retaining
  the font object, or after modifying its native `Font` handle.
- Controls keep local bounds relative to their parent. Assigning layout properties
  is detected before layout/input/painting. For a nested update such as changing
  only `Bounds.Width`, copy the record, modify it, and assign `Bounds` back; see
  the [public-field migration](ARCHITECTURE.md#public-field-migration).

### Suspension and renderer recovery

Forward lifecycle events through the same `ProcessEvent` call as input.
A host pauses on the first background event. It cancels input, retains a
weak reference to the focused control and resumes on
`SDL_EVENT_DID_ENTER_FOREGROUND`. Read `Host.TakeFrameElapsedMS` once per
frame if you own animation timing. The first call after resume returns zero.
While `Suspended`, continue processing events. While `ReadyToRender` is false,
skip drawing and presentation. Exit on `Terminating`.

Use `Host.OnLifecycle` to handle the application's resources. PSG owns
its uploads and releases text caches. The application owns external textures.
[Field notes](../Examples/06_portable/Portable.App.pas) shows how to keep
edits alive while rebuilding a texture atlas.

| Notification | Application action |
| --- | --- |
| `gslSuspend`, `gslTerminate` | Flush pending edits. Also save incrementally in case the OS never sends a quit event. |
| `gslResume` | Recheck visibility and scale. Focus can return if the old control is still attached. |
| `gslLowMemory` | Release optional assets. Reload on demand. |
| `gslTargetsReset` | Draw the contents of render targets again. |
| `gslDeviceReset` | Rebuild textures against the existing renderer. |
| `gslDeviceLost` | Release application textures. On the active thread, call `App.RecoverRenderer` for an owned window. For `Attach`, the game supplies a replacement on the same SDL window to `App.RecoverRenderer(NewRenderer)`. |
| `gslRendererAttached` | Rebind external resources to the new renderer. |

A plain host accepts a replacement with `Host.ReattachRenderer`. Never
destroy a game-owned renderer from PSG. Wait for the foreground if loss
happens during suspension. [LifecycleTests](../Tests/LifecycleTests.dpr)
covers ownership, keyboard dismissal and recovery.

Both `RespectTextInputDismissal` and `RestoreTextInputFocus` default to SDL's
screen keyboard capability. The first clears edit focus when the OS ends text
input. The second restores an active editor after a transient window focus
loss, for example during rotation. A dismissed keyboard stays closed until
the next focus request. Set `ManageTextInput` to false if a game manages the
keyboard itself. For hosts using SDL's callback entry points, see the
[callback contract](../Examples/06_portable/Native.md#callback-contract).

### Portable shortcuts

Use `gemPrimary` for a standard action such as
`Save.SetShortcut(Ord('S'), [gemPrimary])`. It maps to Command on Apple
platforms and Ctrl elsewhere. Menus and hotkey editors display the matching
name. Use `gemCtrl` or `gemMeta` when the physical modifier matters.
XML accepts `Primary+S`, `Ctrl+S`, `Cmd+S` and `Meta+S`.

## Building a dynamic panel

Use the optional [TGuiBuilder](../Source/PasSDL3.GUI.Builder.pas) from `PasSDL3.GUI` or `PasSDL3.GUI.Builder` to refresh a set of direct children. Create `UI:=TGuiBuilder.Create(Panel)` once per panel. Keep it between updates. The parent owns the controls. Freeing the builder only releases its bookkeeping.

```pascal
UI.BeginUpdate;
try
  UI.Text('title', 'Layer', GuiRect(8, 8, 240, 24));
  UI.Edit('name', 'Untitled', GuiRect(8, 36, 240, 30));
  UI.CheckBox('visible', 'Visible', True, GuiRect(8, 74, 240, 30));
  if ShowOpacity then
    UI.Slider('alpha', 0, 1, 1, GuiRect(8, 112, 240, 30));
  UI.Button('apply', 'Apply', GuiRect(8, 150, 100, 30), ApplyClicked);
except
  UI.CancelUpdate;
  raise;
end;
UI.EndUpdate;
GuiApplyTheme(Panel, GuiStudioTheme);
```

- Keys are case-sensitive within the builder. Keep each key stable when translating captions or reordering controls. Duplicate keys, empty keys or changing a live key's control class raise `EArgumentException`.
- `Item(Key, ControlClass, Bounds)` handles other control types. Each call returns the actual retained control. `Find(Key)` returns it as `TGuiControl` or returns `nil` after removal or reparenting.
- Captions, bounds and callback slots refresh on each update. Initial text, checkbox state and slider values apply once. Slider range changes clamp silently. Keep the event receiver alive for as long as its handlers are assigned.
- `EndUpdate` frees omitted managed children and puts the remaining controls in declaration order after unmanaged siblings. `CancelUpdate` removes new controls and keeps omitted ones. Changes already made to existing properties stay in place. Finish updates outside input dispatch that could remove the sender.
- A `TGuiControlRef` is a non-owning reference for the UI thread. Its `Control` becomes `nil` when the target is destroyed. Free the reference itself when finished. Builders use these references to tolerate external deletion and parent teardown.

In **Test Lab → Lifetime & stress**, choose **Refresh panel**, edit the draft and toggle the checkbox. Change the count and refresh again. Only the missing or additional slots change identity.

## Binding an inspector

[The Transform example](../Examples/01_test_lab/TestLab.Transform.pas) keeps one `TGuiPropertyModel` per layer and one `TGuiBindings` instance for the visible inspector. Create both on the UI thread, retain them between frames and free them when finished. The parent still owns every editor.

```pascal
Layer:=TGuiPropertyModel.Create;
Layer.AddText('name', 'Name', 'Title');
Layer.AddNumber('x', 'Position X', 0, -500, 500, 1).Suffix:=' px';
Layer.AddNumber('y', 'Position Y', 0, -500, 500, 1).Suffix:=' px';
Opacity:=Layer.AddNumber('opacity', 'Opacity', 90, 0, 100, 1);
Opacity.Increment:=0.5;
Opacity.Suffix:='%';
Opacity.Hint:='Enter a percentage or drag the slider';
Layer.AddBoolean('visible', 'Visible', True);
Layer.AddColor('fill', 'Fill', GuiColor(31, 126, 181));
Layer.AddChoice('shape', 'Shape', ['Card', 'Pill'], 0);
Layer.AddText('id', 'Layer ID', 'Layer 1').ReadOnly:=True;

View:=TGuiBindings.Create(Layer);
View.BuildForm(Inspector, 'Transform');
View.Bind('opacity', Slider);
```

Here `Opacity` is a `TGuiProperty`. Supply an existing `TGuiPropertyInspector` and `TGuiSlider` and apply the theme after building the tree. `BuildForm` appends one section in definition order with labels, help, formatting and reset buttons. Use `Bind` alone to connect existing controls, including Delphi XML layouts. For example, `View.Bind('x', Inspector.FindEditor('x'))` connects an editor loaded from XML. Keep model creation, validation and command handlers in Pascal.

| Descriptor | Editors | Typed value |
| --- | --- | --- |
| `AddText` | `TGuiEdit`, `TGuiMemo` | `Value.Text`, `FromText` |
| `AddNumber` | `TGuiNumericEdit`, `TGuiSlider` | `Value.Number`, `FromNumber` |
| `AddBoolean` | `TGuiToggleSwitch`, `TGuiCheckBox` | `Value.Checked`, `FromBoolean` |
| `AddColor` | `TGuiColorPicker` | `Value.Color`, `FromColor` |
| `AddChoice` | Single-select `TGuiSegmentedButton` with matching enabled options | `Value.Index`, `FromIndex` (zero-based) |

- **Read and write.** Set `Layer['opacity'].Value:=TGuiPropertyValue.FromNumber(60)` to refresh both editors. Model writes validate and notify `Layer.OnChange` once per changed property. They skip editor change handlers and history. Normal editor events still run for user edits. Render from model values, since a text field can hold an unfinished draft.
- **Validation.** `TrySetValue(NewValue, ErrorText)` returns false for an incompatible type, non-finite or out-of-range number, invalid choice or rejected validator. Direct assignment raises `EArgumentException` on failure. Set `OnValidate` to a method with signature `function(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean`. Keep validation free of side effects. Read-only descriptors disable editing and reset while accepting application writes.
- **Drafts.** Enter or blur commits a single-line text edit. Enter in a memo inserts a newline. Commit a hex colour with Enter before leaving the field. `View.Commit` checks pending edits in binding order and returns false on failure or active composition. Earlier commits remain applied. Display `View.LastError` for invalid input. Escape cancels the current draft or drag. `View.Cancel` and `View.Refresh` discard pending edits and reload values. `Layer.CancelEdit` does this for all its views.
- **Selection and lifetime.** Set `View.Model:=OtherLayer` to validate the existing editor types and keys, cancel pending changes and reload in place. A failed schema check leaves the current model attached. Removing the model disables its linked editors until another model is assigned. `View.Unbind(Editor)` releases one association. An editor can have one value link. Many editors may share a property. A destroyed editor is skipped. Removing an editor during a drag seals the preview into one undo step.
- **Undo.** Each model owns a [history](../Source/PasSDL3.GUI.History.pas). A live drag previews every change and records one operation at release. `Layer.History.Undo` and `Redo` first cancel any live drag. Use `CanUndo`, `CanRedo`, `UndoCaption` and `RedoCaption` when updating commands. Draft typing uses the editor's undo stack. After commit, Ctrl+Z and Ctrl+Y or Ctrl+Shift+Z use model history. Existing timeline and designer key handlers retain their own histories.
- **Custom operations.** Subclass `TGuiUndoCommand`, implement `Undo` and `Redo`, and override `Available` for targets that can disappear. `History.RecordApplied(Command)` takes ownership of an already applied operation. Replay suppresses recording. A new edit discards redo. The default `Limit` is 128 and zero disables storage. Call `Clear` when loading a different document into an existing model.

See [binding tests](../Tests/BindingTests.dpr) for cancellation, failed validation, model removal and history replay.

## Actions and shortcuts

A [TGuiAction](../Source/PasSDL3.GUI.Actions.pas) shares state and execution. Keep the action alive for as long as it should be available. The application owns it. A button or menu item uses its action in place of its own click callback.

```pascal
Grid:=TGuiAction.Create('view.grid', 'Show grid', GridChanged);
Grid.SetShortcut(Ord('G'), [gemCtrl]);
Grid.AutoCheck:=True;
Button.Action:=Grid;
Toolbar.AddTool('Grid', gtgGrid).Action:=Grid;
Menu.AddMenu('View').Add('Grid').Action:=Grid;
Palette.AddAction(Grid, 'view guides');
Host.Context.Shortcuts.RegisterAction(Grid, Workspace);
```

`GridChanged(Sender: TObject)` receives the action after the automatic toggle. It is optional when paint code reads `Grid.Checked` directly. Changes to `Caption`, `Icon`, `Enabled`, `Checked` and the shortcut reach linked controls. An icon tool shows its caption and shortcut in the hint. The palette uses the stable ID and optional search keywords. Freeing the action disconnects its consumers. The caller retains ownership of icon textures.

- Omit the scope from `RegisterAction` for an application shortcut. Supply a control to cover it and its focused descendants. Use `UnregisterAction` with the same scope to remove the registration. Opening a menu or recording a hotkey shields other shortcuts.
- Focused editors get first use of ordinary editing keys. Alt mnemonics and F10 retain menu navigation. Unhandled shortcuts search from focus towards the root, newest registration first at each level, then the application. Disabled actions are skipped. Repeat is consumed without another execution unless `AllowRepeat` is true.
- Modals stop lookup at their boundary. Detached SDL peers also consult the owner router for actions scoped to the moved controls and eligible application actions. [Routing tests](../Tests/ActionTests.dpr) exercise conflicts and all four command surfaces.

## Input capture

Always forward the SDL event to `Host.ProcessEvent`. Its return value describes that event. The following queries describe ongoing input ownership, which is useful when the application polls input for camera motion or game controls.

| Query | When it returns true |
| --- | --- |
| `Host.WantsMouse(Window)` | A GUI control is hovered, a drag or capture is active, or a modal or focused popup owns pointer input |
| `Host.WantsKeyboard(Window)` | A control can receive focused input or a modal owns the window |
| `Host.WantsTextInput(Window)` | The focused control requests text, including editable fields and combo type-ahead |

Omit `Window` for the main host. Use the event's SDL window for detached tools. `Host.ContextForWindow(Window)` returns a borrowed context or `nil` for an unknown peer. Query it again after redocking. The same three queries are available directly on `TGuiContext`. Always forward release and focus-loss events so captures can end.

## Runtime developer tools

The inspector is optional. Import [PasSDL3.GUI.DevTools](../Source/PasSDL3.GUI.DevTools.pas)
in a development build and create one `TGuiDevTools` per host context. The
ordinary facades leave all three developer tool units out. Use an application
build symbol such as `GUI_INSPECTOR` around your imports, fields and setup
if you maintain separate development and shipping builds.

```pascal
Tools:=TGuiDevTools.Create(Host.Context);
Tools.RefreshTree;
Tools.Picking:=True;
Host.Profiling:=True;
```

Continue forwarding events and rendering through the host. A left click
selects a control without activating it. Escape cancels the pick. The visual
picker can find noninteractive labels, including those inside a clipped
container. It follows modal and popup routing. For an explicit point, call
`Tools.Pick(Context, GuiPoint(X, Y))` in that window's logical coordinates.
`RefreshTree` includes the main layers and every detached context. Pass a root
and `True` for a visible subtree. Display `Tree` as a list and pass a row index
to `Choose`. The row can become stale, so check the Boolean result and refresh
after changing the hierarchy. `Selected` returns a borrowed live control or
`nil`. Read it again after callbacks, closing windows or removing controls.

Use the same [views as Test Lab](../Examples/01_test_lab/TestLab.DevTools.pas)
with a caller-owned string list.

| Query | What to look for |
| --- | --- |
| `Tools.Describe(Lines)` | Local and absolute bounds, padding, margins, clipping, anchors, theme role, style class, font name, colours and geometry. `Inspect` returns the rectangles directly. |
| `Tools.Events` | Up to 256 recent dispatches, including control handling, shortcut routing and menu handling. Filter with `EventFilter`, `TargetFilter` (class name substring) and `HandledOnly`. Clear with `Events.Clear`. |
| `Tools.DescribeFocus(Lines)` | Focus, hover, press, capture, open popups and modal owner for every context. |
| `Tools.DescribeFrame(Host.FrameStats, Lines)` | CPU phases, draw submissions, cache usage, resource estimates and the selected control's own paint work. Read after `Host.Render`. `PaintSamples` lists all sampled control faces in paint order. |

The outline shows margins in orange, bounds in red, content in green, visible
paint in blue and anchors in yellow. The blue tint marks the rectangular input
area. Coincident edges overlap. These are geometry estimates including ancestor
clips and scroll viewports. Overlapping siblings and custom hit shapes can
change which control receives a point. Use `Context.HitTest` to check a point
after layout. Turn off `Outline` to see the unmarked result.

The event trace keeps class names, event kinds, routing stages, handled flags
and Ctrl shortcuts. It omits captions, text input, composition payloads and
ordinary typed keys. Hierarchy and profiling views include application-defined
control names, so keep private content out of names.

Per-control CPU timing covers `PaintSelf` via `PaintFace`. Child traversal,
overlays and custom drawing outside that call are excluded. Observer overhead
affects total frame time. While attached, the inspector wakes on-demand desktop
windows to keep overlays current. Free the tools and restore your previous
`Host.Profiling` setting before benchmarking. No renderer or control is owned by
the observer. Use the UI thread for inspection and shutdown.

### Theme preview and resources

Import [PasSDL3.GUI.DevTools.Theme](../Source/PasSDL3.GUI.DevTools.Theme.pas)
and `PasSDL3.GUI.Theme` for a live preview. Give the designer a dedicated panel
containing representative controls. It applies the theme recursively, including
padding and other layout metrics. The preview target is borrowed. To preview
a complete preset, call `Designer.Edit(GuiReactorTheme)`.

```pascal
Designer:=TGuiThemeDesigner.Create(PreviewPanel, GuiStudioTheme);
try
  Draft:=Designer.Current;
  Draft.Text:=GuiColor(115, 214, 196);
  Designer.Edit(Draft, 'Text colour');
  Designer.Comparing:=True;
  Designer.Comparing:=False;
  Designer.History.Undo;
  Designer.History.Redo;
  Designer.Save(ThemePath);
  Designer.Revert;
  Designer.Load(ThemePath);
finally
  Designer.Free;
end;
```

`Comparing` temporarily displays the original preset and keeps the draft intact.
`Revert` is undoable. `Save` writes the draft in the framework's existing INI
format. `Load` uses current values for missing settings. The last applied theme
remains on the preview when you free the designer.

For a one-time list of atlas regions, texture groups, font roles and cache usage,
import [PasSDL3.GUI.DevTools.Resources](../Source/PasSDL3.GUI.DevTools.Resources.pas)
and call `GuiDescribeResources(Catalog, Host.Canvas.Fonts, Host.FontRenderer, Lines)`.
The call reads metadata from live caller-owned objects. Texture numbers are local
to that snapshot. The returned strings hold no renderer or texture handles.

## Profiling and repainting

Enable `Host.Profiling` to sample each `Host.Render`. Read the host-owned `TGuiFrameStats` before the next profiled render. Turning profiling off leaves the last sample available. [Test Lab](../Examples/01_test_lab/README.md) enables it on **Lifetime & stress**.

```pascal
Host.Profiling:=True;
Host.Render;
Stats:=Host.FrameStats;
FrameMs:=Stats.TimeNS[grpFrame] / 1000000.0;
```

| Measurement | Scope |
| --- | --- |
| `TimeNS` | Inclusive CPU nanoseconds. `grpFrame` covers host work including desktop windows. `grpLayout` includes checking for changes. `grpPaint` includes `grpRaster` for text and `grpSubmit` for SDL drawing and texture upload calls. `grpTransfer` covers desktop readback through window update. Phases overlap. GPU completion and the application's present are outside these timings. |
| `Primitives`, `Batches` | Canvas drawing operations and SDL draw submissions. For example, four border rectangles form one batch. Custom raw SDL calls bypass these counters. |
| `CacheHits`, `CacheMisses`, `Evictions`, `Uploads`, `Readbacks` | Text reuse, creation, eviction, texture uploads and detached-window pixel reads for this frame. |
| `ControlCount`, `LayoutPasses`, `DesktopCount`, `TextTextures` | Controls including layer roots and hidden children, layers arranged, visible peers and cached textures across distinct installed fonts. Profiling adds a tree walk and timer calls. |
| `TextureBytes`, `SurfaceBytes`, `TransientBytes`, `PeakBytes` | Estimated installed text and desktop target pixels, desktop window surfaces, largest temporary text or readback surface, and the high-water estimate across profiled frames. Application textures, driver allocations and other process memory are excluded. |

### Choosing a redraw policy

Keep `Host.Render` for game scenes, scrolling, animation and caret changes. The host checks visible layout state, paints in order and leaves presentation to you. Completely clipped text avoids rasterization. Accelerated SDL canvases submit compatible rounded spans together within one shape. Software and custom canvas subclasses retain individual fills.

For a **persistent render-target texture**, first paint a full frame. When something changes, restore its underlying background and call `Host.RenderRegion(GuiRect(X, Y, W, H))` with integer logical bounds covering both old and new ink, including shadows and overlays. Include animated areas and changes from input or timers. This intersects the current clip, runs layout and paint callbacks in order and restores the clip. Custom draw code must respect the clip. Use a full repaint after replacing or resizing the target, changing the theme, or whenever damage is unknown. A window backbuffer always gets the full render path. Detached windows have independent redraw policies.

Detached dialogs and tool windows update continuously by default. For a static palette set `Dialog.DesktopOnDemand:=True` (Delphi XML accepts `<dialog desktopOnDemand="true"/>`). A successful frame can be reused while idle. Window events, size and layout changes, hover, pressed or captured controls and focused text editors keep presentation responsive. Call `Dialog.InvalidateDesktop` after programmatic content, styling, focus or borrowed-texture changes. Leave continuous updates enabled for meters and animations. Redocking resumes the normal parent render path.

### Reproducing the benchmark

Build [RenderBench](../Tests/RenderBench.dpr) using the same SDL libraries and search paths as the examples. From the repository root on Linux or WSL with the reference font installed, run

```sh
FPC_EXTRA_ARGS=-O2 bash build-wsl-generic.sh Tests/RenderBench.dpr Linux64
SDL_VIDEODRIVER=dummy PASSDL3_GUI_FONT=/usr/share/fonts/liberation-fonts/LiberationSans-Regular.ttf Bin/Linux64/RenderBench
```

For Delphi use `bash build-wsl-generic.sh Tests/RenderBench.dpr Win64` and run `Bin/Win64/RenderBench.exe -auto -no-desktop` with SDL DLLs beside it. The default renderer is software. `-auto` lets SDL choose. `-no-desktop` suppresses separate palette windows. `-quick` takes 30 samples after five warm-up frames. `-profile` adds instrumented last-frame counts and timings. Use unprofiled runs for comparisons.

The default CSV pools three runs of 300 frames, each after 60 warm-up frames with fresh controls and a fresh font. Timings cover clear, workload updates, rendering and SDL flush. Event pumping and main-window present are outside the timer. Counters exclude warm-up. Byte columns show the largest cache peak and largest end-of-run text pixel estimate across runs. See the [roadmap measurements](FRAMEWORK_ROADMAP.md#rendering-measurements) for examples.

## XML layouts

Delphi applications can import [PasSDL3.GUI.Loader.XML](../Source/PasSDL3.GUI.Loader.XML.pas)
and build a subtree with `LoadFromString` or `LoadFromFile`. FPC applications
can construct the same controls directly in Pascal.

In a standalone Delphi program, add [PasSDL3.GUI.Loader.DOM](../Source/PasSDL3.GUI.Loader.DOM.pas)
to the program's `uses` clause. It initializes and balances Windows COM or
selects OmniXML on Linux. An application that manages its own DOM can keep
its existing startup. The loader and facade leave this choice to the host.

```pascal
procedure LoadSign(Host: TGuiSDL3Host);
var
  Loader: TGuiXmlLoader;
begin
  Loader:=TGuiXmlLoader.Create;
  try
    Loader.LoadFromString(
      '<ledmatrix x="24" y="24" width="492" height="76" ' +
      'text="STUDIO 04 ON AIR" autoScroll="true"/>', Host.Context.Root);
  finally
    Loader.Free;
  end;
end;
```

Supply a parent to transfer ownership or retain and free the returned root
yourself. Use `OnControlCreated` to wire handlers after attributes and parent
assignment, before the loader descends into child nodes. A load failure frees
the partially built tree. Apply your theme after loading.

Draw layouts in the [Form Designer](../Tools/FormDesigner/README.md)
instead of writing them by hand. It saves files for `LoadFromFile`.

Every public property that can be written is an attribute, spelled like the property. Members of
`Style` take a prefix, as in `style.cornerRadius="9"`. Values set this way outlast `GuiApplyTheme`.

`bevel="raised"` gives any control with a border shaded edges instead. `lowered`, `etched` and `ridge` work too,
and `bevelWidth` sets their thickness. The edges are square: combine them with `style.cornerRadius="0"`.

| Value | Write |
| --- | --- |
| Number | `10.5`, with a decimal point under every regional setting |
| Choice | The name without its prefix: `texthorizontalalign="center"` |
| Set | Names with commas: `anchors="left,top,right"`, or `none` |
| Margin, padding | `8` for all sides, or `left,top,right,bottom` |
| Point, size | `x,y` |
| Color | `#RRGGBB`, `#RRGGBBAA`, or `auto` to keep the theme color |
| List | `items="One|Two|Three"`. Write `\|` for a bar inside an entry. |
| Date | `2026-03-04` |
| Image | A name for `OnResolveImage`, `#RRGGBB`, two colors for a gradient, or `frame.png; 8` to stretch around 8 pixel edges |
| Another control | Its `name`. It may come later in the file. |
| Action | An ID for `OnResolveAction` |
| Event | `onClick="SaveClicked"`, a public method of the loader's `EventTarget` |

Fields of the `EventTarget` receive the control with the same name: `FSaveButton: TGuiButton` or `SaveButton`
gets the button called `SaveButton`. `TGuiXmlForm` in `PasSDL3.GUI.Loader.Form` sets this up. Derive your form
class from it and call `Load`, which takes the form from the program's resources or from the XML file with the unit's name. The [Form Designer](../Tools/FormDesigner/README.md#events-and-the-pascal-unit)
writes such classes.

`splitHost="Tools" splitEdge="bottom"` puts a `<toolwindow>` below the one called `Tools`. That one needs
`align="left"` or `"right"` and `dockedTitleBar="true"`. A `<toolwindow>` with `x` or `y` floats there with its `width` and `height`. `align="left"` or another edge docks it,
with `width` or `height` as its thickness.

Content is written as child elements:

| Parent | Children |
| --- | --- |
| `pagecontrol` | `<page caption="General">` with controls. `selectedIndex` picks the visible one. |
| `titlebar` | Controls with `align="left"`, `right` or `client`. Set `icon` for the logo. |
| `treeview` | `<node caption="Branch">`, nested to any depth |
| `listview`, `datagrid` | `<column caption width>` and `<row c0="" c1="">` |
| `menubar` | `<menu caption>` with `<menuitem caption shortcut="Ctrl+S" action>`. `popupmenu` takes the items directly. |
| `icontoolbar` | `<tool caption glyph group>` |
| `nodeeditor` | `<graphnode id caption x y>` with `<input>` and `<output>`, then `<link from to>` |
| `curveeditor`, `scope`, `waveform` | `<point>`, `<marker>`, `<marker>` |
| `tagedit`, `logview` | `<tag text color>`, `<entry level text>` |
| `vectoranimation` | `<polygon points color>` and `<light>` |

`TGuiXmlLoader.ElementNames` lists every element and `TGuiXmlProperties.List` in
[PasSDL3.GUI.Loader.Properties](../Source/PasSDL3.GUI.Loader.Properties.pas) the properties of a class.
[The property test](../Tests/LayoutPropertyTests.dpr) loads and checks each of them.

## List row sizing

To build an expandable `TGuiTreeView`, insert the parent with
`AddNode('Branch')` and its child with `AddNode('Leaf', 1)`. The second
argument specifies depth. Read `SelectedIndex` in `OnSelect`.

Use `TGuiItemTemplate` for a single composed row with `Title`, `Subtitle`,
`DetailText` and `Icon`. Set `ShowSwatch` and `SwatchColor` to add a colour
sample, or `Selected` to draw the highlighted state.

List-based controls (`TGuiListBox`, `TGuiRadioGroup`, `TGuiCheckListBox`, and
`TGuiSwitchListBox`) reject nonfinite `ItemHeight` values and clamp finite values
below one to one GUI unit. Changing row height immediately reconciles scrolling
and reveals the selection without emitting a selection-change notification.

## Vector animation

Try [Vector animation in Test Lab](../Examples/01_test_lab/TestLab.VectorAnimation.pas).
The sample builds three tiles from nine polygons. Pause on a frame and
adjust the size to inspect the edges, then play the repeating light sweep.

`TGuiVectorAnimation` paints a transparent, non-interactive illustration.
Add it to a control tree or draw it directly on a canvas during startup.
Use `ViewBox` to define the artwork coordinates. The control fits and
centers that box inside its padded bounds. Include room for motion in the
view box. The illustration clips at its edges.

```pascal
Mark:=TGuiVectorAnimation.Create;
Context.Root.Add(Mark);
Mark.Bounds:=GuiRect(16, 16, 160, 160);
Mark.ViewBox:=GuiRect(0, 0, 100, 100);
Layer:=Mark.AddPolygon([GuiPoint(22, 72), GuiPoint(54, 28),
  GuiPoint(78, 28), GuiPoint(46, 72)], GuiColor(102, 229, 206));
Layer.EndColor:=GuiColor(85, 130, 255);
Layer.EnterFrom(GuiPoint(-18, 22), 0, 420, 0, 0.03);
Mark.LoopStart:=500;
Mark.LoopDuration:=1800;
Mark.AddLightPass(0, 900, GuiPoint(15, 85), GuiPoint(85, 15),
  GuiPoint(1, -1), 10, 28, 0.8, GuiColor(92, 178, 255, 64), True);
```

Declare `Mark` as `TGuiVectorAnimation` and `Layer` as `TGuiVectorLayer`.
The control owns its layers and draws them in insertion order. Each polygon
takes 3–64 convex vertices in perimeter order. Use the same `Color` and
`EndColor` for a solid fill. Different colors give a diagonal gradient.
`EnterFrom` takes the initial offset, delay and duration in milliseconds,
then the initial opacity and overshoot fraction. Both fractions use 0–1.

`AddLightPass` takes a start time and duration in milliseconds, two positions
for the moving center, a nonzero vector perpendicular to the highlight band,
the band's half-width, glow radius, strength, glow color and a repeat flag.
The band brightens the polygons. The glow uses the supplied alpha behind them.
Repeating passes start relative to `LoopStart` and wrap every `LoopDuration`
milliseconds. A zero period disables repeating passes. The entrance plays once.

Playback starts on the first paint. Set `Playing` to pause or resume,
assign `Position` to seek in milliseconds, or call `Restart` to replay.
Keep rendering frames while the animation is visible. `PaintAt(Canvas, Bounds, TimeMS)`
renders an explicit time independently of playback, useful when synchronizing
to an existing startup clock. `ClearLayers` removes the polygons and light passes.

The control rasterizes at the canvas output scale using eight subpixel rows
per pixel. A reusable SDL texture holds the current frame. The working image
is limited to 4,096 pixels per side and roughly four megapixels. For simple
SVG artwork, translate the polygon coordinates into `GuiPoint` calls and
use the original view box. The control does not parse SVG files at runtime.

## Indicators

For a single instrument reading, set `TGuiDialGauge.Value` and enable
`ShowValue` to display the number. For a radar display, use
`TGuiScope.AddMarker` with X, Y, colour, radius and label. Toggle
`ShowSweep` to control the sweep. Try both in **Ranges & HUD**.

`TGuiPageIndicator` displays a bounded window of page dots. Set `Count` and
`SelectedIndex`, and handle `OnSelect` to synchronize it with your pages.
`Interactive=True` enables clicking, arrows, Home/End and wheel navigation;
the default is passive. Override `PaintIndicator` for custom dot rendering.
XML supports `count`, `selectedIndex`, `interactive`, `dotSize`, `spacing`, and
`maxVisibleDots`, with malformed numeric attributes rejected.

`TGuiActivityIndicator` is the passive busy indicator: `Animate=False` hides its
dots, while disabling it leaves a static muted frame. `FrameInterval` is in
milliseconds and accepts the full Cardinal range (zero clamps to one). XML names
`activityindicator` and `busyindicator` accept `animate` and `frameInterval`;
malformed, negative, or overflowing intervals are rejected.

`TGuiProgressBar` supports determinate and marquee modes. XML accepts `minValue`,
`maxValue`, `value`, `orientation` (horizontal/vertical), `reverse`, `showText`,
`segmentCount`, `segmentGap`, `showTicks`, `tickCount`, `showThreshold`,
`thresholdValue`, `marquee`, and `marqueeInterval`. Range/value properties reject
NaN and infinity; finite values clamp to the configured range. Marquee mode retains
the determinate value for switching back.
Each segment represents an equal share of the range; gaps do not consume that
share. At render time, gaps are limited to half the available per-segment slot,
keeping segments visible inside narrow tracks without changing `SegmentGap`.
`SegmentGap` rejects negative or nonfinite values, and `ThresholdValue` rejects
nonfinite values. Fill and threshold normalization use widened arithmetic for
extreme finite ranges. Decorations are clipped to the control bounds, including
when padding leaves no usable track.
Segment and tick counts must be nonnegative. Counts denser than one mark per GUI
unit render as a continuous progress fill or tick band, keeping drawing work
proportional to the track length without changing the requested counts.
Disabled determinate fills use `Style.DisabledTextColor`, matching marquee mode;
explicit tick and threshold colors remain caller-controlled.

## Audio level meters

`TGuiVUMeter` (owned by `Controls.Charts`, also exported by `PasSDL3.GUI` and
`Controls`) displays digital levels in dB. Supply your measurements on the GUI
thread. The meter is passive by default and can expose a draggable limiter.

```pascal
Meter:=TGuiVUMeter.Create;
Meter.Bounds:=GuiRect(20, 20, 72, 260);
Context.Root.Add(Meter);
GuiApplyTheme(Meter, GuiStudioTheme);
Meter.ChannelCount:=2;          // 1..32, defaults to stereo
Meter.Levels[0]:=-12;           // decibels
Meter.SetLinearLevel(1, 0.5);   // amplitude: approximately -6.02 dB
```

The default scale is -60..0 dB, with green below -12, amber from -12 to -3,
and red from -3 upward. `SetRange(MinDb, MaxDb)` changes the range atomically;
`SetThresholds(WarningDb, CriticalDb)` changes the two zone boundaries.
Ranges must be finite and strictly increasing; thresholds must be ordered and
inside the range. Levels clamp to the range. NaN/infinity and invalid channel
indices are rejected. Linear amplitudes must be nonnegative: zero maps to the
scale floor, and positive values use `20 * log10(amplitude)` with 1.0 = 0 dB.
Feed silence explicitly when playback stops; the control retains the last input.

`Levels[]` returns the supplied/clamped target. `DisplayedLevels[]` rises
immediately and falls at `ReleaseRate` dB/second (default 24; zero follows the
target immediately). `PeakLevels[]` holds peaks for `PeakHoldTime` milliseconds
(default 1000), then falls at `PeakDecayRate` dB/second (default 18), never below
the displayed level. A zero peak-decay rate retains the marker until reset or a
higher peak. Timing uses elapsed monotonic time, not frame counts. Painting and
displayed/peak getters advance it; `UpdateLevels` is available for custom loops.

Input at or above `MaxDecibels` latches `Clipped[Channel]`. `ResetPeaks` clears all
clip lights and sets each peak marker to its current displayed level. Changing
the range preserves clip latches. A channel-count change preserves surviving
channels and initializes new channels to silence.

### Draggable limiter

Set `ShowLimiter` to let users pull a shared threshold down from the top of
a vertical meter or left from the right edge of a horizontal meter. When
bypassed, the meter shows a thin guide on hover or keyboard focus if there
is room outside the bars. The active limiter shades the region above the
threshold and displays its value inside that region. If the badge cannot
fit, the value moves to the dB scale when available. Drag the line or the
shaded area to adjust the threshold. Return it to `MaxDecibels` to
switch it off. **Escape** cancels a drag. When the meter has focus, use
the arrow keys for 1 dB steps, **Home** to bypass and **End** to set the floor.

```pascal
Meter.ShowLimiter:=True;
Meter.LimiterColor:=GuiColor(255, 213, 78);
Meter.OnLimiterChange:=LimiterChanged;
Meter.LimiterDecibels:=-12;
```

`OnLimiterChange(Sender: TGuiControl)` reports threshold changes during a
drag, keyboard edits, assignments and changes to the active state. Read
`LimiterActive` and `LimiterDecibels` to update your audio engine. The
threshold clamps to the meter range. Hiding the limiter bypasses it and
remembers its setting. The meter always displays the readings you supply,
including peaks and clip latches. The [mixer demo](../Examples/01_test_lab/TestLab.Mixer.pas)
applies the ceiling to simulated levels before passing them to the meter.

Delphi XML supports `<vumeter showLimiter="true" limiterDecibels="-12" limiterColor="#FFD54E"/>`.

### Meter appearance

`Orientation` defaults to vertical, growing upward; horizontal bars grow rightward
and stack channels vertically. `ShowScale`, `ShowPeak`, and `ShowClip` independently
control decorations. `SegmentCount=0` draws continuous bars; positive counts add
segments separated by `SegmentGap`. `ChannelGap` separates channels, and `TickCount`
sets scale divisions. Painting reduces overly dense segments/ticks and clamps
gaps to available space. The low band brightens toward the warning threshold.
The same color transitions and peak marker apply to segmented and continuous bars.
Compact meters drop the scale when its labels would crowd the channel lanes.
All drawing is clipped, including undersized controls.
Disabled bars use the theme's muted colour. Theme application preserves semantic
`LowColor`, `WarningColor`, `CriticalColor`, and `PeakColor` overrides.

| Meter part | Size and spacing in logical pixels | Colors |
| --- | --- | --- |
| Channel | `ChannelWidth` (0 fills available space), `ChannelWidths[I]` (0 follows the meter), `ChannelGap`, `ChannelBorderWidth` | `TrackColor`, `ChannelBorderColor`, `ChannelEdgeColor`, `UnlitColor` |
| Level bands | `SegmentSize` sets the target segment pitch when segmented. Zero uses `SegmentCount`. `SegmentGap` sets the gap within each pitch. | `LowStartColor`, `LowColor`, `WarningColor`, `CriticalColor`, `SegmentGapColor` |
| Held peak | `PeakThickness` (default 2) | `PeakColor` |
| Clip light | `ClipSize` along the level axis (default 4), `ClipGap` (3), `ClipBorderWidth` (1), `ClipCornerRadius` (2) | `ClipColor`, `ClipOffColor`, `ClipBorderColor` |
| Scale | `TickCount`, control font and padding | `ScaleColor` for labels, `TickColor` for marks |

`ClipBorderStyle` accepts `vcbsNone` (default), `vcbsRectangle`, and `vcbsRounded`.
`ShowClipBorder` toggles the last selected shape, initially rounded. An opaque black
outline uses `GuiColor(0, 0, 0)`. For a flat low band, set `LowStartColor` and
`LowColor` to the same color. Fixed-width channels are centered as a group and
shrink to fit if necessary. Automatic channels share the remaining space.

```pascal
var
  Colors: TGuiVUChannelColors;
begin
  Meter.ClipBorderStyle:=vcbsRectangle;
  Meter.ClipBorderColor:=GuiColor(0, 0, 0);
  Meter.ChannelWidths[0]:=10;
  Colors:=Meter.ChannelColors[0];
  Colors.LowColor:=GuiColor(64, 183, 219);
  Meter.ChannelColors[0]:=Colors;
end;
```

`ChannelColors[I]` overrides any of the low, warning, critical, peak and clip
colors for one channel. An alpha of zero in that record inherits the meter
setting. For derived colors such as `ClipBorderColor` and `UnlitColor`, alpha
zero restores the automatic tint. The segment-gap and channel-edge colors are
literal RGBA overlays, so alpha zero hides those details.

Delphi XML accepts `<vumeter/>` with `channelCount`, `minDecibels`, `maxDecibels`,
`warningDecibels`, `criticalDecibels`, `releaseRate`, `peakDecayRate`, `peakHoldTime`,
`orientation`, `segmentCount`, `segmentGap`, `channelGap`, `tickCount`, `showScale`,
`showPeak`, `showClip`, and `showClipBorder`. `level` initializes every channel; `level0`, `level1`,
etc. override individual channels. Malformed numeric values are rejected.
The appearance properties in the table use lower-camel-case XML attributes.
Use `none`, `rectangle` or `rounded` for `clipBorderStyle`. An explicit style
takes precedence over `showClipBorder`. Colors accept `#RRGGBB`, `#RRGGBBAA`
or `auto`. Channel-specific widths and colors use zero-based suffixes, for
example `channelWidth0="10"`, `lowColor1="#40B7DB"` and `clipBorderColor="#000000"`.

## Timeline and track editor

`TGuiTimeline` is implemented in `Controls.Timeline`; its independently usable
`Timeline.Model` unit owns tracks and clips. Both aggregate APIs export the control,
model types and their enumeration values. This is a separate SDL implementation
inspired by AVDesigner's VCL timeline. It neither imports nor modifies AVDesigner.

Set `OverlayScrollBars:=True` to draw the scrollbars over the lanes. The
track headers extend to the bottom edge and the horizontal bar starts at
the time axis. Dragging a thumb takes priority over trimming a clip or
resizing a track. The header side of a separator remains available for resizing.

For a sequence of adjacent clips, assign `OnReorder` to receive the moved item
and the clip to insert before. A nil target means append. The owner applies
the order and recalculates times. The control handles selection, the insertion
marker and cancellation. External drags can use `PreviewInsertion` and
`ClearInsertion` to show the same marker. Without a handler, clips move into
available space as usual. Override `CanTrimItem` for fixed-length items.
Use `ThumbnailMode:=gtmFit` to preserve the thumbnail source aspect ratio
inside narrow clips. Single-track editors can turn off `ShowTrackButtons` and `AllowTrackResize`.

By default the timeline reserves space for both bars. In that mode,
`AutoHideScrollBars:=True` releases space on axes that fit. Overlay mode
always uses the full lane area and only shows bars on overflowing axes.
Call `ZoomToFit` after adding tracks or resizing the timeline. Use `LaneRect` for
custom drawing and hit testing. Set `ShowFrame` to `False` when the parent
already draws the outer edge.

```pascal
uses PasSDL3.GUI;

Timeline:=TGuiTimeline.Create;
Timeline.Bounds:=GuiRect(20, 20, 960, 400);
Timeline.Duration:=90000; // Int64 milliseconds
Context.Root.Add(Timeline);
Track:=Timeline.AddTrack('V1 / Video', gtkVideo);
Clip:=Timeline.AddItem(Track, 'Opening', 1000, 8000);
Clip.Color:=GuiColor(58, 111, 153);
Clip.Hint:='Drag the body to move or an edge to trim';
Effects:=Timeline.AddSubTrack(Track, 'Colour');
Timeline.AddItem(Effects, 'Warm highlights', 1000, 8000);
Motion:=Timeline.AddSubTrack(Track, 'Motion', gtkEffect);
Timeline.AddItem(Motion, 'Slow zoom', 2400, 4000);
GuiApplyTheme(Timeline, GuiStudioTheme);
Timeline.ZoomToFit;
```

[![Two effect lanes under the playback track](images/test-lab-timeline-studio.png)](images/test-lab-timeline-studio.png)

`Track`, `Effects` and `Motion` are all `TGuiTimelineTrack` instances. Both
`TGuiTimeline.AddSubTrack` and `Model.AddSubTrack` insert a child after the
parent's last child. A subtrack defaults to `gtkEffect` and a height of 36.
Each root can have several children. A child cannot have children of its own.
Use `ParentTrack` (nil on roots), `SubTrackCount` and `SubTracks[I]` to walk a
group. `Model.Count` and `Model.Tracks[I]` include every row in display order,
even when folded. Inserting a row shifts later indices. Use
`Model.TrackIndex(Track)` to find the current index. `Model.DeleteTrack`
removes a whole group when given its root and just one lane when given a child.

Clips in different lanes can overlap. An effect uses the same absolute clock
as its parent and can span a cut. Moving a video clip leaves effect timing intact.
Effect drags and trims snap to parent clip edges as well as their own lane.
Your application decides how to apply the effects during playback.

Click the parent's chevron or call `Timeline.SetSubTracksExpanded(Track, False)`
to fold the lanes at full video height. Double-click the header to compact the
entire group. `EffectiveVisible` controls row layout and editing. Folding keeps
the clips and their selection and does not mute them. Use `EffectiveMuted` and
`EffectiveLocked` to read inherited state. The individual `Muted` and `Locked`
flags survive changes to the parent. A dimmed M or L indicates inherited state.

Track kinds are generic, video, audio, overlay, subtitle, effect and automation.
They label presentation; applications decide which media may go on which tracks.
`Height`, `Visible`, `Collapsed`, `Locked`, and `Muted` control each track.
Items expose `Caption`, `Hint`, `StartTime`, `Duration`, `EndTime`, `Selected`,
`Locked`, `Muted`, `Color`, `Tag`, and a stable runtime `ID`. Use `SetSpan` to
change start and duration atomically. Spans are nonnegative, at least one
millisecond long, and limited to 315360000000 ms (ten 365-day years). The control's
`AddItem` also checks the enclosing timeline duration. Direct model construction
can stage clips before expanding `Model.Duration`; call `Model.Validate` when
finished. Assigning, snapshotting and saving validate the complete model.

| Input | Behavior |
| --- | --- |
| Drag clip body | Preview a move, including between tracks; release commits one undo step |
| Drag left/right edge | Trim while keeping the opposite edge fixed; stop at neighbors and timeline bounds |
| Drag a track's lower separator | Preview track height; release commits one undo step; Escape cancels |
| Ctrl+click / Ctrl+A | Toggle a clip's selection / select clips on visible tracks |
| Drag ruler; Left/Right; Home/End | Scrub; step by `SnapInterval`; jump to timeline endpoints |
| Alt while dragging | Temporarily bypass snapping |
| Ctrl+wheel | Zoom around the pointer's time |
| Wheel / Shift+wheel / horizontal wheel | Scroll tracks / scroll time / scroll time |
| Middle-drag | Pan both axes |
| Escape or cancelled input | Discard the current preview without changing the model |
| Ctrl+C/X/V; Delete | Copy/cut/paste selection at the playhead; delete editable selected clips |
| Ctrl+Z; Ctrl+Y or Ctrl+Shift+Z | Undo / redo |
| Header chevron | Fold or show child lanes, or compact a track without children |
| Double-click header | Compact or restore the track and its group |
| Header M / L | Mute / lock the track |

Multi-selection applies to copy, cut and delete. A drag moves or trims the grabbed
clip only, matching the original timeline behavior. Moves find the nearest
unoccupied span; a full or locked destination leaves the last valid preview.
Trimming and programmatic `TryMoveItem` / `TryTrimItem` reject overlaps and invalid
spans. Snapping combines the `SnapInterval` grid with nearby clip edges and the
playhead (eight logical pixels); `SnapEnabled=False` disables it. Paste preserves
relative timing and original track IDs and rejects the entire paste if any destination
is occupied, hidden, locked, missing, or beyond the timeline. The clipboard is
private to each timeline instance, independent of the system text clipboard.

Track separators can be grabbed across the header or lane and show a vertical
resize cursor. Heights clamp to 28..2000 logical pixels. Locked tracks remain
resizable; collapsed tracks must be expanded first. `SetTrackHeight(Track, Height)`
provides the same undoable operation for code, rejecting invalid heights.
The committed model height stays unchanged during preview. Escape, focus loss,
or cancellation restores the previous geometry; external removal or changes to
the track invalidate an active resize safely.

`ReadOnly` blocks editing commands, including height changes, while retaining selection, navigation and
scrubbing. Locked clips/tracks remain selectable. `OnChange` fires once after a
committed edit, undo, redo or file load; `OnSelectionChanged`, `OnPlayheadChanged`
and `OnItemDblClick` report their respective interactions. Call `HitTestTimeline`
from a mouse callback to obtain the track, item, hit part and millisecond time.
Geometry methods use absolute GUI coordinates, matching routed input events.

The timeline owns `Model`, which owns all tracks and items. `AssignModel` copies
an application model; it does not attach it or transfer ownership. Undo/redo keeps
up to 100 snapshots and replaces item/track objects. Retain IDs and use
`Model.FindItem(ID, TrackIndex)` after these operations instead of retaining object
pointers. `AssignModel` and file load require `CancelEdit` first if `Editing=True`.
During a drag the model retains its committed state and the control draws a preview.
Programmatic population (`AddTrack`, `AddSubTrack`, `AddItem`, `Duration`, `AssignModel`) clears
history and does not emit edit notifications. After direct model mutations,
call `CancelEdit` and `ClearHistory`; use the control's edit/state methods when
changes should participate in undo. VCL's `IAVExternalHistory` is not an SDL API;
this control owns its local history and exposes committed changes to its host.

Set `Clip.Thumbnail` to a framework drawable referencing an application-owned SDL
texture. `ThumbnailMode` supports none, left, stretch and tile. `Clip.SetPeaks`
copies normalized amplitudes (0..1); peaks render beneath the caption and are
aggregated to visible columns. The application supplies images/measurements and
keeps textures alive across history snapshots; the control never decodes media,
plays audio, or frees textures. Muting is model/UI state for the host to apply.

`RulerFormat=grfClock` labels hours, including `24:00:00`; `grfMinutes` is the
default. Tick intervals adapt to zoom. `PixelsPerSecond` supports 0.001..100000,
`ZoomToFit` reserves space for the endpoint label, `ZoomAt` keeps a time under
the pointer, and `ScrollToTime` centers consistently. `PlayheadColor` and
`SelectionColor` are independent coral accents by default. Clips have bottom
caption strips and thin selection outlines; trim grips appear on hover or while
editing. The ruler uses major/minor ticks and a pointed scrub handle.
`FormatPosition` always returns `HH:MM:SS.mmm`, independently of ruler zoom.
The fixed position display uses `TimeFontName` when set, otherwise `FontName`.
These are millisecond timestamps, not frame-based timecode. Fixed headers and
ruler stay outside clip painting, and built-in scrollbars use the current
framework style. Clicking unused lane space also clears the selection.

`SaveToFile` / `LoadFromFile` and model `SaveToStream` / `LoadFromStream` use a
versioned binary format with UTF-8 captions and hints, millisecond spans, colors,
track kinds/heights and lock/mute/visibility/collapse state. Flat projects still
write version 1. Projects with subtracks use version 2 to preserve grouping and
`SubTracksExpanded`. The loader accepts both versions. Invalid/truncated loads
leave the destination unchanged. Loaded objects receive fresh runtime IDs.
Selection, tags, textures and waveform caches are deliberately transient; this
format is independent of AVDesigner's JSON documents and is not an importer.

Delphi XML supports declarative timeline content:

```xml
<timeline duration="90000" pixelsPerSecond="34" snapInterval="100"
          rulerFormat="minutes" thumbnailMode="left">
  <track caption="V1 / Video" kind="video" height="90">
    <clip caption="Opening" start="1000" duration="8000"/>
    <subtrack caption="Colour" kind="effect">
      <clip caption="Warm highlights" start="1000" duration="8000"/>
    </subtrack>
    <subtrack caption="Motion">
      <clip caption="Slow zoom" start="2400" duration="4000"/>
    </subtrack>
  </track>
  <track caption="A1 / Music" kind="audio" locked="true">
    <clip caption="Music bed" start="0" duration="80000" muted="false"/>
  </track>
</timeline>
```

Set `subTracksExpanded="false"` on a `track` to start with its children folded.
Each `subtrack` accepts the same kinds, height and state settings as a track.
Timeline options also include `trackHeaderWidth`, `rulerHeight`, `snapEnabled`,
`readOnly`, `playheadTime`, `scrollX`, and `scrollY`. Tracks accept `visible`,
`collapsed`, `locked`, `muted`, and `hint`; clips accept `locked`, `muted`, and
`hint`. Invalid kinds, numeric values, spans, and unsupported child elements fail
loading and clean up the partial tree. Attach thumbnails/peaks after loading.

## Segment displays

`TGuiSegmentDisplay` is owned by `PasSDL3.GUI.Controls.Displays`. Both aggregate
units export it, `TGuiSegmentDisplayType`, its enum values, and the `gsm*` glyph
mask constants. A single control switches layouts at runtime:

```pascal
Display:=TGuiSegmentDisplay.Create;
Display.Bounds:=GuiRect(20, 20, 400, 96);
Display.DisplayType:=gsdSixteen;
Display.DigitCount:=8;
Display.Text:='SDL3 GUI';
Display.ActiveColor:=GuiColor(255, 104, 72);
Context.Root.Add(Display);
```

| DisplayType | Layout |
| --- | --- |
| `gsdSeven` | Numeric bars, with approximations for a subset of letters |
| `gsdNine` | Seven bars plus upper/lower centre vertical bars, useful for +, I, and T |
| `gsdFourteen` | Split middle bar, centre verticals, four diagonals; A–Z support |
| `gsdSixteen` | Fourteen-segment layout with split top and bottom bars |

Nine-segment hardware has several layouts; the second row defines this control's
specific variant. Decimal points and colon dots are additional to the segment count.
All modes support 0–9, minus (including Unicode minus), underscore, equals, and
the degree symbol. Fourteen/sixteen modes also support A–Z, +, /, backslash, *, and ?.
Lowercase ASCII maps to the corresponding uppercase/segment approximation.
Unsupported characters occupy a blank cell.

`Text` aliases the inherited `Caption`. `DigitCount` is a fixed 1–64 cell capacity
(default 6); there is no automatic numeric formatting or zero padding. A dot attaches
to the preceding non-colon cell, so `12.3` needs three cells. A leading or repeated
dot occupies a blank cell. A colon consumes one cell, rendered at a narrower width:
`12:34:56` needs eight cells. If text exceeds capacity, `Overflow` becomes true
and every cell shows a dash; digits are never silently truncated. `Text` accepts
up to 4096 code units. Longer inherited captions render as overflow.

`TextHorizontalAlign` controls cell alignment and positions the fitted display;
`TextVerticalAlign` positions it vertically. The default is right/centre.
Geometry fits inside `Padding` while retaining proportions and clipping to bounds.
Neither fonts nor textures are required.

Appearance properties:

- `ActiveColor`, `InactiveColor`, and `DisplayColor`: lit, unlit, and backing colours.
- `Brightness`: 0–1, blending active colour toward the backing colour; default 1.
- `ShowInactive`: draw unlit bars and decimal points; default true.
- `LampTest`: light every available bar and decimal point (or both dots in a colon cell).
- `SegmentThickness`: 0.02–0.09 of character height; default 0.055.
- `DigitSpacing`: 0.02–1 of character height; default 0.12.
- `Slant`: 0–0.25 of character height; default 0.07.

Disabled displays dim automatically. Invalid/non-finite appearance values are
rejected without changing the previous setting. The display is a passive control;
applications supply and format text, including any clock or animation updates.

Override `GlyphMask(WideChar)` for additional glyphs. Masks use the same sixteen
logical bit positions in every mode: the public `gsmTopLeft` through
`gsmDiagonalLowerRight` constants identify each bar. Unsplit bars light when
either half bit is set; unavailable bars are ignored. Punctuation is handled by
the text layout separately. The canvas provides `FillConvexPolygon` for geometry
rendering: SDL uses an opaque triangle fill with an antialiased perimeter that
tracks output-pixel scale, including logical presentation. Other backends inherit
a scanline implementation.

Delphi XML supports:

```xml
<segmentdisplay text="12:34:56" digitCount="8" displayType="7"
                width="400" height="96" brightness="0.8"
                showInactive="true" lampTest="false" slant="0.07"/>
```

It also accepts `segmentThickness` and `digitSpacing`; set colours through code.
The Test Lab's **Segment displays** page exposes the type, text, cell count,
brightness, inactive bars, lamp test, and disabled state.

## LED matrix

`TGuiLEDMatrix` is a single-line sign in `PasSDL3.GUI.Controls.Displays`.
Both aggregate units export the control, `TGuiLEDGlyph`, `TGuiLEDShape`,
`glsRound` and `glsSquare`. The control draws each LED on the canvas and
needs no font or image assets.

```pascal
Sign:=TGuiLEDMatrix.Create;
Sign.Bounds:=GuiRect(20, 20, 492, 76);
Sign.ColumnCount:=59;
Sign.Text:='STUDIO 04 ON AIR';
Sign.ActiveColor:=GuiColor(255, 171, 54);
Sign.DotShape:=glsRound;
Sign.AutoScroll:=True;
Sign.ScrollSpeed:=12;
Context.Root.Add(Sign);
```

The seven rows and `ColumnCount` columns share the same spacing. The grid
fits inside `Padding`. Allow at least one logical unit per row and column
to display the dots. Each glyph uses five columns plus a one-column space
between neighbours. Ten characters therefore fit exactly in 59 columns.
`TextColumns` reports the full width and `Overflow` indicates that the text
exceeds the visible width. `Text` and `Caption` refer to the same string.

| Property | Default | Behaviour |
|---|---|---|
| `ColumnCount` | 59 | 1–1024 visible columns |
| `DotShape` | `glsRound` | Round or square LEDs |
| `DotSize` | 0.76 | Fraction of the grid spacing, 0.1–1 |
| `Brightness`, `Glow` | 1, 0.45 | Independent levels from 0 to 1 |
| `ActiveColor`, `InactiveColor`, `DisplayColor` | Amber, dim amber, charcoal | Lit LEDs, unlit LEDs and panel |
| `ShowInactive`, `LampTest` | True, False | Draw unlit dots or light the whole grid |
| `AutoScroll` | False | Scroll only when the message overflows |
| `ScrollSpeed` | 12 | 0.1–240 columns per second |

Static text follows `TextHorizontalAlign` and clips on overflow. Set it to
`ghtaLeft` to keep the start or `ghtaRight` to keep the end. The default is
centred. With `AutoScroll` enabled, overflowing text moves left by whole
columns and repeats after seven blank columns. Paint regularly to animate
the sign. Call `RestartScroll` to return to the start on the next paint.

The built-in alphabet covers printable ASCII, arrows, degree, heart, play
and record symbols. Each grapheme uses its first Unicode scalar, with a
question mark for unknown glyphs. Assign up to 4096 string code units via
`Text`. To add a symbol, override `GlyphRows` in a descendant. For example,
this adds a check mark. Each byte describes a row, with bit 4 on the left.

```pascal
function TStatusSign.GlyphRows(AScalar: Cardinal): TGuiLEDGlyph;
const
  CHECK_MARK: TGuiLEDGlyph = (0, 0, 1, 2, 20, 8, 0);
begin
  if AScalar = $2713 then Result:=CHECK_MARK
  else Result:=inherited GlyphRows(AScalar);
end;
```

The Delphi XML loader also accepts the display settings.

```xml
<ledmatrix width="492" height="76" columnCount="59" text="STUDIO 04 ON AIR"
           dotShape="square" dotSize="0.8" textAlign="left" activeColor="#46E8AB"
           inactiveColor="#152C25" displayColor="#0C0E11" brightness="1" glow="0.4"
           showInactive="true" lampTest="false" autoScroll="true" scrollSpeed="12"/>
```

## Composition designer

`TGuiDesignerSurface` lives in `PasSDL3.GUI.Controls.Designer`, with its independently
usable document model in `PasSDL3.GUI.Designer.Model`. Both aggregate APIs export
the control, model, element, enums, and events. This is an SDL implementation of
AVDesigner's rectangular composition editor; it has no VCL or AVDesigner dependency.

```pascal
Designer:=TGuiDesignerSurface.Create;
Designer.Bounds:=GuiRect(20, 20, 960, 540);
Context.Root.Add(Designer);
Designer.SurfaceWidth:=1920;
Designer.SurfaceHeight:=1080;
Element:=Designer.AddElement('Camera', GuiRect(100, 100, 1080, 650));
Element.Color:=GuiColor(29, 73, 90);
Element.Selected:=True;
GuiApplyTheme(Designer, GuiStudioTheme);
Designer.ZoomToFit;
```

The surface owns `Model`; the model owns its elements. Bounds are world units,
independent of the control's on-screen size. Use `WorldToScreen`,
`ScreenToWorld`, and their rectangle variants for overlays and inspectors.
`ViewOffset` is in logical screen units; `Zoom` is limited to 0.01–32.
`SurfaceRect`, `HandleRect`, and `HitTestDesigner` expose the painted geometry.
Handles remain seven logical pixels wide at every zoom. The
[layer binding example](#binding-a-designer-layer) shows how to apply property
changes through the same undo history.

| Input | Behavior |
| --- | --- |
| Click / Ctrl+click | Select / toggle selection |
| Drag empty space / Ctrl+drag | Replace / extend selection with an intersection marquee |
| Drag selected element | Move all visible, unlocked selected elements together |
| Drag a handle | Resize the grabbed element, keeping opposite edges fixed |
| Shift+resize | Preserve aspect ratio; side handles center the perpendicular axis |
| Alt+drag | Temporarily bypass snapping |
| Ctrl+wheel | Zoom around the pointer |
| Wheel / Shift+wheel / middle drag | Pan vertically / horizontally / freely |
| Arrows / Shift+arrows | Nudge by 1 / 10 world units |
| Ctrl+A/C/X/V | Select all / copy / cut / paste |
| Delete | Delete visible, unlocked selected elements |
| Ctrl+Z / Ctrl+Y or Ctrl+Shift+Z | Undo / redo |
| Escape or lost focus/capture | Cancel the active gesture |

`SnapOptions` independently enables grid, element edges/centers, surface edges,
and surface center snapping. `GridSize` is in world units, `SnapDistance` in logical
screen pixels. Grid display adapts its spacing at distant zooms. Magnetic matches
draw coral guides. `ClampToSurface` keeps edits within the stage; group movement
preserves spacing even at a boundary. `PreventOverlap` on either participating
element rejects an overlapping candidate; a group move succeeds or fails as a
whole. Hidden elements do not block movement. A rejected pointer candidate keeps
the previous valid preview. Interactive resizing has an eight-unit minimum.

Elements expose `Locked`, `Visible`, `Selected`, `Opacity`, `Color`,
`BorderColor`, `TextColor`, `FontName`, `Caption`, and `Hint`. An empty caption
falls back to the element name. `gdeRectangle` paints fill, optional media, and a
label; `gdeText` paints a label only; `gdeImage` paints fill and media without a
label. Labels use registered GUI fonts at their screen size, suitable for editor
annotations; they are not a typography/export engine. Override `PaintElement`
or use `OnPaintElement` with `AHandled:=True` for custom content.

Supply images through `Drawable`; for an image drawable, provide an explicit
source rectangle. `ImageMode` supports stretch, contain, center, and tile.
Center/tile use source dimensions multiplied by zoom. Extremely dense tiling
falls back to a single stretched image to bound paint work. The stage accepts
`BackgroundDrawable` and `BackgroundMode`. Textures remain caller-owned, including
references in history and the private clipboard: keep them alive until those
references are cleared. SDL texture opacity multiplies existing alpha modulation
and restores the texture state after drawing. Other canvas backends must override
`DrawDrawableOpacity` to support translucent textures.

`BringSelectedToFront`, `SendSelectedToBack`, `BringSelectedForward`, and
`SendSelectedBackward` retain relative selection order. `SetZIndex` handles a
single element. Lock/visibility/overlap commands, deletion, paste, movement, and
`TrySetElementBounds` are undoable. History retains up to 100 snapshots.
Dragging changes a preview and commits once on release. Direct model changes
during a gesture invalidate it when geometry, ordering, selection, or edit flags
change. `ReadOnly` blocks edit commands while permitting selection and navigation.

`AddElement`, `AssignModel`, changing surface dimensions, and loading establish
a new document baseline and clear history. Direct model/property assignment is
for setup or application-managed updates; call `CancelEdit` and `ClearHistory`
before changing an established document directly. The control does not wrap an
external undo manager. Copy/paste is private to the surface, with a one-grid-step
offset; paste is rejected if the resulting group violates bounds or overlap rules.

`OnChange` reports committed edits and undo/redo; `OnSelectionChanged` reports
selection gestures; `OnElementDblClick` allows opening an element's inspector.
Ordinary geometry gestures preserve element objects. Undo, redo, paste,
`AssignModel`, and load can replace them: retain runtime `ID` values and resolve
them through `Model.FindElement` instead of keeping raw pointers. IDs survive
history but are regenerated on file load.

`SaveToFile`/`LoadFromFile` and model stream methods write PASD2 for documents with guides and PASD1 for documents without guides. Both formats load. They persist stage dimensions,
element order, names/captions, bounds, appearance, and edit flags. Selection,
runtime IDs/tags, drawables, and stage background/view configuration are transient;
reattach media resources after loading. Malformed/truncated input leaves the
current document unchanged. Limits are 10,000 elements, 1 MB per string,
1–1,000,000-unit element dimensions, and finite coordinates within ±1,000,000.

Enable `ShowRulers` for scales in composition units. Drag from the top ruler
for a horizontal guide, or from the left ruler for a vertical guide. Drag an
existing guide to move it. Its position appears beside the line. Return it to
its originating ruler to delete it, or press Escape to cancel. A completed
guide edit creates one undo step. Pan and zoom preserve guide coordinates.

For exact positions, use `Model.AddGuide(goVertical, 96.5)`,
`Model.MoveGuide(Index, Position)` and `Model.DeleteGuide(Index)`. Enumerate
`Model.Guides[0..GuideCount-1]`. Visible guides can align element edges and
centres when `gdsGuides` is in `SnapOptions`. Alt temporarily bypasses snapping.
`ShowGuides` controls guide visibility and interaction, and `GuideColor` sets
their colour.

Delphi XML can construct the initial document:

```xml
<designer width="900" height="500" surfaceWidth="1920" surfaceHeight="1080"
          gridSize="20" snapDistance="8" zoomToFit="true" showRulers="true">
  <guide orientation="vertical" position="96.5"/>
  <element name="Camera" x="100" y="100" width="1080" height="650"/>
  <element name="Title" kind="text" caption="Live programme"
           x="100" y="800" width="1000" height="100" selected="true"/>
</designer>
```

Surface attributes also include `zoom`, `offsetX/Y`, `showGrid`, `snapEnabled`,
`clampToSurface`, and `readOnly`. Elements accept `font`, `hint`, `locked`,
`visible`, `selected`, `preventOverlap`, `opacity`, and `imageMode`.
Set colors and media programmatically after loading. The Test Lab's toolbar,
layer list, and persistence buttons are application code outside the control.

## Docking workspaces

Use `TGuiDocumentTabs` for one strip of documents or `TGuiDockSpace` for nested
groups of panels. Both keep the same child controls while you switch tabs, float a
window or restore a layout. For an example with two layouts and a document strip
inside a panel, see [Test Lab's audio workspace](../Examples/01_test_lab/TestLab.Docking.pas).

```pascal
Dock:=TGuiDockSpace.Create;
Host.Context.Root.Add(Dock);
Dock.Align:=gaClient;
Dock.FloatScope:=gtfsDesktop;
Viewer:=Dock.AddPanel('view', 'Viewer');
Inspector:=Dock.AddPanel('properties', 'Inspector', 'view', gdpRight, 0.30);
Dock.Panels['properties'].Minimum:=GuiSize(180, 100);
Notes:=TGuiMemo.Create;
Dock.AddPanel('notes', 'Notes', 'properties', gdpBottom, 0.40).Add(Notes);
Notes.Align:=gaClient;
Dock.SaveLayout('Editing');

Dock.Dock('notes', 'view', gdpCenter);
Dock.AutoHide('properties', gdpRight);
Dock.Select('view');
Dock.SaveLayout('Review');
Dock.Workspaces.SaveToFile(LayoutFile);
Dock.RestoreLayout('Editing');
```

The first argument is a unique, case-sensitive ID. The second is the caption.
`AddPanel` returns the client panel that owns your controls. A split share is the
fraction given to the new panel after subtracting the divider. Choose a value
strictly between 0 and 1. Set the minimum client size before layout. A preview
is suppressed if the split would violate those constraints.

Drag a tab along its strip to reorder it. Drop on a group to merge, near an
edge to split or outside the workspace to float. Drag a divider to resize.
Escape cancels a drag. Double-click a panel tab to maximize or restore its group,
and double-click a floating title to return it to its original group. Click an
auto-hidden edge tab to peek and its pin to keep it open. Code can call
`Reveal`, `Redock`, `Maximize` or `Restore`.

With focus on the strip, use Left and Right to switch, Enter to toggle floating
and Delete to close. The wheel over a tab changes the active tab. Ctrl+W targets
the focused document. Middle-click or use the close icon to close a tab.
`TabWidth` and `HeaderHeight` configure the strip.

```pascal
Tabs:=TGuiDocumentTabs.Create;
Viewer.Add(Tabs);
Tabs.Align:=gaClient;
Tabs.AddDocument('draft', 'Draft').Add(TGuiMemo.Create);
Tabs.AddDocument('final', 'Final').Add(TGuiMemo.Create);
Tabs.Modified['draft']:=True;
Tabs.Select('draft');
Tabs.OnCloseQuery:=CheckDraft;
```

```pascal
procedure TEditor.CheckDraft(Sender: TGuiControl; const AID: String; var AAllow: Boolean);
begin
  AAllow:=not TGuiDocumentTabs(Sender).Modified[AID];
end;
```

The modified marker belongs to your application. Clear it after saving.
`CloseDocument` consults `OnCloseQuery`, hides the page and fires `OnClose`.
`Select` reopens it. `RemoveDocument` destroys the page and its children.
The default float scope confines windows to the workspace. Each strip can
opt into [desktop floating](#desktop-floating) independently. Panel clients
and `Windows[ID]` stay alive across layout changes. Resolve `Panels[ID]` again
after restoring a layout because the model and its group nodes are replaced.

### Saving and restoring layouts

`SaveLayout` creates or replaces a named snapshot in memory. Persist the set with
`Workspaces.SaveToFile` or `SaveToStream`. On startup, register the current panels
and their clients, set the float scope and attach the workspace to its host. Load
the archive with `Dock.Workspaces.LoadFromFile(LayoutFile)`, then call
`Dock.RestoreLayout('Review')`. The loader checks the version, lengths and IDs
before replacing the in-memory set. Handle read errors and unknown layout names
by keeping a known default. The binary archive stores up to 128 layouts in 32 MiB.

A snapshot records group structure, ratios, active tabs, tab order, visibility,
auto-hide edges, maximization and floating placement. Save document content,
modified flags and application settings separately. Missing panels are skipped
and new ones join the first group. Live minimum sizes take precedence. SDL
checks the current work areas and saved scale when it restores a desktop window,
including displays with negative coordinates.

### Docking in Delphi XML

Each `document` owns its nested controls. Define targets before referencing them.
A `documenttabs` element uses the same children without split or auto-hide attributes.

```xml
<dockspace floatScope="desktop" selected="view" headerHeight="30" tabWidth="144">
  <document id="view" caption="Viewer" modified="true">
    <edit text="Draft"/>
  </document>
  <document id="tools" caption="Inspector" target="view" position="right"
            share="0.3" minWidth="180" autoHide="right">
    <label caption="Properties"/>
  </document>
</dockspace>
```

## Desktop windows and ribbons

The [Folio example](../Examples/04_folio/README.md) demonstrates each layer separately. If your application already has a renderer, keep the existing host and apply a preset. Include `PasSDL3.GUI.Theme` and `PasSDL3.GUI.Host.SDL3`.

```pascal
Host.ApplyTheme(GuiWin11LightTheme);
Host.UseWin11Theme(gwmSystem, gtdCompact, False);
```

Choose one call for the desired behavior. The first fixes the palette. The second follows SDL system theme events and falls back to light when SDL reports an unknown preference. Forward events to the host. `gwmLight` and `gwmDark` select explicit appearances. A host-wide switch also updates existing popups, tooltip styles and detached dialogs. A standalone subtree can use `GuiApplyTheme(Panel, GuiWin11DarkTheme)`.

Both [Light](../Themes/Win11Light.gui-theme.ini) and [Dark](../Themes/Win11Dark.gui-theme.ini) recommend 14-unit body text. The comfortable and compact input heights are 32 and 26 logical units. Use [font roles](#fonts) and these metrics when setting application-specific bounds. For a renderer at 150%, for example, set `RasterScale:=1.5` on each `TGuiSDLTTFFontRenderer`. A value from 1 to 4 increases texture resolution while keeping text layout in logical units. Changing it clears cached glyph textures. Folio uses SDL display scale changes to update both the renderer and fonts.

The Windows presets give edit, memo, spin and combo fields a subtle lower edge. `InputUnderline` is a theme and style color. Setting its alpha to zero removes this line, useful for borderless document editors. The other bundled themes leave it transparent.

### Portable layout and resources

[Field notes](../Examples/06_portable/README.md) shows a code-built UI, a
separate launcher and writable data in a private directory. For automatic
sizing, assign fonts first, then opt in on a window that owns its renderer.

```pascal
App.Host.Canvas.Fonts:=Fonts;
App.AutoScale:=True;
App.Host.UseSafeArea:=True;
App.Host.SafeInsets:=GuiBoxLTRB(0, 0, 0, KeyboardHeight);
```

- `AutoScale` applies the display scale to SDL and the raster scale to text
  when the window owns the renderer and uses the default viewport. It leaves
  a render target, logical presentation and an attached game renderer alone.
  Leave it off when applying a scale yourself. Disabling it stops updates and
  leaves the current render scale in place.
- `UseSafeArea` intersects SDL's safe area with the viewport reduced by
  `SafeInsets`. Specify each inset in logical render units from the corresponding
  edge. Overlapping margins count once. Use `GuiBox(0)` when the keyboard closes.
  The root starts at zero in the remaining region. Drawing, hit testing, menus
  and text input share that origin. The offset in the original viewport is
  `App.Host.ContentOffset`. Keep forwarding size, display and safe-area events.
- Call `App.Host.SyncViewport` after changing the renderer's scale, viewport
  or logical presentation directly. PSG preserves an existing clip rectangle,
  drawing color and blend mode through painting. The owner clears and presents.
  Use `ManageTextInput` and `ManageMouseCursor` to choose which services to
  delegate. The SDL host tags translated finger events with `Event.IsTouch`.

Use [PasSDL3.GUI.Assets.SDL3](../Source/PasSDL3.GUI.Assets.SDL3.pas) for
installed resources. `GuiReadAsset('Portable.assets/Journal.ini')` uses the SDL
base path, or a relative SDL asset name on Android. Pass a second argument to
choose the parent directory. Resource names are relative and use forward
slashes. For an open stream, `GuiReadStreamBytes` reads from its current
position to EOF, supports short reads and leaves the stream open. Supply an
expected length to detect truncation. Both APIs default to a 64 MiB limit.

Decode UTF-8 with `GuiUtf8Text` and pass the result to `GuiLoadThemeFromString`
or the Delphi XML loader. The optional second argument to `GuiUtf8Text` can
disable BOM removal inside a document. `GuiTextureFromBytes` returns an
SDL texture to destroy before the renderer. The font renderer copies its
input in `CreateFromMemory`. Pass `False` after the font specification to
disable system fallbacks for a bundled face. `TGuiSDLTTFFontCollection`
provides `SetRasterScale` and `ClearCache` for all registered faces.

### Application window ownership

Include `PasSDL3.GUI.Window`. Initialize SDL video first. `TGuiAppWindow.Create` owns the new SDL window and renderer. `TGuiAppWindow.Attach(Renderer, gfsNative)` leaves ownership with the caller. Both create a host, accessible as `App.Host`. Use one host to route events. Keep `App.TitleBar` attached for the lifetime of the frame.

| Requested frame | Windows | Linux |
| --- | --- | --- |
| `gfsNative` (default) | Standard OS frame | Standard OS frame |
| `gfsIntegrated` | DWM caption controls with a client title strip | OS frame with strip inside |
| `gfsCustom` | Drawn buttons and Win32 hit tests | SDL hit tests on supported owned windows, otherwise OS frame with strip inside |

On Windows, clicking a control in an inactive custom or integrated window
activates the window and delivers the same click to the control. This also
applies to detached dialogs and tool windows. PSG respects an explicit
[`SDL_MOUSE_FOCUS_CLICKTHROUGH`](https://wiki.libsdl.org/SDL3/SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH)
setting. Set it to `0` if the first click should only activate the window.

Folio requests `gfsCustom` and starts with its ribbon visible. For a standard OS caption, launch it with `-native`. Use `App.SetMinimumSize` to set window constraints while preserving a custom frame's client dimensions. Set `App.TitleBar.AppInitial` to one letter for an optional app badge.

Use `App.SetBounds(X, Y, Width, Height)` for a saved client size and position.
On Windows this accounts for the native margins removed by custom frames.
Compositors such as Wayland may ignore absolute placement. PSG still requests
the size and synchronizes the layout to the resulting bounds. Use the actual
window position when saving again. A successful resize can keep the old position.
Place interactive controls such as a menu inside `App.TitleBar`. Their bounds
are excluded from the caption drag area.

Set the child's `Align` to let the bar place it. `gaLeft` follows the caption,
`gaRight` ends before the window buttons, `gaClient` fills the space between.
`AutoSize` fits a menu bar or icon tool bar to its content. `Icon` takes a logo,
`CaptionFontName` a font of your collection, and `CenterCaption` centers the text.
Narrow windows drop the right side first, then the caption.

```pascal
App.TitleBar.Icon:=GuiImageDrawable(Logo, GuiRect(0, 0, 64, 64));
Menu:=TGuiMenuBar.Create;
App.TitleBar.Add(Menu);
Menu.Align:=gaLeft;
Menu.AutoSize:=True;
Menu.Bounds:=GuiRect(0, 0, 0, 30);
Menu.AddMenu('File').Add('Save').Action:=SaveAction;
```

`App.UseForm(Form)` fits the window to a form, usually one from an XML file: its size, minimum size, caption and title
bar. The `<gui>` element of a file is a `TGuiForm`. Its `BorderStyle`, `BorderIcons`, `Frame`, `Position`, `WindowState` and
`StayOnTop` describe the window. Create the window hidden, set the theme and any render scale, call `UseForm`, then show it.

```xml
<gui name="Options" caption="Options" width="420" height="300" borderStyle="dialog" frame="custom"/>
```

A title bar inside the form replaces the one of the window. It moves the window and gets the window buttons.
Freeing the form returns the window's own bar. `App.UseTitleBar(Form)` takes over the bar alone,
`App.SetFrameStyle` changes the frame alone.

Freeing the application window hides it first. If you free a form with its own title bar before that,
call `SDL_HideWindow(App.Window)` so that nobody sees the bar change.

Inspect `App.FrameStyle` for the installed frame. The adapter can fall back to `gfsNative` while keeping title-strip controls visible. The title strip provides `QuickAccess` and `Trailing` icon toolbars, a caption and optional `Search`. Narrow layouts collapse search to a button. `FocusSearch` expands it. `OnCloseQuery` can veto closing while a prompt is pending. See the [complete event loop](../Examples/04_folio/README.md#application-window) and [interactive checklist](WINDOWS_DESKTOP_PLAN.md#physical-desktop-checklist).

### Binding a ribbon

Use `Ribbon.ActiveTabFontName` and `Ribbon.GroupCaptionFontName` to select registered fonts for the active tab and the smaller group captions. Folio uses semibold 14 and regular 12. Tab widths reserve room for both font weights. On large split commands the icon invokes the action and the lower caption opens the menu. Compact commands use the arrow on the right.

Use `PasSDL3.GUI` for controls and actions. With an initialized `App`, a caller-owned `SaveAction` and an existing `FontCombo`, build a ribbon once.

```pascal
Ribbon:=TGuiRibbon.Create;
App.Root.Add(Ribbon);
Home:=Ribbon.AddTab('Home', 'H');
Group:=Home.AddGroup('Document');
Group.AddLargeButton(SaveAction, gtgSave);
Home.AddGroup('Font', 2).AddControl(FontCombo, 140);
Gallery:=Home.AddGroup('Styles', 5).AddGallery(['Body', 'Heading', 'Code'], 280);
Gallery.SetPreview('Aa', ['body', 'title', 'code']);
Picture:=Ribbon.AddTab('Picture', 'P', True);
App.TitleBar.QuickAccess.AddTool('Save', gtgSave).Action:=SaveAction;
App.Host.Context.Shortcuts.RegisterAction(SaveAction);
App.Host.UseWin11Theme(gwmSystem);
```

The ribbon owns its tabs. Use `RemoveTab` to dispose of one. Each group takes ownership of added controls, including `FontCombo`. Provide the preview font names in your collection. The gallery inherits selection and keyboard handling from `TGuiSegmentedButton`. Use `OnChange` to apply the selected preset.

- `AddButton` stacks smaller commands. `AddLargeButton` uses a prominent glyph. `AddSplitButton` takes a separately owned popup menu. Add it to the same context. Set `Group.Launcher.Action` to expose a dialog shortcut.
- Reuse the same action for menus, shortcuts and `Ribbon.Commands` (the right toolbar). Use `AutoCheck` for toggles. Keep action IDs unique. Only register each shortcut once.
- Groups with higher priority numbers shrink first at each step. The ribbon narrows galleries, reduces command sizes, folds groups into flyouts and finally uses overflow. Give custom editors a sensible width for the narrowest supported flyout. `PreferredHeight` follows `grmExpanded`, `grmSingleRow` and `grmTabsOnly`.
- Toggle `Picture.Visible` when selection changes. Set `Ribbon.ActiveTab:=Picture` to display its groups. Hiding an active contextual tab returns to the previous visible tab.
- Alt or F10 displays hints. Press a tab letter, then 1–9 for its groups. Arrow keys switch tabs, Down enters a group, Tab moves through controls, Enter activates and Escape dismisses. Explicit key tips should be unique single ASCII characters. Text composition takes precedence. Captions, hints, keyboard access and focus indicators are available. The framework has no native UI Automation or AT-SPI accessibility bridge.

Use separate INI sections for `App.SavePlacement(Ini, 'Frame')` and `Ribbon.SaveLayout(Ini, 'Ribbon', App.TitleBar.QuickAccess)`. Call `Ini.UpdateFile` on a memory INI file. On startup, build the tree before calling `App.RestorePlacement` and `Ribbon.RestoreLayout(Ini, 'Ribbon', App.TitleBar.QuickAccess, [SaveAction])`. Restore replaces action-linked pins using the supplied list. Missing or duplicate IDs are skipped. Apply the theme after restoring.

### Delphi ribbon XML

Use the [XML loader](#xml-layouts) with `Loader.OnResolveAction` set to a method of signature `function(const AID: String): TGuiAction`. Return an existing command or nil for an unknown ID. An unresolved reference fails the load and removes the partial tree.

```xml
<Ribbon mode="expanded">
  <Tab caption="Home" keyTip="H">
    <Group caption="Document">
      <Button action="file.save" glyph="Save" large="true"/>
      <Edit name="filter" width="130"/>
    </Group>
    <Group caption="Styles" priority="5">
      <Gallery items="Body|Heading|Code" width="280"/>
    </Group>
  </Tab>
  <Tab caption="Picture" keyTip="P" contextual="true"/>
</Ribbon>
```

Other mode names are `single` and `tabs`. A group can also contain `<Launcher action="settings"/>`. `<TitleBar showSearch="true"/>` creates a client control. Native windows are always created by application code. See the [XML test](../Tests/RibbonXmlTests.dpr) for a complete resolver.

## Icon toolbars and tool windows

`TGuiToolBar` lays out children such as grouped `TGuiSpeedButton` controls
and `TGuiSeparator` dividers. Use `TGuiCommandBar` for commands and `TGuiStatusBar` for
a status line. To experiment with overflow and docking, open **Tabs & menus**,
reduce the workspace width and drag the tool palette by its grip.

![A floating editing palette with a selected tool and overflow menu button](images/test-lab-tools-studio.png)

Use `TGuiIconToolBar` for a strip of flat command buttons. Its `AddTool`
method returns a `TGuiToolButton`. Each tool has a name
for its tooltip and overflow menu. Supply a built-in glyph or a `TGuiDrawable`
from your icon atlas. A positive `GroupIndex` makes sibling tools mutually
exclusive. Set `Checkable` for an independent toggle. The overflow menu invokes
the same tool and handler as a direct click.

```pascal
Palette:=TGuiToolWindow.Create;
Workspace.Add(Palette);
Palette.Title:='Editing tools';
Palette.AllowedEdges:=[gaTop, gaLeft, gaRight];
Palette.FloatingSize:=GuiSize(190, 60);
Palette.DockTo(gaTop);

Bar:=TGuiIconToolBar.Create;
Bar.Align:=gaClient;
Palette.ClientPanel.Add(Bar);
Bar.AddTool('Move', gtgMove, 1).Down:=True;
Bar.AddTool('Crop', gtgCrop, 1).OnClick:=CropClicked;
```

Use a panel with ordinary edge/client alignment as the workspace. A docked
palette reserves `DockThickness` along its edge. Direct icon toolbars in its
`ClientPanel` rotate for side docking. Drag the grip into the workspace to
float, then drag the title bar onto a highlighted edge to dock. Escape cancels
the drag. With the grip or title bar focused, Space or Enter toggles between
floating and the last allowed dock. Applications can call `FloatAt` with
workspace-local coordinates, or `DockTo` with an allowed edge.

Top-aligned toolbars and top-docked palettes with a grip span the padded
workspace width. Side panels and their split tools start below the visible
bars, regardless of docking or restore order. Hiding or floating a toolbar
releases its row. To limit a toolbar to the center, put it inside the client
panel.

For a panel such as a mixer or event log, set `Palette.DockedTitleBar:=True`.
The docked panel then uses its title as the drag handle and retains its
close button. The button hides the panel and releases its workspace space.
Set `Visible:=True` to reopen it. Leave `DockedTitleBar` at its default
of `False` for compact toolbars with a grip.

Docked panels with a title bar and tools in a split dock are resizable by
default. Compact toolbars with a grip keep a fixed thickness. Set
`Palette.DockResizable:=True` or `False` to override either default.
`FloatingResizable` controls floating windows independently.

Drag the inside edge to change `DockThickness`. The order and floating size of
the panels stay the same. Press Escape during a drag to restore the previous
size. Use `MinDockThickness` and `MaxDockThickness` to limit the drag. The
default minimum is 32 and a maximum of zero uses the workspace extent.

Set `Palette.AllowSplitDock:=True` to let a small tool share a left or right
column with a sibling that has a docked title bar. Drop the tool in the top
or bottom band of the panel, or call `Palette.DockSplit(Panel, gaBottom)`.
The column has a slot at each end. Drag the inside edge alongside any of
the panels to resize the whole column. Drag a horizontal divider to change
the corresponding tool's preferred height, which it also uses when floating.
Hiding the tool releases its space. Both controls keep the workspace as
their parent. Save the sibling identity and `SplitEdge`
when `SplitHost` is assigned, since the secondary tool has `Align = gaNone`.
Restore it after docking the host. A custom desktop peer should pass the
result of `DockEdgeAt` to `DropDockTarget` on release.

### Desktop floating

Each dialog and tool palette starts with `FloatScope = gtfsWorkspace`. Set
`Palette.FloatScope:=gtfsDesktop` to also allow a separate, borderless SDL
utility window. Drag the grip across the workspace boundary and the palette
follows the pointer onto the desktop while the button is held. Release to place
it, or press Escape to restore its starting position. During this drag, the
palette returns to the workspace if its full floating bounds fit inside on
release. Dropping on an edge in `AllowedEdges` docks it even if part of the
palette extends outside. Once detached, drag its title bar to another display
or back onto a docking edge. Set `AllowedEdges:=[]` for a free-floating palette.

```pascal
Palette.FloatScope:=gtfsDesktop;
Palette.AllowedEdges:=[gaLeft, gaRight];
Host.FloatOnDesktop(Palette, GuiPoint(DesktopX, DesktopY));
```

`FloatOnDesktop` accepts signed desktop coordinates in SDL window units and
returns whether creation succeeded. `DesktopFloating` reports the current
state. `DesktopWindowFor` returns the borrowed SDL window while detached.
`DockTo` returns the same controls to their original workspace. Changing the
scope back to `gtfsWorkspace` recalls a detached palette. On compositors such
as Wayland, desktop placement is compositor-controlled. The focused palette's
Space/Enter shortcut and `DockTo` provide explicit redocking.

For a windowed `TGuiDialog`, set `FloatScope:=gtfsDesktop` after choosing
`WindowMode`. Drag a movable dialog by its title bar past its parent's edge
to detach. To bring it back, release with the entire dialog inside its
original workspace. A fixed or titleless dialog can use the same feature
through a button or application command.

```pascal
Dialog.WindowMode:=gdwmResizable;
Dialog.FloatScope:=gtfsDesktop;

// Toggle the current placement of an existing dialog.
if Dialog.DesktopFloating then Dialog.ReturnToWorkspace
else Dialog.FloatOnDesktop;
```

`Dialog.FloatOnDesktop` opens at the dialog's current screen position and
returns whether a desktop window is available. Use
`Host.FloatOnDesktop(Dialog, GuiPoint(X, Y))` to choose another position.
Setting `FloatScope:=gtfsWorkspace` recalls the dialog and disables further
tear-off. Desktop placement requires a windowed dialog in its normal state
with `Align = gaNone`. Modal dialogs keep their owner's input blocked while
detached. Opening a newer modal temporarily hides blocked desktop dialogs so
the newer modal stays reachable. Closing it reveals them again. Native close and the
skinned dialog buttons deliver their usual `ModalResult` and `OnClose`
through the original parent.

Pass SDL events from **all** windows to `Host.ProcessEvent` and call
`Host.Render` each frame. Handle the main window's close request by its ID.
The host routes dialog and palette input and close events and presents its desktop peers.
A desktop palette has its own focus and popup context. Closing it hides it
and preserves its contents. Set `Visible:=True` to reopen it in the workspace.
Destroying the original workspace also destroys its detached palettes.

Drawing uses an offscreen target on the main renderer, then copies the pixels
to the utility window. This preserves application textures, font caches and
custom control rendering across detachment, with one surface readback per
visible desktop window per frame. When reapplying a theme by traversing the
main control tree, also apply it to detached dialogs and palettes.

## Property inspector

`TGuiPropertyInspector` arranges editable values in a scrolling column with
aligned labels and a reset arrow on each row. Import `PasSDL3.GUI` or
`PasSDL3.GUI.Controls` for the whole API. The control itself lives in
`PasSDL3.GUI.Controls.Inspector`.

```pascal
Inspector:=TGuiPropertyInspector.Create;
Panel.Add(Inspector);
Inspector.Bounds:=GuiRect(0, 0, 320, 240);
Inspector.LabelWidth:=72;
Inspector.RowHeight:=28;
Section:=Inspector.AddSection('Appearance');
Section.Animated:=True;
Inspector.AddText(Section, 'caption', 'Caption', 'Title');
Opacity:=Inspector.AddNumber(Section, 'opacity', 'Opacity', 100, 0, 100, 1);
Opacity.Suffix:='%';
Inspector.AddColor(Section, 'fill', 'Fill', GuiColor(29, 73, 90));
Inspector.AddChoice(Section, 'mode', 'Image', ['Scale', 'Fit'], 0);
Inspector.AddBoolean(Section, 'visible', 'Visible', True);
Inspector.OnChange:=PropertyChanged;
```

Each section is a [TGuiExpander](#expanders). Collapsing it moves the
following sections up. Keyboard focus scrolls the active editor into view.
Use `SetPropertyVisible` to remove a row from the layout temporarily or
`SetPropertyEnabled` to disable both its editor and reset action.

| Method | Editor returned | Value |
|---|---|---|
| `AddText` | `TGuiEdit` | `Text` |
| `AddNumber` | `TGuiNumericEdit` | `Value` within the supplied minimum and maximum |
| `AddColor` | `TGuiColorPicker` | `SelectedColor` including alpha |
| `AddChoice` | `TGuiSegmentedButton` | Zero-based `SelectedIndex` for a single choice |
| `AddBoolean` | `TGuiToggleSwitch` | `Checked` |

The inspector owns its sections and editors. To supply a preconfigured editor
of one of these types, pass it unparented to `AddProperty`. The inspector uses
the editor's `OnChange` to forward changes to `Inspector.OnChange`. The handler
receives the **editor** as `Sender`, with the property key in `Sender.Name`.
Keys must be nonempty and unique across sections, ignoring case.
`FindEditor(Key)` and `ResetButton(Key)` return `nil` for unknown keys.

`ResetProperty(Key)` invokes the same action as the arrow. The helper methods
use the initial value as the default. A preconfigured numeric editor keeps
its own `DefaultValue`. When binding a new object, call `BeginUpdate`, load
the fields, then call `CaptureDefaults` to use the current values for future
resets. Pair each update with `EndUpdate` in a `finally` block. Updates nest and
suppress forwarded changes. For plain text, `TGuiEdit.LoadText` silently starts
a fresh edit history so Undo cannot bring back the previous object's caption.

The Delphi XML loader uses each editor's `name` as the key. An omitted
`label` uses that key. Numeric rows accept an explicit `defaultValue`.

```xml
<propertyinspector labelWidth="72" rowHeight="28">
  <expander caption="Appearance">
    <edit name="caption" label="Caption" text="Title"/>
    <numericedit name="opacity" label="Opacity" value="80" defaultValue="100" suffix="%"/>
    <colorpicker name="fill" label="Fill" selectedColor="#1D495A"/>
    <segmentedbutton name="mode" label="Image" items="Scale|Fit" selectedIndex="0"/>
    <toggleswitch name="visible" label="Visible" checked="true"/>
  </expander>
</propertyinspector>
```

### Binding a designer layer

[The Test Lab example](../Examples/01_test_lab/TestLab.Designer.pas) binds
one selected layer at a time and captures defaults when the selection changes.
For an undoable edit, clone the current element, modify its bounds, caption,
opacity, colours or image mode, then call
`Surface.TryApplyElementProperties(Element, Values, Group)`. Free the clone
afterwards. Both IDs must match. A locked layer, read-only surface, unchanged
values or a rejected move returns `False`. Use the separate layer commands
for visibility and locking.

Leave `Group` at zero for individual undo steps. Reuse a nonzero value for
consecutive changes to one element during a drag or typing session, then use
a new value for the next gesture. After undo or redo, look up the element
again by ID because the surface restores a model snapshot.

## Expanders

`TGuiExpander` groups controls under a collapsible header. It is exported by
`PasSDL3.GUI.Controls.Containers` and both public facades. The Studio inspector
uses three expanders in a vertical stack inside a scroll box.

```pascal
Sections:=TGuiTransparentStackPanel.Create;
Scroll.Add(Sections);
Sections.Bounds:=GuiRect(0, 0, 360, 0);
Sections.Spacing:=0;

Audio:=TGuiExpander.Create;
Sections.Add(Audio);
Audio.Caption:='Audio configuration';
Audio.Animated:=True;
Audio.Content.Padding:=GuiBoxLTRB(0, 0, 0, 12);

Channel:=TGuiEdit.Create;
Audio.Add(Channel);
Channel.Bounds:=GuiRect(12, 8, 220, 24);
Channel.Text:='Channel 1';

Reset:=TGuiButton.Create;
Audio.HeaderActions.Add(Reset);
Reset.Bounds:=GuiRect(0, 0, 60, 22);
Reset.Caption:='Reset';
Reset.OnClick:=ResetAudio;
```

`Add` places children in the owned `Content` panel. Body coordinates start
just below the header. `HeaderActions` is a right-aligned horizontal stack.
Give buttons a width and height and the stack positions them. Actions stay
available when the section is closed and have their own click and focus
behaviour. `Clear` frees the children in both panels.

| Setting | Default | Behaviour |
| --- | --- | --- |
| `Expanded` | `True` | Change directly or call `Toggle`. Hidden controls keep their values. |
| `HeaderHeight` | 32 | Positive height in logical GUI units. `HeaderRect` returns the absolute header bounds. |
| `ContentHeight` | −1 | Measure visible children automatically. Set a nonnegative height for a fixed body, including a client-aligned child. |
| `Animated` | `False` | Enable a smooth height transition and rotating chevron. Turning it off settles the section immediately. |
| `AnimationDuration` | 160 | Positive duration in milliseconds. `Animating` reports a transition in progress. |

Leave `AutoSize` enabled for vertical stacks or top- and bottom-aligned
sections. The next layout pass moves neighbouring controls and recomputes
the enclosing scroll range. A parent using absolute coordinates keeps
siblings at their assigned positions. Keep painting during transitions.
A second toggle reverses the motion from its current height.

Click the caption or chevron, or press Space or Enter on the focused header.
Left collapses and Right expands. Tab visits the header, its actions, and
then the expanded fields. Collapsing closes body popups and moves focus from
a body field to the header. The body ignores input during animation.
`OnChange` fires once when the target state changes, including programmatic
changes. `OnClick` reports header activation.

The Delphi XML loader places ordinary children in the body. Wrap independent
header controls in `headerActions`. Initial state is applied without animation.

```xml
<expander caption="Audio configuration" width="360" headerHeight="32"
          contentHeight="44" expanded="false" animated="true" animationDuration="160">
  <headerActions>
    <button name="resetAudio" caption="Reset" width="60" height="22"/>
  </headerActions>
  <edit name="channel" x="12" y="8" width="220" height="24"/>
</expander>
```

## Segmented buttons

`TGuiSegmentedButton` joins equal-width choices into one Tab stop. Import
`PasSDL3.GUI.Controls.Buttons` or either public facade. The strip uses the
button theme, shares dividers, and rounds only the outer corners.

```pascal
TagChoice:=TGuiSegmentedButton.Create;
Panel.Add(TagChoice);
TagChoice.Bounds:=GuiRect(16, 16, 290, 20);
TagChoice.AddItem('Good take');
TagChoice.AddItem('Untagged');
TagChoice.AddItem('Rejected');
TagChoice.SelectedIndex:=1;
TagChoice.OnChange:=TagChanged;
```

By default the first enabled item is selected. One choice stays selected
while any item is enabled. Set `MultiSelect:=True` before adding items to
start with an empty selection. Set `Selected[I]` to toggle individual choices.
Switching back to single selection keeps the focused choice if selected,
then prefers the first selected item, then the focused enabled item.

| Input | Single selection | Multiple selection |
| --- | --- | --- |
| Press and release on the same segment | Select it | Toggle it |
| Left / Up or Right / Down | Select the previous or next choice, wrapping at either end | Move focus only, with the same wrapping |
| Home / End | Select the first or last enabled choice | Focus the first or last enabled choice |
| Space / Enter | Activate the current choice | Toggle the focused choice |

Indices start at zero. `SelectedIndex` reads the first selection or `-1` for
none. Assigning an enabled index selects it alone, even in multi-select mode.
Assign `-1` to clear multiple selections. Setting `ItemEnabled[I]:=False`
removes that choice from the selection and skips it during navigation.
Moving items in `Items` preserves their enabled and selected states and
leaves `Items.Objects` available for application data.

`FocusedIndex` identifies the keyboard target. `SegmentRect(I)` and
`SegmentAtPoint(Point)` use absolute GUI coordinates and include disabled
items. A point outside the strip returns `-1`. `OnChange` reports changes to
the set of selected indices. `OnClick` fires on activation, including a click
on the already selected choice. Arrow navigation alone never fires `OnClick`.

The Delphi XML loader accepts a single index or, with `multiSelect="true"`,
a `selected` flag per item. The optional `itemEnabled` flags also follow item
order. A disabled item cannot be selected.

```xml
<segmentedbutton items="Good take|Untagged|Rejected" selectedIndex="1"/>
<segmentedbutton items="Red|Green|Blue|Alpha" multiSelect="true"
  selected="true|false|true|false" itemEnabled="true|true|true|false"/>
```

## Notification center

![Timed notice and export retry](images/test-lab-notifications-studio.png)

Add a `TGuiNotificationCenter` as the last child of the panel you want to
cover. Anchor it to the desired corner. Clicks in empty areas pass through.
Allow 48 logical units per single-line notice with a gap of 6 between cards.

```pascal
Notices:=TGuiNotificationCenter.Create;
Panel.Add(Notices);
Notices.Bounds:=GuiRect(420, 12, 360, 210);
Notices.OnAction:=RetryExport;
Notices.Post('Project saved', gnkInfo);
RetryID:=Notices.Post('Media export failed', gnkError, 0, 'Retry');
```

`Post` returns a stable ID for `Dismiss(ID)`. The newest notice appears
first. Choose `gnkInfo`, `gnkSuccess`, `gnkWarning` or `gnkError`.
Timeouts are milliseconds since posting, defaulting to 4000. Zero keeps a
notice until dismissal. Expired entries are removed on paint, input or
query, even when another control has focus. Each timed card has a countdown
line. Use the wheel or Up/Down to reach overflow, Delete or the cross to
dismiss, and Enter or Space to activate. An action removes its card before
calling `procedure RetryExport(Sender: TGuiControl; AID: UInt64)`, so the
handler can safely post a result. `DismissAll` clears the stack.

Delphi XML accepts `<notificationcenter defaultTimeout="2500"/>`.
Attach callbacks and post notices from code.

## Timecode editor

Use `TGuiTimecodeEdit` for a non-negative, zero-based frame position.
Click a field or use Left/Right and Home/End. Type two digits to advance,
Enter to accept one digit, Escape to discard it or Up/Down to step.
The wheel steps the field under the pointer.

```pascal
Edit.SetFrameRate(30000, 1001, True);
Edit.FrameNumber:=1800;                 // 00:01:00;02
Timeline.PlayheadTime:=Edit.Milliseconds;  // 60060
Edit.Milliseconds:=Timeline.PlayheadTime;
```

The default is 25 fps. Supply an exact rational rate between 1 and 99 fps
with denominator 1..10000. Rate changes retain the frame number when it
fits. Both conversions round to the nearest unit. Positions saturate at
99:59:59 and the last frame of that second. Use a guard when binding
`OnChange` to a timeline that also updates the editor. See
`TestLab.Timeline.pas` for the two-way binding.

Drop-frame mode accepts 30000/1001 or 60000/1001. It skips the first two
or four labels at each minute except multiples of ten. Stepping crosses
those gaps automatically. `TrySetTimecode` strictly validates
`HH:MM:SS:FF` or `HH:MM:SS;FF` without changing the value on failure.
Delphi XML accepts a `frame` number or an explicit label.

```xml
<timecodeedit numerator="30000" denominator="1001" dropFrame="true" timecode="00:01:00;02"/>
```

## Curve editor

![Opacity preview and tangent handles](images/test-lab-curves-studio.png)

Use `TGuiCurveEditor` with normalized time and value coordinates from 0 to 1.
Scale the result from `Evaluate` to the parameter's units. Outside the keys it
holds the nearest endpoint. An empty curve returns zero.

```pascal
Curve.AddPoint(0, 0.1);
Curve.AddPoint(0.5, 0.8, gciLinear);
Curve.AddPoint(1, 0.4);
Curve.SetTangent(0, False, GuiPoint(0.25, 0.1));
Curve.SetTangent(1, True, GuiPoint(0.4, 0.8));
Curve.ShowPreview:=True;
Curve.PreviewTime:=0.3;
Opacity:=Curve.Evaluate(Curve.PreviewTime);
```

`AddPoint` selects the inserted point and returns its sorted index or -1
for a duplicate time. Indices change on insert and delete. The minimum
spacing is 0.0001. `MovePoint` prevents crossing. `SetInterpolation`
changes the segment starting at the given index to `gciHold`, `gciLinear`
or `gciBezier`. Tangents use absolute curve coordinates, with the Boolean
argument selecting the incoming handle when true. Read `Points[I]` to
inspect them. Listen to `OnChange` for edits and `OnSelect` for selection.

Double-click to add a key, drag a point or its handles, and use Alt to
bypass grid snapping. Left/Right selects adjacent points. Delete removes
the selection. Escape cancels a drag. Middle-drag pans, the wheel zooms
at the pointer and Home resets the view.

Delphi XML configures the view. Add data with the same API after loading.

```xml
<curveeditor gridDivisions="10" snapEnabled="true" showPreview="true" previewTime="0.35"/>
```

## Node editor

![Typed sockets in the visual audio example](images/test-lab-nodes-studio.png)

Use `TGuiNodeEditor` to edit the structure of a graph. The editor owns
all nodes, sockets and links. Keep node references until `DeleteNode`,
`DeleteSelected` or `ClearGraph`. Applications provide node creation
commands and consume the resulting graph. The Test Lab audio example
demonstrates routing visually and does not play audio.

```pascal
Mic:=Graph.AddNode('Microphone', 40, 90);
Bus:=Graph.AddNode('Mix bus', 320, 130);
Audio:=GuiColor(75, 201, 188);
Mic.AddOutput('Voice', 'audio', Audio);
Bus.AddInput('In', 'audio', Audio);
Graph.Connect(Mic, 0, Bus, 0);
```

Socket indices are zero-based on each side. `CanConnect` and `Connect`
require different nodes in this graph, a free input and matching
case-sensitive type strings. A single output can feed several inputs.
Socket colours help identify types. The host decides whether to evaluate
cyclic graphs. Use `Nodes[I]`, `Links[I]`, `NodeCount` and `LinkCount`
to inspect the result. `OnChange` reports graph edits and `OnSelect`
reports selection. Drag between sockets in either direction. A green
preview indicates a valid connection and a red one indicates rejection.
Right-click a socket to remove all links on it, or call `Disconnect(I)`.

Ctrl-click or Shift-click adds to the selection. Ctrl+G groups selected
nodes and Ctrl+Shift+G ungroups them. Dragging a group moves its members.
Delete removes the selection and its links. Escape cancels a drag.
Middle-drag pans, the wheel zooms at the pointer and Home resets the view.
`ScreenToGraph` converts context coordinates into node coordinates.
`GraphToScreen` and `SocketPosition` return context coordinates.

Delphi XML accepts `<nodeeditor gridSize="24" showGrid="true"/>`.
Populate the graph in code after loading.

## Shared selection and virtual rows

Assign one application-owned `TGuiSelection` to any combination of list boxes,
image lists, list views, trees, thumbnail lists and data grids. Freeing the
model detaches the views. Leaving `Selection` unset preserves the original
single-selection and list-view multi-selection APIs.

```pascal
Selection:=TGuiSelection.Create;
Gallery.Selection:=Selection;
Grid.OnItemKey:=AssetKey;
Grid.Selection:=Selection;
Selection.Select('Headland');
```

`AssetKey(Sender: TGuiControl; AIndex: Integer): String` must return the same
nonempty case-sensitive ID as the gallery. Use `OnItemKey` on both views for
duplicate or editable captions. Default keys are item text, thumbnail caption,
first list-view cell, or decimal **source** row number in a grid. The callback
receives the original grid source index, local tree node index, or current
item index in other controls. Use the record ID from the provider when it
reorders items. An empty key skips loading rows.

`SelectedIndex` or `SelectedRow` tracks the local cursor. Use
`IsSelected(Index)` for the highlight, `Selection.Contains(Key)` for identity
and `Selection.CopyTo(Strings)` for an unordered snapshot. `Select`, `Add`,
`Remove`, `Toggle` and `Clear` change the model directly. Observe `Revision`
for changes including box selection. Filtered keys stay selected until removed.
List-view `SelectedIndices` and `SelectedCount` cover only rows in the view.

Ctrl-click or Ctrl+Space toggles a key. Shift extends a range in visible
order, Ctrl+Shift adds a range and Ctrl+arrows move the cursor independently.
Drag with the left button for a rectangle, hold at the top or bottom to scroll,
and press Escape to restore the previous set. Row reordering, content dragging,
tree expanders and editable Boolean cells have their own gestures. The
[Test Lab gallery](../Examples/01_test_lab/TestLab.Gallery.pas) keeps the
selected stills while searching.

For a plain list box or tree use `SetVirtualRows(Count, ReadItem)`.
`ReadItem(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem` can return
`GuiVirtualItem(Key, Caption)`. A virtual tree provides a flattened sequence of
visible nodes with `Level`, `ParentIndex`, `HasChildren` and `Expanded`.
Supply the third argument `Expand(Sender: TGuiControl; AIndex: Integer; AExpanded: Boolean)`
to update this sequence and call `SetVirtualRows` again with the new count.
Use `ItemCount` and `ItemText` on lists and `NodeCount` and `ReadItem` on trees.
`Items` and `Nodes` still hold the local data, restored with `SetVirtualRows(0, nil)`.
Painting reads visible items. Range selection enumerates the selected records
and can scan the view to relocate an anchor after a reorder.

## Data grid

`TGuiDataGrid` lives in `PasSDL3.GUI.Controls.DataGrid`. Define columns before
adding rows. Each row supplies one string per column. `ggdText` accepts free
text, `ggdInteger` parses 64-bit integers, `ggdFloat` accepts finite numbers
with a decimal point and `ggdBoolean` accepts True, False, 1 or 0.

```pascal
Grid:=TGuiDataGrid.Create;
Parent.Add(Grid);
Grid.AddColumn('Clip', 240, ggdText, True);
Grid.AddColumn('Frames', 100, ggdInteger);
Grid.AddColumn('Gain', 100, ggdFloat);
Grid.AddColumn('Include', 88, ggdBoolean);
Grid.AddRow(['Last light', '180', '-3.5', 'True']);
Grid.SortByColumn(1, gsdDescending);
Grid.SelectCell(0, 1);
```

Click headers to toggle stable sorting and drag dividers to resize. Column
widths start at 32 pixels or more. The last column fills spare space and the
grid scales the widths to fit a narrower viewport. Set `Filter` to match a
case-insensitive substring in any column. Use `SortByColumn(-1)` to return
to source order.

`SelectedRow`, `SelectCell` and `CellRect` use **view** indices. Use
`SourceRow(Grid.SelectedRow)` to obtain a **source** index for `Cells` or
`TrySetCell`. All indices start at zero. No selection yields -1. `RowCount`
counts source rows and `VisibleCount` counts rows after filtering, including
those outside the viewport.

Double-click, Enter or F2 opens an editor. Press Enter to commit or Escape
to cancel. Invalid submissions keep the editor open for correction. Leaving
the editor commits a valid value and discards an invalid one. Click a boolean
or press Space to toggle it. Setting `OnActivate` gives the host control of
Enter and double-click. Use `ReadOnly` for the whole grid or the fourth
argument to `AddColumn` for one column.

`SetVirtualRows(Count, ReadCell, WriteCell)` replaces stored rows. The
read callback receives `(Sender, SourceRow, Column)` and returns a string.
The optional write callback takes the same arguments plus `const AValue: String`
and returns True after storing a valid edit. Omit it for read-only access.
Call `Refresh` when the backing data changes and set the source again when
the count changes. Keep callbacks synchronous and avoid modifying the grid
while it obtains values. Unsorted, unfiltered scrolling reads only viewport
rows. Local filtering and sorting scan the source and build a row index.
For remote or expensive datasets assign `OnQuery(Sender, Filter, SortKeys)`.
This sends an initial query and a new one after each change. While assigned,
the grid uses the returned provider order directly. Call `SetVirtualRows` with
the new row count and reader. Return stable IDs from `OnItemKey` to preserve
selection.

### Asynchronous grid pages

`Grid.SetPagedRows(Count, FetchPage)` connects a read-only provider. Add the
columns first. The default cache holds 32 pages of up to 32 rows × 8 columns.
Pass the last three arguments to change the row size, column size and page
limit. Size the cache for the viewport plus any frozen strips. A miss queues
a request only for a page containing a requested cell. Eviction uses least
recent access and cancels outstanding requests for the evicted page.

The callback receives `const ARequest: IGuiPageRequest` on the UI thread.
Copy the interface into your worker queue and return promptly. Keep the
callback owner alive while the grid uses the provider. Workers can read
`FirstRow`, `RowCount`, `FirstColumn`, `ColumnCount`, `Filter` and `SortKeys`.
Return exactly `RowCount * ColumnCount` strings in row-major order with
`Complete(Values)`, or call `Fail(Message)`. An invalid shape, a cancelled
request or a second completion returns False. Check `Cancelled` during
expensive work. The interface remains safe to release after the view closes.
Use `cthreads` first in the FPC Linux program uses list for threaded builds.

The next paint calls `Grid.Pages.ApplyPending` on the UI thread. You can also
call it explicitly there and request a repaint for a desktop window using
on-demand rendering. Loading cells show a placeholder and failed cells show
the provider message. Call `Grid.Pages.RetryErrors` to requeue failed pages on
demand. Changing a query, calling `Refresh`, replacing the source or freeing
the grid cancels old requests. Use `OnQuery` to replace the provider count
when filtering changes it. Providers own sorting and filtering.

See the [real worker test](../Tests/PageTests.dpr) and the [delayed Test Lab
provider](../Examples/01_test_lab/TestLab.Desktop.pas).

### Column layouts and cell editing

Reading `Grid.ColumnLayout` or `ListView.ColumnLayout` opts into a scrollable
layout owned by that control. Existing views retain their fit and resize rules
until you opt in. Define the schema with `AddColumn` on the control.
The layout indexes columns by their original source index, even after a move.

```pascal
Layout:=Grid.ColumnLayout;
Layout.ID[0]:='clip-id';
Layout.ID[1]:='frames';
Layout.Width[1]:=128;
Layout.Move(1, 0);
Layout.Visible[2]:=False;
Layout.FrozenRows:=1;
Layout.FrozenColumns:=1;
Saved:=Layout.Save;
// Store Saved with the workspace, restore after defining the columns.
Layout.Restore(Saved);
Grid.SortByColumns([GuiSortKey(0), GuiSortKey(1, gsdDescending)]);
```

By default captions identify columns. Set explicit unique IDs for translated,
repeated or edited captions. `Save` returns versioned text with order, visibility,
width and freeze counts. `Restore` ignores removed IDs, appends new columns
and rejects invalid entries before applying changes. To show a hidden
column again, set `Layout.Visible[Index]:=True`. The control keeps space for
one scrolling row and at least 32 horizontal units as it shrinks.

Drag a header to move it, drag a divider to resize or Shift+wheel to scroll
sideways. Shift-click a header to add or reverse a secondary sort. Sort ties
keep source order in grids and previous order in list views. Only visible
grid cells are read while painting, including partially visible cells and
the frozen strips. The synchronous reader does no additional overscan.

For `TGuiListView`, enable `Editable` and double-click a cell, press F2 or
call `BeginEdit(Row, Column)`. The first edit creates a reusable child edit.
Return False from `OnValidateCell` to reject a draft. `CommitEdit` and
`CancelEdit` restore focus. Leaving a cell commits valid text and discards
invalid text. Scrolling the editor out of view cancels it. `OnCellChange`
fires after a successful commit. `CellRect` uses row -1 for a header.
XML supports `columnLayout`, `frozenRows`, `frozenColumns`, column `id`
and `visible` on both tables, plus `editable` on a list view.

```xml
<datagrid filter="Coast">
  <column caption="Bin" readOnly="true"/>
  <column caption="Frames" type="integer" width="100"/>
  <row c0="Coast" c1="120"/>
</datagrid>
```

![Typed clip rows in the Studio theme](images/test-lab-grid-studio.png)

## Hotkey editor

Focus `TGuiHotkeyEdit` to capture a key with Ctrl, Alt or Shift. Menu keys
such as Alt+F and F10 reach the focused editor first. Modifier keys alone
leave the binding unchanged. Escape abandons a pending combination. Tab
moves focus. Delete, Backspace and the clear button remove the shortcut.

Use `SetShortcut(112, [gemCtrl, gemShift])` for Ctrl+Shift+P or
`ClearShortcut` to unassign it. Read `KeyCode`, `Modifiers` and
`ShortcutText` from `OnChange`. The application decides where to register
and dispatch the shortcut. Delphi XML accepts
`<hotkeyedit key="112" ctrl="true" shift="true"/>`.

## Tag editor

`TGuiTagEdit` extends the search editor. Set `Suggestions` for autocomplete,
type a value and press Enter to add it. Use Down and Enter to accept a
suggestion. Empty input allows Left and Right to select tags and Delete or
Backspace to remove the selection. Clicking a tag's cross also removes it.
Selecting earlier tags reveals them when space is limited.

`Text` is the pending input. Use `AddTag('Coast', GuiColor(46, 106, 164))`
for an explicit colour or omit the colour to use `DefaultColor`. Blank and
duplicate entries return -1. Inspect `Count`, `Tags[I]` and `TagColors[I]`
in `OnTagsChanged`. Call `RemoveTag(I)` or `ClearTags` to delete entries.
Delphi XML accepts `<tagedit tags="Red|Blue" tagColor="#2255AA" suggestions="Green|Yellow"/>`.

## Breadcrumb

Populate `TGuiBreadcrumb.Items` in root-to-leaf order. Click a segment or
use Left, Right, Home and End followed by Enter or Space. On a narrow path,
open the leading dots or press Left on the first visible segment to choose
one of the `HiddenCount` ancestors. `OnNavigate` receives the control and
`SelectedIndex` identifies the original segment even for overflow choices.
Call `Navigate(I)` for the same action from code. The host can replace
`Items` when the path changes. Delphi XML accepts
`<breadcrumb items="Home|Projects|Media"/>`.

## Command palette

Embed `TGuiCommandPalette` in a panel or open it with `Context.ShowModal(Palette)`
and call `Palette.StartSearch`. Register each command with a unique ID.
The shortcut string is a search term and display hint. Dispatch the ID in
`OnExecute(Sender: TGuiControl; const AID: String)`.

```pascal
Palette.AddCommand('approve', 'Approve clip', Hotkey.ShortcutText, 'tag green');
Palette.AddCommand('archive', 'Archive clip');
Palette.CommandEnabled[1]:=False;
Palette.OnExecute:=ExecuteCommand;
```

Every search word must occur in the caption, keywords or shortcut. Use
Up, Down, Page Up or Page Down to move between available results. Enter or
a click invokes the selected command. Escape clears search and calls
`OnCancel`. Modal use closes the palette and restores focus on execution
or cancellation. The inline demo stays open for repeated commands.

```xml
<commandpalette>
  <command id="approve" caption="Approve clip" shortcut="Ctrl+Enter" keywords="tag green"/>
  <command id="archive" caption="Archive clip" enabled="false"/>
</commandpalette>
```

![Test Lab commands, coloured tags, breadcrumb and shortcut editor](images/test-lab-commands-studio.png)

## File browser

`TGuiFileBrowser` combines a directory tree, an Up button, a breadcrumb,
a read-only details grid and a thumbnail list. Set `Directory` to open a
folder or use `OpenDirectory(Path)` to handle failures via a Boolean result
and `LastError`. Failed navigation keeps the previous directory and entries.
`Refresh` reloads the current directory. Enumeration runs synchronously and
covers the current folder only. The tree shows ancestors and immediate
subfolders. Narrow layouts hide the tree and keep the breadcrumb.

Set `View` to `gfvDetails` or `gfvThumbnails`. Sorting the details grid
leaves `Entries` in source order. `SelectedIndex` addresses that array in
both views. `SelectedPath` is empty without a selection. Use `OnNavigate`
for successful directory changes and `OnSelect` for selection changes.
Enter and double-click open folders. For a file, they trigger `OnOpen`
and the application decides how to handle the path.

Assign `OnThumbnail(Sender: TGuiControl; const AFileName: String): TGuiDrawable`
to supply previews. The browser requests each file when its tile first
paints and reuses the result until navigation, refresh or callback replacement.
Return `GuiEmptyDrawable` for a file type badge. The host owns textures and
keeps them alive for as long as their tiles can draw them. The
[Test Lab example](../Examples/01_test_lab/TestLab.Desktop.pas) releases
cached previews on navigation and destruction. Delphi XML accepts
`<filebrowser directory="." view="thumbnails"/>`.

![File browser with a directory tree, breadcrumb and thumbnail selection](images/test-lab-files-studio.png)

## Calendar and date picker

`TGuiCalendar` displays a Monday-first month. `TGuiDatePicker` combines an
editable ISO date field with its own calendar. Configure the same rules on
either an inline calendar or `Picker.Calendar`. For example, with a new picker,
set the selection before disabling days so the disabled dates fall outside
the current selection.

```pascal
Picker.Calendar.SetLimits(EncodeDate(2028, 1, 1), EncodeDate(2028, 12, 31));
Picker.Calendar.RangeMode:=True;
Picker.Calendar.TrySelect(EncodeDate(2028, 2, 14), EncodeDate(2028, 2, 18));
Picker.Calendar.DisableDate(EncodeDate(2028, 2, 22));
```

- `TrySelect` orders the two endpoints and rejects a range containing any
  disabled day. The previous selection survives rejection. Use
  `DisableDate(Day, False)` to restore availability. The selected dates are
  inclusive. Read `SelectedDate` and `EndDate` on the calendar.
- Choose two dates in range mode. Arrow keys move the cursor, Page Up and
  Page Down move by month, and Enter or Space chooses a day. Escape cancels a
  pending range. Use `RangePending` to distinguish a first click from a commit.
- In the field, type `2028-02-14 .. 2028-02-18` or a single date. Enter calls
  `Commit` and submits a valid selection. F4 or Alt+Down opens the popup.
  Escape restores the committed text. Subscribe to the picker's `OnChange`
  and `OnSubmit`. Its internal calendar uses its own event slots to sync the field.

The following XML examples are individual control fragments for the Delphi
loader. The corresponding Pascal APIs are available on Delphi and FPC.

```xml
<calendar date="2028-02-29" minDate="2028-01-01" maxDate="2028-12-31"/>
<datepicker date="2028-02-14" range="true" endDate="2028-02-18"
            disabledDates="2028-02-22|2028-02-23"/>
```

## Time picker

`TGuiTimePicker.Time` holds a time of day. `TrySetTime` accepts 24-hour
`HH:MM:SS` text and `TimeText` returns the formatted value. Click a segment
or use Left and Right, then type two digits. Enter accepts one pending digit.
Escape discards that digit. Up, Down and the wheel step the selected unit
with midnight rollover. For frames and drop-frame rules use the
[timecode editor](#timecode-editor).

```xml
<timepicker time="09:30:00"/>
```

## Font picker

`TGuiFontPicker` lists the font names supplied by your application. Register
those names with the renderer first. Bind `OnResolveFont` to the SDL_ttf
collection to create and cache size and style variants from file-backed
fonts. Keep the collection alive while the picker uses it. You can also
supply your own resolver. Without one, the preview uses the family name.

```pascal
Picker.AddFamily('body');
Picker.AddFamily('mono');
Picker.OnResolveFont:=Fonts.ResolveFont;
Picker.PreviewText:='Northern Lights';
Picker.SelectFont('body', 32, True, False);
```

Read `Family`, `PointSize` (6–144), `Bold`, `Italic` and `PreviewFont`
from `OnChange`. Assign the resolved `PreviewFont` to another control's
`FontName` to use the same face. Bind the resolver after loading from XML.

```xml
<fontpicker families="body|mono" family="body" size="32" bold="true"
            italic="false" preview="Northern Lights"/>
```

![Production calendar, shoot dates, call time and title preview](images/test-lab-pickers-studio.png)

## Chat box

`TGuiChatBox` displays a conversation. Import `PasSDL3.GUI.Controls.Chat` or
either public facade. Your application supplies the messages, display times
and receipt updates on the UI thread. The control keeps the history in memory.
Networking, storage and the choice of composer belong to the host application.

```pascal
Chat:=TGuiChatBox.Create;
Chat.Bounds:=GuiRect(16, 16, 540, 360);
Chat.Caption:='Start a conversation';
Parent.Add(Chat);
GuiApplyTheme(Chat, GuiStudioTheme);
Chat.AddNotice('Today');
Chat.AddIncoming('Can you send a preview?', 'Maya', '09:41');
Index:=Chat.AddOutgoing('Uploading it now.', '09:42', gcsSent);
Chat.SetStatus(Index, gcsDelivered);
```

All three add methods return a zero-based index. Read `Messages[Index]` for
`Text`, `Sender`, `TimeText`, `Direction` and `Status`. Adjacent messages
with the same direction and sender share a header and tail. A notice starts
a new group. `SetStatus` accepts outgoing indices only. Use `gcsNone` to
hide the checks, `gcsSent` for one check, `gcsDelivered` for two checks or
`gcsRead` for two blue checks. `Clear` releases the history and resets selection
and scrolling. The empty view displays `Caption`.

Bind a `TGuiEdit.OnSubmit` and a button's `OnClick` to the same handler.
For example, the handler can append the draft and clear the editor.

```pascal
if Trim(Draft.Text) = '' then Exit;
Chat.AddOutgoing(Draft.Text, FormatDateTime('hh:nn', Now), gcsSent);
Draft.Text:='';
Chat.ScrollToBottom;
```

In `TGuiEmojiPicker.OnPick`, call `Picker.InsertSelected(Draft)` to insert
at the caret. Set `Chat.EmojiFontName` to a registered larger font for messages
containing one to three emoji. Mixed text and emoji use `FontName`.
`DetailFontName` sets the font for timestamps and date dividers.
Use `SenderFontName` for names and initials. It defaults to the detail font.

Named senders get a consistent colour and a circular initial at the start of
each group. The avatar uses the first complete grapheme of the sender name.
Set `ShowAvatars` to false to reclaim that space. The control also hides
avatars automatically below 240 units of available content width.
Set `ShowPattern` to true for the subtle background used in Test Lab.
The default background is plain. Use `ShowTails`, `IncomingColor` and
`OutgoingColor` to customise the bubbles. A zero alpha restores automatic
colouring for that direction.

The transcript follows new messages while the reader is at the bottom.
Scrolling up keeps the current offset and counts incoming messages in
`UnreadCount`. Click the count, press End or call `ScrollToBottom` to resume.
Home, Page Up, Page Down, the wheel and the scrollbar navigate the history.
Click a bubble or use Up and Down to select a message. Ctrl+C copies its
original text through the clipboard provider. Escape clears the selection.
`SelectedIndex` is -1 without a selection. After rendering, `MessageRect`
returns the bounds of the bubble body in canvas coordinates. `MessageAt`
also includes the visible tail, so clicking the tip selects the message.

Both `Selectable` and `ShowSelection` default to true.
Set `Selectable` to false to clear the selection and prevent mouse, keyboard
and `SelectedIndex` changes. Scrolling and the unread count still work.
Set `ShowSelection` to false to hide just the outline while keeping selection
and Ctrl+C available. `SelectionColor` overrides the outline on the whole
bubble, including its tail. A zero alpha restores the theme's
`FocusedBorderColor`. In XML, use `selectionColor="auto"` to follow the theme.

The Delphi XML loader also accepts a conversation.

```xml
<chatbox width="540" height="360" showTails="true" showAvatars="true" showPattern="true"
         selectable="true" showSelection="true" selectionColor="#52D3A9"
         detailFont="small" senderFont="heading" emojiFont="large">
  <notice>Today</notice>
  <incoming sender="Maya" time="09:41">Can you send a preview?</incoming>
  <outgoing time="09:42" status="read">Uploading it now.</outgoing>
</chatbox>
```

![Chat with emoji picker and draft editor](images/test-lab-chat-studio.png)

## Rich text

`TGuiRichText` is a selectable, scrollable document viewer. Append plain
text, styled spans and inline drawables in reading order. Handle `OnLink`
to interpret link targets in your application.

```pascal
Notes.AddText('Production notes' + #10, 'large');
Notes.AddImage(Thumbnail, 240, 135, '[Scene preview]');
Notes.AddText(#10);
Notes.AddSpan('Select the title cue', '', GuiColor(108, 183, 252), 'cue');
```

`PlainText` and `SelectedText` include the image description. Drag or
extend the selection with Shift and the arrow keys. Ctrl+A selects all and
Ctrl+C copies plain text. `SetSelection` takes zero-based string offsets and
respects grapheme boundaries. Query `SpanRect` after layout and painting.
Use `Clear` when replacing the document. XML supports spans and line breaks.
Supply image drawables from the host with `AddImage`.

```xml
<richtext>
  <span text="Production notes" font="large"/><br/>
  <span link="cue" color="#6cb7fc" underline="true">Select the title cue</span>
</richtext>
```

## Markdown

Open [Markdown in Test Lab](../Examples/01_test_lab/README.md#markdown) and use
**Jump to heading** in **All elements** to compare syntax and output. Switch to
**Field notes** for a shorter [two-pane example](../Examples/01_test_lab/TestLab.Editors.pas).
A single `TGuiMarkdown` can also switch between
source and rendered views without replacing the document or losing undo history.

```pascal
Notes:=TGuiMarkdown.Create;
Parent.Add(Notes);
Notes.Bounds:=GuiRect(16, 16, 520, 360);
Notes.FontName:='body';
Notes.OnResolveFont:=Fonts.ResolveFont;
Notes.Mode:=gmmVisual;
Notes.LoadText('# Field notes'#10'Meet **at the pier**.'#10'- [ ] Check the tide');
Notes.OnChange:=NotesChanged;
```

The parent owns the control. `Text` and `Lines` always contain the Markdown
source. Save `Text` to preserve the markup. `LoadText` normalizes line endings to
LF, resets undo and scroll state, and skips `OnChange`. Assigning `Text` or
editing interactively refreshes `PlainText` and `Elements` before `OnChange`.
For a live preview, call `Preview.LoadText(Source.Text)` from the source
control's change handler. The example uses a second handler for edits in the
preview. Loading the other pane silently prevents a notification loop.

| Mode | Interaction |
| --- | --- |
| `gmmStatic` | Display and scroll without tab focus, selection or link activation. |
| `gmmText` (default) | Drag, extend with Shift and the arrow keys, copy rendered text or follow a link. |
| `gmmElement` | Click a block or move with Up and Down. Ctrl+C copies the block. Escape clears it. |
| `gmmSource` | Use the memo editor on the raw Markdown. Set `FontName` to `mono` for a fixed-width editor. |
| `gmmVisual` | Edit the rendered text, click a checkbox or Ctrl+click a link. Enter continues a list at the end of an item. Enter again leaves an empty item. |

Switching mode sets `ReadOnly` according to the table. Set it after selecting an
editing mode to lock that view. In visual mode, select text and use **Ctrl+B**
for bold, **Ctrl+I** for italics, **Ctrl+E** for inline code or **Ctrl+Shift+S**
for strikethrough. **Ctrl+1** through **Ctrl+6** set the current heading level
and **Ctrl+0** returns to a paragraph. Toolbar handlers can call
`FormatSelection(gmsHighlight)`, `FormatBlock(gmkTask)`, `ToggleTask(Index)`
or `SetLink(Target)`. Select a full link label and call `SetLink('')` to remove
its destination. These functions return whether the edit was applied.
Use Ctrl+Z and Ctrl+Y to undo and redo.

`SetSelection`, `CaretIndex` and element and run source ranges use zero-based
native string offsets with an exclusive end. `SetPlainSelection` accepts
offsets into the rendered `PlainText`. Both respect grapheme boundaries.
`SelectedText` returns the visible selection except in source mode, where it
includes the syntax. Table cells copy as tab-separated text. Images copy as
their alternative text.

Inspect `Elements[0..ElementCount-1]` for kind, heading or list level, source
range and task location. Each element covers one displayed source line,
including a table row or a line of fenced code. Wrapped lines stay together.
`SelectedElement` is -1 without an element selection. Pass an index to
`SelectElement` or inspect `Runs[Elements[I].FirstRun + J]` for inline style,
destination and image name, with J from zero through `RunCount - 1`.
`ElementRect` and `RunRect` give screen coordinates after layout. The latter
returns the first fragment. Requery indices and bounds after changes.

### Markdown syntax and resources

The parser handles ATX and Setext headings, quotes, numbered and bulleted
lists, indentation, rules, fenced and indented code, emphasis, strong text,
inline code, escapes, numeric and common named entities. It preserves line
breaks. These extensions and resource options start enabled. Remove any set
member to reparse the current document, for example
`Notes.Options:=Notes.Options - [gmoAutoLinks, gmoHighlight]`.

| Option | Effect |
| --- | --- |
| `gmoTables` | Pipe tables with left, center and right alignment |
| `gmoTasks` | Checked and unchecked list items |
| `gmoStrike`, `gmoHighlight` | Double tilde and double equals spans |
| `gmoLinks`, `gmoAutoLinks` | Inline, reference and angle-bracket links, plus optional bare HTTP and HTTPS links |
| `gmoImages` | Inline and reference images supplied by the host |
| `gmoFootnotes` | Jump from `[^id]` to the corresponding single-line `[^id]: …` definition |

Register image names with `Notes.RegisterImage('harbor', Drawable, 320, 180)`
and use `![Harbor](harbor)`. Keep the texture alive while the control can
draw it. `ClearImages` releases registrations. Missing images show alt text.
The control never downloads resources or launches URLs. Handle `OnLink` to
validate and route destinations. Keep the event receivers alive while attached.

With an SDL_ttf font collection, register `body` and `mono` and assign
`OnResolveFont` as above to resolve size, weight and slant. `FontSize` defaults
to 15. Without a resolver the control asks the canvas for `large`, `bold`,
`italic` and `mono` font roles.

Rendered modes add a small inset that shrinks with the view. A line of
registered images is centered and scaled as a group when the images fit at
half size or larger. Otherwise they wrap individually. Image aspect ratios
are preserved. Use `ElementRect` and `RunRect` after layout for hit testing
because headings, blank lines, tables and code use different spacing.

Fenced code shows the language above the first line. The labels `pascal`,
`pas` and `delphi` enable the code editor's Pascal syntax colors. Other
languages use plain monospace text. Language labels are display decorations
and stay out of copied text.

This is a line-oriented Markdown dialect. Inline styles do not span lines.
It does not implement every CommonMark or GitHub Flavored Markdown rule,
HTML rendering, math typesetting or diagrams. HTML tags display as text.
Visual edits modify the underlying source, so typing Markdown can introduce
formatting. Use source mode for structural changes to tables, fences and
nested blocks.

In Delphi XML, supply the source in the element body or the `text` attribute.
Use `mode="static"`, `"text"`, `"element"`, `"source"` or `"visual"`.
With no mode, `readOnly="false"` selects visual editing.

```xml
<markdown mode="visual" width="520" height="360"># Field notes
- [ ] Check the tide</markdown>
```

[Dark](images/test-lab-markdown-dark.png) · [Reactor](images/test-lab-markdown-reactor.png) · [Studio](images/test-lab-markdown-studio.png)

## Code editor

`TGuiCodeEditor` extends `TGuiMemo` with a line-number gutter, lightweight
Pascal syntax highlighting, indentation and nested block folding. Register
a font named `mono` or set `FontName`. Use `LoadText` for a new document
with a fresh undo history. `Text` and `Lines` always contain the source,
including hidden lines.

The active line has a tinted background. Indentation guides follow `IndentSize`
and a folded block shows a compact ellipsis. Syntax colors adapt to light and
dark backgrounds. Explicit `TokenColors` overrides take precedence. The editor
shares the [text field](#text-fields) context menu and caret settings.

- Click a line number to select a line, or its arrow to fold a block.
  `CanFold`, `IsFolded` and `ToggleFold` use zero-based lines. `ExpandAll`
  reveals every block. The editor rebuilds fold information on source edits.
- Tab inserts spaces or indents selected lines. Shift+Tab outdents. Set
  `IndentSize` to 1–16 spaces. Enter carries indentation forward. Escape
  transfers focus to the next control.
- Use `TokenAt` with a zero-based offset and `TokenColors` to inspect or
  style keywords, numbers, strings and comments. The lexer recognises common
  Pascal blocks without compiling or executing the text.

```xml
<codeeditor text="begin&#10;  WriteLn(42);&#10;end." indentSize="2" keywordColor="#7fb9ff"/>
```

[Desktop editor examples](../Examples/01_test_lab/TestLab.Editors.pas)

![A link in illustrated notes selects the matching Pascal cue](images/test-lab-code-studio.png)

## Keyframe editor

`TGuiKeyframeEditor` owns one [curve editor](#curve-editor) per track.
`Tracks[I]` is the curve itself. Its points and the track's diamonds use the
same data. Set `Duration` in milliseconds before adding keys. Curve X is
normalised to the duration, so changing duration scales existing key times.
Use `KeyTime` to read a point in milliseconds.

```pascal
Keys.Duration:=10000;
Keys.SnapInterval:=100;
Track:=Keys.AddTrack('Opacity');
Keys.AddKey(Track, 0, 0, gciLinear);
Keys.AddKey(Track, 2000, 1, gciHold);
Keys.AddKey(Track, 8000, 1, gciBezier);
Keys.AddKey(Track, 10000, 0);
Keys.SelectKey(Track, 2);
```

Select a track to expose its curve, or set `ShowCurve` to False for a
compact view. Double-click a lane to add a key at the evaluated value.
Drag horizontally to retime it within its neighbours. Alt bypasses snapping.
Set `SnapInterval` to zero to disable snapping. Keys 1, 2 and 3 set outgoing
hold, linear and Bézier interpolation. Delete removes the selected key.

Route `OnSeek` to `Timeline.PlayheadTime` and the timeline's
`OnPlayheadChanged` to `Keys.PlayheadTime`. The active curve follows the
playhead. Use `OnSelect` and `OnChange` on the keyframe editor to update
the host's inspector. The editor uses the individual curves' callbacks.

```xml
<keyframeeditor duration="10000" snapInterval="100" playhead="2000" showCurve="true">
  <track caption="Opacity">
    <key time="0" value="0" mode="linear"/>
    <key time="2000" value="1" mode="hold"/>
  </track>
</keyframeeditor>
```

![Title animation tracks sharing keyframes with the editable curve](images/test-lab-keyframes-studio.png)

## Waveform

`TGuiWaveform.SetSamples(Data, SampleRate)` copies a single channel of
floating-point samples, clamps them to −1…1 and builds a peak cache.
The host supplies decoded audio and handles playback. Loading new samples
resets the view, markers, selection and playhead.

```pascal
Wave.SetSamples(Data, 48000);
Wave.AddMarker(48000, 'Intro');
Wave.SelectRange(48000, 96000);
Wave.SetView(0, Wave.SampleCount);
```

- `Playhead`, markers and view positions use zero-based samples.
  `SelectionEnd` and the upper bound of `GetPeak` are exclusive.
  `PlayheadTime` uses milliseconds for exchange with the timeline.
- Click to seek, drag within the waveform to select, or drag the ruler to
  scrub. Right-click toggles a marker. M marks the playhead. Escape clears
  the selection. Observe `OnSeek`, `OnSelect` and `OnMarkersChanged`.
- Scroll to zoom around the pointer, middle-drag to pan and press Home
  to fit. `ZoomAt` uses an absolute canvas X coordinate and a zoom factor.
  XML sets the initial sample rate. Call `SetSamples` with the actual audio.

```xml
<waveform sampleRate="48000"/>
```

## Pan control

`TGuiPanControl.Value` ranges from −1 (left) through 0 (centre) to 1
(right). Set `CenterDetent` to the desired snap distance around zero.
Alt bypasses the detent while dragging. Use Left, Right or the wheel to
adjust, holding Shift for smaller steps. Double-click, Home or 0 resets
the balance. Apply the value to the host's mixer from `OnChange`.

```xml
<pancontrol value="-0.26" centerDetent="0.045"/>
```

![Waveform selection and markers aligned with a timeline and stereo pan control](images/test-lab-waveform-studio.png)

## XY pad

`TGuiXYPad.Value` is a `TGuiPoint` with both components in 0…1. The
origin is at the lower left. Set `GridDivisions` and `SnapEnabled` to
control snapping. Alt bypasses the grid. Shift with an arrow key makes
fine adjustments. Escape cancels a drag. Double-click or Home restores
`DefaultValue`. Use `OnChange` to read both coordinates together.

```xml
<xypad gridDivisions="8" snap="true" valueX="0.625" valueY="0.375"/>
```

## Colour wheel

`TGuiColorWheel` exposes `SelectedColor` for RGB exchange and
`SetHSL(Hue, Saturation, Luminance)` for normalised components.
Hue wraps once per turn. The `Luminance` property represents HSL lightness.
Drag the puck to adjust hue and saturation, then use the slider or mouse
wheel for lightness. Left and Right change hue, Up and Down change saturation,
and Page Up and Page Down adjust lightness. Hold Shift for fine changes.
Double-click or Home restores neutral grey.

```xml
<colorwheel selectedColor="#e7525d"/>
```

## Gradient editor

`TGuiGradientEditor` combines independent colour and opacity lanes.
`Evaluate(Position)` returns a combined RGBA colour at a position in 0…1.
The initial gradient runs from black to white with full opacity. Adding at
an existing position updates that stop. Both endpoints stay fixed.

```pascal
Gradient.AddColor(0, GuiColor(25, 26, 74));
Gradient.AddColor(0.62, GuiColor(231, 82, 93), ggmSmooth);
Gradient.AddColor(1, GuiColor(254, 211, 105));
Gradient.AddOpacity(0, 64);
Gradient.AddOpacity(0.32, 255);
Gradient.SelectStop(gglColor, 1);
```

Double-click above the ramp for opacity and below it for colour. Drag an
interior stop or nudge it with Left and Right. Up and Down switch lanes.
Delete removes an interior stop. Keys 1, 2 and 3 select linear, smooth
or hold interpolation for the interval following the stop. Use `OnSelect`
and `OnChange` to read `Stops[SelectedLane, SelectedIndex]`. The example
links the colour wheel to `SetColor` only when a colour stop is selected.

```xml
<gradienteditor>
  <color position="0" value="#191a4a" mode="smooth"/>
  <color position="1" value="#fed369"/>
  <opacity position="0" value="64" mode="linear"/>
  <opacity position="0.32" value="255"/>
</gradienteditor>
```

[Media editor examples](../Examples/01_test_lab/TestLab.Creative.pas)

![Editing a gradient stop with the colour wheel and XY pad alongside](images/test-lab-grading-studio.png)

## Emoji picker

`TGuiEmojiPicker` is an embeddable panel with a search field, a category
selector, a scrolling grid and a favourite button. Import
`PasSDL3.GUI.Controls.Emoji` or either public facade. Test Lab places it
beside the editors on **Text & editing**.

![Studio emoji picker beside the title and memo](images/test-lab-emoji-studio.png)

```pascal
Picker:=TGuiEmojiPicker.Create;
Panel.Add(Picker);
Picker.Bounds:=GuiRect(590, 12, 394, 452);
Picker.FontName:='inspector';
Picker.EmojiFontName:='emoji-grid';
Picker.Category:=gecSmileys;
Picker.RecentLimit:=24;
Picker.OnPick:=PickEmoji;
```

The example uses a 13-unit font for the interface and a 28-unit font for the
grid. Register the named fonts with your host or use the default font by
omitting the assignments. Apply the theme after creating the picker.

The picker leaves the target editor to the application. Keep a reference to
the last eligible edit or memo when focus moves to the picker. Clear that
reference if the application frees the editor. In a form with a fixed editor,
the handler can simply use that field.

```pascal
procedure TMyForm.PickEmoji(Sender: TGuiControl);
begin
  if TGuiEmojiPicker(Sender).InsertSelected(TitleEdit) then
    Context.SetFocus(TitleEdit);
end;
```

`InsertSelected` calls `TGuiEdit.InsertText` with the complete sequence. It
replaces a selection or inserts at the caret in one undo step. If the editor
is absent, disabled, read-only or lacks room for the entire emoji, the call
returns `False` and preserves the existing text and selection. Use
`SelectedEmoji` and `SelectedName` directly for other kinds of targets.

| Action | Result |
| --- | --- |
| Browse | Choose a group from the dropdown. The nine groups run from `gecSmileys` through `gecFlags`. |
| Type in the search field | Match English names across all groups, ignoring case, or paste a complete emoji. Clearing the search restores the current group. |
| Click a tile or press Enter | Pick the selected sequence, update recent history and fire `OnPick`. Enter in the search field picks the first result. |
| Arrow keys, Home, End, Page Up or Page Down | Navigate the focused grid without picking. |
| Right-click, press Space in the grid or click the star | Toggle a favourite without inserting text. |

`Count`, `EmojiAt(Index)`, `NameAt(Index)` and `SelectedIndex` refer to the
current results. Indices start at zero. An empty grid has index `-1` and
`PickSelected` does nothing. Set `Search.Text` or `Category` to change the view.

Favourites and recent picks are local to the picker instance. Use
`IsFavourite` and `SetFavourite` to inspect or seed favourites. The
`gecRecent` view lists distinct picks newest first. `RecentLimit` defaults to
24 and zero disables history. `ClearRecent` leaves favourites intact.

Delphi XML accepts `category`, `query`, `emojiFont` and `recentLimit`.
Category names are `smileys`, `people`, `nature`, `food`, `travel`, `activities`,
`objects`, `symbols`, `flags`, `favourites` and `recent`.

```xml
<emojipicker name="picker" width="394" height="452" category="activities"
  emojiFont="emoji-grid" recentLimit="24" query="video game"/>
```

The compiled catalogue contains 3,944 fully qualified sequences from the
[Unicode 17 emoji keyboard data](https://www.unicode.org/Public/17.0.0/emoji/emoji-test.txt).
It works offline. [Font coverage](#emoji-font-fallback) determines which
sequences display as a single colour glyph on a particular system.

## Search edit

![A thumbnail collection filtered by the search field](images/test-lab-search-dark.png)

`TGuiSearchEdit` inherits text input, selection, clipboard, undo, emoji and
composition support from `TGuiEdit`. Import `PasSDL3.GUI.Controls.Search`
or either public facade. The edit uses the current theme's field style and
the suggestion popup uses its list style. Set `SuggestionStyle` after applying
the theme to customise the popup separately.

```pascal
Search:=TGuiSearchEdit.Create;
Panel.Add(Search);
Search.Bounds:=GuiRect(12, 8, 260, 28);
Search.Placeholder:='Search stills';
Search.SearchDelay:=250;
Search.Suggestions.Add('Lighthouse');
Search.Suggestions.Add('Last light');
Search.OnSearch:=FilterStills;
```

Read `TGuiSearchEdit(Sender).Text` in the handler. Use `OnChange` for immediate
feedback and `OnSearch` for work such as filtering. The editor waits for
`SearchDelay` milliseconds after the last edit, then fires once on the next
context paint. The default is 250 ms. Set it to zero for immediate searches.
`SearchPending` indicates that a query is waiting.

Clearing, submitting or leaving the field applies a pending query immediately.
Assigning `Text` while the field lacks focus also applies immediately.
`LoadText` silently replaces the query, resets undo and cancels pending work.
`OnSubmit` fires on Enter or accepting a suggestion even if the current
query has already run.

Leave `Suggestions` empty for a plain search field. Otherwise, typing opens a
scrollable list of case-insensitive substring matches in source order.
`DropDownCount` limits the visible rows and defaults to six. The editor keeps
keyboard focus. No row starts highlighted.

| Action | Result |
| --- | --- |
| Down | Opens the matching suggestions or moves to the next row |
| Up, Page Up, Page Down | Navigate the open list |
| Enter | Accepts the highlighted suggestion or submits the typed query |
| Click a suggestion | Replaces the query and submits it |
| Escape | Cancels composition first, then dismisses suggestions, then clears the query on a subsequent press |
| Click the clear icon or call `ClearSearch` | Clears the query and immediately restores unfiltered results in the gallery |

Delphi XML accepts a pipe-separated list of suggestions.

```xml
<searchedit name="find" placeholder="Search stills" width="260" height="28"
  searchDelay="250" dropDownCount="4" suggestions="Lighthouse|Last light"/>
```

The [Test Lab gallery](../Examples/01_test_lab/TestLab.Gallery.pas) filters
the active collection by caption. Type `light` to see both matches. Select
**Last light** to narrow the results to that still, or clear the search to
restore the collection.

## Standard dialogs

Import `PasSDL3.GUI.Controls.Prompts` or either public facade. These are
nonblocking `TGuiDialog` descendants. Add a dialog to the dialog layer or
present a modal overlay. Set the theme after creating the children. When
opening directly on the desktop, set `FloatScope := gtfsDesktop` and call
`FloatOnDesktop` after layout. If it returns false the original window remains.

```pascal
Prompt:=TGuiInputDialog.Create;
Prompt.Title:='Playback rate';
Prompt.MessageText:='Speed in percent';
Prompt.SetNumericRange(25, 400);
Prompt.Edit.Text:='100';
Prompt.OnClose:=PromptClosed;
Overlay:=TGuiModalOverlay.CreateWithDialog(Prompt);
Overlay.Bounds:=Host.Context.Root.Bounds;
Host.Context.ShowModal(Overlay);
GuiApplyTheme(Overlay, Theme);
Host.Context.UpdateLayout;
Host.Context.SetFocus(Prompt.Edit);
```

A dialog that already belongs to a form, such as one from an XML file with `visible="false"`, needs less:

```pascal
Prompt.StandardButtons:=[gsbOk, gsbCancel];
Prompt.ShowModal;
```

It opens centered above everything else and can be shown again after closing. It is freed with its form.
`ShowModal` returns at once.

Read `ModalResult` in `OnClose`. The overlay owns the dialog. Queue obsolete
overlays for disposal after event dispatch or let their parent free them.
See [Test Lab](../Examples/01_test_lab/TestLab.App.pas) for both placement modes.

- `TGuiMessageDialog` wraps short messages within the client area. OK gives
  `gmrOk`, Escape or close gives `gmrCancel`. Set `Confirmation` for Yes and No.
  The default is Yes. Escape and close return `gmrNo`.
- `TGuiInputDialog` accepts required text or a finite number within inclusive
  bounds. Enter submits, Escape dismisses an active composition first and
  otherwise cancels. Set `Required := False` for optional text. Use
  `OnValidate` to return a nonempty error string to keep the dialog open.
  Read `Edit.Text` or `Number` after `gmrOk`.
- `TGuiProgressDialog.Start(True)` shows a marquee. `Report(42)` changes to
  determinate progress with a default range of 0 to 100. Cancel, Escape and
  window close set `CancelRequested` and raise `OnCancel` once. The job owner
  acknowledges with `Finish` after stopping work. A cancelled job or
  `Finish(False)` returns `gmrCancel`. Successful completion returns `gmrOk`.
  Run these calls on the UI thread. Keep continuous rendering for animation.

Delphi XML accepts `<messagedialog title="Save" message="Continue?" confirmation="true"/>`,
`<inputdialog minValue="1" maxValue="50" value="42"/>` and
`<progressdialog marquee="true" floatScope="desktop"/>`. A progress `value`
switches to determinate mode.

## Texture viewer

`TGuiTextureViewer` in `PasSDL3.GUI.Controls.Textures` takes an independent
RGBA8 snapshot. Call `Viewer.LoadTexture(Host.Canvas, Texture)` on the render
thread when the texture changes. The SDL texture must belong to that renderer.
A failed read leaves the previous snapshot intact. Release the original when
your application is finished with it. Readback is synchronous. If you already
have pixels, skip the readback with `SetPixels(Width, Height, Colors)` using
a row-major array of `TGuiColor`. Use `ClearImage` to release the snapshot.

The viewer lazily uploads one nearest-filtered image for the selected channel.
Switching channel or canvas replaces the upload. `Pixels[X,Y]` always returns
the original pixel. `PixelAt` accepts absolute GUI coordinates. The current
hover indices `PixelX` and `PixelY` are −1 outside the image. Custom canvases
can provide `ReadTexture` and `UploadPixels` in the renderer unit.

Wheel zoom anchors at the pointer. Drag to pan. Double-click or press 0 to
fit, 1 for actual size, +/− to zoom, arrows to pan. R, G, B and A isolate
channels as opaque greyscale. C restores colour. The grid appears at 10×.
Delphi XML accepts `<textureviewer channel="alpha" showGrid="false"/>`.
Supply pixel data at runtime as in the [atlas example](../Examples/01_test_lab/TestLab.Textures.pas).

## Console and log view

`PasSDL3.GUI.Controls.Console` provides a standalone `TGuiLogView` and a
`TGuiConsole` that pairs one with a text editor. Submit application commands
on Enter. The framework passes trimmed text to your handler and has no shell
interpreter. The handler decides which commands to accept. `Commands` only
supplies completion candidates.

```pascal
Console:=TGuiConsole.Create;
Panel.Add(Console);
Console.Commands.Add('render');
Console.OnCommand:=Execute;
Console.Output.Append('Ready');

procedure TEditor.Execute(Sender: TGuiControl; const ACommand: String);
begin
  if SameText(ACommand, 'render') then StartRender
  else Console.Output.Append('Unknown command', gllWarning);
end;
```

Tab expands the common prefix and adds a space after a unique match.
When no text can be added, Tab moves focus. Up and Down recall commands and
restore the draft. `ClearHistory` forgets past commands. Set `HistoryLimit`
to zero to disable history. Commands are echoed into `Output` so avoid entering secrets.

Append one message per call on the UI thread. The log holds the newest
`Capacity` entries (4096 by default) and reads visible rows on demand.
`MinimumLevel` accepts `gllDebug`, `gllInfo`, `gllWarning` and `gllError`.
`Filter` matches a substring in the message. Scrolling up pauses following
while new entries continue to arrive. Set `Paused := False` to follow again.
Use Ctrl+C or `CopySelected` on one row, `CopyVisible` for all filtered rows,
and `ClearLog` to empty the buffer. Copy uses the registered clipboard provider.

Delphi XML accepts `<console commands="clear|render" historyLimit="50"/>` and
`<logview capacity="500" filter="cache" paused="true"/>`.
See the [application handler](../Examples/01_test_lab/TestLab.Console.pas).

## Plots and distributions

`PasSDL3.GUI.Controls.Plots` provides history plots, sparklines, histograms and meter banks. Append one finite
value per series on the UI thread. Set `History` to cap a stream. The ring
keeps the newest frames and exposes them oldest first. For a single series
you can call `PushFrame([Value])` without registering a series.

```pascal
Chart:=TGuiPlot.Create;
Dashboard.Add(Chart);
Chart.History:=180;
Chart.AddSeries('Render', GuiColor(76, 195, 244));
Chart.AddSeries('Layout', GuiColor(255, 184, 96));
Chart.SetRange(0, 20);
Chart.PushFrame([8.2, 1.4]);
```

Set `AutoRange` to resume shared scaling. `SetSamples(Values, SeriesIndex)`
replaces one series and grows history to fit. `ClearSamples` preserves
series definitions. Hover or use Left, Right, Home and End. Escape clears
inspection. In `OnInspect` check that `CursorIndex` is nonnegative and below
`SampleCount[I]` before reading `Samples[I, CursorIndex]`. Inspection follows
a screen position as new values arrive. Dense lines show min/max envelopes.
The sample scan is linear. Default plots group dense samples by pixel column.
Time windows draw each visible sample to preserve the trace during scrolling.

`TGuiSparkline` omits the legend and grid, marks the latest point and skips
Tab by default. `TGuiHistogram` accepts bin heights via `SetSamples` or computes
them with `SetDistribution(Values, BinCount, Lower, Upper, SeriesIndex)`.
Both endpoints are included. Out-of-range inputs are ignored. Use identical
ranges and counts when overlaying channels.

Delphi XML accepts `<plot history="120" samples="3,2.5,4" minValue="0" maxValue="5"/>`,
`<sparkline samples="3,4,1"/>` and `<histogram samples="1,3,7,5"/>`.
See the [stream and row examples](../Examples/01_test_lab/TestLab.Plots.pas).

### Wallboard controls

Apply `GuiWallboardTheme` from `PasSDL3.GUI.Theme` or load
[Wallboard.gui-theme.ini](../Themes/Wallboard.gui-theme.ini). The preset uses
flat charcoal panels with six-unit corners, muted borders and cyan focus.
[Wallboard](../Examples/05_wallboard/README.md) combines these controls on
two pages. The controls work with other themes too.

```pascal
Bands:=GuiValueBands(30, 65, 85, GuiColor(98, 174, 255), GuiColor(150, 202, 255),
  GuiColor(237, 183, 93), GuiColor(239, 121, 116));
Bank:=TGuiMeterBank.Create;
Dashboard.Add(Bank);
Bank.Bounds:=GuiRect(16, 16, 440, 152);
Bank.Bands:=Bands;
Bank.SetValues([12, 36, 68, 91]);
GuiApplyTheme(Dashboard, GuiWallboardTheme);
```

Declare `Bands` as `TGuiValueBands` and `Bank` as `TGuiMeterBank`.
The parent owns the bank. `SetValues`
copies finite percentages, clamps them to 0–100 and replaces every channel.
An empty array clears the display. `Segments` defaults to 24 and accepts
1–512. The bank hides values if labels would overlap. Set `ShowValues` to
false to always hide them. Transparent track and fill overrides use the theme.

`GuiValueBands` accepts three strictly ordered boundaries and four colors.
Each boundary starts the next band. Descending boundaries work for signals
such as bitrate, where a lower reading can trigger an alert. Use
`Bands.ColorAt(Value, Fallback)` for the matching label. Assign
`Default(TGuiValueBands)` to return to a single color.

- `Chart.SetSeriesStyle(0, 64)` shades the first trace down to the plot bottom.
  The second argument caps the fill opacity from 0 to 255. Zero disables
  the fill. Each series fades linearly from its base color at the highest
  sample to transparent at the plot bottom. Use
  `Chart.SetSeriesStyle(1, 24, True, 1.0)` for a dashed comparison. See the
  [two-source example](../Examples/05_wallboard/README.md#plot-multiple-sources).
  The last argument is the stroke width in logical units. Antialiasing
  preserves fractional widths and avoids darker joins on dense traces.
  Register the series first. `Chart.SetSeriesBands(0, Bands)` changes the
  line color at each threshold crossing and colors bars by sample. `Compact` hides the frame and legend.
  `GridRows` and `GridColumns` set subdivisions, with zero hiding that axis.
  `ShowEndpoint` controls the latest-point marker.
- Set `TGuiDialGauge.RingWidth` above zero to replace the needle with a
  smooth progress arc. Apply `Bands` to color each portion. Ring mode puts
  ticks outside the track. For two signals, center two transparent gauges
  of different sizes on the same point. The Systems example uses 33 outer
  ticks with `MajorTickEvery := 4` and sets `TickCount := 0` on the inner ring.
  Both sweep clockwise from 225° to −45°.
- `TGuiStatusIndicator.Compact` displays a small lamp beside the caption.
  Include a state name in the caption when color alone would be ambiguous.

Plots and rings use a temporary coverage buffer per series or gauge, capped
at 4,194,304 output pixels (16 MiB). Larger controls fall back to canvas line
drawing. The cap applies to each control individually.

#### Motion and data hints

Plots, sparklines, histograms, meter banks, dial gauges and progress bars
inherit `TransitionMs` and `ShowDataHints` from `TGuiDataDisplay`. Both
features are off by default. Configure them independently.

```pascal
Chart.TransitionMs:=0;
Chart.ShowDataHints:=True;
Chart.SampleIntervalSeconds:=3;
Chart.ValueSuffix:=' Mbit/s';
Bank.Caption:='CPU';
Bank.TransitionMs:=480;
Bank.ShowDataHints:=True;
```

The first reading appears immediately. Later updates ease in and out over
the requested duration. A new target during a transition starts from the
current display. Repaint regularly during motion. The standalone example
uses a short event timeout while changing values. Set `TransitionMs` to
zero to snap to the latest readings.

Read `Value`, `Values[I]` and `Samples[Series, Index]` for measured data.
Use `DisplayValue`, `DisplayValues[I]` and `DisplaySamples[Series, Index]`
to synchronize custom labels with the animation. A positive plot duration
interpolates values at each sample position. For rolling histories, keep
`TransitionMs` at zero so moving the time window preserves recorded peaks
and bar heights. Value interpolation takes one extra snapshot per update.
Changing meter count or clearing a series discards that snapshot.

For continuously scrolling history, set `SampleIntervalSeconds` to the
spacing between recorded samples. Call `SetTimeWindow(WindowSeconds,
LatestAgeMs)` before each repaint. The second argument is the elapsed time
since the newest sample in milliseconds. Use a common clock for all series.
With no buffer, the trace ends at the newest reading. The grid stays fixed
and the hover marker follows the sample under the pointer.

```pascal
Chart.SampleIntervalSeconds:=1;
Chart.SetTimeWindow(300, LatestAgeMs);
```

For continuous playback through **Now**, supply a batch of evenly spaced
samples at the end of each series. The optional third argument specifies
how many samples to play. Measure elapsed milliseconds from the sample
immediately before the batch. All series share the same indices.

```pascal
// Five one-second samples follow the initial history.
Chart.SetTimeWindow(300, ElapsedMs, 5);
```

The wallboard precomputes the next batch of simulated data. The plot
reveals the line up to the current time and clips each three-second bar
horizontally at its recorded height. Hints and automatic scaling follow
the visible values. `Samples` retains the entire batch. For live sources,
playing an already received batch adds its duration to the display delay.
Use `SetTimeWindow(0, 0)` to fit the entire history to the available width.

Data hints show actual readings. Name each plot series with `AddSeries`.
The plot reports all series at the nearest sample, or the bin under the
pointer for histograms. A positive `SampleIntervalSeconds` shows sample age.
Banks report the zero-based channel, reading and segment range. The dial
also reports the scale position on the ring. Set `ValueSuffix` to the unit,
including any leading space. The context calls `HintAt` with an absolute
point during painting, so a stationary pointer gets refreshed readings.
Static `Hint` text remains available when data hints are off. Normal PSG
tooltip delay and visibility settings apply.

Delphi XML and Form Designer expose the same options.

```xml
<meterbank values="12,36,68,91" segments="24" transitionMs="480" showDataHints="true" caption="CPU"/>
<sparkline samples="4,7,5,8" fillAlpha="64" gridRows="4" gridColumns="12" showEndpoint="false"
           caption="Latency" showDataHints="true" sampleIntervalSeconds="3" valueSuffix=" ms"/>
<statusindicator state="warning" caption="Stale" compact="true"/>
<dialgauge value="63" ringWidth="6"/>
```

## Vectors and transforms

Import `PasSDL3.GUI.Controls.Transforms` or either public facade.
`TGuiVectorEdit` groups two to four numeric fields. Click an axis label to
restore that field's default. Use `Fields[I]` to set units, precision, limits,
increment and defaults per axis. The indexed values are zero based.
`OnChange` reports a single axis via `LastAxis`, or −1 for a batch.

```pascal
Offset:=TGuiVectorEdit.Create;
Inspector.Add(Offset);
Offset.Dimensions:=3;
Offset.SetValues([12, 0, 4]);
Offset.Fields[2].Increment:=0.25;
Offset.ResetAxis(0);
```

`TGuiTransformEdit` combines `Translation`, `Rotation` and `Scale`. Enable
`LinkedScale` to preserve the ratio during single-axis edits. Use
`Scale.SetValues` for an explicit pair and `ResetToDefault` on the transform
for a full reset. The rotation field is a reusable `TGuiAngleEdit`. Its
default range includes 0 and wraps 360 to 0. Use `SetRange(-180, 180)` for a
signed angle or `Wrap := False` for clamped input. All axes support the
[numeric editor](#numeric-editor) gestures and keyboard controls.

Delphi XML accepts `<vectoredit dimensions="3" x="12" y="0" z="4"/>`,
`<angleedit wrap="true" value="-10"/>` and
`<transformedit translateX="2" translateY="4" rotation="15" scaleX="2" scaleY="3" linkedScale="false"/>`.
See the [live card preview](../Examples/01_test_lab/TestLab.Transform.pas).

## Numeric editor

`TGuiNumericEdit` is available through the two public facades and
`PasSDL3.GUI.Controls.Numeric`. It inherits the theme and text editing behaviour
of `TGuiEdit`. The **Studio inspector** uses it for all eight Transform fields.

```pascal
Gain:=TGuiNumericEdit.Create;
Panel.Add(Gain);
Gain.Bounds:=GuiRect(16, 16, 96, 24);
Gain.SetRange(-60, 12);
Gain.Increment:=0.1;
Gain.Decimals:=2;
Gain.Suffix:=' dB';
Gain.DefaultValue:=-6;
Gain.ResetToDefault;
```

| Interaction | Result |
| --- | --- |
| Drag horizontally | After three logical pixels of movement, each pixel contributes one `Increment`. The value updates live. |
| Up / Down | Increase or decrease by one increment. |
| Hold Shift during a drag or arrow step | Use one tenth of the increment. |
| Double-click, Enter, or F2 | Select the number for editing. Typing into an idle focused field also replaces its value. |
| Enter while editing or move focus away | Commit valid input, clamp to bounds, or restore the last number on invalid input. |
| Escape | Cancel the edit or restore the value from the start of a drag. |
| Ctrl+click | Reset to `DefaultValue`, clamped to the current range. |

`Value` is a finite `Double`. The initial range is 0–100, the increment is 1,
and both the initial and reset values are 0. `Decimals` controls display precision
(0–12, default 2). The field accepts a decimal point or comma and displays a
point. `Suffix` is shown alongside the number and stays outside the edit buffer.
`OnChange` reports changes to the numeric value, including assignments, live
drags, and restoration after a cancelled drag. `Editing`, `Dragging`, and
`InputValid` expose interaction state. Use `CommitEdit` or `CancelEdit` to
resolve pending input from application code.

Delphi XML uses a decimal point for numeric attributes.

```xml
<numericedit minValue="-60" maxValue="12" value="-3.25" defaultValue="-6"
             increment="0.1" decimals="2" suffix=" dB"/>
```

## Colour picker

Use `TGuiColorPicker` for an inspector field or a dialog. Assign
`SelectedColor` with a `TGuiColor` and read it in `OnChange`. The event fires
when the committed RGBA value changes, including while dragging. The control
is exported by both public facades and by `PasSDL3.GUI.Controls.Colors`.

```pascal
Picker:=TGuiColorPicker.Create;
Panel.Add(Picker);
Picker.SelectedColor:=GuiColor(64, 162, 193, 192);
Picker.OnChange:=ClipColorChanged;
```

Click the swatch or chevron to open the picker. Drag in the square for
saturation and brightness, then use the Hue and Alpha strips. From the
keyboard, F4 or Alt+Down opens the popup, Tab selects a part, and arrows
adjust it. Hold Shift for larger steps. Escape closes the popup and keeps
live changes. In the hex field, Enter commits six or eight hex digits
(optionally prefixed with `#`). Escape or leaving the field discards an
uncommitted edit. With `ShowAlpha=False`, editing RGB preserves the existing
alpha. Delphi XML layouts accept
`<colorpicker selectedColor="#40A2C1C0" showAlpha="true"/>`.

## Editing, tooltips, scrolling, and fonts

### Text fields

Use `TGuiLabel.Caption` for a static caption or `TGuiValueLabel` for a readout.
Set `ValueText` and `UnitText` separately to change the value without rebuilding
the label. [Text & editing](../Examples/01_test_lab/TestLab.App.pas) demonstrates
alignment and wrapping alongside both editors.

`TGuiEdit` supports selection, clipboard operations, password masking, read-only
mode, Unicode character boundaries, and a bounded 128-state undo history.
Ctrl+Z undoes and Ctrl+Y or Ctrl+Shift+Z redoes. Single-line edits strip line breaks.

Right-click, press Shift+F10 or use the keyboard Menu key to open the edit
menu without losing the selection. It offers Undo, Redo, Cut, Copy, Paste,
Delete and Select all. Password fields disable Cut and Copy. Read-only fields
disable commands that change the text. An assigned `PopupMenu` on the control
or an ancestor takes precedence. Set `UseDefaultPopup:=False` to opt out.

These settings apply to `TGuiEdit` descendants, including memos, code editors,
search fields, numeric edits, editable combos and inline caption editors.
The caret blinks every 500 ms by default. Change `CaretBlinkInterval` in
milliseconds or set `CaretBlink:=False` for a steady caret.

`TGuiMemo` extends the editor with line breaks, multiline selection/editing,
up/down and home/end navigation, and scrolling. `Text` and `Lines: TStringList`
stay synchronized. Set `ReadOnly := True` for log viewers. Internally memo line
breaks are LF. Caret and selection offsets use Pascal string offsets: UTF-16
code units in Delphi and UTF-8 bytes in FPC. Indices are snapped to Unicode 17
extended-grapheme boundaries, keeping combining marks, joined emoji, flags, and
Indic conjuncts intact. Arrow movement, selection, deletion, password masking,
and wrapping use those boundaries. Each editor caches its segmentation map;
changing text (including undo/redo) refreshes it on the next lookup. `MaxLength`
still counts string units, but truncation never keeps a partial grapheme.

Set `Memo.WordWrap := True` for word wrapping (default is False). Soft rows do
not alter `Text`, `Lines`, clipboard text, or undo records. Home/End and vertical
arrows operate on visual rows; Ctrl+Home/End address the whole document.
PageUp/PageDown move by the visible row count. Shift extends selection, including
Shift-click. `VisualLineCount` exposes the current layout; final font-accurate
layout is updated during painting, with an eight-unit character estimate before
a canvas has supplied metrics. Layout accounts for the scrollbar gutter and
reflows on size/font-metrics changes. Extremely wide words break at character
boundaries; source spaces and explicit line breaks are preserved.

SDL IME composition is previewed separately from committed text. Native candidate
windows and complex input methods still need interactive platform testing.
Editors retain source-order, left-to-right layout. The [emoji font fallback](#emoji-font-fallback)
supplies missing emoji glyphs for drawing and measurement. Full Unicode word breaking and rich text are
not implemented. Ctrl-word operations retain ASCII word classification but
step over complete graphemes, never splitting combining sequences.

### Tooltips

Set an interactive control's `Hint` to show a tooltip. `Context.TooltipDelay`
defaults to 500 ms; `TooltipsEnabled` disables them. Long hints wrap at words and
explicit line breaks within `Context.TooltipMaxWidth` (default 320 logical units).
Tooltips are constrained to the GUI viewport; text taller than the available
viewport is clipped.

### Rich tooltips and status

`PasSDL3.GUI.Controls.Feedback` includes a noninteractive tooltip built on
the rich text renderer. Attach one to a button or other hover target. The
target owns the tooltip. It stays outside normal layout and hit testing.
`Enabled := False` falls back to the control's plain `Hint`. Use `AttachTo(nil)`
to detach it before reusing or freeing it yourself.

```pascal
Tip:=TGuiRichToolTip.Create;
Tip.AttachTo(RenderButton);
Tip.Caption:='Delivery preview';
Tip.Shortcut:='Enter';
Tip.AddImage(Resources.ImageDrawable('Lighthouse'), 276, 115, 'Frame');
Tip.AddText(#10 + 'Press ');
Tip.AddSpan('Enter', 'heading', GuiColor(92, 207, 183));
Tip.AddText(' to render a preview.');
```

The image uses the same borrowed texture rules as other drawables. The
shortcut badge is a label. Bind the key through the button or a shared action.
Set `PreferredWidth` for the tooltip, subject to the context maximum. Escape,
keyboard input, a click or leaving the target dismisses the tooltip. Entering
the target again restarts the delay. The tooltip flips near a viewport edge.

`TGuiStatusIndicator.State` selects `gisOffline`, `gisReady`, `gisBusy`,
`gisWarning` or `gisError`. Each has a symbol and a readable `StateText`.
`Caption` adds context. Set `Accent` to an opaque colour to override the
state colour, or clear its alpha to restore the default. `OnChange` fires
only when the state changes.

```xml
<statusindicator state="busy" caption="Cache">
  <richtooltip caption="Building" shortcut="Enter">
    <span text="Generating thumbnails"/>
    <br/>
    <span text="Originals remain available." underline="true"/>
  </richtooltip>
</statusindicator>
```

[Try the status strip and illustrated help](../Examples/01_test_lab/TestLab.Feedback.pas)
in **Buttons & states**.

### Scroll box input

A scroll box lays out aligned children at full width first. With reserved
scrollbars it reflows the children when overflow requires a visible bar.
Overlay bars leave the viewport size unchanged. Short chat histories and
inspector rows also use the available width when the scrollbar is hidden.

`TGuiScrollBox.ScrollX` and `ScrollY` support both axes. Horizontal wheels and
Shift+wheel scroll horizontally; horizontal scrollbars support dragging. Combo
boxes and dropdown buttons scroll their six-row popups with the wheel, and
keyboard selection keeps the selected item visible.
Popups with more than six items also show a draggable scrollbar. Clicking its
track or dragging its thumb scrolls without selecting an item or closing the
popup. By default, highlights extend beneath the dimmed lane and text stays
clear of the thumb. Set [`OverlayScrollBars`](#scrolling) to `False` to stop
the highlight at the edge of the scrollbar.

### List boxes

`TGuiListBox` supports wheel scrolling, thumb dragging, and Up/Down, Home/End,
and PageUp/PageDown navigation. `ScrollY` and read-only `MaxScrollY` expose its
offset and range; changing the selection keeps that row visible.

Set `ReorderEnabled := True` on an unsorted list to drag rows within it.
The insertion marker and optional connector appear only when dropping would change
the row order. Holding near either edge scrolls the list. Escape or releasing outside cancels. Row reordering takes priority
over `DragScrollEnabled`. The selection, associated object and check state
follow their row. `OnReorder(Sender, AFromIndex, AToIndex)` runs after a move
with the original and final zero-based indices, so a backing model can mirror
the change. `InsertIndex` reports the preview gap from zero through item count,
or −1 when there is no target. Enable `ShowReorderConnector` to outline the
dragged row and link its centre to the marker. Allow 16 logical pixels to the
right of the list for the connector. Delphi XML supports `reorderEnabled="true"`
and `showReorderConnector="true"`.

### Renaming list items

Set `Editable` to enable **F2** on a selected item. Editing is off by default.
The same option is available as `editable="true"` in Delphi XML.

On a list box, check list, switch list or radio group, the editor changes
only `Items[Index]`. An image list box places it over the first `gicText`
column, or over the row name if there are no columns. A tree edits the
visible node's `Text`. A thumbnail list edits the item's `Caption` in either
layout. Objects, check states, images, badges and subtitles stay intact.

![Renaming Title in the Studio layer list](images/rename-layer-studio.png)

The editor selects the whole caption. **Enter** or moving focus away saves
the draft. **Escape** discards it. A Rename command can use the same editor
as F2.

```pascal
Layers.Editable:=True;
Layers.OnRename:=LayerRenamed;

// In the Rename command handler
Layers.BeginEdit;
```

`BeginEdit(Index)` selects and reveals a specific item. Both overloads return
whether the editor opened. Use `Editing`, `EditingIndex`, `CommitEdit` and
`CancelEdit` to manage the session. The list creates its child `Editor` on
demand. Removing the row or scrolling its caption out of view cancels the draft.
Virtual rows and sorted string lists are read-only.

* Return false from `OnCanRename(Sender, Index)` to protect individual rows.
* Return false from `OnValidateRename(Sender, Index, Caption)` to reject a
  draft. Enter keeps it selected for correction. Leaving the field discards it.
* `OnRename(Sender, Index, OldCaption, NewCaption)` runs once after a change.
  Use it to update the backing model. The [designer example](../Examples/01_test_lab/TestLab.Designer.pas)
  calls `RenameElement` so Undo restores the previous layer name while the
  canvas caption stays unchanged.

When selection uses captions as keys, the selected key and anchor follow the
rename. Use `OnItemKey` to supply stable IDs if captions can repeat.

### Image list boxes

`TGuiImageListBox` is a headerless list with configurable columns. Add any
combination of visibility icons, padlocks, thumbnails, text, and badges, in
display order. Positive widths are logical pixels. Columns with width zero
share the remaining space. With no columns, the control displays the row names.

```pascal
Layers.AddColumn(gicVisibility, 22);
Layers.AddColumn(gicLock, 22);
Layers.AddColumn(gicImage, 50);
Layers.AddColumn(gicText, 0);
Layers.AddColumn(gicBadge, 40);
Layers.Items.AddObject('Logo', LogoLayer);
```

`OnGetCell` supplies the presentation for each row and column. The text column
defaults to the item name. Set `Cell.Image` to a borrowed drawable for a
thumbnail, `Cell.Text` for a badge such as `×4`, and `Cell.Active` for the
eye or padlock state. Use `Cell.Enabled := False` for a disabled cell.
Image cells preserve the drawable’s aspect ratio inside a framed preview. Hidden layers in the designer dim the preview and caption.
Keep presentation callbacks read-only and keep textures alive while in use.

Visibility and lock columns are clickable by default. Set `Column.Clickable`
to make another column interactive. Handle `OnCellClick` to update the model.
Icon actions preserve selection. The body of a row supports normal selection,
wheel scrolling and optional drag reordering. Use Up/Down to select a row,
Left/Right to focus an action, and Space or Enter to activate it.

Delphi XML accepts `imagelistbox` with `column` children. Each column accepts
`kind` (visibility, lock, image, text or badge), `width` and `clickable`.
The designer's Layers panel is a working example.

![Image list showing visibility, locks, layer previews, names and stacking positions](images/test-lab-image-list-dark.png)

### Desktop file drops

Assign `OnFileDrop` on a control or its parent to accept a batch. Optional
`OnFileOver(Sender, Position): Boolean` can veto the target before a drop.
The SDL host routes begin, position, file and complete events by window ID.
The active target receives a themed outline and tint. Preview the target
from `Context.FileDropTarget` and cancel with `Context.CancelFileDrop`.
Escape, leaving the window, focus loss and target removal cancel pending paths.

```pascal
procedure TSession.ImportFiles(Sender: TGuiControl; const APaths: TGuiFilePaths;
  const APosition: TGuiPoint);
var I: Integer;
begin
  for I:=0 to High(APaths) do Assets.AddItem(ExtractFileName(APaths[I]));
end;
```

The callback receives paths in SDL order after completion and coordinates in
the receiving context. The framework copies the paths during each file event.
The application decides which files to open. See the [detachable cue
list](../Examples/01_test_lab/TestLab.Docking.pas) for a names-only example.
Internal control transfers have their own payload and callbacks below.

### Drag and drop between controls

Within one `TGuiContext`, assign `OnPrepareDrag` on the source and
`OnDragDrop` on a destination. The source sees a single left press before
normal selection can scroll the view. Return `False` for blank space or
actions that should keep their own mouse handling. For example, a gallery
can send a stable item identifier and a caption for the floating preview.

```pascal
function TBrowser.PrepareTile(Sender: TGuiControl; const APress: TGuiEvent;
  var AData: TGuiDragData): Boolean;
var I: Integer;
begin
  I:=Gallery.ItemIndexAtPoint(APress.Position);
  Result:=I >= 0;
  if NOT Result then Exit;
  AData.Key:=Photos[I].ID;
  AData.Caption:=Gallery[I].Caption;
end;

function TBrowser.AcceptTile(Sender, ASource: TGuiControl; const AData: TGuiDragData;
  const APosition: TGuiPoint): Boolean;
begin
  Result:=(ASource = Gallery) AND HasPhoto(AData.Key);
end;

procedure TBrowser.DropTile(Sender, ASource: TGuiControl; const AData: TGuiDragData;
  const APosition: TGuiPoint);
begin
  AddPhotoAt(AData.Key, APosition);
end;
```

Connect `Gallery.OnPrepareDrag:=PrepareTile`, `Stage.OnDragOver:=AcceptTile`
and `Stage.OnDragDrop:=DropTile`. Positions use context coordinates.
`TGuiDragData` carries string values `Key` and `Caption` plus a numeric
`Tag`. Leave `Caption` empty to hide the preview.

At eight logical pixels of motion the source receives `gekCancel` to end
its ordinary press. The context looks for the nearest control under the
pointer with a drop handler, walking up through parents. This can include
the source itself. Optional `OnDragOver` checks acceptance on motion and
again at release. The context exposes `Dragging` and the accepted
`DragTarget`. Escape, focus loss and releasing outside an accepted target
cancel the drag. Once a drag starts, `OnDragEnd` reports whether a drop
completed if the source remains attached. Removing the source clears the
drag without callbacks during destruction.

For moving rows within a list, use `ReorderEnabled` and `OnReorder` to
get insertion markers and edge scrolling.

### Thumbnail lists

Set `TouchScroll:=True` to select on finger release. Moving seven logical units
or more cancels the tap and scrolls the list vertically. A mouse press still
selects immediately. The corresponding XML attribute is `touchScroll`.

`TGuiThumbnailList` lays out images in a wrapping grid with captions below them.
Set `ThumbnailWidth` and `ThumbnailHeight` to size the preview frames.
`Fit` accepts `gifContain` (default), `gifCover`, or `gifStretch`. Use a
square frame for icons or a wide frame for film stills.

```pascal
Gallery:=TGuiThumbnailList.Create;
Parent.Add(Gallery);
Gallery.Align:=gaClient;
Gallery.ThumbnailWidth:=160;
Gallery.ThumbnailHeight:=90;
Gallery.AddItem('Lake mirror', Resources.ImageDrawable('lake')).Data:=Photo;
Gallery.SelectedIndex:=0;
```

Set `SubTextHeight` to reserve a second line for every tile. The default
of zero keeps the single-line layout. Set each item's `SubText` and optionally
`SubTextColor`. A transparent colour uses the theme's muted text. Set
`CaptionBesideImage` for one full-width row per item with text to the right.
Both layouts include the second line in scrolling and hit testing.

```pascal
Gallery.SubTextHeight:=20;
Gallery[0].SubText:='1920 x 1080';
Gallery.CaptionBesideImage:=True;
```

In a subclass, override `PaintThumbnailOverlay` to draw a badge inside
the clipped preview frame. The control paints the selection border and
captions after the overlay.

`TGuiThumbnailList.ItemIndexAtPoint(Point)` and
`TGuiListBox.ItemIndexAtPoint(Point)` take context coordinates and return
a zero-based index or `-1` for a miss. The thumbnail test includes the
caption, excludes tile gaps and the scrollbar, and accounts for scrolling.
It leaves selection and scroll position unchanged.

The list owns its items. The application owns the texture and the optional
`Data` object. Captions, drawables, and data can be updated via `Items[Index]`.
Use `DeleteItem` or `ClearItems` to remove entries. A selected item that is
deleted clears the selection to `-1`. Connect `OnSelect` for selection changes
and `OnActivate` for double-click or Enter. Wheel scrolling preserves selection.
Arrow keys follow the grid, Home/End reach its endpoints, and Page Up/Down
move by the viewport height. Only visible rows are drawn.

Delphi XML accepts `<thumbnaillist thumbnailWidth="160" thumbnailHeight="90"
subTextHeight="20" captionBesideImage="false" selectedIndex="0"><item
caption="Lake mirror" subText="1920 x 1080"/></thumbnaillist>`. Assign the
item drawables after loading. The **Thumbnail gallery** in the Test Lab shows
how a collection selector, a [search field](#search-edit) and a size slider
can drive the same list.

![Test Lab thumbnail gallery with a selected still and collection sidebar](images/test-lab-thumbnails-studio.png)

### Layout containers

Use `TGuiPanel` for a local coordinate space, `TGuiFrame` for a titled area
with an optional footer, or `TGuiGroupBox` to label related controls. Set
`Padding` on the parent and `Margin` on the children. Dock fixed edges with
`Align` first and add the `gaClient` child last to fill the remaining area.
Use `Anchors:=[ganRight, ganBottom]` to keep a button near the bottom right.

`TGuiStackPanel` arranges children along one axis with `Spacing` between them.
Use `TGuiGridPanel` for rows and columns. `TGuiTransparentPanel` and
`TGuiTransparentStackPanel` let the underlying surface show through.
For a resizable pane set `TGuiSplitter.TargetControl` and give that target
appropriate `MinWidth` and `MaxWidth` values for a vertical divider.

XML stack panels and toolbars accept `orientation` (`horizontal`/`vertical`),
`spacing` and `autoSizeToContent`, preserving constructor defaults when omitted.
Separators accept `orientation` and `thickness`. Thickness is finite/nonnegative;
zero hides the line and oversized values are clipped to the control's cross-axis
size. Stack spacing must be finite; negative spacing retains its existing zero clamp.

### Buttons and switches

Use `TGuiButton` or `TGuiRoundButton` for an action and `TGuiLinkLabel` for
a text link. Handle the click in your application. For persistent state use
`TGuiToggleButton`, `TGuiCheckBox` or `TGuiToggleSwitch`. Use `TGuiRadioButton`
for mutually exclusive choices and [segmented buttons](#segmented-buttons)
for a compact row of choices.

While the primary mouse button is held, dragging outside a button lifts it.
Moving back over the same button presses it again. Releasing inside clicks
once and releasing outside cancels the click. Leaving stops pending repeat
and long-press timers for the rest of that press.

`TGuiButton.AutoRepeat` is opt-in (default False). `RepeatDelay` defaults to 300 ms
and `RepeatInterval` to 100 ms; the interval must be positive. Primary-pointer holds
repeat after the delay and retain the normal final release click. Space, Enter and
gamepad-confirm activation click immediately, then repeat on the same timer; their
release stops repeating without another activation. OS key-repeat events do not
drive button activation. Keyboard holds also show the pressed visual state.
Leaving the button during a pointer hold, cancellation, focus loss, disabled/hidden
ancestry, clock rollback or changing repeat settings stops the timer. Long frames
emit one repeat, without catch-up bursts. Context.Paint runs timed callbacks before
control traversal, so an OnClick handler may remove the button. Custom hosts can
call UpdateRepeat; the protected AnimationTime hook supports deterministic clocks.
XML accepts `autoRepeat`, `repeatDelay` and `repeatInterval`. DelayButton rejects
AutoRepeat=True because its hold-to-confirm semantics are independent.

Ordinary buttons expose `OnPressAndHold` for an alternate primary-pointer action.
`PressAndHoldInterval` defaults to 800 ms and must be positive (also supported by
XML). The handler fires once while held and consumes the subsequent release click,
including for checkable buttons. Short presses remain ordinary clicks. AutoRepeat
suppresses this hold event; keyboard/gamepad presses do not synthesize pointer holds.
Changing the handler/interval cancels a pending hold. Context checks timing during
frames and before an inside pointer release, so a missed frame does not lose a hold
at its deadline. A hold callback may remove its button. DelayButton uses OnActivated
instead and rejects assigning the ordinary hold handler.

Checkbox, radio and speed-button activation stops if a state-change handler frees
or disables the activating control, rather than continuing into OnClick. Checkbox
next-state handlers may also remove the control. Radio/speed exclusive-group updates
tolerate a peer removing itself or the activating button during its change callback.
These guarantees apply to the guarded activation/state paths, not arbitrary event
handlers throughout the framework.

`TGuiDelayButton` provides hold-to-confirm activation. Set `Delay` in milliseconds
(default 3000); hold the primary mouse button, Space, Enter or gamepad accept.
`Progress` exposes 0..1 and `Holding` reports a pending confirmation. Completion
sets `Checked` and invokes `OnActivated` once. `OnActivated` and `OnClick` are aliases
for the same handler: ordinary click dispatch cannot skip the delay. Early release,
leaving the button, Escape or lost focus cancels. The next press on a checked button
resets it; `Reset` and assigning `Checked` also set state without activation.
Zero delay activates immediately. Changing `Delay` resets the button.

Context painting advances pending holds before rendering; keep rendering frames
while awaiting confirmation. Custom hosts painting controls directly must call
`UpdateHold` themselves, outside paint traversal. Reading `Progress` does not fire
events. Custom input hosts should preserve `TGuiEvent.KeyRepeat`; repeated key-down
events are ignored so they cannot restart a cancelled hold. XML supports
`<delaybutton caption="Hold to confirm" delay="1500" checked="false"/>`.

### Sliders and knobs

`TGuiKnob` inherits the slider range and step settings. Set `InputMode` to
`gkiCircular`, `gkiHorizontal` or `gkiVertical` to choose the gesture.
`SetAngles(180, 360)` draws an upper semicircle. For a continuous dial,
enable `Wrap` and use `OnWrapped` to count crossings.

`TGuiSlider` supports horizontal/vertical orientation, finite `MinValue`,
`MaxValue` and clamped `Value`, optional `StepSize`, and `SnapMode` (none,
always, or release). `Live=False` previews a drag without committing until
release; Escape cancels it. XML exposes these settings, for example:
`<slider minValue="-20" maxValue="80" value="35" orientation="vertical"
stepSize="5" live="false" snapMode="release"/>`. Malformed numeric settings,
negative steps, and unknown orientation/snap names are rejected.

`TGuiRangeSlider` selects an interval using `LowerValue` and `UpperValue` within
`MinValue`..`MaxValue`. Use `SetValues(Lower, Upper)` to update both atomically;
endpoints cannot cross. `ActiveThumb` is `grtLower` or `grtUpper`. Tab/Shift+Tab
visit both handles; Space/Enter switches handles; arrows, Home/End, Page keys and
wheel adjust the active value. Track clicks choose the nearest handle, and grabbing
a handle preserves the pointer offset. Vertical values increase upward.

`StepSize`, `SnapMode` and `Live` match the ordinary slider. With `Live=False`,
`PreviewValue[Thumb]` moves while committed endpoints remain unchanged until release;
Escape cancels. `OnChange` reports committed changes, while
`OnMoved(Sender, Thumb)` identifies user-driven movement. `Position(Thumb)` returns
the displayed fraction and `ValueAt(Fraction)` maps to a clamped, stepped value.
XML supports `<rangeslider minValue="0" maxValue="100" lowerValue="20"
upperValue="80" stepSize="5" snapMode="release" live="false"
orientation="horizontal" activeThumb="lower"/>`.

### Check and switch lists

`TGuiCheckListBox` adds independent `Checked[Index]`, three-state `State[Index]`,
and `ItemEnabled[Index]` properties. `AllowGrayed` enables mixed-state cycling.
Click a row or use Space/Enter to toggle; navigation only changes selection.
`OnCheck(Sender, Index)` reports changed states, including programmatic assignments.
Disabled rows remain selectable but cannot be toggled by input. Check/enabled flags
follow items through insertion, deletion, moving and sorting without using `Items.Objects`.
XML uses `<checklistbox items="One|Two" states="checked|grayed"
itemEnabled="true|false" allowGrayed="true" selectedIndex="0"/>`.
Optional `states` and `itemEnabled` lists must match the item count; `itemHeight`
sets row height. The Lists & selection Test Lab page includes a scrollable example.

`TGuiSwitchListBox` uses the same row/state API with switch indicators. Click a row
or press Space/Enter to toggle; Left/Right sets the selected switch off/on. Dragging
an indicator previews `ThumbPosition[Index]` (0..1) and commits at the halfway point
on release, including captured releases outside the row. Escape, focus loss or item
mutation cancels the preview. Interactive cycling is always two-state, regardless
of inherited `AllowGrayed`; an explicitly assigned `gcbGrayed` is displayed at the
midpoint and resolves to checked on activation. XML uses `switchlistbox` with the
same item/state attributes. The gallery places both list variants side by side.

### Wheel picker

For a visible list of mutually exclusive choices, populate `TGuiRadioGroup`
with `AddItem`. Read `ItemIndex` in `OnChange`. A wheel is more compact for
a sequence of values such as hours or minutes.

`TGuiWheelPicker` presents a centered, vertically scrolling item wheel. Populate
`Items`, select `ItemIndex`, and handle `OnChange`. Empty wheels have index -1;
nonempty wheels always have a selected item. `VisibleItemCount` is odd (default 5,
allowed 1..101). Automatic wrapping applies when items exceed visible rows; set
`Wrap` explicitly or restore `WrapMode := gwwAuto`.

Drag/release to flick, click a neighboring row to center it, or use wheel/arrows,
PageUp/PageDown and Home/End. `FlickEnabled`, `Deceleration` (rows/second², default
20), and `SettleDuration` (milliseconds, default 150) control motion. `Moving` covers
dragging and animation; `ScrollPosition` exposes the fractional row position.
Escape, focus loss, item mutation or programmatic selection cancels motion. The
context advances it before painting; custom hosts can call `UpdateMotion` directly.
Override `PaintWheelItem` to customize row rendering using its fractional displacement.
XML example: `<wheelpicker items="Low|Medium|High" itemIndex="1"
visibleItemCount="3" wrap="false" flickEnabled="true" deceleration="20"
settleDuration="150"/>`; `wrap="auto"` is the default.

### Spin editor

`TGuiSpinEdit` supports direct text editing by default. `Text` is the editable buffer;
`Value` is the committed integer. With `Live=False` (default), Enter or focus loss
commits; Escape restores the committed text. Parsed numbers clamp to MinValue/MaxValue,
while malformed or overflowing input is rejected. `InputValid` reports whether the
buffer parses within range; `CommitEdit` returns parsing success and `CancelEdit`
restores formatted text. Live mode updates only valid in-range entries.

The mouse wheel changes the value only when the spin editor has focus.
Otherwise the wheel scrolls the enclosing container. A focused editor also
passes the wheel to its parent when it reaches a limit with wrapping off.

Set `Editable=False` for stepping-only operation. `Increment` must be positive;
wheel, arrows and `StepBy(Count)` use overflow-safe arithmetic. `Wrap=True` sends an
overshooting step to the opposite endpoint. `OnChange` reports numeric changes,
including programmatic Value assignments. Override `FormatValue`/`TryParseValue`
for custom representations. Caret, selection, clipboard and undo/redo reuse TGuiEdit.
`OnValueModified` reports user numeric changes after `OnChange`: stepping (including
repeat), typed commits, and valid live typing, paste, cut or undo/redo. Explicit
`StepBy`, `CommitEdit`, clipboard and history commands count as editing actions.
Property assignments (`Value`, `Text`, limits or enabling live mode) emit no user
event. Incomplete/invalid text, unchanged values and cancelled edits do not emit it.
If an `OnChange` handler replaces the value or changes spin configuration, the stale
user notification is suppressed. Either numeric handler may remove the spin; nested
notifications and exceptions leave no dangling notification state.
Arrow buttons distinguish idle, hover and held states. `AutoRepeat=True` defaults
to a 400 ms `RepeatDelay` and 75 ms `RepeatInterval` (must be positive). A press
steps immediately; context rendering calls `UpdateRepeat` before drawing. Standalone
hosts may call it explicitly. Delayed frames emit at most one step per update,
not a catch-up burst. Leaving the pressed arrow cancels until a fresh press;
release, Escape, focus loss, hidden/disabled ancestry and configuration/value/text
changes also cancel. Set `AutoRepeat=False` for one step per click.
XML example: `<spinedit minValue="-20" maxValue="120" value="35" increment="5"
wrap="true" editable="true" live="false" autoRepeat="true" repeatDelay="400"
repeatInterval="75"/>`. Caption does not replace numeric text.

### Image combo boxes

The image combo (`TGuiImageComboBox`) uses the same `Items`, `SelectedIndex`,
and selection events as a standard combo. Its closed field shows the selected
thumbnail and title. The popup places a status badge beside the title and subtitle when there is room,
and stacks the badge below them at narrower widths.
Provide the presentation from your model in `OnGetItemDetails`. The control
borrows drawables, so keep their textures alive while the picker uses them.

![Scene picker showing four thumbnails, layer counts, status badges and a New scene action](images/test-lab-image-combo-dark.png)

```pascal
procedure TEditor.SceneDetails(Sender: TGuiControl; AIndex: Integer; var ADetails: TGuiImageComboDetails);
begin
  ADetails.Thumbnail:=Resources.ImageDrawable(Scenes[AIndex].PreviewName);
  ADetails.Subtitle:=IntToStr(Scenes[AIndex].LayerCount) + ' layers';
  if Scenes[AIndex].OnAir then
  begin
    ADetails.BadgeText:='PROGRAM';
    ADetails.BadgeColor:=GuiColor(192, 55, 74);
  end;
end;
```

Set `ItemHeight` for the preview rows, `DetailFontName` for the subtitle and
badge, and `DropDownWidth` for a popup wider than the field. Set `ActionCaption`
and `OnAction` to add a pinned footer. The footer also works with an empty list.
With the popup open, End highlights the footer, Enter activates it and Escape
cancels. The action handler can add and select a new item after the popup closes.

### Combo box columns

Use columns in a `TGuiComboBox` or `TGuiImageComboBox` to line up categories,
shortcuts or other details. The first cell supplies the closed caption,
`Text`, type-ahead search and editable completion. Clicking any cell selects
the row. Image combos keep the thumbnail, subtitle and badge in the first
column.

![Trigger icons and color-coded categories in a two-column combo box](images/test-lab-combo-columns-dark.png)

```pascal
Combo.AddColumn;
Combo.AddColumn(118);
Combo.AddRow(['Any chat message', 'Viewers']);
Combo.AddRow(['Stream goes live', 'Stream']);
Combo.AddRow(['Recording starts', 'Studio']);
Category:=Combo.CellText[Combo.SelectedIndex, 1];
```

`AddColumn` takes a width in logical pixels and an optional alignment
(`ghtaLeft`, `ghtaCenter` or `ghtaRight`). Columns with zero or omitted width
share the remaining space. Long text gets an ellipsis. Narrow popups shrink
columns and hide trailing details to keep the caption readable. Use
`DropDownWidth` for a wider popup on a short field.

`AddRow` stores a single string in `Items` using `ColumnSeparator` (tab by
default). Choose a separator that does not occur inside the cells. The last
column keeps any remaining delimiters. Missing cells read as empty strings,
so a plain `AddItem('Choose a trigger...')` works alongside full rows.
`CellText[Row, Column]` uses zero-based indexes. `ClearColumns` returns to
single-string display without rewriting the items.

To reuse existing strings, set the exact delimiter including any spaces.
For example, the following setup displays `Open / File` in two columns.

```pascal
Combo.ColumnSeparator:=' / ';
Combo.AddColumn;
Combo.AddColumn(110, ghtaRight);
Combo.Items.Add('Open / File');
```

In XML or the Form Designer, `columns` accepts comma-separated widths with
optional alignment. Use `*` for flexible space and `columnSeparator` for the
delimiter within each item. The vertical bar still separates rows.

```xml
<combobox width="320" height="32" columns="*,110:right"
          columnSeparator="/" items="Open/File|Copy/Edit|Paste/Edit"/>
```

#### Icons and colors in combo cells

Assign `Combo.OnGetCell:=TriggerCell` to supply a drawable and colors for
each visible cell. This works with both combo classes, including a plain
combo with no explicit columns. The handler receives zero-based row and
column indexes. It can look up the item in your own model or read
`TGuiComboBox(Sender).CellText[ARow, AColumn]`.

```pascal
procedure TEditor.TriggerCell(Sender: TGuiControl; ARow, AColumn: Integer; var ACell: TGuiComboCell);
begin
  case AColumn of
    0:
    begin
      ACell.Icon:=Resources.ImageDrawable('event');
      ACell.IconSize:=GuiSize(16, 16);
      ACell.IconSpacing:=8;
    end;
    1:
    begin
      ACell.Icon:=Resources.ImageDrawable('dot');
      ACell.IconSize:=GuiSize(8, 8);
      ACell.IconColor:=GuiColor(45, 196, 160);
      ACell.TextColor:=GuiMixColor(ACell.TextColor, ACell.IconColor, 0.25);
    end;
  end;
end;
```

- `IconSize` defaults to 16 × 16 logical pixels. Images keep their aspect
  ratio within the box. `IconSpacing` defaults to 6 pixels.
- `IconAlignment` defaults to the column alignment. Use `ghtaLeft` or
  `ghtaRight` to place the icon before or after the text. For a centered
  status indicator use `Combo.AddColumn(28, ghtaCenter)` and set
  `ACell.IconOnly:=True`. The cell value remains available to your code.
- `IconColor` multiplies the drawable's RGBA channels. White preserves
  the original colors. Use a white icon with transparency for a solid tint.
  `TextColor` starts with the theme's color for that cell. Disabled and
  classic highlighted text retain their theme contrast.
- `ACell.Compact` identifies the selected field, which uses column zero.
  Set `Combo.ShowSelectedIcon:=False` or XML `showSelectedIcon="false"`
  to keep cell icons in the popup only. Image combo thumbnails are
  independent. An editable field keeps the editor's text styling and
  hides the selected icon while editing a draft.

The combo borrows the drawables. Keep textures alive and reuse loaded
resources. The callback also runs during editable field measurement, so
keep it free of changes to the control or its items. The Test Lab's
[TriggerCell example](../Examples/01_test_lab/TestLab.App.pas) shares
one texture across all the icons.

### Separators and combo actions

Use `AddSeparator` in a `TGuiListBox`, `TGuiComboBox` or `TGuiDropDownButton`.
This also works in image, check, switch and radio lists and image combos.
Each separator occupies one normal row and retains an index in `Items`.
Mouse and keyboard selection skip it. Use `IsSeparator(Index)` when iterating.

```pascal
Combo.AddItem('Local');
Combo.AddSeparator;
Combo.AddItem('Shared');
Combo.ActionCaption:='+ New item';
Combo.OnAction:=AddItem;
```

The footer button stays below the scrolling rows, even with an empty list.
It closes the popup and calls `OnAction(Sender: TGuiControl)`. The handler
can add and select an item. The button itself leaves the selection unchanged.
Clear `ActionCaption` to hide the button.

`SeparatorText` matches the entire item string. It starts empty, so a literal
dash is an ordinary caption. The first `AddSeparator` uses `#31` if no marker
has been set. To designate dashes as dividers in XML, use
`items="Local|-|Shared" separatorText="-" actionCaption="+ New item"`.

### Combo box selection and navigation

`TGuiComboBox.Items` supports direct and batched string-list changes. Selection
follows its row through inserts, deletes, moves, exchanges and sorting, including
duplicate captions; application `Items.Objects` are untouched. Deleting the selected
row selects the next row at that position (or the last remaining row). Clearing
items resets selection to -1 and closes the popup. First population selects
the first selectable row. An explicit -1 remains deselected when adding to a nonempty list. `Items.Assign`
replaces rows and clamps the old index, without importing another list's selection.
`OnSelect` reports changes to the selected index, row identity or selected caption;
unchanged selection does not notify. Item changes cancel pending scrollbar gestures.
Only primary clicks operate the popup; Escape, cancellation and focus loss close
it. Up/Down and Home/End stay within the item range. `ItemHeight` must be positive
and finite. `DropDownCount` sets the maximum visible rows (default 6);
`VisibleItemCount` and `PopupBounds` expose the current layout. Attached popups
stay inside the context viewport, prefer complete rows, and open above the control
when that side offers more room. A viewport too small for a full row gets a clipped
row; an anchor filling the viewport uses an overlapping popup. Scrollbar range,
selection visibility and hit testing use the actual visible count, including after
resize. Popup geometry changes cancel an active thumb drag. XML supports `items`
(pipe-separated), `selectedIndex`, `itemHeight` and `dropDownCount`.
While the popup is open, arrows, Home/End and PageUp/PageDown move
`HighlightedIndex` without changing `SelectedIndex`. Enter/Space accepts the
preview; Escape, F4-close or focus loss cancel it. F4 opens a closed popup.
Closed-combo navigation still changes selection directly. `OnAccept` reports
explicit mouse/keyboard acceptance (or an `AcceptSelection` command), including
accepting an unchanged item; property assignments do not emit it. `OnSelect`
comes first when selection changes, with the popup already closed. Replacement
of selection/items in that handler suppresses stale acceptance, and either handler
may remove the combo. Popup scrolling clears stale hover/preview; Enter with no
highlight closes without accepting.

`TGuiComboBox.Editable=True` enables the shared Unicode editor; the default remains
noneditable. `Text` is a draft and `Editing` reports pending input. Enter or
`AcceptText` matches an exact item label (`FindText`) or accepts a custom value
with `SelectedIndex=-1`, without inserting items. `CancelEdit`/Escape restores the
last accepted value; focus loss preserves the unaccepted draft without committing.
`OnChange` reports buffer edits and direct Text assignments; selection-driven text
synchronization uses OnSelect instead. OnAccept reports explicit acceptance.
Caret/selection, clipboard, undo/redo and composition reuse TGuiEdit. Closed
editable Home/End move the caret; the arrow lane opens the popup. Active composition
blocks premature acceptance. Model updates preserve unrelated drafts/custom values;
replacing the selected row or explicitly assigning SelectedIndex restores its label.
XML additionally supports `editable`, `text`, `readOnly` and `placeholder`.
`AutoComplete=True` optionally completes typed/pasted prefixes and selects the
suggested suffix. Completion remains a draft; Enter accepts it. Typing plus its
completion is one undo step and one OnChange notification. Deletion, undo/redo,
and direct Text assignments do not trigger completion. `CompleteText` explicitly
completes an unselected draft when the caret is at its end. Completion respects
MaxLength, single-line text and grapheme boundaries.
`FindPrefix(Text, StartIndex)` searches forward without wrapping and returns -1
for an empty prefix or no match. Matching uses the platform's `SameText` by default;
`SearchCaseSensitive=True` uses exact matching. This is not Unicode normalization
or full Unicode case folding. `FindText` retains its exact-match semantics.
XML supports `autoComplete` and `searchCaseSensitive`.

Noneditable combos have `TypeAhead=True` by default. SDL text input searches labels
without editing them: closed combos change selection, while open popups move only
the preview highlight. Repeated letters cycle/wrap matches; successive characters
extend the prefix; Space extends an active multiword search instead of opening
the popup. Failed extensions retry the latest input as a fresh prefix.
`TypeAheadTimeout` defaults to 1000 ms and must be positive; the next input after
that interval starts fresh. `Search(Text)` feeds the same search mechanism and
`ClearSearch` resets it; `SearchPrefix` exposes the current buffer. Model/selection
changes, focus loss, popup toggles and navigation clear the buffer. Composition
preview does not search or accept; committed Unicode text does. The SDL host enables
text input for this read-only search mode, without making the combo editable.
Set TypeAhead=False to opt out; XML supports `typeAhead` and `typeAheadTimeout`.

### Tabs and pages

Choose `TGuiTabButton` for a standalone tab. Connect `Down` and `OnChange`
to your own content. Use `TGuiTabControl` for a strip that manages selection,
or `TGuiPageControl` to manage the content as well. Call `AddPage('Preview')`
and add the page's children to the returned `TGuiPage`.

`TGuiTabControl.Items` preserves selected row identity across insertion, deletion
before it, moves, exchanges and sorting, without using application Objects.
Deleting the selected tab chooses its nearest remaining replacement; Clear resets
selection to -1. Batch updates report final selection, and OnSelect also reports
selected-caption changes. Explicit deselection survives appending to a nonempty
list. Primary clicks and arrow/Home/End navigation respect disabled state and
control bounds. TabHeight must be positive and finite; short controls clip their
header/body safely. `TabEnabled[Index]` defaults to True and follows row mutations
without using Objects. Disabled tabs are muted, reject mouse/programmatic selection,
and are skipped by arrow/Home/End navigation. Disabling the active tab selects the
next enabled tab, then the previous if necessary, or -1 if none remain. Re-enabling
a tab preserves deselection until navigation or explicit selection. Assigning new
Items resets disabled flags; self-assignment preserves them.

`TabWidth=0` keeps equal-width tabs; set a positive width for fixed-width tabs.
`MinTabWidth` optionally prevents tabs shrinking below a usable width (default 0
preserves existing layouts). Overflow adds left/right scroll buttons and supports
mouse-wheel scrolling over the header. Scrolling does not change selection;
keyboard/programmatic selection and resizing reveal the active tab. Tab captions
are clipped to their own cells and the header viewport. `ScrollOffset`,
`MaxScrollOffset`, `HeaderViewport`, `TabRect(Index)` and `ScrollTabIntoView(Index)`
provide geometry and explicit scroll access. Oversized tabs reveal their leading
edge when selected. Widths must be nonnegative and finite; scroll offsets are
finite and clamped. `TabPosition` supports `gtpTop` (default) and `gtpBottom`;
the bottom header, overflow buttons and selection marker face the content above.
`AutoSizeTabs=True` sizes tabs to measured captions plus 24 units of horizontal
padding. `ItemWidths[Index]` sets an explicit per-tab width; zero inherits the
control's sizing mode. Precedence is per-tab width, positive TabWidth, content size,
then equal shares of the space left after fixed tabs. MinTabWidth applies to every
mode. If fixed tabs exhaust that space, flexible tabs fall back to equal-width
overflow cells (at least 24 units) rather than disappearing. Widths follow items
through moves/sorting without touching Objects; assigning
replacement rows resets them, while self-assignment preserves them. Font-metric or
caption changes remeasure on painting; before the first measurement, content sizing
uses an eight-unit-per-string-unit estimate. ContentWidth exposes total tab width.
Overflowing strips support primary-pointer dragging (`DragScroll=True`) and
inertial scrolling (`FlickEnabled=True`). Movement beyond four units starts a drag;
a simple click selects on release, whereas dragging does not change selection or
emit OnClick. Disabled tabs can be used as drag surfaces without being selected.
Nonoverflowing tabs retain immediate selection. Set DragScroll=False to retain
immediate selection everywhere, or FlickEnabled=False for drag-only scrolling.
Deceleration defaults to 2500 GUI units/second squared and must be finite/positive.
Moving reports drag/coast activity. Rendering frames advances coast motion;
ScrollOffset/Moving reads also update it. Focus loss/cancellation, changes to
items/layout, explicit selection/scrolling and new keyboard/wheel input stop motion.
The protected AnimationTime hook allows deterministic testing without sleeps.

XML `tabcontrol` supports pipe-separated `items` and `tabEnabled` flags,
`selectedIndex`, `tabHeight`, `tabWidth`, `minTabWidth`, `tabPosition` (`top` or
`bottom`) and optional `scrollOffset`.
It also accepts `autoSizeTabs` and pipe-separated `itemWidths` (one nonnegative
number per item; zero inherits sizing).
`dragScroll`, `flickEnabled` and `deceleration` configure pointer scrolling.
Enabled flags must be `true`/`false` and match the item count when supplied.
Omitted selection chooses the first enabled tab; -1 explicitly deselects. Disabled
selection requests follow the same rejection policy as the Pascal API. Selection
is applied before an explicit scroll offset, allowing an independently scrolled
initial view. Invalid tab configuration raises an exception; failed XML loads
clean up their partially created control tree.

### Scrolling

For a custom viewport, use a standalone `TGuiScrollBar`. Set `Orientation`
and `PageSize`, then update the viewport in `OnChange`. For a tree of child
controls, use a [scroll box](#scroll-box-input) to manage scrolling automatically.

Thumb proportions use the actual visible content height, excluding padding and
headers, rather than the track length. Resizing these controls clamps obsolete
scroll offsets during painting. The shared `GuiScrollTrackRect` and
`GuiVerticalScrollThumbRect` helpers keep painting and interaction geometry aligned.

Set `OverlayScrollBars` on an individual control or call `ApplyOverlayScrollBars`
on a container to update it and all its current descendants. The latter is a
one-time operation. Controls added later start with their own defaults.

```pascal
Context.Root.ApplyOverlayScrollBars(True);
Memo.OverlayScrollBars:=False;  // Leave room for the caret at the right edge.
```

XML accepts the same per-control option, for example
`<timeline overlayScrollBars="true"/>` or `<listbox overlayScrollBars="false"/>`.

| Controls | Default | What moves under the scrollbar |
| --- | --- | --- |
| Timeline, scroll box, property inspector | Off | Clip lanes or child controls fill the viewport on both axes. |
| Memo, code editor, rich text, chat, thumbnail list | Off | Wrapping, bubbles and tiles use the available width inside the padding. |
| List box variants, tree, list view, data grid | On | Row backgrounds and selection extend under the bars. Text and cell editors keep clearance. |
| Combo boxes, dropdown buttons and search suggestions | On | Popup highlights extend beneath the vertical bar. |

Overlay bars intercept pointer input over their tracks. Give editors extra
right padding if you need to keep the last characters clear of the thumb.
The Windows 95 theme retains its opaque rails and arrow buttons. On a
standalone `TGuiScrollBar`, the switch changes the track treatment only.
Its placement remains under application control.

By default a scroll box reserves space for each bar. Both axes share a clear
corner, and scroll limits use the reduced viewport.
`ViewportWidth`/`ViewportHeight` expose the most recently calculated visible area
(updated during arrangement, painting, input, and child addition). Fixed-width
content can therefore need horizontal scrolling when a vertical gutter appears.
Thumbs use a consistent minimum length, and standalone scrollbar drags retain
the pointer's grab offset instead of snapping the thumb to its center.

Scroll boxes, list boxes, memos, trees, list views, and standalone scrollbars share neutral
idle thumbs, wider hover thumbs, and an active drag accent. Configure gutter
width through `Theme.Metrics.ScrollBarSize` (minimum 8 logical units). Individual
styles expose `ScrollBarSize`, `ScrollTrackColor`, `ScrollThumbColor`,
`ScrollHoverColor`, and `ScrollPressedColor`. Existing custom `Track` and `Thumb`
image drawables retain their own appearance; slider/progress accents are unchanged.

Embedded vertical tracks are anchored to the control's outer right edge, with
four-pixel top/bottom insets, independently of content padding. List text and icons
end at least four pixels before the gutter. Larger explicit right padding is
still respected. By default list-box, tree, and list-view highlights span the interior
width beneath a translucent, dimmed scrollbar lane. Scrollbar input takes
priority over row selection. A list-view track begins below its header.
The list-view header spans the interior width, and its last column fills the
remaining space, including the area above the scrollbar. Earlier column widths
and text alignment are preserved; row text still stays clear of the thumb.
The header attaches to the top frame with a bottom separator rather than an
inset, separately rounded item background.

### List view columns

Use `TGuiTreeView` for expandable branches and `TGuiListView` for a table
with a shared header. `TGuiHeaderControl` also works independently. For typed
editing and virtual rows, see the [data grid](#data-grid).

![Studio list view with a multi-row selection](images/test-lab-lists-studio.png)

Header and list-view columns support dragging their dividers (four logical units
of hit tolerance), with a 32-unit minimum width. A highlighted divider indicates
the resize target. `ColumnWidth[index]` is writable; `ColumnsResizable := False`
disables interactive resizing. The list view's final column remains automatic
fill, so resize its left divider to change its available width. Pointer capture
keeps resizing active outside the header; releasing or cancelling ends the drag.

List-view headers sort on a completed click, toggling ascending/descending with
a direction indicator. Set `SortOnHeaderClick := False` for command-only headers;
`OnColumnClick(Sender, Column)` fires after optional sorting. `SortByColumn`
also works programmatically. Sorting is stable; `ColumnSortKind[column]` supports
text or numeric ordering (`gcskNumber`, dot-decimal/exponent notation). Ascending
numeric sorting places valid numbers before nonnumeric text. `OnCompareRows`
can override comparison: return negative/zero/positive through `AResult`. The
callback must not mutate the table or retain its borrowed row objects.

`MultiSelect` defaults to false. When enabled, Ctrl-click/Space toggles membership,
Shift-click/arrows extends an anchored range, Ctrl+Shift adds a range, and Ctrl+A
selects all. Home/End and PageUp/PageDown support the same modifiers; Ctrl+navigation
moves focus without replacing selection. Alt+Left/Right chooses a header;
Alt+Up/Down sorts it ascending/descending; Alt+Enter invokes its header command.
`SelectedIndex` is the focused row; assigning it replaces selection. Use
`RowSelected[index]`, `SelectedCount`, `SelectedIndices`, `SelectAll`, and
`ClearSelection` for membership. Selection and its anchor follow row identity
through sorting; a reorder alone does not fire `OnSelect`. Navigation reveals
the focused row. `CellText[row,column]` reads/writes cells; changing an active sort
key repositions the row. `AddRow` maintains active ordering and returns the new
row's current index. Row indices are therefore not permanent identifiers.

### Menus

For a short list of actions, call `TGuiDropDownButton.AddItem` for each
caption and handle `OnSelect`. For nested commands, use a menu bar or a
popup menu.

`TGuiMenuBar.AddMenu` creates an owned `TGuiMenuItem` tree. Use `Add(caption,
handler)` for commands/submenus and `AddSeparator` for separators. Items expose
`Enabled`, `Checked`, and `AutoCheck`; handlers have the `TNotifyEvent` signature
(`Sender: TObject`, the menu item). Menus own their descendants: do not free
items separately. Existing `AddItem`/`Items` flat-selector usage remains valid.

Use `PopupItemHeight` on a menu bar or a popup menu to set the height of
command rows in logical units. The default is 28. [Field notes](../Examples/06_portable/Portable.App.pas)
uses 44 for touch. Submenus, highlighting and hit testing use the same height.
The Delphi XML attribute is `popupItemHeight`.

Top-level captions use `TextHorizontalAlign` and `TextVerticalAlign` within each
`ItemWidth` slot. The bar defaults to left-aligned, vertically centered text and
a visible border. To integrate it into a header, set these properties on the bar.

```pascal
Menu.TextHorizontalAlign:=ghtaCenter;
Menu.ShowBarBorder:=False;
```

For content-sized tabs, use the width returned by `Menu.FitItems(Canvas, 14)`
when setting the bar bounds. Repeat after changing captions or fonts. Assign
`ItemWidth` to return to a uniform width. Each popup measures its longest
caption and widest shortcut independently and aligns shortcuts in one column.

Popup commands keep their own alignment, borders and separators. The keyboard
focus indicator remains visible on a borderless bar.

![Default menu bars on the left and centered, borderless bars on the right in Dark, Reactor and Studio](images/menu-bar-styles.png)

Click a caption to open; hover switches open menus and opens submenus. Tab can
focus the bar; arrows navigate, Enter/Space activate, Home/End select first/last,
and Escape backs out or dismisses. Disabled items and separators are skipped.
Clicking unused bar space or another control dismisses the whole menu tree.
The clicked control still receives the press. Windows custom and integrated
frames also dismiss open popups on caption and resize presses. Hovering over
the caption keeps popups open. Focus loss and input cancellation dismiss all
popups, including those opened without keyboard focus. Long menus stay within
the GUI viewport and support wheel scrolling and keyboard reveal.
Popup widths adapt to captions and shortcut labels, within `MinPopupWidth` and
`MaxPopupWidth` (defaults 180 and 420 logical units) and the window bounds.
Captions exceeding the maximum are clipped without overlapping shortcut labels.
Use `&File` / `&Save` to mark ASCII keyboard mnemonics (`&&` displays a literal
ampersand). Alt+F or F10 opens the menu; S invokes Save while that menu is open.
Set an item's `ShortcutKey` and `ShortcutModifiers` for application accelerators;
`ShortcutText` optionally overrides the generated display label. Focused controls
get first refusal on shortcuts, except Alt menu navigation/F10. Hidden/disabled
menus, disabled items, and background menus behind a modal cannot activate.

`TGuiPopupMenu` reuses the command/submenu model through its `Menu` root. Attach
the popup to the same context as its target (inside the modal for modal use),
then set `Target.PopupMenu := Popup` for right-click activation. Descendants
inherit their nearest ancestor's assignment. Alternatively call `PopupAt` with
GUI coordinates. The assignment is non-owning; detaching/freeing an attached
popup clears references from controls in that context. Command activation and
Escape restore previous eligible focus. XML can construct `popupmenu`; command
trees and target assignments are configured in Pascal.

### Mouse cursors

Controls expose `MouseCursorAt` and an optional `Cursor` override. Automatic
cursors cover text editing, links, splitters, column dividers, window movement,
and edge/corner resizing; captured drags retain their cursor outside the control.
The SDL host lazily caches native cursors and falls back to the default when a
platform cannot create one. Set `Host.ManageMouseCursor := False` to manage SDL
cursors yourself. Real OS cursor appearance still requires interactive checking.

### Dialog windows

Add a modeless dialog to `Context.Layers[glkDialog]`. For a modal dialog,
wrap it with `TGuiModalOverlay.CreateWithDialog(Dialog)`, size the overlay to
`Context.Root.Bounds` and call `Context.ShowModal(Overlay)`. The
[example](../Examples/01_test_lab/TestLab.App.pas) anchors the overlay to
all four edges and defers disposal until event dispatch has finished.

`TGuiDialog.AddButton` places actions in a right-aligned footer. The dialog
measures visible buttons, including their margins, `ButtonPanel.Padding`
and `ButtonPanel.Spacing`. Each button starts at 104 × 38 logical units.
Set `MinWidth` for longer captions. When a row no longer fits, whole buttons
wrap to the next row and the client area shrinks to make room. Widening
the dialog restores the original layout.

```pascal
Dialog.AddButton('Save', True, gmrOk).StyleClass:='Primary';
Dialog.AddButton('Discard', False, gmrNo);
Dialog.AddButton('Cancel', False, gmrCancel);
```

Read `Dialog.ModalResult` in `OnClose` to distinguish the actions. Enter
activates the focused button. An unhandled Escape in the active dialog
invokes its cancel button, even when another button has focus.

`TGuiDialog.WindowMode` defaults to `gdwmEmbedded`, preserving existing embedded
layout and callback-only close behavior. Opt into `gdwmFixed` for window styling
and activation, `gdwmMovable` for title dragging, or `gdwmResizable` for title,
edge, and corner dragging. Interactive geometry requires `Align = gaNone`.
Modes are presets for `Movable` and `Resizable`; set these Boolean options after
`WindowMode` to override them independently. `ShowTitleBar` is independent of
the preset, so a titleless window can still resize and receive focus. Without a
title bar there is no implicit move handle over the content. Embedded mode never
enables window dragging, regardless of the flags.

`TitleBarHeight` defaults to 32 logical units for dialogs, or 22 for a floating
dialog in [Windows 95](#windows-95). The minimum is 20. Caption text is
vertically centered within the painted bar. Hiding/showing the bar or changing
its height adjusts `Padding.Top` by that height difference, preserving the
content gap (default 8). Set custom padding after these options when you need
an explicit final inset. Title options can also be used on embedded dialogs.

`MinWidth`/`MinHeight` and optional `MaxWidth`/`MaxHeight` constrain resizing.
Escape during a drag restores its starting bounds; input cancellation ends it.
Modal overlays preserve user-moved positions across layout updates.

Call `Dialog.Activate` after attaching/showing it to raise it within its parent
and restore its last focused child (or focus its default button/the dialog).
Clicks on dialog contents activate the window; `Active` reflects descendant
focus. Tab navigation remains within the active dialog. Windowed `Close` hides
the dialog, closes its modal entry if present, and restores eligible prior focus
before invoking `OnClose`; it does not free the dialog. Removed controls are
pruned from focus history.

`TitleButtons` independently enables `gdbClose`, `gdbMinimize`, and
`gdbMaximize` (default `[]`). Buttons activate on release inside their original
hit area, never start a title drag, and disappear with `ShowTitleBar := False`.
Close reports `gmrClose`; Alt+F4 closes when the close option is enabled.
`WindowState` exposes `gdsNormal`, `gdsMinimized`, or `gdsMaximized`; the public
`Minimize`, `Maximize`, and `Restore` methods work without visible buttons.
Minimize requires a title bar and collapses the window to it, hiding the client
and bottom buttons while retaining an accessible restore action. Restore keeps
the previous normal/maximized state and restores eligible child focus. Maximize
fills the parent and follows its size; restoring returns to the saved normal
bounds. These states require window mode and `Align = gaNone`. Maximizing
also works with fixed-size dialogs. To move a dialog onto another monitor,
enable [desktop floating](#desktop-floating).

### Fonts

Register named fonts with `TGuiSDLTTFFontCollection.AddFont`, assign the collection
to `Host.Canvas.Fonts`, and set `Control.FontName` to the registered name. Unknown
names fall back to the collection's default font, then the canvas font renderer.
Each font looks up textures by exact text, RGBA and SDL renderer. A hit moves the entry to the front of the reuse queue. The cache evicts the least recently used entries above 512 textures or `CacheLimit` (8 MiB per font by default). Lowering the limit takes effect immediately. Set zero for transient text, for example a stream of unique values. A negative limit raises `EArgumentOutOfRangeException`.

The estimate in `CacheBytes` covers four bytes per pixel, the string payload and each entry object. `TextureBytes` counts only the pixels. Allocation overhead, the fixed lookup table and driver overhead are excluded. Surfaces are released after upload. Text larger than 65,536 pixels or the current budget renders transiently. `CacheCount` reports live entries. `PeakCacheBytes`, `CacheHits`, `CacheMisses`, `CacheEvictions` and `TextureUploads` are lifetime figures. `ClearCache` drops textures and advances `MetricsRevision`. Clear every affected font before replacing or destroying its SDL renderer.

On Windows, missing mathematical letters, symbols, fullwidth text and East Asian characters can use installed system fonts. The renderer opens these faces on demand and uses the same text runs for measurement and drawing. Coverage depends on the installed language fonts. The underlying text stays unchanged.

### Emoji font fallback

Use Unicode emoji in font-rendered text, including button captions,
list rows, menus, tabs, tooltips, dialog titles, and editor contents. Named and
embedded fonts use the same presentation rules. Ordinary text uses the selected
font. A default emoji such as 😀 uses the emoji font when available. For symbols
with both forms, U+FE0F requests emoji (♥️) and U+FE0E requests text (♥︎).
Keycaps, flags, skin tones, and joined sequences are measured and drawn together.

Each SDL_ttf renderer looks up its emoji face when created. Windows picks up Segoe UI Emoji from the Windows Fonts
directory. Linux checks common Noto Color Emoji locations and macOS checks for
Apple Color Emoji. Available glyphs and colours depend on the installed face.
The renderer centres each fallback emoji's visible artwork on the primary font's
capital letters, so transparent padding in the emoji font does not shift the icon.

To choose the face explicitly, set `PASSDL3_GUI_EMOJI_FONT` to a font file before
creating the renderers, or place `emoji.ttf` beside the executable. The environment
path takes precedence over the executable-local file, followed by system fonts.
If no fallback is available, rendering uses the primary font's usual missing-glyph
symbol. The segment display and LED matrix use their own glyphs. Test Lab's **Text & editing** page shows 🎮 Sub Count in both editors.

## Images and icons

Use `TGuiImage.Texture` to show an SDL texture directly. For a sprite or an
atlas region, assign a drawable to `TGuiIcon.Drawable` and set `Fit`.
Stretch fills the box, contain preserves the whole image and cover fills the
box by cropping. Keep each texture alive while its controls use it.

The [Rendering & themes example](../Examples/01_test_lab/TestLab.App.pas)
creates an atlas, obtains a named image from `TGuiResourceCatalog` and
compares all three fits. Try resizing the window after toggling logical size
to check coordinate conversion and clipping.

## Styling

![The same controls in Dark, Reactor and Studio, from top to bottom](images/theme-comparison.png)

`GuiDarkTheme` provides a restrained dark tool theme with rounded controls,
muted panel borders, accent selection, and an inset keyboard-focus outline.
`GuiReactorTheme` keeps square HUD geometry and its own palette. Apply a theme
after building the control tree; reapply it when switching themes.

`GuiStudioTheme` is a Resolve-inspired desktop preset with neutral charcoal
surfaces, coral accents, slate selection, recessed fields, and flat headers.
It recommends 13-unit type and 22-unit controls, with 24-unit rows/headers,
4-unit field corners, square panels, and a one-unit focus outline without a halo. The factory
and [Studio.gui-theme.ini](../Themes/Studio.gui-theme.ini) describe the same preset. Test Lab starts with
Studio and exercises all seven presets and Follow System in its automated captures.

```pascal
Theme:=GuiStudioTheme;
Metrics:=Theme.Metrics; // local TGuiThemeMetrics record
Metrics.ControlCornerRadius:=2;
Metrics.PanelCornerRadius:=0;
Metrics.FocusWidth:=1;
Theme.Metrics:=Metrics;
Theme.SurfaceGradientStrength:=0; // flat buttons and progress fills
Theme.SurfaceHighlight:=GuiColor(255, 255, 255, 0); // omit inset highlights
Theme.PopupShadow:=GuiColor(3, 5, 10, 96); // soften the shadow
Context.Root.StyleClass:='Window';
SaveButton.StyleClass:='Primary'; // filled accent action
CancelButton.StyleClass:='Quiet'; // transparent until hovered/pressed
GuiApplyTheme(Context.Root, Theme);
```

Import `PasSDL3.GUI.Theme.Files` to persist a theme with
`GuiSaveThemeToIni(FileName, Theme)`. Use
`Theme:=GuiLoadThemeFromIni(FileName, GuiStudioTheme)` to load it over
the Studio defaults, then call `GuiApplyTheme` on your control tree.

Ordinary buttons use the neutral style. Existing `Surface`, `Card`, `Muted`,
`Price`, and `Success` classes remain available. The two new button roles can
also be requested directly using `GuiThemeStyle(Theme, gtrPrimaryButton)` or
`gtrQuietButton`. Use named control fonts for heading/body/caption hierarchy.
Applying a theme copies values; apply local style overrides and image skins
afterwards. Newly added controls also need their theme applied.

`Style.CornerRadius` controls procedural surface/border geometry; zero restores
square edges. Unthemed `GuiButtonStyle` remains square for compatibility.
Disabled colour surfaces use `Style.DisabledBackgroundColor`; checked controls
retain their selected tint and gain hover/pressed feedback. Theme INI files
save geometry, focus width, and gradient strength; older files inherit missing values from
the supplied base theme.

`Theme.SelectionBackground` separates row/text selection from the primary accent
used by checkmarks, buttons, and slider fills. `Theme.HeaderBackground` controls
table headers, standalone headers, frame headings, and dialog title bars. Alpha zero in either
theme colour keeps the older derived appearance. The corresponding style slots
are `Style.Selection` and `Style.HeaderBackground` (drawables); a `gdkNone` header
retains each control's default header rendering.

`Theme.SelectionIndicatorWidth` controls the accent stripe on selected rows;
zero removes it. `Theme.FocusHaloStrength` controls halo opacity from 0 to 1;
zero removes only the halo, keeping the keyboard focus outline. Both properties
are also available per control through `Style`. All four theme settings round-trip
through INI; older files inherit missing keys from the supplied base theme.

Height/spacing metrics describe recommended layout sizes. Applying a theme sets
row heights and supported padding, but deliberately preserves application-owned
control bounds and font sizes. Use `Theme.Metrics.ControlHeight` when building
compact toolbars or inspector layouts; use an explicit font role for smaller text.

`Theme.Metrics.FontSize` is the recommended body font size. Register a font at
that size with your font collection and select it as the default; the theme does
not own a font engine or load fonts. Test Lab's **Theme default** font choice uses
13-unit text for Studio and 16 for Dark/Reactor. Its compact inspector has an
explicit 13-unit font role so its fixed layout also works when comparing themes.
For headings, set `TGuiFontSpec.Weight` to `gfwSemiBold`. When the requested
file is `segoeui.ttf`, the SDL_ttf renderer tries the adjacent `seguisb.ttf`.
For other families or a missing semibold face, it applies SDL_ttf bold to
the requested font.

`Theme.InputBorder` gives edit, memo, combo, and spin fields an independent outline
colour. Studio uses a nearly black outline around a recessed dark fill. Compact
single-line editors size their caret to the font and available content height.

Slider geometry is shared by `TGuiSlider` and `TGuiRangeSlider`:

- `Metrics.SliderTrackSize` sets track thickness (Studio: 3).
- A positive `Metrics.SliderThumbSize` selects a circular handle of that diameter
  (Studio: 9); zero retains the original rectangular handles.
- `Theme.SliderShowFill=False` removes the coloured value fill. The full control
  remains interactive even when its painted handle is small.
- `Theme.SliderTrackColor` and `SliderThumbColor` separate the neutral track and
  handle from action accents. Alpha zero retains the derived palette.

For all shared scrollbars, `Metrics.ScrollThumbSize` sets a stable thumb thickness
(Studio: 8); zero keeps the original 6-to-8 hover expansion. `ScrollThumbRadius`
sets the radius independently of panels (Studio: 4); -1 inherits the old rounding.
`Theme.ScrollThumbColor`, `ScrollThumbBorderColor`, and `ScrollThumbHighlightColor`
provide neutral fill, a one-unit outer stroke, and a half-unit inset highlight.
Transparent stroke/highlight colours omit those details. Hit areas and scrollbar
lane width are unchanged. These geometry settings also exist on `TGuiStyle`, and
all new theme settings round-trip through INI files.

Dark, Reactor and Studio give buttons a subtle vertical gradient. Dark and Reactor
also use gradients on selected rows. Studio keeps header and selection fills
flat. Editable surfaces stay flat in all presets. `GuiGradientDrawable` and
`FillRoundedGradient` support custom gradients with alpha.

`SurfaceHighlight` controls the inset light on gradient buttons and circular
slider handles. Texture and nine-slice buttons supply their own edges.
`PopupShadow` controls the soft outer shadow on menus, dropdowns and floating
dialogs within the host. Both settings accept `#RRGGBBAA` in the INI file's
`[Colors]` section. Set alpha to zero to disable the effect. Files without
these keys inherit the base theme. Numeric settings use a decimal point on
save and accept either a point or comma on load.

Keyboard and gamepad input reveal an inset focus outline. Mouse focus gives
fields a tinted edge. Set `Control.ShowFocus := False` or
`Context.ShowFocus := False` to suppress focus feedback. `Style.FocusWidth`
controls outline thickness and `Style.FocusHaloStrength` adjusts the halo.

Centered text uses a shared font cap-height reference (not each caption's ink
bounds), so descenders do not shift adjacent baselines. Half-pixel positions use
consistent rounding to avoid odd/even pixel jumps. Explicit top/bottom alignment
is unchanged. `CenterYOffset` remains available for font-specific optical tuning;
the stock themes no longer add a vertical text offset. Changing the default font
or clearing a font cache also invalidates edit caret measurements.

The canvas has non-abstract `FillRoundedRect`, `DrawRoundedBorder`, `DrawSurface`,
`DrawCheckMark`, and `DrawChevron` methods, so existing canvas implementations
continue to compile. Rounded spans use fractional horizontal edge coverage and
batch straight sections. Image, texture-brush, and nine-slice drawables retain
their existing rendering path. Rectangular child clipping and hit testing are
unchanged: corner radius is decoration, not a rounded content mask. This pass
does not add animation, shadows, automatic typography sizing, or text wrapping.

The Test Lab's Buttons, Lists, Ranges, Tabs, and Rendering sections exercise the
new appearance. Check all themes and keyboard focus as well as mouse states.

### Pixel theme and game controls

Use `PasSDL3.GUI.Theme` for `GuiPixelTheme` or load the
[Pixel INI](../Themes/Pixel.gui-theme.ini). The
[Ember Camp example](../Examples/07_ember_camp/README.md) shows a game overlay.
[Game in Test Lab](../Examples/01_test_lab/TestLab.Game.pas) demonstrates the controls
under every theme. Start Test Lab with `-game` to try them with Pixel selected.

```pascal
Theme:=GuiPixelTheme;
Theme.PixelFontScale:=1;
Host.ApplyTheme(Theme);
Host.Context.Root.BackgroundColor:=Default(TGuiColor);
Host.Context.Root.BorderColor:=Default(TGuiColor);
```

Build the control tree before applying the theme. Apply `GuiApplyTheme(Panel, Theme)`
to skin a single subtree. `PixelEdges` enables stepped faces, inset fields, block
arrows and corner focus marks. `PixelFontScale` independently selects the built-in
bitmap alphabet at 1–4 logical pixels per dot. The preset uses 2. Use 0 for normal
font rendering. Explicit `FontName` values take precedence. Choose `psg-pixel`,
`psg-pixel-2x`, `psg-pixel-3x` or `psg-pixel-4x` on individual widgets.

The SDL canvas draws printable ASCII directly. Runs containing other characters
use the configured SDL_ttf renderer. Without one, missing glyphs display as
question marks. Give multilingual editors a named Unicode font to keep caret
measurements consistent as the contents change. Allow room for the widest
caption at the selected scale. Use integer presentation and nearest sampling
for game textures. Forward the original SDL events to the host for input mapping.

#### Pixel coverage

The preset sets colors, geometry and default typography across the tree.
Shared faces and indicators use the pixel drawing paths. Controls with their
own rich text, gradients, icons, plots, native windows or custom drawables
retain those renderers. For example, a color wheel still shows a full spectrum.

| Area | PSG controls and options | Test Lab |
| --- | --- | --- |
| Commands | `TGuiButton`, `TGuiDropDownButton`, `TGuiToggleButton`, `TGuiLinkLabel`, `TGuiRibbonGroup.AddSplitButton` | Buttons & states, Tabs & menus, Desktop ribbon |
| Input | `TGuiEdit` with optional `PasswordChar`, `TGuiMemo`, `TGuiSpinEdit`, `TGuiSearchEdit`, `TGuiRichText` for display and `TGuiMarkdown` for formatted editing | Text & editing, Text & code, Markdown |
| Choices | `TGuiCheckBox`, `TGuiRadioButton`, `TGuiToggleSwitch`, `TGuiComboBox.Editable`, `TGuiListBox.Selection`, `TGuiSegmentedButton` | Buttons & states, Lists & selection |
| Values | `TGuiSlider`, `TGuiRangeSlider`, `TGuiKnob`, `TGuiColorPicker`, `TGuiColorWheel`, `TGuiDatePicker`, `TGuiTimePicker` | Ranges & HUD, Colour & position, Date, time & fonts |
| Layout | `TGuiTabControl`, `TGuiPageControl`, `TGuiExpander`, `TGuiScrollBox`, `TGuiScrollBar`, `TGuiSplitter`, `TGuiGroupBox`, `TGuiPanel` with optional `Card` style | Layout & scrolling, Tabs & menus, Studio inspector |
| Menus | `TGuiMenuBar`, `TGuiPopupMenu`, `TGuiToolBar`, `TGuiIconToolBar`, `TGuiRibbon`, `TGuiRadialMenu` | Tabs & menus, Desktop ribbon, Game |
| Data | `TGuiTreeView`, `TGuiDataGrid`, `TGuiListView`, `TGuiLabel` | Lists & selection, Data grid |
| Feedback | `TGuiProgressBar`, `Hint`, `TGuiRichToolTip`, `TGuiDialog`, `TGuiModalOverlay`, `TGuiNotificationCenter`, `TGuiStatusBar` | Ranges & HUD, Dialogs & layers |
| Game | `TGuiHotkeyEdit`, `TGuiInventoryGrid`, `TGuiCarousel`, `TGuiVirtualJoystick`, `TGuiDialogueChoices` | Game |

#### Game input and ownership

Import [Controls.Game](../Source/PasSDL3.GUI.Controls.Game.pas) and
[Controls.Hotkeys](../Source/PasSDL3.GUI.Controls.Hotkeys.pas) or use the facade.
Add each instance to its parent, which owns it. Supply callbacks on objects that
outlive the control. Gamepad support requires SDL gamepad initialization.
Tab moves between focusable controls. The south button confirms. The east button
moves focus out of a game control. The virtual stick accepts pointer input and
stays out of the tab order.

```pascal
Pack:=TGuiInventoryGrid.Create;
Panel.Add(Pack);
Pack.Bounds:=GuiRect(16, 16, 288, 144);
Pack.SetItem(0, 'Elixir', 4, 9);
Pack.SetItem(3, 'Elixir', 6, 9);

Replies:=TGuiDialogueChoices.Create;
Panel.Add(Replies);
Replies.Bounds:=GuiRect(16, 176, 288, 96);
Replies.Items.Add('Trade');
Replies.Items.Add('Rest');
Replies.OnClick:=ChooseReply;
```

- **Inventory** defaults to eight slots in four columns. Set `SlotCount` to 1
  for a single slot. The grid owns each item's string ID, count and stack limit
  (99 by default). `OnDrawItem` draws a sprite in the supplied bounds. The
  caller owns any textures. Drag within the grid or use arrows and two presses
  of Enter, Space or gamepad confirm to pick up and drop. `MoveItem` swaps
  different IDs, merges identical IDs up to the destination limit and leaves
  the remainder in the source. It returns false for a full stack, empty source
  or invalid destination. Explicitly clear occupied slots before shrinking.
  `OnChange` reports content edits. Focus loss cancels a pending move.
- **Carousel, dialogue and radial menu** own an initially empty `Items` string
  list. Adding the first entry selects it. `SelectedIndex` is zero-based and
  reads −1 for an empty list. `OnChange` reports selection changes and
  `OnClick` confirms the choice, even if it was already selected. Use left/right
  for presets and up/down for replies. The D-pad works like the arrow keys.
  Fill `Items` with the next set of replies in the click handler to branch.
  The application owns the story and preset behavior.
- **Radial menu** lays out short labels clockwise from the top. Place it around
  the pointer by subtracting half its size from the desired center. The caller
  controls visibility. Click a sector or sweep from the center and release.
  Releasing at the hub or outside cancels. A focused wheel takes the left stick
  for aiming. Use confirm to commit. Arrows cycle through sectors.
- **Virtual joystick** reports a unit-length maximum vector through `Axis`
  and `OnChange`, with positive Y downward. The center dead zone defaults to
  0.15 of travel. Set `DPad` for four directions. Release or cancel returns
  to zero. Touch uses PSG's single captured pointer.
- **Hotkey editor** defaults to keyboard shortcuts. Set `AllowDeviceButtons`
  to true and click the field or press gamepad confirm to arm the next input.
  It captures a key, left/middle/right mouse button or SDL gamepad button.
  Escape cancels. The clear glyph removes the binding. Use `BindingDevice`
  with `KeyCode` and `Modifiers` or `DeviceButton` to save a binding. Restore
  with `SetShortcut` or `SetDeviceButton`. Use `MatchesInput` on unhandled
  GUI events to trigger the assigned action without overriding UI navigation.

Delphi XML and the Form Designer support the five game controls. Populate
inventory stacks and connect the game logic in Pascal.

```xml
<gui width="640" height="420">
  <inventorygrid x="16" y="16" width="288" height="144" columns="4" slotCount="8"/>
  <carousel x="16" y="176" width="288" height="36" items="Low|High|Ultra" selectedIndex="1"/>
  <dialoguechoices x="16" y="228" width="288" height="112" items="Trade|Rest|Leave"/>
  <radialmenu x="328" y="16" width="192" height="192" items="Fire|Ice|Bolt|Heal"/>
  <virtualjoystick x="328" y="224" width="168" height="168" dpad="true" deadZone="0.2"/>
  <hotkeyedit x="16" y="356" width="288" height="32" allowDeviceButtons="true"/>
</gui>
```

### Windows 95

[![Folio with a navy title bar, classic buttons and a recessed note list](images/folio-win95.png)](images/folio-win95.png)

Select **Windows 95** in Test Lab or Folio, or launch either example with `-win95`.
Try `Folio.exe -win95 -simple` for a single toolbar. To apply the preset in
your own application, import `PasSDL3.GUI.Theme` and use the existing SDL host.

```pascal
Host.ApplyTheme(GuiWin95Theme);
```

The [INI preset](../Themes/Win95.gui-theme.ini) uses `ClassicEdges=1` in the
`[Theme]` section. Windows 95 uses square corners, raised buttons, recessed
fields and a dotted keyboard focus rectangle. Radio buttons and checkboxes
use 13-unit indicators with separate light and shadow edges. The suggested
font size is 13 logical units. The application still chooses its font.

The [combo preview](images/classic-controls.png) follows the pointer or arrow
keys. Enter accepts the highlighted row and Escape keeps the previous value.
When the popup closes, the focused, non-editable combo highlights its value.
An editable combo highlights the selected text.

[Classic scrollbars](images/classic-scrollbars.png) use a 16-unit width and a
two-tone track. Click an arrow for a line or step, click the track for a page,
or drag the raised thumb. Short tracks omit the arrows when there is too little
room. The arrows and thumb use the same geometry for painting and input.

[Dialogs and floating windows](images/test-lab-win95.png) use a navy caption
when active and a gray one when inactive. The default `TitleBarHeight` of 22
logical units includes the top frame, an 18-unit caption and a one-unit gap
below it. Each raised 16 × 14 button uses its visible bounds for clicks.
Setting `TitleBarHeight` explicitly keeps that height across theme changes.

In a custom application frame, Quick Access and search sit below the caption.
Drag the caption to move the window. The OS still draws native title bars.


## Verification

The [contribution guide](../CONTRIBUTING.md) covers the portable checks. For
native runs, initialize the binding submodule first. On Windows, keep both
SDL DLLs in `Bin/Win64/` so the runner can copy them to the test output.
Run the command for each installed toolchain.

```sh
bash Tests/run-tests.sh Linux64
bash Tests/run-tests.sh Win64
```

The runner builds and executes core regression tests, SDL integration tests,
and the Test Lab self-test, then builds and smoke-tests the other three examples. SDL uses its dummy video driver
and software rendering for these checks. Output goes under `Bin/Tests` unless
`OUTPUT_ROOT` overrides it. Win64 tests require WSL's Windows executable support.

The tests cover ownership, focus, docking, Unicode deletion, editing history,
multiline synchronization, popup/horizontal scrolling, tooltips, SDL coordinate
conversion, virtual gamepad attachment, font failure recovery, cache reuse, and
IME event routing. Use the [interactive checklist](../Examples/01_test_lab/README.md#interpreting-failures-and-limitations)
for physical gamepads, native IME candidate windows, clipboard integration,
system cursors and mixed-DPI displays. See [capture instructions](../Examples/01_test_lab/README.md#unattended-runs)
to compare render output across all nine theme choices.

Concrete controls are implemented in responsibility-based `Controls.*` units.
`PasSDL3.GUI.Core` contains only base controls/contracts/helpers; `Context` owns
runtime routing and layers. Aggregate units retain convenient exports. See
[ARCHITECTURE.md](ARCHITECTURE.md) for the complete owner map. Project-owned
code is MIT-licensed; third-party material retains the licenses listed in
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).
