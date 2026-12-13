unit PasSDL3.GUI.Renderer.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SDL3,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Fonts.SDLTTF;

type
  TGuiSDL3Canvas = class(TGuiCanvas)
  private
    FRenderer: PSDL_Renderer;
    FFontRenderer: TGuiSDLTTFFontRenderer;
    FFonts: TGuiSDLTTFFontCollection;
    function ActiveFont: TGuiSDLTTFFontRenderer;
  private
    FClipRects: array of TSDL_Rect;
    FClipEnabled: array of Boolean;
    FClipCount: Integer;
    FSoftwareRenderer: Boolean;
    function ToSDLRect(const ARect: TGuiRect): TSDL_FRect;
    procedure ApplyColor(const AColor: TGuiColor);
  protected
    procedure DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); override;
  public
    constructor Create(ARenderer: PSDL_Renderer);
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); override;
    procedure DrawDrawableOpacity(const ADrawable: TGuiDrawable; const ARect: TGuiRect; AOpacity: TGuiFloat); override;
    procedure FillColorDisc(const ACenter: TGuiPoint; ARadius: TGuiFloat; const ACore: TGuiColor; const ARim: array of TGuiColor); override;
    procedure FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor); override;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor; AHorizontalAlign: TGuiHorizontalTextAlign = ghtaLeft;
      AVerticalAlign: TGuiVerticalTextAlign = gvtaCenter); override;
    function MeasureText(const AText: String): TGuiSize; override;
    function TextMetricsKey: String; override;
    procedure PushClipRect(const ARect: TGuiRect); override;
    procedure PopClipRect; override;
    property Renderer: PSDL_Renderer read FRenderer;
    property FontRenderer: TGuiSDLTTFFontRenderer read FFontRenderer write FFontRenderer;
    property Fonts: TGuiSDLTTFFontCollection read FFonts write FFonts;
  end;

implementation

uses SysUtils, Math;

function TGuiSDL3Canvas.TextMetricsKey: String;
var Font: TGuiSDLTTFFontRenderer;
begin
  Font:=ActiveFont;
  Result:=FontName;
  if Assigned(Font) then
    Result:=Result + ':' + IntToHex(NativeUInt(Font), SizeOf(Pointer) * 2) + ':' + UIntToStr(Font.MetricsRevision);
end;

function TGuiSDL3Canvas.ActiveFont: TGuiSDLTTFFontRenderer;
begin
  Result:=nil;
  if Assigned(FFonts) then
  begin
    Result:=FFonts.FindFont(FontName);
    if NOT Assigned(Result) then Result:=FFonts.DefaultFont;
  end;
  if NOT Assigned(Result) then Result:=FFontRenderer;
end;

constructor TGuiSDL3Canvas.Create(ARenderer: PSDL_Renderer);
begin
  inherited Create;
  FRenderer:=ARenderer;
  FSoftwareRenderer:=Assigned(ARenderer) AND (String(SDL_GetRendererName(ARenderer)) = 'software');
  FClipCount:=0;
end;

function TGuiSDL3Canvas.ToSDLRect(const ARect: TGuiRect): TSDL_FRect;
begin
  Result.x:=ARect.Left;
  Result.y:=ARect.Top;
  Result.w:=ARect.Width;
  Result.h:=ARect.Height;
end;

procedure TGuiSDL3Canvas.ApplyColor(const AColor: TGuiColor);
begin
  if AColor.A < 255 then
    SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND)
  else
    SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_NONE);

  SDL_SetRenderDrawColor(FRenderer, AColor.R, AColor.G, AColor.B, AColor.A);
end;

procedure TGuiSDL3Canvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
var
  Rect: TSDL_FRect;
begin
  Rect:=ToSDLRect(ARect);
  ApplyColor(AColor);
  SDL_RenderFillRect(FRenderer, @Rect);
end;

procedure TGuiSDL3Canvas.DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat; const AColor: TGuiColor);
var
  Rect: TSDL_FRect;
