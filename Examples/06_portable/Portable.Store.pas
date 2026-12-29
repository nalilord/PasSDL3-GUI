unit Portable.Store;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

const
  ENTRY_COUNT = 12;
  JOURNAL_FILE = 'Lake.notes';

type
  TEntries = array[0..ENTRY_COUNT - 1] of String;
  TJournalSource = (jsOriginals, jsCurrent, jsBackup);

function JournalFolder(const AOverride: String): String;
function JournalTestFolder(const AFolder: String; AVerify: Boolean): String;
function LoadJournal(const AFolder: String; var AEntries: TEntries; var AIndex: Integer): TJournalSource;
procedure SaveJournal(const AFolder: String; const AEntries: TEntries; AIndex: Integer);

implementation

uses
  SysUtils, Classes, SDL3, PasSDL3.GUI.Assets.SDL3;

const
  SIGNATURE = $314E534C;
  MAX_ENTRY = 1024 * 1024;

function JournalFolder(const AOverride: String): String;
var
  Path: PAnsiChar;
begin
  if AOverride <> '' then Exit(IncludeTrailingPathDelimiter(ExpandFileName(AOverride)));
  Path:=SDL_GetPrefPath('PasSDL3-GUI', 'FieldNotes');
  if NOT Assigned(Path) then raise EInOutError.Create(String(SDL_GetError));
  try
    Result:=String(UTF8String(Path));
  finally
    SDL_free(Path);
  end;
end;

function JournalTestFolder(const AFolder: String; AVerify: Boolean): String;
var
  Name: String;
begin
  if AFolder = '' then raise Exception.Create('Set PSG_PORTABLE_TEST_DIR to a separate test folder');
  Result:=JournalFolder(AFolder);
  Name:=Result + JOURNAL_FILE;
  if NOT AVerify AND (FileExists(Name) OR FileExists(Name + '.bak') OR FileExists(Name + '.tmp') OR
    FileExists(Name + '.damaged')) then raise Exception.Create('Use an empty test directory');
end;

{ Version marker, selected entry and twelve length-prefixed UTF-8 strings.
  Use explicit little-endian fields, independent of the platform integer size. }
procedure WriteNumber(AStream: TStream; AValue: Integer);
var
  I: Integer;
  B: Byte;
begin
  for I:=0 to 3 do
  begin
    B:=AValue AND $FF;
    AStream.WriteBuffer(B, 1);
    AValue:=AValue SHR 8;
  end;
end;

function ReadNumber(AStream: TStream): Integer;
var
  I: Integer;
  B: Byte;
begin
  Result:=0;
  for I:=0 to 3 do
  begin
    AStream.ReadBuffer(B, 1);
    Result:=Result OR (Integer(B) SHL (I * 8));
  end;
end;

procedure ReadJournal(const AName: String; var AEntries: TEntries; var AIndex: Integer);
var
  Stream: TFileStream;
  Entries: TEntries;
  Bytes: TBytes;
  I, Size, Index: Integer;
begin
  Stream:=TFileStream.Create(AName, fmOpenRead OR fmShareDenyWrite);
  try
    if ReadNumber(Stream) <> SIGNATURE then raise EReadError.Create('Unknown journal format');
    Index:=ReadNumber(Stream);
    if (Index < 0) OR (Index >= ENTRY_COUNT) then raise EReadError.Create('Invalid entry number');
    for I:=Low(Entries) to High(Entries) do
    begin
      Size:=ReadNumber(Stream);
      if (Size < 0) OR (Size > MAX_ENTRY) OR (Size > Stream.Size - Stream.Position) then
        raise EReadError.Create('Invalid note length');
      SetLength(Bytes, Size);
      if Size > 0 then Stream.ReadBuffer(Bytes[0], Size);
      Entries[I]:=GuiUtf8Text(Bytes, False);
    end;
    if Stream.Position <> Stream.Size then raise EReadError.Create('Unexpected journal data');
    { Commit all entries together. A failed read leaves the current draft intact. }
    AEntries:=Entries;
    AIndex:=Index;
  finally
    Stream.Free;
  end;
end;

function LoadJournal(const AFolder: String; var AEntries: TEntries; var AIndex: Integer): TJournalSource;
var
  Name: String;
begin
  Name:=AFolder + JOURNAL_FILE;
  if FileExists(Name) then
    try
      ReadJournal(Name, AEntries, AIndex);
      Exit(jsCurrent);
    except
      on E: EReadError do
        if NOT FileExists(Name + '.bak') then raise;
    end;
  if NOT FileExists(Name + '.bak') then Exit(jsOriginals);
  ReadJournal(Name + '.bak', AEntries, AIndex);
  Result:=jsBackup;
end;

procedure PreservePrevious(const AName: String);
var
  Backup: String;
  Previous: TEntries;
  Index: Integer;
begin
  if NOT FileExists(AName) then Exit;
  Backup:=AName + '.bak';
  try
    ReadJournal(AName, Previous, Index);
  except
    on E: EReadError do
    begin
      { Never replace a known good backup with a truncated journal. }
      if FileExists(AName + '.damaged') OR NOT RenameFile(AName, AName + '.damaged') then
        raise EWriteError.Create('Move the damaged journal before saving');
      Exit;
    end;
  end;
  if FileExists(Backup) AND NOT DeleteFile(Backup) then raise EWriteError.Create('Cannot update the backup');
  if NOT RenameFile(AName, Backup) then raise EWriteError.Create('Cannot back up the journal');
end;

procedure SaveJournal(const AFolder: String; const AEntries: TEntries; AIndex: Integer);
var
  Stream: TFileStream;
  I: Integer;
  Name, Temp, Backup: String;
  Text: UTF8String;
begin
  if (AIndex < 0) OR (AIndex >= ENTRY_COUNT) then raise EArgumentException.Create('Invalid entry number');
  if (AFolder = '') OR NOT ForceDirectories(AFolder) then raise EWriteError.Create('Cannot create the journal folder');
  Name:=AFolder + JOURNAL_FILE;
  Temp:=Name + '.tmp';
  Backup:=Name + '.bak';
  Stream:=TFileStream.Create(Temp, fmCreate);
  try
    try
      WriteNumber(Stream, SIGNATURE);
      WriteNumber(Stream, AIndex);
      for I:=Low(AEntries) to High(AEntries) do
      begin
        Text:=UTF8String(AEntries[I]);
        if Length(Text) > MAX_ENTRY then raise EWriteError.Create('A note exceeds 1 MiB');
        WriteNumber(Stream, Length(Text));
        if Length(Text) > 0 then Stream.WriteBuffer(Text[1], Length(Text));
      end;
    finally
      Stream.Free;
    end;
    PreservePrevious(Name);
    if NOT RenameFile(Temp, Name) then
    begin
      if FileExists(Backup) AND NOT FileExists(Name) then RenameFile(Backup, Name);
      raise EWriteError.Create('Cannot replace the journal');
    end;
  finally
    if FileExists(Temp) then DeleteFile(Temp);
  end;
end;

end.
