program SearchImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Search;

begin
  CheckControlClass(TGuiSearchEdit);
  Pass('Search');
end.
