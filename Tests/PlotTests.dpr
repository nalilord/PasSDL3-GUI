program PlotTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Renderer.Canvas, DataTestCanvas;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

type
  TStrokeCanvas = class(TDataTestCanvas)
  public
    FAlpha: array[0..15, 0..15] of Integer;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
  end;

procedure TStrokeCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
var X, Y: Integer;
begin
  for Y:=Round(ARect.Top) to Round(ARect.Top + ARect.Height) - 1 do
    for X:=Round(ARect.Left) to Round(ARect.Left + ARect.Width) - 1 do
    begin
      if (X < 0) OR (Y < 0) OR (X > 15) OR (Y > 15) then raise Exception.Create('Stroke escaped its bounds');
      Inc(FAlpha[X, Y], AColor.A);
    end;
end;

procedure TestCoverage;
var Canvas: TStrokeCanvas;
    Stroke: TGuiStrokeLayer;
    Ink: TGuiColor;
begin
  Canvas:=TStrokeCanvas.Create;
  try
    Ink:=GuiColor(255, 255, 255);
    Stroke.Init(Canvas, GuiRect(0, 0, 16, 16));
    Stroke.Line(GuiPoint(-2, 1.5), GuiPoint(19, 1.5), 1, Ink);
    Stroke.Line(GuiPoint(1, 4), GuiPoint(7.5, 4), 1, Ink);
    Stroke.Line(GuiPoint(7.5, 4), GuiPoint(14, 4), 1, Ink);
    Stroke.Line(GuiPoint(1, 6.5), GuiPoint(14, 6.5), 0.5, Ink);
    Stroke.Arc(GuiPoint(8.5, 11.5), 4, 45, -45, 1, Ink);
    Stroke.Paint;
    Check((Canvas.FAlpha[0, 1] = 255) AND (Canvas.FAlpha[15, 1] = 255) AND (Canvas.FAlpha[8, 0] = 0)
      AND (Canvas.FAlpha[8, 2] = 0), 'One pixel at a row center, clipped at both ends');
    Check((Canvas.FAlpha[7, 3] = 128) AND (Canvas.FAlpha[7, 4] = 128) AND (Canvas.FAlpha[3, 3] = 128),
      'Fractional coverage shared across a join');
    Check(Canvas.FAlpha[8, 6] = 128, 'Half-pixel stroke preserves width');
    Check((Canvas.FAlpha[12, 11] = 255) AND (Canvas.FAlpha[4, 11] = 0) AND (Canvas.FAlpha[8, 11] = 0)
      AND (Canvas.FAlpha[12, 10] > 0) AND (Canvas.FAlpha[12, 10] < 255), 'Antialiased arc crossing zero degrees');
  finally
    Canvas.Free;
  end;
end;

type
  TTimedGauge = class(TGuiDialGauge)
  protected
    function AnimationTime: UInt64; override;
  end;

  TTimedBank = class(TGuiMeterBank)
  protected
    function AnimationTime: UInt64; override;
  end;

  TTimedPlot = class(TGuiPlot)
  protected
    function AnimationTime: UInt64; override;
  end;

var TestTime: UInt64;

function TTimedGauge.AnimationTime: UInt64;
begin
  Result:=TestTime;
end;

function TTimedBank.AnimationTime: UInt64;
begin
  Result:=TestTime;
end;

function TTimedPlot.AnimationTime: UInt64;
begin
  Result:=TestTime;
end;

type
  TWindowCanvas = class(TDataTestCanvas)
  public
    FLastPoint: TGuiPoint;
    FPeakX, FBarRight, FBarTop: TGuiFloat;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor); override;
  end;

procedure TWindowCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  inherited;
  if ARect.Left + ARect.Width > FBarRight then
  begin
    FBarRight:=ARect.Left + ARect.Width;
    FBarTop:=ARect.Top;
  end;
end;

procedure TWindowCanvas.FillTrace(const ALeft, ARight: TGuiPoint; ATop, ABase: TGuiFloat; const AColor: TGuiColor);
begin
  if ARight.Y = ATop then FPeakX:=ARight.X;
  FLastPoint:=ARight;
end;

procedure TestTimeWindow;
var P: TGuiSparkline;
    H: TGuiHistogram;
    C: TWindowCanvas;
    E: TGuiEvent;
    Lo, Hi: TGuiFloat;
    S: String;
