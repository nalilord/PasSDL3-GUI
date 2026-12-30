unit PasSDL3.GUI.Core;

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
  PasSDL3.GUI.Renderer.Canvas;

type
  TGuiControl = class;
  TGuiPopupControl = class;
  TGuiSeparatorTest = function(AIndex: Integer): Boolean of object;

  { A non-owning UI-thread reference. The control clears all registered
    references before detaching its subtree during destruction. }
  TGuiControlRef = class
  private
    FControl: TGuiControl;
    FNext, FPrevious: TGuiControlRef;
    procedure SetControl(AValue: TGuiControl);
  public
    constructor Create(AControl: TGuiControl);
    destructor Destroy; override;
    property Control: TGuiControl read FControl write SetControl;
  end;

  { Value links observe edits separately from application callbacks. }
  TGuiValueLink = class
  private
    FTarget: TGuiControlRef;
    function GetControl: TGuiControl;
  public
    constructor Create(AControl: TGuiControl);
    destructor Destroy; override;
    function Changed: Boolean; virtual; abstract;
    function Reset: Boolean; virtual;
    procedure BeforeEvent(var AEvent: TGuiEvent); virtual;
    procedure AfterEvent(const AEvent: TGuiEvent); virtual;
    procedure ReleaseCapture;
    procedure Detached; virtual;
    property Control: TGuiControl read GetControl;
  end;

  TGuiDesktopFloatEvent = function(AControl: TGuiControl; const AOrigin: TGuiPoint): Boolean of object;

  TGuiContextServices = class
  private
    FOnDesktopFloat: TGuiDesktopFloatEvent;
  protected
    FPressPosition: TGuiPoint;
    function GetRoot: TGuiControl; virtual; abstract;
    function GetModalControl: TGuiControl; virtual; abstract;
    function GetHoveredControl: TGuiControl; virtual; abstract;
    function GetFocusedControl: TGuiControl; virtual; abstract;
    function GetPressedControl: TGuiControl; virtual; abstract;
    function GetMousePosition: TGuiPoint; virtual; abstract;
  public
    procedure DetachControl(AControl: TGuiControl); virtual; abstract;
    function SetFocus(AControl: TGuiControl): Boolean; virtual; abstract;
    function FocusNext: Boolean; virtual;
    function FocusIndicatorsEnabled: Boolean; virtual;
    procedure RestoreFocus; virtual; abstract;
    function RestoreFocusWithin(ARoot, AExcept: TGuiControl): Boolean; virtual; abstract;
    procedure ShowModal(AControl: TGuiControl); virtual; abstract;
    procedure CloseModal(AControl: TGuiControl = nil); virtual; abstract;
    procedure CancelInput; virtual; abstract;
    procedure ReleaseCapture(AControl: TGuiControl); virtual;
    function ControlContains(AParent, AControl: TGuiControl): Boolean; virtual; abstract;
    procedure ClosePopups(AExcept: TGuiControl); virtual; abstract;
    property OnDesktopFloat: TGuiDesktopFloatEvent read FOnDesktopFloat write FOnDesktopFloat;
    property Root: TGuiControl read GetRoot;
    property ModalControl: TGuiControl read GetModalControl;
    property HoveredControl: TGuiControl read GetHoveredControl;
    property FocusedControl: TGuiControl read GetFocusedControl;
    property PressedControl: TGuiControl read GetPressedControl;
    property MousePosition: TGuiPoint read GetMousePosition;
    property PressPosition: TGuiPoint read FPressPosition;
  end;

  TGuiLayoutState = record
  private
    FBounds: TGuiRect;
    FPadding: TGuiBox;
    FMargin: TGuiBox;
    FMinWidth: TGuiFloat;
    FMinHeight: TGuiFloat;
    FMaxWidth: TGuiFloat;
    FMaxHeight: TGuiFloat;
    FAlign: TGuiAlign;
    FAnchors: TGuiAnchors;
    FVisible: Boolean;
    FAutoSize: Boolean;
  public
    property Bounds: TGuiRect read FBounds write FBounds;
    property Padding: TGuiBox read FPadding write FPadding;
    property Margin: TGuiBox read FMargin write FMargin;
    property MinWidth: TGuiFloat read FMinWidth write FMinWidth;
    property MinHeight: TGuiFloat read FMinHeight write FMinHeight;
    property MaxWidth: TGuiFloat read FMaxWidth write FMaxWidth;
    property MaxHeight: TGuiFloat read FMaxHeight write FMaxHeight;
    property Align: TGuiAlign read FAlign write FAlign;
    property Anchors: TGuiAnchors read FAnchors write FAnchors;
    property Visible: Boolean read FVisible write FVisible;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
  end;

  TGuiNotifyEvent = procedure(Sender: TGuiControl) of object;
  TGuiMouseEvent = procedure(Sender: TGuiControl; const Event: TGuiEvent) of object;
  TGuiFocusChangedEvent = procedure(Sender: TObject; OldControl, NewControl: TGuiControl) of object;

  { A value snapshot of the pressed item. No object ownership crosses the drag. }
  TGuiDragData = record
  private
    FKey, FCaption: String;
    FTag: NativeInt;
  public
    property Key: String read FKey write FKey;
    property Caption: String read FCaption write FCaption;
    property Tag: NativeInt read FTag write FTag;
  end;

  TGuiPrepareDragEvent = function(Sender: TGuiControl; const APress: TGuiEvent; var AData: TGuiDragData): Boolean of object;
  TGuiDragOverEvent = function(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint): Boolean of object;
  TGuiDragDropEvent = procedure(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint) of object;
  TGuiFilePaths = array of String;
  TGuiFileDropEvent = procedure(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint) of object;
  TGuiFileOverEvent = function(Sender: TGuiControl; const APosition: TGuiPoint): Boolean of object;
  TGuiDragEndEvent = procedure(Sender: TGuiControl; const AData: TGuiDragData; ADropped: Boolean) of object;

  TGuiInteractionStage = (
    gisRepeat,
    gisHold,
    gisMotion,
    gisSecondaryRepeat
  );

  { Values that outrank a theme. The theme calls Apply after styling the control. }
  TGuiControlOverrides = class
  public
    procedure Apply(AControl: TGuiControl); virtual; abstract;
  end;

  TGuiControl = class
  protected type
    PControlGuard = ^TControlGuard;
    TControlGuard = record
    private
      FPrevious: PControlGuard;
      FAlive: Boolean;
    public
      property Alive: Boolean read FAlive;
    end;
  private
    FControlGuard: PControlGuard;
    FReferences: TGuiControlRef;
    FOverrides: TGuiControlOverrides;
    FValueLink: TGuiValueLink;
    FParent: TGuiControl;
    FContext: TGuiContextServices;
    FChildren: TList;
    FPopupMenu: TGuiPopupControl;
    FLastArrangeWidth: TGuiFloat;
    FLastArrangeHeight: TGuiFloat;
    FHasLastArrangeSize: Boolean;
    FLayoutDirty: Boolean;
    FLayoutState: TGuiLayoutState;
    FOnClick: TGuiNotifyEvent;
    FOnPrepareDrag: TGuiPrepareDragEvent;
    FOnDragOver: TGuiDragOverEvent;
    FOnFileDrop: TGuiFileDropEvent;
    FOnFileOver: TGuiFileOverEvent;
    FOnDragDrop: TGuiDragDropEvent;
    FOnDragEnd: TGuiDragEndEvent;
    FOnMouseEnter: TGuiNotifyEvent;
    FOnMouseLeave: TGuiNotifyEvent;
    FOnMouseDown: TGuiMouseEvent;
    FOnMouseUp: TGuiMouseEvent;
    FOnMouseMove: TGuiMouseEvent;
    FName: String;
    FStyleClass: String;
    FFontName: String;
    FHint: String;
    FBounds: TGuiRect;
    FMinWidth: TGuiFloat;
    FMinHeight: TGuiFloat;
    FMaxWidth: TGuiFloat;
    FMaxHeight: TGuiFloat;
    FVisible: Boolean;
    FEnabled: Boolean;
    FCanFocus: Boolean;
    FTabStop: Boolean;
    FShowFocus: Boolean;
    FOverlayScrollBars: Boolean;
    FFocusVisible: Boolean;
    FHovered: Boolean;
    FPressed: Boolean;
    FFocused: Boolean;
    FClipChildren: Boolean;
    FAlign: TGuiAlign;
    FAnchors: TGuiAnchors;
    FPadding: TGuiBox;
    FMargin: TGuiBox;
    FBackgroundColor: TGuiColor;
    FBorderColor: TGuiColor;
    FTextColor: TGuiColor;
    FStyle: TGuiStyle;
    FTextHorizontalAlign: TGuiHorizontalTextAlign;
    FTextVerticalAlign: TGuiVerticalTextAlign;
    FTextOffset: TGuiPoint;
    FBorderWidth, FBevelWidth: TGuiFloat;
    FBevel: TGuiBevel;
    FCaption: String;
    FTag: NativeInt;
    FData: TObject;
    FAutoSize: Boolean;
    FCursor: TGuiMouseCursor;
    procedure SetOverrides(AValue: TGuiControlOverrides);
    function CurrentLayoutState: TGuiLayoutState;
    function GetChildCount: Integer;
    function GetChildren(AIndex: Integer): TGuiControl;
  protected
    function AcceptBoundValue: Boolean;
    procedure BeginGuard(var AGuard: TControlGuard);
    procedure EndGuard(var AGuard: TControlGuard);
    function GetVisible: Boolean; virtual;
    procedure SetVisible(AValue: Boolean);
    property Context: TGuiContextServices read FContext;
    procedure SetOverlayScrollBars(AValue: Boolean); virtual;
    procedure PaintFace(ACanvas: TGuiCanvas);
    procedure PaintSelf(ACanvas: TGuiCanvas); virtual;
    procedure SetParent(AParent: TGuiControl); virtual;
    function GetChildPaintOffset: TGuiPoint; virtual;
    procedure ClosePopup; virtual;
    procedure DoClick; virtual;
    procedure DoMouseEnter; virtual;
    procedure DoMouseLeave; virtual;
    procedure DoMouseDown(const AEvent: TGuiEvent); virtual;
    procedure DoMouseUp(const AEvent: TGuiEvent); virtual;
    procedure DoMouseMove(const AEvent: TGuiEvent); virtual;
    procedure DrawControlChevron(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor; Up: Boolean = False);
    procedure DrawControlText(ACanvas: TGuiCanvas; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign = ghtaLeft; AVerticalAlign: TGuiVerticalTextAlign = gvtaCenter); virtual;
    procedure DrawBevel(ACanvas: TGuiCanvas; const ARect: TGuiRect);
    procedure DrawControlBorder(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AColor: TGuiColor;
      AWidth: TGuiFloat = -1); virtual;
    procedure PaintButtonFace(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStates: TGuiControlVisualStates);
    procedure PaintField(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStates: TGuiControlVisualStates);
    procedure PaintPopupShadow(ACanvas: TGuiCanvas; const ARect: TGuiRect);
    procedure PaintItemSeparator(ACanvas: TGuiCanvas; const ARect: TGuiRect);
    procedure PaintItemBackground(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASelected: Boolean); virtual;
    procedure PaintScrollBar(ACanvas: TGuiCanvas; const ATrack, AThumb: TGuiRect;
      AOrientation: TGuiOrientation; ADragging: Boolean; AOverlay: Boolean = False);
    function FullWidthRowRect(const ARect: TGuiRect; AScrolls: Boolean = False): TGuiRect;
    function VerticalScrollTrack(const R: TGuiRect; AInset: TGuiFloat = 2): TGuiRect;
    function ScrollContentRect(AScrolls: Boolean; AReserveText: Boolean = False): TGuiRect;
    procedure ArrangeInViewport(const ABounds: TGuiRect; const AClientSize: TGuiSize);
    procedure CompleteArrange;
  public
    { Owned by the control. }
    property Overrides: TGuiControlOverrides read FOverrides write SetOverrides;
    property Name: String read FName write FName;
    property StyleClass: String read FStyleClass write FStyleClass;
    property FontName: String read FFontName write FFontName;
    property Hint: String read FHint write FHint;
    property Bounds: TGuiRect read FBounds write FBounds;
    property MinWidth: TGuiFloat read FMinWidth write FMinWidth;
    property MinHeight: TGuiFloat read FMinHeight write FMinHeight;
    property MaxWidth: TGuiFloat read FMaxWidth write FMaxWidth;
    property MaxHeight: TGuiFloat read FMaxHeight write FMaxHeight;
    property Visible: Boolean read GetVisible write SetVisible;
    property Enabled: Boolean read FEnabled write FEnabled;
    property CanFocus: Boolean read FCanFocus write FCanFocus;
    property TabStop: Boolean read FTabStop write FTabStop;
    property OverlayScrollBars: Boolean read FOverlayScrollBars write SetOverlayScrollBars;
    property ShowFocus: Boolean read FShowFocus write FShowFocus;
    property FocusVisible: Boolean read FFocusVisible write FFocusVisible;
    property Hovered: Boolean read FHovered write FHovered;
    property Pressed: Boolean read FPressed write FPressed;
    property Focused: Boolean read FFocused write FFocused;
    property ClipChildren: Boolean read FClipChildren write FClipChildren;
    property Align: TGuiAlign read FAlign write FAlign;
    property Anchors: TGuiAnchors read FAnchors write FAnchors;
    property Padding: TGuiBox read FPadding write FPadding;
    property Margin: TGuiBox read FMargin write FMargin;
    property BackgroundColor: TGuiColor read FBackgroundColor write FBackgroundColor;
    property BorderColor: TGuiColor read FBorderColor write FBorderColor;
    property TextColor: TGuiColor read FTextColor write FTextColor;
    property Style: TGuiStyle read FStyle write FStyle;
    property TextHorizontalAlign: TGuiHorizontalTextAlign read FTextHorizontalAlign write FTextHorizontalAlign;
    property TextVerticalAlign: TGuiVerticalTextAlign read FTextVerticalAlign write FTextVerticalAlign;
    property TextOffset: TGuiPoint read FTextOffset write FTextOffset;
    property BorderWidth: TGuiFloat read FBorderWidth write FBorderWidth;
    { Shaded edges instead of the border of the theme, in shades of the background.
      They are square, so use them with a corner radius of 0. }
    property Bevel: TGuiBevel read FBevel write FBevel;
    property BevelWidth: TGuiFloat read FBevelWidth write FBevelWidth;
    property Caption: String read FCaption write FCaption;
    property Tag: NativeInt read FTag write FTag;
    property Data: TObject read FData write FData;
    property AutoSize: Boolean read FAutoSize write FAutoSize;
    property Cursor: TGuiMouseCursor read FCursor write FCursor;
    constructor Create; virtual;
    destructor Destroy; override;
    procedure Add(AControl: TGuiControl); virtual;
    procedure Remove(AControl: TGuiControl); virtual;
    procedure Clear; virtual;
    procedure AttachContext(AContext: TGuiContextServices);
    procedure CaptureLayoutState;
    procedure ApplyOverlayScrollBars(AValue: Boolean);
    procedure InvalidateLayout; virtual;
    function LayoutDirty: Boolean; virtual;
    { Full-width header rows precede edge and client layout, independently of paint order. }
    function IsTopBar: Boolean; virtual;
    procedure Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize); virtual;
    procedure Arrange(const ABounds: TGuiRect); virtual;
    procedure Paint(ACanvas: TGuiCanvas); virtual;
    procedure PaintOverlay(ACanvas: TGuiCanvas); virtual;
    procedure DispatchEvent(var AEvent: TGuiEvent);
    property ValueLink: TGuiValueLink read FValueLink;
    procedure HandleEvent(var AEvent: TGuiEvent); virtual;
    function HitTest(const APoint: TGuiPoint): TGuiControl; virtual;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; virtual;
    procedure ClosePopups(AExcept: TGuiControl); virtual;
    function AbsoluteBounds: TGuiRect;
    function HintAt(const APoint: TGuiPoint): String; virtual;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; virtual;
    function HasContext(AContext: TGuiContextServices): Boolean;
    procedure BringToFront;
    procedure SendToBack;
    function IndexOfChild(AControl: TGuiControl): Integer;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); virtual;
    procedure DetachedFromContext; virtual;
    function WantsMenuKeys: Boolean; virtual;
    function DismissChildPopup(AFocused: TGuiControl): Boolean; virtual;
    function WantsTextInput: Boolean; virtual;
    function PopupOpen: Boolean; virtual;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; virtual;
    function HandleFocusNavigation(AReverse: Boolean): Boolean; virtual;
    procedure PrepareFocusNavigation(AReverse: Boolean); virtual;
    function ActivateWindow: Boolean; virtual;
    function OpenDefaultPopup(const APoint: TGuiPoint): Boolean; virtual;
    function ActiveChildPopup: TGuiPopupControl; virtual;
    function KeepCurrentFocusOnPointerDown: Boolean; virtual;
    function DefinesFocusScope: Boolean; virtual;
    procedure BeforePointerRelease(var AEvent: TGuiEvent); virtual;
    function WantsPointerBinding: Boolean; virtual;
    function WantsGamepadAxis(AAxis: Integer): Boolean; virtual;
    procedure BeforeFocusedActivation(var AEvent: TGuiEvent); virtual;
    procedure PerformClick;
    function SuppressReleaseClick: Boolean; virtual;
    property Parent: TGuiControl read FParent;
    property PopupMenu: TGuiPopupControl read FPopupMenu write FPopupMenu;
    property ChildCount: Integer read GetChildCount;
    property Children[AIndex: Integer]: TGuiControl read GetChildren;
    property OnClick: TGuiNotifyEvent read FOnClick write FOnClick;
    property OnPrepareDrag: TGuiPrepareDragEvent read FOnPrepareDrag write FOnPrepareDrag;
    property OnDragOver: TGuiDragOverEvent read FOnDragOver write FOnDragOver;
    property OnFileDrop: TGuiFileDropEvent read FOnFileDrop write FOnFileDrop;
    property OnFileOver: TGuiFileOverEvent read FOnFileOver write FOnFileOver;
    property OnDragDrop: TGuiDragDropEvent read FOnDragDrop write FOnDragDrop;
    property OnDragEnd: TGuiDragEndEvent read FOnDragEnd write FOnDragEnd;
    property OnMouseEnter: TGuiNotifyEvent read FOnMouseEnter write FOnMouseEnter;
    property OnMouseLeave: TGuiNotifyEvent read FOnMouseLeave write FOnMouseLeave;
    property OnMouseDown: TGuiMouseEvent read FOnMouseDown write FOnMouseDown;
    property OnMouseUp: TGuiMouseEvent read FOnMouseUp write FOnMouseUp;
    property OnMouseMove: TGuiMouseEvent read FOnMouseMove write FOnMouseMove;
  end;

  TGuiContainer = class(TGuiControl)
  end;

  TGuiPopupControl = class(TGuiControl)
  public
    procedure PopupAt(const APoint: TGuiPoint); virtual;
  end;

