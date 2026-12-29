program Wallboard;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls, PasSDL3.GUI.Context, PasSDL3.GUI.Theme, PasSDL3.GUI.Fonts,
  PasSDL3.GUI.Fonts.SDLTTF, PasSDL3.GUI.Host.SDL3, Wallboard.Data;

const
  OVERVIEW = 1;
  SYSTEMS = 2;
  STREAM = 3;
  ROTATE = 4;
  FULLSCREEN = 5;
  CLOSE_DETAIL = 6;
  MOTION = 7;
  DATA_HINTS = 8;
  TRANSITION_MS = 480;
  INTERVALS: array[0..4] of Integer = (1, 2, 3, 5, 10);
  FILL_NAMES: array[0..3] of String = ('Off', 'Soft', 'Normal', 'Strong');
  FILL_PERCENT: array[0..3] of Integer = (0, 50, 100, 175);
  OPEN_HOST = 10;
  INK = $E8EBED;
  MUTED = $AEB4B9;
  EDGE = $383B3E;
  TRACK = $32363A;
  AMBER = $EDB75D;
  {$IFDEF FPC}
  SEPARATOR = ' '#$C2#$B7' ';
  {$ELSE}
  SEPARATOR = ' '#$B7' ';
  {$ENDIF}
  RED = $EF7974;
  GREEN = $58E69A;

type
  TWidget = class of TGuiControl;
  TReading = class(TGuiScalarDisplay)
  private
    FPattern: String;
    FSignal: TSignal;
    property Value: TGuiFloat read FValue write ChangeValue;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TDialNumber = class(TGuiControl)
  private
    FGauge: TGuiDialGauge;
    FUnitFont: String;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TToolButton = class(TGuiButton)
  private
    FPlot: TGuiPlot;
    FCPU, FRAM: TGuiDialGauge;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function HintAt(const APoint: TGuiPoint): String; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

  TMark = class(TGuiControl)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  THostSymbolKind = (hsServer, hsVM, hsChip, hsDesktop, hsTemperature, hsWarning, hsStale);
  THostSymbol = class(TGuiControl)
  private
    FSymbol: THostSymbolKind;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TMissingHistory = class(TGuiControl)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TWallboard = class
  private
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FHost: TGuiSDL3Host;
    FFonts: TGuiSDLTTFFontCollection;
    FTheme: TGuiTheme;
    FRoot: TGuiControl;
    FClock: TGuiLabel;
    FRotate: TGuiButton;
    FIntervalBox, FFillBox: TGuiComboBox;
    FIntervalIndex, FFillIndex: Integer;
    FRefresh: Boolean;
    FWidth, FHeight, FIndex, FStep, FSelected, FPage: Integer;
    FLastSample, FNextRefresh, FTestTick, FDeadline, FRemaining, FOpened: UInt64;
    FLastSeen: TDateTime;
    FPaused, FStream, FRebuild, FFull, FTest, FSmooth, FHints: Boolean;
    FFontSet: String;
    procedure RegisterFonts;
    function Put(AClass: TWidget; X, Y, W, H: Integer): TGuiControl;
    function Panel(X, Y, W, H: Integer): TGuiPanel;
    procedure Rule(X, Y, W, H: Integer; AColor: Cardinal = EDGE);
    function Measure(const Value, Face: String): TGuiFloat;
    function TextSpan(const Value, Face: String): Integer;
    function TextAt(const S, AFont: String; X, Y, W, H: Integer; AColor: Cardinal = INK;
      Align: TGuiHorizontalTextAlign = ghtaLeft): TGuiLabel;
    procedure Reading(AValue: TGuiFloat; Kind: TSignal; const Pattern, Face: String;
      X, Y, W, H: Integer; Align: TGuiHorizontalTextAlign = ghtaRight);
    function Button(const S: String; ATag, X, Y, W, H: Integer; AFlat: Boolean = False): TGuiButton;
    function Chart(AKind: TSignal; AIndex, X, Y, W, H, AMax: Integer; ATiny: Boolean = False): TGuiPlot;
    procedure Trace(P: TGuiPlot; AKind: TSignal; AIndex, ASeries: Integer; ATiny: Boolean = False);
    procedure Meters(AIndex, X, Y, W, H: Integer; ALoad: TGuiFloat);
    procedure Axis(X, Y, W: Integer; const S: String);
    function Ticks: UInt64;
    function RefreshSeconds: Integer;
    function BufferedSamples(P: TGuiPlot): Integer;
    function HistorySpan: String;
    procedure SettingChanged(Sender: TGuiControl);
    procedure Header;
    procedure Network;
    procedure Broadcast;
    procedure Processor(Y, H: Integer);
    procedure Probes(Y, H: Integer);
    procedure Workstation(Y, H: Integer);
    procedure Availability(Y, H: Integer);
    procedure PowerRail;
    procedure Fleet;
    procedure Detail;
    procedure Click(Sender: TGuiControl);
    procedure Action(ATag: Integer);
    procedure Update;
    procedure Render;
    procedure SelfTest;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run;
  end;

function Tone(AKind: TSignal; AValue: TGuiFloat): TGuiColor;
begin
  Result:=Bands(AKind).ColorAt(AValue, RGB(INK));
end;

function Percent(AValue: TGuiFloat): String;
begin
  Result:=IntToStr(Round(AValue)) + '%';
end;

procedure TReading.PaintSelf(ACanvas: TGuiCanvas);
var V: TGuiFloat;
begin
  V:=DisplayValue;
  DrawControlText(ACanvas, FormatFloat(FPattern, V), AbsoluteBounds, Tone(FSignal, V), TextHorizontalAlign, gvtaCenter);
end;

procedure TDialNumber.PaintSelf(ACanvas: TGuiCanvas);
var S: String;
    W, L, Scale: TGuiFloat;
    B: TGuiRect;
begin
  B:=AbsoluteBounds;
  Scale:=B.Height / 48;
  S:=IntToStr(Round(FGauge.DisplayValue));
  W:=ACanvas.MeasureText(S).Width;
  ACanvas.FontName:=FUnitFont;
  L:=B.Left + (B.Width - W - ACanvas.MeasureText('%').Width) / 2;
  ACanvas.DrawText('%', GuiRect(L + W, B.Top + 18 * Scale, 25 * Scale, 24 * Scale), RGB(INK));
  ACanvas.FontName:=FontName;
  ACanvas.DrawText(S, GuiRect(L, B.Top, W + 2, B.Height), RGB(INK));
end;

// The transparent button owns the click. Forward inspection to the instruments underneath.
function TToolButton.HintAt(const APoint: TGuiPoint): String;
var V: TGuiFloat;
begin
  Result:=inherited;
  if NOT Assigned(FPlot) OR NOT FPlot.ShowDataHints then Exit;
  if GuiRectContains(FPlot.AbsoluteBounds, APoint) then
    Result:=FPlot.HintAt(APoint)
  else if FRAM.RingPosition(APoint, V) then
    Result:=FRAM.HintAt(APoint)
  else if GuiRectContains(FCPU.AbsoluteBounds, APoint) then
    Result:=FCPU.HintAt(APoint);
end;

procedure TToolButton.HandleEvent(var AEvent: TGuiEvent);
var E: TGuiEvent;
begin
  if Assigned(FPlot) AND (AEvent.Kind IN [gekMouseMove, gekMouseLeave, gekCancel]) then
  begin
    E:=AEvent;
    FPlot.HandleEvent(E);
  end;
  inherited;
end;

procedure TToolButton.PaintSelf(ACanvas: TGuiCanvas);
var B: TGuiRect;
    X, Y, Size: TGuiFloat;
    I, J: Integer;
    C: TGuiColor;
    Stroke: TGuiStrokeLayer;
  procedure Line(AX, AY, BX, BY: TGuiFloat);
  begin
    Stroke.Line(GuiPoint(X + AX * Size, Y + AY * Size), GuiPoint(X + BX * Size, Y + BY * Size), 1, C);
  end;
begin
  inherited;
  B:=AbsoluteBounds;
  if (Tag <> FULLSCREEN) AND (Tag <> STREAM) AND ((Tag <> OPEN_HOST + 3) OR (Caption = '')) then Exit;
  Stroke.Init(ACanvas, B);
  Size:=Min(7, B.Height / 4);
  X:=B.Left + Size * 2.2;
  Y:=B.Top + B.Height / 2;
  C:=TextColor;
  case Tag of
    FULLSCREEN:
    begin
      X:=B.Left + B.Width / 2;
      for I:=-1 to 1 do
        for J:=-1 to 1 do
          if I * J <> 0 then
          begin
            Line(I, J, I * 0.3, J);
            Line(I, J, I, J * 0.3);
          end;
    end;
    STREAM: ACanvas.FillRoundedRect(GuiRect(X - Size / 2, Y - Size / 2, Size, Size), Size / 2, RGB(MUTED));
    OPEN_HOST + 3:
      if Caption <> '' then
      begin
        Line(-0.9, 0.75, 0, -0.85);
        Line(0, -0.85, 0.9, 0.75);
        Line(-0.9, 0.75, 0.9, 0.75);
      end;
  end;
  Stroke.Paint;
