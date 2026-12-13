unit TestLab.Textures;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI;

type
  TTextureDemo = class(TGuiPanel)
  private
    FViewer: TGuiTextureViewer;
    procedure Choose(Sender: TGuiControl);
  public
    constructor CreateViewer(ACanvas: TGuiCanvas; ATexture: TGuiTexture);
    function Exercise: Boolean;
  end;

implementation

constructor TTextureDemo.CreateViewer(ACanvas: TGuiCanvas; ATexture: TGuiTexture);
const
  LABELS: array[0..6] of String = ('RGBA', 'Red', 'Green', 'Blue', 'Alpha', 'Fit', '1 : 1');
var
  I: Integer;
  B: TGuiButton;
  L: TGuiLabel;
begin
  inherited Create;
  Bounds:=GuiRect(18, 780, 962, 478);
  FViewer:=TGuiTextureViewer.Create;
  Add(FViewer);
  FViewer.Bounds:=GuiRect(14, 54, 934, 408);
  if NOT FViewer.LoadTexture(ACanvas, ATexture) then raise Exception.Create('Cannot load the texture snapshot');
  for I:=0 to High(LABELS) do
  begin
    B:=TGuiButton.Create;
    Add(B);
    B.Bounds:=GuiRect(14 + I * 74, 12, 68, 30);
    B.Caption:=LABELS[I];
    B.Tag:=I;
    B.OnClick:=Choose;
  end;
  L:=TGuiLabel.Create;
  Add(L);
  L.Bounds:=GuiRect(560, 12, 386, 30);
  L.Caption:='Wheel to zoom, drag to pan, double-click to fit';
end;

procedure TTextureDemo.Choose(Sender: TGuiControl);
begin
  case Sender.Tag of
    5: FViewer.Fit;
    6: FViewer.Zoom:=1;
    else FViewer.Channel:=TGuiTextureChannel(Sender.Tag);
  end;
end;

function TTextureDemo.Exercise: Boolean;
var R: TGuiRect;
    P: TGuiPoint;
    X, Y: Integer;
begin
  FViewer.Fit;
  R:=FViewer.ImageRect;
  P:=GuiPoint(R.Left + R.Width * 0.375, R.Top + R.Height * 0.375);
  FViewer.ZoomAt(P, FViewer.Zoom * 2);
  FViewer.Channel:=gtcAlpha;
  Result:=FViewer.PixelAt(P, X, Y) AND (X = FViewer.PixelX) AND (Y = FViewer.PixelY);
  FViewer.Channel:=gtcRGBA;
end;

end.
