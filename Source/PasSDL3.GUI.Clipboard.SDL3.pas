unit PasSDL3.GUI.Clipboard.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SDL3,
  PasSDL3.GUI.Clipboard;

implementation

function GuiSDL3ClipboardGetText: String;
var
  Text: PAnsiChar;
begin
  Result:='';
  Text:=SDL_GetClipboardText;
  if NOT Assigned(Text) then
    Exit;

  try
    Result:=String(UTF8String(Text));
  finally
    SDL_free(Text);
  end;
end;

function GuiSDL3ClipboardTrySetText(const AText: String): Boolean;
var
  Text: UTF8String;
begin
  Text:=UTF8String(AText);
  Result:=SDL_SetClipboardText(PAnsiChar(Text));
end;

initialization
  GuiRegisterCheckedClipboardProvider(GuiSDL3ClipboardGetText, GuiSDL3ClipboardTrySetText);

finalization
  GuiRegisterClipboardProvider(nil, nil);

end.
