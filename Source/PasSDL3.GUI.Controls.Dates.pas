unit PasSDL3.GUI.Controls.Dates;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text;

type
  TGuiCalendar = class(TGuiControl)
  private
    FStart, FEnd, FMin, FMax, FCursor, FAnchor: Integer;
    FDisabled: array of Integer;
    FRange, FPending: Boolean;
    FOnChange, FOnAccept: TGuiNotifyEvent;
    function GetStart: TDateTime;
    function GetEnd: TDateTime;
    function GetCursorDate: TDateTime;
    procedure SetDate(AValue: TDateTime);
    procedure SetRange(AValue: Boolean);
    function Blocked(D: Integer): Boolean;
    function FirstDay: Integer;
    function FirstCell: Integer;
    function Cell(ACol, ARow: Integer): TGuiRect;
    procedure Choose(ADay: Integer);
    procedure NotifyChange;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure SetLimits(AMin, AMax: TDateTime);
    procedure DisableDate(ADate: TDateTime; ADisabled: Boolean = True);
    function IsEnabledDate(ADate: TDateTime): Boolean;
    function TrySelect(AStart, AEnd: TDateTime): Boolean;
    function DayRect(ADate: TDateTime): TGuiRect;
    procedure MoveMonth(AStep: Integer);
    procedure CancelRange;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property SelectedDate: TDateTime read GetStart write SetDate;
    property EndDate: TDateTime read GetEnd;
    property CursorDate: TDateTime read GetCursorDate;
    property RangeMode: Boolean read FRange write SetRange;
    property RangePending: Boolean read FPending;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
    property OnAccept: TGuiNotifyEvent read FOnAccept write FOnAccept;
  end;

  TGuiDatePicker = class(TGuiEdit)
  private
    FCalendar: TGuiCalendar;
    FOpen: Boolean;
    function GetDate: TDateTime;
    procedure SetDate(AValue: TDateTime);
    procedure SetOpen(AValue: Boolean);
    function PopupRect: TGuiRect;
    procedure Sync;
    procedure Changed(Sender: TGuiControl);
    procedure Accept(Sender: TGuiControl);
  protected
    function TextRect: TGuiRect; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure DoChange; override;
    procedure ClosePopup; override;
  public
    constructor Create; override;
    destructor Destroy; override;
    function Commit: Boolean;
    function PopupOpen: Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    function HitTestOverlay(const APoint: TGuiPoint): TGuiControl; override;
    property Calendar: TGuiCalendar read FCalendar;
    property SelectedDate: TDateTime read GetDate write SetDate;
    property DroppedDown: Boolean read FOpen write SetOpen;
    property PopupBounds: TGuiRect read PopupRect;
  end;

  TGuiTimePart = (gtpHour, gtpMinute, gtpSecond);
  TGuiTimePicker = class(TGuiControl)
  private
    FSeconds, FDigit: Integer;
    FPart: TGuiTimePart;
    FOnChange: TGuiNotifyEvent;
    function GetTime: TDateTime;
    procedure SetTime(AValue: TDateTime);
    function GetText: String;
    procedure SetPart(AValue: TGuiTimePart);
    procedure SetSeconds(AValue: Integer);
    procedure InputDigit(AValue: Integer);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function TrySetTime(const S: String): Boolean;
    function PartRect(APart: TGuiTimePart): TGuiRect;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Time: TDateTime read GetTime write SetTime;
    property TimeText: String read GetText;
    property ActivePart: TGuiTimePart read FPart write SetPart;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

function GuiTryParseDate(const S: String; out ADate: TDateTime): Boolean;

implementation

uses SysUtils, Math, DateUtils;

function Digits(const S: String; AStart, ACount: Integer): Integer;
var I: Integer;
begin
  Result:=0;
  for I:=AStart to AStart + ACount - 1 do
  begin
    if (I > Length(S)) OR (S[I] < '0') OR (S[I] > '9') then Exit(-1);
    Result:=10 * Result + Ord(S[I]) - 48;
  end;
end;

function GuiTryParseDate(const S: String; out ADate: TDateTime): Boolean;
var Y, M, D: Integer;
begin
  Y:=Digits(S, 1, 4);
  M:=Digits(S, 6, 2);
  D:=Digits(S, 9, 2);
  Result:=(Length(S) = 10) AND (S[5] = '-') AND (S[8] = '-') AND (Y > 0) AND (M > 0) AND (D > 0) AND TryEncodeDate(Y, M, D, ADate);
