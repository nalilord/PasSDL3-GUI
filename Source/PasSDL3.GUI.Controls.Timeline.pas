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
    procedure PaintTracks(ACanvas: TGuiCanvas);
    procedure PaintClip(ACanvas: TGuiCanvas; AItem: TGuiTimelineItem; const ARect: TGuiRect; AMuted: Boolean);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function SuppressReleaseClick: Boolean; override;
    function AddTrack(const ACaption: String; AKind: TGuiTimelineTrackKind = gtkGeneric): TGuiTimelineTrack;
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
    procedure SetTrackHeight(ATrack: TGuiTimelineTrack; AValue: TGuiFloat);
    procedure SetItemLocked(AItem: TGuiTimelineItem; AValue: Boolean);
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

function TGuiTimeline.LaneRect: TGuiRect;
var Rect: TGuiRect;
    Bar, W, H: TGuiFloat;
    Horizontal, Vertical: Boolean;
begin
  Rect:=AbsoluteBounds;
  Bar:=Max(10, Style.ScrollBarSize);
  W:=Max(0, Rect.Width - FHeaderWidth);
  H:=Max(0, Rect.Height - FRulerHeight);
  Horizontal:=True;
  Vertical:=True;
  if FAutoHideScrollBars then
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
  if NOT FModel.Tracks[AIndex].Visible then Exit;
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
  if FReadOnly OR NOT Enabled then Exit;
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
  if (Result.ID <> FResizeTrackID) OR NOT Result.Visible OR Result.Collapsed OR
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
  if FAutoHideScrollBars then Result:=RoundTo(Result, -4);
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
  Outer:=AbsoluteBounds;
  Result:=GuiRect(Rect.Left, Rect.Top + Rect.Height, Rect.Width, Max(0, Outer.Top + Outer.Height - Rect.Top - Rect.Height));
end;

function TGuiTimeline.VerticalTrack: TGuiRect;
var Rect, Outer: TGuiRect;
begin
  Rect:=LaneRect;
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
  ResizeIndex:=TrackResizeAt(APoint);
  if ResizeIndex >= 0 then
  begin
    Result.Part:=gthTrackResize;
    Result.TrackIndex:=ResizeIndex;
    Exit;
  end;
  if GuiRectContains(HorizontalTrack, APoint) then Result.Part:=gthHorizontalScroll
  else if GuiRectContains(VerticalTrack, APoint) then Result.Part:=gthVerticalScroll
  else if (APoint.Y < Rect.Top) AND (APoint.X >= Rect.Left) then Result.Part:=gthRuler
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
  if (Hit.Item <> nil) AND (FReadOnly OR Hit.Item.Locked OR FModel.Tracks[Hit.TrackIndex].Locked) then Exit;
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
  if NOT FAutoHideScrollBars OR (ContentHeight > AbsoluteBounds.Height - FRulerHeight) then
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
    if FModel.Tracks[I].Visible then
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
  if FModel.Tracks[ATrack].Locked OR NOT FModel.Tracks[ATrack].Visible then Exit;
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
var I: Integer;
    Distance, Candidate: Int64;
    Item: TGuiTimelineItem;
  procedure Test(ATime: Int64);
  begin
    if (ATime >= 0) AND (ATime <= Duration) AND (Abs(ATime - AValue) < Distance) then
    begin
      Result:=ATime;
      Distance:=Abs(ATime - AValue);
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
    for I:=0 to FModel.Tracks[ATrack].Count - 1 do
    begin
      Item:=FModel.Tracks[ATrack].Items[I];
      if Item <> AIgnore then
      begin
        Test(Item.StartTime);
        Test(Item.EndTime);
        Test(Item.StartTime - ALength);
        Test(Item.EndTime - ALength);
      end;
    end;
end;

function TGuiTimeline.TryMoveItem(AItem: TGuiTimelineItem; ATrack: Integer; AStart: TGuiTimelineTime): Boolean;
var Index: Integer;
    Before: TGuiTimelineModel;
