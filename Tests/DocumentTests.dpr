program DocumentTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Controls;

type
  TTimedEditor = class(TGuiCodeEditor)
  private
    FTime: UInt64;
  public
    function CaretTime: UInt64; override;
    function ShowingCaret: Boolean;
  end;

function TTimedEditor.CaretTime: UInt64;
begin
  Result:=FTime;
end;

function TTimedEditor.ShowingCaret: Boolean;
begin
  Result:=CaretVisible;
end;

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
    Editor: TTimedEditor;
    Rich: TGuiRichText;
    P: TGuiPoint;
    S: String;
    E: TGuiEvent;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(840, 620);
    Editor:=TTimedEditor.Create;
    C.Root.Add(Editor);
    Rich:=TGuiRichText.Create;
    Rich.Bounds:=GuiRect(0, 372, 500, 210);
    C.Root.Add(Rich);
    C.UpdateLayout;
    C.SetFocus(Editor);
    Check(Editor.ShowingCaret, 'Code caret starts visible');
    Editor.FTime:=Editor.CaretBlinkInterval;
    Check(NOT Editor.ShowingCaret, 'Code caret hides after a blink interval');
    Editor.CaretBlink:=False;
    Check(Editor.ShowingCaret, 'A steady caret is available');
    Editor.CaretBlink:=True;
    Editor.InsertText('abc');
    Check(Editor.ShowingCaret, 'Typing restarts the visible phase');
    Editor.FTime:=Editor.FTime + Editor.CaretBlinkInterval;
    Check(NOT Editor.ShowingCaret, 'Caret resumes blinking');
    Editor.SetSelection(0, 0);
    Check(Editor.ShowingCaret, 'Moving the caret restarts the visible phase');
    S:='begin'#10'  if A then begin'#10'    WriteLn(''end'', 42); // end'#10'  end;'#10'end.';
    Editor.LoadText(S);
    Check((Editor.Lines.Count = 5) AND (Editor.Lines[4] = 'end.'), 'Silent document load synchronises memo lines');
    P:=GuiPoint(0, 0);
    Check((Editor.TokenAt(0) = gctKeyword) AND (Editor.TokenAt(Pos('42', S) - 1) = gctNumber) AND
      (Editor.TokenAt(Pos('end', S) - 1) = gctString) AND (Editor.TokenAt(Pos('//', S)) = gctComment), 'Pascal token classification');
    Check((Editor.LineCount = 5) AND Editor.CanFold(0) AND Editor.CanFold(1), 'Nested folds skip strings and comments');
    Editor.ToggleFold(1);
    Check((Editor.VisualLineCount = 3) AND (Editor.Text = S), 'Folding retains source');
    Editor.ToggleFold(0);
    Check(Editor.VisualLineCount = 1, 'Collapse outer block');
    Editor.ToggleFold(0);
    Check(Editor.VisualLineCount = 3, 'Retain nested fold state');
    Editor.KeepFoldsOnEdit:=True;
    Editor.SetSelection(0,0);
    Editor.InsertText('// heading'#10);
    Check(Editor.IsFolded(2) AND Editor.CanUndo, 'Folds follow an unchanged block after insertion');
    Editor.Undo;
    Check(Editor.IsFolded(1) AND Editor.CanRedo, 'Undo restores the original fold location');
    Editor.KeepFoldsOnEdit:=False;
    Editor.ExpandAll;
    Check(Editor.VisualLineCount = 5, 'Expand all');
    Editor.Text:='begin';
    Editor.SetSelection(5, 5);
    Send(C, gekKeyDown, P, 13);
    Check(Editor.Text = 'begin'#10'  ', 'Autoindent after begin');
    Editor.Text:='A'#10'B';
    Editor.SelectAll;
    Send(C, gekKeyDown, P, 9);
    Check(Editor.Text = '  A'#10'  B', 'Indent selected lines');
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=9;
    E.Modifiers:=[gemShift];
    C.ProcessEvent(E);
    Check(Editor.Text = 'A'#10'B', 'Outdent selected lines');
    Editor.Undo;
    Check(Editor.Text = '  A'#10'  B', 'Undo indentation');
    Editor.Text:='  ';
    Editor.SelectAll;
    C.ProcessEvent(E);
    Check(Editor.Text = '', 'Outdent a whitespace-only line');
    Editor.Undo;
    Check(Editor.Text = '  ', 'Undo whitespace removal');
    Send(C, gekKeyDown, P, 27);
    Check(Rich.Focused, 'Escape leaves the code editor despite Tab indentation');
    Rich.AddText('Read ');
    Rich.AddSpan('more', 'bold', GuiColor(80, 160, 220), 'help');
    Rich.AddImage(GuiColorDrawable(GuiColor(12, 72, 196)), 32, 24, '[logo]');
    Rich.SetSelection(2, 9);
    Check(Rich.SelectedText = 'ad more', 'Selection crosses inline styles');
    Rich.SelectAll;
    Check(Rich.SelectedText = 'Read more[logo]', 'Copy text includes image description');
    Rich.Clear;
    Check((Rich.PlainText = '') AND (Rich.SpanCount = 0), 'Clear resets rich content');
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
