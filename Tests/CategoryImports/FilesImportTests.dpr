program FilesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Files;

begin
  CheckControlClass(TGuiFileBrowser);
  Pass('Files');
end.
