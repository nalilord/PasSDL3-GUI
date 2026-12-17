unit PasSDL3.GUI.Controls.Inspector;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Numeric,
  PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Colors;

type
  TGuiPropertyInspector = class(TGuiScrollBox)
  private
    FLabelWidth, FRowHeight: TGuiFloat;
    FUpdates: Integer;
    FLastFocus: TGuiControl;
    FOnChange: TGuiNotifyEvent;
    procedure SetLabelWidth(AValue: TGuiFloat);
    procedure SetRowHeight(AValue: TGuiFloat);
    function FindRow(const AKey: String): TGuiControl;
  public
    constructor Create; override;
    procedure Add(AControl: TGuiControl); override;
    function AddSection(const ACaption: String): TGuiExpander;
    procedure AddProperty(ASection: TGuiExpander; const AKey, ALabel: String; AEditor: TGuiControl);
    function AddNumber(ASection: TGuiExpander; const AKey, ALabel: String;
      AValue, AMin, AMax: Double; ADecimals: Integer = 2): TGuiNumericEdit;
    function AddText(ASection: TGuiExpander; const AKey, ALabel, AValue: String): TGuiEdit;
    function AddBoolean(ASection: TGuiExpander; const AKey, ALabel: String; AValue: Boolean): TGuiToggleSwitch;
    function AddChoice(ASection: TGuiExpander; const AKey, ALabel: String;
      const AItems: array of String; AIndex: Integer): TGuiSegmentedButton;
    function AddColor(ASection: TGuiExpander; const AKey, ALabel: String; const AValue: TGuiColor): TGuiColorPicker;
    function FindEditor(const AKey: String): TGuiControl;
    function ResetButton(const AKey: String): TGuiButton;
    procedure SetPropertyEnabled(const AKey: String; AEnabled: Boolean);
    procedure SetPropertyVisible(const AKey: String; AVisible: Boolean);
    procedure CaptureDefaults;
    procedure ResetProperty(const AKey: String);
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure Paint(ACanvas: TGuiCanvas); override;
    property LabelWidth: TGuiFloat read FLabelWidth write SetLabelWidth;
    property RowHeight: TGuiFloat read FRowHeight write SetRowHeight;
    { Sender is the changed editor. Its Name is the property key. }
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  Classes, SysUtils, Math;

type
  TPropertyReset = class(TGuiSpeedButton)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

  TPropertyRow = class(TGuiTransparentPanel)
  private
    FLabel: TGuiLabel;
    FEditor: TGuiControl;
    FReset: TPropertyReset;
    FText: String;
    FIndex: Integer;
    FChecked: Boolean;
    FColor: TGuiColor;
    procedure Reset(Sender: TGuiControl);
    procedure EditorChanged(Sender: TGuiControl);
  public
    procedure Capture;
    procedure Layout(ATop, AWidth, AHeight, ALabelWidth: TGuiFloat);
    procedure Remove(AControl: TGuiControl); override;
    property Editor: TGuiControl read FEditor;
  end;

procedure TPropertyReset.PaintSelf(ACanvas: TGuiCanvas);
var
  Ink: TGuiColor;
begin
  inherited PaintSelf(ACanvas);
  Ink:=Style.DisabledTextColor;
  if Enabled AND Hovered then Ink:=Style.TextColor;
  ACanvas.DrawResetArrow(AbsoluteBounds, Ink);
end;

procedure TPropertyRow.Capture;
begin
  if FEditor IS TGuiNumericEdit then TGuiNumericEdit(FEditor).DefaultValue:=TGuiNumericEdit(FEditor).Value
  else if FEditor IS TGuiColorPicker then FColor:=TGuiColorPicker(FEditor).SelectedColor
  else if FEditor IS TGuiEdit then FText:=TGuiEdit(FEditor).Text
  else if FEditor IS TGuiSegmentedButton then FIndex:=TGuiSegmentedButton(FEditor).SelectedIndex
  else if FEditor IS TGuiToggleSwitch then FChecked:=TGuiToggleSwitch(FEditor).Checked;
end;

procedure TPropertyRow.Reset(Sender: TGuiControl);
begin
  if NOT Assigned(FEditor) OR NOT FEditor.Enabled then Exit;
  if (FEditor IS TGuiEdit) AND TGuiEdit(FEditor).ReadOnly then Exit;
  if Assigned(FEditor.ValueLink) AND FEditor.ValueLink.Reset then Exit;
  if FEditor IS TGuiNumericEdit then TGuiNumericEdit(FEditor).ResetToDefault
  else if FEditor IS TGuiColorPicker then TGuiColorPicker(FEditor).SelectedColor:=FColor
  else if FEditor IS TGuiEdit then TGuiEdit(FEditor).Text:=FText
  else if FEditor IS TGuiSegmentedButton then TGuiSegmentedButton(FEditor).SelectedIndex:=FIndex
  else if FEditor IS TGuiToggleSwitch then TGuiToggleSwitch(FEditor).Checked:=FChecked;