end;

procedure TMark.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
  function At(X, Y: Integer): TGuiPoint;
  begin
    Result:=GuiPoint(R.Left + R.Width * X / 1254, R.Top + R.Height * Y / 767);
  end;
begin
  R:=AbsoluteBounds;
  ACanvas.FillConvexPolygon([At(0, 0), At(291, 0), At(820, 593), At(697, 767)], RGB($7900FF));
  ACanvas.FillConvexPolygon([At(32, 767), At(729, 0), At(866, 194), At(313, 767)], RGB($7900FF));
  ACanvas.FillConvexPolygon([At(729, 0), At(1254, 0), At(1254, 194), At(866, 194)], RGB($7900FF));
  ACanvas.FillConvexPolygon([At(570, 313), At(1078, 313), At(1078, 490), At(570, 490)], RGB($7900FF));
  ACanvas.FillConvexPolygon([At(820, 593), At(1254, 593), At(1254, 767), At(697, 767)], RGB($7900FF));
end;

procedure THostSymbol.PaintSelf(ACanvas: TGuiCanvas);
var B: TGuiRect;
    S, X, Y, W: TGuiFloat;
    C: TGuiColor;
    Stroke: TGuiStrokeLayer;
    J: Integer;
  function At(AX, AY: TGuiFloat): TGuiPoint;
  begin
    Result:=GuiPoint(X + AX * S, Y + AY * S);
  end;
  procedure Line(AX, AY, BX, BY: TGuiFloat);
  begin
    Stroke.Line(At(AX, AY), At(BX, BY), W, C);
  end;
  procedure Box(AX, AY, BX, BY: TGuiFloat);
  begin
    Line(AX, AY, BX, AY);
    Line(BX, AY, BX, BY);
    Line(BX, BY, AX, BY);
    Line(AX, BY, AX, AY);
  end;
begin
  B:=AbsoluteBounds;
  S:=Min(B.Width, B.Height) / 24;
  X:=B.Left + B.Width / 2 - 12 * S;
  Y:=B.Top + B.Height / 2 - 12 * S;
  W:=1.5 * S;
  C:=TextColor;
  Stroke.Init(ACanvas, B);
  case FSymbol of
    hsServer:
      for J:=0 to 1 do
      begin
        Box(3, 3, 21, 10);
        Line(6, 6.5, 8, 6.5);
        Line(12, 6.5, 17, 6.5);
        Y:=Y + 11 * S;
      end;
    hsVM:
    begin
      Line(3, 7, 12, 2);
      Line(12, 2, 21, 7);
      Line(21, 7, 21, 17);
      Line(21, 17, 12, 22);
      Line(12, 22, 3, 17);
      Line(3, 17, 3, 7);
      Line(3, 7, 12, 12);
      Line(12, 12, 21, 7);
      Line(12, 12, 12, 22);
    end;
    hsChip:
    begin
      Box(5, 5, 19, 19);
      Box(9, 9, 15, 15);
      for J:=0 to 1 do
      begin
        Line(8 + J * 8, 2, 8 + J * 8, 5);
        Line(8 + J * 8, 19, 8 + J * 8, 22);
        Line(2, 8 + J * 8, 5, 8 + J * 8);
        Line(19, 8 + J * 8, 22, 8 + J * 8);
      end;
    end;
    hsDesktop:
    begin
      Box(3, 4, 21, 17);
      Line(12, 17, 12, 21);
      Line(8, 21, 16, 21);
    end;
    hsTemperature:
    begin
      Stroke.Arc(At(12, 5), 3 * S, 0, 180, W, C);
      Line(9, 5, 9, 14);
      Line(15, 5, 15, 14);
      Stroke.Arc(At(12, 18), 5 * S, 127, 413, W, C);
      Line(12, 8, 12, 18);
    end;
    hsWarning, hsStale:
    begin
      Line(12, 3, 22, 21);
      Line(22, 21, 2, 21);
      Line(2, 21, 12, 3);
      if FSymbol = hsWarning then
      begin
        Line(12, 8, 12, 14);
        Line(12, 17, 12, 18);
      end;
    end;
  end;
  Stroke.Paint;
end;

procedure TMissingHistory.PaintSelf(ACanvas: TGuiCanvas);
var B: TGuiRect;
    Stroke: TGuiStrokeLayer;
    X: TGuiFloat;
    I: Integer;
begin
  B:=AbsoluteBounds;
  Stroke.Init(ACanvas, B);
  for I:=0 to 12 do
  begin
    X:=B.Left + B.Width * I / 12;
    Stroke.Line(GuiPoint(X, B.Top), GuiPoint(X, B.Top + B.Height), 1, RGB($302E2B));
  end;
  for I:=0 to 4 do
  begin
    X:=B.Top + B.Height * I / 4;
    Stroke.Line(GuiPoint(B.Left, X), GuiPoint(B.Left + B.Width, X), 1, RGB($302E2B));
  end;
  X:=B.Left - B.Height;
  while X < B.Left + B.Width do
  begin
    Stroke.Line(GuiPoint(X, B.Top + B.Height), GuiPoint(X + B.Height, B.Top), 1, RGB($4B3F30));
    X:=X + Max(6, B.Width / 30);
  end;
  Stroke.Paint;
end;

procedure TWallboard.RegisterFonts;
var I: Integer;
    Scale: Double;
    Prefix: String;
  procedure Face(const AName, AFile: String; ASize: Integer; AMono: Boolean = False);
  var Path: String;
      Spec: TGuiFontSpec;
      Fallback: Boolean;
  begin
    Path:=GetEnvironmentVariable('WINDIR') + '\Fonts\' + AFile + '.ttf';
    Fallback:=NOT FileExists(Path);
    if Fallback then
    begin
      Path:=GuiDefaultFontFile(AMono);
      if NOT AMono AND (AName <> 'dial') AND (AName <> 'unit') then ASize:=Round(ASize * 0.79);
    end;
    Spec:=GuiFontSpec(Prefix + AName, Path, Max(10, Round(ASize * Scale)));
    if Fallback AND ((AFile = 'BarlowCondensed-Bold') OR (AName = 'dial') OR (AName = 'unit') OR (AName = 'stat')) then
      Spec.Weight:=gfwBold;
    FFonts.AddFont(Spec);
  end;
begin
  FFonts.AddFont(GuiFontSpec('body', GuiDefaultFontFile, 15));
  for I:=0 to 2 do
  begin
    Scale:=1 - I * 0.14;
    Prefix:=IntToStr(I);
    Face('host', 'BarlowCondensed-Bold', 28);
    Face('role', 'segoeui', 16);
    Face('thermal', 'consolab', 22, True);
    Face('dial', 'segoeuib', 40);
    Face('unit', 'segoeuib', 19);
    Face('foot', 'consola', 16, True);
    Face('stat', 'consolab', 16, True);
    Face('brand', 'segoeuib', 17);
    Face('title', 'BarlowCondensed-Bold', 21);
    Face('head', 'BarlowCondensed-SemiBold', 20);
    Face('body', 'BarlowCondensed-Medium', 18);
    Face('small', 'BarlowCondensed-Medium', 17);
    Face('readout', 'consolab', 21, True);
    Face('tiny', 'consola', 15, True);
    Face('mono', 'consola', 17, True);
    Face('value', 'consolab', 18, True);
    Face('large', 'consolab', 27, True);
  end;
end;

