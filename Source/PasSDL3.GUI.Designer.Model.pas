unit PasSDL3.GUI.Designer.Model;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types;

type
  TGuiDesignerElementKind = (gdeRectangle, gdeText, gdeImage);
  TGuiDesignerImageMode = (gdiStretch, gdiContain, gdiCenter, gdiTile);

  TGuiDesignerElement = class
  private
    FID: Int64;
    FName, FCaption, FHint, FFontName: String;
    FBounds: TGuiRect;
    FSelected, FLocked, FVisible, FPreventOverlap: Boolean;
    FOpacity: TGuiFloat;
    FColor, FTextColor, FBorderColor: TGuiColor;
    FDrawable: TGuiDrawable;
    FKind: TGuiDesignerElementKind;
    FImageMode: TGuiDesignerImageMode;
    FZIndex: Integer;
    FTag: NativeInt;
    procedure SetBounds(const AValue: TGuiRect);
    procedure SetOpacity(AValue: TGuiFloat);
  public
    constructor Create;
    function Clone: TGuiDesignerElement;
    function DisplayText: String;
    property ID: Int64 read FID;
    property Name: String read FName write FName;
    property Caption: String read FCaption write FCaption;
    property Hint: String read FHint write FHint;
    property FontName: String read FFontName write FFontName;
    property Bounds: TGuiRect read FBounds write SetBounds;
    property Selected: Boolean read FSelected write FSelected;
    property Locked: Boolean read FLocked write FLocked;
    property Visible: Boolean read FVisible write FVisible;
    property PreventOverlap: Boolean read FPreventOverlap write FPreventOverlap;
    property Opacity: TGuiFloat read FOpacity write SetOpacity;
    property Color: TGuiColor read FColor write FColor;
    property TextColor: TGuiColor read FTextColor write FTextColor;
    property BorderColor: TGuiColor read FBorderColor write FBorderColor;
    property Drawable: TGuiDrawable read FDrawable write FDrawable;
    property Kind: TGuiDesignerElementKind read FKind write FKind;
    property ImageMode: TGuiDesignerImageMode read FImageMode write FImageMode;
    property ZIndex: Integer read FZIndex;
    property Tag: NativeInt read FTag write FTag;
  end;

  TGuiDesignerGuide = record
  private
    FOrientation: TGuiOrientation;
    FPosition: TGuiFloat;
  public
    property Orientation: TGuiOrientation read FOrientation;
    property Position: TGuiFloat read FPosition;
  end;

  TGuiDesignerModel = class
  private
    FGuides: array of TGuiDesignerGuide;
    FGuideRevision: UInt64;
    FElements: TObjectList<TGuiDesignerElement>;
    FSurfaceWidth, FSurfaceHeight: TGuiFloat;
    function GetGuideCount: Integer;
    function GetGuide(AIndex: Integer): TGuiDesignerGuide;
    function GetCount: Integer;
    function GetElement(AIndex: Integer): TGuiDesignerElement;
    procedure NormalizeOrder;
    procedure SetSurfaceWidth(AValue: TGuiFloat);
    procedure SetSurfaceHeight(AValue: TGuiFloat);
  public
    constructor Create;
    destructor Destroy; override;
    function AddElement(const AName: String; const ABounds: TGuiRect;
      AKind: TGuiDesignerElementKind = gdeRectangle): TGuiDesignerElement;
    function Duplicate(AElement: TGuiDesignerElement): TGuiDesignerElement;
    procedure Delete(AElement: TGuiDesignerElement);
    procedure Clear;
    function AddGuide(AOrientation: TGuiOrientation; APosition: TGuiFloat): Integer;
    procedure MoveGuide(AIndex: Integer; APosition: TGuiFloat);
    procedure DeleteGuide(AIndex: Integer);
    property GuideCount: Integer read GetGuideCount;
    property Guides[AIndex: Integer]: TGuiDesignerGuide read GetGuide;
    property GuideRevision: UInt64 read FGuideRevision;
    function IndexOf(AElement: TGuiDesignerElement): Integer;
    function FindElement(AID: Int64): TGuiDesignerElement;
    procedure SetZIndex(AElement: TGuiDesignerElement; AIndex: Integer);
    function Clone: TGuiDesignerModel;
    procedure Assign(ASource: TGuiDesignerModel);
    procedure SaveToStream(AStream: TStream);
    procedure LoadFromStream(AStream: TStream);
    property Count: Integer read GetCount;
    property Elements[AIndex: Integer]: TGuiDesignerElement read GetElement; default;
    property SurfaceWidth: TGuiFloat read FSurfaceWidth write SetSurfaceWidth;
    property SurfaceHeight: TGuiFloat read FSurfaceHeight write SetSurfaceHeight;
  end;

