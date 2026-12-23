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

procedure TestToolbarPriority;
var
  Host, Client: TGuiPanel;
  Top, Left, Right, Player, Mixer: TGuiToolWindow;
  Bar: TGuiIconToolBar;
  SideIndex: Integer;

  function Dock(AEdge: TGuiAlign; ASize: Integer; ACaption: Boolean): TGuiToolWindow;
  begin
    Result:=TGuiToolWindow.Create;
    Host.Add(Result);
    Result.DockedTitleBar:=ACaption;
    Result.DockThickness:=ASize;
    Result.DockTo(AEdge);
  end;

  procedure Layout(AWidth: Integer);
  begin
    Host.Arrange(GuiRect(30, 20, AWidth, 600));
  end;

begin
  Host:=TGuiPanel.Create;
  try
    Host.Padding:=GuiBox(4);
    Client:=TGuiPanel.Create;
    Client.Align:=gaClient;
    Host.Add(Client);
    Mixer:=Dock(gaBottom, 100, True);
    Top:=Dock(gaTop, 50, False);
    Top.AllowedEdges:=[gaTop, gaBottom];
    Left:=Dock(gaLeft, 220, True);
    Right:=Dock(gaRight, 160, True);
    Player:=TGuiToolWindow.Create;
    Host.Add(Player);
    Player.AllowSplitDock:=True;
    Player.FloatingSize:=GuiSize(230, 120);
    Check(Player.DockSplit(Left, gaTop), 'Split the left column');
    SideIndex:=Host.IndexOfChild(Left);
    Layout(960);
    Check((Top.Bounds.Left = 4) AND (Top.Bounds.Width = 952), 'Later side docks leave the top toolbar full width');
    Check((Player.Bounds.Top = 54) AND (Left.Bounds.Top = 174) AND (Right.Bounds.Top = 54), 'Both columns and their splits start below the toolbar');
    Check((Client.Bounds.Top = 54) AND (Client.Bounds.Width = 572) AND (Mixer.Bounds.Left = 224) AND
      (Mixer.Bounds.Width = 572), 'Bottom panel retains its position between side docks');
    Check(Host.IndexOfChild(Left) = SideIndex, 'Layout preserves saved child order');
    Top.Visible:=False;
    Layout(960);
    Check((Player.Bounds.Top = 4) AND (Right.Bounds.Top = 4), 'Hidden toolbar releases the top edge');
    Top.Visible:=True;
    Top.DockThickness:=42;
    Left.DockThickness:=240;
    Layout(810);
    Check((Top.Bounds.Width = 802) AND (Player.Bounds.Top = 46) AND (Client.Bounds.Left = 244), 'Resizing preserves the full toolbar span');
    Top.FloatAt(GuiPoint(120, 90));
    Layout(810);
    Check((Player.Bounds.Top = 4) AND (Top.Bounds.Top = 90), 'Floating toolbar frees the row');
    Top.DockTo(gaTop);
    Left.DockTo(gaLeft);
    Layout(810);
    Check((Top.Bounds.Width = 802) AND (Player.Bounds.Top = 46), 'Redocking a column keeps the toolbar row');
    Bar:=TGuiIconToolBar.Create;
    Bar.Align:=gaTop;
    Bar.Bounds:=GuiRect(0, 0, 0, 32);
    Bar.Margin:=GuiBoxLTRB(2, 1, 2, 3);
    Host.Add(Bar);
    Layout(810);
    Check((Bar.Bounds.Left = 6) AND (Bar.Bounds.Width = 798) AND (Bar.Bounds.Top = 47) AND
      (Right.Bounds.Top = 82) AND (Client.Bounds.Top = 82), 'Direct toolbar reserves a second full row with margins');
    Right.AllowedEdges:=[gaLeft, gaRight];
    Check((Right.DockEdgeAt(Host, GuiPoint(834, 101)) = gaNone) AND (Right.DockEdgeAt(Host, GuiPoint(834, 102)) = gaRight),
      'Side targets start below both toolbar rows including margins');
    Bar.Visible:=False;
    Layout(810);
    Check(Right.DockEdgeAt(Host, GuiPoint(834, 101)) = gaRight, 'Hidden bar releases the side target');
  finally
    Host.Free;
  end;
end;

