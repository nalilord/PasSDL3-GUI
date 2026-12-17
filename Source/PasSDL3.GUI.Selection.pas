unit PasSDL3.GUI.Selection;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types, PasSDL3.GUI.Core,
  PasSDL3.GUI.Renderer.Canvas;

type
  TGuiItemKeyEvent = function(Sender: TGuiControl; AIndex: Integer): String of object;
  TGuiSelectionKey = function(AViewIndex: Integer): String of object;
  TGuiSelectionLink = class;

  { Keys are application identities. An empty key denotes a missing or loading row. }
  TGuiSelection = class
  private
    FKeys: TDictionary<String, Byte>;
    FAnchor: String;
    FLinks: TList<TGuiSelectionLink>;
    FRevision: UInt64;
    function GetCount: Integer;
    procedure AssignFrom(ASource: TGuiSelection);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure Select(const AKey: String);
    procedure Add(const AKey: String);
    procedure Remove(const AKey: String);
    procedure Toggle(const AKey: String);
    procedure RenameKey(const AOldKey, ANewKey: String);
    function Contains(const AKey: String): Boolean;
    procedure CopyTo(ADest: TStrings);
    property Count: Integer read GetCount;
    property Anchor: String read FAnchor;
    property Revision: UInt64 read FRevision;
  end;

  TGuiSelectionArea = record
    FView, FFirst: TGuiRect;
    FStepX, FStepY, FFrozen: TGuiFloat;
    FColumns, FCount: Integer;
  end;

  { One link per view. The model may outlive all its views or be destroyed first. }
  TGuiSelectionLink = class
  private
    FModel, FSnapshot: TGuiSelection;
    FKeyAt: TGuiSelectionKey;
    FAnchorIndex: Integer;
    FPress, FPointer: TGuiPoint;
    FStartY: TGuiFloat;
    FModifiers: TGuiEventModifiers;
    FDragging, FSuppress, FFixed: Boolean;
    FLastScroll, FRevision: UInt64;
    procedure SetModel(AValue: TGuiSelection);
    procedure UpdateBox(const AArea: TGuiSelectionArea; AScroll: TGuiFloat);
    procedure Finish;
    function BoxRect(const AView: TGuiRect; AScroll: TGuiFloat): TGuiRect;
  public
    constructor Create(AKeyAt: TGuiSelectionKey);
    destructor Destroy; override;
    function Selected(AIndex: Integer; AFallback: Boolean): Boolean;
    procedure Choose(AIndex, ACount: Integer; const AEvent: TGuiEvent);
    procedure Start(const AEvent: TGuiEvent; const AView: TGuiRect; AScroll: TGuiFloat);
    function Handle(var AEvent: TGuiEvent; const AArea: TGuiSelectionArea; AScroll: TGuiFloat): Boolean;
    procedure Tick(const AArea: TGuiSelectionArea; var AScroll: TGuiFloat; AMax: TGuiFloat);
    procedure Paint(ACanvas: TGuiCanvas; const AView: TGuiRect; AScroll: TGuiFloat; AColor: TGuiColor);
    procedure Cancel;
    property Model: TGuiSelection read FModel write SetModel;
    property Suppress: Boolean read FSuppress;
    property Dragging: Boolean read FDragging;
  end;

function GuiSelectionRows(const AView: TGuiRect; AHeight, AScroll: TGuiFloat; ACount: Integer): TGuiSelectionArea;

implementation

constructor TGuiSelection.Create;
begin
  inherited;
  FKeys:=TDictionary<String, Byte>.Create;
  FLinks:=TList<TGuiSelectionLink>.Create;
end;

destructor TGuiSelection.Destroy;
begin
  if Assigned(FLinks) then
    while FLinks.Count > 0 do FLinks.Last.Model:=nil;
  FLinks.Free;
  FKeys.Free;
  inherited;
end;

function TGuiSelection.GetCount: Integer;
begin
  Result:=FKeys.Count;
end;

procedure TGuiSelection.Clear;
begin
  if (Count = 0) AND (FAnchor = '') then Exit;
  FKeys.Clear;
  FAnchor:='';
  Inc(FRevision);
end;

