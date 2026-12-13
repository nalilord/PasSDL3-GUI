unit PasSDL3.GUI.Controls.Transforms;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Numeric;

type
  TGuiAngleEdit = class(TGuiNumericEdit)
  private
    FWrap: Boolean;
    procedure SetWrap(AValue: Boolean);
  protected
    function NormalizeValue(AValue: Double): Double; override;
  public
    constructor Create; override;
    property Wrap: Boolean read FWrap write SetWrap;
  end;

  TGuiVectorEdit = class(TGuiContainer)
  private
    FFields: array[0..3] of TGuiNumericEdit;
    FLabels: array[0..3] of TGuiButton;
    FCount, FUpdates, FLastAxis: Integer;
    FChanged: Boolean;
    FOnChange: TGuiNotifyEvent;
    function GetField(AIndex: Integer): TGuiNumericEdit;
    function GetValue(AIndex: Integer): Double;
    procedure SetValue(AIndex: Integer; AValue: Double);
    procedure SetCount(AValue: Integer);
    procedure AxisChanged(Sender: TGuiControl);
    procedure ClickReset(Sender: TGuiControl);
    procedure Notify;
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure SetValues(const AValues: array of Double);
    procedure ResetAxis(AIndex: Integer);
    procedure ResetToDefault;
    property Dimensions: Integer read FCount write SetCount;
    property Fields[AIndex: Integer]: TGuiNumericEdit read GetField;
    property Values[AIndex: Integer]: Double read GetValue write SetValue; default;
    property LastAxis: Integer read FLastAxis;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

  TGuiTransformEdit = class(TGuiContainer)
  private
    FTranslation, FScale: TGuiVectorEdit;
    FRotation: TGuiAngleEdit;
    FLink: TGuiToggleButton;
    FCaptions: array[0..2] of TGuiLabel;
    FPrevious: array[0..1] of Double;
    FUpdating: Boolean;
    FOnChange: TGuiNotifyEvent;
    function GetLinked: Boolean;
    procedure SetLinked(AValue: Boolean);
    procedure Changed(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure ResetToDefault;
    property Translation: TGuiVectorEdit read FTranslation;
    property Rotation: TGuiAngleEdit read FRotation;
    property Scale: TGuiVectorEdit read FScale;
    property LinkedScale: Boolean read GetLinked write SetLinked;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

type
  TAxisButton = class(TGuiButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure TAxisButton.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  C: TGuiColor;
begin
  R:=AbsoluteBounds;
  case Tag of
    0: C:=GuiColor(238, 103, 105);
    1: C:=GuiColor(109, 199, 144);
    2: C:=GuiColor(94, 163, 245);
    else C:=GuiColor(196, 146, 248);
  end;
  if NOT Enabled then C:=Style.DisabledTextColor;
  if Pressed then ACanvas.FillRoundedRect(R, 3, GuiColor(C.R, C.G, C.B, 92))
  else if Hovered then ACanvas.FillRoundedRect(R, 3, GuiColor(C.R, C.G, C.B, 54))
  else ACanvas.FillRoundedRect(R, 3, GuiColor(C.R, C.G, C.B, 24));
  DrawControlText(ACanvas, Caption, R, C, ghtaCenter);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

constructor TGuiAngleEdit.Create;
begin
  inherited;
  FWrap:=True;
  SetRange(0, 360);
  {$IFDEF FPC}
  Suffix:=#$C2#$B0;
  {$ELSE}
  Suffix:=#176;
  {$ENDIF}
  Increment:=1;
end;

procedure TGuiAngleEdit.SetWrap(AValue: Boolean);
begin
  if FWrap = AValue then Exit;
  FWrap:=AValue;
  Value:=Value;
end;

function TGuiAngleEdit.NormalizeValue(AValue: Double): Double;
var Span, Offset: Double;
begin
  if NOT FWrap OR (MaxValue <= MinValue) then Exit(inherited NormalizeValue(AValue));
  if (AValue >= MinValue) AND (AValue < MaxValue) then Exit(AValue);
  Span:=MaxValue - MinValue;
  Offset:=AValue - MinValue;
  Offset:=Offset - Int(Offset / Span) * Span;
  if Offset < 0 then Offset:=Offset + Span;
  Result:=MinValue + Offset;
  if Result >= MaxValue then Result:=MinValue;
end;

constructor TGuiVectorEdit.Create;
const Axes: array[0..3] of String = ('X', 'Y', 'Z', 'W');
var I: Integer;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 320, 28);
  ClipChildren:=True;
  FLastAxis:=-1;
  for I:=0 to 3 do
  begin
    FLabels[I]:=TAxisButton.Create;
    Add(FLabels[I]);
    FLabels[I].Caption:=Axes[I];
    FLabels[I].Hint:='Reset ' + Axes[I];
    FLabels[I].Tag:=I;
    FLabels[I].OnClick:=ClickReset;
    FFields[I]:=TGuiNumericEdit.Create;
    Add(FFields[I]);
    FFields[I].Tag:=I;
    FFields[I].SetRange(-1000000, 1000000);
    FFields[I].OnChange:=AxisChanged;
  end;
  SetCount(2);
end;

procedure TGuiVectorEdit.SetCount(AValue: Integer);
var I: Integer;
begin
  if (AValue < 2) OR (AValue > 4) then raise EArgumentOutOfRangeException.Create('A vector needs two to four axes');
  FCount:=AValue;
  for I:=0 to 3 do
  begin
    FFields[I].Visible:=I < FCount;
    FLabels[I].Visible:=I < FCount;
  end;
  InvalidateLayout;
end;

function TGuiVectorEdit.GetField(AIndex: Integer): TGuiNumericEdit;
begin
  if (AIndex < 0) OR (AIndex >= FCount) then raise ERangeError.Create('Invalid vector axis');
  Result:=FFields[AIndex];
end;

function TGuiVectorEdit.GetValue(AIndex: Integer): Double;
begin
  Result:=Fields[AIndex].Value;
end;

procedure TGuiVectorEdit.SetValue(AIndex: Integer; AValue: Double);
begin
  Fields[AIndex].Value:=AValue;
end;

procedure TGuiVectorEdit.Notify;
begin
  if (FUpdates > 0) OR NOT FChanged then Exit;
  FChanged:=False;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiVectorEdit.AxisChanged(Sender: TGuiControl);
begin
  FChanged:=True;
  if FUpdates = 0 then FLastAxis:=Sender.Tag else FLastAxis:=-1;
  Notify;
end;

procedure TGuiVectorEdit.SetValues(const AValues: array of Double);
var I: Integer;
begin
  if Length(AValues) <> FCount then raise EArgumentException.Create('Wrong number of vector values');
  for I:=0 to FCount - 1 do
    if IsNan(AValues[I]) OR IsInfinite(AValues[I]) then raise EArgumentException.Create('Non-finite vector component');
  Inc(FUpdates);
  try
    for I:=0 to FCount - 1 do FFields[I].Value:=AValues[I];
  finally
    Dec(FUpdates);
  end;
  Notify;
end;

procedure TGuiVectorEdit.ResetAxis(AIndex: Integer);
begin
  Fields[AIndex].ResetToDefault;
end;

procedure TGuiVectorEdit.ClickReset(Sender: TGuiControl);
begin
  if NOT Fields[Sender.Tag].ReadOnly then ResetAxis(Sender.Tag);
end;

procedure TGuiVectorEdit.ResetToDefault;
var I: Integer;
begin
  Inc(FUpdates);
  try
    for I:=0 to FCount - 1 do ResetAxis(I);
  finally
    Dec(FUpdates);
  end;
  Notify;
end;

procedure TGuiVectorEdit.Arrange(const ABounds: TGuiRect);
var I, Columns, Rows: Integer;
    X, Y, W, H, LabelW, Gap: TGuiFloat;
begin
  Bounds:=ABounds;
  Columns:=FCount;
  if (ABounds.Width < FCount * 96) AND (ABounds.Height >= 52) then Columns:=(FCount + 1) DIV 2;
  Rows:=(FCount + Columns - 1) DIV Columns;
  Gap:=Min(6, Max(0, ABounds.Width / (Columns * 12)));
  W:=Max(0, (ABounds.Width + Gap) / Columns - Gap);
  H:=Max(0, (ABounds.Height + Gap) / Rows - Gap);
  LabelW:=Min(24, W * 0.23);
  for I:=0 to FCount - 1 do
  begin
    X:=Round((I MOD Columns) * (W + Gap));
    Y:=Round((I DIV Columns) * (H + Gap));
    FLabels[I].FontName:=FontName;
    FFields[I].FontName:=FontName;
    FLabels[I].Arrange(GuiRect(X, Y, LabelW, H));
    FFields[I].Arrange(GuiRect(X + LabelW + 2, Y, Max(0, W - LabelW - 2), H));
  end;
  CompleteArrange;
end;

constructor TGuiTransformEdit.Create;
const Names: array[0..2] of String = ('Position', 'Rotation', 'Scale');
var I: Integer;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 420, 108);
  ClipChildren:=True;
  for I:=0 to 2 do
  begin
    FCaptions[I]:=TGuiLabel.Create;
    Add(FCaptions[I]);
    FCaptions[I].Caption:=Names[I];
    FCaptions[I].StyleClass:='Muted';
    FCaptions[I].TextHorizontalAlign:=ghtaRight;
  end;
  FTranslation:=TGuiVectorEdit.Create;
  Add(FTranslation);
  FRotation:=TGuiAngleEdit.Create;
  Add(FRotation);
  FScale:=TGuiVectorEdit.Create;
  Add(FScale);
  FLink:=TGuiToggleButton.Create;
  Add(FLink);
  FLink.Caption:='Link';
  FLink.Hint:='Keep the scale ratio';
  FLink.AutoToggle:=True;
  FLink.Checked:=True;
  for I:=0 to 1 do
  begin
    FScale.Fields[I].SetRange(0.001, 1000);
    FScale.Fields[I].Decimals:=3;
    FScale.Fields[I].Increment:=0.01;
    FScale.Fields[I].DefaultValue:=1;
    FScale[I]:=1;
    FPrevious[I]:=1;
  end;
  FTranslation.OnChange:=Changed;
  FRotation.OnChange:=Changed;
  FScale.OnChange:=Changed;
  FLink.OnClick:=Changed;
