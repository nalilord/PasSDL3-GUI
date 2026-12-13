program DesignerTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Context,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Designer;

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
    procedure DestroyPaint(Sender: TGuiControl; ACanvas: TGuiCanvas; AElement: TGuiDesignerElement;
      const ARect: TGuiRect; var AHandled: Boolean);
    procedure DestroyPaintParent(Sender: TGuiControl; ACanvas: TGuiCanvas; AElement: TGuiDesignerElement;
      const ARect: TGuiRect; var AHandled: Boolean);
    property Count: Integer read FCount;
  end;

procedure Check(ACondition: Boolean; const AMessage: String);
begin
  if NOT ACondition then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

function Near(A, B: Single): Boolean;
begin
  Result:=Abs(A - B) < 0.01;
end;

procedure TProbeCanvas.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  if IsNan(ARect.Left) OR IsNan(ARect.Top) OR IsInfinite(ARect.Width) OR IsInfinite(ARect.Height) OR
    (ARect.Width < 0) OR (ARect.Height < 0) then raise Exception.Create('Invalid designer paint geometry');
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
  if FDepth < 0 then raise Exception.Create('Unbalanced designer clip');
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

procedure TObserver.DestroyPaint(Sender: TGuiControl; ACanvas: TGuiCanvas; AElement: TGuiDesignerElement;
  const ARect: TGuiRect; var AHandled: Boolean);
begin
  AHandled:=True;
  Sender.Free;
end;

procedure TObserver.DestroyPaintParent(Sender: TGuiControl; ACanvas: TGuiCanvas; AElement: TGuiDesignerElement;
  const ARect: TGuiRect; var AHandled: Boolean);
begin
  AHandled:=True;
  Sender.Parent.Free;
end;

procedure PointerEvent(AContext: TGuiContext; AKind: TGuiEventKind; const APoint: TGuiPoint;
  AModifiers: TGuiEventModifiers = []; AButton: TGuiMouseButton = gmbLeft);
var Event: TGuiEvent;
begin
  Event:=Default(TGuiEvent);
  Event.Kind:=AKind;
  Event.Position:=APoint;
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

function MakeDesigner(AContext: TGuiContext): TGuiDesignerSurface;
begin
  AContext.Resize(900, 650);
  Result:=TGuiDesignerSurface.Create;
  Result.Bounds:=GuiRect(20, 30, 800, 550);
  Result.SurfaceWidth:=700;
  Result.SurfaceHeight:=450;
  Result.Zoom:=1;
  Result.ViewOffset:=GuiPoint(40, 30);
  Result.SnapOptions:=[];
  AContext.Root.Add(Result);
end;

procedure Drag(AContext: TGuiContext; const AStart, AEnd: TGuiPoint; AModifiers: TGuiEventModifiers = []);
begin
  PointerEvent(AContext, gekMouseDown, AStart, AModifiers);
  PointerEvent(AContext, gekMouseMove, AEnd, AModifiers);
  PointerEvent(AContext, gekMouseUp, AEnd, AModifiers);
end;

procedure TestModel;
var Model, CopyModel: TGuiDesignerModel;
    Element: TGuiDesignerElement;
    Stream, Broken: TMemoryStream;
    ID: Int64;
    I: Integer;
    Rejected: Boolean;
