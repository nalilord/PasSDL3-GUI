unit PasSDL3.GUI.Controls.Textures;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiTextureChannel = (gtcRGBA, gtcRed, gtcGreen, gtcBlue, gtcAlpha);

  TGuiTextureViewer = class(TGuiControl)
  private
    FPixels: TGuiPixels;
    FImage: TGuiPixelImage;
    FWidth, FHeight, FPixelX, FPixelY: Integer;
    FOffset, FOrigin, FStart: TGuiPoint;
    FChannel: TGuiTextureChannel;
    FFit, FDragging, FGrid: Boolean;
    FZoom: TGuiFloat;
    function Viewport: TGuiRect;
    function GetZoom: TGuiFloat;
    procedure SetZoom(AValue: TGuiFloat);
    procedure SetChannel(AValue: TGuiTextureChannel);
    procedure Inspect(const APoint: TGuiPoint);
    procedure Prepare(ACanvas: TGuiCanvas);
    function GetPixel(X, Y: Integer): TGuiColor;
    procedure UpdateImage(AWidth, AHeight: Integer; const APixels: TGuiPixels);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function LoadTexture(ACanvas: TGuiCanvas; ATexture: TGuiTexture): Boolean;
    procedure SetPixels(AWidth, AHeight: Integer; const APixels: array of TGuiColor);
    procedure ClearImage;
    procedure Fit;
    procedure ZoomAt(const APoint: TGuiPoint; AZoom: TGuiFloat);
    procedure PanBy(X, Y: TGuiFloat);
    function ImageRect: TGuiRect;
    function PixelAt(const APoint: TGuiPoint; out X, Y: Integer): Boolean;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property ImageWidth: Integer read FWidth;
    property ImageHeight: Integer read FHeight;
    property PixelX: Integer read FPixelX;
    property PixelY: Integer read FPixelY;
    property Pixels[X, Y: Integer]: TGuiColor read GetPixel;
    property Zoom: TGuiFloat read GetZoom write SetZoom;
    property AutoFit: Boolean read FFit;
    property Channel: TGuiTextureChannel read FChannel write SetChannel;
    property ShowGrid: Boolean read FGrid write FGrid;
  end;

implementation

constructor TGuiTextureViewer.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 420, 260);
  CanFocus:=True;
  TabStop:=True;
  FGrid:=True;
  Fit;
end;

destructor TGuiTextureViewer.Destroy;
begin
  FImage.Free;
  inherited;
end;

procedure TGuiTextureViewer.UpdateImage(AWidth, AHeight: Integer; const APixels: TGuiPixels);
begin
  FreeAndNil(FImage);
  FPixels:=APixels;
  FWidth:=AWidth;
  FHeight:=AHeight;
  Fit;
end;

procedure TGuiTextureViewer.ClearImage;
begin
  UpdateImage(0, 0, nil);
end;

function TGuiTextureViewer.LoadTexture(ACanvas: TGuiCanvas; ATexture: TGuiTexture): Boolean;
var W, H: Integer;
    Data: TGuiPixels;
begin
  Result:=Assigned(ACanvas) AND ACanvas.ReadTexture(ATexture, W, H, Data) AND (W > 0) AND (H > 0) AND (Length(Data) = Int64(W) * H);
  if Result then UpdateImage(W, H, Data);
end;

procedure TGuiTextureViewer.SetPixels(AWidth, AHeight: Integer; const APixels: array of TGuiColor);
var Data: TGuiPixels;
begin
  if (AWidth < 1) OR (AHeight < 1) OR (Int64(AWidth) * AHeight <> Length(APixels)) then
    raise ERangeError.Create('Expected width times height RGBA pixels');
  SetLength(Data, Length(APixels));
  Move(APixels[0], Data[0], Length(Data) * SizeOf(TGuiColor));
  UpdateImage(AWidth, AHeight, Data);
end;

procedure TGuiTextureViewer.SetChannel(AValue: TGuiTextureChannel);
begin
  if FChannel = AValue then Exit;
  FChannel:=AValue;
  FreeAndNil(FImage);
end;

procedure TGuiTextureViewer.Prepare(ACanvas: TGuiCanvas);
var I: Integer;
    V: Byte;
    Data: TGuiPixels;
begin
  if Assigned(FImage) AND (FImage.Canvas <> ACanvas) then FreeAndNil(FImage);
  if Assigned(FImage) OR (FWidth = 0) then Exit;
  if FChannel = gtcRGBA then Data:=FPixels
  else
  begin
    SetLength(Data, Length(FPixels));
    for I:=0 to High(FPixels) do
    begin
      case FChannel of
        gtcRed: V:=FPixels[I].R;
        gtcGreen: V:=FPixels[I].G;
        gtcBlue: V:=FPixels[I].B;
        else V:=FPixels[I].A;
      end;
      Data[I]:=GuiColor(V, V, V);
    end;
  end;
  FImage:=ACanvas.UploadPixels(FWidth, FHeight, Data);
end;

