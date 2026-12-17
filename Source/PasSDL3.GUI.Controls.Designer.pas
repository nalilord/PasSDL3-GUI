unit PasSDL3.GUI.Controls.Designer;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Core,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Designer.Model;

type
  TGuiDesignerElement = PasSDL3.GUI.Designer.Model.TGuiDesignerElement;
  TGuiDesignerGuide = PasSDL3.GUI.Designer.Model.TGuiDesignerGuide;
  TGuiDesignerModel = PasSDL3.GUI.Designer.Model.TGuiDesignerModel;
  TGuiDesignerElementKind = PasSDL3.GUI.Designer.Model.TGuiDesignerElementKind;
  TGuiDesignerImageMode = PasSDL3.GUI.Designer.Model.TGuiDesignerImageMode;
  TGuiDesignerHitPart = (gdhNone, gdhElement, gdhTopLeft, gdhTop, gdhTopRight, gdhRight,
    gdhBottomRight, gdhBottom, gdhBottomLeft, gdhLeft);
  TGuiDesignerSnapOption = (gdsGrid, gdsElements, gdsSurfaceEdges, gdsSurfaceCenter, gdsGuides);
  TGuiDesignerSnapOptions = set of TGuiDesignerSnapOption;
  TGuiDesignerHit = record
  private
    FElement: TGuiDesignerElement;
    FPart: TGuiDesignerHitPart;
    FWorldPoint: TGuiPoint;
  public
    property Element: TGuiDesignerElement read FElement write FElement;
    property Part: TGuiDesignerHitPart read FPart write FPart;
    property WorldPoint: TGuiPoint read FWorldPoint write FWorldPoint;
  end;
  TGuiDesignerElementEvent = procedure(Sender: TGuiControl; AElement: TGuiDesignerElement) of object;
  TGuiDesignerPaintEvent = procedure(Sender: TGuiControl; ACanvas: TGuiCanvas; AElement: TGuiDesignerElement;
    const ARect: TGuiRect; var AHandled: Boolean) of object;

  TGuiDesignerSurface = class(TGuiControl)
  private type
    TOperation = (dopNone, dopMove, dopResize, dopPan, dopMarquee, dopGuide);
    PEventGuard = ^TEventGuard;
    TEventGuard = record
      FPrevious: PEventGuard;
      FAlive: Boolean;
    end;
  private
    FModel, FBefore, FPreview, FClipboard: TGuiDesignerModel;
    FUndo, FRedo: TObjectList<TGuiDesignerModel>;
    FEditGroup: UInt64;
    FGroupElement: Int64;
    FGuard: PEventGuard;
    FZoom, FGridSize, FSnapDistance: TGuiFloat;
    FViewOffset, FStartPoint, FStartOffset, FStartWorld, FCurrentWorld: TGuiPoint;
    FShowGrid, FClampToSurface, FReadOnly, FAdditive: Boolean;
    FPointerGesture, FDragStarted: Boolean;
    FSnapOptions: TGuiDesignerSnapOptions;
    FOperation: TOperation;
    FHitID: Int64;
    FHitPart: TGuiDesignerHitPart;
    FSelectionColor, FSurfaceColor: TGuiColor;
    FBackground: TGuiDrawable;
    FBackgroundMode: TGuiDesignerImageMode;
    FGuideX, FGuideY: Boolean;
    FGuidePosition: TGuiPoint;
    FShowRulers, FShowGuides: Boolean;
    FGuideColor: TGuiColor;
    FDraggedGuide: Integer;
    FGuideOrientation: TGuiOrientation;
    FGuideOffset, FPreviewPosition: TGuiFloat;
    FGuideRevision: UInt64;
    FOnChange, FOnSelectionChanged: TGuiNotifyEvent;
    FOnElementDblClick: TGuiDesignerElementEvent;
    FOnPaintElement: TGuiDesignerPaintEvent;
    function ActiveModel: TGuiDesignerModel;
    function GetWidth: TGuiFloat;
    function GetHeight: TGuiFloat;
    procedure SetWidth(AValue: TGuiFloat);
    procedure SetHeight(AValue: TGuiFloat);
    procedure SetZoom(AValue: TGuiFloat);
    procedure SetViewOffset(const AValue: TGuiPoint);
    procedure SetGridSize(AValue: TGuiFloat);
    procedure SetSnapDistance(AValue: TGuiFloat);
    procedure SetReadOnly(AValue: Boolean);
    function GetEditing: Boolean;
    function GetSelectedCount: Integer;
    function GetCanUndo: Boolean;
    function GetCanRedo: Boolean;
    procedure ClearSelectionInternal;
    procedure Changed(ABefore: TGuiDesignerModel; AGroup: UInt64 = 0; AElementID: Int64 = 0);
    procedure BeginGesture(AOperation: TOperation);
    function GestureValid: Boolean;
    function Participates(AIndex: Integer): Boolean;
    function CanUseBounds(AElement: TGuiDesignerElement; const ABounds: TGuiRect; AModel: TGuiDesignerModel): Boolean;
    procedure SnapDelta(const AGroup: TGuiRect; var DX, DY: TGuiFloat);
    function ResizeBounds(const ARect: TGuiRect; const ADelta: TGuiPoint; AAspect, ANoSnap: Boolean): TGuiRect;
    procedure UpdateGesture(const APoint: TGuiPoint; AModifiers: TGuiEventModifiers);
    procedure CommitGesture;
    procedure HandlePointer(var AEvent: TGuiEvent);
    procedure HandleKey(var AEvent: TGuiEvent);
    function CanvasRect: TGuiRect;
    function RulerAt(const APoint: TGuiPoint; out AOrientation: TGuiOrientation): Boolean;
    function GuideAt(const APoint: TGuiPoint): Integer;
    function AxisPosition(const APoint: TGuiPoint; AOrientation: TGuiOrientation): TGuiFloat;
    procedure FinishGuide(const APoint: TGuiPoint);
    procedure PaintGuides(ACanvas: TGuiCanvas);
    procedure PaintRulers(ACanvas: TGuiCanvas);
    procedure SetShowRulers(AValue: Boolean);
    procedure SetShowGuides(AValue: Boolean);
    procedure PaintGrid(ACanvas: TGuiCanvas; const AClip: TGuiRect);
    procedure PaintSelection(ACanvas: TGuiCanvas; AElement: TGuiDesignerElement);
    procedure DrawMedia(ACanvas: TGuiCanvas; const ADrawable: TGuiDrawable; const ARect: TGuiRect;
      AMode: TGuiDesignerImageMode; AOpacity: TGuiFloat);
    procedure ReorderSelected(AMode: Integer);
    procedure SetSelectedState(AState: Integer; AValue: Boolean; AElement: TGuiDesignerElement = nil);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure PaintElement(ACanvas: TGuiCanvas; AElement: TGuiDesignerElement; const ARect: TGuiRect); virtual;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function SuppressReleaseClick: Boolean; override;
    function AddElement(const AName: String; const ABounds: TGuiRect;
      AKind: TGuiDesignerElementKind = gdeRectangle): TGuiDesignerElement;
    procedure AssignModel(AModel: TGuiDesignerModel);
    function WorldToScreen(const APoint: TGuiPoint): TGuiPoint;
    function ScreenToWorld(const APoint: TGuiPoint): TGuiPoint;
    function WorldRectToScreen(const ARect: TGuiRect): TGuiRect;
    function ScreenRectToWorld(const ARect: TGuiRect): TGuiRect;
    function SurfaceRect: TGuiRect;
    function HandleRect(AElement: TGuiDesignerElement; APart: TGuiDesignerHitPart): TGuiRect;
    function HitTestDesigner(const APoint: TGuiPoint): TGuiDesignerHit;
    procedure ZoomAt(AFactor: TGuiFloat; const APoint: TGuiPoint);
    procedure ZoomToFit;
    procedure ClearSelection;
    procedure SelectAll;
    procedure DeleteSelected;
    procedure CopySelected;
    procedure CutSelected;
    procedure Paste;
    function TryApplyElementProperties(AElement, AValues: TGuiDesignerElement; AGroup: UInt64 = 0): Boolean;
    function TrySetElementBounds(AElement: TGuiDesignerElement; const ABounds: TGuiRect): Boolean;
    procedure MoveSelected(DX, DY: TGuiFloat);
    procedure BringSelectedToFront;
    procedure SendSelectedToBack;
    procedure BringSelectedForward;
    procedure SendSelectedBackward;
    procedure SetZIndex(AElement: TGuiDesignerElement; AIndex: Integer);
    procedure RenameElement(AElement: TGuiDesignerElement; const AName: String);
    procedure SetElementLocked(AElement: TGuiDesignerElement; AValue: Boolean);
    procedure SetElementVisible(AElement: TGuiDesignerElement; AValue: Boolean);
    procedure SetSelectedLocked(AValue: Boolean);
    procedure SetSelectedVisible(AValue: Boolean);
    procedure SetSelectedPreventOverlap(AValue: Boolean);
    procedure ShowAllElements;
    procedure Undo;
    procedure Redo;
    procedure ClearHistory;
    procedure CancelEdit;
    procedure SaveToFile(const AFileName: String);
    procedure LoadFromFile(const AFileName: String);
    property Model: TGuiDesignerModel read FModel;
    property SurfaceWidth: TGuiFloat read GetWidth write SetWidth;
    property SurfaceHeight: TGuiFloat read GetHeight write SetHeight;
    property Zoom: TGuiFloat read FZoom write SetZoom;
    property ViewOffset: TGuiPoint read FViewOffset write SetViewOffset;
    property GridSize: TGuiFloat read FGridSize write SetGridSize;
    property SnapDistance: TGuiFloat read FSnapDistance write SetSnapDistance;
    property SnapOptions: TGuiDesignerSnapOptions read FSnapOptions write FSnapOptions;
    property ShowRulers: Boolean read FShowRulers write SetShowRulers;
    property ShowGuides: Boolean read FShowGuides write SetShowGuides;
    property GuideColor: TGuiColor read FGuideColor write FGuideColor;
    property ShowGrid: Boolean read FShowGrid write FShowGrid;
    property ClampToSurface: Boolean read FClampToSurface write FClampToSurface;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property Editing: Boolean read GetEditing;
    property SelectedCount: Integer read GetSelectedCount;
    property CanUndo: Boolean read GetCanUndo;
    property CanRedo: Boolean read GetCanRedo;
    property SelectionColor: TGuiColor read FSelectionColor write FSelectionColor;
    property SurfaceColor: TGuiColor read FSurfaceColor write FSurfaceColor;
    property BackgroundDrawable: TGuiDrawable read FBackground write FBackground;
    property BackgroundMode: TGuiDesignerImageMode read FBackgroundMode write FBackgroundMode;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelectionChanged: TGuiNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
    property OnElementDblClick: TGuiDesignerElementEvent read FOnElementDblClick write FOnElementDblClick;
    property OnPaintElement: TGuiDesignerPaintEvent read FOnPaintElement write FOnPaintElement;
  end;

