unit PasSDL3.GUI.Controls.Lists;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Data, PasSDL3.GUI.Selection, PasSDL3.GUI.Columns,
  PasSDL3.GUI.StateStrings,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.CaptionEdit,
  PasSDL3.GUI.Controls.Text;

type
  TGuiCheckBoxState = PasSDL3.GUI.Controls.Buttons.TGuiCheckBoxState;

  TGuiListReorderEvent = procedure(Sender: TGuiControl; AFromIndex, AToIndex: Integer) of object;

  TGuiListBox = class(TGuiCaptionList)
  private type
    PListEventGuard = ^TListEventGuard;
    TListEventGuard = record
    private
      FPrevious: PListEventGuard;
      FAlive: Boolean;
    public
      property Previous: PListEventGuard read FPrevious write FPrevious;
      property Alive: Boolean read FAlive write FAlive;
    end;
  private
    FListEventGuard: PListEventGuard;
    procedure BeginListEvent(var AGuard: TListEventGuard);
    procedure EndListEvent(var AGuard: TListEventGuard);
  private
    FSelectionLink: TGuiSelectionLink;
    FOnItemKey: TGuiItemKeyEvent;
    function GetSelection: TGuiSelection;
    procedure SetSelection(AValue: TGuiSelection);
    function SelectionKey(AIndex: Integer): String;
  private
    FReadItem: TGuiReadItemEvent;
    FVirtualCount: Integer;
    FItems: TStringList;
    FSelectedIndex: Integer;
    FPaintingSelected: Boolean;
    FSeparatorText: String;
    FSelectionRevealPending, FEllipsis: Boolean;
    FItemHeight: TGuiFloat;
    FScrollY, FDragStartY, FDragStartScrollY: TGuiFloat;
    FDraggingScrollBar: Boolean;
    FDragScrollEnabled, FContentPointerDown, FContentDragging: Boolean;
    FContentStartY, FContentStartScrollY: TGuiFloat;
    FReorderEnabled, FShowReorderConnector, FRowDragging, FSuppressRowClick: Boolean;
    FDragRow, FInsertIndex: Integer;
    FRowPoint: TGuiPoint;
    FScrollTime: UInt64;
    FOnReorder: TGuiListReorderEvent;
    procedure PaintItemText(ACanvas: TGuiCanvas; const AText: String; const ARect: TGuiRect);
    function GetItemCount: Integer;
    function GetItemText(AIndex: Integer): String;
    procedure SetReorderEnabled(AValue: Boolean);
    procedure CancelRowDrag;
    procedure UpdateInsertion(const APoint: TGuiPoint);
    procedure ScrollRowDrag;
    procedure DropRow;
    procedure PaintInsertion(ACanvas: TGuiCanvas; const ARect: TGuiRect);
    procedure SetItemHeight(AValue: TGuiFloat);
    procedure SetScrollY(AValue: TGuiFloat);
    function GetMaxScrollY: TGuiFloat;
    function GetScrollBarRect: TGuiRect;
    function GetScrollThumbRect: TGuiRect;
    procedure EnsureSelectionVisible;
    procedure SetSeparatorText(const AValue: String);
    procedure SetSelectedIndex(AValue: Integer);
  protected
    FOnSelect: TGuiNotifyEvent;
    function CaptionIndex: Integer; override;
    function CanEditCaption(AIndex: Integer): Boolean; override;
    procedure RevealCaption(AIndex: Integer); override;
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    function ReadCaption(AIndex: Integer): String; override;
    procedure WriteCaption(AIndex: Integer; const AValue: String); override;
    function SupportsVirtualRows: Boolean; virtual;
    procedure PaintVirtualItem(ACanvas: TGuiCanvas; AIndex: Integer; const AItem: TGuiVirtualItem; const ARect: TGuiRect); virtual;
    function GetContentRect: TGuiRect;
    function HandleItemInput(var AEvent: TGuiEvent): Boolean; virtual;
    function CreateItems: TStringList; virtual;
    procedure ItemsChanged(Sender: TObject); virtual;
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsSelected(AIndex: Integer): Boolean;
    property Selection: TGuiSelection read GetSelection write SetSelection;
    property OnItemKey: TGuiItemKeyEvent read FOnItemKey write FOnItemKey;
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const AText: String): Integer;
    function AddSeparator: Integer;
    function IsSeparator(AIndex: Integer): Boolean;
    property SeparatorText: String read FSeparatorText write SetSeparatorText;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure SetVirtualRows(ACount: Integer; ARead: TGuiReadItemEvent);
    property ItemCount: Integer read GetItemCount;
    property ItemText[AIndex: Integer]: String read GetItemText;
    property Items: TStringList read FItems;
    property Ellipsis: Boolean read FEllipsis write FEllipsis;
    property ItemHeight: TGuiFloat read FItemHeight write SetItemHeight;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property ScrollY: TGuiFloat read FScrollY write SetScrollY;
    property MaxScrollY: TGuiFloat read GetMaxScrollY;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    function SuppressReleaseClick: Boolean; override;
    procedure DetachedFromContext; override;
    function ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
    property ReorderEnabled: Boolean read FReorderEnabled write SetReorderEnabled;
    property ShowReorderConnector: Boolean read FShowReorderConnector write FShowReorderConnector;
    property InsertIndex: Integer read FInsertIndex;
    property OnReorder: TGuiListReorderEvent read FOnReorder write FOnReorder;
    property DragScrollEnabled: Boolean read FDragScrollEnabled write FDragScrollEnabled;
  end;

  TGuiWheelWrapMode = (gwwAuto, gwwEnabled, gwwDisabled);

  TGuiWheelPicker = class(TGuiControl)
  private type
    PWheelEventGuard = ^TWheelEventGuard;
    TWheelEventGuard = record
    private
      FPrevious: PWheelEventGuard;
      FAlive: Boolean;
    public
      property Previous: PWheelEventGuard read FPrevious write FPrevious;
      property Alive: Boolean read FAlive write FAlive;
    end;
  private
    FWheelEventGuard: PWheelEventGuard;
  private
    FAnimating,FFlickEnabled: Boolean;
    FVelocity,FStartVelocity,FStartPosition: Double;
    FDeceleration: TGuiFloat;
    FSampleTime,FMotionStart: UInt64;
    FSettleDuration: Cardinal;
    FMotionRevision: Integer;
    FItems: TStringList;
    FItemIndex,FVisibleItemCount: Integer;
    FWrapMode: TGuiWheelWrapMode;
    FPosition: Double;
    FPointerDown,FDragging: Boolean;
    FDownY,FLastY: TGuiFloat;
    FOnChange: TGuiNotifyEvent;
    procedure ItemsChanged(Sender: TObject);
    procedure SetItemIndex(AValue: Integer);
    procedure SetVisibleItemCount(AValue: Integer);
    procedure SetWrapMode(AValue: TGuiWheelWrapMode);
    procedure SetWrap(AValue: Boolean);
    function GetWrap: Boolean;
    procedure CancelMotion;
    procedure SetPosition(AValue: Double; ASettle: Boolean);
    function RowHeight: TGuiFloat;
    function GetMoving: Boolean;
    procedure SetFlickEnabled(AValue: Boolean);
    procedure SetDeceleration(AValue: TGuiFloat);
    procedure SetSettleDuration(AValue: Cardinal);
    procedure SampleVelocity(ADelta: Double);
    procedure StartMotion;
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure PaintWheelItem(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
      ADisplacement: TGuiFloat); virtual;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const AText: String): Integer;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure UpdateMotion;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    property Items: TStringList read FItems;
    property ItemIndex: Integer read FItemIndex write SetItemIndex;
    property VisibleItemCount: Integer read FVisibleItemCount write SetVisibleItemCount;
    property WrapMode: TGuiWheelWrapMode read FWrapMode write SetWrapMode;
    property Wrap: Boolean read GetWrap write SetWrap;
    property Moving: Boolean read GetMoving;
    property ScrollPosition: Double read FPosition;
    property FlickEnabled: Boolean read FFlickEnabled write SetFlickEnabled;
    property Deceleration: TGuiFloat read FDeceleration write SetDeceleration;
    property SettleDuration: Cardinal read FSettleDuration write SetSettleDuration;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

  TGuiRadioGroup = class(TGuiListBox)
  private
    function GetItemIndex: Integer;
    procedure SetItemIndex(AValue: Integer);
  protected
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    procedure ItemsChanged(Sender: TObject); override;
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    property OnChange: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

  TGuiTreeView = class;

  TGuiTreeNode = class
  private
    FText: String;
    FLevel, FViewIndex: Integer;
    FExpanded: Boolean;
    FOwner: TGuiTreeView;
    procedure SetExpanded(AValue: Boolean);
    procedure SetLevel(AValue: Integer);
  public
    property Text: String read FText write FText;
    property Level: Integer read FLevel write SetLevel;
    property Expanded: Boolean read FExpanded write SetExpanded;
    constructor Create(const AText: String; ALevel: Integer);
  end;

  TGuiTreeView = class(TGuiCaptionList)
  private
    FSelectionLink: TGuiSelectionLink;
    FOnItemKey: TGuiItemKeyEvent;
    function GetSelection: TGuiSelection;
    procedure SetSelection(AValue: TGuiSelection);
    function SelectionKey(AIndex: Integer): String;
  private
    FVisibleNodes: array of Integer;
    FVisibleCount, FVirtualCount: Integer;
    FViewDirty: Boolean;
    FReadItem: TGuiReadItemEvent;
    FExpandItem: TGuiExpandItemEvent;
    FNodes: TList;
    FSelectedIndex: Integer;
    FItemHeight: TGuiFloat;
    FScrollY: TGuiFloat;
    FDraggingScrollBar: Boolean;
    FDragStartY: TGuiFloat;
    FDragStartScrollY: TGuiFloat;
    FOnSelect: TGuiNotifyEvent;
    procedure SetSelectedIndex(AValue: Integer);
    procedure SetScrollY(AValue: TGuiFloat);
    function GetMaxScrollY: TGuiFloat;
    function GetContentRect: TGuiRect;
    function GetScrollBarRect: TGuiRect;
    function GetScrollThumbRect: TGuiRect;
    function ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
    function NodeHasChildren(AIndex: Integer): Boolean;
    procedure BuildView;
    function ItemKey(AIndex: Integer): String;
    function ViewIndex(AIndex: Integer): Integer;
    procedure SelectNode(AIndex: Integer; const AEvent: TGuiEvent);
    procedure ToggleNode(AIndex: Integer; AExpanded: Boolean);
    function VisibleNodeCount: Integer;
    function VisibleIndexToNodeIndex(AVisibleIndex: Integer): Integer;
    function NodeIndexAtPoint(const APoint: TGuiPoint): Integer;
    function GetNode(AIndex: Integer): TGuiTreeNode;
    function GetNodeCount: Integer;
  protected
    function CaptionIndex: Integer; override;
    function CanEditCaption(AIndex: Integer): Boolean; override;
    procedure RevealCaption(AIndex: Integer); override;
    { Room to keep free before each caption, for example for an image. }
    function CaptionIndent(AIndex: Integer): TGuiFloat; virtual;
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    function ReadCaption(AIndex: Integer): String; override;
    procedure WriteCaption(AIndex: Integer; const AValue: String); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsSelected(AIndex: Integer): Boolean;
    property Selection: TGuiSelection read GetSelection write SetSelection;
    property OnItemKey: TGuiItemKeyEvent read FOnItemKey write FOnItemKey;
    procedure SetVirtualRows(ACount: Integer; ARead: TGuiReadItemEvent; AExpand: TGuiExpandItemEvent = nil);
    function ReadItem(AIndex: Integer): TGuiVirtualItem;
    property VisibleCount: Integer read VisibleNodeCount;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    function SuppressReleaseClick: Boolean; override;
    procedure DetachedFromContext; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddNode(const AText: String; ALevel: Integer = 0): TGuiTreeNode;
    procedure ClearNodes;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Nodes[AIndex: Integer]: TGuiTreeNode read GetNode;
    property NodeCount: Integer read GetNodeCount;
    property ItemHeight: TGuiFloat read FItemHeight write FItemHeight;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property ScrollY: TGuiFloat read FScrollY write SetScrollY;
    property MaxScrollY: TGuiFloat read GetMaxScrollY;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

  TGuiHeaderControl = class(TGuiControl)
  private
    FResizingColumn: Integer;
    FResizeStartX, FResizeStartWidth: TGuiFloat;
    FColumnsResizable: Boolean;
    function ResizeColumnAtPoint(const APoint: TGuiPoint): Integer;
    procedure SetColumnWidth(AIndex: Integer; AValue: TGuiFloat);
    function HandleColumnResize(var AEvent: TGuiEvent): Boolean;
  private
    FCaptions: TStringList;
    FColumnWidths: TList;
    FHoveredIndex: Integer;
    function GetColumnCount: Integer;
    function GetColumnCaption(AIndex: Integer): String;
    function GetColumnWidth(AIndex: Integer): TGuiFloat;
    function ColumnIndexAtPoint(const APoint: TGuiPoint): Integer;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddColumn(const ACaption: String; AWidth: TGuiFloat): Integer;
    procedure ClearColumns;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    property ColumnCount: Integer read GetColumnCount;
    property ColumnCaption[AIndex: Integer]: String read GetColumnCaption;
    property ColumnWidth[AIndex: Integer]: TGuiFloat read GetColumnWidth write SetColumnWidth;
    property ColumnsResizable: Boolean read FColumnsResizable write FColumnsResizable;
  end;

  TGuiSortDirection = (gsdAscending, gsdDescending);
  TGuiSortKey = record
  private
    FColumn: Integer;
    FDirection: TGuiSortDirection;
  public
    property Column: Integer read FColumn write FColumn;
    property Direction: TGuiSortDirection read FDirection write FDirection;
  end;
  TGuiSortKeys = array of TGuiSortKey;
  TGuiColumnSortKind = (gcskText, gcskNumber);
  TGuiIndexArray = array of Integer;
  TGuiColumnEvent = procedure(Sender: TGuiControl; AColumn: Integer) of object;
  TGuiCompareRowsEvent = procedure(Sender: TGuiControl;
    ALeft, ARight: TStrings; AColumn: Integer; var AResult: Integer) of object;

  TGuiValidateCellEvent = function(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean of object;

  TGuiListView = class(TGuiControl)
  private
    FLayout: TGuiColumnLayout;
    FEditor: TGuiEdit;
    FEditRow, FEditColumn: Integer;
    FEditable, FInvalid: Boolean;
    FOnValidateCell: TGuiValidateCellEvent;
    FOnCellChange: TGuiNotifyEvent;
    function GetLayout: TGuiColumnLayout;
    procedure LayoutChanged(Sender: TObject);
    procedure SetEditable(AValue: Boolean);
    function GetEditing: Boolean;
    procedure HideEditor(ARestoreFocus: Boolean);
    function FinishEdit(ARestoreFocus: Boolean): Boolean;
    procedure PlaceEditor;
  public
    procedure Arrange(const ABounds: TGuiRect); override;
    function CellRect(ARow, AColumn: Integer): TGuiRect;
    function BeginEdit(ARow, AColumn: Integer): Boolean;
    function CommitEdit: Boolean;
    procedure CancelEdit;
    property Editor: TGuiEdit read FEditor;
    property Editable: Boolean read FEditable write SetEditable;
    property Editing: Boolean read GetEditing;
    property OnValidateCell: TGuiValidateCellEvent read FOnValidateCell write FOnValidateCell;
    property OnCellChange: TGuiNotifyEvent read FOnCellChange write FOnCellChange;
    property ColumnLayout: TGuiColumnLayout read GetLayout;
  private
    FSelectionLink: TGuiSelectionLink;
    FOnItemKey: TGuiItemKeyEvent;
    function GetSelection: TGuiSelection;
    procedure SetSelection(AValue: TGuiSelection);
    function SelectionKey(AIndex: Integer): String;
  private
    FSelectedRows, FColumnSortKinds: TList;
    FSelectionAnchor: TStringList;
    FMultiSelect, FSortOnHeaderClick, FExtendSort: Boolean;
    FSortColumn, FHeaderColumn, FPressedColumn: Integer;
    FSortDirection: TGuiSortDirection;
    FSortKeys: TGuiSortKeys;
    FOnColumnClick: TGuiColumnEvent;
    FOnCompareRows: TGuiCompareRowsEvent;
    procedure ApplySort;
    procedure SetMultiSelect(AValue: Boolean);
    procedure SelectIndex(AIndex: Integer; AExtend, AToggle, AKeep: Boolean);
    procedure EnsureSelectionVisible;
    function GetRowSelected(AIndex: Integer): Boolean;
    procedure SetRowSelected(AIndex: Integer; AValue: Boolean);
    function GetSelectedCount: Integer;
    function GetCellText(ARow, AColumn: Integer): String;
    procedure SetCellText(ARow, AColumn: Integer; const AValue: String);
    function GetColumnSortKind(AColumn: Integer): TGuiColumnSortKind;
    procedure SetColumnSortKind(AColumn: Integer; AValue: TGuiColumnSortKind);
    function HeaderIndexAtPoint(const APoint: TGuiPoint): Integer;
    procedure ActivateColumn(AColumn: Integer; AExtend: Boolean = False);
  private
    FResizingColumn: Integer;
    FResizeStartX, FResizeStartWidth: TGuiFloat;
    FColumnsResizable: Boolean;
    function ResizeColumnAtPoint(const APoint: TGuiPoint): Integer;
    procedure SetColumnWidth(AIndex: Integer; AValue: TGuiFloat);
    function HandleColumnResize(var AEvent: TGuiEvent): Boolean;
  private
    FColumns: TStringList;
    FColumnWidths: TList;
    FRows: TList;
    FSelectedIndex: Integer;
    FRowHeight: TGuiFloat;
    FHeaderHeight: TGuiFloat;
    FScrollY: TGuiFloat;
    FDraggingScrollBar: Boolean;
    FDragStartY: TGuiFloat;
    FDragStartScrollY: TGuiFloat;
    FOnSelect: TGuiNotifyEvent;
    procedure SetSelectedIndex(AValue: Integer);
    procedure SetScrollY(AValue: TGuiFloat);
    function GetMaxScrollY: TGuiFloat;
    function GetColumnCount: Integer;
    function GetRowCount: Integer;
    function GetColumnWidth(AIndex: Integer): TGuiFloat;
    function GetContentRect: TGuiRect;
    function SelectionArea: TGuiSelectionArea;
    function GetRowsRect: TGuiRect;
    function GetScrollBarRect: TGuiRect;
    function GetScrollThumbRect: TGuiRect;
    function ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
    function RowIndexAtPoint(const APoint: TGuiPoint): Integer;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsSelected(AIndex: Integer): Boolean;
    property Selection: TGuiSelection read GetSelection write SetSelection;
    property OnItemKey: TGuiItemKeyEvent read FOnItemKey write FOnItemKey;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    function SuppressReleaseClick: Boolean; override;
    procedure DetachedFromContext; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddColumn(const ACaption: String; AWidth: TGuiFloat): Integer;
    function AddRow(const AValues: array of String): Integer;
    procedure ClearRows;
    procedure ClearColumns;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure SortByColumn(AColumn: Integer; ADirection: TGuiSortDirection = gsdAscending);
    procedure SortByColumns(const AKeys: array of TGuiSortKey);
    function SortKeys: TGuiSortKeys;
    procedure ClearSelection;
    procedure SelectAll;
    function SelectedIndices: TGuiIndexArray;
    property MultiSelect: Boolean read FMultiSelect write SetMultiSelect;
    property RowSelected[AIndex: Integer]: Boolean read GetRowSelected write SetRowSelected;
    property SelectedCount: Integer read GetSelectedCount;
    property CellText[ARow, AColumn: Integer]: String read GetCellText write SetCellText;
    property ColumnSortKind[AColumn: Integer]: TGuiColumnSortKind read GetColumnSortKind write SetColumnSortKind;
    property SortOnHeaderClick: Boolean read FSortOnHeaderClick write FSortOnHeaderClick;
    property SortColumn: Integer read FSortColumn;
    property SortDirection: TGuiSortDirection read FSortDirection;
    property OnColumnClick: TGuiColumnEvent read FOnColumnClick write FOnColumnClick;
    property OnCompareRows: TGuiCompareRowsEvent read FOnCompareRows write FOnCompareRows;
    property ColumnCount: Integer read GetColumnCount;
    property RowCount: Integer read GetRowCount;
    property ColumnWidth[AIndex: Integer]: TGuiFloat read GetColumnWidth write SetColumnWidth;
    property ColumnsResizable: Boolean read FColumnsResizable write FColumnsResizable;
    property RowHeight: TGuiFloat read FRowHeight write FRowHeight;
    property HeaderHeight: TGuiFloat read FHeaderHeight write FHeaderHeight;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property ScrollY: TGuiFloat read FScrollY write SetScrollY;
    property MaxScrollY: TGuiFloat read GetMaxScrollY;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

  TGuiItemTemplate = class(TGuiControl)
  private
    FTitle: String;
    FSubtitle: String;
    FDetailText: String;
    FIcon: TGuiDrawable;
    FShowSwatch: Boolean;
    FSwatchColor: TGuiColor;
    FSelected: Boolean;
  public
    property Title: String read FTitle write FTitle;
    property Subtitle: String read FSubtitle write FSubtitle;
    property DetailText: String read FDetailText write FDetailText;
    property Icon: TGuiDrawable read FIcon write FIcon;
    property ShowSwatch: Boolean read FShowSwatch write FShowSwatch;
    property SwatchColor: TGuiColor read FSwatchColor write FSwatchColor;
    property Selected: Boolean read FSelected write FSelected;
    constructor Create; override;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiItemCheckEvent = procedure(Sender: TGuiControl;
    AIndex: Integer) of object;

  TGuiCheckListBox = class(TGuiListBox)
  private
    FAllowGrayed: Boolean;
    FPendingItem,FItemRevision: Integer;
    FOnCheck: TGuiItemCheckEvent;
    function GetState(AIndex: Integer): TGuiCheckBoxState;
    procedure SetState(AIndex: Integer; AValue: TGuiCheckBoxState);
    function GetChecked(AIndex: Integer): Boolean;
    procedure SetChecked(AIndex: Integer; AValue: Boolean);
    function GetItemEnabled(AIndex: Integer): Boolean;
    procedure SetItemEnabled(AIndex: Integer; AValue: Boolean);
  protected
    function CanEditCaption(AIndex: Integer): Boolean; override;
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    function CreateItems: TStringList; override;
    procedure ItemsChanged(Sender: TObject); override;
    function IndicatorSize: TGuiSize; virtual;
    procedure PaintCheckIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect;
      AState: TGuiCheckBoxState; AEnabled: Boolean); virtual;
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
    function NextCheckState(AIndex: Integer): TGuiCheckBoxState; virtual;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure ToggleCheck(AIndex: Integer);
    property Checked[Index: Integer]: Boolean read GetChecked write SetChecked;
    property State[Index: Integer]: TGuiCheckBoxState read GetState write SetState;
    property ItemEnabled[Index: Integer]: Boolean read GetItemEnabled write SetItemEnabled;
    property AllowGrayed: Boolean read FAllowGrayed write FAllowGrayed;
    property OnCheck: TGuiItemCheckEvent read FOnCheck write FOnCheck;
  end;

  TGuiSwitchListBox = class(TGuiCheckListBox)
  private
    FSwitchItem,FPaintItem: Integer;
    FSwitchDragging: Boolean;
    FSwitchStartX,FSwitchStartPosition,FSwitchPosition: TGuiFloat;
    function GetThumbPosition(AIndex: Integer): TGuiFloat;
    function ItemTrackRect(AIndex: Integer): TGuiRect;
  protected
    procedure ItemsChanged(Sender: TObject); override;
    function IndicatorSize: TGuiSize; override;
    function NextCheckState(AIndex: Integer): TGuiCheckBoxState; override;
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
    procedure PaintCheckIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect;
      AState: TGuiCheckBoxState; AEnabled: Boolean); override;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property ThumbPosition[Index: Integer]: TGuiFloat read GetThumbPosition;
  end;

  TGuiComboCell = record
  private
    FIcon: TGuiDrawable;
    FIconSize: TGuiSize;
    FIconAlignment: TGuiHorizontalTextAlign;
    FIconSpacing: TGuiFloat;
    FIconColor, FTextColor: TGuiColor;
    FIconOnly, FCompact: Boolean;
  public
    property Icon: TGuiDrawable read FIcon write FIcon;
    property IconSize: TGuiSize read FIconSize write FIconSize;
    property IconAlignment: TGuiHorizontalTextAlign read FIconAlignment write FIconAlignment;
    property IconSpacing: TGuiFloat read FIconSpacing write FIconSpacing;
    property IconColor: TGuiColor read FIconColor write FIconColor;
    property TextColor: TGuiColor read FTextColor write FTextColor;
    property IconOnly: Boolean read FIconOnly write FIconOnly;
    property Compact: Boolean read FCompact;
  end;

  TGuiComboCellEvent = procedure(Sender: TGuiControl; ARow, AColumn: Integer; var ACell: TGuiComboCell) of object;

  TGuiComboBox = class(TGuiEdit)
  private type
    TColumn = record
      FWidth: TGuiFloat;
      FAlignment: TGuiHorizontalTextAlign;
    end;
    PNotifyGuard = ^TNotifyGuard;
    TNotifyGuard = record
    private
      FPrevious: PNotifyGuard;
      FAlive: Boolean;
    public
      property Previous: PNotifyGuard read FPrevious write FPrevious;
      property Alive: Boolean read FAlive write FAlive;
    end;
  private
    FColumns: array of TColumn;
    FColumnSeparator: String;
    FOnGetCell: TGuiComboCellEvent;
    FShowSelectedIcon: Boolean;
    function GetCell(ARow, AColumn: Integer; const AColor: TGuiColor; ACompact: Boolean): TGuiComboCell;
    function EditContent(ACanvas: TGuiCanvas): TGuiRect;
    procedure PaintCell(ACanvas: TGuiCanvas; ARow, AColumn: Integer; const R: TGuiRect; const AColor: TGuiColor; ACompact: Boolean);
    procedure SetColumnSeparator(const AValue: String);
    function GetColumnCount: Integer;
    function GetCellText(ARow, AColumn: Integer): String;
    procedure PaintComboRow(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect; const AColor: TGuiColor);
  private
    FNotifyGuard: PNotifyGuard;
    FSelectionRevision: UInt64;
    FKeyboardHighlight: Boolean;
    FOnAccept: TGuiNotifyEvent;
    FSyncingText,FEditing,FEditingPointer: Boolean;
    FAutoComplete,FSearchCaseSensitive: Boolean;
    FTypeAhead,FSearchComposing: Boolean;
    FSearchPrefix: String;
    FSearchStamp: UInt64;
    FTypeAheadTimeout: Cardinal;
    procedure SetTypeAhead(AValue: Boolean);
    procedure SetTypeAheadTimeout(AValue: Cardinal);
    function TryCompleteText: Boolean;
    function GetEditable: Boolean;
    procedure SetEditable(AValue: Boolean);
    procedure SyncSelectionText;
    procedure MoveHighlight(AIndex: Integer);
    procedure AcceptItem(AIndex: Integer; const ACustomText: String = '');
    procedure EnsureItemVisible(AIndex: Integer);
  private
    FDropDownCount,FPopupRowCount: Integer;
    FDropDownWidth: TGuiFloat;
    FActionCaption: String;
    FSeparatorPressed: Boolean;
    FOnAction: TGuiNotifyEvent;
    FPopupLayout: TGuiRect;
    FHasPopupLayout: Boolean;
    function ActionHeight: TGuiFloat;
    function ActionRect(const APopup: TGuiRect): TGuiRect;
    function RowsRect: TGuiRect;
    function LastPopupIndex: Integer;
    function GetHighlightedIndex: Integer;
    procedure SetDropDownWidth(AValue: TGuiFloat);
    procedure SetActionCaption(const AValue: String);
    procedure SetDropDownCount(AValue: Integer);
    function GetVisibleItemCount: Integer;
    procedure NormalizePopupScroll;
  private
    FSyncingItems: Boolean;
    FItemsCount,FItemsRevision: Integer;
    FSelectionText: String;
    procedure ItemsChanged(Sender: TObject);
    procedure ApplySelection(AIndex: Integer; AIdentityChanged: Boolean;
      const ACustomText: String = ''; APreserveEdit: Boolean = False);
    procedure EnsureSelectionVisible;
    procedure SetDroppedDown(AValue: Boolean);
    procedure SetItemHeight(AValue: TGuiFloat);
  private
    FDraggingPopupBar: Boolean;
    FPopupDragY: TGuiFloat;
    FPopupDragFirst: Integer;
    FFirstVisible: Integer;
    FItems: TStringList;
    FSelectedIndex: Integer;
    FDroppedDown: Boolean;
    FHoveredIndex: Integer;
    FItemHeight: TGuiFloat;
    FOnSelect: TGuiNotifyEvent;
    FSeparatorText: String;
    procedure SetSeparatorText(const AValue: String);
    procedure SetSelectedIndex(AValue: Integer);
    function PopupHighlight: Integer;
    function ArrowWidth: TGuiFloat;
    function PopupTrackRect: TGuiRect;
    function PopupThumbRect: TGuiRect;
    function HandlePopupScroll(var AEvent: TGuiEvent): Boolean;
    function DropDownRect: TGuiRect;
    function ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
  protected
    procedure PaintComboContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
      const AColor: TGuiColor; ACompact: Boolean); virtual;
    procedure DoChange; override;
    function TextRect: TGuiRect; override;
    procedure ClosePopup; override;
    procedure DoTextInserted; override;
    function SearchTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const AText: String): Integer;
    function AddColumn(AWidth: TGuiFloat = 0; AAlignment: TGuiHorizontalTextAlign = ghtaLeft): Integer;
    procedure ClearColumns;
    function AddRow(const AValues: array of String): Integer;
    property ColumnCount: Integer read GetColumnCount;
    property ColumnSeparator: String read FColumnSeparator write SetColumnSeparator;
    property OnGetCell: TGuiComboCellEvent read FOnGetCell write FOnGetCell;
    property ShowSelectedIcon: Boolean read FShowSelectedIcon write FShowSelectedIcon;
    property CellText[ARow, AColumn: Integer]: String read GetCellText;
    function AddSeparator: Integer;
    function IsSeparator(AIndex: Integer): Boolean;
    property SeparatorText: String read FSeparatorText write SetSeparatorText;
    procedure AcceptSelection;
    procedure AcceptText;
    procedure CancelEdit;
    function FindText(const AText: String): Integer;
    function FindPrefix(const AText: String; AStartIndex: Integer = 0): Integer; virtual;
    function CompleteText: Boolean;
    procedure Search(const AText: String);
    procedure ClearSearch;
    function TextInputRect(ACanvas: TGuiCanvas): TGuiRect; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function WantsTextInput: Boolean; override;
    function PopupOpen: Boolean; override;
    function OpenDefaultPopup(const APoint: TGuiPoint): Boolean; override;
    function SuppressReleaseClick: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    property Items: TStringList read FItems;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property DroppedDown: Boolean read FDroppedDown write SetDroppedDown;
    property ItemHeight: TGuiFloat read FItemHeight write SetItemHeight;
    property DropDownCount: Integer read FDropDownCount write SetDropDownCount;
    property VisibleItemCount: Integer read GetVisibleItemCount;
    property FirstVisibleIndex: Integer read FFirstVisible;
    property PopupBounds: TGuiRect read DropDownRect;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property HighlightedIndex: Integer read GetHighlightedIndex;
    property DropDownWidth: TGuiFloat read FDropDownWidth write SetDropDownWidth;
    property ActionCaption: String read FActionCaption write SetActionCaption;
    property OnAction: TGuiNotifyEvent read FOnAction write FOnAction;
    property OnAccept: TGuiNotifyEvent read FOnAccept write FOnAccept;
    property Editable: Boolean read GetEditable write SetEditable;
    property Editing: Boolean read FEditing;
    property AutoComplete: Boolean read FAutoComplete write FAutoComplete;
    property SearchCaseSensitive: Boolean read FSearchCaseSensitive write FSearchCaseSensitive;
    property TypeAhead: Boolean read FTypeAhead write SetTypeAhead;
    property TypeAheadTimeout: Cardinal read FTypeAheadTimeout write SetTypeAheadTimeout;
    property SearchPrefix: String read FSearchPrefix;
  end;

  TGuiImageComboDetails = record
  private
    FThumbnail: TGuiDrawable;
    FSubtitle, FBadgeText: String;
    FBadgeColor: TGuiColor;
  public
    property Thumbnail: TGuiDrawable read FThumbnail write FThumbnail;
    property Subtitle: String read FSubtitle write FSubtitle;
    property BadgeText: String read FBadgeText write FBadgeText;
    property BadgeColor: TGuiColor read FBadgeColor write FBadgeColor;
  end;

  TGuiImageComboDetailsEvent = procedure(Sender: TGuiControl; AIndex: Integer;
    var ADetails: TGuiImageComboDetails) of object;

  TGuiImageComboBox = class(TGuiComboBox)
  private
    FDetailFontName: String;
    FOnGetItemDetails: TGuiImageComboDetailsEvent;
  protected
    procedure PaintComboContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
      const AColor: TGuiColor; ACompact: Boolean); override;
  public
    constructor Create; override;
    property DetailFontName: String read FDetailFontName write FDetailFontName;
    property OnGetItemDetails: TGuiImageComboDetailsEvent read FOnGetItemDetails write FOnGetItemDetails;
  end;