function GuiSelectableIndex(ATarget, ALast, ADirection: Integer; ASeparator: TGuiSeparatorTest): Integer;
function GuiScrollThumbLength(AViewportLength, AContentLength, ATrackLength, AMinLength: TGuiFloat): TGuiFloat;
function GuiScrollOffsetFromThumbDelta(ADelta, ATrackLength, AThumbLength, AMaxScroll: TGuiFloat): TGuiFloat;
function GuiScrollTrackRect(const ABounds: TGuiRect; AOrientation: TGuiOrientation;
  ASize: TGuiFloat; AStartInset: TGuiFloat = 4; AEndInset: TGuiFloat = 4): TGuiRect;
function GuiScrollLane(const ATrack: TGuiRect; AClassic: Boolean; AOrientation: TGuiOrientation = goVertical): TGuiRect;
function GuiScrollStep(const ATrack, AThumb: TGuiRect; const P: TGuiPoint; ALine, APage: TGuiFloat;
  AOrientation: TGuiOrientation = goVertical): TGuiFloat;
function GuiVerticalScrollThumbRect(const ATrack: TGuiRect;
  AViewport, AContent, AOffset: TGuiFloat): TGuiRect;
procedure GuiClampControlBounds(AControl: TGuiControl; var ABounds: TGuiRect);
procedure GuiDrawClassicEdge(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASunken: Boolean);
procedure GuiPaintFocusIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStyle: TGuiStyle);