begin
  Model:=TGuiDesignerModel.Create;
  CopyModel:=TGuiDesignerModel.Create;
  Stream:=TMemoryStream.Create;
  Broken:=TMemoryStream.Create;
  try
    Element:=Model.AddElement('Camera', GuiRect(10, 20, 300, 200), gdeImage);
    ID:=Element.ID;
    Element.Caption:='Unicode ' + String(WideChar($03A9));
    Element.Opacity:=0.42;
    Element.Locked:=True;
    Element.Selected:=True;
    Element.PreventOverlap:=True;
    Element.Visible:=False;
    Element.ImageMode:=gdiContain;
    Element.Color:=GuiColor(10, 20, 30, 40);
    Element.FontName:='inspector';
    CopyModel.Assign(Model);
    Check((CopyModel[0] <> Element) AND (CopyModel[0].ID = ID), 'Snapshot deep-copies elements and preserves identity');
    CopyModel[0].Bounds:=GuiRect(0, 0, 80, 40);
    Check(Element.Bounds.Width = 300, 'Snapshot geometry is independent');
    Element:=Model.Duplicate(Element);
    Check((Element.ID <> ID) AND (Element.ZIndex = 1), 'Duplicate receives a fresh identity and top layer');
    Model.SetZIndex(Element, 0);
    Check((Model[0] = Element) AND (Model[1].ZIndex = 1), 'Model keeps z-order and indices consistent');
    Model.SaveToStream(Stream);
    Stream.Position:=0;
    CopyModel.LoadFromStream(Stream);
    Check((CopyModel.Count = 2) AND (CopyModel[0].ID <> Element.ID) AND NOT CopyModel[0].Selected,
      'Load creates fresh runtime identities without transient selection');
    Check((CopyModel[0].Caption = Element.Caption) AND (CopyModel[0].ImageMode = gdiContain) AND
      CopyModel[0].Locked AND CopyModel[0].PreventOverlap AND NOT CopyModel[0].Visible AND
      Near(CopyModel[0].Opacity, 0.42) AND (CopyModel[0].Color.A = 40) AND (CopyModel[0].FontName = 'inspector'),
      'File format preserves Unicode, flags, appearance, and geometry');
    Check(CopyModel.GuideCount = 0, 'Legacy PASD1 loads with an empty guide set');
    Model.AddGuide(goHorizontal, 80.5);
    Model.AddGuide(goVertical, -25);
    Stream.Clear;
    Model.SaveToStream(Stream);
    Stream.Position:=0;
    CopyModel.LoadFromStream(Stream);
    Check((CopyModel.GuideCount = 2) AND (CopyModel.Guides[0].Orientation = goHorizontal) AND
      Near(CopyModel.Guides[0].Position, 80.5) AND Near(CopyModel.Guides[1].Position, -25), 'Guide orientation and fractional coordinates round-trip');
    Model.MoveGuide(0, 100);
    Check(Near(CopyModel.Guides[0].Position, 80.5), 'Loaded guides are independent');
    ID:=CopyModel[0].ID;
    for I:=0 to Stream.Size - 1 do
    begin
      Broken.Clear;
      Stream.Position:=0;
      if I > 0 then Broken.CopyFrom(Stream, I);
      Broken.Position:=0;
      Rejected:=False;
      try
        CopyModel.LoadFromStream(Broken);
      except
        on E: Exception do Rejected:=True;
      end;
      if NOT Rejected OR (CopyModel.Count <> 2) OR (CopyModel[0].ID <> ID) OR (CopyModel.GuideCount <> 2) then
        raise Exception.Create('Truncated load changed the model');
    end;
    Check(True, 'Every truncated file is rejected atomically');
    Rejected:=False;
    try
      Element.Bounds:=GuiRect(0, 0, -1, 100);
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected, 'Negative dimensions rejected');
    Rejected:=False;
    try
      Element.Opacity:=NaN;
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected, 'Non-finite opacity rejected');
    Rejected:=False;
    try
      Model.SurfaceWidth:=Infinity;
    except
      on E: EArgumentException do Rejected:=True;
    end;
    Check(Rejected, 'Non-finite surface geometry rejected');
  finally
    Broken.Free;
    Stream.Free;
    CopyModel.Free;
    Model.Free;
  end;
end;

procedure TestTransforms;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    Point, Before, After: TGuiPoint;
    Rect: TGuiRect;
begin
  Context:=TGuiContext.Create;
  try
    Designer:=MakeDesigner(Context);
    Designer.Zoom:=0.5;
    Point:=Designer.WorldToScreen(GuiPoint(200, 100));
    Check(Near(Point.X, 160) AND Near(Point.Y, 110), 'World transform includes parent position, offset and zoom');
    Before:=Designer.ScreenToWorld(Point);
    Designer.ZoomAt(2, Point);
    After:=Designer.ScreenToWorld(Point);
    Check(Near(Before.X, After.X) AND Near(Before.Y, After.Y), 'Zoom preserves the world point under the pointer');
    Rect:=Designer.ScreenRectToWorld(Designer.WorldRectToScreen(GuiRect(15, 25, 100, 60)));
    Check(Near(Rect.Left, 15) AND Near(Rect.Height, 60), 'Rectangle transforms round-trip');
    Designer.ZoomToFit;
    Rect:=Designer.SurfaceRect;
    Check((Rect.Width <= Designer.Bounds.Width - 39) AND (Rect.Height <= Designer.Bounds.Height - 39),
      'Fit leaves an editing margin around the complete surface');
  finally
    Context.Free;
  end;
