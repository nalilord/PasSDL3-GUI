program DatesImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Dates;

begin
  CheckControlClass(TGuiCalendar);
  CheckControlClass(TGuiDatePicker);
  CheckControlClass(TGuiTimePicker);
  Pass('Dates');
end.
