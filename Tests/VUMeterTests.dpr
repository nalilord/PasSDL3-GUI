program VUMeterTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Charts;

type
  TClockMeter = class(TGuiVUMeter)
  private
    FTicks: UInt64;
  protected
    function AnimationTime: UInt64; override;
  public
    property Ticks: UInt64 read FTicks write FTicks;
  end;

  TMeterCanvas = class(TGuiCanvas)
  private
    FFillCount, FClipDepth: Integer;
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
    for I:=0 to 15 do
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
    TestGeometry;
  except
    on E: Exception do
    begin
      Writeln('FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
