unit PasSDL3.GUI.Controls.Console;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Data, PasSDL3.GUI.Controls.Lists, PasSDL3.GUI.Controls.Text;

type
  TGuiLogLevel = (gllDebug, gllInfo, gllWarning, gllError);
  TGuiConsoleEvent = procedure(Sender: TGuiControl; const ACommand: String) of object;

  TGuiLogView = class(TGuiContainer)
  private type
    TEntry = record
      FLevel: TGuiLogLevel;
      FText: String;
      FSerial: Int64;
    end;
    TEntries = array of TEntry;
  private
    FRows: TGuiListBox;
    FEntries: TEntries;
    FVisibleRows: array of Integer;
    FHead, FCount, FFirst, FMatches: Integer;
    FSerial: Int64;
    FMinimum: TGuiLogLevel;
    FFilter: String;
    FPaused: Boolean;
    function RowSlot(AIndex: Integer): Integer;
    function ReadRow(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
    procedure IncludeEntry(ASlot: Integer);
    procedure Refresh(ASelection: Integer; AOffset: TGuiFloat);
    procedure Rebuild;
    function GetCapacity: Integer;
    procedure SetCapacity(AValue: Integer);
    procedure SetMinimum(AValue: TGuiLogLevel);
    procedure SetFilter(const AValue: String);
    procedure SetPaused(AValue: Boolean);
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure Append(const AText: String; ALevel: TGuiLogLevel = gllInfo);
    procedure ClearLog;
    procedure CopySelected;
    procedure CopyVisible;
    property Rows: TGuiListBox read FRows;
    property EntryCount: Integer read FCount;
    property Capacity: Integer read GetCapacity write SetCapacity;
    property MinimumLevel: TGuiLogLevel read FMinimum write SetMinimum;
    property Filter: String read FFilter write SetFilter;
    property Paused: Boolean read FPaused write SetPaused;
  end;

  TGuiConsole = class(TGuiContainer)
  private
    FOutput: TGuiLogView;
    FInput: TGuiEdit;
    FCommands, FHistory: TStringList;
    FHistoryIndex, FHistoryLimit: Integer;
    FDraft: String;
    FOnCommand: TGuiConsoleEvent;
    procedure SetHistoryLimit(AValue: Integer);
    procedure ReplaceInput(const AValue: String);
    procedure Recall(ADelta: Integer);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function CompleteCommand: Boolean;
    procedure Submit;
    procedure ClearHistory;
    property Input: TGuiEdit read FInput;
    property Output: TGuiLogView read FOutput;
    property Commands: TStringList read FCommands;
    property HistoryLimit: Integer read FHistoryLimit write SetHistoryLimit;
    property OnCommand: TGuiConsoleEvent read FOnCommand write FOnCommand;
  end;

implementation

uses
  PasSDL3.GUI.Clipboard, PasSDL3.GUI.Grapheme;

type
  TLogRows = class(TGuiListBox)
  protected
    function SupportsVirtualRows: Boolean; override;
    procedure PaintVirtualItem(ACanvas: TGuiCanvas; AIndex: Integer; const AItem: TGuiVirtualItem; const ARect: TGuiRect); override;
  public
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

  TConsoleInput = class(TGuiEdit)
  public
    procedure Replace(const AText: String);
    function HandleFocusNavigation(AReverse: Boolean): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
  end;

const
  LEVEL_NAMES: array[TGuiLogLevel] of String = ('Debug', 'Info', 'Warning', 'Error');

function TLogRows.SupportsVirtualRows: Boolean;
begin
  Result:=True;
end;

procedure TLogRows.PaintVirtualItem(ACanvas: TGuiCanvas; AIndex: Integer; const AItem: TGuiVirtualItem; const ARect: TGuiRect);
var
  View: TGuiLogView;
  Ink, TextInk: TGuiColor;
  Slot: Integer;
  R: TGuiRect;
begin
  View:=TGuiLogView(Parent);
  Slot:=View.RowSlot(AIndex);
  case View.FEntries[Slot].FLevel of
    gllInfo: Ink:=GuiColor(99, 194, 250);
    gllWarning: Ink:=GuiColor(249, 183, 85);
    gllError: Ink:=GuiColor(251, 109, 124);
    else Ink:=Style.DisabledTextColor;
  end;
  TextInk:=Style.TextColor;
  if NOT Enabled OR NOT View.Enabled then
  begin
    TextInk:=Style.DisabledTextColor;
    Ink:=TextInk;
  end;
  R:=GuiInflateRect(ARect, GuiBoxLTRB(10, 0, 8, 0));
  if R.Width < 136 then DrawControlText(ACanvas, AItem.Text, R, Ink)
  else
  begin
    DrawControlText(ACanvas, LEVEL_NAMES[View.FEntries[Slot].FLevel], GuiRect(R.Left, R.Top, 78, R.Height), Ink);
    DrawControlText(ACanvas, View.FEntries[Slot].FText, GuiInflateRect(R, GuiBoxLTRB(82, 0, 0, 0)), TextInk);
  end;
end;

procedure TLogRows.HandleEvent(var AEvent: TGuiEvent);
var Previous: TGuiFloat;
    Guard: TGuiControlRef;
begin
  if NOT Enabled OR NOT Parent.Enabled then Exit;
  if (AEvent.Kind = gekKeyDown) AND (gemPrimary IN AEvent.Modifiers) AND (AEvent.KeyCode = Ord('c')) then
  begin
    AEvent.Handled:=True;
    TGuiLogView(Parent).CopySelected;
    Exit;
  end;
  Previous:=ScrollY;
  Guard:=TGuiControlRef.Create(Self);
  try
    inherited;
    if Assigned(Guard.Control) AND (ScrollY <> Previous) AND (ScrollY < MaxScrollY) then TGuiLogView(Parent).Paused:=True;
  finally
    Guard.Free;
  end;
end;

constructor TGuiLogView.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 420, 220);
  ClipChildren:=True;
  FRows:=TLogRows.Create;
  Add(FRows);
  FRows.ItemHeight:=24;
  Capacity:=4096;
