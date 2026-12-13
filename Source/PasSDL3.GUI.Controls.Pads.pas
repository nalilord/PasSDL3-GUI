unit PasSDL3.GUI.Controls.Pads;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiXYPad = class(TGuiControl)
  private
    FValue, FDefault, FOrigin: TGuiPoint;
    FGrid: Integer;
    FSnap, FDragging: Boolean;
    FOnChange: TGuiNotifyEvent;
    procedure SetGrid(AValue: Integer);
    procedure SetDefault(const P: TGuiPoint);
    procedure SetValue(const P: TGuiPoint);
    procedure Pick(const P: TGuiPoint; AFree: Boolean);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Reset;
    function PadRect: TGuiRect;
    function HandleCenter: TGuiPoint;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Value: TGuiPoint read FValue write SetValue;
    property DefaultValue: TGuiPoint read FDefault write SetDefault;
    property GridDivisions: Integer read FGrid write SetGrid;
    property SnapEnabled: Boolean read FSnap write FSnap;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

  TGuiPanControl = class(TGuiControl)
  private
    FValue, FDetent, FOrigin: TGuiFloat;
    FDragging: Boolean;
    FOnChange: TGuiNotifyEvent;
    procedure SetValue(AValue: TGuiFloat);
    procedure SetDetent(AValue: TGuiFloat);
    procedure Pick(X: TGuiFloat; AFree: Boolean);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function TrackRect: TGuiRect;
    procedure Reset;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property Value: TGuiFloat read FValue write SetValue;
    property CenterDetent: TGuiFloat read FDetent write SetDetent;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses SysUtils, Math;

function Clamp(V, L, H: TGuiFloat): TGuiFloat;
begin
  if IsNan(V) OR IsInfinite(V) then raise EArgumentException.Create('A finite value is required');
  Result:=EnsureRange(V, L, H);
end;

constructor TGuiXYPad.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 260, 240);
  FGrid:=8;
  FDefault:=GuiPoint(0.5, 0.5);
  FValue:=FDefault;
end;

procedure TGuiXYPad.SetGrid(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 100) then raise EArgumentException.Create('Grid divisions must be 1..100');
  FGrid:=AValue;
end;

procedure TGuiXYPad.SetDefault(const P: TGuiPoint);
begin
  FDefault:=GuiPoint(Clamp(P.X, 0, 1), Clamp(P.Y, 0, 1));
end;

procedure TGuiXYPad.SetValue(const P: TGuiPoint);
var V: TGuiPoint;
begin
  V:=GuiPoint(Clamp(P.X, 0, 1), Clamp(P.Y, 0, 1));
  if (V.X = FValue.X) AND (V.Y = FValue.Y) then Exit;
  FValue:=V;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiXYPad.Reset;
begin
  FDragging:=False;
  SetValue(FDefault);
end;

function TGuiXYPad.PadRect: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBox(12));
end;

function TGuiXYPad.HandleCenter: TGuiPoint;
var R: TGuiRect;
begin
  R:=PadRect;
  Result:=GuiPoint(R.Left + R.Width * FValue.X, R.Top + R.Height * (1 - FValue.Y));
end;

procedure TGuiXYPad.Pick(const P: TGuiPoint; AFree: Boolean);
var R: TGuiRect;
    V: TGuiPoint;
begin
  R:=PadRect;
  V:=GuiPoint((P.X - R.Left) / Max(1, R.Width), 1 - (P.Y - R.Top) / Max(1, R.Height));
  if FSnap AND NOT AFree then V:=GuiPoint(Round(V.X * FGrid) / FGrid, Round(V.Y * FGrid) / FGrid);
  SetValue(V);
end;

procedure TGuiXYPad.DetachedFromContext;
begin
  FDragging:=False;
  inherited;
end;

procedure TGuiXYPad.HandleEvent(var AEvent: TGuiEvent);
var Step: TGuiFloat;
    P: TGuiPoint;
