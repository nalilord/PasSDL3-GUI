unit PasSDL3.GUI.Controls.Ribbon;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, IniFiles, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Actions,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Bars, PasSDL3.GUI.Controls.Menus;

type
  TGuiRibbon = class;
  TGuiRibbonTab = class;
  TGuiRibbonMode = (grmExpanded, grmSingleRow, grmTabsOnly);
  TGuiGroupPresentation = (ggpFull, ggpNarrow, ggpSmall, ggpCollapsed, ggpOverflow);

  TGuiRibbonGallery = class(TGuiSegmentedButton)
  private
    FPreviewFonts: array of String;
    FSample: String;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    procedure SetPreview(const ASample: String; const AFonts: array of String);
  end;

  TGuiRibbonGroup = class(TGuiControl)
  private type
    TEntry = record
      FControl: TGuiControl;
      FWidth: TGuiFloat;
      FLarge, FGallery: Boolean;
    end;
  private
    FTab: TGuiRibbonTab;
    FEntries: array of TEntry;
    FPriority: Integer;
    FPresentation: TGuiGroupPresentation;
    FButtonRect: TGuiRect;
    FLabelWidth: TGuiFloat;
    FLauncher: TGuiToolButton;
    FWidths: array[TGuiGroupPresentation] of TGuiFloat;
    function MeasureEntries(ACanvas: TGuiCanvas): Boolean;
    function Pack(AKind: TGuiGroupPresentation; APlace: Boolean; AFlyout: Boolean = False): TGuiFloat;
    procedure RegisterItem(AControl: TGuiControl; AWidth: TGuiFloat; ALarge, AGallery: Boolean);
    procedure SetPriority(AValue: Integer);
    function GetLauncher: TGuiToolButton;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    procedure Remove(AControl: TGuiControl); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function AddButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph = gtgNone; ALarge: Boolean = False): TGuiToolButton;
    function AddLargeButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph = gtgNone): TGuiToolButton;
    function AddSplitButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph; AMenu: TGuiPopupMenu): TGuiToolButton;
    function AddGallery(const AItems: array of String; AWidth: TGuiFloat = 270): TGuiRibbonGallery;
    procedure AddControl(AControl: TGuiControl; AWidth: TGuiFloat);
    property Launcher: TGuiToolButton read GetLauncher;
    property Priority: Integer read FPriority write SetPriority;
    property Presentation: TGuiGroupPresentation read FPresentation;
    property ButtonRect: TGuiRect read FButtonRect;
  end;

  TGuiRibbonTab = class
  private
    FRibbon: TGuiRibbon;
    FCaption, FKeyTip: String;
    FGroups: TList;
    FVisible, FContextual: Boolean;
    FRect: TGuiRect;
    FWidth: TGuiFloat;
    procedure SetVisible(AValue: Boolean);
    function GetGroup(AIndex: Integer): TGuiRibbonGroup;
    function GetCount: Integer;
  public
    destructor Destroy; override;
    function AddGroup(const ACaption: String; APriority: Integer = 0): TGuiRibbonGroup;
    property Caption: String read FCaption;
    property KeyTip: String read FKeyTip;
    property Visible: Boolean read FVisible write SetVisible;
    property Contextual: Boolean read FContextual;
    property Bounds: TGuiRect read FRect;
    property GroupCount: Integer read GetCount;
    property Groups[AIndex: Integer]: TGuiRibbonGroup read GetGroup;
  end;

  TGuiRibbon = class(TGuiControl)
  private
    FActiveTabFontName, FGroupCaptionFontName: String;
    FTabs: TList;
    FActive, FPrevious: TGuiRibbonTab;
    FOpen: TGuiRibbonGroup;
    FMode: TGuiRibbonMode;
    FMore, FTabMore, FRight: TGuiRect;
    FMenu: TGuiPopupMenu;
    FCommands: TGuiIconToolBar;
    FReturn: TGuiControlRef;
    FShowPanel, FKeyTips, FGroupKeys: Boolean;
    FMenuGroups: Boolean;
    FOverflow: TList;
    function GetTab(AIndex: Integer): TGuiRibbonTab;
    function GetCount: Integer;
    procedure UnlinkTab(ATab: TGuiRibbonTab);
    procedure SetActive(AValue: TGuiRibbonTab);
    procedure SetMode(AValue: TGuiRibbonMode);
    procedure RememberFocus;
    procedure LayoutGroups;
    procedure LayoutTabs;
    procedure ShowOverflow(AGroups: Boolean);
    procedure OverflowClick(Sender: TObject);
    procedure LayoutFlyout;
    procedure PaintGroups(ACanvas: TGuiCanvas);
    function Local(const P: TGuiPoint): TGuiPoint;
    function ScreenRect(const R: TGuiRect): TGuiRect;
    procedure DrawStrip(ACanvas: TGuiCanvas);
    procedure StepTab(ADirection: Integer);
    procedure EnterGroup(AGroup: TGuiRibbonGroup);
    procedure ActivateAt(const P: TGuiPoint);
    procedure CommandInvoked;
  protected
    procedure DoMouseDown(const AEvent: TGuiEvent); override;
  public
    function IsTopBar: Boolean; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddTab(const ACaption: String; const AKeyTip: String = ''; AContextual: Boolean = False): TGuiRibbonTab;
    procedure Remove(AControl: TGuiControl); override;
    procedure SaveLayout(AIni: TCustomIniFile; const ASection: String; APins: TGuiIconToolBar = nil);
    procedure RestoreLayout(AIni: TCustomIniFile; const ASection: String; APins: TGuiIconToolBar; const AActions: array of TGuiAction);
    procedure RemoveTab(ATab: TGuiRibbonTab);
    procedure OpenGroup(AGroup: TGuiRibbonGroup);
    procedure Dismiss;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure Paint(ACanvas: TGuiCanvas); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    procedure ClosePopups(AExcept: TGuiControl); override;
    function PopupOpen: Boolean; override;
    function DismissChildPopup(AFocused: TGuiControl): Boolean; override;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function KeepCurrentFocusOnPointerDown: Boolean; override;
    function PreferredHeight: TGuiFloat;
    property ActiveTabFontName: String read FActiveTabFontName write FActiveTabFontName;
    property GroupCaptionFontName: String read FGroupCaptionFontName write FGroupCaptionFontName;
    property ActiveTab: TGuiRibbonTab read FActive write SetActive;
    property Tabs[AIndex: Integer]: TGuiRibbonTab read GetTab;
    property TabCount: Integer read GetCount;
    property Mode: TGuiRibbonMode read FMode write SetMode;
    property Commands: TGuiIconToolBar read FCommands;
    property OpenedGroup: TGuiRibbonGroup read FOpen;
    property OverflowRect: TGuiRect read FMore;
    property KeyTipsVisible: Boolean read FKeyTips;
  end;

implementation

uses PasSDL3.GUI.Controls.Text;

const
  TAB_HEIGHT = 36;
  FULL_HEIGHT = 108;
  SMALL_HEIGHT = 42;

type
  TRibbonButton = class(TGuiToolButton)
  private
    FLarge, FSplit, FLauncher: Boolean;
    FArrow: Boolean;
    procedure OpenMenu;
  protected
    procedure DrawGlyph(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor); override;
    procedure DoClick; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoMouseDown(const AEvent: TGuiEvent); override;
  public
    function KeepCurrentFocusOnPointerDown: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TGuiRibbonGallery.SetPreview(const ASample: String; const AFonts: array of String);
