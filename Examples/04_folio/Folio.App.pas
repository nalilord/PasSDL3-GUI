unit Folio.App;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, IniFiles, Math, SDL3, PasSDL3.GUI.Controls.Ribbon, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Host.SDL3, PasSDL3.GUI.Window,
  PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF, PasSDL3.GUI.Clipboard.SDL3, Folio.Art;

type
  TFolio = class
  private
    FRibbon: TGuiRibbon;
    FPicture: TGuiRibbonTab;
    FGallery: TGuiRibbonGallery;
    FWrap, FSave, FRedo, FPin: TGuiAction;
    FTypeface, FSize, FSpacing: TGuiComboBox;
    FAlign: TGuiSegmentedButton;
    FFormatting: Boolean;
    FSwitch: TGuiButton;
    FActions: TList;
    FApp: TGuiAppWindow;
    FRenderer: PSDL_Renderer;
    FHost: TGuiSDL3Host;
    FFonts: TGuiSDLTTFFontCollection;
    FTheme: TGuiTheme;
    FMode: TGuiComboBox;
    FFilter, FTitle: TGuiEdit;
    FNotes: TList;
    FNote, FDeleted: TNote;
    FDeletedIndex: Integer;
    FList: TGuiListBox;
    FBar, FPage: TGuiPanel;
    FHeading, FCategory, FStatus, FEmpty: TGuiLabel;
    FBody: TGuiMemo;
    FCover: TAlpineCover;
    FCreate, FFavorite, FDelete, FUndo: TGuiAction;
    FAddNote, FNewButton, FStarButton, FDeleteButton, FUndoButton: TGuiToolButton;
    FLoading, FCompact, FDirty, FClosing: Boolean;
    FPrompt: TGuiMessageDialog;
    FOverlay: TGuiModalOverlay;
    FLastEdit: TGuiEdit;
    FWidth, FHeight: Integer;
    procedure ConfirmDiscard(AClosing: Boolean);
    procedure QueryClose(var ACanClose: Boolean);
    procedure Confirmed(Sender: TGuiControl);

    function AddNote(const ATitle, ABody: String): TNote;
    procedure LayoutSettings(ASave: Boolean);
    procedure ScaleFonts(AScale: Single);
    procedure UpdateScale;
    procedure CaptureScales;
    procedure Build;
    procedure BuildRibbon;
    procedure RibbonCommand(Sender: TObject);
    procedure ToggleRibbon(Sender: TGuiControl);
    procedure FormatNote(Sender: TGuiControl);
    procedure CoverClick(Sender: TGuiControl);
    function DataPath: String;
    procedure SaveNotebook;
    procedure OpenNotebook;
    procedure Arrange;
    procedure ChangeTheme(Sender: TGuiControl);
    procedure Skin(const ATheme: TGuiTheme);
    procedure RefreshList(ASelect: TNote);
    procedure SelectNote(Sender: TGuiControl);
    procedure Edited(Sender: TGuiControl);
    procedure Filter(Sender: TGuiControl);
    procedure Command(Sender: TObject);
    procedure Render;
    procedure Capture(const AName: String);
    procedure SelfTest;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run;
  end;

procedure FolioLog(const AText: String);

implementation

{$IFDEF MSWINDOWS}
uses
  Winapi.Windows;
{$ENDIF}

procedure FolioLog(const AText: String);
{$IFDEF MSWINDOWS}
var
  Handle: THandle;
  Line: UTF8String;
  Written: DWORD;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  Handle:=GetStdHandle(STD_OUTPUT_HANDLE);
  if (Handle = 0) OR (Handle = INVALID_HANDLE_VALUE) then Exit;
  Line:=UTF8String(AText + sLineBreak);
  WriteFile(Handle, Line[1], Length(Line), Written, nil);
  {$ELSE}
  WriteLn(AText);
  {$ENDIF}
end;

function InitialExtent(ALogical, AAvailable: Integer; AScale: Single): Integer;
begin
  if AScale <= 0 then AScale:=1;
  Result:=Round(ALogical * AScale);
  if AAvailable > 0 then Result:=Min(Result, Max(1, AAvailable - Round(48 * AScale)));
end;

constructor TFolio.Create;
const
  Sizes: array[0..3] of Integer = (14, 16, 18, 22);
var
  I: Integer;
  Spec: TGuiFontSpec;
  Frame: TGuiFrameStyle;
  Flags: TSDL_WindowFlags;
  Area: TSDL_Rect;
  Display: TSDL_DisplayID;
  Scale: Single;
begin
  inherited;
  FNotes:=TList.Create;
  FActions:=TList.Create;
  Frame:=gfsCustom;
  if FindCmdLineSwitch('native') then Frame:=gfsNative;
  if FindCmdLineSwitch('integrated') then Frame:=gfsIntegrated;
  if FindCmdLineSwitch('custom') then Frame:=gfsCustom;
  Flags:=SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY OR SDL_WINDOW_HIDDEN;
  Area:=Default(TSDL_Rect);
  Scale:=1;
  if NOT FindCmdLineSwitch('self-test') then
  begin
    Display:=SDL_GetPrimaryDisplay;
    Scale:=SDL_GetDisplayContentScale(Display);
    if NOT SDL_GetDisplayUsableBounds(Display, @Area) then Area:=Default(TSDL_Rect);
  end;
  FApp:=TGuiAppWindow.Create('Folio', InitialExtent(1100, Area.w, Scale), InitialExtent(760, Area.h, Scale), Frame, Flags);
  FApp.OnCloseQuery:=QueryClose;
  FRenderer:=FApp.Renderer;
  FHost:=FApp.Host;
  if FindCmdLineSwitch('self-test') then FApp.SetMinimumSize(420, 400);
  FFonts:=TGuiSDLTTFFontCollection.Create;
  FFonts.AddFont(GuiFontSpec('body', GuiDefaultFontFile, 14));
  FFonts.AddFont(GuiFontSpec('small', GuiDefaultFontFile, 12));
  for I:=0 to High(Sizes) do
  begin
    FFonts.AddFont(GuiFontSpec('body' + IntToStr(Sizes[I]), GuiDefaultFontFile, Sizes[I]));
    FFonts.AddFont(GuiFontSpec('code' + IntToStr(Sizes[I]), GuiDefaultFontFile(True), Sizes[I]));
  end;
  Spec:=GuiFontSpec('title', GuiDefaultFontFile, 28);
  Spec.Weight:=gfwSemiBold;
  FFonts.AddFont(Spec);
  Spec.Name:='heading';
  Spec.PointSize:=16;
  FFonts.AddFont(Spec);
  Spec.Name:='strong';
  Spec.PointSize:=14;
  FFonts.AddFont(Spec);
  FHost.Canvas.Fonts:=FFonts;
  if NOT FindCmdLineSwitch('self-test') then UpdateScale;
  FHost.OnWin11ThemeChanged:=Skin;
  FHost.Context.Root.StyleClass:='Window';
  FCompact:=FindCmdLineSwitch('compact');
  Build;
  if NOT FindCmdLineSwitch('self-test') then LayoutSettings(False);
  AddNote('A weekend in the Alps', 'Take the early train to the valley and follow the lakeside trail. The western shore has the best view ' +
    'of the peaks just before sunset.' + #10#10 + 'Before we leave' + #10 + '1. Download the offline map' + #10 +
    '2. Pack the camera and spare batteries').FCover:=True;
  AddNote('Packing list', 'Camera, batteries, rain jacket and a warm layer.').FFavorite:=True;
  AddNote('Summer reading', 'Ask for recommendations at the library.');
  AddNote('Studio ideas', 'Try a single light and a matte background.');
  AddNote('Garden projects', 'Plant rosemary and thyme by the kitchen door.');
  RefreshList(TNote(FNotes[0]));
  ChangeTheme(nil);
  if NOT FindCmdLineSwitch('self-test') then
    try
      if FileExists(DataPath + 'Notes.folio') OR FileExists(DataPath + 'Notes.folio.bak') then OpenNotebook;
    except
      on E: Exception do FStatus.Caption:='Notebook unavailable. ' + E.Message;
    end;
