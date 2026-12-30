unit PasSDL3.GUI.Controls.Game;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Core;

type
  TGuiGameControl = class abstract(TGuiControl)
  private
    FOnChange: TGuiNotifyEvent;
  protected
    procedure Changed;
    procedure ResetInput; virtual;
    function Navigate(DX, DY: Integer): Boolean; virtual;
    procedure PointerEvent(const E: TGuiEvent); virtual; abstract;
    function Cell(C: TGuiCanvas; const R: TGuiRect; Selected, Hot, Down: Boolean): TGuiColor;
    procedure PaintFocus(C: TGuiCanvas; const R: TGuiRect);
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure BeforeFocusedActivation(var AEvent: TGuiEvent); override;
    function SuppressReleaseClick: Boolean; override;
    procedure DetachedFromContext; override;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

  TGuiGameChoices = class abstract(TGuiGameControl)
  private
    FItems: TStringList;
    FSelected, FHot, FDown: Integer;
    procedure ItemsChanged(Sender: TObject);
    procedure SetSelected(AIndex: Integer);
    function GetText: String;
  protected
    procedure ResetInput; override;
    procedure PointerEvent(const E: TGuiEvent); override;
    procedure Choose(AIndex: Integer);
    procedure DoClick; override;
    function Step(Delta: Integer): Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;
    function ItemAt(const P: TGuiPoint): Integer; virtual; abstract;
    property Items: TStringList read FItems;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property SelectedText: String read GetText;
  end;

  TGuiCarousel = class(TGuiGameChoices)
  private
    function ArrowWidth: TGuiFloat;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    function Navigate(DX, DY: Integer): Boolean; override;
  public
    constructor Create; override;
    function ItemAt(const P: TGuiPoint): Integer; override;
  end;

  TGuiDialogueChoices = class(TGuiGameChoices)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    function Navigate(DX, DY: Integer): Boolean; override;
  public
    constructor Create; override;
    function ItemAt(const P: TGuiPoint): Integer; override;
  end;

  TGuiRadialMenu = class(TGuiGameChoices)
  private
    FStick: TGuiPoint;
    FTracking: Boolean;
    function Sector(X, Y: TGuiFloat): Integer;
  protected
    procedure PointerEvent(const E: TGuiEvent); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    function Navigate(DX, DY: Integer): Boolean; override;
    procedure ResetInput; override;
  public
    constructor Create; override;
    function ItemAt(const P: TGuiPoint): Integer; override;
    function WantsGamepadAxis(AAxis: Integer): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

  TGuiInventoryItem = record
  private
    FID: String;
    FCount, FLimit: Integer;
  public
    property ID: String read FID;
    property Count: Integer read FCount;
    property Limit: Integer read FLimit;
  end;

  TGuiDrawInventoryItem = procedure(Sender: TGuiControl; ACanvas: TGuiCanvas;
    const ARect: TGuiRect; const AItem: TGuiInventoryItem) of object;

  TGuiInventoryGrid = class(TGuiGameControl)
  private
    FSlots: array of TGuiInventoryItem;
    FColumns, FSelected, FHot, FSource: Integer;
    FDragging: Boolean;
    FPointer: TGuiPoint;
    FOnDrawItem: TGuiDrawInventoryItem;
    function GetSlotCount: Integer;
    procedure SetSlotCount(N: Integer);
    procedure SetColumns(N: Integer);
    procedure SetSelected(I: Integer);
    function GetSlot(I: Integer): TGuiInventoryItem;
    procedure CheckIndex(I: Integer);
    function Rows: Integer;
    procedure PaintItem(C: TGuiCanvas; const R: TGuiRect; Item: TGuiInventoryItem);
  protected
    procedure ResetInput; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure PointerEvent(const E: TGuiEvent); override;
    function Navigate(DX, DY: Integer): Boolean; override;
    procedure DoClick; override;
  public
    constructor Create; override;
    function SlotAt(const P: TGuiPoint): Integer;
    function SlotRect(I: Integer): TGuiRect;
    procedure SetItem(I: Integer; const ID: String; Count: Integer = 1; Limit: Integer = 99);
    procedure ClearItem(I: Integer);
    function MoveItem(FromSlot, ToSlot: Integer): Boolean;
    property SlotCount: Integer read GetSlotCount write SetSlotCount;
    property Columns: Integer read FColumns write SetColumns;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property SourceIndex: Integer read FSource;
    property Slots[I: Integer]: TGuiInventoryItem read GetSlot;
    property OnDrawItem: TGuiDrawInventoryItem read FOnDrawItem write FOnDrawItem;
  end;

  TGuiVirtualJoystick = class(TGuiGameControl)
  private
    FDPad, FTracking: Boolean;
    FAxis: TGuiPoint;
    FDeadZone: TGuiFloat;
    procedure UpdateAxis(X, Y: TGuiFloat);
    procedure SetDPad(Value: Boolean);
    procedure SetDeadZone(Value: TGuiFloat);
  protected
    procedure ResetInput; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure PointerEvent(const E: TGuiEvent); override;
  public
    constructor Create; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Axis: TGuiPoint read FAxis;
    property DeadZone: TGuiFloat read FDeadZone write SetDeadZone;
    property DPad: Boolean read FDPad write SetDPad;
  end;

