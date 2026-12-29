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
    FRulerEnd, FHeaderEnd: TGuiPoint;
    FRulerReached, FHeaderReached: Boolean;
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
    FMoved, FBefore: TGuiTimelineItem;
    procedure Reorder(Sender: TGuiControl; AItem, ABefore: TGuiTimelineItem);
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
  if (ARect.Height = 1) AND GuiRectContains(ARect, FRulerEnd) then FRulerReached:=True;
  if (ARect.Width = 1) AND GuiRectContains(ARect, FHeaderEnd) then FHeaderReached:=True;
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

procedure TObserver.Reorder(Sender: TGuiControl; AItem, ABefore: TGuiTimelineItem);
begin
  Inc(FCount);
  FMoved:=AItem;
  FBefore:=ABefore;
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

procedure TestSubTrackModel;
var
  Model, Other: TGuiTimelineModel;
  Parent, Audio, FX, Motion: TGuiTimelineTrack;
  Stream: TMemoryStream;
  Flags: Int64;
  Rejected: Boolean;
  procedure RejectParent(AParent: TGuiTimelineTrack);
  begin
    Rejected:=False;
    try
      Model.AddSubTrack(AParent, 'Bad lane');
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected AND (Model.Count = 4), 'Reject missing, foreign or nested parent without changing the model');
  end;
begin
  Model:=TGuiTimelineModel.Create;
  Other:=TGuiTimelineModel.Create;
  Stream:=TMemoryStream.Create;
  try
    Parent:=Model.AddTrack('', gtkVideo);
    Audio:=Model.AddTrack('Audio', gtkAudio);
    FX:=Model.AddSubTrack(Parent, 'Colour');
    Motion:=Model.AddSubTrack(Parent, 'Opacity', gtkAutomation);
    FX.AddItem('Grade', 200, 400);
    Motion.AddItem('Fade', 200, 400);
    Check((Parent.SubTrackCount = 2) AND (Parent.SubTracks[0] = FX) AND (Parent.SubTracks[1] = Motion) AND
      (Model.Tracks[1] = FX) AND (Model.Tracks[2] = Motion) AND (Model.Tracks[3] = Audio),
      'Children stay together in creation order ahead of later root tracks');
    RejectParent(nil);
    RejectParent(FX);
    RejectParent(Other.AddTrack('Foreign'));
    Parent.SubTracksExpanded:=False;
    Parent.Muted:=True;
    FX.Locked:=True;
    Motion.Height:=48;
    Model.SaveToStream(Stream);
    Stream.Position:=0;
    Other.LoadFromStream(Stream);
    Check((Other.Tracks[0].SubTracks[1] = Other.Tracks[2]) AND (Other.Tracks[1].ParentTrack = Other.Tracks[0]) AND
      (Other.Tracks[0].ID <> Parent.ID) AND (Other.Tracks[3].ParentTrack = nil), 'Load rebinds child rows to the new parent');
    Check(Other.Tracks[1].Locked AND Other.Tracks[1].EffectiveMuted AND NOT Other.Tracks[2].EffectiveVisible AND
      (Other.Tracks[2].Height = 48) AND (Other.Tracks[2].Kind = gtkAutomation) AND (Other.Tracks[2].Items[0].Caption = 'Fade'),
      'Subtrack state and clips round trip independently');
    { First row has empty caption and hint. Replace its flags with a child marker. }
    Stream.Position:=7 * SizeOf(Int64);
    Flags:=16;
    Stream.WriteBuffer(Flags, SizeOf(Flags));
    Stream.Position:=0;
    Rejected:=False;
    try
      Other.LoadFromStream(Stream);
    except
      on E: EReadError do Rejected:=True;
    end;
    Check(Rejected AND (Other.Count = 4) AND (Other.Tracks[0].SubTrackCount = 2), 'Reject orphan subtracks atomically');
    Model.DeleteTrack(FX);
    Check((Parent.SubTrackCount = 1) AND (Parent.SubTracks[0] = Motion) AND (Model.Tracks[1] = Motion), 'Delete one child');
    Model.DeleteTrack(Parent);
    Check((Model.Count = 1) AND (Model.Tracks[0] = Audio), 'Deleting a parent removes only its own group');
    Check(Other.Tracks[1].ParentTrack.Muted, 'Loaded model remains independent of original group lifetime');
  finally
    Stream.Free;
    Other.Free;
    Model.Free;
  end;
end;

