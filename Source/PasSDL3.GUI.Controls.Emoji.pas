unit PasSDL3.GUI.Controls.Emoji;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Search, PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Lists, PasSDL3.GUI.Controls.Thumbnails;

type
  TGuiEmojiCategory = (gecSmileys, gecPeople, gecNature, gecFood, gecTravel, gecActivities,
    gecObjects, gecSymbols, gecFlags, gecFavourites, gecRecent);

  TGuiEmojiPicker = class(TGuiContainer)
  private
    FSearch: TGuiSearchEdit;
    FCategoryBox: TGuiComboBox;
    FTabs: TGuiSegmentedButton;
    FGrid: TGuiThumbnailList;
    FIndices: array of Integer;
    FStar: TGuiSpeedButton;
    FCategory: TGuiEmojiCategory;
    FFavourites, FRecent: TStringList;
    FRecentLimit: Integer;
    FSyncing: Boolean;
    FOnPick: TGuiNotifyEvent;
    function GetSelectedEmoji: String;
    function GetSelectedName: String;
    function GetEmojiFontName: String;
    procedure SetEmojiFontName(const AValue: String);
    procedure SetCategory(AValue: TGuiEmojiCategory);
    procedure SetRecentLimit(AValue: Integer);
    procedure ChangeCategory(Sender: TGuiControl);
    procedure SelectionChanged(Sender: TGuiControl);
    procedure Filter(Sender: TGuiControl);
    procedure ToggleStar(Sender: TGuiControl);
    procedure Activate(Sender: TGuiControl);
    procedure Rebuild;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    function GetCount: Integer;
    function GetSelectedIndex: Integer;
    procedure SetSelectedIndex(AValue: Integer);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function EmojiAt(AIndex: Integer): String;
    function NameAt(AIndex: Integer): String;
    function ItemRect(AIndex: Integer): TGuiRect;
    function IsFavourite(const AEmoji: String): Boolean;
    procedure SetFavourite(const AEmoji: String; AValue: Boolean);
    procedure ClearRecent;
    procedure PickSelected;
    function InsertSelected(AEditor: TGuiEdit): Boolean;
    property EmojiFontName: String read GetEmojiFontName write SetEmojiFontName;
    property Search: TGuiSearchEdit read FSearch;
    property Category: TGuiEmojiCategory read FCategory write SetCategory;
    property Count: Integer read GetCount;
    property SelectedIndex: Integer read GetSelectedIndex write SetSelectedIndex;
    property SelectedEmoji: String read GetSelectedEmoji;
    property SelectedName: String read GetSelectedName;
    property RecentLimit: Integer read FRecentLimit write SetRecentLimit;
    property OnPick: TGuiNotifyEvent read FOnPick write FOnPick;
  end;

implementation

uses
  SysUtils, Math, StrUtils;

type
  TEmojiEntry = record
  private
    FCategory: TGuiEmojiCategory;
    FGlyph, FName: UnicodeString;
  end;

{$I PasSDL3.GUI.Emoji.Data.inc}

const
  CategoryNames: array[gecSmileys..gecFlags] of String = ('Smileys & emotion', 'People & body', 'Animals & nature',
    'Food & drink', 'Travel & places', 'Activities', 'Objects', 'Symbols', 'Flags');

type
  TFavouriteButton = class(TGuiSpeedButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TEmojiGrid = class(TGuiThumbnailList)
  protected
    procedure PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

function NativeText(const AValue: UnicodeString): String;
begin
  {$IFDEF FPC}
  Result:=UTF8Encode(AValue);
  {$ELSE}
  Result:=AValue;
  {$ENDIF}
end;

function FindEmoji(const AGlyph: String): Integer;
var
  I: Integer;
  Value: UnicodeString;
begin
  {$IFDEF FPC}
  Value:=UTF8Decode(AGlyph);
  {$ELSE}
  Value:=AGlyph;
  {$ENDIF}
  for I:=0 to High(EmojiData) do
    if EmojiData[I].FGlyph = Value then Exit(I);
  Result:=-1;
end;

{ Exact sequence equality matters for variation selectors and joined emoji. }
function ExactIndex(AList: TStringList; const AGlyph: String): Integer;
var
  I: Integer;
begin
  for I:=0 to AList.Count - 1 do
    if AList[I] = AGlyph then Exit(I);
  Result:=-1;
end;

procedure TFavouriteButton.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  Angle, Radius: Double;
  Center: TGuiPoint;
  Points: array[0..10] of TGuiPoint;
  Ink: TGuiColor;
begin
  inherited;
  Center:=GuiPoint(AbsoluteBounds.Left + Bounds.Width / 2, AbsoluteBounds.Top + Bounds.Height / 2);
  Ink:=Style.DisabledTextColor;
  if Down then Ink:=Style.CheckedBorderColor
  else if Hovered AND Enabled then Ink:=Style.TextColor;
  for I:=0 to 10 do
  begin
    Angle:=I * Pi / 5 - Pi / 2;
    if Odd(I) then Radius:=3.7 else Radius:=8;
    Points[I]:=GuiPoint(Center.X + Cos(Angle) * Radius, Center.Y + Sin(Angle) * Radius);
    if I = 0 then Continue;
    if Down then ACanvas.FillConvexPolygon([Center, Points[I - 1], Points[I]], Ink);
    ACanvas.DrawLine(Points[I - 1], Points[I], 1, Ink);
  end;
end;

constructor TEmojiGrid.Create;
begin
  inherited;
  FSingleClick:=True;
  FTileGap:=2;
  FCaptionHeight:=0;
  ThumbnailWidth:=34;
  ThumbnailHeight:=34;
  Padding:=GuiBox(6);
end;

procedure TEmojiGrid.PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer);
var
  R: TGuiRect;
  Picker: TGuiEmojiPicker;