var
  I: Integer;
begin
  FSample:=ASample;
  SetLength(FPreviewFonts, Length(AFonts));
  for I:=0 to High(AFonts) do FPreviewFonts[I]:=AFonts[I];
end;

procedure TGuiRibbonGallery.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  R: TGuiRect;
  States: TGuiControlVisualStates;
  Ink: TGuiColor;
  OldFont: String;
begin
  if (FSample = '') OR (Bounds.Height < 54) then
  begin
    inherited;
    Exit;
  end;
  OldFont:=ACanvas.FontName;
  for I:=0 to Items.Count - 1 do
  begin
    R:=GuiInflateRect(SegmentRect(I), GuiBox(3));
    if R.Width <= 0 then Continue;
    States:=SegmentStates(I);
    Ink:=GuiResolveTextColor(Style, States);
    if Style.ClassicEdges then PaintButtonFace(ACanvas, R, States)
    else if gcvsChecked IN States then
    begin
      ACanvas.FillRoundedRect(R, Style.CornerRadius, GuiMixColor(Style.BackgroundColor, Style.CheckedBorderColor, 0.09));
      ACanvas.DrawRoundedBorder(R, Style.CornerRadius, 1.5, GuiResolveBorderColor(Style, States));
    end else
    begin
      ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), R, Style.CornerRadius);
      ACanvas.DrawRoundedBorder(R, Style.CornerRadius, 1, GuiResolveBorderColor(Style, States));
    end;
    ACanvas.PushClipRect(R);
    try
      ACanvas.FontName:=FontName;
      if (I <= High(FPreviewFonts)) AND (FPreviewFonts[I] <> '') then ACanvas.FontName:=FPreviewFonts[I];
      ACanvas.DrawText(FSample, GuiRect(R.Left, R.Top + 2, R.Width, R.Height - 28), Ink, ghtaCenter, gvtaCenter);
      ACanvas.FontName:=FontName;
      DrawControlText(ACanvas, ACanvas.FitCaption(Items[I], R.Width - 6), GuiRect(R.Left, R.Top + R.Height - 27, R.Width, 22), Ink, ghtaCenter);
    finally
      ACanvas.FontName:=OldFont;
      ACanvas.PopClipRect;
    end;
    if Focused AND FocusVisible AND (FocusedIndex = I) then GuiPaintFocusIndicator(ACanvas, R, Style);
  end;
end;

function TRibbonButton.KeepCurrentFocusOnPointerDown: Boolean;
begin
  Result:=True;
end;

procedure TRibbonButton.DoMouseDown(const AEvent: TGuiEvent);
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  if FLarge then FArrow:=FSplit AND (AEvent.Position.Y >= R.Top + 44)
  else FArrow:=FSplit AND (AEvent.Position.X >= R.Left + R.Width - 18);
  inherited;
end;

procedure TRibbonButton.OpenMenu;
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  if Assigned(PopupMenu) then PopupMenu.PopupAt(GuiPoint(R.Left, R.Top + R.Height));
end;

procedure TRibbonButton.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekKeyDown) AND FSplit AND (AEvent.KeyCode = $40000051) then
  begin
    AEvent.Handled:=True;
    OpenMenu;
    Exit;
  end;
  if AEvent.Kind IN [gekKeyDown, gekCancel] then FArrow:=False;
  inherited;
end;

procedure TRibbonButton.DoClick;
var
  Link: TGuiActionLink;
begin
  if FArrow then
  begin
    FArrow:=False;
    OpenMenu;
    Exit;
  end;
  if NOT Assigned(Action) then
  begin
    inherited;
    Exit;
  end;
  Link:=TGuiActionLink.Create(nil);
  try
    Link.Action:=Action;
    if (Parent IS TGuiRibbonGroup) AND Assigned(TGuiRibbonGroup(Parent).FTab) then
      TGuiRibbonGroup(Parent).FTab.FRibbon.CommandInvoked;
    if Assigned(Link.Action) then Link.Action.Execute;
  finally
    Link.Free;
  end;
end;

procedure TRibbonButton.DrawGlyph(ACanvas: TGuiCanvas; const R: TGuiRect; const Ink: TGuiColor);
var
  Accent, Detail, Paper: TGuiColor;
  X, Y: TGuiFloat;
begin
  if NOT Enabled then
  begin
    inherited;
    Exit;
  end;
  Accent:=Style.CheckedBorderColor;
  Detail:=GuiMixColor(Ink, Accent, 0.72);
  Paper:=GuiColor(249, 252, 255);
  X:=Floor(R.Left + R.Width / 2);
  Y:=Floor(R.Top + R.Height / 2);
  if FLarge AND (Glyph = gtgPaste) then
  begin
    ACanvas.FillRoundedGradient(GuiRect(X - 12, Y - 12, 21, 25), 3, GuiColor(255, 207, 114), GuiColor(235, 153, 55));
    ACanvas.DrawRoundedBorder(GuiRect(X - 12, Y - 12, 21, 25), 3, 1, GuiColor(180, 110, 30));
    ACanvas.FillRoundedRect(GuiRect(X - 7, Y - 14, 11, 6), 2, GuiColor(100, 107, 121));
    ACanvas.FillRoundedRect(GuiRect(X - 5, Y - 12, 7, 2), 1, Paper);
    ACanvas.FillRoundedRect(GuiRect(X - 3, Y - 5, 16, 20), 2, Paper);
    ACanvas.DrawRoundedBorder(GuiRect(X - 3, Y - 5, 16, 20), 2, 1, GuiColor(81, 102, 132));
    ACanvas.FillRect(GuiRect(X, Y, 10, 1), GuiColor(65, 111, 175));
    ACanvas.FillRect(GuiRect(X, Y + 4, 10, 1), GuiColor(65, 111, 175));
    ACanvas.FillRect(GuiRect(X, Y + 8, 6, 1), GuiColor(65, 111, 175));
    Exit;
  end;
  if FLarge AND (Glyph = gtgNew) then
  begin
    ACanvas.FillRoundedRect(GuiRect(X - 11, Y - 13, 21, 26), 3, Paper);
    ACanvas.DrawRoundedBorder(GuiRect(X - 11, Y - 13, 21, 26), 3, 1, GuiColor(84, 105, 134));
    ACanvas.FillRect(GuiRect(X - 7, Y - 7, 13, 1), GuiColor(81, 128, 188));
    ACanvas.FillRect(GuiRect(X - 7, Y - 3, 9, 1), GuiColor(81, 128, 188));
    ACanvas.FillRoundedRect(GuiRect(X - 2, Y, 16, 16), 8, GuiColor(24, 106, 207));
    ACanvas.FillRect(GuiRect(X + 1, Y + 7, 10, 2), Paper);
    ACanvas.FillRect(GuiRect(X + 5, Y + 3, 2, 10), Paper);
    Exit;
  end;
  case Glyph of
    gtgDelete: Detail:=GuiMixColor(Ink, GuiColor(229, 70, 65), 0.76);
    gtgFavorite: Detail:=GuiMixColor(Ink, GuiColor(224, 152, 15), 0.85);
    gtgSearch: Detail:=Ink;
    gtgUndo, gtgRedo, gtgCut, gtgCopy, gtgPaste, gtgNew, gtgSave: Detail:=GuiMixColor(Ink, Accent, 0.83);
    else Detail:=Ink;
  end;
  inherited DrawGlyph(ACanvas, R, Detail);
