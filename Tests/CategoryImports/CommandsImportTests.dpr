program CommandsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Commands;

begin
  CheckControlClass(TGuiCommandPalette);
  Pass('Commands');
end.
