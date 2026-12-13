program DataGridImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.DataGrid;

begin
  CheckControlClass(TGuiDataGrid);
  Pass('DataGrid');
end.
