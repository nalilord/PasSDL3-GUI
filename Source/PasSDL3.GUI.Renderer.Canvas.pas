unit PasSDL3.GUI.Renderer.Canvas;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Diagnostics, PasSDL3.GUI.Types;

type
  TGuiCaretPositions = array of TGuiFloat;

  TGuiTextRow = record
  private
    FStartIndex: Integer;
    FTextLength: Integer;
    FWidth: TGuiFloat;
    FCaretX: TGuiCaretPositions;
  public
    property StartIndex: Integer read FStartIndex write FStartIndex;
    property TextLength: Integer read FTextLength write FTextLength;
    property Width: TGuiFloat read FWidth write FWidth;
    property CaretX: TGuiCaretPositions read FCaretX write FCaretX;
  end;
  TGuiTextRows = array of TGuiTextRow;

  TGuiFillSpan = record
  private
    FBounds: TGuiRect;
    FColor: TGuiColor;
  public
    property Bounds: TGuiRect read FBounds write FBounds;
    property Color: TGuiColor read FColor write FColor;
  end;

  TGuiPixels = array of TGuiColor;
  TGuiCanvas = class;

  { Accumulate coverage once per output pixel. Overlapping segments in a
    polyline share their joins, even for traces thinner than one pixel. }
  TGuiStrokeLayer = record
  private
    FCanvas: TGuiCanvas;
    FPixels: TGuiPixels;
    FLeft, FTop, FWidth, FHeight: Integer;
    FSX, FSY: TGuiFloat;
    procedure Cover(X, Y: Integer; ACoverage: TGuiFloat; const AColor: TGuiColor);
  public
    procedure Init(ACanvas: TGuiCanvas; const ABounds: TGuiRect);
    procedure Line(const A, B: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
    procedure Arc(const ACenter: TGuiPoint; ARadius, AStart, AStop, AWidth: TGuiFloat; const AColor: TGuiColor);
    procedure Paint;
  end;

  { A canvas invalidates its outstanding uploads before releasing the renderer. }
  TGuiPixelImage = class
  private
    FCanvas: TGuiCanvas;
    FNext, FPrevious: TGuiPixelImage;
  protected
    procedure ReleaseTexture; virtual; abstract;
  public
    constructor Create(ACanvas: TGuiCanvas);
    destructor Destroy; override;
    procedure Draw(const ADest: TGuiRect); virtual; abstract;
    function UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean; virtual;
    property Canvas: TGuiCanvas read FCanvas;
  end;

  TGuiCanvas = class
  private
    FUploads, FDither: TGuiPixelImage;
    FDitherLight, FDitherDark: TGuiColor;
    FFontName: String;
    FPixelFontScale: Integer;
    FFrameStats: TGuiFrameStats;
    procedure DrawNineSlice(const ADrawable: TGuiDrawable; const ARect: TGuiRect);
    procedure PaintRounded(const ARect: TGuiRect; ARadius, AWidth: TGuiFloat; const AColor, AEndColor: TGuiColor;
      AGradient: Boolean; ATail: TGuiFloat = 0);
  protected
    procedure FillSpans(const ASpans: array of TGuiFillSpan; ACount: Integer); virtual;
    { Draw a standalone sprite whose filtered edges must stay inside its atlas region. }
    procedure DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); virtual;
  public
    destructor Destroy; override;
    { Drop renderer-owned uploads. Live images remain safe to free and their
      Canvas becomes nil, so controls can upload fresh pixels next frame. }
    procedure ReleaseUploads;
    function OutputScale: TGuiSize; virtual;
    function ReadTexture(ATexture: TGuiTexture; out AWidth, AHeight: Integer; out APixels: TGuiPixels): Boolean; virtual;
    function UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage; virtual;
    property FrameStats: TGuiFrameStats read FFrameStats write FFrameStats;
    property FontName: String read FFontName write FFontName;
    property PixelFontScale: Integer read FPixelFontScale write FPixelFontScale;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); virtual; abstract;
    procedure FillDither(const R: TGuiRect; const ALight, ADark: TGuiColor);
    procedure FillColorDisc(const ACenter: TGuiPoint; ARadius: TGuiFloat; const ACore: TGuiColor; const ARim: array of TGuiColor); virtual;
    { Clockwise radians from twelve o'clock, centered at Angle. }
    procedure FillRingSector(const Center: TGuiPoint; Inner, Outer, Angle, Sweep: TGuiFloat; const Color: TGuiColor);
    procedure FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor); virtual;
    procedure DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat; const AColor: TGuiColor); virtual; abstract;
    procedure FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor); virtual;
    procedure DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor); virtual;
    procedure FillRoundedRect(const ARect: TGuiRect; ARadius: TGuiFloat; const AColor: TGuiColor); virtual;
    procedure FillRoundedGradient(const ARect: TGuiRect; ARadius: TGuiFloat; const ATop, ABottom: TGuiColor); virtual;
    procedure DrawRoundedBorder(const ARect: TGuiRect; ARadius, AWidth: TGuiFloat; const AColor: TGuiColor); virtual;
    { A negative tail replaces the upper left corner, a positive one the upper right. }
    procedure DrawBubble(const ARect: TGuiRect; ARadius, ATail: TGuiFloat; const AFill, ABorder: TGuiColor);
    procedure DrawSurface(const ADrawable: TGuiDrawable; const ARect: TGuiRect; ARadius: TGuiFloat); virtual;
    procedure DrawCheckMark(const ARect: TGuiRect; const AColor: TGuiColor); virtual;
    procedure DrawResetArrow(const ARect: TGuiRect; const AColor: TGuiColor); virtual;
    procedure DrawChevron(const ARect: TGuiRect; const AColor: TGuiColor; AUp: Boolean = False); virtual;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); virtual; abstract;
    procedure DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); virtual;
    procedure DrawBrush(const ABrush: TGuiBrush; const ARect: TGuiRect); virtual;
    procedure DrawDrawable(const ADrawable: TGuiDrawable; const ARect: TGuiRect); virtual;
    procedure DrawDrawableTinted(const ADrawable: TGuiDrawable; const ARect: TGuiRect; const ATint: TGuiColor); virtual;
    procedure DrawDrawableOpacity(const ADrawable: TGuiDrawable; const ARect: TGuiRect; AOpacity: TGuiFloat); virtual;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor; AHorizontalAlign: TGuiHorizontalTextAlign = ghtaLeft;
      AVerticalAlign: TGuiVerticalTextAlign = gvtaCenter); virtual; abstract;
    function MeasureText(const AText: String): TGuiSize; virtual;
    function FitCaption(const AText: String; AWidth: TGuiFloat): String;
    function TextMetricsKey: String; virtual;
    procedure PushClipRect(const ARect: TGuiRect); virtual; abstract;
    procedure PopClipRect; virtual; abstract;
  end;

