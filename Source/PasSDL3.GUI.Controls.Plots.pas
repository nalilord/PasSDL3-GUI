unit PasSDL3.GUI.Controls.Plots;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.DataDisplay;

type
  TGuiMeterBank = class(TGuiDataDisplay)
  private
    FValues, FPrevious: array of TGuiFloat;
    FStarted: UInt64;
    FVisibleSegments: Integer;
    FLabelHeight: TGuiFloat;
    FBands: TGuiValueBands;
    FTrackColor, FFillColor: TGuiColor;
    FSegments: Integer;
    FShowValues: Boolean;
    function GetDisplayValue(AIndex: Integer): TGuiFloat;
    function GetCount: Integer;
    function GetValue(AIndex: Integer): TGuiFloat;
    procedure SetSegments(AValue: Integer);
  protected
    procedure FinishTransition; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure SetValues(const AValues: array of TGuiFloat);
    function HintAt(const APoint: TGuiPoint): String; override;
    property DisplayValues[AIndex: Integer]: TGuiFloat read GetDisplayValue;
    property Count: Integer read GetCount;
    property Values[AIndex: Integer]: TGuiFloat read GetValue;
    property Bands: TGuiValueBands read FBands write FBands;
    property TrackColor: TGuiColor read FTrackColor write FTrackColor;
    property FillColor: TGuiColor read FFillColor write FFillColor;
    property Segments: Integer read FSegments write SetSegments;
    property ShowValues: Boolean read FShowValues write FShowValues;
  end;

  TGuiPlot = class(TGuiDataDisplay)
  private type
    TData = array of TGuiFloat;
    TSeries = record
      FName: String;
      FBands: TGuiValueBands;
      FFillAlpha: Byte;
      FDashed: Boolean;
      FLineWidth: TGuiFloat;
      FColor: TGuiColor;
      FData, FPrevious: TData;
      FStarted: UInt64;
      FHead, FCount: Integer;
    end;
  private
    FLines: array of TSeries;
    FHistory, FCursorIndex: Integer;
    FSampleInterval, FWindowSeconds: Cardinal;
    FSampleAgeMs: Int64;
    FHiddenSamples: Integer;
    FTracking: Boolean;
    FPointer: TGuiPoint;
    FCompact, FBars, FAutoRange, FShowEndpoint: Boolean;
    FGridRows, FGridColumns: Integer;
    FLow, FHigh: TGuiFloat;
    FOnInspect: TGuiNotifyEvent;
    function HasTimeWindow: Boolean;
    function WindowCount(ASeries: Integer): Integer;
    function WindowValue(ASeries, AIndex: Integer): TGuiFloat;
    function MarkerX(const R: TGuiRect; AOrigin, APitch: Double; AIndex: Integer): TGuiFloat;
    procedure HorizontalScale(const R: TGuiRect; ACount: Integer; out AOrigin, APitch: Double);
    function IndexAt(const APoint: TGuiPoint): Integer;
    procedure BeginTransition(ASeries, ACount: Integer);
    function GetDisplaySample(ASeries, AIndex: Integer): TGuiFloat;
    procedure SetHistory(AValue: Integer);
    procedure ValidateSeries(AIndex: Integer);
    function GraphRect: TGuiRect;
    function GetCount: Integer;
    function GetLength(AIndex: Integer): Integer;
    function GetValue(ASeries, AIndex: Integer): TGuiFloat;
    procedure DrawSeries(ACanvas: TGuiCanvas; const R: TGuiRect; ASeries, ACount: Integer; ALow, AHigh: Double);
    procedure SetCursorIndex(AValue: Integer);
  protected
    procedure FinishTransition; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddSeries(const AName: String; const AColor: TGuiColor): Integer;
    procedure SetSeriesStyle(ASeries, AFillAlpha: Integer; ADashed: Boolean = False; ALineWidth: TGuiFloat = 1.2);
    procedure SetSeriesBands(ASeries: Integer; const ABands: TGuiValueBands);
    function SeriesColor(ASeries: Integer; AValue: TGuiFloat): TGuiColor;
    procedure SetSamples(const AValues: array of TGuiFloat; ASeries: Integer = 0);
    procedure PushFrame(const AValues: array of TGuiFloat);
    procedure ClearSamples;
    procedure SetTimeWindow(ASeconds, ALatestAgeMs: Cardinal; ABufferedSamples: Integer = 0);
    procedure SetRange(AMin, AMax: TGuiFloat);
    procedure GetRange(out AMin, AMax: TGuiFloat);
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function HintAt(const APoint: TGuiPoint): String; override;
    property DisplaySamples[ASeries, AIndex: Integer]: TGuiFloat read GetDisplaySample;
    property SampleIntervalSeconds: Cardinal read FSampleInterval write FSampleInterval;
    property SeriesCount: Integer read GetCount;
    property SampleCount[ASeries: Integer]: Integer read GetLength;
    property Samples[ASeries, AIndex: Integer]: TGuiFloat read GetValue;
    property Compact: Boolean read FCompact write FCompact;
    property GridRows: Integer read FGridRows write FGridRows;
    property GridColumns: Integer read FGridColumns write FGridColumns;
    property ShowEndpoint: Boolean read FShowEndpoint write FShowEndpoint;
    property History: Integer read FHistory write SetHistory;
    property AutoRange: Boolean read FAutoRange write FAutoRange;
    property CursorIndex: Integer read FCursorIndex write SetCursorIndex;
    property OnInspect: TGuiNotifyEvent read FOnInspect write FOnInspect;
  end;

  TGuiSparkline = class(TGuiPlot)
  public
    constructor Create; override;
  end;

  TGuiHistogram = class(TGuiPlot)
  public
    constructor Create; override;
    procedure SetDistribution(const AValues: array of TGuiFloat; ABins: Integer; AMin, AMax: TGuiFloat; ASeries: Integer = 0);
  end;

