unit PasSDL3.GUI.Controls.Gradients;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Colors;

type
  TGuiGradientLane = (gglColor, gglOpacity);
  TGuiGradientMode = (ggmLinear, ggmSmooth, ggmHold);

  TGuiGradientStop = record
  private
    FPosition: TGuiFloat;
    FColor: TGuiColor;
    FMode: TGuiGradientMode;
  public
    property Position: TGuiFloat read FPosition;
    property Color: TGuiColor read FColor;
    property Interpolation: TGuiGradientMode read FMode;
  end;

  TGuiGradientEditor = class(TGuiContainer)
  private type
    TStops = array of TGuiGradientStop;
  private
    FStops: array[TGuiGradientLane] of TStops;
    FLane: TGuiGradientLane;
    FSelected: Integer;
    FStart: TGuiFloat;
    FDragging, FSync: Boolean;
    FColor: TGuiColorPicker;
    FAlpha: TGuiSpinEdit;
    FModes: TGuiSegmentedButton;
    FOnSelect, FOnChange: TGuiNotifyEvent;
    function GetCount(ALane: TGuiGradientLane): Integer;
    function GetStop(ALane: TGuiGradientLane; I: Integer): TGuiGradientStop;
    function Insert(ALane: TGuiGradientLane; APosition: TGuiFloat; const C: TGuiColor; AMode: TGuiGradientMode): Integer;
    function Sample(ALane: TGuiGradientLane; T: TGuiFloat): TGuiColor;
    procedure Sync;
    procedure Changed;
    procedure Edit(Sender: TGuiControl);
    procedure PaintHandles(ACanvas: TGuiCanvas; ALane: TGuiGradientLane);
    function PositionAt(X: TGuiFloat): TGuiFloat;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Reset;
    function AddColor(APosition: TGuiFloat; const C: TGuiColor; AMode: TGuiGradientMode = ggmLinear): Integer;
    function AddOpacity(APosition: TGuiFloat; AAlpha: Byte; AMode: TGuiGradientMode = ggmLinear): Integer;
    procedure SelectStop(ALane: TGuiGradientLane; AIndex: Integer);
    procedure MoveSelected(APosition: TGuiFloat);
    procedure SetColor(const C: TGuiColor);
    procedure SetOpacity(AAlpha: Byte);
    procedure SetInterpolation(AMode: TGuiGradientMode);
    function DeleteSelected: Boolean;
    function Evaluate(APosition: TGuiFloat): TGuiColor;
    function BarRect: TGuiRect;
    function StopCenter(ALane: TGuiGradientLane; AIndex: Integer): TGuiPoint;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Counts[ALane: TGuiGradientLane]: Integer read GetCount;
    property Stops[ALane: TGuiGradientLane; AIndex: Integer]: TGuiGradientStop read GetStop;
    property SelectedLane: TGuiGradientLane read FLane;
    property SelectedIndex: Integer read FSelected;
    property ColorEditor: TGuiColorPicker read FColor;
    property OpacityEditor: TGuiSpinEdit read FAlpha;
    property ModeButtons: TGuiSegmentedButton read FModes;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

implementation

uses Math, SysUtils;

function UnitPosition(T: TGuiFloat): TGuiFloat;
begin
  if IsNan(T) OR IsInfinite(T) then raise EArgumentException.Create('A finite stop position is required');
  Result:=EnsureRange(T, 0.0, 1.0);
end;

constructor TGuiGradientEditor.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 460, 162);
  FColor:=TGuiColorPicker.Create;
  FColor.ShowAlpha:=False;
  FColor.OnChange:=Edit;
  Add(FColor);
  FAlpha:=TGuiSpinEdit.Create;
  FAlpha.MaxValue:=255;
  FAlpha.MinValue:=0;
  FAlpha.OnChange:=Edit;
  Add(FAlpha);
  FModes:=TGuiSegmentedButton.Create;
  FModes.AddItem('Linear');
  FModes.AddItem('Smooth');
  FModes.AddItem('Hold');
  FModes.OnChange:=Edit;
  Add(FModes);
  Reset;
end;

procedure TGuiGradientEditor.Reset;
var Lane: TGuiGradientLane;
    I: Integer;