end;

procedure TRibbonButton.PaintSelf(ACanvas: TGuiCanvas);
var
  R, IconRect: TGuiRect;
  States: TGuiControlVisualStates;
  Ink: TGuiColor;
begin
  if NOT FLarge AND NOT FSplit AND NOT FLauncher then
  begin
    inherited;
    Exit;
  end;
  R:=AbsoluteBounds;
  States:=VisualStates;
  Ink:=GuiResolveTextColor(Style, States);
  PaintButtonFace(ACanvas, R, States);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
  if FLauncher then
  begin
    DrawControlText(ACanvas, '...', R, Ink, ghtaCenter);
    Exit;
  end;
  if FSplit AND FLarge then
  begin
    if Hovered OR Pressed then
      ACanvas.FillRect(GuiRect(R.Left + 3, R.Top + 43, R.Width - 6, 1), GuiMixColor(Style.HoverBackgroundColor, Ink, 0.24));
    DrawControlChevron(ACanvas, GuiRect(R.Left + (R.Width - 8) / 2, R.Top + 68, 8, 4), Ink);
  end else
  if FSplit then
  begin
    DrawControlChevron(ACanvas, GuiRect(R.Left + R.Width - 13, R.Top + R.Height / 2 - 2, 8, 4), Ink);
    R.Width:=R.Width - 18;
    ACanvas.FillRect(GuiRect(R.Left + R.Width, R.Top + 5, 1, R.Height - 10), Style.HoverBackgroundColor);
  end;
  if FLarge then
  begin
    IconRect:=GuiRect(R.Left + (R.Width - 28) / 2, R.Top + 8, 28, 28);
    DrawControlText(ACanvas, Caption, GuiRect(R.Left, R.Top + 43, R.Width, 22), Ink, ghtaCenter);
  end else
  begin
    IconRect:=GuiRect(R.Left + 6, R.Top + (R.Height - 16) / 2, 16, 16);
    if (Glyph = gtgNone) AND (Icon.Kind = gdkNone) then DrawControlText(ACanvas, Caption, R, Ink, ghtaCenter);
  end;
  if Icon.Kind <> gdkNone then ACanvas.DrawDrawable(Icon, IconRect)
  else DrawGlyph(ACanvas, IconRect, Ink);
end;

procedure TGuiRibbonGroup.SetPriority(AValue: Integer);
begin
  if FPriority = AValue then Exit;
  FPriority:=AValue;
  InvalidateLayout;
end;

function TGuiRibbonGroup.GetLauncher: TGuiToolButton;
begin
  if NOT Assigned(FLauncher) then
  begin
    FLauncher:=TRibbonButton.Create;
    TRibbonButton(FLauncher).FLauncher:=True;
    Add(FLauncher);
    FLauncher.Caption:='...';
    FLauncher.Hint:='More ' + Caption;
    FLauncher.ShowCaption:=True;
  end;
  Result:=FLauncher;
end;

procedure TGuiRibbonGroup.RegisterItem(AControl: TGuiControl; AWidth: TGuiFloat; ALarge, AGallery: Boolean);
var
  I: Integer;
begin
  if NOT Assigned(AControl) OR (AWidth <= 0) OR IsNan(AWidth) OR IsInfinite(AWidth) then
    raise EArgumentException.Create('A ribbon item needs a control and a positive width');
  Add(AControl);
  I:=Length(FEntries);
  SetLength(FEntries, I + 1);
  FEntries[I].FControl:=AControl;
  FEntries[I].FWidth:=AWidth;
  FEntries[I].FLarge:=ALarge;
  FEntries[I].FGallery:=AGallery;
end;

procedure TGuiRibbonGroup.Remove(AControl: TGuiControl);
var
  I, J: Integer;
begin
  if AControl = FLauncher then FLauncher:=nil;
  for I:=0 to High(FEntries) do
    if FEntries[I].FControl = AControl then
    begin
      for J:=I to High(FEntries) - 1 do FEntries[J]:=FEntries[J + 1];
      SetLength(FEntries, Length(FEntries) - 1);
      Break;
    end;
  inherited;
end;

function TGuiRibbonGroup.AddButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph; ALarge: Boolean): TGuiToolButton;
begin
  if NOT Assigned(AAction) then raise EArgumentNilException.Create('Action');
  Result:=TRibbonButton.Create;
  Result.Glyph:=AGlyph;
  Result.ShowCaption:=True;
  Result.Action:=AAction;
  RegisterItem(Result, Max(42, Length(AAction.Caption) * 8 + 18), ALarge, False);
end;

function TGuiRibbonGroup.AddLargeButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph): TGuiToolButton;
begin
  Result:=AddButton(AAction, AGlyph, True);
end;

function TGuiRibbonGroup.AddSplitButton(AAction: TGuiAction; AGlyph: TGuiToolGlyph; AMenu: TGuiPopupMenu): TGuiToolButton;
begin
  if NOT Assigned(AMenu) then raise EArgumentNilException.Create('Menu');
  Result:=AddLargeButton(AAction, AGlyph);
  TRibbonButton(Result).FSplit:=True;
  Result.PopupMenu:=AMenu;
end;

function TGuiRibbonGroup.AddGallery(const AItems: array of String; AWidth: TGuiFloat): TGuiRibbonGallery;
var
  I: Integer;
begin
  if (Length(AItems) = 0) OR (AWidth <= 0) OR IsNan(AWidth) OR IsInfinite(AWidth) then
    raise EArgumentException.Create('A gallery needs items and a positive width');
  Result:=TGuiRibbonGallery.Create;
  RegisterItem(Result, AWidth, True, True);
  for I:=0 to High(AItems) do Result.AddItem(AItems[I]);
  Result.SelectedIndex:=0;
end;

procedure TGuiRibbonGroup.AddControl(AControl: TGuiControl; AWidth: TGuiFloat);
begin
  RegisterItem(AControl, AWidth, False, False);
end;

function TGuiRibbonGroup.Pack(AKind: TGuiGroupPresentation; APlace, AFlyout: Boolean): TGuiFloat;
var
  I, Row, Rows: Integer;
  X, W, Col, H, Y: TGuiFloat;
  Item: TEntry;
  Large, Small, SingleRow, HasGlyph: Boolean;
  B: TRibbonButton;
