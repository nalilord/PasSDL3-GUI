program MarkdownTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Clipboard, DataTestCanvas;

type
  TCanvas = class(TDataTestCanvas)
  public
    FKeywordColor, FCommentColor, FPlainColor: TGuiColor;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign); override;
    function MeasureText(const AText: String): TGuiSize; override;
  end;

  TListener = class
    FLink: String;
    FCount: Integer;
    FMarkdown: TGuiMarkdown;
    function Resolve(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
    procedure Follow(Sender: TGuiControl; const ATarget: String);
    procedure Changed(Sender: TGuiControl);
  end;

var ClipboardText: String;

procedure CopyText(const S: String);
begin
  ClipboardText:=S;
end;

procedure TCanvas.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
begin
  if AText = 'begin' then FKeywordColor:=AColor;
  if AText = 'end}' then FCommentColor:=AColor;
  if AText = 'plain' then FPlainColor:=AColor;
end;

function TCanvas.MeasureText(const AText: String): TGuiSize;
begin
  Result:=GuiSize(8 * Length(AText), 16);
end;

procedure TListener.Follow(Sender: TGuiControl; const ATarget: String);
begin
  FLink:=ATarget;
end;

function TListener.Resolve(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String;
begin
  Result:=AFamily;
  FreeAndNil(FMarkdown);
end;

procedure TListener.Changed(Sender: TGuiControl);
begin
  Inc(FCount);
  if TGuiMarkdown(Sender).ElementCount < 1 then raise Exception.Create('Parser was not refreshed before OnChange');
end;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var M: TGuiMarkdown;
    C: TCanvas;
    Listener: TListener;
    B: TGuiRect;
    S: String;
    E: TGuiEvent;
    I: Integer;
  procedure Key(ACode: Integer; AModifiers: TGuiEventModifiers = []);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=ACode;
    E.Modifiers:=AModifiers;
    M.HandleEvent(E);
  end;
  procedure Click(const R: TGuiRect);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(R.Left + 2, R.Top + 8);
    M.HandleEvent(E);
    E.Kind:=gekMouseUp;
    M.HandleEvent(E);
  end;
begin
  GuiRegisterClipboardProvider(nil, CopyText);
  M:=TGuiMarkdown.Create;
  C:=TCanvas.Create;
  Listener:=TListener.Create;
  try
    M.OnLink:=Listener.Follow;
    M.OnChange:=Listener.Changed;
    M.LoadText('# **Title**'#13#10'> quote'#10'1. item'#10'  - nest'#10'- [x] done'#10'---'#10 +
      '```pascal'#10'**literal**'#10'```'#10'    more'#10'Heading'#10'===');
    Check((M.Mode = gmmText) AND M.ReadOnly AND NOT M.WantsTextInput AND (Listener.FCount = 0), 'Silent load and default viewer');
    Check((M.ElementCount = 9) AND (M.Elements[0].Level = 1) AND (M.Elements[1].Kind = gmkQuote) AND
      (M.Elements[2].Kind = gmkList) AND (M.Elements[3].Level = 2) AND (M.Elements[4].Kind = gmkTask) AND
      (M.Elements[5].Kind = gmkRule) AND (M.Elements[8].Kind = gmkHeading), 'Block types and nesting');
    Check((M.Elements[6].Language = 'pascal') AND (M.Elements[7].Kind = gmkCode) AND (Pos('**literal**'#10'more', M.PlainText) > 0),
      'Code stays literal');
    M.LoadText('***Both***, ~~gone~~ ==note== `*raw*` &amp; \* <b>safe</b>');
    Check((M.PlainText = 'Both, gone note *raw* & * <b>safe</b>') AND (M.Runs[0].Styles = [gmsBold, gmsItalic]), 'Inline formatting and inert HTML');
    M.Options:=M.Options - [gmoStrike, gmoHighlight];
    Check(Pos('~~gone~~ ==note==', M.PlainText) > 0, 'Options reparse without source changes');
    M.LoadText('| Name | Value |'#10'| :--- | ---: |'#10'| **a** | b\|c |');
    Check((M.Elements[0].Alignment = 'LR') AND (M.PlainText = 'Name'#9'Value'#10'a'#9'b|c'), 'Table alignment and escaped pipes');
    M.Paint(C);
    Check((C.ClipDepth = 0) AND (M.RunRect(1).Left > M.RunRect(0).Left + 100), 'Measured table cells and balanced clips');
    M.LoadText('[go][ref] and <https://test> https://test/a.'#10#10'[ref]: path(one) "title"');
    M.Paint(C);
    B:=M.RunRect(0);
    Click(B);
    Check((Listener.FLink = 'path(one)') AND (M.Runs[2].Target = 'https://test') AND
      (M.Runs[4].Target = 'https://test/a'), 'Reference, angle and bare links');
    Listener.FLink:='';
    M.Mode:=gmmStatic;
    Click(B);
    Key(65, [gemCtrl]);
    Check((Listener.FLink = '') AND NOT M.HasSelection AND NOT M.CanFocus, 'Static rendering ignores input');
    M.Mode:=gmmElement;
    M.LoadText('First'#10'## Next');
    M.Paint(C);
    Click(M.ElementRect(0));
    Key($40000051);
    Check((M.SelectedElement = 1) AND (M.SelectedText = 'Next'), 'Element navigation selects the rendered block');
    M.Mode:=gmmText;
    M.LoadText('one **two** three');
    M.SetPlainSelection(2, 9);
    Key(67, [gemCtrl]);
    Check((ClipboardText = 'e two t') AND NOT M.InsertText('no'), 'Rendered copy across delimiters and read-only input');
    M.Mode:=gmmVisual;
    M.SetPlainSelection(4, 7);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextInput;
    E.Text:='next';
    M.HandleEvent(E);
    Check((M.Text = 'one **next** three') AND (Listener.FCount = 1) AND M.WantsTextInput, 'Visual typing keeps bold delimiters');
    M.Undo;
    Check((M.Text = 'one **two** three') AND (M.SelectedText = 'two'), 'Undo restores selected label');
    Key(8);
    Check(M.Text = 'one  three', 'Deleting an entire styled run leaves no markers');
    M.Undo;
    M.SetPlainSelection(5, 9);
    Key(127);
    Check(M.Text = 'one **t**hree', 'Deleting from inside a style closes its remaining text');
    M.LoadText('plain');
    M.SelectAll;
    Key(66, [gemCtrl]);
    Check((M.Text = '**plain**') AND (M.SelectedText = 'plain'), 'Bold shortcut keeps selection');
    Key(66, [gemCtrl]);
    Check(M.Text = 'plain', 'Remove bold');
    M.Mode:=gmmSource;
    M.SelectAll;
    M.InsertText('- [ ] ship');
    Check((M.PlainText = '[ ] ship') AND M.CanUndo, 'Source edits refresh preview');
    M.Mode:=gmmVisual;
    M.Paint(C);
    Click(M.RunRect(0));
    Check(M.Text = '- [x] ship', 'Task click updates source');
    M.Undo;
    M.Undo;
    Check(M.Text = 'plain', 'History survives mode changes');
    M.LoadText('![sample](local)');
    M.RegisterImage('local', GuiColorDrawable(GuiColor(12, 72, 196)), 90, 45);
    M.Paint(C);
    Check((M.PlainText = 'sample') AND (M.RunRect(0).Height = 45), 'Local image sizing and alternative text');
    M.LoadText('![one](local) ![two](local)');
    M.Bounds:=GuiRect(0, 0, 184, 180);
    M.Paint(C);
    B:=M.RunRect(2);
    Check((B.Top = M.RunRect(0).Top) AND (B.Width < 90) AND (B.Width = 2 * B.Height) AND
      (B.Left + B.Width <= M.ElementRect(0).Left + M.ElementRect(0).Width + 0.01), 'A photo pair scales together and keeps its aspect ratio');
    M.Bounds:=GuiRect(0, 0, 500, 300);
    M.LoadText('a'#10'![sample](local)'#10#10'## Next');
    M.Paint(C);
    M.SetPlainSelection(0, 0);
    Key($40000051);
    Check(M.CaretIndex = M.Elements[1].Start, 'Move down to a centered image');
    Key($40000051);
    Check(M.CaretIndex = M.Elements[2].Start, 'Move down from an image to a compact blank line');
    Key($40000051);
    Check(M.CaretIndex = M.Elements[3].ContentStart, 'Move down to a heading across its top margin');
    Key($40000052);
    Check(M.CaretIndex = M.Elements[2].Start, 'Move up to the blank line');
    M.ClearImages;
    M.LoadText('a `two words` b');
    M.Paint(C);
    B:=M.RunRect(1);
    Check((B.Width = 72) AND (M.RunRect(2).Left > B.Left + B.Width), 'Inline code shares one padded background across words');
    Click(B);
    M.InsertText('x');
    Check(M.Text = 'a `xtwo words` b', 'Hit testing respects inline code padding');
    M.LoadText('~~~pascal'#10'begin'#10'{open'#10'end}'#10'~~~'#10'~~~text'#10'plain'#10'~~~');
    M.Paint(C);
    Check((C.FKeywordColor.A > 0) AND (C.FCommentColor.A > 0) AND (C.FKeywordColor.R <> C.FPlainColor.R) AND
      (C.FKeywordColor.R <> C.FCommentColor.R), 'Pascal highlighting preserves multiline comments and leaves text fences plain');
    Check((C.ClipDepth = 0) AND (M.RunRect(0).Top > M.ElementRect(0).Top + M.LineHeight) AND
      (M.RunRect(1).Top - M.RunRect(0).Top < M.ElementRect(0).Height), 'A fenced block reserves space for one language label');
    S:='abc';
    for I:=1 to 12 do S:=S + #10 + 'a long line of words';
    M.LoadText(S);
    M.Bounds:=GuiRect(0, 0, 100, 80);
    M.Paint(C);
    M.ScrollY:=100000;
    Check((M.MaxScrollY > 0) AND (M.ScrollY = M.MaxScrollY) AND (M.ElementRect(0).Top < 0), 'Wrap and scrolling');
    M.LoadText('**e&#769;**');
    M.SetPlainSelection(Length(M.PlainText), Length(M.PlainText));
    Key(8);
    Check(M.Text = '', 'Delete a composed grapheme and its hidden syntax');
    M.LoadText('**word**'#10'line');
    M.Mode:=gmmElement;
    M.SelectElement(0);
    Check(M.SelectedText = 'word', 'Trailing syntax excludes the next line break');
    M.Mode:=gmmVisual;
    M.SetPlainSelection(5, 5);
    Key(8);
    Check(M.Text = '**word**line', 'Join lines without losing closing markers');
    M.LoadText('**bold**');
    M.SetPlainSelection(4, 4);
    M.InsertText(' ');
    Check(M.Text = '**bold** ', 'Space after emphasis leaves valid syntax');
    M.SetPlainSelection(2, 2);
    Key(13);
    Check((M.Text = '**bo**'#10'**ld** ') AND (M.PlainText = 'bo'#10'ld '), 'Enter preserves both halves of a styled run');
    M.LoadText('![sample](local)');
    M.SetPlainSelection(6, 6);
    Key(8);
    Check(M.Text = '', 'Image is an atomic editing unit');
    M.LoadText('plain');
    M.SelectAll;
    Check(M.SetLink('local') AND (M.Text = '[plain](local)'), 'Add a link');
    Check(M.SetLink('new') AND (M.Text = '[plain](new)'), 'Change target');
    Check(M.SetLink('') AND (M.Text = 'plain'), 'Remove a link');
    Key(50, [gemCtrl]);
    Check((M.Text = '## plain') AND (M.Elements[0].Level = 2), 'Heading shortcut');
    Check(M.FormatBlock(gmkTask) AND (M.Text = '- [ ] plain'), 'Convert heading to task');
    M.SetSelection(Length(M.Text), Length(M.Text));
    Key(13);
    Check(M.Text = '- [ ] plain'#10'- [ ] ', 'Continue a task on Enter');
    Key(13);
    Check(M.Text = '- [ ] plain'#10, 'Leave an empty task');
    M.LoadText('note[^1]'#10'[^1]: Read **this**');
    Check((M.PlainText = 'note[1]'#10'[1] Read this') AND (M.Runs[1].Target = M.Elements[1].ID), 'Footnote reference and definition');
    M.LoadText('**unfinished [link](oops');
    Check(M.PlainText = M.Text, 'Incomplete syntax stays visible');
    Listener.FMarkdown:=TGuiMarkdown.Create;
    Listener.FMarkdown.LoadText('# Title');
    Listener.FMarkdown.OnResolveFont:=Listener.Resolve;
    Listener.FMarkdown.Paint(C);
    Check((Listener.FMarkdown = nil) AND (C.ClipDepth = 0), 'Font resolver can remove the view during layout');
  finally
    M.Free;
    C.Free;
    Listener.Free;
    GuiRegisterClipboardProvider(nil, nil);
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
