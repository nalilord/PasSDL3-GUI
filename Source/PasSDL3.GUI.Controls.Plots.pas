unit PasSDL3.GUI.Controls.Plots;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiPlot = class(TGuiControl)
  private type
    TData = array of TGuiFloat;
    TSeries = record
      FName: String;
      FColor: TGuiColor;
      FData: TData;
      FHead, FCount: Integer;
    end;
  private
    FLines: array of TSeries;
    FHistory, FCursorIndex: Integer;
    FCompact, FBars, FAutoRange: Boolean;
    FLow, FHigh: TGuiFloat;
    FOnInspect: TGuiNotifyEvent;
    procedure SetHistory(AValue: Integer);
    procedure ValidateSeries(AIndex: Integer);
    function GraphRect: TGuiRect;
    function GetCount: Integer;
    function GetLength(AIndex: Integer): Integer;
    function GetValue(ASeries, AIndex: Integer): TGuiFloat;
    procedure DrawSeries(ACanvas: TGuiCanvas; const R: TGuiRect; ASeries, ACount: Integer; ALow, AHigh: Double);
    procedure SetCursorIndex(AValue: Integer);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddSeries(const AName: String; const AColor: TGuiColor): Integer;
    procedure SetSamples(const AValues: array of TGuiFloat; ASeries: Integer = 0);
    procedure PushFrame(const AValues: array of TGuiFloat);
    procedure ClearSamples;
    procedure SetRange(AMin, AMax: TGuiFloat);
    procedure GetRange(out AMin, AMax: TGuiFloat);
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property SeriesCount: Integer read GetCount;
    property SampleCount[ASeries: Integer]: Integer read GetLength;
    property Samples[ASeries, AIndex: Integer]: TGuiFloat read GetValue;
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

constructor TGuiPlot.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 360, 160);
  FCursorIndex:=-1;
  FHistory:=1024;
  FAutoRange:=True;
  FHigh:=1;
end;

constructor TGuiSparkline.Create;
begin
  inherited;
  FCompact:=True;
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

procedure TGuiPlot.SetHistory(AValue: Integer);
var I, J, N: Integer;
    Temp: TData;
begin
  if AValue < 1 then raise ERangeError.Create('History must be positive');
  if AValue = FHistory then Exit;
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
    for J:=0 to FLines[I].FCount - 1 do
    begin
      V:=FLines[I].FData[J];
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
  for I:=0 to High(APlot.FLines) do Result:=Max(Result, APlot.FLines[I].FCount);
end;

procedure TGuiPlot.SetCursorIndex(AValue: Integer);
begin
  AValue:=EnsureRange(AValue, -1, Longest(Self) - 1);
  if FCursorIndex = AValue then Exit;
  FCursorIndex:=AValue;
  if Assigned(FOnInspect) then FOnInspect(Self);
end;

procedure TGuiPlot.HandleEvent(var AEvent: TGuiEvent);
var R: TGuiRect;
    N: Integer;
    Fraction: Double;
begin
  inherited;
  if AEvent.Kind IN [gekMouseLeave, gekCancel] then CursorIndex:=-1;
  if NOT Enabled OR AEvent.Handled then Exit;
  N:=Longest(Self);
  if N = 0 then Exit;
  case AEvent.Kind of
    gekMouseDown, gekMouseMove:
    begin
      R:=GraphRect;
      if (R.Width <= 0) OR NOT GuiRectContains(R, AEvent.Position) then CursorIndex:=-1
      else
      begin
        Fraction:=(AEvent.Position.X - R.Left) / R.Width;
        if FBars then CursorIndex:=Trunc(Fraction * N)
        else CursorIndex:=Round(Fraction * (N - 1));
      end;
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
      AEvent.Handled:=True;
    end;
  end;
end;

