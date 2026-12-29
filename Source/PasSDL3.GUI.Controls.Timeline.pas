unit PasSDL3.GUI.Controls.Timeline;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Core,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Timeline.Model;

type
  TGuiTimelineItem = PasSDL3.GUI.Timeline.Model.TGuiTimelineItem;
  TGuiTimelineTrack = PasSDL3.GUI.Timeline.Model.TGuiTimelineTrack;
  TGuiTimelineModel = PasSDL3.GUI.Timeline.Model.TGuiTimelineModel;
  TGuiTimelineTime = PasSDL3.GUI.Timeline.Model.TGuiTimelineTime;
  TGuiTimelineTrackKind = PasSDL3.GUI.Timeline.Model.TGuiTimelineTrackKind;
  TGuiTimelineRulerFormat = PasSDL3.GUI.Timeline.Model.TGuiTimelineRulerFormat;
  TGuiTimelineThumbnailMode = PasSDL3.GUI.Timeline.Model.TGuiTimelineThumbnailMode;
  TGuiTimelineHitPart = (gthNone, gthRuler, gthPlayhead, gthHeader, gthLane, gthItem, gthLeftEdge, gthRightEdge,
    gthHorizontalScroll, gthVerticalScroll, gthTrackResize);
  TGuiTimelineHit = record
  private
    FPart: TGuiTimelineHitPart;
    FTrackIndex: Integer;
    FItem: TGuiTimelineItem;
    FTime: TGuiTimelineTime;
  public
    property Part: TGuiTimelineHitPart read FPart write FPart;
    property TrackIndex: Integer read FTrackIndex write FTrackIndex;
    property Item: TGuiTimelineItem read FItem write FItem;
    property Time: TGuiTimelineTime read FTime write FTime;
  end;
  TGuiTimelineItemEvent = procedure(Sender: TGuiControl; AItem: TGuiTimelineItem) of object;

  TGuiTimelineReorderEvent = procedure(Sender: TGuiControl; AItem, ABefore: TGuiTimelineItem) of object;

  TGuiTimeline = class(TGuiControl)
  private type
    TOperation = (opNone, opMove, opLeft, opRight, opScrub, opPan, opScrollX, opScrollY, opTrackResize);
    PEventGuard = ^TEventGuard;
    TEventGuard = record
      FPrevious: PEventGuard;
      FAlive: Boolean;
    end;
  private
    FModel: TGuiTimelineModel;
    FUndo, FRedo: TObjectList<TGuiTimelineModel>;
    FClipboard: TGuiTimelineModel;
    FClipboardTrackIDs: array of Int64;
    FGuard: PEventGuard;
    FPlayhead: TGuiTimelineTime;
    FPixelsPerSecond, FScrollX, FScrollY: Double;
    FHeaderWidth, FRulerHeight: TGuiFloat;
    FSnapEnabled, FReadOnly, FAutoHideScrollBars, FShowFrame: Boolean;
    FSnapInterval: TGuiTimelineTime;
    FRulerFormat: TGuiTimelineRulerFormat;
    FThumbnailMode: TGuiTimelineThumbnailMode;
    FPlayheadColor, FSelectionColor: TGuiColor;
    FTimeFontName: String;
    FOperation: TOperation;
    FDragID: Int64;
    FResizeTrackID: Int64;
    FOriginalHeight, FResizeHeight: TGuiFloat;
    FOriginalTrack, FPreviewTrack: Integer;
    FOriginalStart, FOriginalDuration, FPreviewStart, FPreviewDuration: TGuiTimelineTime;
    FStartMouse: TGuiPoint;
    FStartScrollX, FStartScrollY: Double;
    FOnChange, FOnSelectionChanged, FOnPlayheadChanged: TGuiNotifyEvent;
    FOnItemDblClick: TGuiTimelineItemEvent;
    FOnReorder: TGuiTimelineReorderEvent;
    FInsertTrack: Integer;
    FInsertTime: TGuiTimelineTime;
    FShowTrackButtons, FAllowTrackResize: Boolean;
    function GetReordering: Boolean;
    procedure SetDuration(AValue: TGuiTimelineTime);
    function GetDuration: TGuiTimelineTime;
    procedure SetPlayhead(AValue: TGuiTimelineTime);
    procedure SetPixelsPerSecond(AValue: Double);
    procedure SetScrollX(AValue: Double);
    procedure SetScrollY(AValue: Double);
    procedure SetHeaderWidth(AValue: TGuiFloat);
    procedure SetRulerHeight(AValue: TGuiFloat);
    procedure SetSnapInterval(AValue: TGuiTimelineTime);
    procedure SetReadOnly(AValue: Boolean);
    function GetEditing: Boolean;
    function GetCanUndo: Boolean;
    function GetCanRedo: Boolean;
    function GetSelectedCount: Integer;
    function TrackHeight(AIndex: Integer): TGuiFloat;
    function TrackResizeAt(const APoint: TGuiPoint): Integer;
    function ResizeTrack: TGuiTimelineTrack;
    function ContentHeight: Double;
    function ContentWidth: Double;
    function HorizontalTrack: TGuiRect;
    function VerticalTrack: TGuiRect;
    function ScrollThumb(AHorizontal: Boolean): TGuiRect;
    procedure ClampScroll;
    procedure ClearSelectionInternal;
    procedure Changed(ABefore: TGuiTimelineModel);
    function Fits(AItem: TGuiTimelineItem; ATrack: Integer; AStart, ADuration: TGuiTimelineTime): Boolean;
    function NearestSpace(AItem: TGuiTimelineItem; ATrack: Integer; ADesired: TGuiTimelineTime;
      out AStart: TGuiTimelineTime): Boolean;
    function Snap(AValue: TGuiTimelineTime; ATrack: Integer; AIgnore: TGuiTimelineItem;
      ALength: TGuiTimelineTime = 0): TGuiTimelineTime;
    procedure UpdateDrag(const APoint: TGuiPoint; ANoSnap: Boolean);
    procedure HandlePointer(var AEvent: TGuiEvent);
    procedure HandleKey(var AEvent: TGuiEvent);
    procedure PaintRuler(ACanvas: TGuiCanvas);
    function HeaderButtonRect(ATrack: TGuiTimelineTrack; const AHeader: TGuiRect; ALock: Boolean): TGuiRect;
    procedure PaintTrackHeader(ACanvas: TGuiCanvas; ATrack: TGuiTimelineTrack; const AHeader: TGuiRect; ANumber: Integer);
    procedure PaintTracks(ACanvas: TGuiCanvas);
    procedure PaintClip(ACanvas: TGuiCanvas; AItem: TGuiTimelineItem; const ARect: TGuiRect; AMuted: Boolean; ACaptionInset: TGuiFloat);
  protected
    function CanTrimItem(AItem: TGuiTimelineItem): Boolean; virtual;
    procedure SetOverlayScrollBars(AValue: Boolean); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function SuppressReleaseClick: Boolean; override;
    function AddTrack(const ACaption: String; AKind: TGuiTimelineTrackKind = gtkGeneric): TGuiTimelineTrack;
    function AddSubTrack(AParent: TGuiTimelineTrack; const ACaption: String; AKind: TGuiTimelineTrackKind = gtkEffect): TGuiTimelineTrack;
    function AddItem(ATrack: TGuiTimelineTrack; const ACaption: String; AStart, ADuration: TGuiTimelineTime): TGuiTimelineItem;
    procedure AssignModel(ASource: TGuiTimelineModel);
    function TimeToX(ATime: TGuiTimelineTime): TGuiFloat;
    function XToTime(AX: TGuiFloat): TGuiTimelineTime;
    function TrackToY(AIndex: Integer): TGuiFloat;
    function YToTrack(AY: TGuiFloat): Integer;
    function LaneRect: TGuiRect;
    function ItemRect(AItem: TGuiTimelineItem; ATrack: Integer): TGuiRect;
    function HitTestTimeline(const APoint: TGuiPoint): TGuiTimelineHit;
    function RulerInterval: TGuiTimelineTime;
    function FormatTime(ATime: TGuiTimelineTime): String;
    function FormatPosition(ATime: TGuiTimelineTime): String;
    procedure ZoomAt(AFactor: Double; AX: TGuiFloat);
    procedure ZoomToFit;
    procedure ScrollToTime(ATime: TGuiTimelineTime);
    procedure ClearSelection;
    procedure SelectAll;
    procedure DeleteSelected;
    procedure CopySelected;
    procedure CutSelected;
    procedure Paste;
    function TryMoveItem(AItem: TGuiTimelineItem; ATrack: Integer; AStart: TGuiTimelineTime): Boolean;
    function TryTrimItem(AItem: TGuiTimelineItem; AStart, ADuration: TGuiTimelineTime): Boolean;
    procedure SetTrackLocked(ATrack: TGuiTimelineTrack; AValue: Boolean);
    procedure SetTrackMuted(ATrack: TGuiTimelineTrack; AValue: Boolean);
    procedure SetTrackVisible(ATrack: TGuiTimelineTrack; AValue: Boolean);
    procedure SetSubTracksExpanded(ATrack: TGuiTimelineTrack; AValue: Boolean);
    procedure SetTrackHeight(ATrack: TGuiTimelineTrack; AValue: TGuiFloat);
    procedure SetItemLocked(AItem: TGuiTimelineItem; AValue: Boolean);
    // ABefore is the next clip in time order, or nil for append.
    function PreviewInsertion(ATrack: Integer; const APoint: TGuiPoint; out ABefore: TGuiTimelineItem): Boolean;
    procedure ClearInsertion;
    procedure CancelEdit;
    procedure ClearHistory;
    procedure Undo;
    procedure Redo;
    procedure SaveToFile(const AFileName: String);
    procedure LoadFromFile(const AFileName: String);
    property Model: TGuiTimelineModel read FModel;
    property Duration: TGuiTimelineTime read GetDuration write SetDuration;
    property PlayheadTime: TGuiTimelineTime read FPlayhead write SetPlayhead;
    property PixelsPerSecond: Double read FPixelsPerSecond write SetPixelsPerSecond;
    property ScrollX: Double read FScrollX write SetScrollX;
    property ScrollY: Double read FScrollY write SetScrollY;
    property TrackHeaderWidth: TGuiFloat read FHeaderWidth write SetHeaderWidth;
    property RulerHeight: TGuiFloat read FRulerHeight write SetRulerHeight;
    property AutoHideScrollBars: Boolean read FAutoHideScrollBars write FAutoHideScrollBars;
    property ShowFrame: Boolean read FShowFrame write FShowFrame;
    property SnapEnabled: Boolean read FSnapEnabled write FSnapEnabled;
    property SnapInterval: TGuiTimelineTime read FSnapInterval write SetSnapInterval;
    property RulerFormat: TGuiTimelineRulerFormat read FRulerFormat write FRulerFormat;
    property ThumbnailMode: TGuiTimelineThumbnailMode read FThumbnailMode write FThumbnailMode;
    property PlayheadColor: TGuiColor read FPlayheadColor write FPlayheadColor;
    property SelectionColor: TGuiColor read FSelectionColor write FSelectionColor;
    property TimeFontName: String read FTimeFontName write FTimeFontName;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property Editing: Boolean read GetEditing;
    property CanUndo: Boolean read GetCanUndo;
    property CanRedo: Boolean read GetCanRedo;
    property SelectedCount: Integer read GetSelectedCount;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnSelectionChanged: TGuiNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
    property OnPlayheadChanged: TGuiNotifyEvent read FOnPlayheadChanged write FOnPlayheadChanged;
    property ShowTrackButtons: Boolean read FShowTrackButtons write FShowTrackButtons;
    property AllowTrackResize: Boolean read FAllowTrackResize write FAllowTrackResize;
    property Reordering: Boolean read GetReordering;
    property InsertionTrack: Integer read FInsertTrack;
    property InsertionTime: TGuiTimelineTime read FInsertTime;
    // When assigned, the owner commits a same-track reorder instead of a free move.
    property OnReorder: TGuiTimelineReorderEvent read FOnReorder write FOnReorder;
    property OnItemDblClick: TGuiTimelineItemEvent read FOnItemDblClick write FOnItemDblClick;
  end;

