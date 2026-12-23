unit PasSDL3.GUI.Controls.Bars;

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
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Menus;

type
  TGuiSeparator = class(TGuiControl)
  private
    FOrientation: TGuiOrientation;
    FThickness: TGuiFloat;
    procedure SetOrientation(AValue: TGuiOrientation);
    procedure SetThickness(AValue: TGuiFloat);
  public
    property Orientation: TGuiOrientation read FOrientation write SetOrientation;
    property Thickness: TGuiFloat read FThickness write SetThickness;
    constructor Create; override;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiStatusBar = class(TGuiPanel)
  private
    FSizingGrip: Boolean;
  public
    property SizingGrip: Boolean read FSizingGrip write FSizingGrip;
    constructor Create; override;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TGuiToolBar = class(TGuiStackPanel)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsTopBar: Boolean; override;
    constructor Create; override;
  end;

  TGuiToolGlyph = (gtgNone, gtgMove, gtgCrop, gtgGrid, gtgZoomIn, gtgZoomOut,
    gtgNew, gtgSave, gtgUndo, gtgRedo, gtgFavorite, gtgDelete, gtgSearch, gtgPaste, gtgCopy, gtgCut,
    gtgTimeline, gtgArrowUp, gtgArrowDown, gtgWaveform, gtgHeadphones);

  TGuiToolButton = class(TGuiSpeedButton)
  private
    FGlyph: TGuiToolGlyph;
    FShowCaption: Boolean;
    FOverflowed: Boolean;
    FMenuItem: TGuiMenuItem;
    procedure SetShowCaption(AValue: Boolean);
    function CommandVisible: Boolean;
  protected
    procedure DrawGlyph(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor); virtual;
    procedure ActionChanged(Sender: TObject); override;
    procedure SetParent(AParent: TGuiControl); override;
    function GetVisible: Boolean; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    property ShowCaption: Boolean read FShowCaption write SetShowCaption;
    property Glyph: TGuiToolGlyph read FGlyph write FGlyph;
    property Overflowed: Boolean read FOverflowed;
  end;

  TGuiIconToolBar = class(TGuiToolBar)
  private
    FMore: TGuiSpeedButton;
    FMenu: TGuiPopupMenu;
    procedure MoreClicked(Sender: TGuiControl);
    procedure MenuClicked(Sender: TObject);
    procedure EnsureOverflowControls;
  public
    constructor Create; override;
    procedure Remove(AControl: TGuiControl); override;
    function AddTool(const AName: String; const AIcon: TGuiDrawable; AGroup: Integer = 0): TGuiToolButton; overload;
    function AddTool(const AName: String; AGlyph: TGuiToolGlyph; AGroup: Integer = 0): TGuiToolButton; overload;
    procedure Arrange(const ABounds: TGuiRect); override;
  end;

  TGuiCommandBar = class(TGuiToolBar)
  private
    FTitle: String;
    FShowSectionSeparators: Boolean;
    FSectionColor: TGuiColor;
  public
    property Title: String read FTitle write FTitle;
    property ShowSectionSeparators: Boolean read FShowSectionSeparators write FShowSectionSeparators;
    property SectionColor: TGuiColor read FSectionColor write FSectionColor;
    constructor Create; override;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure GuiDrawToolGlyph(ACanvas: TGuiCanvas; AGlyph: TGuiToolGlyph; const ARect: TGuiRect; const AInk: TGuiColor);
procedure GuiDrawToolBarDivider(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  ADockEdge: TGuiAlign; const AColor: TGuiColor);

implementation

procedure GuiDrawToolBarDivider(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  ADockEdge: TGuiAlign; const AColor: TGuiColor);
var
  Rule: TGuiRect;
begin
  if (ARect.Width <= 0) OR (ARect.Height <= 0) OR (AColor.A = 0) then Exit;
  Rule:=ARect;
  case ADockEdge of
    gaTop, gaBottom:
    begin
      Rule.Height:=Min(1, ARect.Height);
      if ADockEdge = gaTop then Rule.Top:=ARect.Top + ARect.Height - Rule.Height;
    end;
    gaLeft, gaRight:
    begin
      Rule.Width:=Min(1, ARect.Width);
      if ADockEdge = gaLeft then Rule.Left:=ARect.Left + ARect.Width - Rule.Width;
    end;
  else
    Exit;
  end;
  ACanvas.FillRect(Rule, AColor);
