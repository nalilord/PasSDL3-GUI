unit Portable.Callbacks;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SDL3, PasSDL3.GUI.Callbacks.SDL3, PasSDL3.GUI.Window, Portable.App;

type
  TPortableApplication = class(TGuiSDL3Application)
  private
    FWindow: TGuiAppWindow;
    FJournal: TPortableJournal;
    FTest, FVerify, FVSync: Boolean;
  public
    procedure Start(ACount: Integer; AArgs: PPAnsiChar); override;
    function HandleEvent(const AEvent: TSDL_Event): TSDL_AppResult; override;
    function Frame: TSDL_AppResult; override;
    destructor Destroy; override;
  end;

implementation

uses
  SysUtils, Portable.Store;

procedure TPortableApplication.Start(ACount: Integer; AArgs: PPAnsiChar);
var
  Folder: String;
  Backend: UTF8String;
  Flags: TSDL_WindowFlags;
  I: Integer;
begin
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  if Assigned(AArgs) then
    for I:=0 to ACount - 1 do
    begin
      if String(AArgs^) = '-self-test' then FTest:=True;
      if String(AArgs^) = '-verify-restart' then FVerify:=True;
      Inc(AArgs);
    end;
  FTest:=FTest OR FVerify;
  if FTest then Folder:=JournalTestFolder(GetEnvironmentVariable('PSG_PORTABLE_TEST_DIR'), FVerify)
  else Folder:=GetEnvironmentVariable('PSG_PORTABLE_DATA');
  Flags:=SDL_WINDOW_HIDDEN OR SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY;
  {$IF Defined(ANDROID) OR Defined(IOS)}
  Flags:=Flags OR SDL_WINDOW_FULLSCREEN;
  {$ENDIF}
  FWindow:=TGuiAppWindow.Create('Field notes', 1040, 720, gfsNative, Flags);
  Backend:='Field notes video=' + UTF8String(SDL_GetCurrentVideoDriver) + ' renderer=' + UTF8String(SDL_GetRendererName(FWindow.Renderer));
  SDL_Log(PAnsiChar(Backend));
  FWindow.Host.ManageMouseCursor:=False;
  FWindow.AutoScale:=True;
  FJournal:=TPortableJournal.Create(FWindow, Folder, GetEnvironmentVariable('PSG_PORTABLE_ASSETS'));
  FJournal.AutoSave:=NOT FTest;
  if NOT FTest then
  begin
    FVSync:=SDL_SetRenderVSync(FWindow.Renderer, 1);
    if NOT SDL_ShowWindow(FWindow.Window) then raise Exception.Create(String(SDL_GetError));
  end;
end;

function TPortableApplication.HandleEvent(const AEvent: TSDL_Event): TSDL_AppResult;
begin
  FJournal.ProcessEvent(AEvent);
  if FWindow.CloseRequested OR FWindow.Host.Terminating then Exit(SDL_APP_SUCCESS);
  Result:=SDL_APP_CONTINUE;
end;

function TPortableApplication.Frame: TSDL_AppResult;
begin
  if FWindow.CloseRequested OR FWindow.Host.Terminating then Exit(SDL_APP_SUCCESS);
  if FWindow.Host.Suspended then
  begin
    SDL_Delay(16);
    Exit(SDL_APP_CONTINUE);
  end;
  if FWindow.Host.RendererLost then
  begin
    if NOT FWindow.RecoverRenderer then raise Exception.Create('Cannot recover the renderer');
    FVSync:=SDL_SetRenderVSync(FWindow.Renderer, 1);
  end;
  if FTest then
  begin
    FJournal.SelfTest(FVerify);
    SDL_Log('PASS: Field notes callbacks');
    Exit(SDL_APP_SUCCESS);
  end;
  if NOT SDL_SetRenderDrawColor(FWindow.Renderer, 14, 57, 54, 255) OR
    NOT SDL_RenderClear(FWindow.Renderer) then raise Exception.Create(String(SDL_GetError));
  FJournal.Render;
  if NOT SDL_RenderPresent(FWindow.Renderer) then raise Exception.Create(String(SDL_GetError));
  if NOT FVSync then SDL_Delay(16);
  Result:=SDL_APP_CONTINUE;
end;

destructor TPortableApplication.Destroy;
begin
  FJournal.Free;
  FWindow.Free;
  inherited;
end;

end.
