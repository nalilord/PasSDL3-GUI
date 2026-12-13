unit TestLab.Plots;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI;

type
  TPlotDemo = class(TGuiPanel)
  private
    FLines: TGuiPlot;
    FLevels: TGuiHistogram;
    FTrend: TGuiSparkline;
    FLast: UInt64;
    FFrame, FMode: Integer;
    procedure Append;
    procedure Distribution;
    procedure ChangeMode(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure Tick(ANow: UInt64);
    function Exercise: Boolean;
  end;

implementation

constructor TPlotDemo.Create;
var
  Rows: TGuiScrollBox;
  Trend: TGuiSparkline;
  Change: TGuiButton;
  I, J: Integer;
  procedure Title(AParent: TGuiControl; const S: String; X, Y, W: Integer);
  var L: TGuiLabel;
  begin
    L:=TGuiLabel.Create;
    AParent.Add(L);
    L.Bounds:=GuiRect(X, Y, W, 26);
    L.Caption:=S;
  end;
begin
  inherited;
  Bounds:=GuiRect(18, 1272, 962, 418);
  Title(Self, 'Frame time   /   ms', 18, 12, 210);
  Title(Self, 'RGB distribution', 510, 12, 178);
  Change:=TGuiButton.Create;
  Add(Change);
  Change.Caption:='Channels / Constant / Empty';
  Change.Bounds:=GuiRect(702, 10, 242, 30);
  Change.OnClick:=ChangeMode;
  FLines:=TGuiPlot.Create;
  Add(FLines);
  FLines.Bounds:=GuiRect(18, 50, 474, 202);
  FLines.History:=128;
  FLines.AddSeries('Render', GuiColor(76, 195, 244));
  FLines.AddSeries('Layout', GuiColor(255, 184, 96));
  FLines.SetRange(0, 20);
  FLevels:=TGuiHistogram.Create;
  Add(FLevels);
  FLevels.Bounds:=GuiRect(510, 50, 434, 202);
  FLevels.AddSeries('Red', GuiColor(245, 91, 114));
  FLevels.AddSeries('Green', GuiColor(88, 225, 141));
  FLevels.AddSeries('Blue', GuiColor(80, 146, 248));
  Distribution;
  Title(Self, 'Budget used', 20, 280, 164);
  Title(Self, 'Hover a sample or use Left / Right to inspect.', 20, 338, 468);
  FTrend:=TGuiSparkline.Create;
  Add(FTrend);
  FTrend.Bounds:=GuiRect(168, 274, 316, 44);
  FTrend.History:=90;
  for I:=1 to 128 do Append;
  Rows:=TGuiScrollBox.Create;
  Add(Rows);
  Rows.Bounds:=GuiRect(510, 268, 434, 132);
  for I:=0 to 8 do
  begin
    Title(Rows, 'Worker ' + IntToStr(I + 1), 14, I * 40 + 7, 120);
    Trend:=TGuiSparkline.Create;
    Rows.Add(Trend);
    Trend.Bounds:=GuiRect(148, I * 40 + 6, 248, 28);
    Trend.AddSeries('', GuiColor(88, 216, 179));
    Trend.Enabled:=I <> 3;
    for J:=0 to 63 do Trend.PushFrame([Sin(J * 0.28 + I) + Cos(J * 0.42 - I) + 0.4 * Sin(J * 2.4)]);
  end;
end;

procedure TPlotDemo.Append;
var A, B: TGuiFloat;
begin
  Inc(FFrame);
  A:=10 + 3 * Sin(FFrame * 0.14) + 2 * Cos(FFrame * 0.25) + Sin(FFrame * 2.1);
  B:=4 + 1.5 * Sin(FFrame * 0.22) + Cos(FFrame * 1.16);
  FLines.PushFrame([A, B]);
  FTrend.PushFrame([A + B]);
end;

procedure TPlotDemo.Distribution;
var I, J: Integer;
    Bins: array[0..63] of TGuiFloat;
begin
  FLevels.ClearSamples;
  if FMode = 2 then Exit;
  for I:=0 to 2 do
    if FMode = 1 then FLevels.SetDistribution([0.5, 0.5, 0.5], 64, 0, 1, I)
    else
    begin
      for J:=0 to 63 do
        Bins[J]:=Round((100 + 14 * Sin(J * 2.8 + I)) * Exp(-Sqr((J - 16 - I * 14) / 12)));
      FLevels.SetSamples(Bins, I);
    end;
end;

procedure TPlotDemo.ChangeMode(Sender: TGuiControl);
begin
  FMode:=(FMode + 1) MOD 3;
  Distribution;
end;

procedure TPlotDemo.Tick(ANow: UInt64);
begin
  if (ANow - FLast < 90) OR (FLines.CursorIndex >= 0) then Exit;
  FLast:=ANow;
  Append;
end;

function TPlotDemo.Exercise: Boolean;
begin
  Append;
  FLines.CursorIndex:=42;
  Result:=(FLines.SampleCount[0] = 128) AND (FTrend.SampleCount[0] = 90);
  FMode:=1;
  Distribution;
  Result:=Result AND (FLevels.Samples[1, 32] = 3);
  ChangeMode(nil);
  Result:=Result AND (FLevels.SampleCount[0] = 0);
  ChangeMode(nil);
  FLines.CursorIndex:=-1;
end;

end.
