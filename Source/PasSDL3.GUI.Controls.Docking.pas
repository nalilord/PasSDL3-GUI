unit PasSDL3.GUI.Controls.Docking;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Dialogs, PasSDL3.GUI.Docking.Model, PasSDL3.GUI.Docking.Workspaces;

type
  TGuiDocumentTabs = class;
  TGuiDocumentEvent = procedure(Sender: TGuiControl; const AID: String) of object;
  TGuiDocumentCloseEvent = procedure(Sender: TGuiControl; const AID: String; var AAllow: Boolean) of object;

  { Where a tab would land. Without a target it stays where it is. }
  TGuiDockDrop = record
  private
    FTargetID: String;
    FPosition: TGuiDockPosition;
    FIndex: Integer;
    FBounds: TGuiRect;
  public
    property TargetID: String read FTargetID;
    property Position: TGuiDockPosition read FPosition;
    { The place among the tabs of the target, or -1. }
    property Index: Integer read FIndex;
    property Bounds: TGuiRect read FBounds;
  end;

  TGuiDocumentTabs = class(TGuiContainer)
  private
    FLayout: TGuiDockLayout;
    FWindows: TStringList;
    FScope: TGuiToolFloatScope;
    FSelected, FPressedID, FPeekID: String;
    FStartPoint, FCurrentPoint: TGuiPoint;
    FSplit: TGuiDockNode;
    FStartRatio: TGuiFloat;
    FHeaderHeight, FTabWidth, FGap: TGuiFloat;
    FClient: TGuiRect;
    FDrop: TGuiDockDrop;
    FDragging, FClosing, FCanSplit, FDestroying: Boolean;
    FOnSelect: TGuiDocumentEvent;
    FOnCloseQuery: TGuiDocumentCloseEvent;
    FOnClose: TGuiDocumentEvent;
    function GetCount: Integer;
    function GetPanel(const AID: String): TGuiDockPanel;
    function GetWindow(const AID: String): TGuiDialog;
    function GetModified(const AID: String): Boolean;
    procedure SetModified(const AID: String; AValue: Boolean);
    procedure SetScope(AValue: TGuiToolFloatScope);
    procedure SetHeaderHeight(AValue: TGuiFloat);
    procedure SetTabWidth(AValue: TGuiFloat);
    function CreateDocument(const AID, ACaption: String; ATarget: TGuiDockPanel; APosition: TGuiDockPosition;
      AShare: TGuiFloat): TGuiPanel;
    procedure Removed(const AID: String);
    procedure ResetDrag(ACancel: Boolean);
    procedure Refresh;
    procedure FocusPanel(APanel: TGuiDockPanel);
    procedure PickFallback;
    function CloseRect(const ATab: TGuiRect): TGuiRect;
    function Local(const APoint: TGuiPoint): TGuiPoint;
    function ScreenRect(const ARect: TGuiRect): TGuiRect;
    function PanelAt(const APoint: TGuiPoint): TGuiDockPanel;
    function EdgeArea(AEdge: TGuiDockPosition): TGuiRect;
    procedure DrawTab(ACanvas: TGuiCanvas; APanel: TGuiDockPanel);
    procedure DrawTree(ACanvas: TGuiCanvas; ANode: TGuiDockNode);
    procedure UpdateDrop(const APoint: TGuiPoint);
    procedure FinishDrop;
    procedure StepTab(ADirection: Integer);
    procedure LayoutWindow(APanel: TGuiDockPanel);
    procedure CaptureFloats;
  protected
    FWorkspaces: TGuiDockWorkspaces;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure ClosePopup; override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddDocument(const AID, ACaption: String): TGuiPanel;
    procedure RemoveDocument(const AID: String);
    procedure Select(const AID: String);
    function CloseDocument(const AID: String): Boolean;
    procedure Detach(const AID: String; const ABounds: TGuiRect; ADesktop: Boolean = False);
    procedure Redock(const AID: String);
    procedure MoveTab(const AID: String; AIndex: Integer);
    function TabRect(const AID: String): TGuiRect;
    { For designers that drag tabs themselves. Points and bounds are absolute. }
    function FindDrop(const AID: String; const APoint: TGuiPoint): TGuiDockDrop;
    procedure ApplyDrop(const AID: String; const ADrop: TGuiDockDrop);
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    function SuppressReleaseClick: Boolean; override;
    property Count: Integer read GetCount;
    property SelectedID: String read FSelected write Select;
    property Panels[const AID: String]: TGuiDockPanel read GetPanel;
    property Windows[const AID: String]: TGuiDialog read GetWindow;
    property Modified[const AID: String]: Boolean read GetModified write SetModified;
    property FloatScope: TGuiToolFloatScope read FScope write SetScope;
    property HeaderHeight: TGuiFloat read FHeaderHeight write SetHeaderHeight;
    property TabWidth: TGuiFloat read FTabWidth write SetTabWidth;
    { Call InvalidateLayout after changing it. }
    property Layout: TGuiDockLayout read FLayout;
    property Dragging: Boolean read FDragging;
    property PreviewBounds: TGuiRect read FDrop.FBounds;
    property OnSelect: TGuiDocumentEvent read FOnSelect write FOnSelect;
    property OnCloseQuery: TGuiDocumentCloseEvent read FOnCloseQuery write FOnCloseQuery;
    property OnClose: TGuiDocumentEvent read FOnClose write FOnClose;
  end;

  TGuiDockSpace = class(TGuiDocumentTabs)
  public
    constructor Create; override;
    function AddPanel(const AID, ACaption: String; const ATarget: String = ''; APosition: TGuiDockPosition = gdpCenter;
      AShare: TGuiFloat = 0.5): TGuiPanel;
    procedure Dock(const AID, ATarget: String; APosition: TGuiDockPosition; AShare: TGuiFloat = 0.5; AIndex: Integer = -1);
    procedure AutoHide(const AID: String; AEdge: TGuiDockPosition);
    procedure Reveal(const AID: String);
    procedure Maximize(const AID: String);
    procedure Restore;
    procedure SaveLayout(const AName: String);
    procedure RestoreLayout(const AName: String);
    property Workspaces: TGuiDockWorkspaces read FWorkspaces;
  end;

implementation

