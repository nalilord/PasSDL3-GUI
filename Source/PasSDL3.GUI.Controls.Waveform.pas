unit PasSDL3.GUI.Controls.Waveform;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiWaveMarker = record
  private
    FSample: Integer;
    FCaption: String;
  public
    property Sample: Integer read FSample;
    property Caption: String read FCaption;
  end;

  TGuiWaveform = class(TGuiControl)
  private type
    TPeak = record
      FLow, FHigh: Single;
    end;
  private
    FSamples: array of Single;
    FPeaks: array of TPeak;
    FMarkers: array of TGuiWaveMarker;
    FRate, FHead, FFirst, FSpan, FAnchor, FLeft, FRight, FStart: Integer;
    FSelecting, FPanning: Boolean;
    FDragX: TGuiFloat;
    FOnSeek, FOnSelect, FOnMarkers: TGuiNotifyEvent;
    function GetCount: Integer;
    function GetMarkerCount: Integer;
    function GetMarker(I: Integer): TGuiWaveMarker;
    function GetTime: Int64;
    procedure SetTime(AValue: Int64);
    procedure SetHead(AValue: Integer);
    function Plot: TGuiRect;
    procedure Input(var AEvent: TGuiEvent);
    procedure MarkerChanged;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure SetSamples(const AData: array of Single; ASampleRate: Integer);
    procedure GetPeak(AFrom, ATo: Integer; out ALow, AHigh: Single);
    function AddMarker(ASample: Integer; const ACaption: String = ''): Integer;
    procedure RemoveMarker(AIndex: Integer);
    procedure SelectRange(AFrom, ATo: Integer);
    procedure SetView(AFirst, ACount: Integer);
    procedure ZoomAt(AX, AFactor: TGuiFloat);
    function SampleToX(ASample: Integer): TGuiFloat;
    function XToSample(AX: TGuiFloat): Integer;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property SampleRate: Integer read FRate;
    property SampleCount: Integer read GetCount;
    property FirstSample: Integer read FFirst;
    property VisibleSamples: Integer read FSpan;
    property Playhead: Integer read FHead write SetHead;
    property PlayheadTime: Int64 read GetTime write SetTime;
    property SelectionStart: Integer read FLeft;
    property SelectionEnd: Integer read FRight;
    property MarkerCount: Integer read GetMarkerCount;
    property Markers[AIndex: Integer]: TGuiWaveMarker read GetMarker;
    property OnSeek: TGuiNotifyEvent read FOnSeek write FOnSeek;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property OnMarkersChanged: TGuiNotifyEvent read FOnMarkers write FOnMarkers;
  end;

implementation

uses SysUtils, Math;

const
  BLOCK_SIZE = 256;

constructor TGuiWaveform.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 640, 180);
  FRate:=48000;
end;

function TGuiWaveform.GetCount: Integer;
begin
  Result:=Length(FSamples);
end;

function TGuiWaveform.GetMarkerCount: Integer;
begin
  Result:=Length(FMarkers);
end;

function TGuiWaveform.GetMarker(I: Integer): TGuiWaveMarker;
begin
  if (I < 0) OR (I >= MarkerCount) then raise ERangeError.Create('Invalid marker');
  Result:=FMarkers[I];
end;

procedure TGuiWaveform.SetSamples(const AData: array of Single; ASampleRate: Integer);
var I, J: Integer;
begin
  if ASampleRate < 1 then raise EArgumentException.Create('A positive sample rate is required');
  FRate:=ASampleRate;
  FSelecting:=False;
  FPanning:=False;
  FMarkers:=nil;
  FHead:=0;
  FLeft:=0;
  FRight:=0;
  SetLength(FSamples, Length(AData));
  SetLength(FPeaks, (SampleCount + BLOCK_SIZE - 1) DIV BLOCK_SIZE);
  for I:=0 to High(AData) do
  begin
    if IsNan(AData[I]) OR IsInfinite(AData[I]) then FSamples[I]:=0
    else FSamples[I]:=EnsureRange(AData[I], -1.0, 1.0);
    J:=I DIV BLOCK_SIZE;
    if (I MOD BLOCK_SIZE) = 0 then
    begin
      FPeaks[J].FLow:=FSamples[I];
      FPeaks[J].FHigh:=FSamples[I];
    end
    else
    begin
      FPeaks[J].FLow:=Min(FPeaks[J].FLow, FSamples[I]);
      FPeaks[J].FHigh:=Max(FPeaks[J].FHigh, FSamples[I]);
    end;
  end;
  SetView(0, SampleCount);