const
  gtkGeneric = PasSDL3.GUI.Timeline.Model.gtkGeneric;
  gtkVideo = PasSDL3.GUI.Timeline.Model.gtkVideo;
  gtkAudio = PasSDL3.GUI.Timeline.Model.gtkAudio;
  gtkOverlay = PasSDL3.GUI.Timeline.Model.gtkOverlay;
  gtkSubtitle = PasSDL3.GUI.Timeline.Model.gtkSubtitle;
  gtkEffect = PasSDL3.GUI.Timeline.Model.gtkEffect;
  gtkAutomation = PasSDL3.GUI.Timeline.Model.gtkAutomation;
  grfMinutes = PasSDL3.GUI.Timeline.Model.grfMinutes;
  grfClock = PasSDL3.GUI.Timeline.Model.grfClock;
  gtmNone = PasSDL3.GUI.Timeline.Model.gtmNone;
  gtmLeft = PasSDL3.GUI.Timeline.Model.gtmLeft;
  gtmFit = PasSDL3.GUI.Timeline.Model.gtmFit;
  gtmStretch = PasSDL3.GUI.Timeline.Model.gtmStretch;
  gtmTile = PasSDL3.GUI.Timeline.Model.gtmTile;

implementation

function GuiIntersectRect(const A, B: TGuiRect): TGuiRect;
begin
  Result:=GuiRect(Max(A.Left, B.Left), Max(A.Top, B.Top), 0, 0);
  Result.Width:=Max(0, Min(A.Left + A.Width, B.Left + B.Width) - Result.Left);
  Result.Height:=Max(0, Min(A.Top + A.Height, B.Top + B.Height) - Result.Top);
end;

constructor TGuiTimeline.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 800, 400);
  CanFocus:=True;
  TabStop:=True;
  FModel:=TGuiTimelineModel.Create;
  FUndo:=TObjectList<TGuiTimelineModel>.Create(True);
  FRedo:=TObjectList<TGuiTimelineModel>.Create(True);
  FClipboard:=TGuiTimelineModel.Create;
  FPixelsPerSecond:=80;
  FHeaderWidth:=150;
  FRulerHeight:=32;
  FSnapEnabled:=True;
  FShowFrame:=True;
  FShowTrackButtons:=True;
  FAllowTrackResize:=True;
  ClearInsertion;
  FSnapInterval:=100;
  FThumbnailMode:=gtmLeft;
  FPlayheadColor:=GuiColor(229, 80, 69);
  FSelectionColor:=GuiColor(255, 100, 73);
end;

destructor TGuiTimeline.Destroy;
var Guard: PEventGuard;
begin
  Guard:=FGuard;
  while Guard <> nil do
  begin
    Guard^.FAlive:=False;
    Guard:=Guard^.FPrevious;
  end;
  CancelEdit;
  FClipboard.Free;
  FUndo.Free;
  FRedo.Free;
  FModel.Free;
  inherited;
end;

function TGuiTimeline.GetDuration: TGuiTimelineTime;
begin
  Result:=FModel.Duration;
end;

procedure TGuiTimeline.SetDuration(AValue: TGuiTimelineTime);
begin
  FModel.Duration:=AValue;
  CancelEdit;
  FPlayhead:=Min(FPlayhead, AValue);
  ClearHistory;
  ClampScroll;
end;

procedure TGuiTimeline.SetPlayhead(AValue: TGuiTimelineTime);
begin
  AValue:=EnsureRange(AValue, Int64(0), Duration);
  if FPlayhead = AValue then Exit;
  FPlayhead:=AValue;
  if Assigned(FOnPlayheadChanged) then FOnPlayheadChanged(Self);
end;

procedure TGuiTimeline.SetPixelsPerSecond(AValue: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue <= 0) then raise EArgumentException.Create('Invalid timeline zoom');
  FPixelsPerSecond:=EnsureRange(AValue, 0.001, 100000.0);
  ClampScroll;
end;

procedure TGuiTimeline.SetScrollX(AValue: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise EArgumentException.Create('Invalid timeline scroll');
  FScrollX:=AValue;
  ClampScroll;
end;

procedure TGuiTimeline.SetScrollY(AValue: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then raise EArgumentException.Create('Invalid timeline scroll');
  FScrollY:=AValue;
  ClampScroll;
end;

procedure TGuiTimeline.SetHeaderWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 80) OR (AValue > 1000) then
    raise EArgumentException.Create('Timeline header width must be in 80..1000');
  FHeaderWidth:=AValue;
  ClampScroll;
end;

procedure TGuiTimeline.SetRulerHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 20) OR (AValue > 100) then
    raise EArgumentException.Create('Timeline ruler height must be in 20..100');
  FRulerHeight:=AValue;
  ClampScroll;
end;

procedure TGuiTimeline.SetSnapInterval(AValue: TGuiTimelineTime);
begin
  if (AValue < 1) OR (AValue > GUI_TIMELINE_MAX_TIME) then raise EArgumentException.Create('Invalid snap interval');
  FSnapInterval:=AValue;
end;

procedure TGuiTimeline.SetReadOnly(AValue: Boolean);
begin
  FReadOnly:=AValue;
  if AValue then CancelEdit;
end;

function TGuiTimeline.GetEditing: Boolean;
begin
  Result:=FOperation IN [opMove, opLeft, opRight, opTrackResize];
end;

function TGuiTimeline.GetCanUndo: Boolean;
begin
  Result:=FUndo.Count > 0;
end;

function TGuiTimeline.GetCanRedo: Boolean;
begin
  Result:=FRedo.Count > 0;
end;

function TGuiTimeline.GetSelectedCount: Integer;
var I, J: Integer;
begin
  Result:=0;
  for I:=0 to FModel.Count - 1 do
    for J:=0 to FModel.Tracks[I].Count - 1 do
      if FModel.Tracks[I].Items[J].Selected then Inc(Result);
end;

procedure TGuiTimeline.SetOverlayScrollBars(AValue: Boolean);
begin
  if OverlayScrollBars = AValue then Exit;
  CancelEdit;
  inherited;
  ClampScroll;
end;

function TGuiTimeline.LaneRect: TGuiRect;
var Rect: TGuiRect;
    Bar, W, H: TGuiFloat;
    Horizontal, Vertical: Boolean;
begin
  Rect:=AbsoluteBounds;
  Bar:=Max(10, Style.ScrollBarSize);
  W:=Max(0, Rect.Width - FHeaderWidth);
  H:=Max(0, Rect.Height - FRulerHeight);
  Horizontal:=NOT OverlayScrollBars;
  Vertical:=NOT OverlayScrollBars;
  if FAutoHideScrollBars AND NOT OverlayScrollBars then
  begin
    { One scrollbar can cause overflow on the other axis. }
    Horizontal:=ContentWidth > W;
    Vertical:=ContentHeight > H - IfThen(Horizontal, Bar, 0);
    if Vertical then Horizontal:=ContentWidth > W - Bar;
  end;
  if Vertical then W:=Max(0, W - Bar);
  if Horizontal then H:=Max(0, H - Bar);
  Result:=GuiRect(Rect.Left + Min(FHeaderWidth, Max(0, Rect.Width)),
    Rect.Top + Min(FRulerHeight, Max(0, Rect.Height)), W, H);
end;

function TGuiTimeline.TrackHeight(AIndex: Integer): TGuiFloat;
begin
  Result:=0;
  if NOT FModel.Tracks[AIndex].EffectiveVisible then Exit;
  Result:=FModel.Tracks[AIndex].Height;
  if (FOperation = opTrackResize) AND (FModel.Tracks[AIndex].ID = FResizeTrackID) then Result:=FResizeHeight;
  if FModel.Tracks[AIndex].Collapsed then Result:=28;
end;

function TGuiTimeline.TrackResizeAt(const APoint: TGuiPoint): Integer;
var Rect: TGuiRect;
    I: Integer;
    Y, Height: TGuiFloat;
begin
  Result:=-1;
  if FReadOnly OR NOT Enabled OR NOT FAllowTrackResize then Exit;
  Rect:=LaneRect;
  if (APoint.X < AbsoluteBounds.Left) OR (APoint.X >= Rect.Left + Rect.Width) OR
    (APoint.Y < Rect.Top) OR (APoint.Y >= Rect.Top + Rect.Height) then Exit;
  Y:=Rect.Top - FScrollY;
  for I:=0 to FModel.Count - 1 do
  begin
    Height:=TrackHeight(I);
    Y:=Y + Height;
    if (Height > 0) AND NOT FModel.Tracks[I].Collapsed AND (Abs(APoint.Y - Y) <= 3) then Exit(I);
  end;
end;

function TGuiTimeline.ResizeTrack: TGuiTimelineTrack;
begin
  Result:=nil;
  if FReadOnly OR (FOriginalTrack < 0) OR (FOriginalTrack >= FModel.Count) then Exit;
  Result:=FModel.Tracks[FOriginalTrack];
  if (Result.ID <> FResizeTrackID) OR NOT Result.EffectiveVisible OR Result.Collapsed OR
    (Result.Height <> FOriginalHeight) then Result:=nil;
end;

function TGuiTimeline.ContentHeight: Double;
var I: Integer;
begin
  Result:=0;
  for I:=0 to FModel.Count - 1 do Result:=Result + TrackHeight(I);
end;

function TGuiTimeline.ContentWidth: Double;
begin
  Result:=Duration / 1000 * FPixelsPerSecond + 80;
  { Keep whole pixels exact. On AArch64 RoundTo's negative power of ten
    can turn an exact fit into a fraction of a pixel of overflow. }
  if FAutoHideScrollBars OR OverlayScrollBars then Result:=Round(Result * 10000.0) / 10000.0;
end;

procedure TGuiTimeline.ClampScroll;
var Rect: TGuiRect;
begin
  Rect:=LaneRect;
  FScrollX:=EnsureRange(FScrollX, 0.0, Max(0.0, ContentWidth - Rect.Width));
  FScrollY:=EnsureRange(FScrollY, 0.0, Max(0.0, ContentHeight - Rect.Height));
end;