begin
  P:=TGuiSparkline.Create;
  H:=TGuiHistogram.Create;
  C:=TWindowCanvas.Create;
  try
    P.Bounds:=GuiRect(0, 0, 306, 86);
    P.SetRange(0, 100);
    P.ShowDataHints:=True;
    P.History:=4;
    P.SampleIntervalSeconds:=2;
    P.AddSeries('RX', GuiColor(24, 50, 90));
    P.SetSeriesStyle(0, 78);
    P.SetSamples([10, 20, 90, 40]);
    P.SetTimeWindow(6, 0);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(103, 40);
    P.HandleEvent(E);
    Check(P.CursorIndex = 1, 'Initial time cursor');
    P.SetTimeWindow(6, 1255);
    P.Paint(C);
    S:=P.HintAt(GuiPoint(140.25, 40));
    Check((Abs(C.FPeakX - 140.25) < 0.001) AND (Abs(C.FLastPoint.X - 240.25) < 0.001)
      AND (P.CursorIndex = 2) AND (Pos('RX  90', S) > 0) AND (Pos('-0m 3s', S) > 0),
      'Fractional scroll, sample age and stationary cursor use the same timeline');
    Check(P.HintAt(GuiPoint(270, 40)) = '', 'No reading beyond the latest sample');
    P.SetTimeWindow(6, 2000);
    P.Paint(C);
    Check(C.FPeakX = 103, 'Peak before refresh');
    P.PushFrame([15]);
    P.SetTimeWindow(6, 0);
    P.Paint(C);
    Check((C.FPeakX = 103) AND (C.FLastPoint.X = 303) AND (P.CursorIndex = 1)
      AND (P.DisplaySamples[0, 1] = 90), 'Refresh extends the trace without moving the peak');
    P.SetTimeWindow(6, 7000);
    P.Paint(C);
    Check((P.CursorIndex = -1) AND (C.ClipDepth = 0), 'Expired series leaves no stale hover');
    P.SetTimeWindow(0, 0);
    P.Paint(C);
    Check(C.FLastPoint.X = 303, 'Disabling the time window restores the full plot');
    H.Compact:=True;
    H.Bounds:=P.Bounds;
    H.ShowDataHints:=True;
    H.SampleIntervalSeconds:=3;
    H.SetSamples([2, 7]);
    H.SetTimeWindow(6, 1500);
    H.Paint(C);
    Check((Pos('  2', H.HintAt(GuiPoint(77, 40))) > 0) AND (Pos('  7', H.HintAt(GuiPoint(79, 40))) > 0)
      AND (H.HintAt(GuiPoint(229, 40)) = '') AND (C.ClipDepth = 0), 'Moving bin edges and empty right margin');
    P.SetSamples([10, 20, 90, 40, 80, 120]);
    P.AddSeries('TX', GuiColor(50, 80, 120));
    P.SetSamples([3, 5, 6, 8, 12, 14], 1);
    P.SetTimeWindow(6, 0, 2);
    P.Paint(C);
    Check((C.FLastPoint.X = 303) AND (C.FLastPoint.Y = 51), 'Playback begins at the last unbuffered reading');
    P.SetTimeWindow(6, 500, 2);
    P.Paint(C);
    S:=P.HintAt(GuiPoint(301, 40));
    Check((C.FPeakX = 178) AND (C.FLastPoint.X = 303) AND (C.FLastPoint.Y = 43)
      AND (Pos('Now', S) > 0) AND (Pos('RX  50', S) > 0) AND (Pos('TX  9', S) > 0),
      'Both lines reach the moving edge with matching hints');
    P.AutoRange:=True;
    P.GetRange(Lo, Hi);
    Check((Hi = 90) AND (P.Samples[0, 4] = 80) AND (P.DisplaySamples[0, 4] = 50),
      'Pending peaks do not affect scale or change the source data');
    P.SetTimeWindow(6, 2500, 2);
    P.Paint(C);
    Check((C.FLastPoint.X = 303) AND (P.DisplaySamples[0, 5] = 90)
      AND (P.DisplaySamples[0, 4] = 80), 'Playback reveals consecutive samples without rewriting older ones');
    H.GridRows:=0;
    H.SetRange(0, 8);
    H.SetSamples([2, 7, 5, 1]);
    H.SetTimeWindow(6, 750, 2);
    C.FBarRight:=0;
    H.Paint(C);
    Check((C.FBarRight = 303) AND (C.FBarTop = 33) AND (Pos('  5', H.HintAt(GuiPoint(302, 40))) > 0),
      'A new bar enters at full height with only its elapsed width visible');
    H.SetTimeWindow(6, 3750, 2);
    C.FBarRight:=0;
    H.Paint(C);
    Check((C.FBarRight = 303) AND (C.FBarTop = 73) AND (C.ClipDepth = 0), 'Next bin enters without a polling gap');
  finally
    P.Free;
    H.Free;
    C.Free;
  end;