end;

constructor TGuiSeparator.Create;
begin
  inherited Create;
  Orientation:=goHorizontal;
  Thickness:=1;
  Enabled:=False;
  BackgroundColor:=GuiColor(0, 0, 0, 0);
  BorderColor:=GuiColor(78, 92, 112);
end;

procedure TGuiSeparator.SetOrientation(AValue: TGuiOrientation);
begin
  if NOT (AValue IN [goHorizontal,goVertical]) then raise EArgumentException.Create('Invalid separator orientation');
  FOrientation:=AValue;
  InvalidateLayout;
end;

procedure TGuiSeparator.SetThickness(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue<0) then
    raise EArgumentException.Create('Separator thickness must be nonnegative and finite');
  FThickness:=AValue;
  InvalidateLayout;
end;

procedure TGuiSeparator.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  LineRect: TGuiRect;
  Size: TGuiFloat;
begin
  Rect:=AbsoluteBounds;
  if (Rect.Width<=0) OR (Rect.Height<=0) OR (Thickness=0) then Exit;

  if Orientation = goHorizontal then
  begin
    Size:=Min(Thickness,Rect.Height);
    LineRect:=GuiRect(Rect.Left, Rect.Top + ((Rect.Height - Size) / 2), Rect.Width, Size);
  end
  else
  begin
    Size:=Min(Thickness,Rect.Width);
    LineRect:=GuiRect(Rect.Left + ((Rect.Width - Size) / 2), Rect.Top, Size, Rect.Height);
  end;

  ACanvas.FillRect(LineRect, Style.BorderColor);
end;

constructor TGuiStatusBar.Create;
begin
  inherited Create;
  Padding:=GuiBoxLTRB(8, 2, 24, 2);
  SizingGrip:=True;
end;

procedure TGuiStatusBar.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  GripRect: TGuiRect;
  I, J: Integer;
begin
  Rect:=AbsoluteBounds;
  ACanvas.FillRect(Rect, Style.BackgroundColor);
  ACanvas.FillRect(GuiRect(Rect.Left, Rect.Top, Rect.Width, 1), Style.BorderColor);
  DrawControlText(ACanvas, Caption, GuiInflateRect(Rect, Padding), Style.TextColor, ghtaLeft, gvtaCenter);

  if SizingGrip then
  begin
    for I:=0 to 2 do
      for J:=0 to 2 - I do
      begin
        GripRect:=GuiRect(Rect.Left + Rect.Width - 7 - I * 4, Rect.Top + Rect.Height - 7 - J * 4, 2, 2);
        ACanvas.FillRoundedRect(GripRect, 1, GuiMixColor(Style.BackgroundColor, Style.DisabledTextColor, 0.65));
      end;
  end;
end;

function TGuiToolBar.IsTopBar: Boolean;
begin
  Result:=Align = gaTop;
end;

constructor TGuiToolBar.Create;
begin
  inherited Create;
  Orientation:=goHorizontal;
  Spacing:=4;
  AutoSizeToContent:=False;
  Padding:=GuiBoxLTRB(6, 5, 6, 5);
  ClipChildren:=True;
end;

procedure TGuiToolBar.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  Edge: TGuiAlign;
begin
  Rect:=AbsoluteBounds;
  if Style.BackgroundColor.A > 0 then
    ACanvas.FillRect(Rect, Style.BackgroundColor);

  Edge:=Align;
  if Edge = gaNone then
    if Orientation = goHorizontal then Edge:=gaTop else Edge:=gaLeft;
  GuiDrawToolBarDivider(ACanvas, Rect, Edge, Style.BorderColor);
end;

procedure TGuiToolButton.ActionChanged(Sender: TObject);
begin
  inherited;
  if Assigned(Action) then
  begin
    Hint:=Action.Caption;
    if Action.ShortcutText <> '' then Hint:=Hint + ' (' + Action.ShortcutText + ')';
  end;
  if NOT FShowCaption then Caption:='';
end;