begin
  if ABorderWidth <= 0 then
    Exit;

  ApplyColor(AColor);

  Rect:=ToSDLRect(GuiRect(ARect.Left, ARect.Top, ARect.Width, ABorderWidth));
  SDL_RenderFillRect(FRenderer, @Rect);

  Rect:=ToSDLRect(GuiRect(ARect.Left, ARect.Top + ARect.Height - ABorderWidth, ARect.Width, ABorderWidth));
  SDL_RenderFillRect(FRenderer, @Rect);

  Rect:=ToSDLRect(GuiRect(ARect.Left, ARect.Top, ABorderWidth, ARect.Height));
  SDL_RenderFillRect(FRenderer, @Rect);

  Rect:=ToSDLRect(GuiRect(ARect.Left + ARect.Width - ABorderWidth, ARect.Top, ABorderWidth, ARect.Height));
  SDL_RenderFillRect(FRenderer, @Rect);
end;

procedure TGuiSDL3Canvas.DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
const
  Indices: array[0..29] of Integer = (0,1,2, 0,2,3,
    0,4,5, 0,5,1, 1,5,6, 1,6,2, 2,6,7, 2,7,3, 3,7,4, 3,4,0);
var
  I, J: Integer;
  HalfWidth, Extend, DirectionX, DirectionY: TGuiFloat;
  LengthValue, NormalX, NormalY: TGuiFloat;
  Vertices: array[0..7] of TSDL_Vertex;
begin
  if (AWidth <= 0) OR (AColor.A = 0) then
    Exit;

  if (Abs(AStart.X - AEnd.X) < 0.01) OR (Abs(AStart.Y - AEnd.Y) < 0.01) then
  begin
    inherited DrawLine(AStart, AEnd, AWidth, AColor);
    Exit;
  end;

  LengthValue:=Sqrt(Sqr(AEnd.X - AStart.X) + Sqr(AEnd.Y - AStart.Y));
  DirectionX:=(AEnd.X - AStart.X) / LengthValue;
  DirectionY:=(AEnd.Y - AStart.Y) / LengthValue;
  NormalX:=-DirectionY;
  NormalY:=DirectionX;
  { A filled stroke with a transparent fringe avoids gaps between parallel
    SDL lines and keeps diagonal glyph thickness independent of direction. }
  for I:=0 to 7 do
  begin
    J:=I MOD 4;
    HalfWidth:=AWidth / 2;
    Extend:=0;
    if I >= 4 then
    begin
      HalfWidth:=HalfWidth + 0.75;
      Extend:=0.75;
    end;
    if J >= 2 then HalfWidth:=-HalfWidth;
    if (J = 0) OR (J = 3) then
    begin
      Vertices[I].position.x:=AStart.X - DirectionX * Extend + NormalX * HalfWidth;
      Vertices[I].position.y:=AStart.Y - DirectionY * Extend + NormalY * HalfWidth;
    end else
    begin
      Vertices[I].position.x:=AEnd.X + DirectionX * Extend + NormalX * HalfWidth;
      Vertices[I].position.y:=AEnd.Y + DirectionY * Extend + NormalY * HalfWidth;
    end;
    Vertices[I].color.r:=AColor.R / 255;
    Vertices[I].color.g:=AColor.G / 255;
    Vertices[I].color.b:=AColor.B / 255;
    Vertices[I].color.a:=AColor.A / 255;
    if I >= 4 then Vertices[I].color.a:=0;
    Vertices[I].tex_coord.x:=0;
    Vertices[I].tex_coord.y:=0;
  end;
  SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND);
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], 8, @Indices[0], Length(Indices)) then
    inherited DrawLine(AStart, AEnd, AWidth, AColor);
end;

procedure TGuiSDL3Canvas.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
var
  Rect: TSDL_FRect;
begin
  if NOT Assigned(ATexture) then
    Exit;

  Rect:=ToSDLRect(ARect);
  SDL_RenderTexture(FRenderer, PSDL_Texture(ATexture), nil, @Rect);
end;

procedure TGuiSDL3Canvas.DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
var
  SourceRect: TSDL_FRect;
  DestRect: TSDL_FRect;
begin
  if NOT Assigned(ATexture) then
    Exit;

  SourceRect:=ToSDLRect(ASourceRect);
  DestRect:=ToSDLRect(ADestRect);
  SDL_RenderTexture(FRenderer, PSDL_Texture(ATexture), @SourceRect, @DestRect);
