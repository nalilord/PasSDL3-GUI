unit TestLab.VectorAnimation;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

type
  TVectorDemo = class(TGuiTransparentPanel)
  private
    FMark: TGuiVectorAnimation;
    FPalette: TGuiSegmentedButton;
    FScale, FTime: TGuiSlider;
    FScaleLabel, FClock: TGuiLabel;
    FLight: TGuiCheckBox;
    FPlay, FReplay, FSweep: TGuiButton;
    procedure BuildLayers;
    procedure Changed(Sender: TGuiControl);
    procedure Seek(Sender: TGuiControl);
    procedure Toggle(Sender: TGuiControl);
    procedure Replay(Sender: TGuiControl);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Restart;
    procedure Sync;
    property Mark: TGuiVectorAnimation read FMark;
    property PlayButton: TGuiButton read FPlay;
    property ReplayButton: TGuiButton read FReplay;
    property Timeline: TGuiSlider read FTime;
    property SizeSlider: TGuiSlider read FScale;
    property RepeatLight: TGuiCheckBox read FLight;
    property Palette: TGuiSegmentedButton read FPalette;
    property SweepButton: TGuiButton read FSweep;
  end;

implementation

const
  StageWidth = 614;
  StageHeight = 406;
  Intro = 1000;
  Period = 2000;

type
  TDemoClass = class of TGuiControl;

constructor TVectorDemo.Create;
var
  Panel: TGuiPanel;

  function Place(AClass: TDemoClass; AParent: TGuiControl; const AText: String; X, Y, W, H: Integer): TGuiControl;
  begin
    Result:=AClass.Create;
    AParent.Add(Result);
    Result.Bounds:=GuiRect(X, Y, W, H);
    Result.Name:='Vector ' + AText;
    Result.Caption:=AText;
    Result.FontName:='inspector';
  end;

  procedure Heading(const S: String; Y: Integer);
  var LabelControl: TGuiControl;
  begin
    LabelControl:=Place(TGuiLabel, Panel, S, 20, Y, 282, 20);
    LabelControl.FontName:='lab-caption';
    LabelControl.StyleClass:='Muted';
  end;

  function Bookmark(const S: String; Y, Time: Integer): TGuiButton;
  begin
    Result:=TGuiButton(Place(TGuiButton, Panel, S + '     /     ' + IntToStr(Time) + ' ms', 20, Y, 300, 32));
    Result.Tag:=Time;
    Result.OnClick:=Seek;
  end;

begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 510);
  FMark:=TGuiVectorAnimation.Create;
  Add(FMark);
  FMark.Name:='Layered tiles';
  FMark.ViewBox:=GuiRect(-70, -70, 140, 140);
  FMark.LoopStart:=Intro;
  Panel:=TGuiPanel(Place(TGuiPanel, Self, '', 632, 0, 340, StageHeight));
  Panel.Name:='Animation settings';
  Heading('PALETTE', 16);
  FPalette:=TGuiSegmentedButton(Place(TGuiSegmentedButton, Panel, '', 20, 42, 300, 32));
  FPalette.Name:='Vector palette';
  FPalette.AddItem('Ocean');
  FPalette.AddItem('Sunset');
  FPalette.AddItem('Ice');
  FPalette.SelectedIndex:=0;
  FPalette.OnChange:=Changed;
  Heading('PREVIEW SIZE', 96);
  FScaleLabel:=TGuiLabel(Place(TGuiLabel, Panel, '', 218, 96, 102, 20));
  FScaleLabel.TextHorizontalAlign:=ghtaRight;
  FScaleLabel.FontName:='lab-output';
  FScale:=TGuiSlider(Place(TGuiSlider, Panel, 'Preview size', 16, 120, 308, 32));
  FScale.MinValue:=16;
  FScale.Value:=78;
  FScale.OnChange:=Changed;
  FLight:=TGuiCheckBox(Place(TGuiCheckBox, Panel, 'Repeat light sweep', 20, 164, 300, 30));
  FLight.Checked:=True;
  FLight.OnChange:=Changed;
  Heading('JUMP TO FRAME', 218);
  Bookmark('Entrance', 250, 320);
  Bookmark('Assembled', 300, 900);
  FSweep:=Bookmark('Light sweep', 350, 1650);
  FReplay:=TGuiButton(Place(TGuiButton, Self, 'Replay', 0, 434, 90, 34));
  FReplay.OnClick:=Replay;
  FPlay:=TGuiButton(Place(TGuiButton, Self, 'Pause', 100, 434, 90, 34));
  FPlay.StyleClass:='Primary';
  FPlay.OnClick:=Toggle;
  FTime:=TGuiSlider(Place(TGuiSlider, Self, 'Animation time', 208, 434, 642, 34));
  FTime.MaxValue:=Intro + Period;
  FTime.StepSize:=10;
  FTime.OnMoved:=Seek;
  FClock:=TGuiLabel(Place(TGuiLabel, Self, '', 856, 434, 114, 34));
  FClock.FontName:='lab-output';
  FClock.TextHorizontalAlign:=ghtaRight;
  Place(TGuiLabel, Self, 'Drag the timeline to pause and inspect a frame. Play resumes from that point.', 0, 480, 960, 24).StyleClass:='Muted';
  BuildLayers;
  Changed(FScale);
  Changed(FLight);
  Restart;
end;