function TGuiTimeline.HorizontalTrack: TGuiRect;
var Rect, Outer: TGuiRect;
begin
  Rect:=LaneRect;
  if OverlayScrollBars then
  begin
    if ContentWidth <= Rect.Width then Exit(GuiRect(0, 0, 0, 0));
    Exit(GuiScrollTrackRect(Rect, goHorizontal, Max(10, Style.ScrollBarSize), 0, 0));
  end;
  Outer:=AbsoluteBounds;
  Result:=GuiRect(Rect.Left, Rect.Top + Rect.Height, Rect.Width, Max(0, Outer.Top + Outer.Height - Rect.Top - Rect.Height));
end;

function TGuiTimeline.VerticalTrack: TGuiRect;
var Rect, Outer: TGuiRect;
begin
  Rect:=LaneRect;
  if OverlayScrollBars then
  begin
    if ContentHeight <= Rect.Height then Exit(GuiRect(0, 0, 0, 0));
    if ContentWidth > Rect.Width then Rect.Height:=Max(0, Rect.Height - Max(10, Style.ScrollBarSize));
    Exit(GuiScrollTrackRect(Rect, goVertical, Max(10, Style.ScrollBarSize), 0, 0));
  end;
  Outer:=AbsoluteBounds;
  Result:=GuiRect(Rect.Left + Rect.Width, Rect.Top, Max(0, Outer.Left + Outer.Width - Rect.Left - Rect.Width), Rect.Height);
end;

function TGuiTimeline.ScrollThumb(AHorizontal: Boolean): TGuiRect;
var Rect: TGuiRect;
    Size, Travel: Double;
begin
  Rect:=LaneRect;
  if NOT AHorizontal then
    Result:=GuiVerticalScrollThumbRect(GuiScrollLane(VerticalTrack, Style.ClassicEdges), Rect.Height, ContentHeight, FScrollY)
  else
  begin
    Result:=GuiScrollLane(HorizontalTrack, Style.ClassicEdges, goHorizontal);
    Size:=GuiScrollThumbLength(Rect.Width, ContentWidth, Result.Width, 24);
    Travel:=Result.Width - Size;
    if ContentWidth > Rect.Width then Result.Left:=Result.Left + Travel * FScrollX / (ContentWidth - Rect.Width);
    Result.Width:=Size;
  end;
end;

function TGuiTimeline.TimeToX(ATime: TGuiTimelineTime): TGuiFloat;
begin
  Result:=LaneRect.Left + ATime / 1000 * FPixelsPerSecond - FScrollX;
end;

function TGuiTimeline.XToTime(AX: TGuiFloat): TGuiTimelineTime;
var Time: Double;
begin
  Time:=(AX - LaneRect.Left + FScrollX) * 1000 / FPixelsPerSecond;
  Result:=Round(EnsureRange(Time, 0.0, Duration));
end;

function TGuiTimeline.TrackToY(AIndex: Integer): TGuiFloat;
var I: Integer;
    Y: Double;
begin
  Y:=LaneRect.Top - FScrollY;
  for I:=0 to Min(AIndex, FModel.Count) - 1 do Y:=Y + TrackHeight(I);
  Result:=Y;
end;

function TGuiTimeline.YToTrack(AY: TGuiFloat): Integer;
var I: Integer;
    Y, Height: Double;
begin
  Result:=-1;
  Y:=LaneRect.Top - FScrollY;
  for I:=0 to FModel.Count - 1 do
  begin
    Height:=TrackHeight(I);
    if (Height > 0) AND (AY >= Y) AND (AY < Y + Height) then Exit(I);
    Y:=Y + Height;
  end;
end;

function TGuiTimeline.ItemRect(AItem: TGuiTimelineItem; ATrack: Integer): TGuiRect;
begin
  Result:=GuiRect(TimeToX(AItem.StartTime), TrackToY(ATrack) + 4,
    Max(1.0, AItem.Duration / 1000 * FPixelsPerSecond), Max(0, TrackHeight(ATrack) - 8));
end;

function TGuiTimeline.HitTestTimeline(const APoint: TGuiPoint): TGuiTimelineHit;
var Rect, Clip: TGuiRect;
    J, ResizeIndex: Integer;
    Track: TGuiTimelineTrack;
begin
  Result:=Default(TGuiTimelineHit);
  Result.TrackIndex:=-1;
  if NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  Rect:=LaneRect;
  Result.Time:=XToTime(APoint.X);
  if GuiRectContains(HorizontalTrack, APoint) then
  begin
    Result.Part:=gthHorizontalScroll;
    Exit;
  end;
  if GuiRectContains(VerticalTrack, APoint) then
  begin
    Result.Part:=gthVerticalScroll;
    Exit;
  end;
  ResizeIndex:=TrackResizeAt(APoint);
  if ResizeIndex >= 0 then
  begin
    Result.Part:=gthTrackResize;
    Result.TrackIndex:=ResizeIndex;
    Exit;
  end;
  if (APoint.Y < Rect.Top) AND (APoint.X >= Rect.Left) then Result.Part:=gthRuler
  else if (APoint.Y >= Rect.Top) AND (APoint.Y < Rect.Top + Rect.Height) then
  begin
    Result.TrackIndex:=YToTrack(APoint.Y);
    if Result.TrackIndex < 0 then Exit;
    if APoint.X < Rect.Left then Result.Part:=gthHeader
    else
    begin
      Result.Part:=gthLane;
      Track:=FModel.Tracks[Result.TrackIndex];
      for J:=Track.Count - 1 downto 0 do
      begin
        Clip:=ItemRect(Track.Items[J], Result.TrackIndex);
        if GuiRectContains(Clip, APoint) then
        begin
          Result.Item:=Track.Items[J];
          Result.Part:=gthItem;
          if NOT CanTrimItem(Result.Item) then Exit;
          if APoint.X < Clip.Left + Min(6, Clip.Width / 3) then Result.Part:=gthLeftEdge
          else if APoint.X >= Clip.Left + Clip.Width - Min(6, Clip.Width / 3) then Result.Part:=gthRightEdge;
          Exit;
        end;
      end;
      if Abs(APoint.X - TimeToX(FPlayhead)) <= 3 then Result.Part:=gthPlayhead;
    end;
  end;
end;

function TGuiTimeline.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var Hit: TGuiTimelineHit;
begin
  Result:=gmcArrow;
  if FOperation = opTrackResize then Exit(gmcSizeNS);
  Hit:=HitTestTimeline(APoint);
  if (Hit.Item <> nil) AND (FReadOnly OR Hit.Item.Locked OR FModel.Tracks[Hit.TrackIndex].EffectiveLocked) then Exit;
  case Hit.Part of
    gthLeftEdge, gthRightEdge: Result:=gmcSizeWE;
    gthTrackResize: Result:=gmcSizeNS;
    gthItem: Result:=gmcMove;
    gthRuler, gthPlayhead: Result:=gmcHand;
  end;
end;

function TGuiTimeline.SuppressReleaseClick: Boolean;
begin
  Result:=True;
end;

function TGuiTimeline.RulerInterval: TGuiTimelineTime;
const Intervals: array[0..25] of Int64 = (1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000,
  10000, 15000, 30000, 60000, 120000, 300000, 600000, 1800000, 3600000, 7200000, 21600000, 43200000, 86400000, 604800000);
var I: Integer;
begin
  Result:=Intervals[High(Intervals)];
  for I:=0 to High(Intervals) do
    if Intervals[I] / 1000 * FPixelsPerSecond >= 80 then Exit(Intervals[I]);
end;

function TGuiTimeline.FormatTime(ATime: TGuiTimelineTime): String;
var Seconds: Int64;
begin
  ATime:=Max(Int64(0), ATime);
  Seconds:=ATime DIV 1000;
  if FRulerFormat = grfClock then
    Result:=Format('%.2d:%.2d:%.2d', [Seconds DIV 3600, (Seconds DIV 60) MOD 60, Seconds MOD 60])
  else Result:=Format('%.2d:%.2d', [Seconds DIV 60, Seconds MOD 60]);
  if RulerInterval < 1000 then Result:=Result + Format('.%.3d', [ATime MOD 1000]);
end;

function TGuiTimeline.FormatPosition(ATime: TGuiTimelineTime): String;
var Seconds: Int64;
begin
  ATime:=Max(Int64(0), ATime);
  Seconds:=ATime DIV 1000;
  Result:=Format('%.2d:%.2d:%.2d.%.3d', [Seconds DIV 3600, (Seconds DIV 60) MOD 60, Seconds MOD 60, ATime MOD 1000]);
end;

procedure TGuiTimeline.ZoomAt(AFactor: Double; AX: TGuiFloat);
var Time: Double;
begin
  if IsNan(AFactor) OR IsInfinite(AFactor) OR (AFactor <= 0) then raise EArgumentException.Create('Invalid zoom factor');
  Time:=(AX - LaneRect.Left + FScrollX) / FPixelsPerSecond;
  PixelsPerSecond:=EnsureRange(FPixelsPerSecond * AFactor, 0.001, 100000.0);
  ScrollX:=Time * FPixelsPerSecond - (AX - LaneRect.Left);
end;

procedure TGuiTimeline.ZoomToFit;
var W: TGuiFloat;
begin
  W:=AbsoluteBounds.Width - FHeaderWidth;
  if NOT OverlayScrollBars AND (NOT FAutoHideScrollBars OR (ContentHeight > AbsoluteBounds.Height - FRulerHeight)) then
    W:=W - Max(10, Style.ScrollBarSize);
  PixelsPerSecond:=Max(0.001, Max(1, W - 80) * 1000 / Duration);
  FScrollX:=0;
end;

procedure TGuiTimeline.ScrollToTime(ATime: TGuiTimelineTime);
begin
  ScrollX:=EnsureRange(ATime, Int64(0), Duration) / 1000 * FPixelsPerSecond - LaneRect.Width / 2;
end;

function TGuiTimeline.AddTrack(const ACaption: String; AKind: TGuiTimelineTrackKind): TGuiTimelineTrack;
begin
  CancelEdit;
  ClearHistory;
  Result:=FModel.AddTrack(ACaption, AKind);
end;

function TGuiTimeline.AddSubTrack(AParent: TGuiTimelineTrack; const ACaption: String;
  AKind: TGuiTimelineTrackKind): TGuiTimelineTrack;
begin
  Result:=FModel.AddSubTrack(AParent, ACaption, AKind);
  CancelEdit;
  ClearHistory;
end;

function TGuiTimeline.AddItem(ATrack: TGuiTimelineTrack; const ACaption: String;
  AStart, ADuration: TGuiTimelineTime): TGuiTimelineItem;
begin
  if FModel.TrackIndex(ATrack) < 0 then raise EArgumentException.Create('Foreign timeline track');
  if (AStart < 0) OR (ADuration < 1) OR (AStart > Duration) OR (ADuration > Duration - AStart) then
    raise EArgumentException.Create('Clip exceeds timeline duration');
  CancelEdit;
  ClearHistory;
  Result:=ATrack.AddItem(ACaption, AStart, ADuration);
end;

procedure TGuiTimeline.AssignModel(ASource: TGuiTimelineModel);
begin
  if Editing then raise EInvalidOperation.Create('Cancel the timeline edit before replacing its model');
  FModel.Assign(ASource);
  ClearHistory;
  FPlayhead:=Min(FPlayhead, Duration);
  ClampScroll;
