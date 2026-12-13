program PromptTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Theme, DataTestCanvas;

type
  TProbe = class
    FCancels: Integer;
    procedure Cancel(Sender: TGuiControl);
    procedure Validate(Sender: TGuiControl; const AText: String; var AError: String);
  end;

procedure TProbe.Cancel(Sender: TGuiControl);
begin
  Inc(FCancels);
end;

procedure TProbe.Validate(Sender: TGuiControl; const AText: String; var AError: String);
begin
  if AText = 'reserved' then AError:='Choose another name';
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  Context: TGuiContext;
  Canvas: TDataTestCanvas;
  Probe: TProbe;
  Input: TGuiInputDialog;
  Msg: TGuiMessageDialog;
  Progress: TGuiProgressDialog;
  I: Integer;
  procedure Show(D: TGuiDialog);
  var Overlay: TGuiModalOverlay;
  begin
    Overlay:=TGuiModalOverlay.CreateWithDialog(D);
    Overlay.Bounds:=Context.Root.Bounds;
    Context.ShowModal(Overlay);
    Context.UpdateLayout;
    D.Activate;
  end;
  procedure Key(AKey: Integer);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=AKey;
    Context.ProcessEvent(E);
  end;
begin
  Context:=TGuiContext.Create;
  Canvas:=TDataTestCanvas.Create;
  Probe:=TProbe.Create;
  try
    Context.Resize(800, 600);
    Msg:=TGuiMessageDialog.Create;
    Show(Msg);
    Check(Msg.DefaultButton.Focused AND NOT Msg.CancelButton.Visible, 'Information default');
    Key(13);
    Check((Msg.ModalResult = gmrOk) AND (Context.ModalControl = nil), 'Default accepts and dismisses');
    Msg:=TGuiMessageDialog.Create;
    Msg.Confirmation:=True;
    Show(Msg);
    Key(27);
    Check((Msg.ModalResult = gmrNo) AND NOT Msg.Visible, 'Escape declines');
    Msg:=TGuiMessageDialog.Create;
    Msg.Confirmation:=True;
    Msg.MessageText:='Replace this version with the selected revision?' + #10 + 'Unsaved changes will be lost.';
    Show(Msg);
    Msg.DefaultButton.Enabled:=False;
    Msg.ExecuteDefault;
    Check(Msg.Visible AND (Msg.ModalResult = gmrNone), 'Disabled default cannot accept');
    Msg.DefaultButton.Enabled:=True;
    Msg.ExecuteDefault;
    Check(Msg.ModalResult = gmrYes, 'Confirmation accepts');
    Input:=TGuiInputDialog.Create;
    Show(Input);
    Context.SetFocus(Input.Edit);
    Input.OnValidate:=Probe.Validate;
    Key(13);
    Check(Input.Visible AND (Input.ErrorText <> '') AND Input.Edit.Focused, 'Required input stays focused');
    Input.Edit.Text:='reserved';
    Check(Input.ErrorText = '', 'Edit clears stale error');
    Key(13);
    Check(Input.ErrorText = 'Choose another name', 'Application validator');
    Input.Edit.Text:='valid';
    Key(13);
    Check((Input.ModalResult = gmrOk) AND NOT Input.Visible, 'Valid text');
    Input:=TGuiInputDialog.Create;
    Input.SetNumericRange(-5, 5);
    Show(Input);
    Context.SetFocus(Input.Edit);
    Input.Edit.Text:='5.01';
    Key(13);
    Check(Input.Visible AND (Input.ErrorText <> ''), 'Reject out-of-range value');
    Input.Edit.Text:='NaN';
    Key(13);
    Check(Input.Visible AND (Input.ErrorText <> ''), 'Reject nonfinite value');
    Input.Edit.Text:='-2,5';
    Key(13);
    Check((Input.Number = -2.5) AND (Input.ModalResult = gmrOk), 'Decimal comma');
    Input:=TGuiInputDialog.Create;
    Show(Input);
    Context.SetFocus(Input.Edit);
    Key(27);
    Check(Input.ModalResult = gmrCancel, 'Cancel bypasses validation');
    Progress:=TGuiProgressDialog.Create;
    Progress.OnCancel:=Probe.Cancel;
    Progress.Start(True);
    Show(Progress);
    Check(Progress.Progress.Marquee, 'Indeterminate progress');
    Progress.Report(43);
    Check(NOT Progress.Progress.Marquee AND (Progress.Progress.Value = 43), 'Switch to determinate');
    Progress.ExecuteDefault;
    Check(Progress.Visible AND NOT Progress.CancelRequested, 'No accidental completion');
    Key(27);
    Progress.Close;
    Check((Probe.FCancels = 1) AND Progress.CancelRequested AND Progress.Visible, 'Cancellation requested once');
    Progress.Finish;
    Check((Progress.ModalResult = gmrCancel) AND NOT Progress.Visible, 'Acknowledge cancel');
    Progress:=TGuiProgressDialog.Create;
    Show(Progress);
    Progress.Finish;
    Check((Progress.ModalResult = gmrOk) AND (Progress.Progress.Value = Progress.Progress.MaxValue), 'Successful finish');
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(Context.Root, GuiDarkTheme);
        1: GuiApplyTheme(Context.Root, GuiReactorTheme);
        2: GuiApplyTheme(Context.Root, GuiStudioTheme);
      end;
      Msg.Visible:=True;
      Input.Visible:=True;
      Progress.Visible:=True;
      Msg.Arrange(GuiRect(0, 0, 310 + I * 90, 210));
      Input.Arrange(GuiRect(0, 0, 310 + I * 90, 210));
      Msg.Paint(Canvas);
      Input.Paint(Canvas);
      Progress.Paint(Canvas);
      Check((Input.Edit.Bounds.Width = Input.ClientPanel.Bounds.Width) AND (Canvas.ClipDepth = 0), 'Theme and resize ' + IntToStr(I));
    end;
  finally
    Context.Free;
    Canvas.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
