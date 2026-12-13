program NotificationTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Controls;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Send(AContext: TGuiContext; AKind: TGuiEventKind; const APoint: TGuiPoint; AKey: Integer = 0;
  AButton: TGuiMouseButton = gmbLeft; AClicks: Integer = 1);
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=AKind;
  E.Position:=APoint;
  E.KeyCode:=AKey;
  E.Delta:=GuiPoint(0, AKey);
  E.Button:=AButton;
  E.Clicks:=AClicks;
  AContext.ProcessEvent(E);
end;

type
  TTestCenter = class(TGuiNotificationCenter)
  private
    FTime, FLast: UInt64;
    function Clock: UInt64; override;
    procedure ReleaseControl(Sender: TGuiControl; const Event: TGuiEvent);
    procedure Retry(Sender: TGuiControl; AID: UInt64);
  end;

function TTestCenter.Clock: UInt64;
begin
  Result:=FTime;
end;

procedure TTestCenter.Retry(Sender: TGuiControl; AID: UInt64);
begin
  FLast:=AID;
  Post('Success', gnkSuccess, 200);
end;

procedure TTestCenter.ReleaseControl(Sender: TGuiControl; const Event: TGuiEvent);
begin
  Sender.Free;
end;

procedure Run;
var C: TGuiContext;
    N: TTestCenter;
    Target: TGuiControl;
    I: Integer;
    ID: UInt64;
    P: TGuiPoint;
    R: TGuiRect;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(500, 300);
    N:=TTestCenter.Create;
    C.Root.Add(N);
    N.OnAction:=N.Retry;
    N.DefaultTimeout:=150;
    ID:=N.Post('Failed', gnkError, 0, 'Retry');
    N.Post('Notice');
    N.FTime:=149;
    Check((N.Count = 2) AND (N.HitTest(GuiPoint(20, 50)) = nil), 'Stack leaves gaps interactive');
    N.FTime:=150;
    Check(N.Count = 1, 'Default deadline expires without focus');
    R:=N.ActionRect(0);
    P:=GuiPoint(R.Left + 10, R.Top + 10);
    Send(C, gekMouseDown, P);
    N.Post('Moved', gnkWarning, 100, 'Other');
    Send(C, gekMouseUp, P);
    Check((N.FLast = 0) AND (N.Count = 2), 'Release after reorder cannot activate another toast');
    N.FTime:=300;
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check((N.FLast = ID) AND (N.Count = 1) AND NOT N.Dismiss(ID), 'Action can post a replacement');
    N.FTime:=500;
    Check((N.Count = 0) AND (N.HitTest(P) = nil), 'Empty center passes through input');
    ID:=N.Post('Old', gnkInfo, 0);
    N.Bounds:=GuiRect(0, 0, 360, 48);
    N.Post('New', gnkInfo, 0);
    Send(C, gekKeyDown, P, $40000051);
    Send(C, gekKeyDown, P, 127);
    Check((N.Count = 1) AND NOT N.Dismiss(ID), 'Keyboard can reach and dismiss overflow');
    N.DismissAll;
    Check((N.Count = 0) AND NOT N.TabStop, 'Empty center leaves tab order');
    for I:=0 to 3 do
    begin
      case I of
        0: Target:=TGuiTimecodeEdit.Create;
        1: Target:=TGuiCurveEditor.Create;
        2: Target:=TGuiNodeEditor.Create;
      else
        Target:=TGuiNotificationCenter.Create;
        TGuiNotificationCenter(Target).Post('Dismiss me');
      end;
      C.Root.Add(Target);
      Target.OnMouseDown:=N.ReleaseControl;
      Send(C, gekMouseDown, GuiPoint(12, 12));
      Check((C.CapturedControl = nil) AND (C.Root.ChildCount = 1), 'Mouse callback may destroy control ' + IntToStr(I));
    end;
  finally
    C.Free;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