const
  gdeRectangle = PasSDL3.GUI.Designer.Model.gdeRectangle;
  gdeText = PasSDL3.GUI.Designer.Model.gdeText;
  gdeImage = PasSDL3.GUI.Designer.Model.gdeImage;
  gdiStretch = PasSDL3.GUI.Designer.Model.gdiStretch;
  gdiContain = PasSDL3.GUI.Designer.Model.gdiContain;
  gdiCenter = PasSDL3.GUI.Designer.Model.gdiCenter;
  gdiTile = PasSDL3.GUI.Designer.Model.gdiTile;

implementation

function IntersectRects(const A, B: TGuiRect): TGuiRect;
begin
  Result:=GuiRect(Max(A.Left, B.Left), Max(A.Top, B.Top), 0, 0);
  Result.Width:=Max(0, Min(A.Left + A.Width, B.Left + B.Width) - Result.Left);
  Result.Height:=Max(0, Min(A.Top + A.Height, B.Top + B.Height) - Result.Top);
end;

function Overlaps(const A, B: TGuiRect): Boolean;
begin
  Result:=(A.Left < B.Left + B.Width) AND (A.Left + A.Width > B.Left) AND
    (A.Top < B.Top + B.Height) AND (A.Top + A.Height > B.Top);
end;

function SameRect(const A, B: TGuiRect): Boolean;
begin
  Result:=(A.Left = B.Left) AND (A.Top = B.Top) AND (A.Width = B.Width) AND (A.Height = B.Height);
end;

function WithOpacity(AColor: TGuiColor; AOpacity: TGuiFloat): TGuiColor;
begin
  Result:=AColor;
  Result.A:=Round(Result.A * AOpacity);
end;

constructor TGuiDesignerSurface.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 800, 450);
  CanFocus:=True;
  TabStop:=True;
  FModel:=TGuiDesignerModel.Create;
  FClipboard:=TGuiDesignerModel.Create;
  FUndo:=TObjectList<TGuiDesignerModel>.Create(True);
  FRedo:=TObjectList<TGuiDesignerModel>.Create(True);
  FZoom:=0.35;
  FViewOffset:=GuiPoint(20, 20);
  FGridSize:=20;
  FSnapDistance:=8;
  FShowGrid:=True;
  FShowGuides:=True;
  FGuideColor:=GuiColor(75, 181, 208);
  FClampToSurface:=True;
  FSnapOptions:=[gdsGrid, gdsElements, gdsSurfaceEdges, gdsSurfaceCenter, gdsGuides];
  FSurfaceColor:=GuiColor(24, 25, 28);
  FSelectionColor:=GuiColor(255, 100, 73);
end;

destructor TGuiDesignerSurface.Destroy;
var Guard: PEventGuard;
begin
  Guard:=FGuard;
  while Guard <> nil do
  begin
    Guard^.FAlive:=False;
    Guard:=Guard^.FPrevious;
  end;
  CancelEdit;
  FUndo.Free;
  FRedo.Free;
  FClipboard.Free;
  FModel.Free;
  inherited;
end;

function TGuiDesignerSurface.ActiveModel: TGuiDesignerModel;
begin
  Result:=FModel;
  if FPreview <> nil then Result:=FPreview;
end;

function TGuiDesignerSurface.GetWidth: TGuiFloat;
begin
  Result:=FModel.SurfaceWidth;
end;

function TGuiDesignerSurface.GetHeight: TGuiFloat;
begin
  Result:=FModel.SurfaceHeight;
end;

procedure TGuiDesignerSurface.SetWidth(AValue: TGuiFloat);
begin
  FModel.SurfaceWidth:=AValue;
  CancelEdit;
  ClearHistory;
end;

procedure TGuiDesignerSurface.SetHeight(AValue: TGuiFloat);
begin
  FModel.SurfaceHeight:=AValue;
  CancelEdit;
  ClearHistory;
end;

procedure TGuiDesignerSurface.SetZoom(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue <= 0) then raise EArgumentException.Create('Invalid designer zoom');
  CancelEdit;
  FZoom:=EnsureRange(AValue, 0.01, 32.0);
end;

procedure TGuiDesignerSurface.SetViewOffset(const AValue: TGuiPoint);
begin
  if IsNan(AValue.X) OR IsNan(AValue.Y) OR IsInfinite(AValue.X) OR IsInfinite(AValue.Y) OR
    (Abs(AValue.X) > 100000000) OR (Abs(AValue.Y) > 100000000) then raise EArgumentException.Create('Invalid designer offset');
  CancelEdit;
  FViewOffset:=AValue;
end;

procedure TGuiDesignerSurface.SetGridSize(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 1) OR (AValue > 1000000) then raise EArgumentException.Create('Invalid grid size');
  FGridSize:=AValue;
end;

procedure TGuiDesignerSurface.SetSnapDistance(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) OR (AValue > 100) then raise EArgumentException.Create('Invalid snap distance');
  FSnapDistance:=AValue;
end;

procedure TGuiDesignerSurface.SetReadOnly(AValue: Boolean);
begin
  FReadOnly:=AValue;
  CancelEdit;
end;

function TGuiDesignerSurface.GetEditing: Boolean;
begin
  Result:=FOperation IN [dopMove, dopResize, dopMarquee, dopGuide];
end;

function TGuiDesignerSurface.GetSelectedCount: Integer;
var I: Integer;
begin
  Result:=0;
  for I:=0 to ActiveModel.Count - 1 do
    if ActiveModel[I].Selected then Inc(Result);
end;

function TGuiDesignerSurface.GetCanUndo: Boolean;
begin
  Result:=FUndo.Count > 0;
end;

function TGuiDesignerSurface.GetCanRedo: Boolean;
begin
  Result:=FRedo.Count > 0;
end;

function TGuiDesignerSurface.CanvasRect: TGuiRect;
begin
  Result:=AbsoluteBounds;
  if FShowRulers then Result:=GuiInflateRect(Result, GuiBoxLTRB(Min(46, Result.Width), Min(24, Result.Height), 0, 0));
end;

procedure TGuiDesignerSurface.SetShowRulers(AValue: Boolean);
begin
  if FShowRulers = AValue then Exit;
  CancelEdit;
  FShowRulers:=AValue;
end;

procedure TGuiDesignerSurface.SetShowGuides(AValue: Boolean);
begin
  if FShowGuides = AValue then Exit;
  CancelEdit;
  FShowGuides:=AValue;
end;

function TGuiDesignerSurface.WorldToScreen(const APoint: TGuiPoint): TGuiPoint;
var Rect: TGuiRect;
begin
  Rect:=CanvasRect;
  Result:=GuiPoint(Rect.Left + FViewOffset.X + APoint.X * FZoom, Rect.Top + FViewOffset.Y + APoint.Y * FZoom);
end;

function TGuiDesignerSurface.ScreenToWorld(const APoint: TGuiPoint): TGuiPoint;
var Rect: TGuiRect;
begin
  Rect:=CanvasRect;
  Result:=GuiPoint((APoint.X - Rect.Left - FViewOffset.X) / FZoom, (APoint.Y - Rect.Top - FViewOffset.Y) / FZoom);
end;

function TGuiDesignerSurface.WorldRectToScreen(const ARect: TGuiRect): TGuiRect;
var Point: TGuiPoint;
begin
  Point:=WorldToScreen(GuiPoint(ARect.Left, ARect.Top));
  Result:=GuiRect(Point.X, Point.Y, ARect.Width * FZoom, ARect.Height * FZoom);
end;

function TGuiDesignerSurface.ScreenRectToWorld(const ARect: TGuiRect): TGuiRect;
var Point: TGuiPoint;
begin
  Point:=ScreenToWorld(GuiPoint(ARect.Left, ARect.Top));
  Result:=GuiRect(Point.X, Point.Y, ARect.Width / FZoom, ARect.Height / FZoom);
end;

function TGuiDesignerSurface.SurfaceRect: TGuiRect;
begin
  Result:=WorldRectToScreen(GuiRect(0, 0, SurfaceWidth, SurfaceHeight));
end;

function TGuiDesignerSurface.HandleRect(AElement: TGuiDesignerElement; APart: TGuiDesignerHitPart): TGuiRect;
var Rect: TGuiRect;
    X, Y: TGuiFloat;
