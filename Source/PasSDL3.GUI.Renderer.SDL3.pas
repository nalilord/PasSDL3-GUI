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
    function PixelScaleFor(const AText: String): Integer;
    procedure DrawPixelText(const AText: String; const R: TGuiRect; const AColor: TGuiColor;
      AH: TGuiHorizontalTextAlign; AV: TGuiVerticalTextAlign; AScale: Integer);
    function ActiveFont: TGuiSDLTTFFontRenderer;
  private
    FClipRects: array of TSDL_Rect;
    FClipEnabled: array of Boolean;
    FClipCount: Integer;
    FSoftwareRenderer: Boolean;
    function ToSDLRect(const ARect: TGuiRect): TSDL_FRect;
    procedure ApplyColor(const AColor: TGuiColor);
  protected
    procedure FillSpans(const ASpans: array of TGuiFillSpan; ACount: Integer); override;
    procedure DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); override;
  public
    constructor Create(ARenderer: PSDL_Renderer);
    procedure BindRenderer(ARenderer: PSDL_Renderer);
    function OutputScale: TGuiSize; override;
    function ReadTexture(ATexture: TGuiTexture; out AWidth, AHeight: Integer; out APixels: TGuiPixels): Boolean; override;
    function UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage; override;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect); override;
    procedure DrawDrawableTinted(const ADrawable: TGuiDrawable; const ARect: TGuiRect; const ATint: TGuiColor); override;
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

uses SysUtils, Math, PasSDL3.GUI.Text, PasSDL3.GUI.Fonts.Pixel;

const
  {$IFDEF FPC}
  GUI_PIXEL_FORMAT = SDL_PIXELFORMAT_RGBA32;
  {$ELSE}
  { Delphi Win64 is little endian. The Pascal bindings only define RGBA32 for FPC. }
  GUI_PIXEL_FORMAT = SDL_PIXELFORMAT_ABGR8888;
  {$ENDIF}

type
  TSDLPixelImage = class(TGuiPixelImage)
  private
    FTexture: PSDL_Texture;
  protected
    procedure ReleaseTexture; override;
  public
    procedure Draw(const ADest: TGuiRect); override;
    function UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean; override;
  end;

procedure TSDLPixelImage.ReleaseTexture;
begin
  if Assigned(FTexture) then SDL_DestroyTexture(FTexture);
  FTexture:=nil;
end;

procedure TSDLPixelImage.Draw(const ADest: TGuiRect);
begin
  if Assigned(Canvas) then Canvas.DrawImage(FTexture, ADest);
end;

function TSDLPixelImage.UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean;
var W, H: Single;
begin
  Result:=Assigned(FTexture) AND (AWidth > 0) AND (AHeight > 0) AND (AWidth <= High(Integer) DIV 4) AND
    (Int64(AWidth) * AHeight = Length(APixels)) AND SDL_GetTextureSize(FTexture, @W, @H) AND
    (W = AWidth) AND (H = AHeight) AND SDL_UpdateTexture(FTexture, nil, @APixels[0], AWidth * 4);
end;

function TGuiSDL3Canvas.UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage;
var Image: TSDLPixelImage;
begin
  Result:=nil;
  if (AWidth < 1) OR (AHeight < 1) OR (AWidth > High(Integer) DIV 4) OR
    (Int64(AWidth) * AHeight <> Length(APixels)) then Exit;
  Image:=TSDLPixelImage.Create(Self);
  try
    Image.FTexture:=SDL_CreateTexture(FRenderer, GUI_PIXEL_FORMAT, SDL_TEXTUREACCESS_STATIC, AWidth, AHeight);
    if NOT Assigned(Image.FTexture) OR NOT SDL_UpdateTexture(Image.FTexture, nil, @APixels[0], AWidth * 4) OR
      NOT SDL_SetTextureBlendMode(Image.FTexture, SDL_BLENDMODE_BLEND) OR
      NOT SDL_SetTextureScaleMode(Image.FTexture, SDL_SCALEMODE_NEAREST) then Exit;
    Result:=Image;
    Image:=nil;
  finally
    Image.Free;
  end;
end;

function TGuiSDL3Canvas.ReadTexture(ATexture: TGuiTexture; out AWidth, AHeight: Integer; out APixels: TGuiPixels): Boolean;
var
  Original, Target, Previous: PSDL_Texture;
  W, H, R, G, B, Alpha: Single;
  Blend: TSDL_BlendMode;
  Surface: PSDL_Surface;
