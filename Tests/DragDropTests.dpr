program DragDropTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TDragTests = class
  private
    FContext: TGuiContext;
    FGrid: TGuiThumbnailList;
    FTarget: TGuiControl;
    FDrops, FEnds, FClicks, FActivations: Integer;
    FReleased, FRemoveTarget, FRemoveSource: Boolean;
    function Prepare(Sender: TGuiControl; const APress: TGuiEvent; var AData: TGuiDragData): Boolean;
    function Accept(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint): Boolean;
    procedure Drop(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint);
    procedure Finish(Sender: TGuiControl; const AData: TGuiDragData; ADropped: Boolean);
    procedure Click(Sender: TGuiControl);
    procedure Activate(Sender: TGuiControl);
    procedure Send(AKind: TGuiEventKind; X, Y: Integer; AClicks: Integer = 1; AButton: TGuiMouseButton = gmbLeft);
    procedure Start;
  public
    procedure Run;
  end;

procedure Check(ATest: Boolean; const AMessage: String);
begin
  if NOT ATest then raise Exception.Create(AMessage);
end;

function TDragTests.Prepare(Sender: TGuiControl; const APress: TGuiEvent; var AData: TGuiDragData): Boolean;
var I: Integer;
begin
  I:=FGrid.ItemIndexAtPoint(APress.Position);
  Result:=I >= 0;
  if NOT Result then Exit;
  AData.Key:=FGrid[I].Caption;
  AData.Caption:='+ ' + AData.Key;
  AData.Tag:=I;
end;

function TDragTests.Accept(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint): Boolean;
begin
  Check((Sender = FTarget) AND (ASource = FGrid), 'Drag routed to wrong controls');
  Check((AData.Key = '0') AND (AData.Tag = 0), 'Pressed tile identity changed');
  Result:=APosition.Y < 90;
  if FRemoveTarget then FreeAndNil(FTarget);
end;

procedure TDragTests.Drop(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint);
begin
  Check((FContext.CapturedControl = nil) AND NOT FContext.Dragging, 'Capture still held during drop');
  if Sender = ASource then
    Check(FGrid.ItemIndexAtPoint(APosition) = 1, 'Same-control destination')
  else
    Check((APosition.X = 310) AND (APosition.Y = 60), 'Drop ignores release position');
  Inc(FDrops);
  if FRemoveSource then FreeAndNil(FGrid);
end;

procedure TDragTests.Finish(Sender: TGuiControl; const AData: TGuiDragData; ADropped: Boolean);
begin
  Inc(FEnds);
  FReleased:=ADropped;
end;

procedure TDragTests.Click(Sender: TGuiControl);
begin
  Inc(FClicks);
end;

procedure TDragTests.Activate(Sender: TGuiControl);
begin
  Inc(FActivations);
end;

procedure TDragTests.Send(AKind: TGuiEventKind; X, Y, AClicks: Integer; AButton: TGuiMouseButton);
var Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=AKind;
  Event.Position:=GuiPoint(X, Y);
  Event.Button:=AButton;
  Event.Clicks:=AClicks;
  Event.KeyCode:=27;
  FContext.ProcessEvent(Event);
end;

procedure TDragTests.Start;
begin
  Send(gekMouseDown, 54, 45);
  Send(gekMouseMove, 300, 50);
end;

procedure TDragTests.Run;
var I: Integer;
    Child: TGuiControl;
