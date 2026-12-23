unit PasSDL3.GUI.Window.Win32;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

{$IFDEF MSWINDOWS}
uses
  Winapi.Windows, Winapi.MultiMon, Winapi.Messages, Winapi.CommCtrl, Winapi.UxTheme, Winapi.Dwmapi,
  SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Controls.TitleBar;

type
  { Keep the SDL window procedure in the chain. Windows owns resizing, the
    system menu and caption gestures even with framework-drawn buttons. }
  TGuiWin32Frame = class
  private
    FHandle: HWND;
    FWindow: PSDL_Window;
    FIntegrated, FMaxPressed: Boolean;
    FBar: TGuiTitleBar;
    FScaleX, FScaleY, FOffsetX, FOffsetY: Single;
    FDark, FOriginalDark: BOOL;
    FHasDark: Boolean;
    function HitTest(ALParam: LPARAM; ClientPoint: Boolean = False): LRESULT;
    procedure CancelMaxPress;
    procedure UpdateFrame;
  public
    property Bar: TGuiTitleBar read FBar write FBar;
    function Install(AWindow: PSDL_Window; ABar: TGuiTitleBar; AIntegrated: Boolean): Boolean;
    function SetBounds(X, Y, W, H: Integer; AMove: Boolean): Boolean;
    procedure Sync(ARenderer: PSDL_Renderer);
    destructor Destroy; override;
  end;

procedure GuiEnableDesktopActivationClicks(AWindow: PSDL_Window);
{ Style bits that SDL has no function for. }
procedure GuiSetWindowButtons(AWindow: PSDL_Window; AMinimize, AMaximize, AClose, ADialog, ATool: Boolean);
{$ENDIF}

implementation

{$IFDEF MSWINDOWS}
uses System.Math, PasSDL3.GUI.Classic;

const
  DWMA_DARK = 20;

{ Resolve the three helpers together, including in an SDL-only application
  where no VCL unit has initialized the common controls library. }
function InstallSubclass(Wnd: HWND; Proc: TSubClassProc; ID: UINT_PTR; Data: DWORD_PTR): BOOL; stdcall;
  external 'comctl32.dll' name 'SetWindowSubclass';
function RemoveSubclass(Wnd: HWND; Proc: TSubClassProc; ID: UINT_PTR): BOOL; stdcall;
  external 'comctl32.dll' name 'RemoveWindowSubclass';
function NextProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
  external 'comctl32.dll' name 'DefSubclassProc';

function TGuiWin32Frame.HitTest(ALParam: LPARAM; ClientPoint: Boolean): LRESULT;
var
  P: TPoint;
  R: TRect;
  Part: TGuiTitlePart;
  EdgeX, EdgeY: Integer;
begin
  P.X:=SmallInt(Word(ALParam AND $FFFF));
  P.Y:=SmallInt(Word((ALParam SHR 16) AND $FFFF));
  if NOT ClientPoint then ScreenToClient(FHandle, P);
  GetClientRect(FHandle, R);
  if NOT IsZoomed(FHandle) AND ((GetWindowLong(FHandle, GWL_STYLE) AND WS_THICKFRAME) <> 0) then
  begin
    if FBar.Style.ClassicEdges AND (FScaleX > 0) AND (FScaleY > 0) then
    begin
      EdgeX:=Max(1, Round(GuiClassicFrameSize / FScaleX));
      EdgeY:=Max(1, Round(GuiClassicFrameSize / FScaleY));
    end else
    begin
      EdgeX:=Max(4, MulDiv(6, GetDpiForWindow(FHandle), 96));
      EdgeY:=EdgeX;
    end;
    if P.Y < EdgeY then
    begin
      if P.X < EdgeX then Exit(HTTOPLEFT);
      if P.X >= R.Right - EdgeX then Exit(HTTOPRIGHT);
      Exit(HTTOP);
    end;
    if P.Y >= R.Bottom - EdgeY then
    begin
      if P.X < EdgeX then Exit(HTBOTTOMLEFT);
      if P.X >= R.Right - EdgeX then Exit(HTBOTTOMRIGHT);
      Exit(HTBOTTOM);
    end;
    if P.X < EdgeX then Exit(HTLEFT);
    if P.X >= R.Right - EdgeX then Exit(HTRIGHT);
  end;
  Part:=FBar.PartAt(GuiPoint(FOffsetX + P.X * FScaleX, FOffsetY + P.Y * FScaleY));
  case Part of
    gtpDrag: Result:=HTCAPTION;
    gtpMaximize: Result:=HTMAXBUTTON;
    else Result:=HTCLIENT;
  end;
