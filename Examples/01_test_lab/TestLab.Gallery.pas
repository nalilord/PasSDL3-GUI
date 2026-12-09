unit TestLab.Gallery;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, SDL3, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Resources;

type
  TTestLabGallery = class(TGuiPanel)
  private
    FBins: TGuiListBox;
    FList: TGuiThumbnailList;
    FSize: TGuiSlider;
    FHeading, FStatus: TGuiLabel;
    FResources: TGuiResourceCatalog;
    procedure SelectBin(Sender: TGuiControl);
    procedure ResizeTiles(Sender: TGuiControl);
    procedure UpdateStatus(Sender: TGuiControl);
  public
    constructor CreateGallery(AResources: TGuiResourceCatalog);
    property Collections: TGuiListBox read FBins;
    property Thumbnails: TGuiThumbnailList read FList;
  end;

function LoadTestLabStills(ARenderer: PSDL_Renderer; AResources: TGuiResourceCatalog): PSDL_Texture;

implementation

const
  STILL_NAMES: array[0..15] of String = ('Alpenglow', 'Forest mist', 'Lake mirror', 'Falls',
    'Headland', 'Lighthouse', 'Low tide', 'Last light', 'Rain on glass', 'Dining car', 'Window seat', 'After hours',
    'Station wagon', 'Mountain pass', 'Snow cabin', 'Embers');

function LoadTestLabStills(ARenderer: PSDL_Renderer; AResources: TGuiResourceCatalog): PSDL_Texture;
var Directory, Parent, FileName: String;
    Path: UTF8String;
    Surface: PSDL_Surface;
    I, W, H: Integer;
begin
  Result:=nil;
  Directory:=ExtractFileDir(ExpandFileName(ParamStr(0)));
  FileName:=IncludeTrailingPathDelimiter(Directory) + 'Stills.bmp';
  while NOT FileExists(FileName) do
  begin
    FileName:=IncludeTrailingPathDelimiter(Directory) + 'Examples' + PathDelim + '01_test_lab' + PathDelim + 'Assets' + PathDelim + 'Stills.bmp';
    if FileExists(FileName) then Break;
    Parent:=ExtractFileDir(Directory);
    if Parent = Directory then Exit;
    Directory:=Parent;
  end;
  Path:=UTF8String(FileName);
  Surface:=SDL_LoadBMP(PAnsiChar(Path));
  if NOT Assigned(Surface) then raise Exception.Create(String(SDL_GetError));
  try
    if (Surface^.w < 4) OR (Surface^.h < 4) OR (Surface^.w MOD 4 <> 0) OR (Surface^.h MOD 4 <> 0) then
      raise Exception.Create('Stills.bmp must contain four equal columns and four equal rows');
    W:=Surface^.w DIV 4;
    H:=Surface^.h DIV 4;
    Result:=SDL_CreateTextureFromSurface(ARenderer, Surface);
    if NOT Assigned(Result) then raise Exception.Create(String(SDL_GetError));
    try
      for I:=0 to High(STILL_NAMES) do
        AResources.RegisterRegion(STILL_NAMES[I], Result, GuiRect((I MOD 4) * W, (I DIV 4) * H, W, H));
    except
      SDL_DestroyTexture(Result);
      raise;
    end;
  finally
    SDL_DestroySurface(Surface);
  end;
end;

constructor TTestLabGallery.CreateGallery(AResources: TGuiResourceCatalog);
var LabelControl: TGuiLabel;
begin
  inherited Create;
  FResources:=AResources;
  Bounds:=GuiRect(18, 82, 970, 506);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Collections';
  LabelControl.FontName:='inspector-heading';
  LabelControl.Bounds:=GuiRect(10, 0, 148, 32);
  Add(LabelControl);
  FHeading:=TGuiLabel.Create;
  FHeading.FontName:='inspector-heading';
  FHeading.Bounds:=GuiRect(180, 0, 360, 32);
  Add(FHeading);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Preview size';
  LabelControl.FontName:='inspector';
  LabelControl.Bounds:=GuiRect(704, 0, 90, 30);
  Add(LabelControl);
  FSize:=TGuiSlider.Create;
  FSize.Bounds:=GuiRect(806, 0, 156, 30);
  FSize.MinValue:=80;
  FSize.MaxValue:=230;
  FSize.Value:=166;
  FSize.Live:=True;
  FSize.OnChange:=ResizeTiles;
  Add(FSize);
  FBins:=TGuiListBox.Create;
  FBins.FontName:='inspector';
  FBins.Bounds:=GuiRect(0, 34, 160, 432);
  FBins.AddItem('All stills');
  FBins.AddItem('Highlands');
  FBins.AddItem('Coast');
  FBins.AddItem('City');
  FBins.AddItem('On the road');
  Add(FBins);
  FList:=TGuiThumbnailList.Create;
  FList.FontName:='inspector';
  FList.Bounds:=GuiRect(168, 34, 802, 432);
  FList.OnSelect:=UpdateStatus;
  Add(FList);
  FStatus:=TGuiLabel.Create;
  FStatus.FontName:='inspector';
  FStatus.StyleClass:='Muted';
  FStatus.Bounds:=GuiRect(174, 472, 786, 28);
  Add(FStatus);
  ResizeTiles(nil);
  FBins.OnSelect:=SelectBin;
  SelectBin(FBins);
end;

procedure TTestLabGallery.SelectBin(Sender: TGuiControl);
var I, First, Last: Integer;
    Image: TGuiDrawable;
begin
  First:=0;
  Last:=-1;
  if FBins.SelectedIndex = 0 then
  begin
    First:=0;
    Last:=High(STILL_NAMES);
  end
  else if FBins.SelectedIndex > 0 then
  begin
    First:=(FBins.SelectedIndex - 1) * 4;
    Last:=First + 3;
  end;
  FList.ClearItems;
  for I:=First to Last do
  begin
    Image:=FResources.ImageDrawable(STILL_NAMES[I]);
    if Image.Kind = gdkNone then Image:=FResources.ImageDrawable('scene-' + IntToStr(I MOD 4));
    FList.AddItem(STILL_NAMES[I], Image);
  end;
  FList.SelectedIndex:=0;
  UpdateStatus(nil);
end;

procedure TTestLabGallery.ResizeTiles(Sender: TGuiControl);
begin
  FList.ThumbnailWidth:=Round(FSize.Value);
  FList.ThumbnailHeight:=Round(FSize.Value * 9 / 16);
end;

procedure TTestLabGallery.UpdateStatus(Sender: TGuiControl);
begin
  FHeading.Caption:='';
  if FBins.SelectedIndex >= 0 then FHeading.Caption:=FBins.Items[FBins.SelectedIndex];
  if FList.SelectedIndex >= 0 then
    FStatus.Caption:=Format('%s    /    %d of %d', [FList[FList.SelectedIndex].Caption, FList.SelectedIndex + 1, FList.Count])
  else FStatus.Caption:=IntToStr(FList.Count) + ' stills';
end;

end.
