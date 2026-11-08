unit TestLab.Displays;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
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
