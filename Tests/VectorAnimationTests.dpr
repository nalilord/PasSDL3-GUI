program VectorAnimationTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, DataTestCanvas;

type
  TClock = class(TGuiVectorAnimation)
    FTicks: UInt64;
    function AnimationTime: UInt64; override;
  end;

  TUpload = class(TGuiPixelImage)
    procedure ReleaseTexture; override;
    procedure Draw(const ADest: TGuiRect); override;
    function UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean; override;
  end;

  TCanvas = class(TDataTestCanvas)
    FDest: TGuiRect;
    FWidth, FHeight, FUploads, FUpdates, FReleases: Integer;
    FScale: TGuiSize;
    FData: TGuiPixels;
    function OutputScale: TGuiSize; override;
    function UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage; override;
    function Pixel(X, Y: Integer): TGuiColor;
  end;

function TClock.AnimationTime: UInt64;
begin
  Result:=FTicks;
end;

procedure TUpload.ReleaseTexture;
begin
  Inc(TCanvas(Canvas).FReleases);
end;

function TUpload.UpdatePixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): Boolean;
var C: TCanvas;
begin
  C:=TCanvas(Canvas);
  Result:=(AWidth = C.FWidth) AND (AHeight = C.FHeight);
  if NOT Result then Exit;
  C.FData:=Copy(APixels);
  Inc(C.FUpdates);
end;

procedure TUpload.Draw(const ADest: TGuiRect);
begin
  TCanvas(Canvas).FDest:=ADest;
end;

function TCanvas.OutputScale: TGuiSize;
begin
  Result:=FScale;
end;

function TCanvas.UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage;
begin
  FWidth:=AWidth;
  FHeight:=AHeight;
  FData:=Copy(APixels);
  Inc(FUploads);
  Result:=TUpload.Create(Self);
end;

function TCanvas.Pixel(X, Y: Integer): TGuiColor;
begin
  Result:=FData[Y * FWidth + X];
end;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  Mark: TClock;
  Layer: TGuiVectorLayer;
  C: TCanvas;
  Fallback: TDataTestCanvas;
  Base, Lit: TGuiPixels;
  Failed: Boolean;
  R: TGuiRect;
begin
  Mark:=TClock.Create;
  C:=TCanvas.Create;
  Fallback:=TDataTestCanvas.Create;
  try
    R:=GuiRect(10, 20, 40, 20);
    Mark.Bounds:=R;
    Mark.ViewBox:=GuiRect(-5, -5, 10, 10);
    Check((Mark.HitTest(GuiPoint(26, 22)) = nil) AND NOT Mark.CanFocus, 'Animation is passive');
    C.FScale:=GuiSize(1, 1);
    Mark.PaintAt(C, R, 0);
    Check(C.FUploads = 0, 'Empty artwork does not allocate a texture');
    Failed:=False;
    try
      Mark.ViewBox:=GuiRect(0, 0, 0, 1);
    except
      on EArgumentException do Failed:=True;
    end;
    Check(Failed, 'Reject an empty view box');
    Failed:=False;
    try
      Mark.AddPolygon([GuiPoint(0, 0), GuiPoint(4, 0), GuiPoint(1, 1), GuiPoint(0, 4)], GuiColor(0, 0, 0));
    except
      on EArgumentException do Failed:=True;
    end;
    Check(Failed, 'Reject concave layers');
    Layer:=Mark.AddPolygon([GuiPoint(-5, -5), GuiPoint(5, -5), GuiPoint(-5, 5)], GuiColor(30, 40, 80));
    Layer.EndColor:=GuiColor(140, 180, 240);
    Layer.EnterFrom(GuiPoint(-2, 0), 10, 100);
    Mark.FTicks:=900;
    Mark.Paint(C);
    Check((C.FDest.Left = 20) AND (C.FDest.Top = 20) AND (C.FWidth = 20) AND (C.FHeight = 20), 'Fit and center a square inside a wide control');
    Check((Mark.Position = 0) AND (C.Pixel(1, 1).A = 0), 'First paint starts the clock with a transparent entrance');
    Mark.FTicks:=950;
    Mark.Paint(C);
    Check((C.Pixel(1, 1).A > 0) AND (C.Pixel(1, 1).A < 255), 'Intermediate opacity');
    Mark.Playing:=False;
    Mark.FTicks:=2200;
    Check(Mark.Position = 50, 'Pause freezes local time');
    Mark.Playing:=True;
    Mark.FTicks:=2260;
    Mark.Paint(C);
    Check((Mark.Position = 110) AND (C.FUploads = 1) AND (C.FUpdates = 2), 'Resume without a jump and reuse the upload');
    Check((C.Pixel(9, 10).A IN [127, 128]) AND (C.Pixel(8, 10).A = 255) AND (C.Pixel(10, 10).A = 0), 'Half-covered diagonal pixels retain alpha');
    Check(C.Pixel(0, 0).R < C.Pixel(8, 8).R, 'Gradient follows layer coordinates');
    Base:=Copy(C.FData);
    Mark.LoopStart:=200;
    Mark.LoopDuration:=600;
    Mark.AddLightPass(0, 300, GuiPoint(-5, 0), GuiPoint(5, 0), GuiPoint(1, 0), 3, 5, 0.8, GuiColor(20, 210, 180, 64), True);
    Mark.PaintAt(C, R, 150);
    Check(CompareMem(@Base[0], @C.FData[0], Length(Base) * SizeOf(TGuiColor)), 'Loop waits for the intro');
    Mark.PaintAt(C, R, 350);
    Lit:=Copy(C.FData);
    Check((C.Pixel(9, 3).R > Base[69].R) AND (C.Pixel(11, 11).A > 0), 'Light crosses the shape and glows behind it');
    Mark.PaintAt(C, R, 950);
    Check(CompareMem(@Lit[0], @C.FData[0], Length(Lit) * SizeOf(TGuiColor)) AND (Mark.Position = 110),
      'Loop repeats independently of entrance and PaintAt preserves playback');
    Mark.PaintAt(C, R, 800);
    Check(CompareMem(@Base[0], @C.FData[0], Length(Base) * SizeOf(TGuiColor)), 'No light discontinuity at the loop boundary');
    Mark.Position:=300;
    Mark.FTicks:=2275;
    Check(Mark.Position = 315, 'Seeking updates the playback origin');
    C.FScale:=GuiSize(1.5, 2);
    Mark.PaintAt(C, R, 150);
    Check((C.FWidth = 30) AND (C.FHeight = 40) AND (C.FReleases = 1), 'Renderer scale changes rebuild the texture at physical resolution');
    Mark.Restart;
    Mark.FTicks:=5000;
    Mark.Paint(C);
    Check((Mark.Position = 0) AND (C.Pixel(1, 1).A = 0), 'Replay starts at the next paint');
    FreeAndNil(C);
    Mark.PaintAt(Fallback, R, 150);
    Check(Fallback.FillCount = 210, 'Canvas disposal and direct drawing fallback');
    Mark.ClearLayers;
    Mark.PaintAt(Fallback, R, 150);
    Check(Fallback.FillCount = 210, 'Clearing releases all artwork');
  finally
    Fallback.Free;
    C.Free;
    Mark.Free;
  end;
end;

begin
  Run;
end.