constructor TWallboard.Create;
var Flags: UInt64;
begin
  inherited;
  FTest:=FindCmdLineSwitch('self-test') OR FindCmdLineSwitch('smoke-test');
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  Flags:=SDL_WINDOW_RESIZABLE;
  if FTest then Flags:=Flags OR SDL_WINDOW_HIDDEN;
  if FTest AND NOT FindCmdLineSwitch('compact') then FWindow:=SDL_CreateWindow('Xenome / PSG', 1920, 957, Flags)
  else FWindow:=SDL_CreateWindow('Xenome / PSG', 1280, 720, Flags);
  if NOT Assigned(FWindow) then raise Exception.Create(String(SDL_GetError));
  SDL_SetWindowMinimumSize(FWindow, 1152, 680);
  FRenderer:=GuiCreateSDLRenderer(FWindow, nil);
  if NOT Assigned(FRenderer) then raise Exception.Create(String(SDL_GetError));
  FHost:=TGuiSDL3Host.Create(FRenderer);
  FFonts:=TGuiSDLTTFFontCollection.Create;
  RegisterFonts;
  FHost.Canvas.Fonts:=FFonts;
  FRoot:=FHost.Context.Root;
  FTheme:=GuiWallboardTheme;
  FSmooth:=True;
  FHints:=True;
  FHost.Context.TooltipDelay:=100;
  FHost.Context.TooltipStyle:=GuiThemeStyle(FTheme, gtrCard);
  FHost.Context.UseTooltipStyle:=True;
  FRoot.BackgroundColor:=FTheme.WindowBackground;
  FRoot.BorderColor:=Default(TGuiColor);
  FSelected:=-1;
  FPage:=OVERVIEW;
  FStream:=True;
  FRebuild:=True;
  FStep:=18;
  FIntervalIndex:=3;
  FFillIndex:=2;
  FLastSeen:=Now - 6 / 1440;
  FLastSample:=Ticks;
  FNextRefresh:=FLastSample + UInt64(RefreshSeconds) * 1000;
  FDeadline:=FLastSample + 60000;
end;

destructor TWallboard.Destroy;
begin
  FHost.Free;
  FFonts.Free;
  if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
  if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  SDL_Quit;
  inherited;
end;

// Keep the controls and their focus across samples. Only a change of view replaces the tree.
function TWallboard.Put(AClass: TWidget; X, Y, W, H: Integer): TGuiControl;
var L, T: Integer;
begin
  if FIndex = FRoot.ChildCount then
  begin
    Result:=AClass.Create;
    FRoot.Add(Result);
    GuiApplyTheme(Result, FTheme);
    Result.Padding:=GuiBox(0);
  end else
  begin
    Result:=FRoot.Children[FIndex];
    if Result.ClassType <> AClass then raise Exception.Create('Unexpected change in dashboard layout');
  end;
  Inc(FIndex);
  if Result IS TGuiDataDisplay then
  begin
    // Each history slot gets a different sample when the time window advances.
    if FSmooth AND NOT (Result IS TGuiPlot) then TGuiDataDisplay(Result).TransitionMs:=TRANSITION_MS
    else TGuiDataDisplay(Result).TransitionMs:=0;
    TGuiDataDisplay(Result).ShowDataHints:=FHints;
    Result.FontName:=FFontSet + 'mono';
  end;
  L:=Round(X * FWidth / 1920);
  T:=Round(Y * FHeight / 957);
  Result.Bounds:=GuiRect(L, T, Max(1, Round((X + W) * FWidth / 1920) - L), Max(1, Round((Y + H) * FHeight / 957) - T));
end;

function TWallboard.Panel(X, Y, W, H: Integer): TGuiPanel;
begin
  Result:=TGuiPanel(Put(TGuiPanel, X, Y, W, H));
end;

procedure TWallboard.Rule(X, Y, W, H: Integer; AColor: Cardinal);
var L: TGuiLabel;
begin
  L:=TGuiLabel(Put(TGuiLabel, X, Y, W, H));
  L.BackgroundColor:=RGB(AColor);
end;

function TWallboard.Measure(const Value, Face: String): TGuiFloat;
var Saved: String;
begin
  Saved:=FHost.Canvas.FontName;
  try
    FHost.Canvas.FontName:=FFontSet + Face;
    Result:=FHost.Canvas.MeasureText(Value).Width;
  finally
    FHost.Canvas.FontName:=Saved;
  end;
end;

function TWallboard.TextSpan(const Value, Face: String): Integer;
begin
  Result:=Ceil(Measure(Value, Face) * 1920 / FWidth);
end;

function TWallboard.TextAt(const S, AFont: String; X, Y, W, H: Integer; AColor: Cardinal; Align: TGuiHorizontalTextAlign): TGuiLabel;
begin
  Result:=TGuiLabel(Put(TGuiLabel, X, Y, W, H));
  Result.Caption:=S;
  Result.FontName:=FFontSet + AFont;
  Result.TextColor:=RGB(AColor);
  Result.TextHorizontalAlign:=Align;
end;

procedure TWallboard.Reading(AValue: TGuiFloat; Kind: TSignal; const Pattern, Face: String;
  X, Y, W, H: Integer; Align: TGuiHorizontalTextAlign);
var L: TReading;
begin
  L:=TReading(Put(TReading, X, Y, W, H));
  L.Enabled:=False;
  L.Value:=AValue;
  L.FPattern:=Pattern;
  L.FSignal:=Kind;
  L.FontName:=FFontSet + Face;
  L.TextHorizontalAlign:=Align;
end;

function TWallboard.Button(const S: String; ATag, X, Y, W, H: Integer; AFlat: Boolean): TGuiButton;
var Style: TGuiStyle;
begin
  Result:=TToolButton(Put(TToolButton, X, Y, W, H));
  if NOT AFlat AND (ATag IN [STREAM, OPEN_HOST + 3]) then
    Result.Padding:=GuiBoxLTRB(Min(19, Result.Bounds.Height * 0.6), 0, 0, 0);
  Result.Caption:=S;
  Result.Tag:=ATag;
  Result.FontName:=FFontSet + 'body';
  Result.OnClick:=Click;
  Style:=GuiThemeStyle(FTheme, gtrButton);
  if AFlat then
  begin
    Style.BackgroundColor:=Default(TGuiColor);
    Style.BorderColor:=Default(TGuiColor);
    Style.HoverBackground:=GuiColorDrawable(GuiColor(200, 220, 240, 12));
    Style.PressedBackground:=GuiColorDrawable(GuiColor(200, 220, 240, 22));
    if ATag = FPage then Style.TextColor:=FTheme.Text else Style.TextColor:=FTheme.MutedText;
  end else
  if ((ATag = STREAM) AND FStream) OR ((ATag = MOTION) AND FSmooth) OR ((ATag = DATA_HINTS) AND FHints) then
  begin
    Style.BackgroundColor:=RGB($303538);
    Style.BorderColor:=RGB($626C73);
  end else
  Style.BackgroundColor:=FTheme.HeaderBackground;
  if ATag = OPEN_HOST + 3 then
  begin
    Style.TextColor:=RGB(AMBER);
    if NOT AFlat then
    begin
      Style.BackgroundColor:=RGB($292622);
      Style.BorderColor:=RGB($62513D);
    end;
  end;
  Style.Background:=GuiColorDrawable(Style.BackgroundColor);
  Result.Style:=Style;
  Result.TextColor:=Style.TextColor;
  Result.BackgroundColor:=Style.BackgroundColor;
  Result.BorderColor:=Style.BorderColor;
end;

procedure TWallboard.Trace(P: TGuiPlot; AKind: TSignal; AIndex, ASeries: Integer; ATiny: Boolean);
const Names: array[TSignal] of String = ('CPU', 'RAM', 'GPU', 'Video encode', 'RX', 'TX', 'Bitrate', 'Dropped frames',
      'Ping', 'DNS', 'HTTP', 'Power', 'Load', 'Temperature');
var Alpha: Byte;
    C: TGuiColor;
begin
  if AKind = sigRate then C:=Tone(AKind, 8) else C:=Tone(AKind, 0);
  if ASeries = P.SeriesCount then P.AddSeries(Names[AKind], C);
  if AKind = sigDrops then P.SampleIntervalSeconds:=DROP_SECONDS
  else P.SampleIntervalSeconds:=1;
  case AKind of
    sigRate, sigReceive, sigSend: P.ValueSuffix:=' Mbit/s';
    sigPing, sigDNS, sigHTTP: P.ValueSuffix:=' ms';
    sigDrops: P.ValueSuffix:=' / ' + IntToStr(DROP_SECONDS) + ' s';
    else P.ValueSuffix:='%';
  end;
  Alpha:=78;
  if ASeries = 1 then Alpha:=0;
  if AKind = sigSend then Alpha:=46;
  Alpha:=Round(Alpha * FILL_PERCENT[FFillIndex] / 100);
  if ATiny then P.SetSeriesStyle(ASeries, Alpha, ASeries = 1, 0.9)
  else P.SetSeriesStyle(ASeries, Alpha, ASeries = 1, 1.0);
  P.SetSeriesBands(ASeries, Bands(AKind));
  P.SetSamples(History(AKind, FStep, AIndex, FStream, BufferedSamples(P)), ASeries);
end;

