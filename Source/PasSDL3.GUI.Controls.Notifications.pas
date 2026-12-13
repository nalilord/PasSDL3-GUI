unit PasSDL3.GUI.Controls.Notifications;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiNotificationKind = (gnkInfo, gnkSuccess, gnkWarning, gnkError);
  TGuiNotificationAction = procedure(Sender: TGuiControl; AID: UInt64) of object;

  TGuiNotificationCenter = class(TGuiControl)
  private type
    TNotice = record
      FID, FStarted: UInt64;
      FDuration: Cardinal;
      FText, FAction: String;
      FKind: TGuiNotificationKind;
    end;
  private
    FItems: array of TNotice;
    FLastID, FPressedID: UInt64;
    FPressAction: Boolean;
    FSelected, FFirst: Integer;
    FDefaultTimeout: Cardinal;
    FOnAction: TGuiNotificationAction;
    function GetCount: Integer;
    function Capacity: Integer;
    procedure Expire;
    procedure RemoveAt(AIndex: Integer);
    procedure Select(AIndex: Integer);
    procedure Activate(AIndex: Integer; AAction: Boolean);
    function RowAt(const APoint: TGuiPoint): Integer;
    procedure PaintNotice(ACanvas: TGuiCanvas; AIndex: Integer; ANow: UInt64);
  protected
    function Clock: UInt64; virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function Post(const AText: String; AKind: TGuiNotificationKind = gnkInfo): UInt64; overload;
    function Post(const AText: String; AKind: TGuiNotificationKind; ATimeout: Cardinal; const AAction: String = ''): UInt64; overload;
    function Dismiss(AID: UInt64): Boolean;
    procedure DismissAll;
    function NoticeRect(AIndex: Integer): TGuiRect;
    function CloseRect(AIndex: Integer): TGuiRect;
    function ActionRect(AIndex: Integer): TGuiRect;
    procedure DetachedFromContext; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Count: Integer read GetCount;
    property DefaultTimeout: Cardinal read FDefaultTimeout write FDefaultTimeout;
    property OnAction: TGuiNotificationAction read FOnAction write FOnAction;
  end;

implementation

uses Classes, Math;

const
  ROW_HEIGHT = 54;

constructor TGuiNotificationCenter.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 360, 216);
  CanFocus:=True;
  FDefaultTimeout:=4000;
end;

function TGuiNotificationCenter.Clock: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

function TGuiNotificationCenter.Capacity: Integer;
begin
  Result:=Max(1, Trunc((Bounds.Height + 6) / ROW_HEIGHT));
end;

procedure TGuiNotificationCenter.Select(AIndex: Integer);
begin
  FSelected:=EnsureRange(AIndex, 0, Max(0, High(FItems)));
  FFirst:=EnsureRange(FFirst, Max(0, FSelected - Capacity + 1), Min(FSelected, Max(0, Length(FItems) - Capacity)));
  TabStop:=Length(FItems) > 0;
end;

procedure TGuiNotificationCenter.RemoveAt(AIndex: Integer);
var I: Integer;
begin
  for I:=AIndex to High(FItems) - 1 do FItems[I]:=FItems[I + 1];
  SetLength(FItems, Length(FItems) - 1);
  if AIndex < FSelected then Dec(FSelected);
  Select(FSelected);
end;

procedure TGuiNotificationCenter.Expire;
var I: Integer;
    NowTime: UInt64;
begin
  NowTime:=Clock;
  for I:=High(FItems) downto 0 do
    if (FItems[I].FDuration > 0) AND (NowTime >= FItems[I].FStarted) AND
      (NowTime - FItems[I].FStarted >= FItems[I].FDuration) then RemoveAt(I);
  Select(FSelected);
end;

function TGuiNotificationCenter.GetCount: Integer;
begin
  Expire;
  Result:=Length(FItems);
end;

function TGuiNotificationCenter.Post(const AText: String; AKind: TGuiNotificationKind): UInt64;
begin
  Result:=Post(AText, AKind, FDefaultTimeout);
end;

