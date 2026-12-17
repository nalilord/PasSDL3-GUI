unit PasSDL3.GUI.Window;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, IniFiles, SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Controls.TitleBar;

type
  TGuiFrameStyle = (gfsNative, gfsIntegrated, gfsCustom);
  TGuiCloseQuery = procedure(var ACanClose: Boolean) of object;

  TGuiAppWindow = class
  private
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FHost: TGuiSDL3Host;
    FTitleBar: TGuiTitleBar;
    FPlatformFrame: TObject;
    FOwnsWindow, FHitTest, FBorderChanged, FCloseRequested: Boolean;
    FStyle: TGuiFrameStyle;
    FOnCloseQuery: TGuiCloseQuery;
    FScaleX, FScaleY, FOffsetX, FOffsetY: Single;
    FWidth, FHeight: Integer;
    FNormal: TGuiRect;
    FNormalScale: TGuiFloat;
    procedure SyncViewport;
    procedure RememberPosition;
    function GetRoot: TGuiControl;
    procedure InitFrame(AStyle: TGuiFrameStyle);
    procedure SyncFrame;
    procedure Command(APart: TGuiTitlePart);
  public
    constructor Create(const ATitle: String; AWidth, AHeight: Integer; AStyle: TGuiFrameStyle = gfsNative;
      AFlags: TSDL_WindowFlags = SDL_WINDOW_RESIZABLE);
    constructor Attach(ARenderer: PSDL_Renderer; AStyle: TGuiFrameStyle = gfsNative);
    destructor Destroy; override;
    function SetBounds(X, Y, W, H: Integer): Boolean;
    function SetMinimumSize(AWidth, AHeight: Integer): Boolean;
    procedure RequestClose;
    procedure SavePlacement(AIni: TCustomIniFile; const ASection: String);
    function RestorePlacement(AIni: TCustomIniFile; const ASection: String): Boolean;
    function ProcessEvent(const AEvent: TSDL_Event): Boolean;
    procedure Render;
    property Window: PSDL_Window read FWindow;
    property Renderer: PSDL_Renderer read FRenderer;
    property Host: TGuiSDL3Host read FHost;
    property Root: TGuiControl read GetRoot;
    property TitleBar: TGuiTitleBar read FTitleBar;
    property FrameStyle: TGuiFrameStyle read FStyle;
    property CloseRequested: Boolean read FCloseRequested;
    property OnCloseQuery: TGuiCloseQuery read FOnCloseQuery write FOnCloseQuery;
  end;

implementation

uses PasSDL3.GUI.Classic, PasSDL3.GUI.Host.SDL3.Desktop{$IFDEF MSWINDOWS}, PasSDL3.GUI.Window.Win32{$ENDIF};

function WindowHitTest(AWindow: PSDL_Window; APoint: PSDL_Point; AData: Pointer): TSDL_HitTestResult; cdecl;
var
  App: TGuiAppWindow;
  Left, Right, Top, Bottom: Boolean;
  EdgeX, EdgeY: Integer;
  P: TGuiPoint;
begin
  Result:=SDL_HITTEST_NORMAL;
  App:=TGuiAppWindow(AData);
  if (App.FWidth <= 0) OR (App.FHeight <= 0) then Exit;
  if NOT App.TitleBar.Maximized AND ((SDL_GetWindowFlags(AWindow) AND SDL_WINDOW_RESIZABLE) <> 0) then
  begin
    EdgeX:=6;
    EdgeY:=6;
    if App.TitleBar.Style.ClassicEdges AND (App.FScaleX > 0) AND (App.FScaleY > 0) then
    begin
      EdgeX:=Max(1, Round(GuiClassicFrameSize / App.FScaleX));
      EdgeY:=Max(1, Round(GuiClassicFrameSize / App.FScaleY));
    end;
    Left:=APoint.x < EdgeX;
    Top:=APoint.y < EdgeY;
    Right:=APoint.x >= App.FWidth - EdgeX;
    Bottom:=APoint.y >= App.FHeight - EdgeY;
    if Top AND Left then Exit(SDL_HITTEST_RESIZE_TOPLEFT);
    if Top AND Right then Exit(SDL_HITTEST_RESIZE_TOPRIGHT);
    if Bottom AND Left then Exit(SDL_HITTEST_RESIZE_BOTTOMLEFT);
    if Bottom AND Right then Exit(SDL_HITTEST_RESIZE_BOTTOMRIGHT);
    if Top then Exit(SDL_HITTEST_RESIZE_TOP);
    if Bottom then Exit(SDL_HITTEST_RESIZE_BOTTOM);
    if Left then Exit(SDL_HITTEST_RESIZE_LEFT);
    if Right then Exit(SDL_HITTEST_RESIZE_RIGHT);
  end;
  P:=GuiPoint(App.FOffsetX + APoint.x * App.FScaleX, App.FOffsetY + APoint.y * App.FScaleY);
  if App.TitleBar.PartAt(P) = gtpDrag then Result:=SDL_HITTEST_DRAGGABLE;
