unit PasSDL3.GUI.Controls.DataGrid;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Data.Pages, PasSDL3.GUI.Columns, PasSDL3.GUI.Selection, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Lists;

type
  TGuiGridDataType = (ggdText, ggdInteger, ggdFloat, ggdBoolean);
  TGuiGridQueryEvent = procedure(Sender: TGuiControl; const AFilter: String; const ASort: TGuiSortKeys) of object;
  TGuiGridReadEvent = function(Sender: TGuiControl; ARow, AColumn: Integer): String of object;
  TGuiGridWriteEvent = function(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean of object;
  TGuiGridColumn = record
  private
    FCaption: String;
    FWidth: TGuiFloat;
    FDataType: TGuiGridDataType;
    FReadOnly: Boolean;
  public
    property Caption: String read FCaption;
    property Width: TGuiFloat read FWidth;
    property DataType: TGuiGridDataType read FDataType;
    property ReadOnly: Boolean read FReadOnly;
  end;

  TGuiDataGrid = class(TGuiControl)
  private type
    TRow = array of String;
  private
    FSelectionLink: TGuiSelectionLink;
    FOnItemKey: TGuiItemKeyEvent;
    function GetSelection: TGuiSelection;
    procedure SetSelection(AValue: TGuiSelection);
    function SelectionKey(AIndex: Integer): String;
  private
    FPages: TGuiPageCache;
    FLayout: TGuiColumnLayout;
    FColumns: array of TGuiGridColumn;
    FRows: array of TRow;
    FOrder: TGuiIndexArray;
    FVirtualCount, FVisibleCount, FRow, FColumn, FSortColumn: Integer;
    FHeaderDown, FResize, FEditRow, FEditColumn: Integer;
    FDirection: TGuiSortDirection;
    FFilter: String;
    FSortKeys: TGuiSortKeys;
    FOnQuery: TGuiGridQueryEvent;
    FDirty, FDragging, FReadOnly, FInvalid, FExtendSort, FSortOnHeaderClick: Boolean;
    FScroll, FStart, FInitial, FPairWidth, FScale: TGuiFloat;
    FEditor: TGuiEdit;
    FOnRead: TGuiGridReadEvent;
    FOnWrite: TGuiGridWriteEvent;
    FOnSelect, FOnChange, FOnActivate: TGuiNotifyEvent;
    function GetLayout: TGuiColumnLayout;
    procedure LayoutChanged(Sender: TObject);
    procedure PaintCells(ACanvas: TGuiCanvas; ARow: Integer);
    procedure PaintRows(ACanvas: TGuiCanvas; const AView: TGuiRect);
    function GetColumnCount: Integer;
    function GetColumn(AIndex: Integer): TGuiGridColumn;
    function GetRowCount: Integer;
    function GetVisibleCount: Integer;
    function GetSelectedRow: Integer;
    function GetEditing: Boolean;
    function GetMaxScroll: TGuiFloat;
    function GetCell(ARow, AColumn: Integer): String;
    procedure SetCell(ARow, AColumn: Integer; const AValue: String);
    procedure SetFilter(const AValue: String);
    procedure SetScroll(AValue: TGuiFloat);
    procedure SetReadOnly(AValue: Boolean);
    procedure BuildView;
    procedure QueryChanged;
    procedure SetQuery(AValue: TGuiGridQueryEvent);
    procedure Reveal;
    procedure PlaceEditor;
    procedure HideEditor(ARestoreFocus: Boolean);
    function FinishEdit(ARestoreFocus: Boolean): Boolean;
    function SelectionArea: TGuiSelectionArea;
    function Body: TGuiRect;
    function Track: TGuiRect;
    function Thumb: TGuiRect;
    function ColumnAt(X: TGuiFloat): Integer;
    function DividerAt(const P: TGuiPoint): Integer;
    procedure ClickCell(const AEvent: TGuiEvent);
    procedure KeyDown(var AEvent: TGuiEvent);
    procedure PaintHeader(ACanvas: TGuiCanvas);
    procedure PaintRow(ACanvas: TGuiCanvas; ARow: Integer; AHeight: TGuiFloat);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsSelected(AIndex: Integer): Boolean;
    property Selection: TGuiSelection read GetSelection write SetSelection;
    property OnItemKey: TGuiItemKeyEvent read FOnItemKey write FOnItemKey;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    function SuppressReleaseClick: Boolean; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddColumn(const ACaption: String; AWidth: TGuiFloat; AType: TGuiGridDataType = ggdText; AReadOnly: Boolean = False): Integer;
    function AddRow(const AValues: array of String): Integer;
    procedure ClearRows;
    procedure SetPagedRows(ACount: Integer; ARequest: TGuiPageRequestEvent;
      APageRows: Integer = 32; APageColumns: Integer = 8; ALimit: Integer = 32);
    property Pages: TGuiPageCache read FPages;
    procedure SetVirtualRows(ACount: Integer; ARead: TGuiGridReadEvent; AWrite: TGuiGridWriteEvent = nil);
    procedure Refresh;
    procedure SortByColumn(AColumn: Integer; ADirection: TGuiSortDirection = gsdAscending);
    procedure SortByColumns(const AKeys: array of TGuiSortKey);
    function SortKeys: TGuiSortKeys;
    property OnQuery: TGuiGridQueryEvent read FOnQuery write SetQuery;
    function SourceRow(AViewRow: Integer): Integer;
    function CellRect(AViewRow, AColumn: Integer): TGuiRect;
    procedure SelectCell(AViewRow, AColumn: Integer);
    function TrySetCell(ARow, AColumn: Integer; const AValue: String): Boolean;
    function BeginEdit: Boolean;
    function CommitEdit: Boolean;
    procedure CancelEdit;
    procedure DetachedFromContext; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    property ColumnLayout: TGuiColumnLayout read GetLayout;
    property ColumnCount: Integer read GetColumnCount;
    property Columns[AIndex: Integer]: TGuiGridColumn read GetColumn;
    property RowCount: Integer read GetRowCount;
    property VisibleCount: Integer read GetVisibleCount;
    property Cells[ARow, AColumn: Integer]: String read GetCell write SetCell;
    property SelectedRow: Integer read GetSelectedRow;
    property SelectedColumn: Integer read FColumn;
    property SortOnHeaderClick: Boolean read FSortOnHeaderClick write FSortOnHeaderClick;
    property SortColumn: Integer read FSortColumn;
    property SortDirection: TGuiSortDirection read FDirection;
    property Filter: String read FFilter write SetFilter;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property ScrollY: TGuiFloat read FScroll write SetScroll;
    property MaxScrollY: TGuiFloat read GetMaxScroll;
    property Editor: TGuiEdit read FEditor;
    property Editing: Boolean read GetEditing;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property OnActivate: TGuiNotifyEvent read FOnActivate write FOnActivate;
  end;

implementation

uses SysUtils, Math, StrUtils;

const
  HEADER_HEIGHT = 32;
  ROW_HEIGHT = 28.0;

type
  TCellEditor = class(TGuiEdit)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TCellEditor.HandleEvent(var AEvent: TGuiEvent);
var Grid: TGuiDataGrid;
begin
  Grid:=TGuiDataGrid(Parent);
  if Assigned(Grid) AND Grid.Editing then
  begin
    if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') AND ((AEvent.KeyCode = 13) OR (AEvent.KeyCode = 27)) then
    begin
      AEvent.Handled:=True;
      if AEvent.KeyCode = 13 then Grid.CommitEdit else Grid.CancelEdit;
      Exit;
    end;
    if AEvent.Kind = gekCancel then Grid.HideEditor(False);
    if AEvent.Kind = gekBlur then
    begin
      inherited;
      Grid.FinishEdit(False);
      Exit;
    end;
  end;
  inherited;
end;

function GridNumber(const S: String; out AValue: Double): Boolean;
var Settings: TFormatSettings;
begin
  Settings:=FormatSettings;
  Settings.DecimalSeparator:='.';
  Settings.ThousandSeparator:=#0;
  Result:=TryStrToFloat(S, AValue, Settings) AND NOT IsNan(AValue) AND NOT IsInfinite(AValue);
end;

function Validate(var S: String; AType: TGuiGridDataType): Boolean;
var I: Int64;
    D: Double;
begin
  Result:=True;
  case AType of
    ggdInteger: Result:=TryStrToInt64(S, I);
    ggdFloat: Result:=GridNumber(S, D);
    ggdBoolean:
      if SameText(S, 'true') OR (S = '1') then S:='True'
      else if SameText(S, 'false') OR (S = '0') then S:='False'
      else Result:=False;
  end;
end;

destructor TGuiDataGrid.Destroy;
begin
  FreeAndNil(FPages);
  FreeAndNil(FLayout);
  FreeAndNil(FSelectionLink);
  inherited;
end;

function TGuiDataGrid.GetSelection: TGuiSelection;
begin
  Result:=FSelectionLink.Model;
end;

procedure TGuiDataGrid.SetSelection(AValue: TGuiSelection);
begin
  FSelectionLink.Model:=AValue;
end;

function TGuiDataGrid.SelectionKey(AIndex: Integer): String;
begin
  if Assigned(FOnItemKey) then Result:=FOnItemKey(Self, SourceRow(AIndex))
  else Result:=IntToStr(SourceRow(AIndex));
end;

function TGuiDataGrid.IsSelected(AIndex: Integer): Boolean;
begin
  Result:=(AIndex >= 0) AND (AIndex < VisibleCount) AND FSelectionLink.Selected(AIndex, AIndex = FRow);
end;

function TGuiDataGrid.SuppressReleaseClick: Boolean;
begin
  Result:=FSelectionLink.Suppress OR inherited SuppressReleaseClick;
end;

constructor TGuiDataGrid.Create;
begin
  inherited;
  OverlayScrollBars:=True;
  FSelectionLink:=TGuiSelectionLink.Create(SelectionKey);
  CanFocus:=True;
  TabStop:=True;
  ClipChildren:=True;
  Bounds:=GuiRect(0, 0, 540, 300);
  FHeaderDown:=-1;
  FResize:=-1;
  FSortOnHeaderClick:=True;
  FSortColumn:=-1;
  FRow:=-1;
  FEditor:=TCellEditor.Create;
  FEditor.Visible:=False;
  Add(FEditor);
end;

function TGuiDataGrid.GetLayout: TGuiColumnLayout;
var I: Integer;
begin
  if NOT Assigned(FLayout) then
  begin
    FLayout:=TGuiColumnLayout.Create(LayoutChanged);
    for I:=0 to ColumnCount - 1 do FLayout.Add(FColumns[I].Caption, FColumns[I].Width);
  end;
  Body;
  Result:=FLayout;
end;

procedure TGuiDataGrid.LayoutChanged(Sender: TObject);
begin
  SetScroll(FScroll);
end;

function TGuiDataGrid.GetColumnCount: Integer;
begin
  Result:=Length(FColumns);
end;

function TGuiDataGrid.GetColumn(AIndex: Integer): TGuiGridColumn;
begin
  if (AIndex < 0) OR (AIndex >= ColumnCount) then raise ERangeError.Create('Invalid grid column');
  Result:=FColumns[AIndex];
  if Assigned(FLayout) then Result.FWidth:=FLayout.Width[AIndex];
end;

function TGuiDataGrid.GetRowCount: Integer;
begin
  if Assigned(FPages) OR Assigned(FOnRead) then Result:=FVirtualCount else Result:=Length(FRows);
end;

function TGuiDataGrid.AddColumn(const ACaption: String; AWidth: TGuiFloat; AType: TGuiGridDataType; AReadOnly: Boolean): Integer;
begin
  if RowCount > 0 then raise EArgumentException.Create('Define columns before adding rows');
  if IsNan(AWidth) OR IsInfinite(AWidth) OR (AWidth < 32) then raise EArgumentException.Create('Column width must be at least 32');
  Result:=ColumnCount;
  SetLength(FColumns, Result + 1);
  FColumns[Result].FCaption:=ACaption;
  FColumns[Result].FWidth:=AWidth;
  FColumns[Result].FDataType:=AType;
  FColumns[Result].FReadOnly:=AReadOnly;
  if Assigned(FLayout) then FLayout.Add(ACaption, AWidth);
end;

function TGuiDataGrid.AddRow(const AValues: array of String): Integer;
var I: Integer;
    Row: TRow;
begin
  if Assigned(FPages) OR Assigned(FOnRead) OR (Length(AValues) <> ColumnCount) OR (ColumnCount = 0) then
    raise EArgumentException.Create('A stored row requires one value per column');
  SetLength(Row, ColumnCount);
  for I:=0 to ColumnCount - 1 do
  begin
    Row[I]:=AValues[I];
    if NOT Validate(Row[I], FColumns[I].DataType) then raise EArgumentException.Create('Invalid value for ' + FColumns[I].Caption);
  end;
  Result:=RowCount;
  SetLength(FRows, Result + 1);
  FRows[Result]:=Row;
  FDirty:=True;
end;

procedure TGuiDataGrid.ClearRows;
begin
  HideEditor(False);
  FreeAndNil(FPages);
  FSelectionLink.Cancel;
  FOnRead:=nil;
  FOnWrite:=nil;
  FVirtualCount:=0;
  FRows:=nil;
  FOrder:=nil;
  FRow:=-1;
  FScroll:=0;
  FDirty:=True;
end;

procedure TGuiDataGrid.SetPagedRows(ACount: Integer; ARequest: TGuiPageRequestEvent;
  APageRows, APageColumns, ALimit: Integer);
var Cache: TGuiPageCache;
begin
  Cache:=TGuiPageCache.Create(ACount, ColumnCount, ARequest, APageRows, APageColumns, ALimit);
  ClearRows;
  FVirtualCount:=ACount;
  FPages:=Cache;
  FPages.Reset(FFilter, FSortKeys);
end;

procedure TGuiDataGrid.SetVirtualRows(ACount: Integer; ARead: TGuiGridReadEvent; AWrite: TGuiGridWriteEvent);
begin
  if (ACount < 0) OR NOT Assigned(ARead) OR (ColumnCount = 0) then raise EArgumentException.Create('Invalid virtual data source');
  ClearRows;
  FVirtualCount:=ACount;
  FOnRead:=ARead;
  FOnWrite:=AWrite;
end;

function TGuiDataGrid.GetCell(ARow, AColumn: Integer): String;
begin
  if (ARow < 0) OR (ARow >= RowCount) OR (AColumn < 0) OR (AColumn >= ColumnCount) then raise ERangeError.Create('Invalid grid cell');
  if Assigned(FPages) then
  begin
    case FPages.Read(ARow, AColumn, Result) of
      gpsLoading: Result:='Loading...';
      gpsError: Result:='Error: ' + Result;
    end;
  end
  else if Assigned(FOnRead) then Result:=FOnRead(Self, ARow, AColumn) else Result:=FRows[ARow][AColumn];
end;

procedure TGuiDataGrid.SetCell(ARow, AColumn: Integer; const AValue: String);
begin
  if NOT TrySetCell(ARow, AColumn, AValue) then raise EArgumentException.Create('Grid edit rejected');
end;

function TGuiDataGrid.TrySetCell(ARow, AColumn: Integer; const AValue: String): Boolean;
var S: String;
    Guard: TControlGuard;
begin
  Result:=False;
  if Assigned(FPages) OR FReadOnly OR (ARow < 0) OR (ARow >= RowCount) OR (AColumn < 0) OR (AColumn >= ColumnCount) OR FColumns[AColumn].ReadOnly then Exit;
  S:=AValue;
  if NOT Validate(S, FColumns[AColumn].DataType) then Exit;
  if Assigned(FOnRead) then
  begin
    if NOT Assigned(FOnWrite) then Exit;
    BeginGuard(Guard);
    try
      Result:=FOnWrite(Self, ARow, AColumn, S);
      if NOT Guard.Alive OR NOT Result then Exit;
    finally
      if Guard.Alive then EndGuard(Guard);
    end;
  end
  else FRows[ARow][AColumn]:=S;
  Result:=True;
  FDirty:=True;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiDataGrid.Refresh;
begin
  if Assigned(FPages) then FPages.Clear;
  HideEditor(False);
  FDirty:=True;
end;

procedure TGuiDataGrid.SetFilter(const AValue: String);
begin
  if FFilter = AValue then Exit;
  Refresh;
  FScroll:=0;
  FFilter:=AValue;
  QueryChanged;
end;

procedure TGuiDataGrid.SortByColumn(AColumn: Integer; ADirection: TGuiSortDirection);
begin
  if AColumn = -1 then SortByColumns([])
  else SortByColumns([GuiSortKey(AColumn, ADirection)]);
end;

function TGuiDataGrid.SortKeys: TGuiSortKeys;
begin
  Result:=Copy(FSortKeys, 0, Length(FSortKeys));
end;

procedure TGuiDataGrid.SortByColumns(const AKeys: array of TGuiSortKey);
begin
  FSortKeys:=GuiCheckedSort(AKeys, ColumnCount);
  Refresh;
  FSortColumn:=-1;
  if Length(FSortKeys) > 0 then
  begin
    FSortColumn:=FSortKeys[0].Column;
    FDirection:=FSortKeys[0].Direction;
  end;
  FScroll:=0;
  QueryChanged;
end;

procedure TGuiDataGrid.SetQuery(AValue: TGuiGridQueryEvent);
begin
  FOnQuery:=AValue;
  Refresh;
  QueryChanged;
end;

procedure TGuiDataGrid.QueryChanged;
begin
  FSelectionLink.Cancel;
  if Assigned(FPages) then FPages.Reset(FFilter, FSortKeys);
  if Assigned(FOnQuery) then FOnQuery(Self, FFilter, SortKeys);
end;

procedure TGuiDataGrid.BuildView;
type
  TKey = record
    FText: String;
    FInteger: Int64;
    FNumber: Double;
  end;
var
  Keys: array of array of TKey;
  Temp: TGuiIndexArray;
  Kind: TGuiGridDataType;
  I, J, K, OldSource: Integer;
  Match: Boolean;
  function CompareKey(A, B, Index: Integer): Integer;
  begin
    case FColumns[FSortKeys[Index].Column].DataType of
      ggdInteger:
        if Keys[Index][A].FInteger < Keys[Index][B].FInteger then Result:=-1
        else if Keys[Index][A].FInteger > Keys[Index][B].FInteger then Result:=1
        else Result:=0;
      ggdFloat:
        if Keys[Index][A].FNumber < Keys[Index][B].FNumber then Result:=-1
        else if Keys[Index][A].FNumber > Keys[Index][B].FNumber then Result:=1
        else Result:=0;
    else
      Result:=CompareText(Keys[Index][A].FText, Keys[Index][B].FText);
    end;
    if FSortKeys[Index].Direction = gsdDescending then Result:=-Result;
  end;
  function Compare(A, B: Integer): Integer;
  var Index: Integer;
  begin
    Result:=0;
    for Index:=0 to High(FSortKeys) do
    begin
      Result:=CompareKey(A, B, Index);
      if Result <> 0 then Exit;
    end;
  end;
  procedure Sort(L, R: Integer);
  var A, B, M, K: Integer;
  begin
    if L >= R then Exit;
    M:=L + (R - L) DIV 2;
    Sort(L, M);
    Sort(M + 1, R);
    A:=L;
    B:=M + 1;
    for K:=L to R do
      if (B > R) OR ((A <= M) AND (Compare(FOrder[A], FOrder[B]) <= 0)) then
      begin
        Temp[K]:=FOrder[A];
        Inc(A);
      end
      else
      begin
        Temp[K]:=FOrder[B];
        Inc(B);
      end;
    for K:=L to R do FOrder[K]:=Temp[K];
  end;
begin
  if NOT FDirty then Exit;
  OldSource:=FRow;
  if (FRow >= 0) AND (FRow < Length(FOrder)) then OldSource:=FOrder[FRow];
  FOrder:=nil;
  FVisibleCount:=RowCount;
  if NOT Assigned(FPages) AND NOT Assigned(FOnQuery) AND ((FFilter <> '') OR (FSortColumn >= 0)) then
  begin
    SetLength(FOrder, RowCount);
    FVisibleCount:=0;
    for I:=0 to RowCount - 1 do
    begin
      Match:=FFilter = '';
      if NOT Match then
        for J:=0 to ColumnCount - 1 do
          if ContainsText(Cells[I, J], FFilter) then
          begin
            Match:=True;
            Break;
          end;
      if Match then
      begin
        FOrder[FVisibleCount]:=I;
        Inc(FVisibleCount);
      end;
    end;
    if FSortColumn >= 0 then
    begin
      SetLength(Keys, Length(FSortKeys));
      for K:=0 to High(FSortKeys) do
      begin
        Kind:=FColumns[FSortKeys[K].Column].DataType;
        SetLength(Keys[K], RowCount);
        for I:=0 to FVisibleCount - 1 do
        begin
          J:=FOrder[I];
          Keys[K][J].FText:=Cells[J, FSortKeys[K].Column];
          case Kind of
            ggdInteger: Keys[K][J].FInteger:=StrToInt64Def(Keys[K][J].FText, 0);
            ggdFloat: if NOT GridNumber(Keys[K][J].FText, Keys[K][J].FNumber) then Keys[K][J].FNumber:=0;
            ggdBoolean: Validate(Keys[K][J].FText, Kind);
          end;
        end;
      end;
      SetLength(Temp, FVisibleCount);
      Sort(0, FVisibleCount - 1);
    end;
    FRow:=-1;
    if OldSource >= 0 then
      for I:=0 to FVisibleCount - 1 do
        if FOrder[I] = OldSource then
        begin
          FRow:=I;
          Break;
        end;
  end
  else FRow:=Min(OldSource, FVisibleCount - 1);
  FDirty:=False;
end;

function TGuiDataGrid.GetVisibleCount: Integer;
begin
  BuildView;
  Result:=FVisibleCount;
end;

function TGuiDataGrid.GetSelectedRow: Integer;
begin
  BuildView;
  Result:=FRow;
end;

function TGuiDataGrid.SourceRow(AViewRow: Integer): Integer;
begin
  if (AViewRow < 0) OR (AViewRow >= VisibleCount) then Exit(-1);
  if Length(FOrder) = 0 then Result:=AViewRow else Result:=FOrder[AViewRow];
end;

function TGuiDataGrid.Body: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBoxLTRB(1, HEADER_HEIGHT, 1, 1));
  if Assigned(FLayout) AND FLayout.NeedsBar(Result.Width) then
    Result.Height:=Max(0, Result.Height - Max(12, Style.ScrollBarSize + 6));
  if VisibleCount * ROW_HEIGHT > Result.Height then
  begin
    if Assigned(FLayout) AND NOT FLayout.NeedsBar(Result.Width) AND
      FLayout.NeedsBar(Result.Width - Max(12, Style.ScrollBarSize + 6)) then
      Result.Height:=Max(0, Result.Height - Max(12, Style.ScrollBarSize + 6));
    Result.Width:=Max(0, Result.Width - Max(12, Style.ScrollBarSize + 6));
  end;
  if Assigned(FLayout) then FLayout.Prepare(Result, AbsoluteBounds, Style.ScrollBarSize, Style.ClassicEdges);