end;

procedure TGuiWaveform.GetPeak(AFrom, ATo: Integer; out ALow, AHigh: Single);
var J: Integer;
begin
  if (AFrom < 0) OR (ATo <= AFrom) OR (ATo > SampleCount) then raise ERangeError.Create('Invalid sample interval');
  ALow:=1;
  AHigh:=-1;
  while AFrom < ATo do
  begin
    if (AFrom MOD BLOCK_SIZE = 0) AND (ATo - AFrom >= BLOCK_SIZE) then
    begin
      J:=AFrom DIV BLOCK_SIZE;
      ALow:=Min(ALow, FPeaks[J].FLow);
      AHigh:=Max(AHigh, FPeaks[J].FHigh);
      Inc(AFrom, BLOCK_SIZE);
    end
    else
    begin
      ALow:=Min(ALow, FSamples[AFrom]);
      AHigh:=Max(AHigh, FSamples[AFrom]);
      Inc(AFrom);
    end;
  end;
end;

procedure TGuiWaveform.MarkerChanged;
begin
  if Assigned(FOnMarkers) then FOnMarkers(Self);
end;

function TGuiWaveform.AddMarker(ASample: Integer; const ACaption: String): Integer;
begin
  if (ASample < 0) OR (ASample > SampleCount) then raise ERangeError.Create('Invalid marker position');
  Result:=MarkerCount;
  SetLength(FMarkers, Result + 1);
  FMarkers[Result].FSample:=ASample;
  FMarkers[Result].FCaption:=ACaption;
  MarkerChanged;
end;

procedure TGuiWaveform.RemoveMarker(AIndex: Integer);
var I: Integer;
begin
  GetMarker(AIndex);
  for I:=AIndex to MarkerCount - 2 do FMarkers[I]:=FMarkers[I + 1];
  SetLength(FMarkers, MarkerCount - 1);
  MarkerChanged;
end;

procedure TGuiWaveform.SetHead(AValue: Integer);
begin
  AValue:=EnsureRange(AValue, 0, SampleCount);
  if AValue = FHead then Exit;
  FHead:=AValue;
  if Assigned(FOnSeek) then FOnSeek(Self);
end;

function TGuiWaveform.GetTime: Int64;
begin
  Result:=Round(Int64(FHead) * 1000 / FRate);
end;

procedure TGuiWaveform.SetTime(AValue: Int64);
begin
  SetHead(Round(EnsureRange(AValue * 0.001 * FRate, 0.0, SampleCount * 1.0)));
end;

procedure TGuiWaveform.SelectRange(AFrom, ATo: Integer);
var L, H: Integer;
begin
  L:=EnsureRange(Min(AFrom, ATo), 0, SampleCount);
  H:=EnsureRange(Max(AFrom, ATo), 0, SampleCount);
  if (FLeft = L) AND (FRight = H) then Exit;
  FLeft:=L;
  FRight:=H;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiWaveform.SetView(AFirst, ACount: Integer);
begin
  FSpan:=Min(SampleCount, Max(1, ACount));
  FFirst:=EnsureRange(AFirst, 0, SampleCount - FSpan);
end;

function TGuiWaveform.Plot: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBoxLTRB(9, 29, 9, 9));
end;

function TGuiWaveform.SampleToX(ASample: Integer): TGuiFloat;
begin
  Result:=Plot.Left + (ASample - FFirst) / Max(1, FSpan) * Plot.Width;
end;

function TGuiWaveform.XToSample(AX: TGuiFloat): Integer;
begin
  Result:=FFirst + Round(EnsureRange((AX - Plot.Left) / Max(1, Plot.Width), 0.0, 1.0) * FSpan);
end;

procedure TGuiWaveform.ZoomAt(AX, AFactor: TGuiFloat);
var Span, Anchor: Integer;
    Ratio: Double;
