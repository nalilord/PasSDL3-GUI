unit TestLab.Desktop;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, SDL3, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls, PasSDL3.GUI.Types;

type
  TTestLabGrid = class(TGuiPanel)
  private
    FGrid, FVirtual: TGuiDataGrid;
    FPaged: TGuiCheckBox;
    FQueue: array of IGuiPageRequest;
    FReady: UInt64;
    FFilter: TGuiSearchEdit;
    FSource: TGuiSegmentedButton;
    FStatus: TGuiLabel;
    FReads: Integer;
    procedure FetchPage(const ARequest: IGuiPageRequest);
    procedure SwitchPaging(Sender: TGuiControl);
    procedure DeliverPages;
    function CreateGrid: TGuiDataGrid;
    function ReadValue(Sender: TGuiControl; ARow, AColumn: Integer): String;
    procedure SwitchSource(Sender: TGuiControl);
    procedure Filter(Sender: TGuiControl);
    procedure UpdateInfo(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    property Paged: TGuiCheckBox read FPaged;
    property Grid: TGuiDataGrid read FGrid;
    property VirtualGrid: TGuiDataGrid read FVirtual;
    property Source: TGuiSegmentedButton read FSource;
    property Search: TGuiSearchEdit read FFilter;
    property Reads: Integer read FReads;
  end;

  TTestLabCommands = class(TGuiPanel)
  private
    FPalette: TGuiCommandPalette;
    FTags: TGuiTagEdit;
    FHotkey: TGuiHotkeyEdit;
    FPath: TGuiBreadcrumb;
    FStatus: TGuiLabel;
    procedure Navigate(Sender: TGuiControl);
    procedure AssignKey(Sender: TGuiControl);
    procedure ResetTags;
    procedure Execute(Sender: TGuiControl; const AID: String);
  public
    constructor Create; override;
    property Palette: TGuiCommandPalette read FPalette;
    property Tags: TGuiTagEdit read FTags;
    property Shortcut: TGuiHotkeyEdit read FHotkey;
    property Breadcrumb: TGuiBreadcrumb read FPath;
  end;

  TTestLabFiles = class(TGuiPanel)
  private type
    TLoadImage = function(AName: PAnsiChar): PSDL_Surface; cdecl;
  private
    FRenderer: PSDL_Renderer;
    FLibrary: PSDL_SharedObject;
    FLoadPNG: TLoadImage;
    FTextures: TList;
    FBrowser: TGuiFileBrowser;
    FStatus: TGuiLabel;
    procedure ClearPreviews(Sender: TGuiControl);
    procedure OpenFile(Sender: TGuiControl);
    function Preview(Sender: TGuiControl; const AFileName: String): TGuiDrawable;
  public
    constructor CreateBrowser(ARenderer: PSDL_Renderer);
    destructor Destroy; override;
    property Browser: TGuiFileBrowser read FBrowser;
  end;

implementation

function LabLabel(AParent: TGuiControl; const ACaption: String; X, Y, W: Integer; AHeading: Boolean = False): TGuiLabel;
begin
  Result:=TGuiLabel.Create;
  Result.Caption:=ACaption;
  Result.FontName:='inspector';
  if AHeading then Result.FontName:='inspector-heading' else Result.StyleClass:='Muted';
  Result.Bounds:=GuiRect(X, Y, W, 28);
  AParent.Add(Result);
end;

function TTestLabGrid.CreateGrid: TGuiDataGrid;
begin
  Result:=TGuiDataGrid.Create;
  Result.Bounds:=GuiRect(10, 52, 952, 440);
  Result.FontName:='inspector';
  Result.AddColumn('ID', 84, ggdInteger, True);
  Result.AddColumn('Clip name', 282);
  Result.AddColumn('Collection', 184);
  Result.AddColumn('Frames', 135, ggdInteger);
  Result.AddColumn('Gain (dB)', 132, ggdFloat);
  Result.AddColumn('Include', 132, ggdBoolean);
  Add(Result);
end;

const
  CLIPS: array[0..15] of String = ('Alpenglow', 'Forest mist', 'Lake mirror', 'Falls', 'Headland', 'Lighthouse',
    'Low tide', 'Last light', 'Rain on glass', 'Dining car', 'Window seat', 'After hours', 'Station wagon', 'Mountain pass', 'Snow cabin', 'Embers');
  BINS: array[0..3] of String = ('Wilderness', 'Coast', 'City lights', 'Road trip');

constructor TTestLabGrid.Create;
var I: Integer;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  FGrid:=CreateGrid;
  for I:=0 to High(CLIPS) do
    FGrid.AddRow([IntToStr(1001 + I), CLIPS[I], BINS[I DIV 4], IntToStr(120 + I * 47 MOD 480),
      '-' + IntToStr(I * 7 MOD 12) + '.5', BoolToStr((I MOD 4) <> 2, True)]);
  FGrid.SelectCell(3, 1);
  FGrid.OnChange:=UpdateInfo;
  FVirtual:=CreateGrid;
  FVirtual.ReadOnly:=True;
  FVirtual.SortOnHeaderClick:=False;
  for I:=6 to 99 do FVirtual.AddColumn('Metadata ' + IntToStr(I - 5), 164);
  FVirtual.ColumnLayout.FrozenColumns:=1;
  FVirtual.ColumnLayout.FrozenRows:=1;
  FVirtual.SetVirtualRows(1000000, ReadValue);
  FSource:=TGuiSegmentedButton.Create;
  FSource.Bounds:=GuiRect(10, 10, 288, 32);
  FSource.AddItem('Edit clips');
  FSource.AddItem('1 million rows');
  FSource.SelectedIndex:=0;
  FSource.OnChange:=SwitchSource;
  Add(FSource);
  FStatus:=LabLabel(Self, '', 320, 12, 340);
  FFilter:=TGuiSearchEdit.Create;
  FFilter.Bounds:=GuiRect(674, 10, 288, 32);
  FFilter.Placeholder:='Filter all columns';
  FFilter.OnSearch:=Filter;
  Add(FFilter);
  FPaged:=TGuiCheckBox.Create;
  FPaged.Caption:='Simulate delayed pages';
  FPaged.FontName:='inspector';
  FPaged.Bounds:=FFilter.Bounds;
  FPaged.OnChange:=SwitchPaging;
  Add(FPaged);
  SwitchSource(Self);
end;

function TTestLabGrid.ReadValue(Sender: TGuiControl; ARow, AColumn: Integer): String;
begin
  Inc(FReads);
  case AColumn of
    0: Result:=IntToStr(ARow + 1);
    1: Result:=CLIPS[ARow MOD 16] + '  /  Take ' + IntToStr(ARow DIV 16 + 1);
    2: Result:=BINS[(ARow DIV 4) MOD 4];
    3: Result:=IntToStr(120 + ARow * 47 MOD 480);
    4: Result:='-' + IntToStr(ARow * 7 MOD 12) + '.5';
    5: Result:=BoolToStr(ARow MOD 4 <> 2, True);
  else
    Result:=IntToStr(ARow + 1) + '  /  ' + IntToStr(AColumn - 5);
  end;
end;

procedure TTestLabGrid.FetchPage(const ARequest: IGuiPageRequest);
begin
  if Length(FQueue) = 0 then FReady:=TThread.GetTickCount64 + 320;
  SetLength(FQueue, Length(FQueue) + 1);
  FQueue[High(FQueue)]:=ARequest;
end;

procedure TTestLabGrid.DeliverPages;
var I, J, K, Row: Integer;
    Request: IGuiPageRequest;
    Values: TGuiPageValues;
begin
  for I:=High(FQueue) downto 0 do
  begin
    Request:=FQueue[I];
    if Request.Cancelled then Continue;
    SetLength(Values, Request.RowCount * Request.ColumnCount);
    for J:=0 to Request.RowCount - 1 do
    begin
      Row:=Request.FirstRow + J;
      for K:=0 to Request.ColumnCount - 1 do
        Values[J * Request.ColumnCount + K]:=ReadValue(Self, Row, Request.FirstColumn + K);
    end;
    Request.Complete(Values);
  end;
  FQueue:=nil;
end;

procedure TTestLabGrid.PaintSelf(ACanvas: TGuiCanvas);
begin
  inherited;
  if (Length(FQueue) > 0) AND (TThread.GetTickCount64 >= FReady) then DeliverPages;
end;

procedure TTestLabGrid.SwitchPaging(Sender: TGuiControl);
begin
  FQueue:=nil;
  FVirtual.SortByColumn(-1);
  if FPaged.Checked then FVirtual.SetPagedRows(1000000, FetchPage)
  else FVirtual.SetVirtualRows(1000000, ReadValue);
end;

procedure TTestLabGrid.SwitchSource(Sender: TGuiControl);
begin
  FGrid.Visible:=FSource.SelectedIndex = 0;
  FVirtual.Visible:=NOT FGrid.Visible;
  FFilter.Visible:=FGrid.Visible;
  FPaged.Visible:=FVirtual.Visible;
  UpdateInfo(Self);
end;

procedure TTestLabGrid.Filter(Sender: TGuiControl);
begin
  FGrid.Filter:=FFilter.Text;
  UpdateInfo(Self);
end;

procedure TTestLabGrid.UpdateInfo(Sender: TGuiControl);
begin
  if FGrid.Visible then FStatus.Caption:=IntToStr(FGrid.VisibleCount) + ' clips   /   Double-click a value to edit'
  else FStatus.Caption:='100 columns   /   Shift + wheel to scroll across';
end;

constructor TTestLabCommands.Create;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  LabLabel(Self, 'Project location', 20, 12, 426, True);
  FPath:=TGuiBreadcrumb.Create;
  FPath.Bounds:=GuiRect(18, 48, 432, 34);
  FPath.Items.Text:='Studio'#10'Projects'#10'Documentaries'#10'Northern Lights'#10'Episode 03'#10'Coast'#10'Last light';
  FPath.OnNavigate:=Navigate;
  Add(FPath);
  LabLabel(Self, 'Open the overflow menu to visit a hidden folder.', 20, 86, 440);
  LabLabel(Self, 'Clip tags', 20, 144, 426, True);
  FTags:=TGuiTagEdit.Create;
  FTags.Bounds:=GuiRect(18, 180, 432, 38);
  FTags.Placeholder:='Add tag';
  FTags.Suggestions.Text:='Approved'#10'Archive'#10'Atmosphere'#10'Colour'#10'Music'#10'Review'#10'Sound effects';
  Add(FTags);
  ResetTags;
  LabLabel(Self, 'Type "a" for suggestions. Use Left and Delete to remove a tag.', 20, 222, 440);
  LabLabel(Self, 'Approve clip shortcut', 20, 280, 426, True);
  FHotkey:=TGuiHotkeyEdit.Create;
  FHotkey.Bounds:=GuiRect(18, 316, 432, 36);
  Add(FHotkey);
  LabLabel(Self, 'Press a key combination to update the palette. Delete clears it.', 20, 356, 440);
  LabLabel(Self, 'Last action', 20, 420, 426, True);
  FStatus:=LabLabel(Self, '', 20, 452, 440);
  LabLabel(Self, 'Command palette', 490, 12, 440, True);
  FPalette:=TGuiCommandPalette.Create;
  FPalette.Bounds:=GuiRect(486, 48, 466, 390);
  FPalette.OnExecute:=Execute;
  Add(FPalette);
  FHotkey.OnChange:=AssignKey;
  FHotkey.SetShortcut(13, [gemCtrl]);
  Navigate(Self);
  LabLabel(Self, 'Search by name, shortcut or keyword. Press Enter to run.', 490, 452, 460);
end;

procedure TTestLabCommands.AssignKey(Sender: TGuiControl);
begin
  FPalette.ClearCommands;
  FPalette.AddCommand('approve', 'Approve clip', FHotkey.ShortcutText, 'tag green');
  FPalette.AddCommand('review', 'Mark for review', '', 'tag orange');
  FPalette.AddCommand('archive', 'Add to archive', '', 'tag blue');
  FPalette.AddCommand('clear', 'Remove all tags');
  FPalette.AddCommand('reset', 'Reset clip tags');
  FPalette.AddCommand('home', 'Go to project root', '', 'navigate folder');
  FPalette.AddCommand('clip', 'Go to current clip', '', 'navigate folder');
  FPalette.AddCommand('key', 'Change approval shortcut', '', 'hotkey');
  FPalette.AddCommand('restore', 'Restore default shortcut');
  FPalette.AddCommand('export', 'Export project', 'Ctrl+E');
  FPalette.CommandEnabled[FPalette.Count - 1]:=False;
  FStatus.Caption:='Updated approval shortcut';
end;

procedure TTestLabCommands.Navigate(Sender: TGuiControl);
begin
  FStatus.Caption:='Selected   /   ' + FPath.Items[FPath.SelectedIndex];
end;

procedure TTestLabCommands.ResetTags;
begin
  FTags.ClearTags;
  FTags.AddTag('Coast', GuiColor(46, 106, 164));
  FTags.AddTag('Review', GuiColor(165, 92, 40));
end;

procedure TTestLabCommands.Execute(Sender: TGuiControl; const AID: String);
begin
  FStatus.Caption:='Command   /   ' + AID;
  if AID = 'approve' then FTags.AddTag('Approved', GuiColor(30, 128, 95))
  else if AID = 'review' then FTags.AddTag('Review', GuiColor(165, 92, 40))
  else if AID = 'archive' then FTags.AddTag('Archive', GuiColor(46, 106, 164))
  else if AID = 'clear' then FTags.ClearTags
  else if AID = 'reset' then ResetTags
  else if AID = 'home' then FPath.Navigate(0)
  else if AID = 'clip' then FPath.Navigate(FPath.Items.Count - 1)
  else if AID = 'key' then Context.SetFocus(FHotkey)
  else if AID = 'restore' then FHotkey.SetShortcut(13, [gemCtrl]);
end;


function ExampleDirectory: String;
var Dir, Parent, Candidate: String;
begin
  Result:=GetCurrentDir;
  Dir:=ExtractFileDir(ExpandFileName(ParamStr(0)));
  repeat
    Candidate:=IncludeTrailingPathDelimiter(Dir) + 'Docs' + PathDelim + 'images';
    if DirectoryExists(Candidate) then Exit(Candidate);
    Candidate:=IncludeTrailingPathDelimiter(Dir) + 'Examples' + PathDelim + '01_test_lab';
    if DirectoryExists(Candidate) then Exit(Candidate);
    Parent:=ExtractFileDir(Dir);
    if Parent = Dir then Exit;
    Dir:=Parent;
  until False;
end;

constructor TTestLabFiles.CreateBrowser(ARenderer: PSDL_Renderer);
begin
  inherited Create;
  FRenderer:=ARenderer;
  FTextures:=TList.Create;
  FLibrary:=SDL_LoadObject(PAnsiChar(UTF8String(SDL_LibName)));
  if Assigned(FLibrary) then FLoadPNG:=TLoadImage(SDL_LoadFunction(FLibrary, 'SDL_LoadPNG'));
  Bounds:=GuiRect(18, 82, 972, 504);
  FBrowser:=TGuiFileBrowser.Create;
  FBrowser.Bounds:=GuiRect(10, 10, 952, 452);
  FBrowser.FontName:='inspector';
  FBrowser.Thumbnails.ThumbnailWidth:=172;
  FBrowser.Thumbnails.ThumbnailHeight:=102;
  FBrowser.OnThumbnail:=Preview;
  FBrowser.OnOpen:=OpenFile;
  FBrowser.OnNavigate:=ClearPreviews;
  Add(FBrowser);
  FStatus:=LabLabel(Self, '', 14, 466, 946);
  FBrowser.View:=gfvThumbnails;
  FBrowser.OpenDirectory(ExampleDirectory);
end;

destructor TTestLabFiles.Destroy;
begin
  ClearPreviews(nil);
  FTextures.Free;
  if Assigned(FLibrary) then SDL_UnloadObject(FLibrary);
  inherited;
end;

procedure TTestLabFiles.ClearPreviews(Sender: TGuiControl);
var I: Integer;
begin
  if NOT Assigned(FTextures) then Exit;
  for I:=0 to FTextures.Count - 1 do SDL_DestroyTexture(PSDL_Texture(FTextures[I]));
  FTextures.Clear;
  if Assigned(Sender) then FStatus.Caption:='Double-click a file to report its name here. Files stay on disk.';
end;

procedure TTestLabFiles.OpenFile(Sender: TGuiControl);
begin
  FStatus.Caption:='Open requested   /   ' + ExtractFileName(FBrowser.SelectedPath);
end;

function TTestLabFiles.Preview(Sender: TGuiControl; const AFileName: String): TGuiDrawable;
var Surface, Small: PSDL_Surface;
    Texture: PSDL_Texture;
    Path: UTF8String;
    Ext: String;
    Scale: Double;
begin
  Result:=GuiEmptyDrawable;
  Ext:=LowerCase(ExtractFileExt(AFileName));
  Path:=UTF8String(AFileName);
  if Ext = '.bmp' then Surface:=SDL_LoadBMP(PAnsiChar(Path))
  else if (Ext = '.png') AND Assigned(FLoadPNG) then Surface:=FLoadPNG(PAnsiChar(Path))
  else Exit;
  if NOT Assigned(Surface) then Exit;
  try
    Scale:=Min(1.0, Min(384 / Surface^.w, 256 / Surface^.h));
    Small:=SDL_ScaleSurface(Surface, Max(1, Round(Surface^.w * Scale)), Max(1, Round(Surface^.h * Scale)), SDL_SCALEMODE_LINEAR);
    if NOT Assigned(Small) then Exit;
    try
      Texture:=SDL_CreateTextureFromSurface(FRenderer, Small);
      if NOT Assigned(Texture) then Exit;
      FTextures.Add(Texture);
      Result:=GuiImageDrawable(Texture, GuiRect(0, 0, Small^.w, Small^.h));
    finally
      SDL_DestroySurface(Small);
    end;
  finally
    SDL_DestroySurface(Surface);
  end;
end;

end.
