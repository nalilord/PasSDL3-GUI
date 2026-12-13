program DockLayoutTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Docking.Model, PasSDL3.GUI.Docking.Workspaces;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

function SameBounds(const A, B: TGuiRect): Boolean;
begin
  Result:=(Abs(A.Left - B.Left) < 0.001) AND (Abs(A.Top - B.Top) < 0.001) AND
    (Abs(A.Width - B.Width) < 0.001) AND (Abs(A.Height - B.Height) < 0.001);
end;

procedure TestLayout;
var
  Layout, CopyLayout: TGuiDockLayout;
  Viewer, Editor, Inspector, Mixer: TGuiDockPanel;
  Root, Group: TGuiDockNode;
  Workspace, Before, Preview: TGuiRect;
  Failed: Boolean;
begin
  Workspace:=GuiRect(10, 20, 1005, 605);
  Layout:=TGuiDockLayout.Create;
  try
    Viewer:=Layout.Add('viewer');
    Editor:=Layout.Add('editor');
    Inspector:=Layout.Add('inspector', Viewer, gdpRight, 0.3);
    Mixer:=Layout.Add('mixer', Inspector, gdpBottom, 0.4);
    Layout.Arrange(Workspace);
    Root:=Layout.Root;
    Group:=Viewer.Group;
    Check((Layout.Count = 4) AND (Layout.Find('viewer') = Viewer) AND (Layout.Find('missing') = nil) AND
      (Editor.Group = Group) AND (Group.Active = Editor), 'Stable panel keys and tab selection survive a nested split');
    Check((Root.Orientation = goHorizontal) AND (Root.Second.Orientation = goVertical) AND
      SameBounds(Group.Bounds, GuiRect(10, 20, 700, 605)) AND SameBounds(Inspector.Group.Bounds, GuiRect(715, 20, 300, 360)) AND
      SameBounds(Mixer.Group.Bounds, GuiRect(715, 385, 300, 240)), 'Horizontal and vertical splits partition the client with fixed gutters');
    Check((Root.GroupAt(GuiPoint(740, 410)) = Mixer.Group) AND (Root.DividerAt(GuiPoint(712, 370)) = Root) AND
      (Root.DividerAt(GuiPoint(730, 383)) = Root.Second) AND (Root.GroupAt(GuiPoint(712, 20)) = nil), 'Headers and splitters have disjoint targets');
    Layout.Reorder(Editor, 0);
    Check((Group[0] = Editor) AND (Group.Active = Editor), 'Reordering keeps the selected panel identity');
    Layout.SetVisible(Editor, False);
    Check((Group.Active = Viewer) AND (Group.Count = 2), 'Hiding the selected tab chooses a sibling');
    Layout.SetVisible(Editor, True);
    Layout.Maximize(Mixer);
    Layout.Arrange(Workspace);
    Check(SameBounds(Mixer.Group.Bounds, Workspace) AND NOT Group.Occupied AND NOT Inspector.Group.Occupied AND
      (Root.Divider.Width = 0), 'Maximization temporarily suppresses sibling groups');
    Layout.Maximize(nil);
    Layout.Arrange(Workspace);
    Check((Group.Active = Editor) AND (Mixer.Group.Bounds.Height = 240), 'Restore preserves the original tab and ratios');
    Layout.AutoHide(Mixer, gdpBottom);
    Layout.Arrange(Workspace);
    Check((Mixer.Mode = gdmAutoHide) AND (Mixer.AutoHideEdge = gdpBottom) AND (Inspector.Group.Bounds.Height = 605),
      'Auto-hidden pane gives its space to its sibling');
    Layout.Float(Inspector, GuiRect(-832, 110, 340, 220), True);
    Layout.Arrange(Workspace);
    Check((Inspector.Mode = gdmDesktop) AND (Inspector.FloatingBounds.Left = -832) AND SameBounds(Group.Bounds, Workspace),
      'Detached monitor coordinates retain their sign and empty branches collapse');
    Layout.Pin(Inspector);
    Layout.Pin(Mixer);
    Layout.Arrange(Workspace);
    Check(Inspector.Group.Bounds.Height = 360, 'Pinning restores the original split');
    Inspector.Minimum:=GuiSize(260, 100);
    Layout.ResizeSplit(Root, 0.96);
    Layout.Arrange(Workspace);
    Check((Inspector.Group.Bounds.Width = 260) AND (Group.Bounds.Width = 740), 'Splitter respects largest nested client minimum');
    Layout.Arrange(GuiRect(0, 0, 94, 19));
    Check((Group.Bounds.Width >= 0) AND (Mixer.Group.Bounds.Height >= 0) AND
      (Abs(Group.Bounds.Width + Root.Divider.Width + Mixer.Group.Bounds.Width - 94) < 0.001),
      'Undersized hosts keep nonnegative disjoint bounds');
    Check(NOT Layout.Preview(Editor, Inspector, gdpLeft, 0.5, Preview), 'Drop preview rejects a split below required minimum');
    Layout.ResizeSplit(Root, 0.7);
    Layout.Arrange(Workspace);
    Before:=Inspector.Group.Bounds;
    Check(Layout.Preview(Mixer, Inspector, gdpLeft, 0.35, Preview) AND SameBounds(Inspector.Group.Bounds, Before) AND
      (Layout.Root = Root) AND (Mixer.Group.Parent = Root.Second), 'Trial move leaves live node references and bounds untouched');
    Layout.Dock(Mixer, Inspector, gdpLeft, 0.35);
    Layout.Arrange(Workspace);
    Check(SameBounds(Preview, Mixer.Group.Bounds) AND (Preview.Height = Workspace.Height), 'Preview includes the collapsed source branch');
    Check(NOT Layout.Preview(Mixer, Mixer, gdpTop, 0.5, Preview), 'No empty split beside a single tab');
    Check(Layout.Preview(Editor, Editor, gdpBottom, 0.25, Preview), 'A selected tab can split away from siblings in the same group');
    Layout.Dock(Editor, Viewer, gdpBottom, 0.25);
    Layout.Arrange(Workspace);
    Check(SameBounds(Editor.Group.Bounds, Preview) AND (Group.Active = Viewer), 'Same-group drop reproduces preview');
    Layout.Dock(Editor, Mixer, gdpCenter, 0.5, 0);
    Layout.Arrange(Workspace);
    Check((Editor.Group = Mixer.Group) AND (Mixer.Group[0] = Editor) AND (Mixer.Group.Active = Editor) AND
      (Viewer.Group.Parent = Layout.Root), 'Moving across groups removes the empty split and inserts at the requested tab index');
    Failed:=False;
    try
      Layout.Add('viewer');
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (Layout.Count = 4), 'Duplicate IDs rejected before mutation');
    Failed:=False;
    try
      Layout.Dock(Editor, Viewer, gdpTop, NaN);
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (Editor.Group = Mixer.Group), 'Invalid split ratio preserves the previous layout');
    CopyLayout:=Layout.Clone;
    try
      CopyLayout.Remove(CopyLayout.Find('viewer'));
      Check((CopyLayout.Count = 3) AND (Layout.Count = 4) AND (Layout.Find('viewer') = Viewer), 'Clones own independent panels and trees');
    finally
      CopyLayout.Free;
    end;
    Layout.Remove(Editor);
    Layout.Remove(Mixer);
    Layout.Remove(Inspector);
    Layout.Remove(Viewer);
    Layout.Arrange(Workspace);
    Check((Layout.Count = 0) AND Layout.Root.Leaf AND NOT Layout.Root.Occupied, 'Removing all tabs leaves an empty reusable root');
  finally
    Layout.Free;
  end;
