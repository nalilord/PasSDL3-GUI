program TimelineTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Timeline;

type
  TProbeCanvas = class(TGuiCanvas)
  private
    FDepth, FCalls: Integer;
  public
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor); override;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontal: TGuiHorizontalTextAlign; AVertical: TGuiVerticalTextAlign); override;
    procedure PushClipRect(const ARect: TGuiRect); override;
    procedure PopClipRect; override;
    property Depth: Integer read FDepth;
    property Calls: Integer read FCalls;
  end;
  TObserver = class
  private
    FCount: Integer;
  public
    procedure Changed(Sender: TGuiControl);
    procedure DestroySender(Sender: TGuiControl);
    property Count: Integer read FCount;
  end;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure TProbeCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  if IsNan(ARect.Left) OR IsNan(ARect.Top) OR IsInfinite(ARect.Width) OR IsInfinite(ARect.Height) OR
    (ARect.Width < 0) OR (ARect.Height < 0) then raise Exception.Create('Invalid timeline geometry');
  Inc(FCalls);
end;

procedure TProbeCanvas.DrawBorder(const ARect: TGuiRect; AWidth: TGuiFloat; const AColor: TGuiColor);
begin
  FillRect(ARect, AColor);
end;

procedure TProbeCanvas.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
begin
  FillRect(ARect, GuiColor(0, 0, 0));
end;

procedure TProbeCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontal: TGuiHorizontalTextAlign; AVertical: TGuiVerticalTextAlign);
begin
  FillRect(ARect, AColor);
end;

procedure TProbeCanvas.PushClipRect(const ARect: TGuiRect);
begin
  Inc(FDepth);
  FillRect(ARect, GuiColor(0, 0, 0));
end;

procedure TProbeCanvas.PopClipRect;
begin
  Dec(FDepth);
  if FDepth < 0 then raise Exception.Create('Unbalanced timeline clip');
end;

procedure TObserver.Changed(Sender: TGuiControl);
begin
  Inc(FCount);
end;

procedure TObserver.DestroySender(Sender: TGuiControl);
begin
  Inc(FCount);
  Sender.Free;
end;

procedure PointerEvent(AContext: TGuiContext; AKind: TGuiEventKind; X, Y: Single;
  AModifiers: TGuiEventModifiers = []; AButton: TGuiMouseButton = gmbLeft);
var Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=AKind;
  Event.Position:=GuiPoint(X, Y);
  Event.Button:=AButton;
  Event.Modifiers:=AModifiers;
  AContext.ProcessEvent(Event);
end;

procedure Key(AContext: TGuiContext; ACode: Integer; AModifiers: TGuiEventModifiers = []);
var Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=gekKeyDown;
  Event.KeyCode:=ACode;
  Event.Modifiers:=AModifiers;
  AContext.ProcessEvent(Event);
end;

procedure TestModelAndHistory;
var Timeline: TGuiTimeline;
    A, B: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    ID: Int64;
    Index, I: Integer;
    Failed: Boolean;
    Stream: TMemoryStream;
    CopyModel: TGuiTimelineModel;
