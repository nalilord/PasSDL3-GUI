program ColorWheelImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.ColorWheel;

begin
  CheckControlClass(TGuiColorWheel);
  Pass('ColorWheel');
end.