function TGuiTextureViewer.Viewport: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBox(1));
  if Result.Height >= 60 then Result.Height:=Result.Height - 28;
end;

function TGuiTextureViewer.GetZoom: TGuiFloat;
var R: TGuiRect;
begin
  R:=Viewport;
  if FFit AND (FWidth > 0) AND (R.Width > 0) AND (R.Height > 0) then Result:=Min(R.Width / FWidth, R.Height / FHeight)
  else Result:=FZoom;
end;

procedure TGuiTextureViewer.Fit;
begin
  FZoom:=1;
  FOffset:=GuiPoint(0, 0);
  FFit:=True;
  FDragging:=False;
  FPixelX:=-1;
  FPixelY:=-1;
end;

function TGuiTextureViewer.ImageRect: TGuiRect;
var R: TGuiRect;
    W, H: TGuiFloat;
begin
  R:=Viewport;
  W:=FWidth * Zoom;
  H:=FHeight * Zoom;
  Result:=GuiRect(R.Left + (R.Width - W) / 2 + FOffset.X, R.Top + (R.Height - H) / 2 + FOffset.Y, W, H);
end;

procedure TGuiTextureViewer.ZoomAt(const APoint: TGuiPoint; AZoom: TGuiFloat);
var R: TGuiRect;
    X, Y, Ratio: TGuiFloat;
begin
  if (FWidth = 0) OR IsNan(AZoom) OR IsInfinite(AZoom) then Exit;
  R:=Viewport;
  X:=APoint.X - R.Left - R.Width / 2;
  Y:=APoint.Y - R.Top - R.Height / 2;
  AZoom:=EnsureRange(AZoom, 0.001, 256);
  Ratio:=AZoom / Zoom;
  FOffset:=GuiPoint(X + (FOffset.X - X) * Ratio, Y + (FOffset.Y - Y) * Ratio);
  FZoom:=AZoom;
  FFit:=False;
  FDragging:=False;
  Inspect(APoint);
end;

procedure TGuiTextureViewer.SetZoom(AValue: TGuiFloat);
var R: TGuiRect;
begin
  R:=Viewport;
  ZoomAt(GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2), AValue);
end;

procedure TGuiTextureViewer.PanBy(X, Y: TGuiFloat);
begin
  FOffset.X:=FOffset.X + X;
  FOffset.Y:=FOffset.Y + Y;
  FZoom:=Zoom;
  FFit:=False;
  FPixelX:=-1;
  FPixelY:=-1;
end;

function TGuiTextureViewer.GetPixel(X, Y: Integer): TGuiColor;
begin
  if (X < 0) OR (Y < 0) OR (X >= FWidth) OR (Y >= FHeight) then raise ERangeError.Create('Invalid pixel coordinates');
  Result:=FPixels[Y * FWidth + X];
end;

function TGuiTextureViewer.PixelAt(const APoint: TGuiPoint; out X, Y: Integer): Boolean;
var R: TGuiRect;
begin
  R:=ImageRect;
  Result:=(FWidth > 0) AND GuiRectContains(Viewport, APoint) AND GuiRectContains(R, APoint);
  if Result then
  begin
    X:=EnsureRange(Floor((APoint.X - R.Left) / Zoom), 0, FWidth - 1);
    Y:=EnsureRange(Floor((APoint.Y - R.Top) / Zoom), 0, FHeight - 1);
  end
  else
  begin
    X:=-1;
    Y:=-1;
  end;
end;

procedure TGuiTextureViewer.Inspect(const APoint: TGuiPoint);
begin
  PixelAt(APoint, FPixelX, FPixelY);
end;

procedure TGuiTextureViewer.HandleEvent(var AEvent: TGuiEvent);
begin
  inherited;
  if AEvent.Kind IN [gekCancel, gekMouseLeave] then
  begin
    FPixelX:=-1;
    FPixelY:=-1;
    if AEvent.Kind = gekCancel then FDragging:=False;
  end;
  if NOT Enabled OR (FWidth = 0) OR AEvent.Handled then Exit;
  case AEvent.Kind of
    gekMouseDown:
    begin
      if (AEvent.Button <> gmbLeft) OR NOT GuiRectContains(Viewport, AEvent.Position) then Exit;
      if AEvent.Clicks >= 2 then Fit
      else
      begin
        FDragging:=True;
        FStart:=FOffset;
        FOrigin:=AEvent.Position;
        Inspect(AEvent.Position);
      end;
    end;
    gekMouseMove:
    begin
      if FDragging then
      begin
        FOffset:=FStart;
        PanBy(AEvent.Position.X - FOrigin.X, AEvent.Position.Y - FOrigin.Y);
      end;
      Inspect(AEvent.Position);
      if NOT FDragging then Exit;
    end;
    gekMouseUp:
    begin
      if NOT FDragging then Exit;
      FDragging:=False;
    end;
    gekMouseWheel:
    begin
      if NOT GuiRectContains(Viewport, AEvent.Position) OR (AEvent.Delta.Y = 0) then Exit;
      if AEvent.Delta.Y > 0 then ZoomAt(AEvent.Position, Zoom * 1.25)
      else ZoomAt(AEvent.Position, Zoom / 1.25);
    end;
    gekKeyDown:
      case AEvent.KeyCode of
        Ord('0'): Fit;
        Ord('1'): Zoom:=1;
        Ord('+'), Ord('='): Zoom:=Zoom * 1.25;
        Ord('-'): Zoom:=Zoom / 1.25;
        Ord('r'): Channel:=gtcRed;
        Ord('g'): Channel:=gtcGreen;
        Ord('b'): Channel:=gtcBlue;
        Ord('a'): Channel:=gtcAlpha;
        Ord('c'): Channel:=gtcRGBA;
        $40000050: PanBy(-16, 0);
        $4000004F: PanBy(16, 0);
        $40000052: PanBy(0, -16);
        $40000051: PanBy(0, 16);
        else Exit;
      end;
    else Exit;
  end;
  AEvent.Handled:=True;
