unit TestLab.Designer;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Controls, PasSDL3.GUI.Resources;

type
  TTestLabDesigner = class(TGuiPanel)
  private
    FDesigner: TGuiDesignerSurface;
    FLayers: TGuiImageListBox;
    FScenePicker: TGuiImageComboBox;
    FResources: TGuiResourceCatalog;
    FStatus, FGeometry: TGuiLabel;
    FGrid, FSnap, FReadOnly: TGuiCheckBox;
    procedure AddButton(const ACaption: String; AX, AY, AWidth: Single; ATag: Integer);
    procedure Command(Sender: TGuiControl);
    procedure Changed(Sender: TGuiControl);
    procedure LayerCell(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn; var ACell: TGuiImageListCell);
    procedure LayerAction(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn);
    procedure AddScene(const AName: String; APreset: Integer);
    procedure SelectScene(Sender: TGuiControl);
    procedure NewScene(Sender: TGuiControl);
    procedure SceneDetails(Sender: TGuiControl; AIndex: Integer; var ADetails: TGuiImageComboDetails);
    procedure AttachCameraImages(ASurface: TGuiDesignerSurface);
    procedure SelectLayer(Sender: TGuiControl);
    procedure ReorderLayer(Sender: TGuiControl; AFromIndex, AToIndex: Integer);
    procedure Populate(ASurface: TGuiDesignerSurface);
    procedure PopulateTalk(ASurface: TGuiDesignerSurface);
  public
    constructor CreateWithResources(AResources: TGuiResourceCatalog);
    property ScenePicker: TGuiImageComboBox read FScenePicker;
    property ActiveSurface: TGuiDesignerSurface read FDesigner;
    property Layers: TGuiImageListBox read FLayers;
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

constructor TTestLabDesigner.CreateWithResources(AResources: TGuiResourceCatalog);
var LabelControl: TGuiLabel;
    I: Integer;
    CheckBox: TGuiCheckBox;
begin
  inherited Create;
  FResources:=AResources;
  Bounds:=GuiRect(18, 86, 972, 516);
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
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Scene';
  LabelControl.FontName:='inspector-heading';
  LabelControl.Bounds:=GuiRect(707, 38, 48, 34);
  Add(LabelControl);
  FScenePicker:=TGuiImageComboBox.Create;
  FScenePicker.Name:='Scene picker';
  FScenePicker.Bounds:=GuiRect(757, 38, 215, 34);
  FScenePicker.FontName:='inspector';
  FScenePicker.DetailFontName:='scene-detail';
  FScenePicker.ActionCaption:='+ New scene';
  FScenePicker.OnGetItemDetails:=SceneDetails;
  FScenePicker.OnAction:=NewScene;
  Add(FScenePicker);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='LAYERS';
  LabelControl.FontName:='inspector-heading';
  LabelControl.Bounds:=GuiRect(707, 78, 130, 22);
  Add(LabelControl);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='top = front';
  LabelControl.FontName:='inspector';
  LabelControl.StyleClass:='Muted';
  LabelControl.TextHorizontalAlign:=ghtaRight;
  LabelControl.Bounds:=GuiRect(850, 78, 116, 22);
  Add(LabelControl);
  FLayers:=TGuiImageListBox.Create;
  FLayers.FontName:='inspector';
  FLayers.Name:='Layer list';
  FLayers.Bounds:=GuiRect(702, 102, 270, 218);
  FLayers.ItemHeight:=34;
  FLayers.AddColumn(gicVisibility, 22);
  FLayers.AddColumn(gicLock, 22);
  FLayers.AddColumn(gicImage, 58);
  FLayers.AddColumn(gicText, 0);
  FLayers.AddColumn(gicBadge, 40);
  FLayers.OnGetCell:=LayerCell;
  FLayers.OnCellClick:=LayerAction;
  FLayers.ReorderEnabled:=True;
  FLayers.OnReorder:=ReorderLayer;
  FLayers.OnSelect:=SelectLayer;
  Add(FLayers);
  AddButton('Forward', 702, 326, 130, 10);
  AddButton('Backward', 838, 326, 134, 11);
  AddButton('Lock / unlock', 702, 356, 270, 12);
  AddButton('Hide selected', 702, 386, 130, 13);
  AddButton('Show all', 838, 386, 134, 14);
  AddButton('Toggle overlap guard', 702, 416, 270, 15);
  FGeometry:=TGuiLabel.Create;
  FGeometry.Bounds:=GuiRect(702, 442, 270, 26);
  FGeometry.FontName:='inspector';
  Add(FGeometry);
  FStatus:=TGuiLabel.Create;
  FStatus.Bounds:=GuiRect(0, 432, 690, 22);
  FStatus.FontName:='inspector';
  Add(FStatus);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Drag from a ruler to add a guide. Drag a guide back to its ruler to remove it. Drag layer rows to change stacking order.';
  LabelControl.FontName:='inspector';
  LabelControl.StyleClass:='Muted';
  LabelControl.Bounds:=GuiRect(0, 469, 972, 22);
  Add(LabelControl);
  LabelControl:=TGuiLabel.Create;
  LabelControl.Caption:='Shift+resize keeps aspect ratio. Alt bypasses snapping. Ctrl+wheel zooms; middle-drag pans; Escape cancels.';
  LabelControl.FontName:='inspector';
  LabelControl.StyleClass:='Muted';
  LabelControl.Bounds:=GuiRect(0, 493, 972, 22);
  Add(LabelControl);
  AddScene('Live', 0);
  AddScene('Talk', 1);
  AddScene('Starting', 2);
  AddScene('Ending', 3);
  FScenePicker.OnSelect:=SelectScene;
  FScenePicker.SelectedIndex:=1;