implementation

procedure ValidateNumber(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise ERangeError.Create('Expected a finite sample');
end;

constructor TGuiMeterBank.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 400, 140);
  FSegments:=24;
  ValueSuffix:='%';
  FShowValues:=True;
end;

function TGuiMeterBank.GetCount: Integer;
begin
  Result:=Length(FValues);
end;

function TGuiMeterBank.GetValue(AIndex: Integer): TGuiFloat;
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise ERangeError.Create('Invalid meter index');
  Result:=FValues[AIndex];
end;

procedure TGuiMeterBank.SetSegments(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 512) then raise ERangeError.Create('Expected 1..512 segments');
  FSegments:=AValue;
end;

procedure TGuiMeterBank.FinishTransition;
begin
  FPrevious:=nil;
end;

function TGuiMeterBank.GetDisplayValue(AIndex: Integer): TGuiFloat;
begin
  Result:=Values[AIndex];
  if Length(FPrevious) > 0 then
    Result:=GuiInterpolate(FPrevious[AIndex], Result, TransitionProgress(FStarted));
end;

procedure TGuiMeterBank.SetValues(const AValues: array of TGuiFloat);
var I: Integer;
    T: TGuiFloat;
    Changed: Boolean;
begin
  Changed:=Length(AValues) <> Count;
  for I:=0 to High(AValues) do
  begin
    ValidateNumber(AValues[I]);
    if NOT Changed then Changed:=FValues[I] <> EnsureRange(AValues[I], 0, 100);
  end;
  if NOT Changed then Exit;
  if (TransitionMs > 0) AND (Length(AValues) = Count) then
  begin
    T:=1;
    if Length(FPrevious) > 0 then T:=TransitionProgress(FStarted);
    SetLength(FPrevious, Count);
    for I:=0 to Count - 1 do FPrevious[I]:=GuiInterpolate(FPrevious[I], FValues[I], T);
    FStarted:=AnimationTime;
  end else
    FinishTransition;
  SetLength(FValues, Length(AValues));
  for I:=0 to High(AValues) do FValues[I]:=EnsureRange(AValues[I], 0, 100);
end;

function TGuiMeterBank.HintAt(const APoint: TGuiPoint): String;
var B: TGuiRect;
    I, J: Integer;
begin
  Result:=inherited;
  B:=AbsoluteBounds;
  if NOT ShowDataHints OR NOT Enabled OR (Count = 0) OR (B.Width <= 0) OR NOT GuiRectContains(B, APoint) then Exit;
  I:=Min(Count - 1, Trunc((APoint.X - B.Left) * Count / B.Width));
  if Caption = '' then Result:='Channel' else Result:=Caption;
  Result:=Result + ' ' + IntToStr(I) + '  ' + FormatReading(FValues[I]);
  if (FVisibleSegments > 0) AND (APoint.Y >= B.Top + FLabelHeight) AND (B.Height > FLabelHeight) then
  begin
    J:=EnsureRange(Floor((B.Top + B.Height - APoint.Y) * FVisibleSegments / (B.Height - FLabelHeight)), 0, FVisibleSegments - 1);
    Result:=Result + #10 + Format('Segment %d of %d', [J + 1, FVisibleSegments]) + '  (' +
      FormatFloat('0.#', 100 * J / FVisibleSegments) + '-' + FormatFloat('0.#', 100 * (J + 1) / FVisibleSegments) + '%)';
  end;
end;

procedure TGuiMeterBank.PaintSelf(ACanvas: TGuiCanvas);
var B, R: TGuiRect;
    I, J, N, Lit, HoverIndex: Integer;
    W, H, Gap, LabelHeight, T, Current: TGuiFloat;
    Track, Ink, C: TGuiColor;
