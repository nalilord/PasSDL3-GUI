unit PasSDL3.GUI.Controls.Files;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Controls.Buttons, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Controls.Thumbnails, PasSDL3.GUI.Controls.DataGrid, PasSDL3.GUI.Controls.Breadcrumb;

type
  TGuiFileView = (gfvDetails, gfvThumbnails);
  TGuiFileThumbnailEvent = function(Sender: TGuiControl; const AFileName: String): TGuiDrawable of object;
  TGuiFileEntry = record
  private
    FName, FKind, FModified: String;
    FSize: Int64;
    FDirectory: Boolean;
  public
    property Name: String read FName;
    property Kind: String read FKind;
    property Modified: String read FModified;
    property Size: Int64 read FSize;
    property IsDirectory: Boolean read FDirectory;
  end;

  TGuiFileBrowser = class(TGuiContainer)
  private type
    TEntries = array of TGuiFileEntry;
  private
    FEntries: TEntries;
    FPaths: TStringList;
    FDirectory, FError: String;
    FTree: TGuiTreeView;
    FDetails: TGuiDataGrid;
    FThumbnails: TGuiThumbnailList;
    FPath: TGuiBreadcrumb;
    FUp: TGuiButton;
    FSwitch: TGuiSegmentedButton;
    FStatus: TGuiLabel;
    FView: TGuiFileView;
    FSyncing: Boolean;
    FOnSelect, FOnOpen, FOnNavigate: TGuiNotifyEvent;
    FOnThumbnail: TGuiFileThumbnailEvent;
    function GetEntry(AIndex: Integer): TGuiFileEntry;
    function GetCount: Integer;
    function GetSelectedIndex: Integer;
    function GetSelectedPath: String;
    procedure SetDirectory(const AValue: String);
    procedure SetView(AValue: TGuiFileView);
    procedure SetThumbnail(AValue: TGuiFileThumbnailEvent);
    procedure Populate;
    procedure UpdateStatus;
    function ReadDetail(Sender: TGuiControl; ARow, AColumn: Integer): String;
    procedure SwitchView(Sender: TGuiControl);
    procedure Navigate(Sender: TGuiControl);
    procedure SelectEntry(Sender: TGuiControl);
    procedure Activate(Sender: TGuiControl);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Arrange(const ABounds: TGuiRect); override;
    function OpenDirectory(const APath: String): Boolean;
    function GoUp: Boolean;
    procedure Refresh;
    procedure ActivateSelection;
    property Directory: String read FDirectory write SetDirectory;
    property LastError: String read FError;
    property Count: Integer read GetCount;
    property Entries[AIndex: Integer]: TGuiFileEntry read GetEntry;
    property SelectedIndex: Integer read GetSelectedIndex;
    property SelectedPath: String read GetSelectedPath;
    property View: TGuiFileView read FView write SetView;
    property Tree: TGuiTreeView read FTree;
    property Details: TGuiDataGrid read FDetails;
    property Thumbnails: TGuiThumbnailList read FThumbnails;
    property Breadcrumb: TGuiBreadcrumb read FPath;
    property OnThumbnail: TGuiFileThumbnailEvent read FOnThumbnail write SetThumbnail;
    property OnSelect: TGuiNotifyEvent read FOnSelect write FOnSelect;
    property OnOpen: TGuiNotifyEvent read FOnOpen write FOnOpen;
    property OnNavigate: TGuiNotifyEvent read FOnNavigate write FOnNavigate;
  end;

implementation

uses SysUtils, Math, PasSDL3.GUI.Grapheme;

type
  TFileTiles = class(TGuiThumbnailList)
  private
    FRequested: array of Boolean;
  protected
    function TileCaption(ACanvas: TGuiCanvas; AIndex: Integer; AWidth: TGuiFloat): String; override;
    procedure PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer); override;
  public
    procedure ResetPreviews;
  end;

procedure TFileTiles.ResetPreviews;
var I: Integer;
begin
  FRequested:=nil;
  SetLength(FRequested, Count);
  for I:=0 to Count - 1 do Items[I].Image:=GuiEmptyDrawable;
end;

