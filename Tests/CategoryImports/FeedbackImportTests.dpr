program FeedbackImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Feedback;

begin
  CheckControlClass(TGuiRichToolTip);
  CheckControlClass(TGuiStatusIndicator);
  Pass('Feedback');
end.
