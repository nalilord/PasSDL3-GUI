program BindingTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI;

type
  TProbe = class
  private
    FUI, FModel: Integer;
  public
    procedure Changed(Sender: TGuiControl);
    procedure Edited(Sender: TGuiProperty);
    function Validate(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean;
  end;

procedure TProbe.Changed(Sender: TGuiControl);
begin
  Inc(FUI);
end;

procedure TProbe.Edited(Sender: TGuiProperty);
begin
  Inc(FModel);
end;

function TProbe.Validate(Sender: TGuiProperty; const AValue: TGuiPropertyValue; out AError: String): Boolean;
begin
  Result:=Trim(AValue.Text) <> '';
  if NOT Result then AError:='Name required';
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

function Layer(const AName: String; AProbe: TProbe): TGuiPropertyModel;
var
  Prop: TGuiProperty;
begin
  Result:=TGuiPropertyModel.Create;
  Result.AddText('name', 'Name', AName).OnValidate:=AProbe.Validate;
  Result.AddNumber('x', 'Position X', 0, -1000, 1000, 2);
  Result.AddNumber('y', 'Position Y', 0, -1000, 1000, 2);
  Prop:=Result.AddNumber('alpha', 'Opacity', 100, 0, 100, 1);
  Prop.Suffix:='%';
  Prop.Increment:=0.5;
  Prop.Hint:='Layer opacity';
  Result.AddBoolean('visible', 'Visible', True);
  Result.AddColor('fill', 'Fill', GuiColor(10, 30, 50, 90));
  Result.AddChoice('blend', 'Blend', ['Normal', 'Add'], 0);
  Result.AddText('id', 'Identifier', 'ID42').ReadOnly:=True;
  Result.OnChange:=AProbe.Edited;
end;

procedure Run;
var
  Context: TGuiContext;
  Model, Other, Bad: TGuiPropertyModel;
  Probe: TProbe;
  View: TGuiBindings;
  Inspector: TGuiPropertyInspector;
  Slider: TGuiSlider;
  Alpha: TGuiNumericEdit;
  Name: TGuiEdit;
  Color: TGuiColorPicker;
  Choice: TGuiSegmentedButton;
  Visible: TGuiToggleSwitch;
  Error: String;
  Failed: Boolean;
  Before, After: Double;
  R: TGuiRect;
  I: Integer;
  Event: TGuiEvent;

  procedure Send(AKind: TGuiEventKind; X, Y: Single; AKey: Integer = 0);
  var
    E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=AKind;
    E.Position:=GuiPoint(X, Y);
    E.Button:=gmbLeft;
    E.KeyCode:=AKey;
    Context.ProcessEvent(E);
  end;

  procedure Drag;
  begin
    Send(gekMouseDown, 438, 30);
    Send(gekMouseMove, 460, 30);
    Send(gekMouseMove, 496, 30);
    Check((Context.CapturedControl = Slider) AND (Model['alpha'].Value.Number = Slider.Value) AND
      (Abs(Alpha.Value - Slider.Value) < 0.0001), 'Drag previews update model and sibling numeric editor');
  end;

begin
  Context:=TGuiContext.Create;
  Context.Resize(800, 600);
  Probe:=TProbe.Create;
  Model:=Layer('Logo', Probe);
  Other:=Layer('Camera', Probe);
  Bad:=TGuiPropertyModel.Create;
  View:=TGuiBindings.Create(Model);
  try
    Inspector:=TGuiPropertyInspector.Create;
    Context.Root.Add(Inspector);
    Inspector.Bounds:=GuiRect(0, 0, 370, 480);
    Inspector.OnChange:=Probe.Changed;
    View.BuildForm(Inspector, 'Transform');
    Slider:=TGuiSlider.Create;
    Context.Root.Add(Slider);
    Slider.Bounds:=GuiRect(410, 15, 320, 30);
    Slider.OnChange:=Probe.Changed;
    View.Bind('alpha', Slider);
    Context.UpdateLayout;
    Alpha:=TGuiNumericEdit(Inspector.FindEditor('alpha'));
    Name:=TGuiEdit(Inspector.FindEditor('name'));
    Visible:=TGuiToggleSwitch(Inspector.FindEditor('visible'));
    Color:=TGuiColorPicker(Inspector.FindEditor('fill'));
    Choice:=TGuiSegmentedButton(Inspector.FindEditor('blend'));
    Check((Alpha.Value = 100) AND (Alpha.Suffix = '%') AND (Alpha.Increment = 0.5) AND (Alpha.Decimals = 1) AND
      (Alpha.Hint = 'Layer opacity') AND (Choice.Items.Count = 2) AND (Choice.SelectedIndex = 0) AND
      NOT Inspector.FindEditor('id').Enabled AND NOT Inspector.ResetButton('id').Enabled, 'Generated form applies descriptors and read-only state');
    Model['alpha'].Value:=TGuiPropertyValue.FromNumber(60);
    View.Refresh;
    Check((Slider.Value = 60) AND (Alpha.Value = 60) AND (Probe.FUI = 0) AND (Probe.FModel = 1) AND
      NOT Model.History.CanUndo, 'Silent refresh updates both editors without callbacks or history entries');
    Check(NOT Model['alpha'].TrySetValue(TGuiPropertyValue.FromText('60'), Error) AND
      NOT Model['alpha'].TrySetValue(TGuiPropertyValue.FromNumber(101), Error) AND
      NOT Model['blend'].TrySetValue(TGuiPropertyValue.FromIndex(3), Error) AND (Model['alpha'].Value.Number = 60),
      'Invalid types, ranges and choices are rejected');
    Alpha.Value:=30;
    Check((Probe.FUI = 1) AND (Slider.Value = 30) AND (Probe.FModel = 2) AND (Model.History.UndoCaption = 'Opacity'),
      'One accepted edit raises the original inspector event once');
    Inspector.ResetProperty('alpha');
    Check((Slider.Value = 100) AND (Model['alpha'].Value.Number = 100), 'Inspector reset writes descriptor default');
    Visible.Checked:=False;
    Choice.SelectedIndex:=1;
    Color.SelectedColor:=GuiColor(55, 66, 77, 88);
    Check(NOT Model['visible'].Value.Checked AND (Model['blend'].Value.Index = 1) AND (Model['fill'].Value.Color.A = 88),
      'Toggle, choice and RGBA changes reach the typed model');
    Model['alpha'].ReadOnly:=True;
    Slider.Value:=50;
    Check(NOT Slider.Enabled AND (Slider.Value = 100) AND NOT Inspector.ResetButton('alpha').Enabled, 'Read-only field rejects editor writes');
    Model['alpha'].ReadOnly:=False;
    Context.SetFocus(Name);
    Name.Text:='Unsaved';
    Check(Model['name'].Value.Text = 'Logo', 'Text changes remain a draft');
    Send(gekKeyDown, 0, 0, 27);
    Check(Name.Text = 'Logo', 'Escape restores previous name');
    Name.Text:=' ';
    Send(gekKeyDown, 0, 0, 13);
    Check((Name.Text = 'Logo') AND (Pos('Name required', View.LastError) > 0), 'Custom validation reports error and restores value');
    Name.Text:='Overlay';
    Send(gekKeyDown, 0, 0, 13);
    Check((Model['name'].Value.Text = 'Overlay') AND (View.LastError = ''), 'Enter commits a valid draft');
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.Modifiers:=[gemCtrl];
    Event.KeyCode:=Ord('z');
    Context.ProcessEvent(Event);
    Check((Name.Text = 'Logo') AND (Model['name'].Value.Text = 'Logo'), 'Committed text uses document undo');
    Event.Handled:=False;
    Event.KeyCode:=Ord('y');
    Context.ProcessEvent(Event);
    Name.SelectAll;
    Event:=Default(TGuiEvent);
    Event.Kind:=gekTextInput;
    Event.Text:='Preview';
    Context.ProcessEvent(Event);
    Check(Name.Text = 'Preview', 'Native typing replaces selection');
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.Modifiers:=[gemCtrl];
    Event.KeyCode:=Ord('z');
    Context.ProcessEvent(Event);
    Check((Name.Text = 'Overlay') AND (Model['name'].Value.Text = 'Overlay') AND NOT Model.History.CanRedo,
      'Draft undo stays local to the editor');
    Name.Text:='Discard this';
    View.Model:=Other;
    Name.Undo;
    Check((Name.Text = 'Camera') AND (Model['name'].Value.Text = 'Overlay') AND NOT Other.History.CanUndo,
      'Layer switch discards the old draft and clears native editor undo');
    Name.Text:='Preview';
    Context.SetFocus(Slider);
    Check(Other['name'].Value.Text = 'Preview', 'Blur commits valid text to its original layer');
    Inspector.ResetProperty('name');
    Check(Other['name'].Value.Text = 'Camera', 'Reset follows the current layer default');
    View.Model:=Model;
    Context.SetFocus(Alpha);
    Alpha.Text:='109';
    Send(gekKeyDown, 0, 0, 13);
    Check(Alpha.Editing AND NOT View.Commit AND (Model['alpha'].Value.Number = 100), 'Out-of-range numeric draft is rejected without clamping');
    Send(gekKeyDown, 0, 0, 27);
    Check(NOT Alpha.Editing AND (Alpha.Value = 100), 'Escape cancels numeric draft');
    Alpha.Text:='75';
    Send(gekKeyDown, 0, 0, 13);
    Check((Alpha.Value = 75) AND (Slider.Value = 75), 'Typing commits to model and sibling');
    Event:=Default(TGuiEvent);
    Event.Kind:=gekKeyDown;
    Event.Modifiers:=[gemCtrl];
    Event.KeyCode:=Ord('z');
    Context.ProcessEvent(Event);
    Check((Alpha.Value = 100) AND (Slider.Value = 100) AND NOT Alpha.Editing, 'Idle numeric editor routes undo to document');
    Color.Text:='bad';
    Check(NOT View.Commit AND (Model['fill'].Value.Color.R = 55), 'Explicit commit rejects invalid hex');
    Color.Text:='#80808099';
    Check(View.Commit AND (Model['fill'].Value.Color.A = $99), 'Explicit commit includes pending hex colour');
    Model.History.Clear;
    Before:=Slider.Value;
    Drag;
    Send(gekMouseUp, 552, 30);
    After:=Slider.Value;
    Model.History.Undo;
    Check((After <> Before) AND (Alpha.Value = Before) AND NOT Model.History.CanUndo AND Model.History.CanRedo,
      'One drag creates a single undo step');
    Model.History.Redo;
    Check((Alpha.Value = After) AND NOT Model.History.CanRedo, 'Redo restores the last drag sample');
    Drag;
    Model['x'].Value:=TGuiPropertyValue.FromNumber(10);
    Check(Context.CapturedControl = Slider, 'Unrelated changes preserve drag capture');
    Model.History.Undo;
    Check((Slider.Value = Before) AND NOT Assigned(Context.CapturedControl), 'Undo during drag cancels preview first');
    Model.History.Redo;
    Model.History.Clear;
    Drag;
    Send(gekKeyDown, 0, 0, 27);
    Send(gekMouseUp, 593, 30);
    Check((Alpha.Value = After) AND NOT Model.History.CanUndo AND NOT Assigned(Context.CapturedControl), 'Escape rolls back drag and absorbs late release');
    Drag;
    View.Model:=Other;
    Send(gekMouseMove, 620, 30);
    Send(gekMouseUp, 620, 30);
    Check((Model['alpha'].Value.Number = After) AND (Slider.Value = 100) AND (Other['alpha'].Value.Number = 100),
      'Switching selection during capture restores the source and protects the new layer');
    Failed:=False;
    try
      View.Model:=Bad;
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (View.Model = Other), 'Incompatible selection leaves existing links intact');
    View.Model:=Model;
    Context.UpdateLayout;
    R:=Alpha.AbsoluteBounds;
    Send(gekMouseDown, R.Left + 8, R.Top + 8);
    Send(gekMouseMove, R.Left + 28, R.Top + 8);
    Check(Alpha.Dragging AND (Model['alpha'].Value.Number <> After), 'Numeric drag updates bound value live');
    Context.CancelInput;
    Check((Alpha.Value = After) AND NOT Model.History.CanUndo, 'Lost capture cancels the value transaction');
    Model.History.Limit:=2;
    for I:=1 to 5 do Alpha.Value:=I;
    Model.History.Undo;
    Model.History.Undo;
    Check((Alpha.Value = 3) AND NOT Model.History.CanUndo, 'Bounded history drops oldest operations');
    Alpha.Value:=18;
    Check(NOT Model.History.CanRedo, 'A new edit discards redo');
    Drag;
    FreeAndNil(Model);
    Send(gekMouseUp, 650, 30);
    Check((View.Model = nil) AND NOT Slider.Enabled AND NOT Assigned(Context.CapturedControl), 'Destroying the selected layer safely disconnects the view');
    View.Model:=Other;
    Check(Slider.Enabled AND (Name.Text = 'Camera'), 'Detached view can bind to another layer');
    Other.History.Clear;
    Send(gekMouseDown, 438, 30);
    Send(gekMouseMove, 460, 30);
    Slider.Free;
    Check(Other.History.CanUndo AND NOT Assigned(Context.CapturedControl), 'Removing a live editor seals its drag');
    Other.History.Undo;
    Check(Alpha.Value = 100, 'Undo survives removal of the originating editor');
    Other['alpha'].Value:=TGuiPropertyValue.FromNumber(58);
    Check(Alpha.Value = 58, 'Destroyed editor is skipped by model updates');
    View.Unbind(Alpha);
    Alpha.Value:=22;
    Check(Other['alpha'].Value.Number = 58, 'Explicit unbind restores ordinary editor behavior');
    Inspector.Free;
    View.Refresh;
    Check(True, 'Inspector may be destroyed before model and bindings');
  finally
    View.Free;
    Model.Free;
    Other.Free;
    Bad.Free;
    Context.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
