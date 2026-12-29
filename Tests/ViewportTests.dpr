program ViewportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI, PasSDL3.GUI.Window;

type
  TClicks = class
    FCount: Integer;
    procedure Click(Sender: TGuiControl);
  end;

procedure TClicks.Click(Sender: TGuiControl);
begin
  Inc(FCount);
end;

procedure Check(AOK: Boolean; const AName: String);
begin
  if NOT AOK then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

function Rect(X, Y, W, H: Integer): TSDL_Rect;
begin
  Result.x:=X;
  Result.y:=Y;
  Result.w:=W;
  Result.h:=H;
end;

function Same(const A, B: TSDL_Rect): Boolean;
begin
  Result:=(A.x = B.x) AND (A.y = B.y) AND (A.w = B.w) AND (A.h = B.h);
end;

procedure CheckScale(AOwner: TGuiAppWindow; AScale: Single);
var
  Viewport, Clip, Saved, Area: TSDL_Rect;
  App: TGuiAppWindow;
  Renderer: PSDL_Renderer;
  Panel: TGuiPanel;
  Button: TGuiButton;
  Edit: TGuiEdit;
  Probe: TClicks;
  Event: TSDL_Event;
  ID: TSDL_WindowID;
  SX, SY, X, Y: Single;
  W, H, Cursor: Integer;
  Caret: TGuiRect;
  Blend: TSDL_BlendMode;
  Red, Green, Blue, Alpha: Byte;
  Pixels: PSDL_Surface;

  procedure PointerClick(ATouch: Boolean; ADevice: TSDL_TouchID);
  begin
    Event:=Default(TSDL_Event);
    if ATouch then
    begin
      Event.type_:=SDL_EVENT_FINGER_DOWN;
      Event.tfinger.windowID:=ID;
      Event.tfinger.touchID:=ADevice;
      Event.tfinger.fingerID:=9;
      Event.tfinger.x:=X / W;
      Event.tfinger.y:=Y / H;
      App.ProcessEvent(Event);
      Event.type_:=SDL_EVENT_FINGER_UP;
    end
    else
    begin
      Event.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
      Event.button.windowID:=ID;
      Event.button.button:=SDL_BUTTON_LEFT;
      Event.button.down:=True;
      Event.button.clicks:=1;
      Event.button.x:=X;
      Event.button.y:=Y;
      App.ProcessEvent(Event);
      Event.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
      Event.button.down:=False;
    end;
    App.ProcessEvent(Event);
  end;

  function RedAt(AX, AY: Integer): Byte;
  var
    G, B, A: Byte;
  begin
    if NOT SDL_ReadSurfacePixel(Pixels, Round((Viewport.x + AX) * AScale), Round((Viewport.y + AY) * AScale),
      @Result, @G, @B, @A) then raise Exception.Create(String(SDL_GetError));
  end;