implementation

uses PasSDL3.GUI.Pixel;

constructor TGuiGameControl.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
end;

procedure TGuiGameControl.Changed;
begin
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TGuiGameControl.Cell(C: TGuiCanvas; const R: TGuiRect; Selected, Hot, Down: Boolean): TGuiColor;
var States: TGuiControlVisualStates;
begin
  States:=[gcvsNormal];
  if Selected then Include(States, gcvsChecked);
  if Hot then Include(States, gcvsHovered);
  if Down then Include(States, gcvsPressed);
  if NOT Enabled then Include(States, gcvsDisabled);
  PaintButtonFace(C, R, States);
  Result:=GuiResolveTextColor(Style, States);
end;

procedure TGuiGameControl.PaintFocus(C: TGuiCanvas; const R: TGuiRect);
begin
  if Focused AND FocusVisible AND ShowFocus then GuiPaintFocusIndicator(C, R, Style);
end;

procedure TGuiGameControl.ResetInput;
begin
end;

procedure TGuiGameControl.DetachedFromContext;
begin
  inherited;
  ResetInput;
end;

function TGuiGameControl.SuppressReleaseClick: Boolean;
begin
  Result:=True;
end;

function TGuiGameControl.Navigate(DX, DY: Integer): Boolean;
begin
  Result:=False;
end;

procedure TGuiGameControl.BeforeFocusedActivation(var AEvent: TGuiEvent);
begin
  if NOT Enabled then Exit;
  case AEvent.KeyCode of
    1: if Assigned(Context) then AEvent.Handled:=Context.FocusNext;
    11: AEvent.Handled:=Navigate(0, -1);
    12: AEvent.Handled:=Navigate(0, 1);
    13: AEvent.Handled:=Navigate(-1, 0);
    14: AEvent.Handled:=Navigate(1, 0);
  end;
end;

procedure TGuiGameControl.HandleEvent(var AEvent: TGuiEvent);
var Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    inherited;
    if NOT Guard.Alive then Exit;
    if AEvent.Kind IN [gekCancel, gekBlur] then
    begin
      ResetInput;
      Exit;
    end;
    if NOT Enabled OR AEvent.Handled then Exit;
    case AEvent.Kind of
      gekKeyDown:
        case AEvent.KeyCode of
          $40000050: AEvent.Handled:=Navigate(-1, 0);
          $4000004F: AEvent.Handled:=Navigate(1, 0);
          $40000052: AEvent.Handled:=Navigate(0, -1);
          $40000051: AEvent.Handled:=Navigate(0, 1);
        end;
      gekMouseDown, gekMouseUp: if AEvent.Button = gmbLeft then
      begin
        AEvent.Handled:=True;
        PointerEvent(AEvent);
      end;
      gekMouseMove, gekMouseLeave: PointerEvent(AEvent);
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

