program AppWindowTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  {$IFDEF MSWINDOWS}Winapi.Windows, Winapi.Messages, PasSDL3.GUI.Theme,{$ENDIF}
  SysUtils, IniFiles, SDL3, PasSDL3.GUI, PasSDL3.GUI.Window, PasSDL3.GUI.Controls.TitleBar, PasSDL3.GUI.Host.SDL3;

type
  TWindowProbe = class
    FCalls: Integer;
    FClicks: Integer;
    procedure Clicked(Sender: TGuiControl);
    procedure Query(var ACanClose: Boolean);
  end;

procedure TWindowProbe.Clicked(Sender: TGuiControl);
begin
  Inc(FClicks);
end;

procedure TWindowProbe.Query(var ACanClose: Boolean);
begin
  Inc(FCalls);
  ACanClose:=FCalls > 1;
end;

procedure Check(AOK: Boolean; const AName: String);
begin
  if NOT AOK then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

function Center(const R: TGuiRect): TGuiPoint;
begin
  Result:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
end;

procedure CheckBar;
var
  Bar: TGuiTitleBar;
  W: Integer;
  R: TGuiRect;
  I: Integer;
begin
  Bar:=TGuiTitleBar.Create;
  try
    Bar.AppInitial:='F';
    Bar.ShowSearch:=True;
    Bar.ConfigureFrame(True, True, 0);
    for I:=1 to 5 do Bar.QuickAccess.AddTool('Save ' + IntToStr(I), gtgSave);
    Bar.Trailing.AddTool('Favorite', gtgFavorite);
    for W:=320 to 1340 do
    begin
      Bar.Arrange(GuiRect(11, 8, W, 46));
      if Bar.PartAt(Center(Bar.PartBounds(gtpMaximize))) <> gtpMaximize then raise Exception.Create('maximize');
      if Bar.PartAt(Center(Bar.PartBounds(gtpClose))) <> gtpClose then raise Exception.Create('close');
      if Bar.PartAt(Center(Bar.PartBounds(gtpDrag))) <> gtpDrag then raise Exception.Create('drag');
      if Bar.PartAt(Center(Bar.QuickAccess.AbsoluteBounds)) <> gtpClient then raise Exception.Create('toolbar');
      if Bar.Search.Visible AND (Bar.PartAt(Center(Bar.Search.AbsoluteBounds)) <> gtpClient) then raise Exception.Create('search');
    end;
    Check(Bar.Search.Visible, '1021 widths keep caption buttons, search and drag regions distinct');
    Bar.ConfigureFrame(False, True, 148);
    Bar.Arrange(GuiRect(0, 0, 680, 46));
    R:=Bar.Trailing.AbsoluteBounds;
    Check((R.Left + R.Width <= 532) AND (Bar.PartAt(GuiPoint(602, 20)) = gtpClient), 'system caption inset');
    Bar.ConfigureFrame(True, False, 0);
    Bar.Arrange(GuiRect(0, 0, 420, 46));
    Check((Bar.PartBounds(gtpMaximize).Width = 0) AND NOT Bar.Search.Visible, 'fixed frame and collapsed search');
  finally
    Bar.Free;
  end;
end;

function FilledPanel(AParent: TGuiControl; AAlign: TGuiAlign; AWidth: Single): TGuiPanel;
begin
  Result:=TGuiPanel.Create;
  AParent.Add(Result);
  Result.Align:=AAlign;
  Result.Bounds:=GuiRect(0, 0, AWidth, 28);
end;

procedure CheckContent;
var
  Bar: TGuiTitleBar;
  Menu, First, Last, Middle: TGuiPanel;
  Text: TGuiLabel;
  W: Integer;
  Drag: TGuiRect;
