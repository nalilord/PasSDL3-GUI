unit PasSDL3.GUI.Controls.Nodes;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Graph;

type
  TGuiNodeEditor = class;
  TGuiNodeSocket = record
  private
    FCaption, FDataType: String;
    FColor: TGuiColor;
  public
    property Caption: String read FCaption;
    property DataType: String read FDataType;
    property Color: TGuiColor read FColor;
  end;

  TGuiGraphNode = class
  private
    FOwner: TGuiNodeEditor;
    FCaption: String;
    FPosition, FStart: TGuiPoint;
    FInputs, FOutputs: array of TGuiNodeSocket;
    FGroup: Integer;
    FSelected: Boolean;
    function GetInputCount: Integer;
    function GetOutputCount: Integer;
    function GetInput(AIndex: Integer): TGuiNodeSocket;
    function GetOutput(AIndex: Integer): TGuiNodeSocket;
    procedure SetPosition(const AValue: TGuiPoint);
    procedure SetSelected(AValue: Boolean);
  public
    function AddInput(const ACaption, ADataType: String; const AColor: TGuiColor): Integer;
    function AddOutput(const ACaption, ADataType: String; const AColor: TGuiColor): Integer;
    property Caption: String read FCaption write FCaption;
    property Position: TGuiPoint read FPosition write SetPosition;
    property Group: Integer read FGroup;
    property Selected: Boolean read FSelected write SetSelected;
    property InputCount: Integer read GetInputCount;
    property OutputCount: Integer read GetOutputCount;
    property Inputs[AIndex: Integer]: TGuiNodeSocket read GetInput;
    property Outputs[AIndex: Integer]: TGuiNodeSocket read GetOutput;
  end;

  TGuiNodeLink = record
  private
    FSource, FTarget: TGuiGraphNode;
    FOutput, FInput: Integer;
  public
    property Source: TGuiGraphNode read FSource;
    property Target: TGuiGraphNode read FTarget;
    property OutputIndex: Integer read FOutput;
    property InputIndex: Integer read FInput;
  end;

  TGuiNodeEditor = class(TGuiControl)
  private type
    TDrag = (ndNone, ndPan, ndMove, ndConnect);
    TPort = record
      FNode: TGuiGraphNode;
      FIndex: Integer;
      FInput: Boolean;
    end;
  private
    FNodes: array of TGuiGraphNode;
    FLinks: array of TGuiNodeLink;
    FView, FStartView: TGuiGraphView;
    FNextGroup: Integer;
    FDrag: TDrag;
    FOrigin, FPointer: TGuiPoint;
    FPort: TPort;
    FOnChange, FOnSelect: TGuiNotifyEvent;
    FGridSize: Integer;
    FShowGrid: Boolean;
    function GetNodeCount: Integer;
    function GetLinkCount: Integer;
    function GetSelectionCount: Integer;
    function GetNode(AIndex: Integer): TGuiGraphNode;
    function GetLink(AIndex: Integer): TGuiNodeLink;
    function GetZoom: TGuiFloat;
    procedure SetGridSize(AValue: Integer);
    function IndexOf(ANode: TGuiGraphNode): Integer;
    function NodeAt(const APosition: TGuiPoint): TGuiGraphNode;
    function PortAt(const APosition: TGuiPoint; out APort: TPort): Boolean;
    function LinkFor(const A, B: TPort; out ALink: TGuiNodeLink): Boolean;
    function GroupBounds(AGroup: Integer): TGuiRect;
    procedure Changed;
    procedure SelectionChanged;
    procedure RemoveLink(AIndex: Integer);
    procedure RemoveNode(AIndex: Integer);
    procedure StartDrag(const AEvent: TGuiEvent);
    procedure DragTo(const APosition: TGuiPoint);
    procedure EndDrag(const APosition: TGuiPoint);
    procedure CancelDrag;
    procedure DrawGrid(ACanvas: TGuiCanvas);
    procedure DrawGroups(ACanvas: TGuiCanvas);
    procedure DrawNode(ACanvas: TGuiCanvas; ANode: TGuiGraphNode);
    procedure DrawWire(ACanvas: TGuiCanvas; const A, B: TGuiPoint; const AColor: TGuiColor);
    procedure DrawPreview(ACanvas: TGuiCanvas);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddNode(const ACaption: String; X, Y: TGuiFloat): TGuiGraphNode;
    procedure DeleteNode(ANode: TGuiGraphNode);
    procedure ClearGraph;
    function CanConnect(ASource: TGuiGraphNode; AOutput: Integer; ATarget: TGuiGraphNode; AInput: Integer): Boolean;
    function Connect(ASource: TGuiGraphNode; AOutput: Integer; ATarget: TGuiGraphNode; AInput: Integer): Boolean;
    procedure Disconnect(AIndex: Integer);
    procedure ClearSelection;
    procedure GroupSelected;
    procedure UngroupSelected;
    procedure DeleteSelected;
    function GraphToScreen(const APoint: TGuiPoint): TGuiPoint;
    function ScreenToGraph(const APoint: TGuiPoint): TGuiPoint;
    function NodeRect(ANode: TGuiGraphNode): TGuiRect;
    function SocketPosition(ANode: TGuiGraphNode; AInput: Boolean; AIndex: Integer): TGuiPoint;
    procedure ResetView;
    procedure ZoomAt(const APosition: TGuiPoint; AFactor: TGuiFloat);
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Nodes[AIndex: Integer]: TGuiGraphNode read GetNode;
    property NodeCount: Integer read GetNodeCount;
    property Links[AIndex: Integer]: TGuiNodeLink read GetLink;
    property LinkCount: Integer read GetLinkCount;
    property SelectionCount: Integer read GetSelectionCount;
    property Zoom: TGuiFloat read GetZoom;
    property GridSize: Integer read FGridSize write SetGridSize;
    property ShowGrid: Boolean read FShowGrid write FShowGrid;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