end;

procedure TestGestures;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    Element: TGuiDesignerElement;
    Observer: TObserver;
    Point, Target: TGuiPoint;
    ID: Int64;
begin
  Context:=TGuiContext.Create;
  Observer:=TObserver.Create;
  try
    Designer:=MakeDesigner(Context);
    Element:=Designer.AddElement('A', GuiRect(100, 100, 100, 80));
    ID:=Element.ID;
    Designer.OnChange:=Observer.Changed;
    Point:=Designer.WorldToScreen(GuiPoint(150, 140));
    Target:=GuiPoint(Point.X + 35, Point.Y + 20);
    PointerEvent(Context, gekMouseDown, Point);
    PointerEvent(Context, gekMouseMove, Target);
    Check(Designer.Editing AND (Context.CapturedControl = Designer) AND (Element.Bounds.Left = 100) AND
      (Observer.Count = 0), 'Captured drag previews without changing the document');
    Key(Context, 27);
    PointerEvent(Context, gekMouseUp, Target);
    Check(NOT Designer.Editing AND NOT Designer.CanUndo AND (Element.Bounds.Left = 100), 'Escape discards the gesture');
    Drag(Context, Point, Target);
    Check((Element.Bounds.Left = 135) AND (Element.Bounds.Top = 120) AND (Observer.Count = 1),
      'Release commits geometry and one change event');
    Key(Context, Ord('z'), [gemCtrl]);
    Element:=Designer.Model.FindElement(ID);
    Check((Element.Bounds.Left = 100) AND Designer.CanRedo AND NOT Designer.CanUndo, 'Gesture is one undo step');
    Key(Context, Ord('y'), [gemCtrl]);
    Element:=Designer.Model.FindElement(ID);
    Check(Element.Bounds.Left = 135, 'Redo restores geometry by stable identity');
    Point:=Designer.WorldToScreen(GuiPoint(160, 150));
    PointerEvent(Context, gekMouseDown, Point);
    PointerEvent(Context, gekMouseMove, GuiPoint(Point.X + 40, Point.Y));
    Context.CancelInput;
    Check(NOT Designer.Editing AND (Element.Bounds.Left = 135), 'Lost capture cancels the preview');
    PointerEvent(Context, gekMouseDown, Point);
    Element.Locked:=True;
    PointerEvent(Context, gekMouseUp, GuiPoint(Point.X + 40, Point.Y));
    Check(NOT Designer.Editing AND (Element.Bounds.Left = 135), 'External lock invalidates a pending gesture');
    Element.Locked:=False;
    Designer.ReadOnly:=True;
    Drag(Context, Point, GuiPoint(Point.X + 60, Point.Y));
    Key(Context, 127);
    Check((Element.Bounds.Left = 135) AND (Designer.Model.Count = 1), 'Read-only permits selection without editing or deletion');
    Designer.ReadOnly:=False;
    Element.Visible:=False;
    Check(Designer.HitTestDesigner(Point).Element = nil, 'Hidden elements do not intercept pointers');
    Element.Visible:=True;
    Designer.OnSelectionChanged:=Observer.DestroySender;
    PointerEvent(Context, gekMouseDown, Point);
    Check((Context.Root.ChildCount = 0) AND (Context.CapturedControl = nil), 'Selection callbacks may destroy the surface safely');
  finally
    Observer.Free;
    Context.Free;
  end;
end;

procedure TestRulersAndGuides;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    Element: TGuiDesignerElement;
    Point, Ruler, Target: TGuiPoint;
    Canvas: TProbeCanvas;