begin
  if (AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) AND FDragging) then
  begin
    AEvent.Handled:=True;
    if FDragging then
    begin
      FDragging:=False;
      SetValue(FOrigin);
    end;
    Exit;
  end;
  if AEvent.Kind IN [gekMouseUp, gekBlur] then FDragging:=False;
  if NOT Enabled then Exit;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if AEvent.Clicks >= 2 then Reset
    else
    begin
      FOrigin:=FValue;
      FDragging:=True;
      Pick(AEvent.Position, gemAlt IN AEvent.Modifiers);
    end;
    Exit;
  end;
  if FDragging AND (AEvent.Kind = gekMouseMove) then
  begin
    AEvent.Handled:=True;
    Pick(AEvent.Position, gemAlt IN AEvent.Modifiers);
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    Step:=0.01;
    P:=FValue;
    if gemShift IN AEvent.Modifiers then Step:=0.001
    else if FSnap AND NOT (gemAlt IN AEvent.Modifiers) then
    begin
      Step:=1 / FGrid;
      P:=GuiPoint(Round(P.X * FGrid) / FGrid, Round(P.Y * FGrid) / FGrid);
    end;
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000050: P.X:=P.X - Step;
      $4000004F: P.X:=P.X + Step;
      $40000052: P.Y:=P.Y + Step;
      $40000051: P.Y:=P.Y - Step;
      $4000004A: P:=FDefault;
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then
    begin
      SetValue(P);
      Exit;
    end;
  end;
  inherited;
end;

procedure TGuiXYPad.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    I: Integer;
    P, Origin: TGuiPoint;
    C, Ink: TGuiColor;
begin
  R:=PadRect;
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  for I:=0 to FGrid do
  begin
    C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.11);
    if I * 2 = FGrid then C:=GuiMixColor(C, Style.TextColor, 0.17);
    ACanvas.FillRect(GuiRect(Round(R.Left + R.Width * I / FGrid), R.Top, 1, R.Height), C);
    ACanvas.FillRect(GuiRect(R.Left, Round(R.Top + R.Height * I / FGrid), R.Width, 1), C);
  end;
  Ink:=Style.CheckedBorderColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  P:=HandleCenter;
  Origin:=GuiPoint(Round(R.Left + R.Width / 2), Round(R.Top + R.Height / 2));
  C:=Ink;
  C.A:=Round(C.A * 0.08);
  ACanvas.FillRect(GuiRect(Min(P.X, Origin.X), Min(P.Y, Origin.Y), Abs(P.X - Origin.X), Abs(P.Y - Origin.Y)), C);
  ACanvas.FillRoundedRect(GuiRect(Origin.X - 2, Origin.Y - 2, 5, 5), 2.5, Style.DisabledTextColor);
  C:=GuiMixColor(Ink, Style.BackgroundColor, 0.36);
  ACanvas.FillRect(GuiRect(Round(P.X), R.Top, 1, R.Height), C);
  ACanvas.FillRect(GuiRect(R.Left, Round(P.Y), R.Width, 1), C);
  ACanvas.FillRoundedRect(GuiRect(P.X - 7, P.Y - 7, 14, 14), 7, Style.BackgroundColor);
  ACanvas.DrawRoundedBorder(GuiRect(P.X - 7, P.Y - 7, 14, 14), 7, 2, Ink);
  ACanvas.FillRoundedRect(GuiRect(P.X - 2, P.Y - 2, 4, 4), 2, Ink);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

constructor TGuiPanControl.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 240, 40);
  FDetent:=0.045;
end;

procedure TGuiPanControl.SetDetent(AValue: TGuiFloat);
begin
  FDetent:=Clamp(AValue, 0, 0.5);
end;

procedure TGuiPanControl.SetValue(AValue: TGuiFloat);
begin
  AValue:=Clamp(AValue, -1, 1);
  if AValue = FValue then Exit;
  FValue:=AValue;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiPanControl.TrackRect: TGuiRect;
