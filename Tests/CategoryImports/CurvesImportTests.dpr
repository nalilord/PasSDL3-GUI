program CurvesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Curves;

begin
  CheckControlClass(TGuiCurveEditor);
  Pass('Curves');
end.
