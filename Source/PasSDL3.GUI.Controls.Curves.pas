unit PasSDL3.GUI.Controls.Curves;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Graph;

type
  TGuiCurveInterpolation = (gciHold, gciLinear, gciBezier);
  TGuiCurvePoint = record
  private
    FPosition, FIncoming, FOutgoing: TGuiPoint;
    FInterpolation: TGuiCurveInterpolation;
  public
    property Position: TGuiPoint read FPosition;
    property Incoming: TGuiPoint read FIncoming;
    property Outgoing: TGuiPoint read FOutgoing;
    property Interpolation: TGuiCurveInterpolation read FInterpolation;
  end;

  TGuiCurveEditor = class(TGuiControl)
  private type
    TDrag = (cdNone, cdPoint, cdIncoming, cdOutgoing, cdPan);
  private
    FPoints: array of TGuiCurvePoint;
    FView, FStartView: TGuiGraphView;
    FDrag: TDrag;
    FOrigin: TGuiPoint;
    FStartPoint, FPrevious, FNext: TGuiCurvePoint;
    FSelected, FGrid: Integer;
    FSnap, FShowPreview: Boolean;
    FPreviewTime: TGuiFloat;
    FOnChange, FOnSelect: TGuiNotifyEvent;
    function GetCount: Integer;
    function GetZoom: TGuiFloat;
    function GetPoint(AIndex: Integer): TGuiCurvePoint;
    procedure SetGrid(AValue: Integer);
    procedure SetPreviewTime(AValue: TGuiFloat);
    procedure SetSelected(AIndex: Integer);
    function Plot: TGuiRect;
    procedure Changed;
    procedure CheckIndex(AIndex: Integer);
    procedure LimitHandles(AIndex: Integer);
    procedure MoveTo(AIndex: Integer; const APoint: TGuiPoint);
    procedure StartDrag(const AEvent: TGuiEvent);
    procedure DragTo(const AEvent: TGuiEvent);
    procedure RestorePoints;
    procedure CancelDrag;
    procedure DrawGrid(ACanvas: TGuiCanvas);
    procedure DrawPoints(ACanvas: TGuiCanvas);
    function Snapped(const APoint: TGuiPoint; ABypass: Boolean): TGuiPoint;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddPoint(ATime, AValue: TGuiFloat; AInterpolation: TGuiCurveInterpolation = gciBezier): Integer;
    procedure MovePoint(AIndex: Integer; ATime, AValue: TGuiFloat);
    procedure SetTangent(AIndex: Integer; AIncoming: Boolean; const APosition: TGuiPoint);
    procedure SetInterpolation(AIndex: Integer; AMode: TGuiCurveInterpolation);
    procedure DeletePoint(AIndex: Integer);
    procedure ClearPoints;
    function Evaluate(ATime: TGuiFloat): TGuiFloat;
    function CurveToScreen(const APoint: TGuiPoint): TGuiPoint;
    function ScreenToCurve(const APoint: TGuiPoint): TGuiPoint;
    procedure ResetView;
    procedure ZoomAt(const APosition: TGuiPoint; AFactor: TGuiFloat);
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Count: Integer read GetCount;
    property Points[AIndex: Integer]: TGuiCurvePoint read GetPoint;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property SnapEnabled: Boolean read FSnap write FSnap;
    property GridDivisions: Integer read FGrid write SetGrid;
    property PreviewTime: TGuiFloat read FPreviewTime write SetPreviewTime;
    property ShowPreview: Boolean read FShowPreview write FShowPreview;
    property Zoom: TGuiFloat read GetZoom;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

implementation

uses Math, SysUtils;

const
  MIN_GAP = 0.0001;

function UnitValue(AValue: TGuiFloat): TGuiFloat;
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise EArgumentException.Create('Curve coordinates must be finite');
  Result:=EnsureRange(AValue, 0.0, 1.0);
end;

