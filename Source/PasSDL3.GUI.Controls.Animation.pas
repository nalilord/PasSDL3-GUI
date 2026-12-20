unit PasSDL3.GUI.Controls.Animation;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiVectorLayer = class
  private
    FPoints: array of TGuiPoint;
    FBounds: TGuiRect;
    FColor, FEndColor: TGuiColor;
    FOffset: TGuiPoint;
    FDelay, FDuration: Cardinal;
    FOvershoot, FStartOpacity: TGuiFloat;
  public
    procedure EnterFrom(const AOffset: TGuiPoint; ADelay, ADuration: Cardinal; AStartOpacity: TGuiFloat = 0; AOvershoot: TGuiFloat = 0);
    property Color: TGuiColor read FColor write FColor;
    property EndColor: TGuiColor read FEndColor write FEndColor;
  end;

  TGuiVectorAnimation = class(TGuiControl)
  private type
    TLightPass = record
      FStart, FDuration: Cardinal;
      FRepeating: Boolean;
      FFirst, FLast, FNormal: TGuiPoint;
      FWidth, FRadius, FStrength: Single;
      FColor: TGuiColor;
    end;
    TLight = record
      FCenter: TGuiPoint;
      FNX, FNY: Double;
      FRadius, FStrength: Single;
      FColor: TGuiColor;
    end;
  private
    FLayers: array of TGuiVectorLayer;
    FPasses: array of TLightPass;
    FLights: array of TLight;
    FLightCount: Integer;
    FViewBox: TGuiRect;
    FStartTime, FPosition: UInt64;
    FPlaying, FStarted: Boolean;
    FLoopStart, FLoopDuration: Cardinal;
    FImage: TGuiPixelImage;
    FPixels: TGuiPixels;
    FCoverage: array of Single;
    FWidth, FHeight: Integer;
    FSX, FSY: Double;
    procedure SetViewBox(const AValue: TGuiRect);
    function GetPosition: UInt64;
    procedure SetPosition(AValue: UInt64);
    procedure SetPlaying(AValue: Boolean);
    procedure PrepareLights(ATime: UInt64);
    procedure PaintGlow(const ALight: TLight);
    procedure PaintLayer(ALayer: TGuiVectorLayer; ATime: UInt64);
    procedure Render(ACanvas: TGuiCanvas; const ADest: TGuiRect; ATime: UInt64);
  protected
    function AnimationTime: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function AddPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor): TGuiVectorLayer;
    procedure AddLightPass(AStart, ADuration: Cardinal; const AFirst, ALast, ANormal: TGuiPoint;
      AWidth, ARadius, AStrength: TGuiFloat; const AColor: TGuiColor; ARepeating: Boolean = False);
    procedure ClearLayers;
    procedure Restart;
    procedure PaintAt(ACanvas: TGuiCanvas; const ABounds: TGuiRect; ATime: UInt64);
    property ViewBox: TGuiRect read FViewBox write SetViewBox;
    property LoopStart: Cardinal read FLoopStart write FLoopStart;
    property LoopDuration: Cardinal read FLoopDuration write FLoopDuration;
    property Playing: Boolean read FPlaying write SetPlaying;
    property Position: UInt64 read GetPosition write SetPosition;
  end;

implementation

function Smooth(AValue: Double): Double; inline;
begin
  if AValue <= 0 then Exit(0);
  if AValue >= 1 then Exit(1);
  Result:=Sqr(AValue) * (3 - 2 * AValue);
end;

function Finite(AValue: TGuiFloat): Boolean; inline;
begin
  Result:=NOT IsNan(AValue) AND NOT IsInfinite(AValue);
end;

procedure CheckPoint(const P: TGuiPoint);
begin
  if NOT Finite(P.X) OR NOT Finite(P.Y) then raise EArgumentException.Create('Vector coordinates must be finite');
end;

procedure TGuiVectorLayer.EnterFrom(const AOffset: TGuiPoint; ADelay, ADuration: Cardinal; AStartOpacity, AOvershoot: TGuiFloat);
begin
  CheckPoint(AOffset);
  if NOT Finite(AStartOpacity) OR (AStartOpacity < 0) OR (AStartOpacity > 1) OR
    NOT Finite(AOvershoot) OR (AOvershoot < 0) OR (AOvershoot > 1) then
    raise EArgumentException.Create('Opacity and overshoot must be in 0..1');
  FOffset:=AOffset;
  FDelay:=ADelay;
  FDuration:=ADuration;
  FStartOpacity:=AStartOpacity;
  FOvershoot:=AOvershoot;
