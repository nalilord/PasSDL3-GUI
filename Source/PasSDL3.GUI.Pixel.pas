unit PasSDL3.GUI.Pixel;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

{ Snap opposite edges independently so adjacent cells share the same seam. }
function GuiPixelRect(const R: TGuiRect): TGuiRect;
procedure GuiPixelFace(ACanvas: TGuiCanvas; const R: TGuiRect; const AFill, AEdge: TGuiColor; ASunken: Boolean);
procedure GuiPixelFocus(ACanvas: TGuiCanvas; const R: TGuiRect; const AColor: TGuiColor);
procedure GuiPixelChoice(ACanvas: TGuiCanvas; const R: TGuiRect; const AStyle: TGuiStyle;
  const AStates: TGuiControlVisualStates; ARadio, AMixed: Boolean);

procedure GuiPixelDisc(ACanvas: TGuiCanvas; const Center: TGuiPoint; Radius: TGuiFloat; const Color: TGuiColor);

implementation

uses Math;

procedure GuiPixelDisc(ACanvas: TGuiCanvas; const Center: TGuiPoint; Radius: TGuiFloat; const Color: TGuiColor);
var I, W, N: Integer;
begin
  N:=Round(Radius);
  if N <= 0 then Exit;
  for I:=-N to N - 1 do
  begin
    W:=Round(Sqrt(Sqr(N * 1.0) - Sqr(I + 0.5)));
    ACanvas.FillRect(GuiRect(Round(Center.X) - W, Round(Center.Y) + I, W * 2, 1), Color);
  end;
end;

function GuiPixelRect(const R: TGuiRect): TGuiRect;
begin
  Result.Left:=Round(R.Left);
  Result.Top:=Round(R.Top);
  Result.Width:=Max(0, Round(R.Left + R.Width) - Result.Left);
  Result.Height:=Max(0, Round(R.Top + R.Height) - Result.Top);
end;

procedure GuiPixelFace(ACanvas: TGuiCanvas; const R: TGuiRect; const AFill, AEdge: TGuiColor; ASunken: Boolean);
var
  B: TGuiRect;
  Ink, Light, Shade: TGuiColor;
  W, H: Integer;
  procedure Bar(X, Y, Width, Height: Integer; const Color: TGuiColor);
  begin
    ACanvas.FillRect(GuiRect(B.Left + X, B.Top + Y, Width, Height), Color);
  end;
  procedure Rim(D, Cut: Integer; const Color: TGuiColor);
  var I, Start: Integer;
  begin
    Start:=D + Cut;
    Bar(Start, D, W - 2 * Start, 1, Color);
    Bar(Start, H - D - 1, W - 2 * Start, 1, Color);
    Bar(D, Start, 1, H - 2 * Start, Color);
    Bar(W - D - 1, Start, 1, H - 2 * Start, Color);
    for I:=1 to Cut - 1 do
    begin
      Bar(Start - I, D + I, 1, 1, Color);
      Bar(W - Start + I - 1, D + I, 1, 1, Color);
      Bar(Start - I, H - D - I - 1, 1, 1, Color);
      Bar(W - Start + I - 1, H - D - I - 1, 1, 1, Color);
    end;
  end;
begin
  B:=GuiPixelRect(R);
  W:=Round(B.Width);
  H:=Round(B.Height);
  if (W <= 0) OR (H <= 0) then Exit;
  if (W < 8) OR (H < 8) OR (AEdge.A = 0) then
  begin
    if AFill.A > 0 then ACanvas.FillRect(B, AFill);
    if AEdge.A > 0 then ACanvas.DrawBorder(B, 1, AEdge);
    Exit;
  end;
  Ink:=GuiMixColor(AEdge, GuiColor(6, 4, 20, AEdge.A), 0.94);
  Rim(0, 3, Ink);
  Rim(1, 2, AEdge);
  if AFill.A = 0 then Exit;
  Light:=GuiMixColor(AFill, GuiColor(255, 249, 224, AFill.A), 0.23);
  Shade:=GuiMixColor(AFill, Ink, 0.42);
  if ASunken then
  begin
    Bar(3, 2, W - 6, 1, Shade);
    Bar(2, 3, W - 4, 1, Shade);
    Bar(2, 4, W - 4, H - 7, AFill);
    Bar(3, H - 3, W - 6, 1, Light);
  end else
  begin
    Bar(3, 2, W - 6, 1, Light);
    Bar(2, 3, W - 4, H - 7, AFill);
    Bar(2, H - 4, W - 4, 1, Shade);
    Bar(3, H - 3, W - 6, 1, Shade);
  end;
end;

procedure GuiPixelFocus(ACanvas: TGuiCanvas; const R: TGuiRect; const AColor: TGuiColor);
var B: TGuiRect;
    I, X, Y, N: Integer;
begin
  B:=GuiPixelRect(GuiInflateRect(R, GuiBox(2)));
  N:=Min(5, Floor(Min(B.Width, B.Height) / 2));
  if N < 2 then Exit;
  for I:=0 to 3 do
  begin
    X:=Round(B.Left);
    Y:=Round(B.Top);
    if Odd(I) then Inc(X, Round(B.Width) - N);
    if I >= 2 then Inc(Y, Round(B.Height) - N);
    ACanvas.FillRect(GuiRect(X, Y + Ord(I >= 2) * (N - 1), N, 1), AColor);
    ACanvas.FillRect(GuiRect(X + (I AND 1) * (N - 1), Y, 1, N), AColor);
  end;
end;

procedure GuiPixelChoice(ACanvas: TGuiCanvas; const R: TGuiRect; const AStyle: TGuiStyle;
  const AStates: TGuiControlVisualStates; ARadio, AMixed: Boolean);
var
  B: TGuiRect;
  Mark: TGuiColor;
  I: Integer;
begin
  B:=GuiPixelRect(GuiRect(R.Left + 4, R.Top + (R.Height - 16) / 2, 16, 16));
  if ARadio then
  begin
    GuiPixelDisc(ACanvas, GuiPoint(B.Left + 8, B.Top + 8), 8, GuiResolveBorderColor(AStyle, AStates));
    GuiPixelDisc(ACanvas, GuiPoint(B.Left + 8, B.Top + 8), 6, GuiResolveBackgroundColor(AStyle, AStates));
  end else
    GuiPixelFace(ACanvas, B, GuiResolveBackgroundColor(AStyle, AStates), GuiResolveBorderColor(AStyle, AStates), True);
  if NOT (gcvsChecked IN AStates) then Exit;
  Mark:=AStyle.CheckedBorderColor;
  if gcvsDisabled IN AStates then Mark:=AStyle.DisabledTextColor;
  if AMixed then ACanvas.FillRect(GuiRect(B.Left + 4, B.Top + 7, 8, 2), Mark)
  else if ARadio then
  begin
    for I:=-3 to 3 do
      ACanvas.FillRect(GuiRect(B.Left + 4 + Abs(I), B.Top + 8 + I, 8 - 2 * Abs(I), 1), Mark);
  end else
    for I:=0 to 8 do
      ACanvas.FillRect(GuiRect(B.Left + 3 + I, B.Top + 10 - Abs(I - 3), 2, 2), Mark);
end;

end.
