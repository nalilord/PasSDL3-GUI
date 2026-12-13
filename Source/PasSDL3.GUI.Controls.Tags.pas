unit PasSDL3.GUI.Controls.Tags;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Search;

type
  TGuiTagEdit = class(TGuiSearchEdit)
  private type
    TTagItem = record
      FText: String;
      FColor: TGuiColor;
      FWidth: TGuiFloat;
    end;
  private
    FTags: array of TTagItem;
    FSelected, FFirst: Integer;
    FDefaultColor: TGuiColor;
    FOnTagsChanged: TGuiNotifyEvent;
    function GetCount: Integer;
    function GetTag(AIndex: Integer): String;
    function GetColor(AIndex: Integer): TGuiColor;
    procedure SetColor(AIndex: Integer; const AColor: TGuiColor);
    procedure SetSelected(AIndex: Integer);
    procedure CheckIndex(AIndex: Integer);
    function Available: TGuiFloat;
    function ChipWidth(AIndex: Integer): TGuiFloat;
    procedure Reveal;
    procedure Changed;
  protected
    function TextRect: TGuiRect; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
    procedure SubmitSearch; override;
    procedure DoChange; override;
  public
    constructor Create; override;
    function AddTag(const AText: String): Integer; overload;
    function AddTag(const AText: String; const AColor: TGuiColor): Integer; overload;
    procedure RemoveTag(AIndex: Integer);
    procedure ClearTags;
    function TagRect(AIndex: Integer): TGuiRect;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Count: Integer read GetCount;
    property Tags[AIndex: Integer]: String read GetTag;
    property TagColors[AIndex: Integer]: TGuiColor read GetColor write SetColor;
    property DefaultColor: TGuiColor read FDefaultColor write FDefaultColor;
    property SelectedIndex: Integer read FSelected write SetSelected;
    property OnTagsChanged: TGuiNotifyEvent read FOnTagsChanged write FOnTagsChanged;
  end;

implementation

uses SysUtils, Math;

constructor TGuiTagEdit.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 420, 36);
  Placeholder:='Add a tag';
  FDefaultColor:=GuiColor(85, 173, 233);
  FSelected:=-1;
end;

function TGuiTagEdit.GetCount: Integer;
begin
  Result:=Length(FTags);
end;

procedure TGuiTagEdit.CheckIndex(AIndex: Integer);
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise ERangeError.Create('Invalid tag index');
end;

function TGuiTagEdit.GetTag(AIndex: Integer): String;
begin
  CheckIndex(AIndex);
  Result:=FTags[AIndex].FText;
end;

function TGuiTagEdit.GetColor(AIndex: Integer): TGuiColor;
begin
  CheckIndex(AIndex);
  Result:=FTags[AIndex].FColor;
end;

procedure TGuiTagEdit.SetColor(AIndex: Integer; const AColor: TGuiColor);
begin
  CheckIndex(AIndex);
  FTags[AIndex].FColor:=AColor;
  Changed;
end;

procedure TGuiTagEdit.Changed;
begin
  Reveal;
  if Assigned(FOnTagsChanged) then FOnTagsChanged(Self);
end;

procedure TGuiTagEdit.SetSelected(AIndex: Integer);
begin
  if AIndex <> -1 then CheckIndex(AIndex);
  FSelected:=AIndex;
  Reveal;
end;

function TGuiTagEdit.AddTag(const AText: String): Integer;
begin
  Result:=AddTag(AText, FDefaultColor);
end;

function TGuiTagEdit.AddTag(const AText: String; const AColor: TGuiColor): Integer;
var I: Integer;
    S: String;
begin
  Result:=-1;
  S:=Trim(AText);
  if S = '' then Exit;
  for I:=0 to Count - 1 do
    if SameText(S, FTags[I].FText) then Exit;
  Result:=Count;
  SetLength(FTags, Result + 1);
  FTags[Result].FText:=S;
  FTags[Result].FColor:=AColor;
  FTags[Result].FWidth:=Length(S) * 8 + 30;
  FSelected:=-1;
  Changed;
end;

procedure TGuiTagEdit.RemoveTag(AIndex: Integer);
var I: Integer;
begin
  CheckIndex(AIndex);
  for I:=AIndex to Count - 2 do FTags[I]:=FTags[I + 1];
  SetLength(FTags, Count - 1);
  if FSelected > AIndex then Dec(FSelected);
  if FSelected >= Count then FSelected:=-1;
  Changed;
end;

procedure TGuiTagEdit.ClearTags;
begin
  if Count = 0 then Exit;
  FTags:=nil;
  FSelected:=-1;
  Changed;
end;

procedure TGuiTagEdit.SubmitSearch;
var S: String;
    Guard: TControlGuard;
