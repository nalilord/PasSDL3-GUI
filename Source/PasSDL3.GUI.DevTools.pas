unit PasSDL3.GUI.DevTools;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Diagnostics, PasSDL3.GUI.Theme;

type
  TGuiEventFilter = set of TGuiEventKind;
  TGuiInspection = record
  private
    FLocal, FAbsolute, FContent, FOuter, FPaint, FHit: TGuiRect;
    FClipped: Boolean;
  public
    property LocalBounds: TGuiRect read FLocal;
    property AbsoluteBounds: TGuiRect read FAbsolute;
    property Content: TGuiRect read FContent;
    property Outer: TGuiRect read FOuter;
    property Painted: TGuiRect read FPaint;
    property HitBounds: TGuiRect read FHit;
    property Clipped: Boolean read FClipped;
  end;

  { Import explicitly in development builds. Each instance observes a single
    owner context and its desktop peers. All methods run on the UI thread. }
  TGuiDevTools = class(TGuiContextObserver)
  private
    FSelected, FReleaseRoot: TGuiControlRef;
    FTree, FEvents, FSamples: TStringList;
    FEventFilter: TGuiEventFilter;
    FPicking, FOutline, FHandledOnly: Boolean;
    FFilter: String;
    FSelectedNS: UInt64;
    FSelectedDraws, FSelectedBatches: Integer;
    function GetSelected: TGuiControl;
    function ContextOf(AControl: TGuiControl): TGuiContext;
    function WindowLabel(AContext: TGuiContext): String;
    procedure DrawAnchors(ACanvas: TGuiCanvas; const ARect: TGuiRect; AAnchors: TGuiAnchors);
  public
    constructor Create(AOwner: TGuiContext);
    destructor Destroy; override;
    procedure Select(AControl: TGuiControl);
    function Pick(AContext: TGuiContext; const APoint: TGuiPoint): TGuiControl;
    procedure RefreshTree(ARoot: TGuiControl = nil; AVisibleOnly: Boolean = False);
    function Choose(AIndex: Integer): Boolean;
    function Inspect: TGuiInspection;
    procedure Describe(ALines: TStrings);
    procedure DescribeFocus(ALines: TStrings);
    procedure DescribeFrame(AStats: TGuiFrameStats; ALines: TStrings);
    function Intercept(AContext: TGuiContext; AKind: TGuiEventKind; const APosition: TGuiPoint;
      AButton: TGuiMouseButton; AEscape: Boolean): Boolean; override;
    procedure Trace(AContext: TGuiContext; AStage: TGuiRouteStage; const ATarget: String; AKind: TGuiEventKind;
      AShortcut: Integer; AHandled: Boolean); override;
    procedure Overlay(AContext: TGuiContext; ACanvas: TGuiCanvas); override;
    procedure BeginFrame; override;
    procedure Sample(AControl: TGuiControl; ATimeNS: UInt64; APrimitives, ABatches: Integer); override;
    property Selected: TGuiControl read GetSelected write Select;
    property Picking: Boolean read FPicking write FPicking;
    property Outline: Boolean read FOutline write FOutline;
    property Tree: TStringList read FTree;
    property Events: TStringList read FEvents;
    property EventFilter: TGuiEventFilter read FEventFilter write FEventFilter;
    property TargetFilter: String read FFilter write FFilter;
    property HandledOnly: Boolean read FHandledOnly write FHandledOnly;
    property PaintSamples: TStringList read FSamples;
    property SelectedTimeNS: UInt64 read FSelectedNS;
    property SelectedPrimitives: Integer read FSelectedDraws;
    property SelectedBatches: Integer read FSelectedBatches;
  end;

implementation

uses
  Math, TypInfo, PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Theme.Files;

function ControlLabel(AControl: TGuiControl): String;
begin
  if NOT Assigned(AControl) then Exit('-');
  Result:=AControl.ClassName;
  if AControl.Name <> '' then Result:=Result + '  ' + AControl.Name;