{ Preserves source offsets and hard line breaks. A nil canvas uses an eight-unit
  character estimate until real font metrics are available. }
function GuiLayoutText(ACanvas: TGuiCanvas; const AText: String;
  AWidth: TGuiFloat; AWrap: Boolean): TGuiTextRows;

implementation

uses SysUtils, Math, PasSDL3.GUI.Text, PasSDL3.GUI.Grapheme;

procedure TGuiStrokeLayer.Init(ACanvas: TGuiCanvas; const ABounds: TGuiRect);
var Scale: TGuiSize;
begin
  FCanvas:=ACanvas;
  FPixels:=nil;
  Scale:=ACanvas.OutputScale;
  FSX:=Scale.Width;
  FSY:=Scale.Height;
  if (FSX <= 0) OR (FSY <= 0) OR (ABounds.Width <= 0) OR (ABounds.Height <= 0) then Exit;
  FLeft:=Floor(ABounds.Left * FSX);
  FTop:=Floor(ABounds.Top * FSY);
  FWidth:=Ceil((ABounds.Left + ABounds.Width) * FSX) - FLeft;
  FHeight:=Ceil((ABounds.Top + ABounds.Height) * FSY) - FTop;
  if Int64(FWidth) * FHeight <= 4194304 then SetLength(FPixels, FWidth * FHeight);
end;

procedure TGuiStrokeLayer.Cover(X, Y: Integer; ACoverage: TGuiFloat; const AColor: TGuiColor);
var I, Alpha: Integer;
begin
  if ACoverage <= 0 then Exit;
  I:=Y * FWidth + X;
  Alpha:=Round(Min(1, ACoverage) * AColor.A);
  if Alpha < FPixels[I].A then
  begin
    // Keep a single coverage at joins. A partial band end tints the track below it.
    if (FPixels[I].R <> AColor.R) OR (FPixels[I].G <> AColor.G) OR (FPixels[I].B <> AColor.B) then
    begin
      Alpha:=FPixels[I].A;
      FPixels[I]:=GuiMixColor(FPixels[I], AColor, Min(1, ACoverage));
      FPixels[I].A:=Alpha;
    end;
    Exit;
  end;
  FPixels[I]:=AColor;
  FPixels[I].A:=Alpha;
end;