end;

constructor TGuiAppWindow.Create(const ATitle: String; AWidth, AHeight: Integer; AStyle: TGuiFrameStyle; AFlags: TSDL_WindowFlags);
var
  Title: UTF8String;
begin
  inherited Create;
  FOwnsWindow:=True;
  Title:=UTF8String(ATitle);
  FWindow:=SDL_CreateWindow(PAnsiChar(Title), AWidth, AHeight, AFlags OR SDL_WINDOW_HIDDEN);
  if NOT Assigned(FWindow) then raise Exception.Create(String(SDL_GetError));
  FRenderer:=SDL_CreateRenderer(FWindow, nil);
  if NOT Assigned(FRenderer) then raise Exception.Create(String(SDL_GetError));
  InitFrame(AStyle);
  {$IFDEF MSWINDOWS}
  if Assigned(FPlatformFrame) AND ((AFlags AND (SDL_WINDOW_MAXIMIZED OR SDL_WINDOW_FULLSCREEN)) = 0) then
  begin
    { Removing non-client chrome can enlarge the initial client area. }
    TGuiWin32Frame(FPlatformFrame).SetBounds(0, 0, AWidth, AHeight, False);
    SyncViewport;
    RememberPosition;
  end;
  {$ENDIF}
  if (AFlags AND SDL_WINDOW_HIDDEN) = 0 then SDL_ShowWindow(FWindow);
end;

constructor TGuiAppWindow.Attach(ARenderer: PSDL_Renderer; AStyle: TGuiFrameStyle);
begin
  inherited Create;
  FRenderer:=ARenderer;
  if Assigned(ARenderer) then FWindow:=SDL_GetRenderWindow(ARenderer);
  if NOT Assigned(FWindow) then raise EArgumentException.Create('A window-backed SDL renderer is required');
  InitFrame(AStyle);
end;

function TGuiAppWindow.GetRoot: TGuiControl;
begin
  Result:=FHost.Context.Root;
end;

procedure TGuiAppWindow.InitFrame(AStyle: TGuiFrameStyle);
var
  Flags: TSDL_WindowFlags;
begin
  FHost:=TGuiSDL3Host.Create(FRenderer);
  Root.StyleClass:='Window';
  FTitleBar:=TGuiTitleBar.Create;
  Root.Add(FTitleBar);
  FTitleBar.Caption:=String(UTF8String(SDL_GetWindowTitle(FWindow)));
  FTitleBar.OnCommand:=Command;
  FTitleBar.Visible:=AStyle <> gfsNative;
  Flags:=SDL_GetWindowFlags(FWindow);
  if (AStyle <> gfsNative) AND ((Flags AND SDL_WINDOW_FULLSCREEN) = 0) then
  begin
    {$IFDEF MSWINDOWS}
    FPlatformFrame:=TGuiWin32Frame.Create;
    if TGuiWin32Frame(FPlatformFrame).Install(FWindow, FTitleBar, AStyle = gfsIntegrated) then FStyle:=AStyle
    else FreeAndNil(FPlatformFrame);
    {$ELSE}
    if (AStyle = gfsCustom) AND FOwnsWindow then
    begin
      FHitTest:=SDL_SetWindowHitTest(FWindow, WindowHitTest, Self);
      if FHitTest then
      begin
        FBorderChanged:=(Flags AND SDL_WINDOW_BORDERLESS) = 0;
        if NOT FBorderChanged OR SDL_SetWindowBordered(FWindow, False) then FStyle:=gfsCustom
        else
        begin
          SDL_SetWindowHitTest(FWindow, nil, nil);
          FHitTest:=False;
          FBorderChanged:=False;
        end;
      end;
    end;
    {$ENDIF}
  end;
  FTitleBar.ConfigureFrame(FStyle = gfsCustom, (Flags AND SDL_WINDOW_RESIZABLE) <> 0, 0);
  SyncFrame;
  FHost.Context.UpdateLayout;
  RememberPosition;
