unit PasSDL3.GUI.Actions;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core;

type
  TGuiAction = class;

  { An action owns no controls. Each consumer owns one link. }
  TGuiActionLink = class
  private
    FAction: TGuiAction;
    FUpdate: TNotifyEvent;
    procedure SetAction(AValue: TGuiAction);
  public
    constructor Create(AUpdate: TNotifyEvent);
    destructor Destroy; override;
    property Action: TGuiAction read FAction write SetAction;
  end;

  TGuiAction = class
  private
    FID, FCaption: String;
    FEnabled, FChecked, FAutoCheck, FAllowRepeat: Boolean;
    FIcon: TGuiDrawable;
    FKey: Integer;
    FModifiers: TGuiEventModifiers;
    FLinks: TList;
    FOnExecute: TNotifyEvent;
    procedure SetCaption(const AValue: String);
    procedure SetEnabled(AValue: Boolean);
    procedure SetChecked(AValue: Boolean);
    procedure SetIcon(const AValue: TGuiDrawable);
    function GetShortcutText: String;
    procedure Changed;
  public
    constructor Create(const AID, ACaption: String; AExecute: TNotifyEvent = nil);
    destructor Destroy; override;
    procedure SetShortcut(AKey: Integer; AModifiers: TGuiEventModifiers);
    function Matches(const AEvent: TGuiEvent): Boolean;
    function Execute: Boolean;
    property ID: String read FID;
    property Caption: String read FCaption write SetCaption;
    property Icon: TGuiDrawable read FIcon write SetIcon;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property Checked: Boolean read FChecked write SetChecked;
    property AutoCheck: Boolean read FAutoCheck write FAutoCheck;
    property AllowRepeat: Boolean read FAllowRepeat write FAllowRepeat;
    property ShortcutKey: Integer read FKey;
    property ShortcutModifiers: TGuiEventModifiers read FModifiers;
    property ShortcutText: String read GetShortcutText;
    property OnExecute: TNotifyEvent read FOnExecute write FOnExecute;
  end;

  TGuiShortcutRouter = class
  private
    FEntries: TList;
    function DispatchAt(AScope: TGuiControl; var AEvent: TGuiEvent): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure RegisterAction(AAction: TGuiAction; AScope: TGuiControl = nil);
    procedure UnregisterAction(AAction: TGuiAction; AScope: TGuiControl = nil);
    function Route(AFocus, AModal: TGuiControl; var AEvent: TGuiEvent): Boolean;
    procedure Clear;
  end;

implementation

uses PasSDL3.GUI.Controls.Hotkeys;

type
  TShortcutEntry = class(TGuiActionLink)
  public
    FScope: TGuiControlRef;
    destructor Destroy; override;
  end;

constructor TGuiActionLink.Create(AUpdate: TNotifyEvent);
begin
  inherited Create;
  FUpdate:=AUpdate;
end;

destructor TGuiActionLink.Destroy;
begin
  FUpdate:=nil;
  SetAction(nil);
  inherited;
end;

procedure TGuiActionLink.SetAction(AValue: TGuiAction);
begin
  if FAction = AValue then Exit;
  if Assigned(FAction) then FAction.FLinks.Remove(Self);
  FAction:=AValue;
  if Assigned(FAction) then FAction.FLinks.Add(Self);
  if Assigned(FUpdate) then FUpdate(Self);
end;

constructor TGuiAction.Create(const AID, ACaption: String; AExecute: TNotifyEvent);
begin
  inherited Create;
  FLinks:=TList.Create;
  if (Trim(AID) = '') OR (Trim(ACaption) = '') then raise EArgumentException.Create('Action requires a stable ID and caption');
  FID:=AID;
  FCaption:=ACaption;
  FEnabled:=True;
  FOnExecute:=AExecute;
end;

destructor TGuiAction.Destroy;
begin
  if Assigned(FLinks) then
    while FLinks.Count > 0 do TGuiActionLink(FLinks.Last).Action:=nil;
  FLinks.Free;
  inherited;
end;

procedure TGuiAction.Changed;
var
  I: Integer;
  Link: TGuiActionLink;
begin
  I:=0;
  while I < FLinks.Count do
  begin
    Link:=TGuiActionLink(FLinks[I]);
    if Assigned(Link.FUpdate) then Link.FUpdate(Link);
    if (I < FLinks.Count) AND (FLinks[I] = Link) then Inc(I);
  end;
end;

procedure TGuiAction.SetCaption(const AValue: String);
begin
  if FCaption = AValue then Exit;
  if Trim(AValue) = '' then raise EArgumentException.Create('Action needs a caption');
  FCaption:=AValue;
  Changed;
end;

procedure TGuiAction.SetIcon(const AValue: TGuiDrawable);
begin
  FIcon:=AValue;
  Changed;
end;

procedure TGuiAction.SetEnabled(AValue: Boolean);
begin
  if FEnabled = AValue then Exit;
  FEnabled:=AValue;
  Changed;
end;

procedure TGuiAction.SetChecked(AValue: Boolean);
begin
  if FChecked = AValue then Exit;
  FChecked:=AValue;
  Changed;