procedure TGuiSelection.Select(const AKey: String);
begin
  if (Count = 1) AND (FAnchor = AKey) AND Contains(AKey) then Exit;
  Clear;
  Add(AKey);
end;

procedure TGuiSelection.Add(const AKey: String);
begin
  if (AKey = '') OR Contains(AKey) then Exit;
  if FAnchor = '' then FAnchor:=AKey;
  FKeys.Add(AKey, 0);
  Inc(FRevision);
end;

procedure TGuiSelection.Remove(const AKey: String);
begin
  if NOT Contains(AKey) then Exit;
  FKeys.Remove(AKey);
  if FAnchor = AKey then FAnchor:='';
  Inc(FRevision);
end;

procedure TGuiSelection.RenameKey(const AOldKey, ANewKey: String);
begin
  if (AOldKey = ANewKey) OR NOT Contains(AOldKey) then Exit;
  FKeys.Remove(AOldKey);
  if ANewKey <> '' then FKeys.AddOrSetValue(ANewKey, 0);
  if FAnchor = AOldKey then FAnchor:=ANewKey;
  Inc(FRevision);
end;

procedure TGuiSelection.Toggle(const AKey: String);
begin
  if Contains(AKey) then Remove(AKey) else Add(AKey);
end;

function TGuiSelection.Contains(const AKey: String): Boolean;
begin
  Result:=FKeys.ContainsKey(AKey);
end;

procedure TGuiSelection.CopyTo(ADest: TStrings);
var Key: String;
begin
  ADest.BeginUpdate;
  try
    ADest.Clear;
    for Key IN FKeys.Keys do ADest.Add(Key);
  finally
    ADest.EndUpdate;
  end;
end;

procedure TGuiSelection.AssignFrom(ASource: TGuiSelection);
var Key: String;
begin
  Clear;
  for Key IN ASource.FKeys.Keys do Add(Key);
  FAnchor:=ASource.Anchor;
end;

function GuiSelectionRows(const AView: TGuiRect; AHeight, AScroll: TGuiFloat; ACount: Integer): TGuiSelectionArea;
begin
  Result.FFrozen:=0;
  Result.FView:=AView;
  Result.FFirst:=GuiRect(AView.Left, AView.Top - AScroll, AView.Width, AHeight);
  Result.FStepX:=AView.Width;
  Result.FStepY:=AHeight;
  Result.FColumns:=1;
  Result.FCount:=ACount;
end;

constructor TGuiSelectionLink.Create(AKeyAt: TGuiSelectionKey);
begin
  inherited Create;
  FKeyAt:=AKeyAt;
  FAnchorIndex:=-1;
end;

destructor TGuiSelectionLink.Destroy;
begin
  SetModel(nil);
  inherited;
end;

procedure TGuiSelectionLink.SetModel(AValue: TGuiSelection);
begin
  if FModel = AValue then Exit;
  Finish;
  if Assigned(FModel) then FModel.FLinks.Remove(Self);
  FModel:=AValue;
  if Assigned(FModel) then FModel.FLinks.Add(Self);
  FAnchorIndex:=-1;
  FSuppress:=False;
end;

function TGuiSelectionLink.Selected(AIndex: Integer; AFallback: Boolean): Boolean;
begin
  if NOT Assigned(FModel) then Exit(AFallback);
  Result:=(AIndex >= 0) AND FModel.Contains(FKeyAt(AIndex));
end;

procedure TGuiSelectionLink.Choose(AIndex, ACount: Integer; const AEvent: TGuiEvent);
var
  I: Integer;
  Key, Anchor: String;
  Ctrl, Shift: Boolean;
