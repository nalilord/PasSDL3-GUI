unit PasSDL3.GUI.Docking.Model;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types;

type
  TGuiDockPosition = (gdpCenter, gdpLeft, gdpRight, gdpTop, gdpBottom);
  TGuiDockMode = (gdmDocked, gdmFloating, gdmDesktop, gdmAutoHide);
  TGuiDockNode = class;
  TGuiDockLayout = class;

  { Panels remain in their original tab order while floating or hidden. }
  TGuiDockPanel = class
  private
    FID: String;
    FGroup: TGuiDockNode;
    FVisible: Boolean;
    FMode: TGuiDockMode;
    FEdge: TGuiDockPosition;
    FMinimum: TGuiSize;
    FFloatingBounds: TGuiRect;
    FDisplayScale: TGuiFloat;
    function GetDocked: Boolean;
    procedure SetMinimum(const AValue: TGuiSize);
    procedure SetFloatingBounds(const AValue: TGuiRect);
    procedure SetDisplayScale(AValue: TGuiFloat);
  public
    property ID: String read FID;
    property Group: TGuiDockNode read FGroup;
    property Visible: Boolean read FVisible;
    property Mode: TGuiDockMode read FMode;
    property AutoHideEdge: TGuiDockPosition read FEdge;
    property Docked: Boolean read GetDocked;
    property Minimum: TGuiSize read FMinimum write SetMinimum;
    property DisplayScale: TGuiFloat read FDisplayScale write SetDisplayScale;
    property FloatingBounds: TGuiRect read FFloatingBounds write SetFloatingBounds;
  end;

  TGuiDockNode = class
  private
    FParent, FFirst, FSecond: TGuiDockNode;
    FOrientation: TGuiOrientation;
    FRatio: TGuiFloat;
    FTabs: TList;
    FActive: TGuiDockPanel;
    FBounds, FDivider: TGuiRect;
    FMinimum: TGuiSize;
    FOccupied: Boolean;
    function GetLeaf: Boolean;
    function GetCount: Integer;
    function GetTab(AIndex: Integer): TGuiDockPanel;
    procedure SelectFallback(AIndex: Integer);
    procedure Insert(APanel: TGuiDockPanel; AIndex: Integer);
    procedure Measure(AHeader, AGap: TGuiFloat; AMaximized: TGuiDockPanel);
    procedure Arrange(const ABounds: TGuiRect; AGap: TGuiFloat);
  public
    constructor Create;
    destructor Destroy; override;
    function IndexOf(APanel: TGuiDockPanel): Integer;
    function GroupAt(const APoint: TGuiPoint): TGuiDockNode;
    function DividerAt(const APoint: TGuiPoint): TGuiDockNode;
    property Parent: TGuiDockNode read FParent;
    property First: TGuiDockNode read FFirst;
    property Second: TGuiDockNode read FSecond;
    property Leaf: Boolean read GetLeaf;
    property Orientation: TGuiOrientation read FOrientation;
    property Ratio: TGuiFloat read FRatio;
    property Count: Integer read GetCount;
    property Tabs[AIndex: Integer]: TGuiDockPanel read GetTab; default;
    property Active: TGuiDockPanel read FActive;
    property Bounds: TGuiRect read FBounds;
    property Divider: TGuiRect read FDivider;
    property Minimum: TGuiSize read FMinimum;
    property Occupied: Boolean read FOccupied;
  end;

  TGuiDockLayout = class
  private
    FRoot: TGuiDockNode;
    FPanels: TStringList;
    FMaximized: TGuiDockPanel;
    FBounds: TGuiRect;
    FHeader, FGap: TGuiFloat;
    function GetCount: Integer;
    function GetPanel(AIndex: Integer): TGuiDockPanel;
    procedure CheckPanel(APanel: TGuiDockPanel);
    procedure ReplaceChild(AParent, AOld, ANew: TGuiDockNode);
    procedure Extract(APanel: TGuiDockPanel);
    procedure SetMode(APanel: TGuiDockPanel; AMode: TGuiDockMode);
  public
    constructor Create;
    destructor Destroy; override;
    procedure WriteTo(AStream: TStream);
    class function ReadFrom(AStream: TStream): TGuiDockLayout; static;
    function Clone: TGuiDockLayout;
    function Add(const AID: String; ATarget: TGuiDockPanel = nil; APosition: TGuiDockPosition = gdpCenter;
      AShare: TGuiFloat = 0.5): TGuiDockPanel;
    function Find(const AID: String): TGuiDockPanel;
    procedure Remove(APanel: TGuiDockPanel);
    procedure Dock(APanel, ATarget: TGuiDockPanel; APosition: TGuiDockPosition = gdpCenter; AShare: TGuiFloat = 0.5; AIndex: Integer = -1);
    procedure Reorder(APanel: TGuiDockPanel; AIndex: Integer);
    procedure Select(APanel: TGuiDockPanel);
    procedure SetVisible(APanel: TGuiDockPanel; AVisible: Boolean);
    procedure Float(APanel: TGuiDockPanel; const ABounds: TGuiRect; ADesktop: Boolean = False);
    procedure AutoHide(APanel: TGuiDockPanel; AEdge: TGuiDockPosition);
    procedure Pin(APanel: TGuiDockPanel);
    procedure Maximize(APanel: TGuiDockPanel);
    procedure ResizeSplit(ANode: TGuiDockNode; ARatio: TGuiFloat);
    procedure Arrange(const ABounds: TGuiRect; AHeader: TGuiFloat = 30; AGap: TGuiFloat = 5);
    function Preview(APanel, ATarget: TGuiDockPanel; APosition: TGuiDockPosition; AShare: TGuiFloat; out ABounds: TGuiRect): Boolean;
    property Root: TGuiDockNode read FRoot;
    property Maximized: TGuiDockPanel read FMaximized;
    property Count: Integer read GetCount;
    property Panels[AIndex: Integer]: TGuiDockPanel read GetPanel;
  end;