end;

function TGuiDataGrid.GetMaxScroll: TGuiFloat;
begin
  Result:=Max(0, VisibleCount * ROW_HEIGHT - Body.Height);
end;

function TGuiDataGrid.Track: TGuiRect;
begin
  if Style.ClassicEdges then
  begin
    Result:=GuiScrollTrackRect(GuiInflateRect(AbsoluteBounds, GuiBox(2)), goVertical, Max(8, Style.ScrollBarSize), HEADER_HEIGHT + 3 - 2, 0);
    if Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then Result.Height:=Max(0, Result.Height - Style.ScrollBarSize);
    Exit;
  end;
  if Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then
    Result:=GuiScrollTrackRect(AbsoluteBounds, goVertical, Max(8, Style.ScrollBarSize), HEADER_HEIGHT + 3, Style.ScrollBarSize + 5)
  else Result:=GuiScrollTrackRect(AbsoluteBounds, goVertical, Max(8, Style.ScrollBarSize), HEADER_HEIGHT + 3);
end;

function TGuiDataGrid.Thumb: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(Track, Style.ClassicEdges), Body.Height, MaxScrollY + Body.Height, FScroll);
end;

procedure TGuiDataGrid.SetScroll(AValue: TGuiFloat);
begin
  FScroll:=EnsureRange(AValue, 0.0, MaxScrollY);
  if Editing then PlaceEditor;