implementation

uses PasSDL3.GUI.Classic, PasSDL3.GUI.Pixel;

constructor TGuiControlRef.Create(AControl: TGuiControl);
begin
  inherited Create;
  SetControl(AControl);
end;

destructor TGuiControlRef.Destroy;
begin
  SetControl(nil);
  inherited;
end;

procedure TGuiControlRef.SetControl(AValue: TGuiControl);
begin
  if FControl = AValue then Exit;
  if Assigned(FPrevious) then FPrevious.FNext:=FNext
  else if Assigned(FControl) then FControl.FReferences:=FNext;
  if Assigned(FNext) then FNext.FPrevious:=FPrevious;
  FNext:=nil;
  FPrevious:=nil;
  FControl:=AValue;
  if NOT Assigned(AValue) then Exit;
  FNext:=AValue.FReferences;
  if Assigned(FNext) then FNext.FPrevious:=Self;
  AValue.FReferences:=Self;
end;

constructor TGuiValueLink.Create(AControl: TGuiControl);
begin
  if NOT Assigned(AControl) OR Assigned(AControl.FValueLink) then
    raise EArgumentException.Create('A value link needs an unbound control');
  inherited Create;
  FTarget:=TGuiControlRef.Create(AControl);
  AControl.FValueLink:=Self;
end;

destructor TGuiValueLink.Destroy;
begin
  if Assigned(FTarget) AND Assigned(Control) then Control.FValueLink:=nil;
  FTarget.Free;
  inherited;
end;

function TGuiValueLink.GetControl: TGuiControl;
begin
  Result:=FTarget.Control;
end;

function TGuiValueLink.Reset: Boolean;
begin
  Result:=False;
end;

procedure TGuiValueLink.BeforeEvent(var AEvent: TGuiEvent);
begin
end;

procedure TGuiValueLink.AfterEvent(const AEvent: TGuiEvent);
begin
end;

procedure TGuiContextServices.ReleaseCapture(AControl: TGuiControl);
begin
end;

procedure TGuiValueLink.Detached;
begin
end;

procedure TGuiValueLink.ReleaseCapture;
begin
  if Assigned(Control) AND Assigned(Control.FContext) then Control.FContext.ReleaseCapture(Control);
end;

function TGuiControl.AcceptBoundValue: Boolean;
var
  Guard: TControlGuard;
begin
  if NOT Assigned(FValueLink) then Exit(True);
  BeginGuard(Guard);
  try
    Result:=FValueLink.Changed AND Guard.Alive;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiControl.DispatchEvent(var AEvent: TGuiEvent);
var
  Guard: TControlGuard;
  Link: TGuiValueLink;
begin
  Link:=FValueLink;
  if NOT Assigned(Link) then
  begin
    HandleEvent(AEvent);
    Exit;
  end;
  BeginGuard(Guard);
  try
    Link.BeforeEvent(AEvent);
    if NOT Guard.Alive OR AEvent.Handled then Exit;
    HandleEvent(AEvent);
    if Guard.Alive AND (FValueLink = Link) then Link.AfterEvent(AEvent);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function GuiScrollTrackRect(const ABounds: TGuiRect; AOrientation: TGuiOrientation;
  ASize, AStartInset, AEndInset: TGuiFloat): TGuiRect;
var Length, Thickness: TGuiFloat;
begin
  Result:=ABounds;
  Result.Width:=Max(0, Result.Width);
  Result.Height:=Max(0, Result.Height);
  if AOrientation = goVertical then
  begin
    Length:=Result.Height;
    Thickness:=Result.Width;
  end else
  begin
    Length:=Result.Width;
    Thickness:=Result.Height;
  end;
  AStartInset:=EnsureRange(AStartInset, 0, Length);
  AEndInset:=EnsureRange(AEndInset, 0, Length - AStartInset);
  ASize:=EnsureRange(ASize, 0, Thickness);
  if AOrientation = goVertical then
  begin
    Result.Left:=Result.Left + Result.Width - ASize;
    Result.Width:=ASize;
    Result.Top:=Result.Top + AStartInset;
    Result.Height:=Length - AStartInset - AEndInset;
  end else
  begin
    Result.Top:=Result.Top + Result.Height - ASize;
    Result.Height:=ASize;
    Result.Left:=Result.Left + AStartInset;
    Result.Width:=Length - AStartInset - AEndInset;
  end;
end;

function GuiScrollLane(const ATrack: TGuiRect; AClassic: Boolean; AOrientation: TGuiOrientation): TGuiRect;
var Size: TGuiFloat;
begin
  Result:=ATrack;
  if NOT AClassic then Exit;
  { Keep a draggable channel even on a short scrollbar. }
  if AOrientation = goVertical then
  begin
    Size:=Min(ATrack.Width, Floor((ATrack.Height - 12) / 2));
    if Size >= 9 then Result:=GuiInflateRect(ATrack, GuiBoxLTRB(0, Size, 0, Size));
  end else
  begin
    Size:=Min(ATrack.Height, Floor((ATrack.Width - 12) / 2));
    if Size >= 9 then Result:=GuiInflateRect(ATrack, GuiBoxLTRB(Size, 0, Size, 0));
  end;
end;

function ScrollEnd(const ALane: TGuiRect; const P: TGuiPoint; AOrientation: TGuiOrientation): Integer;
begin
  Result:=0;
  if AOrientation = goVertical then
  begin
    if P.Y < ALane.Top then Result:=-1
    else if P.Y >= ALane.Top + ALane.Height then Result:=1;
  end else
  begin
    if P.X < ALane.Left then Result:=-1
    else if P.X >= ALane.Left + ALane.Width then Result:=1;
  end;
end;

function GuiScrollStep(const ATrack, AThumb: TGuiRect; const P: TGuiPoint; ALine, APage: TGuiFloat;
  AOrientation: TGuiOrientation): TGuiFloat;
var Direction: Integer;
begin
  Direction:=ScrollEnd(GuiScrollLane(ATrack, True, AOrientation), P, AOrientation);
  if Direction <> 0 then Result:=Direction * ALine
  else Result:=ScrollEnd(AThumb, P, AOrientation) * APage;
end;

function GuiVerticalScrollThumbRect(const ATrack: TGuiRect;
  AViewport, AContent, AOffset: TGuiFloat): TGuiRect;
var Travel: TGuiFloat;
begin
  Result:=GuiRect(ATrack.Left, ATrack.Top, Max(0, ATrack.Width), 0);
  if AContent <= AViewport then Exit;
  Result.Height:=GuiScrollThumbLength(AViewport, AContent, ATrack.Height, 24);
  Travel:=Max(0, ATrack.Height - Result.Height);
  Result.Top:=Result.Top + Travel * EnsureRange(AOffset / (AContent - AViewport), 0, 1);