implementation

uses Math, SysUtils;

const
  NODE_WIDTH = 172;
  TITLE_HEIGHT = 32;
  SOCKET_HEIGHT = 28;

procedure CheckIndex(AIndex, ACount: Integer);
begin
  if (AIndex < 0) OR (AIndex >= ACount) then raise ERangeError.Create('Invalid graph index');
end;

procedure CheckPosition(X, Y: TGuiFloat);
begin
  if IsNan(X) OR IsNan(Y) OR IsInfinite(X) OR IsInfinite(Y) OR (Abs(X) > 1000000) OR (Abs(Y) > 1000000) then
    raise EArgumentException.Create('Invalid node coordinates');
end;

function MakeSocket(const ACaption, ADataType: String; const AColor: TGuiColor): TGuiNodeSocket;
begin
  if Trim(ADataType) = '' then raise EArgumentException.Create('A socket requires a type');
  Result.FCaption:=ACaption;
  Result.FDataType:=ADataType;
  Result.FColor:=AColor;
end;

function TGuiGraphNode.GetInputCount: Integer;
begin
  Result:=Length(FInputs);
end;

function TGuiGraphNode.GetOutputCount: Integer;
begin
  Result:=Length(FOutputs);
end;

function TGuiGraphNode.GetInput(AIndex: Integer): TGuiNodeSocket;
begin
  CheckIndex(AIndex, InputCount);
  Result:=FInputs[AIndex];
end;

function TGuiGraphNode.GetOutput(AIndex: Integer): TGuiNodeSocket;
begin
  CheckIndex(AIndex, OutputCount);
  Result:=FOutputs[AIndex];
end;

procedure TGuiGraphNode.SetPosition(const AValue: TGuiPoint);
begin
  CheckPosition(AValue.X, AValue.Y);
  FPosition:=AValue;
  FOwner.Changed;
end;

procedure TGuiGraphNode.SetSelected(AValue: Boolean);
begin
  if FSelected = AValue then Exit;
  FOwner.CancelDrag;
  FSelected:=AValue;
  FOwner.SelectionChanged;
end;

function TGuiGraphNode.AddInput(const ACaption, ADataType: String; const AColor: TGuiColor): Integer;
var Socket: TGuiNodeSocket;
begin
  Socket:=MakeSocket(ACaption, ADataType, AColor);
  Result:=InputCount;
  SetLength(FInputs, Result + 1);
  FInputs[Result]:=Socket;
  FOwner.Changed;
