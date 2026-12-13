unit PasSDL3.GUI.Controls.Keyframes;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Curves;

type
  TGuiKeyframeEditor = class(TGuiContainer)
  private
    FCurves: array of TGuiCurveEditor;
    FDuration, FPlayhead, FSnap: Int64;
    FTrack, FDrag: Integer;
    FStartX, FOrigin: TGuiFloat;
    FShowCurve, FSync: Boolean;
    FOnSelect, FOnChange, FOnSeek: TGuiNotifyEvent;
    function GetCount: Integer;
    function GetTrack(AIndex: Integer): TGuiCurveEditor;
    function GetSelected: Integer;
    procedure SetTrack(AIndex: Integer);
    procedure SetShowCurve(AValue: Boolean);
    procedure SetPlayhead(AValue: Int64);
    procedure SetDuration(AValue: Int64);
    procedure SetSnap(AValue: Int64);
    procedure UpdateCurves;
    procedure CurveChanged(Sender: TGuiControl);
    procedure CurveSelected(Sender: TGuiControl);
    function Lanes: TGuiRect;
    function RowHeight: TGuiFloat;
    function TimeAt(X: TGuiFloat; AFree: Boolean): Int64;
    procedure Input(var AEvent: TGuiEvent);
    procedure Drag(X: TGuiFloat; AFree: Boolean);
    procedure SetMode(AMode: TGuiCurveInterpolation);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddTrack(const AName: String): Integer;
    procedure Remove(AControl: TGuiControl); override;
    procedure ClearTracks;
    function AddKey(ATrack: Integer; ATime: Int64; AValue: TGuiFloat; AMode: TGuiCurveInterpolation = gciBezier): Integer;
    procedure SelectKey(ATrack, AKey: Integer);
    procedure MoveKey(ATrack, AKey: Integer; ATime: Int64);
    function KeyTime(ATrack, AKey: Integer): Int64;
    function KeyCenter(ATrack, AKey: Integer): TGuiPoint;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Tracks[AIndex: Integer]: TGuiCurveEditor read GetTrack;
    property TrackCount: Integer read GetCount;
    property ActiveTrack: Integer read FTrack write SetTrack;
    property SelectedKey: Integer read GetSelected;
    property ShowCurve: Boolean read FShowCurve write SetShowCurve;
    property Duration: Int64 read FDuration write SetDuration;
    property PlayheadTime: Int64 read FPlayhead write SetPlayhead;
    property SnapInterval: Int64 read FSnap write SetSnap;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property OnSeek: TGuiNotifyEvent read FOnSeek write FOnSeek;
  end;

implementation

uses SysUtils, Math, PasSDL3.GUI.Graph;

constructor TGuiKeyframeEditor.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 680, 320);
  TabStop:=True;
  CanFocus:=True;
  ClipChildren:=True;
  FTrack:=-1;
  FDrag:=-1;
  FDuration:=10000;
  FSnap:=100;
  FShowCurve:=True;
end;

function TGuiKeyframeEditor.GetCount: Integer;
begin
  Result:=Length(FCurves);
end;

function TGuiKeyframeEditor.GetTrack(AIndex: Integer): TGuiCurveEditor;
begin
  if (AIndex < 0) OR (AIndex >= TrackCount) then raise ERangeError.Create('Invalid keyframe track');
  Result:=FCurves[AIndex];
end;

function TGuiKeyframeEditor.GetSelected: Integer;
begin
  if FTrack < 0 then Exit(-1);
  Result:=Tracks[FTrack].SelectedIndex;
end;

function TGuiKeyframeEditor.Lanes: TGuiRect;
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiInflateRect(R, GuiBoxLTRB(Min(156, R.Width * 0.30), 30, 14, 8));
  if FShowCurve AND (R.Height >= 170) then Result.Height:=Min(Result.Height * 0.50, 34 * Max(1, TrackCount));
end;

function TGuiKeyframeEditor.RowHeight: TGuiFloat;
begin
  Result:=Lanes.Height / Max(1, TrackCount);
end;

procedure TGuiKeyframeEditor.UpdateCurves;
var I: Integer;
    Top: TGuiFloat;
begin
  Top:=Lanes.Height + 38;
  for I:=0 to High(FCurves) do
  begin
    FCurves[I].Visible:=FShowCurve AND (I = FTrack) AND (Bounds.Height >= 170);
    FCurves[I].Bounds:=GuiRect(8, Top, Max(0, Bounds.Width - 16), Max(0, Bounds.Height - Top - 8));
    FCurves[I].PreviewTime:=FPlayhead / FDuration;
  end;
