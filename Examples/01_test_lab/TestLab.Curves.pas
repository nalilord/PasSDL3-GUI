unit TestLab.Curves;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TTestLabCurves = class(TGuiPanel)
  private
    FEditor: TGuiCurveEditor;
    FMode: TGuiSegmentedButton;
    FSnap, FPlay: TGuiCheckBox;
    FPreview: TGuiSlider;
    FValue: TGuiProgressBar;
    FReadout: TGuiLabel;
    FLast: UInt64;
    FUpdating: Boolean;
    procedure Sync(Sender: TGuiControl);
    procedure Populate(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure ResetPreview;
    procedure Tick(ANow: UInt64);
    property Editor: TGuiCurveEditor read FEditor;
  end;

implementation

constructor TTestLabCurves.Create;
var B: TGuiButton;
    Help: TGuiLabel;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  FMode:=TGuiSegmentedButton.Create;
  FMode.Bounds:=GuiRect(0, 0, 308, 30);
  FMode.FontName:='inspector';
  FMode.AddItem('Hold');
  FMode.AddItem('Linear');
  FMode.AddItem('Bezier');
  FMode.OnChange:=Sync;
  Add(FMode);
  FSnap:=TGuiCheckBox.Create;
  FSnap.Bounds:=GuiRect(334, 0, 144, 30);
  FSnap.Caption:='Snap to grid';
  FSnap.Checked:=True;
  FSnap.FontName:='inspector';
  FSnap.OnChange:=Sync;
  Add(FSnap);
  Help:=TGuiLabel.Create;
  Help.Caption:='Wheel to zoom   /   Middle-drag to pan   /   Home to fit';
  Help.FontName:='inspector';
  Help.StyleClass:='Muted';
  Help.Bounds:=GuiRect(496, 0, 348, 30);
  Add(Help);
  B:=TGuiButton.Create;
  B.Bounds:=GuiRect(856, 0, 116, 30);
  B.Caption:='Reset curve';
  B.FontName:='inspector';
  B.OnClick:=Populate;
  Add(B);
  FEditor:=TGuiCurveEditor.Create;
  FEditor.Bounds:=GuiRect(0, 44, 972, 362);
  FEditor.FontName:='inspector';
  FEditor.ShowPreview:=True;
  Add(FEditor);
  FPlay:=TGuiCheckBox.Create;
  FPlay.Bounds:=GuiRect(0, 418, 124, 32);
  FPlay.Caption:='Play preview';
  FPlay.FontName:='inspector';
  Add(FPlay);
  FPreview:=TGuiSlider.Create;
  FPreview.Bounds:=GuiRect(138, 418, 478, 32);
  FPreview.MaxValue:=1000;
  FPreview.Value:=350;
  FPreview.OnChange:=Sync;
  Add(FPreview);
  FReadout:=TGuiLabel.Create;
  FReadout.FontName:='inspector-heading';
  FReadout.Bounds:=GuiRect(646, 418, 324, 32);
  Add(FReadout);
  FValue:=TGuiProgressBar.Create;
  FValue.Bounds:=GuiRect(0, 460, 972, 12);
  FValue.MaxValue:=100;
  Add(FValue);
  Populate(nil);
  FEditor.OnSelect:=Sync;
  FEditor.OnChange:=Sync;
end;

procedure TTestLabCurves.Populate(Sender: TGuiControl);
begin
  ResetPreview;
  FEditor.ResetView;
  FEditor.ClearPoints;
  FEditor.AddPoint(0, 0.1);
  FEditor.AddPoint(0.2, 0.65);
  FEditor.AddPoint(0.5, 0.4);
  FEditor.AddPoint(0.8, 0.9);
  FEditor.AddPoint(1, 0.75);
  FEditor.SetTangent(2, True, GuiPoint(0.38, 0.25));
  FEditor.SetTangent(2, False, GuiPoint(0.62, 0.55));
  FEditor.SelectedIndex:=2;
  Sync(nil);
end;

procedure TTestLabCurves.Sync(Sender: TGuiControl);
var I: Integer;
    Value: TGuiFloat;
begin
  if FUpdating then Exit;
  FUpdating:=True;
  try
    FEditor.SnapEnabled:=FSnap.Checked;
    I:=FEditor.SelectedIndex;
    FMode.Enabled:=(I >= 0) AND (I < FEditor.Count - 1);
    if FMode.Enabled then
    begin
      if (Sender = FMode) AND (FMode.SelectedIndex >= 0) then FEditor.SetInterpolation(I, TGuiCurveInterpolation(FMode.SelectedIndex));
      FMode.SelectedIndex:=Ord(FEditor.Points[I].Interpolation);
    end;
    FEditor.PreviewTime:=FPreview.Value / 1000;
    Value:=FEditor.Evaluate(FEditor.PreviewTime);
    FValue.Value:=Value * 100;
    FReadout.Caption:=Format('Time   %.2f s       Opacity   %.1f%%', [FEditor.PreviewTime * 5, Value * 100]);
  finally
    FUpdating:=False;
  end;
end;

procedure TTestLabCurves.ResetPreview;
begin
  FLast:=0;
  FPlay.Checked:=False;
  FPreview.Value:=350;
end;

procedure TTestLabCurves.Tick(ANow: UInt64);
begin
  if FPlay.Checked AND NOT FPreview.Pressed AND (FLast > 0) AND (ANow >= FLast + 5) then
  begin
    FPreview.Value:=(Round(FPreview.Value) + Int64((ANow - FLast) DIV 5)) MOD 1000;
    FLast:=ANow - (ANow - FLast) MOD 5;
  end
  else if NOT FPlay.Checked OR FPreview.Pressed OR (FLast = 0) then FLast:=ANow;
end;

end.