begin
  if IsNan(AFactor) OR IsInfinite(AFactor) OR (AFactor <= 0) then raise EArgumentException.Create('Zoom must be positive');
  Ratio:=EnsureRange((AX - Plot.Left) / Max(1, Plot.Width), 0.0, 1.0);
  Anchor:=XToSample(AX);
  Span:=Min(SampleCount, Max(1, Round(Min(SampleCount * 1.0, FSpan / AFactor))));
  SetView(Anchor - Round(Span * Ratio), Span);
end;

procedure TGuiWaveform.Input(var AEvent: TGuiEvent);
var X: TGuiFloat;
    S, I, Step: Integer;
begin
  if AEvent.Kind IN [gekBlur, gekCancel, gekMouseUp] then
  begin
    FSelecting:=False;
    FPanning:=False;
  end;
  if NOT Enabled OR (SampleCount = 0) then Exit;
  X:=AEvent.Position.X;
  S:=XToSample(X);
  AEvent.Handled:=True;
  case AEvent.Kind of
    gekMouseDown:
    begin
      if AEvent.Button = gmbMiddle then
      begin
        FPanning:=True;
        FStart:=FFirst;
        FDragX:=X;
      end
      else if AEvent.Button = gmbRight then
      begin
        for I:=0 to MarkerCount - 1 do
          if Abs(SampleToX(FMarkers[I].Sample) - X) < 6 then
          begin
            RemoveMarker(I);
            Exit;
          end;
        AddMarker(S);
      end
      else if AEvent.Button = gmbLeft then
      begin
        FAnchor:=S;
        FSelecting:=AEvent.Position.Y >= Plot.Top;
        if NOT FSelecting then
          for I:=0 to MarkerCount - 1 do
            if Abs(SampleToX(FMarkers[I].Sample) - X) < 7 then S:=FMarkers[I].Sample;
        SetHead(S);
      end;
    end;
    gekMouseMove:
      if FPanning then SetView(FStart + Round((FDragX - X) * FSpan / Max(1, Plot.Width)), FSpan)
      else if FSelecting then SelectRange(FAnchor, S)
      else if Pressed then SetHead(S)
      else AEvent.Handled:=False;
    gekMouseWheel: if AEvent.Delta.Y > 0 then ZoomAt(X, 1.5) else ZoomAt(X, 1 / 1.5);
    gekKeyDown:
    begin
      Step:=Max(1, FSpan DIV 100);
      case AEvent.KeyCode of
        27: SelectRange(0, 0);
        77, 109: AddMarker(FHead);
        $4000004A: SetView(0, SampleCount);
        $40000050: SetHead(FHead - Step);
        $4000004F: SetHead(Min(Int64(SampleCount), Int64(FHead) + Step));
      else
        AEvent.Handled:=False;
      end;
    end;
  else
    AEvent.Handled:=False;
  end;
end;

procedure TGuiWaveform.HandleEvent(var AEvent: TGuiEvent);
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

procedure TGuiWaveform.DetachedFromContext;
begin
  FPanning:=False;
  FSelecting:=False;
  inherited;
end;

