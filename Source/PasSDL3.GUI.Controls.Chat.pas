unit PasSDL3.GUI.Controls.Chat;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiChatDirection = (gcdIncoming, gcdOutgoing, gcdNotice);
  TGuiChatStatus = (gcsNone, gcsSent, gcsDelivered, gcsRead);

  TGuiChatMessage = record
  private
    FText, FSender, FTime: String;
    FDirection: TGuiChatDirection;
    FStatus: TGuiChatStatus;
  public
    property Text: String read FText;
    property Sender: String read FSender;
    property TimeText: String read FTime;
    property Direction: TGuiChatDirection read FDirection;
    property Status: TGuiChatStatus read FStatus;
  end;

  { A transcript. The host owns the composer and decides when messages are sent or read. }
  TGuiChatBox = class(TGuiControl)
  private type
    TBubble = record
      FMessage: TGuiChatMessage;
      FRows: TGuiTextRows;
      FRect: TGuiRect;
      FFirst, FHeader, FLargeEmoji: Boolean;
      FInitial: String;
      FPaletteIndex: Integer;
      FLineHeight: TGuiFloat;
      FMetaWidth: TGuiFloat;
    end;
  private
    FBubbles: array of TBubble;
    FCount, FMeasured, FSelected, FUnread: Integer;
    FFullWidth, FViewHeight: TGuiFloat;
    FScroll, FContentHeight, FWidth, FLine, FMetaLine, FStartY, FStartScroll: TGuiFloat;
    FKey, FDetailFont, FEmojiFont, FSenderFont: String;
    FSenderLine: TGuiFloat;
    FShowAvatars, FShowPattern, FSelectable, FShowSelection: Boolean;
    FFollow, FDragging, FShowTails, FRevealSelection: Boolean;
    FIncoming, FOutgoing, FSelectionColor: TGuiColor;
    function Append(const AText, ASender, ATime: String; ADirection: TGuiChatDirection; AStatus: TGuiChatStatus): Integer;
    function GetMessage(AIndex: Integer): TGuiChatMessage;
    function GetMaxScroll: TGuiFloat;
    procedure SetScroll(AValue: TGuiFloat);
    procedure SetShowAvatars(AValue: Boolean);
    procedure PaintPattern(ACanvas: TGuiCanvas);
    procedure PaintSender(ACanvas: TGuiCanvas; const B: TBubble; const R: TGuiRect);
    procedure PaintNotice(ACanvas: TGuiCanvas; const R: TGuiRect);
    procedure SetSelectable(AValue: Boolean);
    procedure SetSelected(AIndex: Integer);
    procedure Layout(ACanvas: TGuiCanvas; const AView: TGuiRect);
    procedure MeasureBubble(ACanvas: TGuiCanvas; AIndex: Integer);
    procedure PaintBubble(ACanvas: TGuiCanvas; AIndex: Integer; const R: TGuiRect);
    function TailWidth(AIndex: Integer): TGuiFloat;
    function BubbleContains(AIndex: Integer; const R: TGuiRect; const P: TGuiPoint): Boolean;
    function FirstVisible: Integer;
    function Track: TGuiRect;
    function Thumb: TGuiRect;
    function UnreadRect: TGuiRect;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Clear; override;
    function AddIncoming(const AText: String; const ASender: String = ''; const ATime: String = ''): Integer;
    function AddOutgoing(const AText: String; const ATime: String = ''; AStatus: TGuiChatStatus = gcsNone): Integer;
    function AddNotice(const AText: String): Integer;
    procedure SetStatus(AIndex: Integer; AStatus: TGuiChatStatus);
    procedure ScrollToBottom;
    function MessageRect(AIndex: Integer): TGuiRect;
    function MessageAt(const APoint: TGuiPoint): Integer;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property MessageCount: Integer read FCount;
    property Messages[AIndex: Integer]: TGuiChatMessage read GetMessage;
    property Selectable: Boolean read FSelectable write SetSelectable;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property ShowSelection: Boolean read FShowSelection write FShowSelection;
    property SelectionColor: TGuiColor read FSelectionColor write FSelectionColor;
    property UnreadCount: Integer read FUnread;
    property ScrollY: TGuiFloat read FScroll write SetScroll;
    property MaxScrollY: TGuiFloat read GetMaxScroll;
    property EmojiFontName: String read FEmojiFont write FEmojiFont;
    property SenderFontName: String read FSenderFont write FSenderFont;
    property ShowAvatars: Boolean read FShowAvatars write SetShowAvatars;
    property ShowPattern: Boolean read FShowPattern write FShowPattern;
    property DetailFontName: String read FDetailFont write FDetailFont;
    property ShowTails: Boolean read FShowTails write FShowTails;
    property IncomingColor: TGuiColor read FIncoming write FIncoming;
    property OutgoingColor: TGuiColor read FOutgoing write FOutgoing;
  end;