begin
  B:=AbsoluteBounds;
  if (Count = 0) OR (B.Width < 1) OR (B.Height < 1) then Exit;
  W:=B.Width / Count;
  HoverIndex:=-1;
  if ShowDataHints AND Hovered AND Enabled AND Assigned(Context) then
    HoverIndex:=Trunc((Context.MousePosition.X - B.Left) / W);
  Gap:=Min(3, Trunc(W / 4));
  LabelHeight:=0;
  if FShowValues AND (W >= ACanvas.MeasureText('100%').Width + 1) then
    LabelHeight:=Min(B.Height / 3, ACanvas.MeasureText('100%').Height + 3);
  N:=Min(FSegments, Max(1, Trunc((B.Height - LabelHeight) / 2)));
  H:=(B.Height - LabelHeight) / N;
  FVisibleSegments:=N;
  FLabelHeight:=LabelHeight;
  T:=1;
  if Length(FPrevious) > 0 then
  begin
    T:=TransitionProgress(FStarted);
    if T >= 1 then FinishTransition;
  end;
  Track:=FTrackColor;
  if Track.A = 0 then Track:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.1);
  Ink:=FFillColor;
  if Ink.A = 0 then Ink:=Style.CheckedBorderColor;
  ACanvas.PushClipRect(B);
  try
    for I:=0 to Count - 1 do
    begin
      R:=GuiRect(B.Left + I * W, B.Top, W, LabelHeight);
      Current:=FValues[I];
      if T < 1 then Current:=GuiInterpolate(FPrevious[I], Current, T);
      if LabelHeight > 0 then DrawControlText(ACanvas, FormatFloat('0', Current) + '%', R, Style.TextColor, ghtaCenter);
      Lit:=Round(Current * N / 100);
      C:=FBands.ColorAt(Current, Ink);
      if NOT Enabled then C:=Style.DisabledTextColor;
      R.Left:=Round(R.Left + Gap / 2);
      R.Width:=Max(1, Round(B.Left + (I + 1) * W - Gap / 2) - R.Left);
      for J:=0 to N - 1 do
      begin
        R.Top:=Round(B.Top + B.Height - (J + 1) * H);
        R.Height:=Max(1, Round(B.Top + B.Height - J * H) - R.Top - 1);
        if J < Lit then ACanvas.FillRect(R, C) else ACanvas.FillRect(R, Track);
        if I = HoverIndex then
        begin
          if GuiRectContains(R, Context.MousePosition) then ACanvas.FillRect(R, GuiColor(255, 255, 255, 105))
          else ACanvas.FillRect(R, GuiColor(255, 255, 255, 22));
        end;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

constructor TGuiPlot.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 360, 160);
  FCursorIndex:=-1;
  FHistory:=1024;
  FShowEndpoint:=True;
  FGridRows:=4;
  FAutoRange:=True;
  FHigh:=1;
end;

constructor TGuiSparkline.Create;
begin
  inherited;
  FCompact:=True;
  FGridRows:=0;
  TabStop:=False;
  Bounds:=GuiRect(0, 0, 116, 28);
end;

constructor TGuiHistogram.Create;
begin
  inherited;
  FBars:=True;
end;

function TGuiPlot.GetCount: Integer;
begin
  Result:=Length(FLines);
end;

function TGuiPlot.AddSeries(const AName: String; const AColor: TGuiColor): Integer;
begin
  Result:=SeriesCount;
  SetLength(FLines, Result + 1);
  FLines[Result].FName:=AName;
  FLines[Result].FColor:=AColor;
  FLines[Result].FLineWidth:=1.6;
end;

procedure TGuiPlot.ValidateSeries(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= SeriesCount) then raise ERangeError.Create('Invalid series index');
end;

function TGuiPlot.GetLength(AIndex: Integer): Integer;
begin
  ValidateSeries(AIndex);
  Result:=FLines[AIndex].FCount;
end;

function TGuiPlot.GetValue(ASeries, AIndex: Integer): TGuiFloat;
begin
  ValidateSeries(ASeries);
  if (AIndex < 0) OR (AIndex >= FLines[ASeries].FCount) then raise ERangeError.Create('Invalid sample index');
  Result:=FLines[ASeries].FData[(FLines[ASeries].FHead + AIndex) MOD Length(FLines[ASeries].FData)];
end;

procedure TGuiPlot.SetSeriesStyle(ASeries, AFillAlpha: Integer; ADashed: Boolean; ALineWidth: TGuiFloat);
begin
  ValidateSeries(ASeries);
  ValidateNumber(ALineWidth);
  if (AFillAlpha < 0) OR (AFillAlpha > 255) then raise ERangeError.Create('Expected fill opacity in 0..255');
  if ALineWidth <= 0 then raise ERangeError.Create('Expected a positive line width');
  FLines[ASeries].FFillAlpha:=AFillAlpha;
  FLines[ASeries].FDashed:=ADashed;
  FLines[ASeries].FLineWidth:=ALineWidth;
end;

procedure TGuiPlot.SetSeriesBands(ASeries: Integer; const ABands: TGuiValueBands);
begin
  ValidateSeries(ASeries);
  FLines[ASeries].FBands:=ABands;
end;

function TGuiPlot.SeriesColor(ASeries: Integer; AValue: TGuiFloat): TGuiColor;
begin
  ValidateSeries(ASeries);
  Result:=FLines[ASeries].FBands.ColorAt(AValue, FLines[ASeries].FColor);
end;

procedure TGuiPlot.FinishTransition;
var I: Integer;
begin
  for I:=0 to High(FLines) do FLines[I].FPrevious:=nil;
end;

procedure TGuiPlot.BeginTransition(ASeries, ACount: Integer);
var I, J: Integer;
    T: TGuiFloat;
begin
  // Capture the current presentation, not just the previous target, on rapid updates.
  with FLines[ASeries] do
  begin
    if (TransitionMs = 0) OR (FCount = 0) OR (ACount < FCount) then
    begin
      FPrevious:=nil;
      Exit;
    end;
    T:=1;
    if Length(FPrevious) > 0 then T:=TransitionProgress(FStarted);
    SetLength(FPrevious, ACount);
    for I:=0 to FCount - 1 do
    begin
      J:=(FHead + I) MOD Length(FData);
      FPrevious[I]:=GuiInterpolate(FPrevious[I], FData[J], T);
    end;
    for I:=FCount to ACount - 1 do FPrevious[I]:=FPrevious[FCount - 1];
    FStarted:=AnimationTime;
  end;