procedure TestSubTrackEditing;
var
  Context: TGuiContext;
  Timeline: TGuiTimeline;
  Parent, Audio, FX, Motion: TGuiTimelineTrack;
  Video, Grade, Sound: TGuiTimelineItem;
  ID: Int64;
  Index: Integer;
  X, Y: Single;
  Canvas: TProbeCanvas;
  procedure Click(AX, AY: Single);
  begin
    PointerEvent(Context, gekMouseDown, AX, AY);
    PointerEvent(Context, gekMouseUp, AX, AY);
  end;
begin
  Context:=TGuiContext.Create;
  Canvas:=TProbeCanvas.Create;
  try
    Context.Resize(1000, 500);
    Timeline:=TGuiTimeline.Create;
    Context.Root.Add(Timeline);
    Timeline.Bounds:=GuiRect(10, 10, 900, 360);
    Timeline.PixelsPerSecond:=100;
    Parent:=Timeline.AddTrack('Playback', gtkVideo);
    Audio:=Timeline.AddTrack('Dialogue', gtkAudio);
    Video:=Timeline.AddItem(Parent, 'Camera', 1040, 4000);
    Sound:=Timeline.AddItem(Audio, 'Sound', 100, 300);
    Sound.Selected:=True;
    Timeline.CopySelected;
    FX:=Timeline.AddSubTrack(Parent, 'Colour');
    Motion:=Timeline.AddSubTrack(Parent, 'Motion');
    Grade:=Timeline.AddItem(FX, 'Grade', 2000, 1000);
    Timeline.AddItem(Motion, 'Zoom', 2000, 1000);
    ID:=Grade.ID;
    Context.UpdateLayout;
    Timeline.PlayheadTime:=6000;
    Timeline.Paste;
    Check((Audio.Count = 2) AND (Audio.Items[1].StartTime = 6000) AND (FX.Count = 1),
      'Paste follows the original track after inserting subtracks above it');
    Timeline.ClearSelection;
    X:=Timeline.TimeToX(2500);
    Y:=Timeline.TrackToY(1) + 18;
    Check((FX.Height = 36) AND (FX.Kind = gtkEffect) AND (Timeline.HitTestTimeline(GuiPoint(X, Y)).Item = Grade) AND
      (Timeline.YToTrack(Y + 36) = 2), 'Independent child rows share the parent time axis');
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X - 94, Y);
    PointerEvent(Context, gekMouseUp, X - 94, Y);
    Check((Grade.StartTime = Video.StartTime) AND (Video.Duration = 4000) AND (Motion.Items[0].StartTime = 2000),
      'Effect snaps to parent clip edge without moving video or sibling');
    Check(Timeline.TryTrimItem(Grade, 1100, 600), 'Trim effect over the video');
    Click(Timeline.TimeToX(1350), Y);
    Check(Grade.StartTime = 1100, 'Selecting an effect near a video cut does not resnap it');
    Check(Timeline.TryTrimItem(Grade, 1500, 600), 'Effect timing stays independent');
    Check(NOT Timeline.TryMoveItem(Grade, 2, 2000), 'Sibling lane enforces its own collisions');
    Timeline.SetTrackLocked(Parent, True);
    Check(FX.EffectiveLocked AND NOT FX.Locked AND NOT Timeline.TryTrimItem(Grade, 1000, 900) AND
      NOT Timeline.TryMoveItem(Grade, 3, 3000), 'Parent lock protects child clips');
    Timeline.DeleteSelected;
    Check(FX.Count = 1, 'Delete respects inherited lock');
    Timeline.SetTrackLocked(Parent, False);
    Click(Timeline.LaneRect.Left - 18, Y);
    Check(FX.Locked AND NOT Motion.EffectiveLocked, 'Child header lock is independent');
    Click(Timeline.LaneRect.Left - 18, Y);
    Click(Timeline.LaneRect.Left - 46, Y);
    Timeline.SetTrackMuted(Parent, True);
    Check(FX.Muted AND Motion.EffectiveMuted AND NOT Motion.Muted, 'Mute inherited without overwriting child settings');
    Timeline.SetTrackMuted(Parent, False);
    Check(FX.EffectiveMuted AND NOT Motion.EffectiveMuted, 'Parent unmute restores individual mute states');
    Timeline.CopySelected;
    Timeline.ReadOnly:=True;
    Click(24, Timeline.TrackToY(0) + 12);
    Check(NOT Parent.SubTracksExpanded AND NOT Parent.Collapsed AND (Timeline.TrackToY(3) = Timeline.TrackToY(0) + Parent.Height) AND
      (Timeline.YToTrack(Y) = 3) AND (Timeline.ItemRect(Grade, 1).Height = 0), 'Fold lanes while keeping video full height in read-only mode');
    Timeline.ReadOnly:=False;
    Timeline.DeleteSelected;
    Timeline.Paste;
    Check((FX.Count = 1) AND NOT Timeline.TryMoveItem(Grade, 3, 4000), 'Folded child is protected from delete, paste and move');
    Click(24, Timeline.TrackToY(0) + 12);
    Check(FX.EffectiveVisible AND (Timeline.YToTrack(Y) = 1), 'Unfold restores child geometry');
    Timeline.SetTrackVisible(Parent, False);
    Check((Timeline.YToTrack(Timeline.LaneRect.Top + 8) = 3) AND FX.Visible, 'Hidden parent removes group from hit testing');
    Timeline.SetTrackVisible(Parent, True);
    Y:=Timeline.TrackToY(2);
    PointerEvent(Context, gekMouseDown, X, Y);
    PointerEvent(Context, gekMouseMove, X, Y + 22);
    PointerEvent(Context, gekMouseUp, X, Y + 22);
    Check((Timeline.TrackToY(2) - Timeline.TrackToY(1) = 58) AND (Parent.Height = 76), 'Resize a child independently');
    Timeline.Undo;
    Grade:=Timeline.Model.FindItem(ID, Index);
    Check((Index = 1) AND (Grade <> nil) AND (Timeline.Model.Tracks[0].SubTracks[0] = Timeline.Model.Tracks[1]) AND
      (Timeline.Model.Tracks[1].Height = 36), 'Undo restores child links and IDs');
    Timeline.Redo;
    Parent:=Timeline.Model.Tracks[0];
    Check((Parent.SubTracks[0].Height = 58) AND (Parent.SubTracks[1].ParentTrack = Parent), 'Redo reconnects the new group');
    Timeline.Bounds:=GuiRect(10, 10, 900, 205);
    Timeline.AutoHideScrollBars:=True;
    Timeline.ScrollY:=1000;
    Timeline.SetSubTracksExpanded(Parent, False);
    Check(Timeline.ScrollY = 0, 'Folding clamps the scroll position');
    Timeline.SetSubTracksExpanded(Parent, True);
    Timeline.TrackHeaderWidth:=80;
    Timeline.Paint(Canvas);
    Check(Canvas.Depth = 0, 'Narrow subtrack headers balance clips');
  finally
    Canvas.Free;
    Context.Free;
  end;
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

