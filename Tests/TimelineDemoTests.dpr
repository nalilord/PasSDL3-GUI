program TimelineDemoTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Controls,
  TestLab.Timeline;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure PointerEvent(AContext: TGuiContext; AKind: TGuiEventKind; X, Y: Single);
var Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=AKind;
  Event.Button:=gmbLeft;
  Event.Position:=GuiPoint(X, Y);
  AContext.ProcessEvent(Event);
end;

procedure Run;
var Context: TGuiContext;
    Demo: TTestLabTimeline;
    Zoom: TGuiSlider;
    Timeline: TGuiTimeline;
    Edit: TGuiTimecodeEdit;
    Overlay: TGuiCheckBox;
    I: Integer;
    Rect: TGuiRect;
    First, Second: Double;
    Event: TGuiEvent;
begin
  Context:=TGuiContext.Create;
  try
    Context.Resize(1200, 700);
    Demo:=TTestLabTimeline.Create;
    Context.Root.Add(Demo);
    Zoom:=nil;
    Timeline:=nil;
    Edit:=nil;
    Overlay:=nil;
    for I:=0 to Demo.ChildCount - 1 do
    begin
      if (Demo.Children[I] IS TGuiCheckBox) AND (Demo.Children[I].Caption = 'Overlay scrollbars') then
        Overlay:=TGuiCheckBox(Demo.Children[I]);
      if Demo.Children[I] IS TGuiSlider then Zoom:=TGuiSlider(Demo.Children[I]);
      if Demo.Children[I] IS TGuiTimecodeEdit then Edit:=TGuiTimecodeEdit(Demo.Children[I]);
      if Demo.Children[I] IS TGuiTimeline then Timeline:=TGuiTimeline(Demo.Children[I]);
    end;
    Check((Zoom <> nil) AND (Timeline <> nil), 'Exercise the actual Test Lab zoom controls');
    Context.UpdateLayout;
    Check(Assigned(Overlay) AND Timeline.OverlayScrollBars, 'Demo starts with overlay scrollbars');
    Rect:=Overlay.AbsoluteBounds;
    for I:=0 to 1 do
    begin
      PointerEvent(Context, gekMouseDown, Rect.Left + 10, Rect.Top + 12);
      PointerEvent(Context, gekMouseUp, Rect.Left + 10, Rect.Top + 12);
      Check(Timeline.OverlayScrollBars = (I = 1), 'Demo switches scrollbar placement without resetting the timeline');
    end;
    Check(Assigned(Edit) AND Edit.DropFrame, 'Timeline has a drop-frame timecode editor');
    Edit.FrameNumber:=180;
    Check((Timeline.PlayheadTime = 6006) AND (Edit.FrameNumber = 180), 'Frame to milliseconds round trip');
    Timeline.PlayheadTime:=10010;
    Check((Edit.FrameNumber = 300) AND (Edit.Milliseconds = 10010), 'Playhead updates timecode in frames');
    Edit.FrameNumber:=1000000;
    Check((Timeline.PlayheadTime = Timeline.Duration) AND (Abs(Edit.Milliseconds - Timeline.Duration) <= 17), 'Timecode follows clamped end');
    Timeline.PlayheadTime:=6200;
    Rect:=Zoom.AbsoluteBounds;
    PointerEvent(Context, gekMouseDown, Rect.Left + 40, Rect.Top + Rect.Height / 2);
    First:=Timeline.PixelsPerSecond;
    Demo.SyncView;
    PointerEvent(Context, gekMouseMove, Rect.Left + 65, Rect.Top + Rect.Height / 2);
    Second:=Timeline.PixelsPerSecond;
    Check(Second > First, 'Zoom continues changing after click and a frame synchronization');
    Demo.SyncView;
    PointerEvent(Context, gekMouseMove, Rect.Left + 90, Rect.Top + Rect.Height / 2);
    Check(Timeline.PixelsPerSecond > Second, 'Zoom remains draggable across subsequent frame synchronizations');
    PointerEvent(Context, gekMouseUp, Rect.Left + 90, Rect.Top + Rect.Height / 2);
    Demo.SyncView;
    Check(Abs(Zoom.Value - Log10(Timeline.PixelsPerSecond)) < 0.0001, 'Zoom readback agrees after pointer release');
    First:=Timeline.PixelsPerSecond;
    Event:=Default(TGuiEvent);
    Event.Kind:=gekMouseWheel;
    Event.Position:=GuiPoint(Timeline.LaneRect.Left + 80, Timeline.LaneRect.Top + 40);
    Event.Delta:=GuiPoint(0, 1);
    Event.Modifiers:=[gemCtrl];
    Context.ProcessEvent(Event);
    Demo.SyncView;
    Check((Timeline.PixelsPerSecond > First) AND (Abs(Zoom.Value - Log10(Timeline.PixelsPerSecond)) < 0.0001),
      'Ctrl+wheel still synchronizes the idle zoom slider');
    Context.SetFocus(Zoom);
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=$40000050;
    First:=Timeline.PixelsPerSecond;
    Context.ProcessEvent(Event);
    Check(Timeline.PixelsPerSecond < First, 'Keyboard stepping still controls zoom');
  finally
    Context.Free;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
