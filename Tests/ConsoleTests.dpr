program ConsoleTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Clipboard, DataTestCanvas;

type
  TProbe = class
    FCommand: String;
    procedure Execute(Sender: TGuiControl; const ACommand: String);
  end;

var Clipboard: String;

procedure CopyText(const S: String);
begin
  Clipboard:=S;
end;

procedure TProbe.Execute(Sender: TGuiControl; const ACommand: String);
begin
  FCommand:=ACommand;
  if ACommand = 'close' then Sender.Free;
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  Context: TGuiContext;
  Console: TGuiConsole;
  Log: TGuiLogView;
  Canvas: TDataTestCanvas;
  Probe: TProbe;
  I: Integer;
  procedure Key(AKey: Integer; AModifiers: TGuiEventModifiers = []);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=AKey;
    E.Modifiers:=AModifiers;
    Context.ProcessEvent(E);
  end;
begin
  Context:=TGuiContext.Create;
  Canvas:=TDataTestCanvas.Create;
  Probe:=TProbe.Create;
  GuiRegisterClipboardProvider(nil, CopyText);
  try
    Context.Resize(800, 600);
    Console:=TGuiConsole.Create;
    Context.Root.Add(Console);
    Console.OnCommand:=Probe.Execute;
    Console.Commands.Add('rebuild');
    Console.Commands.Add('render');
    Console.Commands.Add('reset');
    Console.Arrange(GuiRect(0, 0, 400, 180));
    Context.SetFocus(Console.Input);
    Console.Input.Text:='r';
    Console.Input.CaretIndex:=1;
    Key(9);
    Check((Console.Input.Text = 're') AND Console.Input.Focused, 'Tab expands common prefix');
    Key(9);
    Check(NOT Console.Input.Focused, 'Ambiguous completion releases Tab');
    Context.SetFocus(Console.Input);
    Console.Input.Text:='ren';
    Console.Input.CaretIndex:=3;
    Key(9);
    Check(Console.Input.Text = 'render ', 'Unique match');
    Key(13);
    Check((Probe.FCommand = 'render') AND (Console.Input.Text = ''), 'Submit callback and clear');
    Key(13);
    Check(Console.Output.EntryCount = 1, 'Ignore empty command');
    Console.Input.Text:='draft';
    Key($40000052);
    Check(Console.Input.Text = 'render', 'Recall previous');
    Key($40000051);
    Check(Console.Input.Text = 'draft', 'Preserve draft');
    Console.HistoryLimit:=0;
    Key($40000052);
    Check(Console.Input.Text = 'draft', 'Disable history');
    Console.Enabled:=False;
    Console.Submit;
    Check(Probe.FCommand = 'render', 'Disabled console');
    Console.Enabled:=True;
    Log:=Console.Output;
    Log.ClearLog;
    Log.Capacity:=10;
    for I:=1 to 10 do Log.Append(IntToStr(I));
    Check((Log.Rows.ScrollY = Log.Rows.MaxScrollY) AND (Log.Rows.ScrollY > 0), 'Follow new rows');
    Log.Paused:=True;
    Log.Rows.SelectedIndex:=3;
    Log.Rows.ScrollY:=48;
    Log.Append('GPU idle', gllDebug);
    Check((Log.Rows.SelectedIndex = 2) AND (Log.Rows.ScrollY = 24), 'Eviction preserves viewport and selection');
    Log.CopySelected;
    Check(Clipboard = 'Info  4', 'Copy selected after wrap');
    Log.Append('GPU busy', gllWarning);
    Log.Append('GPU failed', gllError);
    Log.Append('I/O failed', gllError);
    Log.Filter:='gpu';
    Check(Log.Rows.ItemCount = 3, 'Case-insensitive filter');
    Log.MinimumLevel:=gllWarning;
    Check(Log.Rows.ItemCount = 2, 'Severity filter');
    Log.CopyVisible;
    Check((Pos('busy', Clipboard) > 0) AND (Pos('failed', Clipboard) > 0) AND (Pos('idle', Clipboard) = 0), 'Copy filtered messages');
    Context.SetFocus(Log.Rows);
    Log.Rows.SelectedIndex:=1;
    Key(Ord('c'), [gemCtrl]);
    Check(Clipboard = 'Error  GPU failed', 'Keyboard copy');
    Log.Capacity:=2;
    Check((Log.Rows.ItemCount = 1) AND (Log.EntryCount = 2), 'Resize keeps newest filtered records');
    Log.ClearLog;
    Check(Log.Rows.ItemCount = 0, 'Clear log');
    Log.Filter:='';
    Log.Paused:=False;
    Log.Append('Warning', gllWarning);
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(Console, GuiDarkTheme);
        1: GuiApplyTheme(Console, GuiReactorTheme);
        2: GuiApplyTheme(Console, GuiStudioTheme);
      end;
      Console.Arrange(GuiRect(0, 0, I * 110, I * 90));
      Console.Paint(Canvas);
      Check(Canvas.ClipDepth = 0, 'Balanced painting ' + IntToStr(I));
    end;
    Console.Input.Text:='close';
    Context.SetFocus(Console.Input);
    Key(13);
    Check(Context.FocusedControl = nil, 'Command can close its console');
  finally
    GuiRegisterClipboardProvider(nil, nil);
    Canvas.Free;
    Probe.Free;
    Context.Free;
  end;
end;

begin
  Run;
end.