procedure TGuiStrokeLayer.Line(const A, B: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
var X, Y, X1, X2, Y1, Y2: Integer;
    AX, AY, DX, DY, L, T, U, V, D, Half, Edge, Limit, Pad: TGuiFloat;
begin
  if (AWidth <= 0) OR (AColor.A = 0) then Exit;
  if Length(FPixels) = 0 then
  begin
    FCanvas.DrawLine(A, B, AWidth, AColor);
    Exit;
  end;
  AX:=A.X * FSX - FLeft - 0.5;
  AY:=A.Y * FSY - FTop - 0.5;
  DX:=(B.X - A.X) * FSX;
  DY:=(B.Y - A.Y) * FSY;
  L:=Hypot(DX, DY);
  if L < 0.0001 then Exit;
  Half:=AWidth * Hypot(DY * FSX, DX * FSY) / (2 * L);
  Edge:=Half + 0.5;
  Limit:=Min(1, 2 * Half);
  X1:=Max(0, Ceil(AX + Min(0, DX) - Edge));
  X2:=Min(FWidth - 1, Floor(AX + Max(0, DX) + Edge));
  DX:=DX / L;
  DY:=DY / L;
  Pad:=Edge / Max(0.00001, Abs(DX));
  for X:=X1 to X2 do
  begin
    U:=X - AX;
    Y1:=Max(0, Ceil(AY + Min(0, DY * L) - Edge));
    Y2:=Min(FHeight - 1, Floor(AY + Max(0, DY * L) + Edge));
    if Abs(DX) > 0.00001 then
    begin
      V:=AY + U * DY / DX;
      Y1:=Max(Y1, Ceil(V - Pad));
      Y2:=Min(Y2, Floor(V + Pad));
    end;
    for Y:=Y1 to Y2 do
    begin
      V:=Y - AY;
      T:=U * DX + V * DY;
      if T < 0 then D:=Hypot(U, V)
      else if T > L then D:=Hypot(U - DX * L, V - DY * L)
      else D:=Abs(U * DY - V * DX);
      Cover(X, Y, Min(Limit, Edge - D), AColor);
    end;
  end;
end;

procedure TGuiStrokeLayer.Arc(const ACenter: TGuiPoint; ARadius, AStart, AStop, AWidth: TGuiFloat; const AColor: TGuiColor);
var X, Y, I, Steps: Integer;
    CX, CY, U, V, D, R, Half, Outer, Inner, Sweep, Angle, Start, Scale, Coverage: TGuiFloat;
    A, B: TGuiPoint;
begin
  if (ARadius <= 0) OR (AWidth <= 0) OR (AColor.A = 0) OR (AStart = AStop) then Exit;
  Start:=DegToRad(AStart);
  Sweep:=DegToRad(AStop - AStart);
  if Length(FPixels) = 0 then
  begin
    Steps:=Max(1, Ceil(Abs(Sweep) * 16));
    A:=GuiPoint(ACenter.X + ARadius * Cos(Start), ACenter.Y - ARadius * Sin(Start));
    for I:=1 to Steps do
    begin
      Angle:=Start + Sweep * I / Steps;
      B:=GuiPoint(ACenter.X + ARadius * Cos(Angle), ACenter.Y - ARadius * Sin(Angle));
      FCanvas.DrawLine(A, B, AWidth, AColor);
      A:=B;
    end;
    Exit;
  end;
  CX:=ACenter.X * FSX - FLeft - 0.5;
  CY:=ACenter.Y * FSY - FTop - 0.5;
  Scale:=Min(FSX, FSY);
  R:=ARadius * Scale;
  Half:=AWidth * Scale / 2;
  Inner:=Sqr(Max(0, R - Half - 0.5));
  Outer:=Sqr(R + Half + 0.5);
  for Y:=0 to FHeight - 1 do
  begin
    V:=(CY - Y) * Scale / FSY;
    if Sqr(V) > Outer then Continue;
    for X:=0 to FWidth - 1 do
    begin
      U:=(X - CX) * Scale / FSX;
      D:=Sqr(U) + Sqr(V);
      if (D < Inner) OR (D > Outer) then Continue;
      Coverage:=Min(Half * 2, Half + 0.5 - Abs(Sqrt(D) - R));
      if Abs(Sweep) < 2 * Pi then
      begin
        // Measure the flat ends in pixels, including arcs that cross zero degrees.
        Angle:=ArcTan2(V, U) - Start - Sweep / 2;
        Angle:=Abs(Angle - Round(Angle / (2 * Pi)) * (2 * Pi));
        Coverage:=Min(Coverage, 0.5 + (Abs(Sweep) / 2 - Angle) * R);
      end;
      Cover(X, Y, Coverage, AColor);
    end;
  end;
end;

procedure TGuiStrokeLayer.Paint;
var Spans: array[0..127] of TGuiFillSpan;
    X, Y, I, N, First: Integer;
    C: TGuiColor;
begin
  if Length(FPixels) = 0 then Exit;
  N:=0;
  I:=0;
  for Y:=0 to FHeight - 1 do
  begin
    X:=0;
    while X < FWidth do
    begin
      if FPixels[I].A = 0 then
      begin
        Inc(X);
        Inc(I);
        Continue;
      end;
      C:=FPixels[I];
      First:=X;
      repeat
        Inc(X);
        Inc(I);
      until (X = FWidth) OR NOT CompareMem(@FPixels[I], @C, SizeOf(C));
      Spans[N].Bounds:=GuiRect((FLeft + First) / FSX, (FTop + Y) / FSY, (X - First) / FSX, 1 / FSY);
      Spans[N].Color:=C;
      Inc(N);
      if N = Length(Spans) then
      begin
        FCanvas.FillSpans(Spans, N);
        N:=0;
      end;
    end;
  end;
  if N > 0 then FCanvas.FillSpans(Spans, N);
end;

constructor TGuiPixelImage.Create(ACanvas: TGuiCanvas);
begin
  inherited Create;
  FCanvas:=ACanvas;
  FNext:=ACanvas.FUploads;
  if Assigned(FNext) then FNext.FPrevious:=Self;
  ACanvas.FUploads:=Self;
end;

function TGuiPixelImage.UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean;
begin
  Result:=False;
end;

function TGuiCanvas.OutputScale: TGuiSize;
begin
  Result:=GuiSize(1, 1);
end;

destructor TGuiPixelImage.Destroy;
begin
  if Assigned(FCanvas) then
  begin
    ReleaseTexture;
    if Assigned(FPrevious) then FPrevious.FNext:=FNext else FCanvas.FUploads:=FNext;
    if Assigned(FNext) then FNext.FPrevious:=FPrevious;
  end;
  inherited;
end;

procedure TGuiCanvas.ReleaseUploads;
var Image: TGuiPixelImage;
begin
  FreeAndNil(FDither);
  while Assigned(FUploads) do
  begin
    Image:=FUploads;
    FUploads:=Image.FNext;
    Image.ReleaseTexture;
    Image.FCanvas:=nil;
    Image.FPrevious:=nil;
    Image.FNext:=nil;
  end;
end;

destructor TGuiCanvas.Destroy;
begin
  ReleaseUploads;
  inherited;
end;

procedure TGuiCanvas.FillDither(const R: TGuiRect; const ALight, ADark: TGuiColor);
const Tile = 64;
var
  Pixels: TGuiPixels;
  X, Y, I: Integer;
begin
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  { Cache one even-sized tile per canvas. Keep its pixels at logical size
    and clip the last tile instead of resampling the pattern. }
  if NOT Assigned(FDither) OR NOT CompareMem(@FDitherLight, @ALight, SizeOf(TGuiColor)) OR
    NOT CompareMem(@FDitherDark, @ADark, SizeOf(TGuiColor)) then
  begin
    FreeAndNil(FDither);
    FDitherLight:=ALight;
    FDitherDark:=ADark;
    SetLength(Pixels, Tile * Tile);
    for I:=0 to High(Pixels) do
      if Odd(I + I DIV Tile) then Pixels[I]:=ALight else Pixels[I]:=ADark;
    FDither:=UploadPixels(Tile, Tile, Pixels);
  end;
  PushClipRect(R);
  try
    if Assigned(FDither) then
    begin
      for Y:=0 to Ceil(R.Height / Tile) - 1 do
        for X:=0 to Ceil(R.Width / Tile) - 1 do
          FDither.Draw(GuiRect(R.Left + X * Tile, R.Top + Y * Tile, Tile, Tile));
    end else
    begin
      FillRect(R, ALight);
      for Y:=0 to Ceil(R.Height) - 1 do
        for X:=0 to (Ceil(R.Width) - 1) DIV 2 do
          FillRect(GuiRect(R.Left + X * 2 + Ord(Odd(Y)), R.Top + Y, 1, 1), ADark);
    end;
  finally
    PopClipRect;
  end;
end;

function TGuiCanvas.ReadTexture(ATexture: TGuiTexture; out AWidth, AHeight: Integer; out APixels: TGuiPixels): Boolean;
begin
  AWidth:=0;
  AHeight:=0;
  APixels:=nil;
  Result:=False;
end;

function TGuiCanvas.UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage;
begin
  Result:=nil;
end;


procedure TGuiCanvas.FillColorDisc(const ACenter: TGuiPoint; ARadius: TGuiFloat; const ACore: TGuiColor; const ARim: array of TGuiColor);
var X, Y, I: Integer;
    T, D: Double;
    C: TGuiColor;
begin
  if (Length(ARim) < 3) OR (ARadius < 1) then Exit;
  for Y:=-Trunc(ARadius) to Trunc(ARadius) do
    for X:=-Trunc(ARadius) to Trunc(ARadius) do
    begin
      D:=Hypot(X, Y) / ARadius;
      if D > 1 then Continue;
      T:=ArcTan2(Y, X) * Length(ARim) / (2 * Pi);
      if T < 0 then T:=T + Length(ARim);
      I:=Floor(T) MOD Length(ARim);
      C:=GuiMixColor(ARim[I], ARim[(I + 1) MOD Length(ARim)], Frac(T));
      FillRect(GuiRect(ACenter.X + X, ACenter.Y + Y, 1, 1), GuiMixColor(ACore, C, D));
    end;
end;

{ Clip each horizontal chord to both rays, then cut out the hub. This
  keeps each edge on the pixel grid without cracks between triangles. }
procedure TGuiCanvas.FillRingSector(const Center: TGuiPoint; Inner, Outer, Angle, Sweep: TGuiFloat; const Color: TGuiColor);
var Row, N, X, Y: Integer;
    Left, Right, Offset, Hole, A, B, CA, CB, SA, SB: Double;
    Spans: array[0..127] of TGuiFillSpan;
  procedure Span(L, U: Double);
  var First, Last: Integer;
  begin
    First:=Round(L);
    Last:=Round(U);
    if Last <= First then Exit;
    Spans[N].Bounds:=GuiRect(X + First, Y + Row, Last - First, 1);
    Spans[N].Color:=Color;
    Inc(N);
    if N = Length(Spans) then
    begin
      FillSpans(Spans, N);
      N:=0;
    end;
  end;
begin
  if (Inner < 0) OR (Outer <= Inner) OR (Sweep <= 0) OR (Color.A = 0) then Exit;
  if (Sweep > Pi + 0.00001) AND (Sweep < 2 * Pi - 0.00001) then
  begin
    FillRingSector(Center, Inner, Outer, Angle - Sweep / 4, Sweep / 2, Color);
    FillRingSector(Center, Inner, Outer, Angle + Sweep / 4, Sweep / 2, Color);
    Exit;
  end;
  A:=Angle - Sweep / 2;
  B:=Angle + Sweep / 2;
  CA:=Cos(A);
  CB:=Cos(B);
  SA:=Sin(A);
  SB:=Sin(B);
  X:=Round(Center.X);
  Y:=Round(Center.Y);
  N:=0;
  for Row:=-Round(Outer) to Round(Outer) - 1 do
  begin
    Offset:=Row + 0.5;
    Right:=Sqrt(Max(0.0, Sqr(Outer) - Sqr(Offset)));
    Left:=-Right;
    if Sweep <= Pi + 0.00001 then
    begin
      if CA > 0.00001 then Left:=Max(Left, -SA * Offset / CA)
      else if CA < -0.00001 then Right:=Min(Right, -SA * Offset / CA)
      else if SA * Offset < 0 then Continue;
      if CB > 0.00001 then Right:=Min(Right, -SB * Offset / CB)
      else if CB < -0.00001 then Left:=Max(Left, -SB * Offset / CB)
      else if SB * Offset > 0 then Continue;
    end;
    if Right <= Left then Continue;
    if Abs(Offset) >= Inner then Span(Left, Right)
    else
    begin
      Hole:=Sqrt(Sqr(Inner) - Sqr(Offset));
      Span(Left, Min(-Hole, Right));
      Span(Max(Hole, Left), Right);
    end;
  end;
  if N > 0 then FillSpans(Spans, N);
end;

procedure TGuiCanvas.FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor);
var I, J, Row, Rows: Integer;
    Top, Bottom, Left, Right, Y, X, Step: TGuiFloat;