end;

procedure TGuiKeyframeEditor.Arrange(const ABounds: TGuiRect);
begin
  Bounds:=ABounds;
  UpdateCurves;
  inherited;
end;

procedure TGuiKeyframeEditor.SetShowCurve(AValue: Boolean);
begin
  FShowCurve:=AValue;
  UpdateCurves;
end;

procedure TGuiKeyframeEditor.SetTrack(AIndex: Integer);
begin
  if AIndex = FTrack then Exit;
  GetTrack(AIndex);
  FTrack:=AIndex;
  FDrag:=-1;
  UpdateCurves;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiKeyframeEditor.SetDuration(AValue: Int64);
begin
  if (AValue <= 0) OR (AValue > High(Integer)) then raise EArgumentException.Create('Duration must be 1..2147483647 ms');
  FDuration:=AValue;
  FDrag:=-1;
  UpdateCurves;
  SetPlayhead(Min(FPlayhead, FDuration));
end;

procedure TGuiKeyframeEditor.SetSnap(AValue: Int64);
begin
  if (AValue < 0) OR (AValue > High(Integer)) then raise EArgumentException.Create('Invalid snap interval');
  FSnap:=AValue;
end;

procedure TGuiKeyframeEditor.SetPlayhead(AValue: Int64);
var I: Integer;
begin
  AValue:=EnsureRange(AValue, Int64(0), FDuration);
  if AValue = FPlayhead then Exit;
  FPlayhead:=AValue;
  for I:=0 to High(FCurves) do FCurves[I].PreviewTime:=FPlayhead / FDuration;
  if Assigned(FOnSeek) then FOnSeek(Self);
end;

function TGuiKeyframeEditor.AddTrack(const AName: String): Integer;
var Curve: TGuiCurveEditor;
begin
  Curve:=TGuiCurveEditor.Create;
  Curve.Caption:=AName;
  Curve.ShowPreview:=True;
  Curve.OnChange:=CurveChanged;
  Curve.OnSelect:=CurveSelected;
  Add(Curve);
  Result:=TrackCount;
  SetLength(FCurves, Result + 1);
  FCurves[Result]:=Curve;
  if FTrack < 0 then FTrack:=0;
  UpdateCurves;
end;

procedure TGuiKeyframeEditor.Remove(AControl: TGuiControl);
var I, J: Integer;
begin
  for I:=0 to High(FCurves) do
    if FCurves[I] = AControl then
    begin
      FCurves[I].OnChange:=nil;
      FCurves[I].OnSelect:=nil;
      FDrag:=-1;
      if FTrack > I then Dec(FTrack);
      for J:=I to High(FCurves) - 1 do FCurves[J]:=FCurves[J + 1];
      SetLength(FCurves, TrackCount - 1);
      FTrack:=Min(FTrack, High(FCurves));
      UpdateCurves;
      Break;
    end;
  inherited;
end;

procedure TGuiKeyframeEditor.ClearTracks;
begin
  while TrackCount > 0 do FCurves[High(FCurves)].Free;
end;

procedure TGuiKeyframeEditor.CurveChanged(Sender: TGuiControl);
begin
  if NOT FSync AND Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiKeyframeEditor.CurveSelected(Sender: TGuiControl);
begin
  if NOT FSync AND Assigned(FOnSelect) then FOnSelect(Self);
end;

function TGuiKeyframeEditor.AddKey(ATrack: Integer; ATime: Int64; AValue: TGuiFloat; AMode: TGuiCurveInterpolation): Integer;
begin
  if (ATime < 0) OR (ATime > FDuration) then raise EArgumentException.Create('Key outside duration');
  Result:=Tracks[ATrack].AddPoint(ATime / FDuration, AValue, AMode);
end;

procedure TGuiKeyframeEditor.SelectKey(ATrack, AKey: Integer);
begin
  FSync:=True;
  try
    Tracks[ATrack].SelectedIndex:=AKey;
  finally
    FSync:=False;
  end;
  FTrack:=ATrack;
  FDrag:=-1;
  UpdateCurves;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

function TGuiKeyframeEditor.KeyTime(ATrack, AKey: Integer): Int64;
begin
  Result:=Round(Tracks[ATrack].Points[AKey].Position.X * (FDuration * 1.0));
end;

procedure TGuiKeyframeEditor.MoveKey(ATrack, AKey: Integer; ATime: Int64);
var Curve: TGuiCurveEditor;
begin
  Curve:=Tracks[ATrack];
  Curve.MovePoint(AKey, EnsureRange(ATime, Int64(0), FDuration) / FDuration, Curve.Points[AKey].Position.Y);
