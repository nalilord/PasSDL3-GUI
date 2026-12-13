unit PasSDL3.GUI.Docking.Workspaces;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Docking.Model;

type
  TGuiDockDisplay = record
  private
    FWorkArea: TGuiRect;
    FScale: TGuiFloat;
  public
    property WorkArea: TGuiRect read FWorkArea write FWorkArea;
    property Scale: TGuiFloat read FScale write FScale;
  end;

  TGuiDockDisplays = array of TGuiDockDisplay;

  TGuiDockWorkspaces = class
  private
    FLayouts: TStringList;
    function GetCount: Integer;
    function GetName(AIndex: Integer): String;
    procedure ReadLayouts(AStream: TStream);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Save(const AName: String; ALayout: TGuiDockLayout);
    procedure Delete(const AName: String);
    function Restore(const AName: String; ARegistered: TGuiDockLayout): TGuiDockLayout;
    procedure SaveToStream(AStream: TStream);
    procedure LoadFromStream(AStream: TStream);
    procedure SaveToFile(const AFileName: String);
    procedure LoadFromFile(const AFileName: String);
    property Count: Integer read GetCount;
    property Names[AIndex: Integer]: String read GetName;
  end;

function GuiRecoverDockBounds(const ABounds: TGuiRect; ASavedScale: TGuiFloat; const ADisplays: array of TGuiDockDisplay;
  out ARecovered: TGuiRect; out AScale: TGuiFloat): Boolean;

implementation

const
  WORKSPACE_MAGIC = $31575350;
  MAX_LAYOUTS = 128;
  MAX_FILE_SIZE = 32 * 1024 * 1024;

function GuiRecoverDockBounds(const ABounds: TGuiRect; ASavedScale: TGuiFloat; const ADisplays: array of TGuiDockDisplay;
  out ARecovered: TGuiRect; out AScale: TGuiFloat): Boolean;
var
  I, Best: Integer;
  R: TGuiRect;
  Area, BestArea, Distance, BestDistance, X, Y, Factor: Double;
begin
  ARecovered:=ABounds;
  AScale:=ASavedScale;
  Result:=False;
  if (ASavedScale <= 0) OR IsNan(ASavedScale) OR IsInfinite(ASavedScale) then Exit;
  Best:=-1;
  BestArea:=-1;
  BestDistance:=MaxDouble;
  X:=ABounds.Left + ABounds.Width / 2;
  Y:=ABounds.Top + ABounds.Height / 2;
  for I:=0 to High(ADisplays) do
  begin
    R:=ADisplays[I].WorkArea;
    if (R.Width <= 0) OR (R.Height <= 0) OR (ADisplays[I].Scale <= 0) OR
      IsNan(ADisplays[I].Scale) OR IsInfinite(ADisplays[I].Scale) then Continue;
    Area:=Max(0, Min(R.Left + R.Width, ABounds.Left + ABounds.Width) - Max(R.Left, ABounds.Left)) *
      Max(0, Min(R.Top + R.Height, ABounds.Top + ABounds.Height) - Max(R.Top, ABounds.Top));
    Distance:=Sqr(X - EnsureRange(X, R.Left, R.Left + R.Width)) + Sqr(Y - EnsureRange(Y, R.Top, R.Top + R.Height));
    if (Area > BestArea) OR ((Area = BestArea) AND (Distance < BestDistance)) then
    begin
      Best:=I;
      BestArea:=Area;
      BestDistance:=Distance;
    end;
  end;
  if Best < 0 then Exit;
  R:=ADisplays[Best].WorkArea;
  AScale:=ADisplays[Best].Scale;
  Factor:=AScale / ASavedScale;
  ARecovered.Width:=Min(R.Width, Max(1, Round(ABounds.Width * Factor)));
  ARecovered.Height:=Min(R.Height, Max(1, Round(ABounds.Height * Factor)));
  ARecovered.Left:=EnsureRange(ABounds.Left, R.Left, R.Left + R.Width - ARecovered.Width);
  ARecovered.Top:=EnsureRange(ABounds.Top, R.Top, R.Top + R.Height - ARecovered.Height);
  Result:=True;
end;

constructor TGuiDockWorkspaces.Create;
begin
  inherited;
  FLayouts:=TStringList.Create;
  FLayouts.OwnsObjects:=True;
end;

destructor TGuiDockWorkspaces.Destroy;
begin
  FLayouts.Free;
  inherited;
end;

function TGuiDockWorkspaces.GetCount: Integer;
begin
  Result:=FLayouts.Count;
end;

function TGuiDockWorkspaces.GetName(AIndex: Integer): String;
begin
  Result:=FLayouts[AIndex];
end;

procedure TGuiDockWorkspaces.Save(const AName: String; ALayout: TGuiDockLayout);
var
  I: Integer;
  Snapshot: TGuiDockLayout;
begin
  if (Trim(AName) = '') OR (Length(UTF8Encode(UnicodeString(AName))) > 1024) OR NOT Assigned(ALayout) then
    raise EArgumentException.Create('A workspace needs a name and a layout');
  I:=FLayouts.IndexOf(AName);
  if (I < 0) AND (Count >= MAX_LAYOUTS) then raise EArgumentException.Create('Too many named layouts');
  Snapshot:=ALayout.Clone;
  if I < 0 then FLayouts.AddObject(AName, Snapshot)
  else
  begin
    FLayouts.Delete(I);
    FLayouts.InsertObject(I, AName, Snapshot);
  end;
