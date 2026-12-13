program SegmentDisplayTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Displays;

type
  TProbeCanvas = class(TGuiCanvas)
  private
    FPolygons, FDots, FDepth, FCalls: Integer;
    FFirstX: Single;
    FLastColor: TGuiColor;
  public
    property Polygons: Integer read FPolygons write FPolygons;
    property Dots: Integer read FDots write FDots;
    property Depth: Integer read FDepth write FDepth;
    property Calls: Integer read FCalls write FCalls;
    property FirstX: Single read FFirstX write FFirstX;
    property LastColor: TGuiColor read FLastColor write FLastColor;
    procedure Reset;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure FillRoundedRect(const ARect: TGuiRect; ARadius: TGuiFloat; const AColor: TGuiColor); override;
    procedure FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor); override;
    procedure FallbackPolygon;
    procedure DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AH: TGuiHorizontalTextAlign; AV: TGuiVerticalTextAlign); override;
    procedure PushClipRect(const ARect: TGuiRect); override;
    procedure PopClipRect; override;
  end;

procedure Check(ACondition: Boolean; const AMessage: String);
begin
  if NOT ACondition then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure TProbeCanvas.Reset;
begin
  Polygons:=0;
  Dots:=0;
  Calls:=0;
  FirstX:=0;
end;

procedure TProbeCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  if IsNan(ARect.Left) OR IsNan(ARect.Top) OR IsInfinite(ARect.Width) OR IsInfinite(ARect.Height) OR
    (ARect.Width < 0) OR (ARect.Height < 0) then raise Exception.Create('Invalid display geometry');
  Inc(FCalls);
end;

procedure TProbeCanvas.FillRoundedRect(const ARect: TGuiRect; ARadius: TGuiFloat; const AColor: TGuiColor);
begin
  if Abs(ARect.Width - ARect.Height) < 0.001 then Inc(FDots);
  FillRect(ARect, AColor);
end;

procedure TProbeCanvas.FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor);
var I: Integer;
begin
  if Polygons = 0 then FirstX:=APoints[0].X;
  Inc(FPolygons);
  LastColor:=AColor;
  for I:=0 to High(APoints) do FillRect(GuiRect(APoints[I].X, APoints[I].Y, 0, 0), AColor);
end;

procedure TProbeCanvas.FallbackPolygon;
begin
  inherited FillConvexPolygon([GuiPoint(0, 0), GuiPoint(10, 0), GuiPoint(5, 10)], GuiColor(255, 0, 0));
end;

procedure TProbeCanvas.DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor);
begin
  FillRect(ARect, AColor);
end;

procedure TProbeCanvas.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
begin
  raise Exception.Create('Segment display must not require textures');
end;

procedure TProbeCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AH: TGuiHorizontalTextAlign; AV: TGuiVerticalTextAlign);
begin
  raise Exception.Create('Segment display must not require fonts');
end;

procedure TProbeCanvas.PushClipRect(const ARect: TGuiRect);
begin
  Inc(FDepth);
end;

procedure TProbeCanvas.PopClipRect;
begin
  Dec(FDepth);
  if Depth < 0 then raise Exception.Create('Unbalanced display clip');
end;

procedure TestDisplays;
const
  COUNTS: array[TGuiSegmentDisplayType] of Integer = (7, 9, 14, 16);
  EIGHTS: array[TGuiSegmentDisplayType] of Integer = (7, 7, 8, 10);
var Display: TGuiSegmentDisplay;
    Canvas: TProbeCanvas;
    Kind: TGuiSegmentDisplayType;
    C: WideChar;
    I, J: Integer;
    FirstX: Single;
    Rejected: Boolean;
