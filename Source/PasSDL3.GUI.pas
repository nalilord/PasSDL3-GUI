unit PasSDL3.GUI;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Diagnostics,
  PasSDL3.GUI.Resources,
  PasSDL3.GUI.Clipboard,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Context,
  PasSDL3.GUI.Builder,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Bindings,
  PasSDL3.GUI.History,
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
  PasSDL3.GUI.Controls,
  PasSDL3.GUI.Layout,
  PasSDL3.GUI.Fonts,
  PasSDL3.GUI.Fonts.SDLTTF,
  {$IFNDEF FPC}
  PasSDL3.GUI.Loader.XML,
  {$ENDIF}
  PasSDL3.GUI.Theme,
  PasSDL3.GUI.Theme.Files,
  PasSDL3.GUI.Host.SDL3;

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
  TGuiGroupBox = PasSDL3.GUI.Controls.Containers.TGuiGroupBox;
  TGuiExpander = PasSDL3.GUI.Controls.Containers.TGuiExpander;
  TGuiStatusBar = PasSDL3.GUI.Controls.Bars.TGuiStatusBar;
  TGuiTransparentPanel = PasSDL3.GUI.Controls.Containers.TGuiTransparentPanel;
  TGuiTransparentStackPanel = PasSDL3.GUI.Controls.Containers.TGuiTransparentStackPanel;
  TGuiModalResult = PasSDL3.GUI.Controls.Dialogs.TGuiModalResult;
  TGuiDialogWindowMode = PasSDL3.GUI.Controls.Dialogs.TGuiDialogWindowMode;
  TGuiDialogButton = PasSDL3.GUI.Controls.Dialogs.TGuiDialogButton;
  TGuiDialogButtons = PasSDL3.GUI.Controls.Dialogs.TGuiDialogButtons;
  TGuiDialogState = PasSDL3.GUI.Controls.Dialogs.TGuiDialogState;
  TGuiStandardButton = PasSDL3.GUI.Controls.Dialogs.TGuiStandardButton;
  TGuiStandardButtons = PasSDL3.GUI.Controls.Dialogs.TGuiStandardButtons;
  TGuiDialog = PasSDL3.GUI.Controls.Dialogs.TGuiDialog;
  TGuiToggleSwitch = PasSDL3.GUI.Controls.Buttons.TGuiToggleSwitch;
  TGuiSeparator = PasSDL3.GUI.Controls.Bars.TGuiSeparator;
  TGuiFrameStats = PasSDL3.GUI.Diagnostics.TGuiFrameStats;
  TGuiRenderPhase = PasSDL3.GUI.Diagnostics.TGuiRenderPhase;
  TGuiFloat = PasSDL3.GUI.Types.TGuiFloat;
  TGuiPoint = PasSDL3.GUI.Types.TGuiPoint;
  TGuiSize = PasSDL3.GUI.Types.TGuiSize;
  TGuiRect = PasSDL3.GUI.Types.TGuiRect;
  TGuiBox = PasSDL3.GUI.Types.TGuiBox;
  TGuiColor = PasSDL3.GUI.Types.TGuiColor;
  TGuiValueBands = PasSDL3.GUI.Types.TGuiValueBands;
  TGuiTexture = PasSDL3.GUI.Types.TGuiTexture;
  TGuiBrushKind = PasSDL3.GUI.Types.TGuiBrushKind;
  TGuiBrush = PasSDL3.GUI.Types.TGuiBrush;
  TGuiDrawableKind = PasSDL3.GUI.Types.TGuiDrawableKind;
  TGuiDrawable = PasSDL3.GUI.Types.TGuiDrawable;
  TGuiMouseCursor = PasSDL3.GUI.Types.TGuiMouseCursor;
  TGuiAlign = PasSDL3.GUI.Types.TGuiAlign;
  TGuiAnchor = PasSDL3.GUI.Types.TGuiAnchor;
  TGuiAnchors = PasSDL3.GUI.Types.TGuiAnchors;
  TGuiHorizontalTextAlign = PasSDL3.GUI.Types.TGuiHorizontalTextAlign;
  TGuiVerticalTextAlign = PasSDL3.GUI.Types.TGuiVerticalTextAlign;
  TGuiOrientation = PasSDL3.GUI.Types.TGuiOrientation;
  TGuiControlVisualState = PasSDL3.GUI.Types.TGuiControlVisualState;
  TGuiControlVisualStates = PasSDL3.GUI.Types.TGuiControlVisualStates;
  TGuiStyle = PasSDL3.GUI.Types.TGuiStyle;
  TGuiBevel = PasSDL3.GUI.Types.TGuiBevel;
  TGuiEventKind = PasSDL3.GUI.Types.TGuiEventKind;
  TGuiMouseButton = PasSDL3.GUI.Types.TGuiMouseButton;
  TGuiEventModifier = PasSDL3.GUI.Types.TGuiEventModifier;
  TGuiEventModifiers = PasSDL3.GUI.Types.TGuiEventModifiers;
  TGuiEvent = PasSDL3.GUI.Types.TGuiEvent;
  TGuiControl = PasSDL3.GUI.Core.TGuiControl;
  TGuiControlRef = PasSDL3.GUI.Core.TGuiControlRef;
  TGuiControlOverrides = PasSDL3.GUI.Core.TGuiControlOverrides;
  TGuiPropertyKind = PasSDL3.GUI.Bindings.TGuiPropertyKind;
  TGuiPropertyValue = PasSDL3.GUI.Bindings.TGuiPropertyValue;
  TGuiProperty = PasSDL3.GUI.Bindings.TGuiProperty;
  TGuiPropertyModel = PasSDL3.GUI.Bindings.TGuiPropertyModel;
  TGuiBindings = PasSDL3.GUI.Bindings.TGuiBindings;
  TGuiPropertyEvent = PasSDL3.GUI.Bindings.TGuiPropertyEvent;
  TGuiValidateProperty = PasSDL3.GUI.Bindings.TGuiValidateProperty;
  TGuiUndoCommand = PasSDL3.GUI.History.TGuiUndoCommand;
  TGuiUndoHistory = PasSDL3.GUI.History.TGuiUndoHistory;
  TGuiAction = PasSDL3.GUI.Actions.TGuiAction;
  TGuiShortcutRouter = PasSDL3.GUI.Actions.TGuiShortcutRouter;
  TGuiBuilder = PasSDL3.GUI.Builder.TGuiBuilder;
  TGuiContextServices = PasSDL3.GUI.Core.TGuiContextServices;
  TGuiInteractionStage = PasSDL3.GUI.Core.TGuiInteractionStage;
  TGuiPopupControl = PasSDL3.GUI.Core.TGuiPopupControl;
  TGuiContext = PasSDL3.GUI.Context.TGuiContext;
  TGuiPopupMenu = PasSDL3.GUI.Controls.Menus.TGuiPopupMenu;
  TGuiLayoutState = PasSDL3.GUI.Core.TGuiLayoutState;
  TGuiNotifyEvent = PasSDL3.GUI.Core.TGuiNotifyEvent;
  TGuiMouseEvent = PasSDL3.GUI.Core.TGuiMouseEvent;
  TGuiDragData = PasSDL3.GUI.Core.TGuiDragData;
  TGuiPrepareDragEvent = PasSDL3.GUI.Core.TGuiPrepareDragEvent;
  TGuiDragOverEvent = PasSDL3.GUI.Core.TGuiDragOverEvent;
  TGuiFilePaths = PasSDL3.GUI.Core.TGuiFilePaths;
  TGuiFileDropEvent = PasSDL3.GUI.Core.TGuiFileDropEvent;
  TGuiFileOverEvent = PasSDL3.GUI.Core.TGuiFileOverEvent;
  TGuiDragDropEvent = PasSDL3.GUI.Core.TGuiDragDropEvent;
  TGuiDragEndEvent = PasSDL3.GUI.Core.TGuiDragEndEvent;
  TGuiFocusChangedEvent = PasSDL3.GUI.Core.TGuiFocusChangedEvent;
  TGuiContainer = PasSDL3.GUI.Core.TGuiContainer;
  TGuiPanel = PasSDL3.GUI.Controls.Containers.TGuiPanel;
  TGuiFrame = PasSDL3.GUI.Controls.Containers.TGuiFrame;
  TGuiStackPanel = PasSDL3.GUI.Controls.Containers.TGuiStackPanel;
  TGuiGridPanel = PasSDL3.GUI.Controls.Containers.TGuiGridPanel;
  TGuiScrollBox = PasSDL3.GUI.Controls.Containers.TGuiScrollBox;
  TGuiLabel = PasSDL3.GUI.Controls.Text.TGuiLabel;
  TGuiLinkLabel = PasSDL3.GUI.Controls.Text.TGuiLinkLabel;
  TGuiImage = PasSDL3.GUI.Controls.Images.TGuiImage;
  TGuiImageFit = PasSDL3.GUI.Controls.Images.TGuiImageFit;
  TGuiIcon = PasSDL3.GUI.Controls.Images.TGuiIcon;
  TGuiValueLabel = PasSDL3.GUI.Controls.Text.TGuiValueLabel;
  TGuiEditState = PasSDL3.GUI.Controls.Text.TGuiEditState;
  TGuiEdit = PasSDL3.GUI.Controls.Text.TGuiEdit;
  TGuiColorPicker = PasSDL3.GUI.Controls.Colors.TGuiColorPicker;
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
  TGuiWheelWrapMode = PasSDL3.GUI.Controls.Lists.TGuiWheelWrapMode;
  TGuiWheelPicker = PasSDL3.GUI.Controls.Lists.TGuiWheelPicker;
  TGuiRadioGroup = PasSDL3.GUI.Controls.Lists.TGuiRadioGroup;
  TGuiMemo = PasSDL3.GUI.Controls.Text.TGuiMemo;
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
  TGuiIconPlacement = PasSDL3.GUI.Controls.Buttons.TGuiIconPlacement;
  TGuiButton = PasSDL3.GUI.Controls.Buttons.TGuiButton;
  TGuiDelayButton = PasSDL3.GUI.Controls.Buttons.TGuiDelayButton;
  TGuiRoundButton = PasSDL3.GUI.Controls.Buttons.TGuiRoundButton;
  TGuiSpeedButton = PasSDL3.GUI.Controls.Buttons.TGuiSpeedButton;
  TGuiSegmentedButton = PasSDL3.GUI.Controls.Buttons.TGuiSegmentedButton;
  TGuiTabButton = PasSDL3.GUI.Controls.Pages.TGuiTabButton;
  TGuiCheckBoxState = PasSDL3.GUI.Controls.Buttons.TGuiCheckBoxState;
  TGuiNextCheckStateEvent = PasSDL3.GUI.Controls.Buttons.TGuiNextCheckStateEvent;
  TGuiCheckBox = PasSDL3.GUI.Controls.Buttons.TGuiCheckBox;
  TGuiItemCheckEvent = PasSDL3.GUI.Controls.Lists.TGuiItemCheckEvent;
  TGuiCheckListBox = PasSDL3.GUI.Controls.Lists.TGuiCheckListBox;
  TGuiSwitchListBox = PasSDL3.GUI.Controls.Lists.TGuiSwitchListBox;
  TGuiRadioButton = PasSDL3.GUI.Controls.Buttons.TGuiRadioButton;
  TGuiModalOverlay = PasSDL3.GUI.Controls.Dialogs.TGuiModalOverlay;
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
  TGuiSplitter = PasSDL3.GUI.Controls.Containers.TGuiSplitter;
  TGuiSnapMode = PasSDL3.GUI.Controls.Range.TGuiSnapMode;
  TGuiSlider = PasSDL3.GUI.Controls.Range.TGuiSlider;
  TGuiRangeThumb = PasSDL3.GUI.Controls.Range.TGuiRangeThumb;
  TGuiRangeMovedEvent = PasSDL3.GUI.Controls.Range.TGuiRangeMovedEvent;
  TGuiRangeSlider = PasSDL3.GUI.Controls.Range.TGuiRangeSlider;
  TGuiKnobInputMode = PasSDL3.GUI.Controls.Range.TGuiKnobInputMode;
  TGuiWrapDirection = PasSDL3.GUI.Controls.Range.TGuiWrapDirection;
  TGuiKnobWrapEvent = PasSDL3.GUI.Controls.Range.TGuiKnobWrapEvent;
  TGuiKnob = PasSDL3.GUI.Controls.Range.TGuiKnob;
  TGuiScrollBar = PasSDL3.GUI.Controls.Range.TGuiScrollBar;
  TGuiVectorAnimation = PasSDL3.GUI.Controls.Animation.TGuiVectorAnimation;
  TGuiVectorLayer = PasSDL3.GUI.Controls.Animation.TGuiVectorLayer;
  TGuiActivityIndicator = PasSDL3.GUI.Controls.Progress.TGuiActivityIndicator;
  TGuiProgressBar = PasSDL3.GUI.Controls.Progress.TGuiProgressBar;
  TGuiDialGauge = PasSDL3.GUI.Controls.Charts.TGuiDialGauge;
  TGuiVUClipBorderStyle = PasSDL3.GUI.Controls.Charts.TGuiVUClipBorderStyle;
  TGuiVUChannelColors = PasSDL3.GUI.Controls.Charts.TGuiVUChannelColors;
  TGuiVUMeter = PasSDL3.GUI.Controls.Charts.TGuiVUMeter;
  TGuiScopeMarker = PasSDL3.GUI.Controls.Charts.TGuiScopeMarker;
  TGuiScope = PasSDL3.GUI.Controls.Charts.TGuiScope;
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
  TGuiComboCell = PasSDL3.GUI.Controls.Lists.TGuiComboCell;
  TGuiComboCellEvent = PasSDL3.GUI.Controls.Lists.TGuiComboCellEvent;
  TGuiImageComboBox = PasSDL3.GUI.Controls.Lists.TGuiImageComboBox;
  TGuiImageComboDetails = PasSDL3.GUI.Controls.Lists.TGuiImageComboDetails;
  TGuiImageComboDetailsEvent = PasSDL3.GUI.Controls.Lists.TGuiImageComboDetailsEvent;
  TGuiComboBox = PasSDL3.GUI.Controls.Lists.TGuiComboBox;
  TGuiDropDownButton = PasSDL3.GUI.Controls.Menus.TGuiDropDownButton;
  TGuiPageIndicator = PasSDL3.GUI.Controls.Pages.TGuiPageIndicator;
  TGuiTabPosition = PasSDL3.GUI.Controls.Pages.TGuiTabPosition;
  TGuiTabControl = PasSDL3.GUI.Controls.Pages.TGuiTabControl;
  TGuiPage = PasSDL3.GUI.Controls.Pages.TGuiPage;
  TGuiPageControl = PasSDL3.GUI.Controls.Pages.TGuiPageControl;
  TGuiMenuItem = PasSDL3.GUI.Controls.Menus.TGuiMenuItem;
  TGuiMenuBar = PasSDL3.GUI.Controls.Menus.TGuiMenuBar;
  TGuiToggleButton = PasSDL3.GUI.Controls.Buttons.TGuiToggleButton;
  TGuiLayerControl = PasSDL3.GUI.Context.TGuiLayerControl;
  TGuiLayerKind = PasSDL3.GUI.Context.TGuiLayerKind;
  TGuiResourceRegion = PasSDL3.GUI.Resources.TGuiResourceRegion;
  TGuiResourceCatalog = PasSDL3.GUI.Resources.TGuiResourceCatalog;
  TGuiTextRow = PasSDL3.GUI.Renderer.Canvas.TGuiTextRow;
  TGuiTextRows = PasSDL3.GUI.Renderer.Canvas.TGuiTextRows;
  TGuiCanvas = PasSDL3.GUI.Renderer.Canvas.TGuiCanvas;
  TGuiFontWeight = PasSDL3.GUI.Fonts.TGuiFontWeight;
  TGuiFontSlant = PasSDL3.GUI.Fonts.TGuiFontSlant;
  TGuiFontSpec = PasSDL3.GUI.Fonts.TGuiFontSpec;
  TGuiTextCacheEntry = PasSDL3.GUI.Fonts.SDLTTF.TGuiTextCacheEntry;
  TGuiSDLTTFFontEntry = PasSDL3.GUI.Fonts.SDLTTF.TGuiSDLTTFFontEntry;
  TGuiSDLTTFFontRenderer = PasSDL3.GUI.Fonts.SDLTTF.TGuiSDLTTFFontRenderer;
  TGuiSDLTTFFontCollection = PasSDL3.GUI.Fonts.SDLTTF.TGuiSDLTTFFontCollection;
  TGuiThemeRole = PasSDL3.GUI.Theme.TGuiThemeRole;
  TGuiThemeMetrics = PasSDL3.GUI.Theme.TGuiThemeMetrics;
  TGuiTheme = PasSDL3.GUI.Theme.TGuiTheme;
  TGuiSDL3Host = PasSDL3.GUI.Host.SDL3.TGuiSDL3Host;
  {$IFNDEF FPC}
  TGuiXmlLoader = PasSDL3.GUI.Loader.XML.TGuiXmlLoader;
  {$ENDIF}

