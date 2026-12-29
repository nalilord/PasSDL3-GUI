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
  PasSDL3.GUI.Diagnostics,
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
  private const
    CACHE_BUCKETS = 1021;
    MAX_ENTRIES = 512;
    DEFAULT_CACHE_LIMIT = 8 * 1024 * 1024;
  private type
    TCacheNode = class
    public
      FText: String;
      FColor: TGuiColor;
      FTexture: PSDL_Texture;
      FRenderer: PSDL_Renderer;
      FBytes: Int64;
      FBucket: Integer;
      FNext, FNewer, FOlder: TCacheNode;
    end;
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
    FTextFaces: array[0..6] of PTTF_Font;
    FFaceTried: array[0..6] of Boolean;
    FRasterFont: TGuiSDLTTFFontRenderer;
    FRasterScale: Single;
    FAcquiredTTF: Boolean;
    FEmbeddedOnly: Boolean;
    FEmbeddedFontData: TBytes;
    FBuckets: array[0..CACHE_BUCKETS - 1] of TCacheNode;
    FNewest, FOldest: TCacheNode;
    FCacheCount: Integer;
    FCacheBytes, FCacheLimit, FPeakCacheBytes, FTextureBytes: Int64;
    FCacheHits, FCacheMisses, FCacheEvictions, FTextureUploads: UInt64;
    FVisualTop, FVisualHeight: TGuiFloat;
    FVisualMeasured: Boolean;
    FSpec: TGuiFontSpec;
    FCenterYOffset: TGuiFloat;
    FMetricsRevision: UInt64;
    function BucketFor(const AText: String; const AColor: TGuiColor; ARenderer: PSDL_Renderer): Integer;
    function FindTexture(ABucket: Integer; const AText: String; const AColor: TGuiColor; ARenderer: PSDL_Renderer): PSDL_Texture;
    function KeepTexture(ABucket: Integer; const AText: String; const AColor: TGuiColor; ARenderer: PSDL_Renderer; ATexture: PSDL_Texture): Boolean;
    procedure Touch(ANode: TCacheNode);
    procedure RemoveOldest(AEvicted: Boolean);
    procedure SetCacheLimit(AValue: Int64);
    procedure SetRasterScale(AValue: Single);
    procedure OpenEmojiFont;
    function TextFallback(ABase: Cardinal): PTTF_Font;
    function LayoutFontRuns(const AText: String; out ARuns: TFontRuns; out ASize: TGuiSize): Boolean;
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
    constructor CreateFromMemory(AData: Pointer; ASize: NativeUInt; APointSize: Single); overload;
    constructor CreateFromMemory(AData: Pointer; ASize: NativeUInt; const ASpec: TGuiFontSpec;
      AAllowSystemFallback: Boolean = True); overload;
    destructor Destroy; override;
    procedure ClearCache;
    function MeasureText(const AText: String): TGuiSize;
    function MeasureLineHeight: TGuiFloat;
    function TextOrigin(const ASize: TGuiSize; const ARect: TGuiRect;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign): TGuiPoint;
    procedure DrawText(ARenderer: PSDL_Renderer; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
    procedure DrawTextProfiled(ARenderer: PSDL_Renderer; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign; AStats: TGuiFrameStats);
    property Font: PTTF_Font read FFont;
    property RasterScale: Single read FRasterScale write SetRasterScale;
    property Spec: TGuiFontSpec read FSpec;
    property CenterYOffset: TGuiFloat read FCenterYOffset write FCenterYOffset;
    property TextureBytes: Int64 read FTextureBytes;
    property CacheLimit: Int64 read FCacheLimit write SetCacheLimit;
    property CacheCount: Integer read FCacheCount;
    property CacheBytes: Int64 read FCacheBytes;
    property PeakCacheBytes: Int64 read FPeakCacheBytes;
    property CacheHits: UInt64 read FCacheHits;
    property CacheMisses: UInt64 read FCacheMisses;
    property CacheEvictions: UInt64 read FCacheEvictions;
    property TextureUploads: UInt64 read FTextureUploads;
    property MetricsRevision: UInt64 read FMetricsRevision;
  end;

  TGuiSDLTTFFontCollection = class
  private
    FEntries: array of TGuiSDLTTFFontEntry;
    FCount: Integer;
    FDefaultFont: TGuiSDLTTFFontRenderer;
    function GetFontName(AIndex: Integer): String;
    function GetFontByName(const AName: String): TGuiSDLTTFFontRenderer;
  public
    destructor Destroy; override;
    function AddFont(const ASpec: TGuiFontSpec): TGuiSDLTTFFontRenderer; overload;
    procedure AddFont(const AName: String; ARenderer: TGuiSDLTTFFontRenderer; AOwnsRenderer: Boolean = True); overload;
    procedure SetRasterScale(AScale: Single);
    procedure ClearCache;
    procedure RecordUsage(AStats: TGuiFrameStats; AAdditional: TGuiSDLTTFFontRenderer);
    function FindFont(const AName: String): TGuiSDLTTFFontRenderer;
    function ResolveFont(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
    property DefaultFont: TGuiSDLTTFFontRenderer read FDefaultFont write FDefaultFont;
    property Count: Integer read FCount;
    property Names[AIndex: Integer]: String read GetFontName;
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

  FRasterScale:=1;
  FCacheLimit:=DEFAULT_CACHE_LIMIT;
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
begin
  CreateFromMemory(AData, ASize, GuiFontSpec('', '', APointSize));
end;

constructor TGuiSDLTTFFontRenderer.CreateFromMemory(AData: Pointer; ASize: NativeUInt;
  const ASpec: TGuiFontSpec; AAllowSystemFallback: Boolean);
var
  FontStream: PSDL_IOStream;
  Flags: TTTF_FontStyleFlags;
begin
  inherited Create;
  if (AData = nil) OR (ASize = 0) OR (ASize > NativeUInt(High(Integer))) then
    raise Exception.Create('Embedded font data is missing or too large');

  SetLength(FEmbeddedFontData, Integer(ASize));
  Move(AData^, FEmbeddedFontData[0], Integer(ASize));
  FRasterScale:=1;
  FCacheLimit:=DEFAULT_CACHE_LIMIT;
  AcquireTTF;
  FAcquiredTTF:=True;
  FEmbeddedOnly:=NOT AAllowSystemFallback;
  FSpec:=ASpec;
  FSpec.FileName:='';
  FCenterYOffset:=FSpec.CenterYOffset;
  FontStream:=SDL_IOFromConstMem(@FEmbeddedFontData[0], ASize);
  if NOT Assigned(FontStream) then
    raise Exception.CreateFmt('SDL_IOFromConstMem failed: %s', [String(SDL_GetError)]);

  FFont:=TTF_OpenFontIO(FontStream, True, ASpec.PointSize);
  if NOT Assigned(FFont) then
    raise Exception.CreateFmt('TTF_OpenFontIO failed: %s', [String(SDL_GetError)]);
  Flags:=TTF_STYLE_NORMAL;
  if ASpec.Weight IN [gfwSemiBold, gfwBold] then Flags:=Flags OR TTF_STYLE_BOLD;
  if ASpec.Slant = gfsItalic then Flags:=Flags OR TTF_STYLE_ITALIC;
  if Flags <> TTF_STYLE_NORMAL then TTF_SetFontStyle(FFont, Flags);
  if NOT FEmbeddedOnly then OpenEmojiFont;
end;

procedure TGuiSDLTTFFontRenderer.SetRasterScale(AValue: Single);
var
  Raster: TGuiSDLTTFFontRenderer;
  Spec: TGuiFontSpec;
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 1) OR (AValue > 4) then raise EArgumentException.Create('Raster scale must be 1..4');
  if AValue = FRasterScale then Exit;
  { Layout and caret metrics stay in logical units. Rebuild only the face used
    to rasterize textures, leaving the original face and its hints unchanged. }
  Raster:=nil;
  if AValue > 1 then
  begin
    Spec:=FSpec;
    Spec.PointSize:=Spec.PointSize * AValue;
    if Length(FEmbeddedFontData) > 0 then
      Raster:=TGuiSDLTTFFontRenderer.CreateFromMemory(@FEmbeddedFontData[0], Length(FEmbeddedFontData), Spec, NOT FEmbeddedOnly)
    else Raster:=TGuiSDLTTFFontRenderer.Create(Spec);
  end;
  ClearCache;
  FRasterFont.Free;
  FRasterFont:=Raster;
  FRasterScale:=AValue;
end;

destructor TGuiSDLTTFFontRenderer.Destroy;
var
  I: Integer;
begin
  ClearCache;
  FRasterFont.Free;
  if Assigned(FFont) then
  begin
    TTF_CloseFont(FFont);
    FFont:=nil;
  end;

  if Assigned(FEmojiFont) then TTF_CloseFont(FEmojiFont);
  for I:=Low(FTextFaces) to High(FTextFaces) do
    if Assigned(FTextFaces[I]) then TTF_CloseFont(FTextFaces[I]);
  if FAcquiredTTF then
    ReleaseTTF;

  inherited Destroy;
end;

function TGuiSDLTTFFontRenderer.BucketFor(const AText: String; const AColor: TGuiColor; ARenderer: PSDL_Renderer): Integer;
var
  Hash: Cardinal;
  I: Integer;
begin
  { Rotate and mix without relying on unchecked integer arithmetic. }
  Hash:=(Cardinal(AColor.R) SHL 24) OR (AColor.G SHL 16) OR (AColor.B SHL 8) OR AColor.A;
  Hash:=Hash XOR Cardinal(NativeUInt(ARenderer) SHR 4);
  for I:=1 to Length(AText) do
    Hash:=((Hash SHL 5) OR (Hash SHR 27)) XOR Ord(AText[I]);
  Result:=Hash MOD CACHE_BUCKETS;
end;

procedure TGuiSDLTTFFontRenderer.Touch(ANode: TCacheNode);
begin
  if FNewest = ANode then Exit;
  if Assigned(ANode.FNewer) then ANode.FNewer.FOlder:=ANode.FOlder;
  if Assigned(ANode.FOlder) then ANode.FOlder.FNewer:=ANode.FNewer;
  if FOldest = ANode then FOldest:=ANode.FNewer;
  ANode.FOlder:=FNewest;
  ANode.FNewer:=nil;
  if Assigned(FNewest) then FNewest.FNewer:=ANode;
  FNewest:=ANode;
  if NOT Assigned(FOldest) then FOldest:=ANode;
end;

procedure TGuiSDLTTFFontRenderer.RemoveOldest(AEvicted: Boolean);
var
  Node, Previous: TCacheNode;
begin
  Node:=FOldest;
  FOldest:=Node.FNewer;
  if Assigned(FOldest) then FOldest.FOlder:=nil
  else FNewest:=nil;
  Previous:=FBuckets[Node.FBucket];
  if Previous = Node then FBuckets[Node.FBucket]:=Node.FNext
  else
  begin
    while Previous.FNext <> Node do Previous:=Previous.FNext;
    Previous.FNext:=Node.FNext;
  end;
  Dec(FCacheCount);
  Dec(FCacheBytes, Node.FBytes);
  Dec(FTextureBytes, Int64(Node.FTexture.w) * Node.FTexture.h * 4);
  if AEvicted then Inc(FCacheEvictions);
  SDL_DestroyTexture(Node.FTexture);
  Node.Free;
end;

procedure TGuiSDLTTFFontRenderer.SetCacheLimit(AValue: Int64);
begin
  if AValue < 0 then raise EArgumentOutOfRangeException.Create('Negative font cache limit');
  FCacheLimit:=AValue;
  while FCacheBytes > AValue do RemoveOldest(True);
end;

function TGuiSDLTTFFontRenderer.FindTexture(ABucket: Integer; const AText: String; const AColor: TGuiColor;
  ARenderer: PSDL_Renderer): PSDL_Texture;
var
  Node: TCacheNode;
begin
  Result:=nil;
  Node:=FBuckets[ABucket];
  while Assigned(Node) do
  begin
    if (Node.FRenderer = ARenderer) AND (Node.FText = AText) AND CompareMem(@Node.FColor, @AColor, SizeOf(AColor)) then
    begin
      Inc(FCacheHits);
      Touch(Node);
      Exit(Node.FTexture);
    end;
    Node:=Node.FNext;
  end;
  Inc(FCacheMisses);
end;

function TGuiSDLTTFFontRenderer.KeepTexture(ABucket: Integer; const AText: String; const AColor: TGuiColor;
  ARenderer: PSDL_Renderer; ATexture: PSDL_Texture): Boolean;
var
  Pixels, Cost: Int64;
  Node: TCacheNode;
begin
  Result:=False;
  Pixels:=Int64(ATexture.w) * ATexture.h;
  if Pixels > 65536 then Exit;
  Cost:=Pixels * 4 + Int64(Length(AText)) * SizeOf(Char) + TCacheNode.InstanceSize;
  if Cost > FCacheLimit then Exit;

  while (FCacheCount >= MAX_ENTRIES) OR (FCacheBytes > FCacheLimit - Cost) do RemoveOldest(True);
  Node:=TCacheNode.Create;
  Node.FText:=AText;
  Node.FColor:=AColor;
  Node.FRenderer:=ARenderer;
  Node.FTexture:=ATexture;
  Node.FBytes:=Cost;
  Node.FBucket:=ABucket;
  Node.FNext:=FBuckets[ABucket];
  FBuckets[ABucket]:=Node;
  Touch(Node);
  Inc(FCacheCount);
  Inc(FCacheBytes, Cost);
  Inc(FTextureBytes, Pixels * 4);
  if FCacheBytes > FPeakCacheBytes then FPeakCacheBytes:=FCacheBytes;
  Result:=True;
end;

procedure TGuiSDLTTFFontRenderer.ClearCache;
begin
  FVisualMeasured:=False;
  Inc(FMetricsRevision);
  while Assigned(FOldest) do RemoveOldest(False);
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

function TGuiSDLTTFFontRenderer.TextFallback(ABase: Cardinal): PTTF_Font;
{$IFDEF MSWINDOWS}
const
  Files: array[0..6] of String = ('seguisym.ttf', 'cambria.ttc', 'msyh.ttc',
    'YuGothM.ttc', 'meiryo.ttc', 'malgun.ttf', 'NotoSansJP-VF.ttf');
var
  I, First, Last: Integer;
  Path: UTF8String;
{$ENDIF}
begin
  Result:=FFont;
  if FEmbeddedOnly then Exit;
  {$IFDEF MSWINDOWS}
  { Open large language fonts only for relevant missing characters. Each
    size, including a scaled raster renderer, owns its own font handles. }
  case ABase of
    $1100..$11FF, $2E80..$A4CF, $A960..$A97F, $AC00..$D7FF, $F900..$FAFF,
    $FE10..$FE1F, $FE30..$FE4F, $FF01..$FFEF, $20000..$323AF:
      begin
        First:=2;
        Last:=High(FTextFaces);
      end;
    $2000..$2BFF, $1D000..$1D7FF, $1F000..$1FAFF:
      begin
        First:=0;
        Last:=1;
      end;
    else Exit;
  end;
  for I:=First to Last do
  begin
    if NOT FFaceTried[I] then
    begin
      FFaceTried[I]:=True;
      Path:=UTF8String(GetEnvironmentVariable('WINDIR') + '\Fonts\' + Files[I]);
      if FileExists(String(Path)) then FTextFaces[I]:=TTF_OpenFont(PAnsiChar(Path), FSpec.PointSize);
    end;
    if Assigned(FTextFaces[I]) AND TTF_FontHasGlyph(FTextFaces[I], ABase) then Exit(FTextFaces[I]);
  end;
  {$ENDIF}
end;

function TGuiSDLTTFFontRenderer.LayoutFontRuns(const AText: String; out ARuns: TFontRuns; out ASize: TGuiSize): Boolean;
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
    if NOT Assigned(FEmojiFont) OR NOT TTF_FontHasGlyph(FEmojiFont, Base) then
    begin
      if Missing then Result:=TextFallback(Base);
      Exit;
    end;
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
      NOT TTF_FontHasGlyph(FFont, Scalar) then
    begin
      Result:=True;
      Break;
    end;
  end;
  if NOT Result then Exit;
  Result:=False;

  { Keep adjacent text of the same face together for shaping and kerning.
    Each complete emoji aligns independently. }
  Stops:=GuiGraphemeBoundaries(AText);
  SetLength(ARuns, Length(Stops) - 1);
  Used:=0;
  for I:=0 to High(Stops) - 1 do
  begin
    Face:=GraphemeFont(Stops[I], Stops[I + 1]);
    if Face <> FFont then Result:=True;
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
  Scale:=1;
  if FBitmapEmoji then Scale:=FSpec.PointSize / Max(1, TTF_GetFontHeight(FEmojiFont));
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
  if NOT LayoutFontRuns(AText, Runs, Size) then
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
        if Runs[I].FFont = FEmojiFont then
          Dest.y:=EmojiTop(Glyphs, Runs[I].FHeight, Composite.h, AColor.a)
        else if Runs[I].FFont <> FFont then
          Dest.y:=EnsureRange(TTF_GetFontAscent(FFont) - TTF_GetFontAscent(Runs[I].FFont), 0, Composite.h - Runs[I].FHeight);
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

  if LayoutFontRuns(AText, Runs, Result) then Exit;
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
begin
  DrawTextProfiled(ARenderer, AText, ARect, AColor, AHorizontalAlign, AVerticalAlign, nil);
end;

procedure TGuiSDLTTFFontRenderer.DrawTextProfiled(ARenderer: PSDL_Renderer; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign; AStats: TGuiFrameStats);
var
  Started, OldEvictions: UInt64;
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
  Logical: TGuiSize;
  Bucket: Integer;
  Cached: Boolean;
begin
  if (AText = '') OR (NOT Assigned(FFont)) OR (NOT Assigned(ARenderer)) then Exit;

  ClipEnabled:=SDL_RenderClipEnabled(ARenderer);
  SDL_GetRenderClipRect(ARenderer, @OldClipRect);
  NewClipRect.x:=Round(ARect.Left);
  NewClipRect.y:=Round(ARect.Top);
  NewClipRect.w:=Round(ARect.Width);
  NewClipRect.h:=Round(ARect.Height);

  if (NewClipRect.w <= 0) OR (NewClipRect.h <= 0) then Exit;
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

  Bucket:=BucketFor(AText, AColor, ARenderer);
  Texture:=FindTexture(Bucket, AText, AColor, ARenderer);
  Cached:=Assigned(Texture);
  OldEvictions:=FCacheEvictions;
  if NOT Cached then
  begin
    Color:=ToSDLColor(AColor);
    if Assigned(AStats) then Started:=AStats.Start else Started:=0;
    if Assigned(FRasterFont) then Surface:=FRasterFont.RenderTextSurface(AText, Color)
    else Surface:=RenderTextSurface(AText, Color);
    if Assigned(AStats) then AStats.Finish(grpRaster, Started);
    if NOT Assigned(Surface) then Exit;
    try
      if Assigned(AStats) then
      begin
        AStats.RecordTemporarySurface(UInt64(Surface.pitch) * UInt64(Surface.h));
        Started:=AStats.Start;
      end;
      Texture:=SDL_CreateTextureFromSurface(ARenderer, Surface);
      if Assigned(AStats) AND Assigned(Texture) then AStats.RecordUpload(Started);
    finally
      SDL_DestroySurface(Surface);
    end;
    if NOT Assigned(Texture) then Exit;
    Inc(FTextureUploads);
  end;

  try
    if NOT Cached then
    begin
      if Assigned(FRasterFont) then SDL_SetTextureScaleMode(Texture, SDL_SCALEMODE_LINEAR)
      else SDL_SetTextureScaleMode(Texture, SDL_SCALEMODE_NEAREST);
      Cached:=KeepTexture(Bucket, AText, AColor, ARenderer, Texture);
      if Assigned(AStats) then AStats.RecordText(False, FCacheEvictions - OldEvictions);
    end else
    if Assigned(AStats) then AStats.RecordText(True, 0);

    if Assigned(FRasterFont) then Logical:=MeasureText(AText) else Logical:=GuiSize(Texture.w, Texture.h);
    DestRect.w:=Logical.Width;
    DestRect.h:=Logical.Height;
    Origin:=TextOrigin(Logical, ARect, AHorizontalAlign, AVerticalAlign);
    DestRect.x:=Origin.X;
    DestRect.y:=Origin.Y;

    SDL_SetRenderClipRect(ARenderer, @NewClipRect);
    try
      if Assigned(AStats) then Started:=AStats.Start else Started:=0;
      SDL_RenderTexture(ARenderer, Texture, nil, @DestRect);
      if Assigned(AStats) then AStats.Submit(Started);
    finally
      if ClipEnabled then
        SDL_SetRenderClipRect(ARenderer, @OldClipRect)
      else
        SDL_SetRenderClipRect(ARenderer, nil);
    end;
  finally
    if NOT Cached then SDL_DestroyTexture(Texture);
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

procedure TGuiSDLTTFFontCollection.SetRasterScale(AScale: Single);
var
  I: Integer;
begin
  for I:=0 to FCount - 1 do
    TGuiSDLTTFFontRenderer(FEntries[I].Renderer).RasterScale:=AScale;
  if Assigned(FDefaultFont) then FDefaultFont.RasterScale:=AScale;
end;

procedure TGuiSDLTTFFontCollection.ClearCache;
var
  I: Integer;
begin
  for I:=0 to FCount - 1 do
    TGuiSDLTTFFontRenderer(FEntries[I].Renderer).ClearCache;
  if Assigned(FDefaultFont) then FDefaultFont.ClearCache;
end;

procedure TGuiSDLTTFFontCollection.RecordUsage(AStats: TGuiFrameStats; AAdditional: TGuiSDLTTFFontRenderer);
var
  I: Integer;

  procedure IncludeFont(AFont: TGuiSDLTTFFontRenderer; AIndex: Integer);
  var
    J: Integer;
  begin
    if NOT Assigned(AFont) then Exit;
    for J:=0 to AIndex - 1 do
      if FEntries[J].Renderer = AFont then Exit;
    AStats.RecordFonts(AFont.CacheCount, AFont.TextureBytes);
  end;

begin
  for I:=0 to FCount - 1 do IncludeFont(TGuiSDLTTFFontRenderer(FEntries[I].Renderer), I);
  IncludeFont(FDefaultFont, FCount);
  if AAdditional <> FDefaultFont then IncludeFont(AAdditional, FCount);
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
  AddFont(Spec).RasterScale:=Base.RasterScale;
end;

function TGuiSDLTTFFontCollection.GetFontName(AIndex: Integer): String;
begin
  if (AIndex < 0) OR (AIndex >= FCount) then raise EArgumentOutOfRangeException.Create('Invalid font index');
  Result:=FEntries[AIndex].Name;
end;

function TGuiSDLTTFFontCollection.GetFontByName(const AName: String): TGuiSDLTTFFontRenderer;
begin
  Result:=FindFont(AName);
end;

end.
