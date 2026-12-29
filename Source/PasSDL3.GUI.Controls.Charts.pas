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
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.DataDisplay;

type
  TGuiVUClipBorderStyle = (vcbsNone, vcbsRectangle, vcbsRounded);

  TGuiVUChannelColors = record
  private
    FLowColor, FWarningColor, FCriticalColor, FPeakColor, FClipColor: TGuiColor;
  public
    property LowColor: TGuiColor read FLowColor write FLowColor;
    property WarningColor: TGuiColor read FWarningColor write FWarningColor;
    property CriticalColor: TGuiColor read FCriticalColor write FCriticalColor;
    property PeakColor: TGuiColor read FPeakColor write FPeakColor;
    property ClipColor: TGuiColor read FClipColor write FClipColor;
  end;

  TGuiVUMeter = class(TGuiControl)
  private type
    TChannel = record
      FLevel: TGuiFloat;
      FDisplayed: TGuiFloat;
      FPeak: TGuiFloat;
      FPeakTime: UInt64;
      FClipped: Boolean;
      FWidth: TGuiFloat;
      FColors: TGuiVUChannelColors;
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
    FSegmentGap, FChannelGap, FSegmentSize: TGuiFloat;
    FShowScale, FShowPeak, FShowClip, FShowClipBorder: Boolean;
    FShowLimiter, FLimiterDragging: Boolean;
    FLimiterDecibels, FLimiterStart, FLimiterOrigin: TGuiFloat;
    FLimiterColor: TGuiColor;
    FOnLimiterChange: TGuiNotifyEvent;
    FLowColor, FWarningColor, FCriticalColor, FPeakColor: TGuiColor;
    FClipBorderStyle: TGuiVUClipBorderStyle;
    FChannelWidth, FChannelBorderWidth, FPeakThickness: TGuiFloat;
    FClipSize, FClipGap, FClipBorderWidth, FClipCornerRadius: TGuiFloat;
    FTrackColor, FChannelBorderColor, FUnlitColor, FLowStartColor: TGuiColor;
    FSegmentGapColor, FChannelEdgeColor, FClipColor, FClipOffColor: TGuiColor;
    FClipBorderColor, FScaleColor, FTickColor: TGuiColor;
    procedure SetShowLimiter(AValue: Boolean);
    procedure SetLimiterDecibels(AValue: TGuiFloat);
    function GetLimiterActive: Boolean;
    function LevelRect(const ARect: TGuiRect; out AClipSpace: TGuiFloat): TGuiRect;
    function LimiterPosition(const ARect: TGuiRect): TGuiFloat;
    function LimiterPoint(const APoint: TGuiPoint): TGuiFloat;
    function DragThreshold(const APoint: TGuiPoint): TGuiFloat;
    procedure EndLimiterDrag;
    function PaintLimiter(ACanvas: TGuiCanvas; const ARect, AScale: TGuiRect; AClipSpace: TGuiFloat): TGuiRect;
    function GetClipBorderStyle: TGuiVUClipBorderStyle;
    procedure SetClipBorderStyle(AValue: TGuiVUClipBorderStyle);
    function GetChannelWidth(AChannel: Integer): TGuiFloat;
    procedure SetChannelWidthOverride(AChannel: Integer; AValue: TGuiFloat);
    function GetChannelColors(AChannel: Integer): TGuiVUChannelColors;
    procedure SetChannelColors(AChannel: Integer; const AValue: TGuiVUChannelColors);
    procedure SetChannelWidth(AValue: TGuiFloat);
    procedure SetChannelBorderWidth(AValue: TGuiFloat);
    procedure SetPeakThickness(AValue: TGuiFloat);
    procedure SetClipSize(AValue: TGuiFloat);
    procedure SetClipGap(AValue: TGuiFloat);
    procedure SetClipBorderWidth(AValue: TGuiFloat);
    procedure SetClipCornerRadius(AValue: TGuiFloat);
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
    procedure SetSegmentSize(AValue: TGuiFloat);
    procedure SetChannelGap(AValue: TGuiFloat);
    procedure SetOrientation(AValue: TGuiOrientation);
    function Ratio(AValue: TGuiFloat): TGuiFloat;
    procedure PaintChannel(ACanvas: TGuiCanvas; const ARect: TGuiRect; AChannel: Integer);
    procedure PaintClip(ACanvas: TGuiCanvas; const ALamp: TGuiRect; AChannel: Integer);
    procedure PaintScale(ACanvas: TGuiCanvas; const ARect, AScale, AReadout: TGuiRect);
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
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
    property SegmentSize: TGuiFloat read FSegmentSize write SetSegmentSize;
    property ChannelGap: TGuiFloat read FChannelGap write SetChannelGap;
    property TickCount: Integer read FTickCount write SetTickCount;
    property ShowScale: Boolean read FShowScale write FShowScale;
    property ShowPeak: Boolean read FShowPeak write FShowPeak;
    property ShowClip: Boolean read FShowClip write FShowClip;
    property ShowLimiter: Boolean read FShowLimiter write SetShowLimiter;
    property LimiterDecibels: TGuiFloat read FLimiterDecibels write SetLimiterDecibels;
    property LimiterActive: Boolean read GetLimiterActive;
    property LimiterColor: TGuiColor read FLimiterColor write FLimiterColor;
    property OnLimiterChange: TGuiNotifyEvent read FOnLimiterChange write FOnLimiterChange;
    property ShowClipBorder: Boolean read FShowClipBorder write FShowClipBorder;
    property ClipBorderStyle: TGuiVUClipBorderStyle read GetClipBorderStyle write SetClipBorderStyle;
    property ChannelWidths[AChannel: Integer]: TGuiFloat read GetChannelWidth write SetChannelWidthOverride;
    property ChannelColors[AChannel: Integer]: TGuiVUChannelColors read GetChannelColors write SetChannelColors;
    property ChannelWidth: TGuiFloat read FChannelWidth write SetChannelWidth;
    property ChannelBorderWidth: TGuiFloat read FChannelBorderWidth write SetChannelBorderWidth;
    property PeakThickness: TGuiFloat read FPeakThickness write SetPeakThickness;
    property ClipSize: TGuiFloat read FClipSize write SetClipSize;
    property ClipGap: TGuiFloat read FClipGap write SetClipGap;
    property ClipBorderWidth: TGuiFloat read FClipBorderWidth write SetClipBorderWidth;
    property ClipCornerRadius: TGuiFloat read FClipCornerRadius write SetClipCornerRadius;
    property TrackColor: TGuiColor read FTrackColor write FTrackColor;
    property ChannelBorderColor: TGuiColor read FChannelBorderColor write FChannelBorderColor;
    property UnlitColor: TGuiColor read FUnlitColor write FUnlitColor;
    property LowStartColor: TGuiColor read FLowStartColor write FLowStartColor;
    property SegmentGapColor: TGuiColor read FSegmentGapColor write FSegmentGapColor;
    property ChannelEdgeColor: TGuiColor read FChannelEdgeColor write FChannelEdgeColor;
    property ClipColor: TGuiColor read FClipColor write FClipColor;
    property ClipOffColor: TGuiColor read FClipOffColor write FClipOffColor;
    property ClipBorderColor: TGuiColor read FClipBorderColor write FClipBorderColor;
    property ScaleColor: TGuiColor read FScaleColor write FScaleColor;
    property TickColor: TGuiColor read FTickColor write FTickColor;
    property LowColor: TGuiColor read FLowColor write FLowColor;
    property WarningColor: TGuiColor read FWarningColor write FWarningColor;
    property CriticalColor: TGuiColor read FCriticalColor write FCriticalColor;
    property PeakColor: TGuiColor read FPeakColor write FPeakColor;
  end;

  TGuiDialGauge = class(TGuiScalarDisplay)
  private
    FMinValue: TGuiFloat;
    FMaxValue: TGuiFloat;
    FStartAngle: TGuiFloat;
    FEndAngle: TGuiFloat;
    FTickCount: Integer;
    FMajorTickEvery: Integer;
    FShowText: Boolean;
    FShowValue: Boolean;
    FRingWidth: TGuiFloat;
    FBands: TGuiValueBands;
    FNeedleColor: TGuiColor;
    FTickColor: TGuiColor;
    FArcColor: TGuiColor;
    FFillColor: TGuiColor;
    procedure SetRingWidth(AValue: TGuiFloat);
    procedure SetMinValue(AValue: TGuiFloat);
    procedure SetMaxValue(AValue: TGuiFloat);
    procedure SetValue(AValue: TGuiFloat);
    function ValueRatio(AValue: TGuiFloat): TGuiFloat;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    property MinValue: TGuiFloat read FMinValue write SetMinValue;
    property MaxValue: TGuiFloat read FMaxValue write SetMaxValue;
    property Value: TGuiFloat read FValue write SetValue;
    function RingPosition(const APoint: TGuiPoint; out AValue: TGuiFloat): Boolean;
    function HintAt(const APoint: TGuiPoint): String; override;
    property StartAngle: TGuiFloat read FStartAngle write FStartAngle;
    property EndAngle: TGuiFloat read FEndAngle write FEndAngle;
    property TickCount: Integer read FTickCount write FTickCount;
    property MajorTickEvery: Integer read FMajorTickEvery write FMajorTickEvery;
    property ShowText: Boolean read FShowText write FShowText;
    property ShowValue: Boolean read FShowValue write FShowValue;
    property RingWidth: TGuiFloat read FRingWidth write SetRingWidth;
    property Bands: TGuiValueBands read FBands write FBands;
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
  FLimiterColor:=GuiColor(255, 213, 78);
  FClipBorderStyle:=vcbsRounded;
  FChannelBorderWidth:=1;
  FPeakThickness:=2;
  FClipSize:=4;
  FClipGap:=3;
  FClipBorderWidth:=1;
  FClipCornerRadius:=2;
  FSegmentGapColor:=GuiColor(0, 0, 0, 148);
  FChannelEdgeColor:=GuiColor(0, 0, 0, 45);
  FLowColor:=GuiColor(69, 213, 147);
  FWarningColor:=GuiColor(244, 191, 83);
  FCriticalColor:=GuiColor(244, 99, 91);
  FPeakColor:=GuiColor(234, 237, 240);
  SetChannelCount(2);
