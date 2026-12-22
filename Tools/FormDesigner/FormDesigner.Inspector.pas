unit FormDesigner.Inspector;

interface

uses
  Classes, SysUtils, StrUtils, Math, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Lists, PasSDL3.GUI.Controls.Colors,
  FormDesigner.Document, FormDesigner.Catalog, FormDesigner.Guides;

type
  TInspectorRow = class
  private
    FProp: TFormProp;
    FCaption: TGuiLabel;
    FEditor: TGuiControl;
    FReset, FMore: TGuiButton;
    FShown: String;
    FAssigned, FMixed: Boolean;
  end;

  { Folds a group of properties. }
  TInspectorHeading = class(TGuiLabel)
  private
    FFolded: Boolean;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
  end;

  { AValue is ignored when AReset is set and the attribute goes away. }
  TInspectorCommit = function(const AProp: TFormProp; const AValue: String; AReset: Boolean): Boolean of object;
  TInspectorFallback = function(ANode: TFormNode; const AName: String): String of object;
  TInspectorNames = function: TArray<String> of object;
  TInspectorEdit = procedure(const AProp: TFormProp) of object;

  { An object inspector for the selected elements. An empty editor stands for the
    loader default, which it shows as a placeholder. }
  TFormInspector = class(TGuiScrollBox)
  private
    FRows: TObjectList<TInspectorRow>;
    FHeadings: TList<TInspectorHeading>;
    FFolded: TDictionary<String, Boolean>;
    FFilter: String;
    FShowEvents: Boolean;
    FNodes: TFormNodes;
    FSignature, FShownNodes: String;
    FUpdating: Boolean;
    FOnCommit: TInspectorCommit;
    FOnFallback: TInspectorFallback;
    FOnNames: TInspectorNames;
    FOnEdit: TInspectorEdit;
    FOnChanged: TNotifyEvent;
    FOnOpen: TInspectorEdit;
    procedure HeadingClicked(Sender: TGuiControl);
    procedure MoreClicked(Sender: TGuiControl);
    procedure EventPressed(Sender: TGuiControl; const Event: TGuiEvent);
    procedure Toggled(Sender: TGuiControl);
    procedure SetFilter(const AValue: String);
    procedure SetShowEvents(AValue: Boolean);
    procedure AddRow(const AProp: TFormProp);
    procedure Load(ARow: TInspectorRow);
    procedure Send(ARow: TInspectorRow; const AValue: String; AReset: Boolean);
    function RowOf(AControl: TGuiControl): TInspectorRow;
    procedure Submitted(Sender: TGuiControl);
    procedure Chosen(Sender: TGuiControl);
    procedure ResetClicked(Sender: TGuiControl);
  public
    constructor Create; override;
    destructor Destroy; override;
    { Returns True when the rows were rebuilt and need the theme. }
    function ShowNodes(const ANodes: TFormNodes): Boolean;
    { Takes over a value the user typed and left without pressing Enter. }
    procedure CommitPending(AFocused: TGuiControl);
    function EditorFor(const AName: String): TGuiControl;
    { The heading of a group, or nil. }
    function HeadingFor(const ASection: String): TGuiControl;
    procedure FoldAll(AFolded: Boolean);
    procedure Arrange(const ABounds: TGuiRect); override;
    property OnCommit: TInspectorCommit read FOnCommit write FOnCommit;
    property OnFallback: TInspectorFallback read FOnFallback write FOnFallback;
    { Names of the controls that a property can refer to. }
    property OnNames: TInspectorNames read FOnNames write FOnNames;
    { Asks for a larger editor, such as the one for list entries. }
    property OnEdit: TInspectorEdit read FOnEdit write FOnEdit;
    { Asks for the code behind an event. }
    property OnOpen: TInspectorEdit read FOnOpen write FOnOpen;
    { The rows changed. Call ShowNodes again once the current event is over. }
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
    { Shows the events instead of the properties. }
    property ShowEvents: Boolean read FShowEvents write SetShowEvents;
    { Shows properties whose name contains this text, folded or not. }
    property Filter: String read FFilter write SetFilter;
  end;

function ColorToHex(const AColor: TGuiColor): String;
{ The properties of an element. A row has one for each column of its list. }
function NodeProps(ANode: TFormNode): TFormProps;

implementation

uses
  PasSDL3.GUI.Theme.Files;

