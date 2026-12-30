program LayoutXmlTests;

{$APPTYPE CONSOLE}

uses
  SysUtils, PasSDL3.GUI.Loader.DOM, PasSDL3.GUI, PasSDL3.GUI.Loader.XML;

var
  Failures: Integer;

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

procedure TestPages(ALoader: TGuiXmlLoader; ARoot: TGuiPanel);
var
  Pages: TGuiPageControl;
  Failed: Boolean;
begin
  Pages:=TGuiPageControl(ALoader.LoadFromString('<pagecontrol width="300" height="200" selectedIndex="1">' +
    '<page name="First" caption="One"><button name="Inner" caption="Go"/></page><page name="Second" caption="Two"/></pagecontrol>', ARoot));
  Check(Pages.PageCount = 2, 'XML pages register with their page control');
  if Pages.PageCount = 2 then
  begin
    Check((Pages.Pages[0].Name = 'First') AND (Pages.Pages[0].Caption = 'One') AND (Pages.Pages[0].ChildCount = 1), 'page attributes and children');
    Check((Pages.SelectedIndex = 1) AND Pages.Pages[1].Visible AND NOT Pages.Pages[0].Visible, 'initial page');
  end;
  Failed:=False;
  try
    ALoader.LoadFromString('<pagecontrol><page caption="One"><slider orientation="bad"/></page></pagecontrol>', ARoot);
  except
    on E: EArgumentException do Failed:=True;
  end;
  Check(Failed AND (ARoot.ChildCount = 1), 'failed page load frees the partial tree');
end;

procedure TestDecimals(ALoader: TGuiXmlLoader; ARoot: TGuiPanel);
var
  Saved: Char;
  Slider: TGuiSlider;
begin
  Saved:=FormatSettings.DecimalSeparator;
  FormatSettings.DecimalSeparator:=',';
  try
    Slider:=nil;
    try
      Slider:=TGuiSlider(ALoader.LoadFromString('<slider x="10.5" width="120" minValue="0" maxValue="1" value="0.25" stepSize="0.05"/>', ARoot));
    except
      on E: Exception do WriteLn(E.ClassName + ': ' + E.Message);
    end;
    Check(Assigned(Slider) AND (Abs(Slider.Value - 0.25) < 0.0001) AND (Slider.Bounds.Left = 10.5), 'decimal point with a comma locale');
    Slider:=nil;
    try
      Slider:=TGuiSlider(ALoader.LoadFromString('<slider width="120" maxValue="1" value="0,75"/>', ARoot));
    except
      on E: Exception do WriteLn(E.ClassName + ': ' + E.Message);
    end;
    Check(Assigned(Slider) AND (Abs(Slider.Value - 0.75) < 0.0001), 'existing files with a local decimal separator');
  finally
    FormatSettings.DecimalSeparator:=Saved;
  end;
end;

procedure TestAnchors(ALoader: TGuiXmlLoader);
var
  Window: TGuiPanel;
  Form: TGuiControl;
  R: TGuiRect;
begin
  Window:=TGuiPanel.Create;
  try
    Form:=ALoader.LoadFromString('<gui width="400" height="300"><panel x="290" y="190" width="100" height="100" anchors="right,bottom"/>' +
      '<panel x="10" y="10" width="380" height="50" anchors="left,top,right"/></gui>', Window);
    Form.Align:=gaClient;
    Window.Padding:=GuiBox(0);
    Window.Arrange(GuiRect(0, 0, 640, 480));
    R:=Form.Children[0].Bounds;
    Check((Abs(R.Left - 530) < 0.1) AND (Abs(R.Top - 370) < 0.1), 'anchors keep the distances of the designed size');
    Window.Arrange(GuiRect(0, 0, 500, 350));
    Check(Abs(Form.Children[1].Bounds.Width - 480) < 0.1, 'an anchored width follows the form');
  finally
    Window.Free;
  end;
