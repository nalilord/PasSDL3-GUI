unit FormDesigner.Document;

interface

uses
  Classes, SysUtils, Generics.Collections, PasSDL3.GUI.History;

const
  COMMENT_KIND = '#comment';
  PREVIEW_ID = 'designid';

type
  { One XML element. Attributes the designer does not know are kept as they are. }
  TFormNode = class
  private
    FID: Integer;
    FKind, FText: String;
    FNames, FValues: TStringList;
    FChildren: TObjectList<TFormNode>;
    FParent: TFormNode;
    function GetValue(const AName: String): String;
    procedure SetValue(const AName, AValue: String);
    function GetCount: Integer;
    function GetChild(AIndex: Integer): TFormNode;
  public
    constructor Create(const AKind: String);
    destructor Destroy; override;
    function Clone(AKeepIDs: Boolean): TFormNode;
    function Has(const AName: String): Boolean;
    function ValueDef(const AName, ADefault: String): String;
    function Number(const AName: String; ADefault: Single): Single;
    procedure SetNumber(const AName: String; AValue: Single);
    procedure Delete(const AName: String);
    procedure Insert(AIndex: Integer; ANode: TFormNode);
    procedure Add(ANode: TFormNode);
    { Removes the node from its parent without freeing it. }
    procedure Detach;
    function Index: Integer;
    function IsWithin(ANode: TFormNode): Boolean;
    property ID: Integer read FID;
    property Kind: String read FKind;
    property Text: String read FText write FText;
    property Names: TStringList read FNames;
    property Parent: TFormNode read FParent;
    property Values[const AName: String]: String read GetValue write SetValue; default;
    property Count: Integer read GetCount;
    property Children[AIndex: Integer]: TFormNode read GetChild;
  end;

  TFormNodes = TArray<TFormNode>;
  TFormValidate = procedure of object;

  TFormDocument = class
  private
    FRoot, FBefore: TFormNode;
    FHistory: TGuiUndoHistory;
    FSelection: TList<Integer>;
    FBeforeSelection: TArray<Integer>;
    FSavedXml, FError: String;
    FDiskBytes: TBytes;
    FOnApply: TFormValidate;
    FLast: TObject;
    FLastTime: UInt64;
    procedure Restore(ATree: TFormNode; const ASelection: TArray<Integer>);
    function NameTaken(ANode, AExcept: TFormNode; const AName: String): Boolean;
    function FreeName(AScope: TFormNode; const ABase: String): String;
    procedure SetRoot(ARoot: TFormNode);
  public
    constructor Create;
    destructor Destroy; override;
    procedure NewForm;
    procedure LoadFromFile(const AFileName: String);
    procedure LoadFromXml(const AXml: String);
    function DiskChanged(const AFileName: String): Boolean;
    function SaveBytes: TBytes;
    procedure Saved(const ABytes: TBytes);
    function ToXml: String;
    { The markup the loader sees while designing. Elements carry their ID. }
    function PreviewXml: String;
    function Modified: Boolean;

    { Every change runs between BeginEdit and EndEdit. EndEdit asks the loader to
      build the result and puts the old tree back when the loader refuses it. }
    procedure BeginEdit;
    function EndEdit(const ACaption: String; AMerge: Boolean = False): Boolean;
    procedure Undo;
    procedure Redo;

    function Find(AID: Integer): TFormNode;
    function UniqueName(const ABase: String): String;
    function NameAvailable(const AName: String; AExcept: TFormNode): Boolean;
    procedure RenameDuplicates(ANode: TFormNode);
    { References below ANode follow an element to its new name. }
    procedure RenameReferences(ANode: TFormNode; const AOld, ANew: String);
    { Removes references to elements that are gone. }
    procedure DropDangling(ANode: TFormNode);

    procedure Select(ANode: TFormNode; AToggle: Boolean = False);
    procedure SelectMany(const ANodes: TFormNodes);
    function IsSelected(ANode: TFormNode): Boolean;
    function Selected: TFormNodes;
    { The selection without nodes whose ancestor is selected as well. }
    function SelectedRoots: TFormNodes;

    class function Encode(const ANodes: TFormNodes): String;
    class function Decode(const AXml: String): TObjectList<TFormNode>;

    property Root: TFormNode read FRoot;
    property History: TGuiUndoHistory read FHistory;
    property Error: String read FError;
    property OnApply: TFormValidate read FOnApply write FOnApply;
  end;