end;

procedure TGuiSDL3Canvas.DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
var Texture: PSDL_Texture;
    Mode: TSDL_ScaleMode;
    W, H: Single;
    Tint: TSDL_FColor;
    X, Y, U, V: array[0..3] of Single;
    Vertices: array[0..15] of TSDL_Vertex;
    Indices: array[0..53] of Integer;
    Row, Col, I, N: Integer;

  procedure ClampAxis(AStart, ALength, ATextureSize, ADestStart, ADestLength: Single; out APos, AUV: array of Single);
  var HalfTexel: Single;
  begin
    HalfTexel:=Min(0.5, ALength / 2);
    APos[0]:=ADestStart;
    APos[1]:=ADestStart + ADestLength * HalfTexel / ALength;
    APos[2]:=ADestStart + ADestLength * (1 - HalfTexel / ALength);
    APos[3]:=ADestStart + ADestLength;
    AUV[0]:=(AStart + HalfTexel) / ATextureSize;
    AUV[1]:=AUV[0];
    AUV[3]:=(AStart + ALength - HalfTexel) / ATextureSize;
    AUV[2]:=AUV[3];
  end;

begin
  Texture:=PSDL_Texture(ATexture);
  if (Texture = nil) OR (ASourceRect.Width <= 0) OR (ASourceRect.Height <= 0) OR
    (ADestRect.Width <= 0) OR (ADestRect.Height <= 0) then Exit;
  { SDL's software blitter scales the source rectangle in isolation. Whole
    textures and nearest-sampled regions also need no extra edge handling. }
  if FSoftwareRenderer OR NOT SDL_GetTextureSize(Texture, @W, @H) OR
    ((ASourceRect.Left = 0) AND (ASourceRect.Top = 0) AND (ASourceRect.Width = W) AND (ASourceRect.Height = H)) OR
    NOT SDL_GetTextureScaleMode(Texture, @Mode) OR (Mode <> SDL_SCALEMODE_LINEAR) then
  begin
    inherited;
    Exit;
  end;
  { Replicate the outer half texel on each edge. Interior texel centres keep
    their original mapping even at 1:1, and a one-pixel sprite stays solid. }
  ClampAxis(ASourceRect.Left, ASourceRect.Width, W, ADestRect.Left, ADestRect.Width, X, U);
  ClampAxis(ASourceRect.Top, ASourceRect.Height, H, ADestRect.Top, ADestRect.Height, Y, V);
  if NOT SDL_GetTextureColorModFloat(Texture, @Tint.r, @Tint.g, @Tint.b) OR
    NOT SDL_GetTextureAlphaModFloat(Texture, @Tint.a) then raise Exception.Create(String(SDL_GetError));
  N:=0;
  for Row:=0 to 3 do
    for Col:=0 to 3 do
    begin
      I:=Row * 4 + Col;
      Vertices[I].position.x:=X[Col];
      Vertices[I].position.y:=Y[Row];
      Vertices[I].tex_coord.x:=U[Col];
      Vertices[I].tex_coord.y:=V[Row];
      Vertices[I].color:=Tint;
      if (Row = 3) OR (Col = 3) then Continue;
      Indices[N]:=I;
      Indices[N + 1]:=I + 1;
      Indices[N + 2]:=I + 5;
      Indices[N + 3]:=I;
      Indices[N + 4]:=I + 5;
      Indices[N + 5]:=I + 4;
      Inc(N, 6);
    end;
  if NOT SDL_RenderGeometry(FRenderer, Texture, @Vertices[0], Length(Vertices), @Indices[0], N) then
    raise Exception.Create(String(SDL_GetError));
end;

procedure TGuiSDL3Canvas.FillColorDisc(const ACenter: TGuiPoint; ARadius: TGuiFloat; const ACore: TGuiColor; const ARim: array of TGuiColor);
var Vertices: array of TSDL_Vertex;
    Indices: array of Integer;
    I, J, K, N: Integer;
    Angle: Double;
  procedure Vertex(Index: Integer; Radius: TGuiFloat; const C: TGuiColor);
  begin
    Vertices[Index].position.x:=ACenter.X + Cos(Angle) * Radius;
    Vertices[Index].position.y:=ACenter.Y + Sin(Angle) * Radius;
    Vertices[Index].color.r:=C.R / 255;
    Vertices[Index].color.g:=C.G / 255;
    Vertices[Index].color.b:=C.B / 255;
    Vertices[Index].color.a:=C.A / 255;
  end;