end;

procedure TestTitleBar(ALoader: TGuiXmlLoader);
var
  Form: TGuiControl;
  Bar: TGuiTitleBar;
begin
  Form:=ALoader.LoadFromString('<gui width="700" height="300"><titlebar align="top" height="46" caption="Studio" icon="#7060FF">' +
    '<menubar align="left" autoSize="true" height="30"><menu caption="File"/><menu caption="View"/></menubar>' +
    '<button align="right" width="90" height="28" caption="Live"/></titlebar></gui>');
  try
    Bar:=TGuiTitleBar(Form.Children[0]);
    Check((Bar.Caption = 'Studio') AND (Bar.Icon.Kind = gdkBrush), 'title bar with a logo');
    Check((Bar.Children[Bar.ChildCount - 2] IS TGuiMenuBar) AND
      (Bar.Children[Bar.ChildCount - 1].Bounds.Left > Bar.Children[Bar.ChildCount - 2].Bounds.Left + 100), 'menu on the left, button on the right');
  finally
    Form.Free;
  end;
end;

function GuiXmlTool(AForm: TGuiControl; AAlign: TGuiAlign): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;
  for I:=0 to AForm.ChildCount - 1 do
    if (AForm.Children[I] IS TGuiToolWindow) AND (AForm.Children[I].Align = AAlign) then Result:=AForm.Children[I];
end;

procedure TestToolWindow(ALoader: TGuiXmlLoader);
var
  Form: TGuiControl;
  Tool: TGuiToolWindow;
begin
  Form:=ALoader.LoadFromString('<gui width="640" height="440"><toolwindow x="40" y="56" width="220" height="260" title="Tools"/>' +
    '<toolwindow align="left" width="180" height="260"/><toolwindow/></gui>');
  try
    Tool:=TGuiToolWindow(GuiXmlTool(Form, gaNone));
    Check(Assigned(Tool) AND (Tool.Bounds.Left = 40) AND (Tool.Bounds.Top = 56) AND (Tool.Bounds.Width = 220) AND
      (Tool.Bounds.Height = 260) AND Tool.ShowTitleBar AND (Tool.WindowMode = gdwmMovable), 'a tool window floats at its position');
    Tool:=TGuiToolWindow(GuiXmlTool(Form, gaLeft));
    Check(Assigned(Tool) AND (Tool.Bounds.Width = 180) AND (Tool.WindowMode = gdwmEmbedded), 'a tool window docks at an edge');
    Tool:=TGuiToolWindow(GuiXmlTool(Form, gaTop));
    Check(Assigned(Tool) AND (Tool.Bounds.Height = 36), 'a tool window without a place stays at the top');
    Check((Tool.Bounds.Left = 0) AND (Tool.Bounds.Width = 640) AND (GuiXmlTool(Form, gaLeft).Bounds.Top = 36),
      'a toolbar loaded after a side dock spans the form');
  finally
    Form.Free;
  end;
end;

procedure TestSplitTools(ALoader: TGuiXmlLoader);
var
  Form, Tool: TGuiControl;
  Failed: Boolean;
begin
  { The host comes later in the file. }
  Form:=ALoader.LoadFromString('<gui width="640" height="440"><toolwindow name="Lower" splitHost="Upper" splitEdge="bottom" width="200" height="120"/>' +
    '<toolwindow name="Upper" align="left" width="180" dockedTitleBar="true"/></gui>');
  try
    Tool:=GuiXmlTool(Form, gaNone);
    Check((TGuiToolWindow(Tool).SplitHost <> nil) AND (Tool.Bounds.Left = 0) AND (Tool.Bounds.Width = 180) AND (Tool.Bounds.Top = 320) AND
      (GuiXmlTool(Form, gaLeft).Bounds.Height = 320), 'two tool windows share a side');
  finally
    Form.Free;
  end;
  Failed:=False;
  try
    ALoader.LoadFromString('<gui width="640" height="440"><toolwindow splitHost="Missing"/></gui>').Free;
  except
    Failed:=True;
  end;
  Check(Failed, 'a missing split host is reported');
