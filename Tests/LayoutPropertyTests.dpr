program LayoutPropertyTests;

{$APPTYPE CONSOLE}

{ Sets every property of every element from XML and reads it back. A control
  property that a layout file cannot reach fails here. }

uses
  SysUtils, Classes, Math, StrUtils, PasSDL3.GUI.Loader.DOM, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Loader.XML,
  PasSDL3.GUI.Loader.Properties;

type
  TApp = class
  private
    FAction: TGuiAction;
    FClicked: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    function Resolve(const AID: String): TGuiAction;
    function Image(const AName: String): TGuiDrawable;
    procedure Clicked(Sender: TGuiControl);
    procedure Wrong(Sender: TGuiControl; AValue: Integer);
    property Clicks: Integer read FClicked;
  end;

var
  Failures: Integer;
  App: TApp;
  Loader: TGuiXmlLoader;

constructor TApp.Create;
begin
  inherited;
  FAction:=TGuiAction.Create('save', 'Save');
end;

destructor TApp.Destroy;
begin
  FAction.Free;
  inherited;
end;

function TApp.Resolve(const AID: String): TGuiAction;
begin
  Result:=nil;
  if AID = 'save' then
    Result:=FAction;
end;

function TApp.Image(const AName: String): TGuiDrawable;
begin
  Result:=GuiImageDrawable(Pointer(Length(AName)), GuiRect(0, 0, 16, 16));
end;

procedure TApp.Clicked(Sender: TGuiControl);
begin
  Inc(FClicked);
end;

procedure TApp.Wrong(Sender: TGuiControl; AValue: Integer);
begin
  FClicked:=AValue;
end;

procedure Check(AOK: Boolean; const AText: String);
begin
  if AOK then
    WriteLn('PASS: ' + AText)
  else
  begin
    WriteLn('FAIL: ' + AText);
    Inc(Failures);
  end;
end;

function Escape(const AText: String): String;
begin
  Result:=AText.Replace('&', '&amp;').Replace('"', '&quot;').Replace('<', '&lt;');
end;

function LoadError(const AXml: String): String;
begin
  Result:='';
  try
    Loader.LoadFromString(AXml).Free;
  except
    on E: Exception do Result:=E.Message;
  end;
end;

{ Values other than the current one, the likeliest first. }
function Candidates(const AProp: TGuiXmlProperty; const ANow: String): TArray<String>;
var
  Choice: String;
  Number: Double;
begin
  Result:=nil;
  case AProp.Kind of
    gxkText:
      if AProp.TypeName = 'Char' then
        Result:=['*']
      else
        Result:=['Some & text', '01:02:03:04', '7'];
    gxkInteger, gxkFloat:
    begin
      Number:=StrToFloatDef(ANow, 0, TFormatSettings.Invariant);
      for Choice IN ['1', '-1', '10', '0.25', '-0.25', '100', '0', '2', '1000', '0.5', '7', '0.01'] do
        if (AProp.Kind = gxkFloat) OR NOT ContainsStr(Choice, '.') then
          Result:=Result + [FloatToStr(Number + StrToFloat(Choice, TFormatSettings.Invariant), TFormatSettings.Invariant), Choice];
    end;
    gxkBoolean: Result:=[IfThen(ANow = 'true', 'false', 'true')];
    gxkEnum, gxkSet: Result:=AProp.Choices;
    gxkColor: Result:=['#12345678', '#123456FF'];
    gxkList: Result:=['One|Two \| half|Three'];
    gxkDate: Result:=['2026-03-04'];
    gxkNumbers: Result:=['3,4', '3,4,5,6', '0.25,0.75'];
    gxkImage: Result:=['#102030FF'];
  end;
end;

{ These need content or a running window. ContentTests covers the ones that a
  layout can set. }