end;

constructor TGuiVectorAnimation.Create;
begin
  inherited Create;
  Bounds:=GuiRect(0, 0, 128, 128);
  FViewBox:=GuiRect(0, 0, 100, 100);
  FPlaying:=True;
end;

destructor TGuiVectorAnimation.Destroy;
begin
  ClearLayers;
  inherited;
end;

procedure TGuiVectorAnimation.ClearLayers;
var Layer: TGuiVectorLayer;
begin
  for Layer IN FLayers do Layer.Free;
  FLayers:=nil;
  FPasses:=nil;
  FLights:=nil;
  FPixels:=nil;
  FCoverage:=nil;
  FreeAndNil(FImage);
  FPosition:=0;
  FStarted:=False;
end;

function TGuiVectorAnimation.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;
end;

function TGuiVectorAnimation.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

function TGuiVectorAnimation.GetPosition: UInt64;
var Stamp: UInt64;
begin
  Result:=FPosition;
  if NOT FPlaying OR NOT FStarted then Exit;
  Stamp:=AnimationTime;
  if Stamp <= FStartTime then Exit;
  if Stamp - FStartTime > High(UInt64) - Result then Exit(High(UInt64));
  Inc(Result, Stamp - FStartTime);
end;

procedure TGuiVectorAnimation.SetPosition(AValue: UInt64);
begin
  FPosition:=AValue;
  if FStarted then FStartTime:=AnimationTime;
end;

procedure TGuiVectorAnimation.SetPlaying(AValue: Boolean);
begin
  if FPlaying = AValue then Exit;
  FPosition:=GetPosition;
  FPlaying:=AValue;
  if FStarted AND AValue then FStartTime:=AnimationTime;
end;

procedure TGuiVectorAnimation.Restart;
begin
  FPosition:=0;
  FStarted:=False;
  FPlaying:=True;
end;

procedure TGuiVectorAnimation.SetViewBox(const AValue: TGuiRect);
begin
  if NOT Finite(AValue.Left) OR NOT Finite(AValue.Top) OR NOT Finite(AValue.Width) OR NOT Finite(AValue.Height) OR
    (AValue.Width <= 0) OR (AValue.Height <= 0) then raise EArgumentException.Create('Invalid vector view box');
  FViewBox:=AValue;
end;

function TGuiVectorAnimation.AddPolygon(const APoints: array of TGuiPoint; const AColor: TGuiColor): TGuiVectorLayer;
var
  I, J, K: Integer;
  L, T, R, B, DX, DY, Cross, X, Y: Double;
  Sign: Integer;
begin
  if (Length(APoints) < 3) OR (Length(APoints) > 64) then raise EArgumentException.Create('Expected 3..64 convex polygon vertices');
  for I:=0 to High(APoints) do CheckPoint(APoints[I]);
  L:=APoints[0].X;
  R:=L;
  T:=APoints[0].Y;
  B:=T;
  Sign:=0;
  for I:=0 to High(APoints) do
  begin
    L:=Min(L, APoints[I].X);
    R:=Max(R, APoints[I].X);
    T:=Min(T, APoints[I].Y);
    B:=Max(B, APoints[I].Y);
    J:=(I + 1) MOD Length(APoints);
    X:=APoints[I].X;
    Y:=APoints[I].Y;
    DX:=APoints[J].X - X;
    DY:=APoints[J].Y - Y;
    for K:=0 to High(APoints) do
    begin
      if (K = I) OR (K = J) then Continue;
      Cross:=DX * (APoints[K].Y - Y) - DY * (APoints[K].X - X);
      if Cross = 0 then Continue;
      if Sign = 0 then Sign:=Math.Sign(Cross);
      if Sign * Cross < 0 then raise EArgumentException.Create('Expected a convex polygon in perimeter order');
    end;
  end;
  if (Sign = 0) OR (R - L > MaxSingle) OR (B - T > MaxSingle) then raise EArgumentException.Create('Invalid polygon bounds');
  SetLength(FLayers, Length(FLayers) + 1);
  Result:=TGuiVectorLayer.Create;
  FLayers[High(FLayers)]:=Result;
  SetLength(Result.FPoints, Length(APoints));
  for I:=0 to High(APoints) do Result.FPoints[I]:=APoints[I];
  Result.FBounds:=GuiRect(L, T, R - L, B - T);
  Result.FColor:=AColor;
  Result.FEndColor:=AColor;
