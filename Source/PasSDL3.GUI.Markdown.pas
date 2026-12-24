unit PasSDL3.GUI.Markdown;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses Classes;

type
  TGuiMarkdownOption = (gmoTables, gmoTasks, gmoStrike, gmoAutoLinks, gmoImages, gmoLinks, gmoHighlight, gmoFootnotes);
  TGuiMarkdownOptions = set of TGuiMarkdownOption;
  TGuiMarkdownKind = (gmkParagraph, gmkHeading, gmkQuote, gmkList, gmkTask, gmkCode, gmkRule, gmkTableHeader, gmkTableRow, gmkFootnote);
  TGuiMarkdownStyle = (gmsBold, gmsItalic, gmsStrike, gmsCode, gmsHighlight, gmsImage, gmsMarker);
  TGuiMarkdownStyles = set of TGuiMarkdownStyle;

  { Both ranges are half-open, in native String offsets. }
  TGuiMarkdownRun = record
  private
    FStart, FStop, FPlainStart, FPlainStop, FColumn, FElement: Integer;
    FStyles: TGuiMarkdownStyles;
    FTarget, FImage: String;
  public
    property Start: Integer read FStart;
    property Stop: Integer read FStop;
    property PlainStart: Integer read FPlainStart;
    property PlainStop: Integer read FPlainStop;
    property Column: Integer read FColumn;
    property Element: Integer read FElement;
    property Styles: TGuiMarkdownStyles read FStyles;
    property Target: String read FTarget;
    property Image: String read FImage;
  end;

  TGuiMarkdownElement = record
  private
    FKind: TGuiMarkdownKind;
    FStart, FStop, FFirst, FCount, FLevel, FIndent, FTask: Integer;
    FContentStart, FContentStop: Integer;
    FAlignment, FLanguage, FID: String;
  public
    property Kind: TGuiMarkdownKind read FKind;
    property Start: Integer read FStart;
    property Stop: Integer read FStop;
    property ContentStart: Integer read FContentStart;
    property ContentStop: Integer read FContentStop;
    property FirstRun: Integer read FFirst;
    property RunCount: Integer read FCount;
    property Level: Integer read FLevel;
    property Indent: Integer read FIndent;
    property TaskOffset: Integer read FTask;
    property Alignment: String read FAlignment;
    property Language: String read FLanguage;
    property ID: String read FID;
  end;

  TGuiMarkdownDocument = class
  private type
    TGroup = record
      FStart, FInside, FEndInside, FStop: Integer;
      FLink: Boolean;
    end;
  private
    FSource, FPlain: String;
    FOptions: TGuiMarkdownOptions;
    FElements: array of TGuiMarkdownElement;
    FRuns: array of TGuiMarkdownRun;
    FGroups: array of TGroup;
    FReferences: TStringList;
    FCount, FRunCount, FGroupCount, FColumn: Integer;
    function GetElement(AIndex: Integer): TGuiMarkdownElement;
    function GetRun(AIndex: Integer): TGuiMarkdownRun;
    procedure Emit(AStart, AStop: Integer; const AText: String; AStyles: TGuiMarkdownStyles;
      const ATarget: String = ''; const AImage: String = '');
    procedure Group(AStart, AInside, AEndInside, AStop: Integer; ALink: Boolean = False);
    procedure ParseInline(AStart, AStop: Integer; AStyles: TGuiMarkdownStyles; const ATarget: String; ADepth: Integer);
    procedure ParseBlocks;
  public
    constructor Create(const ASource: String; AOptions: TGuiMarkdownOptions);
    function PlainOffset(ASource: Integer): Integer;
    function SourceOffset(APlain: Integer; ARight: Boolean): Integer;
    function ExpandLink(var AStart, AStop: Integer): Boolean;
    procedure PrepareInsertion(var AOffset: Integer; const AValue: String; out APrefix, ASuffix: String);
    procedure BalanceSelection(var AStart, AStop: Integer; AKeepStyle: Boolean; out APrefix, ASuffix: String);
    property PlainText: String read FPlain;
    property ElementCount: Integer read FCount;
    property Elements[AIndex: Integer]: TGuiMarkdownElement read GetElement;
    property RunCount: Integer read FRunCount;
    property Runs[AIndex: Integer]: TGuiMarkdownRun read GetRun;
  end;

