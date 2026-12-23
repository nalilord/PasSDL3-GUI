unit PasSDL3.GUI.Controls.Containers;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core;

type
  TGuiPanel = class(TGuiContainer)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiFrame = class(TGuiPanel)
  private
    FTitle: String;
    FShowHeader: Boolean;
    FShowFooter: Boolean;
    FHeaderHeight: TGuiFloat;
    FFooterHeight: TGuiFloat;
    FTitleAlign: TGuiHorizontalTextAlign;
    FHeaderColor: TGuiColor;
    FFooterColor: TGuiColor;
    FHeaderTextColor: TGuiColor;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function ContentRect: TGuiRect;
    property Title: String read FTitle write FTitle;
    property ShowHeader: Boolean read FShowHeader write FShowHeader;
    property ShowFooter: Boolean read FShowFooter write FShowFooter;
    property HeaderHeight: TGuiFloat read FHeaderHeight write FHeaderHeight;
    property FooterHeight: TGuiFloat read FFooterHeight write FFooterHeight;
    property TitleAlign: TGuiHorizontalTextAlign read FTitleAlign write FTitleAlign;
    property HeaderColor: TGuiColor read FHeaderColor write FHeaderColor;
    property FooterColor: TGuiColor read FFooterColor write FFooterColor;
    property HeaderTextColor: TGuiColor read FHeaderTextColor write FHeaderTextColor;
  end;

  TGuiStackPanel = class(TGuiPanel)
  private
    FOrientation: TGuiOrientation;
    FSpacing: TGuiFloat;
    FAutoSizeToContent: Boolean;
    procedure ArrangeChildren;
    procedure SetOrientation(AValue: TGuiOrientation);
    procedure SetSpacing(AValue: TGuiFloat);
    procedure SetAutoSizeToContent(AValue: Boolean);
  public
    constructor Create; override;
    procedure Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize); override;
    procedure Add(AControl: TGuiControl); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    property Orientation: TGuiOrientation read FOrientation write SetOrientation;
    property Spacing: TGuiFloat read FSpacing write SetSpacing;
    property AutoSizeToContent: Boolean read FAutoSizeToContent write SetAutoSizeToContent;
  end;

  TGuiGridPanel = class(TGuiPanel)
  private
    FColumns: Integer;
    FCellWidth: TGuiFloat;
    FCellHeight: TGuiFloat;
    FColumnSpacing: TGuiFloat;
    FRowSpacing: TGuiFloat;
    FAutoSizeToContent: Boolean;
    procedure ArrangeChildren;
    procedure SetColumns(AValue: Integer);
    procedure SetCellWidth(AValue: TGuiFloat);
    procedure SetCellHeight(AValue: TGuiFloat);
    procedure SetColumnSpacing(AValue: TGuiFloat);
    procedure SetRowSpacing(AValue: TGuiFloat);
    procedure SetAutoSizeToContent(AValue: Boolean);
  public
    constructor Create; override;
    procedure Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize); override;
    procedure Add(AControl: TGuiControl); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    property Columns: Integer read FColumns write SetColumns;
    property CellWidth: TGuiFloat read FCellWidth write SetCellWidth;
    property CellHeight: TGuiFloat read FCellHeight write SetCellHeight;
    property ColumnSpacing: TGuiFloat read FColumnSpacing write SetColumnSpacing;
    property RowSpacing: TGuiFloat read FRowSpacing write SetRowSpacing;
    property AutoSizeToContent: Boolean read FAutoSizeToContent write SetAutoSizeToContent;
  end;

  TGuiScrollBox = class(TGuiContainer)
  private
    FScrollX, FContentWidth: TGuiFloat;
    FViewportWidth, FViewportHeight: TGuiFloat;
    FDraggingHorizontal: Boolean;
    FDragStartX, FDragStartScrollX: TGuiFloat;
    FScrollY: TGuiFloat;
    FContentHeight: TGuiFloat;
    FDraggingScrollBar: Boolean;
    FDragStartY: TGuiFloat;
    FDragStartScrollY: TGuiFloat;
    procedure SetScrollX(AValue: TGuiFloat);
    function GetMaxScrollX: TGuiFloat;
    function HorizontalBarRect: TGuiRect;
    function HorizontalThumbRect: TGuiRect;
    procedure SetScrollY(AValue: TGuiFloat);
    function GetMaxScrollY: TGuiFloat;
    function GetScrollBarRect: TGuiRect;
    function GetScrollThumbRect: TGuiRect;
    function ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
    procedure RecalculateContentHeight;
  protected
    procedure PrepareViewport(AWidth: TGuiFloat); virtual;
    procedure SetOverlayScrollBars(AValue: Boolean); override;
    function GetChildPaintOffset: TGuiPoint; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Add(AControl: TGuiControl); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure Paint(ACanvas: TGuiCanvas); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    property ScrollY: TGuiFloat read FScrollY write SetScrollY;
    property ScrollX: TGuiFloat read FScrollX write SetScrollX;
    property ContentWidth: TGuiFloat read FContentWidth;
    property ViewportWidth: TGuiFloat read FViewportWidth;
    property ViewportHeight: TGuiFloat read FViewportHeight;
    property MaxScrollX: TGuiFloat read GetMaxScrollX;
    property ContentHeight: TGuiFloat read FContentHeight write FContentHeight;
    property MaxScrollY: TGuiFloat read GetMaxScrollY;
  end;

  TGuiGroupBox = class(TGuiPanel)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
  end;

  TGuiTransparentPanel = class(TGuiPanel)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiTransparentStackPanel = class(TGuiStackPanel)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiExpander = class(TGuiContainer)
  private
    FContent: TGuiTransparentPanel;
    FHeaderActions: TGuiTransparentStackPanel;
    FHeaderHeight, FContentHeight: TGuiFloat;
    FExpanded, FAnimated, FAnimating, FDestroying: Boolean;
    FAnimationDuration: Cardinal;
    FStartTime: UInt64;
    FProgress, FStartProgress: TGuiFloat;
    FOnChange: TGuiNotifyEvent;
    procedure CreateContent;
    procedure CreateHeaderActions;
    procedure SetExpanded(AValue: Boolean);
    procedure SetAnimated(AValue: Boolean);
    procedure SetAnimationDuration(AValue: Cardinal);
    procedure SetHeaderHeight(AValue: TGuiFloat);
    procedure SetContentHeight(AValue: TGuiFloat);
    function FullContentHeight(AWidth: TGuiFloat): TGuiFloat;
    procedure UpdateAnimation;
    procedure SyncContent;
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoClick; override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Add(AControl: TGuiControl); override;
    procedure Remove(AControl: TGuiControl); override;
    procedure Clear; override;
    function LayoutDirty: Boolean; override;
    procedure Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function HeaderRect: TGuiRect;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure Toggle;
    property Content: TGuiTransparentPanel read FContent;
    property HeaderActions: TGuiTransparentStackPanel read FHeaderActions;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property HeaderHeight: TGuiFloat read FHeaderHeight write SetHeaderHeight;
    property ContentHeight: TGuiFloat read FContentHeight write SetContentHeight;
    property Animated: Boolean read FAnimated write SetAnimated;
    property AnimationDuration: Cardinal read FAnimationDuration write SetAnimationDuration;
    property Animating: Boolean read FAnimating;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

  TGuiSplitter = class(TGuiControl)
  private
    FOrientation: TGuiOrientation;
    FTargetControl: TGuiControl;
    FMinTargetSize: TGuiFloat;
    FLastMousePosition: TGuiPoint;
    FDelta: TGuiFloat;
    FOnMoved: TGuiNotifyEvent;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    property Orientation: TGuiOrientation read FOrientation write FOrientation;
    property TargetControl: TGuiControl read FTargetControl write FTargetControl;
    property MinTargetSize: TGuiFloat read FMinTargetSize write FMinTargetSize;
    property Delta: TGuiFloat read FDelta;
    property OnMoved: TGuiNotifyEvent read FOnMoved write FOnMoved;
  end;

