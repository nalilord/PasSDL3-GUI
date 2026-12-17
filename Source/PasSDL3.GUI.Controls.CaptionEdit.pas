unit PasSDL3.GUI.Controls.CaptionEdit;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Controls.Text;

type
  TGuiCanRenameEvent = function(Sender: TGuiControl; AIndex: Integer): Boolean of object;
  TGuiValidateRenameEvent = function(Sender: TGuiControl; AIndex: Integer; const ACaption: String): Boolean of object;
  TGuiRenameEvent = procedure(Sender: TGuiControl; AIndex: Integer; const AOldCaption, ANewCaption: String) of object;

  { Only the primary string belongs to the editor. Each view supplies the
    caption rectangle and knows how to update its own storage. }
  TGuiCaptionList = class abstract(TGuiControl)
  private
    FEditor: TGuiEdit;
    FEditable, FFinishing: Boolean;
    FEditingIndex: Integer;
    FOriginal: String;
    FOnCanRename: TGuiCanRenameEvent;
    FOnValidateRename: TGuiValidateRenameEvent;
    FOnRename: TGuiRenameEvent;
    procedure SetEditable(AValue: Boolean);
    function GetEditing: Boolean;
    function GetEditingIndex: Integer;
    procedure HideEditor(ARestoreFocus: Boolean);
    function FinishEdit(ARestoreFocus: Boolean): Boolean;
  protected
    function CaptionIndex: Integer; virtual; abstract;
    function CanEditCaption(AIndex: Integer): Boolean; virtual; abstract;
    procedure RevealCaption(AIndex: Integer); virtual; abstract;
    function CaptionBounds(AIndex: Integer): TGuiRect; virtual; abstract;
    function ReadCaption(AIndex: Integer): String; virtual; abstract;
    procedure WriteCaption(AIndex: Integer; const AValue: String); virtual; abstract;
    procedure PlaceEditor;
    function IsEditingItem(AIndex: Integer): Boolean;
    function RowEditorBounds(const AView: TGuiRect; ATop, AHeight: TGuiFloat): TGuiRect;
  public
    procedure Remove(AControl: TGuiControl); override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function BeginEdit: Boolean; overload;
    function BeginEdit(AIndex: Integer): Boolean; overload;
    function CommitEdit: Boolean;
    procedure CancelEdit;
    property Editable: Boolean read FEditable write SetEditable;
    property Editing: Boolean read GetEditing;
    property EditingIndex: Integer read GetEditingIndex;
    property Editor: TGuiEdit read FEditor;
    property OnCanRename: TGuiCanRenameEvent read FOnCanRename write FOnCanRename;
    property OnValidateRename: TGuiValidateRenameEvent read FOnValidateRename write FOnValidateRename;
    property OnRename: TGuiRenameEvent read FOnRename write FOnRename;
  end;

implementation

type
  TCaptionEditor = class(TGuiEdit)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
  end;

procedure TCaptionEditor.DetachedFromContext;
begin
  Visible:=False;
  inherited;
end;

procedure TCaptionEditor.HandleEvent(var AEvent: TGuiEvent);
var List: TGuiCaptionList;
begin
  if Visible AND (Parent IS TGuiCaptionList) then
  begin
    List:=TGuiCaptionList(Parent);
    if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') AND
      ((AEvent.KeyCode = 13) OR (AEvent.KeyCode = 27) OR (AEvent.KeyCode = $40000058)) then
    begin
      AEvent.Handled:=True;
      if AEvent.KeyCode = 27 then List.CancelEdit else List.CommitEdit;
      Exit;
    end;
    if AEvent.Kind = gekCancel then List.HideEditor(False);
    if AEvent.Kind = gekBlur then
    begin
      inherited;
      List.FinishEdit(False);
      Exit;
    end;
  end;
  inherited;
end;

procedure TGuiCaptionList.Remove(AControl: TGuiControl);
begin
  if AControl = FEditor then FEditor:=nil;
  inherited;
end;

procedure TGuiCaptionList.SetEditable(AValue: Boolean);
begin
  FEditable:=AValue;
  if NOT AValue then CancelEdit;
end;

function TGuiCaptionList.GetEditing: Boolean;
begin
  Result:=Assigned(FEditor) AND FEditor.Visible;
end;

function TGuiCaptionList.GetEditingIndex: Integer;
begin
  if Editing then Result:=FEditingIndex else Result:=-1;
end;

function TGuiCaptionList.IsEditingItem(AIndex: Integer): Boolean;
begin
  Result:=(AIndex = FEditingIndex) AND Editing;
end;

function TGuiCaptionList.RowEditorBounds(const AView: TGuiRect; ATop, AHeight: TGuiFloat): TGuiRect;
var H: TGuiFloat;
begin
  H:=Min(28, AHeight - 2);
  Result:=GuiRect(AView.Left + 2, ATop + Floor((AHeight - H) / 2), AView.Width - 4, H);
  if (Result.Top < AView.Top) OR (Result.Top + H > AView.Top + AView.Height) then Result.Width:=0;
end;