end;

procedure TestWorkspaces;
var
  Store, Reloaded: TGuiDockWorkspaces;
  Model, Restored: TGuiDockLayout;
  Viewer, Editor, Mixer, Inspector: TGuiDockPanel;
  Buffer: TMemoryStream;
  I, Before: Integer;
  Failed: Boolean;
  Saved: TBytes;
begin
  Store:=TGuiDockWorkspaces.Create;
  Reloaded:=TGuiDockWorkspaces.Create;
  Model:=TGuiDockLayout.Create;
  Buffer:=TMemoryStream.Create;
  try
    Viewer:=Model.Add('viewer');
    Editor:=Model.Add('editor');
    Inspector:=Model.Add('inspector', Editor, gdpRight, 0.25);
    Mixer:=Model.Add('mixer', Inspector, gdpBottom, 0.35);
    Model.Reorder(Editor, 0);
    Model.Select(Viewer);
    Store.Save('Editing', Model);
    Model.SetVisible(Editor, False);
    Model.Float(Mixer, GuiRect(-800, -70, 530, 400), True);
    Mixer.DisplayScale:=1.5;
    Model.AutoHide(Inspector, gdpRight);
    Store.Save('Mix', Model);
    Model.Maximize(Viewer);
    Store.Save('Mix', Model);
    Store.SaveToStream(Buffer);
    if (ParamCount = 2) AND (ParamStr(1) = '-write') then Store.SaveToFile(ParamStr(2));
    Model.Add('extra', Viewer);
    Check(NOT Assigned(Model.Maximized), 'Adding a document leaves maximized mode before selecting the new tab');
    FreeAndNil(Store);
    FreeAndNil(Model);
    Buffer.Position:=0;
    if (ParamCount = 2) AND (ParamStr(1) = '-read') then Reloaded.LoadFromFile(ParamStr(2))
    else Reloaded.LoadFromStream(Buffer);
    Check((Reloaded.Count = 2) AND (Reloaded.Names[1] = 'Mix'), 'Reopening saved workspaces preserves names and replacements');
    Restored:=Reloaded.Restore('Editing', nil);
    try
      Viewer:=Restored.Find('viewer');
      Check((Restored.Count = 4) AND (Viewer.Group.Active = Viewer) AND (Viewer.Group[0].ID = 'editor') AND
        (Restored.Root.Ratio = 0.75) AND (Abs(Restored.Root.Second.Ratio - 0.65) < 0.00001) AND
        Restored.Find('mixer').Docked, 'Nested ratios, tab order and selection survive a restart');
    finally
      Restored.Free;
    end;
    Restored:=Reloaded.Restore('Mix', nil);
    try
      Mixer:=Restored.Find('mixer');
      Inspector:=Restored.Find('inspector');
      Check((Mixer.Mode = gdmDesktop) AND (Mixer.DisplayScale = 1.5) AND (Mixer.FloatingBounds.Left = -800) AND
        (Inspector.Mode = gdmAutoHide) AND (Inspector.AutoHideEdge = gdpRight) AND NOT Restored.Find('editor').Visible AND
        (Restored.Maximized = Restored.Find('viewer')), 'Floating bounds, scale, auto-hide, visibility and maximize round-trip independently');
    finally
      Restored.Free;
    end;
    Model:=TGuiDockLayout.Create;
    Model.Add('viewer').Minimum:=GuiSize(224, 120);
    Model.Add('inspector');
    Model.Add('new plugin');
    Restored:=Reloaded.Restore('Editing', Model);
    try
      Check((Restored.Count = 3) AND NOT Assigned(Restored.Find('mixer')) AND (Restored.Find('viewer').Minimum.Width = 224) AND
        (Restored.Root.First.Active.ID = 'viewer') AND Assigned(Restored.Find('new plugin')),
        'Restore skips missing panels and retains selection with a new plugin and live minimums');
    finally
      Restored.Free;
    end;
    Before:=Buffer.Size;
    SetLength(Saved, Before);
    Buffer.Position:=0;
    Buffer.ReadBuffer(Saved[0], Before);
    for I:=0 to Before - 1 do
    begin
      Buffer.Size:=I;
      Buffer.Position:=0;
      if I > 0 then Buffer.WriteBuffer(Saved[0], I);
      Buffer.Position:=0;
      Failed:=False;
      try
        Reloaded.LoadFromStream(Buffer);
      except
        on E: EReadError do Failed:=True;
      end;
      if NOT Failed OR (Reloaded.Count <> 2) then raise Exception.Create('Truncation at byte ' + IntToStr(I));
    end;
    Check(True, 'Every truncated archive is rejected without replacing the live workspaces');
    for I:=0 to Before - 7 do
      if CompareMem(@Saved[I], PAnsiChar(AnsiString('editor')), 6) then
      begin
        Move(PAnsiChar(AnsiString('viewer'))^, Saved[I], 6);
        Break;
      end;
    Buffer.Position:=0;
    Buffer.WriteBuffer(Saved[0], Before);
    Buffer.Position:=0;
    Failed:=False;
    try
      Reloaded.LoadFromStream(Buffer);
    except
      on E: EReadError do Failed:=True;
    end;
    Check(Failed AND (Reloaded.Count = 2), 'Duplicate IDs in an archive are rejected atomically');
  finally
    Buffer.Free;
    Store.Free;
    Reloaded.Free;
    Model.Free;
  end;
