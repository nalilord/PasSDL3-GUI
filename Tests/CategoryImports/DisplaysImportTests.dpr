program DisplaysImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Displays;

begin
  CheckControlClass(TGuiLEDMatrix);
  CheckControlClass(TGuiSegmentDisplay);
  Pass('Displays');
end.
