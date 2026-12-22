unit PasSDL3.GUI.Loader.Form;

{ The class behind a form from an XML file, much like a Delphi form behind its
  DFM. Fields named after controls and methods named in event attributes connect
  while loading. The Form Designer writes descendants of this class. }

interface

uses
  SysUtils,
  Classes,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Loader.XML;

type
  TGuiXmlForm = class
  private
    FForm: TGuiControl;
    function Build(const ASource: String; AIsFile: Boolean; AParent: TGuiControl): TGuiControl;
    function EmbeddedXml(out AXml: String): Boolean;
  protected
    { Return the action behind an ID such as file.save. }
    function ResolveAction(const AID: String): TGuiAction; virtual;
    { Return the image behind a file name. }
    function ResolveImage(const AName: String): TGuiDrawable; virtual;
    { The file Load opens when the form is not embedded: the XML file with the name
      of the unit, beside the program. }
    function FormFile: String; virtual;
    { Called once all fields and events are connected. }
    procedure Loaded; virtual;
  public
    { Load takes the form from the resources of the program, or from FormFile if it
      is not embedded. The Form Designer sets this up in the unit.
      AParent owns the controls. Keep this object alive for as long as they are:
      their events call it. Its fields are not valid once the controls are gone. }
    function Load(AParent: TGuiControl): TGuiControl;
    function LoadFromFile(const AFileName: String; AParent: TGuiControl): TGuiControl;
    function LoadFromString(const AXml: String; AParent: TGuiControl): TGuiControl;
    { The root control of the form. }
    property Form: TGuiControl read FForm;
  end;

implementation

uses
  Types;

function TGuiXmlForm.ResolveAction(const AID: String): TGuiAction;
begin
  raise EArgumentException.CreateFmt('%s must override ResolveAction for "%s"', [ClassName, AID]);
end;

function TGuiXmlForm.ResolveImage(const AName: String): TGuiDrawable;
begin
  raise EArgumentException.CreateFmt('%s must override ResolveImage for "%s"', [ClassName, AName]);
end;

procedure TGuiXmlForm.Loaded;
begin
end;

function TGuiXmlForm.Build(const ASource: String; AIsFile: Boolean; AParent: TGuiControl): TGuiControl;
var
  Loader: TGuiXmlLoader;
begin
  FForm:=nil;
  Loader:=TGuiXmlLoader.Create;
  try
    Loader.EventTarget:=Self;
    Loader.OnResolveAction:=ResolveAction;
    Loader.OnResolveImage:=ResolveImage;
    if AIsFile then
      FForm:=Loader.LoadFromFile(ASource, AParent)
    else
      FForm:=Loader.LoadFromString(ASource, AParent);
  finally
    Loader.Free;
  end;
  Loaded;
  Result:=FForm;
end;

function TGuiXmlForm.FormFile: String;
begin
  Result:=ExtractFilePath(ParamStr(0)) + UnitName + '.xml';
end;

{ Descendants share the form of their parent class unless they have their own. }
function TGuiXmlForm.EmbeddedXml(out AXml: String): Boolean;
var
  Source: TClass;
  Name: String;
  Stream: TResourceStream;
  Bytes: TBytes;
begin
  Source:=ClassType;
  while Source <> TGuiXmlForm do
  begin
    Name:=UpperCase(Source.ClassName) + '.XML';
    if FindResource(FindClassHInstance(Source), PChar(Name), RT_RCDATA) <> 0 then
    begin
      Stream:=TResourceStream.Create(FindClassHInstance(Source), Name, RT_RCDATA);
      try
        SetLength(Bytes, Stream.Size);
        Stream.ReadBuffer(Bytes, Length(Bytes));
      finally
        Stream.Free;
      end;
      AXml:=TEncoding.UTF8.GetString(Bytes);
      Exit(True);
    end;
    Source:=Source.ClassParent;
  end;
  Result:=False;
end;

function TGuiXmlForm.Load(AParent: TGuiControl): TGuiControl;
var
  Xml, FileName: String;
begin
  if EmbeddedXml(Xml) then
    Exit(LoadFromString(Xml, AParent));
  FileName:=FormFile;
  if NOT FileExists(FileName) then
    raise EFileNotFoundException.CreateFmt('%s is missing. Copy the form there, or embed it in the program.', [FileName]);
  Result:=LoadFromFile(FileName, AParent);
end;

function TGuiXmlForm.LoadFromFile(const AFileName: String; AParent: TGuiControl): TGuiControl;
begin
  Result:=Build(AFileName, True, AParent);
end;

function TGuiXmlForm.LoadFromString(const AXml: String; AParent: TGuiControl): TGuiControl;
begin
  Result:=Build(AXml, False, AParent);
end;

end.