function TGuiNotificationCenter.Post(const AText: String; AKind: TGuiNotificationKind; ATimeout: Cardinal; const AAction: String): UInt64;
var I: Integer;
begin
  Expire;
  Inc(FLastID);
  Result:=FLastID;
  SetLength(FItems, Length(FItems) + 1);
  for I:=High(FItems) downto 1 do FItems[I]:=FItems[I - 1];
  FItems[0].FID:=Result;
  FItems[0].FText:=AText;
  FItems[0].FAction:=AAction;
  FItems[0].FStarted:=Clock;
  FItems[0].FDuration:=ATimeout;
  FItems[0].FKind:=AKind;
  Select(0);
end;

function TGuiNotificationCenter.Dismiss(AID: UInt64): Boolean;
var I: Integer;
begin
  Expire;
  for I:=0 to High(FItems) do
    if FItems[I].FID = AID then
    begin
      RemoveAt(I);
      Exit(True);
    end;
  Result:=False;
end;

procedure TGuiNotificationCenter.DismissAll;
begin
  FItems:=nil;
  FPressedID:=0;
  Select(0);
end;

function TGuiNotificationCenter.NoticeRect(AIndex: Integer): TGuiRect;
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left, R.Top + (AIndex - FFirst) * ROW_HEIGHT, R.Width, Min(R.Height, ROW_HEIGHT - 6));
end;

function TGuiNotificationCenter.CloseRect(AIndex: Integer): TGuiRect;
var R: TGuiRect;
begin
  R:=NoticeRect(AIndex);
  Result:=GuiRect(R.Left + R.Width - 34, R.Top + (R.Height - 28) / 2, 28, 28);
end;

function TGuiNotificationCenter.ActionRect(AIndex: Integer): TGuiRect;
var W: TGuiFloat;
begin
  Result:=CloseRect(AIndex);
  W:=Min(86, Max(0, Bounds.Width * 0.28));
  Result.Left:=Result.Left - W - 4;
  Result.Width:=W;
end;

function TGuiNotificationCenter.RowAt(const APoint: TGuiPoint): Integer;
var I: Integer;
begin
  Result:=-1;
  if NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  for I:=FFirst to Min(High(FItems), FFirst + Capacity - 1) do
    if GuiRectContains(NoticeRect(I), APoint) then Exit(I);
end;

procedure TGuiNotificationCenter.DetachedFromContext;
begin
  FPressedID:=0;
  inherited;
end;

function TGuiNotificationCenter.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=nil;
  if NOT Visible OR NOT Enabled then Exit;
  Expire;
  if RowAt(APoint) >= 0 then Result:=Self;
end;

procedure TGuiNotificationCenter.Activate(AIndex: Integer; AAction: Boolean);
var ID: UInt64;
begin
  ID:=FItems[AIndex].FID;
  AAction:=AAction AND (FItems[AIndex].FAction <> '');
  RemoveAt(AIndex);
  if AAction AND Assigned(FOnAction) then FOnAction(Self, ID);
end;

procedure TGuiNotificationCenter.HandleEvent(var AEvent: TGuiEvent);
var I: Integer;
    ID: UInt64;
    Action: Boolean;
    Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
  if NOT Guard.Alive then Exit;
  if AEvent.Kind IN [gekCancel, gekBlur] then FPressedID:=0;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then FPressedID:=0;
  if NOT Enabled then Exit;
  Expire;
  if Length(FItems) = 0 then Exit;
  if AEvent.Kind = gekKeyDown then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000052: Select(FSelected - 1);
      $40000051: Select(FSelected + 1);
      13, 32, 127: Activate(FSelected, AEvent.KeyCode <> 127);
    else
      AEvent.Handled:=False;
    end;
    Exit;
  end;
  if AEvent.Kind = gekMouseWheel then
  begin
    Select(FSelected - Sign(AEvent.Delta.Y));
    AEvent.Handled:=True;
    Exit;
  end;
  if NOT (AEvent.Kind IN [gekMouseDown, gekMouseUp]) OR (AEvent.Button <> gmbLeft) then Exit;
  I:=RowAt(AEvent.Position);
  ID:=FPressedID;
  FPressedID:=0;
  if I < 0 then Exit;
  AEvent.Handled:=True;
  Action:=(FItems[I].FAction <> '') AND GuiRectContains(ActionRect(I), AEvent.Position);
  if AEvent.Kind = gekMouseDown then
  begin
    Select(I);
    if Action OR GuiRectContains(CloseRect(I), AEvent.Position) then
    begin
      FPressedID:=FItems[I].FID;
      FPressAction:=Action;
    end;
  end
  else if (ID = FItems[I].FID) AND (Action = FPressAction) AND (Action OR GuiRectContains(CloseRect(I), AEvent.Position)) then
    Activate(I, Action);