end;

function TGuiPlot.WindowCount(ASeries: Integer): Integer;
begin
  Result:=Max(0, FLines[ASeries].FCount - FHiddenSamples);
end;

function TGuiPlot.WindowValue(ASeries, AIndex: Integer): TGuiFloat;
begin
  Result:=Samples[ASeries, AIndex];
  // Clip the last line segment at the playhead. Bars enter at their recorded height.
  if (FSampleAgeMs < 0) AND NOT FBars AND (AIndex > 0) AND (FSampleInterval > 0) AND
    (AIndex = WindowCount(ASeries) - 1) then
    Result:=GuiInterpolate(Samples[ASeries, AIndex - 1], Result, 1 + FSampleAgeMs / 1000 / FSampleInterval);
end;

function TGuiPlot.GetDisplaySample(ASeries, AIndex: Integer): TGuiFloat;
begin
  Result:=WindowValue(ASeries, AIndex);
  if Length(FLines[ASeries].FPrevious) > 0 then
    Result:=GuiInterpolate(FLines[ASeries].FPrevious[AIndex], Result, TransitionProgress(FLines[ASeries].FStarted));
end;

procedure TGuiPlot.SetHistory(AValue: Integer);
var I, J, N: Integer;
    Temp: TData;
begin
  if AValue < 1 then raise ERangeError.Create('History must be positive');
  if AValue = FHistory then Exit;
  FinishTransition;
  for I:=0 to High(FLines) do
  begin
    N:=Min(AValue, FLines[I].FCount);
    SetLength(Temp, N);
    for J:=0 to N - 1 do Temp[J]:=Samples[I, FLines[I].FCount - N + J];
    FLines[I].FData:=Temp;
    Temp:=nil;
    FLines[I].FCount:=N;
    FLines[I].FHead:=0;
  end;
  FHistory:=AValue;
  CursorIndex:=-1;
end;

procedure TGuiPlot.ClearSamples;
var I: Integer;
begin
  FinishTransition;
  for I:=0 to High(FLines) do
  begin
    FLines[I].FCount:=0;
    FLines[I].FHead:=0;
  end;
  CursorIndex:=-1;
end;

procedure TGuiPlot.SetSamples(const AValues: array of TGuiFloat; ASeries: Integer);
var I: Integer;
begin
  for I:=0 to High(AValues) do ValidateNumber(AValues[I]);
  if (ASeries = 0) AND (SeriesCount = 0) then AddSeries(Caption, GuiColor(77, 188, 238));
  ValidateSeries(ASeries);
  if Length(AValues) > History then History:=Length(AValues);
  if (TransitionMs > 0) AND (Length(AValues) = SampleCount[ASeries]) then
  begin
    I:=0;
    while (I < Length(AValues)) AND (Samples[ASeries, I] = AValues[I]) do Inc(I);
    if I = Length(AValues) then Exit;
  end;
  BeginTransition(ASeries, Length(AValues));
  SetLength(FLines[ASeries].FData, Length(AValues));
  FLines[ASeries].FHead:=0;
  FLines[ASeries].FCount:=Length(AValues);
  for I:=0 to FLines[ASeries].FCount - 1 do FLines[ASeries].FData[I]:=AValues[I];
  CursorIndex:=FCursorIndex;
end;

procedure TGuiPlot.PushFrame(const AValues: array of TGuiFloat);
var I: Integer;
begin
  for I:=0 to High(AValues) do ValidateNumber(AValues[I]);
  if (SeriesCount = 0) AND (Length(AValues) = 1) then AddSeries(Caption, GuiColor(77, 188, 238));
  if Length(AValues) <> SeriesCount then raise ERangeError.Create('Expected one sample per series');
  for I:=0 to High(FLines) do
  begin
    if TransitionMs > 0 then BeginTransition(I, Min(FLines[I].FCount + 1, FHistory));
    if FLines[I].FCount = FHistory then
    begin
      FLines[I].FData[FLines[I].FHead]:=AValues[I];
      FLines[I].FHead:=(FLines[I].FHead + 1) MOD FLines[I].FCount;
    end
    else
    begin
      if FLines[I].FCount = Length(FLines[I].FData) then SetLength(FLines[I].FData, Min(FHistory, Max(16, 2 * FLines[I].FCount)));
      FLines[I].FData[FLines[I].FCount]:=AValues[I];
      Inc(FLines[I].FCount);
    end;
  end;
end;

procedure TGuiHistogram.SetDistribution(const AValues: array of TGuiFloat; ABins: Integer; AMin, AMax: TGuiFloat; ASeries: Integer);
var Bins: array of TGuiFloat;
    I, Index: Integer;
    Span, Sample: Double;
begin
  ValidateNumber(AMin);
  ValidateNumber(AMax);
  if (ABins < 1) OR (AMax <= AMin) then raise ERangeError.Create('Invalid histogram range');
  if Length(AValues) = 0 then
  begin
    SetSamples([], ASeries);
    Exit;
  end;
  Span:=AMax;
  Span:=Span - AMin;
  SetLength(Bins, ABins);
  for I:=0 to High(AValues) do
  begin
    ValidateNumber(AValues[I]);
    if (AValues[I] < AMin) OR (AValues[I] > AMax) then Continue;
    Sample:=AValues[I];
    Index:=Min(Int64(ABins - 1), Trunc((Sample - AMin) * ABins / Span));
    Bins[Index]:=Bins[Index] + 1;
  end;
  SetSamples(Bins, ASeries);