implementation

uses SysUtils, Math, PasSDL3.GUI.Clipboard, PasSDL3.GUI.Text, PasSDL3.GUI.Grapheme;

const
  PAD_X = 12;
  PAD_Y = 6;
  AVATAR_SPACE = 40;

procedure TGuiChatBox.SetShowAvatars(AValue: Boolean);
begin
  if FShowAvatars = AValue then Exit;
  FShowAvatars:=AValue;
  FMeasured:=0;
end;

{ Hash Unicode scalars so names get the same colour on UTF-8 and UTF-16 hosts. }
function SenderIndex(const AName: String): Integer;
var P: Integer;
begin
  P:=0;
  Result:=0;
  while P < Length(AName) do Result:=(Result * 31 + Integer(GuiReadScalar(AName, P))) MOD 65521;
  Result:=Result MOD 6;
end;

function ShortEmojiMessage(const AText: String): Boolean;
var
  P, Stop, Count: Integer;
  Map: TGuiGraphemeMap;
  Emoji: Boolean;
  Presentation: TGuiEmojiPresentation;
begin
  Result:=False;
  P:=0;
  Count:=0;
  while P < Length(AText) do
  begin
    if AText[P + 1] = ' ' then
    begin
      Inc(P);
      Continue;
    end;
    Inc(Count);
    if Count > 3 then Exit;
    Stop:=Map.Next(AText, P);
    Presentation:=GuiEmojiPresentation(GuiReadScalar(AText, P));
    if Presentation = gepNone then Exit;
    Emoji:=Presentation = gepEmoji;
    while P < Stop do
      case GuiReadScalar(AText, P) of
        $FE0E: Exit;
        $FE0F, $200D, $20E3, $1F3FB..$1F3FF: Emoji:=True;
      end;
    if NOT Emoji then Exit;
  end;
  Result:=Count > 0;
end;

constructor TGuiChatBox.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 480, 360);
  Padding:=GuiBoxLTRB(18, 12, 20, 12);
  FSelectable:=True;
  FShowSelection:=True;
  FShowTails:=True;
  FShowAvatars:=True;
  Clear;
end;

procedure TGuiChatBox.Clear;
begin
  inherited;
  FBubbles:=nil;
  FCount:=0;
  FMeasured:=0;
  FSelected:=-1;
  FUnread:=0;
  FRevealSelection:=False;
  FContentHeight:=0;
  FScroll:=0;
  FDragging:=False;
  FFollow:=True;
end;

function TGuiChatBox.Append(const AText, ASender, ATime: String; ADirection: TGuiChatDirection; AStatus: TGuiChatStatus): Integer;
begin
  Result:=FCount;
  if FCount = Length(FBubbles) then SetLength(FBubbles, Max(16, FCount * 2));
  FBubbles[Result].FMessage.FText:=AText;
  FBubbles[Result].FMessage.FSender:=ASender;
  FBubbles[Result].FMessage.FTime:=ATime;
  FBubbles[Result].FMessage.FDirection:=ADirection;
  FBubbles[Result].FMessage.FStatus:=AStatus;
  Inc(FCount);
  if NOT FFollow AND (ADirection = gcdIncoming) then Inc(FUnread);
end;

function TGuiChatBox.AddIncoming(const AText, ASender, ATime: String): Integer;
begin
  Result:=Append(AText, ASender, ATime, gcdIncoming, gcsNone);
end;

function TGuiChatBox.AddOutgoing(const AText, ATime: String; AStatus: TGuiChatStatus): Integer;
begin
  Result:=Append(AText, '', ATime, gcdOutgoing, AStatus);
end;

function TGuiChatBox.AddNotice(const AText: String): Integer;
begin
  Result:=Append(AText, '', '', gcdNotice, gcsNone);
end;