end;

function TGuiDataGrid.CellRect(AViewRow, AColumn: Integer): TGuiRect;
var I: Integer;
    R: TGuiRect;
    Total, Scale, X: TGuiFloat;
begin
  if (AColumn < 0) OR (AColumn >= ColumnCount) then raise ERangeError.Create('Invalid grid column');
  R:=Body;
  if Assigned(FLayout) then
  begin
    if AViewRow < 0 then Exit(FLayout.Cell(AColumn, AbsoluteBounds.Top + 1, HEADER_HEIGHT - 2));
    Exit(FLayout.Cell(AColumn, FLayout.RowTop(AViewRow, ROW_HEIGHT, FScroll), ROW_HEIGHT));
  end;
  Total:=0;
  X:=0;
  for I:=0 to ColumnCount - 1 do
  begin
    if I = AColumn then X:=Total;
    Total:=Total + FColumns[I].Width;
  end;
  Scale:=Min(1.0, R.Width / Total);
  Result:=GuiRect(R.Left + X * Scale, R.Top + (AViewRow * ROW_HEIGHT - FScroll), FColumns[AColumn].Width * Scale, ROW_HEIGHT);
  if AColumn = ColumnCount - 1 then Result.Width:=Max(0, R.Left + R.Width - Result.Left);
  if AViewRow < 0 then
  begin
    Result.Top:=AbsoluteBounds.Top + 1;
    Result.Height:=HEADER_HEIGHT - 2;
    if AColumn = ColumnCount - 1 then Result.Width:=Max(0, AbsoluteBounds.Left + AbsoluteBounds.Width - Result.Left - 1);
  end;
