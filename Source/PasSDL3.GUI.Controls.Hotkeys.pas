unit PasSDL3.GUI.Controls.Hotkeys;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas;

type
  TGuiBindingDevice = (gbdKeyboard, gbdMouse, gbdGamepad);

  TGuiHotkeyEdit = class(TGuiControl)
  private
    FKey, FButton: Integer;
    FDevice: TGuiBindingDevice;
    FAllowDeviceButtons, FCapturing: Boolean;
    FModifiers, FPending: TGuiEventModifiers;
    FOnChange: TGuiNotifyEvent;
    procedure SetAllowDeviceButtons(Value: Boolean);
    function GetShortcutText: String;
    function GetClearRect: TGuiRect;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    class function FormatShortcut(AKey: Integer; AModifiers: TGuiEventModifiers): String; static;
    procedure SetShortcut(AKey: Integer; AModifiers: TGuiEventModifiers);
    procedure ClearShortcut;
    procedure SetDeviceButton(Device: TGuiBindingDevice; Button: Integer);
    procedure BeforeFocusedActivation(var AEvent: TGuiEvent); override;
    function MatchesInput(const AEvent: TGuiEvent): Boolean;
    function WantsPointerBinding: Boolean; override;
    property AllowDeviceButtons: Boolean read FAllowDeviceButtons write SetAllowDeviceButtons;
    property Capturing: Boolean read FCapturing;
    property BindingDevice: TGuiBindingDevice read FDevice;
    property DeviceButton: Integer read FButton;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function WantsMenuKeys: Boolean; override;
    procedure DetachedFromContext; override;
    property KeyCode: Integer read FKey;
    property Modifiers: TGuiEventModifiers read FModifiers;
    property ShortcutText: String read GetShortcutText;
    property ClearRect: TGuiRect read GetClearRect;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses SysUtils, Math;

constructor TGuiHotkeyEdit.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 216, 32);
end;

function TGuiHotkeyEdit.WantsMenuKeys: Boolean;
begin
  Result:=Enabled;
end;

class function TGuiHotkeyEdit.FormatShortcut(AKey: Integer; AModifiers: TGuiEventModifiers): String;
var Key: String;
begin
  Result:='';
  if gemCtrl IN AModifiers then Result:=Result + 'Ctrl+';
  if gemAlt IN AModifiers then Result:=Result + 'Alt+';
  if gemShift IN AModifiers then Result:=Result + 'Shift+';
  if gemMeta IN AModifiers then Result:=Result + GUI_META_KEY_NAME + '+';
  case AKey of
    0: Key:='';
    8: Key:='Backspace';
    9: Key:='Tab';
    13: Key:='Enter';
    27: Key:='Esc';
    32: Key:='Space';
    33..126: Key:=UpCase(Char(AKey));
    127: Key:='Delete';
    $4000003A..$40000045: Key:='F' + IntToStr(AKey - $40000039);
    $40000049: Key:='Insert';
    $4000004A: Key:='Home';
    $4000004B: Key:='Page Up';
    $4000004D: Key:='End';
    $4000004E: Key:='Page Down';
    $4000004F: Key:='Right';
    $40000050: Key:='Left';
    $40000051: Key:='Down';
    $40000052: Key:='Up';
    $40000058: Key:='Num Enter';
    $40000059..$40000061: Key:='Num ' + IntToStr(AKey - $40000058);
    $40000062: Key:='Num 0';
    $40000068..$40000073: Key:='F' + IntToStr(AKey - $40000068 + 13);
  else
    Key:='Key ' + IntToStr(AKey);
  end;
  Result:=Result + Key;
end;

function TGuiHotkeyEdit.GetShortcutText: String;
begin
  case FDevice of
    gbdMouse: Result:='Mouse ' + IntToStr(FButton);
    gbdGamepad: Result:='Gamepad ' + IntToStr(FButton);
  else
    Result:=FormatShortcut(FKey, FModifiers);
  end;
end;

procedure TGuiHotkeyEdit.SetShortcut(AKey: Integer; AModifiers: TGuiEventModifiers);
begin
  if (AKey < 0) OR ((AKey >= $400000E0) AND (AKey <= $400000E7)) then raise EArgumentException.Create('A shortcut needs a non-modifier key');
  if AKey = 0 then AModifiers:=[];
  FPending:=[];
  FCapturing:=False;
  if (FDevice = gbdKeyboard) AND (FKey = AKey) AND (FModifiers = AModifiers) then Exit;
  FDevice:=gbdKeyboard;
  FButton:=0;
  FKey:=AKey;
  FModifiers:=AModifiers;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiHotkeyEdit.SetAllowDeviceButtons(Value: Boolean);
begin
  FAllowDeviceButtons:=Value;
  FCapturing:=False;
end;

