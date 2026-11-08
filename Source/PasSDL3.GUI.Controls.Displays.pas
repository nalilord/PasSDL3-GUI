unit PasSDL3.GUI.Controls.Displays;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiSegmentDisplayType = (gsdSeven, gsdNine, gsdFourteen, gsdSixteen);

  TGuiSegmentDisplay = class(TGuiControl)
  private type
    TCell = record
      FCharacter: WideChar;
      FDecimal: Boolean;
    end;
    TCells = array of TCell;
  private
    FDisplayType: TGuiSegmentDisplayType;
    FDigitCount: Integer;
    FBrightness, FSegmentThickness, FDigitSpacing, FSlant: TGuiFloat;
    FActiveColor, FInactiveColor, FDisplayColor: TGuiColor;
    FShowInactive, FLampTest: Boolean;
    function GetText: String;
    procedure SetText(const AValue: String);
    procedure SetDisplayType(AValue: TGuiSegmentDisplayType);
    procedure SetDigitCount(AValue: Integer);
    procedure SetBrightness(AValue: TGuiFloat);
    procedure SetSegmentThickness(AValue: TGuiFloat);
    procedure SetDigitSpacing(AValue: TGuiFloat);
    procedure SetSlant(AValue: TGuiFloat);
    function BuildCells(out AOverflow: Boolean): TCells;
    function GetOverflow: Boolean;
    procedure PaintCell(ACanvas: TGuiCanvas; const ACell: TCell; X, Y, H: TGuiFloat);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function GlyphMask(ACharacter: WideChar): Cardinal; virtual;
    property Text: String read GetText write SetText;
    property DisplayType: TGuiSegmentDisplayType read FDisplayType write SetDisplayType;
    property DigitCount: Integer read FDigitCount write SetDigitCount;
    property Brightness: TGuiFloat read FBrightness write SetBrightness;
    property SegmentThickness: TGuiFloat read FSegmentThickness write SetSegmentThickness;
    property DigitSpacing: TGuiFloat read FDigitSpacing write SetDigitSpacing;
    property Slant: TGuiFloat read FSlant write SetSlant;
    property ActiveColor: TGuiColor read FActiveColor write FActiveColor;
    property InactiveColor: TGuiColor read FInactiveColor write FInactiveColor;
    property DisplayColor: TGuiColor read FDisplayColor write FDisplayColor;
    property ShowInactive: Boolean read FShowInactive write FShowInactive;
    property LampTest: Boolean read FLampTest write FLampTest;
    property Overflow: Boolean read GetOverflow;
  end;

// Stable logical masks shared by every layout. Unsplit bars use both half bits.
const
  gsmTopLeft = $0001;
  gsmTopRight = $0002;
  gsmUpperRight = $0004;
  gsmLowerRight = $0008;
  gsmBottomLeft = $0010;
  gsmBottomRight = $0020;
  gsmLowerLeft = $0040;
  gsmUpperLeft = $0080;
  gsmMiddleLeft = $0100;
  gsmMiddleRight = $0200;
  gsmDiagonalUpperLeft = $0400;
  gsmCenterUpper = $0800;
  gsmDiagonalUpperRight = $1000;
  gsmDiagonalLowerLeft = $2000;
  gsmCenterLower = $4000;
  gsmDiagonalLowerRight = $8000;

implementation

const
  TOP = gsmTopLeft OR gsmTopRight;
  BOTTOM = gsmBottomLeft OR gsmBottomRight;
  MIDDLE = gsmMiddleLeft OR gsmMiddleRight;
  SIDES = gsmUpperLeft OR gsmLowerLeft OR gsmUpperRight OR gsmLowerRight;
  CENTERS = gsmCenterUpper OR gsmCenterLower;
  DIGITS: array[0..9] of Cardinal = (
    TOP OR BOTTOM OR SIDES,
    gsmUpperRight OR gsmLowerRight,
    TOP OR gsmUpperRight OR MIDDLE OR gsmLowerLeft OR BOTTOM,
    TOP OR gsmUpperRight OR MIDDLE OR gsmLowerRight OR BOTTOM,
    gsmUpperLeft OR MIDDLE OR gsmUpperRight OR gsmLowerRight,
    TOP OR gsmUpperLeft OR MIDDLE OR gsmLowerRight OR BOTTOM,
    TOP OR gsmUpperLeft OR MIDDLE OR gsmLowerLeft OR gsmLowerRight OR BOTTOM,
    TOP OR gsmUpperRight OR gsmLowerRight,
    TOP OR BOTTOM OR MIDDLE OR SIDES,
    TOP OR gsmUpperLeft OR gsmUpperRight OR MIDDLE OR gsmLowerRight OR BOTTOM);

