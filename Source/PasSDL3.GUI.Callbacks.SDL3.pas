unit PasSDL3.GUI.Callbacks.SDL3;

{ Optional Pascal side of Native/psg_app.h. The SDL main thread owns an
  instance from PSG_Init through PSG_Quit, including a failed Start. }

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SDL3;

type
  TGuiSDL3Application = class
  public
    procedure Start(ACount: Integer; AArgs: PPAnsiChar); virtual; abstract;
    function HandleEvent(const AEvent: TSDL_Event): TSDL_AppResult; virtual; abstract;
    function Frame: TSDL_AppResult; virtual; abstract;
  end;

  TGuiSDL3ApplicationClass = class of TGuiSDL3Application;

function GuiStartSDLApp(AApplication: TGuiSDL3ApplicationClass; AState: PPointer;
  ACount: Integer; AArgs: PPAnsiChar): TSDL_AppResult;
function GuiDispatchSDLEvent(AState: Pointer; AEvent: PSDL_Event): TSDL_AppResult;
function GuiIterateSDLApp(AState: Pointer): TSDL_AppResult;
procedure GuiQuitSDLApp(AState: Pointer; AResult: TSDL_AppResult);

implementation

uses
  SysUtils;

procedure LogFailure(const AStage: String);
var
  Detail: UTF8String;
begin
  { No exceptions, including failures while logging, may cross the C ABI.
    Escape format markers instead of depending on platform-specific varargs. }
  try
    Detail:='PSG ' + UTF8String(AStage) + ' failed';
    if ExceptObject IS Exception then
      Detail:=Detail + ': ' + UTF8String(StringReplace(Exception(ExceptObject).Message, '%', '%%', [rfReplaceAll]));
    SDL_Log(PAnsiChar(Detail));
  except
    SDL_Log('PSG callback failed');
  end;
end;

function GuiStartSDLApp(AApplication: TGuiSDL3ApplicationClass; AState: PPointer;
  ACount: Integer; AArgs: PPAnsiChar): TSDL_AppResult;
begin
  if NOT Assigned(AState) then Exit(SDL_APP_FAILURE);
  AState^:=nil;
  try
    AState^:=AApplication.Create;
    TGuiSDL3Application(AState^).Start(ACount, AArgs);
    Result:=SDL_APP_CONTINUE;
  except
    LogFailure('startup');
    Result:=SDL_APP_FAILURE;
  end;
end;

function GuiDispatchSDLEvent(AState: Pointer; AEvent: PSDL_Event): TSDL_AppResult;
begin
  if NOT Assigned(AState) OR NOT Assigned(AEvent) then Exit(SDL_APP_FAILURE);
  try
    Result:=TGuiSDL3Application(AState).HandleEvent(AEvent^);
  except
    LogFailure('event');
    Result:=SDL_APP_FAILURE;
  end;
end;

function GuiIterateSDLApp(AState: Pointer): TSDL_AppResult;
begin
  if NOT Assigned(AState) then Exit(SDL_APP_FAILURE);
  try
    Result:=TGuiSDL3Application(AState).Frame;
  except
    LogFailure('frame');
    Result:=SDL_APP_FAILURE;
  end;
end;

procedure GuiQuitSDLApp(AState: Pointer; AResult: TSDL_AppResult);
begin
  try
    TGuiSDL3Application(AState).Free;
  except
    LogFailure('cleanup');
  end;
end;

end.