end;

procedure TGuiDockWorkspaces.Delete(const AName: String);
var
  I: Integer;
begin
  I:=FLayouts.IndexOf(AName);
  if I >= 0 then FLayouts.Delete(I);
end;

function TGuiDockWorkspaces.Restore(const AName: String; ARegistered: TGuiDockLayout): TGuiDockLayout;
var
  I: Integer;
  Panel, Live, OriginalMax: TGuiDockPanel;
  Group: TGuiDockNode;
begin
  I:=FLayouts.IndexOf(AName);
  if I < 0 then raise EArgumentException.Create('Unknown workspace ' + AName);
  Result:=TGuiDockLayout(FLayouts.Objects[I]).Clone;
  if NOT Assigned(ARegistered) then Exit;
  try
    { Drop unavailable plugins and append newly registered panels without
      changing the saved selection or overriding current size constraints. }
    for I:=Result.Count - 1 downto 0 do
    begin
      Panel:=Result.Panels[I];
      Live:=ARegistered.Find(Panel.ID);
      if Assigned(Live) then Panel.Minimum:=Live.Minimum else Result.Remove(Panel);
    end;
    OriginalMax:=Result.Maximized;
    for I:=0 to ARegistered.Count - 1 do
    begin
      Live:=ARegistered.Panels[I];
      if Assigned(Result.Find(Live.ID)) then Continue;
      Group:=Result.Root;
      while NOT Group.Leaf do Group:=Group.First;
      Panel:=Group.Active;
      Result.Add(Live.ID).Minimum:=Live.Minimum;
      if Assigned(Panel) then Result.Select(Panel);
    end;
    Result.Maximize(OriginalMax);
  except
    Result.Free;
    raise;
  end;
end;

procedure TGuiDockWorkspaces.SaveToStream(AStream: TStream);
var
  I, N: Integer;
  Name: UTF8String;
  Buffer: TMemoryStream;
begin
  Buffer:=TMemoryStream.Create;
  try
    N:=WORKSPACE_MAGIC;
    Buffer.WriteBuffer(N, SizeOf(N));
    N:=Count;
    Buffer.WriteBuffer(N, SizeOf(N));
    for I:=0 to Count - 1 do
    begin
      Name:=UTF8Encode(UnicodeString(Names[I]));
      N:=Length(Name);
      Buffer.WriteBuffer(N, SizeOf(N));
      Buffer.WriteBuffer(Name[1], N);
      TGuiDockLayout(FLayouts.Objects[I]).WriteTo(Buffer);
      if Buffer.Size > MAX_FILE_SIZE then raise EWriteError.Create('Workspace file too large');
    end;
    Buffer.SaveToStream(AStream);
  finally
    Buffer.Free;
  end;
end;

procedure TGuiDockWorkspaces.ReadLayouts(AStream: TStream);
var
  I, N, Size: Integer;
  Text: UTF8String;
  Name: String;
begin
  if AStream.Size - AStream.Position > MAX_FILE_SIZE then raise EReadError.Create('Workspace file too large');
  AStream.ReadBuffer(N, SizeOf(N));
  if N <> WORKSPACE_MAGIC then raise EReadError.Create('Unknown workspace format');
  AStream.ReadBuffer(N, SizeOf(N));
  if (N < 0) OR (N > MAX_LAYOUTS) then raise EReadError.Create('Invalid workspace count');
  for I:=1 to N do
  begin
    AStream.ReadBuffer(Size, SizeOf(Size));
    if (Size <= 0) OR (Size > 1024) then raise EReadError.Create('Invalid workspace name length');
    SetLength(Text, Size);
    AStream.ReadBuffer(Text[1], Size);
    Name:=String(UTF8ToString(Text));
    if (Trim(Name) = '') OR (UTF8Encode(UnicodeString(Name)) <> Text) OR (FLayouts.IndexOf(Name) >= 0) then
      raise EReadError.Create('Missing or duplicate workspace name');
    FLayouts.AddObject(Name, TGuiDockLayout.ReadFrom(AStream));
  end;
  if AStream.Position <> AStream.Size then raise EReadError.Create('Unexpected data after workspace archive');
end;

procedure TGuiDockWorkspaces.LoadFromStream(AStream: TStream);
var
  Pending: TGuiDockWorkspaces;
  Previous: TStringList;
begin
  Pending:=TGuiDockWorkspaces.Create;
  try
    Pending.ReadLayouts(AStream);
    Previous:=FLayouts;
    FLayouts:=Pending.FLayouts;
    Pending.FLayouts:=Previous;
  finally
    Pending.Free;
  end;
end;

procedure TGuiDockWorkspaces.SaveToFile(const AFileName: String);
var
  Stream: TMemoryStream;
begin
  Stream:=TMemoryStream.Create;
  try
    SaveToStream(Stream);
    Stream.SaveToFile(AFileName);
  finally
    Stream.Free;
  end;
end;

procedure TGuiDockWorkspaces.LoadFromFile(const AFileName: String);
var
  Stream: TFileStream;
begin
  Stream:=TFileStream.Create(AFileName, fmOpenRead OR fmShareDenyWrite);
  try
    LoadFromStream(Stream);
  finally
    Stream.Free;
  end;
end;

end.
