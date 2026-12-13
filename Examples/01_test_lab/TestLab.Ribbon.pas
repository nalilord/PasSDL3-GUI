unit TestLab.Ribbon;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls, PasSDL3.GUI.Actions, PasSDL3.GUI.Controls.TitleBar;

type
  TTestLabRibbon = class(TGuiTransparentPanel)
  private
    FBar: TGuiTitleBar;
    FRibbon: TGuiRibbon;
    FWidth: TGuiSlider;
    FMode: TGuiSegmentedButton;
    FStatus: TGuiLabel;
    FDocument: TGuiMemo;
    FGallery: TGuiRibbonGallery;
    FSave, FFavorite, FUndo, FFind, FClear: TGuiAction;
    FSaved: String;
    procedure RunCommand(Sender: TObject);
    procedure Changed(Sender: TGuiControl);
    procedure CaptionCommand(APart: TGuiTitlePart);
  public
    constructor Create; override;
    destructor Destroy; override;
  end;

implementation

constructor TTestLabRibbon.Create;
var
  Tab: TGuiRibbonTab;
  G: TGuiRibbonGroup;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 510);
  FSave:=TGuiAction.Create('save', 'Save', RunCommand);
  FUndo:=TGuiAction.Create('revert', 'Revert', RunCommand);
  FFavorite:=TGuiAction.Create('favorite', 'Favorite', RunCommand);
  FFavorite.AutoCheck:=True;
  FFind:=TGuiAction.Create('search', 'Find', RunCommand);
  FClear:=TGuiAction.Create('clear', 'Clear', RunCommand);
  FMode:=TGuiSegmentedButton.Create;
  Add(FMode);
  FMode.Bounds:=GuiRect(0, 0, 322, 32);
  FMode.AddItem('Expanded');
  FMode.AddItem('Single row');
  FMode.AddItem('Tabs only');
  FMode.SelectedIndex:=0;
  FWidth:=TGuiSlider.Create;
  Add(FWidth);
  FWidth.Bounds:=GuiRect(352, 0, 270, 32);
  FWidth.MaxValue:=972;
  FWidth.MinValue:=290;
  FWidth.Value:=972;
  FWidth.Hint:='Preview width';
  FStatus:=TGuiLabel.Create;
  Add(FStatus);
  FStatus.Bounds:=GuiRect(650, 0, 320, 32);
  FBar:=TGuiTitleBar.Create;
  Add(FBar);
  FBar.Align:=gaNone;
  FBar.Caption:='Release notes   /   Draft';
  FBar.AppInitial:='D';
  FBar.ShowSearch:=True;
  FBar.Search.Placeholder:='Find in draft';
  FBar.QuickAccess.AddTool('Save', gtgSave).Action:=FSave;
  FBar.QuickAccess.AddTool('Revert', gtgUndo).Action:=FUndo;
  FBar.ConfigureFrame(True, True, 0);
  FBar.OnCommand:=CaptionCommand;
  FRibbon:=TGuiRibbon.Create;
  Add(FRibbon);
  FRibbon.Align:=gaNone;
  FRibbon.ActiveTabFontName:='chat-heading';
  FRibbon.GroupCaptionFontName:='inspector';
  Tab:=FRibbon.AddTab('Home');
  G:=Tab.AddGroup('Document');
  G.AddLargeButton(FSave, gtgSave);
  G.AddButton(FUndo, gtgUndo);
  G.AddButton(FClear, gtgDelete);
  G:=Tab.AddGroup('Styles', 4);
  FGallery:=G.AddGallery(['Body', 'Heading', 'Code'], 315);
  FGallery.SetPreview('Aa', ['body', 'lab-title', 'lab-output']);
  G:=Tab.AddGroup('Review', 2);
  G.AddLargeButton(FFavorite, gtgFavorite);
  G.AddLargeButton(FFind, gtgSearch);
  G:=FRibbon.AddTab('File').AddGroup('Draft');
  G.AddLargeButton(FSave, gtgSave);
  G.AddLargeButton(FUndo, gtgUndo);
  FRibbon.Commands.AddTool('Favorite', gtgFavorite).Action:=FFavorite;
  FDocument:=TGuiMemo.Create;
  Add(FDocument);
  FDocument.WordWrap:=True;
  FSaved:='What changed this week?' + #10#10 + 'We added a light theme and a compact ribbon.' + #10 +
    'Try editing this draft, saving a snapshot and reverting your changes.';
  FDocument.LoadText(FSaved);
  FMode.OnChange:=Changed;
  FWidth.OnChange:=Changed;
  FGallery.OnChange:=Changed;
  FBar.Search.OnChange:=Changed;
  Changed(nil);
end;

destructor TTestLabRibbon.Destroy;
begin
  FSave.Free;
  FFavorite.Free;
  FUndo.Free;
  FFind.Free;
  FClear.Free;
  inherited;
end;

procedure TTestLabRibbon.Changed(Sender: TGuiControl);
const
  Fonts: array[0..2] of String = ('body', 'lab-title', 'lab-output');
var
  W, H, P: Integer;
begin
  W:=Round(FWidth.Value);
  FRibbon.Mode:=TGuiRibbonMode(FMode.SelectedIndex);
  H:=Round(FRibbon.PreferredHeight);
  FBar.Bounds:=GuiRect(0, 56, W, 46);
  FRibbon.Bounds:=GuiRect(0, 102, W, H);
  FDocument.Bounds:=GuiRect(0, 112 + H, W, 380 - H);
  FDocument.FontName:=Fonts[FGallery.SelectedIndex];
  FStatus.Caption:=IntToStr(W) + ' px preview';
  if Sender = FBar.Search then
  begin
    P:=Pos(LowerCase(FBar.Search.Text), LowerCase(FDocument.Text));
    if P > 0 then FDocument.SetSelection(P - 1, Length(FBar.Search.Text))
    else FDocument.ClearSelection;
  end;
end;

procedure TTestLabRibbon.CaptionCommand(APart: TGuiTitlePart);
begin
  case APart of
    gtpMinimize: FStatus.Caption:='Preview only   /   Minimize';
    gtpMaximize: FStatus.Caption:='Preview only   /   Maximize';
    gtpClose: FStatus.Caption:='Preview only   /   Close';
  end;
end;

procedure TTestLabRibbon.RunCommand(Sender: TObject);
begin
  if Sender = FSave then
  begin
    FSaved:=FDocument.Text;
    FStatus.Caption:='Snapshot saved in memory';
  end else
  if Sender = FUndo then FDocument.LoadText(FSaved)
  else if Sender = FClear then FDocument.LoadText('')
  else if Sender = FFind then FBar.FocusSearch
  else if FFavorite.Checked then FStatus.Caption:='Added to favorites'
  else FStatus.Caption:='Removed from favorites';
end;

end.