function NeedsContent(const AElement, AName: String): Boolean;
begin
  Result:=MatchStr(AName, ['selectedIndex', 'itemIndex', 'scrollX', 'scrollY', 'scrollOffset', 'caretIndex', 'cursorIndex',
    'selectedID', 'activeTrack', 'playhead', 'playheadTime', 'droppedDown', 'windowState', 'directory']) OR
    MatchStr(AElement + '.' + AName, ['textureviewer.zoom', 'wheelpicker.wrap', 'timepicker.time', 'colorpicker.text', 'datepicker.text',
      'numericedit.text', 'angleedit.text', 'spinedit.text', 'delaybutton.autoRepeat',
      { Decided by the control itself. The focus of a page indicator follows interactive,
        and an inspector measures its content. }
      'segmentedbutton.autoRepeat', 'richtooltip.visible', 'pageindicator.canFocus', 'pageindicator.tabStop', 'propertyinspector.contentHeight']);
end;

procedure TestContent(const AElement, AAttribute, AValue, AContent, AProperty, AExpected: String);
var
  Control: TGuiControl;
  Got: String;
begin
  Got:='';
  try
    Control:=Loader.LoadFromString('<' + AElement + ' width="200" height="60" ' + AAttribute + '="' + AValue + '" ' + AContent + '</' + AElement + '>');
    try
      GuiApplyTheme(Control, GuiDarkTheme);
      if NOT TGuiXmlProperties.Read(Control, AProperty, Got) then
        Got:='unreadable';
    finally
      Control.Free;
    end;
  except
    on E: Exception do Got:=E.Message;
  end;
  Check(Got = AExpected, AElement + ' ' + AAttribute + '="' + AValue + '" gives ' + AProperty + ' ' + Got);
end;

procedure TestElement(const AName: String; var ATotal: Integer; var AMissing: String);
var
  Probe, Control: TGuiControl;
  Prop: TGuiXmlProperty;
  Now, Value, Got, Problem: String;
  Done: Boolean;
begin
  Probe:=TGuiXmlLoader.ElementClass(AName).Create;
  try
    for Prop IN TGuiXmlProperties.List(Probe.ClassType) do
    begin
      if (Prop.Kind IN [gxkAction, gxkControl, gxkEvent]) OR (Prop.TypeName = 'Pointer') OR (Prop.TypeName = 'TGuiTexture') OR
        NeedsContent(AName, Prop.Name) then
        Continue;
      Inc(ATotal);
      if NOT TGuiXmlProperties.Read(Probe, Prop.Name, Now) then
      begin
        AMissing:=AMissing + sLineBreak + '  ' + AName + '.' + Prop.Name + ' cannot be read';
        Continue;
      end;
      Done:=False;
      Problem:='';
      for Value IN Candidates(Prop, Now) do
      begin
        if Value = Now then
          Continue;
        try
          Control:=Loader.LoadFromString('<' + AName + ' ' + Prop.Name + '="' + Escape(Value) + '"/>');
          try
            GuiApplyTheme(Control, GuiDarkTheme);
            TGuiXmlProperties.Read(Control, Prop.Name, Got);
            Done:=Got = Value;
            if NOT Done then
              Problem:=Problem + ' ' + Value + '->' + Got;
          finally
            Control.Free;
          end;
        except
          on E: Exception do Problem:=Problem + ' ' + Value + ': ' + E.Message;
        end;
        if Done then
          Break;
      end;
      if NOT Done then
        AMissing:=AMissing + sLineBreak + '  ' + AName + '.' + Prop.Name + ' (' + Prop.Owner + ') was ' + Now + Copy(Problem, 1, 160);
    end;
  finally
    Probe.Free;
  end;
end;

procedure ContentTests;
const
  LIST = 'items="One|Two|Three|Four|Five|Six|Seven|Eight|Nine">';
  ROWS = '><column caption="A"/><row c0="1"/><row c0="2"/><row c0="3"/><row c0="4"/><row c0="5"/><row c0="6"/>';
