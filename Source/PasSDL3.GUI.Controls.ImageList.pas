unit PasSDL3.GUI.Controls.ImageList;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Lists;

type
  TGuiImageListColumnKind = (gicVisibility, gicLock, gicImage, gicText, gicBadge);

  TGuiImageListColumn = class(TCollectionItem)
  private
    FKind: TGuiImageListColumnKind;
    FWidth: TGuiFloat;
    FClickable: Boolean;
    procedure SetWidth(AValue: TGuiFloat);
  public
    property Kind: TGuiImageListColumnKind read FKind;
    property Width: TGuiFloat read FWidth write SetWidth;
    property Clickable: Boolean read FClickable write FClickable;
  end;

  TGuiImageListColumns = class(TCollection)
  private
    function GetColumn(AIndex: Integer): TGuiImageListColumn;
  public
    property Items[AIndex: Integer]: TGuiImageListColumn read GetColumn; default;
  end;

  TGuiImageListCell = record
  private
    FText: String;
    FImage: TGuiDrawable;
    FActive, FEnabled: Boolean;
  public
    property Text: String read FText write FText;
    property Image: TGuiDrawable read FImage write FImage;
    property Active: Boolean read FActive write FActive;
    property Enabled: Boolean read FEnabled write FEnabled;
  end;

  TGuiImageListCellEvent = procedure(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn;
    var ACell: TGuiImageListCell) of object;
  TGuiImageListClickEvent = procedure(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn) of object;

  TGuiImageListBox = class(TGuiListBox)
  private
    FColumns: TGuiImageListColumns;
    FOnGetCell: TGuiImageListCellEvent;
    FOnCellClick: TGuiImageListClickEvent;
    FPressedRow, FPressedColumnID, FKeyColumnID: Integer;
    FActionPointer, FSuppressClick: Boolean;
    FStartPoint: TGuiPoint;
    function FlexibleWidth(AWidth: TGuiFloat): TGuiFloat;
    function CellWidth(AColumn: TGuiImageListColumn; AFlexible: TGuiFloat): TGuiFloat;
    function ActionAt(const APoint: TGuiPoint; out ARow: Integer): TGuiImageListColumn;
    function ReadCell(ARow: Integer; AColumn: TGuiImageListColumn): TGuiImageListCell;
    procedure ActivateCell(ARow: Integer; AColumn: TGuiImageListColumn);
    procedure PaintCell(ACanvas: TGuiCanvas; const ARect: TGuiRect; AColumn: TGuiImageListColumn; const ACell: TGuiImageListCell; ASelected: Boolean);
    function HandleCellKey(var AEvent: TGuiEvent): Boolean;
  protected
    function CaptionColumn: Integer;
    function CanEditCaption(AIndex: Integer): Boolean; override;
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    function HandleItemInput(var AEvent: TGuiEvent): Boolean; override;
    procedure ItemsChanged(Sender: TObject); override;
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddColumn(AKind: TGuiImageListColumnKind; AWidth: TGuiFloat): TGuiImageListColumn;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function SuppressReleaseClick: Boolean; override;
    property Columns: TGuiImageListColumns read FColumns;
    property OnGetCell: TGuiImageListCellEvent read FOnGetCell write FOnGetCell;
    property OnCellClick: TGuiImageListClickEvent read FOnCellClick write FOnCellClick;
  end;

implementation

uses PasSDL3.GUI.Controls.Images;

procedure TGuiImageListColumn.SetWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) OR (AValue > 1000000) then
    raise EArgumentOutOfRangeException.Create('Image list column width must be between 0 and 1000000');
  FWidth:=AValue;
end;

function TGuiImageListColumns.GetColumn(AIndex: Integer): TGuiImageListColumn;
begin
  Result:=TGuiImageListColumn(inherited Items[AIndex]);
end;

constructor TGuiImageListBox.Create;
begin
  inherited;
  FColumns:=TGuiImageListColumns.Create(TGuiImageListColumn);
  ItemHeight:=34;
  FPressedRow:=-1;
  FKeyColumnID:=-1;
end;

destructor TGuiImageListBox.Destroy;
begin
  FColumns.Free;
  inherited;
end;

function TGuiImageListBox.AddColumn(AKind: TGuiImageListColumnKind; AWidth: TGuiFloat): TGuiImageListColumn;
begin
  Result:=TGuiImageListColumn(FColumns.Add);
  try
    Result.FKind:=AKind;
    Result.Width:=AWidth;
    Result.Clickable:=AKind IN [gicVisibility, gicLock];
  except
    Result.Free;
    raise;
  end;
