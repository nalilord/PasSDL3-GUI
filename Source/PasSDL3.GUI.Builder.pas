unit PasSDL3.GUI.Builder;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Range;

type
  TGuiBuilderClass = class of TGuiControl;

  TGuiBuilder = class
  private type
    TEntry = class(TGuiControlRef)
    public
      FUsed, FCreated: Boolean;
    end;
  private
    FParent: TGuiControlRef;
    FEntries: TStringList;
    FOrder: TList;
    FBuilding: Boolean;
    function GetParent: TGuiControl;
    function RequireParent: TGuiControl;
    procedure Finish(ACommit: Boolean);
  public
    constructor Create(AParent: TGuiControl);
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure CancelUpdate;
    function Find(const AKey: String): TGuiControl;
    function Item(const AKey: String; AClass: TGuiBuilderClass; const ABounds: TGuiRect): TGuiControl;
    function Text(const AKey, ACaption: String; const ABounds: TGuiRect): TGuiLabel;
    function Button(const AKey, ACaption: String; const ABounds: TGuiRect; AClick: TGuiNotifyEvent = nil): TGuiButton;
    function Edit(const AKey, AInitial: String; const ABounds: TGuiRect; AChange: TGuiNotifyEvent = nil): TGuiEdit;
    function CheckBox(const AKey, ACaption: String; AInitial: Boolean; const ABounds: TGuiRect;
      AChange: TGuiNotifyEvent = nil): TGuiCheckBox;
    function Slider(const AKey: String; AMin, AMax, AInitial: TGuiFloat; const ABounds: TGuiRect;
      AChange: TGuiNotifyEvent = nil): TGuiSlider;
    property Parent: TGuiControl read GetParent;
  end;

implementation

constructor TGuiBuilder.Create(AParent: TGuiControl);
begin
  inherited Create;
  if NOT Assigned(AParent) then raise EArgumentException.Create('A builder needs a parent');
  FParent:=TGuiControlRef.Create(AParent);
  FEntries:=TStringList.Create;
  FEntries.CaseSensitive:=True;
  FEntries.Sorted:=True;
  FEntries.OwnsObjects:=True;
  FOrder:=TList.Create;
end;

destructor TGuiBuilder.Destroy;
begin
  FOrder.Free;
  FEntries.Free;
  FParent.Free;
  inherited;
end;

function TGuiBuilder.GetParent: TGuiControl;
begin
  Result:=FParent.Control;
end;

function TGuiBuilder.RequireParent: TGuiControl;
begin
  Result:=Parent;
  if NOT Assigned(Result) then raise EInvalidOpException.Create('Builder parent was destroyed');
end;

procedure TGuiBuilder.BeginUpdate;
var
  I: Integer;
  Entry: TEntry;
begin
  RequireParent;
  if FBuilding then raise EInvalidOpException.Create('Builder update already started');
  FOrder.Clear;
  for I:=0 to FEntries.Count - 1 do
  begin
    Entry:=TEntry(FEntries.Objects[I]);
    Entry.FUsed:=False;
    Entry.FCreated:=False;
  end;
  FBuilding:=True;
end;

procedure TGuiBuilder.Finish(ACommit: Boolean);
var
  I, J, First: Integer;
  Entry: TEntry;
  C: TGuiControl;
begin
  if NOT FBuilding then raise EInvalidOpException.Create('No builder update in progress');
  FBuilding:=False;
  if NOT Assigned(Parent) then
  begin
    FEntries.Clear;
    FOrder.Clear;
    Exit;
  end;
  for I:=FEntries.Count - 1 downto 0 do
  begin
    Entry:=TEntry(FEntries.Objects[I]);
    C:=Entry.Control;
    if (ACommit AND NOT Entry.FUsed) OR (NOT ACommit AND Entry.FCreated) then
    begin
      if Assigned(C) AND (C.Parent = Parent) then C.Free;
      FEntries.Delete(I);
    end;
  end;
  if NOT ACommit then Exit;

  { Move only when declaration order changed. This preserves focus and
    capture, and leaves unmanaged siblings in their original relative order. }
  First:=Parent.ChildCount - FOrder.Count;
  for I:=0 to FOrder.Count - 1 do
  begin
    C:=TEntry(FOrder[I]).Control;
    if (First < 0) OR (Parent.Children[First + I] <> C) then
    begin
      for J:=0 to FOrder.Count - 1 do
      begin
        C:=TEntry(FOrder[J]).Control;
        if Assigned(C) AND (C.Parent = Parent) then C.BringToFront;
      end;
      Parent.InvalidateLayout;
      Break;
    end;
  end;
