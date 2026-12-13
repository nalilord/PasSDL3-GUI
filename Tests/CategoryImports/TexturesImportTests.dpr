program TexturesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Textures;

begin
  CheckControlClass(TGuiTextureViewer);
  Pass('Textures');
end.
