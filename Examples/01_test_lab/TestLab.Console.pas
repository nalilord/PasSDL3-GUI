unit TestLab.Console;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI;

type
  TConsoleDemo = class(TGuiPanel)
  private
    FConsole: TGuiConsole;
    FLog: TGuiLogView;
    FFilter: TGuiEdit;
    FSeverity, FPause: TGuiToggleButton;
    procedure Execute(Sender: TGuiControl; const ACommand: String);
    procedure Filter(Sender: TGuiControl);
    procedure CopyRows(Sender: TGuiControl);
    procedure Feed;
  public
    constructor Create; override;
    function Exercise: Boolean;
  end;

implementation

constructor TConsoleDemo.Create;
var
  CopyButton: TGuiButton;
  procedure Place(AControl: TGuiControl; const ATitle: String; X, Y, W, H: Integer);
  begin
    Add(AControl);
    AControl.Bounds:=GuiRect(X, Y, W, H);
    AControl.Caption:=ATitle;
  end;
begin
  inherited;
  Bounds:=GuiRect(18, 622, 962, 396);
  Place(TGuiLabel.Create, 'Application console', 16, 10, 300, 30);
  Place(TGuiLabel.Create, 'Render log', 470, 10, 140, 30);
  FConsole:=TGuiConsole.Create;
  Place(FConsole, '', 16, 52, 436, 294);
  FConsole.Input.Placeholder:='Try help, render, status or clear';
  FConsole.Commands.Add('help');
  FConsole.Commands.Add('render');
  FConsole.Commands.Add('status');
  FConsole.Commands.Add('clear');
  FConsole.OnCommand:=Execute;
  FConsole.Output.Append('Timeline ready');
  Execute(nil, 'help');
  Place(TGuiLabel.Create, 'Tab completes a command. Up and Down recall history.', 16, 350, 442, 32);
  FLog:=TGuiLogView.Create;
  Place(FLog, '', 470, 52, 476, 294);
  FFilter:=TGuiEdit.Create;
  Place(FFilter, '', 470, 354, 356, 28);
  FFilter.Placeholder:='Filter messages';
  FFilter.OnChange:=Filter;
  FSeverity:=TGuiToggleButton.Create;
  Place(FSeverity, 'Warnings +', 722, 10, 122, 30);
  FSeverity.OnClick:=Filter;
  FPause:=TGuiToggleButton.Create;
  Place(FPause, 'Pause', 852, 10, 94, 30);
  FPause.OnClick:=Filter;
  CopyButton:=TGuiButton.Create;
  Place(CopyButton, 'Copy all', 834, 354, 112, 28);
  CopyButton.OnClick:=CopyRows;
  Feed;
end;

procedure TConsoleDemo.Filter(Sender: TGuiControl);
begin
  FLog.Filter:=FFilter.Text;
  if FSeverity.Checked then FLog.MinimumLevel:=gllWarning else FLog.MinimumLevel:=gllDebug;
  if Sender = FPause then FLog.Paused:=FPause.Checked;
end;

procedure TConsoleDemo.CopyRows(Sender: TGuiControl);
begin
  FLog.CopyVisible;
end;

procedure TConsoleDemo.Feed;
begin
  FLog.Append('Decoding gallery stills', gllDebug);
  FLog.Append('Building still cache');
  FLog.Append('Proxy missing for take 03', gllWarning);
  FLog.Append('Using original footage');
  FLog.Append('Timeline ready');
  FLog.Append('Audio track 2 muted', gllDebug);
  FLog.Append('Preview output disconnected', gllError);
  FLog.Append('Switching to local monitor');
  FLog.Append('Export complete');
end;

procedure TConsoleDemo.Execute(Sender: TGuiControl; const ACommand: String);
begin
  if SameText(ACommand, 'render') then
  begin
    Feed;
    FConsole.Output.Append('Simulated export complete');
  end
  else if SameText(ACommand, 'status') then FConsole.Output.Append('Preview ready at 1920 x 1080')
  else if SameText(ACommand, 'help') then FConsole.Output.Append('Commands    help    render    status    clear')
  else if SameText(ACommand, 'clear') then FConsole.Output.ClearLog
  else FConsole.Output.Append('Unknown command', gllWarning);
end;

function TConsoleDemo.Exercise: Boolean;
begin
  FConsole.Output.ClearLog;
  FConsole.Output.Append('Timeline ready');
  Execute(nil, 'help');
  FConsole.Input.Text:='sta';
  FConsole.Input.CaretIndex:=3;
  Result:=FConsole.CompleteCommand AND (FConsole.Input.Text = 'status ');
  FConsole.Submit;
  FLog.MinimumLevel:=gllWarning;
  FLog.Filter:='proxy';
  Result:=Result AND (FLog.Rows.ItemCount = 1);
  FLog.Filter:='';
  FLog.MinimumLevel:=gllDebug;
end;

end.
