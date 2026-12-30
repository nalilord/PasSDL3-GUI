unit PasSDL3.GUI.Controls;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Controls.Base,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.Images,
  PasSDL3.GUI.Controls.CaptionEdit,
  PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Transforms,
  PasSDL3.GUI.Controls.DataDisplay,
  PasSDL3.GUI.Controls.Plots,
  PasSDL3.GUI.Controls.Console,
  PasSDL3.GUI.Controls.Textures,
  PasSDL3.GUI.Controls.Prompts,
  PasSDL3.GUI.Controls.Feedback,
  PasSDL3.GUI.Controls.Numeric,
  PasSDL3.GUI.Controls.Notifications,
  PasSDL3.GUI.Controls.Timecode,
  PasSDL3.GUI.Controls.Curves,
  PasSDL3.GUI.Controls.Nodes,
  PasSDL3.GUI.Controls.DataGrid,
  PasSDL3.GUI.Controls.Hotkeys,
  PasSDL3.GUI.Controls.Game,
  PasSDL3.GUI.Controls.Tags,
  PasSDL3.GUI.Controls.Breadcrumb,
  PasSDL3.GUI.Controls.Commands,
  PasSDL3.GUI.Controls.Dates,
  PasSDL3.GUI.Controls.FontPicker,
  PasSDL3.GUI.Controls.Code,
  PasSDL3.GUI.Controls.Chat,
  PasSDL3.GUI.Markdown,
  PasSDL3.GUI.Controls.Markdown,
  PasSDL3.GUI.Controls.RichText,
  PasSDL3.GUI.Controls.Keyframes,
  PasSDL3.GUI.Controls.Waveform,
  PasSDL3.GUI.Controls.Pads,
  PasSDL3.GUI.Controls.ColorWheel,
  PasSDL3.GUI.Controls.Gradients,
  PasSDL3.GUI.Controls.Files,
  PasSDL3.GUI.Controls.Search,
  PasSDL3.GUI.Controls.Emoji,
  PasSDL3.GUI.Controls.Colors,
  PasSDL3.GUI.Controls.Inspector,
  PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Controls.ImageList,
  PasSDL3.GUI.Controls.Thumbnails,
  PasSDL3.GUI.Controls.Range,
  PasSDL3.GUI.Controls.Progress,
  PasSDL3.GUI.Controls.Animation,
  PasSDL3.GUI.Controls.Charts,
  PasSDL3.GUI.Controls.Displays,
  PasSDL3.GUI.Controls.Timeline,
  PasSDL3.GUI.Controls.Designer,
  PasSDL3.GUI.Controls.Pages,
  PasSDL3.GUI.Controls.Menus,
  PasSDL3.GUI.Controls.Forms, PasSDL3.GUI.Controls.TitleBar, PasSDL3.GUI.Controls.Ribbon,
  PasSDL3.GUI.Controls.Bars,
  PasSDL3.GUI.Controls.Dialogs,
  PasSDL3.GUI.Data.Pages, PasSDL3.GUI.Data, PasSDL3.GUI.Selection, PasSDL3.GUI.Columns,
  PasSDL3.GUI.Docking.Model, PasSDL3.GUI.Docking.Workspaces, PasSDL3.GUI.Controls.Docking,
  PasSDL3.GUI.Context;