begin
  Result:=False;
  APixels:=nil;
  AWidth:=0;
  AHeight:=0;
  Original:=PSDL_Texture(ATexture);
  if NOT Assigned(Original) OR (SDL_GetRendererFromTexture(Original) <> FRenderer) OR
    NOT SDL_GetTextureSize(Original, @W, @H) OR (W < 1) OR (H < 1) OR (W * H > High(Integer) DIV 4) OR
    NOT SDL_GetTextureBlendMode(Original, @Blend) OR NOT SDL_GetTextureColorModFloat(Original, @R, @G, @B) OR
    NOT SDL_GetTextureAlphaModFloat(Original, @Alpha) then Exit;
  Previous:=SDL_GetRenderTarget(FRenderer);
  Target:=SDL_CreateTexture(FRenderer, GUI_PIXEL_FORMAT, SDL_TEXTUREACCESS_TARGET, Round(W), Round(H));
  if NOT Assigned(Target) then Exit;
  try
    if NOT SDL_SetRenderTarget(FRenderer, Target) then Exit;
    try
      if NOT SDL_SetTextureColorModFloat(Original, 1, 1, 1) OR NOT SDL_SetTextureAlphaModFloat(Original, 1) OR
        NOT SDL_SetTextureBlendMode(Original, SDL_BLENDMODE_NONE) OR NOT SDL_RenderTexture(FRenderer, Original, nil, nil) then Exit;
      Surface:=SDL_RenderReadPixels(FRenderer, nil);
      if NOT Assigned(Surface) then Exit;
      try
        AWidth:=Surface^.w;
        AHeight:=Surface^.h;
        SetLength(APixels, AWidth * AHeight);
        Result:=SDL_ConvertPixels(AWidth, AHeight, Surface^.format, Surface^.pixels, Surface^.pitch,
          GUI_PIXEL_FORMAT, @APixels[0], AWidth * 4);
      finally
        SDL_DestroySurface(Surface);
      end;
    finally
      SDL_SetTextureColorModFloat(Original, R, G, B);
      SDL_SetTextureAlphaModFloat(Original, Alpha);
      SDL_SetTextureBlendMode(Original, Blend);
      SDL_SetRenderTarget(FRenderer, Previous);
    end;
  finally
    SDL_DestroyTexture(Target);
  end;
end;

function TGuiSDL3Canvas.TextMetricsKey: String;
var Font: TGuiSDLTTFFontRenderer;
begin
  Font:=ActiveFont;
  Result:=FontName;
  if (FontName = '') AND (PixelFontScale > 0) then Result:='psg-pixel-' + IntToStr(PixelFontScale) + 'x';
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
  BindRenderer(ARenderer);
end;

procedure TGuiSDL3Canvas.BindRenderer(ARenderer: PSDL_Renderer);
begin
  ReleaseUploads;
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
  Started: UInt64;
  Rect: TSDL_FRect;
begin
  Rect:=ToSDLRect(ARect);
  ApplyColor(AColor);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  SDL_RenderFillRect(FRenderer, @Rect);
  if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.FillSpans(const ASpans: array of TGuiFillSpan; ACount: Integer);
var
  Vertices: array[0..511] of TSDL_Vertex;
  Indices: array[0..767] of Integer;
  V, N, I: Integer;
  Rect: TGuiRect;
  C: TGuiColor;
  Started: UInt64;
begin
  { Keep the software renderer's exact pixel blending and virtual FillRect
    overrides. A batch never extends past the current shape or clip. }
  if FSoftwareRenderer OR (ClassType <> TGuiSDL3Canvas) OR (ACount < 2) OR (ACount > Length(Vertices) DIV 4) then
  begin
    inherited;
    Exit;
  end;
  for I:=0 to ACount - 1 do
  begin
    V:=I * 4;
    N:=I * 6;
    Rect:=ASpans[I].Bounds;
    C:=ASpans[I].Color;
    Vertices[V].position.x:=Rect.Left;
    Vertices[V].position.y:=Rect.Top;
    Vertices[V].color.r:=C.R / 255;
    Vertices[V].color.g:=C.G / 255;
    Vertices[V].color.b:=C.B / 255;
    Vertices[V].color.a:=C.A / 255;
    Vertices[V].tex_coord.x:=0;
    Vertices[V].tex_coord.y:=0;
    Vertices[V + 1]:=Vertices[V];
    Vertices[V + 1].position.x:=Rect.Left + Rect.Width;
    Vertices[V + 2]:=Vertices[V + 1];
    Vertices[V + 2].position.y:=Rect.Top + Rect.Height;
    Vertices[V + 3]:=Vertices[V];
    Vertices[V + 3].position.y:=Rect.Top + Rect.Height;
    Indices[N]:=V;
    Indices[N + 1]:=V + 1;
    Indices[N + 2]:=V + 2;
    Indices[N + 3]:=V;
    Indices[N + 4]:=V + 2;
    Indices[N + 5]:=V + 3;
  end;
  SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], ACount * 4, @Indices[0], ACount * 6) then
  begin
    inherited;
    Exit;
  end;
  if Assigned(FrameStats) then FrameStats.Submit(Started, ACount);
  ApplyColor(ASpans[ACount - 1].Color);
