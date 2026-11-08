program TimelineImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Timeline;

begin
  CheckControlClass(TGuiTimeline);
  Pass('Timeline');
end.
