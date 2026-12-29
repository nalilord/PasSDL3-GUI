unit PasSDL3.GUI.Controls.Thumbnails;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Selection, PasSDL3.GUI.Core,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Images, PasSDL3.GUI.Controls.CaptionEdit;

type
  TGuiThumbnailItem = class
  private
    FCaption, FSubText: String;
    FSubTextColor: TGuiColor;
    FMeasuredCaption, FMeasuredSubText, FMeasuredFont, FFittedCaption, FFittedSubText: String;
    FMeasuredWidth: TGuiFloat;
    FImage: TGuiDrawable;
    FData: TObject;
    procedure FitText(ACanvas: TGuiCanvas; const ACaption: String; AWidth: TGuiFloat);
  public
    property Caption: String read FCaption write FCaption;
    property SubText: String read FSubText write FSubText;
    property SubTextColor: TGuiColor read FSubTextColor write FSubTextColor;
    property Image: TGuiDrawable read FImage write FImage;
    property Data: TObject read FData write FData;
  end;

  TGuiThumbnailList = class(TGuiCaptionList)
  private type
    TGrid = record
      FView: TGuiRect;
      FColumns: Integer;
      FWidth, FHeight, FRowStep, FMaxScroll: TGuiFloat;
    end;
  private
    FSelectionLink: TGuiSelectionLink;
    FOnItemKey: TGuiItemKeyEvent;
    function GetSelection: TGuiSelection;
    procedure SetSelection(AValue: TGuiSelection);
    function SelectionKey(AIndex: Integer): String;
    function SelectionArea(const AGrid: TGrid): TGuiSelectionArea;
  private
    FItems: TObjectList<TGuiThumbnailItem>;
    FSelected, FPressedItem: Integer;
    FThumbnailWidth, FThumbnailHeight, FScrollY: TGuiFloat;
    FSubTextHeight: TGuiFloat;
    FCaptionBesideImage: Boolean;
    FFit: TGuiImageFit;
    FDraggingBar: Boolean;
    FTouchScroll, FTrackingTouch, FTouchMoved: Boolean;
    FDragStartX: TGuiFloat;
    FDragStartY, FDragStartScroll: TGuiFloat;
    FOnSelect, FOnActivate: TGuiNotifyEvent;
    function Grid: TGrid;
    function GetCount: Integer;
    function GetItem(AIndex: Integer): TGuiThumbnailItem;
    function GetMaxScrollY: TGuiFloat;
    function TileRect(const AGrid: TGrid; AIndex: Integer): TGuiRect;
    function LabelBounds(const ATile: TGuiRect): TGuiRect;
    function HitItem(const AGrid: TGrid; const APoint: TGuiPoint): Integer;
    procedure SetThumbnailWidth(AValue: TGuiFloat);
    procedure SetThumbnailHeight(AValue: TGuiFloat);
    procedure SetSubTextHeight(AValue: TGuiFloat);
    procedure SetCaptionBesideImage(AValue: Boolean);
    procedure SetScrollY(AValue: TGuiFloat);
    procedure SetSelected(AIndex: Integer);
    procedure RevealSelection;
    procedure HandleKey(var AEvent: TGuiEvent; const AGrid: TGrid);
    procedure ContinueTouch(var AEvent: TGuiEvent; const AGrid: TGrid);
  protected
    FTileGap, FCaptionHeight: TGuiFloat;
    FSingleClick: Boolean;
    function CaptionIndex: Integer; override;
    function CanEditCaption(AIndex: Integer): Boolean; override;
    procedure RevealCaption(AIndex: Integer); override;
    function CaptionBounds(AIndex: Integer): TGuiRect; override;
    function ReadCaption(AIndex: Integer): String; override;
    procedure WriteCaption(AIndex: Integer; const AValue: String); override;
    procedure SetOverlayScrollBars(AValue: Boolean); override;
    function TileCaption(ACanvas: TGuiCanvas; AIndex: Integer; AWidth: TGuiFloat): String; virtual;
    procedure PaintThumbnailOverlay(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer); virtual;
    procedure PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer); virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsSelected(AIndex: Integer): Boolean;
    property Selection: TGuiSelection read GetSelection write SetSelection;
    property OnItemKey: TGuiItemKeyEvent read FOnItemKey write FOnItemKey;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    function SuppressReleaseClick: Boolean; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const ACaption: String; const AImage: TGuiDrawable): TGuiThumbnailItem;
    function ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
    function ItemRect(AIndex: Integer): TGuiRect;
    procedure DeleteItem(AIndex: Integer);
    procedure ClearItems;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Items[AIndex: Integer]: TGuiThumbnailItem read GetItem; default;
    property Count: Integer read GetCount;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property ThumbnailWidth: TGuiFloat read FThumbnailWidth write SetThumbnailWidth;
    property ThumbnailHeight: TGuiFloat read FThumbnailHeight write SetThumbnailHeight;
    property SubTextHeight: TGuiFloat read FSubTextHeight write SetSubTextHeight;
    property CaptionBesideImage: Boolean read FCaptionBesideImage write SetCaptionBesideImage;
    { Select a tapped item on release. A swipe scrolls without selecting. }
    property TouchScroll: Boolean read FTouchScroll write FTouchScroll;
    property Fit: TGuiImageFit read FFit write FFit;
    property ScrollY: TGuiFloat read FScrollY write SetScrollY;
    property MaxScrollY: TGuiFloat read GetMaxScrollY;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property OnActivate: TGuiNotifyEvent read FOnActivate write FOnActivate;
  end;