end;

procedure TGuiVectorAnimation.AddLightPass(AStart, ADuration: Cardinal; const AFirst, ALast, ANormal: TGuiPoint;
  AWidth, ARadius, AStrength: TGuiFloat; const AColor: TGuiColor; ARepeating: Boolean);
var
  N: Integer;
  D: Double;
begin
  CheckPoint(AFirst);
  CheckPoint(ALast);
  CheckPoint(ANormal);
  D:=Hypot(ANormal.X, ANormal.Y);
  if (ADuration = 0) OR (D = 0) OR NOT Finite(AWidth) OR (AWidth <= 0) OR NOT Finite(ARadius) OR (ARadius < 0) OR
    NOT Finite(AStrength) OR (AStrength < 0) OR (AStrength > 1) then raise EArgumentException.Create('Invalid light pass');
  N:=Length(FPasses);
  SetLength(FPasses, N + 1);
  SetLength(FLights, N + 1);
  FPasses[N].FStart:=AStart;
  FPasses[N].FDuration:=ADuration;
  FPasses[N].FFirst:=AFirst;
  FPasses[N].FLast:=ALast;
  FPasses[N].FNormal:=GuiPoint(ANormal.X / D, ANormal.Y / D);
  FPasses[N].FWidth:=AWidth;
  FPasses[N].FRadius:=ARadius;
  FPasses[N].FStrength:=AStrength;
  FPasses[N].FColor:=AColor;
  FPasses[N].FRepeating:=ARepeating;
end;

procedure TGuiVectorAnimation.PrepareLights(ATime: UInt64);
var
  Pass: TLightPass;
  T: UInt64;
  U: Double;
  Light: TLight;
begin
  FLightCount:=0;
  for Pass IN FPasses do
  begin
    T:=ATime;
    if Pass.FRepeating then
    begin
      if (FLoopDuration = 0) OR (T < FLoopStart) then Continue;
      T:=(T - FLoopStart) MOD FLoopDuration;
    end;
    if (T < Pass.FStart) OR (T - Pass.FStart >= Pass.FDuration) then Continue;
    U:=(T - Pass.FStart) / Pass.FDuration;
    Light.FCenter:=GuiPoint(Pass.FFirst.X * (1 - U) + Pass.FLast.X * U, Pass.FFirst.Y * (1 - U) + Pass.FLast.Y * U);
    Light.FNX:=Pass.FNormal.X;
    Light.FNY:=Pass.FNormal.Y;
    Light.FNX:=Light.FNX / Pass.FWidth;
    Light.FNY:=Light.FNY / Pass.FWidth;
    Light.FRadius:=Pass.FRadius;
    Light.FColor:=Pass.FColor;
    Light.FStrength:=Pass.FStrength * Smooth(U * 6) * Smooth((1 - U) * 6);
    FLights[FLightCount]:=Light;
    Inc(FLightCount);
  end;
end;

{ Straight alpha keeps partial edge coverage intact on transparent backgrounds. }
procedure Over(var Dest: TGuiColor; const Source: TGuiColor);
var Remaining, A: Integer;
begin
  if (Dest.A = 0) OR (Source.A = 255) then
  begin
    Dest:=Source;
    Exit;
  end;
  Remaining:=(Dest.A * (255 - Source.A) + 127) DIV 255;
  A:=Source.A + Remaining;
  Dest.R:=(Source.R * Source.A + Dest.R * Remaining + A DIV 2) DIV A;
  Dest.G:=(Source.G * Source.A + Dest.G * Remaining + A DIV 2) DIV A;
  Dest.B:=(Source.B * Source.A + Dest.B * Remaining + A DIV 2) DIV A;
  Dest.A:=A;
end;

procedure TGuiVectorAnimation.PaintGlow(const ALight: TLight);
var
  L, R, T, B, X, Y: Integer;
  CX, CY, RX, RY, D, V: Double;
  C: TGuiColor;