end;

function MeterDimension(AValue: TGuiFloat): TGuiFloat;
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then
    raise EArgumentException.Create('VU meter dimensions must be finite and nonnegative');
  Result:=AValue;
end;

function MeterColor(const AOverride, AFallback: TGuiColor): TGuiColor;
begin
  if AOverride.A = 0 then Result:=AFallback else Result:=AOverride;
end;

function TGuiVUMeter.GetClipBorderStyle: TGuiVUClipBorderStyle;
begin
  if FShowClipBorder then Result:=FClipBorderStyle else Result:=vcbsNone;
end;

procedure TGuiVUMeter.SetClipBorderStyle(AValue: TGuiVUClipBorderStyle);
begin
  if NOT (AValue IN [vcbsNone, vcbsRectangle, vcbsRounded]) then
    raise EArgumentException.Create('Invalid VU clip border style');
  FShowClipBorder:=AValue <> vcbsNone;
  if FShowClipBorder then FClipBorderStyle:=AValue;
end;

function TGuiVUMeter.GetChannelWidth(AChannel: Integer): TGuiFloat;
begin
  CheckChannel(AChannel);
  Result:=FChannels[AChannel].FWidth;
end;

procedure TGuiVUMeter.SetChannelWidthOverride(AChannel: Integer; AValue: TGuiFloat);
begin
  CheckChannel(AChannel);
  FChannels[AChannel].FWidth:=MeterDimension(AValue);
end;

function TGuiVUMeter.GetChannelColors(AChannel: Integer): TGuiVUChannelColors;
begin
  CheckChannel(AChannel);
  Result:=FChannels[AChannel].FColors;
end;