end;

procedure TPropertyRow.EditorChanged(Sender: TGuiControl);
var
  Owner: TGuiControl;
  Inspector: TGuiPropertyInspector;
begin
  Owner:=Parent;
  while Assigned(Owner) AND NOT (Owner IS TGuiPropertyInspector) do Owner:=Owner.Parent;
  if NOT Assigned(Owner) then Exit;
  Inspector:=TGuiPropertyInspector(Owner);
  if (Inspector.FUpdates = 0) AND Assigned(Inspector.FOnChange) then Inspector.FOnChange(Sender);
end;

procedure TPropertyRow.Remove(AControl: TGuiControl);
begin
  if AControl = FEditor then
  begin
    if FEditor IS TGuiNumericEdit then TGuiNumericEdit(FEditor).OnChange:=nil
    else if FEditor IS TGuiEdit then TGuiEdit(FEditor).OnChange:=nil
    else if FEditor IS TGuiSegmentedButton then TGuiSegmentedButton(FEditor).OnChange:=nil
    else if FEditor IS TGuiToggleSwitch then TGuiToggleSwitch(FEditor).OnChange:=nil;
    FEditor:=nil;
    Visible:=False;
  end;
  if AControl = FReset then FReset:=nil;
  if AControl = FLabel then FLabel:=nil;
  inherited;
end;

procedure TPropertyRow.Layout(ATop, AWidth, AHeight, ALabelWidth: TGuiFloat);
var
  L, W, H, Gap, ButtonWidth: TGuiFloat;
begin
  Bounds:=GuiRect(0, ATop, AWidth, AHeight);
  H:=AHeight - 4;
  Gap:=Min(8, AWidth / 10);
  ButtonWidth:=Min(24, AWidth / 5);
  L:=Min(ALabelWidth, AWidth * 0.35);
  W:=Max(0, AWidth - L - 3 * Gap - ButtonWidth);
  if Assigned(FLabel) then FLabel.Bounds:=GuiRect(Gap, 2, L, H);
  if NOT Assigned(FEditor) then Exit;
  if FEditor IS TGuiToggleSwitch then W:=Min(46, W);
  FEditor.Bounds:=GuiRect(L + 2 * Gap, 2, W, H);
  if Assigned(FReset) then
  begin
    FReset.Bounds:=GuiRect(AWidth - ButtonWidth - Gap / 2, 2, ButtonWidth, H);
    FReset.Enabled:=FEditor.Enabled AND NOT ((FEditor IS TGuiEdit) AND TGuiEdit(FEditor).ReadOnly);
  end;
end;

constructor TGuiPropertyInspector.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 320, 400);
  FLabelWidth:=88;
  FRowHeight:=30;
end;

procedure TGuiPropertyInspector.SetLabelWidth(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 0) then raise EArgumentException.Create('Invalid property label width');
  FLabelWidth:=AValue;
  InvalidateLayout;
end;

procedure TGuiPropertyInspector.SetRowHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 16) then raise EArgumentException.Create('Property rows require at least 16 units');
  FRowHeight:=AValue;
  InvalidateLayout;
end;

procedure TGuiPropertyInspector.Add(AControl: TGuiControl);
begin
  if NOT (AControl IS TGuiExpander) then raise EArgumentException.Create('A property inspector expects expander sections');
  inherited;
end;

function TGuiPropertyInspector.AddSection(const ACaption: String): TGuiExpander;
begin
  Result:=TGuiExpander.Create;
  Result.Caption:=ACaption;
  Result.FontName:=FontName;
  Result.HeaderHeight:=28;
  Result.Content.Padding:=GuiBoxLTRB(0, 4, 0, 6);
  Add(Result);
end;

procedure TGuiPropertyInspector.AddProperty(ASection: TGuiExpander; const AKey, ALabel: String; AEditor: TGuiControl);
var
  Row: TPropertyRow;