end;

destructor TFolio.Destroy;
var
  I: Integer;
begin
  if Assigned(FHost) then FHost.Canvas.Fonts:=nil;
  FFonts.Free;
  FApp.Free;
  if Assigned(FActions) then
    for I:=0 to FActions.Count - 1 do TObject(FActions[I]).Free;
  FActions.Free;
  FCreate.Free;
  FFavorite.Free;
  FUndo.Free;
  FDelete.Free;
  FDeleted.Free;
  if Assigned(FNotes) then
    for I:=0 to FNotes.Count - 1 do TObject(FNotes[I]).Free;
  FNotes.Free;
  inherited;
end;

function TFolio.AddNote(const ATitle, ABody: String): TNote;
begin
  Result:=TNote.Create;
  Result.FTitle:=ATitle;
  Result.FBody:=ABody;
  FNotes.Add(Result);
end;

procedure TFolio.Build;
var
  Root: TGuiControl;
  function AddCommand(const AID, ACaption: String; AKey: Integer): TGuiAction;
  begin
    Result:=TGuiAction.Create(AID, ACaption, Command);
    if AKey = 0 then Exit;
    Result.SetShortcut(AKey, [gemPrimary]);
    FHost.Context.Shortcuts.RegisterAction(Result);
  end;
  function Tool(AAction: TGuiAction; AGlyph: TGuiToolGlyph): TGuiToolButton;
  begin
    Result:=TGuiToolButton.Create;
    FBar.Add(Result);
    Result.ShowCaption:=True;
    Result.Glyph:=AGlyph;
    Result.Action:=AAction;
  end;
  function LabelAt(AParent: TGuiControl; const ACaption, AFont: String): TGuiLabel;
  begin
    Result:=TGuiLabel.Create;
    AParent.Add(Result);
    Result.Caption:=ACaption;
    Result.FontName:=AFont;
    Result.TextHorizontalAlign:=ghtaLeft;
  end;
begin
  Root:=FHost.Context.Root;
  FCreate:=AddCommand('note.new', 'New note', Ord('N'));
  FFavorite:=AddCommand('note.favorite', 'Favorite', Ord('D'));
  FDelete:=AddCommand('note.delete', 'Delete', 0);
  FUndo:=AddCommand('note.undo', 'Undo', Ord('Z'));
  FBar:=TGuiPanel.Create;
  Root.Add(FBar);
  FNewButton:=Tool(FCreate, gtgNew);
  FNewButton.StyleClass:='Primary';
  FStarButton:=Tool(FFavorite, gtgFavorite);
  FDeleteButton:=Tool(FDelete, gtgDelete);
  FUndoButton:=Tool(FUndo, gtgUndo);
  if FApp.TitleBar.Visible then
  begin
    FApp.TitleBar.ShowSearch:=True;
    FFilter:=FApp.TitleBar.Search;
    FApp.TitleBar.AppInitial:='F';
  end else
  begin
    FFilter:=TGuiEdit.Create;
    FBar.Add(FFilter);
  end;
  FFilter.Placeholder:='Search notes';
  FFilter.OnChange:=Filter;
  FMode:=TGuiComboBox.Create;
  Root.Add(FMode);
  FMode.AddItem('Light');
  FMode.AddItem('Dark');
  FMode.AddItem('System');
  FMode.AddItem('Windows 95');
  FMode.SelectedIndex:=Ord(FindCmdLineSwitch('dark'));
  if FindCmdLineSwitch('system') then FMode.SelectedIndex:=2;
  if FindCmdLineSwitch('win95') then FMode.SelectedIndex:=3;
  FMode.OnSelect:=ChangeTheme;
  FHeading:=LabelAt(Root, 'My notes', 'heading');
  FAddNote:=TGuiToolButton.Create;
  Root.Add(FAddNote);
  FAddNote.Glyph:=gtgNew;
  FAddNote.Action:=FCreate;
  FAddNote.Hint:='New note (' + FCreate.ShortcutText + ')';
  FList:=TNoteList.Create;
  Root.Add(FList);
  FList.Ellipsis:=True;
  FList.OnSelect:=SelectNote;
  FPage:=TGuiPanel.Create;
  FPage.StyleClass:='Surface';
  Root.Add(FPage);
  FEmpty:=LabelAt(FPage, 'No matching notes', 'heading');
  FCategory:=LabelAt(FPage, 'Notebook   /   Field notes', 'body');
  FCategory.StyleClass:='Muted';
  FTitle:=TGuiEdit.Create;
  FPage.Add(FTitle);
  FTitle.FontName:='title';
  FTitle.Placeholder:='Untitled';
  FTitle.OnChange:=Edited;
  FCover:=TAlpineCover.Create;
  FPage.Add(FCover);
  FBody:=TGuiMemo.Create;
  FPage.Add(FBody);
  FBody.FontName:='body16';
  FBody.WordWrap:=True;
  FBody.Placeholder:='Start writing';
  FBody.OnChange:=Edited;
  FStatus:=LabelAt(Root, '', 'small');
  FStatus.StyleClass:='Muted';
  FSwitch:=TGuiButton.Create;
  Root.Add(FSwitch);
  FSwitch.StyleClass:='Quiet';
  FSwitch.OnClick:=ToggleRibbon;
  FCover.OnClick:=CoverClick;
  BuildRibbon;
end;