function TWallboard.Chart(AKind: TSignal; AIndex, X, Y, W, H, AMax: Integer; ATiny: Boolean): TGuiPlot;
begin
  if AKind = sigDrops then Result:=TGuiHistogram(Put(TGuiHistogram, X, Y, W, H))
  else Result:=TGuiSparkline(Put(TGuiSparkline, X, Y, W, H));
  Result.Compact:=True;
  Result.ShowEndpoint:=False;
  Result.CanFocus:=False;
  Result.TabStop:=False;
  Result.SetRange(0, AMax);
  if NOT ATiny then
  begin
    Result.GridRows:=4;
    Result.GridColumns:=12;
    if AKind = sigDrops then
    begin
      Result.GridRows:=1;
      Result.GridColumns:=0;
    end;
  end;
  Trace(Result, AKind, AIndex, 0, ATiny);
end;

procedure TWallboard.Meters(AIndex, X, Y, W, H: Integer; ALoad: TGuiFloat);
var P: TGuiMeterBank;
    Levels: array of TGuiFloat;
    I: Integer;
    Total: Double;
begin
  P:=TGuiMeterBank(Put(TGuiMeterBank, X, Y, W, H));
  P.Caption:='CPU';
  P.TrackColor:=RGB(TRACK);
  P.Bands:=Bands(sigCPU);
  P.Segments:=26;
  P.FontName:=FFontSet + 'tiny';
  SetLength(Levels, MACHINES[AIndex].FCores);
  Total:=0;
  for I:=0 to High(Levels) do
  begin
    Levels[I]:=0.35 + Noise(FStep, AIndex * 100 + I) * 1.3;
    Total:=Total + Levels[I];
  end;
  for I:=0 to High(Levels) do Levels[I]:=Levels[I] * Length(Levels) / Total * ALoad;
  P.SetValues(Levels);
end;

procedure TWallboard.Axis(X, Y, W: Integer; const S: String);
begin
  TextAt('-' + HistorySpan, 'tiny', X, Y, 90, 20, MUTED);
  TextAt(S, 'tiny', X + 90, Y, W - 180, 20, MUTED, ghtaCenter);
  TextAt('Now', 'tiny', X + W - 80, Y, 80, 20, MUTED, ghtaRight);
end;

function TWallboard.Ticks: UInt64;
begin
  if FTest then Result:=FTestTick else Result:=SDL_GetTicks;
end;

function TWallboard.RefreshSeconds: Integer;
begin
  Result:=INTERVALS[FIntervalIndex];
end;

function TWallboard.BufferedSamples(P: TGuiPlot): Integer;
var Interval, Span: UInt64;
begin
  if NOT FSmooth then Exit(0);
  // Generate through the next poll, including the bucket that straddles its deadline.
  Interval:=UInt64(P.SampleIntervalSeconds) * 1000;
  Span:=FNextRefresh - FLastSample + (Cardinal(FStep) MOD P.SampleIntervalSeconds) * 1000;
  Result:=(Span + Interval - 1) DIV Interval;
end;

function TWallboard.HistorySpan: String;
begin
  Result:=IntToStr(HISTORY_SECONDS DIV 60) + ' min';
end;

procedure TWallboard.SettingChanged(Sender: TGuiControl);
var Index: Integer;
begin
  Index:=TGuiComboBox(Sender).SelectedIndex;
  if Index < 0 then Exit;
  if Sender = FIntervalBox then
  begin
    FIntervalIndex:=Index;
    // Reschedule polling without moving any recorded sample.
    FNextRefresh:=Ticks + UInt64(RefreshSeconds) * 1000;
  end else
    FFillIndex:=Index;
  FRefresh:=True;
end;

procedure TWallboard.Header;
var S: String;
    I: Integer;
  function Selector(X, W: Integer): TGuiComboBox;
  begin
    Result:=TGuiComboBox(Put(TGuiComboBox, X, 5, W, 33));
    Result.Padding:=GuiBoxLTRB(8, 0, 26, 0);
    Result.FontName:=FFontSet + 'body';
    Result.ItemHeight:=Result.Bounds.Height;
    Result.Enabled:=FSelected < 0;
  end;
begin
  Rule(0, 0, 1920, 44, $17191B);
  Rule(0, 43, 1920, 1);
  Put(TMark, 22, 10, 38, 23);
  TextAt('XENOME', 'brand', 64, 2, 84, 38);
  Rule(151, 14, 1, 15);
  TextAt('DEMO', 'tiny', 163, 2, 60, 38, MUTED);
  Button('System overview', OVERVIEW, 221, 1, 126, 38, True);
  Button('Systems', SYSTEMS, 353, 1, 77, 38, True);
  if FPage = OVERVIEW then Rule(226, 40, 116, 2, MUTED) else Rule(358, 40, 67, 2, MUTED);
  TextAt('Update interval', 'body', 559, 1, 142, 40, MUTED, ghtaRight);
  FIntervalBox:=Selector(712, 102);
  if FIntervalBox.Items.Count = 0 then
  begin
    for I:=Low(INTERVALS) to High(INTERVALS) do FIntervalBox.AddItem(IntToStr(INTERVALS[I]) + ' s');
    FIntervalBox.SelectedIndex:=FIntervalIndex;
    FIntervalBox.OnSelect:=SettingChanged;
  end;
  TextAt('Area fill', 'body', 824, 1, 86, 40, MUTED, ghtaRight);
  FFillBox:=Selector(921, 125);
  if FFillBox.Items.Count = 0 then
  begin
    for I:=Low(FILL_NAMES) to High(FILL_NAMES) do FFillBox.AddItem(FILL_NAMES[I]);
    FFillBox.SelectedIndex:=FFillIndex;
    FFillBox.OnSelect:=SettingChanged;
  end;
  if FSmooth then S:='Smooth' else S:='Instant';
  Button(S, MOTION, 1070, 5, 96, 33).Hint:='Toggle continuous scrolling and smooth live readings.';
  if FHints then S:='Hints on' else S:='Hints off';
  Button(S, DATA_HINTS, 1176, 5, 100, 33).Hint:='Toggle data hints';
  if FStream then S:='Stream active' else S:='Stream idle';
  if FPage = OVERVIEW then Button(S, STREAM, 1398, 5, 123, 33)
  else
  begin
    Rule(1294, 21, 21, 2, $62AEFF);
    TextAt('CPU', 'small', 1322, 1, 44, 40, MUTED);
    Rule(1369, 21, 6, 2, $BB91EF);
    Rule(1377, 21, 6, 2, $BB91EF);
    Rule(1385, 21, 6, 2, $BB91EF);
    TextAt('RAM', 'small', 1398, 1, 42, 40, MUTED);
    TextAt(HistorySpan, 'foot', 1442, 1, 83, 40, MUTED, ghtaRight);
  end;
  Button('SVR3 stale', OPEN_HOST + 3, 1540, 5, 112, 33);
  FClock:=TextAt('', 'value', 1663, 2, 105, 38, INK, ghtaCenter);
  FRotate:=Button('', ROTATE, 1774, 5, 80, 33);
  Button('', FULLSCREEN, 1863, 5, 42, 33).Hint:='Toggle fullscreen (F11)';
end;

procedure TWallboard.Network;
const Names: array[0..1] of String = ('WAN', 'LAN');
  {$IFDEF FPC}
      DOWN = #$E2#$86#$93;
      UP = #$E2#$86#$91;
  {$ELSE}
      DOWN = #$2193;
      UP = #$2191;
  {$ENDIF}
var I, X, H: Integer;
    P: TGuiPlot;
begin
  if FStream then H:=187 else H:=278;
  for I:=0 to 1 do
  begin
    X:=12 + I * 953;
    Panel(X, 56, 943, H);
    TextAt(Names[I], 'title', X + 16, 68, 160, 30);
    P:=Chart(sigReceive, 2 * I, X + 18, 100, 904, H - 79, 25);
    Trace(P, sigSend, 2 * I + 1, 1);
    Reading(P.Samples[0, HISTORY_SECONDS], sigReceive, DOWN + ' 0.0" RX"', 'value', X + 613, 71, 139, 29);
    Reading(P.Samples[1, HISTORY_SECONDS], sigSend, UP + ' 0.0" TX"', 'value', X + 741, 71, 117, 29);
    TextAt('Mbit/s', 'tiny', X + 859, 72, 68, 28, MUTED, ghtaRight);
    Axis(X + 16, 56 + H - 34, 911, '0-25 Mbit/s');
  end;
end;

procedure TWallboard.Broadcast;
var P: TGuiPlot;
    Total, I: Integer;