end;

function TGuiControl.VerticalScrollTrack(const R: TGuiRect; AInset: TGuiFloat): TGuiRect;
begin
  if Style.ClassicEdges then
    Result:=GuiScrollTrackRect(GuiInflateRect(R, GuiBox(AInset)), goVertical, Max(8, Style.ScrollBarSize), 0, 0)
  else Result:=GuiScrollTrackRect(R, goVertical, Max(8, Style.ScrollBarSize));
end;

function TGuiControl.ScrollContentRect(AScrolls, AReserveText: Boolean): TGuiRect;
var Track: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, Padding);
  if AScrolls AND (AReserveText OR NOT OverlayScrollBars) then
  begin
    Track:=VerticalScrollTrack(AbsoluteBounds);
    if Style.ClassicEdges then Result.Width:=Max(0, Min(Result.Width, Track.Left - Result.Left))
    else Result.Width:=Max(0, Min(Result.Width, Track.Left - 4 - Result.Left));
  end;
end;

function GuiScrollThumbLength(AViewportLength, AContentLength, ATrackLength, AMinLength: TGuiFloat): TGuiFloat;
begin
  Result:=0;

  if (AViewportLength <= 0) OR (AContentLength <= 0) OR (ATrackLength <= 0) then
    Exit;

  Result:=(AViewportLength / AContentLength) * ATrackLength;

  if Result < AMinLength then
    Result:=AMinLength;

  if Result > ATrackLength then
    Result:=ATrackLength;
end;

function GuiScrollOffsetFromThumbDelta(ADelta, ATrackLength, AThumbLength, AMaxScroll: TGuiFloat): TGuiFloat;
var
  MovableLength: TGuiFloat;
begin
  Result:=0;

  if AMaxScroll <= 0 then
    Exit;

  MovableLength:=ATrackLength - AThumbLength;

  if MovableLength > 0 then
    Result:=(ADelta / MovableLength) * AMaxScroll;
end;

procedure GuiClampControlBounds(AControl: TGuiControl; var ABounds: TGuiRect);
begin
  if NOT Assigned(AControl) then
    Exit;

  if ABounds.Width < AControl.MinWidth then
    ABounds.Width:=AControl.MinWidth;

  if ABounds.Height < AControl.MinHeight then
    ABounds.Height:=AControl.MinHeight;

  if (AControl.MaxWidth > 0) AND (ABounds.Width > AControl.MaxWidth) then
    ABounds.Width:=AControl.MaxWidth;

  if (AControl.MaxHeight > 0) AND (ABounds.Height > AControl.MaxHeight) then
    ABounds.Height:=AControl.MaxHeight;
end;

procedure GuiDrawClassicEdge(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASunken: Boolean);
begin
  PasSDL3.GUI.Classic.GuiDrawClassicEdge(ACanvas, ARect, ASunken);
end;

procedure GuiPaintFocusIndicator(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStyle: TGuiStyle);
var
  Rect: TGuiRect;
  Halo: TGuiColor;
begin
  if AStyle.FocusWidth <= 0 then Exit;
  if AStyle.PixelEdges then
  begin
    GuiPixelFocus(ACanvas, ARect, AStyle.FocusedBorderColor);
    Exit;
  end;
  Rect:=GuiInflateRect(ARect, GuiBox(2));
  if AStyle.ClassicEdges then
  begin
    GuiClassicFocus(ACanvas, GuiInflateRect(ARect, GuiBox(4)), AStyle.TextColor);
    Exit;
  end;
  Halo:=AStyle.FocusedBorderColor;
  Halo.A:=Round(Halo.A * EnsureRange(AStyle.FocusHaloStrength, 0.0, 1.0));
  if Halo.A > 0 then
    ACanvas.DrawRoundedBorder(GuiInflateRect(ARect, GuiBox(1)), Max(0, AStyle.CornerRadius - 1),
      AStyle.FocusWidth + 2, Halo);
  ACanvas.DrawRoundedBorder(Rect, Max(0, AStyle.CornerRadius - 2), AStyle.FocusWidth, AStyle.FocusedBorderColor);
end;

function TGuiControl.FullWidthRowRect(const ARect: TGuiRect; AScrolls: Boolean): TGuiRect;
begin
  if Style.ClassicEdges then Result:=GuiRect(AbsoluteBounds.Left + 2, ARect.Top, Max(0, AbsoluteBounds.Width - 4), ARect.Height)
  else Result:=GuiRect(AbsoluteBounds.Left + 1, ARect.Top, Max(0, AbsoluteBounds.Width - 2), ARect.Height);
  if AScrolls AND NOT OverlayScrollBars then
    Result.Width:=Max(0, Min(Result.Width, VerticalScrollTrack(AbsoluteBounds).Left - Result.Left));
end;

procedure TGuiControl.PaintButtonFace(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStates: TGuiControlVisualStates);
var
  Face: TGuiDrawable;
  Inset: TGuiFloat;
  Line: TGuiColor;
begin
  Face:=GuiResolveBackgroundDrawable(Style, AStates);
  if Style.PixelEdges AND (Face.Kind = gdkBrush) AND (Face.Brush.Kind = gbkColor) AND
    (FBevel = gbvNone) AND (BorderWidth <> 0) AND (Style.BorderWidth > 0) then
  begin
    GuiPixelFace(ACanvas, ARect, Face.Brush.Color, GuiResolveBorderColor(Style, AStates),
      (gcvsPressed IN AStates) OR (gcvsChecked IN AStates));
    Exit;
  end;
  if Style.ClassicEdges AND (gcvsChecked IN AStates) AND NOT (gcvsPressed IN AStates) then
    ACanvas.FillDither(ARect, Style.ScrollTrackColor, Style.ScrollThumbColor)
  else ACanvas.DrawSurface(Face, ARect, Style.CornerRadius);
  if Style.ClassicEdges AND ((gcvsPressed IN AStates) OR (gcvsChecked IN AStates)) AND
    (BorderWidth <> 0) AND (Style.BorderWidth > 0) AND (GuiResolveBorderColor(Style, AStates).A > 0) then
    GuiDrawClassicEdge(ACanvas, ARect, True)
  else DrawControlBorder(ACanvas, ARect, GuiResolveBorderColor(Style, AStates));
  { Keep the light inside the silhouette. Texture and nine-slice skins
    provide their own edges, as do flat or transparent buttons. }
  if (Face.Kind <> gdkLinearGradient) OR (gcvsDisabled IN AStates) OR (ARect.Height < 8) then Exit;
  Line:=Style.SurfaceHighlight;
  if Line.A = 0 then Exit;
  if gcvsPressed IN AStates then Line:=GuiColor(0, 0, 0, Line.A);
  Inset:=Max(2, Min(Style.CornerRadius, ARect.Height / 2));
  if ARect.Width > 2 * Inset then
    ACanvas.FillRect(GuiRect(ARect.Left + Inset, ARect.Top + 1, ARect.Width - 2 * Inset, 1), Line);
end;

procedure TGuiControl.PaintField(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AStates: TGuiControlVisualStates);
var
  Edge: TGuiColor;
  Inset, H: TGuiFloat;
  Face: TGuiDrawable;
begin
  Face:=GuiResolveBackgroundDrawable(Style, AStates);
  Edge:=GuiResolveBorderColor(Style, AStates);
  if (gcvsFocused IN AStates) AND NOT (gcvsDisabled IN AStates) AND NOT FocusVisible AND ShowFocus AND
    (Style.FocusWidth > 0) AND (Edge.A > 0) AND (NOT Assigned(Context) OR Context.FocusIndicatorsEnabled) then
    Edge:=GuiMixColor(Edge, Style.FocusedBorderColor, 0.72);
  if Style.PixelEdges AND (Face.Kind = gdkBrush) AND (Face.Brush.Kind = gbkColor) AND
    (FBevel = gbvNone) AND (BorderWidth <> 0) AND (Style.BorderWidth > 0) then
  begin
    GuiPixelFace(ACanvas, ARect, Face.Brush.Color, Edge, True);
    Exit;
  end;
  ACanvas.DrawSurface(Face, ARect, Style.CornerRadius);
  DrawControlBorder(ACanvas, ARect, Edge);
  if (Style.InputUnderline.A = 0) OR (gcvsDisabled IN AStates) OR (Edge.A = 0) OR (Style.BorderWidth <= 0) then Exit;
  Edge:=Style.InputUnderline;
  H:=1;
  if (gcvsFocused IN AStates) AND ShowFocus AND (Style.FocusWidth > 0) AND (NOT Assigned(Context) OR Context.FocusIndicatorsEnabled) then
  begin
    Edge:=Style.FocusedBorderColor;
    H:=2;
  end;
  Inset:=Max(0, Style.CornerRadius - 2);
  if (ARect.Width > 2 * Inset) AND (ARect.Height >= H) then
    ACanvas.FillRoundedRect(GuiRect(ARect.Left + Inset, ARect.Top + ARect.Height - H, ARect.Width - 2 * Inset, H), H / 2, Edge);
