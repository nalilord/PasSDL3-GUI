unit PasSDL3.GUI.Context;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Diagnostics,
  PasSDL3.GUI.Text,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Controls.Containers;

type
  TGuiLayerKind = (
    glkWorld,
    glkHud,
    glkDialog,
    glkPopup,
    glkDebug
  );

  TGuiLayerControl = class(TGuiPanel)
  public
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
  end;

  TGuiContext = class;
  TGuiRouteStage = (grsControl, grsShortcut, grsOwnerShortcut, grsMenu);
  { A single optional observer follows the host and all its desktop contexts.
    No text, captions or unmodified keys cross the trace boundary. }
  TGuiContextObserver = class
  private
    FOwner: TGuiContext;
  public
    constructor Create(AOwner: TGuiContext);
    destructor Destroy; override;
    function Intercept(AContext: TGuiContext; AKind: TGuiEventKind; const APosition: TGuiPoint;
      AButton: TGuiMouseButton; AEscape: Boolean): Boolean; virtual; abstract;
    procedure Trace(AContext: TGuiContext; AStage: TGuiRouteStage; const ATarget: String; AKind: TGuiEventKind;
      AShortcut: Integer; AHandled: Boolean); virtual; abstract;
    procedure Overlay(AContext: TGuiContext; ACanvas: TGuiCanvas); virtual; abstract;
    procedure BeginFrame; virtual; abstract;
    procedure Sample(AControl: TGuiControl; ATimeNS: UInt64; APrimitives, ABatches: Integer); virtual; abstract;
    property Owner: TGuiContext read FOwner;
  end;

  TGuiContext = class(TGuiContextServices)
  private
    FRoot: TGuiControl;
    FShortcuts: TGuiShortcutRouter;
    FOwnerContext: TGuiContext;
    FPeers: TList;
    FObserver: TGuiContextObserver;
    FLayers: array[TGuiLayerKind] of TGuiControl;
    FModalStack: TList;
    { Original identity for modal windows represented by a desktop anchor. }
    FModalAliases: TList;
    FFocusHistory: TList;
    FHoveredControl: TGuiControl;
    FFocusedControl: TGuiControl;
    FFocusRevision, FPointerPressRevision: UInt64;
    FCapturedControl: TGuiControl;
    FPressedControl: TGuiControl;
    FFileTarget: TGuiControl;
    FFilePosition: TGuiPoint;
    FFilePaths: TGuiFilePaths;
    FFileDropActive: Boolean;
    FDragSource, FDragTarget: TGuiControl;
    FDragOrigin: TGuiPoint;
    FDragData: TGuiDragData;
    FDragging: Boolean;
    FOnFocusChanged: TGuiFocusChangedEvent;
    FGamepadAxisXState: Integer;
    FGamepadAxisYState: Integer;
    FShowFocus: Boolean;
    FKeyboardFocus: Boolean;
    FHoverSince: UInt64;
    FHintDismissed: Boolean;
    FMousePosition: TGuiPoint;
    FTooltipStyle: TGuiStyle;
    FUseTooltipStyle: Boolean;
    FTooltipDelay: Cardinal;
    FTooltipMaxWidth: TGuiFloat;
    FTooltipsEnabled: Boolean;
    function GetObserver: TGuiContextObserver;
    function GetPeerCount: Integer;
    function GetPeer(AIndex: Integer): TGuiContext;
    procedure SetOwnerContext(AValue: TGuiContext);
    procedure DispatchTo(AControl: TGuiControl; var AEvent: TGuiEvent);
    procedure TraceRoute(AStage: TGuiRouteStage; const ATarget: String; const AEvent: TGuiEvent);
    function CanReceiveInput(AControl: TGuiControl): Boolean;
    function ProcessDrag(var AEvent: TGuiEvent): Boolean;
    procedure ProcessFileDrop(var AEvent: TGuiEvent);
    procedure PaintFileTarget(ACanvas: TGuiCanvas);
    procedure UpdateDragTarget(const APosition: TGuiPoint);
    procedure FinishDrag(ADrop: Boolean);
    procedure ClearDrag;
    procedure PaintDrag(ACanvas: TGuiCanvas);
    function DispatchMenuKey(AControl: TGuiControl; var AEvent: TGuiEvent): Boolean;
    procedure SetShowFocus(AValue: Boolean);
    procedure SetKeyboardFocus(AValue: Boolean);
    procedure SetHoveredControl(AControl: TGuiControl; const APosition: TGuiPoint);
    procedure SetFocusedControl(AControl: TGuiControl);
    procedure ActivateFocusedControl(var AEvent: TGuiEvent);
    procedure MoveFocus(AReverse: Boolean; var AEvent: TGuiEvent);
    function GamepadAxisState(AValue: TGuiFloat): Integer;
    function CanFocusControl(AControl: TGuiControl): Boolean;
    function ActiveFocusRoot: TGuiControl;
    function ModalInputRoot: TGuiControl;
    procedure LayoutLayers(AStats: TGuiFrameStats);
    procedure PaintLayers(ACanvas: TGuiCanvas);
    function GetLayer(AKind: TGuiLayerKind): TGuiControl;
    function NextFocusableControl(AFrom: TGuiControl; AReverse: Boolean): TGuiControl;
    function FindFocusableAfter(AControl, AFrom: TGuiControl; AReverse: Boolean; var AFoundFrom: Boolean): TGuiControl;
    function FindFirstFocusable(AControl: TGuiControl; AReverse: Boolean): TGuiControl;
  protected
    function GetRoot: TGuiControl; override;
    function GetModalControl: TGuiControl; override;
    function GetHoveredControl: TGuiControl; override;
    function GetFocusedControl: TGuiControl; override;
    function GetPressedControl: TGuiControl; override;
    function GetMousePosition: TGuiPoint; override;
  public
    constructor Create;
    destructor Destroy; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl;
    procedure RecordPaintSample(AControl: TObject; ATimeNS: UInt64; APrimitives, ABatches: Integer);
    property Observer: TGuiContextObserver read GetObserver;
    property PeerCount: Integer read GetPeerCount;
    property Peers[AIndex: Integer]: TGuiContext read GetPeer;
    procedure Resize(AWidth, AHeight: TGuiFloat);
    procedure UpdateLayout;
    function LayoutPending: Boolean;
    procedure RecordControls(AStats: TGuiFrameStats);
    procedure Paint(ACanvas: TGuiCanvas);
    procedure ProcessEvent(var AEvent: TGuiEvent);
    procedure ShowModal(AControl: TGuiControl); override;
    function AllowsModalInput(AControl: TGuiControl): Boolean;
    procedure ReplaceModal(AOld, ANew: TGuiControl; AAlias: TGuiControl = nil);
    procedure DetachControl(AControl: TGuiControl); override;
    procedure CloseModal(AControl: TGuiControl = nil); override;
    procedure RestoreFocus; override;
    function RestoreFocusWithin(ARoot, AExcept: TGuiControl): Boolean; override;
    function MouseCursor: TGuiMouseCursor;
    function SetFocus(AControl: TGuiControl): Boolean; override;
    function FocusFirst: Boolean;
    function FocusNext: Boolean; override;
    function FocusIndicatorsEnabled: Boolean; override;
    function FocusPrevious: Boolean;
    procedure ClearFocus;
    procedure ClearHover;
    procedure CancelInput; override;
    procedure ReleaseCapture(AControl: TGuiControl); override;
    function ControlContains(AParent, AControl: TGuiControl): Boolean; override;
    procedure ClosePopups(AExcept: TGuiControl); override;
    function WantsMouse: Boolean;
    function WantsKeyboard: Boolean;
    function WantsTextInput: Boolean;
    property Shortcuts: TGuiShortcutRouter read FShortcuts;
    property OwnerContext: TGuiContext read FOwnerContext write SetOwnerContext;
    property Root: TGuiControl read FRoot;
    property Layers[AKind: TGuiLayerKind]: TGuiControl read GetLayer;
    property ModalControl: TGuiControl read GetModalControl;
    property HoveredControl: TGuiControl read FHoveredControl;
    property FocusedControl: TGuiControl read FFocusedControl;
    property FocusRevision: UInt64 read FFocusRevision;
    property PointerPressRevision: UInt64 read FPointerPressRevision;
    procedure CancelFileDrop;
    property FileDropTarget: TGuiControl read FFileTarget;
    property Dragging: Boolean read FDragging;
    property DragTarget: TGuiControl read FDragTarget;
    property CapturedControl: TGuiControl read FCapturedControl;
    property PressedControl: TGuiControl read FPressedControl;
    property ShowFocus: Boolean read FShowFocus write SetShowFocus;
    property TooltipStyle: TGuiStyle read FTooltipStyle write FTooltipStyle;
    property UseTooltipStyle: Boolean read FUseTooltipStyle write FUseTooltipStyle;
    property TooltipDelay: Cardinal read FTooltipDelay write FTooltipDelay;
    property TooltipMaxWidth: TGuiFloat read FTooltipMaxWidth write FTooltipMaxWidth;
    property TooltipsEnabled: Boolean read FTooltipsEnabled write FTooltipsEnabled;
    property OnFocusChanged: TGuiFocusChangedEvent read FOnFocusChanged write FOnFocusChanged;
  end;

