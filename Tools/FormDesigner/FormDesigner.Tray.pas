unit FormDesigner.Tray;

{ The strip below the form with dialogs, popup menus and other elements that have
  no place on the form itself. }

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, FormDesigner.Document, FormDesigner.Catalog;

type
  TTrayPick = procedure(ANode: TFormNode; AToggle: Boolean) of object;

  TFormTray = class(TGuiControl)
  private
    FDocument: TFormDocument;
    FIDs: TArray<Integer>;
    FOnPick: TTrayPick;
    FOnOpen: TGuiNotifyEvent;
    function TileRect(AIndex: Integer): TGuiRect;
    function PerRow: Integer;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create(ADocument: TFormDocument); reintroduce;
    { Collects the elements of the document again. }
    procedure Refresh;
    function NodeAt(const P: TGuiPoint): TFormNode;
    { The middle of the tile of an element. }
    function PointOf(ANode: TFormNode): TGuiPoint;
    function Count: Integer;
    function WantedHeight: Single;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property OnPick: TTrayPick read FOnPick write FOnPick;
    { A double click on the selected element. }
    property OnOpen: TGuiNotifyEvent read FOnOpen write FOnOpen;
  end;

implementation

uses
  FormDesigner.Icons;

const
  TILE_WIDTH = 104;
  TILE_HEIGHT = 50;

constructor TFormTray.Create(ADocument: TFormDocument);
begin
  inherited Create;
  FDocument:=ADocument;
  CanFocus:=True;
  TabStop:=True;
  FontName:='small';
end;

procedure TFormTray.Refresh;

  procedure Visit(ANode: TFormNode);
  var
    I: Integer;
  begin
    if KindTray(ANode.Kind) then
      FIDs:=FIDs + [ANode.ID];
    for I:=0 to ANode.Count - 1 do
      Visit(ANode.Children[I]);
  end;

begin
  FIDs:=nil;
  Visit(FDocument.Root);
end;

function TFormTray.Count: Integer;
begin
  Result:=Length(FIDs);
end;

function TFormTray.PerRow: Integer;
begin
  Result:=Max(1, Trunc((Bounds.Width - 12) / TILE_WIDTH));
end;

function TFormTray.WantedHeight: Single;
begin
  { Three rows at most leave room for the form. }
  Result:=12 + TILE_HEIGHT * Min(3, (Count + PerRow - 1) DIV PerRow);
end;

function TFormTray.TileRect(AIndex: Integer): TGuiRect;
begin
  Result:=GuiRect(AbsoluteBounds.Left + 6 + (AIndex MOD PerRow) * TILE_WIDTH, AbsoluteBounds.Top + 6 + (AIndex DIV PerRow) * TILE_HEIGHT,
    TILE_WIDTH - 4, TILE_HEIGHT - 2);
end;

function TFormTray.NodeAt(const P: TGuiPoint): TFormNode;
var
  I: Integer;
begin
  Result:=nil;
  for I:=0 to High(FIDs) do
    if GuiRectContains(TileRect(I), P) then
      Exit(FDocument.Find(FIDs[I]));
end;

function TFormTray.PointOf(ANode: TFormNode): TGuiPoint;
var
  I: Integer;
  R: TGuiRect;
begin
  Result:=GuiPoint(0, 0);
  for I:=0 to High(FIDs) do
    if FIDs[I] = ANode.ID then
    begin
      R:=TileRect(I);
      Exit(GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2));
    end;
end;

procedure TFormTray.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  R: TGuiRect;
  Node: TFormNode;
  Name: String;
  Accent, Ink: TGuiColor;
begin
  inherited;
  Accent:=GuiColor(0, 132, 255);
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    ACanvas.FillRect(GuiRect(AbsoluteBounds.Left, AbsoluteBounds.Top, Bounds.Width, 1), Style.BorderColor);
    for I:=0 to High(FIDs) do
    begin
      Node:=FDocument.Find(FIDs[I]);
      if NOT Assigned(Node) then
        Continue;
      R:=TileRect(I);
      Ink:=Style.TextColor;
      if FDocument.IsSelected(Node) then
      begin
        ACanvas.FillRoundedRect(R, 4, GuiColor(Accent.R, Accent.G, Accent.B, 60));
        ACanvas.DrawRoundedBorder(R, 4, 1, Accent);
      end;
      DrawKindIcon(ACanvas, GuiRect(Round(R.Left + R.Width / 2 - 10), Round(R.Top + 5), 20, 20), Node.Kind, Ink, GuiColor(64, 156, 255));
      Name:=Node.ValueDef('name', KindOf(Node.Kind).Title);
      R:=GuiRect(R.Left + 4, R.Top + 27, R.Width - 8, 18);
      DrawControlText(ACanvas, ACanvas.FitCaption(Name, R.Width), R, Ink, ghtaCenter);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TFormTray.HandleEvent(var AEvent: TGuiEvent);
var
  Node: TFormNode;
begin
  inherited;
  if (AEvent.Kind <> gekMouseDown) OR (AEvent.Button <> gmbLeft) then
    Exit;
  AEvent.Handled:=True;
  Node:=NodeAt(AEvent.Position);
  if NOT Assigned(Node) then
    Exit;
  if (AEvent.Clicks = 2) AND FDocument.IsSelected(Node) then
  begin
    if Assigned(FOnOpen) then
      FOnOpen(Self);
  end else
  if Assigned(FOnPick) then
    FOnPick(Node, AEvent.Modifiers * [gemShift, gemCtrl] <> []);
end;

end.