begin
  if NOT Assigned(FModel) OR (AIndex < 0) OR (AIndex >= ACount) then Exit;
  Key:=FKeyAt(AIndex);
  if Key = '' then Exit;
  Ctrl:=gemCtrl IN AEvent.Modifiers;
  Shift:=gemShift IN AEvent.Modifiers;
  if Ctrl AND NOT Shift AND (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode <> 32) then Exit;
  Anchor:=FModel.Anchor;
  if Shift AND (Anchor <> '') then
  begin
    if (FAnchorIndex < 0) OR (FAnchorIndex >= ACount) OR (FKeyAt(FAnchorIndex) <> Anchor) then
    begin
      FAnchorIndex:=-1;
      for I:=0 to ACount - 1 do
        if FKeyAt(I) = Anchor then
        begin
          FAnchorIndex:=I;
          Break;
        end;
    end;
    if FAnchorIndex >= 0 then
    begin
      if NOT Ctrl then FModel.Clear;
      for I:=Min(AIndex, FAnchorIndex) to Max(AIndex, FAnchorIndex) do FModel.Add(FKeyAt(I));
      FModel.FAnchor:=Anchor;
      FRevision:=FModel.Revision;
      Exit;
    end;
  end;
  if Ctrl then FModel.Toggle(Key) else FModel.Select(Key);
  FAnchorIndex:=AIndex;
  FModel.FAnchor:=Key;
  FRevision:=FModel.Revision;
end;

procedure TGuiSelectionLink.Finish;
begin
  FreeAndNil(FSnapshot);
  FDragging:=False;
  FFixed:=False;
end;

procedure TGuiSelectionLink.Cancel;
begin
  if NOT Assigned(FSnapshot) then Exit;
  if FRevision = FModel.Revision then FModel.AssignFrom(FSnapshot);
  FSuppress:=True;
  Finish;
end;

procedure TGuiSelectionLink.Start(const AEvent: TGuiEvent; const AView: TGuiRect; AScroll: TGuiFloat);
begin
  if NOT Assigned(FModel) OR NOT GuiRectContains(AView, AEvent.Position) then Exit;
  Finish;
  FSnapshot:=TGuiSelection.Create;
  FSnapshot.AssignFrom(FModel);
  FRevision:=FModel.Revision;
  FModifiers:=AEvent.Modifiers;
  FPress:=AEvent.Position;
  FPointer:=FPress;
  FStartY:=FPress.Y - AView.Top + AScroll;
  FLastScroll:=TThread.GetTickCount64;
end;

function TGuiSelectionLink.BoxRect(const AView: TGuiRect; AScroll: TGuiFloat): TGuiRect;
var X, Y, Start: TGuiFloat;
begin
  if FFixed then Start:=FPress.Y else Start:=AView.Top + FStartY - AScroll;
  X:=EnsureRange(FPointer.X, AView.Left, AView.Left + AView.Width);
  Y:=EnsureRange(FPointer.Y, AView.Top, AView.Top + AView.Height);
  Result:=GuiRect(Min(X, FPress.X), Min(Y, Start), Max(1, Abs(X - FPress.X)), Max(1, Abs(Y - Start)));
end;

procedure TGuiSelectionLink.UpdateBox(const AArea: TGuiSelectionArea; AScroll: TGuiFloat);
var
  R: TGuiRect;
  X, Y, Left, Right, Top, Bottom, I, FixedCount, FirstFixed, LastFixed: Integer;
  Key: String;
  procedure Apply(AIndex: Integer);
  begin
    Key:=FKeyAt(AIndex);
    if gemCtrl IN FModifiers then FModel.Toggle(Key) else FModel.Add(Key);
  end;
begin
  if (AArea.FCount <= 0) OR (AArea.FStepX <= 0) OR (AArea.FStepY <= 0) then Exit;
  FFixed:=FPress.Y < AArea.FView.Top + AArea.FFrozen;
  R:=BoxRect(AArea.FView, AScroll);
  Left:=Max(0, Floor((R.Left - AArea.FFirst.Left - AArea.FFirst.Width) / AArea.FStepX) + 1);
  Right:=Min(AArea.FColumns - 1, Ceil((R.Left + R.Width - AArea.FFirst.Left) / AArea.FStepX) - 1);
  Top:=Max(0, Floor((R.Top - AArea.FFirst.Top - AArea.FFirst.Height) / AArea.FStepY) + 1);
  Bottom:=Min((AArea.FCount - 1) DIV AArea.FColumns, Ceil((R.Top + R.Height - AArea.FFirst.Top) / AArea.FStepY) - 1);
  if (FModifiers * [gemCtrl, gemShift]) <> [] then FModel.AssignFrom(FSnapshot)
  else FModel.Clear;
  if AArea.FFrozen > 0 then
  begin
    FixedCount:=Round(AArea.FFrozen / AArea.FStepY);
    FirstFixed:=Max(0, Floor((R.Top - AArea.FView.Top) / AArea.FStepY));
    LastFixed:=Min(FixedCount - 1, Ceil((R.Top + R.Height - AArea.FView.Top) / AArea.FStepY) - 1);
    if FFixed OR (FPointer.Y < AArea.FView.Top + AArea.FFrozen) then
      for I:=FirstFixed to LastFixed do Apply(I);
    Top:=Max(FixedCount, Top);
    if FFixed then Top:=FixedCount + Floor(AScroll / AArea.FStepY);
  end;
  for Y:=Top to Bottom do
    for X:=Left to Right do
    begin
      I:=Y * AArea.FColumns + X;
      if I >= AArea.FCount then Break;
      Apply(I);
    end;
  FRevision:=FModel.Revision;