begin
  FContext:=TGuiContext.Create;
  try
    FContext.Resize(460, 220);
    FGrid:=TGuiThumbnailList.Create;
    FGrid.Bounds:=GuiRect(10, 20, 220, 130);
    FGrid.ThumbnailWidth:=80;
    FGrid.ThumbnailHeight:=50;
    FGrid.OnPrepareDrag:=Prepare;
    FGrid.OnDragEnd:=Finish;
    FGrid.OnActivate:=Activate;
    FGrid.OnClick:=Click;
    FContext.Root.Add(FGrid);
    for I:=0 to 4 do FGrid.AddItem(IntToStr(I), Default(TGuiDrawable));
    FTarget:=TGuiControl.Create;
    FTarget.Bounds:=GuiRect(270, 20, 140, 120);
    FTarget.OnDragOver:=Accept;
    FTarget.OnDragDrop:=Drop;
    FContext.Root.Add(FTarget);
    Child:=TGuiControl.Create;
    Child.Bounds:=GuiRect(10, 10, 90, 50);
    FTarget.Add(Child);
    FContext.UpdateLayout;

    Check((FGrid.ItemIndexAtPoint(GuiPoint(54, 45)) = 0) AND (FGrid.ItemIndexAtPoint(GuiPoint(150, 88)) = 1),
      'Thumbnail or caption missed');
    Check((FGrid.ItemIndexAtPoint(GuiPoint(110, 50)) = -1) AND (FGrid.ItemIndexAtPoint(GuiPoint(54, 108)) = -1) AND
      (FGrid.ItemIndexAtPoint(GuiPoint(226, 40)) = -1) AND (FGrid.ItemIndexAtPoint(GuiPoint(12, 45)) = -1),
      'Gaps, padding and scrollbar must miss');
    FGrid.ScrollY:=88;
    Check((FGrid.ItemIndexAtPoint(GuiPoint(54, 45)) = 2) AND (FGrid.ItemIndexAtPoint(GuiPoint(150, 130)) = -1) AND
      (FGrid.SelectedIndex = -1) AND (FGrid.ScrollY = 88), 'Scrolled hit test or incomplete last row');
    FGrid.ScrollY:=0;
    Send(gekMouseDown, 54, 45);
    Send(gekMouseMove, 57, 48);
    Send(gekMouseUp, 57, 48);
    Send(gekMouseDown, 54, 45, 2);
    Send(gekMouseUp, 54, 45, 2);
    Check((FClicks = 2) AND (FActivations = 1) AND (FEnds = 0), 'Clicks below threshold and double clicks');
    Send(gekMouseDown, 54, 45, 1, gmbRight);
    Send(gekMouseMove, 300, 50);
    Send(gekMouseUp, 300, 50, 1, gmbRight);
    Send(gekMouseDown, 110, 50);
    Send(gekMouseMove, 300, 50);
    Send(gekMouseUp, 300, 50);
    Check((FDrops = 0) AND (FEnds = 0), 'Right press or empty gap dragged a stale selection');

    Start;
    Check(FContext.Dragging AND (FContext.DragTarget = FTarget) AND NOT FGrid.Pressed, 'Ancestor target or source cancellation');
    Send(gekMouseUp, 310, 60);
    Check((FDrops = 1) AND (FEnds = 1) AND FReleased, 'Accepted drop');
    Start;
    Send(gekMouseUp, 310, 105);
    Check((FDrops = 1) AND NOT FReleased, 'Acceptance must be rechecked on release');
    Start;
    Send(gekMouseUp, 54, 45);
    Check((FClicks = 2) AND (FActivations = 1) AND (FDrops = 1), 'Drag back onto source leaked a click');
    Start;
    Send(gekKeyDown, 0, 0);
    Send(gekMouseUp, 310, 60);
    Check((FDrops = 1) AND NOT FContext.Dragging AND (FContext.CapturedControl = nil), 'Escape must cancel');
    Start;
    FContext.CancelInput;
    Check((FEnds = 5) AND NOT FReleased AND (FContext.DragTarget = nil), 'Lost focus must cancel');
    Start;
    FTarget.Enabled:=False;
    Send(gekMouseUp, 310, 60);
    FTarget.Enabled:=True;
    Check(FDrops = 1, 'Disabled target accepted a drop');
    FRemoveTarget:=True;
    Start;
    Check(FContext.DragTarget = nil, 'Freed target retained');
    Send(gekMouseUp, 310, 60);
    FGrid.OnDragDrop:=Drop;
    Start;
    Send(gekMouseUp, 310, 60);
    Check((FDrops = 1) AND NOT FContext.Dragging, 'Release outside a same-control target');
    Send(gekMouseDown, 54, 45);
    Send(gekMouseMove, 150, 45);
    Send(gekMouseUp, 150, 45);
    Check((FDrops = 2) AND (FClicks = 2) AND FReleased, 'Same-control drop leaked a click');
    FRemoveSource:=True;
    FTarget:=TGuiControl.Create;
    FTarget.Bounds:=GuiRect(270, 20, 140, 120);
    FTarget.OnDragDrop:=Drop;
    FContext.Root.Add(FTarget);
    Start;
    Send(gekMouseUp, 310, 60);
    Check((FDrops = 3) AND (FGrid = nil) AND NOT FContext.Dragging, 'Freeing the source in a drop');
  finally
    FContext.Free;
  end;
end;

var Tests: TDragTests;
begin
  Tests:=TDragTests.Create;
  try
    Tests.Run;
  finally
    Tests.Free;
  end;
  WriteLn('Drag and drop tests passed.');
end.
