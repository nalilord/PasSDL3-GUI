program Win95ThemeTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Core, PasSDL3.GUI.Columns, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files,
  PasSDL3.GUI.Controls.TitleBar, DataTestCanvas;

type
  TEdgeCanvas = class(TDataTestCanvas)
  public
    FTop, FBottom: TGuiColor;
    FProbe: TGuiPoint;
    FPixel: TGuiColor;
    FNavyCount: Integer;
    FNavyRect: TGuiRect;
    FWhiteText: String;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign); override;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
  end;

procedure TEdgeCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
begin
  if (AColor.R = 255) AND (AColor.G = 255) AND (AColor.B = 255) then FWhiteText:=AText;
end;

procedure TEdgeCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  inherited;
  if GuiRectContains(ARect, FProbe) then FPixel:=AColor;
  if (AColor.R = 0) AND (AColor.G = 0) AND (AColor.B = 128) AND (ARect.Height > 4) then
  begin
    Inc(FNavyCount);
    FNavyRect:=ARect;
  end;
  if (ARect.Height <> 1) OR (ARect.Width < 30) then Exit;
  if ARect.Top = 0 then FTop:=AColor;
  if ARect.Top = 23 then FBottom:=AColor;
end;

procedure Check(AOK: Boolean; const AText: String);
begin
  if NOT AOK then raise Exception.Create(AText);
  WriteLn('PASS: ', AText);
end;

procedure Send(AControl: TGuiControl; AKind: TGuiEventKind; X, Y: TGuiFloat; AKey: Integer = 0);
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=AKind;
  E.Position:=GuiPoint(X, Y);
  E.Button:=gmbLeft;
  E.KeyCode:=AKey;
  AControl.HandleEvent(E);
end;

procedure CheckChoices(Canvas: TEdgeCanvas);
var
  Radio: TGuiRadioButton;
  Box: TGuiCheckBox;
  function At(AControl: TGuiControl; X, Y: Integer): Byte;
  begin
    Canvas.FPixel:=GuiColor(31, 31, 31);
    Canvas.FProbe:=GuiPoint(X, Y);
    AControl.Paint(Canvas);
    Result:=Canvas.FPixel.R;
  end;
begin
  Radio:=TGuiRadioButton.Create;
  Box:=TGuiCheckBox.Create;
  try
    Radio.Bounds:=GuiRect(0, 0, 120, 25);
    Box.Bounds:=Radio.Bounds;
    GuiApplyTheme(Radio, GuiWin95Theme);
    GuiApplyTheme(Box, GuiWin95Theme);
    Check((At(Radio, 10, 6) = 128) AND (At(Radio, 10, 7) = 0) AND (At(Radio, 10, 17) = 192) AND
      (At(Radio, 10, 18) = 255), 'radio has four distinct rim shades');
    Check(At(Radio, 10, 12) = 255, 'empty radio center');
    Radio.Pressed:=True;
    Check(At(Radio, 10, 12) = 192, 'pressed radio face');
    Radio.Pressed:=False;
    Radio.Checked:=True;
    Check(At(Radio, 10, 12) = 0, 'black radio dot');
    Radio.Enabled:=False;
    Check(At(Radio, 10, 12) = 128, 'disabled radio dot');
    Box.Checked:=True;
    Check(At(Box, 9, 13) = 0, 'black check mark');
    Box.State:=gcbGrayed;
    Check(At(Box, 9, 13) = 128, 'mixed check mark');
  finally
    Box.Free;
    Radio.Free;
  end;
end;

procedure CheckScrolling(Canvas: TEdgeCanvas);
var
  Bar: TGuiScrollBar;
  List: TGuiListBox;
  Columns: TGuiColumnLayout;
  E: TGuiEvent;
  Lane: TGuiRect;
  I: Integer;
