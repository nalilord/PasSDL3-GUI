program NodeTests;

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
    Graph, Other: TGuiNodeEditor;
    A, B, D, Foreign: TGuiGraphNode;
    P, Q, Start: TGuiPoint;
    Color: TGuiColor;
    E: TGuiEvent;
  procedure Drag(const FromPoint, ToPoint: TGuiPoint);
  begin
    Send(C, gekMouseDown, FromPoint);
    Send(C, gekMouseMove, ToPoint);
    Send(C, gekMouseUp, ToPoint);
  end;
begin
  C:=TGuiContext.Create;
  Other:=TGuiNodeEditor.Create;
  try
    C.Resize(1100, 620);
    Graph:=TGuiNodeEditor.Create;
    Graph.Bounds:=GuiRect(30, 30, 980, 510);
    C.Root.Add(Graph);
    C.UpdateLayout;
    Color:=GuiColor(55, 188, 208);
    A:=Graph.AddNode('Source', 60, 90);
    A.AddOutput('Audio', 'audio', Color);
    A.AddInput('In', 'audio', Color);
    B:=Graph.AddNode('Mixer', 396, 150);
    B.AddInput('Audio', 'audio', Color);
    B.AddInput('Control', 'level', Color);
    B.AddOutput('Aux', 'audio', Color);
    D:=Graph.AddNode('Monitor', 720, 128);
    D.AddInput('Main', 'audio', Color);
    Foreign:=Other.AddNode('Outside', 0, 0);
    Foreign.AddInput('Audio', 'audio', Color);
    Check(NOT Graph.Connect(A, 0, Foreign, 0) AND NOT Graph.Connect(A, 0, A, 0) AND NOT Graph.CanConnect(A, 1, D, 0),
      'Reject foreign, self and invalid sockets');
    P:=Graph.SocketPosition(A, False, 0);
    Q:=Graph.SocketPosition(B, True, 0);
    Drag(P, Graph.SocketPosition(B, True, 1));
    Drag(P, Graph.SocketPosition(B, False, 0));
    Check(Graph.LinkCount = 0, 'Reject incompatible types and same-direction drag');
    Drag(Q, P);
    Check((Graph.LinkCount = 1) AND (Graph.Links[0].Source = A) AND (Graph.Links[0].Target = B), 'Connect starting at input');
    Check(NOT Graph.Connect(A, 0, B, 0) AND Graph.Connect(A, 0, D, 0) AND NOT Graph.Connect(B, 0, D, 0),
      'Allow output fan-out and reject duplicate or occupied inputs');
    Send(C, gekMouseDown, Q, 0, gmbRight);
    Send(C, gekMouseUp, Q, 0, gmbRight);
    Check((Graph.LinkCount = 1) AND (Graph.Links[0].Target = D), 'Right click disconnects only that input');
    Send(C, gekMouseDown, P);
    Send(C, gekMouseMove, Q);
    Send(C, gekKeyDown, Q, 27);
    Send(C, gekMouseUp, Q);
    Check(Graph.LinkCount = 1, 'Cancel a connection preview');
    Drag(P, Q);
    Check(Graph.LinkCount = 2, 'Drag output to input');
    P:=Graph.GraphToScreen(GuiPoint(105, 105));
    Q:=Graph.GraphToScreen(GuiPoint(420, 160));
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Position:=Q;
    E.Button:=gmbLeft;
    E.Modifiers:=[gemCtrl];
    C.ProcessEvent(E);
    Send(C, gekMouseUp, Q);
    Check(Graph.SelectionCount = 2, 'Ctrl-click extends selection');
    E.Kind:=gekKeyDown;
    E.KeyCode:=103;
    E.Handled:=False;
    C.ProcessEvent(E);
    Check((A.Group > 0) AND (A.Group = B.Group) AND (D.Group = 0), 'Ctrl+G groups selected nodes');
    Graph.ClearSelection;
    Drag(P, GuiPoint(P.X + 32, P.Y + 12));
    Check((A.Position.X = 92) AND (B.Position.X = 428) AND (D.Position.X = 720), 'Drag grouped nodes together');
    Start:=A.Position;
    P:=Graph.GraphToScreen(GuiPoint(132, 112));
    Send(C, gekMouseDown, P);
    Send(C, gekMouseMove, GuiPoint(P.X + 150, P.Y));
    C.CancelInput;
    Check((A.Position.X = Start.X) AND (B.Position.X = 428), 'Capture loss restores group');
    Graph.UngroupSelected;
    Check((A.Group = 0) AND (B.Group = 0), 'Ungroup selection');
    Send(C, gekMouseWheel, P, 1);
    Check((Graph.Zoom > 1) AND (Abs(Graph.ScreenToGraph(P).X - 132) < 0.001), 'Cursor anchored zoom');
    Send(C, gekMouseDown, P, 0, gmbMiddle);
    Send(C, gekMouseMove, GuiPoint(P.X + 30, P.Y + 4), 0, gmbMiddle);
    Send(C, gekMouseUp, P, 0, gmbMiddle);
    Check(Abs(Graph.GraphToScreen(GuiPoint(132, 112)).X - P.X - 30) < 0.001, 'Pan graph at zoom');
    Graph.ResetView;
    Graph.Disconnect(0);
    Graph.DeleteNode(B);
    Check((Graph.NodeCount = 2) AND (Graph.LinkCount = 0), 'Node deletion removes incident links');
    Graph.ClearGraph;
    Check((Graph.NodeCount = 0) AND (Graph.SelectionCount = 0), 'Clear resets graph');
  finally
    Other.Free;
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