implementation

function ValidSize(AValue: TGuiFloat): Boolean;
begin
  Result:=NOT IsNan(AValue) AND NOT IsInfinite(AValue) AND (AValue >= 0);
end;

function ValidBounds(const ABounds: TGuiRect): Boolean;
begin
  Result:=ValidSize(ABounds.Width) AND ValidSize(ABounds.Height) AND
    NOT IsNan(ABounds.Left) AND NOT IsInfinite(ABounds.Left) AND NOT IsNan(ABounds.Top) AND NOT IsInfinite(ABounds.Top);
end;

procedure CheckShare(AShare: TGuiFloat);
begin
  if NOT ValidSize(AShare) OR (AShare <= 0) OR (AShare >= 1) OR (TGuiFloat(1 - AShare) = 1) then
    raise EArgumentException.Create('Expected a split share between zero and one');
end;

function TGuiDockPanel.GetDocked: Boolean;
begin
  Result:=FVisible AND (FMode = gdmDocked);
end;

procedure TGuiDockPanel.SetMinimum(const AValue: TGuiSize);
begin
  if NOT ValidSize(AValue.Width) OR NOT ValidSize(AValue.Height) then raise EArgumentException.Create('Invalid panel minimum');
  FMinimum:=AValue;
end;

procedure TGuiDockPanel.SetDisplayScale(AValue: TGuiFloat);
begin
  if NOT ValidSize(AValue) OR (AValue < 0.1) OR (AValue > 16) then raise EArgumentException.Create('Invalid display scale');
  FDisplayScale:=AValue;
end;

procedure TGuiDockPanel.SetFloatingBounds(const AValue: TGuiRect);
begin
  if NOT ValidBounds(AValue) OR (AValue.Width <= 0) OR (AValue.Height <= 0) OR
    (Abs(AValue.Left) > 10000000) OR (Abs(AValue.Top) > 10000000) OR (AValue.Width > 1000000) OR (AValue.Height > 1000000) then
    raise EArgumentException.Create('Invalid floating bounds');
  FFloatingBounds:=AValue;
end;

constructor TGuiDockNode.Create;
begin
  inherited;
  FTabs:=TList.Create;
  FRatio:=0.5;
end;

destructor TGuiDockNode.Destroy;
begin
  FFirst.Free;
  FSecond.Free;
  FTabs.Free;
  inherited;
end;