procedure TFolio.BuildRibbon;
var
  Home, View, FileTab: TGuiRibbonTab;
  Simple, ThemeAction, FindAction: TGuiAction;
  G: TGuiRibbonGroup;
  Menu: TGuiPopupMenu;
  Tools: TGuiIconToolBar;
  function NewAction(const AID, ACaption: String): TGuiAction;
  begin
    Result:=TGuiAction.Create(AID, ACaption, RibbonCommand);
    FActions.Add(Result);
  end;
  function Combo(AGroup: TGuiRibbonGroup; const Items: array of String; AIndex, AWidth: Integer): TGuiComboBox;
  var
    I: Integer;
  begin
    Result:=TGuiComboBox.Create;
    AGroup.AddControl(Result, AWidth);
    for I:=0 to High(Items) do Result.AddItem(Items[I]);
    Result.SelectedIndex:=AIndex;
    Result.OnSelect:=FormatNote;
  end;
begin
  FRibbon:=TGuiRibbon.Create;
  FHost.Context.Root.Add(FRibbon);
  FRibbon.Align:=gaNone;
  FRibbon.Visible:=NOT FindCmdLineSwitch('simple') OR FindCmdLineSwitch('ribbon');
  FRibbon.ActiveTabFontName:='strong';
  FRibbon.GroupCaptionFontName:='small';
  FileTab:=FRibbon.AddTab('File');
  Home:=FRibbon.AddTab('Home');
  View:=FRibbon.AddTab('View');
  FPicture:=FRibbon.AddTab('Picture', 'P', True);
  FRibbon.ActiveTab:=Home;
  G:=FileTab.AddGroup('Notes');
  G.AddLargeButton(FCreate, gtgNew);
  FSave:=NewAction('file.save', 'Save');
  FSave.SetShortcut(Ord('S'), [gemPrimary]);
  FHost.Context.Shortcuts.RegisterAction(FSave);
  FRedo:=NewAction('edit.redo', 'Redo');
  if FApp.TitleBar.Visible then
  begin
    FApp.TitleBar.QuickAccess.AddTool('Save', gtgSave).Action:=FSave;
    FApp.TitleBar.QuickAccess.AddTool('Undo', gtgUndo).Action:=FUndo;
    FApp.TitleBar.QuickAccess.AddTool('Redo', gtgRedo).Action:=FRedo;
  end;
  G.AddLargeButton(FSave, gtgSave);
  G.AddButton(NewAction('file.open', 'Open'));
  G.AddButton(NewAction('file.recent', 'Recent'));
  G.AddButton(FDelete, gtgDelete);
  G:=FileTab.AddGroup('Settings');
  ThemeAction:=NewAction('view.theme', 'Switch theme');
  Simple:=NewAction('view.simple', 'Simple client');
  G.AddButton(ThemeAction);
  G.AddButton(Simple);
  G:=Home.AddGroup('Clipboard');
  Menu:=TGuiPopupMenu.Create;
  FHost.Context.Root.Add(Menu);
  Menu.Menu.Add('Paste as new note').Action:=NewAction('edit.newpaste', 'Paste as new note');
  G.AddSplitButton(NewAction('edit.paste', 'Paste'), gtgPaste, Menu);
  G.AddButton(NewAction('edit.cut', 'Cut'), gtgCut);
  G.AddButton(NewAction('edit.copy', 'Copy'), gtgCopy);
  G.AddButton(FUndo, gtgUndo);
  G:=Home.AddGroup('Font', 2);
  FTypeface:=Combo(G, ['Default', 'Monospace'], 0, 144);
  FSize:=Combo(G, ['14', '16', '18', '22'], 1, 144);
  G.AddButton(NewAction('font.reset', 'Reset font'));
  G:=Home.AddGroup('Paragraph', 3);
  FAlign:=TTitleAlignment.Create;
  G.AddControl(FAlign, 177);
  FAlign.AddItem('Left');
  FAlign.AddItem('Center');
  FAlign.AddItem('Right');
  FAlign.SelectedIndex:=0;
  FAlign.OnChange:=FormatNote;
  FAlign.Hint:='Align title left, center or right';
  FSpacing:=Combo(G, ['Single', 'Relaxed', 'Double'], 1, 177);
  FWrap:=NewAction('paragraph.wrap', 'Wrap text');
  FWrap.AutoCheck:=True;
  FWrap.Checked:=True;
  G.AddButton(FWrap);
  G:=Home.AddGroup('Styles', 6);
  FGallery:=G.AddGallery(['Normal', 'Heading', 'Code'], 280);
  FGallery.SetPreview('Aa', ['body18', 'title', 'code22']);
  FGallery.OnChange:=FormatNote;
  G:=Home.AddGroup('Notes', 4);
  G.AddLargeButton(FCreate, gtgNew);
  G.AddButton(FFavorite, gtgFavorite);
  G.AddButton(FDelete, gtgDelete);
  FindAction:=NewAction('find', 'Find');
  G.AddButton(FindAction, gtgSearch);
  G:=View.AddGroup('Ribbon');
  G.AddButton(NewAction('view.expanded', 'Expanded'));
  G.AddButton(NewAction('view.single', 'Single row'));
  G.AddButton(NewAction('view.tabs', 'Tabs only'));
  G:=View.AddGroup('Workspace');
  G.AddButton(Simple);
  G.AddButton(NewAction('view.compact', 'Toggle density'));
  G.AddButton(ThemeAction);
  FPin:=NewAction('view.pin', 'Pin Favorite');
  FPin.AutoCheck:=True;
  if FApp.TitleBar.Visible then G.AddButton(FPin, gtgFavorite);
  G:=FPicture.AddGroup('Cover');
  G.AddLargeButton(NewAction('cover.remove', 'Remove cover'), gtgDelete);
  G.AddButton(NewAction('cover.close', 'Done'));
  Tools:=FRibbon.Commands;
  if NOT FApp.TitleBar.Visible then Tools.AddTool('Save', gtgSave).Action:=FSave;
  Tools.AddTool('Favorite', gtgFavorite).Action:=FFavorite;
  Tools.AddTool('Find', gtgSearch).Action:=FindAction;
end;

procedure TFolio.FormatNote(Sender: TGuiControl);
var
  Size: Integer;
  Face: String;
begin
  if FFormatting OR NOT Assigned(FGallery) then Exit;
  FFormatting:=True;
  try
    if Sender = FGallery then
    begin
      FTypeface.SelectedIndex:=Ord(FGallery.SelectedIndex = 2);
      if FGallery.SelectedIndex = 1 then FSize.SelectedIndex:=3
      else FSize.SelectedIndex:=1;
    end;
    Size:=StrToInt(FSize.Items[FSize.SelectedIndex]);
    Face:='body';
    if FTypeface.SelectedIndex = 1 then Face:='code';
    FBody.FontName:=Face + IntToStr(Size);
    FBody.LineHeight:=Size + 4 + FSpacing.SelectedIndex * 5;
    FTitle.TextHorizontalAlign:=TGuiHorizontalTextAlign(FAlign.SelectedIndex);
    FBody.WordWrap:=FWrap.Checked;
    FBody.InvalidateLayout;
  finally
    FFormatting:=False;
  end;