begin
  Panel(12, 253, 1896, 191);
  Rule(1088, 266, 1, 165);
  TextAt('Stream bitrate', 'head', 28, 264, 120, 29);
  TextAt('1080p60', 'tiny', 151, 266, 123, 27, MUTED);
  P:=Chart(sigRate, 0, 31, 298, 1035, 110, 10);
  Reading(P.Samples[0, HISTORY_SECONDS], sigRate, '0.00" Mbit/s"', 'body', 845, 264, 228, 29);
  Axis(28, 412, 1045, 'Target 8' + SEPARATOR + 'scale 0-10 Mbit/s');
  TextAt('Dropped frames', 'head', 1112, 264, 240, 29);
  P:=Chart(sigDrops, 0, 1110, 301, 785, 105, 8);
  Total:=0;
  for I:=0 to DROP_COUNT - 1 do Inc(Total, Round(P.Samples[0, I]));
  I:=Round(P.Samples[0, DROP_COUNT - 1]);
  TextAt(IntToStr(I) + P.ValueSuffix, 'body', 1650, 264, 242, 29, INK, ghtaRight).TextColor:=Tone(sigDrops, I);
  Axis(1112, 412, 780, IntToStr(Total) + ' in window' + SEPARATOR + 'scale 0-8');
end;

procedure TWallboard.Processor(Y, H: Integer);
var P: TGuiPlot;
    V: TGuiFloat;
begin
  Panel(12, Y, 1013, H);
  Rule(493, Y + 14, 1, H - 28);
  TextAt('SVR0 CPU', 'head', 28, Y + 13, 220, 29);
  TextAt(HistorySpan, 'tiny', 371, Y + 14, 105, 28, MUTED, ghtaRight);
  P:=Chart(sigCPU, 0, 28, Y + 47, 448, H - 62, 100);
  V:=P.Samples[0, HISTORY_SECONDS];
  Reading(V, sigCPU, '0"%"', 'readout', 38 + TextSpan('SVR0 CPU', 'head'), Y + 14, 130, 28, ghtaLeft);
  TextAt('Logical CPUs', 'small', 509, Y + 11, 234, 23);
  TextAt('0-11', 'tiny', 875, Y + 12, 133, 23, MUTED, ghtaRight);
  Meters(0, 507, Y + 36, 502, H - 48, V);
end;

procedure TWallboard.Probes(Y, H: Integer);
const Headers: array[0..2] of String = ('Ping', 'DNS', 'HTTP');
      Endpoints: array[0..8] of String = ('AWS', 'Google', 'Steam', '1.1.1.1', '8.8.8.8', '9.9.9.9', 'Amazon', 'Google', 'Steam');
var I, J, X, Top, W, RightEdge, Ceiling: Integer;
    Signal: TSignal;
    P: TGuiPlot;
begin
  Panel(1035, Y, 873, H);
  for I:=0 to 2 do
  begin
    X:=1051 + I * 294;
    if I = 1 then X:=1351;
    if I = 2 then X:=1636;
    if I > 0 then Rule(X - 15, Y + 17, 1, H - 34);
    TextAt(Headers[I], 'head', X, Y + 13, 180, 29);
    TextAt('ms', 'tiny', X + 200, Y + 15, 71 - I * 9, 28, MUTED, ghtaRight);
    Signal:=TSignal(Ord(sigPing) + I);
    if I = 2 then Ceiling:=400 else Ceiling:=20;
    RightEdge:=271 - I * 9 - TextSpan(IntToStr(Ceiling), 'value') - 4;
    for J:=0 to 2 do
    begin
      Top:=Y + 44 + Round((J + 0.5) * (H - 59) / 3);
      W:=TextSpan(Endpoints[I * 3 + J], 'value') + 4;
      TextAt(Endpoints[I * 3 + J], 'value', X, Top - 16, W + 6, 32);
      P:=Chart(Signal, I * 3 + J, X + W, Top - 17, Max(1, RightEdge - W), 34, Ceiling, True);
      Reading(P.Samples[0, HISTORY_SECONDS], Signal, '0', 'value', X + 218 - I * 9, Top - 16, 53, 32);
    end;
  end;
end;

procedure TWallboard.Workstation(Y, H: Integer);
const Names: array[0..2] of String = ('CPU', 'Memory', 'GPU');
var I, X, W: Integer;
    V: TGuiFloat;
    P: TGuiPlot;
    Signal: TSignal;
    S: String;
begin
  Panel(12, Y, 1013, H);
  TextAt('Local' + SEPARATOR + 'PC5', 'head', 28, Y + 13, 205, 28);
  TextAt(HistorySpan + SEPARATOR + '0-100%', 'tiny', 720, Y + 13, 289, 28, MUTED, ghtaRight);
  for I:=0 to 2 do
  begin
    X:=28 + I * 332;
    W:=317;
    if I > 0 then
    begin
      Inc(X, 16);
      W:=301;
      Rule(X - 16, Y + 48, 1, H - 62);
    end;
    Signal:=TSignal(Ord(sigCPU) + I);
    TextAt(Names[I], 'body', X, Y + 44, 125, 31);
    P:=Chart(Signal, 8, X, Y + 79, W, H - 115, 100);
    V:=P.Samples[0, HISTORY_SECONDS];
    Reading(V, Signal, '0"%"', 'large', X + 135, Y + 42, W - 135, 32);
    case I of
      0: S:='16 logical CPUs';
      1: S:=FormatFloat('0.0', V * 32 / 100) + ' / 32 GiB';
      else
      begin
        Trace(P, sigEncode, 8, 1);
        S:='-- Video encode  ' + Percent(P.Samples[1, HISTORY_SECONDS]);
      end;
    end;
    TextAt(S, 'tiny', X, Y + H - 33, W, 21, MUTED);
  end;
end;

procedure TWallboard.Availability(Y, H: Integer);
const Groups: array[0..3] of String = ('EDGE', 'SERVICES', 'SERVERS', 'SWITCHES');
      Items: array[0..17] of String = ('PPP', 'VPS', 'FRITZ!Box', 'Apache', 'Nginx', 'BIND', 'Pi-hole',
        'SVR0', 'SVR1', 'SVR2', 'SVR3', 'SVR4', 'SVR5', 'SW-1', 'SW-2', 'SW-3', 'SW-4', 'SW-5');
      First: array[0..4] of Integer = (0, 3, 7, 13, 18);
var I, J, X, Row: Integer;
  procedure Lamp(AX, AY, AW: Integer; const S: String; State: TGuiIndicatorState; const Font: String);
  var L: TGuiStatusIndicator;
  begin
    L:=TGuiStatusIndicator(Put(TGuiStatusIndicator, AX, AY, AW, 24));
    L.Compact:=True;
    L.State:=State;
    L.Caption:=S;
    L.Hint:=S + ' / ' + L.StateText;
    L.FontName:=FFontSet + Font;
    case State of
      gisWarning: L.Accent:=RGB($FFDD55);
      gisError: L.Accent:=RGB(RED);
      else L.Accent:=RGB(GREEN);
    end;
  end;
begin
  Panel(1035, Y, 873, H);
  TextAt('Availability', 'head', 1051, Y + 13, 220, 28);
  Lamp(1637, Y + 15, 75, '16 UP', gisReady, 'tiny');
  Lamp(1714, Y + 15, 104, '1 UNKNOWN', gisWarning, 'tiny');
  Lamp(1823, Y + 15, 82, '1 DOWN', gisError, 'tiny');
  for I:=0 to 3 do
  begin
    X:=1051 + I * 215;
    if I > 0 then Rule(X - 14, Y + 50, 1, H - 59);
    TextAt(Groups[I], 'tiny', X, Y + 46, 195, 22, MUTED);
    for J:=First[I] to First[I + 1] - 1 do
    begin
      Row:=Y + 70 + (J - First[I]) * Min(26, (H - 74) DIV 6);
      case J of
        1: Lamp(X, Row, 180, Items[J], gisError, 'small');
        10: Lamp(X, Row, 180, Items[J], gisWarning, 'small');
        else Lamp(X, Row, 180, Items[J], gisReady, 'small');
      end;
    end;
  end;
end;

procedure TWallboard.PowerRail;
const Labels: array[0..7] of String = ('Battery', 'UPS load', 'Input', 'Output', 'Main', 'Aux', 'UPS in', 'UPS out');
      Units: array[0..7] of String = ('%', '%', 'V', 'V', 'W', 'W', 'W', 'W');
      Values: array[0..7] of Integer = (100, 53, 229, 230, 477, 13, 559, 534);
var I, V, X: Integer;
    C: TGuiColor;
    P: TGuiProgressBar;
    Style: TGuiStyle;