begin
  Result:=False;
  if FReadOnly OR (AItem = nil) then Exit;
  if FModel.FindItem(AItem.ID, Index) <> AItem then Exit;
  if AItem.Locked OR FModel.Tracks[Index].Locked OR NOT Fits(AItem, ATrack, AStart, AItem.Duration) then Exit;
  if (Index = ATrack) AND (AStart = AItem.StartTime) then Exit;
  Before:=FModel.Clone;
  FModel.MoveItem(AItem, FModel.Tracks[ATrack]);
  AItem.StartTime:=AStart;
  Result:=True;
  Changed(Before);
end;

function TGuiTimeline.TryTrimItem(AItem: TGuiTimelineItem; AStart, ADuration: TGuiTimelineTime): Boolean;
var Index: Integer;
    Before: TGuiTimelineModel;
begin
  Result:=False;
  if FReadOnly OR (AItem = nil) then Exit;
  if FModel.FindItem(AItem.ID, Index) <> AItem then Exit;
  if AItem.Locked OR NOT Fits(AItem, Index, AStart, ADuration) then Exit;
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
    if Track.Locked OR NOT Track.Visible then Continue;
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
  for I:=0 to FModel.Count - 1 do
  begin
    Track:=FClipboard.AddTrack(FModel.Tracks[I].Caption, FModel.Tracks[I].Kind);
    if FModel.Tracks[I].Visible then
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
var I, J, K: Integer;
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
  // Validate every destination before changing selection or adding any clips.
  for I:=0 to FClipboard.Count - 1 do
    for J:=0 to FClipboard.Tracks[I].Count - 1 do
    begin
      Item:=FClipboard.Tracks[I].Items[J];
      if NOT Fits(nil, I, FPlayhead + Item.StartTime - First, Item.Duration) then Exit;
      for K:=0 to J - 1 do
        if (Item.StartTime < FClipboard.Tracks[I].Items[K].EndTime) AND
          (Item.EndTime > FClipboard.Tracks[I].Items[K].StartTime) then Exit;
    end;
  Before:=FModel.Clone;
  ClearSelectionInternal;
  for I:=0 to FClipboard.Count - 1 do
    for J:=0 to FClipboard.Tracks[I].Count - 1 do
    begin
      Item:=FClipboard.Tracks[I].Items[J];
      Start:=FPlayhead + Item.StartTime - First;
      Added:=FModel.DuplicateItem(Item, FModel.Tracks[I]);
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

procedure TGuiTimeline.CancelEdit;
var Resizing: Boolean;
begin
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
  if Item.Locked OR FModel.Tracks[Index].Locked OR (Index <> FOriginalTrack) OR
    (Item.StartTime <> FOriginalStart) OR (Item.Duration <> FOriginalDuration) then
  begin
    CancelEdit;
    Exit;
  end;
  Delta:=Round((APoint.X - FStartMouse.X + FScrollX - FStartScrollX) * 1000 / FPixelsPerSecond);
  Start:=FOriginalStart;
  Stop:=Start + FOriginalDuration;
  Track:=Index;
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
    Item: TGuiTimelineItem;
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
      else if Hit.TrackIndex >= 0 then Hint:=FModel.Tracks[Hit.TrackIndex].Hint;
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
      if ((X < 22) AND (AEvent.Position.Y < TrackToY(Hit.TrackIndex) + 28)) OR (AEvent.Clicks >= 2) then
      begin
        Track.Collapsed:=NOT Track.Collapsed;
        ClampScroll;
      end else
      if NOT Track.Collapsed then
      begin
        Thumb:=GuiRect(Rect.Left - 29, TrackToY(Hit.TrackIndex) + 4, 22, 20);
        if GuiRectContains(Thumb, AEvent.Position) then
        begin
          SetTrackLocked(Track, NOT Track.Locked);
          Exit;
        end;
        Thumb.Left:=Rect.Left - 57;
        if GuiRectContains(Thumb, AEvent.Position) then SetTrackMuted(Track, NOT Track.Muted);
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
      if Item.Selected AND NOT FReadOnly AND NOT Item.Locked AND NOT FModel.Tracks[Hit.TrackIndex].Locked then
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
  ACanvas.FillRect(GuiRect(Ruler.Left, Ruler.Top + Ruler.Height - 1, Ruler.Width, 1), Style.BorderColor);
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