begin
  Picker:=TGuiEmojiPicker(Parent);
  PaintItemBackground(ACanvas, ARect, AIndex = SelectedIndex);
  ACanvas.PushClipRect(ARect);
  try
    DrawControlText(ACanvas, Items[AIndex].Caption, ARect, Style.TextColor, ghtaCenter);
    if Picker.IsFavourite(Items[AIndex].Caption) then
    begin
      R:=GuiRect(ARect.Left + ARect.Width - 7, ARect.Top + 3, 4, 4);
      ACanvas.FillRoundedRect(R, 2, Style.CheckedBorderColor);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TEmojiGrid.PaintSelf(ACanvas: TGuiCanvas);
var
  Picker: TGuiEmojiPicker;
  MessageText: String;
begin
  inherited;
  if Count <> 0 then Exit;
  Picker:=TGuiEmojiPicker(Parent);
  if Trim(Picker.Search.Text) <> '' then MessageText:='No matching emoji'
  else if Picker.Category = gecRecent then MessageText:='No recent emoji'
  else MessageText:='Right-click an emoji to add a favourite';
  Picker.DrawControlText(ACanvas, MessageText, AbsoluteBounds, Style.DisabledTextColor, ghtaCenter);
end;

procedure TEmojiGrid.HandleEvent(var AEvent: TGuiEvent);
var
  Index: Integer;
  Picker: TGuiEmojiPicker;
begin
  Picker:=TGuiEmojiPicker(Parent);
  if Enabled AND (AEvent.Kind = gekMouseDown) then
  begin
    Index:=ItemIndexAtPoint(AEvent.Position);
    if (AEvent.Button = gmbRight) AND (Index >= 0) then
    begin
      AEvent.Handled:=True;
      SelectedIndex:=Index;
      Picker.ToggleStar(Self);
      Exit;
    end;
  end;
  if Enabled AND (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 32) then
  begin
    AEvent.Handled:=True;
    if NOT AEvent.KeyRepeat then Picker.ToggleStar(Self);
    Exit;
  end;
  inherited;
end;

constructor TGuiEmojiPicker.Create;
var
  CategoryIndex: TGuiEmojiCategory;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 384, 440);
  ClipChildren:=True;
  FRecentLimit:=24;
  FFavourites:=TStringList.Create;
  FRecent:=TStringList.Create;
  FSearch:=TGuiSearchEdit.Create;
  FSearch.Name:='Emoji search';
  FSearch.Placeholder:='Search all emoji';
  FSearch.SearchDelay:=0;
  FSearch.OnSearch:=Filter;
  FSearch.OnSubmit:=Activate;
  Add(FSearch);
  FTabs:=TGuiSegmentedButton.Create;
  FTabs.Name:='Emoji collections';
  FTabs.AddItem('Browse');
  FTabs.AddItem('Favourites');
  FTabs.AddItem('Recent');
  FTabs.OnChange:=ChangeCategory;
  FTabs.OnClick:=ChangeCategory;
  Add(FTabs);
  FCategoryBox:=TGuiComboBox.Create;
  FCategoryBox.Name:='Emoji category';
  for CategoryIndex:=gecSmileys to gecFlags do FCategoryBox.AddItem(CategoryNames[CategoryIndex]);
  FCategoryBox.SelectedIndex:=0;
  FCategoryBox.OnSelect:=ChangeCategory;
  Add(FCategoryBox);
  FGrid:=TEmojiGrid.Create;
  FGrid.Name:='Emoji grid';
  FGrid.OnSelect:=SelectionChanged;
  FGrid.OnActivate:=Activate;
  Add(FGrid);
  FStar:=TFavouriteButton.Create;
  FStar.Name:='Favourite';
  FStar.Hint:='Toggle favourite (Space or right-click)';
  FStar.OnClick:=ToggleStar;
  Add(FStar);
  Rebuild;
