program TagsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Tags;

begin
  CheckControlClass(TGuiTagEdit);
  Pass('Tags');
end.