begin
  Bar:=TGuiTitleBar.Create;
  try
    Bar.Caption:='XDCR';
    Bar.Icon:=GuiColorDrawable(GuiColor(90, 120, 255));
    Bar.ConfigureFrame(True, True, 0);
    Menu:=FilledPanel(Bar, gaLeft, 200);
    First:=FilledPanel(Bar, gaRight, 60);
    Last:=FilledPanel(Bar, gaRight, 90);
    for W:=260 to 1200 do
    begin
      Bar.Arrange(GuiRect(0, 0, W, 46));
      Drag:=Bar.PartBounds(gtpDrag);
      if (Drag.Width < 28) OR (Bar.PartAt(Center(Drag)) <> gtpDrag) then raise Exception.CreateFmt('no room to drag at %d', [W]);
      if Menu.Bounds.Left + Menu.Bounds.Width > Drag.Left then raise Exception.CreateFmt('left overlaps at %d', [W]);
      if (Last.Bounds.Width > 0) AND (First.Bounds.Width > 0) AND (First.Bounds.Left + First.Bounds.Width > Last.Bounds.Left) then
        raise Exception.CreateFmt('right order at %d', [W]);
      if (Last.Bounds.Width > 0) AND ((Last.Bounds.Left < Drag.Left + Drag.Width) OR
        (Last.Bounds.Left + Last.Bounds.Width > Bar.PartBounds(gtpMinimize).Left)) then raise Exception.CreateFmt('right overlaps at %d', [W]);
    end;
    Check((Menu.Bounds.Width = 200) AND (First.Bounds.Width = 60) AND (Last.Bounds.Width = 90) AND (Menu.Bounds.Top = 9),
      'controls in the title bar get their size back and stay apart at 941 widths');
    Check((Menu.Bounds.Left >= 42) AND (Bar.PartAt(Center(Menu.AbsoluteBounds)) = gtpClient), 'controls follow the logo and take input');
    Middle:=FilledPanel(Bar, gaClient, 10);
    Bar.Arrange(GuiRect(0, 0, 900, 46));
    Check((Middle.Bounds.Width > 200) AND (Middle.Bounds.Left >= Menu.Bounds.Left + 200) AND (Bar.PartBounds(gtpDrag).Width >= 28),
      'a client control fills the space between');
    Middle.Free;
    Text:=TGuiLabel.Create;
    Bar.Add(Text);
    Text.Align:=gaLeft;
    Text.Bounds:=GuiRect(0, 0, 80, 20);
    Bar.Arrange(GuiRect(0, 0, 900, 46));
    Check(Bar.PartAt(Center(Text.AbsoluteBounds)) = gtpDrag, 'text moves the window');
  finally
    Bar.Free;
  end;
end;

procedure CheckAdoption(AStyle: TGuiFrameStyle);
var
  App: TGuiAppWindow;
  Form: TGuiPanel;
  Bar, Own: TGuiTitleBar;
begin
  App:=TGuiAppWindow.Create('Own', 680, 420, AStyle, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIDDEN);
  try
    Own:=App.TitleBar;
    Form:=TGuiPanel.Create;
    App.Root.Add(Form);
    Form.Align:=gaClient;
    Check(NOT App.UseTitleBar(Form) AND (App.TitleBar = Own), 'a form without a title bar changes nothing');
    Bar:=TGuiTitleBar.Create;
    Form.Add(Bar);
    Bar.Caption:='Adopted';
    Check(App.UseTitleBar(Form) AND (App.TitleBar = Bar) AND NOT Own.Visible AND Bar.Visible, 'the window uses the bar of a form');
    Check(String(SDL_GetWindowTitle(App.Window)) = 'Adopted', 'the window takes its caption');
    Check(Bar.ShowTitle = (AStyle <> gfsNative), 'the title shows once');
    App.Render;
    Check((Bar.PartBounds(gtpClose).Width > 0) = (App.FrameStyle = gfsCustom), 'window buttons match the frame');
    if Assigned(Bar.OnCommand) then Bar.OnCommand(gtpClose);
    Check(App.CloseRequested, 'its close button works');
    Form.Free;
    Check((App.TitleBar = Own) AND (Own.Visible = (AStyle <> gfsNative)), 'freeing the form returns the own bar');
    App.Render;
  finally
    App.Free;
  end;
end;

{$IFDEF MSWINDOWS}
procedure WatchClickHint(AData: Pointer; AName, AOld, ANew: PAnsiChar); cdecl;
begin
  if Assigned(ANew) AND (ANew^ = '1') then PBoolean(AData)^:=True;
end;

procedure CheckActivationPolicy(Wnd: HWND);
var
  Enabled: Boolean;