const
  gcbUnchecked = PasSDL3.GUI.Controls.Buttons.gcbUnchecked;
  gcbChecked = PasSDL3.GUI.Controls.Buttons.gcbChecked;
  gcbGrayed = PasSDL3.GUI.Controls.Buttons.gcbGrayed;

function GuiSortKey(AColumn: Integer; ADirection: TGuiSortDirection = gsdAscending): TGuiSortKey;
function GuiSortIndex(const AKeys: TGuiSortKeys; AColumn: Integer): Integer;
function GuiSortClick(const AKeys: TGuiSortKeys; AColumn: Integer; AExtend: Boolean): TGuiSortKeys;
function GuiCheckedSort(const AKeys: array of TGuiSortKey; ACount: Integer): TGuiSortKeys;

implementation

uses PasSDL3.GUI.Controls.Images, PasSDL3.GUI.Classic;

function GuiSortKey(AColumn: Integer; ADirection: TGuiSortDirection): TGuiSortKey;
begin
  Result.Column:=AColumn;
  Result.Direction:=ADirection;
end;

function GuiSortIndex(const AKeys: TGuiSortKeys; AColumn: Integer): Integer;
begin
  for Result:=0 to High(AKeys) do
    if AKeys[Result].Column = AColumn then Exit;
  Result:=-1;
end;

function GuiSortClick(const AKeys: TGuiSortKeys; AColumn: Integer; AExtend: Boolean): TGuiSortKeys;
var I: Integer;
    Order: TGuiSortDirection;
begin
  I:=GuiSortIndex(AKeys, AColumn);
  Order:=gsdAscending;
  if (I >= 0) AND (AKeys[I].Direction = gsdAscending) then Order:=gsdDescending;
  Result:=nil;
  if AExtend then Result:=Copy(AKeys, 0, Length(AKeys)) else I:=-1;
  if I < 0 then
  begin
    I:=Length(Result);
    SetLength(Result, I + 1);
  end;
  Result[I]:=GuiSortKey(AColumn, Order);
end;

function GuiCheckedSort(const AKeys: array of TGuiSortKey; ACount: Integer): TGuiSortKeys;
var I, J: Integer;
begin
  Result:=nil;
  SetLength(Result, Length(AKeys));
  for I:=0 to High(AKeys) do
  begin
    if (AKeys[I].Column < 0) OR (AKeys[I].Column >= ACount) then raise ERangeError.Create('Invalid sort column');
    for J:=0 to I - 1 do
      if AKeys[J].Column = AKeys[I].Column then raise EArgumentException.Create('Duplicate sort column');
    Result[I]:=AKeys[I];
  end;
end;

function TGuiListBox.CaptionIndex: Integer;
begin
  Result:=SelectedIndex;
end;

function TGuiListBox.CanEditCaption(AIndex: Integer): Boolean;
begin
  Result:=NOT Assigned(FReadItem) AND NOT Items.Sorted AND (AIndex >= 0) AND (AIndex < Items.Count) AND NOT IsSeparator(AIndex);
end;

procedure TGuiListBox.RevealCaption(AIndex: Integer);
begin
  SelectedIndex:=AIndex;
end;

function TGuiListBox.CaptionBounds(AIndex: Integer): TGuiRect;
var View: TGuiRect;
begin
  View:=GetContentRect;
  Result:=RowEditorBounds(View, View.Top + AIndex * ItemHeight - ScrollY, ItemHeight);
end;

function TGuiListBox.ReadCaption(AIndex: Integer): String;
begin
  Result:=Items[AIndex];
end;

procedure TGuiListBox.WriteCaption(AIndex: Integer; const AValue: String);
begin
  if Assigned(Selection) AND NOT Assigned(FOnItemKey) then Selection.RenameKey(Items[AIndex], AValue);
  Items[AIndex]:=AValue;
end;

function TGuiListBox.GetSelection: TGuiSelection;
begin
  Result:=FSelectionLink.Model;
end;

procedure TGuiListBox.SetSelection(AValue: TGuiSelection);
begin
  FSelectionLink.Model:=AValue;
end;

function TGuiListBox.SelectionKey(AIndex: Integer): String;
begin
  if IsSeparator(AIndex) then Exit('');
  if Assigned(FOnItemKey) then Result:=FOnItemKey(Self, AIndex)
  else if Assigned(FReadItem) then Result:=FReadItem(Self, AIndex).Key
  else Result:=FItems[AIndex];
end;

function TGuiListBox.GetItemCount: Integer;
begin
  if Assigned(FReadItem) then Result:=FVirtualCount else Result:=FItems.Count;
end;

function TGuiListBox.GetItemText(AIndex: Integer): String;
begin
  if Assigned(FReadItem) then Result:=FReadItem(Self, AIndex).Text else Result:=FItems[AIndex];
end;

function TGuiListBox.SupportsVirtualRows: Boolean;
begin
  Result:=ClassType = TGuiListBox;
end;

procedure TGuiListBox.PaintVirtualItem(ACanvas: TGuiCanvas; AIndex: Integer; const AItem: TGuiVirtualItem; const ARect: TGuiRect);
begin
  PaintItemText(ACanvas, AItem.Text, ARect);
end;

procedure TGuiListBox.SetVirtualRows(ACount: Integer; ARead: TGuiReadItemEvent);
begin
  if (ACount < 0) OR ((ACount > 0) AND NOT Assigned(ARead)) then
    raise EArgumentException.Create('A virtual list requires a nonnegative count and a reader');
  if Assigned(ARead) AND NOT SupportsVirtualRows then
    raise EArgumentException.Create('Virtual rows require a plain list box');
  FSelectionLink.Cancel;
  FReadItem:=ARead;
  FVirtualCount:=ACount;
  ItemsChanged(Self);
end;

function TGuiListBox.IsSelected(AIndex: Integer): Boolean;
begin
  Result:=(AIndex >= 0) AND (AIndex < ItemCount) AND NOT IsSeparator(AIndex) AND FSelectionLink.Selected(AIndex, AIndex = FSelectedIndex);
end;

constructor TGuiListBox.Create;
begin
  inherited Create;
  OverlayScrollBars:=True;
  FSelectionLink:=TGuiSelectionLink.Create(SelectionKey);
  CancelRowDrag;
  FItems:=CreateItems;
  FItems.OnChange:=ItemsChanged;
  FSelectedIndex:=-1;
  FItemHeight:=30;
  CanFocus:=True;
  TabStop:=True;
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
  TextColor:=GuiColor(232, 238, 247);
  Padding:=GuiBox(4);
end;

function TGuiListBox.CreateItems: TStringList;
begin
  Result:=TStringList.Create;
end;

destructor TGuiListBox.Destroy;
var Guard: PListEventGuard;
begin
  Guard:=FListEventGuard;
  while Assigned(Guard) do
  begin
    Guard^.Alive:=False;
    Guard:=Guard^.Previous;
  end;
  FItems.Free;
  FreeAndNil(FSelectionLink);
  inherited Destroy;
end;

procedure TGuiListBox.BeginListEvent(var AGuard: TListEventGuard);
begin
  AGuard.Previous:=FListEventGuard;
  AGuard.Alive:=True;
  FListEventGuard:=@AGuard;
end;

procedure TGuiListBox.EndListEvent(var AGuard: TListEventGuard);
begin
  FListEventGuard:=AGuard.Previous;
end;

function TGuiListBox.IsSeparator(AIndex: Integer): Boolean;
begin
  Result:=(FSeparatorText <> '') AND (AIndex >= 0) AND (AIndex < ItemCount) AND (ItemText[AIndex] = FSeparatorText);
end;

procedure TGuiListBox.SetSeparatorText(const AValue: String);
begin
  if FSeparatorText = AValue then Exit;
  FSeparatorText:=AValue;
  ItemsChanged(Self);
end;

function TGuiListBox.AddSeparator: Integer;
begin
  if FSeparatorText = '' then FSeparatorText:=#31;
  Result:=FItems.Add(FSeparatorText);
end;

function TGuiListBox.AddItem(const AText: String): Integer;
begin
  Result:=FItems.Add(AText);

  if FSelectedIndex < 0 then
    FSelectedIndex:=GuiSelectableIndex(0, ItemCount - 1, 1, IsSeparator);

  InvalidateLayout;
end;

procedure TGuiListBox.SetSelectedIndex(AValue: Integer);
begin
  if AValue < -1 then
    AValue:=-1;

  if AValue >= ItemCount then
    AValue:=ItemCount - 1;

  if IsSeparator(AValue) then Exit;
  if FSelectedIndex = AValue then
  begin
    EnsureSelectionVisible;
    Exit;
  end;

  CancelEdit;
  FSelectedIndex:=AValue;
  EnsureSelectionVisible;

  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

procedure TGuiListBox.SetItemHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then
    raise EArgumentException.Create('List item height must be finite');
  AValue:=Max(1,AValue);
  if FItemHeight=AValue then Exit;
  FItemHeight:=AValue;
  CancelRowDrag;
  FDraggingScrollBar:=False;
  FContentPointerDown:=False;
  FContentDragging:=False;
  EnsureSelectionVisible;
  InvalidateLayout;
end;

procedure TGuiListBox.ItemsChanged(Sender: TObject);
begin
  CancelEdit;
  FSelectionLink.Cancel;
  CancelRowDrag;
  if FSelectedIndex >= ItemCount then FSelectedIndex:=ItemCount - 1;
  if IsSeparator(FSelectedIndex) then FSelectedIndex:=GuiSelectableIndex(FSelectedIndex, ItemCount - 1, 1, IsSeparator);
  SetScrollY(FScrollY);
  InvalidateLayout;
end;

function TGuiListBox.GetMaxScrollY: TGuiFloat;
begin
  Result:=Max(0, ItemCount * Max(1, FItemHeight) - GuiInflateRect(AbsoluteBounds, Padding).Height);
end;

procedure TGuiListBox.SetScrollY(AValue: TGuiFloat);
begin
  FScrollY:=EnsureRange(AValue, 0, MaxScrollY);
  PlaceEditor;
end;

function TGuiListBox.GetContentRect: TGuiRect;
begin
  Result:=ScrollContentRect(MaxScrollY > 0, True);
end;

function TGuiListBox.GetScrollBarRect: TGuiRect;
begin
  Result:=VerticalScrollTrack(AbsoluteBounds);
end;

function TGuiListBox.GetScrollThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(GetScrollBarRect, Style.ClassicEdges), GetContentRect.Height,
    ItemCount * Max(1, FItemHeight), FScrollY);
end;

procedure TGuiListBox.EnsureSelectionVisible;
var Top, Height, ViewHeight: TGuiFloat;
begin
  SetScrollY(FScrollY);
  ViewHeight:=GetContentRect.Height;
  { Before layout, aligning the row bottom to a zero-height view scrolls past the selection. }
  FSelectionRevealPending:=(FSelectedIndex >= 0) AND (ViewHeight <= 0);
  if (FSelectedIndex < 0) OR FSelectionRevealPending then Exit;
  Height:=Max(1, FItemHeight);
  Top:=FSelectedIndex * Height;
  if (Top < FScrollY) OR (ViewHeight < Height) then SetScrollY(Top)
  else if Top + Height > FScrollY + ViewHeight then SetScrollY(Top + Height - ViewHeight);
end;

procedure TGuiListBox.Arrange(const ABounds: TGuiRect);
begin
  inherited;
  if FSelectionRevealPending then EnsureSelectionVisible;
end;

function TGuiListBox.ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
begin
  Result:=-1;
  if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint) then Exit;
  Rect:=FullWidthRowRect(GetContentRect, MaxScrollY > 0);

  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  Result:=Trunc((APoint.Y - Rect.Top + FScrollY) / Max(1, FItemHeight));

  if (Result < 0) OR (Result >= ItemCount) OR IsSeparator(Result) then Result:=-1;
end;

procedure TGuiListBox.CancelRowDrag;
begin
  FDragRow:=-1;
  FInsertIndex:=-1;
  FRowDragging:=False;
end;

procedure TGuiListBox.SetReorderEnabled(AValue: Boolean);
begin
  if FReorderEnabled = AValue then Exit;
  CancelRowDrag;
  FReorderEnabled:=AValue;
end;

procedure TGuiListBox.DetachedFromContext;
begin
  if Assigned(FSelectionLink) then FSelectionLink.Cancel;
  CancelRowDrag;
  inherited;
end;

function TGuiListBox.SuppressReleaseClick: Boolean;
begin
  Result:=FSelectionLink.Suppress OR FSuppressRowClick OR inherited SuppressReleaseClick;
end;

procedure TGuiListBox.UpdateInsertion(const APoint: TGuiPoint);
var Rect: TGuiRect;
begin
  FRowPoint:=APoint;
  Rect:=GetContentRect;
  if GuiRectContains(AbsoluteBounds, APoint) AND
    NOT ((MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint)) then
    FInsertIndex:=EnsureRange(Floor((APoint.Y - Rect.Top + FScrollY) / FItemHeight + 0.5), 0, Items.Count)
  else FInsertIndex:=-1;
end;

procedure TGuiListBox.UpdateInteraction(AStage: TGuiInteractionStage);
begin
  inherited;
  if (AStage = gisMotion) AND FSelectionLink.Dragging then
    FSelectionLink.Tick(GuiSelectionRows(GetContentRect, FItemHeight, FScrollY, ItemCount), FScrollY, MaxScrollY);
  if (AStage = gisMotion) AND FRowDragging then ScrollRowDrag;
end;

procedure TGuiListBox.ScrollRowDrag;
var Rect: TGuiRect;
    NowTime: UInt64;
    Edge, Speed: TGuiFloat;
begin
  NowTime:=TThread.GetTickCount64;
  Rect:=GetContentRect;
  Edge:=Min(22, Rect.Height / 3);
  if (FInsertIndex >= 0) AND (Edge > 0) then
  begin
    Speed:=EnsureRange((FRowPoint.Y - Rect.Top - Rect.Height + Edge) / Edge, 0, 1) -
      EnsureRange((Rect.Top + Edge - FRowPoint.Y) / Edge, 0, 1);
    SetScrollY(FScrollY + Speed * FItemHeight * 10 * Min(100, Int64(NowTime - FScrollTime)) / 1000);
  end;
  FScrollTime:=NowTime;
  UpdateInsertion(FRowPoint);
end;

procedure TGuiListBox.DropRow;
var SourceIndex, DestIndex: Integer;
begin
  SourceIndex:=FDragRow;
  DestIndex:=FInsertIndex;
  CancelRowDrag;
  if (SourceIndex < 0) OR (DestIndex < 0) OR Items.Sorted then Exit;
  if DestIndex > SourceIndex then Dec(DestIndex);
  if DestIndex = SourceIndex then Exit;
  if FSelectedIndex = SourceIndex then FSelectedIndex:=DestIndex
  else if (SourceIndex < FSelectedIndex) AND (FSelectedIndex <= DestIndex) then Dec(FSelectedIndex)
  else if (DestIndex <= FSelectedIndex) AND (FSelectedIndex < SourceIndex) then Inc(FSelectedIndex);
  Items.Move(SourceIndex, DestIndex);
  if Assigned(FOnReorder) then FOnReorder(Self, SourceIndex, DestIndex);
end;

procedure TGuiListBox.PaintInsertion(ACanvas: TGuiCanvas; const ARect: TGuiRect);
const
  CONNECTOR_OFFSET = 15;
var
  Y, SourceY, RightX, LineEnd, Tip: TGuiFloat;
  Clip, Row: TGuiRect;
  Color: TGuiColor;
begin
  if (FInsertIndex < 0) OR (ARect.Height < 2) OR (ARect.Width < 12) then Exit;
  if (FInsertIndex = FDragRow) OR (FInsertIndex = FDragRow + 1) then Exit;
  Y:=ARect.Top + FInsertIndex * FItemHeight - FScrollY;
  if (Y < ARect.Top - 1) OR (Y > ARect.Top + ARect.Height + 1) then Exit;

  Y:=Floor(EnsureRange(Y, ARect.Top + 1, ARect.Top + ARect.Height - 1));
  Color:=Style.CheckedBorderColor;
  Clip:=FullWidthRowRect(ARect, MaxScrollY > 0);
  LineEnd:=ARect.Left + ARect.Width;
  if FShowReorderConnector then
  begin
    LineEnd:=Floor(AbsoluteBounds.Left + AbsoluteBounds.Width + CONNECTOR_OFFSET);
    Clip.Width:=LineEnd + 1 - Clip.Left;
  end;
  ACanvas.PushClipRect(Clip);
  try
    if FShowReorderConnector then
    begin
      Row:=FullWidthRowRect(GuiRect(0, Floor(ARect.Top + FDragRow * FItemHeight - FScrollY), 0, FItemHeight));
      ACanvas.DrawBorder(Row, 1, Color);
      SourceY:=Floor(Row.Top + Row.Height / 2);
      RightX:=Row.Left + Row.Width - 1;
      ACanvas.FillRect(GuiRect(RightX, SourceY, LineEnd - RightX, 1), Color);
      ACanvas.FillRect(GuiRect(LineEnd, Min(SourceY, Y), 1, Abs(SourceY - Y) + 1), Color);
    end;
    ACanvas.FillRect(GuiRect(ARect.Left, Y, LineEnd - ARect.Left, 1), Color);
    Tip:=Min(5, ARect.Height / 2);
    ACanvas.FillConvexPolygon([GuiPoint(ARect.Left, Y - Tip), GuiPoint(ARect.Left + 4, Y - Tip), GuiPoint(ARect.Left + 9, Y),
      GuiPoint(ARect.Left + 4, Y + Tip), GuiPoint(ARect.Left, Y + Tip)], Color);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiListBox.PaintSelf(ACanvas: TGuiCanvas);
var
  I, First, Last, HighlightedRow: Integer;
  Rect, ItemRect: TGuiRect;
  Height: TGuiFloat;
  Item: TGuiVirtualItem;
  Selected: Boolean;
begin
  SetScrollY(FScrollY);
  inherited PaintSelf(ACanvas);
  Rect:=GetContentRect;
  Height:=Max(1, FItemHeight);
  HighlightedRow:=FSelectedIndex;
  if FShowReorderConnector AND FRowDragging AND (FInsertIndex >= 0) then HighlightedRow:=FDragRow;
  First:=Max(0, Floor(FScrollY / Height));
  Last:=Min(ItemCount - 1, Ceil((FScrollY + Rect.Height) / Height) - 1);
  ACanvas.PushClipRect(FullWidthRowRect(Rect, MaxScrollY > 0));
  try
    for I:=First to Last do
    begin
      ItemRect:=GuiRect(Rect.Left, Rect.Top + I * Height - FScrollY, Rect.Width, Height);
      if IsSeparator(I) then
      begin
        PaintItemSeparator(ACanvas, ItemRect);
        Continue;
      end;
      if Assigned(FReadItem) then Item:=FReadItem(Self, I);
      if Assigned(FReadItem) AND Assigned(Selection) AND NOT Assigned(FOnItemKey) then
        Selected:=Selection.Contains(Item.Key)
      else Selected:=FSelectionLink.Selected(I, I = HighlightedRow);
      FPaintingSelected:=Selected;
      if NOT (Style.ClassicEdges AND (Self IS TGuiRadioGroup)) then
        PaintItemBackground(ACanvas, FullWidthRowRect(ItemRect), Selected);
      ACanvas.PushClipRect(Rect);
      try
        if Assigned(FReadItem) then PaintVirtualItem(ACanvas, I, Item, ItemRect)
        else PaintItemContent(ACanvas, I, ItemRect);
        if Style.ClassicEdges AND Selected AND (I = FSelectedIndex) AND Focused AND FocusVisible AND
          (Style.FocusWidth > 0) AND NOT (Self IS TGuiRadioGroup) then
          GuiClassicFocus(ACanvas, ItemRect, GuiColor(255, 255, 255));
      finally
        ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
  if MaxScrollY > 0 then
    PaintScrollBar(ACanvas, GetScrollBarRect, GetScrollThumbRect, goVertical, FDraggingScrollBar, OverlayScrollBars);
  FSelectionLink.Paint(ACanvas, Rect, FScrollY, Style.CheckedBorderColor);
  if FRowDragging then PaintInsertion(ACanvas, Rect);
  if Focused AND FocusVisible AND (NOT Style.ClassicEdges OR (FSelectedIndex < 0)) then
    GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

procedure TGuiListBox.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
begin
  if NOT IsEditingItem(AIndex) then PaintItemText(ACanvas, ItemText[AIndex], ARect);
end;

procedure TGuiListBox.PaintItemText(ACanvas: TGuiCanvas; const AText: String; const ARect: TGuiRect);
var
  States: TGuiControlVisualStates;
  R: TGuiRect;
  Text: String;
begin
  States:=[gcvsNormal];
  if NOT Enabled then Include(States, gcvsDisabled);
  R:=GuiInflateRect(ARect, GuiBoxLTRB(8, 2, 8, 2));
  Text:=AText;
  if FEllipsis then Text:=ACanvas.FitCaption(Text, R.Width);
  if Style.ClassicEdges AND FPaintingSelected then
  begin
    ACanvas.FillRect(ARect, Style.FocusedBorderColor);
    DrawControlText(ACanvas, Text, R, GuiColor(255, 255, 255), ghtaLeft, gvtaCenter);
  end else
    DrawControlText(ACanvas, Text, R, GuiResolveTextColor(Style, States), ghtaLeft, gvtaCenter);
end;

function TGuiRadioGroup.CaptionBounds(AIndex: Integer): TGuiRect;
begin
  Result:=inherited CaptionBounds(AIndex);
  if Style.ClassicEdges then Result:=GuiInflateRect(Result, GuiBoxLTRB(17, 0, 0, 0))
  else Result:=GuiInflateRect(Result, GuiBoxLTRB(28, 0, 0, 0));
end;

constructor TGuiRadioGroup.Create;
begin
  inherited Create;
  Bounds:=GuiRect(0,0,240,160);
  ItemHeight:=34;
end;

function TGuiRadioGroup.GetItemIndex: Integer;
begin
  Result:=SelectedIndex;
end;

procedure TGuiRadioGroup.SetItemIndex(AValue: Integer);
begin
  SelectedIndex:=AValue;
end;

procedure TGuiRadioGroup.ItemsChanged(Sender: TObject);
begin
  if (SelectedIndex<0) AND (Items.Count>0) then SelectedIndex:=GuiSelectableIndex(0, Items.Count - 1, 1, IsSeparator)
  else SelectedIndex:=SelectedIndex;
  inherited;
end;

procedure TGuiRadioGroup.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var R: TGuiRect;
Color,TextColor: TGuiColor;
begin
  if Style.ClassicEdges then
  begin
    R:=GuiInflateRect(ARect, GuiBoxLTRB(4, 0, 0, 0));
    GuiClassicChoice(ACanvas, R, True, AIndex = SelectedIndex, False, Enabled, Pressed AND (AIndex = SelectedIndex));
    TextColor:=Style.TextColor;
    if NOT Enabled then TextColor:=Style.DisabledTextColor;
    if IsEditingItem(AIndex) then Exit;
    R:=GuiInflateRect(ARect, GuiBoxLTRB(21, 1, 4, 1));
    DrawControlText(ACanvas, Items[AIndex], R, TextColor, ghtaLeft, gvtaCenter);
    if Focused AND FocusVisible AND (AIndex = SelectedIndex) AND (Style.FocusWidth > 0) then GuiClassicFocus(ACanvas, R, TextColor);
    Exit;
  end;
  R:=GuiRect(ARect.Left+8,ARect.Top+(ARect.Height-18)/2,18,18);
  Color:=GuiMixColor(Style.BorderColor, Style.DisabledTextColor, 0.56);
  TextColor:=Style.TextColor;
  if AIndex=SelectedIndex then Color:=Style.CheckedBorderColor;
  if NOT Enabled then
  begin
    Color:=Style.DisabledTextColor;
    TextColor:=Color;
  end;
  ACanvas.DrawRoundedBorder(R,9,Max(1,Style.BorderWidth),Color);
  if AIndex=SelectedIndex then ACanvas.FillRoundedRect(GuiInflateRect(R,GuiBox(5)),4,Color);
  if IsEditingItem(AIndex) then Exit;
  DrawControlText(ACanvas,Items[AIndex],GuiInflateRect(ARect,GuiBoxLTRB(34,2,8,2)),TextColor,ghtaLeft,gvtaCenter);