procedure TGuiVUMeter.SetChannelColors(AChannel: Integer; const AValue: TGuiVUChannelColors);
begin
  CheckChannel(AChannel);
  FChannels[AChannel].FColors:=AValue;
end;

procedure TGuiVUMeter.SetChannelWidth(AValue: TGuiFloat);
begin
  FChannelWidth:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetSegmentSize(AValue: TGuiFloat);
begin
  FSegmentSize:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetChannelBorderWidth(AValue: TGuiFloat);
begin
  FChannelBorderWidth:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetPeakThickness(AValue: TGuiFloat);
begin
  FPeakThickness:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetClipSize(AValue: TGuiFloat);
begin
  FClipSize:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetClipGap(AValue: TGuiFloat);
begin
  FClipGap:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetClipBorderWidth(AValue: TGuiFloat);
begin
  FClipBorderWidth:=MeterDimension(AValue);
end;

procedure TGuiVUMeter.SetClipCornerRadius(AValue: TGuiFloat);
begin
  FClipCornerRadius:=MeterDimension(AValue);
end;

function TGuiVUMeter.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

function TGuiVUMeter.GetLimiterActive: Boolean;
begin
  Result:=FShowLimiter AND (FLimiterDecibels < FMaxDecibels);
end;

procedure TGuiVUMeter.SetShowLimiter(AValue: Boolean);
var WasActive: Boolean;
begin
  if FShowLimiter = AValue then Exit;
  WasActive:=LimiterActive;
  EndLimiterDrag;
  FShowLimiter:=AValue;
  CanFocus:=AValue;
  TabStop:=AValue;
  ShowFocus:=AValue;
  if (WasActive <> LimiterActive) AND Assigned(FOnLimiterChange) then FOnLimiterChange(Self);
end;

procedure TGuiVUMeter.SetLimiterDecibels(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise EArgumentException.Create('VU limiter threshold must be finite');
  AValue:=EnsureRange(AValue, FMinDecibels, FMaxDecibels);
  if AValue = FLimiterDecibels then Exit;
  FLimiterDecibels:=AValue;
  if Assigned(FOnLimiterChange) then FOnLimiterChange(Self);
end;

{ The scale only changes the cross axis. Use the same clip reservation for
  painting and pointer input, including before the first frame is drawn. }
function TGuiVUMeter.LevelRect(const ARect: TGuiRect; out AClipSpace: TGuiFloat): TGuiRect;
var Extent: TGuiFloat;
begin
  Result:=ARect;
  AClipSpace:=0;
  if FOrientation = goVertical then Extent:=ARect.Height else Extent:=ARect.Width;
  if NOT FShowClip OR (FClipSize <= 0) OR (FClipSize > Extent - 3 - FClipGap) then Exit;
  AClipSpace:=FClipSize + FClipGap;
  if FOrientation = goVertical then
  begin
    Result.Top:=Result.Top + AClipSpace;
    Result.Height:=Result.Height - AClipSpace;
  end else
    Result.Width:=Result.Width - AClipSpace;
end;

function TGuiVUMeter.LimiterPosition(const ARect: TGuiRect): TGuiFloat;
begin
  if FOrientation = goVertical then
    Result:=ARect.Top + (1 - Ratio(FLimiterDecibels)) * Max(0, ARect.Height - 1)
  else
    Result:=ARect.Left + Ratio(FLimiterDecibels) * Max(0, ARect.Width - 1);
end;

function TGuiVUMeter.LimiterPoint(const APoint: TGuiPoint): TGuiFloat;
begin
  if FOrientation = goVertical then Result:=APoint.Y else Result:=APoint.X;
end;

function TGuiVUMeter.HitTest(const APoint: TGuiPoint): TGuiControl;
var R: TGuiRect;
    ClipSpace, Position: TGuiFloat;
begin
  Result:=nil;
  if NOT FShowLimiter OR NOT Enabled OR NOT Visible OR NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  R:=LevelRect(GuiInflateRect(AbsoluteBounds, Padding), ClipSpace);
  if (R.Width < 2) OR (R.Height < 2) then Exit;
  Position:=LimiterPosition(R);
  if FOrientation = goVertical then
  begin
    if APoint.Y <= Position + 6 then Result:=Self;
  end
  else if APoint.X >= Position - 6 then Result:=Self;
end;

function TGuiVUMeter.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited;
  if (Cursor <> gmcAuto) OR NOT Enabled OR NOT (FLimiterDragging OR (HitTest(APoint) = Self)) then Exit;
  if FOrientation = goVertical then Result:=gmcSizeNS else Result:=gmcSizeWE;
end;

procedure TGuiVUMeter.EndLimiterDrag;
begin
  if NOT FLimiterDragging then Exit;
  FLimiterDragging:=False;
  Pressed:=False;
  if Assigned(Context) then Context.ReleaseCapture(Self);
end;

procedure TGuiVUMeter.DetachedFromContext;
begin
  FLimiterDragging:=False;
  inherited;
end;

function TGuiVUMeter.DragThreshold(const APoint: TGuiPoint): TGuiFloat;
var
  R: TGuiRect;
  ClipSpace, Extent, Delta: TGuiFloat;
  Span, Steps: Double;
begin
  R:=LevelRect(GuiInflateRect(AbsoluteBounds, Padding), ClipSpace);
  Delta:=LimiterPoint(APoint) - FLimiterOrigin;
  if FOrientation = goHorizontal then Delta:=-Delta;
  if Delta = 0 then Exit(FLimiterStart);
  if FOrientation = goVertical then
  begin
    Extent:=R.Height - 1;
    if (Delta < 0) AND (APoint.Y <= R.Top) then Exit(FMaxDecibels);
    if (Delta > 0) AND (APoint.Y >= R.Top + Extent) then Exit(FMinDecibels);
  end else
  begin
    Extent:=R.Width - 1;
    if (Delta < 0) AND (APoint.X >= R.Left + Extent) then Exit(FMaxDecibels);
    if (Delta > 0) AND (APoint.X <= R.Left) then Exit(FMinDecibels);
  end;
  Span:=FMaxDecibels;
  Span:=Span - FMinDecibels;
  Steps:=EnsureRange(Delta / Max(1, Extent), -1.0, 1.0) * Span;
  if Span >= 1 then Steps:=Sign(Steps) * Int(Abs(Steps) + 0.5);
  Result:=EnsureRange(FLimiterStart - Steps, FMinDecibels, FMaxDecibels);
end;

procedure TGuiVUMeter.HandleEvent(var AEvent: TGuiEvent);
var
  Guard: TControlGuard;
  Value: TGuiFloat;
begin
  BeginGuard(Guard);
  try
    inherited;
    if NOT Guard.Alive OR NOT FShowLimiter then Exit;
    if NOT Enabled OR NOT Visible OR (AEvent.Kind IN [gekCancel, gekBlur]) OR
      ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27)) then
    begin
      if FLimiterDragging then
      begin
        EndLimiterDrag;
        AEvent.Handled:=True;
        SetLimiterDecibels(FLimiterStart);
      end;
      Exit;
    end;
    case AEvent.Kind of
      gekMouseDown:
      begin
        if (AEvent.Button <> gmbLeft) OR (HitTest(AEvent.Position) <> Self) then Exit;
        AEvent.Handled:=True;
        FLimiterStart:=FLimiterDecibels;
        FLimiterOrigin:=LimiterPoint(AEvent.Position);
        FLimiterDragging:=True;
      end;
      gekMouseMove, gekMouseUp:
      begin
        if NOT FLimiterDragging OR ((AEvent.Kind = gekMouseUp) AND (AEvent.Button <> gmbLeft)) then Exit;
        AEvent.Handled:=True;
        if AEvent.Kind = gekMouseUp then EndLimiterDrag;
        SetLimiterDecibels(DragThreshold(AEvent.Position));
      end;
      gekKeyDown:
      begin
        if FLimiterDragging then Exit;
        case AEvent.KeyCode of
          $40000050, $40000051: Value:=FLimiterDecibels - 1;
          $4000004F, $40000052: Value:=FLimiterDecibels + 1;
          $4000004A: Value:=FMaxDecibels;
          $4000004D: Value:=FMinDecibels;
          else Exit;
        end;
        AEvent.Handled:=True;
        SetLimiterDecibels(Value);
      end;
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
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
  Limiter: TGuiFloat;
