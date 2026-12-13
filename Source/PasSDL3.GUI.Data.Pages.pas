unit PasSDL3.GUI.Data.Pages;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, SyncObjs, PasSDL3.GUI.Controls.Lists;

type
  TGuiPageState = (gpsLoading, gpsReady, gpsError, gpsCancelled);
  TGuiPageValues = array of String;

  { Workers only retain this interface. A request never references a control. }
  IGuiPageRequest = interface
    ['{531D83AE-A38C-4D09-B8A6-ED330D4139C2}']
    function FirstRow: Integer;
    function RowCount: Integer;
    function FirstColumn: Integer;
    function ColumnCount: Integer;
    function Filter: String;
    function SortKeys: TGuiSortKeys;
    function Cancelled: Boolean;
    function Complete(const AValues: array of String): Boolean;
    function Fail(const AMessage: String): Boolean;
  end;

  TGuiPageRequestEvent = procedure(const ARequest: IGuiPageRequest) of object;

  TGuiPageCache = class
  private type
    TRequest = class(TInterfacedObject, IGuiPageRequest)
    private
      FLock: TCriticalSection;
      FFirst, FCount, FColumn, FWidth: Integer;
      FFilter: String;
      FSort: TGuiSortKeys;
      FState: TGuiPageState;
      FValues: TGuiPageValues;
      FError: String;
      procedure Cancel;
      function Take(var AValues: TGuiPageValues; var AError: String): TGuiPageState;
    public
      constructor Create;
      destructor Destroy; override;
      function FirstRow: Integer;
      function RowCount: Integer;
      function FirstColumn: Integer;
      function ColumnCount: Integer;
      function Filter: String;
      function SortKeys: TGuiSortKeys;
      function Cancelled: Boolean;
      function Complete(const AValues: array of String): Boolean;
      function Fail(const AMessage: String): Boolean;
    end;
    TPage = record
      FRequest: TRequest;
      FOwner: IGuiPageRequest;
      FState: TGuiPageState;
      FValues: TGuiPageValues;
      FError: String;
      FAccess: UInt64;
    end;
  private
    FPages: array of TPage;
    FCount, FColumns, FRowSize, FColumnSize, FLimit: Integer;
    FRequester: TGuiPageRequestEvent;
    FFilter: String;
    FSort: TGuiSortKeys;
    FClock: UInt64;
    FThread: TThreadID;
    procedure CheckThread;
    function Find(ARow, AColumn: Integer): Integer;
    function Request(ARow, AColumn: Integer): Integer;
    procedure ReleasePage(AIndex: Integer);
    function GetPageCount: Integer;
  public
    constructor Create(ACount, AColumns: Integer; ARequest: TGuiPageRequestEvent;
      APageRows: Integer = 32; APageColumns: Integer = 8; ALimit: Integer = 32);
    destructor Destroy; override;
    procedure Reset(const AFilter: String; const ASort: TGuiSortKeys);
    procedure Clear;
    procedure RetryErrors;
    function ApplyPending: Integer;
    function Read(ARow, AColumn: Integer; out AValue: String): TGuiPageState;
    property PageCount: Integer read GetPageCount;
  end;

implementation

constructor TGuiPageCache.TRequest.Create;
begin
  inherited Create;
  FLock:=TCriticalSection.Create;
end;

destructor TGuiPageCache.TRequest.Destroy;
begin
  FLock.Free;
  inherited;
end;

function TGuiPageCache.TRequest.FirstRow: Integer;
begin
  Result:=FFirst;
end;

function TGuiPageCache.TRequest.RowCount: Integer;
begin
  Result:=FCount;
end;

function TGuiPageCache.TRequest.FirstColumn: Integer;
begin
  Result:=FColumn;
end;

function TGuiPageCache.TRequest.ColumnCount: Integer;
begin
  Result:=FWidth;
end;

function TGuiPageCache.TRequest.Filter: String;
begin
  Result:=FFilter;
end;

function TGuiPageCache.TRequest.SortKeys: TGuiSortKeys;
begin
  Result:=Copy(FSort, 0, Length(FSort));
end;

function TGuiPageCache.TRequest.Cancelled: Boolean;
begin
  FLock.Acquire;
  try
    Result:=FState = gpsCancelled;
  finally
    FLock.Release;
  end;
end;

procedure TGuiPageCache.TRequest.Cancel;
begin
  FLock.Acquire;
  try
    FState:=gpsCancelled;
    FValues:=nil;
  finally
    FLock.Release;
  end;
end;

function TGuiPageCache.TRequest.Complete(const AValues: array of String): Boolean;
var I: Integer;
begin
  if Length(AValues) <> FCount * FWidth then Exit(False);
  FLock.Acquire;
  try
    Result:=FState = gpsLoading;
    if NOT Result then Exit;
    SetLength(FValues, Length(AValues));
    for I:=0 to High(AValues) do FValues[I]:=AValues[I];
    FState:=gpsReady;
  finally
    FLock.Release;
  end;
end;

function TGuiPageCache.TRequest.Fail(const AMessage: String): Boolean;
begin
  FLock.Acquire;
  try
    Result:=FState = gpsLoading;
    if NOT Result then Exit;
    FError:=AMessage;
    FState:=gpsError;
  finally
    FLock.Release;
  end;
end;