end;

procedure TGuiRadioGroup.HandleEvent(var AEvent: TGuiEvent);
begin
  if Enabled AND (AEvent.Kind=gekKeyDown) then
    case AEvent.KeyCode of
      13,32:
        begin
          if (SelectedIndex<0) AND (Items.Count>0) then SelectedIndex:=GuiSelectableIndex(0, Items.Count - 1, 1, IsSeparator);
          AEvent.Handled:=True;
          Exit;
        end;
      $40000050:
      begin
        SelectedIndex:=GuiSelectableIndex(SelectedIndex - 1, Items.Count - 1, -1, IsSeparator);
        AEvent.Handled:=True;
        Exit;
      end;
      $4000004F:
      begin
        SelectedIndex:=GuiSelectableIndex(SelectedIndex + 1, Items.Count - 1, 1, IsSeparator);
        AEvent.Handled:=True;
        Exit;
      end;
    end;
  inherited;
end;

function TGuiListBox.HandleItemInput(var AEvent: TGuiEvent): Boolean;
begin
  Result:=False;
end;

procedure TGuiListBox.HandleEvent(var AEvent: TGuiEvent);
var
  Index, Page: Integer;
  Thumb, Track: TGuiRect;
  OldY: TGuiFloat;
  Guard: TListEventGuard;
begin
  BeginListEvent(Guard);
  try
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then FSuppressRowClick:=False;
  inherited HandleEvent(AEvent);
  if NOT Guard.Alive OR ((AEvent.Kind = gekKeyDown) AND AEvent.Handled) then Exit;
  if (AEvent.Kind IN [gekCancel,gekBlur]) OR NOT Enabled then
  begin
    FSelectionLink.Cancel;
    CancelRowDrag;
    FDraggingScrollBar:=False;
    FContentPointerDown:=False;
    FContentDragging:=False;
    Exit;
  end;
  SetScrollY(FScrollY);
  if FSelectionLink.Handle(AEvent, GuiSelectionRows(GetContentRect, FItemHeight, FScrollY, ItemCount), FScrollY) then Exit;
  if HandleItemInput(AEvent) then Exit;
  case AEvent.Kind of
    gekMouseWheel:
    begin
      OldY:=FScrollY;
      SetScrollY(FScrollY - AEvent.Delta.Y * Max(1, FItemHeight) * 3);
      if FRowDragging then UpdateInsertion(AEvent.Position);
      AEvent.Handled:=OldY <> FScrollY;
    end;
    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      CancelRowDrag;
      Track:=GetScrollBarRect;
      if (MaxScrollY > 0) AND GuiRectContains(Track, AEvent.Position) then
      begin
        Thumb:=GetScrollThumbRect;
        if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
        begin
          FSuppressRowClick:=True;
          SetScrollY(FScrollY + GuiScrollStep(Track, Thumb, AEvent.Position, FItemHeight, GetContentRect.Height));
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT GuiRectContains(Thumb, AEvent.Position) then
          SetScrollY(FScrollY + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - Thumb.Top - Thumb.Height / 2,
            GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY));
        FDraggingScrollBar:=True;
        FDragStartY:=AEvent.Position.Y;
        FDragStartScrollY:=FScrollY;
        AEvent.Handled:=True;
      end else
      begin
        Index:=ItemIndexAtPoint(AEvent.Position);
        if (Index < 0) AND (FSeparatorText <> '') AND IsSeparator(Floor((AEvent.Position.Y - GetContentRect.Top + FScrollY) / FItemHeight)) then
        begin
          FSuppressRowClick:=True;
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT (FReorderEnabled AND NOT Assigned(FReadItem) AND NOT Items.Sorted) AND NOT (FDragScrollEnabled AND (MaxScrollY > 0)) then
          FSelectionLink.Start(AEvent, GetContentRect, FScrollY);
        if Index >= 0 then
        begin
          if FReorderEnabled AND NOT Assigned(FReadItem) AND NOT Items.Sorted then
          begin
            FDragRow:=Index;
            FRowPoint:=AEvent.Position;
          end else
          if FDragScrollEnabled AND (MaxScrollY > 0) then
          begin
            FContentPointerDown:=True;
            FContentDragging:=False;
            FContentStartY:=AEvent.Position.Y;
            FContentStartScrollY:=FScrollY;
          end else
          begin
            FSelectionLink.Choose(Index, ItemCount, AEvent);
            SelectedIndex:=Index;
          end;
          AEvent.Handled:=True;
        end;
      end;
    end;
    gekMouseMove:
      if FDragRow >= 0 then
      begin
        if NOT FRowDragging AND (Abs(AEvent.Position.Y - FRowPoint.Y) >= 4) then
        begin
          FRowDragging:=True;
          FSuppressRowClick:=True;
          FScrollTime:=TThread.GetTickCount64;
        end;
        if FRowDragging then UpdateInsertion(AEvent.Position);
        AEvent.Handled:=True;
      end else
      if FContentPointerDown then
      begin
        if Abs(AEvent.Position.Y - FContentStartY) >= 8 then
          FContentDragging:=True;
        if FContentDragging then
          SetScrollY(FContentStartScrollY + FContentStartY - AEvent.Position.Y);
        AEvent.Handled:=True;
      end
      else if FDraggingScrollBar then
      begin
        Track:=GetScrollBarRect;
        Thumb:=GetScrollThumbRect;
        SetScrollY(FDragStartScrollY + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - FDragStartY,
          GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY));
        AEvent.Handled:=True;
      end;
    gekMouseUp:
      if FDragRow >= 0 then
      begin
        if AEvent.Button <> gmbLeft then Exit;
        AEvent.Handled:=True;
        if FRowDragging then
        begin
          UpdateInsertion(AEvent.Position);
          DropRow;
        end else
        begin
          Index:=FDragRow;
          CancelRowDrag;
          if ItemIndexAtPoint(AEvent.Position) = Index then
          begin
            FSelectionLink.Choose(Index, ItemCount, AEvent);
            SelectedIndex:=Index;
          end;
        end;
      end else
      if FContentPointerDown then
      begin
        if NOT FContentDragging then
        begin
          Index:=ItemIndexAtPoint(AEvent.Position);
          if Index >= 0 then
          begin
            FSelectionLink.Choose(Index, ItemCount, AEvent);
            SelectedIndex:=Index;
          end;
        end;
        FContentPointerDown:=False;
        FContentDragging:=False;
        AEvent.Handled:=True;
      end
      else if FDraggingScrollBar then
      begin
        FDraggingScrollBar:=False;
        AEvent.Handled:=True;
      end;
    gekKeyDown:
    begin
      if (AEvent.KeyCode = 27) AND (FDragRow >= 0) then
      begin
        CancelRowDrag;
        FSuppressRowClick:=True;
        AEvent.Handled:=True;
        Exit;
      end;
      Page:=Max(1, Floor(GetContentRect.Height / Max(1, FItemHeight)));
      Index:=FSelectedIndex;
      case AEvent.KeyCode of
        32: if NOT Assigned(Selection) then Exit;
        $40000052: Index:=Max(0, Index - 1);
        $40000051: Index:=Index + 1;
        $4000004A: Index:=0;
        $4000004D: Index:=ItemCount - 1;
        $4000004B: Index:=Max(0, Index - Page);
        $4000004E: Index:=Index + Page;
        else Exit;
      end;
      if (AEvent.KeyCode = $40000052) OR (AEvent.KeyCode = $4000004B) OR (AEvent.KeyCode = $4000004D) then
        Index:=GuiSelectableIndex(Index, ItemCount - 1, -1, IsSeparator)
      else if Index >= 0 then Index:=GuiSelectableIndex(Index, ItemCount - 1, 1, IsSeparator);
      FSelectionLink.Choose(Index, ItemCount, AEvent);
      SelectedIndex:=Index;
      AEvent.Handled:=True;
    end;
  end;
  finally
    if Guard.Alive then EndListEvent(Guard);
  end;
end;

procedure TGuiTreeNode.SetExpanded(AValue: Boolean);
begin
  if FExpanded = AValue then Exit;
  FExpanded:=AValue;
  if Assigned(FOwner) then FOwner.FViewDirty:=True;
end;

procedure TGuiTreeNode.SetLevel(AValue: Integer);
begin
  if FLevel = AValue then Exit;
  FLevel:=AValue;
  if Assigned(FOwner) then FOwner.FViewDirty:=True;
end;

constructor TGuiTreeNode.Create(const AText: String; ALevel: Integer);
begin
  inherited Create;
  Text:=AText;
  Level:=ALevel;
  Expanded:=True;
end;

function TGuiTreeView.CaptionIndex: Integer;
begin
  Result:=SelectedIndex;
end;

function TGuiTreeView.CanEditCaption(AIndex: Integer): Boolean;
begin
  Result:=NOT Assigned(FReadItem) AND (ViewIndex(AIndex) >= 0);
end;

procedure TGuiTreeView.RevealCaption(AIndex: Integer);
var Y, H: TGuiFloat;
begin
  Y:=ViewIndex(AIndex) * ItemHeight;
  H:=GetContentRect.Height;
  if Y < FScrollY then ScrollY:=Y
  else if Y + ItemHeight > FScrollY + H then ScrollY:=Y + ItemHeight - H;
  SelectedIndex:=AIndex;
end;

function TGuiTreeView.CaptionIndent(AIndex: Integer): TGuiFloat;
begin
  Result:=0;
end;

function TGuiTreeView.CaptionBounds(AIndex: Integer): TGuiRect;
var View: TGuiRect;
begin
  View:=GetContentRect;
  Result:=RowEditorBounds(View, View.Top + ViewIndex(AIndex) * ItemHeight - ScrollY, ItemHeight);
  Result:=GuiInflateRect(Result, GuiBoxLTRB(16 + Nodes[AIndex].Level * 16 + CaptionIndent(AIndex), 0, 0, 0));
end;

function TGuiTreeView.ReadCaption(AIndex: Integer): String;
begin
  Result:=Nodes[AIndex].Text;
end;

procedure TGuiTreeView.WriteCaption(AIndex: Integer; const AValue: String);
begin
  if Assigned(Selection) AND NOT Assigned(FOnItemKey) then Selection.RenameKey(Nodes[AIndex].Text, AValue);
  Nodes[AIndex].Text:=AValue;
end;

function TGuiTreeView.GetSelection: TGuiSelection;
begin
  Result:=FSelectionLink.Model;
end;

procedure TGuiTreeView.SetSelection(AValue: TGuiSelection);
begin
  FSelectionLink.Model:=AValue;
end;

function TGuiTreeView.SelectionKey(AIndex: Integer): String;
begin
  Result:=ItemKey(VisibleIndexToNodeIndex(AIndex));
end;

function TGuiTreeView.IsSelected(AIndex: Integer): Boolean;
begin
  if (AIndex < 0) OR (AIndex >= NodeCount) then Exit(False);
  if Assigned(Selection) then Result:=Selection.Contains(ItemKey(AIndex))
  else Result:=AIndex = FSelectedIndex;
end;

function TGuiTreeView.SuppressReleaseClick: Boolean;
begin
  Result:=FSelectionLink.Suppress OR inherited SuppressReleaseClick;
end;

procedure TGuiTreeView.DetachedFromContext;
begin
  if Assigned(FSelectionLink) then FSelectionLink.Cancel;
  inherited;
end;

constructor TGuiTreeView.Create;
begin
  inherited Create;
  OverlayScrollBars:=True;
  FSelectionLink:=TGuiSelectionLink.Create(SelectionKey);
  FNodes:=TList.Create;
  FSelectedIndex:=-1;
  FItemHeight:=26;
  FScrollY:=0;
  FDraggingScrollBar:=False;
  CanFocus:=True;
  TabStop:=True;
  Padding:=GuiBox(4);
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
end;

destructor TGuiTreeView.Destroy;
begin
  if Editing then Editor.Visible:=False;
  ClearNodes;
  FNodes.Free;
  FreeAndNil(FSelectionLink);
  inherited Destroy;
end;

function TGuiTreeView.AddNode(const AText: String; ALevel: Integer): TGuiTreeNode;
begin
  Result:=TGuiTreeNode.Create(AText, ALevel);
  Result.FOwner:=Self;
  FNodes.Add(Result);
  FViewDirty:=True;
  if FSelectedIndex < 0 then
    FSelectedIndex:=0;

  InvalidateLayout;
end;

procedure TGuiTreeView.ClearNodes;
var
  I: Integer;
begin
  CancelEdit;
  for I:=FNodes.Count - 1 downto 0 do
    TObject(FNodes[I]).Free;

  FNodes.Clear;
  FViewDirty:=True;
  FReadItem:=nil;
  FExpandItem:=nil;
  FVirtualCount:=0;
  FSelectionLink.Cancel;
  FSelectedIndex:=-1;
  SetScrollY(0);
  InvalidateLayout;
end;

function TGuiTreeView.GetNode(AIndex: Integer): TGuiTreeNode;
begin
  Result:=TGuiTreeNode(FNodes[AIndex]);
end;

function TGuiTreeView.GetNodeCount: Integer;
begin
  if Assigned(FReadItem) then Result:=FVirtualCount else Result:=FNodes.Count;
end;

procedure TGuiTreeView.SetSelectedIndex(AValue: Integer);
begin
  if AValue < -1 then
    AValue:=-1;

  if AValue >= NodeCount then
    AValue:=NodeCount - 1;

  if FSelectedIndex = AValue then
    Exit;

  CancelEdit;
  FSelectedIndex:=AValue;

  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

procedure TGuiTreeView.SetScrollY(AValue: TGuiFloat);
begin
  if AValue < 0 then
    AValue:=0;

  if AValue > MaxScrollY then
    AValue:=MaxScrollY;

  FScrollY:=AValue;
  PlaceEditor;
end;

function TGuiTreeView.GetMaxScrollY: TGuiFloat;
var
  Rect: TGuiRect;
begin
  Rect:=GuiInflateRect(Bounds, Padding);
  Result:=(VisibleNodeCount * FItemHeight) - Rect.Height;

  if Result < 0 then
    Result:=0;
end;

function TGuiTreeView.GetContentRect: TGuiRect;
begin
  Result:=ScrollContentRect(MaxScrollY > 0, True);
end;

function TGuiTreeView.GetScrollBarRect: TGuiRect;
begin
  Result:=VerticalScrollTrack(AbsoluteBounds);
end;

function TGuiTreeView.GetScrollThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(GetScrollBarRect, Style.ClassicEdges), GetContentRect.Height, VisibleNodeCount * FItemHeight, FScrollY);
end;

function TGuiTreeView.ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
var
  BarRect: TGuiRect;
  ThumbRect: TGuiRect;
  TrackHeight: TGuiFloat;
begin
  Result:=0;

  if MaxScrollY <= 0 then
    Exit;

  BarRect:=GetScrollBarRect;
  ThumbRect:=GetScrollThumbRect;
  TrackHeight:=GuiScrollLane(BarRect, Style.ClassicEdges).Height;
  Result:=GuiScrollOffsetFromThumbDelta(ADeltaY, TrackHeight, ThumbRect.Height, MaxScrollY);
end;

function TGuiTreeView.NodeHasChildren(AIndex: Integer): Boolean;
var
  Node: TGuiTreeNode;
begin
  Result:=False;

  if (AIndex < 0) OR (AIndex >= FNodes.Count - 1) then
    Exit;

  Node:=TGuiTreeNode(FNodes[AIndex]);
  Result:=TGuiTreeNode(FNodes[AIndex + 1]).Level > Node.Level;
end;

procedure TGuiTreeView.BuildView;
var
  I, Collapsed: Integer;
  Node: TGuiTreeNode;
begin
  if NOT FViewDirty OR Assigned(FReadItem) then Exit;
  SetLength(FVisibleNodes, FNodes.Count);
  FVisibleCount:=0;
  Collapsed:=MaxInt;
  for I:=0 to FNodes.Count - 1 do
  begin
    Node:=Nodes[I];
    Node.FViewIndex:=-1;
    if Node.Level > Collapsed then Continue;
    Node.FViewIndex:=FVisibleCount;
    FVisibleNodes[FVisibleCount]:=I;
    Inc(FVisibleCount);
    if Node.Expanded then Collapsed:=MaxInt else Collapsed:=Node.Level;
  end;
  FViewDirty:=False;
end;

function TGuiTreeView.VisibleNodeCount: Integer;
begin
  if Assigned(FReadItem) then Exit(FVirtualCount);
  BuildView;
  Result:=FVisibleCount;
end;

function TGuiTreeView.VisibleIndexToNodeIndex(AVisibleIndex: Integer): Integer;
begin
  if (AVisibleIndex < 0) OR (AVisibleIndex >= VisibleNodeCount) then Exit(-1);
  if Assigned(FReadItem) then Exit(AVisibleIndex);
  Result:=FVisibleNodes[AVisibleIndex];
end;

function TGuiTreeView.ViewIndex(AIndex: Integer): Integer;
begin
  if (AIndex < 0) OR (AIndex >= NodeCount) then Exit(-1);
  if Assigned(FReadItem) then Exit(AIndex);
  BuildView;
  Result:=Nodes[AIndex].FViewIndex;
end;

procedure TGuiTreeView.SetVirtualRows(ACount: Integer; ARead: TGuiReadItemEvent; AExpand: TGuiExpandItemEvent);
begin
  if (ACount < 0) OR ((ACount > 0) AND NOT Assigned(ARead)) then
    raise EArgumentException.Create('A virtual tree requires a nonnegative count and a reader');
  CancelEdit;
  FSelectionLink.Cancel;
  FVirtualCount:=ACount;
  FReadItem:=ARead;
  FExpandItem:=AExpand;
  FSelectedIndex:=Min(FSelectedIndex, NodeCount - 1);
  SetScrollY(FScrollY);
  InvalidateLayout;
end;

function TGuiTreeView.ItemKey(AIndex: Integer): String;
begin
  if Assigned(FOnItemKey) then Result:=FOnItemKey(Self, AIndex)
  else if Assigned(FReadItem) then Result:=FReadItem(Self, AIndex).Key
  else Result:=Nodes[AIndex].Text;
end;

function TGuiTreeView.ReadItem(AIndex: Integer): TGuiVirtualItem;
var Node: TGuiTreeNode;
begin
  if Assigned(FReadItem) then Exit(FReadItem(Self, AIndex));
  Node:=Nodes[AIndex];
  Result:=GuiVirtualItem(ItemKey(AIndex), Node.Text);
  Result.Level:=Node.Level;
  Result.Expanded:=Node.Expanded;
  Result.HasChildren:=NodeHasChildren(AIndex);
end;

procedure TGuiTreeView.ToggleNode(AIndex: Integer; AExpanded: Boolean);
begin
  if Assigned(FReadItem) then
  begin
    if Assigned(FExpandItem) then FExpandItem(Self, AIndex, AExpanded);
    Exit;
  end;
  Nodes[AIndex].Expanded:=AExpanded;
  SetScrollY(FScrollY);
end;

procedure TGuiTreeView.SelectNode(AIndex: Integer; const AEvent: TGuiEvent);
var
  Index: Integer;
begin
  Index:=ViewIndex(AIndex);
  if Index < 0 then Exit;
  FSelectionLink.Choose(Index, VisibleNodeCount, AEvent);
  RevealCaption(AIndex);
end;

procedure TGuiTreeView.UpdateInteraction(AStage: TGuiInteractionStage);
begin
  inherited;
  if (AStage = gisMotion) AND FSelectionLink.Dragging then
    FSelectionLink.Tick(GuiSelectionRows(GetContentRect, FItemHeight, FScrollY, VisibleNodeCount), FScrollY, MaxScrollY);
end;

function TGuiTreeView.NodeIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
  VisibleIndex: Integer;
begin
  Result:=-1;
  if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint) then Exit;
  Rect:=FullWidthRowRect(GetContentRect, MaxScrollY > 0);

  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  VisibleIndex:=Trunc((APoint.Y - Rect.Top + FScrollY) / FItemHeight);
  Result:=VisibleIndexToNodeIndex(VisibleIndex);

end;

procedure TGuiTreeView.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  Rect: TGuiRect;
  ItemRect: TGuiRect;
  BarRect: TGuiRect;
  ThumbRect: TGuiRect;
  GlyphRect: TGuiRect;
  Node: TGuiVirtualItem;
  States: TGuiControlVisualStates;
  VisibleIndex: Integer;
  Selected: Boolean;
  Ink: TGuiColor;
begin
  SetScrollY(FScrollY);
  States:=[gcvsNormal];
  if Focused then
    Include(States, gcvsFocused);

  if NOT Enabled then
    Include(States, gcvsDisabled);

  ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, GuiResolveBorderColor(Style, States));

  Rect:=GetContentRect;
  ACanvas.PushClipRect(FullWidthRowRect(Rect, MaxScrollY > 0));
  try
    for VisibleIndex:=Floor(FScrollY / FItemHeight) to
      Min(VisibleNodeCount - 1, Ceil((FScrollY + Rect.Height) / FItemHeight) - 1) do
    begin
      I:=VisibleIndexToNodeIndex(VisibleIndex);
      Node:=ReadItem(I);
      ItemRect:=GuiRect(Rect.Left, Rect.Top + (VisibleIndex * FItemHeight) - FScrollY, Rect.Width, FItemHeight);
      if Assigned(Selection) AND NOT Assigned(FOnItemKey) then Selected:=Selection.Contains(Node.Key)
      else Selected:=IsSelected(I);
      Ink:=GuiResolveTextColor(Style, States);
      if Selected AND Style.ClassicEdges then
      begin
        ACanvas.FillRect(ItemRect, Style.FocusedBorderColor);
        Ink:=GuiColor(255, 255, 255);
      end else
        PaintItemBackground(ACanvas, FullWidthRowRect(ItemRect), Selected);
      ACanvas.PushClipRect(Rect);
      try

      if Node.HasChildren then
      begin
        GlyphRect:=GuiRect(Rect.Left + 4 + (Node.Level * 16), ItemRect.Top + ((FItemHeight - 12) / 2), 12, 12);
        if Style.ClassicEdges then
        begin
          GlyphRect:=GuiRect(Floor(GlyphRect.Left + 1), Floor(GlyphRect.Top + 1), 9, 9);
          ACanvas.FillRect(GlyphRect, GuiColor(255, 255, 255));
          ACanvas.DrawBorder(GlyphRect, 1, Style.BorderColor);
          ACanvas.FillRect(GuiRect(GlyphRect.Left + 2, GlyphRect.Top + 4, 5, 1), Style.TextColor);
          if NOT Node.Expanded then ACanvas.FillRect(GuiRect(GlyphRect.Left + 4, GlyphRect.Top + 2, 1, 5), Style.TextColor);
        end
        else if Style.PixelEdges AND NOT Node.Expanded then
        begin
          ACanvas.FillRect(GuiRect(Round(GlyphRect.Left) + 4, Round(GlyphRect.Top) + 2, 2, 8), Ink);
          ACanvas.FillRect(GuiRect(Round(GlyphRect.Left) + 6, Round(GlyphRect.Top) + 4, 2, 4), Ink);
        end
        else if Node.Expanded then
          DrawControlChevron(ACanvas, GuiRect(GlyphRect.Left + 2, GlyphRect.Top + 4, 8, 4), Ink)
        else
        begin
          ACanvas.DrawLine(GuiPoint(GlyphRect.Left + 4, GlyphRect.Top + 2),
            GuiPoint(GlyphRect.Left + 8, GlyphRect.Top + 6), 2, Ink);
          ACanvas.DrawLine(GuiPoint(GlyphRect.Left + 8, GlyphRect.Top + 6),
            GuiPoint(GlyphRect.Left + 4, GlyphRect.Top + 10), 2, Ink);
        end;
      end;

      if Style.ClassicEdges AND (I = FSelectedIndex) AND Focused AND FocusVisible AND (Style.FocusWidth > 0) then
        GuiClassicFocus(ACanvas, ItemRect, Ink);
      if NOT IsEditingItem(I) then DrawControlText(ACanvas, Node.Text, GuiInflateRect(ItemRect, GuiBoxLTRB(22 + (Node.Level * 16) + CaptionIndent(I), 2, 8, 2)),
        Ink, ghtaLeft, gvtaCenter);
      finally
        ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;

  FSelectionLink.Paint(ACanvas, Rect, FScrollY, Style.CheckedBorderColor);
  if MaxScrollY > 0 then
  begin
    BarRect:=GetScrollBarRect;
    ThumbRect:=GetScrollThumbRect;
    PaintScrollBar(ACanvas, BarRect, ThumbRect, goVertical, FDraggingScrollBar, OverlayScrollBars);
  end;

  if Focused AND FocusVisible AND (NOT Style.ClassicEdges OR (FSelectedIndex < 0)) then
    GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

procedure TGuiTreeView.HandleEvent(var AEvent: TGuiEvent);
var
  Index: Integer;
  I: Integer;
  Node: TGuiVirtualItem;
  ClickRect: TGuiRect;
  ParentLevel: Integer;
begin
  inherited HandleEvent(AEvent);
  if (AEvent.Kind = gekKeyDown) AND AEvent.Handled then Exit;
  if AEvent.Kind IN [gekCancel, gekBlur] then FDraggingScrollBar:=False;
  if FSelectionLink.Handle(AEvent, GuiSelectionRows(GetContentRect, FItemHeight, FScrollY, VisibleNodeCount), FScrollY) then Exit;
  if NOT Enabled OR AEvent.Handled then Exit;

  case AEvent.Kind of
    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, AEvent.Position) then
      begin
        if Style.ClassicEdges AND NOT GuiRectContains(GetScrollThumbRect, AEvent.Position) then
        begin
          SetScrollY(FScrollY + GuiScrollStep(GetScrollBarRect, GetScrollThumbRect, AEvent.Position, FItemHeight, GetContentRect.Height));
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT GuiRectContains(GetScrollThumbRect, AEvent.Position) then
          SetScrollY(FScrollY + ScrollFromThumbDelta(AEvent.Position.Y - (GetScrollThumbRect.Top + (GetScrollThumbRect.Height / 2))));

        FDraggingScrollBar:=True;
        FDragStartY:=AEvent.Position.Y;
        FDragStartScrollY:=FScrollY;
        AEvent.Handled:=True;
      end else
      begin
        Index:=NodeIndexAtPoint(AEvent.Position);
        if Index >= 0 then
        begin
          Node:=ReadItem(Index);
          ClickRect:=GetContentRect;
          ClickRect:=GuiRect(ClickRect.Left + 4 + (Node.Level * 16), ClickRect.Top, 16, ClickRect.Height);

          if Node.HasChildren AND GuiRectContains(ClickRect, AEvent.Position) then
          begin
            ToggleNode(Index, NOT Node.Expanded);
          end else
          begin
            FSelectionLink.Start(AEvent, GetContentRect, FScrollY);
            SelectNode(Index, AEvent);
          end;

          AEvent.Handled:=True;
        end;
      end;
    end;

    gekMouseMove:
    begin
      if FDraggingScrollBar then
      begin
        SetScrollY(FDragStartScrollY + ScrollFromThumbDelta(AEvent.Position.Y - FDragStartY));
        AEvent.Handled:=True;
      end;
    end;

    gekMouseUp:
    begin
      if FDraggingScrollBar then
      begin
        FDraggingScrollBar:=False;
        AEvent.Handled:=True;
      end;
    end;

    gekMouseWheel:
    begin
      SetScrollY(FScrollY - (AEvent.Delta.Y * FItemHeight * 3));
      AEvent.Handled:=True;
    end;

    gekKeyDown:
    begin
      if VisibleNodeCount = 0 then Exit;
      Index:=ViewIndex(FSelectedIndex);
      case AEvent.KeyCode of
        32: if NOT Assigned(Selection) then Exit;
        $40000052: Dec(Index);
        $40000051: Inc(Index);
        $4000004A: Index:=0;
        $4000004D: Index:=VisibleNodeCount - 1;
        $4000004B: Dec(Index, Max(1, Floor(GetContentRect.Height / FItemHeight)));
        $4000004E: Inc(Index, Max(1, Floor(GetContentRect.Height / FItemHeight)));
        $4000004F, $40000050:
        begin
          if Index < 0 then Exit;
          Node:=ReadItem(FSelectedIndex);
          AEvent.Handled:=True;
          if Node.HasChildren AND (Node.Expanded = (AEvent.KeyCode = $40000050)) then
            ToggleNode(FSelectedIndex, NOT Node.Expanded)
          else if (AEvent.KeyCode = $40000050) AND (Node.Level > 0) then
          begin
            if Assigned(FReadItem) then SelectNode(Node.ParentIndex, AEvent)
            else
            begin
              ParentLevel:=Node.Level - 1;
              for I:=FSelectedIndex - 1 downto 0 do
                if Nodes[I].Level = ParentLevel then
                begin
                  SelectNode(I, AEvent);
                  Break;
                end;
            end;
          end;
          Exit;
        end;
        else Exit;
      end;
      AEvent.Handled:=True;
      SelectNode(VisibleIndexToNodeIndex(EnsureRange(Index, 0, VisibleNodeCount - 1)), AEvent);
    end;
  end;