implementation

uses SysUtils, Math;

constructor TGuiMarkdownDocument.Create(const ASource: String; AOptions: TGuiMarkdownOptions);
begin
  inherited Create;
  FSource:=ASource;
  FOptions:=AOptions;
  FReferences:=TStringList.Create;
  try
    ParseBlocks;
  finally
    FreeAndNil(FReferences);
  end;
end;

function TGuiMarkdownDocument.GetElement(AIndex: Integer): TGuiMarkdownElement;
begin
  if (AIndex < 0) OR (AIndex >= FCount) then raise ERangeError.Create('Invalid Markdown element');
  Result:=FElements[AIndex];
end;

function TGuiMarkdownDocument.GetRun(AIndex: Integer): TGuiMarkdownRun;
begin
  if (AIndex < 0) OR (AIndex >= FRunCount) then raise ERangeError.Create('Invalid Markdown run');
  Result:=FRuns[AIndex];
end;

procedure TGuiMarkdownDocument.Emit(AStart, AStop: Integer; const AText: String; AStyles: TGuiMarkdownStyles;
  const ATarget, AImage: String);
begin
  if FRunCount = Length(FRuns) then SetLength(FRuns, Max(16, 2 * FRunCount));
  FRuns[FRunCount].FStart:=AStart;
  FRuns[FRunCount].FElement:=FCount;
  FRuns[FRunCount].FStop:=AStop;
  FRuns[FRunCount].FPlainStart:=Length(FPlain);
  FPlain:=FPlain + AText;
  FRuns[FRunCount].FPlainStop:=Length(FPlain);
  FRuns[FRunCount].FStyles:=AStyles;
  FRuns[FRunCount].FTarget:=ATarget;
  FRuns[FRunCount].FImage:=AImage;
  FRuns[FRunCount].FColumn:=FColumn;
  Inc(FRunCount);
end;

function TGuiMarkdownDocument.PlainOffset(ASource: Integer): Integer;
var L, H, M: Integer;
    R: TGuiMarkdownRun;
begin
  L:=0;
  H:=FRunCount;
  while L < H do
  begin
    M:=(L + H) DIV 2;
    if FRuns[M].FStop < ASource then L:=M + 1 else H:=M;
  end;
  if L = FRunCount then Exit(Length(FPlain));
  R:=FRuns[L];
  if ASource <= R.Start then
  begin
    if (R.Element > 0) AND (ASource <= FElements[R.Element - 1].Stop) then Exit(R.PlainStart - 1);
    Exit(R.PlainStart);
  end;
  if ASource >= R.Stop then Exit(R.PlainStop);
  if (R.Styles * [gmsImage, gmsMarker] <> []) OR (R.Stop - R.Start <> R.PlainStop - R.PlainStart) then Exit(R.PlainStart);
  Result:=R.PlainStart + ASource - R.Start;
end;

function TGuiMarkdownDocument.SourceOffset(APlain: Integer; ARight: Boolean): Integer;
var L, H, M: Integer;
    R: TGuiMarkdownRun;
begin
  L:=0;
  H:=FRunCount;
  while L < H do
  begin
    M:=(L + H) DIV 2;
    if (FRuns[M].FPlainStop < APlain) OR (ARight AND (FRuns[M].FPlainStop = APlain) AND
      (M + 1 < FRunCount) AND (FRuns[M + 1].FPlainStart = APlain)) then L:=M + 1 else H:=M;
  end;
  if L = FRunCount then Exit(Length(FSource));
  R:=FRuns[L];
  if APlain <= R.PlainStart then Exit(R.Start);
  if APlain >= R.PlainStop then Exit(R.Stop);
  if (R.Styles * [gmsImage, gmsMarker] <> []) OR (R.Stop - R.Start <> R.PlainStop - R.PlainStart) then
  begin
    if ARight then Exit(R.Stop) else Exit(R.Start);
  end;
  Result:=R.Start + APlain - R.PlainStart;
