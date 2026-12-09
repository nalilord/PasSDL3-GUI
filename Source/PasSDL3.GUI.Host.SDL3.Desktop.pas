unit PasSDL3.GUI.Host.SDL3.Desktop;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, SDL3,
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Controls.Dialogs, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Renderer.SDL3;

type
  TGuiSDLDesktopWindow = class;

  { Keeps ownership with the original workspace while the live palette is in
    another input context. Destroying the workspace also destroys its tools. }
  TGuiDockAnchor = class(TGuiControl)
  private
    FPeer: TGuiSDLDesktopWindow;
  public
    destructor Destroy; override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
  end;

  TGuiSDLDesktopWindow = class(TGuiToolWindowPeer)
  private
    FCanvas: TGuiSDL3Canvas;
    FOwnerContext: TGuiContext;
    FWindow: PSDL_Window;
    FContext: TGuiContext;
    FTool: TGuiToolWindow;
    FAnchor: TGuiDockAnchor;
    FTarget: PSDL_Texture;
    FWidth, FHeight: Integer;
    FDragging, FNativeDrag, FGlobalDrag, FWorkspaceDrag: Boolean;
    FOriginalAlign: TGuiAlign;
    FOriginalBounds: TGuiRect;
    FRestoreFocusable: Boolean;
    FOffset: TGuiPoint;
    FHoverEdge: TGuiAlign;
    FStartX, FStartY: Integer;
    function Home: TGuiControl;
    procedure MoveWindow(ASource: PSDL_Window; const ALocal: TGuiPoint; ARelease: Boolean);
    procedure SyncTextInput(AManageTextInput: Boolean);
    function EnsureTarget(AWidth, AHeight: Integer): Boolean;
  public
    constructor Create(ACanvas: TGuiSDL3Canvas; AOwnerContext: TGuiContext);
    destructor Destroy; override;
    function Open(ATool: TGuiToolWindow; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
    procedure ReturnToWorkspace; override;
    procedure ReleaseWindow; override;
    property WorkspaceDrag: Boolean read FWorkspaceDrag;
    procedure CancelDrag;
    function RouteWorkspaceDrag(ASource: PSDL_Window; const AEvent: TSDL_Event): Boolean;
    procedure ProcessEvent(const AEvent: TSDL_Event; AManageTextInput: Boolean);
    procedure Render(AManageTextInput: Boolean);
    property Tool: TGuiToolWindow read FTool;
    property Window: PSDL_Window read FWindow;
  end;

implementation

uses PasSDL3.GUI.Input.SDL3, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Lists;

destructor TGuiDockAnchor.Destroy;
begin
  if Assigned(FPeer) then
  begin
    FPeer.FAnchor:=nil;
    FPeer.FTool.Free;
  end;
  inherited;
end;

procedure TGuiDockAnchor.PaintOverlay(ACanvas: TGuiCanvas);
begin
  if Assigned(FPeer) AND FPeer.FDragging AND Assigned(Parent) AND Assigned(FPeer.FTool) then
    FPeer.FTool.PaintDockTargets(ACanvas, Parent, FPeer.FHoverEdge);
end;

function DesktopHitTest(AWindow: PSDL_Window; APoint: PSDL_Point; AData: Pointer): TSDL_HitTestResult; cdecl;
var
  Peer: TGuiSDLDesktopWindow;
begin
  Peer:=TGuiSDLDesktopWindow(AData);
  Result:=SDL_HITTEST_NORMAL;
  if Assigned(Peer.FTool) AND Peer.FTool.IsTitleDragPoint(GuiPoint(APoint.x, APoint.y)) then Result:=SDL_HITTEST_DRAGGABLE;
end;

constructor TGuiSDLDesktopWindow.Create(ACanvas: TGuiSDL3Canvas; AOwnerContext: TGuiContext);
begin
  inherited Create;
  FCanvas:=ACanvas;
  FOwnerContext:=AOwnerContext;
  FContext:=TGuiContext.Create;
end;

function TGuiSDLDesktopWindow.Home: TGuiControl;
begin
  Result:=nil;
  if Assigned(FAnchor) then Result:=FAnchor.Parent;
end;

function TGuiSDLDesktopWindow.Open(ATool: TGuiToolWindow; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
var
  Title: UTF8String;
  W, H: Integer;
  Backend: String;
begin
  Result:=False;
  W:=Max(1, Ceil(ATool.FloatingSize.Width));
  H:=Max(1, Ceil(ATool.FloatingSize.Height));
  Title:=UTF8String(ATool.Title);
  FWorkspaceDrag:=AContinueDrag AND ATool.GetWorkspaceDrag(FOriginalAlign, FOriginalBounds, FOffset);
  FWindow:=SDL_CreateWindow(PAnsiChar(Title), W, H, SDL_WINDOW_HIDDEN OR SDL_WINDOW_BORDERLESS OR SDL_WINDOW_UTILITY OR SDL_WINDOW_HIGH_PIXEL_DENSITY);
  if NOT Assigned(FWindow) then Exit;
  Backend:=String(SDL_GetCurrentVideoDriver);
  if Backend = 'wayland' then
    FNativeDrag:=SDL_SetWindowHitTest(FWindow, DesktopHitTest, Self);
  { Utility window ownership is a window-manager hint. The dock anchor
    manages control lifetime even on backends without native owners. }
  SDL_SetWindowParent(FWindow, SDL_GetRenderWindow(FCanvas.Renderer));
  if NOT SDL_SetWindowPosition(FWindow, Round(APosition.X), Round(APosition.Y)) AND NOT FNativeDrag then Exit;
  if NOT Assigned(SDL_GetWindowSurface(FWindow)) OR NOT EnsureTarget(W, H) then Exit;
  { Keep the source window's mouse capture until release. Backends without
    focusability changes keep the ordinary focusable utility window. }
  FRestoreFocusable:=FWorkspaceDrag AND SDL_SetWindowFocusable(FWindow, False);
  if NOT SDL_ShowWindow(FWindow) then Exit;

  FAnchor:=TGuiDockAnchor.Create;
  FAnchor.Visible:=False;
  ATool.Parent.Add(FAnchor);
  FContext.Resize(W, H);
  ATool.ClosePopups(nil);
  FContext.Root.Add(ATool);
  FTool:=ATool;
  FAnchor.FPeer:=Self;
  FTool.AttachDesktopPeer(Self);
  FTool.FloatAt(GuiPoint(0, 0));
  FContext.SetFocus(FTool);
  FDragging:=FWorkspaceDrag;
  if NOT FWorkspaceDrag then SDL_RaiseWindow(FWindow);
  Result:=True;
end;

procedure TGuiSDLDesktopWindow.ReleaseWindow;
begin
  FWorkspaceDrag:=False;
  FDragging:=False;
  if Assigned(FTool) then FTool.AttachDesktopPeer(nil);
  FTool:=nil;
  if Assigned(FAnchor) then FAnchor.FPeer:=nil;
  FreeAndNil(FAnchor);
  if Assigned(FWindow) then SDL_HideWindow(FWindow);
end;

procedure TGuiSDLDesktopWindow.ReturnToWorkspace;
var
  Workspace: TGuiControl;
  Palette: TGuiToolWindow;
begin
  if NOT Assigned(FTool) then Exit;
  Workspace:=Home;
  Palette:=FTool;
  Palette.ClosePopups(nil);
  ReleaseWindow;
  if Assigned(Workspace) then
  begin
    Workspace.Add(Palette);
    Palette.FloatAt(GuiPoint(0, 0));
  end else
    Palette.Free;
end;

destructor TGuiSDLDesktopWindow.Destroy;
begin
  ReturnToWorkspace;
  FreeAndNil(FAnchor);
  FContext.Free;
  if Assigned(FTarget) then SDL_DestroyTexture(FTarget);
  if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  inherited;
end;

function TGuiSDLDesktopWindow.EnsureTarget(AWidth, AHeight: Integer): Boolean;
var
  NewTarget: PSDL_Texture;
begin
  if Assigned(FTarget) AND (FWidth = AWidth) AND (FHeight = AHeight) then Exit(True);
  NewTarget:=SDL_CreateTexture(FCanvas.Renderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, AWidth, AHeight);
  if NOT Assigned(NewTarget) then Exit(False);
  if Assigned(FTarget) then SDL_DestroyTexture(FTarget);
  FTarget:=NewTarget;
  FWidth:=AWidth;
  FHeight:=AHeight;
  Result:=True;
end;

procedure TGuiSDLDesktopWindow.Render(AManageTextInput: Boolean);
var
  Renderer: PSDL_Renderer;
  Previous: PSDL_Texture;
  Frame, Surface: PSDL_Surface;
  W, H: Integer;
  Red, Green, Blue, Alpha: Single;
  Blend: TSDL_BlendMode;
begin
  if NOT Assigned(FTool) OR NOT FTool.Visible then Exit;
  if NOT SDL_GetWindowSize(FWindow, @W, @H) then Exit;
  if (W <> Max(1, Ceil(FTool.FloatingSize.Width))) OR (H <> Max(1, Ceil(FTool.FloatingSize.Height))) then
    SDL_SetWindowSize(FWindow, Max(1, Ceil(FTool.FloatingSize.Width)), Max(1, Ceil(FTool.FloatingSize.Height)));
  Surface:=SDL_GetWindowSurface(FWindow);
  if NOT Assigned(Surface) OR (W <= 0) OR (H <= 0) OR NOT EnsureTarget(Surface.w, Surface.h) then Exit;

  { Render with the owner's renderer so borrowed atlas textures, fonts and
    renderer-specific custom controls remain valid in every tool window. }
  Renderer:=FCanvas.Renderer;
  Previous:=SDL_GetRenderTarget(Renderer);
  SDL_GetRenderDrawColorFloat(Renderer, @Red, @Green, @Blue, @Alpha);
  SDL_GetRenderDrawBlendMode(Renderer, @Blend);
  if NOT SDL_SetRenderTarget(Renderer, FTarget) then Exit;
  Frame:=nil;
  try
    SDL_SetRenderScale(Renderer, Surface.w / W, Surface.h / H);
    SDL_SetRenderDrawColor(Renderer, 0, 0, 0, 255);
    SDL_RenderClear(Renderer);
    if (FContext.Root.Bounds.Width <> W) OR (FContext.Root.Bounds.Height <> H) then FContext.Resize(W, H);
    FContext.Paint(FCanvas);
    Frame:=SDL_RenderReadPixels(Renderer, nil);
  finally
    SDL_SetRenderTarget(Renderer, Previous);
    SDL_SetRenderDrawColorFloat(Renderer, Red, Green, Blue, Alpha);
    SDL_SetRenderDrawBlendMode(Renderer, Blend);
  end;
  if Assigned(Frame) then
  try
    SDL_SetSurfaceBlendMode(Frame, SDL_BLENDMODE_NONE);
    if Assigned(FTool) AND SDL_BlitSurface(Frame, nil, Surface, nil) then SDL_UpdateWindowSurface(FWindow);
  finally
    SDL_DestroySurface(Frame);
  end;
  SyncTextInput(AManageTextInput);
end;

procedure TGuiSDLDesktopWindow.CancelDrag;
var
  Palette: TGuiToolWindow;
begin
  if NOT FDragging then Exit;
  FDragging:=False;
  if FWorkspaceDrag then
  begin
    Palette:=FTool;
    ReturnToWorkspace;
    if FOriginalAlign IN Palette.AllowedEdges then Palette.DockTo(FOriginalAlign)
    else Palette.FloatAt(GuiPoint(FOriginalBounds.Left, FOriginalBounds.Top));
  end else
    SDL_SetWindowPosition(FWindow, FStartX, FStartY);
end;

function TGuiSDLDesktopWindow.RouteWorkspaceDrag(ASource: PSDL_Window; const AEvent: TSDL_Event): Boolean;
begin
  Result:=FWorkspaceDrag AND ((ASource = SDL_GetRenderWindow(FCanvas.Renderer)) OR (ASource = FWindow));
  if NOT Result then Exit;
  case AEvent.type_ of
    SDL_EVENT_MOUSE_MOTION: MoveWindow(ASource, GuiPoint(AEvent.motion.x, AEvent.motion.y), False);
    SDL_EVENT_MOUSE_BUTTON_UP:
      if AEvent.button.button = SDL_BUTTON_LEFT then MoveWindow(ASource, GuiPoint(AEvent.button.x, AEvent.button.y), True);
    SDL_EVENT_KEY_DOWN:
      if AEvent.key.key = SDLK_ESCAPE then CancelDrag else Result:=False;
    else Result:=False;
  end;
end;

procedure TGuiSDLDesktopWindow.MoveWindow(ASource: PSDL_Window; const ALocal: TGuiPoint; ARelease: Boolean);
var
  X, Y, MainX, MainY: Integer;
  Global: TGuiPoint;
  GX, GY, LX, LY: Single;
  Workspace: TGuiControl;
  Palette: TGuiToolWindow;
  AnchorRect: TGuiRect;
  OverWorkspace: Boolean;
begin
  if NOT SDL_GetWindowPosition(ASource, @X, @Y) then Exit;
  Global:=GuiPoint(X + ALocal.X, Y + ALocal.Y);
  { Queued motion can refer to the window's previous position. During an
    actual grab use the current desktop cursor to avoid overshooting. }
  if (SDL_GetGlobalMouseState(@GX, @GY) AND SDL_BUTTON_LMASK) <> 0 then FGlobalDrag:=True;
  if FGlobalDrag then Global:=GuiPoint(GX, GY);
  Workspace:=Home;
  OverWorkspace:=False;
  FHoverEdge:=gaNone;
  if Assigned(Workspace) AND SDL_GetWindowPosition(SDL_GetRenderWindow(FCanvas.Renderer), @MainX, @MainY) AND
    SDL_RenderCoordinatesFromWindow(FCanvas.Renderer, Global.X - MainX, Global.Y - MainY, @LX, @LY) then
  begin
    FHoverEdge:=FTool.DockEdgeAt(Workspace, GuiPoint(LX, LY));
    if FWorkspaceDrag AND ARelease then OverWorkspace:=FTool.WorkspaceContains(Workspace, GuiPoint(LX, LY));
  end;
  if ARelease then
  begin
    FDragging:=False;
    if FHoverEdge <> gaNone then
    begin
      FTool.DockTo(FHoverEdge);
      Exit;
    end;
    if FWorkspaceDrag AND OverWorkspace then
    begin
      Palette:=FTool;
      AnchorRect:=FAnchor.AbsoluteBounds;
      ReturnToWorkspace;
      Palette.FloatAt(GuiPoint(LX - AnchorRect.Left - FOffset.X, LY - AnchorRect.Top - FOffset.Y));
      Exit;
    end;
    if FWorkspaceDrag then
    begin
      FWorkspaceDrag:=False;
      if FRestoreFocusable then SDL_SetWindowFocusable(FWindow, True);
      SDL_RaiseWindow(FWindow);
    end;
  end;
  SDL_SetWindowPosition(FWindow, Round(Global.X - FOffset.X), Round(Global.Y - FOffset.Y));
end;

procedure TGuiSDLDesktopWindow.SyncTextInput(AManageTextInput: Boolean);
var
  Edit: TGuiEdit;
  R: TGuiRect;
  Area: TSDL_Rect;
begin
  if NOT AManageTextInput OR NOT Assigned(FTool) then Exit;
  if (SDL_GetKeyboardFocus = FWindow) AND (FContext.FocusedControl IS TGuiEdit) AND
    (NOT TGuiEdit(FContext.FocusedControl).ReadOnly OR ((FContext.FocusedControl IS TGuiComboBox) AND
    TGuiComboBox(FContext.FocusedControl).TypeAhead)) then
  begin
    Edit:=TGuiEdit(FContext.FocusedControl);
    Edit.PrepareTextLayout(FCanvas);
    if NOT SDL_TextInputActive(FWindow) then SDL_StartTextInput(FWindow);
    R:=Edit.TextInputRect(FCanvas);
    Area.x:=Floor(R.Left);
    Area.y:=Floor(R.Top);
    Area.w:=Max(1, Ceil(R.Width));
    Area.h:=Max(1, Ceil(R.Height));
    SDL_SetTextInputArea(FWindow, @Area, 0);
  end else
  if SDL_TextInputActive(FWindow) then SDL_StopTextInput(FWindow);
end;

procedure TGuiSDLDesktopWindow.ProcessEvent(const AEvent: TSDL_Event; AManageTextInput: Boolean);
var
  Event: TGuiEvent;
begin
  if NOT Assigned(FTool) OR NOT FTool.Visible then Exit;
  if AEvent.type_ = SDL_EVENT_WINDOW_MOUSE_LEAVE then
  begin
    FContext.ClearHover;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_CLOSE_REQUESTED then
  begin
    FTool.Close;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_FOCUS_LOST then
  begin
    if FWorkspaceDrag then CancelDrag else FDragging:=False;
    FContext.CancelInput;
    Exit;
  end;
  if Assigned(FOwnerContext.ModalControl) OR NOT GuiEventFromSDL3(AEvent, Event) then Exit;
  if FDragging then
  begin
    case Event.Kind of
      gekMouseMove: MoveWindow(FWindow, Event.Position, False);
      gekMouseUp: if Event.Button = gmbLeft then MoveWindow(FWindow, Event.Position, True);
      gekKeyDown: if Event.KeyCode = 27 then CancelDrag;
    end;
    Exit;
  end;
  if (Event.Kind = gekMouseDown) AND (Event.Button = gmbLeft) AND
    (FContext.Root.HitTestOverlay(Event.Position) = nil) AND FTool.IsTitleDragPoint(Event.Position) then
  begin
    FContext.ClosePopups(nil);
    FContext.ClearHover;
    FContext.SetFocus(FTool);
    FHoverEdge:=gaNone;
    FGlobalDrag:=False;
    FDragging:=SDL_GetWindowPosition(FWindow, @FStartX, @FStartY);
    FOffset:=Event.Position;
    Exit;
  end;
  FContext.ProcessEvent(Event);
  SyncTextInput(AManageTextInput);
end;

end.
