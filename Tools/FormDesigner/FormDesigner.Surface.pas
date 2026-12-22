unit FormDesigner.Surface;

interface

uses
  Classes, SysUtils, StrUtils, Math, Generics.Collections, Xml.XMLIntf, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Actions, PasSDL3.GUI.Theme, PasSDL3.GUI.Loader.XML, FormDesigner.Document, FormDesigner.Catalog, FormDesigner.Images,
  FormDesigner.Guides, FormDesigner.Docking, PasSDL3.GUI.Docking.Model, PasSDL3.GUI.Controls.Docking;

const
  SURFACE_MARGIN = 24;

type
  { Loads a document through the XML loader. Ribbon commands resolve to idle
    actions because the application that owns them is not running. }
  TFormLoader = class
  private
    FLoader: TGuiXmlLoader;
    FActions: TObjectDictionary<String, TGuiAction>;
    FControls: TDictionary<Integer, TGuiControl>;
    FImages: TFormImages;
    function ResolveImage(const AName: String): TGuiDrawable;
    function ResolveAction(const AID: String): TGuiAction;
    procedure ControlCreated(Sender: TObject; AControl: TGuiControl; const ANode: IXMLNode);
  public
    constructor Create;
    destructor Destroy; override;
    function Load(const AXml: String; AParent: TGuiControl): TGuiControl;
    property Controls: TDictionary<Integer, TGuiControl> read FControls;
    { Not owned. }
    property Images: TFormImages read FImages write FImages;
  end;

  TSurfaceMode = (smIdle, smPress, smMove, smSize, smBand, smPlace, smGuide, smDock, smDivider, smTool);

  { Positions that a dragged edge or center can snap to. }
  TAlignTargets = record
  private
    FEdgesX, FCentersX, FEdgesY, FCentersY: TArray<Single>;
  end;

  TFormSurface = class(TGuiControl)
  private
    FDocument: TFormDocument;
    FLoader: TFormLoader;
    FHolder, FPreview, FRuler: TGuiControl;
    FScope: Integer;
    FTheme: TGuiTheme;
    FMode: TSurfaceMode;
    FPress, FCurrent: TGuiPoint;
    FHandle: Integer;
    FPressed, FTarget: TFormNode;
    FStart: TDictionary<Integer, TGuiRect>;
    FPages: TDictionary<Integer, Integer>;
    { Documents whose tab is in front. }
    FActive: TList<Integer>;
    FDockID, FSplitSide: String;
    FDockSpace: TFormNode;
    FDockDrop: TGuiDockDrop;
    FDivider: TGuiDockNode;
    FToolDrop: TToolDrop;
    FMoved: TGuiRect;
    FPlacing: String;
    FCollapse: Boolean;
    FOptions: TGridOptions;
    FGuide: TGuideLine;
    FGuideIndex: Integer;
    FGuideX, FGuideY: Single;
    FOnSelect, FOnPlaced, FOnAdd, FOnOpen: TNotifyEvent;
    procedure SetPlacing(const AValue: String);
    procedure Selected;
    function Shown(AControl: TGuiControl): Boolean;
    function ContentOf(ANode: TFormNode): TGuiControl;
    function Children(ANode: TFormNode; const P: TGuiPoint; AExclude: Boolean): TFormNode;
    function ContainerAt(const P: TGuiPoint; const AKind: String; AExclude: Boolean): TFormNode;
    function DraggedKinds: TArray<String>;
    function HandleRect(const R: TGuiRect; AIndex: Integer): TGuiRect;
    function HandleAllowed(ANode: TFormNode; AIndex: Integer): Boolean;
    function HandleAt(const P: TGuiPoint): Integer;
    procedure Prepare(ANode: TFormNode);
    procedure Dock(ANode: TFormNode; const P: TGuiPoint);
    procedure MakeRoom(ANode: TFormNode);
    procedure ConnectNewest(ALink: TFormNode);
    function AddRect: TGuiRect;
    function Snap(AValue: Single; AStep: Integer): Single;
    function GetBase: TFormNode;
    procedure ShowScope;
    function GetGuides: TGuideLines;
    { The guide line at a point, or on its mark in the ruler. }
    function GuideAt(const P: TGuiPoint): Integer;
    function StartGuide(const P: TGuiPoint): Boolean;
    procedure DragGuide(AModifiers: TGuiEventModifiers);
    procedure DropGuide;
    function Targets(AParent: TFormNode): TAlignTargets;
    function BandRect: TGuiRect;
    function FlowIndex(AParent: TFormNode; const P: TGuiPoint): Integer;
    function SwitchPage(const P: TGuiPoint; ANode: TFormNode): Boolean;
    function DockTabs: TGuiDocumentTabs;
    { Starts dragging a tab or a divider of a dock space. }
    function PressDock(ANode: TFormNode): Boolean;
    procedure DragDivider;
    procedure DropDock;
    { A docked tool window comes loose under the pointer. }
    procedure Undock;
    procedure DragTool(AModifiers: TGuiEventModifiers);
    procedure DropTool;
    procedure PaintDock(ACanvas: TGuiCanvas; const AAccent, ATint: TGuiColor);
    procedure CaptureStart;
    procedure DragMove(AModifiers: TGuiEventModifiers);
    procedure DragSize(AModifiers: TGuiEventModifiers);
    procedure AlignMove(var ADelta: TGuiPoint);
    procedure Cancel;
    procedure Drop;
    procedure DropSize;
    procedure SelectBand;
    procedure Nudge(AX, AY: Single);
    function StartOrigin(ANode: TFormNode): TGuiPoint;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create(ADocument: TFormDocument); reintroduce;
    destructor Destroy; override;
    { Builds the preview from the document. Raises when the loader refuses it. }
    procedure Rebuild;
    procedure RevealSelection;
    { Shows the tabs that the file names instead of the last ones. }
    procedure ForgetTabs;
    { Shows a dialog or popup menu by itself instead of the form. }
    procedure Open(ANode: TFormNode);
    { Back to the form. }
    procedure Close;
    { Goes to where the selected element is shown. }
    procedure FollowSelection;
    function Scoped: Boolean;
    procedure SetGuides(const AGuides: TGuideLines; const ACaption: String);
    function ControlOf(ANode: TFormNode): TGuiControl;
    function RectOf(ANode: TFormNode): TGuiRect;
    { True when x and y of the element decide where it is. }
    function Placed(ANode: TFormNode): Boolean;
    function NodeAt(const P: TGuiPoint): TFormNode;
    function ContainerAccepts(ANode: TFormNode; const AKinds: TArray<String>): Boolean;
    { Adds an element inside the container under the point, or below AParent. }
    function Place(const AKind: String; const R: TGuiRect; ASized: Boolean; AParent: TFormNode = nil): Boolean;
    { Selects what is under a point unless it already belongs to the selection. }
    procedure SelectAt(const P: TGuiPoint);
    procedure Paint(ACanvas: TGuiCanvas); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Theme: TGuiTheme read FTheme write FTheme;
    property Preview: TGuiControl read FPreview;
    { right or bottom puts the next document beside the selected one. }
    property SplitSide: String read FSplitSide write FSplitSide;
    property Placing: String read FPlacing write SetPlacing;
    { The element that fills the surface: the form, or the dialog being designed. }
    property Base: TFormNode read GetBase;
    property Options: TGridOptions read FOptions;
    property Guides: TGuideLines read GetGuides;
    property OnSelect: TNotifyEvent read FOnSelect write FOnSelect;
    property OnPlaced: TNotifyEvent read FOnPlaced write FOnPlaced;
    { The + beside an element that holds pages, columns or the like. }
    property OnAdd: TNotifyEvent read FOnAdd write FOnAdd;
    { A double click on an element. }
    property OnOpen: TNotifyEvent read FOnOpen write FOnOpen;
    property Loader: TFormLoader read FLoader;
  end;

implementation

uses
  PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Pages, PasSDL3.GUI.Controls.TitleBar, PasSDL3.GUI.Controls.Dialogs,
  PasSDL3.GUI.Controls.Forms, FormDesigner.MenuView;

const
  HANDLE_SIZE = 7;
  DRAG_THRESHOLD = 4;
  GUIDE_DISTANCE = 5;
  NO_GUIDE = -1;
  RULER_SIZE = 18;
  { Edges moved by each handle, clockwise from the top left corner. }
  HANDLE_X: array[0..7] of Integer = (-1, 0, 1, 1, 1, 0, -1, -1);
  HANDLE_Y: array[0..7] of Integer = (-1, -1, -1, 0, 1, 1, 1, 0);

type
  { Lies behind the previewed controls. It is not part of the document. }
  TFormGrid = class(TGuiControl)
  private
    FSurface: TFormSurface;
  public
    procedure Paint(ACanvas: TGuiCanvas); override;
  end;

