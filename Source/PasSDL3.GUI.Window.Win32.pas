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
    FIntegrated: Boolean;
    FBar: TGuiTitleBar;
    FScaleX, FScaleY, FOffsetX, FOffsetY: Single;
    FDark, FOriginalDark: BOOL;
    FHasDark: Boolean;
    function HitTest(ALParam: LPARAM): LRESULT;
    procedure UpdateFrame;
  public
    function Install(AWindow: PSDL_Window; ABar: TGuiTitleBar; AIntegrated: Boolean): Boolean;
    function SetBounds(X, Y, W, H: Integer; AMove: Boolean): Boolean;
    procedure Sync(ARenderer: PSDL_Renderer);
    destructor Destroy; override;
  end;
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

function TGuiWin32Frame.HitTest(ALParam: LPARAM): LRESULT;
var
  P: TPoint;
  R: TRect;
  Part: TGuiTitlePart;
  EdgeX, EdgeY: Integer;
begin
  P.X:=SmallInt(Word(ALParam AND $FFFF));
  P.Y:=SmallInt(Word((ALParam SHR 16) AND $FFFF));
  ScreenToClient(FHandle, P);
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

function FrameProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM; ID: UINT_PTR; Data: DWORD_PTR): LRESULT; stdcall;
var
  Frame: TGuiWin32Frame;
  Monitor: TMonitorInfo;
  Bounds: PRect;
begin
  Frame:=TGuiWin32Frame(Data);
  if Msg = WM_NCDESTROY then
  begin
    RemoveSubclass(Wnd, FrameProc, ID);
    Frame.FHandle:=0;
    Exit(NextProc(Wnd, Msg, WParam, LParam));
  end;
  if (Msg = WM_NCCALCSIZE) AND (WParam <> 0) then
  begin
    if IsZoomed(Wnd) then
    begin
      Bounds:=PRect(LParam);
      Monitor.cbSize:=SizeOf(Monitor);
      if GetMonitorInfo(MonitorFromWindow(Wnd, MONITOR_DEFAULTTONEAREST), @Monitor) then
        Bounds^:=Monitor.rcWork;
    end;
    Exit(0);
  end;
  if Frame.FIntegrated AND (Msg IN [WM_NCHITTEST, WM_NCMOUSEMOVE, WM_NCLBUTTONDOWN, WM_NCLBUTTONUP, WM_NCLBUTTONDBLCLK]) AND
    DwmDefWindowProc(Wnd, Msg, WParam, LParam, Result) then Exit;
  if Msg = WM_NCHITTEST then Exit(Frame.HitTest(LParam));
  if NOT Frame.FIntegrated then
  begin
    if (Msg = WM_NCMOUSEMOVE) AND (WParam = HTMAXBUTTON) then Frame.FBar.NativeHot:=gtpMaximize
    else if (Msg = WM_NCMOUSEMOVE) OR (Msg = WM_MOUSEMOVE) OR (Msg = WM_NCMOUSELEAVE) OR
      (Msg = WM_ACTIVATE) then Frame.FBar.NativeHot:=gtpClient;
  end;
  Result:=NextProc(Wnd, Msg, WParam, LParam);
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
