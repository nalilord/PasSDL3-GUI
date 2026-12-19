unit TestLab.Gallery;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, SDL3, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Resources;

type
  TTestLabGallery = class(TGuiPanel)
  private
    FBins: TGuiListBox;
    FList: TGuiThumbnailList;
    FSelection: TGuiSelection;
    FRevision: UInt64;
    FSearch: TGuiSearchEdit;
    FPreferred: String;
    FNames: array of String;
    FFirstStill: Integer;
    FEmpty: TGuiLabel;
    FSize: TGuiSlider;
    FHeading, FStatus: TGuiLabel;
    FResources: TGuiResourceCatalog;
    function ValidateName(Sender: TGuiControl; AIndex: Integer; const ACaption: String): Boolean;
    procedure RenameStill(Sender: TGuiControl; AIndex: Integer; const AOldCaption, ANewCaption: String);
    procedure SelectBin(Sender: TGuiControl);
    procedure FilterStills(Sender: TGuiControl);
    procedure ResizeTiles(Sender: TGuiControl);
    procedure UpdateStatus(Sender: TGuiControl);
  public
    constructor CreateGallery(AResources: TGuiResourceCatalog);
    destructor Destroy; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    property Search: TGuiSearchEdit read FSearch;
    property Collections: TGuiListBox read FBins;
    property Thumbnails: TGuiThumbnailList read FList;
  end;

function LoadTestLabStills(ARenderer: PSDL_Renderer; AResources: TGuiResourceCatalog): PSDL_Texture;

implementation

uses StrUtils;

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
    I: Integer;
begin
  inherited Create;
  SetLength(FNames, Length(STILL_NAMES));
  for I:=0 to High(STILL_NAMES) do FNames[I]:=STILL_NAMES[I];
  FResources:=AResources;
  Bounds:=GuiRect(18, 82, 970, 506);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Collections';
  LabelControl.FontName:='inspector-heading';
  LabelControl.Bounds:=GuiRect(10, 0, 148, 32);
  Add(LabelControl);
  FHeading:=TGuiLabel.Create;
  FHeading.FontName:='inspector-heading';
  FHeading.Bounds:=GuiRect(180, 0, 188, 32);
  Add(FHeading);
  FSearch:=TGuiSearchEdit.Create;
  FSearch.Name:='Still search';
  FSearch.FontName:='inspector';
  FSearch.Bounds:=GuiRect(696, 2, 274, 26);
  FSearch.Placeholder:='Search stills';
  FSearch.OnSearch:=FilterStills;
  Add(FSearch);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Preview size';
  LabelControl.FontName:='inspector';
  LabelControl.Bounds:=GuiRect(400, 0, 90, 30);
  Add(LabelControl);
  FSize:=TGuiSlider.Create;
  FSize.Bounds:=GuiRect(490, 0, 172, 30);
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
  FList.Editable:=True;
  FList.OnValidateRename:=ValidateName;
  FList.OnRename:=RenameStill;
  FList.Bounds:=GuiRect(168, 34, 802, 432);
  FSelection:=TGuiSelection.Create;
  FList.Selection:=FSelection;
  FList.OnSelect:=UpdateStatus;
  Add(FList);
  FEmpty:=TGuiLabel.Create;
  FEmpty.FontName:='inspector';
  FEmpty.StyleClass:='Muted';
  FEmpty.Caption:='No matching stills. Try another name or clear the search.';
  FEmpty.TextHorizontalAlign:=ghtaCenter;
  FEmpty.Bounds:=GuiRect(180, 230, 776, 32);
  Add(FEmpty);
  FStatus:=TGuiLabel.Create;
  FStatus.FontName:='inspector';
  FStatus.StyleClass:='Muted';
  FStatus.Bounds:=GuiRect(174, 472, 786, 28);
  Add(FStatus);
  ResizeTiles(nil);
  FBins.OnSelect:=SelectBin;
  SelectBin(FBins);
end;

destructor TTestLabGallery.Destroy;
begin
  FSelection.Free;
  inherited;
end;

procedure TTestLabGallery.PaintSelf(ACanvas: TGuiCanvas);
begin
  inherited;
  if FRevision <> FSelection.Revision then UpdateStatus(nil);
