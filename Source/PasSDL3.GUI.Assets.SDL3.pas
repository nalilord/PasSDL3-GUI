unit PasSDL3.GUI.Assets.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Classes, SDL3;

const
  GUI_ASSET_LIMIT = 64 * 1024 * 1024;

{ Read from the current position through EOF. The caller owns AStream. An
  expected length of -1 supports non-seekable streams from document pickers. }
function GuiReadStreamBytes(AStream: TStream; AExpectedLength: Int64 = -1;
  AMaxBytes: Integer = GUI_ASSET_LIMIT): TBytes;
{ Asset names use forward slashes relative to SDL's application resources.
  Supply ABasePath to use an application-selected directory instead. }
function GuiReadAsset(const AName: String; const ABasePath: String = '';
  AMaxBytes: Integer = GUI_ASSET_LIMIT): TBytes;
function GuiUtf8Text(const ABytes: TBytes; AStripBOM: Boolean = True): String;
{ The caller owns the returned texture. Bytes can be released on return. }
function GuiTextureFromBytes(ARenderer: PSDL_Renderer; const ABytes: TBytes): PSDL_Texture;

implementation

function ReadBytes(AStream: TStream; AIO: PSDL_IOStream; AExpected: Int64; ALimit: Integer): TBytes;
var
  Buffer: array[0..16383] of Byte;
  Bytes: TMemoryStream;
  Count: Integer;
begin
  Result:=nil;
  if (ALimit < 0) OR (AExpected < -1) then raise EArgumentException.Create('Invalid asset size');
  if AExpected > ALimit then raise EReadError.Create('Asset exceeds size limit');
  Bytes:=TMemoryStream.Create;
  try
    repeat
      if Assigned(AStream) then Count:=AStream.Read(Buffer, SizeOf(Buffer))
      else
      begin
        Count:=Integer(SDL_ReadIO(AIO, @Buffer[0], SizeOf(Buffer)));
        if (Count = 0) AND (SDL_GetIOStatus(AIO) <> SDL_IO_STATUS_EOF) then
          raise EReadError.CreateFmt('SDL read failed: %s', [String(SDL_GetError)]);
      end;
      if (Count < 0) OR (Count > SizeOf(Buffer)) then raise EReadError.Create('Invalid stream read');
      if Count = 0 then Break;
      if Count > ALimit - Bytes.Size then raise EReadError.Create('Asset exceeds size limit');
      if (AExpected >= 0) AND (Count > AExpected - Bytes.Size) then raise EReadError.Create('Asset longer than expected');
      Bytes.WriteBuffer(Buffer, Count);
    until False;
    if (AExpected >= 0) AND (Bytes.Size <> AExpected) then raise EReadError.Create('Truncated asset');
    SetLength(Result, Integer(Bytes.Size));
    if Bytes.Size > 0 then Move(Bytes.Memory^, Result[0], Integer(Bytes.Size));
  finally
    Bytes.Free;
  end;
end;

function GuiReadStreamBytes(AStream: TStream; AExpectedLength: Int64; AMaxBytes: Integer): TBytes;
begin
  if NOT Assigned(AStream) then raise EArgumentException.Create('Missing asset stream');
  Result:=ReadBytes(AStream, nil, AExpectedLength, AMaxBytes);
end;

function GuiReadAsset(const AName, ABasePath: String; AMaxBytes: Integer): TBytes;
var
  Base: String;
  Path: UTF8String;
  IO: PSDL_IOStream;
  Closed: Boolean;
  {$IFNDEF ANDROID}
  ApplicationPath: PAnsiChar;
  {$ENDIF}
begin
  if (AName = '') OR (AName[1] = '/') OR (Pos('\', AName) <> 0) OR (Pos(':', AName) <> 0) OR
    (Pos(#0, AName) <> 0) OR (Pos('/../', '/' + AName + '/') <> 0) then
    raise EArgumentException.Create('Expected a relative asset name');
  Base:='';
  if ABasePath <> '' then Base:=IncludeTrailingPathDelimiter(ABasePath);
  {$IFNDEF ANDROID}
  if ABasePath = '' then
  begin
    ApplicationPath:=SDL_GetBasePath;
    if NOT Assigned(ApplicationPath) then raise EReadError.Create(String(SDL_GetError));
    Base:=String(UTF8String(ApplicationPath));
  end;
  {$ENDIF}
  { A relative path on Android lets SDL open the APK's asset manager. }
  Path:=UTF8String(Base + AName);
  IO:=SDL_IOFromFile(PAnsiChar(Path), 'rb');
  if NOT Assigned(IO) then raise EReadError.CreateFmt('Cannot open %s: %s', [AName, String(SDL_GetError)]);
  try
    Result:=ReadBytes(nil, IO, SDL_GetIOSize(IO), AMaxBytes);
  finally
    Closed:=SDL_CloseIO(IO);
  end;
  if NOT Closed then raise EReadError.CreateFmt('Cannot close %s: %s', [AName, String(SDL_GetError)]);
end;

function GuiUtf8Text(const ABytes: TBytes; AStripBOM: Boolean): String;
var
  Encoded: UTF8String;
  Start: Integer;
  Decoded: UnicodeString;
begin
  Start:=0;
  if AStripBOM AND (Length(ABytes) >= 3) AND (ABytes[0] = $EF) AND (ABytes[1] = $BB) AND (ABytes[2] = $BF) then Start:=3;
  if Start = Length(ABytes) then Exit('');
  SetString(Encoded, PAnsiChar(@ABytes[Start]), Length(ABytes) - Start);
  {$IFDEF FPC}
  Decoded:=UTF8Decode(Encoded);
  {$ELSE}
  Decoded:=UTF8ToString(Encoded);
  {$ENDIF}
  if UTF8Encode(Decoded) <> Encoded then raise EReadError.Create('Invalid UTF-8');
  {$IFDEF FPC}
  Result:=String(Encoded);
  {$ELSE}
  Result:=Decoded;
  {$ENDIF}
end;

function GuiTextureFromBytes(ARenderer: PSDL_Renderer; const ABytes: TBytes): PSDL_Texture;
var
  IO: PSDL_IOStream;
  Surface: PSDL_Surface;
begin
  if NOT Assigned(ARenderer) then raise EArgumentException.Create('Missing renderer');
  if Length(ABytes) = 0 then raise EReadError.Create('Empty picture');
  IO:=SDL_IOFromConstMem(@ABytes[0], Length(ABytes));
  if NOT Assigned(IO) then raise EReadError.Create(String(SDL_GetError));
  Surface:=SDL_LoadSurface_IO(IO, True);
  if NOT Assigned(Surface) then raise EReadError.CreateFmt('Cannot decode picture: %s', [String(SDL_GetError)]);
  try
    Result:=SDL_CreateTextureFromSurface(ARenderer, Surface);
    if NOT Assigned(Result) then raise EReadError.CreateFmt('Cannot create texture: %s', [String(SDL_GetError)]);
  finally
    SDL_DestroySurface(Surface);
  end;
end;

end.
