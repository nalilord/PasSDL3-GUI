unit PasSDL3.GUI.Classic;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Math, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

const
  GuiClassicFrameSize = 3;
  GuiClassicTitleHeight = 22;

type
  TGuiClassicGlyph = (gcgMinimize, gcgMaximize, gcgRestore, gcgClose);

procedure GuiClassicWindowEdge(ACanvas: TGuiCanvas; const R: TGuiRect);
function GuiClassicCaptionRect(const R: TGuiRect; AHeight: TGuiFloat): TGuiRect;
function GuiClassicButtonRect(const R: TGuiRect; AIndex: Integer; AHasClose: Boolean): TGuiRect;
procedure GuiClassicCaption(ACanvas: TGuiCanvas; const R: TGuiRect; const AColor: TGuiColor; AActive: Boolean);
procedure GuiClassicCaptionText(ACanvas: TGuiCanvas; const R: TGuiRect; const ATitle: String; AActive: Boolean);
procedure GuiClassicCaptionButton(ACanvas: TGuiCanvas; const R: TGuiRect; AGlyph: TGuiClassicGlyph; APressed: Boolean);
procedure GuiDrawClassicEdge(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASunken: Boolean);
procedure GuiClassicFocus(ACanvas: TGuiCanvas; const R: TGuiRect; const AInk: TGuiColor);
procedure GuiClassicChoice(ACanvas: TGuiCanvas; const R: TGuiRect; ARadio, AChecked, AMixed, AEnabled, APressed: Boolean);
procedure GuiClassicArrow(ACanvas: TGuiCanvas; const R: TGuiRect; AOrientation: TGuiOrientation; AForward, APressed, AEnabled: Boolean);
procedure GuiClassicScrollBar(ACanvas: TGuiCanvas; const ATrack, ALane, AThumb: TGuiRect; AOrientation: TGuiOrientation;
  const AStyle: TGuiStyle; AEnabled: Boolean; APressedEnd: Integer);

implementation

procedure DrawEdge(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASunken, AWindow: Boolean);
var
  Light, Face, Shadow, Dark: TGuiColor;
  procedure Outline(const R: TGuiRect; const ATop, ABottom: TGuiColor);
  begin
    if (R.Width < 2) OR (R.Height < 2) then Exit;
    ACanvas.FillRect(GuiRect(R.Left, R.Top, R.Width - 1, 1), ATop);
    ACanvas.FillRect(GuiRect(R.Left, R.Top + 1, 1, R.Height - 2), ATop);
    ACanvas.FillRect(GuiRect(R.Left + R.Width - 1, R.Top, 1, R.Height - 1), ABottom);
    ACanvas.FillRect(GuiRect(R.Left, R.Top + R.Height - 1, R.Width, 1), ABottom);
  end;
begin
  Light:=GuiColor(255, 255, 255);
  Face:=GuiColor(192, 192, 192);
  Shadow:=GuiColor(128, 128, 128);
  Dark:=GuiColor(0, 0, 0);
  if AWindow then
  begin
    Outline(ARect, Face, Dark);
    Outline(GuiInflateRect(ARect, GuiBox(1)), Light, Shadow);
    Outline(GuiInflateRect(ARect, GuiBox(2)), Face, Face);
  end else
  if ASunken then
  begin
    Outline(ARect, Shadow, Light);
    Outline(GuiInflateRect(ARect, GuiBox(1)), Dark, Face);
  end else
  begin
    Outline(ARect, Light, Dark);
    Outline(GuiInflateRect(ARect, GuiBox(1)), Face, Shadow);
  end;
end;

procedure GuiDrawClassicEdge(ACanvas: TGuiCanvas; const ARect: TGuiRect; ASunken: Boolean);
begin
  DrawEdge(ACanvas, ARect, ASunken, False);
end;

procedure GuiClassicWindowEdge(ACanvas: TGuiCanvas; const R: TGuiRect);
begin
  DrawEdge(ACanvas, R, False, True);
end;

function GuiClassicCaptionRect(const R: TGuiRect; AHeight: TGuiFloat): TGuiRect;
begin
  Result:=GuiInflateRect(R, GuiBox(GuiClassicFrameSize));
  Result.Width:=Max(0, Result.Width);
  Result.Height:=Max(0, Min(Result.Height, AHeight - GuiClassicFrameSize - 1));
end;

function GuiClassicButtonRect(const R: TGuiRect; AIndex: Integer; AHasClose: Boolean): TGuiRect;
var X: TGuiFloat;
begin
  X:=R.Left + R.Width - 2 - (AIndex + 1) * 16;
  if AHasClose AND (AIndex > 0) then X:=X - 2;
  if (X < R.Left) OR (R.Height < 14) then Exit(GuiRect(0, 0, 0, 0));
  Result:=GuiRect(X, R.Top + Floor((R.Height - 14) / 2), 16, 14);
end;

