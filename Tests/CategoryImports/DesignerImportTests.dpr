program DesignerImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Designer;

begin
  CheckControlClass(TGuiDesignerSurface);
  Pass('Designer');
end.