begin
  Context:=TGuiContext.Create;
  Canvas:=TProbeCanvas.Create;
  try
    Designer:=MakeDesigner(Context);
    Designer.ShowRulers:=True;
    Designer.Zoom:=2;
    Designer.ViewOffset:=GuiPoint(-20, 10);
    Target:=Designer.WorldToScreen(GuiPoint(120, 55));
    Ruler:=GuiPoint(Target.X, Designer.AbsoluteBounds.Top + 8);
    PointerEvent(Context, gekMouseDown, Ruler);
    PointerEvent(Context, gekMouseMove, Target);
    Check(Designer.Editing AND (Designer.Model.GuideCount = 0), 'Ruler drag previews without mutating the model');
    PointerEvent(Context, gekMouseUp, Target);
    Check((Designer.Model.GuideCount = 1) AND (Designer.Model.Guides[0].Orientation = goHorizontal) AND
      Near(Designer.Model.Guides[0].Position, 55), 'Top ruler creates a horizontal guide in composition coordinates');
    Designer.Paint(Canvas);
    Check(Canvas.Depth = 0, 'Ruler and guide painting restores clipping');
    Point:=GuiPoint(Designer.AbsoluteBounds.Left + 8, Target.Y);
    Drag(Context, Point, Target);
    Check((Designer.Model.GuideCount = 2) AND (Designer.Model.Guides[1].Orientation = goVertical) AND
      Near(Designer.Model.Guides[1].Position, 120), 'Left ruler creates a vertical guide under pan and zoom');
    Point:=Designer.WorldToScreen(GuiPoint(120, 80));
    Target:=Designer.WorldToScreen(GuiPoint(146, 80));
    Drag(Context, Point, Target);
    Check(Near(Designer.Model.Guides[1].Position, 146), 'Dragging a guide moves it');
    Designer.Undo;
    Check(Near(Designer.Model.Guides[1].Position, 120), 'Guide move is one undo step');
    Designer.Redo;
    PointerEvent(Context, gekMouseDown, Target);
    PointerEvent(Context, gekMouseMove, Point);
    Key(Context, 27);
    PointerEvent(Context, gekMouseUp, Point);
    Check(Near(Designer.Model.Guides[1].Position, 146), 'Escape cancels guide movement');
    Drag(Context, Target, GuiPoint(Designer.AbsoluteBounds.Left + 6, Target.Y));
    Check(Designer.Model.GuideCount = 1, 'Return a guide to its ruler to remove it');
    Designer.Undo;
    Check(Designer.Model.GuideCount = 2, 'Removing a guide can be undone');
    Designer.ReadOnly:=True;
    Drag(Context, Ruler, Target);
    Check(Designer.Model.GuideCount = 2, 'Read-only ruler ignores guide creation');
    Designer.ReadOnly:=False;
    Element:=Designer.AddElement('Clip', GuiRect(60, 100, 40, 20));
    Designer.SnapOptions:=[gdsGuides, gdsGrid];
    Point:=Designer.WorldToScreen(GuiPoint(70, 110));
    Target:=Designer.WorldToScreen(GuiPoint(114, 110));
    Drag(Context, Point, Target);
    Check(Near(Element.Bounds.Left + Element.Bounds.Width, 146) AND Near(Element.Bounds.Top, 100),
      'Vertical guide snaps only the horizontal coordinate of the moving edge');
    Designer.ShowGuides:=False;
    Drag(Context, Ruler, Target);
    Check(Designer.Model.GuideCount = 2, 'Hidden guides cannot intercept or create ruler drags');
  finally
    Canvas.Free;
    Context.Free;
  end;
end;

procedure TestHandles;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    Element: TGuiDesignerElement;
    Part: TGuiDesignerHitPart;
    Rect, Expected: TGuiRect;
    Point: TGuiPoint;
    L, T, R, B: Single;
