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

procedure CheckWindow(AStyle: TGuiFrameStyle);
var
  App, Borrowed: TGuiAppWindow;
  Probe: TWindowProbe;
  Event: TSDL_Event;
  ID: TSDL_WindowID;
  Ini: TMemIniFile;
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
        App.SavePlacement(Ini, 'Frame');
        Ini.WriteInteger('Frame', 'X', -99999);
        Check(App.RestorePlacement(Ini, 'Frame'), 'off-screen placement recovered');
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

var
  Style: TGuiFrameStyle;
begin
  CheckBar;
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    for Style:=Low(TGuiFrameStyle) to High(TGuiFrameStyle) do CheckWindow(Style);
  finally
    SDL_Quit;
  end;
end.
