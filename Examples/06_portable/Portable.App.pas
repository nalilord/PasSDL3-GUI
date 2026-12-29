unit Portable.App;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, SDL3, PasSDL3.GUI, PasSDL3.GUI.Window, PasSDL3.GUI.Fonts.SDLTTF,
  PasSDL3.GUI.Theme, PasSDL3.GUI.Host.SDL3, Portable.Store;

type
  { The launcher owns the window and presentation. The journal owns only
    the controls, font faces, action and picture it adds to the window. }
  TPortableJournal = class
  private
    FWindow: TGuiAppWindow;
    FFolder, FAssetPath: String;
    FFonts: TGuiSDLTTFFontCollection;
    FAtlas: PSDL_Texture;
    FTheme: TGuiTheme;
    FEntries: TEntries;
    FIndex, FWidth, FHeight: Integer;
    FDirty, FLoading, FDiscard, FClosing: Boolean;
    FAutoSave, FReloadAtlas: Boolean;
    FSaveDeadline: UInt64;
    FView, FHeader: TGuiPanel;
    FMark: TGuiControl;
    FBrand, FSection, FHeading, FDate, FStatus, FCount, FPrompt: TGuiLabel;
    FList: TGuiThumbnailList;
    FEditor: TGuiMemo;
    FCover: TGuiIcon;
    FMenuButton, FSaveButton: TGuiButton;
    FSave: TGuiAction;
    FMenu: TGuiPopupMenu;
    FDialog: TGuiDialog;
    procedure LoadAssets;
    procedure LoadAtlas;
    function Postcard(AIndex: Integer): TGuiDrawable;
    procedure Lifecycle(ANotice: TGuiSDL3Lifecycle);
    procedure Build;
    procedure Arrange;
    procedure ShowEntry;
    procedure Selected(Sender: TGuiControl);
    procedure Edited(Sender: TGuiControl);
    procedure SaveIfDue(ANow: UInt64);
    procedure SaveClicked(Sender: TObject);
    procedure MenuClicked(Sender: TGuiControl);
    procedure ResetClicked(Sender: TObject);
    procedure DialogClosed(Sender: TGuiControl);
    procedure QueryClose(var ACanClose: Boolean);
    procedure Confirm(AClosing: Boolean);
  public
    constructor Create(AWindow: TGuiAppWindow; const ADataFolder: String = ''; const AAssets: String = '');
    destructor Destroy; override;
    function Save: Boolean;
    function ProcessEvent(const AEvent: TSDL_Event): Boolean;
    procedure Render;
    procedure SelfTest(AVerify: Boolean);
    property Dirty: Boolean read FDirty;
    property AutoSave: Boolean read FAutoSave write FAutoSave;
  end;

implementation

uses
  Classes, Math, PasSDL3.GUI.Assets.SDL3, PasSDL3.GUI.Fonts, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Renderer.Canvas;

const
  ASSETS = 'Portable.assets/';
  TITLES: array[0..ENTRY_COUNT - 1] of String = (
    'First light', 'Evening crossing', 'After the rain', 'Ember sky', 'Pine inlet', 'Blue hour',
    'Open water', 'Last ferry', 'The high pass', 'Red horizon', 'Low cloud', 'Winter stars');
  DATES: array[0..ENTRY_COUNT - 1] of String = (
    '03 Apr', '14 Apr', '22 May', '05 Jun', '27 Jun', '09 Jul',
    '31 Jul', '11 Sep', '23 Sep', '18 Oct', '07 Nov', '19 Dec');
  LOCATIONS: array[0..ENTRY_COUNT - 1] of String = (
    'North pier', 'Ferry landing', 'Shingle beach', 'West lookout', 'Pine inlet', 'Old boathouse',
    'South bank', 'Ferry landing', 'Ridge trail', 'West lookout', 'Lake road', 'North pier');
  ORIGINALS: TEntries = (
    'The first boat left before the sun cleared the ridge. For a few minutes the water was the same green as the pines.' + #10#10 +
    'Come back tomorrow with the long lens. The herons are nesting just east of the pier.',
    'A pair of swifts followed the ferry halfway across the lake. By the time we reached the landing, the hills had turned violet.',
    'Rain stopped at noon. A line of foam along the beach marked the highest waves.',
    'The ridge held its colour long after the trail went dark. A woodpecker was still calling from the valley below.',
    'Found a new path behind the old jetty. The water here is shallow enough to see the shadows of minnows on the sand.',
    'The moon rose over the boathouse roof. No wind tonight, just the ropes tapping the masts.',
    'We paddled out past the reeds and let the current turn the boat back towards home.',
    'The summer timetable ends today. Only three of us on the last ferry, all sitting outside.',
    'First snow on the pass. The birches along the lower trail are still green.',
    'The red band along the horizon faded in less than ten minutes. I made a quick sketch from the lookout.',
    'Cloud all the way down to the road. Only the sound of the buoy bell gave away the lake.',
    'A clear sky after a week of snow. The brightest stars reflected in the last stretch of open water.');

