unit FormDesigner.Docking;

{ What dragging tabs, dividers and tool windows means in the form file. }

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Docking.Model, PasSDL3.GUI.Controls.Docking, PasSDL3.GUI.Controls.Dialogs,
  FormDesigner.Document;

type
  { Where a dragged tool window would dock. An edge of gaNone leaves it floating. }
  TToolDrop = record
  private
    FEdge: TGuiAlign;
    FHost: TFormNode;
    FBounds: TGuiRect;
  public
    property Edge: TGuiAlign read FEdge;
    { The docked tool window that shares its side, if any. }
    property Host: TFormNode read FHost;
    property Bounds: TGuiRect read FBounds;
  end;

  TNodeControl = function(ANode: TFormNode): TGuiControl of object;

const
  EDGE_NAMES: array[TGuiAlign] of String = ('none', 'top', 'bottom', 'left', 'right', 'client');

{ The document a control belongs to, when it is the content of one. }
function DocumentTabs(AControl: TGuiControl; out AID: String): TGuiDocumentTabs;
function DocumentNode(ASpace: TFormNode; const AID: String): TFormNode;
{ The document whose tab contains the point. }
function TabAt(ATabs: TGuiDocumentTabs; const P: TGuiPoint): String;
{ The split whose divider contains the point. }
function DividerAt(ATabs: TGuiDocumentTabs; const P: TGuiPoint): TGuiDockNode;
{ Puts the documents in an order, and gives them the splits, that build the layout again. }
procedure WriteLayout(ASpace: TFormNode; ATabs: TGuiDocumentTabs; ALayout: TGuiDockLayout);
{ Repairs the splits after documents were deleted. ATabs still shows them. }
procedure ForgetMissing(ASpace: TFormNode; ATabs: TGuiDocumentTabs);
{ Moves a tab among those it shares a place with. False at the end. }
function StepDocument(ADocument: TFormNode; ATabs: TGuiDocumentTabs; AStep: Integer): Boolean;

function FindToolDrop(ATool, AParent: TFormNode; const P: TGuiPoint; const AControlOf: TNodeControl): TToolDrop;
{ The width or height of a tool window docked in an area. It takes at most half of the room. }
function DockThickness(ATool: TFormNode; AEdge: TGuiAlign; const AArea: TGuiRect): Single;
{ Docks at an edge. gaNone lets the tool window float. AParent is where it goes. }
procedure DockTool(ATool, AParent: TFormNode; AEdge: TGuiAlign);
{ Shares the side of a docked tool window. }
procedure SplitTool(ATool, AHost: TFormNode; AEdge: TGuiAlign);

implementation

uses
  SysUtils, StrUtils, Math;

const
  EDGE_BAND = 28;

function DocumentTabs(AControl: TGuiControl; out AID: String): TGuiDocumentTabs;
begin
  Result:=nil;
  AID:='';
  if NOT Assigned(AControl) OR NOT (AControl.Parent IS TGuiDialog) OR NOT (AControl.Parent.Parent IS TGuiDocumentTabs) then
    Exit;
  Result:=TGuiDocumentTabs(AControl.Parent.Parent);
  AID:=AControl.Parent.Name;
end;

function DocumentNode(ASpace: TFormNode; const AID: String): TFormNode;
var
  I: Integer;
begin
  for I:=0 to ASpace.Count - 1 do
    if SameText(ASpace.Children[I].Kind, 'document') AND (ASpace.Children[I]['id'] = AID) then
      Exit(ASpace.Children[I]);
  Result:=nil;
end;

function TabAt(ATabs: TGuiDocumentTabs; const P: TGuiPoint): String;
var
  I: Integer;
begin
  for I:=0 to ATabs.Layout.Count - 1 do
    if GuiRectContains(ATabs.TabRect(ATabs.Layout.Panels[I].ID), P) then
      Exit(ATabs.Layout.Panels[I].ID);
  Result:='';
end;

function DividerAt(ATabs: TGuiDocumentTabs; const P: TGuiPoint): TGuiDockNode;
var
  R: TGuiRect;
begin
  R:=ATabs.AbsoluteBounds;
  Result:=ATabs.Layout.Root.DividerAt(GuiPoint(P.X - R.Left, P.Y - R.Top));
end;

