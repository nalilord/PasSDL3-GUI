unit TestLab.Game;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI;

type
  TGameDemo = class(TGuiTransparentPanel)
  private
    FPack: TGuiInventoryGrid;
    FWheel: TGuiRadialMenu;
    FStick: TGuiVirtualJoystick;
    FMode: TGuiCheckBox;
    FReply: TGuiDialogueChoices;
    FPreset: TGuiCarousel;
    FBind: TGuiHotkeyEdit;
    FPrompt, FPosition, FAbility, FContents: TGuiLabel;
    FBranch: Integer;
    procedure DrawItem(Sender: TGuiControl; ACanvas: TGuiCanvas;
      const ARect: TGuiRect; const AItem: TGuiInventoryItem);
    procedure Speak(Sender: TGuiControl);
    procedure UpdatePack(Sender: TGuiControl);
    procedure UpdateStick(Sender: TGuiControl);
    procedure Cast(Sender: TGuiControl);
  public
    constructor Create; override;
    procedure TryCast(const E: TGuiEvent);
    function Exercise: Boolean;
  end;

implementation

constructor TGameDemo.Create;
var
  Panel: TGuiPanel;
  procedure Place(C: TGuiControl; X, Y, W, H: Integer; const Text: String);
  begin
    Panel.Add(C);
    C.Bounds:=GuiRect(X, Y, W, H);
    C.Caption:=Text;
    C.Name:=Text;
  end;
  function Line(const S: String; X, Y, W: Integer; const Role: String): TGuiLabel;
  begin
    Result:=TGuiLabel.Create;
    Place(Result, X, Y, W, 24, S);
    Result.StyleClass:=Role;
  end;
  procedure Card(const S: String; X, Y, W, H: Integer);
  begin
    Panel:=TGuiPanel.Create;
    Add(Panel);
    Panel.StyleClass:='Card';
    Panel.Bounds:=GuiRect(X, Y, W, H);
    Line(S, 18, 12, W - 36, 'Price');
  end;
begin
  inherited;
  Bounds:=GuiRect(18, 78, 974, 540);
  Card('TRAIL PACK', 0, 0, 396, 288);
  FPack:=TGuiInventoryGrid.Create;
  Place(FPack, 14, 40, 368, 204, 'Backpack');
  FPack.Columns:=5;
  FPack.SlotCount:=15;
  FPack.OnDrawItem:=DrawItem;
  FPack.Hint:='Drag matching items together or press Enter to pick up and drop.';
  FPack.SetItem(0, 'Elixir', 4, 9);
  FPack.SetItem(1, 'Shard', 3);
  FPack.SetItem(2, 'Key');
  FPack.SetItem(3, 'Leaf', 7);
  FPack.SetItem(4, 'Gold', 36);
  FPack.SetItem(5, 'Mana', 2);
  FPack.SetItem(7, 'Elixir', 6, 9);
  FPack.SetItem(8, 'Gold', 8);
  FPack.SetItem(11, 'Leaf', 2);
  FPack.SetItem(13, 'Shard', 5);
  FContents:=Line('Drag to swap or stack items', 18, 250, 356, 'Muted');
  FPack.OnChange:=UpdatePack;

  Card('SPELL WHEEL', 408, 0, 286, 288);
  FWheel:=TGuiRadialMenu.Create;
  Place(FWheel, 39, 39, 208, 208, 'Cast');
  FWheel.Items.Text:='Flame'#10'Gust'#10'Frost'#10'Ward'#10'Bolt'#10'Heal';
  FWheel.OnClick:=Cast;
  FAbility:=Line('Ready to cast', 18, 252, 248, 'Success');

  Card('MOVEMENT', 706, 0, 268, 288);
  FStick:=TGuiVirtualJoystick.Create;
  Place(FStick, 50, 42, 168, 168, 'Move');
  FStick.OnChange:=UpdateStick;
  FPosition:=Line('', 18, 217, 234, 'Success');
  FMode:=TGuiCheckBox.Create;
  Place(FMode, 14, 246, 232, 30, 'D-pad mode');
  FMode.OnClick:=UpdateStick;
  UpdateStick(nil);

  Card('MIRA   /   CAMP KEEPER', 0, 300, 526, 240);
  FPrompt:=Line('', 18, 44, 490, '');
  FReply:=TGuiDialogueChoices.Create;
  Place(FReply, 16, 82, 494, 144, 'Replies');
  FReply.OnClick:=Speak;
  Speak(nil);

  Card('FIELD SETTINGS', 538, 300, 436, 240);
  Line('Graphics preset', 18, 44, 396, 'Muted');
  FPreset:=TGuiCarousel.Create;
  Place(FPreset, 16, 73, 404, 40, 'Graphics');
  FPreset.Items.Text:='Low'#10'Medium'#10'High'#10'Ultra';
  FPreset.SelectedIndex:=2;
  Line('Cast spell   /   click to rebind', 18, 134, 402, 'Muted');
  FBind:=TGuiHotkeyEdit.Create;
  Place(FBind, 16, 168, 404, 40, 'Cast spell');
  FBind.AllowDeviceButtons:=True;
  FBind.SetShortcut(Ord('q'), []);
  FBind.Hint:='Click, then press a key, mouse button or gamepad button. Esc cancels.';
end;

procedure TGameDemo.UpdatePack(Sender: TGuiControl);
var Item: TGuiInventoryItem;
begin
  Item:=FPack.Slots[FPack.SelectedIndex];
  FContents.Caption:=Format('%s    %d / %d', [Item.ID, Item.Count, Item.Limit]);
