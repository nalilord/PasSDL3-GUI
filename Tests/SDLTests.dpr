program SDLTests;
{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}
uses
  Classes, SysUtils, Math, SDL3, SDL3_ttf, PasSDL3.GUI.Types, PasSDL3.GUI.Context,
  PasSDL3.GUI.Core, PasSDL3.GUI.Theme, PasSDL3.GUI.Diagnostics, PasSDL3.GUI.Actions,
  PasSDL3.GUI.Controls, PasSDL3.GUI.DevTools, PasSDL3.GUI.DevTools.Resources, PasSDL3.GUI.Resources,
  PasSDL3.GUI.Renderer.SDL3, PasSDL3.GUI.Video.SDL3,
  PasSDL3.GUI.Grapheme,
  PasSDL3.GUI.Input.SDL3,
  PasSDL3.GUI.Text,
  PasSDL3.GUI.Host.SDL3, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF;

type
  TStyleDrawableSlot = (
    sdsBackground,
    sdsHoverBackground,
    sdsPressedBackground,
    sdsCheckedBackground,
    sdsSelection,
    sdsTrack,
    sdsThumb
  );
  TStyleColorSlot = (
    scsBackgroundColor,
    scsCheckedBackgroundColor,
    scsDisabledBackgroundColor,
    scsBorderColor,
    scsCheckedBorderColor,
    scsTextColor,
    scsDisabledTextColor
  );
  TStyleFloatSlot = (
    sfsBorderWidth,
    sfsCornerRadius
  );

  TComboNativeProbe = class
  private
    FAccepts: Integer;
    FSelections: Integer;
  public
    property Accepts: Integer read FAccepts write FAccepts;
    property Selections: Integer read FSelections write FSelections;
    procedure Selected(Sender: TGuiControl);
    procedure Accepted(Sender: TGuiControl);
  end;
  TSpinNativeProbe = class
  private
    FCalls: Integer;
    FValue: Integer;
  public
    property Calls: Integer read FCalls write FCalls;
    property Value: Integer read FValue write FValue;
    procedure Modified(Sender: TGuiControl);
  end;
  TTouchProbe = class
  private
    FClicks: Integer;
  public
    property Clicks: Integer read FClicks;
    procedure Clicked(Sender: TGuiControl);
  end;
  TMetricPixelCanvas = class(TGuiSDL3Canvas)
  public
    function MeasureText(const AText: String): TGuiSize;
    override;
  end;
  TWheelPixelCanvas = class(TGuiSDL3Canvas)
  public
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
      override;
  end;
  TPixelLEDMatrix = class(TGuiLEDMatrix)
  private
    FTicks: UInt64;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  protected
    function AnimationTime: UInt64; override;
  end;
  TPixelExpander = class(TGuiExpander)
  private
    FTicks: UInt64;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  protected
    function AnimationTime: UInt64; override;
  end;
  TPixelDelay = class(TGuiDelayButton)
  private
    FTicks: UInt64;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  protected
    function AnimationTime: UInt64;
    override;
  end;
  TPixelProgress = class(TGuiProgressBar)
  private
    FTicks: UInt64;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  protected
    function AnimationTime: UInt64;
    override;
  end;
  TPixelActivityIndicator = class(TGuiActivityIndicator)
  private
    FTicks: UInt64;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  protected
    function AnimationTime: UInt64;
    override;
  end;

procedure TComboNativeProbe.Selected(Sender: TGuiControl);
begin
  Inc(FSelections);
end;

procedure TComboNativeProbe.Accepted(Sender: TGuiControl);
begin
  Inc(FAccepts);
end;

procedure TSpinNativeProbe.Modified(Sender: TGuiControl);
begin
  Inc(FCalls);
  Value:=TGuiSpinEdit(Sender).Value;
end;

procedure Check(ACondition: Boolean; const AMessage: String); forward;

procedure TTouchProbe.Clicked(Sender: TGuiControl);
begin
  Inc(FClicks);
end;

procedure TestTouchHost(AHost: TGuiSDL3Host; AWindow: PSDL_Window;
  AButton: TGuiButton);
var
  Event: TSDL_Event;
  Probe: TTouchProbe;
  procedure Finger(AType: TSDL_EventType; AFinger: TSDL_FingerID);
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=AType;
    Event.tfinger.windowID:=SDL_GetWindowID(AWindow);
    Event.tfinger.touchID:=1;
    Event.tfinger.fingerID:=AFinger;
    Event.tfinger.x:=0.3;
    Event.tfinger.y:=0.2;
    AHost.ProcessEvent(Event);
  end;
  procedure Mouse(AType: TSDL_EventType; AWhich: TSDL_MouseID);
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=AType;
    Event.button.windowID:=SDL_GetWindowID(AWindow);
    Event.button.which:=AWhich;
    Event.button.button:=SDL_BUTTON_LEFT;
    Event.button.x:=120;
    Event.button.y:=40;
    AHost.ProcessEvent(Event);
  end;
begin
  Probe:=TTouchProbe.Create;
  try
    AButton.OnClick:=Probe.Clicked;
    Finger(SDL_EVENT_FINGER_DOWN, 1);
    Finger(SDL_EVENT_FINGER_UP, 1);
    Check(Probe.Clicks=1,'Raw finger tap clicks once at scaled coordinates');
    Mouse(SDL_EVENT_MOUSE_BUTTON_DOWN,High(TSDL_MouseID));
    Mouse(SDL_EVENT_MOUSE_BUTTON_UP,High(TSDL_MouseID));
    Check(Probe.Clicks=1,'Synthesized touch mouse events are suppressed');
    Finger(SDL_EVENT_FINGER_DOWN, 1);
    Finger(SDL_EVENT_FINGER_DOWN, 2);
    Finger(SDL_EVENT_FINGER_UP, 2);
    Finger(SDL_EVENT_FINGER_UP, 1);
    Check(Probe.Clicks=2,'Secondary finger does not duplicate tap');
    Finger(SDL_EVENT_FINGER_DOWN, 1);
    Finger(SDL_EVENT_FINGER_CANCELED, 1);
    Finger(SDL_EVENT_FINGER_UP, 1);
    Check(Probe.Clicks=2,'Cancelled finger does not click');
    Finger(SDL_EVENT_FINGER_DOWN, 1);
    AHost.CancelInput;
    Finger(SDL_EVENT_FINGER_UP, 1);
    Check(Probe.Clicks=2,'Closing overlay cancels touch capture');
    Finger(SDL_EVENT_FINGER_DOWN, 1);
    Finger(SDL_EVENT_FINGER_UP, 1);
    Check(Probe.Clicks=3,'Touch capture recovers after cancellation');
    Mouse(SDL_EVENT_MOUSE_BUTTON_DOWN,0);
    Mouse(SDL_EVENT_MOUSE_BUTTON_UP,0);
    Check(Probe.Clicks=4,'Mouse-only touchscreen still clicks');
  finally
    AButton.OnClick:=nil;
    Probe.Free;
  end;
end;

function TPixelLEDMatrix.AnimationTime: UInt64;
begin
  Result:=FTicks;
end;

function TPixelExpander.AnimationTime: UInt64;
begin
  Result:=Ticks;
end;

function TPixelActivityIndicator.AnimationTime: UInt64;
begin
  Result:=Ticks;
end;

function TMetricPixelCanvas.MeasureText(const AText: String): TGuiSize;
begin
  Result:=GuiSize(Length(AText)*8,16);
end;

procedure TWheelPixelCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
begin
  { A deterministic glyph stand-in tests wheel layout/alpha independently of fonts. }
  FillRect(GuiRect(ARect.Left+ARect.Width/2-2,ARect.Top+ARect.Height/2-2,4,4),AColor);
end;

function TPixelDelay.AnimationTime: UInt64;
begin
  Result:=Ticks;
end;

function TPixelProgress.AnimationTime: UInt64;
begin
  Result:=Ticks;
end;

procedure Check(ACondition: Boolean; const AMessage: String);
begin
  if NOT ACondition then raise Exception.Create(AMessage + ': ' + String(SDL_GetError));
  Writeln('PASS: ', AMessage);
end;

procedure DesktopMouse(AHost: TGuiSDL3Host; AWindow: PSDL_Window; Kind: TSDL_EventType; X, Y: Single);
var
  Event: TSDL_Event;
begin
  Event:=Default(TSDL_Event);
  Event.type_:=Kind;
  if Kind = SDL_EVENT_MOUSE_MOTION then
  begin
    Event.motion.windowID:=SDL_GetWindowID(AWindow);
    Event.motion.x:=X;
    Event.motion.y:=Y;
  end else
  begin
    Event.button.windowID:=SDL_GetWindowID(AWindow);
    Event.button.button:=SDL_BUTTON_LEFT;
    Event.button.x:=X;
    Event.button.y:=Y;
  end;
  AHost.ProcessEvent(Event);
end;

procedure TestDesktopPalette(AHost: TGuiSDL3Host; AMain: PSDL_Window);
var
  Workspace: TGuiPanel;
  Tool: TGuiToolWindow;
  Button: TGuiToolButton;
  Bar: TGuiIconToolBar;
  Window: PSDL_Window;
  ID: TSDL_WindowID;
  Event: TSDL_Event;
  WX, WY, MX, MY, StartX, StartY: Integer;
  Pixel: TGuiColor;
  Surface: PSDL_Surface;
  Texture: PSDL_Texture;
  Renderer: PSDL_Renderer;
  R: TGuiRect;
  Displays, Display: PSDL_DisplayID;
  Screen: TSDL_Rect;
  Count, I: Integer;

begin
  Renderer:=AHost.Canvas.Renderer;
  Workspace:=TGuiPanel.Create;
  AHost.Context.Root.Add(Workspace);
  Workspace.Bounds:=GuiRect(10, 10, 140, 80);
  Texture:=SDL_CreateTexture(Renderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 8, 8);
  try
    Check(Assigned(Texture) AND SDL_SetRenderTarget(Renderer, Texture), 'Create desktop palette atlas');
    SDL_SetRenderDrawColor(Renderer, 12, 210, 93, 255);
    SDL_RenderClear(Renderer);
    SDL_SetRenderTarget(Renderer, nil);
    Tool:=TGuiToolWindow.Create;
    Workspace.Add(Tool);
    Tool.AllowedEdges:=[gaTop, gaRight];
    Tool.FloatingSize:=GuiSize(110, 66);
    Bar:=TGuiIconToolBar.Create;
    Tool.ClientPanel.Add(Bar);
    Bar.Align:=gaClient;
    Button:=Bar.AddTool('Grid', GuiImageDrawable(Texture, GuiRect(0, 0, 8, 8)));
    Button.Checkable:=True;
    AHost.Context.UpdateLayout;
    Check(NOT AHost.FloatOnDesktop(Tool, GuiPoint(30, 30)), 'Workspace-only policy keeps tool embedded');
    Tool.FloatScope:=gtfsDesktop;
    { The host uses a 2x logical scale. No release or second press is sent
      while moving between the workspace and the native window. }
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 36);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 240, 100);
    Window:=AHost.DesktopWindowFor(Tool);
    Check(Assigned(Window), 'Native palette appears as soon as its bounds cross the workspace during motion');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.windowID:=SDL_GetWindowID(AMain);
    Event.key.key:=SDLK_ESCAPE;
    AHost.ProcessEvent(Event);
    Check((Tool.Parent = Workspace) AND (Tool.Align = gaTop), 'Escape during tear-off restores original docking');
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 240, 100);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 36);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 340, 100);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 240, 64);
    Check(Tool.DesktopFloating, 'A palette crossing the right edge stays detached with the pointer inside');
    Tool.DockTo(gaTop);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 36);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 340, 100);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 90, 64);
    Check((Tool.Parent = Workspace) AND (Tool.Align = gaNone), 'A palette fitting exactly against the right and bottom edges embeds again');
    Tool.DockTo(gaTop);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 36);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 340, 100);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 100, 26);
    Check((Tool.Parent = Workspace) AND (Tool.Align = gaTop), 'A continuous drag back to the top edge redocks on release');
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 36);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 334, 100);
    Window:=AHost.DesktopWindowFor(Tool);
    Check(Assigned(Window), 'Second drag creates live desktop window before release');
    AHost.Render;
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @StartX, @StartY);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 374, 122);
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @WX, @WY);
    Check((WX = StartX + 40) AND (WY = StartY + 22), 'Held drag follows host capture at desktop scale');
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 374, 122);
    Check((AHost.DesktopWindowFor(Tool) = Window) AND ((SDL_GetWindowFlags(Window) AND SDL_WINDOW_NOT_FOCUSABLE) = 0),
      'Release retains the same interactive desktop palette');
    Check(Assigned(Window) AND Tool.DesktopFloating AND (Window <> AMain), 'Dragging outside opens distinct SDL utility window');
    Check((SDL_GetWindowFlags(Window) AND SDL_WINDOW_BORDERLESS) <> 0, 'Desktop tool uses skinned borderless chrome');
    ID:=SDL_GetWindowID(Window);
    AHost.Profiling:=True;
    AHost.Render;
    Check((AHost.FrameStats.DesktopCount = 1) AND (AHost.FrameStats.Readbacks = 1) AND
      (AHost.FrameStats.SurfaceBytes > 0) AND (AHost.FrameStats.TransientBytes > 0),
      'Profiler reports live desktop target, readback and temporary surface');
    R:=Button.AbsoluteBounds;
    Surface:=GuiGetSDLWindowSurface(Window);
    Check(Assigned(Surface) AND SDL_ReadSurfacePixel(Surface, Round(R.Left + R.Width / 2), Round(R.Top + R.Height / 2),
      @Pixel.R, @Pixel.G, @Pixel.B, @Pixel.A) AND (Pixel.G = 210), 'Detached window paints original renderer atlas');
    Tool.DesktopOnDemand:=True;
    AHost.Render;
    Check((AHost.FrameStats.Readbacks = 0) AND (AHost.FrameStats.DesktopCount = 1) AND (AHost.FrameStats.SurfaceBytes > 0),
      'Idle palette skips transfers while reporting retained resources');
    Tool.InvalidateDesktop;
    AHost.Render;
    Check(AHost.FrameStats.Readbacks = 1, 'External changes request a fresh presentation');
    AHost.Render;
    Check(AHost.FrameStats.Readbacks = 0, 'Presentation consumes one invalidation');
    Button.InvalidateLayout;
    AHost.Render;
    Check(AHost.FrameStats.Readbacks = 1, 'Layout invalidation wakes the idle palette');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_MOTION, R.Left + 8, R.Top + 8);
    AHost.Render;
    Check(AHost.FrameStats.Readbacks = 1, 'Hover wakes on-demand presentation for tooltips');
    Tool.DesktopOnDemand:=False;
    Check(Button.Hovered, 'Detached tooltip owner receives pointer hover');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_MOUSE_LEAVE;
    Event.window.windowID:=ID;
    AHost.ProcessEvent(Event);
    Check(NOT Button.Hovered, 'Leaving detached SDL window clears hover and tooltip owner');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_MOTION, R.Left + 8, R.Top + 8);
    Check(Button.Hovered, 'Detached tool starts a fresh hover on re-entry');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, R.Left + 8, R.Top + 8);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, R.Left + 8, R.Top + 8);
    Check(Button.Down, 'Detached control receives its own window input');
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @StartX, @StartY);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 18, 12);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_MOTION, 78, 42);
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @WX, @WY);
    Check((WX <> StartX) OR (WY <> StartY), 'Dragging the title actually moves the desktop window');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.windowID:=ID;
    Event.key.key:=SDLK_ESCAPE;
    AHost.ProcessEvent(Event);
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @WX, @WY);
    Check((WX = StartX) AND (WY = StartY), 'Escape restores desktop drag origin');
    Displays:=SDL_GetDisplays(@Count);
    try
      Display:=Displays;
      for I:=0 to Count - 1 do
      begin
        if (Display^ <> SDL_GetDisplayForWindow(AMain)) AND SDL_GetDisplayBounds(Display^, @Screen) then
        begin
          DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 18, 12);
          DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, Screen.x + 48 - WX, Screen.y + 42 - WY);
          SDL_SyncWindow(Window);
          Check((SDL_GetDisplayForWindow(Window) = Display^) AND Button.Down, 'Move the same live tool window to a second SDL display');
          Break;
        end;
        Inc(Display);
      end;
    finally
      SDL_free(Displays);
    end;
    Check(SDL_GetWindowPosition(AMain, @MX, @MY) AND SDL_GetWindowPosition(Window, @WX, @WY), 'Read both desktop window origins');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 18, 12);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, MX - WX + 294, MY - WY + 100);
    AHost.Render;
    Check((Tool.Parent = Workspace) AND (Tool.Align = gaRight) AND Button.Down, 'Desktop drop redocks live controls at allowed scaled edge');
    Check(SDL_GetWindowFromID(ID) = nil, 'Redock releases native peer');
    Check((AHost.FrameStats.DesktopCount = 0) AND (AHost.FrameStats.SurfaceBytes = 0) AND (AHost.FrameStats.Readbacks = 0),
      'Redocking releases monitored desktop resources');
    AHost.Profiling:=False;
    Check(AHost.FloatOnDesktop(Tool, GuiPoint(50, 60)), 'Programmatic desktop placement');
    Window:=AHost.DesktopWindowFor(Tool);
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_CLOSE_REQUESTED;
    Event.window.windowID:=SDL_GetWindowID(Window);
    AHost.ProcessEvent(Event);
    AHost.Render;
    Check(NOT Tool.Visible AND NOT Tool.DesktopFloating AND (Tool.Parent = Workspace), 'Native close preserves reopenable palette');
    Tool.Visible:=True;
    Check(AHost.FloatOnDesktop(Tool, GuiPoint(50, 60)), 'Reopen desktop palette');
    Tool.FloatScope:=gtfsWorkspace;
    AHost.Render;
    Check((Tool.Parent = Workspace) AND (Tool.Align = gaRight), 'Changing scope returns to last allowed dock');
    Tool.FloatScope:=gtfsDesktop;
    Check(AHost.FloatOnDesktop(Tool, GuiPoint(50, 60)), 'Detach before workspace teardown');
    ID:=SDL_GetWindowID(AHost.DesktopWindowFor(Tool));
    FreeAndNil(Workspace);
    AHost.Render;
    Check(SDL_GetWindowFromID(ID) = nil, 'Destroying workspace releases floating palette and native peer');
  finally
    Workspace.Free;
    SDL_DestroyTexture(Texture);
  end;
end;

procedure TestDockingDesktop(AHost: TGuiSDL3Host; AMain: PSDL_Window);
var
  Dock: TGuiDockSpace;
  Client: TGuiPanel;
  Name: TGuiEdit;
  Host: TGuiDialog;
  Window: PSDL_Window;
  Event: TSDL_Event;
  R: TGuiRect;
  Scale: TGuiFloat;
  MX, MY, WX, WY: Integer;
  ID: TSDL_WindowID;

  procedure InspectDesktop;
  var
    Tools: TGuiDevTools;
    Lines: TStringList;
    Catalog: TGuiResourceCatalog;
    R: TGuiRect;
  begin
    Tools:=TGuiDevTools.Create(AHost.Context);
    Lines:=TStringList.Create;
    Catalog:=TGuiResourceCatalog.Create;
    AHost.Profiling:=True;
    try
      R:=Name.AbsoluteBounds;
      Tools.Picking:=True;
      DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, Round(R.Left + 5), Round(R.Top + 5));
      DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, Round(R.Left + 5), Round(R.Top + 5));
      Check((Tools.Selected = Name) AND NOT Tools.Picking, 'Runtime picker selects original editor in the detached context');
      AHost.Render;
      Tools.DescribeFrame(AHost.FrameStats, Lines);
      Check((Tools.SelectedPrimitives > 0) AND (Tools.SelectedBatches > 0) AND (Pos('TGuiEdit', Tools.PaintSamples.Text) > 0) AND
        (Pos('Selected', Lines.Text) > 0), 'Selected desktop control contributes its own paint cost to frame inspection');
      Catalog.RegisterRegion('left', Pointer(1), GuiRect(0, 0, 10, 10));
      Catalog.RegisterRegion('right', Pointer(1), GuiRect(10, 0, 10, 10));
      GuiDescribeResources(Catalog, AHost.Canvas.Fonts, AHost.FontRenderer, Lines);
      FreeAndNil(Catalog);
      Check((Pos('1 textures    2 registered regions', Lines.Text) > 0) AND (Pos('right', Lines.Text) > 0),
        'Resource snapshots group atlas regions and retain no borrowed handles');
    finally
      Tools.Free;
      Catalog.Free;
      Lines.Free;
      AHost.Profiling:=False;
    end;
    Check(NOT Assigned(AHost.Context.Observer) AND NOT Assigned(AHost.ContextForWindow(Window).Observer) AND
      NOT Assigned(AHost.FrameStats.OnPaintSample), 'Detaching tools removes desktop and paint hooks');
  end;

  procedure Tear;
  begin
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 48, 28);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 480, 100);
    Window:=AHost.DesktopWindowFor(Host);
    Check(Assigned(Window) AND Host.DesktopFloating AND AHost.WantsMouse(AMain), 'Tab becomes a live native window during drag');
  end;

begin
  Dock:=TGuiDockSpace.Create;
  AHost.Context.Root.Add(Dock);
  try
    Dock.FloatScope:=gtfsDesktop;
    Dock.Bounds:=GuiRect(0, 0, 196, 96);
    Client:=Dock.AddPanel('viewer', 'Viewer');
    Name:=TGuiEdit.Create;
    Name.Text:='Original';
    Client.Add(Name);
    Name.Bounds:=GuiRect(1, 1, 80, 24);
    Dock.AddPanel('edit', 'Edit', 'viewer');
    Host:=Dock.Windows['viewer'];
    Dock.Panels['viewer'].FloatingBounds:=GuiRect(8, 8, 140, 80);
    Dock.Select('edit');
    AHost.Render;
    Tear;
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.key:=SDLK_ESCAPE;
    Event.key.windowID:=SDL_GetWindowID(AMain);
    AHost.ProcessEvent(Event);
    AHost.Render;
    Check(Dock.Panels['viewer'].Docked AND NOT Host.DesktopFloating AND (Dock.SelectedID = 'edit') AND NOT Host.Visible,
      'Escape on a native tear-off restores the original active tab');
    Dock.Select('viewer');
    AHost.Context.SetFocus(Name);
    Dock.SaveLayout('Inside');
    Tear;
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 480, 100);
    AHost.Render;
    Check(Host.DesktopFloating AND NOT AHost.WantsMouse(AMain) AND (Host.ClientPanel = Client), 'Release retains the same live detached document');
    SDL_SyncWindow(Window);
    Check(Host.DesktopPlacement(R, Scale) AND (R.Width = 140) AND (R.Height = 80) AND (Scale > 0),
      'Detached placement includes SDL dimensions and display scale');
    Check(Host.RestoreDesktopPlacement(GuiRect(-20000, -20000, 140, 80), Scale), 'SDL peer recovers an offscreen placement');
    Check(Host.DesktopPlacement(R, Scale) AND (R.Left > -20000) AND (R.Top > -20000), 'Recovery uses a reachable monitor work area');
    InspectDesktop;
    Dock.SaveLayout('Outside');
    Dock.RestoreLayout('Inside');
    AHost.Render;
    Check(NOT Host.DesktopFloating AND Host.Visible AND (Name.Text = 'Original'), 'Restoring embedded workspace recalls native document');
    Dock.RestoreLayout('Outside');
    AHost.Render;
    Window:=AHost.DesktopWindowFor(Host);
    Check(Assigned(Window) AND Host.DesktopFloating AND (Host.ClientPanel = Client), 'Restoring desktop workspace reopens the original document');
    SDL_SyncWindow(Window);
    Check(SDL_GetWindowPosition(AMain, @MX, @MY) AND SDL_GetWindowPosition(Window, @WX, @WY), 'Read scaled workspace and peer origins');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 20, 12);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_MOTION, MX - WX + 180, MY - WY + 28);
    Check(Dock.Dragging AND (Dock.PreviewBounds.Width > 0), 'Desktop title drag shows an in-host target preview');
    SDL_SyncWindow(Window);
    SDL_GetWindowPosition(Window, @WX, @WY);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, MX - WX + 180, MY - WY + 28);
    AHost.Render;
    Check(NOT Host.DesktopFloating AND Dock.Panels['viewer'].Docked AND NOT Dock.Dragging AND (Host.ClientPanel = Client),
      'Desktop drop on the tab strip redocks through scaled coordinates');
    Dock.Detach('viewer', GuiRect(16, 16, 130, 80), True);
    Window:=AHost.DesktopWindowFor(Host);
    AHost.ContextForWindow(Window).SetFocus(Name);
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.key:=Ord('w');
    Event.key.mod_:=SDL_KMOD_CTRL;
    Event.key.windowID:=SDL_GetWindowID(Window);
    AHost.ProcessEvent(Event);
    AHost.Render;
    Check(NOT Host.DesktopFloating AND NOT Dock.Panels['viewer'].Visible, 'Ctrl+W closes a focused native document');
    Dock.Detach('viewer', GuiRect(16, 16, 130, 80), True);
    Window:=AHost.DesktopWindowFor(Host);
    ID:=SDL_GetWindowID(Window);
    FreeAndNil(Dock);
    AHost.Render;
    Check(SDL_GetWindowFromID(ID) = nil, 'Destroying DockSpace releases detached documents and anchors');
  finally
    Dock.Free;
  end;
end;

