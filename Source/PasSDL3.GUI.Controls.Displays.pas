unit PasSDL3.GUI.Controls.Displays;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiLEDShape = (glsRound, glsSquare);
  TGuiLEDGlyph = array[0..6] of Byte;

  TGuiLEDMatrix = class(TGuiControl)
  private
    FColumnCount: Integer;
    FDotShape: TGuiLEDShape;
    FBrightness, FGlow, FDotSize, FScrollSpeed: TGuiFloat;
    FShowInactive, FLampTest, FAutoScroll: Boolean;
    FActiveColor, FInactiveColor, FDisplayColor: TGuiColor;
    FCachedText: String;
    FColumns: array of Byte;
    FScrollStart: UInt64;
    function GetText: String;
    procedure SetText(const AValue: String);
    procedure SetColumnCount(AValue: Integer);
    procedure SetBrightness(AValue: TGuiFloat);
    procedure SetGlow(AValue: TGuiFloat);
    procedure SetDotSize(AValue: TGuiFloat);
    procedure SetScrollSpeed(AValue: TGuiFloat);
    procedure SetAutoScroll(AValue: Boolean);
    procedure BuildColumns;
    function GetTextColumns: Integer;
    function GetOverflow: Boolean;
    function FirstColumn: Integer;
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function GlyphRows(AScalar: Cardinal): TGuiLEDGlyph; virtual;
    procedure RestartScroll;
    property Text: String read GetText write SetText;
    property ColumnCount: Integer read FColumnCount write SetColumnCount;
    property TextColumns: Integer read GetTextColumns;
    property Overflow: Boolean read GetOverflow;
    property DotShape: TGuiLEDShape read FDotShape write FDotShape;
    property DotSize: TGuiFloat read FDotSize write SetDotSize;
    property Brightness: TGuiFloat read FBrightness write SetBrightness;
    property Glow: TGuiFloat read FGlow write SetGlow;
    property ActiveColor: TGuiColor read FActiveColor write FActiveColor;
    property InactiveColor: TGuiColor read FInactiveColor write FInactiveColor;
    property DisplayColor: TGuiColor read FDisplayColor write FDisplayColor;
    property ShowInactive: Boolean read FShowInactive write FShowInactive;
    property LampTest: Boolean read FLampTest write FLampTest;
    property AutoScroll: Boolean read FAutoScroll write SetAutoScroll;
    property ScrollSpeed: TGuiFloat read FScrollSpeed write SetScrollSpeed;
  end;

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

uses Classes, PasSDL3.GUI.Text, PasSDL3.GUI.Grapheme;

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
    raise EArgumentException.Create('Display value outside its finite range');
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

