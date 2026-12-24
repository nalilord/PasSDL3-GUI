unit PasSDL3.GUI.Controls.Code;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text;

type
  TGuiCodeToken = (gctPlain, gctKeyword, gctNumber, gctString, gctComment);

  TGuiPascalScanner = record
  private
    FMode: Integer;
  public
    // Start with a zeroed scanner. Next advances the one-based index and retains block comments across lines.
    function Next(const ASource: String; var I: Integer; out WordText: String): TGuiCodeToken;
  end;

  TGuiCodeEditor = class(TGuiMemo)
  private type
    TLine = record
      FStart, FStop, FEndLine: Integer;
      FFolded, FOpens: Boolean;
    end;
    TLineArray = array of TLine;
  private
    FSource: String;
    FTokens: array of TGuiCodeToken;
    FLines: TLineArray;
    FKeepFolds: Boolean;
    FIndent: Integer;
    FCustomColors: set of TGuiCodeToken;
    FColors: array[TGuiCodeToken] of TGuiColor;
    procedure Parse;
    function GetLineCount: Integer;
    procedure SetIndent(AValue: Integer);
    function GetColor(AKind: TGuiCodeToken): TGuiColor;
    procedure SetColor(AKind: TGuiCodeToken; const AValue: TGuiColor);
    procedure IndentSelection(AReverse: Boolean);
    procedure EnsureGutter;
    procedure RevealOffset(AOffset: Integer);
  protected
    // Language-specific editors can replace the default Pascal ranges after
    // parsing. All lines are zero based, including the last hidden line.
    procedure UpdateFolds; virtual;
    procedure SetFoldRange(ALine, AEndLine: Integer);
    function FoldEndLine(ALine: Integer): Integer;
    function LineAt(AOffset: Integer): Integer;
    function SourceLineForRow(ARow: Integer): Integer;
    procedure FilterRows(var ARows: TGuiTextRows); override;
    procedure PaintRowBackground(ACanvas: TGuiCanvas; const ARow: TGuiTextRow; const ARect: TGuiRect; ACurrent: Boolean); override;
    procedure PaintRowText(ACanvas: TGuiCanvas; const ARow: TGuiTextRow; const ARect: TGuiRect; const AColor: TGuiColor); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function TokenAt(AOffset: Integer): TGuiCodeToken;
    function CanFold(ALine: Integer): Boolean;
    function IsFolded(ALine: Integer): Boolean;
    procedure ToggleFold(ALine: Integer);
    procedure ExpandAll;
    function HandleFocusNavigation(AReverse: Boolean): Boolean; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property LineCount: Integer read GetLineCount;
    property KeepFoldsOnEdit: Boolean read FKeepFolds write FKeepFolds;
    property IndentSize: Integer read FIndent write SetIndent;
    property TokenColors[AKind: TGuiCodeToken]: TGuiColor read GetColor write SetColor;
  end;

function GuiCodeTokenColor(AKind: TGuiCodeToken; const ABackground: TGuiColor): TGuiColor;

implementation

uses SysUtils, Math;

const
  GUTTER = 62;
  KEYWORDS = ' absolute abstract and array as asm begin boolean break byte case class const constructor continue destructor ' +
    'div do double downto else end except exit false file finalization finally for forward function if implementation in ' +
    'inherited initialization integer interface is mod nil not object of on or out overload override packed private procedure ' +
    'program property protected public published raise record repeat result set string then to true try type unit until uses var virtual while with xor ';

constructor TGuiCodeEditor.Create;
begin
  inherited;
  FontName:='mono';
  Bounds:=GuiRect(0, 0, 580, 360);
  FIndent:=2;
  EnsureGutter;
end;

procedure TGuiCodeEditor.EnsureGutter;
begin
  if Padding.Left <> GUTTER then Padding:=GuiBoxLTRB(GUTTER, Padding.Top, Padding.Right, Padding.Bottom);
end;

