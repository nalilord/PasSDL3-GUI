unit TestLab.Designer;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TTestLabDesigner = class(TGuiPanel)
  private
    FDesigner: TGuiDesignerSurface;
    FLayers: TGuiListBox;
    FStatus, FGeometry: TGuiLabel;
    FGrid, FSnap, FReadOnly: TGuiCheckBox;
    procedure AddButton(const ACaption: String; AX, AY, AWidth: Single; ATag: Integer);
    procedure Command(Sender: TGuiControl);
    procedure Changed(Sender: TGuiControl);
    procedure SelectLayer(Sender: TGuiControl);
    procedure Populate;
  public
    constructor Create; override;
  end;

implementation

procedure TTestLabDesigner.AddButton(const ACaption: String; AX, AY, AWidth: Single; ATag: Integer);
var Button: TGuiSpeedButton;
begin
  Button:=TGuiSpeedButton.Create;
  Button.Caption:=ACaption;
  Button.Bounds:=GuiRect(AX, AY, AWidth, 26);
  Button.StyleClass:='Quiet';
  Button.FontName:='inspector';
  Button.Tag:=ATag;
  Button.OnClick:=Command;
  Add(Button);
end;

constructor TTestLabDesigner.Create;
var LabelControl: TGuiLabel;
    I: Integer;
    CheckBox: TGuiCheckBox;
begin
  inherited;
  Bounds:=GuiRect(18, 86, 972, 510);
  AddButton('Undo', 0, 0, 46, 0);
  AddButton('Redo', 48, 0, 46, 1);
  AddButton('Copy', 108, 0, 46, 2);
  AddButton('Paste', 156, 0, 46, 3);
  AddButton('Delete', 204, 0, 54, 4);
  AddButton('Fit', 278, 0, 36, 5);
  AddButton('1:1', 316, 0, 36, 6);
  AddButton('Save', 372, 0, 46, 7);
  AddButton('Load', 420, 0, 46, 8);
  AddButton('Reset demo', 480, 0, 84, 9);
  for I:=0 to 2 do
  begin
    CheckBox:=TGuiCheckBox.Create;
    CheckBox.Bounds:=GuiRect(594 + I * 126, 0, 122, 26);
    CheckBox.FontName:='inspector';
    CheckBox.Tag:=20 + I;
    case I of
      0:
      begin
        FGrid:=CheckBox;
        CheckBox.Caption:='Grid';
        CheckBox.Checked:=True;
      end;
      1:
      begin
        FSnap:=CheckBox;
        CheckBox.Caption:='Snapping';
        CheckBox.Checked:=True;
      end;
      2:
      begin
        FReadOnly:=CheckBox;
        CheckBox.Caption:='Read only';
      end;
    end;
    CheckBox.OnChange:=Command;
    Add(CheckBox);
  end;
  FDesigner:=TGuiDesignerSurface.Create;
  FDesigner.Name:='Composition designer';
  FDesigner.FontName:='inspector';
  FDesigner.Bounds:=GuiRect(0, 38, 748, 384);
  Add(FDesigner);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='LAYERS';
  LabelControl.FontName:='inspector-heading';
  LabelControl.Bounds:=GuiRect(766, 38, 200, 22);
  Add(LabelControl);
  FLayers:=TGuiListBox.Create;
  FLayers.FontName:='inspector';
  FLayers.Bounds:=GuiRect(764, 68, 208, 174);
  FLayers.ItemHeight:=28;
  FLayers.OnSelect:=SelectLayer;
  Add(FLayers);
  AddButton('Forward', 764, 252, 98, 10);
  AddButton('Backward', 870, 252, 102, 11);
  AddButton('Lock / unlock', 764, 284, 208, 12);
  AddButton('Hide selected', 764, 316, 98, 13);
  AddButton('Show all', 870, 316, 102, 14);
  AddButton('Toggle overlap guard', 764, 348, 208, 15);
  FGeometry:=TGuiLabel.Create;
  FGeometry.Bounds:=GuiRect(764, 386, 208, 28);
  FGeometry.FontName:='inspector';
  Add(FGeometry);
  FStatus:=TGuiLabel.Create;
  FStatus.Bounds:=GuiRect(0, 432, 972, 22);
  FStatus.FontName:='inspector';
  Add(FStatus);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Drag elements or the eight handles. Ctrl+click adds selection; drag empty space for a marquee.';
  LabelControl.FontName:='inspector';
  LabelControl.StyleClass:='Muted';
  LabelControl.Bounds:=GuiRect(0, 460, 972, 22);
  Add(LabelControl);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Shift+resize keeps aspect ratio. Alt bypasses snapping. Ctrl+wheel zooms; middle-drag pans; Escape cancels.';
  LabelControl.FontName:='inspector';
  LabelControl.StyleClass:='Muted';
  LabelControl.Bounds:=GuiRect(0, 486, 972, 22);
  Add(LabelControl);
  FDesigner.OnChange:=Changed;
  FDesigner.OnSelectionChanged:=Changed;
  Populate;
end;

