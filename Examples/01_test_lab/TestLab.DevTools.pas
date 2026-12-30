unit TestLab.DevTools;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.DevTools,
  PasSDL3.GUI.DevTools.Theme, PasSDL3.GUI.DevTools.Resources;

type
  TInspectorDemo = class(TGuiPanel)
  private
    FTools: TGuiDevTools;
    FDesigner: TGuiThemeDesigner;
    FHost: TGuiSDL3Host;
    FCatalog: TGuiResourceCatalog;
    FViews, FPresets: TGuiSegmentedButton;
    FTree, FReport: TGuiListBox;
    FSample: TGuiPanel;
    FLabel: TGuiLabel;
    FText, FAccent: TGuiColorPicker;
    FRadius: TGuiNumericEdit;
    FCompare, FHandled, FOutline: TGuiCheckBox;
    FUndo, FRedo, FReload, FPick: TGuiButton;
    FHint: TGuiLabel;
    FFileName: String;
    FSync: Boolean;
    FOriginalPreset: Integer;
    procedure SyncDesigner;
    procedure ChangeTheme(Sender: TGuiControl);
    procedure Click(Sender: TGuiControl);
    procedure ReadTree(AAll: Boolean);
    procedure ShowView(Sender: TGuiControl);
  public
    constructor CreateDemo(AHost: TGuiSDL3Host; ACatalog: TGuiResourceCatalog);
    destructor Destroy; override;
    procedure ResetTheme(const ATheme: TGuiTheme; APreset: Integer);
    procedure Activate(AEnabled: Boolean);
    procedure Refresh;
    function Exercise: Boolean;
  end;

implementation

type
  TShortcutSample = class(TGuiButton)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

procedure TShortcutSample.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = [gemCtrl]) AND (AEvent.KeyCode = Ord('s')) then
    AEvent.Handled:=True
  else inherited;
end;

constructor TInspectorDemo.CreateDemo(AHost: TGuiSDL3Host; ACatalog: TGuiResourceCatalog);
var
  SampleButton: TShortcutSample;
  Box: TGuiPanel;
  procedure Place(C: TGuiControl; X, Y, W, H: Integer);
  begin
    Add(C);
    C.Bounds:=GuiRect(X, Y, W, H);
  end;

  function Button(const Caption: String; X, Y, W, ID: Integer): TGuiButton;
  begin
    Result:=TGuiButton.Create;
    Place(Result, X, Y, W, 30);
    Result.Caption:=Caption;
    Result.Tag:=ID;
    Result.OnClick:=Click;
  end;

  function Toggle(const Caption: String; X, W: Integer): TGuiCheckBox;
  begin
    Result:=TGuiCheckBox.Create;
    Place(Result, X, 16, W, 30);
    Result.Caption:=Caption;
    Result.OnChange:=ShowView;
  end;

  procedure Title(const Caption: String; X, Y, W: Integer);
  var
    L: TGuiLabel;
  begin
    L:=TGuiLabel.Create;
    Place(L, X, Y, W, 24);
    L.FontName:='inspector-heading';
    L.Caption:=Caption;
  end;