begin
  Rect:=WorldRectToScreen(AElement.Bounds);
  X:=Rect.Left + Rect.Width / 2;
  Y:=Rect.Top + Rect.Height / 2;
  if APart IN [gdhTopLeft, gdhLeft, gdhBottomLeft] then X:=Rect.Left;
  if APart IN [gdhTopRight, gdhRight, gdhBottomRight] then X:=Rect.Left + Rect.Width;
  if APart IN [gdhTopLeft, gdhTop, gdhTopRight] then Y:=Rect.Top;
  if APart IN [gdhBottomLeft, gdhBottom, gdhBottomRight] then Y:=Rect.Top + Rect.Height;
  Result:=GuiRect(Floor(X) - 3, Floor(Y) - 3, 7, 7);
end;

function TGuiDesignerSurface.HitTestDesigner(const APoint: TGuiPoint): TGuiDesignerHit;
var I: Integer;
    Element: TGuiDesignerElement;
    Part: TGuiDesignerHitPart;
begin
  Result:=Default(TGuiDesignerHit);
  Result.WorldPoint:=ScreenToWorld(APoint);
  if NOT GuiRectContains(CanvasRect, APoint) then Exit;
  for I:=FModel.Count - 1 downto 0 do
  begin
    Element:=FModel[I];
    if NOT Element.Visible then Continue;
    if Element.Selected AND NOT Element.Locked AND NOT FReadOnly then
      for Part:=gdhTopLeft to gdhLeft do
        if GuiRectContains(HandleRect(Element, Part), APoint) then
        begin
          Result.Element:=Element;
          Result.Part:=Part;
          Exit;
        end;
  end;
  for I:=FModel.Count - 1 downto 0 do
    if FModel[I].Visible AND GuiRectContains(FModel[I].Bounds, Result.WorldPoint) AND GuiRectContains(SurfaceRect, APoint) then
    begin
      Result.Element:=FModel[I];
      Result.Part:=gdhElement;
      Exit;
    end;
end;

function TGuiDesignerSurface.RulerAt(const APoint: TGuiPoint; out AOrientation: TGuiOrientation): Boolean;
var Rect: TGuiRect;
begin
  Result:=False;
  if NOT FShowRulers OR NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  Rect:=CanvasRect;
  if (APoint.Y < Rect.Top) AND (APoint.X >= Rect.Left) then AOrientation:=goHorizontal
  else if (APoint.X < Rect.Left) AND (APoint.Y >= Rect.Top) then AOrientation:=goVertical
  else Exit;
  Result:=True;
end;

function TGuiDesignerSurface.AxisPosition(const APoint: TGuiPoint; AOrientation: TGuiOrientation): TGuiFloat;
begin
  if AOrientation = goVertical then Result:=APoint.X else Result:=APoint.Y;
end;

function TGuiDesignerSurface.GuideAt(const APoint: TGuiPoint): Integer;
var I: Integer;
    Guide: TGuiDesignerGuide;
    Distance, Best: TGuiFloat;
    World: TGuiPoint;
begin
  Result:=-1;
  if NOT FShowGuides OR NOT GuiRectContains(CanvasRect, APoint) then Exit;
  World:=ScreenToWorld(APoint);
  Best:=4.01;
  for I:=FModel.GuideCount - 1 downto 0 do
  begin
    Guide:=FModel.Guides[I];
    Distance:=Abs(AxisPosition(World, Guide.Orientation) - Guide.Position) * FZoom;
    if Distance < Best then
    begin
      Result:=I;
      Best:=Distance;
    end;
  end;
end;

function TGuiDesignerSurface.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var Hit: TGuiDesignerHit;
    Orientation: TGuiOrientation;
    Index: Integer;
begin
  Result:=gmcArrow;
  if FOperation = dopPan then Exit(gmcMove);
  if FOperation = dopGuide then
    if FGuideOrientation = goHorizontal then Exit(gmcSizeNS) else Exit(gmcSizeWE);
  Hit:=HitTestDesigner(APoint);
  if NOT FReadOnly AND FShowGuides AND (FOperation = dopNone) AND (Hit.Part IN [gdhNone, gdhElement]) then
  begin
    Index:=GuideAt(APoint);
    if Index >= 0 then Orientation:=FModel.Guides[Index].Orientation;
    if (Index >= 0) OR RulerAt(APoint, Orientation) then
      if Orientation = goHorizontal then Exit(gmcSizeNS) else Exit(gmcSizeWE);
  end;
  if FOperation = dopResize then Hit.Part:=FHitPart;
  if FReadOnly OR ((Hit.Element <> nil) AND Hit.Element.Locked) then Exit;
  case Hit.Part of
    gdhElement: Result:=gmcMove;
    gdhTopLeft, gdhBottomRight: Result:=gmcSizeNWSE;
    gdhTopRight, gdhBottomLeft: Result:=gmcSizeNESW;
    gdhLeft, gdhRight: Result:=gmcSizeWE;
    gdhTop, gdhBottom: Result:=gmcSizeNS;
  end;
end;

function TGuiDesignerSurface.SuppressReleaseClick: Boolean;
begin
  Result:=True;
end;

procedure TGuiDesignerSurface.ZoomAt(AFactor: TGuiFloat; const APoint: TGuiPoint);
var World: TGuiPoint;
begin
  if IsNan(AFactor) OR IsInfinite(AFactor) OR (AFactor <= 0) then raise EArgumentException.Create('Invalid zoom factor');
  World:=ScreenToWorld(APoint);
  Zoom:=EnsureRange(FZoom * AFactor, 0.01, 32.0);
  FViewOffset:=GuiPoint(APoint.X - CanvasRect.Left - World.X * FZoom, APoint.Y - CanvasRect.Top - World.Y * FZoom);
end;

procedure TGuiDesignerSurface.ZoomToFit;
var Rect: TGuiRect;
begin
  Rect:=CanvasRect;
  Zoom:=Max(0.01, Min(Max(1, Rect.Width - 40) / SurfaceWidth, Max(1, Rect.Height - 40) / SurfaceHeight));
  FViewOffset:=GuiPoint((Rect.Width - SurfaceWidth * FZoom) / 2, (Rect.Height - SurfaceHeight * FZoom) / 2);
end;

function TGuiDesignerSurface.AddElement(const AName: String; const ABounds: TGuiRect;
  AKind: TGuiDesignerElementKind): TGuiDesignerElement;
begin
  CancelEdit;
  Result:=FModel.AddElement(AName, ABounds, AKind);
  ClearHistory;
end;

procedure TGuiDesignerSurface.AssignModel(AModel: TGuiDesignerModel);
begin
  if Editing then raise EInvalidOperation.Create('Cancel the designer gesture before replacing its model');
  FModel.Assign(AModel);
  ClearHistory;
end;

procedure TGuiDesignerSurface.ClearSelectionInternal;
var I: Integer;
begin
  for I:=0 to FModel.Count - 1 do FModel[I].Selected:=False;
end;

procedure TGuiDesignerSurface.ClearSelection;
begin
  CancelEdit;
  ClearSelectionInternal;
  if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
end;

procedure TGuiDesignerSurface.SelectAll;
var I: Integer;
begin
  CancelEdit;
  for I:=0 to FModel.Count - 1 do FModel[I].Selected:=FModel[I].Visible;
  if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
end;

procedure TGuiDesignerSurface.Changed(ABefore: TGuiDesignerModel; AGroup: UInt64; AElementID: Int64);
begin
  FEditGroup:=AGroup;
  FGroupElement:=AElementID;
  FRedo.Clear;
  if Assigned(ABefore) then FUndo.Add(ABefore);
  if FUndo.Count > 100 then FUndo.Delete(0);
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiDesignerSurface.BeginGesture(AOperation: TOperation);
begin
  FreeAndNil(FBefore);
  FreeAndNil(FPreview);
  FBefore:=FModel.Clone;
  FPreview:=FModel.Clone;
  FOperation:=AOperation;
  FPointerGesture:=False;
  FDragStarted:=False;
end;

function TGuiDesignerSurface.GestureValid: Boolean;
var I: Integer;
    A, B: TGuiDesignerElement;
begin
  Result:=False;
  if (FBefore = nil) OR (FBefore.Count <> FModel.Count) OR (FBefore.SurfaceWidth <> SurfaceWidth) OR
    (FBefore.SurfaceHeight <> SurfaceHeight) then Exit;
  for I:=0 to FModel.Count - 1 do
  begin
    A:=FModel[I];
    B:=FBefore[I];
    if (A.ID <> B.ID) OR (A.Locked <> B.Locked) OR (A.Visible <> B.Visible) OR
      (A.Selected <> B.Selected) OR (A.PreventOverlap <> B.PreventOverlap) OR NOT SameRect(A.Bounds, B.Bounds) then Exit;
  end;
  Result:=True;
end;

function TGuiDesignerSurface.Participates(AIndex: Integer): Boolean;
begin
  Result:=FBefore[AIndex].Visible AND NOT FBefore[AIndex].Locked;
  if FOperation = dopResize then Result:=Result AND (FBefore[AIndex].ID = FHitID)
  else Result:=Result AND FBefore[AIndex].Selected;
end;

function TGuiDesignerSurface.CanUseBounds(AElement: TGuiDesignerElement; const ABounds: TGuiRect; AModel: TGuiDesignerModel): Boolean;
var I: Integer;
    Other: TGuiDesignerElement;
