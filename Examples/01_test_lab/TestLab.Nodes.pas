unit TestLab.Nodes;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls;

type
  TTestLabNodes = class(TGuiPanel)
  private
    FEditor: TGuiNodeEditor;
    FStatus: TGuiLabel;
    FAudio, FLevel: TGuiColor;
    FAdded: Integer;
    procedure Button(const ACaption: String; X, W, ATag: Integer);
    procedure Populate;
    procedure Command(Sender: TGuiControl);
    procedure Refresh(Sender: TGuiControl);
  public
    constructor Create; override;
    property Editor: TGuiNodeEditor read FEditor;
  end;

implementation

procedure TTestLabNodes.Button(const ACaption: String; X, W, ATag: Integer);
var B: TGuiButton;
begin
  B:=TGuiButton.Create;
  B.Caption:=ACaption;
  B.Tag:=ATag;
  B.FontName:='inspector';
  B.Bounds:=GuiRect(X, 0, W, 30);
  B.OnClick:=Command;
  Add(B);
end;

constructor TTestLabNodes.Create;
var Help: TGuiLabel;
begin
  inherited;
  Bounds:=GuiRect(18, 82, 972, 504);
  FAudio:=GuiColor(75, 201, 188);
  FLevel:=GuiColor(243, 175, 88);
  Button('+ Gain', 0, 100, 1);
  Button('Group', 112, 90, 2);
  Button('Ungroup', 208, 90, 3);
  Button('Delete', 304, 90, 4);
  Button('Reset view', 744, 106, 5);
  Button('Reset graph', 856, 116, 6);
  FStatus:=TGuiLabel.Create;
  FStatus.FontName:='inspector';
  FStatus.Bounds:=GuiRect(414, 0, 326, 30);
  Add(FStatus);
  FEditor:=TGuiNodeEditor.Create;
  FEditor.Bounds:=GuiRect(0, 44, 972, 410);
  FEditor.FontName:='inspector';
  Add(FEditor);
  Help:=TGuiLabel.Create;
  Help.Caption:='Ctrl+click to select multiple nodes. Middle-drag to pan. Wheel to zoom. Green accepts a link, red rejects it.';
  Help.FontName:='inspector';
  Help.StyleClass:='Muted';
  Help.Bounds:=GuiRect(10, 464, 950, 30);
  Add(Help);
  Populate;
  FEditor.OnChange:=Refresh;
  FEditor.OnSelect:=Refresh;
end;

procedure TTestLabNodes.Populate;
var Voice, Music, Level, Dynamics, Mixer, Output: TGuiGraphNode;
begin
  FAdded:=0;
  FEditor.ClearGraph;
  FEditor.ResetView;
  Voice:=FEditor.AddNode('Microphone', 40, 88);
  Voice.AddOutput('Voice', 'audio', FAudio);
  Music:=FEditor.AddNode('Music bed', 40, 240);
  Music.AddOutput('Stereo', 'audio', FAudio);
  Voice.Selected:=True;
  Music.Selected:=True;
  FEditor.GroupSelected;
  FEditor.ClearSelection;
  Level:=FEditor.AddNode('Automation', 268, 286);
  Level.AddOutput('Level', 'level', FLevel);
  Dynamics:=FEditor.AddNode('Compressor', 284, 54);
  Dynamics.AddInput('In', 'audio', FAudio);
  Dynamics.AddOutput('Out', 'audio', FAudio);
  Mixer:=FEditor.AddNode('Mix bus', 522, 142);
  Mixer.AddInput('Voice', 'audio', FAudio);
  Mixer.AddInput('Music', 'audio', FAudio);
  Mixer.AddInput('Gain', 'level', FLevel);
  Mixer.AddInput('Aux', 'audio', FAudio);
  Mixer.AddOutput('Stereo', 'audio', FAudio);
  Output:=FEditor.AddNode('Speakers', 764, 204);
  Output.AddInput('Main', 'audio', FAudio);
  FEditor.Connect(Voice, 0, Dynamics, 0);
  FEditor.Connect(Dynamics, 0, Mixer, 0);
  FEditor.Connect(Music, 0, Mixer, 1);
  FEditor.Connect(Level, 0, Mixer, 2);
  FEditor.Connect(Mixer, 0, Output, 0);
  Mixer.Selected:=True;
  Refresh(nil);
end;

procedure TTestLabNodes.Command(Sender: TGuiControl);
var P: TGuiPoint;
    R: TGuiRect;
    N: TGuiGraphNode;
begin
  case Sender.Tag of
    1:
    begin
      Inc(FAdded);
      FEditor.ClearSelection;
      R:=FEditor.AbsoluteBounds;
      P:=FEditor.ScreenToGraph(GuiPoint(R.Left + 272 + 12 * (FAdded MOD 6), R.Top + 144 + 10 * (FAdded MOD 6)));
      N:=FEditor.AddNode('Gain ' + IntToStr(FAdded), P.X, P.Y);
      N.AddInput('In', 'audio', FAudio);
      N.AddInput('Gain', 'level', FLevel);
      N.AddOutput('Out', 'audio', FAudio);
      N.Selected:=True;
    end;
    2: FEditor.GroupSelected;
    3: FEditor.UngroupSelected;
    4: FEditor.DeleteSelected;
    5: FEditor.ResetView;
    6: Populate;
  end;
end;

procedure TTestLabNodes.Refresh(Sender: TGuiControl);
begin
  FStatus.Caption:=Format('%d nodes      %d links      %d selected', [FEditor.NodeCount, FEditor.LinkCount, FEditor.SelectionCount]);
end;

end.
