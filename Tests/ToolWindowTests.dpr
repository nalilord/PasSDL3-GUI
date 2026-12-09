program ToolWindowTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  SysUtils,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Context,
  PasSDL3.GUI.Controls;

type
  TClicks = class
    FCount: Integer;
    FLast: TGuiControl;
    procedure Click(Sender: TGuiControl);
  end;

procedure TClicks.Click(Sender: TGuiControl);
begin
  Inc(FCount);
  FLast:=Sender;
end;

procedure Check(Condition: Boolean; const Msg: String);
begin
  if NOT Condition then raise Exception.Create(Msg);
end;

procedure Run;
var
  Ctx: TGuiContext;
  Host: TGuiPanel;
  Client: TGuiPanel;
  Window: TGuiToolWindow;
  Bar: TGuiIconToolBar;
  MoveTool, CropTool, DisabledTool: TGuiToolButton;
  More: TGuiControl;
  Menu: TGuiPopupMenu;
  Clicks: TClicks;
  R, Original: TGuiRect;
  I: Integer;

  procedure PointerEvent(Kind: TGuiEventKind; X, Y: Single);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=Kind;
    Event.Button:=gmbLeft;
    Event.Position:=GuiPoint(X, Y);
    Ctx.ProcessEvent(Event);
    Ctx.UpdateLayout;
  end;

  procedure Key(Code: Integer);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=Code;
    Ctx.ProcessEvent(Event);
    Ctx.UpdateLayout;
  end;

  procedure ClickAt(X, Y: Single);
  begin
    PointerEvent(gekMouseDown, X, Y);
    PointerEvent(gekMouseUp, X, Y);
  end;

  procedure StartDrag;
  begin
    R:=Window.AbsoluteBounds;
    PointerEvent(gekMouseDown, R.Left + 5, R.Top + 8);
    Check(Ctx.CapturedControl = Window, 'Capture dock grip or floating title');
  end;