begin
  Result:=False;
  if FClampToSurface AND ((ABounds.Left < 0) OR (ABounds.Top < 0) OR
    (ABounds.Left + ABounds.Width > SurfaceWidth + 0.001) OR (ABounds.Top + ABounds.Height > SurfaceHeight + 0.001)) then Exit;
  if (Abs(ABounds.Left) > 1000000) OR (Abs(ABounds.Top) > 1000000) OR
    (ABounds.Width < 1) OR (ABounds.Height < 1) OR (ABounds.Width > 1000000) OR (ABounds.Height > 1000000) then Exit;
  for I:=0 to AModel.Count - 1 do
  begin
    Other:=AModel[I];
    if (Other.ID <> AElement.ID) AND Other.Visible AND (Other.PreventOverlap OR AElement.PreventOverlap) AND
      Overlaps(ABounds, Other.Bounds) then Exit;
  end;
  Result:=True;
end;

procedure TGuiDesignerSurface.SnapDelta(const AGroup: TGuiRect; var DX, DY: TGuiFloat);
var I: Integer;
    BestX, BestY, LimitX, LimitY: TGuiFloat;
    Rect: TGuiRect;
  procedure TestTarget(ATarget, AStart, ASize: TGuiFloat; var ALimit, ABest: TGuiFloat; AVertical: Boolean);
  var Edge: Integer;
      Correction: TGuiFloat;
  begin
    for Edge:=0 to 2 do
    begin
      Correction:=ATarget - (AStart + Edge * ASize / 2);
      if Abs(Correction) >= ALimit then Continue;
      ALimit:=Abs(Correction);
      ABest:=Correction;
      if AVertical then
      begin
        FGuideX:=True;
        FGuidePosition.X:=ATarget;
      end else
      begin
        FGuideY:=True;
        FGuidePosition.Y:=ATarget;
      end;
    end;
  end;
  procedure TestRect(const ARect: TGuiRect; ACentersOnly: Boolean = False);
  begin
    if ACentersOnly then
    begin
      TestTarget(ARect.Left + ARect.Width / 2, AGroup.Left + DX, AGroup.Width, LimitX, BestX, True);
      TestTarget(ARect.Top + ARect.Height / 2, AGroup.Top + DY, AGroup.Height, LimitY, BestY, False);
    end else
    begin
      TestTarget(ARect.Left, AGroup.Left + DX, AGroup.Width, LimitX, BestX, True);
      TestTarget(ARect.Left + ARect.Width, AGroup.Left + DX, AGroup.Width, LimitX, BestX, True);
      TestTarget(ARect.Top, AGroup.Top + DY, AGroup.Height, LimitY, BestY, False);
      TestTarget(ARect.Top + ARect.Height, AGroup.Top + DY, AGroup.Height, LimitY, BestY, False);
    end;
  end;
begin
  FGuideX:=False;
  FGuideY:=False;
  LimitX:=FSnapDistance / FZoom;
  LimitY:=LimitX;
  BestX:=0;
  BestY:=0;
  if FShowGuides AND (gdsGuides IN FSnapOptions) then
    for I:=0 to FModel.GuideCount - 1 do
      if FModel.Guides[I].Orientation = goVertical then
        TestTarget(FModel.Guides[I].Position, AGroup.Left + DX, AGroup.Width, LimitX, BestX, True)
      else TestTarget(FModel.Guides[I].Position, AGroup.Top + DY, AGroup.Height, LimitY, BestY, False);
  if gdsGrid IN FSnapOptions then
  begin
    if NOT FGuideX then DX:=Round((AGroup.Left + DX) / FGridSize) * FGridSize - AGroup.Left;
    if NOT FGuideY then DY:=Round((AGroup.Top + DY) / FGridSize) * FGridSize - AGroup.Top;
  end;
  Rect:=GuiRect(0, 0, SurfaceWidth, SurfaceHeight);
  if gdsSurfaceEdges IN FSnapOptions then TestRect(Rect);
  if gdsSurfaceCenter IN FSnapOptions then TestRect(Rect, True);
  if gdsElements IN FSnapOptions then
    for I:=0 to FBefore.Count - 1 do
      if FBefore[I].Visible AND NOT Participates(I) then
      begin
        TestRect(FBefore[I].Bounds);
        TestRect(FBefore[I].Bounds, True);
      end;
  DX:=DX + BestX;
  DY:=DY + BestY;
end;

function TGuiDesignerSurface.ResizeBounds(const ARect: TGuiRect; const ADelta: TGuiPoint; AAspect, ANoSnap: Boolean): TGuiRect;
var L, T, R, B, X, Y, DX, DY, W, H, Ratio: TGuiFloat;
    LeftEdge, RightEdge, TopEdge, BottomEdge: Boolean;
begin
  LeftEdge:=FHitPart IN [gdhTopLeft, gdhLeft, gdhBottomLeft];
  RightEdge:=FHitPart IN [gdhTopRight, gdhRight, gdhBottomRight];
  TopEdge:=FHitPart IN [gdhTopLeft, gdhTop, gdhTopRight];
  BottomEdge:=FHitPart IN [gdhBottomLeft, gdhBottom, gdhBottomRight];
  L:=ARect.Left;
  T:=ARect.Top;
  R:=L + ARect.Width;
  B:=T + ARect.Height;
  X:=R;
  Y:=B;
  if LeftEdge then X:=L;
  if TopEdge then Y:=T;
  DX:=ADelta.X;
  DY:=ADelta.Y;
  if NOT ANoSnap then SnapDelta(GuiRect(X, Y, 0, 0), DX, DY);
  if LeftEdge then L:=Min(R - 8, L + DX);
  if RightEdge then R:=Max(L + 8, R + DX);
  if TopEdge then T:=Min(B - 8, T + DY);
  if BottomEdge then B:=Max(T + 8, B + DY);
  if AAspect then
  begin
    Ratio:=ARect.Width / ARect.Height;
    W:=R - L;
    H:=B - T;
    if (LeftEdge OR RightEdge) AND (NOT (TopEdge OR BottomEdge) OR (Abs(DX) / ARect.Width >= Abs(DY) / ARect.Height)) then
      H:=Max(8, W / Ratio)
    else W:=Max(8, H * Ratio);
    W:=Max(W, H * Ratio);
    H:=W / Ratio;
    if LeftEdge then L:=ARect.Left + ARect.Width - W
    else if NOT RightEdge then L:=ARect.Left + (ARect.Width - W) / 2;
    if TopEdge then T:=ARect.Top + ARect.Height - H
    else if NOT BottomEdge then T:=ARect.Top + (ARect.Height - H) / 2;
    R:=L + W;
    B:=T + H;
  end;
  Result:=GuiRect(L, T, R - L, B - T);
end;

procedure TGuiDesignerSurface.UpdateGesture(const APoint: TGuiPoint; AModifiers: TGuiEventModifiers);
var I: Integer;
    Delta: TGuiPoint;
    DX, DY: TGuiFloat;
    Group, Rect, Marquee: TGuiRect;
    Candidate: TGuiDesignerModel;
    Found, Valid: Boolean;
begin
  if FOperation = dopGuide then
  begin
    if FModel.GuideRevision <> FGuideRevision then CancelEdit
    else if (FDraggedGuide < 0) OR (AxisPosition(APoint, FGuideOrientation) <> AxisPosition(FStartPoint, FGuideOrientation)) then
      FPreviewPosition:=Round(EnsureRange(AxisPosition(ScreenToWorld(APoint), FGuideOrientation) - FGuideOffset, -1000000, 1000000))
    else FPreviewPosition:=FModel.Guides[FDraggedGuide].Position;
    Exit;
  end;
  if FOperation = dopPan then
  begin
    FViewOffset:=GuiPoint(FStartOffset.X + APoint.X - FStartPoint.X, FStartOffset.Y + APoint.Y - FStartPoint.Y);
    Exit;
  end;
  if NOT Editing then Exit;
  if NOT GestureValid OR (FReadOnly AND (FOperation <> dopMarquee)) then
  begin
    CancelEdit;
    Exit;
  end;
  if FPointerGesture AND (FOperation IN [dopMove, dopResize]) AND NOT FDragStarted then
  begin
    if (Abs(APoint.X - FStartPoint.X) < 3) AND (Abs(APoint.Y - FStartPoint.Y) < 3) then Exit;
    FDragStarted:=True;
  end;
  FCurrentWorld:=ScreenToWorld(APoint);
  Delta:=GuiPoint(FCurrentWorld.X - FStartWorld.X, FCurrentWorld.Y - FStartWorld.Y);
  if FOperation = dopMarquee then
  begin
    Marquee:=GuiRect(Min(FStartWorld.X, FCurrentWorld.X), Min(FStartWorld.Y, FCurrentWorld.Y), Abs(Delta.X), Abs(Delta.Y));
    for I:=0 to FPreview.Count - 1 do
      FPreview[I].Selected:=(FAdditive AND FBefore[I].Selected) OR (FPreview[I].Visible AND
        (Marquee.Width > 0) AND (Marquee.Height > 0) AND Overlaps(Marquee, FPreview[I].Bounds));
    Exit;
  end;
  FGuideX:=False;
  FGuideY:=False;
  Group:=GuiRect(0, 0, 0, 0);
  Found:=False;
  for I:=0 to FBefore.Count - 1 do
    if Participates(I) then
    begin
      Rect:=FBefore[I].Bounds;
      if NOT Found then Group:=Rect
      else
      begin
        Group.Width:=Max(Group.Left + Group.Width, Rect.Left + Rect.Width) - Min(Group.Left, Rect.Left);
        Group.Height:=Max(Group.Top + Group.Height, Rect.Top + Rect.Height) - Min(Group.Top, Rect.Top);
        Group.Left:=Min(Group.Left, Rect.Left);
        Group.Top:=Min(Group.Top, Rect.Top);
      end;
      Found:=True;
    end;
  if NOT Found then Exit;
  if FOperation = dopMove then
  begin
    if NOT (gemAlt IN AModifiers) then
    begin
      DX:=Delta.X;
      DY:=Delta.Y;
      SnapDelta(Group, DX, DY);
      Delta:=GuiPoint(DX, DY);
    end;
    if FClampToSurface then
    begin
      if (Group.Width > SurfaceWidth) OR (Group.Height > SurfaceHeight) then Exit;
      Delta.X:=EnsureRange(Delta.X, -Group.Left, SurfaceWidth - Group.Left - Group.Width);
      Delta.Y:=EnsureRange(Delta.Y, -Group.Top, SurfaceHeight - Group.Top - Group.Height);
    end;
  end;
  Candidate:=FBefore.Clone;
  try
    Valid:=True;
    for I:=0 to Candidate.Count - 1 do
      if Participates(I) then
      begin
        Rect:=FBefore[I].Bounds;
        if FOperation = dopResize then Rect:=ResizeBounds(Rect, Delta, gemShift IN AModifiers, gemAlt IN AModifiers)
        else
        begin
          Rect.Left:=Rect.Left + Delta.X;
          Rect.Top:=Rect.Top + Delta.Y;
        end;
        if (Abs(Rect.Left) > 1000000) OR (Abs(Rect.Top) > 1000000) OR (Rect.Width > 1000000) OR (Rect.Height > 1000000) then
          Valid:=False
        else Candidate[I].Bounds:=Rect;
      end;
    if Valid then
      for I:=0 to Candidate.Count - 1 do
        if Participates(I) AND NOT CanUseBounds(Candidate[I], Candidate[I].Bounds, Candidate) then Valid:=False;
    if Valid then
    begin
      FPreview.Free;
      FPreview:=Candidate;
      Candidate:=nil;
    end else
    begin
      FGuideX:=False;
      FGuideY:=False;
    end;
  finally
    Candidate.Free;
  end;
