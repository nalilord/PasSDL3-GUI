unit TestLab.Displays;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TTestLabMatrix = class(TGuiTransparentPanel)
  private
    FDisplay, FTicker: TGuiLEDMatrix;
    FMessage: TGuiEdit;
    FShape, FAlignment: TGuiComboBox;
    FColor: TGuiColorPicker;
    FColumns: TGuiSpinEdit;
    FBrightness, FGlow, FSize, FSpeed: TGuiSlider;
    FInactive, FLamp, FScroll: TGuiCheckBox;
    FStatus: TGuiLabel;
    procedure Changed(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure RestartTicker;
  end;

  TTestLabDisplays = class(TGuiPanel)
  private
    FDisplay: TGuiSegmentDisplay;
    FType: TGuiComboBox;
    FText: TGuiEdit;
    FDigits: TGuiSpinEdit;
    FBrightness: TGuiSlider;
    FInactive, FLamp, FDisabled: TGuiCheckBox;
    FStatus: TGuiLabel;
    procedure Changed(Sender: TGuiControl);
    procedure LabelAt(const AText: String; X, Y, W: Single);
  public
    constructor Create; override;
  end;

implementation

constructor TTestLabMatrix.Create;

  procedure Title(const AText: String; X, Y, W: Integer);
  var L: TGuiLabel;
  begin
    L:=TGuiLabel.Create;
    L.Bounds:=GuiRect(X, Y, W, 20);
    L.FontName:='lab-caption';
    L.StyleClass:='Muted';
    L.Caption:=AText;
    Add(L);
  end;

  function Slider(const AText: String; X: Integer; AMin, AMax, AValue: Single): TGuiSlider;
  begin
    Title(AText, X, 209, 228);
    Result:=TGuiSlider.Create;
    Result.Bounds:=GuiRect(X, 232, 228, 28);
    Result.MinValue:=AMin;
    Result.MaxValue:=AMax;
    Result.Value:=AValue;
    Result.OnChange:=Changed;
    Add(Result);
  end;

  function Toggle(const AText: String; X: Integer; AChecked: Boolean): TGuiCheckBox;
  begin
    Result:=TGuiCheckBox.Create;
    Result.Bounds:=GuiRect(X, 272, 152, 28);
    Result.Caption:=AText;
    Result.FontName:='inspector';
    Result.Checked:=AChecked;
    Result.OnChange:=Changed;
    Add(Result);
  end;

  function Sample(const ATitle, AText: String; X, W, AColumns: Integer; const AColor: TGuiColor; AShape: TGuiLEDShape): TGuiLEDMatrix;
  begin
    Title(ATitle, X, 340, W);
    Result:=TGuiLEDMatrix.Create;
    Result.Bounds:=GuiRect(X, 370, W, 106);
    Result.ColumnCount:=AColumns;
    Result.Text:=AText;
    Result.DotShape:=AShape;
    Result.ActiveColor:=AColor;
    Result.InactiveColor:=GuiMixColor(Result.DisplayColor, AColor, 0.1);
    Add(Result);
  end;

begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 510);
  FDisplay:=TGuiLEDMatrix.Create;
  FDisplay.Bounds:=GuiRect(0, 0, 972, 128);
  FDisplay.ColumnCount:=67;
  FDisplay.Padding:=GuiBoxLTRB(17, 12, 17, 12);
  Add(FDisplay);
  Title('MESSAGE', 0, 140, 370);
  FMessage:=TGuiEdit.Create;
  FMessage.Bounds:=GuiRect(0, 164, 370, 30);
  FMessage.Text:='STUDIO 04';
  FMessage.MaxLength:=256;
  Add(FMessage);
  Title('LED COLOUR', 386, 140, 144);
  FColor:=TGuiColorPicker.Create;
  FColor.Bounds:=GuiRect(386, 164, 144, 30);
  FColor.ShowAlpha:=False;
  FColor.SelectedColor:=FDisplay.ActiveColor;
  Add(FColor);
  Title('SHAPE', 546, 140, 140);
  FShape:=TGuiComboBox.Create;
  FShape.Bounds:=GuiRect(546, 164, 140, 30);
  FShape.AddItem('Round');
  FShape.AddItem('Square');
  FShape.SelectedIndex:=0;
  Add(FShape);
  Title('ALIGNMENT', 702, 140, 140);
  FAlignment:=TGuiComboBox.Create;
  FAlignment.Bounds:=GuiRect(702, 164, 140, 30);
  FAlignment.AddItem('Left');
  FAlignment.AddItem('Centre');
  FAlignment.AddItem('Right');
  FAlignment.SelectedIndex:=1;
  Add(FAlignment);
  Title('COLUMNS', 858, 140, 114);
  FColumns:=TGuiSpinEdit.Create;
  FColumns.Bounds:=GuiRect(858, 164, 114, 30);
  FColumns.MinValue:=5;
  FColumns.MaxValue:=180;
  FColumns.Value:=FDisplay.ColumnCount;
  Add(FColumns);
  FBrightness:=Slider('BRIGHTNESS', 0, 0, 1, FDisplay.Brightness);
  FGlow:=Slider('GLOW', 248, 0, 1, FDisplay.Glow);
  FSize:=Slider('DOT SIZE', 496, 0.2, 1, FDisplay.DotSize);
  FSpeed:=Slider('SCROLL SPEED', 744, 1, 48, FDisplay.ScrollSpeed);
  FInactive:=Toggle('Inactive LEDs', 0, True);
  FLamp:=Toggle('Lamp test', 165, False);
  FScroll:=Toggle('Auto scroll', 300, True);
  FStatus:=TGuiLabel.Create;
  FStatus.Bounds:=GuiRect(462, 272, 510, 28);
  FStatus.FontName:='inspector';
  FStatus.TextHorizontalAlign:=ghtaRight;
  Add(FStatus);
  Sample('RECORDING', String(UTF8Encode(UnicodeString(#$25CF + ' REC'))), 0, 244, 31, GuiColor(255, 74, 73), glsRound);
  Sample('TIMECODE', '01:24:08', 260, 360, 49, GuiColor(76, 234, 177), glsSquare);
  FTicker:=Sample('LIVE TICKER', 'Next up  /  Camera 02  /  Wide shot', 636, 336, 41, GuiColor(88, 194, 255), glsRound);
  FTicker.AutoScroll:=True;
  FTicker.ScrollSpeed:=10;
  FMessage.OnChange:=Changed;
  FShape.OnSelect:=Changed;
  FAlignment.OnSelect:=Changed;
  FColor.OnChange:=Changed;
  FColumns.OnChange:=Changed;
  Changed(Self);
end;

procedure TTestLabMatrix.RestartTicker;
begin
  FTicker.RestartScroll;
end;

procedure TTestLabMatrix.Changed(Sender: TGuiControl);
var State: String;
begin
  FDisplay.Text:=FMessage.Text;
  FDisplay.ActiveColor:=FColor.SelectedColor;
  FDisplay.InactiveColor:=GuiMixColor(FDisplay.DisplayColor, FDisplay.ActiveColor, 0.1);
  FDisplay.ColumnCount:=Round(FColumns.Value);
  FDisplay.DotShape:=TGuiLEDShape(FShape.SelectedIndex);
  FDisplay.TextHorizontalAlign:=TGuiHorizontalTextAlign(FAlignment.SelectedIndex);
  FDisplay.Brightness:=FBrightness.Value;
  FDisplay.Glow:=FGlow.Value;
  FDisplay.DotSize:=FSize.Value;
  FDisplay.ScrollSpeed:=FSpeed.Value;
  FDisplay.ShowInactive:=FInactive.Checked;
  FDisplay.LampTest:=FLamp.Checked;
  FDisplay.AutoScroll:=FScroll.Checked;
  if FDisplay.LampTest then State:='Lamp test'
  else if NOT FDisplay.Overflow then State:='Static'
  else if FDisplay.AutoScroll then State:=Format('Scrolling at %.0f columns/s', [FDisplay.ScrollSpeed])
  else State:='Clipped';
  FStatus.Caption:=Format('%s     /     %d of %d columns     /     %.0f%% brightness',
    [State, FDisplay.TextColumns, FDisplay.ColumnCount, FDisplay.Brightness * 100]);
end;

procedure TTestLabDisplays.LabelAt(const AText: String; X, Y, W: Single);
var LabelControl: TGuiLabel;
begin
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:=AText;
  LabelControl.FontName:='inspector';
  LabelControl.Bounds:=GuiRect(X, Y, W, 24);
  Add(LabelControl);
end;

constructor TTestLabDisplays.Create;
const
  NAMES: array[0..3] of String = ('7 segments / numeric', '9 segments / centre bars',
    '14 segments / alphanumeric', '16 segments / split horizontals');
  SAMPLES: array[0..3] of String = ('-23.5', '12+34', 'STUDIO', 'RESOLVE');
var I, X, Y: Integer;
    Display: TGuiSegmentDisplay;
begin
  inherited;
  Bounds:=GuiRect(18, 86, 972, 510);
  LabelAt('DISPLAY TYPE', 0, 0, 180);
  LabelAt('TEXT', 210, 0, 280);
  LabelAt('CELLS', 524, 0, 80);
  LabelAt('BRIGHTNESS', 650, 0, 250);
  FType:=TGuiComboBox.Create;
  FType.Bounds:=GuiRect(0, 28, 194, 30);
  FType.FontName:='inspector';
  FType.AddItem('7 segments');
  FType.AddItem('9 segments');
  FType.AddItem('14 segments');
  FType.AddItem('16 segments');
  FType.SelectedIndex:=3;
  Add(FType);
  FText:=TGuiEdit.Create;
  FText.Bounds:=GuiRect(210, 28, 296, 30);
  FText.MaxLength:=128;
  FText.Text:='SDL3 GUI';
  Add(FText);
  FDigits:=TGuiSpinEdit.Create;
  FDigits.Bounds:=GuiRect(524, 28, 104, 30);
  FDigits.MinValue:=1;
  FDigits.MaxValue:=24;
  FDigits.Value:=8;
  Add(FDigits);
  FBrightness:=TGuiSlider.Create;
  FBrightness.Bounds:=GuiRect(650, 28, 322, 30);
  FBrightness.MinValue:=0;
  FBrightness.MaxValue:=1;
  FBrightness.Value:=1;
  Add(FBrightness);
  FDisplay:=TGuiSegmentDisplay.Create;
  FDisplay.Bounds:=GuiRect(0, 74, 972, 112);
  FDisplay.DigitCount:=8;
  FDisplay.DisplayType:=gsdSixteen;
  FDisplay.Text:=FText.Text;
  FDisplay.TextHorizontalAlign:=ghtaCenter;
  Add(FDisplay);
  FInactive:=TGuiCheckBox.Create;
  FInactive.Caption:='Inactive segments';
  FInactive.Bounds:=GuiRect(0, 196, 180, 28);
  FInactive.FontName:='inspector';
  FInactive.Checked:=True;
  Add(FInactive);
  FLamp:=TGuiCheckBox.Create;
  FLamp.Caption:='Lamp test';
  FLamp.Bounds:=GuiRect(200, 196, 140, 28);
  FLamp.FontName:='inspector';
  Add(FLamp);
  FDisabled:=TGuiCheckBox.Create;
  FDisabled.Caption:='Disabled';
  FDisabled.Bounds:=GuiRect(360, 196, 140, 28);
  FDisabled.FontName:='inspector';
  Add(FDisabled);
  FStatus:=TGuiLabel.Create;
  FStatus.Bounds:=GuiRect(524, 196, 448, 28);
  FStatus.FontName:='inspector';
  Add(FStatus);
  for I:=0 to 3 do
  begin
    X:=(I MOD 2) * 494;
    Y:=238 + (I DIV 2) * 106;
    LabelAt(NAMES[I], X, Y, 478);
    Display:=TGuiSegmentDisplay.Create;
    Display.Bounds:=GuiRect(X, Y + 26, 478, 72);
    Display.DisplayType:=TGuiSegmentDisplayType(I);
    Display.DigitCount:=Length(SAMPLES[I]);
    if I = 0 then Display.DigitCount:=4;
    Display.Text:=SAMPLES[I];
    Display.TextHorizontalAlign:=ghtaCenter;
    case I of
      0: Display.ActiveColor:=GuiColor(109, 221, 168);
      1: Display.ActiveColor:=GuiColor(244, 190, 78);
      2: Display.ActiveColor:=GuiColor(99, 198, 231);
      3: Display.ActiveColor:=GuiColor(244, 112, 81);
    end;
    Display.InactiveColor:=GuiMixColor(Display.DisplayColor, Display.ActiveColor, 0.08);
    Add(Display);
  end;
  LabelAt('Try 12:34:56, -23.5, or A-Z. A decimal point attaches to its preceding cell; a colon uses one narrow cell.', 0, 458, 972);
  LabelAt('Too much text displays dashes. These displays are drawn from geometry and need no special font or texture.', 0, 484, 972);
  FType.OnSelect:=Changed;
  FText.OnChange:=Changed;
  FDigits.OnChange:=Changed;
  FBrightness.OnChange:=Changed;
  FInactive.OnChange:=Changed;
  FLamp.OnChange:=Changed;
  FDisabled.OnChange:=Changed;
  Changed(Self);
end;

procedure TTestLabDisplays.Changed(Sender: TGuiControl);
begin
  FDisplay.DisplayType:=TGuiSegmentDisplayType(FType.SelectedIndex);
  FDisplay.DigitCount:=Round(FDigits.Value);
  FDisplay.Text:=FText.Text;
  FDisplay.Brightness:=FBrightness.Value;
  FDisplay.ShowInactive:=FInactive.Checked;
  FDisplay.LampTest:=FLamp.Checked;
  FDisplay.Enabled:=NOT FDisabled.Checked;
  if FDisplay.Overflow then FStatus.Caption:='Overflow: increase the cell count to show the whole value.'
  else FStatus.Caption:=Format('%d cells     Brightness %.0f%%', [FDisplay.DigitCount, FDisplay.Brightness * 100]);
end;

end.