implementation

procedure TGuiPanel.PaintSelf(ACanvas: TGuiCanvas);
begin
  inherited PaintSelf(ACanvas);
end;

constructor TGuiFrame.Create;
begin
  inherited Create;
  FTitle:='';
  FShowHeader:=True;
  FShowFooter:=False;
  FHeaderHeight:=28;
  FFooterHeight:=0;
  FTitleAlign:=ghtaLeft;
  FHeaderColor:=GuiColor(0, 0, 0, 0);
  FFooterColor:=GuiColor(0, 0, 0, 0);
  FHeaderTextColor:=GuiColor(0, 0, 0, 0);
  Padding:=GuiBoxLTRB(10, 8, 10, 10);
end;

function TGuiFrame.ContentRect: TGuiRect;
begin
  Result:=GuiRect(Padding.Left, Padding.Top, Bounds.Width - Padding.Left - Padding.Right, Bounds.Height - Padding.Top - Padding.Bottom);

  if FShowHeader then
  begin
    Result.Top:=Result.Top + FHeaderHeight;
    Result.Height:=Result.Height - FHeaderHeight;
  end;

  if FShowFooter then
    Result.Height:=Result.Height - FFooterHeight;

  if Result.Width < 0 then
    Result.Width:=0;

  if Result.Height < 0 then
    Result.Height:=0;
end;

procedure TGuiFrame.Arrange(const ABounds: TGuiRect);
var
  SavedPadding: TGuiBox;
  AdjustedPadding: TGuiBox;
begin
  SavedPadding:=Padding;
  AdjustedPadding:=SavedPadding;

  if FShowHeader then
    AdjustedPadding.Top:=AdjustedPadding.Top + FHeaderHeight;

  if FShowFooter then
    AdjustedPadding.Bottom:=AdjustedPadding.Bottom + FFooterHeight;

  Padding:=AdjustedPadding;
  inherited Arrange(ABounds);
  Padding:=SavedPadding;
end;

procedure TGuiFrame.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  HeaderRect: TGuiRect;
  FooterRect: TGuiRect;
  HeaderColor: TGuiColor;
  FooterColor: TGuiColor;
  TextColor: TGuiColor;
begin
  Rect:=AbsoluteBounds;
  ACanvas.DrawSurface(Style.Background, Rect, Style.CornerRadius);
  DrawControlBorder(ACanvas, Rect, Style.BorderColor);

  if FShowHeader AND (FHeaderHeight > 0) then
  begin
    HeaderColor:=FHeaderColor;
    if HeaderColor.A = 0 then
      HeaderColor:=Style.HoverBackgroundColor;

    HeaderRect:=GuiRect(Rect.Left + 1, Rect.Top + 1, Rect.Width - 2, FHeaderHeight);
    if HeaderColor.A > 0 then
      ACanvas.FillRect(HeaderRect, HeaderColor);

    ACanvas.FillRect(GuiRect(HeaderRect.Left, HeaderRect.Top + HeaderRect.Height - 1, HeaderRect.Width, 1), Style.BorderColor);

    TextColor:=FHeaderTextColor;
    if TextColor.A = 0 then
      TextColor:=Style.TextColor;

    if FTitle <> '' then
      DrawControlText(ACanvas, FTitle, GuiInflateRect(HeaderRect, GuiBoxLTRB(10, 0, 10, 0)), TextColor, FTitleAlign, gvtaCenter);
  end;

  if FShowFooter AND (FFooterHeight > 0) then
  begin
    FooterColor:=FFooterColor;
    if FooterColor.A = 0 then
      FooterColor:=Style.PressedBackgroundColor;

    FooterRect:=GuiRect(Rect.Left + 1, Rect.Top + Rect.Height - FFooterHeight - 1, Rect.Width - 2, FFooterHeight);
    if FooterColor.A > 0 then
      ACanvas.FillRect(FooterRect, FooterColor);

    ACanvas.FillRect(GuiRect(FooterRect.Left, FooterRect.Top, FooterRect.Width, 1), Style.BorderColor);
  end;
end;

constructor TGuiStackPanel.Create;
begin
  inherited Create;
  FOrientation:=goVertical;
  FSpacing:=8;
  FAutoSizeToContent:=True;
end;

procedure TGuiStackPanel.SetOrientation(AValue: TGuiOrientation);
begin
  if FOrientation = AValue then
    Exit;

  FOrientation:=AValue;
  InvalidateLayout;
end;

procedure TGuiStackPanel.SetSpacing(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then
    raise EArgumentException.Create('Stack spacing must be finite');
  if AValue < 0 then
    AValue:=0;

  if FSpacing = AValue then
    Exit;

  FSpacing:=AValue;
  InvalidateLayout;
end;

procedure TGuiStackPanel.SetAutoSizeToContent(AValue: Boolean);
begin
  if FAutoSizeToContent = AValue then
    Exit;

  FAutoSizeToContent:=AValue;
  InvalidateLayout;
end;

procedure TGuiStackPanel.Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize);
var
  I: Integer;
  Child: TGuiControl;
  ChildSize: TGuiSize;
  Width: TGuiFloat;
  Height: TGuiFloat;
  VisibleCount: Integer;