end;

procedure TGuiWin32Frame.CancelMaxPress;
begin
  if NOT FMaxPressed then Exit;
  FMaxPressed:=False;
  FBar.NativeHot:=gtpClient;
  if GetCapture = FHandle then ReleaseCapture;
end;

function DispatchFrameMessage(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT;
begin
  { SDL decides whether to suppress the activating press during focus gain.
    Scope its process-wide hint to this frame's native dispatch. }
  if ((Msg = WM_SETFOCUS) OR ((Msg = WM_NCACTIVATE) AND (WParam <> 0)) OR
    ((Msg = WM_ACTIVATE) AND (LoWord(WParam) <> WA_INACTIVE))) AND
    (SDL_GetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH) = nil) AND
    SDL_SetHintWithPriority(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, '1', SDL_HINT_DEFAULT) then
  begin
    try
      Result:=NextProc(Wnd, Msg, WParam, LParam);
    finally
      SDL_SetHintWithPriority(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, nil, SDL_HINT_DEFAULT);
    end;
    Exit;
  end;
  Result:=NextProc(Wnd, Msg, WParam, LParam);
end;

function DesktopProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM; ID: UINT_PTR; Data: DWORD_PTR): LRESULT; stdcall;
begin
  if Msg = WM_NCDESTROY then RemoveSubclass(Wnd, DesktopProc, ID);
  Result:=DispatchFrameMessage(Wnd, Msg, WParam, LParam);
end;

procedure GuiEnableDesktopActivationClicks(AWindow: PSDL_Window);
var
  Wnd: HWND;
begin
  Wnd:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(AWindow), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil));
  if Wnd <> 0 then InstallSubclass(Wnd, DesktopProc, 0, 0);
end;

procedure GuiSetWindowButtons(AWindow: PSDL_Window; AMinimize, AMaximize, AClose, ADialog, ATool: Boolean);
var
  Wnd: HWND;
  Style, Extended: LONG_PTR;

  procedure Choose(var AStyle: LONG_PTR; AMask: LONG_PTR; AOn: Boolean);
  begin
    if AOn then AStyle:=AStyle OR AMask
    else AStyle:=AStyle AND NOT AMask;
  end;

begin
  Wnd:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(AWindow), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil));
  if Wnd = 0 then Exit;
  Style:=GetWindowLongPtr(Wnd, GWL_STYLE);
  Extended:=GetWindowLongPtr(Wnd, GWL_EXSTYLE);
  Choose(Style, WS_MINIMIZEBOX, AMinimize);
  Choose(Style, WS_MAXIMIZEBOX, AMaximize);
  Choose(Extended, WS_EX_DLGMODALFRAME, ADialog);
  Choose(Extended, WS_EX_TOOLWINDOW, ATool);
  SetWindowLongPtr(Wnd, GWL_STYLE, Style);
  SetWindowLongPtr(Wnd, GWL_EXSTYLE, Extended);
  if AClose then EnableMenuItem(GetSystemMenu(Wnd, False), SC_CLOSE, MF_BYCOMMAND OR MF_ENABLED)
  else EnableMenuItem(GetSystemMenu(Wnd, False), SC_CLOSE, MF_BYCOMMAND OR MF_GRAYED);
  SetWindowPos(Wnd, 0, 0, 0, 0, 0, SWP_NOMOVE OR SWP_NOSIZE OR SWP_NOZORDER OR SWP_NOACTIVATE OR SWP_FRAMECHANGED);
end;

function FrameProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM; ID: UINT_PTR; Data: DWORD_PTR): LRESULT; stdcall;
var
  Frame: TGuiWin32Frame;
  Monitor: TMonitorInfo;
  Bounds: PRect;
  Client: TRect;
  Limits: PMinMaxInfo;
  W, H: Integer;
  OverMax: Boolean;