constructor TGuiGameChoices.Create;
begin
  inherited;
  FItems:=TStringList.Create;
  FItems.OnChange:=ItemsChanged;
  FSelected:=-1;
  ResetInput;
end;

destructor TGuiGameChoices.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TGuiGameChoices.ResetInput;
begin
  FHot:=-1;
  FDown:=-1;
end;

procedure TGuiGameChoices.ItemsChanged(Sender: TObject);
begin
  ResetInput;
  FSelected:=Min(Max(0, FSelected), Items.Count - 1);
end;

function TGuiGameChoices.GetText: String;
begin
  if FSelected < 0 then Result:='' else Result:=Items[FSelected];
end;

procedure TGuiGameChoices.SetSelected(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= Items.Count) then
    raise EArgumentOutOfRangeException.Create('Invalid choice index');
  if AIndex = FSelected then Exit;
  FSelected:=AIndex;
  Changed;
end;

function TGuiGameChoices.Step(Delta: Integer): Boolean;
begin
  Result:=(Delta <> 0) AND (Items.Count > 0);
  if Result then SetSelected((FSelected + Items.Count + Delta) MOD Items.Count);
end;

procedure TGuiGameChoices.Choose(AIndex: Integer);
var Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    SetSelected(AIndex);
    if Guard.Alive AND (FSelected = AIndex) then PerformClick;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiGameChoices.DoClick;
begin
  if Enabled AND (FSelected >= 0) then inherited;
end;

procedure TGuiGameChoices.PointerEvent(const E: TGuiEvent);
var Down: Integer;
begin
  if E.Kind = gekMouseLeave then FHot:=-1 else FHot:=ItemAt(E.Position);
  case E.Kind of
    gekMouseDown: FDown:=FHot;
    gekMouseUp:
    begin
      Down:=FDown;
      FDown:=-1;
      if (FHot >= 0) AND (FHot = Down) then Choose(FHot);
    end;
  end;
end;

constructor TGuiCarousel.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 224, 36);
end;

function TGuiCarousel.Navigate(DX, DY: Integer): Boolean;
begin
  Result:=Step(DX);
end;

function TGuiCarousel.ArrowWidth: TGuiFloat;
begin
  Result:=Min(AbsoluteBounds.Width / 3, AbsoluteBounds.Height);
end;

function TGuiCarousel.ItemAt(const P: TGuiPoint): Integer;
var R: TGuiRect;
begin
  Result:=-1;
  R:=AbsoluteBounds;
  if (Items.Count = 0) OR NOT GuiRectContains(R, P) then Exit;
  Result:=FSelected;
  if P.X < R.Left + ArrowWidth then Result:=(FSelected + Items.Count - 1) MOD Items.Count
  else if P.X >= R.Left + R.Width - ArrowWidth then Result:=(FSelected + 1) MOD Items.Count;
end;

procedure TGuiCarousel.PaintSelf(ACanvas: TGuiCanvas);
var R, B: TGuiRect;
    W: TGuiFloat;
    Ink: TGuiColor;
    I, Index: Integer;
begin
  R:=AbsoluteBounds;
  W:=ArrowWidth;
  for I:=-1 to 1 do
  begin
    if I = 0 then B:=GuiRect(R.Left + W + 2, R.Top, R.Width - 2 * W - 4, R.Height)
    else B:=GuiRect(R.Left + (I + 1) * (R.Width - W) / 2, R.Top, W, R.Height);
    Index:=ItemAt(GuiPoint(B.Left + B.Width / 2, B.Top + B.Height / 2));
    Ink:=Cell(ACanvas, B, False, (Index >= 0) AND (Index = FHot), (Index >= 0) AND (Index = FDown));
    if I = 0 then DrawControlText(ACanvas, SelectedText, B, Ink, ghtaCenter)
    else if I < 0 then DrawControlText(ACanvas, '<', B, Ink, ghtaCenter)
    else DrawControlText(ACanvas, '>', B, Ink, ghtaCenter);
  end;
  PaintFocus(ACanvas, R);
end;

constructor TGuiDialogueChoices.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 320, 132);
end;

