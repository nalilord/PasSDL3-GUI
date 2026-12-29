unit PasSDL3.GUI.Controls.DataDisplay;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core;

type
  TGuiDataDisplay = class abstract(TGuiControl)
  private
    FTransitionMs: Cardinal;
    FShowDataHints: Boolean;
    FValueSuffix: String;
    procedure SetTransitionMs(AValue: Cardinal);
  protected
    function AnimationTime: UInt64; virtual;
    function TransitionProgress(AStarted: UInt64): TGuiFloat;
    procedure FinishTransition; virtual; abstract;
    function FormatReading(AValue: TGuiFloat): String;
  public
    property TransitionMs: Cardinal read FTransitionMs write SetTransitionMs;
    property ShowDataHints: Boolean read FShowDataHints write FShowDataHints;
    property ValueSuffix: String read FValueSuffix write FValueSuffix;
  end;

  TGuiScalarDisplay = class abstract(TGuiDataDisplay)
  private
    FFrom: TGuiFloat;
    FStarted: UInt64;
    FInitialized, FMoving: Boolean;
    function GetDisplayValue: TGuiFloat;
  protected
    FValue: TGuiFloat;
    procedure ChangeValue(AValue: TGuiFloat);
    procedure FinishTransition; override;
  public
    function HintAt(const APoint: TGuiPoint): String; override;
    property DisplayValue: TGuiFloat read GetDisplayValue;
  end;

function GuiInterpolate(AFrom, ATo: Double; AProgress: TGuiFloat): TGuiFloat;

implementation

function GuiInterpolate(AFrom, ATo: Double; AProgress: TGuiFloat): TGuiFloat;
begin
  Result:=AFrom * (1 - AProgress) + ATo * AProgress;
end;

function TGuiDataDisplay.AnimationTime: UInt64;
begin
  Result:=TThread.GetTickCount64;
end;

procedure TGuiDataDisplay.SetTransitionMs(AValue: Cardinal);
begin
  if FTransitionMs = AValue then Exit;
  FinishTransition;
  FTransitionMs:=AValue;
end;

function TGuiDataDisplay.TransitionProgress(AStarted: UInt64): TGuiFloat;
var Tick: UInt64;
begin
  if FTransitionMs = 0 then Exit(1);
  Tick:=AnimationTime;
  if (Tick < AStarted) OR (Tick - AStarted >= FTransitionMs) then Exit(1);
  Result:=(Tick - AStarted) / FTransitionMs;
  Result:=Result * Result * (3 - 2 * Result);
end;

function TGuiDataDisplay.FormatReading(AValue: TGuiFloat): String;
begin
  Result:=FormatFloat('0.##', AValue) + FValueSuffix;
end;

procedure TGuiScalarDisplay.FinishTransition;
begin
  FMoving:=False;
end;

procedure TGuiScalarDisplay.ChangeValue(AValue: TGuiFloat);
begin
  if FInitialized AND (AValue = FValue) then Exit;
  if FInitialized AND (TransitionMs > 0) then
  begin
    FFrom:=DisplayValue;
    FStarted:=AnimationTime;
    FMoving:=True;
  end;
  FInitialized:=True;
  FValue:=AValue;
end;

function TGuiScalarDisplay.GetDisplayValue: TGuiFloat;
var T: TGuiFloat;
begin
  if NOT FMoving then Exit(FValue);
  T:=TransitionProgress(FStarted);
  if T >= 1 then FinishTransition;
  Result:=GuiInterpolate(FFrom, FValue, T);
end;

function TGuiScalarDisplay.HintAt(const APoint: TGuiPoint): String;
begin
  Result:=inherited;
  if NOT ShowDataHints OR NOT Enabled OR NOT GuiRectContains(AbsoluteBounds, APoint) then Exit;
  Result:=FormatReading(FValue);
  if Caption <> '' then Result:=Caption + '  ' + Result;
end;

end.
