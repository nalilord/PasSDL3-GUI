unit PasSDL3.GUI.Bindings;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.History,
  PasSDL3.GUI.Controls.Inspector;

type
  TGuiPropertyKind = (gpkText, gpkNumber, gpkBoolean, gpkColor, gpkChoice);
  TGuiPropertyValue = record
  private
    FKind: TGuiPropertyKind;
    FText: String;
    FNumber: Double;
    FBoolean: Boolean;
    FColor: TGuiColor;
    FIndex: Integer;
  public
    property Kind: TGuiPropertyKind read FKind;
    property Text: String read FText;
    property Number: Double read FNumber;
    property Checked: Boolean read FBoolean;
    property Color: TGuiColor read FColor;
    property Index: Integer read FIndex;
    function Same(const AOther: TGuiPropertyValue): Boolean;
    class function FromText(const AValue: String): TGuiPropertyValue; static;
    class function FromNumber(AValue: Double): TGuiPropertyValue; static;
    class function FromBoolean(AValue: Boolean): TGuiPropertyValue; static;
    class function FromColor(const AValue: TGuiColor): TGuiPropertyValue; static;
    class function FromIndex(AValue: Integer): TGuiPropertyValue; static;
  end;

  TGuiPropertyModel = class;
  TGuiProperty = class;
  TGuiBindings = class;
  TGuiValidateProperty = function(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean of object;
  TGuiPropertyEvent = procedure(Sender: TGuiProperty) of object;

  TGuiProperty = class
  private
    FModel: TGuiPropertyModel;
    FKey, FLabel, FHint, FSuffix: String;
    FDefault, FValue: TGuiPropertyValue;
    FMin, FMax, FIncrement: Double;
    FDecimals: Integer;
    FReadOnly: Boolean;
    FChoices: array of String;
    FValidate: TGuiValidateProperty;
    function WriteValue(const AValue: TGuiPropertyValue; ASource: TGuiValueLink; ARecord: Boolean; out AError: String): Boolean;
    procedure SetValue(const AValue: TGuiPropertyValue);
    procedure SetDecimals(AValue: Integer);
    procedure SetIncrement(AValue: Double);
    procedure SetReadOnly(AValue: Boolean);
    function GetCount: Integer;
    function GetChoice(AIndex: Integer): String;
    procedure Restore(const AValue: TGuiPropertyValue);
  public
    function TrySetValue(const AValue: TGuiPropertyValue; out AError: String): Boolean;
    procedure Reset;
    property Model: TGuiPropertyModel read FModel;
    property Key: String read FKey;
    property DisplayName: String read FLabel write FLabel;
    property Hint: String read FHint write FHint;
    property Suffix: String read FSuffix write FSuffix;
    property DefaultValue: TGuiPropertyValue read FDefault;
    property Value: TGuiPropertyValue read FValue write SetValue;
    property MinValue: Double read FMin;
    property MaxValue: Double read FMax;
    property Increment: Double read FIncrement write SetIncrement;
    property Decimals: Integer read FDecimals write SetDecimals;
    property ChoiceCount: Integer read GetCount;
    property Choices[AIndex: Integer]: String read GetChoice;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property OnValidate: TGuiValidateProperty read FValidate write FValidate;
  end;

  TGuiPropertyModel = class
  private
    FProperties: TStringList;
    FViews: TList;
    FHistory: TGuiUndoHistory;
    FOnChange: TGuiPropertyEvent;
    FActive: TGuiValueLink;
    FStart: TGuiPropertyValue;
    function Define(const AKey, ALabel: String; const ADefault: TGuiPropertyValue): TGuiProperty;
    function GetCount: Integer;
    function GetItem(AIndex: Integer): TGuiProperty;
    function GetProperty(const AKey: String): TGuiProperty;
    procedure UpdateViews(AProperty: TGuiProperty);
    procedure Publish(AProperty: TGuiProperty; ASource: TGuiValueLink);
    procedure RecordEdit(AProperty: TGuiProperty; const ABefore: TGuiPropertyValue);
    procedure FinishDrag(ACancel: Boolean);
    function GetHistory: TGuiUndoHistory;
  public
    constructor Create;
    destructor Destroy; override;
    function AddText(const AKey, ALabel, ADefault: String): TGuiProperty;
    function AddNumber(const AKey, ALabel: String; ADefault, AMin, AMax: Double; ADecimals: Integer = 2): TGuiProperty;
    function AddBoolean(const AKey, ALabel: String; ADefault: Boolean): TGuiProperty;
    function AddColor(const AKey, ALabel: String; const ADefault: TGuiColor): TGuiProperty;
    function AddChoice(const AKey, ALabel: String; const AItems: array of String; ADefault: Integer): TGuiProperty;
    function Find(const AKey: String): TGuiProperty;
    procedure CancelEdit;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: TGuiProperty read GetItem;
    property Properties[const AKey: String]: TGuiProperty read GetProperty; default;
    property History: TGuiUndoHistory read GetHistory;
    property OnChange: TGuiPropertyEvent read FOnChange write FOnChange;
  end;

  TGuiBindings = class
  private
    FLinks: TList;
    FModel: TGuiPropertyModel;
    FLastError: String;
    procedure SetModel(AValue: TGuiPropertyModel);
    procedure UpdateLinks(AProperty: TGuiProperty; AExcept: TGuiValueLink);
    procedure Disconnect;
  public
    constructor Create(AModel: TGuiPropertyModel = nil);
    destructor Destroy; override;
    procedure Bind(const AKey: String; AEditor: TGuiControl);
    procedure Unbind(AEditor: TGuiControl);
    procedure Refresh;
    procedure Cancel;
    function Commit: Boolean;
    procedure BuildForm(AInspector: TGuiPropertyInspector; const ATitle: String);
    property Model: TGuiPropertyModel read FModel write SetModel;
    property LastError: String read FLastError;
  end;

implementation

uses
  Math, PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Numeric,
  PasSDL3.GUI.Controls.Range, PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Colors;

type
  TEditorLink = class(TGuiValueLink)
  private
    FOwner: TGuiBindings;
    FKey: String;
    FKind: TGuiPropertyKind;
    FUpdating, FDraft, FWasEnabled: Boolean;
    FReset: TGuiControlRef;
    function GetField: TGuiProperty;
    function ReadValue: TGuiPropertyValue;
    function Apply: Boolean;
    function UseDocumentHistory: Boolean;
    procedure Sync;
    procedure Cancel;
    procedure CheckField(AField: TGuiProperty);
  public
    constructor Create(AOwner: TGuiBindings; const AKey: String; AEditor: TGuiControl);
    destructor Destroy; override;
    procedure Detached; override;
    function Changed: Boolean; override;
    function Reset: Boolean; override;
    procedure BeforeEvent(var AEvent: TGuiEvent); override;
    procedure AfterEvent(const AEvent: TGuiEvent); override;
    property Field: TGuiProperty read GetField;
  end;

  TPropertyHistory = class(TGuiUndoHistory)
  private
    FModel: TGuiPropertyModel;
  protected
    procedure BeforeReplay; override;
  end;

  TPropertyEdit = class(TGuiUndoCommand)
  private
    FField: TGuiProperty;
    FBefore, FAfter: TGuiPropertyValue;
  public
    constructor Create(AField: TGuiProperty; const ABefore: TGuiPropertyValue);
    procedure Undo; override;
    procedure Redo; override;
  end;

class function TGuiPropertyValue.FromText(const AValue: String): TGuiPropertyValue;
begin
  Result:=Default(TGuiPropertyValue);
  Result.FKind:=gpkText;
  Result.FText:=AValue;
end;

class function TGuiPropertyValue.FromNumber(AValue: Double): TGuiPropertyValue;
begin
  Result:=Default(TGuiPropertyValue);
  Result.FKind:=gpkNumber;
  Result.FNumber:=AValue;
end;

class function TGuiPropertyValue.FromBoolean(AValue: Boolean): TGuiPropertyValue;
begin
  Result:=Default(TGuiPropertyValue);
  Result.FKind:=gpkBoolean;
  Result.FBoolean:=AValue;
end;

class function TGuiPropertyValue.FromColor(const AValue: TGuiColor): TGuiPropertyValue;
begin
  Result:=Default(TGuiPropertyValue);
  Result.FKind:=gpkColor;
  Result.FColor:=AValue;
end;

class function TGuiPropertyValue.FromIndex(AValue: Integer): TGuiPropertyValue;
begin
  Result:=Default(TGuiPropertyValue);
  Result.FKind:=gpkChoice;
  Result.FIndex:=AValue;
end;

function TGuiPropertyValue.Same(const AOther: TGuiPropertyValue): Boolean;
begin
  if FKind <> AOther.FKind then Exit(False);
  case FKind of
    gpkText: Result:=FText = AOther.FText;
    gpkNumber: Result:=FNumber = AOther.FNumber;
    gpkBoolean: Result:=FBoolean = AOther.FBoolean;
    gpkColor: Result:=CompareMem(@FColor, @AOther.FColor, SizeOf(FColor));
    gpkChoice: Result:=FIndex = AOther.FIndex;
    else Result:=False;
  end;
end;

constructor TPropertyEdit.Create(AField: TGuiProperty; const ABefore: TGuiPropertyValue);
begin
  inherited Create(AField.DisplayName);
  FField:=AField;
  FBefore:=ABefore;
  FAfter:=AField.Value;
end;

procedure TPropertyEdit.Undo;
begin
  FField.Restore(FBefore);
end;

procedure TPropertyEdit.Redo;
begin
  FField.Restore(FAfter);
end;

procedure TPropertyHistory.BeforeReplay;
begin
  FModel.FinishDrag(True);
end;

constructor TGuiPropertyModel.Create;
begin
  inherited;
  FViews:=TList.Create;
  FProperties:=TStringList.Create;
  FProperties.OwnsObjects:=True;
  FHistory:=TPropertyHistory.Create;
  TPropertyHistory(FHistory).FModel:=Self;
end;

destructor TGuiPropertyModel.Destroy;
begin
  FActive:=nil;
  if Assigned(FViews) then
    while FViews.Count > 0 do TGuiBindings(FViews.Last).Disconnect;
  FViews.Free;
  FHistory.Free;
  FProperties.Free;
  inherited;
end;

function TGuiPropertyModel.Define(const AKey, ALabel: String; const ADefault: TGuiPropertyValue): TGuiProperty;
begin
  if (Trim(AKey) = '') OR Assigned(Find(AKey)) then raise EArgumentException.Create('Missing or duplicate property key ' + AKey);
  Result:=TGuiProperty.Create;
  Result.FModel:=Self;
  Result.FKey:=AKey;
  Result.FLabel:=ALabel;
  Result.FDefault:=ADefault;
  Result.FValue:=ADefault;
  Result.FIncrement:=1;
  FProperties.AddObject(AKey, Result);
end;

function TGuiPropertyModel.AddText(const AKey, ALabel, ADefault: String): TGuiProperty;
begin
  Result:=Define(AKey, ALabel, TGuiPropertyValue.FromText(ADefault));
end;

function TGuiPropertyModel.AddBoolean(const AKey, ALabel: String; ADefault: Boolean): TGuiProperty;
begin
  Result:=Define(AKey, ALabel, TGuiPropertyValue.FromBoolean(ADefault));
end;

function TGuiPropertyModel.AddColor(const AKey, ALabel: String; const ADefault: TGuiColor): TGuiProperty;
begin
  Result:=Define(AKey, ALabel, TGuiPropertyValue.FromColor(ADefault));
end;

function TGuiPropertyModel.AddNumber(const AKey, ALabel: String; ADefault, AMin, AMax: Double; ADecimals: Integer): TGuiProperty;
begin
  if IsNan(ADefault) OR IsInfinite(ADefault) OR IsNan(AMin) OR IsInfinite(AMin) OR IsNan(AMax) OR IsInfinite(AMax) OR
    (ADefault < AMin) OR (ADefault > AMax) OR (ADecimals < 0) OR (ADecimals > 12) then
    raise EArgumentException.Create('Invalid numeric descriptor ' + AKey);
  Result:=Define(AKey, ALabel, TGuiPropertyValue.FromNumber(ADefault));
  Result.FMin:=AMin;
  Result.FMax:=AMax;
  Result.FDecimals:=ADecimals;
end;

function TGuiPropertyModel.AddChoice(const AKey, ALabel: String; const AItems: array of String; ADefault: Integer): TGuiProperty;
var
  I: Integer;
begin
  if (ADefault < 0) OR (ADefault > High(AItems)) then raise EArgumentException.Create('Invalid choice default ' + AKey);
  Result:=Define(AKey, ALabel, TGuiPropertyValue.FromIndex(ADefault));
  SetLength(Result.FChoices, Length(AItems));
  for I:=0 to High(AItems) do Result.FChoices[I]:=AItems[I];
end;

function TGuiPropertyModel.GetCount: Integer;
begin
  Result:=FProperties.Count;
end;

function TGuiPropertyModel.GetItem(AIndex: Integer): TGuiProperty;
begin
  Result:=TGuiProperty(FProperties.Objects[AIndex]);
end;

function TGuiPropertyModel.Find(const AKey: String): TGuiProperty;
var
  I: Integer;
begin
  I:=FProperties.IndexOf(AKey);
  if I < 0 then Exit(nil);
  Result:=Items[I];
end;

function TGuiPropertyModel.GetProperty(const AKey: String): TGuiProperty;
begin
  Result:=Find(AKey);
  if NOT Assigned(Result) then raise EArgumentException.Create('Unknown property ' + AKey);
end;

function TGuiPropertyModel.GetHistory: TGuiUndoHistory;
begin
  Result:=FHistory;
end;

procedure TGuiPropertyModel.UpdateViews(AProperty: TGuiProperty);
var
  I: Integer;
begin
  for I:=0 to FViews.Count - 1 do TGuiBindings(FViews[I]).UpdateLinks(AProperty, nil);
end;

procedure TGuiPropertyModel.Publish(AProperty: TGuiProperty; ASource: TGuiValueLink);
var
  I: Integer;
begin
  for I:=0 to FViews.Count - 1 do TGuiBindings(FViews[I]).UpdateLinks(AProperty, ASource);
  if Assigned(FOnChange) then FOnChange(AProperty);
end;

procedure TGuiPropertyModel.RecordEdit(AProperty: TGuiProperty; const ABefore: TGuiPropertyValue);
begin
  if NOT ABefore.Same(AProperty.Value) then FHistory.RecordApplied(TPropertyEdit.Create(AProperty, ABefore));
end;

procedure TGuiPropertyModel.FinishDrag(ACancel: Boolean);
var
  Link: TEditorLink;
  Prop: TGuiProperty;
begin
  if NOT Assigned(FActive) then Exit;
  Link:=TEditorLink(FActive);
  FActive:=nil;
  Prop:=Link.Field;
  if ACancel then
  begin
    Link.ReleaseCapture;
    if NOT Prop.Value.Same(FStart) then Prop.Restore(FStart)
    else Link.Sync;
  end else
    RecordEdit(Prop, FStart);
end;

procedure TGuiPropertyModel.CancelEdit;
var
  I: Integer;
begin
  FinishDrag(True);
  for I:=0 to FViews.Count - 1 do TGuiBindings(FViews[I]).Cancel;
end;

function TGuiProperty.GetCount: Integer;
begin
  Result:=Length(FChoices);
end;

function TGuiProperty.GetChoice(AIndex: Integer): String;
begin
  if (AIndex < 0) OR (AIndex >= ChoiceCount) then raise EArgumentOutOfRangeException.Create('Choice index out of bounds');
  Result:=FChoices[AIndex];
end;

procedure TGuiProperty.SetDecimals(AValue: Integer);
begin
  if (AValue < 0) OR (AValue > 12) then raise EArgumentOutOfRangeException.Create('Invalid decimal count');
  FDecimals:=AValue;
end;

procedure TGuiProperty.SetIncrement(AValue: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue <= 0) then raise EArgumentException.Create('Invalid increment');
  FIncrement:=AValue;
end;

procedure TGuiProperty.SetReadOnly(AValue: Boolean);
begin
  if FReadOnly = AValue then Exit;
  if Assigned(FModel.FActive) AND (TEditorLink(FModel.FActive).Field = Self) then FModel.FinishDrag(True);
  FReadOnly:=AValue;
  FModel.UpdateViews(Self);
end;

procedure TGuiProperty.Restore(const AValue: TGuiPropertyValue);
begin
  FValue:=AValue;
  FModel.Publish(Self, nil);
end;

function TGuiProperty.WriteValue(const AValue: TGuiPropertyValue; ASource: TGuiValueLink; ARecord: Boolean; out AError: String): Boolean;
var
  Old: TGuiPropertyValue;
begin
  AError:='';
  if FValue.Kind <> AValue.Kind then AError:='Type mismatch'
  else if Assigned(ASource) AND FReadOnly then AError:='Read only'
  else if (AValue.Kind = gpkNumber) AND (IsNan(AValue.Number) OR IsInfinite(AValue.Number) OR
    (AValue.Number < FMin) OR (AValue.Number > FMax)) then AError:='Outside numeric range'
  else if (AValue.Kind = gpkChoice) AND ((AValue.Index < 0) OR (AValue.Index >= ChoiceCount)) then AError:='Invalid choice';
  if AError <> '' then Exit(False);
  if Assigned(FValidate) AND NOT FValidate(Self, AValue, AError) then
  begin
    if AError = '' then AError:='Invalid value';
    Exit(False);
  end;
  if Assigned(FModel.FActive) AND (FModel.FActive <> ASource) AND (TEditorLink(FModel.FActive).Field = Self) then
    FModel.FinishDrag(True);
  if AValue.Same(FValue) then Exit(True);
  Old:=FValue;
  FValue:=AValue;
  if ARecord AND (FModel.FActive <> ASource) then FModel.RecordEdit(Self, Old);
  FModel.Publish(Self, ASource);
  Result:=True;
end;

function TGuiProperty.TrySetValue(const AValue: TGuiPropertyValue; out AError: String): Boolean;
begin
  Result:=WriteValue(AValue, nil, False, AError);
end;

procedure TGuiProperty.SetValue(const AValue: TGuiPropertyValue);
var
  Error: String;
begin
  if NOT TrySetValue(AValue, Error) then raise EArgumentException.Create(FKey + ' - ' + Error);
end;

procedure TGuiProperty.Reset;
begin
  Value:=FDefault;
end;

constructor TEditorLink.Create(AOwner: TGuiBindings; const AKey: String; AEditor: TGuiControl);
begin
  inherited Create(AEditor);
  FOwner:=AOwner;
  FKey:=AKey;
  FWasEnabled:=Control.Enabled;
  if (Control IS TGuiNumericEdit) OR (Control IS TGuiSlider) then FKind:=gpkNumber
  else if Control IS TGuiColorPicker then FKind:=gpkColor
  else if (Control.ClassType = TGuiEdit) OR (Control.ClassType = TGuiMemo) then FKind:=gpkText
  else if (Control IS TGuiCheckBox) OR (Control IS TGuiToggleSwitch) then FKind:=gpkBoolean
  else if (Control IS TGuiSegmentedButton) AND NOT TGuiSegmentedButton(Control).MultiSelect then FKind:=gpkChoice
  else raise EArgumentException.Create('Unsupported editor ' + Control.ClassName);
  CheckField(Field);
end;

destructor TEditorLink.Destroy;
begin
  if Assigned(FOwner) AND Assigned(FOwner.FModel) AND (FOwner.FModel.FActive = Self) then FOwner.FModel.FinishDrag(True);
  if Assigned(FOwner) AND Assigned(Control) then Control.Enabled:=FWasEnabled;
  if Assigned(FReset) AND Assigned(FReset.Control) then FReset.Control.Enabled:=FWasEnabled;
  FReset.Free;
  inherited;
end;

function TEditorLink.GetField: TGuiProperty;
begin
  if NOT Assigned(FOwner.FModel) then Exit(nil);
  Result:=FOwner.FModel.Find(FKey);
end;

procedure TEditorLink.CheckField(AField: TGuiProperty);
var
  I: Integer;
  Choices: TGuiSegmentedButton;
begin
  if NOT Assigned(AField) OR (AField.Value.Kind <> FKind) then
    raise EArgumentException.Create('Missing or incompatible property ' + FKey);
  if FKind = gpkChoice then
  begin
    Choices:=TGuiSegmentedButton(Control);
    if AField.ChoiceCount <> Choices.Items.Count then raise EArgumentException.Create('Choice count mismatch ' + FKey);
    for I:=0 to AField.ChoiceCount - 1 do
      if (AField.Choices[I] <> Choices.Items[I]) OR NOT Choices.ItemEnabled[I] then
        raise EArgumentException.Create('Choice mismatch ' + FKey);
  end;
  if (Control IS TGuiSlider) AND ((Abs(AField.MinValue) > MaxSingle) OR (Abs(AField.MaxValue) > MaxSingle) OR
    (AField.Increment > MaxSingle)) then
    raise EArgumentException.Create('Slider range exceeds Single precision');
end;

function TEditorLink.ReadValue: TGuiPropertyValue;
begin
  case FKind of
    gpkText: Result:=TGuiPropertyValue.FromText(TGuiEdit(Control).Text);
    gpkColor: Result:=TGuiPropertyValue.FromColor(TGuiColorPicker(Control).SelectedColor);
    gpkChoice: Result:=TGuiPropertyValue.FromIndex(TGuiSegmentedButton(Control).SelectedIndex);
    gpkBoolean:
      if Control IS TGuiCheckBox then Result:=TGuiPropertyValue.FromBoolean(TGuiCheckBox(Control).Checked)
      else Result:=TGuiPropertyValue.FromBoolean(TGuiToggleSwitch(Control).Checked);
    gpkNumber:
      if Control IS TGuiSlider then Result:=TGuiPropertyValue.FromNumber(TGuiSlider(Control).Value)
      else Result:=TGuiPropertyValue.FromNumber(TGuiNumericEdit(Control).Value);
  end;
end;

procedure TEditorLink.Sync;
var
  Prop: TGuiProperty;
  Numeric: TGuiNumericEdit;
  Slider: TGuiSlider;
  Picker: TGuiColorPicker;
begin
  if NOT Assigned(Control) then Exit;
  FUpdating:=True;
  try
    FDraft:=False;
    ReleaseCapture;
    Prop:=Field;
    Control.Enabled:=FWasEnabled AND Assigned(Prop) AND NOT Prop.ReadOnly;
    if Assigned(FReset) AND Assigned(FReset.Control) then FReset.Control.Enabled:=Control.Enabled;
    if Control IS TGuiEdit then TGuiEdit(Control).CancelComposition;
    if Control IS TGuiColorPicker then TGuiColorPicker(Control).DroppedDown:=False;
    if NOT Assigned(Prop) then
    begin
      if Control IS TGuiNumericEdit then TGuiNumericEdit(Control).CancelEdit
      else if Control IS TGuiSlider then TGuiSlider(Control).Value:=TGuiSlider(Control).Value
      else if FKind = gpkText then TGuiEdit(Control).LoadText('');
      Exit;
    end;
    Control.Hint:=Prop.Hint;
    case FKind of
      gpkText: TGuiEdit(Control).LoadText(Prop.Value.Text);
      gpkBoolean:
        if Control IS TGuiCheckBox then TGuiCheckBox(Control).Checked:=Prop.Value.Checked
        else TGuiToggleSwitch(Control).Checked:=Prop.Value.Checked;
      gpkChoice: TGuiSegmentedButton(Control).SelectedIndex:=Prop.Value.Index;
      gpkColor:
      begin
        Picker:=TGuiColorPicker(Control);
        Picker.SelectedColor:=Prop.Value.Color;
        Picker.LoadText(Picker.Text);
      end;
      gpkNumber:
        if Control IS TGuiSlider then
        begin
          Slider:=TGuiSlider(Control);
          Slider.MinValue:=Prop.MinValue;
          Slider.MaxValue:=Prop.MaxValue;
          Slider.StepSize:=Prop.Increment;
          Slider.Value:=Prop.Value.Number;
        end else
        begin
          Numeric:=TGuiNumericEdit(Control);
          Numeric.SetRange(Prop.MinValue, Prop.MaxValue);
          Numeric.Increment:=Prop.Increment;
          Numeric.Decimals:=Prop.Decimals;
          Numeric.Suffix:=Prop.Suffix;
          Numeric.DefaultValue:=Prop.DefaultValue.Number;
          Numeric.Value:=Prop.Value.Number;
        end;
    end;
  finally
    FUpdating:=False;
  end;
end;

procedure TEditorLink.Cancel;
begin
  if Assigned(FOwner.FModel) AND (FOwner.FModel.FActive = Self) then FOwner.FModel.FinishDrag(True)
  else Sync;
end;

function TEditorLink.Apply: Boolean;
var
  Prop: TGuiProperty;
  Error: String;
begin
  Result:=False;
  Prop:=Field;
  if NOT Assigned(Control) OR NOT Assigned(Prop) then Exit;
  FDraft:=False;
  if (FKind = gpkText) OR (FKind = gpkColor) then TGuiEdit(Control).ClearUndoHistory;
  FOwner.FLastError:='';
  Result:=Prop.WriteValue(ReadValue, Self, True, Error);
  if NOT Result then
  begin
    FOwner.FLastError:=FKey + ' - ' + Error;
    Cancel;
  end;
end;

function TEditorLink.Reset: Boolean;
var
  Value: TGuiPropertyValue;
begin
  Result:=True;
  if NOT Assigned(Field) OR Field.ReadOnly then Exit;
  Cancel;
  Value:=Field.DefaultValue;
  case FKind of
    gpkText:
    begin
      TGuiEdit(Control).Text:=Value.Text;
      if FDraft then Apply;
    end;
    gpkNumber: if Control IS TGuiSlider then TGuiSlider(Control).Value:=Value.Number
      else TGuiNumericEdit(Control).Value:=Value.Number;
    gpkBoolean: if Control IS TGuiCheckBox then TGuiCheckBox(Control).Checked:=Value.Checked
      else TGuiToggleSwitch(Control).Checked:=Value.Checked;
    gpkChoice: TGuiSegmentedButton(Control).SelectedIndex:=Value.Index;
    gpkColor: TGuiColorPicker(Control).SelectedColor:=Value.Color;
  end;
end;

procedure TEditorLink.Detached;
begin
  { Detachment can happen inside a destructor. Seal a live change without
    calling application handlers or writing back into the departing editor. }
  if Assigned(FOwner.FModel) AND (FOwner.FModel.FActive = Self) then FOwner.FModel.FinishDrag(False);
  FDraft:=False;
end;

function TEditorLink.Changed: Boolean;
begin
  if FUpdating OR NOT Assigned(Field) then Exit(False);
  if Field.ReadOnly then
  begin
    Sync;
    Exit(False);
  end;
  if (Control IS TGuiNumericEdit) AND TGuiNumericEdit(Control).Editing then Exit(True);
  if (FKind = gpkText) AND Control.Focused then
  begin
    FDraft:=True;
    Exit(True);
  end;
  Result:=Apply;
end;

function TEditorLink.UseDocumentHistory: Boolean;
begin
  Result:=False;
  if NOT (Control IS TGuiEdit) OR Control.PopupOpen OR (TGuiEdit(Control).CompositionText <> '') then Exit;
  if Control IS TGuiNumericEdit then Exit(NOT TGuiNumericEdit(Control).Editing);
  if Control IS TGuiColorPicker then Exit(NOT TGuiColorPicker(Control).Editing);
  Result:=NOT FDraft;
end;

procedure TEditorLink.BeforeEvent(var AEvent: TGuiEvent);
var
  Model: TGuiPropertyModel;
  Numeric: TGuiNumericEdit;
begin
  Model:=FOwner.FModel;
  if NOT Assigned(Model) OR NOT Control.Enabled OR FUpdating then Exit;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND (FKind IN [gpkNumber, gpkColor]) then
  begin
    Model.FinishDrag(True);
    Model.FActive:=Self;
    Model.FStart:=Field.Value;
  end;
  if (AEvent.Kind = gekKeyDown) AND (gemPrimary IN AEvent.Modifiers) AND NOT (gemAlt IN AEvent.Modifiers) AND
    ((AEvent.KeyCode = 89) OR (AEvent.KeyCode = 90) OR (AEvent.KeyCode = 121) OR (AEvent.KeyCode = 122)) AND
    UseDocumentHistory then
  begin
    AEvent.Handled:=True;
    if NOT AEvent.KeyRepeat then
      if (AEvent.KeyCode IN [89, 121]) OR (gemShift IN AEvent.Modifiers) then Model.History.Redo
      else Model.History.Undo;
    Exit;
  end;
  if (AEvent.Kind = gekCancel) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27)) then
  begin
    if (Control IS TGuiEdit) AND (TGuiEdit(Control).CompositionText <> '') AND (AEvent.Kind = gekKeyDown) then Exit;
    if FDraft OR (Model.FActive = Self) OR ((Control IS TGuiNumericEdit) AND TGuiNumericEdit(Control).Editing) then
    begin
      AEvent.Handled:=True;
      FOwner.FLastError:='';
      Cancel;
    end;
    Exit;
  end;
  if (AEvent.Kind = gekBlur) AND (Model.FActive = Self) then Model.FinishDrag(True);
  if (AEvent.Kind = gekBlur) OR ((AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 13)) then
  begin
    if (Control IS TGuiEdit) AND (TGuiEdit(Control).CompositionText <> '') AND (AEvent.Kind = gekKeyDown) then Exit;
    if Control IS TGuiNumericEdit then
    begin
      Numeric:=TGuiNumericEdit(Control);
      if Numeric.Editing AND NOT Numeric.InputValid then
      begin
        FOwner.FLastError:=FKey + ' - Invalid number or outside range';
        if AEvent.Kind = gekBlur then Numeric.CancelEdit else AEvent.Handled:=True;
      end;
    end;
    if (FKind = gpkText) AND ((AEvent.Kind = gekBlur) OR NOT (Control IS TGuiMemo)) then
    begin
      if AEvent.Kind = gekKeyDown then AEvent.Handled:=True;
      if FDraft then Apply;
    end;
  end;