begin
  Context:=TGuiContext.Create;
  try
    Designer:=MakeDesigner(Context);
    Element:=Designer.AddElement('A', GuiRect(200, 150, 160, 100));
    Element.Selected:=True;
    for Part:=gdhTopLeft to gdhLeft do
    begin
      Element.Bounds:=GuiRect(200, 150, 160, 100);
      Rect:=Designer.HandleRect(Element, Part);
      Point:=GuiPoint(Rect.Left + 3, Rect.Top + 3);
      Check(Designer.HitTestDesigner(Point).Part = Part, 'Handle hit matches painted position ' + IntToStr(Ord(Part)));
      Drag(Context, Point, GuiPoint(Point.X + 20, Point.Y + 10));
      L:=200;
      T:=150;
      R:=360;
      B:=250;
      if Part IN [gdhTopLeft, gdhLeft, gdhBottomLeft] then L:=220;
      if Part IN [gdhTopRight, gdhRight, gdhBottomRight] then R:=380;
      if Part IN [gdhTopLeft, gdhTop, gdhTopRight] then T:=160;
      if Part IN [gdhBottomLeft, gdhBottom, gdhBottomRight] then B:=260;
      Expected:=GuiRect(L, T, R - L, B - T);
      Check(Near(Element.Bounds.Left, L) AND Near(Element.Bounds.Top, T) AND
        Near(Element.Bounds.Width, Expected.Width) AND Near(Element.Bounds.Height, Expected.Height),
        'Handle moves only its active edges ' + IntToStr(Ord(Part)));
    end;
    Element.Bounds:=GuiRect(200, 150, 160, 100);
    Rect:=Designer.HandleRect(Element, gdhTopLeft);
    Point:=GuiPoint(Rect.Left + 3, Rect.Top + 3);
    Drag(Context, Point, GuiPoint(Point.X - 80, Point.Y - 10), [gemShift]);
    Check(Near(Element.Bounds.Width / Element.Bounds.Height, 1.6) AND
      Near(Element.Bounds.Left + Element.Bounds.Width, 360) AND Near(Element.Bounds.Top + Element.Bounds.Height, 250),
      'Shift resize preserves aspect ratio and opposite corner');
    Rect:=Designer.HandleRect(Element, gdhRight);
    Point:=GuiPoint(Rect.Left + 3, Rect.Top + 3);
    Drag(Context, Point, GuiPoint(Point.X - 600, Point.Y));
    Check(Element.Bounds.Width = 8, 'Crossing the opposite edge enforces minimum size');
  finally
    Context.Free;
  end;
end;

procedure TestGroupsAndSnapping;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    A, B, Obstacle: TGuiDesignerElement;
    Point: TGuiPoint;
begin
  Context:=TGuiContext.Create;
  try
    Designer:=MakeDesigner(Context);
    A:=Designer.AddElement('A', GuiRect(100, 100, 80, 60));
    B:=Designer.AddElement('B', GuiRect(250, 100, 80, 60));
    Obstacle:=Designer.AddElement('Obstacle', GuiRect(400, 100, 100, 60));
    A.Selected:=True;
    B.Selected:=True;
    Obstacle.PreventOverlap:=True;
    Designer.MoveSelected(100, 0);
    Check((A.Bounds.Left = 100) AND (B.Bounds.Left = 250) AND NOT Designer.CanUndo,
      'Overlap rejection is atomic for the whole selected group');
    Obstacle.Visible:=False;
    Designer.MoveSelected(-200, -300);
    Check((A.Bounds.Left = 0) AND (B.Bounds.Left = 150) AND (A.Bounds.Top = 0),
      'Group clamping preserves relative spacing at surface edges');
    Designer.MoveSelected(100, 100);
    B.Selected:=False;
    Designer.ClearHistory;
    Designer.SnapOptions:=[gdsGrid];
    Designer.GridSize:=20;
    Point:=Designer.WorldToScreen(GuiPoint(130, 130));
    Drag(Context, Point, GuiPoint(Point.X + 13, Point.Y + 6));
    Check((A.Bounds.Left = 120) AND (A.Bounds.Top = 100), 'Dragging snaps group origin to grid');
    Point:=Designer.WorldToScreen(GuiPoint(150, 130));
    Drag(Context, Point, GuiPoint(Point.X + 13, Point.Y + 6), [gemAlt]);
    Check((A.Bounds.Left = 133) AND (A.Bounds.Top = 106), 'Alt bypasses grid snapping');
    Designer.ClearHistory;
    Point:=Designer.WorldToScreen(GuiPoint(160, 130));
    Drag(Context, Point, GuiPoint(Point.X + 1, Point.Y + 1));
    Check((A.Bounds.Left = 133) AND (A.Bounds.Top = 106) AND NOT Designer.CanUndo,
      'Selection click and pointer jitter do not snap an off-grid element');
    Point:=Designer.WorldToScreen(GuiPoint(213, 166));
    Drag(Context, Point, Point);
    Check((A.Bounds.Width = 80) AND (A.Bounds.Height = 60) AND NOT Designer.CanUndo,
      'Clicking a resize handle without dragging leaves geometry untouched');
    Designer.SnapOptions:=[gdsElements];
    Point:=Designer.WorldToScreen(GuiPoint(160, 130));
    Drag(Context, Point, GuiPoint(Point.X + 33, Point.Y));
    Check(A.Bounds.Left = 170, 'Magnetic snap aligns the moving right edge with a neighbour');
    B.Locked:=True;
    B.Selected:=True;
    Designer.SnapOptions:=[];
    Designer.MoveSelected(10, 0);
    Check((A.Bounds.Left = 180) AND (B.Bounds.Left = 250), 'Locked selected elements stay fixed during group moves');
  finally
    Context.Free;
  end;