begin
  if (ALight.FRadius <= 0) OR (ALight.FStrength = 0) OR (ALight.FColor.A = 0) then Exit;
  CX:=(ALight.FCenter.X - FViewBox.Left) * FSX;
  CY:=(ALight.FCenter.Y - FViewBox.Top) * FSY;
  RX:=ALight.FRadius * FSX;
  RY:=ALight.FRadius * FSY;
  L:=Floor(EnsureRange(CX - RX, 0.0, FWidth));
  R:=Ceil(EnsureRange(CX + RX, 0.0, FWidth));
  T:=Floor(EnsureRange(CY - RY, 0.0, FHeight));
  B:=Ceil(EnsureRange(CY + RY, 0.0, FHeight));
  for Y:=T to B - 1 do
  begin
    V:=1 - Sqr((Y + 0.5 - CY) / RY);
    for X:=L to R - 1 do
    begin
      D:=V - Sqr((X + 0.5 - CX) / RX);
      if D <= 0 then Continue;
      C:=ALight.FColor;
      C.A:=Round(C.A * ALight.FStrength * D * D * D);
      Over(FPixels[Y * FWidth + X], C);
    end;
  end;
end;

procedure TGuiVectorAnimation.PaintLayer(ALayer: TGuiVectorLayer; ATime: UInt64);
const
  Samples = 8;
var
  PX, PY: array[0..63] of Double;
  DX, DY, Opacity, U, Travel, Left, Right, Top, Bottom, Row, Hit, V, G, Shine, Distance: Double;
  I, J, K, X, Y, First, Last, L, R, A, B: Integer;
  C: TGuiColor;
  Light: TLight;
begin
  U:=1;
  if ATime < ALayer.FDelay then U:=0
  else if (ATime - ALayer.FDelay < ALayer.FDuration) then U:=(ATime - ALayer.FDelay) / ALayer.FDuration;
  Opacity:=ALayer.FStartOpacity + (1 - ALayer.FStartOpacity) * Smooth(U * 1.4);
  if Opacity <= 0 then Exit;
  Travel:=1 - Smooth(U);
  if (ALayer.FOvershoot > 0) AND (U < 1) then
    Travel:=1 - Smooth(U / 0.81) - ALayer.FOvershoot * Sin(Pi * Max(0.0, (U - 0.65) / 0.35));
  DX:=ALayer.FOffset.X * Travel - FViewBox.Left;
  DY:=ALayer.FOffset.Y * Travel - FViewBox.Top;
  for I:=0 to High(ALayer.FPoints) do
  begin
    PX[I]:=(ALayer.FPoints[I].X + DX) * FSX;
    PY[I]:=(ALayer.FPoints[I].Y + DY) * FSY;
  end;
  Left:=(ALayer.FBounds.Left + DX) * FSX;
  Top:=(ALayer.FBounds.Top + DY) * FSY;
  Right:=Left + ALayer.FBounds.Width * FSX;
  Bottom:=Top + ALayer.FBounds.Height * FSY;
  First:=Floor(EnsureRange(Top, 0.0, FHeight));
  Last:=Ceil(EnsureRange(Bottom, 0.0, FHeight)) - 1;
  if (Right <= Left) OR (Bottom <= Top) then Exit;

  { Integrate horizontal coverage exactly along each sub-scanline. Keep a
    single row of coverage regardless of the number of vertical samples. }
  for Y:=First to Last do
  begin
    L:=FWidth;
    R:=-1;
    for K:=0 to Samples - 1 do
    begin
      Row:=Y + (K + 0.5) / Samples;
      Left:=FWidth;
      Right:=0;
      J:=High(ALayer.FPoints);
      for I:=0 to High(ALayer.FPoints) do
      begin
        if (PY[I] > Row) <> (PY[J] > Row) then
        begin
          Hit:=PX[I] + (PX[J] - PX[I]) * ((Row - PY[I]) / (PY[J] - PY[I]));
          Left:=Min(Left, Hit);
          Right:=Max(Right, Hit);
        end;
        J:=I;
      end;
      Left:=Max(0.0, Left);
      Right:=Min(FWidth, Right);
      if Right <= Left then Continue;
      A:=Floor(Left);
      B:=Ceil(Right) - 1;
      L:=Min(L, A);
      R:=Max(R, B);
      if A = B then FCoverage[A]:=FCoverage[A] + (Right - Left)
      else
      begin
        FCoverage[A]:=FCoverage[A] + (A + 1 - Left);
        for X:=A + 1 to B - 1 do FCoverage[X]:=FCoverage[X] + 1;
        FCoverage[B]:=FCoverage[B] + (Right - B);
      end;
    end;
    V:=(Y + 0.5) / FSY;
    for X:=L to R do
    begin
      U:=(X + 0.5) / FSX;
      G:=((U - DX - ALayer.FBounds.Left) / ALayer.FBounds.Width + (V - DY - ALayer.FBounds.Top) / ALayer.FBounds.Height) * 0.5;
      C:=GuiMixColor(ALayer.FColor, ALayer.FEndColor, G);
      for I:=0 to FLightCount - 1 do
      begin
        Light:=FLights[I];
        Distance:=Abs((U + FViewBox.Left - Light.FCenter.X) * Light.FNX + (V + FViewBox.Top - Light.FCenter.Y) * Light.FNY);
        if Distance >= 1 then Continue;
        Shine:=Light.FStrength * Smooth(1 - Distance);
        C:=GuiMixColor(C, GuiColor(255, 255, 255, C.A), Shine);
      end;
      C.A:=Round(C.A * Opacity * EnsureRange(FCoverage[X] / Samples, 0.0, 1.0));
      FCoverage[X]:=0;
      Over(FPixels[Y * FWidth + X], C);
    end;
  end;
