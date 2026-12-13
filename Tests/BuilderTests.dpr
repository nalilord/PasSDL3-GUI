program BuilderTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI;

type
  TProbe = class
  private
    FCalls: Integer;
  public
    procedure Changed(Sender: TGuiControl);
  end;

procedure TProbe.Changed(Sender: TGuiControl);
begin
  Inc(FCalls);
end;

procedure Check(AOk: Boolean; const AName: String);
begin
  if NOT AOk then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

procedure Run;
var
  Context: TGuiContext;
  Panel: TGuiPanel;
  Builder: TGuiBuilder;
  Probe: TProbe;
  Edit: TGuiEdit;
  Button: TGuiButton;
  Slider: TGuiSlider;
  CheckBox: TGuiCheckBox;
  External: TGuiLabel;
  R: TGuiRect;
  Ref, Other: TGuiControlRef;
  Failed: Boolean;
  I: Integer;
begin
  Context:=TGuiContext.Create;
  Probe:=TProbe.Create;
  Panel:=TGuiPanel.Create;
  Context.Root.Add(Panel);
  External:=TGuiLabel.Create;
  Panel.Add(External);
  Builder:=TGuiBuilder.Create(Panel);
  Ref:=TGuiControlRef.Create(Panel);
  Other:=TGuiControlRef.Create(Panel);
  try
    R:=GuiRect(10, 10, 150, 32);
    Builder.BeginUpdate;
    Edit:=Builder.Edit('name', 'Initial', R, Probe.Changed);
    Button:=Builder.Button('apply', 'Apply', R, Probe.Changed);
    Slider:=Builder.Slider('alpha', 0, 1, 0.5, R, Probe.Changed);
    CheckBox:=Builder.CheckBox('visible', 'Visible', True, R, Probe.Changed);
    Builder.EndUpdate;
    Check((Probe.FCalls = 0) AND (Edit.Text = 'Initial') AND CheckBox.Checked AND (Slider.Value = 0.5),
      'Builder applies initial values silently');
    Context.SetFocus(Edit);
    Edit.Text:='Unsaved';
    CheckBox.Checked:=False;
    Slider.Value:=0.75;
    Probe.FCalls:=0;
    for I:=1 to 5 do
    begin
      Builder.BeginUpdate;
      Builder.Button('apply', 'Save', R, Probe.Changed);
      Builder.Edit('name', 'New initial', R, Probe.Changed);
      Builder.Slider('alpha', 0, 1, 0.1, R, Probe.Changed);
      Builder.CheckBox('visible', 'Shown', True, R, Probe.Changed);
      Builder.EndUpdate;
    end;
    Button.PerformClick;
    Check((Probe.FCalls = 1) AND (Button.Caption = 'Save') AND (Panel.ChildCount = 5) AND
      (Panel.Children[0] = External) AND (Panel.Children[1] = Button), 'Builder reorders its own controls and routes one click');
    Check((Context.FocusedControl = Edit) AND (Builder.Find('name') = Edit) AND (Edit.Text = 'Unsaved') AND
      NOT CheckBox.Checked AND (Slider.Value = 0.75), 'Refresh preserves focus, draft and user state');
    Builder.BeginUpdate;
    Builder.Text('temporary', 'Temporary', R);
    Failed:=False;
    try
      Builder.Text('temporary', 'Duplicate', R);
    except
      on E: EArgumentException do Failed:=True;
    end;
    Builder.CancelUpdate;
    Check(Failed AND (Builder.Find('temporary') = nil) AND (Builder.Find('name') = Edit), 'Duplicate keys fail and partial additions can be cancelled');
    Builder.BeginUpdate;
    Failed:=False;
    try
      Builder.Button('name', 'Conflicting', R);
    except
      on E: EArgumentException do Failed:=True;
    end;
    Builder.CancelUpdate;
    Check(Failed, 'Builder rejects class changes for live keys');
    Other.Control:=Edit;
    Context.Root.Add(Button);
    Slider.Free;
    Check((Builder.Find('alpha') = nil) AND (Builder.Find('apply') = nil), 'External removal and reparenting are safe');
    Builder.BeginUpdate;
    Builder.Slider('alpha', 10, 20, 17, R);
    Builder.EndUpdate;
    Check((Context.FocusedControl = nil) AND (Other.Control = nil) AND (Panel.ChildCount = 2) AND
      (Button.Parent = Context.Root) AND (TGuiSlider(Builder.Find('alpha')).Value = 17), 'Omitted keys release only managed children');
    Other.Control:=Panel;
    Panel.Free;
    Check((Ref.Control = nil) AND (Other.Control = nil) AND (Builder.Parent = nil) AND (Builder.Find('alpha') = nil),
      'Parent destruction releases all live references');
    Failed:=False;
    try
      Builder.BeginUpdate;
    except
      on E: EInvalidOpException do Failed:=True;
    end;
    Check(Failed, 'Stale builders reject new updates');
  finally
    Other.Free;
    Ref.Free;
    Builder.Free;
    Context.Free;
    Probe.Free;
  end;
end;

begin
  Run;
end.
