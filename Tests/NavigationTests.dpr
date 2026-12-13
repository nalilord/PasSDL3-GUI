program NavigationTests;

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
  private
    FID: String;
    FIndex: Integer;
    procedure Navigate(Sender: TGuiControl);
    procedure Execute(Sender: TGuiControl; const AID: String);
  end;

procedure TProbe.Navigate(Sender: TGuiControl);
begin
  FIndex:=TGuiBreadcrumb(Sender).SelectedIndex;
end;

procedure TProbe.Execute(Sender: TGuiControl; const AID: String);
begin
  FID:=AID;
end;

procedure TestPaletteFirstLayout;
var C: TGuiContext;
    Palette: TGuiCommandPalette;
    I: Integer;
    R: TGuiRect;
    P: TGuiPoint;
    Offset: TGuiFloat;
begin
  C:=TGuiContext.Create;
  try
    C.Resize(640, 480);
    Palette:=TGuiCommandPalette.Create;
    C.Root.Add(Palette);
    for I:=0 to 29 do Palette.AddCommand(IntToStr(I), 'Command ' + IntToStr(I));
    Palette.Bounds:=GuiRect(30, 40, 400, 180);
    Palette.StartSearch;
    Check(Palette.Results.ScrollY = 0, 'Selecting a command before layout does not invent a scroll offset');
    C.UpdateLayout;
    R:=Palette.Results.AbsoluteBounds;
    P:=GuiPoint(R.Left + 20, R.Top + Palette.Results.Padding.Top + 1);
    Check((Palette.Results.MaxScrollY > 0) AND (Palette.SelectedID = '0') AND
      (Palette.Results.ScrollY = 0) AND (Palette.Results.ItemIndexAtPoint(P) = 0), 'Populating before layout keeps the first result at the top');
    Send(C, gekMouseWheel, P, -1);
    Offset:=Palette.Results.ScrollY;
    Palette.Bounds:=GuiRect(30, 40, 420, 180);
    C.UpdateLayout;
    Check((Offset > 0) AND (Palette.Results.ScrollY = Offset), 'Layout preserves manual palette scrolling');
    Palette.StartSearch;
    Check((Palette.SelectedID = '0') AND (Palette.Results.ScrollY = 0), 'Restarting search after scrolling shows the first result');
    Palette.Bounds:=GuiRect(30, 40, 400, 0);
    C.UpdateLayout;
    for I:=0 to 8 do Palette.CommandEnabled[I]:=False;
    Palette.StartSearch;
    C.UpdateLayout;
    Palette.Bounds:=GuiRect(30, 40, 400, 180);
    C.UpdateLayout;
    Check((Palette.SelectedID = '9') AND (Palette.Results.ScrollY = 10 * Palette.Results.ItemHeight -
      (Palette.Results.Bounds.Height - Palette.Results.Padding.Top - Palette.Results.Padding.Bottom)),
      'First enabled result scrolls just into view after zero-height layout');
  finally
    C.Free;
  end;
end;

procedure Run;
var C: TGuiContext;
    H: TGuiHotkeyEdit;
    T: TGuiTagEdit;
    B: TGuiBreadcrumb;
    Palette: TGuiCommandPalette;
    Menu: TGuiMenuBar;
    Probe: TProbe;
    E: TGuiEvent;
    P: TGuiPoint;
    R: TGuiRect;
  procedure Key(K: Integer; Mods: TGuiEventModifiers = []);
  begin
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=K;
    E.Modifiers:=Mods;
    C.ProcessEvent(E);
  end;