end;

procedure TGuiTextureViewer.PaintSelf(ACanvas: TGuiCanvas);
const CHANNEL_NAMES: array[TGuiTextureChannel] of String = ('RGBA', 'Red', 'Green', 'Blue', 'Alpha');
var
  R, V, B: TGuiRect;
  C, Ink: TGuiColor;
  X, Y, I, J: Integer;
  Z: TGuiFloat;
  S: String;
begin
  B:=AbsoluteBounds;
  V:=Viewport;
  if (V.Width < 1) OR (V.Height < 1) then Exit;
  R:=ImageRect;
  Z:=Zoom;
  ACanvas.FillRect(B, Style.BackgroundColor);
  ACanvas.PushClipRect(V);
  try
    ACanvas.FillRect(V, GuiColor(15, 17, 20));
    if FWidth > 0 then
    begin
      Prepare(ACanvas);
      if FChannel = gtcRGBA then
      begin
        ACanvas.PushClipRect(R);
        try
          ACanvas.FillRect(V, GuiColor(51, 54, 60));
          for Y:=0 to Ceil(V.Height / 12) - 1 do
            for X:=0 to Ceil(V.Width / 24) - 1 do
              ACanvas.FillRect(GuiRect(V.Left + X * 24 + (Y MOD 2) * 12, V.Top + Y * 12, 12, 12), GuiColor(71, 74, 80));
        finally
          ACanvas.PopClipRect;
        end;
      end;
      if Assigned(FImage) then FImage.Draw(R)
      else DrawControlText(ACanvas, 'Pixel upload unavailable', V, Style.TextColor, ghtaCenter);
      if FGrid AND (Z >= 10) then
      begin
        ACanvas.PushClipRect(R);
        try
          C:=GuiColor(0, 0, 0, 85);
          I:=Max(0, Ceil((V.Left - R.Left) / Z));
          J:=Min(FWidth, Floor((V.Left + V.Width - R.Left) / Z));
          for X:=I to J do ACanvas.FillRect(GuiRect(Round(R.Left + X * Z), V.Top, 1, V.Height), C);
          I:=Max(0, Ceil((V.Top - R.Top) / Z));
          J:=Min(FHeight, Floor((V.Top + V.Height - R.Top) / Z));
          for Y:=I to J do ACanvas.FillRect(GuiRect(V.Left, Round(R.Top + Y * Z), V.Width, 1), C);
        finally
          ACanvas.PopClipRect;
        end;
      end;
      if Enabled AND (FPixelX >= 0) AND (Z >= 5) then
      begin
        R:=GuiRect(R.Left + FPixelX * Z, R.Top + FPixelY * Z, Z, Z);
        ACanvas.DrawBorder(R, 2, GuiColor(0, 0, 0));
        ACanvas.DrawBorder(R, 1, GuiColor(255, 255, 255));
      end;
    end
    else DrawControlText(ACanvas, 'No texture', V, Style.DisabledTextColor, ghtaCenter);
    if NOT Enabled then ACanvas.FillRect(V, GuiColor(0, 0, 0, 105));
  finally
    ACanvas.PopClipRect;
  end;
  if (B.Height >= 62) AND (B.Width >= 24) then
  begin
    S:=Format('%s    %d x %d    %.1f%%', [CHANNEL_NAMES[FChannel], FWidth, FHeight, Z * 100.0]);
    if Enabled AND (FPixelX >= 0) then
    begin
      C:=Pixels[FPixelX, FPixelY];
      S:=S + Format('       (%d, %d)     R %d    G %d    B %d    A %d', [FPixelX, FPixelY, C.R, C.G, C.B, C.A]);
    end;
    Ink:=Style.TextColor;
    if NOT Enabled then Ink:=Style.DisabledTextColor;
    ACanvas.PushClipRect(B);
    try
      DrawControlText(ACanvas, S, GuiRect(B.Left + 10, V.Top + V.Height, B.Width - 20, 28), Ink);
    finally
      ACanvas.PopClipRect;
    end;
  end;
  DrawControlBorder(ACanvas, B, Style.BorderColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, B, Style);
end;

end.
