unit PasSDL3.GUI.Controls.Feedback;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.RichText;

type
  TGuiRichToolTip = class(TGuiRichText)
  private
    FShortcut, FTitleFont: String;
    FLastBounds: TGuiRect;
    FPreferredWidth: TGuiFloat;
  protected
    function GetVisible: Boolean; override;
  public
    constructor Create; override;
    procedure AttachTo(AControl: TGuiControl);
    procedure ShowAt(ACanvas: TGuiCanvas; const APoint: TGuiPoint; const AViewport: TGuiRect; AMaxWidth: TGuiFloat);
    property PreferredWidth: TGuiFloat read FPreferredWidth write FPreferredWidth;
    property Shortcut: String read FShortcut write FShortcut;
    property TitleFont: String read FTitleFont write FTitleFont;
    property LastBounds: TGuiRect read FLastBounds;
  end;

  TGuiIndicatorState = (gisOffline, gisReady, gisBusy, gisWarning, gisError);

  TGuiStatusIndicator = class(TGuiControl)
  private
    FCompact: Boolean;
    FState: TGuiIndicatorState;
    FAccent: TGuiColor;
    FOnChange: TGuiNotifyEvent;
    function GetStateText: String;
    procedure SetState(AValue: TGuiIndicatorState);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    property Compact: Boolean read FCompact write FCompact;
    property State: TGuiIndicatorState read FState write SetState;
    property StateText: String read GetStateText;
    property Accent: TGuiColor read FAccent write FAccent;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

constructor TGuiRichToolTip.Create;
begin
  inherited;
  CanFocus:=False;
  TabStop:=False;
  Bounds:=GuiRect(0, 0, 0, 0);
  Padding:=GuiBox(0);
  StyleClass:='Card';
  FPreferredWidth:=300;
end;

function TGuiRichToolTip.GetVisible: Boolean;
begin
  { A hint is painted by the context, outside the owner's layout and input tree. }
  Result:=False;
end;

procedure TGuiRichToolTip.AttachTo(AControl: TGuiControl);
begin
  if Assigned(AControl) then AControl.Add(Self)
  else if Assigned(Parent) then Parent.Remove(Self);
end;

procedure TGuiRichToolTip.ShowAt(ACanvas: TGuiCanvas; const APoint: TGuiPoint; const AViewport: TGuiRect; AMaxWidth: TGuiFloat);
var
  R, Body, KeyRect: TGuiRect;
  W, H, Header, KeyWidth: TGuiFloat;
  Saved, BodyFont: String;
  C: TGuiColor;
begin
  FLastBounds:=Default(TGuiRect);
  W:=Min(AViewport.Width, Min(AMaxWidth, FPreferredWidth));
  if (W < 26) OR (AViewport.Height < 24) OR NOT Enabled then Exit;
  Saved:=ACanvas.FontName;
  BodyFont:=FontName;
  if (BodyFont = '') AND Assigned(Parent) then BodyFont:=Parent.FontName;
  ACanvas.FontName:=BodyFont;
  try
    Header:=0;
    KeyWidth:=0;
    if (Caption <> '') OR (FShortcut <> '') then
    begin
      if FShortcut <> '' then KeyWidth:=Min(W - 24, ACanvas.MeasureText(FShortcut).Width + 16);
      Header:=Max(26, ACanvas.MeasureText('Mg').Height + 8);
      if FTitleFont <> '' then
      begin
        ACanvas.FontName:=FTitleFont;
        Header:=Max(Header, ACanvas.MeasureText('Mg').Height + 8);
        ACanvas.FontName:=BodyFont;
      end;
    end;
    H:=MeasureBody(ACanvas, W - 24);
    if (H > 0) AND (Header > 0) then Header:=Header + 6;
    H:=Min(AViewport.Height, H + Header + 18);
    R:=GuiRect(APoint.X + 12, APoint.Y + 18, W, H);
    if R.Left + W > AViewport.Left + AViewport.Width then R.Left:=APoint.X - W - 12;
    if R.Top + H > AViewport.Top + AViewport.Height then R.Top:=APoint.Y - H - 12;
    R.Left:=EnsureRange(R.Left, AViewport.Left, Max(AViewport.Left, AViewport.Left + AViewport.Width - W));
    R.Top:=EnsureRange(R.Top, AViewport.Top, Max(AViewport.Top, AViewport.Top + AViewport.Height - H));
    FLastBounds:=R;
    PaintPopupShadow(ACanvas, R);
    ACanvas.DrawSurface(Style.Background, R, Style.CornerRadius);
    ACanvas.DrawRoundedBorder(R, Style.CornerRadius, 1, Style.BorderColor);
    ACanvas.PushClipRect(GuiInflateRect(R, GuiBox(2)));
    try
      Body:=GuiInflateRect(R, GuiBoxLTRB(12, 9 + Header, 12, 9));
      if KeyWidth > 0 then
      begin
        KeyRect:=GuiRect(R.Left + R.Width - 12 - KeyWidth, R.Top + 9, KeyWidth, Max(24, ACanvas.MeasureText('Mg').Height + 6));
        C:=Style.TextColor;
        C.A:=22;
        ACanvas.FillRoundedRect(KeyRect, 4, C);
        ACanvas.PushClipRect(KeyRect);
        try
          ACanvas.DrawText(FShortcut, KeyRect, Style.TextColor, ghtaCenter);
        finally
          ACanvas.PopClipRect;
        end;
        KeyWidth:=KeyWidth + 10;
      end;
      if (Caption <> '') AND (Body.Width > KeyWidth) then
      begin
        if FTitleFont <> '' then ACanvas.FontName:=FTitleFont;
        KeyRect:=GuiRect(Body.Left, R.Top + 9, Body.Width - KeyWidth, Max(26, ACanvas.MeasureText('Mg').Height + 8));
        ACanvas.PushClipRect(KeyRect);
        try
          ACanvas.DrawText(Caption, KeyRect, Style.TextColor);
        finally
          ACanvas.PopClipRect;
        end;
        ACanvas.FontName:=BodyFont;
      end;
      if Body.Height > 0 then DrawBody(ACanvas, Body);
    finally
      ACanvas.PopClipRect;
    end;
  finally
    ACanvas.FontName:=Saved;
  end;
end;

constructor TGuiStatusIndicator.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 144, 28);
  FAccent:=GuiColor(0, 0, 0, 0);