end;

procedure TGuiVectorAnimation.Render(ACanvas: TGuiCanvas; const ADest: TGuiRect; ATime: UInt64);
const
  MaxSide = 4096;
  MaxPixels = 4194304;
var
  Scale: TGuiSize;
  W, H, Limit: Double;
  Layer: TGuiVectorLayer;
  I, X, Y: Integer;
  C: TGuiColor;
begin
  Scale:=ACanvas.OutputScale;
  W:=ADest.Width;
  H:=ADest.Height;
  W:=W * Scale.Width;
  H:=H * Scale.Height;
  if (W <= 0) OR (H <= 0) OR IsNan(W) OR IsNan(H) OR IsInfinite(W) OR IsInfinite(H) then Exit;
  Limit:=Min(1.0, Min(MaxSide / Max(W, H), Sqrt(MaxPixels / (W * H))));
  FWidth:=Max(1, Round(W * Limit));
  FHeight:=Max(1, Round(H * Limit));
  FSX:=FWidth;
  FSY:=FHeight;
  FSX:=FSX / FViewBox.Width;
  FSY:=FSY / FViewBox.Height;
  SetLength(FPixels, FWidth * FHeight);
  SetLength(FCoverage, FWidth);
  FillChar(FPixels[0], Length(FPixels) * SizeOf(TGuiColor), 0);
  PrepareLights(ATime);
  for I:=0 to FLightCount - 1 do PaintGlow(FLights[I]);
  for Layer IN FLayers do PaintLayer(Layer, ATime);
  if Assigned(FImage) AND ((FImage.Canvas <> ACanvas) OR NOT FImage.UpdatePixels(FWidth, FHeight, FPixels)) then FreeAndNil(FImage);
  if NOT Assigned(FImage) then FImage:=ACanvas.UploadPixels(FWidth, FHeight, FPixels);
  if Assigned(FImage) then
  begin
    FImage.Draw(ADest);
    Exit;
  end;
  { Canvas implementations without texture uploads still see the same artwork. }
  W:=ADest.Width / FWidth;
  H:=ADest.Height / FHeight;
  for Y:=0 to FHeight - 1 do
    for X:=0 to FWidth - 1 do
    begin
      C:=FPixels[Y * FWidth + X];
      if C.A > 0 then ACanvas.FillRect(GuiRect(ADest.Left + X * W, ADest.Top + Y * H, W, H), C);
    end;
end;

procedure TGuiVectorAnimation.PaintAt(ACanvas: TGuiCanvas; const ABounds: TGuiRect; ATime: UInt64);
var
  Scale, W, H: Double;
begin
  if (Length(FLayers) = 0) OR (ABounds.Width <= 0) OR (ABounds.Height <= 0) OR
    NOT Finite(ABounds.Left) OR NOT Finite(ABounds.Top) OR NOT Finite(ABounds.Width) OR NOT Finite(ABounds.Height) then Exit;
  W:=ABounds.Width;
  H:=ABounds.Height;
  Scale:=Min(W / FViewBox.Width, H / FViewBox.Height);
  W:=FViewBox.Width * Scale;
  H:=FViewBox.Height * Scale;
  Render(ACanvas, GuiRect(ABounds.Left + (ABounds.Width - W) / 2, ABounds.Top + (ABounds.Height - H) / 2, W, H), ATime);
end;

procedure TGuiVectorAnimation.PaintSelf(ACanvas: TGuiCanvas);
begin
  if NOT FStarted then
  begin
    FStartTime:=AnimationTime;
    FStarted:=True;
  end;
  PaintAt(ACanvas, GuiInflateRect(AbsoluteBounds, Padding), Position);
end;

end.