end;

function DayNumber(D: TDateTime): Integer;
begin
  if IsNan(D) OR IsInfinite(D) OR (D <= -693594) OR (D >= 2958466) then raise EArgumentException.Create('Date outside years 1..9999');
  Result:=Trunc(D);
end;

constructor TGuiCalendar.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 322, 284);
  FMin:=Trunc(EncodeDate(1, 1, 1));
  FMax:=Trunc(EncodeDate(9999, 12, 31));
  FStart:=Trunc(SysUtils.Date);
  FEnd:=FStart;
  FCursor:=FStart;
end;

function TGuiCalendar.GetStart: TDateTime;
begin
  Result:=FStart;
end;

function TGuiCalendar.GetEnd: TDateTime;
begin
  Result:=FEnd;
end;

function TGuiCalendar.GetCursorDate: TDateTime;
begin
  Result:=FCursor;
end;

procedure TGuiCalendar.NotifyChange;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiCalendar.SetLimits(AMin, AMax: TDateTime);
var L, H, D: Integer;
begin
  L:=DayNumber(AMin);
  H:=DayNumber(AMax);
  if L > H then raise EArgumentException.Create('Invalid date limits');
  D:=EnsureRange(FStart, L, H);
  while (D <= H) AND Blocked(D) do Inc(D);
  if D > H then
  begin
    D:=L;
    while (D <= H) AND Blocked(D) do Inc(D);
  end;
  if D > H then raise EArgumentException.Create('Date limits exclude all enabled dates');
  FMin:=L;
  FMax:=H;
  CancelRange;
  if (FStart <> D) OR (FEnd > H) then SetDate(D);
end;

procedure TGuiCalendar.DisableDate(ADate: TDateTime; ADisabled: Boolean);
var I, D: Integer;
begin
  D:=DayNumber(ADate);
  for I:=0 to High(FDisabled) do
    if FDisabled[I] = D then
    begin
      if NOT ADisabled then
      begin
        FDisabled[I]:=FDisabled[High(FDisabled)];
        SetLength(FDisabled, Length(FDisabled) - 1);
      end;
      Exit;
    end;
  if NOT ADisabled then Exit;
  if (D >= FStart) AND (D <= FEnd) then raise EArgumentException.Create('Cannot disable a selected date');
  SetLength(FDisabled, Length(FDisabled) + 1);
  FDisabled[High(FDisabled)]:=D;
  if FPending AND (FAnchor = D) then CancelRange;
end;

function TGuiCalendar.Blocked(D: Integer): Boolean;
var I: Integer;
begin
  for I:=0 to High(FDisabled) do
    if D = FDisabled[I] then Exit(True);
  Result:=False;
end;

function TGuiCalendar.IsEnabledDate(ADate: TDateTime): Boolean;
var D: Integer;
begin
  D:=DayNumber(ADate);
  Result:=(D >= FMin) AND (D <= FMax) AND NOT Blocked(D);
end;

function TGuiCalendar.TrySelect(AStart, AEnd: TDateTime): Boolean;
var L, H, I: Integer;
begin
  L:=DayNumber(Min(AStart, AEnd));
  H:=DayNumber(Max(AStart, AEnd));
  Result:=False;
  if (L < FMin) OR (H > FMax) OR (NOT FRange AND (L <> H)) then Exit;
  for I:=0 to High(FDisabled) do
    if (FDisabled[I] >= L) AND (FDisabled[I] <= H) then Exit;
  Result:=True;
  FPending:=False;
  FCursor:=DayNumber(AEnd);
  if (L = FStart) AND (H = FEnd) then Exit;
  FStart:=L;
  FEnd:=H;
  NotifyChange;
end;

procedure TGuiCalendar.SetDate(AValue: TDateTime);
begin
  if NOT TrySelect(AValue, AValue) then raise EArgumentException.Create('Date is disabled');
end;

procedure TGuiCalendar.SetRange(AValue: Boolean);
begin
  if FRange = AValue then Exit;
  FRange:=AValue;
  CancelRange;
  if NOT FRange then SetDate(FStart);
end;

procedure TGuiCalendar.CancelRange;
begin
  FPending:=False;
  FCursor:=FStart;
