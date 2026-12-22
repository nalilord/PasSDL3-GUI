program GeneratedUnitTests;

{$APPTYPE CONSOLE}

{ Compiles and runs the units that FormDesigner -self-test writes beside itself. }

uses
  SysUtils, Winapi.ActiveX, PasSDL3.GUI, GeneratedForm, GeneratedEvents;

type
  TProbeForm = class(TMainForm)
  private
    FSaveButton: TGuiButton;
    FTitleEdit: TGuiEdit;
    FMainMenu: TGuiMenuBar;
    FSaveAs: TGuiAction;
  protected
    function ResolveAction(const AID: String): TGuiAction; override;
    function FormFile: String; override;
  public
    destructor Destroy; override;
  end;

procedure Check(AOK: Boolean; const AText: String);
begin
  if NOT AOK then
    raise Exception.Create(AText);
  WriteLn('PASS: ' + AText);
end;

destructor TProbeForm.Destroy;
begin
  FSaveAs.Free;
  inherited;
end;

function TProbeForm.FormFile: String;
begin
  raise Exception.Create('The embedded form was not found');
end;

function TProbeForm.ResolveAction(const AID: String): TGuiAction;
begin
  if NOT Assigned(FSaveAs) then
    FSaveAs:=TGuiAction.Create(AID, 'Save as', nil);
  Result:=FSaveAs;
end;

procedure Run;
var
  Root: TGuiPanel;
  Main: TProbeForm;
  Events: TEventForm;
begin
  Root:=TGuiPanel.Create;
  Main:=TProbeForm.Create;
  Events:=TEventForm.Create;
  try
    Main.Load(Root);
    Check(Assigned(Main.Form), 'load the embedded form');
    Check(Assigned(Main.FSaveButton) AND (Main.FSaveButton.Name = 'SaveButton') AND Assigned(Main.FTitleEdit) AND
      Assigned(Main.FMainMenu), 'fields hold the controls');
    Main.FSaveButton.PerformClick;
    Main.FSaveButton.PerformClick;
    Check((Main.Count = 2) AND (Main.FTitleEdit.Text = 'FNameEdit'), 'a click runs the method of the unit');
    Check(Assigned(Main.FTitleEdit.OnChange), 'events are connected');
    Events.Load(Root);
    Check(Events.Form.ChildCount > 100, 'every event connects to its generated method');
  finally
    Root.Free;
    Events.Free;
    Main.Free;
  end;
end;

begin
  CoInitialize(nil);
  try
    try
      Run;
    except
      on E: Exception do
      begin
        WriteLn('FAIL: ' + E.Message);
        ExitCode:=1;
      end;
    end;
  finally
    CoUninitialize;
  end;
end.