end;

function TGuiDataGrid.ColumnAt(X: TGuiFloat): Integer;
var I: Integer;
    R: TGuiRect;
begin
  if Assigned(FLayout) then
  begin
    Body;
    Exit(FLayout.Hit(X));
  end;
  for I:=0 to ColumnCount - 1 do
  begin
    R:=CellRect(-1, I);
    if (X >= R.Left) AND (X < R.Left + R.Width) then Exit(I);
  end;
  Result:=-1;
end;

function TGuiDataGrid.DividerAt(const P: TGuiPoint): Integer;
var I: Integer;
begin
  Result:=-1;
  if P.Y >= Body.Top then Exit;
  if Assigned(FLayout) then Exit(FLayout.Hit(P.X, True));
  for I:=1 to ColumnCount - 1 do
    if Abs(P.X - CellRect(-1, I).Left) <= 4 then Exit(I - 1);
end;

function TGuiDataGrid.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited;
  if Enabled AND ((FResize >= 0) OR (DividerAt(APoint) >= 0)) then Result:=gmcSizeWE;
end;

procedure TGuiDataGrid.Reveal;
var Y, Frozen: TGuiFloat;
begin
  if SelectedRow < 0 then Exit;
  Y:=FRow * ROW_HEIGHT;
  Frozen:=0;
  if Assigned(FLayout) then
  begin
    Body;
    FLayout.Reveal(FColumn);
    Frozen:=FLayout.FrozenHeight(VisibleCount, ROW_HEIGHT);
    if Y < Frozen then Exit;
  end;
  if Y < FScroll + Frozen then SetScroll(Y - Frozen)
  else if Y + ROW_HEIGHT > FScroll + Body.Height then SetScroll(Y + ROW_HEIGHT - Body.Height);