procedure TestReorder;
var Context: TGuiContext;
    Timeline: TGuiTimeline;
    Track: TGuiTimelineTrack;
    First, Second, Third, Before: TGuiTimelineItem;
    Observer: TObserver;
    X, Y, Target: Single;
begin
  Context:=TGuiContext.Create;
  Observer:=TObserver.Create;
  try
    Context.Resize(900, 400);
    Timeline:=TGuiTimeline.Create;
    Timeline.Bounds:=GuiRect(10, 10, 800, 200);
    Context.Root.Add(Timeline);
    Timeline.PixelsPerSecond:=100;
    Timeline.ShowTrackButtons:=False;
    Timeline.AllowTrackResize:=False;
    Timeline.OnReorder:=Observer.Reorder;
    Track:=Timeline.AddTrack('Sequence');
    Third:=Timeline.AddItem(Track, 'Three', 2000, 1000);
    First:=Timeline.AddItem(Track, 'One', 0, 1000);
    Second:=Timeline.AddItem(Track, 'Two', 1000, 1000);
    X:=Timeline.TimeToX(500);
    Y:=Timeline.TrackToY(0)+24;
    Target:=Timeline.TimeToX(1750);
    Check(Timeline.PreviewInsertion(0,GuiPoint(Timeline.TimeToX(1100),Y),Before) AND
      (Before=Second) AND (Timeline.InsertionTime=1000), 'External insert uses time order');
    Timeline.ClearInsertion;
    PointerEvent(Context,gekMouseDown,X,Y);
    PointerEvent(Context,gekMouseMove,Target,Y);
    Check(Timeline.Reordering AND (Timeline.InsertionTime=2000) AND (First.StartTime=0), 'Packed move previews a boundary');
    Key(Context,27);
    PointerEvent(Context,gekMouseUp,Target,Y);
    Check((Observer.Count=0) AND (Timeline.InsertionTrack=-1), 'Escape cancels reorder');
    PointerEvent(Context,gekMouseDown,X,Y);
    PointerEvent(Context,gekMouseUp,Target,Y);
    Check((Observer.Count=1) AND (Observer.FMoved=First) AND (Observer.FBefore=Third) AND
      NOT Timeline.Editing AND NOT Timeline.CanUndo, 'Owner receives one reorder after capture');
    PointerEvent(Context,gekMouseDown,X,Y);
    PointerEvent(Context,gekMouseUp,Timeline.TimeToX(2850),Y);
    Check((Observer.Count=2) AND (Observer.FBefore=nil), 'Append after the last clip');
    PointerEvent(Context,gekMouseDown,X,Y);
    PointerEvent(Context,gekMouseUp,Target,Timeline.AbsoluteBounds.Top+4);
    Check(Observer.Count=2, 'Releasing outside the lane cancels');
    Track.Locked:=True;
    Check(NOT Timeline.PreviewInsertion(0,GuiPoint(X,Y),Before), 'Locked tracks refuse inserts');
  finally
    Observer.Free;
    Context.Free;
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

