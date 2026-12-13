unit TestLab.Transform;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI;

type
  TAxisDemo = class(TGuiPanel)
  private
    FTransform: TGuiTransformEdit;
    FColor: TGuiVectorEdit;
    procedure Reset(Sender: TGuiControl);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function Exercise: Boolean;
  end;

  TTransformDemo = class(TGuiPanel)
  private
    FLayers: array[0..1] of TGuiPropertyModel;
    FView: TGuiBindings;
    FInspector: TGuiPropertyInspector;
    FSelector: TGuiSegmentedButton;
    FOpacity: TGuiSlider;
    FRemove, FGridButton: TGuiButton;
    FGridTool: TGuiToolButton;
    FPalette: TGuiCommandPalette;
    FUndo, FRedo, FGrid: TGuiAction;
    FStatus: TGuiLabel;
    procedure CreateLayer(AIndex: Integer);
    procedure SelectLayer(Sender: TGuiControl);
    procedure ToggleLayer(Sender: TGuiControl);
    procedure Replay(Sender: TObject);
    function ValidateName(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure RegisterShortcuts(AContext: TGuiContext);
    procedure UpdateCommands;
    function Exercise(AContext: TGuiContext): Boolean;
  end;

implementation

constructor TAxisDemo.Create;
var
  I: Integer;
  Button: TGuiButton;
  procedure Title(const AText: String; X, Y, W: Integer);
  var LabelControl: TGuiLabel;
  begin
    LabelControl:=TGuiLabel.Create;
    Add(LabelControl);
    LabelControl.Caption:=AText;
    LabelControl.FontName:='inspector-heading';
    LabelControl.Bounds:=GuiRect(X, Y, W, 26);
  end;
begin
  inherited;
  Bounds:=GuiRect(18, 1060, 962, 312);
  StyleClass:='Card';
  Title('Transform', 18, 12, 180);
  Title('RGBA   /   click an axis to reset', 18, 196, 340);
  FTransform:=TGuiTransformEdit.Create;
  Add(FTransform);
  FTransform.Bounds:=GuiRect(14, 58, 462, 112);
  FTransform.FontName:='inspector';
  FColor:=TGuiVectorEdit.Create;
  Add(FColor);
  FColor.Dimensions:=4;
  FColor.FontName:='inspector';
  FColor.Bounds:=GuiRect(18, 234, 452, 34);
  FColor.SetValues([64, 170, 223, 220]);
  for I:=0 to 3 do
  begin
    FColor.Fields[I].SetRange(0, 255);
    FColor.Fields[I].Decimals:=0;
    FColor.Fields[I].DefaultValue:=FColor[I];
  end;
  FTransform.Rotation.Value:=22;
  FTransform.Translation.SetValues([18, -8]);
  Button:=TGuiButton.Create;
  Add(Button);
  Button.Bounds:=GuiRect(362, 12, 108, 28);
  Button.Caption:='Reset';
  Button.OnClick:=Reset;
end;

procedure TAxisDemo.Reset(Sender: TGuiControl);
begin
  FTransform.ResetToDefault;
  FColor.ResetToDefault;
end;

procedure TAxisDemo.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  C: TGuiColor;
  P: array[0..3] of TGuiPoint;
  X, Y, W, H, Angle: Double;
  I: Integer;
  function Point(U, V: Double): TGuiPoint;
  begin
    Result:=GuiPoint(X + U * Cos(Angle) - V * Sin(Angle), Y + U * Sin(Angle) + V * Cos(Angle));
  end;
begin
  inherited;
  R:=GuiRect(AbsoluteBounds.Left + 492, AbsoluteBounds.Top + 16, 452, 280);
  ACanvas.FillRoundedRect(R, 5, GuiMixColor(Style.BackgroundColor, GuiColor(0, 0, 0), 0.32));
  ACanvas.PushClipRect(R);
  try
    C:=Style.TextColor;
    C.A:=22;
    for I:=0 to 14 do ACanvas.FillRect(GuiRect(R.Left + 2 + I * 32, R.Top, 1, R.Height), C);
    for I:=0 to 8 do ACanvas.FillRect(GuiRect(R.Left, R.Top + 12 + I * 32, R.Width, 1), C);
    X:=R.Left + R.Width / 2 + FTransform.Translation[0];
    Y:=R.Top + R.Height / 2 + FTransform.Translation[1];
    W:=Min(500, FTransform.Scale[0] * 96);
    H:=Min(500, FTransform.Scale[1] * 54);
    Angle:=DegToRad(FTransform.Rotation.Value);
    P[0]:=Point(-W, -H);
    P[1]:=Point(W, -H);
    P[2]:=Point(W, H);
    P[3]:=Point(-W, H);
    C:=GuiColor(Round(FColor[0]), Round(FColor[1]), Round(FColor[2]), Round(FColor[3]));
    ACanvas.FillConvexPolygon(P, C);
    for I:=0 to 3 do
    begin
      ACanvas.DrawLine(P[I], P[(I + 1) MOD 4], 1, Style.TextColor);
      ACanvas.FillRect(GuiRect(P[I].X - 3, P[I].Y - 3, 6, 6), Style.TextColor);
    end;
    ACanvas.DrawLine(Point(-7, 0), Point(7, 0), 1.5, Style.TextColor);
    ACanvas.DrawLine(Point(0, -7), Point(0, 7), 1.5, Style.TextColor);
  finally
    ACanvas.PopClipRect;
  end;
end;

function TAxisDemo.Exercise: Boolean;
begin
  FTransform.Scale[1]:=1.5;
  FTransform.Rotation.Value:=382;
  FColor[2]:=17;
  FColor.ResetAxis(2);
  Result:=(FColor[2] = 223) AND (FTransform.Scale[0] = 1.5) AND (FTransform.Rotation.Value = 22);
  FTransform.Scale[0]:=1;
end;

procedure TTransformDemo.CreateLayer(AIndex: Integer);
const
  Names: array[0..1] of String = ('Title', 'Camera');
var
  Model: TGuiPropertyModel;
  Opacity: TGuiProperty;
  Color: TGuiColor;
begin
  Model:=TGuiPropertyModel.Create;
  FLayers[AIndex]:=Model;
  Model.AddText('name', 'Name', Names[AIndex]).OnValidate:=ValidateName;
  Model.AddNumber('x', 'Position X', -55 + 110 * AIndex, -164, 164, 1).Suffix:=' px';
  Model.AddNumber('y', 'Position Y', -26 + 52 * AIndex, -56, 56, 1).Suffix:=' px';
  Opacity:=Model.AddNumber('opacity', 'Opacity', 90, 0, 100, 1);
  Opacity.Suffix:='%';
  Opacity.Hint:='Drag the slider or enter a percentage';
  Model.AddBoolean('visible', 'Visible', True);
  if AIndex = 0 then Color:=GuiColor(31, 126, 181) else Color:=GuiColor(144, 84, 192);
  Model.AddColor('fill', 'Fill', Color);
  Model.AddChoice('shape', 'Shape', ['Card', 'Pill'], AIndex);
  Model.AddText('id', 'Layer ID', 'Layer ' + IntToStr(AIndex + 1)).ReadOnly:=True;
end;

function TTransformDemo.ValidateName(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean;
begin
  Result:=(Trim(AValue.Text) <> '') AND (Length(AValue.Text) <= 16);
  if NOT Result then AError:='Enter 1 to 16 characters';
end;

constructor TTransformDemo.Create;
var
  Toolbar: TGuiIconToolBar;
  Menu: TGuiMenuBar;
  Group: TGuiMenuItem;

  procedure Place(AControl: TGuiControl; X, Y, W, H: Integer);
  begin
    Add(AControl);
    AControl.Bounds:=GuiRect(X, Y, W, H);
  end;

  function AddButton(AAction: TGuiAction; X, W: Integer): TGuiButton;
  begin
    Result:=TGuiButton.Create;
    Place(Result, X, 14, W, 30);
    if Assigned(AAction) then Result.Action:=AAction;
  end;

begin
  inherited;
  Bounds:=GuiRect(18, 618, 962, 424);
  CreateLayer(0);
  CreateLayer(1);
  FView:=TGuiBindings.Create(FLayers[0]);
  FInspector:=TGuiPropertyInspector.Create;
  Place(FInspector, 16, 58, 366, 302);
  FView.BuildForm(FInspector, 'Transform');
  FOpacity:=TGuiSlider.Create;
  Place(FOpacity, 16, 366, 366, 26);
  FView.Bind('opacity', FOpacity);
  FSelector:=TGuiSegmentedButton.Create;
  Place(FSelector, 16, 14, 220, 30);
  FSelector.Items.Add('Layer 1');
  FSelector.Items.Add('Layer 2');
  FSelector.SelectedIndex:=0;
  FSelector.OnChange:=SelectLayer;
  FRemove:=AddButton(nil, 246, 136);
  FRemove.OnClick:=ToggleLayer;

  FUndo:=TGuiAction.Create('undo', 'Undo', Replay);
  FUndo.SetShortcut(Ord('Z'), [gemCtrl]);
  FRedo:=TGuiAction.Create('redo', 'Redo', Replay);
  FRedo.SetShortcut(Ord('Y'), [gemCtrl]);
  FGrid:=TGuiAction.Create('grid', 'Show grid');
  FGrid.SetShortcut(Ord('G'), [gemCtrl]);
  FGrid.AutoCheck:=True;
  FGrid.Checked:=True;
  Menu:=TGuiMenuBar.Create;
  Place(Menu, 400, 14, 100, 30);
  Group:=Menu.AddMenu('Layer');
  Group.Add('Grid').Action:=FGrid;
  Group.Add('Undo').Action:=FUndo;
  Group.Add('Redo').Action:=FRedo;
  Toolbar:=TGuiIconToolBar.Create;
  Place(Toolbar, 508, 14, 64, 30);
  FGridTool:=Toolbar.AddTool('Grid', gtgGrid);
  FGridTool.Action:=FGrid;
  FGridButton:=AddButton(FGrid, 582, 142);
  AddButton(FUndo, 734, 100);
  AddButton(FRedo, 844, 100);
  FPalette:=TGuiCommandPalette.Create;
  Place(FPalette, 400, 246, 544, 152);
  FPalette.AddAction(FGrid, 'view');
  FPalette.AddAction(FUndo);
  FPalette.AddAction(FRedo);
  FStatus:=TGuiLabel.Create;
  Place(FStatus, 16, 394, 366, 24);
  UpdateCommands;
end;

destructor TTransformDemo.Destroy;
begin
  FView.Free;
  FLayers[0].Free;
  FLayers[1].Free;
  FGrid.Free;
  FUndo.Free;
  FRedo.Free;
  inherited;
end;

procedure TTransformDemo.RegisterShortcuts(AContext: TGuiContext);
begin
  AContext.Shortcuts.RegisterAction(FGrid, Self);
  AContext.Shortcuts.RegisterAction(FUndo, Self);
  AContext.Shortcuts.RegisterAction(FRedo, Self);
end;

procedure TTransformDemo.SelectLayer(Sender: TGuiControl);
begin
  FView.Model:=FLayers[FSelector.SelectedIndex];
  UpdateCommands;
end;

procedure TTransformDemo.ToggleLayer(Sender: TGuiControl);
var
  Index: Integer;
begin
  Index:=FSelector.SelectedIndex;
  if Assigned(FLayers[Index]) then FreeAndNil(FLayers[Index]) else CreateLayer(Index);
  SelectLayer(Sender);
end;

procedure TTransformDemo.Replay(Sender: TObject);
begin
  if NOT Assigned(FView.Model) then Exit;
  if Sender = FUndo then FView.Model.History.Undo else FView.Model.History.Redo;
  UpdateCommands;
end;

procedure TTransformDemo.UpdateCommands;
var
  Model: TGuiPropertyModel;
begin
  Model:=FView.Model;
  FUndo.Enabled:=Assigned(Model) AND Model.History.CanUndo;
  FRedo.Enabled:=Assigned(Model) AND Model.History.CanRedo;
  if Assigned(Model) then FRemove.Caption:='Remove layer' else FRemove.Caption:='Restore layer';
  if FView.LastError <> '' then FStatus.Caption:=FView.LastError
  else if NOT Assigned(Model) then FStatus.Caption:='Restore the layer or select another one'
  else FStatus.Caption:='Opacity slider     /     Esc cancels a drag';
end;

procedure TTransformDemo.PaintSelf(ACanvas: TGuiCanvas);
var
  R, Card: TGuiRect;
  I: Integer;
  Model: TGuiPropertyModel;
  Color, Ink: TGuiColor;
  Radius: Single;
begin
  inherited;
  R:=GuiRect(AbsoluteBounds.Left + 400, AbsoluteBounds.Top + 58, 544, 178);
  ACanvas.FillRoundedRect(R, 5, Style.BorderColor);
  if FGrid.Checked then
  begin
    Ink:=Style.TextColor;
    Ink.A:=24;
    for I:=1 to 16 do ACanvas.FillRect(GuiRect(R.Left + I * 32, R.Top, 1, R.Height), Ink);
    for I:=0 to 4 do ACanvas.FillRect(GuiRect(R.Left, R.Top + 25 + I * 32, R.Width, 1), Ink);
  end;
  for I:=0 to 1 do
  begin
    Model:=FLayers[I];
    if NOT Assigned(Model) OR NOT Model['visible'].Value.Checked then Continue;
    Color:=Model['fill'].Value.Color;
    Color.A:=Round(Color.A * Model['opacity'].Value.Number / 100);
    Card:=GuiRect(R.Left + 180 + Model['x'].Value.Number, R.Top + 63 + Model['y'].Value.Number, 184, 52);
    Radius:=5 + 21 * Model['shape'].Value.Index;
    ACanvas.FillRoundedRect(Card, Radius, Color);
    Ink:=GuiColor(255, 255, 255, Color.A);
    if Model = FView.Model then ACanvas.DrawRoundedBorder(Card, Radius, 1, Ink);
    ACanvas.PushClipRect(Card);
    try
      ACanvas.DrawText(Model['name'].Value.Text, Card, Ink, ghtaCenter);
    finally
      ACanvas.PopClipRect;
    end;
  end;
end;

function TTransformDemo.Exercise(AContext: TGuiContext): Boolean;
var
  Event: TGuiEvent;
  R: TGuiRect;
begin
  Result:=False;
  R:=FOpacity.AbsoluteBounds;
  Event:=Default(TGuiEvent);
  Event.Kind:=gekMouseDown;
  Event.Position:=GuiPoint(R.Left + 40, R.Top + R.Height / 2);
  Event.Button:=gmbLeft;
  AContext.ProcessEvent(Event);
  if (AContext.CapturedControl <> FOpacity) OR (FView.Model['opacity'].Value.Number = 90) then Exit;
  FSelector.SelectedIndex:=1;
  if Assigned(AContext.CapturedControl) OR (FLayers[0]['opacity'].Value.Number <> 90) then Exit;
  FOpacity.Value:=42;
  UpdateCommands;
  FUndo.Execute;
  if FOpacity.Value <> 90 then Exit;
  FRemove.PerformClick;
  if FOpacity.Enabled OR Assigned(FView.Model) then Exit;
  FRemove.PerformClick;
  FSelector.SelectedIndex:=0;
  AContext.SetFocus(FGridButton);
  Event:=Default(TGuiEvent);
  Event.Kind:=gekKeyDown;
  Event.KeyCode:=Ord('g');
  Event.Modifiers:=[gemCtrl];
  AContext.ProcessEvent(Event);
  if FGrid.Checked OR FGridTool.Down then Exit;
  FGridTool.PerformClick;
  Result:=FGrid.Checked AND FOpacity.Enabled AND (FView.Model = FLayers[0]);
end;

end.
