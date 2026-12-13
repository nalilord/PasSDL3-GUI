unit TestLab.Creative;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, TestLab.Editors;

type
  TTestLabAnimation = class(TGuiPanel)
  private
    FKeys: TGuiKeyframeEditor;
    FTimeline: TGuiTimeline;
    FModes: TGuiSegmentedButton;
    FStatus: TGuiLabel;
    FSync: Boolean;
    procedure Seek(Sender: TGuiControl);
    procedure UpdateInfo(Sender: TGuiControl);
    procedure ApplyMode(Sender: TGuiControl);
  public
    constructor Create; override;
    property Keys: TGuiKeyframeEditor read FKeys;
    property Timeline: TGuiTimeline read FTimeline;
  end;

  TTestLabAudio = class(TGuiPanel)
  private
    FWave: TGuiWaveform;
    FPan: TGuiPanControl;
    FPanText, FStatus: TGuiLabel;
    FTimeline: TGuiTimeline;
    procedure Seek(Sender: TGuiControl);
    procedure UpdateInfo(Sender: TGuiControl);
    procedure ResetZoom(Sender: TGuiControl);
  public
    constructor Create; override;
    property Wave: TGuiWaveform read FWave;
    property Pan: TGuiPanControl read FPan;
    property Timeline: TGuiTimeline read FTimeline;
  end;

  TTestLabGrading = class(TGuiPanel)
  private
    FWheel: TGuiColorWheel;
    FPad: TGuiXYPad;
    FGradient: TGuiGradientEditor;
    FColorLabel, FPadLabel, FStop: TGuiLabel;
    FSync: Boolean;
    procedure UpdateInfo(Sender: TGuiControl);
    procedure SelectStop(Sender: TGuiControl);
    procedure SetSnap(Sender: TGuiControl);
  public
    constructor Create; override;
    property Wheel: TGuiColorWheel read FWheel;
    property Pad: TGuiXYPad read FPad;
    property Gradient: TGuiGradientEditor read FGradient;
  end;

implementation

function DemoTimeline(AParent: TGuiControl; Y: Integer; AAudio: Boolean): TGuiTimeline;
var Track: TGuiTimelineTrack;
begin
  Result:=TGuiTimeline.Create;
  Result.Bounds:=GuiRect(12, Y, 948, 104);
  Result.Duration:=10000;
  Result.TrackHeaderWidth:=156;
  Result.FontName:='inspector';
  Result.PixelsPerSecond:=77.8;
  if AAudio then
  begin
    Track:=Result.AddTrack('A1', gtkAudio);
    Result.AddItem(Track, 'Music bed', 0, 10000);
  end
  else
  begin
    Track:=Result.AddTrack('V1', gtkVideo);
    Result.AddItem(Track, 'Northern Lights   /   Opening title', 0, 10000);
  end;
  Result.SetTrackHeight(Track, 58);
  Result.ReadOnly:=True;
  AParent.Add(Result);
end;

constructor TTestLabAnimation.Create;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  FTimeline:=DemoTimeline(Self, 10, False);
  FKeys:=TGuiKeyframeEditor.Create;
  FKeys.Bounds:=GuiRect(12, 122, 948, 316);
  FKeys.AddTrack('Opacity');
  FKeys.AddTrack('Scale');
  FKeys.AddTrack('Position Y');
  FKeys.AddKey(0, 0, 0);
  FKeys.AddKey(0, 1800, 0.84);
  FKeys.AddKey(0, 4500, 0.52);
  FKeys.AddKey(0, 7200, 1, gciLinear);
  FKeys.AddKey(0, 9800, 0.15);
  FKeys.AddKey(1, 0, 0.2);
  FKeys.AddKey(1, 5700, 0.65);
  FKeys.AddKey(1, 9000, 0.93);
  FKeys.AddKey(2, 600, 0.25, gciHold);
  FKeys.AddKey(2, 3000, 0.75);
  FKeys.AddKey(2, 8200, 0.45);
  FKeys.SelectKey(0, 2);
  Add(FKeys);
  FModes:=TGuiSegmentedButton.Create;
  FModes.AddItem('Hold');
  FModes.AddItem('Linear');
  FModes.AddItem('Bezier');
  FModes.Bounds:=GuiRect(12, 454, 296, 32);
  FModes.OnChange:=ApplyMode;
  Add(FModes);
  FStatus:=DemoLabel(Self, '', 332, 456, 620);
  FKeys.OnSelect:=UpdateInfo;
  FKeys.OnChange:=UpdateInfo;
  FKeys.OnSeek:=Seek;
  FTimeline.OnPlayheadChanged:=Seek;
  FKeys.PlayheadTime:=3200;