begin
  Width:=Padding.Left + Padding.Right;
  Height:=Padding.Top + Padding.Bottom;
  VisibleCount:=0;

  for I:=0 to ChildCount - 1 do
  begin
    Child:=Children[I];
    if NOT Child.Visible then
      Continue;

    Child.Measure(AAvailableSize, ChildSize);

    if FOrientation = goVertical then
    begin
      if ChildSize.Width + Child.Margin.Left + Child.Margin.Right + Padding.Left + Padding.Right > Width then
        Width:=ChildSize.Width + Child.Margin.Left + Child.Margin.Right + Padding.Left + Padding.Right;

      Height:=Height + ChildSize.Height + Child.Margin.Top + Child.Margin.Bottom;
    end else
    begin
      Width:=Width + ChildSize.Width + Child.Margin.Left + Child.Margin.Right;

      if ChildSize.Height + Child.Margin.Top + Child.Margin.Bottom + Padding.Top + Padding.Bottom > Height then
        Height:=ChildSize.Height + Child.Margin.Top + Child.Margin.Bottom + Padding.Top + Padding.Bottom;
    end;

    Inc(VisibleCount);
  end;

  if VisibleCount > 1 then
  begin
    if FOrientation = goVertical then
      Height:=Height + ((VisibleCount - 1) * FSpacing)
    else
      Width:=Width + ((VisibleCount - 1) * FSpacing);
  end;

  ADesiredSize:=GuiSize(Width, Height);
end;

procedure TGuiStackPanel.ArrangeChildren;
var
  I: Integer;
  Cursor: TGuiFloat;
  Child: TGuiControl;
  ClientRect: TGuiRect;
  ChildBounds: TGuiRect;
  ChildSize: TGuiSize;
  Width: TGuiFloat;
  Height: TGuiFloat;
  VisibleCount: Integer;
  NewBounds: TGuiRect;
begin
  ClientRect:=GuiInflateRect(GuiRect(0, 0, Bounds.Width, Bounds.Height), Padding);
  VisibleCount:=0;

  if FOrientation = goVertical then
    Cursor:=ClientRect.Top
  else
    Cursor:=ClientRect.Left;

  for I:=0 to ChildCount - 1 do
  begin
    Child:=Children[I];
    if NOT Child.Visible then
      Continue;

    Child.Measure(GuiSize(ClientRect.Width, ClientRect.Height), ChildSize);

    if VisibleCount > 0 then
      Cursor:=Cursor + FSpacing;

    if FOrientation = goVertical then
    begin
      Width:=ClientRect.Width - Child.Margin.Left - Child.Margin.Right;
      if (Child.Bounds.Width > 0) AND (NOT Child.AutoSize) then
        Width:=Child.Bounds.Width;

      Height:=Child.Bounds.Height;
      if Child.AutoSize OR (Height <= 0) then
        Height:=ChildSize.Height;

      ChildBounds:=GuiRect(ClientRect.Left + Child.Margin.Left, Cursor + Child.Margin.Top, Width, Height);
      GuiClampControlBounds(Child, ChildBounds);
      Child.Bounds:=ChildBounds;
      Cursor:=Cursor + Child.Bounds.Height + Child.Margin.Top + Child.Margin.Bottom;
    end else
    begin
      Width:=Child.Bounds.Width;
      if Child.AutoSize OR (Width <= 0) then
        Width:=ChildSize.Width;

      Height:=ClientRect.Height - Child.Margin.Top - Child.Margin.Bottom;
      if (Child.Bounds.Height > 0) AND (NOT Child.AutoSize) then
        Height:=Child.Bounds.Height;

      ChildBounds:=GuiRect(Cursor + Child.Margin.Left, ClientRect.Top + Child.Margin.Top, Width, Height);
      GuiClampControlBounds(Child, ChildBounds);
      Child.Bounds:=ChildBounds;
      Cursor:=Cursor + Child.Bounds.Width + Child.Margin.Left + Child.Margin.Right;
    end;

    Inc(VisibleCount);
  end;

  if (VisibleCount > 0) AND FAutoSizeToContent then
  begin
    NewBounds:=Bounds;
    if FOrientation = goVertical then
      NewBounds.Height:=Cursor + Padding.Bottom
    else
      NewBounds.Width:=Cursor + Padding.Right;
    Bounds:=NewBounds;
  end;
end;

procedure TGuiStackPanel.Add(AControl: TGuiControl);
begin
  inherited Add(AControl);
  InvalidateLayout;
end;

procedure TGuiStackPanel.Arrange(const ABounds: TGuiRect);
var
  I: Integer;
begin
  Bounds:=ABounds;
  ArrangeChildren;

  for I:=0 to ChildCount - 1 do
    Children[I].Arrange(Children[I].Bounds);

  CompleteArrange;
end;

constructor TGuiGridPanel.Create;
begin
  inherited Create;
  FColumns:=1;
  FCellWidth:=100;
  FCellHeight:=100;
  FColumnSpacing:=8;
  FRowSpacing:=8;
  FAutoSizeToContent:=True;
end;

procedure TGuiGridPanel.SetColumns(AValue: Integer);
begin
  if AValue < 1 then
    AValue:=1;

  if FColumns = AValue then
    Exit;

  FColumns:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.SetCellWidth(AValue: TGuiFloat);
begin
  if FCellWidth = AValue then
    Exit;

  FCellWidth:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.SetCellHeight(AValue: TGuiFloat);
begin
  if FCellHeight = AValue then
    Exit;

  FCellHeight:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.SetColumnSpacing(AValue: TGuiFloat);
begin
  if AValue < 0 then
    AValue:=0;

  if FColumnSpacing = AValue then
    Exit;

  FColumnSpacing:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.SetRowSpacing(AValue: TGuiFloat);
begin
  if AValue < 0 then
    AValue:=0;

  if FRowSpacing = AValue then
    Exit;

  FRowSpacing:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.SetAutoSizeToContent(AValue: Boolean);
begin
  if FAutoSizeToContent = AValue then
    Exit;

  FAutoSizeToContent:=AValue;
  InvalidateLayout;
end;

procedure TGuiGridPanel.Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize);
var
  I: Integer;
  VisibleCount: Integer;
  RowCount: Integer;
  CellWidth: TGuiFloat;
  CellHeight: TGuiFloat;
  ChildSize: TGuiSize;