type
  TFileDropProbe = class
    FCalls: Integer;
    FPaths: TGuiFilePaths;
    FTarget: TGuiControl;
    FPoint: TGuiPoint;
    function Accept(Sender: TGuiControl; const APosition: TGuiPoint): Boolean;
    procedure Receive(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
  end;

function TFileDropProbe.Accept(Sender: TGuiControl; const APosition: TGuiPoint): Boolean;
begin
  Result:=APosition.X > Sender.AbsoluteBounds.Left + 6;
end;

procedure TFileDropProbe.Receive(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
var I: Integer;
begin
  Inc(FCalls);
  FPaths:=APaths;
  FTarget:=Sender;
  FPoint:=APosition;
  if Sender IS TGuiListBox then
    for I:=0 to High(APaths) do TGuiListBox(Sender).AddItem(APaths[I]);
end;

procedure TestFileDrops(AHost: TGuiSDL3Host; AMain: PSDL_Window);
var
  Probe: TFileDropProbe;
  Dialog: TGuiDialog;
  Assets: TGuiListBox;
  Window: PSDL_Window;
  Target: TGuiPanel;
  Peer: TGuiContext;
  Event: TSDL_Event;
  Name: UTF8String;
  procedure Drop(W: PSDL_Window; K: TSDL_EventType; X, Y: Single; const AName: UTF8String = '');
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=K;
    Event.drop.windowID:=SDL_GetWindowID(W);
    Event.drop.x:=X;
    Event.drop.y:=Y;
    Event.drop.data:=PAnsiChar(AName);
    AHost.ProcessEvent(Event);
  end;
begin
  Probe:=TFileDropProbe.Create;
  Target:=TGuiPanel.Create;
  AHost.Context.Root.Add(Target);
  Target.Bounds:=GuiRect(0, 0, 190, 96);
  Target.OnFileOver:=Probe.Accept;
  Target.OnFileDrop:=Probe.Receive;
  Dialog:=TGuiDialog.Create;
  Target.Add(Dialog);
  try
    Dialog.MinWidth:=0;
    Dialog.MinHeight:=0;
    Dialog.Bounds:=GuiRect(10, 4, 150, 88);
    Dialog.Padding:=GuiBoxLTRB(4, 32, 4, 4);
    Dialog.WindowMode:=gdwmResizable;
    Dialog.FloatScope:=gtfsDesktop;
    Assets:=TGuiListBox.Create;
    Dialog.ClientPanel.Add(Assets);
    Assets.Align:=gaClient;
    Assets.OnFileDrop:=Probe.Receive;
    AHost.Context.UpdateLayout;
    Check(AHost.FloatOnDesktop(Dialog, GuiPoint(30, 30)), 'Detach asset browser for file drops');
    Window:=AHost.DesktopWindowFor(Dialog);
    Peer:=AHost.Context.Peers[AHost.Context.PeerCount - 1];
    AHost.Render;
    Drop(AMain, SDL_EVENT_DROP_BEGIN, 0, 0);
    Drop(AMain, SDL_EVENT_DROP_POSITION, 4, 12);
    Check(AHost.Context.FileDropTarget = nil, 'File preview respects target veto');
    Drop(AMain, SDL_EVENT_DROP_POSITION, 60, 42);
    Check(AHost.Context.FileDropTarget = Target, 'Main window previews accepted drop target');
    Drop(AMain, SDL_EVENT_DROP_FILE, 60, 42, 'workspace.wav');
    Drop(AMain, SDL_EVENT_DROP_COMPLETE, 0, 0);
    Check((Probe.FCalls = 1) AND (Probe.FTarget = Target) AND (Probe.FPoint.X = 30) AND
      (Probe.FPoint.Y = 21), 'Main file drop uses scaled renderer coordinates');
    Drop(Window, SDL_EVENT_DROP_BEGIN, 0, 0);
    Drop(Window, SDL_EVENT_DROP_POSITION, 32, 54);
    Check((Peer.FileDropTarget = Assets) AND NOT Assigned(AHost.Context.FileDropTarget), 'Detached preview stays in its own context');
    AHost.Render;
    Name:='file-xx.png';
    Name[6]:=AnsiChar($C3);
    Name[7]:=AnsiChar($A9);
    Drop(Window, SDL_EVENT_DROP_FILE, 32, 54, Name);
    Drop(Window, SDL_EVENT_DROP_FILE, 32, 54, 'second.mov');
    Check(Probe.FCalls = 1, 'File batch waits for SDL completion');
    Drop(Window, SDL_EVENT_DROP_COMPLETE, 0, 0);
    Check((Probe.FCalls = 2) AND (Probe.FTarget = Assets) AND (Assets.ItemCount = 2) AND
      (Assets.Items[0] = String(Name)) AND (Assets.Items[1] = 'second.mov') AND
      (Probe.FPoint.X = 32) AND (Peer.FileDropTarget = nil), 'Detached browser imports multiple paths once and in order');
    Drop(Window, SDL_EVENT_DROP_BEGIN, 0, 0);
    Drop(Window, SDL_EVENT_DROP_FILE, 32, 54, 'cancel.mov');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.windowID:=SDL_GetWindowID(Window);
    Event.key.key:=SDLK_ESCAPE;
    AHost.ProcessEvent(Event);
    Drop(Window, SDL_EVENT_DROP_COMPLETE, 0, 0);
    Check((Probe.FCalls = 2) AND Dialog.DesktopFloating AND (Peer.FileDropTarget = nil), 'Escape cancels files and leaves desktop dialog open');
    Drop(Window, SDL_EVENT_DROP_BEGIN, 0, 0);
    Drop(Window, SDL_EVENT_DROP_FILE, 32, 54, 'stale.mov');
    Assets.Free;
    Drop(Window, SDL_EVENT_DROP_COMPLETE, 0, 0);
    Check((Probe.FCalls = 2) AND (Peer.FileDropTarget = nil), 'Destroying a drop target cancels pending paths');
    Drop(AMain, SDL_EVENT_DROP_BEGIN, 0, 0);
    Drop(AMain, SDL_EVENT_DROP_FILE, 60, 42, 'leave.mov');
    AHost.Context.ClearHover;
    Drop(AMain, SDL_EVENT_DROP_COMPLETE, 0, 0);
    Check(Probe.FCalls = 2, 'Leaving a window clears the preview and pending batch');
  finally
    Target.Free;
    Probe.Free;
  end;
end;

procedure TestDesktopPrompts(AHost: TGuiSDL3Host);
var
  Overlay: TGuiModalOverlay;
  Msg: TGuiMessageDialog;
  Input: TGuiInputDialog;
  Progress: TGuiProgressDialog;
  Window: PSDL_Window;
  procedure Present(D: TGuiDialog);
  begin
    D.FloatScope:=gtfsDesktop;
    Overlay:=TGuiModalOverlay.CreateWithDialog(D);
    Overlay.Bounds:=AHost.Context.Root.Bounds;
    AHost.Context.ShowModal(Overlay);
    AHost.Context.UpdateLayout;
    D.Activate;
    Check(D.FloatOnDesktop, D.ClassName + ' detaches');
    Window:=AHost.DesktopWindowFor(D);
    AHost.Render;
  end;
  procedure Key(AKey: TSDL_Keycode);
  var E: TSDL_Event;
  begin
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_KEY_DOWN;
    E.key.windowID:=SDL_GetWindowID(Window);
    E.key.key:=AKey;
    AHost.ProcessEvent(E);
  end;
begin
  Msg:=TGuiMessageDialog.Create;
  Msg.Confirmation:=True;
  Present(Msg);
  try
    AHost.ContextForWindow(Window).SetFocus(Msg.DefaultButton);
    Key(SDLK_RETURN);
    Check((Msg.ModalResult = gmrYes) AND NOT Msg.DesktopFloating AND (AHost.Context.ModalControl = nil),
      'Desktop confirmation returns result');
  finally
    Overlay.Free;
  end;
  Input:=TGuiInputDialog.Create;
  Input.SetNumericRange(1, 10);
  Present(Input);
  try
    AHost.ContextForWindow(Window).SetFocus(Input.Edit);
    Input.Edit.Text:='0';
    Key(SDLK_RETURN);
    Check(Input.DesktopFloating AND (Input.ErrorText <> '') AND Input.Edit.Focused, 'Desktop invalid number keeps focus');
    Input.Edit.Text:='2.5';
    Key(SDLK_RETURN);
    Check((Input.ModalResult = gmrOk) AND (Input.Number = 2.5) AND NOT Input.DesktopFloating, 'Desktop input accepts number');
  finally
    Overlay.Free;
  end;
  Progress:=TGuiProgressDialog.Create;
  Progress.Start(True);
  Present(Progress);
  try
    Progress.Report(13);
    Key(SDLK_ESCAPE);
    Check(Progress.CancelRequested AND Progress.DesktopFloating AND (Progress.Progress.Value = 13), 'Desktop Escape requests cancellation');
    Progress.Finish;
    Check((Progress.ModalResult = gmrCancel) AND NOT Progress.DesktopFloating AND (AHost.Context.ModalControl = nil),
      'Desktop job cancellation acknowledged');
  finally
    Overlay.Free;
  end;
end;

procedure TestDesktopDialog(AHost: TGuiSDL3Host; AMain: PSDL_Window);
var
  Workspace: TGuiPanel;
  Dialog: TGuiDialog;
  Overlay, Nested: TGuiModalOverlay;
  Command: TGuiAction;
  Edit: TGuiEdit;
  Window: PSDL_Window;
  ID: TSDL_WindowID;
  MX, MY, WX, WY: Integer;
  WorkArea: TSDL_Rect;
  Event: TSDL_Event;
  procedure PressKey(AWindow: PSDL_Window; AKey: TSDL_Keycode);
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.windowID:=SDL_GetWindowID(AWindow);
    Event.key.key:=AKey;
    AHost.ProcessEvent(Event);
  end;
begin
  Workspace:=TGuiPanel.Create;
  AHost.Context.Root.Add(Workspace);
  Workspace.Bounds:=GuiRect(0, 0, 160, 90);
  Dialog:=TGuiDialog.Create;
  Workspace.Add(Dialog);
  Command:=TGuiAction.Create('peer', 'Peer command');
  try
    Command.AutoCheck:=True;
    Command.SetShortcut(SDLK_F7, []);
    AHost.Context.Shortcuts.RegisterAction(Command);
    Dialog.MinWidth:=0;
    Dialog.MinHeight:=0;
    Dialog.Bounds:=GuiRect(12, 8, 92, 68);
    Dialog.WindowMode:=gdwmResizable;
    Dialog.TitleButtons:=[gdbClose];
    Edit:=TGuiEdit.Create;
    Edit.Text:='Original';
    Dialog.ClientPanel.Add(Edit);
    AHost.Context.UpdateLayout;
    Check(NOT AHost.FloatOnDesktop(Dialog, GuiPoint(30, 30)), 'Dialogs default to workspace floating');
    Dialog.FloatScope:=gtfsDesktop;
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 60, 40);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 360, 40);
    Check(Dialog.DesktopFloating, 'Dialog tears off while the mouse is held');
    PressKey(AMain, SDLK_ESCAPE);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 360, 40);
    Check((Dialog.Parent = Workspace) AND (Dialog.Bounds.Left = 12) AND (Dialog.Bounds.Top = 8),
      'Escape restores original dialog placement');
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 60, 40);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 174, 40);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 174, 40);
    Check(Dialog.DesktopFloating, 'A dialog one unit beyond the right edge stays detached with the pointer inside');
    Dialog.ReturnToWorkspace;
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_DOWN, 60, 40);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_MOTION, 360, 40);
    DesktopMouse(AHost, AMain, SDL_EVENT_MOUSE_BUTTON_UP, 360, 40);
    Window:=AHost.DesktopWindowFor(Dialog);
    Check(Assigned(Window) AND (Window <> AMain), 'Dialog release outside keeps a separate SDL window');
    Check((SDL_GetWindowFlags(Window) AND SDL_WINDOW_RESIZABLE) <> 0, 'Resizable desktop dialog retains resize handles');
    SDL_SetWindowSize(Window, 121, 76);
    SDL_SyncWindow(Window);
    AHost.Render;
    Check((Dialog.Bounds.Width = 121) AND (Dialog.Bounds.Height = 76), 'Native resize arranges the live dialog');
    Dialog.Padding:=GuiBoxLTRB(4, 33, 4, 4);
    Edit.Align:=gaClient;
    Dialog.DesktopOnDemand:=True;
    AHost.Profiling:=True;
    AHost.Render;
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 30, 40);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, 30, 40);
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_MOUSE_LEAVE;
    Event.window.windowID:=SDL_GetWindowID(Window);
    AHost.ProcessEvent(Event);
    AHost.Render;
    AHost.Render;
    Check(Edit.Focused AND (AHost.FrameStats.Readbacks = 1), 'Focused editor keeps presenting blinking caret while pointer is away');
    Check(AHost.WantsKeyboard(Window) AND AHost.WantsTextInput(Window) AND NOT AHost.WantsTextInput(AMain),
      'Detached editor requests input only for its own SDL window');
    Check(NOT AHost.WantsMouse(Window), 'Desktop pointer leave releases mouse interest outside of capture');
    PressKey(Window, SDLK_F7);
    Check(Command.Checked, 'Detached editor routes unmatched key to owner application');
    Command.Checked:=False;
    AHost.Profiling:=False;
    Dialog.DesktopOnDemand:=False;
    Dialog.Minimize;
    AHost.Render;
    Check(Dialog.Bounds.Height = Dialog.TitleBarHeight + 2, 'Detached minimize collapses to skinned title');
    Dialog.Restore;
    AHost.Render;
    Check(Dialog.Bounds.Height = 76, 'Detached restore recovers normal size');
    if SDL_GetDisplayUsableBounds(SDL_GetDisplayForWindow(Window), @WorkArea) then
    begin
      Dialog.Maximize;
      AHost.Render;
      Check((Dialog.Bounds.Width = WorkArea.w) AND (Dialog.Bounds.Height = WorkArea.h),
        'Detached maximize fills the current monitor work area');
      Dialog.Restore;
      AHost.Render;
      Check((Dialog.Bounds.Width = 121) AND (Dialog.Bounds.Height = 76), 'Restore from desktop maximize retains normal size');
    end;
    Dialog.FloatScope:=gtfsWorkspace;
    Check((Dialog.Parent = Workspace) AND NOT Dialog.DesktopFloating AND (Edit.Text = 'Original') AND
      (Dialog.Bounds.Width = 121), 'Scope change recalls the same contents at their resized width');
    Dialog.FloatScope:=gtfsDesktop;
    Check(Dialog.FloatOnDesktop, 'Reopen resized desktop dialog');
    Window:=AHost.DesktopWindowFor(Dialog);
    Check(SDL_GetWindowPosition(AMain, @MX, @MY) AND SDL_GetWindowPosition(Window, @WX, @WY),
      'Read dialog and workspace origins');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 14, 12);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, MX - WX + 60, MY - WY + 54);
    Check(Dialog.DesktopFloating, 'A resized desktop dialog crossing the bottom edge stays detached');
    SDL_SyncWindow(Window);
    Check(SDL_GetWindowPosition(Window, @WX, @WY), 'Read moved desktop dialog origin');
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_DOWN, 14, 12);
    DesktopMouse(AHost, Window, SDL_EVENT_MOUSE_BUTTON_UP, MX - WX + 60, MY - WY + 44);
    Check((Dialog.Parent = Workspace) AND (Dialog.Bounds.Left = 16) AND (Dialog.Bounds.Top = 10),
      'Dropping detached dialog over scaled workspace restores pointer-relative placement');
    Dialog.WindowMode:=gdwmFixed;
    Dialog.ShowTitleBar:=False;
    Check(Dialog.FloatOnDesktop, 'Fixed titleless dialog toggles onto desktop at its current position');
    Dialog.ReturnToWorkspace;
    Check((Dialog.Parent = Workspace) AND (Dialog.FloatScope = gtfsDesktop),
      'Returning explicitly keeps desktop floating available');
    Check(Dialog.FloatOnDesktop, 'Toggle the same fixed window back to desktop');
    Window:=AHost.DesktopWindowFor(Dialog);
    Check((SDL_GetWindowFlags(Window) AND SDL_WINDOW_RESIZABLE) = 0, 'Fixed desktop dialog keeps fixed frame');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_CLOSE_REQUESTED;
    Event.window.windowID:=SDL_GetWindowID(Window);
    AHost.ProcessEvent(Event);
    Check((Dialog.Parent = Workspace) AND NOT Dialog.Visible AND (Dialog.ModalResult = gmrClose),
      'Native close delivers dialog result and original ownership');
    Dialog.Visible:=True;
    Dialog.WindowMode:=gdwmEmbedded;
    Check(NOT AHost.FloatOnDesktop(Dialog, GuiPoint(20, 20)), 'Embedded dialog remains part of its parent layout');
    Dialog.WindowMode:=gdwmMovable;

    Overlay:=TGuiModalOverlay.CreateWithDialog(Dialog);
    try
      AHost.Context.ShowModal(Overlay);
      Check(AHost.FloatOnDesktop(Dialog, GuiPoint(50, 50)), 'Modal overlay allows its dialog to detach');
      Check(Overlay.Dialog = Dialog, 'Overlay keeps access to its detached live dialog');
      Window:=AHost.DesktopWindowFor(Dialog);
      PressKey(Window, SDLK_F7);
      Check(NOT Command.Checked, 'Detached modal shields owner application shortcuts');
      AHost.Context.Shortcuts.RegisterAction(Command, Dialog);
      AHost.ContextForWindow(Window).SetFocus(Edit);
      PressKey(Window, SDLK_F7);
      Check(Command.Checked, 'Owner registration scoped to the detached dialog remains active');
      Nested:=TGuiModalOverlay.Create;
      try
        AHost.Context.ShowModal(Nested);
        AHost.Render;
        Check((SDL_GetWindowFlags(Window) AND SDL_WINDOW_HIDDEN) <> 0,
          'A detached dialog yields the screen to a newer in-host modal');
        PressKey(Window, SDLK_ESCAPE);
        Check(Dialog.DesktopFloating AND Dialog.Visible AND (AHost.Context.ModalControl = Nested),
          'Nested modal blocks keyboard input to the detached dialog');
        AHost.Context.CloseModal(Nested);
        AHost.Render;
        Check((SDL_GetWindowFlags(Window) AND SDL_WINDOW_HIDDEN) = 0,
          'Closing the newer modal reveals the same desktop window');
      finally
        Nested.Free;
      end;
      PressKey(Window, SDLK_ESCAPE);
      Check((Dialog.Parent = Overlay) AND NOT Overlay.Visible AND (Dialog.ModalResult = gmrCancel) AND
        (AHost.Context.ModalControl = nil), 'Escape closes detached modal through its original overlay');
      Dialog.Visible:=True;
      AHost.Context.ShowModal(Overlay);
      Check(AHost.FloatOnDesktop(Dialog, GuiPoint(50, 50)), 'Reopened modal can float again');
      AHost.Context.CloseModal(Overlay);
      AHost.Render;
      Check((Dialog.Parent = Overlay) AND NOT Dialog.DesktopFloating, 'Closing overlay recalls its desktop window');
      AHost.Context.ShowModal(Dialog);
      Check(AHost.FloatOnDesktop(Dialog, GuiPoint(50, 50)) AND (AHost.Context.ModalControl = Dialog),
        'Direct modal preserves the owner input barrier while detached');
      AHost.Context.CloseModal(Dialog);
      AHost.Render;
      Check(NOT Dialog.Visible AND NOT Dialog.DesktopFloating AND (AHost.Context.ModalControl = nil),
        'Owner can dismiss direct desktop modal by original dialog identity');
      Workspace.Add(Dialog);
    finally
      Overlay.Free;
    end;
    Dialog.Visible:=True;
    Check(AHost.FloatOnDesktop(Dialog, GuiPoint(50, 50)), 'Detach before destroying original owner');
    ID:=SDL_GetWindowID(AHost.DesktopWindowFor(Dialog));
    FreeAndNil(Workspace);
    AHost.Render;
    Check(SDL_GetWindowFromID(ID) = nil, 'Destroying the dialog owner releases the native window');
  finally
    Command.Free;
    Workspace.Free;
  end;
end;

procedure SetStyleDrawable(AControl: TGuiControl; ASlot: TStyleDrawableSlot; const AValue: TGuiDrawable);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  case ASlot of
    sdsBackground: CurrentStyle.Background:=AValue;
    sdsHoverBackground: CurrentStyle.HoverBackground:=AValue;
    sdsPressedBackground: CurrentStyle.PressedBackground:=AValue;
    sdsCheckedBackground: CurrentStyle.CheckedBackground:=AValue;
    sdsSelection: CurrentStyle.Selection:=AValue;
    sdsTrack: CurrentStyle.Track:=AValue;
    sdsThumb: CurrentStyle.Thumb:=AValue;
  end;
  AControl.Style:=CurrentStyle;
end;

procedure SetStyleColor(AControl: TGuiControl; ASlot: TStyleColorSlot; const AValue: TGuiColor);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  case ASlot of
    scsBackgroundColor: CurrentStyle.BackgroundColor:=AValue;
    scsCheckedBackgroundColor: CurrentStyle.CheckedBackgroundColor:=AValue;
    scsDisabledBackgroundColor: CurrentStyle.DisabledBackgroundColor:=AValue;
    scsBorderColor: CurrentStyle.BorderColor:=AValue;
    scsCheckedBorderColor: CurrentStyle.CheckedBorderColor:=AValue;
    scsTextColor: CurrentStyle.TextColor:=AValue;
    scsDisabledTextColor: CurrentStyle.DisabledTextColor:=AValue;
  end;
  AControl.Style:=CurrentStyle;
end;

procedure SetStyleFloat(AControl: TGuiControl; ASlot: TStyleFloatSlot; AValue: TGuiFloat);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  case ASlot of
    sfsBorderWidth: CurrentStyle.BorderWidth:=AValue;
    sfsCornerRadius: CurrentStyle.CornerRadius:=AValue;
  end;
  AControl.Style:=CurrentStyle;
end;

procedure SetStyleTextOffset(AControl: TGuiControl; const AValue: TGuiPoint);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  CurrentStyle.TextOffset:=AValue;
  AControl.Style:=CurrentStyle;
end;

procedure SetBoundsWidth(AControl: TGuiControl; AValue: TGuiFloat);
var
  CurrentBounds: TGuiRect;
begin
  CurrentBounds:=AControl.Bounds;
  CurrentBounds.Width:=AValue;
  AControl.Bounds:=CurrentBounds;
end;

procedure UpdateStyleDrawables(AControl: TGuiControl);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  GuiUpdateStyleDrawables(CurrentStyle);
  AControl.Style:=CurrentStyle;
end;

procedure TestColorPicker(ARenderer: PSDL_Renderer);
var
  Context: TGuiContext;
  Canvas: TGuiSDL3Canvas;
  Picker: TGuiColorPicker;
  Probe: TTouchProbe;
  R: TGuiRect;
  C: TGuiColor;
  Surface: PSDL_Surface;
  Changes: Integer;

  procedure Mouse(AKind: TGuiEventKind; X, Y: TGuiFloat);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=gmbLeft;
    Event.Position:=GuiPoint(X, Y);
    Context.ProcessEvent(Event);
  end;

  procedure Key(ACode: Integer; AModifiers: TGuiEventModifiers = []);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=ACode;
    Event.Modifiers:=AModifiers;
    Context.ProcessEvent(Event);
  end;

begin
  Context:=TGuiContext.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Probe:=TTouchProbe.Create;
  try
    Context.Resize(400, 200);
    Picker:=TGuiColorPicker.Create;
    Picker.Bounds:=GuiRect(255, 170, 140, 24);
    Context.Root.Add(Picker);
    Picker.OnChange:=Probe.Clicked;
    Picker.SelectedColor:=GuiColor(12, 34, 56, 78);
    Picker.SelectedColor:=Picker.SelectedColor;
    Check((Picker.Text = '#0C22384E') AND (Probe.Clicks = 1), 'Picker commits programmatic RGBA and ignores duplicate writes');
    Context.SetFocus(Picker);
    Picker.Text:='#AB00xz01';
    Key(13);
    Check((Picker.SelectedColor.R = 12) AND (Probe.Clicks = 1), 'Malformed hex never partially changes the colour');
    Key(27);
    Check(Picker.Text = '#0C22384E', 'Escape restores committed hex');
    Picker.Text:='aBcDeF';
    Key(13);
    Check((Picker.Text = '#ABCDEFFF') AND (Probe.Clicks = 2), 'Six-digit hex commits opaque RGB');
    Picker.Text:='#13572480';
    Key(13);
    Picker.ShowAlpha:=False;
    Picker.Text:='aa33ee';
    Key(13);
    Check((Picker.SelectedColor.A = 128) AND (Picker.Text = '#AA33EE'), 'RGB-only editing preserves opacity');
    Picker.ShowAlpha:=True;
    Picker.SelectedColor:=GuiColor(255, 0, 0);
    Mouse(gekMouseDown, 266, 182);
    Mouse(gekMouseUp, 266, 182);
    R:=Picker.PopupBounds;
    Check(Picker.DroppedDown AND (R.Top < Picker.Bounds.Top) AND (R.Left + R.Width <= 400),
      'Swatch opens above a lower-right anchor inside the viewport');
    Context.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check(Assigned(Surface) AND SDL_ReadSurfacePixel(Surface, Round(R.Left + R.Width - 16), Round(R.Top + 16), @C.R, @C.G, @C.B, @C.A)
        AND (C.R > 220) AND (C.G < 20) AND (C.B < 20), 'Picker paints the current hue at high saturation and brightness');
      Check(SDL_ReadSurfacePixel(Surface, Round(R.Left + 18), Round(R.Top + R.Height - 63), @C.R, @C.G, @C.B, @C.A)
        AND (C.R < 30) AND (C.G < 30) AND (C.B < 30), 'Brightness gradient darkens even the desaturated edge');
    finally
      SDL_DestroySurface(Surface);
    end;
    Picker.SelectedColor:=GuiColor(0, 0, 0);
    Mouse(gekMouseDown, R.Left + 50 + (R.Width - 61) / 3, R.Top + R.Height - 37);
    Mouse(gekMouseUp, R.Left + 50 + (R.Width - 61) / 3, R.Top + R.Height - 37);
    Mouse(gekMouseDown, R.Left + 12, R.Top + 12);
    Mouse(gekMouseMove, R.Left + R.Width + 40, R.Top - 12);
    Mouse(gekMouseUp, R.Left + R.Width + 40, R.Top - 12);
    Check(Picker.Text = '#00FF00FF', 'Captured SV drag clamps at the edge and retains hue chosen while black');
    Mouse(gekMouseDown, R.Left + 50, R.Top + R.Height - 16);
    Mouse(gekMouseUp, R.Left + 50, R.Top + R.Height - 16);
    Check(Picker.Text = '#00FF0000', 'Alpha strip reaches transparent without losing RGB');
    Key($4000004F, [gemShift]);
    Check(Picker.SelectedColor.A = 10, 'Keyboard adjusts active alpha in larger steps with Shift');
    Mouse(gekMouseDown, 12, 12);
    Mouse(gekMouseUp, 12, 12);
    Check(NOT Picker.DroppedDown, 'Outside click dismisses colour overlay');
    Context.SetFocus(Picker);
    Key($4000003D);
    Key(9);
    Key($4000004F);
    Check(Picker.DroppedDown AND (Picker.SelectedColor.B > 0), 'Keyboard can open the picker and reach hue with Tab');
    Context.CancelInput;
    Check(NOT Picker.DroppedDown, 'Window input cancellation closes colour picker');
    Picker.ReadOnly:=True;
    Changes:=Probe.Clicks;
    Mouse(gekMouseDown, 266, 182);
    Mouse(gekMouseUp, 266, 182);
    Check(NOT Picker.DroppedDown AND (Changes = Probe.Clicks), 'Read-only picker prevents visual edits');
  finally
    Context.Free;
    Canvas.Free;
    Probe.Free;
  end;
end;