end;

constructor TGuiHeaderControl.Create;
begin
  inherited Create;
  FResizingColumn:=-1;
  FColumnsResizable:=True;
  FCaptions:=TStringList.Create;
  FColumnWidths:=TList.Create;
  FHoveredIndex:=-1;
  Padding:=GuiBox(0);
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
end;

destructor TGuiHeaderControl.Destroy;
begin
  FColumnWidths.Free;
  FCaptions.Free;
  inherited Destroy;
end;

function TGuiHeaderControl.AddColumn(const ACaption: String; AWidth: TGuiFloat): Integer;
begin
  Result:=FCaptions.Add(ACaption);
  FColumnWidths.Add(Pointer(NativeInt(Round(AWidth))));
  InvalidateLayout;
end;

procedure TGuiHeaderControl.ClearColumns;
begin
  FResizingColumn:=-1;
  FCaptions.Clear;
  FColumnWidths.Clear;
  FHoveredIndex:=-1;
  InvalidateLayout;
end;

function TGuiHeaderControl.GetColumnCount: Integer;
begin
  Result:=FCaptions.Count;
end;

function TGuiHeaderControl.GetColumnCaption(AIndex: Integer): String;
begin
  Result:=FCaptions[AIndex];
end;

function TGuiHeaderControl.GetColumnWidth(AIndex: Integer): TGuiFloat;
begin
  Result:=NativeInt(FColumnWidths[AIndex]);
end;

function TGuiHeaderControl.ColumnIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  I: Integer;
  Rect: TGuiRect;
  ColumnLeft: TGuiFloat;
  Width: TGuiFloat;
begin
  Result:=-1;
  Rect:=AbsoluteBounds;

  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  ColumnLeft:=Rect.Left;
  for I:=0 to FCaptions.Count - 1 do
  begin
    Width:=GetColumnWidth(I);
    if (APoint.X >= ColumnLeft) AND (APoint.X < ColumnLeft + Width) then
    begin
      Result:=I;
      Exit;
    end;

    ColumnLeft:=ColumnLeft + Width;
  end;
end;

procedure TGuiHeaderControl.SetColumnWidth(AIndex: Integer; AValue: TGuiFloat);
begin
  if (AIndex < 0) OR (AIndex >= FColumnWidths.Count) then Exit;
  FColumnWidths[AIndex]:=Pointer(NativeInt(Round(Max(32, AValue))));
  InvalidateLayout;
end;

function TGuiHeaderControl.ResizeColumnAtPoint(const APoint: TGuiPoint): Integer;
var
  I: Integer;
  Edge: TGuiFloat;
  Rect: TGuiRect;
begin
  Result:=-1;
  if NOT FColumnsResizable then Exit;
  Rect:=AbsoluteBounds;

  if NOT GuiRectContains(Rect, APoint) then Exit;
  Edge:=Rect.Left;
  for I:=0 to ColumnCount - 1 do
  begin
    Edge:=Edge + GetColumnWidth(I);
    if (Edge < Rect.Left + Rect.Width - 1) AND (Abs(APoint.X - Edge) <= 4) then
    begin
      Result:=I;
      Exit;
    end;
  end;
end;

function TGuiHeaderControl.HandleColumnResize(var AEvent: TGuiEvent): Boolean;
var
  Index, I: Integer;
  Limit, Width: TGuiFloat;
begin
  Result:=False;
  if (AEvent.Kind = gekCancel) OR (NOT FColumnsResizable) then
    FResizingColumn:=-1;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    Index:=ResizeColumnAtPoint(AEvent.Position);
    if Index >= 0 then
    begin
      FResizingColumn:=Index;
      FResizeStartX:=AEvent.Position.X;
      FResizeStartWidth:=GetColumnWidth(Index);
      Result:=True;
    end;
  end
  else if (AEvent.Kind = gekMouseMove) AND (FResizingColumn >= 0) then
  begin
    if FResizingColumn >= ColumnCount then
    begin
      FResizingColumn:=-1;
      Exit;
    end;
    Width:=FResizeStartWidth + AEvent.Position.X - FResizeStartX;
    Limit:=Bounds.Width - 2;
    for I:=0 to FResizingColumn - 1 do Limit:=Limit - GetColumnWidth(I);

    SetColumnWidth(FResizingColumn, Min(Width, Max(32, Limit)));
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND
    (FResizingColumn >= 0) then
  begin
    FResizingColumn:=-1;
    Result:=True;
  end;
  if Result then AEvent.Handled:=True;
end;

procedure TGuiHeaderControl.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  Rect: TGuiRect;
  ColumnRect: TGuiRect;
  ColumnLeft: TGuiFloat;
  States: TGuiControlVisualStates;
begin
  Rect:=AbsoluteBounds;
  if Style.HeaderBackground.Kind <> gdkNone then
    ACanvas.DrawSurface(Style.HeaderBackground, Rect, Style.CornerRadius)
  else
    ACanvas.FillRect(Rect, Style.BackgroundColor);
  DrawControlBorder(ACanvas, Rect, Style.BorderColor);

  ACanvas.PushClipRect(Rect);
  try
  ColumnLeft:=Rect.Left;
  for I:=0 to FCaptions.Count - 1 do
  begin
    States:=[gcvsNormal];
    if I = FHoveredIndex then
      Include(States, gcvsHovered);

    if NOT Enabled then
      Include(States, gcvsDisabled);

    ColumnRect:=GuiRect(ColumnLeft, Rect.Top, GetColumnWidth(I), Rect.Height);
    if (Style.HeaderBackground.Kind <> gdkNone) AND NOT (gcvsHovered IN States) AND NOT (gcvsDisabled IN States) then
      ACanvas.DrawSurface(Style.HeaderBackground, ColumnRect, Style.CornerRadius)
    else
      ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), ColumnRect, Style.CornerRadius);
    if Style.ClassicEdges then GuiDrawClassicEdge(ACanvas, ColumnRect, Pressed AND (I = FHoveredIndex))
    else ACanvas.FillRect(GuiRect(ColumnRect.Left + ColumnRect.Width - 1, ColumnRect.Top, 1, ColumnRect.Height), Style.BorderColor);
    if (I = FResizingColumn) OR
      (Assigned(Context) AND (Context.HoveredControl = Self) AND
       (I = ResizeColumnAtPoint(Context.MousePosition))) then
      ACanvas.FillRect(GuiRect(ColumnRect.Left + ColumnRect.Width - 2, ColumnRect.Top + 2,
        2, Max(0, ColumnRect.Height - 4)), Style.ScrollPressedColor);
    ACanvas.PushClipRect(GuiInflateRect(ColumnRect, GuiBoxLTRB(1, 1, 1, 1)));
    try
      DrawControlText(ACanvas, FCaptions[I], GuiInflateRect(ColumnRect, GuiBoxLTRB(8, 2, 8, 2)), GuiResolveTextColor(Style, States), ghtaLeft, gvtaCenter);
    finally
      ACanvas.PopClipRect;
    end;
    ColumnLeft:=ColumnLeft + ColumnRect.Width;
  end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiHeaderControl.HandleEvent(var AEvent: TGuiEvent);
begin
  inherited HandleEvent(AEvent);
  if HandleColumnResize(AEvent) then Exit;

  case AEvent.Kind of
    gekMouseLeave:
    begin
      FHoveredIndex:=-1;
    end;

    gekMouseMove:
    begin
      FHoveredIndex:=ColumnIndexAtPoint(AEvent.Position);
    end;
  end;
end;

type
  TListCellEditor = class(TGuiEdit)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TListCellEditor.HandleEvent(var AEvent: TGuiEvent);
var View: TGuiListView;
begin
  View:=TGuiListView(Parent);
  if Assigned(View) AND View.Editing then
  begin
    if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') AND ((AEvent.KeyCode = 13) OR (AEvent.KeyCode = 27)) then
    begin
      AEvent.Handled:=True;
      if AEvent.KeyCode = 13 then View.CommitEdit else View.CancelEdit;
      Exit;
    end;
    if AEvent.Kind = gekCancel then View.HideEditor(False);
    if AEvent.Kind = gekBlur then
    begin
      inherited;
      View.FinishEdit(False);
      Exit;
    end;
  end;
  inherited;
end;

function TGuiListView.GetLayout: TGuiColumnLayout;
var I: Integer;
begin
  if NOT Assigned(FLayout) then
  begin
    FLayout:=TGuiColumnLayout.Create(LayoutChanged);
    for I:=0 to ColumnCount - 1 do FLayout.Add(FColumns[I], NativeInt(FColumnWidths[I]));
  end;
  GetRowsRect;
  Result:=FLayout;
end;

procedure TGuiListView.LayoutChanged(Sender: TObject);
begin
  SetScrollY(FScrollY);
end;

function TGuiListView.CellRect(ARow, AColumn: Integer): TGuiRect;
var
  R: TGuiRect;
  I: Integer;
  X, Y, W, H: TGuiFloat;
begin
  Result:=GuiRect(0, 0, 0, 0);
  if (AColumn < 0) OR (AColumn >= ColumnCount) OR (ARow >= RowCount) then Exit;
  R:=GetRowsRect;
  H:=FRowHeight;
  Y:=R.Top + (ARow * H - FScrollY);
  if ARow < 0 then
  begin
    Y:=AbsoluteBounds.Top + 1;
    H:=Max(0, R.Top - Y);
  end
  else if Assigned(FLayout) then Y:=FLayout.RowTop(ARow, H, FScrollY);
  if Assigned(FLayout) then Exit(FLayout.Cell(AColumn, Y, H));
  X:=R.Left;
  for I:=0 to AColumn - 1 do X:=X + GetColumnWidth(I);
  W:=GetColumnWidth(AColumn);
  if AColumn = ColumnCount - 1 then W:=Max(0, R.Left + R.Width - X);
  Result:=GuiRect(X, Y, W, H);
end;

function TGuiListView.GetEditing: Boolean;
begin
  Result:=Assigned(FEditor) AND FEditor.Visible;
end;

procedure TGuiListView.SetEditable(AValue: Boolean);
begin
  FEditable:=AValue;
  if NOT AValue then HideEditor(False);
end;

procedure TGuiListView.PlaceEditor;
var R, B: TGuiRect;
begin
  if NOT Editing then Exit;
  B:=GetRowsRect;
  R:=CellRect(FEditRow, FEditColumn);
  if Assigned(FLayout) then
  begin
    B:=FLayout.RowClip(FEditRow, RowCount, FRowHeight);
    R:=FLayout.Clip(FEditColumn, R);
  end;
  R.Width:=Min(R.Width, B.Left + B.Width - R.Left);
  if (R.Width < 16) OR (R.Top < B.Top) OR (R.Top + R.Height > B.Top + B.Height) then
  begin
    HideEditor(False);
    Exit;
  end;
  B:=AbsoluteBounds;
  FEditor.Bounds:=GuiRect(R.Left - B.Left, R.Top - B.Top, R.Width, R.Height);
end;

procedure TGuiListView.HideEditor(ARestoreFocus: Boolean);
begin
  if NOT Editing then Exit;
  FInvalid:=False;
  FEditor.Visible:=False;
  if ARestoreFocus AND FEditor.Focused AND Assigned(Context) then Context.SetFocus(Self);
end;

function TGuiListView.BeginEdit(ARow, AColumn: Integer): Boolean;
var Guard: TControlGuard;
begin
  Result:=False;
  if NOT Enabled OR NOT FEditable OR (ARow < 0) OR (ARow >= RowCount) OR
    (AColumn < 0) OR (AColumn >= ColumnCount) OR (Assigned(FLayout) AND NOT FLayout.Visible[AColumn]) then Exit;
  if NOT Assigned(FEditor) then
  begin
    FEditor:=TListCellEditor.Create;
    FEditor.Visible:=False;
    Add(FEditor);
  end;
  HideEditor(False);
  if ARow <> FSelectedIndex then
  begin
    BeginGuard(Guard);
    try
      SelectedIndex:=ARow;
    finally
      if Guard.Alive then EndGuard(Guard);
    end;
    if NOT Guard.Alive OR (ARow >= RowCount) OR (AColumn >= ColumnCount) then Exit;
  end;
  EnsureSelectionVisible;
  if Assigned(FLayout) then FLayout.Reveal(AColumn);
  FEditRow:=ARow;
  FEditColumn:=AColumn;
  FEditor.FontName:=FontName;
  FEditor.Padding:=GuiBoxLTRB(7, 1, 7, 1);
  FEditor.LoadText(CellText[ARow, AColumn]);
  FEditor.SelectAll;
  FEditor.Visible:=True;
  PlaceEditor;
  Result:=Editing;
  if Result AND Assigned(Context) then Context.SetFocus(FEditor);
end;

function TGuiListView.FinishEdit(ARestoreFocus: Boolean): Boolean;
var
  Guard: TControlGuard;
  Value: String;
  Row, Col: Integer;
begin
  Result:=False;
  if NOT Editing then Exit;
  Value:=FEditor.Text;
  Row:=FEditRow;
  Col:=FEditColumn;
  BeginGuard(Guard);
  try
    Result:=NOT Assigned(FOnValidateCell) OR FOnValidateCell(Self, Row, Col, Value);
    if NOT Guard.Alive OR NOT Editing then Exit(False);
    if NOT Result then
    begin
      if NOT ARestoreFocus then HideEditor(False)
      else
      begin
        FInvalid:=True;
        FEditor.SelectAll;
      end;
      Exit;
    end;
    HideEditor(ARestoreFocus);
    if NOT Guard.Alive then Exit(False);
    CellText[Row, Col]:=Value;
    if Guard.Alive AND Assigned(FOnCellChange) then FOnCellChange(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiListView.CommitEdit: Boolean;
begin
  Result:=FinishEdit(True);
end;

procedure TGuiListView.CancelEdit;
begin
  HideEditor(True);
end;

procedure TGuiListView.Arrange(const ABounds: TGuiRect);
begin
  inherited;
  SetScrollY(FScrollY);
end;

function TGuiListView.GetSelection: TGuiSelection;
begin
  Result:=FSelectionLink.Model;
end;

procedure TGuiListView.SetSelection(AValue: TGuiSelection);
begin
  FSelectionLink.Model:=AValue;
end;

function TGuiListView.SelectionKey(AIndex: Integer): String;
begin
  if Assigned(FOnItemKey) then Result:=FOnItemKey(Self, AIndex)
  else Result:=GetCellText(AIndex, 0);
end;

function TGuiListView.IsSelected(AIndex: Integer): Boolean;
begin
  Result:=GetRowSelected(AIndex);
end;

function TGuiListView.SuppressReleaseClick: Boolean;
begin
  Result:=FSelectionLink.Suppress OR inherited SuppressReleaseClick;
end;

procedure TGuiListView.DetachedFromContext;
begin
  if Assigned(FLayout) then FLayout.Cancel;
  HideEditor(False);
  if Assigned(FSelectionLink) then FSelectionLink.Cancel;
  inherited;
end;

constructor TGuiListView.Create;
begin
  inherited Create;
  OverlayScrollBars:=True;
  FSelectionLink:=TGuiSelectionLink.Create(SelectionKey);
  FSelectedRows:=TList.Create;
  FColumnSortKinds:=TList.Create;
  FSortColumn:=-1;
  FHeaderColumn:=-1;
  FPressedColumn:=-1;
  FSortOnHeaderClick:=True;
  FResizingColumn:=-1;
  FColumnsResizable:=True;
  FColumns:=TStringList.Create;
  FColumnWidths:=TList.Create;
  FRows:=TList.Create;
  FSelectedIndex:=-1;
  FRowHeight:=28;
  FHeaderHeight:=30;
  FScrollY:=0;
  FDraggingScrollBar:=False;
  CanFocus:=True;
  TabStop:=True;
  Padding:=GuiBox(4);
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
end;

destructor TGuiListView.Destroy;
begin
  ClearRows;
  FSelectedRows.Free;
  FColumnSortKinds.Free;
  FRows.Free;
  FColumnWidths.Free;
  FColumns.Free;
  FreeAndNil(FLayout);
  FreeAndNil(FSelectionLink);
  inherited Destroy;
end;

function TGuiListView.AddColumn(const ACaption: String; AWidth: TGuiFloat): Integer;
begin
  Result:=FColumns.Add(ACaption);
  FColumnWidths.Add(Pointer(NativeInt(Round(AWidth))));
  FColumnSortKinds.Add(nil);
  if Assigned(FLayout) then FLayout.Add(ACaption, AWidth);
  if FHeaderColumn < 0 then FHeaderColumn:=0;
  InvalidateLayout;
end;

function TGuiListView.AddRow(const AValues: array of String): Integer;
var
  I: Integer;
  Row: TStringList;
begin
  Row:=TStringList.Create;
  for I:=Low(AValues) to High(AValues) do
    Row.Add(AValues[I]);

  Result:=FRows.Add(Row);
  if FSelectedIndex < 0 then
  begin
    FSelectedIndex:=0;
    FSelectedRows.Add(FRows[0]);
    FSelectionAnchor:=TStringList(FRows[0]);
  end;
  if FSortColumn >= 0 then ApplySort;
  Result:=FRows.IndexOf(Row);

  InvalidateLayout;
end;

procedure TGuiListView.ClearRows;
var
  I: Integer;
begin
  HideEditor(False);
  FSelectionLink.Cancel;
  FSelectedRows.Clear;
  FSelectionAnchor:=nil;
  for I:=FRows.Count - 1 downto 0 do
    TObject(FRows[I]).Free;

  FRows.Clear;
  FSelectedIndex:=-1;
  SetScrollY(0);
  InvalidateLayout;
end;

procedure TGuiListView.ClearColumns;
begin
  HideEditor(False);
  if Assigned(FLayout) then FLayout.Clear;
  FSortKeys:=nil;
  FColumnSortKinds.Clear;
  FSortColumn:=-1;
  FHeaderColumn:=-1;
  FPressedColumn:=-1;
  FResizingColumn:=-1;
  FColumns.Clear;
  FColumnWidths.Clear;
  InvalidateLayout;
end;

function TGuiListView.GetColumnCount: Integer;
begin
  Result:=FColumns.Count;
end;

function TGuiListView.GetRowCount: Integer;
begin
  Result:=FRows.Count;
end;

function TGuiListView.GetColumnWidth(AIndex: Integer): TGuiFloat;
begin
  if Assigned(FLayout) then Exit(FLayout.Width[AIndex]);
  Result:=NativeInt(FColumnWidths[AIndex]);
end;

procedure TGuiListView.SetSelectedIndex(AValue: Integer);
begin
  SelectIndex(AValue, False, False, False);
end;

procedure TGuiListView.EnsureSelectionVisible;
var R: TGuiRect;
Y, Frozen: TGuiFloat;
begin
  if FSelectedIndex < 0 then Exit;
  R:=GetRowsRect;
  Y:=FSelectedIndex * FRowHeight;
  Frozen:=0;
  if Assigned(FLayout) then Frozen:=FLayout.FrozenHeight(RowCount, FRowHeight);
  if Y < Frozen then Exit;
  if Y < FScrollY + Frozen then SetScrollY(Y - Frozen)
  else if Y + FRowHeight > FScrollY + R.Height then
    SetScrollY(Y + FRowHeight - R.Height);
end;

procedure TGuiListView.SelectIndex(AIndex: Integer; AExtend, AToggle, AKeep: Boolean);
var I, Anchor, OldIndex: Integer;
Old: TGuiIndexArray;
Event: TGuiEvent;
Revision: UInt64;
Changed: Boolean;
begin
  AIndex:=Max(-1, Min(AIndex, FRows.Count - 1));
  OldIndex:=FSelectedIndex;
  if Assigned(Selection) then
  begin
    Revision:=Selection.Revision;
    FSelectedIndex:=AIndex;
    if AIndex < 0 then Selection.Clear
    else if NOT AKeep then
    begin
      Event:=Default(TGuiEvent);
      if AExtend then Event.Modifiers:=[gemShift];
      if AToggle then Event.Modifiers:=Event.Modifiers + [gemCtrl];
      FSelectionLink.Choose(AIndex, RowCount, Event);
    end;
    EnsureSelectionVisible;
    if ((Revision <> Selection.Revision) OR (OldIndex <> AIndex)) AND Assigned(FOnSelect) then FOnSelect(Self);
    Exit;
  end;
  Old:=SelectedIndices;
  FSelectedIndex:=AIndex;
  if NOT FMultiSelect then
  begin
    AExtend:=False;
    AToggle:=False;
    AKeep:=False;
  end;
  if AIndex < 0 then
  begin
    FSelectedRows.Clear;
    FSelectionAnchor:=nil;
  end
  else if NOT AKeep then
  begin
    if AExtend then
    begin
      Anchor:=FRows.IndexOf(FSelectionAnchor);
      if Anchor < 0 then Anchor:=Max(0, OldIndex);
      FSelectionAnchor:=TStringList(FRows[Anchor]);
      if NOT AToggle then FSelectedRows.Clear;
      for I:=Min(Anchor, AIndex) to Max(Anchor, AIndex) do
        if FSelectedRows.IndexOf(FRows[I]) < 0 then FSelectedRows.Add(FRows[I]);
    end else
    begin
      if AToggle then
      begin
        I:=FSelectedRows.IndexOf(FRows[AIndex]);
        if I >= 0 then FSelectedRows.Delete(I) else FSelectedRows.Add(FRows[AIndex]);
      end else
      begin
        FSelectedRows.Clear;
        FSelectedRows.Add(FRows[AIndex]);
      end;
      FSelectionAnchor:=TStringList(FRows[AIndex]);
    end;
  end;
  EnsureSelectionVisible;
  Changed:=(OldIndex <> FSelectedIndex) OR (Length(Old) <> FSelectedRows.Count);
  if NOT Changed then
    for I:=0 to High(Old) do
      if NOT GetRowSelected(Old[I]) then
      begin
        Changed:=True;
        Break;
      end;
  if Changed AND Assigned(FOnSelect) then FOnSelect(Self);
end;

function TGuiListView.GetRowSelected(AIndex: Integer): Boolean;
begin
  Result:=False;
  if (AIndex >= 0) AND (AIndex < FRows.Count) then
    Result:=FSelectionLink.Selected(AIndex, FSelectedRows.IndexOf(FRows[AIndex]) >= 0);
end;

procedure TGuiListView.SetRowSelected(AIndex: Integer; AValue: Boolean);
begin
  if (AIndex < 0) OR (AIndex >= FRows.Count) then Exit;
  if GetRowSelected(AIndex) = AValue then Exit;
  if FMultiSelect OR Assigned(Selection) then SelectIndex(AIndex, False, True, False)
  else if AValue then SelectedIndex:=AIndex else ClearSelection;
end;

function TGuiListView.GetSelectedCount: Integer;
begin
  if Assigned(Selection) then Exit(Length(SelectedIndices));
  Result:=FSelectedRows.Count;
end;

function TGuiListView.SelectedIndices: TGuiIndexArray;
var I, N: Integer;
begin
  Result:=nil;
  if Assigned(Selection) then SetLength(Result, Min(RowCount, Selection.Count))
  else SetLength(Result, FSelectedRows.Count);
  N:=0;
  for I:=0 to FRows.Count - 1 do
    if GetRowSelected(I) then
    begin
      if N >= Length(Result) then SetLength(Result, N + 16);
      Result[N]:=I;
      Inc(N);
    end;
  SetLength(Result, N);
end;

procedure TGuiListView.SetMultiSelect(AValue: Boolean);
begin
  if FMultiSelect = AValue then Exit;
  FMultiSelect:=AValue;
  if NOT AValue then SelectedIndex:=FSelectedIndex;
end;

procedure TGuiListView.ClearSelection;
begin
  SelectedIndex:=-1;
end;

procedure TGuiListView.SelectAll;
var I: Integer;
begin
  if Assigned(Selection) then
  begin
    for I:=0 to RowCount - 1 do Selection.Add(SelectionKey(I));
    if Assigned(FOnSelect) then FOnSelect(Self);
    Exit;
  end;
  if NOT FMultiSelect then
  begin
    if (FSelectedIndex < 0) AND (FRows.Count > 0) then SelectedIndex:=0;
    Exit;
  end;
  if FRows.Count = 0 then Exit;
  FSelectionAnchor:=TStringList(FRows[0]);
  SelectIndex(FRows.Count - 1, True, False, False);
end;

function TGuiListView.GetCellText(ARow, AColumn: Integer): String;
begin
  Result:='';
  if (ARow < 0) OR (ARow >= FRows.Count) OR (AColumn < 0) then Exit;
  if AColumn < TStringList(FRows[ARow]).Count then Result:=TStringList(FRows[ARow])[AColumn];
end;

procedure TGuiListView.SetCellText(ARow, AColumn: Integer; const AValue: String);
var Row: TStringList;
begin
  if (ARow < 0) OR (ARow >= FRows.Count) OR (AColumn < 0) OR (AColumn >= ColumnCount) then Exit;
  Row:=TStringList(FRows[ARow]);
  while Row.Count <= AColumn do Row.Add('');
  Row[AColumn]:=AValue;
  if GuiSortIndex(FSortKeys, AColumn) >= 0 then ApplySort;
end;

function TGuiListView.GetColumnSortKind(AColumn: Integer): TGuiColumnSortKind;
begin
  Result:=gcskText;
  if (AColumn >= 0) AND (AColumn < FColumnSortKinds.Count) then
    Result:=TGuiColumnSortKind(NativeInt(FColumnSortKinds[AColumn]));
end;

procedure TGuiListView.SetColumnSortKind(AColumn: Integer; AValue: TGuiColumnSortKind);
begin
  if (AColumn < 0) OR (AColumn >= FColumnSortKinds.Count) then Exit;
  FColumnSortKinds[AColumn]:=Pointer(NativeInt(Ord(AValue)));
  if GuiSortIndex(FSortKeys, AColumn) >= 0 then ApplySort;
end;

procedure TGuiListView.SortByColumn(AColumn: Integer; ADirection: TGuiSortDirection);
begin
  if (AColumn < 0) OR (AColumn >= ColumnCount) then Exit;
  SortByColumns([GuiSortKey(AColumn, ADirection)]);
end;

function TGuiListView.SortKeys: TGuiSortKeys;
begin
  Result:=Copy(FSortKeys, 0, Length(FSortKeys));
end;

procedure TGuiListView.SortByColumns(const AKeys: array of TGuiSortKey);
begin
  FSortKeys:=GuiCheckedSort(AKeys, ColumnCount);
  FSortColumn:=-1;
  if Length(FSortKeys) = 0 then Exit;
  FSortColumn:=FSortKeys[0].Column;
  FSortDirection:=FSortKeys[0].Direction;
  FHeaderColumn:=FSortColumn;
  ApplySort;
end;

procedure TGuiListView.ApplySort;
var Rows, Temp: array of Pointer;
FocusRow: Pointer;
I: Integer;
  function CompareColumn(L, R: TStringList; AColumn: Integer; ADirection: TGuiSortDirection): Integer;
  var LS, RS: String;
  LN, RN: Extended;
  LC, RC: Integer;
  begin
    LS:='';
    RS:='';
    if AColumn < L.Count then LS:=L[AColumn];
    if AColumn < R.Count then RS:=R[AColumn];
    Result:=CompareText(LS, RS);
    if GetColumnSortKind(AColumn) = gcskNumber then
    begin
      Val(Trim(LS), LN, LC);
      Val(Trim(RS), RN, RC);
      if (LC = 0) AND (RC = 0) then
      begin
        Result:=0;
        if LN < RN then Result:=-1 else if LN > RN then Result:=1;
      end
      else if LC = 0 then Result:=-1 else if RC = 0 then Result:=1;
    end;
    if Assigned(FOnCompareRows) then FOnCompareRows(Self, L, R, AColumn, Result);
    if Result < 0 then Result:=-1 else if Result > 0 then Result:=1;
    if ADirection = gsdDescending then Result:=-Result;
  end;
  function Compare(L, R: TStringList): Integer;
  var K: Integer;
  begin
    Result:=0;
    for K:=0 to High(FSortKeys) do
    begin
      Result:=CompareColumn(L, R, FSortKeys[K].Column, FSortKeys[K].Direction);
      if Result <> 0 then Exit;
    end;
  end;
  procedure MergeSort(Lo, Hi: Integer);
  var Mid, L, R, K: Integer;
  begin
    if Lo >= Hi then Exit;
    Mid:=Lo + (Hi - Lo) DIV 2;
    MergeSort(Lo, Mid);
    MergeSort(Mid + 1, Hi);
    L:=Lo;
    R:=Mid + 1;
    for K:=Lo to Hi do
    begin
      if L > Mid then
      begin
        Temp[K]:=Rows[R];
        Inc(R);
      end
      else if R > Hi then
      begin
        Temp[K]:=Rows[L];
        Inc(L);
      end
      else if Compare(TStringList(Rows[L]), TStringList(Rows[R])) <= 0 then
      begin
        Temp[K]:=Rows[L];
        Inc(L);
      end
      else
      begin
        Temp[K]:=Rows[R];
        Inc(R);
      end;
    end;
    for K:=Lo to Hi do Rows[K]:=Temp[K];
  end;
begin
  HideEditor(False);
  FSelectionLink.Cancel;
  FocusRow:=nil;
  if FSelectedIndex >= 0 then FocusRow:=FRows[FSelectedIndex];
  SetLength(Rows, FRows.Count);
  SetLength(Temp, FRows.Count);
  for I:=0 to FRows.Count - 1 do Rows[I]:=FRows[I];
  MergeSort(0, High(Rows));
  for I:=0 to High(Rows) do FRows[I]:=Rows[I];
  FSelectedIndex:=FRows.IndexOf(FocusRow);
  EnsureSelectionVisible;
end;

function TGuiListView.HeaderIndexAtPoint(const APoint: TGuiPoint): Integer;
var R: TGuiRect;
I: Integer;
X, W: TGuiFloat;
begin
  Result:=-1;
  if FHeaderHeight <= 0 then Exit;
  R:=GetContentRect;
  if (APoint.Y < AbsoluteBounds.Top + 1) OR (APoint.Y >= R.Top + FHeaderHeight) then Exit;
  if Assigned(FLayout) then
  begin
    GetRowsRect;
    Exit(FLayout.Hit(APoint.X));
  end;
  X:=R.Left;
  for I:=0 to ColumnCount - 1 do
  begin
    W:=GetColumnWidth(I);
    if I = ColumnCount - 1 then W:=AbsoluteBounds.Left + AbsoluteBounds.Width - 1 - X;
    if (APoint.X >= X) AND (APoint.X < Min(X + W, AbsoluteBounds.Left + AbsoluteBounds.Width - 1)) then
    begin
      Result:=I;
      Exit;
    end;
    X:=X + W;
  end;
end;

procedure TGuiListView.ActivateColumn(AColumn: Integer; AExtend: Boolean);
begin
  if (AColumn < 0) OR (AColumn >= ColumnCount) then Exit;
  if FSortOnHeaderClick then SortByColumns(GuiSortClick(FSortKeys, AColumn, AExtend));
  FHeaderColumn:=AColumn;
  if Assigned(FOnColumnClick) then FOnColumnClick(Self, AColumn);
end;

procedure TGuiListView.SetScrollY(AValue: TGuiFloat);
begin
  if AValue < 0 then
    AValue:=0;

  if AValue > MaxScrollY then
    AValue:=MaxScrollY;

  FScrollY:=AValue;
  if Assigned(FLayout) then GetRowsRect;
  PlaceEditor;
end;

function TGuiListView.GetMaxScrollY: TGuiFloat;
var
  Rect: TGuiRect;
begin
  Rect:=GuiInflateRect(Bounds, Padding);
  Rect.Height:=Max(0, Rect.Height - FHeaderHeight);
  if Assigned(FLayout) AND (FLayout.NeedsBar(Rect.Width) OR
    ((FRows.Count * FRowHeight > Rect.Height) AND FLayout.NeedsBar(ScrollContentRect(True, True).Width))) then
    Rect.Height:=Max(0, Rect.Height - Max(12, Style.ScrollBarSize + 6));
  Result:=(FRows.Count * FRowHeight) - Rect.Height;

  if Result < 0 then
    Result:=0;
end;

function TGuiListView.GetContentRect: TGuiRect;
begin
  Result:=ScrollContentRect(MaxScrollY > 0, True);
end;

function TGuiListView.GetRowsRect: TGuiRect;
begin
  Result:=GetContentRect;
  Result.Top:=Result.Top + FHeaderHeight;
  Result.Height:=Max(0, Result.Height - FHeaderHeight);
  if Assigned(FLayout) then
  begin
    if FLayout.NeedsBar(Result.Width) then Result.Height:=Max(0, Result.Height - Max(12, Style.ScrollBarSize + 6));
    FLayout.Prepare(Result, AbsoluteBounds, Style.ScrollBarSize, Style.ClassicEdges);
  end;

  if Result.Height < 0 then
    Result.Height:=0;
end;

function TGuiListView.GetScrollBarRect: TGuiRect;
begin
  if Style.ClassicEdges then
  begin
    Result:=GuiScrollTrackRect(GuiInflateRect(AbsoluteBounds, GuiBox(2)), goVertical, Max(8, Style.ScrollBarSize), Max(2, Padding.Top + FHeaderHeight) - 2, 0);
    if Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then Result.Height:=Max(0, Result.Height - Style.ScrollBarSize);
    Exit;
  end;
  if Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then
    Result:=GuiScrollTrackRect(AbsoluteBounds, goVertical, Max(8, Style.ScrollBarSize), Max(4, Padding.Top + FHeaderHeight), Style.ScrollBarSize + 5)
  else Result:=GuiScrollTrackRect(AbsoluteBounds, goVertical, Max(8, Style.ScrollBarSize), Max(4, Padding.Top + FHeaderHeight));
end;

function TGuiListView.GetScrollThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(GetScrollBarRect, Style.ClassicEdges), GetRowsRect.Height, FRows.Count * FRowHeight, FScrollY);
end;