end;

function TGuiGraphNode.AddOutput(const ACaption, ADataType: String; const AColor: TGuiColor): Integer;
var Socket: TGuiNodeSocket;
begin
  Socket:=MakeSocket(ACaption, ADataType, AColor);
  Result:=OutputCount;
  SetLength(FOutputs, Result + 1);
  FOutputs[Result]:=Socket;
  FOwner.Changed;
end;

constructor TGuiNodeEditor.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 640, 360);
  FShowGrid:=True;
  FGridSize:=24;
  ResetView;
end;

destructor TGuiNodeEditor.Destroy;
begin
  FOnChange:=nil;
  ClearGraph;
  inherited;
end;

function TGuiNodeEditor.GetNodeCount: Integer;
begin
  Result:=Length(FNodes);
end;

function TGuiNodeEditor.GetLinkCount: Integer;
begin
  Result:=Length(FLinks);
end;

function TGuiNodeEditor.GetSelectionCount: Integer;
var I: Integer;
begin
  Result:=0;
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Selected then Inc(Result);
end;

function TGuiNodeEditor.GetNode(AIndex: Integer): TGuiGraphNode;
begin
  CheckIndex(AIndex, NodeCount);
  Result:=FNodes[AIndex];
end;

function TGuiNodeEditor.GetLink(AIndex: Integer): TGuiNodeLink;
begin
  CheckIndex(AIndex, LinkCount);
  Result:=FLinks[AIndex];
end;

function TGuiNodeEditor.GetZoom: TGuiFloat;
begin
  Result:=FView.Zoom;
end;

procedure TGuiNodeEditor.SetGridSize(AValue: Integer);
begin
  if (AValue < 8) OR (AValue > 256) then raise EArgumentException.Create('Grid size must be in 8..256');
  FGridSize:=AValue;
end;

function TGuiNodeEditor.IndexOf(ANode: TGuiGraphNode): Integer;
begin
  for Result:=0 to NodeCount - 1 do
    if FNodes[Result] = ANode then Exit;
  Result:=-1;
end;

procedure TGuiNodeEditor.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiNodeEditor.SelectionChanged;
begin
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

function TGuiNodeEditor.AddNode(const ACaption: String; X, Y: TGuiFloat): TGuiGraphNode;
begin
  CheckPosition(X, Y);
  Result:=TGuiGraphNode.Create;
  Result.FOwner:=Self;
  Result.FPosition:=GuiPoint(X, Y);
  Result.FCaption:=ACaption;
  SetLength(FNodes, NodeCount + 1);
  FNodes[High(FNodes)]:=Result;
  Changed;
end;

procedure TGuiNodeEditor.RemoveLink(AIndex: Integer);
var I: Integer;
begin
  for I:=AIndex to LinkCount - 2 do FLinks[I]:=FLinks[I + 1];
  SetLength(FLinks, LinkCount - 1);
end;

procedure TGuiNodeEditor.RemoveNode(AIndex: Integer);
var I, GroupID, Remaining: Integer;
    N: TGuiGraphNode;
begin
  N:=FNodes[AIndex];
  GroupID:=N.Group;
  for I:=LinkCount - 1 downto 0 do
    if (FLinks[I].Source = N) OR (FLinks[I].Target = N) then RemoveLink(I);
  for I:=AIndex to NodeCount - 2 do FNodes[I]:=FNodes[I + 1];
  SetLength(FNodes, NodeCount - 1);
  N.Free;
  if GroupID = 0 then Exit;
  Remaining:=-1;
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Group = GroupID then
    begin
      if Remaining >= 0 then Exit;
      Remaining:=I;
    end;
  if Remaining >= 0 then FNodes[Remaining].FGroup:=0;
end;

procedure TGuiNodeEditor.DeleteNode(ANode: TGuiGraphNode);
var I: Integer;
begin
  I:=IndexOf(ANode);
  CheckIndex(I, NodeCount);
  CancelDrag;
  RemoveNode(I);
  Changed;
end;

