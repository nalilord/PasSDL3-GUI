program FontPickerImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.FontPicker;

begin
  CheckControlClass(TGuiFontPicker);
  Pass('FontPicker');
end.