procedure TTestLabDesigner.Populate;
var Element: TGuiDesignerElement;
begin
  FDesigner.CancelEdit;
  FDesigner.Model.Clear;
  FDesigner.SurfaceWidth:=1920;
  FDesigner.SurfaceHeight:=1080;
  Element:=FDesigner.AddElement('Camera / wide', GuiRect(100, 100, 1080, 650));
  Element.Color:=GuiColor(29, 73, 90);
  Element.BorderColor:=GuiColor(58, 102, 118);
  Element.Caption:='CAM 01 / WIDE';
  Element:=FDesigner.AddElement('Camera / detail', GuiRect(1230, 100, 590, 650));
  Element.Color:=GuiColor(46, 61, 81);
  Element.BorderColor:=GuiColor(79, 94, 114);
  Element.Caption:='CAM 02 / DETAIL';
  Element:=FDesigner.AddElement('Lower third', GuiRect(100, 790, 1720, 190));
  Element.Color:=GuiColor(38, 43, 51);
  Element.BorderColor:=GuiColor(67, 72, 80);
  Element.Caption:=' ';
  Element:=FDesigner.AddElement('Accent', GuiRect(100, 790, 16, 190));
  Element.Color:=GuiColor(233, 94, 68);
  Element.BorderColor:=GuiColor(0, 0, 0, 0);
  Element.Caption:=' ';
  Element:=FDesigner.AddElement('Title', GuiRect(160, 810, 1250, 100), gdeText);
  Element.Caption:='STUDIO / COMPOSITION';
  Element.FontName:='large';
  Element.Selected:=True;
  Element:=FDesigner.AddElement('Subtitle', GuiRect(160, 910, 1250, 50), gdeText);
  Element.Caption:='1920 x 1080   /   Live layout';
  Element.TextColor:=GuiColor(155, 162, 173);
  FDesigner.ZoomToFit;
  Changed(FDesigner);
end;

procedure TTestLabDesigner.Changed(Sender: TGuiControl);
var I, Selected: Integer;
    Element: TGuiDesignerElement;
    Text: String;
begin
  Selected:=-1;
  FLayers.OnSelect:=nil;
  try
    FLayers.Items.Clear;
    for I:=FDesigner.Model.Count - 1 downto 0 do
    begin
      Element:=FDesigner.Model[I];
      Text:=Element.Name;
      if Element.Locked then Text:='[L] ' + Text;
      if NOT Element.Visible then Text:='[-] ' + Text;
      if Element.PreventOverlap then Text:='[!] ' + Text;
      FLayers.AddItem(Text);
      if Element.Selected then Selected:=FDesigner.Model.Count - 1 - I;
    end;
    FLayers.SelectedIndex:=Selected;
  finally
    FLayers.OnSelect:=SelectLayer;
  end;
  FGeometry.Caption:='';
  if (FDesigner.SelectedCount = 1) AND (Selected >= 0) then
  begin
    Element:=FDesigner.Model[FDesigner.Model.Count - 1 - Selected];
    FGeometry.Caption:=Format('X %.0f  Y %.0f   /   %.0f x %.0f',
      [Element.Bounds.Left, Element.Bounds.Top, Element.Bounds.Width, Element.Bounds.Height]);
  end;
  FStatus.Caption:=Format('1920 x 1080     %d selected     Undo: %s     Redo: %s',
    [FDesigner.SelectedCount, BoolToStr(FDesigner.CanUndo, True), BoolToStr(FDesigner.CanRedo, True)]);
end;

procedure TTestLabDesigner.SelectLayer(Sender: TGuiControl);
var I, Index: Integer;
begin
  Index:=FDesigner.Model.Count - 1 - FLayers.SelectedIndex;
  if (Index < 0) OR (Index >= FDesigner.Model.Count) then Exit;
  FDesigner.CancelEdit;
  for I:=0 to FDesigner.Model.Count - 1 do FDesigner.Model[I].Selected:=I = Index;
  Changed(FDesigner);
end;

procedure TTestLabDesigner.Command(Sender: TGuiControl);
var I: Integer;
    Selected: TGuiDesignerElement;
    FileName: String;
begin
  Selected:=nil;
  for I:=0 to FDesigner.Model.Count - 1 do
    if FDesigner.Model[I].Selected then
    begin
      Selected:=FDesigner.Model[I];
      Break;
    end;
  FileName:=ExtractFilePath(ParamStr(0)) + 'designer-layout.pasd';
  try
    case Sender.Tag of
      0: FDesigner.Undo;
      1: FDesigner.Redo;
      2: FDesigner.CopySelected;
      3: FDesigner.Paste;
      4: FDesigner.DeleteSelected;
      5: FDesigner.ZoomToFit;
      6: FDesigner.ZoomAt(1 / FDesigner.Zoom,
        FDesigner.WorldToScreen(GuiPoint(FDesigner.SurfaceWidth / 2, FDesigner.SurfaceHeight / 2)));
      7: FDesigner.SaveToFile(FileName);
      8: FDesigner.LoadFromFile(FileName);
      9: Populate;
      10: FDesigner.BringSelectedForward;
      11: FDesigner.SendSelectedBackward;
      12: if Selected <> nil then FDesigner.SetSelectedLocked(NOT Selected.Locked);
      13: FDesigner.SetSelectedVisible(False);
      14: FDesigner.ShowAllElements;
      15: if Selected <> nil then FDesigner.SetSelectedPreventOverlap(NOT Selected.PreventOverlap);
      20: FDesigner.ShowGrid:=FGrid.Checked;
      21:
        if FSnap.Checked then FDesigner.SnapOptions:=[gdsGrid, gdsElements, gdsSurfaceEdges, gdsSurfaceCenter]
        else FDesigner.SnapOptions:=[];
      22: FDesigner.ReadOnly:=FReadOnly.Checked;
    end;
    Changed(FDesigner);
    if Sender.Tag = 7 then FStatus.Caption:='Saved next to TestLab: designer-layout.pasd';
    if Sender.Tag = 8 then FStatus.Caption:='Loaded designer-layout.pasd';
  except
    on E: Exception do FStatus.Caption:=E.Message;
  end;
end;

end.
