unit FormDesigner.Code;

{ The Pascal unit of a form, which has the name of the XML file beside it. The
  designer keeps a field for each named control and a method for each event in it.
  All other code stays as it is, except that renamed controls, methods and forms
  are renamed there as well. }

interface

uses
  SysUtils, Generics.Collections, PasSDL3.GUI.Core, FormDesigner.Document;

type
  TNodeControl = function(ANode: TFormNode): TGuiControl of object;

  { Names of controls and methods by element ID. }
  TFormNames = TDictionary<String, String>;

  TFormCode = class
  private
    FText, FPlain, FUnitName, FClassName: String;
    FFields, FMethods, FSignatures: TArray<String>;
    FActions, FImages: TArray<String>;
    FRoot: TFormNode;
    FControl: TNodeControl;
    FEmbed: Boolean;
    procedure Collect(ANode: TFormNode);
    procedure AddMethod(const AName, ASignature: String);
    function NewUnit: String;
    procedure FindClass;
    procedure Rename(AOld: TFormNames);
    procedure Merge;
    procedure Replace(APosition, ALength: Integer; const AText: String);
    function Marker(const AName: String; ARequired: Boolean = True): Integer;
    procedure AddRoutine(const AName, ASignature, ABody, AHeading: String; AOverride: Boolean);
  public
    constructor Create(ARoot: TFormNode; AControl: TNodeControl);
    { AText is the present unit, or empty for a new one. AOld holds the names of
      the form that AText was written for. }
    function Update(const AText, AUnitName: String; AEmbed: Boolean; AOld: TFormNames): String;
    property FormClass: String read FClassName;
  end;

  { The unit in memory. Lines end with #10 here. }
  TFormUnit = class
  private
    FFileName, FBase, FText, FSaved, FClassName, FError: String;
    FEdited, FUnix: Boolean;
    FBytes, FMark: TBytes;
    FEncoding: TEncoding;
    FBaseNames, FTextNames, FSavedNames: TFormNames;
    function Encode(const AText: String): TBytes;
    procedure Decode(const ABytes: TBytes);
    function GetModified: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    { The unit belongs to the form as it is now. }
    procedure Load(const AFileName: String; ARoot: TFormNode);
    { Takes the file again and drops what was typed since. }
    procedure Reload;
    function DiskChanged: Boolean;
    { Text typed by the user. }
    procedure Edit(const AText: String);
    { Brings the text up to date with the form. Error tells why it failed. }
    procedure Adapt(ARoot: TFormNode; AControl: TNodeControl; const AUnitName: String; AEmbed: Boolean);
    procedure Save(const AFileName: String);
    { The offset of the first line in the body of a method, or -1. }
    function BodyOf(const AMethod: String): Integer;
    { Methods of the form class with these parameters. }
    function Methods(const ASignature: String): TArray<String>;
    property FileName: String read FFileName;
    property Text: String read FText;
    property FormClass: String read FClassName;
    property Error: String read FError;
    property Edited: Boolean read FEdited;
    property Modified: Boolean read GetModified;
  end;

{ A free method name such as SaveButtonClick. }
function HandlerName(ARoot, ANode: TFormNode; const AEvent: String): String;
{ How many events a method handles. }
function EventNodes(ANode: TFormNode; const AMethod: String): Integer;
{ The class that declares the events of an element. }
function ElementOwner(ANode: TFormNode; AControl: TGuiControl): TClass;
{ A name that Pascal accepts for a method or a field. }
function PascalName(const AName: String): Boolean;
function PascalUnitName(const AName: String): Boolean;
{ Writes a resource file that holds the XML under the name of the form class. }
procedure SaveFormResource(const AFileName, AClassName, AXml: String);
{ Writes a file in one step, so that a failure leaves the old one alone. }
procedure ReplaceFile(const AFileName: String; const ABytes: TBytes);

implementation

uses
  Classes, StrUtils, IOUtils, RegularExpressions, Winapi.Windows, PasSDL3.GUI, PasSDL3.GUI.Loader.XML, PasSDL3.GUI.Loader.Properties,
  FormDesigner.Catalog, FormDesigner.Inspector;

const
  NL = #10;
  MARK_FIELDS = 'Form Designer: controls';
  MARK_END = 'Form Designer: end';
  MARK_METHODS = 'Form Designer: events';
  MARK_SOURCE = 'Form Designer: form';
  RESERVED = '|and|array|as|asm|begin|case|class|const|constructor|destructor|dispinterface|div|do|downto|else|end|except|exports|file|' +
    'finalization|finally|for|function|goto|if|implementation|in|inherited|initialization|inline|interface|is|label|library|mod|nil|not|' +
    'object|of|or|packed|procedure|program|property|raise|record|repeat|resourcestring|set|shl|shr|string|then|threadvar|to|try|type|' +
    'unit|until|uses|var|while|with|xor|';

function PascalName(const AName: String): Boolean;
begin
  Result:=IsValidIdent(AName) AND (Pos('|' + LowerCase(AName) + '|', RESERVED) = 0);
end;

function PascalUnitName(const AName: String): Boolean;
var
  Part: String;
begin
  Result:=AName <> '';
  for Part IN AName.Split(['.']) do
    Result:=Result AND PascalName(Part);
end;

procedure ReplaceFile(const AFileName: String; const ABytes: TBytes);
begin
  TFile.WriteAllBytes(AFileName + '.tmp', ABytes);
  if NOT MoveFileEx(PChar(AFileName + '.tmp'), PChar(AFileName), MOVEFILE_REPLACE_EXISTING) then
    RaiseLastOSError;
end;

procedure SaveFormResource(const AFileName, AClassName, AXml: String);
var
  Bytes, Data, Name: TBytes;

  procedure Put(const AValues: array of Cardinal);
  var
    Value: Cardinal;
    I: Integer;
  begin
    for Value IN AValues do
      for I:=0 to 3 do
        Bytes:=Bytes + [Byte(Value SHR (I * 8))];
  end;

  procedure Pad(var AData: TBytes);
  begin
    while Length(AData) MOD 4 <> 0 do
      AData:=AData + [0];
  end;

begin
  Data:=TEncoding.UTF8.GetBytes(AXml);
  Name:=TEncoding.Unicode.GetBytes(UpperCase(AClassName) + '.XML' + #0);
  Pad(Name);
  Bytes:=nil;
  { An empty entry marks a 32-bit resource file. RCDATA is type 10. }
  Put([0, 32, $FFFF, $FFFF, 0, 0, 0, 0]);
  Put([Length(Data), 28 + Length(Name), $000AFFFF]);
  Bytes:=Bytes + Name;
  Put([0, $1030, 0, 0]);
  Bytes:=Bytes + Data;
  Pad(Bytes);
  if FileExists(AFileName) AND (TEncoding.ANSI.GetString(TFile.ReadAllBytes(AFileName)) = TEncoding.ANSI.GetString(Bytes)) then
    Exit;
  ReplaceFile(AFileName, Bytes);
end;

{ The text with comments and strings blanked, so that positions still match. }
function Blank(const AText: String): String;
var
  I, Stop: Integer;

  procedure Wipe(const AEnd: String; AFrom, AKeep: Integer);
  begin
    Stop:=PosEx(AEnd, AText, AFrom);
    if Stop = 0 then
      Stop:=Length(AText) + 1
    else
      Stop:=Stop + Length(AEnd) - AKeep;
    while I < Stop do
    begin
      if NOT CharInSet(Result[I], [#13, #10]) then
        Result[I]:=' ';
      Inc(I);
    end;
  end;

begin
  Result:=AText;
  I:=1;
  while I <= Length(AText) do
    if AText[I] = '{' then
      Wipe('}', I + 1, 0)
    else
    if (AText[I] = '(') AND (Copy(AText, I, 2) = '(*') then
      Wipe('*)', I + 2, 0)
    else
    if (AText[I] = '/') AND (Copy(AText, I, 2) = '//') then
      Wipe(#10, I + 2, 1)
    else
    if AText[I] = '''' then
      Wipe('''', I + 1, 0)
    else
      Inc(I);
end;

function EventNodes(ANode: TFormNode; const AMethod: String): Integer;
var
  I: Integer;
  Prop: TFormProp;
begin
  Result:=0;
  for Prop IN NodeProps(ANode) do
    if (Prop.Kind = fpkEvent) AND SameText(ANode[Prop.Name], AMethod) then
      Inc(Result);
  for I:=0 to ANode.Count - 1 do
    Result:=Result + EventNodes(ANode.Children[I], AMethod);
end;

function ElementOwner(ANode: TFormNode; AControl: TGuiControl): TClass;
begin
  if Assigned(AControl) then
    Result:=AControl.ClassType
  else
  if SameText(ANode.Kind, 'menuitem') then
    Result:=TGuiMenuItem
  else
  if SameText(ANode.Kind, 'tool') then
    Result:=TGuiToolButton
  else
    Result:=TGuiXmlLoader.ElementClass(ANode.Kind);
end;

function HandlerName(ARoot, ANode: TFormNode; const AEvent: String): String;
var
  Base: String;
  C: Char;
  Number: Integer;
begin
  Base:=ANode['name'];
  if NOT IsValidIdent(Base) then
  begin
    { Menu items have no name. Their caption says it as well. }
    Base:='';
    for C IN ANode.ValueDef('caption', ANode.Kind) do
      if CharInSet(C, ['A'..'Z', 'a'..'z', '0'..'9']) then
        Base:=Base + C;
    if (Base = '') OR CharInSet(Base[1], ['0'..'9']) then
      Base:=ANode.Kind + Base;
    Base[1]:=UpCase(Base[1]);
  end;
  if StartsText('on', AEvent) then
    Base:=Base + Copy(AEvent, 3, MaxInt)
  else
    Base:=Base + AEvent;
  Result:=Base;
  Number:=1;
  while EventNodes(ARoot, Result) > 0 do
  begin
    Inc(Number);
    Result:=Base + IntToStr(Number);
  end;
end;

{ TFormCode }

constructor TFormCode.Create(ARoot: TFormNode; AControl: TNodeControl);
begin
  inherited Create;
  FRoot:=ARoot;
  FControl:=AControl;
end;

procedure TFormCode.AddMethod(const AName, ASignature: String);
var
  I: Integer;
begin
  if NOT PascalName(AName) then
    raise EArgumentException.CreateFmt('"%s" is not a valid method name', [AName]);
  for I:=0 to High(FMethods) do
    if SameText(FMethods[I], AName) then
    begin
      if FSignatures[I] <> ASignature then
        raise EArgumentException.CreateFmt('%s handles events with different parameters', [AName]);
      Exit;
    end;
  FMethods:=FMethods + [AName];
  FSignatures:=FSignatures + [ASignature];
end;

procedure TFormCode.Collect(ANode: TFormNode);
var
  Control: TGuiControl;
  Owner: TClass;
  Prop: TFormProp;
  Found: TGuiXmlProperty;
  Value: String;
  I: Integer;
begin
  Control:=FControl(ANode);
  Owner:=ElementOwner(ANode, Control);
  { Fields hold what a search from the root finds under the name. }
  if (ANode <> FRoot) AND Assigned(Owner) AND Owner.InheritsFrom(TGuiControl) AND IsValidIdent(ANode['name']) AND
    Assigned(FControl(FRoot)) AND (SameText(ANode.Kind, 'tool') OR (Assigned(Control) AND
    (GuiXmlFindControl(FControl(FRoot), ANode['name']) = Control))) then
    FFields:=FFields + ['F' + ANode['name'] + ': ' + Owner.ClassName + ';'];
  for Prop IN NodeProps(ANode) do
  begin
    Value:=Trim(ANode[Prop.Name]);
    if Value = '' then
      Continue;
    case Prop.Kind of
      fpkEvent:
        if Assigned(Owner) then
          for Found IN TGuiXmlProperties.List(Owner) do
            if SameText(Found.Name, Prop.Name) then
              AddMethod(Value, Found.Signature);
      fpkAction:
        if NOT MatchText(Value, FActions) then
          FActions:=FActions + [Value];
      fpkImage:
        if (Value[1] <> '#') AND NOT SameText(Value, 'none') then
        begin
          Value:=Trim(Value.Split([';'])[0]);
          if NOT MatchText(Value, FImages) then
            FImages:=FImages + [Value];
        end;
    end;
  end;
  for I:=0 to ANode.Count - 1 do
    if ANode.Children[I].Kind <> COMMENT_KIND then
      Collect(ANode.Children[I]);
end;

function TFormCode.NewUnit: String;
var
  Name: String;
begin
  Name:=FRoot['name'];
  if NOT IsValidIdent(Name) then
    Name:='Form1';
  Result:='unit ' + FUnitName + ';' + NL + NL +
    'interface' + NL + NL +
    'uses' + NL +
    '  Classes, PasSDL3.GUI, PasSDL3.GUI.Loader.Form;' + NL + NL +
    'type' + NL +
    '  T' + Name + ' = class(TGuiXmlForm)' + NL +
    '  protected' + NL +
    '    { ' + MARK_FIELDS + '. This list is rewritten. }' + NL +
    '    { ' + MARK_END + ' }' + NL +
    '  public' + NL +
    '    { ' + MARK_METHODS + '. New methods are added above this line. }' + NL +
    '  end;' + NL + NL +
    'implementation' + NL + NL +
    'end.' + NL;
end;

procedure TFormCode.Replace(APosition, ALength: Integer; const AText: String);
begin
  FText:=Copy(FText, 1, APosition - 1) + AText + Copy(FText, APosition + ALength, MaxInt);
  FPlain:=Blank(FText);
end;

{ The position of the line that holds a marker. }
function TFormCode.Marker(const AName: String; ARequired: Boolean): Integer;
begin
  Result:=Pos(AName, FText);
  if Result = 0 then
  begin
    if ARequired then
      raise EArgumentException.CreateFmt('The unit has no line with "%s". Put it back into the form class.', [AName]);
    Exit;
  end;
  while (Result > 1) AND (FText[Result - 1] <> #10) do
    Dec(Result);
end;

procedure TFormCode.AddRoutine(const AName, ASignature, ABody, AHeading: String; AOverride: Boolean);
var
  Head, Tail, Line: String;
  Start, Finish: Integer;
  Match: TMatch;
begin
  Head:='procedure ';
  Tail:=ASignature;
  if ASignature.Substring(ASignature.LastIndexOf(')') + 1).Trim <> '' then
    Head:='function ';
  Match:=TRegEx.Match(FPlain, '\b' + FClassName + '\s*=\s*class\b', [roIgnoreCase]);
  Start:=Match.Index;
  Finish:=TRegEx.Match(FPlain, '^\s*implementation\b', [roIgnoreCase, roMultiLine]).Index;
  if NOT TRegEx.IsMatch(Copy(FPlain, Start, Finish - Start), '\b(procedure|function)\s+' + AName + '\b', [roIgnoreCase]) then
  begin
    Line:='    ' + Head + AName + Tail + ';';
    if AOverride then
      Line:=Line + ' override;';
    Replace(Marker(MARK_METHODS), 0, Line + NL);
  end;
  if TRegEx.IsMatch(FPlain, '\b(procedure|function)\s+' + FClassName + '\s*\.\s*' + AName + '\b', [roIgnoreCase]) then
    Exit;
  { After the last routine, before the closing sections of the unit. }
  Finish:=TRegEx.Match(FPlain, '^\s*implementation\b', [roIgnoreCase, roMultiLine]).Index;
  Match:=TRegEx.Match(FPlain.Substring(Finish), '^[ \t]*(initialization\b|finalization\b|end\s*\.)', [roIgnoreCase, roMultiLine]);
  if NOT Match.Success then
    raise EArgumentException.Create('The unit has no closing end');
  Replace(Finish + Match.Index, 0, Head + FClassName + '.' + AName + Tail + ';' + NL + 'begin' + NL + AHeading + ABody + 'end;' + NL + NL);
end;

{ The class around the markers may have a name of its own. }
procedure TFormCode.FindClass;
var
  Match, Last: TMatch;
begin
  Last:=Default(TMatch);
  for Match IN TRegEx.Matches(Copy(FPlain, 1, Marker(MARK_FIELDS)), '(\w+)\s*=\s*class\b', [roIgnoreCase]) do
    Last:=Match;
  if NOT Last.Success then
    raise EArgumentException.Create('The unit has no form class before its list of controls');
  FClassName:=Last.Groups[1].Value;
end;

{ Follows names that changed in the form since the text was written. }
procedure TFormCode.Rename(AOld: TFormNames);
var
  Plan, Known: TDictionary<String, String>;
  Words: TMatchCollection;
  Match: TMatch;
  Changed: TStringBuilder;
  Name, List: String;
  Position: Integer;

  procedure Add(const AFrom, ATo: String);
  begin
    if (AFrom <> ATo) AND Known.ContainsKey(LowerCase(AFrom)) then
      Plan.TryAdd(LowerCase(AFrom), ATo);
  end;

  procedure Visit(ANode: TFormNode);
  var
    Old: String;
    Prop: TFormProp;
    I: Integer;
  begin
    if IsValidIdent(ANode['name']) AND AOld.TryGetValue(IntToStr(ANode.ID), Old) then
      if ANode = FRoot then
      begin
        if SameText(FClassName, 'T' + Old) then
          Add('T' + Old, 'T' + ANode['name']);
      end else
      if TRegEx.IsMatch(List, '\bF' + Old + '\s*:', [roIgnoreCase]) then
        Add('F' + Old, 'F' + ANode['name']);
    for Prop IN NodeProps(ANode) do
      if (Prop.Kind = fpkEvent) AND PascalName(ANode[Prop.Name]) AND
        AOld.TryGetValue(IntToStr(ANode.ID) + '.' + Prop.Name, Old) AND
        (SameText(Old, ANode[Prop.Name]) OR (EventNodes(FRoot, Old) = 0)) then
        Add(Old, ANode[Prop.Name]);
    for I:=0 to ANode.Count - 1 do
      Visit(ANode.Children[I]);
  end;

begin
  Plan:=TDictionary<String, String>.Create;
  Known:=TDictionary<String, String>.Create;
  Changed:=TStringBuilder.Create;
  try
    Words:=TRegEx.Matches(FPlain, '(*UCP)[^\W\d]\w*');
    for Match IN Words do
      Known.TryAdd(LowerCase(Match.Value), Match.Value);
    List:=Copy(FText, Marker(MARK_FIELDS), Marker(MARK_END) - Marker(MARK_FIELDS));
    Visit(FRoot);
    { A name that is taken already stays with its owner. }
    for Name IN Plan.Keys.ToArray do
      if NOT SameText(Name, Plan[Name]) AND Known.ContainsKey(LowerCase(Plan[Name])) AND NOT Plan.ContainsKey(LowerCase(Plan[Name])) then
        Plan.Remove(Name);
    if Plan.Count = 0 then
      Exit;
    Position:=1;
    for Match IN Words do
      if Plan.TryGetValue(LowerCase(Match.Value), Name) then
      begin
        Changed.Append(Copy(FText, Position, Match.Index - Position)).Append(Name);
        Position:=Match.Index + Match.Length;
      end;
    Replace(1, Length(FText), Changed.ToString + Copy(FText, Position, MaxInt));
    FindClass;
  finally
    Changed.Free;
    Known.Free;
    Plan.Free;
  end;
end;

procedure TFormCode.Merge;
var
  Match: TMatch;
  Start, Finish, I: Integer;
  Line, Body: String;
begin
  Marker(MARK_METHODS);
  Match:=TRegEx.Match(FPlain, '^\s*implementation\b', [roIgnoreCase, roMultiLine]);
  if NOT Match.Success then
    raise EArgumentException.Create('The unit has no implementation');

  { How the form gets into the program. }
  if FEmbed then
    Line:='{$R *.xml.res} { ' + MARK_SOURCE + '. Load takes it from inside the program. }' + NL
  else
    Line:='{ ' + MARK_SOURCE + '. Load reads ' + FUnitName + '.xml beside the program. }' + NL;
  Start:=Marker(MARK_SOURCE, False);
  if Start > 0 then
    Replace(Start, PosEx(#10, FText + #10, Start) + 1 - Start, Line)
  else
    Replace(Match.Index + Match.Length, 0, NL + NL + Line.TrimRight);

  Start:=PosEx(#10, FText, Marker(MARK_FIELDS)) + 1;
  Finish:=Marker(MARK_END);
  if Finish < Start then
    raise EArgumentException.Create('The end of the list of controls comes before its start');
  Line:='';
  for I:=0 to High(FFields) do
    Line:=Line + '    ' + FFields[I] + NL;
  Replace(Start, Finish - Start, Line);

  for I:=0 to High(FMethods) do
  begin
    Body:=NL;
    Line:=FSignatures[I].Substring(FSignatures[I].LastIndexOf(')') + 1).Replace(':', '').Trim;
    if Line <> '' then
      Body:='  Result:=Default(' + Line + ');' + NL;
    AddRoutine(FMethods[I], FSignatures[I], Body, '', False);
  end;
  if Length(FActions) > 0 then
    AddRoutine('ResolveAction', '(const AID: String): TGuiAction', '  Result:=nil;' + NL,
      '  { Return your action for: ' + String.Join(', ', FActions) + ' }' + NL, True);
  if Length(FImages) > 0 then
    AddRoutine('ResolveImage', '(const AName: String): TGuiDrawable', '  Result:=GuiEmptyDrawable;' + NL,
      '  { Load and return the image file AName, for example with GuiImageDrawable. }' + NL, True);
end;

function TFormCode.Update(const AText, AUnitName: String; AEmbed: Boolean; AOld: TFormNames): String;
var
  Match: TMatch;
begin
  FFields:=nil;
  FMethods:=nil;
  FSignatures:=nil;
  FActions:=nil;
  FImages:=nil;
  FUnitName:=AUnitName;
  FEmbed:=AEmbed;
  Collect(FRoot);
  FText:=AText;
  if Trim(FText) = '' then
    FText:=NewUnit;
  FPlain:=Blank(FText);
  Match:=TRegEx.Match(FPlain, '^\s*unit\s+([\w.]+)\s*;', [roIgnoreCase]);
  if NOT Match.Success then
    raise EArgumentException.Create('This is not a Pascal unit');
  if Match.Groups[1].Value <> AUnitName then
    Replace(Match.Groups[1].Index, Match.Groups[1].Length, AUnitName);
  FindClass;
  Rename(AOld);
  Merge;
  Result:=FText;
end;

{ TFormUnit }

procedure ReadNames(ANode: TFormNode; ANames: TFormNames);
var
  Prop: TFormProp;
  I: Integer;
begin
  if ANode['name'] <> '' then
    ANames.AddOrSetValue(IntToStr(ANode.ID), ANode['name']);
  for Prop IN NodeProps(ANode) do
    if (Prop.Kind = fpkEvent) AND (ANode[Prop.Name] <> '') then
      ANames.AddOrSetValue(IntToStr(ANode.ID) + '.' + Prop.Name, ANode[Prop.Name]);
  for I:=0 to ANode.Count - 1 do
    ReadNames(ANode.Children[I], ANames);
end;

procedure CopyNames(AFrom, ATo: TFormNames);
var
  Key: String;
begin
  ATo.Clear;
  for Key IN AFrom.Keys do
    ATo.Add(Key, AFrom[Key]);
end;

constructor TFormUnit.Create;
begin
  inherited;
  FBaseNames:=TFormNames.Create;
  FTextNames:=TFormNames.Create;
  FSavedNames:=TFormNames.Create;
  Clear;
end;

destructor TFormUnit.Destroy;
begin
  FBaseNames.Free;
  FTextNames.Free;
  FSavedNames.Free;
  inherited;
end;

procedure TFormUnit.Clear;
begin
  FFileName:='';
  FBase:='';
  FText:='';
  FSaved:='';
  FClassName:='';
  FError:='';
  FEdited:=False;
  FUnix:=False;
  FBytes:=nil;
  FMark:=nil;
  FEncoding:=TEncoding.UTF8;
  FBaseNames.Clear;
  FTextNames.Clear;
  FSavedNames.Clear;
end;

function TFormUnit.GetModified: Boolean;
begin
  Result:=FText <> FSaved;
end;

function SameBytes(const A, B: TBytes): Boolean;
begin
  Result:=(Length(A) = Length(B)) AND ((Length(A) = 0) OR CompareMem(@A[0], @B[0], Length(A)));
end;

{ Keeps the encoding. Files without a mark are UTF-8 if they can be, else ANSI. }
procedure TFormUnit.Decode(const ABytes: TBytes);
var
  Strict: TEncoding;
  Skip: Integer;
  Source: String;
begin
  Strict:=TMBCSEncoding.Create(CP_UTF8, MB_ERR_INVALID_CHARS, 0);
  try
    FEncoding:=nil;
    Skip:=TEncoding.GetBufferEncoding(ABytes, FEncoding, Strict);
    FMark:=Copy(ABytes, 0, Skip);
    try
      Source:=FEncoding.GetString(ABytes, Skip, Length(ABytes) - Skip);
      if FEncoding = Strict then
        FEncoding:=TEncoding.UTF8;
    except
      on EEncodingError do
      begin
        FEncoding:=TEncoding.ANSI;
        Source:=FEncoding.GetString(ABytes);
      end;
    end;
  finally
    Strict.Free;
  end;
  FBytes:=ABytes;
  FBase:=Source.Replace(#13#10, #10).Replace(#13, #10);
  FUnix:=(Pos(#10, Source) > 0) AND (Pos(#13, Source) = 0);
  if NOT SameBytes(Encode(FBase), ABytes) AND (Source.Replace(#13#10, #10).Replace(#10, #13#10) = Source) then
    raise EArgumentException.Create('The encoding of the unit is not clear. Save it as UTF-8 first.');
  FText:=FBase;
  FSaved:=FBase;
  FEdited:=False;
  FError:='';
end;

function TFormUnit.Encode(const AText: String): TBytes;
var
  Source: String;
begin
  Source:=AText;
  if NOT FUnix then
    Source:=Source.Replace(#10, #13#10);
  { Characters that the old encoding lacks need another one. }
  if (FEncoding <> TEncoding.UTF8) AND (FEncoding.GetString(FEncoding.GetBytes(Source)) <> Source) then
  begin
    FEncoding:=TEncoding.UTF8;
    FMark:=FEncoding.GetPreamble;
  end;
  if (Length(FBytes) = 0) AND (TEncoding.ASCII.GetString(TEncoding.ASCII.GetBytes(Source)) <> Source) then
    FMark:=FEncoding.GetPreamble;
  Result:=Copy(FMark) + FEncoding.GetBytes(Source);
end;

procedure TFormUnit.Load(const AFileName: String; ARoot: TFormNode);
begin
  Clear;
  Decode(TFile.ReadAllBytes(AFileName));
  FFileName:=AFileName;
  ReadNames(ARoot, FBaseNames);
  CopyNames(FBaseNames, FTextNames);
  CopyNames(FBaseNames, FSavedNames);
end;

procedure TFormUnit.Reload;
begin
  Decode(TFile.ReadAllBytes(FFileName));
  CopyNames(FSavedNames, FBaseNames);
  CopyNames(FSavedNames, FTextNames);
end;

function TFormUnit.DiskChanged: Boolean;
begin
  Result:=(FFileName <> '') AND FileExists(FFileName) AND NOT SameBytes(TFile.ReadAllBytes(FFileName), FBytes);
end;

procedure TFormUnit.Edit(const AText: String);
begin
  FText:=AText.Replace(#13#10, #10);
  FBase:=FText;
  FEdited:=True;
  CopyNames(FTextNames, FBaseNames);
end;

procedure TFormUnit.Adapt(ARoot: TFormNode; AControl: TNodeControl; const AUnitName: String; AEmbed: Boolean);
var
  Code: TFormCode;
begin
  FError:='';
  Code:=TFormCode.Create(ARoot, AControl);
  try
    try
      FText:=Code.Update(FBase, AUnitName, AEmbed, FBaseNames);
      FClassName:=Code.FormClass;
      FTextNames.Clear;
      ReadNames(ARoot, FTextNames);
    except
      on E: Exception do
      begin
        FError:=E.Message;
        FText:=FBase;
        CopyNames(FBaseNames, FTextNames);
      end;
    end;
  finally
    Code.Free;
  end;
end;

procedure TFormUnit.Save(const AFileName: String);
var
  Bytes: TBytes;
begin
  if Modified OR NOT SameText(AFileName, FFileName) OR NOT FileExists(AFileName) then
  begin
    Bytes:=Encode(FText);
    ReplaceFile(AFileName, Bytes);
    FBytes:=Bytes;
  end;
  FFileName:=AFileName;
  FBase:=FText;
  FSaved:=FText;
  FEdited:=False;
  CopyNames(FTextNames, FBaseNames);
  CopyNames(FTextNames, FSavedNames);
end;

function TFormUnit.BodyOf(const AMethod: String): Integer;
var
  Match: TMatch;
begin
  Result:=-1;
  Match:=TRegEx.Match(Blank(FText), '\b(procedure|function)\s+' + FClassName + '\s*\.\s*' + AMethod + '\b.*?\bbegin\b',
    [roIgnoreCase, roSingleLine]);
  if Match.Success then
    Result:=PosEx(#10, FText + #10, Match.Index + Match.Length);
end;

function TFormUnit.Methods(const ASignature: String): TArray<String>;
var
  Match: TMatch;
  Source: String;
  Start: Integer;

  { The types alone. Names of parameters may differ. }
  function Types(const AText: String): String;
  begin
    Result:=LowerCase(TRegEx.Replace(TRegEx.Replace(AText, '\w+\s*:', ':'), '\s+', ''));
  end;

begin
  Result:=nil;
  Source:=Blank(FText);
  Match:=TRegEx.Match(Source, '\b' + FClassName + '\s*=\s*class\b', [roIgnoreCase]);
  if (FClassName = '') OR NOT Match.Success then
    Exit;
  Start:=Match.Index;
  Match:=TRegEx.Match(Source.Substring(Start), '^\s*end\s*;', [roIgnoreCase, roMultiLine]);
  Source:=Copy(Source, Start, Match.Index);
  for Match IN TRegEx.Matches(Source, '\b(?:procedure|function)\s+(\w+)\s*((?:\([^)]*\))?\s*(?::\s*\w+)?)\s*;', [roIgnoreCase]) do
    if Types(Match.Groups[2].Value) = Types(ASignature) then
      Result:=Result + [Match.Groups[1].Value];
end;

end.
