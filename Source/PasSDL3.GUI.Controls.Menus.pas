unit PasSDL3.GUI.Controls.Menus;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.Buttons;

type
  TGuiMenuItem = class
  private
    FChildren: TList;
    FActionLink: TGuiActionLink;
    FIcon: TGuiDrawable;
    FCaption: String;
    FEnabled: Boolean;
    FChecked: Boolean;
    FAutoCheck: Boolean;
    FSeparator: Boolean;
    FShortcutKey: Integer;
    FShortcutModifiers: TGuiEventModifiers;
    FShortcutText: String;
    FOnClick: TNotifyEvent;
    function GetAction: TGuiAction;
    procedure SetAction(AValue: TGuiAction);
    procedure ActionChanged(Sender: TObject);
    function GetCount: Integer;
    function GetItem(AIndex: Integer): TGuiMenuItem;
  public
    property Action: TGuiAction read GetAction write SetAction;
    property Icon: TGuiDrawable read FIcon write FIcon;
    property Caption: String read FCaption write FCaption;
    property Enabled: Boolean read FEnabled write FEnabled;
    property Checked: Boolean read FChecked write FChecked;
    property AutoCheck: Boolean read FAutoCheck write FAutoCheck;
    property Separator: Boolean read FSeparator write FSeparator;
    property ShortcutKey: Integer read FShortcutKey write FShortcutKey;
    property ShortcutModifiers: TGuiEventModifiers read FShortcutModifiers write FShortcutModifiers;
    property ShortcutText: String read FShortcutText write FShortcutText;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
    constructor Create(const ACaption: String);
    destructor Destroy; override;
    function Add(const ACaption: String; AOnClick: TNotifyEvent = nil): TGuiMenuItem;
    function AddSeparator: TGuiMenuItem;
    function ShortcutCaption: String;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: TGuiMenuItem read GetItem; default;
  end;

  TGuiMenuBar = class(TGuiPopupControl)
  private
    FRoots, FPath: TList;
    FHot, FFirst: array of Integer;
    FPopupWidths: array of TGuiFloat;
    FContextPopup: Boolean;
    FPopupPoint: TGuiPoint;
    procedure ItemsChanged(Sender: TObject);
    procedure PaintOpenMenus(ACanvas: TGuiCanvas);
    function TryMenuKey(var AEvent: TGuiEvent): Boolean;
    function RootMenu(AIndex: Integer): TGuiMenuItem;
    function PopupRect(ALevel: Integer): TGuiRect;
    function PopupIndex(const APoint: TGuiPoint; out ALevel: Integer): Integer;
    procedure OpenLevel(ALevel: Integer; AMenu: TGuiMenuItem);
    procedure OpenRoot(AIndex: Integer);
    procedure MoveRoot(ADirection: Integer);
    procedure ActivateItem(ALevel, AIndex: Integer);
    procedure MoveItem(ADirection: Integer);
  private
    FItems: TStringList;
    FSelectedIndex: Integer;
    FHoveredIndex: Integer;
    FItemWidth: TGuiFloat;
    FItemEdges: array of TGuiFloat;
    FShowBarBorder: Boolean;
    FPopupItemHeight: TGuiFloat;
    FMinPopupWidth: TGuiFloat;
    FMaxPopupWidth: TGuiFloat;
    FOnSelect: TGuiNotifyEvent;
    function ItemLeft(AIndex: Integer): TGuiFloat;
    procedure SetPopupItemHeight(AValue: TGuiFloat);
    procedure SetItemWidth(AValue: TGuiFloat);
    procedure SetSelectedIndex(AValue: Integer);
    function ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
  protected
    procedure ClosePopup; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsTopBar: Boolean; override;
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const ACaption: String): Integer;
    function AddMenu(const ACaption: String): TGuiMenuItem;
    { Refit after changing the menu captions or font. Setting ItemWidth restores uniform tabs. }
    function FitItems(ACanvas: TGuiCanvas; APadding: TGuiFloat = 14): TGuiFloat;
  public
    property PopupItemHeight: TGuiFloat read FPopupItemHeight write SetPopupItemHeight;
    property MinPopupWidth: TGuiFloat read FMinPopupWidth write FMinPopupWidth;
    property MaxPopupWidth: TGuiFloat read FMaxPopupWidth write FMaxPopupWidth;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    function PopupOpen: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    property Items: TStringList read FItems;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property HoveredIndex: Integer read FHoveredIndex;
    property ItemWidth: TGuiFloat read FItemWidth write SetItemWidth;
    property ShowBarBorder: Boolean read FShowBarBorder write FShowBarBorder;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

  TGuiPopupMenu = class(TGuiMenuBar)
  private
    FMenu: TGuiMenuItem;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure ClosePopup; override;
  public
    constructor Create; override;
    procedure ClearItems;
    procedure PopupAt(const APoint: TGuiPoint); override;
    property Menu: TGuiMenuItem read FMenu;
  end;

  TGuiDropDownButton = class(TGuiButton)
  private
    FDraggingPopupBar: Boolean;
    FPopupDragY: TGuiFloat;
    FPopupDragFirst: Integer;
    FFirstVisible: Integer;
    FItems: TStringList;
    FSelectedIndex: Integer;
    FDroppedDown: Boolean;
    FHoveredIndex: Integer;
    FItemHeight: TGuiFloat;
    FOnSelect: TGuiNotifyEvent;
    FSeparatorText: String;
    FSeparatorPressed: Boolean;
    procedure ItemsChanged(Sender: TObject);
    procedure SetSeparatorText(const AValue: String);
    procedure SetSelectedIndex(AValue: Integer);
    function PopupTrackRect: TGuiRect;
    function PopupThumbRect: TGuiRect;
    function HandlePopupScroll(var AEvent: TGuiEvent): Boolean;
    function DropDownRect: TGuiRect;
    function ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
  protected
    procedure ClosePopup; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function AddItem(const AText: String): Integer;
    function AddSeparator: Integer;
    function SuppressReleaseClick: Boolean; override;
    function IsSeparator(AIndex: Integer): Boolean;
    property SeparatorText: String read FSeparatorText write SetSeparatorText;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function PopupOpen: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    property Items: TStringList read FItems;
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    property DroppedDown: Boolean read FDroppedDown write FDroppedDown;
    property ItemHeight: TGuiFloat read FItemHeight write FItemHeight;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
  end;

implementation

uses PasSDL3.GUI.Grapheme, PasSDL3.GUI.Controls.Hotkeys;

function GuiMenuCaption(const AText: String): String;
var
  I: Integer;
begin
  Result:='';
  I:=1;
  while I <= Length(AText) do
  begin
    if AText[I] = '&' then
    begin
      Inc(I);
      if I > Length(AText) then
        Break;
    end;
    Result:=Result + AText[I];
    Inc(I);
  end;
end;

function GuiMenuMnemonic(const AText: String): Integer;
var
  I: Integer;