function TGuiDockNode.GetLeaf: Boolean;
begin
  Result:=FFirst = nil;
end;

function TGuiDockNode.GetCount: Integer;
begin
  Result:=FTabs.Count;
end;

function TGuiDockNode.GetTab(AIndex: Integer): TGuiDockPanel;
begin
  Result:=TGuiDockPanel(FTabs[AIndex]);
end;

function TGuiDockNode.IndexOf(APanel: TGuiDockPanel): Integer;
begin
  Result:=FTabs.IndexOf(APanel);
end;

procedure TGuiDockNode.SelectFallback(AIndex: Integer);
var
  I, Index: Integer;
begin
  if Assigned(FActive) AND FActive.Docked AND (FActive.Group = Self) then Exit;
  FActive:=nil;
  for I:=0 to Count - 1 do
  begin
    Index:=(AIndex + I) MOD Count;
    if Tabs[Index].Docked then
    begin
      FActive:=Tabs[Index];
      Exit;
    end;
  end;
end;

procedure TGuiDockNode.Insert(APanel: TGuiDockPanel; AIndex: Integer);
begin
  if AIndex < 0 then AIndex:=Count;
  FTabs.Insert(Min(AIndex, Count), APanel);
  APanel.FGroup:=Self;
  if APanel.Docked then FActive:=APanel;
end;

function TGuiDockNode.GroupAt(const APoint: TGuiPoint): TGuiDockNode;
begin
  Result:=nil;
  if NOT FOccupied OR NOT GuiRectContains(FBounds, APoint) then Exit;
  if Leaf then Exit(Self);
  Result:=FFirst.GroupAt(APoint);
  if NOT Assigned(Result) then Result:=FSecond.GroupAt(APoint);
end;

function TGuiDockNode.DividerAt(const APoint: TGuiPoint): TGuiDockNode;
begin
  Result:=nil;
  if Leaf OR NOT FOccupied OR NOT GuiRectContains(FBounds, APoint) then Exit;
  if GuiRectContains(FDivider, APoint) then Exit(Self);
  Result:=FFirst.DividerAt(APoint);
  if NOT Assigned(Result) then Result:=FSecond.DividerAt(APoint);
end;

procedure TGuiDockNode.Measure(AHeader, AGap: TGuiFloat; AMaximized: TGuiDockPanel);
var
  I: Integer;
  Panel: TGuiDockPanel;
  A, B: TGuiSize;
begin
  FMinimum:=GuiSize(0, 0);
  if Leaf then
  begin
    FOccupied:=Assigned(FActive) AND ((AMaximized = nil) OR (AMaximized.Group = Self));
    if NOT FOccupied then Exit;
    for I:=0 to Count - 1 do
    begin
      Panel:=Tabs[I];
      if NOT Panel.Docked then Continue;
      FMinimum.Width:=Max(FMinimum.Width, Panel.Minimum.Width);
      FMinimum.Height:=Max(FMinimum.Height, Panel.Minimum.Height + AHeader);
    end;
    Exit;
  end;
  FFirst.Measure(AHeader, AGap, AMaximized);
  FSecond.Measure(AHeader, AGap, AMaximized);
  FOccupied:=FFirst.Occupied OR FSecond.Occupied;
  A:=FFirst.Minimum;
  B:=FSecond.Minimum;
  if NOT FFirst.Occupied then FMinimum:=B
  else if NOT FSecond.Occupied then FMinimum:=A
  else if FOrientation = goHorizontal then
    FMinimum:=GuiSize(A.Width + B.Width + AGap, Max(A.Height, B.Height))
  else FMinimum:=GuiSize(Max(A.Width, B.Width), A.Height + B.Height + AGap);
end;

function FirstExtent(AExtent, AFirstMin, ASecondMin, ARatio: TGuiFloat): TGuiFloat;
begin
  { A window smaller than both minima still needs disjoint client areas. }
  if AExtent < AFirstMin + ASecondMin then Exit(AExtent * (AFirstMin / (AFirstMin + ASecondMin)));
  Result:=EnsureRange(Round(AExtent * ARatio), AFirstMin, AExtent - ASecondMin);
end;