end;

procedure TGuiPlot.SetRange(AMin, AMax: TGuiFloat);
begin
  ValidateNumber(AMin);
  ValidateNumber(AMax);
  if AMax <= AMin then raise ERangeError.Create('Invalid sample range');
  FLow:=AMin;
  FHigh:=AMax;
  FAutoRange:=False;
end;

procedure TGuiPlot.GetRange(out AMin, AMax: TGuiFloat);
var I, J: Integer;
    First: Boolean;
    V: TGuiFloat;
begin
  AMin:=FLow;
  AMax:=FHigh;
  if NOT AutoRange then Exit;
  First:=NOT FBars;
  AMin:=0;
  AMax:=0;
  for I:=0 to High(FLines) do
    for J:=0 to WindowCount(I) - 1 do
    begin
      V:=WindowValue(I, J);
      if First OR (V < AMin) then AMin:=V;
      if First OR (V > AMax) then AMax:=V;
      First:=False;
    end;
  if AMin = AMax then
  begin
    if AMin > 1 then AMin:=0
    else if AMax < -1 then AMax:=0
    else
    begin
      if NOT FBars then AMin:=AMin - 1;
      AMax:=AMax + 1;
    end;
  end;
end;

function TGuiPlot.GraphRect: TGuiRect;
begin
  Result:=AbsoluteBounds;
  if FCompact then Exit(GuiInflateRect(Result, GuiBox(3)));
  Result:=GuiInflateRect(Result, GuiBox(12));
  if Result.Height >= 56 then
  begin
    Result.Top:=Result.Top + 22;
    Result.Height:=Result.Height - 22;
  end;
end;

function Longest(APlot: TGuiPlot): Integer;
var I: Integer;
begin
  Result:=0;
  for I:=0 to High(APlot.FLines) do Result:=Max(Result, APlot.WindowCount(I));
end;

procedure TGuiPlot.SetCursorIndex(AValue: Integer);
begin
  AValue:=EnsureRange(AValue, -1, Longest(Self) - 1);
  if FCursorIndex = AValue then Exit;
  FCursorIndex:=AValue;
  if Assigned(FOnInspect) then FOnInspect(Self);
end;

function TGuiPlot.HasTimeWindow: Boolean;
begin
  Result:=(FWindowSeconds > 0) AND (FSampleInterval > 0);
end;

procedure TGuiPlot.SetTimeWindow(ASeconds, ALatestAgeMs: Cardinal; ABufferedSamples: Integer);
var Interval, Elapsed: Int64;
begin
  if ABufferedSamples < 0 then raise ERangeError.Create('Expected a nonnegative buffer length');
  FWindowSeconds:=ASeconds;
  FSampleAgeMs:=ALatestAgeMs;
  FHiddenSamples:=0;
  if HasTimeWindow AND (ABufferedSamples > 0) then
  begin
    // Reveal only the elapsed part of a batch, including one partial segment or bin.
    Interval:=Int64(FSampleInterval) * 1000;
    Elapsed:=Min(Int64(ABufferedSamples), (FSampleAgeMs + Interval - 1) DIV Interval);
    FHiddenSamples:=ABufferedSamples - Elapsed;
    Dec(FSampleAgeMs, Elapsed * Interval);
  end;
  if FTracking then CursorIndex:=IndexAt(FPointer)
  else if FCursorIndex >= 0 then CursorIndex:=FCursorIndex;
end;

// Origin is the center of the first sample. A bar covers the interval ending at its timestamp.
procedure TGuiPlot.HorizontalScale(const R: TGuiRect; ACount: Integer; out AOrigin, APitch: Double);
begin
  if HasTimeWindow then
  begin
    APitch:=R.Width * (FSampleInterval / FWindowSeconds);
    AOrigin:=R.Left + R.Width * (1 - FSampleAgeMs / 1000 / FWindowSeconds) - (ACount - 1) * APitch;
    if FBars then AOrigin:=AOrigin - APitch / 2;
  end else
  begin
    AOrigin:=R.Left;
    APitch:=R.Width / Max(1, ACount - 1 + Ord(FBars));
    if FBars OR (ACount = 1) then AOrigin:=AOrigin + APitch / 2;
  end;
end;

function TGuiPlot.MarkerX(const R: TGuiRect; AOrigin, APitch: Double; AIndex: Integer): TGuiFloat;
begin
  Result:=AOrigin + AIndex * APitch;
  if FSampleAgeMs >= 0 then Exit;
  if FBars then
  begin
    if Result + APitch / 2 > R.Left + R.Width then
      Result:=(Result - APitch / 2 + R.Left + R.Width) / 2;
  end else
    Result:=Min(Result, R.Left + R.Width);
end;

function TGuiPlot.IndexAt(const APoint: TGuiPoint): Integer;
var R: TGuiRect;
    N: Integer;
    Origin, Pitch, Position: Double;