begin
  Result:=0;
  I:=1;
  while I < Length(AText) do
  begin
    if AText[I] = '&' then
    begin
      if AText[I + 1] <> '&' then
      begin
        Result:=Ord(UpCase(AText[I + 1]));
        Exit;
      end;
      Inc(I);
    end;
    Inc(I);
  end;
end;

function GuiMenuKey(AKey: Integer): Integer;
begin
  Result:=AKey;
  if (AKey >= Ord('a')) AND (AKey <= Ord('z')) then
    Dec(Result, 32);
end;

constructor TGuiDropDownButton.Create;
begin
  inherited Create;
  OverlayScrollBars:=True;
  FItems:=TStringList.Create;
  FItems.OnChange:=ItemsChanged;
  FSelectedIndex:=-1;
  FDroppedDown:=False;
  FHoveredIndex:=-1;
  FItemHeight:=30;
  Padding:=GuiBoxLTRB(10, 4, 26, 4);
end;

destructor TGuiDropDownButton.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TGuiDropDownButton.IsSeparator(AIndex: Integer): Boolean;
begin
  Result:=(FSeparatorText <> '') AND (AIndex >= 0) AND (AIndex < FItems.Count) AND (FItems[AIndex] = FSeparatorText);
end;

procedure TGuiDropDownButton.SetSeparatorText(const AValue: String);
begin
  if FSeparatorText = AValue then Exit;
  FSeparatorText:=AValue;
  ItemsChanged(Self);
end;

function TGuiDropDownButton.AddSeparator: Integer;
begin
  if FSeparatorText = '' then FSeparatorText:=#31;
  Result:=FItems.Add(FSeparatorText);
end;

function TGuiDropDownButton.AddItem(const AText: String): Integer;
begin
  Result:=FItems.Add(AText);
  if FSelectedIndex < 0 then FSelectedIndex:=GuiSelectableIndex(0, FItems.Count - 1, 1, IsSeparator);
end;

procedure TGuiDropDownButton.ItemsChanged(Sender: TObject);
begin
  FHoveredIndex:=-1;
  FSelectedIndex:=Min(FSelectedIndex, FItems.Count - 1);
  if IsSeparator(FSelectedIndex) then FSelectedIndex:=GuiSelectableIndex(FSelectedIndex, FItems.Count - 1, 1, IsSeparator);
  InvalidateLayout;
end;

procedure TGuiDropDownButton.SetSelectedIndex(AValue: Integer);
begin
  if AValue < -1 then
    AValue:=-1;

  if AValue >= FItems.Count then
    AValue:=FItems.Count - 1;

  if IsSeparator(AValue) OR (FSelectedIndex = AValue) then
    Exit;

  FSelectedIndex:=AValue;
  if FSelectedIndex < FFirstVisible then FFirstVisible:=Max(0, FSelectedIndex);
  if FSelectedIndex >= FFirstVisible + 6 then FFirstVisible:=FSelectedIndex - 5;

  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

function TGuiDropDownButton.PopupTrackRect: TGuiRect;
begin
  Result:=VerticalScrollTrack(DropDownRect, 1);
end;

function TGuiDropDownButton.PopupThumbRect: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(PopupTrackRect, Style.ClassicEdges), 6, FItems.Count, FFirstVisible);
end;

function TGuiDropDownButton.HandlePopupScroll(var AEvent: TGuiEvent): Boolean;
var
  Track, Thumb: TGuiRect;
  Limit: Integer;
begin
  Result:=False;
  Limit:=Max(0, FItems.Count - 6);
  FFirstVisible:=EnsureRange(FFirstVisible, 0, Limit);
  if (NOT FDroppedDown) OR (Limit = 0) OR
    (AEvent.Kind IN [gekCancel, gekBlur]) then FDraggingPopupBar:=False;
  if NOT FDroppedDown then Exit;
  Track:=PopupTrackRect;
  Thumb:=PopupThumbRect;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND
    (Limit > 0) AND GuiRectContains(Track, AEvent.Position) then
  begin
    if Style.ClassicEdges AND NOT GuiRectContains(Thumb, AEvent.Position) then
    begin
      FFirstVisible:=EnsureRange(FFirstVisible + Round(GuiScrollStep(Track, Thumb, AEvent.Position, 1, 6)), 0, Limit);
      FHoveredIndex:=-1;
      AEvent.Handled:=True;
      Exit(True);
    end;
    if NOT GuiRectContains(Thumb, AEvent.Position) then
      FFirstVisible:=EnsureRange(FFirstVisible + Round(GuiScrollOffsetFromThumbDelta(
        AEvent.Position.Y - Thumb.Top - Thumb.Height / 2,
        GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Limit)), 0, Limit);
    FDraggingPopupBar:=True;
    FPopupDragY:=AEvent.Position.Y;
    FPopupDragFirst:=FFirstVisible;
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseMove) AND FDraggingPopupBar then
  begin
    FFirstVisible:=EnsureRange(FPopupDragFirst + Round(GuiScrollOffsetFromThumbDelta(
      AEvent.Position.Y - FPopupDragY, GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, Limit)), 0, Limit);
    Result:=True;
  end
  else if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND FDraggingPopupBar then
  begin
    FDraggingPopupBar:=False;
    Result:=True;
  end;
  if Result then
  begin
    FHoveredIndex:=-1;
    AEvent.Handled:=True;
  end;
end;

function TGuiDropDownButton.DropDownRect: TGuiRect;
var
  Rect: TGuiRect;
  DropCount: Integer;
begin
  Rect:=AbsoluteBounds;
  DropCount:=FItems.Count;
  if DropCount > 6 then
    DropCount:=6;

  Result:=GuiRect(Rect.Left, Rect.Top + Rect.Height, Rect.Width, DropCount * FItemHeight);
end;

function TGuiDropDownButton.ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
begin
  Result:=-1;
  Rect:=DropDownRect;
  if (FItems.Count > 6) AND GuiRectContains(PopupTrackRect, APoint) then Exit;
  if NOT GuiRectContains(Rect, APoint) then
    Exit;

  if FItemHeight <= 0 then Exit;
  Result:=FFirstVisible + Trunc((APoint.Y - Rect.Top) / FItemHeight);
  if (Result < 0) OR (Result >= FItems.Count) then
    Result:=-1;
end;

