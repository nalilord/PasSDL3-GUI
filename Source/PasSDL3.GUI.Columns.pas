unit PasSDL3.GUI.Columns;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  { Source indices stay fixed. Only FOrder changes when a header moves. }
  TGuiColumnLayout = class
  private type
    TColumn = record
      FID: String;
      FWidth, FX: TGuiFloat;
      FVisible, FFrozen: Boolean;
      FSlot: Integer;
    end;
    TColumnArray = array of TColumn;
    TOrder = array of Integer;
  private
    FData: TColumnArray;
    FClassic: Boolean;
    FOrder, FShown: TOrder;
    FCount, FShownCount, FFrozenColumns, FFrozenRows: Integer;
    FTotal, FFrozenWidth, FScrollX, FMaxScrollX: TGuiFloat;
    FView, FTrack, FThumb: TGuiRect;
    FDirty, FDragging, FMoving: Boolean;
    FPressX, FInitial: TGuiFloat;
    FSource, FTarget: Integer;
    FOnChange: TNotifyEvent;
    function Find(const AID: String): Integer;
    procedure RequireIndex(AIndex: Integer);
    procedure Changed;
    function GetID(AIndex: Integer): String;
    procedure SetID(AIndex: Integer; const AValue: String);
    function GetWidth(AIndex: Integer): TGuiFloat;
    procedure SetWidth(AIndex: Integer; AValue: TGuiFloat);
    function GetVisible(AIndex: Integer): Boolean;
    procedure SetVisible(AIndex: Integer; AValue: Boolean);
    procedure SetFrozenRows(AValue: Integer);
    procedure SetFrozenColumns(AValue: Integer);
    procedure SetScrollX(AValue: TGuiFloat);
    function GetPosition(AIndex: Integer): Integer;
    function GetShown(AIndex: Integer): Integer;
    procedure Rebuild;
    procedure UpdateThumb;
  public
    constructor Create(AOnChange: TNotifyEvent);
    procedure Add(const AID: String; AWidth: TGuiFloat);
    procedure Clear;
    procedure Move(AIndex, APosition: Integer);
    function Save: String;
    procedure Restore(const AText: String);
    procedure Prepare(const AView, ABounds: TGuiRect; ABarSize: TGuiFloat; AClassic: Boolean = False);
    function NeedsBar(AWidth: TGuiFloat): Boolean;
    function Cell(AIndex: Integer; ATop, AHeight: TGuiFloat): TGuiRect;
    function Clip(AIndex: Integer; const ARect: TGuiRect): TGuiRect;
    function Hit(X: TGuiFloat; ADivider: Boolean = False): Integer;
    function Next(AIndex, AStep: Integer): Integer;
    procedure Reveal(AIndex: Integer);
    procedure BeginMove(AIndex: Integer; X: TGuiFloat);
    function Handle(var AEvent: TGuiEvent): Boolean;
    procedure Cancel;
    procedure Paint(ACanvas: TGuiCanvas; AOwner: TGuiControl; APaintHeight: TGuiFloat = -1);
    function FrozenHeight(ACount: Integer; AHeight: TGuiFloat): TGuiFloat;
    function RowAt(Y, AHeight, AScroll: TGuiFloat; ACount: Integer): Integer;
    function RowTop(ARow: Integer; AHeight, AScroll: TGuiFloat): TGuiFloat;
    function RowClip(ARow, ACount: Integer; AHeight: TGuiFloat; APaintHeight: TGuiFloat = -1): TGuiRect;
    property Count: Integer read FCount;
    property ID[AIndex: Integer]: String read GetID write SetID;
    property Width[AIndex: Integer]: TGuiFloat read GetWidth write SetWidth;
    property Visible[AIndex: Integer]: Boolean read GetVisible write SetVisible;
    property Position[AIndex: Integer]: Integer read GetPosition write Move;
    property FrozenColumns: Integer read FFrozenColumns write SetFrozenColumns;
    property FrozenRows: Integer read FFrozenRows write SetFrozenRows;
    property ScrollX: TGuiFloat read FScrollX write SetScrollX;
    property MaxScrollX: TGuiFloat read FMaxScrollX;
    property ShownCount: Integer read FShownCount;
    property Shown[AIndex: Integer]: Integer read GetShown;
    property Track: TGuiRect read FTrack;
    property Thumb: TGuiRect read FThumb;
    property Dragging: Boolean read FDragging;
    property Moving: Boolean read FMoving;
  end;

