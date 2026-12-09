# PasSDL3-GUI developer and control guide

This is the detailed behavior, integration, ownership, styling, and control
reference. Start with the [repository overview](../README.md) for screenshots,
requirements, and the shortest build path.

A native Pascal retained-mode GUI toolkit for SDL3 games, tools, menus, and HUDs.
Controls are persistent objects owned by their parent. The API is not Dear ImGui's
per-frame immediate-mode API.

The complete public facade exposes 70 visual control classes. See the
[architecture and migration guide](ARCHITECTURE.md) for implementation owners,
dependency rules, subclass/ownership contracts, and the public-field migration.

## List row sizing

List-based controls (`TGuiListBox`, `TGuiRadioGroup`, `TGuiCheckListBox`, and
`TGuiSwitchListBox`) reject nonfinite `ItemHeight` values and clamp finite values
below one to one GUI unit. Changing row height immediately reconciles scrolling
and reveals the selection without emitting a selection-change notification.

## Indicators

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

Progress bars support determinate and marquee modes. XML accepts `minValue`,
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
`Controls`) is a passive mixer-style level display. It does not acquire audio
or calculate RMS/peaks from samples; supply your chosen measurements on the GUI
thread. It is a digital dB meter, not a calibrated analogue VU instrument.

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
channels and initializes new channels to silence. The meter does not accept focus
or intercept pointer input; use a separate reset button as in the gallery.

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

```pascal
uses PasSDL3.GUI;

Timeline:=TGuiTimeline.Create;
Timeline.Bounds:=GuiRect(20, 20, 960, 400);
Timeline.Duration:=90000; // Int64 milliseconds
Context.Root.Add(Timeline);
Track:=Timeline.AddTrack('V1 / Video', gtkVideo);
Clip:=Timeline.AddItem(Track, 'Opening', 1000, 8000);
Clip.Color:=GuiColor(58, 111, 153);
Clip.Hint:='Drag the body to move; drag an edge to trim';
GuiApplyTheme(Timeline, GuiStudioTheme);
Timeline.ZoomToFit;
```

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
| Header chevron or double-click | Collapse/expand the track |
| Header M / L | Mute / lock the track |

Multi-selection applies to copy, cut and delete. A drag moves or trims the grabbed
clip only, matching the original timeline behavior. Moves find the nearest
unoccupied span; a full or locked destination leaves the last valid preview.
Trimming and programmatic `TryMoveItem` / `TryTrimItem` reject overlaps and invalid
spans. Snapping combines the `SnapInterval` grid with nearby clip edges and the
playhead (eight logical pixels); `SnapEnabled=False` disables it. Paste preserves
relative timing and track indices and rejects the entire paste if any destination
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
Programmatic population (`AddTrack`, `AddItem`, `Duration`, `AssignModel`) clears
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
track kinds/heights and lock/mute/visibility/collapse state. Invalid/truncated loads
leave the destination unchanged. Loaded objects receive fresh runtime IDs.
Selection, tags, textures and waveform caches are deliberately transient; this
format is independent of AVDesigner's JSON documents and is not an importer.

Delphi XML supports declarative timeline content:

```xml
<timeline duration="90000" pixelsPerSecond="34" snapInterval="100"
          rulerFormat="minutes" thumbnailMode="left">
  <track caption="V1 / Video" kind="video" height="90">
    <clip caption="Opening" start="1000" duration="8000"/>
  </track>
  <track caption="A1 / Music" kind="audio" locked="true">
    <clip caption="Music bed" start="0" duration="80000" muted="false"/>
  </track>
</timeline>
```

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
Handles remain seven logical pixels wide at every zoom.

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

## Build and run

The examples use SDL3 and SDL3_ttf. Delphi Win64 and FPC 3.2.2 Linux64 are tested.
The XML loader is an optional Delphi-only unit; it is not imported by the FPC
umbrella unit. The Linux SDL libraries must be installed in the linker/runtime
search path. Native DLLs/shared libraries are not committed; obtain them from the
SDL and SDL_ttf releases and place them beside the executable.

`uses PasSDL3.GUI;` exposes the control classes, context, public control enums,
and geometry/color/style factories. Specialized subsystem functions can still
be imported from their individual units. `Tests/PublicApiTests.dpr` intentionally
imports no other framework unit and constructs all 23 standard-list controls.