function TGuiDialogueChoices.Navigate(DX, DY: Integer): Boolean;
begin
  Result:=Step(DY);
end;

function TGuiDialogueChoices.ItemAt(const P: TGuiPoint): Integer;
var R: TGuiRect;
begin
  Result:=-1;
  R:=AbsoluteBounds;
  if (Items.Count = 0) OR (R.Height <= 0) OR NOT GuiRectContains(R, P) then Exit;
  Result:=Min(Items.Count - 1, Floor((P.Y - R.Top) * Items.Count / R.Height));
end;

procedure TGuiDialogueChoices.PaintSelf(ACanvas: TGuiCanvas);
var R, B: TGuiRect;
    I: Integer;
    H: TGuiFloat;
    Ink: TGuiColor;
begin
  if Items.Count = 0 then Exit;
  R:=AbsoluteBounds;
  H:=R.Height / Items.Count;
  for I:=0 to Items.Count - 1 do
  begin
    B:=GuiRect(R.Left, R.Top + I * H, R.Width, Max(1, H - 3));
    Ink:=Cell(ACanvas, B, I = FSelected, I = FHot, I = FDown);
    if I = FSelected then
    begin
      DrawControlText(ACanvas, '>', GuiRect(B.Left, B.Top, 26, B.Height), Ink, ghtaCenter);
      PaintFocus(ACanvas, B);
    end;
    DrawControlText(ACanvas, Items[I], GuiInflateRect(B, GuiBoxLTRB(27, 0, 8, 0)), Ink);
  end;
end;

function CenterOf(const R: TGuiRect): TGuiPoint;
begin
  Result:=GuiPoint(R.Left + R.Width / 2, R.Top + R.Height / 2);
end;

function RadiusOf(const R: TGuiRect): TGuiFloat;
begin
  Result:=Min(R.Width, R.Height) / 2;
end;

constructor TGuiRadialMenu.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 216, 216);
end;

procedure TGuiRadialMenu.ResetInput;
begin
  inherited;
  FStick:=GuiPoint(0, 0);
  FTracking:=False;
end;

function TGuiRadialMenu.Sector(X, Y: TGuiFloat): Integer;
begin
  if Items.Count = 0 then Exit(-1);
  Result:=(Floor(ArcTan2(X, -Y) * Items.Count / (2 * Pi) + 0.5) + Items.Count) MOD Items.Count;
end;

function TGuiRadialMenu.ItemAt(const P: TGuiPoint): Integer;
var Center: TGuiPoint;
    D, Radius: TGuiFloat;
begin
  Center:=CenterOf(AbsoluteBounds);
  Radius:=RadiusOf(AbsoluteBounds);
  D:=Hypot(P.X - Center.X, P.Y - Center.Y);
  if (Radius <= 0) OR (D > Radius) OR (D < Radius * 0.32) then Exit(-1);
  Result:=Sector(P.X - Center.X, P.Y - Center.Y);
end;

procedure TGuiRadialMenu.PointerEvent(const E: TGuiEvent);
var Center: TGuiPoint;
    Commit: Boolean;
begin
  if E.Kind = gekMouseLeave then FHot:=-1 else FHot:=ItemAt(E.Position);
  if E.Kind = gekMouseDown then
  begin
    Center:=CenterOf(AbsoluteBounds);
    FTracking:=Hypot(E.Position.X - Center.X, E.Position.Y - Center.Y) <= RadiusOf(AbsoluteBounds);
  end;
  if E.Kind = gekMouseUp then
  begin
    Commit:=FTracking AND (FHot >= 0);
    FTracking:=False;
    if Commit then Choose(FHot);
  end;
end;

function TGuiRadialMenu.Navigate(DX, DY: Integer): Boolean;
begin
  Result:=Step(DX + DY);
end;

function TGuiRadialMenu.WantsGamepadAxis(AAxis: Integer): Boolean;
begin
  Result:=Enabled AND (Items.Count > 0) AND ((AAxis = 0) OR (AAxis = 1));
end;