end;

function TGuiSelectionLink.Handle(var AEvent: TGuiEvent; const AArea: TGuiSelectionArea; AScroll: TGuiFloat): Boolean;
begin
  Result:=False;
  if AEvent.Kind = gekMouseDown then FSuppress:=False;
  if NOT Assigned(FSnapshot) then Exit;
  if FModel.Revision <> FRevision then
  begin
    Finish;
    Exit;
  end;
  case AEvent.Kind of
    gekCancel, gekBlur: Cancel;
    gekKeyDown:
      if AEvent.KeyCode = 27 then
      begin
        Cancel;
        Result:=True;
      end;
    gekMouseMove, gekMouseUp:
    begin
      if (AEvent.Kind = gekMouseUp) AND (AEvent.Button <> gmbLeft) then Exit;
      FPointer:=AEvent.Position;
      if (AEvent.Kind = gekMouseMove) AND (Abs(FPointer.X - FPress.X) + Abs(FPointer.Y - FPress.Y) >= 5) then
      begin
        FDragging:=True;
        FSuppress:=True;
      end;
      Result:=FDragging;
      if FDragging then UpdateBox(AArea, AScroll);
      if AEvent.Kind = gekMouseUp then Finish;
    end;
  end;
  if Result then AEvent.Handled:=True;
end;

procedure TGuiSelectionLink.Tick(const AArea: TGuiSelectionArea; var AScroll: TGuiFloat; AMax: TGuiFloat);
var
  Area: TGuiSelectionArea;
  Edge, Speed, Next: TGuiFloat;
  NowTime: UInt64;
begin
  if NOT FDragging then Exit;
  if FRevision <> FModel.Revision then
  begin
    Finish;
    Exit;
  end;
  if FFixed AND (FPointer.Y < AArea.FView.Top + AArea.FFrozen) then Exit;
  Edge:=Min(22, AArea.FView.Height / 3);
  if Edge <= 0 then Exit;
  NowTime:=TThread.GetTickCount64;
  Speed:=EnsureRange((FPointer.Y - AArea.FView.Top - AArea.FView.Height + Edge) / Edge, 0, 1) -
    EnsureRange((AArea.FView.Top + Edge - FPointer.Y) / Edge, 0, 1);
  Next:=EnsureRange(AScroll + Speed * Min(Int64(60), Int64(NowTime - FLastScroll)) * 0.6, 0, AMax);
  FLastScroll:=NowTime;
  if Next = AScroll then Exit;
  Area:=AArea;
  Area.FFirst.Top:=Area.FFirst.Top + AScroll - Next;
  AScroll:=Next;
  UpdateBox(Area, AScroll);
end;

procedure TGuiSelectionLink.Paint(ACanvas: TGuiCanvas; const AView: TGuiRect; AScroll: TGuiFloat; AColor: TGuiColor);
var R: TGuiRect;
begin
  if NOT FDragging then Exit;
  R:=BoxRect(AView, AScroll);
  ACanvas.PushClipRect(AView);
  try
    ACanvas.FillRect(R, GuiColor(AColor.R, AColor.G, AColor.B, 46));
    ACanvas.DrawBorder(R, 1, AColor);
  finally
    ACanvas.PopClipRect;
  end;
end;

end.