procedure TGuiTimeline.PaintClip(ACanvas: TGuiCanvas; AItem: TGuiTimelineItem; const ARect: TGuiRect; AMuted: Boolean);
var Color, TextColor: TGuiColor;
    Body, ImageRect, Visible, LabelRect: TGuiRect;
    I, Index, LastIndex, J, Columns: Integer;
    X, Y, Height, Peak, Width, LabelHeight: TGuiFloat;
    Hot: Boolean;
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
    LabelRect:=GuiRect(ARect.Left, ARect.Top + ARect.Height - LabelHeight, ARect.Width, LabelHeight);
    ACanvas.FillRect(LabelRect, Color);
    DrawControlText(ACanvas, AItem.Caption, GuiRect(LabelRect.Left + 7, LabelRect.Top,
      Max(0, LabelRect.Width - 14), LabelRect.Height), TextColor);
    Body:=GuiRect(ARect.Left + 1, ARect.Top + 1, Max(0, ARect.Width - 2), Max(0, ARect.Height - LabelHeight - 2));
    if (Body.Height > 0) AND (Body.Width > 0) then
    begin
      if (AItem.Thumbnail.Kind <> gdkNone) AND (FThumbnailMode <> gtmNone) then
      begin
        ImageRect:=Body;
        if FThumbnailMode IN [gtmLeft, gtmTile] then ImageRect.Width:=Min(Body.Width, Body.Height * 1.78);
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

procedure TGuiTimeline.PaintTracks(ACanvas: TGuiCanvas);
var Rect, Row, Clip, Header, ButtonRect: TGuiRect;
    Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    I, J, ResizeIndex: Integer;
    Y, Height, X: TGuiFloat;
    Tick, Interval: Int64;
    Color, LaneColor: TGuiColor;
    Badge, Title: String;
    Slash: Integer;