procedure TGuiRadialMenu.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekGamepadAxis) AND WantsGamepadAxis(AEvent.KeyCode) then
  begin
    AEvent.Handled:=True;
    if AEvent.KeyCode = 0 then FStick.X:=AEvent.Delta.X else FStick.Y:=AEvent.Delta.Y;
    if Hypot(FStick.X, FStick.Y) > 16000 then SetSelected(Sector(FStick.X, FStick.Y));
    Exit;
  end;
  inherited;
end;

procedure TGuiRadialMenu.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Center, P: TGuiPoint;
  Radius, Angle, Sweep, W, H: TGuiFloat;
  I: Integer;
  Edge, Fill, Ink: TGuiColor;
  function AtAngle(A, Size: TGuiFloat): TGuiPoint;
  begin
    Result:=GuiPoint(Center.X + Size * Sin(A), Center.Y - Size * Cos(A));
    if Style.PixelEdges then Result:=GuiPoint(Round(Result.X), Round(Result.Y));
  end;
  procedure Wedge(Inner, Outer, Gap: TGuiFloat; Color: TGuiColor);
  begin
    if Items.Count = 1 then Gap:=0;
    ACanvas.FillRingSector(Center, Inner, Outer, Angle, Sweep - Gap, Color);
  end;
begin
  R:=AbsoluteBounds;
  Center:=CenterOf(R);
  Radius:=RadiusOf(R);
  if (Items.Count = 0) OR (Radius < 8) then Exit;
  Sweep:=2 * Pi / Items.Count;
  Ink:=Style.TextColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  for I:=0 to Items.Count - 1 do
  begin
    Angle:=Sweep * I;
    Edge:=Style.BorderColor;
    Fill:=Style.BackgroundColor;
    if I = FSelected then
    begin
      Edge:=Style.CheckedBorderColor;
      Fill:=Style.CheckedBackgroundColor;
    end;
    if I = FHot then
    begin
      Edge:=Style.FocusedBorderColor;
      Fill:=Style.HoverBackgroundColor;
      if FTracking then Fill:=Style.PressedBackgroundColor;
    end;
    if NOT Enabled then Fill:=Style.DisabledBackgroundColor;
    Wedge(Radius * 0.32, Radius, Min(Sweep * 0.1, 4 / Radius), Edge);
    Wedge(Radius * 0.32 + 2, Radius - 2, Min(Sweep * 0.2, 9 / Radius), Fill);
    P:=AtAngle(Angle, Radius * 0.66);
    W:=Radius * Min(0.65, 0.94 * Sweep);
    H:=Min(W, Radius * 0.42);
    DrawControlText(ACanvas, Items[I], GuiRect(P.X - W / 2, P.Y - H / 2, W, H), Ink, ghtaCenter);
  end;
  W:=Radius * 0.53;
  DrawControlText(ACanvas, Caption, GuiRect(Center.X - W / 2, Center.Y - W / 2, W, W), Ink, ghtaCenter);
  PaintFocus(ACanvas, R);
end;

constructor TGuiInventoryGrid.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 288, 144);
  FColumns:=4;
  SlotCount:=8;
end;

procedure TGuiInventoryGrid.ResetInput;
begin
  FHot:=-1;
  FSource:=-1;
  FDragging:=False;
end;

function TGuiInventoryGrid.GetSlotCount: Integer;
begin
  Result:=Length(FSlots);
end;

procedure TGuiInventoryGrid.SetSlotCount(N: Integer);
var I: Integer;
begin
  if (N < 1) OR (N > 65536) then raise EArgumentOutOfRangeException.Create('Invalid inventory capacity');
  for I:=N to High(FSlots) do
    if FSlots[I].Count > 0 then raise EArgumentException.Create('Cannot discard occupied slots');
  ResetInput;
  SetLength(FSlots, N);
  FSelected:=Min(FSelected, N - 1);
end;

procedure TGuiInventoryGrid.SetColumns(N: Integer);
begin
  if N < 1 then raise EArgumentOutOfRangeException.Create('Invalid column count');
  ResetInput;
  FColumns:=N;
end;