end;

procedure TGuiCalendar.Choose(ADay: Integer);
var Guard: TControlGuard;
begin
  if (ADay < FMin) OR (ADay > FMax) OR NOT IsEnabledDate(ADay) then Exit;
  FCursor:=ADay;
  if FRange AND NOT FPending then
  begin
    FAnchor:=ADay;
    FPending:=True;
    Exit;
  end;
  if NOT FPending then FAnchor:=ADay;
  BeginGuard(Guard);
  try
    if TrySelect(FAnchor, ADay) AND Guard.Alive AND Assigned(FOnAccept) then FOnAccept(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiCalendar.FirstDay: Integer;
begin
  Result:=FCursor - DayOf(FCursor) + 1;
end;

function TGuiCalendar.FirstCell: Integer;
begin
  Result:=FirstDay;
  Dec(Result, DayOfTheWeek(Result) - 1);
end;

procedure TGuiCalendar.MoveMonth(AStep: Integer);
var M: Integer;
begin
  M:=AStep;
  if M < 0 then M:=Max(M, -((YearOf(FCursor) - 1) * 12 + MonthOf(FCursor) - 1))
  else M:=Min(M, (9999 - YearOf(FCursor)) * 12 + 12 - MonthOf(FCursor));
  FCursor:=EnsureRange(Trunc(IncMonth(FCursor, M)), FMin, FMax);
end;

function TGuiCalendar.Cell(ACol, ARow: Integer): TGuiRect;
var R: TGuiRect;
    W, H: TGuiFloat;
begin
  R:=AbsoluteBounds;
  W:=Max(0, R.Width - 16) / 7;
  H:=Max(0, R.Height - 72) / 6;
  Result:=GuiRect(R.Left + 8 + W * ACol, R.Top + 64 + H * ARow, W, H);
  if ARow < 0 then Result:=GuiRect(R.Left + 8 + W * ACol, R.Top + 38, W, 26);
end;

function TGuiCalendar.DayRect(ADate: TDateTime): TGuiRect;
var I: Integer;
begin
  I:=DayNumber(ADate) - FirstCell;
  if (I < 0) OR (I >= 42) then Exit(GuiRect(0, 0, 0, 0));
  Result:=Cell(I MOD 7, I DIV 7);
end;

procedure TGuiCalendar.HandleEvent(var AEvent: TGuiEvent);
var I, D: Integer;
    R: TGuiRect;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then CancelRange;
  if Enabled then
  begin
    R:=AbsoluteBounds;
    if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND GuiRectContains(R, AEvent.Position) then
    begin
      AEvent.Handled:=True;
      if AEvent.Position.Y < R.Top + 38 then
      begin
        if AEvent.Position.X < R.Left + 44 then MoveMonth(-1)
        else if AEvent.Position.X > R.Left + R.Width - 44 then MoveMonth(1)
        else FCursor:=EnsureRange(Trunc(SysUtils.Date), FMin, FMax);
        Exit;
      end;
      D:=FirstCell;
      for I:=0 to 41 do
        if GuiRectContains(Cell(I MOD 7, I DIV 7), AEvent.Position) then
        begin
          Choose(D + I);
          Exit;
        end;
      Exit;
    end;
    if (AEvent.Kind = gekMouseWheel) AND (AEvent.Delta.Y <> 0) then
    begin
      AEvent.Handled:=True;
      MoveMonth(-Sign(AEvent.Delta.Y));
      Exit;
    end;
    if AEvent.Kind = gekKeyDown then
    begin
      AEvent.Handled:=True;
      D:=FCursor;
      case AEvent.KeyCode of
        $40000050: Dec(D);
        $4000004F: Inc(D);
        $40000052: Dec(D, 7);
        $40000051: Inc(D, 7);
        $4000004B: MoveMonth(-1);
        $4000004E: MoveMonth(1);
        $4000004A: D:=FirstDay;
        $4000004D: D:=FirstDay + DaysInMonth(FCursor) - 1;
        27: CancelRange;
        13, 32:
        begin
          if NOT AEvent.KeyRepeat then Choose(D);
          Exit;
        end;
      else
        AEvent.Handled:=False;
      end;
      if (AEvent.KeyCode <> $4000004B) AND (AEvent.KeyCode <> $4000004E) AND (AEvent.KeyCode <> 27) then FCursor:=EnsureRange(D, FMin, FMax);
      if AEvent.Handled then Exit;
    end;
  end;
  inherited;
end;

procedure TGuiCalendar.PaintSelf(ACanvas: TGuiCanvas);
var R, B, Slot, Band: TGuiRect;
    C, Accent: TGuiColor;
    I, D, Month, L, H, Today: Integer;
    X, Y: TGuiFloat;
begin
  B:=AbsoluteBounds;
  ACanvas.DrawSurface(Style.Background, B, Style.CornerRadius);
  DrawControlBorder(ACanvas, B, Style.BorderColor);
  Accent:=Style.CheckedBorderColor;
  ACanvas.PushClipRect(B);
  try
    R:=GuiRect(B.Left + 40, B.Top + 4, Max(0, B.Width - 80), 32);
    DrawControlText(ACanvas, FormatDateTime('mmmm yyyy', FCursor), R, Style.TextColor, ghtaCenter);
    Y:=R.Top + 16;
    for I:=-1 to 1 do
      if I <> 0 then
      begin
        X:=B.Left + B.Width / 2 + I * (B.Width / 2 - 22);
        R:=GuiRect(X - 14, Y - 14, 28, 28);
        if Enabled AND Assigned(Context) AND Hovered AND GuiRectContains(R, Context.MousePosition) then
          ACanvas.FillRoundedRect(R, 4, Style.HoverBackgroundColor);
        ACanvas.DrawLine(GuiPoint(X - I * 2, Y - 5), GuiPoint(X + I * 3, Y), 1.5, Style.TextColor);
        ACanvas.DrawLine(GuiPoint(X - I * 2, Y + 5), GuiPoint(X + I * 3, Y), 1.5, Style.TextColor);
      end;
    for I:=0 to 6 do
      DrawControlText(ACanvas, FormatSettings.ShortDayNames[(I + 1) MOD 7 + 1], Cell(I, -1), Style.DisabledTextColor, ghtaCenter);
    ACanvas.FillRect(GuiRect(B.Left + 12, B.Top + 64, Max(0, B.Width - 24), 1),
      GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.1));
    D:=FirstCell;
    Month:=MonthOf(FCursor);
    Today:=Trunc(SysUtils.Date);
    L:=FStart;
    H:=FEnd;
    if FPending then
    begin
      L:=Min(FAnchor, FCursor);
      H:=Max(FAnchor, FCursor);
    end;
    for I:=0 to 41 do
    begin
      Slot:=Cell(I MOD 7, I DIV 7);
      X:=Slot.Left + Slot.Width / 2;
      Y:=Slot.Top + Slot.Height / 2;
      R.Width:=Min(36, Max(0, Slot.Width - 4));
      R.Height:=Min(32, Max(0, Slot.Height - 4));
      R.Left:=Round(X - R.Width / 2);
      R.Top:=Round(Y - R.Height / 2);
      if Enabled AND (L < H) AND (D >= L) AND (D <= H) then
      begin
        Band:=GuiRect(Round(Slot.Left), R.Top + 2, 0, Max(0, R.Height - 4));
        if D = L then Band.Left:=Round(X);
        if D = H then Band.Width:=Round(X) - Band.Left
        else Band.Width:=Round(Slot.Left + Slot.Width) - Band.Left;
        ACanvas.DrawSurface(Style.Selection, Band, 0);
      end;
      if (D >= -693593) AND (D <= 2958465) then
      begin
        C:=Style.TextColor;
        if MonthOf(D) <> Month then C:=GuiMixColor(C, Style.BackgroundColor, 0.45);
        if NOT Enabled OR NOT IsEnabledDate(D) then C:=Style.DisabledTextColor
        else if (D = L) OR (D = H) then
        begin
          C:=Style.TextColor;
          ACanvas.FillRoundedRect(R, 5, GuiMixColor(Style.BackgroundColor, Accent, 0.35));
          ACanvas.DrawRoundedBorder(R, 5, 1, Accent);
        end
        else if Assigned(Context) AND Hovered AND GuiRectContains(Slot, Context.MousePosition) then
          ACanvas.FillRoundedRect(R, 5, Style.HoverBackgroundColor);
        if (D = FCursor) AND (Focused OR NOT Assigned(Parent)) then ACanvas.DrawRoundedBorder(R, 5, 1, Style.FocusedBorderColor);
        DrawControlText(ACanvas, IntToStr(DayOf(D)), R, C, ghtaCenter);
        if Enabled AND NOT IsEnabledDate(D) then
          ACanvas.FillRect(GuiRect(R.Left + R.Width * 0.24, Round(R.Top + R.Height / 2), R.Width * 0.52, 1), C);
        if D = Today then ACanvas.FillRect(GuiRect(R.Left + R.Width / 2 - 5, R.Top + R.Height - 4, 10, 2), Accent);
      end;
      Inc(D);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