procedure TestOverlayScrollBars;
var Context: TGuiContext;
    Timeline: TGuiTimeline;
    Track: TGuiTimelineTrack;
    I: Integer;
begin
  Context:=TGuiContext.Create;
  try
    Context.Resize(800, 600);
    Timeline:=TGuiTimeline.Create;
    Timeline.Bounds:=GuiRect(20, 30, 550, 232);
    Context.Root.Add(Timeline);
    Timeline.Duration:=10000;
    Timeline.PixelsPerSecond:=100;
    for I:=0 to 4 do
    begin
      Track:=Timeline.AddTrack('Track');
      Track.Height:=100;
      Timeline.AddItem(Track, 'Video', 0, 10000);
    end;
    Check(NOT Timeline.OverlayScrollBars AND (Timeline.LaneRect.Height < 200), 'Timelines reserve gutters by default');
    Timeline.ScrollX:=10000;
    Timeline.ScrollY:=10000;
    Timeline.OverlayScrollBars:=True;
    Check((Timeline.LaneRect.Width = 400) AND (Timeline.LaneRect.Height = 200) AND
      (Timeline.ScrollX = 680) AND (Timeline.ScrollY = 300), 'Overlay switch reclaims both gutters and clamps offsets immediately');
    Check(Timeline.TrackToY(4) + Track.Height = 262, 'Final header and clip lane reach the bottom edge together');
    Check((Timeline.HitTestTimeline(GuiPoint(300, 260)).Part = gthHorizontalScroll) AND
      (Timeline.HitTestTimeline(GuiPoint(565, 162)).Part = gthVerticalScroll) AND
      (Timeline.HitTestTimeline(GuiPoint(100, 260)).Part = gthTrackResize), 'Overlay rails take priority only inside the lane');
    Timeline.ScrollX:=0;
    Timeline.ScrollY:=0;
    PointerEvent(Context, gekMouseDown, 180, 256);
    PointerEvent(Context, gekMouseMove, 568, 256);
    PointerEvent(Context, gekMouseUp, 568, 256);
    PointerEvent(Context, gekMouseDown, 564, 72);
    PointerEvent(Context, gekMouseMove, 564, 260);
    PointerEvent(Context, gekMouseUp, 564, 260);
    Check((Timeline.ScrollX = 680) AND (Timeline.ScrollY = 300) AND NOT Timeline.CanUndo,
      'Both overlay thumbs drag to the end without editing clips or tracks');
    Timeline.ShowFrame:=False;
    Timeline.ZoomToFit;
    Check((Timeline.ScrollX = 0) AND (Timeline.HitTestTimeline(GuiPoint(300, 256)).Part = gthItem),
      'Fit removes the horizontal hit area above the last clip');
    Timeline.Model.Clear;
    Check(Timeline.HitTestTimeline(GuiPoint(565, 140)).Part = gthNone, 'An empty overlay has no vertical hit area');
    Timeline.OverlayScrollBars:=False;
    Check(Timeline.LaneRect.Width < 400, 'Switching back restores the original gutter policy');
  finally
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
    Canvas.FRulerEnd:=GuiPoint(Timeline.AbsoluteBounds.Left + Timeline.Bounds.Width - 2, Timeline.LaneRect.Top - 1);
    Canvas.FHeaderEnd:=GuiPoint(Timeline.LaneRect.Left - 1, Timeline.AbsoluteBounds.Top + Timeline.Bounds.Height - 2);
    Timeline.Paint(Canvas);
    Check(Canvas.FRulerReached, 'Ruler divider crosses the vertical scrollbar gutter');
    Check(Canvas.FHeaderReached, 'Track header divider crosses the horizontal scrollbar gutter');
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
    TestSubTrackModel;
    TestSubTrackEditing;
    TestInput;
    TestReorder;
    TestTrackResizing;
    TestOverlayScrollBars;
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
