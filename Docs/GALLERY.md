# Screenshot gallery

[Overview](../README.md) · [Control index](CONTROLS.md) · [Developer guide](DEVELOPER_GUIDE.md) · [Run Test Lab](../Examples/01_test_lab/README.md#start-it)

Explore all 33 Test Lab sections. Select an image for the full PNG or a section title for its Pascal source.
The captions suggest an interaction to try in the running example.

[Design](#design-and-animation) · [Audio](#audio-and-displays) · [Editing](#browsing-and-editing) · [Controls](#application-controls) · [Diagnostics](#diagnostics) · [Standalone examples](#standalone-examples)

## Design and animation

| [Composition designer](../Examples/01_test_lab/TestLab.Designer.pas) | [Timeline editor](../Examples/01_test_lab/TestLab.Timeline.pas) |
| :---: | :---: |
| [![Composition stage and layer stack](images/test-lab-designer-studio.png)](images/test-lab-designer-studio.png) | [![Video with Colour and Motion subtracks above the dialogue waveform](images/test-lab-timeline-studio.png)](images/test-lab-timeline-studio.png) |
| Select a layer and change its transform in the inspector. | Trim a clip, then toggle overlay scrollbars on the last track. |

| [Keyframes](../Examples/01_test_lab/TestLab.Creative.pas) | [Curve editor](../Examples/01_test_lab/TestLab.Curves.pas) |
| :---: | :---: |
| [![Animation tracks above an editable curve](images/test-lab-keyframes-studio.png)](images/test-lab-keyframes-studio.png) | [![Opacity curve with tangent handles](images/test-lab-curves-studio.png)](images/test-lab-curves-studio.png) |
| Move a keyframe and watch the linked curve. | Drag a tangent and play back the opacity change. |

| [Colour & position](../Examples/01_test_lab/TestLab.Creative.pas) | [Node editor](../Examples/01_test_lab/TestLab.Nodes.pas) |
| :---: | :---: |
| [![Colour wheel, XY pad and gradient stops](images/test-lab-grading-studio.png)](images/test-lab-grading-studio.png) | [![Audio and automation signal paths](images/test-lab-nodes-studio.png)](images/test-lab-nodes-studio.png) |
| Edit a colour stop separately from its opacity. | Connect two audio sockets, then try an incompatible input. |


## Audio and displays

| [VU meters & mixer](../Examples/01_test_lab/TestLab.Mixer.pas) | [Waveform & pan](../Examples/01_test_lab/TestLab.Creative.pas) |
| :---: | :---: |
| [![Mixer with vertical meters and gain faders](images/test-lab-vu-studio.png)](images/test-lab-vu-studio.png) | [![Waveform with sample selection and pan control](images/test-lab-waveform-studio.png)](images/test-lab-waveform-studio.png) |
| Raise a gain fader until the clip indicator latches. | Zoom into the generated samples and set a marker. |

| [Segment displays](../Examples/01_test_lab/TestLab.Displays.pas) | [LED matrix](../Examples/01_test_lab/TestLab.Displays.pas) |
| :---: | :---: |
| [![Seven, nine, fourteen and sixteen segment readouts](images/test-lab-segments-studio.png)](images/test-lab-segments-studio.png) | [![Dot matrix message and display controls](images/test-lab-led-matrix-studio.png)](images/test-lab-led-matrix-studio.png) |
| Compare glyphs and adjust the inactive segments. | Choose square LEDs and scroll a long message. |


### [Wallboard](../Examples/01_test_lab/README.md#wallboard)

[![Traffic traces, dual CPU and RAM gauge, percentage meters, histogram and status lamps in the Wallboard theme](images/test-lab-wallboard.png)](images/test-lab-wallboard.png)

Compare the same controls in [Dark](images/test-lab-wallboard-dark.png), [Reactor](images/test-lab-wallboard-reactor.png) and [Studio](images/test-lab-wallboard-studio.png).

## Browsing and editing

[![Markdown source beside two coastal photos, formatted text and a footnote](images/test-lab-markdown-studio.png)](images/test-lab-markdown-studio.png)

In [Markdown](../Examples/01_test_lab/README.md#markdown), choose **Lists and tasks** from **Jump to heading** and check a task in the preview.
Try [Dark](images/test-lab-markdown-dark.png) or [Reactor](images/test-lab-markdown-reactor.png).
Compare the [table alignment](images/test-lab-markdown-table-studio.png) and [Pascal syntax colors](images/test-lab-markdown-code-studio.png) in Studio.

| [Thumbnail gallery](../Examples/01_test_lab/TestLab.Gallery.pas) | [File browser](../Examples/01_test_lab/TestLab.Desktop.pas) |
| :---: | :---: |
| [![Stills arranged in a resizable grid](images/test-lab-thumbnails-studio.png)](images/test-lab-thumbnails-studio.png) | [![Folder tree and file thumbnails](images/test-lab-files-studio.png)](images/test-lab-files-studio.png) |
| Search for “light” and change the thumbnail size. | Select a file and switch between details and tiles. |

| [Data grid](../Examples/01_test_lab/TestLab.Desktop.pas) | [Commands & tags](../Examples/01_test_lab/TestLab.Desktop.pas) |
| :---: | :---: |
| [![Editable media table with typed columns](images/test-lab-grid-studio.png)](images/test-lab-grid-studio.png) | [![Shortcut capture, tags and breadcrumb](images/test-lab-commands-studio.png)](images/test-lab-commands-studio.png) |
| Sort a column and edit a value. | Record a shortcut and look up a command by name. |

| [Date, time & fonts](../Examples/01_test_lab/TestLab.Editors.pas) | [Rich text & code](../Examples/01_test_lab/TestLab.Editors.pas) |
| :---: | :---: |
| [![Production calendar and font preview](images/test-lab-pickers-studio.png)](images/test-lab-pickers-studio.png) | [![Rich notes and a Pascal code editor](images/test-lab-code-studio.png)](images/test-lab-code-studio.png) |
| Choose a date range and preview a title font. | Follow a link to a cue and fold a block of code. |

| [Chat & emoji](../Examples/01_test_lab/TestLab.Chat.pas) | [Text & editing](../Examples/01_test_lab/TestLab.App.pas) |
| :---: | :---: |
| [![Message bubbles and a draft with emoji](images/test-lab-chat-studio.png)](images/test-lab-chat-studio.png) | [![Text editors and the emoji browser](images/test-lab-emoji-studio.png)](images/test-lab-emoji-studio.png) |
| Scroll up and simulate a reply to test unread messages. | Insert an emoji into the memo and undo the edit. |


## Application controls

| [Studio inspector](../Examples/01_test_lab/TestLab.Inspector.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| :---: | :---: |
| [![Inspector with transform and metadata fields](images/test-lab-inspector-studio.png)](images/test-lab-inspector-studio.png) | [![List reordering with an insertion marker](images/test-lab-lists-dark.png)](images/test-lab-lists-dark.png) |
| Drag a number, then double-click to type an exact value. | Move a row and compare the optional connector. |

| [Buttons & states](../Examples/01_test_lab/TestLab.App.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| :---: | :---: |
| [![Buttons, toggles, checkboxes and radio choices](images/test-lab-buttons-dark.png)](images/test-lab-buttons-dark.png) | [![Slider and progress controls in Reactor](images/test-lab-ranges-reactor.png)](images/test-lab-ranges-reactor.png) |
| Tab through the controls and activate one with Space. | Compare live updates with changes committed on release. |

| [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) | [Dialogs & layers](../Examples/01_test_lab/TestLab.App.pas) |
| :---: | :---: |
| [![Nested menus above the page control](images/test-lab-pages-reactor.png)](images/test-lab-pages-reactor.png) | [![Active and inactive overlapping dialogs](images/test-lab-dialogs-dark.png)](images/test-lab-dialogs-dark.png) |
| Open Recent files and navigate by keyboard. | Move a dialog, resize it and switch focus. |

| [Layout & scrolling](../Examples/01_test_lab/TestLab.App.pas) | [Rendering & themes](../Examples/01_test_lab/TestLab.App.pas) |
| :---: | :---: |
| [![Two-axis scroll box beside a resizable pane](images/test-lab-layout-dark.png)](images/test-lab-layout-dark.png) | [![Image fit, clipping and text samples](images/test-lab-rendering-dark.png)](images/test-lab-rendering-dark.png) |
| Toggle overlay scrollbars and drag the divider. | Compare stretch, contain and cover with the same atlas. |


### Saved workspaces

In **Tabs & menus**, rearrange the [audio workspace](DEVELOPER_GUIDE.md#docking-workspaces).
Switch between Editing and Mixing, drag a tab onto a different group or float
a document while its notes stay open.

[![Docked cue points, a waveform, stereo meters and editable session notes in Studio](images/test-lab-docking-studio.png)](images/test-lab-docking-studio.png)

## Diagnostics

| [Lifetime & stress](../Examples/01_test_lab/TestLab.App.pas) | [Checks & reports](../Examples/01_test_lab/TestLab.Checks.pas) |
| :---: | :---: |
| [![Control creation and removal test](images/test-lab-lifetime-studio.png)](images/test-lab-lifetime-studio.png) | [![Test results and manual check controls](images/test-lab-checks-studio.png)](images/test-lab-checks-studio.png) |
| Create and clear a batch of controls. | Record manual observations and export a report. |

### Inspecting a clipped label

Scroll down on **Lifetime & stress** for the [runtime inspector](DEVELOPER_GUIDE.md#runtime-developer-tools).
The preview deliberately clips the title. The inspector shows its full width of
246 units and the 160 units that fit inside the parent.

[![Runtime inspector outlining a clipped title alongside the layout report and live Studio theme preview](images/test-lab-devtools-studio.png)](images/test-lab-devtools-studio.png)

### Editing two layers

The [bound inspector](DEVELOPER_GUIDE.md#binding-an-inspector) is below the original
Studio inspector. Change either layer, undo the edit or toggle the grid from the
menu, toolbar or command palette.

[![Generated Transform inspector with two layers, a live preview and shared grid command in Studio](images/test-lab-transform-studio.png)](images/test-lab-transform-studio.png)

### More controls in Test Lab

Scroll down in the sections below to try each example. These captures use the
same SDL renderer and controls as the interactive application.

| [Studio inspector · transforms](DEVELOPER_GUIDE.md#vectors-and-transforms) | [Ranges & HUD · plots](DEVELOPER_GUIDE.md#plots-and-distributions) |
| :---: | :---: |
| [![Position, rotation, linked scale and four colour fields with a rotated card](images/test-lab-axes-studio.png)](images/test-lab-axes-studio.png) | [![Frame time streams, RGB histogram and compact worker trends](images/test-lab-plots-dark.png)](images/test-lab-plots-dark.png) |
| Drag an axis or enter an angle in degrees. | Inspect a sample and compare overlapping distributions. |

| [Commands & tags · console](DEVELOPER_GUIDE.md#console-and-log-view) | [Rendering & themes · texture viewer](DEVELOPER_GUIDE.md#texture-viewer) |
| :---: | :---: |
| [![Console with a status command and filtered render log controls](images/test-lab-console-studio.png)](images/test-lab-console-studio.png) | [![Zoomed still atlas with a pixel readout and channel controls](images/test-lab-texture-studio.png)](images/test-lab-texture-studio.png) |
| Complete a command with Tab, then copy the filtered log. | Isolate one channel or inspect the original RGBA bytes. |

| [Buttons & states · illustrated help](DEVELOPER_GUIDE.md#rich-tooltips-and-status) | [Dialogs & layers · input validation](DEVELOPER_GUIDE.md#standard-dialogs) |
| :---: | :---: |
| [![Five labelled status indicators and a rich tooltip with a keyboard shortcut](images/test-lab-feedback-reactor.png)](images/test-lab-feedback-reactor.png) | [![Playback rate dialog with an out-of-range value and validation message](images/test-lab-input-dialog-studio.png)](images/test-lab-input-dialog-studio.png) |
| Hover to see the preview. Enter advances the status. | Try invalid input in the workspace or a desktop window. |

### [Desktop ribbon](../Examples/01_test_lab/TestLab.Ribbon.pas)

[![Test Lab light theme with title bar, style previews and preview width slider](images/test-lab-ribbon-light.png)](images/test-lab-ribbon-light.png)

Drag the width slider and try selecting a style in a collapsed group. Caption buttons report their commands in the preview.

### [Vector animation](../Examples/01_test_lab/TestLab.VectorAnimation.pas)

[![Three stacked tiles with a diagonal highlight and playback controls](images/test-lab-vector-animation.png)](images/test-lab-vector-animation.png)

Scrub the entrance, resize a paused frame or switch between three palettes.

### [Game](../Examples/01_test_lab/TestLab.Game.pas)

[![Pixel theme in Test Lab with inventory sprites, a spell wheel, movement stick, replies and settings](images/test-lab-game-pixel.png)](images/test-lab-game-pixel.png)

Launch with `-game`. Drag the two red potions together, then ask Mira about the trail.
See the same controls in [Dark](images/test-lab-game-dark.png), [Reactor](images/test-lab-game-reactor.png) and [Studio](images/test-lab-game-studio.png).

## Standalone examples

### [Ember Camp](../Examples/07_ember_camp/README.md)

[![Pixel menu and campfire overlooking the valley at night](images/ember-camp.png)](images/ember-camp.png)

Adjust the fire, switch off the fireflies or [rest until dawn](images/ember-camp-dawn.png).

### [Field notes](../Examples/06_portable/README.md)

[![A lake journal with illustrated entries and a note editor](images/portable-field-notes.png)](images/portable-field-notes.png)

[See the same journal at 360 × 640](images/portable-compact.png). Swipe the list to browse without changing the open note.

### [Wallboard](../Examples/05_wallboard/README.md)

[![Live overview of network links, encoder, workstation, latency and availability](images/wallboard-overview.png)](images/wallboard-overview.png)

Choose [Systems](images/wallboard-systems.png) and open [SVR2](images/wallboard-details.png) to inspect 72 logical CPUs.

### [Folio notebook](../Examples/04_folio/README.md)

| Light · Simple client | Dark · Document ribbon |
| :---: | :---: |
| [![Folio notebook with a single command row](images/folio-light.png)](images/folio-light.png) | [![Folio with grouped commands and a font gallery](images/folio-ribbon.png)](images/folio-ribbon.png) |

Both views use the same local notebook. Click the illustrated cover to reveal the Picture tab.

### Windows 95

Run either example with `-win95`. In Test Lab, open **Dialogs & layers** and
click between the windows to see the active caption move.

| Folio · Home ribbon | Test Lab · Dialogs |
| :---: | :---: |
| [![Folio with classic toolbar buttons and navy selection](images/folio-win95.png)](images/folio-win95.png) | [![Active and inactive classic dialog captions](images/test-lab-win95.png)](images/test-lab-win95.png) |

| Test Lab · Combo preview and buttons | Test Lab · Scrollbars |
| :---: | :---: |
| [![Open combo with keyboard focus, radio buttons and checkboxes](images/classic-controls.png)](images/classic-controls.png) | [![Classic scrollbars in a scroll box, memo, tree and table](images/classic-scrollbars.png)](images/classic-scrollbars.png) |

### Starter projects


| [Basic Window](../Examples/00_basic_window/BasicWindow.dpr) | [Shop Menu](../Examples/02_shop_menu/ShopMenu.dpr) |
| :---: | :---: |
| [![Shop preview with editable fields and difficulty options](images/basic-window.png)](images/basic-window.png) | [![Shop cards for equipment and consumables](images/shop-cards.png)](images/shop-cards.png) |
| Start with a form and connect its events. | Arrange repeated cards in a scrollable shop. |

### [Reactor HUD](../Examples/03_reactor_hud/ReactorHud.dpr)

[![Reactor menu drawn over the game scene](images/reactor-menu.png)](images/reactor-menu.png)

## About these captures

The images show SDL renders cropped to the relevant controls. The [full Test Lab window](images/test-lab-overview.png)
shows navigation, theme selection and the event log. The presets use
the same control classes. [Compare their styling](DEVELOPER_GUIDE.md#styling).

The [cover](images/studio-workspace.png) combines the designer and timeline in a custom
layout. It uses the bundled stills for the stage and clip previews. The timeline
and file browser here also show sample media, and the chat includes a local draft.
The timeline shows independent Colour and Motion effects under V1. See the [capture instructions](../Examples/01_test_lab/README.md#unattended-runs)
to render the stock pages and additional interaction states.