const
  ROW_HEIGHT = 30;
  DEFAULT_TEXT = '(default)';
  MIXED_TEXT = '(mixed)';

function ColorToHex(const AColor: TGuiColor): String;
begin
  Result:=Format('#%.2X%.2X%.2X', [AColor.R, AColor.G, AColor.B]);
  if AColor.A < 255 then
    Result:=Result + IntToHex(AColor.A, 2);
end;

function DisplayName(const AName: String): String;
var
  C: Char;
begin
  { stepSize reads better as Step size. }
  Result:='';
  for C IN AName do
    if Result = '' then
      Result:=UpCase(C)
    else
    if CharInSet(C, ['A'..'Z']) then
      Result:=Result + ' ' + Chr(Ord(C) + 32)
    else
      Result:=Result + C;
end;

function NodeProps(ANode: TFormNode): TFormProps;
var
  Cell: TFormProp;
  I, Column: Integer;
begin
  Result:=KindOf(ANode.Kind).Props;
  if NOT SameText(ANode.Kind, 'row') OR NOT Assigned(ANode.Parent) then
    Exit;
  Column:=0;
  for I:=0 to ANode.Parent.Count - 1 do
    if SameText(ANode.Parent.Children[I].Kind, 'column') then
    begin
      Cell:=Default(TFormProp);
      Cell.Name:='c' + IntToStr(Column);
      Cell.Title:=ANode.Parent.Children[I]['caption'];
      Cell.Section:='Cells';
      Result:=Result + [Cell];
      Inc(Column);
    end;
end;

constructor TInspectorHeading.Create;
begin
  inherited;
  { Labels ignore the mouse unless they are enabled. }
  Enabled:=True;
end;

procedure TInspectorHeading.PaintSelf(ACanvas: TGuiCanvas);
var
  R, Mark: TGuiRect;
begin
  R:=AbsoluteBounds;
  if Hovered then
    ACanvas.FillRect(R, GuiColor(Style.TextColor.R, Style.TextColor.G, Style.TextColor.B, 18));
  Mark:=GuiRect(R.Left + 2, R.Top + R.Height / 2 - 2, 8, 4);
  if FFolded then
  begin
    ACanvas.DrawLine(GuiPoint(R.Left + 4, Mark.Top - 2), GuiPoint(R.Left + 8, Mark.Top + 2), 1.5, Style.TextColor);
    ACanvas.DrawLine(GuiPoint(R.Left + 8, Mark.Top + 2), GuiPoint(R.Left + 4, Mark.Top + 6), 1.5, Style.TextColor);
  end else
    ACanvas.DrawChevron(Mark, Style.TextColor);
  DrawControlText(ACanvas, Caption, GuiInflateRect(R, GuiBoxLTRB(16, 0, 0, 0)), Style.TextColor);
end;

constructor TFormInspector.Create;
var
  Name: String;
begin
  inherited;
  FFolded:=TDictionary<String, Boolean>.Create;
  for Name IN ['State colors', 'Background images', 'Scroll bar', 'Slider', 'Focus and selection'] do
    FFolded.Add(Name, True);
  FRows:=TObjectList<TInspectorRow>.Create(True);
  FHeadings:=TList<TInspectorHeading>.Create;
end;

destructor TFormInspector.Destroy;
begin
  FUpdating:=True;
  Clear;
  FHeadings.Free;
  FFolded.Free;
  FRows.Free;
  inherited;
end;

function TFormInspector.RowOf(AControl: TGuiControl): TInspectorRow;
var
  Row: TInspectorRow;
begin
  Result:=nil;
  for Row IN FRows do
    if Assigned(AControl) AND ((Row.FEditor = AControl) OR (Row.FReset = AControl) OR (Row.FMore = AControl)) then
      Exit(Row);
end;

function TFormInspector.EditorFor(const AName: String): TGuiControl;
var
  Row: TInspectorRow;
begin
  Result:=nil;
  for Row IN FRows do
    if Row.FProp.Name = AName then
      Exit(Row.FEditor);
end;

function TFormInspector.HeadingFor(const ASection: String): TGuiControl;
var
  Heading: TInspectorHeading;
begin
  Result:=nil;
  for Heading IN FHeadings do
    if Heading.Caption = ASection then
      Exit(Heading);
end;

procedure TFormInspector.FoldAll(AFolded: Boolean);
var
  I: Integer;
  Prop: TFormProp;