begin
  R:=GraphRect;
  N:=Longest(Self);
  if (N = 0) OR (R.Width <= 0) OR NOT GuiRectContains(R, APoint) then Exit(-1);
  HorizontalScale(R, N, Origin, Pitch);
  Position:=(APoint.X - Origin) / Pitch;
  if FBars then
  begin
    Position:=Position + 0.5;
    if (Position < 0) OR (Position >= N) then Exit(-1);
    Result:=Trunc(Position);
  end else
  begin
    if HasTimeWindow AND
      ((Position < -0.0001) OR (Position > N - 1 + 0.0001)) then Exit(-1);
    if (FSampleAgeMs < 0) AND (N > 1) AND (APoint.X >= (Origin + (N - 2) * Pitch + R.Left + R.Width) / 2) then
      Result:=N - 1
    else Result:=EnsureRange(Round(Position), 0, N - 1);
  end;
end;

function TGuiPlot.HintAt(const APoint: TGuiPoint): String;
var I, Index: Integer;
    Age: Int64;
    S: String;
begin
  Result:=inherited;
  if NOT ShowDataHints OR NOT Enabled then Exit;
  Index:=IndexAt(APoint);
  if Index < 0 then Exit;
  if FSampleInterval > 0 then
  begin
    Age:=Int64(Longest(Self) - 1 - Index) * FSampleInterval;
    if FWindowSeconds > 0 then
    begin
      Inc(Age, FSampleAgeMs DIV 1000);
      if (FSampleAgeMs MOD 1000) < 0 then Dec(Age);
      if Age < 0 then Age:=0;
    end;
    if Age = 0 then Result:='Now'
    else Result:='-' + IntToStr(Age DIV 60) + 'm ' + IntToStr(Age MOD 60) + 's';
  end
  else if FBars then Result:='Bin ' + IntToStr(Index + 1)
  else Result:='Sample ' + IntToStr(Index + 1);
  for I:=0 to High(FLines) do
    if Index < WindowCount(I) then
    begin
      S:=FLines[I].FName;
      if S = '' then S:='Series ' + IntToStr(I + 1);
      Result:=Result + #10 + S + '  ' + FormatReading(WindowValue(I, Index));
    end;
end;

procedure TGuiPlot.HandleEvent(var AEvent: TGuiEvent);
var N: Integer;
begin
  inherited;
  if AEvent.Kind IN [gekMouseLeave, gekCancel] then
  begin
    FTracking:=False;
    CursorIndex:=-1;
  end;
  if NOT Enabled OR AEvent.Handled then Exit;
  N:=Longest(Self);
  if N = 0 then Exit;
  case AEvent.Kind of
    gekMouseDown, gekMouseMove:
    begin
      FPointer:=AEvent.Position;
      FTracking:=True;
      CursorIndex:=IndexAt(FPointer);
    end;
    gekKeyDown:
    begin
      case AEvent.KeyCode of
        $4000004A: CursorIndex:=0;
        $4000004D: CursorIndex:=N - 1;
        $40000050: CursorIndex:=Max(0, FCursorIndex - 1);
        $4000004F: CursorIndex:=FCursorIndex + 1;
        27: CursorIndex:=-1;
        else Exit;
      end;
      FTracking:=False;
      AEvent.Handled:=True;
    end;
  end;
end;