function TGuiChatBox.GetMessage(AIndex: Integer): TGuiChatMessage;
begin
  if (AIndex < 0) OR (AIndex >= FCount) then raise ERangeError.Create('Invalid chat message index');
  Result:=FBubbles[AIndex].FMessage;
end;

procedure TGuiChatBox.SetStatus(AIndex: Integer; AStatus: TGuiChatStatus);
begin
  if Messages[AIndex].Direction <> gcdOutgoing then raise EArgumentException.Create('Only outgoing messages have a delivery status');
  if (Messages[AIndex].Status = gcsNone) <> (AStatus = gcsNone) then FMeasured:=Min(FMeasured, AIndex);
  FBubbles[AIndex].FMessage.FStatus:=AStatus;
end;

function TGuiChatBox.GetMaxScroll: TGuiFloat;
begin
  Result:=Max(0, FContentHeight - Max(0, ScrollContentRect(False).Height));
end;

procedure TGuiChatBox.SetScroll(AValue: TGuiFloat);
begin
  FRevealSelection:=False;
  FScroll:=EnsureRange(AValue, 0.0, MaxScrollY);
  FFollow:=FScroll >= MaxScrollY - 0.5;
  if FFollow then FUnread:=0;
end;

procedure TGuiChatBox.ScrollToBottom;
begin
  SetScroll(MaxScrollY);
end;

function TGuiChatBox.Track: TGuiRect;
begin
  Result:=VerticalScrollTrack(AbsoluteBounds);
end;

function TGuiChatBox.Thumb: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(Track, Style.ClassicEdges), ScrollContentRect(False).Height, FContentHeight, FScroll);
end;

function TGuiChatBox.UnreadRect: TGuiRect;
var V: TGuiRect;
    W: TGuiFloat;
begin
  V:=ScrollContentRect(MaxScrollY > 0);
  W:=Min(V.Width, 112);
  Result:=GuiRect(V.Left + (V.Width - W) / 2, V.Top + V.Height - FLine - 16, W, FLine + 10);
end;

procedure TGuiChatBox.MeasureBubble(ACanvas: TGuiCanvas; AIndex: Integer);
var
  B: TBubble;
  M: TGuiChatMessage;
  Limit, W, H, Gap, Available: TGuiFloat;
  Map: TGuiGraphemeMap;
  I: Integer;
begin
  M:=Messages[AIndex];
  B:=Default(TBubble);
  B.FMessage:=M;
  B.FFirst:=(AIndex = 0) OR (M.Direction = gcdNotice) OR
    (Messages[AIndex - 1].Direction <> M.Direction) OR (Messages[AIndex - 1].Sender <> M.Sender);
  B.FHeader:=B.FFirst AND (M.Sender <> '');
  Gap:=4;
  if B.FFirst then Gap:=13;
  if B.FHeader then
  begin
    B.FPaletteIndex:=SenderIndex(M.Sender);
    B.FInitial:=Copy(M.Sender, 1, Map.Next(M.Sender, 0));
  end;
  if AIndex = 0 then Gap:=0;
  { Keep the opposite side clear in wide conversations. On narrow screens
    let a message use the full width before sacrificing text space. }
  Available:=FWidth;
  if FShowAvatars AND (FWidth >= 240) AND (M.Sender <> '') then Available:=FWidth - AVATAR_SPACE;
  Limit:=Max(1, Min(Available, EnsureRange(Floor(FWidth * 0.76), 160, 560)) - 2 * PAD_X);
  ACanvas.FontName:=FontName;
  B.FLineHeight:=FLine;
  if M.Direction = gcdNotice then
  begin
    if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
    B.FLineHeight:=FMetaLine;
  end;
  B.FLargeEmoji:=(FEmojiFont <> '') AND (M.Direction <> gcdNotice) AND ShortEmojiMessage(M.Text);
  if B.FLargeEmoji then
  begin
    ACanvas.FontName:=FEmojiFont;
    B.FLineHeight:=Max(FLine, Ceil(ACanvas.MeasureText('Ag').Height) + 2);
  end;
  B.FRows:=GuiLayoutText(ACanvas, M.Text, Limit, True);
  H:=Length(B.FRows) * B.FLineHeight;
  W:=0;
  for I:=0 to High(B.FRows) do
  begin
    W:=Max(W, B.FRows[I].Width);
    B.FRows[I].CaretX:=nil;
  end;
  ACanvas.FontName:=FontName;
  if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
  if B.FHeader then
  begin
    if FSenderFont <> '' then ACanvas.FontName:=FSenderFont;
    W:=Max(W, ACanvas.MeasureText(M.Sender).Width);
    H:=H + FSenderLine + 1;
    ACanvas.FontName:=FontName;
    if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
  end;
  if M.TimeText <> '' then B.FMetaWidth:=ACanvas.MeasureText(M.TimeText).Width;
  if M.Status <> gcsNone then B.FMetaWidth:=B.FMetaWidth + 22;
  if B.FMetaWidth > 0 then
  begin
    W:=Max(W, B.FMetaWidth);
    if B.FRows[High(B.FRows)].Width + 14 + B.FMetaWidth > Limit then H:=H + FMetaLine
    else W:=Max(W, B.FRows[High(B.FRows)].Width + 14 + B.FMetaWidth);
  end;
  if M.Direction = gcdNotice then H:=H - 4;
  B.FRect:=GuiRect(FWidth - Available, FContentHeight + Gap, Min(Available, Ceil(Min(W, Limit)) + 2 * PAD_X), H + PAD_Y * 2);
  case M.Direction of
    gcdOutgoing: B.FRect.Left:=FWidth - B.FRect.Width;
    gcdNotice: B.FRect.Left:=Floor((FWidth - B.FRect.Width) / 2);
  end;
  FContentHeight:=B.FRect.Top + B.FRect.Height;
  FBubbles[AIndex]:=B;