end;

procedure TestSelectionAndPan;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    A, B: TGuiDesignerElement;
    Point, Target, Offset: TGuiPoint;
begin
  Context:=TGuiContext.Create;
  try
    Designer:=MakeDesigner(Context);
    A:=Designer.AddElement('A', GuiRect(100, 100, 80, 60));
    B:=Designer.AddElement('B', GuiRect(250, 100, 80, 60));
    Point:=Designer.WorldToScreen(GuiPoint(80, 80));
    Target:=Designer.WorldToScreen(GuiPoint(190, 170));
    Drag(Context, Point, Target);
    Check(A.Selected AND NOT B.Selected AND NOT Designer.CanUndo, 'Marquee selects intersecting elements without document history');
    Point:=Designer.WorldToScreen(GuiPoint(240, 80));
    Target:=Designer.WorldToScreen(GuiPoint(340, 170));
    Drag(Context, Point, Target, [gemCtrl]);
    Check(A.Selected AND B.Selected, 'Ctrl marquee adds to selection');
    Point:=Designer.WorldToScreen(GuiPoint(500, 300));
    PointerEvent(Context, gekMouseDown, Point);
    Key(Context, 27);
    PointerEvent(Context, gekMouseUp, Point);
    Check(A.Selected AND B.Selected, 'Escape preserves pre-marquee selection');
    Drag(Context, Point, Point);
    Check(Designer.SelectedCount = 0, 'Blank click clears selection');
    Offset:=Designer.ViewOffset;
    PointerEvent(Context, gekMouseDown, Point, [], gmbMiddle);
    PointerEvent(Context, gekMouseMove, GuiPoint(Point.X + 70, Point.Y + 25), [], gmbMiddle);
    PointerEvent(Context, gekMouseUp, GuiPoint(Point.X + 70, Point.Y + 25), [], gmbMiddle);
    Check(Near(Designer.ViewOffset.X, Offset.X + 70) AND Near(Designer.ViewOffset.Y, Offset.Y + 25),
      'Middle-drag commits pan without document history');
    Offset:=Designer.ViewOffset;
    PointerEvent(Context, gekMouseDown, Point, [], gmbMiddle);
    PointerEvent(Context, gekMouseMove, GuiPoint(Point.X + 20, Point.Y), [], gmbMiddle);
    Key(Context, 27);
    PointerEvent(Context, gekMouseUp, Point, [], gmbMiddle);
    Check(Near(Designer.ViewOffset.X, Offset.X), 'Escape restores the previous pan offset');
  finally
    Context.Free;
  end;
end;

procedure TestCommands;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    A, B: TGuiDesignerElement;
    ID: Int64;
