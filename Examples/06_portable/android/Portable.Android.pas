unit Portable.Android;

interface

function StartAndroidRuntime: Boolean;
procedure StopAndroidRuntime;

implementation

uses
  SDL3;

function StartDelphi(AMachine, AContext: PPointer): Boolean; cdecl; external 'libpsg_android.a' name 'psg_android_start';
procedure StopDelphi; cdecl; external 'libpsg_android.a' name 'psg_android_stop';

function StartAndroidRuntime: Boolean;
begin
  { No managed locals or exception handling before the RTL starts. }
  Result:=StartDelphi(@System.JavaMachine, @System.JavaContext);
  if Result then
  begin
    { SDL arguments, paths and asset names are UTF-8 on Android. }
    SetMultiByteConversionCodePage(65001);
  end
  else SDL_Log('Cannot start the Delphi runtime');
end;

procedure StopAndroidRuntime;
begin
  StopDelphi;
  System.JavaContext:=nil;
  System.JavaMachine:=nil;
end;

end.