end;

procedure TGuiSDL3Canvas.DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat; const AColor: TGuiColor);
var
  Rects: array[0..3] of TSDL_FRect;
  Started: UInt64;
begin
  if ABorderWidth <= 0 then Exit;
  { Preserve overlapping corners for partially transparent borders. }
  Rects[0]:=ToSDLRect(GuiRect(ARect.Left, ARect.Top, ARect.Width, ABorderWidth));
  Rects[1]:=ToSDLRect(GuiRect(ARect.Left, ARect.Top + ARect.Height - ABorderWidth, ARect.Width, ABorderWidth));
  Rects[2]:=ToSDLRect(GuiRect(ARect.Left, ARect.Top, ABorderWidth, ARect.Height));
  Rects[3]:=ToSDLRect(GuiRect(ARect.Left + ARect.Width - ABorderWidth, ARect.Top, ABorderWidth, ARect.Height));
  ApplyColor(AColor);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  SDL_RenderFillRects(FRenderer, @Rects[0], Length(Rects));
  if Assigned(FrameStats) then FrameStats.Submit(Started, Length(Rects));
end;

procedure TGuiSDL3Canvas.FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor);
const Indices: array[0..5] of Integer = (0, 1, 2, 0, 2, 3);
var V: array[0..3] of TSDL_Vertex;
    I: Integer;
    Started: UInt64;
begin
  if (ABase <= ATop) OR (AColor.A = 0) OR (ARight.X <= ALeft.X) then Exit;
  for I:=0 to 3 do
  begin
    if I IN [0, 3] then V[I].position.x:=ALeft.X else V[I].position.x:=ARight.X;
    V[I].position.y:=ABase;
    V[I].color.r:=AColor.R / 255;
    V[I].color.g:=AColor.G / 255;
    V[I].color.b:=AColor.B / 255;
    V[I].color.a:=0;
    V[I].tex_coord.x:=0;
    V[I].tex_coord.y:=0;
  end;
  V[0].position.y:=ALeft.Y;
  V[1].position.y:=ARight.Y;
  for I:=0 to 1 do
    V[I].color.a:=AColor.A / 255 * EnsureRange((ABase - V[I].position.y) / (ABase - ATop), 0.0, 1.0);
  SDL_SetRenderDrawBlendMode(FRenderer, SDL_BLENDMODE_BLEND);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, nil, @V[0], 4, @Indices[0], 6) then inherited
  else if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.DrawLine(const AStart, AEnd: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
const
  Indices: array[0..29] of Integer = (0,1,2, 0,2,3,
    0,4,5, 0,5,1, 1,5,6, 1,6,2, 2,6,7, 2,7,3, 3,7,4, 3,4,0);
var
  Started: UInt64;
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
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], 8, @Indices[0], Length(Indices)) then
    inherited DrawLine(AStart, AEnd, AWidth, AColor)
  else if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
var
  Started: UInt64;
  Rect: TSDL_FRect;
begin
  if NOT Assigned(ATexture) then
    Exit;

  Rect:=ToSDLRect(ARect);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  SDL_RenderTexture(FRenderer, PSDL_Texture(ATexture), nil, @Rect);
  if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.DrawImagePart(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
var
  Started: UInt64;
  SourceRect: TSDL_FRect;
  DestRect: TSDL_FRect;
begin
  if NOT Assigned(ATexture) then
    Exit;

  SourceRect:=ToSDLRect(ASourceRect);
  DestRect:=ToSDLRect(ADestRect);
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  SDL_RenderTexture(FRenderer, PSDL_Texture(ATexture), @SourceRect, @DestRect);
  if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.DrawImageRegion(ATexture: TGuiTexture; const ASourceRect, ADestRect: TGuiRect);
var
  Started: UInt64;
  Texture: PSDL_Texture;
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
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, Texture, @Vertices[0], Length(Vertices), @Indices[0], N) then
    raise Exception.Create(String(SDL_GetError))
  else if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

