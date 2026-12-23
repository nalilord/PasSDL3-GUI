unit FormDesigner.Files;

{ Save the form and its companion files together. Stage all writes before
  replacing any destination. Keep the originals until all replacements succeed. }

interface

uses
  SysUtils;

type
  TFormFiles = class
  private type
    TEntry = record
      FName, FTemporary, FBackup: String;
      FBytes: TBytes;
    end;
  private
    FEntries: TArray<TEntry>;
    procedure Restore(ACount: Integer);
  public
    procedure Add(const AName: String; const ABytes: TBytes);
    procedure Commit;
  end;

function SameBytes(const A, B: TBytes): Boolean;

implementation

uses
  IOUtils, Winapi.Windows;

function SameBytes(const A, B: TBytes): Boolean;
begin
  Result:=(Length(A) = Length(B)) AND ((Length(A) = 0) OR CompareMem(@A[0], @B[0], Length(A)));
end;

procedure TFormFiles.Add(const AName: String; const ABytes: TBytes);
var
  I: Integer;
begin
  for I:=0 to High(FEntries) do
    if SameText(FEntries[I].FName, AName) then
      raise EArgumentException.CreateFmt('Two outputs use the same path %s', [AName]);
  if FileExists(AName) AND SameBytes(TFile.ReadAllBytes(AName), ABytes) then
    Exit;
  I:=Length(FEntries);
  SetLength(FEntries, I + 1);
  FEntries[I].FName:=AName;
  FEntries[I].FBytes:=ABytes;
end;

procedure TFormFiles.Restore(ACount: Integer);
var
  I: Integer;
  Failed: String;
begin
  Failed:='';
  for I:=ACount - 1 downto 0 do
    if FEntries[I].FBackup <> '' then
    begin
      if NOT MoveFileEx(PChar(FEntries[I].FBackup), PChar(FEntries[I].FName), MOVEFILE_REPLACE_EXISTING) then
        Failed:=Failed + ' ' + FEntries[I].FBackup;
      { If another process locked the destination, leave the backup for recovery. }
      FEntries[I].FBackup:='';
    end
    else if NOT Winapi.Windows.DeleteFile(PChar(FEntries[I].FName)) then
      Failed:=Failed + ' ' + FEntries[I].FName;
  if Failed <> '' then
    raise EInOutError.Create('Could not roll back all changes. Check these files.' + Failed);
end;

procedure TFormFiles.Commit;
var
  I, Written: Integer;
  Flags: DWORD;

  procedure Stage(var AEntry: TEntry);
  var
    Path: String;
    Handle: THandle;
    Count: DWORD;
  begin
    Path:=AEntry.FName + '.' + TPath.GetRandomFileName;
    Handle:=CreateFile(PChar(Path), GENERIC_WRITE, 0, nil, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, 0);
    if Handle = INVALID_HANDLE_VALUE then
      RaiseLastOSError;
    AEntry.FTemporary:=Path;
    try
      if Length(AEntry.FBytes) > 0 then
      begin
        if NOT WriteFile(Handle, AEntry.FBytes[0], Length(AEntry.FBytes), Count, nil) then
          RaiseLastOSError;
        if Count <> DWORD(Length(AEntry.FBytes)) then
          raise EInOutError.CreateFmt('Could not write all of %s', [AEntry.FName]);
      end;
    finally
      CloseHandle(Handle);
    end;
    if FileExists(AEntry.FName) then
    begin
      if (GetFileAttributes(PChar(AEntry.FName)) AND FILE_ATTRIBUTE_READONLY) <> 0 then
        raise EInOutError.CreateFmt('%s is read-only', [AEntry.FName]);
      AEntry.FBackup:=AEntry.FName + '.' + TPath.GetRandomFileName;
      if NOT CopyFile(PChar(AEntry.FName), PChar(AEntry.FBackup), True) then
      begin
        AEntry.FBackup:='';
        RaiseLastOSError;
      end;
    end;
  end;

begin
  Written:=0;
  try
    for I:=0 to High(FEntries) do
      Stage(FEntries[I]);
    try
      for I:=0 to High(FEntries) do
      begin
        Flags:=0;
        if FEntries[I].FBackup <> '' then
          Flags:=MOVEFILE_REPLACE_EXISTING;
        if NOT MoveFileEx(PChar(FEntries[I].FTemporary), PChar(FEntries[I].FName), Flags) then
          RaiseLastOSError;
        FEntries[I].FTemporary:='';
        Inc(Written);
      end;
    except
      Restore(Written);
      raise;
    end;
  finally
    for I:=0 to High(FEntries) do
    begin
      if FEntries[I].FTemporary <> '' then
        Winapi.Windows.DeleteFile(PChar(FEntries[I].FTemporary));
      if FEntries[I].FBackup <> '' then
        Winapi.Windows.DeleteFile(PChar(FEntries[I].FBackup));
    end;
  end;
end;

end.