end;

procedure TGuiChatBox.Layout(ACanvas: TGuiCanvas; const AView: TGuiRect);
var Key: String;
    R: TGuiRect;
begin
  Key:=ACanvas.TextMetricsKey;
  if FSenderFont <> '' then
  begin
    ACanvas.FontName:=FSenderFont;
    Key:=Key + '|sender:' + ACanvas.TextMetricsKey;
    ACanvas.FontName:=FontName;
  end;
  if FEmojiFont <> '' then
  begin
    ACanvas.FontName:=FEmojiFont;
    Key:=Key + '|emoji:' + ACanvas.TextMetricsKey;
    ACanvas.FontName:=FontName;
  end;
  if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
  Key:=Key + '|' + ACanvas.TextMetricsKey;
  if (FWidth <> AView.Width) OR (FKey <> Key) then
  begin
    FKey:=Key;
    FWidth:=AView.Width;
    FMeasured:=0;
    FMetaLine:=Max(16, Ceil(ACanvas.MeasureText('Ag').Height));
    FSenderLine:=FMetaLine;
    if FSenderFont <> '' then
    begin
      ACanvas.FontName:=FSenderFont;
      FSenderLine:=Max(18, Ceil(ACanvas.MeasureText('Ag').Height));
    end;
    ACanvas.FontName:=FontName;
    FLine:=Max(Max(21, FMetaLine), Ceil(ACanvas.MeasureText('Ag').Height) + 2);
  end;
  try
    if FMeasured = 0 then FContentHeight:=0
    else
    begin
      R:=FBubbles[FMeasured - 1].FRect;
      FContentHeight:=R.Top + R.Height;
    end;
    while FMeasured < FCount do
    begin
      MeasureBubble(ACanvas, FMeasured);
      Inc(FMeasured);
    end;
  finally
    ACanvas.FontName:=FontName;
  end;
  { Defer scrolling and read receipts until the final width has been measured. }
  if FWidth <> ScrollContentRect(MaxScrollY > 0).Width then Exit;
  if FRevealSelection then
  begin
    FScroll:=Min(MaxScrollY, FScroll);
    SetSelected(FSelected);
    SetScroll(FScroll);
  end
  else if FFollow then ScrollToBottom else SetScroll(FScroll);
end;

function TGuiChatBox.MessageRect(AIndex: Integer): TGuiRect;
var V: TGuiRect;
begin
  if (AIndex < 0) OR (AIndex >= FMeasured) then Exit(GuiRect(0, 0, 0, 0));
  V:=ScrollContentRect(MaxScrollY > 0);
  Result:=FBubbles[AIndex].FRect;
  Result.Left:=Result.Left + V.Left;
  Result.Top:=Result.Top + V.Top - FScroll;
end;

function TGuiChatBox.FirstVisible: Integer;
var H, M: Integer;
    R: TGuiRect;
