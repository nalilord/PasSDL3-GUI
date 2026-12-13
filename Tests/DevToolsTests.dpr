program DevToolsTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Actions, PasSDL3.GUI.DevTools, PasSDL3.GUI.DevTools.Theme, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files;

type
  TSwallow = class(TGuiButton)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TSwallow.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = Ord('s')) then AEvent.Handled:=True
  else inherited;
end;

procedure Check(AOK: Boolean; const AText: String);
begin
  if NOT AOK then raise Exception.Create(AText);
  WriteLn('PASS: ', AText);
end;

procedure TestInspector;
var
  C, Peer: TGuiContext;
  Panel, Modal: TGuiPanel;
  Combo: TGuiComboBox;
  LabelControl: TGuiLabel;
  Button: TSwallow;
  Field: TGuiEdit;
  Inspector: TGuiDevTools;
  Info: TGuiInspection;
  Lines: TStringList;
  Event: TGuiEvent;
  Action: TGuiAction;
  I: Integer;

  procedure Send(AKind: TGuiEventKind);
  begin
    Event.Handled:=False;
    Event.Kind:=AKind;
    C.ProcessEvent(Event);
  end;

begin
  C:=TGuiContext.Create;
  Peer:=TGuiContext.Create;
  Lines:=TStringList.Create;
  Action:=TGuiAction.Create('undo', 'Undo');
  Inspector:=nil;
  try
    C.Resize(640, 480);
    Peer.Resize(300, 240);
    Peer.OwnerContext:=C;
    Check(NOT Assigned(C.Observer) AND NOT Assigned(Peer.Observer), 'Ordinary contexts start without diagnostics');
    Inspector:=TGuiDevTools.Create(C);
    Check((Peer.Observer = Inspector) AND (C.PeerCount = 1), 'Existing desktop context inherits the observer');
    Panel:=TGuiPanel.Create;
    C.Root.Add(Panel);
    Panel.Bounds:=GuiRect(20, 50, 180, 90);
    Panel.ClipChildren:=True;
    LabelControl:=TGuiLabel.Create;
    Panel.Add(LabelControl);
    LabelControl.Name:='Truncated';
    LabelControl.Caption:='Private caption';
    LabelControl.Bounds:=GuiRect(120, 10, 160, 24);
    LabelControl.Padding:=GuiBox(2);
    LabelControl.Margin:=GuiBox(4);
    LabelControl.FontName:='mono';
    Button:=TSwallow.Create;
    Panel.Add(Button);
    Button.Bounds:=GuiRect(14, 44, 120, 28);
    Field:=TGuiEdit.Create;
    C.Root.Add(Field);
    Field.Bounds:=GuiRect(228, 50, 135, 32);
    Field.PasswordChar:='*';
    Event:=Default(TGuiEvent);
    Event.Position:=GuiPoint(158, 66);
    Event.Button:=gmbLeft;
    Inspector.Picking:=True;
    Send(gekMouseDown);
    Check(Event.Handled AND (Inspector.Selected = LabelControl) AND NOT Assigned(C.CapturedControl), 'Picking consumes the press before activation');
    Send(gekMouseUp);
    Check(Event.Handled AND NOT Inspector.Picking AND NOT Assigned(C.FocusedControl), 'Picker consumes release without stealing focus');
    Check(Inspector.Inspect.HitBounds.Width = 0, 'Default labels can be visually picked despite ignoring input');
    LabelControl.Enabled:=True;
    Info:=Inspector.Inspect;
    Check(Info.Clipped AND (Info.LocalBounds.Left = 120) AND (Info.AbsoluteBounds.Left = 140) AND
      (Info.Painted.Width = 60) AND (Info.HitBounds.Width = 60), 'Inspector identifies a clipped label in local and host coordinates');
    Check((Info.Content.Width = 156) AND (Info.Outer.Width = 168), 'Padding and margins are separate boxes');
    Inspector.Describe(Lines);
    Check((Pos('gtrLabel', Lines.Text) > 0) AND (Pos('mono', Lines.Text) > 0) AND (Pos('[clipped]', Lines.Text) > 0) AND
      (Pos(LabelControl.Caption, Lines.Text) = 0), 'Resolved style and clipping are visible without copying caption text');
    Inspector.RefreshTree(Panel);
    LabelControl.Enabled:=False;
    Check((Inspector.Tree.Count = 3) AND Inspector.Choose(1) AND (Inspector.Inspect.HitBounds.Width = 0),
      'Hierarchy can select a disabled leaf with no hit region');
    LabelControl.Free;
    Check(NOT Assigned(Inspector.Selected) AND NOT Inspector.Choose(1), 'Stale tree entry and selection clear on destruction');
    Check(Inspector.Choose(2) AND (Inspector.Selected = Button), 'A surviving row still selects its original control');
    Inspector.Picking:=True;
    Event.KeyCode:=27;
    Send(gekKeyDown);
    Check(NOT Inspector.Picking AND Event.Handled AND (Inspector.Selected = Button), 'Escape disarms picking');
    Event.Position:=GuiPoint(50, 104);
    Send(gekMouseDown);
    Inspector.DescribeFocus(Lines);
    Check((Pos('Capture   TSwallow', Lines.Text) > 0) AND (Pos('Focus   TSwallow', Lines.Text) > 0) AND
      (Pos('Pressed   TSwallow', Lines.Text) > 0) AND (Pos('Hover   TSwallow', Lines.Text) > 0), 'Input state reports live focus, press, hover and capture');
    Send(gekMouseUp);
    Inspector.Events.Clear;
    Inspector.EventFilter:=[gekKeyDown];
    Inspector.HandledOnly:=True;
    Event.KeyCode:=Ord('s');
    Event.Modifiers:=[gemCtrl];
    Send(gekKeyDown);
    Check((Inspector.Events.Count = 1) AND (Pos('Ctrl+S', Inspector.Events.Text) > 0) AND (Pos('TSwallow  handled', Inspector.Events.Text) > 0),
      'The trace identifies the control swallowing a shortcut');
    Action.SetShortcut(Ord('z'), [gemCtrl]);
    C.Shortcuts.RegisterAction(Action);
    Event.KeyCode:=Ord('z');
    Send(gekKeyDown);
    Check((Inspector.Events.Count = 2) AND (Pos('grsShortcut', Inspector.Events.Text) > 0), 'A routed command has a distinct trace stage');
    Inspector.HandledOnly:=False;
    Inspector.EventFilter:=[gekKeyDown, gekTextInput, gekTextEditing];
    Inspector.TargetFilter:='edit';
    Inspector.Events.Clear;
    C.SetFocus(Field);
    Event.Modifiers:=[];
    Event.KeyCode:=Ord('p');
    Event.Text:='privatePassword';
    Send(gekKeyDown);
    Send(gekTextEditing);
    Send(gekTextInput);
    Check((Inspector.Events.Count = 3) AND (Pos('private', Inspector.Events.Text) = 0) AND (Pos('Ctrl+', Inspector.Events.Text) = 0),
      'Password, composition and printable keys stay out of event logs');
    for I:=1 to 300 do Send(gekKeyDown);
    Check(Inspector.Events.Count = 256, 'Event monitor is bounded');
    Modal:=TGuiPanel.Create;
    Modal.Bounds:=GuiRect(300, 240, 240, 180);
    Modal.Name:='Options';
    Combo:=TGuiComboBox.Create;
    Modal.Add(Combo);
    Combo.Bounds:=GuiRect(12, 12, 160, 30);
    Combo.Items.Add('First');
    C.ShowModal(Modal);
    C.UpdateLayout;
    Combo.DroppedDown:=True;
    Inspector.DescribeFocus(Lines);
    Check((Pos('Modal   TGuiPanel  Options', Lines.Text) > 0) AND (Pos('Popup   TGuiComboBox', Lines.Text) > 0),
      'Focus report identifies the modal and open popup');
    Check(Inspector.Inspect.HitBounds.Width = 0, 'Modal excludes controls behind it from the hit region');
    Check(Inspector.Pick(C, GuiPoint(324, 260)) = Combo, 'Picker respects the modal popup owner');
    C.CloseModal(Modal);
    Modal.Free;
    Panel.Remove(Button);
    Peer.Root.Add(Button);
    Check(Inspector.Pick(Peer, GuiPoint(30, 50)) = Button, 'Point picking works in desktop coordinates');
    Inspector.RefreshTree;
    Check(Pos('Desktop 1', Inspector.Tree.Text) > 0, 'Hierarchy includes desktop layers');
    FreeAndNil(Peer);
    Check((C.PeerCount = 0) AND NOT Assigned(Inspector.Selected), 'Closing the peer drops the selection and context entry');
    Inspector.Select(Field);
    FreeAndNil(C);
    Check(NOT Assigned(Inspector.Owner) AND NOT Assigned(Inspector.Selected), 'Observer survives host shutdown without a dangling owner');
  finally
    Inspector.Free;
    Action.Free;
    Lines.Free;
    Peer.Free;
    C.Free;
  end;