end;

procedure TGuiMarkdownDocument.Group(AStart, AInside, AEndInside, AStop: Integer; ALink: Boolean);
begin
  if FGroupCount = Length(FGroups) then SetLength(FGroups, Max(16, 2 * FGroupCount));
  FGroups[FGroupCount].FLink:=ALink;
  FGroups[FGroupCount].FStart:=AStart;
  FGroups[FGroupCount].FInside:=AInside;
  FGroups[FGroupCount].FEndInside:=AEndInside;
  FGroups[FGroupCount].FStop:=AStop;
  Inc(FGroupCount);
end;

function TGuiMarkdownDocument.ExpandLink(var AStart, AStop: Integer): Boolean;
var I: Integer;
begin
  Result:=False;
  for I:=0 to FGroupCount - 1 do
    if FGroups[I].FLink AND (FGroups[I].FInside = AStart) AND (FGroups[I].FEndInside = AStop) then
    begin
      AStart:=FGroups[I].FStart;
      AStop:=FGroups[I].FStop;
      Exit(True);
    end;
end;

{ A space at an emphasis boundary belongs outside the delimiters. A line
  break in a label must close and reopen its surrounding inline syntax. }
procedure TGuiMarkdownDocument.PrepareInsertion(var AOffset: Integer; const AValue: String; out APrefix, ASuffix: String);
var I: Integer;
    G: TGroup;
