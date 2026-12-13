program HotkeysImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Hotkeys;

begin
  CheckControlClass(TGuiHotkeyEdit);
  Pass('Hotkeys');
end.