begin
  Panel(12, 896, 1896, 49);
  for I:=0 to 7 do
  begin
    X:=41 + I * 234;
    if I > 0 then Rule(X - 15, 904, 1, 33);
    V:=Values[I];
    if I IN [4, 6, 7] then Inc(V, Round(Noise(FStep, 7) * 8 - 4));
    C:=Tone(sigPower, V);
    if I = 0 then C:=Tone(sigRate, 8);
    if I = 1 then C:=Tone(sigLoad, V);
    TextAt(Labels[I], 'small', X, 903, 110, 26, MUTED);
    if I IN [2, 3] then
    begin
      TextAt(IntToStr(V) + Units[I], 'readout', X + 110, 903, 94, 26, INK, ghtaRight).TextColor:=C;
      Continue;
    end;
    P:=TGuiProgressBar(Put(TGuiProgressBar, X, 932, 204, 3));
    P.ShowText:=False;
    if I > 3 then P.MaxValue:=650 else P.MaxValue:=100;
    P.Caption:=Labels[I];
    P.ValueSuffix:=Units[I];
    P.Value:=V;
    if I < 2 then TextAt(IntToStr(V) + Units[I], 'readout', X + 110, 903, 94, 26, INK, ghtaRight).TextColor:=C
    else Reading(V, sigPower, '0"W"', 'readout', X + 110, 903, 94, 26);
    Style:=P.Style;
    Style.CornerRadius:=0;
    Style.BorderWidth:=0;
    Style.BorderColor:=Default(TGuiColor);
    Style.Background:=GuiColorDrawable(RGB(TRACK));
    Style.Thumb:=GuiColorDrawable(C);
    P.Style:=Style;
  end;
end;

procedure TWallboard.Fleet;
const
  {$IFDEF FPC}
  DEGREE = #$C2#$B0;
  {$ELSE}
  DEGREE = #$B0;
  {$ENDIF}
var I, X, Y, CPU, RAM, Temp, J, Heat: Integer;
    M: THostInfo;
    P: TGuiPlot;
    Card: TGuiPanel;
    Center: TGuiPoint;
    Scale, Left: TGuiFloat;
    CPUArc, RAMArc: TGuiDialGauge;
    Number: TDialNumber;
    Tile: TToolButton;
    C: TGuiColor;
    Stale: Boolean;
    S: String;
    LabelControl: TGuiLabel;
  procedure Symbol(Kind: THostSymbolKind; AX, AY, Size: Integer; const Color: TGuiColor);
  var Icon: THostSymbol;
  begin
    Icon:=THostSymbol(Put(THostSymbol, X + AX, Y + AY, Size, Size));
    Icon.FSymbol:=Kind;
    Icon.TextColor:=Color;
  end;
  function Ring(Kind: TSignal; V, Width, Ticks: Integer; Half: TGuiFloat): TGuiDialGauge;
  var G: TGuiDialGauge;
  begin
    G:=TGuiDialGauge(Put(TGuiDialGauge, X, Y, 1, 1));
    Half:=Half * Scale;
    if Ticks = 0 then Half:=Half + 1;
    G.Bounds:=GuiRect(Center.X - Half, Center.Y - Half, Half * 2, Half * 2);
    G.Style:=GuiThemeStyle(FTheme, gtrLabel);
    G.ShowText:=False;
    G.ShowValue:=False;
    G.StartAngle:=225;
    G.EndAngle:=-45;
    G.TickCount:=Ticks;
    G.RingWidth:=Width * Scale;
    G.Bands:=Bands(Kind);
    if Stale then
    begin
      G.ArcColor:=RGB($5E5243);
      G.TickColor:=RGB($85705B);
    end else
    begin
      G.ArcColor:=RGB(TRACK);
      G.TickColor:=RGB($697178);
    end;
    if Kind = sigCPU then G.Caption:='CPU' else G.Caption:='RAM';
    G.ValueSuffix:='%';
    G.Value:=V;
    Result:=G;
  end;
begin
  Scale:=1.2 * Min(FWidth / 1920, FHeight / 957);
  for I:=0 to High(MACHINES) do
  begin
    M:=MACHINES[I];
    Stale:=M.FCores = 0;
    X:=12 + (I MOD 3) * 635;
    Y:=56 + (I DIV 3) * 300;
    Center:=GuiPoint((X + 110) * FWidth / 1920, (Y + 171) * FHeight / 957);
    Card:=Panel(X, Y, 625, 289);
    if Stale then
    begin
      Card.BackgroundColor:=RGB($272523);
      Card.BorderColor:=RGB($63523D);
      Symbol(hsWarning, 23, 37, 25, RGB(AMBER));
    end else
      case I of
        6: Symbol(hsVM, 23, 37, 25, RGB(INK));
        7: Symbol(hsChip, 23, 37, 25, RGB(INK));
        8: Symbol(hsDesktop, 23, 37, 25, RGB(INK));
        else Symbol(hsServer, 23, 37, 25, RGB(INK));
      end;
    TextAt(M.FName, 'host', X + 58, Y + 20, 310, 38);
    TextAt(M.FRole, 'role', X + 58, Y + 55, 350, 24, $C2C9CE);
    if Stale then
    begin
      P:=nil;
      CPU:=0;
      RAM:=0;
      Put(TMissingHistory, X + 210, Y + 109, 389, 92);
      Rule(X + 210, Y + 201, 389, 1, $414549);
      TextAt('Samples missing', 'foot', X + 210, Y + 204, 389, 26, $DCCDBD, ghtaCenter);
    end else
    begin
      P:=Chart(sigCPU, I, X + 207, Y + 117, 395, 98, 100);
      Trace(P, sigMemory, I, 1);
      CPU:=Round(P.Samples[0, HISTORY_SECONDS]);
      RAM:=Round(P.Samples[1, HISTORY_SECONDS]);
    end;
    if M.FTemp > 0 then
    begin
      Temp:=Round(M.FTemp + (CPU - M.FCPU) * 0.12);
      C:=Tone(sigTemp, Temp);
      S:=IntToStr(Temp) + DEGREE;
      Symbol(hsTemperature, 553 - TextSpan(S, 'thermal'), 41, 17, C);
      TextAt(S, 'thermal', X + 486, Y + 31, 90, 35, INK, ghtaRight).TextColor:=C;
      Heat:=Ord(Temp >= 45) + Ord(Temp >= 65) + Ord(Temp >= 80);
      for J:=0 to 3 do
      begin
        LabelControl:=TGuiLabel(Put(TGuiLabel, X + 584 + J * 5, Y + 52 - J * 3, 3, 4 + J * 3));
        if J <= Heat then LabelControl.BackgroundColor:=C else LabelControl.BackgroundColor:=RGB(TRACK);
      end;
    end else
    begin
      if Stale then S:='Stale' else S:='VM';
      TextAt(S, 'thermal', X + 450, Y + 31, 152, 35, INK, ghtaRight);
    end;
    RAMArc:=Ring(sigMemory, RAM, 4, 33, 66);
    CPUArc:=Ring(sigCPU, CPU, 7, 0, 45.5);
    if Stale then
    begin
      Symbol(hsStale, 94, 150, 32, RGB(AMBER));
      TextAt('STALE', 'tiny', X + 55, Y + 187, 110, 22, AMBER, ghtaCenter);
    end else
    begin
      Number:=TDialNumber(Put(TDialNumber, X, Y, 1, 1));
      Number.Bounds:=GuiRect(Center.X - 50 * Scale, Center.Y - 30 * Scale, 100 * Scale, 48 * Scale);
      Number.FGauge:=CPUArc;
      Number.FontName:=FFontSet + 'dial';
      Number.FUnitFont:=FFontSet + 'unit';
      TextAt('CPU', 'tiny', X + 55, Y + 187, 110, 22, MUTED, ghtaCenter);
    end;
    Rule(X + 23, Y + 254, 579, 1, $414549);
    TextAt(M.FStat, 'foot', X + 23, Y + 257, 300, 24, $C2C9CE);
    S:=M.FValue;
    C:=RGB(INK);
    if Stale then C:=RGB(AMBER)
    else if I = 8 then
    begin
      J:=Round(History(sigGPU, FStep, I, FStream)[HISTORY_SECONDS]);
      S:=Percent(J);
      C:=Tone(sigGPU, J);
    end;
    LabelControl:=TextAt(S, 'stat', X + 23, Y + 257, 150, 24);
    LabelControl.TextColor:=C;
    Left:=LabelControl.Bounds.Left + Measure(M.FStat + ' ', 'foot');
    LabelControl.Bounds:=GuiRect(Left, LabelControl.Bounds.Top, LabelControl.Bounds.Width, LabelControl.Bounds.Height);
    if Stale then
      TextAt(IntToStr(Trunc((Now - FLastSeen) * 1440)) + ' min ago', 'foot', X + 422, Y + 257, 180, 24, AMBER, ghtaRight)
    else
      Reading(RAM, sigMemory, '"RAM "0"%"', 'foot', X + 422, Y + 257, 180, 24);
    Tile:=TToolButton(Button('', OPEN_HOST + I, X, Y, 625, 289, True));
    Tile.FPlot:=P;
    Tile.FCPU:=CPUArc;
    Tile.FRAM:=RAMArc;
    Tile.Hint:='Inspect ' + M.FName;
  end;