procedure TVectorDemo.BuildLayers;
const
  Colors: array[0..2, 0..3] of Cardinal = (
    ($64F6D4, $18BBC7, $4D86FF, $8963F4),
    ($FFDF87, $FF9054, $FF5078, $AC56E2),
    ($F2FDFF, $91DEFF, $529FE3, $596BBF));
var
  Row: Integer;

  function Swatch(Index: Integer): TGuiColor;
  var V: Cardinal;
  begin
    V:=Colors[Row, Index];
    Result:=GuiColor(V SHR 16, (V SHR 8) AND 255, V AND 255);
  end;

  procedure Tile(Index, Y, FromX, FromY, Delay: Integer);
  var
    A, B, C, D, E, F, G, Offset: TGuiPoint;
    Top, Side: TGuiColor;
    Layer: TGuiVectorLayer;
  begin
    A:=GuiPoint(0, Y - 21);
    B:=GuiPoint(40, Y);
    C:=GuiPoint(0, Y + 21);
    D:=GuiPoint(-40, Y);
    E:=GuiPoint(40, Y + 7);
    F:=GuiPoint(0, Y + 28);
    G:=GuiPoint(-40, Y + 7);
    Offset:=GuiPoint(FromX, FromY);
    Top:=Swatch(Index);
    Side:=GuiMixColor(Swatch(Index + 1), GuiColor(14, 21, 58), 0.30);
    Layer:=FMark.AddPolygon([D, C, F, G], Top);
    Layer.EndColor:=Side;
    Layer.EnterFrom(Offset, Delay, 560, 0, 0.055);
    Layer:=FMark.AddPolygon([C, B, E, F], Side);
    Layer.EndColor:=GuiMixColor(Side, GuiColor(10, 15, 44), 0.38);
    Layer.EnterFrom(Offset, Delay, 560, 0, 0.055);
    Layer:=FMark.AddPolygon([A, B, C, D], Top);
    Layer.EndColor:=Swatch(Index + 1);
    Layer.EnterFrom(Offset, Delay, 560, 0, 0.055);
  end;

begin
  FMark.ClearLayers;
  Row:=FPalette.SelectedIndex;
  Tile(2, 17, -29, 21, 0);
  Tile(1, -3, 29, 0, 140);
  Tile(0, -23, 0, -25, 280);
  FMark.AddLightPass(80, 1200, GuiPoint(-55, 0), GuiPoint(55, 0), GuiPoint(1, 0.42), 16, 48, 0.68, Swatch(1), True);
end;

procedure TVectorDemo.Changed(Sender: TGuiControl);
var
  Size: Integer;
  Time: UInt64;
begin
  if Sender = FPalette then
  begin
    if FPalette.SelectedIndex < 0 then Exit;
    Time:=FMark.Position;
    BuildLayers;
    FMark.Position:=Time;
  end
  else if Sender = FScale then
  begin
    Size:=Round(3.9 * FScale.Value);
    FScaleLabel.Caption:=IntToStr(Round(FScale.Value)) + '%';
    FMark.Bounds:=GuiRect((StageWidth - Size) DIV 2, (StageHeight - Size) DIV 2, Size, Size);
  end
  else if Sender = FLight then
  begin
    FSweep.Enabled:=FLight.Checked;
    if FLight.Checked then FMark.LoopDuration:=Period else FMark.LoopDuration:=0;
  end;
end;

procedure TVectorDemo.Sync;
var T: UInt64;
begin
  T:=FMark.Position;
  if T > Intro + Period then T:=Intro + (T - Intro) MOD Period;
  if NOT FTime.Pressed then FTime.Value:=T;
  FClock.Caption:=IntToStr(Integer(T)) + ' ms';
  if FMark.Playing then FPlay.Caption:='Pause' else FPlay.Caption:='Play';
end;

procedure TVectorDemo.Seek(Sender: TGuiControl);
begin
  FMark.Playing:=False;
  if Sender = FTime then FMark.Position:=Round(FTime.Value) else FMark.Position:=Sender.Tag;
  Sync;
end;

procedure TVectorDemo.Toggle(Sender: TGuiControl);
begin
  FMark.Playing:=NOT FMark.Playing;
  Sync;
end;

procedure TVectorDemo.Replay(Sender: TGuiControl);
begin
  Restart;
end;

procedure TVectorDemo.Restart;
begin
  FMark.Restart;
  Sync;
end;

procedure TVectorDemo.PaintSelf(ACanvas: TGuiCanvas);
var
  X, Y, I, J: Integer;
  R: TGuiRect;
  C: TGuiColor;
begin
  R:=AbsoluteBounds;
  X:=Round(R.Left);
  Y:=Round(R.Top);
  ACanvas.FillRoundedGradient(GuiRect(X, Y, StageWidth, StageHeight), 6, GuiColor(26, 34, 52), GuiColor(12, 17, 30));
  C:=GuiColor(55, 68, 89);
  for I:=-12 to 12 do
    for J:=-7 to 7 do
      ACanvas.FillRect(GuiRect(X + StageWidth DIV 2 + I * 24, Y + StageHeight DIV 2 + J * 24, 1, 1), C);
  ACanvas.FontName:='lab-caption';
  C:=GuiColor(162, 181, 207);
  ACanvas.DrawText('VECTOR PREVIEW', GuiRect(X + 18, Y + 8, 200, 22), C);
  ACanvas.DrawText('9 layers', GuiRect(X + StageWidth - 120, Y + 8, 102, 22), C, ghtaRight);
end;

end.