end;

procedure TTestLabDesigner.AddScene(const AName: String; APreset: Integer);
var Surface: TGuiDesignerSurface;
begin
  Surface:=TGuiDesignerSurface.Create;
  Add(Surface);
  Surface.Visible:=False;
  Surface.Name:=AName + ' composition';
  Surface.FontName:='inspector';
  Surface.Bounds:=GuiRect(0, 38, 690, 384);
  Surface.ShowRulers:=True;
  Surface.Tag:=APreset;
  Populate(Surface);
  Surface.OnChange:=Changed;
  Surface.OnSelectionChanged:=Changed;
  FScenePicker.Items.AddObject(AName, Surface);
end;

procedure TTestLabDesigner.SelectScene(Sender: TGuiControl);
begin
  if FScenePicker.SelectedIndex < 0 then Exit;
  if Assigned(FDesigner) then
  begin
    FDesigner.CancelEdit;
    FDesigner.Visible:=False;
  end;
  FDesigner:=TGuiDesignerSurface(FScenePicker.Items.Objects[FScenePicker.SelectedIndex]);
  FDesigner.ShowGrid:=FGrid.Checked;
  if FSnap.Checked then FDesigner.SnapOptions:=[gdsGrid, gdsElements, gdsSurfaceEdges, gdsSurfaceCenter, gdsGuides]
  else FDesigner.SnapOptions:=[];
  FDesigner.ReadOnly:=FReadOnly.Checked;
  FDesigner.Visible:=True;
  FLayers.ScrollY:=0;
  Changed(FDesigner);
end;

procedure TTestLabDesigner.NewScene(Sender: TGuiControl);
begin
  AddScene('Scene ' + IntToStr(FScenePicker.Items.Count + 1), -1);
  FScenePicker.SelectedIndex:=FScenePicker.Items.Count - 1;
end;

procedure TTestLabDesigner.SceneDetails(Sender: TGuiControl; AIndex: Integer; var ADetails: TGuiImageComboDetails);
var Surface: TGuiDesignerSurface;
begin
  if (AIndex < 0) OR (AIndex >= FScenePicker.Items.Count) then Exit;
  Surface:=TGuiDesignerSurface(FScenePicker.Items.Objects[AIndex]);
  if Surface.Tag >= 0 then ADetails.Thumbnail:=FResources.ImageDrawable('scene-' + IntToStr(Surface.Tag));
  if Surface.Model.Count = 1 then ADetails.Subtitle:='1 layer'
  else ADetails.Subtitle:=IntToStr(Surface.Model.Count) + ' layers';
  if Surface.Tag = 0 then
  begin
    ADetails.BadgeText:='PROGRAM';
    ADetails.BadgeColor:=GuiColor(192, 55, 74);
  end
  else if Surface = FDesigner then
  begin
    ADetails.BadgeText:='PREVIEW';
    ADetails.BadgeColor:=GuiColor(63, 103, 205);
  end;
end;