begin
  if IsNan(AMinDecibels) OR IsInfinite(AMinDecibels) OR IsNan(AMaxDecibels) OR
    IsInfinite(AMaxDecibels) OR (AMinDecibels >= AMaxDecibels) then
    raise EArgumentException.Create('VU range must be finite and increasing');
  EndLimiterDrag;
  Limiter:=FLimiterDecibels;
  if Limiter = FMaxDecibels then Limiter:=AMaxDecibels;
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
  SetLimiterDecibels(Limiter);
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
  if FOrientation <> AValue then EndLimiterDrag;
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

procedure TGuiVUMeter.PaintChannel(ACanvas: TGuiCanvas; const ARect: TGuiRect; AChannel: Integer);
var
  Rect: TGuiRect;
  Well, Rim, Ink: TGuiColor;
  Colors: TGuiVUChannelColors;
  Length, DisplayEnd, WarnAt, CriticalAt, PeakAt, PeakSize, Slot, Gap, Start, Stop: TGuiFloat;
  Count, I: Integer;
  function AxisRect(AStart, AStop: TGuiFloat): TGuiRect;
  begin
    if FOrientation = goVertical then
      Result:=GuiRect(Rect.Left, Rect.Top + Length - AStop, Rect.Width, AStop - AStart)
    else Result:=GuiRect(Rect.Left + AStart, Rect.Top, AStop - AStart, Rect.Height);
  end;
  procedure PaintBand(AStart, AStop: TGuiFloat; const AColor: TGuiColor; AShadeLow: Boolean = False);
  var
    LitEnd, Left, Right, Step: TGuiFloat;
    Color, QuietColor: TGuiColor;
    J, Steps: Integer;
  begin
    if AStop <= AStart then Exit;
    Color:=AColor;
    if NOT Enabled then Color:=Style.DisabledTextColor;
    ACanvas.FillRect(AxisRect(AStart, AStop), MeterColor(FUnlitColor, GuiMixColor(Well, Color, 0.11)));
    LitEnd:=Min(DisplayEnd, AStop);
    if LitEnd <= AStart then Exit;
    if NOT (AShadeLow AND Enabled) then
    begin
      ACanvas.FillRect(AxisRect(AStart, LitEnd), Color);
      Exit;
    end;
    QuietColor:=MeterColor(FLowStartColor, GuiMixColor(Color, GuiColor(0, 0, 0, Color.A), 0.32));
    Steps:=Max(1, Trunc(Min(48, AStop - AStart)));
    Step:=(AStop - AStart) / Steps;
    Left:=AStart;
    for J:=1 to Steps do
    begin
      Right:=Min(LitEnd, AStart + Floor(J * Step + 0.5));
      if J = Steps then Right:=LitEnd;
      if Right > Left then
        ACanvas.FillRect(AxisRect(Left, Right), GuiMixColor(QuietColor, Color, J / Steps));
      if Right >= LitEnd then Break;
      Left:=Right;
    end;
  end;
begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) then Exit;
  Colors:=FChannels[AChannel].FColors;
  Well:=MeterColor(FTrackColor, GuiMixColor(Style.PressedBackgroundColor, GuiColor(0, 0, 0), 0.48));
  Rim:=MeterColor(FChannelBorderColor, GuiMixColor(Well, Style.BorderColor, 0.35));
  ACanvas.FillRect(ARect, Rim);
  Rect:=GuiInflateRect(ARect, GuiBox(Min(FChannelBorderWidth, Max(0, (Min(ARect.Width, ARect.Height) - 1) / 2))));
  if ARect.Width <= 2 then
  begin
    Rect.Left:=ARect.Left;
    Rect.Width:=ARect.Width;
  end;
  if ARect.Height <= 2 then
  begin
    Rect.Top:=ARect.Top;
    Rect.Height:=ARect.Height;
  end;
  if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
  Length:=Rect.Height;
  if FOrientation = goHorizontal then Length:=Rect.Width;
  DisplayEnd:=Min(Length, Floor(Ratio(FChannels[AChannel].FDisplayed) * Length + 0.5));
  WarnAt:=Min(Length, Floor(Ratio(FWarningDecibels) * Length + 0.5));
  CriticalAt:=Min(Length, Floor(Ratio(FCriticalDecibels) * Length + 0.5));
  PaintBand(0, WarnAt, MeterColor(Colors.LowColor, FLowColor), True);
  PaintBand(WarnAt, CriticalAt, MeterColor(Colors.WarningColor, FWarningColor));
  PaintBand(CriticalAt, Length, MeterColor(Colors.CriticalColor, FCriticalColor));

  { Darken the far edge of the glass, leaving the center in the configured zone color. }
  if Enabled then
  begin
    if (FOrientation = goVertical) AND (Rect.Width >= 6) then
      ACanvas.FillRect(GuiRect(Rect.Left + Rect.Width - 1, Rect.Top, 1, Rect.Height), FChannelEdgeColor)
    else if (FOrientation = goHorizontal) AND (Rect.Height >= 6) then
      ACanvas.FillRect(GuiRect(Rect.Left, Rect.Top + Rect.Height - 1, Rect.Width, 1), FChannelEdgeColor);
  end;

  Count:=FSegmentCount;
  if (Count > 0) AND (FSegmentSize > 0) then
    Count:=Max(1, Trunc(Min(4097.0, Length / Max(1, FSegmentSize))));
  if (Count > 1) AND (Count <= Min(4096, Length)) AND (FSegmentGap > 0) then
  begin
    Slot:=Length / Count;
    Gap:=Min(FSegmentGap, Slot / 2);
    for I:=1 to Count - 1 do
    begin
      Stop:=Floor(I * Slot);
      Start:=Max(Floor((I - 1) * Slot) + 1, Stop - Gap);
      if Stop > Start then ACanvas.FillRect(AxisRect(Start, Stop), FSegmentGapColor);
    end;
  end;

  if FShowPeak AND (FPeakThickness > 0) AND (FChannels[AChannel].FPeak > FMinDecibels) then
  begin
    PeakSize:=Min(Length, FPeakThickness);
    PeakAt:=Floor(Ratio(FChannels[AChannel].FPeak) * (Length - PeakSize) + 0.5);
    PeakAt:=Min(PeakAt, Length - PeakSize);
    Ink:=MeterColor(Colors.PeakColor, FPeakColor);
    if NOT Enabled then Ink:=Style.DisabledTextColor
    else if PeakAt >= 1 then ACanvas.FillRect(AxisRect(PeakAt - 1, PeakAt), Well);
    ACanvas.FillRect(AxisRect(PeakAt, PeakAt + PeakSize), Ink);
  end;
end;

procedure TGuiVUMeter.PaintScale(ACanvas: TGuiCanvas; const ARect, AScale, AReadout: TGuiRect);
var
  Count, I: Integer;
  Value, Position, Length, Spacing: TGuiFloat;
  LabelRect: TGuiRect;
  TickInk, LabelInk: TGuiColor;
  Align: TGuiHorizontalTextAlign;
  Span: Double;
begin
  if NOT FShowScale OR (FTickCount = 0) OR (AScale.Width <= 0) OR (AScale.Height <= 0) then Exit;
  LabelInk:=MeterColor(FScaleColor, Style.DisabledTextColor);
  TickInk:=MeterColor(FTickColor, GuiMixColor(Style.BackgroundColor, LabelInk, 0.62));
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
      if (AReadout.Height = 0) OR (LabelRect.Top + LabelRect.Height <= AReadout.Top) OR
        (LabelRect.Top >= AReadout.Top + AReadout.Height) then
        DrawControlText(ACanvas, FormatFloat('0.#', Value), LabelRect, LabelInk, ghtaRight, gvtaCenter);
      ACanvas.FillRect(GuiRect(ARect.Left - 4, Floor(Position), 3, 1), TickInk);
      if (I > 0) AND (Length / Count >= 24) then
        ACanvas.FillRect(GuiRect(ARect.Left - 2, Floor(Position + (Length - 2) / Count / 2), 1, 1), TickInk);
    end else
    begin
      Position:=ARect.Left + 1 + Max(0, ARect.Width - 2) * (I / Count);
      LabelRect:=GuiRect(EnsureRange(Position - Spacing / 2, AScale.Left,
        Max(AScale.Left, AScale.Left + AScale.Width - Spacing)), AScale.Top + 3, Spacing, Max(0, AScale.Height - 3));
      Align:=ghtaCenter;
      if I = 0 then Align:=ghtaLeft
      else if I = Count then Align:=ghtaRight;
      if (AReadout.Width = 0) OR (LabelRect.Left + LabelRect.Width <= AReadout.Left) OR
        (LabelRect.Left >= AReadout.Left + AReadout.Width) then
        DrawControlText(ACanvas, FormatFloat('0.#', Value), LabelRect, LabelInk, Align, gvtaCenter);
      ACanvas.FillRect(GuiRect(Floor(Position), ARect.Top + ARect.Height + 1, 1, 3), TickInk);
      if (I > 0) AND (Length / Count >= 32) then
        ACanvas.FillRect(GuiRect(Floor(Position - (Length - 2) / Count / 2), ARect.Top + ARect.Height + 1, 1, 1), TickInk);
    end;
  end;
end;

procedure TGuiVUMeter.PaintClip(ACanvas: TGuiCanvas; const ALamp: TGuiRect; AChannel: Integer);
var
  Active, Fill, Outline: TGuiColor;
  Radius, Width: TGuiFloat;
