program ActionTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI;

type
  TProbe = class
    FCalls: Integer;
    FLast: TObject;
    procedure Execute(Sender: TObject);
  end;

procedure TProbe.Execute(Sender: TObject);
begin
  Inc(FCalls);
  FLast:=Sender;
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  Context: TGuiContext;
  Panel, Dialog: TGuiPanel;
  Button: TGuiButton;
  Edit: TGuiEdit;
  Tool: TGuiToolButton;
  Bar: TGuiMenuBar;
  Item: TGuiMenuItem;
  Palette: TGuiCommandPalette;
  Probe: TProbe;
  Grid, Local, Global: TGuiAction;
  Count: Integer;

  procedure Key(AKey: Integer; AModifiers: TGuiEventModifiers = []; ARepeat: Boolean = False);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=AKey;
    Event.Modifiers:=AModifiers;
    Event.KeyRepeat:=ARepeat;
    Context.ProcessEvent(Event);
  end;

  procedure Mouse(AKind: TGuiEventKind; X, Y: Single);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=gmbLeft;
    Event.Position:=GuiPoint(X, Y);
    Context.ProcessEvent(Event);
  end;

begin
  Context:=TGuiContext.Create;
  Probe:=TProbe.Create;
  Grid:=TGuiAction.Create('grid', 'Grid', Probe.Execute);
  Local:=TGuiAction.Create('workspace', 'Workspace', Probe.Execute);
  Global:=TGuiAction.Create('global', 'Global', Probe.Execute);
  try
    Context.Resize(800, 600);
    Panel:=TGuiPanel.Create;
    Context.Root.Add(Panel);
    Panel.Bounds:=GuiRect(0, 0, 440, 500);
    Button:=TGuiButton.Create;
    Panel.Add(Button);
    Button.Bounds:=GuiRect(30, 70, 180, 36);
    Tool:=TGuiToolButton.Create;
    Panel.Add(Tool);
    Tool.Bounds:=GuiRect(230, 70, 36, 36);
    Edit:=TGuiEdit.Create;
    Panel.Add(Edit);
    Edit.Bounds:=GuiRect(30, 130, 180, 34);
    Bar:=TGuiMenuBar.Create;
    Panel.Add(Bar);
    Bar.Bounds:=GuiRect(0, 0, 400, 30);
    Item:=Bar.AddMenu('&Layer').Add('Grid');
    Item.ShortcutKey:=Ord('s');
    Item.ShortcutModifiers:=[gemMeta];
    if gemPrimary = gemMeta then
      Check(Item.ShortcutCaption = 'Cmd+S', 'Command shortcut caption')
    else Check(Item.ShortcutCaption = 'Meta+S', 'Meta shortcut caption');
    Check(Item.ShortcutCaption = TGuiHotkeyEdit.FormatShortcut(Ord('s'), [gemMeta]), 'menu and hotkey capture use the same modifiers');
    Item.ShortcutKey:=0;
    Item.ShortcutModifiers:=[];
    Palette:=TGuiCommandPalette.Create;
    Panel.Add(Palette);
    Palette.Bounds:=GuiRect(20, 200, 320, 240);
    Grid.AutoCheck:=True;
    Grid.SetShortcut(Ord('G'), [gemCtrl]);
    Button.Action:=Grid;
    Tool.Action:=Grid;
    Item.Action:=Grid;
    Palette.AddAction(Grid, 'view');
    Context.Shortcuts.RegisterAction(Grid);
    Context.UpdateLayout;
    Grid.Caption:='Show grid';
    Grid.Icon:=GuiColorDrawable(GuiColor(12, 45, 99));
    Check((Button.Caption = Grid.Caption) AND (Item.Caption = Grid.Caption) AND (Item.ShortcutText = Grid.ShortcutText) AND
      (Pos(Grid.Caption, Tool.Hint) = 1) AND (Tool.Caption = '') AND (Button.Icon.Kind = Grid.Icon.Kind) AND
      (Item.Icon.Kind = Grid.Icon.Kind) AND (Palette.Actions[0] = Grid), 'Action presentation reaches four consumers');
    Button.PerformClick;
    Check(Grid.Checked AND Item.Checked AND Tool.Down AND (Probe.FCalls = 1), 'Button toggles shared state once');
    Tool.PerformClick;
    Check(NOT Grid.Checked AND NOT Item.Checked AND (Probe.FCalls = 2), 'Toolbar executes the same action');
    Check(Palette.ExecuteSelected AND Grid.Checked AND (Probe.FCalls = 3), 'Palette dispatches action');
    Context.SetFocus(Button);
    Key(Ord('l'), [gemAlt]);
    Check(Bar.PopupOpen, 'Menu opened by mnemonic');
    Key(Ord('g'), [gemCtrl]);
    Check(Probe.FCalls = 3, 'Popup shields application shortcuts');
    Key(13);
    Check(NOT Bar.PopupOpen AND (Probe.FCalls = 4) AND NOT Grid.Checked, 'Menu invokes the same action and closes');
    Key(Ord('g'), [gemCtrl]);
    Key(Ord('G'), [gemCtrl], True);
    Check((Probe.FCalls = 5) AND Grid.Checked, 'Shortcut normalizes case and ignores key repeat');
    Grid.AllowRepeat:=True;
    Key(Ord('g'), [gemCtrl], True);
    Check(Probe.FCalls = 6, 'Action opts into key repeat');
    Grid.Enabled:=False;
    Button.PerformClick;
    Key(Ord('g'), [gemCtrl]);
    Check(NOT Palette.ExecuteSelected AND NOT Item.Enabled AND NOT Tool.Enabled AND NOT Button.Enabled AND
      (Probe.FCalls = 6), 'Disabled action blocks every entry point');
    FreeAndNil(Grid);
    Check((Palette.Actions[0] = nil) AND (Item.Action = nil) AND (Tool.Action = nil) AND (Button.Action = nil),
      'Destroying an action safely disconnects all consumers');
    Global.SetShortcut(Ord('g'), [gemCtrl]);
    Local.SetShortcut(Ord('G'), [gemCtrl]);
    Context.Shortcuts.RegisterAction(Local, Panel);
    Context.Shortcuts.RegisterAction(Global);
    Context.SetFocus(Edit);
    Key(Ord('g'), [gemCtrl]);
    Check(Probe.FLast = Local, 'Focused workspace wins over application');
    Local.Enabled:=False;
    Key(Ord('g'), [gemCtrl]);
    Check(Probe.FLast = Global, 'Disabled workspace shortcut falls through');
    Global.SetShortcut(Ord('s'), [gemPrimary]);
    Count:=Probe.FCalls;
    Key(Ord('s'), [gemCtrl, gemMeta] - [gemPrimary]);
    Check(Probe.FCalls = Count, 'Control and Meta are distinct keys');
    Key(Ord('s'), [gemPrimary]);
    Check((Probe.FCalls = Count + 1) AND (Probe.FLast = Global) AND
      (Global.ShortcutText = TGuiHotkeyEdit.FormatShortcut(Ord('s'), [gemPrimary])), 'primary shortcut works while editing');
    Global.SetShortcut(Ord('a'), [gemPrimary]);
    Edit.Text:='select me';
    Count:=Probe.FCalls;
    Key(Ord('a'), [gemPrimary]);
    Check(Edit.SelectedText = 'select me', 'editor owns the primary Select All shortcut');
    Global.SetShortcut(Ord('g'), []);
    Key(Ord('g'));
    Check((Probe.FCalls = Count) AND Context.WantsKeyboard AND Context.WantsTextInput, 'Text editor owns editing keys and typing');
    Global.SetShortcut(Ord('g'), [gemCtrl]);
    Dialog:=TGuiPanel.Create;
    Context.ShowModal(Dialog);
    Key(Ord('g'), [gemCtrl]);
    Check((Probe.FCalls = Count) AND Context.WantsKeyboard AND Context.WantsMouse AND NOT Context.WantsTextInput,
      'Modal blocks application actions and takes input');
    Local.Enabled:=True;
    Context.Shortcuts.RegisterAction(Local, Dialog);
    Key(Ord('g'), [gemCtrl]);
    Check((Probe.FCalls = Count + 1) AND (Probe.FLast = Local), 'Modal-scoped shortcut remains available');
    Context.CloseModal(Dialog);
    Dialog.Free;
    Context.CancelInput;
    Check(NOT Context.WantsMouse AND NOT Context.WantsKeyboard AND NOT Context.WantsTextInput, 'Focus loss clears capture queries');
    Button.Enabled:=True;
    Mouse(gekMouseDown, 90, 83);
    Mouse(gekMouseMove, 750, 520);
    Check(Context.WantsMouse AND (Context.CapturedControl = Button), 'Drag outside keeps pointer capture');
    Mouse(gekMouseUp, 750, 520);
    Check(NOT Context.WantsMouse, 'Up over the background releases pointer capture');
    Context.CancelInput;
    Context.Shortcuts.RegisterAction(Local, Context.Root);
    Key(Ord('g'), [gemCtrl]);
    Check(Probe.FLast = Local, 'Root scope resolves with no focused child');
    Context.Shortcuts.UnregisterAction(Local, Context.Root);
    Panel.Free;
    Key(Ord('g'), [gemCtrl]);
    Check(Probe.FLast = Global, 'Deleted shortcut scopes are never promoted to global actions');
  finally
    Grid.Free;
    Global.Free;
    Local.Free;
    Context.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
