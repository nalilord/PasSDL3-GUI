program PromptsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Prompts;

begin
  CheckControlClass(TGuiMessageDialog);
  CheckControlClass(TGuiInputDialog);
  CheckControlClass(TGuiProgressDialog);
  Pass('Prompts');
end.