var
  Name: String;
begin
  for Name IN ['listbox', 'checklistbox', 'switchlistbox', 'imagelistbox', 'combobox', 'imagecombobox', 'dropdownbutton',
    'segmentedbutton', 'tabcontrol', 'menubar'] do
    TestContent(Name, 'selectedIndex', '2', LIST, 'selectedIndex', '2');
  for Name IN ['radiogroup', 'wheelpicker'] do
    TestContent(Name, 'itemIndex', '2', LIST, 'itemIndex', '2');
  for Name IN ['listbox', 'checklistbox', 'switchlistbox', 'imagelistbox'] do
    TestContent(Name, 'scrollY', '12', LIST, 'scrollY', '12');
  TestContent('treeview', 'selectedIndex', '1', '><node caption="A"><node caption="B"/></node>', 'selectedIndex', '1');
  TestContent('treeview', 'scrollY', '20', '><node caption="A"/><node caption="B"/><node caption="C"/><node caption="D"/><node caption="E"/>',
    'scrollY', '20');
  TestContent('listview', 'selectedIndex', '1', ROWS, 'selectedIndex', '1');
  TestContent('listview', 'scrollY', '20', ROWS, 'scrollY', '20');
  TestContent('datagrid', 'scrollY', '20', ROWS, 'scrollY', '20');
  TestContent('thumbnaillist', 'selectedIndex', '1', '><item caption="A" subText="x"/><item caption="B"/>', 'selectedIndex', '1');
  TestContent('pagecontrol', 'selectedIndex', '1', '><page caption="A"/><page caption="B"/>', 'selectedIndex', '1');
  TestContent('pageindicator', 'selectedIndex', '1', 'count="3">', 'selectedIndex', '1');
  TestContent('tagedit', 'selectedIndex', '1', '><tag text="A" color="#102030"/><tag text="B"/>', 'selectedIndex', '1');
  TestContent('curveeditor', 'selectedIndex', '1', '><point time="0.2" value="0.1"/><point time="0.6" value="0.5" mode="linear"/>',
    'selectedIndex', '1');
  TestContent('chatbox', 'selectedIndex', '1', '><incoming text="A"/><outgoing text="B"/>', 'selectedIndex', '1');
  TestContent('documenttabs', 'selectedID', 'b', '><document id="a"/><document id="b"/>', 'selectedID', 'b');
  TestContent('keyframeeditor', 'activeTrack', '1', '><track caption="A"/><track caption="B"/>', 'activeTrack', '1');
  TestContent('waveform', 'playhead', '2', 'samples="0,0.5,1,0.5">', 'playhead', '2');
  TestContent('plot', 'cursorIndex', '2', 'samples="0,0.5,1,0.5">', 'cursorIndex', '2');
  TestContent('edit', 'caretIndex', '2', 'text="Hello">', 'caretIndex', '2');
  TestContent('memo', 'caretIndex', '2', 'text="Hello">', 'caretIndex', '2');
  TestContent('memo', 'scrollY', '10', 'lines="A|B|C|D|E|F">', 'scrollY', '10');
  TestContent('scrollbox', 'scrollY', '30', '><panel width="400" height="300"/>', 'scrollY', '30');
  TestContent('scrollbox', 'scrollX', '30', '><panel width="400" height="300"/>', 'scrollX', '30');
  TestContent('tabcontrol', 'scrollOffset', '30', 'tabWidth="100" ' + LIST, 'scrollOffset', '30');
  TestContent('wheelpicker', 'wrap', 'false', LIST, 'wrap', 'false');
  TestContent('datepicker', 'date', '2026-03-04', '>', 'text', '2026-03-04');
  TestContent('numericedit', 'value', '2.5', '>', 'text', '2.50');
  TestContent('spinedit', 'value', '25', '>', 'text', '25');
end;

