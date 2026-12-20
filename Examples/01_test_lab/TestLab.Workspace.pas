unit TestLab.Workspace;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Controls, PasSDL3.GUI.Renderer.Canvas;

type
  TLabHeader = class(TGuiPanel)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TLabNavigation = class(TGuiListBox)
  protected
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
  end;

implementation

uses Math;

procedure TLabHeader.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Accent: TGuiColor;
  X, Y, LabelX: TGuiFloat;
begin
  R:=AbsoluteBounds;
  X:=R.Left + 20;
  Y:=R.Top + 20;
  Accent:=Style.CheckedBorderColor;
  ACanvas.FillRect(R, Style.BackgroundColor);
  ACanvas.FillRect(GuiRect(R.Left, R.Top + R.Height - 1, R.Width, 1), Style.BorderColor);
  ACanvas.FillRoundedRect(GuiRect(X, Y, 12, 12), 3, Accent);
  ACanvas.FillRoundedRect(GuiRect(X + 15, Y, 12, 12), 3, GuiMixColor(Accent, Style.TextColor, 0.48));
  ACanvas.FillRoundedRect(GuiRect(X, Y + 15, 12, 12), 3, GuiMixColor(Accent, Style.BackgroundColor, 0.38));
  ACanvas.DrawRoundedBorder(GuiRect(X + 15, Y + 15, 12, 12), 3, 2, Accent);
  ACanvas.FontName:='lab-brand';
  LabelX:=X + 40 + ACanvas.MeasureText('PasSDL3').Width + 10;
  ACanvas.DrawText('PasSDL3', GuiRect(X + 40, Y - 3, 94, 32), Style.TextColor);
  ACanvas.FontName:='inspector';
  ACanvas.DrawText('Test Lab', GuiRect(LabelX, Y - 2, 65, 32), Style.DisabledTextColor);
  ACanvas.FillRect(GuiRect(R.Left + 205, Y - 1, 1, 30), Style.BorderColor);
end;

procedure TLabNavigation.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var
  X, Y: TGuiFloat;
  Ink, TextInk: TGuiColor;
  I: Integer;
  procedure Line(AX, AY, BX, BY: Integer);
  begin
    ACanvas.DrawLine(GuiPoint(X + AX, Y + AY), GuiPoint(X + BX, Y + BY), 1.25, Ink);
  end;
  procedure Box(AX, AY, W, H: Integer);
  begin
    ACanvas.DrawRoundedBorder(GuiRect(X + AX, Y + AY, W, H), 1.5, 1, Ink);
  end;
  procedure Dot(AX, AY: Integer);
  begin
    ACanvas.FillRoundedRect(GuiRect(X + AX - 2, Y + AY - 2, 4, 4), 2, Ink);
  end;