function TGuiListView.ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
var
  BarRect: TGuiRect;
  ThumbRect: TGuiRect;
  TrackHeight: TGuiFloat;
begin
  Result:=0;

  if MaxScrollY <= 0 then
    Exit;

  BarRect:=GetScrollBarRect;
  ThumbRect:=GetScrollThumbRect;
  TrackHeight:=GuiScrollLane(BarRect, Style.ClassicEdges).Height;
  Result:=GuiScrollOffsetFromThumbDelta(ADeltaY, TrackHeight, ThumbRect.Height, MaxScrollY);
end;

function TGuiListView.RowIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
begin
  Result:=-1;
  Rect:=FullWidthRowRect(GetRowsRect, MaxScrollY > 0);
  if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint) then Exit;

  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  if Assigned(FLayout) then Exit(FLayout.RowAt(APoint.Y, FRowHeight, FScrollY, RowCount));
  Result:=Trunc((APoint.Y - Rect.Top + FScrollY) / FRowHeight);
  if (Result < 0) OR (Result >= FRows.Count) then
    Result:=-1;
end;

procedure TGuiListView.SetColumnWidth(AIndex: Integer; AValue: TGuiFloat);
begin
  if (AIndex < 0) OR (AIndex >= FColumnWidths.Count) then Exit;
  if Assigned(FLayout) then FLayout.Width[AIndex]:=Max(32, AValue);
  FColumnWidths[AIndex]:=Pointer(NativeInt(Round(Max(32, AValue))));
  InvalidateLayout;
end;

function TGuiListView.ResizeColumnAtPoint(const APoint: TGuiPoint): Integer;
var
  I: Integer;
  Edge: TGuiFloat;
  Rect: TGuiRect;
begin
  Result:=-1;
  if NOT FColumnsResizable then Exit;
  Rect:=AbsoluteBounds;
  Rect.Height:=Max(0, Padding.Top + FHeaderHeight);
  if FHeaderHeight <= 0 then Exit;
  if NOT GuiRectContains(Rect, APoint) then Exit;
  if Assigned(FLayout) then
  begin
    GetRowsRect;
    Exit(FLayout.Hit(APoint.X, True));
  end;
  Edge:=Rect.Left + Padding.Left;
  for I:=0 to ColumnCount - 2 do
  begin
    Edge:=Edge + GetColumnWidth(I);
    if (Edge < Rect.Left + Rect.Width - 1) AND (Abs(APoint.X - Edge) <= 4) then
    begin
      Result:=I;
      Exit;
    end;
  end;
end;

function TGuiListView.HandleColumnResize(var AEvent: TGuiEvent): Boolean;
var
  Index, I: Integer;
  Limit, Width: TGuiFloat;
begin
  Result:=False;
  if (AEvent.Kind = gekCancel) OR (NOT FColumnsResizable) then
    FResizingColumn:=-1;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    Index:=ResizeColumnAtPoint(AEvent.Position);
    if Index >= 0 then
    begin
      FResizingColumn:=Index;
      FResizeStartX:=AEvent.Position.X;
      FResizeStartWidth:=GetColumnWidth(Index);
      Result:=True;
    end;
  end
  else if (AEvent.Kind = gekMouseMove) AND (FResizingColumn >= 0) then
  begin
    if FResizingColumn >= ColumnCount then
    begin
      FResizingColumn:=-1;
      Exit;
    end;
    Width:=FResizeStartWidth + AEvent.Position.X - FResizeStartX;
    Limit:=Bounds.Width - 2 - Padding.Left - 32;
    for I:=0 to FResizingColumn - 1 do Limit:=Limit - GetColumnWidth(I);
    for I:=FResizingColumn + 1 to ColumnCount - 2 do Limit:=Limit - GetColumnWidth(I);
    if Assigned(FLayout) then SetColumnWidth(FResizingColumn, Width)
    else SetColumnWidth(FResizingColumn, Min(Width, Max(32, Limit)));
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND
    (FResizingColumn >= 0) then
  begin
    FResizingColumn:=-1;
    Result:=True;
  end;
  if Result then AEvent.Handled:=True;
end;

procedure TGuiListView.PaintSelf(ACanvas: TGuiCanvas);
var
  CaptionRect: TGuiRect;
  ArrowX, ArrowY, ArrowSign: TGuiFloat;
  I: Integer;
  Column, Slot, N, FixedRows, First, Last, RowSlot, Rank: Integer;
  ColumnLeft: TGuiFloat;
  Rect: TGuiRect;
  HeaderRect, HeaderSurface: TGuiRect;
  HeaderRadius: TGuiFloat;
  ColumnRect: TGuiRect;
  RowsRect: TGuiRect;
  RowRect: TGuiRect;
  BarRect: TGuiRect;
  ThumbRect: TGuiRect;
  Row: TStringList;
  TextValue: String;
  Ink: TGuiColor;
  Selected: Boolean;
  States: TGuiControlVisualStates;
begin
  SetScrollY(FScrollY);
  States:=[gcvsNormal];
  if Focused then
    Include(States, gcvsFocused);

  if NOT Enabled then
    Include(States, gcvsDisabled);

  ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), AbsoluteBounds, Style.CornerRadius);

  Rect:=GetContentRect;
  HeaderRect:=FullWidthRowRect(GuiRect(Rect.Left, Rect.Top, Rect.Width, FHeaderHeight));
  { Attach the header to the frame, not to the padded row viewport.
    Preserve its bottom edge so row and scrollbar geometry stay aligned. }
  HeaderRect.Top:=AbsoluteBounds.Top + 1 + Ord(Style.ClassicEdges);
  HeaderRect.Height:=Max(0, Rect.Top + FHeaderHeight - HeaderRect.Top);
  if FHeaderHeight <= 0 then HeaderRect.Height:=0;
  ACanvas.PushClipRect(HeaderRect);
  try
  HeaderRadius:=Max(0, Min(Style.CornerRadius,
    Min(AbsoluteBounds.Width, AbsoluteBounds.Height) / 2) - 1);
  HeaderSurface:=HeaderRect;
  { Clip off the lower rounding: the header shares only the frame's top corners. }
  HeaderSurface.Height:=HeaderSurface.Height + HeaderRadius * 2;
  if Style.HeaderBackground.Kind <> gdkNone then
    ACanvas.DrawSurface(Style.HeaderBackground, HeaderSurface, HeaderRadius)
  else
    ACanvas.DrawSurface(Style.HoverBackground, HeaderSurface, HeaderRadius);
  if HeaderRect.Height > 0 then
    ACanvas.FillRect(GuiRect(HeaderRect.Left, HeaderRect.Top + HeaderRect.Height - 1,
      HeaderRect.Width, 1), Style.BorderColor);

  ColumnLeft:=Rect.Left;
  N:=ColumnCount;
  if Assigned(FLayout) then N:=FLayout.ShownCount;
  for Slot:=0 to N - 1 do
  begin
    Column:=Slot;
    if Assigned(FLayout) then
    begin
      Column:=FLayout.Shown[Slot];
      ColumnRect:=FLayout.Cell(Column, HeaderRect.Top, HeaderRect.Height);
      ACanvas.PushClipRect(FLayout.Clip(Column, ColumnRect));
    end
    else ColumnRect:=GuiRect(ColumnLeft, HeaderRect.Top, GetColumnWidth(Column), HeaderRect.Height);
    try
    if Assigned(FLayout) then ColumnLeft:=ColumnRect.Left
    else if Column = FColumns.Count - 1 then
      ColumnRect.Width:=Max(0, HeaderRect.Left + HeaderRect.Width - ColumnLeft)
    else
      ColumnRect.Width:=Max(0, Min(ColumnRect.Width, HeaderRect.Left + HeaderRect.Width - ColumnLeft));
    if ColumnRect.Width <= 0 then Break;
    if Style.ClassicEdges then GuiDrawClassicEdge(ACanvas, ColumnRect, FPressedColumn = Column)
    else if (Column < FColumns.Count - 1) AND
      (ColumnRect.Left + ColumnRect.Width < HeaderRect.Left + HeaderRect.Width) then
      ACanvas.FillRect(GuiRect(ColumnRect.Left + ColumnRect.Width - 1, ColumnRect.Top, 1, ColumnRect.Height), Style.BorderColor);
    if (Column = FResizingColumn) OR
      (Assigned(Context) AND (Context.HoveredControl = Self) AND
       (Column = ResizeColumnAtPoint(Context.MousePosition))) then
      ACanvas.FillRect(GuiRect(ColumnRect.Left + ColumnRect.Width - 2, ColumnRect.Top + 2,
        2, Max(0, ColumnRect.Height - 4)), Style.ScrollPressedColor);
    ACanvas.PushClipRect(GuiInflateRect(ColumnRect, GuiBoxLTRB(1, 1, 1, 1)));
    try
      CaptionRect:=GuiInflateRect(ColumnRect, GuiBoxLTRB(8, 2, 8, 2));
      Rank:=GuiSortIndex(FSortKeys, Column);
      if Rank >= 0 then
      begin
        CaptionRect.Width:=Max(0, CaptionRect.Width - 16);
        if Length(FSortKeys) > 1 then
        begin
          CaptionRect.Width:=Max(0, CaptionRect.Width - 14);
          DrawControlText(ACanvas, IntToStr(Rank + 1), GuiRect(ColumnRect.Left + ColumnRect.Width - 34,
            ColumnRect.Top, 14, ColumnRect.Height), Style.DisabledTextColor, ghtaCenter);
        end;
        ArrowX:=ColumnRect.Left + ColumnRect.Width - 13;
        ArrowY:=ColumnRect.Top + ColumnRect.Height / 2;
        ArrowSign:=1;
        if FSortKeys[Rank].Direction = gsdDescending then ArrowSign:=-1;
        ACanvas.DrawLine(GuiPoint(ArrowX - 3, ArrowY + 2 * ArrowSign),
          GuiPoint(ArrowX, ArrowY - 2 * ArrowSign), 1.5, Style.TextColor);
        ACanvas.DrawLine(GuiPoint(ArrowX, ArrowY - 2 * ArrowSign),
          GuiPoint(ArrowX + 3, ArrowY + 2 * ArrowSign), 1.5, Style.TextColor);
      end;
      if Focused AND FocusVisible AND (Column = FHeaderColumn) then
        ACanvas.FillRect(GuiRect(ColumnRect.Left + 5, ColumnRect.Top + ColumnRect.Height - 3,
          Max(0, ColumnRect.Width - 10), 2), Style.ScrollPressedColor);
      DrawControlText(ACanvas, FColumns[Column], CaptionRect, Style.TextColor, ghtaLeft, gvtaCenter);
    finally
      ACanvas.PopClipRect;
    end;
    ColumnLeft:=ColumnLeft + ColumnRect.Width;
    finally
      if Assigned(FLayout) then ACanvas.PopClipRect;
    end;
  end;

  finally
    ACanvas.PopClipRect;
  end;

  RowsRect:=GetRowsRect;
  if OverlayScrollBars AND Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then
    RowsRect.Height:=Max(0, AbsoluteBounds.Top + AbsoluteBounds.Height - Padding.Bottom - RowsRect.Top);
  ACanvas.PushClipRect(FullWidthRowRect(RowsRect, MaxScrollY > 0));
  try
    FixedRows:=0;
    if Assigned(FLayout) then FixedRows:=Round(FLayout.FrozenHeight(RowCount, FRowHeight) / FRowHeight);
    First:=Max(0, Floor(FScrollY / Max(1, FRowHeight)));
    Last:=Min(RowCount - 1, Ceil((FScrollY + RowsRect.Height) / Max(1, FRowHeight)) - 1);
    for RowSlot:=0 to Last - First do
    begin
      I:=RowSlot;
      if I >= FixedRows then Inc(I, First);
      RowRect:=GuiRect(RowsRect.Left, RowsRect.Top + (I * FRowHeight - FScrollY), RowsRect.Width, FRowHeight);
      if Assigned(FLayout) then
      begin
        RowRect.Top:=FLayout.RowTop(I, FRowHeight, FScrollY);
        ACanvas.PushClipRect(FullWidthRowRect(FLayout.RowClip(I, RowCount, FRowHeight, RowsRect.Height)));
      end;
      try

      Selected:=GetRowSelected(I);
      Ink:=GuiResolveTextColor(Style, States);
      if Selected AND Style.ClassicEdges then
      begin
        ACanvas.FillRect(FullWidthRowRect(RowRect), Style.FocusedBorderColor);
        Ink:=GuiColor(255, 255, 255);
      end else
        PaintItemBackground(ACanvas, FullWidthRowRect(RowRect), Selected);
      if (I = FSelectedIndex) AND Focused AND FocusVisible AND (Style.FocusWidth > 0) then
      begin
        if Style.ClassicEdges then GuiClassicFocus(ACanvas, RowRect, Ink)
        else GuiPaintFocusIndicator(ACanvas, FullWidthRowRect(RowRect), Style);
      end;
      ACanvas.PushClipRect(RowsRect);
      try

      Row:=TStringList(FRows[I]);
      ColumnLeft:=RowsRect.Left;
      for Slot:=0 to N - 1 do
      begin
        Column:=Slot;
        if Assigned(FLayout) then
        begin
          Column:=FLayout.Shown[Slot];
          ColumnRect:=FLayout.Cell(Column, RowRect.Top, RowRect.Height);
          ACanvas.PushClipRect(FLayout.Clip(Column, ColumnRect));
        end
        else ColumnRect:=GuiRect(ColumnLeft, RowRect.Top, GetColumnWidth(Column), RowRect.Height);
        try
        if (Column = FColumns.Count - 1) AND NOT Assigned(FLayout) then
          ColumnRect.Width:=Max(0, RowsRect.Left + RowsRect.Width - ColumnLeft)
        else
          ACanvas.FillRect(GuiRect(ColumnRect.Left + ColumnRect.Width - 1, ColumnRect.Top, 1, ColumnRect.Height), Style.BorderColor);
        TextValue:='';
        if Column < Row.Count then
          TextValue:=Row[Column];

        ACanvas.PushClipRect(GuiInflateRect(ColumnRect, GuiBoxLTRB(1, 1, 1, 1)));
        try
          DrawControlText(ACanvas, TextValue, GuiInflateRect(ColumnRect, GuiBoxLTRB(8, 2, 8, 2)), Ink, ghtaLeft, gvtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
        ColumnLeft:=ColumnLeft + ColumnRect.Width;
        finally
          if Assigned(FLayout) then ACanvas.PopClipRect;
        end;
      end;
      finally
        ACanvas.PopClipRect;
      end;
      finally
        if Assigned(FLayout) then ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;

  if Assigned(FLayout) then
  begin
    FLayout.Paint(ACanvas, Self, RowsRect.Height);
    if FLayout.MaxScrollX > 0 then PaintScrollBar(ACanvas, FLayout.Track, FLayout.Thumb, goHorizontal, FLayout.Dragging, OverlayScrollBars);
  end;
  if FInvalid AND Editing then ACanvas.DrawBorder(GuiInflateRect(FEditor.AbsoluteBounds, GuiBox(-1)), 1, GuiColor(249, 86, 74));
  FSelectionLink.Paint(ACanvas, GetRowsRect, FScrollY, Style.CheckedBorderColor);
  if MaxScrollY > 0 then
  begin
    BarRect:=GetScrollBarRect;
    ThumbRect:=GetScrollThumbRect;
    PaintScrollBar(ACanvas, BarRect, ThumbRect, goVertical, FDraggingScrollBar, OverlayScrollBars);
  end;

  DrawControlBorder(ACanvas, AbsoluteBounds, GuiResolveBorderColor(Style, States));

  if Focused AND FocusVisible AND (NOT Style.ClassicEdges OR (FSelectedIndex < 0)) then
    GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

function TGuiListView.SelectionArea: TGuiSelectionArea;
begin
  Result:=GuiSelectionRows(GetRowsRect, FRowHeight, FScrollY, RowCount);
  if Assigned(FLayout) then Result.FFrozen:=FLayout.FrozenHeight(RowCount, FRowHeight);
end;

procedure TGuiListView.UpdateInteraction(AStage: TGuiInteractionStage);
begin
  inherited;
  if (AStage = gisMotion) AND FSelectionLink.Dragging then
    FSelectionLink.Tick(SelectionArea, FScrollY, MaxScrollY);
end;

procedure TGuiListView.HandleEvent(var AEvent: TGuiEvent);
var
  Index, Step, Col: Integer;
  PreviousScroll: TGuiFloat;
begin
  inherited HandleEvent(AEvent);
  if Assigned(FLayout) then
  begin
    GetRowsRect;
    if FLayout.Handle(AEvent) then
    begin
      FPressedColumn:=-1;
      Exit;
    end;
  end;
  if FSelectionLink.Handle(AEvent, SelectionArea, FScrollY) then Exit;
  if HandleColumnResize(AEvent) then Exit;
  if AEvent.Kind = gekCancel then
  begin
    FDraggingScrollBar:=False;
    FPressedColumn:=-1;
  end;

  case AEvent.Kind of
    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      FExtendSort:=gemShift IN AEvent.Modifiers;
      FPressedColumn:=HeaderIndexAtPoint(AEvent.Position);
      if FPressedColumn >= 0 then
      begin
        if Assigned(FLayout) then FLayout.BeginMove(FPressedColumn, AEvent.Position.X);
        AEvent.Handled:=True;
        Exit;
      end;
      if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, AEvent.Position) then
      begin
        if Style.ClassicEdges AND NOT GuiRectContains(GetScrollThumbRect, AEvent.Position) then
        begin
          SetScrollY(FScrollY + GuiScrollStep(GetScrollBarRect, GetScrollThumbRect, AEvent.Position, FRowHeight, GetRowsRect.Height));
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT GuiRectContains(GetScrollThumbRect, AEvent.Position) then
          SetScrollY(FScrollY + ScrollFromThumbDelta(AEvent.Position.Y - (GetScrollThumbRect.Top + (GetScrollThumbRect.Height / 2))));

        FDraggingScrollBar:=True;
        FDragStartY:=AEvent.Position.Y;
        FDragStartScrollY:=FScrollY;
        AEvent.Handled:=True;
      end else
      begin
        Index:=RowIndexAtPoint(AEvent.Position);
        if FEditable AND (Index >= 0) AND (AEvent.Clicks >= 2) then
        begin
          Col:=HeaderIndexAtPoint(GuiPoint(AEvent.Position.X, AbsoluteBounds.Top + 2));
          AEvent.Handled:=BeginEdit(Index, Col);
          Exit;
        end;
        FSelectionLink.Start(AEvent, GetRowsRect, FScrollY);
        if Index >= 0 then
        begin
          SelectIndex(Index, gemShift IN AEvent.Modifiers, gemCtrl IN AEvent.Modifiers, False);
          AEvent.Handled:=True;
        end;
      end;
    end;

    gekMouseMove:
    begin
      if FDraggingScrollBar then
      begin
        SetScrollY(FDragStartScrollY + ScrollFromThumbDelta(AEvent.Position.Y - FDragStartY));
        AEvent.Handled:=True;
      end;
    end;

    gekMouseUp:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      if FPressedColumn >= 0 then
      begin
        Index:=FPressedColumn;
        FPressedColumn:=-1;
        AEvent.Handled:=True;
        if HeaderIndexAtPoint(AEvent.Position) = Index then ActivateColumn(Index, FExtendSort OR (gemShift IN AEvent.Modifiers));
        Exit;
      end;
      if FDraggingScrollBar then
      begin
        FDraggingScrollBar:=False;
        AEvent.Handled:=True;
      end;
    end;

    gekMouseWheel:
    begin
      PreviousScroll:=FScrollY;
      SetScrollY(FScrollY - (AEvent.Delta.Y * FRowHeight * 3));
      AEvent.Handled:=PreviousScroll <> FScrollY;
    end;

    gekKeyDown:
    begin
      if FEditable AND (AEvent.KeyCode = $4000003B) then
      begin
        AEvent.Handled:=BeginEdit(FSelectedIndex, Max(0, FHeaderColumn));
        Exit;
      end;
      if gemAlt IN AEvent.Modifiers then
      begin
        case AEvent.KeyCode of
          $40000050: FHeaderColumn:=Max(0, FHeaderColumn - 1);
          $4000004F: FHeaderColumn:=Min(ColumnCount - 1, FHeaderColumn + 1);
          $40000052: SortByColumn(FHeaderColumn, gsdAscending);
          $40000051: SortByColumn(FHeaderColumn, gsdDescending);
          13: ActivateColumn(FHeaderColumn);
        else Exit;
        end;
        AEvent.Handled:=True;
        Exit;
      end;
      if (gemCtrl IN AEvent.Modifiers) AND (AEvent.KeyCode IN [65, 97]) AND (FMultiSelect OR Assigned(Selection)) then
      begin
        AEvent.Handled:=True;
        SelectAll;
        Exit;
      end;
      Index:=FSelectedIndex;
      Step:=Max(1, Floor(GetRowsRect.Height / Max(1, FRowHeight)));
      case AEvent.KeyCode of
        $40000052: Index:=Max(0, Index - 1);
        $40000051: Index:=Min(FRows.Count - 1, Index + 1);
        $4000004A: Index:=0;
        $4000004D: Index:=FRows.Count - 1;
        $4000004B: Index:=Max(0, Index - Step);
        $4000004E: Index:=Min(FRows.Count - 1, Index + Step);
        32: ;
      else Exit;
      end;
      AEvent.Handled:=True;
      SelectIndex(Index, gemShift IN AEvent.Modifiers,
        (gemCtrl IN AEvent.Modifiers) AND
          ((AEvent.KeyCode = 32) OR (gemShift IN AEvent.Modifiers)),
        (gemCtrl IN AEvent.Modifiers) AND NOT (gemShift IN AEvent.Modifiers) AND
          (AEvent.KeyCode <> 32));
    end;
  end;
end;

constructor TGuiItemTemplate.Create;
begin
  inherited Create;
  Title:='';
  Subtitle:='';
  DetailText:='';
  Icon:=GuiEmptyDrawable;
  ShowSwatch:=False;
  SwatchColor:=GuiColor(118, 214, 180);
  Selected:=False;
  Padding:=GuiBoxLTRB(8, 6, 8, 6);
end;

procedure TGuiItemTemplate.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  ContentRect: TGuiRect;
  IconRect: TGuiRect;
  TextLeft: TGuiFloat;
  States: TGuiControlVisualStates;
begin
  States:=[gcvsNormal];
  if Hovered then
    Include(States, gcvsHovered);
  if Pressed then
    Include(States, gcvsPressed);
  if Selected then
    Include(States, gcvsChecked);
  if NOT Enabled then
    Include(States, gcvsDisabled);

  Rect:=AbsoluteBounds;
  ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), Rect, Style.CornerRadius);
  DrawControlBorder(ACanvas, Rect, GuiResolveBorderColor(Style, States));

  ContentRect:=GuiInflateRect(Rect, Padding);
  TextLeft:=ContentRect.Left;

  if ShowSwatch then
  begin
    ACanvas.FillRect(GuiRect(ContentRect.Left, ContentRect.Top + 4, 14, 14), SwatchColor);
    TextLeft:=TextLeft + 22;
  end else
  if Icon.Kind <> gdkNone then
  begin
    IconRect:=GuiRect(ContentRect.Left, ContentRect.Top + ((ContentRect.Height - 28) / 2), 28, 28);
    ACanvas.DrawDrawable(Icon, IconRect);
    TextLeft:=TextLeft + 36;
  end;

  DrawControlText(ACanvas, Title, GuiRect(TextLeft, ContentRect.Top, ContentRect.Width - (TextLeft - ContentRect.Left) - 78, 20),
    GuiResolveTextColor(Style, States), ghtaLeft, gvtaCenter);

  if Subtitle <> '' then
    DrawControlText(ACanvas, Subtitle, GuiRect(TextLeft, ContentRect.Top + 20, ContentRect.Width - (TextLeft - ContentRect.Left) - 78, 18),
      Style.DisabledTextColor, ghtaLeft, gvtaCenter);

  if DetailText <> '' then
    DrawControlText(ACanvas, DetailText, GuiRect(ContentRect.Left + ContentRect.Width - 76, ContentRect.Top, 76, ContentRect.Height),
      GuiResolveTextColor(Style, States), ghtaRight, gvtaCenter);