end;

procedure TGuiDataGrid.SelectCell(AViewRow, AColumn: Integer);
begin
  if (AColumn < 0) OR (AColumn >= ColumnCount) OR (AViewRow < -1) OR (AViewRow >= VisibleCount) then Exit;
  CancelEdit;
  FRow:=AViewRow;
  FColumn:=AColumn;
  Reveal;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

function TGuiDataGrid.GetEditing: Boolean;
begin
  Result:=FEditor.Visible;
end;

procedure TGuiDataGrid.SetReadOnly(AValue: Boolean);
begin
  FReadOnly:=AValue;
  if AValue then CancelEdit;
end;

procedure TGuiDataGrid.PlaceEditor;
var R, B: TGuiRect;
begin
  if NOT Editing then Exit;
  R:=CellRect(FRow, FColumn);
  B:=Body;
  if Assigned(FLayout) then
  begin
    B:=FLayout.RowClip(FRow, VisibleCount, ROW_HEIGHT);
    R:=FLayout.Clip(FColumn, R);
  end;
  { A Single scroll offset above 2^24 advances in two-pixel increments. }
  if (R.Width < 16) OR (R.Top < B.Top - 1.01) OR (R.Top + R.Height > B.Top + B.Height + 1.01) then
  begin
    HideEditor(False);
    Exit;
  end;
  R.Top:=Max(R.Top, B.Top);
  R.Height:=Min(R.Height, B.Top + B.Height - R.Top);
  B:=AbsoluteBounds;
  FEditor.Bounds:=GuiRect(R.Left - B.Left, R.Top - B.Top, R.Width, R.Height);
end;

procedure TGuiDataGrid.Arrange(const ABounds: TGuiRect);
begin
  inherited;
  SetScroll(FScroll);
end;

