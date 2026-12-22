unit FormDesigner.Guides;

{ Grid settings, guide lines, and the dialog that edits the settings. }

interface

uses
  Classes, SysUtils, IniFiles, Math, PasSDL3.GUI;

const
  { Holds the guide lines of a form or dialog. The loader ignores it. }
  GUIDES_NAME = 'designGuides';

type
  TGridStyle = (gsDots, gsCrosses, gsLines);

  TGridOptions = class
  private
    FShow, FSnap, FAlign, FRulers, FGuides, FLock: Boolean;
    FStyle: TGridStyle;
    FWidth, FHeight: Integer;
    procedure SetWidth(AValue: Integer);
    procedure SetHeight(AValue: Integer);
  public
    constructor Create;
    procedure Load(const AFileName: String);
    procedure Save(const AFileName: String);
    property Show: Boolean read FShow write FShow;
    property Snap: Boolean read FSnap write FSnap;
    { Lines up with the edges and centers of other controls. }
    property Align: Boolean read FAlign write FAlign;
    property Rulers: Boolean read FRulers write FRulers;
    property Guides: Boolean read FGuides write FGuides;
    property Lock: Boolean read FLock write FLock;
    property Style: TGridStyle read FStyle write FStyle;
    property Width: Integer read FWidth write SetWidth;
    property Height: Integer read FHeight write SetHeight;
  end;

  TGuideLine = record
  private
    FVertical: Boolean;
    FPosition: Integer;
  public
    { A vertical line stands at an x position, a horizontal one at a y position. }
    property Vertical: Boolean read FVertical write FVertical;
    property Position: Integer read FPosition write FPosition;
  end;

  TGuideLines = TArray<TGuideLine>;

  TGridDialog = class(TGuiDialog)
  private
    FOptions: TGridOptions;
    FChecks: array[0..5] of TGuiCheckBox;
    FStyle: TGuiSegmentedButton;
    FSize: array[0..1] of TGuiSpinEdit;
    FLoading: Boolean;
    FOnChange: TNotifyEvent;
    procedure Changed(Sender: TGuiControl);
  public
    constructor Create(AOptions: TGridOptions); reintroduce;
    { Copies the options into the controls. }
    procedure Refresh;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

{ x120 y64 stands for a vertical line at 120 and a horizontal one at 64. }
function GuidesFromText(const AText: String): TGuideLines;
function GuidesToText(const AGuides: TGuideLines): String;
function GuideLine(AVertical: Boolean; APosition: Integer): TGuideLine;

implementation

function GuideLine(AVertical: Boolean; APosition: Integer): TGuideLine;
begin
  Result.FVertical:=AVertical;
  Result.FPosition:=APosition;
end;

function GuidesFromText(const AText: String): TGuideLines;
var
  Part: String;
  Position: Integer;
begin
  Result:=nil;
  for Part IN AText.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    if CharInSet(Part[1], ['x', 'y']) AND TryStrToInt(Copy(Part, 2, MaxInt), Position) then
      Result:=Result + [GuideLine(Part[1] = 'x', Position)];
end;

function GuidesToText(const AGuides: TGuideLines): String;
var
  Guide: TGuideLine;
begin
  Result:='';
  for Guide IN AGuides do
    if Guide.Vertical then
      Result:=Result + ' x' + IntToStr(Guide.Position)
    else
      Result:=Result + ' y' + IntToStr(Guide.Position);
  Result:=Trim(Result);
end;

{ TGridOptions }

constructor TGridOptions.Create;
begin
  inherited;
  FShow:=True;
  FSnap:=True;
  FAlign:=True;
  FRulers:=True;
  FGuides:=True;
  FWidth:=8;
  FHeight:=8;
end;

procedure TGridOptions.SetWidth(AValue: Integer);
begin
  FWidth:=EnsureRange(AValue, 2, 200);
end;

procedure TGridOptions.SetHeight(AValue: Integer);
begin
  FHeight:=EnsureRange(AValue, 2, 200);
end;

procedure TGridOptions.Load(const AFileName: String);
var
  Ini: TMemIniFile;
begin
  Ini:=TMemIniFile.Create(AFileName);
  try
    FShow:=Ini.ReadBool('Grid', 'Show', FShow);
    FSnap:=Ini.ReadBool('Grid', 'Snap', FSnap);
    FAlign:=Ini.ReadBool('Grid', 'AlignToControls', FAlign);
    FRulers:=Ini.ReadBool('Grid', 'Rulers', FRulers);
    FGuides:=Ini.ReadBool('Grid', 'Guides', FGuides);
    FLock:=Ini.ReadBool('Grid', 'LockGuides', FLock);
    FStyle:=TGridStyle(EnsureRange(Ini.ReadInteger('Grid', 'Style', Ord(FStyle)), 0, Ord(High(TGridStyle))));
    Width:=Ini.ReadInteger('Grid', 'Width', FWidth);
    Height:=Ini.ReadInteger('Grid', 'Height', FHeight);
  finally
    Ini.Free;
  end;