end;

procedure TGuiDesignerSurface.CommitGesture;
var I: Integer;
    Before: TGuiDesignerModel;
    Modified, Selection: Boolean;
begin
  if NOT Editing then
  begin
    CancelEdit;
    Exit;
  end;
  if NOT GestureValid then
  begin
    CancelEdit;
    Exit;
  end;
  Modified:=False;
  Selection:=FOperation = dopMarquee;
  for I:=0 to FModel.Count - 1 do
    if Selection then
    begin
      Modified:=Modified OR (FModel[I].Selected <> FPreview[I].Selected);
      FModel[I].Selected:=FPreview[I].Selected;
    end else
    begin
      Modified:=Modified OR NOT SameRect(FModel[I].Bounds, FPreview[I].Bounds);
      FModel[I].Bounds:=FPreview[I].Bounds;
    end;
  Before:=FBefore;
  FBefore:=nil;
  CancelEdit;
  if Modified AND NOT Selection then Changed(Before)
  else
  begin
    Before.Free;
    if Selection AND Modified AND Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
  end;
end;

procedure TGuiDesignerSurface.CancelEdit;
begin
  if FOperation = dopPan then FViewOffset:=FStartOffset;
  FOperation:=dopNone;
  FHitID:=0;
  FGuideX:=False;
  FGuideY:=False;
  Pressed:=False;
  FreeAndNil(FBefore);
  FreeAndNil(FPreview);
end;

procedure TGuiDesignerSurface.DetachedFromContext;
begin
  CancelEdit;
  inherited;
end;

procedure TGuiDesignerSurface.FinishGuide(const APoint: TGuiPoint);
var Before: TGuiDesignerModel;
    Ruler: TGuiOrientation;
    RemoveGuide: Boolean;
begin
  if FOperation <> dopGuide then Exit;
  CancelEdit;
  if FReadOnly OR (FGuideRevision <> FModel.GuideRevision) then Exit;
  RemoveGuide:=RulerAt(APoint, Ruler) AND (Ruler = FGuideOrientation);
  if NOT GuiRectContains(CanvasRect, APoint) AND NOT (RemoveGuide AND (FDraggedGuide >= 0)) then Exit;
  if (FDraggedGuide >= 0) AND NOT RemoveGuide AND (FModel.Guides[FDraggedGuide].Position = FPreviewPosition) then Exit;
  Before:=FModel.Clone;
  try
    if RemoveGuide then FModel.DeleteGuide(FDraggedGuide)
    else if FDraggedGuide < 0 then FModel.AddGuide(FGuideOrientation, FPreviewPosition)
    else FModel.MoveGuide(FDraggedGuide, FPreviewPosition);
  except
    Before.Free;
    raise;
  end;
  Changed(Before);
end;

procedure TGuiDesignerSurface.HandlePointer(var AEvent: TGuiEvent);
var Hit: TGuiDesignerHit;
    Orientation: TGuiOrientation;
    FromRuler: Boolean;
begin
  if AEvent.Kind = gekMouseMove then
  begin
    if FOperation <> dopNone then
    begin
      AEvent.Handled:=True;
      UpdateGesture(AEvent.Position, AEvent.Modifiers);
    end else
    begin
      Hit:=HitTestDesigner(AEvent.Position);
      Hint:='';
      if Hit.Element <> nil then Hint:=Hit.Element.Hint;
    end;
    Exit;
  end;
  if AEvent.Kind = gekMouseUp then
  begin
    if ((AEvent.Button = gmbLeft) AND Editing) OR ((AEvent.Button = gmbMiddle) AND (FOperation = dopPan)) then
    begin
      AEvent.Handled:=True;
      UpdateGesture(AEvent.Position, AEvent.Modifiers);
      if FOperation = dopGuide then
      begin
        FinishGuide(AEvent.Position);
        Exit;
      end;
      if FOperation = dopPan then FOperation:=dopNone;
      CommitGesture;
    end;
    Exit;
  end;
  if AEvent.Kind <> gekMouseDown then Exit;
  CancelEdit;
  FStartPoint:=AEvent.Position;
  FStartWorld:=ScreenToWorld(AEvent.Position);
  FCurrentWorld:=FStartWorld;
  FStartOffset:=FViewOffset;
  if AEvent.Button = gmbMiddle then
  begin
    FOperation:=dopPan;
    AEvent.Handled:=True;
    Exit;
  end;
  if AEvent.Button <> gmbLeft then Exit;
  AEvent.Handled:=True;
  Hit:=HitTestDesigner(AEvent.Position);
  FromRuler:=RulerAt(AEvent.Position, Orientation);
  FDraggedGuide:=GuideAt(AEvent.Position);
  if NOT FReadOnly AND FShowGuides AND (Hit.Part IN [gdhNone, gdhElement]) AND (FromRuler OR (FDraggedGuide >= 0)) then
  begin
    FOperation:=dopGuide;
    FGuideRevision:=FModel.GuideRevision;
    FGuideOffset:=0;
    if FromRuler then FGuideOrientation:=Orientation else FGuideOrientation:=FModel.Guides[FDraggedGuide].Orientation;
    FPreviewPosition:=AxisPosition(FStartWorld, FGuideOrientation);
    if FDraggedGuide >= 0 then
    begin
      FPreviewPosition:=FModel.Guides[FDraggedGuide].Position;
      FGuideOffset:=AxisPosition(FStartWorld, FGuideOrientation) - FPreviewPosition;
    end;
    Exit;
  end;
  if NOT GuiRectContains(CanvasRect, AEvent.Position) then Exit;
  if Hit.Element = nil then
  begin
    FAdditive:=gemCtrl IN AEvent.Modifiers;
    BeginGesture(dopMarquee);
    UpdateGesture(AEvent.Position, AEvent.Modifiers);
    Exit;
  end;
  if AEvent.Clicks >= 2 then
  begin
    if Assigned(FOnElementDblClick) then FOnElementDblClick(Self, Hit.Element);
    Exit;
  end;
  if gemCtrl IN AEvent.Modifiers then Hit.Element.Selected:=NOT Hit.Element.Selected
  else if NOT Hit.Element.Selected then
  begin
    ClearSelectionInternal;
    Hit.Element.Selected:=True;
  end;
  if Hit.Element.Selected AND NOT Hit.Element.Locked AND NOT FReadOnly then
  begin
    FHitID:=Hit.Element.ID;
    FHitPart:=Hit.Part;
    if Hit.Part = gdhElement then BeginGesture(dopMove) else BeginGesture(dopResize);
    FPointerGesture:=True;
  end;
  if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
end;

procedure TGuiDesignerSurface.HandleKey(var AEvent: TGuiEvent);
var Step: TGuiFloat;
    Ctrl: Boolean;
begin
  Ctrl:=gemCtrl IN AEvent.Modifiers;
  Step:=1;
  if gemShift IN AEvent.Modifiers then Step:=10;
  AEvent.Handled:=True;
  case AEvent.KeyCode of
    27: CancelEdit;
    127: DeleteSelected;
    Ord('a'), Ord('A'): if Ctrl then SelectAll else AEvent.Handled:=False;
    Ord('c'), Ord('C'): if Ctrl then CopySelected else AEvent.Handled:=False;
    Ord('x'), Ord('X'): if Ctrl then CutSelected else AEvent.Handled:=False;
    Ord('v'), Ord('V'): if Ctrl then Paste else AEvent.Handled:=False;
    Ord('z'), Ord('Z'):
      if Ctrl then
      begin
        if gemShift IN AEvent.Modifiers then Redo else Undo;
      end else
        AEvent.Handled:=False;
    Ord('y'), Ord('Y'): if Ctrl then Redo else AEvent.Handled:=False;
    $40000050: MoveSelected(-Step, 0);
    $4000004F: MoveSelected(Step, 0);
    $40000052: MoveSelected(0, -Step);
    $40000051: MoveSelected(0, Step);
    else AEvent.Handled:=False;
  end;
end;