procedure TGuiDockNode.Arrange(const ABounds: TGuiRect; AGap: TGuiFloat);
var
  A, B: TGuiRect;
  Gap, Span: TGuiFloat;
begin
  FBounds:=ABounds;
  FDivider:=Default(TGuiRect);
  if NOT FOccupied then FBounds:=FDivider;
  if Leaf then Exit;
  A:=FBounds;
  B:=FBounds;
  if FFirst.Occupied AND FSecond.Occupied then
  begin
    if FOrientation = goHorizontal then
    begin
      Gap:=Min(AGap, A.Width);
      Span:=A.Width - Gap;
      A.Width:=FirstExtent(Span, FFirst.Minimum.Width, FSecond.Minimum.Width, FRatio);
      FDivider:=GuiRect(A.Left + A.Width, A.Top, Gap, A.Height);
      B.Left:=FDivider.Left + Gap;
      B.Width:=Span - A.Width;
    end else
    begin
      Gap:=Min(AGap, A.Height);
      Span:=A.Height - Gap;
      A.Height:=FirstExtent(Span, FFirst.Minimum.Height, FSecond.Minimum.Height, FRatio);
      FDivider:=GuiRect(A.Left, A.Top + A.Height, A.Width, Gap);
      B.Top:=FDivider.Top + Gap;
      B.Height:=Span - A.Height;
    end;
  end;
  FFirst.Arrange(A, AGap);
  FSecond.Arrange(B, AGap);
end;

constructor TGuiDockLayout.Create;
begin
  inherited;
  FRoot:=TGuiDockNode.Create;
  FPanels:=TStringList.Create;
  FPanels.Sorted:=True;
  FPanels.CaseSensitive:=True;
  FPanels.Duplicates:=dupError;
  FPanels.OwnsObjects:=True;
  FHeader:=30;
  FGap:=5;
end;

destructor TGuiDockLayout.Destroy;
begin
  FRoot.Free;
  FPanels.Free;
  inherited;
end;

function TGuiDockLayout.GetCount: Integer;
begin
  Result:=FPanels.Count;
end;

function TGuiDockLayout.GetPanel(AIndex: Integer): TGuiDockPanel;
begin
  Result:=TGuiDockPanel(FPanels.Objects[AIndex]);
end;

function TGuiDockLayout.Find(const AID: String): TGuiDockPanel;
var
  I: Integer;
begin
  if FPanels.Find(AID, I) then Result:=Panels[I] else Result:=nil;
end;

procedure TGuiDockLayout.CheckPanel(APanel: TGuiDockPanel);
begin
  if NOT Assigned(APanel) OR (Find(APanel.ID) <> APanel) then raise EArgumentException.Create('Unknown dock panel');
end;

function TGuiDockLayout.Clone: TGuiDockLayout;
var
  CopyLayout: TGuiDockLayout;

  function CopyGroup(ASource, AParent: TGuiDockNode): TGuiDockNode;
  var
    I: Integer;
    Panel, Item: TGuiDockPanel;
  begin
    Result:=TGuiDockNode.Create;
    try
      Result.FParent:=AParent;
      Result.FOrientation:=ASource.Orientation;
      Result.FRatio:=ASource.Ratio;
      if NOT ASource.Leaf then
      begin
        Result.FFirst:=CopyGroup(ASource.First, Result);
        Result.FSecond:=CopyGroup(ASource.Second, Result);
        Exit;
      end;
      for I:=0 to ASource.Count - 1 do
      begin
        Panel:=ASource[I];
        Item:=TGuiDockPanel.Create;
        Item.FID:=Panel.ID;
        CopyLayout.FPanels.AddObject(Item.ID, Item);
        Item.FVisible:=Panel.Visible;
        Item.FMode:=Panel.Mode;
        Item.FEdge:=Panel.AutoHideEdge;
        Item.FMinimum:=Panel.Minimum;
        Item.FFloatingBounds:=Panel.FloatingBounds;
        Item.FDisplayScale:=Panel.DisplayScale;
        Result.Insert(Item, -1);
        if Panel = FMaximized then CopyLayout.FMaximized:=Item;
      end;
      if Assigned(ASource.Active) then Result.FActive:=CopyLayout.Find(ASource.Active.ID);
    except
      Result.Free;
      raise;
    end;
  end;