begin
  for Lane:=gglColor to gglOpacity do
  begin
    SetLength(FStops[Lane], 2);
    for I:=0 to 1 do
    begin
      FStops[Lane][I].FPosition:=I;
      FStops[Lane][I].FMode:=ggmLinear;
      FStops[Lane][I].FColor:=GuiColor(255, 255, 255);
    end;
  end;
  FStops[gglColor][0].FColor:=GuiColor(0, 0, 0);
  FLane:=gglColor;
  FSelected:=0;
  FDragging:=False;
  Changed;
end;

function TGuiGradientEditor.GetCount(ALane: TGuiGradientLane): Integer;
begin
  Result:=Length(FStops[ALane]);
end;

function TGuiGradientEditor.GetStop(ALane: TGuiGradientLane; I: Integer): TGuiGradientStop;
begin
  if (I < 0) OR (I >= Counts[ALane]) then raise ERangeError.Create('Invalid gradient stop');
  Result:=FStops[ALane][I];
end;

procedure TGuiGradientEditor.Sync;
begin
  FSync:=True;
  try
    FColor.Visible:=FLane = gglColor;
    FAlpha.Visible:=FLane = gglOpacity;
    if FLane = gglColor then FColor.SelectedColor:=Stops[FLane, FSelected].Color
    else FAlpha.Value:=Stops[FLane, FSelected].Color.A;
    FModes.SelectedIndex:=Ord(Stops[FLane, FSelected].Interpolation);
    FModes.Enabled:=FSelected < Counts[FLane] - 1;
  finally
    FSync:=False;
  end;
end;

procedure TGuiGradientEditor.Changed;
begin
  Sync;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiGradientEditor.Edit(Sender: TGuiControl);
begin
  if FSync then Exit;
  if Sender = FColor then SetColor(FColor.SelectedColor)
  else if Sender = FAlpha then SetOpacity(FAlpha.Value)
  else if FModes.SelectedIndex >= 0 then SetInterpolation(TGuiGradientMode(FModes.SelectedIndex));
end;

function TGuiGradientEditor.Insert(ALane: TGuiGradientLane; APosition: TGuiFloat; const C: TGuiColor; AMode: TGuiGradientMode): Integer;
var I: Integer;
begin
  FDragging:=False;
  APosition:=UnitPosition(APosition);
  Result:=0;
  while (Result < Counts[ALane]) AND (FStops[ALane][Result].Position < APosition) do Inc(Result);
  if (Result > 0) AND (APosition - FStops[ALane][Result - 1].Position < FStops[ALane][Result].Position - APosition) AND
    (APosition - FStops[ALane][Result - 1].Position < 0.0001) then Dec(Result);
  if Abs(FStops[ALane][Result].Position - APosition) >= 0.0001 then
  begin
    SetLength(FStops[ALane], Counts[ALane] + 1);
    for I:=Counts[ALane] - 1 downto Result + 1 do FStops[ALane][I]:=FStops[ALane][I - 1];
    FStops[ALane][Result].FPosition:=APosition;
  end;
  FStops[ALane][Result].FColor:=C;
  FStops[ALane][Result].FMode:=AMode;
  FLane:=ALane;
  FSelected:=Result;
  Changed;
end;

function TGuiGradientEditor.AddColor(APosition: TGuiFloat; const C: TGuiColor; AMode: TGuiGradientMode): Integer;
begin
  Result:=Insert(gglColor, APosition, GuiColor(C.R, C.G, C.B), AMode);
end;

function TGuiGradientEditor.AddOpacity(APosition: TGuiFloat; AAlpha: Byte; AMode: TGuiGradientMode): Integer;
begin
  Result:=Insert(gglOpacity, APosition, GuiColor(255, 255, 255, AAlpha), AMode);
end;

procedure TGuiGradientEditor.SelectStop(ALane: TGuiGradientLane; AIndex: Integer);
begin
  GetStop(ALane, AIndex);
  FDragging:=False;
  FLane:=ALane;
  FSelected:=AIndex;
  Sync;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiGradientEditor.MoveSelected(APosition: TGuiFloat);
var T: TGuiFloat;
begin
  if (FSelected = 0) OR (FSelected = Counts[FLane] - 1) then Exit;
  T:=EnsureRange(UnitPosition(APosition), Stops[FLane, FSelected - 1].Position + 0.0001, Stops[FLane, FSelected + 1].Position - 0.0001);
  if T = Stops[FLane, FSelected].Position then Exit;
  FStops[FLane][FSelected].FPosition:=T;
  Changed;