begin
  Rect:=LaneRect;
  Y:=Rect.Top - FScrollY;
  ResizeIndex:=-1;
  if (FOperation = opTrackResize) AND (ResizeTrack <> nil) then ResizeIndex:=FOriginalTrack
  else if Assigned(Context) AND (Context.HoveredControl = Self) then ResizeIndex:=TrackResizeAt(Context.MousePosition);
  ACanvas.PushClipRect(GuiRect(AbsoluteBounds.Left, Rect.Top, AbsoluteBounds.Width, Rect.Height));
  try
    for I:=0 to FModel.Count - 1 do
    begin
      Track:=FModel.Tracks[I];
      Height:=TrackHeight(I);
      if Height <= 0 then Continue;
      if (Y + Height >= Rect.Top) AND (Y < Rect.Top + Rect.Height) then
      begin
        Row:=GuiRect(Rect.Left, Y, Rect.Width, Height);
        LaneColor:=Style.BackgroundColor;
        ACanvas.FillRect(Row, LaneColor);
        Header:=GuiRect(AbsoluteBounds.Left, Y, Max(0, Rect.Left - AbsoluteBounds.Left), Height);
        ACanvas.FillRect(Header, GuiMixColor(Style.BackgroundColor, Style.ScrollTrackColor, 0.45));
        ACanvas.FillRect(GuiRect(Header.Left + Header.Width - 1, Y, 1, Height), Style.BorderColor);
        ACanvas.PushClipRect(Header);
        try
          Title:=Track.Caption;
          Slash:=Pos('/', Title);
          Badge:='T' + IntToStr(I + 1);
          if Track.Kind = gtkVideo then Badge:='V' + IntToStr(I + 1)
          else if Track.Kind = gtkAudio then Badge:='A' + IntToStr(I + 1);
          if (Slash > 1) AND (Slash < 6) then
          begin
            Badge:=Trim(Copy(Title, 1, Slash - 1));
            Title:=Trim(Copy(Title, Slash + 1, MaxInt));
          end;
          case Track.Kind of
            gtkVideo: Color:=GuiColor(84, 145, 203);
            gtkAudio: Color:=GuiColor(78, 170, 121);
            else Color:=GuiColor(164, 132, 187);
          end;
          ACanvas.FillRect(GuiRect(Header.Left + 2, Y + 1, 2, Max(0, Height - 2)), GuiMixColor(Color, LaneColor, 0.3));
          ButtonRect:=GuiRect(Header.Left + 26, Y + 4, 30, 19);
          if (Header.Width >= 128) OR Track.Collapsed then
          begin
            ACanvas.FillRoundedRect(ButtonRect, 3, GuiMixColor(Color, LaneColor, 0.8));
            ACanvas.DrawRoundedBorder(ButtonRect, 3, 1, GuiMixColor(Color, LaneColor, 0.45));
            DrawControlText(ACanvas, Badge, ButtonRect, Style.TextColor, ghtaCenter);
          end;
          ACanvas.DrawChevron(GuiRect(Header.Left + 11, Y + 10, 7, 5), Style.DisabledTextColor, NOT Track.Collapsed);
          if Track.Collapsed then
            DrawControlText(ACanvas, Title, GuiRect(Header.Left + 64, Y + 3, Max(0, Header.Width - 70), 22), Style.TextColor);
          if NOT Track.Collapsed then
          begin
            ButtonRect:=GuiRect(Rect.Left - 57, Y + 4, 22, 20);
            Color:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.12);
            ACanvas.FillRoundedRect(ButtonRect, 2, Color);
            if Track.Muted then ACanvas.FillRoundedRect(ButtonRect, 2, FSelectionColor);
            DrawControlText(ACanvas, 'M', ButtonRect, Style.TextColor, ghtaCenter);
            ButtonRect.Left:=Rect.Left - 29;
            ACanvas.FillRoundedRect(ButtonRect, 2, Color);
            if Track.Locked then ACanvas.FillRoundedRect(ButtonRect, 2, FSelectionColor);
            DrawControlText(ACanvas, 'L', ButtonRect, Style.TextColor, ghtaCenter);
            ACanvas.FillRect(GuiRect(Header.Left, Y + 27, Header.Width, 1), Style.BorderColor);
            DrawControlText(ACanvas, Title, GuiRect(Header.Left + 12, Y + 29, Max(0, Header.Width - 20), 20), Style.TextColor);
            if Height >= 68 then
          begin
            Title:=Format('%d clips', [Track.Count]);
            if Track.Count = 1 then Title:='1 clip';
            DrawControlText(ACanvas, Title, GuiRect(Header.Left + 12, Y + 49,
              Max(0, Header.Width - 20), 18), Style.DisabledTextColor);
          end;
          end;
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
              PaintClip(ACanvas, Item, Clip, Track.Muted);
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
          PaintClip(ACanvas, Item, Clip, FModel.Tracks[FPreviewTrack].Muted);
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
    X: TGuiFloat;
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
    Clip.Top:=Rect.Top;
    Clip.Height:=FRulerHeight + LaneRect.Height;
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
    if ContentWidth > LaneRect.Width then PaintScrollBar(ACanvas, HorizontalTrack, ScrollThumb(True), goHorizontal, FOperation = opScrollX);
    if ContentHeight > LaneRect.Height then PaintScrollBar(ACanvas, VerticalTrack, ScrollThumb(False), goVertical, FOperation = opScrollY);
    if FShowFrame then ACanvas.DrawBorder(Rect, 1, Style.BorderColor);
    if Focused AND FocusVisible AND ShowFocus then GuiPaintFocusIndicator(ACanvas, Rect, Style);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