begin
  if Assigned(SDL_GetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH)) then Exit;
  Enabled:=False;
  Check(SDL_AddHintCallback(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, WatchClickHint, @Enabled), 'watch activation click policy');
  try
    SendMessage(Wnd, WM_NCACTIVATE, 1, 0);
    Check(Enabled, 'SDL receives activation clicks during non-client activation');
    Check(SDL_GetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH) = nil, 'activation leaves other windows unchanged');
    Enabled:=False;
    SendMessage(Wnd, WM_ACTIVATE, WA_CLICKACTIVE, 0);
    Check(Enabled, 'SDL receives activation clicks during client activation');
    Enabled:=False;
    SendMessage(Wnd, WM_SETFOCUS, 0, 0);
    Check(Enabled, 'SDL receives activation clicks during a focus transfer');
    SDL_SetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, '0');
    try
      Enabled:=False;
      SendMessage(Wnd, WM_NCACTIVATE, 1, 0);
      Check(NOT Enabled AND NOT SDL_GetHintBoolean(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, True), 'explicit SDL opt-out is preserved');
    finally
      SDL_ResetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH);
    end;
  finally
    SDL_RemoveHintCallback(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, WatchClickHint, @Enabled);
  end;
end;

procedure CheckActivationClick(App: TGuiAppWindow; Wnd: HWND);
var
  Button: TGuiButton;
  Probe: TWindowProbe;
  Event: TSDL_Event;
  procedure Pump;
  begin
    while SDL_PollEvent(@Event) do App.ProcessEvent(Event);
  end;
begin
  Button:=TGuiButton.Create;
  Probe:=TWindowProbe.Create;
  try
    Button.Bounds:=GuiRect(20, 90, 160, 40);
    Button.OnClick:=Probe.Clicked;
    App.Root.Add(Button);
    App.Host.Context.UpdateLayout;
    Pump;
    { SDL uses the last motion coordinates for button events on Windows. }
    SendMessage(Wnd, WM_MOUSEMOVE, 0, MakeLParam(60, 110));
    SendMessage(Wnd, WM_ACTIVATE, WA_CLICKACTIVE, 0);
    SendMessage(Wnd, WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(60, 110));
    SendMessage(Wnd, WM_LBUTTONUP, 0, MakeLParam(60, 110));
    Pump;
    Check(Probe.FClicks = 1, 'one native client click after activation invokes the button once');
  finally
    Button.Free;
    Probe.Free;
  end;
end;

procedure CheckMaximizedClient(Wnd: HWND);
var
  IDs, ID: PSDL_DisplayID;
  Count, I: Integer;
  Work: TSDL_Rect;
  Expected: TRect;
  Params: TNCCalcSizeParams;
  Position: TWindowPos;
begin
  { During a move the HWND still belongs to the old display. Ask the
    installed window procedure to size a frame on each destination. }
  IDs:=SDL_GetDisplays(@Count);
  Check(Assigned(IDs) AND (Count > 0), 'enumerate displays for a maximized frame');
  try
    ID:=IDs;
    for I:=0 to Count - 1 do
    begin
      Check(SDL_GetDisplayUsableBounds(ID^, @Work), 'read destination work area');
      Expected:=TRect.Create(Work.x, Work.y, Work.x + Work.w, Work.y + Work.h);
      Params:=Default(TNCCalcSizeParams);
      Position:=Default(TWindowPos);
      Position.hwnd:=Wnd;
      Params.lppos:=@Position;
      Params.rgrc[0]:=Expected;
      InflateRect(Params.rgrc[0], 8, 8);
      GetWindowRect(Wnd, Params.rgrc[1]);
      SendMessage(Wnd, WM_NCCALCSIZE, 1, LPARAM(@Params));
      Check(EqualRect(Params.rgrc[0], Expected), 'maximized client follows proposed display ' + IntToStr(I));
      Inc(ID);
    end;
    { A transient smaller frame must never acquire a client outside it. }
    InflateRect(Expected, -16, -16);
    Params.rgrc[0]:=Expected;
    SendMessage(Wnd, WM_NCCALCSIZE, 1, LPARAM(@Params));
    Check(EqualRect(Params.rgrc[0], Expected), 'client stays inside the proposed frame');
  finally
    SDL_free(IDs);
  end;
end;