begin
  Bar:=TGuiScrollBar.Create;
  List:=TGuiListBox.Create;
  Columns:=TGuiColumnLayout.Create(nil);
  try
    GuiApplyTheme(Bar, GuiWin95Theme);
    Bar.Bounds:=GuiRect(0, 0, 20, 200);
    Bar.Padding:=GuiBox(2);
    Bar.Value:=20;
    Send(Bar, gekMouseDown, 10, 10);
    Send(Bar, gekMouseMove, 10, 150);
    Send(Bar, gekMouseUp, 10, 150);
    Check(Bar.Value = 19, 'arrow takes one step and never grabs the thumb');
    Send(Bar, gekMouseDown, 10, 190);
    Send(Bar, gekMouseUp, 10, 190);
    Check(Bar.Value = 20, 'down arrow');
    Send(Bar, gekMouseDown, 10, 140);
    Send(Bar, gekMouseUp, 10, 140);
    Check(Bar.Value = 40, 'rail takes one page');
    Bar.Orientation:=goHorizontal;
    Bar.Bounds:=GuiRect(0, 0, 200, 20);
    Bar.Value:=0;
    Send(Bar, gekMouseDown, 24, 10);
    Send(Bar, gekMouseMove, 161, 10);
    Send(Bar, gekMouseUp, 161, 10);
    Check(Bar.Value = 100, 'horizontal thumb reaches maximum before the right arrow');
    Send(Bar, gekMouseDown, 10, 10);
    Send(Bar, gekMouseUp, 10, 10);
    Check(Bar.Value = 99, 'left arrow');
    Lane:=GuiScrollLane(GuiRect(0, 0, 16, 20), True);
    Check((Lane.Top = 0) AND (Lane.Height = 20), 'tiny tracks omit overlapping arrows');
    GuiApplyTheme(List, GuiWin95Theme);
    List.Bounds:=GuiRect(0, 0, 140, 180);
    for I:=0 to 39 do List.Items.Add(IntToStr(I));
    List.SelectedIndex:=0;
    Send(List, gekMouseDown, 130, 170);
    Send(List, gekMouseUp, 130, 170);
    Check((List.ScrollY = List.ItemHeight) AND (List.SelectedIndex = 0), 'list arrow scrolls one row without selecting');
    List.ScrollY:=0;
    Send(List, gekMouseDown, 130, 24);
    Send(List, gekMouseMove, 130, 144);
    Send(List, gekMouseUp, 130, 144);
    Check(List.ScrollY = List.MaxScrollY, 'embedded thumb uses shortened drag travel');
    List.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'dither tiles preserve the clip stack');
    Columns.Add('A', 200);
    Columns.Add('B', 200);
    Columns.Prepare(GuiRect(2, 2, 180, 90), GuiRect(0, 0, 200, 110), 16, True);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(174, 100);
    Check(Columns.Handle(E) AND E.Handled AND (Columns.ScrollX = 16), 'horizontal column arrow consumes its click');
  finally
    Columns.Free;
    List.Free;
    Bar.Free;
  end;
end;

procedure CheckPopup(Canvas: TEdgeCanvas);
var
  Combo: TGuiComboBox;
  Drop: TGuiDropDownButton;
  I: Integer;
  R: TGuiRect;
  procedure PaintHot(const AText: String; ARow: Integer);
  begin
    Canvas.FNavyCount:=0;
    Canvas.FWhiteText:='';
    Combo.Paint(Canvas);
    Combo.PaintOverlay(Canvas);
    Check((Canvas.FNavyCount = 1) AND (Canvas.FWhiteText = AText) AND (Canvas.ClipDepth = 0) AND
      (Canvas.FNavyRect.Top = R.Top + ARow * Combo.ItemHeight), 'single popup highlight on ' + AText);
  end;
begin
  Combo:=TGuiComboBox.Create;
  Drop:=TGuiDropDownButton.Create;
  try
    Combo.Bounds:=GuiRect(0, 0, 150, 24);
    GuiApplyTheme(Combo, GuiWin95Theme);
    for I:=0 to 11 do Combo.AddItem('Item ' + IntToStr(I));
    Combo.SelectedIndex:=1;
    Combo.Focused:=True;
    Canvas.FNavyCount:=0;
    Combo.Paint(Canvas);
    Check((Canvas.FNavyCount = 1) AND (Canvas.FWhiteText = 'Item 1') AND
      (Canvas.FNavyRect.Width < 134), 'focused combo highlights only the value field');
    Combo.DroppedDown:=True;
    R:=Combo.PopupBounds;
    PaintHot('Item 1', 1);
    Send(Combo, gekMouseMove, 10, R.Top + 3 * Combo.ItemHeight + 4);
    PaintHot('Item 3', 3);
    Send(Combo, gekKeyDown, 0, 0, $40000051);
    PaintHot('Item 4', 4);
    Send(Combo, gekKeyDown, 0, 0, 27);
    Check((Combo.SelectedIndex = 1) AND NOT Combo.DroppedDown, 'Escape discards the preview');
    Combo.DroppedDown:=True;
    Send(Combo, gekMouseDown, 140, R.Top + R.Height - 8);
    Send(Combo, gekMouseUp, 140, R.Top + R.Height - 8);
    Check(Combo.DroppedDown AND (Combo.SelectedIndex = 1), 'popup arrow keeps the combo open');
    PaintHot('Item 1', 0);
    Send(Combo, gekMouseMove, 10, R.Top + Combo.ItemHeight + 4);
    Send(Combo, gekKeyDown, 0, 0, 13);
    Check((Combo.SelectedIndex = 2) AND NOT Combo.DroppedDown, 'Enter accepts the visible highlight');
    Drop.Bounds:=Combo.Bounds;
    GuiApplyTheme(Drop, GuiWin95Theme);
    for I:=0 to 11 do Drop.AddItem('Option ' + IntToStr(I));
    Drop.SelectedIndex:=0;
    Drop.DroppedDown:=True;
    Send(Drop, gekMouseMove, 10, 24 + 2 * Drop.ItemHeight + 4);
    Canvas.FNavyCount:=0;
    Drop.PaintOverlay(Canvas);
    Check((Canvas.FNavyCount = 1) AND (Canvas.FWhiteText = 'Option 2') AND
      (Drop.SelectedIndex = 0), 'dropdown hover previews a single row without committing');
  finally
    Drop.Free;
    Combo.Free;
  end;