end;

procedure TGridOptions.Save(const AFileName: String);
var
  Ini: TMemIniFile;
begin
  ForceDirectories(ExtractFilePath(AFileName));
  Ini:=TMemIniFile.Create(AFileName);
  try
    Ini.WriteBool('Grid', 'Show', FShow);
    Ini.WriteBool('Grid', 'Snap', FSnap);
    Ini.WriteBool('Grid', 'AlignToControls', FAlign);
    Ini.WriteBool('Grid', 'Rulers', FRulers);
    Ini.WriteBool('Grid', 'Guides', FGuides);
    Ini.WriteBool('Grid', 'LockGuides', FLock);
    Ini.WriteInteger('Grid', 'Style', Ord(FStyle));
    Ini.WriteInteger('Grid', 'Width', FWidth);
    Ini.WriteInteger('Grid', 'Height', FHeight);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

{ TGridDialog }

constructor TGridDialog.Create(AOptions: TGridOptions);
const
  CAPTIONS: array[0..5] of String = ('Show the grid', 'Snap to the grid', 'Line up with other controls', 'Show the rulers',
    'Show guide lines', 'Lock guide lines');
  TOPS: array[0..5] of Integer = (52, 84, 214, 246, 278, 310);
  SIZES: array[0..1] of String = ('Width', 'Height');
var
  I: Integer;

  procedure Text(const ACaption: String; X, Y: Single);
  var
    Line: TGuiLabel;
  begin
    Line:=TGuiLabel.Create;
    Add(Line);
    Line.Caption:=ACaption;
    Line.Bounds:=GuiRect(X, Y, 70, 32);
  end;

begin
  inherited Create;
  FOptions:=AOptions;
  Title:='Grid and guides';
  WindowMode:=gdwmMovable;
  StandardButtons:=[gsbClose];
  Bounds:=GuiRect(0, 0, 380, 420);
  for I:=0 to High(FChecks) do
  begin
    FChecks[I]:=TGuiCheckBox.Create;
    Add(FChecks[I]);
    FChecks[I].Caption:=CAPTIONS[I];
    FChecks[I].Bounds:=GuiRect(24, TOPS[I], 330, 28);
    FChecks[I].OnChange:=Changed;
  end;
  Text('Style', 24, 122);
  FStyle:=TGuiSegmentedButton.Create;
  Add(FStyle);
  FStyle.Bounds:=GuiRect(96, 122, 258, 32);
  FStyle.AddItem('Dots');
  FStyle.AddItem('Crosses');
  FStyle.AddItem('Lines');
  FStyle.OnChange:=Changed;
  for I:=0 to 1 do
  begin
    Text(SIZES[I], 24 + I * 170, 164);
    FSize[I]:=TGuiSpinEdit.Create;
    Add(FSize[I]);
    FSize[I].MinValue:=2;
    FSize[I].MaxValue:=200;
    FSize[I].Bounds:=GuiRect(96 + I * 168, 164, 90, 32);
    FSize[I].OnChange:=Changed;
  end;
  Refresh;
end;

procedure TGridDialog.Refresh;
begin
  FLoading:=True;
  try
    FChecks[0].Checked:=FOptions.Show;
    FChecks[1].Checked:=FOptions.Snap;
    FChecks[2].Checked:=FOptions.Align;
    FChecks[3].Checked:=FOptions.Rulers;
    FChecks[4].Checked:=FOptions.Guides;
    FChecks[5].Checked:=FOptions.Lock;
    FStyle.SelectedIndex:=Ord(FOptions.Style);
    FSize[0].Value:=FOptions.Width;
    FSize[1].Value:=FOptions.Height;
  finally
    FLoading:=False;
  end;
end;

procedure TGridDialog.Changed(Sender: TGuiControl);
begin
  if FLoading then
    Exit;
  FOptions.Show:=FChecks[0].Checked;
  FOptions.Snap:=FChecks[1].Checked;
  FOptions.Align:=FChecks[2].Checked;
  FOptions.Rulers:=FChecks[3].Checked;
  FOptions.Guides:=FChecks[4].Checked;
  FOptions.Lock:=FChecks[5].Checked;
  FOptions.Style:=TGridStyle(Max(0, FStyle.SelectedIndex));
  FOptions.Width:=FSize[0].Value;
  FOptions.Height:=FSize[1].Value;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

end.
