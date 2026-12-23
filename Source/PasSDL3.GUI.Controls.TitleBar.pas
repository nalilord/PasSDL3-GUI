unit PasSDL3.GUI.Controls.TitleBar;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Bars, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Menus, PasSDL3.GUI.Controls.Images;

type
  TGuiTitlePart = (gtpClient, gtpDrag, gtpMinimize, gtpMaximize, gtpClose);
  TGuiTitleCommand = procedure(APart: TGuiTitlePart) of object;

  { Shows a logo, the caption, tools, a search field and your own controls.
    Children aligned left follow the caption, those aligned right end before the
    window buttons, both in the order they were added. One aligned client takes
    the space between. Children without alignment keep their bounds. }
  TGuiTitleBar = class(TGuiControl)
  private type
    { Narrow windows squeeze children, so their own size is kept here. }
    TSlot = record
    private
      FControl: TGuiControl;
      FWidth, FHeight, FGivenWidth, FGivenHeight: TGuiFloat;
    end;
  private
    FIcon: TGuiDrawable;
    FIconSize: TGuiFloat;
    FCaptionFontName: String;
    FShowTitle, FCenterCaption, FShowLogo: Boolean;
    FSlots: array of TSlot;
    FCaptionWidth: TGuiFloat;
    FLogoBounds, FCaptionBounds: TGuiRect;
    FOnRelease: TNotifyEvent;
    FAppInitial: String;
    FShowInitial: Boolean;
    FQuickAccess: TGuiIconToolBar;
    FSearch: TGuiEdit;
    FSearchButton: TGuiToolButton;
    FTrailing: TGuiIconToolBar;
    FPartBounds: array[gtpDrag..gtpClose] of TGuiRect;
    FNativeInset: TGuiFloat;
    FActive, FShowSearch, FSearchExpanded, FShowButtons, FMaximized, FResizable: Boolean;
    FHidden: array[gtpMinimize..gtpClose] of Boolean;
    FPressed, FNativeHot: TGuiTitlePart;
    FOnCommand: TGuiTitleCommand;
    procedure SetAppInitial(const AValue: String);
    procedure ToggleSearch(Sender: TGuiControl);
    procedure SetShowSearch(AValue: Boolean);
    procedure SetIcon(const AValue: TGuiDrawable);
    procedure SetIconSize(AValue: TGuiFloat);
    procedure SetShowTitle(AValue: Boolean);
    procedure SetCenterCaption(AValue: Boolean);
    function LogoWidth(AHeight: TGuiFloat): TGuiFloat;
    procedure UpdateSlots;
    function SlotWidth(AIndex: Integer): TGuiFloat;
    procedure PlaceSlot(AIndex: Integer; ALeft, AWidth, ATop, AHeight: TGuiFloat);
    procedure MeasureContent(ACanvas: TGuiCanvas);
    procedure DrawCaption(ACanvas: TGuiCanvas; const AColor: TGuiColor);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoMouseDown(const AEvent: TGuiEvent); override;
    procedure DoMouseUp(const AEvent: TGuiEvent); override;
  public
    function IsTopBar: Boolean; override;
    constructor Create; override;
    destructor Destroy; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure FocusSearch;
    procedure DismissPopups;
    procedure ConfigureFrame(AShowButtons, AResizable: Boolean; ANativeInset: TGuiFloat);
    { Which of the window buttons a custom frame has. }
    procedure ShowParts(AMinimize, AMaximize, AClose: Boolean);
    function PartAt(const APoint: TGuiPoint): TGuiTitlePart;
    function PartBounds(APart: TGuiTitlePart): TGuiRect;
    { A logo before the caption. It replaces the initial and keeps its proportions. }
    property Icon: TGuiDrawable read FIcon write SetIcon;
    { The height of the logo. }
    property IconSize: TGuiFloat read FIconSize write SetIconSize;
    property CaptionFontName: String read FCaptionFontName write FCaptionFontName;
    { Centers the caption between the controls. Otherwise it follows the logo. }
    property CenterCaption: Boolean read FCenterCaption write SetCenterCaption;
    { Logo and caption. Hide them below a system title bar that shows the same. }
    property ShowTitle: Boolean read FShowTitle write SetShowTitle;
    { Called before the bar goes away. The application window uses it. }
    property OnRelease: TNotifyEvent read FOnRelease write FOnRelease;
    property AppInitial: String read FAppInitial write SetAppInitial;
    property QuickAccess: TGuiIconToolBar read FQuickAccess;
    property Trailing: TGuiIconToolBar read FTrailing;
    property Search: TGuiEdit read FSearch;
    property ShowSearch: Boolean read FShowSearch write SetShowSearch;
    property Active: Boolean read FActive write FActive;
    property Maximized: Boolean read FMaximized write FMaximized;
    property NativeHot: TGuiTitlePart read FNativeHot write FNativeHot;
    property OnCommand: TGuiTitleCommand read FOnCommand write FOnCommand;
  end;