procedure TGuiInventoryGrid.CheckIndex(I: Integer);
begin
  if (I < 0) OR (I >= SlotCount) then raise EArgumentOutOfRangeException.Create('Invalid inventory slot');
end;

procedure TGuiInventoryGrid.SetSelected(I: Integer);
begin
  CheckIndex(I);
  FSelected:=I;
end;

function TGuiInventoryGrid.GetSlot(I: Integer): TGuiInventoryItem;
begin
  CheckIndex(I);
  Result:=FSlots[I];
end;

procedure TGuiInventoryGrid.ClearItem(I: Integer);
begin
  CheckIndex(I);
  ResetInput;
  FSlots[I]:=Default(TGuiInventoryItem);
  Changed;
end;

procedure TGuiInventoryGrid.SetItem(I: Integer; const ID: String; Count, Limit: Integer);
begin
  CheckIndex(I);
  if (ID = '') OR (Count < 1) OR (Count > Limit) then raise EArgumentException.Create('Invalid inventory stack');
  ResetInput;
  FSlots[I].FID:=ID;
  FSlots[I].FCount:=Count;
  FSlots[I].FLimit:=Limit;
  Changed;
end;

function TGuiInventoryGrid.MoveItem(FromSlot, ToSlot: Integer): Boolean;
var Temp: TGuiInventoryItem;
    N: Integer;
begin
  Result:=False;
  if (FromSlot < 0) OR (ToSlot < 0) OR (FromSlot >= SlotCount) OR (ToSlot >= SlotCount) OR
    (FromSlot = ToSlot) OR (FSlots[FromSlot].Count = 0) then Exit;
  Temp:=FSlots[FromSlot];
  if Temp.ID = FSlots[ToSlot].ID then
  begin
    N:=Min(Temp.Count, FSlots[ToSlot].Limit - FSlots[ToSlot].Count);
    if N = 0 then Exit;
    Inc(FSlots[ToSlot].FCount, N);
    Dec(FSlots[FromSlot].FCount, N);
    if FSlots[FromSlot].Count = 0 then FSlots[FromSlot]:=Default(TGuiInventoryItem);
  end else
  begin
    FSlots[FromSlot]:=FSlots[ToSlot];
    FSlots[ToSlot]:=Temp;
  end;
  ResetInput;
  FSelected:=ToSlot;
  Result:=True;
  Changed;
end;

function TGuiInventoryGrid.Rows: Integer;
begin
  Result:=1 + (SlotCount - 1) DIV FColumns;
end;

function TGuiInventoryGrid.SlotRect(I: Integer): TGuiRect;
var R: TGuiRect;
    W, H: TGuiFloat;
begin
  CheckIndex(I);
  R:=AbsoluteBounds;
  W:=R.Width / Min(FColumns, SlotCount);
  H:=R.Height / Rows;
  Result:=GuiRect(R.Left + (I MOD FColumns) * W + 2, R.Top + (I DIV FColumns) * H + 2, Max(0, W - 4), Max(0, H - 4));
end;

function TGuiInventoryGrid.SlotAt(const P: TGuiPoint): Integer;
var R: TGuiRect;
    Cols: Integer;
begin
  R:=AbsoluteBounds;
  if (R.Width <= 0) OR (R.Height <= 0) OR NOT GuiRectContains(R, P) then Exit(-1);
  Cols:=Min(FColumns, SlotCount);
  Result:=Floor((P.Y - R.Top) * Rows / R.Height) * Cols + Floor((P.X - R.Left) * Cols / R.Width);
  if (Result >= SlotCount) OR NOT GuiRectContains(SlotRect(Result), P) then Result:=-1;
end;

procedure TGuiInventoryGrid.PointerEvent(const E: TGuiEvent);
var Source: Integer;
begin
  FPointer:=E.Position;
  if E.Kind = gekMouseLeave then FHot:=-1 else FHot:=SlotAt(E.Position);
  case E.Kind of
    gekMouseDown:
    begin
      FSource:=-1;
      if FHot >= 0 then
      begin
        FSelected:=FHot;
        if FSlots[FHot].Count > 0 then FSource:=FHot;
      end;
      FDragging:=FSource >= 0;
    end;
    gekMouseUp:
    begin
      Source:=FSource;
      ResetInput;
      MoveItem(Source, SlotAt(E.Position));
    end;
  end;