begin
  Active:=MeterColor(FChannels[AChannel].FColors.CriticalColor, FCriticalColor);
  Active:=MeterColor(FChannels[AChannel].FColors.ClipColor, MeterColor(FClipColor, Active));
  if NOT Enabled then Fill:=GuiMixColor(Style.BackgroundColor, Style.DisabledTextColor, 0.2)
  else if FChannels[AChannel].FClipped then Fill:=Active
  else Fill:=MeterColor(FClipOffColor, GuiMixColor(Style.PressedBackgroundColor, Active, 0.12));
  Radius:=FClipCornerRadius;
  if ClipBorderStyle = vcbsRectangle then Radius:=0;
  ACanvas.FillRoundedRect(ALamp, Radius, Fill);
  if NOT FShowClipBorder then Exit;
  Width:=Min(FClipBorderWidth, Floor(Min(ALamp.Width, ALamp.Height) / 2 - 0.5));
  if Width <= 0 then Exit;
  Outline:=MeterColor(FClipBorderColor, GuiMixColor(Fill, Style.DisabledTextColor, 0.45));
  ACanvas.DrawRoundedBorder(ALamp, Radius, Width, Outline);
end;

{ Return the space reserved for the limit on the dB scale. }
function TGuiVUMeter.PaintLimiter(ACanvas: TGuiCanvas; const ARect, AScale: TGuiRect; AClipSpace: TGuiFloat): TGuiRect;
var
  Shade, Badge: TGuiRect;
  Ink, Back, Tint: TGuiColor;
  P, H, W, Gap, Mid, TextHeight: TGuiFloat;
  Value, Title: String;
  Hot, Vertical, Stacked: Boolean;
begin
  Result:=Default(TGuiRect);
  if NOT FShowLimiter OR (ARect.Width < 2) OR (ARect.Height < 2) then Exit;
  Vertical:=FOrientation = goVertical;
  Hot:=Enabled AND (Hovered OR FLimiterDragging OR (Focused AND FocusVisible));
  Ink:=FLimiterColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  if Vertical then Mid:=ARect.Left + ARect.Width / 2
  else Mid:=ARect.Top + ARect.Height / 2;

  { When bypassed, hint at the drag target only in empty space outside the bars. }
  if NOT LimiterActive then
  begin
    if NOT Hot then Exit;
    if AClipSpace > 0 then Gap:=FClipGap
    else if Vertical then Gap:=Padding.Top
    else Gap:=Padding.Right;
    if Gap < 2 then Exit;
    if Vertical then
    begin
      W:=Min(14, ARect.Width);
      ACanvas.FillRect(GuiRect(Floor(Mid - W / 2), Floor(ARect.Top - Gap / 2), W, 1), Ink);
    end else
    begin
      H:=Min(14, ARect.Height);
      ACanvas.FillRect(GuiRect(Ceil(ARect.Left + ARect.Width + Gap / 2) - 1, Floor(Mid - H / 2), 1, H), Ink);
    end;
    Exit;
  end;

  P:=Floor(LimiterPosition(ARect) + 0.5);
  Back:=GuiColor(12, 14, 17);
  Tint:=GuiMixColor(Back, Ink, 0.19);
  Tint.A:=218;
  Shade:=ARect;
  if Vertical then Shade.Height:=Max(0, P - ARect.Top)
  else
  begin
    Shade.Left:=P + 1;
    Shade.Width:=Max(0, ARect.Left + ARect.Width - Shade.Left);
  end;
  if (Shade.Width > 0) AND (Shade.Height > 0) then ACanvas.FillRect(Shade, Tint);
  if Vertical then
  begin
    W:=Min(14, ARect.Width);
    if Hot AND (P > ARect.Top) then ACanvas.FillRect(GuiRect(Floor(Mid - W / 2), P - 1, W, 1), Ink);
    ACanvas.FillRect(GuiRect(ARect.Left, P, ARect.Width, 1), Ink);
  end else
  begin
    H:=Min(14, ARect.Height);
    if Hot AND (P + 1 < ARect.Left + ARect.Width) then ACanvas.FillRect(GuiRect(P + 1, Floor(Mid - H / 2), 1, H), Ink);
    ACanvas.FillRect(GuiRect(P, ARect.Top, 1, ARect.Height), Ink);
  end;

  Value:=FormatFloat('0.#', FLimiterDecibels);
  Title:='LIM ' + Value;
  if NOT Vertical then Title:=Title + ' dB';
  TextHeight:=Max(10, Ceil(ACanvas.MeasureText(Value).Height));
  W:=Ceil(ACanvas.MeasureText(Title).Width) + 10;
  H:=TextHeight + 4;
  Stacked:=Vertical AND (W > Shade.Width) AND (Shade.Height >= 2 * TextHeight + 8);
  if Stacked then
  begin
    W:=Ceil(Max(ACanvas.MeasureText(Value).Width, ACanvas.MeasureText('LIM').Width)) + 4;
    H:=2 * TextHeight + 4;
  end
  else if (W > Shade.Width) OR (NOT Vertical AND (W + 4 > Shade.Width)) then
  begin
    Title:=Value;
    W:=Ceil(ACanvas.MeasureText(Value).Width) + 4;
  end;
  if Vertical then Badge:=GuiRect(Floor(Mid - W / 2), P - H - 2, W, H)
  else Badge:=GuiRect(P + 4, Floor(Mid - H / 2), W, H);
  if (Badge.Left >= Shade.Left) AND (Badge.Top >= Shade.Top) AND
    (Badge.Left + W <= Shade.Left + Shade.Width) AND (Badge.Top + H <= Shade.Top + Shade.Height) then
  begin
    ACanvas.FillRoundedRect(Badge, 2, GuiMixColor(Back, Ink, 0.06));
    if Stacked then
    begin
      Badge.Top:=Badge.Top + 2;
      Badge.Height:=TextHeight;
      DrawControlText(ACanvas, 'LIM', Badge, Ink, ghtaCenter, gvtaCenter);
      Badge.Top:=Badge.Top + TextHeight;
      DrawControlText(ACanvas, Value, Badge, Ink, ghtaCenter, gvtaCenter);
    end else
      DrawControlText(ACanvas, Title, Badge, Ink, ghtaCenter, gvtaCenter);
    Exit;
  end;

  { A shallow cap cannot fit the badge. Use the scale instead of covering live bars. }
  H:=TextHeight + 2;
  if (AScale.Width > 0) AND (AScale.Height > 0) then
  begin
    { Keep bright line colors readable as text on a light scale. }
    if Enabled AND (Style.BackgroundColor.R + 2 * Style.BackgroundColor.G + Style.BackgroundColor.B > 720) AND
      (Ink.R + 2 * Ink.G + Ink.B > 620) then Ink:=GuiMixColor(Ink, GuiColor(0, 0, 0, Ink.A), 0.52);
    if Vertical then
    begin
      W:=AScale.Width - 5;
      if (H > AScale.Height) OR (ACanvas.MeasureText(Value).Width > W) then Exit;
      Result:=GuiRect(AScale.Left, EnsureRange(Floor(P - H / 2), AScale.Top, AScale.Top + AScale.Height - H), W, H);
      DrawControlText(ACanvas, Value, Result, Ink, ghtaRight, gvtaCenter);
    end else
    begin
      Title:='LIM ' + Value + ' dB';
      W:=Ceil(ACanvas.MeasureText(Title).Width) + 6;
      if W > AScale.Width then
      begin
        Title:=Value;
        W:=Ceil(ACanvas.MeasureText(Title).Width);
      end;
      if W > AScale.Width then Exit;
      Result:=GuiRect(EnsureRange(Floor(P - W / 2), AScale.Left, AScale.Left + AScale.Width - W), AScale.Top + 3, W, AScale.Height - 3);
      DrawControlText(ACanvas, Title, Result, Ink, ghtaCenter, gvtaCenter);
    end;
  end;