type
  { One host per document. Switching tabs never reparents its client controls. }
  TDocumentHost = class(TGuiDialog)
  private
    FOwner: TGuiDocumentTabs;
    FID: String;
    FModified, FTearing, FTitleDrag: Boolean;
    FOriginalActive: String;
    FDragOrigin: TGuiPoint;
  protected
    function DefaultTitleBarHeight: TGuiFloat; override;
  public
    destructor Destroy; override;
    procedure Close(AModalResult: TGuiModalResult = gmrClose); override;
    function ActivateWindow: Boolean; override;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    function GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean; override;
    function DesktopDock(AStage: TGuiDesktopDragStage; const APoint: TGuiPoint): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

function TDocumentHost.DefaultTitleBarHeight: TGuiFloat;
begin
  Result:=26;
end;

destructor TDocumentHost.Destroy;
begin
  if Assigned(FOwner) then FOwner.Removed(FID);
  inherited;
end;

procedure TDocumentHost.Close(AModalResult: TGuiModalResult);
begin
  if Assigned(FOwner) then FOwner.CloseDocument(FID) else inherited;
end;

function TDocumentHost.ActivateWindow: Boolean;
begin
  if Assigned(FOwner) then FOwner.FSelected:=FID;
  Result:=inherited ActivateWindow;
end;

function TDocumentHost.GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean;
begin
  if NOT FTearing then Exit(inherited GetWorkspaceDrag(AStartAlign, AStartBounds, AOffset));
  AStartAlign:=gaNone;
  AStartBounds:=Bounds;
  AOffset:=GuiPoint(20, 12);
  Result:=True;
end;

function TDocumentHost.DesktopDock(AStage: TGuiDesktopDragStage; const APoint: TGuiPoint): Boolean;
var
  ActiveID: String;
begin
  Result:=False;
  if NOT Assigned(FOwner) then Exit;
  if AStage IN [gddsRedock, gddsCancel] then
  begin
    FOwner.ResetDrag(True);
    Result:=FTearing OR (AStage = gddsRedock);
    FTearing:=False;
    if NOT Result then Exit;
    ActiveID:=FOriginalActive;
    if (AStage = gddsCancel) AND Assigned(FOwner.FLayout.Find(ActiveID)) AND (ActiveID <> FID) then
    begin
      ReturnToWorkspace;
      FOwner.FLayout.Pin(FOwner.Panels[FID]);
      FOwner.Select(ActiveID);
    end
    else FOwner.Redock(FID);
    Exit;
  end;
  FOwner.FPressedID:=FID;
  FOwner.FDragging:=True;
  FOwner.UpdateDrop(APoint);
  if AStage <> gddsDrop then Exit;
  FTearing:=False;
  if FOwner.FDrop.TargetID <> '' then
  begin
    ReturnToWorkspace;
    Result:=True;
    FOwner.FinishDrop;
  end
  else FOwner.ResetDrag(False);
end;

procedure TDocumentHost.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Clicks >= 2) AND (AEvent.Button = gmbLeft) AND
    Assigned(FOwner) AND (WindowMode <> gdwmEmbedded) AND IsTitleDragPoint(AEvent.Position) then
  begin
    AEvent.Handled:=True;
    FOwner.Redock(FID);
    Exit;
  end;
  if (WindowMode = gdwmEmbedded) AND (AEvent.Kind = gekKeyDown) then Exit;
  if Assigned(FOwner) AND NOT DesktopFloating then
  begin
    if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
    begin
      FTitleDrag:=IsTitleDragPoint(AEvent.Position);
      FDragOrigin:=AEvent.Position;
    end;
    if FTitleDrag AND ((AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27))) then
    begin
      FTitleDrag:=False;
      FOwner.ResetDrag(True);
    end;
    if FTitleDrag AND (AEvent.Kind = gekMouseMove) AND
      (Abs(AEvent.Position.X - FDragOrigin.X) + Abs(AEvent.Position.Y - FDragOrigin.Y) >= 5) then
      DesktopDock(gddsPreview, AEvent.Position);
    if FTitleDrag AND (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
    begin
      FTitleDrag:=False;
      if FOwner.FDragging then
      begin
        AEvent.Handled:=True;
        inherited;
        DesktopDock(gddsDrop, AEvent.Position);
        Exit;
      end;
    end;
  end;
  inherited;
end;

constructor TGuiDocumentTabs.Create;
begin
  inherited;
  FLayout:=TGuiDockLayout.Create;
  FWindows:=TStringList.Create;
  FWindows.CaseSensitive:=True;
  FWindows.Sorted:=True;
  FWorkspaces:=TGuiDockWorkspaces.Create;
  FHeaderHeight:=32;
  FTabWidth:=160;
  FGap:=5;
  ClipChildren:=True;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 560, 340);
end;

destructor TGuiDocumentTabs.Destroy;
var
  I: Integer;
begin
  FDestroying:=True;
  if Assigned(FWindows) then
    for I:=0 to FWindows.Count - 1 do TDocumentHost(FWindows.Objects[I]).FOwner:=nil;
  FWorkspaces.Free;
  FWindows.Free;
  FLayout.Free;
  inherited;
end;

constructor TGuiDockSpace.Create;
begin
  inherited;
  FCanSplit:=True;
end;

function TGuiDocumentTabs.GetCount: Integer;
begin
  Result:=FLayout.Count;
end;

function TGuiDocumentTabs.GetPanel(const AID: String): TGuiDockPanel;
begin
  Result:=FLayout.Find(AID);
  if NOT Assigned(Result) then raise EArgumentException.Create('Unknown document ' + AID);
end;

function TGuiDocumentTabs.GetWindow(const AID: String): TGuiDialog;
var
  Index: Integer;
begin
  if NOT FWindows.Find(AID, Index) then raise EArgumentException.Create('Unknown document ' + AID);
  Result:=TDocumentHost(FWindows.Objects[Index]);
end;

function TGuiDocumentTabs.GetModified(const AID: String): Boolean;
begin
  Result:=TDocumentHost(Windows[AID]).FModified;
end;

procedure TGuiDocumentTabs.SetModified(const AID: String; AValue: Boolean);
begin
  TDocumentHost(Windows[AID]).FModified:=AValue;
end;

procedure TGuiDocumentTabs.SetScope(AValue: TGuiToolFloatScope);
var
  I: Integer;
  Panel: TGuiDockPanel;