begin
  N:=Length(ARim);
  if (N < 3) OR (ARadius < 1) then Exit;
  SetLength(Vertices, 1 + 2 * N);
  SetLength(Indices, 9 * N);
  Angle:=0;
  Vertex(0, 0, ACore);
  for I:=0 to N - 1 do
  begin
    Angle:=2 * Pi * I / N;
    J:=I + 1;
    K:=(I + 1) MOD N + 1;
    Vertex(J, ARadius, ARim[I]);
    Vertex(J + N, ARadius + 1, ARim[I]);
    Vertices[J + N].color.a:=0;
    Indices[I * 9]:=0;
    Indices[I * 9 + 1]:=J;
    Indices[I * 9 + 2]:=K;
    Indices[I * 9 + 3]:=J;
    Indices[I * 9 + 4]:=J + N;
    Indices[I * 9 + 5]:=K;
    Indices[I * 9 + 6]:=K;
    Indices[I * 9 + 7]:=J + N;
    Indices[I * 9 + 8]:=K + N;
  end;
  SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND);
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], Length(Vertices), @Indices[0], Length(Indices)) then
    inherited FillColorDisc(ACenter, ARadius, ACore, ARim);
end;

procedure TGuiSDL3Canvas.FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor);
const
  FRINGE = 1.0;
var Vertices: array[0..127] of TSDL_Vertex;
    Indices: array[0..569] of Integer;
    Normals: array[0..63] of TGuiPoint;
    Points: array[0..63] of TGuiPoint;
    I, J, Previous, Count, IndexCount, LogicalWidth, LogicalHeight: Integer;
    ScaleX, ScaleY: Single;
    Area, DX, DY, EdgeLength, Denominator, OffsetX, OffsetY, OffsetLength: Double;
    OriginX, OriginY: Double;
    Presentation: TSDL_RendererLogicalPresentation;
    PresentationRect: TSDL_FRect;
