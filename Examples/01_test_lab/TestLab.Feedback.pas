unit TestLab.Feedback;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI;

type
  TFeedbackDemo = class(TGuiPanel)
  private
    FStatus: TGuiStatusIndicator;
    FButton: TGuiButton;
    FTip: TGuiRichToolTip;
    procedure Cycle(Sender: TGuiControl);
  public
    constructor CreateDemo(const AImage: TGuiDrawable);
    function Exercise(AContext: TGuiContext): Boolean;
    property Tip: TGuiRichToolTip read FTip;
  end;

implementation

constructor TFeedbackDemo.CreateDemo(const AImage: TGuiDrawable);
var
  I: Integer;
  Status: TGuiStatusIndicator;
  L: TGuiLabel;
begin
  inherited Create;
  Bounds:=GuiRect(18, 1160, 962, 168);
  L:=TGuiLabel.Create;
  Add(L);
  L.Bounds:=GuiRect(18, 10, 620, 30);
  L.Caption:='Delivery status';
  L.FontName:='inspector-heading';
  for I:=0 to 4 do
  begin
    Status:=TGuiStatusIndicator.Create;
    Add(Status);
    Status.Bounds:=GuiRect(18 + I * 184, 50, 176, 30);
    Status.State:=TGuiIndicatorState(I);
  end;
  FButton:=TGuiButton.Create;
  Add(FButton);
  FButton.Bounds:=GuiRect(18, 106, 214, 36);
  FButton.Caption:='Cycle preview status';
  FButton.OnClick:=Cycle;
  FTip:=TGuiRichToolTip.Create;
  FTip.AttachTo(FButton);
  FTip.Caption:='Delivery preview';
  FTip.TitleFont:='inspector-heading';
  FTip.Shortcut:='Enter';
  FTip.AddImage(AImage, 276, 115, 'Frame');
  FTip.AddText(#10 + 'Press ');
  FTip.AddSpan('Enter', 'inspector-heading', GuiColor(92, 207, 183));
  FTip.AddText(' to try the next state.');
  FStatus:=TGuiStatusIndicator.Create;
  Add(FStatus);
  FStatus.State:=gisReady;
  FStatus.Caption:='Preview output';
  FStatus.Bounds:=GuiRect(260, 108, 304, 30);
  L:=TGuiLabel.Create;
  Add(L);
  L.StyleClass:='Muted';
  L.Caption:='Hover over the button for illustrated help.';
  L.Bounds:=GuiRect(580, 108, 365, 30);
end;

procedure TFeedbackDemo.Cycle(Sender: TGuiControl);
begin
  FStatus.State:=TGuiIndicatorState((Ord(FStatus.State) + 1) MOD 5);
end;

function TFeedbackDemo.Exercise(AContext: TGuiContext): Boolean;
var E: TGuiEvent;
    R: TGuiRect;
begin
  FStatus.State:=gisReady;
  FButton.PerformClick;
  R:=FButton.AbsoluteBounds;
  E:=Default(TGuiEvent);
  E.Kind:=gekMouseMove;
  E.Position:=GuiPoint(R.Left + R.Width / 2, R.Top + 16);
  AContext.ProcessEvent(E);
  Result:=(FStatus.State = gisBusy) AND (AContext.HoveredControl = FButton);
end;

end.