procedure WriteLayout(ASpace: TFormNode; ATabs: TGuiDocumentTabs; ALayout: TGuiDockLayout);
const
  POSITIONS: array[TGuiDockPosition] of String = ('center', 'left', 'right', 'top', 'bottom');

  { The loader splits one group at a time, starting from its first tab. }
  function First(AGroup: TGuiDockNode): TGuiDockPanel;
  begin
    while NOT AGroup.Leaf do
      AGroup:=AGroup.First;
    Result:=AGroup[0];
  end;

  procedure Put(APanel, ATarget: TGuiDockPanel; APosition: TGuiDockPosition; AShare: Single);
  var
    Node: TFormNode;
  begin
    Node:=DocumentNode(ASpace, APanel.ID);
    if NOT Assigned(Node) then
      Exit;
    Node.Delete('target');
    Node.Delete('position');
    Node.Delete('share');
    Node.Delete('autoHide');
    if ATabs IS TGuiDockSpace then
    begin
      if Assigned(ATarget) then
        Node['target']:=ATarget.ID;
      if APosition <> gdpCenter then
      begin
        Node['position']:=POSITIONS[APosition];
        Node.SetNumber('share', Round(AShare * 1000) / 1000);
      end;
      if APanel.Mode = gdmAutoHide then
        Node['autoHide']:=POSITIONS[APanel.AutoHideEdge];
    end;
    ASpace.Add(Node);
  end;

  procedure Write(AGroup: TGuiDockNode);
  var
    I: Integer;
    Position: TGuiDockPosition;
  begin
    if AGroup.Leaf then
    begin
      for I:=1 to AGroup.Count - 1 do
        Put(AGroup[I], AGroup[0], gdpCenter, 0);
      Exit;
    end;
    Position:=gdpRight;
    if AGroup.Orientation = goVertical then
      Position:=gdpBottom;
    Put(First(AGroup.Second), First(AGroup.First), Position, 1 - AGroup.Ratio);
    Write(AGroup.First);
    Write(AGroup.Second);
  end;

begin
  if ASpace.Has('selected') AND NOT Assigned(DocumentNode(ASpace, ASpace['selected'])) then
    ASpace.Delete('selected');
  if ALayout.Count = 0 then
    Exit;
  Put(First(ALayout.Root), nil, gdpCenter, 0);
  Write(ALayout.Root);
end;

procedure ForgetMissing(ASpace: TFormNode; ATabs: TGuiDocumentTabs);
var
  Layout: TGuiDockLayout;
  I: Integer;
begin
  Layout:=ATabs.Layout.Clone;
  try
    for I:=Layout.Count - 1 downto 0 do
      if NOT Assigned(DocumentNode(ASpace, Layout.Panels[I].ID)) then
        Layout.Remove(Layout.Panels[I]);
    WriteLayout(ASpace, ATabs, Layout);
  finally
    Layout.Free;
  end;
end;

function StepDocument(ADocument: TFormNode; ATabs: TGuiDocumentTabs; AStep: Integer): Boolean;
var
  Layout: TGuiDockLayout;
  Panel: TGuiDockPanel;
  Index: Integer;
begin
  Layout:=ATabs.Layout.Clone;
  try
    Panel:=Layout.Find(ADocument['id']);
    Index:=Panel.Group.IndexOf(Panel) + AStep;
    Result:=InRange(Index, 0, Panel.Group.Count - 1);
    if NOT Result then
      Exit;
    Layout.Reorder(Panel, Index);
    WriteLayout(ADocument.Parent, ATabs, Layout);
  finally
    Layout.Free;
  end;
end;

{ Bars at the top and bottom keep the full width of the form. }
function IsBar(ANode: TFormNode): Boolean;
begin
  Result:=MatchText(ANode.Kind, ['titlebar', 'menubar', 'ribbon', 'icontoolbar', 'statusbar']) AND
    MatchText(ANode['align'], ['top', 'bottom']);
end;

function DockThickness(ATool: TFormNode; AEdge: TGuiAlign; const AArea: TGuiRect): Single;
begin
  if AEdge IN [gaLeft, gaRight] then
    Result:=Min(ATool.Number('width', 220), AArea.Width / 2)
  else
    Result:=Min(ATool.Number('height', 60), AArea.Height / 2);
  Result:=Round(Max(16, Result));
end;

function FindToolDrop(ATool, AParent: TFormNode; const P: TGuiPoint; const AControlOf: TNodeControl): TToolDrop;
var
  I, J: Integer;
  Area, R: TGuiRect;
  Node: TFormNode;
  Control: TGuiControl;
  Allowed: TGuiDockEdges;
  Edge: TGuiAlign;
  Gap, Best, Size: Single;
  Shared: Boolean;