implementation

uses PasSDL3.GUI.Controls.Feedback;

constructor TGuiContextObserver.Create(AOwner: TGuiContext);
begin
  inherited Create;
  if NOT Assigned(AOwner) OR Assigned(AOwner.OwnerContext) OR Assigned(AOwner.Observer) then
    raise EArgumentException.Create('A free host context is required');
  FOwner:=AOwner;
  FOwner.FObserver:=Self;
end;

destructor TGuiContextObserver.Destroy;
begin
  if Assigned(FOwner) then FOwner.FObserver:=nil;
  inherited;
end;

procedure TGuiContext.SetOwnerContext(AValue: TGuiContext);
begin
  if FOwnerContext = AValue then Exit;
  if Assigned(AValue) then
  begin
    if (Self = AValue) OR Assigned(AValue.OwnerContext) OR Assigned(FObserver) OR (PeerCount > 0) then
      raise EArgumentException.Create('Invalid context owner');
    if NOT Assigned(AValue.FPeers) then AValue.FPeers:=TList.Create;
    AValue.FPeers.Add(Self);
  end;
  if Assigned(FOwnerContext) then FOwnerContext.FPeers.Remove(Self);
  FOwnerContext:=AValue;
end;

function TGuiContext.GetPeerCount: Integer;
begin
  if Assigned(FPeers) then Result:=FPeers.Count else Result:=0;
end;

function TGuiContext.GetPeer(AIndex: Integer): TGuiContext;
begin
  if (AIndex < 0) OR (AIndex >= PeerCount) then raise EArgumentOutOfRangeException.Create('Invalid peer index');
  Result:=TGuiContext(FPeers[AIndex]);
end;

function TGuiContext.GetObserver: TGuiContextObserver;
begin
  if Assigned(FOwnerContext) then Result:=FOwnerContext.FObserver else Result:=FObserver;
end;

procedure TGuiContext.RecordPaintSample(AControl: TObject; ATimeNS: UInt64; APrimitives, ABatches: Integer);
begin
  if Assigned(Observer) then Observer.Sample(TGuiControl(AControl), ATimeNS, APrimitives, ABatches);
end;

procedure TGuiContext.TraceRoute(AStage: TGuiRouteStage; const ATarget: String; const AEvent: TGuiEvent);
var
  Key: Integer;
begin
  if NOT Assigned(Observer) then Exit;
  Key:=0;
  if (AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = [gemCtrl]) then Key:=AEvent.KeyCode;
  Observer.Trace(Self, AStage, ATarget, AEvent.Kind, Key, AEvent.Handled);
end;

procedure TGuiContext.DispatchTo(AControl: TGuiControl; var AEvent: TGuiEvent);
var
  Target: String;
begin
  if NOT Assigned(Observer) then
  begin
    AControl.DispatchEvent(AEvent);
    Exit;
  end;
  { The handler can destroy the target or detach the observer. }
  Target:=AControl.ClassName;
  AControl.DispatchEvent(AEvent);
  TraceRoute(grsControl, Target, AEvent);
end;

function TGuiContext.WantsMouse: Boolean;
begin
  Result:=Assigned(FFileTarget) OR FDragging OR Assigned(FCapturedControl) OR (ModalInputRoot <> nil) OR
    (CanReceiveInput(FHoveredControl) AND NOT (FHoveredControl IS TGuiLayerControl)) OR
    (CanReceiveInput(FFocusedControl) AND (FFocusedControl.PopupOpen OR (FFocusedControl.ActiveChildPopup <> nil)));
end;

function TGuiContext.WantsKeyboard: Boolean;
begin
  Result:=(ModalInputRoot <> nil) OR CanReceiveInput(FFocusedControl);
end;

function TGuiContext.WantsTextInput: Boolean;
begin
  Result:=CanReceiveInput(FFocusedControl) AND (FFocusedControl.ActiveChildPopup = nil) AND FFocusedControl.WantsTextInput;
end;

function TGuiContext.MouseCursor: TGuiMouseCursor;
var Control, Ancestor: TGuiControl;
begin
  Result:=gmcArrow;
  if FDragging then
  begin
    if Assigned(FDragTarget) then Result:=gmcMove;
    Exit;
  end;
  Control:=FCapturedControl;
  if NOT Assigned(Control) then Control:=FHoveredControl;
  if NOT Assigned(Control) then Exit;
  Ancestor:=Control;
  while Assigned(Ancestor) do
  begin
    if NOT Ancestor.Visible OR NOT Ancestor.Enabled then Exit;
    Ancestor:=Ancestor.Parent;
  end;
  Result:=Control.MouseCursorAt(FMousePosition);
end;

function TGuiContext.DispatchMenuKey(AControl: TGuiControl; var AEvent: TGuiEvent): Boolean;
begin
  Result:=Assigned(AControl) AND AControl.DispatchShortcut(AEvent);
  if Result AND Assigned(Observer) then TraceRoute(grsMenu, 'Menu / local shortcut', AEvent);
end;

function TGuiLayerControl.HitTest(const APoint: TGuiPoint): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;

  if (NOT Visible) OR (NOT Enabled) OR (NOT GuiRectContains(AbsoluteBounds, APoint)) then
    Exit;

  for I:=ChildCount - 1 downto 0 do
  begin
    Result:=Children[I].HitTest(APoint);
    if Assigned(Result) then
      Exit;
  end;
end;

function TGuiLayerControl.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;

  if (NOT Visible) OR (NOT Enabled) OR (NOT GuiRectContains(AbsoluteBounds, APoint)) then
    Exit;

  for I:=ChildCount - 1 downto 0 do
  begin
    Result:=Children[I].HitTestOverlay(APoint);
    if Assigned(Result) then
      Exit;
  end;
end;

function TGuiContext.GetRoot: TGuiControl;
begin
  Result:=FRoot;
end;

function TGuiContext.GetHoveredControl: TGuiControl;
begin
  Result:=FHoveredControl;
end;

function TGuiContext.GetFocusedControl: TGuiControl;
begin
  Result:=FFocusedControl;
end;

function TGuiContext.GetPressedControl: TGuiControl;
begin
  Result:=FPressedControl;
end;

function TGuiContext.GetMousePosition: TGuiPoint;
begin
  Result:=FMousePosition;
end;

constructor TGuiContext.Create;
var
  LayerKind: TGuiLayerKind;