{ Each row uses the low five bits, with bit 4 on the left. }
function TGuiLEDMatrix.GlyphRows(AScalar: Cardinal): TGuiLEDGlyph;
const
  ASCII: array[32..126] of TGuiLEDGlyph = (
    (0,0,0,0,0,0,0),        // space
    (4,4,4,4,4,0,4),        // !
    (10,10,10,0,0,0,0),     // "
    (10,10,31,10,31,10,10), // #
    (4,15,20,14,5,30,4),    // $
    (24,25,2,4,8,19,3),     // %
    (12,18,20,8,21,18,13),  // &
    (4,4,8,0,0,0,0),        // apostrophe
    (2,4,8,8,8,4,2),        // (
    (8,4,2,2,2,4,8),        // )
    (0,4,21,14,21,4,0),     // *
    (0,4,4,31,4,4,0),       // +
    (0,0,0,0,0,4,8),        // ,
    (0,0,0,31,0,0,0),       // -
    (0,0,0,0,0,0,4),        // .
    (0,1,2,4,8,16,0),       // /
    (14,17,19,21,25,17,14), // 0
    (4,12,4,4,4,4,14),      // 1
    (14,17,1,2,4,8,31),     // 2
    (30,1,1,14,1,1,30),     // 3
    (2,6,10,18,31,2,2),     // 4
    (31,16,16,30,1,1,30),   // 5
    (14,16,16,30,17,17,14), // 6
    (31,1,2,4,8,8,8),       // 7
    (14,17,17,14,17,17,14), // 8
    (14,17,17,15,1,1,14),   // 9
    (0,0,4,0,4,0,0),        // :
    (0,0,4,0,4,4,8),        // ;
    (2,4,8,16,8,4,2),       // <
    (0,0,31,0,31,0,0),      // =
    (8,4,2,1,2,4,8),        // >
    (14,17,1,2,4,0,4),      // ?
    (14,17,23,21,23,16,14), // @
    (14,17,17,31,17,17,17), // A
    (30,17,17,30,17,17,30), // B
    (14,17,16,16,16,17,14), // C
    (30,17,17,17,17,17,30), // D
    (31,16,16,30,16,16,31), // E
    (31,16,16,30,16,16,16), // F
    (14,17,16,23,17,17,15), // G
    (17,17,17,31,17,17,17), // H
    (14,4,4,4,4,4,14),      // I
    (7,2,2,2,2,18,12),      // J
    (17,18,20,24,20,18,17), // K
    (16,16,16,16,16,16,31), // L
    (17,27,21,21,17,17,17), // M
    (17,17,25,21,19,17,17), // N
    (14,17,17,17,17,17,14), // O
    (30,17,17,30,16,16,16), // P
    (14,17,17,17,21,18,13), // Q
    (30,17,17,30,20,18,17), // R
    (15,16,16,14,1,1,30),   // S
    (31,4,4,4,4,4,4),       // T
    (17,17,17,17,17,17,14), // U
    (17,17,17,17,17,10,4),  // V
    (17,17,17,21,21,21,10), // W
    (17,17,10,4,10,17,17),  // X
    (17,17,10,4,4,4,4),     // Y
    (31,1,2,4,8,16,31),     // Z
    (14,8,8,8,8,8,14),      // [
    (0,16,8,4,2,1,0),       // backslash
    (14,2,2,2,2,2,14),      // ]
    (4,10,17,0,0,0,0),      // ^
    (0,0,0,0,0,0,31),       // _
    (8,4,2,0,0,0,0),        // grave
    (0,0,14,1,15,17,15),    // a
    (16,16,30,17,17,17,30), // b
    (0,0,15,16,16,16,15),   // c
    (1,1,15,17,17,17,15),   // d
    (0,0,14,17,31,16,14),   // e
    (6,9,8,28,8,8,8),       // f
    (0,0,15,17,15,1,14),    // g
    (16,16,30,17,17,17,17), // h
    (4,0,12,4,4,4,14),      // i
    (2,0,6,2,2,18,12),      // j
    (16,16,18,20,24,20,18), // k
    (12,4,4,4,4,4,14),      // l
    (0,0,26,21,21,21,21),   // m
    (0,0,30,17,17,17,17),   // n
    (0,0,14,17,17,17,14),   // o
    (0,0,30,17,30,16,16),   // p
    (0,0,15,17,15,1,1),     // q
    (0,0,22,25,16,16,16),   // r
    (0,0,15,16,14,1,30),    // s
    (8,8,28,8,8,9,6),       // t
    (0,0,17,17,17,19,13),   // u
    (0,0,17,17,17,10,4),    // v
    (0,0,17,17,21,21,10),   // w
    (0,0,17,10,4,10,17),    // x
    (0,0,17,17,15,1,14),    // y
    (0,0,31,2,4,8,31),      // z
    (2,4,4,8,4,4,2),        // left brace
    (4,4,4,4,4,4,4),        // |
    (8,4,4,2,4,4,8),        // right brace
    (0,0,8,21,2,0,0));      // ~
  DEGREE: TGuiLEDGlyph = (12,18,18,12,0,0,0);
  LEFT_ARROW: TGuiLEDGlyph = (0,4,8,31,8,4,0);
  RIGHT_ARROW: TGuiLEDGlyph = (0,4,2,31,2,4,0);
  UP_ARROW: TGuiLEDGlyph = (4,14,21,4,4,4,4);
  DOWN_ARROW: TGuiLEDGlyph = (4,4,4,4,21,14,4);
  HEART: TGuiLEDGlyph = (0,10,31,31,14,4,0);
  PLAY: TGuiLEDGlyph = (16,24,28,30,28,24,16);
  RECORD_DOT: TGuiLEDGlyph = (0,14,31,31,31,14,0);
