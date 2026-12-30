unit PasSDL3.GUI.Controls.Colors;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text;

type
  TGuiColorPicker = class(TGuiEdit)
  private type
    TPart = (cpField, cpHue, cpAlpha);
  private
    FColor: TGuiColor;
    FHue, FSaturation, FValue: TGuiFloat;
    FDroppedDown, FDragging, FShowAlpha: Boolean;
    FPart: TPart;
    function ColorText: String;
    procedure SyncText;
    procedure SetColor(const AValue: TGuiColor);
    procedure SetDroppedDown(AValue: Boolean);
    procedure SetShowAlpha(AValue: Boolean);
    procedure ApplyHSV(AAlpha: Byte);
    procedure Pick(const APoint: TGuiPoint);
    function SwatchRect: TGuiRect;
    function PopupRect: TGuiRect;
    function PartRect(APart: TPart): TGuiRect;
    function AdjustKey(AKey: Integer; AFast: Boolean): Boolean;
  protected
    function TextRect: TGuiRect; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoChange; override;
    procedure ClosePopup; override;
    procedure SetParent(AParent: TGuiControl); override;
  public
    constructor Create; override;
    function CommitEdit: Boolean;
    function Editing: Boolean;
    function PopupOpen: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function HandleFocusNavigation(AReverse: Boolean): Boolean; override;
    property SelectedColor: TGuiColor read FColor write SetColor;
    property ShowAlpha: Boolean read FShowAlpha write SetShowAlpha;
    property DroppedDown: Boolean read FDroppedDown write SetDroppedDown;
    property PopupBounds: TGuiRect read PopupRect;
  end;

function HueColor(AHue: TGuiFloat): TGuiColor;

implementation

uses Math, SysUtils;

function HueColor(AHue: TGuiFloat): TGuiColor;
var
  Sector: Integer;
  Rise, Fall: Byte;
begin
  Sector:=Floor(AHue * 6);
  Rise:=Round(255 * (AHue * 6 - Sector));
  Fall:=255 - Rise;
  case Sector MOD 6 of
    0: Result:=GuiColor(255, Rise, 0);
    1: Result:=GuiColor(Fall, 255, 0);
    2: Result:=GuiColor(0, 255, Rise);
    3: Result:=GuiColor(0, Fall, 255);
    4: Result:=GuiColor(Rise, 0, 255);
    else Result:=GuiColor(255, 0, Fall);
  end;
end;

function SameColor(const A, B: TGuiColor): Boolean;
begin
  Result:=(A.R = B.R) AND (A.G = B.G) AND (A.B = B.B) AND (A.A = B.A);
end;

procedure PaintChecker(ACanvas: TGuiCanvas; const R: TGuiRect);
var
  X, Y: Integer;
begin
  ACanvas.FillRect(R, GuiColor(85, 87, 91));
  for Y:=0 to Ceil(R.Height / 5) - 1 do
    for X:=0 to Ceil(R.Width / 5) - 1 do
      if Odd(X + Y) then ACanvas.FillRect(GuiRect(R.Left + X * 5, R.Top + Y * 5,
        Min(5, R.Width - X * 5), Min(5, R.Height - Y * 5)), GuiColor(155, 157, 161));
end;

constructor TGuiColorPicker.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 164, 26);
  FShowAlpha:=True;
  SetColor(GuiColor(255, 255, 255));
end;

function TGuiColorPicker.ColorText: String;
begin
  Result:='#' + IntToHex(FColor.R, 2) + IntToHex(FColor.G, 2) + IntToHex(FColor.B, 2);
  if FShowAlpha then Result:=Result + IntToHex(FColor.A, 2);
end;

procedure TGuiColorPicker.SyncText;
var
  Hex: String;
begin
  Hex:=ColorText;
  if Text <> Hex then
  begin
    AssignTextSilently(Hex);
    ClearSelection;
    RecordChange;
  end;
end;

procedure TGuiColorPicker.DoChange;
begin
  { Text is a draft until Enter. OnChange reports committed RGBA changes. }
  RecordChange;