begin
  inherited Create;
  for LayerKind:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
  begin
    FLayers[LayerKind]:=TGuiLayerControl.Create;
    FLayers[LayerKind].AttachContext(Self);
    FLayers[LayerKind].Name:='Layer';
    FLayers[LayerKind].BackgroundColor:=GuiColor(0, 0, 0, 0);
    FLayers[LayerKind].BorderColor:=GuiColor(0, 0, 0, 0);
  end;

  FRoot:=FLayers[glkWorld];
  FRoot.Name:='Root';
  FRoot.BackgroundColor:=GuiColor(22, 25, 29);
  FShortcuts:=TGuiShortcutRouter.Create;
  FModalStack:=TList.Create;
  FModalAliases:=TList.Create;
  FFocusHistory:=TList.Create;
  FGamepadAxisXState:=0;
  FGamepadAxisYState:=0;
  FShowFocus:=True;
  FTooltipsEnabled:=True;
  FTooltipDelay:=500;
  FTooltipMaxWidth:=320;
end;

destructor TGuiContext.Destroy;
var
  LayerKind: TGuiLayerKind;
begin
  if Assigned(FObserver) then FObserver.FOwner:=nil;
  FObserver:=nil;
  SetOwnerContext(nil);
  while PeerCount > 0 do Peers[PeerCount - 1].OwnerContext:=nil;
  FreeAndNil(FPeers);
  for LayerKind:=High(TGuiLayerKind) downto Low(TGuiLayerKind) do
  begin
    FLayers[LayerKind].Free;
    FLayers[LayerKind]:=nil;
  end;
  FShortcuts.Free;
  FModalStack.Free;
  FModalAliases.Free;
  FFocusHistory.Free;

  inherited Destroy;
end;

procedure TGuiContext.DetachControl(AControl: TGuiControl);
var
  I: Integer;
  Layer: TGuiLayerKind;
  procedure ClearPopupReferences(ANode: TGuiControl);
  var J: Integer;
  begin
    if NOT Assigned(ANode) then Exit;
    if Assigned(ANode.PopupMenu) AND ControlContains(AControl, ANode.PopupMenu) then ANode.PopupMenu:=nil;
    for J:=0 to ANode.ChildCount - 1 do ClearPopupReferences(ANode.Children[J]);
  end;
  function ContainsPopup(ANode: TGuiControl): Boolean;
  var J: Integer;
  begin
    Result:=ANode IS TGuiPopupControl;
    if Result then Exit;
    for J:=0 to ANode.ChildCount - 1 do
      if ContainsPopup(ANode.Children[J]) then
      begin
        Result:=True;
        Exit;
      end;
  end;
begin
  if ContainsPopup(AControl) then
    for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do ClearPopupReferences(FLayers[Layer]);
  if Assigned(FFocusHistory) then
    for I:=FFocusHistory.Count - 1 downto 0 do
      if ControlContains(AControl, TGuiControl(FFocusHistory[I])) then FFocusHistory.Delete(I);
  // Detachment also runs during destruction: do not invoke application callbacks.
  if ControlContains(AControl, FFocusedControl) then
  begin
    FFocusedControl.Focused:=False;
    FFocusedControl.FocusVisible:=False;
    FFocusedControl.DetachedFromContext;
    FFocusedControl:=nil;
    Inc(FFocusRevision);
  end;
  if ControlContains(AControl, FHoveredControl) then
  begin
    FHoveredControl.Hovered:=False;
    FHoveredControl:=nil;
  end;
  if ControlContains(AControl, FFileTarget) then CancelFileDrop;
  if ControlContains(AControl, FDragSource) then ClearDrag;
  if ControlContains(AControl, FDragTarget) then FDragTarget:=nil;
  if ControlContains(AControl, FCapturedControl) then
  begin
    FCapturedControl.Pressed:=False;
    FCapturedControl:=nil;
  end;
  if ControlContains(AControl, FPressedControl) then
    FPressedControl:=nil;
  if Assigned(FModalStack) then
    for I:=FModalStack.Count - 1 downto 0 do
      if ControlContains(AControl, TGuiControl(FModalStack[I])) then
      begin
        FModalStack.Delete(I);
        FModalAliases.Delete(I);
      end;
end;

procedure TGuiContext.Resize(AWidth, AHeight: TGuiFloat);
var
  LayerKind: TGuiLayerKind;
begin
  for LayerKind:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
  begin
    FLayers[LayerKind].Bounds:=GuiRect(0, 0, AWidth, AHeight);
    FLayers[LayerKind].InvalidateLayout;
  end;
end;

procedure TGuiContext.UpdateLayout;
begin
  LayoutLayers(nil);
end;

procedure TGuiContext.LayoutLayers(AStats: TGuiFrameStats);
var
  LayerKind: TGuiLayerKind;
begin
  for LayerKind:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
  begin
    if FLayers[LayerKind].LayoutDirty then
    begin
      if Assigned(AStats) then AStats.RecordLayout;
      FLayers[LayerKind].Arrange(FLayers[LayerKind].Bounds);
      FLayers[LayerKind].CaptureLayoutState;
    end;
  end;
end;

function TGuiContext.LayoutPending: Boolean;
var
  Layer: TGuiLayerKind;
begin
  for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
    if FLayers[Layer].LayoutDirty then Exit(True);
  Result:=False;
end;

procedure TGuiContext.RecordControls(AStats: TGuiFrameStats);
var
  Layer: TGuiLayerKind;

  procedure CountControls(AControl: TGuiControl);
  var
    I: Integer;
  begin
    AStats.RecordControls(1);
    for I:=0 to AControl.ChildCount - 1 do CountControls(AControl.Children[I]);
  end;

begin
  for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do CountControls(FLayers[Layer]);
end;

procedure TGuiContext.Paint(ACanvas: TGuiCanvas);
var
  InteractionStage: TGuiInteractionStage;
  Started: UInt64;
  Stats: TGuiFrameStats;
begin
  { Timed activation runs before traversal: handlers may remove controls safely. }
  for InteractionStage:=Low(TGuiInteractionStage) to High(TGuiInteractionStage) do
  begin
    if Assigned(FCapturedControl) then
      FCapturedControl.UpdateInteraction(InteractionStage);
    if Assigned(FFocusedControl) then
      FFocusedControl.UpdateInteraction(InteractionStage);
  end;
  Stats:=ACanvas.FrameStats;
  if NOT Assigned(Stats) then
  begin
    UpdateLayout;
    PaintLayers(ACanvas);
    if Assigned(Observer) then Observer.Overlay(Self, ACanvas);
    Exit;
  end;

  Started:=Stats.Start;
  LayoutLayers(Stats);
  Stats.Finish(grpLayout, Started);
  Started:=Stats.Start;
  PaintLayers(ACanvas);
  Stats.Finish(grpPaint, Started);
  RecordControls(Stats);
  if Assigned(Observer) then Observer.Overlay(Self, ACanvas);
end;

procedure TGuiContext.PaintLayers(ACanvas: TGuiCanvas);
var
  LayerKind: TGuiLayerKind;
  Control, Ancestor: TGuiControl;
  Size: TGuiSize;
  Rect: TGuiRect;
  PreviousFont: String;
  HintStyle: TGuiStyle;
  HintText: String;
  Rows: TGuiTextRows;
  I: Integer;
  LineHeight, Width: TGuiFloat;
