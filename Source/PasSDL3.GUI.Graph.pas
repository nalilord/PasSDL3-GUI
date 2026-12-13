unit PasSDL3.GUI.Graph;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiGraphView = record
  private
    FZoom: TGuiFloat;
    FOffset: TGuiPoint;
  public
    procedure Reset;
    procedure ZoomAt(const ALocalPoint: TGuiPoint; AFactor: TGuiFloat);
    procedure Pan(ADX, ADY: TGuiFloat);
    function Project(const ABounds: TGuiRect; const APoint: TGuiPoint): TGuiPoint;
    function Unproject(const ABounds: TGuiRect; const APoint: TGuiPoint): TGuiPoint;
    property Zoom: TGuiFloat read FZoom;
    property Offset: TGuiPoint read FOffset;
  end;

function GuiCubic(A, B, C, D, T: Double): Double;
function GuiBezierPoint(const A, B, C, D: TGuiPoint; T: Double): TGuiPoint;
procedure GuiDrawBezier(ACanvas: TGuiCanvas; const A, B, C, D: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
function GuiNearPoint(const A, B: TGuiPoint; ARadius: TGuiFloat): Boolean;

implementation

uses Math, SysUtils;

procedure TGuiGraphView.Reset;
begin
  FZoom:=1;
  FOffset:=GuiPoint(0, 0);
end;

procedure TGuiGraphView.ZoomAt(const ALocalPoint: TGuiPoint; AFactor: TGuiFloat);
var Next, Ratio: Double;
begin
  if IsNan(AFactor) OR IsInfinite(AFactor) OR (AFactor <= 0) then raise EArgumentException.Create('Invalid zoom factor');
  Next:=EnsureRange(FZoom * AFactor, 0.35, 4.0);
  Ratio:=Next / FZoom;
  FOffset:=GuiPoint(ALocalPoint.X + (FOffset.X - ALocalPoint.X) * Ratio, ALocalPoint.Y + (FOffset.Y - ALocalPoint.Y) * Ratio);
  FZoom:=Next;
end;

procedure TGuiGraphView.Pan(ADX, ADY: TGuiFloat);
begin
  FOffset:=GuiPoint(FOffset.X + ADX, FOffset.Y + ADY);
end;

function TGuiGraphView.Project(const ABounds: TGuiRect; const APoint: TGuiPoint): TGuiPoint;
begin
  Result:=GuiPoint(ABounds.Left + FOffset.X + APoint.X * FZoom, ABounds.Top + FOffset.Y + APoint.Y * FZoom);
end;

function TGuiGraphView.Unproject(const ABounds: TGuiRect; const APoint: TGuiPoint): TGuiPoint;
begin
  Result:=GuiPoint((APoint.X - ABounds.Left - FOffset.X) / FZoom, (APoint.Y - ABounds.Top - FOffset.Y) / FZoom);
end;

function GuiCubic(A, B, C, D, T: Double): Double;
var U: Double;
begin
  U:=1 - T;
  Result:=U * U * U * A + 3 * T * U * (U * B + T * C) + T * T * T * D;
end;

function GuiBezierPoint(const A, B, C, D: TGuiPoint; T: Double): TGuiPoint;
begin
  Result:=GuiPoint(GuiCubic(A.X, B.X, C.X, D.X, T), GuiCubic(A.Y, B.Y, C.Y, D.Y, T));
end;

procedure GuiDrawBezier(ACanvas: TGuiCanvas; const A, B, C, D: TGuiPoint; AWidth: TGuiFloat; const AColor: TGuiColor);
var I, Steps: Integer;
    P, Q: TGuiPoint;
begin
  Steps:=EnsureRange(Ceil((Abs(D.X - A.X) + Abs(D.Y - A.Y)) / 6), 24, 128);
  P:=A;
  for I:=1 to Steps do
  begin
    Q:=GuiBezierPoint(A, B, C, D, I / Steps);
    ACanvas.DrawLine(P, Q, AWidth, AColor);
    P:=Q;
  end;
end;

function GuiNearPoint(const A, B: TGuiPoint; ARadius: TGuiFloat): Boolean;
begin
  Result:=Sqr(A.X - B.X) + Sqr(A.Y - B.Y) <= Sqr(ARadius);
end;

end.
