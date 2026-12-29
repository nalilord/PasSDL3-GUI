unit PasSDL3.GUI.Window;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, IniFiles, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Controls.TitleBar, PasSDL3.GUI.Controls.Forms, PasSDL3.GUI.Controls.Dialogs;

type
  TGuiFrameStyle = (gfsNative, gfsIntegrated, gfsCustom);
  TGuiCloseQuery = procedure(var ACanClose: Boolean) of object;

  TGuiAppWindow = class
  private
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FHost: TGuiSDL3Host;
    FTitleBar, FOwnBar: TGuiTitleBar;
    FPlatformFrame: TObject;
    FOwnsWindow, FHitTest, FBorderChanged, FCloseRequested, FBorderless: Boolean;
    FButtons: TGuiDialogButtons;
    FStyle, FRequested: TGuiFrameStyle;
    FOnCloseQuery: TGuiCloseQuery;
    FScaleX, FScaleY, FOffsetX, FOffsetY: Single;
    FWidth, FHeight: Integer;
    FNormal: TGuiRect;
    FNormalScale: TGuiFloat;
    FAutoScale: Boolean;
    procedure SetAutoScale(AValue: Boolean);
    procedure UpdateScale;
    procedure SyncViewport;
    procedure RememberPosition;
    function GetRoot: TGuiControl;
    procedure InitFrame(AStyle: TGuiFrameStyle);
    procedure InstallFrame(AStyle: TGuiFrameStyle);
    procedure RemoveFrame;
    procedure ApplyBorder(AForm: TGuiForm);
    procedure SyncFrame;
    procedure Command(APart: TGuiTitlePart);
    procedure SwitchBar(ABar: TGuiTitleBar);
    procedure BarReleased(Sender: TObject);
  public
    constructor Create(const ATitle: String; AWidth, AHeight: Integer; AStyle: TGuiFrameStyle = gfsNative;
      AFlags: TSDL_WindowFlags = SDL_WINDOW_RESIZABLE);
    constructor Attach(ARenderer: PSDL_Renderer; AStyle: TGuiFrameStyle = gfsNative);
    destructor Destroy; override;
    { True when the client resize succeeds. A compositor can choose the
      position or constrain the size. SavePlacement uses the actual bounds. }
    function SetBounds(X, Y, W, H: Integer): Boolean;
    function SetMinimumSize(AWidth, AHeight: Integer): Boolean;
    { Lets the title bar of a form serve as the one of this window. ARoot is the
      bar or a control that holds it, usually a form from the XML loader. The bar
      stays where it is, so align the form to fill the window. Returns False when
      there is no title bar. The window returns to its own once the form is freed. }
    function UseTitleBar(ARoot: TGuiControl): Boolean;
    { Turns the window into the one that a form asks for: its size, title, frame,
      buttons and title bar. AForm fills the window and joins Root if it is not there
      yet. Any control will do, but only a TGuiForm has window settings. Call it
      before showing the window, and after setting a render scale. }
    procedure UseForm(AForm: TGuiControl);
    { Changes the decoration of the window. }
    procedure SetFrameStyle(AStyle: TGuiFrameStyle);
    procedure RequestClose;
    procedure SavePlacement(AIni: TCustomIniFile; const ASection: String);
    function RestorePlacement(AIni: TCustomIniFile; const ASection: String): Boolean;
    function ProcessEvent(const AEvent: TSDL_Event): Boolean;
    { After device loss, call with no argument for an owned window. For an
      attached window the application destroys and replaces the renderer. }
    function RecoverRenderer(AReplacement: PSDL_Renderer = nil): Boolean;
    procedure Render;
    property Window: PSDL_Window read FWindow;
    property Renderer: PSDL_Renderer read FRenderer;
    { Opt in after attaching fonts. Only an owned, full-window renderer
      without SDL logical presentation can follow the display automatically. }
    property AutoScale: Boolean read FAutoScale write SetAutoScale;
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
  FRenderer:=GuiCreateSDLRenderer(FWindow, nil);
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
begin
  FButtons:=[gdbMinimize, gdbMaximize, gdbClose];
  FHost:=TGuiSDL3Host.Create(FRenderer);
  Root.StyleClass:='Window';
  FRequested:=AStyle;
  FOwnBar:=TGuiTitleBar.Create;
  FTitleBar:=FOwnBar;
  Root.Add(FTitleBar);
  FTitleBar.Caption:=String(UTF8String(SDL_GetWindowTitle(FWindow)));
  FTitleBar.OnCommand:=Command;
  FTitleBar.Visible:=AStyle <> gfsNative;
  InstallFrame(AStyle);
  FHost.Context.UpdateLayout;
  RememberPosition;