begin
  Frame:=TGuiWin32Frame(Data);
  if Msg = WM_NCDESTROY then
  begin
    RemoveSubclass(Wnd, FrameProc, ID);
    Frame.FHandle:=0;
    Exit(NextProc(Wnd, Msg, WParam, LParam));
  end;
  if Msg = WM_GETMINMAXINFO then
  begin
    Result:=NextProc(Wnd, Msg, WParam, LParam);
    { SDL adds the size of the standard caption and frame to the client
      limits. WM_NCCALCSIZE below uses the whole window for our client. }
    Limits:=PMinMaxInfo(LParam);
    if SDL_GetWindowMinimumSize(Frame.FWindow, @W, @H) then
    begin
      if W > 0 then Limits.ptMinTrackSize.X:=W;
      if H > 0 then Limits.ptMinTrackSize.Y:=H;
    end;
    if SDL_GetWindowMaximumSize(Frame.FWindow, @W, @H) then
    begin
      if W > 0 then Limits.ptMaxTrackSize.X:=W;
      if H > 0 then Limits.ptMaxTrackSize.Y:=H;
    end;
    Exit;
  end;
  if (Msg = WM_NCCALCSIZE) AND (WParam <> 0) then
  begin
    if IsZoomed(Wnd) then
    begin
      { During a monitor change the HWND can still be on the previous
        display. Size the client inside the proposed outer rectangle. }
      Bounds:=PRect(LParam);
      Monitor.cbSize:=SizeOf(Monitor);
      if GetMonitorInfo(MonitorFromRect(Bounds, MONITOR_DEFAULTTONEAREST), @Monitor) AND
        IntersectRect(Client, Bounds^, Monitor.rcWork) then
        Bounds^:=Client;
    end;
    Exit(0);
  end;
  { Windows owns these presses, so the usual SDL mouse-down dispatch
    cannot dismiss popups before a caption drag, resize or system action. }
  case Msg of
    WM_NCLBUTTONDOWN, WM_NCRBUTTONDOWN, WM_NCMBUTTONDOWN, WM_NCXBUTTONDOWN,
    WM_NCLBUTTONDBLCLK, WM_NCRBUTTONDBLCLK, WM_NCMBUTTONDBLCLK, WM_NCXBUTTONDBLCLK:
      Frame.FBar.DismissPopups;
  end;
  if Frame.FIntegrated AND (Msg IN [WM_NCHITTEST, WM_NCMOUSEMOVE, WM_NCLBUTTONDOWN, WM_NCLBUTTONUP, WM_NCLBUTTONDBLCLK]) AND
    DwmDefWindowProc(Wnd, Msg, WParam, LParam, Result) then Exit;
  if Msg = WM_NCHITTEST then Exit(Frame.HitTest(LParam));
  if NOT Frame.FIntegrated then
  begin
    { HTMAXBUTTON enables Windows snap layouts. The press is non-client,
      so it never reaches SDL's normal title button handling. Capture until
      release and only commit the gesture if it ends on the same button. }
    if ((Msg = WM_NCLBUTTONDOWN) OR (Msg = WM_NCLBUTTONDBLCLK)) AND (WParam = HTMAXBUTTON) then
    begin
      SetCapture(Wnd);
      Frame.FMaxPressed:=GetCapture = Wnd;
      Frame.FBar.NativeHot:=gtpMaximize;
      Exit(0);
    end;
    if Frame.FMaxPressed then
    begin
      if (Msg = WM_CANCELMODE) OR (Msg = WM_CAPTURECHANGED) OR
        ((Msg = WM_ACTIVATE) AND (LoWord(WParam) = WA_INACTIVE)) then
        Frame.CancelMaxPress
      else if (Msg = WM_MOUSEMOVE) OR (Msg = WM_NCMOUSEMOVE) OR
        (Msg = WM_LBUTTONUP) OR (Msg = WM_NCLBUTTONUP) then
      begin
        OverMax:=Frame.HitTest(LParam, (Msg = WM_MOUSEMOVE) OR (Msg = WM_LBUTTONUP)) = HTMAXBUTTON;
        if OverMax then Frame.FBar.NativeHot:=gtpMaximize else Frame.FBar.NativeHot:=gtpClient;
        if (Msg = WM_LBUTTONUP) OR (Msg = WM_NCLBUTTONUP) then
        begin
          Frame.CancelMaxPress;
          if OverMax then
            if IsZoomed(Wnd) then PostMessage(Wnd, WM_SYSCOMMAND, SC_RESTORE, 0)
            else PostMessage(Wnd, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
        end;
        Exit(0);
      end;
    end;
    if (Msg = WM_NCMOUSEMOVE) AND (WParam = HTMAXBUTTON) then Frame.FBar.NativeHot:=gtpMaximize
    else if (Msg = WM_NCMOUSEMOVE) OR (Msg = WM_MOUSEMOVE) OR (Msg = WM_NCMOUSELEAVE) OR
      (Msg = WM_ACTIVATE) then Frame.FBar.NativeHot:=gtpClient;
  end;
  Result:=DispatchFrameMessage(Wnd, Msg, WParam, LParam);
end;

procedure TGuiWin32Frame.UpdateFrame;
begin
  SetWindowPos(FHandle, 0, 0, 0, 0, 0, SWP_NOMOVE OR SWP_NOSIZE OR SWP_NOZORDER OR SWP_NOACTIVATE OR SWP_FRAMECHANGED);
end;

function TGuiWin32Frame.Install(AWindow: PSDL_Window; ABar: TGuiTitleBar; AIntegrated: Boolean): Boolean;
var
  Wnd: HWND;
  Margins: TMargins;
begin
  Result:=False;
  Wnd:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(AWindow), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil));
  if (Wnd = 0) OR ((GetWindowLong(Wnd, GWL_STYLE) AND WS_CAPTION) = 0) then Exit;
  FWindow:=AWindow;
  FBar:=ABar;
  FIntegrated:=AIntegrated;
  FScaleX:=1;
  FScaleY:=1;
  if NOT InstallSubclass(Wnd, FrameProc, UINT_PTR(Self), DWORD_PTR(Self)) then Exit;
  FHandle:=Wnd;
  if FIntegrated then
  begin
    Margins:=Default(TMargins);
    Margins.cyTopHeight:=MulDiv(40, GetDpiForWindow(Wnd), 96);
    if DwmExtendFrameIntoClientArea(Wnd, Margins) < 0 then Exit;
    FHasDark:=DwmGetWindowAttribute(Wnd, DWMA_DARK, @FOriginalDark, SizeOf(BOOL)) >= 0;
    FDark:=FOriginalDark;
  end;
  UpdateFrame;
  Result:=True;