begin
  case AScalar of
    32..126: Result:=ASCII[AScalar];
    9, 10, 13, $A0: Result:=ASCII[32];
    $B0: Result:=DEGREE;
    $2013, $2014, $2212: Result:=ASCII[45];
    $2190: Result:=LEFT_ARROW;
    $2191: Result:=UP_ARROW;
    $2192: Result:=RIGHT_ARROW;
    $2193: Result:=DOWN_ARROW;
    $25B6: Result:=PLAY;
    $25CF: Result:=RECORD_DOT;
    $2665, $2764: Result:=HEART;
  else
    Result:=ASCII[63];
  end;
end;

constructor TGuiLEDMatrix.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 496, 76);
  Padding:=GuiBox(10);
  FColumnCount:=59;
  FDotSize:=0.76;
  FBrightness:=1;
  FGlow:=0.45;
  FScrollSpeed:=12;
  FShowInactive:=True;
  FDisplayColor:=GuiColor(12, 14, 17);
  FActiveColor:=GuiColor(255, 171, 54);
  FInactiveColor:=GuiColor(41, 34, 26);
  TextHorizontalAlign:=ghtaCenter;
  TextVerticalAlign:=gvtaCenter;
end;

function TGuiLEDMatrix.GetText: String;
begin
  Result:=Caption;
end;

procedure TGuiLEDMatrix.SetText(const AValue: String);
begin
  if Length(AValue) > 4096 then raise EArgumentException.Create('LED text is limited to 4096 code units');
  Caption:=AValue;
end;

procedure TGuiLEDMatrix.SetColumnCount(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 1024) then raise EArgumentException.Create('LED column count must be in 1..1024');
  if AValue = FColumnCount then Exit;
  FColumnCount:=AValue;
  RestartScroll;
end;

procedure TGuiLEDMatrix.SetBrightness(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0, 1);
  FBrightness:=AValue;
end;

procedure TGuiLEDMatrix.SetGlow(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0, 1);
  FGlow:=AValue;
end;

procedure TGuiLEDMatrix.SetDotSize(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0.1, 1);
  FDotSize:=AValue;
end;

procedure TGuiLEDMatrix.SetScrollSpeed(AValue: TGuiFloat);
begin
  CheckRange(AValue, 0.1, 240);
  if AValue = FScrollSpeed then Exit;
  FScrollSpeed:=AValue;
  RestartScroll;
end;

procedure TGuiLEDMatrix.SetAutoScroll(AValue: Boolean);
begin
  if FAutoScroll = AValue then Exit;
  FAutoScroll:=AValue;
  RestartScroll;
end;

procedure TGuiLEDMatrix.BuildColumns;
var
  Offsets: TGuiTextOffsets;
  I, X, Y, P: Integer;
  Glyph: TGuiLEDGlyph;
  S: String;
begin
  S:=Caption;
  if S = FCachedText then Exit;
  Offsets:=GuiGraphemeBoundaries(S);
  SetLength(FColumns, Max(0, High(Offsets) * 6 - 1));
  if Length(FColumns) > 0 then FillChar(FColumns[0], Length(FColumns), 0);
  for I:=0 to High(Offsets) - 1 do
  begin
    P:=Offsets[I];
    Glyph:=GlyphRows(GuiReadScalar(S, P));
    for X:=0 to 4 do
      for Y:=0 to 6 do
        if (Glyph[Y] AND (16 SHR X)) <> 0 then
          FColumns[I * 6 + X]:=FColumns[I * 6 + X] OR (1 SHL Y);
  end;
  FCachedText:=S;
  RestartScroll;
end;

function TGuiLEDMatrix.GetTextColumns: Integer;
begin
  BuildColumns;
  Result:=Length(FColumns);
end;

function TGuiLEDMatrix.GetOverflow: Boolean;
begin
  Result:=TextColumns > FColumnCount;
end;

function TGuiLEDMatrix.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

procedure TGuiLEDMatrix.RestartScroll;
begin
  FScrollStart:=High(UInt64);
end;

function TGuiLEDMatrix.FirstColumn: Integer;
var
  Stamp: UInt64;
  Delta: Integer;
  Speed: Double;
begin
  Delta:=Length(FColumns) - FColumnCount;
  Result:=0;
  if FAutoScroll AND (Delta > 0) then
  begin
    Stamp:=AnimationTime;
    if Stamp < FScrollStart then FScrollStart:=Stamp;
    Speed:=FScrollSpeed;
    Result:=Trunc((Stamp - FScrollStart) * Speed / 1000) MOD (Length(FColumns) + 7);
  end
  else
    case TextHorizontalAlign of
      ghtaCenter: Result:=Delta DIV 2;
      ghtaRight: Result:=Delta;
    end;