procedure TTestLabDesigner.Populate(ASurface: TGuiDesignerSurface);
var Element: TGuiDesignerElement;
begin
  ASurface.CancelEdit;
  ASurface.Model.Clear;
  ASurface.SurfaceWidth:=1920;
  ASurface.SurfaceHeight:=1080;
  case ASurface.Tag of
    0:
    begin
      ASurface.AddElement('Camera / wide', GuiRect(0, 0, 1920, 1080));
      Element:=ASurface.AddElement('Lower third', GuiRect(72, 832, 1090, 168));
      Element.Caption:=' ';
      Element.Color:=GuiColor(28, 38, 49);
      Element:=ASurface.AddElement('Title', GuiRect(108, 854, 980, 124), gdeText);
      Element.Caption:='LIVE / FIELD CAMERA';
      Element.FontName:='large';
    end;
    1: PopulateTalk(ASurface);
    2, 3:
    begin
      Element:=ASurface.AddElement('Backdrop', GuiRect(0, 0, 1920, 1080));
      Element.Color:=GuiColor(35, 38, 65);
      Element.Caption:=' ';
      Element:=ASurface.AddElement('Accent', GuiRect(640, 326, 640, 18));
      Element.Color:=GuiColor(164, 112, 218);
      Element.Caption:=' ';
      Element:=ASurface.AddElement('Title', GuiRect(480, 420, 960, 240), gdeText);
      if ASurface.Tag = 2 then Element.Caption:='Starting soon' else Element.Caption:='Thanks for watching';
      Element.FontName:='large';
    end;
  end;
  AttachCameraImages(ASurface);
  ASurface.ZoomToFit;
end;

procedure TTestLabDesigner.PopulateTalk(ASurface: TGuiDesignerSurface);
var Element: TGuiDesignerElement;
begin
  Element:=ASurface.AddElement('Camera / wide', GuiRect(100, 100, 1080, 650));
  Element.Color:=GuiColor(29, 73, 90);
  Element.BorderColor:=GuiColor(58, 102, 118);
  Element.Caption:='CAM 01 / WIDE';
  Element:=ASurface.AddElement('Camera / detail', GuiRect(1230, 100, 590, 650));
  Element.Color:=GuiColor(46, 61, 81);
  Element.BorderColor:=GuiColor(79, 94, 114);
  Element.Caption:='CAM 02 / DETAIL';
  Element:=ASurface.AddElement('Lower third', GuiRect(100, 790, 1720, 190));
  Element.Color:=GuiColor(38, 43, 51);
  Element.BorderColor:=GuiColor(67, 72, 80);
  Element.Caption:=' ';
  Element:=ASurface.AddElement('Accent', GuiRect(100, 790, 16, 190));
  Element.Color:=GuiColor(233, 94, 68);
  Element.BorderColor:=GuiColor(0, 0, 0, 0);
  Element.Caption:=' ';
  Element:=ASurface.AddElement('Title', GuiRect(160, 810, 1250, 100), gdeText);
  Element.Caption:='STUDIO / COMPOSITION';
  Element.FontName:='large';
  Element.Selected:=True;
  Element:=ASurface.AddElement('Subtitle', GuiRect(160, 910, 1250, 50), gdeText);
  Element.Caption:='1920 x 1080   /   Live layout';
  Element.TextColor:=GuiColor(155, 162, 173);
  ASurface.Model.AddGuide(goVertical, 80);
  ASurface.Model.AddGuide(goHorizontal, 768);
end;

procedure TTestLabDesigner.Changed(Sender: TGuiControl);
var I, Selected, OldSelected: Integer;
    OldScroll: TGuiFloat;
    Element: TGuiDesignerElement;
begin
  Selected:=-1;
  OldSelected:=FLayers.SelectedIndex;
  OldScroll:=FLayers.ScrollY;
  FLayers.OnSelect:=nil;
  try
    FLayers.Items.Clear;
    for I:=FDesigner.Model.Count - 1 downto 0 do
    begin
      Element:=FDesigner.Model[I];
      FLayers.AddItem(Element.Name);
      if Element.Selected then Selected:=FDesigner.Model.Count - 1 - I;
    end;
    FLayers.SelectedIndex:=Selected;
    if OldSelected = Selected then FLayers.ScrollY:=OldScroll;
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
  FStatus.Caption:=Format('%s    %.0f x %.0f     %d selected     Undo: %s     Redo: %s',
    [FScenePicker.Items[FScenePicker.SelectedIndex], FDesigner.SurfaceWidth, FDesigner.SurfaceHeight,
     FDesigner.SelectedCount, BoolToStr(FDesigner.CanUndo, True), BoolToStr(FDesigner.CanRedo, True)]);
