unit TestLab.Docking;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI;

type
  TWorkspaceDemo = class(TGuiPanel)
  private
    FDock: TGuiDockSpace;
    FNotes: TGuiDocumentTabs;
    FCues: TGuiListBox;
    FWave: TGuiWaveform;
    FRecall: TGuiButton;
    FDesktop: TGuiCheckBox;
    procedure Command(Sender: TGuiControl);
    procedure Jump(Sender: TGuiControl);
    procedure ImportFiles(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
    procedure SetScope(Sender: TGuiControl);
    procedure AddNote(const AID, ACaption, AText: String);
    procedure BuildWave;
  public
    constructor Create; override;
    function Exercise: Boolean;
  end;

implementation

uses
  Math, SysUtils;

procedure TWorkspaceDemo.AddNote(const AID, ACaption, AText: String);
var
  Editor: TGuiMemo;
begin
  Editor:=TGuiMemo.Create;
  FNotes.AddDocument(AID, ACaption).Add(Editor);
  Editor.Align:=gaClient;
  Editor.Text:=AText;
end;

procedure TWorkspaceDemo.BuildWave;
var
  I: Integer;
  T, Volume: Double;
  Samples: array of Single;
begin
  SetLength(Samples, 96000);
  for I:=0 to High(Samples) do
  begin
    T:=I / 8000;
    Volume:=(0.36 + 0.6 * Exp(-6 * Frac(T * 2))) * (0.78 + 0.22 * Sin(T * 4)) * Min(1.0, Min(T * 3, 12 - T));
    Samples[I]:=Volume * (0.57 * Sin(T * 444) + 0.27 * Cos(T * 997) + 0.16 * Sin(T * 3412));
  end;
  FWave.SetSamples(Samples, 8000);
  FWave.AddMarker(32000, 'Bridge');
  FWave.AddMarker(64000, 'Outro');
  Jump(nil);
end;

constructor TWorkspaceDemo.Create;
var
  Meter: TGuiVUMeter;
  Help: TGuiLabel;
  function Button(const ACaption: String; X, W, ATag: Integer): TGuiButton;
  begin
    Result:=TGuiButton.Create;
    Add(Result);
    Result.Bounds:=GuiRect(X, 14, W, 30);
    Result.Tag:=ATag;
    Result.Caption:=ACaption;
    Result.OnClick:=Command;
  end;
begin
  inherited;
  Bounds:=GuiRect(18, 1040, 966, 584);
  Button('Editing', 14, 108, 1);
  Button('Mixing', 128, 108, 2);
  Button('Save layout', 256, 124, 3);
  FRecall:=Button('Recall', 386, 96, 4);
  FRecall.Enabled:=False;
  Button('Pin / hide cues', 502, 150, 5);
  Button('Reopen notes', 658, 136, 6);
  FDesktop:=TGuiCheckBox.Create;
  Add(FDesktop);
  FDesktop.Bounds:=GuiRect(812, 14, 146, 30);
  FDesktop.Caption:='Desktop float';
  FDesktop.OnChange:=SetScope;

  FDock:=TGuiDockSpace.Create;
  Add(FDock);
  FDock.Bounds:=GuiRect(14, 58, 938, 472);
  FDock.HeaderHeight:=30;
  FWave:=TGuiWaveform.Create;
  FDock.AddPanel('wave', 'Music bed').Add(FWave);
  FWave.Align:=gaClient;
  FDock.Panels['wave'].Minimum:=GuiSize(230, 120);
  FCues:=TGuiListBox.Create;
  FDock.AddPanel('cues', 'Cue points', 'wave', gdpLeft, 0.21).Add(FCues);
  FCues.Align:=gaClient;
  FCues.ItemHeight:=34;
  FCues.OnFileDrop:=ImportFiles;
  FCues.Hint:='Drop files here to add their names to the session.';
  FCues.Items.Add('00:00     Intro');
  FCues.Items.Add('00:04     Bridge');
  FCues.Items.Add('00:08     Outro');
  FCues.SelectedIndex:=1;
  FCues.OnSelect:=Jump;
  BuildWave;
  FNotes:=TGuiDocumentTabs.Create;
  FDock.AddPanel('notes', 'Session notes', 'wave', gdpBottom, 0.39).Add(FNotes);
  FNotes.Align:=gaClient;
  FNotes.TabWidth:=124;
  FNotes.HeaderHeight:=28;
  AddNote('delivery', 'Delivery', 'Stereo mix   /   48 kHz'#10'Export after the final playback check.');
  AddNote('review', 'Review', '00:04     Bring the vocal up in the bridge.'#10#10'00:08     Hold the last beat before the fade.');
  Meter:=TGuiVUMeter.Create;
  FDock.AddPanel('levels', 'Levels', 'wave', gdpRight, 0.18).Add(Meter);
  Meter.Align:=gaClient;
  Meter.Levels[0]:=-7;
  Meter.Levels[1]:=-13;
  FDock.Select('wave');
  FDock.SaveLayout('Editing');
  FDock.Dock('levels', 'wave', gdpRight, 0.29);
  FDock.AutoHide('cues', gdpLeft);
  FDock.Dock('notes', 'wave', gdpCenter);
  FDock.Select('wave');
  FDock.SaveLayout('Mixing');
  FDock.RestoreLayout('Editing');

  Help:=TGuiLabel.Create;
  Add(Help);
  Help.Bounds:=GuiRect(16, 540, 934, 30);
  Help.Caption:='Drag a tab to the center to group, to an edge to split or outside to float. Double-click a panel tab to maximize.';
  Help.StyleClass:='Muted';
end;

procedure TWorkspaceDemo.Command(Sender: TGuiControl);
begin
  case Sender.Tag of
    1: FDock.RestoreLayout('Editing');
    2: FDock.RestoreLayout('Mixing');
    3:
    begin
      FDock.SaveLayout('Custom');
      FRecall.Enabled:=True;
    end;
    4: FDock.RestoreLayout('Custom');
    5: if FDock.Panels['cues'].Docked then FDock.AutoHide('cues', gdpLeft) else FDock.Redock('cues');
    6:
    begin
      FDock.Select('notes');
      FNotes.Select('delivery');
      FNotes.Select('review');
    end;
  end;
end;

procedure TWorkspaceDemo.ImportFiles(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
var I, First: Integer;
begin
  First:=FCues.ItemCount;
  FCues.Items.BeginUpdate;
  try
    for I:=0 to High(APaths) do FCues.Items.Add(ExtractFileName(APaths[I]));
  finally
    FCues.Items.EndUpdate;
  end;
  FCues.SelectedIndex:=First;
end;

procedure TWorkspaceDemo.Jump(Sender: TGuiControl);
var
  Start: Integer;
begin
  if (FCues.SelectedIndex < 0) OR (FCues.SelectedIndex > 2) then Exit;
  Start:=FCues.SelectedIndex * 32000;
  FWave.SelectRange(Start, Start + 32000);
  FWave.PlayheadTime:=FCues.SelectedIndex * 4000;
end;

procedure TWorkspaceDemo.SetScope(Sender: TGuiControl);
begin
  if FDesktop.Checked then FDock.FloatScope:=gtfsDesktop else FDock.FloatScope:=gtfsWorkspace;
  FNotes.FloatScope:=FDock.FloatScope;
end;

function TWorkspaceDemo.Exercise: Boolean;
begin
  FDock.RestoreLayout('Mixing');
  Result:=(FDock.Panels['cues'].Mode = gdmAutoHide) AND (FDock.Panels['notes'].Group = FDock.Panels['wave'].Group);
  FDock.Reveal('cues');
  Result:=Result AND FDock.Windows['cues'].Visible;
  FDock.RestoreLayout('Editing');
  FNotes.CloseDocument('review');
  Result:=Result AND (FNotes.SelectedID = 'delivery') AND (FDock.Panels['notes'].Group <> FDock.Panels['wave'].Group);
  FNotes.Select('review');
  FDock.Select('wave');
  Result:=Result AND (FNotes.SelectedID = 'review') AND (FWave.Parent = FDock.Windows['wave'].ClientPanel);
end;

end.