constructor TGuiDatePicker.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 238, 32);
  FCalendar:=TGuiCalendar.Create;
  FCalendar.OnChange:=Changed;
  FCalendar.OnAccept:=Accept;
  Sync;
end;

destructor TGuiDatePicker.Destroy;
begin
  FCalendar.Free;
  inherited;
end;

function TGuiDatePicker.GetDate: TDateTime;
begin
  Result:=FCalendar.SelectedDate;
end;

procedure TGuiDatePicker.SetDate(AValue: TDateTime);
begin
  if (SelectedDate = Trunc(AValue)) AND (FCalendar.EndDate = SelectedDate) then Sync;
  FCalendar.SelectedDate:=AValue;
end;

procedure TGuiDatePicker.Sync;
var S: String;
begin
  S:=FormatDateTime('yyyy-mm-dd', SelectedDate);
  if FCalendar.EndDate <> SelectedDate then S:=S + ' .. ' + FormatDateTime('yyyy-mm-dd', FCalendar.EndDate);
  if Text <> S then LoadText(S);
end;

procedure TGuiDatePicker.DoChange;
begin
  RecordChange;
end;

procedure TGuiDatePicker.Changed(Sender: TGuiControl);
begin
  Sync;
  if Assigned(OnChange) then OnChange(Self);
