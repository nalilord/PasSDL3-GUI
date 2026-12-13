unit PasSDL3.GUI.Controls.Commands;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Search, PasSDL3.GUI.Controls.Lists;

type
  TGuiCommandEvent = procedure(Sender: TGuiControl; const AID: String) of object;

  TGuiCommandPalette = class(TGuiContainer)
  private type
    TCommand = record
      FID, FCaption, FShortcut, FKeywords: String;
      FEnabled: Boolean;
    end;
  private
    FCommands: array of TCommand;
    FMatches: TGuiIndexArray;
    FSearch: TGuiSearchEdit;
    FResults: TGuiListBox;
    FOnExecute: TGuiCommandEvent;
    FOnCancel: TGuiNotifyEvent;
    function GetCount: Integer;
    function GetMatchCount: Integer;
    function GetSelectedID: String;
    procedure QueryChanged(Sender: TGuiControl);
    function HandleKey(var AEvent: TGuiEvent): Boolean;
    procedure Rebuild;
    function GetEnabled(AIndex: Integer): Boolean;
    procedure SetEnabled(AIndex: Integer; AValue: Boolean);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddCommand(const AID, ACaption: String; const AShortcut: String = ''; const AKeywords: String = ''): Integer;
    procedure ClearCommands;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure StartSearch;
    function ExecuteSelected: Boolean;
    procedure Cancel;
    property Count: Integer read GetCount;
    property MatchCount: Integer read GetMatchCount;
    property SelectedID: String read GetSelectedID;
    property CommandEnabled[AIndex: Integer]: Boolean read GetEnabled write SetEnabled;
    property Search: TGuiSearchEdit read FSearch;
    property Results: TGuiListBox read FResults;
    property OnExecute: TGuiCommandEvent read FOnExecute write FOnExecute;
    property OnCancel: TGuiNotifyEvent read FOnCancel write FOnCancel;
  end;

implementation

uses SysUtils, StrUtils, Math;

type
  TCommandQuery = class(TGuiSearchEdit)
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

  TCommandList = class(TGuiListBox)
  private
    FRowDown: Integer;
  protected
    procedure PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function KeepCurrentFocusOnPointerDown: Boolean; override;
  end;

procedure TCommandQuery.HandleEvent(var AEvent: TGuiEvent);
begin
  if (AEvent.Kind = gekKeyDown) AND Enabled AND (CompositionText = '') AND Assigned(Parent) AND
    TGuiCommandPalette(Parent).HandleKey(AEvent) then Exit;
  inherited;
end;

function TCommandList.KeepCurrentFocusOnPointerDown: Boolean;
begin
  Result:=True;
end;

procedure TCommandList.HandleEvent(var AEvent: TGuiEvent);
var Row: Integer;
    Guard: TControlGuard;
begin
  if AEvent.Kind IN [gekCancel, gekMouseDown] then FRowDown:=-1;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then FRowDown:=ItemIndexAtPoint(AEvent.Position);
  BeginGuard(Guard);
  try
    inherited;
    if NOT Guard.Alive then Exit;
    if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) then
    begin
      Row:=FRowDown;
      FRowDown:=-1;
      if (Row >= 0) AND (Row = SelectedIndex) AND (Row = ItemIndexAtPoint(AEvent.Position)) then
      begin
        AEvent.Handled:=True;
        TGuiCommandPalette(Parent).ExecuteSelected;
      end;
    end;
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

procedure TCommandList.PaintItemContent(ACanvas: TGuiCanvas; AIndex: Integer; const ARect: TGuiRect);
var Palette: TGuiCommandPalette;
    Index: Integer;
    C: TGuiColor;
    W: TGuiFloat;
begin
  Palette:=TGuiCommandPalette(Parent);
  if AIndex >= Length(Palette.FMatches) then Exit;
  Index:=Palette.FMatches[AIndex];
  C:=Style.TextColor;
  if NOT Palette.CommandEnabled[Index] then C:=Style.DisabledTextColor;
  W:=Min(ARect.Width * 0.45, ACanvas.MeasureText(Palette.FCommands[Index].FShortcut).Width + 18);
  DrawControlText(ACanvas, Items[AIndex], GuiInflateRect(ARect, GuiBoxLTRB(10, 0, W + 6, 0)), C);
  DrawControlText(ACanvas, Palette.FCommands[Index].FShortcut, GuiInflateRect(ARect, GuiBoxLTRB(ARect.Width - W, 0, 10, 0)),
    GuiMixColor(C, Style.BackgroundColor, 0.28), ghtaRight);
end;

procedure TCommandList.PaintSelf(ACanvas: TGuiCanvas);
begin
  inherited;
  if Items.Count = 0 then DrawControlText(ACanvas, 'No matching commands', AbsoluteBounds, Style.DisabledTextColor, ghtaCenter);
end;

constructor TGuiCommandPalette.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 480, 320);
  FSearch:=TCommandQuery.Create;
  FSearch.Placeholder:='Search commands';
  FSearch.SearchDelay:=0;
  FSearch.OnSearch:=QueryChanged;
  Add(FSearch);
  FResults:=TCommandList.Create;
  TCommandList(FResults).FRowDown:=-1;
  FResults.TabStop:=False;
  FResults.CanFocus:=False;
  Add(FResults);
end;

procedure TGuiCommandPalette.Arrange(const ABounds: TGuiRect);
begin
  FSearch.FontName:=FontName;
  FResults.FontName:=FontName;
  FSearch.Bounds:=GuiRect(8, 8, Max(0, ABounds.Width - 16), 32);
  FResults.Bounds:=GuiRect(8, 46, Max(0, ABounds.Width - 16), Max(0, ABounds.Height - 54));
  inherited;
