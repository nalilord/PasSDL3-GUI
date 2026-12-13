program ChatImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Chat;

begin
  CheckControlClass(TGuiChatBox);
  Pass('Chat');
end.