end;

procedure TGuiControl.PaintPopupShadow(ACanvas: TGuiCanvas; const ARect: TGuiRect);
var
  I: Integer;
  C: TGuiColor;
  R: TGuiRect;
begin
  C:=Style.PopupShadow;
  if (C.A = 0) OR (ARect.Width <= 0) OR (ARect.Height <= 0) then Exit;
  { Concentric strokes fall off across eight units without a render target. }
  R:=ARect;
  R.Top:=R.Top + 2;
  R.Height:=Max(0, R.Height - 2);
  for I:=8 downto 1 do
  begin
    C.A:=Round(Style.PopupShadow.A * Sqr((9 - I) / 8));
    ACanvas.DrawRoundedBorder(GuiInflateRect(R, GuiBox(-I)), Style.CornerRadius + I, 1, C);
  end;
end;

function GuiSelectableIndex(ATarget, ALast, ADirection: Integer; ASeparator: TGuiSeparatorTest): Integer;
var I: Integer;
begin
  Result:=-1;
  if ALast < 0 then Exit;
  if ADirection < 0 then ADirection:=-1 else ADirection:=1;
  ATarget:=EnsureRange(ATarget, 0, ALast);
  I:=ATarget;
  while (I >= 0) AND (I <= ALast) do
  begin
    if NOT ASeparator(I) then Exit(I);
    Inc(I, ADirection);
  end;
  { At the end of a page, fall back to the last available item. }
  I:=ATarget - ADirection;
  while (I >= 0) AND (I <= ALast) do
  begin
    if NOT ASeparator(I) then Exit(I);
    Dec(I, ADirection);
  end;
end;

procedure TGuiControl.PaintItemSeparator(ACanvas: TGuiCanvas; const ARect: TGuiRect);
var R: TGuiRect;
begin
  R:=GuiRect(ARect.Left + 10, Floor(ARect.Top + ARect.Height / 2), Max(0, ARect.Width - 20), 1);
  ACanvas.FillRect(R, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.22));
  if Style.ClassicEdges then
  begin
    R.Top:=R.Top + 1;
    ACanvas.FillRect(R, GuiColor(255, 255, 255));
  end;
end;

procedure TGuiControl.PaintItemBackground(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASelected: Boolean);
var Rect: TGuiRect;
begin
  Rect:=GuiInflateRect(ARect, GuiBoxLTRB(1, 1, 1, 1));
  if ASelected then
  begin
    ACanvas.DrawSurface(Style.Selection, Rect, Min(4, Style.CornerRadius));
    if (Style.SelectionIndicatorWidth > 0) AND ((Style.Selection.Kind = gdkLinearGradient) OR
      ((Style.Selection.Kind = gdkBrush) AND (Style.Selection.Brush.Kind = gbkColor))) then
      ACanvas.FillRoundedRect(GuiRect(Rect.Left + 2, Rect.Top + 5,
        Min(Style.SelectionIndicatorWidth, Max(0, Rect.Width - 4)), Max(0, Rect.Height - 10)),
        1, GuiResolveBorderColor(Style, [gcvsChecked]));
  end
  else if Enabled AND Assigned(FContext) AND (FContext.HoveredControl = Self) AND
    GuiRectContains(ARect, FContext.MousePosition) then
    ACanvas.DrawSurface(Style.HoverBackground, Rect, Min(4, Style.CornerRadius));
end;

procedure TGuiControl.PaintScrollBar(ACanvas: TGuiCanvas; const ATrack, AThumb: TGuiRect;
  AOrientation: TGuiOrientation; ADragging: Boolean; AOverlay: Boolean);
var
  Thumb, Rail: TGuiRect;
  Color, TrackColor: TGuiColor;
  Hot: Boolean;
  Thickness, Radius: TGuiFloat;
  PressedEnd: Integer;
begin
  if (ATrack.Width <= 0) OR (ATrack.Height <= 0) then Exit;
  if Style.ClassicEdges then
  begin
    Rail:=GuiScrollLane(ATrack, True, AOrientation);
    PressedEnd:=0;
    if Enabled AND Assigned(FContext) AND (FContext.PressedControl = Self) AND
      GuiRectContains(ATrack, FContext.PressPosition) AND GuiRectContains(ATrack, FContext.MousePosition) then
    begin
      PressedEnd:=ScrollEnd(Rail, FContext.PressPosition, AOrientation);
      if PressedEnd <> ScrollEnd(Rail, FContext.MousePosition, AOrientation) then PressedEnd:=0;
    end;
    GuiClassicScrollBar(ACanvas, ATrack, Rail, AThumb, AOrientation, Style, Enabled, PressedEnd);
    Exit;
  end;
  Hot:=Enabled AND Assigned(FContext) AND (FContext.HoveredControl = Self) AND
    GuiRectContains(ATrack, FContext.MousePosition);
  Thickness:=6;
  Color:=Style.ScrollThumbColor;
  if Hot then
  begin
    Thickness:=8;
    Color:=Style.ScrollHoverColor;
  end;
  if ADragging then
  begin
    Thickness:=8;
    Color:=Style.ScrollPressedColor;
  end;
  if NOT Enabled then Color:=GuiMixColor(Color, Style.ScrollTrackColor, 0.6);
  if Style.ScrollThumbSize > 0 then Thickness:=Style.ScrollThumbSize;
  Thumb:=AThumb;
  Rail:=ATrack;
  if AOrientation = goVertical then
  begin
    Thickness:=Min(Thickness, Max(0, ATrack.Width - 4));
    Thumb.Width:=Thickness;
    Thumb.Left:=ATrack.Left + (ATrack.Width - Thickness) / 2;
    Rail.Width:=Max(0, ATrack.Width - 4);
    Rail.Left:=ATrack.Left + 2;
  end else
  begin
    Thickness:=Min(Thickness, Max(0, ATrack.Height - 4));
    Thumb.Height:=Thickness;
    Thumb.Top:=ATrack.Top + (ATrack.Height - Thickness) / 2;
    Rail.Height:=Max(0, ATrack.Height - 4);
    Rail.Top:=ATrack.Top + 2;
  end;
  Radius:=Style.CornerRadius;
  if Radius > 0 then Radius:=Max(ATrack.Width, ATrack.Height);
  if Style.ScrollThumbRadius >= 0 then Radius:=Style.ScrollThumbRadius;
  TrackColor:=Style.ScrollTrackColor;
  if AOverlay then
  begin
    TrackColor.A:=112;
    ACanvas.FillRect(ATrack, TrackColor);
    TrackColor.A:=48;
  end;
  if (Style.Track.Kind = gdkBrush) AND (Style.Track.Brush.Kind = gbkColor) then
    ACanvas.FillRoundedRect(Rail, Radius, TrackColor)
  else ACanvas.DrawSurface(Style.Track, ATrack, Style.CornerRadius);
  if (Style.Thumb.Kind = gdkBrush) AND (Style.Thumb.Brush.Kind = gbkColor) then
  begin
    if Style.PixelEdges then
    begin
      GuiPixelFace(ACanvas, Thumb, Color, Style.BorderColor, False);
      Exit;
    end;
    ACanvas.FillRoundedRect(Thumb, Radius, Color);
    if Style.ScrollThumbBorderColor.A > 0 then
      ACanvas.DrawRoundedBorder(Thumb, Radius, 1, Style.ScrollThumbBorderColor);
    if Style.ScrollThumbHighlightColor.A > 0 then
      ACanvas.DrawRoundedBorder(GuiInflateRect(Thumb, GuiBox(1)), Max(0, Radius - 1), 0.5, Style.ScrollThumbHighlightColor);
  end
  else ACanvas.DrawSurface(Style.Thumb, AThumb, Style.CornerRadius);
end;

function TGuiControl.HintAt(const APoint: TGuiPoint): String;
begin
  Result:=Hint;
end;

function TGuiControl.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=gmcArrow;
  if NOT Enabled then
    Exit;
  if Cursor <> gmcAuto then
    Result:=Cursor;
end;

function TGuiContextServices.FocusIndicatorsEnabled: Boolean;
begin
  Result:=True;
end;

function TGuiContextServices.FocusNext: Boolean;
begin
  Result:=False;
end;

constructor TGuiControl.Create;
begin
  inherited Create;
  FChildren:=TList.Create;
  FLastArrangeWidth:=0;
  FLastArrangeHeight:=0;
  FHasLastArrangeSize:=False;
  FLayoutDirty:=True;
  Bounds:=GuiRect(0, 0, 0, 0);
  Visible:=True;
  Enabled:=True;
  ShowFocus:=True;
  FocusVisible:=False;
  ClipChildren:=False;
  Anchors:=[ganLeft, ganTop];
  Padding:=GuiBox(0);
  Margin:=GuiBox(0);
  BackgroundColor:=GuiColor(0, 0, 0, 0);
  BorderColor:=GuiColor(0, 0, 0, 0);
  TextColor:=GuiColor(232, 236, 242);
  Style:=GuiButtonStyle;
  TextHorizontalAlign:=ghtaLeft;
  TextVerticalAlign:=gvtaCenter;
  TextOffset:=GuiPoint(0, 0);
  BorderWidth:=-1;
  FBevelWidth:=1;