constructor TGuiCurveEditor.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 480, 260);
  FSelected:=-1;
  FGrid:=10;
  ResetView;
end;

function TGuiCurveEditor.GetCount: Integer;
begin
  Result:=Length(FPoints);
end;

function TGuiCurveEditor.GetZoom: TGuiFloat;
begin
  Result:=FView.Zoom;
end;

procedure TGuiCurveEditor.CheckIndex(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise ERangeError.Create('Invalid curve point');
end;

function TGuiCurveEditor.GetPoint(AIndex: Integer): TGuiCurvePoint;
begin
  CheckIndex(AIndex);
  Result:=FPoints[AIndex];
end;

procedure TGuiCurveEditor.SetGrid(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 100) then raise EArgumentException.Create('Grid divisions must be in 1..100');
  FGrid:=AValue;
end;

procedure TGuiCurveEditor.SetPreviewTime(AValue: TGuiFloat);
begin
  FPreviewTime:=UnitValue(AValue);
end;

procedure TGuiCurveEditor.SetSelected(AIndex: Integer);
begin
  if AIndex <> -1 then CheckIndex(AIndex);
  if AIndex = FSelected then Exit;
  FDrag:=cdNone;
  FSelected:=AIndex;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiCurveEditor.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiCurveEditor.LimitHandles(AIndex: Integer);
var LowX, HighX: TGuiFloat;
    P: TGuiCurvePoint;
begin
  if (AIndex < 0) OR (AIndex >= Count) then Exit;
  P:=FPoints[AIndex];
  LowX:=0;
  HighX:=1;
  if AIndex > 0 then LowX:=FPoints[AIndex - 1].Position.X;
  if AIndex + 1 < Count then HighX:=FPoints[AIndex + 1].Position.X;
  P.FIncoming:=GuiPoint(EnsureRange(P.Incoming.X, LowX, P.Position.X), UnitValue(P.Incoming.Y));
  P.FOutgoing:=GuiPoint(EnsureRange(P.Outgoing.X, P.Position.X, HighX), UnitValue(P.Outgoing.Y));
  FPoints[AIndex]:=P;
end;

function TGuiCurveEditor.AddPoint(ATime, AValue: TGuiFloat; AInterpolation: TGuiCurveInterpolation): Integer;
var I: Integer;
begin
  ATime:=UnitValue(ATime);
  AValue:=UnitValue(AValue);
  Result:=0;
  while (Result < Count) AND (FPoints[Result].Position.X < ATime) do Inc(Result);
  if ((Result > 0) AND (ATime - FPoints[Result - 1].Position.X < MIN_GAP)) OR
    ((Result < Count) AND (FPoints[Result].Position.X - ATime < MIN_GAP)) then Exit(-1);
  FDrag:=cdNone;
  SetLength(FPoints, Count + 1);
  for I:=High(FPoints) downto Result + 1 do FPoints[I]:=FPoints[I - 1];
  FPoints[Result].FPosition:=GuiPoint(ATime, AValue);
  FPoints[Result].FIncoming:=GuiPoint(ATime - 0.08, AValue);
  FPoints[Result].FOutgoing:=GuiPoint(ATime + 0.08, AValue);
  FPoints[Result].FInterpolation:=AInterpolation;
  for I:=Result - 1 to Result + 1 do LimitHandles(I);
  FSelected:=Result;
  Changed;
end;

procedure TGuiCurveEditor.DeletePoint(AIndex: Integer);
var I: Integer;
begin
  CheckIndex(AIndex);
  FDrag:=cdNone;
  for I:=AIndex to Count - 2 do FPoints[I]:=FPoints[I + 1];
  SetLength(FPoints, Count - 1);
  if FSelected > AIndex then Dec(FSelected);
  FSelected:=Min(FSelected, Count - 1);
  Changed;
end;

procedure TGuiCurveEditor.ClearPoints;
begin
  FDrag:=cdNone;
  FPoints:=nil;
  FSelected:=-1;
  Changed;
end;

procedure TGuiCurveEditor.MoveTo(AIndex: Integer; const APoint: TGuiPoint);
var P: TGuiCurvePoint;
    X, Y, DX, DY: TGuiFloat;
begin
  CheckIndex(AIndex);
  X:=UnitValue(APoint.X);
  Y:=UnitValue(APoint.Y);
  if AIndex > 0 then X:=Max(X, FPoints[AIndex - 1].Position.X + MIN_GAP);
  if AIndex + 1 < Count then X:=Min(X, FPoints[AIndex + 1].Position.X - MIN_GAP);
  P:=FPoints[AIndex];
  DX:=X - P.Position.X;
  DY:=Y - P.Position.Y;
  P.FPosition:=GuiPoint(X, Y);
  P.FIncoming:=GuiPoint(P.Incoming.X + DX, P.Incoming.Y + DY);
  P.FOutgoing:=GuiPoint(P.Outgoing.X + DX, P.Outgoing.Y + DY);
  FPoints[AIndex]:=P;
  LimitHandles(AIndex - 1);
  LimitHandles(AIndex);
  LimitHandles(AIndex + 1);
  Changed;
end;

procedure TGuiCurveEditor.MovePoint(AIndex: Integer; ATime, AValue: TGuiFloat);
begin
  FDrag:=cdNone;
  MoveTo(AIndex, GuiPoint(ATime, AValue));
end;

procedure TGuiCurveEditor.SetTangent(AIndex: Integer; AIncoming: Boolean; const APosition: TGuiPoint);
var P: TGuiPoint;
begin
  CheckIndex(AIndex);
  P:=GuiPoint(UnitValue(APosition.X), UnitValue(APosition.Y));
  if AIncoming then FPoints[AIndex].FIncoming:=P else FPoints[AIndex].FOutgoing:=P;
  LimitHandles(AIndex);
  Changed;
end;

procedure TGuiCurveEditor.SetInterpolation(AIndex: Integer; AMode: TGuiCurveInterpolation);
begin
  CheckIndex(AIndex);
  FPoints[AIndex].FInterpolation:=AMode;
  Changed;
end;

function TGuiCurveEditor.Evaluate(ATime: TGuiFloat): TGuiFloat;
var I, J: Integer;
    A, B: TGuiCurvePoint;
    L, R, T: Double;
begin
  ATime:=UnitValue(ATime);
  if Count = 0 then Exit(0);
  if ATime <= FPoints[0].Position.X then Exit(FPoints[0].Position.Y);
  for I:=1 to Count - 1 do
    if ATime < FPoints[I].Position.X then
    begin
      A:=FPoints[I - 1];
      B:=FPoints[I];
      case A.Interpolation of
        gciHold: Exit(A.Position.Y);
        gciLinear: Exit(A.Position.Y + (B.Position.Y - A.Position.Y) * (ATime - A.Position.X) / (B.Position.X - A.Position.X));
      end;
      { Solve x(t) first. Non-uniform handle times make the segment parameter differ from time. }
      L:=0;
      R:=1;
      for J:=1 to 25 do
      begin
        T:=(L + R) / 2;
        if GuiCubic(A.Position.X, A.Outgoing.X, B.Incoming.X, B.Position.X, T) < ATime then L:=T else R:=T;
      end;
      Exit(GuiCubic(A.Position.Y, A.Outgoing.Y, B.Incoming.Y, B.Position.Y, (L + R) / 2));
    end;
  Result:=FPoints[Count - 1].Position.Y;
end;

function TGuiCurveEditor.Plot: TGuiRect;
begin
  Result:=AbsoluteBounds;
  Result:=GuiRect(Result.Left + 42, Result.Top + 16, Max(1, Result.Width - 62), Max(1, Result.Height - 46));
end;

function TGuiCurveEditor.CurveToScreen(const APoint: TGuiPoint): TGuiPoint;
var R: TGuiRect;
begin
  R:=Plot;
  Result:=FView.Project(R, GuiPoint(APoint.X * R.Width, (1 - APoint.Y) * R.Height));
end;

function TGuiCurveEditor.ScreenToCurve(const APoint: TGuiPoint): TGuiPoint;
var R: TGuiRect;
begin
  R:=Plot;
  Result:=FView.Unproject(R, APoint);
  Result:=GuiPoint(Result.X / R.Width, 1 - Result.Y / R.Height);
end;

procedure TGuiCurveEditor.ResetView;
begin
  FDrag:=cdNone;
  FView.Reset;
end;

procedure TGuiCurveEditor.ZoomAt(const APosition: TGuiPoint; AFactor: TGuiFloat);
var R: TGuiRect;
begin
  R:=Plot;
  FView.ZoomAt(GuiPoint(APosition.X - R.Left, APosition.Y - R.Top), AFactor);
end;

function TGuiCurveEditor.Snapped(const APoint: TGuiPoint; ABypass: Boolean): TGuiPoint;
begin
  Result:=APoint;
  if FSnap AND NOT ABypass then
    Result:=GuiPoint(Round(APoint.X * FGrid) / FGrid, Round(APoint.Y * FGrid) / FGrid);
end;

procedure TGuiCurveEditor.StartDrag(const AEvent: TGuiEvent);
var P: TGuiPoint;
    I, Old: Integer;
begin
  FOrigin:=AEvent.Position;
  if AEvent.Button = gmbMiddle then
  begin
    FStartView:=FView;
    FDrag:=cdPan;
    Exit;
  end;
  if AEvent.Button <> gmbLeft then Exit;
  Old:=FSelected;
  if (Old >= 0) AND NOT GuiNearPoint(FOrigin, CurveToScreen(FPoints[Old].Position), 3) then
  begin
    if (Old > 0) AND (FPoints[Old - 1].Interpolation = gciBezier) AND
      GuiNearPoint(FOrigin, CurveToScreen(FPoints[Old].Incoming), 6) then FDrag:=cdIncoming;
    if (Old < Count - 1) AND (FPoints[Old].Interpolation = gciBezier) AND
      GuiNearPoint(FOrigin, CurveToScreen(FPoints[Old].Outgoing), 6) then FDrag:=cdOutgoing;
  end;
  if FDrag = cdNone then
  begin
    for I:=0 to Count - 1 do
      if GuiNearPoint(FOrigin, CurveToScreen(FPoints[I].Position), 8) then
      begin
        FSelected:=I;
        FDrag:=cdPoint;
        Break;
      end;
    if FDrag = cdNone then
    begin
      if (AEvent.Clicks >= 2) AND GuiRectContains(Plot, FOrigin) then
      begin
        P:=Snapped(ScreenToCurve(FOrigin), gemAlt IN AEvent.Modifiers);
        AddPoint(P.X, P.Y);
      end
      else SetSelected(-1);
      Exit;
    end;
  end;
  FStartPoint:=FPoints[FSelected];
  if FSelected > 0 then FPrevious:=FPoints[FSelected - 1];
  if FSelected < Count - 1 then FNext:=FPoints[FSelected + 1];
  if (FSelected <> Old) AND Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiCurveEditor.RestorePoints;
begin
  FPoints[FSelected]:=FStartPoint;
  if FSelected > 0 then FPoints[FSelected - 1]:=FPrevious;
  if FSelected < Count - 1 then FPoints[FSelected + 1]:=FNext;
end;

procedure TGuiCurveEditor.DragTo(const AEvent: TGuiEvent);
var P, Start, Current: TGuiPoint;
begin
  if FDrag = cdPan then
  begin
    FView:=FStartView;
    FView.Pan(AEvent.Position.X - FOrigin.X, AEvent.Position.Y - FOrigin.Y);
    Exit;
  end;
  RestorePoints;
  P:=FStartPoint.Position;
  if FDrag = cdIncoming then P:=FStartPoint.Incoming;
  if FDrag = cdOutgoing then P:=FStartPoint.Outgoing;
  Start:=ScreenToCurve(FOrigin);
  Current:=ScreenToCurve(AEvent.Position);
  P:=GuiPoint(P.X + Current.X - Start.X, P.Y + Current.Y - Start.Y);
  if FDrag = cdPoint then MoveTo(FSelected, Snapped(P, gemAlt IN AEvent.Modifiers))
  else SetTangent(FSelected, FDrag = cdIncoming, P);
end;

procedure TGuiCurveEditor.CancelDrag;
var Mode: TDrag;
begin
  Mode:=FDrag;
  FDrag:=cdNone;
  Pressed:=False;
  if Mode = cdPan then FView:=FStartView
  else if Mode <> cdNone then
  begin
    RestorePoints;
    Changed;
  end;
end;

procedure TGuiCurveEditor.DetachedFromContext;
begin
  inherited;
  if FDrag IN [cdPoint, cdIncoming, cdOutgoing] then RestorePoints;
  if FDrag = cdPan then FView:=FStartView;
  FDrag:=cdNone;
  Pressed:=False;
end;

procedure TGuiCurveEditor.HandleEvent(var AEvent: TGuiEvent);
var Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
  if NOT Guard.Alive then Exit;
  if (AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) AND (FDrag <> cdNone)) then
  begin
    AEvent.Handled:=True;
    CancelDrag;
    Exit;
  end;
  if NOT Enabled then Exit;
  if FDrag <> cdNone then
  begin
    AEvent.Handled:=True;
    if AEvent.Kind = gekMouseMove then DragTo(AEvent)
    else if AEvent.Kind = gekMouseUp then FDrag:=cdNone;
    Exit;
  end;
  case AEvent.Kind of
    gekMouseDown:
    begin
      AEvent.Handled:=AEvent.Button IN [gmbLeft, gmbMiddle];
      StartDrag(AEvent);
    end;
    gekMouseWheel:
    begin
      AEvent.Handled:=True;
      ZoomAt(AEvent.Position, Power(1.2, Sign(AEvent.Delta.Y)));
    end;
    gekKeyDown:
    begin
      AEvent.Handled:=True;
      case AEvent.KeyCode of
        127, 8: if FSelected >= 0 then DeletePoint(FSelected);
        $4000004A: ResetView;
        $40000050: if Count > 0 then SetSelected(Max(0, FSelected - 1));
        $4000004F: if Count > 0 then SetSelected(Min(Count - 1, FSelected + 1));
      else
        AEvent.Handled:=False;
      end;
    end;
  end;