end;

procedure TGuiVUMeter.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect, Scale, Channel, Lamp, Bars, Readout: TGuiRect;
  ScaleSize, Breadth, ClipSpace, Gap, Start, Stop: TGuiFloat;
  Widths: array[0..31] of Double;
  Available, Requested, AutoWidth, Factor, Offset: Double;
  AutoCount: Integer;
  I: Integer;
begin
  if (Bounds.Width <= 0) OR (Bounds.Height <= 0) then Exit;
  UpdateLevels;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
    Rect:=GuiInflateRect(AbsoluteBounds, Padding);
    if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
    Scale:=GuiRect(0, 0, 0, 0);
    if FShowScale AND (FTickCount > 0) then
    begin
      if FOrientation = goVertical then
      begin
        ScaleSize:=Ceil(Max(ACanvas.MeasureText(FormatFloat('0.#', FMinDecibels)).Width,
          ACanvas.MeasureText(FormatFloat('0.#', FMaxDecibels)).Width)) + 10;
        if Rect.Width >= ScaleSize + ChannelCount * 4 then
        begin
          Scale:=GuiRect(Rect.Left, Rect.Top, ScaleSize, Rect.Height);
          Rect.Left:=Rect.Left + ScaleSize;
          Rect.Width:=Rect.Width - ScaleSize;
        end;
      end else
      begin
        ScaleSize:=Ceil(ACanvas.MeasureText('0').Height) + 6;
        if Rect.Height >= ScaleSize + ChannelCount * 4 then
        begin
          Rect.Height:=Rect.Height - ScaleSize;
          Scale:=GuiRect(Rect.Left, Rect.Top + Rect.Height, Rect.Width, ScaleSize);
        end;
      end;
    end;
    Rect:=LevelRect(Rect, ClipSpace);
    if FOrientation = goHorizontal then Scale.Width:=Min(Scale.Width, Rect.Width);
    if FOrientation = goVertical then Breadth:=Rect.Width else Breadth:=Rect.Height;
    Gap:=Min(FChannelGap, Breadth / ChannelCount / 2);
    Available:=Breadth - Gap * (ChannelCount - 1);
    Requested:=0;
    AutoCount:=0;
    for I:=0 to High(FChannels) do
    begin
      Widths[I]:=FChannels[I].FWidth;
      if Widths[I] = 0 then Widths[I]:=FChannelWidth;
      if Widths[I] = 0 then Inc(AutoCount) else Requested:=Requested + Widths[I];
    end;
    AutoWidth:=0;
    if AutoCount > 0 then
      AutoWidth:=Max(Min(1, Available / ChannelCount), (Available - Requested) / AutoCount);
    Factor:=1;
    if Requested > 0 then Factor:=Min(1, (Available - AutoCount * AutoWidth) / Requested);
    Offset:=Max(0, (Available - AutoCount * AutoWidth - Requested * Factor) / 2);
    Bars:=Rect;
    for I:=0 to High(FChannels) do
    begin
      Start:=Floor(Offset + 0.5);
      if Widths[I] = 0 then Offset:=Offset + AutoWidth
      else Offset:=Offset + Widths[I] * Factor;
      Stop:=Floor(Offset + 0.5);
      Offset:=Offset + Gap;
      if FOrientation = goVertical then
        Channel:=GuiRect(Rect.Left + Start, Rect.Top, Max(0, Min(Rect.Width, Stop) - Start), Rect.Height)
      else Channel:=GuiRect(Rect.Left, Rect.Top + Start, Rect.Width, Max(0, Min(Rect.Height, Stop) - Start));
      if I = 0 then Bars:=Channel;
      if I = High(FChannels) then
      begin
        Bars.Width:=Channel.Left + Channel.Width - Bars.Left;
        Bars.Height:=Channel.Top + Channel.Height - Bars.Top;
      end;
      if (Channel.Width <= 0) OR (Channel.Height <= 0) then Continue;
      PaintChannel(ACanvas, Channel, I);
      if ClipSpace > 0 then
      begin
        if FOrientation = goVertical then Lamp:=GuiRect(Channel.Left, Rect.Top - ClipSpace, Channel.Width, FClipSize)
        else Lamp:=GuiRect(Rect.Left + Rect.Width + FClipGap, Channel.Top, FClipSize, Channel.Height);
        PaintClip(ACanvas, Lamp, I);
      end;
    end;
    Readout:=PaintLimiter(ACanvas, Bars, Scale, ClipSpace);
    PaintScale(ACanvas, Rect, Scale, Readout);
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

