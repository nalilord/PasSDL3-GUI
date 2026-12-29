unit PasSDL3.GUI.Input.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SDL3,
  PasSDL3.GUI.Types;

function GuiEventFromSDL3(const ASdlEvent: TSDL_Event; out AEvent: TGuiEvent): Boolean;

implementation

function ModifiersFromSDL3(AFlags: TSDL_Keymod): TGuiEventModifiers;
begin
  Result:=[];
  if (AFlags AND SDL_KMOD_SHIFT) <> 0 then Include(Result, gemShift);
  if (AFlags AND SDL_KMOD_CTRL) <> 0 then Include(Result, gemCtrl);
  if (AFlags AND SDL_KMOD_ALT) <> 0 then Include(Result, gemAlt);
  if (AFlags AND SDL_KMOD_GUI) <> 0 then Include(Result, gemMeta);
end;

function MouseButtonFromSDL3(AButton: Byte): TGuiMouseButton;
begin
  Result:=gmbNone;

  case AButton of
    SDL_BUTTON_LEFT: Result:=gmbLeft;
    SDL_BUTTON_MIDDLE: Result:=gmbMiddle;
    SDL_BUTTON_RIGHT: Result:=gmbRight;
  end;
end;

function GuiEventFromSDL3(const ASdlEvent: TSDL_Event; out AEvent: TGuiEvent): Boolean;
begin
  Result:=True;

  AEvent:=Default(TGuiEvent);
  AEvent.CompositionStart:=-1;
  AEvent.CompositionLength:=-1;

  case ASdlEvent.type_ of
    SDL_EVENT_DROP_BEGIN: AEvent.Kind:=gekDropBegin;
    SDL_EVENT_DROP_COMPLETE: AEvent.Kind:=gekDropComplete;
    SDL_EVENT_DROP_POSITION, SDL_EVENT_DROP_FILE:
    begin
      AEvent.Position:=GuiPoint(ASdlEvent.drop.x, ASdlEvent.drop.y);
      if ASdlEvent.type_ = SDL_EVENT_DROP_POSITION then AEvent.Kind:=gekDropPosition
      else
      begin
        AEvent.Kind:=gekDropFile;
        if Assigned(ASdlEvent.drop.data) then AEvent.Text:=UTF8String(ASdlEvent.drop.data);
      end;
    end;
    SDL_EVENT_MOUSE_MOTION:
    begin
      AEvent.Kind:=gekMouseMove;
      AEvent.IsTouch:=ASdlEvent.motion.which = High(TSDL_MouseID);
      if (SDL_GetModState AND SDL_KMOD_SHIFT) <> 0 then
        AEvent.Modifiers:=[gemShift];
      AEvent.Position:=GuiPoint(ASdlEvent.motion.x, ASdlEvent.motion.y);
      AEvent.Delta:=GuiPoint(ASdlEvent.motion.xrel, ASdlEvent.motion.yrel);
    end;

    SDL_EVENT_MOUSE_BUTTON_DOWN:
    begin
      AEvent.Kind:=gekMouseDown;
      AEvent.IsTouch:=ASdlEvent.button.which = High(TSDL_MouseID);
      AEvent.Position:=GuiPoint(ASdlEvent.button.x, ASdlEvent.button.y);
      AEvent.Button:=MouseButtonFromSDL3(ASdlEvent.button.button);
      AEvent.Clicks:=ASdlEvent.button.clicks;
      AEvent.Modifiers:=ModifiersFromSDL3(SDL_GetModState);
    end;

    SDL_EVENT_MOUSE_BUTTON_UP:
    begin
      AEvent.Kind:=gekMouseUp;
      AEvent.IsTouch:=ASdlEvent.button.which = High(TSDL_MouseID);
      AEvent.Position:=GuiPoint(ASdlEvent.button.x, ASdlEvent.button.y);
      AEvent.Button:=MouseButtonFromSDL3(ASdlEvent.button.button);
      AEvent.Clicks:=ASdlEvent.button.clicks;
    end;

    SDL_EVENT_MOUSE_WHEEL:
    begin
      AEvent.Kind:=gekMouseWheel;
      if (SDL_GetModState AND SDL_KMOD_SHIFT) <> 0 then
        AEvent.Modifiers:=AEvent.Modifiers + [gemShift];
      AEvent.Position:=GuiPoint(ASdlEvent.wheel.mouse_x, ASdlEvent.wheel.mouse_y);
      AEvent.Delta:=GuiPoint(ASdlEvent.wheel.x, ASdlEvent.wheel.y);
      if ASdlEvent.wheel.direction = SDL_MOUSEWHEEL_FLIPPED then
        AEvent.Delta:=GuiPoint(-AEvent.Delta.X, -AEvent.Delta.Y);
    end;

    SDL_EVENT_KEY_DOWN, SDL_EVENT_KEY_UP:
    begin
      if ASdlEvent.type_ = SDL_EVENT_KEY_DOWN then
      begin
        AEvent.Kind:=gekKeyDown;
        AEvent.KeyRepeat:=ASdlEvent.key.repeat_;
      end
      else AEvent.Kind:=gekKeyUp;
      AEvent.KeyCode:=ASdlEvent.key.key;
      AEvent.Modifiers:=ModifiersFromSDL3(ASdlEvent.key.mod_);
    end;

    SDL_EVENT_TEXT_EDITING:
    begin
      AEvent.Kind:=gekTextEditing;
      AEvent.Text:=UTF8String(ASdlEvent.edit.text);
      AEvent.HasCompositionRange:=True;
      AEvent.CompositionStart:=ASdlEvent.edit.start;
      AEvent.CompositionLength:=ASdlEvent.edit.length;
    end;

    SDL_EVENT_TEXT_INPUT:
    begin
      AEvent.Kind:=gekTextInput;
      AEvent.Text:=UTF8String(ASdlEvent.text.text);
    end;

    SDL_EVENT_GAMEPAD_BUTTON_DOWN:
    begin
      AEvent.Kind:=gekGamepadButtonDown;
      AEvent.KeyCode:=ASdlEvent.gbutton.button;
    end;

    SDL_EVENT_GAMEPAD_BUTTON_UP:
    begin
      AEvent.Kind:=gekGamepadButtonUp;
      AEvent.KeyCode:=ASdlEvent.gbutton.button;
    end;

    SDL_EVENT_GAMEPAD_AXIS_MOTION:
    begin
      AEvent.Kind:=gekGamepadAxis;
      AEvent.KeyCode:=ASdlEvent.gaxis.axis;
      if ASdlEvent.gaxis.axis = 0 then
        AEvent.Delta:=GuiPoint(ASdlEvent.gaxis.value, 0)
      else
        AEvent.Delta:=GuiPoint(0, ASdlEvent.gaxis.value);
    end;

    else Result:=False;
  end;
end;

end.
