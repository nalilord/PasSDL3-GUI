program GameImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Game;

begin
  CheckControlClass(TGuiRadialMenu);
  CheckControlClass(TGuiInventoryGrid);
  CheckControlClass(TGuiCarousel);
  CheckControlClass(TGuiDialogueChoices);
  CheckControlClass(TGuiVirtualJoystick);
  Pass('Game');
end.