begin

  for LayerKind:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
    FLayers[LayerKind].Paint(ACanvas);

  for LayerKind:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
    FLayers[LayerKind].PaintOverlay(ACanvas);
  if FDragging then PaintDrag(ACanvas);
  if FFileDropActive then
  begin
    PaintFileTarget(ACanvas);
    Exit;
  end;
  if FTooltipsEnabled AND NOT FHintDismissed AND NOT Assigned(FCapturedControl) AND (TThread.GetTickCount64 - FHoverSince >= FTooltipDelay) then
  begin
    Control:=FHoveredControl;
    Ancestor:=Control;
    while Assigned(Ancestor) do
    begin
      if NOT Ancestor.Visible OR NOT Ancestor.Enabled then Exit;
      Ancestor:=Ancestor.Parent;
    end;
    while Assigned(Control) do
    begin
      for I:=0 to Control.ChildCount - 1 do
        if (Control.Children[I] IS TGuiRichToolTip) AND Control.Children[I].Enabled then
        begin
          if HitTest(FMousePosition) = FHoveredControl then
            TGuiRichToolTip(Control.Children[I]).ShowAt(ACanvas, FMousePosition, FRoot.AbsoluteBounds, FTooltipMaxWidth);
          Exit;
        end;
      HintText:=Control.HintAt(FMousePosition);
      if HintText <> '' then Break;
      Control:=Control.Parent;
    end;
    if Assigned(Control) AND Control.Visible then
    begin
      PreviousFont:=ACanvas.FontName;
      ACanvas.FontName:=Control.FontName;
      try
        HintText:=StringReplace(HintText, #13#10, #10, [rfReplaceAll]);
        HintText:=StringReplace(HintText, #13, #10, [rfReplaceAll]);
        Width:=Max(1, Min(Max(16, FTooltipMaxWidth), FRoot.Bounds.Width) - 16);
        Rows:=GuiLayoutText(ACanvas, HintText, Width, True);
        Size:=ACanvas.MeasureText('Mg');
        LineHeight:=Max(1, Size.Height);
        Width:=0;
        for I:=0 to High(Rows) do Width:=Max(Width, Rows[I].Width);
        Rect:=GuiRect(FMousePosition.X + 12, FMousePosition.Y + 18,
          Min(FRoot.Bounds.Width, Width + 16), Min(FRoot.Bounds.Height, Length(Rows) * LineHeight + 12));
        Rect.Left:=Max(0, Min(Rect.Left, FRoot.Bounds.Width - Rect.Width));
        Rect.Top:=Max(0, Min(Rect.Top, FRoot.Bounds.Height - Rect.Height));
        if FUseTooltipStyle then HintStyle:=FTooltipStyle else HintStyle:=Control.Style;
        ACanvas.DrawSurface(HintStyle.Background, Rect, HintStyle.CornerRadius);
        ACanvas.DrawRoundedBorder(Rect, HintStyle.CornerRadius, 1, HintStyle.BorderColor);
        ACanvas.PushClipRect(GuiInflateRect(Rect, GuiBoxLTRB(8, 6, 8, 6)));
        try
          for I:=0 to High(Rows) do
          begin
            if I * LineHeight >= Rect.Height - 12 then Break;
            ACanvas.DrawText(Copy(HintText, Rows[I].StartIndex + 1, Rows[I].TextLength),
              GuiRect(Rect.Left + 8, Rect.Top + 6 + I * LineHeight, Max(0, Rect.Width - 16), LineHeight), HintStyle.TextColor);
          end;
        finally
          ACanvas.PopClipRect;
        end;
      finally
        ACanvas.FontName:=PreviousFont;
      end;
    end;
  end;
end;

procedure TGuiContext.SetHoveredControl(AControl: TGuiControl; const APosition: TGuiPoint);
var
  Event: TGuiEvent;
begin
  FMousePosition:=APosition;
  if FHoveredControl = AControl then
    Exit;
  FHintDismissed:=False;
  FHoverSince:=TThread.GetTickCount64;

  Event:=Default(TGuiEvent);
  Event.Kind:=gekMouseLeave;
  Event.Position:=APosition;
  Event.Handled:=False;

  if Assigned(FHoveredControl) then
    DispatchTo(FHoveredControl, Event);

  FHoveredControl:=AControl;

  Event.Kind:=gekMouseEnter;
  Event.Handled:=False;

  if Assigned(FHoveredControl) then
    DispatchTo(FHoveredControl, Event);
end;

procedure TGuiContext.SetFocusedControl(AControl: TGuiControl);
var
  Event: TGuiEvent;
  OldControl: TGuiControl;
begin
  if FFocusedControl = AControl then
    Exit;

  OldControl:=FFocusedControl;
  Event:=Default(TGuiEvent);
  Event.Kind:=gekBlur;
  Event.Position:=GuiPoint(0, 0);
  Event.Handled:=False;

  if Assigned(FFocusedControl) then
  begin
    if FFocusedControl.ActiveChildPopup <> nil then FFocusedControl.ActiveChildPopup.ClosePopups(nil);
    FFocusedControl.Focused:=False;
    FFocusedControl.FocusVisible:=False;
    DispatchTo(FFocusedControl, Event);
  end;

  FFocusedControl:=AControl;
  Inc(FFocusRevision);
  if Assigned(AControl) then
  begin
    FFocusHistory.Remove(AControl);
    FFocusHistory.Add(AControl);
  end;

  Event.Kind:=gekFocus;
  Event.Handled:=False;

  if Assigned(FFocusedControl) then
  begin
    FFocusedControl.Focused:=True;
    FFocusedControl.FocusVisible:=FShowFocus AND FKeyboardFocus AND FFocusedControl.ShowFocus;
    DispatchTo(FFocusedControl, Event);
  end;

  if Assigned(FOnFocusChanged) then
    FOnFocusChanged(Self, OldControl, FFocusedControl);
end;

function TGuiContext.FocusIndicatorsEnabled: Boolean;
begin
  Result:=FShowFocus;
end;

procedure TGuiContext.SetShowFocus(AValue: Boolean);
begin
  FShowFocus:=AValue;

  if Assigned(FFocusedControl) then
    FFocusedControl.FocusVisible:=FShowFocus AND FKeyboardFocus AND FFocusedControl.ShowFocus;
end;

procedure TGuiContext.SetKeyboardFocus(AValue: Boolean);
begin
  FKeyboardFocus:=AValue;
  if Assigned(FFocusedControl) then
    FFocusedControl.FocusVisible:=FShowFocus AND FKeyboardFocus AND FFocusedControl.ShowFocus;
end;

function TGuiContext.FindFirstFocusable(AControl: TGuiControl; AReverse: Boolean): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;

  if NOT Assigned(AControl) then
    Exit;

  if AReverse then
  begin
    for I:=AControl.ChildCount - 1 downto 0 do
    begin
      Result:=FindFirstFocusable(AControl.Children[I], AReverse);
      if Assigned(Result) then
        Exit;
    end;
  end;

  if CanFocusControl(AControl) then
  begin
    Result:=AControl;
    Exit;
  end;

  if NOT AReverse then
  begin
    for I:=0 to AControl.ChildCount - 1 do
    begin
      Result:=FindFirstFocusable(AControl.Children[I], AReverse);
      if Assigned(Result) then
        Exit;
    end;
  end;
end;

function TGuiContext.FindFocusableAfter(AControl, AFrom: TGuiControl; AReverse: Boolean; var AFoundFrom: Boolean): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;

  if NOT Assigned(AControl) then
    Exit;

  if AReverse then
  begin
    for I:=AControl.ChildCount - 1 downto 0 do
    begin
      Result:=FindFocusableAfter(AControl.Children[I], AFrom, AReverse, AFoundFrom);
      if Assigned(Result) then
        Exit;
    end;
  end;

  { Forward traversal still has to visit the focused container's children. }
  if AControl = AFrom then
    AFoundFrom:=True
  else if AFoundFrom AND CanFocusControl(AControl) then
  begin
    Result:=AControl;
    Exit;
  end;

  if NOT AReverse then
  begin
    for I:=0 to AControl.ChildCount - 1 do
    begin
      Result:=FindFocusableAfter(AControl.Children[I], AFrom, AReverse, AFoundFrom);
      if Assigned(Result) then
        Exit;
    end;
  end;
end;

function TGuiContext.NextFocusableControl(AFrom: TGuiControl; AReverse: Boolean): TGuiControl;
var
  FoundFrom: Boolean;
  FocusRoot: TGuiControl;
begin
  FocusRoot:=ActiveFocusRoot;

  if NOT Assigned(AFrom) then
  begin
    Result:=FindFirstFocusable(FocusRoot, AReverse);
    Exit;
  end;

  FoundFrom:=False;
  Result:=FindFocusableAfter(FocusRoot, AFrom, AReverse, FoundFrom);

  if NOT Assigned(Result) then
    Result:=FindFirstFocusable(FocusRoot, AReverse);
end;

function TGuiContext.SetFocus(AControl: TGuiControl): Boolean;
begin
  Result:=CanFocusControl(AControl);

  if Result then
    SetFocusedControl(AControl);
end;

function TGuiContext.FocusFirst: Boolean;
begin
  Result:=SetFocus(FindFirstFocusable(ActiveFocusRoot, False));
end;

function TGuiContext.FocusNext: Boolean;
begin
  Result:=SetFocus(NextFocusableControl(FFocusedControl, False));
end;

function TGuiContext.FocusPrevious: Boolean;
begin
  Result:=SetFocus(NextFocusableControl(FFocusedControl, True));
end;

procedure TGuiContext.ClearHover;
begin
  CancelFileDrop;
  SetHoveredControl(nil, FMousePosition);
end;

procedure TGuiContext.ClearFocus;
begin
  SetFocusedControl(nil);
end;

procedure TGuiContext.ReleaseCapture(AControl: TGuiControl);
begin
  if NOT Assigned(AControl) then Exit;
  if FPressedControl = AControl then FPressedControl:=nil;
  if FCapturedControl = AControl then FCapturedControl:=nil;
  if FDragSource = AControl then ClearDrag;
  AControl.Pressed:=False;
end;

procedure TGuiContext.CancelInput;
var
  Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=gekCancel;
  CancelFileDrop;
  if FDragging then FinishDrag(False) else ClearDrag;
  if Assigned(FCapturedControl) then DispatchTo(FCapturedControl, Event);
  FCapturedControl:=nil;
  FPressedControl:=nil;
  FGamepadAxisXState:=0;
  FGamepadAxisYState:=0;
  SetHoveredControl(nil, GuiPoint(0, 0));
  ClearFocus;
  ClosePopups(nil);
end;

procedure TGuiContext.ActivateFocusedControl(var AEvent: TGuiEvent);
begin
  if Assigned(FFocusedControl) then
  begin
    FFocusedControl.PerformClick;
    AEvent.Handled:=True;
  end;
end;

procedure TGuiContext.MoveFocus(AReverse: Boolean; var AEvent: TGuiEvent);
var
  NextControl: TGuiControl;
begin
  if Assigned(FFocusedControl) AND FFocusedControl.HandleFocusNavigation(AReverse) then
  begin
    AEvent.Handled:=True;
    Exit;
  end;
  NextControl:=NextFocusableControl(FFocusedControl, AReverse);
  if Assigned(NextControl) then
    NextControl.PrepareFocusNavigation(AReverse);
  SetFocusedControl(NextControl);
  AEvent.Handled:=True;
end;

function TGuiContext.GamepadAxisState(AValue: TGuiFloat): Integer;
begin
  Result:=0;

  if AValue < -16000 then
    Result:=-1
  else
  if AValue > 16000 then
    Result:=1;
end;

function TGuiContext.CanFocusControl(AControl: TGuiControl): Boolean;
begin
  Result:=CanReceiveInput(AControl) AND AControl.CanFocus AND AControl.TabStop;
end;

function TGuiContext.CanReceiveInput(AControl: TGuiControl): Boolean;
var
  Ancestor: TGuiControl;
begin
  Result:=False;
  if NOT Assigned(AControl) then
    Exit;
  if NOT AControl.HasContext(Self) then
    Exit;
  if NOT AllowsModalInput(AControl) then
    Exit;
  Ancestor:=AControl;
  while Assigned(Ancestor) do
  begin
    if (NOT Ancestor.Visible) OR (NOT Ancestor.Enabled) then
      Exit;
    Ancestor:=Ancestor.Parent;
  end;
  Result:=True;
end;

function TGuiContext.ActiveFocusRoot: TGuiControl;
var Ancestor: TGuiControl;
begin
  Result:=ModalInputRoot;
  if NOT Assigned(Result) then
  begin
    Ancestor:=FFocusedControl;
    while Assigned(Ancestor) do
    begin
      if Ancestor.DefinesFocusScope then
      begin
        Result:=Ancestor;
        Exit;
      end;
      Ancestor:=Ancestor.Parent;
    end;
  end;
  if NOT Assigned(Result) then
    Result:=FRoot;
end;

function TGuiContext.ControlContains(AParent, AControl: TGuiControl): Boolean;
var
  I: Integer;
begin
  Result:=False;

  if (NOT Assigned(AParent)) OR (NOT Assigned(AControl)) then
    Exit;

  if AParent = AControl then
  begin
    Result:=True;
    Exit;
  end;

  for I:=0 to AParent.ChildCount - 1 do
  begin
    Result:=ControlContains(AParent.Children[I], AControl);
    if Result then
      Exit;
  end;
end;

function TGuiContext.GetLayer(AKind: TGuiLayerKind): TGuiControl;
begin
  Result:=FLayers[AKind];
end;

function TGuiContext.GetModalControl: TGuiControl;
begin
  Result:=ModalInputRoot;
  if Assigned(Result) AND (FModalAliases.Last <> nil) then Result:=TGuiControl(FModalAliases.Last);
end;

function TGuiContext.AllowsModalInput(AControl: TGuiControl): Boolean;
var
  Modal: TGuiControl;
begin
  Modal:=ModalInputRoot;
  Result:=(Modal = nil) OR ControlContains(Modal, AControl);
end;

function TGuiContext.ModalInputRoot: TGuiControl;
begin
  Result:=nil;
  if FModalStack.Count > 0 then
    Result:=TGuiControl(FModalStack[FModalStack.Count - 1]);
end;

function TGuiContext.HitTest(const APoint: TGuiPoint): TGuiControl;
var
  LayerKind: TGuiLayerKind;
  Modal: TGuiControl;
begin
  Modal:=ModalInputRoot;
  if Assigned(Modal) then
  begin
    Result:=Modal.HitTestOverlay(APoint);
    if NOT Assigned(Result) then
      Result:=Modal.HitTest(APoint);

    if NOT Assigned(Result) then
      Result:=Modal;

    Exit;
  end;

  for LayerKind:=High(TGuiLayerKind) downto Low(TGuiLayerKind) do
  begin
    Result:=FLayers[LayerKind].HitTestOverlay(APoint);
    if Assigned(Result) then
      Exit;

    Result:=FLayers[LayerKind].HitTest(APoint);
    if Assigned(Result) then
      Exit;
  end;

  Result:=nil;
end;

procedure TGuiContext.ReplaceModal(AOld, ANew: TGuiControl; AAlias: TGuiControl);
var
  I: Integer;
begin
  if NOT Assigned(ANew) OR NOT ANew.HasContext(Self) then Exit;
  I:=FModalStack.IndexOf(AOld);
  if I >= 0 then
  begin
    FModalStack[I]:=ANew;
    FModalAliases[I]:=AAlias;
  end;
end;

procedure TGuiContext.ShowModal(AControl: TGuiControl);
begin
  if NOT Assigned(AControl) then
    Exit;

  if (FModalStack.IndexOf(AControl) >= 0) OR (FModalAliases.IndexOf(AControl) >= 0) then
    Exit;
  CancelInput;

  if Assigned(AControl.Parent) then
    AControl.Parent.Remove(AControl);

  FLayers[glkDialog].Add(AControl);
  AControl.Visible:=True;
  FModalStack.Add(AControl);
  FModalAliases.Add(nil);
  ClearFocus;
end;

procedure TGuiContext.RestoreFocus;
var I: Integer;
Control: TGuiControl;
begin
  for I:=FFocusHistory.Count - 1 downto 0 do
  begin
    Control:=TGuiControl(FFocusHistory[I]);
    if CanFocusControl(Control) then
    begin
      SetFocusedControl(Control);
      Exit;
    end;
  end;
  ClearFocus;
end;

function TGuiContext.RestoreFocusWithin(ARoot, AExcept: TGuiControl): Boolean;
var
  I: Integer;
  Control: TGuiControl;
begin
  Result:=False;
  for I:=FFocusHistory.Count - 1 downto 0 do
  begin
    Control:=TGuiControl(FFocusHistory[I]);
    if (Control <> AExcept) AND ControlContains(ARoot, Control) AND
      CanFocusControl(Control) then
    begin
      SetFocusedControl(Control);
      Result:=True;
      Exit;
    end;
  end;
end;

procedure TGuiContext.ClosePopups(AExcept: TGuiControl);
var
  Layer: TGuiLayerKind;
begin
  for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do
    FLayers[Layer].ClosePopups(AExcept);
end;

procedure TGuiContext.CloseModal(AControl: TGuiControl);
var
  Index: Integer;
  Control: TGuiControl;
begin
  if FModalStack.Count <= 0 then
    Exit;

  if Assigned(AControl) then
  begin
    Index:=FModalStack.IndexOf(AControl);
    if Index < 0 then Index:=FModalAliases.IndexOf(AControl);
  end else
    Index:=FModalStack.Count - 1;

  if Index < 0 then
    Exit;

  Control:=TGuiControl(FModalStack[Index]);
  if Assigned(FModalAliases[Index]) then TGuiControl(FModalAliases[Index]).Visible:=False;
  FModalAliases.Delete(Index);
  FModalStack.Delete(Index);

  if ControlContains(Control, FFocusedControl) then
    ClearFocus;

  Control.Visible:=False;
  if NOT Assigned(FFocusedControl) then RestoreFocus;
end;

procedure TGuiContext.ClearDrag;
begin
  FDragSource:=nil;
  FDragTarget:=nil;
  FDragging:=False;
  FDragData:=Default(TGuiDragData);
end;

procedure TGuiContext.FinishDrag(ADrop: Boolean);
var Source, Target: TGuiControl;
    Data: TGuiDragData;
    Dropped: Boolean;
begin
  Source:=FDragSource;
  Target:=FDragTarget;
  Data:=FDragData;
  FDragging:=False;
  FDragTarget:=nil;
  FCapturedControl:=nil;
  FPressedControl:=nil;
  Dropped:=False;
  try
    if ADrop AND CanReceiveInput(Source) AND CanReceiveInput(Target) AND Assigned(Target.OnDragDrop) then
    begin
      Target.OnDragDrop(Target, Source, Data, FMousePosition);
      Dropped:=True;
    end;
  finally
    { DetachControl clears the source if the drop removed it. }
    if FDragSource = Source then
    begin
      ClearDrag;
      if Assigned(Source.OnDragEnd) then Source.OnDragEnd(Source, Data, Dropped);
    end;
  end;
end;

procedure TGuiContext.UpdateDragTarget(const APosition: TGuiPoint);
var Target: TGuiControl;
    Data: TGuiDragData;
begin
  FMousePosition:=APosition;
  FDragTarget:=nil;
  Target:=HitTest(APosition);
  while Assigned(Target) AND NOT Assigned(Target.OnDragDrop) do Target:=Target.Parent;
  if NOT CanReceiveInput(Target) OR NOT GuiRectContains(Target.AbsoluteBounds, APosition) then Exit;
  FDragTarget:=Target;
  if Assigned(Target.OnDragOver) then
  begin
    Data:=FDragData;
    if NOT Target.OnDragOver(Target, FDragSource, Data, APosition) then FDragTarget:=nil;
  end;
end;

function TGuiContext.ProcessDrag(var AEvent: TGuiEvent): Boolean;
const
  DRAG_DISTANCE = 8;
var Cancel: TGuiEvent;
    AbortDrag: Boolean;
begin
  Result:=False;
  if NOT Assigned(FDragSource) then Exit;
  AbortDrag:=(AEvent.Kind IN [gekMouseDown, gekCancel]) OR NOT CanReceiveInput(FDragSource) OR
    ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27));
  if NOT AbortDrag AND NOT (AEvent.Kind IN [gekMouseMove, gekMouseUp, gekMouseWheel]) then Exit;
  if NOT FDragging then
  begin
    if NOT AbortDrag then
    begin
      if AEvent.Kind = gekMouseUp then
      begin
        if AEvent.Button = gmbLeft then ClearDrag else AEvent.Handled:=True;
        Exit(AEvent.Button <> gmbLeft);
      end;
      if (AEvent.Kind <> gekMouseMove) OR
        (Hypot(AEvent.Position.X - FDragOrigin.X, AEvent.Position.Y - FDragOrigin.Y) < DRAG_DISTANCE) then Exit;
    end;

    { Cancel the ordinary click, scroll or item activation before taking over capture. }
    FPressedControl:=nil;
    Cancel:=Default(TGuiEvent);
    Cancel.Kind:=gekCancel;
    DispatchTo(FDragSource, Cancel);
    SetHoveredControl(nil, FMousePosition);
    if AbortDrag then
    begin
      FCapturedControl:=nil;
      ClearDrag;
    end;
    FDragging:=Assigned(FDragSource);
  end;
  Result:=True;
  AEvent.Handled:=True;
  if NOT FDragging then Exit;
  if AbortDrag then
    FinishDrag(False)
  else if (AEvent.Kind = gekMouseMove) OR ((AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft)) then
  begin
    try
      UpdateDragTarget(AEvent.Position);
    except
      if FDragging then FinishDrag(False);
      raise;
    end;
    if FDragging AND (AEvent.Kind = gekMouseUp) then FinishDrag(True);
  end;
end;

procedure TGuiContext.PaintDrag(ACanvas: TGuiCanvas);
var R: TGuiRect;
    Size: TGuiSize;
    Style: TGuiStyle;
    OldFont: String;
begin
  if (FDragData.Caption = '') OR NOT CanReceiveInput(FDragSource) then Exit;
  Style:=FDragSource.Style;
  OldFont:=ACanvas.FontName;
  ACanvas.FontName:=FDragSource.FontName;
  try
    Size:=ACanvas.MeasureText(FDragData.Caption);
    R:=GuiRect(FMousePosition.X + 14, FMousePosition.Y + 10, Min(320, Size.Width + 20), Size.Height + 10);
    R.Left:=Max(0, Min(R.Left, FRoot.Bounds.Width - R.Width));
    R.Top:=Max(0, Min(R.Top, FRoot.Bounds.Height - R.Height));
    if Assigned(FDragTarget) then
      ACanvas.FillRoundedRect(R, 4, Style.CheckedBackgroundColor)
    else
      ACanvas.FillRoundedRect(R, 4, Style.BackgroundColor);
    ACanvas.DrawRoundedBorder(R, 4, 1, Style.BorderColor);
    R:=GuiInflateRect(R, GuiBoxLTRB(10, 0, 10, 0));
    ACanvas.PushClipRect(R);
    try
      ACanvas.DrawText(FDragData.Caption, R, Style.TextColor);
    finally
      ACanvas.PopClipRect;
    end;
  finally
    ACanvas.FontName:=OldFont;
  end;
end;

procedure TGuiContext.CancelFileDrop;
begin
  FFileTarget:=nil;
  FFileDropActive:=False;
  FFilePaths:=nil;
end;

procedure TGuiContext.ProcessFileDrop(var AEvent: TGuiEvent);
var
  Target: TGuiControl;
  Paths: TGuiFilePaths;
  Position: TGuiPoint;
begin
  if AEvent.Kind = gekDropBegin then
  begin
    CancelFileDrop;
    FFileDropActive:=NOT FDragging;
    Exit;
  end;
  if NOT FFileDropActive then Exit;
  if FDragging then
  begin
    CancelFileDrop;
    Exit;
  end;
  if AEvent.Kind = gekDropComplete then
  begin
    Target:=FFileTarget;
    Position:=FFilePosition;
    Paths:=FFilePaths;
    CancelFileDrop;
    if (Length(Paths) = 0) OR NOT CanReceiveInput(Target) OR NOT Assigned(Target.OnFileDrop) OR
      NOT ControlContains(Target, HitTest(Position)) then Exit;
    AEvent.Handled:=True;
    Target.OnFileDrop(Target, Paths, Position);
    Exit;
  end;
  Target:=HitTest(AEvent.Position);
  while Assigned(Target) AND NOT Assigned(Target.OnFileDrop) do Target:=Target.Parent;
  if NOT CanReceiveInput(Target) OR NOT GuiRectContains(Target.AbsoluteBounds, AEvent.Position) then Target:=nil;
  if (Length(FFilePaths) > 0) AND (Target <> FFileTarget) then
  begin
    CancelFileDrop;
    Exit;
  end;
  FFilePosition:=AEvent.Position;
  FFileTarget:=Target;
  if Assigned(Target) AND Assigned(Target.OnFileOver) AND NOT Target.OnFileOver(Target, AEvent.Position) then FFileTarget:=nil;
  AEvent.Handled:=Assigned(FFileTarget);
  if AEvent.Kind <> gekDropFile then Exit;
  if NOT AEvent.Handled OR (AEvent.Text = '') then
  begin
    CancelFileDrop;
    Exit;
  end;
  SetLength(FFilePaths, Length(FFilePaths) + 1);
  FFilePaths[High(FFilePaths)]:=String(AEvent.Text);
end;

procedure TGuiContext.PaintFileTarget(ACanvas: TGuiCanvas);
var
  R, Clip: TGuiRect;
  C: TGuiColor;
  Ancestor: TGuiControl;
begin
  if NOT Assigned(FFileTarget) then Exit;
  if NOT CanReceiveInput(FFileTarget) then
  begin
    CancelFileDrop;
    Exit;
  end;
  R:=FFileTarget.AbsoluteBounds;
  Ancestor:=FFileTarget.Parent;
  while Assigned(Ancestor) do
  begin
    if Ancestor.ClipChildren then
    begin
      Clip:=Ancestor.AbsoluteBounds;
      R.Width:=Max(0, Min(R.Left + R.Width, Clip.Left + Clip.Width) - Max(R.Left, Clip.Left));
      R.Height:=Max(0, Min(R.Top + R.Height, Clip.Top + Clip.Height) - Max(R.Top, Clip.Top));
      R.Left:=Max(R.Left, Clip.Left);
      R.Top:=Max(R.Top, Clip.Top);
    end;
    Ancestor:=Ancestor.Parent;
  end;
  if (R.Width < 4) OR (R.Height < 4) then Exit;
  C:=FFileTarget.Style.CheckedBorderColor;
  if C.A = 0 then C:=GuiColor(55, 152, 255);
  ACanvas.FillRoundedRect(R, FFileTarget.Style.CornerRadius, GuiColor(C.R, C.G, C.B, 28));
  ACanvas.DrawRoundedBorder(R, FFileTarget.Style.CornerRadius, 2, C);
end;

procedure TGuiContext.ProcessEvent(var AEvent: TGuiEvent);
var
  Target: TGuiControl;
  WindowControl: TGuiControl;
  BubbleTarget: TGuiControl;
  AxisState: Integer;
  Modal: TGuiControl;
  Popup: TGuiPopupControl;
  DragData: TGuiDragData;
  PopupActive: Boolean;
  function ShowContextMenu(const APoint: TGuiPoint): Boolean;
  var Owner: TGuiControl;
  begin
    Result:=False;
    if NOT CanReceiveInput(Target) then Exit;
    Owner:=Target;
    while Assigned(Owner) AND NOT Assigned(Owner.PopupMenu) do Owner:=Owner.Parent;
    if Assigned(Owner) AND Owner.PopupMenu.HasContext(Self) then
    begin
      Owner.PopupMenu.PopupAt(APoint);
      Result:=Owner.PopupMenu.PopupOpen;
    end
    else if CanFocusControl(Target) then Result:=Target.OpenDefaultPopup(APoint);
    AEvent.Handled:=Result;
  end;

  function DispatchAvailableMenuKey: Boolean;
  var Kind: TGuiLayerKind;
  begin
    if ModalInputRoot <> nil then
    begin
      Result:=DispatchMenuKey(ModalInputRoot, AEvent);
      Exit;
    end;
    Result:=DispatchMenuKey(ActiveFocusRoot, AEvent);
    if Result then Exit;
    for Kind:=High(TGuiLayerKind) downto Low(TGuiLayerKind) do
      if DispatchMenuKey(FLayers[Kind], AEvent) then
      begin
        Result:=True;
        Exit;
      end;
  end;
begin
  UpdateLayout;
  if AEvent.Kind IN [gekDropBegin, gekDropPosition, gekDropFile, gekDropComplete] then
  begin
    ProcessFileDrop(AEvent);
    Exit;
  end;
  if AEvent.Kind IN [gekKeyDown, gekGamepadButtonDown, gekMouseDown] then FHintDismissed:=True;
  if FFileDropActive AND ((AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27))) then
  begin
    CancelFileDrop;
    AEvent.Handled:=True;
    Exit;
  end;
  if Assigned(Observer) AND Observer.Intercept(Self, AEvent.Kind, AEvent.Position, AEvent.Button,
    (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27)) then
  begin
    AEvent.Handled:=True;
    Exit;
  end;
  if ProcessDrag(AEvent) then Exit;
  if AEvent.Kind = gekMouseDown then SetKeyboardFocus(False)
  else if (AEvent.Kind IN [gekKeyDown, gekGamepadButtonDown]) OR
    ((AEvent.Kind = gekGamepadAxis) AND (Abs(AEvent.Delta.X) >= 0.5)) then
    SetKeyboardFocus(True);
  if Assigned(FFocusedControl) AND (NOT CanFocusControl(FFocusedControl)) then
    ClearFocus;
  case AEvent.Kind of
    gekMouseMove:
    begin
      Target:=HitTest(AEvent.Position);
      SetHoveredControl(Target, AEvent.Position);

      if Assigned(FCapturedControl) then
        Target:=FCapturedControl;
    end;

    gekMouseDown:
    begin
      Inc(FPointerPressRevision);
      FMousePosition:=AEvent.Position;
      if Assigned(FFocusedControl) AND FFocusedControl.WantsPointerBinding AND (AEvent.Button <> gmbNone) then
      begin
        FCapturedControl:=FFocusedControl;
        FPressedControl:=nil;
        DispatchTo(FFocusedControl, AEvent);
        Exit;
      end;
      Target:=HitTest(AEvent.Position);
      WindowControl:=Target;
      while Assigned(WindowControl) do
      begin
        if WindowControl.ActivateWindow then
          Break;
        WindowControl:=WindowControl.Parent;
      end;
      if (AEvent.Button = gmbRight) AND ShowContextMenu(AEvent.Position) then Exit;
      Modal:=ModalInputRoot;
      if Assigned(Modal) then
        Modal.ClosePopups(Target)
      else
        ClosePopups(Target);

      SetHoveredControl(Target, AEvent.Position);
      FHintDismissed:=True;
      if CanFocusControl(Target) AND NOT Target.KeepCurrentFocusOnPointerDown then
        SetFocusedControl(Target);
      if Assigned(FFocusedControl) AND NOT CanFocusControl(FFocusedControl) then RestoreFocus;
      FCapturedControl:=Target;
      FPressedControl:=Target;
      FPressPosition:=AEvent.Position;
      { Snapshot before selection can reveal a partially visible row and scroll the view. }
      if Assigned(Target) AND (AEvent.Button = gmbLeft) AND (AEvent.Clicks <= 1) AND Assigned(Target.OnPrepareDrag) then
      begin
        DragData:=Default(TGuiDragData);
        if Target.OnPrepareDrag(Target, AEvent, DragData) AND (FCapturedControl = Target) then
        begin
          FDragSource:=Target;
          FDragOrigin:=AEvent.Position;
          FDragData:=DragData;
        end;
        if FCapturedControl <> Target then Exit;
      end;
    end;

    gekMouseUp:
    begin
      if Assigned(FCapturedControl) then
      begin
        Target:=FCapturedControl;
        if (AEvent.Button = gmbLeft) AND GuiRectContains(Target.AbsoluteBounds, AEvent.Position) then
        begin
          Target.BeforePointerRelease(AEvent);
          if FCapturedControl <> Target then
            Target:=nil;
        end;
      end
      else
        Target:=HitTest(AEvent.Position);
    end;

    gekMouseWheel:
    begin
      Target:=HitTest(AEvent.Position);
      SetHoveredControl(Target, AEvent.Position);
    end;

    gekKeyDown,
    gekKeyUp,
    gekTextEditing,
    gekTextInput: Target:=FFocusedControl;

    gekGamepadButtonDown,
    gekGamepadButtonUp,
    gekGamepadAxis: Target:=FFocusedControl;

    else Target:=FHoveredControl;
  end;

  if Assigned(Target) AND (AEvent.Kind IN [gekKeyDown, gekKeyUp, gekTextInput, gekTextEditing]) then
  begin
    Popup:=Target.ActiveChildPopup;
    if Assigned(Popup) then
    begin
      if AEvent.Kind = gekKeyDown then DispatchTo(Popup, AEvent);
      AEvent.Handled:=True;
      Exit;
    end;
    if (AEvent.Kind = gekKeyDown) AND (((AEvent.KeyCode = $40000043) AND (AEvent.Modifiers = [gemShift])) OR
      (AEvent.KeyCode = $40000065)) AND ShowContextMenu(GuiPoint(Target.AbsoluteBounds.Left + 8,
      Target.AbsoluteBounds.Top + Min(28, Target.AbsoluteBounds.Height))) then Exit;
  end;

  if AEvent.Kind = gekKeyDown then
  begin
    PopupActive:=Assigned(Target) AND (Target.PopupOpen OR Target.WantsMenuKeys);
    { Give the nearest enclosing flyout a chance to handle Escape before an
      editor consumes it. A focused dropdown still owns its own popup. }
    if Assigned(Target) AND NOT PopupActive AND (AEvent.KeyCode = 27) AND (AEvent.Modifiers = []) then
    begin
      BubbleTarget:=Target.Parent;
      while Assigned(BubbleTarget) do
      begin
        if BubbleTarget.DismissChildPopup(Target) then
        begin
          AEvent.Handled:=True;
          Exit;
        end;
        BubbleTarget:=BubbleTarget.Parent;
      end;
    end;
    if NOT PopupActive AND ((AEvent.Modifiers = [gemAlt]) OR (AEvent.KeyCode = $40000043)) AND
      (NOT Assigned(Target) OR NOT Target.WantsMenuKeys) then
      if DispatchAvailableMenuKey then Exit;
    case AEvent.KeyCode of
      9:
      begin
        MoveFocus(gemShift IN AEvent.Modifiers, AEvent);
      end;

    end;

    if (NOT AEvent.Handled) AND Assigned(Target) then
      DispatchTo(Target, AEvent);

    if NOT AEvent.Handled AND NOT PopupActive then
    begin
      Modal:=ModalInputRoot;
      Target:=FFocusedControl;
      if NOT Assigned(Target) AND NOT Assigned(Modal) then Target:=Root;
      if FShortcuts.Route(Target, Modal, AEvent) then
      begin
        if Assigned(Observer) then TraceRoute(grsShortcut, 'Action', AEvent);
        Exit;
      end;
      if Assigned(FOwnerContext) then
      begin
        if (Modal = nil) AND Assigned(FOwnerContext.ModalControl) then Modal:=Root;
        if FOwnerContext.Shortcuts.Route(Target, Modal, AEvent) then
        begin
          if Assigned(Observer) then TraceRoute(grsOwnerShortcut, 'Action', AEvent);
          Exit;
        end;
      end;
      if DispatchAvailableMenuKey then Exit;
    end;

    if NOT AEvent.Handled then
    begin
      case AEvent.KeyCode of
        13, 32:
        begin
          ActivateFocusedControl(AEvent);
        end;
      end;
    end;
  end else
  if AEvent.Kind IN [gekTextInput, gekTextEditing] then
  begin
    if Assigned(Target) then
      DispatchTo(Target, AEvent);
  end else
  if AEvent.Kind = gekGamepadButtonDown then
  begin
    if Assigned(Target) then
    begin
      Target.BeforeFocusedActivation(AEvent);
      if AEvent.Handled then
        Exit;
    end;
    case AEvent.KeyCode of
      0: ActivateFocusedControl(AEvent);
      11, 13: MoveFocus(True, AEvent);
      12, 14: MoveFocus(False, AEvent);
    end;

    if (NOT AEvent.Handled) AND Assigned(Target) then
      DispatchTo(Target, AEvent);
  end else
  if AEvent.Kind = gekGamepadAxis then
  begin
    if Assigned(Target) AND Target.WantsGamepadAxis(AEvent.KeyCode) then
    begin
      if AEvent.KeyCode = 0 then FGamepadAxisXState:=GamepadAxisState(AEvent.Delta.X);
      if AEvent.KeyCode = 1 then FGamepadAxisYState:=GamepadAxisState(AEvent.Delta.Y);
      DispatchTo(Target, AEvent);
      Exit;
    end;
    case AEvent.KeyCode of
      0:
      begin
        AxisState:=GamepadAxisState(AEvent.Delta.X);
        if (AxisState <> 0) AND (AxisState <> FGamepadAxisXState) then
          MoveFocus(AxisState < 0, AEvent)
        else
          AEvent.Handled:=True;

        FGamepadAxisXState:=AxisState;
      end;

      1:
      begin
        AxisState:=GamepadAxisState(AEvent.Delta.Y);
        if (AxisState <> 0) AND (AxisState <> FGamepadAxisYState) then
          MoveFocus(AxisState < 0, AEvent)
        else
          AEvent.Handled:=True;

        FGamepadAxisYState:=AxisState;
      end;
    end;

    if (NOT AEvent.Handled) AND Assigned(Target) then
      DispatchTo(Target, AEvent);
  end else
  if AEvent.Kind = gekMouseWheel then
  begin
    BubbleTarget:=Target;
    while Assigned(BubbleTarget) AND (NOT AEvent.Handled) do
    begin
      DispatchTo(BubbleTarget, AEvent);
      BubbleTarget:=BubbleTarget.Parent;
    end;
  end else
  if Assigned(Target) then
    DispatchTo(Target, AEvent);

  if AEvent.Kind = gekMouseUp then
  begin
    if Assigned(FPressedControl) AND (FPressedControl = HitTest(AEvent.Position)) AND (AEvent.Button = gmbLeft) then
      if NOT FPressedControl.SuppressReleaseClick then
        FPressedControl.PerformClick;

    FCapturedControl:=nil;
    FPressedControl:=nil;
  end;
end;

end.