begin
  for I:=0 to KindCount - 1 do
    FFolded.AddOrSetValue(KindAt(I).Title, AFolded);
  for Prop IN KindOf('listview').Props + KindOf('dialog').Props + KindOf('gui').Props do
    FFolded.AddOrSetValue(Prop.Section, AFolded);
  FFolded.AddOrSetValue('Cells', AFolded);
  FFolded.AddOrSetValue('Other attributes', AFolded);
  FSignature:='';
  if Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure TFormInspector.AddRow(const AProp: TFormProp);
var
  Row: TInspectorRow;
  Combo: TGuiComboBox;
  Choice: String;
  Toggles: TGuiSegmentedButton;
begin
  Row:=TInspectorRow.Create;
  FRows.Add(Row);
  Row.FProp:=AProp;
  Row.FCaption:=TGuiLabel.Create;
  Add(Row.FCaption);
  Row.FCaption.Caption:=AProp.Title;
  if AProp.Title = '' then
    Row.FCaption.Caption:=DisplayName(AProp.Name.Replace('style.', ''));
  Row.FCaption.Hint:=AProp.Name;
  Row.FCaption.FontName:='small';
  Row.FCaption.ClipChildren:=True;
  case AProp.Kind of
    fpkBoolean, fpkEnum, fpkControl:
    begin
      Combo:=TGuiComboBox.Create;
      Row.FEditor:=Combo;
      Add(Combo);
      Combo.AddItem(DEFAULT_TEXT);
      if AProp.Default <> '' then
        Combo.Items[0]:=AProp.Default + ' ' + DEFAULT_TEXT;
      if AProp.Kind = fpkBoolean then
      begin
        Combo.AddItem('true');
        Combo.AddItem('false');
      end else
        for Choice IN AProp.Choices do
          Combo.AddItem(Choice);
      if (AProp.Kind = fpkControl) AND Assigned(FOnNames) then
        for Choice IN FOnNames() do
          Combo.AddItem(Choice);
      Combo.OnSelect:=Chosen;
    end;

    fpkColor:
    begin
      Row.FEditor:=TGuiColorPicker.Create;
      Add(Row.FEditor);
    end;

    fpkSet:
    begin
      Toggles:=TGuiSegmentedButton.Create;
      Row.FEditor:=Toggles;
      Add(Toggles);
      Toggles.MultiSelect:=True;
      for Choice IN AProp.Choices do
        Toggles.Items.Add(UpperCase(Copy(Choice, 1, IfThen(Length(AProp.Choices) > 4, 1, 2))));
      Toggles.Hint:=String.Join(', ', AProp.Choices);
      Toggles.OnChange:=Toggled;
    end;

    else
    begin
      Row.FEditor:=TGuiEdit.Create;
      Add(Row.FEditor);
      TGuiEdit(Row.FEditor).OnSubmit:=Submitted;
      case AProp.Kind of
        fpkList: Row.FEditor.Hint:='Separate entries with |';
        fpkNumbers: Row.FEditor.Hint:='Numbers separated by commas. One number sets all sides of a margin or padding.';
        fpkDate: Row.FEditor.Hint:='Year-month-day, such as 2026-03-04';
        fpkImage: Row.FEditor.Hint:='An image file, #RRGGBB, two colors for a gradient, or file; 8 to stretch around 8 pixel edges';
        fpkEvent: Row.FEditor.Hint:='A method of your form class. Double-click to write its code.';
        fpkAction: Row.FEditor.Hint:='The ID that your OnResolveAction knows';
      end;
      if (AProp.Kind IN [fpkList, fpkImage, fpkEvent]) OR (AProp.Name = 'text') OR (AProp.Name = 'message') then
      begin
        Row.FMore:=TGuiButton.Create;
        Add(Row.FMore);
        Row.FMore.Caption:='...';
        Row.FMore.TabStop:=False;
        Row.FMore.Hint:='Edit';
        if AProp.Kind = fpkEvent then
        begin
          Row.FMore.Hint:='Choose a method';
          Row.FEditor.OnMouseDown:=EventPressed;
        end;
        Row.FMore.OnClick:=MoreClicked;
      end;
    end;
  end;
  Row.FEditor.FontName:='small';
  Row.FReset:=TGuiButton.Create;
  Add(Row.FReset);
  Row.FReset.StyleClass:='Quiet';
  Row.FReset.Caption:='x';
  Row.FReset.FontName:='small';
  Row.FReset.TabStop:=False;
  Row.FReset.Hint:='Use the default';
  Row.FReset.OnClick:=ResetClicked;