begin
  X:=Round(ARect.Left + 9);
  Y:=Round(ARect.Top + ARect.Height / 2) - 7;
  Ink:=Style.DisabledTextColor;
  TextInk:=GuiMixColor(Style.TextColor, Ink, 0.25);
  ACanvas.FontName:=FontName;
  if AIndex = SelectedIndex then
  begin
    Ink:=Style.CheckedBorderColor;
    TextInk:=Style.TextColor;
    if Style.ClassicEdges then
    begin
      ACanvas.FillRect(ARect, Style.FocusedBorderColor);
      Ink:=GuiColor(255, 255, 255);
      TextInk:=Ink;
    end;
    ACanvas.FontName:='inspector-heading';
    if ACanvas.MeasureText(Items[AIndex]).Width > ARect.Width - 36 then ACanvas.FontName:=FontName;
  end;
  case AIndex of
    0:
    begin
      ACanvas.DrawRoundedBorder(GuiRect(X, Y + 3, 15, 9), 5, 1, Ink);
      Dot(10, 7);
    end;
    1:
    begin
      Line(1, 2, 13, 2);
      Line(7, 2, 7, 13);
      Line(4, 13, 10, 13);
    end;
    2:
      for I:=0 to 2 do
      begin
        Line(0, 3 + I * 5, 3, 3 + I * 5);
        Line(5, 3 + I * 5, 15, 3 + I * 5);
      end;
    3, 10:
      for I:=0 to 2 do
      begin
        Line(0, 3 + I * 5, 15, 3 + I * 5);
        Dot(4 + (I MOD 2) * 6 + AIndex DIV 5, 3 + I * 5);
      end;
    4, 5, 18, 21:
    begin
      Box(0, 1, 15, 13);
      Line(0, 6, 15, 6);
      if AIndex IN [4, 18] then Line(5, 6, 5, 14);
      if AIndex = 5 then Line(6, 2, 6, 6);
      if AIndex = 18 then Line(0, 10, 15, 10);
      if AIndex = 21 then Dot(10, 10);
    end;
    6:
    begin
      Box(0, 1, 11, 9);
      ACanvas.FillRect(GuiRect(X + 4, Y + 5, 11, 9), Style.BackgroundColor);
      Box(4, 5, 11, 9);
    end;
    7, 13:
    begin
      Box(1, 2, 13, 11);
      Line(2, 11, 6, 6);
      Line(6, 6, 13, 12);
      Dot(10, 5);
    end;
    8, 24:
      for I:=0 to 4 do
        Line(1 + 3 * I, 7 - (I * 3 + 1) MOD 8, 1 + 3 * I, 9 + (I * 3 + 1) MOD 8);
    9:
    begin
      Box(1, 1, 13, 13);
      ACanvas.DrawCheckMark(GuiRect(X + 4, Y + 5, 7, 5), Ink);
    end;
    11:
      for I:=0 to 2 do Box(I * 5, 1 + Abs(I - 1) * 4, 4, 13 - Abs(I - 1) * 4);
    12:
    begin
      Box(0, 2, 9, 5);
      Box(4, 9, 11, 5);
      Line(11, 0, 11, 15);
    end;
    14:
    begin
      Box(1, 1, 6, 13);
      Box(9, 1, 5, 13);
      Line(1, 8, 7, 8);
    end;
    15:
      for I:=0 to 3 do Box(I MOD 2 * 8, I DIV 2 * 8, 6, 6);
    16, 17:
    begin
      Line(2, 12, 8, 3);
      Line(8, 3, 14, 8);
      Dot(2, 12);
      Dot(8, 3);
      Dot(14, 8);
      if AIndex = 17 then Line(2, 12, 14, 8);
    end;
    19:
    begin
      Box(0, 2, 15, 11);
      for I:=0 to 2 do Line(3 + 4 * I, 6, 5 + 4 * I, 6);
      Line(4, 10, 11, 10);
    end;
    20:
    begin
      Box(0, 4, 15, 10);
      Line(1, 2, 6, 2);
      Line(6, 2, 8, 4);
    end;
    22:
    begin
      Line(5, 3, 1, 7);
      Line(1, 7, 5, 11);
      Line(10, 3, 14, 7);
      Line(14, 7, 10, 11);
    end;
    23:
    begin
      Line(1, 7, 7, 1);
      Line(7, 1, 13, 7);
      Line(13, 7, 7, 13);
      Line(7, 13, 1, 7);
    end;
    29:
    begin
      Line(1, 4, 8, 1);
      Line(8, 1, 15, 4);
      for I:=0 to 2 do
      begin
        Line(1, 4 + 4 * I, 8, 7 + 4 * I);
        Line(8, 7 + 4 * I, 15, 4 + 4 * I);
      end;
    end;
    27:
      for I:=0 to 8 do
        ACanvas.FillRoundedRect(GuiRect(X + (I MOD 3) * 5, Y + 1 + (I DIV 3) * 5, 3, 3), 1.5, Ink);
    26:
    begin
      Box(0, 1, 15, 10);
      Line(3, 11, 3, 14);
      Line(3, 14, 7, 11);
      Line(4, 5, 11, 5);
      Line(4, 8, 8, 8);
    end;
    25:
    begin
      ACanvas.DrawRoundedBorder(GuiRect(X, Y, 15, 15), 8, 1, Ink);
      Dot(9, 5);
    end;
  end;
  ACanvas.DrawText(Items[AIndex], GuiInflateRect(ARect, GuiBoxLTRB(34, 0, 1, 0)), TextInk);
  ACanvas.FontName:=FontName;
end;

end.