type
  TLakeMark = class(TGuiControl)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure TLakeMark.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Ink: TGuiColor;
begin
  R:=AbsoluteBounds;
  Ink:=GuiColor(182, 232, 212);
  ACanvas.FillRoundedRect(GuiRect(R.Left + 22, R.Top + 2, 8, 8), 4, GuiColor(255, 205, 132));
  ACanvas.DrawLine(GuiPoint(R.Left, R.Top + 23), GuiPoint(R.Left + 12, R.Top + 6), 2.5, Ink);
  ACanvas.DrawLine(GuiPoint(R.Left + 12, R.Top + 6), GuiPoint(R.Left + 23, R.Top + 23), 2.5, Ink);
  ACanvas.DrawLine(GuiPoint(R.Left + 18, R.Top + 16), GuiPoint(R.Left + 22, R.Top + 12), 2.5, Ink);
  ACanvas.DrawLine(GuiPoint(R.Left + 22, R.Top + 12), GuiPoint(R.Left + 32, R.Top + 23), 2.5, Ink);
  ACanvas.DrawLine(GuiPoint(R.Left, R.Top + 28), GuiPoint(R.Left + 32, R.Top + 28), 2.5, Ink);
end;

constructor TPortableJournal.Create(AWindow: TGuiAppWindow; const ADataFolder, AAssets: String);
begin
  inherited Create;
  FWindow:=AWindow;
  FAssetPath:=AAssets;
  FEntries:=ORIGINALS;
  LoadAssets;
  Build;
  try
    FFolder:=JournalFolder(ADataFolder);
    case LoadJournal(FFolder, FEntries, FIndex) of
      jsCurrent: FStatus.Caption:='Saved locally';
      jsBackup: FStatus.Caption:='Recovered from backup';
    end;
  except
    on E: Exception do
    begin
      FStatus.Caption:='Could not open saved notes';
      FStatus.Hint:=E.Message;
    end;
  end;
  FWindow.OnCloseQuery:=QueryClose;
  FWindow.Host.OnLifecycle:=Lifecycle;
  FWindow.Host.UseSafeArea:=True;
  Arrange;
  FList.SelectedIndex:=FIndex;
end;

destructor TPortableJournal.Destroy;
begin
  if Assigned(FWindow) then
  begin
    FWindow.OnCloseQuery:=nil;
    FWindow.Host.OnLifecycle:=nil;
    if Assigned(FSave) then FWindow.Host.Context.Shortcuts.UnregisterAction(FSave);
    FWindow.Host.Canvas.Fonts:=nil;
  end;
  FView.Free;
  FSave.Free;
  if Assigned(FAtlas) then SDL_DestroyTexture(FAtlas);
  FFonts.Free;
  inherited;
end;

procedure TPortableJournal.LoadAssets;
var
  Bytes: TBytes;

  procedure AddFace(const AName: String; ASize: Integer; ABold: Boolean);
  var
    Spec: TGuiFontSpec;
  begin
    Spec:=GuiFontSpec(AName, '', ASize);
    if ABold then Spec.Weight:=gfwBold;
    FFonts.AddFont(AName, TGuiSDLTTFFontRenderer.CreateFromMemory(@Bytes[0], Length(Bytes), Spec, False));
  end;

begin
  Bytes:=GuiReadAsset(ASSETS + 'LiberationSans-Regular.ttf', FAssetPath);
  if Length(Bytes) = 0 then raise EReadError.Create('The bundled font is empty');
  FFonts:=TGuiSDLTTFFontCollection.Create;
  AddFace('body', 15, False);
  AddFace('small', 13, False);
  AddFace('label', 13, True);
  AddFace('brand', 21, True);
  AddFace('heading', 29, True);
  AddFace('note', 17, False);
  FWindow.Host.Canvas.Fonts:=FFonts;
  FTheme:=GuiWin11LightTheme;
  try
    FTheme:=GuiLoadThemeFromString(GuiUtf8Text(GuiReadAsset(ASSETS + 'Journal.ini', FAssetPath)), FTheme);
  except
    on E: EReadError do SDL_Log('Theme unavailable. Using the built-in palette.');
  end;
  LoadAtlas;
