program PlotsImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport, PasSDL3.GUI.Controls.Plots;

begin
  CheckControlClass(TGuiPlot);
  CheckControlClass(TGuiMeterBank);
  CheckControlClass(TGuiHistogram);
  CheckControlClass(TGuiSparkline);
  Pass('Plots');
end.