procedure TGuiSDL3Canvas.FillColorDisc(const ACenter: TGuiPoint; ARadius: TGuiFloat; const ACore: TGuiColor; const ARim: array of TGuiColor);
var
  Started: UInt64;
  Vertices: array of TSDL_Vertex;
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
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], Length(Vertices), @Indices[0], Length(Indices)) then
    inherited FillColorDisc(ACenter, ARadius, ACore, ARim)
  else if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

function TGuiSDL3Canvas.OutputScale: TGuiSize;
var
  ScaleX, ScaleY: Single;
  LogicalWidth, LogicalHeight: Integer;
  Presentation: TSDL_RendererLogicalPresentation;
  PresentationRect: TSDL_FRect;
begin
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
  Result:=GuiSize(ScaleX, ScaleY);
end;

procedure TGuiSDL3Canvas.FillConvexPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor);
const
  FRINGE = 1.0;
var
  Started: UInt64;
  Vertices: array[0..127] of TSDL_Vertex;
    Indices: array[0..569] of Integer;
    Normals: array[0..63] of TGuiPoint;
    Points: array[0..63] of TGuiPoint;
    I, J, Previous, Count, IndexCount: Integer;
    ScaleX, ScaleY: Single;
    Area, DX, DY, EdgeLength, Denominator, OffsetX, OffsetY, OffsetLength: Double;
    OriginX, OriginY: Double;
    Scale: TGuiSize;
begin
  if (Length(APoints) < 3) OR (AColor.A = 0) then Exit;
  Count:=Length(APoints);
  if Count > Length(Normals) then raise EArgumentException.Create('Convex polygon supports up to 64 points');
  for I:=0 to High(APoints) do
  begin
    if IsNan(APoints[I].X) OR IsNan(APoints[I].Y) OR IsInfinite(APoints[I].X) OR IsInfinite(APoints[I].Y) then
      raise EArgumentException.Create('Polygon coordinates must be finite');
  end;
  Scale:=OutputScale;
  ScaleX:=Scale.Width;
  ScaleY:=Scale.Height;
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
  if Assigned(FrameStats) then Started:=FrameStats.Start else Started:=0;
  if NOT SDL_RenderGeometry(FRenderer, nil, @Vertices[0], Count * 2, @Indices[0], IndexCount) then
    inherited
  else if Assigned(FrameStats) then FrameStats.Submit(Started);
end;

function DrawableTexture(const ADrawable: TGuiDrawable): PSDL_Texture;
begin
  Result:=nil;
  if ADrawable.Kind IN [gdkImage, gdkNineSlice] then Result:=PSDL_Texture(ADrawable.Texture)
  else if (ADrawable.Kind = gdkBrush) AND (ADrawable.Brush.Kind = gbkTexture) then Result:=PSDL_Texture(ADrawable.Brush.Texture);
end;

procedure TGuiSDL3Canvas.DrawDrawableTinted(const ADrawable: TGuiDrawable; const ARect: TGuiRect; const ATint: TGuiColor);
var
  Texture: PSDL_Texture;
  R, G, B: Single;
begin
  if ATint.A = 0 then Exit;
  Texture:=DrawableTexture(ADrawable);
  if Texture = nil then
  begin
    inherited;
    Exit;
  end;
  if (ATint.R = 255) AND (ATint.G = 255) AND (ATint.B = 255) then
  begin
    DrawDrawableOpacity(ADrawable, ARect, ATint.A / 255);
    Exit;
  end;
  if NOT SDL_GetTextureColorModFloat(Texture, @R, @G, @B) then raise Exception.Create(String(SDL_GetError));
  try
    if NOT SDL_SetTextureColorModFloat(Texture, R * ATint.R / 255, G * ATint.G / 255, B * ATint.B / 255) then
      raise Exception.Create(String(SDL_GetError));
    DrawDrawableOpacity(ADrawable, ARect, ATint.A / 255);
  finally
    SDL_SetTextureColorModFloat(Texture, R, G, B);
  end;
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
  Texture:=DrawableTexture(ADrawable);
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