begin
  FScope:=AValue;
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    Windows[Panel.ID].FloatScope:=AValue;
    if (Panel.Mode = gdmDesktop) AND (AValue = gtfsWorkspace) then
      FLayout.Float(Panel, Windows[Panel.ID].Bounds);
  end;
  InvalidateLayout;
end;

procedure TGuiDocumentTabs.SetHeaderHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 18) then raise EArgumentException.Create('Invalid tab height');
  FHeaderHeight:=AValue;
  InvalidateLayout;
end;

procedure TGuiDocumentTabs.SetTabWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 48) then raise EArgumentException.Create('Invalid tab width');
  FTabWidth:=AValue;
  InvalidateLayout;
end;

function TGuiDocumentTabs.AddDocument(const AID, ACaption: String): TGuiPanel;
begin
  Result:=CreateDocument(AID, ACaption, nil, gdpCenter, 0.5);
end;

function TGuiDocumentTabs.CreateDocument(const AID, ACaption: String; ATarget: TGuiDockPanel; APosition: TGuiDockPosition;
  AShare: TGuiFloat): TGuiPanel;
var
  Host: TDocumentHost;
  Panel: TGuiDockPanel;
begin
  ResetDrag(True);
  Panel:=FLayout.Add(AID, ATarget, APosition, AShare);
  try
    Host:=TDocumentHost.Create;
    try
      Host.FID:=AID;
      Host.Title:=ACaption;
      Host.Name:=AID;
      Host.TitleButtons:=[gdbClose];
      Host.MinWidth:=80;
      Host.MinHeight:=48;
      Host.ShowTitleBar:=False;
      Host.Padding:=GuiBox(1);
      Host.FloatScope:=FScope;
      Result:=Host.ClientPanel;
      inherited Add(Host);
      FWindows.AddObject(AID, Host);
      Host.FOwner:=Self;
    except
      Host.Free;
      raise;
    end;
  except
    FLayout.Remove(Panel);
    raise;
  end;
  FSelected:=AID;
  InvalidateLayout;
end;

function TGuiDockSpace.AddPanel(const AID, ACaption: String; const ATarget: String; APosition: TGuiDockPosition;
  AShare: TGuiFloat): TGuiPanel;
var
  Target: TGuiDockPanel;
begin
  if ATarget <> '' then Target:=Panels[ATarget] else Target:=nil;
  Result:=CreateDocument(AID, ACaption, Target, APosition, AShare);
end;

procedure TGuiDocumentTabs.Removed(const AID: String);
var
  Panel: TGuiDockPanel;
begin
  if FDestroying then Exit;
  Panel:=FLayout.Find(AID);
  if NOT Assigned(Panel) then Exit;
  ResetDrag(True);
  if FPeekID = AID then FPeekID:='';
  FWindows.Delete(FWindows.IndexOf(AID));
  FLayout.Remove(Panel);
  if FSelected = AID then PickFallback;
  InvalidateLayout;
end;

procedure TGuiDocumentTabs.RemoveDocument(const AID: String);
begin
  Windows[AID].Free;
end;

procedure TGuiDocumentTabs.PickFallback;
var
  I: Integer;
  Panel: TGuiDockPanel;
begin
  FSelected:='';
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    if Panel.Group.Active = Panel then
    begin
      FSelected:=Panel.ID;
      Exit;
    end;
  end;
end;

procedure TGuiDocumentTabs.Refresh;
begin
  Arrange(Bounds);
  InvalidateLayout;
end;

procedure TGuiDocumentTabs.FocusPanel(APanel: TGuiDockPanel);
var
  Host: TGuiDialog;
begin
  Host:=Windows[APanel.ID];
  if NOT Assigned(Context) OR Host.DesktopFloating OR NOT Host.Visible then Exit;
  if Context.ControlContains(Host, Context.FocusedControl) then Exit;
  if NOT Context.RestoreFocusWithin(Host, nil) then Context.SetFocus(Self);
end;

procedure TGuiDocumentTabs.Select(const AID: String);
var
  Panel: TGuiDockPanel;
  Changed: Boolean;
begin
  Panel:=Panels[AID];
  Changed:=FSelected <> AID;
  if NOT Panel.Visible then FLayout.SetVisible(Panel, True);
  if Panel.Docked then FLayout.Select(Panel);
  FSelected:=AID;
  if Panel.Mode = gdmAutoHide then FPeekID:=AID else FPeekID:='';
  Refresh;
  if Panel.Mode IN [gdmAutoHide, gdmFloating] then Windows[AID].BringToFront;
  FocusPanel(Panel);
  if Changed AND Assigned(FOnSelect) then FOnSelect(Self, AID);
end;

function TGuiDocumentTabs.CloseDocument(const AID: String): Boolean;
var
  Allow: Boolean;
  ID: String;
  Panel: TGuiDockPanel;
  Guard: TControlGuard;
begin
  ID:=AID;
  Panel:=Panels[ID];
  Result:=False;
  if NOT Panel.Visible then Exit;
  Allow:=True;
  BeginGuard(Guard);
  try
    if Assigned(FOnCloseQuery) then FOnCloseQuery(Self, ID, Allow);
    if NOT Guard.Alive OR NOT Allow OR (FLayout.Find(ID) <> Panel) then Exit;
    Windows[ID].ReturnToWorkspace;
    FLayout.SetVisible(Panel, False);
    if FPeekID = ID then FPeekID:='';
    if FSelected = ID then
    begin
      if Assigned(Panel.Group.Active) then FSelected:=Panel.Group.Active.ID else PickFallback;
    end;
    Refresh;
    if FSelected <> '' then FocusPanel(Panels[FSelected]);
    Result:=True;
    if Assigned(FOnClose) then FOnClose(Self, ID);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiDocumentTabs.Detach(const AID: String; const ABounds: TGuiRect; ADesktop: Boolean);
var
  Panel: TGuiDockPanel;
  Host: TGuiDialog;
