program BreadcrumbImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Breadcrumb;

begin
  CheckControlClass(TGuiBreadcrumb);
  Pass('Breadcrumb');
end.
