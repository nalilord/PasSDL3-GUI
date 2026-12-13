program TimecodeImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Timecode;

begin
  CheckControlClass(TGuiTimecodeEdit);
  Pass('Timecode');
end.