begin
  APrefix:='';
  ASuffix:='';
  if (AValue = '') OR (AValue[1] > ' ') then Exit;
  for I:=0 to FGroupCount - 1 do
  begin
    G:=FGroups[I];
    if AOffset = G.FInside then AOffset:=G.FStart
    else if AOffset = G.FEndInside then AOffset:=G.FStop
    else if (AValue = #10) AND (AOffset > G.FInside) AND (AOffset < G.FEndInside) then
    begin
      APrefix:=APrefix + Copy(FSource, G.FEndInside + 1, G.FStop - G.FEndInside);
      ASuffix:=Copy(FSource, G.FStart + 1, G.FInside - G.FStart) + ASuffix;
    end;
  end;
end;

{ Groups are recorded inside out. Close and reopen formatting when an edit
  crosses a delimiter, and remove both markers when deleting a whole run. }
procedure TGuiMarkdownDocument.BalanceSelection(var AStart, AStop: Integer; AKeepStyle: Boolean; out APrefix, ASuffix: String);
var I: Integer;
    G: TGroup;
begin
  APrefix:='';
  ASuffix:='';
  if AStart >= AStop then Exit;
  for I:=0 to FGroupCount - 1 do
  begin
    G:=FGroups[I];
    // A range starting immediately after a label must leave its closing
    // delimiter behind. Likewise, keep the opener of the next label.
    if (AStart >= G.FEndInside) AND (AStart < G.FStop) then AStart:=G.FStop;
    if (AStop > G.FStart) AND (AStop <= G.FInside) then AStop:=G.FStart;
    if (AStart >= G.FEndInside) OR (AStop <= G.FInside) then Continue;
    if AKeepStyle AND (AStart = G.FInside) AND (AStop = G.FEndInside) then Continue;
    if (AStart <= G.FInside) AND (AStop >= G.FEndInside) then
    begin
      AStart:=Min(AStart, G.FStart);
      AStop:=Max(AStop, G.FStop);
    end else
    if AStop > G.FEndInside then
      APrefix:=APrefix + Copy(FSource, G.FEndInside + 1, G.FStop - G.FEndInside)
    else if AStart < G.FInside then
      ASuffix:=Copy(FSource, G.FStart + 1, G.FInside - G.FStart) + ASuffix;
  end;
end;

function Destination(const S: String): String;
var I: Integer;
begin
  Result:=Trim(S);
  if (Result <> '') AND (Result[1] = '<') AND (Pos('>', Result) > 1) then
    Exit(Copy(Result, 2, Pos('>', Result) - 2));
  I:=Pos(' ', Result);
  if I > 0 then Result:=Copy(Result, 1, I - 1);
end;

function Entity(const S: String): String;
var N: Integer;
    U: UnicodeString;
begin
  Result:='';
  if S = 'amp' then Exit('&');
  if S = 'lt' then Exit('<');
  if S = 'gt' then Exit('>');
  if S = 'quot' then Exit('"');
  if S = 'apos' then Exit(#39);
  if S = 'nbsp' then N:=160
  else if S = 'copy' then N:=169
  else if S = 'mdash' then N:=8212
  else if S = 'ndash' then N:=8211
  else if S = 'hellip' then N:=8230
  else if Copy(S, 1, 2) = '#x' then N:=StrToIntDef('$' + Copy(S, 3, MaxInt), 0)
  else if Copy(S, 1, 1) = '#' then N:=StrToIntDef(Copy(S, 2, MaxInt), 0)
  else Exit;
  if (N < 32) OR (N > $10FFFF) OR ((N >= $D800) AND (N <= $DFFF)) then Exit;
  if N <= $FFFF then U:=WideChar(N)
  else
  begin
    Dec(N, $10000);
    U:=WideChar($D800 + N DIV 1024);
    U:=U + WideChar($DC00 + N MOD 1024);
  end;
  {$IFDEF FPC}
  Result:=UTF8Encode(U);
  {$ELSE}
  Result:=U;
  {$ENDIF}
end;

function IsWord(C: Char): Boolean;
begin
  Result:=CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9']) OR (Ord(C) > 127);
end;

procedure TGuiMarkdownDocument.ParseInline(AStart, AStop: Integer; AStyles: TGuiMarkdownStyles; const ATarget: String; ADepth: Integer);
var I, J, K, N, First, Last, Width, Open, Close: Integer;
    C: Char;
    URL, LabelText, Mark, Value: String;
    Image: Boolean;
    Styles: TGuiMarkdownStyles;
  procedure Flush;
  begin
    if I > First then Emit(First, I, Copy(FSource, First + 1, I - First), AStyles, ATarget);
  end;
  procedure Advance(AEnd: Integer);
  begin
    I:=AEnd;
    First:=I;
  end;
  function Matching(AOffset: Integer; ALeft, ARight: Char): Integer;
  var P, Depth: Integer;
  begin
    P:=AOffset;
    Depth:=1;
    while P < AStop do
    begin
      Inc(P);
      if FSource[P] = '\' then Inc(P)
      else if FSource[P] = ALeft then Inc(Depth)
      else if FSource[P] = ARight then
      begin
        Dec(Depth);
        if Depth = 0 then Exit(P);
      end;
    end;
    Result:=0;
  end;
begin
  if (AStart = AStop) OR (ADepth >= 24) then
  begin
    Emit(AStart, AStop, Copy(FSource, AStart + 1, AStop - AStart), AStyles, ATarget);
    Exit;
  end;
  I:=AStart;
  First:=I;
  while I < AStop do
  begin
    C:=FSource[I + 1];
    if (C = '\') AND (I + 1 < AStop) AND NOT IsWord(FSource[I + 2]) AND (FSource[I + 2] > ' ') then
    begin
      Flush;
      Emit(I, I + 2, FSource[I + 2], AStyles, ATarget);
      Advance(I + 2);
      Continue;
    end;
    if (C = '&') OR ((C = '<') AND (gmoLinks IN FOptions)) then
    begin
      J:=I + 2;
      while (J <= AStop) AND (FSource[J] > ' ') AND (FSource[J] <> C) AND
        NOT (((C = '&') AND (FSource[J] = ';')) OR ((C = '<') AND (FSource[J] = '>'))) do Inc(J);
      if (J <= AStop) AND (FSource[J] > ' ') AND (FSource[J] <> C) then
      begin
        Value:=Copy(FSource, I + 2, J - I - 2);
        URL:='';
        if C = '&' then Value:=Entity(Value)
        else if Pos('://', Value) > 1 then URL:=Value
        else if Pos('mailto:', Value) = 1 then URL:=Value
        else if Pos('@', Value) > 1 then URL:='mailto:' + Value
        else Value:='';
        if Value <> '' then
        begin
          Flush;
          if C = '&' then Emit(I, J, Value, AStyles, ATarget)
          else
          begin
            Emit(I + 1, J - 1, Value, AStyles, URL);
            Group(I, I + 1, J - 1, J, True);
          end;
          Advance(J);
          Continue;
        end;
      end;
    end;
    if (C = 'h') AND (ATarget = '') AND (gmoAutoLinks IN FOptions) AND (gmoLinks IN FOptions) AND
      ((I = AStart) OR NOT IsWord(FSource[I])) AND
      ((Copy(FSource, I + 1, 8) = 'https://') OR (Copy(FSource, I + 1, 7) = 'http://')) then
    begin
      J:=I;
      while (J < AStop) AND (FSource[J + 1] > ' ') AND NOT CharInSet(FSource[J + 1], ['<', '>', ']']) do Inc(J);
      while (J > I) AND CharInSet(FSource[J], ['.', ',', ':', ';', '!', '?', ')']) do Dec(J);
      Flush;
      URL:=Copy(FSource, I + 1, J - I);
      Emit(I, J, URL, AStyles, URL);
      Advance(J);
      Continue;
    end;
    Image:=(C = '!') AND (I + 1 < AStop) AND (FSource[I + 2] = '[');
    if Image AND NOT (gmoImages IN FOptions) then
    begin
      Inc(I, 2);
      Continue;
    end;
    if (Image AND (gmoImages IN FOptions)) OR ((C = '[') AND (gmoLinks IN FOptions) AND (ATarget = '')) then
    begin
      Open:=I + 1 + Ord(Image);
      Close:=Matching(Open, '[', ']');
      if Close > 0 then
      begin
        LabelText:=Copy(FSource, Open + 1, Close - Open - 1);
        if (gmoFootnotes IN FOptions) AND NOT Image AND (Copy(LabelText, 1, 1) = '^') AND (Length(LabelText) > 1) then
        begin
          Flush;
          Emit(I, Close, '[' + Copy(LabelText, 2, MaxInt) + ']', AStyles, '#fn-' + Copy(LabelText, 2, MaxInt));
          Advance(Close);
          Continue;
        end;
        Last:=Close;
        URL:='';
        if (Close < AStop) AND (FSource[Close + 1] = '(') then
        begin
          Last:=Matching(Close + 1, '(', ')');
          if Last > 0 then URL:=Destination(Copy(FSource, Close + 2, Last - Close - 2));
        end else
        begin
          Value:=LabelText;
          if (Close < AStop) AND (FSource[Close + 1] = '[') then
          begin
            J:=Matching(Close + 1, '[', ']');
            if J > 0 then
            begin
              Last:=J;
              if J > Close + 2 then Value:=Copy(FSource, Close + 2, J - Close - 2);
            end;
          end;
          URL:=FReferences.Values[Value];
        end;
        if URL <> '' then
        begin
          Flush;
          if Image then
          begin
            if LabelText = '' then LabelText:='[image]';
            Emit(I, Last, LabelText, AStyles + [gmsImage], ATarget, URL);
          end else
          begin
            ParseInline(Open, Close - 1, AStyles, URL, ADepth + 1);
            Group(I, Open, Close - 1, Last, True);
          end;
          Advance(Last);
          Continue;
        end;
      end;
    end;
    if CharInSet(C, ['*', '_', '`']) OR ((C = '~') AND (gmoStrike IN FOptions)) OR
      ((C = '=') AND (gmoHighlight IN FOptions)) then
    begin
      N:=1;
      while (I + N < AStop) AND (FSource[I + N + 1] = C) do Inc(N);
      Width:=N;
      if C <> '`' then Width:=Min(3, N);
      if (I + N >= AStop) OR (CharInSet(C, ['~', '=']) AND (N <> 2)) OR
        ((C <> '`') AND (FSource[I + N + 1] <= ' ')) OR
        ((C = '_') AND (I > AStart) AND IsWord(FSource[I])) then
      begin
        Inc(I, N);
        Continue;
      end;
      Mark:=Copy(FSource, I + 1, Width);
      J:=I + Width + 1;
      while J + Width <= AStop do
      begin
        if (C <> '`') AND (FSource[J + 1] = '\') then
        begin
          Inc(J, 2);
          Continue;
        end;
        if FSource[J + 1] = C then
        begin
          K:=J + 1;
          while (K < AStop) AND (FSource[K + 1] = C) do Inc(K);
          if ((C = '`') AND (K - J = Width)) OR ((C <> '`') AND (FSource[J] > ' ') AND
            ((K - J = Width) OR (K - J = 3)) AND ((C <> '_') OR (K = AStop) OR NOT IsWord(FSource[K + 1]))) then
          begin
            J:=K - Width;
            Break;
          end;
          J:=K;
        end else
        Inc(J);
      end;
      if (J + Width <= AStop) AND (Copy(FSource, J + 1, Width) = Mark) then
      begin
        Flush;
        Styles:=AStyles;
        case C of
          '~': Include(Styles, gmsStrike);
          '=': Include(Styles, gmsHighlight);
          '*', '_':
          begin
            if Width >= 2 then Include(Styles, gmsBold);
            if Width <> 2 then Include(Styles, gmsItalic);
          end;
        end;
        if C = '`' then Emit(I + Width, J, Copy(FSource, I + Width + 1, J - I - Width), Styles + [gmsCode], ATarget)
        else ParseInline(I + Width, J, Styles, ATarget, ADepth + 1);
        Group(I, I + Width, J, J + Width);
        Advance(J + Width);
      end else
      Inc(I, N);
    end else
    Inc(I);
  end;
  Flush;
end;

function Repeated(const S: String; AChars: TSysCharSet; AMin: Integer): Boolean;
var I: Integer;
begin
  Result:=(Length(S) >= AMin) AND CharInSet(S[1], AChars);
  if Result then
    for I:=2 to Length(S) do
      if S[I] <> S[1] then Exit(False);
end;

function NextPipe(const S: String; AStart: Integer): Integer;
var Code: Boolean;
begin
  Result:=AStart;
  Code:=False;
  while Result <= Length(S) do
  begin
    if S[Result] = '\' then Inc(Result)
    else if S[Result] = '`' then Code:=NOT Code
    else if (S[Result] = '|') AND NOT Code then Exit;
    Inc(Result);
  end;
  Result:=Length(S) + 1;
end;

function Columns(const S: String): String;
var I, J: Integer;
    Cell: String;
    Align: Char;
begin
  Result:='';
  if Pos('|', S) = 0 then Exit;
  I:=1 + Ord(S[1] = '|');
  while I <= Length(S) do
  begin
    J:=NextPipe(S, I);
    Cell:=Trim(Copy(S, I, J - I));
    if Cell = '' then Exit('');
    Align:='L';
    if Cell[Length(Cell)] = ':' then
    begin
      if Cell[1] = ':' then Align:='C' else Align:='R';
      Delete(Cell, Length(Cell), 1);
    end;
    if Copy(Cell, 1, 1) = ':' then Delete(Cell, 1, 1);
    if NOT Repeated(Cell, ['-'], 1) then Exit('');
    Result:=Result + Align;
    I:=J + 1;
  end;
end;

procedure TGuiMarkdownDocument.ParseBlocks;
type
  TLine = record
    FStart, FStop: Integer;
    FSkip, FCode: Boolean;
    FLanguage: String;
  end;
var Lines: array of TLine;
    J, K, L, Count, A, B, P, N, Start, Last, Spaces: Integer;
    S, Next, Fence, Language, Align, URL, Compact: String;
    E: TGuiMarkdownElement;
    Styles: TGuiMarkdownStyles;
  function LineText(AIndex: Integer): String;
  begin
    Result:=Copy(FSource, Lines[AIndex].FStart + 1, Lines[AIndex].FStop - Lines[AIndex].FStart);
  end;
  procedure TableRow;
  var Col, Left, Right, Stop: Integer;
  begin
    Left:=1 + Ord(S[1] = '|');
    for Col:=1 to Length(Align) do
    begin
      FColumn:=Col;
      if Col > 1 then FPlain:=FPlain + #9;
      Stop:=NextPipe(S, Left);
      Right:=Stop;
      while (Left < Right) AND (S[Left] <= ' ') do Inc(Left);
      while (Right > Left) AND (S[Right - 1] <= ' ') do Dec(Right);
      ParseInline(A + Left - 1, A + Right - 1, Styles, '', 0);
      Left:=Min(Length(S) + 1, Stop + 1);
    end;
  end;
begin
  Count:=0;
  Lines:=nil;
  Start:=0;
  Fence:='';
  Language:='';
  { Collect forward references without interpreting literal code. }
  repeat
    Last:=Start;
    while (Last < Length(FSource)) AND (FSource[Last + 1] <> #10) do Inc(Last);
    if Count = Length(Lines) then SetLength(Lines, Max(16, 2 * Count));
    Lines[Count].FStart:=Start;
    Lines[Count].FStop:=Last;
    S:=Trim(LineText(Count));
    if Fence <> '' then
    begin
      if Repeated(S, [Fence[1]], Length(Fence)) then
      begin
        Fence:='';
        Lines[Count].FSkip:=True;
      end else
      begin
        Lines[Count].FCode:=True;
        Lines[Count].FLanguage:=Language;
      end;
    end else
    if (Copy(S, 1, 3) = '```') OR (Copy(S, 1, 3) = '~~~') then
    begin
      N:=3;
      while (N < Length(S)) AND (S[N + 1] = S[1]) do Inc(N);
      Fence:=Copy(S, 1, N);
      Language:=Trim(Copy(S, N + 1, MaxInt));
      Lines[Count].FSkip:=True;
    end else
    if ((gmoLinks IN FOptions) OR (gmoImages IN FOptions)) AND
      (Copy(S, 1, 1) = '[') AND (Copy(S, 1, 2) <> '[^') AND (Pos(']:', S) > 2) AND
      (Copy(LineText(Count), 1, 4) <> '    ') then
    begin
      J:=Pos(']:', S);
      URL:=Destination(Copy(S, J + 2, MaxInt));
      if URL <> '' then
      begin
        FReferences.Values[Copy(S, 2, J - 2)]:=URL;
        Lines[Count].FSkip:=True;
      end;
    end;
    Start:=Last + 1;
    Inc(Count);
  until Last = Length(FSource);

  Align:='';
  for L:=0 to Count - 1 do
  begin
    if Lines[L].FSkip then Continue;
    E:=Default(TGuiMarkdownElement);
    E.FStart:=Lines[L].FStart;
    E.FStop:=Lines[L].FStop;
    E.FTask:=-1;
    E.FFirst:=FRunCount;
    if FCount > 0 then FPlain:=FPlain + #10;
    FColumn:=0;
    Styles:=[];
    S:=LineText(L);
    Spaces:=Length(S) - Length(TrimLeft(S));
    A:=E.Start + Spaces;
    B:=E.Stop;
    S:=TrimLeft(S);
    Next:='';
    if (L + 1 < Count) AND NOT Lines[L + 1].FSkip AND NOT Lines[L + 1].FCode then Next:=Trim(LineText(L + 1));
    if (Pos('|', S) = 0) OR Lines[L].FCode then Align:='';
    if (Align = '') AND (gmoTables IN FOptions) AND (Pos('|', S) > 0) AND NOT Lines[L].FCode then
    begin
      Align:=Columns(Next);
      if Align <> '' then
      begin
        E.FKind:=gmkTableHeader;
        Lines[L + 1].FSkip:=True;
        Include(Styles, gmsBold);
      end;
    end;
    if Align <> '' then
    begin
      if E.Kind <> gmkTableHeader then E.FKind:=gmkTableRow;
      E.FAlignment:=Align;
      S:=TrimRight(S);
      TableRow;
    end else
    if Lines[L].FCode then
    begin
      E.FKind:=gmkCode;
      E.FLanguage:=Lines[L].FLanguage;
      Emit(E.Start, B, LineText(L), [gmsCode]);
    end else
    begin
      while (A < B) AND (FSource[A + 1] = '>') do
      begin
        Inc(E.FIndent);
        E.FKind:=gmkQuote;
        Inc(A);
        if (A < B) AND (FSource[A + 1] = ' ') then Inc(A);
      end;
      S:=Copy(FSource, A + 1, B - A);
      Compact:=StringReplace(S, ' ', '', [rfReplaceAll]);
      N:=0;
      while (N < Length(S)) AND (S[N + 1] = '#') do Inc(N);
      P:=0;
      if (Length(S) > 1) AND CharInSet(S[1], ['*', '-', '+']) AND (S[2] = ' ') then P:=2
      else
      begin
        K:=0;
        while (K < Length(S)) AND CharInSet(S[K + 1], ['0'..'9']) do Inc(K);
        if (K > 0) AND (K + 2 <= Length(S)) AND CharInSet(S[K + 1], ['.', ')']) AND (S[K + 2] = ' ') then P:=K + 2;
      end;
      if (gmoFootnotes IN FOptions) AND (Copy(S, 1, 2) = '[^') AND (Pos(']:', S) > 3) then
      begin
        E.FKind:=gmkFootnote;
        J:=Pos(']:', S);
        E.FID:='#fn-' + Copy(S, 3, J - 3);
        Emit(A, A + J + 1, '[' + Copy(S, 3, J - 3) + ']', [gmsBold]);
        Inc(A, J + 1);
      end else
      if (Spaces >= 4) AND (P = 0) then
      begin
        E.FKind:=gmkCode;
        A:=E.Start + 4;
      end else
      if Repeated(Compact, ['-', '*', '_'], 3) then E.FKind:=gmkRule
      else if (N > 0) AND (N <= 6) AND ((N = Length(S)) OR (S[N + 1] = ' ')) then
      begin
        E.FKind:=gmkHeading;
        E.FLevel:=N;
        Inc(A, Min(N + 1, Length(S)));
        J:=B;
        while (J > A) AND (FSource[J] = '#') do Dec(J);
        if (J > A) AND (J < B) AND (FSource[J] = ' ') then B:=J - 1;
      end else
      if P > 0 then
      begin
        E.FKind:=gmkList;
        E.FLevel:=1 + Spaces DIV 2;
        if (gmoTasks IN FOptions) AND (P + 3 <= Length(S)) AND (S[P + 1] = '[') AND
          CharInSet(S[P + 2], [' ', 'x', 'X']) AND (S[P + 3] = ']') then
        begin
          E.FKind:=gmkTask;
          E.FTask:=A + P + 1;
          Inc(P, 3);
          if (P < Length(S)) AND (S[P + 1] = ' ') then Inc(P);
          Emit(A, A + P, Copy(S, E.TaskOffset - A, 3) + ' ', [gmsMarker]);
        end else
        if P = 2 then Emit(A, A + P, Entity('#8226') + ' ', [gmsMarker])
        else Emit(A, A + P, Copy(S, 1, P), [gmsMarker]);
        Inc(A, P);
      end else
      if (S <> '') AND Repeated(Next, ['=', '-'], 1) then
      begin
        E.FKind:=gmkHeading;
        E.FLevel:=1 + Ord(Next[1] = '-');
        Lines[L + 1].FSkip:=True;
        E.FStop:=Lines[L + 1].FStop;
      end;
      if E.Kind = gmkCode then Emit(A, B, Copy(FSource, A + 1, B - A), [gmsCode])
      else if E.Kind = gmkRule then Emit(A, B, Entity('#8212'), [gmsMarker])
      else
      begin
        if E.Kind = gmkHeading then Include(Styles, gmsBold);
        if (B > A) AND (FSource[B] = '\') AND (B < Length(FSource)) then Dec(B);
        ParseInline(A, B, Styles, '', 0);
      end;
    end;
    E.FContentStart:=A;
    E.FContentStop:=B;
    E.FCount:=FRunCount - E.FirstRun;
    if FCount = Length(FElements) then SetLength(FElements, Max(16, FCount * 2));
    FElements[FCount]:=E;
    Inc(FCount);
  end;
end;

end.