begin
  Timeline:=TGuiTimeline.Create;
  Stream:=TMemoryStream.Create;
  CopyModel:=TGuiTimelineModel.Create;
  try
    Timeline.Duration:=20000;
    A:=Timeline.AddTrack('Video', gtkVideo);
    B:=Timeline.AddTrack('Audio', gtkAudio);
    Item:=Timeline.AddItem(A, 'Opening', 1000, 2000);
    Item.Hint:='clip hint';
    Item.Color:=GuiColor(1, 2, 3, 4);
    Item.SetPeaks([0.1, 0.8, 0.2]);
    ID:=Item.ID;
    Timeline.AddItem(A, 'Neighbour', 5000, 2000);
    Check(NOT Timeline.TryMoveItem(Item, 0, 4000), 'Occupied destinations reject a move without modifying history');
    Check((Item.StartTime = 1000) AND NOT Timeline.CanUndo, 'Rejected edits retain span and history');
    Check(Timeline.TryMoveItem(Item, 1, 3000), 'Move to another track commits');
    Check((A.Count = 1) AND (B.Count = 1) AND (Item.ID = ID), 'Cross-track movement preserves identity and ownership');
    Timeline.Undo;
    Item:=Timeline.Model.FindItem(ID, Index);
    Check((Item <> nil) AND (Index = 0) AND (Item.StartTime = 1000), 'Undo restores track, span and stable ID');
    Check((Item.PeakCount = 3) AND (Abs(Item.Peaks[1] - 0.8) < 0.001), 'History deeply copies waveform data');
    Timeline.Redo;
    Item:=Timeline.Model.FindItem(ID, Index);
    Check((Index = 1) AND (Item.StartTime = 3000), 'Redo restores the moved clip');
    Check(Timeline.TryTrimItem(Item, 3200, 1500), 'Trim uses millisecond precision');
    Check(NOT Timeline.TryTrimItem(Item, -1, 20) AND NOT Timeline.TryTrimItem(Item, 19000, 2000), 'Trim rejects out-of-range spans');
    Timeline.SetItemLocked(Item, True);
    Check(NOT Timeline.TryMoveItem(Item, 0, 0), 'Locked clip cannot move');
    Timeline.SetItemLocked(Item, False);
    B:=Timeline.Model.Tracks[1];
    Timeline.SetTrackLocked(B, True);
    Check(NOT Timeline.TryTrimItem(Item, 3300, 1200), 'Locked source track cannot trim');
    Timeline.SetTrackLocked(B, False);
    Timeline.SetTrackLocked(Timeline.Model.Tracks[0], True);
    Check(NOT Timeline.TryMoveItem(Item, 0, 0), 'Locked destination track cannot accept a clip');
    Timeline.SetTrackLocked(Timeline.Model.Tracks[0], False);
    Item.Selected:=True;
    Timeline.CopySelected;
    Timeline.PlayheadTime:=10000;
    Timeline.Paste;
    Check((B.Count = 2) AND (B.Items[1].StartTime = 10000) AND (B.Items[1].ID <> ID), 'Paste at playhead allocates independent identities');
    Timeline.Paste;
    Check(B.Count = 2, 'Paste into occupied space is atomic and rejected');
    Timeline.ReadOnly:=True;
    Timeline.DeleteSelected;
    Timeline.Undo;
    Check(B.Count = 2, 'Read-only blocks destructive commands and history');
    Timeline.ReadOnly:=False;
    Timeline.DeleteSelected;
    Check(B.Count = 1, 'Delete affects the editable selection');
    Timeline.Model.SaveToStream(Stream);
    Stream.Position:=0;
    CopyModel.LoadFromStream(Stream);
    Check((CopyModel.Count = 2) AND (CopyModel.Tracks[1].Items[0].StartTime = 3200) AND
      (CopyModel.Tracks[1].Items[0].Hint = 'clip hint') AND (CopyModel.Tracks[1].Items[0].Color.A = 4), 'Versioned timeline data round trips');
    Check(CopyModel.Tracks[1].Items[0].PeakCount = 0, 'Persistence excludes caller-supplied media caches');
    Stream.Size:=12;
    Stream.Position:=0;
    Failed:=False;
    try
      CopyModel.LoadFromStream(Stream);
    except
      on E: EReadError do Failed:=True;
    end;
    Check(Failed AND (CopyModel.Count = 2), 'Truncated load leaves the destination model intact');
    for I:=0 to 8 do
    begin
      Failed:=False;
      try
        case I of
          0: Item.SetSpan(-1, 1);
          1: Item.Duration:=0;
          2: Item.SetPeaks([NaN]);
          3: Timeline.PixelsPerSecond:=NaN;
          4: Timeline.ScrollX:=Infinity;
          5: Timeline.SnapInterval:=0;
          6: B.Height:=-1;
          7: Timeline.Duration:=100;
          8: Timeline.AddItem(B, 'Invalid', High(Int64), 1);
        end;
      except
        on E: EArgumentException do Failed:=True;
      end;
      Check(Failed, 'Invalid timeline input rejected ' + IntToStr(I));
    end;
  finally
    CopyModel.Free;
    Stream.Free;
    Timeline.Free;
  end;