procedure Run;
var
  Ctx: TGuiContext;
  Host: TGuiPanel;
  Client: TGuiPanel;
  Window, Chat: TGuiToolWindow;
  Bar: TGuiIconToolBar;
  MoveTool, CropTool, DisabledTool: TGuiToolButton;
  More: TGuiControl;
  HeaderButton: TGuiButton;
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

  procedure ResizeEdge(Edge: TGuiAlign; DX, DY: Single);
  var
    X, Y: Single;
    Cursor: TGuiMouseCursor;
  begin
    Window.DockThickness:=70;
    Window.DockTo(Edge);
    Ctx.UpdateLayout;
    R:=Window.AbsoluteBounds;
    X:=R.Left + R.Width / 2;
    Y:=R.Top + R.Height / 2;
    case Edge of
      gaLeft: X:=R.Left + R.Width - 3;
      gaRight: X:=R.Left + 3;
      gaTop: Y:=R.Top + R.Height - 3;
      gaBottom: Y:=R.Top + 3;
    end;
    if DX <> 0 then Cursor:=gmcSizeWE else Cursor:=gmcSizeNS;
    PointerEvent(gekMouseMove, X, Y);
    Check(Ctx.MouseCursor = Cursor, 'Resize cursor at dock divider');
    PointerEvent(gekMouseDown, X, Y);
    PointerEvent(gekMouseMove, X + DX, Y + DY);
    Check((Window.DockThickness = 90) AND (Ctx.CapturedControl = Window) AND
      (Ctx.MouseCursor = Cursor) AND (Window.Align = Edge), 'Live resize keeps capture and dock');
    Key(27);
    PointerEvent(gekMouseUp, X + DX, Y + DY);
    Check(Window.DockThickness = 70, 'Escape restores dock size');
    PointerEvent(gekMouseDown, X, Y);
    PointerEvent(gekMouseMove, X + DX * 4, Y + DY * 4);
    Check(Window.DockThickness = 100, 'Maximum dock size');
    PointerEvent(gekMouseMove, X - DX * 4, Y - DY * 4);
    Check(Window.DockThickness = 40, 'Minimum dock size');
    Ctx.CancelInput;
    Ctx.UpdateLayout;
    Check(Window.DockThickness = 70, 'Lost capture restores dock size');
    PointerEvent(gekMouseDown, X, Y);
    PointerEvent(gekMouseUp, X + DX, Y + DY);
    Check((Window.DockThickness = 90) AND (Window.Align = Edge) AND
      (Window.FloatingSize.Width = 150) AND (Window.FloatingSize.Height = 60), 'Drop changes dock size only');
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
    HeaderButton:=TGuiButton.Create;
    Window.Add(HeaderButton);
    HeaderButton.Bounds:=GuiRect(40, 2, 28, 20);
    HeaderButton.OnClick:=Clicks.Click;
    Check(Window.IsTitleDragPoint(GuiPoint(R.Left + 20, R.Top + 12)) AND
      NOT Window.IsTitleDragPoint(GuiPoint(R.Left + 54, R.Top + 12)), 'Only caption background drags');
    ClickAt(R.Left + 54, R.Top + 12);
    Check(Clicks.FLast = HeaderButton, 'Floating caption button receives click');
    HeaderButton.Visible:=False;
    ClickAt(R.Left + R.Width - 12, R.Top + 12);
    Check(NOT Window.Visible, 'Skinned close button hides floating palette');
    Window.Visible:=True;
    Window.DockTo(gaBottom);
    Ctx.UpdateLayout;
    Check(CropTool.Down AND (Window.ClientPanel.Children[0] = Bar), 'Reopen preserves live commands');
    Bar.Clear;
    Bar.AddTool('New tool', gtgGrid);
    Ctx.UpdateLayout;
    Check(NOT Window.DockResizable, 'Toolbar dividers are fixed by default');
    Window.AllowedEdges:=[gaTop..gaRight];
    Window.DockedTitleBar:=True;
    Window.DockResizable:=True;
    Window.MinDockThickness:=40;
    Window.MaxDockThickness:=100;
    ResizeEdge(gaLeft, 20, 0);
    ResizeEdge(gaRight, -20, 0);
    ResizeEdge(gaTop, 0, 20);
    ResizeEdge(gaBottom, 0, -20);
    R:=Window.AbsoluteBounds;
    ClickAt(R.Left + R.Width - 12, R.Top + 4);
    Check(NOT Window.Visible, 'Close button wins over dock divider');

    Chat:=TGuiToolWindow.Create;
    Host.Add(Chat);
    Chat.DockedTitleBar:=True;
    Check(Chat.DockResizable, 'Captioned panels default to resizable');
    Chat.DockThickness:=140;
    Chat.DockTo(gaLeft);
    Window.Visible:=True;
    Window.FloatAt(GuiPoint(162, 85));
    Ctx.UpdateLayout;
    Check(Window.DockEdgeAt(Host, GuiPoint(90, 50)) = gaNone, 'Split docking is opt-in');
    Window.AllowSplitDock:=True;
    StartDrag;
    PointerEvent(gekMouseUp, 90, 50);
    Check((Window.SplitHost = Chat) AND (Window.Bounds.Top = 0) AND (Chat.Bounds.Top = 60) AND
      (Chat.Bounds.Height = 160) AND (Client.Bounds.Left = 140), 'Share the top of a side column');
    PointerEvent(gekMouseMove, 85, 78);
    Check((Ctx.MouseCursor = gmcSizeNS) AND NOT Window.FloatingResizable, 'Split has its own resize policy');
    PointerEvent(gekMouseDown, 85, 78);
    PointerEvent(gekMouseMove, 85, 140);
    Check((Window.Bounds.Height = 100) AND (Chat.Bounds.Top = 100), 'Split respects the dock maximum');
    Key(27);
    PointerEvent(gekMouseUp, 85, 140);
    Check(Window.Bounds.Height = 60, 'Escape restores split height');
    PointerEvent(gekMouseDown, 158, 66);
    PointerEvent(gekMouseMove, 174, 66);
    Check((Ctx.CapturedControl = Chat) AND (Window.Bounds.Width = 156) AND
      (Chat.Bounds.Width = 156), 'Outer divider resizes both panels alongside the split');
    Key(27);
    PointerEvent(gekMouseUp, 174, 66);
    Window.DockResizable:=False;
    PointerEvent(gekMouseMove, 85, 78);
    Check(Ctx.MouseCursor <> gmcSizeNS, 'Explicit fixed split');
    Window.DockResizable:=True;
    StartDrag;
    PointerEvent(gekMouseMove, 188, 120);
    Key(27);
    PointerEvent(gekMouseUp, 188, 120);
    Check((Window.SplitHost = Chat) AND (Chat.Bounds.Top = 60), 'Escape restores a split');
    StartDrag;
    PointerEvent(gekMouseUp, 95, 220);
    Check((Window.SplitHost = Chat) AND (Window.Bounds.Top = 160) AND (Chat.Bounds.Top = 0),
      'Move to the bottom of the same column');
    Chat.Visible:=False;
    Ctx.UpdateLayout;
    Check(Window.Bounds.Width = 150, 'A hidden split host releases the smaller tool');
    Chat.Visible:=True;
    Chat.DockThickness:=128;
    Ctx.UpdateLayout;
    Check(Window.Bounds.Width = 128, 'Split follows column resize');
    Window.FloatAt(GuiPoint(155, 30));
    Chat.DockTo(gaRight);
    Ctx.UpdateLayout;
    Check(Chat.Bounds.Height = 220, 'Undock returns full column');
    StartDrag;
    PointerEvent(gekMouseUp, 262, 50);
    Check((Window.SplitHost = Chat) AND (Window.Bounds.Left = 192), 'Right column split');
    PointerEvent(gekMouseDown, 214, 64);
    PointerEvent(gekMouseUp, 202, 64);
    Check((Window.Bounds.Width = 140) AND (Chat.Bounds.Width = 140), 'Split column resizes from its right dock');
    Window.DockSplit(Chat, gaBottom);
    Ctx.UpdateLayout;
    R:=Window.AbsoluteBounds;
    PointerEvent(gekMouseDown, R.Left + 40, R.Top + 2);
    PointerEvent(gekMouseUp, R.Left + 40, R.Top - 18);
    Check((Window.Bounds.Height = 80) AND (Chat.Bounds.Height = 140), 'Bottom slot grows upwards');
    Window.DockResizable:=False;
    Window.DockedTitleBar:=False;
    Window.DockedTitleBar:=True;
    Check(NOT Window.DockResizable, 'Changing the caption preserves an explicit fixed divider');
  finally
    Ctx.Free;
    Clicks.Free;
  end;
end;

begin
  TestToolbarPriority;
  Run;
  WriteLn('PASS: icon toolbar overflow, grouped activation, floating window chrome and dock move/resize gestures');
end.