procedure CheckMaximizeGesture(App: TGuiAppWindow; Wnd: HWND);
var
  Original, Current: TRect;
  Combo: TGuiComboBox;
  Dialog: TGuiDialog;
  Peer: PSDL_Window;
  procedure Pump;
  var
    E: TSDL_Event;
  begin
    while SDL_PollEvent(@E) do App.ProcessEvent(E);
    App.Render;
  end;
  procedure ClickButton(Outside: Boolean);
  var
    R: TGuiRect;
    P: TPoint;
    Position: LPARAM;
  begin
    R:=App.TitleBar.PartBounds(gtpMaximize);
    P.X:=Round(R.Left + R.Width / 2);
    P.Y:=Round(R.Top + R.Height / 2);
    ClientToScreen(Wnd, P);
    Position:=MakeLParam(Word(P.X), Word(P.Y));
    Check(SendMessage(Wnd, WM_NCHITTEST, 0, Position) = HTMAXBUTTON, 'maximize hit area follows resize');
    Combo.DroppedDown:=True;
    Check(Combo.DroppedDown, 'combo opened before caption button press');
    SendMessage(Wnd, WM_NCLBUTTONDOWN, HTMAXBUTTON, Position);
    Check(NOT Combo.DroppedDown, 'native maximize press dismisses combo');
    Check(GetCapture = Wnd, 'maximize press captures the pointer');
    ScreenToClient(Wnd, P);
    if Outside then Inc(P.Y, 70);
    SendMessage(Wnd, WM_LBUTTONUP, 0, MakeLParam(Word(P.X), Word(P.Y)));
    Pump;
    Check(GetCapture <> Wnd, 'maximize release clears capture');
  end;
begin
  SDL_ShowWindow(App.Window);
  Pump;
  Combo:=TGuiComboBox.Create;
  Combo.Bounds:=GuiRect(12, 84, 180, 28);
  Combo.AddItem('One');
  App.Root.Add(Combo);
  GetWindowRect(Wnd, Original);
  ClickButton(True);
  Check(NOT IsZoomed(Wnd), 'releasing outside cancels maximize');
  ClickButton(False);
  Check(IsZoomed(Wnd) AND App.TitleBar.Maximized AND GetWindowRect(Wnd, Current) AND
    (Current.Width > Original.Width), 'click maximizes the window and updates the caption');
  CheckMaximizedClient(Wnd);
  ClickButton(False);
  Check(NOT IsZoomed(Wnd) AND NOT App.TitleBar.Maximized AND GetWindowRect(Wnd, Current) AND
    EqualRect(Original, Current), 'second click restores original bounds');
  Combo.Free;
  Dialog:=TGuiDialog.Create;
  App.Root.Add(Dialog);
  try
    Dialog.WindowMode:=gdwmResizable;
    Dialog.FloatScope:=gtfsDesktop;
    Dialog.Bounds:=GuiRect(10, 10, 300, 180);
    Check(App.Host.FloatOnDesktop(Dialog, GuiPoint(100, 100)), 'detach a skinned dialog');
    Peer:=App.Host.DesktopWindowFor(Dialog);
    CheckActivationPolicy(HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(Peer), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil)));
    Dialog.ReturnToWorkspace;
  finally
    Dialog.Free;
  end;
  SDL_HideWindow(App.Window);
  Pump;
end;

procedure CheckWindowsFrame(App: TGuiAppWindow; AStyle: TGuiFrameStyle);
var
  Wnd: HWND;
  Outer, Client: TRect;
  Limits: TMinMaxInfo;
  Button: TGuiRect;
  Menu: TGuiMenuBar;
  Event: TGuiEvent;
  Settings: TMemIniFile;
  function Hit(const R: TGuiRect): LRESULT;
  var
    P: TPoint;
  begin
    P.X:=Round(R.Left + R.Width / 2);
    P.Y:=Round(R.Top + R.Height / 2);
    ClientToScreen(Wnd, P);
    Result:=SendMessage(Wnd, WM_NCHITTEST, 0, MakeLParam(Word(P.X), Word(P.Y)));
  end;