implementation

constructor TGuiColumnLayout.Create(AOnChange: TNotifyEvent);
begin
  inherited Create;
  FOnChange:=AOnChange;
  FSource:=-1;
  FTarget:=-1;
end;

procedure TGuiColumnLayout.RequireIndex(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= FCount) then raise ERangeError.Create('Invalid source column');
end;

function TGuiColumnLayout.Find(const AID: String): Integer;
begin
  for Result:=0 to FCount - 1 do
    if FData[Result].FID = AID then Exit;
  Result:=-1;
end;

procedure TGuiColumnLayout.Add(const AID: String; AWidth: TGuiFloat);
var Name: String;
begin
  Name:=AID;
  if (Name = '') OR (Find(Name) >= 0) OR (Pos(#10, Name) > 0) OR (Pos(#13, Name) > 0) OR (Pos(#9, Name) > 0) then
  begin
    Name:='#' + IntToStr(FCount);
    while Find(Name) >= 0 do Name:='#' + Name;
  end;
  SetLength(FData, FCount + 1);
  SetLength(FOrder, FCount + 1);
  FData[FCount].FID:=Name;
  FData[FCount].FWidth:=Max(32, AWidth);
  FData[FCount].FVisible:=True;
  FOrder[FCount]:=FCount;
  Inc(FCount);
  FDirty:=True;
end;

procedure TGuiColumnLayout.Clear;
begin
  Cancel;
  FCount:=0;
  FData:=nil;
  FOrder:=nil;
  FShown:=nil;
  FShownCount:=0;
  FScrollX:=0;
  FFrozenColumns:=0;
  FFrozenRows:=0;
  FDirty:=True;
end;

procedure TGuiColumnLayout.Changed;
begin
  FDirty:=True;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiColumnLayout.GetID(AIndex: Integer): String;
begin
  RequireIndex(AIndex);
  Result:=FData[AIndex].FID;
end;

procedure TGuiColumnLayout.SetID(AIndex: Integer; const AValue: String);
begin
  RequireIndex(AIndex);
  if AValue = ID[AIndex] then Exit;
  if (AValue = '') OR (Find(AValue) >= 0) OR (Pos(#10, AValue) > 0) OR (Pos(#13, AValue) > 0) OR (Pos(#9, AValue) > 0) then
    raise EArgumentException.Create('A column ID must be unique, nonempty and contain no tabs or newlines');
  FData[AIndex].FID:=AValue;
end;

function TGuiColumnLayout.GetWidth(AIndex: Integer): TGuiFloat;
begin
  RequireIndex(AIndex);
  Result:=FData[AIndex].FWidth;
end;

procedure TGuiColumnLayout.SetWidth(AIndex: Integer; AValue: TGuiFloat);
begin
  RequireIndex(AIndex);
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 32) OR (AValue > 1000000) then
    raise EArgumentOutOfRangeException.Create('Column width must be between 32 and 1000000');
  if Width[AIndex] = AValue then Exit;
  FData[AIndex].FWidth:=AValue;
  Changed;
end;

function TGuiColumnLayout.GetVisible(AIndex: Integer): Boolean;
begin
  RequireIndex(AIndex);
  Result:=FData[AIndex].FVisible;
end;

procedure TGuiColumnLayout.SetVisible(AIndex: Integer; AValue: Boolean);
begin
  RequireIndex(AIndex);
  if Visible[AIndex] = AValue then Exit;
  FData[AIndex].FVisible:=AValue;
  Changed;
end;

procedure TGuiColumnLayout.SetFrozenRows(AValue: Integer);
begin
  if AValue < 0 then raise EArgumentOutOfRangeException.Create('Negative frozen row count');
  FFrozenRows:=AValue;
  Changed;
end;

procedure TGuiColumnLayout.SetFrozenColumns(AValue: Integer);
begin
  if AValue < 0 then raise EArgumentOutOfRangeException.Create('Negative frozen column count');
  FFrozenColumns:=AValue;
  Changed;
end;

procedure TGuiColumnLayout.SetScrollX(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then Exit;
  AValue:=EnsureRange(AValue, 0, FMaxScrollX);
  if FScrollX = AValue then Exit;
  FScrollX:=AValue;
  Changed;
end;

function TGuiColumnLayout.GetPosition(AIndex: Integer): Integer;
var I: Integer;
begin
  RequireIndex(AIndex);
  Result:=FData[AIndex].FSlot;
  if FDirty then
    for I:=0 to FCount - 1 do
      if FOrder[I] = AIndex then Exit(I);
end;

procedure TGuiColumnLayout.Move(AIndex, APosition: Integer);
var I, Old: Integer;
begin
  RequireIndex(APosition);
  Old:=Position[AIndex];
  if Old = APosition then Exit;
  for I:=Old to APosition - 1 do FOrder[I]:=FOrder[I + 1];
  for I:=Old downto APosition + 1 do FOrder[I]:=FOrder[I - 1];
  FOrder[APosition]:=AIndex;
  Changed;
end;

function TGuiColumnLayout.Save: String;
var I, J: Integer;
begin
  Result:='PSG1' + #9 + IntToStr(FFrozenRows) + #9 + IntToStr(FFrozenColumns) + #10;
  for I:=0 to FCount - 1 do
  begin
    J:=FOrder[I];
    Result:=Result + ID[J] + #9 + IntToStr(Round(Width[J] * 256)) + #9 + IntToStr(Ord(Visible[J])) + #10;
  end;
end;

procedure TGuiColumnLayout.Restore(const AText: String);
var
  Lines, Seen: TStringList;
  I, J, P, Q, N, W, Rows, Cols: Integer;
  S, Name, Value: String;
  Order: TOrder;
  Data: TColumnArray;
  procedure Invalid;
  begin
    raise EArgumentException.Create('Invalid column layout');
  end;
begin
  Lines:=TStringList.Create;
  Seen:=TStringList.Create;
  try
    Seen.CaseSensitive:=True;
    Seen.Sorted:=True;
    Lines.Text:=AText;
    if Lines.Count = 0 then Invalid;
    Data:=Copy(FData, 0, FCount);
    Order:=Copy(FOrder, 0, FCount);
    Rows:=0;
    Cols:=0;
    N:=0;
    for I:=0 to Lines.Count - 1 do
    begin
      S:=Lines[I];
      P:=Pos(#9, S);
      if P < 2 then Invalid;
      Name:=Copy(S, 1, P - 1);
      Delete(S, 1, P);
      Q:=Pos(#9, S);
      if (Q < 2) OR NOT TryStrToInt(Copy(S, 1, Q - 1), W) then Invalid;
      Value:=Copy(S, Q + 1, MaxInt);
      if I = 0 then
      begin
        if (Name <> 'PSG1') OR (W < 0) OR NOT TryStrToInt(Value, Cols) OR (Cols < 0) then Invalid;
        Rows:=W;
        Continue;
      end;
      if (Seen.IndexOf(Name) >= 0) OR (W < 8192) OR (W > 256000000) OR ((Value <> '0') AND (Value <> '1')) then Invalid;
      Seen.Add(Name);
      J:=Find(Name);
      if J < 0 then Continue;
      Order[N]:=J;
      Inc(N);
      Data[J].FWidth:=W / 256;
      Data[J].FVisible:=Value = '1';
    end;
    for I:=0 to FCount - 1 do
      if Seen.IndexOf(ID[FOrder[I]]) < 0 then
      begin
        Order[N]:=FOrder[I];
        Inc(N);
      end;
    Cancel;
    FData:=Data;
    FOrder:=Order;
    FFrozenRows:=Rows;
    FFrozenColumns:=Cols;
    FScrollX:=0;
    Changed;
  finally
    Seen.Free;
    Lines.Free;
  end;
end;

function TGuiColumnLayout.NeedsBar(AWidth: TGuiFloat): Boolean;
var I: Integer;
    Total: TGuiFloat;
begin
  if NOT FDirty then Exit(FTotal > AWidth);
  Total:=0;
  for I:=0 to FCount - 1 do
    if FData[I].FVisible then Total:=Total + FData[I].FWidth;
  Result:=Total > AWidth;
end;

procedure TGuiColumnLayout.Rebuild;
var I, J, N: Integer;
    X: TGuiFloat;
begin
  FTotal:=0;
  FFrozenWidth:=0;
  N:=0;
  for I:=0 to FCount - 1 do
  begin
    J:=FOrder[I];
    FData[J].FSlot:=I;
    if NOT FData[J].FVisible then Continue;
    FData[J].FX:=FTotal;
    FTotal:=FTotal + FData[J].FWidth;
    FData[J].FFrozen:=(N < FFrozenColumns) AND (FTotal <= FView.Width - 32);
    if FData[J].FFrozen then FFrozenWidth:=FTotal;
    Inc(N);
  end;
  FMaxScrollX:=Max(0, FTotal - FView.Width);
  FScrollX:=Min(FScrollX, FMaxScrollX);
  SetLength(FShown, FCount);
  FShownCount:=0;
  for I:=0 to FCount - 1 do
  begin
    J:=FOrder[I];
    if NOT FData[J].FVisible then Continue;
    X:=FData[J].FX - FScrollX;
    if NOT FData[J].FFrozen AND ((X >= FView.Width) OR (X + FData[J].FWidth <= FFrozenWidth)) then Continue;
    FShown[FShownCount]:=J;
    Inc(FShownCount);
  end;
  FDirty:=False;
end;

procedure TGuiColumnLayout.UpdateThumb;
var Size: TGuiFloat;
    Lane: TGuiRect;
begin
  Lane:=GuiScrollLane(FTrack, FClassic, goHorizontal);
  Size:=GuiScrollThumbLength(FView.Width - FFrozenWidth, FTotal - FFrozenWidth, Lane.Width, 24);
  FThumb:=GuiRect(Lane.Left, Lane.Top, Size, Lane.Height);
  if FMaxScrollX > 0 then FThumb.Left:=FThumb.Left + FScrollX / FMaxScrollX * (Lane.Width - Size);
end;

procedure TGuiColumnLayout.Prepare(const AView, ABounds: TGuiRect; ABarSize: TGuiFloat; AClassic: Boolean);
begin
  if AView.Width <> FView.Width then FDirty:=True;
  FView:=AView;
  if FDirty then Rebuild;
  FClassic:=AClassic;
  if FClassic then FTrack:=GuiScrollTrackRect(GuiInflateRect(ABounds, GuiBox(2)), goHorizontal, Max(8, ABarSize), 0, ABarSize)
  else FTrack:=GuiScrollTrackRect(ABounds, goHorizontal, Max(8, ABarSize), 4, Max(4, ABarSize + 4));
  UpdateThumb;
end;

function TGuiColumnLayout.GetShown(AIndex: Integer): Integer;
begin
  Result:=FShown[AIndex];
end;

function TGuiColumnLayout.Cell(AIndex: Integer; ATop, AHeight: TGuiFloat): TGuiRect;
begin
  RequireIndex(AIndex);
  if NOT FData[AIndex].FVisible then Exit(GuiRect(0, 0, 0, 0));
  Result:=GuiRect(FView.Left + FData[AIndex].FX, ATop, Width[AIndex], AHeight);
  if NOT FData[AIndex].FFrozen then Result.Left:=Result.Left - FScrollX;
  if FData[AIndex].FX + Result.Width >= FTotal then
    Result.Width:=Max(Result.Width, FView.Left + FView.Width - Result.Left);
end;

function TGuiColumnLayout.Clip(AIndex: Integer; const ARect: TGuiRect): TGuiRect;
var L, R: TGuiFloat;
begin
  L:=FView.Left;
  if NOT FData[AIndex].FFrozen then L:=L + FFrozenWidth;
  L:=Max(L, ARect.Left);
  R:=Min(FView.Left + FView.Width, ARect.Left + ARect.Width);
  Result:=GuiRect(L, ARect.Top, Max(0, R - L), ARect.Height);
end;

function TGuiColumnLayout.Hit(X: TGuiFloat; ADivider: Boolean): Integer;
var I, J: Integer;
    R, C: TGuiRect;
begin
  for I:=0 to FShownCount - 1 do
  begin
    J:=FShown[I];
    R:=Cell(J, 0, 1);
    C:=Clip(J, R);
    if ADivider then
    begin
      if (R.Left + R.Width <= FView.Left + FView.Width) AND (Abs(X - R.Left - R.Width) <= 4) then Exit(J);
    end
    else if (X >= C.Left) AND (X < C.Left + C.Width) then Exit(J);
  end;
  Result:=-1;
end;

function TGuiColumnLayout.Next(AIndex, AStep: Integer): Integer;
var I: Integer;
begin
  Result:=AIndex;
  if (FCount = 0) OR (AStep = 0) then Exit;
  if AIndex < 0 then I:=-1 else I:=Position[AIndex];
  repeat
    Inc(I, Sign(AStep));
    if (I < 0) OR (I >= FCount) then Exit;
    if Visible[FOrder[I]] then Exit(FOrder[I]);
  until False;
end;

procedure TGuiColumnLayout.Reveal(AIndex: Integer);
var X: TGuiFloat;
begin
  if NOT Visible[AIndex] OR FData[AIndex].FFrozen then Exit;
  X:=FData[AIndex].FX;
  if (X < FScrollX + FFrozenWidth) OR (Width[AIndex] > FView.Width - FFrozenWidth) then ScrollX:=X - FFrozenWidth
  else if X + Width[AIndex] > FScrollX + FView.Width then ScrollX:=X + Width[AIndex] - FView.Width;
end;

procedure TGuiColumnLayout.BeginMove(AIndex: Integer; X: TGuiFloat);
begin
  FSource:=AIndex;
  FTarget:=-1;
  FPressX:=X;
end;

procedure TGuiColumnLayout.Cancel;
begin
  FMoving:=False;
  FDragging:=False;
  FSource:=-1;
  FTarget:=-1;
end;

function TGuiColumnLayout.Handle(var AEvent: TGuiEvent): Boolean;
var Index, Target: Integer;
    Delta: TGuiFloat;
begin
  Result:=False;
  case AEvent.Kind of
    gekCancel, gekBlur: Cancel;
    gekKeyDown:
      if (AEvent.KeyCode = 27) AND (FMoving OR FDragging) then
      begin
        Cancel;
        Result:=True;
      end;
    gekMouseWheel:
      if (FMaxScrollX > 0) AND ((AEvent.Delta.X <> 0) OR (gemShift IN AEvent.Modifiers)) then
      begin
        Delta:=AEvent.Delta.X;
        if Delta = 0 then Delta:=-AEvent.Delta.Y;
        ScrollX:=FScrollX + Delta * 64;
        Result:=True;
      end;
    gekMouseDown:
      if (AEvent.Button = gmbLeft) AND (FMaxScrollX > 0) AND GuiRectContains(FTrack, AEvent.Position) then
      begin
        if FClassic AND NOT GuiRectContains(FThumb, AEvent.Position) then
        begin
          AEvent.Handled:=True;
          ScrollX:=FScrollX + GuiScrollStep(FTrack, FThumb, AEvent.Position, 16, FView.Width - FFrozenWidth, goHorizontal);
          Exit(True);
        end;
        if NOT GuiRectContains(FThumb, AEvent.Position) then
          ScrollX:=FScrollX + GuiScrollOffsetFromThumbDelta(AEvent.Position.X - FThumb.Left - FThumb.Width / 2,
            FTrack.Width, FThumb.Width, FMaxScrollX);
        FInitial:=FScrollX;
        FPressX:=AEvent.Position.X;
        FDragging:=True;
        Result:=True;
      end;
    gekMouseMove:
      if FDragging then
      begin
        ScrollX:=FInitial + GuiScrollOffsetFromThumbDelta(AEvent.Position.X - FPressX,
          GuiScrollLane(FTrack, FClassic, goHorizontal).Width, FThumb.Width, FMaxScrollX);
        Result:=True;
      end
      else if (FSource >= 0) AND (FMoving OR (Abs(AEvent.Position.X - FPressX) >= 5)) then
      begin
        FMoving:=True;
        FTarget:=Hit(AEvent.Position.X);
        Result:=True;
      end;
    gekMouseUp:
      if AEvent.Button = gmbLeft then
      begin
        Result:=FDragging OR FMoving;
        Index:=FSource;
        Target:=Hit(AEvent.Position.X);
        Cancel;
        if Result AND (Index >= 0) AND (Target >= 0) then Move(Index, Position[Target]);
      end;
  end;
  if Result then AEvent.Handled:=True;
end;

procedure TGuiColumnLayout.Paint(ACanvas: TGuiCanvas; AOwner: TGuiControl; APaintHeight: TGuiFloat);
var R: TGuiRect;
    X: TGuiFloat;
begin
  if APaintHeight < 0 then APaintHeight:=FView.Height;
  if FMoving AND (FTarget >= 0) AND (FTarget <> FSource) then
  begin
    R:=Clip(FTarget, Cell(FTarget, FView.Top, APaintHeight));
    X:=R.Left;
    if Position[FTarget] > Position[FSource] then X:=X + R.Width;
    ACanvas.FillRect(GuiRect(X - 1, FView.Top, 2, APaintHeight), AOwner.Style.CheckedBorderColor);
  end;
  if FFrozenWidth > 0 then
    ACanvas.FillRect(GuiRect(FView.Left + FFrozenWidth - 1, FView.Top, 1, APaintHeight), AOwner.Style.BorderColor);
end;

function TGuiColumnLayout.FrozenHeight(ACount: Integer; AHeight: TGuiFloat): TGuiFloat;
begin
  Result:=Min(Min(ACount, FFrozenRows), Max(0, Trunc(FView.Height / AHeight) - 1)) * AHeight;
end;

function TGuiColumnLayout.RowTop(ARow: Integer; AHeight, AScroll: TGuiFloat): TGuiFloat;
begin
  Result:=ARow * AHeight;
  if Result >= FrozenHeight(MaxInt, AHeight) then Result:=Result - AScroll;
  Result:=FView.Top + Result;
end;

function TGuiColumnLayout.RowAt(Y, AHeight, AScroll: TGuiFloat; ACount: Integer): Integer;
begin
  Y:=Y - FView.Top;
  if Y >= FrozenHeight(ACount, AHeight) then Y:=Y + AScroll;
  Result:=Floor(Y / AHeight);
  if (Result < 0) OR (Result >= ACount) then Result:=-1;
end;

function TGuiColumnLayout.RowClip(ARow, ACount: Integer; AHeight, APaintHeight: TGuiFloat): TGuiRect;
var H: TGuiFloat;
begin
  Result:=FView;
  { Paint rows behind an overlay while keeping editor and keyboard reveal bounds clear. }
  if APaintHeight >= 0 then Result.Height:=APaintHeight;
  H:=FrozenHeight(ACount, AHeight);
  if ARow * AHeight < H then Result.Height:=H
  else
  begin
    Result.Top:=Result.Top + H;
    Result.Height:=Max(0, Result.Height - H);
  end;
end;

end.