procedure TGuiPlot.DrawSeries(ACanvas: TGuiCanvas; const R: TGuiRect; ASeries, ACount: Integer; ALow, AHigh: Double);
var
  I, J, Last, Step, N: Integer;
  V, Peak, Trough, X, Y, W, Base: TGuiFloat;
  Ink, Fill: TGuiColor;
  P, Previous: TGuiPoint;
  function AtY(AValue: Double): TGuiFloat;
  begin
    Result:=R.Top + R.Height * (1 - EnsureRange((AValue - ALow) / (AHigh - ALow), 0.0, 1.0));
  end;
  function AtX(AIndex: Integer): TGuiFloat;
  begin
    if FBars then Result:=R.Left + (AIndex + 0.5) * R.Width / ACount
    else if ACount = 1 then Result:=R.Left + R.Width * 0.5
    else Result:=R.Left + AIndex * R.Width / (ACount - 1);
  end;
begin
  N:=SampleCount[ASeries];
  if N = 0 then Exit;
  Ink:=FLines[ASeries].FColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  Fill:=Ink;
  if SeriesCount > 1 then Fill.A:=Min(132, Fill.A);
  Step:=Max(1, Ceil(ACount / R.Width));
  Base:=AtY(0);
  I:=0;
  Previous:=GuiPoint(0, 0);
  while I < N do
  begin
    Last:=Min(N, I + Step);
    Peak:=Samples[ASeries, I];
    Trough:=Peak;
    for J:=I + 1 to Last - 1 do
    begin
      V:=Samples[ASeries, J];
      Peak:=Max(Peak, V);
      Trough:=Min(Trough, V);
    end;
    X:=AtX(I);
    if FBars then
    begin
      W:=(Last - I) * R.Width / ACount;
      X:=R.Left + I * R.Width / ACount;
      Y:=Min(Base, AtY(Peak));
      ACanvas.FillRect(GuiRect(X, Y, Max(1, W - 1), Max(Base, AtY(Trough)) - Y), Fill);
    end
    else
    begin
      P:=GuiPoint(X, AtY(Samples[ASeries, I]));
      if I > 0 then ACanvas.DrawLine(Previous, P, 1.6, Ink);
      if Last > I + 1 then ACanvas.DrawLine(GuiPoint(X, AtY(Peak)), GuiPoint(X, AtY(Trough)), 1.4, Ink);
      Previous:=GuiPoint(X, AtY(Samples[ASeries, Last - 1]));
    end;
    I:=Last;
  end;
  if Enabled AND (FCursorIndex >= 0) AND (FCursorIndex < N) then I:=FCursorIndex
  else if NOT FBars AND (FCompact OR (N = 1)) then I:=N - 1
  else Exit;
  X:=AtX(I);
  Y:=AtY(Samples[ASeries, I]);
  ACanvas.FillRoundedRect(GuiRect(X - 3, Y - 3, 6, 6), 3, Ink);
end;

procedure TGuiPlot.PaintSelf(ACanvas: TGuiCanvas);
var
  R, B: TGuiRect;
  I, N, Index: Integer;
  Lo, Hi, X, W: TGuiFloat;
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
    if NOT FCompact then
    begin
      for I:=0 to 4 do ACanvas.FillRect(GuiRect(R.Left, Round(R.Top + I * R.Height / 4), R.Width, 1), Grid);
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
          Index:=SampleCount[I] - 1;
          if Enabled AND (FCursorIndex >= 0) then Index:=FCursorIndex;
          if (Index >= 0) AND (Index < SampleCount[I]) then S:=S + '  ' + FormatFloat('0.##', Samples[I, Index]);
          if Enabled then Ink:=Style.TextColor;
          if W > 16 then DrawControlText(ACanvas, S, GuiRect(X + 13, B.Top + 4, W - 16, 26), Ink);
        end;
      end;
    end;
    if Enabled AND (FCursorIndex >= 0) then
    begin
      if FBars then X:=R.Left + (FCursorIndex + 0.5) * R.Width / N
      else if N = 1 then X:=R.Left + R.Width / 2
      else X:=R.Left + FCursorIndex * R.Width / (N - 1);
      Grid.A:=105;
      ACanvas.FillRect(GuiRect(Round(X), R.Top, 1, R.Height), Grid);
    end;
    for I:=0 to SeriesCount - 1 do DrawSeries(ACanvas, R, I, N, Lo, Hi);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
