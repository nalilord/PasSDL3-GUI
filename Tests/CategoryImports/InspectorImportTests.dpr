program InspectorImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Inspector;

begin
  CheckControlClass(TGuiPropertyInspector);
  Pass('Inspector');
end.
