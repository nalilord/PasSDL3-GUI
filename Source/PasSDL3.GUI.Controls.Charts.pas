unit PasSDL3.GUI.Controls.Charts;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core;

type
  TGuiVUMeter = class(TGuiControl)
  private type
    TChannel = record
      FLevel: TGuiFloat;
      FDisplayed: TGuiFloat;
      FPeak: TGuiFloat;
      FPeakTime: UInt64;
      FClipped: Boolean;
    end;
  private
    FChannels: array of TChannel;
    FMinDecibels, FMaxDecibels: TGuiFloat;
    FWarningDecibels, FCriticalDecibels: TGuiFloat;
    FReleaseRate, FPeakDecayRate: TGuiFloat;
    FPeakHoldTime: Cardinal;
    FLastTime: UInt64;
    FTimeValid: Boolean;
    FOrientation: TGuiOrientation;
    FSegmentCount, FTickCount: Integer;
    FSegmentGap, FChannelGap: TGuiFloat;
    FShowScale, FShowPeak, FShowClip: Boolean;
    FLowColor, FWarningColor, FCriticalColor, FPeakColor: TGuiColor;
    procedure CheckChannel(AChannel: Integer);
    function GetChannelCount: Integer;
    procedure SetChannelCount(AValue: Integer);
    function GetLevel(AChannel: Integer): TGuiFloat;
    function GetDisplayedLevel(AChannel: Integer): TGuiFloat;
    function GetPeakLevel(AChannel: Integer): TGuiFloat;
    function GetClipped(AChannel: Integer): Boolean;
    procedure SetMinDecibels(AValue: TGuiFloat);
    procedure SetMaxDecibels(AValue: TGuiFloat);
    procedure SetWarningDecibels(AValue: TGuiFloat);
    procedure SetCriticalDecibels(AValue: TGuiFloat);
    procedure SetReleaseRate(AValue: TGuiFloat);
    procedure SetPeakDecayRate(AValue: TGuiFloat);
    procedure SetSegmentCount(AValue: Integer);
    procedure SetTickCount(AValue: Integer);
    procedure SetSegmentGap(AValue: TGuiFloat);
    procedure SetChannelGap(AValue: TGuiFloat);
    procedure SetOrientation(AValue: TGuiOrientation);
    function Ratio(AValue: TGuiFloat): TGuiFloat;
    function ZoneColor(AValue: TGuiFloat): TGuiColor;
    procedure PaintChannel(ACanvas: TGuiCanvas; const ARect: TGuiRect; AChannel: Integer);
    procedure PaintScale(ACanvas: TGuiCanvas; const ARect, AScale: TGuiRect);
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    procedure SetRange(AMinDecibels, AMaxDecibels: TGuiFloat);
    procedure SetThresholds(AWarningDecibels, ACriticalDecibels: TGuiFloat);
    procedure SetLevel(AChannel: Integer; ADecibels: TGuiFloat);
    procedure SetLinearLevel(AChannel: Integer; AAmplitude: TGuiFloat);
    procedure UpdateLevels;
    procedure ResetPeaks;
    property ChannelCount: Integer read GetChannelCount write SetChannelCount;
    property Levels[AChannel: Integer]: TGuiFloat read GetLevel write SetLevel;
    property DisplayedLevels[AChannel: Integer]: TGuiFloat read GetDisplayedLevel;
    property PeakLevels[AChannel: Integer]: TGuiFloat read GetPeakLevel;
    property Clipped[AChannel: Integer]: Boolean read GetClipped;
    property MinDecibels: TGuiFloat read FMinDecibels write SetMinDecibels;
    property MaxDecibels: TGuiFloat read FMaxDecibels write SetMaxDecibels;
    property WarningDecibels: TGuiFloat read FWarningDecibels write SetWarningDecibels;
    property CriticalDecibels: TGuiFloat read FCriticalDecibels write SetCriticalDecibels;
    property ReleaseRate: TGuiFloat read FReleaseRate write SetReleaseRate;
    property PeakDecayRate: TGuiFloat read FPeakDecayRate write SetPeakDecayRate;
    property PeakHoldTime: Cardinal read FPeakHoldTime write FPeakHoldTime;
    property Orientation: TGuiOrientation read FOrientation write SetOrientation;
    property SegmentCount: Integer read FSegmentCount write SetSegmentCount;
    property SegmentGap: TGuiFloat read FSegmentGap write SetSegmentGap;
    property ChannelGap: TGuiFloat read FChannelGap write SetChannelGap;
    property TickCount: Integer read FTickCount write SetTickCount;
    property ShowScale: Boolean read FShowScale write FShowScale;
    property ShowPeak: Boolean read FShowPeak write FShowPeak;
    property ShowClip: Boolean read FShowClip write FShowClip;
    property LowColor: TGuiColor read FLowColor write FLowColor;
    property WarningColor: TGuiColor read FWarningColor write FWarningColor;
    property CriticalColor: TGuiColor read FCriticalColor write FCriticalColor;
    property PeakColor: TGuiColor read FPeakColor write FPeakColor;
  end;

  TGuiDialGauge = class(TGuiControl)
  private
    FMinValue: TGuiFloat;
    FMaxValue: TGuiFloat;
    FValue: TGuiFloat;
    FStartAngle: TGuiFloat;
    FEndAngle: TGuiFloat;
    FTickCount: Integer;
    FMajorTickEvery: Integer;
    FShowText: Boolean;
    FShowValue: Boolean;
    FNeedleColor: TGuiColor;
    FTickColor: TGuiColor;
    FArcColor: TGuiColor;
    FFillColor: TGuiColor;
    procedure SetMinValue(AValue: TGuiFloat);
    procedure SetMaxValue(AValue: TGuiFloat);
    procedure SetValue(AValue: TGuiFloat);
    function ValueRatio: TGuiFloat;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    property MinValue: TGuiFloat read FMinValue write SetMinValue;
    property MaxValue: TGuiFloat read FMaxValue write SetMaxValue;
    property Value: TGuiFloat read FValue write SetValue;
    property StartAngle: TGuiFloat read FStartAngle write FStartAngle;
    property EndAngle: TGuiFloat read FEndAngle write FEndAngle;
    property TickCount: Integer read FTickCount write FTickCount;
    property MajorTickEvery: Integer read FMajorTickEvery write FMajorTickEvery;
    property ShowText: Boolean read FShowText write FShowText;
    property ShowValue: Boolean read FShowValue write FShowValue;
    property NeedleColor: TGuiColor read FNeedleColor write FNeedleColor;
    property TickColor: TGuiColor read FTickColor write FTickColor;
    property ArcColor: TGuiColor read FArcColor write FArcColor;
    property FillColor: TGuiColor read FFillColor write FFillColor;
  end;

  TGuiScopeMarker = class
  private
    FX: TGuiFloat;
    FY: TGuiFloat;
    FSize: TGuiFloat;
    FColor: TGuiColor;
    FCaption: String;
  public
    constructor Create(AX, AY: TGuiFloat; const AColor: TGuiColor;
      ASize: TGuiFloat; const ACaption: String);
    property X: TGuiFloat read FX write FX;
    property Y: TGuiFloat read FY write FY;
    property Size: TGuiFloat read FSize write FSize;
    property Color: TGuiColor read FColor write FColor;
    property Caption: String read FCaption write FCaption;
  end;

  TGuiScope = class(TGuiControl)
  private
    FMarkers: TList;
    FShowGrid: Boolean;
    FGridDivisions: Integer;
    FShowRings: Boolean;
    FRingCount: Integer;
    FShowCrosshair: Boolean;
    FShowSweep: Boolean;
    FSweepAngle: TGuiFloat;
    FGridColor: TGuiColor;
    FRingColor: TGuiColor;
    FCrosshairColor: TGuiColor;
    FSweepColor: TGuiColor;
    function GetMarker(AIndex: Integer): TGuiScopeMarker;
    function GetMarkerCount: Integer;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddMarker(AX, AY: TGuiFloat; const AColor: TGuiColor;
      ASize: TGuiFloat = 5; const ACaption: String = ''): TGuiScopeMarker;
    procedure ClearMarkers;
    property Markers[AIndex: Integer]: TGuiScopeMarker read GetMarker;
    property MarkerCount: Integer read GetMarkerCount;
    property ShowGrid: Boolean read FShowGrid write FShowGrid;
    property GridDivisions: Integer read FGridDivisions write FGridDivisions;
    property ShowRings: Boolean read FShowRings write FShowRings;
    property RingCount: Integer read FRingCount write FRingCount;
    property ShowCrosshair: Boolean read FShowCrosshair write FShowCrosshair;
    property ShowSweep: Boolean read FShowSweep write FShowSweep;
    property SweepAngle: TGuiFloat read FSweepAngle write FSweepAngle;
    property GridColor: TGuiColor read FGridColor write FGridColor;
    property RingColor: TGuiColor read FRingColor write FRingColor;
    property CrosshairColor: TGuiColor read FCrosshairColor write FCrosshairColor;
    property SweepColor: TGuiColor read FSweepColor write FSweepColor;
  end;