implementation

procedure TGuiThumbnailItem.FitText(ACanvas: TGuiCanvas; const ACaption: String; AWidth: TGuiFloat);
var Font: String;
begin
  Font:=ACanvas.TextMetricsKey;
  if (FMeasuredWidth = AWidth) AND (FMeasuredFont = Font) AND (FMeasuredCaption = ACaption) AND
    (FMeasuredSubText = FSubText) then Exit;
  FMeasuredWidth:=AWidth;
  FMeasuredFont:=Font;
  FMeasuredCaption:=ACaption;
  FMeasuredSubText:=FSubText;
  FFittedCaption:=ACanvas.FitCaption(ACaption, AWidth);
  FFittedSubText:=ACanvas.FitCaption(FSubText, AWidth);
end;

function TGuiThumbnailList.CaptionIndex: Integer;
begin
  Result:=SelectedIndex;
end;

function TGuiThumbnailList.CanEditCaption(AIndex: Integer): Boolean;
begin
  Result:=(AIndex >= 0) AND (AIndex < Count) AND (FCaptionHeight > 0);
end;

procedure TGuiThumbnailList.RevealCaption(AIndex: Integer);
var Layout: TGrid;
    R: TGuiRect;
begin
  Layout:=Grid;
  R:=LabelBounds(TileRect(Layout, AIndex));
  if R.Top < Layout.FView.Top then SetScrollY(FScrollY + R.Top - Layout.FView.Top)
  else if R.Top + R.Height > Layout.FView.Top + Layout.FView.Height then
    SetScrollY(FScrollY + R.Top + R.Height - Layout.FView.Top - Layout.FView.Height);
  if SelectedIndex <> AIndex then
  begin
    FSelected:=AIndex;
    if Assigned(FOnSelect) then FOnSelect(Self);
  end;
end;

function TGuiThumbnailList.LabelBounds(const ATile: TGuiRect): TGuiRect;
var W, H: TGuiFloat;
begin
  H:=FCaptionHeight + FSubTextHeight;
  W:=0;
  if FCaptionBesideImage then W:=Min(ATile.Width, FThumbnailWidth);
  Result:=GuiRect(ATile.Left + W + 8, ATile.Top + ATile.Height - H, Max(0, ATile.Width - W - 16), FCaptionHeight - 1);
  if FCaptionBesideImage then Result.Top:=ATile.Top + Floor((ATile.Height - H) / 2);
end;