end;

procedure TGuiColorPicker.SetColor(const AValue: TGuiColor);
var
  Peak, Delta: Integer;
begin
  if SameColor(FColor, AValue) then
  begin
    SyncText;
    Exit;
  end;
  if (AValue.R <> FColor.R) OR (AValue.G <> FColor.G) OR (AValue.B <> FColor.B) then
  begin
    Peak:=Max(AValue.R, Max(AValue.G, AValue.B));
    Delta:=Peak - Min(AValue.R, Min(AValue.G, AValue.B));
    FValue:=Peak / 255;
    if Peak > 0 then FSaturation:=Delta / Peak;
    if Delta > 0 then
    begin
      if Peak = AValue.R then FHue:=(Integer(AValue.G) - AValue.B) / Delta
      else if Peak = AValue.G then FHue:=2 + (Integer(AValue.B) - AValue.R) / Delta
      else FHue:=4 + (Integer(AValue.R) - AValue.G) / Delta;
      FHue:=FHue / 6;
      if FHue < 0 then FHue:=FHue + 1;
    end;
  end;
  FColor:=AValue;
  SyncText;
  if AcceptBoundValue AND Assigned(OnChange) then OnChange(Self);
end;

procedure TGuiColorPicker.ApplyHSV(AAlpha: Byte);
var
  Hue, C: TGuiColor;
  function Channel(AComponent: Byte): Byte;
  begin
    Result:=Round(FValue * (255 + (Integer(AComponent) - 255) * FSaturation));
  end;
begin
  Hue:=HueColor(FHue);
  C:=GuiColor(Channel(Hue.R), Channel(Hue.G), Channel(Hue.B), AAlpha);
  if SameColor(C, FColor) then Exit;
  FColor:=C;
  SyncText;
  if AcceptBoundValue AND Assigned(OnChange) then OnChange(Self);
end;

function TGuiColorPicker.Editing: Boolean;
begin
  Result:=Text <> ColorText;
end;

function TGuiColorPicker.CommitEdit: Boolean;
var
  S: String;
  I: Integer;
  C: TGuiColor;
begin
  Result:=False;
  if CompositionText <> '' then Exit;
  S:=Trim(Text);
  if Copy(S, 1, 1) = '#' then Delete(S, 1, 1);
  if (Length(S) <> 6) AND ((Length(S) <> 8) OR NOT FShowAlpha) then
  begin
    SelectAll;
    Exit;
  end;
  for I:=1 to Length(S) do
    if NOT CharInSet(S[I], ['0'..'9', 'a'..'f', 'A'..'F']) then
    begin
      SelectAll;
      Exit;
    end;
  C:=GuiColor(StrToInt('$' + Copy(S, 1, 2)), StrToInt('$' + Copy(S, 3, 2)), StrToInt('$' + Copy(S, 5, 2)), FColor.A);
  if Length(S) = 8 then C.A:=StrToInt('$' + Copy(S, 7, 2))
  else if FShowAlpha then C.A:=255;
  SetColor(C);
  Result:=True;
end;

procedure TGuiColorPicker.SetShowAlpha(AValue: Boolean);
begin
  if FShowAlpha = AValue then Exit;
  FShowAlpha:=AValue;
  if FPart = cpAlpha then
  begin
    FDragging:=False;
    FPart:=cpField;
  end;
  SyncText;
end;

function TGuiColorPicker.SwatchRect: TGuiRect;
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left + 5, R.Top + 4, Max(0, Min(28, R.Width - 10)), Max(0, R.Height - 8));
end;

function TGuiColorPicker.TextRect: TGuiRect;
var
  R: TGuiRect;
  L: TGuiFloat;
begin
  Result:=inherited TextRect;
  R:=SwatchRect;
  L:=Max(Result.Left, R.Left + R.Width + 6);
  Result.Width:=Max(0, Result.Left + Result.Width - L - 14);
  Result.Left:=L;
