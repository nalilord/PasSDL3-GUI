unit PasSDL3.GUI.History;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses Classes, SysUtils;

type
  TGuiUndoCommand = class
  private
    FCaption: String;
  public
    constructor Create(const ACaption: String);
    function Available: Boolean; virtual;
    procedure Undo; virtual; abstract;
    procedure Redo; virtual; abstract;
    property Caption: String read FCaption;
  end;

  TGuiUndoHistory = class
  private
    FItems: TList;
    FPosition, FLimit: Integer;
    FReplaying: Boolean;
    function Find(AForward: Boolean): Integer;
    function GetCanUndo: Boolean;
    function GetCanRedo: Boolean;
    function GetUndoCaption: String;
    function GetRedoCaption: String;
    procedure Delete(AIndex: Integer);
    procedure Replay(AForward: Boolean);
    procedure SetLimit(AValue: Integer);
  protected
    procedure BeforeReplay; virtual;
  public
    constructor Create;
    destructor Destroy; override;
    { Takes ownership of an operation already applied to the document. }
    procedure RecordApplied(ACommand: TGuiUndoCommand);
    procedure Undo;
    procedure Redo;
    procedure Clear;
    property Limit: Integer read FLimit write SetLimit;
    property CanUndo: Boolean read GetCanUndo;
    property CanRedo: Boolean read GetCanRedo;
    property UndoCaption: String read GetUndoCaption;
    property RedoCaption: String read GetRedoCaption;
    property Replaying: Boolean read FReplaying;
  end;

implementation

constructor TGuiUndoCommand.Create(const ACaption: String);
begin
  inherited Create;
  FCaption:=ACaption;
end;

function TGuiUndoCommand.Available: Boolean;
begin
  Result:=True;
end;

constructor TGuiUndoHistory.Create;
begin
  inherited;
  FItems:=TList.Create;
  FLimit:=128;
end;

destructor TGuiUndoHistory.Destroy;
begin
  if Assigned(FItems) then Clear;
  FItems.Free;
  inherited;
end;

procedure TGuiUndoHistory.Delete(AIndex: Integer);
var
  Item: TGuiUndoCommand;
begin
  Item:=TGuiUndoCommand(FItems[AIndex]);
  FItems.Delete(AIndex);
  if AIndex < FPosition then Dec(FPosition);
  Item.Free;
end;

procedure TGuiUndoHistory.Clear;
begin
  if FReplaying then raise EInvalidOpException.Create('History is replaying');
  while FItems.Count > 0 do Delete(FItems.Count - 1);
end;

procedure TGuiUndoHistory.SetLimit(AValue: Integer);
begin
  if FReplaying then raise EInvalidOpException.Create('History is replaying');
  if AValue < 0 then raise EArgumentOutOfRangeException.Create('Negative history limit');
  FLimit:=AValue;
  while FItems.Count > FLimit do
    if FPosition > 0 then Delete(0) else Delete(FItems.Count - 1);
end;

function TGuiUndoHistory.Find(AForward: Boolean): Integer;
begin
  if AForward then
  begin
    for Result:=FPosition to FItems.Count - 1 do
      if TGuiUndoCommand(FItems[Result]).Available then Exit;
  end else
  begin
    for Result:=FPosition - 1 downto 0 do
      if TGuiUndoCommand(FItems[Result]).Available then Exit;
  end;
  Result:=-1;
end;

function TGuiUndoHistory.GetCanUndo: Boolean;
begin
  Result:=NOT FReplaying AND (Find(False) >= 0);
end;

function TGuiUndoHistory.GetCanRedo: Boolean;
begin
  Result:=NOT FReplaying AND (Find(True) >= 0);
end;

function TGuiUndoHistory.GetUndoCaption: String;
var
  Index: Integer;
begin
  Index:=Find(False);
  if Index < 0 then Result:='' else Result:=TGuiUndoCommand(FItems[Index]).Caption;
end;

function TGuiUndoHistory.GetRedoCaption: String;
var
  Index: Integer;
begin
  Index:=Find(True);
  if Index < 0 then Result:='' else Result:=TGuiUndoCommand(FItems[Index]).Caption;
end;

procedure TGuiUndoHistory.RecordApplied(ACommand: TGuiUndoCommand);
begin
  if NOT Assigned(ACommand) then raise EArgumentException.Create('Missing command');
  try
    if FReplaying OR (FLimit = 0) OR NOT ACommand.Available then Exit;
    while FItems.Count > FPosition do Delete(FItems.Count - 1);
    FItems.Add(ACommand);
    ACommand:=nil;
    Inc(FPosition);
    if FItems.Count > FLimit then Delete(0);
  finally
    ACommand.Free;
  end;
end;

procedure TGuiUndoHistory.BeforeReplay;
begin
end;

procedure TGuiUndoHistory.Replay(AForward: Boolean);
var
  Index: Integer;
  Item: TGuiUndoCommand;
begin
  if FReplaying then Exit;
  FReplaying:=True;
  try
    BeforeReplay;
    Index:=Find(AForward);
    if Index < 0 then Exit;
    Item:=TGuiUndoCommand(FItems[Index]);
    if AForward then Item.Redo else Item.Undo;
    FPosition:=Index + Ord(AForward);
  finally
    FReplaying:=False;
  end;
end;

procedure TGuiUndoHistory.Undo;
begin
  Replay(False);
end;

procedure TGuiUndoHistory.Redo;
begin
  Replay(True);
end;

end.