procedure CheckRange(AValue, AMin, AMax: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < AMin) OR (AValue > AMax) then
    raise EArgumentException.Create('Segment display value outside its finite range');
end;

constructor TGuiSegmentDisplay.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 300, 84);
  Padding:=GuiBox(10);
  FDigitCount:=6;
  FBrightness:=1;
  FSegmentThickness:=0.055;
  FDigitSpacing:=0.12;
  FSlant:=0.07;
  FShowInactive:=True;
  FActiveColor:=GuiColor(255, 104, 72);
  FInactiveColor:=GuiColor(46, 31, 28);
  FDisplayColor:=GuiColor(15, 17, 19);
  TextHorizontalAlign:=ghtaRight;
  TextVerticalAlign:=gvtaCenter;
  Text:='0';
end;

function TGuiSegmentDisplay.GetText: String;
begin
  Result:=Caption;
end;

procedure TGuiSegmentDisplay.SetText(const AValue: String);
begin
  if Length(AValue) > 4096 then raise EArgumentException.Create('Segment text is limited to 4096 code units');
  Caption:=AValue;
end;

procedure TGuiSegmentDisplay.SetDisplayType(AValue: TGuiSegmentDisplayType);
begin
  if (Ord(AValue) < Ord(Low(TGuiSegmentDisplayType))) OR (Ord(AValue) > Ord(High(TGuiSegmentDisplayType))) then
    raise EArgumentException.Create('Invalid segment display type');
  FDisplayType:=AValue;
end;

procedure TGuiSegmentDisplay.SetDigitCount(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 64) then raise EArgumentException.Create('Digit count must be in 1..64');
  FDigitCount:=AValue;
end;

procedure TGuiSegmentDisplay.SetBrightness(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0, 1);
  FBrightness:=AValue;
end;

procedure TGuiSegmentDisplay.SetSegmentThickness(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0.02, 0.09);
  FSegmentThickness:=AValue;
end;

procedure TGuiSegmentDisplay.SetDigitSpacing(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0.02, 1);
  FDigitSpacing:=AValue;
end;

procedure TGuiSegmentDisplay.SetSlant(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0, 0.25);
  FSlant:=AValue;
end;

function TGuiSegmentDisplay.BuildCells(out AOverflow: Boolean): TCells;
var Parsed: TCells;
    Input: UnicodeString;
    I, Count, Start: Integer;
    Character: WideChar;
begin
  Result:=nil;
  SetLength(Result, FDigitCount);
  SetLength(Parsed, FDigitCount);
  Input:=UnicodeString(Caption);
  Count:=0;
  AOverflow:=Length(Input) > 4096;
  for I:=1 to Min(Length(Input), 4096) do
  begin
    Character:=Input[I];
    if (Character = '.') AND (Count > 0) AND NOT Parsed[Count - 1].FDecimal AND (Parsed[Count - 1].FCharacter <> ':') then
      Parsed[Count - 1].FDecimal:=True
    else
    begin
      if Count = FDigitCount then
      begin
        AOverflow:=True;
        Break;
      end;
      if Character = '.' then Parsed[Count].FDecimal:=True
      else Parsed[Count].FCharacter:=Character;
      Inc(Count);
    end;
  end;
  if AOverflow then
  begin
    for I:=0 to High(Result) do Result[I].FCharacter:='-';
    Exit;
  end;
  Start:=0;
  case TextHorizontalAlign of
    ghtaCenter: Start:=(FDigitCount - Count) DIV 2;
    ghtaRight: Start:=FDigitCount - Count;
  end;
  for I:=0 to Count - 1 do Result[Start + I]:=Parsed[I];
end;