begin
  if (String(SDL_GetCurrentVideoDriver) <> 'windows') OR (AStyle = gfsNative) then Exit;
  Wnd:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(App.Window), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil));
  Check((Wnd <> 0) AND (App.FrameStyle = AStyle), 'Windows adapter mounted');
  CheckActivationPolicy(Wnd);
  CheckActivationClick(App, Wnd);
  Limits:=Default(TMinMaxInfo);
  SendMessage(Wnd, WM_GETMINMAXINFO, 0, LPARAM(@Limits));
  Check((Limits.ptMinTrackSize.X = 320) AND (Limits.ptMinTrackSize.Y = 240),
    'Custom caption does not add native margins to resize limits');
  Check(GetClientRect(Wnd, Client) AND (Client.Right = 680) AND (Client.Bottom = 420) AND
    (App.Root.Bounds.Width = 680) AND (App.Root.Bounds.Height = 420), 'requested size matches frame and content');
  Settings:=TMemIniFile.Create('');
  try
    App.SavePlacement(Settings, 'Frame');
    Check(App.RestorePlacement(Settings, 'Frame') AND GetClientRect(Wnd, Client) AND
      (Client.Right = 680) AND (Client.Bottom = 420), 'placement round trip preserves client size');
  finally
    Settings.Free;
  end;
  Check(Hit(App.TitleBar.Search.AbsoluteBounds) = HTCLIENT, 'native hit on search');
  Menu:=TGuiMenuBar.Create;
  Menu.Bounds:=GuiRect(12, 70, 200, 30);
  App.Root.Add(Menu);
  Menu.AddMenu('File').Add('Open');
  App.Host.Context.SetFocus(Menu);
  Event:=Default(TGuiEvent);
  Event.Kind:=gekKeyDown;
  Event.KeyCode:=13;
  App.Host.Context.ProcessEvent(Event);
  Check(Hit(App.TitleBar.PartBounds(gtpDrag)) = HTCAPTION, 'native title drag');
  Check(Menu.PopupOpen, 'caption hit testing preserves menu');
  { Use the middle button to avoid entering the system move loop. }
  SendMessage(Wnd, WM_NCMBUTTONDOWN, HTCAPTION, 0);
  Check(NOT Menu.PopupOpen, 'native caption press dismisses menu');
  Menu.Free;
  if AStyle = gfsCustom then
  begin
    Check(GetWindowRect(Wnd, Outer) AND GetClientRect(Wnd, Client) AND
      (Outer.Bottom - Outer.Top = Client.Bottom), 'custom frame owns full height without OS title bar');
    Check(Hit(App.TitleBar.PartBounds(gtpMaximize)) = HTMAXBUTTON, 'native maximize button hit');
    // Only the explicit Windows desktop run shows the test window.
    if ParamStr(1) = '--window-gestures' then CheckMaximizeGesture(App, Wnd);
    App.Host.ApplyTheme(GuiWin95Theme);
    App.Render;
    Check(Hit(GuiRect(120, 1, 0, 0)) = HTTOP, 'classic top frame resizes');
    Check(Hit(GuiRect(120, 4, 0, 0)) = HTCAPTION, 'classic caption drag starts inside frame');
    Button:=App.TitleBar.PartBounds(gtpMaximize);
    Check(Hit(GuiRect(Button.Left, Button.Top, 0, 0)) = HTMAXBUTTON, 'classic maximize top edge');
    Button:=App.TitleBar.PartBounds(gtpClose);
    Check(Hit(GuiRect(Button.Left + Button.Width - 1, Button.Top, 0, 0)) = HTCLIENT, 'classic close button clears resize area');
    Check(Hit(App.TitleBar.Search.AbsoluteBounds) = HTCLIENT, 'classic search is interactive');
  end;
end;
{$ENDIF}

{$IFDEF MSWINDOWS}
var
  CloseProc: Pointer;
  VisibleChanges: Integer;