procedure TGuiNodeEditor.ClearGraph;
var I: Integer;
begin
  CancelDrag;
  FLinks:=nil;
  for I:=0 to NodeCount - 1 do FNodes[I].Free;
  FNodes:=nil;
  FNextGroup:=0;
  Changed;
end;

function TGuiNodeEditor.CanConnect(ASource: TGuiGraphNode; AOutput: Integer; ATarget: TGuiGraphNode; AInput: Integer): Boolean;
var I: Integer;
begin
  Result:=False;
  if (ASource = ATarget) OR (IndexOf(ASource) < 0) OR (IndexOf(ATarget) < 0) then Exit;
  if (AOutput < 0) OR (AOutput >= ASource.OutputCount) OR (AInput < 0) OR (AInput >= ATarget.InputCount) then Exit;
  if ASource.Outputs[AOutput].DataType <> ATarget.Inputs[AInput].DataType then Exit;
  for I:=0 to LinkCount - 1 do
    if (FLinks[I].Target = ATarget) AND (FLinks[I].InputIndex = AInput) then Exit;
  Result:=True;
end;

function TGuiNodeEditor.Connect(ASource: TGuiGraphNode; AOutput: Integer; ATarget: TGuiGraphNode; AInput: Integer): Boolean;
var I: Integer;
begin
  Result:=CanConnect(ASource, AOutput, ATarget, AInput);
  if NOT Result then Exit;
  I:=LinkCount;
  SetLength(FLinks, I + 1);
  FLinks[I].FSource:=ASource;
  FLinks[I].FOutput:=AOutput;
  FLinks[I].FTarget:=ATarget;
  FLinks[I].FInput:=AInput;
  Changed;
end;

procedure TGuiNodeEditor.Disconnect(AIndex: Integer);
begin
  CheckIndex(AIndex, LinkCount);
  RemoveLink(AIndex);
  Changed;
end;

procedure TGuiNodeEditor.ClearSelection;
var I: Integer;
begin
  CancelDrag;
  for I:=0 to NodeCount - 1 do FNodes[I].FSelected:=False;
  SelectionChanged;
end;

procedure TGuiNodeEditor.GroupSelected;
var I, J: Integer;
begin
  if SelectionCount < 2 then Exit;
  CancelDrag;
  { Group membership is atomic, even if an application selected only one member. }
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Selected AND (FNodes[I].Group > 0) then
      for J:=0 to NodeCount - 1 do
        if FNodes[J].Group = FNodes[I].Group then FNodes[J].FSelected:=True;
  Inc(FNextGroup);
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Selected then FNodes[I].FGroup:=FNextGroup;
  Changed;
end;

procedure TGuiNodeEditor.UngroupSelected;
var I, J, ID: Integer;
begin
  CancelDrag;
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Selected AND (FNodes[I].Group > 0) then
    begin
      ID:=FNodes[I].Group;
      for J:=0 to NodeCount - 1 do
        if FNodes[J].Group = ID then FNodes[J].FGroup:=0;
    end;
  Changed;
end;

procedure TGuiNodeEditor.DeleteSelected;
var I: Integer;
begin
  CancelDrag;
  for I:=NodeCount - 1 downto 0 do
    if FNodes[I].Selected then RemoveNode(I);
  Changed;
end;

function TGuiNodeEditor.GraphToScreen(const APoint: TGuiPoint): TGuiPoint;
begin
  Result:=FView.Project(AbsoluteBounds, APoint);
end;

function TGuiNodeEditor.ScreenToGraph(const APoint: TGuiPoint): TGuiPoint;
begin
  Result:=FView.Unproject(AbsoluteBounds, APoint);
end;

function TGuiNodeEditor.NodeRect(ANode: TGuiGraphNode): TGuiRect;
var P: TGuiPoint;
begin
  P:=GraphToScreen(ANode.Position);
  Result:=GuiRect(P.X, P.Y, NODE_WIDTH * Zoom, (TITLE_HEIGHT + 10 + SOCKET_HEIGHT * Max(1, Max(ANode.InputCount, ANode.OutputCount))) * Zoom);
end;