end;

procedure TGuiTimeline.ClearSelectionInternal;
var I, J: Integer;
begin
  for I:=0 to FModel.Count - 1 do
    for J:=0 to FModel.Tracks[I].Count - 1 do FModel.Tracks[I].Items[J].Selected:=False;
end;

procedure TGuiTimeline.ClearSelection;
begin
  CancelEdit;
  ClearSelectionInternal;
  if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
end;

procedure TGuiTimeline.SelectAll;
var I, J: Integer;
begin
  CancelEdit;
  for I:=0 to FModel.Count - 1 do
    if FModel.Tracks[I].EffectiveVisible then
      for J:=0 to FModel.Tracks[I].Count - 1 do FModel.Tracks[I].Items[J].Selected:=True;
  if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
end;

procedure TGuiTimeline.Changed(ABefore: TGuiTimelineModel);
begin
  FRedo.Clear;
  FUndo.Add(ABefore);
  if FUndo.Count > 100 then FUndo.Delete(0);
  ClampScroll;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiTimeline.Fits(AItem: TGuiTimelineItem; ATrack: Integer; AStart, ADuration: TGuiTimelineTime): Boolean;
var J: Integer;
    Other: TGuiTimelineItem;
begin
  Result:=False;
  if (ATrack < 0) OR (ATrack >= FModel.Count) OR (AStart < 0) OR (ADuration < 1) OR
    (AStart > Duration) OR (ADuration > Duration - AStart) then Exit;
  if FModel.Tracks[ATrack].EffectiveLocked OR NOT FModel.Tracks[ATrack].EffectiveVisible then Exit;
  for J:=0 to FModel.Tracks[ATrack].Count - 1 do
  begin
    Other:=FModel.Tracks[ATrack].Items[J];
    if (Other <> AItem) AND (AStart < Other.EndTime) AND (AStart + ADuration > Other.StartTime) then Exit;
  end;
  Result:=True;
end;

function TGuiTimeline.NearestSpace(AItem: TGuiTimelineItem; ATrack: Integer; ADesired: TGuiTimelineTime;
  out AStart: TGuiTimelineTime): Boolean;
var J: Integer;
    Distance: Int64;
    Other: TGuiTimelineItem;
  procedure Test(ATime: Int64);
  begin
    if Fits(AItem, ATrack, ATime, AItem.Duration) AND (Abs(ATime - ADesired) < Distance) then
    begin
      Distance:=Abs(ATime - ADesired);
      AStart:=ATime;
      Result:=True;
    end;
  end;
begin
  Result:=False;
  AStart:=ADesired;
  if (ATrack < 0) OR (ATrack >= FModel.Count) then Exit;
  Distance:=High(Int64);
  Test(EnsureRange(ADesired, Int64(0), Max(Int64(0), Duration - AItem.Duration)));
  Test(0);
  Test(Duration - AItem.Duration);
  for J:=0 to FModel.Tracks[ATrack].Count - 1 do
  begin
    Other:=FModel.Tracks[ATrack].Items[J];
    if Other <> AItem then
    begin
      Test(Other.EndTime);
      Test(Other.StartTime - AItem.Duration);
    end;
  end;
end;

function TGuiTimeline.Snap(AValue: TGuiTimelineTime; ATrack: Integer; AIgnore: TGuiTimelineItem;
  ALength: TGuiTimelineTime): TGuiTimelineTime;
var Distance, Candidate: Int64;
  procedure Test(ATime: Int64);
  begin
    if (ATime >= 0) AND (ATime <= Duration) AND (Abs(ATime - AValue) < Distance) then
    begin
      Result:=ATime;
      Distance:=Abs(ATime - AValue);
    end;
  end;
  procedure TestEdges(ATarget: TGuiTimelineTrack);
  var I: Integer;
      Item: TGuiTimelineItem;
  begin
    for I:=0 to ATarget.Count - 1 do
    begin
      Item:=ATarget.Items[I];
      if Item <> AIgnore then
      begin
        Test(Item.StartTime);
        Test(Item.EndTime);
        Test(Item.StartTime - ALength);
        Test(Item.EndTime - ALength);
      end;
    end;
  end;
begin
  Result:=EnsureRange(AValue, Int64(0), Duration);
  if NOT FSnapEnabled then Exit;
  Candidate:=Round(AValue / FSnapInterval) * FSnapInterval;
  Result:=EnsureRange(Candidate, Int64(0), Duration);
  Distance:=Max(Int64(1), Round(8 * 1000 / FPixelsPerSecond));
  Test(FPlayhead);
  Test(FPlayhead - ALength);
  if (ATrack >= 0) AND (ATrack < FModel.Count) then
  begin
    TestEdges(FModel.Tracks[ATrack]);
    if Assigned(FModel.Tracks[ATrack].ParentTrack) then TestEdges(FModel.Tracks[ATrack].ParentTrack);
  end;
end;

function TGuiTimeline.TryMoveItem(AItem: TGuiTimelineItem; ATrack: Integer; AStart: TGuiTimelineTime): Boolean;
var Index: Integer;
    Before: TGuiTimelineModel;
begin
  Result:=False;
  if FReadOnly OR (AItem = nil) then Exit;
  if FModel.FindItem(AItem.ID, Index) <> AItem then Exit;
  if AItem.Locked OR FModel.Tracks[Index].EffectiveLocked OR NOT FModel.Tracks[Index].EffectiveVisible then Exit;
  if NOT Fits(AItem, ATrack, AStart, AItem.Duration) then Exit;
  if (Index = ATrack) AND (AStart = AItem.StartTime) then Exit;
  Before:=FModel.Clone;
  FModel.MoveItem(AItem, FModel.Tracks[ATrack]);
  AItem.StartTime:=AStart;
  Result:=True;
  Changed(Before);
end;

function TGuiTimeline.CanTrimItem(AItem: TGuiTimelineItem): Boolean;
begin
  Result:=True;
end;

function TGuiTimeline.TryTrimItem(AItem: TGuiTimelineItem; AStart, ADuration: TGuiTimelineTime): Boolean;
var Index: Integer;
    Before: TGuiTimelineModel;
begin
  Result:=False;
  if FReadOnly OR (AItem = nil) then Exit;
  if FModel.FindItem(AItem.ID, Index) <> AItem then Exit;
  if AItem.Locked OR NOT CanTrimItem(AItem) OR NOT Fits(AItem, Index, AStart, ADuration) then Exit;
  if (AStart = AItem.StartTime) AND (ADuration = AItem.Duration) then Exit;
  Before:=FModel.Clone;
  AItem.SetSpan(AStart, ADuration);
  Result:=True;
  Changed(Before);
end;

procedure TGuiTimeline.DeleteSelected;
var I, J: Integer;
    Track: TGuiTimelineTrack;
    Before: TGuiTimelineModel;
    Modified: Boolean;
begin
  if FReadOnly then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  Modified:=False;
  for I:=0 to FModel.Count - 1 do
  begin
    Track:=FModel.Tracks[I];
    if Track.EffectiveLocked OR NOT Track.EffectiveVisible then Continue;
    for J:=Track.Count - 1 downto 0 do
      if Track.Items[J].Selected AND NOT Track.Items[J].Locked then
      begin
        Track.DeleteItem(Track.Items[J]);
        Modified:=True;
      end;
  end;
  if Modified then Changed(Before) else Before.Free;
end;

procedure TGuiTimeline.CopySelected;
var I, J: Integer;
    Track: TGuiTimelineTrack;
begin
  FClipboard.Clear;
  FClipboard.Duration:=Duration;
  SetLength(FClipboardTrackIDs, FModel.Count);
  for I:=0 to FModel.Count - 1 do
  begin
    FClipboardTrackIDs[I]:=FModel.Tracks[I].ID;
    Track:=FClipboard.AddTrack(FModel.Tracks[I].Caption, FModel.Tracks[I].Kind);
    if FModel.Tracks[I].EffectiveVisible then
      for J:=0 to FModel.Tracks[I].Count - 1 do
        if FModel.Tracks[I].Items[J].Selected then FClipboard.DuplicateItem(FModel.Tracks[I].Items[J], Track);
  end;
end;

procedure TGuiTimeline.CutSelected;
begin
  if FReadOnly then Exit;
  CopySelected;
  DeleteSelected;
end;

procedure TGuiTimeline.Paste;
var I, J, K, Target: Integer;
    Destinations: array of Integer;
    First, Start: Int64;
    Item, Added: TGuiTimelineItem;
    Before: TGuiTimelineModel;
begin
  if FReadOnly then Exit;
  CancelEdit;
  First:=High(Int64);
  for I:=0 to FClipboard.Count - 1 do
    for J:=0 to FClipboard.Tracks[I].Count - 1 do First:=Min(First, FClipboard.Tracks[I].Items[J].StartTime);
  if First = High(Int64) then Exit;
  { Inserting subtracks can shift every following row. Match stable IDs in display order. }
  SetLength(Destinations, FClipboard.Count);
  Target:=0;
  for I:=0 to FClipboard.Count - 1 do
  begin
    if FClipboard.Tracks[I].Count = 0 then Continue;
    while (Target < FModel.Count) AND (FModel.Tracks[Target].ID <> FClipboardTrackIDs[I]) do Inc(Target);
    if Target = FModel.Count then Exit;
    Destinations[I]:=Target;
    for J:=0 to FClipboard.Tracks[I].Count - 1 do
    begin
      Item:=FClipboard.Tracks[I].Items[J];
      if NOT Fits(nil, Target, FPlayhead + Item.StartTime - First, Item.Duration) then Exit;
      for K:=0 to J - 1 do
        if (Item.StartTime < FClipboard.Tracks[I].Items[K].EndTime) AND
          (Item.EndTime > FClipboard.Tracks[I].Items[K].StartTime) then Exit;
    end;
  end;
  Before:=FModel.Clone;
  ClearSelectionInternal;
  for I:=0 to FClipboard.Count - 1 do
    for J:=0 to FClipboard.Tracks[I].Count - 1 do
    begin
      Item:=FClipboard.Tracks[I].Items[J];
      Start:=FPlayhead + Item.StartTime - First;
      Added:=FModel.DuplicateItem(Item, FModel.Tracks[Destinations[I]]);
      Added.StartTime:=Start;
      Added.Selected:=True;
    end;
  Changed(Before);
end;

procedure TGuiTimeline.SetTrackLocked(ATrack: TGuiTimelineTrack; AValue: Boolean);
var Before: TGuiTimelineModel;
begin
  if FReadOnly OR (FModel.TrackIndex(ATrack) < 0) then Exit;
  if ATrack.Locked = AValue then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  ATrack.Locked:=AValue;
  Changed(Before);
end;

procedure TGuiTimeline.SetTrackMuted(ATrack: TGuiTimelineTrack; AValue: Boolean);
var Before: TGuiTimelineModel;
begin
  if FReadOnly OR (FModel.TrackIndex(ATrack) < 0) then Exit;
  if ATrack.Muted = AValue then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  ATrack.Muted:=AValue;
  Changed(Before);
