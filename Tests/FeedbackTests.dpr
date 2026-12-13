program FeedbackTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Theme, DataTestCanvas;

type
  TProbe = class(TDataTestCanvas)
    FImageCount, FChanges: Integer;
    FLast: String;
    procedure DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect); override;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign); override;
    procedure Changed(Sender: TGuiControl);
  end;

procedure TProbe.DrawImage(ATexture: TGuiTexture; const ARect: TGuiRect);
begin
  Inc(FImageCount);
end;

procedure TProbe.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
begin
  FLast:=AText;
end;

procedure TProbe.Changed(Sender: TGuiControl);
begin
  Inc(FChanges);
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  Context: TGuiContext;
  Canvas: TProbe;
  Button: TGuiButton;
  Tip: TGuiRichToolTip;
  Status: TGuiStatusIndicator;
  Ref: TGuiControlRef;
  R: TGuiRect;
  I: Integer;
  procedure Send(AKind: TGuiEventKind);
  var E: TGuiEvent;
  begin
    E:=Default(TGuiEvent);
    E.Kind:=AKind;
    E.KeyCode:=27;
    E.Button:=gmbLeft;
    E.Position:=GuiPoint(292, 169);
    Context.ProcessEvent(E);
  end;
  function Shown: Boolean;
  begin
    Canvas.FImageCount:=0;
    Context.Paint(Canvas);
    Result:=Canvas.FImageCount > 0;
  end;
  procedure Enter;
  begin
    Context.ClearHover;
    Send(gekMouseMove);
  end;
begin
  Context:=TGuiContext.Create;
  Canvas:=TProbe.Create;
  Ref:=nil;
  try
    Context.Resize(300, 180);
    Button:=TGuiButton.Create;
    Button.Bounds:=GuiRect(200, 125, 100, 54);
    Button.Hint:='Fallback';
    Context.Root.Add(Button);
    Tip:=TGuiRichToolTip.Create;
    Tip.AttachTo(Button);
    Tip.Caption:='Render';
    Tip.Shortcut:='Ctrl+R';
    Tip.AddImage(GuiImageDrawable(Pointer(1), GuiRect(0, 0, 16, 16)), 16, 16, 'Preview');
    Tip.AddText('  Save render');
    Context.TooltipDelay:=High(Cardinal);
    Enter;
    Check(NOT Shown, 'Honour delay');
    Context.TooltipDelay:=0;
    Context.TooltipMaxWidth:=160;
    Check(Shown AND (Context.HoveredControl = Button), 'Rich hover wins over plain hint without stealing input');
    R:=Tip.LastBounds;
    Check((R.Width = 160) AND (R.Left >= 0) AND (R.Top >= 0) AND (R.Left + R.Width <= 300) AND
      (R.Top + R.Height <= 180), 'Viewport and width limits');
    Send(gekKeyDown);
    Check(NOT Shown, 'Escape dismisses');
    Enter;
    Check(Shown, 'Re-entry reopens');
    Send(gekMouseDown);
    Check(NOT Shown, 'Pointer capture suppresses tooltip');
    Send(gekMouseUp);
    Check(NOT Shown, 'Click does not immediately reopen');
    Enter;
    Context.ClearHover;
    Check(NOT Shown, 'Window leave dismisses');
    Enter;
    Button.Enabled:=False;
    Check(NOT Shown, 'Disabled owner');
    Button.Enabled:=True;
    Button.Bounds:=GuiRect(0, 0, 60, 36);
    Check(NOT Shown, 'Owner moved away');
    Button.Bounds:=GuiRect(200, 125, 100, 54);
    Enter;
    Tip.Enabled:=False;
    Check(NOT Shown AND (Canvas.FLast = 'Fallback'), 'Plain fallback');
    Tip.Enabled:=True;
    Context.TooltipsEnabled:=False;
    Check(NOT Shown, 'Global disable');
    Context.TooltipsEnabled:=True;
    Ref:=TGuiControlRef.Create(Tip);
    Button.Free;
    Check((Ref.Control = nil) AND NOT Shown, 'Owner frees hint');
    Status:=TGuiStatusIndicator.Create;
    Context.Root.Add(Status);
    Status.OnChange:=Canvas.Changed;
    for I:=0 to 4 do
    begin
      Status.State:=TGuiIndicatorState(I);
      Status.State:=TGuiIndicatorState(I);
      Status.Paint(Canvas);
      Check((Status.StateText <> '') AND (Canvas.FLast = Status.StateText), 'Readable label ' + IntToStr(I));
    end;
    Check(Canvas.FChanges = 4, 'Change event only on transition');
    for I:=0 to 2 do
    begin
      case I of
        0: GuiApplyTheme(Status, GuiDarkTheme);
        1: GuiApplyTheme(Status, GuiReactorTheme);
        2: GuiApplyTheme(Status, GuiStudioTheme);
      end;
      Status.Enabled:=I <> 1;
      Status.Arrange(GuiRect(0, 0, I * 60, 28));
      Status.Paint(Canvas);
      Check(Canvas.ClipDepth = 0, 'Theme and resize ' + IntToStr(I));
    end;
  finally
    Ref.Free;
    Context.Free;
    Canvas.Free;
  end;
end;

begin
  Run;
end.
