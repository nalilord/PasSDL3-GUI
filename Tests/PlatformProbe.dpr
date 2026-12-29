program PlatformProbe;
{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}
uses
  SysUtils, SDL3, SDL3_ttf, PasSDL3.GUI.Window, PasSDL3.GUI.Core, PasSDL3.GUI.Types,
  PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Clipboard.SDL3, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF;

type
  TTransferProbe = class
    FReceived: Boolean;
    procedure Receive(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
  end;

procedure TTransferProbe.Receive(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
var
  Expected: String;
begin
  Expected:=GetEnvironmentVariable('PSG_PROBE_FILE');
  FReceived:=(Length(APaths) = 1) AND (APaths[0] <> '') AND ((Expected = '') OR (APaths[0] = Expected));
  if FReceived then WriteLn('PASS: external file reached the editor')
  else WriteLn('Expected one matching file. Try the drop again.');
  Flush(Output);
end;

{ Run only on request. The file is never opened, and neither its name nor
  the pasted text is written to the log. }
procedure CheckTransfers;
var
  App: TGuiAppWindow;
  Font: TGuiSDLTTFFontRenderer;
  Probe: TTransferProbe;
  Editor: TGuiMemo;
  Event: TSDL_Event;
  Pasted: Boolean;
  Expected, Before: String;
  Deadline: UInt64;
begin
  Expected:=GetEnvironmentVariable('PSG_PROBE_TEXT');
  App:=TGuiAppWindow.Create('PSG input test', 600, 360);
  Font:=nil;
  Probe:=TTransferProbe.Create;
  try
    Font:=TGuiSDLTTFFontRenderer.Create(GuiDefaultFontFile, 17);
    App.Host.FontRenderer:=Font;
    Editor:=TGuiMemo.Create;
    App.Root.Add(Editor);
    Editor.Bounds:=GuiRect(22, 22, 556, 316);
    Editor.Placeholder:='Paste text here and drop one file here.';
    Editor.OnFileDrop:=Probe.Receive;
    App.Host.Context.SetFocus(Editor);
    WriteLn('Paste text with Ctrl+V or Command+V and drop one file in the editor within 90 seconds.');
    Flush(Output);
    Pasted:=False;
    Deadline:=SDL_GetTicks + 90000;
    repeat
      while SDL_PollEvent(@Event) do
      begin
        Before:=Editor.Text;
        App.ProcessEvent(Event);
        if (Event.type_ = SDL_EVENT_KEY_DOWN) AND (Event.key.key = SDLK_V) AND
          ((Event.key.mod_ AND (SDL_KMOD_CTRL OR SDL_KMOD_GUI)) <> 0) AND (Before <> Editor.Text) AND
          ((Expected = '') OR (Expected = Editor.Text)) then
        begin
          Pasted:=True;
          WriteLn('PASS: external clipboard text reached the editor');
          Flush(Output);
        end;
      end;
      if Probe.FReceived AND Pasted then Exit;
      if App.CloseRequested OR (SDL_GetTicks >= Deadline) then raise Exception.Create('Incomplete transfer test');
      SDL_SetRenderDrawColor(App.Renderer, 11, 130, 113, 255);
      SDL_RenderClear(App.Renderer);
      App.Render;
      SDL_RenderPresent(App.Renderer);
      SDL_Delay(16);
    until False;
  finally
    App.Host.FontRenderer:=nil;
    Font.Free;
    App.Free;
    Probe.Free;
  end;
end;

procedure ProbeWindow;
var
  App: TGuiAppWindow;
  Width, Height, PixelsW, PixelsH, RenderW, RenderH: Integer;
  Viewport, Safe: TSDL_Rect;
  SX, SY: Single;
begin
  App:=TGuiAppWindow.Create('PSG platform probe', 480, 320, gfsNative,
    SDL_WINDOW_HIDDEN OR SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY);
  try
    Writeln('Renderer: ', SDL_GetRendererName(App.Renderer));
    if SDL_SetWindowPosition(App.Window, 80, 60) then Writeln('Position request accepted')
    else Writeln('Position refused: ', SDL_GetError);
    if NOT App.SetBounds(100, 100, 640, 400) OR NOT SDL_GetWindowSize(App.Window, @Width, @Height) OR
      NOT SDL_GetWindowSizeInPixels(App.Window, @PixelsW, @PixelsH) OR NOT SDL_GetRenderOutputSize(App.Renderer, @RenderW, @RenderH) OR
      NOT SDL_GetRenderViewport(App.Renderer, @Viewport) OR NOT SDL_GetRenderScale(App.Renderer, @SX, @SY) then
      raise Exception.Create(String(SDL_GetError));
    Writeln('Resize 480x320 to 640x400. Window: ', Width, 'x', Height, ', pixels: ', PixelsW, 'x', PixelsH,
      ', output: ', RenderW, 'x', RenderH);
    Writeln('Viewport: ', Viewport.w, 'x', Viewport.h, ' at ', Viewport.x, ',', Viewport.y, ', render scale: ', SX:0:2, 'x', SY:0:2);
    Writeln('Window display scale: ', SDL_GetWindowDisplayScale(App.Window):0:2, ', pixel density: ', SDL_GetWindowPixelDensity(App.Window):0:2);
    if SDL_GetRenderSafeArea(App.Renderer, @Safe) then
      Writeln('Render safe area: ', Safe.w, 'x', Safe.h, ' at ', Safe.x, ',', Safe.y);
    if (App.Root.Bounds.Width <> Viewport.w) OR (App.Root.Bounds.Height <> Viewport.h) then
      raise Exception.Create('Window layout does not match the render viewport');
  finally
    App.Free;
  end;
end;

var
  Displays, Display: PSDL_DisplayID;
  Gamepads: PSDL_JoystickID;
  Count, I, Created: Integer;
  Rect: TSDL_Rect;
  Cursor: PSDL_Cursor;
  Driver: String;
const
  Cursors: array[0..7] of TSDL_SystemCursor = (
    SDL_SYSTEM_CURSOR_DEFAULT, SDL_SYSTEM_CURSOR_TEXT, SDL_SYSTEM_CURSOR_POINTER,
    SDL_SYSTEM_CURSOR_MOVE, SDL_SYSTEM_CURSOR_EW_RESIZE, SDL_SYSTEM_CURSOR_NS_RESIZE,
    SDL_SYSTEM_CURSOR_NWSE_RESIZE, SDL_SYSTEM_CURSOR_NESW_RESIZE);
begin
  Writeln('Platform capability probe ', FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
  Writeln('SDL runtime version: ', SDL_GetVersion);
  Writeln('SDL_ttf runtime version: ', TTF_Version);
  if NOT SDL_Init(SDL_INIT_VIDEO OR SDL_INIT_GAMEPAD) then
  begin
    Writeln('UNAVAILABLE: ', String(SDL_GetError));
    Halt(2);
  end;
  try
    Driver:=String(SDL_GetCurrentVideoDriver);
    Writeln('Video driver: ', Driver);
    if (Driver = 'dummy') OR (Driver = 'offscreen') then
      Writeln('NOT NATIVE VALIDATION: synthetic/offscreen driver');
    ProbeWindow;
    Displays:=SDL_GetDisplays(@Count);
    try
      Writeln('Displays reported by driver: ', Count);
      Display:=Displays;
      for I:=0 to Count - 1 do
      begin
        if SDL_GetDisplayBounds(Display^, @Rect) then
          Writeln('Display ', I, ': ', Rect.w, 'x', Rect.h, ' at ', Rect.x, ',', Rect.y,
            '; content scale ', SDL_GetDisplayContentScale(Display^):0:2);
        Inc(Display);
      end;
    finally
      SDL_free(Displays);
    end;
    Gamepads:=SDL_GetGamepads(@Count);
    try
      Writeln('Connected gamepads reported by driver: ', Count);
    finally
      SDL_free(Gamepads);
    end;
    Created:=0;
    for I:=Low(Cursors) to High(Cursors) do
    begin
      Cursor:=SDL_CreateSystemCursor(Cursors[I]);
      if Assigned(Cursor) then
      begin
        Inc(Created);
        SDL_DestroyCursor(Cursor);
      end;
    end;
    Writeln('System cursor creation supported: ', Created, '/8');
    Writeln('Clipboard advertises text: ', BoolToStr(SDL_HasClipboardText, True));
    if FindCmdLineSwitch('transfer-test') then CheckTransfers
    else Writeln('Use -transfer-test for clipboard paste and a file drop. Clipboard untouched.');
    Writeln('PENDING: real IME candidate/commit,');
    Writeln('physical controller unplug/replug, native cursor appearance, mixed-DPI window movement.');
    Writeln('Capability queries alone do not verify physical interactions.');
  finally
    SDL_Quit;
  end;
end.
