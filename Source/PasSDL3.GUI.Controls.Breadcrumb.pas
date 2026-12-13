unit PasSDL3.GUI.Controls.Breadcrumb;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Lists;

type
  TGuiBreadcrumb = class(TGuiContainer)
  private
    FItems: TStringList;
    FWidths: array of TGuiFloat;
    FFirst, FSelected, FDown: Integer;
    FOverflow: TGuiComboBox;
    FOnNavigate: TGuiNotifyEvent;
    procedure ItemsChanged(Sender: TObject);
    procedure OverflowAccepted(Sender: TGuiControl);
    procedure UpdateOverflow;
    function ItemAt(const P: TGuiPoint): Integer;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function ItemRect(AIndex: Integer): TGuiRect;
    procedure Navigate(AIndex: Integer);
    property Items: TStringList read FItems;
    property SelectedIndex: Integer read FSelected;
    property HiddenCount: Integer read FFirst;
    property Overflow: TGuiComboBox read FOverflow;
    property OnNavigate: TGuiNotifyEvent read FOnNavigate write FOnNavigate;
  end;

implementation

uses Math;

type
  TOverflowButton = class(TGuiComboBox)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  end;

procedure TOverflowButton.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    I: Integer;
begin
  R:=AbsoluteBounds;
  if Hovered OR DroppedDown then ACanvas.FillRoundedRect(R, 4, Style.HoverBackgroundColor);
  for I:=-1 to 1 do
    ACanvas.FillRoundedRect(GuiRect(R.Left + R.Width / 2 + 5 * I - 1, R.Top + R.Height / 2 - 1, 3, 3), 1.5, Style.TextColor);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, R, Style);
end;

constructor TGuiBreadcrumb.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 400, 32);
  FSelected:=-1;
  FDown:=-1;
  FItems:=TStringList.Create;
  FItems.OnChange:=ItemsChanged;
  FOverflow:=TOverflowButton.Create;
  FOverflow.Visible:=False;
  FOverflow.DropDownWidth:=236;
  FOverflow.OnAccept:=OverflowAccepted;
  Add(FOverflow);
end;

destructor TGuiBreadcrumb.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TGuiBreadcrumb.ItemsChanged(Sender: TObject);
var I: Integer;
begin
  FSelected:=FItems.Count - 1;
  FDown:=-1;
  FFirst:=-1;
  SetLength(FWidths, FItems.Count);
  for I:=0 to FItems.Count - 1 do FWidths[I]:=Min(250, Length(FItems[I]) * 8 + 30);
  UpdateOverflow;
end;

procedure TGuiBreadcrumb.UpdateOverflow;
var I, First: Integer;
    W: TGuiFloat;
begin
  First:=0;
  W:=8;
  for I:=0 to High(FWidths) do W:=W + FWidths[I];
  if W > Bounds.Width then
  begin
    W:=W + 36;
    while (W > Bounds.Width) AND (First < FItems.Count - 1) do
    begin
      W:=W - FWidths[First];
      Inc(First);
    end;
  end;
  FOverflow.FontName:=FontName;
  FOverflow.Bounds:=GuiRect(4, 3, Min(32, Max(0, Bounds.Width - 8)), Max(0, Bounds.Height - 6));
  if FFirst = First then Exit;
  FFirst:=First;
  FOverflow.DroppedDown:=False;
  FOverflow.Items.BeginUpdate;
  try
    FOverflow.Items.Clear;
    for I:=0 to First - 1 do FOverflow.Items.Add(FItems[I]);
  finally
    FOverflow.Items.EndUpdate;
  end;
  FOverflow.SelectedIndex:=-1;
  FOverflow.Visible:=First > 0;
end;

procedure TGuiBreadcrumb.Arrange(const ABounds: TGuiRect);
begin
  Bounds:=ABounds;
  UpdateOverflow;
  inherited;
end;

function TGuiBreadcrumb.ItemRect(AIndex: Integer): TGuiRect;
var I: Integer;
    X: TGuiFloat;
