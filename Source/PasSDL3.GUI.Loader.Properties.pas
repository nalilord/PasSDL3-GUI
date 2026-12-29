unit PasSDL3.GUI.Loader.Properties;

{ Writes, reads and lists the public properties of controls as text. The XML
  loader uses it for every attribute without rules of its own, so a property
  added to a control can be set from a layout file without changing the loader. }

interface

uses
  Classes,
  SysUtils,
  TypInfo,
  System.Rtti,
  Generics.Collections,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Actions;

type
  TGuiXmlActionResolver = function(const AID: String): TGuiAction of object;
  TGuiXmlImageResolver = function(const AName: String): TGuiDrawable of object;

  TGuiXmlPropertyKind = (gxkText, gxkInteger, gxkFloat, gxkBoolean, gxkEnum, gxkSet, gxkColor, gxkList, gxkDate, gxkNumbers,
    gxkImage, gxkAction, gxkControl, gxkEvent);

  TGuiXmlProperty = record
  private
    FName: String;
    FOwner: String;
    FKind: TGuiXmlPropertyKind;
    FChoices: TArray<String>;
    FTypeName: String;
    FSignature: String;
  public
    { The attribute name. Members of a style read style.cornerRadius. }
    property Name: String read FName;
    { The class that declares the property. }
    property Owner: String read FOwner;
    property Kind: TGuiXmlPropertyKind read FKind;
    { The values of an enumeration or a set. }
    property Choices: TArray<String> read FChoices;
    property TypeName: String read FTypeName;
    { The parameters and the result of an event, as in (Sender: TGuiControl). }
    property Signature: String read FSignature;
  end;

  TGuiXmlProperties = class
  private type
    TReference = record
    private
      FTarget: TObject;
      FPath: String;
      FName: String;
    end;
  private
    FReferences: TList<TReference>;
    FOnResolveAction: TGuiXmlActionResolver;
    FOnResolveImage: TGuiXmlImageResolver;
    FEventTarget: TObject;
    function Convert(AType: TRttiType; const AText: String): TValue;
    function EventValue(AType: TRttiType; const AMethod: String): TValue;
    function ImageValue(const AText: String): TGuiDrawable;
  public
    constructor Create;
    destructor Destroy; override;
    { Sets a property, or a member of one such as style.cornerRadius. Returns
      False when there is no such property and raises when the value is wrong.
      Colors, padding and other values a theme would replace stay in force when
      one is applied. AThemedOnly leaves all other properties alone. }
    function Write(AObject: TObject; const APath, AText: String; AThemedOnly: Boolean = False): Boolean;
    { Connects properties that name another control. Call it after loading. }
    procedure ResolveReferences(ARoot: TGuiControl);
    procedure ClearReferences;
    { Puts the controls below ARoot into fields of the event target. SaveButton
      goes to a field called FSaveButton or SaveButton. }
    procedure AssignFields(ARoot: TGuiControl);
    class function Read(AObject: TObject; const APath: String; out AText: String): Boolean;
    class function List(AClass: TClass): TArray<TGuiXmlProperty>;
    property OnResolveAction: TGuiXmlActionResolver read FOnResolveAction write FOnResolveAction;
    property OnResolveImage: TGuiXmlImageResolver read FOnResolveImage write FOnResolveImage;
    { Public methods of this object answer event attributes. Without a target
      they are ignored. }
    property EventTarget: TObject read FEventTarget write FEventTarget;
  end;

{ Splits entries at |. Write \| for the character itself. }
function GuiXmlListText(const AValue: String): String;
function GuiXmlListValue(const ALines: String): String;
{ Reads Ctrl+Shift+S. The inverse of TGuiHotkeyEdit.FormatShortcut. }
function GuiXmlParseShortcut(const AText: String; out AKey: Integer; out AModifiers: TGuiEventModifiers): Boolean;
function GuiXmlFindControl(ARoot: TGuiControl; const AName: String): TGuiControl;
{ The ordinal of an enumeration value written as center or ghtaCenter. }
function GuiXmlChoice(AInfo: PTypeInfo; const AText: String): Integer;

implementation

uses
  Math, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Controls.Dates, PasSDL3.GUI.Controls.Hotkeys;

const
  { Interaction state, and properties the loader reads under another name. }
  HIDDEN = '|hovered|pressed|focused|focusvisible|parent|data|valuelink|bounds|selection|activetab|overrides|modalresult|';
  ALIASED = '|styleclass|fontname|';
  { Numbers a theme sets. Colors, boxes and images always count as themed. }
  THEMED = '|itemheight|rowheight|headerheight|lineheight|borderwidth|textoffset|tabheight|';

