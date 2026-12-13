unit DataTestCanvas;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

type
  TDataTestCanvas = class(TGuiCanvas)
  private
    FFillCount: Integer;
    FBorderCount: Integer;
    FFirstClip: TGuiRect;
  public
    property FillCount: Integer read FFillCount write FFillCount;
    property BorderCount: Integer read FBorderCount write FBorderCount;
  private
    FClipDepth: Integer;
  public
    property ClipDepth: Integer read FClipDepth write FClipDepth;
    property FirstClip: TGuiRect read FFirstClip write FFirstClip;
    procedure FillRect(const ARect: TGuiRect;
      const AColor: TGuiColor);
      override;
    procedure DrawBorder(const ARect: TGuiRect; ABorderWidth: TGuiFloat;
      const AColor: TGuiColor);
      override;
    procedure DrawImage(ATexture: TGuiTexture;
      const ARect: TGuiRect);
      override;
    procedure DrawText(const AText: String; const ARect: TGuiRect;
      const AColor: TGuiColor; AHorizontalAlign: TGuiHorizontalTextAlign;
      AVerticalAlign: TGuiVerticalTextAlign);
      override;
    procedure PushClipRect(const ARect: TGuiRect);
    override;
    procedure PopClipRect;
    override;
  end;

implementation

procedure TDataTestCanvas.FillRect(const ARect: TGuiRect;
  const AColor: TGuiColor);
begin
  Inc(FFillCount);
end;

procedure TDataTestCanvas.DrawBorder(const ARect: TGuiRect;
  ABorderWidth: TGuiFloat; const AColor: TGuiColor);
begin
  Inc(FBorderCount);
end;

procedure TDataTestCanvas.DrawImage(ATexture: TGuiTexture;
  const ARect: TGuiRect);
begin
end;

procedure TDataTestCanvas.DrawText(const AText: String;
  const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign;
  AVerticalAlign: TGuiVerticalTextAlign);
begin
end;

procedure TDataTestCanvas.PushClipRect(const ARect: TGuiRect);
begin
  if ClipDepth = 0 then
    FirstClip:=ARect;
  Inc(FClipDepth);
end;

procedure TDataTestCanvas.PopClipRect;
begin
  Dec(FClipDepth);
end;

end.