begin
  if (Length(APoints) < 3) OR (AColor.A = 0) then Exit;
  if Length(APoints) > 64 then raise EArgumentException.Create('Convex polygon supports up to 64 points');
  Top:=APoints[0].Y;
  Bottom:=Top;
  for I:=0 to High(APoints) do
  begin
    if IsNan(APoints[I].X) OR IsNan(APoints[I].Y) OR IsInfinite(APoints[I].X) OR IsInfinite(APoints[I].Y) then
      raise EArgumentException.Create('Polygon coordinates must be finite');
    Top:=Min(Top, APoints[I].Y);
    Bottom:=Max(Bottom, APoints[I].Y);
  end;
  if Bottom <= Top then Exit;
  Rows:=Round(Min(4096, Ceil(Min(4096, Bottom - Top))));
  Step:=(Bottom - Top) / Rows;
  for Row:=0 to Rows - 1 do
  begin
    Y:=Top + (Row + 0.5) * Step;
    Left:=MaxSingle;
    Right:=-MaxSingle;
    J:=High(APoints);
    for I:=0 to High(APoints) do
    begin
      if ((APoints[I].Y <= Y) AND (APoints[J].Y > Y)) OR ((APoints[J].Y <= Y) AND (APoints[I].Y > Y)) then
      begin
        X:=APoints[I].X + (Y - APoints[I].Y) * (APoints[J].X - APoints[I].X) / (APoints[J].Y - APoints[I].Y);
        Left:=Min(Left, X);
        Right:=Max(Right, X);
      end;
      J:=I;
    end;
    if Right > Left then FillRect(GuiRect(Left, Top + Row * Step, Right - Left, Step), AColor);
  end;
end;