begin
  Result:=GuiInflateRect(AbsoluteBounds, GuiBoxLTRB(26, 0, 26, 0));
end;

procedure TGuiPanControl.Reset;
begin
  FDragging:=False;
  SetValue(0);
end;

procedure TGuiPanControl.Pick(X: TGuiFloat; AFree: Boolean);
var V: TGuiFloat;
begin
  V:=2 * (X - TrackRect.Left) / Max(1, TrackRect.Width) - 1;
  if NOT AFree AND (Abs(V) <= FDetent) then V:=0;
  SetValue(V);
end;

procedure TGuiPanControl.DetachedFromContext;
begin
  FDragging:=False;
  inherited;
end;

procedure TGuiPanControl.HandleEvent(var AEvent: TGuiEvent);
var Step: TGuiFloat;
begin
  if FDragging AND ((AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27))) then
  begin
    AEvent.Handled:=True;
    FDragging:=False;
    SetValue(FOrigin);
    Exit;
  end;
  if AEvent.Kind IN [gekMouseUp, gekBlur] then FDragging:=False;
  if NOT Enabled then Exit;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if AEvent.Clicks >= 2 then Reset
    else
    begin
      FOrigin:=FValue;
      FDragging:=True;
      Pick(AEvent.Position.X, gemAlt IN AEvent.Modifiers);
    end;
    Exit;
  end;
  if FDragging AND (AEvent.Kind = gekMouseMove) then
  begin
    AEvent.Handled:=True;
    Pick(AEvent.Position.X, gemAlt IN AEvent.Modifiers);
    Exit;
  end;
  Step:=0.05;
  if gemShift IN AEvent.Modifiers then Step:=0.005;
  if AEvent.Kind = gekMouseWheel then
  begin
    AEvent.Handled:=True;
    SetValue(FValue + Step * Sign(AEvent.Delta.Y));
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000050: SetValue(FValue - Step);
      $4000004F: SetValue(FValue + Step);
      $4000004A, 48: Reset;
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

procedure TGuiPanControl.PaintSelf(ACanvas: TGuiCanvas);
var R, B: TGuiRect;
    X, Y, Mid: TGuiFloat;
    I: Integer;
    Ink, C: TGuiColor;
begin
  R:=TrackRect;
  B:=AbsoluteBounds;
  if R.Width < 1 then Exit;
  Y:=Round(B.Top + B.Height / 2);
  Mid:=Round(R.Left + R.Width / 2);
  X:=Round(Mid + FValue * R.Width / 2);
  C:=Style.DisabledTextColor;
  Ink:=Style.CheckedBorderColor;
  if NOT Enabled then Ink:=C;
  DrawControlText(ACanvas, 'L', GuiRect(B.Left, B.Top, 16, B.Height), C, ghtaCenter);
  DrawControlText(ACanvas, 'R', GuiRect(R.Left + R.Width + 10, B.Top, 16, B.Height), C, ghtaCenter);
  if (R.Width >= 120) AND (B.Height >= 20) then
    for I:=0 to 10 do
      if I <> 5 then
        ACanvas.FillRect(GuiRect(Round(R.Left + R.Width * I / 10), Y + 5, 1, 3), GuiMixColor(Style.BackgroundColor, C, 0.6));
  ACanvas.FillRoundedRect(GuiRect(R.Left, Y - 2, R.Width, 4), 2, Style.BorderColor);
  ACanvas.FillRect(GuiRect(Mid, Y - 9, 1, 18), C);
  ACanvas.FillRect(GuiRect(Min(X, Mid), Y - 1, Abs(X - Mid), 2), Ink);
  ACanvas.FillRoundedRect(GuiRect(X - 7, Y - 7, 14, 14), 7, Style.BorderColor);
  ACanvas.FillRoundedRect(GuiRect(X - 6, Y - 6, 12, 12), 6, Ink);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, B, Style);
end;

end.