end;

procedure TTestLabDesigner.AttachCameraImages(ASurface: TGuiDesignerSurface);
var I: Integer;
    Element: TGuiDesignerElement;
begin
  for I:=0 to ASurface.Model.Count - 1 do
  begin
    Element:=ASurface.Model[I];
    if Element.Name = 'Camera / wide' then
    begin
      Element.Drawable:=FResources.ImageDrawable('Alpenglow');
      if Element.Drawable.Kind = gdkNone then Element.Drawable:=FResources.ImageDrawable('scene-0');
    end
    else if Element.Name = 'Camera / detail' then
    begin
      Element.Drawable:=FResources.ImageDrawable('Window seat');
      if Element.Drawable.Kind = gdkNone then Element.Drawable:=FResources.ImageDrawable('scene-1');
    end;
  end;
end;

procedure TTestLabDesigner.LayerCell(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn; var ACell: TGuiImageListCell);
var Element: TGuiDesignerElement;
begin
  Element:=FDesigner.Model[FDesigner.Model.Count - 1 - ARow];
  case AColumn.Kind of
    gicVisibility: ACell.Active:=Element.Visible;
    gicLock: ACell.Active:=Element.Locked;
    gicImage:
    begin
      ACell.Image:=Element.Drawable;
      if Element.Kind = gdeText then ACell.Text:='Aa';
      if (ACell.Image.Kind = gdkNone) AND (Element.Kind <> gdeText) then ACell.Image:=GuiColorDrawable(Element.Color);
      ACell.Enabled:=Element.Visible;
    end;
    gicText: ACell.Enabled:=Element.Visible;
    gicBadge: ACell.Text:='#' + IntToStr(Element.ZIndex + 1);
  end;
  if AColumn.Clickable then ACell.Enabled:=NOT FDesigner.ReadOnly;
end;

procedure TTestLabDesigner.LayerAction(Sender: TGuiControl; ARow: Integer; AColumn: TGuiImageListColumn);
var Element: TGuiDesignerElement;
begin
  Element:=FDesigner.Model[FDesigner.Model.Count - 1 - ARow];
  case AColumn.Kind of
    gicVisibility: FDesigner.SetElementVisible(Element, NOT Element.Visible);
    gicLock: FDesigner.SetElementLocked(Element, NOT Element.Locked);
  end;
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

procedure TTestLabDesigner.ReorderLayer(Sender: TGuiControl; AFromIndex, AToIndex: Integer);
var Last: Integer;
begin
  Last:=FDesigner.Model.Count - 1;
  FDesigner.SetZIndex(FDesigner.Model[Last - AFromIndex], Last - AToIndex);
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
      8:
      begin
        FDesigner.LoadFromFile(FileName);
        AttachCameraImages(FDesigner);
      end;
      9: Populate(FDesigner);
      10: FDesigner.BringSelectedForward;
      11: FDesigner.SendSelectedBackward;
      12: if Selected <> nil then FDesigner.SetSelectedLocked(NOT Selected.Locked);
      13: FDesigner.SetSelectedVisible(False);
      14: FDesigner.ShowAllElements;
      15: if Selected <> nil then FDesigner.SetSelectedPreventOverlap(NOT Selected.PreventOverlap);
      20: FDesigner.ShowGrid:=FGrid.Checked;
      21:
        if FSnap.Checked then FDesigner.SnapOptions:=[gdsGrid, gdsElements, gdsSurfaceEdges, gdsSurfaceCenter, gdsGuides]
        else FDesigner.SnapOptions:=[];
      22:
      begin
        FDesigner.ReadOnly:=FReadOnly.Checked;
        FLayers.ReorderEnabled:=NOT FReadOnly.Checked;
      end;
    end;
    Changed(FDesigner);
    if Sender.Tag = 7 then FStatus.Caption:='Saved next to TestLab: designer-layout.pasd';
    if Sender.Tag = 8 then FStatus.Caption:='Loaded designer-layout.pasd';
  except
    on E: Exception do FStatus.Caption:=E.Message;
  end;
end;

end.