end;

function BoundsText(const R: TGuiRect): String;
begin
  Result:=Format('%.0f, %.0f   %.0f x %.0f', [R.Left, R.Top, R.Width, R.Height]);
end;

function IntersectBounds(const A, B: TGuiRect): TGuiRect;
begin
  Result.Left:=Max(A.Left, B.Left);
  Result.Top:=Max(A.Top, B.Top);
  Result.Width:=Max(0, Min(A.Left + A.Width, B.Left + B.Width) - Result.Left);
  Result.Height:=Max(0, Min(A.Top + A.Height, B.Top + B.Height) - Result.Top);
end;

constructor TGuiDevTools.Create(AOwner: TGuiContext);
begin
  inherited Create(AOwner);
  FSelected:=TGuiControlRef.Create(nil);
  FReleaseRoot:=TGuiControlRef.Create(nil);
  FTree:=TStringList.Create;
  FTree.OwnsObjects:=True;
  FEvents:=TStringList.Create;
  FSamples:=TStringList.Create;
  FOutline:=True;
  FEventFilter:=[gekMouseDown, gekMouseUp, gekKeyDown, gekFocus, gekBlur, gekCancel];
end;

destructor TGuiDevTools.Destroy;
begin
  FSelected.Free;
  FReleaseRoot.Free;
  FTree.Free;
  FEvents.Free;
  FSamples.Free;
  inherited;
end;

function TGuiDevTools.ContextOf(AControl: TGuiControl): TGuiContext;
var
  I: Integer;
begin
  Result:=nil;
  if NOT Assigned(Owner) OR NOT Assigned(AControl) then Exit;
  if AControl.HasContext(Owner) then Exit(Owner);
  for I:=0 to Owner.PeerCount - 1 do
    if AControl.HasContext(Owner.Peers[I]) then Exit(Owner.Peers[I]);
end;

function TGuiDevTools.WindowLabel(AContext: TGuiContext): String;
var
  I: Integer;
begin
  Result:='Host';
  if NOT Assigned(Owner) OR (Owner = AContext) then Exit;
  for I:=0 to Owner.PeerCount - 1 do
    if AContext = Owner.Peers[I] then Exit('Desktop ' + IntToStr(I + 1));
  Result:='Detached';
end;

function TGuiDevTools.GetSelected: TGuiControl;
begin
  Result:=FSelected.Control;
  if Assigned(Result) AND NOT Assigned(ContextOf(Result)) then
  begin
    FSelected.Control:=nil;
    Result:=nil;
  end;
end;

procedure TGuiDevTools.Select(AControl: TGuiControl);
begin
  if Assigned(AControl) AND NOT Assigned(ContextOf(AControl)) then raise EArgumentException.Create('Control outside inspected host');
  if AControl = FSelected.Control then Exit;
  FSelected.Control:=AControl;
  FSelectedNS:=0;
  FSelectedDraws:=0;
  FSelectedBatches:=0;
end;

function VisualAt(C: TGuiControl; const P: TGuiPoint): TGuiControl;
var
  I: Integer;
  R: TGuiRect;
begin
  Result:=nil;
  if NOT C.Visible then Exit;
  R:=C.AbsoluteBounds;
  if C IS TGuiScrollBox then
  begin
    R.Width:=TGuiScrollBox(C).ViewportWidth;
    R.Height:=TGuiScrollBox(C).ViewportHeight;
  end;
  if GuiRectContains(R, P) OR NOT (C.ClipChildren OR (C IS TGuiScrollBox)) then
    for I:=C.ChildCount - 1 downto 0 do
    begin
      Result:=VisualAt(C.Children[I], P);
      if Assigned(Result) then Exit;
    end;
  if NOT (C IS TGuiLayerControl) AND GuiRectContains(C.AbsoluteBounds, P) then Result:=C;
end;

function VisualTarget(C: TGuiContext; const P: TGuiPoint): TGuiControl;
var
  Layer: TGuiLayerKind;