end;

procedure TWallboard.Detail;
var M: THostInfo;
    P: TGuiPlot;
    V: TGuiFloat;
    Shade: TGuiLabel;
  procedure Row(Y: Integer; const K, S: String);
  begin
    Rule(657, Y, 606, 1);
    TextAt(K, 'body', 657, Y + 6, 285, 35, MUTED);
    TextAt(S, 'mono', 942, Y + 6, 321, 35, INK, ghtaRight);
  end;
begin
  M:=MACHINES[FSelected];
  Shade:=TGuiLabel(Put(TGuiLabel, 0, 0, 1920, 957));
  Shade.BackgroundColor:=GuiColor(6, 8, 10, 178);
  Panel(628, 180, 664, 597);
  TextAt(M.FName + '  /  ' + M.FRole, 'title', 657, 198, 480, 36);
  Button('Close', CLOSE_DETAIL, 1170, 198, 93, 36);
  if M.FCores = 0 then
  begin
    TextAt('Telemetry unavailable', 'title', 657, 358, 606, 48, AMBER, ghtaCenter);
    M.FReading:=IntToStr(Trunc((Now - FLastSeen) * 1440)) + ' min';
    Row(610, 'Last sample', FormatDateTime('hh:nn:ss', FLastSeen));
  end else
  begin
    TextAt('CPU / RAM    ' + HistorySpan + '    0-100%', 'tiny', 657, 249, 570, 26, MUTED);
    P:=Chart(sigCPU, FSelected, 654, 281, 612, 148, 100);
    Trace(P, sigMemory, FSelected, 1);
    V:=P.Samples[0, HISTORY_SECONDS];
    TextAt(IntToStr(M.FCores) + ' logical CPUs', 'body', 657, 435, 580, 26);
    Meters(FSelected, 657, 467, 606, 127, V);
    Row(610, 'CPU / RAM', Percent(V) + ' / ' + Percent(P.Samples[1, HISTORY_SECONDS]));
    if FSelected = 8 then
    begin
      M.FValue:=Percent(History(sigGPU, FStep, 8, FStream)[HISTORY_SECONDS]);
      if FStream then M.FReading:='Active / ' + Percent(History(sigEncode, FStep, 8, True)[HISTORY_SECONDS]) else M.FReading:='Idle';
    end;
  end;
  Row(657, M.FStat, M.FValue);
  Row(704, M.FExtra, M.FReading);
end;

procedure TWallboard.Click(Sender: TGuiControl);
begin
  Action(Sender.Tag);
end;

procedure TWallboard.Action(ATag: Integer);
var Tick: UInt64;
begin
  Tick:=Ticks;
  if (FSelected >= 0) AND (ATag <> CLOSE_DETAIL) then Exit;
  case ATag of
    OVERVIEW, SYSTEMS:
    begin
      FPage:=ATag;
      FDeadline:=Tick + 60000;
      FRemaining:=60000;
    end;
    STREAM: FStream:=NOT FStream;
    MOTION: FSmooth:=NOT FSmooth;
    DATA_HINTS: FHints:=NOT FHints;
    ROTATE:
    begin
      if FPaused then FDeadline:=Tick + FRemaining
      else if Tick < FDeadline then FRemaining:=FDeadline - Tick else FRemaining:=1000;
      FPaused:=NOT FPaused;
    end;
    FULLSCREEN:
    begin
      if SDL_SetWindowFullscreen(FWindow, NOT FFull) then FFull:=NOT FFull;
      Exit;
    end;
    CLOSE_DETAIL:
    begin
      if FSelected < 0 then Exit;
      FSelected:=-1;
      FDeadline:=FDeadline + Tick - FOpened;
    end;
    OPEN_HOST..OPEN_HOST + 8:
    begin
      FSelected:=ATag - OPEN_HOST;
      FOpened:=Tick;
    end;
    else Exit;
  end;
  FRebuild:=True;
end;

procedure TWallboard.Update;
var W, H, Step, I: Integer;
    Tick, Period: UInt64;
    Age: Cardinal;
    Plot: TGuiPlot;
begin
  Tick:=Ticks;
  Period:=RefreshSeconds * 1000;
  Step:=FStep;
  if Tick >= FNextRefresh then Inc(Step, (Tick - FLastSample) DIV 1000);
  if NOT FPaused AND (FSelected < 0) AND (Tick >= FDeadline) then
    if FPage = SYSTEMS then Action(OVERVIEW) else Action(SYSTEMS);
  if NOT SDL_GetRenderOutputSize(FRenderer, @W, @H) OR (W <= 0) OR (H <= 0) then Exit;
  if FRebuild OR FRefresh OR (FStep <> Step) OR (W <> FWidth) OR (H <> FHeight) then
  begin
    if Tick >= FNextRefresh then
      Inc(FNextRefresh, ((Tick - FNextRefresh) DIV Period + 1) * Period);
    if FRebuild then FRoot.Clear;
    FWidth:=W;
    FHeight:=H;
    FHost.Resize(W, H);
    if (W < 1460) OR (H < 760) then FFontSet:='2'
    else if (W < 1720) OR (H < 880) then FFontSet:='1'
    else FFontSet:='0';
    Inc(FLastSample, UInt64(Step - FStep) * 1000);
    FStep:=Step;
    FIndex:=0;
    Header;
    if FPage = SYSTEMS then Fleet
    else
    begin
      Network;
      if FStream then
      begin
        Broadcast;
        Processor(454, 196);
        Probes(454, 196);
        Workstation(660, 226);
        Availability(660, 226);
      end else
      begin
        Processor(344, 246);
        Probes(344, 246);
        Workstation(600, 286);
        Availability(600, 286);
      end;
      PowerRail;
    end;
    if FSelected >= 0 then
    begin
      for I:=0 to FIndex - 1 do FRoot.Children[I].TabStop:=False;
      Detail;
      if FRebuild then FHost.Context.SetFocus(FRoot.Children[FIndex - 1]);
    end;
    FRefresh:=False;
    FRebuild:=False;
  end;
  // Move the time axis independently of polling. A late frame keeps its fractional second.
  if FSmooth then Age:=Tick - FLastSample else Age:=0;
  for I:=0 to FRoot.ChildCount - 1 do
    if FRoot.Children[I] IS TGuiPlot then
    begin
      Plot:=TGuiPlot(FRoot.Children[I]);
      Plot.SetTimeWindow(HISTORY_SECONDS, Age + (Cardinal(FStep) MOD Plot.SampleIntervalSeconds) * 1000,
        BufferedSamples(Plot));
    end;
  FClock.Caption:=FormatDateTime('hh:nn:ss', Now);
  if FSelected >= 0 then Tick:=FOpened;
  if FPaused then FRotate.Caption:='Resume'
  else if Tick <= FDeadline then FRotate.Caption:='II  ' + IntToStr((FDeadline - Tick + 999) DIV 1000) + ' s';
end;

procedure TWallboard.Render;
begin
  Update;
  SDL_SetRenderDrawColor(FRenderer, 20, 22, 24, 255);
  SDL_RenderClear(FRenderer);
  FHost.Render;
end;