end;

function TGuiImageListBox.FlexibleWidth(AWidth: TGuiFloat): TGuiFloat;
var I, Count: Integer;
begin
  Count:=0;
  for I:=0 to Columns.Count - 1 do
    if Columns[I].Width = 0 then Inc(Count) else AWidth:=AWidth - Columns[I].Width;
  Result:=Max(0, AWidth) / Max(1, Count);
end;

function TGuiImageListBox.CellWidth(AColumn: TGuiImageListColumn; AFlexible: TGuiFloat): TGuiFloat;
begin
  Result:=AColumn.Width;
  if Result = 0 then Result:=AFlexible;
end;

function TGuiImageListBox.ReadCell(ARow: Integer; AColumn: TGuiImageListColumn): TGuiImageListCell;
begin
  Result:=Default(TGuiImageListCell);
  Result.Enabled:=True;
  Result.Active:=AColumn.Kind = gicVisibility;
  if AColumn.Kind = gicText then Result.Text:=Items[ARow];
  if Assigned(FOnGetCell) then FOnGetCell(Self, ARow, AColumn, Result);
end;

procedure TGuiImageListBox.PaintCell(ACanvas: TGuiCanvas; const ARect: TGuiRect; AColumn: TGuiImageListColumn;
  const ACell: TGuiImageListCell; ASelected: Boolean);
var R, Frame: TGuiRect;
    Ink, Well: TGuiColor;
    X, Y: TGuiFloat;
    Size: TGuiSize;