implementation

uses
  PasSDL3.GUI.Classic;

type
  TTitleSearch = class(TGuiEdit)
  protected
    function TextRect: TGuiRect; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

function TTitleSearch.TextRect: TGuiRect;
begin
  Result:=inherited TextRect;
  if AbsoluteBounds.Width < 80 then Exit;
  Result.Left:=Result.Left + 22;
  Result.Width:=Max(0, Result.Width - 22);
end;

procedure TTitleSearch.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
begin
  inherited;
  R:=AbsoluteBounds;
  if R.Width >= 80 then
    GuiDrawToolGlyph(ACanvas, gtgSearch, GuiRect(R.Left + 10, R.Top + (R.Height - 14) / 2, 14, 14), Style.DisabledTextColor);
end;

procedure TGuiTitleBar.SetAppInitial(const AValue: String);
begin
  if FAppInitial = AValue then Exit;
  FAppInitial:=AValue;
  InvalidateLayout;
end;

function TGuiTitleBar.IsTopBar: Boolean;
begin
  Result:=Align = gaTop;
end;

constructor TGuiTitleBar.Create;
begin
  inherited;
  Align:=gaTop;
  Bounds:=GuiRect(0, 0, 800, 46);
  StyleClass:='Window';
  FActive:=True;
  FIcon:=GuiEmptyDrawable;
  FIconSize:=24;
  FShowTitle:=True;
  FResizable:=True;
  FQuickAccess:=TGuiIconToolBar.Create;
  Add(FQuickAccess);
  FQuickAccess.StyleClass:='Window';
  FTrailing:=TGuiIconToolBar.Create;
  Add(FTrailing);
  FTrailing.StyleClass:='Window';
  FSearch:=TTitleSearch.Create;
  Add(FSearch);
  FSearch.Placeholder:='Search';
  FSearchButton:=TGuiToolButton.Create;
  Add(FSearchButton);
  FSearchButton.Glyph:=gtgSearch;
  FSearchButton.Hint:='Search';
  FSearchButton.OnClick:=ToggleSearch;
end;

destructor TGuiTitleBar.Destroy;
begin
  if Assigned(FOnRelease) then FOnRelease(Self);
  inherited;
end;

procedure TGuiTitleBar.SetIcon(const AValue: TGuiDrawable);
begin
  FIcon:=AValue;
  InvalidateLayout;
end;

procedure TGuiTitleBar.SetIconSize(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) then Exit;
  FIconSize:=Max(8, AValue);
  InvalidateLayout;
end;

procedure TGuiTitleBar.SetShowTitle(AValue: Boolean);
begin
  if FShowTitle = AValue then Exit;
  FShowTitle:=AValue;
  InvalidateLayout;
end;

procedure TGuiTitleBar.SetCenterCaption(AValue: Boolean);
begin
  if FCenterCaption = AValue then Exit;
  FCenterCaption:=AValue;
  InvalidateLayout;
end;

function TGuiTitleBar.LogoWidth(AHeight: TGuiFloat): TGuiFloat;
begin
  Result:=AHeight;
  if (FIcon.Kind = gdkImage) AND (FIcon.SourceRect.Width > 0) AND (FIcon.SourceRect.Height > 0) then
    Result:=AHeight * FIcon.SourceRect.Width / FIcon.SourceRect.Height;
end;