end;

procedure TGuiDatePicker.Accept(Sender: TGuiControl);
begin
  ClosePopup;
  if Assigned(OnSubmit) then OnSubmit(Self);
end;

function TGuiDatePicker.Commit: Boolean;
var D, E: TDateTime;
    S: String;
    I: Integer;
    Guard: TControlGuard;
begin
  S:=Trim(Text);
  I:=Pos('..', S);
  if I > 0 then Result:=GuiTryParseDate(Trim(Copy(S, 1, I - 1)), D) AND GuiTryParseDate(Trim(Copy(S, I + 2, MaxInt)), E)
  else
  begin
    Result:=GuiTryParseDate(S, D);
    if Result then E:=D;
  end;
  BeginGuard(Guard);
  try
    if Result then Result:=FCalendar.TrySelect(D, E);
    if Guard.Alive then
      if Result then Sync else SelectAll;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiDatePicker.PopupRect: TGuiRect;
var R, Screen: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left, R.Top + R.Height + 3, 322, 284);
  if NOT Assigned(Context) then Exit;
  Screen:=Context.Root.AbsoluteBounds;
  Result.Width:=Min(Result.Width, Screen.Width);
  Result.Height:=Min(Result.Height, Screen.Height);
  if (Result.Top + Result.Height > Screen.Top + Screen.Height) AND (R.Top - Screen.Top > Screen.Top + Screen.Height - Result.Top) then
    Result.Top:=R.Top - Result.Height - 3;
  Result.Top:=EnsureRange(Result.Top, Screen.Top, Screen.Top + Screen.Height - Result.Height);
  Result.Left:=EnsureRange(Result.Left, Screen.Left, Screen.Left + Screen.Width - Result.Width);
end;

procedure TGuiDatePicker.SetOpen(AValue: Boolean);
begin
  if NOT AValue then
  begin
    ClosePopup;
    Exit;
  end;
  if ReadOnly OR NOT Enabled OR NOT Visible then Exit;
  if Assigned(Context) then
  begin
    if NOT Context.SetFocus(Self) then Exit;
    Context.ClosePopups(Self);
  end;
  CancelComposition;
  Sync;
  FCalendar.CancelRange;
  FCalendar.Bounds:=PopupRect;
  FOpen:=True;
end;

procedure TGuiDatePicker.ClosePopup;
begin
  FOpen:=False;
  if Assigned(FCalendar) then FCalendar.CancelRange;