begin
  Result:=0;
  H:=FMeasured;
  while Result < H do
  begin
    M:=(Result + H) DIV 2;
    R:=FBubbles[M].FRect;
    if R.Top + R.Height <= FScroll then Result:=M + 1 else H:=M;
  end;
end;

function TGuiChatBox.TailWidth(AIndex: Integer): TGuiFloat;
begin
  Result:=0;
  if NOT FShowTails OR NOT FBubbles[AIndex].FFirst OR (FBubbles[AIndex].FRect.Width < 24) then Exit;
  case FBubbles[AIndex].FMessage.Direction of
    gcdIncoming: Result:=-7;
    gcdOutgoing: Result:=7;
  end;
end;

function TGuiChatBox.BubbleContains(AIndex: Integer; const R: TGuiRect; const P: TGuiPoint): Boolean;
var
  Tail, Y: TGuiFloat;
begin
  if GuiRectContains(R, P) then Exit(True);
  Tail:=TailWidth(AIndex);
  Y:=P.Y - R.Top;
  if (Y < 0) OR (Y >= Abs(Tail)) then Exit(False);
  if Tail < 0 then Result:=(P.X < R.Left) AND (P.X >= R.Left + Tail + Y)
  else Result:=(P.X >= R.Left + R.Width) AND (P.X < R.Left + R.Width + Tail - Y);
end;

function TGuiChatBox.MessageAt(const APoint: TGuiPoint): Integer;
var I: Integer;
    R, V: TGuiRect;
begin
  Result:=-1;
  V:=ScrollContentRect(MaxScrollY > 0);
  if (APoint.Y < V.Top) OR (APoint.Y >= V.Top + V.Height) OR NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  if (MaxScrollY > 0) AND GuiRectContains(Track, APoint) then Exit;
  if (FUnread > 0) AND GuiRectContains(UnreadRect, APoint) then Exit;
  for I:=FirstVisible to FMeasured - 1 do
  begin
    R:=MessageRect(I);
    if R.Top > APoint.Y then Break;
    if BubbleContains(I, R, APoint) then Exit(I);
  end;
end;

procedure TGuiChatBox.SetSelectable(AValue: Boolean);
begin
  if NOT AValue then SetSelected(-1);
  FSelectable:=AValue;
end;

procedure TGuiChatBox.SetSelected(AIndex: Integer);
var R, V: TGuiRect;
begin
  if NOT FSelectable then Exit;
  FSelected:=EnsureRange(AIndex, -1, FCount - 1);
  FRevealSelection:=(FSelected >= FMeasured);
  if (FSelected < 0) OR FRevealSelection then Exit;
  R:=MessageRect(FSelected);
  V:=ScrollContentRect(MaxScrollY > 0);
  if R.Top < V.Top then SetScroll(FScroll + R.Top - V.Top)
  else if R.Top + R.Height > V.Top + V.Height then
    SetScroll(FScroll + R.Top + Min(R.Height, V.Height) - V.Top - V.Height);
end;

