program FormDesigner;

{$APPTYPE GUI}
{ Compiled from FormDesigner.rc. Windows and SDL take the icon from here. }
{$R FormDesigner.res}

uses
  SysUtils, Winapi.ActiveX, SDL3, FormDesigner.App;

procedure Start;
var
  App: TFormDesigner;
begin
  { The XML loader uses COM. File dialogs call back from their own thread. }
  IsMultiThread:=True;
  CoInitialize(nil);
  try
    if NOT SDL_Init(SDL_INIT_VIDEO) then
      raise Exception.Create(String(SDL_GetError));
    try
      App:=TFormDesigner.Create;
      try
        App.Run;
      finally
        App.Free;
      end;
    finally
      SDL_Quit;
    end;
  finally
    CoUninitialize;
  end;
end;

begin
  try
    Start;
  except
    on E: Exception do
    begin
      DesignerLog('FAIL: ' + E.ClassName + ': ' + E.Message);
      if NOT FindCmdLineSwitch('self-test') then
        SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, 'Form Designer', PAnsiChar(UTF8String(E.Message)), nil);
      ExitCode:=1;
    end;
  end;
end.
