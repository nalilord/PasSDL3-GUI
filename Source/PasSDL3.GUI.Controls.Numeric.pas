unit PasSDL3.GUI.Controls.Numeric;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text;

type
  TGuiNumericEdit = class(TGuiEdit)
  private type
    TMode = (nmIdle, nmPending, nmDragging, nmEditing);
  private
    FMode: TMode;
    FValue, FMinValue, FMaxValue, FDefaultValue, FIncrement: Double;
    FDecimals: Integer;
    FSuffix: String;
    FStartValue: Double;
    FLastX: TGuiFloat;
    FSuppressClick: Boolean;
    FOnChange: TGuiNotifyEvent;
    function FormattedValue: String;
    function TryReadValue(out AValue: Double): Boolean;
    function GetInputValid: Boolean;
    function GetEditing: Boolean;
    function GetDragging: Boolean;
    procedure SyncText;
    procedure ApplyValue(AValue: Double);
    procedure SetValue(AValue: Double);
    procedure SetMinValue(AValue: Double);
    procedure SetMaxValue(AValue: Double);
    procedure SetDefaultValue(AValue: Double);
    procedure SetIncrement(AValue: Double);
    procedure SetDecimals(AValue: Integer);
    procedure BeginEditing;
    procedure Adjust(AStart, ASteps: Double; AFine: Boolean);
  protected
    function NormalizeValue(AValue: Double): Double; virtual;
    procedure DoChange; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function OpenDefaultPopup(const APoint: TGuiPoint): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function SuppressReleaseClick: Boolean; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure SetRange(AMin, AMax: Double);
    function CommitEdit: Boolean;
    procedure CancelEdit;
    procedure ResetToDefault;
    property Value: Double read FValue write SetValue;
    property MinValue: Double read FMinValue write SetMinValue;
    property MaxValue: Double read FMaxValue write SetMaxValue;
    property DefaultValue: Double read FDefaultValue write SetDefaultValue;
    property Increment: Double read FIncrement write SetIncrement;
    property Decimals: Integer read FDecimals write SetDecimals;
    property Suffix: String read FSuffix write FSuffix;
    property Editing: Boolean read GetEditing;
    property Dragging: Boolean read GetDragging;
    property InputValid: Boolean read GetInputValid;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses Math, SysUtils;