end;

function TGuiInventoryGrid.Navigate(DX, DY: Integer): Boolean;
var Next: Integer;
begin
  Result:=True;
  if FDragging then Exit;
  Next:=FSelected + DX + DY * Min(SlotCount, FColumns);
  if (Next >= 0) AND (Next < SlotCount) then FSelected:=Next;
end;

procedure TGuiInventoryGrid.DoClick;
var Source: Integer;
begin
  if NOT Enabled OR FDragging then Exit;
  if FSource >= 0 then
  begin
    Source:=FSource;
    ResetInput;
    MoveItem(Source, FSelected);
  end else
  if FSlots[FSelected].Count > 0 then FSource:=FSelected;
end;

procedure TGuiInventoryGrid.PaintItem(C: TGuiCanvas; const R: TGuiRect; Item: TGuiInventoryItem);
var Ink: TGuiColor;
    Guard: TControlGuard;
begin
  if Item.Count = 0 then Exit;
  Ink:=Style.TextColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  if Assigned(FOnDrawItem) then
  begin
    C.PushClipRect(R);
    BeginGuard(Guard);
    try
      FOnDrawItem(Self, C, R, Item);
      if NOT Guard.Alive then Exit;
    finally
      if Guard.Alive then EndGuard(Guard);
      C.PopClipRect;
    end;
  end else
    DrawControlText(C, Item.ID, GuiInflateRect(R, GuiBoxLTRB(3, 0, 3, 8)), Ink, ghtaCenter);
  if Item.Count > 1 then
    DrawControlText(C, IntToStr(Item.Count), GuiInflateRect(R, GuiBox(5)), Ink, ghtaRight, gvtaBottom);
end;

procedure TGuiInventoryGrid.PaintSelf(ACanvas: TGuiCanvas);
var I: Integer;
    R: TGuiRect;
    Guard: TControlGuard;
begin
  BeginGuard(Guard);
  try
    for I:=0 to High(FSlots) do
    begin
      if I >= SlotCount then Exit;
      R:=SlotRect(I);
      if (R.Width <= 0) OR (R.Height <= 0) then Exit;
      Cell(ACanvas, R, I = FSelected, I = FHot, (I = FSource) OR (FSlots[I].Count = 0));
      if (I <> FSource) OR NOT FDragging then PaintItem(ACanvas, R, FSlots[I]);
      if NOT Guard.Alive then Exit;
      if I = FSelected then PaintFocus(ACanvas, R);
    end;
    if FDragging then
    begin
      R:=SlotRect(FSource);
      R.Left:=FPointer.X - R.Width / 2;
      R.Top:=FPointer.Y - R.Height / 2;
      Cell(ACanvas, R, True, False, False);
      PaintItem(ACanvas, R, FSlots[FSource]);
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

constructor TGuiVirtualJoystick.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 180, 180);
  FDeadZone:=0.15;
  CanFocus:=False;
  TabStop:=False;
end;

procedure TGuiVirtualJoystick.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind IN [gekCancel, gekBlur]) AND FTracking then
  begin
    Pressed:=False;
    Hovered:=False;
    FTracking:=False;
    UpdateAxis(0, 0);
    Exit;
  end;
  inherited;
end;

procedure TGuiVirtualJoystick.ResetInput;
begin
  FTracking:=False;
  FAxis:=GuiPoint(0, 0);
end;

procedure TGuiVirtualJoystick.SetDPad(Value: Boolean);
begin
  if Value = FDPad then Exit;
  FDPad:=Value;
  FTracking:=False;
  UpdateAxis(0, 0);
end;

procedure TGuiVirtualJoystick.SetDeadZone(Value: TGuiFloat);
begin
  if IsNan(Value) OR (Value < 0) OR (Value >= 1) then raise EArgumentOutOfRangeException.Create('Invalid stick dead zone');
  FDeadZone:=Value;