end;

procedure TGuiLogView.Arrange(const ABounds: TGuiRect);
begin
  Bounds:=ABounds;
  FRows.Arrange(GuiRect(0, 0, Max(0, ABounds.Width), Max(0, ABounds.Height)));
  if NOT FPaused then FRows.ScrollY:=FRows.MaxScrollY;
  CompleteArrange;
end;

function TGuiLogView.RowSlot(AIndex: Integer): Integer;
begin
  if (AIndex < 0) OR (AIndex >= FMatches) then raise ERangeError.Create('Invalid log row');
  Result:=FVisibleRows[(FFirst + AIndex) MOD Capacity];
end;

function TGuiLogView.ReadRow(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
var Slot: Integer;
begin
  Slot:=RowSlot(AIndex);
  Result:=GuiVirtualItem(IntToStr(FEntries[Slot].FSerial), LEVEL_NAMES[FEntries[Slot].FLevel] + '  ' + FEntries[Slot].FText);
end;

function TGuiLogView.GetCapacity: Integer;
begin
  Result:=Length(FEntries);
end;

procedure TGuiLogView.SetCapacity(AValue: Integer);
var Saved: TEntries;
    I, N: Integer;
begin
  if AValue < 1 then raise ERangeError.Create('Log capacity must be positive');
  if AValue = Capacity then Exit;
  N:=Min(FCount, AValue);
  SetLength(Saved, AValue);
  for I:=0 to N - 1 do Saved[I]:=FEntries[(FHead + FCount - N + I) MOD Capacity];
  SetLength(FVisibleRows, AValue);
  FEntries:=Saved;
  FHead:=0;
  FCount:=N;
  Rebuild;
end;

procedure TGuiLogView.IncludeEntry(ASlot: Integer);
begin
  if (FEntries[ASlot].FLevel < FMinimum) OR
    ((FFilter <> '') AND (Pos(LowerCase(FFilter), LowerCase(FEntries[ASlot].FText)) = 0)) then Exit;
  FVisibleRows[(FFirst + FMatches) MOD Capacity]:=ASlot;
  Inc(FMatches);
end;

procedure TGuiLogView.Refresh(ASelection: Integer; AOffset: TGuiFloat);
begin
  FRows.SetVirtualRows(FMatches, ReadRow);
  if FRows.SelectedIndex <> ASelection then FRows.SelectedIndex:=ASelection;
  if FPaused then FRows.ScrollY:=AOffset
  else FRows.ScrollY:=FRows.MaxScrollY;
end;

procedure TGuiLogView.Rebuild;
var I: Integer;
begin
  FFirst:=0;
  FMatches:=0;
  for I:=0 to FCount - 1 do IncludeEntry((FHead + I) MOD Capacity);
  Refresh(-1, 0);
end;

procedure TGuiLogView.Append(const AText: String; ALevel: TGuiLogLevel);
var Slot, Selected: Integer;
    Offset: TGuiFloat;
begin
  Selected:=FRows.SelectedIndex;
  Offset:=FRows.ScrollY;
  Slot:=(FHead + FCount) MOD Capacity;
  if FCount = Capacity then
  begin
    if (FMatches > 0) AND (RowSlot(0) = Slot) then
    begin
      FFirst:=(FFirst + 1) MOD Capacity;
      Dec(FMatches);
      Selected:=Max(-1, Selected - 1);
      Offset:=Max(0, Offset - FRows.ItemHeight);
    end;
    FHead:=(FHead + 1) MOD Capacity;
  end
  else Inc(FCount);
  Inc(FSerial);
  FEntries[Slot].FSerial:=FSerial;
  FEntries[Slot].FLevel:=ALevel;
  FEntries[Slot].FText:=AText;
  IncludeEntry(Slot);
  Refresh(Selected, Offset);
end;

procedure TGuiLogView.ClearLog;
var I: Integer;
begin
  for I:=0 to FCount - 1 do FEntries[(FHead + I) MOD Capacity].FText:='';
  FHead:=0;
  FCount:=0;
  Rebuild;
end;

procedure TGuiLogView.SetFilter(const AValue: String);
begin
  if FFilter = AValue then Exit;
  FFilter:=AValue;
  Rebuild;
end;

procedure TGuiLogView.SetMinimum(AValue: TGuiLogLevel);
begin
  if FMinimum = AValue then Exit;
  FMinimum:=AValue;
  Rebuild;
end;

procedure TGuiLogView.SetPaused(AValue: Boolean);
begin
  FPaused:=AValue;
  if NOT FPaused then FRows.ScrollY:=FRows.MaxScrollY;
end;

procedure TGuiLogView.CopySelected;
begin
  if FRows.SelectedIndex >= 0 then GuiClipboardSetText(FRows.ItemText[FRows.SelectedIndex]);
end;

procedure TGuiLogView.CopyVisible;
var I: Integer;
    Lines: TStringList;
begin
  Lines:=TStringList.Create;
  try
    for I:=0 to FMatches - 1 do Lines.Add(FRows.ItemText[I]);
    GuiClipboardSetText(Lines.Text);
  finally
    Lines.Free;
  end;
end;

constructor TGuiConsole.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 480, 268);
  ClipChildren:=True;
  FCommands:=TStringList.Create;
  FHistory:=TStringList.Create;
  FHistoryLimit:=100;
  FOutput:=TGuiLogView.Create;
  Add(FOutput);
  FInput:=TConsoleInput.Create;
  Add(FInput);
  FInput.Placeholder:='Enter command';
