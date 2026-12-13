program RibbonTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, IniFiles, PasSDL3.GUI, PasSDL3.GUI.Controls.Ribbon, PasSDL3.GUI.Theme, DataTestCanvas;

type
  TRibbonCanvas = class(TDataTestCanvas)
    function MeasureText(const AText: String): TGuiSize; override;
  end;

  TProbe = class
    FCalls: Integer;
    procedure Execute(Sender: TObject);
  end;

function TRibbonCanvas.MeasureText(const AText: String): TGuiSize;
begin
  Result:=GuiSize(Length(AText) * 8, 16);
end;

procedure TProbe.Execute(Sender: TObject);
begin
  Inc(FCalls);
end;

procedure Check(AOK: Boolean; const AText: String);
begin
  if NOT AOK then raise Exception.Create(AText);
  WriteLn('PASS: ', AText);
end;

procedure Run;
var
  Context: TGuiContext;
  Canvas: TDataTestCanvas;
  Ribbon: TGuiRibbon;
  Home, Picture: TGuiRibbonTab;
  Clipboard, Font, Styles, G: TGuiRibbonGroup;
  Edit, Document: TGuiEdit;
  Button, Quick: TGuiToolButton;
  Action: TGuiAction;
  Probe: TProbe;
  Ini: TMemIniFile;
  Composition: TGuiEvent;
  Pins: TGuiIconToolBar;
  I: Integer;
  Menu: TGuiPopupMenu;
  Gallery: TGuiSegmentedButton;
  procedure Key(Code: Integer; Mods: TGuiEventModifiers = []);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=Code;
    Event.Modifiers:=Mods;
    Context.ProcessEvent(Event);
  end;
  procedure Click(const R: TGuiRect);
  var
    E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Context.ProcessEvent(E);
    E.Kind:=gekMouseUp;
    Context.ProcessEvent(E);
  end;
  procedure Show(AWidth: Integer);
  begin
    Context.Resize(AWidth, 540);
    Context.Paint(Canvas);
    if Canvas.ClipDepth <> 0 then raise Exception.Create('Unbalanced clip stack');
  end;