begin
  Context:=TGuiContext.Create;
  try
    Designer:=MakeDesigner(Context);
    A:=Designer.AddElement('A', GuiRect(100, 100, 80, 60));
    B:=Designer.AddElement('B', GuiRect(250, 100, 80, 60));
    Designer.AddElement('C', GuiRect(400, 100, 80, 60));
    A.Selected:=True;
    B.Selected:=True;
    Designer.SetElementVisible(Designer.Model[2], False);
    Designer.SetElementLocked(Designer.Model[2], True);
    Check((Designer.SelectedCount = 2) AND A.Visible AND NOT A.Locked AND B.Visible AND NOT B.Locked AND
      NOT Designer.Model[2].Visible AND Designer.Model[2].Locked, 'Layer icon actions target one element without changing multi-selection');
    Designer.Undo;
    Designer.Undo;
    A:=Designer.Model[0];
    B:=Designer.Model[1];
    Check(Designer.Model[2].Visible AND NOT Designer.Model[2].Locked, 'Undo restores layer icon edits separately');
    Designer.BringSelectedToFront;
    Check((Designer.Model[1] = A) AND (Designer.Model[2] = B), 'Bring to front preserves selected layer order');
    Designer.SendSelectedToBack;
    Check((Designer.Model[0] = A) AND (Designer.Model[1] = B), 'Send to back preserves selected layer order');
    Designer.BringSelectedForward;
    Check((Designer.Model[1] = A) AND (Designer.Model[2] = B), 'Forward moves a selected block one layer');
    Designer.SendSelectedBackward;
    Check((Designer.Model[0] = A) AND (Designer.Model[1] = B), 'Backward moves a selected block one layer');
    ID:=A.ID;
    Designer.CopySelected;
    Designer.Paste;
    Check((Designer.Model.Count = 5) AND (Designer.SelectedCount = 2) AND
      (Designer.Model[3].ID <> ID) AND (Designer.Model[3].Bounds.Left = 120), 'Paste duplicates the group with fresh IDs and a grid offset');
    Designer.Undo;
    Check(Designer.Model.Count = 3, 'Paste is undoable as one operation');
    Designer.Redo;
    Designer.SetSelectedLocked(True);
    Designer.DeleteSelected;
    Check(Designer.Model.Count = 5, 'Delete preserves locked selections');
    Designer.SetSelectedLocked(False);
    Designer.SetSelectedVisible(False);
    Designer.ShowAllElements;
    Check(Designer.Model[3].Visible AND Designer.Model[4].Visible, 'Visibility commands restore hidden layers');
    Designer.DeleteSelected;
    Check(Designer.Model.Count = 3, 'Delete removes unlocked selected layers');
    Designer.Undo;
    Check(Designer.Model.Count = 5, 'Deletion restores geometry and selection on undo');
    Designer.MoveSelected(1, 0);
    Check(NOT Designer.CanRedo, 'A new edit discards the redo branch');
  finally
    Context.Free;
  end;
end;

procedure TestPropertyEdits;
var
  Designer: TGuiDesignerSurface;
  Layer, Values, Other: TGuiDesignerElement;
  ID: Int64;
begin
  Designer:=TGuiDesignerSurface.Create;
  try
    Layer:=Designer.AddElement('Title', GuiRect(20, 20, 100, 40));
    ID:=Layer.ID;
    Other:=Designer.AddElement('Guard', GuiRect(160, 20, 100, 40));
    Other.PreventOverlap:=True;
    Values:=Layer.Clone;
    try
      Check(NOT Designer.TryApplyElementProperties(Layer, Values), 'Unchanged properties do not create history');
      Values.Opacity:=0.75;
      Values.Bounds:=GuiRect(120, 20, 100, 40);
      Check(NOT Designer.TryApplyElementProperties(Layer, Values) AND (Layer.Opacity = 1), 'Overlap rejection is atomic');
      Values.Bounds:=GuiRect(40, 20, 100, 40);
      Layer.Locked:=True;
      Check(NOT Designer.TryApplyElementProperties(Layer, Values), 'Locked layers reject property edits');
      Layer.Locked:=False;
      Designer.ReadOnly:=True;
      Check(NOT Designer.TryApplyElementProperties(Layer, Values), 'Read-only surfaces reject property edits');
      Designer.ReadOnly:=False;
      Check(NOT Designer.TryApplyElementProperties(Other, Values) AND NOT Designer.CanUndo, 'Mismatched identities leave history untouched');
      Check(Designer.TryApplyElementProperties(Layer, Values, 1), 'First edit records a snapshot');
      Values.Opacity:=0.25;
      Values.TextColor:=GuiColor(10, 20, 30, 40);
      Values.Caption:='Updated';
      Values.ImageMode:=gdiTile;
      Check(Designer.TryApplyElementProperties(Layer, Values, 1), 'Further changes continue the same operation');
      Designer.Undo;
      Layer:=Designer.Model.FindElement(ID);
      Check((Layer.Bounds.Left = 20) AND (Layer.Opacity = 1) AND (Layer.Caption = '') AND NOT Designer.CanUndo,
        'Undo restores all values from before a grouped edit');
      Designer.Redo;
      Layer:=Designer.Model.FindElement(ID);
      Check((Layer.TextColor.A = 40) AND (Layer.Caption = 'Updated') AND (Layer.ImageMode = gdiTile), 'Redo restores the edited appearance');
      Values.Opacity:=0.5;
      Designer.TryApplyElementProperties(Layer, Values, 1);
      Values.Opacity:=0.25;
      Designer.TryApplyElementProperties(Layer, Values, 1);
      Designer.Undo;
      Check((Designer.Model.FindElement(ID).Opacity = 1) AND NOT Designer.CanUndo, 'Returning to the starting value removes a redundant drag');
    finally
      Values.Free;
    end;
  finally
    Designer.Free;
  end;
