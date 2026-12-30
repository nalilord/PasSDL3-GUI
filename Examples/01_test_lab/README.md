# Test Lab

[Overview](../../README.md) · [Screenshots](../../Docs/GALLERY.md) · [Control index](../../Docs/CONTROLS.md) · [Source](TestLab.dpr)

Test Lab runs the framework inside an SDL window. Its **33 sections** exercise
**129 public visual classes** across **Dark**, **Reactor**, **Studio**, **Win11 Light**, **Win11 Dark**, **System**, **Windows 95**, **Wallboard** and **Pixel**.
Use the sidebar to switch examples and the event log to see how controls respond.

[Start it](#start-it) · [Section map](#section-map) · [Interaction checks](#interaction-checks) · [Editor checks](#interactive-editor-and-notification-checks) · [Capture and test](#unattended-runs) · [Limitations](#interpreting-failures-and-limitations)

![Test Lab in Studio with LED matrix controls, navigation, event log and manual checks](../../Docs/images/test-lab-overview.png)

## Start it

Follow the [setup instructions](../../README.md#quick-start) to install the
SDL libraries and initialize the binding submodule. Run the following from the
repository root for Delphi Win64 under WSL.

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Win64
./Bin/Win64/TestLab.exe
```

Use these commands on Linux with FPC.

```sh
bash build-wsl-generic.sh Examples/01_test_lab/TestLab.dpr Linux64
./Bin/Linux64/TestLab
```

Launch with `-game` to open [Game](#game) in the Pixel theme. Use `-pixel`
for the same theme with the regular startup section.

Launch with `-win95` or select **Windows 95** in the top bar. Open **Dialogs & layers**
to compare the active and inactive captions, or press Tab on **Buttons & states**
to see the dotted focus rectangle. With the theme selector focused, press F4
and use the arrow keys to [preview another choice](../../Docs/images/classic-controls.png).
Press Escape to stay on Windows 95. Scroll to the bottom of **Layout & scrolling**
to compare the [scrollbars](../../Docs/images/classic-scrollbars.png) side by side.
The theme designer lists the preset as **Win 95**.

The thumbnail gallery and Composition designer share the bundled, generated stills in [Assets/Stills.bmp](Assets/Stills.bmp).
When distributing the executable separately, copy that file beside it. The
gallery uses the built-in scene previews when the sample file is absent. Font discovery and
`PASSDL3_GUI_FONT` work as in the other examples. The initial window is 1280x900;
its minimum is 1000x760. Each gallery section scrolls to expose its lower samples,
and scrolls horizontally when the window is narrow.

## Section map

The order below matches the capture numbers, from `page-00` through `page-30`.
For a first pass, try the preview slider on **Desktop ribbon**, then switch to
**Composition designer** and change a layer in the inspector.

| Section | Controls and cases |
| --- | --- |
| Buttons & states | Buttons, toggle, checkbox, radio exclusivity, four icon positions, link, enabled/disabled/hidden parent, mouse and keyboard activation, tooltip, hold-to-confirm delay buttons with checked/reset and disabled states, [rich tooltip and status strip](TestLab.Feedback.pas) |
| Text & editing | Emoji picker, categories, favourites and recent picks, labels and alignment, value label, editable/read-only/password/length-limited edits, multiline memo, clipboard, undo/redo, Unicode sample, native IME |
| Lists & selection | Drag reordering with insertion marker and optional connector, grouped list/combo/dropdown with separators and combo footer action, multi-column trigger picker with per-cell icons and colors, empty and single-item combo, tree branches, 100-row list view, standalone header, item template, radio group, scrollable checklist with checked/mixed/disabled rows, switch list with caption toggling and draggable indicators, wrapping hours/minutes wheels, nonwrapping quality wheel, empty and disabled wheels |
| Ranges & HUD | Both slider orientations, live/deferred/vertical/disabled/coincident two-thumb range sliders, both scrollbar orientations, live/deferred numeric spin editing, single-click/custom-repeat/wrapping variants and separate user-modification logs, zero range, segmented/ticked/threshold progress, reverse vertical progress, dial, animated scope, [plots, histogram and sparklines](TestLab.Plots.pas) |
| Layout & scrolling | Nested docking, padding/margins, anchors, frame header/footer, stack/grid, horizontal and vertical scrolling, splitter, group box, transparent containers, base classes |
| Tabs & menus | Standalone tabs, page control/pages and hidden-page focus, command menus with nested submenus, separators, checked/disabled items, grouped icon tools, overflow, [split workspaces and document tabs](TestLab.Docking.pas), workspace/desktop docking, command bar, separator, status bar |
| Dialogs & layers | Timed notifications, retry and dismissal, embedded dialog and overlay, live modal/non-modal/nested dialogs, default/cancel results, debug layer, focus loss, gamepad navigation/hotplug checklist, [standard dialogs](TestLab.Prompts.pas) |
| Rendering & themes | Image, stretch/contain/cover icons, resource atlas, nine-slice skin, line widths, nested clipping, alpha, three font roles, theme INI roundtrip, cache clear, logical presentation, [texture inspection](TestLab.Textures.pas) |
| Lifetime & stress | Create 1–1000 controls, clear/recreate, focus then remove, [refresh a keyed panel](../../Docs/DEVELOPER_GUIDE.md#building-a-dynamic-panel), resized windows, [runtime inspector](#runtime-inspector), [live frame timing, batch, cache and memory counters](../../Docs/DEVELOPER_GUIDE.md#profiling-and-repainting) |
| Checks & reports | Automated results, XML sample (Delphi), manual notes, exported reports |
| Studio inspector | Compact numeric fields and live sliders with reset actions, range slider, metadata edits and memo, grouped tags, scrollable audio format dropdown, nested scrolling, [bound layers and shared commands](TestLab.Transform.pas), [vector, angle and transform editors](TestLab.Transform.pas) |
| VU meters & mixer | Stereo and four-channel dB meters, draggable limiter, vertical/horizontal layouts, per-channel sizes and colors, peak hold and configurable clip outlines, disabled rendering, simulated levels, gain faders, mute and reset |
| Timeline editor | Drop-frame timecode, frame numbers, millisecond conversion, video/audio/title tracks, effect subtracks, clip drag/trim, snapping, ruler scrub, zoom/pan/scroll, lock/mute/collapse, copy/paste/delete, undo/redo, waveform/thumbnail drawing and day scale |
| Composition designer | Property inspector with live edits and resets, image combo scene picker, image list layer actions and reordering, ruler guides, group move, eight resize handles, aspect lock, marquee/Ctrl selection, grid/magnetic snapping, pan/zoom, layer order, lock/hide/overlap, copy/paste/delete, undo/redo, save/load |
| Segment displays | 7/9/14/16 layouts, text/glyphs, decimal points and colons, cell count and overflow, brightness, inactive bars, lamp test, disabled appearance |
| Thumbnail gallery | Four still collections, delayed search, keyboard and pointer suggestions, clear action, adjustable preview sizes, grid navigation, thumbnail selection and a larger preview dialog |
| Curve editor | Hold, linear and Bézier interpolation, grid snapping, preview playback, tangent editing, pan and zoom |
| Node editor | Typed audio and automation sockets, curved connections, selection, grouping, zoom and pan |
| Data grid | Typed editing, column resizing, sorting, filtering and virtual scrolling |
| Commands & tags | Shortcut capture, tag completion, path overflow and keyboard command search, [console and filtered logs](TestLab.Console.pas) |
| File browser | Live directory tree, breadcrumb navigation, details and thumbnails |
| Date, time & fonts | Calendar, date ranges, segmented time and live font preview |
| Rich text & code | Selectable spans and images, links, Pascal syntax, indentation guides, folding, blinking caret and edit menu |
| Keyframes | Multi-track diamonds, curve interpolation and timeline scrubbing |
| Waveform & pan | Generated samples, selection, markers, zoom and stereo balance |
| Colour & position | HSL wheel, XY pad and two independent gradient lanes |
| Chat & emoji | Bubble history, delivery states, unread count, emoji picker and message composer |
| LED matrix | Text, clipping, alignment, colour, shape, column count, brightness, glow, size, speed, inactive LEDs, lamp test and scrolling |
| Desktop ribbon | Title regions, shared actions, gallery previews, three ribbon modes, collapsed groups and keyboard navigation |
| Vector animation | [Nine animated polygons](TestLab.VectorAnimation.pas), palette and size controls, light sweep, frame presets, scrubbing and replay |
| Markdown | [All elements and Field notes](TestLab.Editors.pas), heading navigation, live source and preview editing, [formatting shortcuts](../../Docs/DEVELOPER_GUIDE.md#markdown) |
| Wallboard | [Traffic history and per-core meters](TestLab.App.pas), threshold colors, dropped frames and compact status lamps |
| Game | [Ember Camp](TestLab.Game.pas) with inventory stacking, radial spells, movement, dialogue, presets and input binding |

Select a section in the left sidebar. The manual checklist stays below
the sidebar, beside the event log. The log shows activation, value changes
and focus transitions. The status bar shows render submission
time, event count, focused/hovered/captured control names, and font-cache hits.
Text event logs report length, not the entered text.

Use **Mark pass** or **Mark fail** to record your assessment of the current section.
Manual sections initially read **NOT RUN** and automated checks never change that
status. Add reproduction details in the editable notes field near the bottom of
Checks & reports. **Export report** writes a timestamped text file beside the
executable and records its path in the event log. The theme roundtrip button
similarly writes a timestamped INI file there; files are retained for inspection.

The embedded dialog only logs results. The live-dialog buttons exercise modal
context behavior. Closed live dialogs are freed after event dispatch completes.
Dynamic control creation/removal is also deferred to avoid freeing the current
event sender from its callback.

## Interaction checks

### Game

[![Game section with a backpack, spell wheel, movement pad, conversation and settings](../../Docs/images/test-lab-game-pixel.png)](../../Docs/images/test-lab-game-pixel.png)

- Drag the four red elixirs onto the six. Nine should fit, leaving one behind.
  Swap the key with a crystal, then try the arrow keys and Enter to move it back.
- Drag from the hub to cast a spell or use the left stick and gamepad confirm.
  Change the graphics preset with the carousel. This demonstrates selection only.
- Move the joystick diagonally and release to center it. Switch to D-pad mode
  and check that only one axis changes at a time.
- Talk to Mira using up/down and Enter or gamepad confirm. Ask another question
  to return to the original choices.
- Click the binding and press a key, mouse button or controller button.
  Return focus to the wheel and try the binding. Unhandled inputs cast the
  selected spell. Escape cancels capture.

See the [pixel coverage and API guide](../../Docs/DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) and the
[standalone camp overlay](../07_ember_camp/README.md).

### Wallboard

Select **Wallboard** in the sidebar and the theme selector. Follow the
solid receive trace and dashed send trace. On SVR0 the outer ring shows RAM
and the inner ring shows CPU use. Press **Change load** to animate both
rings and the meter bank. Try a second press during the transition. Hover
over either ring, a CPU segment, a bar or a trace to inspect its data.
The meter bank shows the same
threshold colors for all twelve channels. Switch to a light theme to check
the tracks and labels. The [standalone example](../05_wallboard/README.md)
adds a continuously scrolling five-minute view, an update interval selector,
adjustable area fills, host details and rotation.

### Markdown

**All elements** opens with two photos from the Test Lab gallery. Compare the
inline and reference image syntax on the left with the rendered images on the
right. Ctrl+click the first footnote in **Visual edit** to jump to its definition.

Use **Jump to heading** to move both panes. Try **Lists and tasks** to toggle
a checkbox or **Tables** to compare column alignment. **Code** shows inline,
fenced and indented examples. The Pascal fence uses the code editor’s
syntax colors. The remaining sections cover links, image
fallbacks, escapes, entities, quotes, rules and all six heading levels.
Edit a heading to update the menu.

Switch to **Field notes** for a shorter document. Each sample keeps its own
edits until you close Test Lab. Switching samples starts a fresh undo history.

### Vector animation

Select **Vector animation** near the bottom of the sidebar. **Replay** brings
three tiles into place. Drag the timeline to pause or use the arrow keys
on the focused slider to step by 10 ms. **Play** resumes from the chosen
frame. Once the tiles settle, only the final two seconds repeat.

Jump to **Entrance** to see how the nine layers move together. Try **Light
sweep**, change the palette and drag **Preview size** while paused. Turn
off **Repeat light sweep** to compare the gradients without the highlight.

### Desktop ribbon

The lab opens on [Desktop ribbon](TestLab.Ribbon.pas). Choose Win11 Light or Dark.
Use the slider to narrow the preview. Switch to **Tabs only** and try Alt, H, 1, Enter.
Save keeps a snapshot of the draft in memory. Edit it and use Revert.
Try the same actions from Quick Access or File. Caption buttons only report
their commands. Run [Folio](../04_folio/README.md) to move a real SDL window.

![Ribbon controls and a draft in Test Lab](../../Docs/images/test-lab-ribbon-light.png)

### Message history

In **Chat & emoji**, click the smiley in the composer to search emoji.
Pick an emoji or type a message, then press Enter or click the round send
button. Send one to three emoji on their own to see the larger font.
The first message from each sender shows their name and matching initial.
Scroll up and click **Simulate reply**. Check that the view stays put, the
latest outgoing message gets blue checks, and the unread count increases.
Click the count to return to the bottom. Click a bubble and press Ctrl+C
to copy only the message. The example runs locally and keeps no history
after closing.

### Inspector and buttons

At the bottom of **Studio inspector**, move and rotate the card, link scale
and drag X, then adjust the four colour channels. Click an axis to reset it.
Enter −10 for rotation to check that the angle wraps to 350 degrees.

Scroll down in **Studio inspector** to find [Transform](TestLab.Transform.pas).
The left column is generated from [property descriptions](../../Docs/DEVELOPER_GUIDE.md#binding-an-inspector).
The right column previews both layers and shows the available commands.

1. Drag opacity and press Escape before releasing. Drag again, release and choose Undo once. Redo restores the final value.
2. Enter a blank name or an opacity above 100. Check the message below the slider. Escape discards a pending number.
3. Switch layers, change the fill, then return to the first layer. Each has its own history. Remove and restore a layer to create a fresh model.
4. Toggle **Show grid** from **Layer**, the grid icon, the button or the command palette. Press Ctrl+G with focus in this demo. All views should agree.

The capture run saves `transform-theme-0.bmp` through `transform-theme-2.bmp` alongside the original inspector screenshots.

In **Studio inspector**, click **Metadata** to bring **Audio configuration**
and **Delivery** up into view. Change the audio format, collapse the section,
and click its reset arrow. The section should stay closed. Reopen it to check
that the format returned to stereo. With a header focused, try Left, Right,
Space, Enter, and Tab. [Expander API](../../Docs/DEVELOPER_GUIDE.md#expanders)

Try the [segmented button](../../Docs/DEVELOPER_GUIDE.md#segmented-buttons)
in **Studio inspector → Tag**. The arrows select one tag at a time.
In **Buttons & states**, use the arrows to move between Red, Green and Blue,
then press Space to toggle each independently. Alpha is disabled. Try dragging
from one segment to another and releasing. The selection should stay unchanged.

The menus/pages gallery includes an interactive `TGuiPageIndicator` synchronized
with the page control above it. Click the dots, use arrow keys or Home/End while
focused, or turn the mouse wheel. Tab selection updates the dots too. Indicators
are passive by default in application code; set `Interactive := True` to opt in.

At the bottom of **Rendering & themes**, zoom into a still and drag the image. Watch
the footer coordinates and RGBA bytes. Switch channels and double-click to fit.
Check the pixel grid at 10× or more.

At the bottom of **Buttons & states**, hover over **Cycle preview status**.
Check the illustration, shortcut badge and coloured text. Escape closes help.
Move out and back in to show it again. Activate the button with Enter or a
click and check each state has a distinct glyph and name.

At the bottom of **Commands & tags**, type `ren`, press Tab and Enter to
simulate an export. Recall it with Up. Filter the log by warnings and search
for “proxy”. Copy a selected row with Ctrl+C. Pause and submit more commands,
then resume to follow new entries.

At the bottom of **Ranges & HUD**, hover over a synthetic frame timing sample
or use the arrow keys to pause and inspect the stream. Escape resumes it
when animation is enabled. Switch the RGB histogram to a constant signal,
then empty input. Scroll the worker trends to check clipping and a disabled row.

Ranges & HUD includes an indeterminate progress bar beside the zero-range slider.
Set `TGuiProgressBar.Marquee := True` to enable this mode and `MarqueeInterval`
to adjust the full animation cycle in milliseconds. Switching it off restores
the existing determinate value; disabled controls show a static muted pulse.

Tabs & menus also demonstrates `TGuiSpeedButton`: Grid/List share a positive
`GroupIndex`, and the icon-only button uses `Checkable`. `Down` holds selection;
`AllowAllUp` permits deselecting a grouped button. Try Space/Enter after tabbing
to a tool, and the search edit beside the toolbar separator.

In **Studio inspector**, click the **Clip colour** swatch or press F4 in its
hex field. Drag in the colour square and adjust the Hue and Alpha strips.
You can also type a hex value and press Enter.

### Combo box columns

On **Lists & selection**, open the **Any chat message** combo next to
**Field icon**. Each trigger has an icon and each category has a colored dot.
Scroll and select a category in the second column. The field should show
the trigger icon and name together. Turn off **Field icon** to hide just
the selected icon. See [Combo box columns](../../Docs/DEVELOPER_GUIDE.md#combo-box-columns)
for the Pascal and XML examples.

### Grouped lists and combo actions

On **Lists & selection**, try clicking the divider in the first list, combo
and dropdown. Arrow keys should skip that row. Scroll the combo and click
**+ New item** in the footer. The new row should become the selection.

### Docking and tabs

On Tabs & menus, narrow **Workspace width** to move commands into the overflow menu.
With **Allow desktop floating** checked, drag the dotted grip past the workspace boundary
to move **Editing tools** as a desktop window. Drag its title bar to another monitor
or back onto a workspace edge. Clear the checkbox to keep the palette inside the
workspace. **Restore tools** reopens it at the top. Drag the bottom edge
of the docked **Editing tools** bar to resize it. Press Escape mid-drag to
restore its original height.

Scroll to the [audio workspace](TestLab.Docking.pas). Click a cue to select its
range. Switch between **Editing** and **Mixing** and type in **Review**. Drag
a tab to a new group, resize a split and press **Save layout**. Switch presets,
then press **Recall**. Your notes should survive. **Save layout** keeps a snapshot
for this session. The [developer guide](../../Docs/DEVELOPER_GUIDE.md#saving-and-restoring-layouts)
shows how to persist it. Try **Pin / hide cues** and **Reopen notes**. Drag several files onto **Cue points**. The target should light up and append their names on release. Repeat with that panel detached and try cancelling before release. The demo reads no file contents.

With **Desktop float** checked, drag a tab outside the workspace and onto a
second monitor. Try Escape mid-drag, then release on that display. Check focus,
Ctrl+W, menu shortcuts and modal blocking. Save the layout, remove the display
and recall it. Confirm the title is reachable. Repeat at 100%, 150% and 200%
scale with the second display to the left of the primary display.

The same gallery has standalone `TGuiTabButton` examples beside the integrated
tab control. These show icon/caption and disabled states; arrow keys wrap through
enabled peers. Use `Down`/`OnChange` to connect these tabs to application content.

Radio buttons on Buttons & states support arrow-key selection within their
`GroupName`, skipping hidden/disabled peers. Programmatic `Checked := True`
now enforces the same exclusivity as clicking, and `OnChange` logs transitions.

### Lists and scene selection

Select a row in **Lists & selection** and press **F2**. Type a name and press
**Enter** to save or **Escape** to cancel. Try a switch or check list and
verify that the toggle keeps its state. In **Composition designer**, rename
the unlocked **Title** layer and try **Undo**. The text on the canvas stays
the same. In **Thumbnail gallery**, rename a still and switch collections.
Only the display name changes, and the original image file stays untouched.

On **Lists & selection**, drag a row in the first list. Release at the marker
to insert it, or hold near an edge to scroll. Toggle **Show drag connector** below
the list to compare the two marker styles. **Composition designer** uses the
same gesture in **Layers** to change stacking order. The Layers panel uses
`TGuiImageListBox`. Click the eye or padlock to change just that layer, or
drag the thumbnail or name to reorder it. The badge shows the stacking position. Drag a guide from either
ruler, move it across the canvas, then try Undo and Redo. Returning it to its
ruler deletes it.

On **Composition designer**, open **Scene** above **Layers** to switch between
Live, Talk, Starting, and Ending. The canvas and layer list follow the selection.
Try deleting a layer in Talk, switching to Live, then returning to Talk and
choosing **Undo**. The count in the picker follows your edits. **+ New scene**
opens an empty canvas where you can load a previously saved layout.

Scroll to the bottom of Lists & selection for `TGuiRadioGroup`, a full-row,
scrollable option group. Click the caption or indicator, navigate with arrows or
Home/End/PageUp/PageDown, and verify wheel scrolling does not select another row.
Its `Items`, `ItemIndex`, and `OnChange` API also retains the list-box aliases
`SelectedIndex` and `OnSelect`.

### Range input and button shapes

Ranges & HUD has a release-only slider beneath the zero-range and marquee row.
Drag to preview, release to snap in steps of 10, or press Escape to cancel.
Use `Live`, `StepSize`, and `SnapMode` to configure this behavior; `PreviewValue`
exposes the thumb's pending value while `OnChange` reports committed changes.

Buttons & states includes `TGuiRoundButton` circles, pills, an icon-only example
and a disabled example. `Radius=-1` (default) follows the control size; set a
nonnegative radius for explicit rounding. This choice survives theme changes.

Scroll down on Ranges & HUD for `TGuiKnob`: circular/stepped/wrapping examples,
a horizontal relative knob with a custom semicircle, and a vertical deferred knob.
`InputMode` selects the gesture; `DragDistance` controls relative sensitivity.
`SetAngles` configures the clockwise arc in degrees from the rightward axis.
The wrapping example logs `OnWrapped` directions. Non-wrapping examples stop at
their endpoints when dragged through the arc gap; deferred wrapping reports the
preview crossing without committing the value until release.

The lab is extensive, not an exhaustive proof of every public method or possible
state combination. A control's presence, an automated behavior assertion, a
successful frame submission, and a human visual check are different results.

## Interactive editor and notification checks

### Notification center

At the bottom of **Dialogs & layers**, open each standard prompt with the
desktop checkbox on and off. Decline confirmation with Escape, clear the
rename field and enter an out-of-range speed. Cancel an export during the
marquee, then let a second export run to completion. The export is simulated.

In **Dialogs & layers**, stack a timed notice above a persistent error. Click Retry to replace the error with a timed success notice. Check that the cross dismisses a card without retrying.

### Timecode editor

In **Timeline editor**, step the frame field below the tracks, then scrub the ruler. Compare the timecode with the frame number and millisecond readout. Try the transition from `00:00:59;29` to `00:01:00;02` in Day scale.

### Curve editor

In **Curve editor**, enable Play preview or scrub the slider. Change the selected outgoing segment between Hold, Linear and Bezier. Watch the opacity readout while moving either handle. Double-click empty space to add a key, then Delete to remove it.

### Node editor

In **Node editor**, drag the Microphone group, add Gain, then drag from Music bed to its input and from its output to Aux. Try the amber Automation output on an audio input. Right-click a socket to disconnect it. Use Reset graph to restore the demo.

### Data grid

Double-click a frame count, enter a word and press Enter. The cell should stay open for correction. Enter a number, sort by Frames and check that the same clip stays selected. Drag a header divider, click an Include box, then filter for `Coast`. Switch to **1 million rows**, click the grid and press End. The read-only grid has 100 columns. Shift+wheel scrolls across the metadata fields. The ID column and first row stay fixed. Drag headers to reorder. Enable **Simulate delayed pages** to watch the placeholders fill after 320 ms. Sorting is disabled for this generated dataset. In **Edit clips**, Shift-click a second header to extend sorting. The list view in the lists demo also supports double-click editing. Switching back preserves your edits to the clip table.

### Commands & tags

Click the shortcut field and press Ctrl+P. Search for `ctrl+p` in the command palette and press Enter. The Approved tag appears. Type `a` into the tag field and use Down and Enter to add a suggestion. With empty input, press Left and Delete to remove a tag. Use the breadcrumb overflow to select a hidden ancestor and check **Last action**.

### File browser

The page starts in `Docs/images` when available and falls back to the example directory or working directory. Browse folders with the tree, breadcrumb or Up. Sort by Bytes, select a file and switch to Tiles. Double-clicking a file reports its name in the demo. Folders open in place. The example loads BMP previews and uses PNG previews when the SDL runtime provides `SDL_LoadPNG`. Other files show an extension badge.

### Date, time & fonts

Pick two days in February 2028 in reverse order. Both views should show the same range.
Try crossing the unavailable 22nd, type a valid range and press Enter, then use F4 to
open the popup and Escape to dismiss it. Type two digits per time segment and
change the title font, size, bold and italic settings.

### Rich text & code

Drag across the notes and copy the selection. The lighthouse has a text description.
Click **Select the title cue** to jump to the script. Click an arrow in the gutter to
fold a block. Tab indents, Shift+Tab outdents and Escape leaves the editor.
Check that the current line follows the caret and the caret blinks when idle.
Select some code and right-click or press Shift+F10. Try Copy, then reopen
the menu and press Escape to return to the same selection.
See [TestLab.Editors.pas](TestLab.Editors.pas) for both desktop examples.

### Keyframes

Scrub either ruler, switch tracks, move a diamond and edit its curve point.
Double-click a lane to add a key. Press 1, 2 or 3 for hold, linear or Bézier.

### Waveform & pan

Drag across the audio, right-click to add or remove a marker, scroll to zoom
and middle-drag to pan. Click **Fit audio** to realign the ten-second view
with the timeline. Drag the balance through centre with and without Alt.
The sample data is generated in memory. The demo has no audio playback.

### Colour & position

Select a lower stop and move the wheel puck, then select an upper stop to
change opacity. Double-click to add a stop. Compare the three interpolation
modes. Enable **Snap** and hold Alt to move the XY crosshair freely.
See [TestLab.Creative.pas](TestLab.Creative.pas) for all three media examples.

## Coverage

### LED matrix and segment displays

Select **LED matrix**. Change the message to `STUDIO 04 ON AIR`
to start scrolling, then turn off **Auto scroll** and compare the three
alignments. Try square LEDs, choose a colour, and drag the brightness, glow
and dot size sliders. **Lamp test** lights all seven rows. The recording
indicator, timecode and live ticker below use independent settings.

**Segment displays** has an editable preview and examples of
7-, 9-, 14-, and 16-segment layouts. Change the type, text, capacity, and brightness;
toggle inactive bars, lamp test, and disabled rendering. Try `12:34:56` with eight
cells or `-23.5` with four. Overflow shows dashes. The nine-segment variant adds
two centre vertical bars to the seven-segment layout.

### Composition designer

**Composition designer** starts on Talk, a 1920x1080 stage with two camera
stills, a lower third, and text layers. Select and move layers, drag the
eight handles, marquee-select, and test grid/magnetic snapping. Shift+resize
keeps aspect ratio; Alt bypasses snapping; Ctrl+wheel zooms and middle-drag pans.
The commands below the canvas control layer order, locking, visibility and overlap.
Save/Load write or read the active scene using `designer-layout.pasd` beside the executable.

Select **Title** and try the [property inspector](../../Docs/DEVELOPER_GUIDE.md#property-inspector)
below **Layers**. Change the caption, pick a text colour or drag **X**. Undo
restores the entire drag in one step. Select **Camera / wide** for image sizing,
fill and border colours. Collapse **Appearance** to reach **Layer** and try
the lock and visibility switches. Each reset arrow restores the value from
when you selected that layer. Selecting several layers hides the inspector.
The demo connects the two reusable controls, `TGuiDesignerSurface` and
`TGuiPropertyInspector`, in `TestLab.Designer.pas`.

The VCL AVDesigner sources remain untouched and are not a dependency.

### Timeline editor

**Timeline editor** starts with **Overlay scrollbars** enabled. Scroll down to
the locked reference track, then toggle the checkbox beside the timecode
readout. Compare the lower-left corner and drag both thumbs to their limits.

The demo shows overlapping Colour and Motion effects under V1.
Drag Slow zoom to a camera cut and try Alt to bypass snapping. Use the V1
chevron to hide or show both lanes. Lock or mute V1 to affect both, then try
the individual M and L buttons. Double-click a header to compact the row.

The demo includes video, audio and title tracks, generated waveforms, bundled
still previews, drag/trim previews, snapping, undo/redo and a day-scale example. The toolbar supplies editing/navigation commands, a
continuous zoom slider, and Select none. The slider follows Ctrl+wheel zoom as
well and stays draggable while the gallery updates. Drag a track's lower separator
to resize its height, including on locked tracks; release commits one undo step
and Escape cancels. Clip captions sit beneath their previews, selected clips have coral
outlines, and the fixed time display retains millisecond precision. The
instructions below the editor explain mouse and keyboard gestures. The demo uses still images and generated waveforms with no media decoder. The existing AVDesigner project is not a dependency.

### VU meters and mixer

In **VU meters & mixer**, drag down from the top of the **A1** bars.
The simulated signal stops at the selected dB ceiling. Drag the yellow line
back to the top to bypass it, or press **Escape** during a drag to undo it.
Try dragging left from the right edge of the continuous stereo meter too.

Choose **Per channel** under **Bar size** and **Bar colors** to see
individual widths and colors on the four-channel meter. Compare **Rectangle**
and **Rounded** under **Clip border**, then switch **Border color** from
**Theme** to **Black**. Raise a gain fader to latch a clip light and use
**Reset peaks / clips** to clear it. Turn off **Animate simulated levels** to
pause the generated signal while comparing appearances.

### Text and emoji

**Text & editing** includes an [emoji picker](../../Docs/DEVELOPER_GUIDE.md#emoji-picker).
Select a word in the title or memo and search for `woman technologist`.
Click one of the six results or press Enter to insert it. Undo restores the
word and its selection. Right-click a tile or press Space in the grid to
toggle a favourite. Check **Recent** for the most recent picks. The heading
tracks the destination while you search. Try the limited field with a long
family emoji to check that it stays intact when the sequence cannot fit.

### Thumbnail gallery

**Thumbnail gallery** shows 16 captioned stills. Ctrl toggles individual stills and Shift extends a range. Drag a rectangle across multiple rows and hold at an edge to scroll. Escape cancels a drag. Search retains selected keys, including hidden stills. Changing collections starts a new selection. Try typing `light` into
[Search stills](../../Docs/DEVELOPER_GUIDE.md#search-edit). Suggestions appear
as you type and the gallery filters after 250 ms. Use Down and Enter to pick
a suggestion. Escape closes the list, then a second press clears the search.
The clear button restores the active collection and its previous selection.
Switch collections to keep the query and narrow the search to a different
set of stills. Resize the previews and navigate the grid with the arrow keys. Double-click a still or press
Enter to open the larger preview. The collection sidebar and size slider are
example controls around the reusable `TGuiThumbnailList`.

### Studio inspector

**Studio inspector** remains available as a compact interactive example with
charcoal surfaces, coral accents, recessed fields, 13-unit text, neutral slider
dots, and outlined scrollbar thumbs. Use the
theme selector to compare Studio, Dark, and Reactor. Studio's independent header
surface applies to tables, standalone headers, and dialog title bars; it disables
selection stripes and focus halos while retaining keyboard focus visibility.

On **Studio inspector**, drag a Transform number left or right and hold Shift
for fine adjustment. Double-click to type a decimal point or comma. Press Enter
to commit or Escape to cancel. Ctrl+click resets any Transform field. The four
slider rows also have reset arrows. Invalid values restore the
current value and finite values clamp to the range. Scroll the metadata pane,
edit comments, choose a tag, and open the audio format dropdown near the bottom.
The scrollbar keeps its width while hovered/dragged. Inspector controls retain
their compact font when switching themes; other gallery controls use the font
selector, whose **Theme default** choice follows the theme's recommended size.

The Dark theme uses rounded surfaces and quieter borders. Buttons
demonstrates a filled **Primary action**, neutral buttons, a **Quiet action**,
checked checkbox, and circular radio indicators. Tab selection uses an accent
underline; combos, dropdowns, spin fields, and tree branches use directional
glyphs. Switch to Reactor to compare the square HUD treatment. Use Tab to check
the inset focus outline, and hover/click the toggle to check selected-state
feedback. The theme INI roundtrip also checks corner-radius metrics.

Scroll down in Buttons & states for 28–31 px alignment samples and captions
with/without descenders. Compare body/mono/large fonts and all nine theme choices. Buttons
and selected rows now use subtle gradients; list/tree/table hover is separate
from the selected-row accent marker. Tab/gamepad navigation shows the focus
outline and halo by default; mouse clicks remove that keyboard treatment.

For customization and compatibility details, see [Styling](../../Docs/DEVELOPER_GUIDE.md#styling).

At the bottom of **Layout & scrolling**, toggle **Overlay scrollbars** to
compare the scroll box, memo, tree and list view. The same switch controls
the two-axis scroll box above them. Check that the selected rows extend
under the bars only in overlay mode. Try **Ranges & HUD** for standalone bars.
Grab each thumb near either end: it should stay under the grab point. Check idle,
hover, drag, both-axis gutters/corner, and content near the far scroll limits.
List boxes, memos, trees, and list views should use the same neutral thumb treatment.
### Scrolling and resizing

On Lists & selection, use End/Home and PageDown/PageUp in the list box, then drag
its thumb. Selection must stay visible during keyboard navigation. Row highlights
in the list box, tree, and table extend beneath dimmed scrollbar lanes; text stays
clear of the thumbs. Clicking or dragging a scrollbar must not select another row.
Resize the window to verify the same geometry with shorter and taller viewports.
Open the 20-item combo and dropdown popups. Drag the thumb outside the popup,
release, click the track, and then select a scrolled item. Scrolling must leave
the popup open and selection unchanged. Empty/single-item popups have no bar.

Drag table header dividers and the standalone
header dividers on Lists & selection: check minimum widths, drag beyond the
header, release, and confirm row text stays aligned. The last table column fills
the remaining space automatically.

At the bottom of Layout & scrolling, compare equal-height scroll box, memo, tree,
and list-view samples side by side. Their scrollbar widths and outer-edge insets
should match; only the table's header shifts its track start. Thumb lengths can
differ because line heights, padding, and headers change the visible fraction.

## Runtime inspector

Scroll down on **Lifetime & stress** to attach the [developer tools](TestLab.DevTools.pas).
Scroll back to the stress controls or leave this section to release the observer.

1. Click **Pick control**, then the clipped title in **Preview**. Compare **Absolute**
   with **Paint**. The label ignores pointer input, so it has no hit bounds. Scroll
   the **Layout** report to see the resolved colours and metrics.
2. Select **All windows** to browse the host and detached controls or **Sample tree**
   to focus on the preview. Switch **Outline** off to check the original rendering.
3. Select **Events**, click the preview button and press Ctrl+S. The sample consumes
   the shortcut. Look for `TShortcutSample` and `handled`. Try **Handled only**.
4. Switch to **Focus**, **Frame** and **Resources** for the live input state, draw
   costs, named texture regions and font caches.
5. Switch preview presets, change the text or accent colour and adjust the radius.
   Compare with the original, undo or redo edits. **Export INI** writes a timestamped
   file beside the executable. Change the theme, then **Reload INI** to verify it.

See the [integration notes](../../Docs/DEVELOPER_GUIDE.md#runtime-developer-tools)
for event privacy and profiling scope.

## Unattended runs

For Linux, use the dummy video driver to run without a visible window.

```sh
SDL_VIDEODRIVER=dummy ./Bin/Linux64/TestLab -self-test -report=/tmp/TestLab-report.txt
SDL_VIDEODRIVER=dummy ./Bin/Linux64/TestLab -self-test -capture-dir=/tmp/TestLab-images
```

The Win64 executable expects Windows paths. From WSL, run the capture in
a subshell so the dummy driver stays local to the test.

```sh
(
  export SDL_VIDEODRIVER=dummy
  export WSLENV="${WSLENV:+$WSLENV:}SDL_VIDEODRIVER"
  ./Bin/Win64/TestLab.exe -self-test -capture-dir="$(wslpath -w "$PWD/Bin/Captures")"
)
```

A complete Win64 capture produces **803 BMP files**. Each of nine theme
choices has 33 section images and 56 interaction states. Two additional
images show the Windows 95 combo box. For example, `page-27-theme-2.bmp`
shows the Studio LED matrix and `page-29-theme-2.bmp` shows vector animation. Look for `combo-columns`, `combo-action`, `edit-menu`, `list-insert`, `scene-picker`, `gallery-search`,
`custom-meters`, `chat-incoming` and `chat-outgoing` to inspect specific states.
The Markdown captures include `markdown-text`, `markdown-lists`,
`markdown-table` and `markdown-code` for each theme.
Keep a separate output directory for each run you want to compare.

`-self-test` (also accepted as `-smoke-test`) runs:

1. Gallery coverage checks against an explicit catalog of 129 visual classes.
2. Isolated input/ownership/layout/editing/selection/range/data/modal scenarios.
3. Host-routed mouse navigation through all 33 sections under all nine theme choices.
4. Frame submission for each section; optional BMP captures for inspection.
5. Creation/rendering/removal of 1,000 controls and nested modal operations.
6. XML tree loading on Delphi, or an explicit SKIP on FPC.

It prints individual results and exits with status 1 for assertion failures or
unhandled errors. `-report=path` writes a report; `-capture-dir=path` creates the
directory and writes `page-NN-theme-N.bmp` files. Existing captures at that explicit
destination are replaced. These options can be combined. Reports include separate
manual status, manual notes, compiler family, and observational stress timings.

Capture runs also write `focus-theme-N.bmp` and `alignment-theme-N.bmp` for all
themes (0 = Dark, 1 = Reactor, 2 = Studio, 3 = Win11 Light, 4 = Win11 Dark, 5 = System, 6 = Windows 95, 7 = Wallboard, 8 = Pixel), exercising actual keyboard navigation
and the scrolled alignment samples.
`scroll-area-theme-N.bmp` additionally captures the lower nested-scroll-area samples.
`scrollbar-comparison-theme-N.bmp` captures the equal-height comparison row.
`timeline-bottom-theme-N.bmp` shows the last track with both scrollbars visible.
`rename-layer-theme-N.bmp` and `rename-still-theme-N.bmp` show the in-place
caption editor in the layer list and thumbnail gallery.
`devtools-theme-N.bmp` captures the selected label and live theme preview.
`docking-theme-N.bmp` captures the audio workspace after a preset switch.
`menus-theme-N.bmp` captures an open menu and submenu. On Tabs & menus, open
File > Recent files > More examples, invoke commands and check the event log.
Toggle View > Show guides. Check keyboard arrows, Enter, Escape, disabled entries,
and outside-click dismissal; menu popups must render above the tabs and toolbar.
Also test Alt+F, F10, S in the File menu, and Ctrl+S from another control on the
page. Right-click the page for context commands, long captions, and submenus.
Hover text, links, splitters, header dividers, and window edges/title bars to
check native mouse cursors; keep dragging outside the control and cancel input.
`dialog-windows-theme-N.bmp` compares active/inactive overlapping windows.
On **Dialogs & layers**, check **Allow desktop dialogs** and open a modal or
non-modal window. Drag its title past the host edge, move it onto another
monitor, then drop it back in the workspace. **Toggle desktop window** inside
the dialog also switches placement, including for fixed or titleless dialogs.
Try **Nested modals** to verify that the newest modal receives input while the
outer dialog is on the desktop.

On Dialogs & layers, open two non-modal windows, move one, resize all edges and
corners, click each window to raise it, and close the active one to check focus
restoration. Test Escape during dragging and app focus loss. Fixed/movable-only
examples are below the previews; embedded previews remain stationary. Moving a
modal must survive layout updates, and background windows must not activate.
The titleless and resize-only examples demonstrate independent title visibility,
movement, and resizing. Titleless content starts near the top without an empty
header gap, and dragging content must not move the window.
Live windows now enable close, minimize, and maximize/restore title buttons.
Minimize leaves a compact title strip; click its minimize button again to restore.
Check maximize → minimize → restore, parent resizing while maximized, focus after
restoration, and cancelling a close-button press by releasing outside it.

The standard `Tests/run-tests.sh` runner includes this application as well as the
existing core and SDL integration suites. The latter cover virtual gamepad
attachment, coordinate conversion, font failure recovery, caching, and synthetic
IME composition/commit events independently of this gallery.

## Checkboxes, activity indicators, and switches

The Buttons page also includes a three-state `TGuiCheckBox`. `AllowGrayed`
enables cycling through unchecked, mixed, and checked; `State` can represent
an aggregate mixed value independently of user cycling. Boolean `Checked`
assignments continue to work. `OnChange` reports state transitions and
`OnGetNextState` can customize the cycle.

The Buttons page includes `TGuiToggleSwitch` examples (on, off, disabled).
Click the caption or drag the thumb; Space/Enter toggles, Left/Right chooses a
state, and Escape cancels an active drag. The "Background activity" switch
controls `TGuiActivityIndicator` on the Ranges page. A disabled indicator stays
static; setting `Animate := False` hides its dots without changing its layout.
Keep rendering frames to animate it; `FrameInterval` is milliseconds per frame.
Both controls use the selected theme. XML supports `toggleswitch` with `checked`
and `activityindicator` with `animate` and `frameInterval`.

The current unit owner map and extension contracts are in the
[architecture guide](../../Docs/ARCHITECTURE.md).

## Interpreting failures and limitations

Native IME candidate windows, real controller behavior, clipboard interaction,
display scaling on different monitors, and visual output still need interactive
testing on the target machine. Headless rendering success is not a visual PASS.

The gallery deliberately exposes the framework's current behavior, including
incomplete features. In particular, inspect cover-fit
image clipping, and caret alignment after changing the default font. The **Text & editing** page starts with 🎮 Sub Count in the edit and memo. Check that
the controller is visible and a single arrow press moves the caret across it.
On **Buttons & states**, compare the gear on the Settings button with its tooltip. On
**Lists & selection**, open the Gamepad combo. The **Tabs & menus** examples include a folder
in File → Recent files and a clipboard on the Overview tab.
The [font setup](../../Docs/DEVELOPER_GUIDE.md#emoji-font-fallback) describes how to select an emoji font. Do not mark a manual section passed merely
because its corresponding automated checks passed.

On Text & editing, resize the wrapped memo and toggle wrapping. Test Home/End,
Ctrl+Home/End, Up/Down, PageUp/PageDown, Shift selection, mouse selection across
soft breaks, copy, and undo. Hover the memo for a long wrapped tooltip. Source
line breaks must not change when wrapping toggles or the control resizes.
Capture mode includes `wrapped-selection-theme-N.bmp` and
`wrapped-tooltip-theme-N.bmp` for these cases.

To extend the lab, add samples in `TestLab.App.pas`, behavioral assertions in
`TestLab.Checks.pas`, and update the class catalog and this coverage table when
new framework controls appear. Platform-specific tests should report SKIP when
unavailable rather than silently count as success.