function TGuiNodeEditor.SocketPosition(ANode: TGuiGraphNode; AInput: Boolean; AIndex: Integer): TGuiPoint;
var R: TGuiRect;
begin
  if AInput then CheckIndex(AIndex, ANode.InputCount) else CheckIndex(AIndex, ANode.OutputCount);
  R:=NodeRect(ANode);
  Result:=GuiPoint(R.Left + (R.Width - 9 * Zoom) * Ord(NOT AInput) + 4.5 * Zoom,
    R.Top + (TITLE_HEIGHT + 5 + SOCKET_HEIGHT * (AIndex + 0.5)) * Zoom);
end;

procedure TGuiNodeEditor.ResetView;
begin
  CancelDrag;
  FView.Reset;
end;

procedure TGuiNodeEditor.ZoomAt(const APosition: TGuiPoint; AFactor: TGuiFloat);
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  FView.ZoomAt(GuiPoint(APosition.X - R.Left, APosition.Y - R.Top), AFactor);
end;

function TGuiNodeEditor.NodeAt(const APosition: TGuiPoint): TGuiGraphNode;
var I: Integer;
begin
  for I:=NodeCount - 1 downto 0 do
    if GuiRectContains(NodeRect(FNodes[I]), APosition) then Exit(FNodes[I]);
  Result:=nil;
end;

function TGuiNodeEditor.PortAt(const APosition: TGuiPoint; out APort: TPort): Boolean;
var I, J: Integer;
    N: TGuiGraphNode;
begin
  Result:=False;
  for I:=NodeCount - 1 downto 0 do
  begin
    N:=FNodes[I];
    APort.FNode:=N;
    for J:=0 to N.InputCount - 1 do
      if GuiNearPoint(APosition, SocketPosition(N, True, J), Max(7, 8 * Zoom)) then
      begin
        APort.FInput:=True;
        APort.FIndex:=J;
        Exit(True);
      end;
    for J:=0 to N.OutputCount - 1 do
      if GuiNearPoint(APosition, SocketPosition(N, False, J), Max(7, 8 * Zoom)) then
      begin
        APort.FInput:=False;
        APort.FIndex:=J;
        Exit(True);
      end;
    if GuiRectContains(NodeRect(N), APosition) then Exit;
  end;
end;

function TGuiNodeEditor.LinkFor(const A, B: TPort; out ALink: TGuiNodeLink): Boolean;
begin
  Result:=False;
  if A.FInput = B.FInput then Exit;
  if A.FInput then Exit(LinkFor(B, A, ALink));
  ALink.FSource:=A.FNode;
  ALink.FOutput:=A.FIndex;
  ALink.FTarget:=B.FNode;
  ALink.FInput:=B.FIndex;
  Result:=CanConnect(A.FNode, A.FIndex, B.FNode, B.FIndex);
end;

function TGuiNodeEditor.GroupBounds(AGroup: Integer): TGuiRect;
var I: Integer;
    R: TGuiRect;
    L, T, Right, Bottom: TGuiFloat;
begin
  L:=MaxSingle;
  T:=MaxSingle;
  Right:=-MaxSingle;
  Bottom:=-MaxSingle;
  for I:=0 to NodeCount - 1 do
    if FNodes[I].Group = AGroup then
    begin
      R:=NodeRect(FNodes[I]);
      L:=Min(L, R.Left);
      T:=Min(T, R.Top);
      Right:=Max(Right, R.Left + R.Width);
      Bottom:=Max(Bottom, R.Top + R.Height);
    end;
  Result:=GuiRect(L - 16 * Zoom, T - 40 * Zoom, Right - L + 32 * Zoom, Bottom - T + 56 * Zoom);
end;

procedure TGuiNodeEditor.StartDrag(const AEvent: TGuiEvent);
var I, GroupID: Integer;
    Hit: TGuiGraphNode;
    Port: TPort;
    Extend, Want: Boolean;