end;

destructor TGuiEmojiPicker.Destroy;
begin
  FFavourites.Free;
  FRecent.Free;
  inherited;
end;

procedure TGuiEmojiPicker.Arrange(const ABounds: TGuiRect);
var
  W, H: TGuiFloat;
  Resized: Boolean;
begin
  W:=Max(0, ABounds.Width - 20);
  H:=Max(0, ABounds.Height - 150);
  FSearch.Bounds:=GuiRect(10, 10, W, 28);
  FTabs.Bounds:=GuiRect(10, 46, W, 26);
  FCategoryBox.Bounds:=GuiRect(10, 80, W, 26);
  Resized:=(FGrid.Bounds.Width <> W) OR (FGrid.Bounds.Height <> H);
  FGrid.Bounds:=GuiRect(10, 114, W, H);
  FStar.Bounds:=GuiRect(ABounds.Width - 42, H + 118, 32, 24);
  FSearch.FontName:=FontName;
  FCategoryBox.FontName:=FontName;
  FTabs.FontName:=FontName;
  FStar.FontName:=FontName;
  inherited;
  if Resized then FGrid.SelectedIndex:=FGrid.SelectedIndex;
end;

procedure TGuiEmojiPicker.PaintSelf(ACanvas: TGuiCanvas);
var
  R, LabelRect: TGuiRect;
  I: Integer;
  Title: String;
begin
  inherited;
  R:=AbsoluteBounds;
  if NOT FCategoryBox.Visible then
  begin
    if Trim(FSearch.Text) <> '' then Title:='Search results'
    else if FCategory = gecRecent then Title:='Recently used'
    else Title:='Favourites';
    DrawControlText(ACanvas, Title + '   ' + IntToStr(Count), GuiRect(R.Left + 14, R.Top + 80, R.Width - 28, 26), Style.DisabledTextColor);
  end;
  I:=SelectedIndex;
  if FGrid.Hovered AND Assigned(Context) then
  begin
    I:=FGrid.ItemIndexAtPoint(Context.MousePosition);
    if I < 0 then I:=SelectedIndex;
  end;
  if I < 0 then Exit;
  LabelRect:=GuiRect(R.Left + 14, R.Top + R.Height - 32, Max(0, R.Width - 60), 24);
  ACanvas.PushClipRect(LabelRect);
  try
    DrawControlText(ACanvas, EmojiAt(I) + '   ' + NameAt(I), LabelRect, Style.TextColor);
  finally
    ACanvas.PopClipRect;
  end;
end;

function TGuiEmojiPicker.GetEmojiFontName: String;
begin
  Result:=FGrid.FontName;
end;

procedure TGuiEmojiPicker.SetEmojiFontName(const AValue: String);
begin
  FGrid.FontName:=AValue;
end;

function TGuiEmojiPicker.GetCount: Integer;
begin
  Result:=FGrid.Count;
end;

function TGuiEmojiPicker.GetSelectedIndex: Integer;
begin
  Result:=FGrid.SelectedIndex;
end;

procedure TGuiEmojiPicker.SetSelectedIndex(AValue: Integer);
begin
  FGrid.SelectedIndex:=AValue;
end;

function TGuiEmojiPicker.EmojiAt(AIndex: Integer): String;
begin
  Result:=FGrid[AIndex].Caption;
end;

function TGuiEmojiPicker.NameAt(AIndex: Integer): String;
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise EArgumentOutOfRangeException.Create('Invalid emoji index');
  Result:=NativeText(EmojiData[FIndices[AIndex]].FName);
end;

function TGuiEmojiPicker.ItemRect(AIndex: Integer): TGuiRect;
begin
  Result:=FGrid.ItemRect(AIndex);
end;

function TGuiEmojiPicker.GetSelectedEmoji: String;
begin
  if SelectedIndex < 0 then Exit('');
  Result:=EmojiAt(SelectedIndex);
end;

function TGuiEmojiPicker.GetSelectedName: String;
begin
  if SelectedIndex < 0 then Exit('');
  Result:=NameAt(SelectedIndex);
end;

procedure TGuiEmojiPicker.SetCategory(AValue: TGuiEmojiCategory);
begin
  if (AValue = FCategory) AND (FSearch.Text = '') then Exit;
  FCategory:=AValue;
  FSyncing:=True;
  try
    FSearch.LoadText('');
    if AValue <= gecFlags then
    begin
      FTabs.SelectedIndex:=0;
      FCategoryBox.SelectedIndex:=Ord(AValue);
    end
    else FTabs.SelectedIndex:=Ord(AValue) - Ord(gecFavourites) + 1;
  finally
    FSyncing:=False;
  end;
  Rebuild;
end;