implementation

constructor TGuiVUMeter.Create;
begin
  inherited Create;
  Bounds:=GuiRect(0, 0, 86, 240);
  Padding:=GuiBox(4);
  CanFocus:=False;
  TabStop:=False;
  ShowFocus:=False;
  FMinDecibels:=-60;
  FMaxDecibels:=0;
  FWarningDecibels:=-12;
  FCriticalDecibels:=-3;
  FReleaseRate:=24;
  FPeakDecayRate:=18;
  FPeakHoldTime:=1000;
  FOrientation:=goVertical;
  FSegmentCount:=60;
  FSegmentGap:=1;
  FChannelGap:=2;
  FTickCount:=6;
  FShowScale:=True;
  FShowPeak:=True;
  FShowClip:=True;
  FLowColor:=GuiColor(34, 201, 67);
  FWarningColor:=GuiColor(231, 219, 40);
  FCriticalColor:=GuiColor(237, 61, 38);
  FPeakColor:=GuiColor(234, 237, 240);
  SetChannelCount(2);
end;

function TGuiVUMeter.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

function TGuiVUMeter.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;
end;

procedure TGuiVUMeter.CheckChannel(AChannel: Integer);
begin
  if (AChannel < 0) OR (AChannel >= Length(FChannels)) then
    raise EArgumentOutOfRangeException.Create('Invalid VU channel');