end;

procedure TestMonitorRecovery;
var
  Main, Left: TGuiDockDisplay;
  Saved, R: TGuiRect;
  Scale: TGuiFloat;
begin
  Main.WorkArea:=GuiRect(0, 0, 1920, 1040);
  Main.Scale:=1;
  Left.WorkArea:=GuiRect(-1920, -100, 1920, 1080);
  Left.Scale:=1.5;
  Saved:=GuiRect(-720, -50, 600, 450);
  Check(GuiRecoverDockBounds(Saved, 1.5, [Main, Left], R, Scale) AND SameBounds(Saved, R) AND (Scale = 1.5),
    'Reachable negative coordinates remain on the matching display');
  Check(GuiRecoverDockBounds(Saved, 1.5, [Main], R, Scale) AND SameBounds(R, GuiRect(0, 0, 400, 300)) AND (Scale = 1),
    'Removing a 150 percent monitor moves and rescales the panel onto the remaining display');
  Main.Scale:=2;
  Check(GuiRecoverDockBounds(GuiRect(1400, 940, 900, 600), 1, [Main], R, Scale) AND SameBounds(R, GuiRect(120, 0, 1800, 1040)),
    'A 200 percent display clamps oversized windows inside its work area');
  Check(NOT GuiRecoverDockBounds(Saved, 1.5, [], R, Scale), 'No displays signals a workspace fallback');
end;

begin
  TestLayout;
  TestWorkspaces;
  TestMonitorRecovery;
end.