procedure TGuiDropDownButton.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  States: TGuiControlVisualStates;
begin
  States:=[gcvsNormal];
  if Hovered then
    Include(States, gcvsHovered);

  if Pressed then
    Include(States, gcvsPressed);

  if Focused then
    Include(States, gcvsFocused);

  if NOT Enabled then
    Include(States, gcvsDisabled);

  Rect:=AbsoluteBounds;
  PaintButtonFace(ACanvas, Rect, States);
  DrawControlText(ACanvas, Caption, GuiInflateRect(Rect,
    GuiBoxLTRB(Padding.Left, Padding.Top, Max(Padding.Right, 30), Padding.Bottom)),
    GuiResolveTextColor(Style, States), TextHorizontalAlign, TextVerticalAlign);
  ACanvas.FillRect(GuiRect(Rect.Left + Rect.Width - 24, Rect.Top + 6, 1, Max(0, Rect.Height - 12)), Style.BorderColor);
  DrawControlChevron(ACanvas, GuiRect(Rect.Left + Rect.Width - 16, Rect.Top + (Rect.Height / 2) - 2, 8, 4), GuiResolveTextColor(Style, States));

  if Focused AND FocusVisible then
    GuiPaintFocusIndicator(ACanvas, Rect, Style);
end;

procedure TGuiDropDownButton.ClosePopup;
begin
  FDraggingPopupBar:=False;
  FDroppedDown:=False;
  FHoveredIndex:=-1;
end;

procedure TGuiDropDownButton.PaintOverlay(ACanvas: TGuiCanvas);
var
  DropRect: TGuiRect;
  ItemsRect: TGuiRect;
  ItemRect, TextRect: TGuiRect;
  Ink: TGuiColor;
  I, Hot: Integer;