From WSL, using the supplied Delphi compiler setup:

```sh
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Win64
./Bin/Win64/BasicWindow.exe
```

On Linux:

```sh
bash build-wsl-generic.sh Examples/00_basic_window/BasicWindow.dpr Linux64
./Bin/Linux64/BasicWindow
```

`SOURCE_PATHS` defaults to `Source;Lib/SDL3/units`. Compiler and output overrides
are documented at the top of `build-wsl-generic.sh`. Font lookup supports common
Windows, Linux, and macOS locations; set `PASSDL3_GUI_FONT` to a font file to
override it. An executable-local `font.ttf` is another fallback.

For a comprehensive interactive gallery, build
[`Examples/01_test_lab/TestLab.dpr`](../Examples/01_test_lab/TestLab.dpr).
The [Test Lab guide](../Examples/01_test_lab/README.md) describes its 70-control
coverage, manual checklists, automated scenarios, screenshots, and reports.

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

The other examples are `Examples/02_shop_menu/ShopMenu.dpr` and
`Examples/03_reactor_hud/ReactorHud.dpr`. Pass `-smoke-test` to render one frame
and shut down. This exercises initialization, layout, rendering, and cleanup.

## Integration and ownership

Create a `TGuiContext`, add controls to `Context.Root`, and create a
`TGuiSDL3Host` with your SDL renderer and that context. Forward SDL events to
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

## Icon toolbars and tool windows

Use `TGuiIconToolBar` for a strip of flat command buttons. Each tool has a name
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

### Desktop floating

Each palette starts with `FloatScope = gtfsWorkspace`. Set
`Palette.FloatScope:=gtfsDesktop` to also allow a separate, borderless SDL
utility window. Drag the grip across the workspace boundary and the palette
follows the pointer onto the desktop while the button is held. Release to place
it, or press Escape to restore its starting position. A release inside the
workspace returns the palette there. Drag its skinned title bar to another display or back onto
an edge in `AllowedEdges`. Set `AllowedEdges:=[]` for a free-floating palette.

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

Pass SDL events from **all** windows to `Host.ProcessEvent` and call
`Host.Render` each frame. Handle the main window's close request by its ID.
The host routes palette input and close events and presents its desktop peers.
A desktop palette has its own focus and popup context. Closing it hides it
and preserves its contents. Set `Visible:=True` to reopen it in the workspace.
Destroying the original workspace also destroys its detached palettes.

Drawing uses an offscreen target on the main renderer, then copies the pixels
to the utility window. This preserves application textures, font caches and
custom control rendering across detachment, with one surface readback per
visible desktop palette per frame. When reapplying a theme by traversing the
main control tree, also apply it to any detached palettes.

## Editing, tooltips, scrolling, and fonts

`TGuiEdit` supports selection, clipboard operations, password masking, read-only
mode, Unicode character boundaries, and a bounded 128-state undo history.
Ctrl+Z undoes; Ctrl+Y or Ctrl+Shift+Z redoes. Single-line edits strip line breaks.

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
Bidirectional layout/editing, advanced script shaping, and additional script-specific
font sets/fallback are intentionally out of scope, not pending features. Editors
retain ordinary Unicode text with source-order, left-to-right layout; available
glyphs depend on the selected font. Full Unicode word breaking and rich text are
not implemented. Ctrl-word operations retain ASCII word classification but
step over complete graphemes, never splitting combining sequences.

Set an interactive control's `Hint` to show a tooltip. `Context.TooltipDelay`
defaults to 500 ms; `TooltipsEnabled` disables them. Long hints wrap at words and
explicit line breaks within `Context.TooltipMaxWidth` (default 320 logical units).
Tooltips are constrained to the GUI viewport; text taller than the available
viewport is clipped.

`TGuiScrollBox.ScrollX` and `ScrollY` support both axes. Horizontal wheels and
Shift+wheel scroll horizontally; horizontal scrollbars support dragging. Combo
boxes and dropdown buttons scroll their six-row popups with the wheel, and
keyboard selection keeps the selected item visible.
Popups with more than six items also show a draggable scrollbar. Clicking its
track or dragging its thumb scrolls without selecting an item or closing the
popup. Highlights extend beneath the dimmed lane; text stays clear of the thumb.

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