end;

destructor TGuiControl.Destroy;
var Guard: PControlGuard;
begin
  if Assigned(FValueLink) then FValueLink.Detached;
  FValueLink:=nil;
  while Assigned(FReferences) do FReferences.Control:=nil;
  Guard:=FControlGuard;
  while Guard <> nil do
  begin
    Guard^.FAlive:=False;
    Guard:=Guard^.FPrevious;
  end;
  if Assigned(FParent) then
    FParent.Remove(Self)
  else
    AttachContext(nil);
  Clear;
  FChildren.Free;
  FOverrides.Free;
  inherited Destroy;
end;

procedure TGuiControl.SetOverrides(AValue: TGuiControlOverrides);
begin
  if AValue = FOverrides then
    Exit;
  FOverrides.Free;
  FOverrides:=AValue;
end;

function TGuiControl.GetChildCount: Integer;
begin
  Result:=FChildren.Count;
end;

function TGuiControl.GetChildren(AIndex: Integer): TGuiControl;
begin
  Result:=TGuiControl(FChildren[AIndex]);
end;

function TGuiControl.GetVisible: Boolean;
begin
  Result:=FVisible;
end;

procedure TGuiControl.SetVisible(AValue: Boolean);
begin
  if AValue = FVisible then Exit;
  FVisible:=AValue;
  InvalidateLayout;
end;

procedure TGuiControl.SetParent(AParent: TGuiControl);
begin
  FParent:=AParent;
end;

procedure TGuiControl.AttachContext(AContext: TGuiContextServices);
var
  I: Integer;
begin
  if FContext = AContext then
    Exit;

  if Assigned(FContext) then
  begin
    if Assigned(FValueLink) then FValueLink.Detached;
    FContext.DetachControl(Self);
  end;
  FContext:=AContext;
  for I:=0 to ChildCount - 1 do
    Children[I].AttachContext(AContext);
end;

function TGuiControl.GetChildPaintOffset: TGuiPoint;
begin
  Result:=GuiPoint(0, 0);
end;

procedure TGuiControl.ClosePopup;
begin
end;

procedure TGuiControl.Add(AControl: TGuiControl);
var
  Ancestor: TGuiControl;
begin
  if NOT Assigned(AControl) then
    Exit;

  Ancestor:=Self;
  while Assigned(Ancestor) do
  begin
    if Ancestor = AControl then
      raise EArgumentException.Create('A control cannot contain itself or an ancestor');
    Ancestor:=Ancestor.Parent;
  end;

  if Assigned(AControl.Parent) then
    AControl.Parent.Remove(AControl);

  AControl.SetParent(Self);
  AControl.AttachContext(FContext);
  FChildren.Add(AControl);
  InvalidateLayout;
end;

procedure TGuiControl.Remove(AControl: TGuiControl);
var
  Index: Integer;
begin
  if NOT Assigned(AControl) then
    Exit;

  Index:=FChildren.IndexOf(AControl);
  if Index >= 0 then
  begin
    FChildren.Delete(Index);
    AControl.AttachContext(nil);
    AControl.SetParent(nil);
    InvalidateLayout;
  end;
end;

procedure TGuiControl.Clear;
begin
  if NOT Assigned(FChildren) then
    Exit;
  while FChildren.Count > 0 do
    TGuiControl(FChildren[FChildren.Count - 1]).Free;
  InvalidateLayout;
end;

procedure TGuiControl.ApplyOverlayScrollBars(AValue: Boolean);
var I: Integer;
begin
  OverlayScrollBars:=AValue;
  for I:=0 to ChildCount - 1 do Children[I].ApplyOverlayScrollBars(AValue);
end;

procedure TGuiControl.SetOverlayScrollBars(AValue: Boolean);
begin
  if FOverlayScrollBars = AValue then Exit;
  FOverlayScrollBars:=AValue;
  InvalidateLayout;
end;

procedure TGuiControl.InvalidateLayout;
begin
  if FLayoutDirty then
    Exit;

  FLayoutDirty:=True;

  if Assigned(FParent) then
    FParent.InvalidateLayout;
end;

function TGuiControl.LayoutDirty: Boolean;
var
  I: Integer;
  State: TGuiLayoutState;
begin
  if FLayoutDirty then Exit(True);
  State:=CurrentLayoutState;
  Result:=NOT CompareMem(@State, @FLayoutState, SizeOf(State));

  { Visibility changes are checked above. Hidden descendants can wait until reveal. }
  if Result OR NOT State.Visible then
    Exit;

  for I:=0 to ChildCount - 1 do
  begin
    Result:=Children[I].LayoutDirty;
    if Result then
      Exit;
  end;
end;

function TGuiControl.CurrentLayoutState: TGuiLayoutState;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Bounds:=Bounds;
  Result.Padding:=Padding;
  Result.Margin:=Margin;
  Result.MinWidth:=MinWidth;
  Result.MinHeight:=MinHeight;
  Result.MaxWidth:=MaxWidth;
  Result.MaxHeight:=MaxHeight;
  Result.Align:=Align;
  Result.Anchors:=Anchors;
  Result.Visible:=Visible;
  Result.AutoSize:=AutoSize;
end;

procedure TGuiControl.CaptureLayoutState;
var
  I: Integer;
begin
  FLayoutState:=CurrentLayoutState;
  FLayoutDirty:=False;
  for I:=0 to ChildCount - 1 do
    Children[I].CaptureLayoutState;
end;

procedure TGuiControl.Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize);
var
  DesiredBounds: TGuiRect;
begin
  DesiredBounds:=GuiRect(0, 0, Bounds.Width, Bounds.Height);
  GuiClampControlBounds(Self, DesiredBounds);
  ADesiredSize:=GuiSize(DesiredBounds.Width, DesiredBounds.Height);
end;

function TGuiControl.IsTopBar: Boolean;
begin
  Result:=False;
end;

procedure TGuiControl.Arrange(const ABounds: TGuiRect);
begin
  ArrangeInViewport(ABounds, GuiSize(ABounds.Width, ABounds.Height));
end;

procedure TGuiControl.ArrangeInViewport(const ABounds: TGuiRect; const AClientSize: TGuiSize);
var
  I, First: Integer;
  Child: TGuiControl;
  ClientRect: TGuiRect;
  DeltaWidth: TGuiFloat;
  DeltaHeight: TGuiFloat;
  procedure EnsureNonNegativeRect(var ARect: TGuiRect);
  begin
    if ARect.Width < 0 then
      ARect.Width:=0;

    if ARect.Height < 0 then
      ARect.Height:=0;
  end;

  procedure ArrangeChild(Child: TGuiControl);
  var
    ChildBounds: TGuiRect;
    DesiredSize: TGuiSize;
  begin
    ChildBounds:=Child.Bounds;
    if Child.AutoSize AND (Child.Align IN [gaNone, gaTop, gaBottom]) then
    begin
      Child.Measure(GuiSize(ClientRect.Width, ClientRect.Height), DesiredSize);
      ChildBounds.Height:=DesiredSize.Height;
    end;

    case Child.Align of
      gaTop:
      begin
        ChildBounds.Left:=ClientRect.Left + Child.Margin.Left;
        ChildBounds.Top:=ClientRect.Top + Child.Margin.Top;
        ChildBounds.Width:=ClientRect.Width - Child.Margin.Left - Child.Margin.Right;
        EnsureNonNegativeRect(ChildBounds);
        GuiClampControlBounds(Child, ChildBounds);
        ClientRect.Top:=ClientRect.Top + ChildBounds.Height + Child.Margin.Top + Child.Margin.Bottom;
        ClientRect.Height:=ClientRect.Height - ChildBounds.Height - Child.Margin.Top - Child.Margin.Bottom;
      end;

      gaBottom:
      begin
        ChildBounds.Left:=ClientRect.Left + Child.Margin.Left;
        ChildBounds.Width:=ClientRect.Width - Child.Margin.Left - Child.Margin.Right;
        EnsureNonNegativeRect(ChildBounds);
        GuiClampControlBounds(Child, ChildBounds);
        ChildBounds.Top:=ClientRect.Top + ClientRect.Height - ChildBounds.Height - Child.Margin.Bottom;
        ClientRect.Height:=ClientRect.Height - ChildBounds.Height - Child.Margin.Top - Child.Margin.Bottom;
      end;

      gaLeft:
      begin
        ChildBounds.Left:=ClientRect.Left + Child.Margin.Left;
        ChildBounds.Top:=ClientRect.Top + Child.Margin.Top;
        ChildBounds.Height:=ClientRect.Height - Child.Margin.Top - Child.Margin.Bottom;
        EnsureNonNegativeRect(ChildBounds);
        GuiClampControlBounds(Child, ChildBounds);
        ClientRect.Left:=ClientRect.Left + ChildBounds.Width + Child.Margin.Left + Child.Margin.Right;
        ClientRect.Width:=ClientRect.Width - ChildBounds.Width - Child.Margin.Left - Child.Margin.Right;
      end;

      gaRight:
      begin
        ChildBounds.Top:=ClientRect.Top + Child.Margin.Top;
        ChildBounds.Height:=ClientRect.Height - Child.Margin.Top - Child.Margin.Bottom;
        EnsureNonNegativeRect(ChildBounds);
        GuiClampControlBounds(Child, ChildBounds);
        ChildBounds.Left:=ClientRect.Left + ClientRect.Width - ChildBounds.Width - Child.Margin.Right;
        ClientRect.Width:=ClientRect.Width - ChildBounds.Width - Child.Margin.Left - Child.Margin.Right;
      end;

      gaClient:
      begin
        ChildBounds:=GuiInflateRect(ClientRect, Child.Margin);
        GuiClampControlBounds(Child, ChildBounds);
      end;

      else
      begin
        if (ganLeft IN Child.Anchors) AND (ganRight IN Child.Anchors) then
          ChildBounds.Width:=ChildBounds.Width + DeltaWidth
        else
        if (NOT (ganLeft IN Child.Anchors)) AND (ganRight IN Child.Anchors) then
          ChildBounds.Left:=ChildBounds.Left + DeltaWidth;

        if (ganTop IN Child.Anchors) AND (ganBottom IN Child.Anchors) then
          ChildBounds.Height:=ChildBounds.Height + DeltaHeight
        else
        if (NOT (ganTop IN Child.Anchors)) AND (ganBottom IN Child.Anchors) then
          ChildBounds.Top:=ChildBounds.Top + DeltaHeight;

        EnsureNonNegativeRect(ChildBounds);
        GuiClampControlBounds(Child, ChildBounds);
      end;
    end;

    if ClientRect.Width < 0 then
      ClientRect.Width:=0;

    if ClientRect.Height < 0 then
      ClientRect.Height:=0;

    Child.Arrange(ChildBounds);
  end;