procedure GuiValidateDesignerBounds(const ABounds: TGuiRect);

implementation

var
  NextDesignerID: Int64 = 0;

procedure CheckNumber(AValue, AMin, AMax: Double);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < AMin) OR (AValue > AMax) then
    raise EArgumentException.Create('Designer value outside its finite range');
end;

procedure GuiValidateDesignerBounds(const ABounds: TGuiRect);
begin
  CheckNumber(ABounds.Left, -1000000, 1000000);
  CheckNumber(ABounds.Top, -1000000, 1000000);
  CheckNumber(ABounds.Width, 1, 1000000);
  CheckNumber(ABounds.Height, 1, 1000000);
end;

constructor TGuiDesignerElement.Create;
begin
  inherited;
  Inc(NextDesignerID);
  FID:=NextDesignerID;
  FBounds:=GuiRect(0, 0, 100, 80);
  FVisible:=True;
  FOpacity:=1;
  FColor:=GuiColor(54, 105, 140);
  FTextColor:=GuiColor(240, 243, 246);
  FBorderColor:=GuiColor(109, 153, 184);
end;

procedure TGuiDesignerElement.SetBounds(const AValue: TGuiRect);
begin
  GuiValidateDesignerBounds(AValue);
  FBounds:=AValue;
end;

procedure TGuiDesignerElement.SetOpacity(AValue: TGuiFloat);
begin
  CheckNumber(AValue, 0, 1);
  FOpacity:=AValue;
end;

function TGuiDesignerElement.DisplayText: String;
begin
  Result:=FCaption;
  if Result = '' then Result:=FName;
end;

function TGuiDesignerElement.Clone: TGuiDesignerElement;
begin
  Result:=TGuiDesignerElement.Create;
  Result.FID:=FID;
  Result.FName:=FName;
  Result.FCaption:=FCaption;
  Result.FHint:=FHint;
  Result.FFontName:=FFontName;
  Result.FBounds:=FBounds;
  Result.FSelected:=FSelected;
  Result.FLocked:=FLocked;
  Result.FVisible:=FVisible;
  Result.FPreventOverlap:=FPreventOverlap;
  Result.FOpacity:=FOpacity;
  Result.FColor:=FColor;
  Result.FTextColor:=FTextColor;
  Result.FBorderColor:=FBorderColor;
  Result.FDrawable:=FDrawable;
  Result.FKind:=FKind;
  Result.FImageMode:=FImageMode;
  Result.FZIndex:=FZIndex;
  Result.FTag:=FTag;
end;

constructor TGuiDesignerModel.Create;
begin
  inherited;
  FElements:=TObjectList<TGuiDesignerElement>.Create(True);
  FSurfaceWidth:=1920;
  FSurfaceHeight:=1080;
end;

destructor TGuiDesignerModel.Destroy;
begin
  FElements.Free;
  inherited;
end;

procedure TGuiDesignerModel.SetSurfaceWidth(AValue: TGuiFloat);
begin
  CheckNumber(AValue, 8, 1000000);
  FSurfaceWidth:=AValue;
