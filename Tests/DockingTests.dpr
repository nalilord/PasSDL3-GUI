program DockingTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI;

type
  TProbe = class
    FClosed: String;
    procedure Query(Sender: TGuiControl; const AID: String; var AAllow: Boolean);
    procedure Closed(Sender: TGuiControl; const AID: String);
  end;

procedure TProbe.Query(Sender: TGuiControl; const AID: String; var AAllow: Boolean);
begin
  AAllow:=NOT TGuiDocumentTabs(Sender).Modified[AID];
end;

procedure TProbe.Closed(Sender: TGuiControl; const AID: String);
begin
  FClosed:=AID;
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

function Center(const R: TGuiRect): TGuiPoint;
begin
  Result:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
end;

procedure Run;
var
  Context: TGuiContext;
  Dock: TGuiDockSpace;
  Tabs: TGuiDocumentTabs;
  Probe: TProbe;
  Client: TGuiPanel;
  Name: TGuiEdit;
  A, B, P: TGuiPoint;
  R, Preview: TGuiRect;
  I: Integer;

  procedure Send(AKind: TGuiEventKind; const APoint: TGuiPoint; AKey: Integer = 0; AClicks: Integer = 1);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=gmbLeft;
    Event.Clicks:=AClicks;
    Event.Position:=APoint;
    Event.KeyCode:=AKey;
    if AKey = Ord('w') then Event.Modifiers:=[gemCtrl];
    Context.ProcessEvent(Event);
  end;

  procedure Click(const APoint: TGuiPoint);
  begin
    Send(gekMouseDown, APoint);
    Send(gekMouseUp, APoint);
  end;