end;

function TGuiStatusIndicator.GetStateText: String;
const Labels: array[TGuiIndicatorState] of String = ('Offline', 'Ready', 'Busy', 'Warning', 'Error');
begin
  Result:=Labels[FState];
end;

procedure TGuiStatusIndicator.SetState(AValue: TGuiIndicatorState);
begin
  if FState = AValue then Exit;
  FState:=AValue;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiStatusIndicator.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    C, Ink, Tint: TGuiColor;
    S: String;
    X, Y, Radius: TGuiFloat;
  procedure Stroke(X1, Y1, X2, Y2: TGuiFloat);
  begin
    ACanvas.DrawLine(GuiPoint(X + Radius * X1, Y + Radius * Y1), GuiPoint(X + Radius * X2, Y + Radius * Y2), 1.8, C);
  end;
begin
  R:=AbsoluteBounds;
  if (R.Width < 2) OR (R.Height < 2) then Exit;
  case FState of
    gisReady: C:=GuiColor(86, 211, 159);
    gisBusy: C:=GuiColor(94, 182, 255);
    gisWarning: C:=GuiColor(255, 190, 85);
    gisError: C:=GuiColor(251, 105, 118);
    else C:=Style.DisabledTextColor;
  end;
  if FAccent.A > 0 then C:=FAccent;
  Ink:=Style.TextColor;
  if NOT Enabled then
  begin
    C:=Style.DisabledTextColor;
    Ink:=C;
  end;
  Radius:=Min(10, Min(R.Width, R.Height) / 2);
  X:=R.Left + Min(R.Width / 2, Radius + 3);
  Y:=R.Top + R.Height / 2;
  Tint:=C;
  Tint.A:=35;
  ACanvas.PushClipRect(R);
  try
    if FCompact then
    begin
      Radius:=Min(4, Radius);
      X:=R.Left + Radius + 2;
      if Enabled then
        ACanvas.FillRoundedRect(GuiRect(X - Radius - 2, Y - Radius - 2, 2 * Radius + 4, 2 * Radius + 4), Radius + 2, Tint);
      ACanvas.FillRoundedGradient(GuiRect(X - Radius, Y - Radius, 2 * Radius, 2 * Radius), Radius,
        GuiMixColor(C, GuiColor(255, 255, 255), 0.32), GuiMixColor(C, GuiColor(0, 0, 0), 0.28));
      if Radius >= 3 then
        ACanvas.FillRoundedRect(GuiRect(X - 2, Y - 2, 2, 2), 1, GuiMixColor(C, GuiColor(255, 255, 255), 0.7));
      if R.Width > 14 then DrawControlText(ACanvas, Caption, GuiInflateRect(R, GuiBoxLTRB(14, 0, 0, 0)), Ink);
      Exit;
    end;
    ACanvas.FillRoundedRect(GuiRect(X - Radius, Y - Radius, Radius * 2, Radius * 2), Radius, Tint);
    case FState of
      gisReady:
      begin
        Stroke(-0.49, 0, -0.12, 0.36);
        Stroke(-0.12, 0.36, 0.52, -0.38);
      end;
      gisBusy:
      begin
        Stroke(0, -0.58, 0, 0);
        Stroke(0, 0, 0.42, 0.24);
      end;
      gisWarning:
      begin
        Stroke(0, -0.58, 0, 0.1);
        Stroke(0, 0.34, 0, 0.53);
      end;
      gisError:
      begin
        Stroke(-0.4, -0.4, 0.4, 0.4);
        Stroke(0.4, -0.4, -0.4, 0.4);
      end;
      else Stroke(-0.45, 0, 0.45, 0);
    end;
    S:=StateText;
    if Caption <> '' then S:=S + '   ' + Caption;
    if R.Width > 30 then DrawControlText(ACanvas, S, GuiInflateRect(R, GuiBoxLTRB(30, 0, 0, 0)), Ink);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