begin
  DeltaWidth:=0;
  DeltaHeight:=0;
  if FHasLastArrangeSize then
  begin
    DeltaWidth:=ABounds.Width - FLastArrangeWidth;
    DeltaHeight:=ABounds.Height - FLastArrangeHeight;
  end;

  Bounds:=ABounds;
  FLastArrangeWidth:=Bounds.Width;
  FLastArrangeHeight:=Bounds.Height;
  FHasLastArrangeSize:=True;
  ClientRect:=GuiInflateRect(GuiRect(0, 0, AClientSize.Width, AClientSize.Height), Padding);

  { Keep the sibling list intact for drawing, focus traversal and saved layouts.
    Only a side dock or client can consume space needed by a later toolbar. }
  I:=0;
  while I < FChildren.Count do
  begin
    Child:=TGuiControl(FChildren[I]);
    if Child.Visible AND (Child.Align IN [gaLeft, gaRight, gaClient]) then
      Break;
    if Child.Visible then
      ArrangeChild(Child);
    Inc(I);
  end;
  First:=I;
  for I:=First to FChildren.Count - 1 do
  begin
    Child:=TGuiControl(FChildren[I]);
    if Child.Visible AND (Child.Align = gaTop) AND Child.IsTopBar then
      ArrangeChild(Child);
  end;
  for I:=First to FChildren.Count - 1 do
  begin
    Child:=TGuiControl(FChildren[I]);
    if Child.Visible AND NOT ((Child.Align = gaTop) AND Child.IsTopBar) then
      ArrangeChild(Child);
  end;

  FLayoutDirty:=False;
end;

procedure TGuiControl.PaintSelf(ACanvas: TGuiCanvas);
begin
  if Style.PixelEdges AND (BorderColor.A > 0) AND (FBevel = gbvNone) AND (BorderWidth <> 0) AND (Style.BorderWidth > 0) then
  begin
    GuiPixelFace(ACanvas, AbsoluteBounds, BackgroundColor, BorderColor, Style.Sunken);
    Exit;
  end;
  ACanvas.DrawSurface(GuiColorDrawable(BackgroundColor), AbsoluteBounds, Style.CornerRadius);

  if (BorderColor.A > 0) OR (FBevel <> gbvNone) then
    DrawControlBorder(ACanvas, AbsoluteBounds, BorderColor);
end;

procedure TGuiControl.BeginGuard(var AGuard: TControlGuard);
begin
  AGuard.FPrevious:=FControlGuard;
  AGuard.FAlive:=True;
  FControlGuard:=@AGuard;
end;

procedure TGuiControl.EndGuard(var AGuard: TControlGuard);
begin
  FControlGuard:=AGuard.FPrevious;
end;

procedure TGuiControl.PaintFace(ACanvas: TGuiCanvas);
var
  Guard: TControlGuard;
  Stats: TGuiFrameStats;
  Started: UInt64;
  Primitives, Batches: Integer;
begin
  Stats:=ACanvas.FrameStats;
  if NOT Assigned(Stats) OR NOT Assigned(Stats.OnPaintSample) then
  begin
    PaintSelf(ACanvas);
    Exit;
  end;
  BeginGuard(Guard);
  try
    Started:=Stats.Start;
    Primitives:=Stats.Primitives;
    Batches:=Stats.Batches;
    PaintSelf(ACanvas);
    if Guard.Alive AND Assigned(Stats.OnPaintSample) then
      Stats.OnPaintSample(Self, Stats.Start - Started, Stats.Primitives - Primitives, Stats.Batches - Batches);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiControl.Paint(ACanvas: TGuiCanvas);
var
  I: Integer;
  PreviousFont: String;
  PreviousScale: Integer;
  Guard: TControlGuard;
  Child: TGuiControl;
  Clipped: Boolean;
begin
  if NOT Visible then
    Exit;
  BeginGuard(Guard);
  PreviousFont:=ACanvas.FontName;
  PreviousScale:=ACanvas.PixelFontScale;
  try
    ACanvas.FontName:=FontName;
    if Style.PixelFontScale > 0 then ACanvas.PixelFontScale:=Style.PixelFontScale;
    try
      PaintFace(ACanvas);
    finally
      ACanvas.PixelFontScale:=PreviousScale;
      ACanvas.FontName:=PreviousFont;
    end;
    if NOT Guard.FAlive then Exit;
    Clipped:=ClipChildren;
    if Clipped then ACanvas.PushClipRect(AbsoluteBounds);
    try
      I:=0;
      while I < FChildren.Count do
      begin
        Child:=TGuiControl(FChildren[I]);
        Child.Paint(ACanvas);
        if NOT Guard.FAlive then Exit;
        // A custom painter may remove itself or its parent.
        if (I < FChildren.Count) AND (FChildren[I] = Child) then Inc(I);
      end;
    finally
      if Clipped then ACanvas.PopClipRect;
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiControl.PaintOverlay(ACanvas: TGuiCanvas);
var
  I: Integer;
begin
  if NOT Visible then
    Exit;

  for I:=0 to FChildren.Count - 1 do
    TGuiControl(FChildren[I]).PaintOverlay(ACanvas);
end;

procedure TGuiControl.DoClick;
begin
  if Assigned(FOnClick) then
    FOnClick(Self);
end;

procedure TGuiControl.DoMouseEnter;
begin
  if Assigned(FOnMouseEnter) then
    FOnMouseEnter(Self);
end;

procedure TGuiControl.DoMouseLeave;
begin
  if Assigned(FOnMouseLeave) then
    FOnMouseLeave(Self);
end;

procedure TGuiControl.DoMouseDown(const AEvent: TGuiEvent);
begin
  if Assigned(FOnMouseDown) then
    FOnMouseDown(Self, AEvent);
end;

procedure TGuiControl.DoMouseUp(const AEvent: TGuiEvent);
begin
  if Assigned(FOnMouseUp) then
    FOnMouseUp(Self, AEvent);
end;

procedure TGuiControl.DoMouseMove(const AEvent: TGuiEvent);
begin
  if Assigned(FOnMouseMove) then
    FOnMouseMove(Self, AEvent);
end;

procedure TGuiControl.DrawControlChevron(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor; Up: Boolean);
var I, X, Y, H: Integer;
begin
  if NOT Style.PixelEdges then
  begin
    ACanvas.DrawChevron(R, Ink, Up);
    Exit;
  end;
  H:=Round(Min(R.Height, R.Width / 2));
  X:=Round(R.Left + R.Width / 2);
  Y:=Round(R.Top + (R.Height - H) / 2);
  for I:=1 to H do
    if Up then ACanvas.FillRect(GuiRect(X - I, Y + I - 1, I * 2, 1), Ink)
    else ACanvas.FillRect(GuiRect(X - I, Y + H - I, I * 2, 1), Ink);
end;