end;

procedure TGuiAppWindow.InstallFrame(AStyle: TGuiFrameStyle);
var
  Flags: TSDL_WindowFlags;
begin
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
end;

procedure TGuiAppWindow.RemoveFrame;
begin
  FreeAndNil(FPlatformFrame);
  if FHitTest then SDL_SetWindowHitTest(FWindow, nil, nil);
  if FBorderChanged then SDL_SetWindowBordered(FWindow, True);
  FHitTest:=False;
  FBorderChanged:=False;
  FStyle:=gfsNative;
end;

procedure TGuiAppWindow.SetFrameStyle(AStyle: TGuiFrameStyle);
begin
  if AStyle = FRequested then Exit;
  RemoveFrame;
  FRequested:=AStyle;
  InstallFrame(AStyle);
  FOwnBar.Visible:=(FTitleBar = FOwnBar) AND (AStyle <> gfsNative);
  FHost.Context.UpdateLayout;
end;

procedure TGuiAppWindow.ApplyBorder(AForm: TGuiForm);
var
  Sizeable, Small: Boolean;
  Icons: TGuiDialogButtons;
begin
  if FBorderless AND (AForm.BorderStyle <> gfbNone) then
  begin
    SDL_SetWindowBordered(FWindow, True);
    FBorderless:=False;
  end;
  case AForm.Frame of
    gffNative: SetFrameStyle(gfsNative);
    gffIntegrated: SetFrameStyle(gfsIntegrated);
    gffCustom: SetFrameStyle(gfsCustom);
  end;
  if AForm.BorderStyle = gfbNone then
  begin
    SetFrameStyle(gfsNative);
    FBorderless:=SDL_SetWindowBordered(FWindow, False);
  end;
  Sizeable:=AForm.BorderStyle = gfbSizeable;
  Small:=AForm.BorderStyle IN [gfbDialog, gfbToolWindow];
  SDL_SetWindowResizable(FWindow, Sizeable);
  SDL_SetWindowAlwaysOnTop(FWindow, AForm.StayOnTop);
  Icons:=AForm.BorderIcons;
  if Small then Icons:=Icons * [gdbClose];
  if NOT Sizeable then Icons:=Icons - [gdbMaximize];
  FButtons:=Icons;
  FTitleBar.ShowParts(gdbMinimize IN Icons, gdbMaximize IN Icons, gdbClose IN Icons);
  {$IFDEF MSWINDOWS}
  if NOT FBorderless then
    GuiSetWindowButtons(FWindow, gdbMinimize IN Icons, gdbMaximize IN Icons, gdbClose IN Icons,
      AForm.BorderStyle = gfbDialog, AForm.BorderStyle = gfbToolWindow);
  {$ENDIF}
  FTitleBar.ConfigureFrame(FStyle = gfsCustom, Sizeable, 0);
  SyncFrame;
end;

procedure TGuiAppWindow.UseForm(AForm: TGuiControl);
var
  Size, Least: TGuiSize;
  Title: UTF8String;
  Bar, ScaleX, ScaleY, Density: Single;
  Area: TSDL_Rect;
  X, Y, W, H: Integer;
  Settings: TGuiForm;