end;

procedure TestInput;
var Context: TGuiContext;
    Timeline: TGuiTimeline;
    Item: TGuiTimelineItem;
    Track: TGuiTimelineTrack;
    Observer: TObserver;
    X, Y: Single;
    ID: Int64;
    Index: Integer;
begin
  Context:=TGuiContext.Create;
  Observer:=TObserver.Create;
  try
    Context.Resize(1200, 700);
    Timeline:=TGuiTimeline.Create;
    Timeline.Bounds:=GuiRect(20, 20, 900, 400);
    Context.Root.Add(Timeline);
    Timeline.PixelsPerSecond:=100;
    Timeline.SnapEnabled:=False;
    Track:=Timeline.AddTrack('Video');
    Item:=Timeline.AddItem(Track, 'Clip', 1000, 2000);
    ID:=Item.ID;
    Timeline.AddItem(Track, 'Neighbour', 5000, 1000);
    Timeline.AddTrack('Audio');
    Timeline.OnChange:=Observer.Changed;
    X:=Timeline.TimeToX(1500);
    Y:=Timeline.TrackToY(0) + 30;
    PointerEvent(Context, gekMouseDown, X, Y);
    Check(Timeline.Editing AND (Context.CapturedControl = Timeline), 'Context captures clip drag');
    PointerEvent(Context, gekMouseMove, X + 100, Y);
    Check((Item.StartTime = 1000) AND (Observer.Count = 0), 'Drag preview does not mutate model or emit commits');
    Key(Context, 27);
    Check(NOT Timeline.Editing AND (Item.StartTime = 1000) AND NOT Timeline.CanUndo, 'Escape discards the preview without a history entry');
    PointerEvent(Context, gekMouseUp, X + 100, Y);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X + 100, Y);
    PointerEvent(Context, gekMouseUp, X + 100, Y);
    Check((Item.StartTime = 2000) AND (Observer.Count = 1), 'Release commits one complete gesture');
    Key(Context, Ord('z'), [gemCtrl]);
    Item:=Timeline.Model.FindItem(ID, Index);
    Check(Item.StartTime = 1000, 'Ctrl+Z reaches timeline history through focus routing');
    X:=Timeline.TimeToX(Item.EndTime) - 1;
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X + 400, Y);
    PointerEvent(Context, gekMouseUp, X + 400, Y);
    Check(Item.EndTime = 5000, 'Right-edge trim stops exactly at the next clip');
    X:=Timeline.TimeToX(Item.StartTime) + 1;
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, -100, Y);
    PointerEvent(Context, gekMouseUp, -100, Y);
    Check((Item.StartTime = 0) AND (Item.EndTime = 5000), 'Captured left trim outside bounds clamps at zero');
    X:=Timeline.TimeToX(1000);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X + 20, Timeline.TrackToY(1) + 30);
    Context.CancelInput;
    Check(NOT Timeline.Editing AND (Timeline.Model.Tracks[0].Count = 2), 'Input cancellation discards cross-track preview');
    Timeline.ReadOnly:=True;
    PointerEvent(Context, gekMouseDown, Timeline.TimeToX(3000), Timeline.AbsoluteBounds.Top + 10);
    PointerEvent(Context, gekMouseUp, Timeline.TimeToX(3000), Timeline.AbsoluteBounds.Top + 10);
    Check(Timeline.PlayheadTime = 3000, 'Read-only still allows scrubbing');
    Timeline.ReadOnly:=False;
    Timeline.SnapEnabled:=True;
    Timeline.SnapInterval:=1000;
    PointerEvent(Context, gekMouseDown, Timeline.TimeToX(3420), Timeline.AbsoluteBounds.Top + 10);
    PointerEvent(Context, gekMouseUp, Timeline.TimeToX(3420), Timeline.AbsoluteBounds.Top + 10);
    Check(Timeline.PlayheadTime = 3000, 'Ruler snapping uses the configured millisecond grid');
    PointerEvent(Context, gekMouseDown, Timeline.TimeToX(3420), Timeline.AbsoluteBounds.Top + 10, [gemAlt]);
    PointerEvent(Context, gekMouseUp, Timeline.TimeToX(3420), Timeline.AbsoluteBounds.Top + 10, [gemAlt]);
    Check(Timeline.PlayheadTime = 3420, 'Alt bypasses snapping');
    PointerEvent(Context, gekMouseDown, Timeline.LaneRect.Left - 46, Timeline.TrackToY(0) + 12);
    PointerEvent(Context, gekMouseUp, Timeline.LaneRect.Left - 46, Timeline.TrackToY(0) + 12);
    Check(Timeline.Model.Tracks[0].Muted, 'Compact header mute button matches its painted position');
    PointerEvent(Context, gekMouseDown, Timeline.LaneRect.Left - 18, Timeline.TrackToY(0) + 12);
    PointerEvent(Context, gekMouseUp, Timeline.LaneRect.Left - 18, Timeline.TrackToY(0) + 12);
    Check(Timeline.Model.Tracks[0].Locked, 'Compact header lock button matches its painted position');
    PointerEvent(Context, gekMouseDown, Timeline.TimeToX(1000), Timeline.TrackToY(2) + 15);
    PointerEvent(Context, gekMouseUp, Timeline.TimeToX(1000), Timeline.TrackToY(2) + 15);
    Check(Timeline.SelectedCount = 0, 'Clicking unused track space clears selection');
    Timeline.OnSelectionChanged:=Observer.DestroySender;
    PointerEvent(Context, gekMouseDown, Timeline.TimeToX(1000), Y);
    Check((Context.CapturedControl = nil) AND (Context.Root.ChildCount = 0), 'Selection callback may destroy the control safely');
  finally
    Observer.Free;
    Context.Free;
  end;
