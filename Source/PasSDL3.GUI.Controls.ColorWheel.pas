unit PasSDL3.GUI.Controls.ColorWheel;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiColorWheel = class(TGuiControl)
  private
    FHue, FSaturation, FLuminance: TGuiFloat;
    FDrag: Integer;
    FOrigin: TGuiPoint;
    FOriginL: TGuiFloat;
    FOnChange: TGuiNotifyEvent;
    function GetColor: TGuiColor;
    procedure SetColor(const C: TGuiColor);
    procedure SetLuminance(AValue: TGuiFloat);
    procedure Pick(const P: TGuiPoint);
    function Radius: TGuiFloat;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure SetHSL(AHue, ASaturation, ALuminance: TGuiFloat);
    procedure Reset;
    function Center: TGuiPoint;
    function Puck: TGuiPoint;
    function LuminanceRect: TGuiRect;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Hue: TGuiFloat read FHue;
    property Saturation: TGuiFloat read FSaturation;
    property Luminance: TGuiFloat read FLuminance write SetLuminance;
    property SelectedColor: TGuiColor read GetColor write SetColor;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses Math, SysUtils, PasSDL3.GUI.Controls.Colors;

constructor TGuiColorWheel.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 248, 280);
  FLuminance:=0.5;
end;

procedure TGuiColorWheel.SetHSL(AHue, ASaturation, ALuminance: TGuiFloat);
begin
  if IsNan(AHue) OR IsInfinite(AHue) OR IsNan(ASaturation) OR IsInfinite(ASaturation) OR IsNan(ALuminance) OR IsInfinite(ALuminance) then
    raise EArgumentException.Create('Colour coordinates must be finite');
  AHue:=Frac(AHue);
  if AHue < 0 then AHue:=AHue + 1;
  ASaturation:=EnsureRange(ASaturation, 0.0, 1.0);
  ALuminance:=EnsureRange(ALuminance, 0.0, 1.0);
  if (FHue = AHue) AND (FSaturation = ASaturation) AND (FLuminance = ALuminance) then Exit;
  FHue:=AHue;
  FSaturation:=ASaturation;
  FLuminance:=ALuminance;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiColorWheel.SetLuminance(AValue: TGuiFloat);
begin
  SetHSL(FHue, FSaturation, AValue);
end;

procedure TGuiColorWheel.Reset;
begin
  FDrag:=0;
  SetHSL(0, 0, 0.5);
end;

function WheelColor(H, S, L: TGuiFloat): TGuiColor;
var C: TGuiColor;
    Chroma: TGuiFloat;
  function Component(V: Byte): Byte;
  begin
    Result:=EnsureRange(Round(255 * L + Chroma * (V - 127.5)), 0, 255);
  end;
begin
  C:=HueColor(H);
  Chroma:=(1 - Abs(2 * L - 1)) * S;
  Result:=GuiColor(Component(C.R), Component(C.G), Component(C.B));
end;

function TGuiColorWheel.GetColor: TGuiColor;
begin
  Result:=WheelColor(FHue, FSaturation, FLuminance);
end;

procedure TGuiColorWheel.SetColor(const C: TGuiColor);
var Peak, Low, D: Integer;
    H, S, L: Double;
begin
  Peak:=Max(C.R, Max(C.G, C.B));
  Low:=Min(C.R, Min(C.G, C.B));
  D:=Peak - Low;
  L:=(Peak + Low) / 510;
  S:=0;
  H:=FHue;
  if D > 0 then
  begin
    S:=D / (255 - Abs(Peak + Low - 255));
    if C.R = Peak then H:=(Integer(C.G) - C.B) / D
    else if C.G = Peak then H:=2 + (Integer(C.B) - C.R) / D
    else H:=4 + (Integer(C.R) - C.G) / D;
    H:=H / 6;
  end;
  SetHSL(H, S, L);
end;

function TGuiColorWheel.Radius: TGuiFloat;
begin
  Result:=Max(0, Min(Bounds.Width - 36, Bounds.Height - 66) / 2);
end;

function TGuiColorWheel.Center: TGuiPoint;
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiPoint(Round(R.Left + R.Width / 2), Round(R.Top + (R.Height - 30) / 2));
end;

function TGuiColorWheel.Puck: TGuiPoint;
var P: TGuiPoint;
begin
  P:=Center;
  Result:=GuiPoint(P.X + Cos(FHue * 2 * Pi) * Radius * FSaturation, P.Y + Sin(FHue * 2 * Pi) * Radius * FSaturation);
end;

function TGuiColorWheel.LuminanceRect: TGuiRect;
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left + 18, R.Top + R.Height - 27, Max(0, R.Width - 36), 18);
end;