procedure TGuiChatBox.PaintPattern(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  C: TGuiColor;
  X, Y: TGuiFloat;
  I, J: Integer;
begin
  R:=GuiInflateRect(AbsoluteBounds, GuiBox(2));
  C:=Style.TextColor;
  C.A:=Round(C.A * 0.065);
  ACanvas.PushClipRect(R);
  try
    for J:=0 to Ceil(R.Height / 50) do
      for I:=0 to Ceil(R.Width / 76) do
      begin
        X:=R.Left + 18 + I * 76 + (J MOD 2) * 38;
        Y:=R.Top + 16 + J * 50;
        ACanvas.FillRoundedRect(GuiRect(X + 27, Y + 18, 3, 3), 1.5, C);
        case (I + J * 3) MOD 5 of
          0:
          begin
            ACanvas.DrawRoundedBorder(GuiRect(X - 7, Y - 5, 14, 10), 4, 1, C);
            ACanvas.DrawLine(GuiPoint(X - 1, Y + 5), GuiPoint(X - 4, Y + 8), 1, C);
          end;
          1: ACanvas.DrawRoundedBorder(GuiRect(X - 3, Y - 3, 7, 7), 3.5, 1, C);
          2:
          begin
            ACanvas.FillConvexPolygon([GuiPoint(X - 6, Y), GuiPoint(X, Y - 1.5), GuiPoint(X + 6, Y), GuiPoint(X, Y + 1.5)], C);
            ACanvas.FillConvexPolygon([GuiPoint(X, Y - 7), GuiPoint(X + 1.5, Y), GuiPoint(X, Y + 7), GuiPoint(X - 1.5, Y)], C);
          end;
          3: ACanvas.FillRoundedRect(GuiRect(X, Y, 2, 2), 1, C);
          4:
          begin
            ACanvas.DrawLine(GuiPoint(X - 4, Y + 2), GuiPoint(X + 1, Y - 3), 1, C);
            ACanvas.DrawLine(GuiPoint(X, Y + 4), GuiPoint(X + 5, Y - 1), 1, C);
          end;
        end;
      end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiChatBox.PaintSender(ACanvas: TGuiCanvas; const B: TBubble; const R: TGuiRect);
var
  C, Fill: TGuiColor;
  A: TGuiRect;
begin
  case B.FPaletteIndex of
    0: C:=Style.FocusedBorderColor;
    1: C:=GuiColor(249, 183, 125);
    2: C:=GuiColor(205, 166, 255);
    3: C:=GuiColor(251, 153, 183);
    4: C:=GuiColor(137, 199, 255);
    else C:=GuiColor(93, 220, 199);
  end;
  if NOT Enabled then C:=Style.DisabledTextColor;
  if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
  if FSenderFont <> '' then ACanvas.FontName:=FSenderFont;
  if B.FRect.Left >= AVATAR_SPACE then
  begin
    A:=GuiRect(R.Left - AVATAR_SPACE, R.Top, 28, 28);
    Fill:=GuiMixColor(Style.BackgroundColor, C, 0.23);
    ACanvas.FillRoundedRect(A, 14, Fill);
    ACanvas.DrawRoundedBorder(A, 14, 1, GuiMixColor(Fill, C, 0.25));
    ACanvas.DrawText(B.FInitial, A, C, ghtaCenter);
  end;
  ACanvas.DrawText(B.FMessage.Sender, GuiRect(R.Left + PAD_X, R.Top + PAD_Y, R.Width - 2 * PAD_X, FSenderLine), C);
  ACanvas.FontName:=FontName;
end;

procedure TGuiChatBox.PaintNotice(ACanvas: TGuiCanvas; const R: TGuiRect);
var
  V: TGuiRect;
  W, Y: TGuiFloat;
  C: TGuiColor;
begin
  V:=ScrollContentRect(MaxScrollY > 0);
  W:=Min(72, Floor((V.Width - R.Width) / 2) - 12);
  if W <= 0 then Exit;
  Y:=Round(R.Top + R.Height / 2);
  C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13);
  ACanvas.FillRect(GuiRect(R.Left - W - 10, Y, W, 1), C);
  ACanvas.FillRect(GuiRect(R.Left + R.Width + 10, Y, W, 1), C);
end;

procedure TGuiChatBox.PaintBubble(ACanvas: TGuiCanvas; AIndex: Integer; const R: TGuiRect);
var
  B: TBubble;
  M: TGuiChatMessage;
  Face, Ink, Detail, Accent, C: TGuiColor;
  I: Integer;
  T: TGuiRect;
  X, Y, Tail, Radius: TGuiFloat;
  Align: TGuiHorizontalTextAlign;
  Row: TGuiTextRow;