end;

{ Copies the attribute into its editor. }
procedure TFormInspector.Load(ARow: TInspectorRow);
var
  I: Integer;
  Hint, Value: String;
  Combo: TGuiComboBox;
  Color: TGuiColor;
  Toggles: TGuiSegmentedButton;
begin
  ARow.FShown:=FNodes[0][ARow.FProp.Name];
  ARow.FAssigned:=FNodes[0].Has(ARow.FProp.Name);
  ARow.FMixed:=False;
  for I:=1 to High(FNodes) do
    if (FNodes[I][ARow.FProp.Name] <> ARow.FShown) OR (FNodes[I].Has(ARow.FProp.Name) <> ARow.FAssigned) then
      ARow.FMixed:=True;
  if ARow.FMixed then
  begin
    ARow.FShown:='';
    ARow.FAssigned:=True;
  end;
  Hint:=ARow.FProp.Default;
  if (Hint = '') AND Assigned(FOnFallback) then
    Hint:=FOnFallback(FNodes[0], ARow.FProp.Name);
  if ARow.FMixed then
    Hint:=MIXED_TEXT;
  if ARow.FEditor IS TGuiComboBox then
  begin
    Combo:=TGuiComboBox(ARow.FEditor);
    Combo.Items[0]:=Trim(Hint + ' ' + DEFAULT_TEXT);
    I:=0;
    if ARow.FMixed then
      I:=-1
    else
    if ARow.FAssigned then
    begin
      Value:=ARow.FShown;
      if ARow.FProp.Kind = fpkBoolean then
      begin
        if SameText(Value, 'yes') OR (Value = '1') then
          Value:='true';
        if SameText(Value, 'no') OR (Value = '0') then
          Value:='false';
      end;
      I:=Combo.Items.IndexOf(Value);
      { Keep a value the catalog does not list. }
      if I < 0 then
        I:=Combo.AddItem(Value);
    end;
    Combo.SelectedIndex:=I;
  end else
  if ARow.FEditor IS TGuiSegmentedButton then
  begin
    Toggles:=TGuiSegmentedButton(ARow.FEditor);
    Value:=ARow.FShown;
    if NOT ARow.FAssigned then
      Value:=Hint;
    Value:=',' + LowerCase(Value.Replace(' ', '')) + ',';
    for I:=0 to High(ARow.FProp.Choices) do
      Toggles.Selected[I]:=Pos(',' + LowerCase(ARow.FProp.Choices[I]) + ',', Value) > 0;
  end else
  if ARow.FEditor IS TGuiColorPicker then
  begin
    Color:=GuiColor(0, 0, 0, 0);
    if ARow.FAssigned AND NOT ARow.FMixed then
      Color:=GuiColorFromHex(ARow.FShown, Color);
    TGuiColorPicker(ARow.FEditor).SelectedColor:=Color;
    ARow.FShown:=ColorToHex(Color);
  end else
  begin
    TGuiEdit(ARow.FEditor).LoadText(ARow.FShown);
    ARow.FShown:=TGuiEdit(ARow.FEditor).Text;
    TGuiEdit(ARow.FEditor).Placeholder:=Hint;
  end;
  ARow.FReset.Visible:=ARow.FAssigned AND (ARow.FProp.Kind <> fpkName);
end;

function TFormInspector.ShowNodes(const ANodes: TFormNodes): Boolean;
var
  Node: TFormNode;
  Prop, Other: TFormProp;
  Props, Common: TFormProps;
  Row: TInspectorRow;
  Name, Signature, Section: String;
  Found: Boolean;
  Heading: TInspectorHeading;
  Folded, Same: Boolean;
  I: Integer;