procedure TGuiToolButton.SetShowCaption(AValue: Boolean);
begin
  if FShowCaption = AValue then Exit;
  FShowCaption:=AValue;
  if Assigned(Action) then ActionChanged(Action);
  InvalidateLayout;
end;

function TGuiToolButton.CommandVisible: Boolean;
begin
  Result:=inherited GetVisible;
end;

procedure TGuiToolButton.SetParent(AParent: TGuiControl);
begin
  FOverflowed:=False;
  FMenuItem:=nil;
  inherited;
end;

function TGuiToolButton.GetVisible: Boolean;
begin
  Result:=CommandVisible AND NOT FOverflowed;
end;

procedure TGuiToolButton.DrawGlyph(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor);
begin
  GuiDrawToolGlyph(ACanvas, FGlyph, R, Ink);
end;

procedure TGuiToolButton.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  States: TGuiControlVisualStates;
  Ink: TGuiColor;
  X, W, Size: TGuiFloat;
begin
  if FShowCaption AND (Caption <> '') AND (FGlyph <> gtgNone) AND (Icon.Kind = gdkNone) then
  begin
    R:=AbsoluteBounds;
    States:=VisualStates;
    Ink:=GuiResolveTextColor(Style, States);
    PaintButtonFace(ACanvas, R, States);
    if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
    W:=Min(ACanvas.MeasureText(Caption).Width, Max(0, R.Width - 30));
    X:=R.Left + Max(0, (R.Width - W - 23) / 2);
    ACanvas.PushClipRect(R);
    try
      DrawGlyph(ACanvas, GuiRect(X, R.Top + R.Height / 2 - 8, 16, 16), Ink);
      DrawControlText(ACanvas, Caption, GuiRect(X + 23, R.Top, W, R.Height), Ink, ghtaLeft, gvtaCenter);
    finally
      ACanvas.PopClipRect;
    end;
    Exit;
  end;
  inherited;
  if (FGlyph = gtgNone) OR (Icon.Kind <> gdkNone) then Exit;
  R:=AbsoluteBounds;
  Size:=16;
  if Style.ClassicEdges then Size:=EnsureRange(Min(R.Width, R.Height) - 6, 0, 16);
  DrawGlyph(ACanvas, GuiRect(R.Left + (R.Width - Size) / 2, R.Top + (R.Height - Size) / 2, Size, Size),
    GuiResolveTextColor(Style, VisualStates));
end;

procedure GuiDrawToolGlyph(ACanvas: TGuiCanvas; AGlyph: TGuiToolGlyph; const ARect: TGuiRect; const AInk: TGuiColor);
var
  X, Y, S, Stroke: TGuiFloat;
  D: Integer;
  procedure Line(X1, Y1, X2, Y2: Integer);
  begin
    ACanvas.DrawLine(GuiPoint(X + X1 * S, Y + Y1 * S), GuiPoint(X + X2 * S, Y + Y2 * S), Stroke, AInk);
  end;