begin
  CopyLayout:=TGuiDockLayout.Create;
  try
    FreeAndNil(CopyLayout.FRoot);
    CopyLayout.FRoot:=CopyGroup(FRoot, nil);
    CopyLayout.Arrange(FBounds, FHeader, FGap);
    Result:=CopyLayout;
  except
    CopyLayout.Free;
    raise;
  end;
end;

function TGuiDockLayout.Add(const AID: String; ATarget: TGuiDockPanel; APosition: TGuiDockPosition; AShare: TGuiFloat): TGuiDockPanel;
var
  Group: TGuiDockNode;
  Previous: TGuiDockPanel;
begin
  if (Trim(AID) = '') OR Assigned(Find(AID)) then raise EArgumentException.Create('Missing or duplicate dock ID ' + AID);
  if Assigned(ATarget) then CheckPanel(ATarget);
  if APosition <> gdpCenter then CheckShare(AShare);
  Group:=FRoot;
  while NOT Group.Leaf do Group:=Group.First;
  if NOT Assigned(ATarget) AND (Group.Count > 0) then ATarget:=Group[0];
  if Assigned(ATarget) then Group:=ATarget.Group;
  Result:=TGuiDockPanel.Create;
  try
    Result.FID:=AID;
    Result.FMinimum:=GuiSize(80, 48);
    Result.FDisplayScale:=1;
    Result.FVisible:=True;
    Result.FEdge:=gdpLeft;
    Result.FFloatingBounds:=GuiRect(24, 24, 320, 240);
    FPanels.AddObject(AID, Result);
  except
    Result.Free;
    raise;
  end;
  Previous:=Group.Active;
  FMaximized:=nil;
  Group.Insert(Result, -1);
  if Assigned(ATarget) AND (APosition <> gdpCenter) then
  begin
    Dock(Result, ATarget, APosition, AShare);
    Group.FActive:=Previous;
  end;
end;

procedure TGuiDockLayout.ReplaceChild(AParent, AOld, ANew: TGuiDockNode);
begin
  if NOT Assigned(AParent) then FRoot:=ANew
  else if AParent.First = AOld then AParent.FFirst:=ANew
  else AParent.FSecond:=ANew;
  ANew.FParent:=AParent;
end;

procedure TGuiDockLayout.Extract(APanel: TGuiDockPanel);
var
  Group, Branch, Sibling: TGuiDockNode;
  Index: Integer;
begin
  if FMaximized = APanel then FMaximized:=nil;
  Group:=APanel.Group;
  Index:=Group.IndexOf(APanel);
  Group.FTabs.Delete(Index);
  APanel.FGroup:=nil;
  Group.SelectFallback(Index);
  Branch:=Group.Parent;
  if (Group.Count <> 0) OR NOT Assigned(Branch) then Exit;
  if Branch.First = Group then
  begin
    Sibling:=Branch.Second;
    Branch.FSecond:=nil;
  end else
  begin
    Sibling:=Branch.First;
    Branch.FFirst:=nil;
  end;
  ReplaceChild(Branch.Parent, Branch, Sibling);
  Branch.Free;
end;

procedure TGuiDockLayout.Remove(APanel: TGuiDockPanel);
begin
  CheckPanel(APanel);
  Extract(APanel);
  FPanels.Delete(FPanels.IndexOf(APanel.ID));
end;

procedure TGuiDockLayout.Dock(APanel, ATarget: TGuiDockPanel; APosition: TGuiDockPosition; AShare: TGuiFloat; AIndex: Integer);
var
  Group, Branch, NewGroup: TGuiDockNode;