end;

procedure TFolio.CoverClick(Sender: TGuiControl);
begin
  if NOT FRibbon.Visible then Exit;
  FPicture.Visible:=True;
  FRibbon.ActiveTab:=FPicture;
end;

procedure TFolio.RibbonCommand(Sender: TObject);
var
  ID: String;
  Editor: TGuiEdit;
  Pins: TGuiIconToolBar;
  I: Integer;
begin
  ID:=TGuiAction(Sender).ID;
  Editor:=FLastEdit;
  if FTitle.Focused then Editor:=FTitle;
  if FBody.Focused then Editor:=FBody;
  if ID = 'view.pin' then
  begin
    Pins:=FApp.TitleBar.QuickAccess;
    if FPin.Checked then Pins.AddTool('Favorite', gtgFavorite).Action:=FFavorite
    else
      for I:=Pins.ChildCount - 1 downto 0 do
        if (Pins.Children[I] IS TGuiToolButton) AND (TGuiToolButton(Pins.Children[I]).Action = FFavorite) then Pins.Children[I].Free;
    ChangeTheme(nil);
  end else
  if ID = 'view.expanded' then FRibbon.Mode:=grmExpanded
  else if ID = 'view.single' then FRibbon.Mode:=grmSingleRow
  else if ID = 'view.tabs' then FRibbon.Mode:=grmTabsOnly
  else if ID = 'view.simple' then ToggleRibbon(nil)
  else if ID = 'view.theme' then FMode.SelectedIndex:=(FMode.SelectedIndex + 1) MOD FMode.Items.Count
  else if ID = 'view.compact' then
  begin
    FCompact:=NOT FCompact;
    ChangeTheme(nil);
  end else
  if ID = 'find' then
  begin
    if FApp.TitleBar.Visible then FApp.TitleBar.FocusSearch
    else FHost.Context.SetFocus(FFilter);
  end else
  if ID = 'file.recent' then
  begin
    FFilter.LoadText('');
    RefreshList(FNote);
    FRibbon.ActiveTab:=FRibbon.Tabs[1];
    FHost.Context.SetFocus(FList);
  end else
  if ID = 'file.save' then SaveNotebook
  else if ID = 'file.open' then
  begin
    if FDirty then ConfirmDiscard(False) else OpenNotebook;
  end
  else if ID = 'edit.newpaste' then
  begin
    FCreate.Execute;
    FBody.PasteFromClipboard;
    FHost.Context.SetFocus(FBody);
  end else
  if ID = 'font.reset' then
  begin
    FGallery.SelectedIndex:=0;
    FormatNote(FGallery);
  end else
  if ID = 'paragraph.wrap' then FormatNote(nil)
  else if Assigned(FNote) then
  begin
    if ID = 'edit.redo' then FLastEdit.Redo
    else if ID = 'edit.copy' then Editor.CopySelectionToClipboard
    else if ID = 'edit.cut' then Editor.CutSelectionToClipboard
    else if ID = 'edit.paste' then Editor.PasteFromClipboard
    else if (ID = 'cover.remove') OR (ID = 'cover.close') then
    begin
      if ID = 'cover.remove' then
      begin
        FNote.FCover:=False;
        FDirty:=True;
      end;
      FPicture.Visible:=False;
    end;
  end;
  Arrange;
end;

procedure TFolio.ToggleRibbon(Sender: TGuiControl);
begin
  FRibbon.Dismiss;
  FRibbon.Visible:=NOT FRibbon.Visible;
  if FRibbon.Visible then FRibbon.ActiveTab:=FRibbon.Tabs[1];
  Arrange;
end;

function TFolio.DataPath: String;
var
  P: PAnsiChar;
begin
  if FindCmdLineSwitch('self-test') then Exit(ExtractFilePath(ParamStr(0)) + 'Folio-test-');
  P:=SDL_GetPrefPath('PasSDL3-GUI', 'Folio');
  if NOT Assigned(P) then raise Exception.Create(String(SDL_GetError));
  try
    Result:=String(UTF8String(P));
  finally
    SDL_free(P);
  end;
end;

procedure TFolio.LayoutSettings(ASave: Boolean);
var
  Ini: TMemIniFile;
  Pins: TGuiIconToolBar;
  I: Integer;
begin
  try
    Ini:=TMemIniFile.Create(DataPath + 'Window.ini');
    try
      Pins:=nil;
      if FApp.TitleBar.Visible then Pins:=FApp.TitleBar.QuickAccess;
      if ASave then
      begin
        FApp.SavePlacement(Ini, 'Frame');
        FRibbon.SaveLayout(Ini, 'Ribbon', Pins);
        Ini.UpdateFile;
      end else
      begin
        FApp.RestorePlacement(Ini, 'Frame');
        { The previous sample only offered Undo plus an optional Favorite. }
        if Assigned(Pins) AND (Ini.ReadString('Ribbon', 'Pin0', '') = FUndo.ID) AND
          (Ini.ReadInteger('Ribbon', 'Count', 0) IN [1, 2]) then
        begin
          FRibbon.RestoreLayout(Ini, 'Ribbon', nil, []);
          if (Ini.ReadInteger('Ribbon', 'Count', 0) = 2) AND (Ini.ReadString('Ribbon', 'Pin1', '') = FFavorite.ID) then
            Pins.AddTool('Favorite', gtgFavorite).Action:=FFavorite;
        end else
          FRibbon.RestoreLayout(Ini, 'Ribbon', Pins, [FUndo, FFavorite, FSave, FCreate, FDelete, FRedo]);
        if Assigned(Pins) then
          for I:=0 to Pins.ChildCount - 1 do
            if (Pins.Children[I] IS TGuiToolButton) AND (TGuiToolButton(Pins.Children[I]).Action = FFavorite) then FPin.Checked:=True;
      end;
    finally
      Ini.Free;
    end;
  except
    on E: Exception do FStatus.Caption:='Layout settings unavailable. ' + E.Message;
  end;
end;

procedure TFolio.ConfirmDiscard(AClosing: Boolean);
begin
  if Assigned(FHost.Context.ModalControl) then Exit;
  FClosing:=AClosing;
  if NOT Assigned(FPrompt) then
  begin
    FPrompt:=TGuiMessageDialog.Create;
    FPrompt.Confirmation:=True;
    FPrompt.DefaultButton.Caption:='Discard';
    FPrompt.CancelButton.Caption:='Cancel';
    FPrompt.OnClose:=Confirmed;
    FOverlay:=TGuiModalOverlay.CreateWithDialog(FPrompt);
    FOverlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  end;
  FPrompt.Title:='Unsaved changes';
  if AClosing then FPrompt.MessageText:='Discard changes and close Folio? Cancel to return to the notebook and save with ' + FSave.ShortcutText + '.'
  else FPrompt.MessageText:='Discard changes and reload the last saved notebook?';
  FPrompt.Bounds:=GuiRect(0, 0, Min(440, FWidth - 24), 198);
  FPrompt.Visible:=True;
  FOverlay.Bounds:=FApp.Root.Bounds;
  FHost.Context.ShowModal(FOverlay);
  GuiApplyTheme(FOverlay, FTheme);
  FHost.Context.UpdateLayout;
  FPrompt.Activate;
  FHost.Context.SetFocus(FPrompt.CancelButton);