begin
  if FDroppedDown then
  begin
    DropRect:=DropDownRect;
    Hot:=FHoveredIndex;
    if Hot < 0 then Hot:=FSelectedIndex;
    if Style.ClassicEdges then
    begin
      ACanvas.FillRect(DropRect, GuiColor(255, 255, 255));
      ACanvas.DrawBorder(DropRect, 1, Style.TextColor);
    end else
    begin
      PaintPopupShadow(ACanvas, DropRect);
      ACanvas.DrawSurface(Style.Background, DropRect, Style.CornerRadius);
      DrawControlBorder(ACanvas, DropRect, Style.BorderColor);
    end;
    ItemsRect:=GuiInflateRect(DropRect, GuiBox(1));
    if NOT OverlayScrollBars AND (FItems.Count > 6) then
      ItemsRect.Width:=Max(0, PopupTrackRect.Left - ItemsRect.Left);
    ACanvas.PushClipRect(ItemsRect);
    try
      FFirstVisible:=EnsureRange(FFirstVisible, 0, Max(0, FItems.Count - 6));
      for I:=FFirstVisible to Min(FItems.Count - 1, FFirstVisible + 5) do
      begin
        ItemRect:=GuiRect(ItemsRect.Left, DropRect.Top + ((I - FFirstVisible) * FItemHeight), ItemsRect.Width, FItemHeight);
        if IsSeparator(I) then
        begin
          PaintItemSeparator(ACanvas, ItemRect);
          Continue;
        end;
        Ink:=Style.TextColor;
        if Style.ClassicEdges then
        begin
          if I = Hot then
          begin
            ACanvas.FillRect(ItemRect, Style.FocusedBorderColor);
            Ink:=GuiColor(255, 255, 255);
          end;
        end else
        begin
          PaintItemBackground(ACanvas, ItemRect, I = FSelectedIndex);
          if (I = FHoveredIndex) AND (I <> FSelectedIndex) then ACanvas.DrawSurface(Style.HoverBackground, ItemRect, 0);
        end;

        TextRect:=ItemRect;
        if FItems.Count > 6 then
          TextRect.Width:=Max(0, PopupTrackRect.Left - 4 - TextRect.Left);
        ACanvas.PushClipRect(TextRect);
        try
          DrawControlText(ACanvas, FItems[I], GuiInflateRect(TextRect, GuiBoxLTRB(8, 2, 8, 2)), Ink, ghtaLeft, gvtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
      end;
    finally
      ACanvas.PopClipRect;
    end;
    if FItems.Count > 6 then
      PaintScrollBar(ACanvas, PopupTrackRect, PopupThumbRect, goVertical, FDraggingPopupBar, OverlayScrollBars);
  end;

  inherited PaintOverlay(ACanvas);
end;

function TGuiDropDownButton.PopupOpen: Boolean;
begin
  Result:=DroppedDown;
end;

function TGuiDropDownButton.SuppressReleaseClick: Boolean;
begin
  Result:=FSeparatorPressed OR inherited;
end;

procedure TGuiDropDownButton.HandleEvent(var AEvent: TGuiEvent);
var
  Index: Integer;
begin
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then FSeparatorPressed:=False;
  if HandlePopupScroll(AEvent) then Exit;
  if Enabled AND FDroppedDown AND (AEvent.Kind = gekKeyDown) then
  begin
    Index:=FHoveredIndex;
    if Index < 0 then Index:=FSelectedIndex;
    case AEvent.KeyCode of
      $40000052: Index:=GuiSelectableIndex(Index - 1, FItems.Count - 1, -1, IsSeparator);
      $40000051: Index:=GuiSelectableIndex(Index + 1, FItems.Count - 1, 1, IsSeparator);
      $4000004A: Index:=GuiSelectableIndex(0, FItems.Count - 1, 1, IsSeparator);
      $4000004D: Index:=GuiSelectableIndex(FItems.Count - 1, FItems.Count - 1, -1, IsSeparator);
      13, 32:
      begin
        AEvent.Handled:=True;
        if AEvent.KeyRepeat then Exit;
        ClosePopup;
        if Index >= 0 then SelectedIndex:=Index;
        Exit;
      end;
      else Index:=-1;
    end;
    if Index >= 0 then
    begin
      FHoveredIndex:=Index;
      FFirstVisible:=EnsureRange(FFirstVisible, Max(0, Index - 5), Index);
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  inherited HandleEvent(AEvent);

  case AEvent.Kind of
    gekMouseWheel:
      if FDroppedDown then
      begin
        FFirstVisible:=EnsureRange(FFirstVisible - Round(AEvent.Delta.Y), 0, Max(0, FItems.Count - 6));
        if Style.ClassicEdges then FHoveredIndex:=-1;
        AEvent.Handled:=True;
      end;
    gekBlur:
    begin
      FDroppedDown:=False;
      FHoveredIndex:=-1;
    end;

    gekMouseLeave:
    begin
      if NOT FDroppedDown OR Style.ClassicEdges then
        FHoveredIndex:=-1;
    end;

    gekMouseMove:
    begin
      if FDroppedDown then
      begin
        FHoveredIndex:=ItemIndexAtPoint(AEvent.Position);
        if IsSeparator(FHoveredIndex) then FHoveredIndex:=-1;
        AEvent.Handled:=True;
      end;
    end;

    gekMouseDown:
    begin
      if AEvent.Button <> gmbLeft then Exit;
      if FDroppedDown then
      begin
        Index:=ItemIndexAtPoint(AEvent.Position);
        if Index >= 0 then
        begin
          AEvent.Handled:=True;
          FSeparatorPressed:=IsSeparator(Index);
          if FSeparatorPressed then Exit;
          ClosePopup;
          SelectedIndex:=Index;
          Exit;
        end else
          FDroppedDown:=False;
      end else
      begin
        FDroppedDown:=True;
        FHoveredIndex:=ItemIndexAtPoint(AEvent.Position);
        if IsSeparator(FHoveredIndex) then FHoveredIndex:=-1;
      end;

      AEvent.Handled:=True;
    end;

    gekKeyDown:
    begin
      case AEvent.KeyCode of
        13, 32:
        begin
          FDroppedDown:=NOT FDroppedDown;
          if NOT FDroppedDown then
            FHoveredIndex:=-1;

          AEvent.Handled:=True;
        end;

        27:
        begin
          FDroppedDown:=False;
          FHoveredIndex:=-1;
          AEvent.Handled:=True;
        end;
      end;
    end;
  end;
end;

function TGuiDropDownButton.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited HitTestOverlay(APoint);

  if Assigned(Result) then
    Exit;

  if FDroppedDown AND Visible AND Enabled AND GuiRectContains(DropDownRect, APoint) then
    Result:=Self;
end;

function TGuiMenuItem.ShortcutCaption: String;
begin
  Result:=ShortcutText;
  if Result <> '' then Exit;
  if ShortcutKey = 0 then Exit;
  Result:=TGuiHotkeyEdit.FormatShortcut(0, ShortcutModifiers);
  case ShortcutKey of
    13: Result:=Result + 'Enter';
    27: Result:=Result + 'Esc';
    32: Result:=Result + 'Space';
    127: Result:=Result + 'Del';
    $4000003A..$40000045: Result:=Result + 'F' + IntToStr(ShortcutKey - $4000003A + 1);
    else
      if (ShortcutKey >= 33) AND (ShortcutKey <= 126) then Result:=Result + Char(GuiMenuKey(ShortcutKey))
      else Result:=Result + IntToStr(ShortcutKey);
  end;
end;

function TGuiMenuBar.TryMenuKey(var AEvent: TGuiEvent): Boolean;
var I: Integer;
Item: TGuiMenuItem;
Handler: TNotifyEvent;
  function FindShortcut(AMenu: TGuiMenuItem): TGuiMenuItem;
  var J: Integer;
  begin
    Result:=nil;
    if NOT Assigned(AMenu) OR NOT AMenu.Enabled OR AMenu.Separator then Exit;
    if (AMenu.Count = 0) AND (AMenu.ShortcutKey <> 0) AND
      (GuiMenuKey(AMenu.ShortcutKey) = GuiMenuKey(AEvent.KeyCode)) AND
      (AMenu.ShortcutModifiers = AEvent.Modifiers) then
      begin
        Result:=AMenu;
        Exit;
      end;
    for J:=0 to AMenu.Count - 1 do
    begin
      Result:=FindShortcut(AMenu[J]);
      if Assigned(Result) then Exit;
    end;
  end;
begin
  Result:=False;
  if NOT Visible OR NOT Enabled OR (AEvent.Kind <> gekKeyDown) then Exit;
  if NOT (Self IS TGuiPopupMenu) AND
    ((AEvent.Modifiers = [gemAlt]) OR ((AEvent.KeyCode = $40000043) AND (AEvent.Modifiers = []))) then
    for I:=0 to FItems.Count - 1 do
      if ((GuiMenuMnemonic(FItems[I]) <> 0) AND (GuiMenuMnemonic(FItems[I]) = GuiMenuKey(AEvent.KeyCode))) OR
        ((AEvent.KeyCode = $40000043) AND (I = Max(0, FSelectedIndex))) then
      begin
        Item:=RootMenu(I);
        if Assigned(Item) AND NOT Item.Enabled then Continue;
        if Assigned(Context) then Context.SetFocus(Self);
        OpenRoot(I);
        MoveItem(1);
        AEvent.Handled:=True;
        Result:=True;
        Exit;
      end;
  { Unmodified printable keys belong to text entry, not global accelerators. }
  if (AEvent.Modifiers = []) AND (AEvent.KeyCode < $4000003A) then Exit;
  for I:=0 to FItems.Count - 1 do
  begin
    Item:=FindShortcut(RootMenu(I));
    if Assigned(Item) then
    begin
      AEvent.Handled:=True;
      Result:=True;
      if Item.AutoCheck then Item.Checked:=NOT Item.Checked;
      Handler:=Item.OnClick;
      ClosePopup;
      if Assigned(Handler) then Handler(Item);
      Exit;
    end;
  end;
end;

constructor TGuiPopupMenu.Create;
begin
  inherited Create;
  FMenu:=AddMenu('');
  CanFocus:=False;
  Bounds:=GuiRect(0, 0, 0, 0);
end;

procedure TGuiPopupMenu.PaintSelf(ACanvas: TGuiCanvas);
begin
end;

procedure TGuiPopupMenu.ClosePopup;
begin
  inherited ClosePopup;
  CanFocus:=False;
end;

procedure TGuiPopupMenu.ClearItems;
var
  I: Integer;
begin
  ClosePopup;
  for I:=0 to FMenu.Count - 1 do FMenu[I].Free;
  FMenu.FChildren.Clear;
end;

procedure TGuiPopupMenu.PopupAt(const APoint: TGuiPoint);
begin
  if NOT Assigned(Context) OR NOT Enabled OR NOT Visible OR NOT FMenu.Enabled OR (FMenu.Count = 0) then Exit;
  if Assigned(Context.ModalControl) AND NOT Context.ControlContains(Context.ModalControl, Self) then Exit;
  if KeepCurrentFocusOnPointerDown then Context.ClosePopups(Self) else Context.CancelInput;
  FContextPopup:=True;
  FPopupPoint:=APoint;
  FSelectedIndex:=0;
  OpenLevel(0, FMenu);
  if KeepCurrentFocusOnPointerDown then Exit;
  CanFocus:=True;
  Context.SetFocus(Self);
end;

function TGuiMenuBar.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
begin
  Result:=False;
  if NOT Visible OR NOT Enabled then
    Exit;
  Result:=TryMenuKey(AEvent);
  if NOT Result then
    Result:=inherited DispatchShortcut(AEvent);
end;

function TGuiMenuItem.GetAction: TGuiAction;
begin
  if Assigned(FActionLink) then Result:=FActionLink.Action else Result:=nil;
end;

procedure TGuiMenuItem.SetAction(AValue: TGuiAction);
begin
  if NOT Assigned(FActionLink) then FActionLink:=TGuiActionLink.Create(ActionChanged);
  FActionLink.Action:=AValue;
end;

procedure TGuiMenuItem.ActionChanged(Sender: TObject);
begin
  if NOT Assigned(Action) then
  begin
    Enabled:=False;
    Checked:=False;
    Icon:=GuiEmptyDrawable;
    ShortcutText:='';
    Exit;
  end;
  Caption:=StringReplace(Action.Caption, '&', '&&', [rfReplaceAll]);
  Icon:=Action.Icon;
  Enabled:=Action.Enabled;
  Checked:=Action.Checked;
  ShortcutText:=Action.ShortcutText;
  { The router owns the shortcut scope and repeat policy. }
  ShortcutKey:=0;
  AutoCheck:=False;
end;

constructor TGuiMenuItem.Create(const ACaption: String);
begin
  inherited Create;
  Caption:=ACaption;
  Enabled:=True;
  FChildren:=TList.Create;
end;

destructor TGuiMenuItem.Destroy;
var I: Integer;
begin
  FActionLink.Free;
  for I:=0 to Count - 1 do Items[I].Free;
  FChildren.Free;
  inherited Destroy;
end;

function TGuiMenuItem.GetCount: Integer;
begin
  Result:=FChildren.Count;
end;

function TGuiMenuItem.GetItem(AIndex: Integer): TGuiMenuItem;
begin
  Result:=TGuiMenuItem(FChildren[AIndex]);
end;

function TGuiMenuItem.Add(const ACaption: String; AOnClick: TNotifyEvent): TGuiMenuItem;
begin
  Result:=TGuiMenuItem.Create(ACaption);
  Result.OnClick:=AOnClick;
  FChildren.Add(Result);
end;

function TGuiMenuItem.AddSeparator: TGuiMenuItem;
begin
  Result:=Add('');
  Result.Separator:=True;
  Result.Enabled:=False;
end;

procedure TGuiMenuBar.ItemsChanged(Sender: TObject);
begin
  SetLength(FItemEdges, 0);
  ClosePopup;
  FSelectedIndex:=Min(FSelectedIndex, FItems.Count - 1);
end;

function TGuiMenuBar.AddMenu(const ACaption: String): TGuiMenuItem;
begin
  Result:=TGuiMenuItem.Create(ACaption);
  FRoots.Add(Result);
  FItems.AddObject(ACaption, Result);
  if FSelectedIndex < 0 then FSelectedIndex:=0;
end;

function TGuiMenuBar.RootMenu(AIndex: Integer): TGuiMenuItem;
begin
  Result:=nil;
  if (AIndex >= 0) AND (AIndex < FItems.Count) AND
    (FRoots.IndexOf(FItems.Objects[AIndex]) >= 0) then Result:=TGuiMenuItem(FItems.Objects[AIndex]);
end;

procedure TGuiMenuBar.ClosePopup;
begin
  FPath.Clear;
  SetLength(FHot, 0);
  SetLength(FFirst, 0);
end;

procedure TGuiMenuBar.OpenLevel(ALevel: Integer; AMenu: TGuiMenuItem);
var
  I, CaptionCount, ShortcutCount: Integer;
  Width: TGuiFloat;
begin
  FPath.Count:=ALevel;
  FPath.Add(AMenu);
  SetLength(FHot, ALevel + 1);
  SetLength(FFirst, ALevel + 1);
  FHot[ALevel]:=-1;
  FFirst[ALevel]:=0;
  CaptionCount:=0;
  ShortcutCount:=0;
  for I:=0 to AMenu.Count - 1 do
  begin
    CaptionCount:=Max(CaptionCount, High(GuiGraphemeBoundaries(GuiMenuCaption(AMenu[I].Caption))));
    ShortcutCount:=Max(ShortcutCount, High(GuiGraphemeBoundaries(AMenu[I].ShortcutCaption)));
  end;
  Width:=Max(MinPopupWidth, (CaptionCount + ShortcutCount) * 8 + 60);
  if ShortcutCount > 0 then Width:=Width + 24;
  SetLength(FPopupWidths, ALevel + 1);
  FPopupWidths[ALevel]:=Min(Max(MinPopupWidth, MaxPopupWidth), Width);
end;

procedure TGuiMenuBar.OpenRoot(AIndex: Integer);
var Menu: TGuiMenuItem;
begin
  ClosePopup;
  FContextPopup:=False;
  Menu:=RootMenu(AIndex);
  if Assigned(Menu) AND NOT Menu.Enabled then Exit;
  FSelectedIndex:=AIndex;
  if Assigned(Menu) AND (Menu.Count > 0) then OpenLevel(0, Menu);
end;

procedure TGuiMenuBar.MoveRoot(ADirection: Integer);
var I, Index: Integer;
Menu: TGuiMenuItem;
begin
  if FItems.Count = 0 then Exit;
  Index:=FSelectedIndex;
  for I:=1 to FItems.Count do
  begin
    Index:=(Index + ADirection + FItems.Count) MOD FItems.Count;
    Menu:=RootMenu(Index);
    if (NOT Assigned(Menu)) OR Menu.Enabled then
    begin
      OpenRoot(Index);
      MoveItem(1);
      Exit;
    end;
  end;
end;

function TGuiMenuBar.PopupRect(ALevel: Integer): TGuiRect;
var ParentRect, Screen: TGuiRect;
Menu: TGuiMenuItem;
begin
  Menu:=TGuiMenuItem(FPath[ALevel]);
  Screen:=GuiRect(0, 0, 100000, 100000);
  if Assigned(Context) then Screen:=Context.Root.AbsoluteBounds;
  Result:=GuiRect(AbsoluteBounds.Left + ItemLeft(FSelectedIndex),
    AbsoluteBounds.Top + AbsoluteBounds.Height, Min(FPopupWidths[ALevel], Screen.Width),
    Min(Menu.Count * FPopupItemHeight + 8, Max(0, Screen.Height)));
  if (ALevel = 0) AND FContextPopup then
  begin
    Result.Left:=FPopupPoint.X;
    Result.Top:=FPopupPoint.Y;
  end;
  if ALevel > 0 then
  begin
    ParentRect:=PopupRect(ALevel - 1);
    Result.Left:=ParentRect.Left + ParentRect.Width;
    Result.Top:=ParentRect.Top + 4 + (FHot[ALevel - 1] - FFirst[ALevel - 1]) * FPopupItemHeight;
    if Result.Left + Result.Width > Screen.Left + Screen.Width then Result.Left:=ParentRect.Left - Result.Width;
  end;
  Result.Left:=EnsureRange(Result.Left, Screen.Left, Max(Screen.Left, Screen.Left + Screen.Width - Result.Width));
  Result.Top:=EnsureRange(Result.Top, Screen.Top, Max(Screen.Top, Screen.Top + Screen.Height - Result.Height));
end;

function TGuiMenuBar.PopupIndex(const APoint: TGuiPoint; out ALevel: Integer): Integer;
var I: Integer;
R: TGuiRect;
begin
  Result:=-1;
  ALevel:=-1;
  for I:=FPath.Count - 1 downto 0 do
  begin
    R:=PopupRect(I);
    if GuiRectContains(R, APoint) then
    begin
      ALevel:=I;
      if (APoint.Y < R.Top + 4) OR (APoint.Y >= R.Top + R.Height - 4) then Exit;
      Result:=FFirst[I] + Floor((APoint.Y - R.Top - 4) / FPopupItemHeight);
      if Result >= TGuiMenuItem(FPath[I]).Count then Result:=-1;
      Exit;
    end;
  end;
end;

function TGuiMenuBar.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
var Level: Integer;
begin
  Result:=inherited HitTestOverlay(APoint);
  if Assigned(Result) OR NOT Visible OR NOT Enabled then Exit;
  PopupIndex(APoint, Level);
  if Level >= 0 then Result:=Self;
end;

procedure TGuiMenuBar.ActivateItem(ALevel, AIndex: Integer);
var Item: TGuiMenuItem;
Handler: TNotifyEvent;
Link: TGuiActionLink;
begin
  if (ALevel < 0) OR (ALevel >= FPath.Count) then Exit;
  if (AIndex < 0) OR (AIndex >= TGuiMenuItem(FPath[ALevel]).Count) then Exit;
  Item:=TGuiMenuItem(FPath[ALevel])[AIndex];
  if NOT Item.Enabled OR Item.Separator then Exit;
  FHot[ALevel]:=AIndex;
  if Item.Count > 0 then
  begin
    OpenLevel(ALevel + 1, Item);
    MoveItem(1);
    Exit;
  end;
  if Item.AutoCheck then Item.Checked:=NOT Item.Checked;
  Handler:=Item.OnClick;
  Link:=nil;
  try
    { Restoring focus may close the document that owns the command. }
    if Assigned(Item.Action) then
    begin
      Link:=TGuiActionLink.Create(nil);
      Link.Action:=Item.Action;
    end;
    ClosePopup;
    if (Self IS TGuiPopupMenu) AND Assigned(Context) AND (Context.FocusedControl = Self) then Context.RestoreFocus;
    if Assigned(Link) then
    begin
      if Assigned(Link.Action) then Link.Action.Execute;
    end
    else if Assigned(Handler) then Handler(Item);
  finally
    Link.Free;
  end;
end;

procedure TGuiMenuBar.MoveItem(ADirection: Integer);
var Level, I, Index, VisibleRows: Integer;
Menu: TGuiMenuItem;
R: TGuiRect;
begin
  Level:=FPath.Count - 1;
  if Level < 0 then Exit;
  Menu:=TGuiMenuItem(FPath[Level]);
  if Menu.Count = 0 then Exit;
  Index:=FHot[Level];
  if (Index < 0) AND (ADirection < 0) then Index:=0;
  for I:=1 to Menu.Count do
  begin
    Index:=(Index + ADirection + Menu.Count) MOD Menu.Count;
    if Menu[Index].Enabled AND NOT Menu[Index].Separator then
    begin
      FHot[Level]:=Index;
      R:=PopupRect(Level);
      VisibleRows:=Max(1, Floor((R.Height - 8) / FPopupItemHeight));
      if Index < FFirst[Level] then FFirst[Level]:=Index;
      if Index >= FFirst[Level] + VisibleRows then FFirst[Level]:=Index - VisibleRows + 1;
      Exit;
    end;
  end;
end;

procedure TGuiMenuBar.PaintOverlay(ACanvas: TGuiCanvas);
var
  SavedFont: String;
begin
  if NOT Visible OR NOT Enabled then Exit;
  if FPath.Count > 0 then
  begin
    SavedFont:=ACanvas.FontName;
    ACanvas.FontName:=FontName;
    try
      PaintOpenMenus(ACanvas);
    finally
      ACanvas.FontName:=SavedFont;
    end;
  end;
  inherited PaintOverlay(ACanvas);
end;

procedure TGuiMenuBar.PaintOpenMenus(ACanvas: TGuiCanvas);
var Width, ShortcutWidth, CaptionWidth, Gap: TGuiFloat;
  Level, I: Integer;
  Menu, Item: TGuiMenuItem;
  R, Row, TextRect: TGuiRect;
  Middle: TGuiFloat;
  Color: TGuiColor;
begin
  for Level:=0 to FPath.Count - 1 do
  begin
    Menu:=TGuiMenuItem(FPath[Level]);
    CaptionWidth:=0;
    ShortcutWidth:=0;
    for I:=0 to Menu.Count - 1 do
    begin
      Item:=Menu[I];
      if Item.Separator then Continue;
      CaptionWidth:=Max(CaptionWidth, Ceil(ACanvas.MeasureText(GuiMenuCaption(Item.Caption)).Width));
      if Item.ShortcutCaption <> '' then
        ShortcutWidth:=Max(ShortcutWidth, Ceil(ACanvas.MeasureText(Item.ShortcutCaption).Width));
    end;
    Gap:=0;
    if ShortcutWidth > 0 then Gap:=24;
    { 8 px popup padding, 26 px check column, 24 px submenu arrow and 2 px ink allowance. }
    Width:=Max(Max(80, MinPopupWidth), CaptionWidth + ShortcutWidth + Gap + 60);
    FPopupWidths[Level]:=Min(Max(Max(80, MinPopupWidth), MaxPopupWidth), Width);
    R:=PopupRect(Level);
    ShortcutWidth:=Min(ShortcutWidth, Max(0, R.Width - 60 - Gap - 32));
    if ShortcutWidth = 0 then Gap:=0;
    PaintPopupShadow(ACanvas, R);
    ACanvas.DrawSurface(Style.Background, R, Style.CornerRadius);
    DrawControlBorder(ACanvas, R, Style.BorderColor);
    ACanvas.PushClipRect(GuiInflateRect(R, GuiBox(4)));
    try
      for I:=FFirst[Level] to Menu.Count - 1 do
      begin
        Row:=GuiRect(R.Left + 4, R.Top + 4 + (I - FFirst[Level]) * FPopupItemHeight, R.Width - 8, FPopupItemHeight);
        if Row.Top >= R.Top + R.Height - 4 then Break;
        Item:=Menu[I];
        Middle:=Row.Top + Row.Height / 2;
        if Item.Separator then
          ACanvas.FillRect(GuiRect(Row.Left + 8, Middle - 1, Max(0, Row.Width - 16), 1), Style.BorderColor)
        else
        begin
          Color:=Style.TextColor;
          if (I = FHot[Level]) AND Item.Enabled then
          begin
            if Style.ClassicEdges then
            begin
              Color:=GuiColor(255, 255, 255);
              ACanvas.FillRect(Row, Style.FocusedBorderColor);
            end else
              ACanvas.DrawSurface(Style.Selection, Row, Min(4, Style.CornerRadius));
          end;
          if NOT Item.Enabled then Color:=GuiResolveTextColor(Style, [gcvsDisabled]);
          TextRect:=GuiInflateRect(Row, GuiBoxLTRB(26, 2, 24 + ShortcutWidth + Gap, 2));
          ACanvas.PushClipRect(TextRect);
          try
            DrawControlText(ACanvas, ACanvas.FitCaption(GuiMenuCaption(Item.Caption), TextRect.Width), TextRect, Color, ghtaLeft, gvtaCenter);
          finally
            ACanvas.PopClipRect;
          end;
          if (ShortcutWidth > 0) AND (Item.ShortcutCaption <> '') then
          begin
            TextRect:=GuiRect(Row.Left + Row.Width - 24 - ShortcutWidth, Row.Top, ShortcutWidth, Row.Height);
            DrawControlText(ACanvas, ACanvas.FitCaption(Item.ShortcutCaption, ShortcutWidth),
              TextRect, Style.DisabledTextColor, ghtaLeft, gvtaCenter);
          end;
          if Item.Icon.Kind <> gdkNone then
          begin
            if Item.Checked then ACanvas.DrawRoundedBorder(GuiRect(Row.Left + 3, Row.Top + (Row.Height - 20) / 2, 20, 20), 3, 1, Color);
            ACanvas.DrawDrawable(Item.Icon, GuiRect(Row.Left + 5, Row.Top + (Row.Height - 16) / 2, 16, 16));
          end else
          if Item.Checked then
          begin
            ACanvas.DrawLine(GuiPoint(Row.Left + 8, Middle), GuiPoint(Row.Left + 12, Middle + 4), 2, Color);
            ACanvas.DrawLine(GuiPoint(Row.Left + 12, Middle + 4), GuiPoint(Row.Left + 19, Middle - 4), 2, Color);
          end;
          if Item.Count > 0 then
          begin
            ACanvas.DrawLine(GuiPoint(Row.Left + Row.Width - 17, Middle - 4), GuiPoint(Row.Left + Row.Width - 13, Middle), 1.5, Color);
            ACanvas.DrawLine(GuiPoint(Row.Left + Row.Width - 13, Middle), GuiPoint(Row.Left + Row.Width - 17, Middle + 4), 1.5, Color);
          end;
        end;
      end;
    finally
      ACanvas.PopClipRect;
    end;
  end;
end;

function TGuiMenuBar.IsTopBar: Boolean;
begin
  Result:=Align = gaTop;
end;

constructor TGuiMenuBar.Create;
begin
  inherited Create;
  FPopupItemHeight:=28;
  MinPopupWidth:=180;
  MaxPopupWidth:=420;
  FRoots:=TList.Create;
  FPath:=TList.Create;
  FItems:=TStringList.Create;
  FItems.OnChange:=ItemsChanged;
  FSelectedIndex:=-1;
  FHoveredIndex:=-1;
  FItemWidth:=76;
  FShowBarBorder:=True;
  CanFocus:=True;
  TabStop:=True;
  ShowFocus:=True;
  Padding:=GuiBox(0);
end;

destructor TGuiMenuBar.Destroy;
var I: Integer;
begin
  FItems.OnChange:=nil;
  for I:=0 to FRoots.Count - 1 do TObject(FRoots[I]).Free;
  FRoots.Free;
  FPath.Free;
  FItems.Free;
  inherited Destroy;
end;

function TGuiMenuBar.AddItem(const ACaption: String): Integer;
begin
  Result:=FItems.Add(ACaption);
  if FSelectedIndex < 0 then
    FSelectedIndex:=0;

  InvalidateLayout;
end;

procedure TGuiMenuBar.SetSelectedIndex(AValue: Integer);
begin
  if AValue < -1 then
    AValue:=-1;

  if AValue >= FItems.Count then
    AValue:=FItems.Count - 1;

  if FSelectedIndex = AValue then
    Exit;

  ClosePopup;
  FSelectedIndex:=AValue;

  if Assigned(FOnSelect) then
    FOnSelect(Self);
end;

function TGuiMenuBar.FitItems(ACanvas: TGuiCanvas; APadding: TGuiFloat): TGuiFloat;
var
  I: Integer;
  SavedFont: String;
begin
  SavedFont:=ACanvas.FontName;
  try
    if FontName <> '' then ACanvas.FontName:=FontName;
    SetLength(FItemEdges, FItems.Count + 1);
    FItemEdges[0]:=0;
    for I:=0 to FItems.Count - 1 do
      FItemEdges[I + 1]:=FItemEdges[I] + Ceil(ACanvas.MeasureText(GuiMenuCaption(FItems[I])).Width + 2 * Max(10, APadding));
    Result:=FItemEdges[FItems.Count];
  finally
    ACanvas.FontName:=SavedFont;
  end;
end;

procedure TGuiMenuBar.SetPopupItemHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 1) OR (AValue > 10000) then
    raise EArgumentOutOfRangeException.Create('Popup item height must be between 1 and 10000');
  FPopupItemHeight:=AValue;
