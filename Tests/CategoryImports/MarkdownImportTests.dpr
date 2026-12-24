program MarkdownImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Markdown;

begin
  CheckControlClass(TGuiMarkdown);
  Pass('Markdown');
end.