begin
  SingleRow:=Assigned(FTab) AND (FTab.FRibbon.Mode = grmSingleRow) AND NOT AFlyout;
  Rows:=3;
  if SingleRow then Rows:=1;
  X:=8;
  Row:=0;
  Col:=0;
  for I:=0 to High(FEntries) do
  begin
    Item:=FEntries[I];
    if NOT Item.FControl.Visible then Continue;
    W:=Item.FWidth;
    Large:=Item.FLarge AND NOT SingleRow AND (AKind < ggpSmall);
    Small:=SingleRow OR (AKind >= ggpSmall);
    if Item.FGallery AND (AKind >= ggpNarrow) then W:=Min(W, Max(152, W * 0.72));
    if Item.FControl IS TRibbonButton then
    begin
      B:=TRibbonButton(Item.FControl);
      HasGlyph:=(B.Glyph <> gtgNone) OR (B.Icon.Kind <> gdkNone);
      if Small AND HasGlyph then W:=30
      else if NOT Large AND HasGlyph then W:=W + 22;
      if B.FSplit AND NOT Large then W:=W + 18;
      if Large then W:=Max(58, W);
      if APlace then
      begin
        B.FLarge:=Large;
        B.ShowCaption:=NOT Small OR NOT HasGlyph;
      end;
    end;
    if Large OR (Row = Rows) then
    begin
      X:=X + Col;
      Col:=0;
      Row:=0;
    end;
    H:=26;
    Y:=6 + Row * 28;
    if SingleRow then
    begin
      H:=32;
      Y:=5;
    end;
    if Large then H:=80;
    if APlace then
    begin
      if AFlyout then W:=Min(W, Max(1, Bounds.Width - X - 8));
      Item.FControl.Arrange(GuiRect(X, Y, W, H));
    end;
    Col:=Max(Col, W + 3);
    Inc(Row);
    if Large then Row:=Rows;
  end;
  Result:=Max(X + Col + 6, FLabelWidth + 18 + Ord(Assigned(FLauncher)) * 20);
  if SingleRow then Result:=X + Col + 6 + Ord(Assigned(FLauncher)) * 24;
end;

function TGuiRibbonGroup.MeasureEntries(ACanvas: TGuiCanvas): Boolean;
var
  I: Integer;
  Width: TGuiFloat;
  B: TRibbonButton;
begin
  Width:=Ceil(ACanvas.MeasureText(Caption).Width);
  Result:=FLabelWidth <> Width;
  FLabelWidth:=Width;
  for I:=0 to High(FEntries) do
    if FEntries[I].FControl IS TRibbonButton then
    begin
      B:=TRibbonButton(FEntries[I].FControl);
      if NOT Assigned(B.Action) then Continue;
      ACanvas.FontName:=B.FontName;
      Width:=Max(33, Ceil(ACanvas.MeasureText(B.Action.Caption).Width) + 16);
      if FEntries[I].FWidth <> Width then Result:=True;
      FEntries[I].FWidth:=Width;
    end;
end;

procedure TGuiRibbonGroup.Arrange(const ABounds: TGuiRect);
begin
  Bounds:=ABounds;
  if FPresentation < ggpCollapsed then Pack(FPresentation, True)
  else if Pack(ggpNarrow, False, True) > Bounds.Width then Pack(ggpSmall, True, True)
  else Pack(ggpNarrow, True, True);
  if Assigned(FLauncher) then
  begin
    if Bounds.Height >= FULL_HEIGHT then FLauncher.Arrange(GuiRect(Bounds.Width - 24, Bounds.Height - 22, 21, 20))
    else FLauncher.Arrange(GuiRect(Bounds.Width - 24, (Bounds.Height - 20) / 2, 21, 20));
  end;
  CompleteArrange;
end;

procedure TGuiRibbonGroup.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  OldFont: String;
begin
  R:=AbsoluteBounds;
  if Assigned(FTab) AND (FTab.FRibbon.FOpen = Self) then
  begin
    PaintPopupShadow(ACanvas, R);
    ACanvas.DrawSurface(Style.Background, R, Style.CornerRadius);
    DrawControlBorder(ACanvas, R, Style.BorderColor);
  end else
  if Assigned(FTab) AND (FTab.Groups[FTab.GroupCount - 1] <> Self) then
    ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top + 10, 1, R.Height - 20), Style.BorderColor);
  if R.Height < FULL_HEIGHT then Exit;
  OldFont:=ACanvas.FontName;
  if Assigned(FTab) AND (FTab.FRibbon.GroupCaptionFontName <> '') then ACanvas.FontName:=FTab.FRibbon.GroupCaptionFontName;
  try
    R:=GuiRect(R.Left + 4, R.Top + R.Height - 22, R.Width - 8 - Ord(Assigned(FLauncher)) * 20, 20);
    ACanvas.DrawText(ACanvas.FitCaption(Caption, R.Width), R, Style.DisabledTextColor, ghtaCenter);
  finally
    ACanvas.FontName:=OldFont;
  end;
end;

destructor TGuiRibbonTab.Destroy;
begin
  if Assigned(FRibbon) then FRibbon.UnlinkTab(Self);
  while Assigned(FGroups) AND (FGroups.Count > 0) do TObject(FGroups.Last).Free;
  FGroups.Free;
  inherited;
end;

function TGuiRibbonTab.GetGroup(AIndex: Integer): TGuiRibbonGroup;
begin
  Result:=TGuiRibbonGroup(FGroups[AIndex]);
end;

function TGuiRibbonTab.GetCount: Integer;
begin
  Result:=FGroups.Count;
end;

function TGuiRibbonTab.AddGroup(const ACaption: String; APriority: Integer): TGuiRibbonGroup;
begin
  Result:=TGuiRibbonGroup.Create;
  Result.FTab:=Self;
  Result.Caption:=ACaption;
  Result.FLabelWidth:=Length(ACaption) * 8;
  Result.Priority:=APriority;
  FGroups.Add(Result);
  FRibbon.Add(Result);
end;

procedure TGuiRibbonTab.SetVisible(AValue: Boolean);
begin
  if FVisible = AValue then Exit;
  FVisible:=AValue;
  if NOT AValue AND (FRibbon.ActiveTab = Self) then
  begin
    FRibbon.Dismiss;
    FRibbon.ActiveTab:=nil;
  end
  else if AValue AND NOT Assigned(FRibbon.ActiveTab) then FRibbon.ActiveTab:=Self;
  FRibbon.InvalidateLayout;
end;

function TGuiRibbon.IsTopBar: Boolean;
begin
  Result:=Align = gaTop;
end;

constructor TGuiRibbon.Create;
begin
  inherited;
  FTabs:=TList.Create;
  FOverflow:=TList.Create;
  FReturn:=TGuiControlRef.Create(nil);
  Align:=gaTop;
  Bounds:=GuiRect(0, 0, 800, PreferredHeight);
  CanFocus:=True;
  TabStop:=True;
  FMenu:=TGuiPopupMenu.Create;
  Add(FMenu);
  FCommands:=TGuiIconToolBar.Create;
  Add(FCommands);
  FCommands.StyleClass:='Window';
end;

destructor TGuiRibbon.Destroy;
begin
  while Assigned(FTabs) AND (FTabs.Count > 0) do
  begin
    TGuiRibbonTab(FTabs.Last).FRibbon:=nil;
    TObject(FTabs.Last).Free;
    FTabs.Delete(FTabs.Count - 1);
  end;
  FTabs.Free;
  FReturn.Free;
  FOverflow.Free;
  inherited;
end;

function TGuiRibbon.GetTab(AIndex: Integer): TGuiRibbonTab;
begin
  Result:=TGuiRibbonTab(FTabs[AIndex]);
end;

function TGuiRibbon.GetCount: Integer;
begin
  Result:=FTabs.Count;
end;

function TGuiRibbon.AddTab(const ACaption: String; const AKeyTip: String; AContextual: Boolean): TGuiRibbonTab;
var
  I: Integer;