const
  gpkText = PasSDL3.GUI.Bindings.gpkText;
  gpkNumber = PasSDL3.GUI.Bindings.gpkNumber;
  gpkBoolean = PasSDL3.GUI.Bindings.gpkBoolean;
  gpkColor = PasSDL3.GUI.Bindings.gpkColor;
  gpkChoice = PasSDL3.GUI.Bindings.gpkChoice;
  grpFrame = PasSDL3.GUI.Diagnostics.grpFrame;
  grpLayout = PasSDL3.GUI.Diagnostics.grpLayout;
  grpPaint = PasSDL3.GUI.Diagnostics.grpPaint;
  grpRaster = PasSDL3.GUI.Diagnostics.grpRaster;
  grpSubmit = PasSDL3.GUI.Diagnostics.grpSubmit;
  grpTransfer = PasSDL3.GUI.Diagnostics.grpTransfer;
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
  gtgTimeline = PasSDL3.GUI.Controls.Bars.gtgTimeline;
  gtgArrowUp = PasSDL3.GUI.Controls.Bars.gtgArrowUp;
  gtgArrowDown = PasSDL3.GUI.Controls.Bars.gtgArrowDown;
  gtgWaveform = PasSDL3.GUI.Controls.Bars.gtgWaveform;
  gtgHeadphones = PasSDL3.GUI.Controls.Bars.gtgHeadphones;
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
  gbkNone = PasSDL3.GUI.Types.gbkNone;
  gbkColor = PasSDL3.GUI.Types.gbkColor;
  gbkTexture = PasSDL3.GUI.Types.gbkTexture;
  gdkNone = PasSDL3.GUI.Types.gdkNone;
  gdkBrush = PasSDL3.GUI.Types.gdkBrush;
  gdkImage = PasSDL3.GUI.Types.gdkImage;
  gdkNineSlice = PasSDL3.GUI.Types.gdkNineSlice;
  gdkLinearGradient = PasSDL3.GUI.Types.gdkLinearGradient;
  gmcAuto = PasSDL3.GUI.Types.gmcAuto;
  gmcArrow = PasSDL3.GUI.Types.gmcArrow;
  gmcText = PasSDL3.GUI.Types.gmcText;
  gmcHand = PasSDL3.GUI.Types.gmcHand;
  gmcMove = PasSDL3.GUI.Types.gmcMove;
  gmcSizeWE = PasSDL3.GUI.Types.gmcSizeWE;
  gmcSizeNS = PasSDL3.GUI.Types.gmcSizeNS;
  gmcSizeNWSE = PasSDL3.GUI.Types.gmcSizeNWSE;
  gmcSizeNESW = PasSDL3.GUI.Types.gmcSizeNESW;
  gaNone = PasSDL3.GUI.Types.gaNone;
  gaTop = PasSDL3.GUI.Types.gaTop;
  gaBottom = PasSDL3.GUI.Types.gaBottom;
  gaLeft = PasSDL3.GUI.Types.gaLeft;
  gaRight = PasSDL3.GUI.Types.gaRight;
  gaClient = PasSDL3.GUI.Types.gaClient;
  gbvNone = PasSDL3.GUI.Types.gbvNone;
  gbvRaised = PasSDL3.GUI.Types.gbvRaised;
  gbvLowered = PasSDL3.GUI.Types.gbvLowered;
  gbvEtched = PasSDL3.GUI.Types.gbvEtched;
  gbvRidge = PasSDL3.GUI.Types.gbvRidge;
  ganLeft = PasSDL3.GUI.Types.ganLeft;
  ganTop = PasSDL3.GUI.Types.ganTop;
  ganRight = PasSDL3.GUI.Types.ganRight;
  ganBottom = PasSDL3.GUI.Types.ganBottom;
  ghtaLeft = PasSDL3.GUI.Types.ghtaLeft;
  ghtaCenter = PasSDL3.GUI.Types.ghtaCenter;
  ghtaRight = PasSDL3.GUI.Types.ghtaRight;
  gvtaTop = PasSDL3.GUI.Types.gvtaTop;
  gvtaCenter = PasSDL3.GUI.Types.gvtaCenter;
  gvtaBottom = PasSDL3.GUI.Types.gvtaBottom;
  goHorizontal = PasSDL3.GUI.Types.goHorizontal;
  goVertical = PasSDL3.GUI.Types.goVertical;
  gcvsNormal = PasSDL3.GUI.Types.gcvsNormal;
  gcvsHovered = PasSDL3.GUI.Types.gcvsHovered;
  gcvsPressed = PasSDL3.GUI.Types.gcvsPressed;
  gcvsFocused = PasSDL3.GUI.Types.gcvsFocused;
  gcvsDisabled = PasSDL3.GUI.Types.gcvsDisabled;
  gcvsChecked = PasSDL3.GUI.Types.gcvsChecked;
  gekNone = PasSDL3.GUI.Types.gekNone;
  gekMouseMove = PasSDL3.GUI.Types.gekMouseMove;
  gekMouseDown = PasSDL3.GUI.Types.gekMouseDown;
  gekMouseUp = PasSDL3.GUI.Types.gekMouseUp;
  gekMouseWheel = PasSDL3.GUI.Types.gekMouseWheel;
  gekMouseEnter = PasSDL3.GUI.Types.gekMouseEnter;
  gekMouseLeave = PasSDL3.GUI.Types.gekMouseLeave;
  gekKeyDown = PasSDL3.GUI.Types.gekKeyDown;
  gekKeyUp = PasSDL3.GUI.Types.gekKeyUp;
  gekTextInput = PasSDL3.GUI.Types.gekTextInput;
  gekFocus = PasSDL3.GUI.Types.gekFocus;
  gekBlur = PasSDL3.GUI.Types.gekBlur;
  gekGamepadButtonDown = PasSDL3.GUI.Types.gekGamepadButtonDown;
  gekGamepadButtonUp = PasSDL3.GUI.Types.gekGamepadButtonUp;
  gekGamepadAxis = PasSDL3.GUI.Types.gekGamepadAxis;
  gekTextEditing = PasSDL3.GUI.Types.gekTextEditing;
  gekCancel = PasSDL3.GUI.Types.gekCancel;
  gekDropBegin = PasSDL3.GUI.Types.gekDropBegin;
  gekDropPosition = PasSDL3.GUI.Types.gekDropPosition;
  gekDropFile = PasSDL3.GUI.Types.gekDropFile;
  gekDropComplete = PasSDL3.GUI.Types.gekDropComplete;
  gmbNone = PasSDL3.GUI.Types.gmbNone;
  gmbLeft = PasSDL3.GUI.Types.gmbLeft;
  gmbMiddle = PasSDL3.GUI.Types.gmbMiddle;
  gmbRight = PasSDL3.GUI.Types.gmbRight;
  gbdKeyboard = PasSDL3.GUI.Controls.Hotkeys.gbdKeyboard;
  gbdMouse = PasSDL3.GUI.Controls.Hotkeys.gbdMouse;
  gbdGamepad = PasSDL3.GUI.Controls.Hotkeys.gbdGamepad;
  gemShift = PasSDL3.GUI.Types.gemShift;
  gemCtrl = PasSDL3.GUI.Types.gemCtrl;
  gemAlt = PasSDL3.GUI.Types.gemAlt;
  gemMeta = PasSDL3.GUI.Types.gemMeta;
  gemPrimary = PasSDL3.GUI.Types.gemPrimary;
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
  glkWorld = PasSDL3.GUI.Context.glkWorld;
  glkHud = PasSDL3.GUI.Context.glkHud;
  glkDialog = PasSDL3.GUI.Context.glkDialog;
  glkPopup = PasSDL3.GUI.Context.glkPopup;
  glkDebug = PasSDL3.GUI.Context.glkDebug;
  gfwRegular = PasSDL3.GUI.Fonts.gfwRegular;
  gfwMedium = PasSDL3.GUI.Fonts.gfwMedium;
  gfwSemiBold = PasSDL3.GUI.Fonts.gfwSemiBold;
  gfwBold = PasSDL3.GUI.Fonts.gfwBold;
  gfsNormal = PasSDL3.GUI.Fonts.gfsNormal;
  gfsItalic = PasSDL3.GUI.Fonts.gfsItalic;
  gtrWindow = PasSDL3.GUI.Theme.gtrWindow;
  gtrPanel = PasSDL3.GUI.Theme.gtrPanel;
  gtrSurface = PasSDL3.GUI.Theme.gtrSurface;
  gtrCard = PasSDL3.GUI.Theme.gtrCard;
  gtrLabel = PasSDL3.GUI.Theme.gtrLabel;
  gtrLinkLabel = PasSDL3.GUI.Theme.gtrLinkLabel;
  gtrMutedLabel = PasSDL3.GUI.Theme.gtrMutedLabel;
  gtrPriceLabel = PasSDL3.GUI.Theme.gtrPriceLabel;
  gtrSuccessLabel = PasSDL3.GUI.Theme.gtrSuccessLabel;
  gtrButton = PasSDL3.GUI.Theme.gtrButton;
  gtrEdit = PasSDL3.GUI.Theme.gtrEdit;
  gtrMemo = PasSDL3.GUI.Theme.gtrMemo;
  gtrListBox = PasSDL3.GUI.Theme.gtrListBox;
  gtrListView = PasSDL3.GUI.Theme.gtrListView;
  gtrHeaderControl = PasSDL3.GUI.Theme.gtrHeaderControl;
  gtrTreeView = PasSDL3.GUI.Theme.gtrTreeView;
  gtrSlider = PasSDL3.GUI.Theme.gtrSlider;
  gtrScrollBar = PasSDL3.GUI.Theme.gtrScrollBar;
  gtrSplitter = PasSDL3.GUI.Theme.gtrSplitter;
  gtrProgressBar = PasSDL3.GUI.Theme.gtrProgressBar;
  gtrSpinEdit = PasSDL3.GUI.Theme.gtrSpinEdit;
  gtrComboBox = PasSDL3.GUI.Theme.gtrComboBox;
  gtrTabControl = PasSDL3.GUI.Theme.gtrTabControl;
  gtrPageControl = PasSDL3.GUI.Theme.gtrPageControl;
  gtrMenuBar = PasSDL3.GUI.Theme.gtrMenuBar;
  gtrPrimaryButton = PasSDL3.GUI.Theme.gtrPrimaryButton;
  gtrQuietButton = PasSDL3.GUI.Theme.gtrQuietButton;