begin
  inherited Create;
  FHost:=AHost;
  FCatalog:=ACatalog;
  Bounds:=GuiRect(18, 716, 966, 590);
  FPick:=Button('Pick control', 16, 16, 132, 1);
  Button('Sample tree', 156, 16, 132, 2);
  Button('All windows', 296, 16, 132, 3);
  FOutline:=Toggle('Outline', 446, 108);
  FHandled:=Toggle('Handled only', 554, 146);
  FCompare:=Toggle('Compare original', 712, 220);
  FOutline.Checked:=True;

  Title('CONTROL TREE', 16, 58, 280);
  FTree:=TGuiListBox.Create;
  Place(FTree, 16, 88, 300, 240);
  FTree.FontName:='inspector';
  FTree.OnSelect:=ShowView;
  FViews:=TGuiSegmentedButton.Create;
  Place(FViews, 330, 54, 620, 30);
  FViews.Items.Add('Layout');
  FViews.Items.Add('Events');
  FViews.Items.Add('Focus');
  FViews.Items.Add('Frame');
  FViews.Items.Add('Resources');
  FViews.SelectedIndex:=0;
  FViews.OnChange:=ShowView;
  FReport:=TGuiListBox.Create;
  Place(FReport, 330, 88, 620, 240);
  FReport.FontName:='lab-output';

  Title('PREVIEW', 16, 342, 280);
  FSample:=TGuiPanel.Create;
  Place(FSample, 16, 372, 300, 148);
  FSample.Name:='Preview';
  Box:=TGuiPanel.Create;
  FSample.Add(Box);
  Box.Name:='Clip';
  Box.ClipChildren:=True;
  Box.Bounds:=GuiRect(14, 14, 170, 40);
  FLabel:=TGuiLabel.Create;
  Box.Add(FLabel);
  FLabel.Name:='Title';
  FLabel.Bounds:=GuiRect(10, 4, 246, 32);
  FLabel.Caption:='Session notes and revisions';
  FLabel.FontName:='inspector-heading';
  FLabel.Padding:=GuiBox(2);
  FLabel.Margin:=GuiBox(3);
  SampleButton:=TShortcutSample.Create;
  FSample.Add(SampleButton);
  SampleButton.Name:='Save';
  SampleButton.Bounds:=GuiRect(14, 80, 270, 36);
  SampleButton.Caption:='Focus here and press Ctrl+S';
  SampleButton.StyleClass:='Primary';

  Title('THEME DESIGNER', 330, 342, 200);
  FPresets:=TGuiSegmentedButton.Create;
  Place(FPresets, 520, 338, 430, 30);
  FPresets.Items.Add('Dark');
  FPresets.Items.Add('Reactor');
  FPresets.Items.Add('Studio');
  FPresets.Items.Add('Win Light');
  FPresets.Items.Add('Win Dark');
  FPresets.Items.Add('Win 95');
  FPresets.Items.Add('Board');
  FPresets.Items.Add('Pixel');
  FPresets.OnChange:=ChangeTheme;
  Title('Text', 330, 380, 125);
  Title('Accent', 544, 380, 125);
  Title('Corner radius', 758, 380, 188);
  FText:=TGuiColorPicker.Create;
  Place(FText, 330, 408, 202, 32);
  FText.OnChange:=ChangeTheme;
  FAccent:=TGuiColorPicker.Create;
  Place(FAccent, 544, 408, 202, 32);
  FAccent.OnChange:=ChangeTheme;
  FRadius:=TGuiNumericEdit.Create;
  Place(FRadius, 758, 408, 192, 32);
  FRadius.SetRange(0, 18);
  FRadius.Decimals:=1;
  FRadius.Increment:=0.5;
  FRadius.OnChange:=ChangeTheme;
  FUndo:=Button('Undo', 330, 466, 100, 4);
  FRedo:=Button('Redo', 438, 466, 100, 5);
  Button('Revert', 546, 466, 100, 6);
  Button('Export INI', 664, 466, 136, 7);
  FReload:=Button('Reload INI', 808, 466, 142, 8);
  FHint:=TGuiLabel.Create;
  Place(FHint, 16, 538, 930, 30);
  FHint.StyleClass:='Muted';
  FHint.Caption:='The title extends beyond its parent. Pick a control or select a tree row to inspect its bounds.';
end;

destructor TInspectorDemo.Destroy;
begin
  FTools.Free;
  FDesigner.Free;
  inherited;
end;

procedure TInspectorDemo.Activate(AEnabled: Boolean);
begin
  if NOT AEnabled then
  begin
    FreeAndNil(FTools);
    Exit;
  end;
  if Assigned(FTools) then Exit;
  FTools:=TGuiDevTools.Create(FHost.Context);
  FTools.Outline:=FOutline.Checked;
  FTools.HandledOnly:=FHandled.Checked;
  ReadTree(False);
end;