procedure TGuiDesignerSurface.HandleEvent(var AEvent: TGuiEvent);
var Guard: TEventGuard;
begin
  Guard.FPrevious:=FGuard;
  Guard.FAlive:=True;
  FGuard:=@Guard;
  try
    inherited;
    if NOT Guard.FAlive then Exit;
    if NOT Enabled OR (AEvent.Kind IN [gekCancel, gekBlur]) then
    begin
      CancelEdit;
      Exit;
    end;
    case AEvent.Kind of
      gekMouseDown, gekMouseMove, gekMouseUp: HandlePointer(AEvent);
      gekKeyDown: HandleKey(AEvent);
      gekMouseWheel:
      begin
        if Editing then Exit;
        AEvent.Handled:=True;
        if gemCtrl IN AEvent.Modifiers then
          ZoomAt(Power(1.2, EnsureRange(AEvent.Delta.Y, -10, 10)), AEvent.Position)
        else if gemShift IN AEvent.Modifiers then ViewOffset:=GuiPoint(FViewOffset.X + AEvent.Delta.Y * 40, FViewOffset.Y)
        else ViewOffset:=GuiPoint(FViewOffset.X + AEvent.Delta.X * 40, FViewOffset.Y + AEvent.Delta.Y * 40);
      end;
    end;
  finally
    if Guard.FAlive then FGuard:=Guard.FPrevious;
  end;
end;

function SameProperties(A, B: TGuiDesignerElement): Boolean;
  function SameColor(const L, R: TGuiColor): Boolean;
  begin
    Result:=(L.R = R.R) AND (L.G = R.G) AND (L.B = R.B) AND (L.A = R.A);
  end;
begin
  Result:=SameRect(A.Bounds, B.Bounds) AND (A.Caption = B.Caption) AND (A.Opacity = B.Opacity) AND
    (A.ImageMode = B.ImageMode) AND SameColor(A.Color, B.Color) AND SameColor(A.BorderColor, B.BorderColor) AND
    SameColor(A.TextColor, B.TextColor);
end;

function TGuiDesignerSurface.TryApplyElementProperties(AElement, AValues: TGuiDesignerElement; AGroup: UInt64): Boolean;
var
  Before: TGuiDesignerModel;
  Original: TGuiDesignerElement;
begin
  Result:=False;
  if FReadOnly OR NOT Assigned(AValues) OR (FModel.IndexOf(AElement) < 0) then Exit;
  if AElement.Locked OR (AValues.ID <> AElement.ID) OR SameProperties(AElement, AValues) then Exit;
  if NOT SameRect(AElement.Bounds, AValues.Bounds) AND NOT CanUseBounds(AElement, AValues.Bounds, FModel) then Exit;
  CancelEdit;
  Before:=nil;
  if (AGroup = 0) OR (AGroup <> FEditGroup) OR (FGroupElement <> AElement.ID) OR NOT CanUndo then
    Before:=FModel.Clone
  else
  begin
    { Reversing a drag back to its starting value needs no undo entry. }
    Original:=FUndo.Last.FindElement(AElement.ID);
    if Assigned(Original) AND SameProperties(Original, AValues) then
    begin
      FUndo.Delete(FUndo.Count - 1);
      AGroup:=0;
    end;
  end;
  AElement.Bounds:=AValues.Bounds;
  AElement.Caption:=AValues.Caption;
  AElement.Opacity:=AValues.Opacity;
  AElement.ImageMode:=AValues.ImageMode;
  AElement.Color:=AValues.Color;
  AElement.BorderColor:=AValues.BorderColor;
  AElement.TextColor:=AValues.TextColor;
  Result:=True;
  Changed(Before, AGroup, AElement.ID);
end;

function TGuiDesignerSurface.TrySetElementBounds(AElement: TGuiDesignerElement; const ABounds: TGuiRect): Boolean;
var Before: TGuiDesignerModel;
begin
  Result:=False;
  GuiValidateDesignerBounds(ABounds);
  if FReadOnly OR (FModel.IndexOf(AElement) < 0) then Exit;
  if AElement.Locked OR SameRect(AElement.Bounds, ABounds) OR NOT CanUseBounds(AElement, ABounds, FModel) then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  AElement.Bounds:=ABounds;
  Result:=True;
  Changed(Before);
end;

procedure TGuiDesignerSurface.MoveSelected(DX, DY: TGuiFloat);
begin
  if IsNan(DX) OR IsNan(DY) OR IsInfinite(DX) OR IsInfinite(DY) OR
    (Abs(DX) > 1000000) OR (Abs(DY) > 1000000) then raise EArgumentException.Create('Invalid designer displacement');
  if FReadOnly then Exit;
  CancelEdit;
  FStartWorld:=GuiPoint(0, 0);
  BeginGesture(dopMove);
  UpdateGesture(WorldToScreen(GuiPoint(DX, DY)), [gemAlt]);
  CommitGesture;
end;

procedure TGuiDesignerSurface.DeleteSelected;
var I: Integer;
    Before: TGuiDesignerModel;
begin
  if FReadOnly then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  for I:=FModel.Count - 1 downto 0 do
    if FModel[I].Selected AND FModel[I].Visible AND NOT FModel[I].Locked then FModel.Delete(FModel[I]);
  if Before.Count <> FModel.Count then Changed(Before) else Before.Free;
end;

procedure TGuiDesignerSurface.CopySelected;
var I: Integer;
begin
  FClipboard.Clear;
  for I:=0 to FModel.Count - 1 do
    if FModel[I].Visible AND FModel[I].Selected then FClipboard.Duplicate(FModel[I]);
end;

procedure TGuiDesignerSurface.CutSelected;
begin
  if FReadOnly then Exit;
  CopySelected;
  DeleteSelected;
end;

procedure TGuiDesignerSurface.Paste;
var Candidate, Before: TGuiDesignerModel;
    Element: TGuiDesignerElement;
    Rect: TGuiRect;
    I, First: Integer;
    Valid: Boolean;
begin
  if FReadOnly OR (FClipboard.Count = 0) then Exit;
  CancelEdit;
  Candidate:=FModel.Clone;
  try
    First:=Candidate.Count;
    for I:=0 to Candidate.Count - 1 do Candidate[I].Selected:=False;
    for I:=0 to FClipboard.Count - 1 do
    begin
      Element:=Candidate.Duplicate(FClipboard[I]);
      Rect:=Element.Bounds;
      Rect.Left:=Rect.Left + FGridSize;
      Rect.Top:=Rect.Top + FGridSize;
      if (Rect.Left > 1000000) OR (Rect.Top > 1000000) then Exit;
      Element.Bounds:=Rect;
      Element.Selected:=True;
    end;
    Valid:=True;
    for I:=First to Candidate.Count - 1 do
      if NOT CanUseBounds(Candidate[I], Candidate[I].Bounds, Candidate) then Valid:=False;
    if NOT Valid then Exit;
    Before:=FModel.Clone;
    FModel.Assign(Candidate);
  finally
    Candidate.Free;
  end;
  Changed(Before);
end;

procedure TGuiDesignerSurface.SetZIndex(AElement: TGuiDesignerElement; AIndex: Integer);
var Before: TGuiDesignerModel;
begin
  if FReadOnly OR (FModel.IndexOf(AElement) < 0) then Exit;
  if AElement.Locked OR (AElement.ZIndex = EnsureRange(AIndex, 0, FModel.Count - 1)) then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  FModel.SetZIndex(AElement, AIndex);
  Changed(Before);
end;

procedure TGuiDesignerSurface.ReorderSelected(AMode: Integer);
var Before: TGuiDesignerModel;
    I, Index, Target: Integer;
    Element: TGuiDesignerElement;
    Modified: Boolean;
begin
  if FReadOnly then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  Modified:=False;
  for I:=0 to Before.Count - 1 do
  begin
    Index:=I;
    if AMode IN [1, 2] then Index:=Before.Count - 1 - I;
    Element:=FModel.FindElement(Before[Index].ID);
    if NOT Element.Selected OR NOT Element.Visible OR Element.Locked then Continue;
    Target:=Element.ZIndex;
    case AMode of
      0: Target:=FModel.Count - 1;
      1: Target:=0;
      2: if (Target < FModel.Count - 1) AND NOT FModel[Target + 1].Selected then Inc(Target);
      3: if (Target > 0) AND NOT FModel[Target - 1].Selected then Dec(Target);
    end;
    Modified:=Modified OR (Target <> Element.ZIndex);
    FModel.SetZIndex(Element, Target);
  end;
  if Modified then Changed(Before) else Before.Free;
end;

procedure TGuiDesignerSurface.BringSelectedToFront;
begin
  ReorderSelected(0);
end;

procedure TGuiDesignerSurface.SendSelectedToBack;
begin
  ReorderSelected(1);
end;

procedure TGuiDesignerSurface.BringSelectedForward;
begin
  ReorderSelected(2);
end;

procedure TGuiDesignerSurface.SendSelectedBackward;
begin
  ReorderSelected(3);
end;

procedure TGuiDesignerSurface.SetSelectedState(AState: Integer; AValue: Boolean; AElement: TGuiDesignerElement);
var Before: TGuiDesignerModel;
    I: Integer;
    Modified: Boolean;
    Element: TGuiDesignerElement;
begin
  if FReadOnly then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  Modified:=False;
  for I:=0 to FModel.Count - 1 do
  begin
    Element:=FModel[I];
    if Assigned(AElement) then
    begin
      if Element <> AElement then Continue;
    end else
    if (AState <> 3) AND NOT Element.Selected then Continue;
    case AState of
      0:
      begin
        Modified:=Modified OR (Element.Locked <> AValue);
        Element.Locked:=AValue;
      end;
      1, 3:
      begin
        Modified:=Modified OR (Element.Visible <> AValue);
        Element.Visible:=AValue;
      end;
      2:
      begin
        Modified:=Modified OR (Element.PreventOverlap <> AValue);
        Element.PreventOverlap:=AValue;
      end;
    end;
  end;
  if Modified then Changed(Before) else Before.Free;