end;

procedure TGuiMenuBar.SetItemWidth(AValue: TGuiFloat);
begin
  FItemWidth:=AValue;
  SetLength(FItemEdges, 0);
end;

function TGuiMenuBar.ItemLeft(AIndex: Integer): TGuiFloat;
begin
  if (AIndex >= 0) AND (AIndex <= FItems.Count) AND (Length(FItemEdges) = FItems.Count + 1) then
    Exit(FItemEdges[AIndex]);
  Result:=AIndex * FItemWidth;
end;

function TGuiMenuBar.ItemIndexAtPoint(const APoint: TGuiPoint): Integer;
var
  Rect: TGuiRect;
  I: Integer;
begin
  Result:=-1;
  Rect:=AbsoluteBounds;
  if NOT GuiRectContains(Rect, APoint) then Exit;
  for I:=0 to FItems.Count - 1 do
    if APoint.X < Rect.Left + ItemLeft(I + 1) then Exit(I);
end;

procedure TGuiMenuBar.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  Rect: TGuiRect;
  ItemRect: TGuiRect;
  States: TGuiControlVisualStates;
begin
  Rect:=AbsoluteBounds;
  ACanvas.FillRect(Rect, Style.BackgroundColor);

  { A bar that is too narrow must not paint over its neighbours. }
  ACanvas.PushClipRect(Rect);
  for I:=0 to FItems.Count - 1 do
  begin
    States:=[gcvsNormal];
    if (I = FSelectedIndex) AND (FPath.Count > 0) then
      Include(States, gcvsChecked)
    else
    if I = FHoveredIndex then
      Include(States, gcvsHovered);

    if NOT Enabled OR (Assigned(RootMenu(I)) AND NOT RootMenu(I).Enabled) then
      Include(States, gcvsDisabled);

    ItemRect:=GuiRect(Rect.Left + ItemLeft(I), Rect.Top, ItemLeft(I + 1) - ItemLeft(I), Rect.Height);
    ACanvas.DrawSurface(GuiResolveBackgroundDrawable(Style, States), ItemRect, Style.CornerRadius);
    DrawControlText(ACanvas, GuiMenuCaption(FItems[I]),
      GuiInflateRect(ItemRect, GuiBoxLTRB(10, 2, 10, 2)),
      GuiResolveTextColor(Style, States), TextHorizontalAlign, TextVerticalAlign);
  end;
  ACanvas.PopClipRect;

  if FShowBarBorder then
  begin
    ACanvas.FillRect(GuiRect(Rect.Left, Rect.Top, Rect.Width, 1), Style.BorderColor);
    ACanvas.FillRect(GuiRect(Rect.Left, Rect.Top, 1, Rect.Height), Style.BorderColor);
    ACanvas.FillRect(GuiRect(Rect.Left + Rect.Width - 1, Rect.Top, 1, Rect.Height), Style.BorderColor);
    ACanvas.FillRect(GuiRect(Rect.Left, Rect.Top + Rect.Height - 1, Rect.Width, 1), Style.BorderColor);
  end;

  if Focused AND FocusVisible then
    GuiPaintFocusIndicator(ACanvas, Rect, Style);