procedure CheckFinite(AValue: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then
    raise EArgumentException.Create('A numeric field requires finite values');
end;

function NumericFormat: TFormatSettings;
begin
  Result:=FormatSettings;
  Result.DecimalSeparator:='.';
  Result.ThousandSeparator:=#0;
end;

constructor TGuiNumericEdit.Create;
begin
  inherited Create;
  FMaxValue:=100;
  FIncrement:=1;
  FDecimals:=2;
  TextHorizontalAlign:=ghtaCenter;
  SyncText;
end;

function TGuiNumericEdit.FormattedValue: String;
begin
  Result:=FloatToStrF(FValue, ffFixed, 15, FDecimals, NumericFormat);
end;

function TGuiNumericEdit.TryReadValue(out AValue: Double): Boolean;
var
  S: String;
begin
  { Opening and closing a rounded display must preserve the full stored value. }
  AValue:=FValue;
  if Text = FormattedValue then Exit(True);
  S:=StringReplace(Trim(Text), ',', '.', [rfReplaceAll]);
  Result:=TryStrToFloat(S, AValue, NumericFormat) AND NOT IsNan(AValue) AND NOT IsInfinite(AValue);
end;

function TGuiNumericEdit.GetInputValid: Boolean;
var
  Parsed: Double;
begin
  Result:=TryReadValue(Parsed) AND (Parsed = NormalizeValue(Parsed));
end;

function TGuiNumericEdit.GetEditing: Boolean;
begin
  Result:=FMode = nmEditing;
end;

function TGuiNumericEdit.GetDragging: Boolean;
begin
  Result:=FMode = nmDragging;
end;

procedure TGuiNumericEdit.SyncText;
begin
  ResetEditBuffer(FormattedValue);
end;

function TGuiNumericEdit.NormalizeValue(AValue: Double): Double;
begin
  Result:=EnsureRange(AValue, FMinValue, FMaxValue);
end;

procedure TGuiNumericEdit.ApplyValue(AValue: Double);
var
  Changed: Boolean;
begin
  AValue:=NormalizeValue(AValue);
  Changed:=AValue <> FValue;
  FValue:=AValue;
  SyncText;
  if Changed AND AcceptBoundValue AND Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiNumericEdit.SetValue(AValue: Double);
begin
  CheckFinite(AValue);
  FMode:=nmIdle;
  Pressed:=False;
  ApplyValue(AValue);
end;

procedure TGuiNumericEdit.SetRange(AMin, AMax: Double);
begin
  CheckFinite(AMin);
  CheckFinite(AMax);
  if AMax < AMin then raise EArgumentException.Create('Numeric maximum must be at least the minimum');
  FMinValue:=AMin;
  FMaxValue:=AMax;
  SetValue(FValue);
end;

procedure TGuiNumericEdit.SetMinValue(AValue: Double);
begin
  SetRange(AValue, Max(AValue, FMaxValue));
end;

procedure TGuiNumericEdit.SetMaxValue(AValue: Double);
begin
  SetRange(Min(FMinValue, AValue), AValue);
end;

procedure TGuiNumericEdit.SetDefaultValue(AValue: Double);
begin
  CheckFinite(AValue);
  FDefaultValue:=AValue;
end;

procedure TGuiNumericEdit.SetIncrement(AValue: Double);
begin
  CheckFinite(AValue);
  if AValue <= 0 then raise EArgumentException.Create('Numeric increment must be positive');
  FIncrement:=AValue;
end;

procedure TGuiNumericEdit.SetDecimals(AValue: Integer);
begin
  if (AValue < 0) OR (AValue > 12) then raise EArgumentException.Create('Numeric decimals must be in 0..12');
  FDecimals:=AValue;
  if NOT Editing then SyncText;
end;

procedure TGuiNumericEdit.ResetToDefault;
begin
  SetValue(FDefaultValue);
end;

procedure TGuiNumericEdit.DoChange;
begin
  FMode:=nmEditing;
  inherited DoChange;
end;

procedure TGuiNumericEdit.BeginEditing;
begin
  FMode:=nmEditing;
  SelectAll;
end;

function TGuiNumericEdit.CommitEdit: Boolean;
var
  Parsed: Double;
begin
  if CompositionText <> '' then Exit(False);
  Result:=TryReadValue(Parsed);
  if Result then SetValue(Parsed) else CancelEdit;
end;

procedure TGuiNumericEdit.CancelEdit;
begin
  if Dragging then SetValue(FStartValue) else SetValue(FValue);
end;

procedure TGuiNumericEdit.Adjust(AStart, ASteps: Double; AFine: Boolean);
begin
  if AFine then ASteps:=ASteps / 10;
  ApplyValue(AStart + ASteps * FIncrement);
end;

procedure TGuiNumericEdit.DetachedFromContext;
begin
  inherited DetachedFromContext;
  FMode:=nmIdle;
  Pressed:=False;
  SyncText;
end;

function TGuiNumericEdit.SuppressReleaseClick: Boolean;
begin
  Result:=FSuppressClick;
end;

function TGuiNumericEdit.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited MouseCursorAt(APoint);
  if Enabled AND NOT ReadOnly AND NOT Editing AND (Cursor = gmcAuto) then Result:=gmcSizeWE;
end;

function TGuiNumericEdit.OpenDefaultPopup(const APoint: TGuiPoint): Boolean;
begin
  if UseDefaultPopup AND NOT Editing AND NOT ReadOnly then BeginEditing;
  Result:=inherited;
end;

procedure TGuiNumericEdit.HandleEvent(var AEvent: TGuiEvent);
var
  Distance, Start: Double;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    inherited HandleEvent(AEvent);
    if Editing AND Enabled AND NOT ReadOnly AND (AEvent.Kind = gekBlur) then CommitEdit
    else CancelEdit;
    Exit;
  end;
  if NOT Enabled OR ReadOnly then
  begin
    if FMode IN [nmPending, nmDragging] then CancelEdit
    else inherited HandleEvent(AEvent);
    Exit;
  end;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    FSuppressClick:=False;
    CancelComposition;
    if (gemCtrl IN AEvent.Modifiers) OR (AEvent.Clicks >= 2) OR NOT Editing then
    begin
      AEvent.Handled:=True;
      HandleControlEvent(AEvent);
      if gemCtrl IN AEvent.Modifiers then
      begin
        FSuppressClick:=True;
        ResetToDefault;
      end
      else if AEvent.Clicks >= 2 then BeginEditing
      else
      begin
        FMode:=nmPending;
        FStartValue:=FValue;
        FLastX:=AEvent.Position.X;
      end;
      Exit;
    end;
  end;
  if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) then
  begin
    AEvent.Handled:=True;
    if CompositionText <> '' then CancelComposition else CancelEdit;
    Exit;
  end;
  if (FMode IN [nmPending, nmDragging]) AND NOT (AEvent.Kind IN [gekMouseEnter, gekMouseLeave]) then
  begin
    AEvent.Handled:=True;
    if AEvent.Kind = gekMouseMove then
    begin
      HandleControlEvent(AEvent);
      Distance:=AEvent.Position.X - FLastX;
      if (FMode = nmPending) AND (Abs(Distance) < 3) then Exit;
      FMode:=nmDragging;
      FSuppressClick:=True;
      FLastX:=AEvent.Position.X;
      Adjust(FValue, Distance, gemShift IN AEvent.Modifiers);
    end
    else if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
    begin
      FMode:=nmIdle;
      HandleControlEvent(AEvent);
    end;
    Exit;
  end;
  if CompositionText <> '' then
  begin
    inherited HandleEvent(AEvent);
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
    case AEvent.KeyCode of
      13, $4000003B:
      begin
        AEvent.Handled:=True;
        if Editing AND (AEvent.KeyCode = 13) then CommitEdit else BeginEditing;
        Exit;
      end;
      $40000052, $40000051:
      begin
        AEvent.Handled:=True;
        if NOT TryReadValue(Start) then Start:=FValue;
        FMode:=nmIdle;
        if AEvent.KeyCode = $40000052 then Adjust(Start, 1, gemShift IN AEvent.Modifiers)
        else Adjust(Start, -1, gemShift IN AEvent.Modifiers);
        Exit;
      end;
      8, 127, 65, 97, 86, 118:
        if NOT Editing AND ((AEvent.KeyCode IN [8, 127]) OR (gemCtrl IN AEvent.Modifiers)) then BeginEditing;
    end;
  if NOT Editing AND (AEvent.Kind IN [gekTextInput, gekTextEditing]) then BeginEditing;
  inherited HandleEvent(AEvent);
end;

procedure TGuiNumericEdit.PaintSelf(ACanvas: TGuiCanvas);
var
  States: TGuiControlVisualStates;
  R: TGuiRect;
  Progress: Double;
begin
  if Editing OR (ReadOnly AND Focused) then
  begin
    inherited PaintSelf(ACanvas);
    Exit;
  end;
  R:=AbsoluteBounds;
  States:=[gcvsNormal];
  if Hovered then Include(States, gcvsHovered);
  if Focused then Include(States, gcvsFocused);
  if NOT Enabled then Include(States, gcvsDisabled);
  ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), R, Style.CornerRadius);
  DrawControlBorder(ACanvas, R, GuiResolveBorderColor(Style, States));
  DrawControlText(ACanvas, Text + FSuffix, TextRect, GuiResolveTextColor(Style, States), TextHorizontalAlign, TextVerticalAlign);
  if Dragging AND (FMaxValue > FMinValue) AND (R.Width > 6) AND (R.Height > 4) then
  begin
    Progress:=(FValue - FMinValue) / (FMaxValue - FMinValue);
    ACanvas.FillRect(GuiRect(R.Left + 3, R.Top + R.Height - 2, (R.Width - 6) * Progress, 1), Style.FocusedBorderColor);
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

end.
