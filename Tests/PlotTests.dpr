program PlotTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI, PasSDL3.GUI.Theme, DataTestCanvas;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  P: TGuiPlot;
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
  P:=TGuiPlot.Create;
  H:=TGuiHistogram.Create;
  S:=TGuiSparkline.Create;
  C:=TDataTestCanvas.Create;
  try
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
    P.Free;
    H.Free;
    S.Free;
    C.Free;
  end;
end;

begin
  Run;
end.