begin
  Result:=C.HitTest(P);
  if Assigned(Result) AND (Result.PopupOpen OR NOT GuiRectContains(Result.AbsoluteBounds, P)) then Exit;
  if Assigned(C.ModalControl) then
  begin
    if C.ModalControl.HasContext(C) then Result:=VisualAt(C.ModalControl, P);
    Exit;
  end;
  for Layer:=High(TGuiLayerKind) downto Low(TGuiLayerKind) do
  begin
    Result:=VisualAt(C.Layers[Layer], P);
    if Assigned(Result) then Exit;
  end;
end;

function TGuiDevTools.Pick(AContext: TGuiContext; const APoint: TGuiPoint): TGuiControl;
begin
  if NOT Assigned(AContext) OR (AContext.Observer <> Self) then raise EArgumentException.Create('Unobserved context');
  AContext.UpdateLayout;
  Result:=VisualTarget(AContext, APoint);
  Select(Result);
end;

function TGuiDevTools.Intercept(AContext: TGuiContext; AKind: TGuiEventKind; const APosition: TGuiPoint;
  AButton: TGuiMouseButton; AEscape: Boolean): Boolean;
begin
  Result:=False;
  if (AButton = gmbLeft) AND (AKind IN [gekMouseDown, gekMouseUp]) AND (FReleaseRoot.Control = AContext.Root) then
  begin
    FReleaseRoot.Control:=nil;
    if AKind = gekMouseUp then Exit(True);
  end;
  if NOT FPicking OR Assigned(AContext.CapturedControl) then Exit;
  if AEscape then
  begin
    FPicking:=False;
    Exit(True);
  end;
  if (AKind <> gekMouseDown) OR (AButton <> gmbLeft) then Exit;
  Pick(AContext, APosition);
  FReleaseRoot.Control:=AContext.Root;
  FPicking:=False;
  Result:=True;
end;

procedure TGuiDevTools.RefreshTree(ARoot: TGuiControl; AVisibleOnly: Boolean);
var
  I: Integer;
  procedure Visit(AControl: TGuiControl; ADepth: Integer; const APrefix: String);
  var
    J: Integer;
    LabelText: String;
  begin
    if AVisibleOnly AND NOT AControl.Visible then Exit;
    LabelText:=StringOfChar(' ', ADepth * 3) + APrefix + ControlLabel(AControl);
    if NOT AControl.Visible then LabelText:=LabelText + '   [hidden]';
    if NOT AControl.Enabled then LabelText:=LabelText + '   [disabled]';
    FTree.AddObject(LabelText, TGuiControlRef.Create(AControl));
    for J:=0 to AControl.ChildCount - 1 do Visit(AControl.Children[J], ADepth + 1, '');
  end;

  procedure VisitContext(AContext: TGuiContext);
  var
    Layer: TGuiLayerKind;
  begin
    for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
      Visit(AContext.Layers[Layer], 0, WindowLabel(AContext) + '   ' + GetEnumName(TypeInfo(TGuiLayerKind), Ord(Layer)) + '  ');
  end;
begin
  FTree.Clear;
  if NOT Assigned(Owner) then Exit;
  if Assigned(ARoot) then
  begin
    if Assigned(ContextOf(ARoot)) then Visit(ARoot, 0, '');
    Exit;
  end;
  VisitContext(Owner);
  for I:=0 to Owner.PeerCount - 1 do VisitContext(Owner.Peers[I]);
end;

function TGuiDevTools.Choose(AIndex: Integer): Boolean;
var
  Item: TGuiControl;
begin
  Result:=False;
  if (AIndex < 0) OR (AIndex >= FTree.Count) then Exit;
  Item:=TGuiControlRef(FTree.Objects[AIndex]).Control;
  if NOT Assigned(ContextOf(Item)) then Exit;
  Select(Item);
  Result:=True;
end;