procedure TGuiPlot.DrawSeries(ACanvas: TGuiCanvas; const R: TGuiRect; ASeries, ACount: Integer; ALow, AHigh: Double);
var
  I, J, First, Last, Step, N: Integer;
  V, Peak, Trough, X, Y, W, Base: TGuiFloat;
  Origin, Pitch: Double;
  Timed: Boolean;
  Ink, Fill: TGuiColor;
  P, Previous: TGuiPoint;
  Stroke: TGuiStrokeLayer;
  Phase, FillTop, Progress: TGuiFloat;
  function Reading(Index: Integer): TGuiFloat;
  begin
    Result:=WindowValue(ASeries, Index);
    if Progress < 1 then Result:=GuiInterpolate(FLines[ASeries].FPrevious[Index], Result, Progress);
  end;
  procedure Trace(const A, B: TGuiPoint);
  var D, L, Stop: TGuiFloat;
      Shade: TGuiColor;
    function Along(T: TGuiFloat): TGuiPoint;
    begin
      Result:=GuiPoint(A.X + (B.X - A.X) * T, A.Y + (B.Y - A.Y) * T);
    end;
    procedure Segment(T0, T1: TGuiFloat);
    var V0, V1, Cut, Start, Finish, TCut: TGuiFloat;
        C: TGuiColor;
    begin
      if NOT Enabled OR NOT FLines[ASeries].FBands.Active then
      begin
        Stroke.Line(Along(T0), Along(T1), FLines[ASeries].FLineWidth, Ink);
        Exit;
      end;
      // Split at the actual crossing, preserving dash phase through each color change.
      V0:=AHigh - (A.Y - R.Top) * (AHigh - ALow) / R.Height;
      V1:=AHigh - (B.Y - R.Top) * (AHigh - ALow) / R.Height;
      Start:=V0 + (V1 - V0) * T0;
      Finish:=V0 + (V1 - V0) * T1;
      repeat
        Cut:=FLines[ASeries].FBands.NextBoundary(Start, Finish);
        if Cut = Finish then TCut:=T1 else TCut:=(Cut - V0) / (V1 - V0);
        C:=SeriesColor(ASeries, Start * 0.5 + Cut * 0.5);
        Stroke.Line(Along(T0), Along(TCut), FLines[ASeries].FLineWidth, C);
        Start:=Cut;
        T0:=TCut;
      until Start = Finish;
    end;
  begin
    if FLines[ASeries].FFillAlpha > 0 then
    begin
      Shade:=FLines[ASeries].FColor;
      if NOT Enabled then Shade:=Style.DisabledTextColor;
      Shade.A:=Min(Shade.A, FLines[ASeries].FFillAlpha);
      ACanvas.FillTrace(A, B, FillTop, R.Top + R.Height, Shade);
    end;
    if NOT FLines[ASeries].FDashed then
    begin
      Segment(0, 1);
      Exit;
    end;
    L:=Hypot(B.X - A.X, B.Y - A.Y);
    D:=-Phase;
    while D < L do
    begin
      Stop:=Min(D + 4, L);
      if Stop > 0 then Segment(Max(0, D) / L, Stop / L);
      D:=D + 8;
    end;
    Phase:=L - D + 8;
    if Phase >= 8 then Phase:=0;
  end;
  function AtY(AValue: Double): TGuiFloat;
  begin
    Result:=R.Top + R.Height * (1 - EnsureRange((AValue - ALow) / (AHigh - ALow), 0.0, 1.0));
  end;
  procedure MovingBar(Left, Right, Top, Height: TGuiFloat);
  var Edge: TGuiColor;
      L, H: Integer;
  begin
    if Height <= 0 then Exit;
    Left:=Max(R.Left, Left);
    Right:=Min(R.Left + R.Width, Right);
    if Right <= Left then Exit;
    // Fractional edge coverage keeps thin bars moving between whole pixels.
    L:=Ceil(Left);
    H:=Floor(Right);
    Edge:=Fill;
    if L > Left then
    begin
      Edge.A:=Round(Fill.A * (Min(L, Right) - Left));
      ACanvas.FillRect(GuiRect(L - 1, Top, 1, Height), Edge);
    end;
    if H > L then ACanvas.FillRect(GuiRect(L, Top, H - L, Height), Fill);
    if (H >= L) AND (Right > H) then
    begin
      Edge.A:=Round(Fill.A * (Right - H));
      ACanvas.FillRect(GuiRect(H, Top, 1, Height), Edge);
    end;
  end;
begin
  N:=WindowCount(ASeries);
  if N <= 0 then Exit;
  Progress:=1;
  if Length(FLines[ASeries].FPrevious) > 0 then
  begin
    Progress:=TransitionProgress(FLines[ASeries].FStarted);
    if Progress >= 1 then FLines[ASeries].FPrevious:=nil;
  end;
  Ink:=FLines[ASeries].FColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  Fill:=Ink;
  if SeriesCount > 1 then Fill.A:=Min(132, Fill.A);
  Timed:=HasTimeWindow;
  HorizontalScale(R, ACount, Origin, Pitch);
  First:=0;
  if Timed then
  begin
    if FSampleAgeMs / 1000 > FWindowSeconds then Exit;
    // Keep one point left of the window for the crossing segment.
    First:=Max(0, Floor((R.Left - Origin) / Pitch));
    if First >= N then Exit;
  end;
  // Grouping by array index would change the shape of a trace on every refresh.
  if Timed then Step:=1 else Step:=Max(1, Ceil(ACount / R.Width));
  Base:=AtY(0);
  // One gradient per series keeps the same opacity at the same Y across sloping segments.
  FillTop:=R.Top;
  if NOT FBars AND (FLines[ASeries].FFillAlpha > 0) then
  begin
    Peak:=Reading(First);
    for J:=First + 1 to N - 1 do Peak:=Max(Peak, Reading(J));
    FillTop:=AtY(Peak);
  end;
  I:=First;
  Phase:=0;
  if NOT FBars then Stroke.Init(ACanvas, AbsoluteBounds);
  Previous:=GuiPoint(0, 0);
  while I < N do
  begin
    Last:=Min(N, I + Step);
    Peak:=Reading(I);
    Trough:=Peak;
    for J:=I + 1 to Last - 1 do
    begin
      V:=Reading(J);
      Peak:=Max(Peak, V);
      Trough:=Min(Trough, V);
    end;
    if Enabled AND FLines[ASeries].FBands.Active then
    begin
      Ink:=SeriesColor(ASeries, Peak);
      Fill:=Ink;
      if SeriesCount > 1 then Fill.A:=Min(132, Fill.A);
    end;
    X:=Origin + I * Pitch;
    if FBars then
    begin
      W:=(Last - I) * Pitch;
      X:=X - Pitch / 2;
      Y:=Min(Base, AtY(Peak));
      if Timed then MovingBar(X, X + W - Min(1.0, W * 0.25), Y, Max(Base, AtY(Trough)) - Y)
      else ACanvas.FillRect(GuiRect(X, Y, Max(1, W - 1), Max(Base, AtY(Trough)) - Y), Fill);
    end
    else
    begin
      X:=Min(X, R.Left + R.Width);
      P:=GuiPoint(X, AtY(Reading(I)));
      if I > First then
      begin
        // Start dash phase at the visible edge so dropping old samples cannot reset it.
        if (Previous.X < R.Left) AND (P.X > Previous.X) then
        begin
          Previous.Y:=Previous.Y + (P.Y - Previous.Y) * ((R.Left - Previous.X) / (P.X - Previous.X));
          Previous.X:=R.Left;
        end;
        Trace(Previous, P);
      end;
      if Last > I + 1 then Stroke.Line(GuiPoint(X, AtY(Peak)), GuiPoint(X, AtY(Trough)), FLines[ASeries].FLineWidth, Ink);
      Previous:=GuiPoint(X, AtY(Reading(Last - 1)));
    end;
    I:=Last;
  end;
  if NOT FBars then Stroke.Paint;
  if Enabled AND (FCursorIndex >= 0) AND (FCursorIndex < N) then I:=FCursorIndex
  else if NOT FBars AND FShowEndpoint AND (FCompact OR (N = 1)) then I:=N - 1
  else Exit;
  X:=MarkerX(R, Origin, Pitch, I);
  if Timed AND (X < R.Left) then Exit;
  Y:=AtY(Reading(I));
  if Enabled then Ink:=SeriesColor(ASeries, Reading(I));
  ACanvas.FillRoundedRect(GuiRect(X - 3, Y - 3, 6, 6), 3, Ink);