function TGuiDataGrid.BeginEdit: Boolean;
var S: String;
begin
  Result:=False;
  if Assigned(FPages) OR NOT Enabled OR FReadOnly OR (SelectedRow < 0) OR FColumns[FColumn].ReadOnly OR
    (Assigned(FOnRead) AND NOT Assigned(FOnWrite)) then Exit;
  if Assigned(FLayout) AND NOT FLayout.Visible[FColumn] then Exit;
  FEditRow:=SourceRow(FRow);
  FEditColumn:=FColumn;
  S:=Cells[FEditRow, FColumn];
  if FColumns[FColumn].DataType = ggdBoolean then
    Exit(TrySetCell(FEditRow, FColumn, BoolToStr(NOT (SameText(S, 'true') OR (S = '1')), True)));
  Reveal;
  FEditor.FontName:=FontName;
  FEditor.Padding:=GuiBoxLTRB(7, 1, 7, 1);
  FEditor.LoadText(S);
  FEditor.SelectAll;
  FEditor.Visible:=True;
  PlaceEditor;
  Result:=Editing;
  if Result AND Assigned(Context) then Context.SetFocus(FEditor);
end;

procedure TGuiDataGrid.HideEditor(ARestoreFocus: Boolean);
begin
  if NOT Editing then Exit;
  FEditor.Visible:=False;
  FInvalid:=False;
  if ARestoreFocus AND FEditor.Focused AND Assigned(Context) then Context.SetFocus(Self);
end;

function TGuiDataGrid.FinishEdit(ARestoreFocus: Boolean): Boolean;
var Guard: TControlGuard;
begin
  Result:=False;
  if NOT Editing then Exit;
  BeginGuard(Guard);
  try
    Result:=TrySetCell(FEditRow, FEditColumn, FEditor.Text);
    if NOT Guard.Alive then Exit;
    if Result OR NOT ARestoreFocus then HideEditor(ARestoreFocus)
    else
    begin
      FInvalid:=True;
      FEditor.SelectAll;
    end;
    if Guard.Alive AND Result then Reveal;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiDataGrid.CommitEdit: Boolean;
begin
  Result:=FinishEdit(True);
end;

procedure TGuiDataGrid.CancelEdit;
begin
  HideEditor(True);
end;

procedure TGuiDataGrid.DetachedFromContext;
begin
  if Assigned(FLayout) then FLayout.Cancel;
  if Assigned(FSelectionLink) then FSelectionLink.Cancel;
  inherited;
  FResize:=-1;
  FHeaderDown:=-1;
  FDragging:=False;
  HideEditor(False);
end;

procedure TGuiDataGrid.ClickCell(const AEvent: TGuiEvent);
var Col, Row, I: Integer;
    Total: TGuiFloat;
    Guard: TControlGuard;
begin
  if AEvent.Position.Y < Body.Top then
  begin
    FResize:=DividerAt(AEvent.Position);
    if FResize >= 0 then
    begin
      FStart:=AEvent.Position.X;
      if Assigned(FLayout) then
      begin
        FInitial:=FLayout.Width[FResize];
        Exit;
      end;
      Total:=0;
      for I:=0 to ColumnCount - 1 do Total:=Total + FColumns[I].Width;
      FScale:=Max(1, Total / Max(1, Body.Width));
      FInitial:=FColumns[FResize].Width;
      FPairWidth:=FInitial + FColumns[FResize + 1].Width;
      if FResize = ColumnCount - 2 then FPairWidth:=FPairWidth + Max(0, Body.Width - Total);
    end
    else
    begin
      FExtendSort:=gemShift IN AEvent.Modifiers;
      FHeaderDown:=ColumnAt(AEvent.Position.X);
      if Assigned(FLayout) then FLayout.BeginMove(FHeaderDown, AEvent.Position.X);
    end;
    Exit;
  end;
  if (MaxScrollY > 0) AND GuiRectContains(Track, AEvent.Position) then
  begin
    if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
    begin
      SetScroll(FScroll + GuiScrollStep(Track, Thumb, AEvent.Position, ROW_HEIGHT, Body.Height));
      Exit;
    end;
    if NOT GuiRectContains(Thumb, AEvent.Position) then
      SetScroll(FScroll + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - Thumb.Top - Thumb.Height / 2,
        GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY));
    FDragging:=True;
    FStart:=AEvent.Position.Y;
    FInitial:=FScroll;
    Exit;
  end;
  if NOT GuiRectContains(Body, AEvent.Position) then Exit;
  Col:=ColumnAt(AEvent.Position.X);
  Row:=Floor((AEvent.Position.Y - Body.Top + FScroll) / ROW_HEIGHT);
  if Assigned(FLayout) then Row:=FLayout.RowAt(AEvent.Position.Y, ROW_HEIGHT, FScroll, VisibleCount);
  if (Col < 0) OR (Row < 0) OR (Row >= VisibleCount) then Exit;
  BeginGuard(Guard);
  try
    if (AEvent.Clicks < 2) AND (FColumns[Col].DataType <> ggdBoolean) then
      FSelectionLink.Start(AEvent, Body, FScroll);
    FSelectionLink.Choose(Row, VisibleCount, AEvent);
    SelectCell(Row, Col);
    if NOT Guard.Alive then Exit;
    if (FColumns[Col].DataType = ggdBoolean) AND (AEvent.Clicks <= 1) then BeginEdit
    else if AEvent.Clicks >= 2 then
    begin
      if Assigned(FOnActivate) then FOnActivate(Self)
      else if FColumns[Col].DataType <> ggdBoolean then BeginEdit;
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiDataGrid.KeyDown(var AEvent: TGuiEvent);
var I, J, Page: Integer;
begin
  if VisibleCount = 0 then Exit;
  I:=FRow;
  J:=FColumn;
  Page:=Max(1, Trunc(Body.Height / ROW_HEIGHT));
  AEvent.Handled:=True;
  case AEvent.KeyCode of
    $40000050: if Assigned(FLayout) then J:=FLayout.Next(J, -1) else Dec(J);
    $4000004F: if Assigned(FLayout) then J:=FLayout.Next(J, 1) else Inc(J);
    $40000052: Dec(I);
    $40000051: Inc(I);
    $4000004B: Dec(I, Page);
    $4000004E: Inc(I, Page);
    $4000004A: I:=0;
    $4000004D: I:=VisibleCount - 1;
    13, 32, $4000003B:
    begin
      if (AEvent.KeyCode = 32) AND Assigned(Selection) AND (gemCtrl IN AEvent.Modifiers) then
        FSelectionLink.Choose(I, VisibleCount, AEvent)
      else if (AEvent.KeyCode = 13) AND Assigned(FOnActivate) AND (I >= 0) then FOnActivate(Self)
      else BeginEdit;
      Exit;
    end;
  else
    AEvent.Handled:=False;
    Exit;
  end;
  if J = FColumn then FSelectionLink.Choose(EnsureRange(I, 0, VisibleCount - 1), VisibleCount, AEvent);
  SelectCell(EnsureRange(I, 0, VisibleCount - 1), EnsureRange(J, 0, ColumnCount - 1));
