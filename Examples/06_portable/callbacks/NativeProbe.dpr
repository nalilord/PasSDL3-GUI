library NativeProbe;

{ Establish the SDL to Pascal entry path without any PSG controls or XML.
  SDL owns final shutdown. The Pascal side owns the window and TTF objects. }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  {$IFDEF FPC}cthreads,{$ENDIF}
  {$IFDEF ANDROID}Portable.Android,{$ENDIF}
  SysUtils, SDL3, SDL3_ttf;

type
  TProbe = class
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FTexture: PSDL_Texture;
    FTTF, FReceived: Boolean;
    FUntil: UInt64;
    procedure Start;
    destructor Destroy; override;
  end;

{$IFDEF PSG_ANDROID_LAYOUT}
  {$I AndroidLayout.inc}
{$ENDIF}

procedure TProbe.Start;
var
  Path: UTF8String;
  Font: PTTF_Font;
  IO: PSDL_IOStream;
  Text: PSDL_Surface;
  Color: TSDL_Color;
  Event: TSDL_Event;
begin
  {$IFDEF PSG_ANDROID_LAYOUT}
  if NOT CheckLayout then raise Exception.Create('SDL ABI layout mismatch');
  {$ENDIF}
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create('SDL_Init');
  if NOT SDL_CreateWindowAndRenderer('Native text', 480, 160, 0, @FWindow, @FRenderer) then raise Exception.Create('window');
  FTTF:=TTF_Init;
  if NOT FTTF then raise Exception.Create('TTF_Init');
  Path:='Portable.assets/LiberationSans-Regular.ttf';
  {$IFNDEF ANDROID}
  Path:=UTF8String(SDL_GetBasePath) + Path;
  {$ENDIF}
  IO:=SDL_IOFromFile(PAnsiChar(Path), 'rb');
  if NOT Assigned(IO) then raise Exception.Create('font asset');
  Font:=TTF_OpenFontIO(IO, True, 28);
  if NOT Assigned(Font) then raise Exception.Create('font');
  try
    Color.r:=194;
    Color.g:=242;
    Color.b:=224;
    Color.a:=255;
    Text:=TTF_RenderText_Blended(Font, 'Pascal and SDL', 0, Color);
    if NOT Assigned(Text) then raise Exception.Create('text');
    try
      FTexture:=SDL_CreateTextureFromSurface(FRenderer, Text);
      if NOT Assigned(FTexture) then raise Exception.Create('texture');
    finally
      SDL_DestroySurface(Text);
    end;
  finally
    TTF_CloseFont(Font);
  end;
  Event:=Default(TSDL_Event);
  Event.type_:=SDL_EVENT_USER;
  Event.user.code:=417;
  if NOT SDL_PushEvent(@Event) then raise Exception.Create('event');
  FUntil:=SDL_GetTicks + 800;
end;

destructor TProbe.Destroy;
begin
  if Assigned(FTexture) then SDL_DestroyTexture(FTexture);
  if FTTF then TTF_Quit;
  if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
  if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  inherited;
end;

function PSG_Init(AState: PPointer; ACount: Integer; AArgs: PPAnsiChar): TSDL_AppResult; cdecl;
begin
  {$IFDEF ANDROID}
  if NOT StartAndroidRuntime then Exit(SDL_APP_FAILURE);
  {$ENDIF}
  AState^:=nil;
  try
    AState^:=TProbe.Create;
    TProbe(AState^).Start;
    SDL_Log('PASS: Pascal native text initialized');
    Result:=SDL_APP_CONTINUE;
  except
    SDL_Log('Native text initialization failed');
    Result:=SDL_APP_FAILURE;
  end;
end;

function PSG_Event(AState: Pointer; AEvent: PSDL_Event): TSDL_AppResult; cdecl;
begin
  try
    if (AEvent^.type_ = SDL_EVENT_USER) AND (AEvent^.user.code = 417) then
      TProbe(AState).FReceived:=True;
    if AEvent^.type_ = SDL_EVENT_QUIT then Exit(SDL_APP_SUCCESS);
    Result:=SDL_APP_CONTINUE;
  except
    Result:=SDL_APP_FAILURE;
  end;
end;

function PSG_Frame(AState: Pointer): TSDL_AppResult; cdecl;
var
  Probe: TProbe;
  R: TSDL_FRect;
  W, H: Integer;
begin
  try
    Probe:=TProbe(AState);
    Result:=SDL_APP_FAILURE;
    if NOT SDL_GetCurrentRenderOutputSize(Probe.FRenderer, @W, @H) OR
      NOT SDL_GetTextureSize(Probe.FTexture, @R.w, @R.h) then Exit;
    R.x:=(W - R.w) / 2;
    R.y:=(H - R.h) / 2;
    if NOT SDL_SetRenderDrawColor(Probe.FRenderer, 14, 57, 54, 255) OR
      NOT SDL_RenderClear(Probe.FRenderer) OR NOT SDL_RenderTexture(Probe.FRenderer, Probe.FTexture, nil, @R) OR
      NOT SDL_RenderPresent(Probe.FRenderer) then Exit;
    if SDL_GetTicks < Probe.FUntil then
    begin
      SDL_Delay(12);
      Exit(SDL_APP_CONTINUE);
    end;
    if NOT Probe.FReceived then Exit;
    SDL_Log('PASS: Pascal received the event and presented SDL_ttf text');
    Result:=SDL_APP_SUCCESS;
  except
    Result:=SDL_APP_FAILURE;
  end;
end;

procedure PSG_Quit(AState: Pointer; AResult: TSDL_AppResult); cdecl;
begin
  {$IFDEF ANDROID}
  if NOT Assigned(System.JavaContext) then Exit;
  {$ENDIF}
  try
    TProbe(AState).Free;
    SDL_Log('PASS: native text shutdown');
  except
    SDL_Log('Native text cleanup failed');
  end;
  {$IFDEF ANDROID}
  StopAndroidRuntime;
  {$ENDIF}
end;

exports
  PSG_Init, PSG_Event, PSG_Frame, PSG_Quit;

begin
end.