procedure GuiClassicCaption(ACanvas: TGuiCanvas; const R: TGuiRect; const AColor: TGuiColor; AActive: Boolean);
begin
  if AActive then ACanvas.FillRect(R, AColor)
  else ACanvas.FillRect(R, GuiColor(128, 128, 128));
end;

procedure GuiClassicCaptionText(ACanvas: TGuiCanvas; const R: TGuiRect; const ATitle: String; AActive: Boolean);
var
  Ink: TGuiColor;
  Text: String;
  Bounds: TGuiRect;
begin
  if (R.Width <= 1) OR (R.Height <= 0) OR (ATitle = '') then Exit;
  if AActive then Ink:=GuiColor(255, 255, 255)
  else Ink:=GuiColor(192, 192, 192);
  Text:=ACanvas.FitCaption(ATitle, R.Width - 1);
  Bounds:=R;
  ACanvas.PushClipRect(R);
  try
    { Give the application's own font the extra stroke of a bold system caption. }
    ACanvas.DrawText(Text, Bounds, Ink, ghtaLeft, gvtaCenter);
    Bounds.Left:=Bounds.Left + 1;
    ACanvas.DrawText(Text, Bounds, Ink, ghtaLeft, gvtaCenter);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure GuiClassicCaptionButton(ACanvas: TGuiCanvas; const R: TGuiRect; AGlyph: TGuiClassicGlyph; APressed: Boolean);
var
  X, Y, I: Integer;
  Ink, Face: TGuiColor;
  procedure Window(AX, AY, ASize: Integer);
  begin
    ACanvas.FillRect(GuiRect(AX, AY, ASize, ASize), Ink);
    ACanvas.FillRect(GuiRect(AX + 1, AY + 2, ASize - 2, ASize - 3), Face);
  end;
begin
  if (R.Width < 16) OR (R.Height < 14) then Exit;
  Ink:=GuiColor(0, 0, 0);
  Face:=GuiColor(192, 192, 192);
  ACanvas.FillRect(R, Face);
  GuiDrawClassicEdge(ACanvas, R, APressed);
  X:=Floor(R.Left) + 3 + Ord(APressed);
  Y:=Floor(R.Top) + 2 + Ord(APressed);
  case AGlyph of
    gcgMinimize: ACanvas.FillRect(GuiRect(X + 1, Y + 7, 6, 2), Ink);
    gcgMaximize: Window(X, Y, 9);
    gcgRestore:
    begin
      Window(X + 2, Y, 7);
      Window(X, Y + 2, 7);
    end;
    gcgClose:
      for I:=0 to 6 do
      begin
        ACanvas.FillRect(GuiRect(X + 1 + I, Y + 1 + I, 2, 1), Ink);
        ACanvas.FillRect(GuiRect(X + 7 - I, Y + 1 + I, 2, 1), Ink);
      end;
  end;
end;

procedure GuiClassicFocus(ACanvas: TGuiCanvas; const R: TGuiRect; const AInk: TGuiColor);
var I, W, H: Integer;
begin
  W:=Floor(R.Width);
  H:=Floor(R.Height);
  if (W < 2) OR (H < 2) then Exit;
  for I:=0 to (W - 1) DIV 2 do
  begin
    ACanvas.FillRect(GuiRect(R.Left + I * 2, R.Top, 1, 1), AInk);
    ACanvas.FillRect(GuiRect(R.Left + W - 1 - I * 2, R.Top + H - 1, 1, 1), AInk);
  end;
  for I:=1 to (H - 2) DIV 2 do
  begin
    ACanvas.FillRect(GuiRect(R.Left, R.Top + I * 2, 1, 1), AInk);
    ACanvas.FillRect(GuiRect(R.Left + W - 1, R.Top + H - 1 - I * 2, 1, 1), AInk);
  end;
end;

procedure GuiClassicChoice(ACanvas: TGuiCanvas; const R: TGuiRect; ARadio, AChecked, AMixed, AEnabled, APressed: Boolean);
const
  { Scanline insets for the two concentric bevels and the face. }
  Outer: array[0..12] of Integer = (4, 3, 2, 1, 0, 0, 0, 0, 0, 1, 2, 3, 4);
  Inner: array[1..11] of Integer = (4, 3, 2, 1, 1, 1, 1, 1, 2, 3, 4);
  Face: array[2..10] of Integer = (5, 3, 3, 2, 2, 2, 3, 3, 5);
  Tick: array[0..6] of Integer = (2, 3, 4, 3, 2, 1, 0);
var
  X, Y, I: Integer;
  Paper, Ink: TGuiColor;
  procedure Rim(AInset: Integer; const AShadow, ALight: TGuiColor);
  var Split: Integer;
  begin
    Split:=EnsureRange(12 - I, AInset, 13 - AInset);
    if Split > AInset then ACanvas.FillRect(GuiRect(X + AInset, Y + I, Split - AInset, 1), AShadow);
    if Split < 13 - AInset then ACanvas.FillRect(GuiRect(X + Split, Y + I, 13 - AInset - Split, 1), ALight);
  end;
begin
  X:=Floor(R.Left);
  Y:=Floor(R.Top + (R.Height - 13) / 2);
  Paper:=GuiColor(255, 255, 255);
  if APressed OR NOT AEnabled then Paper:=GuiColor(192, 192, 192);
  Ink:=GuiColor(0, 0, 0);
  if NOT AEnabled OR AMixed then Ink:=GuiColor(128, 128, 128);
  if ARadio then
  begin
    for I:=0 to 12 do
    begin
      Rim(Outer[I], GuiColor(128, 128, 128), GuiColor(255, 255, 255));
      if (I >= 1) AND (I <= 11) then Rim(Inner[I], GuiColor(0, 0, 0), GuiColor(192, 192, 192));
      if (I >= 2) AND (I <= 10) then ACanvas.FillRect(GuiRect(X + Face[I], Y + I, 13 - Face[I] * 2, 1), Paper);
    end;
    if AChecked then
    begin
      ACanvas.FillRect(GuiRect(X + 4, Y + 5, 5, 3), Ink);
      ACanvas.FillRect(GuiRect(X + 5, Y + 4, 3, 5), Ink);
    end;
  end else
  begin
    ACanvas.FillRect(GuiRect(X + 2, Y + 2, 9, 9), Paper);
    GuiDrawClassicEdge(ACanvas, GuiRect(X, Y, 13, 13), True);
    if AChecked OR AMixed then
      for I:=0 to 6 do ACanvas.FillRect(GuiRect(X + 3 + I, Y + 3 + Tick[I], 1, 3), Ink);
  end;
end;

procedure GuiClassicArrow(ACanvas: TGuiCanvas; const R: TGuiRect; AOrientation: TGuiOrientation; AForward, APressed, AEnabled: Boolean);
var X, Y: Integer;
  procedure Glyph(ADelta: Integer; const AColor: TGuiColor);
  var I, P: Integer;
  begin
    for I:=0 to 3 do
    begin
      if AForward then P:=I - 2 else P:=1 - I;
      if AOrientation = goVertical then
        ACanvas.FillRect(GuiRect(X - 3 + I + ADelta, Y + P + ADelta, 7 - I * 2, 1), AColor)
      else
        ACanvas.FillRect(GuiRect(X + P + ADelta, Y - 3 + I + ADelta, 1, 7 - I * 2), AColor);
    end;
  end;
begin
  ACanvas.FillRect(R, GuiColor(192, 192, 192));
  if APressed then ACanvas.DrawBorder(R, 1, GuiColor(128, 128, 128))
  else GuiDrawClassicEdge(ACanvas, R, False);
  if (R.Width < 9) OR (R.Height < 9) then Exit;
  X:=Floor(R.Left + (R.Width - Ord(AOrientation = goVertical)) / 2);
  Y:=Floor(R.Top + (R.Height - Ord(AOrientation = goHorizontal)) / 2);
  if AEnabled then Glyph(Ord(APressed), GuiColor(0, 0, 0))
  else
  begin
    Glyph(1, GuiColor(255, 255, 255));
    Glyph(0, GuiColor(128, 128, 128));
  end;
end;

procedure GuiClassicScrollBar(ACanvas: TGuiCanvas; const ATrack, ALane, AThumb: TGuiRect; AOrientation: TGuiOrientation;
  const AStyle: TGuiStyle; AEnabled: Boolean; APressedEnd: Integer);
var First, Last, Thumb: TGuiRect;
begin
  First:=ATrack;
  Last:=ATrack;
  Thumb:=AThumb;
  if AOrientation = goVertical then
  begin
    First.Height:=ALane.Top - ATrack.Top;
    Last.Height:=First.Height;
    Last.Top:=ALane.Top + ALane.Height;
    Thumb.Top:=Round(AThumb.Top);
    Thumb.Height:=Round(AThumb.Top + AThumb.Height) - Thumb.Top;
  end else
  begin
    First.Width:=ALane.Left - ATrack.Left;
    Last.Width:=First.Width;
    Last.Left:=ALane.Left + ALane.Width;
    Thumb.Left:=Round(AThumb.Left);
    Thumb.Width:=Round(AThumb.Left + AThumb.Width) - Thumb.Left;
  end;
  ACanvas.FillDither(ALane, AStyle.ScrollTrackColor, AStyle.ScrollThumbColor);
  if (First.Width > 0) AND (First.Height > 0) then
  begin
    GuiClassicArrow(ACanvas, First, AOrientation, False, APressedEnd = -1, AEnabled);
    GuiClassicArrow(ACanvas, Last, AOrientation, True, APressedEnd = 1, AEnabled);
  end;
  if NOT AEnabled OR (Thumb.Width <= 0) OR (Thumb.Height <= 0) then Exit;
  ACanvas.FillRect(Thumb, AStyle.ScrollThumbColor);
  GuiDrawClassicEdge(ACanvas, Thumb, False);
end;

end.