end;

procedure TPortableJournal.LoadAtlas;
var
  W, H: Single;
  I: Integer;
begin
  FReloadAtlas:=False;
  try
    FAtlas:=GuiTextureFromBytes(FWindow.Renderer, GuiReadAsset(ASSETS + 'Postcards.png', FAssetPath));
    if NOT SDL_GetTextureSize(FAtlas, @W, @H) OR (W <> 1536) OR (H <> 1536) then
    begin
      SDL_DestroyTexture(FAtlas);
      FAtlas:=nil;
      raise EReadError.Create('Unexpected postcard dimensions');
    end;
    SDL_SetTextureScaleMode(FAtlas, SDL_SCALEMODE_LINEAR);
  except
    on E: EReadError do SDL_Log('Illustrations unavailable. Using the text list.');
  end;
  if NOT Assigned(FList) then Exit;
  for I:=0 to FList.Count - 1 do FList[I].Image:=Postcard(I);
  FCover.Drawable:=Postcard(FIndex);
  Arrange;
end;

function TPortableJournal.Postcard(AIndex: Integer): TGuiDrawable;
begin
  if NOT Assigned(FAtlas) then Exit(GuiEmptyDrawable);
  Result:=GuiImageDrawable(FAtlas, GuiRect((AIndex MOD 2) * 768, (AIndex DIV 2) * 256, 768, 256));
end;

procedure TPortableJournal.Lifecycle(ANotice: TGuiSDL3Lifecycle);
var
  I: Integer;
begin
  case ANotice of
    gslSuspend, gslTerminate:
      if FDirty then Save;
    gslDeviceLost, gslDeviceReset, gslLowMemory:
    begin
      FCover.Drawable:=GuiEmptyDrawable;
      for I:=0 to FList.Count - 1 do FList[I].Image:=GuiEmptyDrawable;
      if Assigned(FAtlas) then SDL_DestroyTexture(FAtlas);
      FAtlas:=nil;
      FReloadAtlas:=True;
    end;
  end;
end;

procedure TPortableJournal.Build;
var
  I: Integer;
  Item: TGuiThumbnailItem;
  Style: TGuiStyle;

  function LabelFor(AParent: TGuiControl; const ACaption, AFont: String): TGuiLabel;
  begin
    Result:=TGuiLabel.Create;
    AParent.Add(Result);
    Result.Caption:=ACaption;
    Result.FontName:=AFont;
    Result.TextHorizontalAlign:=ghtaLeft;
  end;

