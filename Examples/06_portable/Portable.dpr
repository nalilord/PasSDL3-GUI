program Portable;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI.Clipboard.SDL3, PasSDL3.GUI.Window, Portable.App, Portable.Store;

procedure Run(ABorrowed, ATest, AVerify: Boolean; const AFolder, ACapture: String);
var
  Window: PSDL_Window;
  Renderer: PSDL_Renderer;
  App: TGuiAppWindow;
  Journal: TPortableJournal;
  Event: TSDL_Event;
  Pixels: PSDL_Surface;
  Flags: TSDL_WindowFlags;
  FileName: UTF8String;
  W, H: Integer;

  procedure RunLoop;
  begin
    if (ACapture = '') AND NOT SDL_ShowWindow(App.Window) then raise Exception.Create(String(SDL_GetError));
    repeat
      while SDL_PollEvent(@Event) do Journal.ProcessEvent(Event);
      if App.CloseRequested OR App.Host.Terminating then Break;
      if App.Host.Suspended then
      begin
        if SDL_WaitEventTimeout(@Event, 100) then Journal.ProcessEvent(Event);
        Continue;
      end;
      if App.Host.RendererLost then
      begin
        if ABorrowed then
        begin
          SDL_DestroyRenderer(Renderer);
          Renderer:=GuiCreateSDLRenderer(Window, nil);
        end;
        if NOT App.RecoverRenderer(Renderer) then raise Exception.Create('Cannot recover the renderer');
      end;
      SDL_SetRenderDrawColor(App.Renderer, 14, 57, 54, 255);
      SDL_RenderClear(App.Renderer);
      Journal.Render;
      if ACapture <> '' then
      begin
        Pixels:=SDL_RenderReadPixels(App.Renderer, nil);
        if NOT Assigned(Pixels) then raise Exception.Create(String(SDL_GetError));
        try
          FileName:=UTF8String(ACapture);
          if NOT SDL_SavePNG(Pixels, PAnsiChar(FileName)) then raise Exception.Create(String(SDL_GetError));
        finally
          SDL_DestroySurface(Pixels);
        end;
        Break;
      end;
      SDL_RenderPresent(App.Renderer);
      SDL_Delay(16);
    until False;
  end;

begin
  Window:=nil;
  Renderer:=nil;
  Flags:=SDL_WINDOW_HIDDEN OR SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY;
  W:=1040;
  H:=720;
  if NOT ATest AND FindCmdLineSwitch('compact') then
  begin
    W:=360;
    H:=640;
  end;
  try
    if ABorrowed then
    begin
      if NOT GuiCreateSDLWindowAndRenderer('Field notes', W, H, Flags, @Window, @Renderer) then raise Exception.Create(String(SDL_GetError));
      App:=TGuiAppWindow.Attach(Renderer);
      App.Host.ManageMouseCursor:=False;
    end
    else App:=TGuiAppWindow.Create('Field notes', W, H, gfsNative, Flags);
    try
      Journal:=TPortableJournal.Create(App, AFolder, GetEnvironmentVariable('PSG_PORTABLE_ASSETS'));
      try
        if NOT ABorrowed then
        begin
          App.SetMinimumSize(300, 365);
          App.AutoScale:=True;
        end;
        if ATest then Journal.SelfTest(AVerify) else RunLoop;
      finally
        Journal.Free;
      end;
    finally
      App.Free;
    end;
    if ABorrowed AND ATest AND NOT SDL_RenderClear(Renderer) then raise Exception.Create('The borrowed renderer was destroyed');
  finally
    if Assigned(Renderer) then SDL_DestroyRenderer(Renderer);
    if Assigned(Window) then SDL_DestroyWindow(Window);
  end;
end;

procedure Start;
var
  Folder: String;
  Verify, Temporary: Boolean;
begin
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    Verify:=FindCmdLineSwitch('verify-restart');
    if FindCmdLineSwitch('self-test') OR Verify then
    begin
      Folder:=GetEnvironmentVariable('PSG_PORTABLE_TEST_DIR');
      Temporary:=Folder = '';
      if Temporary AND Verify then raise Exception.Create('Set PSG_PORTABLE_TEST_DIR to the previous test folder');
      if Temporary then Folder:=JournalFolder('') + 'test-' + UIntToStr(SDL_GetTicksNS);
      Folder:=JournalTestFolder(Folder, Verify);
      if NOT Verify then Run(False, True, False, Folder, '');
      Run(True, True, True, Folder, '');
      if Temporary then
      begin
        DeleteFile(Folder + JOURNAL_FILE);
        RemoveDir(Folder);
      end;
      WriteLn('PASS: borrowed renderer survives detach');
    end
    else Run(FindCmdLineSwitch('borrowed'), False, False, GetEnvironmentVariable('PSG_PORTABLE_DATA'),
      GetEnvironmentVariable('PSG_PORTABLE_CAPTURE'));
  finally
    SDL_Quit;
  end;
end;

begin
  try
    Start;
  except
    on E: Exception do
    begin
      WriteLn('Field notes: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
