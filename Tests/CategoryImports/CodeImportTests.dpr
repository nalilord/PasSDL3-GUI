program CodeImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Code;

begin
  CheckControlClass(TGuiCodeEditor);
  Pass('Code');
end.