begin
  S:=Min(ARect.Width, ARect.Height) / 16;
  if (S <= 0) OR (AGlyph = gtgNone) then Exit;
  X:=Floor(ARect.Left + ARect.Width / 2);
  Y:=Floor(ARect.Top + ARect.Height / 2);
  Stroke:=Max(1, 1.5 * Sqrt(S));
  case AGlyph of
    gtgNew:
    begin
      Line(-6, 0, 6, 0);
      Line(0, -6, 0, 6);
    end;
    gtgSave:
    begin
      Line(-7, -7, 3, -7);
      Line(3, -7, 7, -3);
      Line(7, -3, 7, 7);
      Line(7, 7, -7, 7);
      Line(-7, 7, -7, -7);
      Line(-3, -7, -3, -2);
      Line(-3, -2, 2, -2);
      Line(2, -2, 2, -7);
      Line(-4, 7, -4, 2);
      Line(-4, 2, 4, 2);
      Line(4, 2, 4, 7);
    end;
    gtgUndo, gtgRedo:
    begin
      D:=1;
      if AGlyph = gtgRedo then D:=-1;
      Line(-7 * D, -2, 2 * D, -2);
      Line(2 * D, -2, 5 * D, -1);
      Line(5 * D, -1, 7 * D, 2);
      Line(7 * D, 2, 7 * D, 6);
      Line(-7 * D, -2, -3 * D, -6);
      Line(-7 * D, -2, -3 * D, 2);
    end;
    gtgFavorite:
    begin
      Line(0, -7, 2, -2);
      Line(2, -2, 7, -2);
      Line(7, -2, 3, 2);
      Line(3, 2, 4, 7);
      Line(4, 7, 0, 4);
      Line(0, 4, -4, 7);
      Line(-4, 7, -3, 2);
      Line(-3, 2, -7, -2);
      Line(-7, -2, -2, -2);
      Line(-2, -2, 0, -7);
    end;
    gtgDelete:
    begin
      Line(-7, -4, 7, -4);
      Line(-2, -6, 2, -6);
      Line(-5, -4, -4, 7);
      Line(5, -4, 4, 7);
      Line(-4, 7, 4, 7);
      Line(-1, -1, -1, 4);
      Line(1, -1, 1, 4);
    end;
    gtgCopy, gtgPaste:
    begin
      if AGlyph = gtgPaste then
      begin
        ACanvas.DrawRoundedBorder(GuiRect(X - 6 * S, Y - 5 * S, 12 * S, 12 * S), 2 * S, Stroke, AInk);
        ACanvas.DrawRoundedBorder(GuiRect(X - 3 * S, Y - 7 * S, 6 * S, 4 * S), S, Stroke, AInk);
        Line(-3, 0, 3, 0);
        Line(-3, 3, 1, 3);
      end else
      begin
        ACanvas.DrawRoundedBorder(GuiRect(X - 3 * S, Y - 3 * S, 10 * S, 10 * S), S, Stroke, AInk);
        Line(-6, 3, -6, -6);
        Line(-6, -6, 3, -6);
      end;
    end;
    gtgCut:
    begin
      Line(-3, 3, 5, -7);
      Line(3, 3, -5, -7);
      ACanvas.DrawRoundedBorder(GuiRect(X - 6 * S, Y + 2 * S, 5 * S, 5 * S), 2.5 * S, Stroke, AInk);
      ACanvas.DrawRoundedBorder(GuiRect(X + 1 * S, Y + 2 * S, 5 * S, 5 * S), 2.5 * S, Stroke, AInk);
    end;
    gtgSearch:
    begin
      ACanvas.DrawRoundedBorder(GuiRect(X - 7 * S, Y - 7 * S, 11 * S, 11 * S), 5.5 * S, Stroke, AInk);
      Line(2, 2, 7, 7);
    end;
    gtgTimeline:
    begin
      Line(-7, -5, 6, -5);
      Line(-7, 0, 0, 0);
      Line(-2, 5, 7, 5);
      Line(3, -7, 3, 7);
    end;
    gtgArrowUp, gtgArrowDown:
    begin
      if AGlyph = gtgArrowUp then D:=1 else D:=-1;
      Line(0, -6 * D, 0, 6 * D);
      Line(-5, -D, 0, -6 * D);
      Line(5, -D, 0, -6 * D);
    end;
    gtgWaveform:
    begin
      Line(-6, -2, -6, 2);
      Line(-3, -5, -3, 5);
      Line(0, -3, 0, 3);
      Line(3, -7, 3, 7);
      Line(6, -2, 6, 2);
    end;
    gtgHeadphones:
    begin
      Line(-6, 4, -6, -2);
      Line(-6, -2, -4, -5);
      Line(-4, -5, 0, -6);
      Line(0, -6, 4, -5);
      Line(4, -5, 6, -2);
      Line(6, -2, 6, 4);
      ACanvas.FillRoundedRect(GuiRect(X - 7 * S, Y, 4 * S, 6 * S), S, AInk);
      ACanvas.FillRoundedRect(GuiRect(X + 3 * S, Y, 4 * S, 6 * S), S, AInk);
    end;
    gtgMove:
    begin
      Line(-7, 0, 7, 0);
      Line(0, -7, 0, 7);
      Line(-7, 0, -4, -3);
      Line(-7, 0, -4, 3);
      Line(7, 0, 4, -3);
      Line(7, 0, 4, 3);
      Line(0, -7, -3, -4);
      Line(0, -7, 3, -4);
      Line(0, 7, -3, 4);
      Line(0, 7, 3, 4);
    end;
    gtgCrop:
    begin
      Line(-4, -8, -4, 4);
      Line(-4, 4, 8, 4);
      Line(-8, -4, 4, -4);
      Line(4, -4, 4, 8);
    end;
    gtgGrid:
    begin
      ACanvas.DrawBorder(GuiRect(X - 6 * S, Y - 6 * S, 13 * S, 13 * S), Stroke, AInk);
      Line(-6, 0, 6, 0);
      Line(0, -6, 0, 6);
    end;
    gtgZoomIn, gtgZoomOut:
    begin
      ACanvas.DrawRoundedBorder(GuiRect(X - 7 * S, Y - 7 * S, 11 * S, 11 * S), 5 * S, Stroke, AInk);
      Line(2, 2, 7, 7);
      Line(-5, -2, 1, -2);
      if AGlyph = gtgZoomIn then Line(-2, -5, -2, 1);
    end;
  end;