end;

function TGuiColorPicker.PopupRect: TGuiRect;
var
  R, Screen: TGuiRect;
  Above, Below: TGuiFloat;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left, R.Top + R.Height + 2, 230, 172 + 24 * Ord(FShowAlpha));
  if NOT Assigned(Context) then Exit;
  Screen:=Context.Root.AbsoluteBounds;
  Result.Width:=Min(Result.Width, Screen.Width);
  Result.Left:=EnsureRange(Result.Left, Screen.Left, Screen.Left + Screen.Width - Result.Width);
  Below:=Max(0, Screen.Top + Screen.Height - Result.Top);
  Above:=Max(0, R.Top - 2 - Screen.Top);
  { Prefer a smaller popup beside the anchor. In a short dialog the popup
    may cover the anchor to leave enough room for picking. }
  if Max(Above, Below) >= 60 + 24 * (1 + Ord(FShowAlpha)) then
    Result.Height:=Min(Result.Height, Max(Above, Below));
  Result.Height:=Min(Result.Height, Screen.Height);
  if (Below < Result.Height) AND (Above > Below) then Result.Top:=R.Top - 2 - Result.Height;
  Result.Top:=EnsureRange(Result.Top, Screen.Top, Screen.Top + Screen.Height - Result.Height);
end;

function TGuiColorPicker.PartRect(APart: TPart): TGuiRect;
var
  R: TGuiRect;
  FieldHeight: TGuiFloat;
begin
  R:=PopupRect;
  FieldHeight:=R.Height - 20 - 24 * (1 + Ord(FShowAlpha));
  Result:=GuiRect(R.Left + 10, R.Top + 10, Max(0, R.Width - 20), Max(0, FieldHeight));
  if APart = cpField then Exit;
  Result.Left:=Result.Left + 40;
  Result.Width:=Max(0, Result.Width - 40);
  Result.Top:=Result.Top + Result.Height + 9;
  if APart = cpAlpha then Result.Top:=Result.Top + 24;
  Result.Height:=13;
end;

procedure TGuiColorPicker.PaintSelf(ACanvas: TGuiCanvas);
var
  R, Chip: TGuiRect;
begin
  inherited;
  R:=AbsoluteBounds;
  ACanvas.PushClipRect(R);
  try
    Chip:=SwatchRect;
    PaintChecker(ACanvas, Chip);
    ACanvas.FillRect(Chip, FColor);
    ACanvas.DrawBorder(Chip, 1, Style.BorderColor);
    DrawControlChevron(ACanvas, GuiRect(R.Left + R.Width - 14, Floor(R.Top + (R.Height - 4) / 2), 8, 4), Style.DisabledTextColor, FDroppedDown);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiColorPicker.PaintOverlay(ACanvas: TGuiCanvas);
var
  Popup, R, Marker: TGuiRect;
  I: Integer;
  Part: TPart;
  T, X, Y: TGuiFloat;
  Hue, C: TGuiColor;
  LabelText: String;