type
  TGuiLEDMatrix = PasSDL3.GUI.Controls.Displays.TGuiLEDMatrix;
  TGuiLEDShape = PasSDL3.GUI.Controls.Displays.TGuiLEDShape;
  TGuiLEDGlyph = PasSDL3.GUI.Controls.Displays.TGuiLEDGlyph;
  TGuiSegmentDisplay = PasSDL3.GUI.Controls.Displays.TGuiSegmentDisplay;
  TGuiSegmentDisplayType = PasSDL3.GUI.Controls.Displays.TGuiSegmentDisplayType;
  TGuiDesignerSurface = PasSDL3.GUI.Controls.Designer.TGuiDesignerSurface;
  TGuiDesignerElement = PasSDL3.GUI.Controls.Designer.TGuiDesignerElement;
  TGuiDesignerModel = PasSDL3.GUI.Controls.Designer.TGuiDesignerModel;
  TGuiDesignerElementKind = PasSDL3.GUI.Controls.Designer.TGuiDesignerElementKind;
  TGuiDesignerImageMode = PasSDL3.GUI.Controls.Designer.TGuiDesignerImageMode;
  TGuiDesignerHitPart = PasSDL3.GUI.Controls.Designer.TGuiDesignerHitPart;
  TGuiDesignerGuide = PasSDL3.GUI.Controls.Designer.TGuiDesignerGuide;
  TGuiDesignerSnapOption = PasSDL3.GUI.Controls.Designer.TGuiDesignerSnapOption;
  TGuiDesignerSnapOptions = PasSDL3.GUI.Controls.Designer.TGuiDesignerSnapOptions;
  TGuiDesignerHit = PasSDL3.GUI.Controls.Designer.TGuiDesignerHit;
  TGuiDesignerElementEvent = PasSDL3.GUI.Controls.Designer.TGuiDesignerElementEvent;
  TGuiDesignerPaintEvent = PasSDL3.GUI.Controls.Designer.TGuiDesignerPaintEvent;
  TGuiTimeline = PasSDL3.GUI.Controls.Timeline.TGuiTimeline;
  TGuiTimelineItem = PasSDL3.GUI.Controls.Timeline.TGuiTimelineItem;
  TGuiTimelineTrack = PasSDL3.GUI.Controls.Timeline.TGuiTimelineTrack;
  TGuiTimelineModel = PasSDL3.GUI.Controls.Timeline.TGuiTimelineModel;
  TGuiTimelineTime = PasSDL3.GUI.Controls.Timeline.TGuiTimelineTime;
  TGuiTimelineTrackKind = PasSDL3.GUI.Controls.Timeline.TGuiTimelineTrackKind;
  TGuiTimelineRulerFormat = PasSDL3.GUI.Controls.Timeline.TGuiTimelineRulerFormat;
  TGuiTimelineThumbnailMode = PasSDL3.GUI.Controls.Timeline.TGuiTimelineThumbnailMode;
  TGuiTimelineHitPart = PasSDL3.GUI.Controls.Timeline.TGuiTimelineHitPart;
  TGuiTimelineHit = PasSDL3.GUI.Controls.Timeline.TGuiTimelineHit;
  TGuiTimelineItemEvent = PasSDL3.GUI.Controls.Timeline.TGuiTimelineItemEvent;
  TGuiTimelineReorderEvent = PasSDL3.GUI.Controls.Timeline.TGuiTimelineReorderEvent;
  TGuiLayoutState = PasSDL3.GUI.Controls.Base.TGuiLayoutState;
  TGuiContextServices = PasSDL3.GUI.Controls.Base.TGuiContextServices;
  TGuiInteractionStage = PasSDL3.GUI.Controls.Base.TGuiInteractionStage;
  TGuiControl = PasSDL3.GUI.Controls.Base.TGuiControl;
  TGuiContainer = PasSDL3.GUI.Controls.Base.TGuiContainer;
  TGuiPopupControl = PasSDL3.GUI.Controls.Base.TGuiPopupControl;
  TGuiContext = PasSDL3.GUI.Context.TGuiContext;
  TGuiLayerKind = PasSDL3.GUI.Context.TGuiLayerKind;
  TGuiLayerControl = PasSDL3.GUI.Context.TGuiLayerControl;
  TGuiNotifyEvent = PasSDL3.GUI.Controls.Base.TGuiNotifyEvent;
  TGuiMouseEvent = PasSDL3.GUI.Controls.Base.TGuiMouseEvent;
  TGuiDragData = PasSDL3.GUI.Controls.Base.TGuiDragData;
  TGuiPrepareDragEvent = PasSDL3.GUI.Controls.Base.TGuiPrepareDragEvent;
  TGuiDragOverEvent = PasSDL3.GUI.Controls.Base.TGuiDragOverEvent;
  TGuiFilePaths = PasSDL3.GUI.Controls.Base.TGuiFilePaths;
  TGuiFileDropEvent = PasSDL3.GUI.Controls.Base.TGuiFileDropEvent;
  TGuiFileOverEvent = PasSDL3.GUI.Controls.Base.TGuiFileOverEvent;
  TGuiDragDropEvent = PasSDL3.GUI.Controls.Base.TGuiDragDropEvent;
  TGuiDragEndEvent = PasSDL3.GUI.Controls.Base.TGuiDragEndEvent;
  TGuiFocusChangedEvent = PasSDL3.GUI.Controls.Base.TGuiFocusChangedEvent;
  TGuiPanel = PasSDL3.GUI.Controls.Containers.TGuiPanel;
  TGuiFrame = PasSDL3.GUI.Controls.Containers.TGuiFrame;
  TGuiStackPanel = PasSDL3.GUI.Controls.Containers.TGuiStackPanel;
  TGuiGridPanel = PasSDL3.GUI.Controls.Containers.TGuiGridPanel;
  TGuiScrollBox = PasSDL3.GUI.Controls.Containers.TGuiScrollBox;
  TGuiGroupBox = PasSDL3.GUI.Controls.Containers.TGuiGroupBox;
  TGuiExpander = PasSDL3.GUI.Controls.Containers.TGuiExpander;
  TGuiTransparentPanel = PasSDL3.GUI.Controls.Containers.TGuiTransparentPanel;
  TGuiTransparentStackPanel = PasSDL3.GUI.Controls.Containers.TGuiTransparentStackPanel;
  TGuiSplitter = PasSDL3.GUI.Controls.Containers.TGuiSplitter;
  TGuiLabel = PasSDL3.GUI.Controls.Text.TGuiLabel;
  TGuiLinkLabel = PasSDL3.GUI.Controls.Text.TGuiLinkLabel;
  TGuiImageFit = PasSDL3.GUI.Controls.Images.TGuiImageFit;
  TGuiImage = PasSDL3.GUI.Controls.Images.TGuiImage;
  TGuiIcon = PasSDL3.GUI.Controls.Images.TGuiIcon;
  TGuiValueLabel = PasSDL3.GUI.Controls.Text.TGuiValueLabel;
  TGuiEditState = PasSDL3.GUI.Controls.Text.TGuiEditState;
  TGuiEdit = PasSDL3.GUI.Controls.Text.TGuiEdit;
  TGuiColorPicker = PasSDL3.GUI.Controls.Colors.TGuiColorPicker;
  TGuiMemo = PasSDL3.GUI.Controls.Text.TGuiMemo;
  TGuiSpinEdit = PasSDL3.GUI.Controls.Text.TGuiSpinEdit;
  TGuiVectorEdit = PasSDL3.GUI.Controls.Transforms.TGuiVectorEdit;
  TGuiTransformEdit = PasSDL3.GUI.Controls.Transforms.TGuiTransformEdit;
  TGuiAngleEdit = PasSDL3.GUI.Controls.Transforms.TGuiAngleEdit;
  TGuiDataDisplay = PasSDL3.GUI.Controls.DataDisplay.TGuiDataDisplay;
  TGuiScalarDisplay = PasSDL3.GUI.Controls.DataDisplay.TGuiScalarDisplay;
  TGuiMeterBank = PasSDL3.GUI.Controls.Plots.TGuiMeterBank;
  TGuiPlot = PasSDL3.GUI.Controls.Plots.TGuiPlot;
  TGuiHistogram = PasSDL3.GUI.Controls.Plots.TGuiHistogram;
  TGuiSparkline = PasSDL3.GUI.Controls.Plots.TGuiSparkline;
  TGuiLogLevel = PasSDL3.GUI.Controls.Console.TGuiLogLevel;
  TGuiConsoleEvent = PasSDL3.GUI.Controls.Console.TGuiConsoleEvent;
  TGuiConsole = PasSDL3.GUI.Controls.Console.TGuiConsole;
  TGuiLogView = PasSDL3.GUI.Controls.Console.TGuiLogView;
  TGuiTextureChannel = PasSDL3.GUI.Controls.Textures.TGuiTextureChannel;
  TGuiTextureViewer = PasSDL3.GUI.Controls.Textures.TGuiTextureViewer;
  TGuiInputValidateEvent = PasSDL3.GUI.Controls.Prompts.TGuiInputValidateEvent;
  TGuiMessageDialog = PasSDL3.GUI.Controls.Prompts.TGuiMessageDialog;
  TGuiInputDialog = PasSDL3.GUI.Controls.Prompts.TGuiInputDialog;
  TGuiProgressDialog = PasSDL3.GUI.Controls.Prompts.TGuiProgressDialog;
  TGuiIndicatorState = PasSDL3.GUI.Controls.Feedback.TGuiIndicatorState;
  TGuiRichToolTip = PasSDL3.GUI.Controls.Feedback.TGuiRichToolTip;
  TGuiStatusIndicator = PasSDL3.GUI.Controls.Feedback.TGuiStatusIndicator;
  TGuiNumericEdit = PasSDL3.GUI.Controls.Numeric.TGuiNumericEdit;
  TGuiSearchEdit = PasSDL3.GUI.Controls.Search.TGuiSearchEdit;
  TGuiNotificationCenter = PasSDL3.GUI.Controls.Notifications.TGuiNotificationCenter;
  TGuiNotificationKind = PasSDL3.GUI.Controls.Notifications.TGuiNotificationKind;
  TGuiNotificationAction = PasSDL3.GUI.Controls.Notifications.TGuiNotificationAction;
  TGuiTimecodeEdit = PasSDL3.GUI.Controls.Timecode.TGuiTimecodeEdit;
  TGuiTimecodePart = PasSDL3.GUI.Controls.Timecode.TGuiTimecodePart;
  TGuiCurveEditor = PasSDL3.GUI.Controls.Curves.TGuiCurveEditor;
  TGuiCurvePoint = PasSDL3.GUI.Controls.Curves.TGuiCurvePoint;
  TGuiCurveInterpolation = PasSDL3.GUI.Controls.Curves.TGuiCurveInterpolation;
  TGuiNodeEditor = PasSDL3.GUI.Controls.Nodes.TGuiNodeEditor;
  TGuiGraphNode = PasSDL3.GUI.Controls.Nodes.TGuiGraphNode;
  TGuiNodeSocket = PasSDL3.GUI.Controls.Nodes.TGuiNodeSocket;
  TGuiNodeLink = PasSDL3.GUI.Controls.Nodes.TGuiNodeLink;
  TGuiDataGrid = PasSDL3.GUI.Controls.DataGrid.TGuiDataGrid;
  TGuiGridDataType = PasSDL3.GUI.Controls.DataGrid.TGuiGridDataType;
  TGuiGridReadEvent = PasSDL3.GUI.Controls.DataGrid.TGuiGridReadEvent;
  TGuiGridWriteEvent = PasSDL3.GUI.Controls.DataGrid.TGuiGridWriteEvent;
  TGuiGridColumn = PasSDL3.GUI.Controls.DataGrid.TGuiGridColumn;
  TGuiRadialMenu = PasSDL3.GUI.Controls.Game.TGuiRadialMenu;
  TGuiInventoryGrid = PasSDL3.GUI.Controls.Game.TGuiInventoryGrid;
  TGuiCarousel = PasSDL3.GUI.Controls.Game.TGuiCarousel;
  TGuiDialogueChoices = PasSDL3.GUI.Controls.Game.TGuiDialogueChoices;
  TGuiVirtualJoystick = PasSDL3.GUI.Controls.Game.TGuiVirtualJoystick;
  TGuiInventoryItem = PasSDL3.GUI.Controls.Game.TGuiInventoryItem;
  TGuiDrawInventoryItem = PasSDL3.GUI.Controls.Game.TGuiDrawInventoryItem;
  TGuiGameChoices = PasSDL3.GUI.Controls.Game.TGuiGameChoices;
  TGuiGameControl = PasSDL3.GUI.Controls.Game.TGuiGameControl;
  TGuiBindingDevice = PasSDL3.GUI.Controls.Hotkeys.TGuiBindingDevice;
  TGuiHotkeyEdit = PasSDL3.GUI.Controls.Hotkeys.TGuiHotkeyEdit;
  TGuiTagEdit = PasSDL3.GUI.Controls.Tags.TGuiTagEdit;
  TGuiBreadcrumb = PasSDL3.GUI.Controls.Breadcrumb.TGuiBreadcrumb;
  TGuiCommandPalette = PasSDL3.GUI.Controls.Commands.TGuiCommandPalette;
  TGuiCommandEvent = PasSDL3.GUI.Controls.Commands.TGuiCommandEvent;
  TGuiCalendar = PasSDL3.GUI.Controls.Dates.TGuiCalendar;
  TGuiDatePicker = PasSDL3.GUI.Controls.Dates.TGuiDatePicker;
  TGuiTimePicker = PasSDL3.GUI.Controls.Dates.TGuiTimePicker;
  TGuiTimePart = PasSDL3.GUI.Controls.Dates.TGuiTimePart;
  TGuiFontPicker = PasSDL3.GUI.Controls.FontPicker.TGuiFontPicker;
  TGuiResolveFontEvent = PasSDL3.GUI.Controls.FontPicker.TGuiResolveFontEvent;
  TGuiCodeEditor = PasSDL3.GUI.Controls.Code.TGuiCodeEditor;
  TGuiCodeToken = PasSDL3.GUI.Controls.Code.TGuiCodeToken;
  TGuiChatBox = PasSDL3.GUI.Controls.Chat.TGuiChatBox;
  TGuiChatMessage = PasSDL3.GUI.Controls.Chat.TGuiChatMessage;
  TGuiChatDirection = PasSDL3.GUI.Controls.Chat.TGuiChatDirection;
  TGuiChatStatus = PasSDL3.GUI.Controls.Chat.TGuiChatStatus;
  TGuiMarkdownOption = PasSDL3.GUI.Markdown.TGuiMarkdownOption;
  TGuiMarkdownOptions = PasSDL3.GUI.Markdown.TGuiMarkdownOptions;
  TGuiMarkdownKind = PasSDL3.GUI.Markdown.TGuiMarkdownKind;
  TGuiMarkdownStyle = PasSDL3.GUI.Markdown.TGuiMarkdownStyle;
  TGuiMarkdownStyles = PasSDL3.GUI.Markdown.TGuiMarkdownStyles;
  TGuiMarkdownRun = PasSDL3.GUI.Markdown.TGuiMarkdownRun;
  TGuiMarkdownElement = PasSDL3.GUI.Markdown.TGuiMarkdownElement;
  TGuiMarkdownDocument = PasSDL3.GUI.Markdown.TGuiMarkdownDocument;
  TGuiMarkdown = PasSDL3.GUI.Controls.Markdown.TGuiMarkdown;
  TGuiMarkdownMode = PasSDL3.GUI.Controls.Markdown.TGuiMarkdownMode;
  TGuiRichText = PasSDL3.GUI.Controls.RichText.TGuiRichText;
  TGuiRichLinkEvent = PasSDL3.GUI.Controls.RichText.TGuiRichLinkEvent;
  TGuiKeyframeEditor = PasSDL3.GUI.Controls.Keyframes.TGuiKeyframeEditor;
  TGuiWaveform = PasSDL3.GUI.Controls.Waveform.TGuiWaveform;
  TGuiWaveMarker = PasSDL3.GUI.Controls.Waveform.TGuiWaveMarker;
  TGuiXYPad = PasSDL3.GUI.Controls.Pads.TGuiXYPad;
  TGuiPanControl = PasSDL3.GUI.Controls.Pads.TGuiPanControl;
  TGuiColorWheel = PasSDL3.GUI.Controls.ColorWheel.TGuiColorWheel;
  TGuiGradientEditor = PasSDL3.GUI.Controls.Gradients.TGuiGradientEditor;
  TGuiGradientLane = PasSDL3.GUI.Controls.Gradients.TGuiGradientLane;
  TGuiGradientMode = PasSDL3.GUI.Controls.Gradients.TGuiGradientMode;
  TGuiGradientStop = PasSDL3.GUI.Controls.Gradients.TGuiGradientStop;
  TGuiFileBrowser = PasSDL3.GUI.Controls.Files.TGuiFileBrowser;
  TGuiFileView = PasSDL3.GUI.Controls.Files.TGuiFileView;
  TGuiFileEntry = PasSDL3.GUI.Controls.Files.TGuiFileEntry;
  TGuiFileThumbnailEvent = PasSDL3.GUI.Controls.Files.TGuiFileThumbnailEvent;
  TGuiEmojiPicker = PasSDL3.GUI.Controls.Emoji.TGuiEmojiPicker;
  TGuiEmojiCategory = PasSDL3.GUI.Controls.Emoji.TGuiEmojiCategory;
  TGuiPropertyInspector = PasSDL3.GUI.Controls.Inspector.TGuiPropertyInspector;
  TGuiIconPlacement = PasSDL3.GUI.Controls.Buttons.TGuiIconPlacement;
  TGuiButton = PasSDL3.GUI.Controls.Buttons.TGuiButton;
  TGuiDelayButton = PasSDL3.GUI.Controls.Buttons.TGuiDelayButton;
  TGuiRoundButton = PasSDL3.GUI.Controls.Buttons.TGuiRoundButton;
  TGuiSpeedButton = PasSDL3.GUI.Controls.Buttons.TGuiSpeedButton;
  TGuiSegmentedButton = PasSDL3.GUI.Controls.Buttons.TGuiSegmentedButton;
  TGuiTabButton = PasSDL3.GUI.Controls.Pages.TGuiTabButton;
  TGuiToggleButton = PasSDL3.GUI.Controls.Buttons.TGuiToggleButton;
  TGuiToggleSwitch = PasSDL3.GUI.Controls.Buttons.TGuiToggleSwitch;
  TGuiCheckBox = PasSDL3.GUI.Controls.Buttons.TGuiCheckBox;
  TGuiCheckBoxState = PasSDL3.GUI.Controls.Buttons.TGuiCheckBoxState;
  TGuiNextCheckStateEvent = PasSDL3.GUI.Controls.Buttons.TGuiNextCheckStateEvent;
  TGuiRadioButton = PasSDL3.GUI.Controls.Buttons.TGuiRadioButton;
  TGuiDropDownButton = PasSDL3.GUI.Controls.Menus.TGuiDropDownButton;
  TGuiCaptionList = PasSDL3.GUI.Controls.CaptionEdit.TGuiCaptionList;
  TGuiCanRenameEvent = PasSDL3.GUI.Controls.CaptionEdit.TGuiCanRenameEvent;
  TGuiValidateRenameEvent = PasSDL3.GUI.Controls.CaptionEdit.TGuiValidateRenameEvent;
  TGuiRenameEvent = PasSDL3.GUI.Controls.CaptionEdit.TGuiRenameEvent;
  TGuiListReorderEvent = PasSDL3.GUI.Controls.Lists.TGuiListReorderEvent;
  TGuiThumbnailList = PasSDL3.GUI.Controls.Thumbnails.TGuiThumbnailList;
  TGuiThumbnailItem = PasSDL3.GUI.Controls.Thumbnails.TGuiThumbnailItem;
  TGuiImageListBox = PasSDL3.GUI.Controls.ImageList.TGuiImageListBox;
  TGuiImageListColumnKind = PasSDL3.GUI.Controls.ImageList.TGuiImageListColumnKind;
  TGuiImageListColumn = PasSDL3.GUI.Controls.ImageList.TGuiImageListColumn;
  TGuiImageListColumns = PasSDL3.GUI.Controls.ImageList.TGuiImageListColumns;
  TGuiImageListCell = PasSDL3.GUI.Controls.ImageList.TGuiImageListCell;
  TGuiImageListCellEvent = PasSDL3.GUI.Controls.ImageList.TGuiImageListCellEvent;
  TGuiImageListClickEvent = PasSDL3.GUI.Controls.ImageList.TGuiImageListClickEvent;
  TGuiListBox = PasSDL3.GUI.Controls.Lists.TGuiListBox;
  TGuiWheelPicker = PasSDL3.GUI.Controls.Lists.TGuiWheelPicker;
  TGuiWheelWrapMode = PasSDL3.GUI.Controls.Lists.TGuiWheelWrapMode;
  TGuiCheckListBox = PasSDL3.GUI.Controls.Lists.TGuiCheckListBox;
  TGuiSwitchListBox = PasSDL3.GUI.Controls.Lists.TGuiSwitchListBox;
  TGuiItemCheckEvent = PasSDL3.GUI.Controls.Lists.TGuiItemCheckEvent;
  TGuiRadioGroup = PasSDL3.GUI.Controls.Lists.TGuiRadioGroup;
  TGuiTreeNode = PasSDL3.GUI.Controls.Lists.TGuiTreeNode;
  TGuiTreeView = PasSDL3.GUI.Controls.Lists.TGuiTreeView;
  TGuiHeaderControl = PasSDL3.GUI.Controls.Lists.TGuiHeaderControl;
  IGuiPageRequest = PasSDL3.GUI.Data.Pages.IGuiPageRequest;
  TGuiPageRequestEvent = PasSDL3.GUI.Data.Pages.TGuiPageRequestEvent;
  TGuiPageCache = PasSDL3.GUI.Data.Pages.TGuiPageCache;
  TGuiPageValues = PasSDL3.GUI.Data.Pages.TGuiPageValues;
  TGuiPageState = PasSDL3.GUI.Data.Pages.TGuiPageState;
  TGuiGridQueryEvent = PasSDL3.GUI.Controls.DataGrid.TGuiGridQueryEvent;
  TGuiSortKey = PasSDL3.GUI.Controls.Lists.TGuiSortKey;
  TGuiSortKeys = PasSDL3.GUI.Controls.Lists.TGuiSortKeys;
  TGuiSortDirection = PasSDL3.GUI.Controls.Lists.TGuiSortDirection;
  TGuiColumnSortKind = PasSDL3.GUI.Controls.Lists.TGuiColumnSortKind;
  TGuiIndexArray = PasSDL3.GUI.Controls.Lists.TGuiIndexArray;
  TGuiColumnEvent = PasSDL3.GUI.Controls.Lists.TGuiColumnEvent;
  TGuiCompareRowsEvent = PasSDL3.GUI.Controls.Lists.TGuiCompareRowsEvent;
  TGuiListView = PasSDL3.GUI.Controls.Lists.TGuiListView;
  TGuiItemTemplate = PasSDL3.GUI.Controls.Lists.TGuiItemTemplate;
  TGuiComboCell = PasSDL3.GUI.Controls.Lists.TGuiComboCell;
  TGuiComboCellEvent = PasSDL3.GUI.Controls.Lists.TGuiComboCellEvent;
  TGuiImageComboBox = PasSDL3.GUI.Controls.Lists.TGuiImageComboBox;
  TGuiImageComboDetails = PasSDL3.GUI.Controls.Lists.TGuiImageComboDetails;
  TGuiImageComboDetailsEvent = PasSDL3.GUI.Controls.Lists.TGuiImageComboDetailsEvent;
  TGuiComboBox = PasSDL3.GUI.Controls.Lists.TGuiComboBox;
  TGuiSlider = PasSDL3.GUI.Controls.Range.TGuiSlider;
  TGuiRangeSlider = PasSDL3.GUI.Controls.Range.TGuiRangeSlider;
  TGuiRangeThumb = PasSDL3.GUI.Controls.Range.TGuiRangeThumb;
  TGuiRangeMovedEvent = PasSDL3.GUI.Controls.Range.TGuiRangeMovedEvent;
  TGuiKnob = PasSDL3.GUI.Controls.Range.TGuiKnob;
  TGuiKnobInputMode = PasSDL3.GUI.Controls.Range.TGuiKnobInputMode;
  TGuiWrapDirection = PasSDL3.GUI.Controls.Range.TGuiWrapDirection;
  TGuiKnobWrapEvent = PasSDL3.GUI.Controls.Range.TGuiKnobWrapEvent;
  TGuiSnapMode = PasSDL3.GUI.Controls.Range.TGuiSnapMode;
  TGuiScrollBar = PasSDL3.GUI.Controls.Range.TGuiScrollBar;
  TGuiProgressBar = PasSDL3.GUI.Controls.Progress.TGuiProgressBar;
  TGuiVectorAnimation = PasSDL3.GUI.Controls.Animation.TGuiVectorAnimation;
  TGuiVectorLayer = PasSDL3.GUI.Controls.Animation.TGuiVectorLayer;
  TGuiActivityIndicator = PasSDL3.GUI.Controls.Progress.TGuiActivityIndicator;
  TGuiDialGauge = PasSDL3.GUI.Controls.Charts.TGuiDialGauge;
  TGuiVUClipBorderStyle = PasSDL3.GUI.Controls.Charts.TGuiVUClipBorderStyle;
  TGuiVUChannelColors = PasSDL3.GUI.Controls.Charts.TGuiVUChannelColors;
  TGuiVUMeter = PasSDL3.GUI.Controls.Charts.TGuiVUMeter;
  TGuiScopeMarker = PasSDL3.GUI.Controls.Charts.TGuiScopeMarker;
  TGuiScope = PasSDL3.GUI.Controls.Charts.TGuiScope;
  TGuiTabControl = PasSDL3.GUI.Controls.Pages.TGuiTabControl;
  TGuiTabPosition = PasSDL3.GUI.Controls.Pages.TGuiTabPosition;
  TGuiPageIndicator = PasSDL3.GUI.Controls.Pages.TGuiPageIndicator;
  TGuiPage = PasSDL3.GUI.Controls.Pages.TGuiPage;
  TGuiPageControl = PasSDL3.GUI.Controls.Pages.TGuiPageControl;
  TGuiMenuItem = PasSDL3.GUI.Controls.Menus.TGuiMenuItem;
  TGuiMenuBar = PasSDL3.GUI.Controls.Menus.TGuiMenuBar;
  TGuiPopupMenu = PasSDL3.GUI.Controls.Menus.TGuiPopupMenu;
  TGuiIconToolBar = PasSDL3.GUI.Controls.Bars.TGuiIconToolBar;
  TGuiToolButton = PasSDL3.GUI.Controls.Bars.TGuiToolButton;
  TGuiToolGlyph = PasSDL3.GUI.Controls.Bars.TGuiToolGlyph;
  TGuiToolFloatScope = PasSDL3.GUI.Controls.Dialogs.TGuiToolFloatScope;
  TGuiValidateCellEvent = PasSDL3.GUI.Controls.Lists.TGuiValidateCellEvent;
  TGuiColumnLayout = PasSDL3.GUI.Columns.TGuiColumnLayout;
  TGuiVirtualItem = PasSDL3.GUI.Data.TGuiVirtualItem;
  TGuiReadItemEvent = PasSDL3.GUI.Data.TGuiReadItemEvent;
  TGuiExpandItemEvent = PasSDL3.GUI.Data.TGuiExpandItemEvent;
  TGuiSelection = PasSDL3.GUI.Selection.TGuiSelection;
  TGuiItemKeyEvent = PasSDL3.GUI.Selection.TGuiItemKeyEvent;
  TGuiDockDrop = PasSDL3.GUI.Controls.Docking.TGuiDockDrop;
  TGuiDocumentTabs = PasSDL3.GUI.Controls.Docking.TGuiDocumentTabs;
  TGuiDockSpace = PasSDL3.GUI.Controls.Docking.TGuiDockSpace;
  TGuiDocumentEvent = PasSDL3.GUI.Controls.Docking.TGuiDocumentEvent;
  TGuiDocumentCloseEvent = PasSDL3.GUI.Controls.Docking.TGuiDocumentCloseEvent;
  TGuiDockPanel = PasSDL3.GUI.Docking.Model.TGuiDockPanel;
  TGuiDockNode = PasSDL3.GUI.Docking.Model.TGuiDockNode;
  TGuiDockLayout = PasSDL3.GUI.Docking.Model.TGuiDockLayout;
  TGuiDockPosition = PasSDL3.GUI.Docking.Model.TGuiDockPosition;
  TGuiDockMode = PasSDL3.GUI.Docking.Model.TGuiDockMode;
  TGuiDockWorkspaces = PasSDL3.GUI.Docking.Workspaces.TGuiDockWorkspaces;
  TGuiDockDisplays = PasSDL3.GUI.Docking.Workspaces.TGuiDockDisplays;
  TGuiDockDisplay = PasSDL3.GUI.Docking.Workspaces.TGuiDockDisplay;
  TGuiToolWindow = PasSDL3.GUI.Controls.Dialogs.TGuiToolWindow;
  TGuiDockEdges = PasSDL3.GUI.Controls.Dialogs.TGuiDockEdges;
  TGuiTitleBar = PasSDL3.GUI.Controls.TitleBar.TGuiTitleBar;
  TGuiForm = PasSDL3.GUI.Controls.Forms.TGuiForm;
  TGuiFormBorderStyle = PasSDL3.GUI.Controls.Forms.TGuiFormBorderStyle;
  TGuiFormPosition = PasSDL3.GUI.Controls.Forms.TGuiFormPosition;
  TGuiFormFrame = PasSDL3.GUI.Controls.Forms.TGuiFormFrame;
  TGuiRibbonMode = PasSDL3.GUI.Controls.Ribbon.TGuiRibbonMode;
  TGuiGroupPresentation = PasSDL3.GUI.Controls.Ribbon.TGuiGroupPresentation;
  TGuiRibbon = PasSDL3.GUI.Controls.Ribbon.TGuiRibbon;
  TGuiRibbonTab = PasSDL3.GUI.Controls.Ribbon.TGuiRibbonTab;
  TGuiRibbonGallery = PasSDL3.GUI.Controls.Ribbon.TGuiRibbonGallery;
  TGuiRibbonGroup = PasSDL3.GUI.Controls.Ribbon.TGuiRibbonGroup;
  TGuiToolBar = PasSDL3.GUI.Controls.Bars.TGuiToolBar;
  TGuiCommandBar = PasSDL3.GUI.Controls.Bars.TGuiCommandBar;
  TGuiSeparator = PasSDL3.GUI.Controls.Bars.TGuiSeparator;
  TGuiStatusBar = PasSDL3.GUI.Controls.Bars.TGuiStatusBar;
  TGuiModalResult = PasSDL3.GUI.Controls.Dialogs.TGuiModalResult;
  TGuiDialogWindowMode = PasSDL3.GUI.Controls.Dialogs.TGuiDialogWindowMode;
  TGuiDialogButton = PasSDL3.GUI.Controls.Dialogs.TGuiDialogButton;
  TGuiDialogButtons = PasSDL3.GUI.Controls.Dialogs.TGuiDialogButtons;
  TGuiDialogState = PasSDL3.GUI.Controls.Dialogs.TGuiDialogState;
  TGuiStandardButton = PasSDL3.GUI.Controls.Dialogs.TGuiStandardButton;
  TGuiStandardButtons = PasSDL3.GUI.Controls.Dialogs.TGuiStandardButtons;
  TGuiDialog = PasSDL3.GUI.Controls.Dialogs.TGuiDialog;
  TGuiModalOverlay = PasSDL3.GUI.Controls.Dialogs.TGuiModalOverlay;