begin
  FView:=TGuiPanel.Create;
  FWindow.Root.Add(FView);
  FView.Align:=gaClient;
  FHeader:=TGuiPanel.Create;
  FView.Add(FHeader);
  FMark:=TLakeMark.Create;
  FMark.Enabled:=False;
  FHeader.Add(FMark);
  FBrand:=LabelFor(FHeader, 'Field notes', 'brand');
  FMenuButton:=TGuiButton.Create;
  FHeader.Add(FMenuButton);
  FMenuButton.Caption:='Menu';
  FMenuButton.OnClick:=MenuClicked;
  FSave:=TGuiAction.Create('notes.save', 'Save notes', SaveClicked);
  FSave.SetShortcut(Ord('S'), [gemPrimary]);
  FWindow.Host.Context.Shortcuts.RegisterAction(FSave);
  FSaveButton:=TGuiButton.Create;
  FHeader.Add(FSaveButton);
  FSaveButton.Action:=FSave;
  FSaveButton.StyleClass:='Primary';
  FSection:=LabelFor(FView, 'LAKE JOURNAL    /    12 ENTRIES', 'label');
  FList:=TGuiThumbnailList.Create;
  FView.Add(FList);
  FList.CaptionBesideImage:=True;
  FList.TouchScroll:=True;
  FList.ThumbnailWidth:=82;
  FList.ThumbnailHeight:=56;
  FList.SubTextHeight:=18;
  FList.Fit:=gifCover;
  for I:=0 to ENTRY_COUNT - 1 do
  begin
    Item:=FList.AddItem(TITLES[I], Postcard(I));
    Item.SubText:=DATES[I] + '   /   ' + LOCATIONS[I];
    Item.SubTextColor:=FTheme.MutedText;
  end;
  FList.OnSelect:=Selected;
  FCover:=TGuiIcon.Create;
  FView.Add(FCover);
  FCover.Fit:=gifCover;
  FDate:=LabelFor(FView, '', 'label');
  FHeading:=LabelFor(FView, '', 'heading');
  FEditor:=TGuiMemo.Create;
  FView.Add(FEditor);
  FEditor.WordWrap:=True;
  FEditor.FontName:='note';
  FEditor.LineHeight:=26;
  FEditor.Placeholder:='Write your observations here';
  FEditor.OnChange:=Edited;
  FStatus:=LabelFor(FView, 'Ready', 'small');
  FCount:=LabelFor(FView, '', 'small');
  FCount.TextHorizontalAlign:=ghtaRight;

  FMenu:=TGuiPopupMenu.Create;
  FMenu.PopupItemHeight:=44;
  FView.Add(FMenu);
  FMenu.Menu.Add('Save notes').Action:=FSave;
  FMenu.Menu.Add('Restore original entry...', ResetClicked);
  FDialog:=TGuiDialog.Create;
  FView.Add(FDialog);
  FDialog.Visible:=False;
  FDialog.TitleButtons:=[gdbClose];
  FDialog.StandardButtons:=[gsbOk, gsbCancel];
  FDialog.OnClose:=DialogClosed;
  FPrompt:=LabelFor(FDialog.ClientPanel, '', 'body');
  FPrompt.Align:=gaClient;

  FWindow.Host.ApplyTheme(FTheme);
  Style:=FView.Style;
  Style.CornerRadius:=0;
  FView.Style:=Style;
  FView.BorderWidth:=0;
  FView.BackgroundColor:=FTheme.WindowBackground;
  Style:=FHeader.Style;
  Style.CornerRadius:=0;
  FHeader.Style:=Style;
  FHeader.BorderWidth:=0;
  FHeader.BackgroundColor:=GuiColor(14, 57, 54);
  FHeader.BorderColor:=FHeader.BackgroundColor;
  FBrand.TextColor:=GuiColor(255, 255, 255);
  FSection.TextColor:=FTheme.MutedText;
  FDate.TextColor:=FTheme.PrimaryAccent;
  FHeading.TextColor:=FTheme.Text;
  FStatus.TextColor:=FTheme.MutedText;
  FCount.TextColor:=FTheme.MutedText;
  FList.BackgroundColor:=FView.BackgroundColor;
  FList.BorderColor:=FView.BackgroundColor;
  FList.Padding:=GuiBox(0);
  FEditor.Padding:=GuiBox(16);
  Style:=FSaveButton.Style;
  Style.BackgroundColor:=GuiColor(178, 232, 207);
  Style.HoverBackgroundColor:=GuiColor(202, 245, 225);
  Style.PressedBackgroundColor:=GuiColor(145, 211, 183);
  Style.BorderColor:=Style.BackgroundColor;
  Style.TextColor:=FHeader.BackgroundColor;
  GuiUpdateStyleDrawables(Style);
  FSaveButton.Style:=Style;
  FSaveButton.TextColor:=Style.TextColor;
end;

procedure TPortableJournal.Arrange;
var
  Pad, Side, X, Y, W, H, Band, Picture, ListHeight: Integer;
  Compact: Boolean;