begin
  if NOT Assigned(ASection) OR (ASection.Parent <> Self) then raise EArgumentException.Create('Foreign inspector section');
  if (Trim(AKey) = '') OR Assigned(FindRow(AKey)) then raise EArgumentException.Create('Missing or duplicate property key');
  if NOT Assigned(AEditor) OR Assigned(AEditor.Parent) then raise EArgumentException.Create('Expected an unattached property editor');
  if NOT ((AEditor.ClassType = TGuiEdit) OR (AEditor IS TGuiNumericEdit) OR (AEditor IS TGuiColorPicker) OR
    (AEditor IS TGuiToggleSwitch) OR ((AEditor IS TGuiSegmentedButton) AND NOT TGuiSegmentedButton(AEditor).MultiSelect)) then
    raise EArgumentException.Create('Unsupported property editor');
  Row:=TPropertyRow.Create;
  try
    Row.Name:=AKey;
    Row.ClipChildren:=True;
    Row.FLabel:=TGuiLabel.Create;
    Row.Add(Row.FLabel);
    Row.FLabel.Caption:=ALabel;
    Row.FLabel.ClipChildren:=True;
    Row.FLabel.FontName:=FontName;
    Row.FLabel.TextHorizontalAlign:=ghtaRight;
    Row.FReset:=TPropertyReset.Create;
    Row.Add(Row.FReset);
    Row.FReset.Hint:='Reset ' + ALabel;
    Row.FReset.OnClick:=Row.Reset;
    ASection.Add(Row);
    Row.Add(AEditor);
    Row.FEditor:=AEditor;
    Row.FReset.BringToFront;
    AEditor.Name:=AKey;
    if AEditor.FontName = '' then AEditor.FontName:=FontName;
    if NOT (AEditor IS TGuiNumericEdit) then Row.Capture;
    if AEditor IS TGuiNumericEdit then TGuiNumericEdit(AEditor).OnChange:=Row.EditorChanged
    else if AEditor IS TGuiEdit then TGuiEdit(AEditor).OnChange:=Row.EditorChanged
    else if AEditor IS TGuiSegmentedButton then TGuiSegmentedButton(AEditor).OnChange:=Row.EditorChanged
    else if AEditor IS TGuiToggleSwitch then TGuiToggleSwitch(AEditor).OnChange:=Row.EditorChanged;
  except
    if AEditor.Parent = Row then Row.Remove(AEditor);
    Row.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.AddNumber(ASection: TGuiExpander; const AKey, ALabel: String;
  AValue, AMin, AMax: Double; ADecimals: Integer): TGuiNumericEdit;
