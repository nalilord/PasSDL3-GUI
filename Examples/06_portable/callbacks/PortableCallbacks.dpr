library PortableCallbacks;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  {$IFDEF FPC}cthreads,{$ENDIF}
  {$IFDEF ANDROID}Portable.Android,{$ENDIF}
  SDL3, PasSDL3.GUI.Clipboard.SDL3, PasSDL3.GUI.Callbacks.SDL3, Portable.Callbacks;

function PSG_Init(AState: PPointer; ACount: Integer; AArgs: PPAnsiChar): TSDL_AppResult; cdecl;
begin
  {$IFDEF ANDROID}
  if NOT StartAndroidRuntime then Exit(SDL_APP_FAILURE);
  {$ENDIF}
  Result:=GuiStartSDLApp(TPortableApplication, AState, ACount, AArgs);
end;

{ Define the four exported functions in the library itself. Delphi otherwise
  generates external alias files for Apple linkers which are lost when the
  compiled objects are archived for the native launcher. }
function PSG_Event(AState: Pointer; AEvent: PSDL_Event): TSDL_AppResult; cdecl;
begin
  Result:=GuiDispatchSDLEvent(AState, AEvent);
end;

function PSG_Frame(AState: Pointer): TSDL_AppResult; cdecl;
begin
  Result:=GuiIterateSDLApp(AState);
end;

procedure PSG_Quit(AState: Pointer; AResult: TSDL_AppResult); cdecl;
begin
  {$IFDEF ANDROID}
  if NOT Assigned(System.JavaContext) then Exit;
  {$ENDIF}
  GuiQuitSDLApp(AState, AResult);
  {$IFDEF ANDROID}
  StopAndroidRuntime;
  {$ENDIF}
end;

exports
  PSG_Init, PSG_Event, PSG_Frame, PSG_Quit;

begin
end.
