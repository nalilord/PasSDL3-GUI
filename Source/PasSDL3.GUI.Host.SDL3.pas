unit PasSDL3.GUI.Host.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SDL3,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Diagnostics,
  PasSDL3.GUI.Theme,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Context,
  PasSDL3.GUI.Controls.Dialogs,
  PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Input.SDL3,
  PasSDL3.GUI.Renderer.SDL3,
  PasSDL3.GUI.Fonts.SDLTTF;

type
  TGuiWin11Mode = (gwmLight, gwmDark, gwmSystem);
  TGuiWin11ThemeEvent = procedure(const ATheme: TGuiTheme) of object;

  TGuiSDL3Host = class
  private
    FFollowSystemTheme, FDarkFallback: Boolean;
    FThemeDensity: TGuiThemeDensity;
    FOnWin11ThemeChanged: TGuiWin11ThemeEvent;
    FStats: TGuiFrameStats;
    FProfiling: Boolean;
    FDesktopWindows: TList;
    FPreviousFloat: TGuiDesktopFloatEvent;
    FContext: TGuiContext;
    FCanvas: TGuiSDL3Canvas;
    FOwnsContext: Boolean;
    FWindow: PSDL_Window;
    FGamepads: array of PSDL_Gamepad;
    FManageTextInput: Boolean;
    { Identity only; never dereferenced after a control may have been destroyed. }
    FTextInputControl: TGuiControl;
    FTextInputFocusRevision: UInt64;
    FCompositionCancellationRevision: UInt64;
    FManageMouseCursor: Boolean;
    FTouchActive: Boolean;
    FTouchDevice: TSDL_TouchID;
    FTouchFinger: TSDL_FingerID;
    FCursors: array[TGuiMouseCursor] of PSDL_Cursor;
    FCursorTried: array[TGuiMouseCursor] of Boolean;
    function RequestDesktop(AControl: TGuiControl; const AOrigin: TGuiPoint): Boolean;
    function OpenDesktop(ADialog: TGuiDialog; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
    procedure CollectDesktopWindows;
    procedure RenderFrame(const ARegion: TGuiRect; APartial: Boolean);
    procedure SyncMouseCursor;
    procedure SyncTextInput;
    procedure OpenGamepad(AID: TSDL_JoystickID);
    procedure CloseGamepad(AID: TSDL_JoystickID);
    procedure SyncSize;
    function GetFontRenderer: TGuiSDLTTFFontRenderer;
    procedure SetFontRenderer(AValue: TGuiSDLTTFFontRenderer);
  public
    constructor Create(ARenderer: PSDL_Renderer; AContext: TGuiContext = nil);
    destructor Destroy; override;
    function FloatOnDesktop(ADialog: TGuiDialog; const ADesktopPosition: TGuiPoint): Boolean;
    function DesktopWindowFor(ADialog: TGuiDialog): PSDL_Window;
    function ContextForWindow(AWindow: PSDL_Window): TGuiContext;
    function WantsMouse(AWindow: PSDL_Window = nil): Boolean;
    function WantsKeyboard(AWindow: PSDL_Window = nil): Boolean;
    function WantsTextInput(AWindow: PSDL_Window = nil): Boolean;
    procedure ApplyTheme(const ATheme: TGuiTheme);
    procedure UseWin11Theme(AMode: TGuiWin11Mode; ADensity: TGuiThemeDensity = gtdComfortable; ADarkFallback: Boolean = False);
    property FollowSystemTheme: Boolean read FFollowSystemTheme;
    property OnWin11ThemeChanged: TGuiWin11ThemeEvent read FOnWin11ThemeChanged write FOnWin11ThemeChanged;
    procedure CancelInput;
    function ProcessEvent(const ASdlEvent: TSDL_Event): Boolean;
    procedure Resize(AWidth, AHeight: TGuiFloat);
    procedure Render;
    procedure RenderRegion(const ARegion: TGuiRect);
    property Profiling: Boolean read FProfiling write FProfiling;
    property FrameStats: TGuiFrameStats read FStats;
    property Context: TGuiContext read FContext;
    property Canvas: TGuiSDL3Canvas read FCanvas;
    property FontRenderer: TGuiSDLTTFFontRenderer read GetFontRenderer write SetFontRenderer;
    property ManageTextInput: Boolean read FManageTextInput write FManageTextInput;
    property ManageMouseCursor: Boolean read FManageMouseCursor write FManageMouseCursor;
  end;

function GuiResolveWin11Theme(AMode: TGuiWin11Mode; ASystemTheme: TSDL_SystemTheme;
  ADensity: TGuiThemeDensity = gtdComfortable; ADarkFallback: Boolean = False): TGuiTheme;

implementation

uses Math, SysUtils, PasSDL3.GUI.Host.SDL3.Desktop;

function GuiResolveWin11Theme(AMode: TGuiWin11Mode; ASystemTheme: TSDL_SystemTheme;
  ADensity: TGuiThemeDensity; ADarkFallback: Boolean): TGuiTheme;
var
  Dark: Boolean;
begin
  Dark:=AMode = gwmDark;
  if AMode = gwmSystem then
    Dark:=(ASystemTheme = SDL_SYSTEM_THEME_DARK) OR ((ASystemTheme = SDL_SYSTEM_THEME_UNKNOWN) AND ADarkFallback);
  if Dark then Result:=GuiWin11DarkTheme(ADensity) else Result:=GuiWin11LightTheme(ADensity);
end;

procedure TGuiSDL3Host.ApplyTheme(const ATheme: TGuiTheme);
var
  I: Integer;
  Peer: TGuiSDLDesktopWindow;
  procedure ApplyContext(AContext: TGuiContext);
  var
    Layer: TGuiLayerKind;
    Index: Integer;
    Container: TGuiControl;
  begin
    AContext.TooltipStyle:=GuiThemeStyle(ATheme, gtrCard);
    AContext.UseTooltipStyle:=True;
    for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
    begin
      Container:=AContext.Layers[Layer];
      { Keep the transparent overlay roots intact. }
      if Layer = glkWorld then GuiApplyTheme(Container, ATheme)
      else
        for Index:=0 to Container.ChildCount - 1 do GuiApplyTheme(Container.Children[Index], ATheme);
      Container.InvalidateLayout;
    end;
  end;
begin
  FFollowSystemTheme:=False;
  ApplyContext(FContext);
  for I:=0 to FDesktopWindows.Count - 1 do
  begin
    Peer:=TGuiSDLDesktopWindow(FDesktopWindows[I]);
    if NOT Assigned(Peer.Dialog) then Continue;
    ApplyContext(Peer.DesktopContext);
    Peer.Dialog.InvalidateDesktop;
  end;
end;

procedure TGuiSDL3Host.UseWin11Theme(AMode: TGuiWin11Mode; ADensity: TGuiThemeDensity; ADarkFallback: Boolean);
var
  Theme: TGuiTheme;
begin
  Theme:=GuiResolveWin11Theme(AMode, SDL_GetSystemTheme, ADensity, ADarkFallback);
  ApplyTheme(Theme);
  FThemeDensity:=ADensity;
  FDarkFallback:=ADarkFallback;
  FFollowSystemTheme:=AMode = gwmSystem;
  if Assigned(FOnWin11ThemeChanged) then FOnWin11ThemeChanged(Theme);
end;

function RenderClockNS: UInt64;
begin
  Result:=SDL_GetTicksNS;
end;

function TGuiSDL3Host.GetFontRenderer: TGuiSDLTTFFontRenderer;
begin
  Result:=FCanvas.FontRenderer;
end;

procedure TGuiSDL3Host.SetFontRenderer(AValue: TGuiSDLTTFFontRenderer);
begin
  FCanvas.FontRenderer:=AValue;
end;

constructor TGuiSDL3Host.Create(ARenderer: PSDL_Renderer; AContext: TGuiContext);
var
  IDs, ID: PSDL_JoystickID;
  Count, I: Integer;
begin
  inherited Create;

  FStats:=TGuiFrameStats.Create(RenderClockNS);
  FDesktopWindows:=TList.Create;
  FOwnsContext:=NOT Assigned(AContext);
  if Assigned(AContext) then
    FContext:=AContext
  else
    FContext:=TGuiContext.Create;

  FCanvas:=TGuiSDL3Canvas.Create(ARenderer);
  FWindow:=SDL_GetRenderWindow(ARenderer);
  FPreviousFloat:=FContext.OnDesktopFloat;
  FContext.OnDesktopFloat:=RequestDesktop;
  FManageTextInput:=True;
  FManageMouseCursor:=True;
  SyncSize;
  IDs:=SDL_GetGamepads(@Count);
  try
    ID:=IDs;
    for I:=0 to Count - 1 do
    begin
      OpenGamepad(ID^);
      Inc(ID);
    end;
  finally
    SDL_free(IDs);
  end;
end;

function TGuiSDL3Host.RequestDesktop(AControl: TGuiControl; const AOrigin: TGuiPoint): Boolean;
var
  X, Y: Integer;
  WX, WY: Single;
  Offset: TGuiPoint;
  StartAlign: TGuiAlign;
  StartBounds: TGuiRect;
  Dialog: TGuiDialog;
  Continuing: Boolean;
begin
  Result:=False;
  if NOT (AControl IS TGuiDialog) OR NOT Assigned(FWindow) then Exit;
  if NOT SDL_GetWindowPosition(FWindow, @X, @Y) then
  begin
    if String(SDL_GetCurrentVideoDriver) <> 'wayland' then Exit;
    X:=0;
    Y:=0;
  end;
  Dialog:=TGuiDialog(AControl);
  Continuing:=Dialog.GetWorkspaceDrag(StartAlign, StartBounds, Offset);
  { Finger events are normalized against their originating window through
    release. Let that path finish before changing contexts. }
  if Continuing AND FTouchActive then Exit;
  if NOT Continuing then Offset:=GuiPoint(0, 0);
  { Convert the grab point, then subtract the offset in the new window's
    local units. The host can have a different logical render scale. }
  if NOT SDL_RenderCoordinatesToWindow(FCanvas.Renderer, AOrigin.X + Offset.X, AOrigin.Y + Offset.Y, @WX, @WY) then Exit;
  Result:=OpenDesktop(Dialog, GuiPoint(X + WX - Offset.X, Y + WY - Offset.Y), Continuing);
  if Result AND Continuing then FContext.ClearHover;
end;

function TGuiSDL3Host.FloatOnDesktop(ADialog: TGuiDialog; const ADesktopPosition: TGuiPoint): Boolean;
begin
  Result:=OpenDesktop(ADialog, ADesktopPosition, False);
end;

function TGuiSDL3Host.OpenDesktop(ADialog: TGuiDialog; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
var
  Peer: TGuiSDLDesktopWindow;
begin
  Result:=False;
  if NOT Assigned(FWindow) OR NOT Assigned(ADialog) OR NOT Assigned(ADialog.Parent) OR
    NOT ADialog.HasContext(FContext) OR (ADialog.FloatScope <> gtfsDesktop) OR ADialog.DesktopFloating OR
    NOT ADialog.Visible OR NOT ADialog.Enabled then Exit;
  if NOT (ADialog IS TGuiToolWindow) AND ((ADialog.WindowMode = gdwmEmbedded) OR
    (ADialog.Align <> gaNone) OR (ADialog.WindowState <> gdsNormal)) then Exit;
  if NOT FContext.AllowsModalInput(ADialog) then Exit;
  Peer:=TGuiSDLDesktopWindow.Create(FCanvas, FContext);
  try
    if NOT Peer.Open(ADialog, APosition, AContinueDrag) then Exit;
    FDesktopWindows.Add(Peer);
    Peer:=nil;
    Result:=True;
  finally
    Peer.Free;
  end;
end;

function TGuiSDL3Host.DesktopWindowFor(ADialog: TGuiDialog): PSDL_Window;
var
  I: Integer;
  Peer: TGuiSDLDesktopWindow;
begin
  Result:=nil;
  if NOT Assigned(ADialog) then Exit;
  for I:=0 to FDesktopWindows.Count - 1 do
  begin
    Peer:=TGuiSDLDesktopWindow(FDesktopWindows[I]);
    if Peer.Dialog = ADialog then Exit(Peer.Window);
  end;
end;

procedure TGuiSDL3Host.CollectDesktopWindows;
var
  I: Integer;
  Peer: TGuiSDLDesktopWindow;
begin
  for I:=FDesktopWindows.Count - 1 downto 0 do
  begin
    Peer:=TGuiSDLDesktopWindow(FDesktopWindows[I]);
    Peer.SyncVisibility;
    if NOT Assigned(Peer.Dialog) then
    begin
      FDesktopWindows.Delete(I);
      Peer.Free;
    end;
  end;
end;

procedure TGuiSDL3Host.SyncMouseCursor;
const
  IDs: array[TGuiMouseCursor] of TSDL_SystemCursor = (
    SDL_SYSTEM_CURSOR_DEFAULT, SDL_SYSTEM_CURSOR_DEFAULT, SDL_SYSTEM_CURSOR_TEXT,
    SDL_SYSTEM_CURSOR_POINTER, SDL_SYSTEM_CURSOR_MOVE, SDL_SYSTEM_CURSOR_EW_RESIZE,
    SDL_SYSTEM_CURSOR_NS_RESIZE, SDL_SYSTEM_CURSOR_NWSE_RESIZE, SDL_SYSTEM_CURSOR_NESW_RESIZE);
var Kind: TGuiMouseCursor;
Desired: PSDL_Cursor;
begin
  if NOT FManageMouseCursor OR NOT Assigned(FWindow) OR (SDL_GetMouseFocus <> FWindow) then Exit;
  Kind:=FContext.MouseCursor;
  if NOT FCursorTried[Kind] then
  begin
    FCursorTried[Kind]:=True;
    FCursors[Kind]:=SDL_CreateSystemCursor(IDs[Kind]);
  end;
  Desired:=FCursors[Kind];
  if NOT Assigned(Desired) then Desired:=SDL_GetDefaultCursor;
  if Assigned(Desired) AND (SDL_GetCursor <> Desired) then SDL_SetCursor(Desired);
end;

procedure TGuiSDL3Host.SyncTextInput;
var
  Control,Ancestor: TGuiControl;
  Bounds: TGuiRect;
  Rect: TSDL_Rect;
  X, Y, RightValue, BottomValue: Single;
begin
  if (NOT FManageTextInput) OR (NOT Assigned(FWindow)) then Exit;
  Control:=FContext.FocusedControl;
  Ancestor:=Control;
  while Assigned(Ancestor) do
  begin
    if NOT Ancestor.Enabled OR NOT Ancestor.Visible then
    begin
      Control:=nil;
      Break;
    end;
    Ancestor:=Ancestor.Parent;
  end;
  if (Control IS TGuiEdit) AND TGuiEdit(Control).ReadOnly then
    if NOT ((Control IS TGuiComboBox) AND TGuiComboBox(Control).TypeAhead) then Control:=nil;
  if NOT (Control IS TGuiEdit) then Control:=nil;
  if (Control<>FTextInputControl) OR (FTextInputFocusRevision<>FContext.FocusRevision) then
  begin
    if SDL_TextInputActive(FWindow) then SDL_ClearComposition(FWindow);
    FTextInputControl:=Control;
    FTextInputFocusRevision:=FContext.FocusRevision;
    FCompositionCancellationRevision:=0;
    if Assigned(Control) then
      FCompositionCancellationRevision:=TGuiEdit(Control).CompositionCancellationRevision;
  end;
  if Assigned(Control) AND
    (FCompositionCancellationRevision<>TGuiEdit(Control).CompositionCancellationRevision) then
  begin
    if SDL_TextInputActive(FWindow) then SDL_ClearComposition(FWindow);
    FCompositionCancellationRevision:=TGuiEdit(Control).CompositionCancellationRevision;
  end;
  if Control IS TGuiEdit then
  begin
    if NOT SDL_TextInputActive(FWindow) then SDL_StartTextInput(FWindow);
    Bounds:=TGuiEdit(Control).TextInputRect(FCanvas);
    SDL_RenderCoordinatesToWindow(FCanvas.Renderer, Bounds.Left, Bounds.Top, @X, @Y);
    SDL_RenderCoordinatesToWindow(FCanvas.Renderer, Bounds.Left + Bounds.Width, Bounds.Top + Bounds.Height, @RightValue, @BottomValue);
    Rect.x:=Floor(X);
    Rect.y:=Floor(Y);
    Rect.w:=Max(1,Ceil(RightValue)-Rect.x);
    Rect.h:=Max(1,Ceil(BottomValue)-Rect.y);
    SDL_SetTextInputArea(FWindow, @Rect, 0);
  end else
  if SDL_TextInputActive(FWindow) then
    SDL_StopTextInput(FWindow);
end;

destructor TGuiSDL3Host.Destroy;
var
  I: Integer;
  Kind: TGuiMouseCursor;
begin
  if Assigned(FContext) then FContext.OnDesktopFloat:=FPreviousFloat;
  if Assigned(FDesktopWindows) then
    for I:=FDesktopWindows.Count - 1 downto 0 do TObject(FDesktopWindows[I]).Free;
  FDesktopWindows.Free;
  for Kind:=Low(TGuiMouseCursor) to High(TGuiMouseCursor) do
    if Assigned(FCursors[Kind]) then
    begin
      if SDL_GetCursor = FCursors[Kind] then SDL_SetCursor(SDL_GetDefaultCursor);
      SDL_DestroyCursor(FCursors[Kind]);
    end;
  for I:=0 to Length(FGamepads) - 1 do
    SDL_CloseGamepad(FGamepads[I]);
  FCanvas.Free;
  FStats.Free;

  if FOwnsContext then
    FContext.Free;

  inherited Destroy;
end;

procedure TGuiSDL3Host.OpenGamepad(AID: TSDL_JoystickID);
var
  I: Integer;
  Gamepad: PSDL_Gamepad;
begin
  for I:=0 to Length(FGamepads) - 1 do
    if SDL_GetGamepadID(FGamepads[I]) = AID then Exit;
  Gamepad:=SDL_OpenGamepad(AID);
  if Assigned(Gamepad) then
  begin
    SetLength(FGamepads, Length(FGamepads) + 1);
    FGamepads[High(FGamepads)]:=Gamepad;
  end;
end;

procedure TGuiSDL3Host.CloseGamepad(AID: TSDL_JoystickID);
var
  I: Integer;
begin
  for I:=0 to Length(FGamepads) - 1 do
    if SDL_GetGamepadID(FGamepads[I]) = AID then
    begin
      SDL_CloseGamepad(FGamepads[I]);
      FGamepads[I]:=FGamepads[High(FGamepads)];
      SetLength(FGamepads, Length(FGamepads) - 1);
      Exit;
    end;
end;

procedure TGuiSDL3Host.SyncSize;
var
  Viewport: TSDL_Rect;
begin
  // SDL already expresses this viewport in scaled, logical rendering coordinates.
  if SDL_GetRenderViewport(FCanvas.Renderer, @Viewport) then
    FContext.Resize(Viewport.w, Viewport.h);
end;

function TGuiSDL3Host.ContextForWindow(AWindow: PSDL_Window): TGuiContext;
var
  I: Integer;
  Peer: TGuiSDLDesktopWindow;
begin
  if NOT Assigned(AWindow) OR (AWindow = FWindow) then Exit(FContext);
  for I:=0 to FDesktopWindows.Count - 1 do
  begin
    Peer:=TGuiSDLDesktopWindow(FDesktopWindows[I]);
    if Peer.Window = AWindow then Exit(Peer.InputContext);
  end;
  Result:=nil;
end;

function TGuiSDL3Host.WantsMouse(AWindow: PSDL_Window): Boolean;
var
  C: TGuiContext;
  I: Integer;
begin
  C:=ContextForWindow(AWindow);
  if C = FContext then
    for I:=0 to FDesktopWindows.Count - 1 do
      if TGuiSDLDesktopWindow(FDesktopWindows[I]).WorkspaceDrag then Exit(True);
  Result:=Assigned(C) AND C.WantsMouse;
end;

function TGuiSDL3Host.WantsKeyboard(AWindow: PSDL_Window): Boolean;
var
  C: TGuiContext;
begin
  C:=ContextForWindow(AWindow);
  Result:=Assigned(C) AND C.WantsKeyboard;
end;

function TGuiSDL3Host.WantsTextInput(AWindow: PSDL_Window): Boolean;
var
  C: TGuiContext;
begin
  C:=ContextForWindow(AWindow);
  Result:=Assigned(C) AND C.WantsTextInput;
end;

procedure TGuiSDL3Host.CancelInput;
var
  I: Integer;
begin
  for I:=0 to FDesktopWindows.Count - 1 do
    if TGuiSDLDesktopWindow(FDesktopWindows[I]).WorkspaceDrag then TGuiSDLDesktopWindow(FDesktopWindows[I]).CancelDrag;
  FTouchActive:=False;
  FContext.CancelInput;
  SyncTextInput;
end;

function TGuiSDL3Host.ProcessEvent(const ASdlEvent: TSDL_Event): Boolean;
var
  Event: TGuiEvent;
  Converted: TSDL_Event;
  InputControl: TGuiControl;
  I: Integer;
  Peer: TGuiSDLDesktopWindow;
  EventWindow: PSDL_Window;
  WindowHeight: Integer;
  WindowWidth: Integer;
begin
  Result:=False;
  if ASdlEvent.type_ = SDL_EVENT_SYSTEM_THEME_CHANGED then
  begin
    if FFollowSystemTheme then UseWin11Theme(gwmSystem, FThemeDensity, FDarkFallback);
    Exit(FFollowSystemTheme);
  end;
  if FDesktopWindows.Count > 0 then
  begin
    if (ASdlEvent.type_ = SDL_EVENT_DISPLAY_REMOVED) OR (ASdlEvent.type_ = SDL_EVENT_DISPLAY_MOVED) OR
      (ASdlEvent.type_ = SDL_EVENT_DISPLAY_CURRENT_MODE_CHANGED) OR (ASdlEvent.type_ = SDL_EVENT_DISPLAY_CONTENT_SCALE_CHANGED) then
      for I:=0 to FDesktopWindows.Count - 1 do TGuiSDLDesktopWindow(FDesktopWindows[I]).RecoverPlacement;
    case ASdlEvent.type_ of
      SDL_EVENT_DROP_BEGIN, SDL_EVENT_DROP_POSITION, SDL_EVENT_DROP_FILE, SDL_EVENT_DROP_COMPLETE:
        EventWindow:=SDL_GetWindowFromID(ASdlEvent.drop.windowID);
      else EventWindow:=SDL_GetWindowFromEvent(@ASdlEvent);
    end;
    if (ASdlEvent.type_ = SDL_EVENT_GAMEPAD_BUTTON_DOWN) OR (ASdlEvent.type_ = SDL_EVENT_GAMEPAD_BUTTON_UP) OR
      (ASdlEvent.type_ = SDL_EVENT_GAMEPAD_AXIS_MOTION) then EventWindow:=SDL_GetKeyboardFocus;
    for I:=0 to FDesktopWindows.Count - 1 do
    begin
      Peer:=TGuiSDLDesktopWindow(FDesktopWindows[I]);
      if Peer.RouteWorkspaceDrag(EventWindow, ASdlEvent) then Exit(True);
      if Peer.Window = EventWindow then
      begin
        Peer.ProcessEvent(ASdlEvent, FManageTextInput);
        Exit(True);
      end;
    end;
  end;
  if Assigned(FWindow) AND
    ((ASdlEvent.type_=SDL_EVENT_FINGER_DOWN) OR
      (ASdlEvent.type_=SDL_EVENT_FINGER_UP) OR
      (ASdlEvent.type_=SDL_EVENT_FINGER_MOTION) OR
      (ASdlEvent.type_=SDL_EVENT_FINGER_CANCELED)) then
  begin
    if ASdlEvent.tfinger.windowID<>SDL_GetWindowID(FWindow) then Exit;
    if ASdlEvent.type_=SDL_EVENT_FINGER_DOWN then
    begin
      if FTouchActive then Exit;
      FTouchActive:=True;
      FTouchDevice:=ASdlEvent.tfinger.touchID;
      FTouchFinger:=ASdlEvent.tfinger.fingerID;
    end else
    if NOT FTouchActive OR (FTouchDevice<>ASdlEvent.tfinger.touchID) OR
      (FTouchFinger<>ASdlEvent.tfinger.fingerID) then Exit;

    if ASdlEvent.type_=SDL_EVENT_FINGER_CANCELED then
    begin
      CancelInput;
      Exit(True);
    end;

    if NOT SDL_GetWindowSize(FWindow, @WindowWidth, @WindowHeight) OR
      (WindowWidth<=0) OR (WindowHeight<=0) then
    begin
      CancelInput;
      Exit;
    end;
    Converted:=Default(TSDL_Event);
    case ASdlEvent.type_ of
      SDL_EVENT_FINGER_DOWN: Converted.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
      SDL_EVENT_FINGER_UP: Converted.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
    else
      Converted.type_:=SDL_EVENT_MOUSE_MOTION;
    end;
    if Converted.type_=SDL_EVENT_MOUSE_MOTION then
    begin
      Converted.motion.windowID:=ASdlEvent.tfinger.windowID;
      Converted.motion.which:=High(TSDL_MouseID);
      Converted.motion.state:=SDL_BUTTON_LMASK;
      Converted.motion.x:=ASdlEvent.tfinger.x*WindowWidth;
      Converted.motion.y:=ASdlEvent.tfinger.y*WindowHeight;
      Converted.motion.xrel:=ASdlEvent.tfinger.dx*WindowWidth;
      Converted.motion.yrel:=ASdlEvent.tfinger.dy*WindowHeight;
    end else
    begin
      Converted.button.windowID:=ASdlEvent.tfinger.windowID;
      Converted.button.which:=High(TSDL_MouseID);
      Converted.button.button:=SDL_BUTTON_LEFT;
      Converted.button.down:=Converted.type_=SDL_EVENT_MOUSE_BUTTON_DOWN;
      Converted.button.clicks:=1;
      Converted.button.x:=ASdlEvent.tfinger.x*WindowWidth;
      Converted.button.y:=ASdlEvent.tfinger.y*WindowHeight;
      if ASdlEvent.type_=SDL_EVENT_FINGER_UP then FTouchActive:=False;
    end;
  end else
  begin
    if ((ASdlEvent.type_=SDL_EVENT_MOUSE_BUTTON_DOWN) OR
        (ASdlEvent.type_=SDL_EVENT_MOUSE_BUTTON_UP) OR
        (ASdlEvent.type_=SDL_EVENT_MOUSE_MOTION)) AND
        (ASdlEvent.button.which=High(TSDL_MouseID)) then Exit;
    Converted:=ASdlEvent;
  end;
  case ASdlEvent.type_ of
    SDL_EVENT_GAMEPAD_ADDED: OpenGamepad(ASdlEvent.gdevice.which);
    SDL_EVENT_GAMEPAD_REMOVED: CloseGamepad(ASdlEvent.gdevice.which);
    SDL_EVENT_WINDOW_MOUSE_LEAVE:
      if Assigned(FWindow) AND (ASdlEvent.window.windowID = SDL_GetWindowID(FWindow)) then FContext.ClearHover;
    SDL_EVENT_WINDOW_FOCUS_LOST:
      if Assigned(FWindow) AND
        (ASdlEvent.window.windowID = SDL_GetWindowID(FWindow)) then CancelInput;
    SDL_EVENT_WINDOW_RESIZED, SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED:
      if ASdlEvent.window.windowID = SDL_GetWindowID(FWindow) then SyncSize;
  end;
  case ASdlEvent.type_ of
    SDL_EVENT_MOUSE_MOTION, SDL_EVENT_MOUSE_BUTTON_DOWN, SDL_EVENT_MOUSE_BUTTON_UP,
    SDL_EVENT_DROP_BEGIN, SDL_EVENT_DROP_POSITION, SDL_EVENT_DROP_FILE, SDL_EVENT_DROP_COMPLETE,
    SDL_EVENT_MOUSE_WHEEL, SDL_EVENT_KEY_DOWN, SDL_EVENT_KEY_UP, SDL_EVENT_TEXT_INPUT, SDL_EVENT_TEXT_EDITING:
      if Assigned(FWindow) AND (ASdlEvent.window.windowID <> SDL_GetWindowID(FWindow)) then Exit;
  end;
  if NOT SDL_ConvertEventToRenderCoordinates(FCanvas.Renderer, @Converted) then Exit;
  if GuiEventFromSDL3(Converted, Event) then
  begin
    InputControl:=FContext.FocusedControl;
    if InputControl IS TGuiEdit then TGuiEdit(InputControl).PrepareTextLayout(FCanvas);
    if Event.Kind IN [gekMouseDown,gekMouseMove,gekMouseUp] then
    begin
      InputControl:=FContext.Root.HitTest(Event.Position);
      if InputControl IS TGuiEdit then TGuiEdit(InputControl).PrepareTextLayout(FCanvas);
    end;
    FContext.ProcessEvent(Event);
    Result:=Event.Handled;
  end;
  SyncTextInput;
  SyncMouseCursor;
end;

procedure TGuiSDL3Host.Resize(AWidth, AHeight: TGuiFloat);
begin
  FContext.Resize(AWidth, AHeight);
end;

procedure TGuiSDL3Host.Render;
begin
  RenderFrame(GuiRect(0, 0, 0, 0), False);
end;

procedure TGuiSDL3Host.RenderRegion(const ARegion: TGuiRect);
begin
  { Only an application-owned target can preserve pixels across presents. }
  RenderFrame(ARegion, Assigned(SDL_GetRenderTarget(FCanvas.Renderer)));
end;

procedure TGuiSDL3Host.RenderFrame(const ARegion: TGuiRect; APartial: Boolean);
var
  I: Integer;
  Started: UInt64;
  Profile: Boolean;
begin
  Started:=0;
  Profile:=FProfiling;
  if Assigned(FContext.Observer) then FContext.Observer.BeginFrame;
  if Profile then
  begin
    FStats.Reset;
    if Assigned(FContext.Observer) then FStats.OnPaintSample:=FContext.RecordPaintSample;
    FCanvas.FrameStats:=FStats;
    Started:=FStats.Start;
  end;
  try
    CollectDesktopWindows;
    SyncMouseCursor;
    if APartial then FCanvas.PushClipRect(ARegion);
    try
      FContext.Paint(FCanvas);
    finally
      if APartial then FCanvas.PopClipRect;
    end;
    for I:=0 to FDesktopWindows.Count - 1 do
      TGuiSDLDesktopWindow(FDesktopWindows[I]).Render(FManageTextInput);
    SyncTextInput;
  finally
    if Profile then
    begin
      FCanvas.FrameStats:=nil;
      FStats.OnPaintSample:=nil;
      FStats.Finish(grpFrame, Started);
      if Assigned(FCanvas.Fonts) then FCanvas.Fonts.RecordUsage(FStats, FontRenderer)
      else if Assigned(FontRenderer) then FStats.RecordFonts(FontRenderer.CacheCount, FontRenderer.TextureBytes);
    end;
  end;
end;

end.