function TGuiSDL3Canvas.PixelScaleFor(const AText: String): Integer;
var I: Integer;
begin
  if FontName = '' then Result:=EnsureRange(PixelFontScale, 0, 4)
  else if FontName = 'psg-pixel' then Result:=1
  else if FontName = 'psg-pixel-2x' then Result:=2
  else if FontName = 'psg-pixel-3x' then Result:=3
  else if FontName = 'psg-pixel-4x' then Result:=4
  else Exit(0);
  if (Result = 0) OR (NOT Assigned(FFonts) AND NOT Assigned(FFontRenderer)) then Exit;
  { Give shaping and non-ASCII runs to the configured Unicode renderer. }
  for I:=1 to Length(AText) do
    if (Ord(AText[I]) < 32) OR (Ord(AText[I]) > 126) then
    begin
      if ActiveFont <> nil then Result:=0;
      Exit;
    end;
end;

procedure TGuiSDL3Canvas.DrawPixelText(const AText: String; const R: TGuiRect; const AColor: TGuiColor;
  AH: TGuiHorizontalTextAlign; AV: TGuiVerticalTextAlign; AScale: Integer);
var
  Batch: array[0..127] of TSDL_FRect;
  I, X, Y, Count, Row, Col, First: Integer;
  Glyph: TGuiPixelGlyph;
  W: TGuiFloat;
  Started: UInt64;
  procedure Flush;
  begin
    if Count = 0 then Exit;
    if Assigned(FrameStats) then Started:=FrameStats.Start;
    SDL_RenderFillRects(FRenderer, @Batch[0], Count);
    if Assigned(FrameStats) then FrameStats.Submit(Started, Count);
    Count:=0;
  end;
begin
  if (AText = '') OR (AColor.A = 0) OR (R.Width <= 0) OR (R.Height <= 0) OR NOT Assigned(FRenderer) then Exit;
  W:=0;
  if AH <> ghtaLeft then W:=Max(0, R.Width - GuiPixelTextSize(AText, AScale).Width);
  if AH = ghtaCenter then W:=W / 2;
  X:=Floor(R.Left + W + 0.5);
  case AV of
    gvtaTop: Y:=Round(R.Top);
    gvtaBottom: Y:=Round(R.Top + R.Height) - 7 * AScale;
    else Y:=Floor(R.Top + (R.Height - 6 * AScale) / 2 + 0.5);
  end;
  PushClipRect(R);
  try
    ApplyColor(AColor);
    Count:=0;
    I:=0;
    while (I < Length(AText)) AND (X < R.Left + R.Width) do
    begin
      Glyph:=GUI_PIXEL_GLYPHS[GuiPixelGlyphIndex(GuiReadScalar(AText, I))];
      for Row:=1 to 7 do
      begin
        Col:=0;
        while Col < Glyph[0] do
        begin
          First:=Col;
          while (Col < Glyph[0]) AND ((Glyph[Row] AND (1 SHL (Glyph[0] - Col - 1))) <> 0) do Inc(Col);
          if Col > First then
          begin
            Batch[Count].x:=X + First * AScale;
            Batch[Count].y:=Y + (Row - 1) * AScale;
            Batch[Count].w:=(Col - First) * AScale;
            Batch[Count].h:=AScale;
            Inc(Count);
            if Count = Length(Batch) then Flush;
          end;
          Inc(Col);
        end;
      end;
      Inc(X, (Glyph[0] + 1) * AScale);
    end;
    Flush;
  finally
    PopClipRect;
  end;
end;

procedure TGuiSDL3Canvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor; AHorizontalAlign: TGuiHorizontalTextAlign;
  AVerticalAlign: TGuiVerticalTextAlign);
var
  Font: TGuiSDLTTFFontRenderer;
  Scale: Integer;
begin
  Scale:=PixelScaleFor(AText);
  if Scale > 0 then
  begin
    DrawPixelText(AText, ARect, AColor, AHorizontalAlign, AVerticalAlign, Scale);
    Exit;
  end;
  Font:=ActiveFont;
  if Assigned(Font) then
    Font.DrawTextProfiled(FRenderer, AText, ARect, AColor, AHorizontalAlign, AVerticalAlign, FrameStats);
end;

function TGuiSDL3Canvas.MeasureText(const AText: String): TGuiSize;
var
  Font: TGuiSDLTTFFontRenderer;
  Scale: Integer;
begin
  Scale:=PixelScaleFor(AText);
  if Scale > 0 then Exit(GuiPixelTextSize(AText, Scale));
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