begin
  FNodes:=ANodes;
  Props:=NodeProps(ANodes[0]);
  { Attributes outside the catalog stay visible and editable. }
  for Name IN ANodes[0].Names do
  begin
    { Guide lines are dragged on the rulers. }
    Found:=Name = GUIDES_NAME;
    for Prop IN Props do
      Found:=Found OR (Prop.Name = Name);
    if NOT Found then
    begin
      Other:=Default(TFormProp);
      Other.Name:=Name;
      Other.Section:='Other attributes';
      Props:=Props + [Other];
    end;
  end;
  Common:=nil;
  for Prop IN Props do
  begin
    Found:=(Length(ANodes) = 1) OR (Prop.Kind <> fpkName);
    for Node IN ANodes do
      if Node <> ANodes[0] then
      begin
        Found:=Found AND (Node.Has(Prop.Name) OR (Node.Kind = ANodes[0].Kind));
        if NOT Found then
          for Other IN NodeProps(Node) do
            Found:=Found OR ((Other.Name = Prop.Name) AND (Other.Kind = Prop.Kind) AND (Prop.Kind <> fpkName));
        if NOT Found then
          Break;
      end;
    Found:=Found AND ((Prop.Kind = fpkEvent) = FShowEvents);
    { Folded groups keep their heading. A filter looks into all of them. }
    if Found AND (FFilter <> '') then
      Found:=ContainsText(Prop.Name + ' ' + DisplayName(Prop.Name), FFilter);
    if Found then
      Common:=Common + [Prop];
  end;

  { The events that forms use most come first. }
  if FShowEvents then
    for Name IN ['onSelect', 'onChange', 'onClick'] do
      for I:=1 to High(Common) do
        if Common[I].Name = Name then
        begin
          Prop:=Common[I];
          Delete(Common, I, 1);
          Insert([Prop], Common, 0);
          Break;
        end;

  { Folding keeps the place in the list. Another element starts at the top. }
  Signature:='';
  for Node IN ANodes do
    Signature:=Signature + IntToStr(Node.ID) + ' ';
  Same:=Signature = FShownNodes;
  FShownNodes:=Signature;
  Signature:=FFilter + '/' + BoolToStr(FShowEvents) + '/';
  for Node IN ANodes do
    Signature:=Signature + IntToStr(Node.ID) + ' ';
  for Prop IN Common do
    Signature:=Signature + Prop.Name + ' ';
  if Assigned(FOnNames) then
    Signature:=Signature + String.Join(' ', FOnNames());
  Result:=Signature <> FSignature;
  FUpdating:=True;
  try
    if Result then
    begin
      FSignature:=Signature;
      FRows.Clear;
      FHeadings.Clear;
      Clear;
      if NOT Same then
        ScrollY:=0;
      Section:='';
      Heading:=nil;
      for Prop IN Common do
      begin
        if (Prop.Section <> Section) AND NOT FShowEvents then
        begin
          Section:=Prop.Section;
          Heading:=TInspectorHeading.Create;
          Add(Heading);
          Folded:=False;
          FFolded.TryGetValue(Section, Folded);
          Heading.FFolded:=Folded AND (FFilter = '');
          Heading.OnClick:=HeadingClicked;
          Heading.Cursor:=gmcHand;
          Heading.Caption:=Section;
          Heading.FontName:='strong';
          Heading.Tag:=FRows.Count;
          FHeadings.Add(Heading);
        end;
        if NOT Assigned(Heading) OR NOT Heading.FFolded then
          AddRow(Prop);
      end;
    end;
    for Row IN FRows do
      Load(Row);
  finally
    FUpdating:=False;
  end;
  InvalidateLayout;
end;

procedure TFormInspector.Send(ARow: TInspectorRow; const AValue: String; AReset: Boolean);
begin
  if FUpdating OR NOT Assigned(FOnCommit) then
    Exit;
  { A refused value makes room for the one still in the document. }
  if NOT FOnCommit(ARow.FProp, AValue, AReset) then
  begin
    FUpdating:=True;
    try
      Load(ARow);
    finally
      FUpdating:=False;
    end;
  end else
    ARow.FShown:=AValue;
end;

procedure TFormInspector.Submitted(Sender: TGuiControl);
var
  Row: TInspectorRow;
  Value: String;
begin
  Row:=RowOf(Sender);
  if NOT Assigned(Row) then
    Exit;
  Value:=TGuiEdit(Sender).Text;
  if Value <> Row.FShown then
    { Text may be empty on purpose. A number may not. }
    Send(Row, Value, (Value = '') AND (Row.FProp.Kind <> fpkText));
end;

procedure TFormInspector.Chosen(Sender: TGuiControl);
var
  Combo: TGuiComboBox;
begin
  Combo:=TGuiComboBox(Sender);
  if FUpdating OR (Combo.SelectedIndex < 0) then
    Exit;
  Send(RowOf(Sender), Combo.Items[Combo.SelectedIndex], Combo.SelectedIndex = 0);
