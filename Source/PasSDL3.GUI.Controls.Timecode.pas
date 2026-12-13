unit PasSDL3.GUI.Controls.Timecode;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiTimecodePart = (gtcHours, gtcMinutes, gtcSeconds, gtcFrames);

  TGuiTimecodeEdit = class(TGuiControl)
  private
    FNumerator, FDenominator, FNominal, FDropCount, FDigit: Integer;
    FFrame: Int64;
    FPart: TGuiTimecodePart;
    FOnChange: TGuiNotifyEvent;
    function GetDropFrame: Boolean;
    function GetMilliseconds: Int64;
    function GetTimecode: String;
    function MaxFrame: Int64;
    function LabelNumber: Int64;
    function FrameForLabel(ALabel: Int64): Int64;
    function PartScale(APart: TGuiTimecodePart): Integer;
    function PartValue(APart: TGuiTimecodePart): Integer;
    procedure SetFrame(AValue: Int64);
    procedure SetMilliseconds(AValue: Int64);
    procedure SetPart(AValue: TGuiTimecodePart);
    procedure ReplacePart(AValue: Integer);
    procedure Step(ADirection: Integer);
    procedure InputDigit(AValue: Integer);
    procedure FinishDigit;
    procedure HandleInput(var AEvent: TGuiEvent);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure SetFrameRate(ANumerator: Integer; ADenominator: Integer = 1; ADropFrame: Boolean = False);
    function TrySetTimecode(const AValue: String): Boolean;
    function PartRect(APart: TGuiTimecodePart): TGuiRect;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    property FrameRateNumerator: Integer read FNumerator;
    property FrameRateDenominator: Integer read FDenominator;
    property DropFrame: Boolean read GetDropFrame;
    property FrameNumber: Int64 read FFrame write SetFrame;
    property Milliseconds: Int64 read GetMilliseconds write SetMilliseconds;
    property Timecode: String read GetTimecode;
    property ActivePart: TGuiTimecodePart read FPart write SetPart;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses SysUtils, Math;

constructor TGuiTimecodeEdit.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 160, 30);
  FPart:=gtcFrames;
  SetFrameRate(25);
end;

function TGuiTimecodeEdit.GetDropFrame: Boolean;
begin
  Result:=FDropCount <> 0;
end;

procedure TGuiTimecodeEdit.SetFrameRate(ANumerator, ADenominator: Integer; ADropFrame: Boolean);
var Nominal, Skips: Integer;
begin
  if (ADenominator < 1) OR (ADenominator > 10000) OR (ANumerator < ADenominator) OR (ANumerator > 99 * ADenominator) then
    raise EArgumentException.Create('Timecode requires 1..99 fps with denominator 1..10000');
  Nominal:=(ANumerator + ADenominator DIV 2) DIV ADenominator;
  Skips:=0;
  if ADropFrame then
  begin
    if NOT (Nominal IN [30, 60]) OR (Int64(ANumerator) * 1001 <> Int64(Nominal) * 1000 * ADenominator) then
      raise EArgumentException.Create('Drop-frame requires 30000/1001 or 60000/1001 fps');
    Skips:=Nominal DIV 15;
  end;
  if (FNumerator = ANumerator) AND (FDenominator = ADenominator) AND (FDropCount = Skips) then Exit;
  FNumerator:=ANumerator;
  FDenominator:=ADenominator;
  FNominal:=Nominal;
  FDropCount:=Skips;
  FDigit:=-1;
  FFrame:=Min(FFrame, MaxFrame);
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiTimecodeEdit.FrameForLabel(ALabel: Int64): Int64;
var Minutes: Int64;
begin
  Minutes:=ALabel DIV (60 * FNominal);
  Result:=ALabel - FDropCount * (Minutes - Minutes DIV 10);
end;

function TGuiTimecodeEdit.MaxFrame: Int64;
begin
  Result:=FrameForLabel(360000 * FNominal) - 1;
end;

function TGuiTimecodeEdit.LabelNumber: Int64;
var BlockSize, ShortMinute: Integer;
    Remainder: Int64;
begin
  Result:=FFrame;
  if NOT DropFrame then Exit;
  { A ten-minute block begins with one full minute followed by nine shorter ones. }
  ShortMinute:=60 * FNominal - FDropCount;
  BlockSize:=10 * ShortMinute + FDropCount;
  Remainder:=FFrame MOD BlockSize;
  Result:=Result + FDropCount * (9 * (FFrame DIV BlockSize) + Max(Int64(0), Remainder - FDropCount) DIV ShortMinute);
end;