procedure TWallboard.SelfTest;
var Dir: String;
    I: Integer;
  procedure Snapshot(const Name: String);
  var Surface: PSDL_Surface;
      Path: UTF8String;
  begin
    Render;
    if Dir = '' then Exit;
    Surface:=SDL_RenderReadPixels(FRenderer, nil);
    if NOT Assigned(Surface) then raise Exception.Create(String(SDL_GetError));
    try
      Path:=UTF8String(IncludeTrailingPathDelimiter(Dir) + Name + '.bmp');
      if NOT SDL_SaveBMP(Surface, PAnsiChar(Path)) then raise Exception.Create(String(SDL_GetError));
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
  procedure Hover(X, Y: Integer; const Expected, Name: String);
  var E: TGuiEvent;
      Target: TGuiControl;
      S: String;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseMove;
    E.Position:=GuiPoint(X * FWidth / 1920, Y * FHeight / 957);
    FHost.Context.ProcessEvent(E);
    Target:=FHost.Context.HoveredControl;
    if NOT Assigned(Target) then raise Exception.Create('No hover target at ' + Name);
    S:=Target.HintAt(E.Position);
    if ((Expected = '') AND (S <> '')) OR ((Expected <> '') AND (Pos(Expected, S) = 0)) then
      raise Exception.Create('Unexpected ' + Name + ' hint on ' + Target.ClassName + ' ' + S);
    if Name <> '' then Snapshot(Name);
  end;
  procedure AdvanceHistory;
  var K, J, Index, OldStep, Shift: Integer;
      P: TGuiPlot;
      Previous: array of THistory;
      Control: TGuiControl;
  begin
    OldStep:=FStep;
    SetLength(Previous, FRoot.ChildCount);
    for K:=0 to FRoot.ChildCount - 1 do
      if FRoot.Children[K] IS TGuiPlot then
      begin
        P:=TGuiPlot(FRoot.Children[K]);
        SetLength(Previous[K], P.SampleCount[0] - BufferedSamples(P));
        for J:=0 to High(Previous[K]) do Previous[K][J]:=P.Samples[0, J];
      end;
    FTestTick:=FNextRefresh;
    Render;
    if FStep <> OldStep + RefreshSeconds then raise Exception.Create('Refresh skipped source time');
    if (FIndex <> FRoot.ChildCount) OR (FIndex <> Length(Previous)) then
      raise Exception.Create('Sample refresh changed the widget count');
    for K:=0 to FRoot.ChildCount - 1 do
    begin
      Control:=FRoot.Children[K];
      if Control IS TGuiPlot then
      begin
        P:=TGuiPlot(Control);
        if P.TransitionMs <> 0 then raise Exception.Create('History must advance without interpolation');
        Shift:=FStep DIV Integer(P.SampleIntervalSeconds) - OldStep DIV Integer(P.SampleIntervalSeconds);
        for Index:=0 to High(Previous[K]) - Shift do
          if P.DisplaySamples[0, Index] <> Previous[K][Index + Shift] then
            raise Exception.Create('Recorded sample changed height');
      end
      else if FSmooth AND (Control IS TGuiScalarDisplay) AND (TGuiScalarDisplay(Control).TransitionMs = 0) then
        raise Exception.Create('Live reading lost its transition');
    end;
  end;
  procedure ClickAt(const R: TGuiRect);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Position:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
    E.Button:=gmbLeft;
    E.Kind:=gekMouseDown;
    FHost.Context.ProcessEvent(E);
    E.Handled:=False;
    E.Kind:=gekMouseUp;
    FHost.Context.ProcessEvent(E);
  end;
  procedure Choose(Box: TGuiComboBox; Index: Integer);
  var R: TGuiRect;
  begin
    ClickAt(Box.AbsoluteBounds);
    if NOT Box.DroppedDown then raise Exception.Create('Selector did not open');
    R:=Box.PopupBounds;
    R.Top:=R.Top + Index * Box.ItemHeight;
    R.Height:=Box.ItemHeight;
    ClickAt(R);
    Render;
    if Box.DroppedDown OR (Box.SelectedIndex <> Index) then raise Exception.Create('Selection failed');
  end;
  procedure Press(ATag: Integer);
  var K: Integer;
  begin
    for K:=0 to FRoot.ChildCount - 1 do
      if FRoot.Children[K].Tag = ATag then
      begin
        ClickAt(FRoot.Children[K].AbsoluteBounds);
        if NOT FRebuild then raise Exception.CreateFmt('No response from button %d', [ATag]);
        Exit;
      end;
    raise Exception.CreateFmt('Missing button %d', [ATag]);
  end;
  procedure CheckSettings;
  var K, Step: Integer;
      Deadline: UInt64;
  begin
    Deadline:=FDeadline;
    Step:=FStep;
    Inc(FTestTick, 750);
    for K:=Low(INTERVALS) to High(INTERVALS) do
    begin
      Choose(FIntervalBox, K);
      if (RefreshSeconds <> INTERVALS[K]) OR (FStep <> Step) then raise Exception.Create('Interval change skipped samples');
      Inc(FTestTick, INTERVALS[K] * 1000 - 1);
      Render;
      if FStep <> Step then raise Exception.Create('Sample arrived early');
      Hover(928, 134, 'RX', '');
      Hover(1889, 355, 'Dropped frames', '');
      Inc(FTestTick);
      Inc(Step, INTERVALS[K]);
      Render;
      if FStep <> Step then raise Exception.Create('Missed sample deadline');
    end;
    Hover(1860, 355, '/ 3 s', '');
    Hover(36, 134, '-4m ', '');
    Choose(FFillBox, 0);
    Snapshot('lines-only');
    Choose(FFillBox, 1);
    if FFillIndex <> 1 then raise Exception.Create('Soft fill was not selected');
    Choose(FFillBox, 3);
    Snapshot('strong-fill');
    if (FFillIndex <> 3) OR (FStep <> Step) OR (FDeadline <> Deadline) then
      raise Exception.Create('Changing the view disturbed the sample or rotation clock');
    Press(SYSTEMS);
    Render;
    if (FIntervalBox.SelectedIndex <> High(INTERVALS)) OR (FFillBox.SelectedIndex <> 3) then
      raise Exception.Create('Page switch lost the display settings');
    Snapshot('systems-long');
    Inc(FTestTick, 22500);
    Render;
    if (FStep <> Step + 23) OR (FTestTick - FLastSample <> 250) OR (FNextRefresh - FTestTick <> 7500) then
      raise Exception.Create('Late refresh lost elapsed time or shifted the next deadline');
  end;
begin
  Dir:='';
  for I:=1 to ParamCount do
    if Copy(ParamStr(I), 1, 13) = '-capture-dir=' then Dir:=Copy(ParamStr(I), 14, MaxInt);
  if Dir <> '' then ForceDirectories(Dir);
  FHost.Context.TooltipDelay:=0;
  Snapshot('overview');
  Hover(641, 134, 'TX', 'traffic-hint');
  Hover(1886, 355, 'Dropped frames', '');
  Hover(573, 589, 'Segment ', 'meter-hint');
  Press(DATA_HINTS);
  Render;
  Hover(641, 134, '', '');
  Press(DATA_HINTS);
  Render;
  Press(MOTION);
  Render;
  if FSmooth then raise Exception.Create('Motion toggle failed');
  Inc(FTestTick, 4000);
  Render;
  Hover(925, 134, 'RX', '');
  Press(MOTION);
  Render;
  if NOT FSmooth then raise Exception.Create('Motion toggle failed');
  Hover(925, 134, 'RX', '');
  Hover(1886, 355, 'Dropped frames', '');
  AdvanceHistory;
  Hover(925, 134, 'RX', '');
  Press(ROTATE);
  Render;
  if NOT FPaused then raise Exception.Create('Rotation is still active');
  Press(STREAM);
  Snapshot('idle');
  if FStream then raise Exception.Create('Streaming is still active');
  Press(SYSTEMS);
  Snapshot('systems');
  Hover(122, 162, 'RAM', 'ring-hint');
  Hover(122, 179, 'CPU', '');
  Hover(1695, 223, 'RAM', 'host-hint');
  AdvanceHistory;
  if FPage <> SYSTEMS then raise Exception.Create('Systems page did not open');
  Press(OPEN_HOST + 2);
  Snapshot('details');
  Hover(761, 543, 'CPU ', 'core-hint');
  if FSelected <> 2 then raise Exception.Create('Host detail did not open');
  Press(CLOSE_DETAIL);
  Render;
  Press(OPEN_HOST + 3);
  Snapshot('stale');
  Press(CLOSE_DETAIL);
  Render;
  Press(ROTATE);
  Render;
  FDeadline:=0;
  Render;
  if FPage <> OVERVIEW then raise Exception.Create('Rotation did not resume');
  Press(STREAM);
  Render;
  CheckSettings;
  WriteLn('PASS: rolling time window, update intervals, late refresh, area fill, history shifts, data hints, ' +
    'motion options, stream, systems, 72-core detail, stale host and rotation');
end;

procedure TWallboard.Run;
var E: TSDL_Event;
    Timeout: Integer;
begin
  if FTest then
  begin
    SelfTest;
    Exit;
  end;
  repeat
    Render;
    SDL_RenderPresent(FRenderer);
    if FSmooth then Timeout:=16 else Timeout:=100;
    if SDL_WaitEventTimeout(@E, Timeout) then
    repeat
      if TSDL_EventType(E.type_) = SDL_EVENT_QUIT then Exit;
      if (TSDL_EventType(E.type_) = SDL_EVENT_KEY_DOWN) AND (E.key.key = SDLK_F11) then Action(FULLSCREEN)
      else if (TSDL_EventType(E.type_) = SDL_EVENT_KEY_DOWN) AND (E.key.key = 27) AND (FSelected >= 0) then Action(CLOSE_DETAIL)
      else FHost.ProcessEvent(E);
    until NOT SDL_PollEvent(@E);
  until False;
end;

var App: TWallboard;
begin
  try
    App:=TWallboard.Create;
    try
      App.Run;
    finally
      App.Free;
    end;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