function WatchClose(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
begin
  if (Msg = WM_STYLECHANGED) OR ((Msg = WM_WINDOWPOSCHANGING) AND (PWindowPos(LParam)^.flags AND SWP_FRAMECHANGED <> 0)) then
    if IsWindowVisible(Wnd) then Inc(VisibleChanges);
  Result:=CallWindowProc(CloseProc, Wnd, Msg, WParam, LParam);
end;

{ The system frame must not flash up while a window with its own frame closes. }
procedure CheckClose(AStyle: TGuiFrameStyle);
var
  App: TGuiAppWindow;
  Wnd: HWND;
begin
  App:=TGuiAppWindow.Create('Close', 400, 300, AStyle);
  try
    Wnd:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(App.Window), 'SDL.window.win32.hwnd', nil));
    if Wnd = 0 then Exit;
    App.Render;
    SDL_RenderPresent(App.Renderer);
    Check(IsWindowVisible(Wnd), 'window shows before it closes');
    VisibleChanges:=0;
    CloseProc:=Pointer(SetWindowLongPtr(Wnd, GWLP_WNDPROC, LONG_PTR(@WatchClose)));
  finally
    App.Free;
  end;
  Check(VisibleChanges = 0, 'frame ' + IntToStr(Ord(AStyle)) + ' stays the same until the window is gone, changes: ' + IntToStr(VisibleChanges));
end;
{$ENDIF}

procedure CheckWindow(AStyle: TGuiFrameStyle);
var
  App, Borrowed: TGuiAppWindow;
  Probe: TWindowProbe;
  Event: TSDL_Event;
  ID: TSDL_WindowID;
  Ini: TMemIniFile;
  Width, Height: Integer;
  Viewport: TSDL_Rect;
begin
  App:=TGuiAppWindow.Create('Owned', 680, 420, AStyle, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIDDEN);
  Probe:=TWindowProbe.Create;
  try
    ID:=SDL_GetWindowID(App.Window);
    WriteLn('Video driver ', String(SDL_GetCurrentVideoDriver));
    if AStyle = gfsNative then Check(NOT App.TitleBar.Visible, 'default system frame')
    else if App.FrameStyle = gfsNative then
      Check(((SDL_GetWindowFlags(App.Window) AND SDL_WINDOW_BORDERLESS) = 0) AND App.TitleBar.Visible, 'fallback keeps OS frame and strip')
    else Check(App.FrameStyle = AStyle, 'requested frame installed');
    Check(App.SetMinimumSize(320, 240), 'set minimum client size');
    App.TitleBar.ShowSearch:=True;
    App.Host.UseWin11Theme(gwmLight);
    App.Render;
    {$IFDEF MSWINDOWS}CheckWindowsFrame(App, AStyle);{$ENDIF}
    App.OnCloseQuery:=Probe.Query;
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_CLOSE_REQUESTED;
    Event.window.windowID:=ID + 10;
    App.ProcessEvent(Event);
    Check(Probe.FCalls = 0, 'foreign close ignored');
    Event.window.windowID:=ID;
    App.ProcessEvent(Event);
    Check(NOT App.CloseRequested, 'veto close');
    App.ProcessEvent(Event);
    Check(App.CloseRequested, 'accept close');
    if AStyle = gfsNative then
    begin
      Ini:=TMemIniFile.Create('');
      try
        Check(NOT App.RestorePlacement(Ini, 'Frame'), 'missing placement ignored');
        Check(NOT App.SetBounds(100, 100, 0, 320), 'reject invalid dimensions');
        Check(App.SetBounds(100, 100, 520, 340), 'resize even when the compositor controls the position');
        Check(SDL_GetWindowSize(App.Window, @Width, @Height) AND (Width = 520) AND (Height = 340),
          'the requested client size was applied');
        App.SavePlacement(Ini, 'Frame');
        Check((Ini.ReadInteger('Frame', 'Width', 0) = Width) AND (Ini.ReadInteger('Frame', 'Height', 0) = Height),
          'save the measured client size');
        Check(App.SetBounds(80, 80, 440, 300), 'change the size before restoring');
        Ini.WriteInteger('Frame', 'X', -99999);
        Check(App.RestorePlacement(Ini, 'Frame'), 'off-screen placement recovered');
        Check(SDL_GetWindowSize(App.Window, @Width, @Height) AND (Width = 520) AND (Height = 340),
          'restore the size independently of absolute placement');
        Check(SDL_GetRenderViewport(App.Renderer, @Viewport) AND (App.Root.Bounds.Width = Viewport.w) AND
          (App.Root.Bounds.Height = Viewport.h), 'the restored client layout follows the renderer');
      finally
        Ini.Free;
      end;
      Borrowed:=TGuiAppWindow.Attach(App.Renderer, gfsCustom);
      Borrowed.Free;
      Check(Assigned(SDL_GetWindowFromID(ID)) AND SDL_RenderClear(App.Renderer), 'borrowed renderer remains usable');
    end;
  finally
    Probe.Free;
    App.Free;
  end;
  Check(NOT Assigned(SDL_GetWindowFromID(ID)), 'owned window released');
