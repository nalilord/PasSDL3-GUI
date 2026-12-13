program TimecodeTests;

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

procedure Run;
var C: TGuiContext;
    Edit: TGuiTimecodeEdit;
    I, Rate: Integer;
    S: String;
    P: TGuiPoint;
    Rejected: Boolean;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(500, 300);
    Edit:=TGuiTimecodeEdit.Create;
    C.Root.Add(Edit);
    C.UpdateLayout;
    Check(Edit.TrySetTimecode('01:02:03:04') AND (Edit.FrameNumber = 93079), '25 fps fields');
    Check(NOT Edit.TrySetTimecode('01:60:03:04') AND NOT Edit.TrySetTimecode('01:02:03:25') AND
      (Edit.FrameNumber = 93079), 'Reject invalid fields atomically');
    Edit.SetFrameRate(30000, 1001, True);
    Edit.FrameNumber:=1799;
    Check(Edit.Timecode = '00:00:59;29', 'Last label before first drop');
    P:=GuiPoint(140, 16);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Send(C, gekKeyDown, P, $40000052);
    Check((Edit.Timecode = '00:01:00;02') AND (Edit.Milliseconds = 60060), 'Stepping skips labels without dropping frames');
    Check(NOT Edit.TrySetTimecode('00:01:00;01') AND NOT Edit.TrySetTimecode('00:01:00:02'), 'Reject skipped label and wrong separator');
    Send(C, gekKeyDown, P, $40000051);
    Check(Edit.FrameNumber = 1799, 'Step backwards across minute');
    Check(Edit.TrySetTimecode('00:10:00;00') AND (Edit.FrameNumber = 17982), 'Tenth minute keeps first label');
    Edit.SetFrameRate(60000, 1001, True);
    Edit.FrameNumber:=3600;
    Check((Edit.Timecode = '00:01:00;04') AND NOT Edit.TrySetTimecode('00:01:00;03'), '59.94 skips four labels');
    Check(Edit.TrySetTimecode('01:00:00;00') AND (Edit.FrameNumber = 215784), '59.94 one hour');
    for Rate:=1 to 3 do
    begin
      case Rate of
        1: Edit.SetFrameRate(24000, 1001);
        2: Edit.SetFrameRate(30000, 1001, True);
        3: Edit.SetFrameRate(60000, 1001, True);
      end;
      for I:=0 to 40000 do
      begin
        Edit.FrameNumber:=I;
        S:=Edit.Timecode;
        Edit.Milliseconds:=Edit.Milliseconds;
        if (Edit.FrameNumber <> I) OR NOT Edit.TrySetTimecode(S) OR (Edit.FrameNumber <> I) then
          raise Exception.Create('Round trip failed at ' + S);
      end;
    end;
    Check(True, 'Fractional-rate frame, timecode and millisecond round trips across ten-minute boundaries');
    Rejected:=False;
    try
      Edit.SetFrameRate(30, 1, True);
    except
      on EArgumentException do Rejected:=True;
    end;
    Check(Rejected AND (Edit.FrameRateDenominator = 1001), 'Invalid drop-frame rate preserves configuration');
    Edit.SetFrameRate(24);
    Edit.FrameNumber:=0;
    Send(C, gekKeyDown, P, $4000004A);
    S:='01234512';
    for I:=1 to 8 do Send(C, gekKeyDown, P, Ord(S[I]));
    Check(Edit.Timecode = '01:23:45:12', 'Typing advances through four segments');
    Send(C, gekKeyDown, P, 49);
    Send(C, gekKeyDown, P, 27);
    Check(Edit.Timecode = '01:23:45:12', 'Escape cancels partial digits');
    P:=GuiPoint(60, 16);
    Send(C, gekMouseWheel, P, 1);
    Check(Edit.Timecode = '01:24:45:12', 'Wheel edits hovered segment');
    Edit.Milliseconds:=High(Int64);
    Check(Edit.Timecode = '99:59:59:23', 'Large input saturates safely');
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