function TFileTiles.TileCaption(ACanvas: TGuiCanvas; AIndex: Integer; AWidth: TGuiFloat): String;
var Name, Suffix, Candidate: String;
    Offsets: TGuiTextOffsets;
    L, H, M: Integer;
begin
  Result:=inherited TileCaption(ACanvas, AIndex, AWidth);
  if ACanvas.MeasureText(Result).Width <= AWidth then Exit;
  Name:=Result;
  Suffix:=ExtractFileExt(Name);
  if (Length(Suffix) > 10) OR (Suffix = Name) OR TGuiFileBrowser(Parent).Entries[AIndex].IsDirectory then Suffix:='';
  SetLength(Name, Length(Name) - Length(Suffix));
  Suffix:='...' + Suffix;
  if ACanvas.MeasureText(Suffix).Width > AWidth then Suffix:='...';
  Result:=Suffix;
  Offsets:=GuiGraphemeBoundaries(Name);
  L:=1;
  H:=High(Offsets);
  while L <= H do
  begin
    M:=L + (H - L) DIV 2;
    Candidate:=Copy(Name, 1, Offsets[M]) + Suffix;
    if ACanvas.MeasureText(Candidate).Width <= AWidth then
    begin
      Result:=Candidate;
      L:=M + 1;
    end
    else H:=M - 1;
  end;
end;

procedure TFileTiles.PaintTile(ACanvas: TGuiCanvas; const ARect: TGuiRect; AIndex: Integer);
var Browser: TGuiFileBrowser;
    Entry: TGuiFileEntry;
    R: TGuiRect;
    X, Y: TGuiFloat;
    C: TGuiColor;
    Ext: String;
begin
  Browser:=TGuiFileBrowser(Parent);
  Entry:=Browser.Entries[AIndex];
  if NOT FRequested[AIndex] then
  begin
    FRequested[AIndex]:=True;
    if NOT Entry.IsDirectory AND Assigned(Browser.FOnThumbnail) then
      Items[AIndex].Image:=Browser.FOnThumbnail(Browser, IncludeTrailingPathDelimiter(Browser.Directory) + Entry.Name);
  end;
  inherited;
  if Items[AIndex].Image.Kind <> gdkNone then Exit;
  R:=GuiInflateRect(ARect, GuiBoxLTRB(3, 3, 3, FCaptionHeight + 1));
  ACanvas.PushClipRect(R);
  try
    ACanvas.FillRect(R, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.045));
    X:=Round(R.Left + R.Width / 2);
    Y:=Round(R.Top + R.Height / 2);
    if Entry.IsDirectory then
    begin
      C:=GuiColor(209, 157, 71);
      ACanvas.FillRoundedRect(GuiRect(X - 21, Y - 16, 19, 10), 3, C);
      ACanvas.FillRoundedRect(GuiRect(X - 21, Y - 12, 42, 28), 3, C);
      ACanvas.FillRoundedRect(GuiRect(X - 21, Y - 8, 42, 24), 3, GuiColor(241, 193, 103));
    end
    else
    begin
      C:=GuiMixColor(Style.TextColor, Style.BackgroundColor, 0.45);
      ACanvas.DrawRoundedBorder(GuiRect(X - 14, Y - 18, 28, 36), 3, 1, C);
      Ext:=Copy(UpperCase(Entry.Kind), 1, 5);
      ACanvas.FillRoundedRect(GuiRect(X - 23, Y - 7, 46, 18), 3, GuiMixColor(Style.BackgroundColor, GuiColor(101, 156, 226), 0.5));
      DrawControlText(ACanvas, Ext, GuiRect(X - 22, Y - 7, 44, 18), Style.TextColor, ghtaCenter);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

function ParentDirectory(const APath: String): String;
begin
  Result:=ExpandFileName(IncludeTrailingPathDelimiter(APath) + '..');
  if (Length(Result) > 1) AND (Length(Result) > Length(ExtractFileDrive(Result)) + 1) then Result:=ExcludeTrailingPathDelimiter(Result);
end;

function ReadEntries(const ADirectory: String; out AEntries: TGuiFileBrowser.TEntries): Boolean;
var Rec: TSearchRec;
    I, N, Code: Integer;
    Entry: TGuiFileEntry;
    Order: TStringList;
    Buffer: TGuiFileBrowser.TEntries;
    Key: String;