procedure TGuiTimecodeEdit.SetFrame(AValue: Int64);
begin
  FDigit:=-1;
  AValue:=EnsureRange(AValue, Int64(0), MaxFrame);
  if FFrame = AValue then Exit;
  FFrame:=AValue;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiTimecodeEdit.GetMilliseconds: Int64;
begin
  Result:=(FFrame * 1000 * FDenominator + FNumerator DIV 2) DIV FNumerator;
end;

procedure TGuiTimecodeEdit.SetMilliseconds(AValue: Int64);
var Scale: Int64;
begin
  Scale:=1000 * FDenominator;
  AValue:=EnsureRange(AValue, Int64(0), (MaxFrame * Scale) DIV FNumerator + 1);
  SetFrame((AValue * FNumerator + Scale DIV 2) DIV Scale);
end;

function TGuiTimecodeEdit.PartScale(APart: TGuiTimecodePart): Integer;
begin
  case APart of
    gtcHours: Result:=3600 * FNominal;
    gtcMinutes: Result:=60 * FNominal;
    gtcSeconds: Result:=FNominal;
  else
    Result:=1;
  end;
end;

function TGuiTimecodeEdit.PartValue(APart: TGuiTimecodePart): Integer;
begin
  Result:=LabelNumber DIV PartScale(APart);
  case APart of
    gtcFrames: Result:=Result MOD FNominal;
    gtcMinutes, gtcSeconds: Result:=Result MOD 60;
  end;
end;

function TwoDigits(AValue: Integer): String;
begin
  Result:=IntToStr(100 + AValue);
  Delete(Result, 1, 1);
end;

function TGuiTimecodeEdit.GetTimecode: String;
var Separator: Char;
begin
  Separator:=':';
  if DropFrame then Separator:=';';
  Result:=TwoDigits(PartValue(gtcHours)) + ':' + TwoDigits(PartValue(gtcMinutes)) + ':' +
    TwoDigits(PartValue(gtcSeconds)) + Separator + TwoDigits(PartValue(gtcFrames));
end;

function TGuiTimecodeEdit.TrySetTimecode(const AValue: String): Boolean;
var H, M, S, F, I: Integer;
  function Pair(AOffset: Integer): Integer;
  begin
    Result:=(Ord(AValue[AOffset]) - 48) * 10 + Ord(AValue[AOffset + 1]) - 48;
  end;
begin
  Result:=False;
  if (Length(AValue) <> 11) OR (AValue[3] <> ':') OR (AValue[6] <> ':') then Exit;
  if DropFrame then
  begin
    if AValue[9] <> ';' then Exit;
  end
  else if AValue[9] <> ':' then Exit;
  for I:=1 to 11 do
    if (I MOD 3 <> 0) AND ((AValue[I] < '0') OR (AValue[I] > '9')) then Exit;
  H:=Pair(1);
  M:=Pair(4);
  S:=Pair(7);
  F:=Pair(10);
  if (M > 59) OR (S > 59) OR (F >= FNominal) OR ((M MOD 10 <> 0) AND (S = 0) AND (F < FDropCount)) then Exit;
  Result:=True;
  SetFrame(FrameForLabel(((H * 60 + M) * 60 + S) * FNominal + F));
end;

procedure TGuiTimecodeEdit.ReplacePart(AValue: Integer);
var LabelIndex: Int64;
begin
  FDigit:=-1;
  case FPart of
    gtcMinutes, gtcSeconds: if AValue >= 60 then Exit;
    gtcFrames: if AValue >= FNominal then Exit;
  end;
  LabelIndex:=LabelNumber + (AValue - PartValue(FPart)) * PartScale(FPart);
  if ((LabelIndex DIV (60 * FNominal)) MOD 10 <> 0) AND (LabelIndex MOD (60 * FNominal) < FDropCount) then
    LabelIndex:=LabelIndex - LabelIndex MOD FNominal + FDropCount;
  SetFrame(FrameForLabel(LabelIndex));
end;

procedure TGuiTimecodeEdit.FinishDigit;
begin
  if FDigit >= 0 then ReplacePart(FDigit);
end;

procedure TGuiTimecodeEdit.SetPart(AValue: TGuiTimecodePart);
begin
  FDigit:=-1;
  FPart:=AValue;
end;

procedure TGuiTimecodeEdit.InputDigit(AValue: Integer);
begin
  if FDigit < 0 then FDigit:=AValue
  else
  begin
    ReplacePart(10 * FDigit + AValue);
    if FPart < gtcFrames then FPart:=Succ(FPart);
  end;
end;