end;

procedure TGuiPlot.PaintSelf(ACanvas: TGuiCanvas);
var
  R, B: TGuiRect;
  I, N, Index: Integer;
  Lo, Hi, X, W: TGuiFloat;
  Origin, Pitch: Double;
  Ink, Grid: TGuiColor;
  S: String;
begin
  B:=AbsoluteBounds;
  R:=GraphRect;
  if NOT FCompact then
  begin
    ACanvas.FillRoundedRect(B, Style.CornerRadius, GuiMixColor(Style.BackgroundColor, GuiColor(0, 0, 0), 0.22));
    DrawControlBorder(ACanvas, B, Style.BorderColor);
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, B, Style);
  if (R.Width < 2) OR (R.Height < 2) then Exit;
  N:=Longest(Self);
  ACanvas.PushClipRect(B);
  try
    if N = 0 then
    begin
      if NOT FCompact then DrawControlText(ACanvas, 'No samples', R, Style.DisabledTextColor, ghtaCenter);
      Exit;
    end;
    GetRange(Lo, Hi);
    Grid:=Style.TextColor;
    Grid.A:=25;
    if FCompact then Grid.A:=10;
    if FGridRows > 0 then
      for I:=0 to Min(FGridRows, 256) do
        if FCompact AND FBars then
        begin
          if I = Min(FGridRows, 256) then Break;
          Ink:=Grid;
          Ink.A:=24;
          X:=R.Left;
          while X < R.Left + R.Width do
          begin
            ACanvas.FillRect(GuiRect(X, Round(R.Top + I * R.Height / Min(FGridRows, 256)) - 1, 2, 2), Ink);
            X:=X + 6;
          end;
        end else
          ACanvas.FillRect(GuiRect(R.Left, Round(R.Top + I * R.Height / Min(FGridRows, 256)), R.Width, 1), Grid);
    if FCompact AND (FGridRows > 0) then
    begin
      Ink:=Grid;
      if FBars then Ink.A:=85 else Ink.A:=40;
      ACanvas.FillRect(GuiRect(R.Left, R.Top + R.Height, R.Width, 1), Ink);
    end;
    if FGridColumns > 0 then
      for I:=0 to Min(FGridColumns, 256) do
        ACanvas.FillRect(GuiRect(Round(R.Left + I * R.Width / Min(FGridColumns, 256)), R.Top, 1, R.Height), Grid);
    if NOT FCompact then
    begin
      if R.Top > B.Top + 12 then
      begin
        W:=R.Width / SeriesCount;
        for I:=0 to SeriesCount - 1 do
        begin
          X:=R.Left + I * W;
          Ink:=FLines[I].FColor;
          if NOT Enabled then Ink:=Style.DisabledTextColor;
          ACanvas.FillRoundedRect(GuiRect(X, B.Top + 14, 7, 7), 3, Ink);
          S:=FLines[I].FName;
          Index:=WindowCount(I) - 1;
          if Enabled AND (FCursorIndex >= 0) then Index:=FCursorIndex;
          if (Index >= 0) AND (Index < WindowCount(I)) then S:=S + '  ' + FormatFloat('0.##', WindowValue(I, Index));
          if Enabled then Ink:=Style.TextColor;
          if W > 16 then DrawControlText(ACanvas, S, GuiRect(X + 13, B.Top + 4, W - 16, 26), Ink);
        end;
      end;
    end;
    if Enabled AND (FCursorIndex >= 0) then
    begin
      HorizontalScale(R, N, Origin, Pitch);
      X:=MarkerX(R, Origin, Pitch, FCursorIndex);
      Grid.A:=105;
      if (X >= R.Left) AND (X <= R.Left + R.Width) then
        ACanvas.FillRect(GuiRect(Round(X), R.Top, 1, R.Height), Grid);
    end;
    if HasTimeWindow then
      ACanvas.PushClipRect(GuiRect(R.Left, B.Top, R.Width, B.Height));
    try
      for I:=0 to SeriesCount - 1 do DrawSeries(ACanvas, R, I, N, Lo, Hi);
    finally
      if HasTimeWindow then ACanvas.PopClipRect;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
