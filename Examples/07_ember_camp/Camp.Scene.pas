unit Camp.Scene;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses PasSDL3.GUI.Renderer.Canvas;

const
  CAMP_WIDTH = 448;
  CAMP_HEIGHT = 252;

procedure DrawValley(C: TGuiCanvas; ADawn: Boolean);
procedure DrawCamp(C: TGuiCanvas; ATick: UInt64; AHeat: Integer; AFireflies: Boolean);

implementation

uses Math, PasSDL3.GUI.Types;

function RGB(AColor: Cardinal): TGuiColor;
begin
  Result:=GuiColor((AColor SHR 16) AND 255, (AColor SHR 8) AND 255, AColor AND 255);
end;

procedure Block(C: TGuiCanvas; X, Y, W, H: Integer; AColor: Cardinal);
begin
  C.FillRect(GuiRect(X, Y, W, H), RGB(AColor));
end;

procedure Star(C: TGuiCanvas; X, Y, Size: Integer; AColor: Cardinal);
begin
  Block(C, X - Size, Y, Size * 2 + 1, 1, AColor);
  Block(C, X, Y - Size, 1, Size * 2 + 1, AColor);
end;

procedure DrawValley(C: TGuiCanvas; ADawn: Boolean);
type TSky = array[0..8] of Cardinal;
const
  NIGHT: TSky = ($211847, $31205A, $482F77, $69428D, $A6589A, $E28395, $FFB485, $FFA282, $FC8794);
  DAWN: TSky = ($47529B, $6385BF, $83B8D5, $B6D6D8, $FAD5B1, $FFE59E, $FFC075, $FFA278, $FF9472);
var
  X, Y, D, I, K, H, Span, MX, MY: Integer;
  Sky: TSky;
  Seed: Cardinal;
  function Pick(Limit: Integer): Integer;
  begin
    Seed:=(Seed * 25173 + 13849) AND 65535;
    Result:=Seed * Cardinal(Limit) SHR 16;
  end;
  procedure Pine(PX, PY, Size: Integer; Ink: Cardinal);
  var J, W, L, Tier: Integer;
  begin
    Tier:=Max(3, Size DIV 6);
    Block(C, PX - Size DIV 55, PY - Size DIV 2, 1 + 2 * (Size DIV 55), Size DIV 2, Ink);
    for J:=1 to Size * 9 DIV 10 do
    begin
      W:=Round(J * (0.12 + 0.145 * ((J - 1) MOD Tier) / Tier));
      L:=Max(0, W + Pick(3) - 1);
      Block(C, PX - L, PY - Size + J, L + Max(0, W + Pick(3) - 1) + 1, 1, Ink);
    end;
  end;
  procedure Mountain(CX, CY, Width: Integer; Shade, Light, Snow: Cardinal);
  var J, DX, Top, Fold: Integer;
  begin
    for J:=-Width to Width do
    begin
      DX:=Abs(J);
      Top:=CY + (146 - CY) * DX DIV Width + Round(2 * Sin(J * 0.37) + 3 * Sin(J * 0.19)) + Pick(3);
      if Top >= 147 then Continue;
      Fold:=Min(147, Top + Round((Width - DX) * (0.25 + 0.19 * Sin(J * 0.21))));
      Block(C, CX + J, Top, 1, 147 - Top, Shade);
      if J > 0 then Block(C, CX + J, Top, 1, Fold - Top, Light);
      if DX < Width DIV 3 then
        Block(C, CX + J, Top, 1, Max(1, (Width DIV 3 - DX) DIV 2 + Round(3 * Sin(J * 0.8))), Snow);
    end;
  end;