end;

function TGuiMenuBar.PopupOpen: Boolean;
begin
  Result:=FPath.Count > 0;
end;

procedure TGuiMenuBar.HandleEvent(var AEvent: TGuiEvent);
var
  Index, Level, Direction, VisibleRows: Integer;
  Item: TGuiMenuItem;
  R: TGuiRect;
begin
  inherited HandleEvent(AEvent);
  if (AEvent.Kind = gekKeyDown) AND (FPath.Count > 0) AND
    ((AEvent.Modifiers = []) OR (AEvent.Modifiers = [gemAlt])) then
  begin
    Level:=FPath.Count - 1;
    for Index:=0 to TGuiMenuItem(FPath[Level]).Count - 1 do
    begin
      Item:=TGuiMenuItem(FPath[Level])[Index];
      if Item.Enabled AND NOT Item.Separator AND (GuiMenuMnemonic(Item.Caption) <> 0) AND
        (GuiMenuMnemonic(Item.Caption) = GuiMenuKey(AEvent.KeyCode)) then
      begin
        AEvent.Handled:=True;
        ActivateItem(Level, Index);
        Exit;
      end;
    end;
  end;
  case AEvent.Kind of
    gekCancel, gekBlur: ClosePopup;
    gekMouseLeave: FHoveredIndex:=-1;
    gekMouseMove, gekMouseDown:
    begin
      Index:=PopupIndex(AEvent.Position, Level);
      if Level >= 0 then
      begin
        if (AEvent.Kind = gekMouseDown) AND (AEvent.Button <> gmbLeft) then Exit;
        FHoveredIndex:=-1;
        AEvent.Handled:=True;
        if Index < 0 then Exit;
        Item:=TGuiMenuItem(FPath[Level])[Index];
        if NOT Item.Enabled OR Item.Separator then
        begin
          FPath.Count:=Level + 1;
          FHot[Level]:=-1;
          Exit;
        end;
        FHot[Level]:=Index;
        if Item.Count > 0 then
        begin
          if (FPath.Count <= Level + 1) OR (FPath[Level + 1] <> Pointer(Item)) then
            OpenLevel(Level + 1, Item)
          else
          begin
            FPath.Count:=Level + 2;
            FHot[Level + 1]:=-1;
          end;
        end else
        begin
          FPath.Count:=Level + 1;
          if AEvent.Kind = gekMouseDown then ActivateItem(Level, Index);
        end;
        Exit;
      end;
      Index:=ItemIndexAtPoint(AEvent.Position);
      FHoveredIndex:=Index;
      Item:=RootMenu(Index);
      { The bar and its popup share one hit target. A press on unused bar
        space is still outside the menu, even while a submenu is open. }
      if (Index < 0) OR (Assigned(Item) AND NOT Item.Enabled) OR
        ((AEvent.Kind = gekMouseDown) AND (AEvent.Button <> gmbLeft)) then
      begin
        if (AEvent.Kind = gekMouseDown) AND PopupOpen then
        begin
          ClosePopup;
          AEvent.Handled:=True;
        end;
        Exit;
      end;
      if AEvent.Kind = gekMouseDown then
      begin
        AEvent.Handled:=True;
        if (FPath.Count > 0) AND (FSelectedIndex = Index) then ClosePopup
        else
        begin
          OpenRoot(Index);
          if Assigned(FOnSelect) then FOnSelect(Self);
        end;
      end
      else if (FPath.Count > 0) AND (FSelectedIndex <> Index) then OpenRoot(Index);
    end;
    gekMouseWheel:
    begin
      PopupIndex(AEvent.Position, Level);
      if Level < 0 then Exit;
      FPath.Count:=Level + 1;
      R:=PopupRect(Level);
      VisibleRows:=Max(1, Floor((R.Height - 8) / FPopupItemHeight));
      FFirst[Level]:=EnsureRange(FFirst[Level] - Round(AEvent.Delta.Y), 0,
        Max(0, TGuiMenuItem(FPath[Level]).Count - VisibleRows));
      FHot[Level]:=-1;
      AEvent.Handled:=True;
    end;
    gekKeyDown:
    begin
      if FItems.Count = 0 then Exit;
      Level:=FPath.Count - 1;
      case AEvent.KeyCode of
        27:
          if Level > 0 then FPath.Count:=Level else ClosePopup;
        9:
        begin
          ClosePopup;
          Exit;
        end;
        13, 32:
          if Level < 0 then
          begin
            OpenRoot(Max(0, FSelectedIndex));
            MoveItem(1);
          end
          else
          begin
            AEvent.Handled:=True;
            ActivateItem(Level, FHot[Level]);
            Exit;
          end;
        $40000051, $40000052:
        begin
          Direction:=1;
          if AEvent.KeyCode = $40000052 then Direction:=-1;
          if Level < 0 then OpenRoot(Max(0, FSelectedIndex));
          MoveItem(Direction);
        end;
        $4000004A:
        begin
          if Level >= 0 then FHot[Level]:=-1;
          MoveItem(1);
        end;
        $4000004D:
        begin
          if Level >= 0 then FHot[Level]:=-1;
          MoveItem(-1);
        end;
        $40000050:
          if Level > 0 then FPath.Count:=Level
          else if NOT FContextPopup then MoveRoot(-1);
        $4000004F:
        begin
          Item:=nil;
          if (Level >= 0) AND (FHot[Level] >= 0) then Item:=TGuiMenuItem(FPath[Level])[FHot[Level]];
          if Assigned(Item) AND Item.Enabled AND (Item.Count > 0) then
          begin
            OpenLevel(Level + 1, Item);
            MoveItem(1);
          end
          else if NOT FContextPopup then MoveRoot(1);
        end;
        else Exit;
      end;
      AEvent.Handled:=True;
    end;
  end;
  if (AEvent.Kind = gekKeyDown) AND (Self IS TGuiPopupMenu) AND (FPath.Count = 0) AND Assigned(Context) AND
    (Context.FocusedControl = Self) then Context.RestoreFocus;
end;

end.