end;

procedure TGuiTimeline.SetTrackVisible(ATrack: TGuiTimelineTrack; AValue: Boolean);
var Before: TGuiTimelineModel;
begin
  if FReadOnly OR (FModel.TrackIndex(ATrack) < 0) then Exit;
  if ATrack.Visible = AValue then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  ATrack.Visible:=AValue;
  Changed(Before);
end;

procedure TGuiTimeline.SetSubTracksExpanded(ATrack: TGuiTimelineTrack; AValue: Boolean);
begin
  if (FModel.TrackIndex(ATrack) < 0) OR (ATrack.SubTrackCount = 0) OR (ATrack.SubTracksExpanded = AValue) then Exit;
  CancelEdit;
  ATrack.SubTracksExpanded:=AValue;
  ClampScroll;
end;

procedure TGuiTimeline.SetTrackHeight(ATrack: TGuiTimelineTrack; AValue: TGuiFloat);
var Before: TGuiTimelineModel;
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 28) OR (AValue > 2000) then
    raise EArgumentException.Create('Track height must be in 28..2000');
  if FReadOnly OR (FModel.TrackIndex(ATrack) < 0) then Exit;
  CancelEdit;
  if ATrack.Height = AValue then Exit;
  Before:=FModel.Clone;
  ATrack.Height:=AValue;
  Changed(Before);
end;

procedure TGuiTimeline.SetItemLocked(AItem: TGuiTimelineItem; AValue: Boolean);
var Index: Integer;
    Before: TGuiTimelineModel;
begin
  if FReadOnly OR (AItem = nil) then Exit;
  if FModel.FindItem(AItem.ID, Index) <> AItem then Exit;
  if AItem.Locked = AValue then Exit;
  CancelEdit;
  Before:=FModel.Clone;
  AItem.Locked:=AValue;
  Changed(Before);
end;

procedure TGuiTimeline.ClearInsertion;
begin
  FInsertTrack:=-1;
  FInsertTime:=0;
end;

function TGuiTimeline.GetReordering: Boolean;
begin
  Result:=(FOperation = opMove) AND Assigned(FOnReorder) AND (FInsertTrack >= 0);
end;

function TGuiTimeline.PreviewInsertion(ATrack: Integer; const APoint: TGuiPoint;
  out ABefore: TGuiTimelineItem): Boolean;
var Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    I: Integer;
    Hit: TGuiTimelineHit;
begin
  ClearInsertion;
  ABefore:=nil;
  Result:=False;
  if FReadOnly OR NOT Enabled OR (ATrack < 0) OR (ATrack >= FModel.Count) then Exit;
  Track:=FModel.Tracks[ATrack];
  if Track.EffectiveLocked OR NOT Track.EffectiveVisible then Exit;
  Hit:=HitTestTimeline(APoint);
  if (Hit.TrackIndex <> ATrack) OR NOT (Hit.Part IN [gthLane,gthPlayhead,gthItem,gthLeftEdge,gthRightEdge]) then Exit;
  // Model order is independent of time order. Test in screen space to keep
  // both halves of a clip selectable at high zoom, even for one millisecond.
  for I:=0 to Track.Count - 1 do
  begin
    Item:=Track.Items[I];
    if APoint.X < (TimeToX(Item.StartTime) + TimeToX(Item.EndTime)) / 2 then
    begin
      if (ABefore = nil) OR (Item.StartTime < ABefore.StartTime) then ABefore:=Item;
    end
    else FInsertTime:=Max(FInsertTime, Item.EndTime);
  end;
  if ABefore <> nil then FInsertTime:=ABefore.StartTime;
  FInsertTrack:=ATrack;
  Result:=True;
end;

procedure TGuiTimeline.CancelEdit;
var Resizing: Boolean;
begin
  ClearInsertion;
  Resizing:=FOperation = opTrackResize;
  FOperation:=opNone;
  FDragID:=0;
  FResizeTrackID:=0;
  Pressed:=False;
  if Resizing then
  begin
    FScrollY:=FStartScrollY;
    ClampScroll;
  end;
end;

procedure TGuiTimeline.DetachedFromContext;
begin
  CancelEdit;
  inherited;
end;

procedure TGuiTimeline.ClearHistory;
begin
  FUndo.Clear;
  FRedo.Clear;
end;

procedure TGuiTimeline.Undo;
var Snapshot: TGuiTimelineModel;
begin
  if FReadOnly OR NOT CanUndo then Exit;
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
  ClampScroll;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiTimeline.Redo;
var Snapshot: TGuiTimelineModel;
begin
  if FReadOnly OR NOT CanRedo then Exit;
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
  ClampScroll;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiTimeline.SaveToFile(const AFileName: String);
var Stream: TFileStream;
begin
  FModel.Validate;
  Stream:=TFileStream.Create(AFileName, fmCreate);
  try
    FModel.SaveToStream(Stream);
  finally
    Stream.Free;
  end;
end;

procedure TGuiTimeline.LoadFromFile(const AFileName: String);
var Stream: TFileStream;
    Model: TGuiTimelineModel;
begin
  if Editing then raise EInvalidOperation.Create('Cancel the timeline edit before loading');
  Stream:=TFileStream.Create(AFileName, fmOpenRead OR fmShareDenyWrite);
  Model:=TGuiTimelineModel.Create;
  try
    Model.LoadFromStream(Stream);
    AssignModel(Model);
  finally
    Model.Free;
    Stream.Free;
  end;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiTimeline.UpdateDrag(const APoint: TGuiPoint; ANoSnap: Boolean);
var Item, Other: TGuiTimelineItem;
    Index, Track, J: Integer;
    Delta, Start, Stop, Limit: Int64;
    Rect, Thumb: TGuiRect;
begin
  Rect:=LaneRect;
  if FOperation = opTrackResize then
  begin
    if ResizeTrack = nil then CancelEdit
    else FResizeHeight:=EnsureRange(FOriginalHeight + APoint.Y - FStartMouse.Y, 28, 2000);
    Exit;
  end;
  if FOperation = opScrub then
  begin
    Start:=XToTime(APoint.X);
    if NOT ANoSnap then Start:=Snap(Start, -1, nil);
    PlayheadTime:=Start;
    Exit;
  end;
  if FOperation = opPan then
  begin
    ScrollX:=FStartScrollX - (APoint.X - FStartMouse.X);
    ScrollY:=FStartScrollY - (APoint.Y - FStartMouse.Y);
    Exit;
  end;
  if FOperation = opScrollX then
  begin
    Thumb:=ScrollThumb(True);
    ScrollX:=FStartScrollX + GuiScrollOffsetFromThumbDelta(APoint.X - FStartMouse.X,
      GuiScrollLane(HorizontalTrack, Style.ClassicEdges, goHorizontal).Width, Thumb.Width, Max(0.0, ContentWidth - Rect.Width));
    Exit;
  end;
  if FOperation = opScrollY then
  begin
    Thumb:=ScrollThumb(False);
    ScrollY:=FStartScrollY + GuiScrollOffsetFromThumbDelta(APoint.Y - FStartMouse.Y,
      GuiScrollLane(VerticalTrack, Style.ClassicEdges).Height, Thumb.Height, Max(0.0, ContentHeight - Rect.Height));
    Exit;
  end;
  if NOT Editing then Exit;
  Item:=FModel.FindItem(FDragID, Index);
  if (Item = nil) OR FReadOnly then
  begin
    CancelEdit;
    Exit;
  end;
  if Item.Locked OR FModel.Tracks[Index].EffectiveLocked OR NOT FModel.Tracks[Index].EffectiveVisible OR (Index <> FOriginalTrack) OR
    (Item.StartTime <> FOriginalStart) OR (Item.Duration <> FOriginalDuration) then
  begin
    CancelEdit;
    Exit;
  end;
  if (FOperation = opMove) AND Assigned(FOnReorder) then
  begin
    if Abs(APoint.X - FStartMouse.X) < 4 then ClearInsertion
    else PreviewInsertion(Index, APoint, Other);
    Exit;
  end;
  Delta:=Round((APoint.X - FStartMouse.X + FScrollX - FStartScrollX) * 1000 / FPixelsPerSecond);
  Start:=FOriginalStart;
  Stop:=Start + FOriginalDuration;
  Track:=Index;
  { A click on a clip near a snap target must not move or trim it. }
  if (Delta = 0) AND ((FOperation <> opMove) OR (YToTrack(APoint.Y) = Index)) then
  begin
    FPreviewStart:=Start;
    FPreviewDuration:=FOriginalDuration;
    FPreviewTrack:=Index;
    Exit;
  end;
  case FOperation of
    opMove:
    begin
      Track:=YToTrack(APoint.Y);
      if Track < 0 then Track:=Index;
      Start:=FOriginalStart + Delta;
      if NOT ANoSnap then Start:=Snap(Start, Track, Item, Item.Duration);
      if NOT NearestSpace(Item, Track, Start, Start) then Exit;
      Stop:=Start + FOriginalDuration;
    end;
    opLeft:
    begin
      Start:=FOriginalStart + Delta;
      if NOT ANoSnap then Start:=Snap(Start, Index, Item);
      Limit:=0;
      for J:=0 to FModel.Tracks[Index].Count - 1 do
      begin
        Other:=FModel.Tracks[Index].Items[J];
        if (Other <> Item) AND (Other.EndTime <= FOriginalStart) then Limit:=Max(Limit, Other.EndTime);
      end;
      Start:=EnsureRange(Start, Limit, Stop - GUI_TIMELINE_MIN_DURATION);
    end;
    opRight:
    begin
      Stop:=FOriginalStart + FOriginalDuration + Delta;
      if NOT ANoSnap then Stop:=Snap(Stop, Index, Item);
      Limit:=Duration;
      for J:=0 to FModel.Tracks[Index].Count - 1 do
      begin
        Other:=FModel.Tracks[Index].Items[J];
        if (Other <> Item) AND (Other.StartTime >= FOriginalStart + FOriginalDuration) then Limit:=Min(Limit, Other.StartTime);
      end;
      Stop:=EnsureRange(Stop, Start + GUI_TIMELINE_MIN_DURATION, Limit);
    end;
  end;
  if NOT Fits(Item, Track, Start, Stop - Start) then Exit;
  FPreviewTrack:=Track;
  FPreviewStart:=Start;
  FPreviewDuration:=Stop - Start;
end;

procedure TGuiTimeline.HandlePointer(var AEvent: TGuiEvent);
var Hit: TGuiTimelineHit;
    Track: TGuiTimelineTrack;
    Item, BeforeItem: TGuiTimelineItem;
    Rect, Thumb: TGuiRect;
    Index, Target: Integer;
    ID, Start, Span: Int64;
    Operation: TOperation;
    X, Height: TGuiFloat;
    PreviewScroll: Double;