procedure TGuiCaptionList.PlaceEditor;
var R, B: TGuiRect;
begin
  if NOT Editing then Exit;
  if NOT Enabled OR NOT CanEditCaption(FEditingIndex) OR (ReadCaption(FEditingIndex) <> FOriginal) then
  begin
    CancelEdit;
    Exit;
  end;
  R:=CaptionBounds(FEditingIndex);
  B:=AbsoluteBounds;
  if (R.Width < 16) OR (R.Height < 12) OR (R.Top < B.Top) OR (R.Top + R.Height > B.Top + B.Height) then
  begin
    CancelEdit;
    Exit;
  end;
  FEditor.FontName:=FontName;
  FEditor.Padding:=GuiBoxLTRB(4, 1, 4, 1);
  FEditor.Bounds:=GuiRect(R.Left - B.Left, R.Top - B.Top, R.Width, R.Height);
end;

procedure TGuiCaptionList.Arrange(const ABounds: TGuiRect);
begin
  inherited;
  PlaceEditor;
end;

procedure TGuiCaptionList.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = $4000003B) AND (AEvent.Modifiers = []) AND
    NOT AEvent.Handled AND Editable AND Enabled AND NOT Pressed then
  begin
    AEvent.Handled:=True;
    if NOT AEvent.KeyRepeat then BeginEdit;
    Exit;
  end;
  if AEvent.Kind = gekCancel then HideEditor(False);
  inherited;
end;

function TGuiCaptionList.BeginEdit: Boolean;
begin
  Result:=BeginEdit(CaptionIndex);
end;

function TGuiCaptionList.BeginEdit(AIndex: Integer): Boolean;
var Guard: TControlGuard;
    S: TGuiStyle;
begin
  Result:=False;
  if NOT Editable OR NOT Enabled OR NOT Visible OR FFinishing OR NOT CanEditCaption(AIndex) then Exit;
  if IsEditingItem(AIndex) then Exit(True);
  BeginGuard(Guard);
  try
    if Editing AND NOT CommitEdit then Exit;
    if NOT Guard.Alive OR NOT CanEditCaption(AIndex) then Exit;
    if Assigned(FOnCanRename) AND NOT FOnCanRename(Self, AIndex) then Exit;
    if NOT Guard.Alive OR NOT Editable OR NOT CanEditCaption(AIndex) then Exit;
    RevealCaption(AIndex);
    if NOT Guard.Alive OR NOT Editable OR (CaptionIndex <> AIndex) OR NOT CanEditCaption(AIndex) then Exit;
    if NOT Assigned(FEditor) then
    begin
      FEditor:=TCaptionEditor.Create;
      FEditor.Visible:=False;
      S:=Style;
      S.Background:=GuiColorDrawable(Style.BackgroundColor);
      S.HoverBackground:=S.Background;
      S.CornerRadius:=Min(3, S.CornerRadius);
      S.BorderWidth:=1;
      S.BorderColor:=Style.FocusedBorderColor;
      FEditor.Style:=S;
      FEditor.TextOffset:=TextOffset;
      Add(FEditor);
    end;
    FEditingIndex:=AIndex;
    FOriginal:=ReadCaption(AIndex);
    FEditor.LoadText(FOriginal);
    FEditor.SelectAll;
    FEditor.Visible:=True;
    PlaceEditor;
    if NOT Guard.Alive OR NOT Editing then Exit;
    if Assigned(Context) AND NOT Context.SetFocus(FEditor) then
    begin
      if Guard.Alive then HideEditor(False);
      Exit;
    end;
    Result:=Guard.Alive AND Editing;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiCaptionList.HideEditor(ARestoreFocus: Boolean);
begin
  if NOT Editing then Exit;
  FEditor.Visible:=False;
  FOriginal:='';
  if ARestoreFocus AND FEditor.Focused AND Assigned(Context) then Context.SetFocus(Self);
end;

function TGuiCaptionList.FinishEdit(ARestoreFocus: Boolean): Boolean;
var Guard: TControlGuard;
    OldValue, Value: String;
    Index: Integer;
begin
  Result:=False;
  if NOT Editing OR FFinishing then Exit;
  BeginGuard(Guard);
  FFinishing:=True;
  try
    Index:=FEditingIndex;
    OldValue:=FOriginal;
    Value:=FEditor.Text;
    if NOT Enabled OR NOT Visible OR NOT CanEditCaption(Index) OR (ReadCaption(Index) <> OldValue) then
    begin
      HideEditor(ARestoreFocus);
      Exit;
    end;
    if (Value <> OldValue) AND Assigned(FOnValidateRename) AND NOT FOnValidateRename(Self, Index, Value) then
    begin
      if Guard.Alive AND Editing then
        if ARestoreFocus then FEditor.SelectAll else HideEditor(False);
      Exit;
    end;
    if NOT Guard.Alive OR NOT Editing then Exit;
    HideEditor(ARestoreFocus);
    if NOT Guard.Alive OR NOT Editable OR (CaptionIndex <> Index) OR
      NOT CanEditCaption(Index) OR (ReadCaption(Index) <> OldValue) then Exit;
    if Value <> OldValue then
    begin
      WriteCaption(Index, Value);
      if Guard.Alive AND Assigned(FOnRename) then FOnRename(Self, Index, OldValue, Value);
    end;
    Result:=True;
  finally
    if Guard.Alive then
    begin
      FFinishing:=False;
      EndGuard(Guard);
    end;
  end;
end;

function TGuiCaptionList.CommitEdit: Boolean;
begin
  Result:=FinishEdit(True);
end;

procedure TGuiCaptionList.CancelEdit;
begin
  HideEditor(True);
end;

end.