end;

function TTestLabGallery.ValidateName(Sender: TGuiControl; AIndex: Integer; const ACaption: String): Boolean;
var I: Integer;
begin
  if Trim(ACaption) = '' then Exit(False);
  for I:=0 to High(FNames) do
    if SameText(FNames[I], ACaption) AND (FNames[I] <> FList[AIndex].Caption) then Exit(False);
  Result:=True;
end;

procedure TTestLabGallery.RenameStill(Sender: TGuiControl; AIndex: Integer; const AOldCaption, ANewCaption: String);
var I: Integer;
begin
  I:=FSearch.Suggestions.IndexOf(AOldCaption);
  if I < 0 then Exit;
  FNames[FFirstStill + I]:=ANewCaption;
  FSearch.Suggestions[I]:=ANewCaption;
  FPreferred:=ANewCaption;
  FilterStills(nil);
end;

procedure TTestLabGallery.SelectBin(Sender: TGuiControl);
var
  I, First, Last: Integer;
begin
  First:=0;
  Last:=High(STILL_NAMES);
  if FBins.SelectedIndex > 0 then
  begin
    First:=(FBins.SelectedIndex - 1) * 4;
    Last:=First + 3;
  end;
  FFirstStill:=First;
  FPreferred:='';
  FSelection.Clear;
  FSearch.Suggestions.BeginUpdate;
  try
    FSearch.Suggestions.Clear;
    if FBins.SelectedIndex >= 0 then
      for I:=First to Last do FSearch.Suggestions.Add(FNames[I]);
  finally
    FSearch.Suggestions.EndUpdate;
  end;
  FilterStills(nil);
end;

procedure TTestLabGallery.FilterStills(Sender: TGuiControl);
var
  I, Selected: Integer;
  Caption: String;
  Image: TGuiDrawable;
begin
  Selected:=0;
  FList.OnSelect:=nil;
  try
    FList.ClearItems;
    for I:=0 to FSearch.Suggestions.Count - 1 do
    begin
      Caption:=FSearch.Suggestions[I];
      if (FSearch.Text <> '') AND NOT ContainsText(Caption, FSearch.Text) then Continue;
      Image:=FResources.ImageDrawable(STILL_NAMES[FFirstStill + I]);
      if Image.Kind = gdkNone then Image:=FResources.ImageDrawable('scene-' + IntToStr(I MOD 4));
      if Caption = FPreferred then Selected:=FList.Count;
      FList.AddItem(Caption, Image);
    end;
    FList.SelectedIndex:=Selected;
    if (FSelection.Count = 0) AND (FList.SelectedIndex >= 0) then
      FSelection.Select(FList[FList.SelectedIndex].Caption);
  finally
    FList.OnSelect:=UpdateStatus;
  end;
  FEmpty.Visible:=FList.Count = 0;
  UpdateStatus(nil);
end;

procedure TTestLabGallery.ResizeTiles(Sender: TGuiControl);
begin
  FList.ThumbnailWidth:=Round(FSize.Value);
  FList.ThumbnailHeight:=Round(FSize.Value * 9 / 16);
end;

procedure TTestLabGallery.UpdateStatus(Sender: TGuiControl);
begin
  if Assigned(Sender) AND (FList.SelectedIndex >= 0) then FPreferred:=FList[FList.SelectedIndex].Caption;
  FHeading.Caption:='';
  if FBins.SelectedIndex >= 0 then FHeading.Caption:=FBins.Items[FBins.SelectedIndex];
  if FSearch.Text <> '' then FHeading.Caption:=Format('%s    %d / %d', [FHeading.Caption, FList.Count, FSearch.Suggestions.Count]);
  if FList.SelectedIndex >= 0 then
    FStatus.Caption:=Format('%s    /    %d of %d', [FList[FList.SelectedIndex].Caption, FList.SelectedIndex + 1, FList.Count])
  else FStatus.Caption:=IntToStr(FList.Count) + ' stills';
  FRevision:=FSelection.Revision;
  FStatus.Caption:=FStatus.Caption + Format('       %d selected      Ctrl / Shift or drag to select     F2 to rename', [FSelection.Count]);
end;

end.