end;

procedure TestTrackResizing;
var Context: TGuiContext;
    Timeline: TGuiTimeline;
    Track: TGuiTimelineTrack;
    Observer: TObserver;
    X, Y, Height: Single;
    Count: Integer;
    Failed: Boolean;
begin
  Context:=TGuiContext.Create;
  Observer:=TObserver.Create;
  try
    Context.Resize(1200, 700);
    Timeline:=TGuiTimeline.Create;
    Timeline.Bounds:=GuiRect(20, 20, 900, 400);
    Context.Root.Add(Timeline);
    Track:=Timeline.AddTrack('Video');
    Track.Locked:=True;
    Timeline.AddTrack('Audio');
    Timeline.OnChange:=Observer.Changed;
    Context.UpdateLayout;
    X:=Timeline.LaneRect.Left + 80;
    Y:=Timeline.TrackToY(1);
    Check((Timeline.HitTestTimeline(GuiPoint(X, Y)).Part = gthTrackResize) AND
      (Timeline.HitTestTimeline(GuiPoint(30, Y)).TrackIndex = 0), 'Track separator can be grabbed in the header or lane');
    Check(Timeline.MouseCursorAt(GuiPoint(X, Y)) = gmcSizeNS, 'Track separator exposes a vertical resize cursor');
    PointerEvent(Context, gekMouseDown, X, Y);
    Check(Timeline.Editing AND (Context.CapturedControl = Timeline), 'Track height gesture captures the pointer');
    PointerEvent(Context, gekMouseMove, X, Y + 60);
    Check((Track.Height = 76) AND (Timeline.TrackToY(1) = Y + 60) AND (Observer.Count = 0),
      'Height preview reflows lanes without modifying the model or firing change');
    PointerEvent(Context, gekMouseUp, X, Y + 60);
    Check((Track.Height = 136) AND NOT Timeline.Editing AND (Observer.Count = 1),
      'Releasing height drag commits once, including on a locked track');
    Timeline.Undo;
    Track:=Timeline.Model.Tracks[0];
    Check((Track.Height = 76) AND NOT Timeline.CanUndo, 'One undo restores the complete track height gesture');
    Timeline.Redo;
    Track:=Timeline.Model.Tracks[0];
    Check(Track.Height = 136, 'Redo restores the resized track');
    Count:=Observer.Count;
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, Y - 40);
    Key(Context, 27);
    PointerEvent(Context, gekMouseUp, X, Y - 40);
    Check((Track.Height = 136) AND (Timeline.TrackToY(1) = Y) AND (Observer.Count = Count),
      'Escape restores original lane geometry without a resize commit');
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, Y + 40);
    Context.CancelInput;
    Check((Track.Height = 136) AND (Timeline.TrackToY(1) = Y) AND NOT Timeline.Editing,
      'Input cancellation discards track-height preview');
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, -5000);
    PointerEvent(Context, gekMouseUp, X, -5000);
    Check(Track.Height = 28, 'Track resize clamps to minimum height outside control bounds');
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, 5000);
    PointerEvent(Context, gekMouseUp, X, 5000);
    Check(Track.Height = 2000, 'Track resize clamps to maximum height outside control bounds');
    Timeline.Undo;
    Track:=Timeline.Model.Tracks[0];
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseUp, X, Y + 40);
    Check(Track.Height = 68, 'Release position is used even without an intermediate motion event');
    Count:=Observer.Count;
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseUp, X, Y);
    Check(Observer.Count = Count, 'Clicking a separator without dragging creates no edit');
    Timeline.ReadOnly:=True;
    Check(Timeline.HitTestTimeline(GuiPoint(X, Y)).Part <> gthTrackResize, 'Read-only timeline does not offer height editing');
    Timeline.SetTrackHeight(Track, 100);
    Check(Track.Height = 68, 'Read-only also blocks programmatic height edits');
    Timeline.ReadOnly:=False;
    Track.Collapsed:=True;
    Check(Timeline.HitTestTimeline(GuiPoint(X, Timeline.TrackToY(1))).Part <> gthTrackResize,
      'Collapsed tracks must be expanded before resizing');
    Track.Collapsed:=False;
    Failed:=False;
    try
      Timeline.SetTrackHeight(Track, NaN);
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (Track.Height = 68), 'Invalid height is rejected before changing state');
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    Height:=Track.Height;
    Track.Height:=Height + 10;
    PointerEvent(Context, gekMouseMove, X, Y + 40);
    PointerEvent(Context, gekMouseUp, X, Y + 40);
    Check(NOT Timeline.Editing AND (Track.Height = Height + 10), 'External height changes invalidate a stale resize preview');
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    Timeline.Model.DeleteTrack(Track);
    PointerEvent(Context, gekMouseMove, X, Y + 40);
    PointerEvent(Context, gekMouseUp, X, Y + 40);
    Check(NOT Timeline.Editing AND (Timeline.Model.Count = 1), 'Removing the resized track safely cancels the gesture');
    Y:=Timeline.TrackToY(1);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, Y + 20);
    Check(Timeline.Editing, 'Start a resize before destroying its control');
    Timeline.Free;
    Check((Context.CapturedControl = nil) AND (Context.Root.ChildCount = 0),
      'Destroying a resizing timeline releases capture before freeing its model');
  finally
    Observer.Free;
    Context.Free;
  end;