begin
  if (Length(APoints) < 3) OR (AColor.A = 0) then Exit;
  Count:=Length(APoints);
  if Count > Length(Normals) then raise EArgumentException.Create('Convex polygon supports up to 64 points');
  for I:=0 to High(APoints) do
  begin
    if IsNan(APoints[I].X) OR IsNan(APoints[I].Y) OR IsInfinite(APoints[I].X) OR IsInfinite(APoints[I].Y) then
      raise EArgumentException.Create('Polygon coordinates must be finite');
  end;
  ScaleX:=1;
  ScaleY:=1;
  SDL_GetRenderScale(FRenderer, @ScaleX, @ScaleY);
  if SDL_GetRenderLogicalPresentation(FRenderer, @LogicalWidth, @LogicalHeight, @Presentation) AND
    (Presentation <> SDL_LOGICAL_PRESENTATION_DISABLED) AND (LogicalWidth > 0) AND (LogicalHeight > 0) AND
    SDL_GetRenderLogicalPresentationRect(FRenderer, @PresentationRect) then
  begin
    ScaleX:=ScaleX * PresentationRect.w / LogicalWidth;
    ScaleY:=ScaleY * PresentationRect.h / LogicalHeight;
  end;
  if (ScaleX <= 0) OR (ScaleY <= 0) then Exit;
  Area:=0;
  OriginX:=APoints[0].X;
  OriginY:=APoints[0].Y;
  for I:=1 to Count - 2 do
    Area:=Area + (APoints[I].X - OriginX) * (APoints[I + 1].Y - OriginY) -
      (APoints[I].Y - OriginY) * (APoints[I + 1].X - OriginX);
  if Abs(Area) < 0.00000001 then Exit;
  // Canonical winding also keeps the fringe triangulation identical when
  // callers provide the same polygon in reverse order.
  for I:=0 to Count - 1 do
    if Area < 0 then Points[I]:=APoints[Count - 1 - I] else Points[I]:=APoints[I];
  for I:=0 to Count - 1 do
  begin
    J:=(I + 1) MOD Count;
    DX:=Points[J].X;
    DY:=Points[J].Y;
    DX:=(DX - Points[I].X) * ScaleX;
    DY:=(DY - Points[I].Y) * ScaleY;
    EdgeLength:=Sqrt(DX * DX + DY * DY);
    Normals[I]:=GuiPoint(0, 0);
    if EdgeLength > 0.000001 then Normals[I]:=GuiPoint(DY / EdgeLength, -DX / EdgeLength);
  end;
  // Keep an opaque core and fade only the perimeter. Edge coverage spans one
  // output pixel even with renderer scaling or logical presentation.
  for I:=0 to Count - 1 do
  begin
    Vertices[I].position.x:=Points[I].X;
    Vertices[I].position.y:=Points[I].Y;
    Vertices[I].color.r:=AColor.R / 255;
    Vertices[I].color.g:=AColor.G / 255;
    Vertices[I].color.b:=AColor.B / 255;
    Vertices[I].color.a:=AColor.A / 255;
    Vertices[I].tex_coord.x:=0;
    Vertices[I].tex_coord.y:=0;
    Previous:=(I + Count - 1) MOD Count;
    Denominator:=Max(0.1, 1 + Normals[Previous].X * Normals[I].X + Normals[Previous].Y * Normals[I].Y);
    OffsetX:=FRINGE * (Normals[Previous].X + Normals[I].X) / Denominator;
    OffsetY:=FRINGE * (Normals[Previous].Y + Normals[I].Y) / Denominator;
    OffsetLength:=Sqrt(OffsetX * OffsetX + OffsetY * OffsetY);
    if OffsetLength > FRINGE * 3 then
    begin
      OffsetX:=OffsetX * FRINGE * 3 / OffsetLength;
      OffsetY:=OffsetY * FRINGE * 3 / OffsetLength;
    end;
    Vertices[Count + I]:=Vertices[I];
    Vertices[Count + I].position.x:=Points[I].X + OffsetX / ScaleX;
    Vertices[Count + I].position.y:=Points[I].Y + OffsetY / ScaleY;
    Vertices[Count + I].color.a:=0;
  end;
  for I:=0 to Count - 3 do
  begin
    Indices[I * 3]:=0;
    Indices[I * 3 + 1]:=I + 1;
    Indices[I * 3 + 2]:=I + 2;
  end;
  IndexCount:=(Count - 2) * 3;
  for I:=0 to Count - 1 do
  begin
    J:=(I + 1) MOD Count;
    Indices[IndexCount]:=I;
    Indices[IndexCount + 1]:=Count + I;
    Indices[IndexCount + 2]:=Count + J;
    Indices[IndexCount + 3]:=I;
    Indices[IndexCount + 4]:=Count + J;
    Indices[IndexCount + 5]:=J;
    Inc(IndexCount, 6);
  end;
  SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND);
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], Count * 2, @Indices[0], IndexCount) then
    inherited;
end;

procedure TGuiSDL3Canvas.DrawDrawableOpacity(const ADrawable: TGuiDrawable; const ARect: TGuiRect; AOpacity: TGuiFloat);
var Texture: PSDL_Texture;
    Alpha: Single;
    Blend: TSDL_BlendMode;
begin
  if IsNan(AOpacity) OR IsInfinite(AOpacity) OR (AOpacity < 0) OR (AOpacity > 1) then
    raise EArgumentException.Create('Drawable opacity must be in 0..1');
  if AOpacity = 0 then Exit;
  if AOpacity = 1 then
  begin
    DrawDrawable(ADrawable, ARect);
    Exit;
  end;
  Texture:=nil;
  if ADrawable.Kind IN [gdkImage, gdkNineSlice] then Texture:=PSDL_Texture(ADrawable.Texture)
  else if (ADrawable.Kind = gdkBrush) AND (ADrawable.Brush.Kind = gbkTexture) then Texture:=PSDL_Texture(ADrawable.Brush.Texture);
  if Texture = nil then
  begin
    inherited;
    Exit;
  end;
  if NOT SDL_GetTextureAlphaModFloat(Texture, @Alpha) OR NOT SDL_GetTextureBlendMode(Texture, @Blend) then
    raise Exception.Create(String(SDL_GetError));
  try
    if NOT SDL_SetTextureAlphaModFloat(Texture, Alpha * AOpacity) then raise Exception.Create(String(SDL_GetError));
    if (Blend = SDL_BLENDMODE_NONE) AND NOT SDL_SetTextureBlendMode(Texture, SDL_BLENDMODE_BLEND) then
      raise Exception.Create(String(SDL_GetError));
    DrawDrawable(ADrawable, ARect);
  finally
    SDL_SetTextureAlphaModFloat(Texture, Alpha);
    SDL_SetTextureBlendMode(Texture, Blend);
  end;
