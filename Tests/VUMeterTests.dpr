program VUMeterTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Core, PasSDL3.GUI.Context, PasSDL3.GUI.Controls.Charts;

type
  TClockMeter = class(TGuiVUMeter)
  private
    FTicks: UInt64;
  protected
    function AnimationTime: UInt64; override;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  end;

  TLimiterProbe = class
    FChanges: Integer;
    procedure Changed(Sender: TGuiControl);
  end;

  TMeterCanvas = class(TGuiCanvas)
  private
    FFillCount, FClipDepth: Integer;
    FMarker, FLimitLabel, FShade: TGuiRect;
    FLabel, FLimitText: String;
  public
    property FillCount: Integer read FFillCount write FFillCount;
    property ClipDepth: Integer read FClipDepth;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontal: TGuiHorizontalTextAlign; AVertical: TGuiVerticalTextAlign); override;
    procedure PushClipRect(const ARect: TGuiRect); override;
    procedure PopClipRect; override;
  end;

procedure Check(ACondition: Boolean; const AMessage: String);
begin
  if NOT ACondition then raise Exception.Create(AMessage);
  Writeln('PASS: ', AMessage);
end;

function TClockMeter.AnimationTime: UInt64;
begin
  Result:=FTicks;
end;

procedure TMeterCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  if IsNan(ARect.Left) OR IsNan(ARect.Top) OR IsInfinite(ARect.Width) OR IsInfinite(ARect.Height) OR
    (ARect.Width < 0) OR (ARect.Height < 0) then raise Exception.Create('Invalid meter geometry');
  if (AColor.R = 42) AND (AColor.G = 169) AND (AColor.B = 254) AND ((ARect.Width = 1) OR (ARect.Height = 1)) then FMarker:=ARect;
  if AColor.A = 218 then FShade:=ARect;
  Inc(FFillCount);
end;

procedure TMeterCanvas.DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor);
begin
end;

procedure TMeterCanvas.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
begin
end;

procedure TMeterCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontal: TGuiHorizontalTextAlign; AVertical: TGuiVerticalTextAlign);
begin
  FLabel:=AText;
  if (AColor.R = 42) AND (AColor.G = 169) AND (AColor.B = 254) then
  begin
    FLimitLabel:=ARect;
    FLimitText:=AText;
  end;
end;

procedure TMeterCanvas.PushClipRect(const ARect: TGuiRect);
begin
  Inc(FClipDepth);
end;

procedure TMeterCanvas.PopClipRect;
begin
  Dec(FClipDepth);
end;

procedure TestLevels;
var
  Meter: TClockMeter;
  I: Integer;
  Failed: Boolean;
  Value: TGuiFloat;
