program EmojiImportTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

uses
  CategoryImportSupport,
  PasSDL3.GUI.Controls.Emoji;

begin
  CheckControlClass(TGuiEmojiPicker);
  Pass('Emoji');
end.