end;

procedure TGuiBuilder.EndUpdate;
begin
  Finish(True);
end;

procedure TGuiBuilder.CancelUpdate;
begin
  Finish(False);
end;

function TGuiBuilder.Find(const AKey: String): TGuiControl;
var
  Index: Integer;
begin
  Result:=nil;
  if NOT Assigned(Parent) then Exit;
  if NOT FEntries.Find(AKey, Index) then Exit;
  Result:=TEntry(FEntries.Objects[Index]).Control;
  if Assigned(Result) AND (Result.Parent <> Parent) then Result:=nil;
end;

function TGuiBuilder.Item(const AKey: String; AClass: TGuiBuilderClass; const ABounds: TGuiRect): TGuiControl;
var
  Entry: TEntry;
  Index: Integer;
  Owner: TGuiControl;
begin
  if NOT FBuilding then raise EInvalidOpException.Create('Call BeginUpdate before adding items');
  Owner:=RequireParent;
  if (AKey = '') OR NOT Assigned(AClass) then raise EArgumentException.Create('An item needs a key and class');
  if FEntries.Find(AKey, Index) then Entry:=TEntry(FEntries.Objects[Index])
  else
  begin
    Entry:=TEntry.Create(nil);
    FEntries.AddObject(AKey, Entry);
  end;
  if Entry.FUsed then raise EArgumentException.Create('Duplicate builder key ' + AKey);
  Result:=Entry.Control;
  if Assigned(Result) AND (Result.Parent <> Owner) then Result:=nil;
  if Assigned(Result) AND (Result.ClassType <> AClass) then raise EArgumentException.Create('Changed class for builder key ' + AKey);
  if NOT Assigned(Result) then
  begin
    Result:=AClass.Create;
    try
      Result.Name:=AKey;
      Result.Bounds:=ABounds;
      Owner.Add(Result);
      if Result.Parent <> Owner then raise EArgumentException.Create('Builder needs a direct child container');
      Entry.Control:=Result;
      Entry.FCreated:=True;
    except
      Result.Free;
      raise;
    end;
  end else
    Result.Bounds:=ABounds;
  Entry.FUsed:=True;
  FOrder.Add(Entry);
end;

function TGuiBuilder.Text(const AKey, ACaption: String; const ABounds: TGuiRect): TGuiLabel;
begin
  Result:=TGuiLabel(Item(AKey, TGuiLabel, ABounds));
  Result.Caption:=ACaption;
end;

function TGuiBuilder.Button(const AKey, ACaption: String; const ABounds: TGuiRect; AClick: TGuiNotifyEvent): TGuiButton;
begin
  Result:=TGuiButton(Item(AKey, TGuiButton, ABounds));
  Result.Caption:=ACaption;
  Result.OnClick:=AClick;
end;

function TGuiBuilder.Edit(const AKey, AInitial: String; const ABounds: TGuiRect; AChange: TGuiNotifyEvent): TGuiEdit;
begin
  Result:=TGuiEdit(Item(AKey, TGuiEdit, ABounds));
  if TEntry(FOrder.Last).FCreated then Result.Text:=AInitial;
  Result.OnChange:=AChange;
end;

function TGuiBuilder.CheckBox(const AKey, ACaption: String; AInitial: Boolean; const ABounds: TGuiRect;
  AChange: TGuiNotifyEvent): TGuiCheckBox;
begin
  Result:=TGuiCheckBox(Item(AKey, TGuiCheckBox, ABounds));
  Result.Caption:=ACaption;
  if TEntry(FOrder.Last).FCreated then Result.Checked:=AInitial;
  Result.OnChange:=AChange;
end;

function TGuiBuilder.Slider(const AKey: String; AMin, AMax, AInitial: TGuiFloat; const ABounds: TGuiRect;
  AChange: TGuiNotifyEvent): TGuiSlider;
begin
  if AMax < AMin then raise EArgumentException.Create('Inverted slider range');
  Result:=TGuiSlider(Item(AKey, TGuiSlider, ABounds));
  Result.OnChange:=nil;
  try
    if Result.MinValue <> AMin then Result.MinValue:=AMin;
    if Result.MaxValue <> AMax then Result.MaxValue:=AMax;
    if TEntry(FOrder.Last).FCreated then Result.Value:=AInitial;
  finally
    Result.OnChange:=AChange;
  end;
end;

end.
