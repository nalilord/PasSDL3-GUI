program CurveTests;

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
    Graph: TGuiCurveEditor;
    P, Q, Start: TGuiPoint;
    I: Integer;
  function At(X, Y: Single): TGuiPoint;
  begin
    Result:=Graph.CurveToScreen(GuiPoint(X, Y));
  end;
  procedure Drag(const A, B: TGuiPoint);
  begin
    Send(C, gekMouseDown, A);
    Send(C, gekMouseMove, B);
    Send(C, gekMouseUp, B);
  end;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(900, 600);
    Graph:=TGuiCurveEditor.Create;
    Graph.Bounds:=GuiRect(22, 38, 600, 400);
    C.Root.Add(Graph);
    C.UpdateLayout;
    Check(Graph.Evaluate(0.7) = 0, 'Empty curve');
    Graph.AddPoint(1, 1);
    Graph.AddPoint(0, 0);
    Check((Graph.Count = 2) AND (Graph.AddPoint(0, 1) = -1), 'Sort points and reject duplicate time');
    Graph.SetInterpolation(0, gciHold);
    Check((Graph.Evaluate(0.99) = 0) AND (Graph.Evaluate(1) = 1), 'Hold changes exactly at the key');
    Graph.SetInterpolation(0, gciLinear);
    Check(Graph.Evaluate(0.25) = 0.25, 'Linear interpolation');
    Graph.SetInterpolation(0, gciBezier);
    Graph.SetTangent(0, False, GuiPoint(0.25, 1));
    Graph.SetTangent(1, True, GuiPoint(0.5, 1));
    Check(Abs(Graph.Evaluate(0.40625) - 0.875) < 0.00001, 'Bezier interpolation solves non-uniform time');
    Graph.SnapEnabled:=True;
    P:=At(0.48, 0.52);
    Send(C, gekMouseDown, P, 0, gmbLeft, 2);
    Send(C, gekMouseUp, P);
    I:=Graph.SelectedIndex;
    Check((Graph.Count = 3) AND (I = 1) AND (Graph.Points[I].Position.X = 0.5), 'Double click inserts a snapped point in order');
    Drag(At(0.5, 0.5), At(0.59, 0.36));
    Check(Abs(Graph.Points[I].Position.Y - 0.4) < 0.001, 'Drag snaps value');
    Drag(Graph.CurveToScreen(Graph.Points[I].Incoming), At(0.5, 0.31));
    Drag(Graph.CurveToScreen(Graph.Points[I].Outgoing), At(0.74, 0.63));
    Check((Abs(Graph.Points[I].Incoming.Y - 0.31) < 0.001) AND (Abs(Graph.Points[I].Outgoing.X - 0.74) < 0.001),
      'Both tangent handles drag independently of grid');
    Start:=Graph.Points[I].Position;
    Send(C, gekMouseDown, Graph.CurveToScreen(Start));
    Send(C, gekMouseMove, At(0.1, 0.98));
    Send(C, gekKeyDown, P, 27);
    Send(C, gekMouseUp, P);
    Check((Graph.Points[I].Position.X = Start.X) AND (Abs(Graph.Points[I].Incoming.Y - 0.31) < 0.001), 'Escape restores point and handles');
    P:=At(0.33, 0.34);
    Send(C, gekMouseWheel, P, 1);
    Q:=Graph.ScreenToCurve(P);
    Check((Graph.Zoom > 1) AND (Abs(Q.X - 0.33) < 0.001) AND (Abs(Q.Y - 0.34) < 0.001), 'Zoom preserves pointer time and value');
    Send(C, gekMouseDown, P, 0, gmbMiddle);
    Send(C, gekMouseMove, GuiPoint(P.X + 28, P.Y - 15), 0, gmbMiddle);
    Send(C, gekMouseUp, P, 0, gmbMiddle);
    Check(Abs(At(0.33, 0.34).X - P.X - 28) < 0.001, 'Pan after zoom');
    Send(C, gekKeyDown, P, $4000004A);
    Send(C, gekKeyDown, P, 127);
    Check((Graph.Zoom = 1) AND (Graph.Count = 2), 'Reset view and delete selected point');
    Graph.MovePoint(0, 1, 0);
    Check(Graph.Points[0].Position.X < Graph.Points[1].Position.X, 'Keys cannot cross');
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
