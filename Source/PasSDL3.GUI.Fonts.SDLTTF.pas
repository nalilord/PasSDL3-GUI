unit PasSDL3.GUI.Fonts.SDLTTF;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils,
  SDL3,
  SDL3_ttf,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Fonts;

type
  TGuiTextCacheEntry = record
  private
    FText: String;
    FColor: TGuiColor;
    FRenderer: PSDL_Renderer;
    FSurface: PSDL_Surface;
    FTexture: PSDL_Texture;
  public
    property Text: String read FText write FText;
    property Color: TGuiColor read FColor write FColor;
    property Renderer: PSDL_Renderer read FRenderer write FRenderer;
    property Surface: PSDL_Surface read FSurface write FSurface;
    property Texture: PSDL_Texture read FTexture write FTexture;
  end;

  TGuiSDLTTFFontEntry = record
  private
    FName: String;
    FRenderer: TObject;
    FOwnsRenderer: Boolean;
  public
    property Name: String read FName write FName;
    property Renderer: TObject read FRenderer write FRenderer;
    property OwnsRenderer: Boolean read FOwnsRenderer write FOwnsRenderer;
  end;

  TGuiSDLTTFFontRenderer = class
  private type
    TFontRun = record
      FFont: PTTF_Font;
      FOffset, FCount, FWidth, FHeight: Integer;
    end;
    TFontRuns = array of TFontRun;
  private
    class var FTTFRefCount: Integer;
  private
    FFont, FEmojiFont: PTTF_Font;
    FBitmapEmoji: Boolean;
    FAcquiredTTF: Boolean;
    FEmbeddedFontData: TBytes;
    FCache: array[0..127] of TGuiTextCacheEntry;
    FNextCache: Integer;
    FCacheHits: UInt64;
    FVisualTop, FVisualHeight: TGuiFloat;
    FVisualMeasured: Boolean;
    FSpec: TGuiFontSpec;
    FCenterYOffset: TGuiFloat;
    FMetricsRevision: UInt64;
    procedure OpenEmojiFont;
    function LayoutEmojiRuns(const AText: String; out ARuns: TFontRuns; out ASize: TGuiSize): Boolean;
    function RenderTextSurface(const AText: String; const AColor: TSDL_Color): PSDL_Surface;
    class procedure AcquireTTF;
    class procedure ReleaseTTF;
    function ToSDLColor(const AColor: TGuiColor): TSDL_Color;
    procedure MeasureCapHeight;
    function EmojiTop(ASurface: PSDL_Surface; AHeight, ALineHeight: Integer; AOpacity: Byte): Integer;
  public
    constructor Create(const AFontFile: String; APointSize: Single); overload;
    constructor Create(const ASpec: TGuiFontSpec); overload;
    { Copies ASize bytes; callers may release AData after construction. }
    constructor CreateFromMemory(AData: Pointer; ASize: NativeUInt; APointSize: Single);
    destructor Destroy; override;
    procedure ClearCache;
    function MeasureText(const AText: String): TGuiSize;
    function MeasureLineHeight: TGuiFloat;
    function TextOrigin(const ASize: TGuiSize; const ARect: TGuiRect;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign): TGuiPoint;
    procedure DrawText(ARenderer: PSDL_Renderer; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
    property Font: PTTF_Font read FFont;
    property Spec: TGuiFontSpec read FSpec;
    property CenterYOffset: TGuiFloat read FCenterYOffset write FCenterYOffset;
    property CacheHits: UInt64 read FCacheHits;
    property MetricsRevision: UInt64 read FMetricsRevision;
  end;

  TGuiSDLTTFFontCollection = class
  private
    FEntries: array of TGuiSDLTTFFontEntry;
    FCount: Integer;
    FDefaultFont: TGuiSDLTTFFontRenderer;
    function GetFontByName(const AName: String): TGuiSDLTTFFontRenderer;
  public
    destructor Destroy; override;
    function AddFont(const ASpec: TGuiFontSpec): TGuiSDLTTFFontRenderer; overload;
    procedure AddFont(const AName: String; ARenderer: TGuiSDLTTFFontRenderer; AOwnsRenderer: Boolean = True); overload;
    function FindFont(const AName: String): TGuiSDLTTFFontRenderer;
    function ResolveFont(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
    property DefaultFont: TGuiSDLTTFFontRenderer read FDefaultFont write FDefaultFont;
    property Fonts[const AName: String]: TGuiSDLTTFFontRenderer read GetFontByName; default;
  end;

implementation

uses Math, PasSDL3.GUI.Text, PasSDL3.GUI.Grapheme;

class procedure TGuiSDLTTFFontRenderer.AcquireTTF;
begin
  if FTTFRefCount = 0 then
  begin
    if NOT TTF_Init then
      raise Exception.CreateFmt('TTF_Init failed: %s', [String(SDL_GetError)]);
  end;

  Inc(FTTFRefCount);
end;

class procedure TGuiSDLTTFFontRenderer.ReleaseTTF;
begin
  if FTTFRefCount <= 0 then
    Exit;

  Dec(FTTFRefCount);

  if FTTFRefCount = 0 then
    TTF_Quit;
end;

constructor TGuiSDLTTFFontRenderer.Create(const AFontFile: String; APointSize: Single);
begin
  Create(GuiFontSpec('', AFontFile, APointSize));
end;

constructor TGuiSDLTTFFontRenderer.Create(const ASpec: TGuiFontSpec);
var
  FontFile: UTF8String;
  SemiBoldFile: String;
  Flags: TTTF_FontStyleFlags;
begin
  inherited Create;
  FSpec:=ASpec;
  FCenterYOffset:=ASpec.CenterYOffset;

  AcquireTTF;
  FAcquiredTTF:=True;
  { Use the matching Segoe UI face when installed. Keep the requested file
    for other families and let SDL_ttf supply the heavier stroke. }
  if (ASpec.Weight = gfwSemiBold) AND SameText(ExtractFileName(ASpec.FileName), 'segoeui.ttf') then
  begin
    SemiBoldFile:=ExtractFilePath(ASpec.FileName) + 'seguisb.ttf';
    if FileExists(SemiBoldFile) then
    begin
      FontFile:=UTF8String(SemiBoldFile);
      FFont:=TTF_OpenFont(PAnsiChar(FontFile), ASpec.PointSize);
    end;
  end;
  Flags:=TTF_STYLE_NORMAL;
  if NOT Assigned(FFont) then
  begin
    FontFile:=UTF8String(ASpec.FileName);
    FFont:=TTF_OpenFont(PAnsiChar(FontFile), ASpec.PointSize);
    if ASpec.Weight IN [gfwSemiBold, gfwBold] then Flags:=Flags OR TTF_STYLE_BOLD;
  end;

  if NOT Assigned(FFont) then
  begin
    raise Exception.CreateFmt('TTF_OpenFont failed for "%s": %s', [ASpec.FileName, String(SDL_GetError)]);
  end;
  if ASpec.Slant = gfsItalic then Flags:=Flags OR TTF_STYLE_ITALIC;
  if Flags <> TTF_STYLE_NORMAL then TTF_SetFontStyle(FFont, Flags);
  OpenEmojiFont;
end;

constructor TGuiSDLTTFFontRenderer.CreateFromMemory(AData: Pointer;
  ASize: NativeUInt; APointSize: Single);
var
  FontStream: PSDL_IOStream;
begin
  inherited Create;
  if (AData = nil) OR (ASize = 0) OR (ASize > NativeUInt(High(Integer))) then
    raise Exception.Create('Embedded font data is missing or too large');

  SetLength(FEmbeddedFontData, Integer(ASize));
  Move(AData^, FEmbeddedFontData[0], Integer(ASize));
  AcquireTTF;
  FAcquiredTTF:=True;
  FSpec:=GuiFontSpec('', '', APointSize);
  FCenterYOffset:=FSpec.CenterYOffset;
  FontStream:=SDL_IOFromConstMem(@FEmbeddedFontData[0], ASize);
  if NOT Assigned(FontStream) then
    raise Exception.CreateFmt('SDL_IOFromConstMem failed: %s', [String(SDL_GetError)]);

  FFont:=TTF_OpenFontIO(FontStream, True, APointSize);
  if NOT Assigned(FFont) then
    raise Exception.CreateFmt('TTF_OpenFontIO failed: %s', [String(SDL_GetError)]);
  OpenEmojiFont;
end;

destructor TGuiSDLTTFFontRenderer.Destroy;
begin
  ClearCache;
  if Assigned(FFont) then
  begin
    TTF_CloseFont(FFont);
    FFont:=nil;
  end;

  if Assigned(FEmojiFont) then TTF_CloseFont(FEmojiFont);
  if FAcquiredTTF then
    ReleaseTTF;

  inherited Destroy;
end;

procedure TGuiSDLTTFFontRenderer.ClearCache;
var
  I: Integer;
begin
  FVisualMeasured:=False;
  Inc(FMetricsRevision);
  for I:=Low(FCache) to High(FCache) do
  begin
    if Assigned(FCache[I].Texture) then SDL_DestroyTexture(FCache[I].Texture);
    if Assigned(FCache[I].Surface) then SDL_DestroySurface(FCache[I].Surface);
    FCache[I]:=Default(TGuiTextCacheEntry);
  end;
end;

function TGuiSDLTTFFontRenderer.ToSDLColor(const AColor: TGuiColor): TSDL_Color;
begin
  Result.r:=AColor.R;
  Result.g:=AColor.G;
  Result.b:=AColor.B;
  Result.a:=AColor.A;
end;

procedure TGuiSDLTTFFontRenderer.MeasureCapHeight;
var
  MinY, MaxY, Ascent, Height: Integer;
begin
  if FVisualMeasured then Exit;
  FVisualMeasured:=True;
  Height:=TTF_GetFontHeight(FFont);
  FVisualTop:=0;
  FVisualHeight:=Height;
  if TTF_GetGlyphMetrics(FFont, Ord('H'), nil, nil, @MinY, @MaxY, nil) AND (MaxY > MinY) then
  begin
    Ascent:=TTF_GetFontAscent(FFont);
    FVisualTop:=EnsureRange(Ascent - MaxY, 0, Height);
    FVisualHeight:=EnsureRange(Ascent - MinY, 0, Height) - FVisualTop;
  end;
end;

function TGuiSDLTTFFontRenderer.EmojiTop(ASurface: PSDL_Surface; AHeight, ALineHeight: Integer; AOpacity: Byte): Integer;
var
  First, Last, Threshold: Integer;
  Scale, Center: TGuiFloat;

  function RowHasInk(Y: Integer): Boolean;
  var
    X: Integer;
    Alpha: Byte;
  begin
    for X:=0 to ASurface.w - 1 do
      if SDL_ReadSurfacePixel(ASurface, X, Y, nil, nil, nil, @Alpha) AND (Alpha >= Threshold) then Exit(True);
    Result:=False;
  end;

begin
  Result:=(ALineHeight - AHeight) DIV 2;
  if AOpacity = 0 then Exit;
  { Colour fonts can have transparent margins inside their glyph metrics.
    Measure the shaped artwork once when rasterizing, before scaling the strike. }
  Threshold:=Max(1, AOpacity DIV 16);
  First:=0;
  while (First < ASurface.h) AND NOT RowHasInk(First) do Inc(First);
  if First = ASurface.h then Exit;
  Last:=ASurface.h - 1;
  while (Last > First) AND NOT RowHasInk(Last) do Dec(Last);
  MeasureCapHeight;
  Center:=FVisualTop + FVisualHeight / 2;
  Scale:=AHeight / ASurface.h;
  Result:=Floor(Center - (First + Last + 1) * Scale / 2 + 0.5);
  Result:=EnsureRange(Result, -Floor(First * Scale), ALineHeight - Ceil((Last + 1) * Scale));
end;

procedure TGuiSDLTTFFontRenderer.OpenEmojiFont;
var
  FileName: String;
  Path: UTF8String;
begin
  FileName:=GuiDefaultEmojiFontFile;
  if (FileName = '') OR (FileName = FSpec.FileName) then Exit;
  Path:=UTF8String(FileName);
  FEmojiFont:=TTF_OpenFont(PAnsiChar(Path), FSpec.PointSize);
  if NOT Assigned(FEmojiFont) then Exit;
  FBitmapEmoji:=NOT TTF_FontIsScalable(FEmojiFont);
end;

function TGuiSDLTTFFontRenderer.LayoutEmojiRuns(const AText: String; out ARuns: TFontRuns; out ASize: TGuiSize): Boolean;
var
  Stops: TGuiTextOffsets;
  I, Offset, Used, W, H: Integer;
  Scalar: Cardinal;
  Face: PTTF_Font;
  Bytes: UTF8String;
  Scale: TGuiFloat;

  function GraphemeFont(AStart, AEnd: Integer): PTTF_Font;
  var
    Base, C: Cardinal;
    Presentation: TGuiEmojiPresentation;
    PreferEmoji, Missing: Boolean;
  begin
    Result:=FFont;
    Base:=GuiReadScalar(AText, AStart);
    if (Base < 128) AND (AStart = AEnd) then Exit;
    Presentation:=GuiEmojiPresentation(Base);
    PreferEmoji:=Presentation = gepEmoji;
    Missing:=NOT TTF_FontHasGlyph(FFont, Base);
    if NOT PreferEmoji AND NOT Missing AND (AStart = AEnd) then Exit;
    if NOT TTF_FontHasGlyph(FEmojiFont, Base) then Exit;
    while AStart < AEnd do
    begin
      C:=GuiReadScalar(AText, AStart);
      case C of
        $FE0E: if NOT Missing then Exit;
        $FE0F, $200D, $20E3, $1F3FB..$1F3FF:
          if Presentation <> gepNone then PreferEmoji:=True;
      end;
      { Joiners, selectors and tag characters can be consumed by shaping. }
      if (C = $200D) OR (C = $FE0E) OR (C = $FE0F) OR ((C >= $E0020) AND (C <= $E007F)) then Continue;
      if NOT TTF_FontHasGlyph(FEmojiFont, C) then Exit;
      if NOT TTF_FontHasGlyph(FFont, C) then Missing:=True;
    end;
    if PreferEmoji OR Missing then Result:=FEmojiFont;
  end;

begin
  Result:=False;
  ARuns:=nil;
  if NOT Assigned(FEmojiFont) then Exit;
  Offset:=0;
  { Most labels need only the primary face. Avoid building a grapheme map for them. }
  while Offset < Length(AText) do
  begin
    if Ord(AText[Offset + 1]) < 128 then
    begin
      Inc(Offset);
      Continue;
    end;
    Scalar:=GuiReadScalar(AText, Offset);
    if (Scalar = $FE0F) OR (Scalar = $200D) OR (Scalar = $20E3) OR
      (GuiEmojiPresentation(Scalar) = gepEmoji) OR
      (NOT TTF_FontHasGlyph(FFont, Scalar) AND TTF_FontHasGlyph(FEmojiFont, Scalar)) then
    begin
      Result:=True;
      Break;
    end;
  end;
  if NOT Result then Exit;
  Result:=False;

  { Keep primary text together for kerning. Each fallback grapheme is shaped
    as a unit so joined emoji stay intact and adjacent icons can align independently. }
  Stops:=GuiGraphemeBoundaries(AText);
  SetLength(ARuns, Length(Stops) - 1);
  Used:=0;
  for I:=0 to High(Stops) - 1 do
  begin
    Face:=GraphemeFont(Stops[I], Stops[I + 1]);
    if Face = FEmojiFont then Result:=True;
    if (Used = 0) OR (Face = FEmojiFont) OR (ARuns[Used - 1].FFont <> Face) then
    begin
      ARuns[Used].FFont:=Face;
      ARuns[Used].FOffset:=Stops[I];
      Inc(Used);
    end;
    ARuns[Used - 1].FCount:=Stops[I + 1] - ARuns[Used - 1].FOffset;
  end;
  if NOT Result then Exit;
  SetLength(ARuns, Used);
  Scale:=FSpec.PointSize / Max(1, TTF_GetFontHeight(FEmojiFont));
  ASize:=GuiSize(0, TTF_GetFontHeight(FFont));
  for I:=0 to High(ARuns) do
  begin
    Bytes:=UTF8String(Copy(AText, ARuns[I].FOffset + 1, ARuns[I].FCount));
    if NOT TTF_GetStringSize(ARuns[I].FFont, PAnsiChar(Bytes), Length(Bytes), @W, @H) then
    begin
      ASize:=GuiSize(0, 0);
      Exit;
    end;
    if FBitmapEmoji AND (ARuns[I].FFont = FEmojiFont) then
    begin
      W:=Round(W * Scale);
      H:=Max(1, Round(H * Scale));
    end;
    ARuns[I].FWidth:=W;
    ARuns[I].FHeight:=H;
    ASize.Width:=ASize.Width + W;
    ASize.Height:=Max(ASize.Height, H);
  end;
end;

function TGuiSDLTTFFontRenderer.RenderTextSurface(const AText: String; const AColor: TSDL_Color): PSDL_Surface;
var
  Runs: TFontRuns;
  Size: TGuiSize;
  I: Integer;
  Bytes: UTF8String;
  Glyphs, Composite: PSDL_Surface;
  Dest: TSDL_Rect;
begin
  if NOT LayoutEmojiRuns(AText, Runs, Size) then
  begin
    Bytes:=UTF8String(AText);
    Exit(TTF_RenderText_Blended(FFont, PAnsiChar(Bytes), Length(Bytes), AColor));
  end;
  Result:=nil;
  if Size.Width <= 0 then Exit;
  Composite:=SDL_CreateSurface(Round(Size.Width), Round(Size.Height), SDL_PIXELFORMAT_RGBA8888);
  if NOT Assigned(Composite) then Exit;
  try
    Dest.x:=0;
    for I:=0 to High(Runs) do
    begin
      if Runs[I].FWidth = 0 then Continue;
      Bytes:=UTF8String(Copy(AText, Runs[I].FOffset + 1, Runs[I].FCount));
      Glyphs:=TTF_RenderText_Blended(Runs[I].FFont, PAnsiChar(Bytes), Length(Bytes), AColor);
      if NOT Assigned(Glyphs) then Exit;
      try
        Dest.y:=0;
        if Runs[I].FFont = FEmojiFont then Dest.y:=EmojiTop(Glyphs, Runs[I].FHeight, Composite.h, AColor.a);
        Dest.w:=Runs[I].FWidth;
        Dest.h:=Runs[I].FHeight;
        SDL_SetSurfaceBlendMode(Glyphs, SDL_BLENDMODE_NONE);
        if NOT SDL_BlitSurfaceScaled(Glyphs, nil, Composite, @Dest, SDL_SCALEMODE_LINEAR) then Exit;
        Inc(Dest.x, Dest.w);
      finally
        SDL_DestroySurface(Glyphs);
      end;
    end;
    Result:=Composite;
    Composite:=nil;
  finally
    if Assigned(Composite) then SDL_DestroySurface(Composite);
  end;
end;

function TGuiSDLTTFFontRenderer.MeasureText(const AText: String): TGuiSize;
var
  Runs: TFontRuns;
  Text: UTF8String;
  Width: Integer;
  Height: Integer;
begin
  Result:=GuiSize(0, 0);

  if (AText = '') OR (NOT Assigned(FFont)) then
    Exit;

  if LayoutEmojiRuns(AText, Runs, Result) then Exit;
  Text:=UTF8String(AText);
  Width:=0;
  Height:=0;

  if TTF_GetStringSize(FFont, PAnsiChar(Text), Length(Text), @Width, @Height) then
    Result:=GuiSize(Width, Height);
end;

function TGuiSDLTTFFontRenderer.MeasureLineHeight: TGuiFloat;
begin
  Result:=0;

  if Assigned(FFont) then
    Result:=TTF_GetFontHeight(FFont);
end;

function TGuiSDLTTFFontRenderer.TextOrigin(const ASize: TGuiSize; const ARect: TGuiRect;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign): TGuiPoint;
begin
  case AHorizontalAlign of
    ghtaCenter: Result.X:=ARect.Left + (ARect.Width - ASize.Width) / 2;
    ghtaRight: Result.X:=ARect.Left + ARect.Width - ASize.Width;
    else Result.X:=ARect.Left;
  end;
  case AVerticalAlign of
    gvtaTop: Result.Y:=ARect.Top;
    gvtaBottom: Result.Y:=ARect.Top + ARect.Height - ASize.Height;
    else
    begin
      if Assigned(FFont) then MeasureCapHeight;
      if FVisualHeight > 0 then
        Result.Y:=ARect.Top + (ARect.Height - FVisualHeight) / 2 - FVisualTop + FCenterYOffset
      else Result.Y:=ARect.Top + (ARect.Height - ASize.Height) / 2 + FCenterYOffset;
    end;
  end;
  if Result.X < ARect.Left then Result.X:=ARect.Left;
  { Round halves consistently: banker's rounding alternates with pixel parity. }
  Result.X:=Floor(Result.X + 0.5);
  Result.Y:=Floor(Result.Y + 0.5);
end;

procedure TGuiSDLTTFFontRenderer.DrawText(ARenderer: PSDL_Renderer; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
var
  Color: TSDL_Color;
  Surface: PSDL_Surface;
  Texture: PSDL_Texture;
  DestRect: TSDL_FRect;
  ClipEnabled: Boolean;
  OldClipRect: TSDL_Rect;
  NewClipRect: TSDL_Rect;
  LeftValue: Integer;
  TopValue: Integer;
  RightValue: Integer;
  BottomValue: Integer;
  OldRight: Integer;
  OldBottom: Integer;
  Origin: TGuiPoint;
  I: Integer;
  Cached: Boolean;
begin
  if (AText = '') OR (NOT Assigned(FFont)) OR (NOT Assigned(ARenderer)) then
    Exit;

  Color:=ToSDLColor(AColor);
  Surface:=nil;
  Texture:=nil;
  Cached:=False;
  for I:=Low(FCache) to High(FCache) do
    if (FCache[I].Text = AText) AND (FCache[I].Renderer = ARenderer) AND
      CompareMem(@FCache[I].Color, @AColor, SizeOf(AColor)) then
    begin
      Surface:=FCache[I].Surface;
      Texture:=FCache[I].Texture;
      Cached:=True;
      Inc(FCacheHits);
      Break;
    end;
  if NOT Cached then
    Surface:=RenderTextSurface(AText, Color);

  if NOT Assigned(Surface) then
    Exit;

  try
    if NOT Cached then
      Texture:=SDL_CreateTextureFromSurface(ARenderer, Surface);
    if NOT Assigned(Texture) then
      Exit;

    SDL_SetTextureScaleMode(Texture, SDL_SCALEMODE_NEAREST);

    // Bound retained CPU and GPU memory; unusually large strings remain transient.
    if (NOT Cached) AND (Int64(Surface.w) * Surface.h <= 65536) then
    begin
      I:=FNextCache;
      FNextCache:=(FNextCache + 1) MOD Length(FCache);
      if Assigned(FCache[I].Texture) then SDL_DestroyTexture(FCache[I].Texture);
      if Assigned(FCache[I].Surface) then SDL_DestroySurface(FCache[I].Surface);
      FCache[I].Text:=AText;
      FCache[I].Color:=AColor;
      FCache[I].Renderer:=ARenderer;
      FCache[I].Surface:=Surface;
      FCache[I].Texture:=Texture;
      Cached:=True;
    end;

    DestRect.w:=Surface.w;
    DestRect.h:=Surface.h;

    Origin:=TextOrigin(GuiSize(Surface.w, Surface.h), ARect, AHorizontalAlign, AVerticalAlign);
    DestRect.x:=Origin.X;
    DestRect.y:=Origin.Y;

    ClipEnabled:=SDL_RenderClipEnabled(ARenderer);
    SDL_GetRenderClipRect(ARenderer, @OldClipRect);
    NewClipRect.x:=Round(ARect.Left);
    NewClipRect.y:=Round(ARect.Top);
    NewClipRect.w:=Round(ARect.Width);
    NewClipRect.h:=Round(ARect.Height);

    if ClipEnabled then
    begin
      LeftValue:=NewClipRect.x;
      TopValue:=NewClipRect.y;
      RightValue:=NewClipRect.x + NewClipRect.w;
      BottomValue:=NewClipRect.y + NewClipRect.h;
      OldRight:=OldClipRect.x + OldClipRect.w;
      OldBottom:=OldClipRect.y + OldClipRect.h;

      if OldClipRect.x > LeftValue then
        LeftValue:=OldClipRect.x;

      if OldClipRect.y > TopValue then
        TopValue:=OldClipRect.y;

      if OldRight < RightValue then
        RightValue:=OldRight;

      if OldBottom < BottomValue then
        BottomValue:=OldBottom;

      if (RightValue <= LeftValue) OR (BottomValue <= TopValue) then
        Exit;

      NewClipRect.x:=LeftValue;
      NewClipRect.y:=TopValue;
      NewClipRect.w:=RightValue - LeftValue;
      NewClipRect.h:=BottomValue - TopValue;
    end;

    SDL_SetRenderClipRect(ARenderer, @NewClipRect);
    try
      SDL_RenderTexture(ARenderer, Texture, nil, @DestRect);
    finally
      if ClipEnabled then
        SDL_SetRenderClipRect(ARenderer, @OldClipRect)
      else
        SDL_SetRenderClipRect(ARenderer, nil);
    end;
  finally
    if NOT Cached then
    begin
      if Assigned(Texture) then SDL_DestroyTexture(Texture);
      SDL_DestroySurface(Surface);
    end;
  end;
end;

destructor TGuiSDLTTFFontCollection.Destroy;
var
  I: Integer;
begin
  for I:=0 to FCount - 1 do
    if FEntries[I].OwnsRenderer then
      FEntries[I].Renderer.Free;

  inherited Destroy;
end;

function TGuiSDLTTFFontCollection.AddFont(const ASpec: TGuiFontSpec): TGuiSDLTTFFontRenderer;
var
  Name: String;
begin
  Result:=TGuiSDLTTFFontRenderer.Create(ASpec);
  Name:=ASpec.Name;

  if Name = '' then
    Name:='default';

  AddFont(Name, Result, True);

  if NOT Assigned(FDefaultFont) then
    FDefaultFont:=Result;
end;

procedure TGuiSDLTTFFontCollection.AddFont(const AName: String; ARenderer: TGuiSDLTTFFontRenderer; AOwnsRenderer: Boolean);
begin
  if NOT Assigned(ARenderer) then
    Exit;

  if Length(FEntries) <= FCount then
    SetLength(FEntries, FCount + 8);

  FEntries[FCount].Name:=AName;
  FEntries[FCount].Renderer:=ARenderer;
  FEntries[FCount].OwnsRenderer:=AOwnsRenderer;
  Inc(FCount);

  if NOT Assigned(FDefaultFont) then
    FDefaultFont:=ARenderer;
end;

function TGuiSDLTTFFontCollection.FindFont(const AName: String): TGuiSDLTTFFontRenderer;
var
  I: Integer;
begin
  Result:=nil;

  for I:=0 to FCount - 1 do
    if SameText(FEntries[I].Name, AName) then
    begin
      Result:=TGuiSDLTTFFontRenderer(FEntries[I].Renderer);
      Exit;
    end;
end;

function TGuiSDLTTFFontCollection.ResolveFont(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
var Base: TGuiSDLTTFFontRenderer;
    Spec: TGuiFontSpec;
begin
  Result:=AFamily;
  Base:=FindFont(AFamily);
  if NOT Assigned(Base) OR (Base.FSpec.FileName = '') then Exit;
  if (ASize < 1) OR (ASize > 512) then raise EArgumentException.Create('Invalid font size');
  Result:=AFamily + '@' + IntToStr(ASize);
  if ABold then Result:=Result + 'b';
  if AItalic then Result:=Result + 'i';
  if Assigned(FindFont(Result)) then Exit;
  Spec:=GuiFontSpec(Result, Base.FSpec.FileName, ASize);
  if ABold then Spec.Weight:=gfwBold;
  if AItalic then Spec.Slant:=gfsItalic;
  AddFont(Spec);
end;

function TGuiSDLTTFFontCollection.GetFontByName(const AName: String): TGuiSDLTTFFontRenderer;
begin
  Result:=FindFont(AName);
end;

end.