end;

procedure TTestLabAnimation.Seek(Sender: TGuiControl);
begin
  if Sender = FKeys then FTimeline.PlayheadTime:=FKeys.PlayheadTime
  else FKeys.PlayheadTime:=FTimeline.PlayheadTime;
  UpdateInfo(Sender);
end;

procedure TTestLabAnimation.UpdateInfo(Sender: TGuiControl);
var Curve: TGuiCurveEditor;
    I: Integer;
begin
  FSync:=True;
  try
    Curve:=FKeys.Tracks[FKeys.ActiveTrack];
    I:=FKeys.SelectedKey;
    FModes.Enabled:=I >= 0;
    FStatus.Caption:=Curve.Caption + '   /   ' + FormatFloat('0.000', Curve.Evaluate(Curve.PreviewTime));
    if I >= 0 then
    begin
      FModes.SelectedIndex:=Ord(Curve.Points[I].Interpolation);
      FStatus.Caption:=FStatus.Caption + '      Key ' + IntToStr(I + 1) + '   /   ' + IntToStr(FKeys.KeyTime(FKeys.ActiveTrack, I)) + ' ms';
    end;
  finally
    FSync:=False;
  end;
end;

procedure TTestLabAnimation.ApplyMode(Sender: TGuiControl);
begin
  if FSync OR (FKeys.SelectedKey < 0) OR (FModes.SelectedIndex < 0) then Exit;
  FKeys.Tracks[FKeys.ActiveTrack].SetInterpolation(FKeys.SelectedKey, TGuiCurveInterpolation(FModes.SelectedIndex));
end;

constructor TTestLabAudio.Create;
var I: Integer;
    T, A: Double;
    Data: array of Single;
    Button: TGuiButton;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  FTimeline:=DemoTimeline(Self, 10, True);
  FWave:=TGuiWaveform.Create;
  DemoLabel(Self, 'Music bed', 24, 136, 122, True);
  DemoLabel(Self, 'Mono', 24, 166, 122);
  DemoLabel(Self, '48 kHz', 24, 192, 122);
  DemoLabel(Self, '10.000 s', 24, 218, 122);
  FWave.Bounds:=GuiRect(159, 124, 796, 240);
  FWave.FontName:='inspector';
  SetLength(Data, 480000);
  for I:=0 to High(Data) do
  begin
    T:=I / 48000;
    A:=(0.38 + 0.62 * Exp(-6 * Frac(T * 2))) * (0.7 + 0.3 * Sin(T * 4)) * Min(1.0, Min(T * 3, 10 - T));
    Data[I]:=A * (0.56 * Sin(T * 444) + 0.29 * Cos(T * 997) + 0.15 * Sin(T * 3412));
  end;
  FWave.SetSamples(Data, 48000);
  FWave.AddMarker(48000, 'Intro');
  FWave.AddMarker(168000, 'Verse');
  FWave.AddMarker(360000, 'Outro');
  FWave.SelectRange(168000, 288000);
  Add(FWave);
  FStatus:=DemoLabel(Self, '', 16, 372, 700);
  Button:=TGuiButton.Create;
  Button.Caption:='Fit audio';
  Button.Bounds:=GuiRect(834, 372, 124, 30);
  Button.OnClick:=ResetZoom;
  Add(Button);
  DemoLabel(Self, 'Stereo balance', 16, 432, 134, True);
  FPan:=TGuiPanControl.Create;
  FPan.Bounds:=GuiRect(152, 426, 370, 40);
  FPan.OnChange:=UpdateInfo;
  Add(FPan);
  FPanText:=DemoLabel(Self, '', 538, 432, 100);
  DemoLabel(Self, 'Double-click to centre. Alt bypasses the detent.', 654, 432, 300);
  FWave.OnSeek:=Seek;
  FWave.OnSelect:=UpdateInfo;
  FWave.OnMarkersChanged:=UpdateInfo;
  FTimeline.OnPlayheadChanged:=Seek;
  FPan.Value:=-0.26;
  FTimeline.PlayheadTime:=4900;
end;

procedure TTestLabAudio.Seek(Sender: TGuiControl);
begin
  if Sender = FWave then FTimeline.PlayheadTime:=FWave.PlayheadTime
  else if FWave.PlayheadTime <> FTimeline.PlayheadTime then FWave.PlayheadTime:=FTimeline.PlayheadTime;
  UpdateInfo(Sender);
end;

