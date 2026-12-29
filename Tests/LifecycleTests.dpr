program LifecycleTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI, PasSDL3.GUI.Window, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF;

type
  TProbe = class
    FNotices: array[TGuiSDL3Lifecycle] of Integer;
    procedure Notice(ANotice: TGuiSDL3Lifecycle);
  end;

procedure TProbe.Notice(ANotice: TGuiSDL3Lifecycle);
begin
  Inc(FNotices[ANotice]);
end;

procedure Check(AOK: Boolean; const AName: String);
begin
  if NOT AOK then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

procedure TestOwned;
var
  App: TGuiAppWindow;
  Font: TGuiSDLTTFFontRenderer;
  Probe: TProbe;
  Event: TSDL_Event;
  ID: TSDL_WindowID;
  Editor: TGuiEdit;
  Upload: TGuiPixelImage;
  Pixels: TGuiPixels;
  I: Integer;

  procedure Send(AType: TSDL_EventType);
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=AType;
    Event.render.windowID:=ID;
    App.ProcessEvent(Event);
  end;

begin
  App:=TGuiAppWindow.Create('Lifecycle', 480, 320, gfsNative, SDL_WINDOW_HIDDEN);
  Font:=nil;
  Upload:=nil;
  Probe:=TProbe.Create;
  try
    ID:=SDL_GetWindowID(App.Window);
    App.Host.OnLifecycle:=Probe.Notice;
    Font:=TGuiSDLTTFFontRenderer.Create(GuiDefaultFontFile, 16);
    App.Host.FontRenderer:=Font;
    App.AutoScale:=True;
    App.Host.UseSafeArea:=True;
    App.Host.SafeInsets:=GuiBox(8);
    Editor:=TGuiEdit.Create;
    App.Root.Add(Editor);
    Editor.Bounds:=GuiRect(10, 10, 225, 60);
    Editor.Text:='Draft';
    App.Render;
    Check(Font.CacheCount > 0, 'font texture cached');
    SetLength(Pixels, 1);
    Pixels[0]:=GuiColor(29, 68, 38);
    Upload:=App.Host.Canvas.UploadPixels(1, 1, Pixels);
    Check(Assigned(Upload), 'pixel upload created');
    Event:=Default(TSDL_Event);
    Event.type_:=SDL_EVENT_RENDER_DEVICE_LOST;
    Event.render.windowID:=ID + 1;
    App.ProcessEvent(Event);
    Check(App.Host.ReadyToRender AND (Font.CacheCount > 0), 'another window retains its own renderer');
    Send(SDL_EVENT_RENDER_TARGETS_RESET);
    Check((Probe.FNotices[gslTargetsReset] = 1) AND (Font.CacheCount > 0) AND Assigned(Upload.Canvas),
      'target reset requests a redraw and keeps ordinary textures');
    Send(SDL_EVENT_RENDER_DEVICE_RESET);
    Check((Probe.FNotices[gslDeviceReset] = 1) AND (Font.CacheCount = 0) AND NOT Assigned(Upload.Canvas),
      'device reset releases fonts and detaches uploads');
    App.Render;
    Check(Font.CacheCount > 0, 'next frame renders new textures');
    for I:=1 to 3 do
    begin
      Event:=Default(TSDL_Event);
      Event.type_:=SDL_EVENT_FINGER_DOWN;
      Event.tfinger.windowID:=ID;
      Event.tfinger.touchID:=4;
      Event.tfinger.fingerID:=2;
      Event.tfinger.x:=0.1;
      Event.tfinger.y:=0.14;
      App.ProcessEvent(Event);
      Check((App.Host.Context.CapturedControl = Editor) AND SDL_TextInputActive(App.Window), 'touch and native keyboard active');
      Event:=Default(TSDL_Event);
      Event.type_:=SDL_EVENT_TEXT_EDITING;
      Event.edit.windowID:=ID;
      Event.edit.text:='compose';
      App.ProcessEvent(Event);
      Check(Editor.CompositionText <> '', 'composition before background');
      App.Host.TakeFrameElapsedMS;
      Send(SDL_EVENT_WILL_ENTER_BACKGROUND);
      Send(SDL_EVENT_DID_ENTER_BACKGROUND);
      Check((Probe.FNotices[gslSuspend] = I) AND App.Host.Suspended AND NOT App.Host.ReadyToRender AND
        NOT Assigned(App.Host.Context.CapturedControl) AND NOT SDL_TextInputActive(App.Window) AND
        (Editor.CompositionText = ''), 'one suspension clears composition and capture');
      Send(SDL_EVENT_LOW_MEMORY);
      App.Render;
      Check((Font.CacheCount = 0) AND (Probe.FNotices[gslLowMemory] = I), 'low memory drops caches without a background redraw');
      Event:=Default(TSDL_Event);
      Event.type_:=SDL_EVENT_TEXT_INPUT;
      Event.text.windowID:=ID;
      Event.text.text:='late';
      App.ProcessEvent(Event);
      Send(SDL_EVENT_WILL_ENTER_FOREGROUND);
      Check(App.Host.Suspended AND (Editor.Text = 'Draft'), 'background input ignored until foreground transition completes');
      SDL_Delay(2);
      Send(SDL_EVENT_DID_ENTER_FOREGROUND);
      Send(SDL_EVENT_DID_ENTER_FOREGROUND);
      Check(App.Host.ReadyToRender AND (Probe.FNotices[gslResume] = I) AND (App.Host.TakeFrameElapsedMS = 0) AND
        (App.Host.Context.FocusedControl = Editor) AND SDL_TextInputActive(App.Window), 'resume restores focus with zero elapsed time');
      Send(SDL_EVENT_RENDER_DEVICE_LOST);
      Send(SDL_EVENT_RENDER_DEVICE_LOST);
      App.Render;
      Check(App.Host.RendererLost AND (Probe.FNotices[gslDeviceLost] = I) AND NOT Assigned(App.Host.Canvas.Renderer),
        'device loss detaches the canvas once');
      Check(App.RecoverRenderer AND NOT App.RecoverRenderer AND (Probe.FNotices[gslRendererAttached] = I),
        'the owner creates one replacement renderer');
      App.Render;
      Check((App.Host.Canvas.Renderer = App.Renderer) AND (App.Host.Context.FocusedControl = Editor) AND
        (Font.CacheCount > 0) AND (App.Host.ContentOffset.X >= 8) AND (Editor.Text = 'Draft'),
        'restored renderer paints the same control tree, focus and safe area');
    end;
    App.Host.RespectTextInputDismissal:=True;
    App.Host.RestoreTextInputFocus:=True;
    Send(SDL_EVENT_WINDOW_FOCUS_LOST);
    Check(NOT Assigned(App.Host.Context.FocusedControl) AND NOT SDL_TextInputActive(App.Window),
      'temporary loss of focus stops input');
    Send(SDL_EVENT_WINDOW_FOCUS_GAINED);
    Check((App.Host.Context.FocusedControl = Editor) AND SDL_TextInputActive(App.Window),
      'rotation restores the active editor after window focus returns');
    Check(SDL_StopTextInput(App.Window), 'the system dismisses its keyboard');
    Send(SDL_EVENT_WINDOW_FOCUS_LOST);
    Send(SDL_EVENT_WINDOW_FOCUS_GAINED);
    App.Render;
    App.Render;
    Check(NOT Assigned(App.Host.Context.FocusedControl) AND NOT SDL_TextInputActive(App.Window),
      'redrawing does not reopen a dismissed keyboard');
    Check(App.Host.Context.SetFocus(Editor), 'focus the editor again');
    App.Render;
    Check(SDL_TextInputActive(App.Window), 'refocusing restores native input');
    App.Host.ManageTextInput:=False;
    SDL_StopTextInput(App.Window);
    App.Render;
    Check((App.Host.Context.FocusedControl = Editor) AND NOT SDL_TextInputActive(App.Window),
      'the game can hide a keyboard while retaining focus');
    App.Host.ManageTextInput:=True;
    App.Render;
    Check(SDL_TextInputActive(App.Window), 'the host resumes text input management');
    Send(SDL_EVENT_DID_ENTER_BACKGROUND);
    Editor.Free;
    Send(SDL_EVENT_DID_ENTER_FOREGROUND);
    Check(NOT Assigned(App.Host.Context.FocusedControl), 'a destroyed control is never refocused');
    Send(SDL_EVENT_TERMINATING);
    Send(SDL_EVENT_TERMINATING);
    Send(SDL_EVENT_DID_ENTER_FOREGROUND);
    Check(App.Host.Terminating AND NOT App.Host.ReadyToRender AND (Probe.FNotices[gslTerminate] = 1),
      'termination is final and delivered once');
  finally
    Upload.Free;
    App.Host.FontRenderer:=nil;
    Font.Free;
    App.Free;
    Probe.Free;
  end;