begin
  C:=TGuiContext.Create;
  Probe:=TProbe.Create;
  try
    C.Resize(800, 640);
    Menu:=TGuiMenuBar.Create;
    Menu.AddMenu('&File').Add('Open', nil);
    C.Root.Add(Menu);
    H:=TGuiHotkeyEdit.Create;
    H.Bounds:=GuiRect(10, 40, 260, 34);
    C.Root.Add(H);
    T:=TGuiTagEdit.Create;
    T.Bounds:=GuiRect(10, 100, 440, 34);
    C.Root.Add(T);
    B:=TGuiBreadcrumb.Create;
    B.Bounds:=GuiRect(10, 170, 172, 34);
    B.OnNavigate:=Probe.Navigate;
    C.Root.Add(B);
    C.UpdateLayout;
    C.SetFocus(H);
    Key(102, [gemAlt]);
    Check(H.Focused AND (H.ShortcutText = 'Alt+F'), 'Shortcut capture precedes menu mnemonics');
    Key($40000043);
    Check(H.ShortcutText = 'F10', 'Capture F10');
    Key($400000E1, [gemShift]);
    Check(H.KeyCode = $40000043, 'Modifier alone does not replace binding');
    Key(112, [gemCtrl, gemShift]);
    Check((H.ShortcutText = 'Ctrl+Shift+P') AND (H.Modifiers = [gemShift, gemCtrl]), 'Capture modifier chord');
    Key(27);
    Check(H.KeyCode = 112, 'Escape preserves previous shortcut');
    Key(127);
    Check(H.ShortcutText = '', 'Delete clears binding');
    H.SetShortcut(65, [gemCtrl]);
    P:=GuiPoint(H.ClearRect.Left + 10, 55);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check(H.KeyCode = 0, 'Pointer clears shortcut');
    Key(9);
    Check(T.Focused, 'Tab exits shortcut capture');
    T.AddTag('Review', GuiColor(42, 100, 196));
    Check((T.TagColors[0].R = 42) AND (T.AddTag(' review ') = -1) AND (T.AddTag(' ') = -1), 'Unique non-empty coloured tags');
    T.Suggestions.Add('Music');
    T.Suggestions.Add('Mix');
    T.Text:='Mu';
    Check(T.DroppedDown, 'Tag autocomplete opens');
    Key($40000051);
    Key(13);
    Check((T.Count = 2) AND (T.Tags[1] = 'Music') AND (T.Text = ''), 'Accept suggestion as a tag');
    T.Text:='Approved';
    Key(13);
    Key($40000050);
    Key($40000050);
    Check((T.Count = 3) AND (T.SelectedIndex = 1), 'Free entry and arrow selection');
    Key(127);
    Check((T.Count = 2) AND (T.Tags[1] = 'Approved'), 'Keyboard removes selected tag');
    R:=T.TagRect(0);
    P:=GuiPoint(R.Left + R.Width - 9, R.Top + 10);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check((T.Count = 1) AND (T.Tags[0] = 'Approved'), 'Close button removes one tag');
    T.ReadOnly:=True;
    Key(8);
    Key(8);
    Check(T.Count = 1, 'Read-only tags cannot be removed');
    B.Items.Text:='Projects' + #10 + 'Documentaries' + #10 + 'Episode 1' + #10 + 'Shots';
    C.UpdateLayout;
    Check((B.HiddenCount >= 2) AND (B.Overflow.Items.Count = B.HiddenCount), 'Narrow breadcrumb overflows leading ancestors');
    C.SetFocus(B);
    Key($4000004A);
    Key($40000050);
    Check(B.Overflow.DroppedDown AND B.Overflow.Focused, 'Keyboard opens hidden ancestors');
    Key($40000051);
    Key(13);
    Check((Probe.FIndex = 0) AND (B.SelectedIndex = 0), 'Overflow chooses original ancestor index');
    B.Bounds:=GuiRect(10, 170, 650, 34);
    C.UpdateLayout;
    R:=B.ItemRect(2);
    P:=GuiPoint(R.Left + 12, R.Top + 12);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check((B.HiddenCount = 0) AND (Probe.FIndex = 2), 'Resize restores clickable segments');
    Palette:=TGuiCommandPalette.Create;
    Palette.OnExecute:=Probe.Execute;
    Palette.AddCommand('open', 'Open project', 'Ctrl+O', 'file');
    Palette.AddCommand('save', 'Save project', 'Ctrl+S');
    Palette.AddCommand('render', 'Render queue', 'Ctrl+R', 'export');
    Palette.CommandEnabled[1]:=False;
    Palette.Bounds:=GuiRect(80, 90, 490, 260);
    C.ShowModal(Palette);
    Palette.StartSearch;
    C.UpdateLayout;
    Key($40000051);
    Check(Palette.SelectedID = 'render', 'Keyboard skips unavailable commands');
    Palette.Search.Text:='FILE project';
    Check((Palette.MatchCount = 1) AND (Palette.SelectedID = 'open'), 'Command search matches multiple words and keywords');
    Palette.Search.Text:='save';
    Key(13);
    Check((Probe.FID = '') AND (C.ModalControl = Palette), 'Disabled command cannot execute');
    Palette.Search.Text:='ctrl+r';
    Key(13);
    Check((Probe.FID = 'render') AND (C.ModalControl = nil) AND B.Focused, 'Enter invokes result and restores prior focus');
    C.ShowModal(Palette);
    Palette.StartSearch;
    Palette.Search.Text:='absent';
    Check(Palette.MatchCount = 0, 'No stale results');
    Key(27);
    Check((C.ModalControl = nil) AND (Palette.Search.Text = ''), 'Escape cancels modal palette');
  finally
    C.Free;
    Probe.Free;
  end;
end;

begin
  try
    Run;
    TestPaletteFirstLayout;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