end;

procedure TFolio.QueryClose(var ACanClose: Boolean);
begin
  ACanClose:=NOT FDirty;
  if FDirty then ConfirmDiscard(True);
end;

procedure TFolio.Confirmed(Sender: TGuiControl);
begin
  if FPrompt.ModalResult <> gmrYes then Exit;
  if FClosing then
  begin
    FDirty:=False;
    FApp.RequestClose;
  end else
    OpenNotebook;
end;

procedure TFolio.SaveNotebook;
var
  Stream: TMemoryStream;
  I, Count: Integer;
  N: TNote;
  Path: String;
  procedure WriteText(const S: String);
  var
    Bytes: UTF8String;
    Size: Integer;
  begin
    Bytes:=UTF8String(S);
    Size:=Length(Bytes);
    if Size > 16777216 then raise EWriteError.Create('Note exceeds 16 MiB');
    Stream.WriteBuffer(Size, SizeOf(Size));
    if Size > 0 then Stream.WriteBuffer(Bytes[1], Size);
  end;
begin
  Stream:=TMemoryStream.Create;
  try
    try
      Path:=DataPath + 'Notes.folio';
      WriteText('Folio1');
      Count:=FNotes.Count;
      if Count > 100000 then raise EWriteError.Create('Too many notes');
      Stream.WriteBuffer(Count, SizeOf(Count));
      for I:=0 to Count - 1 do
      begin
        N:=TNote(FNotes[I]);
        WriteText(N.FTitle);
        WriteText(N.FBody);
        Stream.WriteBuffer(N.FFavorite, 1);
        Stream.WriteBuffer(N.FCover, 1);
      end;
      Stream.SaveToFile(Path + '.tmp');
      if FileExists(Path) then
      begin
        if FileExists(Path + '.bak') AND NOT SysUtils.DeleteFile(Path + '.bak') then RaiseLastOSError;
        if NOT RenameFile(Path, Path + '.bak') then RaiseLastOSError;
      end;
      if NOT RenameFile(Path + '.tmp', Path) then
      begin
        if FileExists(Path + '.bak') then RenameFile(Path + '.bak', Path);
        raise EWriteError.Create('Cannot replace notebook');
      end;
      FDirty:=False;
      FStatus.Caption:='Saved to ' + Path;
    except
      on E: Exception do FStatus.Caption:='Save failed. ' + E.Message;
    end;
  finally
    Stream.Free;
  end;
end;

procedure TFolio.OpenNotebook;
var
  Stream: TFileStream;
  Loaded, Old: TList;
  I, Count: Integer;
  N: TNote;
  Path: String;
  function ReadText: String;
  var
    Bytes: UTF8String;
    Size: Integer;
  begin
    Stream.ReadBuffer(Size, SizeOf(Size));
    if (Size < 0) OR (Size > Stream.Size - Stream.Position) OR (Size > 16777216) then
      raise EReadError.Create('Invalid field size');
    SetLength(Bytes, Size);
    if Size > 0 then Stream.ReadBuffer(Bytes[1], Size);
    Result:=String(Bytes);
  end;
begin
  Loaded:=TList.Create;
  try
    try
      Path:=DataPath + 'Notes.folio';
      if NOT FileExists(Path) AND FileExists(Path + '.bak') then Path:=Path + '.bak';
      Stream:=TFileStream.Create(Path, fmOpenRead OR fmShareDenyWrite);
      try
        if ReadText <> 'Folio1' then raise EReadError.Create('Unknown notebook format');
        Stream.ReadBuffer(Count, SizeOf(Count));
        if (Count < 0) OR (Count > 100000) then raise EReadError.Create('Invalid note count');
        for I:=1 to Count do
        begin
          N:=TNote.Create;
          Loaded.Add(N);
          N.FTitle:=ReadText;
          N.FBody:=ReadText;
          Stream.ReadBuffer(N.FFavorite, 1);
          Stream.ReadBuffer(N.FCover, 1);
        end;
      finally
        Stream.Free;
      end;
      Old:=FNotes;
      FNotes:=Loaded;
      Loaded:=Old;
      FNote:=nil;
      FreeAndNil(FDeleted);
      FUndo.Caption:='Undo';
      FFilter.LoadText('');
      RefreshList(nil);
      FDirty:=False;
      FStatus.Caption:='Opened ' + Path;
    except
      on E: Exception do FStatus.Caption:='Open failed. ' + E.Message;
    end;
  finally
    for I:=0 to Loaded.Count - 1 do TObject(Loaded[I]).Free;
    Loaded.Free;
  end;
end;


procedure TFolio.Arrange;
var
  Side, W, H, Inset, Top, SearchX, InputH, BarH, Offset: Integer;
  Short: Boolean;
  procedure Place(AControl: TGuiControl; X, Y, AWidth, AHeight: Integer);
  begin
    AControl.Bounds:=GuiRect(X, Y, Max(0, AWidth), Max(0, AHeight));
  end;
  procedure Button(B: TGuiToolButton; X, AWidth: Integer);
  begin
    B.ShowCaption:=NOT Short;
    Place(B, X, 9, AWidth, InputH);
  end;