begin
  inherited;
  if NOT FDroppedDown then Exit;
  Popup:=PopupRect;
  if NOT Enabled OR NOT Visible OR ReadOnly OR (PartRect(cpField).Height < 2) OR (PartRect(cpHue).Width < 2) then
  begin
    ClosePopup;
    Exit;
  end;
  PaintPopupShadow(ACanvas, Popup);
  ACanvas.FillRoundedRect(Popup, Style.CornerRadius, Style.BackgroundColor);
  ACanvas.DrawRoundedBorder(Popup, Style.CornerRadius, 1, Style.BorderColor);
  Hue:=HueColor(FHue);
  for Part:=cpField to cpAlpha do
  begin
    if (Part = cpAlpha) AND NOT FShowAlpha then Break;
    R:=PartRect(Part);
    if Part = cpAlpha then PaintChecker(ACanvas, R);
    for I:=0 to Ceil(R.Width) - 1 do
    begin
      T:=Min(1, I / Max(1, R.Width - 1));
      case Part of
        cpField: C:=GuiMixColor(GuiColor(255, 255, 255), Hue, T);
        cpHue: C:=HueColor(T);
        cpAlpha:
        begin
          C:=FColor;
          C.A:=Round(255 * T);
        end;
      end;
      ACanvas.FillRect(GuiRect(R.Left + I, R.Top, Min(1, R.Width - I), R.Height), C);
    end;
    if Part = cpField then
    begin
      ACanvas.FillRoundedGradient(R, 0, GuiColor(0, 0, 0, 0), GuiColor(0, 0, 0));
      X:=R.Left + FSaturation * (R.Width - 1);
      Y:=R.Top + (1 - FValue) * (R.Height - 1);
      Marker:=GuiRect(X - 4, Y - 4, 9, 9);
    end else
    begin
      T:=FHue;
      LabelText:='Hue';
      if Part = cpAlpha then
      begin
        LabelText:='Alpha';
        T:=FColor.A / 255;
      end;
      DrawControlText(ACanvas, LabelText, GuiRect(Popup.Left + 10, R.Top - 4, 39, 21), Style.TextColor);
      Marker:=GuiRect(R.Left + T * (R.Width - 1) - 2, R.Top - 2, 5, R.Height + 4);
    end;
    ACanvas.DrawRoundedBorder(Marker, 3, 2, GuiColor(24, 24, 24));
    ACanvas.DrawRoundedBorder(Marker, 3, 1, GuiColor(255, 255, 255));
    if FocusVisible AND (Part = FPart) then
      ACanvas.DrawRoundedBorder(GuiInflateRect(R, GuiBox(-3)), 2, 1, Style.FocusedBorderColor);
  end;
end;

procedure TGuiColorPicker.ClosePopup;
begin
  FDroppedDown:=False;
  FDragging:=False;
end;

procedure TGuiColorPicker.SetDroppedDown(AValue: Boolean);
begin
  if NOT AValue then
  begin
    ClosePopup;
    Exit;
  end;
  if NOT Enabled OR NOT Visible OR ReadOnly OR (PartRect(cpField).Height < 2) OR (PartRect(cpHue).Width < 2) then Exit;
  if Assigned(Context) then
  begin
    if NOT Context.SetFocus(Self) then Exit;
    Context.ClosePopups(Self);
  end;
  CancelComposition;
  SyncText;
  FPart:=cpField;
  FDroppedDown:=True;
end;

procedure TGuiColorPicker.SetParent(AParent: TGuiControl);
begin
  if AParent <> Parent then ClosePopup;
  inherited;
end;

function TGuiColorPicker.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited;
  if FDroppedDown AND Visible AND Enabled AND NOT ReadOnly AND GuiRectContains(PopupRect, APoint) then Result:=Self;
end;

function TGuiColorPicker.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited;
  if Enabled AND NOT ReadOnly AND (Cursor = gmcAuto) AND NOT GuiRectContains(TextRect, APoint) then Result:=gmcHand;
end;

procedure TGuiColorPicker.Pick(const APoint: TGuiPoint);
var
  R: TGuiRect;
  T: TGuiFloat;
  C: TGuiColor;
begin
  R:=PartRect(FPart);
  T:=EnsureRange((APoint.X - R.Left) / Max(1, R.Width - 1), 0, 1);
  case FPart of
    cpField:
    begin
      FSaturation:=T;
      FValue:=1 - EnsureRange((APoint.Y - R.Top) / Max(1, R.Height - 1), 0, 1);
    end;
    cpHue: FHue:=T;
    cpAlpha:
    begin
      C:=FColor;
      C.A:=Round(T * 255);
      SetColor(C);
      Exit;
    end;
  end;
  ApplyHSV(FColor.A);
end;