end;

procedure TGuiCommandPalette.PaintSelf(ACanvas: TGuiCanvas);
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
end;

function TGuiCommandPalette.GetCount: Integer;
begin
  Result:=Length(FCommands);
end;

function TGuiCommandPalette.GetMatchCount: Integer;
begin
  Result:=Length(FMatches);
end;

function TGuiCommandPalette.GetSelectedID: String;
var I: Integer;
begin
  I:=FResults.SelectedIndex;
  if (I >= 0) AND (I < MatchCount) then Result:=FCommands[FMatches[I]].FID else Result:='';
end;

function TGuiCommandPalette.AddCommand(const AID, ACaption, AShortcut, AKeywords: String): Integer;
var I: Integer;
begin
  if (Trim(AID) = '') OR (Trim(ACaption) = '') then raise EArgumentException.Create('A command needs an ID and caption');
  for I:=0 to Count - 1 do
    if SameText(FCommands[I].FID, AID) then raise EArgumentException.Create('Duplicate command ID');
  Result:=Count;
  SetLength(FCommands, Result + 1);
  FCommands[Result].FID:=AID;
  FCommands[Result].FCaption:=ACaption;
  FCommands[Result].FKeywords:=AKeywords;
  FCommands[Result].FShortcut:=AShortcut;
  FCommands[Result].FEnabled:=True;
  Rebuild;
end;

function TGuiCommandPalette.GetEnabled(AIndex: Integer): Boolean;
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise ERangeError.Create('Unknown command');
  Result:=FCommands[AIndex].FEnabled;
end;

procedure TGuiCommandPalette.SetEnabled(AIndex: Integer; AValue: Boolean);
begin
  if GetEnabled(AIndex) = AValue then Exit;
  FCommands[AIndex].FEnabled:=AValue;
  Rebuild;
end;

procedure TGuiCommandPalette.ClearCommands;
begin
  FCommands:=nil;
  Rebuild;
end;

procedure TGuiCommandPalette.QueryChanged(Sender: TGuiControl);
begin
  Rebuild;
end;

procedure TGuiCommandPalette.Rebuild;
var I, J, K, N, First: Integer;
    Query, Haystack: String;
    Found: Boolean;
begin
  Query:=Trim(FSearch.Text);
  First:=-1;
  N:=0;
  SetLength(FMatches, Count);
  FResults.Items.BeginUpdate;
  try
    FResults.Items.Clear;
    for I:=0 to Count - 1 do
    begin
      Haystack:=FCommands[I].FCaption + ' ' + FCommands[I].FKeywords + ' ' + FCommands[I].FShortcut;
      Found:=True;
      J:=1;
      while J <= Length(Query) do
      begin
        K:=J;
        while (J <= Length(Query)) AND (Query[J] <> ' ') do Inc(J);
        if (J > K) AND NOT ContainsText(Haystack, Copy(Query, K, J - K)) then
        begin
          Found:=False;
          Break;
        end;
        Inc(J);
      end;
      if NOT Found then Continue;
      FMatches[N]:=I;
      if (First < 0) AND FCommands[I].FEnabled then First:=N;
      FResults.Items.Add(FCommands[I].FCaption);
      Inc(N);
    end;
  finally
    SetLength(FMatches, N);
    FResults.Items.EndUpdate;
  end;
  FResults.ScrollY:=0;
  FResults.SelectedIndex:=First;
end;

procedure TGuiCommandPalette.StartSearch;
begin
  FSearch.LoadText('');
  Rebuild;
  if Assigned(Context) then Context.SetFocus(FSearch);
end;

function TGuiCommandPalette.HandleKey(var AEvent: TGuiEvent): Boolean;
var I, Step: Integer;
begin
  Result:=True;
  AEvent.Handled:=True;
  case AEvent.KeyCode of
    13: if NOT AEvent.KeyRepeat then ExecuteSelected;
    27: Cancel;
    $40000052, $40000051, $4000004B, $4000004E:
    begin
      if MatchCount = 0 then Exit;
      Step:=1;
      if (AEvent.KeyCode = $4000004B) OR (AEvent.KeyCode = $4000004E) then Step:=Max(1, Trunc(FResults.Bounds.Height / FResults.ItemHeight));
      if (AEvent.KeyCode = $40000052) OR (AEvent.KeyCode = $4000004B) then Step:=-Step;
      I:=EnsureRange(FResults.SelectedIndex + Step, 0, MatchCount - 1);
      while (I >= 0) AND (I < MatchCount) AND NOT CommandEnabled[FMatches[I]] do Inc(I, Sign(Step));
      if (I >= 0) AND (I < MatchCount) then FResults.SelectedIndex:=I;
    end;
  else
    Result:=False;
    AEvent.Handled:=False;
  end;
end;

function TGuiCommandPalette.ExecuteSelected: Boolean;
var I: Integer;
    ID: String;
    Handler: TGuiCommandEvent;
begin
  I:=FResults.SelectedIndex;
  Result:=(I >= 0) AND (I < MatchCount) AND CommandEnabled[FMatches[I]];
  if NOT Result then Exit;
  ID:=SelectedID;
  Handler:=FOnExecute;
  if Assigned(Context) AND (Context.ModalControl = Self) then Context.CloseModal(Self);
  if Assigned(Handler) then Handler(Self, ID);
end;

procedure TGuiCommandPalette.Cancel;
var Handler: TGuiNotifyEvent;
begin
  Handler:=FOnCancel;
  FSearch.LoadText('');
  Rebuild;
  if Assigned(Context) AND (Context.ModalControl = Self) then Context.CloseModal(Self);
  if Assigned(Handler) then Handler(Self);
end;

end.