### Thumbnail lists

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

The list owns its items. The application owns the texture and the optional
`Data` object. Captions, drawables, and data can be updated via `Items[Index]`.
Use `DeleteItem` or `ClearItems` to remove entries. A selected item that is
deleted clears the selection to `-1`. Connect `OnSelect` for selection changes
and `OnActivate` for double-click or Enter. Wheel scrolling preserves selection.
Arrow keys follow the grid, Home/End reach its endpoints, and Page Up/Down
move by the viewport height. Only visible rows are drawn.

Delphi XML accepts `<thumbnaillist thumbnailWidth="160" thumbnailHeight="90"
selectedIndex="0"><item caption="Lake mirror"/></thumbnaillist>`. Assign the
item drawables after loading. The **Thumbnail gallery** in the Test Lab shows
how a collection selector and a size slider can drive the same list.

![Test Lab thumbnail gallery with a selected still and collection sidebar](images/test-lab-thumbnails-studio.png)

XML stack panels and toolbars accept `orientation` (`horizontal`/`vertical`),
`spacing` and `autoSizeToContent`, preserving constructor defaults when omitted.
Separators accept `orientation` and `thickness`. Thickness is finite/nonnegative;
zero hides the line and oversized values are clipped to the control's cross-axis
size. Stack spacing must be finite; negative spacing retains its existing zero clamp.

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

`TGuiSpinEdit` supports direct text editing by default. `Text` is the editable buffer;
`Value` is the committed integer. With `Live=False` (default), Enter or focus loss
commits; Escape restores the committed text. Parsed numbers clamp to MinValue/MaxValue,
while malformed or overflowing input is rejected. `InputValid` reports whether the
buffer parses within range; `CommitEdit` returns parsing success and `CancelEdit`
restores formatted text. Live mode updates only valid in-range entries.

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

### Combo box selection and navigation

`TGuiComboBox.Items` supports direct and batched string-list changes. Selection
follows its row through inserts, deletes, moves, exchanges and sorting, including
duplicate captions; application `Items.Objects` are untouched. Deleting the selected
row selects the next row at that position (or the last remaining row). Clearing
items resets selection to -1 and closes the popup. First population selects row 0;
an explicit -1 remains deselected when adding to a nonempty list. `Items.Assign`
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

Scroll boxes reserve gutters instead of painting controls beneath their bars.
Both axes share a clear corner, and scroll limits use the reduced viewport.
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
four-pixel top/bottom insets, independently of content padding. Text and icons
end at least four pixels before the gutter; larger explicit right padding is
still respected. List-box, tree, and list-view row highlights span the interior
width beneath a translucent, dimmed scrollbar lane. Scrollbar input takes
priority over row selection. A list-view track begins below its header.
The list-view header spans the interior width, and its last column fills the
remaining space, including the area above the scrollbar. Earlier column widths
and text alignment are preserved; row text still stays clear of the thumb.
The header attaches to the top frame with a bottom separator rather than an
inset, separately rounded item background.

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

`TGuiMenuBar.AddMenu` creates an owned `TGuiMenuItem` tree. Use `Add(caption,
handler)` for commands/submenus and `AddSeparator` for separators. Items expose
`Enabled`, `Checked`, and `AutoCheck`; handlers have the `TNotifyEvent` signature
(`Sender: TObject`, the menu item). Menus own their descendants: do not free
items separately. Existing `AddItem`/`Items` flat-selector usage remains valid.

Click a caption to open; hover switches open menus and opens submenus. Tab can
focus the bar; arrows navigate, Enter/Space activate, Home/End select first/last,
and Escape backs out or dismisses. Disabled items and separators are skipped.
Outside clicks, focus loss, and cancellation dismiss the menu. Popups stay within
the GUI viewport; long menus support wheel scrolling and keyboard reveal.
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

Controls expose `MouseCursorAt` and an optional `Cursor` override. Automatic
cursors cover text editing, links, splitters, column dividers, window movement,
and edge/corner resizing; captured drags retain their cursor outside the control.
The SDL host lazily caches native cursors and falls back to the default when a
platform cannot create one. Set `Host.ManageMouseCursor := False` to manage SDL
cursors yourself. Real OS cursor appearance still requires interactive checking.