function TGuiColorPicker.HandleFocusNavigation(AReverse: Boolean): Boolean;
begin
  Result:=False;
  if NOT FDroppedDown then Exit;
  if AReverse AND (FPart > cpField) then Dec(FPart)
  else if NOT AReverse AND (Ord(FPart) < Ord(cpHue) + Ord(FShowAlpha)) then Inc(FPart)
  else
  begin
    ClosePopup;
    Exit;
  end;
  Result:=True;
end;

function TGuiColorPicker.AdjustKey(AKey: Integer; AFast: Boolean): Boolean;
var
  Step, Direction: Integer;
  Delta: TGuiFloat;
  C: TGuiColor;
begin
  Result:=True;
  case AKey of
    $40000050, $40000051: Direction:=-1;
    $4000004F, $40000052: Direction:=1;
    else Exit(False);
  end;
  Step:=Direction;
  if AFast then Step:=Step * 10;
  Delta:=Step / 100;
  case FPart of
    cpField:
      if (AKey = $40000050) OR (AKey = $4000004F) then FSaturation:=EnsureRange(FSaturation + Delta, 0, 1)
      else FValue:=EnsureRange(FValue + Delta, 0, 1);
    cpHue: FHue:=EnsureRange(FHue + Step / 360, 0, 1);
    cpAlpha:
    begin
      C:=FColor;
      C.A:=EnsureRange(Integer(C.A) + Step, 0, 255);
      SetColor(C);
      Exit;
    end;
  end;
  ApplyHSV(FColor.A);
end;

function TGuiColorPicker.PopupOpen: Boolean;
begin
  Result:=DroppedDown;
end;

procedure TGuiColorPicker.HandleEvent(var AEvent: TGuiEvent);
var
  Part: TPart;
  R: TGuiRect;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    ClosePopup;
    SyncText;
  end;
  if Enabled AND NOT ReadOnly then
  begin
    if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
    begin
      if FDroppedDown AND GuiRectContains(PopupRect, AEvent.Position) then
      begin
        AEvent.Handled:=True;
        for Part:=cpField to cpAlpha do
          if ((Part <> cpAlpha) OR FShowAlpha) AND GuiRectContains(PartRect(Part), AEvent.Position) then
          begin
            FPart:=Part;
            FDragging:=True;
            Pick(AEvent.Position);
            Exit;
          end;
        Exit;
      end;
      R:=TextRect;
      if (AEvent.Position.X < R.Left) OR (AEvent.Position.X >= R.Left + R.Width) then
      begin
        AEvent.Handled:=True;
        SetDroppedDown(NOT FDroppedDown);
        Exit;
      end;
      ClosePopup;
    end;
    if FDragging AND (AEvent.Kind IN [gekMouseMove, gekMouseUp]) then
    begin
      if (AEvent.Kind = gekMouseUp) AND (AEvent.Button <> gmbLeft) then Exit;
      if AEvent.Kind = gekMouseUp then FDragging:=False;
      AEvent.Handled:=True;
      Pick(AEvent.Position);
      Exit;
    end;
    if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') then
    begin
      if ((AEvent.KeyCode = $4000003D) AND (AEvent.Modifiers = [])) OR
        ((AEvent.KeyCode = $40000051) AND (AEvent.Modifiers = [gemAlt])) then
      begin
        AEvent.Handled:=True;
        SetDroppedDown(NOT FDroppedDown);
        Exit;
      end;
      if (AEvent.KeyCode = 27) AND (FDroppedDown OR (Text <> ColorText)) then
      begin
        AEvent.Handled:=True;
        ClosePopup;
        SyncText;
        Exit;
      end;
      if AEvent.KeyCode = 13 then
      begin
        AEvent.Handled:=True;
        if FDroppedDown then ClosePopup else CommitEdit;
        Exit;
      end;
      if FDroppedDown then
      begin
        AEvent.Handled:=AdjustKey(AEvent.KeyCode, gemShift IN AEvent.Modifiers);
        if AEvent.Handled then Exit;
      end;
    end;
    if FDroppedDown AND (AEvent.Kind IN [gekTextInput, gekTextEditing, gekKeyDown]) then
    begin
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  inherited;
end;

end.