end;

procedure TGuiGradientEditor.SetColor(const C: TGuiColor);
begin
  if FLane <> gglColor then raise EArgumentException.Create('Select a colour stop first');
  FStops[FLane][FSelected].FColor:=GuiColor(C.R, C.G, C.B);
  Changed;
end;

procedure TGuiGradientEditor.SetOpacity(AAlpha: Byte);
begin
  if FLane <> gglOpacity then raise EArgumentException.Create('Select an opacity stop first');
  FStops[FLane][FSelected].FColor.A:=AAlpha;
  Changed;
end;

procedure TGuiGradientEditor.SetInterpolation(AMode: TGuiGradientMode);
begin
  FStops[FLane][FSelected].FMode:=AMode;
  Changed;
end;

function TGuiGradientEditor.DeleteSelected: Boolean;
var I: Integer;
begin
  Result:=(FSelected > 0) AND (FSelected < Counts[FLane] - 1);
  if NOT Result then Exit;
  FDragging:=False;
  for I:=FSelected to Counts[FLane] - 2 do FStops[FLane][I]:=FStops[FLane][I + 1];
  SetLength(FStops[FLane], Counts[FLane] - 1);
  Dec(FSelected);
  Changed;
end;

function TGuiGradientEditor.Sample(ALane: TGuiGradientLane; T: TGuiFloat): TGuiColor;
var I: Integer;
    A, B: TGuiGradientStop;
begin
  I:=1;
  while (I < Counts[ALane] - 1) AND (FStops[ALane][I].Position <= T) do Inc(I);
  A:=FStops[ALane][I - 1];
  B:=FStops[ALane][I];
  if T >= B.Position then Exit(B.Color);
  T:=(T - A.Position) / (B.Position - A.Position);
  case A.Interpolation of
    ggmHold: T:=0;
    ggmSmooth: T:=T * T * (3 - 2 * T);
  end;
  Result:=GuiMixColor(A.Color, B.Color, T);
end;

function TGuiGradientEditor.Evaluate(APosition: TGuiFloat): TGuiColor;
begin
  APosition:=UnitPosition(APosition);
  Result:=Sample(gglColor, APosition);
  Result.A:=Sample(gglOpacity, APosition).A;
end;

procedure TGuiGradientEditor.Arrange(const ABounds: TGuiRect);
var W: TGuiFloat;
begin
  W:=Min(162, Max(0, ABounds.Width * 0.37));
  FColor.Bounds:=GuiRect(14, ABounds.Height - 44, W, 32);
  FAlpha.Bounds:=FColor.Bounds;
  FModes.Bounds:=GuiRect(W + 24, ABounds.Height - 44, Max(0, ABounds.Width - W - 38), 32);
  inherited;
end;

function TGuiGradientEditor.BarRect: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBoxLTRB(18, 30, 18, 78));
end;

function TGuiGradientEditor.StopCenter(ALane: TGuiGradientLane; AIndex: Integer): TGuiPoint;
var R: TGuiRect;
begin
  R:=BarRect;
  Result.X:=R.Left + R.Width * Stops[ALane, AIndex].Position;
  if ALane = gglColor then Result.Y:=R.Top + R.Height + 13 else Result.Y:=R.Top - 13;
end;

function TGuiGradientEditor.PositionAt(X: TGuiFloat): TGuiFloat;
begin
  Result:=UnitPosition((X - BarRect.Left) / Max(1, BarRect.Width));
end;

procedure TGuiGradientEditor.PaintHandles(ACanvas: TGuiCanvas; ALane: TGuiGradientLane);
var I, D: Integer;
    P: TGuiPoint;
    R: TGuiRect;
    C, Edge: TGuiColor;