function TGuiSegmentDisplay.GetOverflow: Boolean;
begin
  BuildCells(Result);
end;

function TGuiSegmentDisplay.GlyphMask(ACharacter: WideChar): Cardinal;
var Alpha: Boolean;
begin
  if (ACharacter >= '0') AND (ACharacter <= '9') then Exit(DIGITS[Ord(ACharacter) - Ord('0')]);
  if (ACharacter >= 'a') AND (ACharacter <= 'z') then ACharacter:=WideChar(Ord(ACharacter) - 32);
  Alpha:=FDisplayType IN [gsdFourteen, gsdSixteen];
  Result:=0;
  case ACharacter of
    '-', #$2212: Result:=MIDDLE;
    #$00B0: Result:=TOP OR gsmUpperLeft OR gsmUpperRight OR MIDDLE;
    '_': Result:=BOTTOM;
    '=': Result:=MIDDLE OR BOTTOM;
    '+': if FDisplayType <> gsdSeven then Result:=MIDDLE OR CENTERS;
    'A': Result:=TOP OR SIDES OR MIDDLE;
    'B':
      if Alpha then Result:=TOP OR MIDDLE OR BOTTOM OR gsmUpperRight OR gsmLowerRight OR CENTERS
      else Result:=gsmUpperLeft OR gsmLowerLeft OR MIDDLE OR BOTTOM OR gsmLowerRight;
    'C': Result:=TOP OR gsmUpperLeft OR gsmLowerLeft OR BOTTOM;
    'D':
      if Alpha then Result:=TOP OR BOTTOM OR gsmUpperRight OR gsmLowerRight OR CENTERS
      else Result:=MIDDLE OR BOTTOM OR gsmLowerLeft OR gsmUpperRight OR gsmLowerRight;
    'E': Result:=TOP OR MIDDLE OR BOTTOM OR gsmUpperLeft OR gsmLowerLeft;
    'F': Result:=TOP OR MIDDLE OR gsmUpperLeft OR gsmLowerLeft;
    'G': Result:=TOP OR BOTTOM OR gsmUpperLeft OR gsmLowerLeft OR gsmLowerRight OR gsmMiddleRight;
    'H': Result:=SIDES OR MIDDLE;
    'I':
      if FDisplayType <> gsdSeven then Result:=TOP OR BOTTOM OR CENTERS
      else Result:=gsmUpperRight OR gsmLowerRight;
    'J': Result:=gsmUpperRight OR gsmLowerRight OR BOTTOM OR gsmLowerLeft;
    'K': if Alpha then Result:=gsmUpperLeft OR gsmLowerLeft OR gsmDiagonalUpperRight OR gsmDiagonalLowerRight;
    'L': Result:=gsmUpperLeft OR gsmLowerLeft OR BOTTOM;
    'M': if Alpha then Result:=SIDES OR gsmDiagonalUpperLeft OR gsmDiagonalUpperRight;
    'N':
      if Alpha then Result:=SIDES OR gsmDiagonalUpperLeft OR gsmDiagonalLowerRight
      else Result:=MIDDLE OR gsmLowerLeft OR gsmLowerRight;
    'O': Result:=TOP OR BOTTOM OR SIDES;
    'P': Result:=TOP OR MIDDLE OR gsmUpperLeft OR gsmLowerLeft OR gsmUpperRight;
    'Q': if Alpha then Result:=TOP OR BOTTOM OR SIDES OR gsmDiagonalLowerRight;
    'R':
      if Alpha then Result:=TOP OR MIDDLE OR gsmUpperLeft OR gsmLowerLeft OR gsmUpperRight OR gsmDiagonalLowerRight
      else Result:=MIDDLE OR gsmLowerLeft;
    'S': Result:=DIGITS[5];
    'T':
      if FDisplayType <> gsdSeven then Result:=TOP OR CENTERS
      else Result:=gsmUpperLeft OR gsmLowerLeft OR MIDDLE OR BOTTOM;
    'U': Result:=SIDES OR BOTTOM;
    'V': if Alpha then Result:=gsmUpperLeft OR gsmLowerLeft OR gsmDiagonalUpperRight OR gsmDiagonalLowerLeft;
    'W': if Alpha then Result:=SIDES OR gsmDiagonalLowerLeft OR gsmDiagonalLowerRight;
    'X': if Alpha then Result:=gsmDiagonalUpperLeft OR gsmDiagonalUpperRight OR gsmDiagonalLowerLeft OR gsmDiagonalLowerRight;
    'Y':
      if Alpha then Result:=gsmDiagonalUpperLeft OR gsmDiagonalUpperRight OR gsmCenterLower
      else Result:=gsmUpperLeft OR gsmUpperRight OR MIDDLE OR gsmLowerRight OR BOTTOM;
    'Z':
      if Alpha then Result:=TOP OR BOTTOM OR gsmDiagonalUpperRight OR gsmDiagonalLowerLeft
      else Result:=DIGITS[2];
    '/': if Alpha then Result:=gsmDiagonalUpperRight OR gsmDiagonalLowerLeft;
    '\': if Alpha then Result:=gsmDiagonalUpperLeft OR gsmDiagonalLowerRight;
    '*': if Alpha then Result:=MIDDLE OR CENTERS OR gsmDiagonalUpperLeft OR gsmDiagonalUpperRight OR
      gsmDiagonalLowerLeft OR gsmDiagonalLowerRight;
    '?': if Alpha then Result:=TOP OR gsmUpperRight OR gsmMiddleRight OR gsmCenterLower;
  end;
