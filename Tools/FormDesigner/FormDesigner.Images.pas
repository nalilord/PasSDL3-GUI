unit FormDesigner.Images;

{ Loads the image files a form refers to, so the designer can show them. PNG,
  JPEG, BMP, GIF and TIFF go through the Windows imaging component. }

interface

uses
  SysUtils, Generics.Collections, SDL3, PasSDL3.GUI.Types;

type
  TFormImages = class
  private
    FRenderer: PSDL_Renderer;
    FTextures: TDictionary<String, PSDL_Texture>;
    FFolder: String;
    procedure SetFolder(const AValue: String);
    function LoadTexture(const AFileName: String): PSDL_Texture;
  public
    constructor Create(ARenderer: PSDL_Renderer);
    destructor Destroy; override;
    procedure Clear;
    { Files that cannot be read show as a gray area. }
    function Resolve(const AName: String): TGuiDrawable;
    property Folder: String read FFolder write SetFolder;
  end;

implementation

uses
  Winapi.Windows, Winapi.ActiveX, Winapi.Wincodec;

constructor TFormImages.Create(ARenderer: PSDL_Renderer);
begin
  inherited Create;
  FRenderer:=ARenderer;
  FTextures:=TDictionary<String, PSDL_Texture>.Create;
end;

destructor TFormImages.Destroy;
begin
  Clear;
  FTextures.Free;
  inherited;
end;

procedure TFormImages.Clear;
var
  Texture: PSDL_Texture;
begin
  for Texture IN FTextures.Values do
    if Assigned(Texture) then
      SDL_DestroyTexture(Texture);
  FTextures.Clear;
end;

procedure TFormImages.SetFolder(const AValue: String);
begin
  if FFolder = AValue then
    Exit;
  FFolder:=AValue;
  Clear;
end;

function TFormImages.LoadTexture(const AFileName: String): PSDL_Texture;
var
  Factory: IWICImagingFactory;
  Decoder: IWICBitmapDecoder;
  Frame: IWICBitmapFrameDecode;
  Converter: IWICFormatConverter;
  Width, Height: UINT;
  Pixels: TBytes;
  Surface: PSDL_Surface;
begin
  Result:=nil;
  if Failed(CoCreateInstance(CLSID_WICImagingFactory, nil, CLSCTX_INPROC_SERVER, IID_IWICImagingFactory, Factory)) OR
    Failed(Factory.CreateDecoderFromFilename(PChar(AFileName), GUID_NULL, GENERIC_READ, WICDecodeMetadataCacheOnDemand, Decoder)) OR
    Failed(Decoder.GetFrame(0, Frame)) OR Failed(Factory.CreateFormatConverter(Converter)) OR
    Failed(Converter.Initialize(Frame, GUID_WICPixelFormat32bppBGRA, WICBitmapDitherTypeNone, nil, 0, WICBitmapPaletteTypeCustom)) OR
    Failed(Converter.GetSize(Width, Height)) OR (Width = 0) OR (Height = 0) OR (Width > 16384) OR (Height > 16384) then
    Exit;
  SetLength(Pixels, NativeInt(Width) * Height * 4);
  if Failed(Converter.CopyPixels(nil, Width * 4, Length(Pixels), @Pixels[0])) then
    Exit;
  Surface:=SDL_CreateSurfaceFrom(Width, Height, SDL_PIXELFORMAT_ARGB8888, @Pixels[0], Width * 4);
  if NOT Assigned(Surface) then
    Exit;
  Result:=SDL_CreateTextureFromSurface(FRenderer, Surface);
  SDL_DestroySurface(Surface);
end;

function TFormImages.Resolve(const AName: String): TGuiDrawable;
var
  FileName: String;
  Texture: PSDL_Texture;
  Width, Height: Single;
begin
  Result:=GuiColorDrawable(GuiColor(128, 128, 128, 90));
  FileName:=AName;
  if ExtractFileDrive(FileName) = '' then
    FileName:=IncludeTrailingPathDelimiter(FFolder) + FileName;
  if NOT FTextures.TryGetValue(LowerCase(FileName), Texture) then
  begin
    Texture:=LoadTexture(FileName);
    { A file that is missing now may be there after the next edit. }
    if Assigned(Texture) then
      FTextures.Add(LowerCase(FileName), Texture);
  end;
  if Assigned(Texture) AND SDL_GetTextureSize(Texture, @Width, @Height) then
    Result:=GuiImageDrawable(Texture, GuiRect(0, 0, Width, Height));
end;

end.