begin
  if AEvent.Kind = gekMouseMove then
  begin
    if FOperation <> opNone then
    begin
      AEvent.Handled:=True;
      UpdateDrag(AEvent.Position, gemAlt IN AEvent.Modifiers);
    end else
    begin
      Hit:=HitTestTimeline(AEvent.Position);
      Hint:='';
      if Hit.Part = gthTrackResize then Hint:='Drag to resize track height'
      else if Hit.Item <> nil then Hint:=Hit.Item.Hint
      else if Hit.TrackIndex >= 0 then
      begin
        Track:=FModel.Tracks[Hit.TrackIndex];
        Hint:=Track.Hint;
        if (Hit.Part = gthHeader) AND (Track.SubTrackCount > 0) AND NOT Track.Collapsed AND
          (AEvent.Position.X < AbsoluteBounds.Left + 22) AND (AEvent.Position.Y < TrackToY(Hit.TrackIndex) + 28) then
          if Track.SubTracksExpanded then Hint:='Hide subtracks' else Hint:='Show subtracks';
      end;
    end;
    Exit;
  end;
  if AEvent.Kind = gekMouseUp then
  begin
    if ((AEvent.Button = gmbLeft) AND (FOperation <> opPan)) OR
      ((AEvent.Button = gmbMiddle) AND (FOperation = opPan)) then
    begin
      if Editing then UpdateDrag(AEvent.Position, gemAlt IN AEvent.Modifiers);
      Operation:=FOperation;
      if Operation = opTrackResize then
      begin
        AEvent.Handled:=True;
        Track:=ResizeTrack;
        Height:=FResizeHeight;
        PreviewScroll:=FScrollY;
        CancelEdit;
        if Track <> nil then
        begin
          FScrollY:=PreviewScroll;
          SetTrackHeight(Track, Height);
        end;
        Exit;
      end;
      if Operation = opScrub then
      begin
        CancelEdit;
        Start:=XToTime(AEvent.Position.X);
        if NOT (gemAlt IN AEvent.Modifiers) then Start:=Snap(Start, -1, nil);
        PlayheadTime:=Start;
        Exit;
      end;
      ID:=FDragID;
      Start:=FPreviewStart;
      Span:=FPreviewDuration;
      Target:=FPreviewTrack;
      AEvent.Handled:=Operation <> opNone;
      Item:=FModel.FindItem(ID, Index);
      if (Operation = opMove) AND Assigned(FOnReorder) then
      begin
        if Reordering AND (Item <> nil) AND PreviewInsertion(Index, AEvent.Position, BeforeItem)
          AND (BeforeItem <> Item) then
        begin
          CancelEdit;
          FOnReorder(Self, Item, BeforeItem);
        end
        else CancelEdit;
        Exit;
      end;
      CancelEdit;
      if Item = nil then Exit;
      if (Index <> FOriginalTrack) OR (Item.StartTime <> FOriginalStart) OR (Item.Duration <> FOriginalDuration) then Exit;
      if Operation = opMove then TryMoveItem(Item, Target, Start)
      else if Operation IN [opLeft, opRight] then TryTrimItem(Item, Start, Span);
    end;
    Exit;
  end;
  if AEvent.Kind <> gekMouseDown then Exit;
  CancelEdit;
  FStartMouse:=AEvent.Position;
  FStartScrollX:=FScrollX;
  FStartScrollY:=FScrollY;
  if AEvent.Button = gmbMiddle then
  begin
    FOperation:=opPan;
    AEvent.Handled:=True;
    Exit;
  end;
  if AEvent.Button <> gmbLeft then Exit;
  Hit:=HitTestTimeline(AEvent.Position);
  AEvent.Handled:=Hit.Part <> gthNone;
  Rect:=LaneRect;
  case Hit.Part of
    gthTrackResize:
    begin
      FOriginalTrack:=Hit.TrackIndex;
      Track:=FModel.Tracks[FOriginalTrack];
      FResizeTrackID:=Track.ID;
      FOriginalHeight:=Track.Height;
      FResizeHeight:=FOriginalHeight;
      FOperation:=opTrackResize;
    end;
    gthHorizontalScroll, gthVerticalScroll:
    begin
      Thumb:=ScrollThumb(Hit.Part = gthHorizontalScroll);
      if Hit.Part = gthHorizontalScroll then
      begin
        if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
        begin
          ScrollX:=FScrollX + GuiScrollStep(HorizontalTrack, Thumb, AEvent.Position, 16, Rect.Width, goHorizontal);
          Exit;
        end;
        if NOT GuiRectContains(Thumb, AEvent.Position) then
          ScrollX:=FScrollX + Sign(AEvent.Position.X - Thumb.Left) * Rect.Width * 0.9;
        FOperation:=opScrollX;
      end else
      begin
        if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
        begin
          ScrollY:=FScrollY + GuiScrollStep(VerticalTrack, Thumb, AEvent.Position, 16, Rect.Height, goVertical);
          Exit;
        end;
        if NOT GuiRectContains(Thumb, AEvent.Position) then
          ScrollY:=FScrollY + Sign(AEvent.Position.Y - Thumb.Top) * Rect.Height * 0.9;
        FOperation:=opScrollY;
      end;
      FStartScrollX:=FScrollX;
      FStartScrollY:=FScrollY;
    end;
    gthRuler, gthPlayhead:
    begin
      FOperation:=opScrub;
      UpdateDrag(AEvent.Position, gemAlt IN AEvent.Modifiers);
    end;
    gthHeader:
    begin
      Track:=FModel.Tracks[Hit.TrackIndex];
      X:=AEvent.Position.X - AbsoluteBounds.Left;
      Thumb:=GuiRect(AbsoluteBounds.Left, TrackToY(Hit.TrackIndex), Rect.Left - AbsoluteBounds.Left, TrackHeight(Hit.TrackIndex));
      if (Track.ParentTrack = nil) AND (X < 22) AND (AEvent.Position.Y < Thumb.Top + 28) AND
        (Track.SubTrackCount > 0) AND NOT Track.Collapsed then
      begin
        if AEvent.Clicks < 2 then SetSubTracksExpanded(Track, NOT Track.SubTracksExpanded);
        Exit;
      end;
      if ((Track.ParentTrack = nil) AND (X < 22) AND (AEvent.Position.Y < Thumb.Top + 28)) OR (AEvent.Clicks >= 2) then
      begin
        Track.Collapsed:=NOT Track.Collapsed;
        ClampScroll;
      end else
      if FShowTrackButtons AND NOT Track.Collapsed then
      begin
        if GuiRectContains(HeaderButtonRect(Track, Thumb, True), AEvent.Position) then
        begin
          SetTrackLocked(Track, NOT Track.Locked);
          Exit;
        end;
        if GuiRectContains(HeaderButtonRect(Track, Thumb, False), AEvent.Position) then SetTrackMuted(Track, NOT Track.Muted);
      end;
    end;
    gthItem, gthLeftEdge, gthRightEdge:
    begin
      Item:=Hit.Item;
      if AEvent.Clicks >= 2 then
      begin
        if Assigned(FOnItemDblClick) then FOnItemDblClick(Self, Item);
        Exit;
      end;
      if gemCtrl IN AEvent.Modifiers then Item.Selected:=NOT Item.Selected
      else if NOT Item.Selected then
      begin
        ClearSelectionInternal;
        Item.Selected:=True;
      end;
      if Item.Selected AND NOT FReadOnly AND NOT Item.Locked AND NOT FModel.Tracks[Hit.TrackIndex].EffectiveLocked then
      begin
        FDragID:=Item.ID;
        FOriginalTrack:=Hit.TrackIndex;
        FPreviewTrack:=FOriginalTrack;
        FOriginalStart:=Item.StartTime;
        FOriginalDuration:=Item.Duration;
        FPreviewStart:=FOriginalStart;
        FPreviewDuration:=FOriginalDuration;
        FOperation:=opMove;
        if Hit.Part = gthLeftEdge then FOperation:=opLeft;
        if Hit.Part = gthRightEdge then FOperation:=opRight;
      end;
      if Assigned(FOnSelectionChanged) then FOnSelectionChanged(Self);
    end;
    gthLane, gthNone:
      if GuiRectContains(LaneRect, AEvent.Position) AND NOT (gemCtrl IN AEvent.Modifiers) then
      begin
        AEvent.Handled:=True;
        ClearSelection;
      end;
  end;
end;

procedure TGuiTimeline.HandleKey(var AEvent: TGuiEvent);
var Ctrl: Boolean;
begin
  Ctrl:=gemCtrl IN AEvent.Modifiers;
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
    $40000050: PlayheadTime:=FPlayhead - FSnapInterval;
    $4000004F: PlayheadTime:=FPlayhead + FSnapInterval;
    $4000004A: PlayheadTime:=0;
    $4000004D: PlayheadTime:=Duration;
    else AEvent.Handled:=False;
  end;
end;

procedure TGuiTimeline.HandleEvent(var AEvent: TGuiEvent);
var Guard: TEventGuard;
begin
  Guard.FPrevious:=FGuard;
  Guard.FAlive:=True;
  FGuard:=@Guard;
  try
    inherited;
    if NOT Guard.FAlive then Exit;
    if (AEvent.Kind IN [gekCancel, gekBlur]) OR NOT Enabled then
    begin
      CancelEdit;
      Exit;
    end;
    ClampScroll;
    case AEvent.Kind of
      gekMouseDown, gekMouseMove, gekMouseUp: HandlePointer(AEvent);
      gekKeyDown: HandleKey(AEvent);
      gekMouseWheel:
      begin
        if Editing then Exit;
        AEvent.Handled:=True;
        if gemCtrl IN AEvent.Modifiers then ZoomAt(Power(1.2, EnsureRange(AEvent.Delta.Y, -10, 10)), AEvent.Position.X)
        else if gemShift IN AEvent.Modifiers then ScrollX:=FScrollX - AEvent.Delta.Y * 60
        else
        begin
          ScrollY:=FScrollY - AEvent.Delta.Y * 40;
          ScrollX:=FScrollX - AEvent.Delta.X * 60;
        end;
      end;
    end;
  finally
    if Guard.FAlive then FGuard:=Guard.FPrevious;
  end;
end;

procedure TGuiTimeline.PaintRuler(ACanvas: TGuiCanvas);
var Rect, Ruler: TGuiRect;
    Tick, Interval: Int64;
    X: TGuiFloat;
    Count, I: Integer;
    Color: TGuiColor;
    SavedFont: String;