end;

procedure TestMotionAndHints;
var G: TTimedGauge;
    B: TTimedBank;
    P: TTimedPlot;
    H: TGuiHistogram;
    Bar: TGuiProgressBar;
    C: TDataTestCanvas;
    S: String;
    V: TGuiFloat;
begin
  G:=TTimedGauge.Create;
  B:=TTimedBank.Create;
  P:=TTimedPlot.Create;
  H:=TGuiHistogram.Create;
  Bar:=TGuiProgressBar.Create;
  C:=TDataTestCanvas.Create;
  try
    TestTime:=1000;
    Check((G.TransitionMs = 0) AND NOT B.ShowDataHints AND NOT P.ShowDataHints, 'Transitions and hints are opt-in');
    G.TransitionMs:=400;
    G.MaxValue:=100;
    G.Value:=20;
    B.TransitionMs:=400;
    B.SetValues([10, 70]);
    P.TransitionMs:=400;
    P.History:=3;
    P.AddSeries('RX', GuiColor(24, 50, 90));
    P.AddSeries('TX', GuiColor(90, 50, 24));
    P.SetSamples([10, 30, 50]);
    P.SetSamples([2, 4, 6], 1);
    Check((G.DisplayValue = 20) AND (B.DisplayValues[0] = 10) AND (P.DisplaySamples[0, 1] = 30), 'First data displays immediately');
    G.Value:=80;
    B.SetValues([90, 10]);
    P.PushFrame([70, 8]);
    TestTime:=1100;
    Check((G.DisplayValue > 20) AND (G.DisplayValue < 35) AND (G.Value = 80), 'Ease-in keeps the actual value available');
    TestTime:=1200;
    Check((G.DisplayValue = 50) AND (B.DisplayValues[0] = 50) AND (P.DisplaySamples[0, 0] = 20)
      AND (P.Samples[0, 0] = 30), 'Timed gauge, bank and wrapped plot midpoint');
    G.Value:=10;
    B.SetValues([30, 50]);
    P.SetSamples([60, 80, 90]);
    Check((G.DisplayValue = 50) AND (B.DisplayValues[0] = 50) AND (P.DisplaySamples[0, 0] = 20), 'Retarget from the current display');
    TestTime:=1400;
    G.Value:=10;
    B.SetValues([30, 50]);
    P.SetSamples([60, 80, 90]);
    TestTime:=1600;
    Check((G.DisplayValue = 10) AND (B.DisplayValues[0] = 30) AND (P.DisplaySamples[0, 0] = 60), 'Repeated targets keep their deadline');
    P.Bounds:=GuiRect(0, 0, 300, 100);
    P.Hint:='Traffic';
    P.ValueSuffix:=' ms';
    P.SampleIntervalSeconds:=3;
    Check(P.HintAt(GuiPoint(150, 60)) = 'Traffic', 'Static hint retained with inspection off');
    P.ShowDataHints:=True;
    S:=P.HintAt(GuiPoint(150, 60));
    Check((Pos('RX  80 ms', S) > 0) AND (Pos('TX  6 ms', S) > 0) AND (Pos('-0m 3s', S) > 0), 'Nearest sample, age and named series');
    P.PushFrame([12, 10]);
    Check(Pos('RX  90 ms', P.HintAt(GuiPoint(150, 60))) > 0, 'Stationary hover reflects actual readings during motion');
    P.ClearSamples;
    Check(P.HintAt(GuiPoint(150, 60)) = 'Traffic', 'Clearing samples restores the static hint');
    H.ShowDataHints:=True;
    H.Compact:=True;
    H.Bounds:=GuiRect(0, 0, 206, 80);
    H.SetSamples([20, 40]);
    Check(Pos('Bin 2', H.HintAt(GuiPoint(104, 35))) > 0, 'Histogram uses bin edges');
    B.Bounds:=GuiRect(0, 0, 200, 80);
    B.ShowDataHints:=True;
    B.ShowValues:=False;
    B.Segments:=10;
    B.Paint(C);
    S:=B.HintAt(GuiPoint(145, 77));
    Check((Pos('Channel 1  50%', S) > 0) AND (Pos('Segment 1 of 10', S) > 0), 'Meter channel and segment from the bottom');
    B.SetValues([20]);
    Check(B.DisplayValues[0] = 20, 'Changing the channel count resets interpolation');
    G.Bounds:=GuiRect(0, 0, 132, 132);
    G.Padding:=GuiBox(0);
    G.StartAngle:=225;
    G.EndAngle:=-45;
    G.RingWidth:=4;
    G.ShowDataHints:=True;
    G.ValueSuffix:='%';
    Check(G.RingPosition(GuiPoint(66, 12), V) AND (Abs(V - 50) < 0.01)
      AND NOT G.RingPosition(GuiPoint(66, 120), V), 'Ring hit test respects the sweep and open gap');
    G.Value:=90;
    G.TransitionMs:=0;
    Check(G.DisplayValue = 90, 'Turning off animation snaps to the target');
    Bar.TransitionMs:=400;
    Bar.MaxValue:=650;
    Bar.Value:=474;
    Bar.Bounds:=GuiRect(0, 0, 200, 20);
    Bar.SegmentCount:=4;
    Bar.Reverse:=True;
    Bar.ShowDataHints:=True;
    Check((Bar.DisplayValue = 474) AND (Pos('Segment 4 of 4', Bar.HintAt(GuiPoint(15, 10))) > 0), 'First power reading and reversed progress segments');
  finally
    C.Free;
    Bar.Free;
    H.Free;
    P.Free;
    B.Free;
    G.Free;
  end;