end;

destructor TGuiAppWindow.Destroy;
begin
  FPlatformFrame.Free;
  if FHitTest then SDL_SetWindowHitTest(FWindow, nil, nil);
  if FBorderChanged then SDL_SetWindowBordered(FWindow, True);
  FHost.Free;
  if FOwnsWindow then
  begin
    if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
    if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  end;
  inherited;
end;

procedure TGuiAppWindow.SyncFrame;
var
  Flags: TSDL_WindowFlags;
  X, Y: Single;
begin
  Flags:=SDL_GetWindowFlags(FWindow);
  FTitleBar.Active:=(Flags AND SDL_WINDOW_INPUT_FOCUS) <> 0;
  FTitleBar.Maximized:=(Flags AND SDL_WINDOW_MAXIMIZED) <> 0;
  {$IFDEF MSWINDOWS}
  if Assigned(FPlatformFrame) then TGuiWin32Frame(FPlatformFrame).Sync(FRenderer);
  {$ENDIF}
  if NOT FHitTest then Exit;
  SDL_GetWindowSize(FWindow, @FWidth, @FHeight);
  if SDL_RenderCoordinatesFromWindow(FRenderer, 0, 0, @FOffsetX, @FOffsetY) AND
    SDL_RenderCoordinatesFromWindow(FRenderer, 1, 1, @X, @Y) then
  begin
    FScaleX:=X - FOffsetX;
    FScaleY:=Y - FOffsetY;
  end;
end;

procedure TGuiAppWindow.SyncViewport;
var
  Viewport: TSDL_Rect;
begin
  if SDL_GetRenderViewport(FRenderer, @Viewport) then FHost.Resize(Viewport.w, Viewport.h);
  FHost.Context.UpdateLayout;
end;

procedure TGuiAppWindow.RememberPosition;
var
  X, Y, W, H: Integer;
begin
  if (SDL_GetWindowFlags(FWindow) AND (SDL_WINDOW_MINIMIZED OR SDL_WINDOW_MAXIMIZED OR SDL_WINDOW_FULLSCREEN)) <> 0 then Exit;
  if NOT SDL_GetWindowPosition(FWindow, @X, @Y) OR NOT SDL_GetWindowSize(FWindow, @W, @H) then Exit;
  FNormal:=GuiRect(X, Y, W, H);
  FNormalScale:=SDL_GetDisplayContentScale(SDL_GetDisplayForWindow(FWindow));
  if FNormalScale <= 0 then FNormalScale:=1;
end;

procedure TGuiAppWindow.SavePlacement(AIni: TCustomIniFile; const ASection: String);
begin
  RememberPosition;
  if FNormal.Width <= 0 then Exit;
  AIni.WriteInteger(ASection, 'X', Round(FNormal.Left));
  AIni.WriteInteger(ASection, 'Y', Round(FNormal.Top));
  AIni.WriteInteger(ASection, 'Width', Round(FNormal.Width));
  AIni.WriteInteger(ASection, 'Height', Round(FNormal.Height));
  AIni.WriteInteger(ASection, 'Scale', Round(FNormalScale * 1000));
  AIni.WriteBool(ASection, 'Maximized', (SDL_GetWindowFlags(FWindow) AND SDL_WINDOW_MAXIMIZED) <> 0);
end;

function TGuiAppWindow.RestorePlacement(AIni: TCustomIniFile; const ASection: String): Boolean;
var
  Saved, R: TGuiRect;
  Scale, Previous: TGuiFloat;
