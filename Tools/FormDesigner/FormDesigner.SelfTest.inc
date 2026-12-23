{ Drives the designer through real input events on a hidden window. }

procedure TFormDesigner.Capture(const AName: String);
var
  Surface: PSDL_Surface;
  Path: UTF8String;
begin
  Tick;
  if Assigned(FPreview) then
  begin
    FPreview.App.Host.Context.UpdateLayout;
    FPreview.Render;
    Surface:=SDL_RenderReadPixels(FPreview.App.Renderer, nil);
  end else
  begin
    FHost.Context.UpdateLayout;
    Render;
    Surface:=SDL_RenderReadPixels(FRenderer, nil);
  end;
  if NOT Assigned(Surface) then
    raise Exception.Create(String(SDL_GetError));
  try
    Path:=UTF8String(FTestFolder + 'FormDesigner-' + AName + '.bmp');
    if NOT SDL_SaveBMP(Surface, PAnsiChar(Path)) then
      raise Exception.Create(String(SDL_GetError));
  finally
    SDL_DestroySurface(Surface);
  end;
end;

procedure TFormDesigner.SelfTest;
const
  FRAMES: array[TGuiFrameStyle] of String = ('frame.native', 'frame.integrated', 'frame.custom');
var
  Panel, Button, Other, Node: TFormNode;
  R: TGuiRect;
  I, Count, Steps: Integer;
  Xml, FileName, Failed: String;
  Loader: TGuiXmlLoader;
  Loaded: TGuiControl;
  CanClose: Boolean;
  Frame: TGuiFrameStyle;
  Lock: TFileStream;
  Original, Snapshot: String;
  GuiEvent: TGuiEvent;
  Menu: TGuiMenuBar;
  Handle: HWND;
  Prop: TFormProp;
  Listed: TGuiXmlProperty;
  Editor: TGuiEdit;
  Path: UTF8String;
  List: array[0..1] of PAnsiChar;

  procedure Check(AOK: Boolean; const AText: String);
  begin
    if NOT AOK then
      raise Exception.Create(AText + '  [' + FMessage + FDocument.Error + ']');
    DesignerLog('PASS: ' + AText);
  end;

  procedure Mouse(AKind: TGuiEventKind; X, Y: Single; AModifiers: TGuiEventModifiers = []; AClicks: Integer = 1);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Position:=GuiPoint(X, Y);
    Event.Modifiers:=AModifiers;
    Event.Clicks:=AClicks;
    if AKind <> gekMouseMove then
      Event.Button:=gmbLeft;
    FHost.Context.ProcessEvent(Event);
    Tick;
  end;

  procedure Click(X, Y: Single; AModifiers: TGuiEventModifiers = []; AClicks: Integer = 1);
  begin
    Mouse(gekMouseDown, X, Y, AModifiers, AClicks);
    Mouse(gekMouseUp, X, Y, AModifiers, AClicks);
  end;

  procedure Drag(X1, Y1, X2, Y2: Single; AModifiers: TGuiEventModifiers = []);
  begin
    Mouse(gekMouseDown, X1, Y1, AModifiers);
    Mouse(gekMouseMove, (X1 + X2) / 2, (Y1 + Y2) / 2, AModifiers);
    Mouse(gekMouseMove, X2, Y2, AModifiers);
    Mouse(gekMouseUp, X2, Y2, AModifiers);
  end;

  procedure Key(ACode: Integer; AModifiers: TGuiEventModifiers = []);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.KeyCode:=ACode;
    Event.Modifiers:=AModifiers;
    FHost.Context.ProcessEvent(Event);
    Tick;
  end;

  { A point on the form in form coordinates. }
  function FormX(X: Single): Single;
  begin
    Result:=FSurface.Preview.AbsoluteBounds.Left + X;
  end;

  function FormY(Y: Single): Single;
  begin
    Result:=FSurface.Preview.AbsoluteBounds.Top + Y;
  end;

  function PalettePoint(const AKind: String): TGuiPoint;
  var
    J: Integer;
    Row: TGuiRect;
  begin
    { Filtering brings the row into view, as it does for a user. }
    FSearch.Text:=KindOf(AKind).Title;
    FHost.Context.UpdateLayout;
    J:=High(FPaletteKinds);
    while (J >= 0) AND (FPaletteKinds[J] <> AKind) do
      Dec(J);
    Check(J >= 0, 'palette offers ' + AKind);
    Row:=FPalette.CaptionBounds(J);
    Result:=GuiPoint(Row.Left + 40, Row.Top + Row.Height / 2);
  end;

  function PlaceFromPalette(const AKind: String; X1, Y1, X2, Y2: Single): TFormNode;
  var
    P: TGuiPoint;
  begin
    P:=PalettePoint(AKind);
    Click(P.X, P.Y);
    Drag(FormX(X1), FormY(Y1), FormX(X2), FormY(Y2));
    Result:=FDocument.Selected[0];
    Check(Result.Kind = AKind, 'place ' + AKind + ' from the palette');
  end;

  procedure RightClick(X, Y: Single);
  var
    Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=gekMouseDown;
    Event.Position:=GuiPoint(X, Y);
    Event.Button:=gmbRight;
    Event.Clicks:=1;
    FHost.Context.ProcessEvent(Event);
    Event.Kind:=gekMouseUp;
    FHost.Context.ProcessEvent(Event);
    Tick;
  end;

  procedure Post(AType: Cardinal; AWindow: PSDL_Window; AKey: Cardinal);
  var
    Event: TSDL_Event;
  begin
    Event:=Default(TSDL_Event);
    if AKey <> 0 then
    begin
      Event.key.windowID:=SDL_GetWindowID(AWindow);
      Event.key.key:=AKey;
      Event.key.down:=True;
    end else
      Event.window.windowID:=SDL_GetWindowID(AWindow);
    PCardinal(@Event)^:=AType;
    SDL_PushEvent(@Event);
  end;

  function MenuHas(AMenu: TGuiMenuItem; const ACaption: String): Boolean;
  var
    J: Integer;
  begin
    for J:=0 to AMenu.Count - 1 do
      if AMenu[J].Caption = ACaption then
        Exit(True);
    Result:=False;
  end;

  { Presses the button above the properties. }
  procedure Quick(const AID: String);
  var
    Area: TGuiRect;
    J: Integer;
  begin
    FHost.Context.UpdateLayout;
    J:=IndexStr(AID, FQuickIDs);
    Check(J >= 0, 'button ' + AID);
    Area:=FQuick.Children[J].AbsoluteBounds;
    Click(Area.Left + Area.Width / 2, Area.Top + Area.Height / 2);
  end;

  { Adds one of every item that the element takes, and the items of those. }
  procedure Fill(AID, ADepth: Integer; var AFailed: String; var ATotal: Integer);
  var
    Owner: TFormNode;
    Kind: String;
    Before: Integer;
  begin
    Owner:=FDocument.Find(AID);
    for Kind IN KindItems(Owner.Kind, ParentKind(Owner)) do
    begin
      Owner:=FDocument.Find(AID);
      FDocument.Select(Owner);
      if Kind = 'link' then
      begin
        AddItem('graphnode');
        Owner:=FDocument.Find(AID);
        FDocument.Select(Owner);
      end;
      Before:=Owner.Count;
      AddItem(Kind);
      Tick;
      Owner:=FDocument.Find(AID);
      Inc(ATotal);
      if (Owner.Count <> Before + 1) OR (Owner.Children[Before].Kind <> Kind) OR (FDocument.Error <> '') then
        AFailed:=AFailed + ' ' + Owner.Kind + '/' + Kind + ' [' + FDocument.Error + ']'
      else
      if ADepth < 3 then
        Fill(Owner.Children[Before].ID, ADepth + 1, AFailed, ATotal);
    end;
  end;

  { Clicks a row of the structure. }
  procedure TreeClick(const ACaption: String; AClicks: Integer = 1);
  var
    J: Integer;
    Row: TGuiRect;
  begin
    FHost.Context.UpdateLayout;
    for J:=0 to FTree.NodeCount - 1 do
      if StartsStr(ACaption, FTree.Nodes[J].Text) then
      begin
        Row:=FTree.CaptionBounds(J);
        Check(Row.Height > 0, 'the structure shows ' + ACaption);
        Click(Row.Left + 10, Row.Top + Row.Height / 2, [], AClicks);
        Exit;
      end;
    Check(False, 'the structure lists ' + ACaption);
  end;

  { The captions below a row of the structure, one level further in. }
  function TreeBelow(const ACaption: String): String;
  var
    J, Level: Integer;
  begin
    Result:='';
    J:=0;
    while (J < FTree.NodeCount) AND NOT StartsStr(ACaption, FTree.Nodes[J].Text) do
      Inc(J);
    if J >= FTree.NodeCount then
      Exit;
    Level:=FTree.Nodes[J].Level;
    Inc(J);
    while (J < FTree.NodeCount) AND (FTree.Nodes[J].Level > Level) do
    begin
      if FTree.Nodes[J].Level = Level + 1 then
        Result:=Result + FTree.Nodes[J].Text + ';';
      Inc(J);
    end;
  end;

  procedure HeadingClick(const ASection: String);
  var
    Area: TGuiRect;
  begin
    FHost.Context.UpdateLayout;
    Check(Assigned(FInspector.HeadingFor(ASection)), 'property group ' + ASection);
    Area:=FInspector.HeadingFor(ASection).AbsoluteBounds;
    { Bring it into view as the wheel would. }
    FInspector.ScrollY:=Max(0, Area.Top - FInspector.AbsoluteBounds.Top + FInspector.ScrollY - 20);
    FHost.Context.UpdateLayout;
    Area:=FInspector.HeadingFor(ASection).AbsoluteBounds;
    Click(Area.Left + 60, Area.Top + Area.Height / 2);
  end;

  procedure SetValue(const AName, AValue: String);
  var
    Item: TFormProp;
  begin
    for Item IN NodeProps(FDocument.Selected[0]) do
      if Item.Name = AName then
        Check(CommitProperty(Item, AValue, False), 'set ' + AName);
    Tick;
  end;

  function TabOf(const AID: String): TGuiRect;
  var
    Space: TFormNode;
  begin
    Space:=FDocument.Selected[0];
    while NOT (FSurface.ControlOf(Space) IS TGuiDockSpace) do
      Space:=Space.Parent;
    Result:=TGuiDockSpace(FSurface.ControlOf(Space)).TabRect(AID);
  end;

  procedure ChooseValue(const AName, AValue: String);
  var
    Combo: TGuiComboBox;
  begin
    Combo:=TGuiComboBox(FInspector.EditorFor(AName));
    Check(Assigned(Combo) AND (Combo.Items.IndexOf(AValue) > 0), AName + ' offers ' + AValue);
    Combo.SelectedIndex:=Combo.Items.IndexOf(AValue);
    Tick;
  end;

  procedure TrayClick(const AName: String; AClicks: Integer = 1);
  var
    Item: TFormNode;
    J: Integer;
    P: TGuiPoint;
  begin
    FHost.Context.UpdateLayout;
    Item:=nil;
    for J:=0 to FDocument.Root.Count - 1 do
      if FDocument.Root.Children[J]['name'] = AName then
        Item:=FDocument.Root.Children[J];
    Check(Assigned(Item), 'the tray has ' + AName);
    P:=FTray.PointOf(Item);
    Click(P.X, P.Y, [], AClicks);
  end;