end;

procedure TestGeometry;
var Timeline: TGuiTimeline;
    Canvas: TProbeCanvas;
    Item: TGuiTimelineItem;
    Track: TGuiTimelineTrack;
    I: Integer;
    X, OldX: Single;
begin
  Timeline:=TGuiTimeline.Create;
  Canvas:=TProbeCanvas.Create;
  try
    Timeline.Bounds:=GuiRect(20, 30, 1000, 300);
    Timeline.Duration:=86400000;
    Timeline.RulerFormat:=grfClock;
    Timeline.AutoHideScrollBars:=True;
    Timeline.ZoomToFit;
    Check((Timeline.LaneRect.Width = 850) AND (Timeline.LaneRect.Height = 268),
      'Fitted timeline reclaims both unused scrollbar gutters');
    Timeline.PixelsPerSecond:=1;
    Check((Timeline.LaneRect.Width = 850) AND (Timeline.LaneRect.Height < 268),
      'Zoom needs only the horizontal scrollbar');
    Timeline.AutoHideScrollBars:=False;
    Timeline.ZoomToFit;
    Check((Timeline.PixelsPerSecond < 0.01) AND (Timeline.TimeToX(86400000) + 60 < 1020), 'Whole day fits with room for endpoint label');
    Check(Timeline.FormatTime(86400000) = '24:00:00', 'Clock ruler retains 24-hour endpoint');
    Check(Timeline.FormatPosition(3723004) = '01:02:03.004', 'Position display retains milliseconds at every zoom level');
    Check((Timeline.RulerInterval >= 7200000) AND (Timeline.RulerInterval <= 21600000), 'Day-scale ruler bounds its tick density');
    Check(Abs(Timeline.XToTime(Timeline.TimeToX(43200000)) - 43200000) <= 1, 'Day-scale midpoint uses millisecond model coordinates');
    Timeline.PixelsPerSecond:=0.1;
    Timeline.ScrollToTime(43200000);
    OldX:=Timeline.ScrollX;
    Timeline.ScrollToTime(43200000);
    Check(Abs(Timeline.ScrollX - OldX) < 0.01, 'Repeated centering does not accumulate scroll offsets');
    X:=Timeline.TimeToX(43200000);
    Timeline.ZoomAt(2, X);
    Check(Abs(Timeline.TimeToX(43200000) - X) < 0.01, 'Zoom preserves the time beneath the pointer');
    for I:=0 to 8 do
    begin
      Track:=Timeline.AddTrack('Track ' + IntToStr(I));
      Item:=Timeline.AddItem(Track, 'Long clip', 0, 86400000);
      Item.SetPeaks([0, 0.1, 1, 0.5, 0.2]);
      Item.Thumbnail:=GuiColorDrawable(GuiColor(50, 70, 90));
    end;
    Timeline.Model.Tracks[1].Visible:=False;
    Timeline.Model.Tracks[2].Collapsed:=True;
    Check(Timeline.YToTrack(Timeline.TrackToY(2) + 2) = 2, 'Hidden tracks consume no height and collapsed tracks remain hittable');
    Timeline.ThumbnailMode:=gtmTile;
    Timeline.Paint(Canvas);
    Check((Canvas.Depth = 0) AND (Canvas.Calls > 0) AND (Canvas.Calls < 100000), 'Zoomed tiled media and waveform painting stays bounded');
    Timeline.ScrollY:=100000;
    Timeline.ScrollX:=1e20;
    Timeline.Paint(Canvas);
    Check((Timeline.ScrollY < 100000) AND (Timeline.ScrollX < 1e20), 'Both scroll axes clamp to content');
    Timeline.Bounds:=GuiRect(0, 0, 8, 8);
    Timeline.Paint(Canvas);
    Timeline.Bounds:=GuiRect(0, 0, 0, 0);
    Timeline.Paint(Canvas);
    Check(Canvas.Depth = 0, 'Tiny and empty controls keep clipping balanced');
  finally
    Canvas.Free;
    Timeline.Free;
  end;
end;

begin
  try
    TestModelAndHistory;
    TestInput;
    TestTrackResizing;
    TestGeometry;
    WriteLn('All timeline checks passed.');
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.ClassName, ': ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
