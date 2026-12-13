unit PasSDL3.GUI.Controls.Prompts;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Dialogs, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Progress;

type
  TGuiInputValidateEvent = procedure(Sender: TGuiControl; const AText: String; var AError: String) of object;

  TGuiMessageDialog = class(TGuiDialog)
  private
    FConfirmation: Boolean;
    procedure SetConfirmation(AValue: Boolean);
  protected
    procedure PaintMessage(ACanvas: TGuiCanvas; const ARect: TGuiRect); override;
  public
    constructor Create; override;
    procedure Close(AModalResult: TGuiModalResult = gmrClose); override;
    property Confirmation: Boolean read FConfirmation write SetConfirmation;
  end;

  TGuiInputDialog = class(TGuiDialog)
  private
    FEdit: TGuiEdit;
    FError: TGuiLabel;
    FRequired, FNumeric: Boolean;
    FMin, FMax, FNumber: Double;
    FOnValidate: TGuiInputValidateEvent;
    function GetError: String;
    procedure Submit(Sender: TGuiControl);
    procedure Edited(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure SetNumericRange(AMin, AMax: Double);
    function Validate: Boolean;
    procedure Close(AModalResult: TGuiModalResult = gmrClose); override;
    property Edit: TGuiEdit read FEdit;
    property Required: Boolean read FRequired write FRequired;
    property Numeric: Boolean read FNumeric write FNumeric;
    property Number: Double read FNumber;
    property ErrorText: String read GetError;
    property OnValidate: TGuiInputValidateEvent read FOnValidate write FOnValidate;
  end;

  TGuiProgressDialog = class(TGuiDialog)
  private
    FProgress: TGuiProgressBar;
    FCancelRequested: Boolean;
    FOnCancel: TGuiNotifyEvent;
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure Start(AIndeterminate: Boolean = False);
    procedure Report(AValue: TGuiFloat);
    procedure Finish(ASuccess: Boolean = True);
    procedure Close(AModalResult: TGuiModalResult = gmrClose); override;
    property Progress: TGuiProgressBar read FProgress;
    property CancelRequested: Boolean read FCancelRequested;
    property OnCancel: TGuiNotifyEvent read FOnCancel write FOnCancel;
  end;

implementation

type
  TPromptEdit = class(TGuiEdit)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TPromptEdit.HandleEvent(var AEvent: TGuiEvent);
begin
  { Escape first dismisses an active composition. Otherwise route it to the dialog. }
  if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) AND (AEvent.Modifiers = []) AND (CompositionText = '') then Exit;
  inherited;
end;

procedure Setup(ADialog: TGuiDialog; const ATitle: String; AHeight: Integer);
begin
  ADialog.WindowMode:=gdwmMovable;
  ADialog.Title:=ATitle;
  ADialog.TitleButtons:=[gdbClose];
  ADialog.MinWidth:=300;
  ADialog.MinHeight:=AHeight;
  ADialog.Bounds:=GuiRect(0, 0, 440, AHeight);
  ADialog.ClientPanel.ClipChildren:=True;
end;

constructor TGuiMessageDialog.Create;
begin
  inherited;
  Setup(Self, 'Information', 198);
  AddButton('OK', True, gmrOk).StyleClass:='Primary';
  AddButton('Cancel', False, gmrCancel).Visible:=False;
end;

procedure TGuiMessageDialog.SetConfirmation(AValue: Boolean);
begin
  if FConfirmation = AValue then Exit;
  FConfirmation:=AValue;
  CancelButton.Visible:=AValue;
  if AValue then
  begin
    DefaultButton.Caption:='Yes';
    CancelButton.Caption:='No';
  end
  else DefaultButton.Caption:='OK';
  InvalidateLayout;
end;

procedure TGuiMessageDialog.Close(AModalResult: TGuiModalResult);
begin
  if AModalResult IN [gmrOk, gmrYes] then
  begin
    if NOT DefaultButton.Enabled OR NOT DefaultButton.Visible then Exit;
    if FConfirmation then AModalResult:=gmrYes;
  end
  else if AModalResult IN [gmrCancel, gmrClose] then
  begin
    if FConfirmation then AModalResult:=gmrNo else AModalResult:=gmrCancel;
  end;
  inherited Close(AModalResult);
end;

procedure TGuiMessageDialog.PaintMessage(ACanvas: TGuiCanvas; const ARect: TGuiRect);
var R: TGuiRect;
    Rows: TGuiTextRows;
    I: Integer;
begin
  R:=ClientPanel.AbsoluteBounds;
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  Rows:=GuiLayoutText(ACanvas, MessageText, R.Width, True);
  ACanvas.PushClipRect(R);
  try
    R.Height:=Max(22, ACanvas.MeasureText('Ag').Height + 3);
    for I:=0 to High(Rows) do
    begin
      if I * R.Height >= ClientPanel.Bounds.Height then Break;
      DrawControlText(ACanvas, Copy(MessageText, Rows[I].StartIndex + 1, Rows[I].TextLength), R, Style.TextColor);
      R.Top:=R.Top + R.Height;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