end;

procedure TestThemeDesign;
var
  ID: TGUID;
  Name: String;
  Original, Updated: TGuiTheme;
  Metrics: TGuiThemeMetrics;
  Designer: TGuiThemeDesigner;
  Preview: TGuiPanel;
  LabelControl: TGuiLabel;
  Button: TGuiButton;
begin
  CreateGUID(ID);
  Name:=ExtractFilePath(ParamStr(0)) + 'theme-' + GUIDToString(ID) + '.ini';
  Preview:=TGuiPanel.Create;
  Original:=GuiStudioTheme;
  LabelControl:=TGuiLabel.Create;
  Preview.Add(LabelControl);
  Button:=TGuiButton.Create;
  Preview.Add(Button);
  Designer:=TGuiThemeDesigner.Create(Preview, Original);
  try
    Updated:=Designer.Current;
    Updated.Text:=GuiColor(115, 214, 196);
    Designer.Edit(Updated, 'Text');
    Check(GuiColorToHex(LabelControl.TextColor) = '#73D6C4FF', 'Live theme edit changes the resolved label colour');
    Metrics:=Updated.Metrics;
    Metrics.ButtonPadding:=GuiBox(6.5);
    Updated.Metrics:=Metrics;
    Designer.Edit(Updated, 'Padding');
    Check(Button.Padding.Left = 6.5, 'Live metric edits update the preview tree');
    Designer.History.Undo;
    Check((Button.Padding.Left = Original.Metrics.ButtonPadding.Left) AND (LabelControl.TextColor.R = 115),
      'Undo reverts only the last edit');
    Designer.History.Redo;
    Designer.Comparing:=True;
    Check((Button.Padding.Left = Original.Metrics.ButtonPadding.Left) AND (LabelControl.TextColor.R = Original.Text.R),
      'Compare shows original without changing draft');
    Designer.Save(Name);
    Designer.Edit(GuiReactorTheme);
    Designer.Load(Name);
    Check((Button.Padding.Left = 6.5) AND (LabelControl.TextColor.R = 115) AND NOT Designer.Comparing,
      'Export during compare and import restore the edited theme and fractional metrics');
    Designer.Revert;
    Check(LabelControl.TextColor.R = Original.Text.R, 'Revert restores the original preset');
    FreeAndNil(Preview);
    Designer.History.Undo;
    Check(NOT Assigned(Designer.Preview) AND (Designer.Current.Text.R = 115), 'Undo after preview destruction updates the draft safely');
  finally
    Designer.Free;
    Preview.Free;
    if FileExists(Name) then DeleteFile(Name);
  end;
end;

begin
  TestInspector;
  TestThemeDesign;
end.