procedure TGuiTitleBar.UpdateSlots;
var
  Old: array of TSlot;
  I, J, Count: Integer;
  Child: TGuiControl;
  Slot: TSlot;
  Size: TGuiSize;
begin
  SetLength(Old, Length(FSlots));
  for I:=0 to High(FSlots) do Old[I]:=FSlots[I];
  SetLength(FSlots, ChildCount);
  Count:=0;
  for I:=0 to ChildCount - 1 do
  begin
    Child:=Children[I];
    if (Child = FQuickAccess) OR (Child = FTrailing) OR (Child = FSearch) OR (Child = FSearchButton) OR NOT Child.Visible then Continue;
    Slot.FControl:=Child;
    Slot.FWidth:=Child.Bounds.Width;
    Slot.FHeight:=Child.Bounds.Height;
    Slot.FGivenWidth:=-1;
    Slot.FGivenHeight:=-1;
    for J:=0 to High(Old) do
      if Old[J].FControl = Child then
      begin
        { A size other than the one given here was set by the application. }
        if Child.Bounds.Width = Old[J].FGivenWidth then Slot.FWidth:=Old[J].FWidth;
        if Child.Bounds.Height = Old[J].FGivenHeight then Slot.FHeight:=Old[J].FHeight;
      end;
    { The width of a menu depends on its font and follows while painting. }
    if Child.AutoSize AND NOT (Child IS TGuiMenuBar) AND NOT (Child IS TGuiIconToolBar) then
    begin
      Child.Measure(GuiSize(Bounds.Width, Bounds.Height), Size);
      Slot.FWidth:=Size.Width;
      Slot.FHeight:=Size.Height;
    end;
    FSlots[Count]:=Slot;
    Inc(Count);
  end;
  SetLength(FSlots, Count);
end;

function TGuiTitleBar.SlotWidth(AIndex: Integer): TGuiFloat;
begin
  Result:=FSlots[AIndex].FWidth + FSlots[AIndex].FControl.Margin.Left + FSlots[AIndex].FControl.Margin.Right;
end;

procedure TGuiTitleBar.PlaceSlot(AIndex: Integer; ALeft, AWidth, ATop, AHeight: TGuiFloat);
var
  Child: TGuiControl;
  Width, Height: TGuiFloat;
begin
  Child:=FSlots[AIndex].FControl;
  Width:=AWidth - Child.Margin.Left - Child.Margin.Right;
  Height:=Min(FSlots[AIndex].FHeight, AHeight);
  if (Width < 16) OR (Height <= 0) then
  begin
    Width:=0;
    Height:=0;
  end;
  FSlots[AIndex].FGivenWidth:=Width;
  FSlots[AIndex].FGivenHeight:=Height;
  Child.Arrange(GuiRect(ALeft + Child.Margin.Left, ATop + (AHeight - Height) / 2, Width, Height));
end;

procedure TGuiTitleBar.MeasureContent(ACanvas: TGuiCanvas);
var
  I: Integer;
  Width: TGuiFloat;
  SavedFont: String;
  Changed: Boolean;
begin
  SavedFont:=ACanvas.FontName;
  try
    ACanvas.FontName:=FontName;
    if FCaptionFontName <> '' then ACanvas.FontName:=FCaptionFontName;
    Width:=Ceil(ACanvas.MeasureText(Caption).Width);
  finally
    ACanvas.FontName:=SavedFont;
  end;
  Changed:=Width <> FCaptionWidth;
  FCaptionWidth:=Width;
  for I:=0 to High(FSlots) do
    if FSlots[I].FControl.AutoSize AND (FSlots[I].FControl IS TGuiMenuBar) then
    begin
      Width:=TGuiMenuBar(FSlots[I].FControl).FitItems(ACanvas);
      Changed:=Changed OR (Width <> FSlots[I].FWidth);
      FSlots[I].FWidth:=Width;
    end;
  if Changed AND ((Length(FSlots) > 0) OR FCenterCaption) then Arrange(Bounds);
end;

procedure TGuiTitleBar.SetShowSearch(AValue: Boolean);
begin
  FShowSearch:=AValue;
  FSearchExpanded:=False;
  InvalidateLayout;
end;

procedure TGuiTitleBar.DismissPopups;
begin
  if Assigned(Context) then Context.ClosePopups(nil);