end;

procedure TGuiCurveEditor.DrawGrid(ACanvas: TGuiCanvas);
var I, XStride, YStride: Integer;
    A, B, P: TGuiPoint;
    C, Ink: TGuiColor;
    R: TGuiRect;
    S: String;
  function AxisStride(ASpan, ASpacing: TGuiFloat): Integer;
  begin
    Result:=Min(FGrid, Max(1, Ceil(ASpacing * FGrid / Max(1, ASpan))));
    while FGrid MOD Result <> 0 do Inc(Result);
  end;
begin
  R:=Plot;
  A:=CurveToScreen(GuiPoint(0, 0));
  B:=CurveToScreen(GuiPoint(1, 1));
  Ink:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.62);
  XStride:=AxisStride(B.X - A.X, 64);
  YStride:=AxisStride(A.Y - B.Y, 28);
  for I:=0 to FGrid do
  begin
    P:=CurveToScreen(GuiPoint(I / FGrid, I / FGrid));
    S:=IntToStr(Round(I * 100 / FGrid)) + '%';
    if (P.X >= R.Left - 1) AND (P.X <= R.Left + R.Width + 1) then
    begin
      C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.085);
      if I MOD XStride = 0 then C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.17);
      ACanvas.FillRect(GuiRect(P.X, R.Top, 1, R.Height), C);
      if I MOD XStride = 0 then DrawControlText(ACanvas, S, GuiRect(P.X - 20, R.Top + R.Height + 4, 40, 20), Ink, ghtaCenter);
    end;
    if (P.Y >= R.Top - 1) AND (P.Y <= R.Top + R.Height + 1) then
    begin
      C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.085);
      if I MOD YStride = 0 then C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.17);
      ACanvas.FillRect(GuiRect(R.Left, P.Y, R.Width, 1), C);
      if I MOD YStride = 0 then DrawControlText(ACanvas, S, GuiRect(R.Left - 41, P.Y - 10, 34, 20), Ink, ghtaRight);
    end;
  end;