procedure TFormGrid.Paint(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  X, Y, Left, Top: Single;
  Ink: TGuiColor;
  Options: TGridOptions;

  { Small grids show every second or fourth step to stay readable. }
  function Step(ASize: Integer): Integer;
  begin
    Result:=ASize;
    while Result < 12 do
      Result:=Result * 2;
  end;

begin
  Options:=FSurface.Options;
  if NOT Options.Show then
    Exit;
  R:=Parent.AbsoluteBounds;
  Left:=R.Left + Step(Options.Width);
  Top:=R.Top + Step(Options.Height);
  if Parent IS TGuiDialog then
    while Top < R.Top + TGuiDialog(Parent).TitleBarHeight do
      Top:=Top + Step(Options.Height);
  Ink:=FSurface.Theme.MutedText;
  Ink.A:=70;
  if Options.Style = gsLines then
  begin
    Ink.A:=34;
    X:=Left;
    while X < R.Left + R.Width do
    begin
      ACanvas.FillRect(GuiRect(X, Top, 1, R.Top + R.Height - Top), Ink);
      X:=X + Step(Options.Width);
    end;
    Y:=Top;
    while Y < R.Top + R.Height do
    begin
      ACanvas.FillRect(GuiRect(R.Left, Y, R.Width, 1), Ink);
      Y:=Y + Step(Options.Height);
    end;
    Exit;
  end;
  Y:=Top;
  while Y < R.Top + R.Height do
  begin
    X:=Left;
    while X < R.Left + R.Width do
    begin
      if Options.Style = gsDots then
        ACanvas.FillRect(GuiRect(X, Y, 1, 1), Ink)
      else
      begin
        ACanvas.FillRect(GuiRect(X - 2, Y, 5, 1), Ink);
        ACanvas.FillRect(GuiRect(X, Y - 2, 1, 5), Ink);
      end;
      X:=X + Step(Options.Width);
    end;
    Y:=Y + Step(Options.Height);
  end;
end;

type
  { Rulers, guide lines and the numbers beside a drag. It lies above the form. }
  TFormRuler = class(TGuiControl)
  private
    FSurface: TFormSurface;
    procedure PaintRulers(ACanvas: TGuiCanvas; const AForm: TGuiRect);
    procedure PaintNumbers(ACanvas: TGuiCanvas);
  public
    procedure Paint(ACanvas: TGuiCanvas); override;
    { The surface calls this after its own marks. }
    procedure Draw(ACanvas: TGuiCanvas);
  end;

procedure TFormRuler.PaintRulers(ACanvas: TGuiCanvas; const AForm: TGuiRect);
var
  Area, R: TGuiRect;
  Back, Ink, Mark: TGuiColor;
  Position, Size: Integer;
  Node: TFormNode;
  Guide: TGuideLine;
begin
  Area:=FSurface.AbsoluteBounds;
  Back:=FSurface.Theme.PanelBackground;
  Ink:=FSurface.Theme.MutedText;
  Mark:=GuiColor(0, 132, 255, 70);
  ACanvas.FillRect(GuiRect(Area.Left, Area.Top, Area.Width, RULER_SIZE), Back);
  ACanvas.FillRect(GuiRect(Area.Left, Area.Top, RULER_SIZE, Area.Height), Back);
  { Where the selected elements are }
  for Node IN FSurface.FDocument.Selected do
    if (Node <> FSurface.Base) AND Assigned(FSurface.ControlOf(Node)) AND FSurface.Shown(FSurface.ControlOf(Node)) then
    begin
      R:=FSurface.RectOf(Node);
      ACanvas.FillRect(GuiRect(R.Left, Area.Top, R.Width, RULER_SIZE), Mark);
      ACanvas.FillRect(GuiRect(Area.Left, R.Top, RULER_SIZE, R.Height), Mark);
    end;
  Position:=0;
  while Position <= Max(AForm.Width, AForm.Height) do
  begin
    Size:=4;
    if Position MOD 100 = 0 then
      Size:=RULER_SIZE
    else
    if Position MOD 50 = 0 then
      Size:=8;
    if Position <= AForm.Width then
    begin
      ACanvas.FillRect(GuiRect(AForm.Left + Position, Area.Top + RULER_SIZE - Size, 1, Size), Ink);
      if (Position MOD 100 = 0) AND (Position + 30 < AForm.Width) then
        DrawControlText(ACanvas, IntToStr(Position), GuiRect(AForm.Left + Position + 3, Area.Top, 40, RULER_SIZE - 4), Ink);
    end;
    if Position <= AForm.Height then
    begin
      ACanvas.FillRect(GuiRect(Area.Left + RULER_SIZE - Size, AForm.Top + Position, Size, 1), Ink);
      { The numbers do not fit upright beyond three digits. }
      if (Position MOD 100 = 0) AND (Position > 0) AND (Position + 16 < AForm.Height) then
        DrawControlText(ACanvas, IntToStr(Position), GuiRect(Area.Left, AForm.Top + Position + 1, RULER_SIZE + 6, 14), Ink, ghtaLeft);
    end;
    Inc(Position, 10);
  end;
  if FSurface.Options.Guides then
    for Guide IN FSurface.Guides do
      if Guide.Vertical then
        ACanvas.FillRect(GuiRect(AForm.Left + Guide.Position - 2, Area.Top + RULER_SIZE - 6, 5, 6), GuiColor(0, 176, 190))
      else
        ACanvas.FillRect(GuiRect(Area.Left + RULER_SIZE - 6, AForm.Top + Guide.Position - 2, 6, 5), GuiColor(0, 176, 190));
end;

{ The position of a moved element or the size of a resized one, beside the pointer. }
procedure TFormRuler.PaintNumbers(ACanvas: TGuiCanvas);
var
  R, Box: TGuiRect;
  Text: String;
begin
  case FSurface.FMode of
    smMove:
    begin
      if Length(FSurface.FDocument.SelectedRoots) = 0 then
        Exit;
      R:=FSurface.ControlOf(FSurface.FDocument.SelectedRoots[0]).Bounds;
      Text:=Format('%.0f, %.0f', [R.Left, R.Top]);
    end;
    smSize:
    begin
      R:=FSurface.ControlOf(FSurface.FDocument.Selected[0]).Bounds;
      Text:=Format('%.0f x %.0f', [R.Width, R.Height]);
    end;
    smGuide: Text:=IntToStr(FSurface.FGuide.Position);
    else Exit;
  end;
  Box:=GuiRect(FSurface.FCurrent.X + 14, FSurface.FCurrent.Y + 18, 84, 20);
  Box.Left:=Min(Box.Left, FSurface.AbsoluteBounds.Left + FSurface.Bounds.Width - Box.Width);
  Box.Top:=Min(Box.Top, FSurface.AbsoluteBounds.Top + FSurface.Bounds.Height - Box.Height);
  ACanvas.FillRoundedRect(Box, 3, GuiColor(20, 24, 30, 230));
  DrawControlText(ACanvas, Text, Box, GuiColor(255, 255, 255), ghtaCenter);
end;

procedure TFormRuler.Paint(ACanvas: TGuiCanvas);
begin
end;

procedure TFormRuler.Draw(ACanvas: TGuiCanvas);
var
  Form: TGuiRect;
  Guide: TGuideLine;
  Lines: TGuideLines;
  Font: String;
  I: Integer;
begin
  if NOT Assigned(FSurface.FPreview) then
    Exit;
  Font:=ACanvas.FontName;
  ACanvas.FontName:=FontName;
  Form:=FSurface.FPreview.AbsoluteBounds;
  if FSurface.Options.Rulers then
    PaintRulers(ACanvas, Form);
  Lines:=nil;
  if FSurface.Options.Guides then
    Lines:=FSurface.Guides;
  if FSurface.FMode = smGuide then
  begin
    if InRange(FSurface.FGuideIndex, 0, High(Lines)) then
      Lines[FSurface.FGuideIndex]:=FSurface.FGuide
    else
      Lines:=Lines + [FSurface.FGuide];
  end;
  for I:=0 to High(Lines) do
  begin
    Guide:=Lines[I];
    if Guide.Vertical then
      ACanvas.FillRect(GuiRect(Form.Left + Guide.Position, Form.Top - 4, 1, Form.Height + 8), GuiColor(0, 176, 190))
    else
      ACanvas.FillRect(GuiRect(Form.Left - 4, Form.Top + Guide.Position, Form.Width + 8, 1), GuiColor(0, 176, 190));
  end;
  PaintNumbers(ACanvas);
  ACanvas.FontName:=Font;
end;

{ TFormLoader }

constructor TFormLoader.Create;
begin
  inherited;
  FLoader:=TGuiXmlLoader.Create;
  FLoader.OnResolveAction:=ResolveAction;
  FLoader.OnResolveImage:=ResolveImage;
  FLoader.OnControlCreated:=ControlCreated;
  FActions:=TObjectDictionary<String, TGuiAction>.Create([doOwnsValues]);
  FControls:=TDictionary<Integer, TGuiControl>.Create;
end;

destructor TFormLoader.Destroy;
begin
  FControls.Free;
  FActions.Free;
  FLoader.Free;
  inherited;
end;

function TFormLoader.ResolveImage(const AName: String): TGuiDrawable;
begin
  Result:=GuiEmptyDrawable;
  if Assigned(FImages) then
    Result:=FImages.Resolve(AName);
end;

function TFormLoader.ResolveAction(const AID: String): TGuiAction;
begin
  if FActions.TryGetValue(AID, Result) then
    Exit;
  Result:=TGuiAction.Create(AID, AID, nil);
  FActions.Add(AID, Result);
end;

procedure TFormLoader.ControlCreated(Sender: TObject; AControl: TGuiControl; const ANode: IXMLNode);
begin
  if ANode.HasAttribute(PREVIEW_ID) then
    FControls.AddOrSetValue(ANode.Attributes[PREVIEW_ID], AControl);
end;

function TFormLoader.Load(const AXml: String; AParent: TGuiControl): TGuiControl;
var
  Control: TGuiControl;
begin
  FControls.Clear;
  Result:=FLoader.LoadFromString(AXml, AParent);
  { Show the window buttons that a custom frame will have. }
  for Control IN FControls.Values do
    if Control IS TGuiTitleBar then
      TGuiTitleBar(Control).ConfigureFrame(True, True, 0);
end;

{ TFormSurface }

constructor TFormSurface.Create(ADocument: TFormDocument);
begin
  inherited Create;
  FDocument:=ADocument;
  FLoader:=TFormLoader.Create;
  FStart:=TDictionary<Integer, TGuiRect>.Create;
  FPages:=TDictionary<Integer, Integer>.Create;
  FActive:=TList<Integer>.Create;
  { A disabled parent keeps the previewed controls away from focus and input. }
  FHolder:=TGuiTransparentPanel.Create;
  FHolder.Enabled:=False;
  Add(FHolder);
  FTheme:=GuiStudioTheme;
  FRuler:=TFormRuler.Create;
  TFormRuler(FRuler).FSurface:=Self;
  FRuler.FontName:='small';
  Add(FRuler);
  FOptions:=TGridOptions.Create;
  FGuideX:=NO_GUIDE;
  FGuideY:=NO_GUIDE;
  CanFocus:=True;
  TabStop:=True;
end;

destructor TFormSurface.Destroy;
begin
  { Controls release their action links before the actions go away. }
  FreeAndNil(FHolder);
  FLoader.Free;
  FPages.Free;
  FActive.Free;
  FStart.Free;
  FOptions.Free;
  inherited;
end;

procedure TFormSurface.Rebuild;
var
  Pair: TPair<Integer, Integer>;
  Control: TGuiControl;
  Size: TGuiSize;
  Grid: TFormGrid;
  Tabs: TGuiDocumentTabs;
  ID: String;
  I: Integer;
begin
  FMode:=smIdle;
  FDivider:=nil;
  FPressed:=nil;
  FTarget:=nil;
  FLoader.Controls.Clear;
  FHolder.Clear;
  FPreview:=nil;
  FPreview:=FLoader.Load(FDocument.PreviewXml, FHolder);
  GuiApplyTheme(FPreview, FTheme);
  ShowScope;
  FPreview.Align:=gaNone;
  if (FPreview.ClassType = TGuiForm) OR (FPreview.ClassType = TGuiDialog) then
  begin
    Grid:=TFormGrid.Create;
    Grid.FSurface:=Self;
    FPreview.Add(Grid);
    Grid.SendToBack;
  end;
  Size:=GuiSize(FPreview.Bounds.Width, FPreview.Bounds.Height);
  if NOT (FPreview IS TFormMenuView) then
    Size:=GuiSize(Base.Number('width', Size.Width), Base.Number('height', Size.Height));
  if Size.Width < 16 then
    Size.Width:=640;
  if Size.Height < 16 then
    Size.Height:=440;
  FPreview.Bounds:=GuiRect(SURFACE_MARGIN, SURFACE_MARGIN, Size.Width, Size.Height);
  for Pair IN FPages do
    if FLoader.Controls.TryGetValue(Pair.Key, Control) AND (Control IS TGuiPageControl) then
      TGuiPageControl(Control).SelectedIndex:=Pair.Value;
  for I IN FActive.ToArray do
    if FLoader.Controls.TryGetValue(I, Control) then
    begin
      Tabs:=DocumentTabs(Control, ID);
      if Assigned(Tabs) then
        Tabs.Select(ID);
    end;
  Bounds:=GuiRect(Bounds.Left, Bounds.Top, Size.Width + 2 * SURFACE_MARGIN, Size.Height + 2 * SURFACE_MARGIN);
  RevealSelection;
  InvalidateLayout;
  FHolder.Arrange(GuiRect(0, 0, Bounds.Width, Bounds.Height));
end;

{ Takes dialogs and the like off the form, and puts the one being designed in its place. }
procedure TFormSurface.ShowScope;
var
  Node: TFormNode;
  Control: TGuiControl;
  Menu: TFormMenuView;

  procedure Hide(ANode: TFormNode);
  var
    I: Integer;
  begin
    if KindTray(ANode.Kind) AND Assigned(ControlOf(ANode)) then
      ControlOf(ANode).Visible:=False;
    for I:=0 to ANode.Count - 1 do
      Hide(ANode.Children[I]);
  end;

begin
  Hide(FDocument.Root);
  Node:=nil;
  if FScope <> 0 then
    Node:=FDocument.Find(FScope);
  Control:=ControlOf(Node);
  if NOT Assigned(Control) OR NOT KindOpens(Node.Kind) then
  begin
    FScope:=0;
    Exit;
  end;
  FPreview.Visible:=False;
  if SameText(Node.Kind, 'popupmenu') then
  begin
    Menu:=TFormMenuView.Create;
    FHolder.Add(Menu);
    Menu.Build(Node, FLoader.Controls);
    GuiApplyTheme(Menu, FTheme);
    FLoader.Controls.AddOrSetValue(Node.ID, Menu);
    FPreview:=Menu;
    Exit;
  end;
  FHolder.Add(Control);
  Control.Visible:=True;
  TGuiDialog(Control).WindowState:=gdsNormal;
  FPreview:=Control;
end;

function TFormSurface.Scoped: Boolean;
begin
  Result:=FScope <> 0;
end;

function TFormSurface.GetBase: TFormNode;
begin
  Result:=nil;
  if FScope <> 0 then
    Result:=FDocument.Find(FScope);
  if NOT Assigned(Result) then
    Result:=FDocument.Root;
end;

procedure TFormSurface.Open(ANode: TFormNode);
begin
  Cancel;
  FScope:=ANode.ID;
  FDocument.Select(ANode);
  Rebuild;
end;

procedure TFormSurface.Close;
begin
  Cancel;
  FDocument.Select(Base);
  FScope:=0;
  Rebuild;
end;

procedure TFormSurface.FollowSelection;
var
  Node, Owner: TFormNode;
  Wanted: Integer;
begin
  Node:=FDocument.Selected[0];
  if Node = Base then
    Exit;
  Owner:=Node.Parent;
  while Assigned(Owner) AND NOT KindOpens(Owner.Kind) do
    Owner:=Owner.Parent;
  Wanted:=0;
  if Assigned(Owner) then
    Wanted:=Owner.ID
  else
  if KindTray(Node.Kind) then
    Exit;
  if Wanted = FScope then
    Exit;
  FScope:=Wanted;
  Rebuild;
end;

function TFormSurface.GetGuides: TGuideLines;
begin
  Result:=GuidesFromText(Base[GUIDES_NAME]);
end;

procedure TFormSurface.SetGuides(const AGuides: TGuideLines; const ACaption: String);
begin
  FDocument.BeginEdit;
  if Length(AGuides) = 0 then
    Base.Delete(GUIDES_NAME)
  else
    Base[GUIDES_NAME]:=GuidesToText(AGuides);
  FDocument.EndEdit(ACaption);
end;

function TFormSurface.GuideAt(const P: TGuiPoint): Integer;
var
  Lines: TGuideLines;
  Form: TGuiRect;
  I: Integer;
  OnRuler: Boolean;
begin
  Result:=-1;
  if NOT FOptions.Guides OR FOptions.Lock OR NOT Assigned(FPreview) OR (FPlacing <> '') then
    Exit;
  Form:=FPreview.AbsoluteBounds;
  Lines:=Guides;
  for I:=High(Lines) downto 0 do
    if Lines[I].Vertical then
    begin
      OnRuler:=FOptions.Rulers AND (P.Y < AbsoluteBounds.Top + RULER_SIZE);
      { Between controls a line can be taken anywhere. }
      if (Abs(P.X - Form.Left - Lines[I].Position) <= 3) AND (OnRuler OR (NodeAt(P) = Base)) then
        Exit(I);
    end else
    begin
      OnRuler:=FOptions.Rulers AND (P.X < AbsoluteBounds.Left + RULER_SIZE);
      if (Abs(P.Y - Form.Top - Lines[I].Position) <= 3) AND (OnRuler OR (NodeAt(P) = Base)) then
        Exit(I);
    end;
end;

function TFormSurface.StartGuide(const P: TGuiPoint): Boolean;
var
  Top, Left: Boolean;
begin
  FGuideIndex:=GuideAt(P);
  if FGuideIndex >= 0 then
  begin
    FGuide:=Guides[FGuideIndex];
    FMode:=smGuide;
    Exit(True);
  end;
  Top:=P.Y < AbsoluteBounds.Top + RULER_SIZE;
  Left:=P.X < AbsoluteBounds.Left + RULER_SIZE;
  Result:=FOptions.Rulers AND (FPlacing = '') AND (Top OR Left);
  if NOT Result OR (Top AND Left) OR FOptions.Lock then
    Exit;
  { The ruler at the top gives a horizontal line, the one at the side a vertical line. }
  FGuide:=GuideLine(Left, -1000);
  FOptions.Guides:=True;
  FMode:=smGuide;
end;

procedure TFormSurface.DragGuide(AModifiers: TGuiEventModifiers);
var
  Form: TGuiRect;
  Position: Single;
  Step: Integer;
begin
  Form:=FPreview.AbsoluteBounds;
  if FGuide.Vertical then
  begin
    Position:=FCurrent.X - Form.Left;
    Step:=FOptions.Width;
  end else
  begin
    Position:=FCurrent.Y - Form.Top;
    Step:=FOptions.Height;
  end;
  if gemAlt IN AModifiers then
    Position:=Round(Position)
  else
    Position:=Snap(Position, Step);
  FGuide:=GuideLine(FGuide.Vertical, Round(Position));
end;

{ A line that leaves the form goes away. }
procedure TFormSurface.DropGuide;
var
  Lines: TGuideLines;
  Size: Single;
  Kept: Boolean;
begin
  Size:=FPreview.Bounds.Height;
  if FGuide.Vertical then
    Size:=FPreview.Bounds.Width;
  Kept:=(FGuide.Position >= 0) AND (FGuide.Position <= Size);
  Lines:=Guides;
  if FGuideIndex < 0 then
  begin
    if NOT Kept then
      Exit;
    Lines:=Lines + [FGuide];
  end else
  if Kept then
    Lines[FGuideIndex]:=FGuide
  else
    Delete(Lines, FGuideIndex, 1);
  if GuidesToText(Lines) <> Base[GUIDES_NAME] then
    SetGuides(Lines, 'Guide line');
end;

{ Turns the pages that hold the selected elements to the front. }
procedure TFormSurface.RevealSelection;
var
  Node: TFormNode;
  Control: TGuiControl;
  I: Integer;
  Tabs: TGuiDocumentTabs;
  ID: String;
begin
  for Node IN FDocument.Selected do
  begin
    Control:=ControlOf(Node);
    while Assigned(Control) AND (Control <> FHolder) do
    begin
      if (Control IS TGuiPage) AND (Control.Parent IS TGuiPageControl) then
        for I:=0 to TGuiPageControl(Control.Parent).PageCount - 1 do
          if TGuiPageControl(Control.Parent).Pages[I] = Control then
            TGuiPageControl(Control.Parent).SelectedIndex:=I;
      Tabs:=DocumentTabs(Control, ID);
      if Assigned(Tabs) AND (NOT Tabs.Panels[ID].Docked OR (Tabs.Panels[ID].Group.Active <> Tabs.Panels[ID])) then
        Tabs.Select(ID);
      Control:=Control.Parent;
    end;
  end;
  FPages.Clear;
  for I IN FLoader.Controls.Keys do
    if FLoader.Controls[I] IS TGuiPageControl then
      FPages.Add(I, TGuiPageControl(FLoader.Controls[I]).SelectedIndex);
  FActive.Clear;
  for I IN FLoader.Controls.Keys do
  begin
    Tabs:=DocumentTabs(FLoader.Controls[I], ID);
    if Assigned(Tabs) AND Tabs.Panels[ID].Docked AND (Tabs.Panels[ID].Group.Active = Tabs.Panels[ID]) then
      FActive.Add(I);
  end;
end;

procedure TFormSurface.ForgetTabs;
begin
  FActive.Clear;
end;

procedure TFormSurface.SetPlacing(const AValue: String);
begin
  Cancel;
  FPlacing:=AValue;
end;

procedure TFormSurface.Selected;
begin
  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

function TFormSurface.ControlOf(ANode: TFormNode): TGuiControl;
begin
  Result:=nil;
  if Assigned(ANode) then
    FLoader.Controls.TryGetValue(ANode.ID, Result);
end;

function TFormSurface.ContentOf(ANode: TFormNode): TGuiControl;
begin
  Result:=ControlOf(ANode);
  if Result IS TGuiExpander then
    Result:=TGuiExpander(Result).Content;
end;

function TFormSurface.RectOf(ANode: TFormNode): TGuiRect;
var
  Control: TGuiControl;
begin
  Result:=GuiRect(0, 0, 0, 0);
  Control:=ControlOf(ANode);
  if Assigned(Control) then
    Result:=Control.AbsoluteBounds;
end;

function TFormSurface.Shown(AControl: TGuiControl): Boolean;
begin
  while Assigned(AControl) AND (AControl <> FHolder) AND AControl.Visible do
    AControl:=AControl.Parent;
  Result:=AControl = FHolder;
end;

function TFormSurface.Placed(ANode: TFormNode): Boolean;
var
  Parent: TFormNode;
begin
  Result:=False;
  Parent:=ANode.Parent;
  if (ANode = Base) OR KindTray(ANode.Kind) OR NOT Assigned(Parent) OR NOT Assigned(ControlOf(ANode)) OR (KindOf(Parent.Kind).Role <> fkrContainer) then
    Exit;
  if Assigned(Parent.Parent) AND SameText(Parent.Parent.Kind, 'propertyinspector') then
    Exit;
  Result:=SameText(ANode.ValueDef('align', 'none'), 'none') AND NOT ANode.Has('splitHost');
end;

{ The topmost element below ANode that contains the point. }
function TFormSurface.Children(ANode: TFormNode; const P: TGuiPoint; AExclude: Boolean): TFormNode;
var
  I: Integer;
  Child: TFormNode;
  Control: TGuiControl;
begin
  Result:=nil;
  for I:=ANode.Count - 1 downto 0 do
  begin
    Child:=ANode.Children[I];
    if AExclude AND FDocument.IsSelected(Child) then
      Continue;
    Control:=ControlOf(Child);
    { Documents of a dock space have no control of their own but hold some. }
    if Assigned(Control) AND (NOT Shown(Control) OR NOT GuiRectContains(Control.AbsoluteBounds, P)) then
      Continue;
    Result:=Children(Child, P, AExclude);
    if NOT Assigned(Result) AND Assigned(Control) then
      Result:=Child;
    if Assigned(Result) then
      Exit;
  end;
end;

function TFormSurface.NodeAt(const P: TGuiPoint): TFormNode;
begin
  Result:=nil;
  if NOT Assigned(FPreview) OR NOT GuiRectContains(FPreview.AbsoluteBounds, P) then
    Exit;
  Result:=Children(Base, P, False);
  if NOT Assigned(Result) then
    Result:=Base;
end;

function TFormSurface.ContainerAccepts(ANode: TFormNode; const AKinds: TArray<String>): Boolean;
var
  Kind, GrandParent: String;
begin
  { Nodes, menus and the like take their items without a control of their own. }
  Result:=Assigned(ContentOf(ANode)) OR (KindOf(ANode.Kind).Role = fkrPart);
  GrandParent:='';
  if Assigned(ANode.Parent) then
    GrandParent:=ANode.Parent.Kind;
  for Kind IN AKinds do
    Result:=Result AND KindAccepts(ANode.Kind, GrandParent, Kind);
end;

function TFormSurface.ContainerAt(const P: TGuiPoint; const AKind: String; AExclude: Boolean): TFormNode;
var
  Kinds: TArray<String>;
begin
  Kinds:=[AKind];
  if AExclude then
    Kinds:=DraggedKinds;
  Result:=nil;
  if Assigned(FPreview) AND GuiRectContains(FPreview.AbsoluteBounds, P) then
  begin
    Result:=Children(Base, P, AExclude);
    if NOT Assigned(Result) then
      Result:=Base;
  end;
  while Assigned(Result) AND NOT ContainerAccepts(Result, Kinds) do
    if Result = Base then
      Result:=nil
    else
      Result:=Result.Parent;
end;

function TFormSurface.DraggedKinds: TArray<String>;
var
  Node: TFormNode;
begin
  Result:=nil;
  for Node IN FDocument.SelectedRoots do
    Result:=Result + [Node.Kind];
end;

function TFormSurface.HandleRect(const R: TGuiRect; AIndex: Integer): TGuiRect;
begin
  Result:=GuiRect(R.Left + R.Width * (HANDLE_X[AIndex] + 1) / 2 - HANDLE_SIZE / 2,
    R.Top + R.Height * (HANDLE_Y[AIndex] + 1) / 2 - HANDLE_SIZE / 2, HANDLE_SIZE, HANDLE_SIZE);
end;

function TFormSurface.HandleAllowed(ANode: TFormNode; AIndex: Integer): Boolean;
var
  Align: String;
begin
  Result:=False;
  if NOT Assigned(ControlOf(ANode)) OR MatchText(ANode.Kind, ['page', 'document']) OR (KindOf(ANode.Kind).Role = fkrPart) OR
    (ControlOf(ANode) IS TFormMenuView) then
    Exit;
  { The form grows to the right and down. }
  if ANode = Base then
    Exit((HANDLE_X[AIndex] >= 0) AND (HANDLE_Y[AIndex] >= 0));
  Align:=LowerCase(ANode.ValueDef('align', 'none'));
  { The upper of two tool windows at one side grows down, the lower one up. }
  if ANode.Has('splitHost') then
    Align:=ANode.ValueDef('splitEdge', 'bottom');
  if Align = 'top' then
    Result:=AIndex = 5
  else
  if Align = 'bottom' then
    Result:=AIndex = 1
  else
  if Align = 'left' then
    Result:=AIndex = 3
  else
  if Align = 'right' then
    Result:=AIndex = 7
  else
  if Align = 'none' then
    Result:=Placed(ANode) OR ((HANDLE_X[AIndex] >= 0) AND (HANDLE_Y[AIndex] >= 0));
end;

function TFormSurface.HandleAt(const P: TGuiPoint): Integer;
var
  I: Integer;
  Nodes: TFormNodes;
  R: TGuiRect;
begin
  Result:=-1;
  Nodes:=FDocument.Selected;
  if (Length(Nodes) <> 1) OR (FPlacing <> '') OR NOT Shown(ControlOf(Nodes[0])) then
    Exit;
  R:=RectOf(Nodes[0]);
  for I:=0 to 7 do
    if HandleAllowed(Nodes[0], I) AND GuiRectContains(GuiInflateRect(HandleRect(R, I), GuiBox(-2)), P) then
      Exit(I);
end;

function TFormSurface.Snap(AValue: Single; AStep: Integer): Single;
begin
  Result:=Round(AValue);
  if FOptions.Snap AND (AStep > 1) then
    Result:=Round(AValue / AStep) * AStep;
end;

function TFormSurface.BandRect: TGuiRect;
begin
  Result:=GuiRect(Min(FPress.X, FCurrent.X), Min(FPress.Y, FCurrent.Y), Abs(FCurrent.X - FPress.X), Abs(FCurrent.Y - FPress.Y));
end;

{ Clicking a tab of a page control changes the page that is being designed. }
function TFormSurface.SwitchPage(const P: TGuiPoint; ANode: TFormNode): Boolean;
var
  Pages: TGuiPageControl;
  R: TGuiRect;
begin
  Result:=False;
  if NOT (ControlOf(ANode) IS TGuiPageControl) then
    Exit;
  Pages:=TGuiPageControl(ControlOf(ANode));
  R:=Pages.AbsoluteBounds;
  if (Pages.PageCount = 0) OR (P.Y >= R.Top + Pages.TabHeight) then
    Exit;
  Pages.SelectedIndex:=EnsureRange(Trunc((P.X - R.Left) * Pages.PageCount / R.Width), 0, Pages.PageCount - 1);
  FPages.AddOrSetValue(ANode.ID, Pages.SelectedIndex);
  Result:=True;
end;

function TFormSurface.AddRect: TGuiRect;
var
  Nodes: TFormNodes;
  Owner: String;
  R: TGuiRect;
begin
  Result:=GuiRect(0, 0, 0, 0);
  Nodes:=FDocument.Selected;
  if (Length(Nodes) <> 1) OR (FMode <> smIdle) OR NOT Assigned(ControlOf(Nodes[0])) OR NOT Shown(ControlOf(Nodes[0])) then
    Exit;
  Owner:='';
  if Assigned(Nodes[0].Parent) then
    Owner:=Nodes[0].Parent.Kind;
  if Length(KindItems(Nodes[0].Kind, Owner)) = 0 then
    Exit;
  R:=RectOf(Nodes[0]);
  Result:=GuiRect(Min(R.Left + R.Width + 6, AbsoluteBounds.Left + Bounds.Width - 20), R.Top, 18, 18);
end;

procedure TFormSurface.SelectAt(const P: TGuiPoint);
var
  Node: TFormNode;
begin
  Node:=NodeAt(P);
  if NOT Assigned(Node) then
    Node:=Base;
  if NOT FDocument.IsSelected(Node) then
  begin
    FDocument.Select(Node);
    Selected;
  end;
end;

procedure TFormSurface.CaptureStart;
var
  Node: TFormNode;
begin
  FStart.Clear;
  for Node IN FDocument.SelectedRoots do
    if Assigned(ControlOf(Node)) then
      FStart.AddOrSetValue(Node.ID, ControlOf(Node).Bounds);
end;

{ The top left corner of the parent area, unaffected by the running drag. }
function TFormSurface.StartOrigin(ANode: TFormNode): TGuiPoint;
var
  Control: TGuiControl;
  R: TGuiRect;
begin
  Control:=ControlOf(ANode);
  R:=Control.AbsoluteBounds;
  Result:=GuiPoint(R.Left - Control.Bounds.Left, R.Top - Control.Bounds.Top);
end;

function TFormSurface.Targets(AParent: TFormNode): TAlignTargets;
var
  I: Integer;
  Guide: TGuideLine;
  Form: TGuiRect;
  Child: TFormNode;

  procedure Add(const R: TGuiRect);
  begin
    Result.FEdgesX:=Result.FEdgesX + [R.Left, R.Left + R.Width];
    Result.FCentersX:=Result.FCentersX + [R.Left + R.Width / 2];
    Result.FEdgesY:=Result.FEdgesY + [R.Top, R.Top + R.Height];
    Result.FCentersY:=Result.FCentersY + [R.Top + R.Height / 2];
  end;

begin
  Result:=Default(TAlignTargets);
  Form:=FPreview.AbsoluteBounds;
  if FOptions.Guides then
    for Guide IN Guides do
      if Guide.Vertical then
      begin
        Result.FEdgesX:=Result.FEdgesX + [Form.Left + Guide.Position];
        Result.FCentersX:=Result.FCentersX + [Form.Left + Guide.Position];
      end else
      begin
        Result.FEdgesY:=Result.FEdgesY + [Form.Top + Guide.Position];
        Result.FCentersY:=Result.FCentersY + [Form.Top + Guide.Position];
      end;
  if NOT FOptions.Align OR NOT Assigned(ContentOf(AParent)) then
    Exit;
  Add(ContentOf(AParent).AbsoluteBounds);
  for I:=0 to AParent.Count - 1 do
  begin
    Child:=AParent.Children[I];
    if NOT FDocument.IsSelected(Child) AND Assigned(ControlOf(Child)) AND Shown(ControlOf(Child)) then
      Add(RectOf(Child));
  end;
end;

{ Moves AValue to the nearest target if that is closer than ABest. }
procedure Attract(AValue: Single; const ATargets: TArray<Single>; var ABest, AShift, AGuide: Single);
var
  Target: Single;
begin
  for Target IN ATargets do
    if Abs(Target - AValue) < ABest then
    begin
      ABest:=Abs(Target - AValue);
      AShift:=Target - AValue;
      AGuide:=Target;
    end;
end;

{ Lines the moved elements up as one block. }
procedure TFormSurface.AlignMove(var ADelta: TGuiPoint);
var
  Node: TFormNode;
  Nodes: TFormNodes;
  Lines: TAlignTargets;
  Origin: TGuiPoint;
  R: TGuiRect;
  Left, Top, Right, Bottom, Best, ShiftX, ShiftY: Single;
begin
  FGuideX:=NO_GUIDE;
  FGuideY:=NO_GUIDE;
  Nodes:=FDocument.SelectedRoots;
  Left:=MaxInt;
  Top:=MaxInt;
  Right:=-MaxInt;
  Bottom:=-MaxInt;
  for Node IN Nodes do
  begin
    if NOT Placed(Node) OR (FTarget <> Node.Parent) then
      Exit;
    R:=FStart[Node.ID];
    Left:=Min(Left, R.Left);
    Top:=Min(Top, R.Top);
    Right:=Max(Right, R.Left + R.Width);
    Bottom:=Max(Bottom, R.Top + R.Height);
  end;
  Origin:=StartOrigin(Nodes[0]);
  Lines:=Targets(FTarget);
  Origin.X:=Origin.X + ADelta.X;
  Origin.Y:=Origin.Y + ADelta.Y;
  ShiftX:=0;
  ShiftY:=0;
  Best:=GUIDE_DISTANCE;
  Attract(Origin.X + Left, Lines.FEdgesX, Best, ShiftX, FGuideX);
  Attract(Origin.X + Right, Lines.FEdgesX, Best, ShiftX, FGuideX);
  Attract(Origin.X + (Left + Right) / 2, Lines.FCentersX, Best, ShiftX, FGuideX);
  Best:=GUIDE_DISTANCE;
  Attract(Origin.Y + Top, Lines.FEdgesY, Best, ShiftY, FGuideY);
  Attract(Origin.Y + Bottom, Lines.FEdgesY, Best, ShiftY, FGuideY);
  Attract(Origin.Y + (Top + Bottom) / 2, Lines.FCentersY, Best, ShiftY, FGuideY);
  ADelta:=GuiPoint(ADelta.X + ShiftX, ADelta.Y + ShiftY);
end;

function TFormSurface.DockTabs: TGuiDocumentTabs;
begin
  Result:=TGuiDocumentTabs(ControlOf(FDockSpace));
end;

function TFormSurface.PressDock(ANode: TFormNode): Boolean;
var
  Document: TFormNode;
begin
  Result:=False;
  if NOT (ControlOf(ANode) IS TGuiDocumentTabs) then
    Exit;
  FDockSpace:=ANode;
  FDivider:=DividerAt(DockTabs, FPress);
  if Assigned(FDivider) then
  begin
    FDocument.Select(ANode);
    FMode:=smDivider;
    Selected;
    Exit(True);
  end;
  Document:=DocumentNode(ANode, TabAt(DockTabs, FPress));
  if NOT Assigned(Document) then
    Exit;
  FDocument.Select(Document);
  RevealSelection;
  FPressed:=Document;
  FDockID:=Document['id'];
  FMode:=smPress;
  Selected;
  Result:=True;
end;

procedure TFormSurface.DragDivider;
var
  R: TGuiRect;
  Ratio: Single;
begin
  R:=DockTabs.AbsoluteBounds;
  if FDivider.Orientation = goHorizontal then
    Ratio:=(FCurrent.X - R.Left - FDivider.Bounds.Left - FDivider.Divider.Width / 2) / Max(1, FDivider.Bounds.Width - FDivider.Divider.Width)
  else
    Ratio:=(FCurrent.Y - R.Top - FDivider.Bounds.Top - FDivider.Divider.Height / 2) / Max(1, FDivider.Bounds.Height - FDivider.Divider.Height);
  DockTabs.Layout.ResizeSplit(FDivider, EnsureRange(Ratio, 0.05, 0.95));
  DockTabs.Arrange(DockTabs.Bounds);
end;

{ The preview already has the new layout. The file follows it. }
procedure TFormSurface.DropDock;
begin
  FDocument.BeginEdit;
  WriteLayout(FDockSpace, DockTabs, DockTabs.Layout);
  if NOT FDocument.EndEdit('Dock') then
    Rebuild;
end;

procedure TFormSurface.Undock;
var
  Node: TFormNode;
  Tool: TGuiToolWindow;
  R: TGuiRect;
  Origin, Grab: TGuiPoint;
  Size: TGuiSize;
begin
  Node:=FDocument.Selected[0];
  Tool:=TGuiToolWindow(ControlOf(Node));
  if Placed(Node) then
    Exit;
  R:=RectOf(Node);
  Origin:=StartOrigin(Node);
  Size:=GuiSize(Node.Number('width', Tool.FloatingSize.Width), Node.Number('height', Tool.FloatingSize.Height));
  Grab:=GuiPoint(Min(FPress.X - R.Left, Max(8, Size.Width - 32)), Min(FPress.Y - R.Top, 12));
  R:=GuiRect(FPress.X - Origin.X - Grab.X, FPress.Y - Origin.Y - Grab.Y, Size.Width, Size.Height);
  FStart.AddOrSetValue(Node.ID, R);
  Tool.FloatAt(GuiPoint(R.Left, R.Top));
  Tool.FloatingSize:=Size;
end;

procedure TFormSurface.DragTool(AModifiers: TGuiEventModifiers);
var
  Node: TFormNode;
  R: TGuiRect;
begin
  Node:=FDocument.Selected[0];
  { A little beyond the edge of the form still means that edge. }
  R:=FPreview.AbsoluteBounds;
  if GuiRectContains(GuiInflateRect(R, GuiBox(-SURFACE_MARGIN)), FCurrent) then
    FTarget:=ContainerAt(GuiPoint(EnsureRange(FCurrent.X, R.Left, R.Left + R.Width - 1), EnsureRange(FCurrent.Y, R.Top, R.Top + R.Height - 1)), '', True);
  { Tool windows lie beside each other, never inside. }
  while Assigned(FTarget) AND SameText(FTarget.Kind, 'toolwindow') do
    FTarget:=FTarget.Parent;
  FToolDrop:=Default(TToolDrop);
  if Assigned(FTarget) AND (KindOf(FTarget.Kind).Role = fkrContainer) AND NOT (gemAlt IN AModifiers) then
    FToolDrop:=FindToolDrop(Node, FTarget, FCurrent, ControlOf);
  if FToolDrop.Edge <> gaNone then
  begin
    FGuideX:=NO_GUIDE;
    FGuideY:=NO_GUIDE;
  end;
end;

procedure TFormSurface.DropTool;
var
  Node: TFormNode;
  Origin: TGuiPoint;
  Content: TGuiRect;
begin
  Node:=FDocument.Selected[0];
  if NOT Assigned(FTarget) then
  begin
    Cancel;
    Exit;
  end;
  Origin:=StartOrigin(Node);
  Content:=ContentOf(FTarget).AbsoluteBounds;
  FDocument.BeginEdit;
  if Assigned(FToolDrop.Host) then
  begin
    if FToolDrop.Host['name'] = '' then
      FToolDrop.Host['name']:=FDocument.UniqueName('ToolWindow');
    SplitTool(Node, FToolDrop.Host, FToolDrop.Edge);
  end else
  if FToolDrop.Edge <> gaNone then
  begin
    DockTool(Node, FTarget, FToolDrop.Edge);
    if FToolDrop.Edge IN [gaLeft, gaRight] then
      Node.SetNumber('width', FToolDrop.Bounds.Width)
    else
      Node.SetNumber('height', FToolDrop.Bounds.Height);
  end else
  begin
    if (Node.Parent <> FTarget) OR NOT Placed(Node) then
      DockTool(Node, FTarget, gaNone);
    Node.SetNumber('x', Max(0, Round(FMoved.Left + Origin.X - Content.Left)));
    Node.SetNumber('y', Max(0, Round(FMoved.Top + Origin.Y - Content.Top)));
  end;
  if NOT FDocument.EndEdit('Dock') then
    Rebuild;
end;

{ Shows where a dragged tab or tool window will land. }
procedure TFormSurface.PaintDock(ACanvas: TGuiCanvas; const AAccent, ATint: TGuiColor);
var
  R: TGuiRect;
  Target: TGuiDockPanel;
begin
  if (FMode = smTool) AND (FToolDrop.Edge <> gaNone) then
  begin
    ACanvas.FillRect(FToolDrop.Bounds, ATint);
    ACanvas.DrawBorder(FToolDrop.Bounds, 2, AAccent);
  end;
  if (FMode <> smDock) OR (FDockDrop.TargetID = '') then
    Exit;
  ACanvas.FillRect(FDockDrop.Bounds, ATint);
  ACanvas.DrawBorder(FDockDrop.Bounds, 2, AAccent);
  if FDockDrop.Index < 0 then
    Exit;
  Target:=DockTabs.Panels[FDockDrop.TargetID];
  R:=DockTabs.TabRect(Target.ID);
  if FDockDrop.Index > Target.Group.IndexOf(Target) then
    R.Left:=R.Left + R.Width;
  ACanvas.FillRect(GuiRect(R.Left - 1, R.Top, 3, R.Height), AAccent);
end;

procedure TFormSurface.DragMove(AModifiers: TGuiEventModifiers);
var
  Nodes: TFormNodes;
  Node: TFormNode;
  Delta: TGuiPoint;
  R: TGuiRect;
begin
  FTarget:=ContainerAt(FCurrent, '', True);
  Nodes:=FDocument.SelectedRoots;
  Delta:=GuiPoint(Round(FCurrent.X - FPress.X), Round(FCurrent.Y - FPress.Y));
  FGuideX:=NO_GUIDE;
  FGuideY:=NO_GUIDE;
  if NOT (gemAlt IN AModifiers) then
  begin
    if Assigned(FTarget) then
      AlignMove(Delta);
    R:=FStart[Nodes[0].ID];
    if FGuideX = NO_GUIDE then
      Delta.X:=Snap(R.Left + Delta.X, FOptions.Width) - R.Left;
    if FGuideY = NO_GUIDE then
      Delta.Y:=Snap(R.Top + Delta.Y, FOptions.Height) - R.Top;
  end;
  if FMode = smTool then
    DragTool(AModifiers);
  for Node IN Nodes do
  begin
    R:=FStart[Node.ID];
    R.Left:=R.Left + Delta.X;
    R.Top:=R.Top + Delta.Y;
    FMoved:=R;
    if Placed(Node) OR (FMode = smTool) then
      ControlOf(Node).Bounds:=R;
  end;
end;

procedure TFormSurface.DragSize(AModifiers: TGuiEventModifiers);
var
  Node: TFormNode;
  R: TGuiRect;
  Edge: Single;
  Origin: TGuiPoint;
  Lines: TAlignTargets;

  { Other controls and guide lines come before the grid. }
  function Fit(AValue, AOrigin: Single; const ATargets: TArray<Single>; AStep: Integer; var AGuide: Single): Single;
  var
    Best, Shift: Single;
  begin
    if gemAlt IN AModifiers then
      Exit(Round(AValue));
    Best:=GUIDE_DISTANCE;
    Shift:=0;
    Attract(AOrigin + AValue, ATargets, Best, Shift, AGuide);
    if AGuide <> NO_GUIDE then
      Result:=AValue + Shift
    else
      Result:=Snap(AValue, AStep);
  end;

begin
  Node:=FDocument.Selected[0];
  R:=FStart[Node.ID];
  FGuideX:=NO_GUIDE;
  FGuideY:=NO_GUIDE;
  if Node = Base then
  begin
    { The preview is inset by the surface margin, not by an x and y of its own. }
    Edge:=NO_GUIDE;
    R.Width:=Max(16, Fit(R.Width + (FCurrent.X - FPress.X) * HANDLE_X[FHandle], 0, nil, FOptions.Width, Edge));
    R.Height:=Max(16, Fit(R.Height + (FCurrent.Y - FPress.Y) * HANDLE_Y[FHandle], 0, nil, FOptions.Height, Edge));
    ControlOf(Node).Bounds:=R;
    Exit;
  end;
  Origin:=StartOrigin(Node);
  Lines:=Default(TAlignTargets);
  if Placed(Node) then
    Lines:=Targets(Node.Parent);
  if HANDLE_X[FHandle] > 0 then
    R.Width:=Max(1, Fit(R.Left + R.Width + FCurrent.X - FPress.X, Origin.X, Lines.FEdgesX, FOptions.Width, FGuideX) - R.Left)
  else
  if HANDLE_X[FHandle] < 0 then
  begin
    Edge:=Min(Fit(R.Left + FCurrent.X - FPress.X, Origin.X, Lines.FEdgesX, FOptions.Width, FGuideX), R.Left + R.Width - 1);
    R.Width:=R.Left + R.Width - Edge;
    R.Left:=Edge;
  end;
  if HANDLE_Y[FHandle] > 0 then
    R.Height:=Max(1, Fit(R.Top + R.Height + FCurrent.Y - FPress.Y, Origin.Y, Lines.FEdgesY, FOptions.Height, FGuideY) - R.Top)
  else
  if HANDLE_Y[FHandle] < 0 then
  begin
    Edge:=Min(Fit(R.Top + FCurrent.Y - FPress.Y, Origin.Y, Lines.FEdgesY, FOptions.Height, FGuideY), R.Top + R.Height - 1);
    R.Height:=R.Top + R.Height - Edge;
    R.Top:=Edge;
  end;
  ControlOf(Node).Bounds:=R;
  { A floating tool window has a size of its own that it returns to. }
  if (ControlOf(Node) IS TGuiToolWindow) AND (ControlOf(Node).Align = gaNone) then
    TGuiToolWindow(ControlOf(Node)).FloatingSize:=GuiSize(R.Width, R.Height);
end;

procedure TFormSurface.DropSize;
var
  Node: TFormNode;
  R, Old: TGuiRect;
begin
  Node:=FDocument.Selected[0];
  R:=ControlOf(Node).Bounds;
  Old:=FStart[Node.ID];
  FDocument.BeginEdit;
  if R.Width <> Old.Width then
    Node.SetNumber('width', R.Width);
  if R.Height <> Old.Height then
    Node.SetNumber('height', R.Height);
  if Placed(Node) then
  begin
    if R.Left <> Old.Left then
      Node.SetNumber('x', R.Left);
    if R.Top <> Old.Top then
      Node.SetNumber('y', R.Top);
  end;
  if NOT FDocument.EndEdit('Resize') then
    Rebuild;
end;

{ The position among the children of a container that arranges them itself. }
{ A title bar keeps its controls on the left or on the right. }
function TitleSide(const ABar: TGuiRect; const P: TGuiPoint): String;
begin
  Result:='left';
  if P.X > ABar.Left + ABar.Width / 2 then
    Result:='right';
end;

{ Aligns a node that was dropped on a title bar, and frees one that left it. }
procedure TFormSurface.Dock(ANode: TFormNode; const P: TGuiPoint);
begin
  if SameText(ANode.Parent.Kind, 'titlebar') then
  begin
    ANode['align']:=TitleSide(RectOf(ANode.Parent), P);
    if NOT MatchText(ANode.Kind, ['menubar', 'icontoolbar']) then
      Exit;
    { These know the width of their content. }
    ANode['autoSize']:='true';
    ANode.Delete('width');
    ANode['height']:='30';
  end else
  if MatchText(ANode['align'], ['left', 'right']) then
  begin
    ANode.Delete('align');
    ANode.Delete('autoSize');
    if MatchText(ANode.Kind, ['menubar', 'icontoolbar']) then
      ANode['align']:='top';
  end;
end;

{ Moves the content of a form below its new title bar. }
procedure TFormSurface.MakeRoom(ANode: TFormNode);
var
  Child: TFormNode;
  Height: Single;
  I: Integer;
begin
  Height:=ANode.Number('height', 46);
  ANode.Delete('x');
  ANode.Delete('y');
  ANode.Delete('width');
  ANode['align']:='top';
  if ANode.Parent <> FDocument.Root then
    Exit;
  for I:=0 to ANode.Parent.Count - 1 do
  begin
    Child:=ANode.Parent.Children[I];
    if (Child <> ANode) AND SameText(Child.ValueDef('align', 'none'), 'none') AND Assigned(ControlOf(Child)) then
      Child.SetNumber('y', Child.Number('y', 0) + Height);
  end;
  FDocument.Root.SetNumber('height', FDocument.Root.Number('height', ControlOf(FDocument.Root).Bounds.Height) + Height);
end;

function TFormSurface.FlowIndex(AParent: TFormNode; const P: TGuiPoint): Integer;
var
  I: Integer;
  R: TGuiRect;
  Horizontal: Boolean;
begin
  Result:=AParent.Count;
  if KindOf(AParent.Kind).Role <> fkrFlow then
    Exit;
  Horizontal:=SameText(AParent.Kind, 'titlebar') OR (ContentOf(AParent) IS TGuiStackPanel) AND (TGuiStackPanel(ContentOf(AParent)).Orientation = goHorizontal);
  for I:=0 to AParent.Count - 1 do
  begin
    if NOT Assigned(ControlOf(AParent.Children[I])) then
      Continue;
    if SameText(AParent.Kind, 'titlebar') AND NOT SameText(AParent.Children[I]['align'], TitleSide(RectOf(AParent), P)) then
      Continue;
    R:=RectOf(AParent.Children[I]);
    if (Horizontal AND (P.X < R.Left + R.Width / 2)) OR (NOT Horizontal AND (P.Y < R.Top + R.Height / 2)) then
      Exit(I);
  end;
end;

procedure TFormSurface.Drop;
var
  Nodes: TFormNodes;
  Rects: TArray<TGuiRect>;
  Origin: TGuiRect;
  Node, Target, Previous: TFormNode;
  I, Index: Integer;
  Flow: Boolean;
begin
  Nodes:=FDocument.SelectedRoots;
  Target:=FTarget;
  if NOT Assigned(Target) then
  begin
    { Released outside the form. }
    Cancel;
    Exit;
  end;
  Rects:=nil;
  for Node IN Nodes do
    Rects:=Rects + [RectOf(Node)];
  Origin:=ContentOf(Target).AbsoluteBounds;
  Flow:=KindOf(Target.Kind).Role = fkrFlow;
  FDocument.BeginEdit;
  for I:=0 to High(Nodes) do
  begin
    Node:=Nodes[I];
    if Flow then
    begin
      Index:=FlowIndex(Target, FCurrent);
      if (Node.Parent = Target) AND (Node.Index < Index) then
        Dec(Index);
      Previous:=Node.Parent;
      Target.Insert(Index, Node);
      Node.Delete('x');
      Node.Delete('y');
      if SameText(Target.Kind, 'titlebar') OR SameText(Previous.Kind, 'titlebar') then
        Dock(Node, FCurrent);
    end else
    if (Node.Parent <> Target) OR Placed(Node) then
    begin
      if Node.Parent <> Target then
      begin
        { A control pulled out of a flow container starts where it was dropped. }
        if NOT Placed(Node) then
        begin
          Rects[I].Left:=Rects[I].Left + FCurrent.X - FPress.X;
          Rects[I].Top:=Rects[I].Top + FCurrent.Y - FPress.Y;
        end;
        Previous:=Node.Parent;
        Target.Add(Node);
        if SameText(Previous.Kind, 'titlebar') then
          Dock(Node, FCurrent);
      end;
      Node.SetNumber('x', Round(Rects[I].Left - Origin.Left));
      Node.SetNumber('y', Round(Rects[I].Top - Origin.Top));
    end;
  end;
  if NOT FDocument.EndEdit('Move') then
    Rebuild;
end;

procedure TFormSurface.Cancel;
var
  Pair: TPair<Integer, TGuiRect>;
  Control: TGuiControl;
begin
  if FMode IN [smMove, smSize] then
    for Pair IN FStart do
      if FLoader.Controls.TryGetValue(Pair.Key, Control) then
        Control.Bounds:=Pair.Value;
  if FMode IN [smTool, smDivider] then
    Rebuild;
  FMode:=smIdle;
  FTarget:=nil;
  FGuideX:=NO_GUIDE;
  FGuideY:=NO_GUIDE;
end;

procedure TFormSurface.SelectBand;
var
  Nodes: TFormNodes;
  Band: TGuiRect;

  procedure Visit(ANode: TFormNode);
  var
    I: Integer;
    R: TGuiRect;
    Child: TFormNode;
  begin
    for I:=0 to ANode.Count - 1 do
    begin
      Child:=ANode.Children[I];
      if NOT Assigned(ControlOf(Child)) OR NOT Shown(ControlOf(Child)) then
        Continue;
      R:=RectOf(Child);
      if (R.Left < Band.Left + Band.Width) AND (Band.Left < R.Left + R.Width) AND
        (R.Top < Band.Top + Band.Height) AND (Band.Top < R.Top + R.Height) then
        Nodes:=Nodes + [Child];
    end;
  end;

begin
  Band:=BandRect;
  Nodes:=nil;
  Visit(FPressed);
  if Length(Nodes) = 0 then
    FDocument.Select(Base)
  else
    FDocument.SelectMany(Nodes);
  Selected;
end;

procedure TFormSurface.Nudge(AX, AY: Single);
var
  Node: TFormNode;
begin
  FDocument.BeginEdit;
  for Node IN FDocument.SelectedRoots do
    if Placed(Node) then
    begin
      Node.SetNumber('x', ControlOf(Node).Bounds.Left + AX);
      Node.SetNumber('y', ControlOf(Node).Bounds.Top + AY);
    end;
  FDocument.EndEdit('Nudge', True);
end;

function Siblings(ANode: TFormNode): TFormNodes;
var
  I: Integer;
begin
  Result:=nil;
  for I:=0 to ANode.Parent.Count - 1 do
    Result:=Result + [ANode.Parent.Children[I]];
end;

{ Values and first items that make a new element visible at once. }
procedure TFormSurface.Prepare(ANode: TFormNode);
const
  STARTERS: array[0..13] of String = ('pagecontrol=page', 'treeview=node', 'listview=column,column', 'datagrid=column,column',
    'header=column,column', 'menubar=menu', 'menu=menuitem', 'popupmenu=menuitem', 'icontoolbar=tool', 'graphnode=input,output',
    'ribbon=tab', 'tab=group', 'documenttabs=document', 'dockspace=document');
var
  Info: TFormKind;
  Entry, Pair, Kind: String;
  Child: TFormNode;
  P: Integer;
begin
  Info:=KindOf(ANode.Kind);
  for Pair IN Info.Initial do
  begin
    P:=Pair.IndexOf('=');
    ANode[Pair.Substring(0, P)]:=Pair.Substring(P + 1);
  end;
  Kind:=LowerCase(ANode.Kind);
  if (Info.Role <> fkrPart) OR (Kind = 'tool') then
    ANode['name']:=FDocument.UniqueName(StringReplace(StringReplace(Info.Title, ' ', '', [rfReplaceAll]), '-', '', [rfReplaceAll]));
  { Page 1, Page 2 and so on tell the items apart. }
  if (ANode['caption'] = Info.Title) AND ((Info.Role = fkrPart) OR MatchStr(Kind, ['page', 'document', 'group'])) then
  begin
    P:=0;
    for Child IN Siblings(ANode) do
      if SameText(Child.Kind, Kind) then
        Inc(P);
    ANode['caption']:=Info.Title + ' ' + IntToStr(P);
  end;
  if Kind = 'document' then
  begin
    ANode['id']:=ANode['name'];
    { It joins the tabs of the selected document, or splits its place. }
    Child:=FDocument.Selected[0];
    if SameText(ANode.Parent.Kind, 'dockspace') AND SameText(Child.Kind, 'document') AND (Child.Parent = ANode.Parent) then
    begin
      ANode['target']:=Child['id'];
      if FSplitSide <> '' then
        ANode['position']:=FSplitSide;
    end;
  end;
  if (Kind = 'graphnode') OR (Kind = 'command') then
    ANode['id']:=FDocument.UniqueName(StringReplace(Info.Title, ' ', '', [rfReplaceAll]));
  { Ribbon buttons run an action. The name of the button makes a first ID. }
  if (Kind = 'button') AND SameText(ANode.Parent.Kind, 'group') then
    ANode['action']:=ANode['name'];
  if Kind = 'link' then
    ConnectNewest(ANode);
  for Entry IN STARTERS do
    if Entry.StartsWith(Kind + '=') then
      for Pair IN Entry.Substring(Length(Kind) + 1).Split([',']) do
      begin
        Child:=TFormNode.Create(Pair);
        ANode.Add(Child);
        Prepare(Child);
      end;
end;

{ A new link joins the two graph nodes that were added last. }
procedure TFormSurface.ConnectNewest(ALink: TFormNode);
var
  I: Integer;
  Node: TFormNode;
begin
  for I:=ALink.Parent.Count - 1 downto 0 do
  begin
    Node:=ALink.Parent.Children[I];
    if NOT SameText(Node.Kind, 'graphnode') then
      Continue;
    if NOT ALink.Has('to') then
      ALink['to']:=Node['id']
    else
    begin
      ALink['from']:=Node['id'];
      Exit;
    end;
  end;
end;

function TFormSurface.Place(const AKind: String; const R: TGuiRect; ASized: Boolean; AParent: TFormNode): Boolean;
var
  Info: TFormKind;
  Node: TFormNode;
  Origin: TGuiRect;
  Pointed: Boolean;
begin
  Result:=False;
  Info:=KindOf(AKind);
  if KindTray(AKind) then
    AParent:=FDocument.Root;
  Pointed:=NOT Assigned(AParent);
  if Pointed then
    AParent:=ContainerAt(GuiPoint(R.Left, R.Top), AKind, False);
  if NOT Assigned(AParent) OR NOT ContainerAccepts(AParent, [AKind]) then
    Exit;
  Origin:=R;
  if Assigned(ContentOf(AParent)) then
    Origin:=ContentOf(AParent).AbsoluteBounds;
  FDocument.BeginEdit;
  Node:=TFormNode.Create(AKind);
  if (Info.Role <> fkrPart) AND (KindOf(AParent.Kind).Role = fkrContainer) AND NOT KindTray(AKind) then
  begin
    Node.SetNumber('x', Max(0, Snap(R.Left - Origin.Left, FOptions.Width)));
    Node.SetNumber('y', Max(0, Snap(R.Top - Origin.Top, FOptions.Height)));
  end;
  if (Info.Width > 0) AND (AKind <> 'page') AND (Info.Role <> fkrPart) then
  begin
    Node.SetNumber('width', Info.Width);
    Node.SetNumber('height', Info.Height);
    if ASized AND NOT KindTray(AKind) then
    begin
      Node.SetNumber('width', Max(4, Snap(R.Width, FOptions.Width)));
      Node.SetNumber('height', Max(4, Snap(R.Height, FOptions.Height)));
    end;
  end;
  if Pointed then
    AParent.Insert(FlowIndex(AParent, GuiPoint(R.Left, R.Top)), Node)
  else
    AParent.Add(Node);
  Prepare(Node);
  { A drawn rectangle says more than the usual docking of bars. }
  if ASized then
    Node.Delete('align');
  if SameText(AParent.Kind, 'titlebar') then
  begin
    { Added without pointing, a control joins the left side. A search field ends the right. }
    Dock(Node, GuiPoint(R.Left, R.Top));
    if NOT Pointed then
    begin
      Node['align']:='left';
      if AKind = 'searchedit' then
        Node['align']:='right';
    end;
    if (AKind = 'image') AND NOT ASized then
    begin
      Node['width']:='24';
      Node['height']:='24';
    end;
    if (AKind = 'searchedit') AND NOT ASized then
      Node['width']:='180';
    if NOT MatchText(AKind, ['menubar', 'icontoolbar']) then
      Node.SetNumber('height', Min(30, Node.Number('height', 30)));
  end;
  if AKind = 'titlebar' then
  begin
    { The first child docks at the very top. }
    AParent.Insert(0, Node);
    MakeRoom(Node);
  end;
  FDocument.Select(Node);
  Result:=FDocument.EndEdit('Add ' + Info.Title);
  Selected;
end;

function TFormSurface.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;
  if Visible AND Enabled AND GuiRectContains(AbsoluteBounds, APoint) then
    Result:=Self;
end;

function TFormSurface.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;
end;

function TFormSurface.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
begin
  Result:=False;
end;

function TFormSurface.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
const
  CURSORS: array[0..7] of TGuiMouseCursor = (gmcSizeNWSE, gmcSizeNS, gmcSizeNESW, gmcSizeWE, gmcSizeNWSE, gmcSizeNS,
    gmcSizeNESW, gmcSizeWE);
var
  I: Integer;
  Divider: TGuiDockNode;
begin
  Result:=gmcArrow;
  I:=HandleAt(APoint);
  if FMode = smSize then
    I:=FHandle;
  if I >= 0 then
    Result:=CURSORS[I]
  else
  if FMode IN [smMove, smDock, smTool] then
    Result:=gmcMove
  else
  if FMode = smGuide then
  begin
    Result:=gmcSizeNS;
    if FGuide.Vertical then
      Result:=gmcSizeWE;
  end else
  if (FMode = smIdle) AND (GuideAt(APoint) >= 0) then
  begin
    Result:=gmcSizeNS;
    if Guides[GuideAt(APoint)].Vertical then
      Result:=gmcSizeWE;
  end
  else
  if GuiRectContains(AddRect, APoint) then
    Result:=gmcHand
  else
  if FMode IN [smIdle, smDivider] then
  begin
    Divider:=FDivider;
    if (FMode = smIdle) AND (ControlOf(NodeAt(APoint)) IS TGuiDocumentTabs) then
      Divider:=DividerAt(TGuiDocumentTabs(ControlOf(NodeAt(APoint))), APoint)
    else
    if FMode = smIdle then
      Divider:=nil;
    if Assigned(Divider) then
    begin
      Result:=gmcSizeNS;
      if Divider.Orientation = goHorizontal then
        Result:=gmcSizeWE;
    end;
  end;
end;

procedure TFormSurface.HandleEvent(var AEvent: TGuiEvent);
var
  Node: TFormNode;
  StepX, StepY: Single;
  Toggle: Boolean;
begin
  inherited HandleEvent(AEvent);
  case AEvent.Kind of
    gekCancel: Cancel;

    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then
        Exit;
      AEvent.Handled:=True;
      FPress:=AEvent.Position;
      FCurrent:=AEvent.Position;
      FCollapse:=False;
      FDockID:='';
      if FPlacing <> '' then
      begin
        FMode:=smPlace;
        Exit;
      end;
      if GuiRectContains(AddRect, FPress) then
      begin
        if Assigned(FOnAdd) then
          FOnAdd(Self);
        Exit;
      end;
      FHandle:=HandleAt(FPress);
      if FHandle >= 0 then
      begin
        CaptureStart;
        FMode:=smSize;
        Exit;
      end;
      if StartGuide(FPress) then
        Exit;
      Node:=NodeAt(FPress);
      if (AEvent.Clicks = 2) AND Assigned(Node) AND FDocument.IsSelected(Node) AND Assigned(FOnOpen) then
      begin
        FOnOpen(Self);
        Exit;
      end;
      Toggle:=AEvent.Modifiers * [gemShift, gemCtrl] <> [];
      if NOT Toggle AND Assigned(Node) AND PressDock(Node) then
        Exit;
      FPressed:=Node;
      if NOT Assigned(Node) then
        FPressed:=Base;
      FMode:=smPress;
      if NOT Assigned(Node) then
        FDocument.Select(Base)
      else
      if Toggle AND (Node <> Base) then
        FDocument.Select(Node, True)
      else
      if FDocument.IsSelected(Node) then
        { Keep a multiple selection for dragging. A plain click reduces it. }
        FCollapse:=True
      else
        FDocument.Select(Node);
      SwitchPage(FPress, FPressed);
      Selected;
    end;

    gekMouseMove:
    begin
      if FMode = smIdle then
        Exit;
      AEvent.Handled:=True;
      FCurrent:=AEvent.Position;
      if (FMode = smPress) AND (Max(Abs(FCurrent.X - FPress.X), Abs(FCurrent.Y - FPress.Y)) >= DRAG_THRESHOLD) then
      begin
        if FDockID <> '' then
          FMode:=smDock
        else
        { Dragging the form itself, or any container with Ctrl, draws a selection. }
        if (FPressed = Base) OR ((gemCtrl IN AEvent.Modifiers) AND (KindOf(FPressed.Kind).Role = fkrContainer)) then
          FMode:=smBand
        else
        if FDocument.IsSelected(FPressed) AND NOT MatchText(FPressed.Kind, ['page', 'document']) AND (KindOf(FPressed.Kind).Role <> fkrPart) then
        begin
          CaptureStart;
          FMode:=smMove;
          if (Length(FDocument.Selected) = 1) AND (ControlOf(FPressed) IS TGuiToolWindow) then
          begin
            Undock;
            FMode:=smTool;
          end;
        end;
      end;
      if FMode IN [smMove, smTool] then
        DragMove(AEvent.Modifiers)
      else
      if FMode = smDock then
        FDockDrop:=DockTabs.FindDrop(FDockID, FCurrent)
      else
      if FMode = smDivider then
        DragDivider
      else
      if FMode = smSize then
        DragSize(AEvent.Modifiers)
      else
      if FMode = smGuide then
        DragGuide(AEvent.Modifiers);
    end;

    gekMouseUp:
    begin
      if (FMode = smIdle) OR (AEvent.Button <> gmbLeft) then
        Exit;
      AEvent.Handled:=True;
      FCurrent:=AEvent.Position;
      case FMode of
        smPress:
          if FCollapse then
          begin
            FDocument.Select(FPressed);
            Selected;
          end;
        smMove: Drop;
        smTool: DropTool;
        smDivider: DropDock;
        smDock:
          if FDockDrop.TargetID <> '' then
          begin
            DockTabs.ApplyDrop(FDockID, FDockDrop);
            DropDock;
          end;
        smSize: DropSize;
        smBand: SelectBand;
        smGuide:
        begin
          DragGuide(AEvent.Modifiers);
          DropGuide;
        end;
        smPlace:
        begin
          FMode:=smIdle;
          Place(FPlacing, BandRect, (BandRect.Width >= 8) AND (BandRect.Height >= 8));
          FPlacing:='';
          if Assigned(FOnPlaced) then
            FOnPlaced(Self);
        end;
      end;
      FMode:=smIdle;
      FTarget:=nil;
      FGuideX:=NO_GUIDE;
      FGuideY:=NO_GUIDE;
    end;

    gekKeyDown:
    begin
      StepX:=1;
      StepY:=1;
      if gemShift IN AEvent.Modifiers then
      begin
        StepX:=FOptions.Width;
        StepY:=FOptions.Height;
      end;
      if AEvent.Modifiers * [gemCtrl, gemAlt] <> [] then
        Exit;
      AEvent.Handled:=True;
      case AEvent.KeyCode of
        $4000004F: Nudge(StepX, 0);
        $40000050: Nudge(-StepX, 0);
        $40000051: Nudge(0, StepY);
        $40000052: Nudge(0, -StepY);
        27:
        begin
          if (FMode <> smIdle) OR (FPlacing <> '') then
          begin
            SetPlacing('');
            if Assigned(FOnPlaced) then
              FOnPlaced(Self);
          end else
          if Scoped AND FDocument.IsSelected(Base) then
          begin
            Close;
            Selected;
          end else
          begin
            FDocument.Select(FDocument.Selected[0].Parent);
            Selected;
          end;
        end;
        else AEvent.Handled:=False;
      end;
    end;
  end;
end;

procedure TFormSurface.PaintSelf(ACanvas: TGuiCanvas);
begin
end;

procedure TFormSurface.Paint(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Accent, Tint: TGuiColor;
  Nodes: TFormNodes;
  Node: TFormNode;
  I: Integer;

  procedure MarkHidden(ANode: TFormNode);
  var
    I: Integer;
    Area: TGuiRect;
  begin
    if (ANode <> Base) AND SameText(ANode['visible'], 'false') AND Assigned(ControlOf(ANode)) AND Shown(ControlOf(ANode)) then
    begin
      Area:=RectOf(ANode);
      ACanvas.FillRect(Area, GuiColor(FTheme.WindowBackground.R, FTheme.WindowBackground.G, FTheme.WindowBackground.B, 170));
      ACanvas.DrawBorder(Area, 1, FTheme.MutedText);
    end;
    for I:=0 to ANode.Count - 1 do
      MarkHidden(ANode.Children[I]);
  end;

begin
  inherited Paint(ACanvas);
  if NOT Visible OR NOT Assigned(FPreview) then
    Exit;
  Accent:=GuiColor(0, 132, 255);
  Tint:=GuiColor(0, 132, 255, 40);
  R:=FPreview.AbsoluteBounds;
  ACanvas.DrawBorder(GuiInflateRect(R, GuiBox(-1)), 1, FTheme.MutedText);
  MarkHidden(Base);

  if (FMode IN [smMove, smTool]) AND Assigned(FTarget) then
  begin
    R:=ContentOf(FTarget).AbsoluteBounds;
    if FTarget <> Base then
      ACanvas.FillRect(R, Tint);
    ACanvas.DrawBorder(R, 2, Accent);
  end;
  PaintDock(ACanvas, Accent, Tint);
  if FMode IN [smMove, smTool, smSize] then
  begin
    R:=FPreview.AbsoluteBounds;
    if FGuideX <> NO_GUIDE then
      ACanvas.FillRect(GuiRect(FGuideX, R.Top, 1, R.Height), GuiColor(255, 90, 140));
    if FGuideY <> NO_GUIDE then
      ACanvas.FillRect(GuiRect(R.Left, FGuideY, R.Width, 1), GuiColor(255, 90, 140));
  end;

  Nodes:=FDocument.Selected;
  for Node IN Nodes do
  begin
    if NOT Assigned(ControlOf(Node)) OR NOT Shown(ControlOf(Node)) then
      Continue;
    R:=RectOf(Node);
    ACanvas.DrawBorder(R, 1, Accent);
    if (Length(Nodes) = 1) AND NOT (FMode IN [smMove, smTool, smDock]) then
      for I:=0 to 7 do
        if HandleAllowed(Node, I) then
        begin
          ACanvas.FillRect(HandleRect(R, I), GuiColor(255, 255, 255));
          ACanvas.DrawBorder(HandleRect(R, I), 1, Accent);
        end;
  end;
  R:=AddRect;
  if R.Width > 0 then
  begin
    ACanvas.FillRoundedRect(R, 3, Accent);
    ACanvas.FillRect(GuiRect(R.Left + 4, R.Top + 8, 10, 2), GuiColor(255, 255, 255));
    ACanvas.FillRect(GuiRect(R.Left + 8, R.Top + 4, 2, 10), GuiColor(255, 255, 255));
  end;
  if FMode IN [smBand, smPlace] then
  begin
    ACanvas.FillRect(BandRect, Tint);
    ACanvas.DrawBorder(BandRect, 1, Accent);
  end;
  FRuler.Bounds:=GuiRect(0, 0, Bounds.Width, Bounds.Height);
  TFormRuler(FRuler).Draw(ACanvas);
end;

procedure TFormSurface.PaintOverlay(ACanvas: TGuiCanvas);
begin
end;

end.
