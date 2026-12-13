unit TestLab.Prompts;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI;

function CreateLabPrompt(AKind: Integer): TGuiDialog;
procedure UpdateLabProgress(ADialog: TGuiProgressDialog; AElapsed: UInt64);

implementation

function CreateLabPrompt(AKind: Integer): TGuiDialog;
var Input: TGuiInputDialog;
    Msg: TGuiMessageDialog;
    Job: TGuiProgressDialog;
begin
  case AKind of
    82, 83:
    begin
      Input:=TGuiInputDialog.Create;
      if AKind = 82 then
      begin
        Input.Title:='Rename timeline';
        Input.MessageText:='Timeline name';
        Input.Edit.Text:='Opening sequence';
        Input.Edit.SelectAll;
      end
      else
      begin
        Input.Title:='Playback rate';
        Input.MessageText:='Speed in percent (25 to 400)';
        Input.SetNumericRange(25, 400);
        Input.Edit.Text:='100';
        Input.Edit.SelectAll;
      end;
      Result:=Input;
    end;
    84:
    begin
      Job:=TGuiProgressDialog.Create;
      Job.Title:='Export preview';
      Job.MessageText:='Preparing frames...';
      Job.Start(True);
      Result:=Job;
    end;
    else
    begin
      Msg:=TGuiMessageDialog.Create;
      Msg.Confirmation:=AKind = 81;
      if Msg.Confirmation then
      begin
        Msg.Title:='Replace preview?';
        Msg.MessageText:='A preview already exists for this timeline. Replace it with the current edit?';
      end
      else
      begin
        Msg.Title:='Preview ready';
        Msg.MessageText:='The preview is ready for playback.';
      end;
      Result:=Msg;
    end;
  end;
end;

procedure UpdateLabProgress(ADialog: TGuiProgressDialog; AElapsed: UInt64);
begin
  if ADialog.CancelRequested OR (AElapsed >= 6500) then ADialog.Finish
  else if AElapsed >= 1500 then
  begin
    ADialog.MessageText:='Rendering frames...';
    ADialog.Report((AElapsed - 1500) / 50);
  end;
end;

end.