end;

procedure CheckRedock;
var
  App: TGuiAppWindow;
  Tool: TGuiToolWindow;
  Edit: TGuiEdit;
  Bounds: TGuiRect;
  Scale: TGuiFloat;
  Peer: PSDL_Window;
  ID: TSDL_WindowID;
begin
  App:=TGuiAppWindow.Create('Workspace', 640, 400, gfsNative, SDL_WINDOW_HIDDEN);
  try
    Tool:=TGuiToolWindow.Create;
    App.Root.Add(Tool);
    Tool.AllowedEdges:=[gaTop, gaRight];
    Tool.FloatingSize:=GuiSize(280, 160);
    Tool.DockTo(gaTop);
    Edit:=TGuiEdit.Create;
    Tool.ClientPanel.Add(Edit);
    Edit.Text:='Unsaved text';
    App.Host.Context.UpdateLayout;
    Tool.FloatScope:=gtfsDesktop;
    if Tool.FloatOnDesktop then
    begin
      Peer:=App.Host.DesktopWindowFor(Tool);
      Check(Assigned(Peer) AND Tool.DesktopFloating, 'explicit detach creates a utility window');
      ID:=SDL_GetWindowID(Peer);
      Check(Tool.DesktopPlacement(Bounds, Scale) AND Tool.RestoreDesktopPlacement(Bounds, Scale),
        'restore a floating palette without requiring absolute positioning');
      App.Render;
      Tool.DockTo(gaRight);
      { The host releases detached peers at the next frame boundary. }
      App.Render;
      Check(SDL_GetWindowFromID(ID) = nil, 'explicit redock releases the peer without a pointer drag');
    end
    else
    begin
      Check(String(SDL_GetCurrentVideoDriver) = 'wayland', 'the desktop backend can create a palette');
      Tool.FloatScope:=gtfsWorkspace;
      Tool.FloatAt(GuiPoint(40, 20));
      Check((Tool.Parent = App.Root) AND NOT Tool.DesktopFloating, 'workspace fallback keeps the palette usable');
      Tool.DockTo(gaRight);
    end;
    Check((Tool.Parent = App.Root) AND (Tool.Align = gaRight) AND (Edit.Text = 'Unsaved text'),
      'explicit redock keeps live controls and input');
  finally
    App.Free;
  end;
end;

procedure CheckForm;
var
  App: TGuiAppWindow;
  Form: TGuiForm;
  W, H: Integer;
  Real, OnTop: Boolean;

  function Has(AFlag: TSDL_WindowFlags): Boolean;
  begin
    Result:=(SDL_GetWindowFlags(App.Window) AND AFlag) <> 0;
  end;