begin
  Panel:=Panels[AID];
  Host:=Windows[AID];
  if Host.DesktopFloating then Host.ReturnToWorkspace;
  FLayout.Float(Panel, ABounds);
  FSelected:=AID;
  FPeekID:='';
  Host.WindowMode:=gdwmResizable;
  Host.ShowTitleBar:=True;
  Host.Arrange(ABounds);
  Host.Visible:=True;
  Host.BringToFront;
  if ADesktop AND (FScope = gtfsDesktop) AND Host.FloatOnDesktop then FLayout.Float(Panel, ABounds, True);
  Refresh;
  FocusPanel(Panel);
end;

procedure TGuiDocumentTabs.Redock(const AID: String);
begin
  Windows[AID].ReturnToWorkspace;
  FLayout.Pin(Panels[AID]);
  Select(AID);
end;

procedure TGuiDocumentTabs.MoveTab(const AID: String; AIndex: Integer);
begin
  FLayout.Reorder(Panels[AID], AIndex);
  InvalidateLayout;
end;

procedure TGuiDockSpace.Dock(const AID, ATarget: String; APosition: TGuiDockPosition; AShare: TGuiFloat; AIndex: Integer);
begin
  FLayout.Dock(Panels[AID], Panels[ATarget], APosition, AShare, AIndex);
  Windows[AID].ReturnToWorkspace;
  Select(AID);
end;

procedure TGuiDockSpace.AutoHide(const AID: String; AEdge: TGuiDockPosition);
begin
  FLayout.AutoHide(Panels[AID], AEdge);
  Windows[AID].ReturnToWorkspace;
  FPeekID:='';
  if FSelected = AID then PickFallback;
  Refresh;
end;

procedure TGuiDockSpace.Reveal(const AID: String);
begin
  if Panels[AID].Mode <> gdmAutoHide then raise EArgumentException.Create('Expected an auto-hidden panel');
  Select(AID);
end;

procedure TGuiDockSpace.Maximize(const AID: String);
begin
  FLayout.Maximize(Panels[AID]);
  FSelected:=AID;
  FPeekID:='';
  Refresh;
end;

procedure TGuiDockSpace.Restore;
begin
  FLayout.Maximize(nil);
  Refresh;
end;

function TGuiDocumentTabs.Local(const APoint: TGuiPoint): TGuiPoint;
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiPoint(APoint.X - R.Left, APoint.Y - R.Top);
end;

function TGuiDocumentTabs.ScreenRect(const ARect: TGuiRect): TGuiRect;
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(ARect.Left + R.Left, ARect.Top + R.Top, ARect.Width, ARect.Height);
end;

function TGuiDocumentTabs.EdgeArea(AEdge: TGuiDockPosition): TGuiRect;
var
  I: Integer;
  Panel: TGuiDockPanel;
  W, H: TGuiFloat;
begin
  Result:=Default(TGuiRect);
  W:=Min(86, Bounds.Width / 4);
  H:=Min(FHeaderHeight, Bounds.Height / 4);
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    if NOT Panel.Visible OR (Panel.Mode <> gdmAutoHide) OR (Panel.AutoHideEdge <> AEdge) then Continue;
    case AEdge of
      gdpLeft: Result:=GuiRect(0, H, W, Bounds.Height - 2 * H);
      gdpRight: Result:=GuiRect(Bounds.Width - W, H, W, Bounds.Height - 2 * H);
      gdpTop: Result:=GuiRect(0, 0, Bounds.Width, H);
      gdpBottom: Result:=GuiRect(0, Bounds.Height - H, Bounds.Width, H);
    end;
    Exit;
  end;
end;

procedure TGuiDocumentTabs.CaptureFloats;
var
  R: TGuiRect;
  Scale: TGuiFloat;
  I: Integer;
  Panel: TGuiDockPanel;
  Host: TGuiDialog;
begin
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    Host:=Windows[Panel.ID];
    if NOT Panel.Visible OR NOT (Panel.Mode IN [gdmDesktop, gdmFloating]) then Continue;
    if Host.DesktopFloating then
    begin
      if Host.DesktopPlacement(R, Scale) then
      begin
        FLayout.Float(Panel, R, True);
        Panel.DisplayScale:=Scale;
      end;
    end
    else if (Host.WindowMode <> gdwmEmbedded) AND (Host.WindowState = gdsNormal) AND (Host.Bounds.Width > 0) AND (Host.Bounds.Height > 0) then
      FLayout.Float(Panel, Host.Bounds);
  end;
end;

procedure TGuiDocumentTabs.LayoutWindow(APanel: TGuiDockPanel);
var
  R: TGuiRect;
  Host: TGuiDialog;
  H: TGuiFloat;
begin
  Host:=Windows[APanel.ID];
  if Host.DesktopFloating then Exit;
  Host.Visible:=APanel.Visible AND (((APanel.Group.Active = APanel) AND APanel.Group.Occupied) OR
    (APanel.Mode IN [gdmDesktop, gdmFloating]) OR (FPeekID = APanel.ID));
  if NOT Host.Visible then Exit;
  if APanel.Mode IN [gdmDesktop, gdmFloating] then
  begin
    if Host.WindowMode <> gdwmResizable then Host.WindowMode:=gdwmResizable;
    Host.ShowTitleBar:=True;
    R:=APanel.FloatingBounds;
    R.Width:=Min(Bounds.Width, Max(APanel.Minimum.Width, R.Width));
    R.Height:=Min(Bounds.Height, Max(APanel.Minimum.Height + Host.TitleBarHeight, R.Height));
    R.Left:=EnsureRange(R.Left, 0, Max(0, Bounds.Width - R.Width));
    R.Top:=EnsureRange(R.Top, 0, Max(0, Bounds.Height - R.Height));
  end else
  begin
    Host.WindowMode:=gdwmEmbedded;
    Host.ShowTitleBar:=False;
    if APanel.Docked then
    begin
      R:=APanel.Group.Bounds;
      H:=Min(FHeaderHeight, R.Height);
      R.Top:=R.Top + H;
      R.Height:=R.Height - H;
    end else
    begin
      R:=FClient;
      case APanel.AutoHideEdge of
        gdpLeft, gdpRight:
        begin
          R.Width:=Min(R.Width, Max(APanel.Minimum.Width, APanel.FloatingBounds.Width));
          if APanel.AutoHideEdge = gdpRight then R.Left:=FClient.Left + FClient.Width - R.Width;
        end;
        gdpTop, gdpBottom:
        begin
          R.Height:=Min(R.Height, Max(APanel.Minimum.Height, APanel.FloatingBounds.Height));
          if APanel.AutoHideEdge = gdpBottom then R.Top:=FClient.Top + FClient.Height - R.Height;
        end;
      end;
    end;
  end;
  Host.Padding:=GuiBoxLTRB(1, 1 + Ord(Host.ShowTitleBar) * Host.TitleBarHeight, 1, 1);
  Host.Arrange(R);