function TGuiThumbnailList.CaptionBounds(AIndex: Integer): TGuiRect;
var Layout: TGrid;
begin
  Layout:=Grid;
  Result:=LabelBounds(TileRect(Layout, AIndex));
  Result.Left:=Result.Left - 4;
  Result.Width:=Result.Width + 8;
  if Layout.FMaxScroll > 0 then Result.Width:=Min(Result.Width, VerticalScrollTrack(AbsoluteBounds).Left - Result.Left);
  if (Result.Top < Layout.FView.Top) OR (Result.Top + Result.Height > Layout.FView.Top + Layout.FView.Height) then Result.Width:=0;
end;

function TGuiThumbnailList.ReadCaption(AIndex: Integer): String;
begin
  Result:=Items[AIndex].Caption;
end;

procedure TGuiThumbnailList.WriteCaption(AIndex: Integer; const AValue: String);
begin
  if Assigned(Selection) AND NOT Assigned(FOnItemKey) then Selection.RenameKey(Items[AIndex].Caption, AValue);
  Items[AIndex].Caption:=AValue;
end;

function TGuiThumbnailList.GetSelection: TGuiSelection;
begin
  Result:=FSelectionLink.Model;
end;

procedure TGuiThumbnailList.SetSelection(AValue: TGuiSelection);
begin
  FSelectionLink.Model:=AValue;
end;

function TGuiThumbnailList.SelectionKey(AIndex: Integer): String;
begin
  if Assigned(FOnItemKey) then Result:=FOnItemKey(Self, AIndex)
  else Result:=FItems[AIndex].Caption;
end;

function TGuiThumbnailList.IsSelected(AIndex: Integer): Boolean;
begin
  Result:=(AIndex >= 0) AND (AIndex < Count) AND FSelectionLink.Selected(AIndex, AIndex = FSelected);
end;

function TGuiThumbnailList.SuppressReleaseClick: Boolean;
begin
  Result:=FTouchMoved OR FSelectionLink.Suppress OR inherited SuppressReleaseClick;
end;

constructor TGuiThumbnailList.Create;
begin
  inherited;
  FSelectionLink:=TGuiSelectionLink.Create(SelectionKey);
  FItems:=TObjectList<TGuiThumbnailItem>.Create(True);
  FSelected:=-1;
  FPressedItem:=-1;
  FTileGap:=12;
  FCaptionHeight:=26;
  FThumbnailWidth:=144;
  FThumbnailHeight:=81;
  FFit:=gifContain;
  Padding:=GuiBox(8);
  BackgroundColor:=GuiColor(31, 37, 46);
  BorderColor:=GuiColor(78, 92, 112);
  CanFocus:=True;
  TabStop:=True;
end;

destructor TGuiThumbnailList.Destroy;
begin
  FItems.Free;
  FreeAndNil(FSelectionLink);
  inherited;
end;

function TGuiThumbnailList.GetCount: Integer;
begin
  Result:=FItems.Count;
end;

function TGuiThumbnailList.GetItem(AIndex: Integer): TGuiThumbnailItem;
begin
  Result:=FItems[AIndex];
end;

function TGuiThumbnailList.AddItem(const ACaption: String; const AImage: TGuiDrawable): TGuiThumbnailItem;
begin
  Result:=TGuiThumbnailItem.Create;
  Result.Caption:=ACaption;
  Result.Image:=AImage;
  FItems.Add(Result);
end;

procedure TGuiThumbnailList.DeleteItem(AIndex: Integer);
begin
  FSelectionLink.Cancel;
  CancelEdit;
  FItems.Delete(AIndex);
  FPressedItem:=-1;
  SetScrollY(FScrollY);
  if AIndex = FSelected then SetSelected(-1)
  else if AIndex < FSelected then Dec(FSelected);
end;

procedure TGuiThumbnailList.ClearItems;
begin
  FSelectionLink.Cancel;
  CancelEdit;
  FItems.Clear;
  FPressedItem:=-1;
  FDraggingBar:=False;
  FScrollY:=0;
  SetSelected(-1);