end;

procedure TGuiDesignerModel.SetSurfaceHeight(AValue: TGuiFloat);
begin
  CheckNumber(AValue, 8, 1000000);
  FSurfaceHeight:=AValue;
end;

function TGuiDesignerModel.GetCount: Integer;
begin
  Result:=FElements.Count;
end;

function TGuiDesignerModel.GetElement(AIndex: Integer): TGuiDesignerElement;
begin
  Result:=FElements[AIndex];
end;

procedure TGuiDesignerModel.NormalizeOrder;
var I: Integer;
begin
  for I:=0 to Count - 1 do FElements[I].FZIndex:=I;
end;

function TGuiDesignerModel.AddElement(const AName: String; const ABounds: TGuiRect;
  AKind: TGuiDesignerElementKind): TGuiDesignerElement;
begin
  GuiValidateDesignerBounds(ABounds);
  if Count >= 10000 then raise EArgumentException.Create('Too many designer elements');
  Result:=TGuiDesignerElement.Create;
  Result.Name:=AName;
  Result.Bounds:=ABounds;
  Result.Kind:=AKind;
  Result.FZIndex:=Count;
  FElements.Add(Result);
end;

function TGuiDesignerModel.Duplicate(AElement: TGuiDesignerElement): TGuiDesignerElement;
begin
  if AElement = nil then raise EArgumentNilException.Create('Designer element');
  if Count >= 10000 then raise EArgumentException.Create('Too many designer elements');
  Result:=AElement.Clone;
  Inc(NextDesignerID);
  Result.FID:=NextDesignerID;
  Result.FZIndex:=Count;
  FElements.Add(Result);
end;

procedure TGuiDesignerModel.Delete(AElement: TGuiDesignerElement);
begin
  FElements.Remove(AElement);
  NormalizeOrder;
end;

function TGuiDesignerModel.GetGuideCount: Integer;
begin
  Result:=Length(FGuides);
end;

function TGuiDesignerModel.GetGuide(AIndex: Integer): TGuiDesignerGuide;
begin
  if (AIndex < 0) OR (AIndex >= GuideCount) then raise EArgumentOutOfRangeException.Create('Designer guide index');
  Result:=FGuides[AIndex];
end;

function TGuiDesignerModel.AddGuide(AOrientation: TGuiOrientation; APosition: TGuiFloat): Integer;
begin
  CheckNumber(APosition, -1000000, 1000000);
  Result:=GuideCount;
  if Result >= 10000 then raise EArgumentException.Create('Too many designer guides');
  SetLength(FGuides, Result + 1);
  FGuides[Result].FOrientation:=AOrientation;
  FGuides[Result].FPosition:=APosition;
  Inc(FGuideRevision);
end;

procedure TGuiDesignerModel.MoveGuide(AIndex: Integer; APosition: TGuiFloat);
begin
  CheckNumber(APosition, -1000000, 1000000);
  if GetGuide(AIndex).Position = APosition then Exit;
  FGuides[AIndex].FPosition:=APosition;
  Inc(FGuideRevision);
end;

procedure TGuiDesignerModel.DeleteGuide(AIndex: Integer);
var I: Integer;
begin
  GetGuide(AIndex);
  for I:=AIndex to GuideCount - 2 do FGuides[I]:=FGuides[I + 1];
  SetLength(FGuides, GuideCount - 1);
  Inc(FGuideRevision);
end;

procedure TGuiDesignerModel.Clear;
begin
  FElements.Clear;
  SetLength(FGuides, 0);
  Inc(FGuideRevision);
end;

function TGuiDesignerModel.IndexOf(AElement: TGuiDesignerElement): Integer;
begin
  Result:=FElements.IndexOf(AElement);
end;

function TGuiDesignerModel.FindElement(AID: Int64): TGuiDesignerElement;
var I: Integer;
begin
  Result:=nil;
  for I:=0 to Count - 1 do
    if FElements[I].ID = AID then Exit(FElements[I]);