end;

procedure TestPaintingAndLifetime;
var Context: TGuiContext;
    Designer: TGuiDesignerSurface;
    Parent, Sibling: TGuiControl;
    Canvas: TProbeCanvas;
    Observer: TObserver;
    Element: TGuiDesignerElement;
    I: Integer;
begin
  Context:=TGuiContext.Create;
  Canvas:=TProbeCanvas.Create;
  Observer:=TObserver.Create;
  try
    Designer:=MakeDesigner(Context);
    Element:=Designer.AddElement('A', GuiRect(0, 0, 1, 1));
    Element.Selected:=True;
    Element.Opacity:=0.5;
    for I:=1 to 10 do
    begin
      Designer.Bounds:=GuiRect(0, 0, I, I);
      Designer.ZoomToFit;
      Designer.Paint(Canvas);
    end;
    Check(Canvas.Depth = 0, 'Tiny designer surfaces balance their clips');
    Designer.Bounds:=GuiRect(20, 30, 800, 550);
    Designer.SurfaceWidth:=1000000;
    Designer.SurfaceHeight:=1000000;
    Designer.GridSize:=1;
    Designer.Zoom:=32;
    Designer.Paint(Canvas);
    Check((Canvas.Depth = 0) AND (Canvas.Calls < 10000), 'Grid painting remains bounded on huge zoomed surfaces');
    Designer.Zoom:=1;
    Element.Bounds:=GuiRect(100, 100, 100, 60);
    Designer.OnPaintElement:=Observer.DestroyPaint;
    Sibling:=TGuiControl.Create;
    Sibling.Bounds:=GuiRect(0, 0, 10, 10);
    Context.Root.Add(Sibling);
    Context.Root.Paint(Canvas);
    Check((Canvas.Depth = 0) AND (Context.Root.ChildCount = 1) AND (Context.Root.Children[0] = Sibling),
      'Custom painting may destroy the surface without losing its following sibling');
    Sibling.Free;
    Parent:=TGuiControl.Create;
    Parent.Bounds:=GuiRect(0, 0, 800, 550);
    Parent.ClipChildren:=True;
    Context.Root.Add(Parent);
    Designer:=TGuiDesignerSurface.Create;
    Parent.Add(Designer);
    Designer.AddElement('A', GuiRect(100, 100, 100, 60));
    Designer.OnPaintElement:=Observer.DestroyPaintParent;
    Context.Root.Paint(Canvas);
    Check((Canvas.Depth = 0) AND (Context.Root.ChildCount = 0), 'Custom painting may remove its clipped parent safely');
    Designer:=MakeDesigner(Context);
    Element:=Designer.AddElement('A', GuiRect(100, 100, 80, 60));
    Element.Selected:=True;
    Designer.OnChange:=Observer.DestroySender;
    Designer.MoveSelected(10, 0);
    Check(Context.Root.ChildCount = 0, 'Commit callback may destroy the surface safely');
  finally
    Observer.Free;
    Canvas.Free;
    Context.Free;
  end;
end;

begin
  try
    TestModel;
    TestTransforms;
    TestGestures;
    TestRulersAndGuides;
    TestHandles;
    TestGroupsAndSnapping;
    TestSelectionAndPan;
    TestCommands;
    TestPropertyEdits;
    TestPaintingAndLifetime;
    WriteLn('Designer tests passed.');
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      Halt(1);
    end;
  end;
end.