end;

procedure TGuiDocumentTabs.Arrange(const ABounds: TGuiRect);
var
  I: Integer;
  Panel: TGuiDockPanel;
begin
  Bounds:=ABounds;
  CaptureFloats;
  FClient:=GuiRect(EdgeArea(gdpLeft).Width, EdgeArea(gdpTop).Height, 0, 0);
  FClient.Width:=Max(0, Bounds.Width - FClient.Left - EdgeArea(gdpRight).Width);
  FClient.Height:=Max(0, Bounds.Height - FClient.Top - EdgeArea(gdpBottom).Height);
  FLayout.Arrange(FClient, FHeaderHeight, FGap);
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    LayoutWindow(Panel);
  end;
  CompleteArrange;
end;

function TGuiDocumentTabs.TabRect(const AID: String): TGuiRect;
var
  Panel, Other: TGuiDockPanel;
  Group: TGuiDockNode;
  R: TGuiRect;
  I, N, Index, First, Active, Slots: Integer;
  W: TGuiFloat;
begin
  Result:=Default(TGuiRect);
  Panel:=Panels[AID];
  if NOT Panel.Visible then Exit;
  N:=0;
  Index:=0;
  Active:=0;
  if Panel.Mode = gdmAutoHide then
  begin
    R:=EdgeArea(Panel.AutoHideEdge);
    for I:=0 to Count - 1 do
    begin
      Other:=FLayout.Panels[I];
      if NOT Other.Visible OR (Other.Mode <> gdmAutoHide) OR (Other.AutoHideEdge <> Panel.AutoHideEdge) then Continue;
      if Other = Panel then Index:=N;
      Inc(N);
    end;
    if Panel.AutoHideEdge IN [gdpLeft, gdpRight] then
    begin
      R.Height:=Min(FHeaderHeight, R.Height / N);
      R.Top:=R.Top + Index * R.Height;
    end else
    begin
      R.Width:=Min(FTabWidth, R.Width / N);
      R.Left:=R.Left + Index * R.Width;
    end;
    Exit(ScreenRect(R));
  end;
  Group:=Panel.Group;
  if NOT Panel.Docked OR NOT Group.Occupied then Exit;
  R:=Group.Bounds;
  if R.Width <= 0 then Exit;
  for I:=0 to Group.Count - 1 do
    if Group[I].Docked then
    begin
      if Group[I] = Panel then Index:=N;
      if Group[I] = Group.Active then Active:=N;
      Inc(N);
    end;
  Slots:=Min(N, Max(1, Trunc(R.Width / 78)));
  First:=EnsureRange(Active - Slots + 1, 0, N - Slots);
  if (Index < First) OR (Index >= First + Slots) then Exit;
  W:=Min(FTabWidth, R.Width / Slots);
  Result:=ScreenRect(GuiRect(R.Left + (Index - First) * W, R.Top, W, Min(FHeaderHeight, R.Height)));
end;

function TGuiDocumentTabs.PanelAt(const APoint: TGuiPoint): TGuiDockPanel;
var
  I: Integer;
begin
  for I:=0 to Count - 1 do
    if GuiRectContains(TabRect(FLayout.Panels[I].ID), APoint) then Exit(FLayout.Panels[I]);
  Result:=nil;
end;

function TGuiDocumentTabs.CloseRect(const ATab: TGuiRect): TGuiRect;
begin
  if ATab.Width < 56 then Exit(Default(TGuiRect));
  Result:=GuiRect(ATab.Left + ATab.Width - 24, ATab.Top + (ATab.Height - 20) / 2, 20, 20);
end;

procedure TGuiDocumentTabs.DrawTab(ACanvas: TGuiCanvas; APanel: TGuiDockPanel);
var
  R, LabelRect, Button: TGuiRect;
  Active, Hot, CloseHot, Pinned: Boolean;
  Ink, Accent, Fill: TGuiColor;
  X, Y: TGuiFloat;
begin
  R:=TabRect(APanel.ID);
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  Pinned:=APanel.Docked;
  Active:=(APanel.Group.Active = APanel) OR (FPeekID = APanel.ID);
  Hot:=Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition);
  Button:=CloseRect(R);
  CloseHot:=Hot AND GuiRectContains(Button, Context.MousePosition);
  Accent:=Style.FocusedBorderColor;
  Ink:=Style.TextColor;
  Fill:=Style.BackgroundColor;
  if Active then Fill:=GuiMixColor(Fill, Accent, 0.12)
  else if Hot then Fill:=Style.HoverBackgroundColor
  else Ink:=GuiMixColor(Ink, Fill, 0.32);
  ACanvas.PushClipRect(R);
  try
    ACanvas.FillRect(R, Fill);
    ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top + 5, 1, Max(0, R.Height - 10)), Style.BorderColor);
    if Active then ACanvas.FillRect(GuiRect(R.Left, R.Top + R.Height - 2, R.Width, 2), Accent);
    LabelRect:=GuiInflateRect(R, GuiBoxLTRB(10, 0, 5, 0));
    if Button.Width > 0 then
    begin
      LabelRect.Width:=Max(0, LabelRect.Width - 20);
      X:=Floor(Button.Left + 10);
      Y:=Floor(Button.Top + 10);
      if CloseHot then ACanvas.FillRoundedRect(Button, 4, GuiMixColor(Fill, Ink, 0.16));
      if NOT Pinned then
      begin
        ACanvas.DrawBorder(GuiRect(X - 3, Y - 5, 6, 6), 1, Ink);
        ACanvas.FillRect(GuiRect(X - 5, Y + 1, 10, 1), Ink);
        ACanvas.FillRect(GuiRect(X, Y + 2, 1, 4), Ink);
      end
      else if Modified[APanel.ID] AND NOT CloseHot then ACanvas.FillRoundedRect(GuiRect(X - 3, Y - 3, 7, 7), 3.5, Accent)
      else if Active OR Hot then
      begin
        ACanvas.DrawLine(GuiPoint(X - 3, Y - 3), GuiPoint(X + 4, Y + 4), 1.25, Ink);
        ACanvas.DrawLine(GuiPoint(X - 3, Y + 4), GuiPoint(X + 4, Y - 3), 1.25, Ink);
      end;
    end;
    if LabelRect.Width > 0 then
    begin
      ACanvas.PushClipRect(LabelRect);
      try
        DrawControlText(ACanvas, Windows[APanel.ID].Title, LabelRect, Ink);
      finally
        ACanvas.PopClipRect;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiDocumentTabs.DrawTree(ACanvas: TGuiCanvas; ANode: TGuiDockNode);
