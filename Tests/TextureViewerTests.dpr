program TextureViewerTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Theme, DataTestCanvas;

type
  TImage = class(TGuiPixelImage)
  protected
    procedure ReleaseTexture; override;
  public
    procedure Draw(const ADest: TGuiRect); override;
  end;

  TUploadCanvas = class(TDataTestCanvas)
    FColor: TGuiColor;
    FCount: Integer;
    function UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage; override;
  end;

var Releases: Integer;

procedure TImage.ReleaseTexture;
begin
  Inc(Releases);
end;

procedure TImage.Draw(const ADest: TGuiRect);
begin
end;

function TUploadCanvas.UploadPixels(AWidth, AHeight: Integer; const APixels: TGuiPixels): TGuiPixelImage;
begin
  FColor:=APixels[0];
  Inc(FCount);
  Result:=TImage.Create(Self);
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  V: TGuiTextureViewer;
  C: TUploadCanvas;
  Data: array[0..1] of TGuiColor;
  X, Y, I: Integer;
  E: TGuiEvent;
  Failed: Boolean;
  procedure Send(AKind: TGuiEventKind; AX: Integer; AKey: Integer = 0);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=AKind;
    E.KeyCode:=AKey;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(AX, 50);
    E.Delta:=GuiPoint(0, 1);
    V.HandleEvent(E);
  end;
begin
  C:=TUploadCanvas.Create;
  V:=TGuiTextureViewer.Create;
  try
    V.Bounds:=GuiRect(0, 0, 202, 130);
    V.Paint(C);
    Check(NOT V.LoadTexture(C, nil) AND (C.FCount = 0), 'Empty viewer');
    Data[0]:=GuiColor(32, 99, 120, 71);
    Data[1]:=GuiColor(44, 66, 88, 255);
    V.SetPixels(2, 1, Data);
    Data[0].R:=0;
    Check((V.Pixels[0, 0].R = 32) AND (V.Zoom = 100), 'Pixel copy and fit');
    Check(V.PixelAt(GuiPoint(101, 50), X, Y) AND (X = 1) AND (Y = 0), 'Half open pixel boundary');
    Check(NOT V.PixelAt(GuiPoint(100, 108), X, Y), 'Footer excludes sample');
    V.Paint(C);
    Send(gekMouseWheel, 50);
    Check((V.PixelX = 0) AND (V.Zoom = 125), 'Pointer anchored zoom');
    Send(gekMouseDown, 50);
    Send(gekMouseMove, 130);
    Send(gekMouseUp, 130);
    Check((V.PixelX = 0) AND (V.ImageRect.Left > 60), 'Drag pans');
    Send(gekMouseLeave, 130);
    Check(V.PixelX = -1, 'Leave clears pixel');
    V.Paint(C);
    Check((C.FCount = 1) AND (Releases = 0), 'Pan and zoom reuse upload');
    Send(gekKeyDown, 0, Ord('a'));
    V.Paint(C);
    Check((C.FColor.R = 71) AND (C.FColor.G = 71) AND (C.FColor.A = 255), 'Alpha channel as opaque greyscale');
    Send(gekKeyDown, 0, Ord('b'));
    V.Paint(C);
    Check((C.FColor.R = 120) AND (C.FCount = 3) AND (Releases = 2), 'Blue channel rebuild');
    Send(gekKeyDown, 0, Ord('0'));
    Check(V.AutoFit AND (V.Zoom = 100), 'Keyboard fit');
    V.Enabled:=False;
    Send(gekKeyDown, 0, Ord('a'));
    Check((V.Channel = gtcBlue) AND NOT E.Handled, 'Disabled');
    Failed:=False;
    try
      V.SetPixels(2, 2, Data);
    except
      on ERangeError do Failed:=True;
    end;
    Check(Failed AND (V.Pixels[0, 0].R = 32), 'Malformed image preserves snapshot');
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(V, GuiDarkTheme);
        1: GuiApplyTheme(V, GuiReactorTheme);
        2: GuiApplyTheme(V, GuiStudioTheme);
      end;
      V.Arrange(GuiRect(0, 0, I * 160, I * 100));
      V.Paint(C);
      Check(C.ClipDepth = 0, 'Balanced clips ' + IntToStr(I));
    end;
    FreeAndNil(C);
    Check(Releases = 3, 'Canvas disposal releases upload');
    V.ClearImage;
    Check((V.ImageWidth = 0) AND (Releases = 3), 'No double release');
  finally
    V.Free;
    C.Free;
  end;
end;

begin
  Run;
end.