begin
  Ctx:=TGuiContext.Create;
  Clicks:=TClicks.Create;
  try
    Ctx.Resize(500, 300);
    Host:=TGuiPanel.Create;
    Host.Bounds:=GuiRect(20, 20, 320, 220);
    Ctx.Root.Add(Host);
    Window:=TGuiToolWindow.Create;
    Window.FloatingSize:=GuiSize(150, 60);
    Host.Add(Window);
    Client:=TGuiPanel.Create;
    Client.Align:=gaClient;
    Host.Add(Client);
    Bar:=TGuiIconToolBar.Create;
    Bar.Align:=gaClient;
    Window.ClientPanel.Add(Bar);
    MoveTool:=Bar.AddTool('Move', gtgMove, 1);
    MoveTool.Down:=True;
    CropTool:=Bar.AddTool('Crop', gtgCrop, 1);
    CropTool.OnClick:=Clicks.Click;
    DisabledTool:=Bar.AddTool('Grid', gtgGrid);
    DisabledTool.Enabled:=False;
    Ctx.UpdateLayout;
    Check(CropTool.Visible AND (CropTool.Hint = 'Crop'), 'Wide toolbar with tooltips');
    R:=CropTool.AbsoluteBounds;
    ClickAt(R.Left + 10, R.Top + 10);
    Check(CropTool.Down AND NOT MoveTool.Down AND (Clicks.FCount = 1), 'Direct click selects crop');
    MoveTool.Down:=True;

    Host.Bounds:=GuiRect(20, 20, 82, 220);
    Ctx.UpdateLayout;
    Check(MoveTool.Visible AND CropTool.Overflowed AND NOT CropTool.Visible, 'Reserve the last slot for overflow');
    More:=nil;
    for I:=0 to Bar.ChildCount - 1 do
      if Bar.Children[I].Hint = 'More tools' then More:=Bar.Children[I];
    Check(Assigned(More) AND More.Visible, 'More button visible');
    R:=More.AbsoluteBounds;
    ClickAt(R.Left + 5, R.Top + 5);
    Check(Ctx.FocusedControl IS TGuiPopupMenu, 'Click opens overflow');
    Menu:=TGuiPopupMenu(Ctx.FocusedControl);
    Check(Menu.PopupOpen AND (Menu.Menu.Count = 2) AND NOT Menu.Menu[1].Enabled, 'Overflow includes disabled state');
    Key($40000051);
    Key(13);
    Check(CropTool.Down AND NOT MoveTool.Down AND (Clicks.FCount = 2) AND (Clicks.FLast = CropTool), 'Menu invokes original tool once');
    ClickAt(R.Left + 5, R.Top + 5);
    Check(Menu.Menu[0].Checked, 'Overflow reflects checked state');
    CropTool.Visible:=False;
    Ctx.UpdateLayout;
    Check(NOT Menu.PopupOpen AND NOT CropTool.Overflowed, 'Hiding an overflowed command invalidates open menu');
    Host.Bounds:=GuiRect(20, 20, 320, 220);
    CropTool.Visible:=True;
    Ctx.UpdateLayout;
    Check(CropTool.Visible AND CropTool.Down AND NOT More.Visible, 'Widening restores selected command');

    StartDrag;
    PointerEvent(gekMouseMove, 160, 115);
    Check((Window.Align = gaNone) AND Window.ShowTitleBar AND (Client.Bounds.Top = 0), 'Tear off releases dock space');
    Key(27);
    PointerEvent(gekMouseUp, 160, 115);
    Check((Window.Align = gaTop) AND (Client.Bounds.Top = Window.DockThickness), 'Escape restores original dock');
    StartDrag;
    PointerEvent(gekMouseUp, 160, 115);
    Original:=Window.Bounds;
    Check(Window.ShowTitleBar AND (Window.Align = gaNone), 'Drop away from edges floats');
    StartDrag;
    PointerEvent(gekMouseMove, 80, 80);
    Ctx.CancelInput;
    Check((Window.Bounds.Left = Original.Left) AND (Window.Bounds.Top = Original.Top), 'Cancel restores floating position');
    StartDrag;
    PointerEvent(gekMouseUp, 338, 120);
    Check((Window.Align = gaRight) AND (Bar.Orientation = goVertical) AND NOT Window.ShowTitleBar, 'Snap to right edge');
    Window.AllowedEdges:=[gaBottom];
    Ctx.UpdateLayout;
    Check(Window.Align = gaNone, 'Removing current dock floats palette');
    StartDrag;
    PointerEvent(gekMouseUp, 22, 130);
    Check(Window.Align = gaNone, 'Disallowed edge leaves palette floating');
    StartDrag;
    PointerEvent(gekMouseUp, 120, 238);
    Check((Window.Align = gaBottom) AND (Bar.Orientation = goHorizontal), 'Snap to allowed bottom edge');
    Ctx.SetFocus(Window);
    Key(32);
    Check(Window.Align = gaNone, 'Space undocks the focused grip');
    Key(13);
    Check(Window.Align = gaBottom, 'Enter redocks the focused title');
    Window.FloatAt(GuiPoint(40, 35));
    Ctx.UpdateLayout;
    R:=Window.AbsoluteBounds;
    ClickAt(R.Left + R.Width - 12, R.Top + 12);
    Check(NOT Window.Visible, 'Skinned close button hides floating palette');
    Window.Visible:=True;
    Window.DockTo(gaBottom);
    Ctx.UpdateLayout;
    Check(CropTool.Down AND (Window.ClientPanel.Children[0] = Bar), 'Reopen preserves live commands');
    Bar.Clear;
    Bar.AddTool('New tool', gtgGrid);
    Ctx.UpdateLayout;
  finally
    Ctx.Free;
    Clicks.Free;
  end;
end;

begin
  Run;
  WriteLn('PASS: icon toolbar overflow, grouped activation, floating window chrome and docking gestures');
end.