end;

procedure TGuiTitleBar.FocusSearch;
begin
  ShowSearch:=True;
  FSearchExpanded:=True;
  FSearch.Visible:=True;
  if Assigned(Context) then Context.SetFocus(FSearch);
end;

procedure TGuiTitleBar.ToggleSearch(Sender: TGuiControl);
begin
  FSearchExpanded:=NOT FSearchExpanded;
  InvalidateLayout;
  if Assigned(Context) then
  begin
    FSearch.Visible:=FSearchExpanded;
    if FSearchExpanded then Context.SetFocus(FSearch) else Context.SetFocus(FSearchButton);
  end;
end;

procedure TGuiTitleBar.ConfigureFrame(AShowButtons, AResizable: Boolean; ANativeInset: TGuiFloat);
begin
  ANativeInset:=Max(0, ANativeInset);
  if (FShowButtons = AShowButtons) AND (FResizable = AResizable) AND (FNativeInset = ANativeInset) then Exit;
  FShowButtons:=AShowButtons;
  FResizable:=AResizable;
  FNativeInset:=ANativeInset;
  InvalidateLayout;
end;

procedure TGuiTitleBar.Arrange(const ABounds: TGuiRect);
var
  X, Limit, H, ToolY, ToolHeight, SearchWidth, Leading, TrailingWidth, ButtonWidth: TGuiFloat;
  CaptionRect, Button: TGuiRect;
  Index: Integer;
  Part: TGuiTitlePart;
  Small, HasLeft: Boolean;
  Content, Wide, Room: TGuiFloat;
const
  GAP = 8;
  DRAG_SPACE = 40;
  function ToolWidth(ABar: TGuiIconToolBar; AMax: TGuiFloat): TGuiFloat;
  var
    I, Count: Integer;
  begin
    Count:=0;
    for I:=0 to ABar.ChildCount - 1 do
      if (ABar.Children[I] IS TGuiToolButton) AND
        (ABar.Children[I].Visible OR TGuiToolButton(ABar.Children[I]).Overflowed) then Inc(Count);
    if Count = 0 then Exit(0);
    Result:=Min(Max(32, AMax), Count * 30 + 2);
  end;