function GuiLayoutText(ACanvas: TGuiCanvas; const AText: String;
  AWidth: TGuiFloat; AWrap: Boolean): TGuiTextRows;
var
  StartIndex, StopIndex, Index, NextIndex, LastBreak, RowEnd, RowCount: Integer;
  Graphemes: TGuiGraphemeMap;
  function WidthOf(AStart, AEnd: Integer): TGuiFloat;
  var P: Integer;
  begin
    if Assigned(ACanvas) then Result:=ACanvas.MeasureText(Copy(AText, AStart + 1, AEnd - AStart)).Width
    else
    begin
      Result:=0;
      P:=AStart;
      while P < AEnd do
      begin
        Result:=Result + 8;
        P:=Graphemes.Next(AText, P);
      end;
    end;
  end;
  procedure AddRow(AStart, AEnd: Integer);
  var P, N, J: Integer;
  X: TGuiFloat;
  begin
    if RowCount = Length(Result) then SetLength(Result, Max(8, RowCount * 2));
    Result[RowCount].FStartIndex:=AStart;
    Result[RowCount].FTextLength:=AEnd - AStart;
    SetLength(Result[RowCount].FCaretX, AEnd - AStart + 1);
    Result[RowCount].FCaretX[0]:=0;
    P:=AStart;
    while P < AEnd do
    begin
      N:=Min(AEnd, Graphemes.Next(AText, P));
      X:=WidthOf(AStart, N);
      for J:=P + 1 to N - 1 do
        Result[RowCount].FCaretX[J - AStart]:=Result[RowCount].FCaretX[P - AStart];
      Result[RowCount].FCaretX[N - AStart]:=X;
      P:=N;
    end;
    Result[RowCount].FWidth:=Result[RowCount].FCaretX[AEnd - AStart];
    Inc(RowCount);
  end;
