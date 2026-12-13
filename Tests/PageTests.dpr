program PageTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  {$IFDEF FPC}cthreads,{$ENDIF}
  Classes, SysUtils, PasSDL3.GUI, DataTestCanvas;

type
  TProbe = class
    FRequests: array of IGuiPageRequest;
    procedure Fetch(const ARequest: IGuiPageRequest);
  end;

  TWorker = class(TThread)
  private
    FRequest: IGuiPageRequest;
    FCache: TGuiPageCache;
    FPublished, FDenied: Boolean;
  protected
    procedure Execute; override;
  end;

procedure TProbe.Fetch(const ARequest: IGuiPageRequest);
begin
  SetLength(FRequests, Length(FRequests) + 1);
  FRequests[High(FRequests)]:=ARequest;
end;

procedure TWorker.Execute;
begin
  try
    FCache.ApplyPending;
  except
    on E: EInvalidOpException do FDenied:=True;
  end;
  FPublished:=FRequest.Complete(['r2', 'r2b', 'r3', 'r3b']);
end;

procedure Check(AOk: Boolean; const AMessage: String);
begin
  if NOT AOk then raise Exception.Create(AMessage);
  WriteLn('PASS: ', AMessage);
end;

procedure Run;
var
  G: TGuiDataGrid;
  P: TProbe;
  Worker: TWorker;
  C: TDataTestCanvas;
  Old, Pending: IGuiPageRequest;
  S: String;
begin
  P:=TProbe.Create;
  C:=TDataTestCanvas.Create;
  G:=TGuiDataGrid.Create;
  try
    G.Arrange(GuiRect(0, 0, 250, 140));
    G.AddColumn('A', 100);
    G.AddColumn('B', 100);
    G.AddColumn('C', 100);
    G.SetPagedRows(5, P.Fetch, 2, 2, 6);
    Check((G.Cells[0, 0] = 'Loading...') AND (G.Cells[1, 1] = 'Loading...') AND
      (Length(P.FRequests) = 1), 'A page of adjacent reads queues one request');
    Check((G.Cells[3, 0] = 'Loading...') AND (Length(P.FRequests) = 2), 'Second page requested independently');
    Old:=P.FRequests[0];
    Worker:=TWorker.Create(True);
    try
      Worker.FCache:=G.Pages;
      Worker.FRequest:=P.FRequests[1];
      Worker.Start;
      Worker.WaitFor;
      Check(Worker.FDenied AND Worker.FPublished, 'Worker can publish data and cannot apply it to the UI');
    finally
      Worker.Free;
    end;
    Check((G.Cells[3, 1] = 'Loading...') AND (G.Pages.ApplyPending = 1) AND
      (G.Cells[3, 1] = 'r3b') AND (G.Cells[0, 0] = 'Loading...'), 'Out-of-order completion publishes only on UI drain');
    Check(NOT P.FRequests[1].Fail('late'), 'Duplicate completion ignored');
    Check(NOT Old.Complete(['bad shape']) AND Old.Fail('offline'), 'Malformed pages rejected and failures accepted');
    Check((G.Pages.ApplyPending = 1) AND (G.Cells[0, 0] = 'Error: offline'), 'Error state survives until retry');
    G.Pages.RetryErrors;
    Check((G.Cells[1, 0] = 'Loading...') AND (Length(P.FRequests) = 3) AND
      (G.Cells[3, 1] = 'r3b'), 'Retry only reloads failed pages');
    Old:=P.FRequests[2];
    G.Filter:='camera';
    Check(Old.Cancelled AND NOT Old.Complete(['late', 'late', 'late', 'late']), 'New filter rejects an obsolete response');
    G.SortByColumn(1, gsdDescending);
    Check((G.Pages.Read(4, 2, S) = gpsLoading) AND (Length(P.FRequests) = 4), 'Query change remains lazy');
    Old:=P.FRequests[3];
    Check((Old.Filter = 'camera') AND (Length(Old.SortKeys) = 1) AND (Old.FirstRow = 4) AND
      (Old.RowCount = 1) AND (Old.FirstColumn = 2) AND (Old.ColumnCount = 1), 'Page contains query snapshot and clipped tail dimensions');
    Check(Old.Complete(['last']), 'Last page completed');
    G.ScrollY:=G.MaxScrollY;
    G.Paint(C);
    Check((G.Cells[4, 2] = 'last') AND (G.Pages.PageCount <= 6), 'Paint drains responses for the last visible page');
    G.SetPagedRows(10, P.Fetch, 1, 1, 1);
    S:=G.Cells[0, 0];
    Old:=P.FRequests[High(P.FRequests)];
    S:=G.Cells[9, 2];
    Pending:=P.FRequests[High(P.FRequests)];
    Check(Old.Cancelled AND NOT Pending.Cancelled, 'Eviction cancels pending requests');
    FreeAndNil(G);
    Check(Pending.Cancelled AND NOT Pending.Complete(['stale']), 'A detached request can safely outlive its grid');
  finally
    G.Free;
    C.Free;
    P.Free;
  end;
end;

begin
  Run;
end.