const
  vcbsNone = PasSDL3.GUI.Controls.Charts.vcbsNone;
  vcbsRectangle = PasSDL3.GUI.Controls.Charts.vcbsRectangle;
  vcbsRounded = PasSDL3.GUI.Controls.Charts.vcbsRounded;
  gnkInfo = PasSDL3.GUI.Controls.Notifications.gnkInfo;
  gnkSuccess = PasSDL3.GUI.Controls.Notifications.gnkSuccess;
  gnkWarning = PasSDL3.GUI.Controls.Notifications.gnkWarning;
  gnkError = PasSDL3.GUI.Controls.Notifications.gnkError;
  gcdIncoming = PasSDL3.GUI.Controls.Chat.gcdIncoming;
  gcdOutgoing = PasSDL3.GUI.Controls.Chat.gcdOutgoing;
  gcdNotice = PasSDL3.GUI.Controls.Chat.gcdNotice;
  gcsNone = PasSDL3.GUI.Controls.Chat.gcsNone;
  gcsSent = PasSDL3.GUI.Controls.Chat.gcsSent;
  gcsDelivered = PasSDL3.GUI.Controls.Chat.gcsDelivered;
  gcsRead = PasSDL3.GUI.Controls.Chat.gcsRead;
  gtcHours = PasSDL3.GUI.Controls.Timecode.gtcHours;
  gtcMinutes = PasSDL3.GUI.Controls.Timecode.gtcMinutes;
  gtcSeconds = PasSDL3.GUI.Controls.Timecode.gtcSeconds;
  gtcFrames = PasSDL3.GUI.Controls.Timecode.gtcFrames;
  gciHold = PasSDL3.GUI.Controls.Curves.gciHold;
  gciLinear = PasSDL3.GUI.Controls.Curves.gciLinear;
  gciBezier = PasSDL3.GUI.Controls.Curves.gciBezier;
  ggdText = PasSDL3.GUI.Controls.DataGrid.ggdText;
  ggdInteger = PasSDL3.GUI.Controls.DataGrid.ggdInteger;
  ggdFloat = PasSDL3.GUI.Controls.DataGrid.ggdFloat;
  ggdBoolean = PasSDL3.GUI.Controls.DataGrid.ggdBoolean;
  gtpHour = PasSDL3.GUI.Controls.Dates.gtpHour;
  gtpMinute = PasSDL3.GUI.Controls.Dates.gtpMinute;
  gtpSecond = PasSDL3.GUI.Controls.Dates.gtpSecond;
  gmoTables = PasSDL3.GUI.Markdown.gmoTables;
  gmoTasks = PasSDL3.GUI.Markdown.gmoTasks;
  gmoStrike = PasSDL3.GUI.Markdown.gmoStrike;
  gmoAutoLinks = PasSDL3.GUI.Markdown.gmoAutoLinks;
  gmoImages = PasSDL3.GUI.Markdown.gmoImages;
  gmoLinks = PasSDL3.GUI.Markdown.gmoLinks;
  gmoFootnotes = PasSDL3.GUI.Markdown.gmoFootnotes;
  gmoHighlight = PasSDL3.GUI.Markdown.gmoHighlight;
  gmkParagraph = PasSDL3.GUI.Markdown.gmkParagraph;
  gmkHeading = PasSDL3.GUI.Markdown.gmkHeading;
  gmkQuote = PasSDL3.GUI.Markdown.gmkQuote;
  gmkList = PasSDL3.GUI.Markdown.gmkList;
  gmkTask = PasSDL3.GUI.Markdown.gmkTask;
  gmkCode = PasSDL3.GUI.Markdown.gmkCode;
  gmkRule = PasSDL3.GUI.Markdown.gmkRule;
  gmkTableHeader = PasSDL3.GUI.Markdown.gmkTableHeader;
  gmkFootnote = PasSDL3.GUI.Markdown.gmkFootnote;
  gmkTableRow = PasSDL3.GUI.Markdown.gmkTableRow;
  gmsBold = PasSDL3.GUI.Markdown.gmsBold;
  gmsItalic = PasSDL3.GUI.Markdown.gmsItalic;
  gmsStrike = PasSDL3.GUI.Markdown.gmsStrike;
  gmsCode = PasSDL3.GUI.Markdown.gmsCode;
  gmsHighlight = PasSDL3.GUI.Markdown.gmsHighlight;
  gmsImage = PasSDL3.GUI.Markdown.gmsImage;
  gmsMarker = PasSDL3.GUI.Markdown.gmsMarker;
  gmmStatic = PasSDL3.GUI.Controls.Markdown.gmmStatic;
  gmmText = PasSDL3.GUI.Controls.Markdown.gmmText;
  gmmElement = PasSDL3.GUI.Controls.Markdown.gmmElement;
  gmmSource = PasSDL3.GUI.Controls.Markdown.gmmSource;
  gmmVisual = PasSDL3.GUI.Controls.Markdown.gmmVisual;
  gctPlain = PasSDL3.GUI.Controls.Code.gctPlain;
  gctKeyword = PasSDL3.GUI.Controls.Code.gctKeyword;
  gctNumber = PasSDL3.GUI.Controls.Code.gctNumber;
  gctString = PasSDL3.GUI.Controls.Code.gctString;
  gctComment = PasSDL3.GUI.Controls.Code.gctComment;
  gglColor = PasSDL3.GUI.Controls.Gradients.gglColor;
  gglOpacity = PasSDL3.GUI.Controls.Gradients.gglOpacity;
  ggmLinear = PasSDL3.GUI.Controls.Gradients.ggmLinear;
  ggmSmooth = PasSDL3.GUI.Controls.Gradients.ggmSmooth;
  ggmHold = PasSDL3.GUI.Controls.Gradients.ggmHold;
  gfvDetails = PasSDL3.GUI.Controls.Files.gfvDetails;
  gfvThumbnails = PasSDL3.GUI.Controls.Files.gfvThumbnails;
  gecSmileys = PasSDL3.GUI.Controls.Emoji.gecSmileys;
  gecPeople = PasSDL3.GUI.Controls.Emoji.gecPeople;
  gecNature = PasSDL3.GUI.Controls.Emoji.gecNature;
  gecFood = PasSDL3.GUI.Controls.Emoji.gecFood;
  gecTravel = PasSDL3.GUI.Controls.Emoji.gecTravel;
  gecActivities = PasSDL3.GUI.Controls.Emoji.gecActivities;
  gecObjects = PasSDL3.GUI.Controls.Emoji.gecObjects;
  gecSymbols = PasSDL3.GUI.Controls.Emoji.gecSymbols;
  gecFlags = PasSDL3.GUI.Controls.Emoji.gecFlags;
  gecFavourites = PasSDL3.GUI.Controls.Emoji.gecFavourites;
  gecRecent = PasSDL3.GUI.Controls.Emoji.gecRecent;
  glsRound = PasSDL3.GUI.Controls.Displays.glsRound;
  glsSquare = PasSDL3.GUI.Controls.Displays.glsSquare;
  gsdSeven = PasSDL3.GUI.Controls.Displays.gsdSeven;
  gsdNine = PasSDL3.GUI.Controls.Displays.gsdNine;
  gsdFourteen = PasSDL3.GUI.Controls.Displays.gsdFourteen;
  gsdSixteen = PasSDL3.GUI.Controls.Displays.gsdSixteen;
  gsmTopLeft = PasSDL3.GUI.Controls.Displays.gsmTopLeft;
  gsmTopRight = PasSDL3.GUI.Controls.Displays.gsmTopRight;
  gsmUpperRight = PasSDL3.GUI.Controls.Displays.gsmUpperRight;
  gsmLowerRight = PasSDL3.GUI.Controls.Displays.gsmLowerRight;
  gsmBottomLeft = PasSDL3.GUI.Controls.Displays.gsmBottomLeft;
  gsmBottomRight = PasSDL3.GUI.Controls.Displays.gsmBottomRight;
  gsmLowerLeft = PasSDL3.GUI.Controls.Displays.gsmLowerLeft;
  gsmUpperLeft = PasSDL3.GUI.Controls.Displays.gsmUpperLeft;
  gsmMiddleLeft = PasSDL3.GUI.Controls.Displays.gsmMiddleLeft;
  gsmMiddleRight = PasSDL3.GUI.Controls.Displays.gsmMiddleRight;
  gsmDiagonalUpperLeft = PasSDL3.GUI.Controls.Displays.gsmDiagonalUpperLeft;
  gsmCenterUpper = PasSDL3.GUI.Controls.Displays.gsmCenterUpper;
  gsmDiagonalUpperRight = PasSDL3.GUI.Controls.Displays.gsmDiagonalUpperRight;
  gsmDiagonalLowerLeft = PasSDL3.GUI.Controls.Displays.gsmDiagonalLowerLeft;
  gsmCenterLower = PasSDL3.GUI.Controls.Displays.gsmCenterLower;
  gsmDiagonalLowerRight = PasSDL3.GUI.Controls.Displays.gsmDiagonalLowerRight;
  gtgNone = PasSDL3.GUI.Controls.Bars.gtgNone;
  gtfsWorkspace = PasSDL3.GUI.Controls.Dialogs.gtfsWorkspace;
  gtfsDesktop = PasSDL3.GUI.Controls.Dialogs.gtfsDesktop;
  gtgMove = PasSDL3.GUI.Controls.Bars.gtgMove;
  gtgCrop = PasSDL3.GUI.Controls.Bars.gtgCrop;
  gtgGrid = PasSDL3.GUI.Controls.Bars.gtgGrid;
  gtgZoomIn = PasSDL3.GUI.Controls.Bars.gtgZoomIn;
  gtgZoomOut = PasSDL3.GUI.Controls.Bars.gtgZoomOut;
  grmExpanded = PasSDL3.GUI.Controls.Ribbon.grmExpanded;
  grmSingleRow = PasSDL3.GUI.Controls.Ribbon.grmSingleRow;
  grmTabsOnly = PasSDL3.GUI.Controls.Ribbon.grmTabsOnly;
  ggpFull = PasSDL3.GUI.Controls.Ribbon.ggpFull;
  ggpNarrow = PasSDL3.GUI.Controls.Ribbon.ggpNarrow;
  ggpSmall = PasSDL3.GUI.Controls.Ribbon.ggpSmall;
  ggpCollapsed = PasSDL3.GUI.Controls.Ribbon.ggpCollapsed;
  ggpOverflow = PasSDL3.GUI.Controls.Ribbon.ggpOverflow;
  gtgNew = PasSDL3.GUI.Controls.Bars.gtgNew;
  gtgSave = PasSDL3.GUI.Controls.Bars.gtgSave;
  gtgUndo = PasSDL3.GUI.Controls.Bars.gtgUndo;
  gtgRedo = PasSDL3.GUI.Controls.Bars.gtgRedo;
  gtgFavorite = PasSDL3.GUI.Controls.Bars.gtgFavorite;
  gtgDelete = PasSDL3.GUI.Controls.Bars.gtgDelete;
  gtgSearch = PasSDL3.GUI.Controls.Bars.gtgSearch;
  gtgPaste = PasSDL3.GUI.Controls.Bars.gtgPaste;
  gtgCopy = PasSDL3.GUI.Controls.Bars.gtgCopy;
  gtgCut = PasSDL3.GUI.Controls.Bars.gtgCut;
  gdeRectangle = PasSDL3.GUI.Controls.Designer.gdeRectangle;
  gdeText = PasSDL3.GUI.Controls.Designer.gdeText;
  gdeImage = PasSDL3.GUI.Controls.Designer.gdeImage;
  gdiStretch = PasSDL3.GUI.Controls.Designer.gdiStretch;
  gdiContain = PasSDL3.GUI.Controls.Designer.gdiContain;
  gdiCenter = PasSDL3.GUI.Controls.Designer.gdiCenter;
  gdiTile = PasSDL3.GUI.Controls.Designer.gdiTile;
  gdhNone = PasSDL3.GUI.Controls.Designer.gdhNone;
  gdhElement = PasSDL3.GUI.Controls.Designer.gdhElement;
  gdhTopLeft = PasSDL3.GUI.Controls.Designer.gdhTopLeft;
  gdhTop = PasSDL3.GUI.Controls.Designer.gdhTop;
  gdhTopRight = PasSDL3.GUI.Controls.Designer.gdhTopRight;
  gdhRight = PasSDL3.GUI.Controls.Designer.gdhRight;
  gdhBottomRight = PasSDL3.GUI.Controls.Designer.gdhBottomRight;
  gdhBottom = PasSDL3.GUI.Controls.Designer.gdhBottom;
  gdhBottomLeft = PasSDL3.GUI.Controls.Designer.gdhBottomLeft;
  gdhLeft = PasSDL3.GUI.Controls.Designer.gdhLeft;
  gdsGrid = PasSDL3.GUI.Controls.Designer.gdsGrid;
  gdsElements = PasSDL3.GUI.Controls.Designer.gdsElements;
  gdsSurfaceEdges = PasSDL3.GUI.Controls.Designer.gdsSurfaceEdges;
  gdsGuides = PasSDL3.GUI.Controls.Designer.gdsGuides;
  gdsSurfaceCenter = PasSDL3.GUI.Controls.Designer.gdsSurfaceCenter;
  gthNone = PasSDL3.GUI.Controls.Timeline.gthNone;
  gthRuler = PasSDL3.GUI.Controls.Timeline.gthRuler;
  gthPlayhead = PasSDL3.GUI.Controls.Timeline.gthPlayhead;
  gthHeader = PasSDL3.GUI.Controls.Timeline.gthHeader;
  gthLane = PasSDL3.GUI.Controls.Timeline.gthLane;
  gthItem = PasSDL3.GUI.Controls.Timeline.gthItem;
  gthLeftEdge = PasSDL3.GUI.Controls.Timeline.gthLeftEdge;
  gthRightEdge = PasSDL3.GUI.Controls.Timeline.gthRightEdge;
  gthHorizontalScroll = PasSDL3.GUI.Controls.Timeline.gthHorizontalScroll;
  gthVerticalScroll = PasSDL3.GUI.Controls.Timeline.gthVerticalScroll;
  gthTrackResize = PasSDL3.GUI.Controls.Timeline.gthTrackResize;
  gtkGeneric = PasSDL3.GUI.Controls.Timeline.gtkGeneric;
  gtkVideo = PasSDL3.GUI.Controls.Timeline.gtkVideo;
  gtkAudio = PasSDL3.GUI.Controls.Timeline.gtkAudio;
  gtkOverlay = PasSDL3.GUI.Controls.Timeline.gtkOverlay;
  gtkSubtitle = PasSDL3.GUI.Controls.Timeline.gtkSubtitle;
  gtkEffect = PasSDL3.GUI.Controls.Timeline.gtkEffect;
  gtkAutomation = PasSDL3.GUI.Controls.Timeline.gtkAutomation;
  grfMinutes = PasSDL3.GUI.Controls.Timeline.grfMinutes;
  grfClock = PasSDL3.GUI.Controls.Timeline.grfClock;
  gtmNone = PasSDL3.GUI.Controls.Timeline.gtmNone;
  gtmLeft = PasSDL3.GUI.Controls.Timeline.gtmLeft;
  gtmFit = PasSDL3.GUI.Controls.Timeline.gtmFit;
  gtmStretch = PasSDL3.GUI.Controls.Timeline.gtmStretch;
  gtmTile = PasSDL3.GUI.Controls.Timeline.gtmTile;
  glkWorld = PasSDL3.GUI.Context.glkWorld;
  glkHud = PasSDL3.GUI.Context.glkHud;
  glkDialog = PasSDL3.GUI.Context.glkDialog;
  glkPopup = PasSDL3.GUI.Context.glkPopup;
  glkDebug = PasSDL3.GUI.Context.glkDebug;
  gifStretch = PasSDL3.GUI.Controls.Images.gifStretch;
  gifContain = PasSDL3.GUI.Controls.Images.gifContain;
  gifCover = PasSDL3.GUI.Controls.Images.gifCover;
  gwwAuto = PasSDL3.GUI.Controls.Lists.gwwAuto;
  gicVisibility = PasSDL3.GUI.Controls.ImageList.gicVisibility;
  gicLock = PasSDL3.GUI.Controls.ImageList.gicLock;
  gicImage = PasSDL3.GUI.Controls.ImageList.gicImage;
  gicText = PasSDL3.GUI.Controls.ImageList.gicText;
  gicBadge = PasSDL3.GUI.Controls.ImageList.gicBadge;
  gwwEnabled = PasSDL3.GUI.Controls.Lists.gwwEnabled;
  gwwDisabled = PasSDL3.GUI.Controls.Lists.gwwDisabled;
  gpsLoading = PasSDL3.GUI.Data.Pages.gpsLoading;
  gpsReady = PasSDL3.GUI.Data.Pages.gpsReady;
  gpsError = PasSDL3.GUI.Data.Pages.gpsError;
  gpsCancelled = PasSDL3.GUI.Data.Pages.gpsCancelled;
  gsdAscending = PasSDL3.GUI.Controls.Lists.gsdAscending;
  gsdDescending = PasSDL3.GUI.Controls.Lists.gsdDescending;
  gcskText = PasSDL3.GUI.Controls.Lists.gcskText;
  gcskNumber = PasSDL3.GUI.Controls.Lists.gcskNumber;
  gipLeft = PasSDL3.GUI.Controls.Buttons.gipLeft;
  gipRight = PasSDL3.GUI.Controls.Buttons.gipRight;
  gipTop = PasSDL3.GUI.Controls.Buttons.gipTop;
  gipBottom = PasSDL3.GUI.Controls.Buttons.gipBottom;
  gcbUnchecked = PasSDL3.GUI.Controls.Buttons.gcbUnchecked;
  gcbChecked = PasSDL3.GUI.Controls.Buttons.gcbChecked;
  gcbGrayed = PasSDL3.GUI.Controls.Buttons.gcbGrayed;
  gsmNoSnap = PasSDL3.GUI.Controls.Range.gsmNoSnap;
  gsmSnapAlways = PasSDL3.GUI.Controls.Range.gsmSnapAlways;
  gsmSnapOnRelease = PasSDL3.GUI.Controls.Range.gsmSnapOnRelease;
  grtLower = PasSDL3.GUI.Controls.Range.grtLower;
  grtUpper = PasSDL3.GUI.Controls.Range.grtUpper;
  gkiCircular = PasSDL3.GUI.Controls.Range.gkiCircular;
  gkiHorizontal = PasSDL3.GUI.Controls.Range.gkiHorizontal;
  gkiVertical = PasSDL3.GUI.Controls.Range.gkiVertical;
  gwdClockwise = PasSDL3.GUI.Controls.Range.gwdClockwise;
  gwdCounterClockwise = PasSDL3.GUI.Controls.Range.gwdCounterClockwise;
  gtpTop = PasSDL3.GUI.Controls.Pages.gtpTop;
  gtpBottom = PasSDL3.GUI.Controls.Pages.gtpBottom;
  gmrNone = PasSDL3.GUI.Controls.Dialogs.gmrNone;
  gmrOk = PasSDL3.GUI.Controls.Dialogs.gmrOk;
  gmrCancel = PasSDL3.GUI.Controls.Dialogs.gmrCancel;
  gmrClose = PasSDL3.GUI.Controls.Dialogs.gmrClose;
  gmrYes = PasSDL3.GUI.Controls.Dialogs.gmrYes;
  gmrNo = PasSDL3.GUI.Controls.Dialogs.gmrNo;
  gmrCustom = PasSDL3.GUI.Controls.Dialogs.gmrCustom;
  gllDebug = PasSDL3.GUI.Controls.Console.gllDebug;
  gllInfo = PasSDL3.GUI.Controls.Console.gllInfo;
  gllWarning = PasSDL3.GUI.Controls.Console.gllWarning;
  gllError = PasSDL3.GUI.Controls.Console.gllError;
  gtcRGBA = PasSDL3.GUI.Controls.Textures.gtcRGBA;
  gtcRed = PasSDL3.GUI.Controls.Textures.gtcRed;
  gtcGreen = PasSDL3.GUI.Controls.Textures.gtcGreen;
  gtcBlue = PasSDL3.GUI.Controls.Textures.gtcBlue;
  gtcAlpha = PasSDL3.GUI.Controls.Textures.gtcAlpha;
  gisOffline = PasSDL3.GUI.Controls.Feedback.gisOffline;
  gisReady = PasSDL3.GUI.Controls.Feedback.gisReady;
  gisBusy = PasSDL3.GUI.Controls.Feedback.gisBusy;
  gisWarning = PasSDL3.GUI.Controls.Feedback.gisWarning;
  gisError = PasSDL3.GUI.Controls.Feedback.gisError;
  gdpCenter = PasSDL3.GUI.Docking.Model.gdpCenter;
  gdpLeft = PasSDL3.GUI.Docking.Model.gdpLeft;
  gdpRight = PasSDL3.GUI.Docking.Model.gdpRight;
  gdpTop = PasSDL3.GUI.Docking.Model.gdpTop;
  gdpBottom = PasSDL3.GUI.Docking.Model.gdpBottom;
  gdmDocked = PasSDL3.GUI.Docking.Model.gdmDocked;
  gdmDesktop = PasSDL3.GUI.Docking.Model.gdmDesktop;
  gdmFloating = PasSDL3.GUI.Docking.Model.gdmFloating;
  gdmAutoHide = PasSDL3.GUI.Docking.Model.gdmAutoHide;
  gdwmEmbedded = PasSDL3.GUI.Controls.Dialogs.gdwmEmbedded;
  gdwmFixed = PasSDL3.GUI.Controls.Dialogs.gdwmFixed;
  gdwmMovable = PasSDL3.GUI.Controls.Dialogs.gdwmMovable;
  gdwmResizable = PasSDL3.GUI.Controls.Dialogs.gdwmResizable;
  gdbMinimize = PasSDL3.GUI.Controls.Dialogs.gdbMinimize;
  gdbMaximize = PasSDL3.GUI.Controls.Dialogs.gdbMaximize;
  gdbClose = PasSDL3.GUI.Controls.Dialogs.gdbClose;
  gfbSizeable = PasSDL3.GUI.Controls.Forms.gfbSizeable;
  gfbSingle = PasSDL3.GUI.Controls.Forms.gfbSingle;
  gfbDialog = PasSDL3.GUI.Controls.Forms.gfbDialog;
  gfbToolWindow = PasSDL3.GUI.Controls.Forms.gfbToolWindow;
  gfbNone = PasSDL3.GUI.Controls.Forms.gfbNone;
  gfpCenter = PasSDL3.GUI.Controls.Forms.gfpCenter;
  gfpDefault = PasSDL3.GUI.Controls.Forms.gfpDefault;
  gffApplication = PasSDL3.GUI.Controls.Forms.gffApplication;
  gffNative = PasSDL3.GUI.Controls.Forms.gffNative;
  gffIntegrated = PasSDL3.GUI.Controls.Forms.gffIntegrated;
  gffCustom = PasSDL3.GUI.Controls.Forms.gffCustom;
  gsbOk = PasSDL3.GUI.Controls.Dialogs.gsbOk;
  gsbCancel = PasSDL3.GUI.Controls.Dialogs.gsbCancel;
  gsbYes = PasSDL3.GUI.Controls.Dialogs.gsbYes;
  gsbNo = PasSDL3.GUI.Controls.Dialogs.gsbNo;
  gsbClose = PasSDL3.GUI.Controls.Dialogs.gsbClose;
  gdsNormal = PasSDL3.GUI.Controls.Dialogs.gdsNormal;
  gdsMinimized = PasSDL3.GUI.Controls.Dialogs.gdsMinimized;
  gdsMaximized = PasSDL3.GUI.Controls.Dialogs.gdsMaximized;

implementation

end.