end;

procedure TGuiCurveEditor.DrawPoints(ACanvas: TGuiCanvas);
var I: Integer;
    A, B, P: TGuiPoint;
    Accent, Ink: TGuiColor;
    R: TGuiRect;
  procedure Dot(const APoint: TGuiPoint; ARadius: TGuiFloat; const AColor: TGuiColor);
  var Box: TGuiRect;
  begin
    Box:=GuiRect(APoint.X - ARadius, APoint.Y - ARadius, 2 * ARadius, 2 * ARadius);
    ACanvas.FillRoundedRect(Box, ARadius, AColor);
    ACanvas.DrawRoundedBorder(Box, ARadius, 1, Style.BackgroundColor);
  end;
  procedure Handle(const APosition: TGuiPoint);
  var H: TGuiPoint;
  begin
    H:=CurveToScreen(APosition);
    ACanvas.DrawLine(P, H, 1, Style.TextColor);
    Dot(H, 4, Style.TextColor);
  end;
begin
  R:=Plot;
  Accent:=Style.FocusedBorderColor;
  Ink:=GuiColor(74, 194, 227);
  for I:=0 to Count - 2 do
  begin
    A:=CurveToScreen(FPoints[I].Position);
    B:=CurveToScreen(FPoints[I + 1].Position);
    case FPoints[I].Interpolation of
      gciHold:
      begin
        ACanvas.DrawLine(A, GuiPoint(B.X, A.Y), 2, Ink);
        ACanvas.DrawLine(GuiPoint(B.X, A.Y), B, 2, Ink);
      end;
      gciLinear: ACanvas.DrawLine(A, B, 2, Ink);
      gciBezier: GuiDrawBezier(ACanvas, A, CurveToScreen(FPoints[I].Outgoing), CurveToScreen(FPoints[I + 1].Incoming), B, 2, Ink);
    end;
  end;
  for I:=0 to Count - 1 do
  begin
    P:=CurveToScreen(FPoints[I].Position);
    if I = FSelected then
    begin
      if (I > 0) AND (FPoints[I - 1].Interpolation = gciBezier) then Handle(FPoints[I].Incoming);
      if (I < Count - 1) AND (FPoints[I].Interpolation = gciBezier) then Handle(FPoints[I].Outgoing);
      Dot(P, 7, Accent);
      Dot(P, 3, Style.TextColor);
    end
    else Dot(P, 5, Ink);
  end;
  if FShowPreview then
  begin
    P:=CurveToScreen(GuiPoint(FPreviewTime, Evaluate(FPreviewTime)));
    ACanvas.FillRect(GuiRect(P.X, R.Top, 1, R.Height), Accent);
    Dot(P, 5, Style.TextColor);
  end;
end;

procedure TGuiCurveEditor.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  ACanvas.FillRoundedRect(R, Style.CornerRadius, Style.BackgroundColor);
  ACanvas.PushClipRect(R);
  try
    DrawGrid(ACanvas);
    ACanvas.PushClipRect(GuiInflateRect(Plot, GuiBox(-8)));
    try
      DrawPoints(ACanvas);
    finally
      ACanvas.PopClipRect;
    end;
  finally
    ACanvas.PopClipRect;
  end;
  DrawControlBorder(ACanvas, R, Style.BorderColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

end.