function TGuiPageCache.TRequest.Take(var AValues: TGuiPageValues; var AError: String): TGuiPageState;
begin
  FLock.Acquire;
  try
    Result:=FState;
    AValues:=FValues;
    FValues:=nil;
    AError:=FError;
  finally
    FLock.Release;
  end;
end;

constructor TGuiPageCache.Create(ACount, AColumns: Integer; ARequest: TGuiPageRequestEvent;
  APageRows, APageColumns, ALimit: Integer);
begin
  inherited Create;
  FThread:=TThread.CurrentThread.ThreadID;
  if (ACount < 0) OR (AColumns <= 0) OR NOT Assigned(ARequest) OR (APageRows < 1) OR
    (APageColumns < 1) OR (Int64(APageRows) * APageColumns > 1048576) OR (ALimit < 1) then
    raise EArgumentException.Create('Invalid page size, capacity or provider');
  FCount:=ACount;
  FColumns:=AColumns;
  FRequester:=ARequest;
  FRowSize:=APageRows;
  FColumnSize:=APageColumns;
  FLimit:=ALimit;
end;

destructor TGuiPageCache.Destroy;
begin
  Clear;
  inherited;
end;

procedure TGuiPageCache.CheckThread;
begin
  if FThread <> TThread.CurrentThread.ThreadID then
    raise EInvalidOpException.Create('Page cache access requires the owning UI thread');
end;

function TGuiPageCache.GetPageCount: Integer;
begin
  Result:=Length(FPages);
end;

procedure TGuiPageCache.ReleasePage(AIndex: Integer);
begin
  FPages[AIndex].FRequest.Cancel;
  FPages[AIndex]:=Default(TPage);
end;

procedure TGuiPageCache.Clear;
var I: Integer;
begin
  CheckThread;
  for I:=0 to High(FPages) do ReleasePage(I);
  FPages:=nil;
end;

procedure TGuiPageCache.Reset(const AFilter: String; const ASort: TGuiSortKeys);
begin
  Clear;
  FFilter:=AFilter;
  FSort:=Copy(ASort, 0, Length(ASort));
end;

procedure TGuiPageCache.RetryErrors;
var I: Integer;
begin
  CheckThread;
  for I:=High(FPages) downto 0 do
    if FPages[I].FState = gpsError then
    begin
      ReleasePage(I);
      if I <> High(FPages) then FPages[I]:=FPages[High(FPages)];
      SetLength(FPages, High(FPages));
    end;
end;

function TGuiPageCache.Find(ARow, AColumn: Integer): Integer;
var I: Integer;
    R: TRequest;
begin
  for I:=0 to High(FPages) do
  begin
    R:=FPages[I].FRequest;
    if (ARow >= R.FFirst) AND (ARow < R.FFirst + R.FCount) AND
      (AColumn >= R.FColumn) AND (AColumn < R.FColumn + R.FWidth) then Exit(I);
  end;
  Result:=-1;
end;

function TGuiPageCache.Request(ARow, AColumn: Integer): Integer;
var
  I: Integer;
  R: TRequest;
  Token: IGuiPageRequest;
begin
  R:=TRequest.Create;
  Token:=R;
  R.FFirst:=ARow - ARow MOD FRowSize;
  R.FColumn:=AColumn - AColumn MOD FColumnSize;
  R.FCount:=Min(FRowSize, FCount - R.FFirst);
  R.FWidth:=Min(FColumnSize, FColumns - R.FColumn);
  R.FFilter:=FFilter;
  R.FSort:=FSort;
  Result:=Length(FPages);
  if Result < FLimit then SetLength(FPages, Result + 1)
  else
  begin
    Result:=0;
    for I:=1 to High(FPages) do
      if FPages[I].FAccess < FPages[Result].FAccess then Result:=I;
    ReleasePage(Result);
  end;
  FPages[Result].FOwner:=Token;
  FPages[Result].FRequest:=R;
  FPages[Result].FAccess:=FClock;
  try
    FRequester(Token);
  except
    on E: Exception do Token.Fail(E.Message);
  end;
end;

function TGuiPageCache.ApplyPending: Integer;
var I: Integer;
begin
  CheckThread;
  Result:=0;
  for I:=0 to High(FPages) do
    if FPages[I].FState = gpsLoading then
    begin
      FPages[I].FState:=FPages[I].FRequest.Take(FPages[I].FValues, FPages[I].FError);
      if FPages[I].FState <> gpsLoading then Inc(Result);
    end;
end;

function TGuiPageCache.Read(ARow, AColumn: Integer; out AValue: String): TGuiPageState;
var I, Offset: Integer;
    R: TRequest;
begin
  CheckThread;
  if (ARow < 0) OR (ARow >= FCount) OR (AColumn < 0) OR (AColumn >= FColumns) then
    raise ERangeError.Create('Invalid page cell');
  Inc(FClock);
  AValue:='';
  I:=Find(ARow, AColumn);
  if I < 0 then
  begin
    Request(ARow, AColumn);
    Exit(gpsLoading);
  end;
  FPages[I].FAccess:=FClock;
  Result:=FPages[I].FState;
  if Result = gpsReady then
  begin
    R:=FPages[I].FRequest;
    Offset:=(ARow - R.FFirst) * R.FWidth + AColumn - R.FColumn;
    AValue:=FPages[I].FValues[Offset];
  end
  else if Result = gpsError then AValue:=FPages[I].FError;
end;

end.
