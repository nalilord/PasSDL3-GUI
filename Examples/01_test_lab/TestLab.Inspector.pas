unit TestLab.Inspector;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TInspectorControlClass = class of TGuiControl;

  TStudioInspector = class(TGuiPanel)
  private
    FSliders: array[0..3] of TGuiSlider;
    FValues: array[0..3] of TGuiEdit;
    function AddControl(AClass: TInspectorControlClass; AParent: TGuiControl;
      const ACaption: String; AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
    procedure AddLabel(AParent: TGuiControl; const ACaption: String;
      AX, AY, AWidth: TGuiFloat; AAlign: TGuiHorizontalTextAlign = ghtaLeft);
    procedure AddSection(AParent: TGuiControl; const ACaption: String; AY, AWidth: TGuiFloat);
    function AddField(AParent: TGuiControl; const ACaption, AValue: String; AY: TGuiFloat): TGuiEdit;
    procedure SliderChanged(Sender: TGuiControl);
    procedure ValueSubmitted(Sender: TGuiControl);
    procedure ResetClicked(Sender: TGuiControl);
  public
    constructor Create; override;
  end;

implementation

uses
  PasSDL3.GUI.Renderer.Canvas;

type
  TInspectorResetButton = class(TGuiButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

function InspectorFormat: TFormatSettings;
begin
  Result:=FormatSettings;
  Result.DecimalSeparator:='.';
end;

procedure TInspectorResetButton.PaintSelf(ACanvas: TGuiCanvas);
var
  Center, Previous, Next: TGuiPoint;
  Color: TGuiColor;
  I: Integer;
  Angle: Double;
begin
  inherited PaintSelf(ACanvas);
  Center:=GuiPoint(AbsoluteBounds.Left + Bounds.Width / 2, AbsoluteBounds.Top + Bounds.Height / 2);
  Color:=Style.DisabledTextColor;
  if Enabled AND Hovered then Color:=Style.TextColor;
  Previous:=GuiPoint(Center.X - 5, Center.Y);
  for I:=1 to 18 do
  begin
    Angle:=Pi + I * (Pi * 1.65 / 18);
    Next:=GuiPoint(Center.X + Cos(Angle) * 5, Center.Y + Sin(Angle) * 5);
    ACanvas.DrawLine(Previous, Next, 1, Color);
    Previous:=Next;
  end;
  ACanvas.DrawLine(GuiPoint(Center.X - 5, Center.Y - 4), GuiPoint(Center.X - 5, Center.Y), 1, Color);
  ACanvas.DrawLine(GuiPoint(Center.X - 5, Center.Y), GuiPoint(Center.X - 1, Center.Y), 1, Color);
end;

function TStudioInspector.AddControl(AClass: TInspectorControlClass; AParent: TGuiControl;
  const ACaption: String; AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
begin
  Result:=AClass.Create;
  Result.Name:='Inspector ' + ACaption;
  Result.Caption:=ACaption;
  Result.FontName:='inspector';
  Result.Bounds:=GuiRect(AX, AY, AWidth, AHeight);
  AParent.Add(Result);
end;

procedure TStudioInspector.AddLabel(AParent: TGuiControl; const ACaption: String;
  AX, AY, AWidth: TGuiFloat; AAlign: TGuiHorizontalTextAlign);
begin
  AddControl(TGuiLabel, AParent, ACaption, AX, AY, AWidth, 20).TextHorizontalAlign:=AAlign;
end;

procedure TStudioInspector.AddSection(AParent: TGuiControl; const ACaption: String; AY, AWidth: TGuiFloat);
begin
  AddControl(TGuiSeparator, AParent, '', 0, AY, AWidth, 1);
  AddControl(TGuiLabel, AParent, ACaption, 16, AY + 6, AWidth - 32, 20).FontName:='inspector-heading';
end;

function TStudioInspector.AddField(AParent: TGuiControl; const ACaption, AValue: String; AY: TGuiFloat): TGuiEdit;
begin
  AddLabel(AParent, ACaption, 16, AY, 104, ghtaRight);
  Result:=TGuiEdit(AddControl(TGuiEdit, AParent, ACaption, 132, AY, 290, 20));
  Result.Text:=AValue;
end;

constructor TStudioInspector.Create;
const
  PARAMETER_NAMES: array[0..3] of String = ('Rotation Angle', 'Pitch', 'Yaw', 'Opacity');
  FIELD_NAMES: array[0..7] of String = ('Timecode', 'Date Created', 'Camera', 'Reel', 'Scene', 'Shot', 'Take', 'Name');
var
  Left, Right, Content: TGuiControl;
  Scroll: TGuiScrollBox;
  Edit: TGuiEdit;
  Button: TGuiSpeedButton;
  Reset: TGuiButton;
  Combo: TGuiComboBox;
  Memo: TGuiMemo;
  Range: TGuiRangeSlider;
  I: Integer;
  Y: TGuiFloat;
begin
  inherited Create;
  Name:='Studio inspector';
  Bounds:=GuiRect(18, 88, 962, 510);
  Left:=AddControl(TGuiPanel, Self, 'Transform panel', 0, 0, 438, 510);
  AddSection(Left, 'Transform', 0, 438);
  AddLabel(Left, 'Zoom', 16, 36, 104, ghtaRight);
  AddLabel(Left, 'Position', 16, 62, 104, ghtaRight);
  for I:=0 to 1 do
  begin
    AddLabel(Left, 'X', 130, 36 + I * 26, 18);
    AddLabel(Left, 'Y', 266, 36 + I * 26, 18);
    Edit:=TGuiEdit(AddControl(TGuiEdit, Left, 'X', 150, 36 + I * 26, 66, 20));
    Edit.Text:=FormatFloat('0.000', 1 - I, InspectorFormat);
    Edit.TextHorizontalAlign:=ghtaCenter;
    Edit:=TGuiEdit(AddControl(TGuiEdit, Left, 'Y', 286, 36 + I * 26, 66, 20));
    Edit.Text:=FormatFloat('0.000', 1 - I, InspectorFormat);
    Edit.TextHorizontalAlign:=ghtaCenter;
  end;
  for I:=0 to 3 do
  begin
    Y:=88 + I * 26;
    AddLabel(Left, PARAMETER_NAMES[I], 16, Y, 104, ghtaRight);
    FSliders[I]:=TGuiSlider(AddControl(TGuiSlider, Left, PARAMETER_NAMES[I], 128, Y, 146, 20));
    FSliders[I].MinValue:=-180;
    FSliders[I].MaxValue:=180;
    FSliders[I].Value:=0;
    if I = 3 then
    begin
      FSliders[I].MinValue:=0;
      FSliders[I].MaxValue:=100;
      FSliders[I].Value:=100;
    end;
    FSliders[I].Tag:=I;
    FValues[I]:=TGuiEdit(AddControl(TGuiEdit, Left, PARAMETER_NAMES[I] + ' value', 286, Y, 66, 20));
    FValues[I].TextHorizontalAlign:=ghtaCenter;
    FValues[I].Tag:=I;
    FValues[I].OnSubmit:=ValueSubmitted;
    FSliders[I].OnChange:=SliderChanged;
    SliderChanged(FSliders[I]);
    Reset:=TGuiButton(AddControl(TInspectorResetButton, Left, '', 396, Y, 24, 20));
    Reset.StyleClass:='Quiet';
    Reset.Tag:=I;
    Reset.Hint:='Reset ' + PARAMETER_NAMES[I];
    Reset.OnClick:=ResetClicked;
  end;
  AddSection(Left, 'Range & playback', 204, 438);
  AddLabel(Left, 'In / Out', 16, 242, 104, ghtaRight);
  Range:=TGuiRangeSlider(AddControl(TGuiRangeSlider, Left, 'Playback range', 128, 242, 224, 22));
  Range.Padding:=GuiBoxLTRB(8, 4, 8, 4);
  Range.SetValues(20, 80);
  AddLabel(Left, 'Quality', 16, 274, 104, ghtaRight);
  Combo:=TGuiComboBox(AddControl(TGuiComboBox, Left, 'Preview quality', 132, 274, 220, 22));
  Combo.AddItem('Full resolution');
  Combo.AddItem('Half resolution');
  Combo.AddItem('Quarter resolution');
  Combo.SelectedIndex:=0;
  AddSection(Left, 'Control states', 320, 438);
  Edit:=AddField(Left, 'Editable', 'Select and edit this text', 354);
  Edit:=AddField(Left, 'Read only', '1920 x 1080', 380);
  Edit.ReadOnly:=True;
  Edit:=AddField(Left, 'Disabled', 'Unavailable', 406);
  Edit.Enabled:=False;
  AddLabel(Left, 'Drag a dot, edit its value + Enter, or reset.', 16, 450, 406);
  AddLabel(Left, 'Tab shows focus. The full slider row accepts clicks.', 16, 472, 406);

  Right:=AddControl(TGuiPanel, Self, 'File inspector', 454, 0, 508, 510);
  AddSection(Right, 'File / Inspector', 0, 508);
  Scroll:=TGuiScrollBox(AddControl(TGuiScrollBox, Right, 'Inspector scrolling', 0, 32, 508, 478));
  Content:=AddControl(TGuiPanel, Scroll, 'Metadata content', 0, 0, 488, 820);
  AddLabel(Content, 'Morning light - Camera A', 16, 8, 400);
  AddControl(TGuiLabel, Content, 'H.264 High L4.2     60 fps     1920 x 1080', 16, 32, 420, 20).StyleClass:='Muted';
  AddSection(Content, 'Metadata', 66, 488);
  for I:=0 to 7 do
  begin
    Edit:=AddField(Content, FIELD_NAMES[I], '', 106 + I * 26);
    case I of
      0: Edit.Text:='00:00:11:25';
      1: Edit.Text:='2026-10-25';
      2: Edit.Text:='Camera A';
      7: Edit.Text:='Morning light';
    end;
  end;
  AddLabel(Content, 'Tag', 16, 320, 104, ghtaRight);
  for I:=0 to 2 do
  begin
    Button:=TGuiSpeedButton(AddControl(TGuiSpeedButton, Content, '', 132 + I * 97, 320, 97, 20));
    Button.GroupIndex:=20;
    case I of
      0: Button.Caption:='Good take';
      1: Button.Caption:='Untagged';
      2: Button.Caption:='Rejected';
    end;
    Button.Down:=I = 1;
  end;
  AddLabel(Content, 'Comments', 16, 356, 104, ghtaRight);
  Memo:=TGuiMemo(AddControl(TGuiMemo, Content, 'Clip comments', 132, 356, 290, 66));
  Memo.WordWrap:=True;
  Memo.Text:='A compact inspector made entirely from framework controls.';
  AddSection(Content, 'Audio configuration', 452, 488);
  AddLabel(Content, 'Format', 16, 492, 104, ghtaRight);
  Combo:=TGuiComboBox(AddControl(TGuiComboBox, Content, 'Channel format', 132, 492, 230, 22));
  Combo.AddItem('2 ch. - Stereo');
  Combo.AddItem('1 ch. - Mono');
  for I:=3 to 20 do Combo.AddItem(IntToStr(I) + ' ch. - Discrete');
  Combo.SelectedIndex:=0;
  AddField(Content, 'Left', 'Channel 1', 526);
  AddField(Content, 'Right', 'Channel 2', 552);
  AddSection(Content, 'Delivery', 608, 488);
  AddField(Content, 'Codec', 'H.264', 648);
  AddField(Content, 'Bit rate', '12000 kb/s', 674);
  AddField(Content, 'Frame rate', '60.000', 700);
  AddField(Content, 'Duration', '00:01:23:43', 726);
end;

procedure TStudioInspector.SliderChanged(Sender: TGuiControl);
begin
  FValues[Sender.Tag].Text:=FormatFloat('0.000', FSliders[Sender.Tag].Value, InspectorFormat);
end;

procedure TStudioInspector.ValueSubmitted(Sender: TGuiControl);
var
  Value: Double;
begin
  if TryStrToFloat(FValues[Sender.Tag].Text, Value, InspectorFormat) AND NOT IsNan(Value) AND NOT IsInfinite(Value) then
    FSliders[Sender.Tag].Value:=EnsureRange(Value, FSliders[Sender.Tag].MinValue, FSliders[Sender.Tag].MaxValue);
  SliderChanged(Sender);
end;

procedure TStudioInspector.ResetClicked(Sender: TGuiControl);
begin
  if Sender.Tag = 3 then FSliders[Sender.Tag].Value:=100
  else FSliders[Sender.Tag].Value:=0;
  SliderChanged(Sender);
end;

end.
