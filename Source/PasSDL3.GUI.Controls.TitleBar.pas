unit PasSDL3.GUI.Controls.TitleBar;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Bars, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Buttons;

type
  TGuiTitlePart = (gtpClient, gtpDrag, gtpMinimize, gtpMaximize, gtpClose);
  TGuiTitleCommand = procedure(APart: TGuiTitlePart) of object;

  TGuiTitleBar = class(TGuiControl)
  private
    FAppInitial: String;
    FShowInitial: Boolean;
    FQuickAccess: TGuiIconToolBar;
    FSearch: TGuiEdit;
    FSearchButton: TGuiToolButton;
    FTrailing: TGuiIconToolBar;
    FPartBounds: array[gtpDrag..gtpClose] of TGuiRect;
    FNativeInset: TGuiFloat;
    FActive, FShowSearch, FSearchExpanded, FShowButtons, FMaximized, FResizable: Boolean;
    FPressed, FNativeHot: TGuiTitlePart;
    FOnCommand: TGuiTitleCommand;
    procedure SetAppInitial(const AValue: String);
    procedure ToggleSearch(Sender: TGuiControl);
    procedure SetShowSearch(AValue: Boolean);
    procedure DrawCaption(ACanvas: TGuiCanvas; const AColor: TGuiColor);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoMouseDown(const AEvent: TGuiEvent); override;
    procedure DoMouseUp(const AEvent: TGuiEvent); override;
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure FocusSearch;
    procedure DismissPopups;
    procedure ConfigureFrame(AShowButtons, AResizable: Boolean; ANativeInset: TGuiFloat);
    function PartAt(const APoint: TGuiPoint): TGuiTitlePart;
    function PartBounds(APart: TGuiTitlePart): TGuiRect;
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

constructor TGuiTitleBar.Create;
begin
  inherited;
  Align:=gaTop;
  Bounds:=GuiRect(0, 0, 800, 46);
  StyleClass:='Window';
  FActive:=True;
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
  Small: Boolean;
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
    if NOT FShowButtons OR ((Part = gtpMaximize) AND NOT FResizable) then Continue;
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
    FShowInitial:=(FAppInitial <> '') AND (Limit >= 48) AND (CaptionRect.Height >= 16);
    if FShowInitial then X:=22 else X:=6;
    FPartBounds[gtpDrag]:=GuiRect(X, CaptionRect.Top, Max(0, Limit - X - 3), CaptionRect.Height);
    X:=4;
    Limit:=Max(0, ABounds.Width - FNativeInset - 4);
    ToolY:=GuiClassicTitleHeight - 1;
    ToolHeight:=EnsureRange(H - ToolY - 2, 0, 32);
  end else
  begin
    Limit:=Max(0, Limit - 8);
    FShowInitial:=(FAppInitial <> '') AND (Limit > 240) AND (H >= 28);
    if FShowInitial then X:=44;
  end;
  Leading:=ToolWidth(FQuickAccess, Limit * 0.22);
  TrailingWidth:=ToolWidth(FTrailing, Limit * 0.18);
  Small:=Limit - X - Leading - TrailingWidth < 344;
  if NOT Small then FSearchExpanded:=False;
  if Small AND FSearch.Focused AND FShowSearch then FSearchExpanded:=True;
  if FSearchExpanded then
  begin
    X:=8;
    if NOT Style.ClassicEdges then FShowInitial:=False;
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
  if NOT Style.ClassicEdges then FPartBounds[gtpDrag]:=GuiRect(X + 4, 0, Max(0, Limit - X - 4), H);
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

function TGuiTitleBar.PartAt(const APoint: TGuiPoint): TGuiTitlePart;
var
  Part: TGuiTitlePart;
  R: TGuiRect;
  I: Integer;
begin
  Result:=gtpClient;
  R:=AbsoluteBounds;
  if NOT Visible OR NOT Enabled OR NOT GuiRectContains(R, APoint) OR (APoint.X >= R.Left + R.Width - FNativeInset) then Exit;
  for Part:=gtpMinimize to gtpClose do
    if GuiRectContains(PartBounds(Part), APoint) then Exit(Part);
  if Assigned(Context) AND Assigned(Context.ModalControl) then Exit;
  for I:=0 to ChildCount - 1 do
    if Children[I].Visible AND GuiRectContains(Children[I].AbsoluteBounds, APoint) then Exit;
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
begin
  R:=PartBounds(gtpDrag);
  if Style.ClassicEdges then
  begin
    GuiClassicCaptionText(ACanvas, R, Caption, FActive);
    Exit;
  end;
  if (R.Width < 30) OR (Caption = '') then Exit;
  DrawControlText(ACanvas, ACanvas.FitCaption(Caption, R.Width), R, AColor);
end;

procedure TGuiTitleBar.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Part, Hot: TGuiTitlePart;
  Glyph: TGuiClassicGlyph;
  X, Y: TGuiFloat;
  Ink, Color: TGuiColor;
begin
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