end;

function TGuiKeyframeEditor.KeyCenter(ATrack, AKey: Integer): TGuiPoint;
var R: TGuiRect;
begin
  R:=Lanes;
  Result:=GuiPoint(R.Left + R.Width * Tracks[ATrack].Points[AKey].Position.X, R.Top + (ATrack + 0.5) * RowHeight);
end;

function TGuiKeyframeEditor.TimeAt(X: TGuiFloat; AFree: Boolean): Int64;
var R: TGuiRect;
begin
  R:=Lanes;
  Result:=Round(EnsureRange((X - R.Left) / Max(1, R.Width), 0.0, 1.0) * FDuration);
  if NOT AFree AND (FSnap > 0) AND (Result < FDuration) then Result:=Min(FDuration, Round(Result / FSnap) * FSnap);
end;

procedure TGuiKeyframeEditor.SetMode(AMode: TGuiCurveInterpolation);
begin
  if SelectedKey >= 0 then Tracks[FTrack].SetInterpolation(SelectedKey, AMode);
end;

procedure TGuiKeyframeEditor.Drag(X: TGuiFloat; AFree: Boolean);
var T: Int64;
    I: Integer;
begin
  if FDrag = -2 then SetPlayhead(TimeAt(X, AFree))
  else if (FDrag >= 0) AND (FTrack >= 0) AND (FDrag < Tracks[FTrack].Count) then
  begin
    I:=FDrag;
    T:=TimeAt(X - FStartX + Lanes.Left + FOrigin * Lanes.Width, AFree);
    MoveKey(FTrack, I, T);
  end;
end;

procedure TGuiKeyframeEditor.Input(var AEvent: TGuiEvent);
var P: TGuiPoint;
    R: TGuiRect;
    I, J: Integer;
    T, Step: Int64;
    Curve: TGuiCurveEditor;
    FreeMove: Boolean;
begin
  P:=AEvent.Position;
  R:=Lanes;
  FreeMove:=gemAlt IN AEvent.Modifiers;
  if AEvent.Kind IN [gekBlur, gekCancel] then FDrag:=-1;
  if NOT Enabled OR (TrackCount = 0) then Exit;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if P.Y < R.Top then
    begin
      FDrag:=-2;
      Drag(P.X, FreeMove);
      Exit;
    end;
    I:=Floor((P.Y - R.Top) / Max(1, RowHeight));
    if (I < 0) OR (I >= TrackCount) then Exit;
    Curve:=Tracks[I];
    for J:=0 to Curve.Count - 1 do
      if GuiNearPoint(P, KeyCenter(I, J), 9) then
      begin
        FTrack:=I;
        UpdateCurves;
        FStartX:=P.X;
        FOrigin:=Curve.Points[J].Position.X;
        FDrag:=J;
        if Curve.SelectedIndex <> J then Curve.SelectedIndex:=J
        else CurveSelected(Curve);
        Exit;
      end;
    if (P.X >= R.Left) AND (AEvent.Clicks >= 2) then
    begin
      FTrack:=I;
      UpdateCurves;
      T:=TimeAt(P.X, FreeMove);
      AddKey(I, T, Curve.Evaluate(T / FDuration));
    end
    else SetTrack(I);
    Exit;
  end;
  if (FDrag <> -1) AND (AEvent.Kind = gekMouseMove) then
  begin
    AEvent.Handled:=True;
    Drag(P.X, FreeMove);
    Exit;
  end;
  if AEvent.Kind = gekMouseUp then FDrag:=-1;
  if AEvent.Kind <> gekKeyDown then Exit;
  AEvent.Handled:=True;
  I:=SelectedKey;
  Step:=Max(Int64(1), FSnap);
  if FreeMove then Step:=1;
  case AEvent.KeyCode of
    27:
    begin
      J:=FDrag;
      FDrag:=-1;
      if J >= 0 then MoveKey(FTrack, J, Round(FOrigin * FDuration));
    end;
    49: SetMode(gciHold);
    50: SetMode(gciLinear);
    51: SetMode(gciBezier);
    127, 8: if I >= 0 then Tracks[FTrack].DeletePoint(I);
    $40000052: SetTrack(Max(0, FTrack - 1));
    $40000051: SetTrack(Min(TrackCount - 1, FTrack + 1));
    $40000050, $4000004F:
    begin
      if AEvent.KeyCode = $40000050 then Step:=-Step;
      if I >= 0 then MoveKey(FTrack, I, KeyTime(FTrack, I) + Step) else SetPlayhead(FPlayhead + Step);
    end;
  else
    AEvent.Handled:=False;
  end;