begin
  FWidth:=Round(FWindow.Root.Bounds.Width);
  FHeight:=Round(FWindow.Root.Bounds.Height);
  W:=FWidth;
  H:=FHeight;
  { A landscape keyboard can leave only 135 logical pixels. Keep the
    editor visible and bring navigation back when the keyboard closes. }
  FHeader.Visible:=H >= 200;
  FStatus.Visible:=H >= 112;
  if NOT FHeader.Visible then
  begin
    FSection.Visible:=False;
    FList.Visible:=False;
    FCover.Visible:=False;
    FDate.Visible:=False;
    FHeading.Visible:=False;
    FCount.Visible:=False;
    FEditor.Padding:=GuiBox(6);
    if FStatus.Visible then Pad:=32 else Pad:=6;
    FEditor.Bounds:=GuiRect(8, 6, Max(0, W - 16), Max(0, H - Pad - 6));
    FStatus.Bounds:=GuiRect(10, H - 29, Max(0, W - 20), 26);
    FWindow.Host.Context.UpdateLayout;
    Exit;
  end;
  FEditor.Padding:=GuiBox(16);
  Compact:=(W < 690) AND ((W < 600) OR (H >= 440));
  if Compact OR (H < 440) then Pad:=12 else Pad:=24;
  if (W < 440) OR (H < 440) then Band:=56 else Band:=68;
  FHeader.Bounds:=GuiRect(0, 0, W, Band);
  FMark.Visible:=W >= 394;
  FMark.Bounds:=GuiRect(Pad, (Band - 32) DIV 2, 32, 32);
  X:=Pad;
  if FMark.Visible then Inc(X, 44);
  FBrand.Bounds:=GuiRect(X, 0, Max(0, W - X - 206 - Pad), Band);
  if FBrand.Bounds.Width < 122 then FBrand.FontName:='label' else FBrand.FontName:='brand';
  FMenuButton.Bounds:=GuiRect(W - Pad - 192, (Band - 42) DIV 2, 74, 42);
  FSaveButton.Bounds:=GuiRect(W - Pad - 108, (Band - 42) DIV 2, 108, 42);
  if W < 326 then
  begin
    FBrand.Visible:=False;
    FMenuButton.Bounds:=GuiRect(Pad, (Band - 42) DIV 2, 70, 42);
  end
  else FBrand.Visible:=True;
  FSection.Visible:=NOT Compact;
  FSection.Bounds:=GuiRect(Pad, Band + 10, 270, 24);
  if Compact then
  begin
    ListHeight:=EnsureRange(H DIV 4, 86, 190);
    FList.Visible:=H >= 280;
    FList.Bounds:=GuiRect(Pad, Band + Pad, Max(0, W - Pad * 2), ListHeight);
    X:=Pad;
    Y:=Band + Pad;
    if FList.Visible then Inc(Y, ListHeight + Pad);
  end
  else
  begin
    Side:=EnsureRange(W DIV 3, 262, 320);
    X:=Side + Pad * 2;
    Y:=Band + Pad;
    FList.Visible:=True;
    FList.Bounds:=GuiRect(Pad, Band + 44, Side, Max(0, H - Band - 44 - Pad));
  end;
  FList.SelectedIndex:=FList.SelectedIndex;
  W:=Max(0, W - X - Pad);
  Picture:=Min(240, Min(W DIV 3, (H - Y) DIV 3));
  FCover.Visible:=Assigned(FAtlas) AND (Picture >= 100) AND (H - Y >= 334);
  if FCover.Visible then
  begin
    FCover.Bounds:=GuiRect(X, Y, W, Picture);
    Inc(Y, Picture + 16);
  end;
  FDate.Visible:=H - Y > 210;
  if FDate.Visible then
  begin
    FDate.Bounds:=GuiRect(X, Y, W, 20);
    Inc(Y, 24);
  end;
  FHeading.Visible:=H - Y >= 162;
  if FHeading.Visible then
  begin
    if Compact OR (H < 440) then FHeading.FontName:='brand' else FHeading.FontName:='heading';
    FHeading.Bounds:=GuiRect(X, Y, W, 36);
    Inc(Y, 46);
  end;
  FEditor.Bounds:=GuiRect(X, Y, W, Max(0, H - Y - 45));
  FCount.Visible:=W > 340;
  FCount.Bounds:=GuiRect(X + W - 100, H - 41, 100, 26);
  if FCount.Visible then Dec(W, 108);
  FStatus.Bounds:=GuiRect(X, H - 41, W, 26);
  FDialog.Bounds:=GuiRect(0, 0, Min(352, Max(0, FWidth - 24)), Min(166, Max(0, H - 24)));
  FWindow.Host.Context.UpdateLayout;
end;

procedure TPortableJournal.ShowEntry;
begin
  FLoading:=True;
  try
    FHeading.Caption:=TITLES[FIndex];
    FDate.Caption:=UpperCase(DATES[FIndex] + '    /    ' + LOCATIONS[FIndex]);
    FCover.Drawable:=FList[FIndex].Image;
    FEditor.LoadText(FEntries[FIndex]);
    FCount.Caption:=Format('Entry %d of %d', [FIndex + 1, ENTRY_COUNT]);
  finally
    FLoading:=False;
  end;