begin
  CheckPanel(APanel);
  CheckPanel(ATarget);
  if APosition <> gdpCenter then CheckShare(AShare);
  Group:=ATarget.Group;
  if (APosition = gdpCenter) AND (APanel.Group = Group) then
  begin
    if AIndex >= 0 then Reorder(APanel, Min(AIndex, Group.Count - 1));
    Pin(APanel);
    Exit;
  end;
  if (APanel.Group = Group) AND (Group.Count = 1) then raise EArgumentException.Create('Cannot split a single tab from itself');
  FMaximized:=nil;
  Extract(APanel);
  APanel.FMode:=gdmDocked;
  APanel.FVisible:=True;
  if APosition = gdpCenter then
  begin
    Group.Insert(APanel, AIndex);
    Exit;
  end;
  Branch:=TGuiDockNode.Create;
  NewGroup:=TGuiDockNode.Create;
  NewGroup.Insert(APanel, 0);
  ReplaceChild(Group.Parent, Group, Branch);
  Group.FParent:=Branch;
  NewGroup.FParent:=Branch;
  if APosition IN [gdpTop, gdpBottom] then Branch.FOrientation:=goVertical
  else Branch.FOrientation:=goHorizontal;
  if APosition IN [gdpLeft, gdpTop] then
  begin
    Branch.FFirst:=NewGroup;
    Branch.FSecond:=Group;
    Branch.FRatio:=AShare;
  end else
  begin
    Branch.FFirst:=Group;
    Branch.FSecond:=NewGroup;
    Branch.FRatio:=1 - AShare;
  end;
end;

procedure TGuiDockLayout.Reorder(APanel: TGuiDockPanel; AIndex: Integer);
var
  Group: TGuiDockNode;
begin
  CheckPanel(APanel);
  Group:=APanel.Group;
  if (AIndex < 0) OR (AIndex >= Group.Count) then raise EArgumentOutOfRangeException.Create('Invalid tab index');
  Group.FTabs.Move(Group.IndexOf(APanel), AIndex);
end;

procedure TGuiDockLayout.Select(APanel: TGuiDockPanel);
begin
  CheckPanel(APanel);
  if NOT APanel.Docked then raise EArgumentException.Create('Cannot select a hidden or floating tab');
  APanel.Group.FActive:=APanel;
  if Assigned(FMaximized) then FMaximized:=APanel;
end;

procedure TGuiDockLayout.SetVisible(APanel: TGuiDockPanel; AVisible: Boolean);
begin
  CheckPanel(APanel);
  APanel.FVisible:=AVisible;
  if APanel.Docked then Select(APanel)
  else
  begin
    if FMaximized = APanel then FMaximized:=nil;
    APanel.Group.SelectFallback(APanel.Group.IndexOf(APanel));
  end;
end;

procedure TGuiDockLayout.SetMode(APanel: TGuiDockPanel; AMode: TGuiDockMode);
begin
  APanel.FMode:=AMode;
  SetVisible(APanel, True);
end;

procedure TGuiDockLayout.Float(APanel: TGuiDockPanel; const ABounds: TGuiRect; ADesktop: Boolean);
begin
  CheckPanel(APanel);
  APanel.FloatingBounds:=ABounds;
  if ADesktop then SetMode(APanel, gdmDesktop) else SetMode(APanel, gdmFloating);
end;

procedure TGuiDockLayout.AutoHide(APanel: TGuiDockPanel; AEdge: TGuiDockPosition);
begin
  CheckPanel(APanel);
  if AEdge = gdpCenter then raise EArgumentException.Create('Auto-hide requires an edge');
  APanel.FEdge:=AEdge;
  SetMode(APanel, gdmAutoHide);
end;

procedure TGuiDockLayout.Pin(APanel: TGuiDockPanel);
begin
  CheckPanel(APanel);
  SetMode(APanel, gdmDocked);
end;

procedure TGuiDockLayout.Maximize(APanel: TGuiDockPanel);
begin
  if Assigned(APanel) then Select(APanel);
  FMaximized:=APanel;
end;

procedure TGuiDockLayout.ResizeSplit(ANode: TGuiDockNode; ARatio: TGuiFloat);
var
  Ancestor: TGuiDockNode;
begin
  CheckShare(ARatio);
  if NOT Assigned(ANode) OR ANode.Leaf then raise EArgumentException.Create('Expected a split');
  Ancestor:=ANode;
  while Assigned(Ancestor.Parent) do Ancestor:=Ancestor.Parent;
  if Ancestor <> FRoot then raise EArgumentException.Create('Split belongs to a different layout');
  ANode.FRatio:=ARatio;
end;