begin
  Rect:=LaneRect;
  Ruler:=GuiRect(Rect.Left, AbsoluteBounds.Top, Rect.Width, FRulerHeight);
  ACanvas.FillRect(Ruler, Style.BackgroundColor);
  ACanvas.PushClipRect(Ruler);
  try
    Interval:=RulerInterval;
    Tick:=(XToTime(Rect.Left) DIV Interval) * Interval;
    Count:=0;
    while (Tick <= Duration) AND (Count < 4096) do
    begin
      X:=TimeToX(Tick);
      if X > Rect.Left + Rect.Width then Break;
      X:=Floor(X);
      Color:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.28);
      ACanvas.FillRect(GuiRect(X, Ruler.Top + 1, 1, 9), Color);
      DrawControlText(ACanvas, FormatTime(Tick), GuiRect(X + 6, Ruler.Top + 11, 100, Max(0, Ruler.Height - 13)),
        GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.7));
      if Interval >= 5 then
        for I:=1 to 4 do
        begin
          X:=Floor(TimeToX(Tick + Round(Interval * I / 5)));
          if Tick + Round(Interval * I / 5) <= Duration then
            ACanvas.FillRect(GuiRect(X, Ruler.Top + 1, 1, 4), GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.15));
        end;
      Inc(Tick, Interval);
      Inc(Count);
    end;
  finally
    ACanvas.PopClipRect;
  end;
  Rect:=GuiRect(AbsoluteBounds.Left + 1, AbsoluteBounds.Top + 1, Max(0, Min(FHeaderWidth, AbsoluteBounds.Width) - 2),
    Max(0, FRulerHeight - 2));
  ACanvas.FillRect(Rect, GuiMixColor(Style.BackgroundColor, Style.ScrollTrackColor, 0.45));
  ACanvas.PushClipRect(Rect);
  SavedFont:=ACanvas.FontName;
  try
    ACanvas.FontName:=FontName;
    if FTimeFontName <> '' then ACanvas.FontName:=FTimeFontName;
    ACanvas.DrawText(FormatPosition(FPlayhead), Rect, Style.TextColor, ghtaCenter, gvtaCenter);
  finally
    ACanvas.FontName:=SavedFont;
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiTimeline.PaintClip(ACanvas: TGuiCanvas; AItem: TGuiTimelineItem; const ARect: TGuiRect; AMuted: Boolean; ACaptionInset: TGuiFloat);
var Color, TextColor: TGuiColor;
    Body, ImageRect, Visible, LabelRect, Source: TGuiRect;
    I, Index, LastIndex, J, Columns: Integer;
    X, Y, Height, Peak, Width, LabelHeight, Inset: TGuiFloat;
    Hot: Boolean;
    Caption: String;
begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) then Exit;
  Color:=AItem.Color;
  if AMuted OR AItem.Muted OR NOT Enabled then Color:=GuiMixColor(Color, Style.ScrollTrackColor, 0.65);
  TextColor:=GuiColor(238, 242, 246);
  if NOT Enabled then TextColor:=Style.DisabledTextColor;
  ACanvas.FillRoundedRect(ARect, 2, GuiMixColor(Color, GuiColor(0, 0, 0), 0.3));
  ACanvas.PushClipRect(GuiInflateRect(ARect, GuiBox(Min(1, Min(ARect.Width, ARect.Height) / 2))));
  try
    LabelHeight:=Min(20, ARect.Height);
    if (ARect.Height <= 32) AND (AItem.Thumbnail.Kind = gdkNone) AND (AItem.PeakCount = 0) then LabelHeight:=ARect.Height;
    Inset:=Min(ACaptionInset, Max(0, ARect.Height - 16));
    LabelHeight:=Min(ARect.Height, LabelHeight + Inset);
    LabelRect:=GuiRect(ARect.Left, ARect.Top + ARect.Height - LabelHeight, ARect.Width, LabelHeight);
    ACanvas.FillRect(LabelRect, Color);
    LabelRect.Height:=LabelRect.Height - Inset;
    Caption:=AItem.Caption;
    if FThumbnailMode = gtmFit then
    begin
      if LabelRect.Width < 42 then Caption:=''
      else Caption:=ACanvas.FitCaption(Caption, LabelRect.Width-14);
    end;
    DrawControlText(ACanvas, Caption, GuiRect(LabelRect.Left + 7, LabelRect.Top,
      Max(0, LabelRect.Width - 14), LabelRect.Height), TextColor);
    Body:=GuiRect(ARect.Left + 1, ARect.Top + 1, Max(0, ARect.Width - 2), Max(0, ARect.Height - LabelHeight - 2));
    if (Body.Height > 0) AND (Body.Width > 0) then
    begin
      if (AItem.Thumbnail.Kind <> gdkNone) AND (FThumbnailMode <> gtmNone) then
      begin
        ImageRect:=Body;
        if FThumbnailMode IN [gtmLeft, gtmTile] then ImageRect.Width:=Min(Body.Width, Body.Height * 1.78);
        if FThumbnailMode = gtmFit then
        begin
          Source:=AItem.Thumbnail.SourceRect;
          if (Source.Width > 0) AND (Source.Height > 0) then
          begin
            Width:=Min(Body.Width, Body.Height * Source.Width / Source.Height);
            ImageRect.Width:=Width;
            ImageRect.Height:=Width * Source.Height / Source.Width;
            ImageRect.Top:=Body.Top + (Body.Height - ImageRect.Height) / 2;
          end;
        end;
        ACanvas.PushClipRect(Body);
        try
          if FThumbnailMode = gtmTile then
          begin
            Visible:=GuiIntersectRect(Body, LaneRect);
            ImageRect.Left:=Body.Left + Max(0, Floor((Visible.Left - Body.Left) / ImageRect.Width)) * ImageRect.Width;
            I:=0;
            while (ImageRect.Left < Visible.Left + Visible.Width) AND (I < 4096) do
            begin
              ACanvas.DrawDrawable(AItem.Thumbnail, ImageRect);
              ImageRect.Left:=ImageRect.Left + ImageRect.Width;
              Inc(I);
            end;
          end else
            ACanvas.DrawDrawable(AItem.Thumbnail, ImageRect);
        finally
          ACanvas.PopClipRect;
        end;
      end;
      if AItem.PeakCount > 0 then
      begin
        Visible:=GuiIntersectRect(Body, LaneRect);
        Columns:=Min(4096, Max(0, Ceil(Visible.Width / 2)));
        if Columns > 0 then
        begin
          Width:=Visible.Width / Columns;
          Y:=Body.Top + Body.Height / 2;
          for I:=0 to Columns - 1 do
          begin
            X:=Visible.Left + I * Width;
            Index:=EnsureRange(Floor((X - Body.Left) / Body.Width * AItem.PeakCount), 0, AItem.PeakCount - 1);
            LastIndex:=EnsureRange(Ceil((X + Width - Body.Left) / Body.Width * AItem.PeakCount) - 1, Index, AItem.PeakCount - 1);
            Peak:=0;
            for J:=Index to LastIndex do Peak:=Max(Peak, AItem.Peaks[J]);
            Height:=Max(1, Peak * Body.Height * 0.88);
            ACanvas.FillRect(GuiRect(X, Y - Height / 2, Max(1, Width - 1), Height), GuiMixColor(Color, TextColor, 0.4));
          end;
        end;
      end;
    end;
    if AItem.Locked then DrawControlText(ACanvas, 'L', GuiRect(ARect.Left + ARect.Width - 17, ARect.Top + 2, 14, 18), TextColor);
  finally
    ACanvas.PopClipRect;
  end;
  Color:=GuiMixColor(Color, TextColor, 0.18);
  if AItem.Selected then Color:=FSelectionColor;
  if NOT Enabled then Color:=GuiMixColor(Color, Style.ScrollTrackColor, 0.65);
  ACanvas.DrawRoundedBorder(ARect, 2, 1, Color);
  Hot:=Enabled AND Assigned(Context) AND GuiRectContains(ARect, Context.MousePosition) AND (Context.HoveredControl = Self);
  if AItem.Selected AND (Hot OR Editing) AND (ARect.Width > 16) AND (ARect.Height > 16) then
  begin
    ACanvas.FillRect(GuiRect(ARect.Left + 2, ARect.Top + ARect.Height / 2 - 5, 2, 10), Color);
    ACanvas.FillRect(GuiRect(ARect.Left + ARect.Width - 4, ARect.Top + ARect.Height / 2 - 5, 2, 10), Color);
  end;
end;

function TGuiTimeline.HeaderButtonRect(ATrack: TGuiTimelineTrack; const AHeader: TGuiRect; ALock: Boolean): TGuiRect;
begin
  Result:=GuiRect(AHeader.Left + AHeader.Width - 57, AHeader.Top + 4, 22, 20);
  if ALock then Result.Left:=Result.Left + 28;
  if Assigned(ATrack.ParentTrack) then Result.Top:=AHeader.Top + Floor((AHeader.Height - 20) / 2);
end;

procedure TGuiTimeline.PaintTrackHeader(ACanvas: TGuiCanvas; ATrack: TGuiTimelineTrack; const AHeader: TGuiRect; ANumber: Integer);
var
  Badge, Title: String;
  Slash: Integer;
  Color, Line: TGuiColor;
  X, Y, W, Mid: TGuiFloat;
  R: TGuiRect;
  Parent: TGuiTimelineTrack;
  procedure StateButton(ALock, ASet, AEffective: Boolean; const ALabel: String);
  var Button: TGuiRect;
      Face: TGuiColor;
  begin
    Button:=HeaderButtonRect(ATrack, AHeader, ALock);
    Face:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.12);
    if ASet then Face:=FSelectionColor
    else if AEffective then Face:=GuiMixColor(Face, FSelectionColor, 0.5);
    ACanvas.FillRoundedRect(Button, 2, Face);
    DrawControlText(ACanvas, ALabel, Button, Style.TextColor, ghtaCenter);
  end;