begin
  if ReadOnly OR NOT Enabled then Exit;
  S:=Trim(Text);
  ClosePopup;
  if S = '' then Exit;
  LoadText('');
  BeginGuard(Guard);
  try
    AddTag(S);
    if Guard.Alive AND Assigned(OnSubmit) then OnSubmit(Self);
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TGuiTagEdit.DoChange;
begin
  SetSelected(-1);
  inherited;
end;

function TGuiTagEdit.Available: TGuiFloat;
begin
  Result:=Max(0, Bounds.Width - 134);
end;

function TGuiTagEdit.ChipWidth(AIndex: Integer): TGuiFloat;
begin
  Result:=Min(Available, FTags[AIndex].FWidth);
end;

procedure TGuiTagEdit.Reveal;
var I: Integer;
    Used: TGuiFloat;
begin
  FFirst:=Count;
  if Available < 36 then Exit;
  I:=FSelected;
  if I < 0 then I:=Count - 1;
  Used:=0;
  while (I >= 0) AND (Used + ChipWidth(I) <= Available) do
  begin
    Used:=Used + ChipWidth(I) + 5;
    FFirst:=I;
    Dec(I);
  end;
end;

function TGuiTagEdit.TagRect(AIndex: Integer): TGuiRect;
var I: Integer;
    X, W: TGuiFloat;
begin
  CheckIndex(AIndex);
  Result:=GuiRect(0, 0, 0, 0);
  if AIndex < FFirst then Exit;
  X:=0;
  for I:=FFirst to AIndex - 1 do X:=X + ChipWidth(I) + 5;
  W:=ChipWidth(AIndex);
  if X + W > Available then Exit;
  Result:=GuiRect(AbsoluteBounds.Left + 28 + X, AbsoluteBounds.Top + 5, W, Max(0, Bounds.Height - 10));
end;

function TGuiTagEdit.TextRect: TGuiRect;
var I: Integer;
    R: TGuiRect;
    Right: TGuiFloat;
begin
  Result:=inherited;
  Right:=Result.Left + Result.Width;
  for I:=FFirst to Count - 1 do
  begin
    R:=TagRect(I);
    if R.Width = 0 then Break;
    Result.Left:=R.Left + R.Width + 6;
  end;
  Result.Width:=Max(0, Right - Result.Left);
end;

procedure TGuiTagEdit.PaintSelf(ACanvas: TGuiCanvas);
var I: Integer;
    R: TGuiRect;
    X, Y: TGuiFloat;
    C: TGuiColor;
begin
  for I:=0 to Count - 1 do FTags[I].FWidth:=ACanvas.MeasureText(FTags[I].FText).Width + 32;
  Reveal;
  inherited;
  for I:=FFirst to Count - 1 do
  begin
    R:=TagRect(I);
    if R.Width = 0 then Break;
    C:=FTags[I].FColor;
    if NOT Enabled then C:=Style.DisabledTextColor;
    ACanvas.FillRoundedRect(R, 5, GuiMixColor(Style.BackgroundColor, C, 0.22));
    if I = FSelected then ACanvas.DrawRoundedBorder(R, 5, 1, C);
    DrawControlText(ACanvas, FTags[I].FText, GuiInflateRect(R, GuiBoxLTRB(8, 0, 20, 0)), GuiMixColor(Style.TextColor, C, 0.5));
    if NOT ReadOnly then
    begin
      X:=R.Left + R.Width - 11;
      Y:=R.Top + R.Height / 2;
      ACanvas.DrawLine(GuiPoint(X - 3, Y - 3), GuiPoint(X + 3, Y + 3), 1.3, C);
      ACanvas.DrawLine(GuiPoint(X - 3, Y + 3), GuiPoint(X + 3, Y - 3), 1.3, C);
    end;
  end;
end;

procedure TGuiTagEdit.HandleEvent(var AEvent: TGuiEvent);
var I: Integer;
    R: TGuiRect;
begin
  if Enabled AND (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    for I:=FFirst to Count - 1 do
    begin
      R:=TagRect(I);
      if R.Width = 0 then Break;
      if GuiRectContains(R, AEvent.Position) then
      begin
        ClosePopup;
        AEvent.Handled:=True;
        if NOT ReadOnly AND (AEvent.Position.X >= R.Left + R.Width - 20) then RemoveTag(I)
        else SetSelected(I);
        Exit;
      end;
    end;
    SetSelected(-1);
  end;
  if Enabled AND (AEvent.Kind = gekKeyDown) AND (CompositionText = '') AND (Text = '') AND (Count > 0) then
  begin
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      $40000050: if FSelected < 0 then SetSelected(Count - 1) else SetSelected(Max(0, FSelected - 1));
      $4000004F: if FSelected >= Count - 1 then SetSelected(-1) else if FSelected >= 0 then SetSelected(FSelected + 1);
      27: SetSelected(-1);
      8, 127:
        if NOT ReadOnly then
        begin
          if FSelected >= 0 then RemoveTag(FSelected)
          else if AEvent.KeyCode = 8 then SetSelected(Count - 1);
        end;
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

end.