begin
  Display:=TGuiSegmentDisplay.Create;
  Canvas:=TProbeCanvas.Create;
  try
    Display.DigitCount:=1;
    Display.ShowInactive:=False;
    for Kind:=Low(Kind) to High(Kind) do
    begin
      Display.DisplayType:=Kind;
      Display.LampTest:=True;
      Canvas.Reset;
      Display.Paint(Canvas);
      Check((Canvas.Polygons = COUNTS[Kind]) AND (Canvas.Dots = 1) AND (Canvas.Depth = 0),
        'Lamp test paints exactly the requested segment layout ' + IntToStr(COUNTS[Kind]));
      Display.LampTest:=False;
      Display.Text:='8';
      Canvas.Reset;
      Display.Paint(Canvas);
      Check((Canvas.Polygons = EIGHTS[Kind]) AND (Canvas.Dots = 0), 'Eight lights only the numeric bars');
      Display.Text:='1';
      Canvas.Reset;
      Display.Paint(Canvas);
      Check(Canvas.Polygons = 2, 'One lights the two right bars in every layout');
      for I:=0 to 9 do
        for J:=0 to I - 1 do
          if Display.GlyphMask(WideChar(Ord('0') + I)) = Display.GlyphMask(WideChar(Ord('0') + J)) then
            raise Exception.Create('Indistinguishable numeric glyphs');
      if Kind IN [gsdFourteen, gsdSixteen] then
        for C:='A' to 'Z' do
          if (Display.GlyphMask(C) = 0) OR (Display.GlyphMask(C) <> Display.GlyphMask(WideChar(Ord(C) + 32))) then
            raise Exception.Create('Missing alphanumeric glyph');
    end;
    Check(True, 'Digits remain distinct and 14/16 segment layouts cover A-Z in either case');
    Display.DisplayType:=gsdNine;
    Check(Display.GlyphMask('+') = gsmMiddleLeft OR gsmMiddleRight OR gsmCenterUpper OR gsmCenterLower,
      'Nine-segment plus uses the two centre vertical bars');
    Display.DisplayType:=gsdSeven;
    Check(Display.GlyphMask('K') = 0, 'Unavailable seven-segment letters render blank');
    Display.DigitCount:=2;
    Display.Text:='1.2';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(NOT Display.Overflow AND (Canvas.Dots = 1) AND (Canvas.Polygons = 7),
      'Decimal point attaches to its preceding cell');
    Display.Text:='12.';
    Check(NOT Display.Overflow, 'A trailing decimal fits an otherwise full display');
    Display.Text:='.1';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(NOT Display.Overflow AND (Canvas.Dots = 1), 'Leading decimal occupies a blank cell');
    Display.Text:='123';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Display.Overflow AND (Canvas.Polygons = 2), 'Overflow shows dashes rather than truncating a value');
    Display.DigitCount:=8;
    Display.Text:='12:34:56';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(NOT Display.Overflow AND (Canvas.Dots = 4), 'Clock colons produce two dots each and consume a cell');
    Display.DigitCount:=2;
    Display.Text:='1';
    Display.TextHorizontalAlign:=ghtaLeft;
    Canvas.Reset;
    Display.Paint(Canvas);
    FirstX:=Canvas.FirstX;
    Display.TextHorizontalAlign:=ghtaRight;
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.FirstX > FirstX + 10, 'Text alignment positions the occupied cells');
    Display.Text:='';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check((Canvas.Polygons = 0) AND (Canvas.Dots = 0), 'Empty text leaves no lit segments');
    Display.ShowInactive:=True;
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.Polygons = 14, 'Inactive display retains the configured number of cells');
    Display.ShowInactive:=False;
    Display.Text:='8';
    Display.Brightness:=0;
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.LastColor.R = Display.DisplayColor.R, 'Zero brightness extinguishes active segments');
    Display.Brightness:=1;
    Display.Enabled:=False;
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.LastColor.R < Display.ActiveColor.R, 'Disabled display visibly dims its segments');
    for I:=0 to 24 do
    begin
      Display.Bounds:=GuiRect(0, 0, I, I);
      Display.Paint(Canvas);
    end;
    Check(Canvas.Depth = 0, 'Tiny and empty controls balance clipping without invalid geometry');
    Rejected:=False;
    try
      Display.DigitCount:=0;
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected AND (Display.DigitCount = 2), 'Invalid cell count is rejected without changing state');
    Rejected:=False;
    try
      Display.Brightness:=NaN;
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected AND (Display.Brightness = 1), 'Non-finite brightness is rejected');
    Rejected:=False;
    try
      Display.SegmentThickness:=0.5;
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected, 'Thickness stays within usable segment geometry');
    Canvas.Reset;
    Canvas.FallbackPolygon;
    Check(Canvas.Calls = 10, 'Non-SDL canvases can fill convex segments through the default implementation');
  finally
    Canvas.Free;
    Display.Free;
  end;