end;

procedure TFormInspector.Toggled(Sender: TGuiControl);
var
  Row: TInspectorRow;
  Value: String;
  I: Integer;
begin
  Row:=RowOf(Sender);
  if FUpdating OR NOT Assigned(Row) then
    Exit;
  Value:='';
  for I:=0 to High(Row.FProp.Choices) do
    if TGuiSegmentedButton(Sender).Selected[I] then
      Value:=Value + ',' + Row.FProp.Choices[I];
  Delete(Value, 1, 1);
  if Value = '' then
    Value:='none';
  Send(Row, Value, False);
end;

procedure TFormInspector.HeadingClicked(Sender: TGuiControl);
begin
  FFolded.AddOrSetValue(Sender.Caption, NOT TInspectorHeading(Sender).FFolded);
  FSignature:='';
  if Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure TFormInspector.MoreClicked(Sender: TGuiControl);
begin
  if Assigned(FOnEdit) then
    FOnEdit(RowOf(Sender).FProp);
end;

procedure TFormInspector.EventPressed(Sender: TGuiControl; const Event: TGuiEvent);
begin
  if (Event.Clicks = 2) AND (Event.Button = gmbLeft) AND Assigned(FOnOpen) then
    FOnOpen(RowOf(Sender).FProp);
end;

procedure TFormInspector.SetFilter(const AValue: String);
begin
  FFilter:=Trim(AValue);
  if Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure TFormInspector.SetShowEvents(AValue: Boolean);
begin
  FShowEvents:=AValue;
  if Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure TFormInspector.ResetClicked(Sender: TGuiControl);
begin
  Send(RowOf(Sender), '', True);
end;

procedure TFormInspector.CommitPending(AFocused: TGuiControl);
var
  Row: TInspectorRow;
  Picker: TGuiColorPicker;
begin
  for Row IN FRows do
  begin
    if Row.FEditor IS TGuiColorPicker then
    begin
      { Dragging through the color field ends in a single change. }
      Picker:=TGuiColorPicker(Row.FEditor);
      if NOT Picker.DroppedDown AND (ColorToHex(Picker.SelectedColor) <> Row.FShown) then
      begin
        Send(Row, ColorToHex(Picker.SelectedColor), False);
        Exit;
      end;
    end else
    if (Row.FEditor.ClassType = TGuiEdit) AND (Row.FEditor <> AFocused) AND (TGuiEdit(Row.FEditor).Text <> Row.FShown) then
    begin
      Submitted(Row.FEditor);
      Exit;
    end;
  end;
end;

procedure TFormInspector.Arrange(const ABounds: TGuiRect);
var
  I, Heading: Integer;
  Y, Width, Side: Single;
  Row: TInspectorRow;
begin
  Width:=ABounds.Width - Max(8, Style.ScrollBarSize) - 4;
  Side:=Round(Width * 0.42);
  Y:=4;
  Heading:=0;
  for I:=0 to FRows.Count do
  begin
    while (Heading < FHeadings.Count) AND (FHeadings[Heading].Tag = I) do
    begin
      if Heading > 0 then
        Y:=Y + 4;
      FHeadings[Heading].Bounds:=GuiRect(8, Y, Width - 8, 24);
      Y:=Y + 26;
      Inc(Heading);
    end;
    if I = FRows.Count then
      Break;
    Row:=FRows[I];
    Row.FCaption.Bounds:=GuiRect(8, Y, Side - 12, ROW_HEIGHT - 4);
    Row.FEditor.Bounds:=GuiRect(Side, Y, Max(20, Width - Side - 24), ROW_HEIGHT - 4);
    if Assigned(Row.FMore) then
    begin
      Row.FEditor.Bounds:=GuiRect(Side, Y, Max(20, Width - Side - 50), ROW_HEIGHT - 4);
      Row.FMore.Padding:=GuiBox(0);
      Row.FMore.Bounds:=GuiRect(Width - 48, Y, 24, ROW_HEIGHT - 4);
    end;
    { The theme pads buttons more than this one can spare. }
    Row.FReset.Padding:=GuiBox(0);
    Row.FReset.Bounds:=GuiRect(Width - 22, Y + 2, 20, ROW_HEIGHT - 8);
    Y:=Y + ROW_HEIGHT;
  end;
  inherited;
end;

end.