end;

procedure Run;
var
  P: TGuiPlot;
  Bank: TGuiMeterBank;
  Gauge: TGuiDialGauge;
  Bands: TGuiValueBands;
  Theme: TGuiTheme;
  H: TGuiHistogram;
  S: TGuiSparkline;
  C: TDataTestCanvas;
  E: TGuiEvent;
  Lo, Hi: TGuiFloat;
  I: Integer;
  Failed: Boolean;
  procedure Send(AKind: TGuiEventKind; AKey: Integer = 0);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=AKind;
    E.KeyCode:=AKey;
    E.Position:=GuiPoint(180, 90);
    P.HandleEvent(E);
  end;
begin
  Bank:=TGuiMeterBank.Create;
  Gauge:=TGuiDialGauge.Create;
  P:=TGuiPlot.Create;
  H:=TGuiHistogram.Create;
  S:=TGuiSparkline.Create;
  C:=TDataTestCanvas.Create;
  try
    Theme:=GuiWallboardTheme;
    Check((Theme.PanelBackground.R = 32) AND (Theme.Metrics.PanelCornerRadius = 6), 'Wallboard palette and geometry');
    if FileExists('Themes/Wallboard.gui-theme.ini') then
    begin
      Theme:=GuiLoadThemeFromIni('Themes/Wallboard.gui-theme.ini', GuiDarkTheme);
      Check((GuiColorToHex(Theme.PrimaryAccent) = GuiColorToHex(GuiWallboardTheme.PrimaryAccent)) AND
        (Theme.Metrics.FontSize = GuiWallboardTheme.Metrics.FontSize), 'Wallboard theme file');
    end;
    Bands:=GuiValueBands(30, 65, 85, GuiColor(1, 0, 0), GuiColor(2, 0, 0), GuiColor(3, 0, 0), GuiColor(4, 0, 0));
    Check((Bands.NextBoundary(0, 100) = 30) AND (Bands.NextBoundary(30, 100) = 65) AND
      (Bands.NextBoundary(85, 0) = 65) AND (Bands.NextBoundary(50, 45) = 45), 'Trace crossings advance in either direction');
    Bank.Bands:=Bands;
    Bank.SetValues([-1, 30, 64.5, 120]);
    Check((Bank.Count = 4) AND (Bank.Values[0] = 0) AND (Bank.Values[3] = 100), 'Meter percentages clamp to the track');
    Failed:=False;
    try
      Bank.SetValues([33, NaN]);
    except
      on ERangeError do Failed:=True;
    end;
    Check(Failed AND (Bank.Count = 4) AND (Bank.Values[1] = 30), 'Invalid frame leaves meter bank intact');
    GuiApplyTheme(Bank, Theme);
    Bank.Paint(C);
    Bank.Bounds:=GuiRect(0, 0, 5, 4);
    Bank.Paint(C);
    Bank.SetValues([]);
    Bank.Paint(C);
    Gauge.Bands:=Bands;
    Gauge.RingWidth:=6;
    Gauge.Value:=72;
    Gauge.Paint(C);
    Check((Bank.Count = 0) AND (C.ClipDepth = 0), 'Meter resizing, clearing and ring rendering');
    P.Paint(C);
    P.History:=4;
    P.AddSeries('Main', GuiColor(100, 200, 200));
    P.AddSeries('Ref', GuiColor(200, 100, 200));
    for I:=0 to 99 do P.PushFrame([I, -I]);
    Check((P.SampleCount[0] = 4) AND (P.Samples[0, 0] = 96) AND (P.Samples[1, 3] = -99), 'Wrapped series');
    P.GetRange(Lo, Hi);
    Check((Lo = -99) AND (Hi = 99), 'Shared range');
    P.History:=2;
    P.History:=6;
    P.PushFrame([100, -100]);
    Check((P.Samples[0, 0] = 98) AND (P.Samples[1, 2] = -100), 'Resize keeps newest samples');
    Failed:=False;
    try
      P.PushFrame([100]);
    except
      on ERangeError do Failed:=True;
    end;
    Check(Failed AND (P.SampleCount[0] = 3), 'Reject incomplete frame');
    Failed:=False;
    try
      P.PushFrame([101, NaN]);
    except
      on ERangeError do Failed:=True;
    end;
    Check(Failed AND (P.SampleCount[0] = 3), 'Reject nonfinite frame atomically');
    P.SetSeriesBands(0, Bands);
    Check((P.SeriesColor(0, 29).R = 1) AND (P.SeriesColor(0, 30).R = 2) AND (P.SeriesColor(0, 85).R = 4), 'Inclusive plot bands');
    P.SetSeriesBands(1, GuiValueBands(8, 6, 4, GuiColor(1, 0, 0), GuiColor(2, 0, 0), GuiColor(3, 0, 0), GuiColor(4, 0, 0)));
    Check((P.SeriesColor(1, 9).R = 1) AND (P.SeriesColor(1, 6).R = 3), 'Falling values can indicate warnings');
    P.SetSeriesStyle(0, 60);
    P.SetSeriesStyle(1, 30, True);
    P.GridColumns:=12;
    P.Paint(C);
    Check(C.ClipDepth = 0, 'Dashed comparison and area fills');
    P.SetRange(-1, 1);
    P.GetRange(Lo, Hi);
    Check((Lo = -1) AND (Hi = 1), 'Fixed range');
    Send(gekMouseMove);
    Check(P.CursorIndex = 1, 'Nearest sample');
    Send(gekMouseLeave);
    Check(P.CursorIndex = -1, 'Leave clears cursor');
    Send(gekKeyDown, $4000004D);
    Send(gekKeyDown, $40000050);
    Check((P.CursorIndex = 1) AND E.Handled, 'Keyboard inspection');
    P.Enabled:=False;
    Send(gekKeyDown, $4000004F);
    Check((P.CursorIndex = 1) AND NOT E.Handled, 'Disabled');
    P.ClearSamples;
    Check((P.CursorIndex = -1) AND (P.SampleCount[1] = 0) AND (P.SeriesCount = 2), 'Clear keeps series');
    H.SetDistribution([], 4, 0, 1);
    H.Paint(C);
    Check(H.SampleCount[0] = 0, 'Empty distribution');
    H.SetDistribution([0, 0.25, 0.75, 1, 2, -1], 4, 0, 1);
    Check((H.Samples[0, 0] = 1) AND (H.Samples[0, 1] = 1) AND (H.Samples[0, 3] = 2), 'Bin boundaries');
    H.SetDistribution([1, 1, 1], 4, 0, 1);
    H.GetRange(Lo, Hi);
    Check((Lo = 0) AND (Hi = 3), 'Constant distribution');
    S.SetSamples([0.5, 0.5, 0.5]);
    S.GetRange(Lo, Hi);
    Check((Lo < 0.5) AND (Hi > 0.5), 'Constant trend');
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(P, GuiDarkTheme);
        1: GuiApplyTheme(P, GuiReactorTheme);
        2: GuiApplyTheme(P, GuiStudioTheme);
      end;
      P.Enabled:=I <> 1;
      P.Arrange(GuiRect(0, 0, I * 180, 140));
      P.PushFrame([55, -20]);
      P.Paint(C);
      H.Paint(C);
      S.Paint(C);
      Check(C.ClipDepth = 0, 'Balanced drawing ' + IntToStr(I));
    end;
  finally
    Bank.Free;
    Gauge.Free;
    P.Free;
    H.Free;
    S.Free;
    C.Free;
  end;
end;

begin
  TestCoverage;
  TestTimeWindow;
  TestMotionAndHints;
  Run;
end.