begin
  if FColumns < 1 then
    FColumns:=1;

  CellWidth:=FCellWidth;
  CellHeight:=FCellHeight;
  VisibleCount:=0;

  for I:=0 to ChildCount - 1 do
  begin
    if NOT Children[I].Visible then
      Continue;

    Children[I].Measure(AAvailableSize, ChildSize);

    if (CellWidth <= 0) AND (ChildSize.Width > CellWidth) then
      CellWidth:=ChildSize.Width;

    if (CellHeight <= 0) AND (ChildSize.Height > CellHeight) then
      CellHeight:=ChildSize.Height;

    Inc(VisibleCount);
  end;

  if CellWidth < 0 then
    CellWidth:=0;

  if CellHeight < 0 then
    CellHeight:=0;

  RowCount:=(VisibleCount + FColumns - 1) DIV FColumns;

  if VisibleCount > 0 then
    ADesiredSize:=GuiSize(Padding.Left + Padding.Right + (FColumns * CellWidth) + ((FColumns - 1) * FColumnSpacing),
      Padding.Top + Padding.Bottom + (RowCount * CellHeight) + ((RowCount - 1) * FRowSpacing))
  else
    ADesiredSize:=GuiSize(Padding.Left + Padding.Right, Padding.Top + Padding.Bottom);
end;

procedure TGuiGridPanel.ArrangeChildren;
var
  I: Integer;
  VisibleIndex: Integer;
  Row: Integer;
  Column: Integer;
  RowCount: Integer;
  CellWidth: TGuiFloat;
  CellHeight: TGuiFloat;
  ChildSize: TGuiSize;
  ClientRect: TGuiRect;
  ChildBounds: TGuiRect;
  NewBounds: TGuiRect;
begin
  if FColumns < 1 then
    FColumns:=1;

  CellWidth:=FCellWidth;
  CellHeight:=FCellHeight;
  ClientRect:=GuiInflateRect(GuiRect(0, 0, Bounds.Width, Bounds.Height), Padding);

  if (CellWidth <= 0) OR (CellHeight <= 0) then
  begin
    for I:=0 to ChildCount - 1 do
    begin
      if NOT Children[I].Visible then
        Continue;

      Children[I].Measure(GuiSize(ClientRect.Width, ClientRect.Height), ChildSize);

      if (CellWidth <= 0) AND (ChildSize.Width > CellWidth) then
        CellWidth:=ChildSize.Width;

      if (CellHeight <= 0) AND (ChildSize.Height > CellHeight) then
        CellHeight:=ChildSize.Height;
    end;
  end;

  if CellWidth < 0 then
    CellWidth:=0;

  if CellHeight < 0 then
    CellHeight:=0;

  VisibleIndex:=0;
  for I:=0 to ChildCount - 1 do
  begin
    if NOT Children[I].Visible then
      Continue;

    Row:=VisibleIndex DIV FColumns;
    Column:=VisibleIndex MOD FColumns;
    ChildBounds:=GuiRect(ClientRect.Left + (Column * (CellWidth + FColumnSpacing)),
      ClientRect.Top + (Row * (CellHeight + FRowSpacing)), CellWidth, CellHeight);
    GuiClampControlBounds(Children[I], ChildBounds);
    Children[I].Bounds:=ChildBounds;
    Inc(VisibleIndex);
  end;

  if FAutoSizeToContent then
  begin
    RowCount:=(VisibleIndex + FColumns - 1) DIV FColumns;
    NewBounds:=Bounds;

    if RowCount > 0 then
      NewBounds.Height:=Padding.Top + Padding.Bottom + (RowCount * CellHeight) + ((RowCount - 1) * FRowSpacing)
    else
      NewBounds.Height:=Padding.Top + Padding.Bottom;

    NewBounds.Width:=Padding.Left + Padding.Right + (FColumns * CellWidth) + ((FColumns - 1) * FColumnSpacing);
    Bounds:=NewBounds;
  end;
end;

procedure TGuiGridPanel.Add(AControl: TGuiControl);
begin
  inherited Add(AControl);
  InvalidateLayout;
end;

procedure TGuiGridPanel.Arrange(const ABounds: TGuiRect);
var
  I: Integer;
begin
  Bounds:=ABounds;
  ArrangeChildren;

  for I:=0 to ChildCount - 1 do
    Children[I].Arrange(Children[I].Bounds);

  CompleteArrange;
end;

constructor TGuiScrollBox.Create;
begin
  inherited Create;
  BackgroundColor:=GuiColor(0, 0, 0, 0);
  BorderColor:=GuiColor(0, 0, 0, 0);
  FScrollY:=0;
  FContentHeight:=0;
  FDraggingScrollBar:=False;
end;

procedure TGuiScrollBox.SetScrollY(AValue: TGuiFloat);
begin
  if AValue < 0 then
    AValue:=0;

  if AValue > MaxScrollY then
    AValue:=MaxScrollY;

  FScrollY:=AValue;
end;

procedure TGuiScrollBox.SetOverlayScrollBars(AValue: Boolean);
begin
  if OverlayScrollBars = AValue then Exit;
  inherited;
  FDraggingScrollBar:=False;
  FDraggingHorizontal:=False;
  RecalculateContentHeight;
end;

procedure TGuiScrollBox.SetScrollX(AValue: TGuiFloat);
begin
  FScrollX:=EnsureRange(AValue, 0, MaxScrollX);
end;

function TGuiScrollBox.GetMaxScrollX: TGuiFloat;
begin
  Result:=Max(0, FContentWidth - FViewportWidth);
end;

function TGuiScrollBox.HorizontalBarRect: TGuiRect;
var Rect: TGuiRect;
begin
  Rect:=AbsoluteBounds;
  Rect.Width:=FViewportWidth;
  if Style.ClassicEdges then
  begin
    Exit(GuiScrollTrackRect(GuiInflateRect(Rect, GuiBox(2)), goHorizontal, Max(8, Style.ScrollBarSize), 0, 0));
  end;
  Result:=GuiScrollTrackRect(Rect, goHorizontal, Max(8, Style.ScrollBarSize));
end;

function TGuiScrollBox.HorizontalThumbRect: TGuiRect;
var
  Rect: TGuiRect;
  Size: TGuiFloat;
begin
  Rect:=GuiScrollLane(HorizontalBarRect, Style.ClassicEdges, goHorizontal);
  Size:=GuiScrollThumbLength(FViewportWidth, FContentWidth, Rect.Width, 24);
  Result:=GuiRect(Rect.Left, Rect.Top, Size, Rect.Height);
  if MaxScrollX > 0 then Result.Left:=Result.Left + FScrollX / MaxScrollX * (Rect.Width - Size);
end;

function TGuiScrollBox.GetMaxScrollY: TGuiFloat;
begin
  Result:=FContentHeight - FViewportHeight;

  if Result < 0 then
    Result:=0;
end;