begin
  Context:=TGuiContext.Create;
  Canvas:=TRibbonCanvas.Create;
  Probe:=TProbe.Create;
  Action:=TGuiAction.Create('save', 'Save', Probe.Execute);
  try
    Check((Canvas.FitCaption('Very long caption', 56) = 'Very...') AND (Canvas.FitCaption('Long', 19) = ''), 'fit long captions');
    Action.AutoCheck:=True;
    Action.SetShortcut(Ord('s'), [gemCtrl]);
    Context.Shortcuts.RegisterAction(Action);
    Ribbon:=TGuiRibbon.Create;
    Context.Root.Add(Ribbon);
    Home:=Ribbon.AddTab('Home');
    Ribbon.AddTab('Layout');
    Picture:=Ribbon.AddTab('Picture', 'P', True);
    Document:=TGuiEdit.Create;
    Context.Root.Add(Document);
    Document.Bounds:=GuiRect(5, 400, 180, 34);
    Menu:=TGuiPopupMenu.Create;
    Context.Root.Add(Menu);
    Menu.Menu.Add('Save').Action:=Action;
    Clipboard:=Home.AddGroup('Clipboard');
    Button:=Clipboard.AddSplitButton(Action, gtgSave, Menu);
    Quick:=Ribbon.Commands.AddTool('Save', gtgSave);
    Quick.Action:=Action;
    Font:=Home.AddGroup('Font', 2);
    Edit:=TGuiEdit.Create;
    Font.AddControl(Edit, 155);
    Styles:=Home.AddGroup('Styles', 3);
    Gallery:=Styles.AddGallery(['Normal', 'Title', 'Quote']);
    for I:=1 to 5 do
    begin
      G:=Home.AddGroup('Group ' + IntToStr(I), 3 + I);
      G.AddButton(Action, gtgSave);
    end;
    GuiApplyTheme(Context.Root, GuiWin11LightTheme);
    Show(1500);
    Check((Ribbon.ActiveTab = Home) AND NOT Picture.Visible AND (Styles.Presentation = ggpFull), 'wide layout');
    Show(890);
    Check((Styles.Presentation = ggpNarrow) AND (Clipboard.Presentation = ggpFull), 'gallery narrows before large commands');
    Show(1500);
    Context.SetFocus(Document);
    Click(Button.AbsoluteBounds);
    Check((Probe.FCalls = 1) AND Quick.Down AND Menu.Menu[0].Checked, 'one invocation updates all shared commands');
    Click(GuiRect(Button.AbsoluteBounds.Left, Button.AbsoluteBounds.Top + 48, Button.AbsoluteBounds.Width, 20));
    Check(Menu.PopupOpen AND (Probe.FCalls = 1), 'large split caption opens menu without executing action');
    Key(27);
    Click(Quick.AbsoluteBounds);
    Check((Probe.FCalls = 2) AND NOT Button.Down, 'right command updates ribbon');
    Key(Ord('s'), [gemCtrl]);
    Check((Probe.FCalls = 3) AND Button.Down, 'shortcut dispatch once');
    Action.Enabled:=False;
    Check(NOT Button.Enabled AND NOT Quick.Enabled AND NOT Menu.Menu[0].Enabled, 'disabled state propagated');
    Action.Enabled:=True;
    Gallery.SelectedIndex:=2;
    Context.SetFocus(Edit);
    Edit.InsertText('partial');
    Show(258);
    Check((Ribbon.OverflowRect.Width > 0) AND (Ribbon.OpenedGroup = Font) AND Edit.Focused, 'focused editor follows collapse into flyout');
    Show(1500);
    Check((Edit.Text = 'partial') AND Edit.Focused AND (Gallery.SelectedIndex = 2) AND
      (Ribbon.OpenedGroup = nil), 'widening preserves input and gallery');
    Context.SetFocus(Document);
    Show(300);
    Click(Ribbon.OverflowRect);
    Key($40000051);
    Key(13);
    Check(Assigned(Ribbon.OpenedGroup), 'open an overflow group from the keyboard');
    Ribbon.Dismiss;
    Show(1500);
    Ribbon.Mode:=grmSingleRow;
    Show(1500);
    Check((Ribbon.Bounds.Height = Ribbon.PreferredHeight) AND (Button.Bounds.Height = 32), 'single row');
    Ribbon.Mode:=grmTabsOnly;
    Show(1500);
    Context.SetFocus(Document);
    Key($400000E2, [gemAlt]);
    Check(Ribbon.KeyTipsVisible AND Ribbon.Focused, 'Alt enters key tips');
    Key(Ord('h'));
    Show(1500);
    Check(Ribbon.PopupOpen, 'show temporary panel');
    Key(Ord('1'));
    Check(Button.Focused, 'numeric group hint focuses first button');
    Key(13);
    Check((Probe.FCalls = 4) AND NOT Ribbon.PopupOpen AND Document.Focused, 'command restores focus and dismisses panel');
    Key($40000043);
    Key($4000004F);
    Check(Ribbon.ActiveTab = Ribbon.Tabs[1], 'F10 and right arrow switch tab');
    Key($40000050);
    Key(Ord('h'));
    Show(1500);
    Key(Ord('1'));
    Key(9);
    Check(Edit.Focused, 'Tab enters embedded edit');
    Composition:=Default(TGuiEvent);
    Composition.Kind:=gekTextEditing;
    Composition.Text:='draft';
    Context.ProcessEvent(Composition);
    Check(Edit.CompositionText = 'draft', 'pending text composition in embedded editor');
    Key(27);
    Check(Ribbon.PopupOpen AND Edit.Focused AND (Edit.CompositionText = ''), 'first Escape only cancels composition');
    Key(27);
    Check(NOT Ribbon.PopupOpen AND Document.Focused AND (Edit.Text = 'partial'), 'Escape restores focus with unfinished text intact');
    Picture.AddGroup('Image').AddButton(Action, gtgSave);
    Picture.Visible:=True;
    Context.SetFocus(Document);
    Key($400000E2, [gemAlt]);
    Key(Ord('p'));
    Key(Ord('1'));
    Check(Ribbon.PopupOpen AND (Ribbon.ActiveTab = Picture), 'contextual group active');
    Picture.Visible:=False;
    Check(NOT Ribbon.PopupOpen AND Document.Focused, 'hiding contextual popup returns document focus');
    Check(Ribbon.ActiveTab = Home, 'contextual tab restores previous');
    Ribbon.RemoveTab(Picture);
    Pins:=TGuiIconToolBar.Create;
    Ini:=TMemIniFile.Create('');
    try
      Pins.AddTool('Save', gtgSave).Action:=Action;
      I:=Pins.ChildCount;
      Ribbon.SaveLayout(Ini, 'UI', Pins);
      Ini.WriteInteger('UI', 'Count', 3);
      Ini.WriteString('UI', 'Pin1', 'retired');
      Ini.WriteString('UI', 'Pin2', 'save');
      Ribbon.Mode:=grmExpanded;
      Ribbon.RestoreLayout(Ini, 'UI', Pins, [Action]);
      Check((Ribbon.Mode = grmTabsOnly) AND (Pins.ChildCount = I), 'restore skips missing and duplicate pins');
      Ini.WriteInteger('UI', 'Mode', -30);
      Ribbon.RestoreLayout(Ini, 'UI', Pins, []);
      Check((Pins.ChildCount = I - 1) AND (Ribbon.Mode = grmTabsOnly), 'invalid mode ignored and unavailable pins dropped');
    finally
      Ini.Free;
      Pins.Free;
    end;
    Ribbon.Mode:=grmSingleRow;
    Show(300);
    Ribbon.OpenGroup(Styles);
    Show(300);
    Check(Assigned(Ribbon.OpenedGroup) AND (Styles.Presentation >= ggpCollapsed), 'single-row group holds its flyout');
    Ribbon.Dismiss;
    Show(1500);
    Check((Styles.Presentation = ggpSmall) AND NOT Ribbon.PopupOpen, 'expanding restores single row');
    I:=Home.GroupCount;
    G.Free;
    Check(Home.GroupCount = I - 1, 'direct group disposal unregisters it');
    FreeAndNil(Action);
    Show(500);
    Check(NOT Quick.Enabled AND NOT Button.Enabled, 'action destruction disconnects both surfaces');
  finally
    Context.Free;
    Canvas.Free;
    Action.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