end;

procedure TGuiDatePicker.DetachedFromContext;
begin
  ClosePopup;
  inherited;
end;

function TGuiDatePicker.TextRect: TGuiRect;
begin
  Result:=inherited;
  Result.Width:=Max(0, Result.Width - 26);
end;

procedure TGuiDatePicker.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
begin
  inherited;
  R:=AbsoluteBounds;
  DrawControlChevron(ACanvas, GuiRect(R.Left + R.Width - 20, R.Top + R.Height / 2 - 2, 8, 4), Style.TextColor, FOpen);
end;

procedure TGuiDatePicker.PaintOverlay(ACanvas: TGuiCanvas);
begin
  inherited;
  if NOT FOpen then Exit;
  if ReadOnly OR NOT Enabled OR NOT Visible then
  begin
    ClosePopup;
    Exit;
  end;
  FCalendar.Bounds:=PopupRect;
  FCalendar.FontName:=FontName;
  FCalendar.Style:=Style;
  PaintPopupShadow(ACanvas, FCalendar.Bounds);
  FCalendar.Paint(ACanvas);
end;

function TGuiDatePicker.HitTestOverlay(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited;
  if FOpen AND Enabled AND Visible AND NOT ReadOnly AND GuiRectContains(PopupRect, APoint) then Result:=Self;
end;

function TGuiDatePicker.PopupOpen: Boolean;
begin
  Result:=DroppedDown;
end;

procedure TGuiDatePicker.HandleEvent(var AEvent: TGuiEvent);
var Guard: TControlGuard;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    ClosePopup;
    Sync;
  end;
  if Enabled AND NOT ReadOnly then
  begin
    if FOpen AND (AEvent.Kind IN [gekMouseDown, gekMouseUp, gekMouseWheel, gekMouseMove]) AND GuiRectContains(PopupRect, AEvent.Position) then
    begin
      FCalendar.Bounds:=PopupRect;
      FCalendar.HandleEvent(AEvent);
      AEvent.Handled:=True;
      Exit;
    end;
    if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND
      (AEvent.Position.X >= AbsoluteBounds.Left + AbsoluteBounds.Width - 28) then
    begin
      AEvent.Handled:=True;
      SetOpen(NOT FOpen);
      Exit;
    end;
    if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') then
    begin
      if AEvent.KeyCode = 27 then
      begin
        AEvent.Handled:=True;
        ClosePopup;
        Sync;
        Exit;
      end;
      if (AEvent.KeyCode = $4000003D) OR ((AEvent.KeyCode = $40000051) AND (gemAlt IN AEvent.Modifiers)) then
      begin
        AEvent.Handled:=True;
        SetOpen(NOT FOpen);
        Exit;
      end;
      if FOpen then
      begin
        FCalendar.HandleEvent(AEvent);
        Exit;
      end;
      if AEvent.KeyCode = 13 then
      begin
        AEvent.Handled:=True;
        BeginGuard(Guard);
        try
          if Commit AND Guard.Alive then Accept(Self);
        finally
          if Guard.Alive then EndGuard(Guard);
        end;
        Exit;
      end;
    end;
    if FOpen AND (AEvent.Kind IN [gekTextInput, gekTextEditing]) then Exit;
    if AEvent.Kind = gekMouseDown then ClosePopup;
  end;
  inherited;
end;

const
  PART_SCALE: array[TGuiTimePart] of Integer = (3600, 60, 1);

constructor TGuiTimePicker.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 160, 32);
  TabStop:=True;
  CanFocus:=True;
  FDigit:=-1;
end;

function TGuiTimePicker.GetTime: TDateTime;
begin
  Result:=FSeconds / 86400;
end;

function TGuiTimePicker.GetText: String;
begin
  Result:=FormatDateTime('hh":"nn":"ss', GetTime);
end;

procedure TGuiTimePicker.SetTime(AValue: TDateTime);
var H, M, S, MS: Word;
begin
  DecodeTime(AValue, H, M, S, MS);
  SetSeconds(H * 3600 + M * 60 + S);
end;

procedure TGuiTimePicker.SetSeconds(AValue: Integer);
begin
  FDigit:=-1;
  AValue:=(AValue + 86400) MOD 86400;
  if AValue = FSeconds then Exit;
  FSeconds:=AValue;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiTimePicker.TrySetTime(const S: String): Boolean;