begin
  Bounds:=ABounds;
  UpdateSlots;
  Content:=0;
  HasLeft:=False;
  for Index:=0 to High(FSlots) do
  begin
    if FSlots[Index].FControl.AutoSize AND (FSlots[Index].FControl IS TGuiIconToolBar) then
      FSlots[Index].FWidth:=ToolWidth(TGuiIconToolBar(FSlots[Index].FControl), ABounds.Width);
    if FSlots[Index].FControl.Align IN [gaLeft, gaRight] then Content:=Content + SlotWidth(Index) + GAP;
    HasLeft:=HasLeft OR (FSlots[Index].FControl.Align = gaLeft);
  end;
  H:=ABounds.Height;
  Limit:=Max(0, ABounds.Width - FNativeInset);
  ToolHeight:=32;
  ToolY:=(H - ToolHeight) / 2;
  ButtonWidth:=Min(46, Limit / 3);
  CaptionRect:=GuiClassicCaptionRect(GuiRect(0, 0, Limit, H), GuiClassicTitleHeight);
  Index:=0;
  for Part:=gtpClose downto gtpMinimize do
  begin
    FPartBounds[Part]:=GuiRect(0, 0, 0, 0);
    if NOT FShowButtons OR FHidden[Part] OR ((Part = gtpMaximize) AND NOT FResizable) then Continue;
    if Style.ClassicEdges then
    begin
      Button:=GuiClassicButtonRect(CaptionRect, Index, True);
      Inc(Index);
      Limit:=Min(Limit, Button.Left);
      FPartBounds[Part]:=Button;
    end else
    begin
      Limit:=Limit - ButtonWidth;
      FPartBounds[Part]:=GuiRect(Limit, 0, ButtonWidth, H);
    end;
  end;
  X:=8;
  if Style.ClassicEdges then
  begin
    { Keep the tools on the button face below the caption. }
    FShowLogo:=FShowTitle AND (FIcon.Kind <> gdkNone) AND (Limit >= 48) AND (CaptionRect.Height >= 16);
    FLogoBounds:=GuiRect(CaptionRect.Left + 2, CaptionRect.Top + (CaptionRect.Height - 16) / 2, Min(LogoWidth(16), Limit / 3), 16);
    FShowInitial:=NOT FShowLogo AND FShowTitle AND (FAppInitial <> '') AND (Limit >= 48) AND (CaptionRect.Height >= 16);
    if FShowLogo then X:=FLogoBounds.Left + FLogoBounds.Width + 4
    else if FShowInitial then X:=22 else X:=6;
    FPartBounds[gtpDrag]:=GuiRect(X, CaptionRect.Top, Max(0, Limit - X - 3), CaptionRect.Height);
    FCaptionBounds:=FPartBounds[gtpDrag];
    X:=4;
    Limit:=Max(0, ABounds.Width - FNativeInset - 4);
    ToolY:=GuiClassicTitleHeight - 1;
    ToolHeight:=EnsureRange(H - ToolY - 2, 0, 32);
  end else
  begin
    Limit:=Max(0, Limit - 8);
    FShowLogo:=FShowTitle AND (FIcon.Kind <> gdkNone) AND (Limit > 160);
    FShowInitial:=NOT FShowLogo AND FShowTitle AND (FAppInitial <> '') AND (Limit > 240) AND (H >= 28);
    if FShowInitial then X:=44;
    if FShowLogo then
    begin
      Wide:=Min(FIconSize, Max(8, H - 8));
      FLogoBounds:=GuiRect(12, Floor((H - Wide) / 2), LogoWidth(Wide), Wide);
      if FLogoBounds.Width > Limit / 3 then
      begin
        { A wide wordmark gets smaller instead of losing its shape. }
        Wide:=Limit / 3 / FLogoBounds.Width;
        FLogoBounds:=GuiRect(12, (H - FLogoBounds.Height * Wide) / 2, FLogoBounds.Width * Wide, FLogoBounds.Height * Wide);
      end;
      X:=FLogoBounds.Left + FLogoBounds.Width + 6;
    end;
  end;
  Leading:=ToolWidth(FQuickAccess, Limit * 0.22);
  TrailingWidth:=ToolWidth(FTrailing, Limit * 0.18);
  if HasLeft AND FShowTitle AND NOT FCenterCaption AND NOT Style.ClassicEdges then Content:=Content + FCaptionWidth + 16;
  Small:=Limit - X - Leading - TrailingWidth - Content < 344;
  if NOT Small then FSearchExpanded:=False;
  if Small AND FSearch.Focused AND FShowSearch then FSearchExpanded:=True;
  if FSearchExpanded then
  begin
    X:=8;
    if NOT Style.ClassicEdges then
    begin
      FShowInitial:=False;
      FShowLogo:=False;
    end;
    Leading:=0;
    TrailingWidth:=0;
  end;
  if ToolHeight < 16 then
  begin
    Leading:=0;
    TrailingWidth:=0;
  end;
  FQuickAccess.Visible:=Leading > 0;
  FTrailing.Visible:=TrailingWidth > 0;
  FQuickAccess.Arrange(GuiRect(X, ToolY, Leading, ToolHeight));
  if Leading > 0 then X:=X + Leading + 10;
  FTrailing.Arrange(GuiRect(Limit - TrailingWidth, ToolY, TrailingWidth, ToolHeight));
  if TrailingWidth > 0 then Limit:=Limit - TrailingWidth - 8;
  Room:=0;
  if NOT FSearchExpanded AND (ToolHeight >= 16) then Room:=Max(0, Limit - X - DRAG_SPACE);
  { The left side comes first, then the right side, then the caption. }
  Content:=0;
  for Index:=0 to High(FSlots) do
    if FSlots[Index].FControl.Align = gaLeft then Content:=Content + SlotWidth(Index) + GAP;
  Content:=Min(Content, Room);
  Room:=Room - Content;
  for Index:=High(FSlots) downto 0 do
    if FSlots[Index].FControl.Align = gaRight then
    begin
      Wide:=SlotWidth(Index);
      if Wide + GAP <= Room then
      begin
        Limit:=Limit - Wide;
        Room:=Room - Wide - GAP;
        PlaceSlot(Index, Limit, Wide, ToolY, ToolHeight);
        Limit:=Limit - GAP;
      end else
        PlaceSlot(Index, Limit, 0, ToolY, ToolHeight);
    end;
  if HasLeft AND NOT Style.ClassicEdges then
  begin
    FCaptionBounds:=GuiRect(X + 4, 0, 0, H);
    if FShowTitle AND NOT FCenterCaption AND (Caption <> '') then
    begin
      Wide:=Min(FCaptionWidth, Room - 16);
      if Wide >= Min(FCaptionWidth, 40) then
      begin
        FCaptionBounds.Width:=Max(0, Wide);
        X:=X + FCaptionBounds.Width + 16;
      end;
    end;
  end;
  for Index:=0 to High(FSlots) do
    if FSlots[Index].FControl.Align = gaLeft then
    begin
      Wide:=Min(SlotWidth(Index), Content);
      PlaceSlot(Index, X, Wide, ToolY, ToolHeight);
      Wide:=Min(Wide + GAP, Content);
      Content:=Content - Wide;
      X:=X + Wide;
    end;
  FSearchButton.Visible:=FShowSearch AND Small AND (ToolHeight >= 16);
  if FSearchButton.Visible then
  begin
    Limit:=Limit - 32;
    FSearchButton.Arrange(GuiRect(Limit, ToolY, 32, ToolHeight));
  end;
  FSearch.Visible:=FShowSearch AND (NOT Small OR FSearchExpanded) AND (ToolHeight >= 16);
  if FSearch.Visible then
  begin
    if FSearchExpanded then SearchWidth:=Max(0, Limit - X - 38)
    else SearchWidth:=Min(370, (Limit - X) * 0.49);
    if NOT Small AND NOT Style.ClassicEdges then Limit:=Min(Limit, Max(X + 132 + SearchWidth, ABounds.Width / 2 + SearchWidth / 2));
    Limit:=Limit - SearchWidth;
    FSearch.Arrange(GuiRect(Limit, ToolY, SearchWidth, ToolHeight));
    Limit:=Limit - 12;
  end;
  for Index:=0 to High(FSlots) do
    case FSlots[Index].FControl.Align of
      gaLeft, gaRight: ;
      gaClient:
      begin
        Wide:=0;
        if NOT FSearchExpanded AND (ToolHeight >= 16) then Wide:=Max(0, Limit - X - DRAG_SPACE);
        FSlots[Index].FHeight:=ToolHeight;
        PlaceSlot(Index, X, Wide, ToolY, ToolHeight);
        if Wide > 0 then X:=X + Wide;
      end;
      else FSlots[Index].FControl.Arrange(FSlots[Index].FControl.Bounds);
    end;
  if NOT Style.ClassicEdges then
  begin
    FPartBounds[gtpDrag]:=GuiRect(X + 4, 0, Max(0, Limit - X - 4), H);
    if NOT FShowTitle then
      FCaptionBounds:=GuiRect(0, 0, 0, 0)
    else
    if FCenterCaption then
    begin
      FCaptionBounds:=FPartBounds[gtpDrag];
      Wide:=Min(FCaptionWidth, FCaptionBounds.Width);
      FCaptionBounds.Left:=EnsureRange((ABounds.Width - Wide) / 2, FCaptionBounds.Left, FCaptionBounds.Left + FCaptionBounds.Width - Wide);
      FCaptionBounds.Width:=Wide;
    end else
    if NOT HasLeft then
      FCaptionBounds:=FPartBounds[gtpDrag];
  end;
  CompleteArrange;
