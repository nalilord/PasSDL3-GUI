program RibbonXmlTests;

{$APPTYPE CONSOLE}

uses
  SysUtils, Winapi.ActiveX, PasSDL3.GUI, PasSDL3.GUI.Loader.XML;

type
  TProbe = class
    FSave: TGuiAction;
    function Resolve(const AID: String): TGuiAction;
  end;

function TProbe.Resolve(const AID: String): TGuiAction;
begin
  if AID = 'save' then Result:=FSave else Result:=nil;
end;

procedure Run;
var
  Probe: TProbe;
  Loader: TGuiXmlLoader;
  Root: TGuiPanel;
  Ribbon: TGuiRibbon;
  Group: TGuiRibbonGroup;
  Failed: Boolean;
begin
  Loader:=TGuiXmlLoader.Create;
  Probe:=TProbe.Create;
  Root:=TGuiPanel.Create;
  try
    Probe.FSave:=TGuiAction.Create('save', 'Save', nil);
    Loader.OnResolveAction:=Probe.Resolve;
    Ribbon:=TGuiRibbon(Loader.LoadFromString('<Ribbon mode="single"><Tab caption="Home" keyTip="H"><Group caption="Notes" priority="3">' +
      '<Button action="save" large="true" glyph="save"/><Edit width="115"/><Gallery items="Normal|Code"/></Group></Tab>' +
      '<Tab caption="Picture" contextual="true"/></Ribbon>', Root));
    Group:=Ribbon.ActiveTab.Groups[0];
    if (Ribbon.Mode <> grmSingleRow) OR Ribbon.Tabs[1].Visible OR (Group.Priority <> 3) OR (Group.ChildCount <> 3) OR
      (TGuiToolButton(Group.Children[0]).Action <> Probe.FSave) OR (TGuiToolButton(Group.Children[0]).Glyph <> gtgSave) OR
      NOT (Group.Children[1] IS TGuiEdit) OR (TGuiSegmentedButton(Group.Children[2]).Items.Count <> 2) then
      raise Exception.Create('Ribbon XML');
    Failed:=False;
    try
      Loader.LoadFromString('<Ribbon><Tab caption="Home"><Group caption="Tools"><Button action="bad"/></Group></Tab></Ribbon>', Root);
    except
      on E: EArgumentException do Failed:=True;
    end;
    if NOT Failed OR (Root.ChildCount <> 1) then raise Exception.Create('Unknown action cleanup');
    WriteLn('PASS: declarative ribbon, action lookup and failure cleanup');
  finally
    Root.Free;
    Probe.FSave.Free;
    Probe.Free;
    Loader.Free;
  end;
end;

begin
  CoInitialize(nil);
  try
    Run;
  finally
    CoUninitialize;
  end;
end.
