program PadsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Pads;

begin
  CheckControlClass(TGuiXYPad);
  CheckControlClass(TGuiPanControl);
  Pass('Pads');
end.