function TGuiScrollBox.GetScrollBarRect: TGuiRect;
var Rect: TGuiRect;
begin
  Rect:=AbsoluteBounds;
  Rect.Height:=FViewportHeight;
  if OverlayScrollBars AND (MaxScrollX > 0) then Rect.Height:=Max(0, Rect.Height - Max(8, Style.ScrollBarSize));
  if Style.ClassicEdges then
  begin
    Exit(GuiScrollTrackRect(GuiInflateRect(Rect, GuiBox(2)), goVertical, Max(8, Style.ScrollBarSize), 0, 0));
  end;
  Result:=GuiScrollTrackRect(Rect, goVertical, Max(8, Style.ScrollBarSize));
end;

function TGuiScrollBox.GetScrollThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(GetScrollBarRect, Style.ClassicEdges), FViewportHeight, FContentHeight, FScrollY);
end;

function TGuiScrollBox.ScrollFromThumbDelta(ADeltaY: TGuiFloat): TGuiFloat;
var
  Rect: TGuiRect;
  ThumbRect: TGuiRect;
  TrackHeight: TGuiFloat;
begin
  Result:=0;

  if MaxScrollY <= 0 then
    Exit;

  Rect:=GetScrollBarRect;
  ThumbRect:=GetScrollThumbRect;
  TrackHeight:=GuiScrollLane(Rect, Style.ClassicEdges).Height;
  Result:=GuiScrollOffsetFromThumbDelta(ADeltaY, TrackHeight, ThumbRect.Height, MaxScrollY);
end;

procedure TGuiScrollBox.RecalculateContentHeight;
var
  I, Pass: Integer;
  ChildBottom: TGuiFloat;
  BarSize: TGuiFloat;
begin
  FContentHeight:=0;
  FContentWidth:=0;

  for I:=0 to ChildCount - 1 do
  begin
    if NOT Children[I].Visible then Continue;
    FContentWidth:=Max(FContentWidth, Children[I].Bounds.Left + Children[I].Bounds.Width);
    ChildBottom:=Children[I].Bounds.Top + Children[I].Bounds.Height;
    if ChildBottom > FContentHeight then
      FContentHeight:=ChildBottom;
  end;

  FViewportWidth:=Max(0, Bounds.Width);
  FViewportHeight:=Max(0, Bounds.Height);
  BarSize:=Max(8, Style.ScrollBarSize);
  { A gutter on one axis can make the other axis overflow as well. }
  if NOT OverlayScrollBars then
    for Pass:=0 to 1 do
    begin
      if FContentHeight > FViewportHeight then FViewportWidth:=Max(0, Bounds.Width - BarSize);
      if FContentWidth > FViewportWidth then FViewportHeight:=Max(0, Bounds.Height - BarSize);
    end;
  SetScrollY(FScrollY);
  SetScrollX(FScrollX);
end;

function TGuiScrollBox.GetChildPaintOffset: TGuiPoint;
begin
  Result:=GuiPoint(-FScrollX, -FScrollY);
end;

procedure TGuiScrollBox.PaintSelf(ACanvas: TGuiCanvas);
begin
  ACanvas.DrawSurface(GuiColorDrawable(BackgroundColor), AbsoluteBounds, Style.CornerRadius);
end;

procedure TGuiScrollBox.Add(AControl: TGuiControl);
begin
  inherited Add(AControl);
  RecalculateContentHeight;
end;

procedure TGuiScrollBox.PrepareViewport(AWidth: TGuiFloat);
begin
end;

procedure TGuiScrollBox.Arrange(const ABounds: TGuiRect);
var
  View: TGuiSize;
  Pass: Integer;
  function HasAlignedChildren: Boolean;
  var I: Integer;
  begin
    for I:=0 to ChildCount - 1 do
      if Children[I].Visible AND (Children[I].Align <> gaNone) then Exit(True);
    Result:=False;
  end;
begin
  View:=GuiSize(ABounds.Width, ABounds.Height);
  { Measure with no gutters. Only fixed content should force the opposite bar.
    Reflow aligned children first on the overflowing axis, then on both if needed. }
  for Pass:=0 to 2 do
  begin
    PrepareViewport(Max(0, View.Width - Padding.Left - Padding.Right));
    ArrangeInViewport(ABounds, View);
    RecalculateContentHeight;
    if OverlayScrollBars OR ((FViewportWidth = View.Width) AND (FViewportHeight = View.Height)) OR NOT HasAlignedChildren then Break;
    if (FContentHeight > View.Height) AND (View.Width > FViewportWidth) then View.Width:=FViewportWidth
    else if (FContentWidth > View.Width) AND (View.Height > FViewportHeight) then View.Height:=FViewportHeight
    else Break;
  end;
end;

procedure TGuiScrollBox.Paint(ACanvas: TGuiCanvas);
var
  I: Integer;
  Rect: TGuiRect;