begin
  Result:=False;
  if NOT DirectoryExists(ADirectory) then Exit;
  Order:=TStringList.Create;
  try
    Order.CaseSensitive:=False;
    Buffer:=nil;
    N:=0;
    Code:=FindFirst(IncludeTrailingPathDelimiter(ADirectory) + '*', faAnyFile, Rec);
    try
      if Code <> 0 then
      begin
        {$IFDEF MSWINDOWS}
        if (Code <> 2) AND (Code <> 18) then Exit;
        {$ELSE}
        if Code <> -1 then Exit;
        {$ENDIF}
      end;
      while Code = 0 do
      begin
        if (Rec.Name <> '.') AND (Rec.Name <> '..') then
        begin
          Entry.FName:=Rec.Name;
          Entry.FDirectory:=(Rec.Attr AND faDirectory) <> 0;
          Entry.FSize:=Rec.Size;
          if Entry.IsDirectory then
          begin
            Key:='0';
            Entry.FKind:='Folder';
            Entry.FSize:=0;
          end
          else
          begin
            Key:='1';
            Entry.FKind:=UpperCase(Copy(ExtractFileExt(Rec.Name), 2, MaxInt));
            if Entry.FKind = '' then Entry.FKind:='File';
          end;
          {$IFDEF FPC}
          Entry.FModified:=FormatDateTime('yyyy-mm-dd hh:nn', FileDateToDateTime(Rec.Time));
          {$ELSE}
          Entry.FModified:=FormatDateTime('yyyy-mm-dd hh:nn', Rec.TimeStamp);
          {$ENDIF}
          if Length(Buffer) <= N then SetLength(Buffer, Max(32, N * 2));
          Buffer[N]:=Entry;
          Order.AddObject(Key + Rec.Name, TObject(NativeInt(N)));
          Inc(N);
        end;
        Code:=FindNext(Rec);
      end;
    finally
      FindClose(Rec);
    end;
    Order.Sort;
    SetLength(AEntries, N);
    for I:=0 to N - 1 do AEntries[I]:=Buffer[NativeInt(Order.Objects[I])];
    Result:=True;
  finally
    Order.Free;
  end;
end;

constructor TGuiFileBrowser.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 800, 440);
  ClipChildren:=True;
  FPaths:=TStringList.Create;
  FUp:=TGuiButton.Create;
  FUp.Caption:='Up';
  FUp.Enabled:=False;
  FUp.OnClick:=Navigate;
  Add(FUp);
  FPath:=TGuiBreadcrumb.Create;
  FPath.OnNavigate:=Navigate;
  Add(FPath);
  FSwitch:=TGuiSegmentedButton.Create;
  FSwitch.AddItem('Details');
  FSwitch.AddItem('Tiles');
  FSwitch.SelectedIndex:=0;
  FSwitch.OnChange:=SwitchView;
  Add(FSwitch);
  FTree:=TGuiTreeView.Create;
  FTree.OnSelect:=Navigate;
  Add(FTree);
  FDetails:=TGuiDataGrid.Create;
  FDetails.AddColumn('Name', 214);
  FDetails.AddColumn('Kind', 94);
  FDetails.AddColumn('Bytes', 110, ggdInteger);
  FDetails.AddColumn('Modified', 156);
  FDetails.ReadOnly:=True;
  FDetails.OnSelect:=SelectEntry;
  FDetails.OnActivate:=Activate;
  Add(FDetails);
  FThumbnails:=TFileTiles.Create;
  FThumbnails.OnSelect:=SelectEntry;
  FThumbnails.OnActivate:=Activate;
  FThumbnails.Visible:=False;
  Add(FThumbnails);
  FStatus:=TGuiLabel.Create;
  FStatus.StyleClass:='Muted';
  FStatus.Caption:='Choose a directory';
  Add(FStatus);
end;

destructor TGuiFileBrowser.Destroy;
begin
  FPaths.Free;
  inherited;
end;

procedure TGuiFileBrowser.Arrange(const ABounds: TGuiRect);
var I: Integer;
    TreeWidth, W, H, Bar: TGuiFloat;