begin
  Meter:=TClockMeter.Create;
  try
    Check((Meter.ChannelCount = 2) AND (Meter.Levels[0] = -60) AND (Meter.PeakLevels[1] = -60), 'Stereo starts silent');
    Check((Meter.HitTest(GuiPoint(20, 20)) = nil) AND NOT Meter.CanFocus, 'Meter is a passive indicator');
    Meter.Levels[0]:=-12;
    Meter.Levels[1]:=-24;
    Check((Meter.DisplayedLevels[0] = -12) AND (Meter.DisplayedLevels[1] = -24), 'Channels attack immediately and independently');
    Meter.Levels[0]:=-30;
    Meter.Ticks:=500;
    Check((Abs(Meter.DisplayedLevels[0] + 24) < 0.001) AND (Meter.PeakLevels[0] = -12), 'Body releases while peak is held');
    Meter.Ticks:=1500;
    Check((Meter.DisplayedLevels[0] = -30) AND (Abs(Meter.PeakLevels[0] + 21) < 0.001),
      'Peak decay accounts only for time after the hold boundary');
    Meter.Ticks:=2500;
    Check(Meter.PeakLevels[0] = -30, 'Peak stops at the current displayed level');
    Meter.ReleaseRate:=0;
    Meter.SetLinearLevel(0, 0.5);
    Check(Abs(Meter.Levels[0] + 6.0206) < 0.001, 'Linear amplitude converts to decibels');
    Meter.SetLinearLevel(0, 0);
    Check(Meter.DisplayedLevels[0] = Meter.MinDecibels, 'Zero amplitude is silence and zero release follows immediately');
    Meter.SetLinearLevel(0, 2);
    Check((Meter.Levels[0] = 0) AND Meter.Clipped[0] AND NOT Meter.Clipped[1], 'Overrange clamps and latches clip per channel');
    Meter.SetLevel(0, -100);
    Check((Meter.Levels[0] = -60) AND Meter.Clipped[0], 'Clip survives subsequent silence');
    Meter.ResetPeaks;
    Check(NOT Meter.Clipped[0] AND (Meter.PeakLevels[0] = -60), 'Reset clears clip and restores peak to the current display');
    Meter.ChannelCount:=4;
    Check((Meter.Levels[1] = -24) AND (Meter.Levels[3] = -60), 'Growing channels preserves existing data and initializes silence');
    Meter.SetRange(-80, 6);
    Meter.SetThresholds(-18, -6);
    Meter.SetLevel(3, 10);
    Check((Meter.Levels[3] = 6) AND Meter.Clipped[3], 'Custom decibel range and thresholds');
    for I:=0 to 17 do
    begin
      Failed:=False;
      try
        case I of
          0: Meter.SetLevel(0, NaN);
          1: Meter.SetLevel(0, Infinity);
          2: Meter.ChannelCount:=0;
          3: Meter.ChannelCount:=33;
          4: Value:=Meter.Levels[-1];
          5: Meter.SetLevel(4, -3);
          6: Meter.SetLinearLevel(0, -1);
          7: Meter.SetLinearLevel(0, Infinity);
          8: Meter.SetRange(0, 0);
          9: Meter.SetRange(NaN, 0);
          10: Meter.SetThresholds(-3, -12);
          11: Meter.ReleaseRate:=-1;
          12: Meter.PeakDecayRate:=NaN;
          13: Meter.ChannelGap:=Infinity;
          14: Meter.SegmentGap:=-1;
          15: Meter.SegmentCount:=-1;
          16: Meter.LimiterDecibels:=NaN;
          17: Meter.LimiterDecibels:=Infinity;
        end;
      except
        on E: EArgumentException do Failed:=True;
      end;
      Check(Failed, 'Reject invalid input ' + IntToStr(I));
    end;
    Value:=Meter.Levels[3];
    Check(Value = 6, 'Rejected mutations leave prior level data intact');
    Meter.SetRange(-60, 0);
    Meter.ReleaseRate:=24;
    Meter.Levels[0]:=-6;
    Meter.Levels[0]:=-60;
    Meter.Enabled:=False;
    Meter.Ticks:=3500;
    Check(Meter.DisplayedLevels[0] = -6, 'Disabled meter freezes its displayed level');
    Meter.Enabled:=True;
    Meter.Ticks:=4000;
    Check(Meter.DisplayedLevels[0] = -18, 'Reenabled meter resumes release from the last update');
  finally
    Meter.Free;
  end;
end;

procedure TLimiterProbe.Changed(Sender: TGuiControl);
begin
  Inc(FChanges);
end;

procedure TestLimiter;
var
  Context: TGuiContext;
  Meter: TClockMeter;
  Probe: TLimiterProbe;
  Canvas: TMeterCanvas;
  Event: TGuiEvent;
  procedure CheckBypass;
  var Passive: Integer;
  begin
    Meter.ShowLimiter:=False;
    Meter.Hovered:=False;
    Canvas.FillCount:=0;
    Canvas.FLabel:='';
    Meter.Paint(Canvas);
    Passive:=Canvas.FillCount;
    Meter.ShowLimiter:=True;
    Canvas.FillCount:=0;
    Meter.Paint(Canvas);
    Check((Canvas.FillCount = Passive) AND (Canvas.FLabel = ''), 'Bypass leaves the idle meter unchanged');
    Meter.Hovered:=True;
    Canvas.FillCount:=0;
    Canvas.FMarker:=Default(TGuiRect);
    Meter.Paint(Canvas);
    Check((Canvas.FillCount = Passive + 1) AND (Canvas.FLabel = ''), 'Bypass hover draws only a hairline');
    if Meter.Orientation = goVertical then
      Check((Canvas.FMarker.Top >= 28) AND (Canvas.FMarker.Top + Canvas.FMarker.Height <= 31), 'Hover guide fits above the bars')
    else
      Check((Canvas.FMarker.Left >= 265) AND (Canvas.FMarker.Left + Canvas.FMarker.Width <= 268), 'Hover guide fits beside the bars');
    Meter.ClipGap:=0;
    Canvas.FMarker:=Default(TGuiRect);
    Meter.Paint(Canvas);
    Check((Canvas.FMarker.Width = 0) AND (Canvas.FLabel = ''), 'A flush clip lamp leaves no room for a hover guide');
    Meter.ClipGap:=3;
    Meter.Hovered:=False;
  end;
  procedure Mouse(AKind: TGuiEventKind; X, Y: Integer; AButton: TGuiMouseButton = gmbLeft);
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=AButton;
    Event.Position:=GuiPoint(X, Y);
    Context.ProcessEvent(Event);
  end;
  procedure Key(ACode: Integer);
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=ACode;
    Context.ProcessEvent(Event);
  end;