procedure TGuiEmojiPicker.ChangeCategory(Sender: TGuiControl);
begin
  if FSyncing then Exit;
  case FTabs.SelectedIndex of
    1: Category:=gecFavourites;
    2: Category:=gecRecent;
    else Category:=TGuiEmojiCategory(FCategoryBox.SelectedIndex);
  end;
end;

procedure TGuiEmojiPicker.Filter(Sender: TGuiControl);
begin
  Rebuild;
end;

procedure TGuiEmojiPicker.Rebuild;
var
  I: Integer;
  Query, Glyph: String;
  Source: TStringList;

  procedure Append(AIndex: Integer);
  begin
    if AIndex < 0 then Exit;
    if Count = Length(FIndices) then SetLength(FIndices, Max(64, Count * 2));
    FIndices[Count]:=AIndex;
    FGrid.AddItem(NativeText(EmojiData[AIndex].FGlyph), Default(TGuiDrawable));
  end;

begin
  Query:=Trim(FSearch.Text);
  FGrid.ClearItems;
  FCategoryBox.Visible:=(Query = '') AND (FCategory <= gecFlags);
  if NOT FCategoryBox.Visible then FCategoryBox.DroppedDown:=False;
  if Query <> '' then
  begin
    for I:=0 to High(EmojiData) do
    begin
      Glyph:=NativeText(EmojiData[I].FGlyph);
      if (Glyph = Query) OR ContainsText(NativeText(EmojiData[I].FName), Query) then Append(I);
    end;
  end
  else if FCategory <= gecFlags then
  begin
    for I:=0 to High(EmojiData) do
      if EmojiData[I].FCategory = FCategory then Append(I);
  end
  else
  begin
    if FCategory = gecRecent then Source:=FRecent else Source:=FFavourites;
    for I:=0 to Source.Count - 1 do Append(FindEmoji(Source[I]));
  end;
  FGrid.SelectedIndex:=0;
  if Count = 0 then SelectionChanged(nil);
end;

procedure TGuiEmojiPicker.SelectionChanged(Sender: TGuiControl);
begin
  FStar.Enabled:=SelectedIndex >= 0;
  FStar.Down:=IsFavourite(SelectedEmoji);
end;

function TGuiEmojiPicker.IsFavourite(const AEmoji: String): Boolean;
begin
  Result:=ExactIndex(FFavourites, AEmoji) >= 0;
end;

procedure TGuiEmojiPicker.SetFavourite(const AEmoji: String; AValue: Boolean);
var
  I: Integer;
begin
  I:=ExactIndex(FFavourites, AEmoji);
  if AValue = (I >= 0) then Exit;
  if AValue then
  begin
    if FindEmoji(AEmoji) < 0 then raise EArgumentException.Create('Unknown emoji');
    FFavourites.Add(AEmoji);
  end
  else FFavourites.Delete(I);
  if (FCategory = gecFavourites) AND (Trim(FSearch.Text) = '') then Rebuild
  else SelectionChanged(nil);
end;

procedure TGuiEmojiPicker.ToggleStar(Sender: TGuiControl);
begin
  if SelectedIndex >= 0 then SetFavourite(SelectedEmoji, NOT IsFavourite(SelectedEmoji));
end;

procedure TGuiEmojiPicker.SetRecentLimit(AValue: Integer);
begin
  if AValue < 0 then raise EArgumentException.Create('Negative recent emoji limit');
  FRecentLimit:=AValue;
  while FRecent.Count > FRecentLimit do FRecent.Delete(FRecent.Count - 1);
  if (FCategory = gecRecent) AND (Trim(FSearch.Text) = '') then Rebuild;
end;

procedure TGuiEmojiPicker.ClearRecent;
begin
  FRecent.Clear;
  if (FCategory = gecRecent) AND (Trim(FSearch.Text) = '') then Rebuild;
end;

procedure TGuiEmojiPicker.Activate(Sender: TGuiControl);
begin
  PickSelected;
end;

procedure TGuiEmojiPicker.PickSelected;
var
  I: Integer;
  Value: String;
begin
  if NOT Enabled OR (SelectedIndex < 0) then Exit;
  Value:=SelectedEmoji;
  if FRecentLimit > 0 then
  begin
    I:=ExactIndex(FRecent, Value);
    if I >= 0 then FRecent.Delete(I);
    FRecent.Insert(0, Value);
    if FRecent.Count > FRecentLimit then FRecent.Delete(FRecent.Count - 1);
    if (FCategory = gecRecent) AND (Trim(FSearch.Text) = '') then Rebuild;
  end;
  if Assigned(FOnPick) then FOnPick(Self);
end;

function TGuiEmojiPicker.InsertSelected(AEditor: TGuiEdit): Boolean;
begin
  Result:=Enabled AND Assigned(AEditor) AND (SelectedIndex >= 0) AND AEditor.InsertText(SelectedEmoji);
end;

end.