procedure TGuiCodeEditor.Arrange(const ABounds: TGuiRect);
begin
  EnsureGutter;
  inherited;
end;

procedure TGuiCodeEditor.SetIndent(AValue: Integer);
begin
  if (AValue < 1) OR (AValue > 16) then raise EArgumentException.Create('Indentation must be 1..16 spaces');
  FIndent:=AValue;
end;

function TGuiCodeEditor.GetColor(AKind: TGuiCodeToken): TGuiColor;
begin
  if AKind IN FCustomColors then Result:=FColors[AKind]
  else Result:=GuiCodeTokenColor(AKind, Style.BackgroundColor);
end;

function GuiCodeTokenColor(AKind: TGuiCodeToken; const ABackground: TGuiColor): TGuiColor;
begin
  Result:=Default(TGuiColor);
  if ABackground.G < 148 then
    case AKind of
      gctKeyword: Result:=GuiColor(127, 185, 255);
      gctNumber: Result:=GuiColor(212, 178, 255);
      gctString: Result:=GuiColor(233, 179, 116);
      gctComment: Result:=GuiColor(113, 183, 142);
    end
  else
  case AKind of
    gctKeyword: Result:=GuiColor(32, 81, 169);
    gctNumber: Result:=GuiColor(116, 56, 160);
    gctString: Result:=GuiColor(148, 67, 19);
    gctComment: Result:=GuiColor(35, 115, 77);
  end;
end;

procedure TGuiCodeEditor.SetColor(AKind: TGuiCodeToken; const AValue: TGuiColor);
begin
  Include(FCustomColors, AKind);
  FColors[AKind]:=AValue;
end;

function Ident(C: Char): Boolean;
begin
  Result:=CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9', '_']) OR (Ord(C) > 127);
end;

function TGuiPascalScanner.Next(const ASource: String; var I: Integer; out WordText: String): TGuiCodeToken;
var Start, N: Integer;
    C: Char;
