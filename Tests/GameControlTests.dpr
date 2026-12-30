program GameControlTests;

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
    procedure Click(Sender: TGuiControl);
  end;

procedure TProbe.Click(Sender: TGuiControl);
begin
  Inc(FCalls);
end;

procedure Check(OK: Boolean; const Msg: String);
begin
  if NOT OK then raise Exception.Create(Msg);
  WriteLn('PASS: ', Msg);
end;

procedure Run;
var
  C: TGuiContext;
  Grid: TGuiInventoryGrid;
  Carousel: TGuiCarousel;
  Choices: TGuiDialogueChoices;
  Stick: TGuiVirtualJoystick;
  Wheel: TGuiRadialMenu;
  Bind: TGuiHotkeyEdit;
  Probe: TProbe;
  Failed: Boolean;
  Input: TGuiEvent;

  procedure Send(Kind: TGuiEventKind; X, Y: Integer; Code: Integer = 0; Button: TGuiMouseButton = gmbLeft);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=Kind;
    E.Position:=GuiPoint(X, Y);
    E.Delta:=E.Position;
    E.IsTouch:=Kind IN [gekMouseDown, gekMouseMove, gekMouseUp];
    E.Button:=Button;
    E.KeyCode:=Code;
    C.ProcessEvent(E);
  end;

  procedure Pad(Code: Integer);
  begin
    Send(gekGamepadButtonDown, 0, 0, Code);
  end;

  procedure Click(X, Y: Integer);
  begin
    Send(gekMouseDown, X, Y);
    Send(gekMouseUp, X, Y);
  end;