{ Things that involve more than one control or the application. }
procedure BehaviourTests;
var
  Root, Item: TGuiControl;
  Tree: TGuiTreeView;
  Menu: TGuiMenuBar;
  Graph: TGuiNodeEditor;
  Target: TGuiSplitter;
begin
  Loader.EventTarget:=App;
  Root:=Loader.LoadFromString('<panel width="400" height="300" padding="5">' +
    '<button name="Go" action="save" onMouseEnter="Clicked" x="10" y="10" width="80" height="30" anchors="top,right" margin="1,2,3,4" ' +
    'textColor="#010203" style.cornerRadius="9" icon="disk.png; 4"/>' +
    '<splitter name="Split" targetControl="Side" x="100" width="6" height="100"/><panel name="Side" popupMenu="Pop" width="90" height="100"/>' +
    '<popupmenu name="Pop"><menuitem caption="A" checked="true" shortcut="Ctrl+Shift+S"/><separator/>' +
    '<menuitem caption="B"><menuitem caption="C"/></menuitem></popupmenu>' +
    '</panel>');
  try
    Item:=GuiXmlFindControl(Root, 'Go');
    Check((TGuiButton(Item).Action = App.Resolve('save')) AND (Item.Caption = 'Save'), 'action attribute links an action');
    Check(Item.Anchors = [ganTop, ganRight], 'anchors');
    Check((Item.Margin.Left = 1) AND (Item.Margin.Bottom = 4) AND (Root.Padding.Right = 5), 'margin and padding');
    Check((TGuiButton(Item).Icon.Kind = gdkNineSlice) AND (TGuiButton(Item).Icon.Slice.Left = 4), 'image with slices');
    Item.OnMouseEnter(Item);
    Check(App.Clicks = 1, 'event attribute calls the method');
    GuiApplyTheme(Root, GuiDarkTheme);
    GuiApplyTheme(Root, GuiWin11LightTheme);
    Check((Item.TextColor.B = 3) AND (Item.Style.CornerRadius = 9) AND (Root.Padding.Left = 5), 'explicit values outlive a theme change');
    Target:=TGuiSplitter(GuiXmlFindControl(Root, 'Split'));
    Check(Target.TargetControl = GuiXmlFindControl(Root, 'Side'), 'reference to a control further down');
    Check(Target.TargetControl.PopupMenu = GuiXmlFindControl(Root, 'Pop'), 'popup menu reference');
    with TGuiPopupMenu(Target.TargetControl.PopupMenu).Menu do
      Check((Count = 3) AND Items[0].Checked AND (Items[0].ShortcutKey = Ord('S')) AND (Items[0].ShortcutModifiers = [gemCtrl, gemShift]) AND
        Items[1].Separator AND (Items[2][0].Caption = 'C'), 'menu items, shortcuts and submenus');
    Root.Arrange(GuiRect(0, 0, 400, 300));
    Root.Arrange(GuiRect(0, 0, 500, 300));
    Check(Item.Bounds.Left = 110, 'right anchor follows the parent');
  finally
    Root.Free;
  end;
  Check(ContainsStr(LoadError('<button onClick="Missing"/>'), 'no public method'), 'unknown method fails');
  Check(ContainsStr(LoadError('<button onClick="Wrong"/>'), 'does not match'), 'method with other parameters fails');
  Loader.EventTarget:=nil;
  Check(LoadError('<button onClick="Missing"/>') = '', 'events are optional without a target');
  Check(ContainsStr(LoadError('<button action="nothing"/>'), 'Unknown action'), 'unknown action fails');
  Check(ContainsStr(LoadError('<splitter targetControl="Nobody"/>'), 'no control called'), 'unknown reference fails');
  Check(ContainsStr(LoadError('<panel padding="1,2"/>'), 'padding'), 'errors name the attribute');
  Check(LoadError('<panel somethingElse="1"/>') = '', 'attributes for the application are left alone');
  Check(ContainsStr(LoadError('<button textColor="red"/>'), 'textColor') AND (LoadError('<button textColor="auto"/>') = ''), 'colors');

  Tree:=TGuiTreeView(Loader.LoadFromString('<treeview><node caption="A" expanded="false"><node caption="B"/></node><node text="C"/></treeview>'));
  Check((Tree.NodeCount = 3) AND NOT Tree.Nodes[0].Expanded AND (Tree.Nodes[1].Level = 1) AND (Tree.Nodes[2].Text = 'C'), 'tree nodes');
  Tree.Free;
  Menu:=TGuiMenuBar(Loader.LoadFromString('<menubar popupItemHeight="44"><menu caption="File">' +
    '<item caption="Open" onClick="x"/></menu><menu caption="Edit"/></menubar>'));
  Check(Menu.PopupItemHeight = 44, 'touch-sized popup rows');
  Check((Menu.Items.Count = 2) AND (Menu.Items[1] = 'Edit'), 'menu bar');
  Menu.Free;
  Graph:=TGuiNodeEditor(Loader.LoadFromString('<nodeeditor><graphnode id="a" caption="A"><output caption="Out" type="n"/></graphnode>' +
    '<graphnode id="b" caption="B" x="200"><input caption="In" type="n"/></graphnode><link from="a" to="b"/></nodeeditor>'));
  Check((Graph.NodeCount = 2) AND (Graph.LinkCount = 1), 'graph nodes and links');
  Graph.Free;
  Item:=Loader.LoadFromString('<icontoolbar><tool name="New" caption="New" glyph="new" group="1" checkable="true"/></icontoolbar>');
  Check((TGuiToolButton(GuiXmlFindControl(Item, 'New')).Glyph = gtgNew) AND TGuiToolButton(GuiXmlFindControl(Item, 'New')).Checkable, 'tools');
  Item.Free;
  Item:=Loader.LoadFromString('<logview><entry level="warning" text="Hot"/></logview>');
  Check(TGuiLogView(Item).EntryCount = 1, 'log entries');
  Item.Free;
  Item:=Loader.LoadFromString('<listbox items="A \| B|C"/>');
  Check((TGuiListBox(Item).Items.Count = 2) AND (TGuiListBox(Item).Items[0] = 'A | B'), 'escaped separator');
  Item.Free;
  Item:=Loader.LoadFromString('<listview multiSelect="true"><column caption="A"/><row c0="1" selected="true"/><row c0="2" selected="true"/></listview>');
  Check(TGuiListView(Item).SelectedCount = 2, 'selected rows');
  Item.Free;
