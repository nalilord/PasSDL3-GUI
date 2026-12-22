unit FormDesigner.MenuView;

{ Shows the items of a popup menu as a list so that they can be selected and edited. }

interface

uses
  SysUtils, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Containers,
  FormDesigner.Document;

type
  { Covers its item and, further in, the items below that. }
  TFormMenuRow = class(TGuiControl)
  private
    FCaption, FShortcut: String;
    FSeparator, FChecked, FDim: Boolean;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TFormMenuView = class(TGuiPanel)
  public
    { Adds a row for every item and lists it in AControls under the ID of the item. }
    procedure Build(ANode: TFormNode; AControls: TDictionary<Integer, TGuiControl>);
  end;

implementation

const
  ROW_HEIGHT = 28;
  VIEW_WIDTH = 280;
  INDENT = 20;

procedure TFormMenuRow.PaintSelf(ACanvas: TGuiCanvas);
var
  R, Mark: TGuiRect;
  Ink: TGuiColor;
begin
  R:=AbsoluteBounds;
  R.Height:=ROW_HEIGHT;
  if FSeparator then
  begin
    ACanvas.FillRect(GuiRect(R.Left + 8, R.Top + ROW_HEIGHT / 2, R.Width - 16, 1), Style.BorderColor);
    Exit;
  end;
  Ink:=Style.TextColor;
  if FDim then
    Ink:=Style.DisabledTextColor;
  if FChecked then
  begin
    Mark:=GuiRect(R.Left + 8, R.Top + 9, 10, 10);
    ACanvas.DrawLine(GuiPoint(Mark.Left, Mark.Top + 5), GuiPoint(Mark.Left + 4, Mark.Top + 9), 1.5, Ink);
    ACanvas.DrawLine(GuiPoint(Mark.Left + 4, Mark.Top + 9), GuiPoint(Mark.Left + 10, Mark.Top + 1), 1.5, Ink);
  end;
  DrawControlText(ACanvas, FCaption, GuiInflateRect(R, GuiBoxLTRB(26, 0, 90, 0)), Ink);
  DrawControlText(ACanvas, FShortcut, GuiInflateRect(R, GuiBoxLTRB(0, 0, 10, 0)), Ink, ghtaRight);
end;

procedure TFormMenuView.Build(ANode: TFormNode; AControls: TDictionary<Integer, TGuiControl>);

  { Returns the height that the items of a node take. }
  function Rows(AParent: TGuiControl; AOwner: TFormNode; ATop, ALeft, AWidth: Single): Single;
  var
    I: Integer;
    Row: TFormMenuRow;
    Item: TFormNode;
    Height: Single;
  begin
    Result:=0;
    for I:=0 to AOwner.Count - 1 do
    begin
      Item:=AOwner.Children[I];
      if NOT SameText(Item.Kind, 'menuitem') then
        Continue;
      Row:=TFormMenuRow.Create;
      AParent.Add(Row);
      Row.FCaption:=Item['caption'];
      Row.FShortcut:=Item['shortcut'];
      Row.FSeparator:=SameText(Item['separator'], 'true');
      Row.FChecked:=SameText(Item['checked'], 'true');
      Row.FDim:=SameText(Item['enabled'], 'false');
      AControls.AddOrSetValue(Item.ID, Row);
      Height:=ROW_HEIGHT + Rows(Row, Item, ROW_HEIGHT, INDENT, AWidth - INDENT);
      Row.Bounds:=GuiRect(ALeft, ATop + Result, AWidth, Height);
      Result:=Result + Height;
    end;
  end;

var
  Height: Single;
begin
  Height:=Rows(Self, ANode, 6, 4, VIEW_WIDTH - 8);
  if Height = 0 then
    Height:=ROW_HEIGHT;
  Bounds:=GuiRect(0, 0, VIEW_WIDTH, Height + 12);
end;

end.
