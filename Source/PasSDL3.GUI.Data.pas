unit PasSDL3.GUI.Data;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Core;

type
  { A provider exposes the current view, including only expanded descendants.
    ParentIndex is a view index. A leaf need only supply Key and Text. }
  TGuiVirtualItem = record
  private
    FKey, FText: String;
    FLevel, FParentIndex: Integer;
    FExpanded, FHasChildren: Boolean;
  public
    property Key: String read FKey write FKey;
    property Text: String read FText write FText;
    property Level: Integer read FLevel write FLevel;
    property ParentIndex: Integer read FParentIndex write FParentIndex;
    property Expanded: Boolean read FExpanded write FExpanded;
    property HasChildren: Boolean read FHasChildren write FHasChildren;
  end;

  TGuiReadItemEvent = function(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem of object;
  TGuiExpandItemEvent = procedure(Sender: TGuiControl; AIndex: Integer; AExpanded: Boolean) of object;

function GuiVirtualItem(const AKey, AText: String): TGuiVirtualItem;

implementation

function GuiVirtualItem(const AKey, AText: String): TGuiVirtualItem;
begin
  Result:=Default(TGuiVirtualItem);
  Result.Key:=AKey;
  Result.Text:=AText;
  Result.ParentIndex:=-1;
end;

end.
