unit PasSDL3.GUI.Controls.Search;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Lists;

type
  TGuiSearchEdit = class(TGuiEdit)
  private
    FSuggestions: TStringList;
    FPopup: TGuiListBox;
    FSearchDelay: Cardinal;
    FStarted: UInt64;
    FPending, FOpen, FClearPressed, FPopupPressed, FSuppressClick: Boolean;
    FPointerHighlight: Boolean;
    FPressedRow, FDropDownCount: Integer;
    FOnSearch: TGuiNotifyEvent;
    function GetPopupBounds: TGuiRect;
    function GetClearBounds: TGuiRect;
    function GetHighlightedIndex: Integer;
    function GetSuggestionStyle: TGuiStyle;
    procedure SetSuggestionStyle(const AValue: TGuiStyle);
    procedure SetDropDownCount(AValue: Integer);
    procedure SuggestionsChanged(Sender: TObject);
    procedure RefreshSuggestions;
    function PositionPopup: Boolean;
    procedure AcceptSuggestion(AIndex: Integer);
    procedure ApplyPending;
    function HandlePopupInput(var AEvent: TGuiEvent): Boolean;
  protected
    procedure SubmitSearch; virtual;
    function SearchTime: UInt64; virtual;
    function TextRect: TGuiRect; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure ClosePopup; override;
    procedure DoChange; override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure LoadText(const AValue: String); override;
    procedure ClearSearch;
    procedure UpdateInteraction(AStage: TGuiInteractionStage); override;
    procedure DetachedFromContext; override;
    function PopupOpen: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    function SuppressReleaseClick: Boolean; override;
    property SearchDelay: Cardinal read FSearchDelay write FSearchDelay;
    property SearchPending: Boolean read FPending;
    property Suggestions: TStringList read FSuggestions;
    property DropDownCount: Integer read FDropDownCount write SetDropDownCount;
    property SuggestionStyle: TGuiStyle read GetSuggestionStyle write SetSuggestionStyle;
    property DroppedDown: Boolean read FOpen;
    property HighlightedIndex: Integer read GetHighlightedIndex;
    property PopupBounds: TGuiRect read GetPopupBounds;
    property ClearBounds: TGuiRect read GetClearBounds;
    property OnSearch: TGuiNotifyEvent read FOnSearch write FOnSearch;
  end;

implementation

uses
  SysUtils, StrUtils, Math;

constructor TGuiSearchEdit.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 240, 30);
  Placeholder:='Search';
  FSearchDelay:=250;
  FDropDownCount:=6;
  FSuggestions:=TStringList.Create;
  FSuggestions.OnChange:=SuggestionsChanged;
  { The list paints in overlay coordinates. Focus and capture stay with the edit. }
  FPopup:=TGuiListBox.Create;
  OverlayScrollBars:=FPopup.OverlayScrollBars;
  FPopup.Padding:=GuiBox(2);
  FPopup.ItemHeight:=26;
  FPressedRow:=-1;
end;

destructor TGuiSearchEdit.Destroy;
begin
  FSuggestions.Free;
  FreeAndNil(FPopup);
  inherited;
end;

function TGuiSearchEdit.SearchTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

procedure TGuiSearchEdit.ApplyPending;
begin
  if NOT FPending then Exit;
  FPending:=False;
  if Assigned(FOnSearch) then FOnSearch(Self);
end;

procedure TGuiSearchEdit.UpdateInteraction(AStage: TGuiInteractionStage);
var
  NowTime: UInt64;
begin
  inherited;
  if (AStage <> gisMotion) OR NOT FPending then Exit;
  NowTime:=SearchTime;
  if (NowTime < FStarted) OR (NowTime - FStarted >= FSearchDelay) then ApplyPending;
end;

procedure TGuiSearchEdit.LoadText(const AValue: String);
begin
  ClosePopup;
  FPending:=False;
  inherited;
end;

procedure TGuiSearchEdit.DoChange;
var
  Guard: TControlGuard;
begin
  FStarted:=SearchTime;
  FPending:=True;
  RefreshSuggestions;
  BeginGuard(Guard);
  try
    inherited;
    { Only a focused edit receives timed interaction ticks. }
    if Guard.Alive AND ((Text = '') OR (FSearchDelay = 0) OR NOT Focused) then ApplyPending;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiSearchEdit.ClearSearch;
