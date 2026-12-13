program DockingImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Docking;

begin
  CheckControlClass(TGuiDocumentTabs);
  CheckControlClass(TGuiDockSpace);
  Pass('Docking');
end.