procedure TestStylePixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  List: TGuiListBox;
  Table: TGuiListView;
  ListStyle: TGuiStyle;
  I: Integer;
  Surface: PSDL_Surface;
  C: TGuiColor;
  function RedAt(X, Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then
      raise Exception.Create('Cannot read style test pixel');
    Result:=C.R;
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Canvas.FillRoundedRect(GuiRect(10, 10, 40, 40), 10, GuiColor(255, 255, 255));
    Canvas.DrawRoundedBorder(GuiRect(60, 10, 40, 40), 10, 2, GuiColor(255, 255, 255));
    Canvas.FillRoundedRect(GuiRect(110, 10, 20, 20), 0, GuiColor(255, 255, 255));
    Canvas.FillRoundedRect(GuiRect(140, 10, 20, 20), 999, GuiColor(255, 255, 255));
    Canvas.PushClipRect(GuiRect(170, 10, 10, 20));
    try
      Canvas.FillRoundedRect(GuiRect(170, 10, 20, 20), 4, GuiColor(255, 255, 255));
    finally
      Canvas.PopClipRect;
    end;
    Canvas.FillRoundedRect(GuiRect(200, 10, 20, 20), 5, GuiColor(255, 255, 255, 128));
    Canvas.FillRoundedRect(GuiRect(230, 10, 0, 20), 5, GuiColor(255, 255, 255));
    Canvas.DrawRoundedBorder(GuiRect(260, 10, 20, 20), 5, 0, GuiColor(255, 255, 255));
    Canvas.DrawLine(GuiPoint(300, 10), GuiPoint(320, 30), 4, GuiColor(255, 255, 255));
    Canvas.DrawLine(GuiPoint(340, 30), GuiPoint(360, 10), 4, GuiColor(255, 255, 255));
    Canvas.DrawSurface(GuiGradientDrawable(GuiColor(240, 0, 0), GuiColor(40, 0, 0)), GuiRect(10, 70, 40, 30), 8);
    Canvas.FillRoundedGradient(GuiRect(60, 70, 40, 30), 8, GuiColor(255, 0, 0, 128), GuiColor(255, 0, 0, 128));
    List:=TGuiListBox.Create;
    try
      List.Bounds:=GuiRect(10, 110, 180, 80);
      List.Padding:=GuiBox(4);
      List.ItemHeight:=20;
      ListStyle:=List.Style;
      ListStyle.Background:=GuiColorDrawable(GuiColor(0, 0, 0));
      ListStyle.Selection:=GuiColorDrawable(GuiColor(200, 0, 0));
      ListStyle.ScrollTrackColor:=GuiColor(0, 0, 0);
      ListStyle.ScrollBarSize:=12;
      List.Style:=ListStyle;
      List.BackgroundColor:=GuiColor(0, 0, 0);
      for I:=0 to 9 do List.AddItem('Row');
      List.SelectedIndex:=0;
      List.Paint(Canvas);
    finally
      List.Free;
    end;
    Table:=TGuiListView.Create;
    try
      Table.Bounds:=GuiRect(220, 110, 160, 80);
      SetStyleDrawable(Table, sdsBackground,GuiColorDrawable(GuiColor(0, 0, 0)));
      SetStyleDrawable(Table, sdsHoverBackground,GuiColorDrawable(GuiColor(200, 0, 0)));
      SetStyleColor(Table, scsBorderColor,GuiColor(255, 255, 255));
      SetStyleFloat(Table, sfsBorderWidth,1);
      SetStyleFloat(Table, sfsCornerRadius,10);
      Table.AddColumn('First', 60);
      Table.AddColumn('Last', 40);
      Table.Paint(Canvas);
    finally
      Table.Free;
    end;
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read style rendering pixels');
    try
      Check((RedAt(10, 10) = 0) AND (RedAt(30, 30) = 255), 'Rounded fill preserves corners and fills center');
      Check((RedAt(16, 10) > 0) AND (RedAt(16, 10) < 255), 'Rounded edge has fractional coverage');
      Check((RedAt(80, 10) = 255) AND (RedAt(80, 30) = 0), 'Rounded border leaves interior untouched');
      Check(RedAt(110, 10) = 255, 'Zero radius retains square rendering');
      Check((RedAt(140, 10) = 0) AND (RedAt(150, 20) = 255), 'Oversized radius clamps to circle');
      Check((RedAt(175, 20) = 255) AND (RedAt(185, 20) = 0), 'Rounded surfaces respect clipping');
      Check(Abs(Integer(RedAt(210, 20)) - 128) <= 1, 'Rounded fill does not overdraw translucent center');
      Check((RedAt(230, 20) = 0) AND (RedAt(270, 10) = 0), 'Empty fill and zero-width border draw nothing');
      Check((RedAt(310, 20) = 255) AND (RedAt(350, 20) = 255) AND
        (RedAt(310, 26) = 0), 'Diagonal strokes fill both directions with bounded thickness');
      Check((RedAt(30, 70) = 240) AND (RedAt(30, 99) = 40) AND (RedAt(10, 70) = 0), 'Gradient has exact endpoints and rounded corners');
      Check((RedAt(30, 84) > 100) AND (RedAt(30, 84) < 200), 'Gradient interpolates interior rows');
      Check(Abs(Integer(RedAt(80, 84)) - 128) <= 1, 'Equal gradient endpoints preserve translucent fill');
      Check(RedAt(170, 124) = 200, 'Row selection extends beyond text viewport');
      Check((RedAt(179, 124) > 50) AND (RedAt(179, 124) < 180),
        'Selection remains visible beneath dim translucent scrollbar lane');
      Check(RedAt(179, 154) = 0, 'Unselected scrollbar lane retains background');
      Check((RedAt(221, 111) = 0) AND (RedAt(378, 111) = 0),
        'List header preserves both rounded outer corners');
      Check((RedAt(378, 130) = 200) AND (RedAt(379, 130) = 255),
        'Last header cell has one outer border and no inset duplicate');
      Check(RedAt(283, 130) = 255, 'Internal header divider remains visible');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Canvas.Free;
  end;
end;

procedure TestChatTailPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TMetricPixelCanvas;
  Chat: TGuiChatBox;
  Surface: PSDL_Surface;
  Side: Integer;
  Normal: Byte;
  function BlueAt(X, Y: Integer): Byte;
  var C: TGuiColor;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Cannot read chat pixel');
    Result:=C.B;
  end;
  procedure CheckTip(AIndex, ADirection: Integer);
  var
    R: TGuiRect;
    X, Y: Integer;
  begin
    R:=Chat.MessageRect(AIndex);
    X:=Round(R.Left);
    if ADirection > 0 then X:=X + Round(R.Width) - 1;
    Y:=Round(R.Top);
    Check((BlueAt(X + ADirection * 5, Y) > 200) AND (BlueAt(X + ADirection * 3, Y + 3) > 100) AND
      (BlueAt(X, Y + 10) > 200), 'Selection follows the top, diagonal and side of the chat bubble');
    Check((BlueAt(X - ADirection * 4, Y + 1) < 80) AND (BlueAt(X + ADirection * 3, Y - 1) < 80),
      'No rounded selection seam inside the tail or fringe above it');
  end;
  function OutgoingBorderBlue: Byte;
  var R: TGuiRect;
  begin
    Chat.Paint(Canvas);
    R:=Chat.MessageRect(1);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read outgoing chat border');
    try
      Result:=BlueAt(Round(R.Left + R.Width) + 4, Round(R.Top));
      Check(Result = BlueAt(Round(R.Left + R.Width) - 1, Round(R.Top) + 10), 'Tail and body share the outline colour');
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
begin
  Canvas:=TMetricPixelCanvas.Create(ARenderer);
  Chat:=TGuiChatBox.Create;
  try
    Chat.Bounds:=GuiRect(10, 10, 340, 170);
    GuiApplyTheme(Chat, GuiStudioTheme);
    Chat.AddIncoming('Incoming');
    Chat.AddOutgoing('Outgoing');
    for Side:=0 to 1 do
    begin
      Chat.SelectedIndex:=Side;
      Chat.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer, nil);
      Check(Assigned(Surface), 'Read selected chat bubble');
      try
        CheckTip(Side, Side * 2 - 1);
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
    Chat.SelectedIndex:=-1;
    Normal:=OutgoingBorderBlue;
    Chat.SelectionColor:=GuiColor(82, 211, 169);
    Chat.SelectedIndex:=1;
    Check(OutgoingBorderBlue = 169, 'Custom selection colour reaches the chat tail');
    Chat.ShowSelection:=False;
    Check((OutgoingBorderBlue = Normal) AND (Chat.SelectedIndex = 1), 'Hiding the outline restores the ordinary bubble border');
    Chat.ShowSelection:=True;
    Chat.SelectionColor:=GuiColor(0, 0, 0, 0);
    Check(OutgoingBorderBlue = Chat.Style.FocusedBorderColor.B, 'Zero alpha restores the theme selection colour');
  finally
    Chat.Free;
    Canvas.Free;
  end;
end;

procedure TestStudioPixels(ARenderer: PSDL_Renderer);
var
  Button: TGuiButton;
  Canvas: TGuiSDL3Canvas;
  List: TGuiListBox;
  Table: TGuiListView;
  Header: TGuiHeaderControl;
  Dialog: TGuiDialog;
  Theme: TGuiTheme;
  Style: TGuiStyle;
  Surface: PSDL_Surface;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read Studio pixel');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  List:=TGuiListBox.Create;
  Table:=TGuiListView.Create;
  Header:=TGuiHeaderControl.Create;
  Dialog:=TGuiDialog.Create;
  Button:=TGuiButton.Create;
  try
    Theme:=GuiStudioTheme;
    Theme.SurfaceGradientStrength:=0;
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    List.Bounds:=GuiRect(10, 10, 170, 80);
    List.AddItem('');
    List.SelectedIndex:=0;
    GuiApplyTheme(List, Theme);
    List.Paint(Canvas);
    Table.Bounds:=GuiRect(200, 10, 180, 100);
    Table.AddColumn('', 80);
    Table.AddColumn('', 80);
    GuiApplyTheme(Table, Theme);
    Table.Paint(Canvas);
    Header.Bounds:=GuiRect(200, 130, 180, 28);
    Header.AddColumn('', 80);
    GuiApplyTheme(Header, Theme);
    Header.Paint(Canvas);
    Dialog.Bounds:=GuiRect(200, 162, 180, 38);
    Dialog.WindowMode:=gdwmMovable;
    GuiApplyTheme(Dialog, Theme);
    Dialog.Paint(Canvas);
    Style:=GuiThemeStyle(Theme, gtrButton);
    Style.CornerRadius:=0;
    GuiPaintFocusIndicator(Canvas, GuiRect(10, 110, 70, 50), Style);
    Style.FocusHaloStrength:=0.18;
    GuiPaintFocusIndicator(Canvas, GuiRect(100, 110, 70, 50), Style);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read Studio rendering pixels');
    try
      Check((PixelAt(14, 25).R = Theme.SelectionBackground.R) AND
        (PixelAt(160, 25).B = Theme.SelectionBackground.B), 'Studio row selection is full width without an accent stripe');
      Check((PixelAt(220, 25).R = Theme.HeaderBackground.R) AND
        (PixelAt(220, 140).R = Theme.HeaderBackground.R), 'Table and standalone header use the same dedicated surface');
      Check(PixelAt(220, 80).R = Theme.SurfaceBackground.R, 'Header override leaves the table body recessed');
      Check(PixelAt(220, 170).R = Theme.HeaderBackground.R, 'Dialog title bar uses the dedicated header surface');
      Check((PixelAt(11, 130).R = 0) AND (PixelAt(12, 130).R = Theme.FocusAccent.R),
        'Disabling halo retains a crisp keyboard focus outline');
      Check(PixelAt(101, 130).R > 0, 'Focus halo remains available to other themes');
    finally
      SDL_DestroySurface(Surface);
    end;
    Style:=Header.Style;
    Style.HeaderBackground:=GuiColorDrawable(GuiColor(17, 88, 133));
    Header.Style:=Style;
    Header.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read custom header pixels');
    try
      Check((PixelAt(220, 140).B = 133) AND (PixelAt(370, 140).B = 133),
        'Per-control header override covers cells and unused header space');
    finally
      SDL_DestroySurface(Surface);
    end;
    SDL_SetRenderDrawColor(ARenderer, 150, 150, 150, 255);
    SDL_RenderClear(ARenderer);
    Theme:=GuiStudioTheme;
    Button.Bounds:=GuiRect(10, 10, 80, 30);
    GuiApplyTheme(Button, Theme);
    Button.Paint(Canvas);
    Dialog.Bounds:=GuiRect(10, 70, 150, 70);
    GuiApplyTheme(Dialog, Theme);
    Dialog.Paint(Canvas);
    Theme.SurfaceHighlight:=GuiColor(255, 255, 255, 0);
    Theme.PopupShadow:=GuiColor(0, 0, 0, 0);
    Button.Bounds:=GuiRect(210, 10, 80, 30);
    GuiApplyTheme(Button, Theme);
    Button.Paint(Canvas);
    Dialog.Bounds:=GuiRect(210, 70, 150, 70);
    GuiApplyTheme(Dialog, Theme);
    Dialog.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read surface effect pixels');
    try
      Check((PixelAt(50, 11).R > PixelAt(250, 11).R) AND (PixelAt(50, 20).R = PixelAt(250, 20).R),
        'Button highlight affects only the top inset');
      Check((PixelAt(162, 100).R < PixelAt(166, 100).R) AND (PixelAt(166, 100).R < 150) AND
        (PixelAt(362, 100).R = 150), 'Dialog shadows fade towards the outside and accept transparent overrides');
      Check(PixelAt(90, 140).R < PixelAt(90, 144).R, 'Shadow starts at the bottom edge without a gap');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Button.Free;
    Dialog.Free;
    Header.Free;
    Table.Free;
    List.Free;
    Canvas.Free;
  end;
end;

procedure TestReorderConnectorPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  List: TGuiListBox;
  Surface: PSDL_Surface;
  procedure PointerAt(AKind: TGuiEventKind; AY: Single);
  var Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=gmbLeft;
    Event.Position:=GuiPoint(42, AY);
    List.HandleEvent(Event);
  end;
  procedure Render;
  begin
    SDL_DestroySurface(Surface);
    Surface:=nil;
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    List.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read list reorder preview');
  end;
  function IsAccent(AX, AY: Integer): Boolean;
  var R, G, B, A: Byte;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @R, @G, @B, @A) then raise Exception.Create('Cannot read reorder preview pixel');
    Result:=(R = List.Style.CheckedBorderColor.R) AND (G = List.Style.CheckedBorderColor.G) AND (B = List.Style.CheckedBorderColor.B);
  end;
  procedure CheckSourceGaps;
  var GapY: Integer;
  begin
    for GapY IN [52, 72] do
    begin
      PointerAt(gekMouseMove, GapY);
      Render;
      Check(NOT IsAccent(50, GapY) AND NOT IsAccent(14, GapY) AND NOT IsAccent(136, 62) AND NOT IsAccent(145, GapY),
        'Source-adjacent gap hides the insertion marker and connector');
    end;
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  List:=TGuiListBox.Create;
  Surface:=nil;
  try
    GuiApplyTheme(List, GuiStudioTheme);
    List.Bounds:=GuiRect(10, 10, 120, 84);
    List.Padding:=GuiBox(2);
    List.ItemHeight:=20;
    List.ReorderEnabled:=True;
    while List.Items.Count < 8 do List.AddItem('');
    PointerAt(gekMouseDown, 62);
    PointerAt(gekMouseMove, 35);
    Render;
    Check(IsAccent(50, 32) AND NOT IsAccent(145, 42), 'Default marker stays inside the list');
    CheckSourceGaps;
    List.ShowReorderConnector:=True;
    CheckSourceGaps;
    PointerAt(gekMouseMove, 35);
    Render;
    Check(List.SelectedIndex = 0, 'Previewing an unselected source preserves the actual selection');
    Check(IsAccent(50, 52) AND IsAccent(50, 71) AND IsAccent(145, 42) AND IsAccent(136, 32) AND IsAccent(136, 62),
      'Upward preview outlines the source and joins its centre to the target gap outside the scrollbar');
    PointerAt(gekMouseMove, 88);
    Render;
    Check(IsAccent(145, 80) AND IsAccent(136, 91) AND NOT IsAccent(145, 42), 'Downward preview follows the new target');
    List.ScrollY:=80;
    PointerAt(gekMouseMove, 67);
    Render;
    Check(IsAccent(145, 13) AND NOT IsAccent(145, 10) AND NOT IsAccent(136, 13),
      'An offscreen source continues at the viewport edge without drawing a false source arm');
    PointerAt(gekCancel, 67);
    Render;
    Check(NOT IsAccent(145, 40), 'Cancellation removes the connector');
  finally
    SDL_DestroySurface(Surface);
    List.Free;
    Canvas.Free;
  end;
end;

procedure TestPrecisionControlPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  Slider, Vertical: TGuiSlider;
  Range: TGuiRangeSlider;
  Scroll: TGuiScrollBar;
  Theme: TGuiTheme;
  Style: TGuiStyle;
  Event: TGuiEvent;
  Surface: PSDL_Surface;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read precision control pixel');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Slider:=TGuiSlider.Create;
  Vertical:=TGuiSlider.Create;
  Range:=TGuiRangeSlider.Create;
  Scroll:=TGuiScrollBar.Create;
  try
    Theme:=GuiStudioTheme;
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Slider.Bounds:=GuiRect(10, 10, 180, 22);
    GuiApplyTheme(Slider, Theme);
    FillChar(Event, SizeOf(Event), 0);
    Event.Kind:=gekMouseDown;
    Event.Button:=gmbLeft;
    Event.Position:=GuiPoint(50, 12);
    Slider.HandleEvent(Event);
    Event.Kind:=gekMouseUp;
    Slider.HandleEvent(Event);
    Check((Slider.Value > 0) AND (Slider.Value < 50), 'Small slider dot retains the full row pointer target');
    Slider.Value:=50;
    Slider.Paint(Canvas);
    Vertical.Bounds:=GuiRect(205, 10, 22, 180);
    Vertical.Orientation:=goVertical;
    GuiApplyTheme(Vertical, Theme);
    Vertical.Paint(Canvas);
    Range.Bounds:=GuiRect(10, 55, 180, 24);
    Range.Padding:=GuiBoxLTRB(8, 4, 8, 4);
    GuiApplyTheme(Range, Theme);
    Range.Paint(Canvas);
    Scroll.Bounds:=GuiRect(250, 10, 12, 180);
    Scroll.Padding:=GuiBox(0);
    Scroll.Orientation:=goVertical;
    Scroll.PageSize:=20;
    Scroll.Value:=0;
    GuiApplyTheme(Scroll, Theme);
    Style:=Scroll.Style;
    Style.CornerRadius:=0;
    Scroll.Style:=Style;
    Scroll.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read precision control pixels');
    try
      Check((PixelAt(100, 21).R = Theme.SliderThumbColor.R) AND (PixelAt(96, 16).R = 0),
        'Precision slider paints a small neutral circle rather than a rectangular handle');
      Check((PixelAt(40, 20).R = Theme.SliderTrackColor.R) AND (PixelAt(40, 17).R = 0),
        'Precision slider uses a thin unfilled track');
      Check((PixelAt(216, 100).R = Theme.SliderThumbColor.R) AND (PixelAt(216, 40).R = Theme.SliderTrackColor.R),
        'Vertical slider uses the same precision geometry');
      Check((PixelAt(59, 67).R = Theme.SliderThumbColor.R) AND
        (PixelAt(141, 67).R = Theme.SliderThumbColor.R) AND (PixelAt(100, 67).R = Theme.SliderTrackColor.R),
        'Range slider shares circular handles and optional unfilled track');
      Check((PixelAt(252, 25).R = Theme.ScrollThumbBorderColor.R) AND
        (PixelAt(253, 25).R > Theme.ScrollThumbColor.R) AND (PixelAt(256, 25).R = Theme.ScrollThumbColor.R),
        'Scrollbar thumb has a dark outer stroke and fine inner highlight');
      Check(PixelAt(252, 10).R = 0, 'Scrollbar rounding is independent of square panel geometry');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Scroll.Free;
    Range.Free;
    Vertical.Free;
    Slider.Free;
    Canvas.Free;
  end;
end;

procedure TestVUMeterPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  Meter: TGuiVUMeter;
  Surface: PSDL_Surface;
  Y: Integer;
  AllLit: Boolean;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read VU meter pixel');
  end;
  procedure CheckClipBorder(AX, AY, AInsideX, AInsideY: Integer);
  var
    I: Integer;
    Edge, Fill: Byte;
  begin
    for I:=0 to 2 do
    begin
      Meter.ShowClipBorder:=I = 1;
      Meter.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer, nil);
      Check(Assigned(Surface), 'Read clip border rendering');
      try
        Edge:=PixelAt(AX, AY).R;
        Fill:=PixelAt(AInsideX, AInsideY).R;
        Check((Fill = Meter.CriticalColor.R) AND ((Edge <> Fill) = Meter.ShowClipBorder),
          'Toggling the border changes only the edge of the latched clip light');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  end;
  procedure CheckCustomBars;
  var
    Colors: TGuiVUChannelColors;
    Border: TGuiVUClipBorderStyle;
  begin
    Meter.Orientation:=goVertical;
    Meter.Bounds:=GuiRect(270, 10, 40, 100);
    Meter.ShowScale:=False;
    Meter.ShowPeak:=True;
    Meter.SegmentCount:=0;
    Meter.ChannelWidth:=8;
    Meter.ChannelWidths[0]:=12;
    Meter.Levels[0]:=Meter.MaxDecibels;
    Meter.LowStartColor:=GuiColor(31, 52, 73);
    Meter.LowColor:=Meter.LowStartColor;
    Colors:=Default(TGuiVUChannelColors);
    Colors.ClipColor:=GuiColor(191, 61, 93);
    Colors.LowColor:=GuiColor(51, 91, 137);
    Meter.ChannelColors[0]:=Colors;
    Meter.ClipSize:=8;
    Meter.ClipCornerRadius:=4;
    Meter.ClipBorderColor:=GuiColor(0, 0, 0);
    Meter.ChannelBorderWidth:=0;
    Meter.PeakThickness:=4;
    for Border:=vcbsRectangle to vcbsRounded do
    begin
      Meter.ClipBorderStyle:=Border;
      Meter.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer, nil);
      Check(Assigned(Surface), 'Read custom VU lanes');
      try
        Check((PixelAt(284, 10).R = 0) AND (PixelAt(284, 13).R = Colors.ClipColor.R) AND
          ((PixelAt(279, 10).R = 0) = (Border = vcbsRectangle)),
          'Square and rounded clip lights have distinct corners and an opaque black outline');
        Check((PixelAt(279, 80).B > 73) AND (PixelAt(292, 80).B <> 73) AND (PixelAt(293, 80).B = 73) AND
          (PixelAt(301, 80).B <> 73), 'Individual widths and colors place both VU bars around the center');
        Check((PixelAt(284, 21).R = Meter.PeakColor.R) AND (PixelAt(284, 24).R = Meter.PeakColor.R) AND
          (PixelAt(284, 25).R <> Meter.PeakColor.R), 'Peak thickness and clip spacing use the configured dimensions');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Meter:=TGuiVUMeter.Create;
  try
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    GuiApplyTheme(Meter, GuiStudioTheme);
    Meter.Bounds:=GuiRect(10, 10, 22, 122);
    Meter.Padding:=GuiBox(0);
    Meter.SegmentGap:=0;
    Meter.ReleaseRate:=0;
    Meter.ShowScale:=False;
    Meter.ShowPeak:=False;
    Meter.ShowClip:=False;
    Meter.Levels[0]:=0;
    Meter.Levels[1]:=-30;
    Meter.Paint(Canvas);
    Meter.Bounds:=GuiRect(60, 10, 122, 22);
    Meter.Orientation:=goHorizontal;
    Meter.Paint(Canvas);
    Meter.Bounds:=GuiRect(210, 10, 22, 122);
    Meter.Orientation:=goVertical;
    Meter.ShowClip:=True;
    Check(NOT Meter.ShowClipBorder, 'Clip lights default to borderless');
    Meter.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read VU meter pixels');
    try
      Check((PixelAt(13, 120).G > PixelAt(13, 120).R) AND (PixelAt(13, 120).G < PixelAt(13, 39).G) AND
        (PixelAt(13, 36).G = Meter.LowColor.G) AND (PixelAt(13, 25).R = Meter.WarningColor.R) AND
        (PixelAt(13, 13).R = Meter.CriticalColor.R), 'Vertical VU brightens through the low band into the warning and critical colors');
      Check((PixelAt(24, 120).G = PixelAt(13, 120).G) AND (PixelAt(24, 30).R < 100),
        'Stereo channels have independent levels and dim unlit segments');
      Check((PixelAt(70, 14).G < PixelAt(155, 14).G) AND (PixelAt(155, 14).G = Meter.LowColor.G) AND
        (PixelAt(170, 14).R = Meter.WarningColor.R) AND
        (PixelAt(179, 14).R = Meter.CriticalColor.R), 'Horizontal VU grows from left to right with the same zones');
      Check((PixelAt(213, 11).R = Meter.CriticalColor.R) AND (PixelAt(224, 11).R < 100),
        'Clip lamp lights only for the overloaded channel');
      Check((PixelAt(9, 50).R = 0) AND (PixelAt(232, 50).R = 0), 'VU painting remains inside control bounds');
    finally
      SDL_DestroySurface(Surface);
    end;
    CheckClipBorder(214, 10, 214, 11);
    Meter.Orientation:=goHorizontal;
    Meter.Bounds:=GuiRect(60, 10, 122, 22);
    CheckClipBorder(178, 14, 179, 14);
    Meter.Orientation:=goVertical;
    Meter.Bounds:=GuiRect(210, 10, 22, 122);
    Meter.ResetPeaks;
    Meter.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read reset VU clip pixels');
    try
      Check(PixelAt(213, 11).R < 100, 'Reset visibly clears the latched clip light');
    finally
      SDL_DestroySurface(Surface);
    end;
    Meter.ShowPeak:=True;
    Meter.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read VU peak pixels');
    try
      Check(PixelAt(213, 18).R = Meter.PeakColor.R, 'VU peak marker renders at the held level');
    finally
      SDL_DestroySurface(Surface);
    end;
    Meter.Enabled:=False;
    Meter.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read disabled VU pixels');
    try
      Check(PixelAt(213, 120).R = Meter.Style.DisabledTextColor.R, 'Disabled VU uses muted level bars');
      AllLit:=True;
      for Y:=18 to 130 do AllLit:=AllLit AND (PixelAt(213, Y).R = Meter.Style.DisabledTextColor.R);
      Check(AllLit, 'Zero-gap VU segments cover every pixel at fractional segment lengths');
    finally
      SDL_DestroySurface(Surface);
    end;
    Meter.Enabled:=True;
    Meter.ShowScale:=True;
    Meter.ShowPeak:=False;
    Meter.SegmentCount:=0;
    Meter.Bounds:=GuiRect(250, 10, 10, 70);
    Meter.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read compact continuous VU rendering');
    try
      Check((PixelAt(251, 20).R = Meter.CriticalColor.R) AND (PixelAt(258, 20).R < 100),
        'Narrow meter gives both channels the space otherwise used for labels');
    finally
      SDL_DestroySurface(Surface);
    end;
    CheckCustomBars;
  finally
    Meter.Free;
    Canvas.Free;
  end;
end;