end;

procedure TGuiDesignerSurface.RenameElement(AElement: TGuiDesignerElement; const AName: String);
var Before: TGuiDesignerModel;
begin
  if FReadOnly OR (FModel.IndexOf(AElement) < 0) OR AElement.Locked OR (AElement.Name = AName) then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  AElement.Name:=AName;
  Changed(Before);
end;

procedure TGuiDesignerSurface.SetElementLocked(AElement: TGuiDesignerElement; AValue: Boolean);
begin
  if Model.IndexOf(AElement) >= 0 then SetSelectedState(0, AValue, AElement);
end;

procedure TGuiDesignerSurface.SetElementVisible(AElement: TGuiDesignerElement; AValue: Boolean);
begin
  if Model.IndexOf(AElement) >= 0 then SetSelectedState(1, AValue, AElement);
end;

procedure TGuiDesignerSurface.SetSelectedLocked(AValue: Boolean);
begin
  SetSelectedState(0, AValue);
end;

procedure TGuiDesignerSurface.SetSelectedVisible(AValue: Boolean);
begin
  SetSelectedState(1, AValue);
end;

procedure TGuiDesignerSurface.SetSelectedPreventOverlap(AValue: Boolean);
begin
  SetSelectedState(2, AValue);
end;

procedure TGuiDesignerSurface.ShowAllElements;
begin
  SetSelectedState(3, True);
end;

procedure TGuiDesignerSurface.ClearHistory;
begin
  FEditGroup:=0;
  FUndo.Clear;
  FRedo.Clear;
end;

procedure TGuiDesignerSurface.Undo;
var Snapshot: TGuiDesignerModel;
begin
  if FReadOnly OR NOT CanUndo then Exit;
  FEditGroup:=0;
  CancelEdit;
  Snapshot:=FModel.Clone;
  try
    FModel.Assign(FUndo.Last);
  except
    Snapshot.Free;
    raise;
  end;
  FRedo.Add(Snapshot);
  FUndo.Delete(FUndo.Count - 1);
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiDesignerSurface.Redo;
var Snapshot: TGuiDesignerModel;
begin
  if FReadOnly OR NOT CanRedo then Exit;
  FEditGroup:=0;
  CancelEdit;
  Snapshot:=FModel.Clone;
  try
    FModel.Assign(FRedo.Last);
  except
    Snapshot.Free;
    raise;
  end;
  FUndo.Add(Snapshot);
  FRedo.Delete(FRedo.Count - 1);
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiDesignerSurface.SaveToFile(const AFileName: String);
var Stream: TFileStream;
begin
  Stream:=TFileStream.Create(AFileName, fmCreate);
  try
    FModel.SaveToStream(Stream);
  finally
    Stream.Free;
  end;
end;

procedure TGuiDesignerSurface.LoadFromFile(const AFileName: String);
var Stream: TFileStream;
    Model: TGuiDesignerModel;
begin
  if Editing then raise EInvalidOperation.Create('Cancel the designer gesture before loading');
  Stream:=TFileStream.Create(AFileName, fmOpenRead OR fmShareDenyWrite);
  Model:=TGuiDesignerModel.Create;
  try
    Model.LoadFromStream(Stream);
    AssignModel(Model);
  finally
    Model.Free;
    Stream.Free;
  end;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiDesignerSurface.DrawMedia(ACanvas: TGuiCanvas; const ADrawable: TGuiDrawable; const ARect: TGuiRect;
  AMode: TGuiDesignerImageMode; AOpacity: TGuiFloat);
var Rect, Clip: TGuiRect;
    Width, Height, Scale, X, Y: TGuiFloat;
    I, J, NX, NY: Integer;
begin
  if (ADrawable.Kind = gdkNone) OR (ARect.Width <= 0) OR (ARect.Height <= 0) then Exit;
  Rect:=ARect;
  Width:=ADrawable.SourceRect.Width;
  Height:=ADrawable.SourceRect.Height;
  if (Width > 0) AND (Height > 0) AND (AMode <> gdiStretch) then
  begin
    Scale:=FZoom;
    if AMode = gdiContain then Scale:=Min(ARect.Width / Width, ARect.Height / Height);
    Rect.Width:=Width * Scale;
    Rect.Height:=Height * Scale;
    Rect.Left:=ARect.Left + (ARect.Width - Rect.Width) / 2;
    Rect.Top:=ARect.Top + (ARect.Height - Rect.Height) / 2;
  end;
  ACanvas.PushClipRect(ARect);
  try
    if (AMode = gdiTile) AND (Width * FZoom >= 2) AND (Height * FZoom >= 2) then
    begin
      Clip:=IntersectRects(ARect, AbsoluteBounds);
      Rect.Width:=Width * FZoom;
      Rect.Height:=Height * FZoom;
      X:=ARect.Left + Floor((Clip.Left - ARect.Left) / Rect.Width) * Rect.Width;
      Y:=ARect.Top + Floor((Clip.Top - ARect.Top) / Rect.Height) * Rect.Height;
      NX:=Min(512, Max(0, Ceil((Clip.Left + Clip.Width - X) / Rect.Width)));
      NY:=Min(512, Max(0, Ceil((Clip.Top + Clip.Height - Y) / Rect.Height)));
      if NX * NY <= 4096 then
        for J:=0 to NY - 1 do
          for I:=0 to NX - 1 do
          begin
            Rect.Left:=X + I * Rect.Width;
            Rect.Top:=Y + J * Rect.Height;
            ACanvas.DrawDrawableOpacity(ADrawable, Rect, AOpacity);
          end
      else ACanvas.DrawDrawableOpacity(ADrawable, ARect, AOpacity);
    end else
      ACanvas.DrawDrawableOpacity(ADrawable, Rect, AOpacity);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiDesignerSurface.PaintElement(ACanvas: TGuiCanvas; AElement: TGuiDesignerElement; const ARect: TGuiRect);
var SavedFont: String;
    Opacity: TGuiFloat;
begin
  Opacity:=AElement.Opacity;
  if NOT Enabled then Opacity:=Opacity * 0.45;
  if AElement.Kind <> gdeText then
  begin
    ACanvas.FillRect(ARect, WithOpacity(AElement.Color, Opacity));
    DrawMedia(ACanvas, AElement.Drawable, ARect, AElement.ImageMode, Opacity);
    if AElement.BorderColor.A > 0 then ACanvas.DrawBorder(ARect, 1, WithOpacity(AElement.BorderColor, Opacity));
  end;
  if AElement.Kind <> gdeImage then
  begin
    SavedFont:=ACanvas.FontName;
    ACanvas.PushClipRect(ARect);
    try
      ACanvas.FontName:=FontName;
      if AElement.FontName <> '' then ACanvas.FontName:=AElement.FontName;
      ACanvas.DrawText(AElement.DisplayText, GuiInflateRect(ARect, GuiBoxLTRB(Min(5, ARect.Width / 2), 0,
        Min(5, ARect.Width / 2), 0)),
        WithOpacity(AElement.TextColor, Opacity), ghtaLeft, gvtaCenter);
    finally
      ACanvas.FontName:=SavedFont;
      ACanvas.PopClipRect;
    end;
  end;
end;

procedure TGuiDesignerSurface.PaintGrid(ACanvas: TGuiCanvas; const AClip: TGuiRect);
var Step, X, Y: TGuiFloat;
    I, J, NX, NY: Integer;
    Origin: TGuiPoint;
    Color: TGuiColor;
begin
  if NOT FShowGrid then Exit;
  Step:=FGridSize * FZoom;
  while Step < 16 do Step:=Step * 2;
  Origin:=WorldToScreen(GuiPoint(0, 0));
  X:=Origin.X + Ceil((AClip.Left - Origin.X) / Step) * Step;
  Y:=Origin.Y + Ceil((AClip.Top - Origin.Y) / Step) * Step;
  NX:=Min(256, Max(0, Ceil(AClip.Width / Step)));
  NY:=Min(256, Max(0, Ceil(AClip.Height / Step)));
  Color:=GuiMixColor(FSurfaceColor, Style.TextColor, 0.18);
  for J:=0 to NY - 1 do
    for I:=0 to NX - 1 do ACanvas.FillRect(GuiRect(Floor(X + I * Step), Floor(Y + J * Step), 1, 1), Color);
end;

procedure TGuiDesignerSurface.PaintSelection(ACanvas: TGuiCanvas; AElement: TGuiDesignerElement);
var Part: TGuiDesignerHitPart;
    Rect: TGuiRect;
    Color: TGuiColor;
begin
  Rect:=WorldRectToScreen(AElement.Bounds);
  Color:=FSelectionColor;
  if AElement.Locked OR FReadOnly OR NOT Enabled then Color:=Style.DisabledTextColor;
  ACanvas.DrawBorder(Rect, 1, Color);
  if AElement.Locked OR FReadOnly OR NOT Enabled then Exit;
  for Part:=gdhTopLeft to gdhLeft do
  begin
    Rect:=HandleRect(AElement, Part);
    ACanvas.FillRect(Rect, FSurfaceColor);
    ACanvas.DrawBorder(Rect, 1, Color);
  end;
end;