end;

function TGuiTitleBar.PartBounds(APart: TGuiTitlePart): TGuiRect;
var
  R: TGuiRect;
begin
  if APart = gtpClient then Exit(AbsoluteBounds);
  R:=AbsoluteBounds;
  Result:=FPartBounds[APart];
  Result.Left:=Result.Left + R.Left;
  Result.Top:=Result.Top + R.Top;
end;

procedure TGuiTitleBar.ShowParts(AMinimize, AMaximize, AClose: Boolean);
begin
  FHidden[gtpMinimize]:=NOT AMinimize;
  FHidden[gtpMaximize]:=NOT AMaximize;
  FHidden[gtpClose]:=NOT AClose;
  InvalidateLayout;
end;

function TGuiTitleBar.PartAt(const APoint: TGuiPoint): TGuiTitlePart;
var
  Part: TGuiTitlePart;
  R: TGuiRect;
  I: Integer;

  { Texts and pictures without a click handler move the window as well. }
  function Passive(AChild: TGuiControl): Boolean;
  begin
    Result:=((AChild.ClassType = TGuiLabel) OR (AChild.ClassType = TGuiImage)) AND NOT Assigned(AChild.OnClick);
  end;

begin
  Result:=gtpClient;
  R:=AbsoluteBounds;
  if NOT Visible OR NOT Enabled OR NOT GuiRectContains(R, APoint) OR (APoint.X >= R.Left + R.Width - FNativeInset) then Exit;
  for Part:=gtpMinimize to gtpClose do
    if GuiRectContains(PartBounds(Part), APoint) then Exit(Part);
  if Assigned(Context) AND Assigned(Context.ModalControl) then Exit;
  for I:=0 to ChildCount - 1 do
    if Children[I].Visible AND NOT Passive(Children[I]) AND GuiRectContains(Children[I].AbsoluteBounds, APoint) then Exit;
  if Style.ClassicEdges AND NOT GuiRectContains(GuiClassicCaptionRect(R, GuiClassicTitleHeight), APoint) then Exit;
  Result:=gtpDrag;
