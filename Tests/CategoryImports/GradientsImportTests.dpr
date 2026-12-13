program GradientsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Gradients;

begin
  CheckControlClass(TGuiGradientEditor);
  Pass('Gradients');
end.