function FormFloat(AValue: Single): String;

implementation

uses
  Variants, Xml.XMLDoc, Xml.XMLIntf, Winapi.Windows, IOUtils, FormDesigner.Catalog, FormDesigner.Files;

const
  CLIP_KIND = 'clip';

var
  NextID: Integer;

type
  TTreeCommand = class(TGuiUndoCommand)
  private
    FDocument: TFormDocument;
    FBefore, FAfter: TFormNode;
    FBeforeSelection, FAfterSelection: TArray<Integer>;
  public
    destructor Destroy; override;
    procedure Undo; override;
    procedure Redo; override;
  end;

function FormFloat(AValue: Single): String;
begin
  Result:=FloatToStrF(AValue, ffGeneral, 6, 0, TFormatSettings.Invariant);
end;

{ TTreeCommand }

destructor TTreeCommand.Destroy;
begin
  if FDocument.FLast = Self then
    FDocument.FLast:=nil;
  FBefore.Free;
  FAfter.Free;
  inherited;
end;

procedure TTreeCommand.Undo;
begin
  FDocument.Restore(FBefore, FBeforeSelection);
end;

procedure TTreeCommand.Redo;
begin
  FDocument.Restore(FAfter, FAfterSelection);
end;

{ TFormNode }

constructor TFormNode.Create(const AKind: String);
begin
  inherited Create;
  Inc(NextID);
  FID:=NextID;
  FKind:=AKind;
  FNames:=TStringList.Create;
  FNames.CaseSensitive:=True;
  FValues:=TStringList.Create;
  FChildren:=TObjectList<TFormNode>.Create(True);
end;

destructor TFormNode.Destroy;
begin
  FChildren.Free;
  FValues.Free;
  FNames.Free;
  inherited;
end;

function TFormNode.Clone(AKeepIDs: Boolean): TFormNode;
var
  Child: TFormNode;
begin
  Result:=TFormNode.Create(FKind);
  if AKeepIDs then
    Result.FID:=FID;
  Result.FText:=FText;
  Result.FNames.Assign(FNames);
  Result.FValues.Assign(FValues);
  for Child IN FChildren do
    Result.Add(Child.Clone(AKeepIDs));
end;

function TFormNode.Has(const AName: String): Boolean;
begin
  Result:=FNames.IndexOf(AName) >= 0;
end;

function TFormNode.GetValue(const AName: String): String;
begin
  Result:=ValueDef(AName, '');
end;

function TFormNode.ValueDef(const AName, ADefault: String): String;
var
  I: Integer;
begin
  Result:=ADefault;
  I:=FNames.IndexOf(AName);
  if I >= 0 then
    Result:=FValues[I];
end;

procedure TFormNode.SetValue(const AName, AValue: String);
var
  I: Integer;
begin
  I:=FNames.IndexOf(AName);
  if I >= 0 then
    FValues[I]:=AValue
  else
  begin
    FNames.Add(AName);
    FValues.Add(AValue);
  end;
end;

function TFormNode.Number(const AName: String; ADefault: Single): Single;
begin
  Result:=StrToFloatDef(ValueDef(AName, ''), ADefault, TFormatSettings.Invariant);
end;

procedure TFormNode.SetNumber(const AName: String; AValue: Single);
begin
  Values[AName]:=FormFloat(AValue);
end;

procedure TFormNode.Delete(const AName: String);
var
  I: Integer;
begin
  I:=FNames.IndexOf(AName);
  if I < 0 then
    Exit;
  FNames.Delete(I);
  FValues.Delete(I);
end;

function TFormNode.GetCount: Integer;
begin
  Result:=FChildren.Count;
end;

function TFormNode.GetChild(AIndex: Integer): TFormNode;
begin
  Result:=FChildren[AIndex];
end;

procedure TFormNode.Insert(AIndex: Integer; ANode: TFormNode);
begin
  ANode.Detach;
  if (AIndex < 0) OR (AIndex > FChildren.Count) then
    AIndex:=FChildren.Count;
  FChildren.Insert(AIndex, ANode);
  ANode.FParent:=Self;
end;

procedure TFormNode.Add(ANode: TFormNode);
begin
  Insert(-1, ANode);
end;

procedure TFormNode.Detach;
begin
  if Assigned(FParent) then
    FParent.FChildren.Extract(Self);
  FParent:=nil;