end;

procedure TestBorrowed;
var
  Window: PSDL_Window;
  Renderer: PSDL_Renderer;
  App: TGuiAppWindow;
  Event: TSDL_Event;
  X, Y: Single;
  Mask: {$IFDEF FPC}TFPUExceptionMask{$ELSE}TArithmeticExceptionMask{$ENDIF};
begin
  Mask:=GetExceptionMask;
  if NOT GuiCreateSDLWindowAndRenderer('Game', 400, 300, SDL_WINDOW_HIDDEN, @Window, @Renderer) then
    raise Exception.Create(String(SDL_GetError));
  try
    Check(GetExceptionMask = Mask, 'window creation preserves the caller exception mask');
    Check(NOT Assigned(GuiCreateSDLRenderer(Window, 'psg-invalid-backend')) AND (GetExceptionMask = Mask),
      'failed renderer creation restores the caller exception mask');
    App:=TGuiAppWindow.Attach(Renderer);
    try
      Event:=Default(TSDL_Event);
      Event.type_:=SDL_EVENT_RENDER_DEVICE_LOST;
      Event.render.windowID:=SDL_GetWindowID(Window);
      App.ProcessEvent(Event);
      Check(NOT App.RecoverRenderer AND SDL_RenderClear(Renderer), 'only the caller owns the attached renderer');
      SDL_DestroyRenderer(Renderer);
      Renderer:=GuiCreateSDLRenderer(Window, nil);
      Check(GetExceptionMask = Mask, 'renderer recovery preserves the caller exception mask');
      Check(Assigned(Renderer) AND SDL_SetRenderScale(Renderer, 1.25, 1.25) AND App.RecoverRenderer(Renderer),
        'game attaches its replacement renderer');
      App.Render;
      Check(SDL_GetRenderScale(Renderer, @X, @Y) AND (X = 1.25) AND (Y = 1.25), 'game scale survives recovery');
    finally
      App.Free;
    end;
    Check(SDL_RenderClear(Renderer), 'game still draws after detaching the recovered host');
  finally
    if Assigned(Renderer) then SDL_DestroyRenderer(Renderer);
    SDL_DestroyWindow(Window);
  end;
end;

begin
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    TestOwned;
    TestBorrowed;
  finally
    SDL_Quit;
  end;
end.