procedure TGuiDockLayout.Arrange(const ABounds: TGuiRect; AHeader: TGuiFloat; AGap: TGuiFloat);
begin
  if NOT ValidBounds(ABounds) OR NOT ValidSize(AHeader) OR NOT ValidSize(AGap) then raise EArgumentException.Create('Invalid dock metrics');
  FHeader:=AHeader;
  FGap:=AGap;
  FBounds:=ABounds;
  FRoot.Measure(AHeader, AGap, FMaximized);
  FRoot.Arrange(ABounds, AGap);
end;

function TGuiDockLayout.Preview(APanel, ATarget: TGuiDockPanel; APosition: TGuiDockPosition; AShare: TGuiFloat; out ABounds: TGuiRect): Boolean;
var
  Trial: TGuiDockLayout;
  I: Integer;
  Panel, Target: TGuiDockPanel;
  Group: TGuiDockNode;
begin
  CheckPanel(APanel);
  CheckPanel(ATarget);
  ABounds:=Default(TGuiRect);
  Result:=False;
  if NOT ATarget.Docked then Exit;
  if (APosition <> gdpCenter) AND (APanel = ATarget) then
  begin
    Group:=ATarget.Group;
    for I:=0 to Group.Count - 1 do
      if (Group[I] <> APanel) AND Group[I].Docked then
      begin
        ATarget:=Group[I];
        Break;
      end;
    if ATarget = APanel then Exit;
  end;
  { Layout the actual move on an independent tree. This also accounts for the
    source branch collapsing and the target inheriting its space. }
  Trial:=Clone;
  try
    Panel:=Trial.Find(APanel.ID);
    Target:=Trial.Find(ATarget.ID);
    Trial.Dock(Panel, Target, APosition, AShare);
    Trial.Arrange(FBounds, FHeader, FGap);
    Group:=Panel.Group;
    if (Trial.Root.Minimum.Width > FBounds.Width) OR (Trial.Root.Minimum.Height > FBounds.Height) then Exit;
    if NOT Group.Occupied then Exit;
    ABounds:=Group.Bounds;
    Result:=True;
  finally
    Trial.Free;
  end;
end;

{ Versioned binary format. Never serialize object addresses or record padding. }
const
  DOCK_MAGIC = $314B4344;
  DOCK_MAX_PANELS = 4096;
  DOCK_MAX_DEPTH = 64;

procedure TGuiDockLayout.WriteTo(AStream: TStream);

  procedure WriteInt(AValue: Integer);
  begin
    AStream.WriteBuffer(AValue, SizeOf(AValue));
  end;

  procedure WriteNumber(AValue: Single);
  begin
    AStream.WriteBuffer(AValue, SizeOf(AValue));
  end;

  procedure WriteGroup(AGroup: TGuiDockNode; ADepth: Integer);
  var
    I: Integer;
    Panel: TGuiDockPanel;
    ID: UTF8String;
  begin
    if ADepth > DOCK_MAX_DEPTH then raise EWriteError.Create('Too many nested splits');
    if NOT AGroup.Leaf then
    begin
      WriteInt(1 + Ord(AGroup.Orientation));
      WriteNumber(AGroup.Ratio);
      WriteGroup(AGroup.First, ADepth + 1);
      WriteGroup(AGroup.Second, ADepth + 1);
      Exit;
    end;
    WriteInt(0);
    WriteInt(AGroup.Count);
    WriteInt(AGroup.IndexOf(AGroup.Active));
    for I:=0 to AGroup.Count - 1 do
    begin
      Panel:=AGroup[I];
      ID:=UTF8Encode(UnicodeString(Panel.ID));
      if Length(ID) > 1024 then raise EWriteError.Create('Dock panel ID too long');
      WriteInt(Length(ID));
      AStream.WriteBuffer(ID[1], Length(ID));
      WriteInt(Ord(Panel.Visible));
      WriteInt(Ord(Panel.Mode));
      WriteInt(Ord(Panel.AutoHideEdge));
      WriteInt(Ord(Panel = FMaximized));
      WriteNumber(Panel.FloatingBounds.Left);
      WriteNumber(Panel.FloatingBounds.Top);
      WriteNumber(Panel.FloatingBounds.Width);
      WriteNumber(Panel.FloatingBounds.Height);
      WriteNumber(Panel.DisplayScale);
    end;
  end;