begin
  if NOT Assigned(AForm) then raise EArgumentNilException.Create('A form is required');
  Size:=GuiSize(AForm.Bounds.Width, AForm.Bounds.Height);
  if Size.Width < 1 then Size.Width:=640;
  if Size.Height < 1 then Size.Height:=440;
  if AForm.Parent <> Root then Root.Add(AForm);
  Settings:=nil;
  if AForm IS TGuiForm then Settings:=TGuiForm(AForm);
  if AForm.Caption <> '' then
  begin
    Title:=UTF8String(AForm.Caption);
    SDL_SetWindowTitle(FWindow, PAnsiChar(Title));
    FOwnBar.Caption:=AForm.Caption;
  end;
  AForm.Align:=gaClient;
  if Assigned(Settings) then ApplyBorder(Settings);
  UseTitleBar(AForm);
  FHost.Context.UpdateLayout;

  { The form keeps its size below the title bar of the window. }
  Bar:=0;
  if FOwnBar.Visible then Bar:=FOwnBar.Bounds.Height;
  if NOT SDL_GetRenderScale(FRenderer, @ScaleX, @ScaleY) then
  begin
    ScaleX:=1;
    ScaleY:=1;
  end;
  Density:=SDL_GetWindowPixelDensity(FWindow);
  if Density <= 0 then Density:=1;
  ScaleX:=ScaleX / Density;
  ScaleY:=ScaleY / Density;
  Least:=GuiSize(AForm.MinWidth, AForm.MinHeight);
  if (Least.Width > 0) OR (Least.Height > 0) then
    SetMinimumSize(Round(Least.Width * ScaleX), Round((Least.Height + Bar) * ScaleY));
  W:=Round(Size.Width * ScaleX);
  H:=Round((Size.Height + Bar) * ScaleY);
  if NOT SDL_GetWindowPosition(FWindow, @X, @Y) then
  begin
    X:=0;
    Y:=0;
  end;
  if SDL_GetDisplayUsableBounds(SDL_GetDisplayForWindow(FWindow), @Area) then
  begin
    W:=Min(W, Area.w);
    H:=Min(H, Area.h);
    if NOT Assigned(Settings) OR (Settings.Position = gfpCenter) then
    begin
      X:=Area.x + (Area.w - W) DIV 2;
      Y:=Area.y + (Area.h - H) DIV 2;
    end;
  end;
  SetBounds(X, Y, W, H);
  if Assigned(Settings) then
    case Settings.WindowState of
      gdsMaximized: SDL_MaximizeWindow(FWindow);
      gdsMinimized: SDL_MinimizeWindow(FWindow);
    end;
  { The renderer learns the new size from the events of the window. }
  SDL_SyncWindow(FWindow);
  SDL_PumpEvents;
  SyncViewport;
end;

destructor TGuiAppWindow.Destroy;
begin
  { Without this the frame of the system shows for a moment while the own one goes away. }
  if FOwnsWindow AND Assigned(FWindow) then SDL_HideWindow(FWindow);
  if Assigned(FTitleBar) then FTitleBar.OnRelease:=nil;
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

procedure TGuiAppWindow.SwitchBar(ABar: TGuiTitleBar);
begin
  FTitleBar.OnCommand:=nil;
  FTitleBar.OnRelease:=nil;
  FTitleBar:=ABar;
  FTitleBar.OnCommand:=Command;
  if ABar <> FOwnBar then FTitleBar.OnRelease:=BarReleased;
  FOwnBar.Visible:=(ABar = FOwnBar) AND (FRequested <> gfsNative);
  FTitleBar.ShowParts(gdbMinimize IN FButtons, gdbMaximize IN FButtons, gdbClose IN FButtons);
  {$IFDEF MSWINDOWS}
  if Assigned(FPlatformFrame) then TGuiWin32Frame(FPlatformFrame).Bar:=ABar;
  {$ENDIF}
  FTitleBar.ConfigureFrame(FStyle = gfsCustom, (SDL_GetWindowFlags(FWindow) AND SDL_WINDOW_RESIZABLE) <> 0, 0);
  SyncFrame;
end;

procedure TGuiAppWindow.BarReleased(Sender: TObject);
begin
  if Sender = FTitleBar then SwitchBar(FOwnBar);
end;

function TGuiAppWindow.UseTitleBar(ARoot: TGuiControl): Boolean;
var
  Bar: TGuiTitleBar;
  Title: UTF8String;

  procedure Find(AControl: TGuiControl);
  var
    I: Integer;
  begin
    if AControl IS TGuiTitleBar then Bar:=TGuiTitleBar(AControl);
    I:=0;
    while NOT Assigned(Bar) AND (I < AControl.ChildCount) do
    begin
      Find(AControl.Children[I]);
      Inc(I);
    end;
  end;

begin
  Bar:=nil;
  if Assigned(ARoot) then Find(ARoot);
  Result:=Assigned(Bar);
  if NOT Result OR (Bar = FTitleBar) then Exit;
  if Bar.Caption = '' then Bar.Caption:=FTitleBar.Caption
  else
  begin
    Title:=UTF8String(Bar.Caption);
    SDL_SetWindowTitle(FWindow, PAnsiChar(Title));
  end;
  { The system frame shows the title already. }
  if (FRequested = gfsNative) AND NOT FBorderless then Bar.ShowTitle:=False;
  SwitchBar(Bar);
  FHost.Context.UpdateLayout;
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
    FOffsetX:=FOffsetX - FHost.ContentOffset.X;
    FOffsetY:=FOffsetY - FHost.ContentOffset.Y;
  end;
end;

