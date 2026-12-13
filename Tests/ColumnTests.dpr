program ColumnTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI, DataTestCanvas;

type
  TProbe = class
    FReads, FQueries, FKeys, FLast: Integer;
    FFilter: String;
    FFirstCol, FLastCol, FLastRow, FFirstRow: Boolean;
    function Fetch(Sender: TGuiControl; ARow, AColumn: Integer): String;
    function Store(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean;
    procedure Query(Sender: TGuiControl; const AFilter: String; const ASort: TGuiSortKeys);
  end;

function TProbe.Fetch(Sender: TGuiControl; ARow, AColumn: Integer): String;
begin
  Inc(FReads);
  if AColumn = 0 then FFirstCol:=True;
  if AColumn = 99 then FLastCol:=True;
  if ARow = 0 then FFirstRow:=True;
  if ARow = 999999 then FLastRow:=True;
  Result:=IntToStr(ARow) + ' / ' + IntToStr(AColumn);
end;

function TProbe.Store(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean;
begin
  Result:=AValue <> '';
  FLast:=ARow;
end;

procedure TProbe.Query(Sender: TGuiControl; const AFilter: String; const ASort: TGuiSortKeys);
begin
  Inc(FQueries);
  FFilter:=AFilter;
  FKeys:=Length(ASort);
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

procedure Run;
var
  G, Small: TGuiDataGrid;
  V: TGuiListView;
  L: TGuiColumnLayout;
  P: TProbe;
  I: Integer;
  A, B: TGuiRect;
  C: TDataTestCanvas;
  Saved, Before: String;
  Editor: TGuiEdit;
  Failed: Boolean;
  Context: TGuiContext;
begin
  P:=TProbe.Create;
  C:=TDataTestCanvas.Create;
  Context:=TGuiContext.Create;
  G:=TGuiDataGrid.Create;
  Small:=TGuiDataGrid.Create;
  V:=TGuiListView.Create;
  try
    Context.Resize(800, 600);
    Context.Root.Add(V);
    V.Bounds:=GuiRect(16, 20, 286, 200);
    G.Arrange(GuiRect(15, 20, 420, 230));
    for I:=0 to 99 do G.AddColumn('Field' + IntToStr(I), 100);
    G.SetVirtualRows(1000000, P.Fetch, P.Store);
    L:=G.ColumnLayout;
    L.FrozenColumns:=1;
    L.FrozenRows:=1;
    A:=G.CellRect(0, 0);
    G.SelectCell(999999, 99);
    Check((P.FReads = 0) AND (L.ScrollX > 9000) AND (G.ScrollY > 27000000), 'Jump to bottom right without fetching data');
    G.Paint(C);
    WriteLn('Visible cell reads = ', P.FReads);
    Check(P.FFirstCol AND P.FLastCol AND P.FFirstRow AND P.FLastRow AND
      (P.FReads <= 40) AND (C.ClipDepth = 0), 'Million by 100 paint includes frozen areas and skips offscreen cells');
    B:=G.CellRect(0, 0);
    Check((A.Left = B.Left) AND (A.Top = B.Top), 'Frozen corner stays fixed');
    A:=G.CellRect(999999, 99);
    Check((G.CellRect(-1, 99).Left = A.Left) AND (A.Left > 300), 'Header and body share the last column');
    Check(G.BeginEdit AND (G.Editor.Text = '999999 / 99'), 'Virtual editor opens on the correct record');
    L.ScrollX:=L.ScrollX - 10;
    Check(G.Editing AND (Abs(G.Editor.Bounds.Left + G.AbsoluteBounds.Left - G.CellRect(999999, 99).Left) < 0.1),
      'Grid editor follows a partially visible cell');
    G.CancelEdit;
    Send(G, gekMouseDown, B.Left + 32, B.Top + 7);
    Send(G, gekMouseUp, B.Left + 32, B.Top + 7);
    Check((G.SelectedRow = 0) AND (G.SelectedColumn = 0), 'Frozen hit test ignores scroll offsets');
    G.OnQuery:=P.Query;
    P.FReads:=0;
    G.SortByColumns([GuiSortKey(1), GuiSortKey(2, gsdDescending)]);
    G.Filter:='voice';
    Check((P.FQueries = 3) AND (P.FFilter = 'voice') AND (P.FKeys = 2) AND (G.VisibleCount = 1000000) AND
      (P.FReads = 0), 'Provider receives filter and ordered sort keys without a local scan');
    L.ScrollX:=0;
    A:=G.CellRect(-1, 1);
    B:=G.CellRect(-1, 2);
    Send(G, gekMouseDown, A.Left + 10, A.Top + 8);
    Send(G, gekMouseMove, B.Left + 10, B.Top + 8);
    Send(G, gekMouseUp, B.Left + 10, B.Top + 8);
    Check((L.Position[1] = 2) AND (P.FQueries = 3), 'Dragging a header moves it without sorting');
    A:=G.CellRect(-1, 2);
    Send(G, gekMouseDown, A.Left + A.Width, A.Top + 8);
    Send(G, gekMouseMove, A.Left + A.Width + 15, A.Top + 8);
    Send(G, gekMouseUp, A.Left + A.Width + 15, A.Top + 8);
    Check((L.Width[2] = 115) AND (G.Columns[2].Width = 115), 'Resize updates reordered source column');
    L.Visible[1]:=False;
    Check(G.CellRect(0, 1).Width = 0, 'Hidden columns leave no cell');
    L.ID[2]:='gain';
    Saved:=L.Save;
    V.AddColumn('Field1', 60);
    V.AddColumn('Field0', 60);
    V.AddColumn('gain', 60);
    V.AddColumn('New', 100);
    Context.UpdateLayout;
    L:=V.ColumnLayout;
    L.Restore(Saved);
    Check((L.Position[1] = 0) AND (L.Position[2] = 1) AND (L.Position[3] = 3) AND
      (L.Width[2] = 115) AND NOT L.Visible[0] AND (L.FrozenRows = 1), 'Layout restores by ID across reordered, removed and new columns');
    Before:=L.Save;
    Failed:=False;
    try
      L.Restore(Saved + 'gain' + #9 + '9000' + #9 + '1');
    except
      on E: EArgumentException do Failed:=True;
    end;
    Check(Failed AND (L.Save = Before), 'Malformed restore leaves the previous layout intact');
    L.Visible[0]:=True;
    for I:=0 to 39 do V.AddRow([IntToStr(I), 'ID' + IntToStr(I), 'A', 'clip']);
    V.Editable:=True;
    V.OnValidateCell:=P.Store;
    Check(V.BeginEdit(39, 3) AND V.Editor.Focused AND (V.ScrollY > 0) AND (L.ScrollX > 0), 'List editor reveals and focuses a scrolled cell');
    Editor:=V.Editor;
    V.Editor.Text:='';
    Check(NOT V.CommitEdit AND V.Editing AND (V.CellText[39, 3] = 'clip'), 'Validation veto preserves draft');
    V.Editor.Text:='take';
    Check(V.CommitEdit AND V.Focused AND (V.CellText[39, 3] = 'take'), 'Commit restores list focus');
    Check(V.BeginEdit(0, 1) AND (Editor = V.Editor), 'List reuses one child editor');
    V.Editor.Text:='discard';
    Send(V.Editor, gekKeyDown, 0, 0, [], 27);
    Check(NOT V.Editing AND (V.CellText[0, 1] = 'ID0'), 'Escape discards the draft');
    V.BeginEdit(39, 3);
    V.ScrollY:=0;
    Check(NOT V.Editing, 'Scrolling out of view closes the editor');
    V.Paint(C);
    Check(C.ClipDepth = 0, 'List clips stay balanced');
    V.ColumnSortKind[0]:=gcskNumber;
    V.SortByColumns([GuiSortKey(2), GuiSortKey(0, gsdDescending)]);
    Check((V.CellText[0, 0] = '39') AND (Length(V.SortKeys) = 2), 'List uses a secondary numeric sort');
    Small.Arrange(GuiRect(0, 0, 380, 240));
    Small.AddColumn('Category', 120);
    Small.AddColumn('Score', 120, ggdInteger);
    Small.AddRow(['B', '9']);
    Small.AddRow(['A', '2']);
    Small.AddRow(['A', '12']);
    Small.AddRow(['A', '12']);
    Small.SortByColumns([GuiSortKey(0), GuiSortKey(1, gsdDescending)]);
    Check((Small.SourceRow(0) = 2) AND (Small.SourceRow(1) = 3) AND (Small.SourceRow(2) = 1), 'Stable typed multi-sort retains ties');
    Small.Cells[1, 1]:='18';
    Check(Small.SourceRow(0) = 1, 'Edit refreshes secondary order');
    B:=Small.CellRect(-1, 1);
    Send(Small, gekMouseDown, B.Left + 8, 10, [gemShift]);
    Send(Small, gekMouseUp, B.Left + 8, 10, [gemShift]);
    Check((Small.SourceRow(0) = 2) AND (Small.SourceRow(2) = 1) AND (Length(Small.SortKeys) = 2),
      'Shift-click reverses a secondary sort key');
  finally
    Small.Free;
    G.Free;
    Context.Free;
    C.Free;
    P.Free;
  end;
end;

begin
  Run;
end.