begin
  Renderer:=AOwner.Renderer;
  ID:=SDL_GetWindowID(AOwner.Window);
  Viewport:=Rect(21, 14, 380, 284);
  Clip:=Rect(24, 0, 330, 260);
  Check(SDL_SetRenderScale(Renderer, AScale, AScale) AND SDL_SetRenderViewport(Renderer, @Viewport) AND
    SDL_SetRenderClipRect(Renderer, @Clip) AND SDL_GetWindowSize(AOwner.Window, @W, @H), 'prepare a scaled game viewport');
  Check(SDL_SetRenderDrawColor(Renderer, 3, 5, 7, 255) AND SDL_RenderClear(Renderer) AND
    SDL_SetRenderDrawBlendMode(Renderer, SDL_BLENDMODE_ADD), 'clear the owner frame');
  Probe:=TClicks.Create;
  App:=TGuiAppWindow.Attach(Renderer);
  try
    App.AutoScale:=True;
    Check(NOT App.AutoScale AND (App.Root.Bounds.Width = 380), 'borrowed renderer keeps the application scale');
    App.Host.SafeInsets:=GuiBoxLTRB(13, 9, 19, 23);
    Check(App.Root.Bounds.Width = 380, 'insets are opt-in');
    App.Host.UseSafeArea:=True;
    Check((App.Root.Bounds.Width = 348) AND (App.Root.Bounds.Height = 252) AND
      (App.Host.ContentOffset.X = 13) AND (App.Host.ContentOffset.Y = 9), 'asymmetric insets apply once');
    Panel:=TGuiPanel.Create;
    Panel.Align:=gaClient;
    Panel.BackgroundColor:=GuiColor(231, 10, 12);
    App.Root.Add(Panel);
    Button:=TGuiButton.Create;
    Button.Bounds:=GuiRect(59, 50, 90, 34);
    Button.OnClick:=Probe.Click;
    Panel.Add(Button);
    Edit:=TGuiEdit.Create;
    Edit.Bounds:=GuiRect(46, 125, 210, 38);
    Panel.Add(Edit);
    App.Render;
    Check(SDL_RenderCoordinatesToWindow(Renderer, 13 + 59 + 86, 9 + 50 + 30, @X, @Y), 'locate a button near its lower right edge');
    PointerClick(False, 0);
    PointerClick(True, 7);
    Check(Probe.FCount = 2, 'mouse and touch hit the same button');
    PointerClick(True, High(TSDL_TouchID));
    Check(Probe.FCount = 2, 'mouse-generated touch does not click twice');
    App.Host.Context.SetFocus(Edit);
    App.Render;
    Caret:=Edit.TextInputRect(App.Host.Canvas);
    Check(SDL_GetTextInputArea(App.Window, @Area, @Cursor) AND
      SDL_RenderCoordinatesToWindow(Renderer, 13 + Caret.Left, 9 + Caret.Top, @X, @Y) AND
      (Area.x = Floor(X)) AND (Area.y = Floor(Y)), 'caret reaches the native window through viewport and safe area');
    App.Host.SafeInsets:=GuiBoxLTRB(13, 9, 19, 100);
    Check(App.Root.Bounds.Height = 175, 'keyboard occlusion reduces the interactive area');
    App.Host.SafeInsets:=GuiBoxLTRB(13, 9, 19, 23);
    Edit.ReadOnly:=True;
    App.Render;
    Check(NOT SDL_TextInputActive(App.Window), 'a read-only control stops text input');
    Check(SDL_RenderViewportSet(Renderer) AND SDL_GetRenderViewport(Renderer, @Saved) AND Same(Saved, Viewport) AND
      SDL_RenderClipEnabled(Renderer) AND SDL_GetRenderClipRect(Renderer, @Saved) AND Same(Saved, Clip),
      'renderer viewport and clip survive PSG painting');
    Check(SDL_GetRenderScale(Renderer, @SX, @SY) AND (SX = AScale) AND (SY = AScale) AND
      SDL_GetRenderDrawBlendMode(Renderer, @Blend) AND (Blend = SDL_BLENDMODE_ADD) AND
      SDL_GetRenderDrawColor(Renderer, @Red, @Green, @Blue, @Alpha) AND (Red = 3) AND (Green = 5) AND (Blue = 7),
      'renderer scale, blend mode and color survive PSG painting');
  finally
    App.Free;
    Probe.Free;
  end;
  SDL_SetRenderClipRect(Renderer, nil);
  SDL_SetRenderViewport(Renderer, nil);
  SDL_SetRenderScale(Renderer, 1, 1);
  Pixels:=SDL_RenderReadPixels(Renderer, nil);
  try
    Check(Assigned(Pixels) AND (RedAt(36, 27) > 200) AND (RedAt(18, 27) = 3) AND (RedAt(36, 4) = 3),
      'painted pixels respect both the game clip and the safe area');
  finally
    SDL_DestroySurface(Pixels);
  end;
  Check(SDL_RenderClear(Renderer), 'the owner draws again after detaching');
end;

procedure Run;
const
  Scales: array[0..3] of Single = (1, 1.25, 1.5, 2);
var
  Owner: TGuiAppWindow;
  I, W, H: Integer;
  Mode: TSDL_RendererLogicalPresentation;
  Event: TSDL_Event;
begin
  Owner:=TGuiAppWindow.Create('Viewport', 960, 720, gfsNative, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIDDEN);
  try
    for I:=Low(Scales) to High(Scales) do CheckScale(Owner, Scales[I]);
    Check(SDL_SetRenderLogicalPresentation(Owner.Renderer, 600, 300, SDL_LOGICAL_PRESENTATION_LETTERBOX), 'set logical presentation');
    Owner.AutoScale:=True;
    Owner.Host.UseSafeArea:=True;
    Owner.Render;
    Check(SDL_GetRenderLogicalPresentation(Owner.Renderer, @W, @H, @Mode) AND
      (Mode = SDL_LOGICAL_PRESENTATION_LETTERBOX) AND (W = 600) AND (H = 300), 'logical presentation stays game-owned');
    SDL_SetRenderLogicalPresentation(Owner.Renderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
    Owner.AutoScale:=False;
    Owner.Host.SafeInsets:=GuiBoxLTRB(8, 24, 12, 16);
    SDL_SetWindowSize(Owner.Window, 320, 480);
    SDL_SyncWindow(Owner.Window);
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_WINDOW_SAFE_AREA_CHANGED;
    Event.window.windowID:=SDL_GetWindowID(Owner.Window);
    Owner.ProcessEvent(Event);
    Check((Owner.Root.Bounds.Width = 300) AND (Owner.Root.Bounds.Height = 440), 'portrait safe-area change refreshes layout');
    Owner.Host.SafeInsets:=GuiBox(999);
    Owner.Render;
    Check((Owner.Root.Bounds.Width = 0) AND (Owner.Root.Bounds.Height = 0), 'fully occluded content has no negative dimensions');
    Owner.Host.UseSafeArea:=False;
    Check((Owner.Root.Bounds.Width = 320) AND (Owner.Root.Bounds.Height = 480), 'disabling insets restores the entire viewport');
  finally
    Owner.Free;
  end;
end;

begin
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    Run;
  finally
    SDL_Quit;
  end;
end.
