program DataGridTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Controls;

procedure Check(AValue: Boolean; const AMessage: String);
begin
  if NOT AValue then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Send(AContext: TGuiContext; AKind: TGuiEventKind; const APoint: TGuiPoint; AKey: Integer = 0;
  AButton: TGuiMouseButton = gmbLeft; AClicks: Integer = 1);
var E: TGuiEvent;
begin
  E:=Default(TGuiEvent);
  E.Kind:=AKind;
  E.Position:=APoint;
  E.KeyCode:=AKey;
  E.Delta:=GuiPoint(0, AKey);
  E.Button:=AButton;
  E.Clicks:=AClicks;
  AContext.ProcessEvent(E);
end;

type
  TSource = class
  private
    FReads, FRow: Integer;
    FValue: String;
    function Fetch(Sender: TGuiControl; ARow, AColumn: Integer): String;
    function Store(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean;
  end;

function TSource.Fetch(Sender: TGuiControl; ARow, AColumn: Integer): String;
begin
  Inc(FReads);
  if AColumn = 0 then Result:='Source ' + IntToStr(ARow)
  else if (ARow = FRow) AND (FValue <> '') then Result:=FValue
  else Result:=IntToStr(1000000 - ARow);
end;

function TSource.Store(Sender: TGuiControl; ARow, AColumn: Integer; const AValue: String): Boolean;
begin
  Result:=(AColumn = 1) AND (AValue <> '42');
  if NOT Result then Exit;
  FRow:=ARow;
  FValue:=AValue;
end;

procedure Run;
var C: TGuiContext;
    G: TGuiDataGrid;
    S: TSource;
    P: TGuiPoint;
    R: TGuiRect;
begin
  C:=TGuiContext.Create;
  S:=TSource.Create;
  try
    C.Resize(800, 500);
    G:=TGuiDataGrid.Create;
    C.Root.Add(G);
    G.AddColumn('Name', 160, ggdText, True);
    G.AddColumn('Count', 100, ggdInteger);
    G.AddColumn('Gain', 100, ggdFloat);
    G.AddColumn('Live', 90, ggdBoolean);
    G.AddRow(['Voice', '10', '1.50', 'true']);
    G.AddRow(['Music', '2', '-3.5', 'false']);
    G.AddRow(['Music 2', '2', '12', '1']);
    C.UpdateLayout;
    R:=G.CellRect(-1, 3);
    P:=GuiPoint(R.Left, 16);
    Send(C, gekMouseDown, P);
    P.X:=P.X + 32;
    Send(C, gekMouseMove, P);
    Send(C, gekMouseUp, P);
    Check((Abs(G.CellRect(-1, 3).Left - P.X) < 0.1) AND (G.SortColumn = -1), 'Last divider follows pointer without sorting');
    G.SelectCell(0, 0);
    Check(NOT G.BeginEdit, 'Read-only column');
    P:=GuiPoint(210, 14);
    Send(C, gekMouseDown, P);
    Send(C, gekMouseUp, P);
    Check((G.SourceRow(0) = 1) AND (G.SourceRow(1) = 2) AND (G.SelectedRow = 2), 'Stable numeric sort retains selection');
    G.Filter:='MUSIC';
    Check((G.VisibleCount = 2) AND (G.SelectedRow = -1), 'Case insensitive filtering');
    R:=G.CellRect(0, 1);
    P:=GuiPoint(R.Left + 18, R.Top + 12);
    Send(C, gekMouseDown, P, 0, gmbLeft, 2);
    Send(C, gekMouseUp, P);
    Check(G.Editing AND G.Editor.Focused, 'Double click opens focused cell editor');
    G.Editor.Text:='invalid';
    Send(C, gekKeyDown, P, 13);
    Check(G.Editing AND (G.Cells[1, 1] = '2'), 'Invalid integer keeps editor open');
    G.Editor.Text:='17';
    Send(C, gekKeyDown, P, 13);
    Check(NOT G.Editing AND (G.Cells[1, 1] = '17') AND (G.SelectedRow = 1), 'Commit to source and re-sort');
    G.SelectCell(0, 3);
    Send(C, gekKeyDown, P, 32);
    Check(G.Cells[2, 3] = 'False', 'Space toggles boolean');
    G.Filter:='';
    G.SortByColumn(2, gsdDescending);
    Check((G.SourceRow(0) = 2) AND NOT G.TrySetCell(2, 2, 'NaN'), 'Numeric float sort and finite values');
    G.SortByColumn(-1);
    G.SetVirtualRows(1000000, S.Fetch, S.Store);
    G.SelectCell(999999, 1);
    Check((S.FReads = 0) AND (G.ScrollY > 27000000), 'Jump to final virtual row without reading earlier rows');
    Check(G.BeginEdit AND (G.Editor.Text = '1'), 'Read only target virtual cell');
    G.Editor.Text:='42';
    Check(NOT G.CommitEdit AND G.Editing, 'Provider veto');
    G.Editor.Text:='55';
    Check(G.CommitEdit AND (S.FRow = 999999) AND (G.Cells[999999, 1] = '55'), 'Virtual writeback');
    G.SetVirtualRows(4, S.Fetch, S.Store);
    G.SortByColumn(1);
    G.Filter:='Source 3';
    Check((G.VisibleCount = 1) AND (G.SourceRow(0) = 3), 'Virtual sort and filter');
    G.SelectCell(0, 1);
    G.BeginEdit;
    G.Editor.Text:='17';
    Send(C, gekKeyDown, P, 27);
    Check((S.FRow = 999999) AND NOT G.Editing, 'Escape discards edit');
  finally
    C.Free;
    S.Free;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn('FAIL: ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