begin
  Result:=nil;
  RowCount:=0;
  StartIndex:=0;
  AWidth:=Max(1, AWidth);
  repeat
    StopIndex:=StartIndex;
    while (StopIndex < Length(AText)) AND (AText[StopIndex + 1] <> #10) AND
      (AText[StopIndex + 1] <> #13) do Inc(StopIndex);
    if (NOT AWrap) OR (StartIndex = StopIndex) then AddRow(StartIndex, StopIndex)
    else
      while StartIndex < StopIndex do
      begin
        Index:=StartIndex;
        LastBreak:=-1;
        while Index < StopIndex do
        begin
          NextIndex:=Min(StopIndex, Graphemes.Next(AText, Index));
          if (Index > StartIndex) AND (WidthOf(StartIndex, NextIndex) > AWidth) then Break;
          Index:=NextIndex;
          if AText[Index] IN [' ', #9] then LastBreak:=Index;
        end;
        RowEnd:=Index;
        if (Index < StopIndex) AND (LastBreak > StartIndex) then RowEnd:=LastBreak;
        AddRow(StartIndex, RowEnd);
        StartIndex:=RowEnd;
      end;
    StartIndex:=StopIndex + 1;
    if (StopIndex + 1 < Length(AText)) AND (AText[StopIndex + 1] = #13) AND
      (AText[StopIndex + 2] = #10) then Inc(StartIndex);
  until StartIndex > Length(AText);
  SetLength(Result, RowCount);
end;

function TGuiCanvas.TextMetricsKey: String;
begin
  Result:=FontName;
end;

procedure TGuiCanvas.FillSpans(const ASpans: array of TGuiFillSpan; ACount: Integer);
var
  I: Integer;
begin
  for I:=0 to ACount - 1 do FillRect(ASpans[I].Bounds, ASpans[I].Color);
end;

procedure TGuiCanvas.PaintRounded(const ARect: TGuiRect; ARadius, AWidth: TGuiFloat; const AColor, AEndColor: TGuiColor;
  AGradient: Boolean; ATail: TGuiFloat);
var
  Row, Count: Integer;
  Spans: array[0..127] of TGuiFillSpan;
  Y, H, Inset, InnerInset, InnerRadius, InnerY, TopHeight: TGuiFloat;
  LEdge, REdge, LInner, RInner: TGuiFloat;
  RowColor: TGuiColor;

  procedure AddSpan(const ABounds: TGuiRect; const AColor: TGuiColor);
  begin
    Spans[Count].Bounds:=ABounds;
    Spans[Count].Color:=AColor;
    Inc(Count);
    if Count = Length(Spans) then
    begin
      FillSpans(Spans, Count);
      Count:=0;
    end;
  end;

  function CurveInset(AY, AHeight, AR: TGuiFloat): TGuiFloat;
  var D: TGuiFloat;
  begin
    D:=Max(0, AR - Min(AY, AHeight - AY));
    Result:=AR - Sqrt(Max(0, AR * AR - D * D));
  end;

  procedure Span(ALeft, ARight: TGuiFloat);
  var L, R: Integer;
  C: TGuiColor;
  begin
    if ARight <= ALeft then Exit;
    L:=Floor(ALeft);
    R:=Floor(ARight);
    C:=RowColor;
    if L = R then
    begin
      C.A:=Round(RowColor.A * (ARight - ALeft));
      AddSpan(GuiRect(L, Y, 1, H), C);
      Exit;
    end;
    if ALeft > L then
    begin
      C.A:=Round(RowColor.A * (L + 1 - ALeft));
      AddSpan(GuiRect(L, Y, 1, H), C);
      Inc(L);
    end;
    if R > L then AddSpan(GuiRect(L, Y, R - L, H), RowColor);
    C.A:=Round(RowColor.A * (ARight - R));
    if C.A > 0 then AddSpan(GuiRect(R, Y, 1, H), C);
  end;

begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) OR ((AColor.A = 0) AND (AEndColor.A = 0)) then Exit;
  ARadius:=Max(0, Min(ARadius, Min(ARect.Width, ARect.Height) / 2));
  InnerRadius:=Max(0, ARadius - AWidth);
  TopHeight:=Max(Max(ARadius, AWidth), Abs(ATail));
  Count:=0;
  Row:=0;
  RowColor:=AColor;
  while Row < Ceil(ARect.Height) do
  begin
    Y:=ARect.Top + Row;
    H:=Min(1, ARect.Height - Row);
    { Batch straight middle sections; large panels cost only corner scanlines. }
    if (NOT AGradient) AND (Row >= Ceil(TopHeight)) AND
      (Row < Floor(ARect.Height - Max(ARadius, AWidth))) then
      H:=Floor(ARect.Height - Max(ARadius, AWidth)) - Row;
    if AGradient then RowColor:=GuiMixColor(AColor, AEndColor, Row / Max(1, ARect.Height - 1));
    Inset:=CurveInset(Row + H / 2, ARect.Height, ARadius);
    LEdge:=Inset;
    REdge:=Inset;
    InnerY:=Row + H / 2 - AWidth;
    if (AWidth > 0) AND (InnerY > 0) AND (InnerY < ARect.Height - 2 * AWidth) AND (ARect.Width > 2 * AWidth) then
      InnerInset:=AWidth + CurveInset(InnerY, ARect.Height - 2 * AWidth, InnerRadius)
    else InnerInset:=-1;
    LInner:=InnerInset;
    RInner:=InnerInset;
    if (ATail <> 0) AND (Row < TopHeight) then
    begin
      { The 45-degree edge meets the straight side at the tail depth.
        Offset its inner edge along the normal to keep a uniform stroke. }
      Inset:=Min(0, Row + H / 2 - Abs(ATail));
      if ATail < 0 then
      begin
        LEdge:=Inset;
        LInner:=Min(AWidth, Inset + AWidth * Sqrt(2));
      end
      else
      begin
        REdge:=Inset;
        RInner:=Min(AWidth, Inset + AWidth * Sqrt(2));
      end;
    end;
    if InnerInset < 0 then Span(ARect.Left + LEdge, ARect.Left + ARect.Width - REdge)
    else
    begin
      Span(ARect.Left + LEdge, ARect.Left + LInner);
      Span(ARect.Left + ARect.Width - RInner, ARect.Left + ARect.Width - REdge);
    end;
    Inc(Row, Ceil(H));
  end;
  if Count > 0 then FillSpans(Spans, Count);
end;

procedure TGuiCanvas.FillRoundedRect(const ARect: TGuiRect; ARadius: TGuiFloat; const AColor: TGuiColor);
begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) OR (AColor.A = 0) then Exit;
  if ARadius <= 0 then FillRect(ARect, AColor)
  else PaintRounded(ARect, ARadius, 0, AColor, AColor, False);
end;

procedure TGuiCanvas.FillRoundedGradient(const ARect: TGuiRect; ARadius: TGuiFloat; const ATop, ABottom: TGuiColor);
begin
  if (ATop.R = ABottom.R) AND (ATop.G = ABottom.G) AND (ATop.B = ABottom.B) AND (ATop.A = ABottom.A) then
    FillRoundedRect(ARect, ARadius, ATop)
  else PaintRounded(ARect, ARadius, 0, ATop, ABottom, True);
end;

procedure TGuiCanvas.DrawRoundedBorder(const ARect: TGuiRect; ARadius, AWidth: TGuiFloat; const AColor: TGuiColor);
begin
  if (AWidth <= 0) OR (ARect.Width <= 0) OR (ARect.Height <= 0) OR (AColor.A = 0) then Exit;
  if ARadius <= 0 then DrawBorder(ARect, AWidth, AColor)
  else PaintRounded(ARect, ARadius, AWidth, AColor, AColor, False);
end;

procedure TGuiCanvas.DrawBubble(const ARect: TGuiRect; ARadius, ATail: TGuiFloat; const AFill, ABorder: TGuiColor);
begin
  if ATail = 0 then
  begin
    FillRoundedRect(ARect, ARadius, AFill);
    DrawRoundedBorder(ARect, ARadius, 1, ABorder);
    Exit;
  end;
  PaintRounded(ARect, ARadius, 0, AFill, AFill, False, ATail);
  PaintRounded(ARect, ARadius, 1, ABorder, ABorder, False, ATail);
end;

procedure TGuiCanvas.DrawSurface(const ADrawable: TGuiDrawable; const ARect: TGuiRect; ARadius: TGuiFloat);
begin
  { Only procedural colour surfaces are rounded. Images and nine-slice skins
    retain their original drawing semantics. }
  if ADrawable.Kind = gdkLinearGradient then
    FillRoundedGradient(ARect, ARadius, ADrawable.Brush.Color, ADrawable.GradientEnd)
  else if (ADrawable.Kind = gdkBrush) AND (ADrawable.Brush.Kind = gbkColor) then
    FillRoundedRect(ARect, ARadius, ADrawable.Brush.Color)
  else DrawDrawable(ADrawable, ARect);
end;

procedure TGuiCanvas.DrawCheckMark(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  DrawLine(GuiPoint(ARect.Left, ARect.Top + ARect.Height * 0.5),
    GuiPoint(ARect.Left + ARect.Width * 0.35, ARect.Top + ARect.Height), 2, AColor);
  DrawLine(GuiPoint(ARect.Left + ARect.Width * 0.35, ARect.Top + ARect.Height),
    GuiPoint(ARect.Left + ARect.Width, ARect.Top), 2, AColor);
end;

procedure TGuiCanvas.DrawResetArrow(const ARect: TGuiRect; const AColor: TGuiColor);
var
  X, Y, Radius: TGuiFloat;
  Angle: Double;
  Previous, Next: TGuiPoint;
  I: Integer;
begin
  Radius:=Min(5, Min(ARect.Width, ARect.Height) / 2);
  if Radius < 1 then Exit;
  X:=ARect.Left + ARect.Width / 2;
  Y:=ARect.Top + ARect.Height / 2;
  Previous:=GuiPoint(X - Radius, Y);
  for I:=1 to 18 do
  begin
    Angle:=Pi + I * (Pi * 1.65 / 18);
    Next:=GuiPoint(X + Cos(Angle) * Radius, Y + Sin(Angle) * Radius);
    DrawLine(Previous, Next, 1, AColor);
    Previous:=Next;
  end;
  DrawLine(GuiPoint(X - Radius, Y - Radius * 0.8), GuiPoint(X - Radius, Y), 1, AColor);
  DrawLine(GuiPoint(X - Radius, Y), GuiPoint(X - Radius * 0.2, Y), 1, AColor);
end;

procedure TGuiCanvas.DrawChevron(const ARect: TGuiRect; const AColor: TGuiColor; AUp: Boolean);
var Y1, Y2: TGuiFloat;
begin
  Y1:=ARect.Top;
  Y2:=ARect.Top + ARect.Height;
  if AUp then
  begin
    Y1:=Y2;
    Y2:=ARect.Top;
  end;
  DrawLine(GuiPoint(ARect.Left, Y1), GuiPoint(ARect.Left + ARect.Width / 2, Y2), 1.4, AColor);
  DrawLine(GuiPoint(ARect.Left + ARect.Width / 2, Y2), GuiPoint(ARect.Left + ARect.Width, Y1), 1.4, AColor);
end;

procedure TGuiCanvas.DrawNineSlice(const ADrawable: TGuiDrawable; const ARect: TGuiRect);
var
  Src: TGuiRect;
  Slice: TGuiBox;
  SrcLeft: TGuiFloat;
  SrcCenterWidth: TGuiFloat;
  SrcRight: TGuiFloat;
  SrcTop: TGuiFloat;
  SrcCenterHeight: TGuiFloat;
  SrcBottom: TGuiFloat;
  DstLeft: TGuiFloat;
  DstCenterWidth: TGuiFloat;
  DstRight: TGuiFloat;
  DstTop: TGuiFloat;
  DstCenterHeight: TGuiFloat;
  DstBottom: TGuiFloat;
begin
  if NOT Assigned(ADrawable.Texture) then
    Exit;

  Src:=ADrawable.SourceRect;
  Slice:=ADrawable.Slice;

  if (Src.Width <= 0) OR (Src.Height <= 0) then
  begin
    DrawImage(ADrawable.Texture, ARect);
    Exit;
  end;

  SrcLeft:=Slice.Left;
  SrcRight:=Slice.Right;
  SrcTop:=Slice.Top;
  SrcBottom:=Slice.Bottom;
  SrcCenterWidth:=Src.Width - SrcLeft - SrcRight;
  SrcCenterHeight:=Src.Height - SrcTop - SrcBottom;

  DstLeft:=Slice.Left;
  DstRight:=Slice.Right;
  DstTop:=Slice.Top;
  DstBottom:=Slice.Bottom;

  if DstLeft + DstRight > ARect.Width then
  begin
    DstLeft:=ARect.Width / 2;
    DstRight:=ARect.Width - DstLeft;
  end;

  if DstTop + DstBottom > ARect.Height then
  begin
    DstTop:=ARect.Height / 2;
    DstBottom:=ARect.Height - DstTop;
  end;

  DstCenterWidth:=ARect.Width - DstLeft - DstRight;
  DstCenterHeight:=ARect.Height - DstTop - DstBottom;

  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left, Src.Top, SrcLeft, SrcTop),
    GuiRect(ARect.Left, ARect.Top, DstLeft, DstTop));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + SrcLeft, Src.Top, SrcCenterWidth, SrcTop),
    GuiRect(ARect.Left + DstLeft, ARect.Top, DstCenterWidth, DstTop));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + Src.Width - SrcRight, Src.Top, SrcRight, SrcTop),
    GuiRect(ARect.Left + ARect.Width - DstRight, ARect.Top, DstRight, DstTop));

  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left, Src.Top + SrcTop, SrcLeft, SrcCenterHeight),
    GuiRect(ARect.Left, ARect.Top + DstTop, DstLeft, DstCenterHeight));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + SrcLeft, Src.Top + SrcTop, SrcCenterWidth, SrcCenterHeight),
    GuiRect(ARect.Left + DstLeft, ARect.Top + DstTop, DstCenterWidth, DstCenterHeight));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + Src.Width - SrcRight, Src.Top + SrcTop, SrcRight, SrcCenterHeight),
    GuiRect(ARect.Left + ARect.Width - DstRight, ARect.Top + DstTop, DstRight, DstCenterHeight));

  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left, Src.Top + Src.Height - SrcBottom, SrcLeft, SrcBottom),
    GuiRect(ARect.Left, ARect.Top + ARect.Height - DstBottom, DstLeft, DstBottom));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + SrcLeft, Src.Top + Src.Height - SrcBottom, SrcCenterWidth, SrcBottom),
    GuiRect(ARect.Left + DstLeft, ARect.Top + ARect.Height - DstBottom,
      DstCenterWidth, DstBottom));
  DrawImagePart(ADrawable.Texture,
    GuiRect(Src.Left + Src.Width - SrcRight, Src.Top + Src.Height - SrcBottom,
      SrcRight, SrcBottom),
    GuiRect(ARect.Left + ARect.Width - DstRight,
      ARect.Top + ARect.Height - DstBottom, DstRight, DstBottom));