end;

procedure TGuiSegmentDisplay.PaintCell(ACanvas: TGuiCanvas; const ACell: TCell; X, Y, H: TGuiFloat);
var Mask: Cardinal;
    OnColor, OffColor: TGuiColor;
  function Point(AX, AY: TGuiFloat): TGuiPoint;
  begin
    Result:=GuiPoint(X + (AX + FSlant * (1 - AY)) * H, Y + AY * H);
  end;
  function Color(AOn: Boolean): TGuiColor;
  begin
    if AOn then Result:=OnColor else Result:=OffColor;
  end;
  procedure Bar(ABits: Cardinal; AX1, AY1, AX2, AY2: TGuiFloat);
  var P: array[0..5] of TGuiPoint;
      DX, DY, NX, NY, Length, Half, Tip, Gap: TGuiFloat;
      Lit: Boolean;
  begin
    Lit:=FLampTest OR ((Mask AND ABits) <> 0);
    if NOT Lit AND NOT FShowInactive then Exit;
    DX:=AX2 - AX1;
    DY:=AY2 - AY1;
    Length:=Sqrt(DX * DX + DY * DY);
    DX:=DX / Length;
    DY:=DY / Length;
    Gap:=0.014;
    Half:=FSegmentThickness / 2;
    Tip:=Half;
    NX:=-DY * Half;
    NY:=DX * Half;
    AX1:=AX1 + DX * Gap;
    AY1:=AY1 + DY * Gap;
    AX2:=AX2 - DX * Gap;
    AY2:=AY2 - DY * Gap;
    P[0]:=Point(AX1, AY1);
    P[1]:=Point(AX1 + DX * Tip + NX, AY1 + DY * Tip + NY);
    P[2]:=Point(AX2 - DX * Tip + NX, AY2 - DY * Tip + NY);
    P[3]:=Point(AX2, AY2);
    P[4]:=Point(AX2 - DX * Tip - NX, AY2 - DY * Tip - NY);
    P[5]:=Point(AX1 + DX * Tip - NX, AY1 + DY * Tip - NY);
    ACanvas.FillConvexPolygon(P, Color(Lit));
  end;
  procedure Dot(AX, AY: TGuiFloat; ALit: Boolean);
  var P: TGuiPoint;
      Size: TGuiFloat;
  begin
    ALit:=ALit OR FLampTest;
    if NOT ALit AND NOT FShowInactive then Exit;
    P:=Point(AX, AY);
    Size:=FSegmentThickness * H;
    ACanvas.FillRoundedRect(GuiRect(P.X - Size / 2, P.Y - Size / 2, Size, Size), Size / 3, Color(ALit));
  end;
