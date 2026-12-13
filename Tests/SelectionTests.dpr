program SelectionTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI.Core, PasSDL3.GUI, DataTestCanvas;

type
  TProbe = class
    FReads, FLast, FExpanded: Integer;
    function Item(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
    procedure Expand(Sender: TGuiControl; AIndex: Integer; AExpanded: Boolean);
    function GridKey(Sender: TGuiControl; AIndex: Integer): String;
  end;

function TProbe.GridKey(Sender: TGuiControl; AIndex: Integer): String;
begin
  Result:=TGuiDataGrid(Sender).Cells[AIndex, 0];
end;

function TProbe.Item(Sender: TGuiControl; AIndex: Integer): TGuiVirtualItem;
begin
  Inc(FReads);
  FLast:=AIndex;
  Result:=GuiVirtualItem(IntToStr(AIndex), 'Row ' + IntToStr(AIndex));
  Result.HasChildren:=AIndex = 0;
end;

procedure TProbe.Expand(Sender: TGuiControl; AIndex: Integer; AExpanded: Boolean);
begin
  if (AIndex = 0) AND AExpanded then Inc(FExpanded);
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Send(C: TGuiControl; K: TGuiEventKind; X, Y: TGuiFloat; M: TGuiEventModifiers = []; AKey: Integer = 0);
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=K;
  E.Button:=gmbLeft;
  E.Position:=GuiPoint(X, Y);
  E.Modifiers:=M;
  E.KeyCode:=AKey;
  C.HandleEvent(E);
end;

procedure Click(C: TGuiControl; X, Y: TGuiFloat; M: TGuiEventModifiers = []);
begin
  Send(C, gekMouseDown, X, Y, M);
  Send(C, gekMouseUp, X, Y, M);
end;

procedure Run;
var
  S: TGuiSelection;
  L: TGuiListBox;
  T: TGuiTreeView;
  V: TGuiListView;
  G: TGuiDataGrid;
  H: TGuiThumbnailList;
  P: TProbe;
  I: Integer;
  A, B: TGuiRect;
  C: TDataTestCanvas;
begin
  S:=TGuiSelection.Create;
  L:=TGuiListBox.Create;
  T:=TGuiTreeView.Create;
  V:=TGuiListView.Create;
  G:=TGuiDataGrid.Create;
  H:=TGuiThumbnailList.Create;
  C:=TDataTestCanvas.Create;
  P:=TProbe.Create;
  try
    L.Arrange(GuiRect(0, 0, 230, 160));
    T.Arrange(L.Bounds);
    G.Arrange(L.Bounds);
    V.Arrange(L.Bounds);
    H.Arrange(GuiRect(0, 0, 360, 270));
    V.AddColumn('ID', 180);
    G.AddColumn('ID', 180, ggdInteger);
    G.OnItemKey:=P.GridKey;
    for I:=0 to 11 do
    begin
      L.AddItem(IntToStr(I));
      T.AddNode(IntToStr(I), Ord(I IN [1, 2]));
      V.AddRow([IntToStr(11 - I)]);
      G.AddRow([IntToStr(I)]);
      H.AddItem(IntToStr(I), GuiEmptyDrawable);
    end;
    L.Selection:=S;
    V.Selection:=S;
    T.Selection:=S;
    G.Selection:=S;
    H.Selection:=S;
    Click(L, 50, 15);
    Click(L, 50, 78, [gemCtrl]);
    Check((S.Count = 2) AND S.Contains('0') AND S.Contains('2'), 'Ctrl toggles record identities');
    Check(V.RowSelected[11] AND V.RowSelected[9] AND T.IsSelected(2) AND H.IsSelected(0), 'Five views share keys across different orders');
    Send(L, gekKeyDown, 0, 0, [gemShift], $40000051);
    Check((S.Count = 2) AND S.Contains('2') AND S.Contains('3'), 'Shift extends from the toggled key');
    L.Items.Move(2, 0);
    Click(L, 50, 48, [gemShift]);
    Check((S.Count = 2) AND S.Contains('0') AND S.Contains('2'), 'Range anchor follows reordered item');
    Click(T, 50, 15);
    T.Nodes[0].Expanded:=False;
    Check(T.VisibleCount = 10, 'Expansion invalidates the visible index');
    Send(T, gekKeyDown, 0, 0, [gemShift], $40000051);
    Check((S.Count = 2) AND S.Contains('3') AND NOT S.Contains('1'), 'Tree range skips collapsed descendants');
    G.SortByColumn(0, gsdDescending);
    Check(G.IsSelected(8) AND G.IsSelected(11), 'Grid selection follows sort');
    G.Filter:='3';
    Check((G.VisibleCount = 1) AND G.IsSelected(0) AND (S.Count = 2), 'Filter retains hidden keys');
    G.Filter:='';
    A:=G.CellRect(0, 0);
    Click(G, A.Left + 20, A.Top + 10);
    Check(S.Contains('11') AND (S.Count = 1), 'Grid passes source index to key callback');
    A:=H.ItemRect(0);
    B:=H.ItemRect(3);
    Send(H, gekMouseDown, A.Left + 4, A.Top + 4);
    Send(H, gekMouseMove, B.Left + 5, B.Top + 4);
    Check((S.Count = 4) AND H.SuppressReleaseClick, 'Two-dimensional marquee selects intersecting tiles');
    Send(H, gekKeyDown, 0, 0, [], 27);
    Check(S.Contains('11') AND (S.Count = 1), 'Escape restores the pre-drag selection');
    Send(V, gekMouseDown, 70, 42);
    Send(V, gekMouseMove, 100, 103);
    Send(V, gekMouseUp, 100, 103);
    Check((S.Count = 3) AND V.RowSelected[2] AND (V.SelectedCount = 3), 'List view range integrates with existing row API');
    Send(L, gekMouseDown, 55, 15);
    Send(L, gekMouseMove, 60, 170);
    Sleep(30);
    L.UpdateInteraction(gisMotion);
    Check(L.ScrollY > 0, 'Holding the pointer at the edge scrolls the selection');
    Send(L, gekCancel, 0, 0);
    Check((S.Count = 3) AND S.Contains('11'), 'Pointer capture loss rolls back the drag');
    L.SetVirtualRows(1000000, P.Item);
    T.SetVirtualRows(1000000, P.Item, P.Expand);
    Click(T, 11, 12);
    Check(P.FExpanded = 1, 'Virtual expander delegates to the provider');
    L.ScrollY:=L.MaxScrollY;
    T.ScrollY:=T.MaxScrollY;
    P.FReads:=0;
    L.Paint(C);
    Check((P.FReads <= 7) AND (P.FLast = 999999), 'Million row list reads only visible items');
    P.FReads:=0;
    T.Paint(C);
    Check((P.FReads <= 8) AND (P.FLast = 999999) AND (C.ClipDepth = 0), 'Million row tree reads only visible nodes');
    L.SetVirtualRows(0, nil);
    T.SetVirtualRows(0, nil);
    Check((L.ItemCount = 12) AND (T.VisibleCount = 10), 'Leaving virtual mode restores local contents');
    FreeAndNil(S);
    Check((L.Selection = nil) AND (T.Selection = nil) AND (V.Selection = nil) AND
      (H.Selection = nil) AND (G.Selection = nil), 'Freeing model detaches every view');
  finally
    P.Free;
    C.Free;
    H.Free;
    G.Free;
    V.Free;
    T.Free;
    L.Free;
    S.Free;
  end;
end;

begin
  Run;
end.