end;

destructor TGuiConsole.Destroy;
begin
  FCommands.Free;
  FHistory.Free;
  inherited;
end;

procedure TGuiConsole.Arrange(const ABounds: TGuiRect);
var H, W, Y: TGuiFloat;
begin
  Bounds:=ABounds;
  W:=Max(0, ABounds.Width);
  H:=EnsureRange(ABounds.Height, 0, 32);
  Y:=Max(0, ABounds.Height - H);
  FOutput.Arrange(GuiRect(0, 0, W, Max(0, Y - 6)));
  FInput.Arrange(GuiRect(0, Y, W, H));
  CompleteArrange;
end;

procedure TGuiConsole.SetHistoryLimit(AValue: Integer);
begin
  if AValue < 0 then raise ERangeError.Create('Negative history limit');
  FHistoryLimit:=AValue;
  while FHistory.Count > FHistoryLimit do FHistory.Delete(0);
  FHistoryIndex:=FHistory.Count;
  FDraft:='';
end;

procedure TGuiConsole.ClearHistory;
begin
  FHistory.Clear;
  FHistoryIndex:=0;
  FDraft:='';
end;

procedure TGuiConsole.ReplaceInput(const AValue: String);
begin
  TConsoleInput(FInput).Replace(AValue);
end;

procedure TGuiConsole.Submit;
var S: String;
begin
  if NOT Enabled OR NOT FInput.Enabled OR FInput.ReadOnly OR (FInput.CompositionText <> '') then Exit;
  S:=Trim(FInput.Text);
  if S = '' then Exit;
  if (FHistoryLimit > 0) AND ((FHistory.Count = 0) OR (FHistory[FHistory.Count - 1] <> S)) then
  begin
    FHistory.Add(S);
    if FHistory.Count > FHistoryLimit then FHistory.Delete(0);
  end;
  FHistoryIndex:=FHistory.Count;
  FDraft:='';
  ReplaceInput('');
  FOutput.Append('> ' + S);
  if Assigned(FOnCommand) then FOnCommand(Self, S);