begin
  Context:=TGuiContext.Create;
  Probe:=TProbe.Create;
  try
    Context.Resize(1100, 800);
    Dock:=TGuiDockSpace.Create;
    Context.Root.Add(Dock);
    Dock.Bounds:=GuiRect(28, 40, 805, 455);
    Client:=Dock.AddPanel('viewer', 'Preview');
    Name:=TGuiEdit.Create;
    Client.Add(Name);
    Name.Bounds:=GuiRect(12, 14, 150, 32);
    Name.Text:='Original';
    Dock.AddPanel('editor', 'Editor', 'viewer');
    Dock.AddPanel('inspector', 'Inspector', 'viewer', gdpRight, 0.3);
    Dock.Select('viewer');
    Dock.AddPanel('audio', 'Mixer', 'inspector', gdpBottom);
    Check(Dock.Panels['viewer'].Group.Active = Dock.Panels['viewer'], 'Creating a split preserves active tabs in unrelated groups');
    Dock.Select('viewer');
    Context.UpdateLayout;
    Check(Dock.Windows['viewer'].Visible AND NOT Dock.Windows['editor'].Visible AND
      (Dock.Windows['viewer'].Bounds.Width = 560) AND (Dock.Windows['audio'].Bounds.Top > Dock.Windows['inspector'].Bounds.Top),
      'DockSpace lays out tab groups and nested splits');
    Check(Context.SetFocus(Name), 'Editor can take focus in active tab');
    Click(Center(Dock.TabRect('editor')));
    Check((Dock.SelectedID = 'editor') AND NOT Dock.Windows['viewer'].Visible, 'Click switches to adjacent tab');
    Click(Center(Dock.TabRect('viewer')));
    Check((Context.FocusedControl = Name) AND (Name.Text = 'Original'), 'Returning to tab restores focused editor');
    Dock.Select('inspector');
    Context.SetFocus(Name);
    Send(gekKeyDown, Center(Name.AbsoluteBounds), Ord('w'));
    Check(NOT Dock.Panels['viewer'].Visible AND Dock.Panels['inspector'].Visible, 'Ctrl+W closes the focused group after keyboard traversal');
    Dock.Select('viewer');
    A:=Center(Dock.TabRect('viewer'));
    B:=Center(Dock.TabRect('editor'));
    B.X:=B.X + 20;
    Send(gekMouseDown, A);
    Send(gekMouseMove, B);
    Check(Dock.Dragging AND (Dock.PreviewBounds.Width > 0) AND (Dock.Panels['viewer'].Group[0].ID = 'viewer'), 'Drag shows preview before mutation');
    Send(gekKeyDown, B, 27);
    Send(gekMouseUp, B);
    Check(NOT Dock.Dragging AND (Dock.Panels['viewer'].Group[0].ID = 'viewer'), 'Escape rolls back tab drag');
    Send(gekMouseDown, A);
    Send(gekMouseMove, B);
    Send(gekMouseUp, B);
    Check((Dock.Panels['viewer'].Group[1].ID = 'viewer') AND (Context.FocusedControl = Name), 'Pointer reorder preserves editor and focus');
    Dock.SaveLayout('Editing');
    A:=Center(Dock.TabRect('editor'));
    R:=Dock.Windows['audio'].AbsoluteBounds;
    B:=GuiPoint(R.Left + R.Width - 9, R.Top + R.Height / 2);
    Send(gekMouseDown, A);
    Send(gekMouseMove, B);
    Preview:=Dock.PreviewBounds;
    Send(gekMouseUp, B);
    R:=Dock.Windows['editor'].AbsoluteBounds;
    Check((Preview.Left = R.Left) AND (Preview.Width = R.Width) AND (Preview.Height = R.Height + Dock.HeaderHeight) AND
      (Dock.Panels['editor'].Group <> Dock.Panels['audio'].Group), 'Edge drop matches exact preview coordinates');
    A:=Center(Dock.TabRect('editor'));
    B:=Center(Dock.Windows['inspector'].AbsoluteBounds);
    Send(gekMouseDown, A);
    Send(gekMouseMove, B);
    Send(gekMouseUp, B);
    Check((Dock.Panels['inspector'].Group = Dock.Panels['editor'].Group) AND NOT Dock.Windows['inspector'].Visible, 'Center drop joins target group');
    R:=Dock.Panels['viewer'].Group.Parent.Divider;
    P:=Center(R);
    P.X:=P.X + Dock.AbsoluteBounds.Left;
    P.Y:=P.Y + Dock.AbsoluteBounds.Top;
    Send(gekMouseDown, P);
    Send(gekMouseMove, GuiPoint(P.X - 100, P.Y));
    Check(Dock.Windows['viewer'].Bounds.Width < 500, 'Splitter drag updates client sizes live');
    Send(gekKeyDown, P, 27);
    Send(gekMouseUp, P);
    Check(Dock.Windows['viewer'].Bounds.Width = 560, 'Escape restores divider ratio');
    Dock.AutoHide('audio', gdpLeft);
    Check(NOT Dock.Windows['audio'].Visible AND (Dock.TabRect('audio').Width > 0), 'Auto-hide exposes an edge tab');
    Click(Center(Dock.TabRect('audio')));
    Check(Dock.Windows['audio'].Visible, 'Edge tab reveals the panel above its siblings');
    R:=Dock.TabRect('audio');
    Click(GuiPoint(R.Left + R.Width - 12, R.Top + 12));
    Check(Dock.Panels['audio'].Docked AND Dock.Windows['audio'].Visible, 'Pin restores a panel to its original group');
    Dock.Maximize('viewer');
    Check((Dock.Windows['viewer'].Bounds.Width = 805) AND NOT Dock.Windows['audio'].Visible, 'Maximize fills the workspace');
    Dock.Restore;
    Check(Dock.Windows['audio'].Visible, 'Restore reveals sibling pane');
    Dock.SaveLayout('Mix');
    Dock.RestoreLayout('Editing');
    Check((Dock.Panels['editor'].Group = Dock.Panels['viewer'].Group) AND (Dock.Windows['viewer'].ClientPanel = Client),
      'Named layout restores the original arrangement without rebuilding editors');
    Dock.RestoreLayout('Mix');
    Check(Dock.Panels['editor'].Group = Dock.Panels['inspector'].Group, 'A second layout restores a different tab group');
    A:=Center(Dock.TabRect('viewer'));
    B:=GuiPoint(924, 280);
    Send(gekMouseDown, A);
    Send(gekMouseMove, B);
    Send(gekMouseUp, B);
    Check((Dock.Panels['viewer'].Mode = gdmFloating) AND (Dock.Windows['viewer'].WindowMode = gdwmResizable) AND
      (Dock.Windows['viewer'].ClientPanel = Client), 'Tear-off floats the same editor in a resizable window');
    R:=Dock.Windows['viewer'].AbsoluteBounds;
    P:=GuiPoint(R.Left + 24, R.Top + 12);
    Send(gekMouseDown, P, 0, 2);
    Send(gekMouseUp, P);
    Check(Dock.Panels['viewer'].Docked AND (Name.Text = 'Original'), 'Double-clicking title redocks the same content');
    Dock.Windows['viewer'].Free;
    Check((Dock.Count = 3) AND NOT Assigned(Context.FocusedControl), 'Freeing a host removes its ID and focus');
    Dock.RestoreLayout('Mix');
    Check(Dock.Count = 3, 'Layout restore omits missing documents');
    Tabs:=TGuiDocumentTabs.Create;
    Context.Root.Add(Tabs);
    Tabs.Bounds:=GuiRect(20, 550, 265, 190);
    Tabs.AddDocument('first', 'Draft');
    Tabs.AddDocument('second', 'Export');
    Tabs.OnCloseQuery:=Probe.Query;
    Tabs.OnClose:=Probe.Closed;
    Tabs.Modified['second']:=True;
    Context.UpdateLayout;
    R:=Tabs.TabRect('second');
    P:=GuiPoint(R.Left + R.Width - 10, R.Top + 14);
    Click(P);
    Check(Tabs.Windows['second'].Visible AND (Probe.FClosed = ''), 'Modified document can veto close');
    Tabs.Modified['second']:=False;
    Click(P);
    Check((Probe.FClosed = 'second') AND (Tabs.SelectedID = 'first') AND NOT Tabs.Windows['second'].Visible, 'Close selects the next document');
    Tabs.Select('second');
    Tabs.RemoveDocument('first');
    Check((Tabs.Count = 1) AND (Tabs.Panels['second'].Group.Count = 1), 'Removing a tab updates the group');
    Tabs.Detach('second', GuiRect(5, 5, 180, 130));
    Context.UpdateLayout;
    R:=Tabs.Windows['second'].AbsoluteBounds;
    Send(gekMouseDown, GuiPoint(R.Left + 22, R.Top + 12));
    P:=Center(Tabs.AbsoluteBounds);
    Send(gekMouseMove, P);
    Check(Tabs.PreviewBounds.Width > 200, 'Last floating tab previews the empty workspace');
    Send(gekMouseUp, P);
    Check(Tabs.Panels['second'].Docked,
      'Last floating tab can be dropped back into an empty workspace');
    for I:=1 to 12 do Tabs.AddDocument(IntToStr(I), 'Document ' + IntToStr(I));
    Context.SetFocus(Tabs);
    Send(gekKeyDown, P, $40000050);
    Check((Tabs.SelectedID = '11') AND (Tabs.TabRect('11').Width > 0), 'Arrow navigation keeps the active tab visible on narrow strips');
    Tabs.Clear;
    Check(Tabs.Count = 0, 'Clear releases all document hosts and metadata');
  finally
    Context.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