end;

function TGuiDataGrid.SelectionArea: TGuiSelectionArea;
begin
  Result:=GuiSelectionRows(Body, ROW_HEIGHT, FScroll, VisibleCount);
  if Assigned(FLayout) then Result.FFrozen:=FLayout.FrozenHeight(VisibleCount, ROW_HEIGHT);
end;

procedure TGuiDataGrid.UpdateInteraction(AStage: TGuiInteractionStage);
begin
  inherited;
  if (AStage = gisMotion) AND FSelectionLink.Dragging then
    FSelectionLink.Tick(SelectionArea, FScroll, MaxScrollY);
end;

procedure TGuiDataGrid.HandleEvent(var AEvent: TGuiEvent);
var I: Integer;
    Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
  if NOT Guard.Alive then Exit;
  if AEvent.Kind = gekCancel then
  begin
    DetachedFromContext;
    Exit;
  end;
  if NOT Enabled then Exit;
  if Assigned(FLayout) then
  begin
    Body;
    if FLayout.Handle(AEvent) then
    begin
      FHeaderDown:=-1;
      Exit;
    end;
  end;
  if Assigned(Selection) AND FSelectionLink.Handle(AEvent, SelectionArea, FScroll) then Exit;
  case AEvent.Kind of
    gekMouseDown:
      if AEvent.Button = gmbLeft then
      begin
        AEvent.Handled:=True;
        ClickCell(AEvent);
      end;
    gekMouseMove:
      if FDragging then SetScroll(FInitial + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - FStart,
        GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY))
      else if FResize >= 0 then
      begin
        if Assigned(FLayout) then
        begin
          FLayout.Width[FResize]:=EnsureRange(FInitial + AEvent.Position.X - FStart, 32, 1000000);
          Exit;
        end;
        FColumns[FResize].FWidth:=EnsureRange(FInitial + (AEvent.Position.X - FStart) * FScale, 32.0, FPairWidth - 32);
        FColumns[FResize + 1].FWidth:=FPairWidth - FColumns[FResize].Width;
      end;
    gekMouseUp:
    begin
      I:=FHeaderDown;
      FDragging:=False;
      FResize:=-1;
      FHeaderDown:=-1;
      if FSortOnHeaderClick AND (I >= 0) AND (I = ColumnAt(AEvent.Position.X)) AND
        (AEvent.Position.Y < Body.Top) AND GuiRectContains(AbsoluteBounds, AEvent.Position) then
      begin
        SortByColumns(GuiSortClick(FSortKeys, I, FExtendSort OR (gemShift IN AEvent.Modifiers)));
      end;
    end;
    gekMouseWheel:
      if MaxScrollY > 0 then
      begin
        CancelEdit;
        SetScroll(FScroll - AEvent.Delta.Y * ROW_HEIGHT * 3);
        AEvent.Handled:=True;
      end;
    gekKeyDown: KeyDown(AEvent);
  end;
end;

procedure TGuiDataGrid.PaintHeader(ACanvas: TGuiCanvas);
var R, H: TGuiRect;
    I, Slot, N, Rank: Integer;
begin
  H:=GuiInflateRect(AbsoluteBounds, GuiBox(1));
  H.Height:=HEADER_HEIGHT - 1;
  ACanvas.PushClipRect(H);
  try
    H.Height:=H.Height + Style.CornerRadius;
    if Style.HeaderBackground.Kind <> gdkNone then ACanvas.DrawSurface(Style.HeaderBackground, H, Style.CornerRadius)
    else ACanvas.DrawSurface(Style.HoverBackground, H, Style.CornerRadius);
    N:=ColumnCount;
    if Assigned(FLayout) then N:=FLayout.ShownCount;
    for Slot:=0 to N - 1 do
    begin
      I:=Slot;
      if Assigned(FLayout) then I:=FLayout.Shown[Slot];
      R:=CellRect(-1, I);
      if Assigned(FLayout) then ACanvas.PushClipRect(FLayout.Clip(I, R));
      try
      if I < ColumnCount - 1 then ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top, 1, R.Height), Style.BorderColor);
      Rank:=GuiSortIndex(FSortKeys, I);
      if (Rank >= 0) AND (R.Width > 22) then
      begin
        DrawControlChevron(ACanvas, GuiRect(R.Left + R.Width - 16, R.Top + (R.Height - 4) / 2, 8, 4),
          Style.TextColor, FSortKeys[Rank].Direction = gsdAscending);
        R.Width:=Max(0, R.Width - 16);
        if Length(FSortKeys) > 1 then
        begin
          R.Width:=Max(0, R.Width - 14);
          DrawControlText(ACanvas, IntToStr(Rank + 1), GuiRect(R.Left + R.Width, R.Top, 14, R.Height), Style.DisabledTextColor, ghtaCenter);
        end;
      end;
      DrawControlText(ACanvas, FColumns[I].Caption, GuiInflateRect(R, GuiBoxLTRB(8, 0, 6, 0)), Style.TextColor);
      finally
        if Assigned(FLayout) then ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiDataGrid.PaintCells(ACanvas: TGuiCanvas; ARow: Integer);