begin
  C:=TGuiContext.Create;
  Probe:=TProbe.Create;
  try
    C.Resize(800, 600);
    Grid:=TGuiInventoryGrid.Create;
    C.Root.Add(Grid);
    Grid.Bounds:=GuiRect(0, 0, 300, 200);
    Grid.Columns:=3;
    Grid.SlotCount:=5;
    Grid.SetItem(0, 'Stone', 6, 9);
    Grid.SetItem(1, 'Stone', 5, 9);
    Grid.SetItem(2, 'Wood', 3);
    Grid.OnChange:=Probe.Click;
    Send(gekMouseDown, 50, 50);
    Send(gekMouseMove, 150, 50);
    Send(gekMouseUp, 150, 50);
    Check((Grid.Slots[0].Count = 2) AND (Grid.Slots[1].Count = 9) AND (Probe.FCalls = 1), 'Drag stacks with remainder');
    Check(NOT Grid.MoveItem(0, 1) AND (Grid.Slots[0].Count = 2), 'Full destination leaves source intact');
    Check(Grid.MoveItem(0, 2) AND (Grid.Slots[0].ID = 'Wood') AND (Grid.Slots[2].Count = 2), 'Swap unlike stacks');
    Check(Grid.MoveItem(1, 4) AND (Grid.Slots[1].Count = 0) AND (Grid.Slots[4].Count = 9), 'Move into empty slot');
    Failed:=False;
    try
      Grid.SlotCount:=4;
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (Grid.SlotCount = 5), 'Reject destructive resize');
    Send(gekMouseDown, 50, 50);
    Send(gekMouseUp, 250, 150);
    Check((Grid.SourceIndex = -1) AND (Grid.Slots[0].ID = 'Wood'), 'Incomplete row is not a drop target');
    Send(gekMouseDown, 50, 50);
    C.CancelInput;
    Check((Grid.SourceIndex = -1) AND (Grid.Slots[0].ID = 'Wood'), 'Cancel preserves inventory');
    C.SetFocus(Grid);
    Pad(0);
    Pad(14);
    Pad(0);
    Check((Grid.Slots[1].ID = 'Wood') AND (Grid.Slots[0].Count = 0), 'Gamepad pickup and drop');

    Wheel:=TGuiRadialMenu.Create;
    C.Root.Add(Wheel);
    Wheel.Bounds:=GuiRect(300, 0, 200, 200);
    Wheel.Items.Text:='North'#10'East'#10'South'#10'West';
    Wheel.OnClick:=Probe.Click;
    Probe.FCalls:=0;
    Click(400, 100);
    Check(Probe.FCalls = 0, 'Wheel hub cancels');
    Send(gekMouseDown, 400, 100);
    Send(gekMouseUp, 490, 100);
    Check((Wheel.SelectedText = 'East') AND (Probe.FCalls = 1), 'Sweep and release');
    Send(gekGamepadAxis, -22000, 0);
    Pad(0);
    Check((Wheel.SelectedText = 'West') AND (C.FocusedControl = Wheel) AND (Probe.FCalls = 2), 'Left stick aims and confirm activates');

    Carousel:=TGuiCarousel.Create;
    C.Root.Add(Carousel);
    Carousel.Bounds:=GuiRect(0, 210, 220, 40);
    Carousel.Items.Text:='Low'#10'Medium'#10'High';
    Click(10, 230);
    Check(Carousel.SelectedText = 'High', 'Previous wraps');
    Send(gekKeyDown, 0, 0, $4000004F);
    Check(Carousel.SelectedText = 'Low', 'Keyboard next wraps');
    Carousel.Items.Clear;
    Click(205, 230);
    Check(Carousel.SelectedIndex = -1, 'Empty carousel is inert');

    Choices:=TGuiDialogueChoices.Create;
    C.Root.Add(Choices);
    Choices.Bounds:=GuiRect(0, 260, 240, 150);
    Choices.Items.Text:='Trade'#10'Talk'#10'Leave';
    Choices.OnClick:=Probe.Click;
    Probe.FCalls:=0;
    C.SetFocus(Choices);
    Pad(12);
    Pad(0);
    Check((Choices.SelectedText = 'Talk') AND (Probe.FCalls = 1), 'Gamepad choice');
    Send(gekKeyDown, 0, 0, $40000051);
    Send(gekKeyDown, 0, 0, 13);
    Check((Choices.SelectedText = 'Leave') AND (Probe.FCalls = 2), 'Keyboard choice');
    Click(100, 280);
    Check((Choices.SelectedText = 'Trade') AND (Probe.FCalls = 3), 'Single activation per touch');

    Stick:=TGuiVirtualJoystick.Create;
    C.Root.Add(Stick);
    Stick.Bounds:=GuiRect(300, 220, 200, 200);
    Stick.OnChange:=Probe.Click;
    Probe.FCalls:=0;
    Send(gekMouseDown, 404, 320);
    Check(Stick.Axis.X = 0, 'Joystick dead zone');
    Send(gekMouseMove, 600, 320);
    Check(Stick.Axis.X = 1, 'Captured pointer clamps to unit circle');
    C.CancelInput;
    Check((Stick.Axis.X = 0) AND (Probe.FCalls = 2), 'Cancel sends neutral axis');
    Stick.DPad:=True;
    Send(gekMouseDown, 422, 240);
    Check((Stick.Axis.X = 0) AND (Stick.Axis.Y = -1), 'Directional pad snaps');
    Send(gekMouseUp, 422, 240);
    Check(Stick.Axis.Y = 0, 'Stick springs back');

    Bind:=TGuiHotkeyEdit.Create;
    C.Root.Add(Bind);
    Bind.Bounds:=GuiRect(0, 420, 220, 40);
    Click(50, 430);
    Check(NOT Bind.Capturing, 'Keyboard-only default');
    Bind.AllowDeviceButtons:=True;
    Click(50, 430);
    Check(Bind.Capturing, 'Click arms next binding');
    Send(gekMouseDown, 400, 100, 0, gmbRight);
    Send(gekMouseUp, 400, 100, 0, gmbRight);
    Check((Bind.BindingDevice = gbdMouse) AND (Bind.DeviceButton = Ord(gmbRight)) AND
      (C.FocusedControl = Bind), 'Rebind mouse over another control');
    Input:=Default(TGuiEvent);
    Input.Kind:=gekMouseDown;
    Input.Button:=gmbRight;
    Check(Bind.MatchesInput(Input), 'Bound mouse press matches');
    Pad(0);
    Pad(12);
    Check(NOT Bind.MatchesInput(Input), 'Previous mouse binding removed');
    Input.Kind:=gekGamepadButtonDown;
    Input.KeyCode:=12;
    Check(Bind.MatchesInput(Input), 'Bound gamepad press matches');
    Check((Bind.BindingDevice = gbdGamepad) AND (Bind.DeviceButton = 12), 'Gamepad capture precedes navigation');
    Pad(0);
    Send(gekKeyDown, 0, 0, 27);
    Check(NOT Bind.Capturing AND (Bind.DeviceButton = 12), 'Escape preserves previous binding');
    Send(gekKeyDown, 0, 0, Ord('X'));
    Check((Bind.BindingDevice = gbdKeyboard) AND (Bind.ShortcutText = 'X'), 'Keyboard replaces device');
    Input.Kind:=gekKeyDown;
    Input.KeyCode:=Ord('X');
    Check(Bind.MatchesInput(Input), 'Bound key matches');
    Input.KeyRepeat:=True;
    Check(NOT Bind.MatchesInput(Input), 'Held key repeat ignored');
    Click(210, 438);
    Check(Bind.ShortcutText = '', 'Clear binding');
  finally
    C.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
