program TransformsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Transforms;

begin
  CheckControlClass(TGuiVectorEdit);
  CheckControlClass(TGuiTransformEdit);
  CheckControlClass(TGuiAngleEdit);
  Pass('Transforms');
end.