end;

procedure CheckCaptions(Canvas: TEdgeCanvas);
var
  Context: TGuiContext;
  Dialog: TGuiDialog;
  Bar: TGuiTitleBar;
  R: TGuiRect;
  procedure Click(X, Y: Integer);
  begin
    Send(Dialog, gekMouseDown, X, Y);
    Send(Dialog, gekMouseUp, X, Y);
  end;
begin
  Context:=TGuiContext.Create;
  try
    Context.Resize(640, 480);
    Dialog:=TGuiDialog.Create;
    Context.Root.Add(Dialog);
    Dialog.Bounds:=GuiRect(0, 0, 300, 160);
    Dialog.Title:='Settings';
    Dialog.TitleButtons:=[gdbMinimize, gdbMaximize, gdbClose];
    GuiApplyTheme(Dialog, GuiWin95Theme);
    Dialog.WindowMode:=gdwmResizable;
    Dialog.Arrange(Dialog.Bounds);
    Canvas.FProbe:=GuiPoint(100, 8);
    Dialog.Paint(Canvas);
    Check(GuiColorToHex(Canvas.FPixel) = '#808080FF', 'inactive gray caption');
    Dialog.Activate;
    Dialog.Paint(Canvas);
    R:=Canvas.FNavyRect;
    Check((R.Left = 3) AND (R.Top = 3) AND (R.Width = 294) AND (R.Height = 18) AND
      (Canvas.FWhiteText = Dialog.Title), 'active caption inside three pixel frame');
    Check(Dialog.IsTitleDragPoint(GuiPoint(244, 5)) AND NOT Dialog.IsTitleDragPoint(GuiPoint(245, 5)) AND
      Dialog.IsTitleDragPoint(GuiPoint(278, 7)) AND NOT Dialog.IsTitleDragPoint(GuiPoint(279, 7)), 'caption gaps and button edges');
    Click(245, 5);
    Check((Dialog.WindowState = gdsMinimized) AND (Dialog.Bounds.Height = 24), 'minimize to the framed caption');
    Click(260, 18);
    Check(Dialog.WindowState = gdsNormal, 'restore at opposite corner of minimize button');
    Click(261, 5);
    Check(Dialog.WindowState = gdsMaximized, 'adjacent maximize button');
    Click(608, 12);
    Check(Dialog.WindowState = gdsNormal, 'restore from maximized');
    GuiApplyTheme(Dialog, GuiWin11DarkTheme);
    Check((Dialog.TitleBarHeight = 32) AND (Dialog.Padding.Top = 40), 'theme restores title and content spacing');
    Dialog.ShowTitleBar:=False;
    GuiApplyTheme(Dialog, GuiWin95Theme);
    Check(Dialog.Padding.Top = 8, 'hidden title keeps client padding');
    Dialog.ShowTitleBar:=True;
    Check(Dialog.Padding.Top = 30, 'show uses classic height');
    Dialog.TitleBarHeight:=32;
    GuiApplyTheme(Dialog, GuiWin11LightTheme);
    GuiApplyTheme(Dialog, GuiWin95Theme);
    Check((Dialog.TitleBarHeight = 32) AND (Dialog.Padding.Top = 40), 'explicit height survives theme switches');
  finally
    Context.Free;
  end;

  Bar:=TGuiTitleBar.Create;
  try
    Bar.ConfigureFrame(True, True, 0);
    Bar.ShowSearch:=True;
    Bar.Caption:='Report';
    GuiApplyTheme(Bar, GuiWin95Theme);
    Bar.Arrange(GuiRect(10, 4, 600, 46));
    R:=Bar.PartBounds(gtpClose);
    Check((R.Left = 589) AND (R.Top = 9) AND (R.Width = 16) AND (R.Height = 14) AND
      (Bar.PartAt(GuiPoint(589, 9)) = gtpClose), 'window caption button matches dialog geometry');
    Check((Bar.PartAt(GuiPoint(100, 8)) = gtpDrag) AND (Bar.PartAt(GuiPoint(100, 34)) = gtpClient) AND
      (Bar.Search.AbsoluteBounds.Top >= 25), 'separate title and toolbar hit regions');
    Bar.ConfigureFrame(True, False, 0);
    Bar.Arrange(GuiRect(0, 0, 140, 46));
    Check((Bar.PartBounds(gtpMaximize).Width = 0) AND (Bar.PartAt(GuiPoint(104, 8)) = gtpMinimize),
      'fixed window skips maximize without leaving a gap');
    Bar.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'caption clip balanced');
  finally
    Bar.Free;
  end;