end;

procedure TestLEDMatrix;
var
  Display: TGuiLEDMatrix;
  Canvas: TProbeCanvas;
  Glyph: TGuiLEDGlyph;
  I, J, Bits: Integer;
  Rejected: Boolean;
begin
  Display:=TGuiLEDMatrix.Create;
  Canvas:=TProbeCanvas.Create;
  try
    Check((Display.TextColumns = 0) AND NOT Display.Overflow AND NOT Display.AutoScroll, 'Empty LED display');
    for I:=33 to 126 do
    begin
      Glyph:=Display.GlyphRows(I);
      Bits:=0;
      for J:=0 to 6 do Bits:=Bits OR Glyph[J];
      if (Bits = 0) OR (Bits > 31) then raise Exception.Create('Invalid LED glyph ' + IntToStr(I));
    end;
    Check(True, 'Every printable ASCII symbol fits a five by seven cell');
    Glyph:=Display.GlyphRows(Ord('A'));
    Check((Glyph[0] = 14) AND (Glyph[3] = 31) AND (Glyph[6] = 17), 'Uppercase A has a crossbar');
    Glyph:=Display.GlyphRows(Ord('a'));
    Check(Glyph[0] = 0, 'Lowercase letters use their own glyphs');
    Display.ColumnCount:=11;
    Display.Text:='AB';
    Check((Display.TextColumns = 11) AND NOT Display.Overflow, 'Text has one spacer column between glyphs');
    Display.Caption:='ABC';
    Check(Display.Overflow AND (Display.TextColumns = 17), 'Changing Caption rebuilds the column cache');
    Display.Text:=String(UTF8Encode(UnicodeString('e' + #$0301 + #$D83D#$DC69#$200D#$D83D#$DCBB)));
    Check(Display.TextColumns = 11, 'Combining marks and joined emoji each stay with their grapheme');
    Display.Text:='';
    Display.Glow:=0;
    Display.ShowInactive:=False;
    Display.Paint(Canvas);
    Check((Display.TextColumns = 0) AND (Canvas.Dots = 0), 'Clearing the matrix removes previous glyphs');
    Display.Text:='A';
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.Dots = 18, 'Only lit LEDs are painted for the letter A');
    Display.LampTest:=True;
    Canvas.Reset;
    Display.Paint(Canvas);
    Check(Canvas.Dots = 77, 'Lamp test lights every LED including the spacer');
    for I:=0 to 32 do
    begin
      Display.Bounds:=GuiRect(0, 0, I, I);
      Display.Paint(Canvas);
    end;
    Check(Canvas.Depth = 0, 'Tiny matrices balance clipping');
    for I:=0 to 6 do
    begin
      Rejected:=False;
      try
        case I of
          0: Display.ColumnCount:=0;
          1: Display.ColumnCount:=1025;
          2: Display.Glow:=NaN;
          3: Display.DotSize:=0;
          4: Display.Brightness:=1.1;
          5: Display.ScrollSpeed:=-1;
          6: Display.Text:=StringOfChar('x', 4097);
        end;
      except
        on E: EArgumentException do Rejected:=True;
      end;
      Check(Rejected, 'LED matrix rejects invalid value ' + IntToStr(I));
    end;
  finally
    Canvas.Free;
    Display.Free;
  end;
end;

begin
  try
    TestLEDMatrix;
    TestDisplays;
    WriteLn('Segment display tests passed.');
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