begin
  if NOT Visible then
    Exit;

  PaintFace(ACanvas);

  RecalculateContentHeight;
  Rect:=AbsoluteBounds;
  ACanvas.PushClipRect(GuiRect(Rect.Left, Rect.Top, FViewportWidth, FViewportHeight));
  try
    for I:=0 to ChildCount - 1 do
      Children[I].Paint(ACanvas);
  finally
    ACanvas.PopClipRect;
  end;

  if NOT OverlayScrollBars AND Style.ClassicEdges AND (MaxScrollX > 0) AND (MaxScrollY > 0) then
    ACanvas.FillRect(GuiRect(Rect.Left + FViewportWidth - 2, Rect.Top + FViewportHeight - 2,
      Rect.Width - FViewportWidth, Rect.Height - FViewportHeight), Style.ScrollThumbColor);
  if MaxScrollY > 0 then
    PaintScrollBar(ACanvas, GetScrollBarRect, GetScrollThumbRect, goVertical, FDraggingScrollBar, OverlayScrollBars);
  if MaxScrollX > 0 then
    PaintScrollBar(ACanvas, HorizontalBarRect, HorizontalThumbRect, goHorizontal, FDraggingHorizontal, OverlayScrollBars);
  { Children may touch the frame; keep the scroll area's outline continuous. }
  DrawControlBorder(ACanvas, Rect, BorderColor);
end;

procedure TGuiScrollBox.HandleEvent(var AEvent: TGuiEvent);
var
  ThumbRect: TGuiRect;
  ScrollBarRect: TGuiRect;
  OldX, OldY: TGuiFloat;
begin
  inherited HandleEvent(AEvent);
  if AEvent.Kind = gekCancel then
  begin
    FDraggingHorizontal:=False;
    FDraggingScrollBar:=False;
    Exit;
  end;
  RecalculateContentHeight;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND
    (MaxScrollX > 0) AND GuiRectContains(HorizontalBarRect, AEvent.Position) then
  begin
    ThumbRect:=HorizontalThumbRect;
    if Style.ClassicEdges AND NOT GuiRectContains(ThumbRect, AEvent.Position) then
    begin
      SetScrollX(FScrollX + GuiScrollStep(HorizontalBarRect, ThumbRect, AEvent.Position, 16, FViewportWidth, goHorizontal));
      AEvent.Handled:=True;
      Exit;
    end;
    if NOT GuiRectContains(ThumbRect, AEvent.Position) then
      SetScrollX(FScrollX + GuiScrollOffsetFromThumbDelta(AEvent.Position.X - ThumbRect.Left - ThumbRect.Width / 2,
        GuiScrollLane(HorizontalBarRect, Style.ClassicEdges, goHorizontal).Width, ThumbRect.Width, MaxScrollX));
    FDraggingHorizontal:=True;
    FDragStartX:=AEvent.Position.X;
    FDragStartScrollX:=FScrollX;
    AEvent.Handled:=True;
    Exit;
  end;
  if FDraggingHorizontal then
  begin
    if AEvent.Kind = gekMouseMove then
      SetScrollX(FDragStartScrollX + GuiScrollOffsetFromThumbDelta(AEvent.Position.X - FDragStartX,
        GuiScrollLane(HorizontalBarRect, Style.ClassicEdges, goHorizontal).Width, HorizontalThumbRect.Width, MaxScrollX));
    if AEvent.Kind = gekMouseUp then FDraggingHorizontal:=False;
    AEvent.Handled:=True;
    Exit;
  end;

  case AEvent.Kind of
    gekMouseWheel:
    begin
      OldX:=FScrollX;
      OldY:=FScrollY;
      SetScrollX(FScrollX - (AEvent.Delta.X * 42));
      if gemShift IN AEvent.Modifiers then
        SetScrollX(FScrollX - (AEvent.Delta.Y * 42))
      else
        SetScrollY(FScrollY - (AEvent.Delta.Y * 42));
      AEvent.Handled:=(OldX <> FScrollX) OR (OldY <> FScrollY);
    end;

    gekMouseDown:
    begin
      ScrollBarRect:=GetScrollBarRect;
      if (AEvent.Button = gmbLeft) AND (MaxScrollY > 0) AND GuiRectContains(ScrollBarRect, AEvent.Position) then
      begin
        ThumbRect:=GetScrollThumbRect;
        if Style.ClassicEdges AND NOT GuiRectContains(ThumbRect, AEvent.Position) then
        begin
          SetScrollY(FScrollY + GuiScrollStep(ScrollBarRect, ThumbRect, AEvent.Position, 16, FViewportHeight));
          AEvent.Handled:=True;
          Exit;
        end;
        if NOT GuiRectContains(ThumbRect, AEvent.Position) then
          SetScrollY(FScrollY + ScrollFromThumbDelta(AEvent.Position.Y - (ThumbRect.Top + (ThumbRect.Height / 2))));

        FDraggingScrollBar:=True;
        FDragStartY:=AEvent.Position.Y;
        FDragStartScrollY:=FScrollY;
        AEvent.Handled:=True;
      end;
    end;

    gekMouseMove:
    begin
      if FDraggingScrollBar then
      begin
        SetScrollY(FDragStartScrollY + ScrollFromThumbDelta(AEvent.Position.Y - FDragStartY));
        AEvent.Handled:=True;
      end;
    end;

    gekMouseUp:
    begin
      if FDraggingScrollBar then
      begin
        FDraggingScrollBar:=False;
        AEvent.Handled:=True;
      end;
    end;
  end;
end;

function TGuiScrollBox.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;

  if (NOT Visible) OR (NOT Enabled) then
    Exit;

  if NOT GuiRectContains(AbsoluteBounds, APoint) then
    Exit;
  RecalculateContentHeight;
  if (MaxScrollX > 0) AND GuiRectContains(HorizontalBarRect, APoint) then
  begin
    Result:=Self;
    Exit;
  end;

  if (MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint) then
  begin
    Result:=Self;
    Exit;
  end;

  if (APoint.X >= AbsoluteBounds.Left + FViewportWidth) OR
    (APoint.Y >= AbsoluteBounds.Top + FViewportHeight) then
  begin
    Result:=Self;
    Exit;
  end;

  Result:=inherited HitTest(APoint);
end;

constructor TGuiGroupBox.Create;
begin
  inherited Create;
  Padding:=GuiBoxLTRB(12, 24, 12, 12);
  ClipChildren:=True;
end;

procedure TGuiGroupBox.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  CaptionRect: TGuiRect;
  CaptionSize: TGuiSize;
begin
  Rect:=AbsoluteBounds;
  ACanvas.FillRect(Rect, Style.BackgroundColor);
  DrawControlBorder(ACanvas, GuiRect(Rect.Left, Rect.Top + 10, Rect.Width, Rect.Height - 10), Style.BorderColor);

  if Caption <> '' then
  begin
    CaptionSize:=ACanvas.MeasureText(Caption);
    CaptionRect:=GuiRect(Rect.Left + 10, Rect.Top, CaptionSize.Width + 16, 22);
    ACanvas.FillRect(CaptionRect, Style.BackgroundColor);
    DrawControlText(ACanvas, Caption, GuiInflateRect(CaptionRect, GuiBoxLTRB(8, 0, 8, 0)), Style.TextColor, ghtaLeft, gvtaCenter);
  end;
end;

procedure TGuiTransparentPanel.PaintSelf(ACanvas: TGuiCanvas);
begin
end;

procedure TGuiTransparentStackPanel.PaintSelf(ACanvas: TGuiCanvas);
begin
end;

constructor TGuiExpander.Create;
begin
  inherited Create;
  CanFocus:=True;
  TabStop:=True;
  AutoSize:=True;
  ClipChildren:=True;
  FExpanded:=True;
  FProgress:=1;
  FHeaderHeight:=32;
  FContentHeight:=-1;
  FAnimationDuration:=160;
  Bounds:=GuiRect(0, 0, 240, FHeaderHeight);
  CreateHeaderActions;
  CreateContent;
end;

procedure TGuiExpander.CreateHeaderActions;
begin
  FHeaderActions:=TGuiTransparentStackPanel.Create;
  inherited Add(FHeaderActions);
  FHeaderActions.Orientation:=goHorizontal;
  FHeaderActions.Spacing:=4;
  FHeaderActions.AutoSizeToContent:=False;
  FHeaderActions.ClipChildren:=True;
  FHeaderActions.SendToBack;
end;

procedure TGuiExpander.CreateContent;
begin
  FContent:=TGuiTransparentPanel.Create;
  inherited Add(FContent);
  FContent.ClipChildren:=True;
  SyncContent;
end;

destructor TGuiExpander.Destroy;
begin
  FDestroying:=True;
  inherited;
end;

procedure TGuiExpander.Add(AControl: TGuiControl);
begin
  FContent.Add(AControl);
end;

procedure TGuiExpander.Remove(AControl: TGuiControl);
begin
  if NOT Assigned(AControl) then Exit;
  if FDestroying then inherited Remove(AControl)
  else if AControl.Parent = FContent then FContent.Remove(AControl)
  else if AControl.Parent = FHeaderActions then FHeaderActions.Remove(AControl)
  else if AControl.Parent = Self then
  begin
    { Detaching one of the public panels must not leave a dangling reference. }
    inherited Remove(AControl);
    if AControl = FContent then CreateContent
    else if AControl = FHeaderActions then CreateHeaderActions;
  end;
end;

procedure TGuiExpander.Clear;
begin
  if FDestroying then inherited Clear
  else
  begin
    FContent.Clear;
    FHeaderActions.Clear;
  end;
end;

procedure TGuiExpander.SetHeaderHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue <= 0) then
    raise EArgumentException.Create('Expander header height must be positive');
  if AValue = FHeaderHeight then Exit;
  FHeaderHeight:=AValue;
  InvalidateLayout;