begin
  Seed:=471;
  if ADawn then Sky:=DAWN else Sky:=NIGHT;
  for I:=0 to 31 do
    C.FillRect(GuiRect(0, I * 5, CAMP_WIDTH, 5), GuiMixColor(RGB(Sky[I DIV 4]), RGB(Sky[I DIV 4 + 1]), (I MOD 4) / 4));
  if NOT ADawn then
    for I:=0 to 110 do
    begin
      X:=Pick(CAMP_WIDTH);
      Y:=Pick(96);
      if (I MOD 12) = 0 then Star(C, X, Y, 2, $FFE7B0)
      else Block(C, X, Y, 1, 1, $D1A5DF);
    end;
  MX:=310;
  MY:=53;
  if ADawn then MY:=87;
  for I:=4 downto 0 do
    for Y:=-22 - I * 4 to 22 + I * 4 do
    begin
      Span:=Round(Sqrt(Sqr(22 + I * 4) - Y * Y));
      if I = 0 then Block(C, MX - Span, MY + Y, 2 * Span + 1, 1, $FFF6BD)
      else C.FillRect(GuiRect(MX - Span, MY + Y, 2 * Span + 1, 1), GuiColor(255, 190, 130, 23));
    end;
  if NOT ADawn then
    for I:=0 to 12 do
      Block(C, MX - 14 + Pick(21), MY - 12 + Pick(24), 2 + Pick(5), 1 + Pick(2), $FFE3A0);
  for I:=0 to 24 do
  begin
    X:=Pick(CAMP_WIDTH);
    Y:=50 + Pick(68);
    for K:=0 to 3 do
    begin
      D:=Pick(9);
      C.FillRect(GuiRect(X + Pick(44), Y + D, 8 + Pick(37), 1 + Pick(3)), GuiColor(255, 185, 176, 75));
    end;
  end;
  Mountain(321, 110, 82, $8C568D, $A16598, $EE9FAE);
  Mountain(181, 84, 99, $634580, $93639F, $D68FB1);
  Mountain(259, 73, 83, $533A79, $80548E, $E397B1);
  Mountain(405, 69, 92, $46346D, $6E518B, $C68CBC);
  Mountain(66, 65, 98, $413366, $6A4485, $C68CBC);
  for X:=0 to CAMP_WIDTH - 1 do
  begin
    H:=Round(9 + 6 * Sin(X / 27) + 4 * Sin(X / 17));
    Block(C, X, 148 - H, 1, H + 2, $433369);
    if X MOD 3 = 0 then Pine(X, 150 - H, 4 + Pick(12), $433369);
  end;
  Block(C, 0, 149, CAMP_WIDTH, 60, $564485);
  for I:=0 to 260 do
  begin
    X:=Pick(CAMP_WIDTH);
    Y:=Pick(54);
    Block(C, X, 149 + Y, 3 + Pick(18), 1, $7562A3);
    if (I MOD 3) = 0 then Block(C, MX - 12 - Y DIV 3 + Pick(25 + Y DIV 2), 149 + Y, 2 + Pick(9), 1, $FFC89C);
  end;
  for I:=0 to 1 do
    for X:=0 to 105 do
    begin
      K:=X;
      if I = 1 then K:=447 - X;
      H:=(106 - X) DIV 4 + Pick(5);
      Block(C, K, 166 - H, 1, H + 6, $2E2553);
      if X MOD 4 = 0 then Pine(K, 168 - H, 12 + Pick(35), $2E2553);
    end;
  for I:=0 to 18 do
  begin
    X:=Pick(225);
    Pine(X, 198, 24 + Pick(85), $241F47);
  end;
  Pine(218, 198, 114, $201B3C);
  Pine(236, 196, 70, $2C2552);
  Pine(411, 196, 94, $261F45);
  Pine(439, 208, 161, $191631);
  Pine(8, 205, 155, $181530);
  for X:=0 to CAMP_WIDTH - 1 do
  begin
    Y:=187 + Round(5 * Sin(X / 28) + 4 * Cos(X / 11)) + Pick(4);
    Block(C, X, Y, 1, 252 - Y, $211934);
    Block(C, X, Y, 1, 8 + Pick(14), $372445);
    Block(C, X, Y, 1, 2 + Pick(5), $574064);
    if Pick(5) = 0 then Block(C, X, Y - Pick(5), 1, 6, $755073);
  end;
  for I:=0 to 280 do
    Block(C, Pick(CAMP_WIDTH), 200 + Pick(52), Pick(6) + 1, 1, $4A3051);
  { A canvas tent, pitched on the lakeshore. }
  for Y:=0 to 47 do
  begin
    Span:=Y * 2 DIV 3;
    Block(C, 265 - Span, 149 + Y, 45 + 2 * Span, 1, $1B1634);
    Block(C, 268 - Span, 149 + Y, 39 + Span * 2, 1, $A04451);
    Block(C, 268 - Span, 149 + Y, 37, 1, $793655);
    Block(C, 305 - Span, 149 + Y, Span * 2 + 1, 1, $FF9964);
    Block(C, 305 - Span, 149 + Y, 3, 1, $FFDA86);
    if Y > 11 then
    begin
      D:=(Y - 11) DIV 2;
      Block(C, 305 - D, 149 + Y, 2 * D + 1, 1, $56213C);
      Block(C, 308 - D, 149 + Y, D, 1, $FFB04F);
    end;
  end;
  Block(C, 265, 147, 42, 2, $FFCB78);
  Block(C, 268, 134, 2, 15, $25182F);
  Block(C, 270, 135, 11, 6, $EB5E52);
  Block(C, 280, 137, 5, 5, $FF8A61);
  for I:=0 to 38 do
  begin
    X:=Pick(CAMP_WIDTH);
    Pine(X, 270 + Pick(14), 26 + Pick(29), $151328);
  end;
