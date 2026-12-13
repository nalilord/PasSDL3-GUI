program ConsoleImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Console;

begin
  CheckControlClass(TGuiConsole);
  CheckControlClass(TGuiLogView);
  Pass('Console');
end.