function TGuiDevTools.Inspect: TGuiInspection;
var
  Control, Parent: TGuiControl;
  C: TGuiContext;
  R: TGuiRect;
  Box: TGuiBox;
begin
  Result:=Default(TGuiInspection);
  Control:=Selected;
  if NOT Assigned(Control) then Exit;
  C:=ContextOf(Control);
  C.UpdateLayout;
  Control:=Selected;
  if NOT Assigned(Control) then Exit;
  Result.FLocal:=Control.Bounds;
  Result.FAbsolute:=Control.AbsoluteBounds;
  Result.FContent:=GuiInflateRect(Result.FAbsolute, Control.Padding);
  Box:=Control.Margin;
  Result.FOuter:=GuiInflateRect(Result.FAbsolute, GuiBoxLTRB(-Box.Left, -Box.Top, -Box.Right, -Box.Bottom));
  Result.FPaint:=IntersectBounds(Result.FAbsolute, C.Root.AbsoluteBounds);
  Result.FHit:=Result.FPaint;
  if NOT C.AllowsModalInput(Control) then Result.FHit:=Default(TGuiRect);
  Parent:=Control;
  while Assigned(Parent) do
  begin
    R:=Parent.AbsoluteBounds;
    if NOT Parent.Visible then Result.FPaint:=Default(TGuiRect);
    if NOT Parent.Visible OR NOT Parent.Enabled then Result.FHit:=Default(TGuiRect);
    if Parent <> Control then
    begin
      if Parent IS TGuiScrollBox then
      begin
        R.Width:=TGuiScrollBox(Parent).ViewportWidth;
        R.Height:=TGuiScrollBox(Parent).ViewportHeight;
      end;
      if Parent.ClipChildren OR (Parent IS TGuiScrollBox) then Result.FPaint:=IntersectBounds(Result.FPaint, R);
      Result.FHit:=IntersectBounds(Result.FHit, R);
    end;
    Parent:=Parent.Parent;
  end;
  if (Result.FHit.Width <= 0) OR (Result.FHit.Height <= 0) then Result.FHit:=Default(TGuiRect);
  Result.FClipped:=(Result.FPaint.Width < Result.FAbsolute.Width) OR (Result.FPaint.Height < Result.FAbsolute.Height);
end;

procedure TGuiDevTools.Describe(ALines: TStrings);
var
  Control: TGuiControl;
  Info: TGuiInspection;
  S: String;
  A: TGuiAnchor;
begin
  ALines.Clear;
  Info:=Inspect;
  Control:=Selected;
  if NOT Assigned(Control) then Exit;
  ALines.Add(WindowLabel(ContextOf(Control)) + '   ' + ControlLabel(Control));
  ALines.Add('Local   ' + BoundsText(Info.LocalBounds));
  ALines.Add('Absolute   ' + BoundsText(Info.AbsoluteBounds));
  ALines.Add('Padding inset   ' + BoundsText(Info.Content));
  ALines.Add('With margins   ' + BoundsText(Info.Outer));
  S:='Paint   ' + BoundsText(Info.Painted);
  if Info.Clipped then S:=S + '   [clipped]';
  ALines.Add(S);
  if Info.HitBounds.Width > 0 then ALines.Add('Hit bounds   ' + BoundsText(Info.HitBounds))
  else ALines.Add('Hit bounds   none');
  S:=GetEnumName(TypeInfo(TGuiAlign), Ord(Control.Align));
  for A:=Low(A) to High(A) do
    if A IN Control.Anchors then S:=S + '   ' + GetEnumName(TypeInfo(TGuiAnchor), Ord(A));
  ALines.Add(S);
  ALines.Add(GetEnumName(TypeInfo(TGuiThemeRole), Ord(GuiThemeRoleFor(Control))) + '   ' + Control.StyleClass);
  S:=Control.FontName;
  if S = '' then S:='default';
  ALines.Add('Font   ' + S);
  ALines.Add('Text   ' + GuiColorToHex(Control.TextColor) + '    Fill   ' + GuiColorToHex(Control.BackgroundColor));
  ALines.Add('Border   ' + GuiColorToHex(Control.BorderColor) + '    Focus   ' + GuiColorToHex(Control.Style.FocusedBorderColor));
  ALines.Add(Format('Border %.1f   Radius %.1f   Focus %.1f', [Control.Style.BorderWidth, Control.Style.CornerRadius, Control.Style.FocusWidth]));