procedure TestTimelinePixels(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
    Timeline: TGuiTimeline;
    Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    Surface: PSDL_Surface;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read timeline pixel');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Timeline:=TGuiTimeline.Create;
  try
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Timeline.Bounds:=GuiRect(10, 10, 380, 180);
    Timeline.TrackHeaderWidth:=80;
    GuiApplyTheme(Timeline, GuiStudioTheme);
    Track:=Timeline.AddTrack('Video', gtkVideo);
    Item:=Timeline.AddItem(Track, 'Clip', 0, 5000);
    Item.Color:=GuiColor(30, 140, 60);
    Item.SetPeaks([0.4, 0.8, 1]);
    Timeline.PlayheadTime:=2000;
    Timeline.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read SDL timeline pixels');
    try
      Check(PixelAt(110, 100).G = Item.Color.G, 'Timeline renders coloured clip captions along the bottom');
      Check(PixelAt(250, 70).R = Timeline.PlayheadColor.R, 'Playhead renders above clip contents');
      Check(PixelAt(250, 20).R = Timeline.PlayheadColor.R, 'Timeline playhead has a pointed ruler handle');
      Check((PixelAt(80, 60).G <> Item.Color.G) AND (PixelAt(110, 25).G <> Item.Color.G),
        'Timeline clips remain outside frozen headers and ruler');
      Check((PixelAt(9, 80).R = 0) AND (PixelAt(390, 80).R = 0), 'Timeline drawing is clipped to its bounds');
    finally
      SDL_DestroySurface(Surface);
    end;
    Item.Selected:=True;
    Timeline.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check(PixelAt(110, 46).R = Timeline.SelectionColor.R, 'Selected timeline clip has a distinct accent outline');
      Check(PixelAt(110, 100).G = Item.Color.G, 'Selection preserves the clip caption colour');
    finally
      SDL_DestroySurface(Surface);
    end;
    Timeline.ClearSelection;
    Timeline.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check(PixelAt(110, 46).R <> Timeline.SelectionColor.R, 'Clearing timeline selection restores its quiet border');
    finally
      SDL_DestroySurface(Surface);
    end;
    Timeline.ScrollX:=200;
    Timeline.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check((PixelAt(80, 60).G <> Item.Color.G) AND (PixelAt(110, 100).G = Item.Color.G),
        'Scrolled clips clip at the frozen header boundary');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Timeline.Free;
    Canvas.Free;
  end;
end;

procedure TestLEDMatrixPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  Display: TPixelLEDMatrix;
  Surface: PSDL_Surface;
  function Red(X, Y: Integer): Byte;
  var C: TGuiColor;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Cannot read LED');
    Result:=C.R;
  end;
  procedure Capture;
  begin
    Display.Paint(Canvas);
    if Assigned(Surface) then SDL_DestroySurface(Surface);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    if NOT Assigned(Surface) then raise Exception.Create('Cannot capture LED matrix');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Display:=TPixelLEDMatrix.Create;
  Surface:=nil;
  try
    Display.Bounds:=GuiRect(10, 10, 90, 90);
    Display.ColumnCount:=7;
    Display.ActiveColor:=GuiColor(240, 80, 0);
    Display.InactiveColor:=GuiColor(20, 0, 0);
    Display.DisplayColor:=GuiColor(0, 0, 0);
    Display.DotSize:=0.8;
    Display.Glow:=0;
    Display.Text:='A';
    Capture;
    Check((Red(35, 25) = 20) AND (Red(45, 25) = 240) AND (Red(75, 55) = 240), 'Centred LED glyph and inactive dots');
    Check((Red(41, 21) = 0) AND (Red(43, 21) > 0) AND (Red(43, 21) < 240), 'Round LEDs have antialiased corners');
    Display.DotShape:=glsSquare;
    Display.Brightness:=0.5;
    Capture;
    Check(Red(41, 21) = 130, 'Square corners and half brightness');
    Display.Brightness:=1;
    Display.Glow:=1;
    Capture;
    Check(Red(40, 25) > 0, 'Glow lights the space between dots');
    Display.Glow:=0;
    Display.TextHorizontalAlign:=ghtaRight;
    Display.ShowInactive:=False;
    Capture;
    Check((Red(45, 25) = 0) AND (Red(75, 25) = 240), 'Right alignment with hidden inactive LEDs');
    Display.Text:='A ';
    Display.TextHorizontalAlign:=ghtaLeft;
    Display.AutoScroll:=True;
    Display.ScrollSpeed:=10;
    Display.Ticks:=3000;
    Capture;
    Check((Red(25, 25) = 0) AND (Red(35, 25) = 240), 'Ticker starts at the first glyph');
    Display.Ticks:=3100;
    Capture;
    Check((Red(25, 25) = 240) AND (Red(55, 25) = 0), 'Ticker advances exactly one column after 100 ms');
    Display.Ticks:=4800;
    Capture;
    Check((Red(25, 25) = 0) AND (Red(35, 25) = 240), 'Ticker wraps after seven blank columns');
    Display.Ticks:=5100;
    Display.RestartScroll;
    Capture;
    Check((Red(25, 25) = 0) AND (Red(35, 25) = 240), 'Restart scroll resets the phase');
    Display.LampTest:=True;
    Display.Enabled:=False;
    Capture;
    Check((Red(25, 25) = 72) AND (Red(85, 85) = 72), 'Disabled LED matrix dims the entire lamp test');
  finally
    if Assigned(Surface) then SDL_DestroySurface(Surface);
    Display.Free;
    Canvas.Free;
  end;
end;

procedure TestSegmentDisplayPixels(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
    Display: TGuiSegmentDisplay;
    Surface: PSDL_Surface;
    X, Y, Partial: Integer;
    Red: Byte;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read segment display pixel');
  end;
  procedure Capture;
  begin
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Display.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Surface <> nil, 'Read segment display pixels');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Display:=TGuiSegmentDisplay.Create;
  try
    Display.Bounds:=GuiRect(10, 10, 180, 180);
    Display.DigitCount:=1;
    Display.Slant:=0;
    Display.TextHorizontalAlign:=ghtaLeft;
    Display.ActiveColor:=GuiColor(255, 0, 0);
    Display.DisplayColor:=GuiColor(0, 0, 0);
    Display.InactiveColor:=GuiColor(20, 0, 0);
    Display.Text:='1';
    Capture;
    try
      Check(PixelAt(105, 60).R = 255, 'Seven-segment one lights its right side');
      Check(PixelAt(60, 30).R = 20, 'Inactive segments have a separate colour');
      Check((PixelAt(9, 30).R = 0) AND (PixelAt(190, 30).R = 0), 'Segment display stays inside its bounds');
    finally
      SDL_DestroySurface(Surface);
    end;
    Display.ShowInactive:=False;
    Display.DisplayType:=gsdNine;
    Display.Text:='+';
    Capture;
    try
      Check((PixelAt(66, 60).R = 255) AND (PixelAt(60, 100).R = 255) AND (PixelAt(60, 30).R = 0),
        'Nine-segment plus lights vertical and horizontal centre bars');
    finally
      SDL_DestroySurface(Surface);
    end;
    Display.DisplayType:=gsdFourteen;
    Display.Text:='X';
    Capture;
    try
      Check((PixelAt(49, 66).R = 255) AND (PixelAt(84, 66).R = 255),
        'Fourteen-segment X uses the diagonal bars');
      Partial:=0;
      for Y:=40 to 88 do
        for X:=30 to 100 do
        begin
          Red:=PixelAt(X, Y).R;
          if (Red > 0) AND (Red < 255) then Inc(Partial);
        end;
      Check(Partial > 20, 'Diagonal segment edges have fractional coverage while their centres stay solid');
    finally
      SDL_DestroySurface(Surface);
    end;
    Display.Text:='8';
    Capture;
    try
      Check(PixelAt(66, 30).R = 255, 'Fourteen-segment layout has an unbroken top bar');
    finally
      SDL_DestroySurface(Surface);
    end;
    Display.DisplayType:=gsdSixteen;
    Display.Brightness:=0.5;
    Capture;
    try
      Check((PixelAt(45, 30).R >= 126) AND (PixelAt(45, 30).R <= 129), 'Brightness dims the lit segment colour');
      Check(PixelAt(66, 30).R = 0, 'Sixteen-segment layout splits its top bar');
    finally
      SDL_DestroySurface(Surface);
    end;
    Display.DisplayType:=gsdSeven;
    Display.Brightness:=1;
    Display.Text:='1.';
    Capture;
    try
      Check(PixelAt(121, 170).R = 255, 'Decimal point lights beside the digit');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Display.Free;
    Canvas.Free;
  end;
end;

procedure TestVectorAnimationPixels(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  Mark: TGuiVectorAnimation;
  Layer: TGuiVectorLayer;
  Surface: PSDL_Surface;
  Mode: Integer;
  function Red(X, Y: Integer): Byte;
  var C: TGuiColor;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Cannot read vector animation pixel');
    Result:=C.R;
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Mark:=TGuiVectorAnimation.Create;
  try
    Mark.ViewBox:=GuiRect(0, 0, 10, 10);
    Layer:=Mark.AddPolygon([GuiPoint(0, 0), GuiPoint(10, 0), GuiPoint(0, 10)], GuiColor(255, 0, 0));
    Layer.EnterFrom(GuiPoint(-10, 0), 0, 100);
    for Mode:=0 to 2 do
    begin
      SDL_SetRenderScale(ARenderer, 1, 1);
      case Mode of
        0: SDL_SetRenderScale(ARenderer, 2, 2);
        1: SDL_SetRenderLogicalPresentation(ARenderer, 200, 100, SDL_LOGICAL_PRESENTATION_STRETCH);
        2: SDL_SetRenderLogicalPresentation(ARenderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
      end;
      SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
      SDL_RenderClear(ARenderer);
      Mark.PaintAt(Canvas, GuiRect(0, 0, 20, 20), 0);
      Mark.PaintAt(Canvas, GuiRect(24, 0, 20, 20), 100);
      Surface:=SDL_RenderReadPixels(ARenderer, nil);
      Check(Assigned(Surface), 'Read vector animation frame');
      try
        Check(Red(1, 1) = 0, 'Updating the texture leaves earlier draws intact');
        if Mode = 2 then
          Check((Red(25, 1) = 255) AND (Red(33, 10) IN [126..129]) AND (Red(34, 10) = 0), 'Resize restores native vector edge coverage')
        else
          Check((Red(66, 20) = 255) AND (Red(67, 20) IN [126..129]) AND (Red(68, 20) = 0), 'One physical pixel of vector edge coverage at 2x');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  finally
    SDL_SetRenderLogicalPresentation(ARenderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
    SDL_SetRenderScale(ARenderer, 1, 1);
    Mark.Free;
    Canvas.Free;
  end;
end;

procedure TestPolygonAntialiasing(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
    Surface: PSDL_Surface;
    Points: array[0..3] of TGuiPoint;
    Baseline: array[0..80, 0..80] of Byte;
    Color: TGuiColor;
    ScaleX, ScaleY, LogicalScale: Single;
    Mode, X, Y, I, Partial, Difference: Integer;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    for Mode:=0 to 4 do
    begin
      SDL_SetRenderLogicalPresentation(ARenderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
      ScaleX:=1;
      ScaleY:=1;
      LogicalScale:=1;
      case Mode of
        1:
        begin
          ScaleX:=2;
          ScaleY:=2;
        end;
        2:
        begin
          ScaleX:=1.5;
          ScaleY:=0.75;
        end;
        3:
        begin
          SDL_SetRenderLogicalPresentation(ARenderer, 200, 100, SDL_LOGICAL_PRESENTATION_STRETCH);
          LogicalScale:=2;
        end;
      end;
      SDL_SetRenderScale(ARenderer, ScaleX, ScaleY);
      Points[0]:=GuiPoint(40.25, 10.25);
      Points[1]:=GuiPoint(70.25, 35.25);
      Points[2]:=GuiPoint(40.25, 70.25);
      Points[3]:=GuiPoint(10.25, 40.25);
      if Mode = 4 then Points[1]:=GuiPoint(70.25, 40.25);
      for I:=0 to High(Points) do
        Points[I]:=GuiPoint(Points[I].X / (ScaleX * LogicalScale), Points[I].Y / (ScaleY * LogicalScale));
      SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
      SDL_RenderClear(ARenderer);
      // Both windings must generate the same outward fringe.
      if Mode = 2 then
        Canvas.FillConvexPolygon([Points[3], Points[2], Points[1], Points[0]], GuiColor(255, 0, 0))
      else Canvas.FillConvexPolygon(Points, GuiColor(255, 0, 0));
      Surface:=SDL_RenderReadPixels(ARenderer, nil);
      Check(Surface <> nil, 'Read polygon AA pixels');
      try
        Partial:=0;
        Difference:=0;
        for Y:=0 to 80 do
          for X:=0 to 80 do
          begin
            Color:=GuiColor(0, 0, 0);
            SDL_ReadSurfacePixel(Surface, X, Y, @Color.R, @Color.G, @Color.B, @Color.A);
            if (Color.R > 0) AND (Color.R < 255) then Inc(Partial);
            if Mode = 0 then Baseline[X, Y]:=Color.R
            else if Mode <> 4 then Inc(Difference, Abs(Integer(Color.R) - Baseline[X, Y]));
          end;
        Check(Partial > 20, 'Convex polygon perimeter is antialiased (' + IntToStr(Partial) + ' edge pixels)');
        // Allow two pixels of aggregate rounding error from the software rasterizer.
        Check(Difference <= 512, 'AA width is stable across scaling, logical presentation and reversed winding (' +
          IntToStr(Mode) + ': ' + IntToStr(Difference) + ')');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  finally
    SDL_SetRenderLogicalPresentation(ARenderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
    SDL_SetRenderScale(ARenderer, 1, 1);
    Canvas.Free;
  end;
end;

procedure TestDesignerPixels(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
    Designer: TGuiDesignerSurface;
    Element: TGuiDesignerElement;
    Surface, ImageSurface: PSDL_Surface;
    Texture: PSDL_Texture;
    Alpha: Single;
    Blend: TSDL_BlendMode;
    Color: TGuiColor;
  function PixelAt(AX, AY: Integer): TGuiColor;
  begin
    Result:=GuiColor(0, 0, 0, 0);
    if NOT SDL_ReadSurfacePixel(Surface, AX, AY, @Result.R, @Result.G, @Result.B, @Result.A) then
      raise Exception.Create('Cannot read designer pixel');
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Designer:=TGuiDesignerSurface.Create;
  Texture:=nil;
  try
    ImageSurface:=SDL_CreateSurface(4, 2, SDL_PIXELFORMAT_RGBA8888);
    Check(ImageSurface <> nil, 'Create designer texture source');
    try
      SDL_FillSurfaceRect(ImageSurface, nil, SDL_MapSurfaceRGBA(ImageSurface, 255, 0, 0, 255));
      Texture:=SDL_CreateTextureFromSurface(ARenderer, ImageSurface);
      Check(Texture <> nil, 'Upload designer texture');
    finally
      SDL_DestroySurface(ImageSurface);
    end;
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Designer.Bounds:=GuiRect(10, 10, 380, 180);
    Designer.SurfaceWidth:=320;
    Designer.SurfaceHeight:=140;
    Designer.Zoom:=1;
    Designer.ViewOffset:=GuiPoint(20, 20);
    Designer.ShowGrid:=False;
    Designer.SurfaceColor:=GuiColor(0, 0, 0);
    GuiApplyTheme(Designer, GuiStudioTheme);
    Element:=Designer.AddElement('Image', GuiRect(20, 20, 80, 80), gdeImage);
    Element.Color:=GuiColor(0, 0, 0, 0);
    Element.BorderColor:=GuiColor(0, 0, 0, 0);
    Element.Drawable:=GuiImageDrawable(Texture, GuiRect(0, 0, 4, 2));
    Element.Opacity:=0.5;
    SDL_SetTextureAlphaModFloat(Texture, 0.7);
    SDL_SetTextureBlendMode(Texture, SDL_BLENDMODE_NONE);
    Designer.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Surface <> nil, 'Read designer pixels');
    try
      Color:=PixelAt(80, 90);
      Check((Color.R >= 87) AND (Color.R <= 91) AND (Color.G = 0),
        'Element opacity multiplies the original texture alpha');
      Check((PixelAt(9, 60).R = 0) AND (PixelAt(390, 60).R = 0), 'Designer painting stays inside the control');
    finally
      SDL_DestroySurface(Surface);
    end;
    SDL_GetTextureAlphaModFloat(Texture, @Alpha);
    SDL_GetTextureBlendMode(Texture, @Blend);
    Check((Abs(Alpha - 0.7) < 0.00001) AND (Blend = SDL_BLENDMODE_NONE),
      'Designer restores caller-owned texture alpha and blend mode');
    Canvas.DrawDrawableOpacity(GuiImageDrawable(nil, GuiRect(0, 0, 4, 2)), GuiRect(0, 0, 4, 2), 0.5);
    Check(True, 'A missing image remains a safe no-op at partial opacity');
    SDL_SetTextureAlphaModFloat(Texture, 1);
    Element.Opacity:=1;
    Element.ImageMode:=gdiContain;
    Element.Selected:=True;
    Designer.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check((PixelAt(80, 90).R = 255) AND (PixelAt(80, 60).R = 0), 'Contain mode preserves image aspect ratio');
      Check(PixelAt(80, 50).R = Designer.SelectionColor.R, 'Designer selection has a crisp accent outline');
      Check(PixelAt(47, 48).R = Designer.SelectionColor.R, 'Resize handles remain visible outside the element');
    finally
      SDL_DestroySurface(Surface);
    end;
    Element.Selected:=False;
    Element.ImageMode:=gdiCenter;
    Designer.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check((PixelAt(89, 90).R = 255) AND (PixelAt(80, 90).R = 0), 'Center mode draws the source at world size');
    finally
      SDL_DestroySurface(Surface);
    end;
    Element.ImageMode:=gdiTile;
    Designer.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check((PixelAt(51, 51).R = 255) AND (PixelAt(129, 129).R = 255) AND (PixelAt(130, 90).R = 0),
        'Tile mode fills the element and clips at its edge');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Designer.Free;
    if Texture <> nil then SDL_DestroyTexture(Texture);
    Canvas.Free;
  end;
end;

procedure TestKnobPixels(ARenderer: PSDL_Renderer);
var K: TGuiKnob;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read knob pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  K:=TGuiKnob.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    K.Value:=50;
    SetStyleDrawable(K, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleColor(K, scsBorderColor,GuiColor(0,0,0));
    SetStyleColor(K, scsCheckedBorderColor,GuiColor(255,255,255));
    SetStyleFloat(K, sfsBorderWidth,0);
    for I:=0 to 1 do
    begin
      if I=1 then K.SetAngles(0,180);
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      K.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read knob rendering');
      try
        if I=0 then Check((RedAt(50,28)=255) AND (RedAt(50,72)=0),'Default knob midpoint points upward')
        else Check((RedAt(50,72)=255) AND (RedAt(50,28)=0),'Custom knob arc rotates the rendered pointer');
        Check((RedAt(0,0)=0) AND (RedAt(50,50)=0),'Knob retains clear margins and bounded radial pointer');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    K.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestRoundButtonPixels(ARenderer: PSDL_Renderer);
var B: TGuiRoundButton;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read round button pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TGuiRoundButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Caption:='';
    SetStyleFloat(B, sfsBorderWidth,0);
    SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(255,255,255)));
    for I:=0 to 2 do
    begin
      B.Bounds:=GuiRect(10,10,40,40);
      B.Radius:=-1;
      if I=1 then SetBoundsWidth(B, 80);
      if I=2 then B.Radius:=0;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      B.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read round button surface');
      try
        Check(RedAt(30,30)=255,'Round button fills its center');
        if I=2 then Check(RedAt(10,10)=255,'Explicit zero radius paints square corner')
        else Check((RedAt(10,10)=0) AND (RedAt(10,30)>200),'Automatic circle/pill rounds outer corners');
      finally
        SDL_DestroySurface(S);
      end;
    end;
    B.Radius:=-1;
    B.Icon:=GuiColorDrawable(GuiColor(0,0,0));
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read round icon alignment');
    try
      Check((RedAt(21,30)=255) AND (RedAt(22,30)=0) AND (RedAt(37,30)=0) AND (RedAt(38,30)=255),
        'Round icon-only button centers its icon exactly');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSliderBoundsPixels(ARenderer: PSDL_Renderer);
var S: TGuiSlider;
Canvas: TGuiSDL3Canvas;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  X,Y: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  S:=TGuiSlider.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    S.Bounds:=GuiRect(20,20,116,40);
    S.Value:=50;
    S.Enabled:=False;
    SetStyleDrawable(S, sdsThumb,GuiColorDrawable(GuiColor(255,255,255)));
    SetStyleColor(S, scsDisabledTextColor,GuiColor(100,100,100));
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    S.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(Surface),'Read disabled slider');
    try
      Check(SDL_ReadSurfacePixel(Surface,45,40,@C.R,@C.G,@C.B,@C.A),'Read disabled slider fill');
      Check(C.R=100,'Disabled slider fill uses the muted theme color');
    finally
      SDL_DestroySurface(Surface);
    end;
    S.Enabled:=True;
    S.Padding:=GuiBox(0);
    S.Bounds:=GuiRect(20,20,8,3);
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    S.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(Surface),'Read tiny slider');
    try
      for Y:=8 to 36 do for X:=8 to 40 do
        if (X<20) OR (X>=28) OR (Y<20) OR (Y>=23) then
        begin
          if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
            raise Exception.Create('Cannot read slider bounds pixel');
          if (C.R<>0) OR (C.G<>0) OR (C.B<>0) then
            raise Exception.Create('Slider painting escaped tiny control bounds');
        end;
      Check(True,'Tiny slider painting remains inside its bounds');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    S.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestComboBoundsPixels(ARenderer: PSDL_Renderer);
var S: TGuiComboBox;
Canvas: TGuiSDL3Canvas;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  X,Y,Mode: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  S:=TGuiComboBox.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    S.Bounds:=GuiRect(40,40,8,3);
    S.AddItem('Long label');
    for Mode:=0 to 1 do
    begin
      S.Editable:=Mode=1;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      S.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(Surface),'Read tiny combo');
      try
        for Y:=25 to 55 do for X:=10 to 65 do
          if (X<40) OR (X>=48) OR (Y<40) OR (Y>=43) then
          begin
            if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
              raise Exception.Create('Cannot read combo bounds pixel');
            if (C.R<>0) OR (C.G<>0) OR (C.B<>0) then
              raise Exception.Create('Combo painting escaped tiny control bounds');
          end;
        Check(True,'Editable/read-only combo painting stays inside tiny bounds');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  finally
    S.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSpinBoundsPixels(ARenderer: PSDL_Renderer);
var S: TGuiSpinEdit;
Canvas: TGuiSDL3Canvas;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  X,Y: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  S:=TGuiSpinEdit.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    S.Bounds:=GuiRect(40,40,8,3);
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    S.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(Surface),'Read tiny spin edit');
    try
      for Y:=25 to 55 do for X:=10 to 65 do
        if (X<40) OR (X>=48) OR (Y<40) OR (Y>=43) then
        begin
          if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
            raise Exception.Create('Cannot read spin bounds pixel');
          if (C.R<>0) OR (C.G<>0) OR (C.B<>0) then
            raise Exception.Create('Spin edit painting escaped tiny control bounds');
        end;
      Check(True,'Tiny spin edit painting stays inside bounds');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    S.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestRangeBoundsPixels(ARenderer: PSDL_Renderer);
var S: TGuiRangeSlider;
Canvas: TGuiSDL3Canvas;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  X,Y,I: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  S:=TGuiRangeSlider.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    S.Padding:=GuiBox(0);
    S.Bounds:=GuiRect(20,20,8,3);
    for I:=0 to 1 do
    begin
      S.Orientation:=TGuiOrientation(I);
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      S.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(Surface),'Read tiny range slider');
      try
        for Y:=8 to 36 do for X:=8 to 40 do
          if (X<20) OR (X>=28) OR (Y<20) OR (Y>=23) then
          begin
            if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
              raise Exception.Create('Cannot read range slider bounds pixel');
            if (C.R<>0) OR (C.G<>0) OR (C.B<>0) then
              raise Exception.Create('Range slider painting escaped tiny control bounds');
          end;
        Check(True,'Tiny range slider painting stays inside both-axis bounds');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  finally
    S.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSliderPreviewPixels(ARenderer: PSDL_Renderer);
var S: TGuiSlider;
Canvas: TGuiSDL3Canvas;
Surface: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  E: TGuiEvent;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read slider preview pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  S:=TGuiSlider.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    SetStyleColor(S, scsBorderColor,GuiColor(0,0,0));
    SetStyleFloat(S, sfsBorderWidth,0);
    SetStyleDrawable(S, sdsThumb,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(S, sdsBackground,GuiColorDrawable(GuiColor(255,255,255)));
    SetStyleDrawable(S, sdsPressedBackground,S.Style.Background);
    S.Live:=False;
    for I:=0 to 1 do
    begin
      S.Orientation:=TGuiOrientation(I);
      S.Value:=50;
      E:=Default(TGuiEvent);
      E.Kind:=gekMouseDown;
      E.Button:=gmbLeft;
      if S.Orientation=goHorizontal then
      begin
        S.Bounds:=GuiRect(10,10,116,40);
        E.Position:=GuiPoint(38,30);
      end
      else
      begin
        S.Bounds:=GuiRect(10,10,40,116);
        E.Position:=GuiPoint(30,100.4);
      end;
      S.HandleEvent(E);
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      S.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(Surface),'Read deferred slider thumb');
      try
        if S.Orientation=goHorizontal then
          Check((RedAt(38,30)=255) AND (RedAt(68,30)=0),'Horizontal thumb paints preview rather than committed value')
        else Check((RedAt(30,100)=255) AND (RedAt(30,68)=0),'Vertical thumb paints preview rather than committed value');
        Check((S.Value=50) AND (Abs(S.PreviewValue-20)<0.01),'Rendered slider preview leaves committed value unchanged');
      finally
        SDL_DestroySurface(Surface);
      end;
      E.Kind:=gekMouseUp;
      E.Handled:=False;
      S.HandleEvent(E);
      Check(Abs(S.Value-20)<0.01,'Release commits the rendered preview');
    end;
  finally
    S.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSpinNativeModification(AHost: TGuiSDL3Host; AWindow: PSDL_Window; ASpin: TGuiSpinEdit);
var P: TSpinNativeProbe;
E: TSDL_Event;
  procedure Input(AKind: UInt32; AText: PAnsiChar);
  begin
    E:=Default(TSDL_Event);
    E.type_:=AKind;
    if AKind=SDL_EVENT_TEXT_INPUT then
    begin
      E.text.windowID:=SDL_GetWindowID(AWindow);
      E.text.text:=AText;
    end
    else
    begin
      E.edit.windowID:=SDL_GetWindowID(AWindow);
      E.edit.text:=AText;
    end;
    AHost.ProcessEvent(E);
  end;
  procedure Key(Code: UInt32);
  begin
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_KEY_DOWN;
    E.key.windowID:=SDL_GetWindowID(AWindow);
    E.key.key:=Code;
    AHost.ProcessEvent(E);
  end;
begin
  P:=TSpinNativeProbe.Create;
  try
    ASpin.OnValueModified:=P.Modified;
    ASpin.Value:=12;
    ASpin.SelectAll;
    Input(SDL_EVENT_TEXT_INPUT,'25');
    Check(P.Calls=0,'SDL deferred spin input does not emit premature user notification');
    Key(13);
    Check((P.Calls=1) AND (P.Value=25),'SDL spin Enter emits committed user notification');
    Key(13);
    Check(P.Calls=1,'SDL unchanged spin Enter emits no duplicate notification');
    ASpin.Live:=True;
    ASpin.Text:='30';
    Check(P.Calls=1,'Programmatic live spin text stays distinct from SDL user input');
    ASpin.SelectAll;
    Input(SDL_EVENT_TEXT_EDITING,'42');
    Check(P.Calls=1,'SDL composition preview emits no spin user notification');
    Input(SDL_EVENT_TEXT_INPUT,'42');
    Check((P.Calls=2) AND (P.Value=42),'SDL composition commit emits live spin user notification');
    Key($40000052);
    Check((P.Calls=3) AND (P.Value=43),'SDL spin arrow key emits user notification');
    ASpin.Live:=False;
    ASpin.SelectAll;
    Input(SDL_EVENT_TEXT_INPUT,'44');
    AHost.Context.ClearFocus;
    Check((P.Calls=4) AND (P.Value=44),'SDL edited buffer emits one user notification on focus loss');
    AHost.Context.SetFocus(ASpin);
  finally
    ASpin.OnValueModified:=nil;
    P.Free;
  end;
end;

procedure TestComboNativeKeyboard(AHost: TGuiSDL3Host; AWindow: PSDL_Window);
var C: TGuiComboBox;
P: TComboNativeProbe;
E: TSDL_Event;
Previous: TGuiControl;
  procedure Key(Code: UInt32; Repeated: Boolean = False);
  begin
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_KEY_DOWN;
    E.key.windowID:=SDL_GetWindowID(AWindow);
    E.key.key:=Code;
    E.key.repeat_:=Repeated;
    AHost.ProcessEvent(E);
  end;
begin
  C:=TGuiComboBox.Create;
  P:=TComboNativeProbe.Create;
  Previous:=AHost.Context.FocusedControl;
  try
    C.Bounds:=GuiRect(0,100,180,30);
    C.AddItem('A');
    C.AddItem('B');
    C.AddItem('C');
    C.OnSelect:=P.Selected;
    C.OnAccept:=P.Accepted;
    AHost.Context.Root.Add(C);
    AHost.Context.SetFocus(C);
    Key(13);
    Key(13,True);
    Key($40000051);
    Check(C.DroppedDown AND (C.HighlightedIndex=1) AND (C.SelectedIndex=0) AND (P.Accepts=0),
      'SDL combo keyboard previews without premature acceptance or repeat toggle');
    Key(13);
    Check((C.SelectedIndex=1) AND (P.Accepts=1) AND (P.Selections=1),'SDL Enter accepts combo preview once');
    Key($4000003D);
    Key($40000051);
    Key(27);
    Check((C.SelectedIndex=1) AND (P.Accepts=1) AND NOT C.DroppedDown,'SDL Escape cancels combo preview');
    Key(13);
    Key(13);
    Check((P.Accepts=2) AND (P.Selections=1),'SDL same-item combo acceptance is distinct from selection change');
    AHost.Render;
    Check(SDL_TextInputActive(AWindow),'Noneditable combo activates native text input for type-ahead');
    C.Items[1]:='Beta';
    C.Items[2]:='Bravo';
    Key(98);
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='b';
    AHost.ProcessEvent(E);
    Check(C.SelectedIndex=2,'SDL text input searches next noneditable combo match');
    Key(101);
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='e';
    AHost.ProcessEvent(E);
    Check((C.SelectedIndex=1) AND (C.SearchPrefix='be') AND NOT C.Editing,'SDL keydown plus text input accumulates noneditable search prefix');
    C.Items[1]:='B';
    C.Items[2]:='C';
    C.ClearSearch;
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_EDITING;
    E.edit.windowID:=SDL_GetWindowID(AWindow);
    E.edit.text:='C';
    AHost.ProcessEvent(E);
    Key(13);
    Check((C.SelectedIndex=1) AND (P.Accepts=2),'SDL noneditable composition Enter does not accept or open popup');
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='C';
    AHost.ProcessEvent(E);
    Check(C.SelectedIndex=2,'SDL noneditable composition commit searches choice');
    C.SelectedIndex:=1;
    C.Enabled:=False;
    AHost.Render;
    Check(NOT SDL_TextInputActive(AWindow),'Disabled combo stops native search input');
    C.Enabled:=True;
    AHost.Render;
    Check(SDL_TextInputActive(AWindow),'Reenabled combo resumes native search input');
    C.Editable:=True;
    AHost.Render;
    Check(SDL_TextInputActive(AWindow),'Editable combo activates native text input');
    C.SelectAll;
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='Custom';
    AHost.ProcessEvent(E);
    Check((C.Text='Custom') AND (C.SelectedIndex=1) AND (P.Accepts=2),'SDL combo typing stays a draft');
    Key(13);
    Check((C.Text='Custom') AND (C.SelectedIndex=-1) AND (P.Accepts=3) AND (C.Items.Count=3),'SDL Enter accepts custom combo value without insertion');
    C.Text:='123456789012345678901234567890';
    C.CaretIndex:=Length(C.Text);
    AHost.Render;
    Check(C.TextInputRect(AHost.Canvas).Left+C.TextInputRect(AHost.Canvas).Width<=150,'SDL editable combo caret stays outside dropdown arrow');
    Key(27);
    Check(C.Text='Custom','SDL Escape restores custom combo value');
    C.SelectAll;
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_EDITING;
    E.edit.windowID:=SDL_GetWindowID(AWindow);
    E.edit.text:='Preview';
    AHost.ProcessEvent(E);
    Key(13);
    Check((C.CompositionText='Preview') AND (P.Accepts=3),'SDL composition Enter does not accept combo draft');
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='C';
    AHost.ProcessEvent(E);
    Key(13);
    Check((C.SelectedIndex=2) AND (P.Accepts=4),'SDL committed composition can select existing combo label');
    C.Items.Add('Beta');
    C.AutoComplete:=True;
    C.SelectAll;
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_TEXT_INPUT;
    E.text.windowID:=SDL_GetWindowID(AWindow);
    E.text.text:='be';
    AHost.ProcessEvent(E);
    Check((C.Text='Beta') AND (C.SelectedText='ta') AND
      (C.SelectedIndex=2) AND (P.Accepts=4),
      'SDL combo insertion completes selected suffix without accepting');
    Key(13);
    Check((C.SelectedIndex=3) AND (P.Accepts=5),'SDL Enter accepts completed combo choice');
    C.Editable:=False;
    C.TypeAhead:=False;
    AHost.Render;
    Check(NOT SDL_TextInputActive(AWindow),'Noneditable combo stops native text input when type-ahead is disabled');
    C.TypeAhead:=True;
    AHost.Context.Root.Enabled:=False;
    AHost.Render;
    Check(NOT SDL_TextInputActive(AWindow),'Disabled ancestry stops native combo search input');
    AHost.Context.Root.Enabled:=True;
  finally
    C.Free;
    P.Free;
    if Assigned(Previous) then AHost.Context.SetFocus(Previous);
  end;
end;

procedure TestButtonPressPixels(ARenderer: PSDL_Renderer);
var B: TGuiButton;
Canvas: TGuiSDL3Canvas;
E: TGuiEvent;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  procedure CheckCenter(Expected: Byte; const Message: String);
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read button press pixels');
    try
      Check(SDL_ReadSurfacePixel(S,70,20,@C.R,@C.G,@C.B,@C.A),'Read button center');
      Check(C.R=Expected,Message);
    finally
      SDL_DestroySurface(S);
    end;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TGuiButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Bounds:=GuiRect(10,10,120,32);
    SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsPressedBackground,GuiColorDrawable(GuiColor(200,0,0)));
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=32;
    B.HandleEvent(E);
    CheckCenter(200,'Keyboard hold paints pressed button background');
    E.Kind:=gekKeyUp;
    E.Handled:=False;
    B.HandleEvent(E);
    CheckCenter(0,'Keyboard release restores ordinary button background');
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbRight;
    E.Position:=GuiPoint(70,20);
    B.HandleEvent(E);
    CheckCenter(0,'Secondary button does not paint primary pressed feedback');
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestTabFoundationPixels(ARenderer: PSDL_Renderer);
var Tabs: TGuiTabControl;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  E: TGuiEvent;
  SavedX,SavedY: Single;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read tab pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Tabs:=TGuiTabControl.Create;
  Canvas:=TMetricPixelCanvas.Create(ARenderer);
  try
    Tabs.Bounds:=GuiRect(10,10,180,16);
    SetStyleDrawable(Tabs, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(Tabs, sdsCheckedBackground,GuiColorDrawable(GuiColor(200,0,0)));
    Tabs.AddTab('Selected');
    Tabs.AddTab('Other');
    Tabs.Items.Insert(0,'Before');
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read short mutated tab header');
    try
      Check((RedAt(90,20)=200) AND (RedAt(20,20)=0),'Tab selected background follows inserted row identity');
      Check((RedAt(90,30)=0) AND (RedAt(195,20)=0),'Tall tab header stays within short control bounds');
    finally
      SDL_DestroySurface(S);
    end;
    SetStyleColor(Tabs, scsDisabledBackgroundColor,GuiColor(70,0,0));
    Tabs.TabEnabled[1]:=False;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read disabled tab header');
    try
      Check((RedAt(90,20)=70) AND (RedAt(150,20)=200),'Disabled tab is muted while fallback selection is highlighted');
    finally
      SDL_DestroySurface(S);
    end;
    Tabs.TabWidth:=100;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read overflowing tab header');
    try
      Check((RedAt(100,20)=200) AND (RedAt(180,20)=70),
        'Overflow reveals selection but clips it before disabled end button');
      Check((RedAt(195,20)=0) AND (RedAt(100,30)=0),'Overflow stays inside short control bounds');
    finally
      SDL_DestroySurface(S);
    end;
    Tabs.ScrollOffset:=0;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read manually scrolled tab header');
    try
      Check((RedAt(80,20)=0) AND (RedAt(150,20)=70) AND (RedAt(180,20)=0),
        'Manual scroll paints visible rows and enabled end button without leaking selection');
    finally
      SDL_DestroySurface(S);
    end;
    Tabs.Bounds:=GuiRect(10,10,180,80);
    Tabs.TabPosition:=gtpBottom;
    SetStyleColor(Tabs, scsCheckedBorderColor,GuiColor(111,0,0));
    Tabs.SelectedIndex:=2;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read bottom tab placement');
    try
      Check((RedAt(100,70)=200) AND (RedAt(100,20)=0),'Bottom tab selection paints footer rather than body');
      Check(RedAt(100,60)=111,'Bottom tab selection marker faces the body above');
      Check((RedAt(180,70)=70) AND (RedAt(100,95)=0),'Bottom overflow button and clipping follow footer geometry');
    finally
      SDL_DestroySurface(S);
    end;
    Tabs.Items.Clear;
    Tabs.AddTab('A');
    Tabs.AddTab('Long label');
    Tabs.AddTab('Z');
    Tabs.TabPosition:=gtpTop;
    Tabs.TabWidth:=0;
    Tabs.AutoSizeTabs:=True;
    Tabs.SelectedIndex:=1;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read content-sized tab selection');
    try
      Check((RedAt(60,20)=200) AND (RedAt(150,20)=0),
        'Content-sized selected background uses measured variable-width boundaries');
    finally
      SDL_DestroySurface(S);
    end;
    Tabs.AutoSizeTabs:=False;
    Tabs.TabWidth:=100;
    Tabs.SelectedIndex:=0;
    Tabs.ScrollOffset:=0;
    Tabs.FlickEnabled:=False;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(120,20);
    Tabs.HandleEvent(E);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(60,20);
    Tabs.HandleEvent(E);
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Tabs.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read dragged tab header');
    try
      Check((Tabs.SelectedIndex=0) AND (RedAt(50,20)=200) AND (RedAt(100,20)=0),
        'Dragged tab pixels follow offset without selecting another tab');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekCancel;
    Tabs.HandleEvent(E);
  finally
    Tabs.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestNarrowTabPixels(ARenderer: PSDL_Renderer);
var T: TGuiTabControl;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  Position: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  T:=TGuiTabControl.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    T.Bounds:=GuiRect(40,40,8,20);
    T.AddTab('');
    SetStyleFloat(T, sfsBorderWidth,0);
    SetStyleDrawable(T, sdsCheckedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleColor(T, scsCheckedBorderColor,GuiColor(255,0,0));
    for Position:=0 to 1 do
    begin
      T.TabPosition:=TGuiTabPosition(Position);
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      T.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read narrow selected tab');
      try
        if Position=0 then
          Check(SDL_ReadSurfacePixel(S,44,58,@C.R,@C.G,@C.B,@C.A),'Read top-tab indicator')
        else Check(SDL_ReadSurfacePixel(S,44,42,@C.R,@C.G,@C.B,@C.A),'Read bottom-tab indicator');
        Check(C.R>0,'Narrow selected tab retains its selection underline');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    T.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestComboStatePixels(ARenderer: PSDL_Renderer);
var Combo: TGuiComboBox;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
  Context: TGuiContext;
  C: TGuiColor;
  E: TGuiEvent;
  SavedX,SavedY: Single;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read combo pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Combo:=TGuiComboBox.Create;
  Canvas:=TMetricPixelCanvas.Create(ARenderer);
  Context:=TGuiContext.Create;
  try
    Combo.Bounds:=GuiRect(10,10,180,30);
    SetStyleDrawable(Combo, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(Combo, sdsHoverBackground,GuiColorDrawable(GuiColor(50,50,50)));
    SetStyleDrawable(Combo, sdsSelection,GuiColorDrawable(GuiColor(200,0,0)));
    Combo.AddItem('A');
    Combo.AddItem('B');
    Combo.AddItem('C');
    Combo.SelectedIndex:=1;
    Combo.DroppedDown:=True;
    Combo.Items.Insert(0,'New');
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(40,85);
    Combo.HandleEvent(E);
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Combo.PaintOverlay(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read mutated combo popup');
    try
      Check(RedAt(40,115)=200,'Combo selection highlight follows row inserted before selected item');
      Check(RedAt(40,85)=50,'Combo hover highlights a different row without changing selection');
      Check((RedAt(40,55)=0) AND (Combo.SelectedIndex=2),'Combo unselected row retains idle background');
    finally
      SDL_DestroySurface(S);
    end;
    Combo.Items.Clear;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Combo.PaintOverlay(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read cleared combo popup');
    try
      Check((RedAt(40,115)=0) AND NOT Combo.DroppedDown,'Clearing combo removes popup highlight');
    finally
      SDL_DestroySurface(S);
    end;
    Context.Resize(400,200);
    Context.Root.Add(Combo);
    Combo.Bounds:=GuiRect(350,170,80,30);
    Combo.AddItem('A');
    Combo.AddItem('B');
    Combo.AddItem('C');
    Combo.DropDownCount:=2;
    Combo.SelectedIndex:=1;
    Combo.DroppedDown:=True;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Combo.PaintOverlay(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read viewport-constrained combo popup');
    try
      Check(RedAt(330,155)=200,'Upward combo popup paints selected row at clamped horizontal position');
      Check((RedAt(330,180)=0) AND (RedAt(310,155)=0),'Constrained combo popup stays above anchor and inside its clamped rectangle');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=$40000051;
    Combo.HandleEvent(E);
    Combo.PaintOverlay(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read combo keyboard preview');
    try
      Check((RedAt(330,155)=50) AND (RedAt(330,125)=200) AND (Combo.SelectedIndex=1),
      'Combo keyboard preview paints independently of committed selection');
    finally
      SDL_DestroySurface(S);
    end;
    Combo.DroppedDown:=False;
    Combo.Bounds:=GuiRect(10,10,180,40);
    Combo.Editable:=True;
    Combo.Text:='123456789012345678901234567890';
    Combo.SelectAll;
    Combo.Focused:=True;
    Combo.CaretBlink:=False;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Combo.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read editable combo selection');
    try
      Check(RedAt(120,30)=200,'Editable combo paints selection in text lane');
      Check((RedAt(182,35)=0) AND (RedAt(195,30)=0),'Editable combo selection stays outside arrow and control edge');
    finally
      SDL_DestroySurface(S);
    end;
    Combo.Items.Add('Completed');
    Combo.Text:='co';
    Combo.CaretIndex:=2;
    Combo.CompleteText;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Combo.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read combo completion suffix');
    try
      Check((RedAt(22,30)=0) AND (RedAt(42,30)=200) AND (Combo.SelectedText='mpleted'),
      'Combo completion selects and paints only the suggested suffix');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    Combo.Free;
    Context.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSpinPixels(ARenderer: PSDL_Renderer);
var Spin: TGuiSpinEdit;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
SavedX,SavedY: Single;
  E: TGuiEvent;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read spin pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Spin:=TGuiSpinEdit.Create;
  Canvas:=TMetricPixelCanvas.Create(ARenderer);
  try
    Spin.Bounds:=GuiRect(10,10,180,40);
    Spin.Focused:=True;
    Spin.CaretBlink:=False;
    SetStyleDrawable(Spin, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(Spin, sdsHoverBackground,GuiColorDrawable(GuiColor(50,50,50)));
    SetStyleDrawable(Spin, sdsPressedBackground,GuiColorDrawable(GuiColor(100,100,100)));
    SetStyleDrawable(Spin, sdsSelection,GuiColorDrawable(GuiColor(200,0,0)));
    SetStyleColor(Spin, scsTextColor,GuiColor(0,0,0));
    Spin.Text:='123456789012345678901234567890';
    Spin.SelectAll;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Spin.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read spin editor selection');
    try
      Check(RedAt(120,30)=200,'Spin editor paints text selection inside edit lane');
      Check(RedAt(170,25)=0,'Spin selection does not cover idle arrow-button face');
      Check(RedAt(195,30)=0,'Spin editor paints no text beyond control bounds');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(170,25);
    Spin.HandleEvent(E);
    Spin.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read spin hovered arrow');
    try
      Check((RedAt(170,25)=50) AND (RedAt(170,40)=0),'Only hovered spin arrow uses hover face');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(170,25);
    Spin.HandleEvent(E);
    Spin.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read spin pressed arrow');
    try
      Check((RedAt(170,25)=100) AND (RedAt(170,40)=0),'Only held spin arrow uses pressed face');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseUp;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(170,25);
    Spin.HandleEvent(E);
    Spin.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read spin released arrow');
    try
      Check(RedAt(170,25)=50,'Spin arrow returns to hover face after release');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    Spin.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestWheelPixels(ARenderer: PSDL_Renderer);
var W: TGuiWheelPicker;
Canvas: TWheelPixelCanvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  E: TGuiEvent;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read wheel pixel');
    Result:=C.R;
  end;
  procedure Render;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    W.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read wheel rendering');
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  W:=TGuiWheelPicker.Create;
  Canvas:=TWheelPixelCanvas.Create(ARenderer);
  try
    W.Bounds:=GuiRect(10,10,160,180);
    W.Padding:=GuiBox(0);
    SetStyleDrawable(W, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(W, sdsSelection,GuiColorDrawable(GuiColor(40,0,0)));
    SetStyleColor(W, scsTextColor,GuiColor(255,255,255));
    SetStyleColor(W, scsDisabledTextColor,GuiColor(120,120,120));
    for I:=0 to 9 do W.AddItem('X');
    W.ItemIndex:=5;
    Render;
    try
      Check((RedAt(90,28)<RedAt(90,64)) AND (RedAt(90,64)<RedAt(90,100)) AND (RedAt(90,100)=255),
        'Wheel rows fade away from fully opaque centered selection');
      Check((RedAt(30,100)=40) AND (RedAt(30,64)=0),'Wheel selection highlight is confined to center row');
      Check((RedAt(90,5)=0) AND (RedAt(90,195)=0),'Wheel rows stay clipped to bounds');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(90,100);
    W.HandleEvent(E);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(90,80);
    W.HandleEvent(E);
    Render;
    try
      Check((RedAt(90,80)>100) AND (RedAt(90,100)=40),'Wheel drag translates rows while highlight stays centered');
    finally
      SDL_DestroySurface(S);
    end;
    W.ItemIndex:=5;
    W.Enabled:=False;
    Render;
    try
      Check(RedAt(90,100)=120,'Disabled wheel text is muted');
    finally
      SDL_DestroySurface(S);
    end;
    W.Items.Clear;
    Render;
    try
      Check(RedAt(30,100)=0,'Empty wheel has no phantom center selection');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    W.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestRangePixels(ARenderer: PSDL_Renderer);
var R: TGuiRangeSlider;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  E: TGuiEvent;
  SavedX,SavedY: Single;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read range-slider pixel');
    Result:=C.R;
  end;
  procedure Render;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    R.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read range-slider rendering');
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  R:=TGuiRangeSlider.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    R.Bounds:=GuiRect(10,10,220,40);
    SetStyleColor(R, scsBorderColor,GuiColor(60,60,60));
    SetStyleDrawable(R, sdsThumb,GuiColorDrawable(GuiColor(180,0,0)));
    SetStyleColor(R, scsDisabledTextColor,GuiColor(90,90,90));
    SetStyleDrawable(R, sdsBackground,GuiColorDrawable(GuiColor(255,255,255)));
    SetStyleDrawable(R, sdsPressedBackground,R.Style.Background);
    Render;
    try
      Check((RedAt(70,30)=255) AND (RedAt(170,30)=255),'Range slider paints two distinct endpoint thumbs');
      Check((RedAt(40,30)=60) AND (RedAt(120,30)=180) AND (RedAt(200,30)=60),'Range fill covers only the selected interval');
    finally
      SDL_DestroySurface(S);
    end;
    R.Live:=False;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(70,30);
    R.HandleEvent(E);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(120,30);
    R.HandleEvent(E);
    Render;
    try
      Check((RedAt(80,30)=60) AND (RedAt(120,30)=255) AND (RedAt(145,30)=180) AND (R.LowerValue=25),
      'Deferred range rendering follows preview without committing values');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekCancel;
    R.HandleEvent(E);
    R.Orientation:=goVertical;
    R.Bounds:=GuiRect(10,10,40,220);
    Render;
    try
      Check((RedAt(30,70)=255) AND (RedAt(30,170)=255) AND (RedAt(30,120)=180) AND (RedAt(30,40)=60),
      'Vertical range thumbs and interval fill follow upward value direction');
    finally
      SDL_DestroySurface(S);
    end;
    R.Enabled:=False;
    Render;
    try
      Check(RedAt(30,120)=90,'Disabled range interval is muted');
    finally
      SDL_DestroySurface(S);
    end;
    R.Enabled:=True;
    R.SetValues(50,50);
    Render;
    try
      Check((RedAt(30,120)=255) AND (RedAt(30,90)=60),'Coincident range endpoints render without spurious interval fill');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    R.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestDelayPixels(ARenderer: PSDL_Renderer);
var B: TPixelDelay;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  E: TGuiEvent;
  SDLEvent: TSDL_Event;
  SavedX,SavedY: Single;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read delay pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TPixelDelay.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    SDLEvent:=Default(TSDL_Event);
    SDLEvent.type_:=SDL_EVENT_KEY_DOWN;
    SDLEvent.key.key:=32;
    SDLEvent.key.repeat_:=True;
    Check(GuiEventFromSDL3(SDLEvent,E) AND E.KeyRepeat,'SDL preserves key-repeat metadata for timed controls');
    SDLEvent.key.mod_:=SDL_KMOD_LGUI OR SDL_KMOD_RCTRL OR SDL_KMOD_LSHIFT;
    Check(GuiEventFromSDL3(SDLEvent, E) AND (E.Modifiers = [gemMeta, gemCtrl, gemShift]),
      'SDL preserves independent GUI and Control modifiers');
    SDLEvent.type_:=SDL_EVENT_KEY_UP;
    SDLEvent.key.mod_:=SDL_KMOD_RGUI;
    Check(GuiEventFromSDL3(SDLEvent, E) AND (E.Modifiers = [gemMeta]) AND NOT E.KeyRepeat,
      'SDL release preserves GUI without leaking Control or repeat state');
    B.Bounds:=GuiRect(10,10,110,40);
    SetStyleColor(B, scsCheckedBorderColor,GuiColor(255,0,0));
    SetStyleColor(B, scsDisabledTextColor,GuiColor(90,90,90));
    SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsPressedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsCheckedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(30,20);
    B.HandleEvent(E);
    B.Ticks:=1500;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read delay progress strip');
    try
      Check((RedAt(30,43)=255) AND (RedAt(90,43)=0),'Delay strip fills exactly elapsed half');
      Check(RedAt(30,38)=0,'Delay strip leaves caption interior unobscured');
      Check(NOT B.Checked,'Painting progress does not trigger activation');
    finally
      SDL_DestroySurface(S);
    end;
    B.Ticks:=3000;
    B.UpdateHold;
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read confirmed delay strip');
    try
      Check((RedAt(110,43)=255) AND B.Checked,'Confirmed delay strip remains fully filled');
    finally
      SDL_DestroySurface(S);
    end;
    B.Enabled:=False;
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read disabled delay strip');
    try
      Check(RedAt(30,43)=90,'Disabled confirmation progress is muted');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestSwitchListPixels(ARenderer: PSDL_Renderer);
var L: TGuiSwitchListBox;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  E: TGuiEvent;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read switch-list pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  L:=TGuiSwitchListBox.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    L.Bounds:=GuiRect(10,10,180,110);
    L.Padding:=GuiBox(4);
    L.ItemHeight:=34;
    L.BackgroundColor:=GuiColor(0,0,0);
    SetStyleDrawable(L, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(L, sdsCheckedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(L, sdsSelection,GuiColorDrawable(GuiColor(120,0,0)));
    SetStyleColor(L, scsTextColor,GuiColor(255,255,255));
    SetStyleColor(L, scsDisabledTextColor,GuiColor(90,90,90));
    for I:=0 to 9 do L.AddItem('');
    L.Checked[1]:=True;
    L.Checked[2]:=True;
    L.ItemEnabled[2]:=False;
    L.SelectedIndex:=1;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    L.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read switch-list rendering');
    try
      Check((RedAt(32,31)=255) AND (RedAt(52,31)=0),'Unchecked row switch thumb is at left');
      Check((RedAt(32,65)=0) AND (RedAt(52,65)=255),'Checked row switch thumb is at right');
      Check(RedAt(52,99)=90,'Disabled switch thumb is dimmed');
      Check(RedAt(160,65)=120,'Switch-list selection spans caption area');
    finally
      SDL_DestroySurface(S);
    end;
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(32,31);
    L.HandleEvent(E);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(42,31);
    L.HandleEvent(E);
    SDL_RenderClear(ARenderer);
    L.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read switch-list drag preview');
    try
      Check((RedAt(42,31)=255) AND NOT L.Checked[0],'Switch drag renders midpoint without early state commit');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    L.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestCheckListPixels(ARenderer: PSDL_Renderer);
var L: TGuiCheckListBox;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read checklist pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  L:=TGuiCheckListBox.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    L.Bounds:=GuiRect(10,10,180,110);
    L.Padding:=GuiBox(4);
    L.ItemHeight:=34;
    L.BackgroundColor:=GuiColor(0,0,0);
    SetStyleDrawable(L, sdsSelection,GuiColorDrawable(GuiColor(120,0,0)));
    SetStyleColor(L, scsBorderColor,GuiColor(60,60,60));
    SetStyleColor(L, scsCheckedBorderColor,GuiColor(255,255,255));
    SetStyleColor(L, scsDisabledTextColor,GuiColor(90,90,90));
    for I:=0 to 9 do L.AddItem('');
    L.State[1]:=gcbGrayed;
    L.State[2]:=gcbGrayed;
    L.ItemEnabled[2]:=False;
    L.SelectedIndex:=1;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    L.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read checklist rendering');
    try
      Check((RedAt(31,31)=0) AND (RedAt(31,65)=255) AND (RedAt(31,99)=90),
        'Checklist centers mixed indicators and dims disabled state');
      Check(RedAt(160,65)=120,'Checklist selection spans caption area');
      Check(RedAt(31,60)=120,'Mixed indicator retains unfilled interior above dash');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    L.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestRadioGroupPixels(ARenderer: PSDL_Renderer);
var R: TGuiRadioGroup;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read radio row pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  R:=TGuiRadioGroup.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    R.Bounds:=GuiRect(10,10,180,110);
    R.Padding:=GuiBox(4);
    R.ItemHeight:=34;
    R.BackgroundColor:=GuiColor(0,0,0);
    SetStyleDrawable(R, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(R, sdsSelection,GuiColorDrawable(GuiColor(120,0,0)));
    SetStyleColor(R, scsBorderColor,GuiColor(60,60,60));
    SetStyleColor(R, scsCheckedBorderColor,GuiColor(255,255,255));
    for I:=0 to 9 do R.AddItem('');
    R.ItemIndex:=1;
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    R.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read full-row radio rendering');
    try
      Check((RedAt(31,31)=0) AND (RedAt(31,65)=255) AND (RedAt(31,99)=0),
        'Radio group paints exactly one centered selected dot');
      Check(RedAt(160,65)=120,'Radio selection spans the caption and full row');
      Check((RedAt(31,56)=255) AND (RedAt(31,58)=120),'Radio group retains circular outline with an unfilled interior');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    R.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestRadioPixels(ARenderer: PSDL_Renderer);
var B: TGuiRadioButton;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  I,Expected: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TGuiRadioButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Bounds:=GuiRect(10,10,120,36);
    B.Caption:='';
    SetStyleFloat(B, sfsBorderWidth,0);
    SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsCheckedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsThumb,GuiColorDrawable(GuiColor(255,255,255)));
    SetStyleColor(B, scsDisabledTextColor,GuiColor(80,80,80));
    for I:=0 to 2 do
    begin
      B.Checked:=I>0;
      B.Enabled:=I<2;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      B.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read radio indicator pixels');
      try
        Check(SDL_ReadSurfacePixel(S,23,28,@C.R,@C.G,@C.B,@C.A),'Read centered radio dot');
        case I of 0: Expected:=0;
        1: Expected:=255;
        else Expected:=80;
        end;
        Check(C.R=Expected,'Radio dot distinguishes unchecked, checked and muted disabled states');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestTabButtonPixels(ARenderer: PSDL_Renderer);
var B: TGuiTabButton;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read tab pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TGuiTabButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Bounds:=GuiRect(10,10,120,36);
    B.Caption:='';
    SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(B, sdsCheckedBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleColor(B, scsCheckedBorderColor,GuiColor(255,255,255));
    SetStyleColor(B, scsBorderColor,GuiColor(40,40,40));
    for I:=0 to 1 do
    begin
      B.Down:=I=1;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      B.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read standalone tab rendering');
      try
        if I=0 then Check((RedAt(60,45)=40) AND (RedAt(60,44)=0),'Unselected tab has a thin baseline')
        else Check((RedAt(60,44)=255) AND (RedAt(60,45)=255) AND (RedAt(12,45)=0),
          'Selected tab has an inset two-pixel accent underline');
        Check(RedAt(10,20)=0,'Standalone tab avoids a duplicate side border');
      finally
        SDL_DestroySurface(S);
      end;
    end;
    B.Down:=True;
    B.Bounds:=GuiRect(10,10,8,3);
    SetStyleColor(B, scsDisabledTextColor,GuiColor(100,100,100));
    for I:=0 to 1 do
    begin
      B.Enabled:=I=0;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      B.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read narrow tab rendering');
      try
        if I=0 then Check(RedAt(13,11)=255,'Narrow selected tab retains an accent underline')
        else Check(RedAt(13,11)=100,'Narrow disabled selected tab retains a muted underline');
        Check((RedAt(9,11)=0) AND (RedAt(18,11)=0) AND (RedAt(13,13)=0),
          'Narrow tab underline remains inside its bounds');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestToolbarPixels(ARenderer: PSDL_Renderer);
var Bar: TGuiToolBar;
Child: TGuiPanel;
Sep: TGuiSeparator;
Canvas: TGuiSDL3Canvas;
  S: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read toolbar pixel');
    Result:=C.R;
  end;
  procedure CheckDockedBar;
  var
    Palette: TGuiToolWindow;
    Tools: TGuiIconToolBar;
    Edge: TGuiAlign;
    procedure CheckEdgePixel(X, Y: Integer; AEdge: TGuiAlign);
    begin
      if Edge = AEdge then Check(RedAt(X, Y) = 220, 'Dock divider faces the workspace')
      else Check(RedAt(X, Y) = 40, 'Other three dock edges blend into the palette');
    end;
  begin
    Palette:=TGuiToolWindow.Create;
    try
      SetStyleDrawable(Palette, sdsBackground, GuiColorDrawable(GuiColor(40, 40, 40)));
      SetStyleColor(Palette, scsBorderColor, GuiColor(220, 220, 220));
      Palette.BorderWidth:=1;
      Tools:=TGuiIconToolBar.Create;
      Palette.ClientPanel.Add(Tools);
      Tools.Align:=gaClient;
      SetStyleColor(Tools, scsBackgroundColor, GuiColor(70, 70, 70));
      SetStyleColor(Tools, scsBorderColor, GuiColor(160, 160, 160));
      for Edge:=gaTop to gaRight do
      begin
        Palette.DockTo(Edge);
        Palette.Arrange(GuiRect(10, 10, 80, 60));
        Palette.Paint(Canvas);
        S:=SDL_RenderReadPixels(ARenderer, nil);
        Check(Assigned(S), 'Read docked toolbar rendering');
        try
          CheckEdgePixel(50, 69, gaTop);
          CheckEdgePixel(50, 10, gaBottom);
          CheckEdgePixel(89, 40, gaLeft);
          CheckEdgePixel(10, 40, gaRight);
          Check((RedAt(88, 40) = 70) AND (RedAt(50, 68) = 70),
            'Client toolbar paints its surface through the former inner frame');
        finally
          SDL_DestroySurface(S);
        end;
      end;
    finally
      Palette.Free;
    end;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Bar:=TGuiToolBar.Create;
  Sep:=TGuiSeparator.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    Bar.Bounds:=GuiRect(10,10,80,30);
    Bar.Padding:=GuiBox(0);
    Bar.Spacing:=0;
    Child:=TGuiPanel.Create;
    Child.Bounds:=GuiRect(0,0,160,30);
    Child.Margin:=GuiBox(0);
    Child.BackgroundColor:=GuiColor(200,0,0);
    SetStyleFloat(Child, sfsBorderWidth,0);
    Bar.Add(Child);
    Bar.Arrange(Bar.Bounds);
    Sep.Bounds:=GuiRect(10,60,40,4);
    Sep.Thickness:=100;
    SetStyleColor(Sep, scsBorderColor,GuiColor(150,0,0));
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Bar.Paint(Canvas);
    Sep.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read toolbar and separator rendering');
    try
      Check((RedAt(40,25)=200) AND (RedAt(100,25)=0),'Toolbar clips overflowing embedded child pixels');
      Check((RedAt(20,61)=150) AND (RedAt(20,59)=0) AND (RedAt(20,65)=0),
        'Oversized separator paints only inside its own thickness bounds');
    finally
      SDL_DestroySurface(S);
    end;
    CheckDockedBar;
  finally
    Bar.Free;
    Sep.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestExpanderPixels(ARenderer: PSDL_Renderer);
var
  Section: TPixelExpander;
  Body, Action: TGuiPanel;
  Parent: TGuiTransparentPanel;
  Canvas: TGuiSDL3Canvas;
  Surface: PSDL_Surface;
  SavedX, SavedY: Single;

  function RedAt(X, Y: Integer): Byte;
  var
    C: TGuiColor;
  begin
    if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Read expander pixel');
    Result:=C.R;
  end;

begin
  SDL_GetRenderScale(ARenderer, @SavedX, @SavedY);
  SDL_SetRenderScale(ARenderer, 1, 1);
  Parent:=TGuiTransparentPanel.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    Parent.Bounds:=GuiRect(0, 0, 120, 110);
    Section:=TPixelExpander.Create;
    Parent.Add(Section);
    Section.Bounds:=GuiRect(4, 4, 110, 0);
    Section.HeaderHeight:=24;
    SetStyleDrawable(Section, sdsBackground, GuiColorDrawable(GuiColor(50, 0, 0)));
    Body:=TGuiPanel.Create;
    Section.Add(Body);
    Body.Bounds:=GuiRect(0, 0, 120, 60);
    Body.BackgroundColor:=GuiColor(125, 0, 0);
    Action:=TGuiPanel.Create;
    Section.HeaderActions.Add(Action);
    Action.Bounds:=GuiRect(0, 0, 24, 16);
    Action.BackgroundColor:=GuiColor(200, 0, 0);
    Section.Animated:=True;
    Section.AnimationDuration:=100;
    Section.Expanded:=False;
    Section.Ticks:=50;
    Parent.Arrange(Parent.Bounds);
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Parent.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read animated section');
    try
      Check((RedAt(38, 15) = 50) AND (RedAt(94, 15) = 200), 'Header and action remain visible during collapse');
      Check((RedAt(38, 28) = 125) AND (RedAt(38, 57) = 125) AND (RedAt(38, 58) = 0) AND (RedAt(114, 40) = 0),
        'Halfway collapse clips the body at the measured height and width');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Parent.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer, SavedX, SavedY);
  end;
end;

procedure TestSegmentedButtonPixels(ARenderer: PSDL_Renderer);
var
  B: TGuiSegmentedButton;
  Canvas: TGuiSDL3Canvas;
  S: PSDL_Surface;
  SavedX, SavedY: Single;

  function RedAt(X, Y: Integer): Byte;
  var
    C: TGuiColor;
  begin
    if NOT SDL_ReadSurfacePixel(S, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Read segment pixel');
    Result:=C.R;
  end;

begin
  SDL_GetRenderScale(ARenderer, @SavedX, @SavedY);
  SDL_SetRenderScale(ARenderer, 1, 1);
  B:=TGuiSegmentedButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Bounds:=GuiRect(10, 10, 91, 24);
    B.AddItem('');
    B.AddItem('');
    B.AddItem('');
    B.SelectedIndex:=1;
    SetStyleFloat(B, sfsBorderWidth, 1);
    SetStyleFloat(B, sfsCornerRadius, 5);
    SetStyleDrawable(B, sdsBackground, GuiColorDrawable(GuiColor(30, 0, 0)));
    SetStyleDrawable(B, sdsCheckedBackground, GuiColorDrawable(GuiColor(100, 0, 0)));
    SetStyleColor(B, scsBorderColor, GuiColor(150, 0, 0));
    SetStyleColor(B, scsCheckedBorderColor, GuiColor(240, 0, 0));
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    B.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(S), 'Read segmented button rendering');
    try
      Check((RedAt(10, 10) = 0) AND (RedAt(10, 22) = 150) AND (RedAt(100, 22) = 150) AND (RedAt(101, 22) = 0),
        'Segment strip rounds the outer corners and covers the entire width');
      Check((RedAt(39, 22) = 30) AND (RedAt(40, 22) = 240) AND (RedAt(41, 22) = 100) AND
        (RedAt(70, 22) = 100) AND (RedAt(71, 22) = 240) AND (RedAt(72, 22) = 30),
        'Segment neighbours share exactly one divider at each edge');
      Check((RedAt(40, 10) = 240) AND (RedAt(71, 10) = 240) AND (RedAt(71, 33) = 240) AND (RedAt(41, 11) = 100),
        'Selected outline meets the dividers at square interior corners');
    finally
      SDL_DestroySurface(S);
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer, SavedX, SavedY);
  end;
end;

procedure TestSpeedButtonPixels(ARenderer: PSDL_Renderer);
var B: TGuiSpeedButton;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read speed button pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  B:=TGuiSpeedButton.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    B.Bounds:=GuiRect(10,10,32,32);
    B.Caption:='';
    B.Icon:=GuiColorDrawable(GuiColor(255,255,255));
    SetStyleFloat(B, sfsBorderWidth,0);
    SetStyleFloat(B, sfsCornerRadius,0);
    SetStyleDrawable(B, sdsCheckedBackground,GuiColorDrawable(GuiColor(120,0,0)));
    for I:=0 to 1 do
    begin
      B.Down:=I=1;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      B.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read speed button rendering');
      try
        Check((RedAt(18,26)=255) AND (RedAt(33,26)=255) AND (RedAt(17,26)=I*120) AND
          (RedAt(34,26)=I*120),'Speed button icon is exactly centered in idle and down states');
        Check(RedAt(12,12)=I*120,'Speed button retains transparent idle and visible checked surface');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    B.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestDeterminateProgressPixels(ARenderer: PSDL_Renderer);
var P: TGuiProgressBar;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  Axis,Rev,X,Y,Mode: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    Check(SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A),'Read progress pixel');
    Result:=C.R;
  end;
  procedure Paint;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    P.Paint(Canvas);
    S:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(S),'Read determinate progress');
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  P:=TGuiProgressBar.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    P.Padding:=GuiBox(0);
    SetStyleFloat(P, sfsCornerRadius,0);
    SetStyleFloat(P, sfsBorderWidth,0);
    SetStyleDrawable(P, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(P, sdsTrack,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(P, sdsThumb,GuiColorDrawable(GuiColor(255,255,255)));
    P.Bounds:=GuiRect(20,20,100,20);
    P.MinValue:=-3.0E38;
    P.MaxValue:=3.0E38;
    P.Value:=0;
    Paint;
    try
      Check((RedAt(69,30)=255) AND (RedAt(70,30)=0),
        'Extreme finite range retains exact midpoint progress');
    finally
      SDL_DestroySurface(S);
    end;
    P.ShowThreshold:=True;
    P.ThresholdValue:=0;
    P.ThresholdColor:=GuiColor(180,0,0);
    Paint;
    try
      Check(RedAt(70,30)=180,'Extreme finite range threshold uses the same midpoint');
    finally
      SDL_DestroySurface(S);
    end;
    P.ShowThreshold:=False;
    P.MinValue:=0;
    P.MaxValue:=100;
    P.ShowThreshold:=True;
    P.ThresholdValue:=50;
    P.ShowTicks:=True;
    P.TickCount:=5;
    P.Padding:=GuiBox(4);
    P.Bounds:=GuiRect(20,20,2,2);
    Paint;
    try
      for Y:=15 to 30 do for X:=15 to 30 do
        if (X<20) OR (X>=22) OR (Y<20) OR (Y>=22) then
          Check(RedAt(X,Y)=0,'Tiny decorated progress stays inside control bounds');
    finally
      SDL_DestroySurface(S);
    end;
    P.Bounds:=GuiRect(20,20,0,0);
    Paint;
    try
      Check(RedAt(24,24)=0,'Empty decorated progress paints nothing');
    finally
      SDL_DestroySurface(S);
    end;
    P.ShowThreshold:=False;
    P.ShowTicks:=False;
    P.Padding:=GuiBox(0);
    P.Bounds:=GuiRect(20,20,100,20);
    P.SegmentCount:=High(Integer);
    P.Value:=50;
    Paint;
    try
      Check((RedAt(69,30)=255) AND (RedAt(70,30)=0),
      'Dense segments preserve the continuous progress envelope');
    finally
      SDL_DestroySurface(S);
    end;
    P.ShowTicks:=True;
    P.TickCount:=High(Integer);
    P.TickColor:=GuiColor(180,0,0);
    Paint;
    try
      Check((RedAt(20,30)=180) AND (RedAt(119,30)=180) AND (RedAt(120,30)=0),
      'Dense ticks form a bounded band without escaping the track');
    finally
      SDL_DestroySurface(S);
    end;
    P.ShowTicks:=False;
    P.SegmentCount:=2;
    P.SegmentGap:=20;
    P.Value:=25;
    for Axis:=0 to 1 do for Rev:=0 to 1 do
    begin
      P.Orientation:=TGuiOrientation(Axis);
      P.Reverse:=Rev=1;
      if Axis=0 then P.Bounds:=GuiRect(20,20,100,20)
      else P.Bounds:=GuiRect(20,20,20,100);
      Paint;
      try
        if Axis=0 then
        begin
          if Rev=0 then Check((RedAt(39,30)=255) AND (RedAt(40,30)=0),
            'Quarter progress fills half the first segment')
          else Check((RedAt(100,30)=255) AND (RedAt(99,30)=0),
            'Reversed quarter progress fills half the first segment');
        end else
        begin
          if Rev=0 then Check((RedAt(30,100)=255) AND (RedAt(30,99)=0),
            'Vertical quarter progress fills half the first segment')
          else Check((RedAt(30,39)=255) AND (RedAt(30,40)=0),
            'Reversed vertical quarter progress fills half the first segment');
        end;
      finally
        SDL_DestroySurface(S);
      end;
    end;
    P.Enabled:=False;
    SetStyleColor(P, scsDisabledTextColor,GuiColor(100,100,100));
    for Mode:=0 to 2 do
    begin
      case Mode of
        0: P.SegmentCount:=0;
        1: P.SegmentCount:=2;
        2: P.SegmentCount:=High(Integer);
      end;
      P.Value:=75;
      P.SegmentGap:=20;
      for Axis:=0 to 1 do for Rev:=0 to 1 do
      begin
        P.Orientation:=TGuiOrientation(Axis);
        P.Reverse:=Rev=1;
        if Axis=0 then P.Bounds:=GuiRect(20,20,100,20)
        else P.Bounds:=GuiRect(20,20,20,100);
        Paint;
        try
          if Axis=0 then
          begin
            if Rev=0 then Check((RedAt(30,30)=100) AND (RedAt(85,30)=100),
              'Disabled normal and partial progress fills use disabled color')
            else Check((RedAt(110,30)=100) AND (RedAt(55,30)=100),
              'Disabled reversed progress fills use disabled color');
          end else
          begin
            if Rev=0 then Check((RedAt(30,110)=100) AND (RedAt(30,55)=100),
              'Disabled vertical progress fills use disabled color')
            else Check((RedAt(30,30)=100) AND (RedAt(30,85)=100),
              'Disabled reversed vertical progress fills use disabled color');
          end;
        finally
          SDL_DestroySurface(S);
        end;
      end;
    end;
    P.Enabled:=True;
    P.SegmentCount:=10;
    P.SegmentGap:=100;
    P.Value:=100;
    for Axis:=0 to 1 do for Rev:=0 to 1 do
    begin
      P.Orientation:=TGuiOrientation(Axis);
      P.Reverse:=Rev=1;
      if Axis=0 then P.Bounds:=GuiRect(20,20,100,20)
      else P.Bounds:=GuiRect(20,20,20,100);
      Paint;
      try
        Check((RedAt(19,30)=0) AND (RedAt(120,30)=0) AND
          (RedAt(30,19)=0) AND (RedAt(30,120)=0),
          'Oversized segment gaps never paint outside the track in either direction');
        Check(RedAt(23,23)=255,'Oversized gaps retain visible segments');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    P.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestMarqueePixels(ARenderer: PSDL_Renderer);
var P: TPixelProgress;
Canvas: TGuiSDL3Canvas;
S: PSDL_Surface;
C: TGuiColor;
  SavedX,SavedY: Single;
  Axis,Rev,Frame: Integer;
  A,B: Byte;
  AtStart: Boolean;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(S,X,Y,@C.R,@C.G,@C.B,@C.A) then raise Exception.Create('Read marquee pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  P:=TPixelProgress.Create;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    P.Marquee:=True;
    P.MarqueeInterval:=1000;
    P.Padding:=GuiBox(0);
    SetStyleDrawable(P, sdsBackground,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(P, sdsTrack,GuiColorDrawable(GuiColor(0,0,0)));
    SetStyleDrawable(P, sdsThumb,GuiColorDrawable(GuiColor(255,255,255)));
    SetStyleFloat(P, sfsBorderWidth,0);
    for Axis:=0 to 1 do for Rev:=0 to 1 do for Frame:=0 to 1 do
    begin
      P.Orientation:=TGuiOrientation(Axis);
      P.Reverse:=Rev=1;
      P.Ticks:=Frame*500;
      if P.Orientation=goHorizontal then P.Bounds:=GuiRect(10,10,100,20)
      else P.Bounds:=GuiRect(10,10,20,100);
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      P.Paint(Canvas);
      S:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(S),'Read marquee rendering');
      try
        if P.Orientation=goHorizontal then
        begin
          A:=RedAt(20,20);
          B:=RedAt(100,20);
          AtStart:=Frame=Rev;
        end
        else
        begin
          A:=RedAt(20,20);
          B:=RedAt(20,100);
          AtStart:=Frame<>Rev;
        end;
        Check((AtStart AND (A=255) AND (B=0)) OR (NOT AtStart AND (A=0) AND (B=255)),
          'Marquee respects animation endpoints, orientation and reverse');
        Check(RedAt(5,5)=0,'Marquee does not escape its bounds');
      finally
        SDL_DestroySurface(S);
      end;
    end;
  finally
    P.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestOptionButtonBounds(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
B: TGuiButton;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  Kind,X,Y: Integer;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  try
    for Kind:=0 to 1 do
    begin
      if Kind=0 then B:=TGuiCheckBox.Create else B:=TGuiRadioButton.Create;
      try
        B.Bounds:=GuiRect(20,20,8,6);
        B.Caption:='';
        SetStyleDrawable(B, sdsBackground,GuiColorDrawable(GuiColor(255,255,255)));
        SetStyleColor(B, scsBorderColor,GuiColor(255,255,255));
        if Kind=0 then TGuiCheckBox(B).State:=gcbGrayed else TGuiRadioButton(B).Checked:=True;
        SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
        SDL_RenderClear(ARenderer);
        B.Paint(Canvas);
        Surface:=SDL_RenderReadPixels(ARenderer,nil);
        Check(Assigned(Surface),'Read tiny option button');
        try
          for Y:=8 to 42 do for X:=8 to 48 do
            if (X<20) OR (X>=28) OR (Y<20) OR (Y>=26) then
            begin
              if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
                raise Exception.Create('Cannot read option bounds pixel');
              if (C.R<>0) OR (C.G<>0) OR (C.B<>0) then
                raise Exception.Create('Checkbox/radio painting escaped tiny control bounds');
            end;
          Check(True,'Checkbox/radio painting stays inside tiny control bounds');
        finally
          SDL_DestroySurface(Surface);
        end;
      finally
        B.Free;
      end;
    end;
  finally
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestPageIndicatorPixels(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
D: TGuiPageIndicator;
Surface: PSDL_Surface;
  C: TGuiColor;
  SavedX,SavedY: Single;
  I: Integer;
  function RedAt(X,Y: Integer): Byte;
  begin
    if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
      raise Exception.Create('Read page indicator pixel');
    Result:=C.R;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  D:=TGuiPageIndicator.Create;
  try
    D.Bounds:=GuiRect(10,10,100,40);
    D.Padding:=GuiBox(0);
    D.Count:=3;
    SetStyleColor(D, scsBorderColor,GuiColor(80,80,80));
    SetStyleColor(D, scsCheckedBorderColor,GuiColor(255,255,255));
    for I:=0 to 2 do
    begin
      D.SelectedIndex:=I;
      SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
      SDL_RenderClear(ARenderer);
      D.Paint(Canvas);
      Surface:=SDL_RenderReadPixels(ARenderer,nil);
      Check(Assigned(Surface),'Read page indicator rendering');
      try
        Check(RedAt(42+I*18,30)=255,'Selected dot is centered at its exact page position');
        Check(Abs(Integer(RedAt(42+((I+1) MOD 3)*18,30))-40)<=1,'Unselected dots are dim translucent markers');
        Check((RedAt(37,25)=0) AND (RedAt(10,10)=0),'Page dots retain circular corners and clear margins');
      finally
        SDL_DestroySurface(Surface);
      end;
    end;
  finally
    D.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestActivityAndSwitchPixels(ARenderer: PSDL_Renderer);
var Canvas: TGuiSDL3Canvas;
Busy: TPixelActivityIndicator;
Switch: TGuiToggleSwitch;
  Box: TGuiCheckBox;
  SavedX,SavedY: Single;
  Blank,First,Second: UInt64;
  Surface: PSDL_Surface;
  C: TGuiColor;
  procedure Clear;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
  end;
  function Hash: UInt64;
  var X,Y: Integer;
  begin
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(Surface),'Read new-control pixels');
    try
      Result:=0;
      for Y:=0 to 79 do for X:=0 to 119 do
      begin
        if NOT SDL_ReadSurfacePixel(Surface,X,Y,@C.R,@C.G,@C.B,@C.A) then
          raise Exception.Create('Read control pixel');
        Result:=((Result SHL 5) OR (Result SHR 59)) XOR UInt64(C.R+C.G*256+C.B*65536);
      end;
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
  procedure CheckThumb(AOn: Boolean);
  var L,R: Byte;
  begin
    Switch.Checked:=AOn;
    Clear;
    Switch.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    Check(Assigned(Surface),'Read toggle switch thumb');
    try
      Check(SDL_ReadSurfacePixel(Surface,49,30,@C.R,@C.G,@C.B,@C.A),'Read left thumb center');
      L:=C.R;
      Check(SDL_ReadSurfacePixel(Surface,71,30,@C.R,@C.G,@C.B,@C.A),'Read right thumb center');
      R:=C.R;
      Check(((NOT AOn) AND (L=255) AND (R=0)) OR (AOn AND (L=0) AND (R=255)),
        'Switch renders its thumb at the correct checked/unchecked endpoint');
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Busy:=TPixelActivityIndicator.Create;
  Switch:=TGuiToggleSwitch.Create;
  Box:=TGuiCheckBox.Create;
  try
    Busy.Bounds:=GuiRect(10,10,40,40);
    Clear;
    Blank:=Hash;
    Busy.Ticks:=0;
    Busy.Paint(Canvas);
    First:=Hash;
    Clear;
    Busy.Ticks:=80;
    Busy.Paint(Canvas);
    Second:=Hash;
    Check((First<>Blank) AND (Second<>First),'Activity animation produces distinct visible SDL frames');
    Clear;
    Busy.Animate:=False;
    Busy.Paint(Canvas);
    Check(Hash=Blank,'Stopped activity indicator is absent from SDL pixels');
    Busy.Animate:=True;
    Busy.Enabled:=False;
    Busy.Ticks:=0;
    Clear;
    Busy.Paint(Canvas);
    First:=Hash;
    Busy.Ticks:=80;
    Clear;
    Busy.Paint(Canvas);
    Check((Hash=First) AND (First<>Blank),'Disabled activity indicator renders a static muted frame');
    Switch.Bounds:=GuiRect(10,10,100,40);
    Switch.Caption:='';
    SetStyleColor(Switch, scsBackgroundColor,GuiColor(0,0,0));
    SetStyleColor(Switch, scsCheckedBackgroundColor,GuiColor(0,0,0));
    SetStyleColor(Switch, scsTextColor,GuiColor(255,255,255));
    SetStyleFloat(Switch, sfsBorderWidth,0);
    UpdateStyleDrawables(Switch);
    CheckThumb(False);
    CheckThumb(True);
    Box.Bounds:=GuiRect(10,10,100,40);
    Box.Caption:='';
    SetStyleColor(Box, scsBackgroundColor,GuiColor(0,0,0));
    SetStyleColor(Box, scsCheckedBackgroundColor,GuiColor(0,0,0));
    SetStyleColor(Box, scsDisabledBackgroundColor,GuiColor(0,0,0));
    SetStyleFloat(Box, sfsBorderWidth,0);
    SetStyleColor(Box, scsTextColor,GuiColor(255,255,255));
    SetStyleColor(Box, scsDisabledTextColor,GuiColor(80,80,80));
    UpdateStyleDrawables(Box);
    Clear;
    Box.Paint(Canvas);
    Check(Hash=Blank,'Unchecked checkbox has no indicator mark');
    Box.State:=gcbChecked;
    Clear;
    Box.Paint(Canvas);
    First:=Hash;
    Box.State:=gcbGrayed;
    Clear;
    Box.Paint(Canvas);
    Second:=Hash;
    Check((First<>Blank) AND (Second<>Blank) AND (First<>Second),
      'Checked and mixed checkbox states render distinct visible marks');
    Box.Enabled:=False;
    Clear;
    Box.Paint(Canvas);
    Check((Hash<>Second) AND (Box.State=gcbGrayed),'Disabled mixed checkbox uses muted pixels without losing its state');
  finally
    Box.Free;
    Switch.Free;
    Busy.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestUnicodeEditing(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var Canvas: TGuiSDL3Canvas;
Edit: TGuiEdit;
Memo: TGuiMemo;
E: TGuiEvent;
  Accent,Emoji,S: String;
  R: TGuiRect;
  X,Width: TGuiFloat;
  I,Rows: Integer;
  procedure Key(Code: Cardinal; Shift: Boolean=False);
  begin
    Edit.PrepareTextLayout(Canvas);
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=Code;
    if Shift then E.Modifiers:=[gemShift];
    Edit.HandleEvent(E);
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Edit:=TGuiEdit.Create;
  Memo:=TGuiMemo.Create;
  try
    Canvas.FontRenderer:=AFont;
    Accent:=String(UTF8Encode(UnicodeString('a'+#$0301)));
    Emoji:=String(UTF8Encode(UnicodeString(#$D83D#$DC69#$200D#$D83D#$DCBB)));
    S:='A'+Accent+Emoji+'Z';
    Edit.Text:=S;
    Edit.Bounds:=GuiRect(10,20,350,40);
    SetStyleTextOffset(Edit,GuiPoint(2,1));
    Edit.TextOffset:=GuiPoint(1,0);
    Edit.CaretIndex:=0;
    Key($4000004F);
    Key($4000004F);
    Check(Edit.CaretIndex=1+Length(Accent),'SDL edit advances over a complete combining grapheme');
    Key($4000004F);
    Check(Edit.CaretIndex=Length(S)-1,'SDL edit advances over a complete joined emoji');
    Key(8);
    Check(Edit.Text='A'+Accent+'Z','SDL edit deletes the whole joined emoji');
    Edit.Undo;
    Check(Edit.Text=S,'Unicode deletion undo restores original native String');
    for I:=0 to 1 do
    begin
      if I=0 then Edit.SetSelection(1,Length(S)-1) else Edit.SetSelection(Length(S)-1,1);
      Key($4000004F);
      Check((Edit.CaretIndex=Length(S)-1) AND NOT Edit.HasSelection,
        'Right arrow collapses either selection direction to its end');
      if I=0 then Edit.SetSelection(1,Length(S)-1) else Edit.SetSelection(Length(S)-1,1);
      Key($40000050);
      Check((Edit.CaretIndex=1) AND NOT Edit.HasSelection,
        'Left arrow collapses either selection direction to its start');
    end;
    Edit.CaretIndex:=1+Length(Accent);
    Width:=Canvas.MeasureText(S).Width;
    for I:=0 to 2 do
    begin
      Edit.TextHorizontalAlign:=TGuiHorizontalTextAlign(I);
      R:=Edit.TextInputRect(Canvas);
      X:=0;
      if I=1 then X:=Max(0,(334-Width)/2);
      if I=2 then X:=Max(0,334-Width);
      Check(Abs(R.Left-(18+3+X+Canvas.MeasureText('A'+Accent).Width))<0.01,
        'Unicode caret shares left/center/right text alignment and style offsets');
    end;
    Edit.TextHorizontalAlign:=ghtaLeft;
    Edit.PasswordChar:='*';
    Edit.CaretIndex:=Length(S);
    R:=Edit.TextInputRect(Canvas);
    Check(Abs(R.Left-(18+3+Canvas.MeasureText('****').Width))<0.01,
      'Password caret uses one mask character per grapheme');
    Edit.PasswordChar:=#0;
    Edit.Text:='A'+#13#10+String(UTF8Encode(UnicodeString(#$0085#$2028#$2029)))+'B';
    Check(Edit.Text='AB','Single-line normalization needs no direction-analysis dependency');
    Edit.Text:='AZ';
    Edit.SetSelection(1,1);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextEditing;
    E.Text:=UTF8String(Emoji+'x');
    E.HasCompositionRange:=True;
    E.CompositionStart:=3;
    E.CompositionLength:=1;
    Edit.HandleEvent(E);
    Check((Edit.CompositionCursor=Length(Emoji)) AND (Edit.CompositionSelectionLength=1),
      'SDL composition scalar ranges still map to native Unicode offsets');
    Key(27);
    Check(Edit.CompositionText='','Escape still cancels Unicode composition');
    { A joined emoji can be one glyph or several missing-glyph boxes. Fit
      one actual word plus padding so the wrap assertion is font independent. }
    Memo.Bounds:=GuiRect(10,20,Ceil(Canvas.MeasureText(S).Width) + Memo.Padding.Left + Memo.Padding.Right + 2,80);
    Memo.WordWrap:=True;
    Memo.Text:=S+' '+S+#10+Accent;
    Memo.PrepareTextLayout(Canvas);
    Rows:=Memo.VisualLineCount;
    Check(Rows>2,'Ordinary Unicode memo wraps into visual rows');
    Memo.SelectAll;
    Check(Memo.SelectedText=S+' '+S+#10+Accent,'Wrapped memo selection preserves source text');
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=127;
    Memo.HandleEvent(E);
    Memo.Undo;
    Memo.PrepareTextLayout(Canvas);
    Check((Memo.Text=S+' '+S+#10+Accent) AND (Memo.VisualLineCount=Rows),
      'Ordinary Unicode memo undo restores text and wrapped rows');
  finally
    Memo.Free;
    Edit.Free;
    Canvas.Free;
  end;
end;

procedure TestCompositionReplacement(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var Canvas: TGuiSDL3Canvas;
Edit: TGuiEdit;
E: TGuiEvent;
  SavedX,SavedY: Single;
  PreviewHash,ExpectedHash: UInt64;
  InputRect: TGuiRect;
  I: Integer;
  SelectedUnicode: String;
  ExpectedX: TGuiFloat;
  procedure Compose;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekTextEditing;
    E.Text:='xy';
    E.HasCompositionRange:=True;
    E.CompositionStart:=1;
    E.CompositionLength:=0;
    Edit.HandleEvent(E);
  end;
  function RenderTextHash: UInt64;
  var Surface: PSDL_Surface;
  X,Y: Integer;
  R,G,B,A: Byte;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Edit.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    if NOT Assigned(Surface) then raise Exception.Create('Read composition preview pixels');
    try
      Result:=0;
      { Text band only: exclude the composition underline at the bottom. }
      for Y:=25 to 51 do for X:=18 to 351 do
      begin
        if NOT SDL_ReadSurfacePixel(Surface,X,Y,@R,@G,@B,@A) then raise Exception.Create('Read preview pixel');
        Result:=((Result SHL 5) OR (Result SHR 59)) XOR UInt64(R+G*256+B*65536);
      end;
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Edit:=TGuiEdit.Create;
  try
    Canvas.FontRenderer:=AFont;
    Edit.Bounds:=GuiRect(10,20,350,40);
    Edit.TextOffset:=GuiPoint(0,0);
    SetStyleTextOffset(Edit,GuiPoint(0,0));
    ExpectedX:=Canvas.MeasureText('Ax').Width;
    Edit.Text:='AxyZ';
    ExpectedHash:=RenderTextHash;
    for I:=0 to 1 do
    begin
      Edit.Text:='AoriginalZ';
      if I=0 then Edit.SetSelection(1,9) else Edit.SetSelection(9,1);
      Compose;
      InputRect:=Edit.TextInputRect(Canvas);
      PreviewHash:=RenderTextHash;
      Check((Edit.Text='AoriginalZ') AND (Edit.SelectedText='original'),
        'Composition preview preserves committed source and original selection');
      Check(Abs(InputRect.Left-(18+ExpectedX))<0.01,
        'Composition caret is relative to replacement start for either selection direction');
      Check(PreviewHash=ExpectedHash,'Composition preview pixels match replacement text, not insertion beside selection');
      E:=Default(TGuiEvent);
      E.Kind:=gekKeyDown;
      E.KeyCode:=27;
      Edit.HandleEvent(E);
      Check((Edit.Text='AoriginalZ') AND (Edit.SelectedText='original') AND (Edit.CompositionText=''),
        'Cancelling replacement preview preserves source and selection');
      Compose;
      E:=Default(TGuiEvent);
      E.Kind:=gekTextInput;
      E.Text:='xy';
      Edit.HandleEvent(E);
      Check((Edit.Text='AxyZ') AND NOT Edit.HasSelection,'Composition commit replaces selection exactly once');
      Edit.Undo;
      Check((Edit.Text='AoriginalZ') AND (Edit.SelectedText='original'),
        'One undo restores selected source without a preview history entry');
    end;
    SelectedUnicode:=String(UTF8Encode(UnicodeString(WideChar($00E4))+WideChar($00E9)));
    Edit.Text:='A'+SelectedUnicode+'Z';
    Edit.SetSelection(1,1+Length(SelectedUnicode));
    Compose;
    PreviewHash:=RenderTextHash;
    Check((PreviewHash=ExpectedHash) AND (Edit.SelectedText=SelectedUnicode),
      'Replacement preview removes selected Unicode text using native String offsets');
  finally
    Edit.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestMemoComposition(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var Canvas: TGuiSDL3Canvas;
Memo,Reference: TGuiMemo;
E: TGuiEvent;
  SavedX,SavedY: Single;
  Original,Composition,Preview: String;
  D: TGuiDecodedText;
  BeforeRect,AfterRect: TGuiRect;
  OriginalRows,OriginalCaret,I: Integer;
  function TextHash(Control: TGuiMemo): UInt64;
  var Surface: PSDL_Surface;
  X,Y: Integer;
  R,G,B,A: Byte;
  begin
    SDL_SetRenderDrawColor(ARenderer,0,0,0,255);
    SDL_RenderClear(ARenderer);
    Control.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer,nil);
    if NOT Assigned(Surface) then raise Exception.Create('Read memo composition pixels');
    try
      Result:=0;
      for Y:=26 to 73 do if ((Y-26) MOD 24>=3) AND ((Y-26) MOD 24<=20) then
        for X:=16 to 100 do
        begin
          if NOT SDL_ReadSurfacePixel(Surface,X,Y,@R,@G,@B,@A) then raise Exception.Create('Read memo preview band');
          Result:=((Result SHL 5) OR (Result SHR 59)) XOR UInt64(R+G*256+B*65536);
        end;
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
  procedure Compose(AStart: Integer);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekTextEditing;
    E.Text:=UTF8String(Composition);
    E.HasCompositionRange:=True;
    E.CompositionStart:=AStart;
    E.CompositionLength:=1;
    Memo.HandleEvent(E);
    Memo.PrepareTextLayout(Canvas);
  end;
begin
  SDL_GetRenderScale(ARenderer,@SavedX,@SavedY);
  SDL_SetRenderScale(ARenderer,1,1);
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Memo:=TGuiMemo.Create;
  Reference:=TGuiMemo.Create;
  try
    Canvas.FontRenderer:=AFont;
    Memo.Bounds:=GuiRect(10,20,110,60);
    Reference.Bounds:=Memo.Bounds;
    Memo.WordWrap:=True;
    Reference.WordWrap:=True;
    SetStyleTextOffset(Memo,GuiPoint(0,0));
    SetStyleTextOffset(Reference,GuiPoint(0,0));
    Original:='AoriginalZ'+#10+'tail';
    Composition:='xy '+String(UTF8Encode(UnicodeString(WideChar($00FC))+WideChar($00DF)))+
      ' 123 abcdefghijklmnop 456';
    Preview:='A'+Composition+'Z'+#10+'tail';
    Memo.Text:=Original;
    Memo.SetSelection(1,9);
    Memo.PrepareTextLayout(Canvas);
    OriginalRows:=Memo.VisualLineCount;
    OriginalCaret:=Memo.CaretIndex;
    Reference.Text:=Preview;
    Reference.PrepareTextLayout(Canvas);
    Compose(0);
    BeforeRect:=Memo.TextInputRect(Canvas);
    Check((Memo.Text=Original) AND (Memo.SelectedText='original') AND
      (Memo.VisualLineCount=Reference.VisualLineCount) AND (Memo.VisualLineCount>OriginalRows),
      'Memo composition owns wrapped display rows without modifying committed selection');
    Check(TextHash(Memo)=TextHash(Reference),'Memo composition text pixels match independently committed replacement layout');
    D:=GuiDecodeText(Composition);
    Compose(Length(D.Scalars));
    AfterRect:=Memo.TextInputRect(Canvas);
    Check((Memo.ScrollY>0) AND (AfterRect.Top>=BeforeRect.Top) AND (AfterRect.Width=1),
      'Memo composition cursor scrolls through wrapped preview rows and updates input area');
    Reference.ScrollY:=Memo.ScrollY;
    Check(TextHash(Memo)=TextHash(Reference),'Scrolled composition preview retains text placement');
    for I:=0 to 2 do
    begin
      E:=Default(TGuiEvent);
      E.Kind:=gekKeyDown;
      case I of 0:E.KeyCode:=8;
      1:E.KeyCode:=13;
      2:E.KeyCode:=$40000050;
      end;
      Memo.HandleEvent(E);
      if (Memo.Text<>Original) OR (Memo.CaretIndex<>OriginalCaret) OR
        (Memo.CompositionText<>Composition) then raise Exception.Create('IME key mutated committed memo');
    end;
    Check(True,'Composition editing keys do not delete, move, or insert into committed memo');
    E.KeyCode:=27;
    Memo.HandleEvent(E);
    Memo.PrepareTextLayout(Canvas);
    BeforeRect:=Memo.TextInputRect(Canvas);
    Check((Memo.CompositionText='') AND (Memo.Text=Original) AND
      (Memo.SelectedText='original') AND (Memo.VisualLineCount=OriginalRows) AND (Memo.ScrollY=0),
      'Cancelling memo composition restores committed rows and caret viewport');
    Compose(0);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextInput;
    E.Text:=UTF8String(Composition);
    Memo.HandleEvent(E);
    Memo.PrepareTextLayout(Canvas);
    Check((Memo.Text=Preview) AND (Memo.CompositionText=''),'Memo composition commit replaces source selection once');
    Memo.Undo;
    Memo.PrepareTextLayout(Canvas);
    Check((Memo.Text=Original) AND (Memo.SelectedText='original') AND (Memo.VisualLineCount=OriginalRows),
      'Memo preview does not add undo entries or corrupt committed row cache');
  finally
    Reference.Free;
    Memo.Free;
    Canvas.Free;
    SDL_SetRenderScale(ARenderer,SavedX,SavedY);
  end;
end;

procedure TestCompositionLifecycle(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var Canvas: TGuiSDL3Canvas;
Context: TGuiContext;
Edit: TGuiEdit;
Other: TGuiButton;
  E: TGuiEvent;
  Revision,FocusRevision: UInt64;
  I: Integer;
  procedure Compose;
  begin
    Edit.ReadOnly:=False;
    Edit.Text:='original';
    Edit.SetSelection(0,8);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextEditing;
    E.Text:='preview';
    Edit.HandleEvent(E);
    Revision:=Edit.CompositionCancellationRevision;
  end;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Context:=TGuiContext.Create;
  try
    Canvas.FontRenderer:=AFont;
    Context.Resize(400,200);
    Edit:=TGuiEdit.Create;
    Edit.Bounds:=GuiRect(0,0,200,40);
    Context.Root.Add(Edit);
    Other:=TGuiButton.Create;
    Other.Bounds:=GuiRect(0,60,200,40);
    Context.Root.Add(Other);
    Context.SetFocus(Edit);
    for I:=0 to 5 do
    begin
      Compose;
      case I of
        0:Edit.ReadOnly:=True;
        1:Edit.CaretIndex:=2;
        2:Edit.SetSelection(1,3);
        3:Edit.Text:='replacement';
        4:
        begin
          E:=Default(TGuiEvent);
          E.Kind:=gekKeyDown;
          E.KeyCode:=27;
          Edit.HandleEvent(E);
        end;
        5:
        begin
          Edit.PrepareTextLayout(Canvas);
          E:=Default(TGuiEvent);
          E.Kind:=gekMouseDown;
          E.Button:=gmbLeft;
          E.Position:=GuiPoint(20,20);
          Edit.HandleEvent(E);
          end;
      end;
      Check((Edit.CompositionText='') AND (Edit.CompositionCancellationRevision=Revision+1),
        'Editor state/pointer/escape transition records composition cancellation');
      Edit.CancelComposition;
      Check(Edit.CompositionCancellationRevision=Revision+1,'Repeated composition cancellation is idempotent');
    end;
    Compose;
    FocusRevision:=Context.FocusRevision;
    Context.SetFocus(Other);
    Context.SetFocus(Edit);
    Check((Edit.CompositionText='') AND (Context.FocusRevision=FocusRevision+2),
      'Away-and-back focus changes remain observable before the next host frame');
    Compose;
    FocusRevision:=Context.FocusRevision;
    Edit.Parent.Remove(Edit);
    Check((Context.FocusedControl=nil) AND (Context.FocusRevision>FocusRevision) AND
      (Edit.CompositionText=''),'Detachment cancels focused composition without application callbacks');
    Context.Root.Add(Edit);
    Context.SetFocus(Edit);
    Compose;
    E:=Default(TGuiEvent);
    E.Kind:=gekTextInput;
    E.Text:='committed';
    Edit.HandleEvent(E);
    Check((Edit.Text='committed') AND (Edit.CompositionCancellationRevision=Revision),
      'Normal composition commit is not reported as cancellation');
  finally
    Context.Free;
    Canvas.Free;
  end;
end;

procedure TestControlEmoji(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer; AFace: PTTF_Font);
var
  Canvas: TGuiSDL3Canvas;
  Context: TGuiContext;
  Button: TGuiButton;
  List: TGuiListBox;
  Tabs: TGuiTabControl;
  Popup: TGuiPopupMenu;
  Dialog: TGuiDialog;
  Event: TGuiEvent;
  Surface: PSDL_Surface;
  Heart, TextHeart: String;
  White: TSDL_Color;
  Bytes: UTF8String;

  function HasRedInk(ALeft, ATop, AWidth, AHeight: Integer): Boolean;
  var
    X, Y: Integer;
    C: TGuiColor;
  begin
    for Y:=ATop to ATop + AHeight - 1 do
      for X:=ALeft to ALeft + AWidth - 1 do
      begin
        if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then raise Exception.Create('Cannot read emoji artwork');
        if (C.A > 100) AND (C.R > 140) AND (C.G < C.R DIV 2) AND (C.B < C.R DIV 2) then Exit(True);
      end;
    Result:=False;
  end;

  procedure CheckAdvance(const ASequence: UnicodeString; ABase: Cardinal; const AName: String);
  var
    S: String;
    W, H: Integer;
    Encoded: UTF8String;
    Expected: TGuiFloat;
  begin
    if NOT TTF_FontHasGlyph(AFace, ABase) then Exit;
    S:=String(UTF8Encode(ASequence));
    Encoded:=UTF8String(S);
    Check(TTF_GetStringSize(AFace, PAnsiChar(Encoded), Length(Encoded), @W, @H), 'Measure emoji sequence in reference face');
    Expected:=W;
    if NOT TTF_FontIsScalable(AFace) then Expected:=Round(W * AFont.Spec.PointSize / TTF_GetFontHeight(AFace));
    Check(AFont.MeasureText(S).Width = Expected, 'Shared renderer uses the emoji advance for ' + AName);
  end;

begin
  CheckAdvance(#$D83D#$DE00, $1F600, 'grinning face');
  if TTF_FontHasGlyph(AFace, $20E3) then CheckAdvance('1' + #$FE0F#$20E3, Ord('1'), 'keycap');
  if NOT TTF_FontHasGlyph(AFace, $2665) then Exit;
  CheckAdvance(#$2665#$FE0F, $2665, 'heart suit');
  Heart:=String(UTF8Encode(UnicodeString(#$2665#$FE0F)));
  TextHeart:=String(UTF8Encode(UnicodeString(#$2665#$FE0E)));
  Bytes:=UTF8String(Heart);
  FillChar(White, SizeOf(White), 255);
  Surface:=TTF_RenderText_Blended(AFace, PAnsiChar(Bytes), Length(Bytes), White);
  Check(Assigned(Surface), 'Render reference heart for control pixel checks');
  try
    if NOT HasRedInk(0, 0, Surface.w, Surface.h) then
    begin
      Writeln('SKIP: configured emoji face has no red heart artwork for colour pixel checks');
      Exit;
    end;
  finally
    SDL_DestroySurface(Surface);
  end;
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  Context:=TGuiContext.Create;
  try
    Canvas.FontRenderer:=AFont;
    Context.Resize(400, 200);
    Button:=TGuiButton.Create;
    Context.Root.Add(Button);
    Button.Bounds:=GuiRect(0, 0, 140, 36);
    Button.Caption:=Heart + ' Favourite';
    List:=TGuiListBox.Create;
    Context.Root.Add(List);
    List.Bounds:=GuiRect(0, 40, 140, 50);
    List.AddItem(Heart);
    Tabs:=TGuiTabControl.Create;
    Context.Root.Add(Tabs);
    Tabs.Bounds:=GuiRect(0, 94, 140, 36);
    Tabs.AutoSizeTabs:=True;
    Tabs.AddTab(Heart);
    Dialog:=TGuiDialog.Create;
    Context.Root.Add(Dialog);
    Dialog.Bounds:=GuiRect(155, 95, 260, 160);
    Dialog.Title:=Heart + ' Favourites';
    Button.Hint:=Heart + ' Add favourite';
    Context.TooltipDelay:=0;
    Event:=Default(TGuiEvent);
    Event.Kind:=gekMouseMove;
    Event.Position:=GuiPoint(125, 19);
    Context.ProcessEvent(Event);
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Context.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read tooltip pixels');
    try
      Check(HasRedInk(144, 43, 30, 25), 'Hover tooltip paints the emoji heart');
    finally
      SDL_DestroySurface(Surface);
    end;
    Context.TooltipsEnabled:=False;
    Popup:=TGuiPopupMenu.Create;
    Context.Root.Add(Popup);
    Popup.Menu.Add(Heart + ' &Favourite');
    Popup.PopupAt(GuiPoint(180, 0));
    SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
    SDL_RenderClear(ARenderer);
    Context.Paint(Canvas);
    Canvas.DrawText(TextHeart, GuiRect(0, 152, 100, 34), GuiColor(255, 255, 255));
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    Check(Assigned(Surface), 'Read emoji control pixels');
    try
      Check(HasRedInk(8, 4, 122, 28), 'Button caption paints the emoji heart');
      Check(HasRedInk(5, 43, 125, 40), 'List row paints the emoji heart');
      Check(HasRedInk(4, 97, 128, 28), 'Auto-sized tab paints the emoji heart');
      Check(HasRedInk(205, 5, 125, 24), 'Popup menu caption paints the emoji heart');
      Check(HasRedInk(162, 97, 122, 28), 'Dialog title paints the emoji heart');
      if TTF_FontHasGlyph(AFont.Font, $2665) then Check(NOT HasRedInk(0, 152, 100, 34), 'Text presentation retains the primary heart');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    Context.Free;
    Canvas.Free;
  end;
end;

procedure TestEmojiFallback(ARenderer: PSDL_Renderer; AFont, AMemoryFont: TGuiSDLTTFFontRenderer);
var
  Canvas: TGuiSDL3Canvas;
  Edit: TGuiEdit;
  Memo: TGuiMemo;
  Face, Primary: PTTF_Font;
  Path, Bytes: UTF8String;
  Emoji, Missing: String;
  W, H: Integer;
  SavedX, SavedY, Advance: Single;

  procedure CheckEditor(Editor: TGuiEdit; const Name: String);
  var
    Blank, Before, After: PSDL_Surface;
    X, Y, Changed: Integer;
    C, D: TGuiColor;
    StartX: TGuiFloat;

    function InkCenterY(ALeft, ARight: Integer): Single;
    var
      PX, PY, FirstRow, LastRow: Integer;
      Bg, Ink: TGuiColor;
    begin
      FirstRow:=36;
      LastRow:=-1;
      for PY:=0 to 35 do
        for PX:=ALeft to ARight - 1 do
        begin
          if NOT SDL_ReadSurfacePixel(Blank, PX, PY, @Bg.R, @Bg.G, @Bg.B, @Bg.A) OR
            NOT SDL_ReadSurfacePixel(After, PX, PY, @Ink.R, @Ink.G, @Ink.B, @Ink.A) then raise Exception.Create('Cannot measure editor ink');
          if Max(Abs(Integer(Bg.R) - Ink.R), Max(Abs(Integer(Bg.G) - Ink.G), Abs(Integer(Bg.B) - Ink.B))) > 12 then
          begin
            FirstRow:=Min(FirstRow, PY);
            LastRow:=Max(LastRow, PY);
            Break;
          end;
        end;
      Check(LastRow >= FirstRow, Name + ' has visible ink in the measured span');
      Result:=(FirstRow + LastRow) / 2;
    end;
  begin
    Editor.Bounds:=GuiRect(0, 0, 160, 36);
    Editor.Text:='';
    Editor.Paint(Canvas);
    Blank:=SDL_RenderReadPixels(ARenderer, nil);
    Editor.Text:=Missing + ' Sub Count';
    Editor.Paint(Canvas);
    Before:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Editor.Text:=Emoji + ' Sub Count';
      Editor.Paint(Canvas);
      After:=SDL_RenderReadPixels(ARenderer, nil);
      try
        Check(Assigned(Blank) AND Assigned(Before) AND Assigned(After), Name + ' pixel readback');
        Changed:=0;
        for Y:=4 to 31 do
          for X:=8 to 8 + Ceil(Advance) - 1 do
          begin
            if NOT SDL_ReadSurfacePixel(Before, X, Y, @C.R, @C.G, @C.B, @C.A) OR
              NOT SDL_ReadSurfacePixel(After, X, Y, @D.R, @D.G, @D.B, @D.A) then raise Exception.Create('Cannot compare emoji pixels');
            if (C.R <> D.R) OR (C.G <> D.G) OR (C.B <> D.B) then Inc(Changed);
          end;
        Check(Changed > 10, Name + ' paints the controller glyph in place of the missing-glyph box');
        Check(Abs(InkCenterY(8, 8 + Round(Advance)) - InkCenterY(8 + Round(Advance), 155)) <= 1,
          Name + ' vertically centers the controller within one pixel of Sub Count');
      finally
        SDL_DestroySurface(After);
      end;
    finally
      SDL_DestroySurface(Before);
      SDL_DestroySurface(Blank);
    end;
    Editor.CaretIndex:=0;
    StartX:=Editor.TextInputRect(Canvas).Left;
    Editor.SetSelection(0, Length(Emoji));
    Check((Editor.SelectedText = Emoji) AND (Abs(Editor.TextInputRect(Canvas).Left - StartX - Advance) <= 1),
      Name + ' selects one controller and places the caret at its rendered advance');
  end;

begin
  Path:=UTF8String(GuiDefaultEmojiFontFile);
  if Path = '' then
  begin
    Writeln('SKIP: controller glyph pixels require an installed emoji font or PASSDL3_GUI_EMOJI_FONT');
    Exit;
  end;
  Face:=TTF_OpenFont(PAnsiChar(Path), AFont.Spec.PointSize);
  try
    if Assigned(Face) then
    begin
      SDL_GetRenderScale(ARenderer, @SavedX, @SavedY);
      SDL_SetRenderScale(ARenderer, 1, 1);
      try
        TestControlEmoji(ARenderer, AFont, Face);
      finally
        SDL_SetRenderScale(ARenderer, SavedX, SavedY);
      end;
    end;
    if NOT Assigned(Face) OR NOT TTF_FontHasGlyph(Face, $1F3AE) then
    begin
      Writeln('SKIP: configured emoji font does not supply the controller glyph');
      Exit;
    end;
    Path:=UTF8String(AFont.Spec.FileName);
    Primary:=TTF_OpenFont(PAnsiChar(Path), AFont.Spec.PointSize);
    try
      Check(Assigned(Primary), 'Read primary font for emoji comparison');
      if TTF_FontHasGlyph(Primary, $1F3AE) then
      begin
        Writeln('SKIP: selected primary font already contains the controller glyph');
        Exit;
      end;
    finally
      TTF_CloseFont(Primary);
    end;
    Emoji:=String(UTF8Encode(UnicodeString(#$D83C#$DFAE)));
    Missing:=String(UTF8Encode(UnicodeString(#$DBFF#$DFFF)));
    Bytes:=UTF8String(Emoji);
    Check(TTF_GetStringSize(Face, PAnsiChar(Bytes), Length(Bytes), @W, @H), 'Measure controller from the emoji face');
    Advance:=W;
    if NOT TTF_FontIsScalable(Face) then Advance:=Round(W * AFont.Spec.PointSize / TTF_GetFontHeight(Face));
    Check((Abs(AFont.MeasureText(Emoji).Width - Advance) <= 1) AND
      (Abs(AMemoryFont.MeasureText(Emoji).Width - Advance) <= 1), 'File and memory fonts measure the resolved emoji at editor size');
    Canvas:=TGuiSDL3Canvas.Create(ARenderer);
    Edit:=TGuiEdit.Create;
    Memo:=TGuiMemo.Create;
    SDL_GetRenderScale(ARenderer, @SavedX, @SavedY);
    try
      SDL_SetRenderScale(ARenderer, 1, 1);
      Canvas.FontRenderer:=AFont;
      CheckEditor(Edit, 'Edit');
      Canvas.FontRenderer:=AMemoryFont;
      Memo.WordWrap:=True;
      CheckEditor(Memo, 'Memo');
    finally
      SDL_SetRenderScale(ARenderer, SavedX, SavedY);
      Memo.Free;
      Edit.Free;
      Canvas.Free;
    end;
  finally
    if Assigned(Face) then TTF_CloseFont(Face);
  end;
end;

{$IFDEF MSWINDOWS}
procedure TestTextFallback(AFont, AMemoryFont: TGuiSDLTTFFontRenderer);
  procedure CompareFace(const AFile, AText: String; AScalar: Cardinal);
  var
    Path, Bytes: UTF8String;
    Face: PTTF_Font;
    W, H: Integer;
  begin
    if TTF_FontHasGlyph(AFont.Font, AScalar) then Exit;
    Path:=UTF8String(GetEnvironmentVariable('WINDIR') + '\Fonts\' + AFile);
    Face:=TTF_OpenFont(PAnsiChar(Path), AFont.Spec.PointSize);
    if NOT Assigned(Face) then Exit;
    try
      if NOT TTF_FontHasGlyph(Face, AScalar) then Exit;
      Bytes:=UTF8String(AText);
      Check(TTF_GetStringSize(Face, PAnsiChar(Bytes), Length(Bytes), @W, @H), 'Measure fallback ' + AFile);
      Check((AFont.MeasureText(AText).Width = W) AND (AMemoryFont.MeasureText(AText).Width = W),
        'File and memory fonts measure the resolved text run from ' + AFile);
    finally
      TTF_CloseFont(Face);
    end;
  end;

begin
  CompareFace('seguisym.ttf', #$D835#$DDD4#$D835#$DDD5#$D835#$DDD6, $1D5D4);
  CompareFace('msyh.ttc', #$FF21#$FF22#$FF23#$65E5, $FF21);
end;
{$ENDIF}

procedure TestFontCache(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var
  Surface: PSDL_Surface;
  Second: PSDL_Renderer;
  Budget, OneEntry: Int64;
  I: Integer;
  Hits, Evictions, Uploads, Revision: UInt64;
  White, Faded: TGuiColor;
  Rejected: Boolean;

  procedure Draw(const AText: String; const AColor: TGuiColor);
  begin
    AFont.DrawText(ARenderer, AText, GuiRect(0, 0, 96, 26), AColor, ghtaLeft, gvtaCenter);
  end;

begin
  Budget:=AFont.CacheLimit;
  White:=GuiColor(255, 255, 255);
  Faded:=GuiColor(255, 255, 255, 100);
  AFont.ClearCache;
  Surface:=SDL_CreateSurface(120, 40, SDL_PIXELFORMAT_RGBA8888);
  Check(Assigned(Surface), 'Allocate secondary cache test surface');
  Second:=nil;
  try
    Second:=SDL_CreateSoftwareRenderer(Surface);
    Check(Assigned(Second), 'Create second renderer for cache isolation');
    Draw('Name', White);
    Draw('Name', Faded);
    AFont.DrawText(Second, 'Name', GuiRect(0, 0, 96, 26), White, ghtaLeft, gvtaCenter);
    Check(AFont.CacheCount = 3, 'Cache distinguishes colour, alpha and renderer');
    Hits:=AFont.CacheHits;
    AFont.DrawText(ARenderer, 'Name', GuiRect(8, 2, 100, 30), White, ghtaRight, gvtaTop);
    Check(AFont.CacheHits = Hits + 1, 'Display alignment and origin do not affect a cached glyph run');

    AFont.ClearCache;
    for I:=0 to 255 do Draw('ID' + IntToStr(100 + I), White);
    Hits:=AFont.CacheHits;
    Uploads:=AFont.TextureUploads;
    for I:=0 to 255 do Draw('ID' + IntToStr(100 + I), White);
    Check((AFont.CacheCount = 256) AND (AFont.CacheHits = Hits + 256) AND (AFont.TextureUploads = Uploads),
      'A second pass over 256 distinct captions requires no uploads');
    for I:=0 to 900 do Draw('New' + IntToStr(I), White);
    Check((AFont.CacheCount <= 512) AND (AFont.CacheBytes <= Budget) AND (AFont.PeakCacheBytes <= Budget),
      'Streaming captions respect the entry and byte limits');

    AFont.ClearCache;
    Draw('ABC', White);
    OneEntry:=AFont.CacheBytes;
    AFont.CacheLimit:=OneEntry * 2;
    Draw('ABC', Faded);
    Draw('ABC', White);
    Hits:=AFont.CacheHits;
    Evictions:=AFont.CacheEvictions;
    Draw('ABC', GuiColor(255, 0, 0));
    Draw('ABC', White);
    Draw('ABC', Faded);
    Check((AFont.CacheHits = Hits + 1) AND (AFont.CacheEvictions = Evictions + 2) AND (AFont.CacheCount = 2),
      'Recently used textures survive eviction ahead of older entries');
    AFont.CacheLimit:=OneEntry - 1;
    Uploads:=AFont.TextureUploads;
    Draw('ABC', White);
    Draw('ABC', White);
    Check((AFont.CacheBytes = 0) AND (AFont.CacheCount = 0) AND (AFont.TextureUploads = Uploads + 2),
      'Lowering the limit evicts immediately and larger draws stay transient');
    AFont.CacheLimit:=0;
    Draw('I', White);
    Check(AFont.CacheCount = 0, 'Zero budget disables retention');
    Rejected:=False;
    try
      AFont.CacheLimit:=-1;
    except
      on E: EArgumentOutOfRangeException do Rejected:=True;
    end;
    Check(Rejected AND (AFont.CacheLimit = 0), 'Negative cache budget is rejected without side effects');
    AFont.CacheLimit:=Budget;
    Draw(StringOfChar('W', 600), White);
    Check(AFont.CacheCount = 0, 'Oversized surface bypasses retention');
    Draw('OK', White);
    Revision:=AFont.MetricsRevision;
    AFont.ClearCache;
    Check((AFont.MetricsRevision > Revision) AND (AFont.CacheBytes = 0) AND (AFont.CacheCount = 0),
      'Clearing releases cache resources and invalidates metrics');
  finally
    AFont.ClearCache;
    AFont.CacheLimit:=Budget;
    if Assigned(Second) then SDL_DestroyRenderer(Second);
    SDL_DestroySurface(Surface);
  end;
end;

procedure TestFrameStats(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var
  Host: TGuiSDL3Host;
  Stats: TGuiFrameStats;
  Target: PSDL_Texture;
  Caption: TGuiLabel;
  Panel: TGuiPanel;
  Reference, Frame: PSDL_Surface;
  Color, Pixel: TGuiColor;
  Peak: UInt64;
begin
  Host:=TGuiSDL3Host.Create(ARenderer);
  Target:=nil;
  try
    Host.FontRenderer:=AFont;
    Host.Resize(180, 90);
    Stats:=Host.FrameStats;
    Check(NOT Host.Profiling AND (Stats.TimeNS[grpFrame] = 0), 'Profiling defaults off');
    Host.Profiling:=True;
    Caption:=TGuiLabel.Create;
    Host.Context.Root.Add(Caption);
    Caption.Bounds:=GuiRect(90, 8, 80, 30);
    Caption.Caption:='Profile';
    Host.RenderRegion(GuiRect(0, 0, 10, 10));
    Check((Stats.CacheMisses = 1) AND (Stats.Uploads = 1) AND (Stats.TextTextures = 1) AND
      (Stats.ControlCount = 6) AND (Stats.LayoutPasses > 0) AND (Stats.TextureBytes > 0) AND
      (Stats.PeakBytes >= Stats.TextureBytes) AND (Stats.TimeNS[grpFrame] > 0) AND NOT Assigned(Host.Canvas.FrameStats),
      'Backbuffer falls back to full rendering and records cold text, layout and resource costs');
    Peak:=Stats.PeakBytes;
    Host.Render;
    Check((Stats.CacheHits = 1) AND (Stats.Uploads = 0) AND (Stats.LayoutPasses = 0) AND
      (Stats.PeakBytes = Peak) AND (Stats.Batches > 0), 'Warm frames reset counters and preserve peak usage');
    Target:=SDL_CreateTexture(ARenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 180, 90);
    Check(Assigned(Target) AND SDL_SetRenderTarget(ARenderer, Target), 'Create persistent damage target');
    SDL_SetRenderDrawColor(ARenderer, 128, 12, 14, 255);
    SDL_RenderClear(ARenderer);
    Caption.Caption:='Outside';
    Panel:=TGuiPanel.Create;
    Host.Context.Root.Add(Panel);
    Panel.Bounds:=GuiRect(8, 10, 32, 30);
    Panel.BackgroundColor:=GuiColor(14, 210, 30);
    Host.RenderRegion(GuiRect(0, 0, 64, 64));
    Check((Stats.CacheHits = 0) AND (Stats.CacheMisses = 0) AND (Stats.Uploads = 0) AND
      NOT SDL_RenderClipEnabled(ARenderer), 'Damage clip avoids invisible rasterization and restores renderer state');
    Frame:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check(Assigned(Frame) AND SDL_ReadSurfacePixel(Frame, 20, 20, @Pixel.R, @Pixel.G, @Pixel.B, @Pixel.A) AND (Pixel.G = 210)
        AND SDL_ReadSurfacePixel(Frame, 110, 20, @Pixel.R, @Pixel.G, @Pixel.B, @Pixel.A) AND (Pixel.R = 128),
        'Partial update leaves application pixels outside its region intact');
    finally
      SDL_DestroySurface(Frame);
    end;
    Host.Render;
    Panel.Bounds:=GuiRect(78, 4, 56, 38);
    Host.RenderRegion(GuiRect(0, 0, 150, 64));
    Frame:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Host.Render;
      Reference:=SDL_RenderReadPixels(ARenderer, nil);
      try
        Check(Assigned(Frame) AND Assigned(Reference) AND CompareMem(Frame.pixels, Reference.pixels, Frame.pitch * Frame.h),
          'Moved, resized and overlapping controls match full redraw');
      finally
        SDL_DestroySurface(Reference);
      end;
    finally
      SDL_DestroySurface(Frame);
    end;
    Panel.Visible:=False;
    Host.RenderRegion(GuiRect(78, 4, 56, 38));
    Check((Stats.CacheHits = 1) AND (Stats.LayoutPasses > 0), 'Hiding repaints the exposed text');
    AFont.ClearCache;
    Caption.Free;
    Host.Render;
    Check((Stats.TextTextures = 0) AND (Stats.TextureBytes = 0) AND (Stats.ControlCount = 6),
      'Clearing the cache and removing controls release monitored resources');

    Host.Profiling:=False;
    Stats.Reset;
    Host.Canvas.FrameStats:=Stats;
    Color:=GuiColor(100, 30, 200, 125);
    SDL_SetRenderDrawColor(ARenderer, 14, 45, 80, 255);
    SDL_RenderClear(ARenderer);
    Host.Canvas.PushClipRect(GuiRect(12, 10, 28, 29));
    Host.Canvas.DrawBorder(GuiRect(10, 10, 30, 30), 4, Color);
    Check((Stats.Primitives = 4) AND (Stats.Batches = 1), 'Four border edges use one submission');
    Host.Canvas.FrameStats:=nil;
    Frame:=SDL_RenderReadPixels(ARenderer, nil);
    try
      SDL_SetRenderDrawColor(ARenderer, 14, 45, 80, 255);
      SDL_RenderClear(ARenderer);
      Host.Canvas.FillRect(GuiRect(10, 10, 30, 4), Color);
      Host.Canvas.FillRect(GuiRect(10, 36, 30, 4), Color);
      Host.Canvas.FillRect(GuiRect(10, 10, 4, 30), Color);
      Host.Canvas.FillRect(GuiRect(36, 10, 4, 30), Color);
      Reference:=SDL_RenderReadPixels(ARenderer, nil);
      try
        Check(Assigned(Frame) AND Assigned(Reference) AND CompareMem(Frame.pixels, Reference.pixels, Frame.pitch * Frame.h),
          'Batched translucent clipped border matches individual draws including corners');
      finally
        SDL_DestroySurface(Reference);
      end;
    finally
      SDL_DestroySurface(Frame);
      Host.Canvas.PopClipRect;
    end;
  finally
    SDL_SetRenderTarget(ARenderer, nil);
    if Assigned(Target) then SDL_DestroyTexture(Target);
    Host.Free;
    AFont.ClearCache;
  end;
end;

procedure TestTextPlacement(ARenderer: PSDL_Renderer; AFont: TGuiSDLTTFFontRenderer);
var
  P1, P2: TGuiPoint;
  Size: TGuiSize;
  Surface: PSDL_Surface;
  C: TGuiColor;
  X, Y, MinY, MaxY: Integer;
begin
  Size:=GuiSize(17, AFont.MeasureLineHeight);
  P1:=AFont.TextOrigin(Size, GuiRect(10, 10, 80, 34), ghtaCenter, gvtaCenter);
  P2:=AFont.TextOrigin(Size, GuiRect(11, 11, 80, 34), ghtaCenter, gvtaCenter);
  Check((P2.X - P1.X = 1) AND (P2.Y - P1.Y = 1), 'Centered text translates exactly one pixel at odd widths');
  P2:=AFont.TextOrigin(AFont.MeasureText('gyp'), GuiRect(10, 10, 80, 34), ghtaCenter, gvtaCenter);
  Check(P2.Y = P1.Y, 'Descenders do not change the shared text baseline');
  SDL_SetRenderScale(ARenderer, 1, 1);
  SDL_SetRenderDrawColor(ARenderer, 0, 0, 0, 255);
  SDL_RenderClear(ARenderer);
  AFont.DrawText(ARenderer, 'H', GuiRect(10, 10, 80, 34), GuiColor(255, 255, 255), ghtaCenter, gvtaCenter);
  Surface:=SDL_RenderReadPixels(ARenderer, nil);
  Check(Assigned(Surface), 'Read text alignment pixels');
  try
    MinY:=44;
    MaxY:=-1;
    for Y:=10 to 43 do
      for X:=10 to 89 do
      begin
        if NOT SDL_ReadSurfacePixel(Surface, X, Y, @C.R, @C.G, @C.B, @C.A) then
          raise Exception.Create('Cannot read text pixel');
        if C.R > 32 then
        begin
          if Y < MinY then MinY:=Y;
          if Y > MaxY then MaxY:=Y;
        end;
      end;
    Check((MaxY >= MinY) AND (Abs((MinY - 10) - (43 - MaxY)) <= 1), 'Rendered cap-height ink is vertically centered within one pixel');
  finally
    SDL_DestroySurface(Surface);
  end;
  SDL_SetRenderScale(ARenderer, 2, 2);
end;

procedure TestTextureSnapshot(ARenderer: PSDL_Renderer);
var
  Canvas: TGuiSDL3Canvas;
  V: TGuiTextureViewer;
  Texture: PSDL_Texture;
  Surface: PSDL_Surface;
  R, G, B, A: Byte;
  Mode: TSDL_BlendMode;
begin
  Canvas:=TGuiSDL3Canvas.Create(ARenderer);
  V:=TGuiTextureViewer.Create;
  Texture:=SDL_CreateTexture(ARenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 2, 1);
  try
    Check(Assigned(Texture) AND SDL_SetRenderTarget(ARenderer, Texture), 'Viewer source target');
    SDL_SetRenderDrawColor(ARenderer, 21, 65, 231, 82);
    SDL_RenderClear(ARenderer);
    SDL_SetTextureBlendMode(Texture, SDL_BLENDMODE_BLEND);
    SDL_SetTextureColorMod(Texture, 42, 60, 84);
    SDL_SetTextureAlphaMod(Texture, 65);
    Check(V.LoadTexture(Canvas, Texture) AND (V.Pixels[1, 0].R = 21) AND (V.Pixels[1, 0].B = 231) AND
      (V.Pixels[1, 0].A = 82), 'Viewer captures unmodulated RGBA');
    Check((SDL_GetRenderTarget(ARenderer) = Texture) AND SDL_GetTextureColorMod(Texture, @R, @G, @B) AND
      SDL_GetTextureAlphaMod(Texture, @A) AND SDL_GetTextureBlendMode(Texture, @Mode) AND
      (R = 42) AND (G = 60) AND (B = 84) AND (A = 65) AND (Mode = SDL_BLENDMODE_BLEND), 'Viewer restores SDL target and modulation');
    SDL_SetRenderTarget(ARenderer, nil);
    SDL_DestroyTexture(Texture);
    Texture:=nil;
    V.Bounds:=GuiRect(0, 0, 202, 130);
    V.Channel:=gtcAlpha;
    V.ShowGrid:=False;
    V.Paint(Canvas);
    FreeAndNil(Canvas);
    Canvas:=TGuiSDL3Canvas.Create(ARenderer);
    V.Paint(Canvas);
    Surface:=SDL_RenderReadPixels(ARenderer, nil);
    try
      Check(Assigned(Surface) AND SDL_ReadSurfacePixel(Surface, 50, 50, @R, @G, @B, @A) AND
        (R = 82) AND (G = 82) AND (B = 82) AND (A = 255), 'Viewer reuploads alpha after canvas disposal');
    finally
      SDL_DestroySurface(Surface);
    end;
  finally
    SDL_SetRenderTarget(ARenderer, nil);
    if Assigned(Texture) then SDL_DestroyTexture(Texture);
    V.Free;
    Canvas.Free;
  end;
end;

procedure Run;
var
  Window: PSDL_Window;
  Renderer: PSDL_Renderer;
  Host: TGuiSDL3Host;
  Font, BadFont, MemoryFont: TGuiSDLTTFFontRenderer;
  CacheHitsBefore: UInt64;
  FontBytes: Pointer;
  FontByteCount: NativeUInt;
  FontFileUtf8: UTF8String;
  InvalidFontData: array[0..7] of Byte;
  Fonts: TGuiSDLTTFFontCollection;
  Button: TGuiButton;
  Edit: TGuiEdit;
  Spin: TGuiSpinEdit;
  Event: TSDL_Event;
  TranslatedEvent: TGuiEvent;
  Viewport: TSDL_Rect;
  NativeInputArea: TSDL_Rect;
  NativeCursor: Integer;
  GuiInputArea: TGuiRect;
  InputX,InputY: Single;
  Desc: TSDL_VirtualJoystickDesc;
  GamepadID: TSDL_JoystickID;
  Size1, Size2: TGuiSize;
  MetricsKey: String;
  Failed: Boolean;
  I: Integer;
begin
  Check(SDL_Init(SDL_INIT_VIDEO OR SDL_INIT_GAMEPAD), 'SDL initialization');
  Window:=nil;
  Renderer:=nil;
  Host:=nil;
  Font:=nil;
  MemoryFont:=nil;
  FontBytes:=nil;
  Fonts:=nil;
  try
    Window:=SDL_CreateWindow('GUI tests', 400, 200, SDL_WINDOW_HIDDEN);
    Check(Assigned(Window), 'Hidden test window');
    Renderer:=SDL_CreateRenderer(Window, 'software');
    Check(Assigned(Renderer), 'Software renderer');
    TestTextureSnapshot(Renderer);
    TestColorPicker(Renderer);
    TestStylePixels(Renderer);
    TestStudioPixels(Renderer);
    TestChatTailPixels(Renderer);
    TestReorderConnectorPixels(Renderer);
    TestPrecisionControlPixels(Renderer);
    TestVUMeterPixels(Renderer);
    TestTimelinePixels(Renderer);
    TestDesignerPixels(Renderer);
    TestLEDMatrixPixels(Renderer);
    TestSegmentDisplayPixels(Renderer);
    TestPolygonAntialiasing(Renderer);
    TestVectorAnimationPixels(Renderer);
    TestActivityAndSwitchPixels(Renderer);
    TestPageIndicatorPixels(Renderer);
    TestOptionButtonBounds(Renderer);
    TestMarqueePixels(Renderer);
    TestDeterminateProgressPixels(Renderer);
    TestExpanderPixels(Renderer);
    TestSegmentedButtonPixels(Renderer);
    TestSpeedButtonPixels(Renderer);
    TestToolbarPixels(Renderer);
    TestTabButtonPixels(Renderer);
    TestRadioPixels(Renderer);
    TestRadioGroupPixels(Renderer);
    TestCheckListPixels(Renderer);
    TestSwitchListPixels(Renderer);
    TestDelayPixels(Renderer);
    TestRangePixels(Renderer);
    TestWheelPixels(Renderer);
    TestSpinPixels(Renderer);
    TestComboStatePixels(Renderer);
    TestTabFoundationPixels(Renderer);
    TestNarrowTabPixels(Renderer);
    TestButtonPressPixels(Renderer);
    TestSliderPreviewPixels(Renderer);
    TestSliderBoundsPixels(Renderer);
    TestRangeBoundsPixels(Renderer);
    TestSpinBoundsPixels(Renderer);
    TestComboBoundsPixels(Renderer);
    TestRoundButtonPixels(Renderer);
    TestKnobPixels(Renderer);
    SDL_SetRenderScale(Renderer, 2, 2);
    Host:=TGuiSDL3Host.Create(Renderer);
    SDL_GetRenderViewport(Renderer, @Viewport);
    Writeln('Viewport ', Viewport.w, 'x', Viewport.h, '; GUI ', Host.Context.Root.Bounds.Width:0:0, 'x', Host.Context.Root.Bounds.Height:0:0);
    Check(Host.Context.Root.Bounds.Width = 200, 'Host size accounts for render scale');
    Button:=TGuiButton.Create;
    Button.Bounds:=GuiRect(50, 10, 40, 30);
    Host.Context.Root.Add(Button);
    FillChar(Event, SizeOf(Event), 0);
    Event.type_:=SDL_EVENT_MOUSE_MOTION;
    Event.motion.windowID:=SDL_GetWindowID(Window);
    Event.motion.x:=120;
    Event.motion.y:=40;
    Host.ProcessEvent(Event);
    Check(Host.Context.HoveredControl = Button, 'Mouse input converts to renderer coordinates');
    TestDesktopPalette(Host, Window);
    TestDesktopDialog(Host, Window);
    TestDesktopPrompts(Host);
    TestDockingDesktop(Host, Window);
    TestFileDrops(Host, Window);
    TestTouchHost(Host,Window,Button);
    Event.motion.windowID:=SDL_GetWindowID(Window) + 1;
    Event.motion.x:=0;
    Host.ProcessEvent(Event);
    Check(Host.Context.HoveredControl = Button, 'Events from another window are ignored');
    FillChar(Desc, SizeOf(Desc), 0);
    Desc.version:=SizeOf(Desc);
    Desc.type_:=Ord(SDL_JOYSTICK_TYPE_GAMEPAD);
    Desc.naxes:=2;
    Desc.nbuttons:=15;
    Desc.axis_mask:=3;
    Desc.button_mask:=$7FFF;
    Desc.name:='GUI virtual controller';
    GamepadID:=SDL_AttachVirtualJoystick(@Desc);
    Check(GamepadID <> 0, 'Virtual gamepad attachment');
    try
      FillChar(Event, SizeOf(Event), 0);
      Event.type_:=SDL_EVENT_GAMEPAD_ADDED;
      Event.gdevice.which:=GamepadID;
      Host.ProcessEvent(Event);
      Check(Assigned(SDL_GetGamepadFromID(GamepadID)), 'Host opens added gamepads');
      Event.type_:=SDL_EVENT_GAMEPAD_REMOVED;
      Host.ProcessEvent(Event);
      Check(NOT Assigned(SDL_GetGamepadFromID(GamepadID)), 'Host closes removed gamepads');
    finally
      SDL_DetachVirtualJoystick(GamepadID);
    end;
    Font:=TGuiSDLTTFFontRenderer.Create(GuiDefaultFontFile, 16);
    FontFileUtf8:=UTF8String(GuiDefaultFontFile);
    FontBytes:=SDL_LoadFile(PAnsiChar(FontFileUtf8),@FontByteCount);
    Check(Assigned(FontBytes) AND (FontByteCount>0),'Load font bytes for memory constructor');
    MemoryFont:=TGuiSDLTTFFontRenderer.CreateFromMemory(FontBytes,FontByteCount,16);
    SDL_free(FontBytes);
    FontBytes:=nil;
    Check(MemoryFont.MeasureText('embedded').Width>0,'Copied memory font survives source release');
    TestEmojiFallback(Renderer, Font, MemoryFont);
    {$IFDEF MSWINDOWS}TestTextFallback(Font, MemoryFont);{$ENDIF}
    MemoryFont.Free;
    MemoryFont:=nil;
    FillChar(InvalidFontData,SizeOf(InvalidFontData),0);
    Failed:=False;
    try
      BadFont:=TGuiSDLTTFFontRenderer.CreateFromMemory(@InvalidFontData[0],SizeOf(InvalidFontData),16);
      BadFont.Free;
    except
      on E: Exception do Failed:=True;
    end;
    Check(Failed,'Invalid memory font fails without hiding live font');
    TestFontCache(Renderer, Font);
    TestFrameStats(Renderer, Font);
    TestTextPlacement(Renderer, Font);
    Failed:=False;
    try
      BadFont:=TGuiSDLTTFFontRenderer.Create('missing-test-font.ttf', 16);
      BadFont.Free;
    except
      on E: Exception do Failed:=True;
    end;
    Check(Failed AND (TTF_WasInit > 0) AND (Font.MeasureText('alive').Width > 0), 'Failed font construction preserves live fonts');
    Host.FontRenderer:=Font;
    CacheHitsBefore:=Font.CacheHits;
    for I:=1 to 3 do
      Font.DrawText(Renderer, 'cache test', GuiRect(0, 0, 100, 30), GuiColor(255, 255, 255), ghtaLeft, gvtaCenter);
    Check(SDL_RenderPresent(Renderer), 'Repeated cached text renders');
    Check(Font.CacheHits = CacheHitsBefore + 2, 'Unchanged text reuses cached rasterization and texture');
    TestUnicodeEditing(Renderer,Font);
    TestCompositionReplacement(Renderer,Font);
    TestMemoComposition(Renderer,Font);
    TestCompositionLifecycle(Renderer,Font);
    Font.ClearCache;
    Fonts:=TGuiSDLTTFFontCollection.Create;
    Fonts.AddFont(GuiFontSpec('small', GuiDefaultFontFile, 10));
    Fonts.AddFont(GuiFontSpec('large', GuiDefaultFontFile, 24));
    Host.Canvas.Fonts:=Fonts;
    Host.Canvas.FontName:='small';
    Size1:=Host.Canvas.MeasureText('Font roles');
    Host.Canvas.FontName:='large';
    Size2:=Host.Canvas.MeasureText('Font roles');
    Check(Size2.Width > Size1.Width, 'Named fonts affect text measurement');
    Host.Canvas.FontName:='';
    Fonts.DefaultFont:=Fonts.FindFont('small');
    MetricsKey:=Host.Canvas.TextMetricsKey;
    Fonts.DefaultFont:=Fonts.FindFont('large');
    Check(MetricsKey <> Host.Canvas.TextMetricsKey, 'Default font replacement invalidates edit metrics key');
    MetricsKey:=Host.Canvas.TextMetricsKey;
    Fonts.DefaultFont.ClearCache;
    Check(MetricsKey <> Host.Canvas.TextMetricsKey, 'Font cache reset invalidates text metrics key');
    Edit:=TGuiEdit.Create;
    Edit.Bounds:=GuiRect(0, 50, 100, 30);
    Host.Context.Root.Add(Edit);
    Host.Context.SetFocus(Edit);
    FillChar(Event, SizeOf(Event), 0);
    Event.type_:=SDL_EVENT_TEXT_EDITING;
    Event.edit.windowID:=SDL_GetWindowID(Window);
    Event.edit.text:='compose';
    Event.edit.start:=2;
    Event.edit.length:=1;
    Host.ProcessEvent(Event);
    Check((Edit.Text = '') AND (Edit.CompositionText = 'compose'), 'IME composition does not commit prematurely');
    Check((Edit.CompositionCursor=2) AND (Edit.CompositionSelectionLength=1),
      'SDL host preserves text-editing cursor and selection range');
    Check(GuiEventFromSDL3(Event,TranslatedEvent) AND TranslatedEvent.HasCompositionRange,
      'SDL editing event exposes explicit range metadata');
    Event.type_:=SDL_EVENT_KEY_UP;
    Check(GuiEventFromSDL3(Event,TranslatedEvent) AND NOT TranslatedEvent.HasCompositionRange AND
      (TranslatedEvent.CompositionStart=-1) AND (TranslatedEvent.CompositionLength=-1),
      'Reused GUI events clear composition-only metadata');
    Event.type_:=SDL_EVENT_TEXT_INPUT;
    Event.text.text:='committed';
    Host.ProcessEvent(Event);
    Check((Edit.Text = 'committed') AND (Edit.CompositionText = ''), 'IME commit inserts once and clears composition');
    Host.Render;
    Check(SDL_GetTextInputArea(Window,@NativeInputArea,@NativeCursor),'Read SDL text input area');
    GuiInputArea:=Edit.TextInputRect(Host.Canvas);
    Check(SDL_RenderCoordinatesToWindow(Renderer,GuiInputArea.Left,GuiInputArea.Top,@InputX,@InputY),
      'Convert editor caret from renderer to native window coordinates');
    Check((NativeInputArea.x=Floor(InputX)) AND (NativeInputArea.y=Floor(InputY)) AND
      (NativeInputArea.w>0) AND (NativeInputArea.w<=3) AND (NativeCursor=0),
      'SDL host synchronizes scaled caret rectangle instead of full editor rectangle');
    Spin:=TGuiSpinEdit.Create;
    Spin.Bounds:=GuiRect(0,100,180,32);
    Spin.Value:=12;
    Host.Context.Root.Add(Spin);
    Host.Context.SetFocus(Spin);
    Host.Render;
    Check(SDL_TextInputActive(Window),'Spin editor activates native SDL text input');
    Spin.SelectAll;
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_TEXT_INPUT;
    Event.text.windowID:=SDL_GetWindowID(Window);
    Event.text.text:='35';
    Host.ProcessEvent(Event);
    Check((Spin.Text='35') AND (Spin.Value=12),'SDL text input edits spin buffer without premature numeric commit');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_KEY_DOWN;
    Event.key.windowID:=SDL_GetWindowID(Window);
    Event.key.key:=13;
    Host.ProcessEvent(Event);
    Check((Spin.Value=35) AND NOT Spin.Editing,'SDL Enter commits spin input');
    Spin.Text:='123456789012345678901234567890';
    Spin.CaretIndex:=Length(Spin.Text);
    Host.Render;
    GuiInputArea:=Spin.TextInputRect(Host.Canvas);
    Check((GuiInputArea.Left>=Spin.Bounds.Left) AND (GuiInputArea.Left+GuiInputArea.Width<=Spin.Bounds.Left+Spin.Bounds.Width-27),
      'Long spin input keeps native caret geometry outside arrow-button lane');
    Event.key.key:=27;
    Host.ProcessEvent(Event);
    Check((Spin.Value=35) AND (Spin.Text='35'),'SDL Escape restores spin committed text');
    Spin.Editable:=False;
    Host.Render;
    Check(NOT SDL_TextInputActive(Window),'Noneditable spin disables native text input');
    Event.key.key:=$40000052;
    Host.ProcessEvent(Event);
    Check(Spin.Value=36,'Noneditable spin retains SDL keyboard stepping');
    Spin.Editable:=True;
    Host.Render;
    Check(SDL_TextInputActive(Window),'Re-enabling spin editing resumes native input');
    TestSpinNativeModification(Host,Window,Spin);
    TestComboNativeKeyboard(Host,Window);
    Host.Context.SetFocus(Edit);
    Edit.ReadOnly:=True;
    Host.Render;
    Check(NOT SDL_TextInputActive(Window),'Read-only transition stops native text input');
    Edit.ReadOnly:=False;
    Host.Render;
    Check(SDL_TextInputActive(Window),'Editable transition resumes native text input');
    Host.Context.SetFocus(Button);
    Host.Render;
    Check(NOT SDL_TextInputActive(Window),'Non-editor focus stops native text input');
    Host.Context.SetFocus(Edit);
    Host.Render;
    Check(SDL_TextInputActive(Window),'Editor focus restarts native text input');
    FillChar(Event, SizeOf(Event), 0);
    Event.type_:=SDL_EVENT_WINDOW_FOCUS_LOST;
    Event.window.windowID:=SDL_GetWindowID(Window);
    Host.ProcessEvent(Event);
    Check(Host.Context.FocusedControl = nil, 'Window focus loss cancels GUI input');
    Check(NOT SDL_TextInputActive(Window),'Window focus loss stops native text input');
  finally
    Host.Free;
    Fonts.Free;
    MemoryFont.Free;
    Font.Free;
    SDL_free(FontBytes);
    Check(TTF_WasInit=0,'Font construction and destruction balance SDL_ttf initialization');
    if Assigned(Renderer) then SDL_DestroyRenderer(Renderer);
    if Assigned(Window) then SDL_DestroyWindow(Window);
    SDL_Quit;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      Writeln('FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