type
  { Values from the layout file outrank the theme, whenever it is applied. }
  TLastingValues = class(TGuiControlOverrides)
  private
    FPaths: TArray<String>;
    FValues: TArray<TValue>;
  public
    procedure Add(const APath: String; const AValue: TValue);
    procedure Apply(AControl: TGuiControl); override;
  end;

var
  Rtti: TRttiContext;

function GuiXmlListText(const AValue: String): String;
begin
  Result:=StringReplace(AValue, '\|', #1, [rfReplaceAll]);
  Result:=StringReplace(Result, '|', #10, [rfReplaceAll]);
  Result:=StringReplace(Result, #1, '|', [rfReplaceAll]);
end;

function GuiXmlListValue(const ALines: String): String;
begin
  Result:=StringReplace(ALines, #13, '', [rfReplaceAll]);
  while (Result <> '') AND (Result[Length(Result)] = #10) do
    Delete(Result, Length(Result), 1);
  Result:=StringReplace(Result, '|', '\|', [rfReplaceAll]);
  Result:=StringReplace(Result, #10, '|', [rfReplaceAll]);
end;

function GuiXmlParseShortcut(const AText: String; out AKey: Integer; out AModifiers: TGuiEventModifiers): Boolean;
var
  Part: String;
  Key: Integer;

  function Named(AFirst, ALast: Integer): Integer;
  begin
    for Result:=AFirst to ALast do
      if SameText(TGuiHotkeyEdit.FormatShortcut(Result, []), Part) then
        Exit;
    Result:=0;
  end;

begin
  AKey:=0;
  AModifiers:=[];
  Result:=Trim(AText) = '';
  for Part IN AText.Replace(' ', '').Split(['+'], TStringSplitOptions.ExcludeEmpty) do
    if SameText(Part, 'Ctrl') then
      Include(AModifiers, gemCtrl)
    else
    if SameText(Part, 'Primary') then
      Include(AModifiers, gemPrimary)
    else
    if SameText(Part, 'Meta') OR SameText(Part, 'Cmd') then
      Include(AModifiers, gemMeta)
    else
    if SameText(Part, 'Shift') then
      Include(AModifiers, gemShift)
    else
    if SameText(Part, 'Alt') then
      Include(AModifiers, gemAlt)
    else
    begin
      Key:=Named(1, 127);
      if Key = 0 then
        Key:=Named($40000000, $400000FF);
      AKey:=Key;
      Result:=Key <> 0;
    end;
end;

function GuiXmlFindControl(ARoot: TGuiControl; const AName: String): TGuiControl;
var
  I: Integer;
begin
  Result:=nil;
  if SameText(ARoot.Name, AName) then
    Exit(ARoot);
  for I:=0 to ARoot.ChildCount - 1 do
  begin
    Result:=GuiXmlFindControl(ARoot.Children[I], AName);
    if Assigned(Result) then
      Exit;
  end;
end;

function Listed(const AList, AName: String): Boolean;
begin
  Result:=Pos('|' + LowerCase(AName) + '|', AList) > 0;
end;

function AttributeName(const AName: String): String;
begin
  Result:=AName;
  if Result <> '' then
    Result[1]:=Char(Ord(Result[1]) OR 32);
end;

{ ghtaCenter reads center and gsmSnapAlways reads snapAlways. }
function ChoiceName(const AName: String): String;
var
  I: Integer;
begin
  I:=1;
  while (I <= Length(AName)) AND CharInSet(AName[I], ['a'..'z']) do
    Inc(I);
  if I > Length(AName) then
    Exit(AName);
  Result:=AttributeName(Copy(AName, I, MaxInt));
end;

function GuiXmlChoice(AInfo: PTypeInfo; const AText: String): Integer;
var
  I: Integer;
begin
  for I:=GetTypeData(AInfo)^.MinValue to GetTypeData(AInfo)^.MaxValue do
    if SameText(ChoiceName(GetEnumName(AInfo, I)), AText) OR SameText(GetEnumName(AInfo, I), AText) then
      Exit(I);
  raise EArgumentException.CreateFmt('Unknown value "%s"', [AText]);
end;

function Choices(AInfo: PTypeInfo): TArray<String>;
var
  I: Integer;
begin
  Result:=nil;
  for I:=GetTypeData(AInfo)^.MinValue to GetTypeData(AInfo)^.MaxValue do
    Result:=Result + [ChoiceName(GetEnumName(AInfo, I))];
end;

function NumberValue(const AText: String): Double;
begin
  if NOT TryStrToFloat(Trim(AText), Result, TFormatSettings.Invariant) AND NOT TryStrToFloat(Trim(AText), Result) then
    raise EArgumentException.CreateFmt('Expected a number instead of "%s"', [AText]);
  if IsNan(Result) OR IsInfinite(Result) then
    raise EArgumentException.Create('Expected a finite number');
end;

{ Returns ACount numbers. A single one stands for all of them where allowed. }
function NumberList(const AText: String; ACount: Integer; ASpread: Boolean): TArray<Single>;
var
  Parts: TArray<String>;
  I: Integer;
begin
  Parts:=AText.Split([',']);
  if (Length(Parts) <> ACount) AND NOT (ASpread AND (Length(Parts) = 1)) then
    raise EArgumentException.CreateFmt('Expected %d numbers separated by commas', [ACount]);
  SetLength(Result, ACount);
  for I:=0 to ACount - 1 do
    Result[I]:=NumberValue(Parts[Min(I, High(Parts))]);
end;

function ColorValue(const AText: String): TGuiColor;
var
  Text: String;
  I: Integer;
begin
  Text:=Trim(AText);
  if ((Length(Text) <> 7) AND (Length(Text) <> 9)) OR (Text[1] <> '#') then
    raise EArgumentException.Create('Expected a color in #RRGGBB or #RRGGBBAA format');
  for I:=2 to Length(Text) do
    if NOT CharInSet(Text[I], ['0'..'9', 'a'..'f', 'A'..'F']) then
      raise EArgumentException.Create('Invalid color digit');
  Result:=GuiColorFromHex(Text, GuiColor(0, 0, 0, 0));
end;

function PropertyKind(AType: TRttiType; AWritable: Boolean; out AKind: TGuiXmlPropertyKind): Boolean;
var
  Info: PTypeInfo;
  Base: TClass;
begin
  Info:=AType.Handle;
  if (AType.TypeKind = tkClass) AND TRttiInstanceType(AType).MetaclassType.InheritsFrom(TStringList) then
  begin
    AKind:=gxkList;
    Exit(True);
  end;
  Result:=AWritable;
  if NOT Result then
    Exit;
  case AType.TypeKind of
    tkUString, tkString, tkLString, tkWString, tkWChar: AKind:=gxkText;
    tkInteger, tkInt64: AKind:=gxkInteger;
    tkFloat:
      if (Info = TypeInfo(TDateTime)) OR (Info = TypeInfo(TDate)) then
        AKind:=gxkDate
      else
        AKind:=gxkFloat;
    tkEnumeration:
      if Info = TypeInfo(Boolean) then
        AKind:=gxkBoolean
      else
        AKind:=gxkEnum;
    tkSet: AKind:=gxkSet;
    tkMethod: AKind:=gxkEvent;
    tkRecord, tkMRecord:
      if Info = TypeInfo(TGuiColor) then
        AKind:=gxkColor
      else
      if Info = TypeInfo(TGuiDrawable) then
        AKind:=gxkImage
      else
      if (Info = TypeInfo(TGuiBox)) OR (Info = TypeInfo(TGuiPoint)) OR (Info = TypeInfo(TGuiSize)) OR (Info = TypeInfo(TGuiRect)) then
        AKind:=gxkNumbers
      else
        Result:=False;
    tkPointer:
      begin
        { The texture of an image control. }
        Result:=Info = TypeInfo(TGuiTexture);
        AKind:=gxkImage;
      end;
    tkClass:
    begin
      Base:=TRttiInstanceType(AType).MetaclassType;
      if Base.InheritsFrom(TGuiAction) then
        AKind:=gxkAction
      else
      if Base.InheritsFrom(TGuiControl) then
        AKind:=gxkControl
      else
        Result:=False;
    end;
    else Result:=False;
  end;
end;

function ThemedType(AInfo: PTypeInfo): Boolean;
begin
  Result:=(AInfo = TypeInfo(TGuiColor)) OR (AInfo = TypeInfo(TGuiBox)) OR (AInfo = TypeInfo(TGuiDrawable));
end;

procedure SplitPath(const APath: String; out AHead, ARest: String);
var
  P: Integer;
begin
  P:=Pos('.', APath);
  if P = 0 then
    P:=Length(APath) + 1;
  AHead:=Copy(APath, 1, P - 1);
  ARest:=Copy(APath, P + 1, MaxInt);
end;

function FindProperty(AObject: TObject; const AName: String): TRttiProperty;
begin
  Result:=nil;
  if Assigned(AObject) AND NOT Listed(HIDDEN, AName) then
    Result:=Rtti.GetType(AObject.ClassType).GetProperty(AName);
  if Assigned(Result) AND ((Result.Visibility < mvPublic) OR NOT Assigned(Result.PropertyType)) then
    Result:=nil;
end;

type
  TConverter = reference to function(AType: TRttiType): TValue;

{ Records are copied, changed and written back. Their properties carry no type
  information, so this goes through the fields behind them. }
function AssignMember(AType: TRttiType; ABuffer: Pointer; const APath: String; const AConvert: TConverter): Boolean;
var
  Head, Rest: String;
  Field: TRttiField;
  Value: TValue;
begin
  SplitPath(APath, Head, Rest);
  Field:=AType.GetField('F' + Head);
  Result:=Assigned(Field) AND Assigned(Field.FieldType);
  if NOT Result then
    Exit;
  if Rest = '' then
  begin
    Value:=AConvert(Field.FieldType);
    if Value.TypeInfo = nil then
      Exit;
  end else
  begin
    Value:=Field.GetValue(ABuffer);
    Result:=(Field.FieldType IS TRttiRecordType) AND AssignMember(Field.FieldType, Value.GetReferenceToRawData, Rest, AConvert);
  end;
  if Result then
    Field.SetValue(ABuffer, Value);
end;

function Assign(AObject: TObject; const APath: String; const AConvert: TConverter): Boolean;
var
  Head, Rest: String;
  Prop: TRttiProperty;
  Value: TValue;
  Kind: TGuiXmlPropertyKind;
begin
  SplitPath(APath, Head, Rest);
  Prop:=FindProperty(AObject, Head);
  Result:=Assigned(Prop);
  if NOT Result then
    Exit;
  if Rest <> '' then
  begin
    if Prop.PropertyType.TypeKind = tkClass then
      Exit(Prop.IsReadable AND Assign(Prop.GetValue(AObject).AsObject, Rest, AConvert));
    if NOT (Prop.PropertyType IS TRttiRecordType) OR NOT Prop.IsWritable then
      Exit(False);
    Value:=Prop.GetValue(AObject);
    Result:=AssignMember(Prop.PropertyType, Value.GetReferenceToRawData, Rest, AConvert);
    if Result then
      Prop.SetValue(AObject, Value);
    Exit;
  end;
  if NOT PropertyKind(Prop.PropertyType, Prop.IsWritable, Kind) then
    Exit(False);
  Value:=AConvert(Prop.PropertyType);
  if Value.TypeInfo = nil then
    Exit;
  if Kind = gxkList then
    TStringList(Prop.GetValue(AObject).AsObject).Text:=Value.AsString
  else
    Prop.SetValue(AObject, Value);
end;

{ TLastingValues }

procedure TLastingValues.Add(const APath: String; const AValue: TValue);
begin
  FPaths:=FPaths + [APath];
  FValues:=FValues + [AValue];
end;

procedure TLastingValues.Apply(AControl: TGuiControl);
var
  I: Integer;
  Value: TValue;
  Keep: TConverter;
begin
  for I:=0 to High(FPaths) do
  begin
    Value:=FValues[I];
    Keep:=function(AType: TRttiType): TValue
      begin
        Result:=Value;
      end;
    Assign(AControl, FPaths[I], Keep);
  end;
end;

{ TGuiXmlProperties }

constructor TGuiXmlProperties.Create;
begin
  inherited;
  FReferences:=TList<TReference>.Create;
end;

destructor TGuiXmlProperties.Destroy;
begin
  FReferences.Free;
  inherited;
end;

function TGuiXmlProperties.ImageValue(const AText: String): TGuiDrawable;
var
  Parts: TArray<String>;
  Slice: TArray<Single>;
begin
  if (Trim(AText) = '') OR SameText(Trim(AText), 'none') then
    Exit(GuiEmptyDrawable);
  if Trim(AText)[1] = '#' then
  begin
    { One color fills, two run from top to bottom. }
    Parts:=Trim(AText).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(Parts) = 1 then
      Exit(GuiColorDrawable(ColorValue(Parts[0])));
    Exit(GuiGradientDrawable(ColorValue(Parts[0]), ColorValue(Parts[1])));
  end;
  if NOT Assigned(FOnResolveImage) then
    raise EArgumentException.CreateFmt('Image "%s" needs OnResolveImage', [AText]);
  Parts:=AText.Split([';']);
  Result:=FOnResolveImage(Trim(Parts[0]));
  if Length(Parts) > 1 then
  begin
    Slice:=NumberList(Parts[1], 4, True);
    Result:=GuiNineSliceDrawable(Result.Texture, Result.SourceRect, GuiBoxLTRB(Slice[0], Slice[1], Slice[2], Slice[3]));
  end;
end;

function TGuiXmlProperties.EventValue(AType: TRttiType; const AMethod: String): TValue;
const
  PASSING = [pfVar, pfConst, pfOut, pfArray];
var
  Method: TRttiMethod;
  Event: TRttiInvokableType;
  Wanted, Found: TArray<TRttiParameter>;
  Code: TMethod;
  I: Integer;
  Fits: Boolean;

  function SameType(A, B: TRttiType): Boolean;
  begin
    Result:=(A = B) OR (Assigned(A) AND Assigned(B) AND (A.Handle = B.Handle));
  end;

begin
  Result:=TValue.Empty;
  if NOT Assigned(FEventTarget) OR (AMethod = '') then
    Exit;
  Method:=Rtti.GetType(FEventTarget.ClassType).GetMethod(AMethod);
  if NOT Assigned(Method) then
    raise EArgumentException.CreateFmt('%s has no public method "%s"', [FEventTarget.ClassName, AMethod]);
  Event:=TRttiInvokableType(AType);
  Wanted:=Event.GetParameters;
  Found:=Method.GetParameters;
  Fits:=(Length(Wanted) = Length(Found)) AND SameType(Event.ReturnType, Method.ReturnType) AND NOT Method.IsStatic;
  if Fits then
    for I:=0 to High(Wanted) do
      Fits:=Fits AND SameType(Wanted[I].ParamType, Found[I].ParamType) AND
        (Wanted[I].Flags * PASSING = Found[I].Flags * PASSING);
  if NOT Fits then
    raise EArgumentException.CreateFmt('Method "%s" does not match %s', [AMethod, AType.Name]);
  Code.Data:=FEventTarget;
  Code.Code:=Method.CodeAddress;
  TValue.Make(@Code, AType.Handle, Result);
end;

function TGuiXmlProperties.Convert(AType: TRttiType; const AText: String): TValue;
var
  Info: PTypeInfo;
  N: TArray<Single>;
  Whole: Int64;
  Date: TDateTime;
  Bits: Integer;
  Part: String;
  Image: TGuiDrawable;
begin
  Result:=TValue.Empty;
  Info:=AType.Handle;
  case AType.TypeKind of
    tkUString, tkString, tkLString, tkWString: Result:=AText;
    tkWChar:
    begin
      if Length(AText) > 1 then
        raise EArgumentException.Create('Expected a single character');
      Result:=TValue.From<Char>((AText + #0)[1]);
    end;
    tkInteger, tkInt64:
    begin
      if NOT TryStrToInt64(Trim(AText), Whole) then
        raise EArgumentException.CreateFmt('Expected a whole number instead of "%s"', [AText]);
      if (AType IS TRttiOrdinalType) AND ((Whole < TRttiOrdinalType(AType).MinValue) OR
        ((TRttiOrdinalType(AType).OrdType = otULong) AND (Whole > High(Cardinal))) OR
        ((TRttiOrdinalType(AType).OrdType <> otULong) AND (Whole > TRttiOrdinalType(AType).MaxValue))) then
        raise EArgumentException.CreateFmt('%s is out of range', [AText]);
      Result:=TValue.FromOrdinal(Info, Whole);
    end;
    tkFloat:
      if (Info = TypeInfo(TDateTime)) OR (Info = TypeInfo(TDate)) then
      begin
        if NOT GuiTryParseDate(Trim(AText), Date) then
          raise EArgumentException.Create('Expected a valid yyyy-mm-dd date');
        Result:=TValue.From<TDateTime>(Date);
      end else
        Result:=TValue.From<Double>(NumberValue(AText)).Cast(Info);
    tkEnumeration:
      if Info = TypeInfo(Boolean) then
      begin
        if SameText(AText, 'true') OR SameText(AText, 'yes') OR (AText = '1') then
          Result:=True
        else
        if SameText(AText, 'false') OR SameText(AText, 'no') OR (AText = '0') then
          Result:=False
        else
          raise EArgumentException.CreateFmt('Expected true or false instead of "%s"', [AText]);
      end else
        Result:=TValue.FromOrdinal(Info, GuiXmlChoice(Info, Trim(AText)));
    tkSet:
    begin
      Bits:=0;
      for Part IN AText.Split([','], TStringSplitOptions.ExcludeEmpty) do
        if NOT SameText(Trim(Part), 'none') then
          Bits:=Bits OR (1 SHL GuiXmlChoice(GetTypeData(Info)^.CompType^, Trim(Part)));
      TValue.Make(@Bits, Info, Result);
    end;
    tkMethod: Result:=EventValue(AType, Trim(AText));
    tkPointer: Result:=TValue.From<TGuiTexture>(ImageValue(AText).Texture);
    tkRecord, tkMRecord:
      if Info = TypeInfo(TGuiColor) then
        Result:=TValue.From<TGuiColor>(ColorValue(AText))
      else
      if Info = TypeInfo(TGuiDrawable) then
      begin
        Image:=ImageValue(AText);
        Result:=TValue.From<TGuiDrawable>(Image);
      end else
      if Info = TypeInfo(TGuiBox) then
      begin
        N:=NumberList(AText, 4, True);
        Result:=TValue.From<TGuiBox>(GuiBoxLTRB(N[0], N[1], N[2], N[3]));
      end else
      if Info = TypeInfo(TGuiRect) then
      begin
        N:=NumberList(AText, 4, False);
        Result:=TValue.From<TGuiRect>(GuiRect(N[0], N[1], N[2], N[3]));
      end else
      if Info = TypeInfo(TGuiPoint) then
      begin
        N:=NumberList(AText, 2, False);
        Result:=TValue.From<TGuiPoint>(GuiPoint(N[0], N[1]));
      end else
      if Info = TypeInfo(TGuiSize) then
      begin
        N:=NumberList(AText, 2, False);
        Result:=TValue.From<TGuiSize>(GuiSize(N[0], N[1]));
      end;
    tkClass:
      if TRttiInstanceType(AType).MetaclassType.InheritsFrom(TStringList) then
        Result:=GuiXmlListText(AText)
      else
      if AText <> '' then
      begin
        if Assigned(FOnResolveAction) then
          Result:=TValue.From<TObject>(FOnResolveAction(AText));
        if Result.IsEmpty then
          raise EArgumentException.CreateFmt('Unknown action "%s"', [AText]);
        Result:=TValue.From<TGuiAction>(TGuiAction(Result.AsObject));
      end;
  end;
end;

function TGuiXmlProperties.Write(AObject: TObject; const APath, AText: String; AThemedOnly: Boolean): Boolean;
var
  Reference: TReference;
  Path: String;
  Lasting: TValue;
  Control: TGuiControl;
  Theme: Boolean;
  Supply: TConverter;
begin
  Path:=APath;
  Lasting:=TValue.Empty;
  try
    Supply:=function(AType: TRttiType): TValue
      begin
        Result:=TValue.Empty;
        Theme:=ThemedType(AType.Handle) OR (Pos('.', Path) > 0) OR Listed(THEMED, Path);
        { auto leaves a color to the theme. }
        if (AThemedOnly AND NOT Theme) OR ((AType.Handle = TypeInfo(TGuiColor)) AND SameText(Trim(AText), 'auto')) then
          Exit;
        if (AType.TypeKind = tkClass) AND TRttiInstanceType(AType).MetaclassType.InheritsFrom(TGuiControl) then
        begin
          { The named control may come later in the file. }
          Reference.FTarget:=AObject;
          Reference.FPath:=Path;
          Reference.FName:=Trim(AText);
          if Reference.FName <> '' then
            FReferences.Add(Reference);
          Exit;
        end;
        Result:=Convert(AType, AText);
        if Theme then
          Lasting:=Result;
      end;
    Result:=Assign(AObject, APath, Supply);
  except
    on E: Exception do raise EArgumentException.Create(Path + ': ' + E.Message);
  end;
  if (Lasting.TypeInfo = nil) OR NOT (AObject IS TGuiControl) then
    Exit;
  Control:=TGuiControl(AObject);
  if NOT (Control.Overrides IS TLastingValues) then
    Control.Overrides:=TLastingValues.Create;
  TLastingValues(Control.Overrides).Add(APath, Lasting);
end;

procedure TGuiXmlProperties.ClearReferences;
begin
  FReferences.Clear;
end;

procedure TGuiXmlProperties.ResolveReferences(ARoot: TGuiControl);
var
  Reference: TReference;
  Found: TGuiControl;
  Connect: TConverter;
begin
  try
    for Reference IN FReferences do
    begin
      Found:=GuiXmlFindControl(ARoot, Reference.FName);
      if NOT Assigned(Found) then
        raise EArgumentException.CreateFmt('%s: there is no control called "%s"', [Reference.FPath, Reference.FName]);
      Connect:=function(AType: TRttiType): TValue
        begin
          if NOT Found.InheritsFrom(TRttiInstanceType(AType).MetaclassType) then
            raise EArgumentException.CreateFmt('%s: "%s" is not a %s', [Reference.FPath, Reference.FName, AType.Name]);
          TValue.Make(@Found, AType.Handle, Result);
        end;
      Assign(Reference.FTarget, Reference.FPath, Connect);
    end;
  finally
    FReferences.Clear;
  end;
end;

function ValueText(const AValue: TValue; out AText: String): Boolean;
var
  Info: PTypeInfo;
  Bits, I: Integer;
  Image: TGuiDrawable;

  function Number(const N: Double): String;
  begin
    Result:=FloatToStr(RoundTo(N, -4), TFormatSettings.Invariant);
  end;

begin
  Result:=True;
  AText:='';
  Info:=AValue.TypeInfo;
  if Info = nil then
    Exit(False);
  case AValue.Kind of
    tkUString, tkString, tkLString, tkWString: AText:=AValue.AsString;
    tkWChar:
      if AValue.AsType<Char> <> #0 then
        AText:=AValue.AsType<Char>;
    tkInteger, tkInt64: AText:=AValue.ToString;
    tkFloat:
      if (Info = TypeInfo(TDateTime)) OR (Info = TypeInfo(TDate)) then
        AText:=FormatDateTime('yyyy"-"mm"-"dd', AValue.AsExtended)
      else
        AText:=Number(AValue.AsExtended);
    tkEnumeration: AText:=ChoiceName(GetEnumName(Info, AValue.AsOrdinal));
    tkSet:
    begin
      Bits:=0;
      AValue.ExtractRawData(@Bits);
      for I:=GetTypeData(GetTypeData(Info)^.CompType^)^.MinValue to GetTypeData(GetTypeData(Info)^.CompType^)^.MaxValue do
        if Bits AND (1 SHL I) <> 0 then
          AText:=AText + ',' + ChoiceName(GetEnumName(GetTypeData(Info)^.CompType^, I));
      Delete(AText, 1, 1);
      if AText = '' then
        AText:='none';
    end;
    tkRecord, tkMRecord:
      if Info = TypeInfo(TGuiColor) then
        AText:=GuiColorToHex(AValue.AsType<TGuiColor>)
      else
      if Info = TypeInfo(TGuiBox) then
      begin
        AText:=Number(AValue.AsType<TGuiBox>.Left) + ',' + Number(AValue.AsType<TGuiBox>.Top) + ',' +
          Number(AValue.AsType<TGuiBox>.Right) + ',' + Number(AValue.AsType<TGuiBox>.Bottom);
      end else
      if Info = TypeInfo(TGuiRect) then
        AText:=Number(AValue.AsType<TGuiRect>.Left) + ',' + Number(AValue.AsType<TGuiRect>.Top) + ',' +
          Number(AValue.AsType<TGuiRect>.Width) + ',' + Number(AValue.AsType<TGuiRect>.Height)
      else
      if Info = TypeInfo(TGuiPoint) then
        AText:=Number(AValue.AsType<TGuiPoint>.X) + ',' + Number(AValue.AsType<TGuiPoint>.Y)
      else
      if Info = TypeInfo(TGuiSize) then
        AText:=Number(AValue.AsType<TGuiSize>.Width) + ',' + Number(AValue.AsType<TGuiSize>.Height)
      else
      if Info = TypeInfo(TGuiDrawable) then
      begin
        Image:=AValue.AsType<TGuiDrawable>;
        case Image.Kind of
          gdkNone: AText:='none';
          gdkBrush: AText:=GuiColorToHex(Image.Brush.Color);
          gdkLinearGradient: AText:=GuiColorToHex(Image.Brush.Color) + ' ' + GuiColorToHex(Image.GradientEnd);
          else Result:=False;
        end;
      end else
        Result:=False;
    tkClass:
      if AValue.IsObject AND (AValue.AsObject IS TStringList) then
        AText:=GuiXmlListValue(TStringList(AValue.AsObject).Text)
      else
        Result:=False;
    else Result:=False;
  end;
end;

class function TGuiXmlProperties.Read(AObject: TObject; const APath: String; out AText: String): Boolean;
var
  Head, Rest, Next: String;
  Prop: TRttiProperty;
  Field: TRttiField;
  Value, Member: TValue;
begin
  AText:='';
  SplitPath(APath, Head, Rest);
  Prop:=FindProperty(AObject, Head);
  Result:=Assigned(Prop) AND Prop.IsReadable;
  if NOT Result then
    Exit;
  Value:=Prop.GetValue(AObject);
  if (Rest <> '') AND Value.IsObject then
    Exit(Read(Value.AsObject, Rest, AText));
  while Rest <> '' do
  begin
    SplitPath(Rest, Head, Next);
    if Value.Kind IN [tkRecord, tkMRecord] then
      Field:=Rtti.GetType(Value.TypeInfo).GetField('F' + Head)
    else
      Field:=nil;
    if NOT Assigned(Field) OR NOT Assigned(Field.FieldType) then
      Exit(False);
    Member:=Field.GetValue(Value.GetReferenceToRawData);
    Value:=Member;
    Rest:=Next;
  end;
  Result:=ValueText(Value, AText);
end;

procedure TGuiXmlProperties.AssignFields(ARoot: TGuiControl);
var
  Field: TRttiField;
  Found: TGuiControl;
begin
  if NOT Assigned(FEventTarget) then
    Exit;
  for Field IN Rtti.GetType(FEventTarget.ClassType).GetFields do
  begin
    if NOT (Field.FieldType IS TRttiInstanceType) OR
      NOT TRttiInstanceType(Field.FieldType).MetaclassType.InheritsFrom(TGuiControl) then
      Continue;
    Found:=GuiXmlFindControl(ARoot, Field.Name);
    if NOT Assigned(Found) AND (Length(Field.Name) > 1) AND CharInSet(Field.Name[1], ['F', 'f']) then
      Found:=GuiXmlFindControl(ARoot, Copy(Field.Name, 2, MaxInt));
    if NOT Assigned(Found) then
      Continue;
    if NOT Found.InheritsFrom(TRttiInstanceType(Field.FieldType).MetaclassType) then
      raise EArgumentException.CreateFmt('Field %s.%s is a %s, but the control is a %s',
        [FEventTarget.ClassName, Field.Name, Field.FieldType.Name, Found.ClassName]);
    Field.SetValue(FEventTarget, Found);
  end;
end;

{ Writes the parameters of an event the way Pascal declares them. }
function SignatureOf(AType: TRttiType): String;
var
  Param: TRttiParameter;
  Event: TRttiInvokableType;
begin
  Result:='';
  if NOT (AType IS TRttiInvokableType) then
    Exit;
  Event:=TRttiInvokableType(AType);
  for Param IN Event.GetParameters do
  begin
    if Result <> '' then
      Result:=Result + '; ';
    if pfConst IN Param.Flags then
      Result:=Result + 'const ';
    if pfVar IN Param.Flags then
      Result:=Result + 'var ';
    if pfOut IN Param.Flags then
      Result:=Result + 'out ';
    Result:=Result + Param.Name;
    if NOT Assigned(Param.ParamType) then
      Continue;
    Result:=Result + ': ';
    if pfArray IN Param.Flags then
      Result:=Result + 'array of ';
    Result:=Result + Param.ParamType.Name;
  end;
  if Result <> '' then
    Result:='(' + Result + ')';
  if Assigned(Event.ReturnType) then
    Result:=Result + ': ' + Event.ReturnType.Name;
end;

class function TGuiXmlProperties.List(AClass: TClass): TArray<TGuiXmlProperty>;
var
  Seen: TDictionary<String, Boolean>;
  Found: TList<TGuiXmlProperty>;
  Prop: TRttiProperty;
  Field: TRttiField;
  Name: String;

  procedure Include(const AName, AOwner: String; AType: TRttiType; AWritable: Boolean);
  var
    Item: TGuiXmlProperty;
    Kind: TGuiXmlPropertyKind;
  begin
    if NOT PropertyKind(AType, AWritable, Kind) then
      Exit;
    Item:=Default(TGuiXmlProperty);
    Item.FName:=AName;
    Item.FOwner:=AOwner;
    Item.FKind:=Kind;
    Item.FTypeName:=AType.Name;
    if Kind = gxkEvent then
      Item.FSignature:=SignatureOf(AType);
    if Kind = gxkEnum then
      Item.FChoices:=Choices(AType.Handle);
    if Kind = gxkSet then
      Item.FChoices:=Choices(GetTypeData(AType.Handle)^.CompType^);
    Found.Add(Item);
  end;

begin
  Seen:=TDictionary<String, Boolean>.Create;
  Found:=TList<TGuiXmlProperty>.Create;
  try
    for Prop IN Rtti.GetType(AClass).GetProperties do
    begin
      if (Prop.Visibility < mvPublic) OR NOT Assigned(Prop.PropertyType) OR Seen.ContainsKey(LowerCase(Prop.Name)) then
        Continue;
      Seen.Add(LowerCase(Prop.Name), True);
      if Listed(HIDDEN + ALIASED, Prop.Name) then
        Continue;
      Name:=AttributeName(Prop.Name);
      if Prop.PropertyType.Handle = TypeInfo(TGuiStyle) then
      begin
        for Field IN Prop.PropertyType.GetFields do
          if Assigned(Field.FieldType) then
            Include(Name + '.' + AttributeName(Copy(Field.Name, 2, MaxInt)), 'TGuiStyle', Field.FieldType, Prop.IsWritable);
      end else
        Include(Name, Prop.Parent.Name, Prop.PropertyType, Prop.IsWritable);
    end;
    Result:=Found.ToArray;
  finally
    Found.Free;
    Seen.Free;
  end;
end;

initialization
  Rtti:=TRttiContext.Create;
  { Keeps the type tables alive between calls. }
  Rtti.GetType(TGuiControl);

end.
