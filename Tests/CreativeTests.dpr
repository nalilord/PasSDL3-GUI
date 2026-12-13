program CreativeTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Controls;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Send(AContext: TGuiContext; AKind: TGuiEventKind; const APoint: TGuiPoint; AKey: Integer = 0;
  AButton: TGuiMouseButton = gmbLeft; AClicks: Integer = 1);
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=AKind;
  E.Position:=APoint;
  E.KeyCode:=AKey;
  E.Delta:=GuiPoint(0, AKey);
  E.Button:=AButton;
  E.Clicks:=AClicks;
  AContext.ProcessEvent(E);
end;

procedure Run;
var C: TGuiContext;
    Pad: TGuiXYPad;
    Pan: TGuiPanControl;
    Wheel: TGuiColorWheel;
    G: TGuiGradientEditor;
    R: TGuiRect;
    P: TGuiPoint;
    Col: TGuiColor;
    procedure Click(const Point: TGuiPoint; Clicks: Integer = 1);
    begin
      Send(C, gekMouseDown, Point, 0, gmbLeft, Clicks);
      Send(C, gekMouseUp, Point);
    end;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(960, 650);
    Pad:=TGuiXYPad.Create;
    Pad.SnapEnabled:=True;
    Pad.GridDivisions:=4;
    C.Root.Add(Pad);
    Pan:=TGuiPanControl.Create;
    Pan.Bounds:=GuiRect(0, 270, 320, 44);
    C.Root.Add(Pan);
    Wheel:=TGuiColorWheel.Create;
    Wheel.Bounds:=GuiRect(320, 0, 240, 272);
    C.Root.Add(Wheel);
    G:=TGuiGradientEditor.Create;
    G.Bounds:=GuiRect(12, 340, 620, 160);
    C.Root.Add(G);
    C.UpdateLayout;
    R:=Pad.PadRect;
    P:=GuiPoint(R.Left + R.Width * 0.3, R.Top + R.Height * 0.22);
    Click(P);
    Check((Pad.Value.X = 0.25) AND (Pad.Value.Y = 0.75), 'Two axis snapping');
    Send(C, gekMouseDown, P);
    Send(C, gekMouseMove, GuiPoint(-20, -40));
    Check((Pad.Value.X = 0) AND (Pad.Value.Y = 1), 'Drag outside clamps');
    Send(C, gekKeyDown, P, 27);
    Send(C, gekMouseUp, P);
    Check(Pad.Value.X = 0.25, 'Escape restores previous position');
    Click(P, 2);
    Check(Pad.Value.X = 0.5, 'Double click restores default');
    Pad.Value:=GuiPoint(0.52, 0.62);
    Send(C, gekKeyDown, P, $4000004F);
    Check((Pad.Value.X = 0.75) AND (Pad.Value.Y = 0.5), 'Arrow keys rejoin the XY grid');
    R:=Pan.TrackRect;
    Click(GuiPoint(R.Left + R.Width, R.Top + 16));
    Check(Pan.Value = 1, 'Full right pan');
    Click(GuiPoint(R.Left + R.Width / 2 + 3, R.Top + 16));
    Check(Pan.Value = 0, 'Pan centre detent');
    Send(C, gekKeyDown, P, $40000050);
    Check(Pan.Value < 0, 'Keyboard balance');
    Wheel.SetHSL(0, 1, 0.5);
    Check((Wheel.SelectedColor.R = 255) AND (Wheel.SelectedColor.G = 0), 'HSL to red');
    P:=Wheel.Puck;
    Wheel.Reset;
    Click(P);
    Check(Wheel.Saturation > 0.99, 'Pick outer colour');
    Wheel.SelectedColor:=GuiColor(37, 203, 121);
    Col:=Wheel.SelectedColor;
    Check((Abs(Col.R - 37) <= 1) AND (Abs(Col.G - 203) <= 1) AND (Abs(Col.B - 121) <= 1), 'RGB wheel round trip');
    R:=Wheel.LuminanceRect;
    Click(GuiPoint(R.Left + R.Width * 0.25, R.Top + 5));
    Check(Abs(Wheel.Luminance - 0.25) < 0.001, 'Set luminance independently');
    Click(Wheel.Center, 2);
    Check((Wheel.Saturation = 0) AND (Wheel.Luminance = 0.5), 'Neutral reset');
    G.AddColor(0, GuiColor(255, 0, 0));
    G.AddColor(1, GuiColor(0, 0, 255));
    G.AddOpacity(0, 0);
    Col:=G.Evaluate(0.5);
    Check((Abs(Col.R - 128) <= 1) AND (Abs(Col.B - 128) <= 1) AND (Abs(Col.A - 128) <= 1), 'Independent colour and opacity');
    G.AddOpacity(0.5, 192, ggmHold);
    Check((G.Evaluate(0.8).A = 192) AND (G.Evaluate(1).A = 255), 'Hold interpolation and final endpoint');
    G.OpacityEditor.Value:=157;
    Check(G.Evaluate(0.5).A = 157, 'Opacity editor updates stop');
    G.AddColor(0.5, GuiColor(0, 255, 0));
    P:=G.StopCenter(gglColor, 1);
    Send(C, gekMouseDown, P);
    P.X:=P.X + G.BarRect.Width * 0.25;
    Send(C, gekMouseMove, P);
    Send(C, gekMouseUp, P);
    Check(Abs(G.Stops[gglColor, 1].Position - 0.75) < 0.001, 'Drag intermediate colour stop');
    G.ColorEditor.SelectedColor:=GuiColor(200, 150, 100);
    Check(G.Evaluate(0.75).G = 150, 'Colour editor updates stop');
    G.SetInterpolation(ggmSmooth);
    Check(G.Evaluate(0.8125).G > 120, 'Smooth easing');
    Send(C, gekKeyDown, P, 127);
    Check((G.Counts[gglColor] = 2) AND NOT G.DeleteSelected, 'Delete interior stop and preserve endpoint');
    Click(P, 2);
    Check(G.Counts[gglColor] = 3, 'Double-click adds colour stop');
    G.MoveSelected(1);
    G.AddColor(1, GuiColor(18, 83, 91));
    Check((G.Counts[gglColor] = 3) AND (G.Evaluate(1).R = 18), 'Edit the endpoint beside a clamped interior stop');
    G.Reset;
    Check((G.Counts[gglOpacity] = 2) AND (G.Evaluate(0).A = 255), 'Reset gradient');
  finally
    C.Free;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