end;

function TGuiTransformEdit.GetLinked: Boolean;
begin
  Result:=FLink.Checked;
end;

procedure TGuiTransformEdit.SetLinked(AValue: Boolean);
begin
  if AValue = LinkedScale then Exit;
  FLink.Checked:=AValue;
  Changed(FLink);
end;

procedure TGuiTransformEdit.Changed(Sender: TGuiControl);
var I, Other: Integer;
    Ratio: Double;
begin
  if FUpdating then Exit;
  I:=FScale.LastAxis;
  if (Sender = FScale) AND LinkedScale AND (I >= 0) AND (I < 2) AND (FPrevious[I] <> 0) then
  begin
    Other:=1 - I;
    Ratio:=FScale[I] / FPrevious[I];
    FUpdating:=True;
    try
      FScale[Other]:=FPrevious[Other] * Ratio;
    finally
      FUpdating:=False;
    end;
  end;
  FPrevious[0]:=FScale[0];
  FPrevious[1]:=FScale[1];
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiTransformEdit.ResetToDefault;
begin
  FUpdating:=True;
  try
    FTranslation.ResetToDefault;
    FRotation.ResetToDefault;
    FScale.ResetToDefault;
  finally
    FUpdating:=False;
  end;
  Changed(Self);
end;

procedure TGuiTransformEdit.Arrange(const ABounds: TGuiRect);
var I: Integer;
    L, W, H, Gap, LinkWidth: TGuiFloat;
begin
  Bounds:=ABounds;
  Gap:=Min(8, Max(0, Bounds.Height / 12));
  H:=Max(0, (Bounds.Height - Gap * 2) / 3);
  L:=Min(86, Max(0, Bounds.Width * 0.23));
  if Bounds.Width < 280 then L:=0;
  LinkWidth:=Min(58, Max(0, Bounds.Width / 4));
  W:=Max(0, Bounds.Width - L - LinkWidth - Gap);
  for I:=0 to 2 do
  begin
    FCaptions[I].Visible:=L > 0;
    FCaptions[I].FontName:=FontName;
    FCaptions[I].Arrange(GuiRect(0, I * (H + Gap), Max(0, L - Gap), H));
  end;
  FTranslation.FontName:=FontName;
  FRotation.FontName:=FontName;
  FScale.FontName:=FontName;
  FLink.FontName:=FontName;
  FTranslation.Arrange(GuiRect(L, 0, W, H));
  FRotation.Arrange(GuiRect(L, H + Gap, W, H));
  FScale.Arrange(GuiRect(L, (H + Gap) * 2, W, H));
  FLink.Arrange(GuiRect(L + W + Gap, (H + Gap) * 2, LinkWidth, H));
  CompleteArrange;
end;

end.