end;

procedure TGuiDevTools.DescribeFocus(ALines: TStrings);
var
  I: Integer;
  procedure Popups(C: TGuiControl);
  var
    J: Integer;
  begin
    if NOT C.Visible then Exit;
    if C.PopupOpen then ALines.Add('Popup   ' + ControlLabel(C));
    for J:=0 to C.ChildCount - 1 do Popups(C.Children[J]);
  end;

  procedure DescribeContext(C: TGuiContext);
  var
    Layer: TGuiLayerKind;
  begin
    ALines.Add(WindowLabel(C));
    ALines.Add('Focus   ' + ControlLabel(C.FocusedControl));
    ALines.Add('Hover   ' + ControlLabel(C.HoveredControl));
    ALines.Add('Pressed   ' + ControlLabel(C.PressedControl));
    ALines.Add('Capture   ' + ControlLabel(C.CapturedControl));
    ALines.Add('Modal   ' + ControlLabel(C.ModalControl));
    for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do Popups(C.Layers[Layer]);
  end;
begin
  ALines.Clear;
  if NOT Assigned(Owner) then Exit;
  DescribeContext(Owner);
  for I:=0 to Owner.PeerCount - 1 do DescribeContext(Owner.Peers[I]);
end;

procedure TGuiDevTools.DrawAnchors(ACanvas: TGuiCanvas; const ARect: TGuiRect; AAnchors: TGuiAnchors);
var
  X, Y: TGuiFloat;
  Ink: TGuiColor;
begin
  Ink:=GuiColor(249, 203, 87);
  X:=ARect.Left + ARect.Width / 2;
  Y:=ARect.Top + ARect.Height / 2;
  if ganLeft IN AAnchors then ACanvas.FillRect(GuiRect(ARect.Left - 2, Y - 2, 5, 5), Ink);
  if ganRight IN AAnchors then ACanvas.FillRect(GuiRect(ARect.Left + ARect.Width - 2, Y - 2, 5, 5), Ink);
  if ganTop IN AAnchors then ACanvas.FillRect(GuiRect(X - 2, ARect.Top - 2, 5, 5), Ink);
  if ganBottom IN AAnchors then ACanvas.FillRect(GuiRect(X - 2, ARect.Top + ARect.Height - 2, 5, 5), Ink);
end;

procedure TGuiDevTools.Overlay(AContext: TGuiContext; ACanvas: TGuiCanvas);
var
  Info: TGuiInspection;
  Control: TGuiControl;
  procedure Border(const R: TGuiRect; const Ink: TGuiColor);
  begin
    if (R.Width > 0) AND (R.Height > 0) then ACanvas.DrawBorder(R, 1, Ink);
  end;
begin
  if FPicking then
  begin
    Control:=VisualTarget(AContext, AContext.MousePosition);
    if Assigned(Control) then Border(Control.AbsoluteBounds, GuiColor(255, 206, 75));
    Exit;
  end;
  if NOT FOutline OR (ContextOf(Selected) <> AContext) then Exit;
  Info:=Inspect;
  Control:=Selected;
  if NOT Assigned(Control) OR NOT Control.Visible OR (Info.Painted.Width <= 0) OR (Info.Painted.Height <= 0) then Exit;
  Border(Info.Outer, GuiColor(242, 154, 77));
  Border(Info.AbsoluteBounds, GuiColor(253, 99, 123));
  Border(Info.Content, GuiColor(104, 221, 175));
  if (Info.HitBounds.Width > 0) AND (Info.HitBounds.Height > 0) then
    ACanvas.FillRect(Info.HitBounds, GuiColor(69, 195, 255, 32));
  Border(Info.Painted, GuiColor(69, 195, 255));
  DrawAnchors(ACanvas, Info.AbsoluteBounds, Control.Anchors);
