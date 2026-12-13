program WaveformImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Waveform;

begin
  CheckControlClass(TGuiWaveform);
  Pass('Waveform');
end.