begin
  FOrigin:=AEvent.Position;
  FPointer:=FOrigin;
  if AEvent.Button = gmbMiddle then
  begin
    FDrag:=ndPan;
    FStartView:=FView;
    Exit;
  end;
  if PortAt(FOrigin, Port) then
  begin
    if AEvent.Button = gmbRight then
    begin
      for I:=LinkCount - 1 downto 0 do
        if (Port.FInput AND (FLinks[I].Target = Port.FNode) AND (FLinks[I].InputIndex = Port.FIndex)) OR
          (NOT Port.FInput AND (FLinks[I].Source = Port.FNode) AND (FLinks[I].OutputIndex = Port.FIndex)) then RemoveLink(I);
      Changed;
    end
    else if AEvent.Button = gmbLeft then
    begin
      FPort:=Port;
      FDrag:=ndConnect;
    end;
    Exit;
  end;
  if AEvent.Button <> gmbLeft then Exit;
  Hit:=NodeAt(FOrigin);
  GroupID:=0;
  if Assigned(Hit) then GroupID:=Hit.Group
  else
    for I:=NodeCount - 1 downto 0 do
      if (FNodes[I].Group > 0) AND GuiRectContains(GroupBounds(FNodes[I].Group), FOrigin) then
      begin
        GroupID:=FNodes[I].Group;
        Hit:=FNodes[I];
        Break;
      end;
  Extend:=(gemCtrl IN AEvent.Modifiers) OR (gemShift IN AEvent.Modifiers);
  if NOT Assigned(Hit) then
  begin
    if NOT Extend then ClearSelection;
    Exit;
  end;
  Want:=NOT Extend OR NOT Hit.Selected;
  if NOT Extend AND NOT Hit.Selected then
    for I:=0 to NodeCount - 1 do FNodes[I].FSelected:=False;
  for I:=0 to NodeCount - 1 do
  begin
    if (FNodes[I] = Hit) OR ((GroupID > 0) AND (FNodes[I].Group = GroupID)) then FNodes[I].FSelected:=Want;
    FNodes[I].FStart:=FNodes[I].FPosition;
  end;
  if Want then FDrag:=ndMove;
  SelectionChanged;
end;

procedure TGuiNodeEditor.DragTo(const APosition: TGuiPoint);
var I: Integer;
    DX, DY: TGuiFloat;
begin
  FPointer:=APosition;
  DX:=FPointer.X - FOrigin.X;
  DY:=FPointer.Y - FOrigin.Y;
  case FDrag of
    ndPan:
    begin
      FView:=FStartView;
      FView.Pan(DX, DY);
    end;
    ndMove:
      for I:=0 to NodeCount - 1 do
        if FNodes[I].Selected then
          FNodes[I].FPosition:=GuiPoint(FNodes[I].FStart.X + DX / Zoom, FNodes[I].FStart.Y + DY / Zoom);
  end;
end;

procedure TGuiNodeEditor.EndDrag(const APosition: TGuiPoint);
var Target: TPort;
    Link: TGuiNodeLink;
    Mode: TDrag;
begin
  Mode:=FDrag;
  FDrag:=ndNone;
  if Mode = ndMove then Changed
  else if (Mode = ndConnect) AND GuiRectContains(AbsoluteBounds, APosition) AND PortAt(APosition, Target) AND LinkFor(FPort, Target, Link) then
    Connect(Link.Source, Link.OutputIndex, Link.Target, Link.InputIndex);
end;

procedure TGuiNodeEditor.CancelDrag;
var I: Integer;
begin
  if FDrag = ndPan then FView:=FStartView;
  if FDrag = ndMove then
    for I:=0 to NodeCount - 1 do
      if FNodes[I].Selected then FNodes[I].FPosition:=FNodes[I].FStart;
  FDrag:=ndNone;
  Pressed:=False;
end;

procedure TGuiNodeEditor.DetachedFromContext;
begin
  CancelDrag;
  inherited;
end;