begin
  if Trim(ACaption) = '' then raise EArgumentException.Create('Tab caption required');
  Result:=TGuiRibbonTab.Create;
  Result.FRibbon:=Self;
  Result.FGroups:=TList.Create;
  Result.FCaption:=ACaption;
  Result.FWidth:=Length(ACaption) * 8 + 26;
  Result.FKeyTip:=UpperCase(Copy(AKeyTip, 1, 1));
  if Result.FKeyTip = '' then Result.FKeyTip:=UpperCase(Copy(ACaption, 1, 1));
  Result.FContextual:=AContextual;
  Result.FVisible:=NOT AContextual;
  for I:=0 to TabCount - 1 do
    if Tabs[I].KeyTip = Result.KeyTip then Result.FKeyTip:='';
  FTabs.Add(Result);
  if NOT Assigned(FActive) AND Result.Visible then FActive:=Result;
  InvalidateLayout;
end;

procedure TGuiRibbon.Remove(AControl: TGuiControl);
var
  G: TGuiRibbonGroup;
begin
  if (AControl IS TGuiRibbonGroup) AND (AControl.Parent = Self) then
  begin
    G:=TGuiRibbonGroup(AControl);
    if Assigned(G.FTab) then G.FTab.FGroups.Remove(G);
    G.FTab:=nil;
    if FOpen = G then FOpen:=nil;
    if FOverflow.IndexOf(G) >= 0 then
    begin
      FMenu.ClearItems;
      FOverflow.Clear;
    end;
  end;
  inherited;
end;

procedure TGuiRibbon.SaveLayout(AIni: TCustomIniFile; const ASection: String; APins: TGuiIconToolBar);
var
  I, Count: Integer;
  B: TGuiToolButton;
begin
  AIni.WriteInteger(ASection, 'Mode', Ord(Mode));
  if NOT Assigned(APins) then Exit;
  Count:=0;
  for I:=0 to APins.ChildCount - 1 do
    if APins.Children[I] IS TGuiToolButton then
    begin
      B:=TGuiToolButton(APins.Children[I]);
      if NOT Assigned(B.Action) OR (B.Action.ID = '') then Continue;
      AIni.WriteString(ASection, 'Pin' + IntToStr(Count), B.Action.ID);
      AIni.WriteInteger(ASection, 'Glyph' + IntToStr(Count), Ord(B.Glyph));
      Inc(Count);
    end;
  AIni.WriteInteger(ASection, 'Count', Count);
end;

procedure TGuiRibbon.RestoreLayout(AIni: TCustomIniFile; const ASection: String; APins: TGuiIconToolBar; const AActions: array of TGuiAction);
var
  I, J, N, Glyph: Integer;
  ID: String;
  Seen: TStringList;
begin
  N:=AIni.ReadInteger(ASection, 'Mode', -1);
  if (N >= 0) AND (N <= Ord(High(TGuiRibbonMode))) then Mode:=TGuiRibbonMode(N);
  N:=AIni.ReadInteger(ASection, 'Count', -1);
  if NOT Assigned(APins) OR (N < 0) OR (N > 1024) then Exit;
  APins.ClosePopups(nil);
  for I:=APins.ChildCount - 1 downto 0 do
    if (APins.Children[I] IS TGuiToolButton) AND Assigned(TGuiToolButton(APins.Children[I]).Action) then APins.Children[I].Free;
  Seen:=TStringList.Create;
  try
    Seen.CaseSensitive:=True;
    for I:=0 to N - 1 do
    begin
      ID:=AIni.ReadString(ASection, 'Pin' + IntToStr(I), '');
      if (ID = '') OR (Seen.IndexOf(ID) >= 0) then Continue;
      for J:=0 to High(AActions) do
        if Assigned(AActions[J]) AND (AActions[J].ID = ID) then
        begin
          Glyph:=AIni.ReadInteger(ASection, 'Glyph' + IntToStr(I), 0);
          if (Glyph < 0) OR (Glyph > Ord(High(TGuiToolGlyph))) then Glyph:=0;
          APins.AddTool(AActions[J].Caption, TGuiToolGlyph(Glyph)).Action:=AActions[J];
          Seen.Add(ID);
          Break;
        end;
    end;
  finally
    Seen.Free;
  end;
end;

procedure TGuiRibbon.RemoveTab(ATab: TGuiRibbonTab);
begin
  if FTabs.IndexOf(ATab) >= 0 then ATab.Free;
end;

procedure TGuiRibbon.UnlinkTab(ATab: TGuiRibbonTab);
begin
  if FTabs.IndexOf(ATab) < 0 then Exit;
  Dismiss;
  FMenu.ClearItems;
  FOverflow.Clear;
  FTabs.Remove(ATab);
  if FPrevious = ATab then FPrevious:=nil;
  if FActive = ATab then SetActive(nil);
  InvalidateLayout;
end;

procedure TGuiRibbon.SetActive(AValue: TGuiRibbonTab);
var
  I: Integer;
begin
  if Assigned(AValue) AND ((FTabs.IndexOf(AValue) < 0) OR NOT AValue.Visible) then Exit;
  if NOT Assigned(AValue) then
  begin
    if Assigned(FPrevious) AND FPrevious.Visible then AValue:=FPrevious;
    if NOT Assigned(AValue) then
      for I:=0 to TabCount - 1 do
        if Tabs[I].Visible then
        begin
          AValue:=Tabs[I];
          Break;
        end;
  end;
  if FActive = AValue then Exit;
  if NOT Assigned(AValue) then FShowPanel:=False;
  if Assigned(FActive) AND NOT FActive.Contextual AND FActive.Visible AND (FTabs.IndexOf(FActive) >= 0) then FPrevious:=FActive;
  if Assigned(Context) AND Context.ControlContains(Self, Context.FocusedControl) AND NOT Focused then Context.SetFocus(Self);
  FOpen:=nil;
  FActive:=AValue;
  inherited ClosePopups(nil);
  InvalidateLayout;
end;

function TGuiRibbon.PreferredHeight: TGuiFloat;
begin
  Result:=TAB_HEIGHT;
  if FMode = grmExpanded then Result:=Result + FULL_HEIGHT;
  if FMode = grmSingleRow then Result:=Result + SMALL_HEIGHT;
end;

procedure TGuiRibbon.SetMode(AValue: TGuiRibbonMode);
var
  R: TGuiRect;
begin
  if FMode = AValue then Exit;
  Dismiss;
  FMode:=AValue;
  R:=Bounds;
  R.Height:=PreferredHeight;
  Bounds:=R;
  InvalidateLayout;
end;

function TGuiRibbon.Local(const P: TGuiPoint): TGuiPoint;
var
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiPoint(P.X - R.Left, P.Y - R.Top);
end;

function TGuiRibbon.ScreenRect(const R: TGuiRect): TGuiRect;
var
  B: TGuiRect;
begin
  B:=AbsoluteBounds;
  Result:=GuiRect(R.Left + B.Left, R.Top + B.Top, R.Width, R.Height);
end;

procedure TGuiRibbon.LayoutTabs;
var
  I: Integer;
  X, Limit, Total: TGuiFloat;
