# Control roadmap

The priority list and all four phases are complete. Chat and LED matrix displays
followed as additional controls. The [remaining improvements](#existing-control-improvements)
cover existing controls and shared behaviour.

[Browse all 121 classes](CONTROLS.md) · [See the gallery](GALLERY.md) · [Try Test Lab](../Examples/01_test_lab/README.md)

## Phase 1 — Core editing and interaction

- [x] **1. `TGuiNumericEdit`** — Drag horizontally to adjust a floating-point value, hold Shift for precision, or double-click to type. Try bounds, decimal places, units, and reset on Transform in the Studio inspector. [Numeric editor guide](DEVELOPER_GUIDE.md#numeric-editor)
- [x] **2. `TGuiSegmentedButton`** — Join choices into a single strip with shared borders and arrow-key navigation. Try single selection in Studio inspector → Tag and multiple selection in Buttons & states → Channels. [Segmented button guide](DEVELOPER_GUIDE.md#segmented-buttons)
- [x] **3. `TGuiExpander`** — Collapse sections with optional animation and automatic reflow. Try Metadata, Audio configuration, and Delivery in Studio inspector. The audio reset action works even while collapsed. [Expander guide](DEVELOPER_GUIDE.md#expanders)
- [x] **4. `TGuiPropertyInspector`** — Group properties into expandable sections with aligned labels, typed editors, and per-row reset actions. Reuse steps 1–3 and the colour picker. Show the selected designer layer's properties and reflect edits on the canvas. [Property inspector guide](DEVELOPER_GUIDE.md#property-inspector)
- [x] **5. `TGuiSearchEdit`** — Provide a search icon, clear action, delayed change event, and optional suggestions. Filter the thumbnail gallery and restore the full collection on clear. [Search edit guide](DEVELOPER_GUIDE.md#search-edit)
- [x] **6. `TGuiEmojiPicker`** — Browse categories, search, and choose from favourites and recent emoji. Insert a complete sequence into the active editor at its selection. [Emoji picker guide](DEVELOPER_GUIDE.md#emoji-picker)
- [x] **7. `TGuiNotificationCenter`** — Stack dismissible toasts with icons, optional actions, and timeouts. Demonstrate a timed notice and a persistent error with a retry action. [Notification center guide](DEVELOPER_GUIDE.md#notification-center)
- [x] **8. `TGuiTimecodeEdit`** — Edit individual hours, minutes, seconds, and frames. Support configurable frame rates and drop-frame rules. Show a round trip between frame numbers and the timeline's millisecond position. [Timecode editor guide](DEVELOPER_GUIDE.md#timecode-editor)
- [x] **9. `TGuiCurveEditor`** — Add, select, and drag Bézier points and tangents. Support interpolation, grid snapping, pan, and zoom. Preview how a parameter changes over time. [Curve editor guide](DEVELOPER_GUIDE.md#curve-editor)
- [x] **10. `TGuiNodeEditor`** — Create and group nodes, connect compatible sockets with curved links, and navigate a zoomable canvas. Demonstrate a small visual audio routing graph. [Node editor guide](DEVELOPER_GUIDE.md#node-editor)

## Phase 2 — Data and navigation

- [x] **11. `TGuiDataGrid`** — Edit typed cells, resize columns, sort and filter clips. Jump to the last of a million virtual rows on Data grid. [Data grid guide](DEVELOPER_GUIDE.md#data-grid)
- [x] **12. `TGuiHotkeyEdit`** — Capture or clear a shortcut and see its label update on Commands & tags. [Hotkey editor guide](DEVELOPER_GUIDE.md#hotkey-editor)
- [x] **13. `TGuiTagEdit`** — Add coloured tags from suggestions, select them with arrow keys and remove them with Delete. [Tag editor guide](DEVELOPER_GUIDE.md#tag-editor)
- [x] **14. `TGuiBreadcrumb`** — Select a hidden project ancestor on Commands & tags or navigate a real directory on File browser. [Breadcrumb guide](DEVELOPER_GUIDE.md#breadcrumb)
- [x] **15. `TGuiCommandPalette`** — Search commands by name, keywords or shortcut and invoke a result with Enter. [Command palette guide](DEVELOPER_GUIDE.md#command-palette)
- [x] **16. `TGuiFileBrowser`** — Explore directories with the tree and breadcrumb. Keep the selected file when switching between sorted details and thumbnails. [File browser guide](DEVELOPER_GUIDE.md#file-browser)

## Phase 3 — Desktop editors and pickers

- [x] **17. `TGuiCalendar`** — Choose an inclusive range in the production calendar. Disabled days block selections that cross them. [Calendar and date picker guide](DEVELOPER_GUIDE.md#calendar-and-date-picker)
- [x] **18. `TGuiDatePicker`** — Type an ISO date or range, or press F4 to pick it from the popup. [Calendar and date picker guide](DEVELOPER_GUIDE.md#calendar-and-date-picker)
- [x] **19. `TGuiTimePicker`** — Enter hours, minutes and seconds by segment and step across midnight. [Time picker guide](DEVELOPER_GUIDE.md#time-picker)
- [x] **20. `TGuiFontPicker`** — Preview a registered font family at different sizes, weights and styles. [Font picker guide](DEVELOPER_GUIDE.md#font-picker)
- [x] **21. `TGuiRichText`** — Select across styled spans and inline images. Follow a link to a source cue. [Rich text guide](DEVELOPER_GUIDE.md#rich-text)
- [x] **22. `TGuiCodeEditor`** — Edit Pascal with line numbers, syntax highlighting, indentation and nested folds. [Code editor guide](DEVELOPER_GUIDE.md#code-editor)

## Phase 4 — Media and creative tools

- [x] **23. `TGuiKeyframeEditor`** — Move diamonds on multiple tracks, edit their curves and scrub the linked timeline. [Keyframe editor guide](DEVELOPER_GUIDE.md#keyframe-editor)
- [x] **24. `TGuiWaveform`** — Select samples, seek, toggle markers and zoom around the pointer. [Waveform guide](DEVELOPER_GUIDE.md#waveform)
- [x] **25. `TGuiXYPad`** — Adjust two coordinates with a crosshair, grid snapping and reset. [XY pad guide](DEVELOPER_GUIDE.md#xy-pad)
- [x] **26. `TGuiColorWheel`** — Adjust hue, saturation and luminance on the selected gradient colour. [Colour wheel guide](DEVELOPER_GUIDE.md#colour-wheel)
- [x] **27. `TGuiGradientEditor`** — Edit independent colour and opacity stops with linear, smooth or hold interpolation. [Gradient editor guide](DEVELOPER_GUIDE.md#gradient-editor)
- [x] **28. `TGuiPanControl`** — Adjust stereo balance with a variable centre detent. [Pan control guide](DEVELOPER_GUIDE.md#pan-control)

## Additional controls

- [x] **29. `TGuiChatBox`** — Read a grouped conversation, toggle bubble selection with `Selectable`, compose an emoji reply and jump to unread messages. [Chat box guide](DEVELOPER_GUIDE.md#chat-box)
- [x] **30. `TGuiLEDMatrix`** — Scroll a message, switch between round and square LEDs, adjust brightness and glow or run a lamp test. [LED matrix guide](DEVELOPER_GUIDE.md#led-matrix)

## Existing control improvements

The [six-priority framework roadmap](FRAMEWORK_ROADMAP.md) records the implementation and verification, including performance, developer tools, docking, data handling and sixteen controls.

- [x] **Docking** — [Document tabs, split docking areas and persistent workspaces](DEVELOPER_GUIDE.md#docking-workspaces).
- [ ] **Tree view** — Image columns, checkboxes, inline renaming, and drag-and-drop reparenting.
- [ ] **List view** — [Editable cells](DEVELOPER_GUIDE.md#column-layouts-and-cell-editing) and shared columns are available. General-purpose embedded controls and virtual list-view data sources remain open.
- [x] **Drag and drop** — [Desktop file drops](DEVELOPER_GUIDE.md#desktop-file-drops) work in the host and detached windows. [Transfers within a context and caption previews](DEVELOPER_GUIDE.md#drag-and-drop-between-controls) already work.
- [x] **Tooltips** — [Rich content, images and keyboard shortcut hints](DEVELOPER_GUIDE.md#rich-tooltips-and-status).
- [x] **Dialogs** — [Reusable message, confirmation, input and progress dialogs](DEVELOPER_GUIDE.md#standard-dialogs).
- [ ] **Animations** — Shared transitions for hover, focus, expansion, and popup appearance.