begin
  Parent:=ATrack.ParentTrack;
  X:=AHeader.Left;
  Y:=AHeader.Top;
  W:=AHeader.Width;
  Title:=ATrack.Caption;
  case ATrack.Kind of
    gtkVideo: Color:=GuiColor(84, 145, 203);
    gtkAudio: Color:=GuiColor(78, 170, 121);
    gtkAutomation: Color:=GuiColor(208, 155, 83);
    else Color:=GuiColor(164, 132, 187);
  end;
  if Assigned(Parent) then
  begin
    Mid:=Y + Floor(AHeader.Height / 2);
    Line:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.32);
    ACanvas.FillRect(GuiRect(X + 14, Y, 1, Mid - Y + 1), Line);
    if Parent.SubTracks[Parent.SubTrackCount - 1] <> ATrack then
      ACanvas.FillRect(GuiRect(X + 14, Mid, 1, Y + AHeader.Height - Mid), Line);
    ACanvas.FillRect(GuiRect(X + 15, Mid, 8, 1), Line);
    X:=X + 27;
    if W >= 140 then
    begin
      case ATrack.Kind of
        gtkEffect: Badge:='FX';
        gtkAutomation: Badge:='A';
        gtkVideo: Badge:='V';
        gtkAudio: Badge:='AU';
        gtkSubtitle: Badge:='CC';
        gtkOverlay: Badge:='OV';
        else Badge:='+';
      end;
      R:=GuiRect(X, Mid - 9, 26, 18);
      ACanvas.FillRoundedRect(R, 3, GuiMixColor(Style.BackgroundColor, Color, 0.25));
      DrawControlText(ACanvas, Badge, R, Style.TextColor, ghtaCenter);
      X:=X + 33;
    end;
    W:=AHeader.Left + W - X - 63;
    if ATrack.Collapsed then W:=W + 56;
    if W > 0 then DrawControlText(ACanvas, ACanvas.FitCaption(Title, W), GuiRect(X, Mid - 10, W, 20), Style.TextColor);
  end else
  begin
    Badge:='T' + IntToStr(ANumber);
    if ATrack.Kind = gtkVideo then Badge:='V' + IntToStr(ANumber)
    else if ATrack.Kind = gtkAudio then Badge:='A' + IntToStr(ANumber);
    Slash:=Pos('/', Title);
    if (Slash > 1) AND (Slash < 6) then
    begin
      Badge:=Trim(Copy(Title, 1, Slash - 1));
      Title:=Trim(Copy(Title, Slash + 1, MaxInt));
    end;
    ACanvas.FillRect(GuiRect(X + 2, Y + 1, 2, Max(0, AHeader.Height - 2)), GuiMixColor(Color, Style.BackgroundColor, 0.3));
    R:=GuiRect(X + 26, Y + 4, 30, 19);
    if (W >= 128) OR ATrack.Collapsed then
    begin
      ACanvas.FillRoundedRect(R, 3, GuiMixColor(Color, Style.BackgroundColor, 0.8));
      ACanvas.DrawRoundedBorder(R, 3, 1, GuiMixColor(Color, Style.BackgroundColor, 0.45));
      DrawControlText(ACanvas, Badge, R, Style.TextColor, ghtaCenter);
    end;
    if (ATrack.SubTrackCount > 0) AND NOT ATrack.Collapsed then
    begin
      ACanvas.DrawChevron(GuiRect(X + 11, Y + 10, 7, 5), Style.TextColor, NOT ATrack.SubTracksExpanded);
      if W >= 158 then
      begin
        Badge:=IntToStr(ATrack.SubTrackCount) + ' lanes';
        if ATrack.SubTrackCount = 1 then Badge:='1 lane';
        DrawControlText(ACanvas, ACanvas.FitCaption(Badge, W - 122), GuiRect(X + 63, Y + 4, W - 122, 19), Style.DisabledTextColor);
      end;
    end else
      ACanvas.DrawChevron(GuiRect(X + 11, Y + 10, 7, 5), Style.DisabledTextColor, NOT ATrack.Collapsed);
    if ATrack.Collapsed then
      DrawControlText(ACanvas, Title, GuiRect(X + 64, Y + 3, Max(0, W - 70), 22), Style.TextColor)
    else
    begin
      ACanvas.FillRect(GuiRect(X, Y + 27, W, 1), Style.BorderColor);
      DrawControlText(ACanvas, Title, GuiRect(X + 12, Y + 29, Max(0, W - 20), 20), Style.TextColor);
      if AHeader.Height >= 68 then
      begin
        Title:=Format('%d clips', [ATrack.Count]);
        if ATrack.Count = 1 then Title:='1 clip';
        DrawControlText(ACanvas, Title, GuiRect(X + 12, Y + 49, Max(0, W - 20), 18), Style.DisabledTextColor);
      end;
    end;
  end;
  if FShowTrackButtons AND NOT ATrack.Collapsed then
  begin
    StateButton(False, ATrack.Muted, ATrack.EffectiveMuted, 'M');
    StateButton(True, ATrack.Locked, ATrack.EffectiveLocked, 'L');
  end;
end;

procedure TGuiTimeline.PaintTracks(ACanvas: TGuiCanvas);
var Rect, Row, Clip, Header: TGuiRect;
    Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    I, J, ResizeIndex, LastTrack: Integer;
    Y, Height, X, CaptionInset: TGuiFloat;
    Tick, Interval: Int64;
    Color, LaneColor: TGuiColor;
    Number: Integer;
begin
  Number:=0;
  Rect:=LaneRect;
  { Reserve caption clearance only on the last visible track. Its label stays
    fixed relative to the clip throughout a vertical drag. }
  LastTrack:=FModel.Count - 1;
  CaptionInset:=0;
  if OverlayScrollBars AND (ContentWidth > Rect.Width) then
  begin
    while (LastTrack >= 0) AND (TrackHeight(LastTrack) <= 0) do Dec(LastTrack);
    CaptionInset:=Max(0, HorizontalTrack.Height - 4 - Max(0, Rect.Height - ContentHeight));
  end;
  Y:=Rect.Top - FScrollY;
  ResizeIndex:=-1;
  if (FOperation = opTrackResize) AND (ResizeTrack <> nil) then ResizeIndex:=FOriginalTrack
  else if Assigned(Context) AND (Context.HoveredControl = Self) AND
    NOT GuiRectContains(HorizontalTrack, Context.MousePosition) AND NOT GuiRectContains(VerticalTrack, Context.MousePosition) then
    ResizeIndex:=TrackResizeAt(Context.MousePosition);
  ACanvas.PushClipRect(GuiRect(AbsoluteBounds.Left, Rect.Top, AbsoluteBounds.Width, Rect.Height));
  try
    for I:=0 to FModel.Count - 1 do
    begin
      Track:=FModel.Tracks[I];
      if Track.ParentTrack = nil then Inc(Number);
      Height:=TrackHeight(I);
      if Height <= 0 then Continue;
      if (Y + Height >= Rect.Top) AND (Y < Rect.Top + Rect.Height) then
      begin
        Row:=GuiRect(Rect.Left, Y, Rect.Width, Height);
        LaneColor:=Style.BackgroundColor;
        if Assigned(Track.ParentTrack) then LaneColor:=GuiMixColor(LaneColor, Style.TextColor, 0.035);
        ACanvas.FillRect(Row, LaneColor);
        Header:=GuiRect(AbsoluteBounds.Left, Y, Max(0, Rect.Left - AbsoluteBounds.Left), Height);
        ACanvas.FillRect(Header, GuiMixColor(Style.BackgroundColor, Style.ScrollTrackColor, 0.45));
        ACanvas.PushClipRect(Header);
        try
          PaintTrackHeader(ACanvas, Track, Header, Number);
        finally
          ACanvas.PopClipRect;
        end;
        ACanvas.PushClipRect(Row);
        try
          Interval:=RulerInterval;
          Tick:=(XToTime(Rect.Left) DIV Interval) * Interval;
          J:=0;
          while (Tick <= Duration) AND (J < 4096) do
          begin
            X:=TimeToX(Tick);
            if X > Rect.Left + Rect.Width then Break;
            Color:=GuiMixColor(LaneColor, Style.TextColor, 0.07);
            if X >= Rect.Left + 1 then ACanvas.FillRect(GuiRect(X, Y, 1, Height), Color);
            Inc(Tick, Interval);
            Inc(J);
          end;
          for J:=0 to Track.Count - 1 do
          begin
            Item:=Track.Items[J];
            if Editing AND (Item.ID = FDragID) then Continue;
            Clip:=GuiRect(TimeToX(Item.StartTime), Y + 4,
              Max(1.0, Item.Duration / 1000 * FPixelsPerSecond), Max(0, Height - 8));
            if (Clip.Left + Clip.Width >= Rect.Left) AND (Clip.Left < Rect.Left + Rect.Width) then
              PaintClip(ACanvas, Item, Clip, Track.EffectiveMuted, IfThen(I = LastTrack, CaptionInset, 0));
          end;
        finally
          ACanvas.PopClipRect;
        end;
        ACanvas.FillRect(GuiRect(Rect.Left, Y + Height - 1, Rect.Width, 1),
          GuiMixColor(LaneColor, Style.ScrollTrackColor, 0.4));
        ACanvas.FillRect(GuiRect(AbsoluteBounds.Left, Y + Height - 1, Header.Width, 1), Style.BorderColor);
        if I = ResizeIndex then
          ACanvas.FillRect(GuiRect(AbsoluteBounds.Left, Y + Height - 1, Header.Width + Rect.Width, 1), FSelectionColor);
      end;
      Y:=Y + Height;
    end;
    if Editing then
    begin
      Item:=FModel.FindItem(FDragID, I);
      if (Item <> nil) AND (FPreviewTrack >= 0) AND (FPreviewTrack < FModel.Count) then
      begin
        Clip:=GuiRect(TimeToX(FPreviewStart), TrackToY(FPreviewTrack) + 4,
          Max(1.0, FPreviewDuration / 1000 * FPixelsPerSecond), Max(0, TrackHeight(FPreviewTrack) - 8));
        ACanvas.PushClipRect(Rect);
        try
          PaintClip(ACanvas, Item, Clip, FModel.Tracks[FPreviewTrack].EffectiveMuted, IfThen(FPreviewTrack = LastTrack, CaptionInset, 0));
        finally
          ACanvas.PopClipRect;
        end;
      end;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiTimeline.PaintSelf(ACanvas: TGuiCanvas);
var Rect, Clip: TGuiRect;
    X, Y: TGuiFloat;
    I: Integer;
    Color: TGuiColor;
begin
  ClampScroll;
  Rect:=AbsoluteBounds;
  if (Rect.Width <= 0) OR (Rect.Height <= 0) then Exit;
  ACanvas.PushClipRect(Rect);
  try
    ACanvas.FillRect(Rect, Style.BackgroundColor);
    PaintTracks(ACanvas);
    PaintRuler(ACanvas);
    Clip:=LaneRect;
    { The fixed dividers span the entire timeline, including the scrollbar gutters. }
    if Rect.Height > FRulerHeight then
      ACanvas.FillRect(GuiRect(Rect.Left, Clip.Top - 1, Rect.Width, 1), Style.BorderColor);
    if Rect.Width > FHeaderWidth then
      ACanvas.FillRect(GuiRect(Clip.Left - 1, Rect.Top, 1, Rect.Height), Style.BorderColor);
    Clip.Top:=Rect.Top;
    Clip.Height:=FRulerHeight + Clip.Height;
    ACanvas.PushClipRect(Clip);
    try
      X:=Floor(TimeToX(FPlayhead));
      Color:=FPlayheadColor;
      if NOT Enabled then Color:=Style.DisabledTextColor;
      ACanvas.FillRect(GuiRect(X, Rect.Top + 10, 1, Max(0, Clip.Height - 10)), Color);
      ACanvas.FillRect(GuiRect(X - 5, Rect.Top + 1, 11, 5), Color);
      for I:=0 to 4 do ACanvas.FillRect(GuiRect(X - 4 + I, Rect.Top + 6 + I, 9 - I * 2, 1), Color);
    finally
      ACanvas.PopClipRect;
    end;
    if ContentWidth > Clip.Width then
      PaintScrollBar(ACanvas, HorizontalTrack, ScrollThumb(True), goHorizontal, FOperation = opScrollX, OverlayScrollBars);
    if ContentHeight > LaneRect.Height then
      PaintScrollBar(ACanvas, VerticalTrack, ScrollThumb(False), goVertical, FOperation = opScrollY, OverlayScrollBars);
    if (FInsertTrack >= 0) AND (FInsertTrack < FModel.Count) then
    begin
      Clip:=LaneRect;
      X:=Floor(TimeToX(FInsertTime));
      Y:=TrackToY(FInsertTrack);
      ACanvas.PushClipRect(Clip);
      try
        ACanvas.FillRect(GuiRect(X-1, Y, 3, TrackHeight(FInsertTrack)), FSelectionColor);
        ACanvas.FillConvexPolygon([GuiPoint(X-5,Y),GuiPoint(X+6,Y),GuiPoint(X,Y+6)], FSelectionColor);
      finally
        ACanvas.PopClipRect;
      end;
    end;
    if FShowFrame then ACanvas.DrawBorder(Rect, 1, Style.BorderColor);
    if Focused AND FocusVisible AND ShowFocus then GuiPaintFocusIndicator(ACanvas, Rect, Style);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
