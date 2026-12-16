unit Folio.Art;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI;

type
  TNote = class
    FTitle, FBody: String;
    FFavorite, FCover: Boolean;
  end;

  TNoteList = class(TGuiListBox)
  protected
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
  end;

  TTitleAlignment = class(TGuiSegmentedButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TAlpineCover = class(TGuiControl)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

implementation

uses
  SysUtils, Math, PasSDL3.GUI.Core, PasSDL3.GUI.Controls.Bars;

procedure TNoteList.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var
  Note: TNote;
  X, Y, W: Single;
  OldFont, Preview: String;
  Ink, Accent, TitleInk, BodyInk: TGuiColor;
begin
  if (ARect.Height < 44) OR (ARect.Width < 154) then
  begin
    inherited;
    Exit;
  end;
  Note:=TNote(Items.Objects[AIndex]);
  X:=ARect.Left + 12;
  Y:=Floor(ARect.Top + ARect.Height / 2);
  Accent:=Style.CheckedBorderColor;
  Ink:=Style.DisabledTextColor;
  TitleInk:=Style.TextColor;
  BodyInk:=Style.DisabledTextColor;
  if Style.ClassicEdges AND (AIndex = SelectedIndex) then
  begin
    ACanvas.FillRect(ARect, Style.FocusedBorderColor);
    TitleInk:=GuiColor(255, 255, 255);
    BodyInk:=TitleInk;
    Accent:=TitleInk;
  end;
  if Note.FFavorite then
    GuiDrawToolGlyph(ACanvas, gtgFavorite, GuiRect(X, Y - 16, 16, 16), GuiMixColor(Style.TextColor, GuiColor(229, 160, 14), 0.84))
  else
  begin
    if AIndex = SelectedIndex then Ink:=Accent;
    ACanvas.DrawRoundedBorder(GuiRect(X + 1, Y - 16, 14, 17), 2, 1, Ink);
    ACanvas.FillRect(GuiRect(X + 4, Y - 11, 8, 1), Ink);
    ACanvas.FillRect(GuiRect(X + 4, Y - 7, 5, 1), Ink);
  end;
  X:=X + 25;
  W:=ARect.Left + ARect.Width - X - 8;
  Preview:=Copy(Note.FBody, 1, 128);
  Preview:=StringReplace(StringReplace(Preview, #10, ' ', [rfReplaceAll]), #13, '', [rfReplaceAll]);
  if Preview = '' then Preview:='Empty note';
  OldFont:=ACanvas.FontName;
  try
    ACanvas.FontName:='strong';
    ACanvas.DrawText(ACanvas.FitCaption(Note.FTitle, W), GuiRect(X, Y - 19, W, 20), TitleInk);
    ACanvas.FontName:='small';
    ACanvas.DrawText(ACanvas.FitCaption(Preview, W), GuiRect(X, Y + 1, W, 18), BodyInk);
  finally
    ACanvas.FontName:=OldFont;
  end;
end;

procedure TTitleAlignment.PaintSelf(ACanvas: TGuiCanvas);
var
  I, J: Integer;
  R: TGuiRect;
  States: TGuiControlVisualStates;
  Ink: TGuiColor;
  X, Y, W: Single;
begin
  for I:=0 to Items.Count - 1 do
  begin
    R:=GuiInflateRect(SegmentRect(I), GuiBox(1));
    if R.Width < 16 then Continue;
    States:=SegmentStates(I);
    Ink:=GuiResolveTextColor(Style, States);
    if Style.ClassicEdges then PaintButtonFace(ACanvas, R, States)
    else if (gcvsChecked IN States) OR (gcvsHovered IN States) then
    begin
      ACanvas.FillRoundedRect(R, 4, GuiResolveBackgroundColor(Style, States));
      if gcvsChecked IN States then Ink:=Style.CheckedBorderColor;
    end;
    X:=Floor(R.Left + R.Width / 2) - 8;
    Y:=Floor(R.Top + R.Height / 2) - 6;
    for J:=0 to 3 do
    begin
      W:=16 - (J MOD 2) * 6;
      ACanvas.FillRect(GuiRect(X + (16 - W) * I / 2, Y + J * 4, W, 1.5), Ink);
    end;
    if Focused AND FocusVisible AND (I = FocusedIndex) then GuiPaintFocusIndicator(ACanvas, R, Style);
  end;
end;

procedure TAlpineCover.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  I: Integer;
  X, H, Y: Single;
  function P(AX, AY: Single): TGuiPoint;
  begin
    Result:=GuiPoint(R.Left + R.Width * AX / 800, R.Top + R.Height * AY / 160);
  end;
  procedure Mountain(ALeft, APeak, ATop, ARight: Single; const AColor: TGuiColor);
  begin
    ACanvas.FillConvexPolygon([P(ALeft, 110), P(APeak, ATop), P(ARight, 110)], AColor);
  end;
begin
  R:=AbsoluteBounds;
  if (R.Width < 1) OR (R.Height < 1) then Exit;
  ACanvas.PushClipRect(R);
  try
    if Style.ClassicEdges then ACanvas.FillRect(R, GuiColor(0, 128, 128))
    else ACanvas.FillRoundedGradient(R, 6, GuiColor(113, 159, 221), GuiColor(255, 207, 159));
    H:=R.Height * 0.175;
    ACanvas.FillRoundedRect(GuiRect(R.Left + R.Width * 0.61 - H, R.Top + R.Height * 0.26, 2 * H, 2 * H), H, GuiColor(255, 239, 195));
    Mountain(120, 313, 56, 450, GuiColor(146, 140, 171));
    Mountain(305, 433, 78, 570, GuiColor(146, 140, 171));
    Mountain(410, 560, 52, 740, GuiColor(146, 140, 171));
    Mountain(-90, 106, 19, 278, GuiColor(97, 112, 154));
    Mountain(10, 178, 39, 371, GuiColor(97, 112, 154));
    Mountain(89, 266, 61, 438, GuiColor(97, 112, 154));
    Mountain(429, 625, 28, 861, GuiColor(97, 112, 154));
    ACanvas.FillConvexPolygon([P(44, 48), P(106, 19), P(163, 49), P(105, 33)], GuiColor(234, 217, 219));
    ACanvas.FillConvexPolygon([P(555, 57), P(625, 28), P(701, 54), P(627, 39)], GuiColor(234, 217, 219));
    Mountain(-300, 58, 46, 420, GuiColor(58, 85, 125));
    Mountain(370, 735, 48, 960, GuiColor(58, 85, 125));
    ACanvas.FillRoundedGradient(GuiRect(R.Left, P(0, 110).Y, R.Width, R.Height * 0.32), 0,
      GuiColor(168, 201, 218), GuiColor(74, 123, 151));
    for I:=0 to 4 do
      ACanvas.DrawLine(P(433 + I * 9, 114 + I * 4), P(533 - I * 10, 114 + I * 4), 1.5, GuiColor(255, 223, 186, 210));
    ACanvas.FillConvexPolygon([P(0, 69), P(269, 160), P(0, 160)], GuiColor(22, 54, 84));
    ACanvas.FillConvexPolygon([P(800, 70), P(800, 160), P(540, 160)], GuiColor(22, 54, 84));
    for I:=0 to 95 do
    begin
      X:=(I * 37) MOD 205;
      H:=(12 + ((I * 47) MOD 58)) * (1 - X / 240);
      Y:=84 + X * 0.35;
      if Odd(I) then X:=800 - X;
      ACanvas.FillConvexPolygon([P(X - H * 0.22, Y), P(X, Y - H), P(X + H * 0.22, Y)], GuiColor(22, 54, 84));
    end;
    if Style.ClassicEdges then GuiDrawClassicEdge(ACanvas, R, True);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