begin
  N:=Length(ASource);
  WordText:='';
  if (I < 1) OR (I > N) then Exit(gctPlain);
  Start:=I;
  C:=ASource[I];
  if C = #10 then
  begin
    Inc(I);
    Exit(gctPlain);
  end;
  Result:=gctPlain;
  if (FMode <> 0) OR (C = '{') OR ((C = '(') AND (I < N) AND (ASource[I + 1] = '*')) then
  begin
    Result:=gctComment;
    if FMode = 0 then
    begin
      if C = '{' then FMode:=1 else FMode:=2;
      Inc(I, FMode);
    end;
    while (I <= N) AND (ASource[I] <> #10) do
    begin
      if (FMode = 1) AND (ASource[I] = '}') then
      begin
        Inc(I);
        FMode:=0;
        Break;
      end;
      if (FMode = 2) AND (ASource[I] = '*') AND (I < N) AND (ASource[I + 1] = ')') then
      begin
        Inc(I, 2);
        FMode:=0;
        Break;
      end;
      Inc(I);
    end;
  end
  else if (C = '/') AND (I < N) AND (ASource[I + 1] = '/') then
  begin
    Result:=gctComment;
    while (I <= N) AND (ASource[I] <> #10) do Inc(I);
  end
  else if C = #39 then
  begin
    Result:=gctString;
    Inc(I);
    while (I <= N) AND (ASource[I] <> #10) do
    begin
      Inc(I);
      if ASource[I - 1] = #39 then
        if (I <= N) AND (ASource[I] = #39) then Inc(I) else Break;
    end;
  end
  else if CharInSet(C, ['0'..'9', '$']) then
  begin
    Result:=gctNumber;
    Inc(I);
    while (I <= N) AND CharInSet(ASource[I], ['0'..'9', 'a'..'f', 'A'..'F', '.']) do Inc(I);
  end
  else if Ident(C) then
  begin
    while (I <= N) AND Ident(ASource[I]) do Inc(I);
    WordText:=LowerCase(Copy(ASource, Start, I - Start));
    if Pos(' ' + WordText + ' ', KEYWORDS) > 0 then Result:=gctKeyword;
  end
  else Inc(I);
end;

procedure TGuiCodeEditor.Parse;
var I, J, N, Start, L, Depth, OpenLine: Integer;
    Scanner: TGuiPascalScanner;
    WordText, Previous: String;
    OldLines: TLineArray;
    Stack: array of Integer;
    Kind: TGuiCodeToken;
    C: Char;
begin
  if (Length(FLines) > 0) AND (FSource = Text) then Exit;
  if FKeepFolds then
    for L:=0 to High(FLines) do
      if FLines[L].FFolded then
      begin
        OldLines:=FLines;
        Previous:=FSource;
        Break;
      end;
  FSource:=Text;
  N:=Length(FSource);
  FTokens:=nil;
  FLines:=nil;
  SetLength(FTokens, N);
  L:=1;
  for I:=1 to N do if FSource[I] = #10 then Inc(L);
  SetLength(FLines, L);
  SetLength(Stack, 16);
  L:=0;
  Depth:=0;
  Scanner:=Default(TGuiPascalScanner);
  I:=1;
  while I <= N do
  begin
    C:=FSource[I];
    if C = #10 then
    begin
      FLines[L].FStop:=I - 1;
      Inc(L);
      FLines[L].FStart:=I;
      Inc(I);
      Continue;
    end;
    Start:=I;
    Kind:=Scanner.Next(FSource, I, WordText);
    if WordText <> '' then
    begin
      if (WordText = 'begin') OR (WordText = 'case') OR (WordText = 'try') OR (WordText = 'repeat') OR (WordText = 'record') OR
        (WordText = 'asm') OR ((WordText = 'class') AND (Trim(Copy(FSource, FLines[L].FStart + 1, Start - FLines[L].FStart - 1)) <> '')) then
      begin
        if Depth = Length(Stack) then SetLength(Stack, Depth * 2);
        Stack[Depth]:=L;
        Inc(Depth);
        FLines[L].FOpens:=True;
      end
      else if ((WordText = 'end') OR (WordText = 'until')) AND (Depth > 0) then
      begin
        Dec(Depth);
        OpenLine:=Stack[Depth];
        if L > OpenLine then FLines[OpenLine].FEndLine:=L;
      end;
    end;
    for J:=Start to I - 1 do FTokens[J - 1]:=Kind;
  end;
  FLines[L].FStop:=N;
  UpdateFolds;
  if Length(OldLines)>0 then
  begin
    // Keep only ranges fully inside the unchanged prefix or suffix.
    I:=0;
    while (I<N) AND (I<Length(Previous)) AND (Previous[I+1]=FSource[I+1]) do Inc(I);
    J:=0;
    while (J<N-I) AND (J<Length(Previous)-I) AND
      (Previous[Length(Previous)-J]=FSource[N-J]) do Inc(J);
    for L:=0 to High(OldLines) do
      if OldLines[L].FFolded then
      begin
        if OldLines[OldLines[L].FEndLine].FStop<=I then OpenLine:=L
        else if OldLines[L].FStart>=Length(Previous)-J then
          OpenLine:=L+Length(FLines)-Length(OldLines)
        else Continue;
        if (OpenLine>=0) AND (OpenLine<Length(FLines)) AND
          (FLines[OpenLine].FEndLine-OpenLine=OldLines[L].FEndLine-L) then
          FLines[OpenLine].FFolded:=True;
      end;
  end;
end;

procedure TGuiCodeEditor.UpdateFolds;
begin
end;

procedure TGuiCodeEditor.SetFoldRange(ALine, AEndLine: Integer);
begin
  if (ALine < 0) OR (ALine >= Length(FLines)) then Exit;
  FLines[ALine].FEndLine:=Min(High(FLines),Max(ALine,AEndLine));
  FLines[ALine].FOpens:=FLines[ALine].FEndLine>ALine;
end;

function TGuiCodeEditor.FoldEndLine(ALine: Integer): Integer;
begin
  Result:=ALine;
  if CanFold(ALine) then Result:=FLines[ALine].FEndLine;
end;

function TGuiCodeEditor.SourceLineForRow(ARow: Integer): Integer;
begin
  Parse;
  if ARow<0 then Exit(-1);
  Result:=0;
  while (ARow>0) AND (Result<Length(FLines)) do
  begin
    if FLines[Result].FFolded then Result:=FLines[Result].FEndLine;
    Inc(Result);
    Dec(ARow);
  end;
  if Result>=Length(FLines) then Result:=-1;
end;

function TGuiCodeEditor.LineAt(AOffset: Integer): Integer;
var L, H, M: Integer;
begin
  L:=0;
  H:=High(FLines);
  while L < H do
  begin
    M:=(L + H + 1) DIV 2;
    if FLines[M].FStart > AOffset then H:=M - 1 else L:=M;
  end;
  Result:=L;
end;

function TGuiCodeEditor.GetLineCount: Integer;
begin
  Parse;
  Result:=Length(FLines);
end;

function TGuiCodeEditor.TokenAt(AOffset: Integer): TGuiCodeToken;
begin
  Parse;
  if (AOffset < 0) OR (AOffset >= Length(FTokens)) then Exit(gctPlain);
  Result:=FTokens[AOffset];
end;

function TGuiCodeEditor.CanFold(ALine: Integer): Boolean;
begin
  Parse;
  Result:=(ALine >= 0) AND (ALine < Length(FLines)) AND (FLines[ALine].FEndLine > ALine);
end;

function TGuiCodeEditor.IsFolded(ALine: Integer): Boolean;
begin
  Result:=CanFold(ALine) AND FLines[ALine].FFolded;
end;

procedure TGuiCodeEditor.ToggleFold(ALine: Integer);
var L: Integer;
begin
  if NOT CanFold(ALine) then Exit;
  FLines[ALine].FFolded:=NOT FLines[ALine].FFolded;
  L:=LineAt(CaretIndex);
  if FLines[ALine].FFolded AND (L > ALine) AND (L <= FLines[ALine].FEndLine) then
    SetSelection(FLines[ALine].FStop, FLines[ALine].FStop);
  InvalidateRows;
end;

procedure TGuiCodeEditor.ExpandAll;
var I: Integer;
begin
  Parse;
  for I:=0 to High(FLines) do FLines[I].FFolded:=False;
  InvalidateRows;
end;

procedure TGuiCodeEditor.RevealOffset(AOffset: Integer);
var I, L: Integer;
begin
  Parse;
  L:=LineAt(AOffset);
  for I:=0 to L - 1 do
    if FLines[I].FFolded AND (FLines[I].FEndLine >= L) then
    begin
      FLines[I].FFolded:=False;
      InvalidateRows;
    end;
end;

procedure TGuiCodeEditor.FilterRows(var ARows: TGuiTextRows);
var I, N, L, HiddenTo: Integer;
begin
  Parse;
  N:=0;
  HiddenTo:=-1;
  for I:=0 to High(ARows) do
  begin
    L:=LineAt(ARows[I].StartIndex);
    if L <= HiddenTo then Continue;
    if I <> N then ARows[N]:=ARows[I];
    Inc(N);
    if FLines[L].FFolded then HiddenTo:=FLines[L].FEndLine;
  end;
  SetLength(ARows, N);
end;

procedure TGuiCodeEditor.PaintRowBackground(ACanvas: TGuiCanvas; const ARow: TGuiTextRow; const ARect: TGuiRect; ACurrent: Boolean);
var
  I: Integer;
  Guide: TGuiColor;
begin
  if ACurrent AND Focused AND Enabled then
    ACanvas.FillRect(ARect, GuiMixColor(Style.BackgroundColor, Style.FocusedBorderColor, 0.10));
  Guide:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.15);
  I:=0;
  while (I < ARow.TextLength) AND (Text[ARow.StartIndex + I + 1] = ' ') do
  begin
    Inc(I);
    if I MOD FIndent = 0 then
      ACanvas.FillRect(GuiRect(ARect.Left + ARow.CaretX[I - FIndent], ARect.Top, 1, ARect.Height), Guide);
  end;
end;

procedure TGuiCodeEditor.PaintRowText(ACanvas: TGuiCanvas; const ARow: TGuiTextRow; const ARect: TGuiRect; const AColor: TGuiColor);
var I, J, K, L: Integer;
    Kind: TGuiCodeToken;
    R: TGuiRect;
    C: TGuiColor;
begin
  L:=LineAt(ARow.StartIndex);
  I:=0;
  while I < ARow.TextLength do
  begin
    K:=ARow.StartIndex + I;
    Kind:=FTokens[K];
    J:=I + 1;
    while (J < ARow.TextLength) AND (FTokens[ARow.StartIndex + J] = Kind) do Inc(J);
    C:=GetColor(Kind);
    if NOT Enabled OR (C.A = 0) then C:=AColor;
    R:=ARect;
    R.Left:=R.Left + ARow.CaretX[I];
    R.Width:=Max(0, R.Width - ARow.CaretX[I]);
    if R.Width > 0 then DrawControlText(ACanvas, Copy(Text, K + 1, J - I), R, C);
    I:=J;
  end;
  if FLines[L].FFolded then
  begin
    R:=GuiRect(ARect.Left + ARow.Width + 6, ARect.Top + 2, 26, Max(1, ARect.Height - 4));
    ACanvas.FillRoundedRect(R, 3, GuiMixColor(Style.BackgroundColor, Style.FocusedBorderColor, 0.19));
    C:=GuiMixColor(Style.TextColor, Style.FocusedBorderColor, 0.35);
    for I:=0 to 2 do ACanvas.FillRect(GuiRect(R.Left + 8 + I * 4, Round(R.Top + R.Height / 2) - 1, 2, 2), C);
  end;
end;

procedure TGuiCodeEditor.PaintSelf(ACanvas: TGuiCanvas);
var I, L, Skip: Integer;
    R, B: TGuiRect;
    X, Y: TGuiFloat;
    C: TGuiColor;
begin
  EnsureGutter;
  Parse;
  RevealOffset(CaretIndex);
  inherited;
  B:=GuiInflateRect(AbsoluteBounds, GuiBox(2));
  ACanvas.PushClipRect(B);
  try
    B.Width:=GUTTER - 8;
    ACanvas.FillRect(B, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.045));
    ACanvas.FillRect(GuiRect(B.Left + B.Width - 1, B.Top, 1, B.Height), GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13));
    R:=GuiRect(B.Left + 2, AbsoluteBounds.Top + Padding.Top - ScrollY, GUTTER - 26, Max(1, LineHeight));
    Skip:=-1;
    L:=LineAt(CaretIndex);
    for I:=0 to High(FLines) do
    begin
      if I <= Skip then Continue;
      if FLines[I].FFolded then Skip:=FLines[I].FEndLine;
      if R.Top > B.Top + B.Height then Break;
      if R.Top + R.Height > B.Top then
      begin
        C:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.59);
        if (I = L) AND Enabled then
        begin
          if Focused then
          begin
            ACanvas.FillRect(GuiRect(B.Left, R.Top, GUTTER - 2, R.Height), GuiMixColor(Style.BackgroundColor, Style.FocusedBorderColor, 0.10));
            ACanvas.FillRect(GuiRect(B.Left, R.Top, 2, R.Height), Style.FocusedBorderColor);
          end;
          C:=Style.TextColor;
        end;
        DrawControlText(ACanvas, IntToStr(I + 1), R, C, ghtaRight);
        if FLines[I].FEndLine > I then
        begin
          X:=R.Left + R.Width + 8;
          Y:=Round(R.Top + R.Height / 2);
          if FLines[I].FFolded then
          begin
            ACanvas.DrawLine(GuiPoint(X - 2, Y - 4), GuiPoint(X + 2, Y), 1.5, C);
            ACanvas.DrawLine(GuiPoint(X + 2, Y), GuiPoint(X - 2, Y + 4), 1.5, C);
          end
          else ACanvas.DrawChevron(GuiRect(X - 4, Y - 2, 8, 4), C);
        end;
      end;
      R.Top:=R.Top + R.Height;
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiCodeEditor.IndentSelection(AReverse: Boolean);
var L, H, I, J, A, B: Integer;
    Value, S: String;
    Guard: TControlGuard;