end;

function TFormNode.Index: Integer;
begin
  Result:=-1;
  if Assigned(FParent) then
    Result:=FParent.FChildren.IndexOf(Self);
end;

function TFormNode.IsWithin(ANode: TFormNode): Boolean;
var
  Node: TFormNode;
begin
  Node:=Self;
  while Assigned(Node) AND (Node <> ANode) do
    Node:=Node.Parent;
  Result:=Assigned(Node);
end;

{ XML }

function Escape(const S: String; AAttribute: Boolean): String;
var
  C: Char;
  Output: TStringBuilder;
begin
  Output:=TStringBuilder.Create;
  try
    for C IN S do
      case C of
        '&': Output.Append('&amp;');
        '<': Output.Append('&lt;');
        '>': Output.Append('&gt;');
        '"': if AAttribute then Output.Append('&quot;') else Output.Append(C);
        #9, #10, #13: if AAttribute then Output.Append('&#').Append(Ord(C)).Append(';') else Output.Append(C);
        #0..#8, #11, #12, #14..#31: ; // Not representable in XML 1.0.
        else Output.Append(C);
      end;
    Result:=Output.ToString;
  finally
    Output.Free;
  end;
end;

procedure WriteNode(AOutput: TStringBuilder; ANode: TFormNode; AIndent: Integer; APreview: Boolean);
var
  I: Integer;
  Margin: String;