begin
  { A crash must end an unattended run instead of waiting behind a message box. }
  {$WARN SYMBOL_PLATFORM OFF}
  NoErrMsg:=True;
  {$WARN SYMBOL_PLATFORM ON}
  FHost.Context.UpdateLayout;
  Render;

  FHost.Resize(760, 480);
  Tick;
  FHost.Context.UpdateLayout;
  Check((FTree.Bounds.Height >= 80) AND (FCenter.Bounds.Width >= 300), 'structure and canvas stay reachable at minimum size');
  FHost.Resize(1320, 820);
  Tick;
  FHost.Context.UpdateLayout;
  Check((FLeft.Bounds.Width = 236) AND (FRight.Bounds.Width = 316) AND (FPalette.Bounds.Height = 370), 'restore preferred pane sizes');

  { Placing }
  Panel:=PlaceFromPalette('panel', 40, 40, 360, 240);
  Check((Panel['x'] = '40') AND (Panel['y'] = '40') AND (Panel['width'] = '320') AND (Panel['height'] = '200'), 'drawn size');
  Button:=PlaceFromPalette('button', 62, 62, 62, 62);
  Check((Button.Parent.Kind = 'panel') AND (Button['x'] = '24') AND (Button['width'] = '110'), 'nested click placement snaps to the grid');
  Check((FSurface.Placing = '') AND (FPalette.SelectedIndex = -1), 'placement ends');
  Check(FSurface.ControlOf(Button) IS TGuiButton, 'live control on the surface');
  FSearch.Text:='';

  { Moving and resizing }
  R:=FSurface.RectOf(Button);
  Steps:=1;
  Drag(R.Left + 10, R.Top + 10, R.Left + 58, R.Top + 34);
  Button:=FDocument.Selected[0];
  Check((Button['x'] = '72') AND (Button['y'] = '48'), 'move with the mouse');
  R:=FSurface.RectOf(Button);
  Drag(R.Left + R.Width, R.Top + R.Height, R.Left + R.Width + 26, R.Top + R.Height + 16);
  Check((FDocument.Selected[0]['x'] = '72') AND (FDocument.Selected[0]['width'] = '136') AND (FDocument.Selected[0]['height'] = '48'),
    'resize with a handle');
  FDocument.Undo;
  Check(FDocument.Selected[0]['width'] = '110', 'undo resize');
  FDocument.Redo;
  Check(FDocument.Selected[0]['width'] = '136', 'redo resize');
  Count:=FDocument.Root.Children[0].Children[0].Index;
  Key($4000004F);
  Key($4000004F);
  Check(FDocument.Selected[0]['x'] = '74', 'nudge with the arrow keys');
  FDocument.Undo;
  Check((FDocument.Selected[0]['x'] = '72') AND (Count = 0) AND (Steps = 1), 'one undo step for repeated nudges');

  { Changing the parent }
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Drag(R.Left + 10, R.Top + 10, FormX(450), FormY(330));
  Button:=FDocument.Selected[0];
  Check((Button.Parent = FDocument.Root) AND (FSurface.RectOf(Button).Left > FormX(400)), 'drag out of a panel');
  R:=FSurface.RectOf(Button);
  Drag(R.Left + 10, R.Top + 10, FormX(100), FormY(100));
  Button:=FDocument.Selected[0];
  Check(Button.Parent.Kind = 'panel', 'drag into a panel');
  R:=FSurface.RectOf(Button);
  Mouse(gekMouseDown, R.Left + 5, R.Top + 5);
  Mouse(gekMouseMove, R.Left + 60, R.Top + 60);
  Key(27);
  Mouse(gekMouseUp, R.Left + 60, R.Top + 60);
  Check(Abs(FSurface.RectOf(FDocument.Selected[0]).Left - R.Left) < 0.1, 'Escape cancels a drag');

  { Properties }
  FDocument.Select(Button);
  FRefresh:=True;
  Tick;
  Editor:=TGuiEdit(FInspector.EditorFor('caption'));
  FHost.Context.SetFocus(Editor);
  Editor.Text:='Save & <close> "now"';
  Key(13);
  Button:=FDocument.Selected[0];
  Check((Button['caption'] = 'Save & <close> "now"') AND (FSurface.ControlOf(Button).Caption = Button['caption']), 'edit a caption');
  Editor:=TGuiEdit(FInspector.EditorFor('width'));
  FHost.Context.SetFocus(Editor);
  Editor.Text:='150';
  FHost.Context.SetFocus(FSurface);
  Tick;
  Check(FDocument.Selected[0]['width'] = '150', 'leaving an editor commits it');
  Editor:=TGuiEdit(FInspector.EditorFor('width'));
  FHost.Context.SetFocus(Editor);
  Editor.Text:='wide';
  Key(13);
  Check((FDocument.Selected[0]['width'] = '150') AND (TGuiEdit(FInspector.EditorFor('width')).Text = '150'), 'refuse text for a number');
  Editor:=TGuiEdit(FInspector.EditorFor('name'));
  FHost.Context.SetFocus(Editor);
  Editor.Text:='Panel1';
  Key(13);
  Check(FDocument.Selected[0]['name'] = 'Button1', 'refuse a duplicate name');
  TGuiComboBox(FInspector.EditorFor('visible')).SelectedIndex:=2;
  Tick;
  Check((FDocument.Selected[0]['visible'] = 'false') AND FSurface.ControlOf(FDocument.Selected[0]).Visible, 'hidden controls stay selectable');
  TGuiComboBox(FInspector.EditorFor('visible')).SelectedIndex:=0;
  Tick;
  Check(NOT FDocument.Selected[0].Has('visible'), 'the default removes the attribute');

  { A value the loader rejects }
  Xml:=FDocument.ToXml;
  FDocument.BeginEdit;
  Node:=TFormNode.Create('slider');
  Node['orientation']:='sideways';
  FDocument.Root.Add(Node);
  Finish('Bad edit');
  Check((FDocument.Error <> '') AND (FDocument.ToXml = Xml), 'roll back what the loader refuses');

  { Clipboard }
  FHost.Context.SetFocus(FSurface);
  Key(Ord('d'), [gemCtrl]);
  Other:=FDocument.Selected[0];
  Check((Other['name'] = 'Button2') AND (Other.Parent.Count = 2), 'duplicate gets its own name');
  Key(Ord('x'), [gemCtrl]);
  Check(FDocument.Root.Children[0].Count = 1, 'cut');
  Key(Ord('v'), [gemCtrl]);
  Check((FDocument.Root.Children[0].Count = 2) AND (FDocument.Selected[0]['name'] = 'Button2'), 'paste');
  Editor:=TGuiEdit(FInspector.EditorFor('caption'));
  FHost.Context.SetFocus(Editor);
  Key(127);
  Check(FDocument.Root.Children[0].Count = 2, 'Delete inside an editor leaves the form alone');

  { Selecting several }
  Drag(FormX(20), FormY(300), FormX(30), FormY(310));
  Check(FDocument.IsSelected(FDocument.Root), 'empty rectangle selects the form');
  FDocument.SelectMany([FDocument.Root.Children[0].Children[0], FDocument.Root.Children[0].Children[1]]);
  FRefresh:=True;
  Tick;
  FActions['align.left'].Execute;
  Tick;
  Check(FDocument.Selected[0]['x'] = FDocument.Selected[1]['x'], 'align left edges');
  Check(NOT Assigned(FInspector.EditorFor('name')) AND Assigned(FInspector.EditorFor('caption')), 'shared properties of a multiple selection');
  FHost.Context.SetFocus(FSurface);
  Key(127);
  Check(FDocument.Root.Children[0].Count = 0, 'delete');
  FDocument.Undo;
  Tick;
  Check((FDocument.Root.Children[0].Count = 2) AND (Length(FDocument.Selected) = 2), 'undo restores the selection');

  { Pages }
  FDocument.Select(nil);
  FHost.Context.SetFocus(FSurface);
  Tick;
  InsertKind('pagecontrol');
  Tick;
  AddItem;
  Tick;
  Node:=FDocument.Selected[0];
  Check((Node.Kind = 'page') AND (Node.Parent.Count = 2) AND (TGuiPageControl(FSurface.ControlOf(Node.Parent)).SelectedIndex = 1),
    'add a page and bring it to the front');
  InsertKind('label');
  Tick;
  Check(FDocument.Selected[0].Parent['name'] = 'Page2', 'insert on the visible page');
  R:=FSurface.RectOf(FDocument.Selected[0].Parent.Parent);
  Click(R.Left + 10, R.Top + 10);
  Check(TGuiPageControl(FSurface.ControlOf(FDocument.Selected[0])).SelectedIndex = 0, 'click a tab to switch the page');

  { Flow containers }
  FDocument.NewForm;
  Applied;
  Tick;
  InsertKind('stackpanel');
  Panel:=FDocument.Selected[0];
  InsertKind('button');
  FDocument.Select(Panel);
  FDocument.Select(FDocument.Root.Children[0]);
  InsertKind('edit');
  Tick;
  Panel:=FDocument.Root.Children[0];
  Check((Panel.Count = 2) AND NOT Panel.Children[0].Has('x'), 'a stack panel places its children');
  Node:=Panel.Children[1];
  FDocument.Select(Node);
  R:=FSurface.RectOf(Node);
  Other:=Panel.Children[0];
  Drag(R.Left + 5, R.Top + 5, R.Left + 5, FSurface.RectOf(Other).Top + 2);
  Check(FDocument.Root.Children[0].Children[0].Kind = 'edit', 'reorder a stack panel by dragging');

  { Everything in the palette must survive the loader, with one of every item. }
  Failed:='';
  Count:=0;
  Steps:=0;
  FInspector.Filter:='';
  for I:=0 to KindCount - 1 do
  begin
    if NOT HasKindIcon(KindAt(I).Kind) then
      Failed:=Failed + ' no icon for ' + KindAt(I).Kind;
    if KindAt(I).Group = '' then
      Continue;
    FDocument.NewForm;
    Applied;
    InsertKind(KindAt(I).Kind);
    Tick;
    Node:=FDocument.Selected[0];
    if (Node.Kind <> KindAt(I).Kind) OR NOT Assigned(FSurface.ControlOf(Node)) then
      Failed:=Failed + ' ' + KindAt(I).Kind + ' [' + FDocument.Error + ']'
    else
    begin
      Render;
      Fill(Node.ID, 0, Failed, Steps);
      Render;
    end;
    Inc(Count);
  end;
  Check(Failed = '', Format('%d components with %d kinds of items load and paint, all with an icon', [Count, Steps]) + Failed);

  { Adding pages and entries }
  FDocument.NewForm;
  Applied;
  InsertKind('pagecontrol');
  Tick;
  Quick('add:page');
  Quick('add:page');
  Node:=FDocument.Selected[0];
  Check((Node.Kind = 'page') AND (Node.Parent.Count = 3), 'buttons add pages');
  Quick('up');
  Check(FDocument.Selected[0].Index = 1, 'move a page');
  Quick('delete');
  Check((FDocument.Selected[0].Kind = 'pagecontrol') AND (FDocument.Selected[0].Count = 2), 'delete a page');
  Render;
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Click(R.Left + R.Width + 14, R.Top + 9);
  Check(FDocument.Root.Children[0].Count = 3, 'the + on the form adds a page');
  R:=FSurface.RectOf(FDocument.Root.Children[0]);
  RightClick(R.Left + R.Width / 2, R.Top + R.Height - 8);
  Check(FContextMenu.PopupOpen AND MenuHas(FContextMenu.Menu, 'Add page') AND MenuHas(FContextMenu.Menu, 'Duplicate'), 'context menu');
  Capture('Menu');
  Key(27);
  Check(NOT FContextMenu.PopupOpen, 'Escape closes the context menu');

  FDocument.Select(FDocument.Root);
  InsertKind('listbox');
  Tick;
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Click(R.Left + 20, R.Top + 40, [], 2);
  Check(FHost.Context.ModalControl = FEditorOverlay, 'double click edits the entries');
  Check(FEditorText.Text.TrimRight.Replace(#13, '') = 'One'#10'Two'#10'Three', 'one entry per line');
  FEditorText.LoadText('Apple'#10'Pear|Plum'#10'Fig');
  Capture('Entries');
  FEditor.Close(gmrOk);
  Tick;
  Check((FDocument.Selected[0]['items'] = 'Apple|Pear\|Plum|Fig') AND
    (TGuiListBox(FSurface.ControlOf(FDocument.Selected[0])).Items.Count = 3), 'the list shows the new entries');
  FDocument.Undo;
  Tick;
  Check(FDocument.Selected[0]['items'] = 'One|Two|Three', 'undo the entries');

  FDocument.Select(FDocument.Root);
  InsertKind('treeview');
  Tick;
  Quick('add:node');
  Quick('add:node');
  Quick('parent');
  Check((FDocument.Selected[0].Kind = 'node') OR (FDocument.Selected[0].Kind = 'treeview'), 'nodes inside nodes');

  { All properties }
  FDocument.Select(FDocument.Root.Children[2]);
  FRefresh:=True;
  Tick;
  Check(Assigned(FInspector.EditorFor('margin')) AND Assigned(FInspector.EditorFor('anchors')), 'margin and anchors');
  TGuiSegmentedButton(FInspector.EditorFor('anchors')).Selected[1]:=True;
  FPropFilter.Text:='cornerRadius';
  Tick;
  Editor:=TGuiEdit(FInspector.EditorFor('style.cornerRadius'));
  Check(Assigned(Editor) AND NOT Assigned(FInspector.EditorFor('width')), 'find a property');
  FHost.Context.SetFocus(Editor);
  Editor.Text:='9';
  Key(13);
  Check(FSurface.ControlOf(FDocument.Selected[0]).Style.CornerRadius = 9, 'a style value outlasts the theme');
  FPropFilter.Text:='';
  Tick;

  { Folding groups of properties }
  FDocument.NewForm;
  Applied;
  InsertKind('listview');
  Tick;
  Check(NOT Assigned(FInspector.EditorFor('style.scrollBarSize')) AND Assigned(FInspector.EditorFor('width')), 'some groups start folded');
  HeadingClick('Scroll bar');
  Check(Assigned(FInspector.EditorFor('style.scrollBarSize')), 'a click opens a group');
  HeadingClick('Scroll bar');
  HeadingClick('Placement');
  Check(NOT Assigned(FInspector.EditorFor('style.scrollBarSize')) AND NOT Assigned(FInspector.EditorFor('width')), 'a click folds a group');
  InsertKind('edit');
  Tick;
  Check(NOT Assigned(FInspector.EditorFor('width')), 'the group stays folded for the next element');
  FActions['fold'].Execute;
  Tick;
  Check(NOT Assigned(FInspector.EditorFor('text')) AND Assigned(FInspector.HeadingFor('Appearance')), 'fold all groups');
  FActions['unfold'].Execute;
  Tick;
  Check(Assigned(FInspector.EditorFor('width')) AND Assigned(FInspector.EditorFor('style.scrollBarSize')), 'unfold all groups');
  for Xml IN ['State colors', 'Background images', 'Scroll bar', 'Slider', 'Focus and selection'] do
    HeadingClick(Xml);

  { Borders and the window of the form }
  ChooseValue('bevel', 'lowered');
  Check(FSurface.ControlOf(FDocument.Selected[0]).Bevel = gbvLowered, 'a lowered bevel');

  FDocument.LoadFromXml('<gui name="Form1" width="500" height="300"><combobox name="Events" width="300" height="32" ' +
    'items="Open/File|Copy/Edit" columns="*,100" columnSeparator="/"/></gui>');
  FDocument.Select(FDocument.Root.Children[0]);
  FRefresh:=True;
  Tick;
  Editor:=TGuiEdit(FInspector.EditorFor('columns'));
  Check(Assigned(Editor) AND Assigned(FInspector.EditorFor('columnSeparator')) AND Assigned(FInspector.EditorFor('showSelectedIcon')),
    'combo column and icon options in the inspector');
  FHost.Context.SetFocus(Editor);
  Editor.Text:='*,120:right';
  Key(13);
  Check(ContainsStr(FDocument.ToXml, 'columns="*,120:right"') AND
    (TGuiComboBox(FSurface.ControlOf(FDocument.Selected[0])).CellText[1, 1] = 'Edit'), 'edit and preview combo columns');

  FDocument.LoadFromXml('<gui name="Form1" width="500" height="300"><panel name="A" x="20" y="20" width="200" height="100" bevel="raised" ' +
    'bevelWidth="2" backgroundColor="#506070" style.cornerRadius="0"/><panel name="B" x="240" y="20" width="200" height="100" bevel="lowered" ' +
    'bevelWidth="2" backgroundColor="#506070" style.cornerRadius="0"/><panel name="C" x="20" y="140" width="200" height="100" bevel="etched" ' +
    'backgroundColor="#506070" style.cornerRadius="0"/><button name="D" x="240" y="140" width="200" height="40" caption="Raised" ' +
    'bevel="ridge" style.cornerRadius="0"/></gui>');
  FDocument.Select(FDocument.Root.Children[0]);
  Tick;
  HeadingClick('Border and bevel');
  HeadingClick('Border and bevel');
  Capture('Bevel');
  FDocument.Select(FDocument.Root);
  FRefresh:=True;
  Tick;
  ChooseValue('borderStyle', 'dialog');
  ChooseValue('position', 'default');
  Check((TGuiForm(FSurface.Preview).BorderStyle = gfbDialog) AND ContainsStr(FDocument.ToXml, 'borderStyle="dialog"'), 'the border style of the form');
  Capture('Window');
  Check(FInspector.EditorFor('borderIcons') IS TGuiSegmentedButton, 'the window buttons of the form');
  FActions['frame.custom'].Execute;
  FActions['run'].Execute;
  Tick;
  FPreview.App.Host.Context.UpdateLayout;
  FPreview.Render;
  Check(FPreview.App.TitleBar.PartBounds(gtpMinimize).Width = 0, 'the preview window follows the border style');
  FreeAndNil(FPreview);

  { Items of the same kind below a heading }
  FDocument.NewForm;
  Applied;
  InsertKind('listview');
  Tick;
  Check(TreeBelow('Listview1') = 'Columns (2);Rows (0);', 'columns and rows have headings: ' + TreeBelow('Listview1'));
  TreeClick('Rows');
  Check((FDocument.Selected[0].Kind = 'listview') AND (FTree.Nodes[FTree.SelectedIndex].Text = 'Rows (0)'), 'select a heading');
  Quick('add:row');
  Quick('add:row');
  Check((TreeBelow('Rows') = 'row;row;') AND (Length(FQuickIDs) = 1), 'a heading adds its kind of item');
  FHost.Context.SetFocus(FTree);
  Key(127);
  Check(FDocument.Root.Count = 1, 'Delete on a heading keeps the control');
  TreeClick('Columns');
  Quick('add:column');
  Node:=FDocument.Root.Children[0];
  Node.Children[2]['c0']:='First';
  Node.Children[3]['c0']:='Second';
  FDocument.Select(Node.Children[4]);
  FRefresh:=True;
  Tick;
  Check((Node.Children[4].Kind = 'column') AND (TreeBelow('Columns') = 'Column 1  column;Column 2  column;Column 3  column;') AND
    (TreeBelow('Rows') = 'First  row;Second  row;'), 'the structure sorts mixed items');
  Quick('up');
  Check(FDocument.Selected[0].Index = 1, 'a column moves past the rows');
  Capture('Structure');
  I:=FTree.SelectedIndex;
  while NOT StartsStr('Rows', FTree.Nodes[I].Text) do
    Inc(I);
  FTree.Nodes[I].Expanded:=False;
  FRefresh:=True;
  Tick;
  Check(NOT FTree.Nodes[I].Expanded AND StartsStr('Rows', FTree.Nodes[I].Text), 'a heading stays folded');

  { Guide lines and rulers }
  FDocument.NewForm;
  Applied;
  Tick;
  Drag(FormX(200), FormY(-16), FormX(200), FormY(98));
  Check(FDocument.Root['designGuides'] = 'y96', 'drag a guide line out of the ruler: ' + FDocument.Root['designGuides']);
  Drag(FormX(-16), FormY(200), FormX(153), FormY(200), [gemAlt]);
  Check(FDocument.Root['designGuides'] = 'y96 x153', 'Alt places it freely');
  Node:=PlaceFromPalette('panel', 200, 200, 280, 280);
  FSearch.Text:='';
  R:=FSurface.RectOf(Node);
  Drag(R.Left + 20, R.Top + 20, R.Left - 25, R.Top + 20);
  Check(FDocument.Selected[0]['x'] = '153', 'a control snaps to a guide line');
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Drag(R.Left + 40, R.Top, R.Left + 40, FormY(99));
  Check((FDocument.Selected[0]['y'] = '96') AND (FDocument.Selected[0]['height'] = '184'), 'resizing snaps to a guide line');
  Mouse(gekMouseDown, FormX(153), FormY(320));
  Mouse(gekMouseMove, FormX(230), FormY(320));
  Capture('Guides');
  Mouse(gekMouseUp, FormX(230), FormY(320));
  Check(FDocument.Root['designGuides'] = 'y96 x232', 'move a guide line');
  FActions['lockguides'].Execute;
  Drag(FormX(232), FormY(320), FormX(300), FormY(320));
  Check(FDocument.Root['designGuides'] = 'y96 x232', 'a locked guide line stays');
  FActions['lockguides'].Execute;
  Drag(FormX(232), FormY(320), FormX(-20), FormY(320));
  Check(FDocument.Root['designGuides'] = 'y96', 'a guide line that leaves the form goes away');
  FDocument.Undo;
  Check(FDocument.Root['designGuides'] = 'y96 x232', 'undo brings it back');
  FRefresh:=True;
  Tick;
  FActions['clearguides'].Execute;
  Tick;
  Check(NOT FDocument.Root.Has('designGuides'), 'remove all guide lines');

  { Several controls line up as one block }
  FDocument.LoadFromXml('<gui name="Form1" width="500" height="400"><panel name="A" x="33" y="40" width="50" height="40"/>' +
    '<panel name="B" x="100" y="40" width="50" height="40"/><panel name="C" x="301" y="200" width="50" height="40"/></gui>');
  Tick;
  FDocument.SelectMany([FDocument.Root.Children[0], FDocument.Root.Children[1]]);
  R:=FSurface.RectOf(FDocument.Root.Children[0]);
  Drag(R.Left + 20, R.Top + 20, R.Left + 170, R.Top + 100);
  Check((FDocument.Root.Children[1]['x'] = '251') AND (FDocument.Root.Children[0]['x'] = '184'), 'a block of controls lines up with another');
  FDocument.Undo;
  FSurface.Options.Align:=False;
  Drag(R.Left + 20, R.Top + 20, R.Left + 170, R.Top + 100);
  Check(FDocument.Root.Children[0]['x'] = '184', 'only the grid when lining up is off');
  FSurface.Options.Align:=True;

  { Grid settings }
  FActions['gridoptions'].Execute;
  Tick;
  Check(Assigned(FHost.Context.ModalControl) AND FGridDialog.Visible, 'the grid dialog');
  FSurface.Options.Style:=gsLines;
  FSurface.Options.Width:=20;
  FSurface.Options.Height:=10;
  FGridDialog.Refresh;
  Capture('Grid');
  FGridDialog.ExecuteCancel;
  Tick;
  Check(NOT Assigned(FHost.Context.ModalControl), 'close the grid dialog');
  Node:=PlaceFromPalette('button', 131, 131, 131, 131);
  FSearch.Text:='';
  Check((Node['x'] = '140') AND (Node['y'] = '130'), 'steps of different width and height');
  FileName:=FTestFolder + 'FormDesigner-options.ini';
  FSurface.Options.Save(FileName);
  FSurface.Options.Width:=8;
  FSurface.Options.Load(FileName);
  Check((FSurface.Options.Width = 20) AND (FSurface.Options.Style = gsLines), 'the grid settings are kept');
  DeleteFile(PChar(FileName));
  FSurface.Options.Width:=8;
  FSurface.Options.Height:=8;
  FSurface.Options.Style:=gsDots;

  { A tool window stays where it is drawn }
  FDocument.NewForm;
  Applied;
  Tick;
  Node:=PlaceFromPalette('toolwindow', 64, 64, 264, 224);
  FSearch.Text:='';
  R:=FSurface.RectOf(Node);
  Check((R.Left = FormX(64)) AND (R.Top = FormY(64)) AND (R.Width = 200) AND (R.Height = 160), 'a tool window floats where it is drawn');
  Capture('Tool');
  Drag(R.Left + 60, R.Top + 60, R.Left + 140, R.Top + 100);
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Check((R.Left = FormX(144)) AND (R.Top = FormY(104)) AND (FDocument.Selected[0]['x'] = '144'), 'move a tool window');
  Drag(R.Left + R.Width, R.Top + R.Height, R.Left + R.Width + 40, R.Top + R.Height + 24);
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Check((R.Width = 240) AND (R.Height = 184) AND (FDocument.Selected[0]['width'] = '240'), 'resize a tool window');
  ChooseValue('align', 'left');
  FHost.Context.UpdateLayout;
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Check((R.Left = FormX(0)) AND (R.Width = 240) AND (R.Height = FSurface.Preview.Bounds.Height), 'dock a tool window');
  Capture('ToolDocked');

  { Dragging docks it, too }
  FDocument.NewForm;
  Applied;
  Tick;
  InsertKind('titlebar');
  Tick;
  Node:=PlaceFromPalette('toolwindow', 200, 104, 400, 264);
  FSearch.Text:='';
  Node['name']:='Tools';
  R:=FSurface.RectOf(Node);
  Mouse(gekMouseDown, R.Left + 60, R.Top + 60);
  Mouse(gekMouseMove, R.Left + 20, R.Top + 60);
  Mouse(gekMouseMove, FormX(10), FormY(250));
  Capture('DockTool');
  Mouse(gekMouseUp, FormX(10), FormY(250));
  FHost.Context.UpdateLayout;
  Node:=FDocument.Selected[0];
  R:=FSurface.RectOf(Node);
  Check((Node['align'] = 'left') AND (R.Left = FormX(0)) AND (R.Top = FormY(46)) AND (R.Width = 200), 'drag a tool window to an edge, below the title bar');
  Check((Node['dockedTitleBar'] = 'true') AND (Node.Index = 1), 'it keeps its caption');
  Other:=PlaceFromPalette('toolwindow', 360, 104, 560, 224);
  FSearch.Text:='';
  R:=FSurface.RectOf(Other);
  Drag(R.Left + 60, R.Top + 60, FormX(100), FormY(FSurface.Preview.Bounds.Height - 60));
  FHost.Context.UpdateLayout;
  Other:=FDocument.Selected[0];
  R:=FSurface.RectOf(Other);
  Check((Other['splitHost'] = 'Tools') AND (Other['splitEdge'] = 'bottom') AND (R.Left = FormX(0)) AND (R.Height = 120), 'two tool windows share a side');
  Capture('SplitTools');
  Drag(R.Left + R.Width / 2, R.Top, R.Left + R.Width / 2, R.Top - 40);
  FHost.Context.UpdateLayout;
  Check((Abs(FDocument.Selected[0].Number('height', 0) - 160) <= 4) AND (FSurface.RectOf(FDocument.Selected[0]).Height =
    FDocument.Selected[0].Number('height', 0)), 'resize the shared side');
  FDocument.Select(FDocument.Find(Node.ID));
  Tick;
  SetValue('name', 'Palette');
  Check(FDocument.Find(Other.ID)['splitHost'] = 'Palette', 'the other follows a new name');
  R:=FSurface.RectOf(FDocument.Find(Other.ID));
  Drag(R.Left + 60, R.Top + 80, FormX(420), FormY(240));
  FHost.Context.UpdateLayout;
  Other:=FDocument.Selected[0];
  R:=FSurface.RectOf(Other);
  Check(NOT Other.Has('splitHost') AND NOT Other.Has('align') AND (R.Left > FormX(300)) AND (R.Width = 200), 'drag it back out');
  RunCommand('dock:right');
  Tick;
  FHost.Context.UpdateLayout;
  R:=FSurface.RectOf(FDocument.Selected[0]);
  Check((FDocument.Selected[0]['align'] = 'right') AND (R.Left + R.Width = FormX(FSurface.Preview.Bounds.Width)), 'dock from the menu');
  RunCommand('dock:none');
  Tick;
  Check(FSurface.Placed(FDocument.Selected[0]), 'float from the menu');
  Mouse(gekMouseDown, FSurface.RectOf(FDocument.Selected[0]).Left + 40, FSurface.RectOf(FDocument.Selected[0]).Top + 60);
  Mouse(gekMouseMove, FormX(300), FormY(200));
  Mouse(gekMouseMove, FormX(5), FormY(200));
  Key(27);
  Mouse(gekMouseUp, FormX(5), FormY(200));
  Check(FSurface.Placed(FDocument.Selected[0]), 'Esc cancels docking');

  { Tabs of a dock space }
  FDocument.NewForm;
  Applied;
  Tick;
  Node:=PlaceFromPalette('dockspace', 40, 40, 600, 400);
  FSearch.Text:='';
  Panel:=Node;
  AddItem('document');
  Tick;
  Check((Panel.Count = 2) AND (FDocument.Selected[0].Kind = 'document'), 'add a document');
  PlaceFromPalette('button', 300, 200, 300, 200);
  FSearch.Text:='';
  Check(FDocument.Selected[0].Parent = Panel.Children[1], 'a control goes to the document in front');
  FHost.Context.UpdateLayout;
  R:=TabOf(Panel.Children[0]['id']);
  Click(R.Left + 20, R.Top + 10);
  Check(FDocument.Selected[0] = Panel.Children[0], 'a click on a tab selects its document');
  RefreshAll;
  Check(TGuiDockSpace(FSurface.ControlOf(Panel)).Panels[Panel.Children[0]['id']].Group.Active.ID = Panel.Children[0]['id'], 'and shows it');
  FHost.Context.UpdateLayout;
  R:=TabOf(Panel.Children[1]['id']);
  Mouse(gekMouseDown, R.Left + 20, R.Top + 10);
  Mouse(gekMouseMove, R.Left + 60, R.Top + 60);
  Mouse(gekMouseMove, FormX(585), FormY(220));
  Capture('DockTab');
  Mouse(gekMouseUp, FormX(585), FormY(220));
  FHost.Context.UpdateLayout;
  Panel:=FDocument.Root.Children[0];
  Check((Panel.Children[1]['position'] = 'right') AND (Panel.Children[1]['target'] = Panel.Children[0]['id']) AND
    (FSurface.RectOf(Panel.Children[1]).Left > FormX(300)), 'drag a tab to split the space');
  R:=FSurface.RectOf(Panel.Children[1]);
  Drag(R.Left - 4, R.Top + 100, R.Left - 104, R.Top + 100);
  FHost.Context.UpdateLayout;
  Panel:=FDocument.Root.Children[0];
  Check((Abs(Panel.Children[1].Number('share', 0) - 0.68) < 0.02) AND (Abs(FSurface.RectOf(Panel.Children[1]).Left - R.Left + 100) < 3), 'drag the divider');
  FDocument.Select(Panel.Children[1]);
  Tick;
  RunCommand('split:bottom');
  Tick;
  FHost.Context.UpdateLayout;
  Panel:=FDocument.Root.Children[0];
  Check((Panel.Count = 3) AND (Panel.Children[2]['position'] = 'bottom') AND
    (FSurface.RectOf(Panel.Children[2]).Top > FSurface.RectOf(Panel.Children[1]).Top + 50), 'split a document from the menu');
  Capture('DockSpace');
  { Deleting the document that the others are docked to }
  Xml:=Panel.Children[1]['id'];
  FDocument.Select(Panel.Children[0]);
  Tick;
  DeleteSelection;
  Tick;
  Panel:=FDocument.Root.Children[0];
  Check((FDocument.Error = '') AND (Panel.Count = 2) AND NOT Panel.Children[0].Has('target') AND (Panel.Children[1]['target'] = Xml) AND
    (Panel.Children[1]['position'] = 'bottom'), 'delete a document that others depend on');
  FDocument.Select(Panel.Children[0]);
  Tick;
  SetValue('id', 'editor');
  Check((FDocument.Error = '') AND (FDocument.Root.Children[0].Children[1]['target'] = 'editor'), 'a new id keeps the split');
  RunCommand('hide:left');
  Tick;
  Check((FDocument.Error = '') AND (TGuiDockSpace(FSurface.ControlOf(FDocument.Root.Children[0])).Panels['editor'].Mode = gdmAutoHide), 'auto hide');
  FDocument.Undo;
  FDocument.Undo;
  FDocument.Undo;
  Tick;
  Check((FDocument.Root.Children[0].Count = 3) AND (FDocument.Error = ''), 'undo docking');
  Duplicate;
  Tick;
  Check(FDocument.Error = '', 'duplicate a document or dock space');

  { Dialogs and menus wait in the tray }
  FDocument.NewForm;
  Applied;
  Tick;
  Check(NOT FTray.Visible, 'no tray without a dialog');
  InsertKind('button');
  Tick;
  Node:=PlaceFromPalette('dialog', 100, 100, 100, 100);
  FSearch.Text:='';
  Check((Node.Parent = FDocument.Root) AND NOT Node.Has('x') AND (Node['visible'] = 'false') AND FTray.Visible, 'a dialog goes to the tray');
  Check(FSurface.NodeAt(GuiPoint(FormX(150), FormY(150))) <> Node, 'the dialog does not cover the form');
  Check(TreeBelow('Form1') = 'Button1  button;Dialogs and menus (1);', 'dialogs have a heading: ' + TreeBelow('Form1'));
  InsertKind('popupmenu');
  Tick;
  Capture('Tray');
  TrayClick('Dialog1');
  Check(FDocument.Selected[0].Kind = 'dialog', 'select a dialog in the tray');
  TrayClick('Dialog1', 2);
  Check(FSurface.Scoped AND FScopeBar.Visible AND (FSurface.Preview IS TGuiDialog), 'a double click opens the dialog');
  Node:=PlaceFromPalette('edit', 32, 72, 32, 72);
  FSearch.Text:='';
  Check((Node.Parent.Kind = 'dialog') AND (Node['x'] = '32') AND (Node['y'] = '72'), 'design inside the dialog');
  Capture('Dialog');
  Drag(FormX(FSurface.Preview.Bounds.Width) - 1, FormY(FSurface.Preview.Bounds.Height) - 1, FormX(440), FormY(300));
  Check(NOT FSurface.Scoped OR (FSurface.Base.Kind = 'dialog'), 'the dialog stays open');
  FDocument.Select(FSurface.Base);
  Tick;
  Drag(FormX(FSurface.Preview.Bounds.Width), FormY(FSurface.Preview.Bounds.Height), FormX(440), FormY(304));
  Check((FSurface.Base['width'] = '440') AND (FSurface.Base['height'] = '304'), 'resize the dialog');
  FDocument.Undo;
  FDocument.Redo;
  Tick;
  Check(FSurface.Scoped AND (FSurface.Preview.Bounds.Width = 440), 'undo keeps the dialog open');

  FActions['run'].Execute;
  Tick;
  Check(Assigned(FPreview.App.Host.Context.ModalControl), 'F9 shows the dialog above its form');
  Capture('DialogRun');
  FreeAndNil(FPreview);
  FHost.Context.SetFocus(FSurface);
  Key(27);
  Check(NOT FSurface.Scoped AND NOT FScopeBar.Visible AND (FDocument.Selected[0].Kind = 'dialog'), 'Escape returns to the form');
  TreeClick('Edit1');
  Check(FSurface.Scoped AND (FSurface.Base.Kind = 'dialog'), 'the structure leads into the dialog');
  TreeClick('Button1');
  Check(NOT FSurface.Scoped, 'and back to the form');

  ChooseValue('popupMenu', 'Popupmenu1');
  Check(Assigned(FSurface.ControlOf(FDocument.Selected[0]).PopupMenu), 'a control gets the popup menu');
  TrayClick('Popupmenu1');
  TrayClick('Popupmenu1', 2);
  Check(FSurface.Scoped AND (FSurface.Base.Kind = 'popupmenu'), 'a double click opens the menu');
  Quick('add:menuitem');
  Quick('beside');
  Quick('add:menuitem');
  Check((FSurface.Base.Count = 3) AND (FSurface.Base.Children[2].Count = 1), 'items on the same level and below');
  Node:=FSurface.Base.Children[0];
  R:=FSurface.RectOf(Node);
  Click(R.Left + 40, R.Top + 10);
  Check(FDocument.Selected[0] = Node, 'select an item of the menu');
  Capture('PopupMenu');
  R:=FScopeBar.AbsoluteBounds;
  Click(R.Left + 40, R.Top + R.Height / 2);
  Check(NOT FSurface.Scoped, 'the button leads back to the form');
  TrayClick('Dialog1');
  TrayClick('Dialog1', 2);
  FHost.Context.SetFocus(FTray);
  Key(127);
  Check(NOT FSurface.Scoped AND (FDocument.Root.Count = 2) AND NOT Assigned(FDocument.Find(Node.ID).Parent.Parent.Parent), 'deleting an open dialog returns to the form');

  { Files }
  FileName:=FTestFolder + 'FormDesigner-test.xml';
  Xml:='<gui name="Form1" width="500" height="300"><!-- kept --><panel name="Box" custom="stays" x="10" y="10.5" width="200" height="100">' +
    '<edit name="Umlaut" text="Gr' + #$00FC + #$00DF + 'e&#10;zwei"/></panel><unknown a="1"/>' +
    '<richtext name="Rich" width="200" height="80" y="150"><span>Element text</span></richtext></gui>';
  FDocument.LoadFromXml(Xml);
  Tick;
  SaveFile(FileName);
  Check(NOT FDocument.Modified, 'saved');
  Xml:=FDocument.ToXml;
  OpenFile(FileName);
  Tick;
  Check((FDocument.ToXml = Xml) AND ContainsStr(Xml, '<!-- kept -->') AND ContainsStr(Xml, 'custom="stays"') AND
    ContainsStr(Xml, '<unknown a="1"/>') AND ContainsStr(Xml, 'y="10.5"') AND ContainsStr(Xml, '>Element text<'),
    'round trip keeps comments, unknown markup and text');
  Loader:=TGuiXmlLoader.Create;
  Loaded:=TGuiPanel.Create;
  try
    Loader.LoadFromFile(FileName, Loaded);
    Check((Loaded.ChildCount = 1) AND (Loaded.Children[0].Children[0].Name = 'Box') AND
      (Loaded.Children[0].Children[0].Bounds.Top = 10.5), 'an application loads the saved file');
  finally
    Loaded.Free;
    Loader.Free;
  end;
  OpenFile(FileName + '.missing');
  Check((FDocument.ToXml = Xml) AND FFailed, 'a failed open keeps the document');
  FFailed:=False;

  { Never overwrite a layout edited in another program without asking. }
  Original:=TFile.ReadAllText(FileName);
  TFile.WriteAllText(FileName, Original + '<!-- external -->');
  SaveFile(FileName);
  Check((FHost.Context.ModalControl = FOverlay) AND ContainsStr(TFile.ReadAllText(FileName), 'external'), 'detect external XML changes');
  FPrompt.Close(gmrNo);
  Tick;
  Check(ContainsStr(TFile.ReadAllText(FileName), 'external'), 'cancel keeps external XML');
  SaveFile(FileName);
  FPrompt.DefaultButton.PerformClick;
  Tick;
  Check((TFile.ReadAllText(FileName) = Original) AND NOT FDocument.DiskChanged(FileName), 'confirm XML replacement');
  SaveFile(ChangeFileExt(FileName, '.pas'));
  Check(FFailed AND (FFileName = FileName), 'a form cannot overwrite Pascal source');

  Failed:=ChangeFileExt(FileName, '.pas');
  TFile.WriteAllText(Failed, 'unit Foreign; interface implementation end.');
  SetUnit('file');
  SaveFile(FileName);
  Check(FFailed AND (FUnit.FileName = '') AND (TFile.ReadAllText(Failed) = 'unit Foreign; interface implementation end.'),
    'adding code to an existing form does not adopt an unrelated sibling unit');
  DeleteFile(PChar(Failed));
  OpenFile(FileName);
  Tick;

  { Leaving with changes }
  FDocument.Select(FDocument.Root.Children[1]);
  DeleteSelection;
  Tick;
  CanClose:=True;
  QueryClose(CanClose);
  Check(NOT CanClose AND (FHost.Context.ModalControl = FOverlay), 'unsaved changes veto close');
  FPrompt.Close(gmrNo);
  Check(FDocument.Modified, 'cancel keeps the document');

  FActions['sample.Studio'].Execute;
  Check(FHost.Context.ModalControl = FOverlay, 'a sample respects unsaved work');
  FPrompt.DefaultButton.PerformClick;
  Tick;
  Check(FSample AND (FFileName = '') AND (FDocument.Root['name'] = 'StudioForm'), 'open Studio as an untitled copy');
  SaveFile(SampleFile('Studio'));
  Check(FFailed AND FSample, 'preserve the bundled template');
  FileName:=FTestFolder + 'SampleCopy.xml';
  SaveFile(FileName);
  Check(NOT FFailed AND NOT FSample AND FileExists(FileName) AND (FImages.Resolve('logo.png').Kind = gdkImage),
    'a sample copy keeps the title bar image');
  FActions['sample.Settings'].Execute;
  Tick;
  Check(FSample AND (FDocument.Root['name'] = 'SettingsForm'), 'the File menu opens Settings');

  { Pictures }
  FileName:=SampleFile('Settings');
  OpenFile(FileName);
  Tick;
  Check((FileName <> '') AND (FDocument.Root['name'] = 'SettingsForm'), 'open the sample form');
  FDocument.Select(FDocument.Root.Children[1]);
  if FDocument.Root.Children[1].Count > 1 then
    FDocument.Select(FDocument.Root.Children[1].Children[1]);
  FMessage:='';
  FRefresh:=True;
  Capture('Design');
  FActions['view.xml'].Execute;
  Capture('Xml');
  FActions['selectall'].Execute;
  Tick;
  Check(FXml.HasSelection AND FActions['copy'].Enabled AND NOT FActions['delete'].Enabled AND NOT FActions['paste'].Enabled,
    'XML view offers read-only commands');
  FActions['delete'].Execute;
  Check(FDocument.Selected[0]['name'] = 'NameEdit', 'XML commands leave the selected control alone');
  FActions['view.form'].Execute;
  SetPreviewTheme(3);
  Capture('Light');
  SetPreviewTheme(0);
  FActions['runhere'].Execute;
  Check(Assigned(FRun) AND (FHost.Context.ModalControl = FRun), 'run the exported form');
  Capture('Run');
  Key(27);
  Check(NOT Assigned(FRun) AND NOT Assigned(FHost.Context.ModalControl), 'Escape returns to the designer');

  for Frame:=Low(TGuiFrameStyle) to High(TGuiFrameStyle) do
  begin
    FActions[FRAMES[Frame]].Execute;
    FActions['run'].Execute;
    Tick;
    Check(Assigned(FPreview) AND (FPreview.App.TitleBar.Visible = (Frame <> gfsNative)), 'preview window with ' + FRAMES[Frame]);
    if FPreview.App.TitleBar.Visible then
      R:=FPreview.App.TitleBar.Bounds
    else
      R:=GuiRect(0, 0, 0, 0);
    Check((Abs(FPreview.Form.Bounds.Width - FDocument.Root.Number('width', 0)) <= 1) AND
      (Abs(FPreview.Form.Bounds.Height - FDocument.Root.Number('height', 0)) <= 1), Format('the form keeps its size (%.0f x %.0f)',
      [FPreview.Form.Bounds.Width, FPreview.Form.Bounds.Height]));
    Capture('Window' + IntToStr(Ord(Frame)));
    GuiEvent:=Default(TGuiEvent);
    GuiEvent.Kind:=gekKeyDown;
    GuiEvent.KeyCode:=27;
    FPreview.App.Host.Context.ProcessEvent(GuiEvent);
    Tick;
    Check(NOT Assigned(FPreview), 'Escape closes the preview window');
  end;

  { Title bar }
  FDocument.NewForm;
  Applied;
  InsertKind('edit');
  Tick;
  Steps:=Round(FDocument.Selected[0].Number('y', 0));
  Count:=Round(FDocument.Root.Number('height', 0));
  FDocument.Select(FDocument.Root);
  FRefresh:=True;
  Tick;
  Quick('add:titlebar');
  Check((FDocument.Root.Children[0].Kind = 'titlebar') AND (FDocument.Root.Children[1]['y'] = IntToStr(Steps + 46)) AND
    (FDocument.Root['height'] = IntToStr(Count + 46)), 'a title bar makes room for itself');
  Check(NOT MatchStr('add:titlebar', QuickCommands), 'one title bar for each form');
  Quick('add:menubar');
  Render;
  Node:=FDocument.Selected[0];
  R:=FSurface.RectOf(Node);
  Check((Node['align'] = 'left') AND (Node.Count = 1) AND (R.Width > 30) AND (R.Width < 120), 'the menu fits its captions');
  FDocument.Select(FDocument.Root.Children[0]);
  FRefresh:=True;
  Tick;
  Quick('add:button');
  Render;
  Node:=FDocument.Selected[0];
  Check((Node['align'] = 'left') AND (FSurface.RectOf(Node).Left >= R.Left + R.Width), 'a button follows the menu');
  R:=FSurface.RectOf(Node);
  Drag(R.Left + 8, R.Top + 8, FSurface.RectOf(Node.Parent).Left + 420, R.Top + 10);
  Render;
  Node:=FDocument.Selected[0];
  Check((Node.Parent.Kind = 'titlebar') AND (Node['align'] = 'right') AND (FSurface.RectOf(Node).Left > R.Left + 100), 'drag to the right side');
  R:=FSurface.RectOf(Node);
  Drag(R.Left + 8, R.Top + 8, FormX(200), FormY(250));
  Node:=FDocument.Selected[0];
  Check((Node.Parent = FDocument.Root) AND NOT Node.Has('align') AND Node.Has('x'), 'drag out of the title bar');
  R:=FSurface.RectOf(Node);
  Drag(R.Left + 8, R.Top + 8, FormX(300), FormY(20));
  Node:=FDocument.Selected[0];
  Check((Node.Parent.Kind = 'titlebar') AND NOT Node.Has('x') AND (Node['align'] <> ''), 'drag into the title bar');

  OpenFile(SampleFile('Studio'));
  Tick;
  Check(FDocument.Root['name'] = 'StudioForm', 'open the title bar sample');
  FDocument.Select(FDocument.Root.Children[0]);
  FMessage:='';
  FRefresh:=True;
  Capture('TitleBar');
  Capture('TitleBar');
  for Frame:=Low(TGuiFrameStyle) to High(TGuiFrameStyle) do
  begin
    FActions[FRAMES[Frame]].Execute;
    FActions['run'].Execute;
    Tick;
    Capture('Studio' + IntToStr(Ord(Frame)));
    Capture('Studio' + IntToStr(Ord(Frame)));
    Check((FPreview.App.TitleBar.Name = 'TitleBar') AND FPreview.App.TitleBar.Visible AND
      (FPreview.App.TitleBar.ShowTitle = (Frame <> gfsNative)), 'the preview window uses the title bar of the form');
    Check(Abs(FPreview.Form.Bounds.Height - FDocument.Root.Number('height', 0)) <= 1, 'the title bar is part of the form height');
    R:=GuiXmlFindControl(FPreview.Form, 'Scenes').Bounds;
    Check((Abs(R.Left - 512) <= 1) AND (Abs(R.Height - 300) <= 1), 'anchored controls keep their place');
    if Frame = gfsCustom then
    begin
      { Open the View menu. }
      Menu:=TGuiMenuBar(GuiXmlFindControl(FPreview.Form, 'MainMenu'));
      R:=Menu.AbsoluteBounds;
      GuiEvent:=Default(TGuiEvent);
      GuiEvent.Kind:=gekMouseDown;
      GuiEvent.Button:=gmbLeft;
      GuiEvent.Clicks:=1;
      GuiEvent.Position:=GuiPoint(R.Left + R.Width * 0.47, R.Top + 10);
      FPreview.App.Host.Context.ProcessEvent(GuiEvent);
      Check(Menu.PopupOpen, 'the main menu opens in the title bar');
      Capture('StudioMenu');
    end;
    FreeAndNil(FPreview);
  end;

  Check(FindResource(HInstance, 'MAINICON', RT_GROUP_ICON) <> 0, 'the program has an icon');
  Handle:=HWND(SDL_GetPointerProperty(SDL_GetWindowProperties(FApp.Window), SDL_PROP_WINDOW_WIN32_HWND_POINTER, nil));
  if Handle <> 0 then
    Check(GetClassLongPtr(Handle, -14 { GCLP_HICON }) <> 0, 'the window shows the icon');

  { Events and the Pascal unit }
  FileName:=FTestFolder + 'GeneratedForm.xml';
  for Xml IN ['.xml', '.pas', '.xml.res'] do
    DeleteFile(PChar(ChangeFileExt(FileName, Xml)));
  FDocument.LoadFromXml('<gui name="MainForm" width="500" height="300"><menubar name="MainMenu" align="top" height="30"><menu caption="File">' +
    '<menuitem caption="Save as..." action="file.saveas"/><menuitem caption="Quit!"/></menu></menubar>' +
    '<button name="SaveButton" x="10" y="50" width="90" height="30"/><edit name="NameEdit" x="10" y="90" width="90" height="30"/></gui>');
  FFileName:='';
  FUnit.Clear;
  Applied;
  SetView(fvCode);
  Tick;
  Check(FCodeCreate.Visible AND FCode.ReadOnly AND NOT HasUnit, 'a form without a unit offers to create one');
  SetView(fvForm);
  FDocument.Select(FDocument.Root.Children[1]);
  FRefresh:=True;
  Tick;
  Check(NOT Assigned(FInspector.EditorFor('onClick')) AND Assigned(FInspector.EditorFor('caption')), 'properties without events');
  FInspectorTabs.SelectedIndex:=1;
  InspectorTabChosen(FInspectorTabs);
  Tick;
  Check(Assigned(FInspector.EditorFor('onClick')) AND NOT Assigned(FInspector.EditorFor('caption')), 'events on their own tab');
  FHost.Context.UpdateLayout;
  R:=FInspector.EditorFor('onClick').AbsoluteBounds;
  Click(R.Left + 10, R.Top + 10, [], 2);
  Capture('CodeNew');
  Check((FDocument.Selected[0]['onClick'] = 'SaveButtonClick') AND (View = fvCode) AND FCode.Focused AND
    (Copy(FCode.Text, FCode.CaretIndex - 5, 6) = 'begin'#10), 'double click names a method and opens its body');
  Check(ContainsStr(FCode.Text, 'TMainForm = class(TGuiXmlForm)') AND ContainsStr(FCode.Text, 'unit MainForm;') AND Modified, 'the unit is there before saving');
  FCode.InsertText('  FNameEdit.Text:=''FNameEdit''; { FNameEdit }');
  Tick;
  Check(FUnit.Edited AND ContainsStr(FUnit.Text, 'FNameEdit.Text:='), 'type code');
  Xml:=FDocument.ToXml;
  Key(Ord('Z'), [gemCtrl]);
  Check(NOT ContainsStr(FUnit.Text, 'FNameEdit.Text:=') AND (FDocument.ToXml = Xml), 'undo in the code leaves the form alone');
  Key(Ord('Y'), [gemCtrl]);
  Check(ContainsStr(FUnit.Text, 'FNameEdit.Text:=') AND (FDocument.ToXml = Xml), 'redo in the code');

  FDocument.Select(FDocument.Root.Children[0].Children[0].Children[1]);
  RunCommand('click');
  Tick;
  Check(FDocument.Selected[0]['onClick'] = 'QuitClick', 'a menu item names its method after the caption');
  FDocument.Undo;
  Tick;
  Check(NOT ContainsStr(FCode.Text, 'QuitClick') AND ContainsStr(FCode.Text, 'FNameEdit.Text:='), 'undo takes the empty method out again');
  FDocument.Redo;
  Tick;
  Check(ContainsStr(FCode.Text, 'procedure TMainForm.QuitClick(Sender: TObject);'), 'redo brings it back');

  { Names in the code follow the form, except in text and comments. }
  FDocument.Select(FDocument.Root.Children[2]);
  FRefresh:=True;
  Tick;
  Prop:=Default(TFormProp);
  Prop.Name:='name';
  Prop.Kind:=fpkName;
  CommitProperty(Prop, 'TitleEdit', False);
  FDocument.Select(FDocument.Root.Children[1]);
  CommitProperty(Prop, 'StoreButton', False);
  Tick;
  Check(FDocument.Selected[0]['onClick'] = 'StoreButtonClick', 'a method follows the name of its control');
  Xml:=FCode.Text;
  Check(ContainsStr(Xml, 'FTitleEdit.Text:=''FNameEdit''; { FNameEdit }') AND ContainsStr(Xml, 'FTitleEdit: TGuiEdit;') AND
    ContainsStr(Xml, 'procedure TMainForm.StoreButtonClick(Sender: TGuiControl);') AND NOT ContainsStr(Xml, 'SaveButtonClick'), 'the code follows new names');
  FDocument.Undo;
  Tick;
  Check(ContainsStr(FCode.Text, 'TMainForm.SaveButtonClick(') AND ContainsStr(FCode.Text, 'FTitleEdit.Text') AND
    NOT ContainsStr(FCode.Text, 'StoreButton'), 'undo restores a name in the code');
  FDocument.Select(FDocument.Root);
  CommitProperty(Prop, 'ShopForm', False);
  Tick;
  Check(ContainsStr(FCode.Text, 'TShopForm = class(') AND ContainsStr(FCode.Text, 'procedure TShopForm.QuitClick') AND
    NOT ContainsStr(FCode.Text, 'TMainForm'), 'the class follows the name of the form');
  FDocument.Undo;
  FRefresh:=True;
  Tick;

  { The same name for the form, its unit and its resource }
  SaveFile(FileName);
  FileName:=ChangeFileExt(FileName, '.pas');
  Xml:=TFile.ReadAllText(FileName);
  Check(NOT Modified AND NOT FFailed AND ContainsStr(Xml, 'unit GeneratedForm;') AND ContainsStr(Xml, 'Load reads GeneratedForm.xml') AND
    ContainsStr(Xml, #13#10) AND NOT ContainsStr(Xml.Replace(#13#10, ''), #10) AND ContainsStr(Xml, 'file.saveas'), 'save the form and its unit');
  SaveFile(FFileName);
  Check(TFile.ReadAllText(FileName) = Xml, 'saving again changes nothing');
  SetUnit('embed');
  Tick;
  Check(ContainsStr(FCode.Text, '{$R *.xml.res}') AND NOT ContainsStr(FCode.Text, 'Load reads') AND (FCodeSource.SelectedIndex = 1), 'embed the form');
  SaveFile(FFileName);
  Check(FileExists(ChangeFileExt(FileName, '.xml.res')) AND NOT Modified, 'write the resource');

  { A failed save must not publish half a form or mark it clean. }
  Original:=TFile.ReadAllText(FFileName);
  Snapshot:=TFile.ReadAllText(FileName);
  FCode.InsertText('{ local }');
  FDocument.BeginEdit;
  FDocument.Root['caption']:='Pending';
  Finish('Caption');
  Lock:=TFileStream.Create(FFileName, fmOpenRead OR fmShareDenyWrite);
  try
    SaveFile(FFileName);
    Check(FFailed AND Modified AND (TFile.ReadAllText(FileName) = Snapshot) AND (TFile.ReadAllText(FFileName) = Original),
      'a locked XML file rolls back the unit and keeps pending work');
  finally
    Lock.Free;
  end;
  OpenFile(FFileName);
  SetView(fvCode);
  Tick;
  Xml:=FDocument.ToXml;
  FCode.SelectAll;
  Tick;
  FActions['cut'].Execute;
  Tick;
  SaveFile(FFileName);
  Check(FFailed AND (FCode.Text = '') AND (FDocument.ToXml = Xml) AND (TFile.ReadAllText(FileName) = Snapshot),
    'cutting all code does not silently regenerate or replace the unit');
  FActions['undo'].Execute;
  Tick;
  FCode.SetSelection(0, 4);
  Tick;
  FActions['delete'].Execute;
  Tick;
  Check((Copy(FCode.Text, 1, 4) <> 'unit') AND (FDocument.ToXml = Xml) AND FActions['undo'].Enabled, 'toolbar Delete acts on code');
  SaveFile(FFileName);
  Check(FFailed AND Modified AND (TFile.ReadAllText(FileName) = Snapshot) AND (TFile.ReadAllText(FFileName) = Original),
    'invalid Pascal leaves both files intact');
  FActions['undo'].Execute;
  Tick;
  Check(StartsStr('unit', FCode.Text), 'toolbar Undo restores code');
  OpenFile(FFileName);
  SetView(fvCode);
  Tick;

  { Changes from another editor, with text that looks like a method }
  Xml:=TFile.ReadAllText(FileName);
  Failed:=Xml.Replace('  FTitleEdit.Text:=', '  { procedure TMainForm.TitleEditChange } FCount:=FCount + 1;'#13#10'  FTitleEdit.Text:=');
  Failed:=Failed.Replace('  public'#13#10, '    FCount: Integer;'#13#10'  public'#13#10'    property Count: Integer read FCount;'#13#10)
    .Replace(#13#10'end.', #13#10'initialization'#13#10#13#10'end.');
  TFile.WriteAllText(FileName, Failed);
  FDiskTime:=0;
  Tick;
  Check(ContainsStr(FCode.Text, 'property Count') AND NOT Modified, 'take over changes from another editor');
  FDocument.Select(FDocument.Root.Children[2]);
  SetView(fvForm);
  Check(DefaultEvent = 'onChange', 'the main event of an edit field');
  SurfaceDouble(nil);
  Tick;
  SaveFile(FFileName);
  Xml:=TFile.ReadAllText(FileName);
  Check(ContainsStr(Xml, 'FCount:=FCount + 1;') AND ContainsStr(Xml, 'property Count') AND
    (Pos('procedure TMainForm.TitleEditChange(Sender', Xml) > 0) AND
    (Pos('procedure TMainForm.TitleEditChange(Sender', Xml) < Pos('initialization', Xml)), 'own code survives and new methods join it');

  { Changes on both sides }
  FCode.InsertText('{ here }');
  TFile.WriteAllText(FileName, Xml + '{ there }');
  FDiskTime:=0;
  Tick;
  SaveFile(FFileName);
  Check(Assigned(FHost.Context.ModalControl) AND ContainsStr(TFile.ReadAllText(FileName), '{ there }'), 'ask before overwriting the unit');
  FPrompt.DefaultButton.PerformClick;
  Tick;
  Check(NOT Assigned(FHost.Context.ModalControl) AND ContainsStr(TFile.ReadAllText(FileName), '{ here }') AND
    NOT ContainsStr(TFile.ReadAllText(FileName), '{ there }'), 'overwrite on request');

  { Methods that fit an event }
  FDocument.Select(FDocument.Root.Children[2]);
  FRefresh:=True;
  Tick;
  FMethodEvent:=Default(TFormProp);
  FMethodEvent.Name:='onClick';
  Failed:=String.Join(',', FUnit.Methods(SignatureOf('onClick')));
  Check(ContainsStr(Failed, 'SaveButtonClick') AND ContainsStr(Failed, 'TitleEditChange') AND NOT ContainsStr(Failed, 'QuitClick'), 'list the methods that fit');
  FMethodMenu.PopupAt(GuiPoint(900, 200));
  Capture('Events');
  FMethodMenu.ClosePopup;
  SetEvent('onClick', 'SaveButtonClick');
  SaveFile(FFileName);
  Check((EventNodes(FDocument.Root, 'SaveButtonClick') = 2) AND NOT FFailed, 'two events share a method');
  SetEvent('onClick', '');
  SaveFile(FFileName);

  { Another name takes the unit along. Files of others are left alone. }
  Failed:=ExtractFilePath(FileName) + 'GeneratedCopy.xml';
  TFile.WriteAllText(ChangeFileExt(Failed, '.pas'), 'unit Foreign; interface implementation end.');
  SaveFile(Failed);
  Check(FFailed AND NOT FileExists(Failed) AND (TFile.ReadAllText(ChangeFileExt(Failed, '.pas')) = 'unit Foreign; interface implementation end.'),
    'other units are left alone');
  DeleteFile(PChar(ChangeFileExt(Failed, '.pas')));
  TFile.WriteAllText(Failed + '.res', 'foreign');
  SaveFile(Failed);
  Check(FFailed AND NOT FileExists(Failed) AND (TFile.ReadAllText(Failed + '.res') = 'foreign'), 'protect unrelated resources');
  DeleteFile(PChar(Failed + '.res'));
  SaveFile(Failed);
  Check(NOT FFailed AND ContainsStr(TFile.ReadAllText(ChangeFileExt(Failed, '.pas')), 'unit GeneratedCopy;') AND
    ContainsStr(TFile.ReadAllText(ChangeFileExt(Failed, '.pas')), 'FCount + 1'), 'save as copies the unit under the new name');
  for Xml IN ['.xml', '.pas', '.xml.res'] do
    DeleteFile(PChar(ChangeFileExt(Failed, Xml)));
  SaveFile(ExtractFilePath(FileName) + 'not-a-unit.xml');
  Check(FFailed AND NOT FileExists(ExtractFilePath(FileName) + 'not-a-unit.xml'), 'a file name that no unit can have');
  OpenFile(ChangeFileExt(FileName, '.xml'));
  SetView(fvCode);
  Tick;
  Check(NOT Modified AND ContainsStr(FCode.Text, 'FCount + 1') AND (FCode.CaretIndex = 0), 'open the form with its unit');
  Mouse(gekMouseMove, 5, 5);
  Capture('Code');
  SetView(fvForm);
  FInspectorTabs.SelectedIndex:=0;
  InspectorTabChosen(FInspectorTabs);
  { Every event of every component. Tests/GeneratedUnitTests compiles the result. }
  Count:=0;
  FDocument.NewForm;
  FDocument.Root['name']:='EventForm';
  for I:=0 to KindCount - 1 do
    if (KindAt(I).Group <> '') then
    begin
      Node:=TFormNode.Create(KindAt(I).Kind);
      Node['name']:='Item' + IntToStr(I);
      FDocument.Root.Add(Node);
      for Prop IN KindOf(Node.Kind).Props do
        if Prop.Kind = fpkEvent then
          for Listed IN TGuiXmlProperties.List(TGuiXmlLoader.ElementClass(Node.Kind)) do
            if SameText(Listed.Name, Prop.Name) then
            begin
              Node[Prop.Name]:='Handle' + Listed.TypeName;
              Inc(Count);
            end;
    end;
  FDocument.Root['unit']:='file';
  FUnit.Clear;
  Applied;
  FFileName:='';
  FileName:=FTestFolder + 'GeneratedEvents.xml';
  DeleteFile(PChar(ChangeFileExt(FileName, '.pas')));
  SaveFile(FileName);
  Check(NOT FFailed AND (Count > 1000), IntToStr(Count) + ' events have a method');

  FDocument.LoadFromFile(SampleFile('Settings'));
  FFileName:=SampleFile('Settings');
  Tick;

  { Images, relative to the folder of the form }
  FImages.Folder:=FTestFolder;
  FDocument.Select(FDocument.Root);
  InsertKind('image');
  Tick;
  FEditProp:=Default(TFormProp);
  FEditProp.Name:='texture';
  FEditProp.Kind:=fpkImage;
  UseImage('FormDesigner-Design.bmp');
  Tick;
  Check((FDocument.Selected[0]['texture'] = 'FormDesigner-Design.bmp') AND
    (FImages.Resolve('FormDesigner-Design.bmp').Kind = gdkImage) AND (FImages.Resolve('missing.png').Kind = gdkBrush), 'load an image file');
  Capture('Image');
  UseImage('missing.png');
  Tick;
  Check(FDocument.Error = '', 'a missing image does not break the form');
  UseImage('FormDesigner-Design.bmp');

  { Events of the two windows must not mix. }
  Count:=FDocument.Root.Count;
  FDocument.Select(FDocument.Root.Children[0]);
  FHost.Context.SetFocus(FSurface);
  Post(SDL_EVENT_KEY_DOWN, FApp.Window, SDLK_F9);
  Pump;
  Check(Assigned(FPreview), 'F9 opens the preview through SDL keyboard input');
  FPreview.Show;
  Pump;
  Check((SDL_GetWindowFlags(FPreview.App.Window) AND SDL_WINDOW_HIDDEN) = 0, 'the preview window shows');
  Post(SDL_EVENT_KEY_DOWN, FPreview.App.Window, SDLK_DELETE);
  Pump;
  Check(Assigned(FPreview) AND (FDocument.Root.Count = Count), 'keys typed in the preview stay there');
  Post(SDL_EVENT_KEY_DOWN, FApp.Window, SDLK_DELETE);
  Pump;
  Check(Assigned(FPreview) AND (FDocument.Root.Count = Count - 1), 'the designer keeps working beside the preview');
  FDocument.Undo;
  Tick;
  Post(SDL_EVENT_WINDOW_CLOSE_REQUESTED, FPreview.App.Window, 0);
  Pump;
  Check(NOT Assigned(FPreview) AND NOT FApp.CloseRequested, 'closing the preview leaves the designer open');

  { The answer of a file dialog, and closing with changes }
  FileName:=FTestFolder + 'FormDesigner-dialog.xml';
  DeleteFile(PChar(FileName));
  Path:=UTF8String(ChangeFileExt(FileName, ''));
  List[0]:=PAnsiChar(Path);
  List[1]:=nil;
  FileChosen(Pointer(Ord(fuSave)), @List[0], 0);
  Tick;
  Check(FileExists(FileName) AND (FFileName = FileName), 'save under the name chosen in the dialog');
  FDocument.Select(FDocument.Root.Children[0]);
  DeleteSelection;
  Tick;
  FApp.RequestClose;
  Check(NOT FApp.CloseRequested AND (FHost.Context.ModalControl = FOverlay), 'closing asks first');
  FPrompt.Close(gmrYes);
  Tick;
  Render;
  Check(FApp.CloseRequested, 'discard closes the designer');
  DesignerLog('All designer checks passed.');
end;
