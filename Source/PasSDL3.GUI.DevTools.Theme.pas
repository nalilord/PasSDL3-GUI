unit PasSDL3.GUI.DevTools.Theme;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Core, PasSDL3.GUI.Theme, PasSDL3.GUI.History;

type
  { Preview only the supplied subtree. The caller owns its content and fonts. }
  TGuiThemeDesigner = class
  private
    FPreview: TGuiControlRef;
    FOriginal, FCurrent: TGuiTheme;
    FComparing: Boolean;
    FHistory: TGuiUndoHistory;
    procedure Apply(const ATheme: TGuiTheme);
    procedure SetComparing(AValue: Boolean);
    function GetPreview: TGuiControl;
  public
    procedure Refresh;
    constructor Create(APreview: TGuiControl; const ATheme: TGuiTheme);
    destructor Destroy; override;
    procedure Edit(const ATheme: TGuiTheme; const ACaption: String = 'Change theme');
    procedure Revert;
    procedure Load(const AFileName: String);
    procedure Save(const AFileName: String);
    property Preview: TGuiControl read GetPreview;
    property Original: TGuiTheme read FOriginal;
    property Current: TGuiTheme read FCurrent;
    property Comparing: Boolean read FComparing write SetComparing;
    property History: TGuiUndoHistory read FHistory;
  end;

implementation

uses
  PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Controls.Dialogs;

type
  TThemeChange = class(TGuiUndoCommand)
  private
    FDesigner: TGuiThemeDesigner;
    FBefore, FAfter: TGuiTheme;
  public
    constructor Create(ADesigner: TGuiThemeDesigner; const ACaption: String; const ABefore, AAfter: TGuiTheme);
    procedure Undo; override;
    procedure Redo; override;
  end;

constructor TThemeChange.Create(ADesigner: TGuiThemeDesigner; const ACaption: String; const ABefore, AAfter: TGuiTheme);
begin
  inherited Create(ACaption);
  FDesigner:=ADesigner;
  FBefore:=ABefore;
  FAfter:=AAfter;
end;

procedure TThemeChange.Undo;
begin
  FDesigner.Apply(FBefore);
end;

procedure TThemeChange.Redo;
begin
  FDesigner.Apply(FAfter);
end;

constructor TGuiThemeDesigner.Create(APreview: TGuiControl; const ATheme: TGuiTheme);
begin
  inherited Create;
  FPreview:=TGuiControlRef.Create(APreview);
  FHistory:=TGuiUndoHistory.Create;
  FOriginal:=ATheme;
  Apply(ATheme);
end;

destructor TGuiThemeDesigner.Destroy;
begin
  FHistory.Free;
  FPreview.Free;
  inherited;
end;

function TGuiThemeDesigner.GetPreview: TGuiControl;
begin
  Result:=FPreview.Control;
end;

procedure TGuiThemeDesigner.Refresh;
var
  Control: TGuiControl;
begin
  Control:=Preview;
  if NOT Assigned(Control) then Exit;
  if Comparing then GuiApplyTheme(Control, FOriginal) else GuiApplyTheme(Control, FCurrent);
  Control.InvalidateLayout;
  while Assigned(Control) do
  begin
    if Control IS TGuiDialog then TGuiDialog(Control).InvalidateDesktop;
    Control:=Control.Parent;
  end;
end;

procedure TGuiThemeDesigner.SetComparing(AValue: Boolean);
begin
  if FComparing = AValue then Exit;
  FComparing:=AValue;
  Refresh;
end;

procedure TGuiThemeDesigner.Apply(const ATheme: TGuiTheme);
begin
  FComparing:=False;
  FCurrent:=ATheme;
  Refresh;
end;

procedure TGuiThemeDesigner.Edit(const ATheme: TGuiTheme; const ACaption: String);
var
  Before: TGuiTheme;
begin
  Before:=FCurrent;
  Apply(ATheme);
  FHistory.RecordApplied(TThemeChange.Create(Self, ACaption, Before, FCurrent));
end;

procedure TGuiThemeDesigner.Revert;
begin
  Edit(FOriginal, 'Restore original theme');
end;

procedure TGuiThemeDesigner.Load(const AFileName: String);
begin
  if NOT FileExists(AFileName) then raise EInOutError.Create('Missing theme file ' + AFileName);
  Edit(GuiLoadThemeFromIni(AFileName, FCurrent), 'Import theme');
end;

procedure TGuiThemeDesigner.Save(const AFileName: String);
begin
  GuiSaveThemeToIni(AFileName, FCurrent);
end;

end.
