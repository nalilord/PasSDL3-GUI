program MediaEditorTests;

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
    K: TGuiKeyframeEditor;
    W: TGuiWaveform;
    P, Q: TGuiPoint;
    Data: array[0..9999] of Single;
    Lo, Hi: Single;
    I: Integer;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(940, 720);
    K:=TGuiKeyframeEditor.Create;
    K.Bounds:=GuiRect(0, 0, 880, 420);
    C.Root.Add(K);
    K.AddTrack('Opacity');
    K.AddTrack('Scale');
    K.AddKey(0, 0, 0, gciLinear);
    K.AddKey(0, 5000, 1, gciHold);
    K.AddKey(0, 8500, 0.5);
    K.AddKey(1, 2000, 0.2);
    K.SelectKey(0, 1);
    W:=TGuiWaveform.Create;
    W.Bounds:=GuiRect(0, 440, 880, 200);
    C.Root.Add(W);
    C.UpdateLayout;
    Check((Abs(K.Tracks[0].Evaluate(0.25) - 0.5) < 0.001) AND (K.Tracks[0].Evaluate(0.7) = 1), 'Shared linear and hold interpolation');
    P:=K.KeyCenter(0, 1);
    Q:=K.KeyCenter(1, 0);
    Q.Y:=P.Y;
    Send(C, gekMouseDown, P);
    Send(C, gekMouseMove, Q);
    Send(C, gekMouseUp, Q);
    Check((K.KeyTime(0, 1) = 2000) AND (K.SelectedKey = 1), 'Drag a diamond to a snapped time');
    Send(C, gekKeyDown, Q, 51);
    Check(K.Tracks[0].Points[1].Interpolation = gciBezier, 'Set outgoing Bezier interpolation');
    K.MoveKey(0, 1, 9999);
    Check(K.KeyTime(0, 1) < 8500, 'Keys cannot cross neighbours');
    K.Tracks[0].MovePoint(1, 0.3, 0.9);
    Check(K.KeyTime(0, 1) = 3000, 'Curve changes reflected on key track');
    K.PlayheadTime:=4500;
    Check(Abs(K.Tracks[1].PreviewTime - 0.45) < 0.001, 'Playhead updates every curve');
    P:=K.KeyCenter(1, 0);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check((K.ActiveTrack = 1) AND K.Tracks[1].Visible AND NOT K.Tracks[0].Visible, 'Switch curve by track');
    K.Tracks[0].Free;
    Check((K.TrackCount = 1) AND (K.ActiveTrack = 0) AND (K.Tracks[0].Caption = 'Scale'), 'Keep active track when removing another');
    K.Clear;
    Check((K.TrackCount = 0) AND (K.ActiveTrack = -1) AND (K.SelectedKey = -1), 'Clearing children resets track references');
    for I:=0 to High(Data) do Data[I]:=0;
    Data[300]:=-0.875;
    Data[2900]:=1.5;
    W.SetSamples(Data, 1000);
    W.GetPeak(10, 3000, Lo, Hi);
    Check((Lo = -0.875) AND (Hi = 1), 'Peak cache preserves transients and clamps samples');
    W.GetPeak(301, 2900, Lo, Hi);
    Check((Lo = 0) AND (Hi = 0), 'Peak range excludes its endpoint');
    P:=GuiPoint(W.SampleToX(7000), 520);
    Q:=GuiPoint(W.SampleToX(3000), 520);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseMove, Q);
    Send(C, gekMouseUp, Q);
    Check((W.PlayheadTime = 7000) AND (W.SelectionStart = 3000) AND (W.SelectionEnd = 7000), 'Seek and reverse selection');
    Send(C, gekMouseDown, Q, 0, gmbRight);
    Send(C, gekMouseUp, Q, 0, gmbRight);
    Check((W.MarkerCount = 1) AND (W.Markers[0].Sample = 3000), 'Add marker at pointer');
    W.ZoomAt(Q.X, 2);
    Check((W.VisibleSamples = 5000) AND (W.XToSample(Q.X) = 3000), 'Zoom preserves sample at pointer');
    Send(C, gekMouseDown, Q, 0, gmbRight);
    Send(C, gekMouseUp, Q, 0, gmbRight);
    Check(W.MarkerCount = 0, 'Remove marker after zoom');
    W.SetSamples([], 44100);
    Check((W.VisibleSamples = 0) AND (W.Playhead = 0) AND (W.SelectionEnd = 0), 'Empty audio resets transient state');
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