end;

function TGuiThumbnailList.Grid: TGrid;
var Pass, Rows: Integer;
begin
  { Reserving the scrollbar gutter can change the number of columns. }
  for Pass:=0 to 1 do
  begin
    Result.FView:=ScrollContentRect(Pass = 1);
    if FCaptionBesideImage then
    begin
      Result.FWidth:=Result.FView.Width;
      Result.FHeight:=Max(FThumbnailHeight, FCaptionHeight + FSubTextHeight);
      Result.FColumns:=1;
    end
    else
    begin
      Result.FWidth:=Min(FThumbnailWidth, Result.FView.Width);
      Result.FHeight:=FThumbnailHeight * Result.FWidth / FThumbnailWidth + FCaptionHeight + FSubTextHeight;
      Result.FColumns:=Max(1, Floor((Result.FView.Width + FTileGap) / (Result.FWidth + FTileGap)));
    end;
    Result.FRowStep:=Result.FHeight + FTileGap;
    Rows:=(Count + Result.FColumns - 1) DIV Result.FColumns;
    Result.FMaxScroll:=Max(0, Rows * Result.FRowStep - FTileGap - Result.FView.Height);
    if OverlayScrollBars OR (Result.FMaxScroll = 0) then Break;
  end;
end;

function TGuiThumbnailList.TileRect(const AGrid: TGrid; AIndex: Integer): TGuiRect;
var Margin: TGuiFloat;
begin
  Margin:=Floor((AGrid.FView.Width - AGrid.FColumns * (AGrid.FWidth + FTileGap) + FTileGap) / 2);
  Result:=GuiRect(AGrid.FView.Left + Margin + (AIndex MOD AGrid.FColumns) * (AGrid.FWidth + FTileGap),
    AGrid.FView.Top + (AIndex DIV AGrid.FColumns) * AGrid.FRowStep - Min(FScrollY, AGrid.FMaxScroll),
    AGrid.FWidth, AGrid.FHeight);
end;

function TGuiThumbnailList.HitItem(const AGrid: TGrid; const APoint: TGuiPoint): Integer;
var First: TGuiRect;
    Col, Row: Integer;
begin
  Result:=-1;
  if NOT GuiRectContains(AGrid.FView, APoint) then Exit;
  if (AGrid.FMaxScroll > 0) AND GuiRectContains(VerticalScrollTrack(AbsoluteBounds), APoint) then Exit;
  First:=TileRect(AGrid, 0);
  Col:=Floor((APoint.X - First.Left) / (AGrid.FWidth + FTileGap));
  Row:=Floor((APoint.Y - First.Top) / AGrid.FRowStep);
  if (Col < 0) OR (Col >= AGrid.FColumns) OR (Row < 0) then Exit;
  Result:=Row * AGrid.FColumns + Col;
  if (Result >= Count) OR NOT GuiRectContains(TileRect(AGrid, Result), APoint) then Result:=-1;
end;

function TGuiThumbnailList.ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
begin
  Result:=HitItem(Grid, APoint);
end;

function TGuiThumbnailList.ItemRect(AIndex: Integer): TGuiRect;
begin
  if (AIndex < 0) OR (AIndex >= Count) then Exit(GuiRect(0, 0, 0, 0));
  Result:=TileRect(Grid, AIndex);
end;

procedure TGuiThumbnailList.RevealSelection;
var Layout: TGrid;
    Top, Bottom: TGuiFloat;
begin
  Layout:=Grid;
  FScrollY:=Min(FScrollY, Layout.FMaxScroll);
  if FSelected < 0 then Exit;
  Top:=(FSelected DIV Layout.FColumns) * Layout.FRowStep;
  Bottom:=Top + Layout.FHeight;
  if Bottom > FScrollY + Layout.FView.Height then FScrollY:=Min(Layout.FMaxScroll, Bottom - Layout.FView.Height);
  if Top < FScrollY then FScrollY:=Top;
end;

