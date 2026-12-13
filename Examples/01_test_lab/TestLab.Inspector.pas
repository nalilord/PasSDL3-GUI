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
    FValues: array[0..3] of TGuiNumericEdit;
    FMetadata, FAudio: TGuiExpander;
    FAudioFormat: TGuiComboBox;
    FLeftChannel, FRightChannel: TGuiEdit;
    FTagChoice: TGuiSegmentedButton;
    FClipColor: TGuiColorPicker;
    function AddControl(AClass: TInspectorControlClass; AParent: TGuiControl;
      const ACaption: String; AX, AY, AWidth, AHeight: TGuiFloat): TGuiControl;
    procedure AddLabel(AParent: TGuiControl; const ACaption: String;
      AX, AY, AWidth: TGuiFloat; AAlign: TGuiHorizontalTextAlign = ghtaLeft);
    procedure AddSection(AParent: TGuiControl; const ACaption: String; AY, AWidth: TGuiFloat);
    function AddField(AParent: TGuiControl; const ACaption, AValue: String; AY: TGuiFloat): TGuiEdit;
    procedure SliderChanged(Sender: TGuiControl);
    procedure ValueChanged(Sender: TGuiControl);
    procedure ResetClicked(Sender: TGuiControl);
    procedure ResetAudio(Sender: TGuiControl);
  public
    constructor Create; override;
    property Metadata: TGuiExpander read FMetadata;
    property Audio: TGuiExpander read FAudio;
    property AudioFormat: TGuiComboBox read FAudioFormat;
    property TagChoice: TGuiSegmentedButton read FTagChoice;
    property ClipColor: TGuiColorPicker read FClipColor;
    function RotationEdit: TGuiNumericEdit;
    function RotationSlider: TGuiSlider;
  end;

implementation

uses
  PasSDL3.GUI.Renderer.Canvas;