end;

procedure TGuiTitleBar.DoMouseDown(const AEvent: TGuiEvent);
begin
  if AEvent.Button = gmbLeft then FPressed:=PartAt(AEvent.Position);
  inherited;
end;

procedure TGuiTitleBar.DoMouseUp(const AEvent: TGuiEvent);
var
  Part: TGuiTitlePart;
begin
  Part:=FPressed;
  FPressed:=gtpClient;
  if (AEvent.Button = gmbLeft) AND (Part >= gtpMinimize) AND (PartAt(AEvent.Position) = Part) AND Assigned(FOnCommand) then
    FOnCommand(Part)
  else inherited;
end;

procedure TGuiTitleBar.DrawCaption(ACanvas: TGuiCanvas; const AColor: TGuiColor);
var
  R: TGuiRect;
  SavedFont: String;
begin
  if NOT FShowTitle then Exit;
  R:=FCaptionBounds;
  R.Left:=R.Left + AbsoluteBounds.Left;
  R.Top:=R.Top + AbsoluteBounds.Top;
  if Style.ClassicEdges then
  begin
    GuiClassicCaptionText(ACanvas, R, Caption, FActive);
    Exit;
  end;
  if (R.Width < Min(30, FCaptionWidth)) OR (Caption = '') then Exit;
  if FCaptionFontName = '' then
  begin
    if Length(FSlots) > 0 then R.Width:=R.Width + 2;
    DrawControlText(ACanvas, ACanvas.FitCaption(Caption, R.Width), R, AColor);
    Exit;
  end;
  SavedFont:=ACanvas.FontName;
  ACanvas.FontName:=FCaptionFontName;
  try
    R.Width:=R.Width + 2;
    ACanvas.DrawText(ACanvas.FitCaption(Caption, R.Width), R, AColor, ghtaLeft, gvtaCenter);
  finally
    ACanvas.FontName:=SavedFont;
  end;
end;

procedure TGuiTitleBar.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Part, Hot: TGuiTitlePart;
  Glyph: TGuiClassicGlyph;
  X, Y: TGuiFloat;
  Ink, Color: TGuiColor;
