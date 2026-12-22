unit PasSDL3.GUI.Controls.Forms;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

{ The root of a form. It says what its window should look like, and
  TGuiAppWindow.UseForm carries that out. Without a window it is a panel. }

interface

uses
  PasSDL3.GUI.Core, PasSDL3.GUI.Controls.Containers, PasSDL3.GUI.Controls.Dialogs;

type
  { Sizeable has edges to drag. Single and Dialog keep their size, and Dialog has no
    icon. ToolWindow has a small title and stays out of the task bar. None has no frame. }
  TGuiFormBorderStyle = (gfbSizeable, gfbSingle, gfbDialog, gfbToolWindow, gfbNone);
  TGuiFormPosition = (gfpCenter, gfpDefault);
  { Application keeps the frame that the window was created with. }
  TGuiFormFrame = (gffApplication, gffNative, gffIntegrated, gffCustom);

  TGuiForm = class(TGuiPanel)
  private
    FBorderStyle: TGuiFormBorderStyle;
    FBorderIcons: TGuiDialogButtons;
    FPosition: TGuiFormPosition;
    FFrame: TGuiFormFrame;
    FWindowState: TGuiDialogState;
    FStayOnTop: Boolean;
  public
    constructor Create; override;
    property BorderStyle: TGuiFormBorderStyle read FBorderStyle write FBorderStyle;
    { The buttons in the title. A dialog and a tool window only show Close. }
    property BorderIcons: TGuiDialogButtons read FBorderIcons write FBorderIcons;
    property Position: TGuiFormPosition read FPosition write FPosition;
    property Frame: TGuiFormFrame read FFrame write FFrame;
    property WindowState: TGuiDialogState read FWindowState write FWindowState;
    property StayOnTop: Boolean read FStayOnTop write FStayOnTop;
  end;

implementation

constructor TGuiForm.Create;
begin
  inherited;
  FBorderIcons:=[gdbMinimize, gdbMaximize, gdbClose];
end;

end.