begin
  X:=4;
  Total:=0;
  for I:=0 to TabCount - 1 do
  begin
    Tabs[I].FRect:=GuiRect(0, 0, 0, 0);
    if Tabs[I].Visible then Total:=Total + Tabs[I].FWidth;
  end;
  FCommands.Visible:=FCommands.ChildCount > 2;
  Limit:=Bounds.Width - 4;
  if FCommands.Visible then
  begin
    FRight:=GuiRect(0, 2, Min(Max(32, Limit / 4), (FCommands.ChildCount - 2) * 30 + 2), 32);
    Limit:=Limit - FRight.Width;
    FRight.Left:=Limit;
    FCommands.Arrange(FRight);
  end;
  FTabMore:=GuiRect(0, 0, 0, 0);
  if Total + X > Limit then
  begin
    Limit:=Limit - 36;
    FTabMore:=GuiRect(Limit, 2, 36, 32);
  end;
  for I:=0 to TabCount - 1 do
    if Tabs[I].Visible then
    begin
      if (Tabs[I] <> FActive) AND ((X + Tabs[I].FWidth > Limit) OR
        (Assigned(FActive) AND (FActive.FRect.Width = 0) AND (X + Tabs[I].FWidth + FActive.FWidth > Limit))) then Continue;
      Tabs[I].FRect:=GuiRect(X, 0, Max(0, Min(Limit - X, Tabs[I].FWidth)), TAB_HEIGHT);
      X:=X + Tabs[I].FWidth;
    end;
end;

procedure TGuiRibbon.LayoutGroups;
var
  G, Choice: TGuiRibbonGroup;
  I, J: Integer;
  Total, X, H, Limit, W: TGuiFloat;
  Kind: TGuiGroupPresentation;
  Show: Boolean;
begin
  FMore:=GuiRect(0, 0, 0, 0);
  for I:=0 to TabCount - 1 do
    if Tabs[I] <> FActive then
      for J:=0 to Tabs[I].GroupCount - 1 do Tabs[I].Groups[J].Visible:=False;
  if NOT Assigned(FActive) then Exit;
  Show:=(Mode <> grmTabsOnly) OR FShowPanel;
  H:=FULL_HEIGHT;
  if Mode = grmSingleRow then H:=SMALL_HEIGHT;
  Total:=0;
  Limit:=Bounds.Width - 8;
  for I:=0 to FActive.GroupCount - 1 do
  begin
    G:=FActive.Groups[I];
    G.FPresentation:=ggpFull;
    if Mode = grmSingleRow then G.FPresentation:=ggpSmall;
    for Kind:=ggpFull to ggpSmall do G.FWidths[Kind]:=G.Pack(Kind, False);
    G.FWidths[ggpCollapsed]:=Min(G.FWidths[ggpSmall], Max(54, G.FLabelWidth + 30));
    Total:=Total + G.FWidths[G.Presentation];
  end;
  for Kind:=ggpNarrow to ggpOverflow do
  begin
    if (Kind = ggpOverflow) AND (Total > Limit) then
    begin
      Limit:=Limit - 46;
      FMore:=GuiRect(Limit + 4, TAB_HEIGHT + (H - 32) / 2, 42, 32);
    end;
    while Total > Limit do
    begin
      Choice:=nil;
      for I:=0 to FActive.GroupCount - 1 do
      begin
        G:=FActive.Groups[I];
        if (G.Presentation >= Kind) OR (G.FWidths[Kind] >= G.FWidths[G.Presentation]) then Continue;
        if NOT Assigned(Choice) OR (G.Priority >= Choice.Priority) then Choice:=G;
      end;
      if NOT Assigned(Choice) then Break;
      Total:=Total - Choice.FWidths[Choice.Presentation] + Choice.FWidths[Kind];
      Choice.FPresentation:=Kind;
    end;
  end;
  X:=4;
  for I:=0 to FActive.GroupCount - 1 do
  begin
    G:=FActive.Groups[I];
    W:=G.FWidths[G.Presentation];
    G.FButtonRect:=GuiRect(X, TAB_HEIGHT, W, H);
    if G.Presentation < ggpCollapsed then
    begin
      if G = FOpen then FOpen:=nil;
      G.Visible:=Show;
      if Show then G.Arrange(G.FButtonRect);
    end else
    begin
      if Show AND Assigned(Context) AND Context.ControlContains(G, Context.FocusedControl) then FOpen:=G;
      G.Visible:=Show AND (G = FOpen);
    end;
    X:=X + W;
  end;
  LayoutFlyout;
end;

procedure TGuiRibbon.LayoutFlyout;
var
  X, Y, W: TGuiFloat;
begin
  if NOT Assigned(FOpen) then Exit;
  W:=Min(Bounds.Width, FOpen.Pack(ggpNarrow, False, True));
  X:=EnsureRange(FOpen.FButtonRect.Left, 0, Max(0, Bounds.Width - W));
  Y:=PreferredHeight;
  if FMode = grmTabsOnly then Y:=Y + FULL_HEIGHT;
  if Assigned(Context) AND (AbsoluteBounds.Top + Y + FULL_HEIGHT > Context.Root.Bounds.Height) then
    Y:=Max(TAB_HEIGHT, Context.Root.Bounds.Height - AbsoluteBounds.Top - FULL_HEIGHT);
  FOpen.Visible:=True;
  FOpen.Arrange(GuiRect(X, Y, W, FULL_HEIGHT));
end;

procedure TGuiRibbon.Arrange(const ABounds: TGuiRect);
begin
  Bounds:=ABounds;
  LayoutTabs;
  LayoutGroups;
  CompleteArrange;
end;

procedure TGuiRibbon.DrawStrip(ACanvas: TGuiCanvas);
var
  I: Integer;
  R: TGuiRect;
  Tab: TGuiRibbonTab;
  Ink: TGuiColor;
begin
  for I:=0 to TabCount - 1 do
  begin
    Tab:=Tabs[I];
    if Tab.Bounds.Width <= 0 then Continue;
    R:=ScreenRect(Tab.Bounds);
    Ink:=Style.TextColor;
    if Tab.Contextual then Ink:=Style.FocusedBorderColor;
    if Style.ClassicEdges then
    begin
      R:=GuiInflateRect(R, GuiBoxLTRB(1, 3, 1, 2));
      ACanvas.FillRect(R, Style.BackgroundColor);
      GuiDrawClassicEdge(ACanvas, R, Tab = FActive);
    end else
    if Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition) then
      ACanvas.FillRoundedRect(GuiInflateRect(R, GuiBox(2)), 4, GuiMixColor(Style.BackgroundColor, Ink, 0.08));
    if Tab = FActive then
    begin
      Ink:=Style.FocusedBorderColor;
      if FActiveTabFontName <> '' then ACanvas.FontName:=FActiveTabFontName;
      if NOT Style.ClassicEdges then
        ACanvas.FillRoundedRect(GuiRect(R.Left + 12, R.Top + R.Height - 5, Max(0, R.Width - 24), 3), 1.5, Ink);
      if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
    end;
    if NOT Style.ClassicEdges then R.Height:=R.Height - 4;
    ACanvas.DrawText(ACanvas.FitCaption(Tab.Caption, R.Width - 8), R, Ink, ghtaCenter);
    ACanvas.FontName:=FontName;
  end;
  if FTabMore.Width > 0 then DrawControlText(ACanvas, '...', ScreenRect(FTabMore), Style.TextColor, ghtaCenter);
  FCommands.Paint(ACanvas);
end;