begin
  MeasureContent(ACanvas);
  ACanvas.FillRect(AbsoluteBounds, Style.BackgroundColor);
  Ink:=Style.TextColor;
  if NOT FActive then Ink:=Style.DisabledTextColor;
  if Style.ClassicEdges then
  begin
    R:=AbsoluteBounds;
    GuiClassicWindowEdge(ACanvas, R);
    R.Width:=Max(0, R.Width - FNativeInset);
    R:=GuiClassicCaptionRect(R, GuiClassicTitleHeight);
    GuiClassicCaption(ACanvas, R, Style.FocusedBorderColor, FActive);
    if FShowInitial then
    begin
      X:=R.Left + 2;
      Y:=R.Top + 1;
      ACanvas.FillRect(GuiRect(X, Y, 14, 16), GuiColor(255, 255, 255));
      ACanvas.DrawBorder(GuiRect(X, Y, 14, 16), 1, Style.TextColor);
      ACanvas.FillRect(GuiRect(X + 1, Y + 1, 12, 2), Style.FocusedBorderColor);
      ACanvas.DrawText(FAppInitial, GuiRect(X, Y + 3, 14, 12), Style.TextColor, ghtaCenter, gvtaCenter);
    end;
  end else
  if FShowInitial then
  begin
    R:=AbsoluteBounds;
    X:=R.Left + 12;
    Y:=Floor(R.Top + (R.Height - 24) / 2);
    ACanvas.FillRoundedGradient(GuiRect(X + 6, Y, 18, 24), 4, GuiColor(93, 185, 255), GuiColor(26, 93, 194));
    ACanvas.FillRoundedGradient(GuiRect(X, Y + 2, 20, 20), 4, GuiColor(40, 121, 233), GuiColor(16, 68, 166));
    ACanvas.DrawText(FAppInitial, GuiRect(X, Y + 2, 20, 20), GuiColor(255, 255, 255), ghtaCenter);
    if FQuickAccess.Visible then
    begin
      R:=FQuickAccess.AbsoluteBounds;
      ACanvas.FillRect(GuiRect(R.Left + R.Width + 5, Y + 3, 1, 18), GuiMixColor(Style.BackgroundColor, Ink, 0.18));
    end;
  end;
  if FShowLogo then
  begin
    R:=FLogoBounds;
    R.Left:=R.Left + AbsoluteBounds.Left;
    R.Top:=R.Top + AbsoluteBounds.Top;
    ACanvas.DrawDrawable(FIcon, R);
  end;
  DrawCaption(ACanvas, Ink);
  Hot:=FNativeHot;
  if Hovered AND Assigned(Context) then Hot:=PartAt(Context.MousePosition);
  for Part:=gtpMinimize to gtpClose do
  begin
    R:=PartBounds(Part);
    if R.Width <= 0 then Continue;
    Color:=Ink;
    if Style.ClassicEdges then
    begin
      Glyph:=gcgClose;
      case Part of
        gtpMinimize: Glyph:=gcgMinimize;
        gtpMaximize: if FMaximized then Glyph:=gcgRestore else Glyph:=gcgMaximize;
      end;
      GuiClassicCaptionButton(ACanvas, R, Glyph, (Part = Hot) AND (FPressed = Part));
      Continue;
    end;
    if Part = Hot then
    begin
      if Part = gtpClose then
      begin
        ACanvas.FillRect(R, GuiColor(196, 43, 28));
        Color:=GuiColor(255, 255, 255);
      end else
        ACanvas.FillRect(R, GuiMixColor(Style.BackgroundColor, Ink, 0.09));
    end;
    X:=Floor(R.Left + R.Width / 2);
    Y:=Floor(R.Top + R.Height / 2);
    case Part of
      gtpMinimize: ACanvas.FillRect(GuiRect(X - 5, Y, 10, 1), Color);
      gtpMaximize:
      begin
        if FMaximized then
        begin
          ACanvas.DrawRoundedBorder(GuiRect(X - 3, Y - 6, 9, 9), 2, 1, Color);
          ACanvas.FillRect(GuiRect(X - 5, Y - 4, 9, 9), Style.BackgroundColor);
          ACanvas.DrawRoundedBorder(GuiRect(X - 5, Y - 4, 9, 9), 2, 1, Color);
        end else
          ACanvas.DrawRoundedBorder(GuiRect(X - 5, Y - 5, 10, 10), 2, 1, Color);
      end;
      gtpClose:
      begin
        ACanvas.DrawLine(GuiPoint(X - 5, Y - 5), GuiPoint(X + 5, Y + 5), 1, Color);
        ACanvas.DrawLine(GuiPoint(X + 5, Y - 5), GuiPoint(X - 5, Y + 5), 1, Color);
      end;
    end;
  end;
end;

end.