procedure TGuiWaveform.PaintSelf(ACanvas: TGuiCanvas);
var R, LabelRect: TGuiRect;
    I, A, B, W: Integer;
    X, Y, Mid, H, Prev, L, U: TGuiFloat;
    Step, Tick, Base: Double;
    Lo, Hi: Single;
    C, Ink: TGuiColor;
    S: String;
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  R:=Plot;
  if (R.Width < 1) OR (R.Height < 1) then Exit;
  if SampleCount = 0 then
  begin
    DrawControlText(ACanvas, 'No audio', R, Style.DisabledTextColor, ghtaCenter);
    Exit;
  end;
  Mid:=R.Top + R.Height / 2;
  H:=R.Height * 0.46;
  W:=Max(1, Round(R.Width));
  Ink:=GuiColor(84, 184, 164);
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.12);
  ACanvas.PushClipRect(GuiInflateRect(AbsoluteBounds, GuiBox(2)));
  try
    L:=Max(R.Left, SampleToX(FLeft));
    U:=Min(R.Left + R.Width, SampleToX(FRight));
    if U > L then
    begin
      ACanvas.DrawSurface(Style.Selection, GuiRect(L, R.Top, U - L, R.Height), 0);
      if FLeft >= FFirst then ACanvas.FillRect(GuiRect(Round(L), R.Top, 1, R.Height), Style.FocusedBorderColor);
      if FRight < FFirst + FSpan then ACanvas.FillRect(GuiRect(Round(U), R.Top, 1, R.Height), Style.FocusedBorderColor);
    end;
    Step:=FSpan / FRate * 76 / W;
    Base:=Power(10, Floor(Log10(Step)));
    if Step <= Base then Step:=Base
    else if Step <= 2 * Base then Step:=2 * Base
    else if Step <= 5 * Base then Step:=5 * Base
    else Step:=10 * Base;
    Step:=Max(Step, 1 / FRate);
    Tick:=Ceil(FFirst / FRate / Step) * Step;
    while Tick * FRate < FFirst + FSpan do
    begin
      X:=R.Left + (Tick * FRate - FFirst) / FSpan * R.Width;
      ACanvas.FillRect(GuiRect(Round(X), R.Top, 1, R.Height), C);
      S:=FormatFloat('0.0#####', Tick) + ' s';
      if X + 6 + ACanvas.MeasureText(S).Width < R.Left + R.Width then
        DrawControlText(ACanvas, S, GuiRect(X + 4, R.Top - 26, 78, 24), Style.DisabledTextColor);
      Tick:=Tick + Step;
    end;
    ACanvas.FillRect(GuiRect(R.Left, Round(Mid), R.Width, 1), C);
    Prev:=Mid;
    for I:=0 to W - 1 do
    begin
      A:=FFirst + Int64(I) * FSpan DIV W;
      B:=FFirst + Int64(I + 1) * FSpan DIV W;
      GetPeak(A, Max(A + 1, B), Lo, Hi);
      X:=R.Left + I;
      Y:=Mid - Hi * H;
      C:=Ink;
      if (X >= L) AND (X < U) then C:=GuiMixColor(C, Style.TextColor, 0.42);
      if FSpan <= W then
      begin
        if I > 0 then ACanvas.DrawLine(GuiPoint(X - 1, Prev), GuiPoint(X, Y), 1.4, C);
        Prev:=Y;
      end
      else ACanvas.FillRect(GuiRect(X, Y, 1, Max(1, (Hi - Lo) * H)), C);
    end;
    for I:=0 to MarkerCount - 1 do
    begin
      X:=SampleToX(FMarkers[I].Sample);
      if (X < R.Left) OR (X > R.Left + R.Width) then Continue;
      C:=GuiColor(231, 173, 83);
      ACanvas.FillRect(GuiRect(Round(X), R.Top, 1, R.Height), C);
      ACanvas.FillConvexPolygon([GuiPoint(X - 5, R.Top - 9), GuiPoint(X, R.Top), GuiPoint(X + 5, R.Top - 9)], C);
      S:=FMarkers[I].Caption;
      if S <> '' then
      begin
        LabelRect:=GuiRect(X + 3, R.Top + 3, Min(R.Width, ACanvas.MeasureText(S).Width + 12), 21);
        if LabelRect.Left + LabelRect.Width > R.Left + R.Width then LabelRect.Left:=Max(R.Left, X - LabelRect.Width - 3);
        ACanvas.FillRoundedRect(LabelRect, 3, Style.BackgroundColor);
        DrawControlText(ACanvas, S, LabelRect, C, ghtaCenter);
      end;
    end;
    X:=SampleToX(FHead);
    C:=GuiColor(229, 80, 69);
    if (X >= R.Left) AND (X <= R.Left + R.Width) then
    begin
      ACanvas.FillRect(GuiRect(Round(X), R.Top - 4, 1, R.Height + 4), C);
      ACanvas.FillConvexPolygon([GuiPoint(X - 5, R.Top - 6), GuiPoint(X, R.Top), GuiPoint(X + 5, R.Top - 6)], C);
    end;
  finally
    ACanvas.PopClipRect;
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

end.