end;

procedure TGuiDesignerModel.SetZIndex(AElement: TGuiDesignerElement; AIndex: Integer);
var Index: Integer;
begin
  Index:=IndexOf(AElement);
  if Index < 0 then raise EArgumentException.Create('Foreign designer element');
  FElements.Move(Index, EnsureRange(AIndex, 0, Count - 1));
  NormalizeOrder;
end;

function TGuiDesignerModel.Clone: TGuiDesignerModel;
begin
  Result:=TGuiDesignerModel.Create;
  try
    Result.Assign(Self);
  except
    Result.Free;
    raise;
  end;
end;

procedure TGuiDesignerModel.Assign(ASource: TGuiDesignerModel);
var Elements: TObjectList<TGuiDesignerElement>;
    I: Integer;
begin
  if ASource = nil then raise EArgumentNilException.Create('Designer model');
  if ASource = Self then Exit;
  Elements:=TObjectList<TGuiDesignerElement>.Create(True);
  try
    for I:=0 to ASource.Count - 1 do Elements.Add(ASource[I].Clone);
    FGuides:=Copy(ASource.FGuides);
    Inc(FGuideRevision);
  except
    Elements.Free;
    raise;
  end;
  FElements.Free;
  FElements:=Elements;
  FSurfaceWidth:=ASource.SurfaceWidth;
  FSurfaceHeight:=ASource.SurfaceHeight;
  NormalizeOrder;
end;

procedure WriteInteger(AStream: TStream; AValue: Int64);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

function ReadInteger(AStream: TStream; AMin, AMax: Int64): Int64;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
  if (Result < AMin) OR (Result > AMax) then raise EReadError.Create('Invalid designer data');
end;

procedure WriteFloat(AStream: TStream; AValue: Single);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

function ReadFloat(AStream: TStream; AMin, AMax: Single): Single;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
  CheckNumber(Result, AMin, AMax);
end;

procedure WriteText(AStream: TStream; const AValue: String);
var Text: UTF8String;
begin
  Text:=UTF8Encode(UnicodeString(AValue));
  if Length(Text) > 1048576 then raise EWriteError.Create('Designer string too long');
  WriteInteger(AStream, Length(Text));
  if Length(Text) > 0 then AStream.WriteBuffer(Text[1], Length(Text));
end;

function ReadText(AStream: TStream): String;
var Text: UTF8String;
    Count: Integer;
begin
  Count:=ReadInteger(AStream, 0, 1048576);
  SetLength(Text, Count);
  if Count > 0 then AStream.ReadBuffer(Text[1], Count);
  Result:=String(UTF8ToString(Text));
end;

procedure WriteColor(AStream: TStream; const AColor: TGuiColor);
begin
  WriteInteger(AStream, Int64(AColor.R) + Int64(AColor.G) * 256 + Int64(AColor.B) * 65536 + Int64(AColor.A) * 16777216);
end;

function ReadColor(AStream: TStream): TGuiColor;
var Value: Int64;
begin
  Value:=ReadInteger(AStream, 0, $FFFFFFFF);
  Result:=GuiColor(Value AND 255, (Value SHR 8) AND 255, (Value SHR 16) AND 255, (Value SHR 24) AND 255);
end;

procedure TGuiDesignerModel.SaveToStream(AStream: TStream);
var I: Integer;
    Element: TGuiDesignerElement;