end;

procedure TGuiLEDMatrix.PaintSelf(ACanvas: TGuiCanvas);
var
  Inner: TGuiRect;
  Pitch, X0, Y0, Level: TGuiFloat;
  X, Y, Col, Row, Index, Start, Size, Pass, PassCount, Spread: Integer;
  Bits: Byte;
  Lit: Boolean;
  OnColor, OffColor, Halo, Aura, Core: TGuiColor;

  procedure Dot(ADiameter: Integer; const AColor: TGuiColor);
  var R: TGuiRect;
  begin
    R:=GuiRect(X + (Size - ADiameter) DIV 2, Y + (Size - ADiameter) DIV 2, ADiameter, ADiameter);
    if (FDotShape = glsSquare) OR (ADiameter < 3) then ACanvas.FillRect(R, AColor)
    else ACanvas.FillRoundedRect(R, ADiameter / 2, AColor);
  end;

begin
  if (Bounds.Width <= 0) OR (Bounds.Height <= 0) then Exit;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.FillRoundedRect(AbsoluteBounds, Style.CornerRadius, FDisplayColor);
    Inner:=GuiInflateRect(AbsoluteBounds, Padding);
    Pitch:=Min(Inner.Width / FColumnCount, Inner.Height / 7);
    if Pitch >= 1 then
    begin
      BuildColumns;
      Start:=FirstColumn;
      X0:=Inner.Left + (Inner.Width - Pitch * FColumnCount) / 2;
      Y0:=Inner.Top;
      case TextVerticalAlign of
        gvtaCenter: Y0:=Y0 + (Inner.Height - Pitch * 7) / 2;
        gvtaBottom: Y0:=Y0 + Inner.Height - Pitch * 7;
      end;
      Size:=EnsureRange(Round(Pitch * FDotSize), 1, Floor(Pitch));
      Level:=FBrightness;
      if NOT Enabled then Level:=Level * 0.3;
      OffColor:=FDisplayColor;
      if FShowInactive then OffColor:=FInactiveColor;
      OnColor:=GuiMixColor(OffColor, FActiveColor, Level);
      Halo:=FActiveColor;
      Aura:=FActiveColor;
      Aura.A:=Round(Aura.A * FGlow * Level * 0.11);
      Halo.A:=Round(Halo.A * FGlow * Level * 0.29);
      Core:=GuiMixColor(OnColor, GuiColor(255, 255, 255, OnColor.A), FGlow * Level * 0.65);
      Spread:=Max(1, Round(Pitch * 0.32));
      PassCount:=1;
      if (Halo.A > 0) AND (Pitch >= 4) then PassCount:=2;
      { Draw all halos behind the grid so adjacent LEDs keep identical edges. }
      for Pass:=PassCount downto 1 do
        for Col:=0 to FColumnCount - 1 do
        begin
          Index:=Start + Col;
          if FAutoScroll AND (Length(FColumns) > FColumnCount) then Index:=Index MOD (Length(FColumns) + 7);
          Bits:=0;
          if FLampTest then Bits:=$7F
          else if (Index >= 0) AND (Index < Length(FColumns)) then Bits:=FColumns[Index];
          if (Bits = 0) AND ((Pass = 2) OR NOT FShowInactive) then Continue;
          X:=Floor(X0 + (Col + 0.5) * Pitch - Size / 2 + 0.5);
          for Row:=0 to 6 do
          begin
            Lit:=(Bits AND (1 SHL Row)) <> 0;
            if NOT Lit AND ((Pass = 2) OR NOT FShowInactive) then Continue;
            Y:=Floor(Y0 + (Row + 0.5) * Pitch - Size / 2 + 0.5);
            if Pass = 2 then
            begin
              if (Spread > 1) AND (Aura.A > 0) then Dot(Size + Spread * 3 + Spread MOD 2, Aura);
              Dot(Size + 2 * Max(1, Spread DIV 2), Halo);
            end
            else if NOT Lit then Dot(Size, OffColor)
            else
            begin
              Dot(Size, OnColor);
              if (Halo.A > 0) AND (Size >= 5) then Dot(Size - 2 * Round(Size * 0.22), Core);
            end;
          end;
        end;
    end;
    DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