begin
  { The dummy driver cannot change the frame of a window. }
  Real:=String(SDL_GetCurrentVideoDriver) <> 'dummy';
  App:=TGuiAppWindow.Create('Form', 680, 420, gfsNative, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIDDEN);
  try
    Form:=TGuiForm.Create;
    Form.Caption:='Settings';
    Form.Bounds:=GuiRect(0, 0, 420, 300);
    Form.MinWidth:=200;
    Form.MinHeight:=150;
    App.UseForm(Form);
    SDL_GetWindowSize(App.Window, @W, @H);
    Check((Form.Parent = App.Root) AND (Form.Align = gaClient), 'the form fills the window');
    Check((W = 420) AND (H = 300), 'the window takes the size of the form');
    Check(String(SDL_GetWindowTitle(App.Window)) = 'Settings', 'the window takes the title of the form');
    Check(Has(SDL_WINDOW_RESIZABLE) AND NOT Has(SDL_WINDOW_ALWAYS_ON_TOP), 'a sizeable form');
    SDL_GetWindowMinimumSize(App.Window, @W, @H);
    Check((W >= 200) AND (H >= 150), 'the window takes the smallest size');

    Form.Frame:=gffCustom;
    Form.BorderIcons:=[gdbMinimize, gdbClose];
    App.UseForm(Form);
    App.Render;
    if App.FrameStyle = gfsCustom then
    begin
      Check((App.TitleBar.PartBounds(gtpMinimize).Width > 0) AND (App.TitleBar.PartBounds(gtpClose).Width > 0), 'the chosen buttons');
      Check(App.TitleBar.PartBounds(gtpMaximize).Width = 0, 'no button that the form leaves out');
      Form.BorderStyle:=gfbDialog;
      App.UseForm(Form);
      App.Render;
      Check((App.TitleBar.PartBounds(gtpMinimize).Width = 0) AND (App.TitleBar.PartBounds(gtpClose).Width > 0), 'a dialog has a close button');
    end;
    Form.BorderStyle:=gfbDialog;
    Form.StayOnTop:=True;
    App.UseForm(Form);
    Check(NOT Real OR NOT Has(SDL_WINDOW_RESIZABLE), 'a dialog keeps its size');
    OnTop:=Has(SDL_WINDOW_ALWAYS_ON_TOP);
    { SDL 3.4.4 can return success when the backend has no implementation.
      A direct call must also leave the flag clear to qualify for a skip. }
    if Real AND NOT OnTop then
    begin
      SDL_SetWindowAlwaysOnTop(App.Window, True);
      if Has(SDL_WINDOW_ALWAYS_ON_TOP) then raise Exception.Create('UseForm did not apply StayOnTop');
      WriteLn('SKIP: backend cannot set the always-on-top window flag');
    end
    else Check(NOT Real OR OnTop, 'the compositor honors always-on-top');
    Form.BorderStyle:=gfbNone;
    App.UseForm(Form);
    Check(NOT App.TitleBar.Visible AND (NOT Real OR Has(SDL_WINDOW_BORDERLESS)), 'a form without a border');
    Form.BorderStyle:=gfbSizeable;
    Form.Frame:=gffNative;
    App.UseForm(Form);
    App.Render;
    Check(NOT Real OR (NOT Has(SDL_WINDOW_BORDERLESS) AND Has(SDL_WINDOW_RESIZABLE)), 'the border comes back');
  finally
    App.Free;
  end;
end;

{ A dialog that rests hidden on a form. }
procedure CheckFormDialog;
var
  App: TGuiAppWindow;
  Form: TGuiForm;
  Dialog: TGuiDialog;
  Round: Integer;
begin
  App:=TGuiAppWindow.Create('Dialog', 680, 420, gfsNative, SDL_WINDOW_HIDDEN);
  try
    Form:=TGuiForm.Create;
    Form.Bounds:=GuiRect(0, 0, 600, 400);
    Dialog:=TGuiDialog.Create;
    Dialog.Bounds:=GuiRect(0, 0, 300, 200);
    Dialog.Visible:=False;
    Dialog.StandardButtons:=[gsbOk, gsbCancel];
    Form.Add(Dialog);
    App.UseForm(Form);
    for Round:=1 to 2 do
    begin
      Dialog.ShowModal;
      App.Render;
      Check(Assigned(App.Host.Context.ModalControl) AND Dialog.Visible, 'the dialog shows above the form');
      Check(Abs(Dialog.AbsoluteBounds.Left + 150 - App.Root.Bounds.Width / 2) < 2, 'the dialog is centered');
      if Round = 1 then Dialog.ExecuteDefault
      else Dialog.ExecuteCancel;
      Check(NOT Assigned(App.Host.Context.ModalControl) AND NOT Dialog.Visible, 'the dialog closes');
    end;
    Check(Dialog.ModalResult = gmrCancel, 'the button gives the result');
    Dialog.ShowModal;
    Form.Free;
    Check(NOT Assigned(App.Host.Context.ModalControl), 'the dialog goes away with its form');
    App.Render;
  finally
    App.Free;
  end;
end;

var
  Style: TGuiFrameStyle;
begin
  CheckBar;
  CheckContent;
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    for Style:=Low(TGuiFrameStyle) to High(TGuiFrameStyle) do
    begin
      CheckWindow(Style);
      CheckAdoption(Style);
      {$IFDEF MSWINDOWS}
      CheckClose(Style);
      {$ENDIF}
    end;
    CheckForm;
    CheckFormDialog;
    CheckRedock;
  finally
    SDL_Quit;
  end;
end.