var I, Source, Slot, N: Integer;
    R, B: TGuiRect;
    S: String;
    C: TGuiColor;
    Alignment: TGuiHorizontalTextAlign;
begin
  Source:=SourceRow(ARow);
  if Assigned(FLayout) then
    R:=FullWidthRowRect(GuiRect(0, FLayout.RowTop(ARow, ROW_HEIGHT, FScroll), 0, ROW_HEIGHT))
  else R:=FullWidthRowRect(CellRect(ARow, 0));
  if Odd(ARow) then ACanvas.FillRect(R, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.025));
  PaintItemBackground(ACanvas, R, IsSelected(ARow));
  N:=ColumnCount;
  if Assigned(FLayout) then N:=FLayout.ShownCount;
  for Slot:=0 to N - 1 do
  begin
    I:=Slot;
    if Assigned(FLayout) then I:=FLayout.Shown[Slot];
    R:=CellRect(ARow, I);
    if Assigned(FLayout) then ACanvas.PushClipRect(FLayout.Clip(I, R));
    try
    if I < ColumnCount - 1 then ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top, 1, R.Height), Style.BorderColor);
    if (ARow = FRow) AND (I = FColumn) AND Focused then ACanvas.DrawBorder(R, 1, Style.FocusedBorderColor);
    if Assigned(FPages) then
    begin
      case FPages.Read(Source, I, S) of
        gpsLoading:
        begin
          ACanvas.FillRoundedRect(GuiRect(R.Left + 9, R.Top + 11, Max(0, R.Width * 0.62 - 9), 6), 3,
            GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13));
          Continue;
        end;
        gpsError:
        begin
          DrawControlText(ACanvas, 'Error: ' + S, GuiInflateRect(R, GuiBoxLTRB(8, 0, 8, 0)), Style.DisabledTextColor);
          Continue;
        end;
      end;
    end
    else S:=Cells[Source, I];
    C:=Style.TextColor;
    if NOT Enabled then C:=Style.DisabledTextColor;
    if FColumns[I].DataType = ggdBoolean then
    begin
      if R.Width < 18 then Continue;
      B:=GuiRect(Round(R.Left + Min(9, (R.Width - 16) / 2)), Round(R.Top + (R.Height - 16) / 2), 16, 16);
      if SameText(S, 'true') OR (S = '1') then
      begin
        ACanvas.FillRoundedRect(B, 3, Style.CheckedBackgroundColor);
        if Enabled then C:=Style.CheckedBorderColor;
        ACanvas.DrawRoundedBorder(B, 3, 1, C);
        ACanvas.DrawCheckMark(GuiInflateRect(B, GuiBox(4)), C);
      end
      else ACanvas.DrawRoundedBorder(B, 3, 1, GuiMixColor(Style.BorderColor, Style.DisabledTextColor, 0.56));
    end
    else
    begin
      Alignment:=ghtaLeft;
      if FColumns[I].DataType IN [ggdInteger, ggdFloat] then Alignment:=ghtaRight;
      DrawControlText(ACanvas, S, GuiInflateRect(R, GuiBoxLTRB(8, 0, 8, 0)), C, Alignment);
    end;
    finally
      if Assigned(FLayout) then ACanvas.PopClipRect;
    end;
  end;
end;

procedure TGuiDataGrid.PaintRow(ACanvas: TGuiCanvas; ARow: Integer; AHeight: TGuiFloat);
begin
  if Assigned(FLayout) then ACanvas.PushClipRect(FullWidthRowRect(FLayout.RowClip(ARow, VisibleCount, ROW_HEIGHT, AHeight)));
  try
    PaintCells(ACanvas, ARow);
  finally
    if Assigned(FLayout) then ACanvas.PopClipRect;
  end;
end;

procedure TGuiDataGrid.PaintRows(ACanvas: TGuiCanvas; const AView: TGuiRect);
var I, First, Last, FixedRows: Integer;
begin
  FixedRows:=0;
  if Assigned(FLayout) then FixedRows:=Round(FLayout.FrozenHeight(VisibleCount, ROW_HEIGHT) / ROW_HEIGHT);
  for I:=0 to FixedRows - 1 do PaintRow(ACanvas, I, AView.Height);
  First:=FixedRows + Max(0, Floor(FScroll / ROW_HEIGHT));
  Last:=Min(VisibleCount - 1, Ceil((FScroll + AView.Height) / ROW_HEIGHT) - 1);
  for I:=First to Last do PaintRow(ACanvas, I, AView.Height);
end;

procedure TGuiDataGrid.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
begin
  if Assigned(FPages) then FPages.ApplyPending;
  SetScroll(FScroll);
  R:=Body;
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  PaintHeader(ACanvas);
  if OverlayScrollBars AND Assigned(FLayout) AND (FLayout.MaxScrollX > 0) then
    R.Height:=Max(0, AbsoluteBounds.Top + AbsoluteBounds.Height - 1 - R.Top);
  ACanvas.PushClipRect(FullWidthRowRect(R, MaxScrollY > 0));
  try
    PaintRows(ACanvas, R);
    if VisibleCount = 0 then DrawControlText(ACanvas, 'No rows', R, Style.DisabledTextColor, ghtaCenter);
  finally
    ACanvas.PopClipRect;
  end;
  FSelectionLink.Paint(ACanvas, R, FScroll, Style.CheckedBorderColor);
  if Assigned(FLayout) then
  begin
    FLayout.Paint(ACanvas, Self, R.Height);
    if FLayout.MaxScrollX > 0 then PaintScrollBar(ACanvas, FLayout.Track, FLayout.Thumb, goHorizontal, FLayout.Dragging, OverlayScrollBars);
  end;
  if MaxScrollY > 0 then PaintScrollBar(ACanvas, Track, Thumb, goVertical, FDragging, OverlayScrollBars);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
  if FInvalid AND Editing then ACanvas.DrawBorder(GuiInflateRect(FEditor.AbsoluteBounds, GuiBox(-1)), 1, GuiColor(249, 86, 74));
end;

end.