begin
  D:=1;
  if ALane = gglColor then D:=-1;
  for I:=0 to Counts[ALane] - 1 do
  begin
    P:=StopCenter(ALane, I);
    P.X:=Round(P.X);
    C:=Stops[ALane, I].Color;
    if ALane = gglOpacity then C:=GuiColor(C.A, C.A, C.A);
    if (I = FSelected) AND (ALane = FLane) then Edge:=Style.CheckedBorderColor else Edge:=Style.DisabledTextColor;
    R:=GuiRect(P.X - 7, P.Y - 7, 14, 14);
    ACanvas.FillConvexPolygon([GuiPoint(P.X - 6, P.Y + D * 6), GuiPoint(P.X, P.Y + D * 12), GuiPoint(P.X + 6, P.Y + D * 6)], Edge);
    ACanvas.FillRoundedRect(R, 2, Edge);
    ACanvas.FillRect(GuiInflateRect(R, GuiBox(1)), Style.BackgroundColor);
    ACanvas.FillRect(GuiInflateRect(R, GuiBox(2)), C);
    if (I = FSelected) AND (ALane = FLane) then
      ACanvas.DrawRoundedBorder(GuiInflateRect(R, GuiBox(-1)), 3, 1, Edge);
  end;
end;

procedure TGuiGradientEditor.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    I, J: Integer;
    C: TGuiColor;
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  R:=BarRect;
  if (R.Width < 1) OR (R.Height < 1) then Exit;
  ACanvas.PushClipRect(R);
  try
    for J:=0 to Ceil(R.Height / 7) - 1 do
      for I:=0 to Ceil(R.Width / 7) - 1 do
      begin
        if Odd(I + J) then C:=GuiColor(96, 96, 96) else C:=GuiColor(144, 144, 144);
        ACanvas.FillRect(GuiRect(R.Left + I * 7, R.Top + J * 7, 7, 7), C);
      end;
    for I:=0 to Ceil(R.Width) - 1 do
      ACanvas.FillRect(GuiRect(R.Left + I, R.Top, 1, R.Height), Evaluate(I / Max(1, R.Width - 1)));
  finally
    ACanvas.PopClipRect;
  end;
  ACanvas.DrawBorder(R, 1, Style.BorderColor);
  PaintHandles(ACanvas, gglOpacity);
  PaintHandles(ACanvas, gglColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

procedure TGuiGradientEditor.DetachedFromContext;
begin
  FDragging:=False;
  inherited;
end;

procedure TGuiGradientEditor.HandleEvent(var AEvent: TGuiEvent);
var P: TGuiPoint;
    R: TGuiRect;
    I: Integer;
    T: TGuiFloat;
    Lane: TGuiGradientLane;
    Guard: TControlGuard;
begin
  if FDragging AND ((AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27))) then
  begin
    FDragging:=False;
    AEvent.Handled:=True;
    MoveSelected(FStart);
    Exit;
  end;
  if AEvent.Kind IN [gekMouseUp, gekBlur] then FDragging:=False;
  if NOT Enabled then Exit;
  P:=AEvent.Position;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    R:=BarRect;
    if P.Y > R.Top + R.Height + 25 then Exit;
    AEvent.Handled:=True;
    if P.Y < R.Top then Lane:=gglOpacity else Lane:=gglColor;
    T:=PositionAt(P.X);
    for I:=0 to Counts[Lane] - 1 do
      if Abs(P.X - StopCenter(Lane, I).X) <= 8 then
      begin
        BeginGuard(Guard);
        try
          SelectStop(Lane, I);
          if NOT Guard.Alive then Exit;
          FStart:=Stops[Lane, I].Position;
          FDragging:=(I > 0) AND (I < Counts[Lane] - 1);
        finally
          if Guard.Alive then EndGuard(Guard);
        end;
        Exit;
      end;
    if AEvent.Clicks >= 2 then
      if Lane = gglOpacity then AddOpacity(T, Evaluate(T).A) else AddColor(T, Evaluate(T));
    Exit;
  end;
  if FDragging AND (AEvent.Kind = gekMouseMove) then
  begin
    AEvent.Handled:=True;
    MoveSelected(PositionAt(P.X));
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      127, 8: DeleteSelected;
      $40000050: MoveSelected(Stops[FLane, FSelected].Position - 0.01);
      $4000004F: MoveSelected(Stops[FLane, FSelected].Position + 0.01);
      $40000052: SelectStop(gglOpacity, Min(FSelected, Counts[gglOpacity] - 1));
      $40000051: SelectStop(gglColor, Min(FSelected, Counts[gglColor] - 1));
      49, 50, 51: SetInterpolation(TGuiGradientMode(AEvent.KeyCode - 49));
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

end.