begin
  if ReadOnly OR NOT Enabled then Exit;
  ClosePopup;
  CancelComposition;
  Text:='';
end;

procedure TGuiSearchEdit.SubmitSearch;
var
  Guard: TControlGuard;
begin
  ClosePopup;
  BeginGuard(Guard);
  try
    ApplyPending;
    if Guard.Alive AND Assigned(OnSubmit) then OnSubmit(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiSearchEdit.AcceptSuggestion(AIndex: Integer);
var
  Guard: TControlGuard;
  Value: String;
begin
  Value:=FPopup.Items[AIndex];
  ClosePopup;
  BeginGuard(Guard);
  try
    Text:=Value;
    if NOT Guard.Alive then Exit;
    SetSelection(Length(Text), Length(Text));
    SubmitSearch;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiSearchEdit.SetDropDownCount(AValue: Integer);
begin
  if AValue < 1 then raise EArgumentException.Create('Search requires at least one visible suggestion row');
  FDropDownCount:=AValue;
end;

function TGuiSearchEdit.GetSuggestionStyle: TGuiStyle;
begin
  Result:=FPopup.Style;
end;

procedure TGuiSearchEdit.SetSuggestionStyle(const AValue: TGuiStyle);
begin
  FPopup.Style:=AValue;
  FPopup.BackgroundColor:=AValue.BackgroundColor;
  FPopup.BorderColor:=AValue.BorderColor;
  FPopup.TextColor:=AValue.TextColor;
end;

function TGuiSearchEdit.GetHighlightedIndex: Integer;
begin
  if FOpen then Result:=FPopup.SelectedIndex else Result:=-1;
end;

procedure TGuiSearchEdit.SuggestionsChanged(Sender: TObject);
begin
  if FOpen then RefreshSuggestions;
end;

procedure TGuiSearchEdit.RefreshSuggestions;
var
  I: Integer;
begin
  ClosePopup;
  if NOT Focused OR NOT Enabled OR ReadOnly OR (Text = '') OR (PasswordChar <> #0) OR (CompositionText <> '') then Exit;
  FPopup.Items.BeginUpdate;
  try
    FPopup.Items.Clear;
    for I:=0 to FSuggestions.Count - 1 do
      if ContainsText(FSuggestions[I], Text) then FPopup.Items.Add(FSuggestions[I]);
  finally
    FPopup.Items.EndUpdate;
  end;
  if FPopup.Items.Count = 0 then Exit;
  if Assigned(Context) then Context.ClosePopups(Self);
  FPopup.SelectedIndex:=-1;
  FPopup.ScrollY:=0;
  FOpen:=PositionPopup;
end;

procedure TGuiSearchEdit.ClosePopup;
var
  E: TGuiEvent;
begin
  if FPopupPressed AND Assigned(FPopup) then
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekCancel;
    FPopup.HandleEvent(E);
  end;
  FOpen:=False;
  FPointerHighlight:=False;
  FPopupPressed:=False;
  FPressedRow:=-1;
end;

procedure TGuiSearchEdit.DetachedFromContext;
begin
  ClosePopup;
  FClearPressed:=False;
  FPending:=False;
  inherited;
end;

function TGuiSearchEdit.PositionPopup: Boolean;
var
  R, Screen: TGuiRect;
  Above, Below, H: TGuiFloat;
begin
  Result:=False;
  if NOT Enabled OR NOT Visible OR NOT Focused OR ReadOnly OR (PasswordChar <> #0) then Exit;
  R:=AbsoluteBounds;
  H:=Min(FDropDownCount, FPopup.Items.Count) * FPopup.ItemHeight + 4;
  R.Top:=R.Top + R.Height + 2;
  if Assigned(Context) then
  begin
    Screen:=Context.Root.AbsoluteBounds;
    Above:=AbsoluteBounds.Top - Screen.Top - 2;
    Below:=Screen.Top + Screen.Height - R.Top;
    R.Width:=Min(R.Width, Screen.Width);
    R.Left:=EnsureRange(R.Left, Screen.Left, Screen.Left + Screen.Width - R.Width);
    if (H > Below) AND (Above > Below) then
    begin
      H:=Min(H, Above);
      R.Top:=AbsoluteBounds.Top - H - 2;
    end
    else H:=Min(H, Below);
  end;
  if (R.Width < 20) OR (H < FPopup.ItemHeight + 4) then Exit;
  R.Height:=H;
  FPopup.OverlayScrollBars:=OverlayScrollBars;
  FPopup.Bounds:=R;
  Result:=True;
end;

function TGuiSearchEdit.GetPopupBounds: TGuiRect;
begin
  if FOpen AND PositionPopup then Result:=FPopup.Bounds else Result:=GuiRect(0, 0, 0, 0);
end;

procedure TGuiSearchEdit.PaintOverlay(ACanvas: TGuiCanvas);
begin
  inherited;
  if NOT FOpen then Exit;
  if NOT PositionPopup then
  begin
    ClosePopup;
    Exit;
  end;
  FPopup.FontName:=FontName;
  FPopup.TextOffset:=TextOffset;
  PaintPopupShadow(ACanvas, PopupBounds);
  FPopup.Paint(ACanvas);
end;

function TGuiSearchEdit.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  if GuiRectContains(PopupBounds, APoint) then Exit(Self);
  Result:=inherited;
end;

function TGuiSearchEdit.GetClearBounds: TGuiRect;
var
  R: TGuiRect;
  W: TGuiFloat;
begin
  R:=AbsoluteBounds;
  W:=Min(28, R.Width / 3);
  if NOT Enabled OR ReadOnly OR (Text = '') OR (W < 14) OR (R.Height < 14) then W:=0;
  Result:=GuiRect(R.Left + R.Width - W, R.Top, W, R.Height);
end;

function TGuiSearchEdit.TextRect: TGuiRect;
var
  R: TGuiRect;
  Right: TGuiFloat;
begin
  Result:=inherited;
  R:=AbsoluteBounds;
  Right:=Min(Result.Left + Result.Width, ClearBounds.Left);
  if (R.Width >= 68) AND (R.Height >= 18) then Result.Left:=Max(Result.Left, R.Left + 28);
  Result.Width:=Max(0, Right - Result.Left);
end;

procedure TGuiSearchEdit.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  X, Y: TGuiFloat;
  Ink: TGuiColor;
begin
  inherited;
  R:=AbsoluteBounds;
  Y:=Round(R.Top + R.Height / 2);
  Ink:=Style.DisabledTextColor;
  if (R.Width >= 68) AND (R.Height >= 18) then
  begin
    X:=Round(R.Left + 13);
    if Focused AND Enabled then Ink:=Style.TextColor;
    ACanvas.DrawRoundedBorder(GuiRect(X - 6, Y - 6, 10, 10), 5, 1.5, Ink);
    ACanvas.DrawLine(GuiPoint(X + 2, Y + 2), GuiPoint(X + 6, Y + 6), 1.5, Ink);
  end;
  R:=ClearBounds;
  if R.Width = 0 then Exit;
  X:=Round(R.Left + R.Width / 2);
  Ink:=Style.DisabledTextColor;
  if Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition) then
  begin
    Ink:=Style.TextColor;
    ACanvas.FillRoundedRect(GuiRect(X - 7, Y - 7, 14, 14), 7, Style.CheckedBackgroundColor);
  end;
  ACanvas.DrawLine(GuiPoint(X - 3, Y - 3), GuiPoint(X + 3, Y + 3), 1.5, Ink);
  ACanvas.DrawLine(GuiPoint(X + 3, Y - 3), GuiPoint(X - 3, Y + 3), 1.5, Ink);
end;

function TGuiSearchEdit.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  Result:=inherited;
  if Cursor <> gmcAuto then Exit;
  if GuiRectContains(ClearBounds, APoint) then Result:=gmcHand
  else if GuiRectContains(PopupBounds, APoint) then Result:=gmcArrow;
end;

function TGuiSearchEdit.SuppressReleaseClick: Boolean;
begin
  Result:=FSuppressClick;
end;

function TGuiSearchEdit.HandlePopupInput(var AEvent: TGuiEvent): Boolean;
var
  Index: Integer;
begin
  Result:=False;
  if NOT FOpen OR NOT PositionPopup then Exit;
  if FPointerHighlight AND NOT FPopupPressed AND ((AEvent.Kind = gekMouseLeave) OR
    ((AEvent.Kind = gekMouseMove) AND NOT GuiRectContains(FPopup.Bounds, AEvent.Position))) then
  begin
    FPointerHighlight:=False;
    FPopup.SelectedIndex:=-1;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    case AEvent.KeyCode of
      $40000051, $40000052, $4000004B, $4000004E:
      begin
        FPointerHighlight:=False;
        if (AEvent.KeyCode = $40000052) AND (HighlightedIndex = -1) then FPopup.SelectedIndex:=FPopup.Items.Count - 1
        else FPopup.HandleEvent(AEvent);
      end;
      27: ClosePopup;
      13:
      begin
        AEvent.Handled:=True;
        if HighlightedIndex >= 0 then AcceptSuggestion(HighlightedIndex) else SubmitSearch;
        Exit(True);
      end;
      else Exit;
    end;
    AEvent.Handled:=True;
    Exit(True);
  end;
  if NOT (AEvent.Kind IN [gekMouseDown, gekMouseMove, gekMouseUp, gekMouseWheel]) then Exit;
  if NOT FPopupPressed AND (Pressed OR NOT GuiRectContains(FPopup.Bounds, AEvent.Position)) then Exit;
  Index:=FPopup.ItemIndexAtPoint(AEvent.Position);
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    FPopupPressed:=True;
    FSuppressClick:=True;
    FPressedRow:=Index;
  end;
  FPopup.HandleEvent(AEvent);
  AEvent.Handled:=True;
  Result:=True;
  if (AEvent.Kind IN [gekMouseMove, gekMouseWheel]) AND NOT FPopupPressed then
  begin
    FPointerHighlight:=True;
    FPopup.SelectedIndex:=FPopup.ItemIndexAtPoint(AEvent.Position);
  end;
  if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
  begin
    FPopupPressed:=False;
    if (Index >= 0) AND (Index = FPressedRow) then AcceptSuggestion(Index)
    else
    begin
      FPointerHighlight:=False;
      FPopup.SelectedIndex:=-1;
    end;
  end;
end;

function TGuiSearchEdit.PopupOpen: Boolean;
begin
  Result:=DroppedDown;
end;

procedure TGuiSearchEdit.HandleEvent(var AEvent: TGuiEvent);
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    ClosePopup;
    FClearPressed:=False;
    inherited;
    if AEvent.Kind = gekBlur then ApplyPending;
    Exit;
  end;
  if NOT Enabled then Exit;
  if AEvent.Kind = gekMouseDown then FSuppressClick:=False;
  if (AEvent.Kind = gekTextEditing) OR ReadOnly then ClosePopup;
  if AEvent.Kind = gekKeyDown then
  begin
    if (CompositionText = '') AND NOT ReadOnly AND NOT FOpen AND (AEvent.KeyCode = $40000051) then RefreshSuggestions;
    if (AEvent.KeyCode = 27) AND NOT FOpen AND NOT ReadOnly AND (CompositionText = '') AND (Text <> '') then
    begin
      AEvent.Handled:=True;
      ClearSearch;
      Exit;
    end;
  end;
  if FClearPressed then
  begin
    if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
    begin
      FClearPressed:=False;
      AEvent.Handled:=True;
      if GuiRectContains(ClearBounds, AEvent.Position) then ClearSearch;
      Exit;
    end;
    if AEvent.Kind = gekMouseMove then
    begin
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  if HandlePopupInput(AEvent) then Exit;
  if AEvent.Kind = gekMouseDown then
  begin
    ClosePopup;
    if (AEvent.Button = gmbLeft) AND GuiRectContains(ClearBounds, AEvent.Position) then
    begin
      FClearPressed:=True;
      FSuppressClick:=True;
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 13) AND (CompositionText = '') then
  begin
    AEvent.Handled:=True;
    SubmitSearch;
    Exit;
  end;
  inherited;
end;

end.