begin
  Result:=Default(TToolDrop);
  Result.FEdge:=gaNone;
  Allowed:=TGuiToolWindow(AControlOf(ATool)).AllowedEdges;
  Area:=GuiInflateRect(AControlOf(AParent).AbsoluteBounds, AControlOf(AParent).Padding);
  for I:=0 to AParent.Count - 1 do
  begin
    Node:=AParent.Children[I];
    Control:=AControlOf(Node);
    if (Node = ATool) OR NOT Assigned(Control) OR NOT Control.Visible then
      Continue;
    R:=Control.AbsoluteBounds;
    if IsBar(Node) OR Control.IsTopBar then
    begin
      Size:=R.Height + Control.Margin.Top + Control.Margin.Bottom;
      Area.Height:=Area.Height - Size;
      if Control.Align = gaTop then
        Area.Top:=Area.Top + Size;
    end;
    if NOT (Control IS TGuiToolWindow) OR NOT (Control.Align IN [gaLeft, gaRight]) OR NOT GuiRectContains(R, P) OR (R.Height < 128) then
      Continue;
    { Two tool windows share a side, not more. }
    Shared:=False;
    for J:=0 to AParent.Count - 1 do
      Shared:=Shared OR (AParent.Children[J] <> ATool) AND (Node['name'] <> '') AND (AParent.Children[J]['splitHost'] = Node['name']);
    if Shared then
      Continue;
    if P.Y < R.Top + R.Height / 3 then
      Result.FEdge:=gaTop
    else
    if P.Y > R.Top + R.Height * 2 / 3 then
      Result.FEdge:=gaBottom;
    if NOT (Result.FEdge IN Allowed) then
      Result.FEdge:=gaNone;
    if Result.FEdge = gaNone then
      Continue;
    Result.FHost:=Node;
    Size:=Min(ATool.Number('height', 60), R.Height - 64);
    if Result.FEdge = gaBottom then
      R.Top:=R.Top + R.Height - Size;
    R.Height:=Size;
    Result.FBounds:=R;
    Exit;
  end;
  Best:=EDGE_BAND;
  for Edge:=gaTop to gaRight do
  begin
    if (Edge IN [gaLeft, gaRight]) AND (P.Y < Area.Top) then Continue;
    case Edge of
      gaTop: Gap:=P.Y - Area.Top;
      gaBottom: Gap:=Area.Top + Area.Height - P.Y;
      gaLeft: Gap:=P.X - Area.Left;
      else Gap:=Area.Left + Area.Width - P.X;
    end;
    if (Gap >= Best) OR NOT (Edge IN Allowed) then
      Continue;
    Best:=Gap;
    Result.FEdge:=Edge;
  end;
  if Result.FEdge = gaNone then
    Exit;
  Size:=DockThickness(ATool, Result.FEdge, Area);
  Result.FBounds:=Area;
  case Result.FEdge of
    gaTop: Result.FBounds.Height:=Size;
    gaBottom: Result.FBounds:=GuiRect(Area.Left, Area.Top + Area.Height - Size, Area.Width, Size);
    gaLeft: Result.FBounds.Width:=Size;
    else Result.FBounds:=GuiRect(Area.Left + Area.Width - Size, Area.Top, Size, Area.Height);
  end;
end;

procedure DockTool(ATool, AParent: TFormNode; AEdge: TGuiAlign);
var
  I, Index: Integer;
begin
  ATool.Delete('splitHost');
  ATool.Delete('splitEdge');
  if AEdge = gaNone then
  begin
    ATool.Delete('align');
    { Floating tool windows lie above everything else. }
    AParent.Add(ATool);
    Exit;
  end;
  ATool['align']:=EDGE_NAMES[AEdge];
  { A panel at the side keeps its caption. At the top and bottom a grip saves room. }
  if (AEdge IN [gaLeft, gaRight]) AND NOT ATool.Has('dockedTitleBar') then
    ATool['dockedTitleBar']:='true';
  ATool.Detach;
  Index:=0;
  for I:=0 to AParent.Count - 1 do
    if IsBar(AParent.Children[I]) then
      Index:=I + 1;
  AParent.Insert(Index, ATool);
end;

procedure SplitTool(ATool, AHost: TFormNode; AEdge: TGuiAlign);
begin
  ATool.Delete('align');
  ATool['splitHost']:=AHost['name'];
  ATool['splitEdge']:=EDGE_NAMES[AEdge];
  { Only a side with a caption can be shared. }
  AHost['dockedTitleBar']:='true';
  AHost.Parent.Add(ATool);
end;

end.