procedure TGuiDialGauge.SetRingWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then raise ERangeError.Create('Invalid ring width');
  FRingWidth:=AValue;
end;

procedure TGuiDialGauge.SetMinValue(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise ERangeError.Create('Invalid dial minimum');
  FMinValue:=AValue;
  if FMaxValue < FMinValue then
    FMaxValue:=FMinValue;
  if (FValue < FMinValue) OR (FValue > FMaxValue) then
  begin
    FValue:=EnsureRange(FValue, FMinValue, FMaxValue);
    FinishTransition;
  end;
end;

procedure TGuiDialGauge.SetMaxValue(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise ERangeError.Create('Invalid dial maximum');
  FMaxValue:=AValue;
  if FMinValue > FMaxValue then
    FMinValue:=FMaxValue;
  if (FValue < FMinValue) OR (FValue > FMaxValue) then
  begin
    FValue:=EnsureRange(FValue, FMinValue, FMaxValue);
    FinishTransition;
  end;
end;

procedure TGuiDialGauge.SetValue(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise ERangeError.Create('Invalid dial value');
  if AValue < FMinValue then
    AValue:=FMinValue;
  if AValue > FMaxValue then
    AValue:=FMaxValue;
  ChangeValue(AValue);
end;

function TGuiDialGauge.RingPosition(const APoint: TGuiPoint; out AValue: TGuiFloat): Boolean;
var R: TGuiRect;
    X, Y, Radius, Outer, Distance, Angle, Sweep: TGuiFloat;
begin
  Result:=False;
  R:=GuiInflateRect(AbsoluteBounds, Padding);
  Radius:=Min(R.Width, R.Height) / 2;
  if (FRingWidth <= 0) OR (Radius <= 1) OR (FStartAngle = FEndAngle) then Exit;
  X:=APoint.X - R.Left - R.Width / 2;
  Y:=R.Top + R.Height / 2 - APoint.Y;
  Distance:=Hypot(X, Y);
  if FTickCount > 1 then Outer:=Radius * 56 / 66 else Outer:=Radius - 1;
  if (Distance > Radius) OR (Distance < Outer - FRingWidth - 2) then Exit;
  Sweep:=FEndAngle - FStartAngle;
  Angle:=RadToDeg(ArcTan2(Y, X)) - FStartAngle;
  if Sweep < 0 then Angle:=-Angle;
  Angle:=Angle - Floor(Angle / 360) * 360;
  if Angle > Abs(Sweep) then Exit;
  AValue:=GuiInterpolate(FMinValue, FMaxValue, Angle / Abs(Sweep));
  Result:=True;
end;

function TGuiDialGauge.HintAt(const APoint: TGuiPoint): String;
var V: TGuiFloat;
begin
  Result:=inherited;
  if ShowDataHints AND Enabled AND RingPosition(APoint, V) then
    Result:=Result + #10 + 'Scale  ' + FormatReading(V);
end;

function TGuiDialGauge.ValueRatio(AValue: TGuiFloat): TGuiFloat;
begin
  Result:=0;
  if FMaxValue > FMinValue then
    Result:=(AValue - FMinValue) / (FMaxValue - FMinValue);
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
  Current: TGuiFloat;
  procedure PaintRing;
  var Stroke: TGuiStrokeLayer;
      UnitSize, Width, First, Last, A, B, Inner, Outer: TGuiFloat;
      J: Integer;
    function Polar(Distance: TGuiFloat): TGuiPoint;
    begin
      Result:=GuiPoint(Center.X + Cos(Angle) * Distance, Center.Y - Sin(Angle) * Distance);
    end;
  begin
    if Radius <= 1 then Exit;
    Stroke.Init(ACanvas, Rect);
    UnitSize:=Radius / 66;
    if FTickCount > 1 then
    begin
      // Reserve an outer scale, keeping the major and minor marks clear of the track.
      for J:=0 to FTickCount - 1 do
      begin
        Angle:=DegToRad(FStartAngle + (FEndAngle - FStartAngle) * J / (FTickCount - 1));
        Inner:=59;
        Outer:=61;
        if (FMajorTickEvery > 0) AND (J MOD FMajorTickEvery = 0) then
        begin
          Inner:=58;
          Outer:=63;
        end;
        Stroke.Line(Polar(Inner * UnitSize), Polar(Outer * UnitSize), UnitSize, FTickColor);
      end;
      Radius:=56 * UnitSize;
    end else
      Radius:=Radius - 1;
    Width:=Min(FRingWidth, Radius);
    Radius:=Radius - Width / 2;
    Stroke.Arc(Center, Radius, FStartAngle, FEndAngle, Width, FArcColor);
    First:=FMinValue;
    A:=FStartAngle;
    while First < Current do
    begin
      Last:=FBands.NextBoundary(First, Current);
      B:=FStartAngle + (FEndAngle - FStartAngle) * ((Last - FMinValue) / (FMaxValue - FMinValue));
      Stroke.Arc(Center, Radius, A, B, Width, FBands.ColorAt(First * 0.5 + Last * 0.5, FFillColor));
      First:=Last;
      A:=B;
    end;
    Stroke.Paint;
  end;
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
  Current:=EnsureRange(DisplayValue, FMinValue, FMaxValue);
  Ratio:=ValueRatio(Current);
  if FRingWidth > 0 then PaintRing
  else
  begin
    Radius:=Max(4, Radius - 4);
    GuiDrawDialArc(ACanvas, Center, Radius, FStartAngle, FEndAngle, 1, FArcColor, 2);
    GuiDrawDialArc(ACanvas, Center, Radius, FStartAngle, FEndAngle, Ratio, FFillColor, 4);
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
  end;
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
    TextValue:=FormatFloat('0', Current) + ValueSuffix;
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