procedure TGuiThumbnailList.SetSelected(AIndex: Integer);
var Changed: Boolean;
begin
  AIndex:=EnsureRange(AIndex, -1, Count - 1);
  Changed:=AIndex <> FSelected;
  if Changed then CancelEdit;
  FSelected:=AIndex;
  RevealSelection;
  if Changed AND Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiThumbnailList.SetThumbnailWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 1) OR (AValue > 10000) then
    raise EArgumentOutOfRangeException.Create('Thumbnail width must be between 1 and 10000');
  FThumbnailWidth:=AValue;
  RevealSelection;
end;

procedure TGuiThumbnailList.SetThumbnailHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 1) OR (AValue > 10000) then
    raise EArgumentOutOfRangeException.Create('Thumbnail height must be between 1 and 10000');
  FThumbnailHeight:=AValue;
  RevealSelection;
end;

procedure TGuiThumbnailList.SetSubTextHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) OR (AValue > 10000) then
    raise EArgumentOutOfRangeException.Create('Subtext height must be between 0 and 10000');
  if FSubTextHeight = AValue then Exit;
  FSubTextHeight:=AValue;
  RevealSelection;
end;

procedure TGuiThumbnailList.SetCaptionBesideImage(AValue: Boolean);
begin
  if FCaptionBesideImage = AValue then Exit;
  FCaptionBesideImage:=AValue;
  RevealSelection;
end;

function TGuiThumbnailList.GetMaxScrollY: TGuiFloat;
begin
  Result:=Grid.FMaxScroll;
end;

procedure TGuiThumbnailList.SetScrollY(AValue: TGuiFloat);
begin
  FScrollY:=EnsureRange(AValue, 0, MaxScrollY);
  PlaceEditor;
end;

procedure TGuiThumbnailList.SetOverlayScrollBars(AValue: Boolean);
begin
  if OverlayScrollBars = AValue then Exit;
  inherited;
  FDraggingBar:=False;
  RevealSelection;
end;

procedure TGuiThumbnailList.Arrange(const ABounds: TGuiRect);
var Resized: Boolean;
begin
  Resized:=(ABounds.Width <> Bounds.Width) OR (ABounds.Height <> Bounds.Height);
  inherited;
  if Resized then RevealSelection else SetScrollY(FScrollY);
end;

function TGuiThumbnailList.TileCaption(ACanvas: TGuiCanvas; AIndex: Integer; AWidth: TGuiFloat): String;
begin
  Result:=Items[AIndex].Caption;
end;

procedure TGuiThumbnailList.PaintThumbnailOverlay(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer);
begin
end;

procedure TGuiThumbnailList.PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer);
var Tile, Frame, Inner, ImageRect, LabelRect: TGuiRect;
    Ink, Outline, CardColor, DetailInk: TGuiColor;
    TextHeight: TGuiFloat;
    Title: String;
    Item: TGuiThumbnailItem;
    Hot: Boolean;