end;

procedure TGameDemo.UpdateStick(Sender: TGuiControl);
begin
  FStick.DPad:=FMode.Checked;
  FPosition.Caption:=Format('X %4d   Y %4d', [Round(FStick.Axis.X * 100), Round(FStick.Axis.Y * 100)]);
end;

procedure TGameDemo.TryCast(const E: TGuiEvent);
begin
  if FBind.MatchesInput(E) then FWheel.PerformClick;
end;

procedure TGameDemo.Cast(Sender: TGuiControl);
begin
  FAbility.Caption:='Cast ' + FWheel.SelectedText + '!';
end;

procedure TGameDemo.Speak(Sender: TGuiControl);
begin
  if Assigned(Sender) AND (FBranch = 0) then FBranch:=FReply.SelectedIndex + 1
  else FBranch:=0;
  case FBranch of
    0: FPrompt.Caption:='What brings you to Ember Camp?';
    1: FPrompt.Caption:='Take the ridge trail past the old oak.';
    2: FPrompt.Caption:='Try combining the red elixirs in your pack.';
    3: FPrompt.Caption:='Rest here. I will take first watch.';
  end;
  if FBranch = 0 then FReply.Items.Text:='Show me the way north.'#10'How do I pack lighter?'#10'I need a place to sleep.'
  else FReply.Items.Text:='Thanks, Mira. Ask another question.';
  FReply.SelectedIndex:=0;
end;

procedure TGameDemo.DrawItem(Sender: TGuiControl; ACanvas: TGuiCanvas;
  const ARect: TGuiRect; const AItem: TGuiInventoryItem);
const
  Potion = '...####...'+
           '...#33#...'+
           '...#44#...'+
           '..#4224#..'+
           '.#444444#.'+
           '#34222223#'+
           '#34223321#'+
           '#32222221#'+
           '#32222211#'+
           '.#311111#.'+
           '..######..';
  Crystal = '....##....'+
            '...#43#...'+
            '..#4432#..'+
            '.#444322#.'+
            '#34443211#'+
            '#33332221#'+
            '.#232221#.'+
            '..#2221#..'+
            '...#21#...'+
            '....##....';
  Key = '......###.'+
        '.....#343#'+
        '....#32#32'+
        '....#3##22'+
        '.....#321#'+
        '....#32##.'+
        '...#32#...'+
        '..#32#....'+
        '.#323#....'+
        '#32##.....'+
        '.##.......';
  Leaf = '.......###'+
         '.....##43#'+
         '...##3433#'+
         '..#344332#'+
         '.#3433122#'+
         '.#333122#.'+
         '.#331222#.'+
         '.#31221#..'+
         '..#1###...'+
         '.#1#......'+
         '###.......';
  Coin = '..######..'+
         '.#444433#.'+
         '#43222233#'+
         '#43233231#'+
         '#43233231#'+
         '#33233231#'+
         '#33222231#'+
         '.#332221#.'+
         '..######..';
var
  Art: String;
  Color, Base: TGuiColor;
  X, Y, I, Scale: Integer;
begin
  Art:=Potion;
  Base:=GuiColor(249, 62, 92);
  if AItem.ID = 'Mana' then Base:=GuiColor(63, 135, 255);
  if AItem.ID = 'Gold' then Art:=Coin;
  if AItem.ID = 'Key' then Art:=Key;
  if (AItem.ID = 'Key') OR (AItem.ID = 'Gold') then Base:=GuiColor(255, 171, 53);
  if AItem.ID = 'Leaf' then
  begin
    Base:=GuiColor(55, 206, 120);
    Art:=Leaf;
  end;
  if AItem.ID = 'Shard' then
  begin
    Base:=GuiColor(72, 196, 255);
    Art:=Crystal;
  end;
  Scale:=Floor(Min(ARect.Width / 13, ARect.Height / 15));
  if Scale < 1 then Exit;
  X:=Round(ARect.Left + (ARect.Width - 10 * Scale) / 2);
  Y:=Round(ARect.Top + (ARect.Height - Length(Art) DIV 10 * Scale) / 2 - 4);
  for I:=0 to Length(Art) - 1 do
  begin
    case Art[I + 1] of
      '#': Color:=GuiColor(21, 12, 44);
      '1': Color:=GuiMixColor(Base, GuiColor(44, 11, 77), 0.53);
      '2': Color:=Base;
      '3': Color:=GuiMixColor(Base, GuiColor(255, 255, 219), 0.46);
      '4': Color:=GuiColor(255, 251, 221);
    else
      Continue;
    end;
    ACanvas.FillRect(GuiRect(X + (I MOD 10) * Scale, Y + (I DIV 10) * Scale, Scale, Scale), Color);
  end;
end;

function TGameDemo.Exercise: Boolean;
var E: TGuiEvent;
begin
  FReply.SelectedIndex:=1;
  FReply.PerformClick;
  E:=Default(TGuiEvent);
  E.Kind:=gekKeyDown;
  E.KeyCode:=Ord('q');
  TryCast(E);
  Result:=(FReply.Items.Count = 1) AND (FBranch = 2) AND (FAbility.Caption = 'Cast Flame!') AND
    (FPreset.SelectedText = 'High') AND FBind.AllowDeviceButtons AND (FPack.Slots[0].Count = 4);
  FReply.PerformClick;
end;

end.
