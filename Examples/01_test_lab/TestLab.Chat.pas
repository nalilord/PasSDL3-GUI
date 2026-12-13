unit TestLab.Chat;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Theme;

type
  TTestLabChat = class(TGuiPanel)
  private
    FChat: TGuiChatBox;
    FDraft: TGuiEdit;
    FPicker: TGuiEmojiPicker;
    FSend, FReply, FSmile: TGuiButton;
    FNext: Integer;
    procedure Receive(Sender: TGuiControl);
    procedure SendDraft(Sender: TGuiControl);
    procedure Pick(Sender: TGuiControl);
    procedure Changed(Sender: TGuiControl);
    procedure SearchEmoji(Sender: TGuiControl);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Reset;
    procedure StyleChat(const ATheme: TGuiTheme);
    property Chat: TGuiChatBox read FChat;
    property Draft: TGuiEdit read FDraft;
    property Picker: TGuiEmojiPicker read FPicker;
    property ReplyButton: TGuiButton read FReply;
    property SendButton: TGuiButton read FSend;
  end;

implementation

uses PasSDL3.GUI.Core;

type
  TChatSendButton = class(TGuiRoundButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TChatSmileButton = class(TGuiButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure TChatSendButton.PaintSelf(ACanvas: TGuiCanvas);
var
  X, Y: TGuiFloat;
  Ink: TGuiColor;
begin
  inherited;
  X:=AbsoluteBounds.Left + AbsoluteBounds.Width / 2;
  Y:=AbsoluteBounds.Top + AbsoluteBounds.Height / 2;
  Ink:=GuiResolveTextColor(Style, VisualStates);
  ACanvas.FillConvexPolygon([GuiPoint(X - 9, Y - 8), GuiPoint(X + 10, Y), GuiPoint(X - 7, Y - 1.5)], Ink);
  ACanvas.FillConvexPolygon([GuiPoint(X - 9, Y + 8), GuiPoint(X - 7, Y + 1.5), GuiPoint(X + 10, Y)], Ink);
end;

procedure PaintSmile(ACanvas: TGuiCanvas; X, Y: TGuiFloat; const Ink: TGuiColor);
begin
  ACanvas.DrawRoundedBorder(GuiRect(X - 9, Y - 9, 18, 18), 9, 1.5, Ink);
  ACanvas.FillRoundedRect(GuiRect(X - 4, Y - 3, 2, 2.5), 1, Ink);
  ACanvas.FillRoundedRect(GuiRect(X + 2, Y - 3, 2, 2.5), 1, Ink);
  ACanvas.DrawLine(GuiPoint(X - 4, Y + 1.5), GuiPoint(X - 1.5, Y + 4), 1.4, Ink);
  ACanvas.DrawLine(GuiPoint(X - 1.5, Y + 4), GuiPoint(X + 1.5, Y + 4), 1.4, Ink);
  ACanvas.DrawLine(GuiPoint(X + 1.5, Y + 4), GuiPoint(X + 4, Y + 1.5), 1.4, Ink);
end;

procedure TChatSmileButton.PaintSelf(ACanvas: TGuiCanvas);
var Ink: TGuiColor;
begin
  Ink:=Style.DisabledTextColor;
  if Hovered OR FocusVisible then Ink:=Style.TextColor;
  if Pressed then Ink:=Style.FocusedBorderColor;
  PaintSmile(ACanvas, AbsoluteBounds.Left + 16, AbsoluteBounds.Top + 16, Ink);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

procedure TTestLabChat.PaintSelf(ACanvas: TGuiCanvas);
var
  X, Y: TGuiFloat;
  Ink: TGuiColor;
  R: TGuiRect;
begin
  R:=AbsoluteBounds;
  X:=R.Left;
  Y:=R.Top;
  ACanvas.FillRoundedRect(GuiRect(X, Y, 592, R.Height), 10, Style.BackgroundColor);
  ACanvas.DrawRoundedBorder(GuiRect(X, Y, 592, R.Height), 10, 1, Style.BorderColor);
  ACanvas.FillRoundedRect(GuiRect(X + 606, Y, 366, R.Height), 10, Style.BackgroundColor);
  ACanvas.DrawRoundedBorder(GuiRect(X + 606, Y, 366, R.Height), 10, 1, Style.BorderColor);
  ACanvas.FillRect(GuiRect(X + 607, Y + 55, 364, 1), Style.BorderColor);
  { A small mountain landscape for the group portrait. }
  X:=X + 33;
  Y:=Y + 28;
  ACanvas.FillRoundedGradient(GuiRect(X - 18, Y - 18, 36, 36), 18, GuiColor(40, 78, 124), GuiColor(97, 219, 180));
  ACanvas.FillRoundedRect(GuiRect(X + 3, Y - 12, 7, 7), 3.5, GuiColor(240, 240, 204));
  ACanvas.FillConvexPolygon([GuiPoint(X - 16, Y + 6), GuiPoint(X - 5, Y - 6), GuiPoint(X + 9, Y + 9),
    GuiPoint(X - 9, Y + 13)], GuiColor(46, 85, 100));
  ACanvas.FillConvexPolygon([GuiPoint(X - 12, Y + 11), GuiPoint(X + 6, Y - 2), GuiPoint(X + 16, Y + 5),
    GuiPoint(X + 7, Y + 14)], GuiColor(19, 52, 72));
  ACanvas.DrawRoundedBorder(GuiRect(X - 18, Y - 18, 36, 36), 18, 1, GuiColor(255, 255, 255, 45));
  X:=R.Left;
  Y:=R.Top;
  ACanvas.FontName:='chat-heading';
  ACanvas.DrawText('Northern Lights', GuiRect(X + 62, Y + 7, 310, 22), Style.TextColor);
  ACanvas.FontName:='scene-detail';
  ACanvas.DrawText('Maya, Leo and you', GuiRect(X + 62, Y + 28, 310, 18), Style.DisabledTextColor);
  Ink:=GuiMixColor(Style.TextColor, Style.DisabledTextColor, 0.4);
  PaintSmile(ACanvas, X + 634, Y + 28, Ink);
  ACanvas.FontName:='chat-heading';
  ACanvas.DrawText('Emoji', GuiRect(X + 654, Y, 190, 56), Style.TextColor);
end;

procedure TTestLabChat.StyleChat(const ATheme: TGuiTheme);
var
  S: TGuiStyle;
begin
  S:=FChat.Style;
  S.BackgroundColor:=GuiMixColor(ATheme.WindowBackground, ATheme.SurfaceBackground, 0.4);
  S.Background:=GuiColorDrawable(S.BackgroundColor);
  S.CornerRadius:=0;
  S.BorderWidth:=0;
  FChat.Style:=S;
  S:=FDraft.Style;
  S.CornerRadius:=19;
  S.BorderColor:=GuiMixColor(ATheme.CardBackground, ATheme.MutedText, 0.18);
  FDraft.Style:=S;
  FDraft.Padding:=GuiBoxLTRB(42, 2, 16, 2);
  S:=FSend.Style;
  S.BackgroundColor:=GuiColor(61, 206, 166);
  S.Background:=GuiColorDrawable(S.BackgroundColor);
  S.HoverBackground:=GuiColorDrawable(GuiColor(93, 229, 193));
  S.PressedBackground:=GuiColorDrawable(GuiColor(51, 178, 148));
  S.DisabledBackgroundColor:=GuiMixColor(ATheme.CardBackground, S.BackgroundColor, 0.32);
  S.DisabledTextColor:=GuiMixColor(S.BackgroundColor, ATheme.Text, 0.36);
  S.BorderWidth:=0;
  FSend.Style:=S;
  FPicker.BorderColor:=GuiColor(0, 0, 0, 0);
end;

constructor TTestLabChat.Create;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 514);
  StyleClass:='Card';
  FReply:=TGuiRoundButton.Create;
  FReply.Bounds:=GuiRect(448, 13, 128, 30);
  FReply.Caption:='Simulate reply';
  FReply.FontName:='inspector';
  FReply.OnClick:=Receive;
  Add(FReply);
  FChat:=TGuiChatBox.Create;
  FChat.Name:='Conversation';
  FChat.Bounds:=GuiRect(1, 56, 590, 398);
  FChat.FontName:='chat-body';
  FChat.SenderFontName:='inspector-heading';
  FChat.ShowPattern:=True;
  FChat.DetailFontName:='scene-detail';
  FChat.EmojiFontName:='emoji-grid';
  Add(FChat);
  FDraft:=TGuiEdit.Create;
  FDraft.Name:='Draft';
  FDraft.Placeholder:='Write a message';
  FDraft.Bounds:=GuiRect(12, 465, 520, 38);
  FDraft.FontName:='inspector';
  FDraft.OnSubmit:=SendDraft;
  FDraft.OnChange:=Changed;
  Add(FDraft);
  FSmile:=TChatSmileButton.Create;
  FSmile.Bounds:=GuiRect(17, 468, 32, 32);
  FSmile.Name:='Find emoji';
  FSmile.Hint:='Search emoji';
  FSmile.OnClick:=SearchEmoji;
  Add(FSmile);
  FSend:=TChatSendButton.Create;
  FSend.Bounds:=GuiRect(542, 465, 38, 38);
  FSend.FontName:='inspector-heading';
  FSend.StyleClass:='Primary';
  FSend.Name:='Send';
  FSend.Hint:='Send message (Enter)';
  FSend.OnClick:=SendDraft;
  Add(FSend);
  FPicker:=TGuiEmojiPicker.Create;
  FPicker.StyleClass:='Card';
  FPicker.Bounds:=GuiRect(608, 56, 362, 446);
  FPicker.FontName:='inspector';
  FPicker.EmojiFontName:='emoji-grid';
  FPicker.OnPick:=Pick;
  Add(FPicker);
  Reset;
end;

procedure TTestLabChat.Reset;
begin
  FDraft.Text:='';
  FSend.Enabled:=False;
  FNext:=0;
  FChat.Clear;
  FChat.AddNotice('Yesterday');
  FChat.AddIncoming('I uploaded the drone shots to the shared folder.', 'Leo', '18:22');
  FChat.AddOutgoing('Got them. I will try a new opening tonight.', '18:24', gcsRead);
  FChat.AddNotice('Today');
  FChat.AddIncoming('That opening shot! The colours are beautiful.', 'Maya', '09:41');
  FChat.AddIncoming(String(UTF8Encode(UnicodeString(#$D83D#$DE0D + ' ' + #$D83D#$DD25))), 'Maya', '09:41');
  FChat.AddOutgoing('Thanks! I held the wide shot for two more seconds so the title fades out before we cut to the cabin.', '09:42', gcsRead);
  FChat.AddIncoming('Can the music come in as the clouds part?', 'Leo', '09:44');
  FChat.AddOutgoing(String(UTF8Encode(UnicodeString('Good call ' + #$D83D#$DC4D + '  I will send a preview.'))), '09:45', gcsDelivered);
end;

procedure TTestLabChat.Changed(Sender: TGuiControl);
begin
  FSend.Enabled:=Trim(FDraft.Text) <> '';
end;

procedure TTestLabChat.SendDraft(Sender: TGuiControl);
begin
  if Trim(FDraft.Text) = '' then Exit;
  FChat.AddOutgoing(FDraft.Text, FormatDateTime('hh:nn', Now), gcsSent);
  FChat.ScrollToBottom;
  FDraft.Text:='';
  Changed(FDraft);
  if Assigned(Context) then Context.SetFocus(FDraft);
end;

procedure TTestLabChat.Receive(Sender: TGuiControl);
const
  REPLIES: array[0..2] of String = ('I have the new mix ready.', 'Uploading it to the project folder now.', 'How does it sound?');
var I: Integer;
begin
  for I:=FChat.MessageCount - 1 downto 0 do
    if FChat.Messages[I].Direction = gcdOutgoing then
    begin
      FChat.SetStatus(I, gcsRead);
      Break;
    end;
  FChat.AddIncoming(REPLIES[FNext], 'Leo', FormatDateTime('hh:nn', Now));
  FNext:=(FNext + 1) MOD Length(REPLIES);
end;

procedure TTestLabChat.SearchEmoji(Sender: TGuiControl);
begin
  if Assigned(Context) then Context.SetFocus(FPicker.Search);
end;

procedure TTestLabChat.Pick(Sender: TGuiControl);
begin
  if FPicker.InsertSelected(FDraft) AND Assigned(Context) then Context.SetFocus(FDraft);
end;

end.