end;

procedure TGuiVirtualJoystick.UpdateAxis(X, Y: TGuiFloat);
var D, Scale: TGuiFloat;
begin
  D:=Hypot(X, Y);
  if D <= FDeadZone then
  begin
    X:=0;
    Y:=0;
  end else
  if FDPad then
  begin
    if Abs(X) > Abs(Y) then
    begin
      X:=Sign(X);
      Y:=0;
    end else
    begin
      Y:=Sign(Y);
      X:=0;
    end;
  end else
  begin
    Scale:=(Min(1.0, D) - FDeadZone) / ((1 - FDeadZone) * D);
    X:=X * Scale;
    Y:=Y * Scale;
  end;
  if (X = FAxis.X) AND (Y = FAxis.Y) then Exit;
  FAxis:=GuiPoint(X, Y);
  Changed;
end;

procedure TGuiVirtualJoystick.PointerEvent(const E: TGuiEvent);
var P: TGuiPoint;
    Radius: TGuiFloat;
begin
  P:=CenterOf(AbsoluteBounds);
  Radius:=RadiusOf(AbsoluteBounds);
  if E.Kind = gekMouseDown then FTracking:=(Radius > 0) AND (Hypot(E.Position.X - P.X, E.Position.Y - P.Y) <= Radius);
  if NOT FTracking then Exit;
  if (E.Kind = gekMouseUp) OR (Radius <= 0) then
  begin
    FTracking:=False;
    UpdateAxis(0, 0);
  end else
  if E.Kind IN [gekMouseDown, gekMouseMove] then
    UpdateAxis((E.Position.X - P.X) / (Radius * 0.68), (E.Position.Y - P.Y) / (Radius * 0.68));
end;

procedure TGuiVirtualJoystick.PaintSelf(ACanvas: TGuiCanvas);
var P: TGuiPoint;
    Radius, W: TGuiFloat;
    Ink: TGuiColor;
  procedure Disc(const Center: TGuiPoint; Size: TGuiFloat; Color: TGuiColor);
  begin
    if Style.PixelEdges then GuiPixelDisc(ACanvas, Center, Size, Color)
    else ACanvas.FillRoundedRect(GuiRect(Center.X - Size, Center.Y - Size, Size * 2, Size * 2), Size, Color);
  end;
  procedure Direction(X, Y: Integer; const Text: String);
  var B: TGuiRect;
      C: TGuiColor;
  begin
    B:=GuiRect(P.X + (X - 0.5) * W, P.Y + (Y - 0.5) * W, W, W);
    C:=Cell(ACanvas, B, FAxis.X * X + FAxis.Y * Y > 0, False, False);
    DrawControlText(ACanvas, Text, B, C, ghtaCenter);
  end;
begin
  P:=CenterOf(AbsoluteBounds);
  Radius:=RadiusOf(AbsoluteBounds);
  if Radius < 6 then Exit;
  Ink:=Style.CheckedBorderColor;
  if NOT Enabled then Ink:=Style.DisabledTextColor;
  if FDPad then
  begin
    W:=Radius * 2 / 3;
    Direction(-1, 0, '<');
    Direction(1, 0, '>');
    Direction(0, -1, '^');
    Direction(0, 1, 'v');
    Disc(P, W / 4, Ink);
    Exit;
  end;
  Disc(P, Radius, Style.BorderColor);
  Disc(P, Radius - 2, Style.PressedBackgroundColor);
  Disc(P, Radius * 0.70, Style.BorderColor);
  Disc(P, Radius * 0.66, Style.BackgroundColor);
  P.X:=P.X + Radius * FAxis.X * 0.68;
  P.Y:=P.Y + Radius * FAxis.Y * 0.68;
  Disc(P, Radius * 0.31, Style.PressedBackgroundColor);
  Disc(P, Radius * 0.27, Ink);
  Disc(GuiPoint(P.X, P.Y - Radius * 0.04), Radius * 0.2, GuiMixColor(Ink, Style.TextColor, 0.32));
end;

end.