procedure TTestLabAudio.UpdateInfo(Sender: TGuiControl);
begin
  FPanText.Caption:='Centre';
  if FPan.Value < 0 then FPanText.Caption:='L ' + IntToStr(Round(-FPan.Value * 100))
  else if FPan.Value > 0 then FPanText.Caption:='R ' + IntToStr(Round(FPan.Value * 100));
  FStatus.Caption:=FormatFloat('0.000', FWave.PlayheadTime / 1000) + ' s     /     Selection   ' +
    FormatFloat('0.000', (FWave.SelectionEnd - FWave.SelectionStart) / FWave.SampleRate) + ' s     /     ' + IntToStr(FWave.MarkerCount) + ' markers';
end;

procedure TTestLabAudio.ResetZoom(Sender: TGuiControl);
begin
  FWave.SetView(0, FWave.SampleCount);
end;

constructor TTestLabGrading.Create;
var Snap: TGuiCheckBox;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  DemoLabel(Self, 'Colour wheel', 18, 8, 226, True);
  DemoLabel(Self, 'Position', 338, 8, 130, True);
  DemoLabel(Self, 'Selected stop', 658, 8, 220, True);
  FWheel:=TGuiColorWheel.Create;
  FWheel.Bounds:=GuiRect(14, 42, 298, 256);
  Add(FWheel);
  FPad:=TGuiXYPad.Create;
  FPad.Bounds:=GuiRect(334, 42, 296, 256);
  FPad.Value:=GuiPoint(0.625, 0.375);
  Add(FPad);
  Snap:=TGuiCheckBox.Create;
  Snap.Caption:='Snap';
  Snap.Bounds:=GuiRect(538, 6, 90, 30);
  Snap.OnChange:=SetSnap;
  Add(Snap);
  FColorLabel:=DemoLabel(Self, '', 658, 46, 284);
  FPadLabel:=DemoLabel(Self, '', 658, 82, 284);
  FStop:=DemoLabel(Self, '', 658, 118, 284);
  DemoLabel(Self, 'The wheel edits the selected colour.', 658, 176, 288);
  DemoLabel(Self, 'Top handles control opacity.', 658, 206, 288);
  DemoLabel(Self, 'Bottom handles control colour.', 658, 236, 288);
  DemoLabel(Self, 'Delete removes an interior stop.', 658, 266, 288);
  FGradient:=TGuiGradientEditor.Create;
  FGradient.Bounds:=GuiRect(14, 316, 942, 174);
  FGradient.AddColor(0, GuiColor(25, 26, 74));
  FGradient.AddColor(0.24, GuiColor(77, 65, 160));
  FGradient.AddColor(0.62, GuiColor(231, 82, 93), ggmSmooth);
  FGradient.AddColor(1, GuiColor(254, 211, 105));
  FGradient.AddOpacity(0, 64);
  FGradient.AddOpacity(0.32, 255);
  FGradient.AddOpacity(0.84, 255);
  FGradient.AddOpacity(1, 146);
  FGradient.OnSelect:=SelectStop;
  FGradient.OnChange:=SelectStop;
  FWheel.OnChange:=UpdateInfo;
  FPad.OnChange:=UpdateInfo;
  Add(FGradient);
  FGradient.SelectStop(gglColor, 2);
end;

procedure TTestLabGrading.SetSnap(Sender: TGuiControl);
begin
  FPad.SnapEnabled:=TGuiCheckBox(Sender).Checked;
end;

procedure TTestLabGrading.SelectStop(Sender: TGuiControl);
var Stop: TGuiGradientStop;
begin
  Stop:=FGradient.Stops[FGradient.SelectedLane, FGradient.SelectedIndex];
  if FGradient.SelectedLane = gglColor then
  begin
    FStop.Caption:='Colour';
    if NOT FSync then
    begin
      FSync:=True;
      try
        FWheel.SelectedColor:=Stop.Color;
      finally
        FSync:=False;
      end;
    end;
  end
  else FStop.Caption:='Opacity';
  FStop.Caption:=FStop.Caption + '   /   ' + FormatFloat('0.0', Stop.Position * 100) + '%';
  UpdateInfo(Self);
end;

procedure TTestLabGrading.UpdateInfo(Sender: TGuiControl);
var C: TGuiColor;
begin
  C:=FWheel.SelectedColor;
  FColorLabel.Caption:='RGB   /   ' + IntToStr(C.R) + '   ' + IntToStr(C.G) + '   ' + IntToStr(C.B);
  FPadLabel.Caption:='X   ' + FormatFloat('0.000', FPad.Value.X) + '      Y   ' + FormatFloat('0.000', FPad.Value.Y);
  if (Sender = FWheel) AND (FGradient.SelectedLane = gglColor) AND NOT FSync then
  begin
    FSync:=True;
    try
      FGradient.SetColor(C);
    finally
      FSync:=False;
    end;
  end;
end;

end.