procedure TGuiAppWindow.SetAutoScale(AValue: Boolean);
begin
  FAutoScale:=AValue AND FOwnsWindow;
  if FAutoScale then SyncViewport;
end;

procedure TGuiAppWindow.UpdateScale;
var
  Mode: TSDL_RendererLogicalPresentation;
  Scale: Single;
begin
  if NOT FAutoScale OR NOT Assigned(FRenderer) OR Assigned(SDL_GetRenderTarget(FRenderer)) OR SDL_RenderViewportSet(FRenderer) OR
    NOT SDL_GetRenderLogicalPresentation(FRenderer, nil, nil, @Mode) OR (Mode <> SDL_LOGICAL_PRESENTATION_DISABLED) then Exit;
  { Display scale includes pixel density. Do not multiply it by density again. }
  Scale:=SDL_GetWindowDisplayScale(FWindow);
  if (Scale <= 0) OR NOT SDL_SetRenderScale(FRenderer, Scale, Scale) then Exit;
  Scale:=EnsureRange(Scale, 1, 4);
  if Assigned(FHost.FontRenderer) then FHost.FontRenderer.RasterScale:=Scale;
  if Assigned(FHost.Canvas.Fonts) then FHost.Canvas.Fonts.SetRasterScale(Scale);
end;

procedure TGuiAppWindow.SyncViewport;
begin
  UpdateScale;
  FHost.SyncViewport;
  FHost.Context.UpdateLayout;
end;

procedure TGuiAppWindow.RememberPosition;
var
  X, Y, W, H: Integer;
begin
  if (SDL_GetWindowFlags(FWindow) AND (SDL_WINDOW_MINIMIZED OR SDL_WINDOW_MAXIMIZED OR SDL_WINDOW_FULLSCREEN)) <> 0 then Exit;
  if NOT SDL_GetWindowSize(FWindow, @W, @H) OR (W <= 0) OR (H <= 0) then Exit;
  if NOT SDL_GetWindowPosition(FWindow, @X, @Y) then
  begin
    X:=Round(FNormal.Left);
    Y:=Round(FNormal.Top);
  end;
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
  begin
    { Wayland controls absolute placement. A failed move must never skip the resize. }
    SDL_SetWindowPosition(FWindow, X, Y);
    Result:=SDL_SetWindowSize(FWindow, W, H);
    if Result then SDL_SyncWindow(FWindow);
  end;
  if Result then
  begin
    SyncFrame;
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
  if FAutoScale AND NOT FHost.RendererLost AND (AEvent.type_ = SDL_EVENT_DID_ENTER_FOREGROUND) then UpdateScale;
  if FAutoScale AND FHost.ReadyToRender AND (AEvent.window.windowID = SDL_GetWindowID(FWindow)) then
    case AEvent.type_ of
      SDL_EVENT_WINDOW_RESIZED, SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED, SDL_EVENT_WINDOW_DISPLAY_CHANGED,
      SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED: UpdateScale;
    end;
  Result:=FHost.ProcessEvent(AEvent);
  if FHost.ReadyToRender AND (AEvent.type_ >= SDL_EVENT_WINDOW_FIRST) AND (AEvent.type_ <= SDL_EVENT_WINDOW_LAST) AND
    (AEvent.window.windowID = SDL_GetWindowID(FWindow)) then
  begin
    SyncFrame;
    if (AEvent.type_ = SDL_EVENT_WINDOW_MOVED) OR (AEvent.type_ = SDL_EVENT_WINDOW_RESIZED) then RememberPosition;
  end;
end;

function TGuiAppWindow.RecoverRenderer(AReplacement: PSDL_Renderer): Boolean;
begin
  Result:=False;
  if NOT FHost.RendererLost OR FHost.Terminating OR FHost.Suspended then Exit;
  if FOwnsWindow then
  begin
    if Assigned(AReplacement) then Exit;
    if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
    FRenderer:=GuiCreateSDLRenderer(FWindow, nil);
    if NOT Assigned(FRenderer) then Exit;
    UpdateScale;
  end
  else
  begin
    if NOT Assigned(AReplacement) OR (SDL_GetRenderWindow(AReplacement) <> FWindow) then Exit;
    FRenderer:=AReplacement;
  end;
  Result:=FHost.ReattachRenderer(FRenderer);
  if Result then SyncFrame;
end;

procedure TGuiAppWindow.Render;
begin
  if NOT FHost.ReadyToRender then Exit;
  SyncFrame;
  FHost.Render;
end;

end.
