# Architecture and migration guide

Each control has one implementation owner. Applications can use
[`PasSDL3.GUI`](../Source/PasSDL3.GUI.pas) for the full facade or
[`PasSDL3.GUI.Controls`](../Source/PasSDL3.GUI.Controls.pas) for the control exports.
The [control index](CONTROLS.md) links individual classes to their units and examples.
See the [developer guide](DEVELOPER_GUIDE.md#integration-and-ownership) for the event
loop, resource lifetime and parent ownership rules.

## Unit ownership

| Unit | Primary public ownership |
| --- | --- |
| `PasSDL3.GUI.Types` | Geometry, color, brush, drawable, style, and input-event value types |
| `PasSDL3.GUI.Text` / `.Grapheme` | Text helpers, Unicode boundaries and grapheme navigation |
| `PasSDL3.GUI.Markdown` | Markdown block and inline parser, rendered text and source offsets |
| `PasSDL3.GUI.StateStrings` | Per-row state kept separate from application objects |
| `PasSDL3.GUI.Renderer.Canvas` / `.Renderer.SDL3` | Canvas drawing contract and SDL rendering backend |
| `PasSDL3.GUI.Resources` | Named images, atlas regions and drawables |
| `PasSDL3.GUI.Pixel` / `.Fonts.Pixel` | Stepped surfaces, focus marks, bitmap glyphs and metrics |
| `PasSDL3.GUI.Fonts` / `.Fonts.SDLTTF` | Font discovery, rendering, caches and emoji fallback |
| `PasSDL3.GUI.Assets.SDL3` | Bounded stream and bundled resource reads, UTF-8 decoding and caller-owned textures |
| `PasSDL3.GUI.Clipboard` / `.Clipboard.SDL3` | Clipboard provider and operating system adapter |
| `PasSDL3.GUI.Input.SDL3` | Conversion of SDL input into GUI events |
| `PasSDL3.GUI.Video.SDL3` | Renderer and surface creation with scoped floating-point exception handling for Mesa on Linux x86-64 FPC |
| `PasSDL3.GUI.Loader.Form` | Optional base class for the code behind an XML form |
| `PasSDL3.GUI.Loader.DOM` | Opt-in program startup for Delphi XML, with Windows COM or OmniXML |
| `PasSDL3.GUI.Loader.XML` | Optional [Delphi layout loader](DEVELOPER_GUIDE.md#xml-layouts) |
| `PasSDL3.GUI.Core` | `TGuiControl`, `TGuiContainer`, `TGuiPopupControl`, base events/layout state, the context-services contract, and shared scroll/focus helpers |
| `PasSDL3.GUI.Context` | `TGuiContext`, layer controls/kinds, focus, capture, modal state, routing, tooltips, and scheduled interaction updates |
| `PasSDL3.GUI.Diagnostics` | Frame timings, rendering counters and resource estimates |
| `PasSDL3.GUI.DevTools` | Optional host observer, visual picker, hierarchy, input trace and control-level paint samples |
| `PasSDL3.GUI.DevTools.Theme` | Live subtree preview and theme history using Theme.Files and History |
| `PasSDL3.GUI.DevTools.Resources` | Snapshot of named regions, shared textures and SDL_ttf cache metadata |
| `PasSDL3.GUI.Builder` | Keyed creation and reconciliation of direct children |
| `PasSDL3.GUI.Actions` | Shared actions, non-owning links and scoped shortcut registration |
| `PasSDL3.GUI.History` | Bounded command history and replay |
| `PasSDL3.GUI.Bindings` | Typed properties, editor synchronization, drag transactions and form generation |
| `PasSDL3.GUI.Controls.Colors` | Hex and visual colour picker with opacity editing |
| `PasSDL3.GUI.Controls.Containers` | Panels, frames, stack/grid/scroll containers, expanders, group boxes, transparent containers, and splitter |
| `PasSDL3.GUI.Controls.Text` | Labels, value labels, edit, memo, spin edit, and editor state |
| `PasSDL3.GUI.Controls.Inspector` | `TGuiPropertyInspector` hosts expandable sections, typed editors and reset actions. Test Lab supplies the designer binding. |
| `PasSDL3.GUI.Controls.Emoji` | `TGuiEmojiPicker` combines search, segmented buttons, a category dropdown and a thumbnail grid with custom tile painting. |
| `PasSDL3.GUI.Controls.Search` | `TGuiSearchEdit` builds on the text editor and uses a list box for optional suggestions |
| `PasSDL3.GUI.Controls.Notifications` | Timed and persistent notifications with per-card actions and input pass-through |
| `PasSDL3.GUI.Controls.Timecode` | Segmented timecode editing, drop-frame labels and rational frame conversions |
| `PasSDL3.GUI.Controls.Curves` | Normalized curve points, interpolation, tangent dragging and value preview |
| `PasSDL3.GUI.Controls.Nodes` | Owned graph nodes, typed sockets, links, grouping and interactive routing |
| `PasSDL3.GUI.Controls.Transforms` | Edit vectors, linked scale and rotation |
| `PasSDL3.GUI.Controls.Game` | Inventory stacks, carousel, radial menu, dialogue choices and virtual joystick |
| `PasSDL3.GUI.Controls.Plots` | Plot samples, distributions and percentage meter banks |
| `PasSDL3.GUI.Controls.Console` | Enter commands and browse logs |
| `PasSDL3.GUI.Controls.Textures` | Inspect texture pixels and channels |
| `PasSDL3.GUI.Controls.Prompts` | Confirm, validate or report progress |
| `PasSDL3.GUI.Controls.Feedback` | Show illustrated help and labelled states |
| `PasSDL3.GUI.Controls.DataGrid` | Typed columns, stored and virtual rows, provider queries, view mapping and in-place editing |
| `PasSDL3.GUI.Data` and `PasSDL3.GUI.Data.Pages` | Virtual list and tree records, bounded asynchronous page cache and thread-safe request completion |
| `PasSDL3.GUI.Selection` | Shared keyed selection and per-view range anchors, pointer gestures and edge scrolling |
| `PasSDL3.GUI.Columns` | Layout persistence by ID, visible columns, frozen regions and horizontal scrolling |
| `PasSDL3.GUI.Controls.Hotkeys` | Shortcut capture and formatting with focused menu-key handling |
| `PasSDL3.GUI.Controls.Tags` | Coloured tags and keyboard selection built on the search editor |
| `PasSDL3.GUI.Controls.Breadcrumb` | Path segments and an overflow combo for hidden ancestors |
| `PasSDL3.GUI.Controls.Commands` | Searchable command registry, results and invocation |
| `PasSDL3.GUI.Controls.Dates` | Inline calendar, popup date picker and segmented time picker |
| `PasSDL3.GUI.Controls.FontPicker` | Font family, size, style selection and live preview |
| `PasSDL3.GUI.Controls.Chat` | Message history, bubble layout, selection, unread count and delivery states |
| `PasSDL3.GUI.Controls.Markdown` | Themed Markdown viewer and source and visual editing over the memo |
| `PasSDL3.GUI.Controls.RichText` | Selectable styled text, links and inline drawables |
| `PasSDL3.GUI.Controls.Code` | Pascal highlighting, indentation, gutter and folding over the memo |
| `PasSDL3.GUI.Controls.Keyframes` | Keyframe tracks, timeline positions and shared curve editing |
| `PasSDL3.GUI.Controls.Waveform` | Sample peaks, selection, markers, zoom and seeking |
| `PasSDL3.GUI.Controls.Pads` | XY pad and stereo pan control |
| `PasSDL3.GUI.Controls.ColorWheel` | Hue, saturation and luminance editing |
| `PasSDL3.GUI.Controls.Gradients` | Colour and opacity stop editing and sampling |
| `PasSDL3.GUI.Controls.Files` | Directory enumeration, tree, breadcrumb, details and thumbnail views |
| `PasSDL3.GUI.Graph` | Shared viewport transforms and cubic Bézier drawing for curve and node editors |
| `PasSDL3.GUI.Controls.Numeric` | `TGuiNumericEdit` uses the text editor for precise input and adds horizontal dragging and numeric bounds |
| `PasSDL3.GUI.Controls.Images` | Image/icon controls and image-fit behavior |
| `PasSDL3.GUI.Controls.Buttons` | Button, delay/round/speed/segmented/toggle buttons, checkbox, radio button, and toggle switch |
| `PasSDL3.GUI.Controls.Range` | Slider, range slider, knob, scrollbar, and their interaction types |
| `PasSDL3.GUI.Controls.Animation` | Animated vector layers, light passes and deterministic playback |
| `PasSDL3.GUI.Controls.Progress` | Progress bar and activity indicator |
| `PasSDL3.GUI.Controls.Lists` | List boxes and row reordering, wheel picker, tree, header, list view, item template, combo box, and image combo box |
| `PasSDL3.GUI.Controls.ImageList` | Headerless image list box, column definitions, and cell action events |
| `PasSDL3.GUI.Controls.Thumbnails` | Wrapping thumbnail list, item ownership, grid navigation, and activation |
| `PasSDL3.GUI.Controls.Pages` | Tab button, page indicator, tab/page controls, pages, and tab item state |
| `PasSDL3.GUI.Controls.Menus` | Menu items, menu/popup bars, dropdown button, and menu helpers |
| `PasSDL3.GUI.Controls.Bars` | Toolbar, icon toolbar, tool buttons and overflow menu, command bar, status bar, and separator |
| `PasSDL3.GUI.Controls.Charts` | Dial gauge, scope, scope marker, multichannel VU meter, channel colors, and clip border styles |
| `PasSDL3.GUI.Controls.Displays` | Segment display geometry and masks, LED matrix glyphs, column layout and scrolling |
| `PasSDL3.GUI.Controls.Timeline` | Timeline drawing, hit testing, gestures, snapping, scrolling, and edit history |
| `PasSDL3.GUI.Timeline.Model` | Platform-independent tracks, clips, millisecond spans, media references, snapshots, and persistence |
| `PasSDL3.GUI.Controls.Designer` | Composition drawing, ruler and guide interaction, selection, resize handles, snapping, zoom/pan, and edit history |
| `PasSDL3.GUI.Designer.Model` | Platform-independent elements, bounds, layer ordering, guides, appearance, snapshots, and persistence |
| `PasSDL3.GUI.Docking.Model` | Panel IDs, split tree, tab order, minimum sizes and drop previews |
| `PasSDL3.GUI.Docking.Workspaces` | Named layout snapshots, stream and file persistence, display recovery |
| `PasSDL3.GUI.Controls.Docking` | Shared document strip and docking workspace, client hosts and tab interaction |
| `PasSDL3.GUI.Controls.Dialogs` | Dialogs, modal overlay, window modes, dockable tool windows, and the desktop peer contract |
| `PasSDL3.GUI.Theme` / `.Theme.Files` | Theme data/application and optional INI persistence |
| `PasSDL3.GUI.Host.SDL3` / adapters | SDL events, safe layout, lifecycle, renderer recovery and input |
| `PasSDL3.GUI.Callbacks.SDL3` and `Source/Native/psg_main.c` | Optional native startup. SDL owns the pump and final shutdown. The bridge defers events from other threads before entering Pascal. |
| `PasSDL3.GUI.Controls.Forms` | `TGuiForm`, the root of an XML layout, with the window settings that `TGuiAppWindow.UseForm` applies |
| `PasSDL3.GUI.Controls.TitleBar` / `.Controls.Ribbon` | Portable title strip, hit regions, tabs, responsive groups, gallery and action layout |
| `PasSDL3.GUI.Window` / `.Window.Win32` | SDL application window creation, attachment and placement. Win32 adapter for native caption messages |
| `PasSDL3.GUI.Host.SDL3.Desktop` | Native SDL utility windows for detached palettes, cross-window dragging and redocking |

Use `PasSDL3.GUI` in applications that want the complete public facade. Use the
smallest owning unit in libraries, custom controls, and compile-boundary tests.
`PasSDL3.GUI.Controls.Base` remains the base-control entry point and
`PasSDL3.GUI.Layout` remains the layout-container entry point.

Code that previously imported a concrete widget from `PasSDL3.GUI.Core` must now
import its category, `PasSDL3.GUI.Controls`, or `PasSDL3.GUI`. `Core` deliberately
does not re-export concrete widgets because doing so would reverse the dependency
direction and recreate a cycle.

## Dependency direction

Dependencies flow from applications and aggregate facades through integration and
control categories to `Core`, then to low-level value/text/canvas services.
Foundation units do not import control categories. Categories do not import the
aggregate units. Categories may depend on another category for real inheritance or
composition, but the graph must stay acyclic. The dependency checker records the
approved edges, including `Context -> Controls.Containers` for `TGuiLayerControl`.

Concrete context access is intentionally hidden behind `TGuiContextServices` in
`Core`. Controls use that non-owning contract for focus, modal, popup, and detach
operations. Theme, XML, and SDL host units are integration consumers and may import
the concrete categories they inspect.

## Subclass contracts

Custom controls normally derive from `TGuiControl` or a category class and override
only the narrowest relevant hook:

- `PaintSelf` draws the control; `Paint` and `PaintOverlay` retain traversal and
  clipping responsibilities.
- `Measure`, `Arrange`, `InvalidateLayout`, and `CompleteArrange` participate in
  layout. Child bounds are local to the parent.
- `HandleEvent`, `HitTest`, `HitTestOverlay`, `MouseCursorAt`, and
  `DispatchShortcut` customize input without bypassing context routing.
- `UpdateInteraction` handles timed repeat, hold, motion, or secondary-repeat work.
- `DetachedFromContext` releases non-owning interaction state; it must not free the
  context.
- `BeforePointerRelease`, `BeforeFocusedActivation`, `SuppressReleaseClick`, and
  the focus-scope/navigation hooks exist for specialized interaction semantics.
- Prefer the category-specific paint/format/search/animation hooks where present
  instead of reimplementing a complete control event path.

Callbacks may remove controls. Existing lifetime guards and post-callback exits are
part of the behavioral contract and must be preserved by overrides.

## Ownership and lifetime

An optional [application window](../Examples/04_folio/README.md#application-window) owns its host and title strip. Only the creating constructor owns the SDL window and renderer. The platform adapter detaches before the host and renderer are released. A ribbon owns its tabs and their groups. A group owns its editors and buttons. Application actions can outlive any number of these views.

`Parent.Add(Child)` transfers child ownership. `Remove` detaches without freeing;
`Clear` frees all children. Destruction of an attached control detaches it and clears
context references. A context owns its root and layers. An SDL host owns a context
only when the host created it.

Fonts, font collections, textures, and the SDL renderer remain caller-owned. Free
font caches/collections before their renderer. Resource regions refer to textures;
they do not own native SDL textures. Event handlers and `Data` are non-owning
references unless a more specific API explicitly says otherwise.

Controls report value changes through an optional `TGuiValueLink` in Core.
The concrete adapters live in Bindings. Context dispatch wraps `HandleEvent`
with the link's before and after hooks. Custom hosts should forward events to
`TGuiContext.ProcessEvent` to preserve focus, capture and edit transactions.
The application owns the builder, bindings, models and actions. Each model
owns its properties and command history. See [binding lifetime](DEVELOPER_GUIDE.md#binding-an-inspector).

Each [docking workspace](DEVELOPER_GUIDE.md#docking-workspaces) owns its layout,
named snapshots and a dialog host per registered document. Hosts retain the same
client controls during floating and redocking. Layout restoration swaps the model,
so keep stable panel IDs across restores and look up the new nodes when needed.

## Public field migration

Public class and record storage now follows the style guide: storage is private and
`F`-prefixed, while the established public names remain read/write properties. This
preserves ordinary assignments such as:

```pascal
Control.Bounds:=GuiRect(10, 10, 100, 30);
Style.BorderWidth:=1;
```

Delphi does not permit writing through a record-valued property. Migrate an old
nested field write by copying, changing, and assigning the complete value:

```pascal
Bounds:=Control.Bounds;
Bounds.Width:=200;
Control.Bounds:=Bounds;

Style:=Control.Style;
Style.Background:=GuiColorDrawable(GuiColor(20, 30, 40));
Control.Style:=Style;
```

The same rule applies to `Theme.Metrics`, event `Position`/`Delta`, padding/margins,
and any property passed to a `var`/`out` parameter. This is an intentional source
migration; direct field addresses and binary record-layout compatibility are not
promised.

## Supported checks

Run from the repository root:

```sh
node Tools/check-pascal-style.js
bash Tests/test-unit-dependencies.sh
bash Tests/run-category-import-tests.sh Win64
bash Tests/run-category-import-tests.sh Linux64
bash Tests/run-tests.sh Win64
bash Tests/run-tests.sh Linux64
bash Tests/run-tests.sh Linux64 delphi
bash Tests/compile-platforms.sh
bash Tests/run-callback-tests.sh
```

Use an unused `OUTPUT_ROOT` for fresh evidence. Build the normal interactive lab
with:

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64
```

The XML loader is Delphi-only. The main suites use the dummy video driver.
[Session checks](../Tests/run-linux-session.sh) run selected programs on
Wayland or X11. The [platform guide](PasSDL3-GUI-Cross-Platform-Guide.md)
separates compiler imports, packaged launches and physical input checks.