end;

procedure TPortableJournal.Selected(Sender: TGuiControl);
begin
  if FList.SelectedIndex < 0 then Exit;
  FIndex:=FList.SelectedIndex;
  ShowEntry;
end;

procedure TPortableJournal.Edited(Sender: TGuiControl);
begin
  if FLoading then Exit;
  FEntries[FIndex]:=FEditor.Text;
  FDirty:=True;
  FSaveDeadline:=SDL_GetTicks + 500;
  FStatus.Caption:='Unsaved changes';
  FStatus.Hint:='';
end;

procedure TPortableJournal.SaveIfDue(ANow: UInt64);
begin
  if FAutoSave AND FDirty AND (FSaveDeadline <> 0) AND (ANow >= FSaveDeadline) then Save;
end;

function TPortableJournal.Save: Boolean;
begin
  FSaveDeadline:=0;
  try
    SaveJournal(FFolder, FEntries, FIndex);
    FDirty:=False;
    FStatus.Caption:='Saved locally';
    FStatus.Hint:='';
    Result:=True;
  except
    on E: Exception do
    begin
      FStatus.Caption:='Save failed. Draft kept open';
      FStatus.Hint:=E.Message;
      Result:=False;
    end;
  end;
end;

procedure TPortableJournal.SaveClicked(Sender: TObject);
begin
  Save;
end;

procedure TPortableJournal.MenuClicked(Sender: TGuiControl);
var
  R: TGuiRect;
begin
  R:=FMenuButton.AbsoluteBounds;
  FMenu.PopupAt(GuiPoint(R.Left, R.Top + R.Height + 4));
end;

procedure TPortableJournal.Confirm(AClosing: Boolean);
begin
  if Assigned(FWindow.Host.Context.ModalControl) then Exit;
  FClosing:=AClosing;
  if AClosing then
  begin
    FDialog.Title:='Close field notes';
    FPrompt.Caption:='Discard all unsaved changes?';
  end
  else
  begin
    FDialog.Title:='Restore original entry';
    FPrompt.Caption:='Replace this note with the original?';
  end;
  FDialog.ShowModal;
end;

procedure TPortableJournal.ResetClicked(Sender: TObject);
begin
  Confirm(False);
end;

procedure TPortableJournal.DialogClosed(Sender: TGuiControl);
begin
  if FDialog.ModalResult <> gmrOk then Exit;
  if FClosing then
  begin
    FDiscard:=True;
    FWindow.RequestClose;
    Exit;
  end;
  FEntries[FIndex]:=ORIGINALS[FIndex];
  ShowEntry;
  Edited(FEditor);
end;

procedure TPortableJournal.QueryClose(var ACanClose: Boolean);
begin
  if FAutoSave AND FDirty AND NOT FDiscard then Save;
  ACanClose:=FDiscard OR NOT FDirty;
  if NOT ACanClose then Confirm(True);
end;

function TPortableJournal.ProcessEvent(const AEvent: TSDL_Event): Boolean;
begin
  if (AEvent.type_ = SDL_EVENT_KEY_DOWN) AND (AEvent.key.key = SDLK_AC_BACK) AND
    (AEvent.key.windowID = SDL_GetWindowID(FWindow.Window)) AND FWindow.Host.ReadyToRender then
  begin
    if AEvent.key.repeat_ then Exit(True);
    if FMenu.PopupOpen OR (FEditor.ActiveChildPopup <> nil) then FWindow.Host.Context.ClosePopups(nil)
    else if Assigned(FWindow.Host.Context.ModalControl) then FDialog.ExecuteCancel
    else if FWindow.Host.Context.FocusedControl = FEditor then FWindow.Host.CancelInput
    else FWindow.RequestClose;
    Exit(True);
  end;
  Result:=FWindow.ProcessEvent(AEvent);
end;

procedure TPortableJournal.Render;
begin
  if NOT FWindow.Host.ReadyToRender then Exit;
  if FReloadAtlas then LoadAtlas;
  SaveIfDue(SDL_GetTicks);
  if (FWidth <> Round(FWindow.Root.Bounds.Width)) OR (FHeight <> Round(FWindow.Root.Bounds.Height)) then Arrange;
  FWindow.Render;
end;

{$I Portable.Checks.inc}

end.