end;

procedure TGuiNotificationCenter.PaintNotice(ACanvas: TGuiCanvas; AIndex: Integer; ANow: UInt64);
var
  R, B: TGuiRect;
  C, Surface: TGuiColor;
  X, Y, TextEnd, Fraction: TGuiFloat;
  Item: TNotice;
  function Hot(const ARect: TGuiRect): Boolean;
  begin
    Result:=Hovered AND Assigned(Context) AND GuiRectContains(ARect, Context.MousePosition);
  end;
begin
  Item:=FItems[AIndex];
  R:=NoticeRect(AIndex);
  case Item.FKind of
    gnkSuccess: C:=GuiColor(74, 205, 152);
    gnkWarning: C:=GuiColor(251, 186, 75);
    gnkError: C:=GuiColor(249, 103, 95);
  else
    C:=GuiColor(93, 171, 255);
  end;
  Surface:=GuiMixColor(Style.BackgroundColor, C, 0.06);
  ACanvas.FillRoundedRect(R, 5, Surface);
  ACanvas.DrawRoundedBorder(R, 5, 1, GuiMixColor(Style.BorderColor, C, 0.32));
  X:=R.Left + 22;
  Y:=R.Top + R.Height / 2;
  B:=GuiRect(X - 10, Y - 10, 20, 20);
  ACanvas.FillRoundedRect(B, 10, C);
  case Item.FKind of
    gnkSuccess: ACanvas.DrawCheckMark(GuiRect(X - 7, Y - 7, 14, 14), Surface);
    gnkInfo: DrawControlText(ACanvas, 'i', B, Surface, ghtaCenter);
    gnkWarning: DrawControlText(ACanvas, '!', B, Surface, ghtaCenter);
    gnkError: ACanvas.FillRect(GuiRect(X - 5, Y - 1, 10, 2), Surface);
  end;
  B:=CloseRect(AIndex);
  if Hot(B) then ACanvas.FillRoundedRect(B, 4, Style.HoverBackgroundColor);
  X:=B.Left + 14;
  ACanvas.DrawLine(GuiPoint(X - 4, Y - 4), GuiPoint(X + 4, Y + 4), 1.5, Style.TextColor);
  ACanvas.DrawLine(GuiPoint(X - 4, Y + 4), GuiPoint(X + 4, Y - 4), 1.5, Style.TextColor);
  if Item.FAction <> '' then
  begin
    B:=ActionRect(AIndex);
    if Hot(B) then ACanvas.FillRoundedRect(B, 4, GuiMixColor(Surface, C, 0.28))
    else ACanvas.FillRoundedRect(B, 4, GuiMixColor(Surface, C, 0.13));
    DrawControlText(ACanvas, Item.FAction, B, C, ghtaCenter);
  end;
  TextEnd:=B.Left - 6;
  if TextEnd > R.Left + 42 then
    DrawControlText(ACanvas, Item.FText, GuiRect(R.Left + 42, R.Top, TextEnd - R.Left - 42, R.Height), Style.TextColor);
  if (Item.FDuration > 0) AND (ANow >= Item.FStarted) AND (R.Width > 12) then
  begin
    Fraction:=Max(0.0, 1 - (ANow - Item.FStarted) / Item.FDuration);
    ACanvas.FillRect(GuiRect(R.Left + 6, R.Top + R.Height - 3, (R.Width - 12) * Fraction, 2), C);
  end;
  if Focused AND FocusVisible AND (AIndex = FSelected) then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

procedure TGuiNotificationCenter.PaintSelf(ACanvas: TGuiCanvas);
var I: Integer;
    NowTime: UInt64;
begin
  Expire;
  NowTime:=Clock;
  ACanvas.PushClipRect(AbsoluteBounds);
  try
    for I:=FFirst to Min(High(FItems), FFirst + Capacity - 1) do PaintNotice(ACanvas, I, NowTime);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