end;

procedure TGuiConsole.Recall(ADelta: Integer);
begin
  if FHistory.Count = 0 then Exit;
  if FHistoryIndex = FHistory.Count then FDraft:=FInput.Text;
  FHistoryIndex:=EnsureRange(FHistoryIndex + ADelta, 0, FHistory.Count);
  if FHistoryIndex = FHistory.Count then ReplaceInput(FDraft)
  else ReplaceInput(FHistory[FHistoryIndex]);
end;

function TGuiConsole.CompleteCommand: Boolean;
var I, Matches, N: Integer;
    S, Prefix, Common: String;
    Map: TGuiGraphemeMap;
begin
  Result:=False;
  if NOT Enabled OR NOT FInput.Enabled OR FInput.ReadOnly OR (FInput.CompositionText <> '') then Exit;
  Prefix:=FInput.Text;
  if (Prefix = '') OR (FInput.CaretIndex <> Length(Prefix)) OR (Pos(' ', Prefix) > 0) then Exit;
  Matches:=0;
  Common:='';
  for I:=0 to FCommands.Count - 1 do
  begin
    S:=FCommands[I];
    if NOT SameText(Copy(S, 1, Length(Prefix)), Prefix) then Continue;
    Inc(Matches);
    if Matches = 1 then Common:=S
    else
    begin
      N:=Length(Prefix);
      while (N < Length(Common)) AND (N < Length(S)) AND (Common[N + 1] = S[N + 1]) do Inc(N);
      N:=Min(Map.Boundary(Common, N), Map.Boundary(S, N));
      Common:=Copy(Common, 1, N);
    end;
  end;
  if Matches = 1 then Common:=Common + ' ';
  Result:=Length(Common) > Length(Prefix);
  if Result then ReplaceInput(Common);
end;

procedure TConsoleInput.Replace(const AText: String);
begin
  ResetEditBuffer(AText);
  CaretIndex:=Length(Text);
end;

function TConsoleInput.HandleFocusNavigation(AReverse: Boolean): Boolean;
begin
  Result:=NOT AReverse AND TGuiConsole(Parent).CompleteCommand;
end;

procedure TConsoleInput.HandleEvent(var AEvent: TGuiEvent);
var Console: TGuiConsole;
begin
  Console:=TGuiConsole(Parent);
  if NOT Enabled OR NOT Console.Enabled then Exit;
  if (AEvent.Kind = gekKeyDown) AND NOT ReadOnly AND (AEvent.Modifiers = []) AND (CompositionText = '') then
    case AEvent.KeyCode of
      13, $40000052, $40000051:
      begin
        AEvent.Handled:=True;
        case AEvent.KeyCode of
          13: if NOT AEvent.KeyRepeat then Console.Submit;
          $40000052: Console.Recall(-1);
          $40000051: Console.Recall(1);
        end;
        Exit;
      end;
    end;
  inherited;
end;

end.
