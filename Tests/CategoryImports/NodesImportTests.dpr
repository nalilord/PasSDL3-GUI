program NodesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Nodes;

begin
  CheckControlClass(TGuiNodeEditor);
  Pass('Nodes');
end.
