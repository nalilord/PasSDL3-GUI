program RichTextImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.RichText;

begin
  CheckControlClass(TGuiRichText);
  Pass('RichText');
end.