end;

function NormalizedKey(AKey: Integer): Integer;
begin
  if (AKey >= 97) AND (AKey <= 122) then Result:=AKey - 32 else Result:=AKey;
end;

procedure TGuiAction.SetShortcut(AKey: Integer; AModifiers: TGuiEventModifiers);
begin
  FKey:=AKey;
  FModifiers:=AModifiers;
  Changed;
end;

function TGuiAction.GetShortcutText: String;
begin
  if FKey = 0 then Exit('');
  Result:=TGuiHotkeyEdit.FormatShortcut(FKey, FModifiers);
end;

function TGuiAction.Matches(const AEvent: TGuiEvent): Boolean;
begin
  Result:=(FKey <> 0) AND (AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = FModifiers) AND
    (NormalizedKey(FKey) = NormalizedKey(AEvent.KeyCode));
end;

function TGuiAction.Execute: Boolean;
begin
  Result:=Enabled;
  if NOT Result then Exit;
  if AutoCheck then Checked:=NOT Checked;
  if Assigned(FOnExecute) then FOnExecute(Self);
end;

destructor TShortcutEntry.Destroy;
begin
  FScope.Free;
  inherited;
end;

constructor TGuiShortcutRouter.Create;
begin
  inherited;
  FEntries:=TList.Create;
end;

destructor TGuiShortcutRouter.Destroy;
begin
  if Assigned(FEntries) then Clear;
  FEntries.Free;
  inherited;
end;

procedure TGuiShortcutRouter.Clear;
begin
  while FEntries.Count > 0 do
  begin
    TShortcutEntry(FEntries.Last).Free;
    FEntries.Delete(FEntries.Count - 1);
  end;
end;

procedure TGuiShortcutRouter.UnregisterAction(AAction: TGuiAction; AScope: TGuiControl);
var
  I: Integer;
  Entry: TShortcutEntry;
begin
  for I:=FEntries.Count - 1 downto 0 do
  begin
    Entry:=TShortcutEntry(FEntries[I]);
    if NOT Assigned(Entry.Action) OR (Assigned(Entry.FScope) AND NOT Assigned(Entry.FScope.Control)) OR
      ((Entry.Action = AAction) AND ((NOT Assigned(Entry.FScope) AND NOT Assigned(AScope)) OR
      (Assigned(Entry.FScope) AND (Entry.FScope.Control = AScope)))) then
    begin
      FEntries.Delete(I);
      Entry.Free;
    end;
  end;
end;

procedure TGuiShortcutRouter.RegisterAction(AAction: TGuiAction; AScope: TGuiControl);
var
  Entry: TShortcutEntry;
begin
  if NOT Assigned(AAction) then raise EArgumentException.Create('Missing shortcut action');
  UnregisterAction(AAction, AScope);
  Entry:=TShortcutEntry.Create(nil);
  try
    if Assigned(AScope) then Entry.FScope:=TGuiControlRef.Create(AScope);
    Entry.Action:=AAction;
    FEntries.Add(Entry);
  except
    Entry.Free;
    raise;
  end;
end;

function TGuiShortcutRouter.DispatchAt(AScope: TGuiControl; var AEvent: TGuiEvent): Boolean;
var
  I: Integer;
  Entry: TShortcutEntry;
  Action: TGuiAction;
begin
  for I:=FEntries.Count - 1 downto 0 do
  begin
    Entry:=TShortcutEntry(FEntries[I]);
    if Assigned(Entry.FScope) <> Assigned(AScope) then Continue;
    if Assigned(AScope) AND (Entry.FScope.Control <> AScope) then Continue;
    Action:=Entry.Action;
    if NOT Assigned(Action) OR NOT Action.Enabled OR NOT Action.Matches(AEvent) then Continue;
    AEvent.Handled:=True;
    if NOT AEvent.KeyRepeat OR Action.AllowRepeat then Action.Execute;
    Exit(True);
  end;
  Result:=False;
end;

function TGuiShortcutRouter.Route(AFocus, AModal: TGuiControl; var AEvent: TGuiEvent): Boolean;
var
  Scope: TGuiControl;
begin
  Result:=False;
  if (FEntries.Count = 0) OR AEvent.Handled OR (AEvent.Kind <> gekKeyDown) then Exit;
  if Assigned(AFocus) AND (AFocus.WantsMenuKeys OR AFocus.PopupOpen OR
    (AFocus.WantsTextInput AND (AEvent.Modifiers * [gemCtrl, gemAlt, gemMeta] = []) AND
      (AEvent.KeyCode >= 32) AND (AEvent.KeyCode < 127))) then Exit;
  Scope:=AFocus;
  if NOT Assigned(Scope) then Scope:=AModal;
  while Assigned(Scope) do
  begin
    if Scope.Enabled AND Scope.Visible AND DispatchAt(Scope, AEvent) then Exit(True);
    if Scope = AModal then Exit;
    Scope:=Scope.Parent;
  end;
  if NOT Assigned(AModal) then Result:=DispatchAt(nil, AEvent);
end;

end.