begin
  B:=FBubbles[AIndex];
  M:=B.FMessage;
  Ink:=Style.TextColor;
  Detail:=Style.DisabledTextColor;
  Accent:=Style.FocusedBorderColor;
  Align:=ghtaLeft;
  Radius:=Min(14, Style.CornerRadius + 10);
  Face:=FIncoming;
  if Face.A = 0 then Face:=GuiMixColor(Style.BackgroundColor, Ink, 0.095);
  if M.Direction = gcdOutgoing then
  begin
    Face:=FOutgoing;
    if Face.A = 0 then Face:=GuiMixColor(Style.BackgroundColor, GuiColor(0, 152, 126), 0.47);
    Detail:=GuiMixColor(Face, Ink, 0.72);
  end
  else if M.Direction = gcdNotice then
  begin
    PaintNotice(ACanvas, R);
    Face:=GuiMixColor(Style.BackgroundColor, Ink, 0.065);
    Ink:=Detail;
    Align:=ghtaCenter;
    Radius:=R.Height / 2;
  end;
  if NOT Enabled then
  begin
    Face:=GuiMixColor(Face, Style.BackgroundColor, 0.5);
    Ink:=Detail;
    Accent:=Detail;
  end;
  Tail:=TailWidth(AIndex);
  if (M.Direction <> gcdNotice) AND (Face.A = 255) then
  begin
    C:=Style.PopupShadow;
    C.A:=C.A DIV 2;
    T:=R;
    T.Top:=T.Top + 1;
    ACanvas.DrawBubble(T, Radius, Tail, C, GuiColor(0, 0, 0, 0));
    if FSelectable AND Enabled AND Hovered AND Assigned(Context) AND BubbleContains(AIndex, R, Context.MousePosition) then
      Face:=GuiMixColor(Face, Ink, 0.045);
  end;
  C:=Style.SurfaceHighlight;
  if M.Direction = gcdNotice then C.A:=0;
  if FShowSelection AND (AIndex = FSelected) then
  begin
    C:=Accent;
    if Enabled AND (FSelectionColor.A <> 0) then C:=FSelectionColor;
  end;
  ACanvas.DrawBubble(R, Radius, Tail, Face, C);
  T:=GuiRect(R.Left + PAD_X, R.Top + PAD_Y, R.Width - 2 * PAD_X, FMetaLine);
  if T.Width <= 0 then Exit;
  if B.FHeader then
  begin
    PaintSender(ACanvas, B, R);
    T.Top:=T.Top + FSenderLine + 1;
  end;
  ACanvas.PushClipRect(R);
  try
    if M.Direction = gcdNotice then
    begin
      T.Top:=R.Top + 4;
      if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
    end;
    if B.FLargeEmoji then ACanvas.FontName:=FEmojiFont;
    T.Height:=B.FLineHeight;
    I:=Max(0, Floor((AbsoluteBounds.Top - T.Top) / B.FLineHeight));
    T.Top:=T.Top + I * B.FLineHeight;
    while (I < Length(B.FRows)) AND (T.Top < AbsoluteBounds.Top + AbsoluteBounds.Height) do
    begin
      if T.Top + T.Height >= AbsoluteBounds.Top then
      begin
        Row:=B.FRows[I];
        ACanvas.DrawText(Copy(M.Text, Row.StartIndex + 1, Row.TextLength), T, Ink, Align);
      end;
      T.Top:=T.Top + B.FLineHeight;
      Inc(I);
    end;
    ACanvas.FontName:=FontName;
    if B.FMetaWidth > 0 then
    begin
      if FDetailFont <> '' then ACanvas.FontName:=FDetailFont;
      T.Height:=FMetaLine;
      T.Top:=R.Top + R.Height - PAD_Y - FMetaLine - 1;
      if M.Status <> gcsNone then
      begin
        T.Width:=Max(0, T.Width - 22);
        X:=T.Left + T.Width + 6;
        Y:=Round(T.Top + T.Height / 2);
        if M.Status = gcsRead then Accent:=GuiColor(107, 210, 255) else Accent:=Detail;
        if M.Status = gcsSent then X:=X + 5;
        ACanvas.DrawLine(GuiPoint(X, Y), GuiPoint(X + 3, Y + 3), 1.4, Accent);
        ACanvas.DrawLine(GuiPoint(X + 3, Y + 3), GuiPoint(X + 10, Y - 4), 1.4, Accent);
        if M.Status <> gcsSent then
        begin
          ACanvas.DrawLine(GuiPoint(X + 6, Y + 1), GuiPoint(X + 8, Y + 3), 1.4, Accent);
          ACanvas.DrawLine(GuiPoint(X + 8, Y + 3), GuiPoint(X + 15, Y - 4), 1.4, Accent);
        end;
      end;
      if (M.TimeText <> '') AND (T.Width > 0) then ACanvas.DrawText(M.TimeText, T, Detail, ghtaRight);
    end;
  finally
    ACanvas.FontName:=FontName;
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiChatBox.PaintSelf(ACanvas: TGuiCanvas);
var
  V, R: TGuiRect;
  I: Integer;
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  V:=ScrollContentRect(False);
  if (V.Width <= 0) OR (V.Height <= 0) then Exit;
  if FShowPattern then PaintPattern(ACanvas);
  { Appending to a long conversation should only measure the new bubbles. }
  if (FFullWidth = V.Width) AND (FViewHeight = V.Height) AND (FMeasured > 0) AND (MaxScrollY > 0) AND
    (FWidth = ScrollContentRect(True).Width) then V:=ScrollContentRect(True)
  else
  begin
    FFullWidth:=V.Width;
    FViewHeight:=V.Height;
  end;
  Layout(ACanvas, V);
  V:=ScrollContentRect(MaxScrollY > 0);
  if FWidth <> V.Width then Layout(ACanvas, V);
  ACanvas.PushClipRect(GuiRect(AbsoluteBounds.Left + 1, V.Top, AbsoluteBounds.Width - 2, V.Height));
  try
    if FCount = 0 then DrawControlText(ACanvas, Caption, V, Style.DisabledTextColor, ghtaCenter);
    for I:=FirstVisible to FCount - 1 do
    begin
      R:=MessageRect(I);
      if R.Top >= V.Top + V.Height then Break;
      PaintBubble(ACanvas, I, R);
    end;
    if FUnread > 0 then
    begin
      R:=UnreadRect;
      ACanvas.FillRoundedRect(GuiInflateRect(R, GuiBox(-2)), R.Height / 2 + 2, Style.PopupShadow);
      ACanvas.FillRoundedRect(R, R.Height / 2, Style.FocusedBorderColor);
      if R.Width >= 84 then
      begin
        ACanvas.DrawChevron(GuiRect(R.Left + R.Width - 24, R.Top + R.Height / 2 - 2, 8, 4), Style.BackgroundColor);
        R.Width:=R.Width - 16;
      end;
      DrawControlText(ACanvas, IntToStr(FUnread) + ' new', R, Style.BackgroundColor, ghtaCenter);
    end;
  finally
    ACanvas.PopClipRect;
  end;
  if MaxScrollY > 0 then PaintScrollBar(ACanvas, Track, Thumb, goVertical, FDragging, OverlayScrollBars);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