end;

procedure TGuiSDL3Canvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor; AHorizontalAlign: TGuiHorizontalTextAlign;
  AVerticalAlign: TGuiVerticalTextAlign);
var
  Font: TGuiSDLTTFFontRenderer;
begin
  Font:=ActiveFont;
  if Assigned(Font) then
    Font.DrawText(FRenderer, AText, ARect, AColor, AHorizontalAlign, AVerticalAlign);
end;

function TGuiSDL3Canvas.MeasureText(const AText: String): TGuiSize;
var
  Font: TGuiSDLTTFFontRenderer;
begin
  Result:=GuiSize(0, 0);

  Font:=ActiveFont;
  if Assigned(Font) then
    Result:=Font.MeasureText(AText);
end;

procedure TGuiSDL3Canvas.PushClipRect(const ARect: TGuiRect);
var
  Rect: TSDL_Rect;
  OldRect: TSDL_Rect;
  OldEnabled: Boolean;
  LeftValue: Integer;
  TopValue: Integer;
  RightValue: Integer;
  BottomValue: Integer;
  OldRight: Integer;
  OldBottom: Integer;
begin
  Rect.x:=Round(ARect.Left);
  Rect.y:=Round(ARect.Top);
  Rect.w:=Round(ARect.Width);
  Rect.h:=Round(ARect.Height);

  OldEnabled:=SDL_RenderClipEnabled(FRenderer);
  if OldEnabled then
    SDL_GetRenderClipRect(FRenderer, @OldRect)
  else
  begin
    OldRect.x:=0;
    OldRect.y:=0;
    OldRect.w:=0;
    OldRect.h:=0;
  end;

  if Length(FClipRects) <= FClipCount then
  begin
    SetLength(FClipRects, FClipCount + 8);
    SetLength(FClipEnabled, FClipCount + 8);
  end;

  FClipRects[FClipCount]:=OldRect;
  FClipEnabled[FClipCount]:=OldEnabled;
  Inc(FClipCount);

  if OldEnabled then
  begin
    LeftValue:=Rect.x;
    TopValue:=Rect.y;
    RightValue:=Rect.x + Rect.w;
    BottomValue:=Rect.y + Rect.h;
    OldRight:=OldRect.x + OldRect.w;
    OldBottom:=OldRect.y + OldRect.h;

    if OldRect.x > LeftValue then
      LeftValue:=OldRect.x;

    if OldRect.y > TopValue then
      TopValue:=OldRect.y;

    if OldRight < RightValue then
      RightValue:=OldRight;

    if OldBottom < BottomValue then
      BottomValue:=OldBottom;

    Rect.x:=LeftValue;
    Rect.y:=TopValue;
    Rect.w:=RightValue - LeftValue;
    Rect.h:=BottomValue - TopValue;

    if Rect.w < 0 then
      Rect.w:=0;

    if Rect.h < 0 then
      Rect.h:=0;
  end;

  SDL_SetRenderClipRect(FRenderer, @Rect);
end;

procedure TGuiSDL3Canvas.PopClipRect;
var
  Rect: TSDL_Rect;
begin
  if FClipCount <= 0 then
  begin
    SDL_SetRenderClipRect(FRenderer, nil);
    Exit;
  end;

  Dec(FClipCount);

  if FClipEnabled[FClipCount] then
  begin
    Rect:=FClipRects[FClipCount];
    SDL_SetRenderClipRect(FRenderer, @Rect);
  end else
    SDL_SetRenderClipRect(FRenderer, nil);
end;

end.