procedure TGuiTimecodeEdit.Step(ADirection: Integer);
var Target: Int64;
begin
  if FPart = gtcFrames then SetFrame(FFrame + ADirection)
  else
  begin
    Target:=LabelNumber + ADirection * PartScale(FPart);
    if (Target > 0) AND ((Target DIV (60 * FNominal)) MOD 10 <> 0) AND (Target MOD (60 * FNominal) < FDropCount) then
      Target:=Target - Target MOD FNominal + FDropCount;
    SetFrame(FrameForLabel(Target));
  end;
end;

function TGuiTimecodeEdit.PartRect(APart: TGuiTimecodePart): TGuiRect;
var W: TGuiFloat;
begin
  Result:=AbsoluteBounds;
  W:=Max(0, (Result.Width - 8) / 4);
  Result.Left:=Result.Left + 4 + Ord(APart) * W;
  Result.Width:=W;
end;

procedure TGuiTimecodeEdit.DetachedFromContext;
begin
  inherited;
  FDigit:=-1;
end;

procedure TGuiTimecodeEdit.HandleInput(var AEvent: TGuiEvent);
var Part: TGuiTimecodePart;
    K: Integer;
begin
  if AEvent.Kind = gekCancel then FDigit:=-1;
  if NOT Enabled then Exit;
  if AEvent.Kind = gekBlur then FinishDigit;
  if ((AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft)) OR (AEvent.Kind = gekMouseWheel) then
  begin
    FinishDigit;
    for Part:=gtcHours to gtcFrames do
      if GuiRectContains(PartRect(Part), AEvent.Position) then SetPart(Part);
    if AEvent.Kind = gekMouseWheel then Step(Sign(AEvent.Delta.Y));
    AEvent.Handled:=True;
  end;
  if (AEvent.Kind <> gekKeyDown) OR (AEvent.Modifiers <> []) then Exit;
  AEvent.Handled:=True;
  K:=AEvent.KeyCode;
  case K of
    48..57: InputDigit(K - 48);
    $40000059..$40000061: InputDigit(K - $40000058);
    $40000062: InputDigit(0);
    8, 27: FDigit:=-1;
    13: FinishDigit;
    $40000050, $4000004F, $40000051, $40000052, $4000004A, $4000004D:
    begin
      FinishDigit;
      case K of
        $40000050: if FPart > gtcHours then FPart:=Pred(FPart);
        $4000004F: if FPart < gtcFrames then FPart:=Succ(FPart);
        $4000004A: FPart:=gtcHours;
        $4000004D: FPart:=gtcFrames;
        $40000051: Step(-1);
        $40000052: Step(1);
      end;
    end;
  else
    AEvent.Handled:=False;
  end;
end;

procedure TGuiTimecodeEdit.HandleEvent(var AEvent: TGuiEvent);
var Callback: TGuiNotifyEvent;
    OldFrame: Int64;
    Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
  if NOT Guard.Alive then Exit;
  { An input gesture may commit a digit and move focus. Notify once, after both steps. }
  OldFrame:=FFrame;
  Callback:=FOnChange;
  FOnChange:=nil;
  try
    HandleInput(AEvent);
  finally
    FOnChange:=Callback;
  end;
  if (FFrame <> OldFrame) AND Assigned(Callback) then Callback(Self);
end;

procedure TGuiTimecodeEdit.PaintSelf(ACanvas: TGuiCanvas);
var R, B: TGuiRect;
    Part: TGuiTimecodePart;
    S: String;
    States: TGuiControlVisualStates;
    C: TGuiColor;
begin
  R:=AbsoluteBounds;
  States:=[gcvsNormal];
  if Hovered then Include(States, gcvsHovered);
  if Focused then Include(States, gcvsFocused);
  if NOT Enabled then Include(States, gcvsDisabled);
  C:=GuiResolveTextColor(Style, States);
  PaintField(ACanvas, R, States);
  for Part:=gtcHours to gtcFrames do
  begin
    B:=PartRect(Part);
    if (Part = FPart) AND Focused then
      ACanvas.FillRoundedRect(GuiRect(B.Left + 4, B.Top + 3, Max(0, B.Width - 8), Max(0, B.Height - 6)), 3, Style.CheckedBackgroundColor);
    S:=TwoDigits(PartValue(Part));
    if (Part = FPart) AND (FDigit >= 0) then S:='_' + IntToStr(FDigit);
    DrawControlText(ACanvas, S, B, C, ghtaCenter);
    if Part > gtcHours then
    begin
      S:=':';
      if (Part = gtcFrames) AND DropFrame then S:=';';
      DrawControlText(ACanvas, S, GuiRect(B.Left - 4, B.Top, 8, B.Height), C, ghtaCenter);
    end;
  end;
end;

end.