end;

procedure Run;
var
  Theme, Loaded: TGuiTheme;
  Path: String;
  Canvas: TEdgeCanvas;
  Button: TGuiButton;
  Edit: TGuiEdit;
  R: TGuiRect;
begin
  Theme:=GuiWin95Theme;
  Check(Theme.ClassicEdges AND (Theme.Metrics.PanelCornerRadius = 0) AND (Theme.Metrics.ControlCornerRadius = 0), 'square classic geometry');
  Check((GuiColorToHex(Theme.PrimaryAccent) = '#000080FF') AND (GuiColorToHex(Theme.ControlBackground) = '#C0C0C0FF'), 'navy and silver');
  Check(NOT GuiDarkTheme.ClassicEdges AND NOT GuiReactorTheme.ClassicEdges AND NOT GuiStudioTheme.ClassicEdges AND
    NOT GuiWin11DarkTheme.ClassicEdges AND NOT GuiWin11LightTheme.ClassicEdges, 'existing presets keep their rendering');
  if FindCmdLineSwitch('export') then GuiSaveThemeToIni('Themes/Win95.gui-theme.ini', Theme);
  Path:=ChangeFileExt(ParamStr(0), '.test.ini');
  try
    GuiSaveThemeToIni(Path, Theme);
    Loaded:=GuiLoadThemeFromIni(Path, GuiStudioTheme);
    Check(Loaded.ClassicEdges AND (Loaded.Metrics.ItemHeight = Theme.Metrics.ItemHeight) AND
      (GuiColorToHex(Loaded.PrimaryAccent) = GuiColorToHex(Theme.PrimaryAccent)), 'classic INI round trip');
    GuiSaveThemeToIni(Path, GuiWin11DarkTheme);
    Check(NOT GuiLoadThemeFromIni(Path, Theme).ClassicEdges, 'modern INI clears classic edges');
  finally
    DeleteFile(Path);
  end;

  Canvas:=TEdgeCanvas.Create;
  Button:=TGuiButton.Create;
  Edit:=TGuiEdit.Create;
  try
    CheckChoices(Canvas);
    CheckScrolling(Canvas);
    CheckPopup(Canvas);
    CheckCaptions(Canvas);
    R:=GuiRect(0, 0, 80, 24);
    Button.Bounds:=R;
    Edit.Bounds:=R;
    GuiApplyTheme(Button, Theme);
    GuiApplyTheme(Edit, Theme);
    Button.Paint(Canvas);
    Check((Canvas.FTop.R = 255) AND (Canvas.FBottom.R = 0), 'raised button');
    Send(Button, gekMouseDown, 10, 10);
    Button.Paint(Canvas);
    Check((Canvas.FTop.R = 128) AND (Canvas.FBottom.R = 255), 'press reverses bevel');
    Send(Button, gekMouseMove, 90, 10);
    Button.Paint(Canvas);
    Check((Canvas.FTop.R = 255) AND (Canvas.FBottom.R = 0), 'dragging outside raises the bevel');
    Send(Button, gekMouseMove, 10, 10);
    Button.Paint(Canvas);
    Check((Canvas.FTop.R = 128) AND (Canvas.FBottom.R = 255), 'returning depresses the bevel again');
    Send(Button, gekMouseUp, 10, 10);
    Button.Paint(Canvas);
    Check((Canvas.FTop.R = 255) AND (Canvas.FBottom.R = 0), 'release raises the bevel');
    Canvas.FontName:='body';
    Edit.LoadText('Classic');
    Edit.SetSelection(0, 3);
    Edit.Paint(Canvas);
    Check(Edit.Style.Sunken AND (Canvas.FTop.R = 128) AND (Canvas.FBottom.R = 255), 'recessed edit');
    Canvas.FillCount:=0;
    GuiPaintFocusIndicator(Canvas, R, Button.Style);
    Check((Canvas.FillCount > 40) AND (Canvas.ClipDepth = 0), 'dotted focus and balanced clips');
    GuiApplyTheme(Edit, GuiWin11LightTheme);
    Check(NOT Edit.Style.ClassicEdges AND NOT Edit.Style.Sunken AND (Edit.SelectedText = 'Cla'), 'live switch preserves selection');
  finally
    Edit.Free;
    Button.Free;
    Canvas.Free;
  end;
end;

begin
  Run;
end.