procedure TGuiColorWheel.Pick(const P: TGuiPoint);
var D: TGuiPoint;
begin
  if FDrag = 2 then SetLuminance((P.X - LuminanceRect.Left) / Max(1, LuminanceRect.Width))
  else
  begin
    D:=GuiPoint(P.X - Center.X, P.Y - Center.Y);
    if (D.X = 0) AND (D.Y = 0) then SetHSL(FHue, 0, FLuminance)
    else SetHSL(ArcTan2(D.Y, D.X) / (2 * Pi), Hypot(D.X, D.Y) / Max(1, Radius), FLuminance);
  end;
end;

procedure TGuiColorWheel.DetachedFromContext;
begin
  FDrag:=0;
  inherited;
end;

procedure TGuiColorWheel.HandleEvent(var AEvent: TGuiEvent);
var P: TGuiPoint;
    Step: TGuiFloat;
begin
  if (FDrag <> 0) AND ((AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27))) then
  begin
    FDrag:=0;
    AEvent.Handled:=True;
    SetHSL(FOrigin.X, FOrigin.Y, FOriginL);
    Exit;
  end;
  if AEvent.Kind IN [gekMouseUp, gekBlur] then FDrag:=0;
  if NOT Enabled then Exit;
  P:=AEvent.Position;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if AEvent.Clicks >= 2 then
    begin
      Reset;
      Exit;
    end;
    FOrigin:=GuiPoint(FHue, FSaturation);
    FOriginL:=FLuminance;
    if GuiRectContains(LuminanceRect, P) then FDrag:=2
    else if Hypot(P.X - Center.X, P.Y - Center.Y) <= Radius + 7 then FDrag:=1
    else Exit;
    Pick(P);
    Exit;
  end;
  if (AEvent.Kind = gekMouseMove) AND (FDrag <> 0) then
  begin
    AEvent.Handled:=True;
    Pick(P);
    Exit;
  end;
  Step:=0.02;
  if gemShift IN AEvent.Modifiers then Step:=0.002;
  if AEvent.Kind = gekMouseWheel then
  begin
    AEvent.Handled:=True;
    SetLuminance(FLuminance + Step * Sign(AEvent.Delta.Y));
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000050: SetHSL(FHue - Step, FSaturation, FLuminance);
      $4000004F: SetHSL(FHue + Step, FSaturation, FLuminance);
      $40000052: SetHSL(FHue, FSaturation + Step, FLuminance);
      $40000051: SetHSL(FHue, FSaturation - Step, FLuminance);
      $4000004B: SetLuminance(FLuminance + Step);
      $4000004E: SetLuminance(FLuminance - Step);
      $4000004A: Reset;
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

procedure TGuiColorWheel.PaintSelf(ACanvas: TGuiCanvas);
var Rim: array[0..119] of TGuiColor;
    I: Integer;
    X, Y, D, A: TGuiFloat;
    P: TGuiPoint;
    R: TGuiRect;
    C: TGuiColor;
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  P:=Center;
  D:=Radius;
  if D < 2 then Exit;
  for I:=0 to High(Rim) do Rim[I]:=HueColor(I / Length(Rim));
  ACanvas.FillColorDisc(P, D + 4, GuiColor(148, 148, 148), Rim);
  for I:=0 to High(Rim) do Rim[I]:=WheelColor(I / Length(Rim), 1, FLuminance);
  ACanvas.FillColorDisc(P, D, WheelColor(0, 0, FLuminance), Rim);
  C:=GuiColor(255, 255, 255, 130);
  for I:=0 to 23 do
  begin
    A:=I * Pi / 12;
    X:=Cos(A);
    Y:=Sin(A);
    ACanvas.DrawLine(GuiPoint(P.X + X * (D + 7), P.Y + Y * (D + 7)), GuiPoint(P.X + X * (D + 10), P.Y + Y * (D + 10)), 1, C);
  end;
  ACanvas.FillRect(GuiRect(P.X - 5, P.Y, 11, 1), C);
  ACanvas.FillRect(GuiRect(P.X, P.Y - 5, 1, 11), C);
  P:=Puck;
  ACanvas.DrawRoundedBorder(GuiRect(P.X - 8, P.Y - 8, 16, 16), 8, 3, GuiColor(10, 10, 10));
  ACanvas.DrawRoundedBorder(GuiRect(P.X - 7, P.Y - 7, 14, 14), 7, 1.5, GuiColor(255, 255, 255));
  R:=LuminanceRect;
  for I:=0 to Ceil(R.Width) - 1 do
    ACanvas.FillRect(GuiRect(R.Left + I, R.Top + 5, 1, 8), WheelColor(FHue, FSaturation, I / Max(1, R.Width - 1)));
  X:=R.Left + R.Width * FLuminance;
  ACanvas.FillRoundedRect(GuiRect(X - 4, R.Top, 8, 18), 3, GuiColor(18, 19, 20));
  ACanvas.DrawRoundedBorder(GuiRect(X - 4, R.Top, 8, 18), 3, 1.5, Style.TextColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

end.