`TGuiDialog.WindowMode` defaults to `gdwmEmbedded`, preserving existing embedded
layout and callback-only close behavior. Opt into `gdwmFixed` for window styling
and activation, `gdwmMovable` for title dragging, or `gdwmResizable` for title,
edge, and corner dragging. Interactive geometry requires `Align = gaNone`.
Modes are presets for `Movable` and `Resizable`; set these Boolean options after
`WindowMode` to override them independently. `ShowTitleBar` is independent of
the preset, so a titleless window can still resize and receive focus. Without a
title bar there is no implicit move handle over the content. Embedded mode never
enables window dragging, regardless of the flags.

`TitleBarHeight` defaults to 32 logical units (minimum 20). Caption text is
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
also works with fixed-size dialogs. For a palette that can move onto another
monitor, use a `TGuiToolWindow` with desktop floating enabled.
See [desktop floating](#desktop-floating).

Thumb proportions use the actual visible content height, excluding padding and
headers, rather than the track length. Resizing these controls clamps obsolete
scroll offsets during painting. The shared `GuiScrollTrackRect` and
`GuiVerticalScrollThumbRect` helpers keep painting and interaction geometry aligned.

Register named fonts with `TGuiSDLTTFFontCollection.AddFont`, assign the collection
to `Host.Canvas.Fonts`, and set `Control.FontName` to the registered name. Unknown
names fall back to the collection's default font, then the canvas font renderer.
Text rendering caches up to 128 text/color/renderer entries per font. Each cached
surface is limited to 65,536 pixels; larger strings are rendered transiently.
`CacheHits` exposes reuse for diagnostics.

## Styling

`GuiDarkTheme` provides a restrained dark tool theme with rounded controls,
muted panel borders, accent selection, and an inset keyboard-focus outline.
`GuiReactorTheme` keeps square HUD geometry and its own palette. Apply a theme
after building the control tree; reapply it when switching themes.

`GuiStudioTheme` is a Resolve-inspired desktop preset with neutral charcoal
surfaces, coral accents, slate selection, recessed fields, and flat headers.
It recommends 13-unit type and 22-unit controls, with 24-unit rows/headers,
2-unit field corners, square panels, and a one-unit focus outline without a halo. The factory
and `Themes/Studio.gui-theme.ini` describe the same preset. Test Lab starts with
Studio and exercises all three presets in its automated captures.

```pascal
Theme:=GuiStudioTheme;
Metrics:=Theme.Metrics; // local TGuiThemeMetrics record
Metrics.ControlCornerRadius:=2;
Metrics.PanelCornerRadius:=0;
Metrics.FocusWidth:=1;
Theme.Metrics:=Metrics;
Theme.SurfaceGradientStrength:=0; // flat inspector surfaces
Context.Root.StyleClass:='Window';
SaveButton.StyleClass:='Primary'; // filled accent action
CancelButton.StyleClass:='Quiet'; // transparent until hovered/pressed
GuiApplyTheme(Context.Root, Theme);
```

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

Dark/Reactor buttons and selected list rows use subtle vertical gradients; editable surfaces
remain flat. `GuiGradientDrawable(TopColor, BottomColor)` and the canvas method
`FillRoundedGradient` also support custom gradients with alpha. Hovered controls
use `Style.HoverBorderColor`; selected rows have an accent marker distinct from
the hover background. Gradients use the existing drawables API without changing
image/nine-slice rendering.

Keyboard/gamepad input reveals a focus outline and soft halo; mouse clicks hide
that keyboard treatment while retaining input focus. Controls now opt in by
default. Set `Control.ShowFocus := False` or `Context.ShowFocus := False` to
suppress it for custom interfaces. `Style.FocusWidth` controls outline thickness.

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
new appearance. Check all three themes and keyboard focus as well as mouse states.

## Verification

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
IME event routing. These checks do not replace interactive visual testing.

Concrete controls are implemented in responsibility-based `Controls.*` units.
`PasSDL3.GUI.Core` contains only base controls/contracts/helpers; `Context` owns
runtime routing and layers. Aggregate units retain convenient exports. See
[ARCHITECTURE.md](ARCHITECTURE.md) for the complete owner map. Project-owned
code is MIT-licensed; third-party material retains the licenses listed in
[THIRD_PARTY_NOTICES.md](../THIRD_PARTY_NOTICES.md).
