program DialogsCompatibilityTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}
{$APPTYPE CONSOLE}

uses
  PasSDL3.GUI.Controls,
  PasSDL3.GUI.Controls.Dialogs,
  PasSDL3.GUI.Types;

procedure TestDialogFooter;
var
  Context: TGuiContext;
  D: TGuiDialog;
  Save, Discard, Cancel: TGuiButton;

  procedure Check(ACondition: Boolean; const AMessage: String);
  begin
    if ACondition then Exit;
    WriteLn('FAIL: ', AMessage);
    Halt(6);
  end;

  procedure Show(AWidth: Integer);
  begin
    D.Bounds:=GuiRect(30, 20, AWidth, 240);
    D.ModalResult:=gmrNone;
    Context.ShowModal(D);
    D.Activate;
    Context.UpdateLayout;
  end;

  procedure Send(AKind: TGuiEventKind; AKey: Integer; const APoint: TGuiPoint);
  var Event: TGuiEvent;
  begin
    Event:=Default(TGuiEvent);
    Event.Kind:=AKind;
    Event.Button:=gmbLeft;
    Event.Position:=APoint;
    Event.KeyCode:=AKey;
    Context.ProcessEvent(Event);
  end;

  procedure Click(AButton: TGuiButton; AResult: TGuiModalResult);
  var R: TGuiRect;
      P: TGuiPoint;
  begin
    R:=AButton.AbsoluteBounds;
    P:=GuiPoint(R.Left + R.Width - 2, R.Top + R.Height / 2);
    Check(D.HitTest(P) = AButton, 'Button edge is unreachable');
    Send(gekMouseDown, 0, P);
    Send(gekMouseUp, 0, P);
    Check((D.ModalResult = AResult) AND (Context.ModalControl = nil), 'Incorrect button result');
  end;

begin
  Context:=TGuiContext.Create;
  try
    Context.Resize(800, 480);
    D:=TGuiDialog.Create;
    D.WindowMode:=gdwmMovable;
    Save:=D.AddButton('Save', True, gmrOk);
    Discard:=D.AddButton('Discard', False, gmrNo);
    Cancel:=D.AddButton('Cancel', False, gmrCancel);
    Show(600);
    Check((D.ButtonCount = 3) AND (D.ButtonPanel.Bounds.Width = 328) AND
      (Cancel.AbsoluteBounds.Left + Cancel.Bounds.Width = 30 + 600 - D.Padding.Right), 'Right-aligned three-button row');
    Click(Cancel, gmrCancel);
    Show(260);
    Check((Cancel.Bounds.Top > Discard.Bounds.Top) AND (Save.Bounds.Top = Discard.Bounds.Top) AND
      (D.ClientPanel.Bounds.Top + D.ClientPanel.Bounds.Height < D.ButtonPanel.Bounds.Top), 'Narrow dialog wraps above the client boundary');
    Click(Cancel, gmrCancel);
    Show(600);
    Check((Cancel.Bounds.Top = Save.Bounds.Top) AND (D.ClientPanel.Bounds.Height = 136), 'Resize restores single row and client height');
    Click(Discard, gmrNo);
    Discard.MinWidth:=150;
    Discard.Margin:=GuiBoxLTRB(4, 0, 6, 0);
    D.ButtonPanel.Spacing:=12;
    D.ButtonPanel.Padding:=GuiBox(2);
    Show(600);
    Check(D.ButtonPanel.Bounds.Width = 396, 'Custom widths, padding, margins and spacing');
    Click(Save, gmrOk);
    Discard.Visible:=False;
    Show(600);
    Check((D.ButtonPanel.Bounds.Width = 224) AND (Cancel.Bounds.Left = 118), 'Hidden button left a gap');
    Discard.Visible:=True;
    Context.UpdateLayout;
    Send(gekKeyDown, 13, GuiPoint(0, 0));
    Check((D.ModalResult = gmrOk) AND (Context.ModalControl = nil), 'Enter should activate the default button');
    Show(600);
    Context.SetFocus(Discard);
    Send(gekKeyDown, 27, GuiPoint(0, 0));
    Check((D.ModalResult = gmrCancel) AND (Context.ModalControl = nil), 'Escape should cancel from a focused button');
  finally
    Context.Free;
  end;
end;

var
  CoreControl: PasSDL3.GUI.Controls.TGuiControl;
  Dialog: PasSDL3.GUI.Controls.Dialogs.TGuiDialog;
  Overlay: PasSDL3.GUI.Controls.Dialogs.TGuiModalOverlay;
  ModalResult: PasSDL3.GUI.Controls.TGuiModalResult;
  WindowMode: PasSDL3.GUI.Controls.TGuiDialogWindowMode;
  Buttons: PasSDL3.GUI.Controls.TGuiDialogButtons;
  WindowState: PasSDL3.GUI.Controls.TGuiDialogState;
  ActionButton: PasSDL3.GUI.Controls.TGuiButton;

begin
  Dialog:=PasSDL3.GUI.Controls.Dialogs.TGuiDialog.Create;
  Overlay:=PasSDL3.GUI.Controls.Dialogs.TGuiModalOverlay.Create;
  try
    CoreControl:=Dialog;
    CoreControl:=Overlay;
    ModalResult:=PasSDL3.GUI.Controls.gmrCustom;
    WindowMode:=PasSDL3.GUI.Controls.gdwmResizable;
    Buttons:=[PasSDL3.GUI.Controls.gdbMinimize, PasSDL3.GUI.Controls.gdbMaximize,
      PasSDL3.GUI.Controls.gdbClose];
    WindowState:=PasSDL3.GUI.Controls.gdsMaximized;
    if (CoreControl <> Overlay) OR (Ord(ModalResult) <> 6) OR
      (Ord(WindowMode) <> 3) OR (Buttons = []) OR (Ord(WindowState) <> 2) then
      Halt(1);
    Dialog.Padding:=GuiBoxLTRB(18, 56, 18, 18);
    Dialog.Arrange(GuiRect(0, 0, 500, 300));
    ActionButton:=PasSDL3.GUI.Controls.TGuiButton.Create;
    ActionButton.Bounds:=GuiRect(400, 194, 60, 32);
    Dialog.ClientPanel.Add(ActionButton);
    if Dialog.ButtonPanel.Visible then
      Halt(4);
    if Dialog.HitTest(GuiPoint(430, 260)) <> ActionButton then
      Halt(2);
    Dialog.AddButton('OK');
    if NOT Dialog.ButtonPanel.Visible then
      Halt(5);
    if Dialog.HitTest(GuiPoint(430, 260)) = ActionButton then
      Halt(3);
  finally
    Overlay.Free;
    Dialog.Free;
  end;
  TestDialogFooter;
  WriteLn('PASS: dialog button layout, pointer and keyboard results');
  WriteLn('PASS: aggregate dialog compatibility aliases preserve exact type identity');
end.