begin
  Result:=TGuiNumericEdit.Create;
  try
    Result.SetRange(AMin, AMax);
    Result.Decimals:=ADecimals;
    Result.Value:=AValue;
    Result.DefaultValue:=Result.Value;
    AddProperty(ASection, AKey, ALabel, Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.AddText(ASection: TGuiExpander; const AKey, ALabel, AValue: String): TGuiEdit;
begin
  Result:=TGuiEdit.Create;
  try
    Result.LoadText(AValue);
    AddProperty(ASection, AKey, ALabel, Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.AddBoolean(ASection: TGuiExpander; const AKey, ALabel: String; AValue: Boolean): TGuiToggleSwitch;
begin
  Result:=TGuiToggleSwitch.Create;
  try
    Result.Checked:=AValue;
    AddProperty(ASection, AKey, ALabel, Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.AddChoice(ASection: TGuiExpander; const AKey, ALabel: String;
  const AItems: array of String; AIndex: Integer): TGuiSegmentedButton;
var
  I: Integer;
begin
  if (AIndex < 0) OR (AIndex > High(AItems)) then raise EArgumentException.Create('Invalid property choice');
  Result:=TGuiSegmentedButton.Create;
  try
    for I:=0 to High(AItems) do Result.AddItem(AItems[I]);
    Result.SelectedIndex:=AIndex;
    AddProperty(ASection, AKey, ALabel, Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.AddColor(ASection: TGuiExpander; const AKey, ALabel: String; const AValue: TGuiColor): TGuiColorPicker;
begin
  Result:=TGuiColorPicker.Create;
  try
    Result.SelectedColor:=AValue;
    AddProperty(ASection, AKey, ALabel, Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiPropertyInspector.FindRow(const AKey: String): TGuiControl;
var
  I, J: Integer;
  Body: TGuiControl;
begin
  for I:=0 to ChildCount - 1 do
  begin
    Body:=TGuiExpander(Children[I]).Content;
    for J:=0 to Body.ChildCount - 1 do
      if (Body.Children[J] IS TPropertyRow) AND Assigned(TPropertyRow(Body.Children[J]).Editor) AND
        SameText(Body.Children[J].Name, AKey) then Exit(Body.Children[J]);
  end;
  Result:=nil;
end;

function TGuiPropertyInspector.FindEditor(const AKey: String): TGuiControl;
var
  Row: TPropertyRow;
begin
  Row:=TPropertyRow(FindRow(AKey));
  if Assigned(Row) then Result:=Row.Editor else Result:=nil;
end;

function TGuiPropertyInspector.ResetButton(const AKey: String): TGuiButton;
var
  Row: TPropertyRow;
begin
  Row:=TPropertyRow(FindRow(AKey));
  if Assigned(Row) then Result:=Row.FReset else Result:=nil;
end;

procedure TGuiPropertyInspector.SetPropertyEnabled(const AKey: String; AEnabled: Boolean);
var
  Row: TPropertyRow;
begin
  Row:=TPropertyRow(FindRow(AKey));
  if NOT Assigned(Row) OR NOT Assigned(Row.Editor) then raise EArgumentException.Create('Unknown property key');
  if NOT AEnabled then Row.ClosePopups(nil);
  Row.Editor.Enabled:=AEnabled;
  if Assigned(Row.FReset) then Row.FReset.Enabled:=AEnabled;
  InvalidateLayout;
end;

procedure TGuiPropertyInspector.SetPropertyVisible(const AKey: String; AVisible: Boolean);
var
  Row: TGuiControl;
begin
  Row:=FindRow(AKey);
  if NOT Assigned(Row) then raise EArgumentException.Create('Unknown property key');
  if NOT AVisible then Row.ClosePopups(nil);
  Row.Visible:=AVisible;
  if AVisible AND Assigned(TPropertyRow(Row).Editor) then TPropertyRow(Row).Editor.Visible:=True;
end;

procedure TGuiPropertyInspector.CaptureDefaults;
var
  I, J: Integer;
  Body: TGuiControl;
begin
  for I:=0 to ChildCount - 1 do
  begin
    Body:=TGuiExpander(Children[I]).Content;
    for J:=0 to Body.ChildCount - 1 do
      if Body.Children[J] IS TPropertyRow then TPropertyRow(Body.Children[J]).Capture;
  end;
end;

procedure TGuiPropertyInspector.ResetProperty(const AKey: String);
var
  Row: TPropertyRow;
begin
  Row:=TPropertyRow(FindRow(AKey));
  if NOT Assigned(Row) then raise EArgumentException.Create('Unknown property key');
  Row.Reset(Self);
end;

procedure TGuiPropertyInspector.BeginUpdate;
begin
  Inc(FUpdates);
end;

procedure TGuiPropertyInspector.EndUpdate;
begin
  if FUpdates = 0 then raise EInvalidOperation.Create('Unbalanced property inspector update');
  Dec(FUpdates);
end;

procedure TGuiPropertyInspector.Arrange(const ABounds: TGuiRect);
var
  I, J: Integer;
  Section: TGuiExpander;
  Body: TGuiControl;
  Width, Y: TGuiFloat;
begin
  Width:=Max(0, ABounds.Width);
  if NOT OverlayScrollBars then Width:=Max(0, Width - Max(8, Style.ScrollBarSize));
  for I:=0 to ChildCount - 1 do
  begin
    Section:=TGuiExpander(Children[I]);
    Section.Align:=gaTop;
    Body:=Section.Content;
    Y:=Body.Padding.Top;
    for J:=0 to Body.ChildCount - 1 do
      if (Body.Children[J] IS TPropertyRow) AND Body.Children[J].Visible then
      begin
        TPropertyRow(Body.Children[J]).Layout(Y, Width, FRowHeight, FLabelWidth);
        Y:=Y + FRowHeight;
      end;
    Section.Margin:=GuiBoxLTRB(0, 0, ABounds.Width - Width, 0);
  end;
  inherited;
end;

procedure TGuiPropertyInspector.Paint(ACanvas: TGuiCanvas);
var
  Focus: TGuiControl;
  R, View: TGuiRect;
begin
  if NOT Visible then Exit;
  if Assigned(Context) then
  begin
    Focus:=Context.FocusedControl;
    if (Focus <> FLastFocus) AND Assigned(Focus) AND Focus.FocusVisible AND Context.ControlContains(Self, Focus) then
    begin
      R:=Focus.AbsoluteBounds;
      if Focus IS TGuiExpander then R:=TGuiExpander(Focus).HeaderRect;
      View:=AbsoluteBounds;
      if R.Top < View.Top then ScrollY:=ScrollY + R.Top - View.Top
      else if R.Top + R.Height > View.Top + ViewportHeight then ScrollY:=ScrollY + R.Top + R.Height - View.Top - ViewportHeight;
    end;
    FLastFocus:=Focus;
  end;
  inherited;
end;

end.