end;

procedure TGuiCanvas.DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
begin
  DrawImage(ATexture, ADestRect);
end;

procedure TGuiCanvas.FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor);
var X: Integer;
    Y: TGuiFloat;
    Clear, Shade: TGuiColor;
begin
  if (ABase <= ATop) OR (ARight.X <= ALeft.X) OR (AColor.A = 0) then Exit;
  Clear:=AColor;
  Clear.A:=0;
  for X:=Round(ALeft.X) to Round(ARight.X) - 1 do
  begin
    Y:=ALeft.Y + (ARight.Y - ALeft.Y) * (X + 0.5 - ALeft.X) / (ARight.X - ALeft.X);
    Shade:=AColor;
    Shade.A:=Round(AColor.A * EnsureRange((ABase - Y) / (ABase - ATop), 0.0, 1.0));
    if ABase > Y then FillRoundedGradient(GuiRect(X, Y, 1, ABase - Y), 0, Shade, Clear);
  end;
end;

procedure TGuiCanvas.DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
var
  LeftValue: TGuiFloat;
  TopValue: TGuiFloat;
  LengthValue: TGuiFloat;
  I, Steps: Integer;
begin
  if AWidth <= 0 then
    Exit;

  if Abs(AStart.Y - AEnd.Y) < 0.01 then
  begin
    if AStart.X < AEnd.X then
    begin
      LeftValue:=AStart.X;
      LengthValue:=AEnd.X - AStart.X;
    end else
    begin
      LeftValue:=AEnd.X;
      LengthValue:=AStart.X - AEnd.X;
    end;

    FillRect(GuiRect(LeftValue, AStart.Y - (AWidth / 2), LengthValue, AWidth), AColor);
  end
  else
  if Abs(AStart.X - AEnd.X) < 0.01 then
  begin
    if AStart.Y < AEnd.Y then
    begin
      TopValue:=AStart.Y;
      LengthValue:=AEnd.Y - AStart.Y;
    end else
    begin
      TopValue:=AEnd.Y;
      LengthValue:=AStart.Y - AEnd.Y;
    end;

    FillRect(GuiRect(AStart.X - (AWidth / 2), TopValue, AWidth, LengthValue), AColor);
  end else
  begin
    Steps:=Ceil(Max(Abs(AEnd.X - AStart.X), Abs(AEnd.Y - AStart.Y)));
    for I:=0 to Steps do
      FillRect(GuiRect(AStart.X + (AEnd.X - AStart.X) * I / Steps - AWidth / 2,
        AStart.Y + (AEnd.Y - AStart.Y) * I / Steps - AWidth / 2, AWidth, AWidth), AColor);
  end;
