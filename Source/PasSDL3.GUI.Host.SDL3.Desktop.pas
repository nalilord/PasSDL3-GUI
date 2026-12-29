unit PasSDL3.GUI.Host.SDL3.Desktop;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Video.SDL3,
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Controls.Dialogs, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Renderer.SDL3;

type
  TGuiSDLDesktopWindow = class;

  { Keeps ownership with the original workspace while the live dialog is in
    another input context. Destroying the workspace also destroys its detached windows. }
  TGuiDockAnchor = class(TGuiDialogAnchor)
  private
    FPeer: TGuiSDLDesktopWindow;
  public
    destructor Destroy; override;
    function HostedDialog: TGuiDialog; override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
  end;

  TGuiSDLDesktopWindow = class(TGuiToolWindowPeer)
  private
    FCanvas: TGuiSDL3Canvas;
    FOwnerContext: TGuiContext;
    FWindow: PSDL_Window;
    FContext: TGuiContext;
    FDialog: TGuiDialog;
    FTool: TGuiToolWindow;
    FHomeBounds: TGuiRect;
    FHomeAnchors: TGuiAnchors;
    FDirectModal, FNativeTitle, FLastResizable, FHiddenByModal: Boolean;
    FLastState: TGuiDialogState;
    FNormalPosition: TGuiPoint;
    FLastSize: TGuiSize;
    FAnchor: TGuiDockAnchor;
    FTarget: PSDL_Texture;
    FPresented, FInspected, FRendering, FWatchingSize, FPaused: Boolean;
    FPresentedRevision: UInt64;
    FWidth, FHeight: Integer;
    FDragging, FNativeDrag, FGlobalDrag, FWorkspaceDrag: Boolean;
    FOriginalAlign: TGuiAlign;
    FOriginalBounds: TGuiRect;
    FRestoreFocusable, FDroppedInWorkspace: Boolean;
    FOffset: TGuiPoint;
    FHoverEdge: TGuiAlign;
    FStartX, FStartY: Integer;
    FLastScale: TGuiFloat;
    procedure RenderFrame(AManageTextInput: Boolean);
    function InputAllowed: Boolean;
    procedure SyncDialogSize;
    function Home: TGuiControl;
    procedure MoveWindow(ASource: PSDL_Window; const ALocal: TGuiPoint; ARelease: Boolean);
    procedure SyncTextInput(AManageTextInput: Boolean);
    function EnsureTarget(AWidth, AHeight: Integer): Boolean;
  public
    constructor Create(ACanvas: TGuiSDL3Canvas; AOwnerContext: TGuiContext);
    destructor Destroy; override;
    function Open(ADialog: TGuiDialog; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
    procedure ReturnToWorkspace; override;
    procedure ReleaseWindow; override;
    function GetPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean; override;
    function RestorePlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean; override;
    procedure RecoverPlacement;
    property WorkspaceDrag: Boolean read FWorkspaceDrag;
    procedure SyncVisibility;
    procedure CancelDrag;
    function RouteWorkspaceDrag(ASource: PSDL_Window; const AEvent: TSDL_Event): Boolean;
    procedure ProcessEvent(const AEvent: TSDL_Event; AManageTextInput: Boolean);
    procedure Render(AManageTextInput: Boolean);
    procedure InvalidateTarget(ARelease: Boolean);
    property Paused: Boolean read FPaused write FPaused;
    property Tool: TGuiToolWindow read FTool;
    property DesktopContext: TGuiContext read FContext;
    property Dialog: TGuiDialog read FDialog;
    function InputContext: TGuiContext;
    property Window: PSDL_Window read FWindow;
  end;

function GuiRecoverSDLBounds(const ABounds: TGuiRect; AScale: TGuiFloat; out R: TGuiRect; out Scale: TGuiFloat): Boolean;

implementation

uses
  {$IFDEF MSWINDOWS}PasSDL3.GUI.Window.Win32,{$ENDIF}
  PasSDL3.GUI.Docking.Workspaces, PasSDL3.GUI.Diagnostics, PasSDL3.GUI.Input.SDL3, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Lists;

destructor TGuiDockAnchor.Destroy;
begin
  if Assigned(FPeer) then
  begin
    FPeer.FAnchor:=nil;
    FPeer.FDialog.Free;
  end;
  inherited;
end;

function TGuiDockAnchor.HostedDialog: TGuiDialog;
begin
  Result:=nil;
  if Assigned(FPeer) then Result:=FPeer.Dialog;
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
  if NOT Assigned(Peer.FDialog) OR NOT Peer.InputAllowed then Exit;
  if Peer.FNativeTitle AND Peer.FDialog.IsTitleDragPoint(GuiPoint(APoint.x, APoint.y)) then Exit(SDL_HITTEST_DRAGGABLE);
  if Peer.FDialog.Resizable AND (Peer.FDialog.WindowState = gdsNormal) then
    case Peer.FDialog.MouseCursorAt(GuiPoint(APoint.x, APoint.y)) of
      gmcSizeWE: if APoint.x < 6 then Result:=SDL_HITTEST_RESIZE_LEFT else Result:=SDL_HITTEST_RESIZE_RIGHT;
      gmcSizeNS: if APoint.y < 6 then Result:=SDL_HITTEST_RESIZE_TOP else Result:=SDL_HITTEST_RESIZE_BOTTOM;
      gmcSizeNWSE: if APoint.x < 6 then Result:=SDL_HITTEST_RESIZE_TOPLEFT else Result:=SDL_HITTEST_RESIZE_BOTTOMRIGHT;
      gmcSizeNESW: if APoint.x < 6 then Result:=SDL_HITTEST_RESIZE_BOTTOMLEFT else Result:=SDL_HITTEST_RESIZE_TOPRIGHT;
    end;
end;

constructor TGuiSDLDesktopWindow.Create(ACanvas: TGuiSDL3Canvas; AOwnerContext: TGuiContext);
begin
  inherited Create;
  FCanvas:=ACanvas;
  FOwnerContext:=AOwnerContext;
  FContext:=TGuiContext.Create;
  FContext.OwnerContext:=FOwnerContext;
  FContext.UseTooltipStyle:=FOwnerContext.UseTooltipStyle;
  FContext.TooltipStyle:=FOwnerContext.TooltipStyle;
end;

function TGuiSDLDesktopWindow.Home: TGuiControl;
begin
  Result:=nil;
  if Assigned(FAnchor) then Result:=FAnchor.Parent;
end;

{ Some window managers enter a nested loop during a native border drag.
  Paint just the resized peer while the application's frame loop is blocked. }
function DesktopResizeWatch(AData: Pointer; AEvent: PSDL_Event): Boolean; cdecl;
var Peer: TGuiSDLDesktopWindow; W,H: Integer;
begin
  Result:=True;
  if ((AEvent^.type_ <> SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED) AND
      (AEvent^.type_ <> SDL_EVENT_WINDOW_EXPOSED)) OR NOT SDL_IsMainThread then Exit;
  Peer:=TGuiSDLDesktopWindow(AData);
  if Peer.FPaused OR Peer.FRendering OR NOT Assigned(Peer.FTool) OR NOT Peer.FTool.FloatingResizable OR
    (AEvent^.window.windowID <> SDL_GetWindowID(Peer.FWindow)) OR
    NOT SDL_GetWindowSize(Peer.FWindow,@W,@H) OR (W<=0) OR (H<=0) OR
    ((W=Round(Peer.FLastSize.Width)) AND (H=Round(Peer.FLastSize.Height))) OR
    Assigned(SDL_GetRenderTarget(Peer.FCanvas.Renderer)) then Exit;
  try
    Peer.Render(False);
  except
    // Do not unwind through SDL. Retry on the next ordinary frame.
    Peer.FPresented:=False;
  end;
end;

function TGuiSDLDesktopWindow.Open(ADialog: TGuiDialog; const APosition: TGuiPoint; AContinueDrag: Boolean): Boolean;
var
  Title: UTF8String;
  W, H: Integer;
  Backend: String;
  Flags: TSDL_WindowFlags;
  Focus: TGuiControl;
begin
  Result:=False;
  FHomeBounds:=ADialog.Bounds;
  FHomeAnchors:=ADialog.Anchors;
  W:=Max(1, Ceil(FHomeBounds.Width));
  H:=Max(1, Ceil(FHomeBounds.Height));
  Flags:=SDL_WINDOW_HIDDEN OR SDL_WINDOW_BORDERLESS OR SDL_WINDOW_HIGH_PIXEL_DENSITY;
  if ADialog IS TGuiToolWindow then
  begin
    FTool:=TGuiToolWindow(ADialog);
    W:=Max(1, Ceil(FTool.FloatingSize.Width));
    H:=Max(1, Ceil(FTool.FloatingSize.Height));
    Flags:=Flags OR SDL_WINDOW_UTILITY;
  end;
  if Assigned(FTool) then FLastResizable:=FTool.FloatingResizable
  else FLastResizable:=ADialog.Resizable;
  if FLastResizable then Flags:=Flags OR SDL_WINDOW_RESIZABLE;
  Title:=UTF8String(ADialog.Title);
  FWorkspaceDrag:=AContinueDrag AND ADialog.GetWorkspaceDrag(FOriginalAlign, FOriginalBounds, FOffset);
  if FWorkspaceDrag then FHomeBounds:=FOriginalBounds;
  FWindow:=SDL_CreateWindow(PAnsiChar(Title), W, H, Flags);
  if NOT Assigned(FWindow) then Exit;
  Backend:=String(SDL_GetCurrentVideoDriver);
  {$IFDEF MSWINDOWS}if Backend = 'windows' then GuiEnableDesktopActivationClicks(FWindow);{$ENDIF}
  FNativeTitle:=Backend = 'wayland';
  if FNativeTitle OR NOT Assigned(FTool) OR FLastResizable then
    FNativeDrag:=SDL_SetWindowHitTest(FWindow, DesktopHitTest, Self);
  { Utility window ownership is a window-manager hint. The dock anchor
    manages control lifetime even on backends without native owners. }
  SDL_SetWindowParent(FWindow, SDL_GetRenderWindow(FCanvas.Renderer));
  if NOT SDL_SetWindowPosition(FWindow, Round(APosition.X), Round(APosition.Y)) AND
    NOT ((Backend = 'wayland') AND FNativeDrag) then Exit;
  if FLastResizable then
  begin
    SDL_SetWindowMinimumSize(FWindow, Max(1, Ceil(ADialog.MinWidth)), Max(1, Ceil(ADialog.MinHeight)));
    SDL_SetWindowMaximumSize(FWindow, Max(0, Floor(ADialog.MaxWidth)), Max(0, Floor(ADialog.MaxHeight)));
  end;
  if NOT Assigned(GuiGetSDLWindowSurface(FWindow)) OR NOT EnsureTarget(W, H) then Exit;
  { Keep the source window's mouse capture until release. Backends without
    focusability changes keep the ordinary focusable utility window. }
  FRestoreFocusable:=FWorkspaceDrag AND SDL_SetWindowFocusable(FWindow, False);
  if NOT SDL_ShowWindow(FWindow) then Exit;

  FAnchor:=TGuiDockAnchor.Create;
  FDirectModal:=FOwnerContext.ModalControl = ADialog;
  FAnchor.Visible:=FDirectModal;
  ADialog.Parent.Add(FAnchor);
  if FDirectModal then FOwnerContext.ReplaceModal(ADialog, FAnchor, ADialog);
  Focus:=FOwnerContext.FocusedControl;
  if NOT FOwnerContext.ControlContains(ADialog, Focus) then Focus:=nil;
  FContext.Resize(W, H);
  ADialog.ClosePopups(nil);
  FContext.Root.Add(ADialog);
  FDialog:=ADialog;
  FAnchor.FPeer:=Self;
  FDialog.AttachDesktopPeer(Self);
  FDialog.Anchors:=[ganLeft, ganTop];
  if Assigned(FTool) then FTool.FloatAt(GuiPoint(0, 0))
  else FDialog.Arrange(GuiRect(0, 0, W, H));
  FLastSize:=GuiSize(W, H);
  FLastScale:=SDL_GetDisplayContentScale(SDL_GetDisplayForWindow(FWindow));
  if FLastScale <= 0 then FLastScale:=1;
  if Assigned(Focus) then FContext.SetFocus(Focus) else FContext.SetFocus(FDialog);
  FDragging:=FWorkspaceDrag;
  if NOT FWorkspaceDrag then SDL_RaiseWindow(FWindow);
  if Assigned(FTool) AND FLastResizable then FWatchingSize:=SDL_AddEventWatch(DesktopResizeWatch, Self);
  Result:=True;
end;

procedure TGuiSDLDesktopWindow.ReleaseWindow;
begin
  if FWatchingSize then
  begin
    FWatchingSize:=False;
    SDL_RemoveEventWatch(DesktopResizeWatch, Self);
  end;
  FWorkspaceDrag:=False;
  FDragging:=False;
  if Assigned(FDialog) then
  begin
    FDialog.AttachDesktopPeer(nil);
    FDialog.Anchors:=FHomeAnchors;
  end;
  FDialog:=nil;
  FTool:=nil;
  if Assigned(FAnchor) then FAnchor.FPeer:=nil;
  FreeAndNil(FAnchor);
  if Assigned(FWindow) then
  begin
    if SDL_TextInputActive(FWindow) then SDL_StopTextInput(FWindow);
    SDL_HideWindow(FWindow);
  end;
end;

procedure TGuiSDLDesktopWindow.ReturnToWorkspace;
var
  Workspace, Focus: TGuiControl;
  Dialog: TGuiDialog;
  R: TGuiRect;
  Anchor: TGuiDockAnchor;
begin
  if NOT Assigned(FDialog) then Exit;
  Workspace:=Home;
  Dialog:=FDialog;
  Focus:=FContext.FocusedControl;
  R:=FHomeBounds;
  if Dialog.WindowState <> gdsNormal then Dialog.WindowState:=gdsNormal;
  R.Width:=Dialog.Bounds.Width;
  R.Height:=Dialog.Bounds.Height;
  Dialog.ClosePopups(nil);
  Anchor:=FAnchor;
  FAnchor:=nil;
  if Assigned(Anchor) then Anchor.FPeer:=nil;
  ReleaseWindow;
  if Assigned(Workspace) then
  begin
    Workspace.Add(Dialog);
    if FDirectModal then FOwnerContext.ReplaceModal(Anchor, Dialog);
    if Dialog IS TGuiToolWindow then TGuiToolWindow(Dialog).FloatAt(GuiPoint(0, 0))
    else
    begin
      R.Left:=EnsureRange(R.Left, 0, Max(0, Workspace.Bounds.Width - R.Width));
      R.Top:=EnsureRange(R.Top, 0, Max(0, Workspace.Bounds.Height - R.Height));
      if FDroppedInWorkspace then Dialog.PlaceAt(R) else Dialog.Arrange(R);
      if Dialog.Visible then
      begin
        if FOwnerContext.ControlContains(Dialog, Focus) then FOwnerContext.SetFocus(Focus)
        else Dialog.Activate;
      end;
    end;
  end else
    Dialog.Free;
  Anchor.Free;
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

procedure TGuiSDLDesktopWindow.InvalidateTarget(ARelease: Boolean);
begin
  FPresented:=False;
  if NOT ARelease OR NOT Assigned(FTarget) then Exit;
  SDL_DestroyTexture(FTarget);
  FTarget:=nil;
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
  FPresented:=False;
  FWidth:=AWidth;
  FHeight:=AHeight;
  Result:=True;
end;

function TGuiSDLDesktopWindow.GetPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean;
var
  X, Y, W, H: Integer;
begin
  Result:=Assigned(FDialog) AND SDL_GetWindowSize(FWindow, @W, @H);
  if NOT Result then Exit;
  if NOT SDL_GetWindowPosition(FWindow, @X, @Y) then
  begin
    X:=0;
    Y:=0;
  end;
  ABounds:=GuiRect(X, Y, W, H);
  AScale:=SDL_GetDisplayContentScale(SDL_GetDisplayForWindow(FWindow));
  if AScale <= 0 then AScale:=1;
end;

function GuiRecoverSDLBounds(const ABounds: TGuiRect; AScale: TGuiFloat; out R: TGuiRect; out Scale: TGuiFloat): Boolean;
var
  Displays: TGuiDockDisplays;
  IDs, ID: PSDL_DisplayID;
  Count, I: Integer;
  Area: TSDL_Rect;
begin
  Result:=False;
  Count:=0;
  IDs:=SDL_GetDisplays(@Count);
  if NOT Assigned(IDs) then Exit;
  try
    ID:=IDs;
    SetLength(Displays, Count);
    for I:=0 to Count - 1 do
    begin
      if SDL_GetDisplayUsableBounds(ID^, @Area) then
      begin
        Displays[I].WorkArea:=GuiRect(Area.x, Area.y, Area.w, Area.h);
        Displays[I].Scale:=SDL_GetDisplayContentScale(ID^);
        if Displays[I].Scale <= 0 then Displays[I].Scale:=1;
      end;
      Inc(ID);
    end;
  finally
    SDL_free(IDs);
  end;
  Result:=GuiRecoverDockBounds(ABounds, AScale, Displays, R, Scale);
end;

function TGuiSDLDesktopWindow.RestorePlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean;
var
  R: TGuiRect;
  Scale: TGuiFloat;
begin
  Result:=False;
  if NOT Assigned(FDialog) OR FDragging OR (FDialog.WindowState <> gdsNormal) then Exit;
  if NOT GuiRecoverSDLBounds(ABounds, AScale, R, Scale) then Exit;
  if NOT FNativeTitle then SDL_SetWindowPosition(FWindow, Round(R.Left), Round(R.Top));
  if NOT Assigned(FTool) then
  begin
    if NOT SDL_SetWindowSize(FWindow, Round(R.Width), Round(R.Height)) then Exit;
    SDL_SyncWindow(FWindow);
    SyncDialogSize;
  end;
  FLastScale:=SDL_GetDisplayContentScale(SDL_GetDisplayForWindow(FWindow));
  if FLastScale <= 0 then FLastScale:=Scale;
  FPresented:=False;
  Result:=True;
end;

procedure TGuiSDLDesktopWindow.RecoverPlacement;
var
  R: TGuiRect;
  Scale: TGuiFloat;
begin
  if GetPlacement(R, Scale) then RestorePlacement(R, FLastScale);
end;

procedure TGuiSDLDesktopWindow.SyncVisibility;
var
  Ancestor: TGuiControl;
  Blocked: Boolean;
begin
  if NOT Assigned(FDialog) then Exit;
  if NOT FDialog.Visible then
  begin
    ReturnToWorkspace;
    Exit;
  end;
  if Assigned(FTool) then Exit;
  Ancestor:=Home;
  while Assigned(Ancestor) do
  begin
    if NOT Ancestor.Visible then
    begin
      ReturnToWorkspace;
      Exit;
    end;
    Ancestor:=Ancestor.Parent;
  end;
  { An owned desktop window can cover a newer modal drawn inside its owner. }
  Blocked:=NOT FOwnerContext.AllowsModalInput(FAnchor);
  if Blocked <> FHiddenByModal then
  begin
    FPresented:=False;
    FHiddenByModal:=Blocked;
    if Blocked then
    begin
      SDL_HideWindow(FWindow);
      FContext.CancelInput;
    end else
      SDL_ShowWindow(FWindow);
  end;
end;

function TGuiSDLDesktopWindow.InputContext: TGuiContext;
begin
  if InputAllowed AND NOT FHiddenByModal then Result:=FContext else Result:=nil;
end;

function TGuiSDLDesktopWindow.InputAllowed: Boolean;
var
  Modal: TGuiControl;
begin
  if NOT Assigned(FDialog) OR NOT FDialog.Enabled then Exit(False);
  Modal:=Home;
  while Assigned(Modal) do
  begin
    if NOT Modal.Enabled OR NOT Modal.Visible then Exit(False);
    Modal:=Modal.Parent;
  end;
  Result:=FOwnerContext.AllowsModalInput(FAnchor);
end;

procedure TGuiSDLDesktopWindow.SyncDialogSize;
var
  W, H, X, Y, DesiredW, DesiredH: Integer;
  WorkArea: TSDL_Rect;
  State: TGuiDialogState;
begin
  if NOT SDL_GetWindowSize(FWindow, @W, @H) then Exit;
  DesiredW:=Max(1, Ceil(FDialog.Bounds.Width));
  DesiredH:=Max(1, Ceil(FDialog.Bounds.Height));
  State:=FDialog.WindowState;
  if FLastResizable <> FDialog.Resizable then
  begin
    FLastResizable:=FDialog.Resizable;
    SDL_SetWindowResizable(FWindow, FLastResizable);
  end;
  if State <> FLastState then
  begin
    if (FLastState = gdsNormal) AND SDL_GetWindowPosition(FWindow, @X, @Y) then
      FNormalPosition:=GuiPoint(X, Y);
    if State = gdsMaximized then
    begin
      if SDL_GetDisplayUsableBounds(SDL_GetDisplayForWindow(FWindow), @WorkArea) then
      begin
        SDL_SetWindowPosition(FWindow, WorkArea.x, WorkArea.y);
        DesiredW:=WorkArea.w;
        DesiredH:=WorkArea.h;
      end;
    end else
    if State = gdsNormal then
      SDL_SetWindowPosition(FWindow, Round(FNormalPosition.X), Round(FNormalPosition.Y));
    if State = gdsMinimized then SDL_SetWindowMinimumSize(FWindow, 1, 1)
    else SDL_SetWindowMinimumSize(FWindow, Max(1, Ceil(FDialog.MinWidth)), Max(1, Ceil(FDialog.MinHeight)));
  end else
  if (W <> Round(FLastSize.Width)) OR (H <> Round(FLastSize.Height)) then
  begin
    DesiredW:=W;
    DesiredH:=H;
  end;
  if (DesiredW <> W) OR (DesiredH <> H) then
  begin
    SDL_SetWindowSize(FWindow, DesiredW, DesiredH);
    SDL_GetWindowSize(FWindow, @W, @H);
  end;
  FLastState:=State;
  FLastSize:=GuiSize(W, H);
  if (FContext.Root.Bounds.Width <> W) OR (FContext.Root.Bounds.Height <> H) then FContext.Resize(W, H);
  if (FDialog.Bounds.Left <> 0) OR (FDialog.Bounds.Top <> 0) OR
    (FDialog.Bounds.Width <> W) OR (FDialog.Bounds.Height <> H) then FDialog.Arrange(GuiRect(0, 0, W, H));
end;

procedure TGuiSDLDesktopWindow.Render(AManageTextInput: Boolean);
begin
  if FRendering then Exit;
  FRendering:=True;
  try
    RenderFrame(AManageTextInput);
  finally
    FRendering:=False;
  end;
end;

procedure TGuiSDLDesktopWindow.RenderFrame(AManageTextInput: Boolean);
var
  Renderer: PSDL_Renderer;
  Previous: PSDL_Texture;
  Frame, Surface: PSDL_Surface;
  Stats: TGuiFrameStats;
  Started, Revision: UInt64;
  W, H: Integer;
  Red, Green, Blue, Alpha: Single;
  Blend: TSDL_BlendMode;
begin
  if NOT Assigned(FDialog) OR NOT FDialog.Visible OR FHiddenByModal then Exit;
  if NOT Assigned(FTool) then SyncDialogSize;
  if NOT SDL_GetWindowSize(FWindow, @W, @H) then Exit;
  // A native user resize wins over the previous workspace preference.
  if Assigned(FTool) AND FTool.FloatingResizable AND (W>0) AND (H>0) AND
    ((W<>Round(FLastSize.Width)) OR (H<>Round(FLastSize.Height))) then
  begin
    FPresented:=False;
    FContext.Resize(W,H);
    FTool.FloatingSize:=GuiSize(W,H);
  end;
  if Assigned(FTool) AND ((W <> Max(1, Ceil(FTool.FloatingSize.Width))) OR (H <> Max(1, Ceil(FTool.FloatingSize.Height)))) then
  begin
    SDL_SetWindowSize(FWindow, Max(1, Ceil(FTool.FloatingSize.Width)), Max(1, Ceil(FTool.FloatingSize.Height)));
    if NOT SDL_GetWindowSize(FWindow, @W, @H) then Exit;
  end;
  if Assigned(FTool) then FLastSize:=GuiSize(W,H);
  Surface:=GuiGetSDLWindowSurface(FWindow);
  if NOT Assigned(Surface) OR (W <= 0) OR (H <= 0) OR NOT EnsureTarget(Surface.w, Surface.h) then Exit;

  Stats:=FCanvas.FrameStats;
  if Assigned(Stats) then Stats.RecordDesktop(UInt64(FWidth) * UInt64(FHeight) * 4, UInt64(Surface.pitch) * UInt64(Surface.h));
  Revision:=FDialog.DesktopRevision;
  if FDialog.DesktopOnDemand AND NOT FInspected AND NOT Assigned(FContext.Observer) AND FPresented AND (Revision = FPresentedRevision) AND
    (FContext.Root.Bounds.Width = W) AND (FContext.Root.Bounds.Height = H) AND
    NOT FDragging AND NOT Assigned(FContext.CapturedControl) AND NOT Assigned(FContext.PressedControl) AND
    NOT Assigned(FContext.HoveredControl) AND NOT (FContext.FocusedControl IS TGuiEdit) AND
    NOT FContext.LayoutPending then
  begin
    if Assigned(Stats) then FContext.RecordControls(Stats);
    SyncTextInput(AManageTextInput);
    Exit;
  end;
  FPresented:=False;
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
    FInspected:=Assigned(FContext.Observer);
    FContext.Paint(FCanvas);
    if Assigned(Stats) then Started:=Stats.Start else Started:=0;
    Frame:=SDL_RenderReadPixels(Renderer, nil);
    if Assigned(Stats) then
    begin
      Stats.RecordReadback;
      if Assigned(Frame) then Stats.RecordTemporarySurface(UInt64(Frame.pitch) * UInt64(Frame.h));
    end;
  finally
    SDL_SetRenderTarget(Renderer, Previous);
    SDL_SetRenderDrawColorFloat(Renderer, Red, Green, Blue, Alpha);
    SDL_SetRenderDrawBlendMode(Renderer, Blend);
  end;
  if Assigned(Frame) then
  try
    SDL_SetSurfaceBlendMode(Frame, SDL_BLENDMODE_NONE);
    if Assigned(FDialog) AND SDL_BlitSurface(Frame, nil, Surface, nil) AND SDL_UpdateWindowSurface(FWindow) then
    begin
      FPresentedRevision:=Revision;
      FPresented:=True;
    end;
  finally
    SDL_DestroySurface(Frame);
  end;
  if Assigned(Stats) then Stats.Finish(grpTransfer, Started);
  SyncTextInput(AManageTextInput);
end;

procedure TGuiSDLDesktopWindow.CancelDrag;
var
  Palette: TGuiToolWindow;
begin
  if NOT FDragging then Exit;
  FDragging:=False;
  if Assigned(FDialog) AND FDialog.DesktopDock(gddsCancel, GuiPoint(0, 0)) then Exit;
  if FWorkspaceDrag then
  begin
    Palette:=FTool;
    ReturnToWorkspace;
    if NOT Assigned(Palette) then Exit;
    Palette.RestoreWorkspaceDrag(FOriginalAlign, FOriginalBounds);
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
  Area, AnchorRect: TGuiRect;
  Origin: TGuiPoint;
  FitsWorkspace: Boolean;
begin
  if NOT SDL_GetWindowPosition(ASource, @X, @Y) then
  begin
    if ARelease then
    begin
      FDragging:=False;
      FWorkspaceDrag:=False;
      if FRestoreFocusable then SDL_SetWindowFocusable(FWindow, True);
      SDL_RaiseWindow(FWindow);
    end;
    Exit;
  end;
  Global:=GuiPoint(X + ALocal.X, Y + ALocal.Y);
  { Queued motion can refer to the window's previous position. During an
    actual grab use the current desktop cursor to avoid overshooting. }
  if (SDL_GetGlobalMouseState(@GX, @GY) AND SDL_BUTTON_LMASK) <> 0 then FGlobalDrag:=True;
  if FGlobalDrag then Global:=GuiPoint(GX, GY);
  Workspace:=Home;
  FitsWorkspace:=False;
  FHoverEdge:=gaNone;
  if Assigned(Workspace) AND SDL_GetWindowPosition(SDL_GetRenderWindow(FCanvas.Renderer), @MainX, @MainY) AND
    SDL_RenderCoordinatesFromWindow(FCanvas.Renderer, Global.X - MainX, Global.Y - MainY, @LX, @LY) then
  begin
    if ARelease then
    begin
      if FDialog.DesktopDock(gddsDrop, GuiPoint(LX, LY)) then Exit;
    end
    else FDialog.DesktopDock(gddsPreview, GuiPoint(LX, LY));
    if Assigned(FTool) then FHoverEdge:=FTool.DockEdgeAt(Workspace, GuiPoint(LX, LY));
    if ARelease AND (FHoverEdge = gaNone) AND (FWorkspaceDrag OR NOT Assigned(FTool)) then
    begin
      { Mirror tear-off in workspace units. The title bar can still be
        under the pointer inside the workspace while the window straddles it. }
      Origin:=GuiPoint(LX - FOffset.X, LY - FOffset.Y);
      Area:=Workspace.AbsoluteBounds;
      if Assigned(FTool) then Area:=GuiInflateRect(Area, Workspace.Padding);
      FitsWorkspace:=(Origin.X >= Area.Left) AND (Origin.Y >= Area.Top) AND
        (Origin.X + FDialog.Bounds.Width <= Area.Left + Area.Width) AND
        (Origin.Y + FDialog.Bounds.Height <= Area.Top + Area.Height);
      if FitsWorkspace AND Assigned(FTool) then FitsWorkspace:=FTool.WorkspaceContains(Workspace, GuiPoint(LX, LY));
    end;
  end;
  if ARelease then
  begin
    FDragging:=False;
    if FHoverEdge <> gaNone then
    begin
      FTool.DropDockTarget(FHoverEdge);
      Exit;
    end;
    if FitsWorkspace then
    begin
      Palette:=FTool;
      AnchorRect:=FAnchor.AbsoluteBounds;
      Origin:=GuiPoint(Origin.X - AnchorRect.Left, Origin.Y - AnchorRect.Top);
      if NOT Assigned(Palette) then
      begin
        FDroppedInWorkspace:=True;
        FHomeBounds.Left:=Origin.X;
        FHomeBounds.Top:=Origin.Y;
      end;
      ReturnToWorkspace;
      if Assigned(Palette) then Palette.FloatAt(Origin);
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
  if NOT AManageTextInput OR NOT Assigned(FDialog) then Exit;
  if InputAllowed AND (SDL_GetKeyboardFocus = FWindow) AND (FContext.FocusedControl IS TGuiEdit) AND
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
  FPresented:=False;
  SyncVisibility;
  if NOT Assigned(FDialog) then Exit;
  if AEvent.type_ = SDL_EVENT_WINDOW_MOUSE_LEAVE then
  begin
    FContext.ClearHover;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_CLOSE_REQUESTED then
  begin
    if InputAllowed then FDialog.Close;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_FOCUS_LOST then
  begin
    if FDragging then CancelDrag;
    FContext.CancelInput;
    Exit;
  end;
  if NOT InputAllowed then
  begin
    FContext.CancelFileDrop;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_DISPLAY_CHANGED then
  begin
    FLastScale:=SDL_GetDisplayContentScale(SDL_GetDisplayForWindow(FWindow));
    if FLastScale <= 0 then FLastScale:=1;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_RESIZED then
  begin
    if NOT Assigned(FTool) then SyncDialogSize;
    Exit;
  end;
  if AEvent.type_ = SDL_EVENT_WINDOW_FOCUS_GAINED then
  begin
    if NOT FDialog.Active then FDialog.Activate;
    Exit;
  end;
  if NOT GuiEventFromSDL3(AEvent, Event) then Exit;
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
    (FContext.Root.HitTestOverlay(Event.Position) = nil) AND FDialog.IsTitleDragPoint(Event.Position) then
  begin
    if Assigned(FContext.Observer) AND FContext.Observer.Intercept(FContext, Event.Kind, Event.Position, Event.Button, False) then Exit;
    if (Event.Clicks >= 2) AND FDialog.DesktopDock(gddsRedock, GuiPoint(0, 0)) then Exit;
    FContext.ClosePopups(nil);
    FContext.ClearHover;
    FContext.SetFocus(FDialog);
    FHoverEdge:=gaNone;
    FGlobalDrag:=False;
    FDragging:=NOT FNativeTitle AND SDL_GetWindowPosition(FWindow, @FStartX, @FStartY);
    FOffset:=Event.Position;
    Exit;
  end;
  FContext.ProcessEvent(Event);
  if Assigned(FDialog) AND (Event.Kind = gekKeyDown) AND NOT Event.Handled AND
    ((Event.KeyCode = 13) OR (Event.KeyCode = 27)) then FDialog.HandleEvent(Event);
  SyncTextInput(AManageTextInput);
end;

end.