function GuiSortKey(AColumn: Integer; ADirection: TGuiSortDirection = gsdAscending): TGuiSortKey;
function GuiVirtualItem(const AKey, AText: String): TGuiVirtualItem;
function GuiPoint(AX, AY: TGuiFloat): TGuiPoint;
function GuiSize(AWidth, AHeight: TGuiFloat): TGuiSize;
function GuiRect(ALeft, ATop, AWidth, AHeight: TGuiFloat): TGuiRect;
function GuiBox(AValue: TGuiFloat): TGuiBox;
function GuiBoxLTRB(ALeft, ATop, ARight, ABottom: TGuiFloat): TGuiBox;
function GuiColor(ARed, AGreen, ABlue: Byte; AAlpha: Byte = 255): TGuiColor;
function GuiValueBands(AFirst, ASecond, AThird: TGuiFloat; const ABase, ARaised, AWarning, ACritical: TGuiColor): TGuiValueBands;
function GuiMixColor(const AFrom, ATo: TGuiColor; AAmount: TGuiFloat): TGuiColor;
function GuiEmptyBrush: TGuiBrush;
function GuiColorBrush(const AColor: TGuiColor): TGuiBrush;
function GuiTextureBrush(ATexture: TGuiTexture): TGuiBrush;
function GuiEmptyDrawable: TGuiDrawable;
function GuiBrushDrawable(const ABrush: TGuiBrush): TGuiDrawable;
function GuiColorDrawable(const AColor: TGuiColor): TGuiDrawable;
function GuiGradientDrawable(const ATop, ABottom: TGuiColor): TGuiDrawable;
function GuiImageDrawable(ATexture: TGuiTexture; const ASourceRect: TGuiRect): TGuiDrawable;
function GuiNineSliceDrawable(ATexture: TGuiTexture; const ASourceRect: TGuiRect; const ASlice: TGuiBox): TGuiDrawable;
function GuiButtonStyle: TGuiStyle;
procedure GuiUpdateStyleDrawables(var AStyle: TGuiStyle);
function GuiResolveBackgroundColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
function GuiResolveBackgroundDrawable(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiDrawable;
function GuiResolveBorderColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
function GuiResolveTextColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
function GuiInflateRect(const ARect: TGuiRect; const ABox: TGuiBox): TGuiRect;
function GuiRectContains(const ARect: TGuiRect; const APoint: TGuiPoint): Boolean;
function GuiScrollThumbLength(AViewportLength, AContentLength, ATrackLength,
  AMinLength: TGuiFloat): TGuiFloat;
function GuiScrollOffsetFromThumbDelta(ADelta, ATrackLength, AThumbLength,
  AMaxScroll: TGuiFloat): TGuiFloat;
function GuiScrollTrackRect(const ABounds: TGuiRect; AOrientation: TGuiOrientation;
  ASize: TGuiFloat; AStartInset: TGuiFloat = 4;
  AEndInset: TGuiFloat = 4): TGuiRect;
function GuiVerticalScrollThumbRect(const ATrack: TGuiRect;
  AViewport, AContent, AOffset: TGuiFloat): TGuiRect;

implementation

function GuiSortKey(AColumn: Integer; ADirection: TGuiSortDirection): TGuiSortKey;
begin
  Result:=PasSDL3.GUI.Controls.Lists.GuiSortKey(AColumn, ADirection);
end;

function GuiVirtualItem(const AKey, AText: String): TGuiVirtualItem;
begin
  Result:=PasSDL3.GUI.Data.GuiVirtualItem(AKey, AText);
end;

function GuiPoint(AX, AY: TGuiFloat): TGuiPoint;
begin
  Result:=PasSDL3.GUI.Types.GuiPoint(AX, AY);
end;

function GuiSize(AWidth, AHeight: TGuiFloat): TGuiSize;
begin
  Result:=PasSDL3.GUI.Types.GuiSize(AWidth, AHeight);
end;

function GuiRect(ALeft, ATop, AWidth, AHeight: TGuiFloat): TGuiRect;
begin
  Result:=PasSDL3.GUI.Types.GuiRect(ALeft, ATop, AWidth, AHeight);
end;

function GuiBox(AValue: TGuiFloat): TGuiBox;
begin
  Result:=PasSDL3.GUI.Types.GuiBox(AValue);
end;

function GuiBoxLTRB(ALeft, ATop, ARight, ABottom: TGuiFloat): TGuiBox;
begin
  Result:=PasSDL3.GUI.Types.GuiBoxLTRB(ALeft, ATop, ARight, ABottom);
end;

function GuiColor(ARed, AGreen, ABlue: Byte; AAlpha: Byte): TGuiColor;
begin
  Result:=PasSDL3.GUI.Types.GuiColor(ARed, AGreen, ABlue, AAlpha);
end;

function GuiValueBands(AFirst, ASecond, AThird: TGuiFloat; const ABase, ARaised, AWarning, ACritical: TGuiColor): TGuiValueBands;
begin
  Result:=PasSDL3.GUI.Types.GuiValueBands(AFirst, ASecond, AThird, ABase, ARaised, AWarning, ACritical);
end;

function GuiMixColor(const AFrom, ATo: TGuiColor; AAmount: TGuiFloat): TGuiColor;
begin
  Result:=PasSDL3.GUI.Types.GuiMixColor(AFrom, ATo, AAmount);
end;

function GuiEmptyBrush: TGuiBrush;
begin
  Result:=PasSDL3.GUI.Types.GuiEmptyBrush;
end;

function GuiColorBrush(const AColor: TGuiColor): TGuiBrush;
begin
  Result:=PasSDL3.GUI.Types.GuiColorBrush(AColor);
end;

function GuiTextureBrush(ATexture: TGuiTexture): TGuiBrush;
begin
  Result:=PasSDL3.GUI.Types.GuiTextureBrush(ATexture);
end;

function GuiEmptyDrawable: TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiEmptyDrawable;
end;

function GuiBrushDrawable(const ABrush: TGuiBrush): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiBrushDrawable(ABrush);
end;

function GuiColorDrawable(const AColor: TGuiColor): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiColorDrawable(AColor);
end;

function GuiGradientDrawable(const ATop, ABottom: TGuiColor): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiGradientDrawable(ATop, ABottom);
end;

function GuiImageDrawable(ATexture: TGuiTexture; const ASourceRect: TGuiRect): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiImageDrawable(ATexture, ASourceRect);
end;

function GuiNineSliceDrawable(ATexture: TGuiTexture; const ASourceRect: TGuiRect; const ASlice: TGuiBox): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiNineSliceDrawable(ATexture, ASourceRect, ASlice);
end;

function GuiButtonStyle: TGuiStyle;
begin
  Result:=PasSDL3.GUI.Types.GuiButtonStyle;
end;

procedure GuiUpdateStyleDrawables(var AStyle: TGuiStyle);
begin
  PasSDL3.GUI.Types.GuiUpdateStyleDrawables(AStyle);
end;

function GuiResolveBackgroundColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
begin
  Result:=PasSDL3.GUI.Types.GuiResolveBackgroundColor(AStyle, AStates);
end;

function GuiResolveBackgroundDrawable(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiDrawable;
begin
  Result:=PasSDL3.GUI.Types.GuiResolveBackgroundDrawable(AStyle, AStates);
end;

function GuiResolveBorderColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
begin
  Result:=PasSDL3.GUI.Types.GuiResolveBorderColor(AStyle, AStates);
end;

function GuiResolveTextColor(const AStyle: TGuiStyle; const AStates: TGuiControlVisualStates): TGuiColor;
begin
  Result:=PasSDL3.GUI.Types.GuiResolveTextColor(AStyle, AStates);
end;

function GuiInflateRect(const ARect: TGuiRect; const ABox: TGuiBox): TGuiRect;
begin
  Result:=PasSDL3.GUI.Types.GuiInflateRect(ARect, ABox);
end;

function GuiRectContains(const ARect: TGuiRect; const APoint: TGuiPoint): Boolean;
begin
  Result:=PasSDL3.GUI.Types.GuiRectContains(ARect, APoint);
end;

function GuiScrollThumbLength(AViewportLength, AContentLength, ATrackLength,
  AMinLength: TGuiFloat): TGuiFloat;
begin
  Result:=PasSDL3.GUI.Core.GuiScrollThumbLength(
    AViewportLength, AContentLength, ATrackLength, AMinLength);
end;

function GuiScrollOffsetFromThumbDelta(ADelta, ATrackLength, AThumbLength,
  AMaxScroll: TGuiFloat): TGuiFloat;
begin
  Result:=PasSDL3.GUI.Core.GuiScrollOffsetFromThumbDelta(
    ADelta, ATrackLength, AThumbLength, AMaxScroll);
end;

function GuiScrollTrackRect(const ABounds: TGuiRect; AOrientation: TGuiOrientation;
  ASize, AStartInset, AEndInset: TGuiFloat): TGuiRect;
begin
  Result:=PasSDL3.GUI.Core.GuiScrollTrackRect(
    ABounds, AOrientation, ASize, AStartInset, AEndInset);
end;

function GuiVerticalScrollThumbRect(const ATrack: TGuiRect;
  AViewport, AContent, AOffset: TGuiFloat): TGuiRect;
begin
  Result:=PasSDL3.GUI.Core.GuiVerticalScrollThumbRect(
    ATrack, AViewport, AContent, AOffset);
end;

end.