end;

constructor TGuiIconToolBar.Create;
begin
  inherited;
  Spacing:=2;
  Padding:=GuiBox(2);
  EnsureOverflowControls;
end;

procedure TGuiIconToolBar.EnsureOverflowControls;
begin
  if NOT Assigned(FMore) then
  begin
    FMore:=TGuiSpeedButton.Create;
    FMore.Caption:='...';
    FMore.Hint:='More tools';
    FMore.OnClick:=MoreClicked;
    FMore.Visible:=False;
    Add(FMore);
  end;
  if NOT Assigned(FMenu) then
  begin
    FMenu:=TGuiPopupMenu.Create;
    Add(FMenu);
  end;
end;

procedure TGuiIconToolBar.Remove(AControl: TGuiControl);
begin
  if AControl = FMore then FMore:=nil;
  if AControl = FMenu then FMenu:=nil;
  if (AControl IS TGuiToolButton) AND Assigned(FMenu) AND FMenu.PopupOpen then
  begin
    FMenu.ClosePopups(nil);
    if Assigned(Context) then Context.RestoreFocus;
  end;
  inherited;
end;

function TGuiIconToolBar.AddTool(const AName: String; const AIcon: TGuiDrawable; AGroup: Integer): TGuiToolButton;
begin
  Result:=TGuiToolButton.Create;
  Result.Name:=AName;
  Result.Hint:=AName;
  Result.Icon:=AIcon;
  Result.GroupIndex:=AGroup;
  Add(Result);
  EnsureOverflowControls;
  FMore.BringToFront;
end;

function TGuiIconToolBar.AddTool(const AName: String; AGlyph: TGuiToolGlyph; AGroup: Integer): TGuiToolButton;
begin
  Result:=AddTool(AName, GuiEmptyDrawable, AGroup);
  Result.Glyph:=AGlyph;
end;

procedure TGuiIconToolBar.Arrange(const ABounds: TGuiRect);
const
  ToolSize = 28;
var
  I, Count, Slots: Integer;
  Tool: TGuiToolButton;
  Vertical, MoveFocus: Boolean;
  Client: TGuiRect;
  Available, Cross, Offset, Extent: TGuiFloat;

  procedure PlaceButton(Button: TGuiSpeedButton);
  begin
    if Vertical then
      Button.Arrange(GuiRect(Client.Left + (Client.Width - Cross) / 2, Client.Top + Offset, Cross, Extent))
    else
      Button.Arrange(GuiRect(Client.Left + Offset, Client.Top + (Client.Height - Cross) / 2, Extent, Cross));
    Offset:=Offset + Extent + Spacing;
  end;