var H, M, Sec: Integer;
begin
  H:=Digits(S, 1, 2);
  M:=Digits(S, 4, 2);
  Sec:=Digits(S, 7, 2);
  Result:=(Length(S) = 8) AND (S[3] = ':') AND (S[6] = ':') AND (H >= 0) AND (H < 24) AND (M >= 0) AND (M < 60) AND (Sec >= 0) AND (Sec < 60);
  if Result then SetSeconds(H * 3600 + M * 60 + Sec);
end;

procedure TGuiTimePicker.SetPart(AValue: TGuiTimePart);
begin
  FDigit:=-1;
  FPart:=AValue;
end;

function TGuiTimePicker.PartRect(APart: TGuiTimePart): TGuiRect;
var W: TGuiFloat;
begin
  Result:=AbsoluteBounds;
  W:=Max(0, (Result.Width - 8) / 3);
  Result.Left:=Result.Left + 4 + Ord(APart) * W;
  Result.Width:=W;
end;

procedure TGuiTimePicker.InputDigit(AValue: Integer);
var N, Scale, Limit: Integer;
begin
  if FDigit < 0 then
  begin
    FDigit:=AValue;
    Exit;
  end;
  N:=FDigit * 10 + AValue;
  FDigit:=-1;
  Scale:=PART_SCALE[FPart];
  if FPart = gtpHour then Limit:=24 else Limit:=60;
  if N >= Limit then Exit;
  if FPart < gtpSecond then FPart:=Succ(FPart);
  SetSeconds(FSeconds + (N - (FSeconds DIV Scale) MOD Limit) * Scale);
end;

procedure TGuiTimePicker.HandleEvent(var AEvent: TGuiEvent);
var Part: TGuiTimePart;
    K: Integer;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then FDigit:=-1;
  if Enabled AND (((AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft)) OR (AEvent.Kind = gekMouseWheel)) then
  begin
    AEvent.Handled:=True;
    for Part:=gtpHour to gtpSecond do
      if GuiRectContains(PartRect(Part), AEvent.Position) then SetPart(Part);
    if AEvent.Kind = gekMouseWheel then SetSeconds(FSeconds + Sign(AEvent.Delta.Y) * PART_SCALE[FPart]);
    Exit;
  end;
  if Enabled AND (AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = []) then
  begin
    AEvent.Handled:=True;
    K:=AEvent.KeyCode;
    case K of
      48..57: InputDigit(K - 48);
      $40000059..$40000061: InputDigit(K - $40000058);
      $40000062: InputDigit(0);
      27, 8: FDigit:=-1;
      13: if FDigit >= 0 then
        begin
          K:=FDigit;
          FDigit:=0;
          InputDigit(K);
        end;
      $40000050: if FPart > gtpHour then SetPart(Pred(FPart));
      $4000004F: if FPart < gtpSecond then SetPart(Succ(FPart));
      $40000052: SetSeconds(FSeconds + PART_SCALE[FPart]);
      $40000051: SetSeconds(FSeconds - PART_SCALE[FPart]);
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

procedure TGuiTimePicker.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    Part: TGuiTimePart;
    S: String;
    C: TGuiColor;
    States: TGuiControlVisualStates;
begin
  States:=[gcvsNormal];
  if Hovered then Include(States, gcvsHovered);
  if Focused then Include(States, gcvsFocused);
  if NOT Enabled then Include(States, gcvsDisabled);
  PaintField(ACanvas, AbsoluteBounds, States);
  C:=GuiResolveTextColor(Style, States);
  for Part:=gtpHour to gtpSecond do
  begin
    R:=PartRect(Part);
    S:=Copy(TimeText, Ord(Part) * 3 + 1, 2);
    if Focused AND (Part = FPart) then
    begin
      ACanvas.FillRoundedRect(GuiInflateRect(R, GuiBox(3)), 3, Style.CheckedBackgroundColor);
      if FDigit >= 0 then S:=IntToStr(FDigit) + '_';
    end;
    DrawControlText(ACanvas, S, R, C, ghtaCenter);
    if Part <> gtpSecond then DrawControlText(ACanvas, ':', GuiRect(R.Left + R.Width - 4, R.Top, 8, R.Height), Style.DisabledTextColor, ghtaCenter);
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

end.