procedure TGuiNodeEditor.HandleEvent(var AEvent: TGuiEvent);
var Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
  if NOT Guard.Alive then Exit;
  if (AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) AND (FDrag <> ndNone)) then
  begin
    CancelDrag;
    AEvent.Handled:=True;
    Exit;
  end;
  if NOT Enabled then Exit;
  if FDrag <> ndNone then
  begin
    AEvent.Handled:=True;
    if AEvent.Kind = gekMouseMove then DragTo(AEvent.Position)
    else if AEvent.Kind = gekMouseUp then EndDrag(AEvent.Position);
    Exit;
  end;
  case AEvent.Kind of
    gekMouseDown:
    begin
      AEvent.Handled:=True;
      StartDrag(AEvent);
    end;
    gekMouseWheel:
    begin
      AEvent.Handled:=True;
      ZoomAt(AEvent.Position, Power(1.2, Sign(AEvent.Delta.Y)));
    end;
    gekKeyDown:
    begin
      AEvent.Handled:=True;
      case AEvent.KeyCode of
        8, 127: DeleteSelected;
        $4000004A: ResetView;
        71, 103:
          if NOT (gemCtrl IN AEvent.Modifiers) then AEvent.Handled:=False
          else if gemShift IN AEvent.Modifiers then UngroupSelected
          else GroupSelected;
      else
        AEvent.Handled:=False;
      end;
    end;
  end;
end;

procedure TGuiNodeEditor.DrawGrid(ACanvas: TGuiCanvas);
var R: TGuiRect;
    Step, X, Y: TGuiFloat;
    C: TGuiColor;
begin
  R:=AbsoluteBounds;
  Step:=FGridSize * Zoom;
  while Step < 12 do Step:=Step * 2;
  C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.16);
  X:=R.Left + FView.Offset.X - Floor(FView.Offset.X / Step) * Step;
  while X < R.Left + R.Width do
  begin
    Y:=R.Top + FView.Offset.Y - Floor(FView.Offset.Y / Step) * Step;
    while Y < R.Top + R.Height do
    begin
      ACanvas.FillRect(GuiRect(X, Y, 1.5, 1.5), C);
      Y:=Y + Step;
    end;
    X:=X + Step;
  end;
end;

procedure TGuiNodeEditor.DrawGroups(ACanvas: TGuiCanvas);
var I, J, ID: Integer;
    R: TGuiRect;
    C: TGuiColor;
    First: Boolean;
begin
  C:=GuiMixColor(Style.BackgroundColor, GuiColor(110, 165, 242), 0.65);
  for I:=0 to NodeCount - 1 do
  begin
    ID:=FNodes[I].Group;
    if ID = 0 then Continue;
    First:=True;
    for J:=0 to I - 1 do
      if FNodes[J].Group = ID then First:=False;
    if NOT First then Continue;
    R:=GroupBounds(ID);
    ACanvas.FillRoundedRect(R, 8, GuiColor(C.R, C.G, C.B, 30));
    ACanvas.DrawRoundedBorder(R, 8, 1, C);
    if Zoom >= 0.65 then DrawControlText(ACanvas, 'Group ' + IntToStr(ID), GuiRect(R.Left + 14, R.Top, R.Width - 28, 36 * Zoom), C);
  end;
end;

procedure TGuiNodeEditor.DrawNode(ACanvas: TGuiCanvas; ANode: TGuiGraphNode);
var R, B: TGuiRect;
    I: Integer;
    C, Edge, Surface: TGuiColor;
  procedure Port(AInput: Boolean; AIndex: Integer; const ASocket: TGuiNodeSocket);
  var P: TGuiPoint;
      AlignText: TGuiHorizontalTextAlign;
      TextBox, Dot: TGuiRect;
      Radius, W: TGuiFloat;
  begin
    P:=SocketPosition(ANode, AInput, AIndex);
    Radius:=Max(3, 5 * Zoom);
    Dot:=GuiRect(P.X - Radius, P.Y - Radius, 2 * Radius, 2 * Radius);
    ACanvas.FillRoundedRect(Dot, Radius, ASocket.Color);
    ACanvas.DrawRoundedBorder(Dot, Radius, 1, Style.BackgroundColor);
    if Zoom < 0.7 then Exit;
    W:=R.Width / 2 - 18 * Zoom;
    TextBox:=GuiRect(R.Left + 16 * Zoom, P.Y - 12, W, 24);
    AlignText:=ghtaLeft;
    if NOT AInput then
    begin
      TextBox.Left:=R.Left + R.Width - W - 16 * Zoom;
      AlignText:=ghtaRight;
    end;
    DrawControlText(ACanvas, ASocket.Caption, TextBox, Style.TextColor, AlignText);
  end;