var
  R: TGuiRect;
  I: Integer;
  Ink: TGuiColor;
begin
  if NOT ANode.Occupied then Exit;
  if ANode.Leaf then
  begin
    R:=ScreenRect(ANode.Bounds);
    R.Height:=Min(FHeaderHeight, R.Height);
    ACanvas.FillRect(R, GuiMixColor(Style.BackgroundColor, Style.BorderColor, 0.3));
    for I:=0 to ANode.Count - 1 do
      if ANode[I].Docked then DrawTab(ACanvas, ANode[I]);
    Exit;
  end;
  R:=ScreenRect(ANode.Divider);
  if (R.Width > 0) AND (R.Height > 0) then
  begin
    Ink:=Style.BorderColor;
    if (FSplit = ANode) OR (Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition)) then Ink:=Style.FocusedBorderColor;
    if ANode.Orientation = goHorizontal then
      ACanvas.FillRect(GuiRect(Floor(R.Left + R.Width / 2), R.Top, 1, R.Height), Ink)
    else ACanvas.FillRect(GuiRect(R.Left, Floor(R.Top + R.Height / 2), R.Width, 1), Ink);
  end;
  DrawTree(ACanvas, ANode.First);
  DrawTree(ACanvas, ANode.Second);
end;

procedure TGuiDocumentTabs.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
begin
  ACanvas.FillRect(AbsoluteBounds, Style.BackgroundColor);
  DrawTree(ACanvas, FLayout.Root);
  for I:=0 to Count - 1 do
    if FLayout.Panels[I].Mode = gdmAutoHide then DrawTab(ACanvas, FLayout.Panels[I]);
end;

procedure TGuiDocumentTabs.PaintOverlay(ACanvas: TGuiCanvas);
var
  Ink: TGuiColor;
  R: TGuiRect;
begin
  inherited;
  if NOT Visible OR NOT FDragging then Exit;
  Ink:=Style.FocusedBorderColor;
  if FDrop.TargetID <> '' then
  begin
    Ink.A:=56;
    ACanvas.FillRect(FDrop.Bounds, Ink);
    ACanvas.DrawBorder(FDrop.Bounds, 2, Style.FocusedBorderColor);
    if FDrop.Index >= 0 then
    begin
      R:=TabRect(FDrop.TargetID);
      if FDrop.Index > Panels[FDrop.TargetID].Group.IndexOf(Panels[FDrop.TargetID]) then R.Left:=R.Left + R.Width;
      ACanvas.FillRect(GuiRect(R.Left - 1, R.Top, 3, R.Height), Style.FocusedBorderColor);
    end;
  end;
  if Panels[FPressedID].Mode IN [gdmFloating, gdmDesktop] then Exit;
  R:=GuiRect(FCurrentPoint.X - 20, FCurrentPoint.Y + 12, FTabWidth, FHeaderHeight);
  ACanvas.FillRoundedRect(R, 4, Style.BackgroundColor);
  ACanvas.DrawRoundedBorder(R, 4, 1, Style.FocusedBorderColor);
  ACanvas.PushClipRect(R);
  try
    DrawControlText(ACanvas, Windows[FPressedID].Title, GuiInflateRect(R, GuiBox(6)), Style.TextColor);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiDocumentTabs.ResetDrag(ACancel: Boolean);
begin
  if ACancel AND Assigned(FSplit) then
  begin
    FLayout.ResizeSplit(FSplit, FStartRatio);
    InvalidateLayout;
  end;
  FSplit:=nil;
  FDragging:=False;
  FClosing:=False;
  FPressedID:='';
  FDrop:=Default(TGuiDockDrop);
end;

function TGuiDocumentTabs.FindDrop(const AID: String; const APoint: TGuiPoint): TGuiDockDrop;
var
  P: TGuiPoint;
  Source, Target: TGuiDockPanel;
  Group: TGuiDockNode;
  R: TGuiRect;
  DX, DY: TGuiFloat;
begin
  Result:=Default(TGuiDockDrop);
  Result.FIndex:=-1;
  Result.FPosition:=gdpCenter;
  P:=Local(APoint);
  Group:=FLayout.Root.GroupAt(P);
  Source:=Panels[AID];
  if NOT Assigned(Group) then
  begin
    { Even a workspace with its last tab torn off is a valid drop target. }
    if NOT FLayout.Root.Occupied AND GuiRectContains(FClient, P) AND
      (Source.Mode IN [gdmFloating, gdmDesktop]) then
    begin
      Result.FTargetID:=AID;
      Result.FBounds:=ScreenRect(FClient);
    end;
    Exit;
  end;
  Target:=PanelAt(APoint);
  R:=Group.Bounds;
  if Assigned(Target) then
  begin
    Result.FIndex:=Group.IndexOf(Target);
    if APoint.X >= TabRect(Target.ID).Left + TabRect(Target.ID).Width / 2 then Inc(Result.FIndex);
  end else
  begin
    Target:=Group.Active;
    if FCanSplit AND (P.Y >= R.Top + FHeaderHeight) then
    begin
      DX:=(P.X - R.Left) / R.Width;
      DY:=(P.Y - R.Top - FHeaderHeight) / Max(1, R.Height - FHeaderHeight);
      if Min(DX, 1 - DX) < Min(DY, 1 - DY) then
      begin
        if DX < 0.25 then Result.FPosition:=gdpLeft
        else if DX > 0.75 then Result.FPosition:=gdpRight;
      end
      else if DY < 0.25 then Result.FPosition:=gdpTop
      else if DY > 0.75 then Result.FPosition:=gdpBottom;
    end;
  end;
  if FLayout.Preview(Source, Target, Result.FPosition, 0.5, R) then
  begin
    Result.FTargetID:=Target.ID;
    Result.FBounds:=ScreenRect(R);
  end;