end;

constructor TGuiCheckListBox.Create;
begin
  inherited;
  FPendingItem:=-1;
  Bounds:=GuiRect(0,0,240,180);
end;

function TGuiCheckListBox.CreateItems: TStringList;
begin
  Result:=TGuiStateStrings.Create;
end;

procedure TGuiCheckListBox.ItemsChanged(Sender: TObject);
begin
  Inc(FItemRevision);
  FPendingItem:=-1;
  inherited;
end;

function TGuiCheckListBox.GetState(AIndex: Integer): TGuiCheckBoxState;
begin
  Result:=TGuiCheckBoxState(TGuiStateStrings(Items).ItemState[AIndex] AND 3);
end;

procedure TGuiCheckListBox.SetState(AIndex: Integer; AValue: TGuiCheckBoxState);
var Flags: Integer;
begin
  if (Ord(AValue)<0) OR (Ord(AValue)>Ord(gcbGrayed)) then raise EArgumentException.Create('Invalid row check state');
  Flags:=TGuiStateStrings(Items).ItemState[AIndex];
  if (Flags AND 3)=Ord(AValue) then Exit;
  TGuiStateStrings(Items).ItemState[AIndex]:=(Flags AND NOT 3) OR Ord(AValue);
  if Assigned(FOnCheck) then FOnCheck(Self,AIndex);
end;

function TGuiCheckListBox.GetChecked(AIndex: Integer): Boolean;
begin
  Result:=State[AIndex]=gcbChecked;
end;

procedure TGuiCheckListBox.SetChecked(AIndex: Integer; AValue: Boolean);
begin
  if AValue then State[AIndex]:=gcbChecked else State[AIndex]:=gcbUnchecked;
end;

function TGuiCheckListBox.GetItemEnabled(AIndex: Integer): Boolean;
begin
  Result:=NOT IsSeparator(AIndex) AND ((TGuiStateStrings(Items).ItemState[AIndex] AND 4) = 0);
end;

procedure TGuiCheckListBox.SetItemEnabled(AIndex: Integer; AValue: Boolean);
var Flags: Integer;
begin
  Flags:=TGuiStateStrings(Items).ItemState[AIndex];
  if AValue then Flags:=Flags AND NOT 4 else Flags:=Flags OR 4;
  TGuiStateStrings(Items).ItemState[AIndex]:=Flags;
end;

function TGuiCheckListBox.NextCheckState(AIndex: Integer): TGuiCheckBoxState;
begin
  case State[AIndex] of
    gcbChecked: Result:=gcbUnchecked;
    gcbGrayed: Result:=gcbChecked;
    else if AllowGrayed then Result:=gcbGrayed else Result:=gcbChecked;
  end;
end;

procedure TGuiCheckListBox.ToggleCheck(AIndex: Integer);
begin
  if Enabled AND ItemEnabled[AIndex] then State[AIndex]:=NextCheckState(AIndex);
end;

function TGuiCheckListBox.IndicatorSize: TGuiSize;
begin
  if Style.ClassicEdges then Result:=GuiSize(13, 13) else Result:=GuiSize(18,18);
end;

procedure TGuiCheckListBox.PaintCheckIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  AState: TGuiCheckBoxState; AEnabled: Boolean);
var Color: TGuiColor;
begin
  if Style.ClassicEdges then
  begin
    GuiClassicChoice(ACanvas, ARect, False, AState = gcbChecked, AState = gcbGrayed, AEnabled, False);
    Exit;
  end;
  Color:=GuiMixColor(Style.BorderColor, Style.DisabledTextColor, 0.56);
  if AState<>gcbUnchecked then Color:=Style.CheckedBorderColor;
  if NOT AEnabled then Color:=Style.DisabledTextColor;
  if AEnabled AND (AState = gcbChecked) then ACanvas.FillRoundedRect(ARect, Min(4, Style.CornerRadius), Style.CheckedBackgroundColor);
  ACanvas.DrawRoundedBorder(ARect,Min(4,Style.CornerRadius),Max(1,Style.BorderWidth),Color);
  if AState=gcbChecked then ACanvas.DrawCheckMark(GuiInflateRect(ARect,GuiBox(4)),Color)
  else if AState=gcbGrayed then
    ACanvas.FillRoundedRect(GuiRect(ARect.Left+4,ARect.Top+8,10,2),1,Color);
end;

function TGuiCheckListBox.CanEditCaption(AIndex: Integer): Boolean;
begin
  Result:=inherited CanEditCaption(AIndex) AND ItemEnabled[AIndex];
end;

function TGuiCheckListBox.CaptionBounds(AIndex: Integer): TGuiRect;
begin
  Result:=GuiInflateRect(inherited CaptionBounds(AIndex), GuiBoxLTRB(IndicatorSize.Width + 10, 0, 0, 0));
end;

procedure TGuiCheckListBox.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var Size: TGuiSize;
R: TGuiRect;
Active: Boolean;
Color: TGuiColor;
begin
  Size:=IndicatorSize;
  Active:=Enabled AND ItemEnabled[AIndex];
  R:=GuiRect(ARect.Left+8,ARect.Top+(ARect.Height-Size.Height)/2,Size.Width,Size.Height);
  if Style.ClassicEdges AND FPaintingSelected then ACanvas.FillRect(ARect, Style.FocusedBorderColor);
  PaintCheckIndicator(ACanvas,R,State[AIndex],Active);
  if IsEditingItem(AIndex) then Exit;
  Color:=Style.TextColor;
  if Style.ClassicEdges AND FPaintingSelected then Color:=GuiColor(255, 255, 255);
  if NOT Active then Color:=Style.DisabledTextColor;
  DrawControlText(ACanvas,Items[AIndex],GuiInflateRect(ARect,GuiBoxLTRB(Size.Width+16,2,8,2)),Color,ghtaLeft,gvtaCenter);
end;

procedure TGuiCheckListBox.HandleEvent(var AEvent: TGuiEvent);
var Index,Revision: Integer;
  Guard: TListEventGuard;
begin
  BeginListEvent(Guard);
  try
  if NOT Enabled OR (AEvent.Kind IN [gekCancel,gekBlur,gekKeyDown,gekMouseWheel]) then FPendingItem:=-1;
  if Enabled AND (AEvent.Kind=gekKeyDown) AND ((AEvent.KeyCode=32) OR (AEvent.KeyCode=13)) then
  begin
    FPendingItem:=-1;
    if SelectedIndex>=0 then ToggleCheck(SelectedIndex);
    AEvent.Handled:=True;
    Exit;
  end;
  if Enabled AND (AEvent.Kind=gekMouseDown) AND (AEvent.Button=gmbLeft) then
  begin
    Index:=ItemIndexAtPoint(AEvent.Position);
    Revision:=FItemRevision;
    FPendingItem:=-1;
    inherited;
    if NOT Guard.Alive then Exit;
    if NOT FDraggingScrollBar AND (Revision=FItemRevision) AND (Index>=0) then FPendingItem:=Index;
    Exit;
  end;
  if (AEvent.Kind=gekMouseUp) AND (AEvent.Button=gmbLeft) then
  begin
    Index:=FPendingItem;
    Revision:=FItemRevision;
    FPendingItem:=-1;
    inherited;
    if NOT Guard.Alive then Exit;
    if Enabled AND NOT FSuppressRowClick AND (Revision=FItemRevision) AND (Index>=0) AND (Index<Items.Count) AND
      (ItemIndexAtPoint(AEvent.Position)=Index) AND
      NOT ((MaxScrollY>0) AND GuiRectContains(GetScrollBarRect,AEvent.Position)) then
    begin
      ToggleCheck(Index);
      AEvent.Handled:=True;
    end;
    Exit;
  end;
  inherited;
    if NOT Guard.Alive then Exit;
  finally
    if Guard.Alive then EndListEvent(Guard);
  end;
end;

constructor TGuiSwitchListBox.Create;
begin
  inherited;
  FSwitchItem:=-1;
  FPaintItem:=-1;
end;

procedure TGuiSwitchListBox.ItemsChanged(Sender: TObject);
begin
  FSwitchItem:=-1;
  FSwitchDragging:=False;
  inherited;
end;

function TGuiSwitchListBox.IndicatorSize: TGuiSize;
begin
  Result:=GuiSize(40,20);
end;

function TGuiSwitchListBox.NextCheckState(AIndex: Integer): TGuiCheckBoxState;
begin
  if Checked[AIndex] then Result:=gcbUnchecked else Result:=gcbChecked;
end;

function TGuiSwitchListBox.GetThumbPosition(AIndex: Integer): TGuiFloat;
begin
  if State[AIndex]=gcbGrayed then Result:=0.5 else Result:=Ord(Checked[AIndex]);
  if (AIndex=FSwitchItem) AND FSwitchDragging AND Enabled then Result:=FSwitchPosition;
end;

function TGuiSwitchListBox.ItemTrackRect(AIndex: Integer): TGuiRect;
var R: TGuiRect;
S: TGuiSize;
begin
  R:=GetContentRect;
  S:=IndicatorSize;
  Result:=GuiRect(R.Left+8,R.Top+AIndex*Max(1,ItemHeight)-ScrollY+
    (Max(1,ItemHeight)-S.Height)/2,S.Width,S.Height);
end;

procedure TGuiSwitchListBox.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
begin
  FPaintItem:=AIndex;
  try
    inherited;
  finally
    FPaintItem:=-1;
  end;
end;

procedure TGuiSwitchListBox.PaintCheckIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  AState: TGuiCheckBoxState; AEnabled: Boolean);
var States: TGuiControlVisualStates;
Thumb: TGuiRect;
Diameter: TGuiFloat;
begin
  States:=[gcvsNormal];
  if AState<>gcbUnchecked then Include(States,gcvsChecked);
  if NOT AEnabled then Include(States,gcvsDisabled);
  ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style,States),ARect,ARect.Height/2);
  ACanvas.DrawRoundedBorder(ARect,ARect.Height/2,Max(1,Style.BorderWidth),GuiResolveBorderColor(Style,States));
  Diameter:=Max(0,ARect.Height-6);
  Thumb:=GuiRect(ARect.Left+3+GetThumbPosition(FPaintItem)*(ARect.Width-ARect.Height),
    ARect.Top+3,Diameter,Diameter);
  ACanvas.FillRoundedRect(Thumb,Diameter/2,GuiResolveTextColor(Style,States));
end;

procedure TGuiSwitchListBox.HandleEvent(var AEvent: TGuiEvent);
var Index,Revision: Integer;
Position: TGuiFloat;
R: TGuiRect;
  Guard: TListEventGuard;
begin
  BeginListEvent(Guard);
  try
  if NOT Enabled OR (AEvent.Kind IN [gekCancel,gekBlur,gekKeyDown,gekMouseWheel]) then
  begin
    FSwitchItem:=-1;
    FSwitchDragging:=False;
  end;
  if Enabled AND (AEvent.Kind=gekKeyDown) AND
    ((AEvent.KeyCode=$40000050) OR (AEvent.KeyCode=$4000004F)) then
  begin
    FPendingItem:=-1;
    if (SelectedIndex>=0) AND ItemEnabled[SelectedIndex] then Checked[SelectedIndex]:=AEvent.KeyCode=$4000004F;
    AEvent.Handled:=True;
    Exit;
  end;
  if (AEvent.Kind=gekMouseUp) AND (AEvent.Button=gmbLeft) AND FSwitchDragging AND (FSwitchItem>=0) then
  begin
    Index:=FSwitchItem;
    Revision:=FItemRevision;
    R:=ItemTrackRect(Index);
    Position:=EnsureRange(FSwitchStartPosition+(AEvent.Position.X-FSwitchStartX)/Max(1,R.Width-R.Height),0,1);
    FPendingItem:=-1;
    FSwitchItem:=-1;
    FSwitchDragging:=False;
    inherited;
    if NOT Guard.Alive then Exit;
    if Enabled AND (Revision=FItemRevision) AND (Index<Items.Count) AND ItemEnabled[Index] then Checked[Index]:=Position>=0.5;
    AEvent.Handled:=True;
    Exit;
  end;
  inherited;
    if NOT Guard.Alive then Exit;
  if NOT Enabled then Exit;
  if (AEvent.Kind=gekMouseDown) AND (AEvent.Button=gmbLeft) then
  begin
    FSwitchItem:=-1;
    FSwitchDragging:=False;
    Index:=FPendingItem;
    if (Index>=0) AND ItemEnabled[Index] AND GuiRectContains(ItemTrackRect(Index),AEvent.Position) then
    begin
      CancelRowDrag;
      FSwitchStartPosition:=GetThumbPosition(Index);
      FSwitchItem:=Index;
      FSwitchStartX:=AEvent.Position.X;
    end;
  end
  else if (AEvent.Kind=gekMouseMove) AND (FSwitchItem>=0) then
  begin
    if Abs(AEvent.Position.X-FSwitchStartX)>3 then FSwitchDragging:=True;
    if FSwitchDragging then
    begin
      R:=ItemTrackRect(FSwitchItem);
      FSwitchPosition:=EnsureRange(FSwitchStartPosition+(AEvent.Position.X-FSwitchStartX)/Max(1,R.Width-R.Height),0,1);
      AEvent.Handled:=True;
    end;
  end
  else if (AEvent.Kind=gekMouseUp) AND (AEvent.Button=gmbLeft) then
  begin
    FSwitchItem:=-1;
    FSwitchDragging:=False;
  end;
  finally
    if Guard.Alive then EndListEvent(Guard);
  end;
end;

constructor TGuiWheelPicker.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0,0,160,180);
  Padding:=GuiBox(4);
  FFlickEnabled:=True;
  FDeceleration:=20;
  FSettleDuration:=150;
  FVisibleItemCount:=5;
  FItemIndex:=-1;
  FItems:=TStringList.Create;
  FItems.OnChange:=ItemsChanged;
end;

destructor TGuiWheelPicker.Destroy;
var Guard: PWheelEventGuard;
begin
  Guard:=FWheelEventGuard;
  while Guard<>nil do
  begin
    Guard^.Alive:=False;
    Guard:=Guard^.Previous;
  end;
  FItems.Free;
  inherited;
end;

function TGuiWheelPicker.AddItem(const AText: String): Integer;
begin
  Result:=FItems.Add(AText);
end;

procedure TGuiWheelPicker.CancelMotion;
begin
  Inc(FMotionRevision);
  FAnimating:=False;
  FVelocity:=0;
  FPointerDown:=False;
  FDragging:=False;
  Pressed:=False;
  FPosition:=Max(0,FItemIndex);
end;

function TGuiWheelPicker.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

function TGuiWheelPicker.GetMoving: Boolean;
begin
  Result:=FDragging OR FAnimating;
end;

procedure TGuiWheelPicker.SetFlickEnabled(AValue: Boolean);
begin
  CancelMotion;
  FFlickEnabled:=AValue;
end;

procedure TGuiWheelPicker.SetDeceleration(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue<=0) then
    raise EArgumentException.Create('Wheel deceleration must be finite and positive');
  CancelMotion;
  FDeceleration:=AValue;
end;

procedure TGuiWheelPicker.SetSettleDuration(AValue: Cardinal);
begin
  CancelMotion;
  FSettleDuration:=AValue;
end;

procedure TGuiWheelPicker.SampleVelocity(ADelta: Double);
var NowValue,Elapsed: UInt64;
begin
  NowValue:=AnimationTime;
  if NowValue<FSampleTime then FVelocity:=0
  else
  begin
    Elapsed:=NowValue-FSampleTime;
    if Elapsed>120 then FVelocity:=0
    else if (Elapsed>0) AND (ADelta<>0) then FVelocity:=EnsureRange(ADelta*1000/Elapsed,-60,60);
  end;
  if ADelta<>0 then FSampleTime:=NowValue;
end;

procedure TGuiWheelPicker.StartMotion;
begin
  if NOT FFlickEnabled OR (Abs(FVelocity)<0.2) then FVelocity:=0;
  FStartPosition:=FPosition;
  FStartVelocity:=FVelocity;
  FMotionStart:=AnimationTime;
  FAnimating:=(FStartVelocity<>0) OR (Abs(FPosition-Floor(FPosition+0.5))>0.0001);
  if FAnimating then UpdateMotion;
end;

procedure TGuiWheelPicker.UpdateMotion;
var Ancestor: TGuiControl;
NowValue: UInt64;
  Elapsed,StopTime,Time,Distance,NewPosition,StoppedPosition,Fraction,Direction: Double;
  Finished: Boolean;
begin
  if NOT FAnimating then Exit;
  Ancestor:=Self;
  while Assigned(Ancestor) do
  begin
    if NOT Ancestor.Enabled OR NOT Ancestor.Visible then
    begin
      CancelMotion;
      Exit;
    end;
    Ancestor:=Ancestor.Parent;
  end;
  if Assigned(Context) AND Assigned(Context.ModalControl) AND
    NOT Context.ControlContains(Context.ModalControl,Self) then
    begin
      CancelMotion;
      Exit;
    end;
  NowValue:=AnimationTime;
  if NowValue<FMotionStart then
  begin
    CancelMotion;
    Exit;
  end;
  Elapsed:=(NowValue-FMotionStart)/1000;
  StopTime:=Abs(FStartVelocity)/FDeceleration;
  Direction:=1;
  if FStartVelocity<0 then Direction:=-1;
  Time:=Min(Elapsed,StopTime);
  Distance:=Abs(FStartVelocity)*Time-FDeceleration*Time*Time/2;
  NewPosition:=FStartPosition+Direction*Distance;
  Finished:=False;
  if NOT Wrap AND ((NewPosition<0) OR (NewPosition>FItems.Count-1)) then Finished:=True
  else if Elapsed>=StopTime then
  begin
    StoppedPosition:=NewPosition;
    if FSettleDuration=0 then Fraction:=1 else Fraction:=Min(1,(Elapsed-StopTime)*1000/FSettleDuration);
    Finished:=Fraction>=1;
    { Ease-out settling is analytic, so frame rate does not alter the final row. }
    Fraction:=1-Sqr(1-Fraction)*(1-Fraction);
    NewPosition:=StoppedPosition+(Floor(StoppedPosition+0.5)-StoppedPosition)*Fraction;
  end;
  FAnimating:=NOT Finished;
  SetPosition(NewPosition,Finished);
end;

procedure TGuiWheelPicker.ItemsChanged(Sender: TObject);
var OldIndex: Integer;
begin
  OldIndex:=FItemIndex;
  if FItems.Count=0 then FItemIndex:=-1 else FItemIndex:=EnsureRange(FItemIndex,0,FItems.Count-1);
  CancelMotion;
  if (OldIndex<>FItemIndex) AND Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiWheelPicker.SetItemIndex(AValue: Integer);
var OldIndex: Integer;
begin
  OldIndex:=FItemIndex;
  if FItems.Count=0 then FItemIndex:=-1 else FItemIndex:=EnsureRange(AValue,0,FItems.Count-1);
  CancelMotion;
  if (OldIndex<>FItemIndex) AND Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiWheelPicker.SetVisibleItemCount(AValue: Integer);
begin
  if (AValue<1) OR (AValue>101) OR (AValue MOD 2=0) then
    raise EArgumentException.Create('Visible wheel item count must be odd and between 1 and 101');
  CancelMotion;
  FVisibleItemCount:=AValue;
end;

procedure TGuiWheelPicker.SetWrapMode(AValue: TGuiWheelWrapMode);
begin
  if (Ord(AValue)<Ord(Low(TGuiWheelWrapMode))) OR (Ord(AValue)>Ord(High(TGuiWheelWrapMode))) then
    raise EArgumentException.Create('Invalid wheel wrap mode');
  CancelMotion;
  FWrapMode:=AValue;
end;

procedure TGuiWheelPicker.SetWrap(AValue: Boolean);
begin
  if AValue then WrapMode:=gwwEnabled else WrapMode:=gwwDisabled;
end;

function TGuiWheelPicker.GetWrap: Boolean;
begin
  Result:=(FItems.Count>1) AND ((FWrapMode=gwwEnabled) OR
    ((FWrapMode=gwwAuto) AND (FItems.Count>FVisibleItemCount)));
end;

function TGuiWheelPicker.RowHeight: TGuiFloat;
begin
  Result:=Max(1,GuiInflateRect(AbsoluteBounds,Padding).Height/FVisibleItemCount);
end;

procedure TGuiWheelPicker.SetPosition(AValue: Double; ASettle: Boolean);
var OldIndex: Integer;
begin
  if FItems.Count=0 then Exit;
  if Wrap then
  begin
    AValue:=AValue-Int(AValue/FItems.Count)*FItems.Count;
    if AValue<0 then AValue:=AValue+FItems.Count;
  end
  else AValue:=EnsureRange(AValue,0,FItems.Count-1);
  OldIndex:=FItemIndex;
  FPosition:=AValue;
  FItemIndex:=Floor(AValue+0.5);
  if Wrap then FItemIndex:=FItemIndex MOD FItems.Count else FItemIndex:=Min(FItemIndex,FItems.Count-1);
  if ASettle then FPosition:=FItemIndex;
  if (OldIndex<>FItemIndex) AND Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiWheelPicker.PaintWheelItem(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
  ADisplacement: TGuiFloat);
var Color: TGuiColor;
Fade: TGuiFloat;
begin
  if Enabled then Color:=Style.TextColor else Color:=Style.DisabledTextColor;
  Fade:=Max(0.15,1-Abs(ADisplacement)/(FVisibleItemCount/2+0.5));
  Color.A:=Round(Color.A*Fade);
  DrawControlText(ACanvas,FItems[AIndex],GuiInflateRect(ARect,GuiBoxLTRB(6,0,6,0)),Color,ghtaCenter,gvtaCenter);
end;

procedure TGuiWheelPicker.PaintSelf(ACanvas: TGuiCanvas);
var R,Row: TGuiRect;
Height,Center,Displacement: TGuiFloat;
Base,Offset,Index: Integer;
begin
  R:=AbsoluteBounds;
  ACanvas.DrawSurface(Style.Background,R,Style.CornerRadius);
  DrawControlBorder(ACanvas,R,Style.BorderColor);
  R:=GuiInflateRect(R,Padding);
  Height:=RowHeight;
  Center:=R.Top+R.Height/2;
  ACanvas.PushClipRect(R);
  try
    if FItems.Count>0 then
    begin
      Row:=GuiRect(R.Left,Center-Height/2,R.Width,Height);
      PaintItemBackground(ACanvas,Row,True);
      Base:=Floor(FPosition);
      for Offset:=-(FVisibleItemCount DIV 2)-1 to FVisibleItemCount DIV 2+1 do
      begin
        Index:=Base+Offset;
        if Wrap then Index:=((Index MOD FItems.Count)+FItems.Count) MOD FItems.Count;
        if (Index<0) OR (Index>=FItems.Count) then Continue;
        Displacement:=Base+Offset-FPosition;
        Row:=GuiRect(R.Left,Center+(Displacement-0.5)*Height,R.Width,Height);
        if (Abs(Displacement)<(FVisibleItemCount+1)/2) AND
          (Row.Top+Row.Height>R.Top) AND (Row.Top<R.Top+R.Height) then
          PaintWheelItem(ACanvas,Index,Row,Displacement);
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas,AbsoluteBounds,Style);
end;

procedure TGuiWheelPicker.HandleEvent(var AEvent: TGuiEvent);
var NewPosition,Delta: Double;
OldIndex,Step,Revision: Integer;
R: TGuiRect;
WasDragging: Boolean;
  Guard: TWheelEventGuard;
begin
  Guard.Previous:=FWheelEventGuard;
  Guard.Alive:=True;
  FWheelEventGuard:=@Guard;
  try
  inherited;
  if NOT Guard.Alive then Exit;
  if NOT Enabled OR (AEvent.Kind IN [gekCancel,gekBlur]) then
  begin
    CancelMotion;
    Exit;
  end;
  if (AEvent.Kind=gekKeyDown) AND (AEvent.KeyCode=27) then
  begin
    CancelMotion;
    AEvent.Handled:=True;
    Exit;
  end;
  if FItems.Count=0 then Exit;
  case AEvent.Kind of
    gekMouseDown:
      if AEvent.Button=gmbLeft then
      begin
        NewPosition:=FPosition;
        CancelMotion;
        FPosition:=NewPosition;
        FPointerDown:=True;
        Pressed:=True;
        FDownY:=AEvent.Position.Y;
        FLastY:=FDownY;
        FSampleTime:=AnimationTime;
        AEvent.Handled:=True;
        end;
    gekMouseMove:
      if FPointerDown then
      begin
        if Abs(AEvent.Position.Y-FDownY)>3 then FDragging:=True;
        if FDragging then
        begin
          Delta:=(FLastY-AEvent.Position.Y)/RowHeight;
          SampleVelocity(Delta);
          NewPosition:=FPosition+Delta;
          FLastY:=AEvent.Position.Y;
          AEvent.Handled:=True;
          SetPosition(NewPosition,False);
        end;
      end;
    gekMouseUp:
      if (AEvent.Button=gmbLeft) AND FPointerDown then
      begin
        NewPosition:=FPosition;
        WasDragging:=FDragging;
        if FDragging then
        begin
          Delta:=(FLastY-AEvent.Position.Y)/RowHeight;
          SampleVelocity(Delta);
          NewPosition:=NewPosition+Delta;
        end
        else
        begin
          if NOT GuiRectContains(AbsoluteBounds,AEvent.Position) then
          begin
            CancelMotion;
            Exit;
          end;
          R:=GuiInflateRect(AbsoluteBounds,Padding);
          NewPosition:=FItemIndex+Floor((AEvent.Position.Y-R.Top-R.Height/2)/RowHeight+0.5);
        end;
        FPointerDown:=False;
        FDragging:=False;
        Pressed:=False;
        AEvent.Handled:=True;
        Revision:=FMotionRevision;
        SetPosition(NewPosition,NOT WasDragging);
        if NOT Guard.Alive then Exit;
        if NOT Enabled then
        begin
          CancelMotion;
          Exit;
        end;
        if WasDragging AND (Revision=FMotionRevision) then StartMotion;
      end;
    gekKeyDown,gekMouseWheel:
      begin
        CancelMotion;
        OldIndex:=FItemIndex;
        Step:=0;
        if AEvent.Kind=gekMouseWheel then
        begin
          if AEvent.Delta.Y>0 then Step:=-1 else if AEvent.Delta.Y<0 then Step:=1;
        end
        else case AEvent.KeyCode of
          $40000052,$40000050: Step:=-1;
          $40000051,$4000004F: Step:=1;
          $4000004B: Step:=-FVisibleItemCount;
          $4000004E: Step:=FVisibleItemCount;
          $4000004A: Step:=-FItemIndex;
          $4000004D: Step:=FItems.Count-1-FItemIndex;
          else Exit;
        end;
        NewPosition:=FItemIndex;
        NewPosition:=NewPosition+Step;
        if Wrap then NewPosition:=((Trunc(NewPosition) MOD FItems.Count)+FItems.Count) MOD FItems.Count
        else NewPosition:=EnsureRange(NewPosition,0,FItems.Count-1);
        AEvent.Handled:=(AEvent.Kind=gekKeyDown) OR (OldIndex<>NewPosition);
        SetPosition(NewPosition,True);
      end;
  end;
  finally
    if Guard.Alive then FWheelEventGuard:=Guard.Previous;
  end;