procedure TInspectorDemo.ResetTheme(const ATheme: TGuiTheme; APreset: Integer);
begin
  if Assigned(FDesigner) AND (FOriginalPreset = APreset) then FDesigner.Refresh
  else
  begin
    FOriginalPreset:=APreset;
    FreeAndNil(FDesigner);
    FDesigner:=TGuiThemeDesigner.Create(FSample, ATheme);
  end;
  FReport.ItemHeight:=23;
  FTree.ItemHeight:=28;
  SyncDesigner;
end;

procedure TInspectorDemo.SyncDesigner;
var
  Background: String;
begin
  FSync:=True;
  try
    Background:=GuiColorToHex(FDesigner.Current.WindowBackground);
    if Background = GuiColorToHex(GuiStudioTheme.WindowBackground) then FPresets.SelectedIndex:=2
    else if Background = GuiColorToHex(GuiReactorTheme.WindowBackground) then FPresets.SelectedIndex:=1
    else if Background = GuiColorToHex(GuiWin11LightTheme.WindowBackground) then FPresets.SelectedIndex:=3
    else if Background = GuiColorToHex(GuiWin11DarkTheme.WindowBackground) then FPresets.SelectedIndex:=4
    else if Background = GuiColorToHex(GuiWallboardTheme.WindowBackground) then FPresets.SelectedIndex:=6
    else if FDesigner.Current.PixelEdges then FPresets.SelectedIndex:=7
    else if FDesigner.Current.ClassicEdges then FPresets.SelectedIndex:=5
    else FPresets.SelectedIndex:=0;
    FText.SelectedColor:=FDesigner.Current.Text;
    FAccent.SelectedColor:=FDesigner.Current.PrimaryAccent;
    FRadius.Value:=FDesigner.Current.Metrics.ControlCornerRadius;
    FCompare.Checked:=FDesigner.Comparing;
    FUndo.Enabled:=FDesigner.History.CanUndo;
    FRedo.Enabled:=FDesigner.History.CanRedo;
    FReload.Enabled:=FFileName <> '';
  finally
    FSync:=False;
  end;
end;

procedure TInspectorDemo.ChangeTheme(Sender: TGuiControl);
var
  Theme: TGuiTheme;
  Metrics: TGuiThemeMetrics;
begin
  if FSync OR NOT Assigned(FDesigner) then Exit;
  Theme:=FDesigner.Current;
  if Sender = FText then Theme.Text:=FText.SelectedColor
  else if Sender = FAccent then Theme.PrimaryAccent:=FAccent.SelectedColor
  else if Sender = FRadius then
  begin
    Metrics:=Theme.Metrics;
    Metrics.ControlCornerRadius:=FRadius.Value;
    Theme.Metrics:=Metrics;
  end
  else if Sender = FPresets then
    case FPresets.SelectedIndex of
      0: Theme:=GuiDarkTheme;
      1: Theme:=GuiReactorTheme;
      2: Theme:=GuiStudioTheme;
      3: Theme:=GuiWin11LightTheme;
      4: Theme:=GuiWin11DarkTheme;
      5: Theme:=GuiWin95Theme;
      6: Theme:=GuiWallboardTheme;
      7: Theme:=GuiPixelTheme;
    end;
  FDesigner.Edit(Theme);
  SyncDesigner;
end;

procedure TInspectorDemo.Click(Sender: TGuiControl);
var
  FileName: String;
begin
  if NOT Assigned(FTools) then Exit;
  try
    case Sender.Tag of
      1: FTools.Picking:=NOT FTools.Picking;
      2: ReadTree(False);
      3: ReadTree(True);
      4: FDesigner.History.Undo;
      5: FDesigner.History.Redo;
      6: FDesigner.Revert;
      7:
      begin
        FileName:=ExtractFilePath(ParamStr(0)) + 'Preview-' + FormatDateTime('yyyymmdd-hhnnss-zzz', Now) + '.ini';
        FDesigner.Save(FileName);
        FFileName:=FileName;
        FHint.Caption:='Exported ' + FileName;
      end;
      8:
      begin
        FDesigner.Load(FFileName);
        FHint.Caption:='Loaded ' + FFileName;
      end;
    end;
    SyncDesigner;
    Refresh;
  except
    on E: Exception do FHint.Caption:=E.Message;
  end;