begin
  Context:=TGuiContext.Create;
  Probe:=TLimiterProbe.Create;
  Canvas:=TMeterCanvas.Create;
  try
    Context.Resize(400, 400);
    Meter:=TClockMeter.Create;
    Context.Root.Add(Meter);
    Meter.Bounds:=GuiRect(10, 20, 72, 256);
    Meter.ShowScale:=False;
    Meter.ShowLimiter:=True;
    Meter.LimiterColor:=GuiColor(42, 169, 254);
    Context.UpdateLayout;
    CheckBypass;
    Meter.LimiterDecibels:=-1;
    Meter.Paint(Canvas);
    Check(Canvas.FLabel = '', 'A shallow limit cannot force a badge over the live bars');
    Meter.ShowScale:=True;
    Meter.Paint(Canvas);
    Check((Canvas.FLimitLabel.Width > 0) AND (Canvas.FLimitLabel.Left + Canvas.FLimitLabel.Width <= Canvas.FMarker.Left),
      'Vertical limit value stays in the scale');
    Meter.ShowScale:=False;
    Meter.LimiterDecibels:=0;
    Meter.OnLimiterChange:=Probe.Changed;
    Check(NOT Meter.LimiterActive AND (Meter.LimiterDecibels = 0) AND (Meter.HitTest(GuiPoint(40, 21)) = Meter) AND
      (Meter.HitTest(GuiPoint(40, 100)) = nil), 'Parked limiter only catches the top edge');
    Check(Meter.MouseCursorAt(GuiPoint(40, 31)) = gmcSizeNS, 'Vertical resize cursor over the limiter');
    Mouse(gekMouseDown, 40, 31, gmbRight);
    Mouse(gekMouseUp, 40, 120, gmbRight);
    Check(Probe.FChanges = 0, 'Secondary clicks leave the ceiling alone');
    Mouse(gekMouseDown, 40, 31);
    Mouse(gekMouseMove, 40, 91);
    Check((Context.CapturedControl = Meter) AND Meter.Focused AND Meter.LimiterActive AND (Meter.LimiterDecibels = -15),
      'Drag from the top maps the padded channel span to dB');
    Mouse(gekMouseUp, 40, 91);
    Check((Context.CapturedControl = nil) AND (Probe.FChanges = 1), 'Release keeps the new limit without duplicate notification');
    Meter.Levels[0]:=0;
    Meter.Levels[1]:=-6;
    Check((Meter.Levels[1] = -6) AND Meter.Clipped[0] AND (Meter.PeakLevels[0] = 0), 'Limiter leaves supplied levels and clips intact');
    Meter.ResetPeaks;
    Meter.Paint(Canvas);
    Check((Meter.LimiterDecibels = -15) AND (Canvas.FMarker.Top = 91) AND (Canvas.FMarker.Width = 64) AND
      (Canvas.FLabel = 'LIM -15'), 'The shared threshold and value line up after resetting peaks');
    Check((Canvas.FShade.Top = 31) AND (Canvas.FShade.Top + Canvas.FShade.Height = Canvas.FMarker.Top) AND
      (Canvas.FLimitLabel.Top >= Canvas.FShade.Top) AND (Canvas.FLimitLabel.Top + Canvas.FLimitLabel.Height <= Canvas.FMarker.Top),
      'Vertical shading and badge stay above the active threshold');
    Mouse(gekMouseDown, 40, 80);
    Mouse(gekMouseMove, 310, 120);
    Check(Meter.LimiterDecibels = -25, 'Dragging above the line preserves the grab offset outside the meter');
    Key(27);
    Check((Meter.LimiterDecibels = -15) AND (Context.CapturedControl = nil) AND NOT Meter.Pressed,
      'Escape restores the original limit and releases capture');
    Mouse(gekMouseUp, 310, 120);
    Mouse(gekMouseDown, 40, 91);
    Mouse(gekMouseUp, 40, 0);
    Check(NOT Meter.LimiterActive, 'Dragging up past the top bypasses the limiter');
    Meter.SetRange(-74, 6);
    Check(NOT Meter.LimiterActive AND (Meter.LimiterDecibels = 6), 'Bypass follows a new maximum');
    Meter.Orientation:=goHorizontal;
    Meter.Bounds:=GuiRect(20, 10, 256, 72);
    CheckBypass;
    Check(Meter.MouseCursorAt(GuiPoint(264, 40)) = gmcSizeWE, 'Horizontal handle starts at the right');
    Mouse(gekMouseDown, 264, 40);
    Mouse(gekMouseUp, 204, 40);
    Check(Meter.LimiterDecibels = -14, 'Horizontal drag follows the custom range on release');
    Meter.Paint(Canvas);
    Check((Canvas.FMarker.Left = 204) AND (Canvas.FMarker.Height = 64) AND (Canvas.ClipDepth = 0), 'Horizontal limiter spans every channel');
    Meter.ShowScale:=True;
    Canvas.FLimitLabel:=Default(TGuiRect);
    Meter.Paint(Canvas);
    Check((Canvas.FShade.Left = Canvas.FMarker.Left + 1) AND (Canvas.FShade.Left + Canvas.FShade.Width = 265) AND
      (Canvas.FLimitLabel.Left >= Canvas.FShade.Left) AND (Canvas.FLimitLabel.Left + Canvas.FLimitLabel.Width <= 265) AND
      (Canvas.FLimitText = 'LIM -14 dB'), 'Horizontal shading and badge stay to the right of the active threshold');
    Meter.ShowScale:=False;
    Mouse(gekMouseDown, 204, 40);
    Mouse(gekMouseMove, 0, 40);
    Check(Meter.LimiterDecibels = -74, 'Drag clamps at the floor');
    Context.CancelInput;
    Check(Meter.LimiterDecibels = -14, 'Input cancellation restores the pre-drag value');
    Context.SetFocus(Meter);
    Key($40000050);
    Check(Event.Handled AND (Meter.LimiterDecibels = -15), 'Left arrow lowers the limiter by one dB');
    Key($4000004A);
    Check(NOT Meter.LimiterActive, 'Home switches off limiting');
    Meter.LimiterDecibels:=-120;
    Check(Meter.LimiterDecibels = -74, 'Assigned thresholds clamp to the current range');
    Meter.Enabled:=False;
    Check(Meter.LimiterActive AND (Meter.HitTest(GuiPoint(240, 40)) = nil), 'Disabled limiter retains the setting and ignores input');
    Meter.Enabled:=True;
    Meter.ShowLimiter:=False;
    Check(NOT Meter.LimiterActive AND NOT Meter.CanFocus AND (Meter.HitTest(GuiPoint(240, 40)) = nil), 'Hidden limiter restores passive behavior');
  finally
    Context.Free;
    Canvas.Free;
    Probe.Free;
  end;