end;

constructor TGuiComboBox.Create;
begin
  inherited Create;
  OverlayScrollBars:=True;
  ReadOnly:=True;
  FTypeAhead:=True;
  FTypeAheadTimeout:=1000;
  FColumnSeparator:=#9;
  FShowSelectedIcon:=True;
  FItems:=TGuiIdentityStrings.Create;
  FItems.OnChange:=ItemsChanged;
  FSelectedIndex:=-1;
  FDroppedDown:=False;
  FHoveredIndex:=-1;
  FItemHeight:=30;
  FDropDownCount:=6;
  FPopupRowCount:=6;
  CanFocus:=True;
  TabStop:=True;
  Padding:=GuiBoxLTRB(8, 4, 28, 4);
end;

destructor TGuiComboBox.Destroy;
var Guard: PNotifyGuard;
begin
  Guard:=FNotifyGuard;
  while Assigned(Guard) do
  begin
    Guard^.Alive:=False;
    Guard:=Guard^.Previous;
  end;
  FItems.Free;
  inherited Destroy;
end;

function TGuiComboBox.GetEditable: Boolean;
begin
  Result:=NOT ReadOnly;
end;

function TGuiComboBox.SearchTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

procedure TGuiComboBox.ClearSearch;
begin
  FSearchPrefix:='';
  FSearchStamp:=0;
  if FSearchComposing then CancelComposition;
  FSearchComposing:=False;
end;

procedure TGuiComboBox.SetTypeAhead(AValue: Boolean);
begin
  ClearSearch;
  FTypeAhead:=AValue;
end;

procedure TGuiComboBox.SetTypeAheadTimeout(AValue: Cardinal);
begin
  if AValue=0 then raise EArgumentException.Create('Combo type-ahead timeout must be positive');
  ClearSearch;
  FTypeAheadTimeout:=AValue;
end;

function TGuiComboBox.TextInputRect(ACanvas: TGuiCanvas): TGuiRect;
begin
  if Editable then Result:=inherited TextInputRect(ACanvas)
  else
  begin
    Result:=TextRect;
    Result.Width:=1;
  end;
end;

procedure TGuiComboBox.Search(const AText: String);
var Input,Query: String;
NowValue: UInt64;
Start,Index,Current: Integer;
Fresh,Cycle: Boolean;
  function FindWrapped(const Prefix: String; FromIndex: Integer): Integer;
  begin
    Result:=FindPrefix(Prefix,FromIndex);
    if Result<0 then Result:=FindPrefix(Prefix,0);
  end;
begin
  if NOT FTypeAhead OR Editable OR NOT Enabled OR NOT Visible then Exit;
  Input:=NormalizeText(AText);
  if Input='' then Exit;
  NowValue:=SearchTime;
  Fresh:=(FSearchPrefix='') OR (NowValue<FSearchStamp);
  if NOT Fresh then Fresh:=NowValue-FSearchStamp>=FTypeAheadTimeout;
  Cycle:=NOT Fresh AND ((FSearchCaseSensitive AND (FSearchPrefix=Input)) OR
    (NOT FSearchCaseSensitive AND SameText(FSearchPrefix,Input)));
  if FDroppedDown then Current:=PopupHighlight else Current:=FSelectedIndex;
  if Fresh OR Cycle then
  begin
    Query:=Input;
    Start:=Current+1;
  end
  else
  begin
    Query:=FSearchPrefix+Input;
    Start:=Max(0,Current);
  end;
  Index:=FindWrapped(Query,Start);
  if (Index<0) AND NOT Fresh AND NOT Cycle then
  begin
    Query:=Input;
    Index:=FindWrapped(Query,Current+1);
  end;
  FSearchPrefix:=Query;
  FSearchStamp:=NowValue;
  if (Index<0) OR (Index>=FItems.Count) then Exit;
  if FDroppedDown then MoveHighlight(Index) else ApplySelection(Index,False);
end;

procedure TGuiComboBox.SetEditable(AValue: Boolean);
begin
  ClosePopup;
  CancelEdit;
  ReadOnly:=NOT AValue;
end;

procedure TGuiComboBox.SyncSelectionText;
begin
  FSyncingText:=True;
  try
    CancelComposition;
    Text:=FSelectionText;
  finally
    FSyncingText:=False;
  end;
  FEditing:=False;
end;

procedure TGuiComboBox.CancelEdit;
begin
  SyncSelectionText;
end;

procedure TGuiComboBox.DoChange;
begin
  if FSyncingText then
  begin
    RecordChange;
    Exit;
  end;
  Inc(FSelectionRevision);
  FEditing:=True;
  ClosePopup;
  inherited;
end;

function TGuiComboBox.PopupHighlight: Integer;
begin
  Result:=FHoveredIndex;
  if Style.ClassicEdges AND (Result < 0) then Result:=FSelectedIndex;
end;

function TGuiComboBox.ArrowWidth: TGuiFloat;
begin
  if Style.ClassicEdges then Result:=Min(Max(0, AbsoluteBounds.Width - 2), 2 + Max(8, Style.ScrollBarSize))
  else Result:=26;
end;

function TGuiComboBox.GetCell(ARow, AColumn: Integer; const AColor: TGuiColor; ACompact: Boolean): TGuiComboCell;
begin
  Result:=Default(TGuiComboCell);
  Result.FIconSize:=GuiSize(16, 16);
  Result.FIconSpacing:=6;
  if AColumn < ColumnCount then Result.FIconAlignment:=FColumns[AColumn].FAlignment;
  Result.FIconColor:=GuiColor(255, 255, 255);
  Result.FTextColor:=AColor;
  Result.FCompact:=ACompact;
  if Assigned(FOnGetCell) then FOnGetCell(Self, ARow, AColumn, Result);
  if ACompact AND NOT FShowSelectedIcon then
  begin
    Result.FIcon:=GuiEmptyDrawable;
    Result.FIconOnly:=False;
  end;
  if NOT Enabled OR (Style.ClassicEdges AND ((ACompact AND Focused AND NOT DroppedDown) OR
    (NOT ACompact AND (ARow = PopupHighlight)))) then Result.FTextColor:=AColor;
end;

{ A nil canvas measures the same inset for the edit caret and pointer hit testing. }
procedure LayoutComboIcon(ACanvas: TGuiCanvas; const Cell: TGuiComboCell; var Content: TGuiRect);
var
  Icon: TGuiRect;
  Scale, Inset: TGuiFloat;
begin
  if (Cell.Icon.Kind = gdkNone) OR (Cell.IconSize.Width <= 0) OR (Cell.IconSize.Height <= 0) OR
    IsNan(Cell.IconSize.Width) OR IsNan(Cell.IconSize.Height) OR IsInfinite(Cell.IconSize.Width) OR IsInfinite(Cell.IconSize.Height) OR
    (Content.Width <= 0) OR (Content.Height <= 0) then Exit;
  Scale:=Min(1.0, Min(Content.Width / Cell.IconSize.Width, Content.Height / Cell.IconSize.Height));
  Icon:=GuiRect(Content.Left, Content.Top, Cell.IconSize.Width * Scale, Cell.IconSize.Height * Scale);
  Icon.Top:=Content.Top + Round((Content.Height - Icon.Height) / 2);
  if Cell.IconAlignment = ghtaRight then Icon.Left:=Content.Left + Content.Width - Icon.Width
  else if Cell.IconOnly AND (Cell.IconAlignment = ghtaCenter) then Icon.Left:=Content.Left + Round((Content.Width - Icon.Width) / 2);
  Inset:=Icon.Width;
  if Assigned(ACanvas) then
  begin
    if Cell.Icon.Kind = gdkImage then
      Icon:=GuiFitRect(GuiSize(Cell.Icon.SourceRect.Width, Cell.Icon.SourceRect.Height), Icon, gifContain);
    ACanvas.DrawDrawableTinted(Cell.Icon, Icon, Cell.IconColor);
  end;
  if (Cell.IconSpacing > 0) AND NOT IsInfinite(Cell.IconSpacing) then Inset:=Inset + Cell.IconSpacing;
  Inset:=Min(Content.Width, Inset);
  if Cell.IconAlignment <> ghtaRight then Content.Left:=Content.Left + Inset;
  Content.Width:=Content.Width - Inset;
end;

function TGuiComboBox.EditContent(ACanvas: TGuiCanvas): TGuiRect;
var
  Cell: TGuiComboCell;
begin
  Result:=inherited TextRect;
  Result.Width:=Max(0, Min(Result.Width, AbsoluteBounds.Left + AbsoluteBounds.Width - ArrowWidth - 4 - Result.Left));
  if Editable AND FShowSelectedIcon AND Assigned(FOnGetCell) AND (FSelectedIndex >= 0) AND NOT FEditing AND (Text = FSelectionText) then
  begin
    Cell:=GetCell(FSelectedIndex, 0, Style.TextColor, True);
    Cell.IconOnly:=False;
    LayoutComboIcon(ACanvas, Cell, Result);
  end;
end;

function TGuiComboBox.TextRect: TGuiRect;
begin
  Result:=EditContent(nil);
end;

function TGuiComboBox.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  if Editable AND GuiRectContains(AbsoluteBounds,APoint) AND
    (APoint.X<AbsoluteBounds.Left+AbsoluteBounds.Width-ArrowWidth) then Result:=gmcText else Result:=gmcArrow;
end;

function TGuiComboBox.GetColumnCount: Integer;
begin
  Result:=Length(FColumns);
end;

function TGuiComboBox.AddColumn(AWidth: TGuiFloat; AAlignment: TGuiHorizontalTextAlign): Integer;
begin
  if IsNan(AWidth) OR IsInfinite(AWidth) OR (AWidth < 0) then
    raise EArgumentException.Create('Combo column width must be finite and nonnegative');
  Result:=ColumnCount;
  SetLength(FColumns, Result + 1);
  FColumns[Result].FWidth:=AWidth;
  FColumns[Result].FAlignment:=AAlignment;
  if Result = 1 then ItemsChanged(Self);
end;

procedure TGuiComboBox.ClearColumns;
begin
  if ColumnCount = 0 then Exit;
  FColumns:=nil;
  ItemsChanged(Self);
end;

procedure TGuiComboBox.SetColumnSeparator(const AValue: String);
begin
  if AValue = '' then raise EArgumentException.Create('Combo column separator cannot be empty');
  if AValue = FColumnSeparator then Exit;
  FColumnSeparator:=AValue;
  if ColumnCount > 1 then ItemsChanged(Self);
end;

function TGuiComboBox.AddRow(const AValues: array of String): Integer;
var
  I: Integer;
  Row: String;
begin
  if (Length(AValues) = 0) OR (Length(AValues) > Max(1, ColumnCount)) then
    raise EArgumentException.Create('Combo row does not match the configured columns');
  Row:='';
  for I:=0 to High(AValues) do
  begin
    if (I < ColumnCount - 1) AND (Pos(FColumnSeparator, AValues[I]) > 0) then
      raise EArgumentException.Create('Combo cell contains the column separator');
    if I > 0 then Row:=Row + FColumnSeparator;
    Row:=Row + AValues[I];
  end;
  Result:=AddItem(Row);
end;

function TGuiComboBox.GetCellText(ARow, AColumn: Integer): String;
var
  Row: String;
  I, First, Stop: Integer;
begin
  Result:='';
  if (ARow < 0) OR (ARow >= FItems.Count) OR (AColumn < 0) OR (AColumn >= Max(1, ColumnCount)) then Exit;
  Row:=FItems[ARow];
  if ColumnCount < 2 then Exit(Row);
  First:=1;
  for I:=1 to AColumn do
  begin
    Stop:=Pos(FColumnSeparator, Row, First);
    if Stop = 0 then Exit;
    First:=Stop + Length(FColumnSeparator);
  end;
  Stop:=0;
  if AColumn < ColumnCount - 1 then Stop:=Pos(FColumnSeparator, Row, First);
  if (Stop = 0) AND (First = 1) then Exit(Row);
  if Stop = 0 then Stop:=Length(Row) + 1;
  Result:=Copy(Row, First, Stop - First);
end;

function TGuiComboBox.FindText(const AText: String): Integer;
var I: Integer;
begin
  for I:=0 to FItems.Count-1 do if NOT IsSeparator(I) AND (CellText[I, 0] = AText) then Exit(I);
  Result:=-1;
end;

function TGuiComboBox.FindPrefix(const AText: String; AStartIndex: Integer): Integer;
var I: Integer;
Prefix: String;
begin
  Result:=-1;
  if AText='' then Exit;
  for I:=Max(0,AStartIndex) to FItems.Count-1 do
  begin
    if IsSeparator(I) then Continue;
    Prefix:=Copy(CellText[I, 0],1,Length(AText));
    if (FSearchCaseSensitive AND (Prefix=AText)) OR
      (NOT FSearchCaseSensitive AND SameText(Prefix,AText)) then Exit(I);
  end;
end;

function TGuiComboBox.TryCompleteText: Boolean;
var Index,PrefixLength: Integer;
Candidate: String;
begin
  Result:=False;
  if NOT Editable OR NOT Enabled OR (CompositionText<>'') OR HasSelection OR
    (CaretIndex<>Length(Text)) then Exit;
  Index:=FindPrefix(Text);
  if (Index<0) OR (Index>=Items.Count) then Exit;
  Candidate:=CellText[Index, 0];
  PrefixLength:=Length(Text);
  if (Length(Candidate)<PrefixLength) OR (Candidate=Text) OR ((MaxLength>0) AND (Length(Candidate)>MaxLength)) OR
    (NormalizeText(Candidate)<>Candidate) then Exit;
  { The completion selection must not split a grapheme shared with the prefix. }
  if NOT IsGraphemeBoundary(Candidate, PrefixLength) then Exit;
  AssignTextSilently(Candidate);
  SetSelection(PrefixLength,Length(Candidate));
  Result:=True;
end;

procedure TGuiComboBox.DoTextInserted;
begin
  if FAutoComplete then TryCompleteText;
  inherited;
end;

function TGuiComboBox.CompleteText: Boolean;
begin
  Result:=TryCompleteText;
  if Result then DoUserChange;
end;

procedure TGuiComboBox.AcceptText;
begin
  if NOT Editable OR NOT Enabled OR (CompositionText<>'') then Exit;
  if (ColumnCount > 1) AND (FSelectedIndex >= 0) AND (Text = FSelectionText) then
    AcceptItem(FSelectedIndex)
  else
    AcceptItem(FindText(Text), Text);
end;

function TGuiComboBox.IsSeparator(AIndex: Integer): Boolean;
begin
  Result:=(FSeparatorText <> '') AND (AIndex >= 0) AND (AIndex < FItems.Count) AND (FItems[AIndex] = FSeparatorText);
end;

procedure TGuiComboBox.SetSeparatorText(const AValue: String);
begin
  if FSeparatorText = AValue then Exit;
  FSeparatorText:=AValue;
  ItemsChanged(Self);
end;

function TGuiComboBox.AddSeparator: Integer;
begin
  if FSeparatorText = '' then FSeparatorText:=#31;
  Result:=FItems.Add(FSeparatorText);
end;

function TGuiComboBox.AddItem(const AText: String): Integer;
begin
  Result:=FItems.Add(AText);
end;

procedure TGuiComboBox.SetSelectedIndex(AValue: Integer);
begin
  ClearSearch;
  if NOT IsSeparator(Min(AValue, FItems.Count - 1)) then ApplySelection(AValue, False);
end;

procedure TGuiComboBox.EnsureSelectionVisible;
begin
  EnsureItemVisible(FSelectedIndex);
end;

procedure TGuiComboBox.EnsureItemVisible(AIndex: Integer);
var Rows: Integer;
begin
  Rows:=Max(1,GetVisibleItemCount);
  if AIndex < FFirstVisible then
    FFirstVisible:=Max(0, AIndex);
  if AIndex >= FFirstVisible + Rows then
    FFirstVisible:=AIndex - Rows + 1;
  FFirstVisible:=EnsureRange(FFirstVisible,0,Max(0,FItems.Count-Rows));
end;

procedure TGuiComboBox.MoveHighlight(AIndex: Integer);
begin
  if LastPopupIndex < 0 then Exit;
  FHoveredIndex:=EnsureRange(AIndex, 0, LastPopupIndex);
  FKeyboardHighlight:=True;
  FDraggingPopupBar:=False;
  EnsureItemVisible(Min(FHoveredIndex, FItems.Count - 1));
end;

procedure TGuiComboBox.AcceptSelection;
begin
  if FDroppedDown then
  begin
    if (ActionCaption <> '') AND (FHoveredIndex = FItems.Count) then
    begin
      ClosePopup;
      if Assigned(FOnAction) then FOnAction(Self);
    end else
    if PopupHighlight < 0 then
      ClosePopup
    else
      AcceptItem(PopupHighlight);
  end
  else if Editable then
    AcceptText
  else
    AcceptItem(FSelectedIndex);
end;

procedure TGuiComboBox.AcceptItem(AIndex: Integer; const ACustomText: String);
var Guard: TNotifyGuard;
Revision: UInt64;
begin
  if NOT Enabled OR NOT Visible OR (AIndex< -1) OR ((AIndex=-1) AND NOT Editable) OR
    (AIndex>=FItems.Count) OR IsSeparator(AIndex) OR (CompositionText<>'') then Exit;
  ClosePopup;
  Guard.Previous:=FNotifyGuard;
  Guard.Alive:=True;
  FNotifyGuard:=@Guard;
  Revision:=FSelectionRevision+1;
  try
    ApplySelection(AIndex,False,ACustomText);
    if NOT Guard.Alive then Exit;
    if (Revision=FSelectionRevision) AND Assigned(FOnAccept) then FOnAccept(Self);
  finally
    if Guard.Alive then FNotifyGuard:=Guard.Previous;
  end;
end;

procedure TGuiComboBox.SetDropDownCount(AValue: Integer);
begin
  if AValue<=0 then raise EArgumentException.Create('Combo dropdown count must be positive');
  FDropDownCount:=AValue;
  FDraggingPopupBar:=False;
  FHoveredIndex:=-1;
  NormalizePopupScroll;
  InvalidateLayout;
end;

function TGuiComboBox.GetVisibleItemCount: Integer;
var R: TGuiRect;
begin
  R:=RowsRect;
  if (R.Width<=0) OR (R.Height<=0) OR (FItems.Count=0) then Exit(0);
  Result:=Min(Min(FDropDownCount,FItems.Count),Max(1,Floor(R.Height/FItemHeight+0.00001)));
end;

procedure TGuiComboBox.NormalizePopupScroll;
var Rows: Integer;
R: TGuiRect;
begin
  R:=DropDownRect;
  if NOT FHasPopupLayout OR (R.Left<>FPopupLayout.Left) OR (R.Top<>FPopupLayout.Top) OR
    (R.Width<>FPopupLayout.Width) OR (R.Height<>FPopupLayout.Height) then
  begin
    FPopupLayout:=R;
    FHasPopupLayout:=True;
    FDraggingPopupBar:=False;
    if NOT FKeyboardHighlight then FHoveredIndex:=-1;
  end;
  Rows:=GetVisibleItemCount;
  if Rows<>FPopupRowCount then
  begin
    FPopupRowCount:=Rows;
    FDraggingPopupBar:=False;
    if FKeyboardHighlight then EnsureItemVisible(FHoveredIndex)
    else
    begin
      FHoveredIndex:=-1;
      EnsureSelectionVisible;
    end;
  end;
  FFirstVisible:=EnsureRange(FFirstVisible,0,Max(0,FItems.Count-Max(1,Rows)));
end;

procedure TGuiComboBox.ApplySelection(AIndex: Integer; AIdentityChanged: Boolean;
  const ACustomText: String; APreserveEdit: Boolean);
var I: Integer;
NewText: String;
Changed,Preserve: Boolean;
begin
  Inc(FSelectionRevision);
  AIndex:=EnsureRange(AIndex,-1,FItems.Count-1);
  NewText:=ACustomText;
  if AIndex>=0 then NewText:=CellText[AIndex, 0];
  Changed:=AIdentityChanged OR (AIndex<>FSelectedIndex) OR (NewText<>FSelectionText);
  Preserve:=APreserveEdit AND Editable AND FEditing AND NOT AIdentityChanged AND (NewText=FSelectionText);
  FSelectedIndex:=AIndex;
  FSelectionText:=NewText;
  if FDroppedDown then
  begin
    FHoveredIndex:=AIndex;
    FKeyboardHighlight:=False;
  end;
  FSyncingItems:=True;
  try
    for I:=0 to FItems.Count-1 do TGuiStateStrings(FItems).ItemState[I]:=Ord(I=AIndex);
  finally
    FSyncingItems:=False;
  end;
  EnsureSelectionVisible;
  if NOT Preserve then SyncSelectionText;
  if Changed AND Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiComboBox.ItemsChanged(Sender: TObject);
var I,NewIndex: Integer;
Replaced: Boolean;
begin
  if FSyncingItems then Exit;
  ClearSearch;
  NewIndex:=-1;
  for I:=0 to FItems.Count-1 do
    if TGuiStateStrings(FItems).ItemState[I]=1 then
    begin
      NewIndex:=I;
      Break;
    end;
  Replaced:=(FSelectedIndex>=0) AND (NewIndex<0);
  if NewIndex<0 then
  begin
    NewIndex:=Min(FSelectedIndex,FItems.Count-1);
    if (FItemsCount=0) AND (FItems.Count>0) AND
      NOT (Editable AND (FEditing OR (FSelectionText<>''))) then NewIndex:=0;
  end;
  if (NewIndex < 0) AND (FItemsCount > 0) AND (FItems.Count > FItemsCount) AND (FSeparatorText <> '') AND
    (GuiSelectableIndex(0, FItemsCount - 1, 1, IsSeparator) < 0) AND (FSelectionText = '') AND NOT FEditing then NewIndex:=0;
  if IsSeparator(NewIndex) then NewIndex:=GuiSelectableIndex(NewIndex, FItems.Count - 1, 1, IsSeparator);
  FItemsCount:=FItems.Count;
  Inc(FItemsRevision);
  FDraggingPopupBar:=False;
  FHoveredIndex:=-1;
  if LastPopupIndex < 0 then ClosePopup;
  InvalidateLayout;
  if (NewIndex<0) AND Editable AND NOT Replaced then ApplySelection(NewIndex,False,FSelectionText,True)
  else ApplySelection(NewIndex,Replaced,'',True);
end;

procedure TGuiComboBox.SetDroppedDown(AValue: Boolean);
begin
  ClearSearch;
  if NOT AValue then
  begin
    ClosePopup;
    Exit;
  end;
  if NOT Enabled OR NOT Visible OR (LastPopupIndex < 0) then
  begin
    ClosePopup;
    Exit;
  end;
  FDraggingPopupBar:=False;
  FHoveredIndex:=-1;
  NormalizePopupScroll;
  if NOT Assigned(Context) OR ((DropDownRect.Width > 0) AND (DropDownRect.Height > 0)) then
  begin
    FDroppedDown:=True;
    if Style.ClassicEdges then EnsureSelectionVisible;
    FHoveredIndex:=FSelectedIndex;
    if FItems.Count = 0 then FHoveredIndex:=0;
    FKeyboardHighlight:=False;
  end
  else ClosePopup;
end;

procedure TGuiComboBox.SetItemHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue<=0) then
    raise EArgumentException.Create('Combo item height must be positive and finite');
  FDraggingPopupBar:=False;
  FHoveredIndex:=-1;
  FItemHeight:=AValue;
  NormalizePopupScroll;
  InvalidateLayout;
end;

function TGuiComboBox.PopupTrackRect: TGuiRect;
begin
  Result:=VerticalScrollTrack(RowsRect, 1);
end;

function TGuiComboBox.PopupThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(PopupTrackRect, Style.ClassicEdges), GetVisibleItemCount, FItems.Count, FFirstVisible);
end;

function TGuiComboBox.HandlePopupScroll(var AEvent: TGuiEvent): Boolean;
var
  Track, Thumb: TGuiRect;
  Limit: Integer;
begin
  Result:=False;
  NormalizePopupScroll;
  Limit:=Max(0, FItems.Count - Max(1,GetVisibleItemCount));
  FFirstVisible:=EnsureRange(FFirstVisible, 0, Limit);
  if (NOT FDroppedDown) OR (Limit = 0) OR
    (AEvent.Kind IN [gekCancel, gekBlur]) then FDraggingPopupBar:=False;
  if NOT FDroppedDown then Exit;
  Track:=PopupTrackRect;
  Thumb:=PopupThumbRect;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND
    (Limit > 0) AND GuiRectContains(Track, AEvent.Position) then
  begin
    if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
    begin
      FFirstVisible:=EnsureRange(FFirstVisible + Round(GuiScrollStep(Track, Thumb, AEvent.Position, 1, GetVisibleItemCount)), 0, Limit);
      FHoveredIndex:=-1;
      FKeyboardHighlight:=False;
      AEvent.Handled:=True;
      Exit(True);
    end;
    if NOT GuiRectContains(Thumb, AEvent.Position) then
      FFirstVisible:=EnsureRange(FFirstVisible + Round(GuiScrollOffsetFromThumbDelta(
        AEvent.Position.Y - Thumb.Top - Thumb.Height / 2,
        GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Limit)), 0, Limit);
    FDraggingPopupBar:=True;
    FPopupDragY:=AEvent.Position.Y;
    FPopupDragFirst:=FFirstVisible;
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseMove) AND FDraggingPopupBar then
  begin
    FFirstVisible:=EnsureRange(FPopupDragFirst + Round(GuiScrollOffsetFromThumbDelta(
      AEvent.Position.Y - FPopupDragY, GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Limit)), 0, Limit);
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND FDraggingPopupBar then
  begin
    FDraggingPopupBar:=False;
    Result:=True;
  end;
  if Result then
  begin
    FHoveredIndex:=-1;
    FKeyboardHighlight:=False;
    AEvent.Handled:=True;
  end;
end;

procedure TGuiComboBox.SetDropDownWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('Combo dropdown width must be finite and nonnegative');
  FDropDownWidth:=AValue;
  InvalidateLayout;
end;

procedure TGuiComboBox.SetActionCaption(const AValue: String);
begin
  FActionCaption:=AValue;
  if LastPopupIndex < 0 then ClosePopup;
  InvalidateLayout;
end;

function TGuiComboBox.LastPopupIndex: Integer;
begin
  Result:=FItems.Count - 1 + Ord(FActionCaption <> '');
end;

function TGuiComboBox.GetHighlightedIndex: Integer;
begin
  Result:=FHoveredIndex;
  if FDroppedDown then Result:=PopupHighlight;
  if Result >= FItems.Count then Result:=-1;
end;

function TGuiComboBox.ActionHeight: TGuiFloat;
begin
  if FActionCaption <> '' then Result:=32 else Result:=0;
end;

function TGuiComboBox.ActionRect(const APopup: TGuiRect): TGuiRect;
begin
  Result:=APopup;
  Result.Height:=Min(ActionHeight, APopup.Height);
  if (FItems.Count > 0) AND (APopup.Height < FItemHeight + Result.Height) then
    Result.Height:=Min(Result.Height, APopup.Height / 2);
  Result.Top:=APopup.Top + APopup.Height - Result.Height;
end;

function TGuiComboBox.RowsRect: TGuiRect;
begin
  Result:=DropDownRect;
  Result.Height:=Result.Height - ActionRect(Result).Height;
end;

function TGuiComboBox.DropDownRect: TGuiRect;
var
  Rect,Screen: TGuiRect;
  Below,Above,Space: TGuiFloat;
  Desired: Double;
  OpenAbove: Boolean;