begin
  Result:=False;
  Saved:=GuiRect(AIni.ReadInteger(ASection, 'X', 0), AIni.ReadInteger(ASection, 'Y', 0),
    AIni.ReadInteger(ASection, 'Width', 0), AIni.ReadInteger(ASection, 'Height', 0));
  Previous:=AIni.ReadInteger(ASection, 'Scale', 1000) / 1000;
  if (Previous < 0.1) OR (Previous > 16) OR (Saved.Width < 1) OR (Saved.Height < 1) OR
    NOT GuiRecoverSDLBounds(Saved, Previous, R, Scale) then Exit;
  if NOT SetBounds(Round(R.Left), Round(R.Top), Round(R.Width), Round(R.Height)) then Exit;
  FNormal:=R;
  FNormalScale:=Scale;
  if AIni.ReadBool(ASection, 'Maximized', False) then SDL_MaximizeWindow(FWindow);
  Result:=True;
end;

function TGuiAppWindow.SetBounds(X, Y, W, H: Integer): Boolean;
begin
  if (W <= 0) OR (H <= 0) then Exit(False);
  {$IFDEF MSWINDOWS}
  if Assigned(FPlatformFrame) then
    Result:=TGuiWin32Frame(FPlatformFrame).SetBounds(X, Y, W, H, True)
  else
  {$ENDIF}
    Result:=SDL_SetWindowPosition(FWindow, X, Y) AND SDL_SetWindowSize(FWindow, W, H);
  if Result then
  begin
    SyncViewport;
    RememberPosition;
  end;
end;

function TGuiAppWindow.SetMinimumSize(AWidth, AHeight: Integer): Boolean;
{$IFDEF MSWINDOWS}
var
  W, H: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if Assigned(FPlatformFrame) AND ((SDL_GetWindowFlags(FWindow) AND (SDL_WINDOW_MINIMIZED OR SDL_WINDOW_MAXIMIZED OR SDL_WINDOW_FULLSCREEN)) = 0)
    AND SDL_GetWindowSize(FWindow, @W, @H) then
  begin
    Result:=SDL_SetWindowMinimumSize(FWindow, AWidth, AHeight);
    if Result then Result:=TGuiWin32Frame(FPlatformFrame).SetBounds(0, 0, Max(W, AWidth), Max(H, AHeight), False);
    SyncViewport;
    Exit;
  end;
  {$ENDIF}
  Result:=SDL_SetWindowMinimumSize(FWindow, AWidth, AHeight);
end;

procedure TGuiAppWindow.RequestClose;
var
  Allow: Boolean;
begin
  if FCloseRequested then Exit;
  Allow:=True;
  if Assigned(FOnCloseQuery) then FOnCloseQuery(Allow);
  FCloseRequested:=Allow;
end;

procedure TGuiAppWindow.Command(APart: TGuiTitlePart);
begin
  case APart of
    gtpClose: RequestClose;
    gtpMinimize: SDL_MinimizeWindow(FWindow);
    gtpMaximize:
      if FTitleBar.Maximized then SDL_RestoreWindow(FWindow)
      else SDL_MaximizeWindow(FWindow);
  end;
end;

function TGuiAppWindow.ProcessEvent(const AEvent: TSDL_Event): Boolean;
begin
  if (AEvent.type_ = SDL_EVENT_QUIT) OR ((AEvent.type_ = SDL_EVENT_WINDOW_CLOSE_REQUESTED) AND
    (AEvent.window.windowID = SDL_GetWindowID(FWindow))) then
  begin
    RequestClose;
    Exit(True);
  end;
  Result:=FHost.ProcessEvent(AEvent);
  if (AEvent.type_ >= SDL_EVENT_WINDOW_FIRST) AND (AEvent.type_ <= SDL_EVENT_WINDOW_LAST) AND
    (AEvent.window.windowID = SDL_GetWindowID(FWindow)) then
  begin
    SyncFrame;
    if (AEvent.type_ = SDL_EVENT_WINDOW_MOVED) OR (AEvent.type_ = SDL_EVENT_WINDOW_RESIZED) then RememberPosition;
  end;
end;

procedure TGuiAppWindow.Render;
begin
  SyncFrame;
  FHost.Render;
end;

end.