begin
  Item:=Items[AIndex];
  Tile:=GuiRect(Round(ARect.Left), Round(ARect.Top), Round(ARect.Left + ARect.Width) - Round(ARect.Left),
    Round(ARect.Top + ARect.Height) - Round(ARect.Top));
  TextHeight:=FCaptionHeight + FSubTextHeight;
  Frame:=Tile;
  LabelRect:=LabelBounds(Tile);
  if FCaptionBesideImage then
  begin
    Frame.Width:=Min(Tile.Width, FThumbnailWidth);
    Frame.Height:=Min(Tile.Height, FThumbnailHeight);
    Frame.Top:=Tile.Top + Floor((Tile.Height - Frame.Height) / 2);
    Inner:=GuiInflateRect(Frame, GuiBox(2));
  end
  else
  begin
    Frame.Height:=Tile.Height - TextHeight;
    Inner:=GuiInflateRect(Frame, GuiBoxLTRB(2, 2, 2, 0));
  end;
  Hot:=Enabled AND Assigned(Context) AND Hovered AND GuiRectContains(Tile, Context.MousePosition) AND
    (ItemIndexAtPoint(Context.MousePosition) = AIndex);
  CardColor:=GuiMixColor(BackgroundColor, Style.TextColor, 0.045);
  Outline:=GuiMixColor(BackgroundColor, Style.TextColor, 0.17);
  Ink:=Style.TextColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor
  else if IsSelected(AIndex) then
  begin
    CardColor:=GuiMixColor(CardColor, Style.CheckedBorderColor, 0.15);
    Outline:=Style.CheckedBorderColor;
  end
  else if Hot then
  begin
    CardColor:=GuiMixColor(CardColor, Ink, 0.055);
    Outline:=GuiMixColor(Outline, Ink, 0.35);
  end;

  ACanvas.FillRoundedRect(Tile, 3, CardColor);
  ACanvas.FillRect(Inner, GuiColor(16, 17, 20));
  ACanvas.PushClipRect(Inner);
  try
    if Item.Image.Kind = gdkNone then
      DrawControlText(ACanvas, '...', Inner, Style.DisabledTextColor, ghtaCenter)
    else
    begin
      ImageRect:=GuiFitRect(GuiSize(Item.Image.SourceRect.Width, Item.Image.SourceRect.Height), Inner, FFit);
      ACanvas.DrawDrawable(Item.Image, ImageRect);
    end;
    PaintThumbnailOverlay(ACanvas, Inner, AIndex);
    if NOT Enabled then ACanvas.FillRect(Inner, GuiColor(24, 24, 24, 120));
  finally
    ACanvas.PopClipRect;
  end;
  ACanvas.DrawRoundedBorder(Tile, 3, 1, Outline);
  if LabelRect.Width <= 0 then Exit;
  Title:=TileCaption(ACanvas, AIndex, LabelRect.Width);
  if (FSubTextHeight > 0) OR FCaptionBesideImage then
  begin
    Item.FitText(ACanvas, Title, LabelRect.Width);
    Title:=Item.FFittedCaption;
  end;
  ACanvas.PushClipRect(LabelRect);
  try
    if NOT IsEditingItem(AIndex) then DrawControlText(ACanvas, Title, LabelRect, Ink, ghtaLeft);
  finally
    ACanvas.PopClipRect;
  end;
  if (FSubTextHeight <= 0) OR (Item.SubText = '') then Exit;
  LabelRect.Top:=LabelRect.Top + FCaptionHeight;
  LabelRect.Height:=Max(0, FSubTextHeight - 1);
  DetailInk:=Item.SubTextColor;
  if NOT Enabled OR (DetailInk.A = 0) then DetailInk:=Style.DisabledTextColor;
  ACanvas.PushClipRect(LabelRect);
  try
    DrawControlText(ACanvas, Item.FFittedSubText, LabelRect, DetailInk, ghtaLeft);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiThumbnailList.PaintSelf(ACanvas: TGuiCanvas);
var Layout: TGrid;
    I, First, Last: Integer;
    Track: TGuiRect;
begin
  inherited;
  Layout:=Grid;
  FScrollY:=Min(FScrollY, Layout.FMaxScroll);
  PlaceEditor;
  if (Layout.FView.Width <= 0) OR (Layout.FView.Height <= 0) then Exit;
  First:=Floor(FScrollY / Layout.FRowStep) * Layout.FColumns;
  Last:=Min(Count - 1, Ceil((FScrollY + Layout.FView.Height) / Layout.FRowStep) * Layout.FColumns - 1);
  ACanvas.PushClipRect(Layout.FView);
  try
    for I:=First to Last do PaintTile(ACanvas, TileRect(Layout, I), I);
  finally
    ACanvas.PopClipRect;
  end;
  FSelectionLink.Paint(ACanvas, Layout.FView, FScrollY, Style.CheckedBorderColor);
  if Layout.FMaxScroll > 0 then
  begin
    Track:=VerticalScrollTrack(AbsoluteBounds);
    PaintScrollBar(ACanvas, Track, GuiVerticalScrollThumbRect(GuiScrollLane(Track, Style.ClassicEdges),
      Layout.FView.Height, Layout.FMaxScroll + Layout.FView.Height, FScrollY),
      goVertical, FDraggingBar, OverlayScrollBars);
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