begin
  OnColor:=GuiMixColor(FDisplayColor, FActiveColor, FBrightness);
  OffColor:=FInactiveColor;
  if NOT Enabled then
  begin
    OnColor:=GuiMixColor(FDisplayColor, OnColor, 0.3);
    OffColor:=GuiMixColor(FDisplayColor, OffColor, 0.5);
  end;
  if ACell.FCharacter = ':' then
  begin
    Dot(0.08, 0.32, True);
    Dot(0.08, 0.68, True);
    Exit;
  end;
  Mask:=GlyphMask(ACell.FCharacter);
  if FDisplayType = gsdSixteen then
  begin
    Bar(gsmTopLeft, 0.07, 0.06, 0.29, 0.06);
    Bar(gsmTopRight, 0.29, 0.06, 0.51, 0.06);
    Bar(gsmBottomLeft, 0.07, 0.94, 0.29, 0.94);
    Bar(gsmBottomRight, 0.29, 0.94, 0.51, 0.94);
  end else
  begin
    Bar(TOP, 0.07, 0.06, 0.51, 0.06);
    Bar(BOTTOM, 0.07, 0.94, 0.51, 0.94);
  end;
  Bar(gsmUpperLeft, 0.05, 0.08, 0.05, 0.48);
  Bar(gsmLowerLeft, 0.05, 0.52, 0.05, 0.92);
  Bar(gsmUpperRight, 0.53, 0.08, 0.53, 0.48);
  Bar(gsmLowerRight, 0.53, 0.52, 0.53, 0.92);
  if FDisplayType IN [gsdFourteen, gsdSixteen] then
  begin
    Bar(gsmMiddleLeft, 0.07, 0.50, 0.29, 0.50);
    Bar(gsmMiddleRight, 0.29, 0.50, 0.51, 0.50);
    Bar(gsmDiagonalUpperLeft, 0.10, 0.12, 0.26, 0.46);
    Bar(gsmDiagonalUpperRight, 0.48, 0.12, 0.32, 0.46);
    Bar(gsmDiagonalLowerLeft, 0.26, 0.54, 0.10, 0.88);
    Bar(gsmDiagonalLowerRight, 0.32, 0.54, 0.48, 0.88);
  end else
    Bar(MIDDLE, 0.07, 0.50, 0.51, 0.50);
  if FDisplayType <> gsdSeven then
  begin
    Bar(gsmCenterUpper, 0.29, 0.10, 0.29, 0.46);
    Bar(gsmCenterLower, 0.29, 0.54, 0.29, 0.90);
  end;
  Dot(0.63, 0.94, ACell.FDecimal);
end;

procedure TGuiSegmentDisplay.PaintSelf(ACanvas: TGuiCanvas);
var Cells: TCells;
    Inner: TGuiRect;
    I: Integer;
    Total, H, X, Y, Width: TGuiFloat;
    TooLong: Boolean;
begin
  if (Bounds.Width <= 0) OR (Bounds.Height <= 0) then Exit;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.FillRoundedRect(AbsoluteBounds, Style.CornerRadius, FDisplayColor);
    DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
    Inner:=GuiInflateRect(AbsoluteBounds, Padding);
    if (Inner.Width <= 0) OR (Inner.Height <= 0) then Exit;
    Cells:=BuildCells(TooLong);
    Total:=FSlant + FDigitSpacing * (FDigitCount - 1);
    for I:=0 to High(Cells) do
      if Cells[I].FCharacter = ':' then Total:=Total + 0.20 else Total:=Total + 0.69;
    H:=Min(Inner.Height, Inner.Width / Total);
    if H < 1 then Exit;
    X:=Inner.Left;
    case TextHorizontalAlign of
      ghtaCenter: X:=X + (Inner.Width - H * Total) / 2;
      ghtaRight: X:=X + Inner.Width - H * Total;
    end;
    Y:=Inner.Top;
    case TextVerticalAlign of
      gvtaCenter: Y:=Y + (Inner.Height - H) / 2;
      gvtaBottom: Y:=Y + Inner.Height - H;
    end;
    for I:=0 to High(Cells) do
    begin
      PaintCell(ACanvas, Cells[I], X, Y, H);
      Width:=0.69;
      if Cells[I].FCharacter = ':' then Width:=0.20;
      X:=X + H * (Width + FDigitSpacing);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
