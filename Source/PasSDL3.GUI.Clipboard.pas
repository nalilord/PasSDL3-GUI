unit PasSDL3.GUI.Clipboard;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

type
  TGuiClipboardGetTextFunc = function: String;
  TGuiClipboardSetTextProc = procedure(const AText: String);
  TGuiClipboardTrySetTextFunc = function(const AText: String): Boolean;

procedure GuiRegisterClipboardProvider(AGetText: TGuiClipboardGetTextFunc; ASetText: TGuiClipboardSetTextProc);
procedure GuiRegisterCheckedClipboardProvider(AGetText: TGuiClipboardGetTextFunc; ATrySetText: TGuiClipboardTrySetTextFunc);
function GuiClipboardGetText: String;
function GuiClipboardTrySetText(const AText: String): Boolean;
procedure GuiClipboardSetText(const AText: String);

implementation

var
  GuiClipboardGetTextFunc: TGuiClipboardGetTextFunc = nil;
  GuiClipboardSetTextProc: TGuiClipboardSetTextProc = nil;
  GuiClipboardTrySetTextFunc: TGuiClipboardTrySetTextFunc = nil;

procedure GuiRegisterClipboardProvider(AGetText: TGuiClipboardGetTextFunc; ASetText: TGuiClipboardSetTextProc);
begin
  GuiClipboardGetTextFunc:=AGetText;
  GuiClipboardSetTextProc:=ASetText;
  GuiClipboardTrySetTextFunc:=nil;
end;

procedure GuiRegisterCheckedClipboardProvider(AGetText: TGuiClipboardGetTextFunc; ATrySetText: TGuiClipboardTrySetTextFunc);
begin
  GuiRegisterClipboardProvider(AGetText, nil);
  GuiClipboardTrySetTextFunc:=ATrySetText;
end;

function GuiClipboardGetText: String;
begin
  Result:='';

  if Assigned(GuiClipboardGetTextFunc) then
    Result:=GuiClipboardGetTextFunc;
end;

function GuiClipboardTrySetText(const AText: String): Boolean;
begin
  if Assigned(GuiClipboardTrySetTextFunc) then
    Exit(GuiClipboardTrySetTextFunc(AText));

  // Legacy providers signal success by returning normally.
  Result:=Assigned(GuiClipboardSetTextProc);
  if Result then
    GuiClipboardSetTextProc(AText);
end;

procedure GuiClipboardSetText(const AText: String);
begin
  GuiClipboardTrySetText(AText);
end;

end.