procedure TGuiHotkeyEdit.SetDeviceButton(Device: TGuiBindingDevice; Button: Integer);
begin
  if (Device = gbdKeyboard) OR (Button < 0) OR
    ((Device = gbdMouse) AND ((Button = 0) OR (Button > Ord(High(TGuiMouseButton))))) then
    raise EArgumentException.Create('Invalid device button');
  FCapturing:=False;
  FPending:=[];
  if (FDevice = Device) AND (FButton = Button) then Exit;
  FDevice:=Device;
  FButton:=Button;
  FKey:=0;
  FModifiers:=[];
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiHotkeyEdit.MatchesInput(const AEvent: TGuiEvent): Boolean;
begin
  Result:=False;
  if FCapturing OR NOT Enabled then Exit;
  case FDevice of
    gbdMouse: Result:=(AEvent.Kind = gekMouseDown) AND (Ord(AEvent.Button) = FButton);
    gbdGamepad: Result:=(AEvent.Kind = gekGamepadButtonDown) AND (AEvent.KeyCode = FButton);
    gbdKeyboard: Result:=(AEvent.Kind = gekKeyDown) AND NOT AEvent.KeyRepeat AND
      (FKey <> 0) AND (FKey = AEvent.KeyCode) AND (FModifiers = AEvent.Modifiers);
  end;
end;

function TGuiHotkeyEdit.WantsPointerBinding: Boolean;
begin
  Result:=FCapturing AND Enabled;
end;

procedure TGuiHotkeyEdit.BeforeFocusedActivation(var AEvent: TGuiEvent);
begin
  if NOT Enabled OR NOT FAllowDeviceButtons then Exit;
  if FCapturing then
  begin
    AEvent.Handled:=True;
    SetDeviceButton(gbdGamepad, AEvent.KeyCode);
  end else
  if AEvent.KeyCode = 0 then
  begin
    FCapturing:=True;
    AEvent.Handled:=True;
  end;
end;

procedure TGuiHotkeyEdit.ClearShortcut;
begin
  SetShortcut(0, []);
end;

procedure TGuiHotkeyEdit.DetachedFromContext;
begin
  inherited;
  FCapturing:=False;
  FPending:=[];
end;

function TGuiHotkeyEdit.GetClearRect: TGuiRect;
var R: TGuiRect;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(R.Left + R.Width - 28, R.Top, 28, R.Height);
end;

procedure TGuiHotkeyEdit.HandleEvent(var AEvent: TGuiEvent);
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    FPending:=[];
    FCapturing:=False;
  end;
  if Enabled AND (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND
    ((FKey <> 0) OR (FDevice <> gbdKeyboard)) AND GuiRectContains(ClearRect, AEvent.Position) then
  begin
    AEvent.Handled:=True;
    ClearShortcut;
    Exit;
  end;
  if Enabled AND FAllowDeviceButtons AND (AEvent.Kind = gekMouseDown) AND (AEvent.Button <> gmbNone) then
  begin
    AEvent.Handled:=True;
    if FCapturing then SetDeviceButton(gbdMouse, Ord(AEvent.Button))
    else FCapturing:=True;
    Exit;
  end;
  if Enabled AND (AEvent.Kind IN [gekKeyDown, gekKeyUp]) then
  begin
    AEvent.Handled:=True;
    if AEvent.KeyRepeat then Exit;
    if (AEvent.KeyCode >= $400000E0) AND (AEvent.KeyCode <= $400000E7) then
    begin
      FPending:=AEvent.Modifiers;
      Exit;
    end;
    if (AEvent.Kind = gekKeyUp) OR (AEvent.KeyCode <= 0) then Exit;
    if (AEvent.KeyCode = 27) AND (AEvent.Modifiers = []) then
    begin
      FPending:=[];
      FCapturing:=False;
    end else
    if (AEvent.Modifiers = []) AND ((AEvent.KeyCode = 8) OR (AEvent.KeyCode = 127)) then ClearShortcut
    else SetShortcut(AEvent.KeyCode, AEvent.Modifiers);
    Exit;
  end;
  inherited;
end;

procedure TGuiHotkeyEdit.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    C: TGuiColor;
    X, Y: TGuiFloat;
    S: String;
    States: TGuiControlVisualStates;
begin
  R:=AbsoluteBounds;
  States:=[gcvsNormal];
  if Hovered then Include(States, gcvsHovered);
  if Focused then Include(States, gcvsFocused);
  if NOT Enabled then Include(States, gcvsDisabled);
  PaintField(ACanvas, R, States);
  C:=GuiResolveTextColor(Style, States);
  S:=ShortcutText;
  if FPending <> [] then S:=FormatShortcut(0, FPending) + '...'
  else if FCapturing then S:='Press input...'
  else if (FKey = 0) AND (FDevice = gbdKeyboard) then
  begin
    if Focused then S:='Press a shortcut' else S:='Unassigned';
    C:=Style.DisabledTextColor;
  end;
  DrawControlText(ACanvas, S, GuiInflateRect(R, GuiBoxLTRB(10, 0, 28, 0)), C);
  if (FKey <> 0) OR (FDevice <> gbdKeyboard) then
  begin
    X:=ClearRect.Left + 14;
    Y:=R.Top + R.Height / 2;
    ACanvas.DrawLine(GuiPoint(X - 4, Y - 4), GuiPoint(X + 4, Y + 4), 1.5, C);
    ACanvas.DrawLine(GuiPoint(X - 4, Y + 4), GuiPoint(X + 4, Y - 4), 1.5, C);
  end;
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

end.