end;

procedure TGuiDocumentTabs.ApplyDrop(const AID: String; const ADrop: TGuiDockDrop);
var
  Panel: TGuiDockPanel;
  Index: Integer;
begin
  if ADrop.TargetID = '' then Exit;
  Panel:=Panels[AID];
  Index:=ADrop.Index;
  if (Panel.Group = Panels[ADrop.TargetID].Group) AND (Index > Panel.Group.IndexOf(Panel)) then Dec(Index);
  FLayout.Dock(Panel, Panels[ADrop.TargetID], ADrop.Position, 0.5, Index);
  Select(AID);
end;

procedure TGuiDocumentTabs.UpdateDrop(const APoint: TGuiPoint);
begin
  FCurrentPoint:=APoint;
  FDrop:=FindDrop(FPressedID, APoint);
end;

procedure TGuiDocumentTabs.FinishDrop;
var
  ID: String;
  Drop: TGuiDockDrop;
  P: TGuiPoint;
  R: TGuiRect;
begin
  ID:=FPressedID;
  Drop:=FDrop;
  ResetDrag(False);
  if Drop.TargetID <> '' then
  begin
    ApplyDrop(ID, Drop);
    Exit;
  end;
  if GuiRectContains(AbsoluteBounds, FCurrentPoint) then Exit;
  P:=Local(FCurrentPoint);
  R:=Panels[ID].FloatingBounds;
  R.Left:=P.X - 20;
  R.Top:=P.Y - 12;
  Detach(ID, R, FScope = gtfsDesktop);
end;

procedure TGuiDocumentTabs.StepTab(ADirection: Integer);
var
  Panel: TGuiDockPanel;
  Group: TGuiDockNode;
  I, Index: Integer;
begin
  Panel:=FLayout.Find(FSelected);
  if NOT Assigned(Panel) then Exit;
  Group:=Panel.Group;
  Index:=Group.IndexOf(Panel);
  for I:=1 to Group.Count do
  begin
    Index:=(Index + ADirection + Group.Count) MOD Group.Count;
    if Group[Index].Docked then
    begin
      Select(Group[Index].ID);
      Exit;
    end;
  end;
end;

function IsCloseShortcut(const AEvent: TGuiEvent): Boolean;
begin
  Result:=(AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = [gemCtrl]) AND
    ((AEvent.KeyCode = Ord('w')) OR (AEvent.KeyCode = Ord('W')));
end;

function TDocumentHost.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
begin
  Result:=inherited;
  if Result OR NOT Visible OR NOT Enabled OR NOT Assigned(FOwner) OR NOT Assigned(Context) OR NOT IsCloseShortcut(AEvent) then Exit;
  { Keyboard traversal can move focus to another group without clicking its
    strip. The host also stays in the focus path on a detached desktop. }
  if NOT Context.ControlContains(Self, Context.FocusedControl) then Exit;
  Result:=True;
  AEvent.Handled:=True;
  if NOT AEvent.KeyRepeat then FOwner.CloseDocument(FID);
end;

function TGuiDocumentTabs.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
begin
  Result:=inherited;
  if Result OR NOT Visible OR NOT Enabled OR NOT Focused OR (FSelected = '') OR NOT IsCloseShortcut(AEvent) then Exit;
  Result:=True;
  AEvent.Handled:=True;
  if NOT AEvent.KeyRepeat then CloseDocument(FSelected);
end;

procedure TGuiDocumentTabs.HandleEvent(var AEvent: TGuiEvent);
var
  Panel: TGuiDockPanel;
  P: TGuiPoint;
  R: TGuiRect;
  Ratio, Span: TGuiFloat;
  ID: String;
  Guard: TControlGuard;
  Host: TDocumentHost;
