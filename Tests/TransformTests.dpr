program TransformTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI, PasSDL3.GUI.Theme, DataTestCanvas;

type
  TProbe = class
    FCalls: Integer;
    procedure Changed(Sender: TGuiControl);
  end;

procedure TProbe.Changed(Sender: TGuiControl);
begin
  Inc(FCalls);
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  T: TGuiTransformEdit;
  V: TGuiVectorEdit;
  A: TGuiAngleEdit;
  P: TProbe;
  C: TDataTestCanvas;
  Failed: Boolean;
  I: Integer;
  procedure Send(AKind: TGuiEventKind; X: Integer; Key: Integer = 0);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=AKind;
    E.KeyCode:=Key;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(X, 10);
    A.HandleEvent(E);
  end;
begin
  T:=TGuiTransformEdit.Create;
  V:=TGuiVectorEdit.Create;
  P:=TProbe.Create;
  C:=TDataTestCanvas.Create;
  try
    T.Arrange(GuiRect(0, 0, 430, 120));
    V.Dimensions:=4;
    V.OnChange:=P.Changed;
    V.SetValues([1, 2, 3, 4]);
    Check((P.FCalls = 1) AND (V[3] = 4) AND (V.LastAxis = -1), 'One event per complete vector');
    V.Fields[1].DefaultValue:=5;
    V.ResetAxis(1);
    Check((V[1] = 5) AND (V[2] = 3) AND (V.LastAxis = 1), 'Reset only one component');
    V.Dimensions:=2;
    V.Dimensions:=4;
    Check(V[3] = 4, 'Temporarily hidden components retain values');
    Failed:=False;
    try
      V.SetValues([7, NaN, 0, 1]);
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (V[0] = 1), 'Reject invalid vector before changing any axis');
    V.Arrange(GuiRect(0, 0, 220, 62));
    Check((V.Fields[2].Bounds.Top > V.Fields[0].Bounds.Top) AND (V.Fields[3].Bounds.Width > 50), 'Narrow vector wraps into two rows');
    A:=T.Rotation;
    A.Value:=359;
    Send(gekMouseDown, 10);
    Send(gekMouseMove, 15);
    Check(A.Dragging AND SameValue(A.Value, 4.0), 'Angle drag wraps past 360');
    Send(gekKeyDown, 0, 27);
    Check(A.Value = 359, 'Escape restores original angle');
    A.Text:='-12.25';
    Check(A.CommitEdit AND SameValue(A.Value, 347.75), 'Typing a negative angle wraps exactly');
    A.SetRange(-180, 180);
    A.Value:=179;
    Send(gekKeyDown, 0, $40000052);
    Check(A.Value = -180, 'Keyboard wrap respects signed range');
    A.Wrap:=False;
    A.Value:=720;
    Check(A.Value = 180, 'Clamped angle mode includes endpoint');
    T.Scale.SetValues([2, 3]);
    T.OnChange:=P.Changed;
    P.FCalls:=0;
    T.Scale[0]:=4;
    Check((T.Scale[1] = 6) AND (P.FCalls = 1), 'Linked scale preserves aspect ratio with one event');
    T.LinkedScale:=False;
    T.Scale[1]:=1;
    Check(T.Scale[0] = 4, 'Unlinked scale keeps axes independent');
    T.ResetToDefault;
    Check((T.Scale[0] = 1) AND (T.Scale[1] = 1) AND (T.Rotation.Value = 0), 'Reset returns to identity');
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(T, GuiDarkTheme);
        1: GuiApplyTheme(T, GuiReactorTheme);
        2: GuiApplyTheme(T, GuiStudioTheme);
      end;
      T.Enabled:=I <> 1;
      T.Arrange(GuiRect(0, 0, I * 215, 110));
      T.Paint(C);
      Check((T.Rotation.Bounds.Width >= 0) AND (C.ClipDepth = 0), 'Theme and resize ' + IntToStr(I));
    end;
  finally
    C.Free;
    T.Free;
    V.Free;
    P.Free;
  end;
end;

begin
  Run;
end.