end;

procedure TGuiKeyframeEditor.HandleEvent(var AEvent: TGuiEvent);
var Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
    if Guard.Alive then Input(AEvent);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiKeyframeEditor.DetachedFromContext;
begin
  FDrag:=-1;
  inherited;
end;

procedure TGuiKeyframeEditor.PaintSelf(ACanvas: TGuiCanvas);
var R, B, Row: TGuiRect;
    I, J: Integer;
    P: TGuiPoint;
    C, Line: TGuiColor;
    X, Y, W, Head: TGuiFloat;
    S: String;
begin
  B:=AbsoluteBounds;
  R:=Lanes;
  ACanvas.DrawSurface(Style.Background, B, Style.CornerRadius);
  Line:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13);
  ACanvas.PushClipRect(B);
  try
    Head:=Floor(R.Left + R.Width * (FPlayhead / FDuration));
    ACanvas.FillRect(GuiRect(B.Left + 1, B.Top + 1, B.Width - 2, R.Top - B.Top - 1),
      GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.045));
    if (FTrack >= 0) AND (FTrack < TrackCount) then
    begin
      Row:=GuiRect(B.Left + 2, R.Top + FTrack * RowHeight, B.Width - 4, RowHeight);
      ACanvas.DrawSurface(Style.Selection, Row, 0);
      ACanvas.FillRect(GuiRect(Row.Left, Row.Top + 4, 2, Max(0, Row.Height - 8)), Style.CheckedBorderColor);
    end;
    DrawControlText(ACanvas, FormatFloat('0.000', FPlayhead / 1000) + ' s', GuiRect(B.Left + 12, B.Top, R.Left - B.Left - 16, 30), Style.TextColor);
    for I:=0 to 10 do
    begin
      X:=R.Left + R.Width * I / 10;
      ACanvas.FillRect(GuiRect(Round(X), R.Top - 5, 1, R.Height + 5), Line);
      if (I < 10) AND (R.Width > 400) then
        for J:=1 to 3 do
          ACanvas.FillRect(GuiRect(Round(X + J * R.Width / 40), R.Top - 3, 1, 3), Line);
      if (I < 10) AND (NOT Odd(I) OR (R.Width > 520)) then
      begin
        S:=FormatFloat('0.##', FDuration / 10000 * I);
        W:=ACanvas.MeasureText(S).Width;
        if (X + 4 >= Head + 8) OR (X + 4 + W < Head - 8) then
          DrawControlText(ACanvas, S, GuiRect(X + 4, B.Top, R.Width / 5, 26), Style.DisabledTextColor);
      end;
    end;
    for I:=0 to TrackCount - 1 do
    begin
      Row:=GuiRect(B.Left + 2, R.Top + I * RowHeight, B.Width - 4, RowHeight);
      ACanvas.FillRect(GuiRect(Row.Left, Row.Top, Row.Width, 1), Style.BorderColor);
      S:=Tracks[I].Caption;
      DrawControlText(ACanvas, S, GuiRect(Row.Left + 10, Row.Top, R.Left - Row.Left - 22, Row.Height), Style.TextColor);
      if Tracks[I].Count > 1 then
      begin
        P:=KeyCenter(I, 0);
        ACanvas.FillRect(GuiRect(P.X, Round(P.Y), KeyCenter(I, Tracks[I].Count - 1).X - P.X, 1), Line);
      end;
      for J:=0 to Tracks[I].Count - 1 do
      begin
        P:=KeyCenter(I, J);
        X:=P.X;
        Y:=P.Y;
        W:=Min(6, Row.Height * 0.35);
        if (I = FTrack) AND (J = SelectedKey) then
        begin
          C:=Style.CheckedBorderColor;
          W:=W + 2;
        end
        else C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.68);
        ACanvas.FillConvexPolygon([GuiPoint(X, Y - W), GuiPoint(X + W, Y), GuiPoint(X, Y + W), GuiPoint(X - W, Y)], C);
      end;
    end;
    X:=Head;
    C:=GuiColor(229, 80, 69);
    ACanvas.FillRect(GuiRect(Round(X), B.Top + 8, 1, R.Height + 22), C);
    ACanvas.FillConvexPolygon([GuiPoint(X - 6, B.Top + 3), GuiPoint(X + 6, B.Top + 3), GuiPoint(X + 6, B.Top + 12),
      GuiPoint(X, B.Top + 18), GuiPoint(X - 6, B.Top + 12)], C);
  finally
    ACanvas.PopClipRect;
  end;
  DrawControlBorder(ACanvas, B, Style.BorderColor);
end;

end.