function TGuiThumbnailList.SelectionArea(const AGrid: TGrid): TGuiSelectionArea;
begin
  Result.FFrozen:=0;
  Result.FView:=AGrid.FView;
  Result.FFirst:=TileRect(AGrid, 0);
  Result.FColumns:=AGrid.FColumns;
  Result.FCount:=Count;
  Result.FStepX:=AGrid.FWidth + FTileGap;
  Result.FStepY:=AGrid.FRowStep;
end;

procedure TGuiThumbnailList.UpdateInteraction(AStage: TGuiInteractionStage);
var Layout: TGrid;
begin
  inherited;
  if (AStage <> gisMotion) OR NOT FSelectionLink.Dragging then Exit;
  Layout:=Grid;
  FSelectionLink.Tick(SelectionArea(Layout), FScrollY, Layout.FMaxScroll);
end;

procedure TGuiThumbnailList.HandleKey(var AEvent: TGuiEvent; const AGrid: TGrid);
var Target, Page: Integer;
begin
  if Count = 0 then Exit;
  Target:=FSelected;
  Page:=Max(1, Floor(AGrid.FView.Height / AGrid.FRowStep)) * AGrid.FColumns;
  case AEvent.KeyCode of
    $40000050: Dec(Target);
    $4000004F: Inc(Target);
    $40000052: Dec(Target, AGrid.FColumns);
    $40000051: Inc(Target, AGrid.FColumns);
    $4000004B: Dec(Target, Page);
    $4000004E: Inc(Target, Page);
    $4000004A: Target:=0;
    $4000004D: Target:=Count - 1;
    32: if NOT Assigned(Selection) then Exit;
    13:
    begin
      AEvent.Handled:=True;
      if (FSelected >= 0) AND Assigned(FOnActivate) then FOnActivate(Self);
      Exit;
    end;
    else Exit;
  end;
  if (FSelected < 0) AND (AEvent.KeyCode <> $4000004D) then Target:=0;
  AEvent.Handled:=True;
  Target:=EnsureRange(Target, 0, Count - 1);
  FSelectionLink.Choose(Target, Count, AEvent);
  SetSelected(Target);
end;

procedure TGuiThumbnailList.ContinueTouch(var AEvent: TGuiEvent; const AGrid: TGrid);
const
  TAP_DISTANCE = 7;
var
  Index: Integer;
  Guard: TControlGuard;