begin
  FWidth:=Round(FHost.Context.Root.Bounds.Width);
  FHeight:=Round(FHost.Context.Root.Bounds.Height);
  Short:=FWidth < 760;
  InputH:=Round(FTheme.Metrics.ControlHeight);
  BarH:=InputH + 18;
  Offset:=0;
  if FApp.TitleBar.Visible then Offset:=Round(FApp.TitleBar.Bounds.Height) - 6;
  Place(FBar, 8, 8 + Offset, FWidth - 16, BarH);
  if Short then
  begin
    Button(FNewButton, 8, 32);
    Button(FStarButton, 44, 32);
    Button(FDeleteButton, 80, 32);
    Button(FUndoButton, 116, 32);
    SearchX:=155;
  end else
  begin
    Button(FNewButton, 10, 114);
    Button(FStarButton, 134, 106);
    Button(FDeleteButton, 242, 94);
    Button(FUndoButton, 338, 90);
    SearchX:=Max(445, FWidth - 468);
  end;
  if NOT FApp.TitleBar.Visible then Place(FFilter, SearchX, 9, FWidth - SearchX - 143, InputH);
  FBar.Visible:=NOT FRibbon.Visible;
  if FRibbon.Visible then
  begin
    BarH:=Round(FRibbon.PreferredHeight);
    Place(FRibbon, 8, 8 + Offset, FWidth - 16, BarH);
    FSwitch.Caption:='Simple client';
    if NOT FApp.TitleBar.Visible then
    begin
      if FFilter.Parent <> FHost.Context.Root then FHost.Context.Root.Add(FFilter);
      Place(FFilter, 12, FHeight - 33, Min(300, FWidth - 245), 29);
    end;
    Place(FMode, FWidth - 230, FHeight - 33, 108, 29);
  end else
  begin
    if NOT FApp.TitleBar.Visible AND (FFilter.Parent <> FBar) then FBar.Add(FFilter);
    FSwitch.Caption:='Show ribbon';
    Place(FMode, FWidth - 125, 17 + Offset, 106, InputH);
  end;
  Place(FSwitch, FWidth - 120, FHeight - 33, 112, 29);
  Side:=EnsureRange(FWidth DIV 4, 166, 237);
  Top:=BarH + 18 + Offset;
  H:=FHeight - Top - 36;
  Place(FHeading, 22, Top + 6, Side - 72, 32);
  Place(FAddNote, Side - 46, Top + 7, 30, 30);
  FAddNote.Visible:=FRibbon.Visible;
  if Side < 200 then FList.ItemHeight:=34
  else if FCompact then FList.ItemHeight:=46
  else FList.ItemHeight:=56;
  Place(FList, 8, Top + 46, Side - 16, H - 50);
  Place(FPage, Side, Top, FWidth - Side - 8, H);
  FStatus.Visible:=NOT FRibbon.Visible OR FApp.TitleBar.Visible OR (FWidth > 810);
  if FRibbon.Visible AND NOT FApp.TitleBar.Visible then Place(FStatus, 325, FHeight - 33, FWidth - 565, 30)
  else Place(FStatus, 18, FHeight - 33, FWidth - 255, 30);
  W:=Round(FPage.Bounds.Width);
  Inset:=Max(14, Max(W DIV 15, (W - 800) DIV 2));
  W:=W - 2 * Inset;
  Place(FCategory, Inset, 19, W, 24);
  Place(FEmpty, Inset, 35, W, 36);
  if W < 340 then FTitle.FontName:='heading' else FTitle.FontName:='title';
  if Side < 200 then FList.FontName:='small' else FList.FontName:='body';
  Place(FTitle, Inset - 4, 48, W + 8, 46);
  FCover.Visible:=Assigned(FNote) AND FNote.FCover AND (H >= 395) AND (W >= 320);
  Top:=106;
  if FCover.Visible then
  begin
    Place(FCover, Inset, Top, W, Min(166, W DIV 4));
    Inc(Top, Round(FCover.Bounds.Height) + 13);
  end;
  Place(FBody, Inset - 4, Top, W + 8, H - Top - 14);
  FHost.Context.Root.InvalidateLayout;
end;

procedure TFolio.ChangeTheme(Sender: TGuiControl);
var
  Density: TGuiThemeDensity;
begin
  Density:=gtdComfortable;
  if FMode.SelectedIndex = 3 then
  begin
    FHost.ApplyTheme(GuiWin95Theme);
    Skin(GuiWin95Theme);
    Exit;
  end;
  if FCompact then Density:=gtdCompact;
  FHost.UseWin11Theme(TGuiWin11Mode(FMode.SelectedIndex), Density);
end;

procedure TFolio.Skin(const ATheme: TGuiTheme);
  procedure Blend(AControl: TGuiControl; const ABackground: TGuiColor);
  var
    S: TGuiStyle;
  begin
    S:=AControl.Style;
    S.BackgroundColor:=ABackground;
    S.Background:=GuiColorDrawable(ABackground);
    S.BorderColor:=GuiColor(0, 0, 0, 0);
    S.InputUnderline:=S.BorderColor;
    if AControl <> FList then
    begin
      S.HoverBackground:=S.Background;
      S.PressedBackground:=S.Background;
    end;
    S.HoverBorderColor:=S.BorderColor;
    AControl.BackgroundColor:=ABackground;
    AControl.BorderColor:=S.BorderColor;
    AControl.Style:=S;
  end;
begin
  FTheme:=ATheme;
  if ATheme.ClassicEdges then
  begin
    FMode.FontName:='small';
    FApp.TitleBar.FontName:='small';
  end else
  begin
    FMode.FontName:='body';
    FApp.TitleBar.FontName:='body';
  end;
  if NOT ATheme.ClassicEdges then Blend(FList, ATheme.WindowBackground);
  Blend(FTitle, ATheme.SurfaceBackground);
  Blend(FBody, ATheme.SurfaceBackground);
  FTitle.Padding:=GuiBox(4);
  FBody.Padding:=GuiBox(4);
  FormatNote(nil);
  FList.Padding:=GuiBox(3);
  Arrange;
end;

procedure TFolio.RefreshList(ASelect: TNote);
var
  I: Integer;
  N: TNote;
  Query: String;
