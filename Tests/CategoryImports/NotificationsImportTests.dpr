program NotificationsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Notifications;

begin
  CheckControlClass(TGuiNotificationCenter);
  Pass('Notifications');
end.