begin
  Parse;
  if NOT AReverse AND NOT HasSelection then
  begin
    InsertText(StringOfChar(' ', FIndent));
    Exit;
  end;
  L:=LineAt(SelectionStart);
  H:=LineAt(Max(SelectionStart, SelectionEnd - 1));
  A:=FLines[L].FStart;
  B:=FLines[H].FStop;
  Value:='';
  for I:=L to H do
  begin
    S:=Copy(Text, FLines[I].FStart + 1, FLines[I].FStop - FLines[I].FStart);
    if AReverse then
    begin
      J:=0;
      while (J < FIndent) AND (J < Length(S)) AND (S[J + 1] = ' ') do Inc(J);
      Delete(S, 1, J);
    end
    else S:=StringOfChar(' ', FIndent) + S;
    if I > L then Value:=Value + #10;
    Value:=Value + S;
  end;
  SetSelection(A, B);
  if Value = '' then
  begin
    DeleteSelection;
    Exit;
  end;
  BeginGuard(Guard);
  try
    if InsertText(Value) AND Guard.Alive then SetSelection(A, A + Length(Value));
  finally
    if Guard.Alive then EndGuard(Guard);
  end;
end;

function TGuiCodeEditor.HandleFocusNavigation(AReverse: Boolean): Boolean;
begin
  Result:=Enabled AND NOT ReadOnly AND (CompositionText = '');
  if Result then IndentSelection(AReverse);