end;

procedure TestInputOptions(ALoader: TGuiXmlLoader);
var
  Form: TGuiControl;
  Combo: TGuiComboBox;
begin
  Form:=ALoader.LoadFromString('<gui><edit useDefaultPopup="false" caretBlink="false"/>' +
    '<listbox items="A|-|B" separatorText="-" selectedIndex="2"/>' +
    '<combobox items="A/First|-|B/Last" separatorText="-" actionCaption="+ New" columns="*,120:right" columnSeparator="/" showSelectedIcon="false"/>' +
    '<dropdownbutton items="A|-|B" separatorText="-"/></gui>');
  try
    Check(NOT TGuiEdit(Form.Children[0]).UseDefaultPopup AND NOT TGuiEdit(Form.Children[0]).CaretBlink, 'XML edit options');
    Check(TGuiListBox(Form.Children[1]).IsSeparator(1) AND (TGuiListBox(Form.Children[1]).SelectedIndex = 2), 'XML list divider');
    Combo:=TGuiComboBox(Form.Children[2]);
    Check(Combo.IsSeparator(1) AND (Combo.ActionCaption = '+ New'), 'XML combo divider and action');
    Check(NOT Combo.ShowSelectedIcon, 'XML combo can hide the selected icon');
    Check((Combo.ColumnCount = 2) AND (Combo.Text = 'A') AND (Combo.CellText[2, 1] = 'Last'), 'XML combo columns and separator');
    Check(TGuiDropDownButton(Form.Children[3]).IsSeparator(1), 'XML dropdown divider');
  finally
    Form.Free;
  end;
end;

procedure TestGame(ALoader: TGuiXmlLoader);
var Form: TGuiControl;
begin
  Form:=ALoader.LoadFromString('<gui><inventorygrid columns="3" slotCount="6" selectedIndex="2"/>' +
    '<radialmenu items="Fire|Ice" selectedIndex="1"/><dialoguechoices items="Yes|No"/>' +
    '<carousel items="Low|High"/><virtualjoystick dpad="true" deadZone="0.25"/>' +
    '<hotkeyedit allowDeviceButtons="true"/></gui>');
  try
    Check((TGuiInventoryGrid(Form.Children[0]).SlotCount = 6) AND (TGuiInventoryGrid(Form.Children[0]).Columns = 3)
      AND (TGuiInventoryGrid(Form.Children[0]).SelectedIndex = 2), 'XML inventory layout');
    Check((TGuiRadialMenu(Form.Children[1]).SelectedText = 'Ice') AND
      (TGuiDialogueChoices(Form.Children[2]).Items.Count = 2) AND
      (TGuiCarousel(Form.Children[3]).SelectedText = 'Low'), 'XML game choices');
    Check(TGuiVirtualJoystick(Form.Children[4]).DPad AND (TGuiVirtualJoystick(Form.Children[4]).DeadZone = 0.25)
      AND TGuiHotkeyEdit(Form.Children[5]).AllowDeviceButtons, 'XML game input options');
  finally
    Form.Free;
  end;
end;

procedure Run;
var
  Loader: TGuiXmlLoader;
  Root: TGuiPanel;
begin
  Loader:=TGuiXmlLoader.Create;
  Root:=TGuiPanel.Create;
  try
    TestPages(Loader, Root);
    TestDecimals(Loader, Root);
    TestAnchors(Loader);
    TestTitleBar(Loader);
    TestToolWindow(Loader);
    TestSplitTools(Loader);
    TestInputOptions(Loader);
    TestGame(Loader);
  finally
    Root.Free;
    Loader.Free;
  end;
end;

begin
  Run;
  if Failures > 0 then ExitCode:=1;
end.
