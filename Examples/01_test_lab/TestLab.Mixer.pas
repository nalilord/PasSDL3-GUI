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
    FHorizontal, FMultichannel, FDisabledMeter: TGuiVUMeter;
    FAnimate: TGuiToggleSwitch;
    FBorderStyle, FBorderColor, FBarSize, FPalette: TGuiComboBox;
    function AddChoice(const ALabel: String; AX, AY, ALabelWidth, AWidth: Integer;
      const AItems: array of String): TGuiComboBox;
    function AddControl(AClass: TMixerControlClass; AParent: TGuiControl; const ACaption: String;
      AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
    procedure ResetPeaks(Sender: TGuiControl);
    procedure AppearanceChanged(Sender: TGuiControl);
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

function TTestLabMixer.AddChoice(const ALabel: String; AX, AY, ALabelWidth, AWidth: Integer;
  const AItems: array of String): TGuiComboBox;
var
  I: Integer;
begin
  AddControl(TGuiLabel, Self, ALabel, AX, AY, ALabelWidth, 24);
  Result:=TGuiComboBox(AddControl(TGuiComboBox, Self, ALabel, AX + ALabelWidth, AY, AWidth, 24));
  for I:=Low(AItems) to High(AItems) do Result.AddItem(AItems[I]);
  Result.SelectedIndex:=0;
  Result.OnSelect:=AppearanceChanged;
end;

constructor TTestLabMixer.Create;
var
  Strip: TGuiControl;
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
    FMeters[I].ShowLimiter:=True;
    if I = 1 then FMeters[I].LimiterDecibels:=-16;
    FMeters[I].SetLevel(0, -1 - I * 15);
    FMeters[I].SetLevel(1, -8 - I * 13);
    AddControl(TGuiLabel, Strip, 'Gain', 12, 414, 44, 22).StyleClass:='Muted';
    AddControl(TGuiLabel, Strip, 'L / R', 100, 414, 34, 22).StyleClass:='Muted';
  end;
  AddControl(TGuiLabel, Self, 'Stereo / continuous', 370, 14, 550, 22).FontName:='inspector-heading';
  FHorizontal:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Horizontal meter', 370, 46, 566, 64));
  FHorizontal.Orientation:=goHorizontal;
  FHorizontal.SegmentCount:=0;
  FHorizontal.ShowLimiter:=True;
  FHorizontal.LimiterDecibels:=-12;
  FHorizontal.Levels[0]:=-12;
  FHorizontal.Levels[1]:=-16;
  AddControl(TGuiLabel, Self, 'Four channels / peak hold + clip latch', 370, 158, 380, 22).FontName:='inspector-heading';
  FMultichannel:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Four channels', 370, 190, 112, 230));
  FMultichannel.ChannelCount:=4;
  FMultichannel.ShowLimiter:=True;
  FMultichannel.LimiterDecibels:=-24;
  for I:=0 to 3 do FMultichannel.Levels[I]:=-24 - I * 4;
  AddControl(TGuiLabel, Self, 'Range: -60 to 0 dB', 502, 222, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Warning: -12 dB', 502, 248, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Critical: -3 dB', 502, 274, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Peak hold: 1 second', 502, 300, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Clip light: latched', 502, 326, 200, 22).StyleClass:='Muted';
  AddControl(TGuiLabel, Self, 'Disabled', 716, 158, 196, 22).FontName:='inspector-heading';
  FDisabledMeter:=TGuiVUMeter(AddControl(TGuiVUMeter, Self, 'Disabled meter', 716, 190, 76, 230));
  FDisabledMeter.Levels[0]:=-9;
  FDisabledMeter.Levels[1]:=-18;
  FDisabledMeter.Enabled:=False;
  FBarSize:=AddChoice('Bar size', 370, 120, 60, 142, ['Auto', 'Slim', 'Per channel']);
  FPalette:=AddChoice('Bar colors', 600, 120, 72, 152, ['Standard', 'Cool', 'Per channel']);
  FBorderStyle:=AddChoice('Clip border', 502, 356, 76, 126, ['None', 'Rectangle', 'Rounded']);
  FBorderColor:=AddChoice('Border color', 502, 388, 76, 126, ['Theme', 'Black', 'Silver']);
  FAnimate:=TGuiToggleSwitch(AddControl(TGuiToggleSwitch, Self, 'Animate simulated levels', 370, 442, 310, 26));
  FAnimate.Checked:=True;
  AddControl(TGuiButton, Self, 'Reset peaks / clips', 706, 442, 230, 26).OnClick:=ResetPeaks;
  AddControl(TGuiLabel, Self, 'Drag from the top or right edge to set a limit. Drag the line back to bypass. Escape cancels.',
    12, 480, 924, 22).StyleClass:='Muted';
end;

procedure TTestLabMixer.UpdateDemo(ATicks: UInt64);
var
  I, Channel: Integer;
  Time, Level: Double;
  procedure Feed(AMeter: TGuiVUMeter; AChannel: Integer; ALevel: Double);
  begin
    if AMeter.LimiterActive then ALevel:=Min(ALevel, AMeter.LimiterDecibels);
    AMeter.SetLevel(AChannel, ALevel);
  end;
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
      Feed(FMeters[I], Channel, Level);
      if I = 1 then Feed(FHorizontal, Channel, Level);
    end;
  end;
  for I:=0 to 3 do
    Feed(FMultichannel, I, -22 + 19 * Sin(Time * 1.8 + I * 0.9) + 5 * Sin(Time * 5.3 + I));
end;

procedure TTestLabMixer.AppearanceChanged(Sender: TGuiControl);
const
  WIDTHS: array[0..3] of Integer = (7, 13, 9, 15);
var
  I: Integer;
  procedure Apply(AMeter: TGuiVUMeter);
  var
    Channel: Integer;
    Colors: TGuiVUChannelColors;
  begin
    AMeter.ClipBorderStyle:=TGuiVUClipBorderStyle(FBorderStyle.SelectedIndex);
    case FBorderColor.SelectedIndex of
      1: AMeter.ClipBorderColor:=GuiColor(0, 0, 0);
      2: AMeter.ClipBorderColor:=GuiColor(181, 190, 200);
    else
      AMeter.ClipBorderColor:=Default(TGuiColor);
    end;
    AMeter.ChannelWidth:=0;
    AMeter.SegmentSize:=0;
    AMeter.PeakThickness:=2;
    AMeter.ClipSize:=4;
    if FBarSize.SelectedIndex = 1 then
    begin
      AMeter.ChannelWidth:=6;
      AMeter.SegmentSize:=4;
      AMeter.PeakThickness:=1;
      AMeter.ClipSize:=3;
    end;
    for Channel:=0 to AMeter.ChannelCount - 1 do
    begin
      if FBarSize.SelectedIndex = 2 then AMeter.ChannelWidths[Channel]:=WIDTHS[Channel MOD 4]
      else AMeter.ChannelWidths[Channel]:=0;
      Colors:=Default(TGuiVUChannelColors);
      if FPalette.SelectedIndex > 0 then
      begin
        Colors.LowColor:=GuiColor(64, 183, 219);
        Colors.WarningColor:=GuiColor(180, 161, 244);
        Colors.CriticalColor:=GuiColor(244, 115, 154);
        Colors.ClipColor:=Colors.CriticalColor;
        if FPalette.SelectedIndex = 2 then
          case Channel MOD 4 of
            1: Colors.LowColor:=GuiColor(121, 205, 132);
            2: Colors.LowColor:=GuiColor(113, 141, 237);
            3: Colors.LowColor:=GuiColor(223, 152, 74);
          end;
      end;
      AMeter.ChannelColors[Channel]:=Colors;
    end;
  end;
begin
  for I:=Low(FMeters) to High(FMeters) do Apply(FMeters[I]);
  Apply(FHorizontal);
  Apply(FMultichannel);
  Apply(FDisabledMeter);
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