end;

function TGuiVUMeter.GetChannelCount: Integer;
begin
  Result:=Length(FChannels);
end;

procedure TGuiVUMeter.SetChannelCount(AValue: Integer);
var
  I, OldCount: Integer;
begin
  if (AValue < 1) OR (AValue > 32) then
    raise EArgumentOutOfRangeException.Create('VU channel count must be 1..32');
  OldCount:=Length(FChannels);
  SetLength(FChannels, AValue);
  for I:=OldCount to AValue - 1 do
  begin
    FChannels[I].FLevel:=FMinDecibels;
    FChannels[I].FDisplayed:=FMinDecibels;
    FChannels[I].FPeak:=FMinDecibels;
  end;
end;

procedure TGuiVUMeter.SetRange(AMinDecibels, AMaxDecibels: TGuiFloat);
var
  I: Integer;
begin
  if IsNan(AMinDecibels) OR IsInfinite(AMinDecibels) OR IsNan(AMaxDecibels) OR
    IsInfinite(AMaxDecibels) OR (AMinDecibels >= AMaxDecibels) then
    raise EArgumentException.Create('VU range must be finite and increasing');
  FMinDecibels:=AMinDecibels;
  FMaxDecibels:=AMaxDecibels;
  FWarningDecibels:=EnsureRange(FWarningDecibels, FMinDecibels, FMaxDecibels);
  FCriticalDecibels:=EnsureRange(FCriticalDecibels, FMinDecibels, FMaxDecibels);
  for I:=0 to High(FChannels) do
  begin
    FChannels[I].FLevel:=EnsureRange(FChannels[I].FLevel, FMinDecibels, FMaxDecibels);
    FChannels[I].FDisplayed:=EnsureRange(FChannels[I].FDisplayed, FMinDecibels, FMaxDecibels);
    FChannels[I].FPeak:=EnsureRange(FChannels[I].FPeak, FMinDecibels, FMaxDecibels);
  end;
end;

procedure TGuiVUMeter.SetMinDecibels(AValue: TGuiFloat);
begin
  SetRange(AValue, FMaxDecibels);
end;

procedure TGuiVUMeter.SetMaxDecibels(AValue: TGuiFloat);
begin
  SetRange(FMinDecibels, AValue);
end;

procedure TGuiVUMeter.SetThresholds(AWarningDecibels, ACriticalDecibels: TGuiFloat);
begin
  if IsNan(AWarningDecibels) OR IsInfinite(AWarningDecibels) OR IsNan(ACriticalDecibels) OR
    IsInfinite(ACriticalDecibels) OR (AWarningDecibels < FMinDecibels) OR
    (ACriticalDecibels > FMaxDecibels) OR (AWarningDecibels > ACriticalDecibels) then
    raise EArgumentException.Create('VU thresholds must be finite, ordered, and inside the range');
  FWarningDecibels:=AWarningDecibels;
  FCriticalDecibels:=ACriticalDecibels;
end;

procedure TGuiVUMeter.SetWarningDecibels(AValue: TGuiFloat);
begin
  SetThresholds(AValue, FCriticalDecibels);
end;

procedure TGuiVUMeter.SetCriticalDecibels(AValue: TGuiFloat);
begin
  SetThresholds(FWarningDecibels, AValue);
end;