end;

procedure TGuiCanvas.DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
begin
  DrawImagePart(ATexture, ASourceRect, ADestRect);
end;

procedure TGuiCanvas.DrawBrush(const ABrush: TGuiBrush; const ARect: TGuiRect);
begin
  case ABrush.Kind of
    gbkColor:
      if ABrush.Color.A > 0 then
        FillRect(ARect, ABrush.Color);

    gbkTexture:
      DrawImage(ABrush.Texture, ARect);
  end;
end;

procedure TGuiCanvas.DrawDrawableTinted(const ADrawable: TGuiDrawable; const ARect: TGuiRect; const ATint: TGuiColor);
var
  Drawable: TGuiDrawable;
  Brush: TGuiBrush;

  function Tint(const C: TGuiColor): TGuiColor;
  begin
    Result:=GuiColor((C.R * ATint.R + 127) DIV 255, (C.G * ATint.G + 127) DIV 255,
      (C.B * ATint.B + 127) DIV 255, (C.A * ATint.A + 127) DIV 255);
  end;

begin
  if ATint.A = 0 then Exit;
  Drawable:=ADrawable;
  Brush:=Drawable.Brush;
  Brush.Color:=Tint(Brush.Color);
  Drawable.Brush:=Brush;
  Drawable.GradientEnd:=Tint(Drawable.GradientEnd);
  DrawDrawable(Drawable, ARect);
end;

procedure TGuiCanvas.DrawDrawableOpacity(const ADrawable: TGuiDrawable; const ARect: TGuiRect; AOpacity: TGuiFloat);
var Drawable: TGuiDrawable;
    Brush: TGuiBrush;
    Color: TGuiColor;
begin
  if IsNan(AOpacity) OR IsInfinite(AOpacity) OR (AOpacity < 0) OR (AOpacity > 1) then
    raise EArgumentException.Create('Drawable opacity must be in 0..1');
  if AOpacity = 0 then Exit;
  Drawable:=ADrawable;
  if (AOpacity < 1) AND (((Drawable.Kind IN [gdkImage, gdkNineSlice]) AND (Drawable.Texture <> nil)) OR
    ((Drawable.Kind = gdkBrush) AND (Drawable.Brush.Kind = gbkTexture) AND (Drawable.Brush.Texture <> nil))) then
    raise ENotSupportedException.Create('This canvas must implement texture opacity');
  Brush:=Drawable.Brush;
  Color:=Brush.Color;
  Color.A:=Round(Color.A * AOpacity);
  Brush.Color:=Color;
  Drawable.Brush:=Brush;
  Color:=Drawable.GradientEnd;
  Color.A:=Round(Color.A * AOpacity);
  Drawable.GradientEnd:=Color;
  DrawDrawable(Drawable, ARect);
end;

procedure TGuiCanvas.DrawDrawable(const ADrawable: TGuiDrawable; const ARect: TGuiRect);
begin
  case ADrawable.Kind of
    gdkLinearGradient: FillRoundedGradient(ARect, 0, ADrawable.Brush.Color, ADrawable.GradientEnd);
    gdkBrush: DrawBrush(ADrawable.Brush, ARect);
    gdkImage: DrawImageRegion(ADrawable.Texture, ADrawable.SourceRect, ARect);
    gdkNineSlice: DrawNineSlice(ADrawable, ARect);
  end;
end;

function TGuiCanvas.FitCaption(const AText: String; AWidth: TGuiFloat): String;
var
  Offsets: TGuiTextOffsets;
  L, U, M: Integer;
begin
  if (AWidth <= 0) OR (AText = '') then Exit('');
  if MeasureText(AText).Width <= AWidth then Exit(AText);
  if MeasureText('...').Width > AWidth then Exit('');
  Offsets:=GuiGraphemeBoundaries(AText);
  L:=0;
  U:=High(Offsets) - 1;
  while L < U do
  begin
    M:=(L + U + 1) DIV 2;
    if MeasureText(Copy(AText, 1, Offsets[M]) + '...').Width <= AWidth then L:=M
    else U:=M - 1;
  end;
  Result:=Copy(AText, 1, Offsets[L]) + '...';
end;

function TGuiCanvas.MeasureText(const AText: String): TGuiSize;
begin
  Result:=GuiSize(0, 0);
end;

end.