begin
  AEvent.Handled:=True;
  if (Abs(AEvent.Position.Y - FDragStartY) >= TAP_DISTANCE) OR
    (Abs(AEvent.Position.X - FDragStartX) >= TAP_DISTANCE) then FTouchMoved:=True;
  if FTouchMoved then SetScrollY(FDragStartScroll + FDragStartY - AEvent.Position.Y);
  if AEvent.Kind <> gekMouseUp then Exit;
  FTrackingTouch:=False;
  Index:=FPressedItem;
  FPressedItem:=-1;
  if FTouchMoved OR (Index < 0) OR (HitItem(AGrid, AEvent.Position) <> Index) then
  begin
    FTouchMoved:=True;
    Exit;
  end;
  FSelectionLink.Choose(Index, Count, AEvent);
  BeginGuard(Guard);
  try
    SetSelected(Index);
    if Guard.Alive AND FSingleClick AND (FSelected = Index) AND Assigned(FOnActivate) then FOnActivate(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiThumbnailList.HandleEvent(var AEvent: TGuiEvent);
var Layout: TGrid;
    Track, Thumb: TGuiRect;
    OldScroll: TGuiFloat;
    Index: Integer;
begin
  inherited;
  if (AEvent.Kind = gekKeyDown) AND AEvent.Handled then Exit;
  if (AEvent.Kind IN [gekBlur, gekCancel]) OR NOT Enabled then
  begin
    FSelectionLink.Cancel;
    FDraggingBar:=False;
    FTrackingTouch:=False;
    FPressedItem:=-1;
    Exit;
  end;
  if NOT Enabled OR AEvent.Handled then Exit;
  Layout:=Grid;
  if AEvent.Kind = gekMouseDown then
  begin
    FTrackingTouch:=False;
    FTouchMoved:=False;
  end
  else if FTrackingTouch AND (AEvent.Kind IN [gekMouseMove, gekMouseUp]) then
  begin
    ContinueTouch(AEvent, Layout);
    Exit;
  end;
  if FSelectionLink.Handle(AEvent, SelectionArea(Layout), FScrollY) then
  begin
    FPressedItem:=-1;
    Exit;
  end;
  Track:=VerticalScrollTrack(AbsoluteBounds);
  Thumb:=GuiVerticalScrollThumbRect(GuiScrollLane(Track, Style.ClassicEdges), Layout.FView.Height, Layout.FView.Height + Layout.FMaxScroll, FScrollY);
  case AEvent.Kind of
    gekMouseWheel:
    begin
      OldScroll:=FScrollY;
      SetScrollY(FScrollY - AEvent.Delta.Y * Layout.FRowStep / 2);
      AEvent.Handled:=OldScroll <> FScrollY;
    end;
    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      FPressedItem:=HitItem(Layout, AEvent.Position);
      if (Layout.FMaxScroll > 0) AND GuiRectContains(Track, AEvent.Position) then
      begin
        if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
        begin
          FPressedItem:=-1;
          SetScrollY(FScrollY + GuiScrollStep(Track, Thumb, AEvent.Position, Layout.FRowStep, Layout.FView.Height));
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT GuiRectContains(Thumb, AEvent.Position) then
          SetScrollY(FScrollY + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - Thumb.Top - Thumb.Height / 2,
            GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Layout.FMaxScroll));
        FDragStartY:=AEvent.Position.Y;
        FDragStartScroll:=FScrollY;
        FDraggingBar:=True;
        AEvent.Handled:=True;
      end
      else if AEvent.IsTouch AND FTouchScroll then
      begin
        FTrackingTouch:=True;
        FDragStartX:=AEvent.Position.X;
        FDragStartY:=AEvent.Position.Y;
        FDragStartScroll:=FScrollY;
        AEvent.Handled:=True;
      end
      else
      begin
        FSelectionLink.Start(AEvent, Layout.FView, FScrollY);
        AEvent.Handled:=(FPressedItem >= 0) OR Assigned(Selection);
        if FPressedItem >= 0 then
        begin
          FSelectionLink.Choose(FPressedItem, Count, AEvent);
          SetSelected(FPressedItem);
        end;
      end;
    end;
    gekMouseMove:
      if FDraggingBar then
      begin
        SetScrollY(FDragStartScroll + GuiScrollOffsetFromThumbDelta(AEvent.Position.Y - FDragStartY,
          GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Layout.FMaxScroll));
        AEvent.Handled:=True;
      end;
    gekMouseUp:
      if AEvent.Button = gmbLeft then
      begin
        Index:=FPressedItem;
        FPressedItem:=-1;
        AEvent.Handled:=FDraggingBar OR (Index >= 0);
        FDraggingBar:=False;
        if (FSingleClick OR (AEvent.Clicks = 2)) AND (Index >= 0) AND (Index = FSelected) AND
          (HitItem(Layout, AEvent.Position) = Index) AND
          Assigned(FOnActivate) then FOnActivate(Self);
      end;
    gekKeyDown: HandleKey(AEvent, Layout);
  end;
end;

procedure TGuiThumbnailList.DetachedFromContext;
begin
  if Assigned(FSelectionLink) then FSelectionLink.Cancel;
  FDraggingBar:=False;
  FTrackingTouch:=False;
  FPressedItem:=-1;
  inherited;
end;

end.
