program KeyframesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Keyframes;

begin
  CheckControlClass(TGuiKeyframeEditor);
  Pass('Keyframes');
end.