end;

procedure TGuiDevTools.Trace(AContext: TGuiContext; AStage: TGuiRouteStage; const ATarget: String; AKind: TGuiEventKind;
  AShortcut: Integer; AHandled: Boolean);
var
  S: String;
begin
  if NOT (AKind IN FEventFilter) OR (FHandledOnly AND NOT AHandled) then Exit;
  if (FFilter <> '') AND (Pos(LowerCase(FFilter), LowerCase(ATarget)) = 0) then Exit;
  S:=WindowLabel(AContext) + '  ' + GetEnumName(TypeInfo(TGuiEventKind), Ord(AKind));
  if (AShortcut >= 32) AND (AShortcut < 127) then S:=S + '  Ctrl+' + UpCase(Char(AShortcut));
  S:=S + '  ' + GetEnumName(TypeInfo(TGuiRouteStage), Ord(AStage)) + '  ' + ATarget;
  if AHandled then S:=S + '  handled' else S:=S + '  passed';
  if FEvents.Count >= 256 then FEvents.Delete(0);
  FEvents.Add(S);
end;

procedure TGuiDevTools.BeginFrame;
begin
  FSamples.Clear;
  FSelectedNS:=0;
  FSelectedDraws:=0;
  FSelectedBatches:=0;
end;

procedure TGuiDevTools.Sample(AControl: TGuiControl; ATimeNS: UInt64; APrimitives, ABatches: Integer);
var
  LabelText: String;
begin
  if AControl = FSelected.Control then
  begin
    Inc(FSelectedNS, ATimeNS);
    Inc(FSelectedDraws, APrimitives);
    Inc(FSelectedBatches, ABatches);
  end;
  LabelText:=ControlLabel(AControl);
  FSamples.Add(Format('%.3f ms   %d draws   %d batches   %s', [ATimeNS / 1E6, APrimitives, ABatches, LabelText]));
end;

procedure TGuiDevTools.DescribeFrame(AStats: TGuiFrameStats; ALines: TStrings);
begin
  ALines.Clear;
  if NOT Assigned(AStats) then Exit;
  ALines.Add(Format('CPU %.2f ms    Layout %.2f    Paint %.2f', [AStats.TimeNS[grpFrame] / 1E6,
    AStats.TimeNS[grpLayout] / 1E6, AStats.TimeNS[grpPaint] / 1E6]));
  ALines.Add(Format('Raster %.2f    Submit %.2f    Transfer %.2f', [AStats.TimeNS[grpRaster] / 1E6,
    AStats.TimeNS[grpSubmit] / 1E6, AStats.TimeNS[grpTransfer] / 1E6]));
  ALines.Add(Format('%d controls    %d passes    %d desktops', [AStats.ControlCount, AStats.LayoutPasses, AStats.DesktopCount]));
  ALines.Add(Format('%d draws    %d batches    %d uploads    %d reads',
    [AStats.Primitives, AStats.Batches, AStats.Uploads, AStats.Readbacks]));
  ALines.Add(Format('Cache    %d hits    %d misses    %d evictions', [AStats.CacheHits, AStats.CacheMisses, AStats.Evictions]));
  ALines.Add(Format('Textures %d KiB    Surfaces %d KiB    Peak %d KiB',
    [AStats.TextureBytes DIV 1024, AStats.SurfaceBytes DIV 1024, AStats.PeakBytes DIV 1024]));
  if Assigned(Selected) then
    ALines.Add(Format('Selected %.3f ms    %d draws    %d batches', [FSelectedNS / 1E6, FSelectedDraws, FSelectedBatches]));
end;

end.