end;

procedure TGuiExpander.SetContentHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR ((AValue < 0) AND (AValue <> -1)) then
    raise EArgumentException.Create('Expander content height must be nonnegative or -1 for automatic sizing');
  if AValue = FContentHeight then Exit;
  FContentHeight:=AValue;
  InvalidateLayout;
end;

function TGuiExpander.FullContentHeight(AWidth: TGuiFloat): TGuiFloat;
var
  I: Integer;
  Child: TGuiControl;
  Size: TGuiSize;
  Docked: TGuiFloat;
begin
  if FContentHeight >= 0 then Exit(FContentHeight);
  Result:=0;
  Docked:=FContent.Padding.Top;
  for I:=0 to FContent.ChildCount - 1 do
  begin
    Child:=FContent.Children[I];
    if NOT Child.Visible then Continue;
    Size:=GuiSize(Child.Bounds.Width, Child.Bounds.Height);
    if Child.AutoSize then Child.Measure(GuiSize(AWidth, 0), Size);
    if Child.Align IN [gaTop, gaBottom] then
      Docked:=Docked + Child.Margin.Top + Size.Height + Child.Margin.Bottom
    else
      Result:=Max(Result, Child.Bounds.Top + Size.Height + Child.Margin.Bottom);
  end;
  Result:=Max(Result, Docked) + FContent.Padding.Bottom;
end;

function TGuiExpander.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

procedure TGuiExpander.SyncContent;
begin
  FContent.Visible:=FExpanded OR FAnimating;
  FContent.Enabled:=FExpanded AND NOT FAnimating;
  InvalidateLayout;
end;

procedure TGuiExpander.UpdateAnimation;
var
  NowValue: UInt64;
  Fraction: Double;
begin
  if NOT FAnimating then Exit;
  NowValue:=AnimationTime;
  Fraction:=1;
  if FAnimated AND (NowValue >= FStartTime) then
    Fraction:=Min(1.0, (NowValue - FStartTime) / FAnimationDuration);
  if Fraction >= 1 then
  begin
    FProgress:=Ord(FExpanded);
    FAnimating:=False;
    SyncContent;
  end
  else
  begin
    Fraction:=Fraction * Fraction * (3 - 2 * Fraction);
    FProgress:=FStartProgress + (Ord(FExpanded) - FStartProgress) * Fraction;
  end;
end;

procedure TGuiExpander.SetAnimationDuration(AValue: Cardinal);
begin
  if AValue = 0 then raise EArgumentException.Create('Expander animation duration must be positive');
  FAnimationDuration:=AValue;
end;

procedure TGuiExpander.SetAnimated(AValue: Boolean);
begin
  FAnimated:=AValue;
  if NOT AValue then UpdateAnimation;
end;

procedure TGuiExpander.SetExpanded(AValue: Boolean);
var
  Guard: TControlGuard;
