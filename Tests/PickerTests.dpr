program PickerTests;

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
  TProbe = class
    function Resolve(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
  end;

function TProbe.Resolve(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
begin
  Result:=AFamily + IntToStr(ASize);
  if ABold then Result:=Result + 'B';
  if AItalic then Result:=Result + 'I';
end;

procedure Run;
var C: TGuiContext;
    Cal: TGuiCalendar;
    Picker: TGuiDatePicker;
    Clock: TGuiTimePicker;
    Fonts: TGuiFontPicker;
    Probe: TProbe;
    D: TDateTime;
    P: TGuiPoint;
    procedure Click(R: TGuiRect);
    begin
      P:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
      Send(C, gekMouseDown, P);
      Send(C, gekMouseUp, P);
    end;
begin
  C:=TGuiContext.Create;
  Probe:=TProbe.Create;
  try
    C.Resize(850, 600);
    Cal:=TGuiCalendar.Create;
    C.Root.Add(Cal);
    Picker:=TGuiDatePicker.Create;
    Picker.Bounds:=GuiRect(550, 540, 272, 32);
    C.Root.Add(Picker);
    Clock:=TGuiTimePicker.Create;
    Clock.Bounds:=GuiRect(0, 320, 186, 36);
    C.Root.Add(Clock);
    Fonts:=TGuiFontPicker.Create;
    Fonts.Bounds:=GuiRect(400, 24, 430, 180);
    Fonts.OnResolveFont:=Probe.Resolve;
    Fonts.AddFamily('body');
    Fonts.AddFamily('mono');
    C.Root.Add(Fonts);
    C.UpdateLayout;
    D:=EncodeDate(2024, 2, 29);
    Cal.SelectedDate:=EncodeDate(1, 1, 1);
    Cal.MoveMonth(-1);
    Check(Cal.CursorDate = EncodeDate(1, 1, 1), 'Stop at first representable month');
    Cal.SelectedDate:=EncodeDate(9999, 12, 31);
    Cal.MoveMonth(1);
    Check(Cal.CursorDate = EncodeDate(9999, 12, 31), 'Stop at last representable month');
    Cal.SetLimits(D - 40, D + 20);
    Cal.SelectedDate:=D;
    Cal.RangeMode:=True;
    Cal.DisableDate(D - 2);
    Check(NOT Cal.TrySelect(D - 3, D) AND NOT Cal.TrySelect(D, D + 21), 'Range respects disabled interior dates and limits');
    Click(Cal.DayRect(D));
    Click(Cal.DayRect(D - 1));
    Check((Cal.SelectedDate = D - 1) AND (Cal.EndDate = D), 'Reverse range ending on leap day');
    Cal.MoveMonth(-1);
    Check(Cal.CursorDate = EncodeDate(2024, 1, 28), 'Month navigation');
    Cal.DisableDate(D - 2, False);
    Check(Cal.TrySelect(D - 2, D), 'Re-enable blocked date');
    Picker.Text:='2023-02-29';
    Check(NOT Picker.Commit, 'Reject invalid leap year');
    Picker.Text:='2024-02-29';
    Check(Picker.Commit AND (Picker.SelectedDate = D), 'Commit valid ISO date');
    Picker.Calendar.DisableDate(D + 1);
    Picker.Calendar.RangeMode:=True;
    Picker.Text:='2024-02-29 .. 2024-03-02';
    Check(NOT Picker.Commit, 'Typed range observes disabled dates');
    Picker.SelectedDate:=D;
    Check(Picker.Text = '2024-02-29', 'Rebinding the date discards an invalid draft');
    Picker.DroppedDown:=True;
    Check(Picker.DroppedDown AND (Picker.PopupBounds.Top < Picker.Bounds.Top), 'Popup opens above bottom edge');
    Click(Picker.Calendar.DayRect(D - 3));
    Check(Picker.DroppedDown AND Picker.Calendar.RangePending, 'Popup keeps pending range');
    Click(Picker.Calendar.DayRect(D));
    Check(NOT Picker.DroppedDown AND (Picker.Text = '2024-02-26 .. 2024-02-29'), 'Popup commits inclusive range');
    Send(C, gekKeyDown, P, $4000003D);
    Send(C, gekKeyDown, P, 27);
    Check(NOT Picker.DroppedDown, 'Escape closes popup');
    Check(Clock.TrySetTime('23:59:59') AND NOT Clock.TrySetTime('24:00:00'), 'Strict time parsing');
    Click(Clock.PartRect(gtpSecond));
    Send(C, gekKeyDown, P, $40000052);
    Check(Clock.TimeText = '00:00:00', 'Second step wraps at midnight');
    Clock.ActivePart:=gtpHour;
    Send(C, gekKeyDown, P, 49);
    Send(C, gekKeyDown, P, 55);
    Check((Clock.TimeText = '17:00:00') AND (Clock.ActivePart = gtpMinute), 'Two digits advance time field');
    Fonts.SelectFont('mono', 22, True, True);
    Check((Fonts.PreviewFont = 'mono22BI') AND (Fonts.PointSize = 22), 'Preview resolves family, size and style');
    Fonts.SizeEdit.Value:=25;
    Fonts.StyleButtons.Selected[0]:=False;
    Check(Fonts.PreviewFont = 'mono25I', 'Live font preview');
  finally
    C.Free;
    Probe.Free;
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