begin
  R:=NodeRect(ANode);
  Surface:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.065);
  C:=Style.FocusedBorderColor;
  if ANode.OutputCount > 0 then C:=ANode.Outputs[0].Color
  else if ANode.InputCount > 0 then C:=ANode.Inputs[0].Color;
  Edge:=GuiMixColor(Surface, Style.TextColor, 0.18);
  if ANode.Selected then Edge:=Style.FocusedBorderColor;
  ACanvas.FillRoundedRect(GuiRect(R.Left + 2, R.Top + 4, R.Width, R.Height), 6, GuiColor(0, 0, 0, 75));
  ACanvas.FillRoundedRect(R, 6, Surface);
  B:=GuiRect(R.Left, R.Top, R.Width, TITLE_HEIGHT * Zoom);
  ACanvas.FillRoundedRect(B, 6, GuiMixColor(Surface, C, 0.17));
  ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height - 5, B.Width, 5), GuiMixColor(Surface, C, 0.17));
  ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height, B.Width, 1), Style.BackgroundColor);
  if Zoom >= 0.55 then
    DrawControlText(ACanvas, ANode.Caption, GuiRect(B.Left + 10, B.Top, B.Width - 20, B.Height), Style.TextColor, ghtaCenter);
  ACanvas.DrawRoundedBorder(R, 6, 1 + Ord(ANode.Selected), Edge);
  for I:=0 to ANode.InputCount - 1 do Port(True, I, ANode.Inputs[I]);
  for I:=0 to ANode.OutputCount - 1 do Port(False, I, ANode.Outputs[I]);
end;

procedure TGuiNodeEditor.DrawWire(ACanvas: TGuiCanvas; const A, B: TGuiPoint; const AColor: TGuiColor);
var Reach: TGuiFloat;
begin
  Reach:=Max(44 * Zoom, Abs(A.X - B.X) * 0.5);
  GuiDrawBezier(ACanvas, A, GuiPoint(A.X + Reach, A.Y), GuiPoint(B.X - Reach, B.Y), B, 2, AColor);
end;

procedure TGuiNodeEditor.DrawPreview(ACanvas: TGuiCanvas);
var A, B: TGuiPoint;
    C: TGuiColor;
    Target: TPort;
    Link: TGuiNodeLink;
begin
  A:=SocketPosition(FPort.FNode, FPort.FInput, FPort.FIndex);
  B:=FPointer;
  C:=Style.TextColor;
  if PortAt(B, Target) then
  begin
    B:=SocketPosition(Target.FNode, Target.FInput, Target.FIndex);
    if LinkFor(FPort, Target, Link) then C:=GuiColor(74, 226, 163)
    else C:=GuiColor(250, 91, 85);
    ACanvas.DrawRoundedBorder(GuiRect(B.X - 10, B.Y - 10, 20, 20), 10, 2, C);
  end;
  if FPort.FInput then DrawWire(ACanvas, B, A, C)
  else DrawWire(ACanvas, A, B, C);
end;

procedure TGuiNodeEditor.PaintSelf(ACanvas: TGuiCanvas);
var I: Integer;
    R: TGuiRect;
    Link: TGuiNodeLink;
begin
  R:=AbsoluteBounds;
  ACanvas.FillRoundedRect(R, Style.CornerRadius, Style.BackgroundColor);
  ACanvas.PushClipRect(R);
  try
    if FShowGrid then DrawGrid(ACanvas);
    DrawGroups(ACanvas);
    for I:=0 to LinkCount - 1 do
    begin
      Link:=FLinks[I];
      DrawWire(ACanvas, SocketPosition(Link.Source, False, Link.OutputIndex),
        SocketPosition(Link.Target, True, Link.InputIndex), Link.Source.Outputs[Link.OutputIndex].Color);
    end;
    for I:=0 to NodeCount - 1 do DrawNode(ACanvas, FNodes[I]);
    if FDrag = ndConnect then DrawPreview(ACanvas);
  finally
    ACanvas.PopClipRect;
  end;
  DrawControlBorder(ACanvas, R, Style.BorderColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

end.