end;

procedure TestGeometry;
var
  Meter: TClockMeter;
  Canvas: TMeterCanvas;
  Colors: TGuiVUChannelColors;
begin
  Meter:=TClockMeter.Create;
  Canvas:=TMeterCanvas.Create;
  try
    Meter.Bounds:=GuiRect(0, 0, 60, 80);
    Meter.Levels[0]:=0;
    Meter.Levels[1]:=-20;
    Meter.SegmentCount:=High(Integer);
    Meter.TickCount:=High(Integer);
    Meter.SegmentGap:=1E30;
    Meter.ChannelGap:=1E30;
    Meter.Paint(Canvas);
    Check((Canvas.FillCount > 0) AND (Canvas.FillCount < 400) AND (Canvas.ClipDepth = 0),
      'Dense segments, ticks and oversized gaps stay pixel-bounded with balanced clips');
    Meter.Orientation:=goHorizontal;
    Meter.SegmentCount:=0;
    Meter.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'Continuous horizontal mode renders');
    Meter.ClipBorderStyle:=vcbsRectangle;
    Meter.ShowClipBorder:=False;
    Check(Meter.ClipBorderStyle = vcbsNone, 'Legacy border visibility hides the selected shape');
    Meter.ShowClipBorder:=True;
    Check(Meter.ClipBorderStyle = vcbsRectangle, 'Legacy border visibility restores the chosen shape');
    Meter.ChannelWidths[1]:=9;
    Colors:=Default(TGuiVUChannelColors);
    Colors.ClipColor:=GuiColor(10, 20, 30);
    Meter.ChannelColors[1]:=Colors;
    Meter.ChannelCount:=1;
    Meter.ChannelCount:=2;
    Check((Meter.ChannelWidths[1] = 0) AND (Meter.ChannelColors[1].ClipColor.A = 0),
      'New channels inherit meter appearance even after resizing the channel array');
    Meter.ShowLimiter:=True;
    Meter.LimiterDecibels:=-8;
    Meter.ChannelWidth:=3E38;
    Meter.ClipSize:=3E38;
    Meter.ClipGap:=3E38;
    Meter.ClipBorderWidth:=3E38;
    Meter.ChannelBorderWidth:=3E38;
    Meter.SegmentSize:=1E-20;
    Meter.SegmentCount:=60;
    Meter.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'Extreme finite appearance dimensions fit within the horizontal meter');
    Meter.Bounds:=GuiRect(0, 0, 2, 2);
    Meter.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'Exhausted content padding restores clipping');
    Meter.Bounds:=GuiRect(0, 0, 0, 0);
    Meter.Paint(Canvas);
    Check(Canvas.ClipDepth = 0, 'Zero-size meter is safe');
  finally
    Canvas.Free;
    Meter.Free;
  end;
end;

begin
  try
    TestLevels;
    TestLimiter;
    TestGeometry;
  except
    on E: Exception do
    begin
      Writeln('FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