procedure TGuiDesignerSurface.PaintGuides(ACanvas: TGuiCanvas);
var I: Integer;
    Rect, LabelRect: TGuiRect;
    LabelPoint: TGuiPoint;
  procedure Draw(AOrientation: TGuiOrientation; APosition: TGuiFloat; const AColor: TGuiColor);
  var Point: TGuiPoint;
  begin
    Point:=WorldToScreen(GuiPoint(APosition, APosition));
    if AOrientation = goHorizontal then
    begin
      if (Point.Y >= Rect.Top) AND (Point.Y < Rect.Top + Rect.Height) then
        ACanvas.FillRect(GuiRect(Rect.Left, Floor(Point.Y), Rect.Width, 1), AColor);
    end else
    if (Point.X >= Rect.Left) AND (Point.X < Rect.Left + Rect.Width) then
      ACanvas.FillRect(GuiRect(Floor(Point.X), Rect.Top, 1, Rect.Height), AColor);
  end;
begin
  if NOT FShowGuides then Exit;
  Rect:=CanvasRect;
  for I:=0 to FModel.GuideCount - 1 do
    if (FOperation <> dopGuide) OR (FDraggedGuide <> I) then
      Draw(FModel.Guides[I].Orientation, FModel.Guides[I].Position, WithOpacity(FGuideColor, 0.72));
  if FOperation = dopGuide then
  begin
    Draw(FGuideOrientation, FPreviewPosition, FGuideColor);
    if (Rect.Width >= 76) AND (Rect.Height >= 25) then
    begin
      LabelPoint:=WorldToScreen(GuiPoint(FPreviewPosition, FPreviewPosition));
      LabelRect:=GuiRect(Rect.Left + 4, Rect.Top + 4, 70, 20);
      if FGuideOrientation = goHorizontal then LabelRect.Top:=EnsureRange(LabelPoint.Y + 4, Rect.Top + 2, Rect.Top + Rect.Height - 22)
      else LabelRect.Left:=EnsureRange(LabelPoint.X + 4, Rect.Left + 2, Rect.Left + Rect.Width - 72);
      ACanvas.FillRoundedRect(LabelRect, 3, Style.BackgroundColor);
      ACanvas.DrawRoundedBorder(LabelRect, 3, 1, FGuideColor);
      DrawControlText(ACanvas, FloatToStrF(FPreviewPosition, ffGeneral, 8, 2), LabelRect, Style.TextColor, ghtaCenter, gvtaCenter);
    end;
  end;
end;

procedure TGuiDesignerSurface.PaintRulers(ACanvas: TGuiCanvas);
var Rect, Outer: TGuiRect;
    Division: Int64;
    Origin: TGuiPoint;
  procedure DrawScale(const ABand: TGuiRect; AHorizontal: Boolean);
  var Start, Span, Zero, Pixel, TickLength: TGuiFloat;
      First, Last, Tick: Int64;
      PixelStep: Double;
      Major: Boolean;
      LabelRect: TGuiRect;
      LabelText: String;
  begin
    if (ABand.Width <= 0) OR (ABand.Height <= 0) then Exit;
    ACanvas.FillRect(ABand, Style.BackgroundColor);
    ACanvas.PushClipRect(ABand);
    try
      if AHorizontal then
      begin
        Start:=ABand.Left;
        Span:=ABand.Width;
        Zero:=Origin.X;
      end else
      begin
        Start:=ABand.Top;
        Span:=ABand.Height;
        Zero:=Origin.Y;
      end;
      PixelStep:=Division * FZoom;
      First:=Floor((Start - Zero) / PixelStep);
      Last:=Ceil((Start + Span - Zero) / PixelStep);
      for Tick:=First to Last do
      begin
        Pixel:=Round(Zero + Tick * PixelStep);
        Major:=Tick MOD 5 = 0;
        if Major then TickLength:=7 else TickLength:=3;
        if AHorizontal then
        begin
          ACanvas.FillRect(GuiRect(Pixel, Rect.Top - TickLength, 1, TickLength), Style.DisabledTextColor);
          LabelRect:=GuiRect(Pixel + 3, ABand.Top, Division * FZoom * 5 - 4, ABand.Height - 5);
        end else
        begin
          ACanvas.FillRect(GuiRect(Rect.Left - TickLength, Pixel, TickLength, 1), Style.DisabledTextColor);
          LabelRect:=GuiRect(ABand.Left + 1, Pixel - 9, ABand.Width - 9, 18);
        end;
        if Major AND (Pixel >= Start) then
        begin
          LabelText:=IntToStr(Tick * Division);
          if AHorizontal AND (LabelRect.Left + ACanvas.MeasureText(LabelText).Width > Start + Span) then Continue;
          if AHorizontal then DrawControlText(ACanvas, LabelText, LabelRect, Style.TextColor, ghtaLeft, gvtaCenter)
          else DrawControlText(ACanvas, LabelText, LabelRect, Style.TextColor, ghtaRight, gvtaCenter);
        end;
      end;
    finally
      ACanvas.PopClipRect;
    end;
  end;
begin
  if NOT FShowRulers then Exit;
  Outer:=AbsoluteBounds;
  Rect:=CanvasRect;
  Origin:=WorldToScreen(GuiPoint(0, 0));
  Division:=1;
  while Division * FZoom < 14 do
    if Division * FZoom >= 7 then Division:=Division * 2
    else if Division * FZoom >= 2.8 then Division:=Division * 5
    else Division:=Division * 10;
  DrawScale(GuiRect(Rect.Left, Outer.Top, Rect.Width, Rect.Top - Outer.Top), True);
  DrawScale(GuiRect(Outer.Left, Rect.Top, Rect.Left - Outer.Left, Rect.Height), False);
  ACanvas.FillRect(GuiRect(Outer.Left, Outer.Top, Rect.Left - Outer.Left, Rect.Top - Outer.Top), Style.BackgroundColor);
  ACanvas.FillRect(GuiRect(Outer.Left, Rect.Top - 1, Outer.Width, 1), Style.BorderColor);
  ACanvas.FillRect(GuiRect(Rect.Left - 1, Outer.Top, 1, Outer.Height), Style.BorderColor);
end;

procedure TGuiDesignerSurface.PaintSelf(ACanvas: TGuiCanvas);
var Guard: TEventGuard;
    Model: TGuiDesignerModel;
    Element: TGuiDesignerElement;
    Rect, Clip, ElementRect: TGuiRect;
    Point: TGuiPoint;
    I: Integer;
    ID: Int64;
    Handled: Boolean;
begin
  if (Bounds.Width <= 0) OR (Bounds.Height <= 0) then Exit;
  Guard.FPrevious:=FGuard;
  Guard.FAlive:=True;
  FGuard:=@Guard;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.FillRect(AbsoluteBounds, Style.BackgroundColor);
    Rect:=SurfaceRect;
    Clip:=IntersectRects(Rect, CanvasRect);
    ACanvas.FillRect(GuiRect(Rect.Left + 3, Rect.Top + 3, Rect.Width, Rect.Height), GuiColor(0, 0, 0, 65));
    ACanvas.FillRect(Rect, FSurfaceColor);
    ACanvas.PushClipRect(Clip);
    try
      DrawMedia(ACanvas, FBackground, Rect, FBackgroundMode, 1);
      PaintGrid(ACanvas, Clip);
      Model:=ActiveModel;
      I:=0;
      while I < Model.Count do
      begin
        Element:=Model[I];
        ElementRect:=WorldRectToScreen(Element.Bounds);
        if Element.Visible AND Overlaps(ElementRect, Clip) then
        begin
          Handled:=False;
          ID:=Element.ID;
          if Assigned(FOnPaintElement) then FOnPaintElement(Self, ACanvas, Element, ElementRect, Handled);
          if NOT Guard.FAlive then Exit;
          if (Model <> ActiveModel) OR (Model.FindElement(ID) <> Element) then Exit;
          if NOT Handled then PaintElement(ACanvas, Element, ElementRect);
          if NOT Guard.FAlive then Exit;
          if (Model <> ActiveModel) OR (Model.FindElement(ID) <> Element) then Exit;
        end;
        Inc(I);
      end;
      if FGuideX then
      begin
        Point:=WorldToScreen(FGuidePosition);
        ACanvas.FillRect(GuiRect(Floor(Point.X), Clip.Top, 1, Clip.Height), WithOpacity(FSelectionColor, 0.6));
      end;
      if FGuideY then
      begin
        Point:=WorldToScreen(FGuidePosition);
        ACanvas.FillRect(GuiRect(Clip.Left, Floor(Point.Y), Clip.Width, 1), WithOpacity(FSelectionColor, 0.6));
      end;
    finally
      ACanvas.PopClipRect;
    end;
    ACanvas.DrawBorder(Rect, 1, Style.BorderColor);
    Model:=ActiveModel;
    for I:=0 to Model.Count - 1 do
      if Model[I].Selected AND Model[I].Visible AND Overlaps(WorldRectToScreen(Model[I].Bounds), Clip) then
        PaintSelection(ACanvas, Model[I]);
    if FOperation = dopMarquee then
    begin
      ElementRect:=WorldRectToScreen(GuiRect(Min(FStartWorld.X, FCurrentWorld.X), Min(FStartWorld.Y, FCurrentWorld.Y),
        Abs(FCurrentWorld.X - FStartWorld.X), Abs(FCurrentWorld.Y - FStartWorld.Y)));
      ACanvas.FillRect(ElementRect, WithOpacity(FSelectionColor, 0.12));
      ACanvas.DrawBorder(ElementRect, 1, FSelectionColor);
    end;
    PaintGuides(ACanvas);
    PaintRulers(ACanvas);
    ACanvas.DrawBorder(AbsoluteBounds, 1, Style.BorderColor);
    if Focused AND FocusVisible AND ShowFocus then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
  finally
    ACanvas.PopClipRect;
    if Guard.FAlive then FGuard:=Guard.FPrevious;
  end;
end;

end.