end;

var
  Name, Missing: String;
  Total, Shortcut: Integer;
  Mods: TGuiEventModifiers;
begin
  App:=TApp.Create;
  Loader:=TGuiXmlLoader.Create;
  try
    Loader.OnResolveAction:=App.Resolve;
    Loader.OnResolveImage:=App.Image;
    Check(GuiXmlParseShortcut('Primary+S', Shortcut, Mods) AND (Mods = [gemPrimary]), 'platform shortcut from XML');
    Check(GuiXmlParseShortcut('Cmd+S', Shortcut, Mods) AND (Mods = [gemMeta]), 'Command shortcut from XML');
    Check(GuiXmlParseShortcut('Meta+Ctrl+S', Shortcut, Mods) AND (Mods = [gemMeta, gemCtrl]), 'raw Meta and Ctrl from XML');
    Total:=0;
    Missing:='';
    for Name IN TGuiXmlLoader.ElementNames do
      TestElement(Name, Total, Missing);
    Check(Missing = '', IntToStr(Total) + ' properties of ' + IntToStr(Length(TGuiXmlLoader.ElementNames)) + ' elements load from XML' + Missing);
    ContentTests;
    BehaviourTests;
  finally
    Loader.Free;
    App.Free;
  end;
  if Failures > 0 then
    Halt(1);
end.