begin
  EnsureOverflowControls;
  Bounds:=ABounds;
  Client:=GuiInflateRect(GuiRect(0, 0, Bounds.Width, Bounds.Height), Padding);
  Vertical:=Orientation = goVertical;
  if Vertical then
  begin
    Available:=Client.Height;
    Cross:=Client.Width;
  end else
  begin
    Available:=Client.Width;
    Cross:=Client.Height;
  end;
  Available:=Max(0, Available);
  Cross:=EnsureRange(Cross, 0, ToolSize);
  Count:=0;
  for I:=0 to ChildCount - 1 do
    if (Children[I] IS TGuiToolButton) AND TGuiToolButton(Children[I]).CommandVisible then Inc(Count);
  Slots:=Trunc((Available + Spacing) / (ToolSize + Spacing));
  FMore.Visible:=Count > Slots;
  if FMore.Visible then Slots:=Max(0, Slots - 1);
  Offset:=0;
  Extent:=Min(Available, ToolSize);
  MoveFocus:=False;
  for I:=0 to ChildCount - 1 do
  begin
    if NOT (Children[I] IS TGuiToolButton) then Continue;
    Tool:=TGuiToolButton(Children[I]);
    Tool.FOverflowed:=Tool.CommandVisible AND (Slots = 0);
    if Tool.FOverflowed AND Tool.Focused then MoveFocus:=True;
    if NOT Tool.Visible then Continue;
    PlaceButton(Tool);
    Dec(Slots);
  end;
  if FMore.Visible then PlaceButton(FMore);
  if Assigned(Context) then
  begin
    if MoveFocus then Context.SetFocus(FMore)
    else if FMore.Focused AND NOT FMore.Visible then Context.RestoreFocus;
  end;
  if FMenu.PopupOpen then
  begin
    { An open menu is a snapshot of the overflow at the time it opened. }
    for I:=0 to ChildCount - 1 do
      if Children[I] IS TGuiToolButton then
      begin
        Tool:=TGuiToolButton(Children[I]);
        if Tool.Overflowed <> Assigned(Tool.FMenuItem) then
        begin
          FMenu.ClosePopups(nil);
          if Assigned(Context) then Context.RestoreFocus;
          Break;
        end;
      end;
  end;
  CompleteArrange;
end;

procedure TGuiIconToolBar.MoreClicked(Sender: TGuiControl);
var
  I: Integer;
  Tool: TGuiToolButton;
  R: TGuiRect;
begin
  FMenu.ClearItems;
  for I:=0 to ChildCount - 1 do
    if Children[I] IS TGuiToolButton then
    begin
      Tool:=TGuiToolButton(Children[I]);
      Tool.FMenuItem:=nil;
      if NOT Tool.Overflowed then Continue;
      Tool.FMenuItem:=FMenu.Menu.Add(StringReplace(Tool.Name, '&', '&&', [rfReplaceAll]), MenuClicked);
      if Assigned(Tool.Action) then Tool.FMenuItem.Action:=Tool.Action;
      Tool.FMenuItem.Checked:=Tool.Down;
      Tool.FMenuItem.Enabled:=Tool.Enabled;
    end;
  R:=FMore.AbsoluteBounds;
  FMenu.PopupAt(GuiPoint(R.Left, R.Top + R.Height));
end;

procedure TGuiIconToolBar.MenuClicked(Sender: TObject);
var
  I: Integer;
  Tool: TGuiToolButton;
begin
  for I:=0 to ChildCount - 1 do
    if Children[I] IS TGuiToolButton then
    begin
      Tool:=TGuiToolButton(Children[I]);
      if (Tool.FMenuItem = Sender) AND Tool.CommandVisible AND Tool.Enabled then
      begin
        Tool.PerformClick;
        Exit;
      end;
    end;
end;

constructor TGuiCommandBar.Create;
begin
  inherited Create;
  Title:='';
  ShowSectionSeparators:=True;
  SectionColor:=GuiColor(255, 255, 255, 45);
  Padding:=GuiBoxLTRB(8, 5, 8, 5);
end;

procedure TGuiCommandBar.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  I: Integer;
  Child: TGuiControl;
  SeparatorX: TGuiFloat;
begin
  inherited PaintSelf(ACanvas);
  Rect:=AbsoluteBounds;

  if Title <> '' then
    DrawControlText(ACanvas, Title, GuiRect(Rect.Left + 10, Rect.Top, 180, Rect.Height), Style.TextColor, ghtaLeft, gvtaCenter);

  if ShowSectionSeparators then
  begin
    for I:=0 to ChildCount - 2 do
    begin
      Child:=Children[I];
      if Child.Visible then
      begin
        SeparatorX:=Rect.Left + Child.Bounds.Left + Child.Bounds.Width + (Spacing / 2);
        ACanvas.FillRect(GuiRect(SeparatorX, Rect.Top + 6, 1, Rect.Height - 12), SectionColor);
      end;
    end;
  end;
end;

end.
