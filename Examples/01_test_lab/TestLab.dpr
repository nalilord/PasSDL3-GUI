program TestLab;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils,
  {$IFNDEF FPC}
  PasSDL3.GUI.Loader.DOM,
  {$ENDIF}
  TestLab.App;

var
  App: TTestLab;
begin
  try
    App:=TTestLab.Create;
    try
      if NOT App.Run then ExitCode:=1;
    finally
      App.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln('TEST LAB ERROR: ', E.ClassName, ': ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