begin
  W:=ABounds.Width;
  H:=ABounds.Height;
  for I:=0 to ChildCount - 1 do Children[I].FontName:=FontName;
  Bar:=Min(162, W * 0.4);
  FUp.Bounds:=GuiRect(0, 0, 44, 32);
  FPath.Bounds:=GuiRect(50, 0, Max(0, W - 56 - Bar), 32);
  FSwitch.Bounds:=GuiRect(W - Bar, 0, Bar, 32);
  FTree.Visible:=W >= 520;
  TreeWidth:=0;
  if FTree.Visible then TreeWidth:=Min(232, W * 0.25);
  FTree.Bounds:=GuiRect(0, 42, Max(0, TreeWidth - 8), Max(0, H - 72));
  FDetails.Bounds:=GuiRect(TreeWidth, 42, Max(0, W - TreeWidth), Max(0, H - 72));
  FThumbnails.Bounds:=FDetails.Bounds;
  FStatus.Bounds:=GuiRect(4, H - 26, Max(0, W - 8), 24);
  inherited;
end;

function TGuiFileBrowser.GetEntry(AIndex: Integer): TGuiFileEntry;
begin
  if (AIndex < 0) OR (AIndex >= Count) then raise ERangeError.Create('Invalid file index');
  Result:=FEntries[AIndex];
end;

function TGuiFileBrowser.GetCount: Integer;
begin
  Result:=Length(FEntries);
end;

function TGuiFileBrowser.GetSelectedIndex: Integer;
begin
  if FView = gfvDetails then Result:=FDetails.SourceRow(FDetails.SelectedRow)
  else Result:=FThumbnails.SelectedIndex;
end;

function TGuiFileBrowser.GetSelectedPath: String;
var I: Integer;
begin
  I:=SelectedIndex;
  if (I < 0) OR (I >= Count) then Exit('');
  Result:=IncludeTrailingPathDelimiter(FDirectory) + FEntries[I].Name;
end;

procedure TGuiFileBrowser.SetThumbnail(AValue: TGuiFileThumbnailEvent);
begin
  FOnThumbnail:=AValue;
  TFileTiles(FThumbnails).ResetPreviews;
end;

function TGuiFileBrowser.ReadDetail(Sender: TGuiControl; ARow, AColumn: Integer): String;
begin
  case AColumn of
    0: Result:=FEntries[ARow].Name;
    1: Result:=FEntries[ARow].Kind;
    2: if FEntries[ARow].IsDirectory then Result:='' else Result:=IntToStr(FEntries[ARow].Size);
  else
    Result:=FEntries[ARow].Modified;
  end;
end;

procedure TGuiFileBrowser.Populate;
var Path, Next, Part: String;
    I, Level: Integer;
begin
  FSyncing:=True;
  try
    FPaths.Clear;
    Path:=FDirectory;
    repeat
      FPaths.Insert(0, Path);
      Next:=ParentDirectory(Path);
      if (Next = Path) OR (Length(Next) >= Length(Path)) then Break;
      Path:=Next;
    until False;
    FPath.Items.BeginUpdate;
    try
      FTree.ClearNodes;
      FPath.Items.Clear;
      for I:=0 to FPaths.Count - 1 do
      begin
        Part:=ExtractFileName(FPaths[I]);
        if (I = 0) OR (Part = '') then Part:=FPaths[I];
        FPath.Items.Add(Part);
        FTree.AddNode(Part, I);
      end;
    finally
      FPath.Items.EndUpdate;
    end;
    Level:=FPaths.Count;
    FUp.Enabled:=Level > 1;
    FTree.SelectedIndex:=Level - 1;
    FTree.ScrollY:=Max(0, (Level + 1) * FTree.ItemHeight - FTree.Bounds.Height);
    FDetails.Filter:='';
    FDetails.SetVirtualRows(Count, ReadDetail);
    FThumbnails.ClearItems;
    for I:=0 to Count - 1 do
    begin
      if FEntries[I].IsDirectory then
      begin
        FTree.AddNode(FEntries[I].Name, Level);
        FPaths.Add(IncludeTrailingPathDelimiter(FDirectory) + FEntries[I].Name);
      end;
      FThumbnails.AddItem(FEntries[I].Name, GuiEmptyDrawable);
    end;
    TFileTiles(FThumbnails).ResetPreviews;
    UpdateStatus;
  finally
    FSyncing:=False;
  end;