end;

procedure TEditorLink.AfterEvent(const AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND Assigned(FOwner.FModel) AND (FOwner.FModel.FActive = Self) then
    FOwner.FModel.FinishDrag(False);
end;

constructor TGuiBindings.Create(AModel: TGuiPropertyModel);
begin
  inherited Create;
  FLinks:=TList.Create;
  SetModel(AModel);
end;

destructor TGuiBindings.Destroy;
var
  Link: TEditorLink;
begin
  if Assigned(FLinks) then
  begin
    while FLinks.Count > 0 do
    begin
      Link:=TEditorLink(FLinks.Last);
      FLinks.Delete(FLinks.Count - 1);
      Link.Free;
    end;
    Disconnect;
    FLinks.Free;
  end;
  inherited;
end;

procedure TGuiBindings.Disconnect;
begin
  if NOT Assigned(FModel) then Exit;
  FModel.FViews.Remove(Self);
  FModel:=nil;
  Refresh;
end;

procedure TGuiBindings.SetModel(AValue: TGuiPropertyModel);
var
  I: Integer;
  Link: TEditorLink;
begin
  if FModel = AValue then Exit;
  if Assigned(AValue) then
    for I:=0 to FLinks.Count - 1 do
    begin
      Link:=TEditorLink(FLinks[I]);
      if Assigned(Link.Control) then Link.CheckField(AValue.Find(Link.FKey));
    end;
  Cancel;
  Disconnect;
  FModel:=AValue;
  if Assigned(FModel) then FModel.FViews.Add(Self);
  Refresh;
end;

procedure TGuiBindings.UpdateLinks(AProperty: TGuiProperty; AExcept: TGuiValueLink);
var
  I: Integer;
  Link: TEditorLink;
begin
  for I:=0 to FLinks.Count - 1 do
  begin
    Link:=TEditorLink(FLinks[I]);
    if (Link <> AExcept) AND ((AProperty = nil) OR (Link.Field = AProperty)) then Link.Sync;
  end;
end;

procedure TGuiBindings.Bind(const AKey: String; AEditor: TGuiControl);
var
  Link: TEditorLink;
begin
  Link:=TEditorLink.Create(Self, AKey, AEditor);
  try
    Link.Sync;
    FLinks.Add(Link);
  except
    Link.Free;
    raise;
  end;
end;

procedure TGuiBindings.Unbind(AEditor: TGuiControl);
var
  I: Integer;
  Link: TEditorLink;
begin
  for I:=FLinks.Count - 1 downto 0 do
  begin
    Link:=TEditorLink(FLinks[I]);
    if Link.Control <> AEditor then Continue;
    FLinks.Delete(I);
    Link.Free;
  end;
end;

procedure TGuiBindings.Refresh;
begin
  Cancel;
end;

procedure TGuiBindings.Cancel;
var
  I: Integer;
begin
  FLastError:='';
  for I:=0 to FLinks.Count - 1 do TEditorLink(FLinks[I]).Cancel;
end;

function TGuiBindings.Commit: Boolean;
var
  I: Integer;
  Link: TEditorLink;
  Numeric: TGuiNumericEdit;
begin
  FLastError:='';
  for I:=0 to FLinks.Count - 1 do
  begin
    Link:=TEditorLink(FLinks[I]);
    if NOT Assigned(Link.Control) OR NOT Assigned(Link.Field) then Continue;
    if (Link.Control IS TGuiEdit) AND (TGuiEdit(Link.Control).CompositionText <> '') then Exit(False);
    if Link.FDraft AND NOT Link.Apply then Exit(False);
    if Link.Control IS TGuiNumericEdit then
    begin
      Numeric:=TGuiNumericEdit(Link.Control);
      if Numeric.Editing then
      begin
        if NOT Numeric.InputValid then
        begin
          FLastError:=Link.FKey + ' - Invalid number or outside range';
          Exit(False);
        end;
        if NOT Numeric.CommitEdit OR (FLastError <> '') then Exit(False);
      end;
    end;
    if (Link.Control IS TGuiColorPicker) AND TGuiColorPicker(Link.Control).Editing AND NOT Link.Field.ReadOnly then
    begin
      if NOT TGuiColorPicker(Link.Control).CommitEdit then
      begin
        FLastError:=Link.FKey + ' - Invalid hexadecimal colour';
        Exit(False);
      end;
      if FLastError <> '' then Exit(False);
    end;
    if FModel.FActive = Link then
    begin
      FModel.FinishDrag(False);
      Link.Sync;
    end;
  end;
  Result:=True;
end;

procedure TGuiBindings.BuildForm(AInspector: TGuiPropertyInspector; const ATitle: String);
var
  Section: TGuiExpander;
  Prop: TGuiProperty;
  Editor: TGuiControl;
  I, Before: Integer;
  Link: TEditorLink;
begin
  if NOT Assigned(FModel) OR NOT Assigned(AInspector) then raise EArgumentException.Create('Expected a model and an inspector');
  Before:=FLinks.Count;
  Section:=AInspector.AddSection(ATitle);
  try
    for I:=0 to FModel.Count - 1 do
    begin
      Prop:=FModel.Items[I];
      case Prop.Value.Kind of
        gpkText: Editor:=AInspector.AddText(Section, Prop.Key, Prop.DisplayName, Prop.DefaultValue.Text);
        gpkNumber: Editor:=AInspector.AddNumber(Section, Prop.Key, Prop.DisplayName,
          Prop.DefaultValue.Number, Prop.MinValue, Prop.MaxValue, Prop.Decimals);
        gpkColor: Editor:=AInspector.AddColor(Section, Prop.Key, Prop.DisplayName, Prop.DefaultValue.Color);
        gpkBoolean: Editor:=AInspector.AddBoolean(Section, Prop.Key, Prop.DisplayName, Prop.DefaultValue.Checked);
        gpkChoice: Editor:=AInspector.AddChoice(Section, Prop.Key, Prop.DisplayName, Prop.FChoices, Prop.DefaultValue.Index);
        else raise EArgumentException.Create('Unsupported property');
      end;
      Bind(Prop.Key, Editor);
      Link:=TEditorLink(FLinks.Last);
      Link.FReset:=TGuiControlRef.Create(AInspector.ResetButton(Prop.Key));
      Link.FReset.Control.Enabled:=Editor.Enabled;
    end;
  except
    while FLinks.Count > Before do
    begin
      Link:=TEditorLink(FLinks.Last);
      FLinks.Delete(FLinks.Count - 1);
      Link.Free;
    end;
    Section.Free;
    raise;
  end;
end;

end.