procedure TGuiVUMeter.SetReleaseRate(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('Invalid VU release rate');
  FReleaseRate:=AValue;
end;

procedure TGuiVUMeter.SetPeakDecayRate(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('Invalid VU peak decay rate');
  FPeakDecayRate:=AValue;
end;

procedure TGuiVUMeter.SetSegmentCount(AValue: Integer);
begin
  if AValue < 0 then raise EArgumentException.Create('Invalid VU segment count');
  FSegmentCount:=AValue;
end;

procedure TGuiVUMeter.SetTickCount(AValue: Integer);
begin
  if AValue < 0 then raise EArgumentException.Create('Invalid VU tick count');
  FTickCount:=AValue;
end;

procedure TGuiVUMeter.SetSegmentGap(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('Invalid VU segment gap');
  FSegmentGap:=AValue;
end;

procedure TGuiVUMeter.SetChannelGap(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('Invalid VU channel gap');
  FChannelGap:=AValue;
end;

procedure TGuiVUMeter.SetOrientation(AValue: TGuiOrientation);
begin
  if NOT (AValue IN [goHorizontal, goVertical]) then
    raise EArgumentException.Create('Invalid VU orientation');
  FOrientation:=AValue;
end;

procedure TGuiVUMeter.UpdateLevels;
var
  NowTime, Age: UInt64;
  Elapsed, PeakElapsed, Rate: Double;
  I: Integer;
begin
  NowTime:=AnimationTime;
  Elapsed:=0;
  if FTimeValid AND (NowTime >= FLastTime) then Elapsed:=(NowTime - FLastTime) / 1000;
  FLastTime:=NowTime;
  FTimeValid:=True;
  if NOT Enabled then Exit;
  for I:=0 to High(FChannels) do
  begin
    Rate:=FReleaseRate;
    if FReleaseRate = 0 then FChannels[I].FDisplayed:=FChannels[I].FLevel
    else FChannels[I].FDisplayed:=Max(FChannels[I].FLevel, FChannels[I].FDisplayed - Rate * Elapsed);
    Age:=0;
    if NowTime >= FChannels[I].FPeakTime then Age:=NowTime - FChannels[I].FPeakTime;
    PeakElapsed:=Age;
    PeakElapsed:=Min(Elapsed, Max(0, (PeakElapsed - FPeakHoldTime) / 1000));
    Rate:=FPeakDecayRate;
    FChannels[I].FPeak:=Max(FChannels[I].FDisplayed, FChannels[I].FPeak - Rate * PeakElapsed);
  end;
end;

procedure TGuiVUMeter.SetLevel(AChannel: Integer; ADecibels: TGuiFloat);
begin
  CheckChannel(AChannel);
  if IsNan(ADecibels) OR IsInfinite(ADecibels) then raise EArgumentException.Create('VU level must be finite');
  UpdateLevels;
  FChannels[AChannel].FLevel:=EnsureRange(ADecibels, FMinDecibels, FMaxDecibels);
  FChannels[AChannel].FDisplayed:=Max(FChannels[AChannel].FDisplayed, FChannels[AChannel].FLevel);
  if FChannels[AChannel].FLevel >= FChannels[AChannel].FPeak then
  begin
    FChannels[AChannel].FPeak:=FChannels[AChannel].FLevel;
    FChannels[AChannel].FPeakTime:=FLastTime;
  end;
  if ADecibels >= FMaxDecibels then FChannels[AChannel].FClipped:=True;
end;

procedure TGuiVUMeter.SetLinearLevel(AChannel: Integer; AAmplitude: TGuiFloat);
begin
  CheckChannel(AChannel);
  if IsNan(AAmplitude) OR IsInfinite(AAmplitude) OR (AAmplitude < 0) then
    raise EArgumentException.Create('VU amplitude must be finite and nonnegative');
  if AAmplitude = 0 then SetLevel(AChannel, FMinDecibels)
  else SetLevel(AChannel, 20 * Log10(AAmplitude));
end;

function TGuiVUMeter.GetLevel(AChannel: Integer): TGuiFloat;
begin
  CheckChannel(AChannel);
  Result:=FChannels[AChannel].FLevel;
end;

function TGuiVUMeter.GetDisplayedLevel(AChannel: Integer): TGuiFloat;
begin
  CheckChannel(AChannel);
  UpdateLevels;
  Result:=FChannels[AChannel].FDisplayed;
end;

function TGuiVUMeter.GetPeakLevel(AChannel: Integer): TGuiFloat;
begin
  CheckChannel(AChannel);
  UpdateLevels;
  Result:=FChannels[AChannel].FPeak;
end;

function TGuiVUMeter.GetClipped(AChannel: Integer): Boolean;
begin
  CheckChannel(AChannel);
  Result:=FChannels[AChannel].FClipped;
end;

procedure TGuiVUMeter.ResetPeaks;
var
  I: Integer;
begin
  UpdateLevels;
  for I:=0 to High(FChannels) do
  begin
    FChannels[I].FPeak:=FChannels[I].FDisplayed;
    FChannels[I].FPeakTime:=FLastTime;
    FChannels[I].FClipped:=False;
  end;
end;

function TGuiVUMeter.Ratio(AValue: TGuiFloat): TGuiFloat;
var
  Span, Value: Double;
begin
  Span:=FMaxDecibels;
  Span:=Span - FMinDecibels;
  Value:=AValue;
  Result:=EnsureRange((Value - FMinDecibels) / Span, 0, 1);
end;

function TGuiVUMeter.ZoneColor(AValue: TGuiFloat): TGuiColor;
begin
  Result:=FLowColor;
  if AValue >= FCriticalDecibels then Result:=FCriticalColor
  else if AValue >= FWarningDecibels then Result:=FWarningColor;
  if NOT Enabled then Result:=Style.DisabledTextColor;
end;

procedure TGuiVUMeter.PaintChannel(ACanvas: TGuiCanvas; const ARect: TGuiRect; AChannel: Integer);
var
  Rect, Segment, Lit, Peak: TGuiRect;
  I, Count: Integer;
  Length, Slot, Gap, Amount, Position, Value, Start, Stop: TGuiFloat;
  Color: TGuiColor;
  Span: Double;
begin
  ACanvas.FillRect(ARect, Style.PressedBackgroundColor);
  ACanvas.DrawBorder(ARect, Min(1, Min(ARect.Width, ARect.Height) / 2), Style.BorderColor);
  Rect:=GuiInflateRect(ARect, GuiBox(1));
  if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
  Length:=Rect.Height;
  if FOrientation = goHorizontal then Length:=Rect.Width;
  Count:=Max(1, Trunc(Min(4096, Length)));
  if FSegmentCount > 0 then Count:=Min(Count, FSegmentCount);
  Slot:=Length / Count;
  Span:=FMaxDecibels;
  Span:=Span - FMinDecibels;
  Gap:=0;
  if (FSegmentCount > 0) AND (FSegmentCount <= Count) then Gap:=Min(FSegmentGap, Slot / 2);
  for I:=0 to Count - 1 do
  begin
    Value:=FMinDecibels + Span * ((I + 0.5) / Count);
    Color:=ZoneColor(Value);
    { Cumulative pixel boundaries avoid holes from independently rounded fractional segment heights. }
    Start:=Floor(I * Slot);
    Stop:=Floor((I + 1) * Slot);
    if FOrientation = goVertical then
      Segment:=GuiRect(Rect.Left, Rect.Top + Length - Stop, Rect.Width, Stop - Start - Min(Gap, Max(0, Stop - Start - 1)))
    else Segment:=GuiRect(Rect.Left + Start, Rect.Top, Stop - Start - Min(Gap, Max(0, Stop - Start - 1)), Rect.Height);
    ACanvas.FillRect(Segment, GuiMixColor(Style.BackgroundColor, Color, 0.1));
    Amount:=EnsureRange(Ratio(FChannels[AChannel].FDisplayed) * Count - I, 0, 1);
    if Amount > 0 then
    begin
      Lit:=Segment;
      if FOrientation = goVertical then
      begin
        Lit.Height:=Segment.Height * Amount;
        Lit.Top:=Segment.Top + Segment.Height - Lit.Height;
      end else
        Lit.Width:=Segment.Width * Amount;
      ACanvas.FillRect(Lit, Color);
    end;
  end;
  if FShowPeak AND (FChannels[AChannel].FPeak > FMinDecibels) then
  begin
    Position:=Ratio(FChannels[AChannel].FPeak);
    if FOrientation = goVertical then
      Peak:=GuiRect(Rect.Left, Rect.Top + (Length - 1) * (1 - Position), Rect.Width, Min(1, Rect.Height))
    else Peak:=GuiRect(Rect.Left + (Length - 1) * Position, Rect.Top, Min(1, Rect.Width), Rect.Height);
    Color:=FPeakColor;
    if NOT Enabled then Color:=Style.DisabledTextColor;
    ACanvas.FillRect(Peak, Color);
  end;
end;

procedure TGuiVUMeter.PaintScale(ACanvas: TGuiCanvas; const ARect, AScale: TGuiRect);
var
  Count, I: Integer;
  Value, Position, Length, Spacing: TGuiFloat;
  LabelRect: TGuiRect;
  Span: Double;
begin
  if NOT FShowScale OR (FTickCount = 0) then Exit;
  Length:=ARect.Height;
  Spacing:=Max(12, ACanvas.MeasureText('0').Height + 4);
  if FOrientation = goHorizontal then
  begin
    Length:=ARect.Width;
    Spacing:=Max(36, ACanvas.MeasureText(FloatToStr(FMinDecibels)).Width + 8);
  end;
  Count:=Min(FTickCount, Trunc(Min(64, Max(0, Length / Spacing))));
  if Count < 1 then Exit;
  Span:=FMaxDecibels;
  Span:=Span - FMinDecibels;
  for I:=0 to Count do
  begin
    Value:=FMinDecibels + Span * (I / Count);
    if FOrientation = goVertical then
    begin
      Position:=ARect.Top + 1 + Max(0, ARect.Height - 2) * (1 - I / Count);
      LabelRect:=GuiRect(AScale.Left, EnsureRange(Position - Spacing / 2, AScale.Top,
        Max(AScale.Top, AScale.Top + AScale.Height - Spacing)), Max(0, AScale.Width - 6), Spacing);
      DrawControlText(ACanvas, FormatFloat('0.#', Value), LabelRect, Style.DisabledTextColor, ghtaRight, gvtaCenter);
      ACanvas.FillRect(GuiRect(ARect.Left - 4, Position, 3, 1), Style.DisabledTextColor);
    end else
    begin
      Position:=ARect.Left + 1 + Max(0, ARect.Width - 2) * (I / Count);
      LabelRect:=GuiRect(EnsureRange(Position - Spacing / 2, AScale.Left,
        Max(AScale.Left, AScale.Left + AScale.Width - Spacing)), AScale.Top + 3, Spacing, Max(0, AScale.Height - 3));
      DrawControlText(ACanvas, FormatFloat('0.#', Value), LabelRect, Style.DisabledTextColor, ghtaCenter, gvtaCenter);
      ACanvas.FillRect(GuiRect(Position, ARect.Top + ARect.Height + 1, 1, 3), Style.DisabledTextColor);
    end;
  end;
end;

procedure TGuiVUMeter.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect, Scale, Channel, Lamp: TGuiRect;
  ScaleSize, Thickness, Gap: TGuiFloat;
  I: Integer;
  Color: TGuiColor;
begin
  if (Bounds.Width <= 0) OR (Bounds.Height <= 0) then Exit;
  UpdateLevels;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
    Rect:=GuiInflateRect(AbsoluteBounds, Padding);
    if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
    Scale:=Rect;
    if FShowScale then
    begin
      if FOrientation = goVertical then
      begin
        ScaleSize:=Min(Rect.Width, Max(ACanvas.MeasureText(FormatFloat('0.#', FMinDecibels)).Width,
          ACanvas.MeasureText(FormatFloat('0.#', FMaxDecibels)).Width) + 10);
        Scale.Width:=ScaleSize;
        Rect.Left:=Rect.Left + ScaleSize;
        Rect.Width:=Rect.Width - ScaleSize;
      end else
      begin
        ScaleSize:=Min(Rect.Height, ACanvas.MeasureText('0').Height + 6);
        Scale.Top:=Rect.Top + Rect.Height - ScaleSize;
        Scale.Height:=ScaleSize;
        Rect.Height:=Rect.Height - ScaleSize;
      end;
    end;
    if FShowClip then
    begin
      if FOrientation = goVertical then
      begin
        Rect.Top:=Rect.Top + 7;
        Rect.Height:=Rect.Height - 7;
      end else
        Rect.Width:=Rect.Width - 7;
    end;
    if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
    Thickness:=Rect.Width / ChannelCount;
    if FOrientation = goHorizontal then Thickness:=Rect.Height / ChannelCount;
    Gap:=Min(FChannelGap, Thickness / 2);
    for I:=0 to High(FChannels) do
    begin
      if FOrientation = goVertical then
        Channel:=GuiRect(Rect.Left + I * Thickness, Rect.Top, Thickness - Gap, Rect.Height)
      else Channel:=GuiRect(Rect.Left, Rect.Top + I * Thickness, Rect.Width, Thickness - Gap);
      PaintChannel(ACanvas, Channel, I);
      if FShowClip then
      begin
        if FOrientation = goVertical then Lamp:=GuiRect(Channel.Left, Rect.Top - 7, Channel.Width, 4)
        else Lamp:=GuiRect(Rect.Left + Rect.Width + 3, Channel.Top, 4, Channel.Height);
        Color:=GuiMixColor(Style.BackgroundColor, FCriticalColor, 0.12);
        if FChannels[I].FClipped then Color:=FCriticalColor;
        if NOT Enabled then Color:=GuiMixColor(Style.BackgroundColor, Style.DisabledTextColor, 0.2);
        ACanvas.FillRect(Lamp, Color);
        ACanvas.DrawBorder(Lamp, Min(1, Min(Lamp.Width, Lamp.Height) / 2), Style.BorderColor);
      end;
    end;
    PaintScale(ACanvas, Rect, Scale);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure GuiDrawDialArc(ACanvas: TGuiCanvas; const ACenter: TGuiPoint;
  ARadius, AStartAngle, AEndAngle, ARatio: TGuiFloat;
  const AColor: TGuiColor; AWidth: TGuiFloat);
var
  I: Integer;
  Steps: Integer;
  Angle1: TGuiFloat;
  Angle2: TGuiFloat;
  Range: TGuiFloat;
  Point1: TGuiPoint;
  Point2: TGuiPoint;
begin
  if ARatio <= 0 then
    Exit;
  if ARatio > 1 then
    ARatio:=1;
  Steps:=Max(2, Round(48 * ARatio));
  Range:=(AEndAngle - AStartAngle) * ARatio;
  for I:=0 to Steps - 1 do
  begin
    Angle1:=DegToRad(AStartAngle + (Range * I / Steps));
    Angle2:=DegToRad(AStartAngle + (Range * (I + 1) / Steps));
    Point1:=GuiPoint(
      ACenter.X + Cos(Angle1) * ARadius,
      ACenter.Y - Sin(Angle1) * ARadius
    );
    Point2:=GuiPoint(
      ACenter.X + Cos(Angle2) * ARadius,
      ACenter.Y - Sin(Angle2) * ARadius
    );
    ACanvas.DrawLine(Point1, Point2, AWidth, AColor);
  end;
end;

constructor TGuiDialGauge.Create;
begin
  inherited Create;
  FMinValue:=0;
  FMaxValue:=100;
  FValue:=0;
  FStartAngle:=220;
  FEndAngle:=-40;
  FTickCount:=24;
  FMajorTickEvery:=4;
  FShowText:=True;
  FShowValue:=True;
  FNeedleColor:=GuiColor(255, 232, 170);
  FTickColor:=GuiColor(210, 220, 190, 150);
  FArcColor:=GuiColor(80, 94, 76, 220);
  FFillColor:=GuiColor(118, 214, 180, 230);
  Padding:=GuiBox(6);
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
  TextHorizontalAlign:=ghtaCenter;
  TextVerticalAlign:=gvtaCenter;
end;

procedure TGuiDialGauge.SetMinValue(AValue: TGuiFloat);
begin
  FMinValue:=AValue;
  if FMaxValue < FMinValue then
    FMaxValue:=FMinValue;
  SetValue(FValue);
end;

procedure TGuiDialGauge.SetMaxValue(AValue: TGuiFloat);
begin
  FMaxValue:=AValue;
  if FMinValue > FMaxValue then
    FMinValue:=FMaxValue;
  SetValue(FValue);
end;

procedure TGuiDialGauge.SetValue(AValue: TGuiFloat);
begin
  if AValue < FMinValue then
    AValue:=FMinValue;
  if AValue > FMaxValue then
    AValue:=FMaxValue;
  FValue:=AValue;
end;

function TGuiDialGauge.ValueRatio: TGuiFloat;
begin
  Result:=0;
  if FMaxValue > FMinValue then
    Result:=(FValue - FMinValue) / (FMaxValue - FMinValue);
  if Result < 0 then
    Result:=0;
  if Result > 1 then
    Result:=1;
end;

procedure TGuiDialGauge.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  InnerRect: TGuiRect;
  Center: TGuiPoint;
  Radius: TGuiFloat;
  Ratio: TGuiFloat;
  States: TGuiControlVisualStates;
  I: Integer;
  Angle: TGuiFloat;
  Point1: TGuiPoint;
  Point2: TGuiPoint;
  TickLength: TGuiFloat;
  TextValue: String;
begin
  States:=[];
  if NOT Enabled then
    Include(States, gcvsDisabled);
  Rect:=AbsoluteBounds;
  InnerRect:=GuiInflateRect(Rect, Padding);
  ACanvas.DrawSurface(
    GuiResolveBackgroundDrawable(Style, States),
    Rect,
    Style.CornerRadius
  );
  Center:=GuiPoint(
    InnerRect.Left + (InnerRect.Width / 2),
    InnerRect.Top + (InnerRect.Height / 2)
  );
  if InnerRect.Width < InnerRect.Height then
    Radius:=InnerRect.Width / 2
  else
    Radius:=InnerRect.Height / 2;
  Radius:=Radius - 4;
  if Radius < 4 then
    Radius:=4;
  Ratio:=ValueRatio;
  GuiDrawDialArc(ACanvas, Center, Radius, FStartAngle, FEndAngle, 1,
    FArcColor, 2);
  GuiDrawDialArc(ACanvas, Center, Radius, FStartAngle, FEndAngle, Ratio,
    FFillColor, 4);
  if FTickCount > 1 then
  begin
    for I:=0 to FTickCount - 1 do
    begin
      Angle:=DegToRad(
        FStartAngle + ((FEndAngle - FStartAngle) * I / (FTickCount - 1))
      );
      TickLength:=7;
      if (FMajorTickEvery > 0) AND ((I MOD FMajorTickEvery) = 0) then
        TickLength:=11;
      Point1:=GuiPoint(
        Center.X + Cos(Angle) * (Radius - TickLength),
        Center.Y - Sin(Angle) * (Radius - TickLength)
      );
      Point2:=GuiPoint(
        Center.X + Cos(Angle) * Radius,
        Center.Y - Sin(Angle) * Radius
      );
      ACanvas.DrawLine(Point1, Point2, 1, FTickColor);
    end;
  end;
  Angle:=DegToRad(FStartAngle + ((FEndAngle - FStartAngle) * Ratio));
  Point2:=GuiPoint(
    Center.X + Cos(Angle) * (Radius - 16),
    Center.Y - Sin(Angle) * (Radius - 16)
  );
  ACanvas.DrawLine(Center, Point2, 2, FNeedleColor);
  ACanvas.FillRect(
    GuiRect(Center.X - 4, Center.Y - 4, 8, 8),
    FNeedleColor
  );
  DrawControlBorder(ACanvas, Rect, GuiResolveBorderColor(Style, States));
  if FShowText AND (Caption <> '') then
  begin
    DrawControlText(
      ACanvas,
      Caption,
      GuiRect(Rect.Left, Rect.Top + Rect.Height - 24, Rect.Width, 20),
      GuiResolveTextColor(Style, States),
      ghtaCenter,
      gvtaCenter
    );
  end;
  if FShowValue then
  begin
    TextValue:=FormatFloat('0', FValue);
    DrawControlText(
      ACanvas,
      TextValue,
      GuiRect(Rect.Left, Center.Y - 12, Rect.Width, 24),
      GuiResolveTextColor(Style, States),
      ghtaCenter,
      gvtaCenter
    );
  end;
end;

constructor TGuiScopeMarker.Create(AX, AY: TGuiFloat;
  const AColor: TGuiColor; ASize: TGuiFloat; const ACaption: String);
begin
  inherited Create;
  FX:=AX;
  FY:=AY;
  FColor:=AColor;
  FSize:=ASize;
  FCaption:=ACaption;
end;

constructor TGuiScope.Create;
begin
  inherited Create;
  FMarkers:=TList.Create;
  FShowGrid:=True;
  FGridDivisions:=4;
  FShowRings:=True;
  FRingCount:=3;
  FShowCrosshair:=True;
  FShowSweep:=False;
  FSweepAngle:=45;
  FGridColor:=GuiColor(95, 160, 105, 95);
  FRingColor:=GuiColor(95, 160, 105, 120);
  FCrosshairColor:=GuiColor(180, 230, 150, 150);
  FSweepColor:=GuiColor(180, 230, 150, 200);
  Padding:=GuiBox(6);
  BackgroundColor:=GuiColor(10, 16, 13, 220);
  BorderColor:=GuiColor(78, 92, 112);
end;

destructor TGuiScope.Destroy;
begin
  ClearMarkers;
  FMarkers.Free;
  inherited Destroy;
end;

function TGuiScope.AddMarker(AX, AY: TGuiFloat;
  const AColor: TGuiColor; ASize: TGuiFloat;
  const ACaption: String): TGuiScopeMarker;
begin
  Result:=TGuiScopeMarker.Create(AX, AY, AColor, ASize, ACaption);
  FMarkers.Add(Result);
end;

procedure TGuiScope.ClearMarkers;
var
  I: Integer;
begin
  for I:=0 to FMarkers.Count - 1 do
    TObject(FMarkers[I]).Free;
  FMarkers.Clear;
end;

function TGuiScope.GetMarker(AIndex: Integer): TGuiScopeMarker;
begin
  Result:=nil;
  if (AIndex >= 0) AND (AIndex < FMarkers.Count) then
    Result:=TGuiScopeMarker(FMarkers[AIndex]);
end;

function TGuiScope.GetMarkerCount: Integer;
begin
  Result:=FMarkers.Count;
end;

procedure TGuiScope.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  ScopeRect: TGuiRect;
  Center: TGuiPoint;
  Radius: TGuiFloat;
  States: TGuiControlVisualStates;
  I: Integer;
  X: TGuiFloat;
  Y: TGuiFloat;
  Marker: TGuiScopeMarker;
  MarkerPoint: TGuiPoint;
  MarkerRect: TGuiRect;
  SweepRadians: TGuiFloat;
begin
  States:=[];
  if NOT Enabled then
    Include(States, gcvsDisabled);
  Rect:=AbsoluteBounds;
  ACanvas.DrawSurface(
    GuiResolveBackgroundDrawable(Style, States),
    Rect,
    Style.CornerRadius
  );
  ScopeRect:=GuiInflateRect(Rect, Padding);
  if ScopeRect.Width < 0 then
    ScopeRect.Width:=0;
  if ScopeRect.Height < 0 then
    ScopeRect.Height:=0;
  Center:=GuiPoint(
    ScopeRect.Left + (ScopeRect.Width / 2),
    ScopeRect.Top + (ScopeRect.Height / 2)
  );
  if ScopeRect.Width < ScopeRect.Height then
    Radius:=ScopeRect.Width / 2
  else
    Radius:=ScopeRect.Height / 2;
  if Radius < 1 then
    Radius:=1;
  if FShowGrid AND (FGridDivisions > 0) then
  begin
    for I:=1 to FGridDivisions - 1 do
    begin
      X:=ScopeRect.Left + (ScopeRect.Width * I / FGridDivisions);
      ACanvas.DrawLine(
        GuiPoint(X, ScopeRect.Top),
        GuiPoint(X, ScopeRect.Top + ScopeRect.Height),
        1,
        FGridColor
      );
      Y:=ScopeRect.Top + (ScopeRect.Height * I / FGridDivisions);
      ACanvas.DrawLine(
        GuiPoint(ScopeRect.Left, Y),
        GuiPoint(ScopeRect.Left + ScopeRect.Width, Y),
        1,
        FGridColor
      );
    end;
  end;
  if FShowRings AND (FRingCount > 0) then
  begin
    for I:=1 to FRingCount do
      GuiDrawDialArc(
        ACanvas,
        Center,
        Radius * I / FRingCount,
        0,
        360,
        1,
        FRingColor,
        1
      );
  end;
  if FShowCrosshair then
  begin
    ACanvas.DrawLine(
      GuiPoint(Center.X, ScopeRect.Top),
      GuiPoint(Center.X, ScopeRect.Top + ScopeRect.Height),
      1,
      FCrosshairColor
    );
    ACanvas.DrawLine(
      GuiPoint(ScopeRect.Left, Center.Y),
      GuiPoint(ScopeRect.Left + ScopeRect.Width, Center.Y),
      1,
      FCrosshairColor
    );
  end;
  if FShowSweep then
  begin
    SweepRadians:=DegToRad(FSweepAngle);
    ACanvas.DrawLine(
      Center,
      GuiPoint(
        Center.X + Cos(SweepRadians) * Radius,
        Center.Y - Sin(SweepRadians) * Radius
      ),
      2,
      FSweepColor
    );
  end;
  for I:=0 to FMarkers.Count - 1 do
  begin
    Marker:=TGuiScopeMarker(FMarkers[I]);
    MarkerPoint:=GuiPoint(
      Center.X + (Marker.X * Radius),
      Center.Y - (Marker.Y * Radius)
    );
    MarkerRect:=GuiRect(
      MarkerPoint.X - (Marker.Size / 2),
      MarkerPoint.Y - (Marker.Size / 2),
      Marker.Size,
      Marker.Size
    );
    ACanvas.FillRect(MarkerRect, Marker.Color);
    ACanvas.DrawBorder(
      GuiRect(
        MarkerRect.Left - 2,
        MarkerRect.Top - 2,
        MarkerRect.Width + 4,
        MarkerRect.Height + 4
      ),
      1,
      Marker.Color
    );
    if Marker.Caption <> '' then
    begin
      DrawControlText(
        ACanvas,
        Marker.Caption,
        GuiRect(
          MarkerPoint.X + Marker.Size + 3,
          MarkerPoint.Y - 9,
          80,
          18
        ),
        Style.TextColor,
        ghtaLeft,
        gvtaCenter
      );
    end;
  end;
  DrawControlBorder(ACanvas, Rect, GuiResolveBorderColor(Style, States));
end;

end.