begin
  Margin:=StringOfChar(' ', AIndent * 2);
  AOutput.Append(Margin);
  if ANode.Kind = COMMENT_KIND then
  begin
    AOutput.Append('<!--').Append(ANode.Text).Append('-->').Append(#10);
    Exit;
  end;
  AOutput.Append('<').Append(ANode.Kind);
  for I:=0 to ANode.FNames.Count - 1 do
  begin
    { Hidden controls and closed sections stay reachable on the design surface. }
    if APreview AND ((ANode.FNames[I] = 'visible') OR (ANode.FNames[I] = 'expanded')) then
      Continue;
    AOutput.Append(' ').Append(ANode.FNames[I]).Append('="').Append(Escape(ANode.FValues[I], True)).Append('"');
  end;
  if APreview then
    AOutput.Append(' ' + PREVIEW_ID + '="').Append(ANode.ID).Append('"');
  if (ANode.Count = 0) AND (ANode.Text = '') then
    AOutput.Append('/>').Append(#10)
  else
  if ANode.Count = 0 then
    AOutput.Append('>').Append(Escape(ANode.Text, False)).Append('</').Append(ANode.Kind).Append('>').Append(#10)
  else
  begin
    AOutput.Append('>').Append(#10);
    for I:=0 to ANode.Count - 1 do
      WriteNode(AOutput, ANode.Children[I], AIndent + 1, APreview);
    AOutput.Append(Margin).Append('</').Append(ANode.Kind).Append('>').Append(#10);
  end;
end;

function NodeXml(ANode: TFormNode; APreview: Boolean): String;
var
  Output: TStringBuilder;
begin
  Output:=TStringBuilder.Create;
  try
    WriteNode(Output, ANode, 0, APreview);
    Result:=Output.ToString;
  finally
    Output.Free;
  end;
end;

function ReadNode(const ASource: IXMLNode): TFormNode;
var
  I: Integer;
  Source: IXMLNode;
  Comment: TFormNode;
begin
  Result:=TFormNode.Create(ASource.NodeName);
  try
    for I:=0 to ASource.AttributeNodes.Count - 1 do
      Result[ASource.AttributeNodes[I].NodeName]:=VarToStr(ASource.AttributeNodes[I].NodeValue);
    for I:=0 to ASource.ChildNodes.Count - 1 do
    begin
      Source:=ASource.ChildNodes[I];
      case Source.NodeType of
        ntElement: Result.Add(ReadNode(Source));
        ntText, ntCData: Result.Text:=Result.Text + VarToStr(Source.NodeValue);
        ntComment:
        begin
          Comment:=TFormNode.Create(COMMENT_KIND);
          Result.Add(Comment);
          Comment.Text:=VarToStr(Source.NodeValue);
        end;
      end;
    end;
    if (Result.Text <> '') AND (Result.Count > 0) then
      raise Exception.CreateFmt('<%s> mixes text with elements, which the designer cannot keep', [Result.Kind]);
  except
    Result.Free;
    raise;
  end;
end;

function ParseXml(const AXml: String): TFormNode;
var
  Source: IXMLDocument;
begin
  Source:=TXMLDocument.Create(nil);
  Source.LoadFromXML(AXml);
  Source.Active:=True;
  Result:=ReadNode(Source.DocumentElement);
end;

{ TFormDocument }

constructor TFormDocument.Create;
begin
  inherited;
  FHistory:=TGuiUndoHistory.Create;
  FSelection:=TList<Integer>.Create;
  NewForm;
end;

destructor TFormDocument.Destroy;
begin
  FHistory.Free;
  FBefore.Free;
  FRoot.Free;
  FSelection.Free;
  inherited;
end;

procedure TFormDocument.SetRoot(ARoot: TFormNode);
begin
  FHistory.Clear;
  FreeAndNil(FBefore);
  FRoot.Free;
  FRoot:=ARoot;
  FSelection.Clear;
  FSelection.Add(FRoot.ID);
  FDiskBytes:=nil;
  FSavedXml:=ToXml;
  FError:='';
end;

procedure TFormDocument.NewForm;
var
  Form: TFormNode;
begin
  Form:=TFormNode.Create('gui');
  Form['name']:='Form1';
  Form['class']:='Window';
  Form['width']:='640';
  Form['height']:='440';
  SetRoot(Form);
end;

procedure TFormDocument.LoadFromXml(const AXml: String);
var
  Tree, Previous: TFormNode;
begin
  Tree:=ParseXml(AXml);
  if NOT KindKnown(Tree.Kind) then
    try
      raise Exception.CreateFmt('<%s> is not a layout the XML loader can open', [Tree.Kind]);
    finally
      Tree.Free;
    end;
  { Let the loader accept the file before the open document goes away. }
  Previous:=FRoot;
  FRoot:=Tree;
  try
    if Assigned(FOnApply) then
      FOnApply;
  except
    FRoot:=Previous;
    Tree.Free;
    if Assigned(FOnApply) then
      FOnApply;
    raise;
  end;
  FRoot:=Previous;
  SetRoot(Tree);
end;

procedure TFormDocument.LoadFromFile(const AFileName: String);
var
  Source: IXMLDocument;
  Bytes: TBytes;
  Stream: TBytesStream;
begin
  { Keep the exact bytes that MSXML parsed for external change detection. }
  Bytes:=TFile.ReadAllBytes(AFileName);
  Stream:=TBytesStream.Create(Bytes);
  try
    Source:=TXMLDocument.Create(nil);
    Source.LoadFromStream(Stream);
    Source.Active:=True;
    if NOT Assigned(Source.DocumentElement) then
      raise EArgumentException.Create('The file has no root element');
    LoadFromXml(Source.DocumentElement.XML);
    FDiskBytes:=Bytes;
  finally
    Stream.Free;
  end;
end;

function TFormDocument.DiskChanged(const AFileName: String): Boolean;
begin
  Result:=(Length(FDiskBytes) > 0) AND FileExists(AFileName) AND NOT SameBytes(TFile.ReadAllBytes(AFileName), FDiskBytes);
end;

function TFormDocument.SaveBytes: TBytes;
begin
  Result:=TEncoding.UTF8.GetBytes('<?xml version="1.0" encoding="UTF-8"?>' + #10 + ToXml);
end;

procedure TFormDocument.Saved(const ABytes: TBytes);
begin
  FDiskBytes:=ABytes;
  FSavedXml:=ToXml;
  FLast:=nil;
end;

function TFormDocument.ToXml: String;
begin
  Result:=NodeXml(FRoot, False);
end;

function TFormDocument.PreviewXml: String;
begin
  Result:=NodeXml(FRoot, True);
end;

function TFormDocument.Modified: Boolean;
begin
  Result:=ToXml <> FSavedXml;
end;

procedure TFormDocument.BeginEdit;
begin
  FreeAndNil(FBefore);
  FBefore:=FRoot.Clone(True);
  FBeforeSelection:=FSelection.ToArray;
  FError:='';
end;

function TFormDocument.EndEdit(const ACaption: String; AMerge: Boolean): Boolean;
var
  Command: TTreeCommand;
begin
  Result:=False;
  if NOT Assigned(FBefore) OR (NodeXml(FBefore, False) = ToXml) then
  begin
    FreeAndNil(FBefore);
    Exit;
  end;
  try
    if Assigned(FOnApply) then
      FOnApply;
    Result:=True;
  except
    on E: Exception do FError:=E.Message;
  end;
  if NOT Result then
  begin
    FRoot.Free;
    FRoot:=FBefore;
    FBefore:=nil;
    FSelection.Clear;
    FSelection.AddRange(FBeforeSelection);
    FOnApply;
    Exit;
  end;
  { Holding an arrow key is one step in the history. }
  if AMerge AND Assigned(FLast) AND NOT FHistory.CanRedo AND (TTreeCommand(FLast).Caption = ACaption) AND
    (GetTickCount64 - FLastTime < 1000) then
  begin
    Command:=TTreeCommand(FLast);
    Command.FAfter.Free;
    FreeAndNil(FBefore);
  end else
  begin
    Command:=TTreeCommand.Create(ACaption);
    Command.FDocument:=Self;
    Command.FBefore:=FBefore;
    Command.FBeforeSelection:=FBeforeSelection;
    FBefore:=nil;
  end;
  Command.FAfter:=FRoot.Clone(True);
  Command.FAfterSelection:=FSelection.ToArray;
  if FLast <> Command then
    FHistory.RecordApplied(Command);
  FLast:=Command;
  FLastTime:=GetTickCount64;
end;

procedure TFormDocument.Restore(ATree: TFormNode; const ASelection: TArray<Integer>);
begin
  FRoot.Free;
  FRoot:=ATree.Clone(True);
  FSelection.Clear;
  FSelection.AddRange(ASelection);
  FLast:=nil;
  if Assigned(FOnApply) then
    FOnApply;
end;

procedure TFormDocument.Undo;
begin
  if FHistory.CanUndo then
    FHistory.Undo;
end;

procedure TFormDocument.Redo;
begin
  if FHistory.CanRedo then
    FHistory.Redo;
end;

function FindNode(ANode: TFormNode; AID: Integer): TFormNode;
var
  I: Integer;
begin
  Result:=nil;
  if ANode.ID = AID then
    Exit(ANode);
  for I:=0 to ANode.Count - 1 do
  begin
    Result:=FindNode(ANode.Children[I], AID);
    if Assigned(Result) then
      Exit;
  end;
end;

function TFormDocument.Find(AID: Integer): TFormNode;
begin
  Result:=FindNode(FRoot, AID);
end;

function TFormDocument.NameTaken(ANode, AExcept: TFormNode; const AName: String): Boolean;
var
  I: Integer;
begin
  Result:=(ANode <> AExcept) AND (SameText(ANode['name'], AName) OR SameText(ANode['id'], AName));
  I:=0;
  while NOT Result AND (I < ANode.Count) do
  begin
    Result:=NameTaken(ANode.Children[I], AExcept, AName);
    Inc(I);
  end;
end;

function TFormDocument.NameAvailable(const AName: String; AExcept: TFormNode): Boolean;
begin
  Result:=NOT NameTaken(FRoot, AExcept, AName);
end;

function TFormDocument.FreeName(AScope: TFormNode; const ABase: String): String;
var
  I: Integer;
begin
  I:=0;
  repeat
    Inc(I);
    Result:=ABase + IntToStr(I);
  until NameAvailable(Result, nil) AND (NOT Assigned(AScope) OR NOT NameTaken(AScope, nil, Result));
end;

function TFormDocument.UniqueName(const ABase: String): String;
begin
  Result:=FreeName(nil, ABase);
end;

procedure TFormDocument.RenameReferences(ANode: TFormNode; const AOld, ANew: String);
var
  I: Integer;
begin
  for I:=0 to ANode.Names.Count - 1 do
    if (ANode[ANode.Names[I]] = AOld) AND IsReference(ANode.Kind, ANode.Names[I]) then
      ANode[ANode.Names[I]]:=ANew;
  for I:=0 to ANode.Count - 1 do
    RenameReferences(ANode.Children[I], AOld, ANew);
end;

procedure TFormDocument.DropDangling(ANode: TFormNode);
var
  I: Integer;
  Name: String;
  Lost: Boolean;
begin
  for I:=ANode.Count - 1 downto 0 do
  begin
    Lost:=False;
    for Name IN ANode.Children[I].Names.ToStringArray do
      if (ANode.Children[I][Name] <> '') AND IsReference(ANode.Children[I].Kind, Name) AND NameAvailable(ANode.Children[I][Name], nil) then
      begin
        ANode.Children[I].Delete(Name);
        Lost:=True;
      end;
    { A link needs both of its ends. }
    if Lost AND SameText(ANode.Children[I].Kind, 'link') then
      ANode.Children[I].Free
    else
      DropDangling(ANode.Children[I]);
  end;
end;

{ Call before inserting a pasted tree. }
procedure TFormDocument.RenameDuplicates(ANode: TFormNode);
var
  Scope: TFormNode;

  procedure Visit(ATarget: TFormNode);
  var
    I: Integer;
    Base, Attribute, Old: String;
  begin
    for Attribute IN TArray<String>.Create('name', 'id') do
    begin
      Base:=ATarget[Attribute];
      if (Base = '') OR NameAvailable(Base, nil) then
        Continue;
      while (Length(Base) > 1) AND CharInSet(Base[Length(Base)], ['0'..'9']) do
        System.Delete(Base, Length(Base), 1);
      Old:=ATarget[Attribute];
      ATarget[Attribute]:=FreeName(Scope, Base);
      RenameReferences(Scope, Old, ATarget[Attribute]);
    end;
    for I:=0 to ATarget.Count - 1 do
      Visit(ATarget.Children[I]);
  end;

begin
  Scope:=ANode;
  Visit(ANode);
end;

procedure TFormDocument.Select(ANode: TFormNode; AToggle: Boolean);
begin
  if NOT AToggle then
    FSelection.Clear;
  if NOT Assigned(ANode) then
    ANode:=FRoot;
  if FSelection.Contains(ANode.ID) then
    FSelection.Remove(ANode.ID)
  else
  begin
    { The form itself never joins a multiple selection. }
    if ANode = FRoot then
      FSelection.Clear
    else
      FSelection.Remove(FRoot.ID);
    FSelection.Add(ANode.ID);
  end;
  if FSelection.Count = 0 then
    FSelection.Add(FRoot.ID);
end;

procedure TFormDocument.SelectMany(const ANodes: TFormNodes);
var
  Node: TFormNode;
begin
  FSelection.Clear;
  for Node IN ANodes do
    if (Node <> FRoot) AND NOT FSelection.Contains(Node.ID) then
      FSelection.Add(Node.ID);
  if FSelection.Count = 0 then
    FSelection.Add(FRoot.ID);
end;

function TFormDocument.IsSelected(ANode: TFormNode): Boolean;
begin
  Result:=FSelection.Contains(ANode.ID);
end;

function TFormDocument.Selected: TFormNodes;
var
  ID: Integer;
  Node: TFormNode;
begin
  Result:=nil;
  for ID IN FSelection do
  begin
    Node:=Find(ID);
    if Assigned(Node) then
      Result:=Result + [Node];
  end;
end;

function TFormDocument.SelectedRoots: TFormNodes;
var
  Node, Ancestor: TFormNode;
begin
  Result:=nil;
  for Node IN Selected do
  begin
    Ancestor:=Node.Parent;
    while Assigned(Ancestor) AND NOT IsSelected(Ancestor) do
      Ancestor:=Ancestor.Parent;
    if NOT Assigned(Ancestor) then
      Result:=Result + [Node];
  end;
end;

class function TFormDocument.Encode(const ANodes: TFormNodes): String;
var
  Clip, Node: TFormNode;
begin
  Clip:=TFormNode.Create(CLIP_KIND);
  try
    for Node IN ANodes do
      Clip.Add(Node.Clone(False));
    Result:=NodeXml(Clip, False);
  finally
    Clip.Free;
  end;
end;

class function TFormDocument.Decode(const AXml: String): TObjectList<TFormNode>;
var
  Clip, Node: TFormNode;
begin
  Result:=TObjectList<TFormNode>.Create(True);
  if NOT Trim(AXml).StartsWith('<') then
    Exit;
  try
    Clip:=ParseXml(AXml);
  except
    Exit; // Text from another application.
  end;
  if Clip.Kind <> CLIP_KIND then
  begin
    Result.Add(Clip);
    Exit;
  end;
  try
    while Clip.Count > 0 do
    begin
      Node:=Clip.Children[0];
      Node.Detach;
      Result.Add(Node);
    end;
  finally
    Clip.Free;
  end;
end;

end.