procedure TGuiRibbon.PaintGroups(ACanvas: TGuiCanvas);
var
  I: Integer;
  G: TGuiRibbonGroup;
  H: TGuiFloat;
  R: TGuiRect;
begin
  if NOT Assigned(FActive) then Exit;
  H:=FULL_HEIGHT;
  if Mode = grmSingleRow then H:=SMALL_HEIGHT;
  R:=ScreenRect(GuiRect(0, TAB_HEIGHT, Bounds.Width, H));
  if FShowPanel then PaintPopupShadow(ACanvas, R)
  else if Style.PopupShadow.A > 0 then
    ACanvas.FillRoundedRect(GuiRect(R.Left, R.Top + 1, R.Width, R.Height), Style.CornerRadius,
      GuiColor(Style.PopupShadow.R, Style.PopupShadow.G, Style.PopupShadow.B, Style.PopupShadow.A DIV 2));
  ACanvas.DrawSurface(Style.Background, R, Style.CornerRadius);
  DrawControlBorder(ACanvas, R, Style.BorderColor);
  for I:=0 to FActive.GroupCount - 1 do
  begin
    G:=FActive.Groups[I];
    if G.Presentation = ggpCollapsed then
    begin
      R:=ScreenRect(G.ButtonRect);
      if (G = FOpen) OR (Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition)) then
        ACanvas.DrawSurface(Style.Selection, GuiInflateRect(R, GuiBox(3)), 4);
      DrawControlText(ACanvas, ACanvas.FitCaption(G.Caption, R.Width - 16), GuiInflateRect(R, GuiBoxLTRB(2, 0, 14, 0)), Style.TextColor, ghtaCenter);
      DrawControlChevron(ACanvas, GuiRect(R.Left + R.Width - 16, R.Top + R.Height / 2 - 2, 8, 4), Style.TextColor);
    end else
    if G.Presentation < ggpCollapsed then G.Paint(ACanvas);
  end;
  if FMore.Width > 0 then DrawControlText(ACanvas, '...', ScreenRect(FMore), Style.TextColor, ghtaCenter);
end;

procedure TGuiRibbon.Paint(ACanvas: TGuiCanvas);
var
  I: Integer;
  OldFont: String;
  W: TGuiFloat;
  Changed: Boolean;
begin
  if NOT Visible then Exit;
  OldFont:=ACanvas.FontName;
  ACanvas.FontName:=FontName;
  try
    Changed:=LayoutDirty;
    for I:=0 to TabCount - 1 do
    begin
      W:=Ceil(ACanvas.MeasureText(Tabs[I].Caption).Width) + 30;
      if FActiveTabFontName <> '' then
      begin
        ACanvas.FontName:=FActiveTabFontName;
        W:=Max(W, Ceil(ACanvas.MeasureText(Tabs[I].Caption).Width) + 30);
        ACanvas.FontName:=FontName;
      end;
      if Tabs[I].FWidth <> W then Changed:=True;
      Tabs[I].FWidth:=W;
    end;
    if Assigned(FActive) then
      for I:=0 to FActive.GroupCount - 1 do
      begin
        ACanvas.FontName:=FActive.Groups[I].FontName;
        if FActive.Groups[I].MeasureEntries(ACanvas) then Changed:=True;
      end;
    ACanvas.FontName:=FontName;
    if Changed then Arrange(Bounds);
    DrawStrip(ACanvas);
    if Mode <> grmTabsOnly then PaintGroups(ACanvas);
  finally
    ACanvas.FontName:=OldFont;
  end;
end;

procedure TGuiRibbon.PaintOverlay(ACanvas: TGuiCanvas);
var
  I: Integer;
  R: TGuiRect;
  procedure Badge(const AText: String; X, Y: TGuiFloat);
  var
    Box: TGuiRect;
  begin
    Box:=GuiRect(X - 11, Y - 10, 22, 21);
    ACanvas.FillRoundedRect(Box, 4, Style.TextColor);
    DrawControlText(ACanvas, AText, Box, Style.BackgroundColor, ghtaCenter);
  end;
begin
  if NOT Visible then Exit;
  if FShowPanel then PaintGroups(ACanvas);
  if Assigned(FOpen) then FOpen.Paint(ACanvas);
  inherited;
  if NOT FKeyTips then Exit;
  if FGroupKeys AND Assigned(FActive) then
  begin
    for I:=0 to Min(8, FActive.GroupCount - 1) do
    begin
      R:=ScreenRect(FActive.Groups[I].ButtonRect);
      if R.Width > 0 then Badge(IntToStr(I + 1), R.Left + R.Width / 2, R.Top + R.Height - 12);
    end;
  end else
    for I:=0 to TabCount - 1 do
    begin
      R:=ScreenRect(Tabs[I].Bounds);
      if (R.Width > 0) AND (Tabs[I].KeyTip <> '') then Badge(Tabs[I].KeyTip, R.Left + R.Width / 2, R.Top + 32);
    end;
end;

function TGuiRibbon.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
var
  I: Integer;
begin
  Result:=inherited;
  if Assigned(Result) OR NOT Visible OR NOT Enabled then Exit;
  if Assigned(FOpen) then Result:=FOpen.HitTest(APoint);
  if Assigned(Result) OR NOT FShowPanel OR NOT Assigned(FActive) then Exit;
  if NOT GuiRectContains(ScreenRect(GuiRect(0, TAB_HEIGHT, Bounds.Width, FULL_HEIGHT)), APoint) then Exit;
  for I:=0 to FActive.GroupCount - 1 do
  begin
    Result:=FActive.Groups[I].HitTest(APoint);
    if Assigned(Result) then Exit;
  end;
  Result:=Self;
end;

procedure TGuiRibbon.RememberFocus;
begin
  if Assigned(Context) AND NOT Context.ControlContains(Self, Context.FocusedControl) then
    FReturn.Control:=Context.FocusedControl;
end;

procedure TGuiRibbon.Dismiss;
var
  Restore: Boolean;
begin
  Restore:=Assigned(Context) AND Context.ControlContains(Self, Context.FocusedControl);
  FKeyTips:=False;
  FGroupKeys:=False;
  FShowPanel:=False;
  FOpen:=nil;
  inherited ClosePopups(nil);
  InvalidateLayout;
  if Restore AND Assigned(FReturn.Control) AND Context.SetFocus(FReturn.Control) then Exit;
  if Restore AND NOT Focused then Context.SetFocus(Self);
end;

procedure TGuiRibbon.CommandInvoked;
begin
  if PopupOpen OR FKeyTips OR (Assigned(Context) AND Context.ControlContains(Self, Context.FocusedControl)) then Dismiss;
end;

function TGuiRibbon.DismissChildPopup(AFocused: TGuiControl): Boolean;
begin
  Result:=PopupOpen OR FKeyTips;
  if NOT Result then Exit;
  if (AFocused IS TGuiEdit) AND (TGuiEdit(AFocused).CompositionText <> '') then Exit(False);
  Dismiss;
end;

function TGuiRibbon.PopupOpen: Boolean;
begin
  Result:=FShowPanel OR Assigned(FOpen);
end;

procedure TGuiRibbon.ClosePopups(AExcept: TGuiControl);
begin
  if (PopupOpen OR FKeyTips) AND ((NOT Assigned(Context)) OR NOT Context.ControlContains(Self, AExcept)) then Dismiss;
  inherited;