begin
  if FExpanded = AValue then Exit;
  UpdateAnimation;
  FExpanded:=AValue;
  FAnimating:=FAnimated AND Visible AND (FProgress <> Ord(AValue));
  if FAnimating then
  begin
    FStartProgress:=FProgress;
    FStartTime:=AnimationTime;
  end
  else FProgress:=Ord(AValue);
  SyncContent;

  BeginGuard(Guard);
  try
    if NOT AValue then
    begin
      FContent.ClosePopups(nil);
      if NOT Guard.Alive then Exit;
      if Assigned(Context) AND Context.ControlContains(FContent, Context.PressedControl) then
      begin
        Context.CancelInput;
        if NOT Guard.Alive then Exit;
        if Assigned(Context) then Context.SetFocus(Self);
      end
      else if Assigned(Context) AND Context.ControlContains(FContent, Context.FocusedControl) then
      begin
        if NOT Context.SetFocus(Self) then Context.RestoreFocus;
      end;
    end;
    if Guard.Alive AND Assigned(FOnChange) then FOnChange(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiExpander.Toggle;
begin
  Expanded:=NOT Expanded;
end;

procedure TGuiExpander.DoClick;
var
  Guard: TControlGuard;
begin
  if NOT Enabled then Exit;
  BeginGuard(Guard);
  try
    Toggle;
    if Guard.Alive then inherited DoClick;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiExpander.HandleEvent(var AEvent: TGuiEvent);
begin
  if Enabled AND (AEvent.Kind = gekKeyDown) then
  begin
    case AEvent.KeyCode of
      $40000050, $4000004F, 13, 32:
      begin
        AEvent.Handled:=True;
        if AEvent.KeyRepeat then Exit;
        case AEvent.KeyCode of
          $40000050: Expanded:=False;
          $4000004F: Expanded:=True;
          else PerformClick;
        end;
        Exit;
      end;
    end;
  end;
  inherited;
end;

function TGuiExpander.LayoutDirty: Boolean;
var
  Ancestor: TGuiControl;
begin
  Result:=inherited LayoutDirty;
  if Result OR NOT FAnimating then Exit;
  { A hidden page will measure the elapsed transition when it becomes visible. }
  Ancestor:=Self;
  while Assigned(Ancestor) do
  begin
    if NOT Ancestor.Visible then Exit;
    Ancestor:=Ancestor.Parent;
  end;
  Result:=True;
end;

procedure TGuiExpander.Measure(const AAvailableSize: TGuiSize; out ADesiredSize: TGuiSize);
var
  R: TGuiRect;
begin
  UpdateAnimation;
  R:=Bounds;
  R.Height:=FHeaderHeight;
  if FProgress > 0 then R.Height:=R.Height + Round(FullContentHeight(AAvailableSize.Width) * FProgress);
  GuiClampControlBounds(Self, R);
  ADesiredSize:=GuiSize(R.Width, R.Height);
end;

procedure TGuiExpander.Arrange(const ABounds: TGuiRect);
var
  Size: TGuiSize;
  W, H: TGuiFloat;
begin
  if NOT AutoSize OR (Align IN [gaClient, gaLeft, gaRight]) then UpdateAnimation;
  Bounds:=ABounds;
  FHeaderActions.Measure(GuiSize(ABounds.Width, FHeaderHeight), Size);
  W:=Min(Size.Width, Max(0, ABounds.Width - 32));
  H:=Min(Size.Height, FHeaderHeight);
  FHeaderActions.Arrange(GuiRect(Max(0, ABounds.Width - W - 8), Round((FHeaderHeight - H) / 2), W, H));
  { Keep the body at full size while the outer clip reveals it. }
  H:=FullContentHeight(ABounds.Width);
  if NOT AutoSize OR (Align IN [gaClient, gaLeft, gaRight]) then H:=Round(H * FProgress);
  FContent.Arrange(GuiRect(0, FHeaderHeight, ABounds.Width, H));
  CompleteArrange;
end;

function TGuiExpander.HeaderRect: TGuiRect;
begin
  Result:=AbsoluteBounds;
  Result.Height:=Min(Result.Height, FHeaderHeight);
end;

function TGuiExpander.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited HitTest(APoint);
  if (Result = Self) AND NOT GuiRectContains(HeaderRect, APoint) then Result:=nil;
end;

procedure TGuiExpander.PaintSelf(ACanvas: TGuiCanvas);
var
  R, TextRect: TGuiRect;
  States: TGuiControlVisualStates;
  Ink: TGuiColor;
  X, Y, C, S: TGuiFloat;
begin
  R:=HeaderRect;
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  States:=[gcvsNormal];
  if NOT Enabled then Include(States, gcvsDisabled)
  else if Hovered then
  begin
    Include(States, gcvsHovered);
    if Pressed then Include(States, gcvsPressed);
  end;
  ACanvas.PushClipRect(R);
  try
    ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), R, 0);
    ACanvas.FillRect(GuiRect(R.Left, R.Top, R.Width, 1), Style.BorderColor);
    if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
    Ink:=GuiResolveTextColor(Style, States);
    TextRect:=GuiInflateRect(R, GuiBoxLTRB(28, 0, FHeaderActions.Bounds.Width + 12, 0));
    if TextRect.Width > 0 then
    begin
      ACanvas.PushClipRect(TextRect);
      try
        DrawControlText(ACanvas, Caption, TextRect, Ink, TextHorizontalAlign, gvtaCenter);
      finally
        ACanvas.PopClipRect;
      end;
    end;
    X:=R.Left + 14;
    Y:=R.Top + R.Height / 2;
    S:=Sin(FProgress * Pi / 2);
    C:=Cos(FProgress * Pi / 2);
    Ink:=GuiMixColor(Ink, Style.DisabledTextColor, 0.4);
    ACanvas.DrawLine(GuiPoint(X - 2 * C + 4 * S, Y - 2 * S - 4 * C), GuiPoint(X + 2 * C, Y + 2 * S), 1.5, Ink);
    ACanvas.DrawLine(GuiPoint(X + 2 * C, Y + 2 * S), GuiPoint(X - 2 * C - 4 * S, Y - 2 * S + 4 * C), 1.5, Ink);
  finally
    ACanvas.PopClipRect;
  end;
end;

constructor TGuiSplitter.Create;
begin
  inherited Create;
  FOrientation:=goVertical;
  FTargetControl:=nil;
  FMinTargetSize:=60;
  FDelta:=0;
  CanFocus:=False;
  TabStop:=False;
  ShowFocus:=False;
end;

procedure TGuiSplitter.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  GripRect: TGuiRect;
begin
  Rect:=AbsoluteBounds;
  ACanvas.FillRect(Rect, Style.BackgroundColor);

  if FOrientation = goVertical then
    GripRect:=GuiRect(Rect.Left + (Rect.Width / 2) - 1, Rect.Top + 8, 2, Rect.Height - 16)
  else
    GripRect:=GuiRect(Rect.Left + 8, Rect.Top + (Rect.Height / 2) - 1, Rect.Width - 16, 2);

  ACanvas.FillRect(GripRect, Style.BorderColor);
end;

procedure TGuiSplitter.HandleEvent(var AEvent: TGuiEvent);
var
  TargetBounds: TGuiRect;
  SplitterBounds: TGuiRect;
begin
  inherited HandleEvent(AEvent);

  case AEvent.Kind of
    gekMouseDown:
    begin
      FLastMousePosition:=AEvent.Position;
      AEvent.Handled:=True;
    end;

    gekMouseMove:
    begin
      if Pressed then
      begin
        if FOrientation = goVertical then
          FDelta:=AEvent.Position.X - FLastMousePosition.X
        else
          FDelta:=AEvent.Position.Y - FLastMousePosition.Y;

        if Assigned(FTargetControl) then
        begin
          TargetBounds:=FTargetControl.Bounds;
          SplitterBounds:=Bounds;

          if FOrientation = goVertical then
          begin
            if TargetBounds.Width + FDelta < FMinTargetSize then
              FDelta:=FMinTargetSize - TargetBounds.Width;

            TargetBounds.Width:=TargetBounds.Width + FDelta;
            SplitterBounds.Left:=SplitterBounds.Left + FDelta;
          end else
          begin
            if TargetBounds.Height + FDelta < FMinTargetSize then
              FDelta:=FMinTargetSize - TargetBounds.Height;

            TargetBounds.Height:=TargetBounds.Height + FDelta;
            SplitterBounds.Top:=SplitterBounds.Top + FDelta;
          end;

          FTargetControl.Bounds:=TargetBounds;
          Bounds:=SplitterBounds;
        end;

        FLastMousePosition:=AEvent.Position;

        if Assigned(FOnMoved) then
          FOnMoved(Self);

        AEvent.Handled:=True;
      end;
    end;
  end;
end;

function TGuiSplitter.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited MouseCursorAt(APoint);
  if NOT Enabled OR (Cursor <> gmcAuto) then
    Exit;
  if Orientation = goVertical then
    Result:=gmcSizeWE
  else
    Result:=gmcSizeNS;
end;

end.