end;

procedure DrawCamp(C: TGuiCanvas; ATick: UInt64; AHeat: Integer; AFireflies: Boolean);
const
  FIGURE: array[0..18] of String = (
    '......oooooo....',
    '....oorrrrrroo..',
    '...orrrppprrrro.',
    '..orppppppprrro.',
    '..oppprrrrrrrrro',
    '.opppooooorrrrro',
    '.opoooyyyoorrrdo',
    '.ooodoyyyoorddo.',
    '.oooddoodorddo..',
    '..ooooooooooo...',
    '...oyyyyyyyrro..',
    '..orrppprrrdddro',
    '..ordrrrrrddoooo',
    '.oodddrrdddddo..',
    'oyyooddddddodo..',
    'ooooobbbbbbooo..',
    '..obbooooboo....',
    '..oooo..oooo....',
    '................');
var
  X, Y, I, D, H, Phase, Size: Integer;
  Ink: Cardinal;
begin
  Phase:=(ATick DIV 100) MOD 4096;
  Size:=15 + AHeat DIV 4;
  for I:=6 downto 1 do
  begin
    D:=Size * I DIV 5;
    for Y:=-D to D do
    begin
      X:=Round(Sqrt(Sqr(D) - Sqr(Y)));
      C.FillRect(GuiRect(350 - X, 194 + Y, 1 + 2 * X, 1), GuiColor(255, 107, 34, 18));
    end;
  end;
  for I:=0 to 3 do
  begin
    Block(C, 336 + I * 8, 205 - (I MOD 2) * 2, 7, 5, $130E25);
    Block(C, 337 + I * 8, 205 - (I MOD 2) * 2, 5, 2, $A5584D);
  end;
  H:=6 + AHeat DIV 5;
  for I:=0 to 2 do
    for Y:=0 to H do
    begin
      X:=349 + Round(Sin(Phase * 0.6 + Y * 0.4) * Y / 7);
      D:=(H - Y) * 10 DIV H - I * 3;
      if D < 0 then Continue;
      case I of
        0: Ink:=$F55834;
        1: Ink:=$FFAC33;
        else Ink:=$FFF295;
      end;
      Block(C, X - D, 203 - Y, 1 + 2 * D, 1, Ink);
    end;
  for I:=0 to 8 do
  begin
    Y:=(Phase * 2 + I * 17) MOD (H + 22);
    X:=346 + Round(6 * Sin(I + Y / 7)) + I;
    Block(C, X, 196 - Y, 1, 2, $FFDB74);
  end;
  for Y:=0 to High(FIGURE) do
    for X:=1 to Length(FIGURE[Y]) do
    begin
      case FIGURE[Y][X] of
        'o': Ink:=$17132A;
        'r': Ink:=$E74B4D;
        'p': Ink:=$FF9960;
        'y': Ink:=$FFE480;
        'd': Ink:=$912F4C;
        'b': Ink:=$535281;
        else Continue;
      end;
      Block(C, 366 + X * 2, 171 + Y * 2, 2, 2, Ink);
    end;
  if AFireflies then
    for I:=0 to 24 do
    begin
      X:=14 + (I * 83) MOD 422 + Round(5 * Sin(ATick / 990 + I));
      Y:=130 + (I * 23) MOD 114 + Round(7 * Sin(ATick / 660 + 2 * I));
      if ((Phase + I) MOD 9) < 3 then
        C.FillRect(GuiRect(X - 1, Y - 1, 3, 3), GuiColor(165, 255, 117, 82));
      Block(C, X, Y, 1, 1, $D8FF9D);
    end;
end;

end.