end;

procedure TInspectorDemo.ReadTree(AAll: Boolean);
begin
  FSync:=True;
  try
    if AAll then FTools.RefreshTree else FTools.RefreshTree(FSample);
    FTree.Items.Text:=FTools.Tree.Text;
    if AAll then FTree.SelectedIndex:=-1 else FTree.SelectedIndex:=2;
    FTree.ScrollY:=0;
  finally
    FSync:=False;
  end;
  ShowView(FTree);
end;

procedure TInspectorDemo.ShowView(Sender: TGuiControl);
begin
  if FSync OR NOT Assigned(FTools) then Exit;
  if Sender = FTree then FTools.Choose(FTree.SelectedIndex);
  if Sender = FCompare then FDesigner.Comparing:=FCompare.Checked;
  FTools.Outline:=FOutline.Checked;
  FTools.HandledOnly:=FHandled.Checked;
  FReport.ScrollY:=0;
  Refresh;
end;

procedure TInspectorDemo.Refresh;
var
  Lines: TStringList;
  I: Integer;
  Offset: TGuiFloat;
begin
  if NOT Assigned(FTools) then Exit;
  if (FTree.SelectedIndex >= 0) AND (FTree.SelectedIndex < FTools.Tree.Count) AND
    (TGuiControlRef(FTools.Tree.Objects[FTree.SelectedIndex]).Control <> FTools.Selected) then
  begin
    FSync:=True;
    try
      FTree.SelectedIndex:=-1;
    finally
      FSync:=False;
    end;
  end;
  if FTools.Picking then FPick.Caption:='Esc to cancel' else FPick.Caption:='Pick control';
  Lines:=TStringList.Create;
  try
    case FViews.SelectedIndex of
      0: FTools.Describe(Lines);
      1: for I:=FTools.Events.Count - 1 downto 0 do Lines.Add(FTools.Events[I]);
      2: FTools.DescribeFocus(Lines);
      3:
      begin
        FTools.DescribeFrame(FHost.FrameStats, Lines);
        Lines.AddStrings(FTools.PaintSamples);
      end;
      4: GuiDescribeResources(FCatalog, FHost.Canvas.Fonts, FHost.FontRenderer, Lines);
    end;
    if Lines.Text <> FReport.Items.Text then
    begin
      Offset:=FReport.ScrollY;
      FReport.Items.Assign(Lines);
      FReport.ScrollY:=Offset;
    end;
  finally
    Lines.Free;
  end;
end;

function TInspectorDemo.Exercise: Boolean;
var
  E: TGuiEvent;
  R: TGuiRect;
  C: TGuiControl;
begin
  FViews.SelectedIndex:=0;
  FTools.HandledOnly:=False;
  FTools.Picking:=True;
  E:=Default(TGuiEvent);
  E.Button:=gmbLeft;
  R:=FLabel.AbsoluteBounds;
  E.Position:=GuiPoint(R.Left + 12, R.Top + 10);
  E.Kind:=gekMouseDown;
  FHost.Context.ProcessEvent(E);
  E.Kind:=gekMouseUp;
  E.Handled:=False;
  FHost.Context.ProcessEvent(E);
  Result:=(FTools.Selected = FLabel) AND FTools.Inspect.Clipped AND (FPresets.SelectedIndex = FOriginalPreset);
  C:=FSample.Children[1];
  FHost.Context.SetFocus(C);
  E.Kind:=gekKeyDown;
  E.Handled:=False;
  E.Modifiers:=[gemCtrl];
  E.KeyCode:=Ord('s');
  FHost.Context.ProcessEvent(E);
  Result:=Result AND (Pos('TShortcutSample  handled', FTools.Events.Text) > 0) AND (FTools.SelectedPrimitives > 0);
  FHost.Context.ClearFocus;
  FViews.SelectedIndex:=4;
  Refresh;
  Result:=Result AND (Pos('registered regions', FReport.Items.Text) > 0) AND (Pos('body', FReport.Items.Text) > 0);
  FViews.SelectedIndex:=0;
  Refresh;
end;

end.