begin
  Ink:=Style.TextColor;
  if NOT Enabled OR NOT ACell.Enabled then Ink:=Style.DisabledTextColor;
  Well:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13);
  X:=Floor(ARect.Left + ARect.Width / 2);
  Y:=Floor(ARect.Top + ARect.Height / 2);
  case AColumn.Kind of
    gicVisibility:
    begin
      if Enabled AND ACell.Enabled then Ink:=GuiMixColor(Style.DisabledTextColor, Style.TextColor, 0.4);
      if NOT ACell.Active then Ink:=Style.DisabledTextColor;
      ACanvas.FillConvexPolygon([GuiPoint(X - 7, Y), GuiPoint(X - 4, Y - 3), GuiPoint(X, Y - 4), GuiPoint(X + 4, Y - 3),
        GuiPoint(X + 7, Y), GuiPoint(X + 4, Y + 3), GuiPoint(X, Y + 4), GuiPoint(X - 4, Y + 3)], Ink);
      ACanvas.FillRoundedRect(GuiRect(X - 2.5, Y - 2.5, 5, 5), 2.5, Style.BackgroundColor);
      if NOT ACell.Active then ACanvas.DrawLine(GuiPoint(X - 6, Y + 5), GuiPoint(X + 6, Y - 5), 1.5, Ink);
    end;
    gicLock:
    begin
      if ACell.Active then ACanvas.DrawRoundedBorder(GuiRect(X - 3, Y - 7, 7, 8), 3, 1.5, Ink)
      else
      begin
        Ink:=Style.DisabledTextColor;
        ACanvas.DrawLine(GuiPoint(X, Y), GuiPoint(X, Y - 5), 1.5, Ink);
        ACanvas.DrawLine(GuiPoint(X, Y - 5), GuiPoint(X + 2, Y - 7), 1.5, Ink);
        ACanvas.DrawLine(GuiPoint(X + 2, Y - 7), GuiPoint(X + 5, Y - 7), 1.5, Ink);
        ACanvas.DrawLine(GuiPoint(X + 5, Y - 7), GuiPoint(X + 7, Y - 4), 1.5, Ink);
      end;
      ACanvas.FillRoundedRect(GuiRect(X - 5, Y - 1, 11, 8), 2, Ink);
      ACanvas.FillRect(GuiRect(X, Y + 1, 1, 3), Style.BackgroundColor);
    end;
    gicImage:
    begin
      R:=GuiInflateRect(ARect, GuiBoxLTRB(2, 2, 2, 2));
      Frame:=GuiFitRect(GuiSize(16, 9), R, gifContain);
      GuiPaintImagePreview(ACanvas, Frame, ACell.Image, Style, ASelected, Enabled AND ACell.Enabled);
      if ACell.Text <> '' then
      begin
        R:=GuiInflateRect(Frame, GuiBox(2));
        ACanvas.PushClipRect(R);
        try
          DrawControlText(ACanvas, ACell.Text, R, Ink, ghtaCenter, gvtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
      end;
    end;
    gicText: DrawControlText(ACanvas, ACell.Text, GuiInflateRect(ARect, GuiBoxLTRB(5, 0, 3, 0)), Ink, ghtaLeft, gvtaCenter);
    gicBadge:
    begin
      if ACell.Text = '' then Exit;
      Size:=ACanvas.MeasureText(ACell.Text);
      R:=GuiInflateRect(ARect, GuiBoxLTRB(2, 2, 2, 2));
      Frame.Width:=Min(R.Width, Size.Width + 12);
      Frame.Height:=Min(R.Height, Size.Height + 3);
      Frame.Left:=R.Left + R.Width - Frame.Width;
      Frame.Top:=R.Top + (R.Height - Frame.Height) / 2;
      ACanvas.FillRoundedRect(Frame, 3, GuiMixColor(Style.BackgroundColor, Well, 0.48));
      ACanvas.DrawRoundedBorder(Frame, 3, 1, Well);
      DrawControlText(ACanvas, ACell.Text, Frame, Ink, ghtaCenter, gvtaCenter);
    end;
  end;
end;

function TGuiImageListBox.CaptionColumn: Integer;
var I: Integer;
begin
  for I:=0 to Columns.Count - 1 do
    if Columns[I].Kind = gicText then Exit(I);
  Result:=-1;
end;

function TGuiImageListBox.CanEditCaption(AIndex: Integer): Boolean;
begin
  Result:=inherited CanEditCaption(AIndex) AND ((Columns.Count = 0) OR (CaptionColumn >= 0));
end;

function TGuiImageListBox.CaptionBounds(AIndex: Integer): TGuiRect;
var View: TGuiRect;
    I, Col: Integer;
    X, Flex: TGuiFloat;
begin
  Result:=inherited CaptionBounds(AIndex);
  if (Columns.Count = 0) OR (Result.Width <= 0) then Exit;
  Col:=CaptionColumn;
  Result.Width:=0;
  if Col < 0 then Exit;
  View:=GetContentRect;
  Flex:=FlexibleWidth(View.Width);
  X:=View.Left;
  for I:=0 to Col - 1 do X:=X + CellWidth(Columns[I], Flex);
  Result.Left:=X + 1;
  Result.Width:=Min(CellWidth(Columns[Col], Flex), View.Left + View.Width - X) - 2;
end;

procedure TGuiImageListBox.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var I: Integer;
    R: TGuiRect;
    Flex: TGuiFloat;
    Column: TGuiImageListColumn;
    Cell: TGuiImageListCell;
begin
  if Columns.Count = 0 then
  begin
    inherited;
    Exit;
  end;
  Flex:=FlexibleWidth(ARect.Width);
  R:=ARect;
  for I:=0 to Columns.Count - 1 do
  begin
    Column:=Columns[I];
    R.Width:=Min(CellWidth(Column, Flex), ARect.Left + ARect.Width - R.Left);
    if R.Width <= 0 then Continue;
    Cell:=ReadCell(AIndex, Column);
    ACanvas.PushClipRect(R);
    try
      if NOT IsEditingItem(AIndex) OR (I <> CaptionColumn) then
        PaintCell(ACanvas, R, Column, Cell, IsSelected(AIndex));
      if (AIndex = SelectedIndex) AND Focused AND FocusVisible AND (Column.ID = FKeyColumnID) AND Column.Clickable then
        GuiPaintFocusIndicator(ACanvas, R, Style);
    finally
      ACanvas.PopClipRect;
    end;
    R.Left:=R.Left + R.Width;
  end;
end;

function TGuiImageListBox.ActionAt(const APoint: TGuiPoint; out ARow: Integer): TGuiImageListColumn;
var I: Integer;
    R: TGuiRect;
    Flex, Left: TGuiFloat;
begin
  Result:=nil;
  ARow:=ItemIndexAtPoint(APoint);
  R:=GetContentRect;
  if (ARow < 0) OR NOT GuiRectContains(R, APoint) then Exit;
  Flex:=FlexibleWidth(R.Width);
  Left:=R.Left;
  for I:=0 to Columns.Count - 1 do
  begin
    Left:=Left + CellWidth(Columns[I], Flex);
    if APoint.X < Left then
    begin
      if Columns[I].Clickable then Result:=Columns[I];
      Exit;
    end;
  end;
end;

procedure TGuiImageListBox.ActivateCell(ARow: Integer; AColumn: TGuiImageListColumn);
begin
  if Assigned(FOnCellClick) AND ReadCell(ARow, AColumn).Enabled then FOnCellClick(Self, ARow, AColumn);
end;

function TGuiImageListBox.HandleCellKey(var AEvent: TGuiEvent): Boolean;
var I, Step: Integer;
    Column: TGuiImageListColumn;
begin
  Result:=False;
  if (SelectedIndex < 0) OR (AEvent.Modifiers <> []) then Exit;
  Column:=TGuiImageListColumn(Columns.FindItemID(FKeyColumnID));
  case AEvent.KeyCode of
    $40000050, $4000004F:
    begin
      if AEvent.KeyCode = $40000050 then Step:=-1 else Step:=1;
      if Assigned(Column) then I:=Column.Index + Step
      else if Step = 1 then I:=0 else I:=Columns.Count - 1;
      while (I >= 0) AND (I < Columns.Count) AND NOT Columns[I].Clickable do Inc(I, Step);
      if (I >= 0) AND (I < Columns.Count) then FKeyColumnID:=Columns[I].ID else FKeyColumnID:=-1;
    end;
    13, 32:
    begin
      if NOT Assigned(Column) OR NOT Column.Clickable then Exit;
      AEvent.Handled:=True;
      if NOT AEvent.KeyRepeat then ActivateCell(SelectedIndex, Column);
    end;
    else Exit;
  end;
  AEvent.Handled:=True;
  Result:=True;
end;

function TGuiImageListBox.HandleItemInput(var AEvent: TGuiEvent): Boolean;
var Row: Integer;
    Column: TGuiImageListColumn;
begin
  Result:=False;
  if AEvent.Kind = gekKeyDown then
  begin
    if FActionPointer then
    begin
      if AEvent.KeyCode = 27 then FPressedRow:=-1;
      AEvent.Handled:=True;
      Exit(True);
    end;
    Exit(HandleCellKey(AEvent));
  end;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    FKeyColumnID:=-1;
    Column:=ActionAt(AEvent.Position, Row);
    FActionPointer:=Assigned(Column);
    FSuppressClick:=FActionPointer;
    if NOT FActionPointer then Exit;
    FPressedRow:=Row;
    FPressedColumnID:=Column.ID;
    FStartPoint:=AEvent.Position;
  end else
  if FActionPointer AND (AEvent.Kind IN [gekMouseMove, gekMouseUp, gekMouseWheel]) then
  begin
    if (Abs(AEvent.Position.X - FStartPoint.X) > 5) OR (Abs(AEvent.Position.Y - FStartPoint.Y) > 5) OR
      (AEvent.Kind = gekMouseWheel) then FPressedRow:=-1;
    if AEvent.Kind = gekMouseWheel then Exit;
    if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
    begin
      FActionPointer:=False;
      Column:=ActionAt(AEvent.Position, Row);
      AEvent.Handled:=True;
      if Assigned(Column) AND (Column.ID = FPressedColumnID) AND (Row = FPressedRow) then ActivateCell(Row, Column);
    end;
  end else
    Exit;
  AEvent.Handled:=True;
  Result:=True;
end;

procedure TGuiImageListBox.HandleEvent(var AEvent: TGuiEvent);
begin
  if NOT Enabled OR (AEvent.Kind IN [gekCancel, gekBlur]) then FActionPointer:=False;
  inherited;
end;

procedure TGuiImageListBox.ItemsChanged(Sender: TObject);
begin
  FPressedRow:=-1;
  inherited;
end;

procedure TGuiImageListBox.DetachedFromContext;
begin
  FActionPointer:=False;
  inherited;
end;

function TGuiImageListBox.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var Row: Integer;
    Column: TGuiImageListColumn;
begin
  Result:=inherited;
  if NOT Enabled OR (Cursor <> gmcAuto) OR NOT Assigned(FOnCellClick) then Exit;
  Column:=ActionAt(APoint, Row);
  if Assigned(Column) AND ReadCell(Row, Column).Enabled then Result:=gmcHand;
end;

function TGuiImageListBox.SuppressReleaseClick: Boolean;
begin
  Result:=FSuppressClick OR inherited SuppressReleaseClick;
end;

end.