begin
  Rect:=AbsoluteBounds;
  Desired:=FItemHeight;
  Desired:=Desired * Min(FDropDownCount, FItems.Count) + ActionHeight;
  Result:=GuiRect(Rect.Left,Rect.Top+Rect.Height,Max(FDropDownWidth, Rect.Width),Min(Desired,MaxSingle));
  if NOT Assigned(Context) then Exit;
  Screen:=Context.Root.AbsoluteBounds;
  Screen.Width:=Max(0,Screen.Width);
  Screen.Height:=Max(0,Screen.Height);
  Result.Width:=Min(Result.Width,Screen.Width);
  Result.Left:=EnsureRange(Result.Left,Screen.Left,Screen.Left+Screen.Width-Result.Width);
  Below:=Screen.Top+Screen.Height-EnsureRange(Rect.Top+Rect.Height,Screen.Top,Screen.Top+Screen.Height);
  Above:=EnsureRange(Rect.Top,Screen.Top,Screen.Top+Screen.Height)-Screen.Top;
  OpenAbove:=(Desired>Below) AND (Above>Below);
  if OpenAbove then Space:=Above else Space:=Below;
  { Prefer complete rows. If even one cannot fit, show a clipped row; if the
    anchor fills the viewport, use the viewport itself so choices remain usable. }
  if Space<=0 then Space:=Screen.Height;
  if Desired<=Space then Result.Height:=Desired
  else if Space >= FItemHeight + ActionHeight then
    Result.Height:=ActionHeight + Floor((Space - ActionHeight) / FItemHeight) * FItemHeight
  else Result.Height:=Min(Desired,Space);
  if OpenAbove then Result.Top:=Rect.Top-Result.Height;
  Result.Top:=EnsureRange(Result.Top,Screen.Top,Screen.Top+Screen.Height-Result.Height);
end;

function TGuiComboBox.ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
begin
  Result:=-1;
  Rect:=DropDownRect;
  if (FActionCaption <> '') AND GuiRectContains(ActionRect(Rect), APoint) then Exit(FItems.Count);
  Rect:=RowsRect;
  if (FItems.Count > GetVisibleItemCount) AND GuiRectContains(PopupTrackRect, APoint) then Exit;
  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  if FItemHeight <= 0 then Exit;
  Result:=FFirstVisible + Trunc((APoint.Y - Rect.Top) / FItemHeight);
  if (Result < 0) OR (Result >= FItems.Count) then
    Result:=-1;
end;

procedure TGuiComboBox.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  States: TGuiControlVisualStates;
  Content, Highlight: TGuiRect;
  Ink: TGuiColor;
  procedure DrawArrow;
  var R: TGuiRect;
  begin
    if Style.ClassicEdges then
    begin
      R:=GuiRect(Rect.Left + Rect.Width - ArrowWidth, Rect.Top + 2, ArrowWidth - 2, Rect.Height - 4);
      if (R.Width > 0) AND (R.Height > 0) then GuiClassicArrow(ACanvas, R, goVertical, True, Pressed AND DroppedDown, Enabled);
    end else
      DrawControlChevron(ACanvas, GuiRect(Rect.Left + Rect.Width - 20, Rect.Top + Rect.Height / 2 - 2, 8, 4), GuiResolveTextColor(Style, States), DroppedDown);
  end;
begin
  Rect:=AbsoluteBounds;
  if (Rect.Width<=0) OR (Rect.Height<=0) then Exit;
  ACanvas.PushClipRect(Rect);
  try
  if Editable then
  begin
    inherited PaintSelf(ACanvas);
    if Assigned(FOnGetCell) then EditContent(ACanvas);
    States:=[gcvsNormal];
    if NOT Enabled then Include(States,gcvsDisabled);
    Rect:=AbsoluteBounds;
    DrawArrow;
    Exit;
  end;
  States:=[gcvsNormal];
  if Hovered then
    Include(States, gcvsHovered);

  if Pressed then
    Include(States, gcvsPressed);

  if Focused then
    Include(States, gcvsFocused);

  if NOT Enabled then
    Include(States, gcvsDisabled);

  Rect:=AbsoluteBounds;
  PaintField(ACanvas, Rect, States);

  if Style.ClassicEdges then
  begin
    Ink:=GuiResolveTextColor(Style, States);
    Highlight:=GuiInflateRect(Rect, GuiBoxLTRB(3, 3, ArrowWidth + 1, 3));
    if Focused AND Enabled AND NOT DroppedDown then
    begin
      Ink:=GuiColor(255, 255, 255);
      ACanvas.FillRect(Highlight, Style.FocusedBorderColor);
      if FocusVisible AND (Style.FocusWidth > 0) then GuiClassicFocus(ACanvas, Highlight, Ink);
    end;
    Content:=GuiInflateRect(Highlight, GuiBoxLTRB(2, 0, 2, 0));
    if FSelectedIndex >= 0 then
    begin
      ACanvas.PushClipRect(Content);
      try
        PaintCell(ACanvas, FSelectedIndex, 0, Content, Ink, True);
      finally
        ACanvas.PopClipRect;
      end;
    end;
    DrawArrow;
    Exit;
  end;
  Content:=GuiInflateRect(Rect, GuiBoxLTRB(Padding.Left, Padding.Top, Max(Padding.Right, 30), Padding.Bottom));
  if FSelectedIndex >= 0 then
    PaintCell(ACanvas, FSelectedIndex, 0, Content, GuiResolveTextColor(Style, States), True);
  DrawArrow;

  if Focused AND FocusVisible then
    GuiPaintFocusIndicator(ACanvas, Rect, Style);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiComboBox.PaintComboContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
  const AColor: TGuiColor; ACompact: Boolean);
begin
  if ColumnCount > 0 then
    DrawControlText(ACanvas, ACanvas.FitCaption(CellText[AIndex, 0], ARect.Width), ARect, AColor, FColumns[0].FAlignment, gvtaCenter)
  else if Assigned(FOnGetCell) then
    DrawControlText(ACanvas, ACanvas.FitCaption(Items[AIndex], ARect.Width), ARect, AColor, ghtaLeft, gvtaCenter)
  else
    DrawControlText(ACanvas, Items[AIndex], ARect, AColor, ghtaLeft, gvtaCenter);
end;

procedure TGuiComboBox.PaintCell(ACanvas: TGuiCanvas; ARow, AColumn: Integer; const R: TGuiRect;
  const AColor: TGuiColor; ACompact: Boolean);
var
  Cell: TGuiComboCell;
  Content: TGuiRect;
  Value: String;
begin
  if (AColumn = 0) AND NOT Assigned(FOnGetCell) then
  begin
    PaintComboContent(ACanvas, ARow, R, AColor, ACompact);
    Exit;
  end;
  Content:=R;
  Cell:=GetCell(ARow, AColumn, AColor, ACompact);
  if AColumn > 0 then
  begin
    Value:=CellText[ARow, AColumn];
    if Value = '' then Cell.IconOnly:=True;
  end;
  LayoutComboIcon(ACanvas, Cell, Content);
  if Cell.IconOnly OR (Content.Width <= 0) then Exit;
  if AColumn = 0 then
    PaintComboContent(ACanvas, ARow, Content, Cell.TextColor, ACompact)
  else
    DrawControlText(ACanvas, ACanvas.FitCaption(Value, Content.Width), Content, Cell.TextColor, FColumns[AColumn].FAlignment, gvtaCenter);
end;

procedure TGuiComboBox.PaintComboRow(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect; const AColor: TGuiColor);
const
  Gap = 16;
  MinCell = 64;
var
  I, Count, Flexible: Integer;
  Available, Fixed, Share, Scale, X, W, Required: Double;
  Cell: TGuiRect;
  Detail: TGuiColor;
  PreviousFont: String;
begin
  if (ColumnCount = 0) AND NOT Assigned(FOnGetCell) then
  begin
    PaintComboContent(ACanvas, AIndex, ARect, AColor, False);
    Exit;
  end;
  if ARect.Width <= 0 then Exit;
  { Drop trailing details before the caption becomes unreadable. Zero widths share free space. }
  Count:=0;
  Required:=0;
  Fixed:=0;
  Flexible:=0;
  for I:=0 to ColumnCount - 1 do
  begin
    W:=FColumns[I].FWidth;
    if I > 0 then Required:=Required + Gap;
    if W = 0 then Required:=Required + MinCell else Required:=Required + Min(W, MinCell);
    if Required > ARect.Width then Break;
    Inc(Count);
    if W = 0 then Inc(Flexible) else Fixed:=Fixed + W;
  end;
  Available:=ARect.Width - Max(0, Count - 1) * Gap;
  Scale:=1;
  if (Count > 1) AND (Fixed > 0) then Scale:=Min(1.0, (Available - Flexible * MinCell) / Fixed);
  Share:=(Available - Fixed * Scale) / Max(1, Flexible);
  Detail:=GuiMixColor(Style.DisabledTextColor, AColor, 0.42);
  if Style.ClassicEdges AND (AIndex = PopupHighlight) then Detail:=AColor;
  PreviousFont:=ACanvas.FontName;
  ACanvas.FontName:=FontName;
  try
    if Count < 2 then
    begin
      PaintCell(ACanvas, AIndex, 0, ARect, AColor, False);
      Exit;
    end;
    X:=ARect.Left;
    for I:=0 to Count - 1 do
    begin
      if FColumns[I].FWidth = 0 then W:=Share else W:=FColumns[I].FWidth * Scale;
      Cell:=GuiRect(Round(X), ARect.Top, Round(X + W) - Round(X), ARect.Height);
      X:=X + W + Gap;
      if Cell.Width <= 0 then Continue;
      ACanvas.PushClipRect(Cell);
      try
        if I = 0 then PaintCell(ACanvas, AIndex, I, Cell, AColor, False)
        else PaintCell(ACanvas, AIndex, I, Cell, Detail, False);
      finally
        ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.FontName:=PreviousFont;
  end;
end;

constructor TGuiImageComboBox.Create;
begin
  inherited Create;
  ItemHeight:=68;
  DropDownCount:=4;
  DropDownWidth:=344;
end;

procedure TGuiImageComboBox.PaintComboContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect;
  const AColor: TGuiColor; ACompact: Boolean);
var
  Details: TGuiImageComboDetails;
  Content, Frame, Line, Badge: TGuiRect;
  PreviousFont: String;
  TitleHeight, DetailHeight, GroupHeight, BadgeWidth, BadgeHeight, TextWidth: TGuiFloat;
  BadgeOnRight: Boolean;
  BadgeFill, BadgeInk, DetailInk: TGuiColor;
begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) then Exit;
  Details:=Default(TGuiImageComboDetails);
  Details.BadgeColor:=Style.CheckedBorderColor;
  if Assigned(FOnGetItemDetails) then FOnGetItemDetails(Self, AIndex, Details);
  Content:=ARect;
  ACanvas.PushClipRect(Content);
  try
    if Details.Thumbnail.Kind <> gdkNone then
    begin
      Frame:=Content;
      if ACompact then Frame.Height:=Min(28, Content.Height) else Frame.Height:=Min(58, Max(0, Content.Height - 6));
      Frame.Width:=Min(Frame.Height * 16 / 9, Content.Width * 0.4);
      Frame.Height:=Frame.Width * 9 / 16;
      Frame.Top:=Content.Top + (Content.Height - Frame.Height) / 2;
      GuiPaintImagePreview(ACanvas, Frame, Details.Thumbnail, Style, (AIndex = SelectedIndex) AND NOT ACompact, Enabled);
      Content:=GuiInflateRect(Content, GuiBoxLTRB(Frame.Width + 10, 0, 0, 0));
    end;
    if ACompact OR ((Details.Subtitle = '') AND (Details.BadgeText = '')) then
    begin
      inherited PaintComboContent(ACanvas, AIndex, Content, AColor, ACompact);
      Exit;
    end;
    PreviousFont:=ACanvas.FontName;
    try
      ACanvas.FontName:=FontName;
      TitleHeight:=Max(1, ACanvas.MeasureText('Ag').Height);
      TextWidth:=ACanvas.MeasureText(CellText[AIndex, 0]).Width;
      if FDetailFontName <> '' then ACanvas.FontName:=FDetailFontName;
      DetailHeight:=Max(1, ACanvas.MeasureText('Ag').Height);
      if Details.Subtitle <> '' then TextWidth:=Max(TextWidth, ACanvas.MeasureText(Details.Subtitle).Width);
      BadgeWidth:=Min(Content.Width, ACanvas.MeasureText(Details.BadgeText).Width + 14);
      BadgeHeight:=DetailHeight + 4;
      BadgeOnRight:=(Details.BadgeText <> '') AND (TextWidth + BadgeWidth + 14 <= Content.Width);
      GroupHeight:=TitleHeight;
      if Details.Subtitle <> '' then GroupHeight:=GroupHeight + DetailHeight + 3;
      if (Details.BadgeText <> '') AND NOT BadgeOnRight then GroupHeight:=GroupHeight + BadgeHeight + 2;
      Line:=GuiRect(Content.Left, Round(Content.Top + Max(0, (Content.Height - GroupHeight) / 2)), Content.Width, TitleHeight);
      if BadgeOnRight then Line.Width:=Content.Width - BadgeWidth - 10;
      ACanvas.FontName:=FontName;
      inherited PaintComboContent(ACanvas, AIndex, Line, AColor, False);
      if FDetailFontName <> '' then ACanvas.FontName:=FDetailFontName;
      Line.Top:=Line.Top + TitleHeight;
      DetailInk:=GuiMixColor(Style.DisabledTextColor, AColor, 0.24);
      if Style.ClassicEdges AND (AIndex = PopupHighlight) then DetailInk:=AColor;
      if Details.Subtitle <> '' then
      begin
        Line.Top:=Line.Top + 3;
        Line.Height:=DetailHeight;
        ACanvas.PushClipRect(Line);
        try
          ACanvas.DrawText(Details.Subtitle, Line, DetailInk, ghtaLeft, gvtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
        Line.Top:=Line.Top + DetailHeight;
      end;
      if Details.BadgeText <> '' then
      begin
        Badge:=GuiRect(Content.Left, Line.Top + 2, BadgeWidth, BadgeHeight);
        if BadgeOnRight then
          Badge:=GuiRect(Content.Left + Content.Width - BadgeWidth, Round(Content.Top + (Content.Height - BadgeHeight) / 2), BadgeWidth, BadgeHeight);
        BadgeFill:=GuiMixColor(Style.BackgroundColor, Details.BadgeColor, 0.23);
        BadgeInk:=GuiMixColor(Details.BadgeColor, AColor, 0.72);
        if Style.ClassicEdges then BadgeInk:=Style.TextColor;
        ACanvas.FillRoundedRect(Badge, 4, BadgeFill);
        ACanvas.DrawRoundedBorder(Badge, 4, 1, GuiMixColor(BadgeFill, Details.BadgeColor, 0.5));
        ACanvas.PushClipRect(Badge);
        try
          ACanvas.DrawText(Details.BadgeText, Badge, BadgeInk, ghtaCenter, gvtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
      end;
    finally
      ACanvas.FontName:=PreviousFont;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiComboBox.ClosePopup;
begin
  ClearSearch;
  FKeyboardHighlight:=False;
  FDraggingPopupBar:=False;
  FDroppedDown:=False;
  FHoveredIndex:=-1;
end;

procedure TGuiComboBox.PaintOverlay(ACanvas: TGuiCanvas);
var
  DropRect: TGuiRect;
  ItemsRect: TGuiRect;
  ItemRect, TextRect, Footer: TGuiRect;
  I, Rows, Hot: Integer;
  Ink: TGuiColor;
begin
  if FDroppedDown then
  begin
    DropRect:=DropDownRect;
    if NOT Enabled OR NOT Visible OR (LastPopupIndex < 0) OR (DropRect.Height <= 0) OR (DropRect.Width <= 0) then ClosePopup;
  end;
  if FDroppedDown then
  begin
    NormalizePopupScroll;
    Rows:=GetVisibleItemCount;
    Hot:=PopupHighlight;
    if Style.ClassicEdges then
    begin
      ACanvas.FillRect(DropRect, Style.BackgroundColor);
      ACanvas.DrawBorder(DropRect, 1, Style.TextColor);
    end else
    begin
      PaintPopupShadow(ACanvas, DropRect);
      ACanvas.DrawSurface(Style.Background, DropRect, Style.CornerRadius);
      DrawControlBorder(ACanvas, DropRect, Style.BorderColor);
    end;
    ItemsRect:=GuiInflateRect(RowsRect, GuiBox(1));
    if NOT OverlayScrollBars AND (FItems.Count > Rows) then
      ItemsRect.Width:=Max(0, PopupTrackRect.Left - ItemsRect.Left);
    ACanvas.PushClipRect(ItemsRect);
    try
      for I:=FFirstVisible to Min(FItems.Count - 1, FFirstVisible + Rows - 1) do
      begin
        ItemRect:=GuiRect(ItemsRect.Left, DropRect.Top + ((I - FFirstVisible) * FItemHeight), ItemsRect.Width, FItemHeight);
        if IsSeparator(I) then
        begin
          PaintItemSeparator(ACanvas, ItemRect);
          Continue;
        end;
        Ink:=Style.TextColor;
        if Style.ClassicEdges then
        begin
          if I = Hot then
          begin
            Ink:=GuiColor(255, 255, 255);
            ACanvas.FillRect(ItemRect, Style.FocusedBorderColor);
            if FKeyboardHighlight AND (Style.FocusWidth > 0) then
            begin
              TextRect:=GuiInflateRect(ItemRect, GuiBox(1));
              if FItems.Count > Rows then TextRect.Width:=Max(0, PopupTrackRect.Left - TextRect.Left - 1);
              GuiClassicFocus(ACanvas, TextRect, Ink);
            end;
          end;
        end else
        begin
          PaintItemBackground(ACanvas, ItemRect, I = FSelectedIndex);
          if (I=FHoveredIndex) AND (I<>FSelectedIndex) then
            ACanvas.DrawSurface(Style.HoverBackground,ItemRect,0);
          if (I=FHoveredIndex) AND FKeyboardHighlight then
            GuiPaintFocusIndicator(ACanvas,ItemRect,Style);
        end;
        TextRect:=ItemRect;
        if FItems.Count > Rows then
          TextRect.Width:=Max(0, PopupTrackRect.Left - 4 - TextRect.Left);
        ACanvas.PushClipRect(TextRect);
        try
          if Style.ClassicEdges then TextRect:=GuiInflateRect(TextRect, GuiBoxLTRB(4, 1, 4, 1))
          else TextRect:=GuiInflateRect(TextRect, GuiBoxLTRB(8, 2, 8, 2));
          PaintComboRow(ACanvas, I, TextRect, Ink);
        finally
          ACanvas.PopClipRect;
        end;
      end;
    finally
      ACanvas.PopClipRect;
    end;
    Footer:=GuiInflateRect(ActionRect(DropRect), GuiBox(1));
    if (Footer.Height > 0) AND (Footer.Width > 0) then
    begin
      ACanvas.PushClipRect(Footer);
      try
        Ink:=Style.TextColor;
        if Style.ClassicEdges AND (Hot = FItems.Count) then
        begin
          Ink:=GuiColor(255, 255, 255);
          ACanvas.FillRect(Footer, Style.FocusedBorderColor);
          if FKeyboardHighlight AND (Style.FocusWidth > 0) then GuiClassicFocus(ACanvas, GuiInflateRect(Footer, GuiBox(1)), Ink);
        end
        else if FHoveredIndex = FItems.Count then
        begin
          ACanvas.DrawSurface(Style.HoverBackground, Footer, Style.CornerRadius);
          if FKeyboardHighlight then GuiPaintFocusIndicator(ACanvas, Footer, Style);
        end;
        ACanvas.FillRect(GuiRect(Footer.Left + 6, Footer.Top, Max(0, Footer.Width - 12), 1), Style.BorderColor);
        DrawControlText(ACanvas, FActionCaption, Footer, Ink, ghtaCenter, gvtaCenter);
      finally
        ACanvas.PopClipRect;
      end;
    end;
    if FItems.Count > Rows then
      PaintScrollBar(ACanvas, PopupTrackRect, PopupThumbRect, goVertical, FDraggingPopupBar, OverlayScrollBars);
  end;

  inherited PaintOverlay(ACanvas);
end;

function TGuiComboBox.WantsTextInput: Boolean;
begin
  Result:=NOT ReadOnly OR TypeAhead;
end;

function TGuiComboBox.PopupOpen: Boolean;
begin
  Result:=DroppedDown;
end;

function TGuiComboBox.SuppressReleaseClick: Boolean;
begin
  Result:=FSeparatorPressed OR inherited;
end;

function TGuiComboBox.OpenDefaultPopup(const APoint: TGuiPoint): Boolean;
begin
  Result:=Editable AND inherited OpenDefaultPopup(APoint);
end;

procedure TGuiComboBox.HandleEvent(var AEvent: TGuiEvent);
var
  Index,Revision: Integer;
  NowValue: UInt64;
  procedure Navigate(ATarget, ADirection: Integer);
  var Last, Target: Integer;
  begin
    if FDroppedDown then Last:=LastPopupIndex else Last:=FItems.Count - 1;
    Target:=GuiSelectableIndex(ATarget, Last, ADirection, IsSeparator);
    if Target < 0 then Exit;
    if FDroppedDown then MoveHighlight(Target) else SelectedIndex:=Target;
  end;
begin
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then FSeparatorPressed:=False;
  if AEvent.Kind IN [gekCancel,gekBlur] then
  begin
    FEditingPointer:=False;
    ClosePopup;
    if AEvent.Kind=gekCancel then CancelEdit;
    inherited;
    Exit;
  end;
  if NOT Enabled then
  begin
    ClosePopup;
    Exit;
  end;
  if NOT Editable AND FTypeAhead then
  begin
    if AEvent.Kind=gekTextEditing then
    begin
      FSearchComposing:=AEvent.Text<>'';
      AEvent.Handled:=True;
      Exit;
    end;
    if AEvent.Kind=gekTextInput then
    begin
      FSearchComposing:=False;
      AEvent.Handled:=True;
      Search(String(AEvent.Text));
      Exit;
    end;
    if FSearchComposing AND (AEvent.Kind=gekKeyDown) then
    begin
      if AEvent.KeyCode=27 then ClearSearch;
      AEvent.Handled:=True;
      Exit;
    end;
    if (AEvent.Kind=gekKeyDown) AND (AEvent.KeyCode=32) AND (FSearchPrefix<>'') then
    begin
      NowValue:=SearchTime;
      if NowValue>=FSearchStamp then
        if NowValue-FSearchStamp<FTypeAheadTimeout then
        begin
          AEvent.Handled:=True;
          Exit;
        end;
    end;
  end;
  if AEvent.Kind IN [gekMouseDown,gekMouseWheel] then ClearSearch;
  if AEvent.Kind=gekKeyDown then
    case AEvent.KeyCode of
      13,27,32,$40000052,$40000051,$4000004A,$4000004D,$4000004B,$4000004E,$4000003D: ClearSearch;
    end;
  if Editable then
  begin
    if (CompositionText<>'') AND (AEvent.Kind IN [gekKeyDown,gekTextInput,gekTextEditing]) then
    begin
      inherited;
      Exit;
    end;
    if AEvent.Kind IN [gekTextInput,gekTextEditing] then
    begin
      inherited;
      Exit;
    end;
    if (AEvent.Kind=gekMouseDown) AND (AEvent.Button=gmbLeft) AND GuiRectContains(AbsoluteBounds,AEvent.Position) AND
      (AEvent.Position.X<AbsoluteBounds.Left+AbsoluteBounds.Width-ArrowWidth) then
    begin
      ClosePopup;
      FEditingPointer:=True;
      inherited;
      Exit;
    end;
    if FEditingPointer AND (AEvent.Kind IN [gekMouseMove,gekMouseUp]) then
    begin
      if (AEvent.Kind=gekMouseUp) AND (AEvent.Button=gmbLeft) then FEditingPointer:=False;
      inherited;
      Exit;
    end;
    if AEvent.Kind=gekKeyDown then
    begin
      case AEvent.KeyCode of
        13,27,$40000052,$40000051,$4000004B,$4000004E,$4000003D: ;
        $4000004A,$4000004D: if NOT FDroppedDown then
        begin
          inherited;
          Exit;
        end;
      else inherited;
      Exit;
      end;
    end;
  end;
  if (AEvent.Kind IN [gekMouseDown,gekMouseUp]) AND (AEvent.Button<>gmbLeft) then Exit;
  if Editable AND (AEvent.Kind=gekMouseDown) then CancelComposition;
  if HandlePopupScroll(AEvent) then Exit;
  Revision:=FItemsRevision;
  HandleControlEvent(AEvent);
  if Revision<>FItemsRevision then
  begin
    AEvent.Handled:=True;
    Exit;
  end;

  case AEvent.Kind of
    gekMouseWheel:
    begin
      if FDroppedDown then
      begin
        FFirstVisible:=EnsureRange(FFirstVisible - Round(AEvent.Delta.Y), 0, Max(0, FItems.Count - Max(1,GetVisibleItemCount)));
        FHoveredIndex:=-1;
        FKeyboardHighlight:=False;
        AEvent.Handled:=True;
      end;
    end;
    gekBlur:
    begin
      FDroppedDown:=False;
      FHoveredIndex:=-1;
    end;

    gekMouseLeave:
    begin
      if NOT FKeyboardHighlight then FHoveredIndex:=-1;
    end;

    gekMouseMove:
    begin
      if FDroppedDown then
      begin
        Index:=ItemIndexAtPoint(AEvent.Position);
        if IsSeparator(Index) then Index:=-1;
        if Index>=0 then
        begin
          FHoveredIndex:=Index;
          FKeyboardHighlight:=False;
        end
        else if NOT FKeyboardHighlight then FHoveredIndex:=-1;
        AEvent.Handled:=True;
      end;
    end;

    gekMouseDown:
    begin
      if FDroppedDown then
      begin
        Index:=ItemIndexAtPoint(AEvent.Position);
        if Index >= 0 then
        begin
          AEvent.Handled:=True;
          FSeparatorPressed:=IsSeparator(Index);
          if FSeparatorPressed then Exit;
          FHoveredIndex:=Index;
          AcceptSelection;
          Exit;
        end else
        begin
          ClosePopup;
        end;
      end else
      begin
        if GuiRectContains(AbsoluteBounds,AEvent.Position) then SetDroppedDown(True);
      end;

      AEvent.Handled:=True;
    end;

    gekKeyDown:
    begin
      case AEvent.KeyCode of
        13, 32:
        begin
          AEvent.Handled:=True;
          if AEvent.KeyRepeat then Exit;
          if FDroppedDown then
          begin
            AcceptSelection;
            Exit;
          end;
          if Editable then
          begin
            AcceptText;
            Exit;
          end;
          SetDroppedDown(True);
        end;

        27:
        begin
          if FDroppedDown then ClosePopup else if Editable then CancelEdit;
          AEvent.Handled:=True;
        end;

        $40000052, $40000051, $4000004A, $4000004D, $4000004B, $4000004E:
        begin
          AEvent.Handled:=True;
          if FDroppedDown then Index:=PopupHighlight else Index:=FSelectedIndex;
          case AEvent.KeyCode of
            $40000052: Navigate(Index - 1, -1);
            $40000051: Navigate(Index + 1, 1);
            $4000004A: Navigate(0, 1);
            $4000004D: Navigate(LastPopupIndex, -1);
            $4000004B: Navigate(Index - Max(1, GetVisibleItemCount), -1);
            $4000004E: Navigate(Index + Max(1, GetVisibleItemCount), 1);
          end;
        end;
        $4000003D:
        begin
          AEvent.Handled:=True;
          if NOT AEvent.KeyRepeat then SetDroppedDown(NOT FDroppedDown);
        end;
      end;
    end;
  end;
end;

function TGuiComboBox.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited HitTest(APoint);
end;

function TGuiComboBox.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited HitTestOverlay(APoint);

  if Assigned(Result) then
    Exit;

  if FDroppedDown AND Visible AND Enabled AND GuiRectContains(DropDownRect, APoint) then
    Result:=Self;
end;

function TGuiHeaderControl.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited MouseCursorAt(APoint);
  if Enabled AND (Cursor = gmcAuto) AND
    ((FResizingColumn >= 0) OR (ResizeColumnAtPoint(APoint) >= 0)) then
    Result:=gmcSizeWE;
end;

function TGuiListView.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited MouseCursorAt(APoint);
  if Enabled AND (Cursor = gmcAuto) AND
    ((FResizingColumn >= 0) OR (ResizeColumnAtPoint(APoint) >= 0)) then
    Result:=gmcSizeWE;
end;

procedure TGuiWheelPicker.UpdateInteraction(AStage: TGuiInteractionStage);
begin
  if AStage = gisMotion then
    UpdateMotion;
end;

end.
