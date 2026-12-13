program FileBrowserTests;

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
  TProbe = class
    FPath: String;
    procedure Open(Sender: TGuiControl);
  end;

procedure TProbe.Open(Sender: TGuiControl);
begin
  FPath:=TGuiFileBrowser(Sender).SelectedPath;
end;

procedure Run;
var C: TGuiContext;
    Browser: TGuiFileBrowser;
    Probe: TProbe;
    Dir, Sub, First, Second: String;
    ID: TGUID;
    F: TextFile;
    N: Integer;
    R: TGuiRect;
    P: TGuiPoint;
begin
  CreateGUID(ID);
  Dir:=IncludeTrailingPathDelimiter(GetCurrentDir) + GUIDToString(ID);
  Sub:=Dir + PathDelim + 'Clips';
  First:=Dir + PathDelim + 'a.txt';
  Second:=Dir + PathDelim + 'b.dat';
  Check(CreateDir(Dir), 'Create temporary directory');
  C:=TGuiContext.Create;
  Probe:=TProbe.Create;
  try
    Check(CreateDir(Sub), 'Create subfolder');
    AssignFile(F, First);
    Rewrite(F);
    WriteLn(F, 'Test');
    CloseFile(F);
    AssignFile(F, Second);
    Rewrite(F);
    CloseFile(F);
    C.Resize(960, 600);
    Browser:=TGuiFileBrowser.Create;
    Browser.OnOpen:=Probe.Open;
    C.Root.Add(Browser);
    Browser.Directory:=Dir;
    C.UpdateLayout;
    Check((Browser.Count = 3) AND Browser.Entries[0].IsDirectory AND (Browser.Entries[1].Name = 'a.txt') AND
      (Browser.Entries[1].Size >= 4) AND (Browser.Entries[1].Kind = 'TXT'), 'Folders first and file metadata');
    N:=Browser.Breadcrumb.Items.Count;
    Check((N > 1) AND (Browser.Tree.SelectedIndex = N - 1), 'Tree follows path');
    Browser.Details.SortByColumn(0, gsdDescending);
    Browser.Details.SelectCell(1, 0);
    Check(Browser.SelectedPath = Second, 'Sorted detail row maps to file');
    Browser.View:=gfvThumbnails;
    Check((Browser.Thumbnails.SelectedIndex = 2) AND (Browser.SelectedPath = Second), 'Details to thumbnails keeps selection');
    Browser.Thumbnails.SelectedIndex:=1;
    Browser.View:=gfvDetails;
    Check((Browser.SelectedPath = First) AND (Browser.Details.SelectedRow = 2), 'Thumbnails to sorted details keeps selection');
    C.UpdateLayout;
    R:=Browser.Details.CellRect(2, 0);
    P:=GuiPoint(R.Left + 12, R.Top + 8);
    Send(C, gekMouseDown, P, 0, gmbLeft, 2);
    Send(C, gekMouseUp, P);
    Check((Probe.FPath = First) AND FileExists(First), 'Double-click reports a file to the host');
    Check(NOT Browser.OpenDirectory(First) AND (Browser.LastError <> '') AND (Browser.SelectedPath = First),
      'Failed navigation leaves prior directory and selection intact');
    Browser.Tree.SelectedIndex:=N;
    Check((Browser.Directory = Sub) AND (Browser.Count = 0) AND (Browser.SelectedIndex = -1), 'Tree opens empty directory');
    Browser.Breadcrumb.Navigate(N - 1);
    Check((Browser.Directory = Dir) AND (Browser.Count = 3), 'Breadcrumb returns to parent');
    Browser.View:=gfvThumbnails;
    Browser.Thumbnails.SelectedIndex:=0;
    C.SetFocus(Browser.Thumbnails);
    Send(C, gekKeyDown, P, 13);
    Check((Browser.Directory = Sub) AND Browser.GoUp AND (Browser.Directory = Dir), 'Tile keyboard activation and Up');
    DeleteFile(Second);
    Browser.Refresh;
    Check((Browser.Count = 2) AND (Browser.Thumbnails.Count = 2) AND (Browser.Details.RowCount = 2), 'Refresh updates both views');
    Browser.Arrange(GuiRect(0, 0, 400, 320));
    Check(NOT Browser.Tree.Visible AND (Browser.Thumbnails.Bounds.Left = 0), 'Narrow view keeps breadcrumb and hides tree');
  finally
    C.Free;
    Probe.Free;
    DeleteFile(First);
    DeleteFile(Second);
    RemoveDir(Sub);
    RemoveDir(Dir);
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
