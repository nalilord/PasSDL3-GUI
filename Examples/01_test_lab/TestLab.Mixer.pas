unit TestLab.Mixer;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TMixerControlClass = class of TGuiControl;

  TTestLabMixer = class(TGuiPanel)
  private
    FMeters: array[0..1] of TGuiVUMeter;
    FFaders: array[0..1] of TGuiSlider;
    FMutes: array[0..1] of TGuiSpeedButton;
    FReadouts: array[0..1] of TGuiLabel;
    FHorizontal, FMultichannel: TGuiVUMeter;
    FAnimate: TGuiToggleSwitch;
    function AddControl(AClass: TMixerControlClass; AParent: TGuiControl; const ACaption: String;
      AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
    procedure ResetPeaks(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure UpdateDemo(ATicks: UInt64);
  end;

implementation

function TTestLabMixer.AddControl(AClass: TMixerControlClass; AParent: TGuiControl; const ACaption: String;
  AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
begin
  Result:=AClass.Create;
  Result.Name:='Mixer ' + ACaption;
  Result.Caption:=ACaption;
  Result.FontName:='inspector';
  Result.Bounds:=GuiRect(AX, AY, AWidth, AHeight);
  AParent.Add(Result);
end;

constructor TTestLabMixer.Create;
var
  Strip: TGuiControl;
  Disabled: TGuiVUMeter;
  I: Integer;
begin
  inherited Create;
  Name:='VU mixer gallery';
  Bounds:=GuiRect(18, 88, 962, 510);
  for I:=0 to 1 do
  begin
    Strip:=AddControl(TGuiPanel, Self, 'Channel strip', 12 + I * 164, 12, 152, 456);
    if I = 0 then AddControl(TGuiLabel, Strip, 'A1 / Stereo', 12, 10, 128, 22).FontName:='inspector-heading'
    else AddControl(TGuiLabel, Strip, 'Bus 1 / Stereo', 12, 10, 128, 22).FontName:='inspector-heading';
    FMutes[I]:=TGuiSpeedButton(AddControl(TGuiSpeedButton, Strip, 'M', 12, 42, 24, 20));
    FMutes[I].Checkable:=True;
    FMutes[I].Hint:='Mute this simulated channel';
    FReadouts[I]:=TGuiLabel(AddControl(TGuiLabel, Strip, '0.0 dB', 50, 42, 86, 20));
    FFaders[I]:=TGuiSlider(AddControl(TGuiSlider, Strip, 'Gain', 12, 78, 26, 324));
    FFaders[I].Orientation:=goVertical;
    FFaders[I].MinValue:=-60;
    FFaders[I].MaxValue:=6;
    FFaders[I].Value:=0;
    FMeters[I]:=TGuiVUMeter(AddControl(TGuiVUMeter, Strip, 'Stereo levels', 70, 78, 64, 324));
    FMeters[I].SetLevel(0, -1 - I * 3);
    FMeters[I].SetLevel(1, -8 - I * 2);
    AddControl(TGuiLabel, Strip, 'Gain', 12, 414, 44, 22).StyleClass:='Muted';
    AddControl(TGuiLabel, Strip, 'L / R', 100, 414, 34, 22).StyleClass:='Muted';
  end;
  AddControl(TGuiLabel, Self, 'Horizontal / stereo', 370, 14, 550, 22).FontName:='inspector-heading';
  FHorizontal:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Horizontal meter', 370, 46, 566, 92));
  FHorizontal.Orientation:=goHorizontal;
  FHorizontal.Levels[0]:=-8;
  FHorizontal.Levels[1]:=-16;
  AddControl(TGuiLabel, Self, 'Four channels / peak hold + clip latch', 370, 158, 380, 22).FontName:='inspector-heading';
  FMultichannel:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Four channels', 370, 190, 112, 230));
  FMultichannel.ChannelCount:=4;
  for I:=0 to 3 do FMultichannel.Levels[I]:=-5 - I * 8;
  AddControl(TGuiLabel, Self, 'Range: -60 to 0 dB', 502, 222, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Warning: -12 dB', 502, 248, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Critical: -3 dB', 502, 274, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Peak hold: 1 second', 502, 300, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Clip light: latched', 502, 326, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Disabled', 716, 158, 196, 22).FontName:='inspector-heading';
  Disabled:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Disabled meter', 716, 190, 76, 230));
  Disabled.Levels[0]:=-9;
  Disabled.Levels[1]:=-18;
  Disabled.Enabled:=False;
  FAnimate:=TGuiToggleSwitch(AddControl(TGuiToggleSwitch, Self, 'Animate simulated levels', 370, 442, 310, 26));
  FAnimate.Checked:=True;
  AddControl(TGuiButton, Self, 'Reset peaks / clips', 706, 442, 230, 26).OnClick:=ResetPeaks;
  AddControl(TGuiLabel, Self, 'Demo signal only - feed your own dB or linear amplitude levels from the UI thread.',
    12, 480, 924, 22).StyleClass:='Muted';
end;

procedure TTestLabMixer.UpdateDemo(ATicks: UInt64);
var
  I, Channel: Integer;
  Time, Level: Double;
begin
  if NOT FAnimate.Checked then Exit;
  Time:=(ATicks MOD 60000) / 1000;
  for I:=0 to 1 do
  begin
    FReadouts[I].Caption:=FormatFloat('0.0', FFaders[I].Value) + ' dB';
    for Channel:=0 to 1 do
    begin
      Level:=-21 + 12 * Sin(Time * 2.7 + I + Channel * 0.8) + 6 * Sin(Time * 7.1 + Channel) + FFaders[I].Value;
      if FMutes[I].Down then Level:=-60;
      FMeters[I].SetLevel(Channel, Level);
      if I = 1 then FHorizontal.SetLevel(Channel, Level);
    end;
  end;
  for I:=0 to 3 do
    FMultichannel.SetLevel(I, -22 + 19 * Sin(Time * 1.8 + I * 0.9) + 5 * Sin(Time * 5.3 + I));
end;

procedure TTestLabMixer.ResetPeaks(Sender: TGuiControl);
var
  I: Integer;
begin
  for I:=0 to 1 do FMeters[I].ResetPeaks;
  FHorizontal.ResetPeaks;
  FMultichannel.ResetPeaks;
end;

end.