type
  TInspectorResetButton = class(TGuiButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure TInspectorResetButton.PaintSelf(ACanvas: TGuiCanvas);
var
  Ink: TGuiColor;
begin
  inherited PaintSelf(ACanvas);
  Ink:=Style.DisabledTextColor;
  if Enabled AND Hovered then Ink:=Style.TextColor;
  ACanvas.DrawResetArrow(AbsoluteBounds, Ink);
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
  Sections: TGuiTransparentStackPanel;
  Scroll: TGuiScrollBox;
  Edit: TGuiEdit;
  Reset: TGuiButton;
  Combo: TGuiComboBox;
  Memo: TGuiMemo;
  Range: TGuiRangeSlider;
  I: Integer;
  Y: TGuiFloat;

  function AddExpander(const ACaption: String): TGuiExpander;
  begin
    Result:=TGuiExpander(AddControl(TGuiExpander, Sections, ACaption, 0, 0, 488, 32));
    Result.FontName:='inspector-heading';
    Result.Animated:=True;
    Result.Content.Padding:=GuiBoxLTRB(0, 0, 0, 18);
  end;

  procedure AddAxis(const AName: String; AX: TGuiFloat; AZoom: Boolean);
  var
    Field: TGuiNumericEdit;
  begin
    Field:=TGuiNumericEdit(AddControl(TGuiNumericEdit, Left, AName, AX, Y, 80, 20));
    Field.Decimals:=3;
    if AZoom then
    begin
      Field.SetRange(0, 100);
      Field.Increment:=0.01;
      Field.DefaultValue:=1;
    end
    else
    begin
      Field.SetRange(-10000, 10000);
      Field.Decimals:=1;
      Field.Increment:=1;
    end;
    Field.ResetToDefault;
    Field.Hint:='Drag to adjust, Shift for fine steps, double-click to type, Ctrl+click to reset.';
  end;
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
    Y:=36 + I * 26;
    AddAxis('X', 150, I = 0);
    AddAxis('Y', 286, I = 0);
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
    FValues[I]:=TGuiNumericEdit(AddControl(TGuiNumericEdit, Left, PARAMETER_NAMES[I] + ' value', 286, Y, 80, 20));
    FValues[I].SetRange(FSliders[I].MinValue, FSliders[I].MaxValue);
    FValues[I].DefaultValue:=FSliders[I].Value;
    FValues[I].Increment:=0.1;
    if I = 3 then FValues[I].Suffix:='%'
    else FValues[I].Suffix:=String(UTF8Encode(UnicodeString(#$00B0)));
    FValues[I].Tag:=I;
    FValues[I].OnChange:=ValueChanged;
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
  AddLabel(Left, 'Clip colour', 16, 440, 104, ghtaRight);
  FClipColor:=TGuiColorPicker(AddControl(TGuiColorPicker, Left, 'Clip colour', 132, 440, 220, 24));
  FClipColor.SelectedColor:=GuiColor(64, 162, 193);
  AddLabel(Left, 'Click the swatch or type a hex colour and press Enter.', 16, 472, 406);

  Right:=AddControl(TGuiPanel, Self, 'File inspector', 454, 0, 508, 510);
  AddSection(Right, 'File / Inspector', 0, 508);
  Scroll:=TGuiScrollBox(AddControl(TGuiScrollBox, Right, 'Inspector scrolling', 0, 32, 508, 478));
  Sections:=TGuiTransparentStackPanel(AddControl(TGuiTransparentStackPanel, Scroll, 'Sections', 0, 0, 488, 0));
  Sections.Spacing:=0;
  Content:=AddControl(TGuiTransparentPanel, Sections, 'Clip summary', 0, 0, 488, 66);
  AddLabel(Content, 'Morning light - Camera A', 16, 8, 400);
  AddControl(TGuiLabel, Content, 'H.264 High L4.2     60 fps     1920 x 1080', 16, 32, 420, 20).StyleClass:='Muted';
  FMetadata:=AddExpander('Metadata');
  Content:=FMetadata.Content;
  for I:=0 to 7 do
  begin
    Edit:=AddField(Content, FIELD_NAMES[I], '', 8 + I * 26);
    case I of
      0: Edit.Text:='00:00:11:25';
      1: Edit.Text:='2026-10-25';
      2: Edit.Text:='Camera A';
      7: Edit.Text:='Morning light';
    end;
  end;
  AddLabel(Content, 'Tag', 16, 222, 104, ghtaRight);
  FTagChoice:=TGuiSegmentedButton(AddControl(TGuiSegmentedButton, Content, 'Tag', 132, 222, 290, 20));
  FTagChoice.AddItem('Good take');
  FTagChoice.AddItem('Untagged');
  FTagChoice.AddItem('Rejected');
  FTagChoice.SelectedIndex:=1;
  AddLabel(Content, 'Comments', 16, 258, 104, ghtaRight);
  Memo:=TGuiMemo(AddControl(TGuiMemo, Content, 'Clip comments', 132, 258, 290, 66));
  Memo.WordWrap:=True;
  Memo.Text:='A compact inspector made entirely from framework controls.';
  FAudio:=AddExpander('Audio configuration');
  Reset:=TGuiButton(AddControl(TInspectorResetButton, FAudio.HeaderActions, '', 0, 0, 24, 22));
  Reset.StyleClass:='Quiet';
  Reset.Hint:='Reset audio format and channel names';
  Reset.OnClick:=ResetAudio;
  Content:=FAudio.Content;
  AddLabel(Content, 'Format', 16, 8, 104, ghtaRight);
  FAudioFormat:=TGuiComboBox(AddControl(TGuiComboBox, Content, 'Channel format', 132, 8, 230, 22));
  FAudioFormat.AddItem('2 ch. - Stereo');
  FAudioFormat.AddItem('1 ch. - Mono');
  for I:=3 to 20 do FAudioFormat.AddItem(IntToStr(I) + ' ch. - Discrete');
  FLeftChannel:=AddField(Content, 'Left', '', 42);
  FRightChannel:=AddField(Content, 'Right', '', 68);
  ResetAudio(nil);

  Content:=AddExpander('Delivery').Content;
  AddField(Content, 'Codec', 'H.264', 8);
  AddField(Content, 'Bit rate', '12000 kb/s', 34);
  AddField(Content, 'Frame rate', '60.000', 60);
  AddField(Content, 'Duration', '00:01:23:43', 86);
end;

procedure TStudioInspector.ResetAudio(Sender: TGuiControl);
begin
  FAudioFormat.SelectedIndex:=0;
  FLeftChannel.Text:='Channel 1';
  FRightChannel.Text:='Channel 2';
end;

function TStudioInspector.RotationEdit: TGuiNumericEdit;
begin
  Result:=FValues[0];
end;

function TStudioInspector.RotationSlider: TGuiSlider;
begin
  Result:=FSliders[0];
end;

procedure TStudioInspector.SliderChanged(Sender: TGuiControl);
var
  Value: TGuiFloat;
begin
  Value:=FValues[Sender.Tag].Value;
  if Value <> FSliders[Sender.Tag].Value then
    FValues[Sender.Tag].Value:=FSliders[Sender.Tag].Value;
end;

procedure TStudioInspector.ValueChanged(Sender: TGuiControl);
var
  Value: TGuiFloat;
begin
  Value:=FValues[Sender.Tag].Value;
  if FSliders[Sender.Tag].Value <> Value then FSliders[Sender.Tag].Value:=Value;
end;

procedure TStudioInspector.ResetClicked(Sender: TGuiControl);
begin
  FValues[Sender.Tag].ResetToDefault;
end;

end.