begin
  if Count > DOCK_MAX_PANELS then raise EWriteError.Create('Too many dock panels');
  WriteInt(DOCK_MAGIC);
  WriteGroup(FRoot, 0);
end;

class function TGuiDockLayout.ReadFrom(AStream: TStream): TGuiDockLayout;
var
  Layout: TGuiDockLayout;

  function ReadInt(AMin, AMax: Integer): Integer;
  begin
    AStream.ReadBuffer(Result, SizeOf(Result));
    if (Result < AMin) OR (Result > AMax) then raise EReadError.Create('Invalid dock layout data');
  end;

  function ReadNumber: Single;
  begin
    AStream.ReadBuffer(Result, SizeOf(Result));
    if IsNan(Result) OR IsInfinite(Result) then raise EReadError.Create('Invalid dock metric');
  end;

  procedure ReadGroup(AGroup: TGuiDockNode; ADepth: Integer);
  var
    Kind, TabCount, ActiveIndex, I, Size: Integer;
    ID: UTF8String;
    Name: String;
    Panel: TGuiDockPanel;
    R: TGuiRect;
  begin
    if ADepth > DOCK_MAX_DEPTH then raise EReadError.Create('Too many nested splits');
    Kind:=ReadInt(0, 2);
    if Kind <> 0 then
    begin
      AGroup.FOrientation:=TGuiOrientation(Kind - 1);
      AGroup.FRatio:=ReadNumber;
      CheckShare(AGroup.FRatio);
      AGroup.FFirst:=TGuiDockNode.Create;
      AGroup.FFirst.FParent:=AGroup;
      ReadGroup(AGroup.First, ADepth + 1);
      AGroup.FSecond:=TGuiDockNode.Create;
      AGroup.FSecond.FParent:=AGroup;
      ReadGroup(AGroup.Second, ADepth + 1);
      Exit;
    end;
    TabCount:=ReadInt(Ord(ADepth > 0), DOCK_MAX_PANELS - Layout.Count);
    ActiveIndex:=ReadInt(-1, TabCount - 1);
    for I:=0 to TabCount - 1 do
    begin
      Size:=ReadInt(1, 1024);
      SetLength(ID, Size);
      AStream.ReadBuffer(ID[1], Size);
      Name:=String(UTF8ToString(ID));
      if (Trim(Name) = '') OR (UTF8Encode(UnicodeString(Name)) <> ID) OR Assigned(Layout.Find(Name)) then
        raise EReadError.Create('Invalid or duplicate dock ID');
      Panel:=TGuiDockPanel.Create;
      Panel.FID:=Name;
      Layout.FPanels.AddObject(Name, Panel);
      Panel.FMinimum:=GuiSize(80, 48);
      Panel.FVisible:=ReadInt(0, 1) <> 0;
      Panel.FMode:=TGuiDockMode(ReadInt(0, Ord(High(TGuiDockMode))));
      Panel.FEdge:=TGuiDockPosition(ReadInt(1, Ord(High(TGuiDockPosition))));
      if ReadInt(0, 1) <> 0 then
      begin
        if Assigned(Layout.FMaximized) OR (ActiveIndex <> I) then raise EReadError.Create('Invalid maximized panel');
        Layout.FMaximized:=Panel;
      end;
      R.Left:=ReadNumber;
      R.Top:=ReadNumber;
      R.Width:=ReadNumber;
      R.Height:=ReadNumber;
      Panel.FloatingBounds:=R;
      Panel.DisplayScale:=ReadNumber;
      AGroup.Insert(Panel, I);
    end;
    if ActiveIndex >= 0 then
    begin
      AGroup.FActive:=AGroup[ActiveIndex];
      if NOT AGroup.Active.Docked then raise EReadError.Create('Inactive panel selected');
    end
    else if Assigned(AGroup.Active) then raise EReadError.Create('Missing selection');
  end;

begin
  ReadInt(DOCK_MAGIC, DOCK_MAGIC);
  Layout:=TGuiDockLayout.Create;
  try
    ReadGroup(Layout.Root, 0);
    Result:=Layout;
  except
    Layout.Free;
    raise;
  end;
end;

end.