begin
  BeginGuard(Guard);
  try
    inherited;
    if NOT Guard.Alive OR NOT Enabled then Exit;
    if (AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27)) then
    begin
      if (FPressedID <> '') OR Assigned(FSplit) OR (FPeekID <> '') then
      begin
        AEvent.Handled:=True;
        ResetDrag(True);
        FPeekID:='';
        if Assigned(Context) then Context.ReleaseCapture(Self);
        Refresh;
      end;
      Exit;
    end;
    case AEvent.Kind of
      gekMouseDown:
      begin
        ResetDrag(True);
        Panel:=PanelAt(AEvent.Position);
        if Assigned(Panel) AND (AEvent.Button = gmbMiddle) then
        begin
          AEvent.Handled:=True;
          CloseDocument(Panel.ID);
          Exit;
        end;
        if AEvent.Button <> gmbLeft then Exit;
        FStartPoint:=AEvent.Position;
        FSplit:=FLayout.Root.DividerAt(Local(FStartPoint));
        if Assigned(FSplit) then
        begin
          FStartRatio:=FSplit.Ratio;
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT Assigned(Panel) then
        begin
          FPeekID:='';
          InvalidateLayout;
          Exit;
        end;
        AEvent.Handled:=True;
        ID:=Panel.ID;
        if GuiRectContains(CloseRect(TabRect(ID)), AEvent.Position) then
        begin
          FPressedID:=ID;
          FClosing:=True;
          Exit;
        end;
        if Panel.Mode = gdmAutoHide then
        begin
          Select(ID);
          Exit;
        end;
        if FCanSplit AND (AEvent.Clicks >= 2) then
        begin
          if Assigned(FLayout.Maximized) then TGuiDockSpace(Self).Restore else TGuiDockSpace(Self).Maximize(ID);
          Exit;
        end;
        FPressedID:=ID;
      end;
      gekMouseMove:
      begin
        if Assigned(FSplit) then
        begin
          AEvent.Handled:=True;
          R:=FSplit.Bounds;
          P:=Local(AEvent.Position);
          if FSplit.Orientation = goHorizontal then
          begin
            Span:=Max(1, R.Width - FGap);
            Ratio:=(P.X - R.Left - FGap / 2) / Span;
          end else
          begin
            Span:=Max(1, R.Height - FGap);
            Ratio:=(P.Y - R.Top - FGap / 2) / Span;
          end;
          FLayout.ResizeSplit(FSplit, EnsureRange(Ratio, 0.001, 0.999));
          Refresh;
          Exit;
        end;
        if (FPressedID = '') OR FClosing then Exit;
        if NOT FDragging AND (Abs(AEvent.Position.X - FStartPoint.X) + Abs(AEvent.Position.Y - FStartPoint.Y) < 5) then Exit;
        FDragging:=True;
        AEvent.Handled:=True;
        UpdateDrop(AEvent.Position);
        if (FScope = gtfsDesktop) AND Assigned(Context) AND Assigned(Context.OnDesktopFloat) AND
          NOT GuiRectContains(AbsoluteBounds, AEvent.Position) then
        begin
          ID:=FPressedID;
          Panel:=Panels[ID];
          Host:=TDocumentHost(Windows[ID]);
          Host.FOriginalActive:=Panel.Group.Active.ID;
          P:=Local(AEvent.Position);
          R:=Panel.FloatingBounds;
          R.Left:=P.X - 20;
          R.Top:=P.Y - 12;
          Host.FTearing:=True;
          Detach(ID, R, True);
          if Host.DesktopFloating then
          begin
            Context.ReleaseCapture(Self);
            ResetDrag(False);
          end else
          begin
            Host.FTearing:=False;
            FLayout.Pin(Panel);
            Select(Host.FOriginalActive);
          end;
        end;
      end;
      gekMouseUp:
      begin
        if AEvent.Button <> gmbLeft then Exit;
        AEvent.Handled:=Assigned(FSplit) OR (FPressedID <> '');
        if FDragging then
        begin
          UpdateDrop(AEvent.Position);
          FinishDrop;
          Exit;
        end;
        ID:=FPressedID;
        if FClosing then
        begin
          ResetDrag(False);
          if GuiRectContains(CloseRect(TabRect(ID)), AEvent.Position) then
            if Panels[ID].Mode = gdmAutoHide then Redock(ID) else CloseDocument(ID);
          Exit;
        end;
        ResetDrag(False);
        if (ID <> '') AND GuiRectContains(TabRect(ID), AEvent.Position) then Select(ID);
      end;
      gekMouseWheel:
      begin
        Panel:=PanelAt(AEvent.Position);
        if NOT Assigned(Panel) OR NOT Panel.Docked OR (AEvent.Delta.Y = 0) then Exit;
        FSelected:=Panel.Group.Active.ID;
        AEvent.Handled:=True;
        StepTab(-Sign(AEvent.Delta.Y));
      end;
      gekKeyDown:
      begin
        if FSelected = '' then Exit;
        case AEvent.KeyCode of
          $40000050, $4000004F:
          begin
            AEvent.Handled:=True;
            if AEvent.KeyCode = $40000050 then StepTab(-1) else StepTab(1);
          end;
          127:
          begin
            AEvent.Handled:=True;
            if NOT AEvent.KeyRepeat then CloseDocument(FSelected);
          end;
          13:
          begin
            AEvent.Handled:=True;
            if AEvent.KeyRepeat then Exit;
            Panel:=Panels[FSelected];
            if Panel.Docked then Detach(FSelected, Panel.FloatingBounds, FScope = gtfsDesktop)
            else Redock(FSelected);
          end;
        end;
      end;
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiDocumentTabs.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var
  Split: TGuiDockNode;
begin
  Result:=inherited;
  Split:=FSplit;
  if NOT Assigned(Split) then Split:=FLayout.Root.DividerAt(Local(APoint));
  if NOT Assigned(Split) then Exit;
  if Split.Orientation = goHorizontal then Result:=gmcSizeWE else Result:=gmcSizeNS;
end;

function TGuiDocumentTabs.SuppressReleaseClick: Boolean;
begin
  Result:=True;
end;

procedure TGuiDocumentTabs.DetachedFromContext;
begin
  if NOT FDestroying then ResetDrag(True);
  inherited;
end;

procedure TGuiDocumentTabs.ClosePopup;
begin
  inherited;
  if FDestroying OR (FPeekID = '') OR NOT Assigned(Context) then Exit;
  if NOT GuiRectContains(Windows[FPeekID].AbsoluteBounds, Context.MousePosition) then
  begin
    FPeekID:='';
    InvalidateLayout;
  end;
end;

procedure TGuiDockSpace.SaveLayout(const AName: String);
begin
  CaptureFloats;
  FWorkspaces.Save(AName, FLayout);
end;

procedure TGuiDockSpace.RestoreLayout(const AName: String);
var
  Next, Previous: TGuiDockLayout;
  I: Integer;
  Panel: TGuiDockPanel;
  Host: TGuiDialog;
begin
  Next:=FWorkspaces.Restore(AName, FLayout);
  ResetDrag(True);
  for I:=0 to Count - 1 do Windows[FLayout.Panels[I].ID].ReturnToWorkspace;
  Previous:=FLayout;
  FLayout:=Next;
  Previous.Free;
  FPeekID:='';
  PickFallback;
  if Assigned(FLayout.Maximized) then FSelected:=FLayout.Maximized.ID;
  for I:=0 to Count - 1 do
  begin
    Panel:=FLayout.Panels[I];
    Host:=Windows[Panel.ID];
    Host.WindowMode:=gdwmEmbedded;
    if Panel.Visible AND (Panel.Mode IN [gdmFloating, gdmDesktop]) then
    begin
      Host.ShowTitleBar:=True;
      Host.WindowMode:=gdwmResizable;
      Host.Arrange(GuiRect(Panel.FloatingBounds.Left, Panel.FloatingBounds.Top,
        Min(Panel.FloatingBounds.Width, Max(80, Bounds.Width)), Min(Panel.FloatingBounds.Height, Max(48, Bounds.Height))));
      Host.Visible:=True;
      Host.BringToFront;
      if (Panel.Mode = gdmDesktop) AND (FloatScope = gtfsDesktop) AND Host.FloatOnDesktop then
        if NOT Host.RestoreDesktopPlacement(Panel.FloatingBounds, Panel.DisplayScale) then Host.ReturnToWorkspace;
    end;
  end;
  Refresh;
  if FSelected <> '' then FocusPanel(Panels[FSelected]);
end;

end.