begin
  if GuideCount = 0 then WriteInteger(AStream, $3144534150) else WriteInteger(AStream, $3244534150); // PASD1 / PASD2
  WriteFloat(AStream, SurfaceWidth);
  WriteFloat(AStream, SurfaceHeight);
  WriteInteger(AStream, Count);
  for I:=0 to Count - 1 do
  begin
    Element:=Elements[I];
    WriteText(AStream, Element.Name);
    WriteText(AStream, Element.Caption);
    WriteText(AStream, Element.Hint);
    WriteText(AStream, Element.FontName);
    WriteFloat(AStream, Element.Bounds.Left);
    WriteFloat(AStream, Element.Bounds.Top);
    WriteFloat(AStream, Element.Bounds.Width);
    WriteFloat(AStream, Element.Bounds.Height);
    WriteFloat(AStream, Element.Opacity);
    WriteInteger(AStream, Ord(Element.Kind));
    WriteInteger(AStream, Ord(Element.ImageMode));
    WriteInteger(AStream, Ord(Element.Visible) + Ord(Element.Locked) * 2 + Ord(Element.PreventOverlap) * 4);
    WriteColor(AStream, Element.Color);
    WriteColor(AStream, Element.TextColor);
    WriteColor(AStream, Element.BorderColor);
  end;
  if GuideCount > 0 then
  begin
    WriteInteger(AStream, GuideCount);
    for I:=0 to GuideCount - 1 do
    begin
      WriteInteger(AStream, Ord(Guides[I].Orientation));
      WriteFloat(AStream, Guides[I].Position);
    end;
  end;
end;

procedure TGuiDesignerModel.LoadFromStream(AStream: TStream);
var Model: TGuiDesignerModel;
    Element: TGuiDesignerElement;
    I, Count, Flags: Integer;
    Rect: TGuiRect;
    Name, Caption, Hint, Font: String;
    Magic: Int64;
    Orientation: TGuiOrientation;
begin
  Magic:=ReadInteger(AStream, $3144534150, $3244534150);
  if (Magic <> $3144534150) AND (Magic <> $3244534150) then raise EReadError.Create('Unknown designer format');
  Model:=TGuiDesignerModel.Create;
  try
    Model.SurfaceWidth:=ReadFloat(AStream, 8, 1000000);
    Model.SurfaceHeight:=ReadFloat(AStream, 8, 1000000);
    Count:=ReadInteger(AStream, 0, 10000);
    for I:=0 to Count - 1 do
    begin
      Name:=ReadText(AStream);
      Caption:=ReadText(AStream);
      Hint:=ReadText(AStream);
      Font:=ReadText(AStream);
      Rect.Left:=ReadFloat(AStream, -1000000, 1000000);
      Rect.Top:=ReadFloat(AStream, -1000000, 1000000);
      Rect.Width:=ReadFloat(AStream, 1, 1000000);
      Rect.Height:=ReadFloat(AStream, 1, 1000000);
      Element:=Model.AddElement(Name, Rect);
      Element.Caption:=Caption;
      Element.Hint:=Hint;
      Element.FontName:=Font;
      Element.Opacity:=ReadFloat(AStream, 0, 1);
      Element.Kind:=TGuiDesignerElementKind(ReadInteger(AStream, 0, Ord(High(TGuiDesignerElementKind))));
      Element.ImageMode:=TGuiDesignerImageMode(ReadInteger(AStream, 0, Ord(High(TGuiDesignerImageMode))));
      Flags:=ReadInteger(AStream, 0, 7);
      Element.Visible:=(Flags AND 1) <> 0;
      Element.Locked:=(Flags AND 2) <> 0;
      Element.PreventOverlap:=(Flags AND 4) <> 0;
      Element.Color:=ReadColor(AStream);
      Element.TextColor:=ReadColor(AStream);
      Element.BorderColor:=ReadColor(AStream);
    end;
    if Magic = $3244534150 then
    begin
      Count:=ReadInteger(AStream, 0, 10000);
      for I:=0 to Count - 1 do
      begin
        Orientation:=TGuiOrientation(ReadInteger(AStream, 0, Ord(High(TGuiOrientation))));
        Model.AddGuide(Orientation, ReadFloat(AStream, -1000000, 1000000));
      end;
    end;
    Assign(Model);
  finally
    Model.Free;
  end;
end;

end.