end;

procedure TGuiCodeEditor.HandleEvent(var AEvent: TGuiEvent);
var I, L, Row, Start, N: Integer;
begin
  if Enabled AND (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) AND (AEvent.Position.X < AbsoluteBounds.Left + GUTTER) then
  begin
    AEvent.Handled:=True;
    Parse;
    Row:=Floor((AEvent.Position.Y - AbsoluteBounds.Top - Padding.Top + ScrollY) / Max(1, LineHeight));
    I:=SourceLineForRow(Row);
    if I < 0 then Exit;
    if AEvent.Position.X >= AbsoluteBounds.Left + GUTTER - 22 then ToggleFold(I)
    else SetSelection(FLines[I].FStart, FLines[I].FStop);
    Exit;
  end;
  if Enabled AND (AEvent.Kind = gekKeyDown) AND (CompositionText = '') then
  begin
    if (AEvent.KeyCode = 13) AND NOT ReadOnly then
    begin
      AEvent.Handled:=True;
      Parse;
      L:=LineAt(CaretIndex);
      Start:=FLines[L].FStart;
      N:=0;
      while (Start + N < CaretIndex) AND (Text[Start + N + 1] = ' ') do Inc(N);
      if FLines[L].FOpens AND (FLines[L].FStop = CaretIndex) then Inc(N, FIndent);
      InsertText(#10 + StringOfChar(' ', N));
      Exit;
    end;
    if AEvent.KeyCode = 27 then
    begin
      AEvent.Handled:=True;
      if Assigned(Context) then Context.FocusNext;
      Exit;
    end;
  end;
  inherited;
end;

end.