constructor TGuiInputDialog.Create;
begin
  inherited;
  Setup(Self, 'Enter a value', 210);
  FMin:=-MaxDouble;
  FMax:=MaxDouble;
  FRequired:=True;
  FEdit:=TPromptEdit.Create;
  ClientPanel.Add(FEdit);
  FEdit.OnSubmit:=Submit;
  FEdit.OnChange:=Edited;
  FError:=TGuiLabel.Create;
  ClientPanel.Add(FError);
  FError.StyleClass:='Muted';
  AddButton('OK', True, gmrOk).StyleClass:='Primary';
  AddButton('Cancel', False, gmrCancel);
end;

procedure TGuiInputDialog.Arrange(const ABounds: TGuiRect);
var W: TGuiFloat;
begin
  inherited;
  W:=Max(0, ClientPanel.Bounds.Width);
  FEdit.Arrange(GuiRect(0, 30, W, 34));
  FError.Arrange(GuiRect(0, 68, W, 28));
end;

procedure TGuiInputDialog.Submit(Sender: TGuiControl);
begin
  ExecuteDefault;
end;

procedure TGuiInputDialog.Edited(Sender: TGuiControl);
begin
  FError.Caption:='';
end;

function TGuiInputDialog.GetError: String;
begin
  Result:=FError.Caption;
end;

procedure TGuiInputDialog.SetNumericRange(AMin, AMax: Double);
begin
  if IsNan(AMin) OR IsNan(AMax) OR IsInfinite(AMin) OR IsInfinite(AMax) OR (AMin > AMax) then
    raise ERangeError.Create('Invalid input range');
  FMin:=AMin;
  FMax:=AMax;
  FNumeric:=True;
end;

function TGuiInputDialog.Validate: Boolean;
var
  S, Error: String;
  N: Double;
  Settings: TFormatSettings;
  Guard: TGuiControlRef;
begin
  Result:=False;
  S:=Trim(FEdit.Text);
  Error:='';
  N:=0;
  if (S = '') AND (FRequired OR FNumeric) then Error:='Enter a value.'
  else if FNumeric then
  begin
    Settings:=FormatSettings;
    Settings.DecimalSeparator:='.';
    Settings.ThousandSeparator:=#0;
    if NOT TryStrToFloat(StringReplace(S, ',', '.', [rfReplaceAll]), N, Settings) OR IsNan(N) OR IsInfinite(N) then
      Error:='Enter a valid number.'
    else if (N < FMin) OR (N > FMax) then Error:=Format('Enter a value from %g to %g.', [FMin, FMax]);
  end;
  if (Error = '') AND Assigned(FOnValidate) then
  begin
    Guard:=TGuiControlRef.Create(Self);
    try
      FOnValidate(Self, FEdit.Text, Error);
      if NOT Assigned(Guard.Control) then Exit;
    finally
      Guard.Free;
    end;
  end;
  FError.Caption:=Error;
  Result:=Error = '';
  if Result then FNumber:=N
  else
  begin
    if Assigned(Context) then Context.SetFocus(FEdit);
    InvalidateDesktop;
  end;
end;

procedure TGuiInputDialog.Close(AModalResult: TGuiModalResult);
begin
  if AModalResult IN [gmrOk, gmrYes] then
  begin
    if NOT DefaultButton.Enabled OR NOT DefaultButton.Visible OR NOT Validate then Exit;
  end;
  if AModalResult = gmrClose then AModalResult:=gmrCancel;
  inherited Close(AModalResult);
end;

constructor TGuiProgressDialog.Create;
begin
  inherited;
  Setup(Self, 'Progress', 180);
  FProgress:=TGuiProgressBar.Create;
  ClientPanel.Add(FProgress);
  FProgress.ShowText:=True;
  AddButton('Cancel', False, gmrCancel);
end;

procedure TGuiProgressDialog.Arrange(const ABounds: TGuiRect);
begin
  inherited;
  FProgress.Arrange(GuiRect(0, 34, Max(0, ClientPanel.Bounds.Width), 26));
end;

procedure TGuiProgressDialog.Start(AIndeterminate: Boolean);
begin
  ModalResult:=gmrNone;
  FCancelRequested:=False;
  CancelButton.Caption:='Cancel';
  CancelButton.Enabled:=True;
  FProgress.Marquee:=AIndeterminate;
  FProgress.ShowText:=NOT AIndeterminate;
  FProgress.Value:=FProgress.MinValue;
  InvalidateDesktop;
end;

procedure TGuiProgressDialog.Report(AValue: TGuiFloat);
begin
  FProgress.Marquee:=False;
  FProgress.ShowText:=True;
  FProgress.Value:=AValue;
  InvalidateDesktop;
end;

procedure TGuiProgressDialog.Close(AModalResult: TGuiModalResult);
begin
  if NOT (AModalResult IN [gmrCancel, gmrClose]) OR FCancelRequested OR NOT CancelButton.Enabled then Exit;
  FCancelRequested:=True;
  CancelButton.Enabled:=False;
  CancelButton.Caption:='Cancelling';
  InvalidateDesktop;
  if Assigned(FOnCancel) then FOnCancel(Self);
end;

procedure TGuiProgressDialog.Finish(ASuccess: Boolean);
begin
  if ModalResult <> gmrNone then Exit;
  FProgress.Marquee:=False;
  if ASuccess AND NOT FCancelRequested then
  begin
    Report(FProgress.MaxValue);
    inherited Close(gmrOk);
  end
  else inherited Close(gmrCancel);
end;

end.