begin
  Result:=GuiRect(0, 0, 0, 0);
  if (AIndex < FFirst) OR (AIndex >= FItems.Count) then Exit;
  X:=4;
  if FFirst > 0 then X:=X + 36;
  for I:=FFirst to AIndex - 1 do X:=X + FWidths[I];
  Result:=GuiRect(AbsoluteBounds.Left + X, AbsoluteBounds.Top + 3, Max(0, Min(FWidths[AIndex], Bounds.Width - X - 4)), Max(0, Bounds.Height - 6));
end;

function TGuiBreadcrumb.ItemAt(const P: TGuiPoint): Integer;
var I: Integer;
begin
  for I:=FFirst to FItems.Count - 1 do
    if GuiRectContains(ItemRect(I), P) then Exit(I);
  Result:=-1;
end;

procedure TGuiBreadcrumb.OverflowAccepted(Sender: TGuiControl);
begin
  Navigate(FOverflow.SelectedIndex);
end;

procedure TGuiBreadcrumb.Navigate(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= FItems.Count) OR NOT Enabled then Exit;
  FSelected:=AIndex;
  FOverflow.DroppedDown:=False;
  if Assigned(FOnNavigate) then FOnNavigate(Self);
end;

procedure TGuiBreadcrumb.HandleEvent(var AEvent: TGuiEvent);
var I: Integer;
begin
  if AEvent.Kind IN [gekBlur, gekCancel] then FDown:=-1;
  if Enabled AND (AEvent.Button = gmbLeft) AND (AEvent.Kind = gekMouseDown) then FDown:=ItemAt(AEvent.Position);
  if Enabled AND (AEvent.Button = gmbLeft) AND (AEvent.Kind = gekMouseUp) then
  begin
    I:=FDown;
    FDown:=-1;
    if (I >= 0) AND (ItemAt(AEvent.Position) = I) then
    begin
      Pressed:=False;
      AEvent.Handled:=True;
      Navigate(I);
      Exit;
    end;
  end;
  if Enabled AND (AEvent.Kind = gekKeyDown) AND (FItems.Count > 0) then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000050:
        if (FSelected <= FFirst) AND FOverflow.Visible then
        begin
          if Assigned(Context) then Context.SetFocus(FOverflow);
          FOverflow.DroppedDown:=True;
        end
        else FSelected:=Max(FFirst, FSelected - 1);
      $4000004F: FSelected:=Min(FItems.Count - 1, Max(FFirst, FSelected + 1));
      $4000004A: FSelected:=FFirst;
      $4000004D: FSelected:=FItems.Count - 1;
      13, 32: Navigate(FSelected);
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

procedure TGuiBreadcrumb.PaintSelf(ACanvas: TGuiCanvas);
var I: Integer;
    R: TGuiRect;
    X, Y: TGuiFloat;
    C: TGuiColor;
begin
  for I:=0 to FItems.Count - 1 do FWidths[I]:=Min(250, ACanvas.MeasureText(FItems[I]).Width + 32);
  UpdateOverflow;
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  for I:=FFirst to FItems.Count - 1 do
  begin
    R:=ItemRect(I);
    if R.Width < 12 then Continue;
    C:=Style.TextColor;
    if (I < FItems.Count - 1) OR NOT Enabled then C:=GuiMixColor(Style.BackgroundColor, C, 0.72);
    if Hovered AND Assigned(Context) AND GuiRectContains(R, Context.MousePosition) then
      ACanvas.FillRoundedRect(R, 3, Style.HoverBackgroundColor);
    if Focused AND (I = FSelected) then ACanvas.DrawRoundedBorder(R, 3, 1, Style.FocusedBorderColor);
    DrawControlText(ACanvas, FItems[I], GuiInflateRect(R, GuiBoxLTRB(8, 0, 16, 0)), C);
    if I = FItems.Count - 1 then Continue;
    X:=R.Left + R.Width - 10;
    Y:=R.Top + R.Height / 2;
    ACanvas.DrawLine(GuiPoint(X - 2, Y - 4), GuiPoint(X + 2, Y), 1.3, Style.DisabledTextColor);
    ACanvas.DrawLine(GuiPoint(X + 2, Y), GuiPoint(X - 2, Y + 4), 1.3, Style.DisabledTextColor);
  end;
end;

end.
