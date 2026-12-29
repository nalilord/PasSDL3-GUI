program AppleArchive;

{ Delphi's Apple compilers emit the correct RTL and project object list
  with --linker. Use LLVM's Darwin archiver at that step so the Mac can
  supply its own SDK, C entry point and final linker. }

{$APPTYPE CONSOLE}

uses
  Winapi.Windows, System.SysUtils, System.Classes;

function Option(const AName: String): String;
var
  I: Integer;
begin
  for I:=1 to ParamCount - 1 do
    if ParamStr(I) = AName then Exit(ParamStr(I + 1));
  raise Exception.Create('Missing linker option ' + AName);
end;

procedure Archive;
var
  Files, Objects: TStringList;
  Item, Command, Target, ResponseFile, Archiver, Helper: String;
  Startup: TStartupInfo;
  Process: TProcessInformation;
  Status: DWORD;

  procedure AddObject(const APath: String);
  begin
    if NOT FileExists(APath) then raise Exception.Create('Missing object ' + APath);
    Objects.Add('"' + StringReplace(APath, '\', '/', [rfReplaceAll]) + '"');
  end;

begin
  Target:=Option('-o');
  Archiver:=GetEnvironmentVariable('PSG_APPLE_AR');
  Helper:=GetEnvironmentVariable('PSG_APPLE_RTL');
  if NOT FileExists(Archiver) then raise Exception.Create('Set PSG_APPLE_AR to llvm-ar.exe');
  if NOT SameText(ExtractFileExt(Target), '.a') OR FileExists(Target) then
    raise Exception.Create('The archive must be a new .a file');
  ResponseFile:=Target + '.rsp';
  Files:=TStringList.Create;
  Objects:=TStringList.Create;
  try
    Files.LoadFromFile(Option('-filelist'));
    for Item IN Files do
      if SameText(ExtractFileExt(Item), '.o') then AddObject(Item)
      else if SameText(ExtractFileExt(Item), '.a') AND NOT SameText(Item, 'librtlhelper.a') then
        raise Exception.Create('Unexpected static dependency ' + Item);
    if Objects.Count = 0 then raise Exception.Create('Empty Delphi object list');
    AddObject(IncludeTrailingPathDelimiter(Helper) + 'librtlhelper.a');
    Objects.SaveToFile(ResponseFile, TEncoding.UTF8);
  finally
    Objects.Free;
    Files.Free;
  end;

  Command:='"' + Archiver + '" --format=darwin qcsL "' + Target + '" @"' + ResponseFile + '"';
  Startup:=Default(TStartupInfo);
  Startup.cb:=SizeOf(Startup);
  if NOT CreateProcess(PChar(Archiver), PChar(Command), nil, nil, True, 0, nil, nil, Startup, Process) then RaiseLastOSError;
  try
    if WaitForSingleObject(Process.hProcess, INFINITE) <> WAIT_OBJECT_0 then RaiseLastOSError;
    if NOT GetExitCodeProcess(Process.hProcess, Status) then RaiseLastOSError;
    if Status <> 0 then raise Exception.CreateFmt('llvm-ar exited with %d', [Status]);
  finally
    CloseHandle(Process.hThread);
    CloseHandle(Process.hProcess);
  end;
end;

begin
  try
    Archive;
  except
    on E: Exception do
    begin
      WriteLn(E.Message);
      ExitCode:=1;
    end;
  end;
end.