end;

procedure TGuiRibbon.OpenGroup(AGroup: TGuiRibbonGroup);
begin
  if NOT Assigned(AGroup) OR NOT Assigned(FActive) OR (AGroup.FTab <> FActive) then Exit;
  RememberFocus;
  FShowPanel:=Mode = grmTabsOnly;
  if Assigned(FOpen) AND (FOpen <> AGroup) then
  begin
    if Assigned(Context) AND Context.ControlContains(FOpen, Context.FocusedControl) then Context.SetFocus(Self);
    FOpen.Visible:=False;
  end;
  if AGroup.Presentation >= ggpCollapsed then FOpen:=AGroup else FOpen:=nil;
  LayoutFlyout;
  InvalidateLayout;
end;

procedure TGuiRibbon.ShowOverflow(AGroups: Boolean);
var
  I: Integer;
  G: TGuiRibbonGroup;
  R: TGuiRect;
begin
  RememberFocus;
  FMenu.ClearItems;
  FOverflow.Clear;
  FMenuGroups:=AGroups;
  if AGroups AND Assigned(FActive) then
  begin
    R:=ScreenRect(FMore);
    for I:=0 to FActive.GroupCount - 1 do
    begin
      G:=FActive.Groups[I];
      if G.Presentation <> ggpOverflow then Continue;
      FOverflow.Add(G);
      FMenu.Menu.Add(G.Caption, OverflowClick);
    end;
  end else
  begin
    R:=ScreenRect(FTabMore);
    for I:=0 to TabCount - 1 do
      if Tabs[I].Visible AND (Tabs[I].Bounds.Width <= 0) then
      begin
        FOverflow.Add(Tabs[I]);
        FMenu.Menu.Add(Tabs[I].Caption, OverflowClick);
      end;
  end;
  FMenu.PopupAt(GuiPoint(R.Left, R.Top + R.Height));
end;

procedure TGuiRibbon.OverflowClick(Sender: TObject);
var
  I: Integer;
begin
  for I:=0 to FMenu.Menu.Count - 1 do
    if FMenu.Menu[I] = Sender then
    begin
      if FMenuGroups then OpenGroup(TGuiRibbonGroup(FOverflow[I]))
      else
      begin
        ActiveTab:=TGuiRibbonTab(FOverflow[I]);
        FShowPanel:=Mode = grmTabsOnly;
      end;
      Exit;
    end;
end;

function TGuiRibbon.KeepCurrentFocusOnPointerDown: Boolean;
begin
  Result:=True;
end;

procedure TGuiRibbon.DoMouseDown(const AEvent: TGuiEvent);
begin
  if AEvent.Button = gmbLeft then ActivateAt(Local(AEvent.Position));
end;

procedure TGuiRibbon.ActivateAt(const P: TGuiPoint);
var
  I: Integer;
  G: TGuiRibbonGroup;
begin
  RememberFocus;
  FKeyTips:=False;
  if GuiRectContains(FTabMore, P) then
  begin
    ShowOverflow(False);
    Exit;
  end;
  for I:=0 to TabCount - 1 do
    if GuiRectContains(Tabs[I].Bounds, P) then
    begin
      FShowPanel:=(Mode = grmTabsOnly) AND (NOT FShowPanel OR (FActive <> Tabs[I]));
      FOpen:=nil;
      ActiveTab:=Tabs[I];
      InvalidateLayout;
      Exit;
    end;
  if NOT Assigned(FActive) then Exit;
  if GuiRectContains(FMore, P) then
  begin
    ShowOverflow(True);
    Exit;
  end;
  for I:=0 to FActive.GroupCount - 1 do
  begin
    G:=FActive.Groups[I];
    if (G.Presentation = ggpCollapsed) AND GuiRectContains(G.ButtonRect, P) then
    begin
      if FOpen = G then Dismiss else OpenGroup(G);
      Exit;
    end;
  end;
end;

procedure TGuiRibbon.StepTab(ADirection: Integer);
var
  Index, I: Integer;
begin
  if TabCount = 0 then Exit;
  Index:=FTabs.IndexOf(FActive);
  for I:=1 to TabCount do
  begin
    Index:=(Index + ADirection + TabCount) MOD TabCount;
    if Tabs[Index].Visible then
    begin
      ActiveTab:=Tabs[Index];
      Exit;
    end;
  end;
end;

procedure TGuiRibbon.EnterGroup(AGroup: TGuiRibbonGroup);
var
  I: Integer;
begin
  OpenGroup(AGroup);
  FKeyTips:=False;
  Arrange(Bounds);
  if NOT Assigned(Context) then Exit;
  for I:=0 to AGroup.ChildCount - 1 do
    if Context.SetFocus(AGroup.Children[I]) then Exit;
end;

function TGuiRibbon.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
var
  Target: TGuiControl;
begin
  Result:=False;
  if NOT Visible OR NOT Enabled OR (AEvent.Kind <> gekKeyDown) OR NOT Assigned(Context) then Exit;
  Target:=Context.FocusedControl;
  if (Target IS TGuiEdit) AND (TGuiEdit(Target).CompositionText <> '') then Exit;
  if ((AEvent.KeyCode = $400000E2) OR (AEvent.KeyCode = $40000043)) AND
    NOT (gemCtrl IN AEvent.Modifiers) AND NOT (gemShift IN AEvent.Modifiers) then
  begin
    RememberFocus;
    if FKeyTips then Dismiss
    else
    begin
      FKeyTips:=True;
      FGroupKeys:=False;
      Context.SetFocus(Self);
    end;
    AEvent.Handled:=True;
    Exit(True);
  end;
  if (AEvent.KeyCode = 27) AND (PopupOpen OR FKeyTips OR Context.ControlContains(Self, Target)) then
  begin
    Dismiss;
    AEvent.Handled:=True;
    Exit(True);
  end;
  Result:=inherited;
end;

procedure TGuiRibbon.HandleEvent(var AEvent: TGuiEvent);
var
  I: Integer;
  Key: String;
begin
  if AEvent.Kind <> gekKeyDown then
  begin
    inherited;
    Exit;
  end;
  AEvent.Handled:=True;
  case AEvent.KeyCode of
    27: Dismiss;
    $40000050: StepTab(-1);
    $4000004F: StepTab(1);
    13, $40000051:
    begin
      if Assigned(FActive) AND (FActive.GroupCount > 0) then EnterGroup(FActive.Groups[0]);
    end;
    else
    begin
      if FKeyTips AND (AEvent.KeyCode >= 32) AND (AEvent.KeyCode <= 126) then
      begin
        Key:=UpperCase(Char(AEvent.KeyCode));
        if FGroupKeys AND Assigned(FActive) AND (Key[1] >= '1') AND (Key[1] <= '9') then
        begin
          I:=Ord(Key[1]) - Ord('1');
          if I < FActive.GroupCount then EnterGroup(FActive.Groups[I]);
          Exit;
        end;
        for I:=0 to TabCount - 1 do
          if Tabs[I].Visible AND (Tabs[I].KeyTip = Key) then
          begin
            ActiveTab:=Tabs[I];
            FShowPanel:=Mode = grmTabsOnly;
            FGroupKeys:=True;
            InvalidateLayout;
            Exit;
          end;
      end;
      AEvent.Handled:=False;
    end;
  end;
end;

end.