begin
  Query:=LowerCase(Trim(FFilter.Text));
  FLoading:=True;
  try
    FList.Items.Clear;
    for I:=0 to FNotes.Count - 1 do
    begin
      N:=TNote(FNotes[I]);
      if (Query = '') OR (Pos(Query, LowerCase(N.FTitle + #10 + N.FBody)) > 0) then
        FList.Items.AddObject(N.FTitle, N);
    end;
    I:=FList.Items.IndexOfObject(ASelect);
    if (I < 0) AND (FList.ItemCount > 0) then I:=0;
    FList.SelectedIndex:=I;
  finally
    FLoading:=False;
  end;
  SelectNote(FList);
end;

procedure TFolio.SelectNote(Sender: TGuiControl);
var
  N: TNote;
begin
  if FLoading then Exit;
  N:=nil;
  if FList.SelectedIndex >= 0 then N:=TNote(FList.Items.Objects[FList.SelectedIndex]);
  if FNote <> N then
  begin
    FPicture.Visible:=False;
    FNote:=N;
    if Assigned(N) then FNotes.Move(FNotes.IndexOf(N), 0);
    FLastEdit:=FBody;
    if Assigned(N) then
    begin
      FTitle.LoadText(N.FTitle);
      FBody.LoadText(N.FBody);
    end;
  end;
  if Assigned(N) then FApp.TitleBar.Caption:=N.FTitle + '  -  Folio'
  else FApp.TitleBar.Caption:='Folio';
  FEmpty.Visible:=NOT Assigned(N);
  FTitle.Visible:=Assigned(N);
  FBody.Visible:=Assigned(N);
  FCategory.Visible:=Assigned(N);
  FFavorite.Enabled:=Assigned(N);
  FDelete.Enabled:=Assigned(N);
  FRedo.Enabled:=Assigned(N);
  FUndo.Enabled:=Assigned(N) OR Assigned(FDeleted);
  FFavorite.Checked:=Assigned(N) AND N.FFavorite;
  if FFavorite.Checked then FCategory.Caption:='Notebook   /   Favorites'
  else FCategory.Caption:='Notebook   /   All notes';
  if (FNotes.Count = 1) AND (FList.ItemCount = 1) then FStatus.Caption:='1 note'
  else if FList.ItemCount = FNotes.Count then FStatus.Caption:=Format('%d notes', [FNotes.Count])
  else FStatus.Caption:=Format('%d of %d notes', [FList.ItemCount, FNotes.Count]);
  Arrange;
end;

procedure TFolio.Edited(Sender: TGuiControl);
begin
  if NOT Assigned(FNote) then Exit;
  FDirty:=True;
  FLastEdit:=TGuiEdit(Sender);
  FNote.FTitle:=FTitle.Text;
  FNote.FBody:=FBody.Text;
  if Sender = FTitle then
  begin
    FApp.TitleBar.Caption:=FTitle.Text + '  -  Folio';
    FList.Items[FList.SelectedIndex]:=FTitle.Text;
  end;
end;

procedure TFolio.Filter(Sender: TGuiControl);
begin
  RefreshList(FNote);
end;

procedure TFolio.Command(Sender: TObject);
var
  N: TNote;
begin
  if Sender = FCreate then
  begin
    FFilter.LoadText('');
    FDirty:=True;
    RefreshList(AddNote('Untitled', ''));
    FHost.Context.SetFocus(FTitle);
    FTitle.SelectAll;
  end else
  if (Sender = FFavorite) AND Assigned(FNote) then
  begin
    FDirty:=True;
    FNote.FFavorite:=NOT FNote.FFavorite;
    SelectNote(FList);
  end else
  if (Sender = FDelete) AND Assigned(FNote) then
  begin
    FDirty:=True;
    FDeleted.Free;
    FDeleted:=FNote;
    FDeletedIndex:=FNotes.Remove(FNote);
    FPicture.Visible:=False;
    FNote:=nil;
    RefreshList(nil);
    FUndo.Caption:='Restore';
  end else
  if Sender = FUndo then
  begin
    if Assigned(FDeleted) then
    begin
      FDirty:=True;
      N:=FDeleted;
      FDeleted:=nil;
      FNotes.Insert(FDeletedIndex, N);
      FFilter.LoadText('');
      RefreshList(N);
      FUndo.Caption:='Undo';
    end else
    if Assigned(FNote) then FLastEdit.Undo;
  end;
end;

procedure TFolio.Render;
begin
  if (FWidth <> Round(FHost.Context.Root.Bounds.Width)) OR (FHeight <> Round(FHost.Context.Root.Bounds.Height)) then Arrange;
  SDL_SetRenderDrawColor(FRenderer, FTheme.WindowBackground.R, FTheme.WindowBackground.G, FTheme.WindowBackground.B, 255);
  SDL_RenderClear(FRenderer);
  if FTheme.ClassicEdges AND FindCmdLineSwitch('self-test') then
  begin
    { Hidden windows lack input focus. Render the active caption for the preview. }
    FApp.TitleBar.Active:=True;
    FHost.Render;
  end else
    FApp.Render;
end;

procedure TFolio.Capture(const AName: String);
var
  Surface: PSDL_Surface;
  Path: UTF8String;
begin
  Render;
  Surface:=SDL_RenderReadPixels(FRenderer, nil);
  if NOT Assigned(Surface) then raise Exception.Create(String(SDL_GetError));
  try
    Path:=UTF8String(ExtractFilePath(ParamStr(0)) + AName + '.bmp');
    if NOT SDL_SaveBMP(Surface, PAnsiChar(Path)) then raise Exception.Create(String(SDL_GetError));
  finally
    SDL_DestroySurface(Surface);
  end;
end;

procedure TFolio.ScaleFonts(AScale: Single);
var
  I: Integer;
begin
  for I:=0 to FFonts.Count - 1 do FFonts[FFonts.Names[I]].RasterScale:=EnsureRange(AScale, 1, 4);
end;

procedure TFolio.UpdateScale;
var
  Scale, Units: Single;
  Viewport: TSDL_Rect;
begin
  Scale:=SDL_GetWindowDisplayScale(FApp.Window);
  if Scale <= 0 then Scale:=1;
  if NOT SDL_SetRenderScale(FRenderer, Scale, Scale) then Exit;
  ScaleFonts(Scale);
  Units:=Scale / Max(1, SDL_GetWindowPixelDensity(FApp.Window));
  FApp.SetMinimumSize(Ceil(420 * Units), Ceil(400 * Units));
  if SDL_GetRenderViewport(FRenderer, @Viewport) then FHost.Resize(Viewport.w, Viewport.h);
end;

procedure TFolio.CaptureScales;
const
  Scales: array[0..3] of Integer = (100, 125, 150, 200);
  Names: array[0..1] of String = ('Light', 'Dark');
  Views: array[Boolean] of String = ('Client', 'Ribbon');
var
  I, J, K: Integer;
  Target: PSDL_Texture;
  Scale: Single;
  Title: String;
begin
  Title:=FApp.TitleBar.Caption;
  try
    for I:=0 to High(Scales) do
    begin
      Scale:=Scales[I] / 100;
      ScaleFonts(Scale);
      Target:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, Round(1100 * Scale), Round(760 * Scale));
      if NOT Assigned(Target) then raise Exception.Create(String(SDL_GetError));
      try
        if NOT SDL_SetRenderTarget(FRenderer, Target) OR NOT SDL_SetRenderScale(FRenderer, Scale, Scale) then
          raise Exception.Create(String(SDL_GetError));
        FHost.Resize(1100, 760);
        for J:=0 to 1 do
        begin
          FMode.SelectedIndex:=J;
          for K:=0 to 1 do
          begin
            Capture('Folio-' + Views[FRibbon.Visible] + '-' + Names[J] + '-' + IntToStr(Scales[I]));
            ToggleRibbon(nil);
          end;
        end;
      finally
        SDL_SetRenderTarget(FRenderer, nil);
        SDL_DestroyTexture(Target);
      end;
    end;
    ScaleFonts(1);
    Target:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 460, 680);
    if NOT Assigned(Target) then raise Exception.Create(String(SDL_GetError));
    try
      if NOT SDL_SetRenderTarget(FRenderer, Target) then raise Exception.Create(String(SDL_GetError));
      FHost.Resize(460, 680);
      FApp.TitleBar.Caption:='Travel journal for the western Alps, including the summer train schedule and accommodation details  -  Folio';
      for I:=0 to 1 do
      begin
        Capture('Folio-' + Views[FRibbon.Visible] + '-Narrow');
        ToggleRibbon(nil);
      end;
    finally
      SDL_SetRenderTarget(FRenderer, nil);
      SDL_DestroyTexture(Target);
    end;
  finally
    FApp.TitleBar.Caption:=Title;
    FHost.Resize(1100, 760);
  end;
end;

procedure TFolio.SelfTest;
var
  Original: TNote;
  Key: TGuiEvent;
  PinCount: Integer;
  procedure Check(AOK: Boolean; const AText: String);
  begin
    if NOT AOK then raise Exception.Create(AText);
    FolioLog('PASS: ' + AText);
  end;
begin
  Check((InitialExtent(1100, 1920, 1.5) = 1650) AND (InitialExtent(760, 1040, 1.5) = 968), 'scaled launch fits the work area');
  if NOT FindCmdLineSwitch('simple') then Check(FRibbon.Visible, 'ribbon on launch');
  if NOT FindCmdLineSwitch('native') AND NOT FindCmdLineSwitch('integrated') then
  begin
    Check(FApp.TitleBar.Visible, 'application title bar on launch');
    if String(SDL_GetCurrentVideoDriver) = 'windows' then Check(FApp.FrameStyle = gfsCustom, 'custom Windows frame');
  end;
  Original:=FNote;
  if FindCmdLineSwitch('scales') then CaptureScales;
  if FindCmdLineSwitch('win95') then Check(FTheme.ClassicEdges, 'start in Windows 95 mode');
  FMode.SelectedIndex:=3;
  Check(FList.Style.ClassicEdges AND FList.Style.Sunken AND FApp.TitleBar.Style.ClassicEdges, 'Windows 95 theme');
  Capture('Folio-Win95');
  ToggleRibbon(nil);
  Capture('Folio-Alternate-Win95');
  ToggleRibbon(nil);
  FMode.SelectedIndex:=0;
  Check(NOT FList.Style.ClassicEdges AND NOT FApp.TitleBar.Style.ClassicEdges, 'leave Windows 95 theme');
  Capture('Folio-Light');
  ToggleRibbon(nil);
  Capture('Folio-Alternate-Light');
  ToggleRibbon(nil);
  FBody.SetSelection(0, 4);
  FHost.Context.SetFocus(FBody);
  FMode.SelectedIndex:=1;
  Check((FBody.SelectedText = 'Take') AND (FHost.Context.FocusedControl = FBody), 'live switch preserves editing');
  FBody.ClearSelection;
  FHost.Context.ClearFocus;
  Capture('Folio-Dark');
  ToggleRibbon(nil);
  Capture('Folio-Alternate-Dark');
  ToggleRibbon(nil);
  FFilter.Text:='rain jacket';
  Check((FList.ItemCount = 1) AND FFavorite.Checked, 'filter by body');
  FFilter.Text:='nothing matching';
  Check((FList.ItemCount = 0) AND NOT FDelete.Enabled, 'empty result disables delete');
  FNewButton.PerformClick;
  Check(FTitle.InsertText('New draft') AND (FNote.FTitle = 'New draft'), 'new note and replace selected title');
  FBody.InsertText('Hello');
  FUndoButton.PerformClick;
  Check(FNote.FBody = '', 'undo typing');
  FRedo.Execute;
  Check(FNote.FBody = 'Hello', 'redo typing');
  FUndo.Execute;
  FStarButton.PerformClick;
  Check(FNote.FFavorite AND FStarButton.Down, 'favorite action');
  FDeleteButton.PerformClick;
  Check(FNotes.Count = 5, 'delete note');
  FUndoButton.PerformClick;
  Check((FNote.FTitle = 'New draft') AND FNote.FFavorite, 'restore note');
  RefreshList(Original);
  FApp.RequestClose;
  Check(NOT FApp.CloseRequested AND (FHost.Context.ModalControl = FOverlay) AND Assigned(FOverlay), 'unsaved changes veto close');
  FPrompt.Close(gmrNo);
  Check(FDirty AND NOT Assigned(FHost.Context.ModalControl), 'cancel keeps draft');
  Key:=Default(TGuiEvent);
  Key.Kind:=gekKeyDown;
  Key.Modifiers:=[gemPrimary];
  Key.KeyCode:=Ord('s');
  FHost.Context.SetFocus(FBody);
  FHost.Context.ProcessEvent(Key);
  Check(NOT FDirty, FSave.ShortcutText + ' saves from the document');
  FNote.FTitle:='Temporary';
  OpenNotebook;
  Check(FNote.FTitle = 'A weekend in the Alps', 'notebook round trip');
  FGallery.SelectedIndex:=2;
  Check(FBody.FontName = 'code16', 'gallery updates body font');
  FGallery.SelectedIndex:=0;
  FAlign.SelectedIndex:=1;
  Check(FTitle.TextHorizontalAlign = ghtaCenter, 'apply title alignment');
  FAlign.SelectedIndex:=0;
  if FApp.TitleBar.Visible then
  begin
    PinCount:=FApp.TitleBar.QuickAccess.ChildCount;
    FPin.Execute;
    Check(FPin.Checked AND (FApp.TitleBar.QuickAccess.ChildCount = PinCount + 1), 'pin favorite');
    FRibbon.Mode:=grmSingleRow;
    LayoutSettings(True);
    FPin.Execute;
    Check(NOT FPin.Checked AND (FApp.TitleBar.QuickAccess.ChildCount = PinCount), 'remove favorite pin');
    FRibbon.Mode:=grmExpanded;
    LayoutSettings(False);
    Check((FRibbon.Mode = grmSingleRow) AND FPin.Checked, 'reopen saved layout and action IDs from disk');
    FPin.Execute;
    FRibbon.Mode:=grmExpanded;
  end;
  FHost.Resize(420, 410);
  Render;
  Check((NOT FNewButton.ShowCaption) AND (NOT FFilter.Visible OR (FFilter.Bounds.Width > 100)) AND
    (FBody.Bounds.Height >= 40) AND (FRibbon.Visible OR (FBody.Bounds.Height > 100)), 'narrow layout');
  FBody.InsertText('Unsaved');
  FApp.RequestClose;
  FPrompt.Close(gmrYes);
  Check(FApp.CloseRequested, 'confirmed close after second edit');
end;

procedure TFolio.Run;
var
  Event: TSDL_Event;
begin
  if FindCmdLineSwitch('self-test') then
  begin
    SelfTest;
    Exit;
  end;
  Render;
  SDL_RenderPresent(FRenderer);
  if NOT SDL_ShowWindow(FApp.Window) then raise Exception.Create(String(SDL_GetError));
  while True do
  begin
    while SDL_PollEvent(@Event) do
    begin
      if (Event.type_ = SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED) AND (Event.window.windowID = SDL_GetWindowID(FApp.Window)) then UpdateScale;
      FApp.ProcessEvent(Event);
      if FApp.CloseRequested then
      begin
        LayoutSettings(True);
        Exit;
      end;
    end;
    Render;
    SDL_RenderPresent(FRenderer);
    SDL_Delay(16);
  end;
end;

end.