procedure TGuiControl.DrawControlText(ACanvas: TGuiCanvas; const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
var
  Rect: TGuiRect;
  PreviousFont: String;
begin
  Rect:=ARect;
  Rect.Left:=Rect.Left + Style.TextOffset.X + TextOffset.X;
  Rect.Top:=Rect.Top + Style.TextOffset.Y + TextOffset.Y;
  PreviousFont:=ACanvas.FontName;
  ACanvas.FontName:=FontName;
  try
    ACanvas.DrawText(AText, Rect, AColor, AHorizontalAlign, AVerticalAlign);
  finally
    ACanvas.FontName:=PreviousFont;
  end;
end;

procedure TGuiControl.DrawBevel(ACanvas: TGuiCanvas; const ARect: TGuiRect);
var
  Base, Light, Dark: TGuiColor;
  Lines, I: Integer;

  function Mix(ATo: Byte; AAmount: Single): TGuiColor;
  begin
    Result:=GuiColor(Round(Base.R + (ATo - Base.R) * AAmount), Round(Base.G + (ATo - Base.G) * AAmount),
      Round(Base.B + (ATo - Base.B) * AAmount));
  end;

  procedure Edge(AInset: Integer; const ATop, ABottom: TGuiColor);
  var
    R: TGuiRect;
  begin
    R:=GuiInflateRect(ARect, GuiBox(AInset));
    if (R.Width < 2) OR (R.Height < 2) then
      Exit;
    ACanvas.FillRect(GuiRect(R.Left, R.Top, R.Width, 1), ATop);
    ACanvas.FillRect(GuiRect(R.Left, R.Top + 1, 1, R.Height - 1), ATop);
    ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top + 1, 1, R.Height - 1), ABottom);
    ACanvas.FillRect(GuiRect(R.Left + 1, R.Top + R.Height - 1, R.Width - 2, 1), ABottom);
  end;

begin
  Base:=BackgroundColor;
  if Base.A = 0 then
    Base:=GuiColor(128, 128, 128);
  Light:=Mix(255, 0.32);
  Dark:=Mix(0, 0.5);
  Lines:=Max(1, Round(FBevelWidth));
  for I:=0 to Lines - 1 do
    case FBevel of
      gbvRaised: Edge(I, Light, Dark);
      gbvLowered: Edge(I, Dark, Light);
      { A groove and a ridge need a second set of lines inside the first. }
      gbvEtched:
      begin
        Edge(I, Dark, Light);
        Edge(Lines + I, Light, Dark);
      end;
      gbvRidge:
      begin
        Edge(I, Light, Dark);
        Edge(Lines + I, Dark, Light);
      end;
    end;
end;

procedure TGuiControl.DrawControlBorder(ACanvas: TGuiCanvas; const ARect: TGuiRect; const AColor: TGuiColor; AWidth: TGuiFloat);
var
  Width: TGuiFloat;
begin
  if FBevel <> gbvNone then
  begin
    DrawBevel(ACanvas, ARect);
    Exit;
  end;
  if AColor.A <= 0 then
    Exit;

  Width:=AWidth;
  if Width < 0 then
  begin
    if BorderWidth >= 0 then
      Width:=BorderWidth
    else
      Width:=Style.BorderWidth;
  end;

  if Width <= 0 then
    Exit;

  if Style.ClassicEdges then GuiDrawClassicEdge(ACanvas, ARect, Style.Sunken)
  else ACanvas.DrawRoundedBorder(ARect, Style.CornerRadius, Width, AColor);
end;

procedure TGuiControl.HandleEvent(var AEvent: TGuiEvent);
begin
  if AEvent.Kind = gekCancel then
  begin
    Pressed:=False;
    Hovered:=False;
    Exit;
  end;
  if NOT Enabled then
    Exit;

  case AEvent.Kind of
    gekMouseEnter:
    begin
      Hovered:=True;
      DoMouseEnter;
    end;

    gekMouseLeave:
    begin
      Hovered:=False;
      DoMouseLeave;
    end;

    gekMouseMove: DoMouseMove(AEvent);

    gekMouseDown:
    begin
      Pressed:=True;
      DoMouseDown(AEvent);
    end;

    gekMouseUp:
    begin
      Pressed:=False;
      DoMouseUp(AEvent);
    end;
  end;
end;

function TGuiControl.HitTest(const APoint: TGuiPoint): TGuiControl;
var
  I: Integer;
  Child: TGuiControl;
  Rect: TGuiRect;
begin
  Result:=nil;

  if (NOT Visible) OR (NOT Enabled) then
    Exit;

  Rect:=AbsoluteBounds;
  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  for I:=FChildren.Count - 1 downto 0 do
  begin
    Child:=TGuiControl(FChildren[I]).HitTest(APoint);
    if Assigned(Child) then
    begin
      Result:=Child;
      Exit;
    end;
  end;

  Result:=Self;
end;

function TGuiControl.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
var
  I: Integer;
  Child: TGuiControl;
begin
  Result:=nil;

  if (NOT Visible) OR (NOT Enabled) then
    Exit;

  for I:=FChildren.Count - 1 downto 0 do
  begin
    Child:=TGuiControl(FChildren[I]).HitTestOverlay(APoint);
    if Assigned(Child) then
    begin
      Result:=Child;
      Exit;
    end;
  end;
end;

procedure TGuiControl.ClosePopups(AExcept: TGuiControl);
var
  I: Integer;
begin
  if Self <> AExcept then
    ClosePopup;

  for I:=0 to FChildren.Count - 1 do
    TGuiControl(FChildren[I]).ClosePopups(AExcept);
end;

function TGuiControl.AbsoluteBounds: TGuiRect;
var
  Control: TGuiControl;
  Offset: TGuiPoint;
begin
  Result:=Bounds;
  Control:=FParent;

  while Assigned(Control) do
  begin
    Offset:=Control.GetChildPaintOffset;
    Result.Left:=Result.Left + Control.Bounds.Left + Offset.X;
    Result.Top:=Result.Top + Control.Bounds.Top + Offset.Y;
    Control:=Control.Parent;
  end;
end;

function TGuiControl.HasContext(AContext: TGuiContextServices): Boolean;
begin
  Result:=FContext = AContext;
end;

procedure TGuiControl.BringToFront;
begin
  if NOT Assigned(FParent) then
    Exit;
  FParent.FChildren.Remove(Self);
  FParent.FChildren.Add(Self);
end;

procedure TGuiControl.SendToBack;
begin
  if NOT Assigned(FParent) then Exit;
  FParent.FChildren.Move(FParent.FChildren.IndexOf(Self), 0);
  FParent.InvalidateLayout;
end;

function TGuiControl.IndexOfChild(AControl: TGuiControl): Integer;
begin
  Result:=FChildren.IndexOf(AControl);
end;

procedure TGuiControl.UpdateInteraction(AStage: TGuiInteractionStage);
begin
end;

procedure TGuiControl.DetachedFromContext;
begin
end;

function TGuiControl.DismissChildPopup(AFocused: TGuiControl): Boolean;
begin
  Result:=False;
end;

function TGuiControl.WantsMenuKeys: Boolean;
begin
  Result:=False;
end;

function TGuiControl.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
var
  I: Integer;
begin
  Result:=False;
  if NOT Visible OR NOT Enabled then
    Exit;
  for I:=ChildCount - 1 downto 0 do
  begin
    Result:=Children[I].DispatchShortcut(AEvent);
    if Result then
      Exit;
  end;
end;

function TGuiControl.HandleFocusNavigation(AReverse: Boolean): Boolean;
begin
  Result:=False;
end;

procedure TGuiControl.PrepareFocusNavigation(AReverse: Boolean);
begin
end;

function TGuiControl.ActivateWindow: Boolean;
begin
  Result:=False;
end;

function TGuiControl.OpenDefaultPopup(const APoint: TGuiPoint): Boolean;
begin
  Result:=False;
end;

function TGuiControl.ActiveChildPopup: TGuiPopupControl;
begin
  Result:=nil;
end;

function TGuiControl.KeepCurrentFocusOnPointerDown: Boolean;
begin
  Result:=False;
end;

function TGuiControl.DefinesFocusScope: Boolean;
begin
  Result:=False;
end;

procedure TGuiControl.BeforePointerRelease(var AEvent: TGuiEvent);
begin
end;

function TGuiControl.WantsPointerBinding: Boolean;
begin
  Result:=False;
end;

function TGuiControl.WantsGamepadAxis(AAxis: Integer): Boolean;
begin
  Result:=False;
end;

procedure TGuiControl.BeforeFocusedActivation(var AEvent: TGuiEvent);
begin
end;

procedure TGuiControl.CompleteArrange;
begin
  FLastArrangeWidth:=Bounds.Width;
  FLastArrangeHeight:=Bounds.Height;
  FHasLastArrangeSize:=True;
  FLayoutDirty:=False;
end;

procedure TGuiControl.PerformClick;
begin
  DoClick;
end;

function TGuiControl.SuppressReleaseClick: Boolean;
begin
  Result:=False;
end;

procedure TGuiPopupControl.PopupAt(const APoint: TGuiPoint);
begin
end;

function TGuiControl.WantsTextInput: Boolean;
begin
  Result:=False;
end;

function TGuiControl.PopupOpen: Boolean;
begin
  Result:=False;
end;

end.