end;

procedure TGuiFileBrowser.SetDirectory(const AValue: String);
begin
  if NOT OpenDirectory(AValue) then raise EInOutError.Create(FError);
end;

function TGuiFileBrowser.OpenDirectory(const APath: String): Boolean;
var NewEntries: TEntries;
    NewPath: String;
begin
  Result:=False;
  NewPath:=ExpandFileName(APath);
  if (Length(NewPath) > 1) AND (Length(NewPath) > Length(ExtractFileDrive(NewPath)) + 1) then NewPath:=ExcludeTrailingPathDelimiter(NewPath);
  if (APath = '') OR NOT ReadEntries(NewPath, NewEntries) then
  begin
    FError:='Cannot open directory ' + APath;
    FStatus.Caption:=FError;
    Exit;
  end;
  FDirectory:=NewPath;
  FError:='';
  FEntries:=NewEntries;
  Populate;
  Result:=True;
  if Assigned(FOnNavigate) then FOnNavigate(Self);
end;

function TGuiFileBrowser.GoUp: Boolean;
begin
  Result:=(FPath.Items.Count > 1) AND OpenDirectory(FPaths[FPath.Items.Count - 2]);
end;

procedure TGuiFileBrowser.Refresh;
begin
  if FDirectory <> '' then OpenDirectory(FDirectory);
end;

procedure TGuiFileBrowser.Navigate(Sender: TGuiControl);
var I: Integer;
    Path: String;
begin
  if FSyncing then Exit;
  if Sender = FUp then
  begin
    GoUp;
    Exit;
  end;
  if Sender = FTree then I:=FTree.SelectedIndex else I:=FPath.SelectedIndex;
  if (I < 0) OR (I >= FPaths.Count) then Exit;
  Path:=FPaths[I];
  if NOT OpenDirectory(Path) then
  begin
    FSyncing:=True;
    try
      FTree.SelectedIndex:=FPath.Items.Count - 1;
    finally
      FSyncing:=False;
    end;
  end;
end;

procedure TGuiFileBrowser.SwitchView(Sender: TGuiControl);
begin
  if NOT FSyncing then SetView(TGuiFileView(FSwitch.SelectedIndex));
end;

procedure TGuiFileBrowser.SetView(AValue: TGuiFileView);
var I, Source: Integer;
begin
  if FView = AValue then Exit;
  Source:=SelectedIndex;
  FView:=AValue;
  FSyncing:=True;
  try
    FSwitch.SelectedIndex:=Ord(AValue);
    FDetails.Visible:=FView = gfvDetails;
    FThumbnails.Visible:=NOT FDetails.Visible;
    if FThumbnails.Visible then FThumbnails.SelectedIndex:=Source
    else
    begin
      FDetails.SelectCell(-1, 0);
      if Source >= 0 then
        for I:=0 to FDetails.VisibleCount - 1 do
          if FDetails.SourceRow(I) = Source then
          begin
            FDetails.SelectCell(I, 0);
            Break;
          end;
    end;
    UpdateStatus;
  finally
    FSyncing:=False;
  end;
end;

procedure TGuiFileBrowser.UpdateStatus;
begin
  FStatus.Caption:=IntToStr(Count) + ' items     /     ' + SelectedPath;
  if SelectedIndex < 0 then FStatus.Caption:=IntToStr(Count) + ' items     /     ' + FDirectory;
end;

procedure TGuiFileBrowser.SelectEntry(Sender: TGuiControl);
begin
  if FSyncing then Exit;
  UpdateStatus;
  if Assigned(FOnSelect) then FOnSelect(Self);
end;

procedure TGuiFileBrowser.Activate(Sender: TGuiControl);
begin
  ActivateSelection;
end;

procedure TGuiFileBrowser.ActivateSelection;
var I: Integer;
    Path: String;
begin
  I:=SelectedIndex;
  if (I < 0) OR (I >= Count) then Exit;
  Path:=SelectedPath;
  if FEntries[I].IsDirectory then OpenDirectory(Path)
  else if Assigned(FOnOpen) then FOnOpen(Self);
end;

end.
