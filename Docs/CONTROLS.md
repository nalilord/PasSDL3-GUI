# Control index

Browse the **129 public visual classes** in [PasSDL3.GUI](../Source/PasSDL3.GUI.pas), including the base controls and context layer. The [public API test](../Tests/AllPublicApiTests.dpr) constructs every class listed here.

Choose a task to open the developer guide, a class to open its implementation or a Test Lab section to see the example code. Some examples combine several controls. For instance, the chat page adds a composer and emoji picker to the message history.

[Overview](../README.md) · [Screenshots](GALLERY.md) · [Run Test Lab](../Examples/01_test_lab/README.md) · [Unit dependencies](ARCHITECTURE.md)

[Layout and windows](#layout-and-windows) · [Actions and navigation](#actions-and-navigation) · [Text and input](#text-and-input) · [Lists and data](#lists-and-data) · [Ranges and displays](#ranges-and-displays) · [Creative tools](#creative-tools) · [Game](#game)

## Layout and windows

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Create a control tree](DEVELOPER_GUIDE.md#integration-and-ownership) | [`TGuiControl`](../Source/PasSDL3.GUI.Core.pas), [`TGuiContainer`](../Source/PasSDL3.GUI.Core.pas) | [Layout & scrolling](../Examples/01_test_lab/TestLab.App.pas) |
| [Route input across layers](DEVELOPER_GUIDE.md#integration-and-ownership) | [`TGuiLayerControl`](../Source/PasSDL3.GUI.Context.pas) | [Dialogs & layers](../Examples/01_test_lab/TestLab.App.pas) |
| [Frame and group content](DEVELOPER_GUIDE.md#layout-containers) | [`TGuiFrame`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiPanel`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiGroupBox`](../Source/PasSDL3.GUI.Controls.Containers.pas) | [Layout & scrolling](../Examples/01_test_lab/TestLab.App.pas) |
| [Arrange children](DEVELOPER_GUIDE.md#layout-containers) | [`TGuiStackPanel`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiGridPanel`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiTransparentPanel`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiTransparentStackPanel`](../Source/PasSDL3.GUI.Controls.Containers.pas) | [Layout & scrolling](../Examples/01_test_lab/TestLab.App.pas) |
| [Scroll and divide panes](DEVELOPER_GUIDE.md#scrolling) | [`TGuiScrollBox`](../Source/PasSDL3.GUI.Controls.Containers.pas), [`TGuiSplitter`](../Source/PasSDL3.GUI.Controls.Containers.pas) | [Layout & scrolling](../Examples/01_test_lab/TestLab.App.pas) |
| [Collapse sections](DEVELOPER_GUIDE.md#expanders) | [`TGuiExpander`](../Source/PasSDL3.GUI.Controls.Containers.pas) | [Studio inspector](../Examples/01_test_lab/TestLab.Inspector.pas) |
| [Build a title strip and ribbon](DEVELOPER_GUIDE.md#desktop-windows-and-ribbons) | [`TGuiTitleBar`](../Source/PasSDL3.GUI.Controls.TitleBar.pas), [`TGuiRibbon`](../Source/PasSDL3.GUI.Controls.Ribbon.pas), [`TGuiRibbonGroup`](../Source/PasSDL3.GUI.Controls.Ribbon.pas), [`TGuiRibbonGallery`](../Source/PasSDL3.GUI.Controls.Ribbon.pas) | [Desktop ribbon](../Examples/01_test_lab/TestLab.Ribbon.pas) |
| [Open a window or block input](DEVELOPER_GUIDE.md#dialog-windows) | [`TGuiDialog`](../Source/PasSDL3.GUI.Controls.Dialogs.pas), [`TGuiModalOverlay`](../Source/PasSDL3.GUI.Controls.Dialogs.pas) | [Dialogs & layers](../Examples/01_test_lab/TestLab.App.pas) |
| [Confirm, validate or report progress](DEVELOPER_GUIDE.md#standard-dialogs) | [`TGuiMessageDialog`](../Source/PasSDL3.GUI.Controls.Prompts.pas), [`TGuiInputDialog`](../Source/PasSDL3.GUI.Controls.Prompts.pas), [`TGuiProgressDialog`](../Source/PasSDL3.GUI.Controls.Prompts.pas) | [Dialogs & layers](../Examples/01_test_lab/TestLab.Prompts.pas) |
| [Arrange panels and documents](DEVELOPER_GUIDE.md#docking-workspaces) | [`TGuiDockSpace`](../Source/PasSDL3.GUI.Controls.Docking.pas), [`TGuiDocumentTabs`](../Source/PasSDL3.GUI.Controls.Docking.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.Docking.pas) |
| [Dock or detach a palette](DEVELOPER_GUIDE.md#desktop-floating) | [`TGuiToolWindow`](../Source/PasSDL3.GUI.Controls.Dialogs.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) |
| [Show timed messages and actions](DEVELOPER_GUIDE.md#notification-center) | [`TGuiNotificationCenter`](../Source/PasSDL3.GUI.Controls.Notifications.pas) | [Dialogs & layers](../Examples/01_test_lab/TestLab.App.pas) |

## Actions and navigation

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Trigger an action or require a hold](DEVELOPER_GUIDE.md#buttons-and-switches) | [`TGuiButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiRoundButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiDelayButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiLinkLabel`](../Source/PasSDL3.GUI.Controls.Text.pas) | [Buttons & states](../Examples/01_test_lab/TestLab.App.pas) |
| [Choose and toggle states](DEVELOPER_GUIDE.md#buttons-and-switches) | [`TGuiCheckBox`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiRadioButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiToggleButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiToggleSwitch`](../Source/PasSDL3.GUI.Controls.Buttons.pas) | [Buttons & states](../Examples/01_test_lab/TestLab.App.pas) |
| [Combine choices in a strip](DEVELOPER_GUIDE.md#segmented-buttons) | [`TGuiSegmentedButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas) | [Studio inspector](../Examples/01_test_lab/TestLab.Inspector.pas) |
| [Build nested menus](DEVELOPER_GUIDE.md#menus) | [`TGuiMenuBar`](../Source/PasSDL3.GUI.Controls.Menus.pas), [`TGuiPopupMenu`](../Source/PasSDL3.GUI.Controls.Menus.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) |
| [Open a list of commands](DEVELOPER_GUIDE.md#menus) | [`TGuiDropDownButton`](../Source/PasSDL3.GUI.Controls.Menus.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Arrange commands and status](DEVELOPER_GUIDE.md#icon-toolbars-and-tool-windows) | [`TGuiToolBar`](../Source/PasSDL3.GUI.Controls.Bars.pas), [`TGuiSpeedButton`](../Source/PasSDL3.GUI.Controls.Buttons.pas), [`TGuiCommandBar`](../Source/PasSDL3.GUI.Controls.Bars.pas), [`TGuiSeparator`](../Source/PasSDL3.GUI.Controls.Bars.pas), [`TGuiStatusBar`](../Source/PasSDL3.GUI.Controls.Bars.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) |
| [Group icons and handle overflow](DEVELOPER_GUIDE.md#icon-toolbars-and-tool-windows) | [`TGuiIconToolBar`](../Source/PasSDL3.GUI.Controls.Bars.pas), [`TGuiToolButton`](../Source/PasSDL3.GUI.Controls.Bars.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) |
| [Navigate pages](DEVELOPER_GUIDE.md#tabs-and-pages) | [`TGuiTabButton`](../Source/PasSDL3.GUI.Controls.Pages.pas), [`TGuiTabControl`](../Source/PasSDL3.GUI.Controls.Pages.pas), [`TGuiPageControl`](../Source/PasSDL3.GUI.Controls.Pages.pas), [`TGuiPage`](../Source/PasSDL3.GUI.Controls.Pages.pas), [`TGuiPageIndicator`](../Source/PasSDL3.GUI.Controls.Pages.pas) | [Tabs & menus](../Examples/01_test_lab/TestLab.App.pas) |
| [Navigate a path](DEVELOPER_GUIDE.md#breadcrumb) | [`TGuiBreadcrumb`](../Source/PasSDL3.GUI.Controls.Breadcrumb.pas) | [File browser](../Examples/01_test_lab/TestLab.Desktop.pas) |
| [Search and run commands](DEVELOPER_GUIDE.md#command-palette) | [`TGuiCommandPalette`](../Source/PasSDL3.GUI.Controls.Commands.pas) | [Commands & tags](../Examples/01_test_lab/TestLab.Desktop.pas) |

## Text and input

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Display text or a value](DEVELOPER_GUIDE.md#text-fields) | [`TGuiLabel`](../Source/PasSDL3.GUI.Controls.Text.pas), [`TGuiValueLabel`](../Source/PasSDL3.GUI.Controls.Text.pas) | [Text & editing](../Examples/01_test_lab/TestLab.App.pas) |
| [Edit one or several lines](DEVELOPER_GUIDE.md#text-fields) | [`TGuiEdit`](../Source/PasSDL3.GUI.Controls.Text.pas), [`TGuiMemo`](../Source/PasSDL3.GUI.Controls.Text.pas) | [Text & editing](../Examples/01_test_lab/TestLab.App.pas) |
| [Filter and suggest matches](DEVELOPER_GUIDE.md#search-edit) | [`TGuiSearchEdit`](../Source/PasSDL3.GUI.Controls.Search.pas) | [Thumbnail gallery](../Examples/01_test_lab/TestLab.Gallery.pas) |
| [Adjust a number in steps](DEVELOPER_GUIDE.md#spin-editor) | [`TGuiSpinEdit`](../Source/PasSDL3.GUI.Controls.Text.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| [Edit vectors, linked scale and rotation](DEVELOPER_GUIDE.md#vectors-and-transforms) | [`TGuiVectorEdit`](../Source/PasSDL3.GUI.Controls.Transforms.pas), [`TGuiTransformEdit`](../Source/PasSDL3.GUI.Controls.Transforms.pas), [`TGuiAngleEdit`](../Source/PasSDL3.GUI.Controls.Transforms.pas) | [Studio inspector](../Examples/01_test_lab/TestLab.Transform.pas) |
| [Enter commands and browse logs](DEVELOPER_GUIDE.md#console-and-log-view) | [`TGuiConsole`](../Source/PasSDL3.GUI.Controls.Console.pas), [`TGuiLogView`](../Source/PasSDL3.GUI.Controls.Console.pas) | [Commands & tags](../Examples/01_test_lab/TestLab.Console.pas) |
| [Drag to change a decimal value](DEVELOPER_GUIDE.md#numeric-editor) | [`TGuiNumericEdit`](../Source/PasSDL3.GUI.Controls.Numeric.pas) | [Studio inspector](../Examples/01_test_lab/TestLab.Inspector.pas) |
| [Record a shortcut](DEVELOPER_GUIDE.md#hotkey-editor) | [`TGuiHotkeyEdit`](../Source/PasSDL3.GUI.Controls.Hotkeys.pas) | [Commands & tags](../Examples/01_test_lab/TestLab.Desktop.pas) |
| [Complete and remove tags](DEVELOPER_GUIDE.md#tag-editor) | [`TGuiTagEdit`](../Source/PasSDL3.GUI.Controls.Tags.pas) | [Commands & tags](../Examples/01_test_lab/TestLab.Desktop.pas) |
| [Select dates and ranges](DEVELOPER_GUIDE.md#calendar-and-date-picker) | [`TGuiCalendar`](../Source/PasSDL3.GUI.Controls.Dates.pas), [`TGuiDatePicker`](../Source/PasSDL3.GUI.Controls.Dates.pas) | [Date, time & fonts](../Examples/01_test_lab/TestLab.Editors.pas) |
| [Step through clock fields](DEVELOPER_GUIDE.md#time-picker) | [`TGuiTimePicker`](../Source/PasSDL3.GUI.Controls.Dates.pas) | [Date, time & fonts](../Examples/01_test_lab/TestLab.Editors.pas) |
| [Preview font styles](DEVELOPER_GUIDE.md#font-picker) | [`TGuiFontPicker`](../Source/PasSDL3.GUI.Controls.FontPicker.pas) | [Date, time & fonts](../Examples/01_test_lab/TestLab.Editors.pas) |
| [Pick an emoji](DEVELOPER_GUIDE.md#emoji-picker) | [`TGuiEmojiPicker`](../Source/PasSDL3.GUI.Controls.Emoji.pas) | [Text & editing](../Examples/01_test_lab/TestLab.App.pas) |
| [Group and select messages](DEVELOPER_GUIDE.md#chat-box) | [`TGuiChatBox`](../Source/PasSDL3.GUI.Controls.Chat.pas) | [Chat & emoji](../Examples/01_test_lab/TestLab.Chat.pas) |
| [Display and edit Markdown](DEVELOPER_GUIDE.md#markdown) | [`TGuiMarkdown`](../Source/PasSDL3.GUI.Controls.Markdown.pas) | [Markdown](../Examples/01_test_lab/TestLab.Editors.pas) |
| [Mix styled text, links and images](DEVELOPER_GUIDE.md#rich-text) | [`TGuiRichText`](../Source/PasSDL3.GUI.Controls.RichText.pas) | [Rich text & code](../Examples/01_test_lab/TestLab.Editors.pas) |
| [Edit and fold Pascal code](DEVELOPER_GUIDE.md#code-editor) | [`TGuiCodeEditor`](../Source/PasSDL3.GUI.Controls.Code.pas) | [Rich text & code](../Examples/01_test_lab/TestLab.Editors.pas) |

## Lists and data

See [Renaming list items](DEVELOPER_GUIDE.md#renaming-list-items) to enable F2 editing in list boxes, trees and thumbnail lists.

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Select by key or browse virtual rows](DEVELOPER_GUIDE.md#shared-selection-and-virtual-rows) | [`TGuiListBox`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Check rows and toggle switches](DEVELOPER_GUIDE.md#check-and-switch-lists) | [`TGuiCheckListBox`](../Source/PasSDL3.GUI.Controls.Lists.pas), [`TGuiSwitchListBox`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Choose one option](DEVELOPER_GUIDE.md#wheel-picker) | [`TGuiRadioGroup`](../Source/PasSDL3.GUI.Controls.Lists.pas), [`TGuiWheelPicker`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Pick from a dropdown](DEVELOPER_GUIDE.md#combo-box-selection-and-navigation) · [Columns](DEVELOPER_GUIDE.md#combo-box-columns) · [Cell icons](DEVELOPER_GUIDE.md#icons-and-colors-in-combo-cells) | [`TGuiComboBox`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Browse branches and rows](DEVELOPER_GUIDE.md#list-row-sizing) | [`TGuiTreeView`](../Source/PasSDL3.GUI.Controls.Lists.pas), [`TGuiItemTemplate`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Sort rows and resize columns](DEVELOPER_GUIDE.md#list-view-columns) | [`TGuiListView`](../Source/PasSDL3.GUI.Controls.Lists.pas), [`TGuiHeaderControl`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Lists & selection](../Examples/01_test_lab/TestLab.App.pas) |
| [Pick a scene by preview](DEVELOPER_GUIDE.md#image-combo-boxes) | [`TGuiImageComboBox`](../Source/PasSDL3.GUI.Controls.Lists.pas) | [Composition designer](../Examples/01_test_lab/TestLab.Designer.pas) |
| [Reorder layers and toggle visibility](DEVELOPER_GUIDE.md#image-list-boxes) | [`TGuiImageListBox`](../Source/PasSDL3.GUI.Controls.ImageList.pas) | [Composition designer](../Examples/01_test_lab/TestLab.Designer.pas) |
| [Browse a grid of previews](DEVELOPER_GUIDE.md#thumbnail-lists) | [`TGuiThumbnailList`](../Source/PasSDL3.GUI.Controls.Thumbnails.pas) | [Thumbnail gallery](../Examples/01_test_lab/TestLab.Gallery.pas) |
| [Navigate local files](DEVELOPER_GUIDE.md#file-browser) | [`TGuiFileBrowser`](../Source/PasSDL3.GUI.Controls.Files.pas) | [File browser](../Examples/01_test_lab/TestLab.Desktop.pas) |
| [Edit typed cells or load pages on demand](DEVELOPER_GUIDE.md#data-grid) | [`TGuiDataGrid`](../Source/PasSDL3.GUI.Controls.DataGrid.pas) | [Data grid](../Examples/01_test_lab/TestLab.Desktop.pas) |
| [Inspect and reset properties](DEVELOPER_GUIDE.md#property-inspector) | [`TGuiPropertyInspector`](../Source/PasSDL3.GUI.Controls.Inspector.pas) | [Composition designer](../Examples/01_test_lab/TestLab.Designer.pas) |

## Ranges and displays

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Set a value or interval](DEVELOPER_GUIDE.md#sliders-and-knobs) | [`TGuiSlider`](../Source/PasSDL3.GUI.Controls.Range.pas), [`TGuiRangeSlider`](../Source/PasSDL3.GUI.Controls.Range.pas), [`TGuiKnob`](../Source/PasSDL3.GUI.Controls.Range.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| [Control a viewport](DEVELOPER_GUIDE.md#scrolling) | [`TGuiScrollBar`](../Source/PasSDL3.GUI.Controls.Range.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| [Animate a vector logo](DEVELOPER_GUIDE.md#vector-animation) | [`TGuiVectorAnimation`](../Source/PasSDL3.GUI.Controls.Animation.pas) | [Vector animation](../Examples/01_test_lab/TestLab.VectorAnimation.pas) |
| [Show progress or activity](DEVELOPER_GUIDE.md#indicators) | [`TGuiProgressBar`](../Source/PasSDL3.GUI.Controls.Progress.pas), [`TGuiActivityIndicator`](../Source/PasSDL3.GUI.Controls.Progress.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| [Show illustrated help and labelled states](DEVELOPER_GUIDE.md#rich-tooltips-and-status) | [`TGuiRichToolTip`](../Source/PasSDL3.GUI.Controls.Feedback.pas), [`TGuiStatusIndicator`](../Source/PasSDL3.GUI.Controls.Feedback.pas) | [Buttons & states](../Examples/01_test_lab/TestLab.Feedback.pas) |
| [Show a dial or radar sweep](DEVELOPER_GUIDE.md#indicators) | [`TGuiDialGauge`](../Source/PasSDL3.GUI.Controls.Charts.pas), [`TGuiScope`](../Source/PasSDL3.GUI.Controls.Charts.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.App.pas) |
| [Percentage meters and threshold bands](DEVELOPER_GUIDE.md#wallboard-controls) | [`TGuiMeterBank`](../Source/PasSDL3.GUI.Controls.Plots.pas) | [Wallboard](../Examples/05_wallboard/README.md) |
| [Plot samples and distributions](DEVELOPER_GUIDE.md#plots-and-distributions) | [`TGuiPlot`](../Source/PasSDL3.GUI.Controls.Plots.pas), [`TGuiHistogram`](../Source/PasSDL3.GUI.Controls.Plots.pas), [`TGuiSparkline`](../Source/PasSDL3.GUI.Controls.Plots.pas) | [Ranges & HUD](../Examples/01_test_lab/TestLab.Plots.pas) |
| [Render textures and symbols](DEVELOPER_GUIDE.md#images-and-icons) | [`TGuiImage`](../Source/PasSDL3.GUI.Controls.Images.pas), [`TGuiIcon`](../Source/PasSDL3.GUI.Controls.Images.pas) | [Rendering & themes](../Examples/01_test_lab/TestLab.App.pas) |
| [Inspect texture pixels and channels](DEVELOPER_GUIDE.md#texture-viewer) | [`TGuiTextureViewer`](../Source/PasSDL3.GUI.Controls.Textures.pas) | [Rendering & themes](../Examples/01_test_lab/TestLab.Textures.pas) |
| [Display digits or glyphs](DEVELOPER_GUIDE.md#segment-displays) | [`TGuiSegmentDisplay`](../Source/PasSDL3.GUI.Controls.Displays.pas) | [Segment displays](../Examples/01_test_lab/TestLab.Displays.pas) |
| [Scroll a dot matrix sign](DEVELOPER_GUIDE.md#led-matrix) | [`TGuiLEDMatrix`](../Source/PasSDL3.GUI.Controls.Displays.pas) | [LED matrix](../Examples/01_test_lab/TestLab.Displays.pas) |

## Game

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Aim a spell wheel](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiRadialMenu`](../Source/PasSDL3.GUI.Controls.Game.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |
| [Organize stacks of items](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiInventoryGrid`](../Source/PasSDL3.GUI.Controls.Game.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |
| [Cycle presets](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiCarousel`](../Source/PasSDL3.GUI.Controls.Game.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |
| [Choose a reply](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiDialogueChoices`](../Source/PasSDL3.GUI.Controls.Game.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |
| [Move with a virtual stick or D-pad](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiVirtualJoystick`](../Source/PasSDL3.GUI.Controls.Game.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |
| [Capture keyboard, mouse or gamepad input](DEVELOPER_GUIDE.md#pixel-theme-and-game-controls) | [`TGuiHotkeyEdit`](../Source/PasSDL3.GUI.Controls.Hotkeys.pas) | [Game](../Examples/01_test_lab/TestLab.Game.pas) |

## Creative tools

| Task | Class and source | Test Lab |
| --- | --- | --- |
| [Choose a colour and opacity](DEVELOPER_GUIDE.md#colour-picker) | [`TGuiColorPicker`](../Source/PasSDL3.GUI.Controls.Colors.pas) | [LED matrix](../Examples/01_test_lab/TestLab.Displays.pas) |
| [Mix hues and saturation](DEVELOPER_GUIDE.md#colour-wheel) | [`TGuiColorWheel`](../Source/PasSDL3.GUI.Controls.ColorWheel.pas) | [Colour & position](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Edit colour and opacity stops](DEVELOPER_GUIDE.md#gradient-editor) | [`TGuiGradientEditor`](../Source/PasSDL3.GUI.Controls.Gradients.pas) | [Colour & position](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Adjust two axes together](DEVELOPER_GUIDE.md#xy-pad) | [`TGuiXYPad`](../Source/PasSDL3.GUI.Controls.Pads.pas) | [Colour & position](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Monitor levels and adjust a limiter](DEVELOPER_GUIDE.md#audio-level-meters) | [`TGuiVUMeter`](../Source/PasSDL3.GUI.Controls.Charts.pas) | [VU meters & mixer](../Examples/01_test_lab/TestLab.Mixer.pas) |
| [Select samples and place markers](DEVELOPER_GUIDE.md#waveform) | [`TGuiWaveform`](../Source/PasSDL3.GUI.Controls.Waveform.pas) | [Waveform & pan](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Set stereo balance](DEVELOPER_GUIDE.md#pan-control) | [`TGuiPanControl`](../Source/PasSDL3.GUI.Controls.Pads.pas) | [Waveform & pan](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Edit a frame address](DEVELOPER_GUIDE.md#timecode-editor) | [`TGuiTimecodeEdit`](../Source/PasSDL3.GUI.Controls.Timecode.pas) | [Timeline editor](../Examples/01_test_lab/TestLab.Timeline.pas) |
| [Arrange tracks and trim clips](DEVELOPER_GUIDE.md#timeline-and-track-editor) | [`TGuiTimeline`](../Source/PasSDL3.GUI.Controls.Timeline.pas) | [Timeline editor](../Examples/01_test_lab/TestLab.Timeline.pas) |
| [Position layers and guides](DEVELOPER_GUIDE.md#composition-designer) | [`TGuiDesignerSurface`](../Source/PasSDL3.GUI.Controls.Designer.pas) | [Composition designer](../Examples/01_test_lab/TestLab.Designer.pas) |
| [Shape interpolation and tangents](DEVELOPER_GUIDE.md#curve-editor) | [`TGuiCurveEditor`](../Source/PasSDL3.GUI.Controls.Curves.pas) | [Curve editor](../Examples/01_test_lab/TestLab.Curves.pas) |
| [Animate several properties](DEVELOPER_GUIDE.md#keyframe-editor) | [`TGuiKeyframeEditor`](../Source/PasSDL3.GUI.Controls.Keyframes.pas) | [Keyframes](../Examples/01_test_lab/TestLab.Creative.pas) |
| [Connect typed inputs and outputs](DEVELOPER_GUIDE.md#node-editor) | [`TGuiNodeEditor`](../Source/PasSDL3.GUI.Controls.Nodes.pas) | [Node editor](../Examples/01_test_lab/TestLab.Nodes.pas) |