end;

function TGuiWin32Frame.SetBounds(X, Y, W, H: Integer; AMove: Boolean): Boolean;
var
  Flags: UINT;
begin
  { SDL adds a normal caption and resize margins for WS_OVERLAPPEDWINDOW.
    WM_NCCALCSIZE has already made the entire window our client area. }
  Flags:=SWP_NOZORDER OR SWP_NOACTIVATE;
  if NOT AMove then Flags:=Flags OR SWP_NOMOVE;
  Result:=(FHandle <> 0) AND SetWindowPos(FHandle, 0, X, Y, W, H, Flags);
end;

procedure TGuiWin32Frame.Sync(ARenderer: PSDL_Renderer);
var
  X, Y, Inset: Single;
  R: TRect;
  Dark: BOOL;
begin
  if FHandle = 0 then Exit;
  if SDL_RenderCoordinatesFromWindow(ARenderer, 0, 0, @FOffsetX, @FOffsetY) AND
    SDL_RenderCoordinatesFromWindow(ARenderer, 1, 1, @X, @Y) then
  begin
    FScaleX:=X - FOffsetX;
    FScaleY:=Y - FOffsetY;
  end;
  if NOT FIntegrated then Exit;
  Dark:=FBar.Style.BackgroundColor.G < 128;
  if FHasDark AND (Dark <> FDark) then
  begin
    FDark:=Dark;
    DwmSetWindowAttribute(FHandle, DWMA_DARK, @FDark, SizeOf(BOOL));
  end;
  Inset:=MulDiv(140, GetDpiForWindow(FHandle), 96);
  if (DwmGetWindowAttribute(FHandle, DWMWA_CAPTION_BUTTON_BOUNDS, @R, SizeOf(R)) >= 0) AND (R.Right > R.Left) then
    Inset:=Max(Inset, R.Right - R.Left);
  FBar.ConfigureFrame(False, True, Inset * FScaleX);
end;

destructor TGuiWin32Frame.Destroy;
var
  Margins: TMargins;
begin
  if FHandle <> 0 then
  begin
    CancelMaxPress;
    RemoveSubclass(FHandle, FrameProc, UINT_PTR(Self));
    if FIntegrated then
    begin
      Margins:=Default(TMargins);
      DwmExtendFrameIntoClientArea(FHandle, Margins);
      if FHasDark then DwmSetWindowAttribute(FHandle, DWMA_DARK, @FOriginalDark, SizeOf(BOOL));
    end;
    UpdateFrame;
  end;
  inherited;
end;
{$ENDIF}

end.
