program CaptionEditTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, DataTestCanvas;

type
  TProbe = class
    FChanges, FIndex: Integer;
    FOld, FNew: String;
    function Validate(Sender: TGuiControl; AIndex: Integer; const ACaption: String): Boolean;
    procedure Renamed(Sender: TGuiControl; AIndex: Integer; const AOldCaption, ANewCaption: String);
    function ReadRow(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
    function StableKey(Sender: TGuiControl; AIndex: Integer): String;
  end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

function TProbe.Validate(Sender: TGuiControl; AIndex: Integer; const ACaption: String): Boolean;
begin
  Result:=Trim(ACaption) <> '';
  if ACaption = 'clear' then TGuiListBox(Sender).Items.Clear;
  if ACaption = 'destroy' then Sender.Free;
end;

procedure TProbe.Renamed(Sender: TGuiControl; AIndex: Integer; const AOldCaption, ANewCaption: String);
begin
  Inc(FChanges);
  FIndex:=AIndex;
  FOld:=AOldCaption;
  FNew:=ANewCaption;
end;

function TProbe.ReadRow(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
begin
  Result:=GuiVirtualItem('key', 'read only');
end;

function TProbe.StableKey(Sender: TGuiControl; AIndex: Integer): String;
begin
  Result:='id-' + IntToStr(AIndex);
end;

procedure Send(AContext: TGuiContext; AKind: TGuiEventKind; AKey: Integer; const AText: UTF8String = '');
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=AKind;
  E.KeyCode:=AKey;
  E.Text:=AText;
  AContext.ProcessEvent(E);
end;

procedure TestList;
var
  Context: TGuiContext;
  List: TGuiListBox;
  Other: TGuiButton;
  Editor: TGuiEdit;
  Probe: TProbe;
  Selection: TGuiSelection;
  I: Integer;
begin
  Probe:=TProbe.Create;
  Context:=TGuiContext.Create;
  Selection:=TGuiSelection.Create;
  try
    Context.Resize(500, 300);
    List:=TGuiListBox.Create;
    List.Bounds:=GuiRect(10, 20, 200, 104);
    Context.Root.Add(List);
    Other:=TGuiButton.Create;
    Context.Root.Add(Other);
    Other.Bounds:=GuiRect(240, 20, 180, 34);
    List.OnValidateRename:=Probe.Validate;
    List.OnRename:=Probe.Renamed;
    for I:=0 to 19 do List.AddItem('Row ' + IntToStr(I));
    List.Items.Objects[17]:=Probe;
    Context.SetFocus(List);
    Send(Context, gekKeyDown, $4000003B);
    Check(NOT List.Editing AND (List.Editor = nil), 'Editing is opt-in and allocates no idle editor');
    List.Editable:=True;
    List.SelectedIndex:=-1;
    Send(Context, gekKeyDown, $4000003B);
    Check(NOT List.Editing AND NOT List.BeginEdit(20), 'Missing rows cannot start an edit');
    List.SelectedIndex:=17;
    List.ScrollY:=0;
    List.Selection:=Selection;
    Selection.Select('Row 17');
    Selection.Add('Row 7');
    Send(Context, gekKeyDown, $4000003B);
    Editor:=List.Editor;
    Check(List.Editing AND (List.EditingIndex = 17) AND Editor.Focused AND (Editor.SelectedText = 'Row 17') AND
      (List.ScrollY > 0) AND (Editor.Bounds.Left + Editor.Bounds.Width <= 188), 'F2 reveals and selects the entire caption clear of the scrollbar');
    Send(Context, gekKeyDown, $40000065);
    Check((Editor.ActiveChildPopup <> nil) AND List.Editing AND Editor.Focused, 'Inline menu preserves the live rename');
    Send(Context, gekKeyDown, 27);
    Check((Editor.ActiveChildPopup = nil) AND List.Editing AND Editor.HasSelection, 'Escape dismisses only the rename menu');
    Send(Context, gekTextInput, 0, 'New title');
    Check((List.Items[17] = 'Row 17') AND (Editor.Text = 'New title'), 'Typing replaces the selected text in a draft');
    Send(Context, gekKeyDown, 13);
    Check(List.Focused AND NOT List.Editing AND (List.Items[17] = 'New title') AND (List.Items.Objects[17] = Probe) AND
      (List.SelectedIndex = 17) AND (Probe.FChanges = 1) AND (Probe.FIndex = 17) AND
      (Probe.FOld = 'Row 17') AND (Probe.FNew = 'New title'), 'Enter changes one string, preserves its object and reports the rename once');
    Check((Selection.Count = 2) AND (Selection.Anchor = 'New title') AND Selection.Contains('Row 7') AND
      NOT Selection.Contains('Row 17'), 'Text-based selection keys and the anchor follow the renamed item');
    Send(Context, gekKeyDown, $4000003B);
    Send(Context, gekTextInput, 0, 'discard');
    Send(Context, gekKeyDown, 27);
    Check(List.Focused AND (List.Editor = Editor) AND (List.Items[17] = 'New title') AND (Probe.FChanges = 1),
      'Escape cancels and returns focus to the list');
    List.BeginEdit;
    Editor.Text:='';
    Check(NOT List.CommitEdit AND List.Editing AND Editor.Focused, 'Validation veto leaves the editor active');
    Context.SetFocus(Other);
    Check(NOT List.Editing AND Other.Focused AND (Probe.FChanges = 1), 'Invalid draft is discarded on blur');
    List.OnItemKey:=Probe.StableKey;
    Selection.Select('id-17');
    List.BeginEdit;
    Send(Context, gekTextEditing, 0, 'composition');
    Send(Context, gekKeyDown, 13);
    Check(List.Editing, 'Enter during text composition does not submit the rename');
    Send(Context, gekTextEditing, 0);
    Editor.Text:='Changed';
    Context.SetFocus(Other);
    Check(Other.Focused AND (List.Items[17] = 'Changed') AND (Probe.FChanges = 2) AND Selection.Contains('id-17'),
      'Blur commits valid text without moving focus or changing application keys');
    List.BeginEdit;
    List.CommitEdit;
    Check(Probe.FChanges = 2, 'An unchanged caption sends no notification');
    List.BeginEdit;
    Editor.Text:='Row 17 again';
    Send(Context, gekKeyDown, 9);
    Check(Other.Focused AND NOT List.Editing AND (List.Items[17] = 'Row 17 again'),
      'Tab saves the caption and focuses the next control');
    List.BeginEdit;
    Editor.Text:='discard';
    List.Editable:=False;
    Check(NOT List.Editing AND (List.Items[17] = 'Row 17 again'), 'Turning off editing cancels the draft');
    List.Editable:=True;
    List.BeginEdit;
    Editor.Text:='stale';
    List.Items.Delete(0);
    Check(NOT List.Editing AND (List.Items[16] = 'Row 17 again'), 'Structural changes cancel stale edits');
    List.BeginEdit(0);
    List.ScrollY:=List.MaxScrollY;
    Check(NOT List.Editing, 'Scrolling the editor out of view cancels it');
    List.BeginEdit(0);
    Editor.Text:='clear';
    Check(NOT List.CommitEdit AND NOT List.Editing AND (List.ItemCount = 0), 'Validation can rebuild the list safely');
    List.SetVirtualRows(20, Probe.ReadRow);
    Check(NOT List.BeginEdit(1), 'Virtual rows have no writable caption');
    List.SetVirtualRows(0, nil);
    List.Items.Sorted:=True;
    List.AddItem('a');
    Check(NOT List.BeginEdit(0), 'A sorted string list rejects in-place replacement');
    List.Items.Sorted:=False;
    List.BeginEdit(0);
    Editor.Text:='destroy';
    Check(NOT List.CommitEdit AND (Context.Root.ChildCount = 1), 'Validation may destroy the sender');
  finally
    Selection.Free;
    Context.Free;
    Probe.Free;
  end;
end;

procedure TestVariants;
var
  Layers: TGuiImageListBox;
  Checks: TGuiSwitchListBox;
  Tree: TGuiTreeView;
  Tiles: TGuiThumbnailList;
  Canvas: TDataTestCanvas;
  R: TGuiRect;
  I: Integer;
begin
  Canvas:=TDataTestCanvas.Create;
  Layers:=TGuiImageListBox.Create;
  Checks:=TGuiSwitchListBox.Create;
  Tree:=TGuiTreeView.Create;
  Tiles:=TGuiThumbnailList.Create;
  try
    Layers.Bounds:=GuiRect(15, 20, 300, 160);
    Layers.Editable:=True;
    Layers.AddItem('Layer');
    Layers.AddColumn(gicLock, 24);
    Layers.AddColumn(gicImage, 50);
    Layers.SelectedIndex:=-1;
    Check(NOT Layers.BeginEdit(0) AND (Layers.Editor = nil) AND (Layers.SelectedIndex = -1),
      'An image list with no text column cannot edit a badge or image');
    Layers.SelectedIndex:=0;
    Layers.AddColumn(gicText, 0);
    Layers.AddColumn(gicBadge, 40);
    Layers.AddColumn(gicText, 60);
    Check(Layers.BeginEdit, 'Image-list caption opens');
    Layers.Paint(Canvas);
    R:=Layers.Editor.Bounds;
    Check((R.Left >= 78) AND (R.Left + R.Width <= 196), 'Editor covers the first text column only');
    Layers.Editor.Text:='Logo';
    Check(Layers.CommitEdit AND (Layers.Items[0] = 'Logo'), 'Layer name writes through to Items');
    Checks.Bounds:=Layers.Bounds;
    Checks.AddItem('Toggle');
    Checks.Checked[0]:=True;
    Checks.Editable:=True;
    Check(Checks.BeginEdit AND (Checks.Editor.Bounds.Left > 40), 'Switch remains clear of the editor');
    Checks.Editor.Text:='Renamed toggle';
    Check(Checks.CommitEdit AND Checks.Checked[0], 'Renaming preserves check state');
    Checks.ItemEnabled[0]:=False;
    Check(NOT Checks.BeginEdit, 'Disabled rows cannot be renamed');
    Tree.Bounds:=Layers.Bounds;
    Tree.Editable:=True;
    Tree.AddNode('Parent');
    Tree.AddNode('Child', 1);
    Tree.AddNode('Other');
    Tree.Nodes[0].Expanded:=False;
    Check(NOT Tree.BeginEdit(1) AND Tree.BeginEdit(2), 'Tree editing follows visible rows');
    Tree.Editor.Text:='Sibling';
    Check(Tree.CommitEdit AND (Tree.Nodes[2].Text = 'Sibling') AND (Tree.Nodes[1].Text = 'Child') AND
      NOT Tree.Nodes[0].Expanded, 'Editing a tree preserves hierarchy and expansion');
    Tiles.Bounds:=GuiRect(10, 20, 220, 110);
    Tiles.ThumbnailHeight:=100;
    Tiles.Editable:=True;
    Tiles.SubTextHeight:=18;
    for I:=0 to 4 do Tiles.AddItem('Still', GuiEmptyDrawable).SubText:='Detail';
    Tiles[4].Data:=Canvas;
    Check(Tiles.BeginEdit(4), 'Tall thumbnails reveal their caption even when the tile exceeds the viewport');
    Tiles.Paint(Canvas);
    R:=Tiles.Editor.AbsoluteBounds;
    Check((R.Top >= Tiles.ItemRect(4).Top + 100) AND (R.Top + R.Height <= Tiles.ItemRect(4).Top + 126),
      'The title editor leaves the preview and subtitle uncovered');
    Tiles.Editor.Text:='Sunset';
    Check(Tiles.CommitEdit AND (Tiles[4].Caption = 'Sunset') AND (Tiles[4].SubText = 'Detail') AND (Tiles[4].Data = Canvas),
      'A thumbnail edit preserves subtitle and data');
    Tiles.ThumbnailHeight:=56;
    Tiles.CaptionBesideImage:=True;
    Check(Tiles.BeginEdit(3) AND (Tiles.Editor.AbsoluteBounds.Left > Tiles.ItemRect(3).Left + Tiles.ThumbnailWidth),
      'Compact list editing starts after the image');
    Tiles.ClearItems;
    Check(NOT Tiles.Editing AND (Canvas.ClipDepth = 0), 'Clearing the items closes the editor and painting balances clips');
  finally
    Tiles.Free;
    Tree.Free;
    Checks.Free;
    Layers.Free;
    Canvas.Free;
  end;
end;

begin
  TestList;
  TestVariants;
end.