procedure TGuiChatBox.HandleEvent(var AEvent: TGuiEvent);
var P: TGuiPoint;
    Page, Old: TGuiFloat;
begin
  if AEvent.Kind IN [gekCancel, gekBlur] then FDragging:=False;
  if NOT Enabled then Exit;
  Page:=Max(1, ScrollContentRect(False).Height);
  P:=AEvent.Position;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if (MaxScrollY > 0) AND GuiRectContains(Track, P) then
    begin
      if Style.ClassicEdges AND NOT GuiRectContains(Thumb, P) then
      begin
        SetScroll(FScroll + GuiScrollStep(Track, Thumb, P, 18, Page));
        Exit;
      end;
      if NOT GuiRectContains(Thumb, P) then SetScroll(FScroll + Sign(P.Y - Thumb.Top) * Page);
      FStartY:=P.Y;
      FStartScroll:=FScroll;
      FDragging:=True;
    end
    else if (FUnread > 0) AND GuiRectContains(UnreadRect, P) then ScrollToBottom
    else if FSelectable then
    begin
      FRevealSelection:=False;
      FSelected:=MessageAt(P);
    end
    else AEvent.Handled:=False;
    Exit;
  end;
  if FDragging AND (AEvent.Kind = gekMouseMove) then
  begin
    SetScroll(FStartScroll + GuiScrollOffsetFromThumbDelta(P.Y - FStartY, GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY));
    AEvent.Handled:=True;
    Exit;
  end;
  if AEvent.Kind = gekMouseUp then FDragging:=False;
  if AEvent.Kind = gekMouseWheel then
  begin
    Old:=FScroll;
    SetScroll(FScroll - AEvent.Delta.Y * 52);
    AEvent.Handled:=FScroll <> Old;
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      27: if FSelectable then SetSelected(-1) else AEvent.Handled:=False;
      67, 99: if (gemPrimary IN AEvent.Modifiers) AND (FSelected >= 0) then
        GuiClipboardSetText(Messages[FSelected].Text) else AEvent.Handled:=False;
      $4000004A: SetScroll(0);
      $4000004D: ScrollToBottom;
      $4000004B: SetScroll(FScroll - Page);
      $4000004E: SetScroll(FScroll + Page);
      $40000052, $40000051:
        if NOT FSelectable then AEvent.Handled:=False
        else if AEvent.KeyCode = $40000051 then SetSelected(Min(FCount - 1, FSelected + 1))
        else if FSelected < 0 then SetSelected(FCount - 1)
        else SetSelected(Max(0, FSelected - 1));
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

end.
