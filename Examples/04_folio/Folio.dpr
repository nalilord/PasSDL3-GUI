program Folio;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE GUI}
{$ENDIF}

uses
  SysUtils, SDL3, Folio.App;

procedure Start;
var
  App: TFolio;
begin
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    App:=TFolio.Create;
    try
      App.Run;
    finally
      App.Free;
    end;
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
      FolioLog(E.Message);
      if NOT FindCmdLineSwitch('self-test') then
        SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, 'Folio', PAnsiChar(UTF8String(E.Message)), nil);
      ExitCode:=1;
    end;
  end;
end.
