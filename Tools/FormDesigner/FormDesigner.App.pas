unit FormDesigner.App;

interface

uses
  Classes, SysUtils, StrUtils, Math, Generics.Collections, SDL3, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Window, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF, PasSDL3.GUI.Clipboard, PasSDL3.GUI.Clipboard.SDL3,
  FormDesigner.Document, FormDesigner.Catalog, FormDesigner.Surface, FormDesigner.Inspector,
  FormDesigner.Icons, FormDesigner.Images, FormDesigner.Guides, FormDesigner.Docking, FormDesigner.Tray, FormDesigner.Code, FormDesigner.Preview;

type
  TAfterDiscard = (adNone, adNew, adOpen, adClose, adOpenDropped, adSample, adOverwrite);

  TFileUse = (fuOpen, fuSave, fuImage);

  TFormView = (fvForm, fvCode, fvXml);

  { A tree with the icon of an element kind before each caption. }
  TKindTree = class(TGuiTreeView)
  private
    FKinds: TArray<String>;
  protected
    function CaptionIndent(AIndex: Integer): TGuiFloat; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    property Kinds: TArray<String> read FKinds write FKinds;
    function IndexAt(const P: TGuiPoint): Integer;
  end;

  { Fills itself right before it opens. }
  TDesignerMenu = class(TGuiPopupMenu)
  private
    FOnFill: TNotifyEvent;
    FPoint: TGuiPoint;
  public
    procedure PopupAt(const APoint: TGuiPoint); override;
    property Point: TGuiPoint read FPoint;
    property OnFill: TNotifyEvent read FOnFill write FOnFill;
  end;

  { Buttons for what the selected element can take, two in a row. }
  TQuickPanel = class(TGuiPanel)
  public
    procedure Arrange(const ABounds: TGuiRect); override;
  end;

  TFormDesigner = class
  private
    FApp: TGuiAppWindow;
    FHost: TGuiSDL3Host;
    FRenderer: PSDL_Renderer;
    FFonts: TGuiSDLTTFFontCollection;
    FTheme: TGuiTheme;
    FActions, FCommands: TObjectDictionary<String, TGuiAction>;
    FDocument: TFormDocument;
    FSurface: TFormSurface;
    FScroll: TGuiScrollBox;
    FInspector: TFormInspector;
    FPalette, FTree: TKindTree;
    FSearch: TGuiEdit;
    FXml: TGuiMemo;
    FUnit: TFormUnit;
    FCode: TGuiCodeEditor;
    FCodePanel, FCodeBar: TGuiPanel;
    FCodeInfo: TGuiLabel;
    FCodeCreate: TGuiButton;
    FCodeSource: TGuiSegmentedButton;
    FViews, FInspectorTabs: TGuiTabControl;
    FMethodMenu: TDesignerMenu;
    FMethodEvent: TFormProp;
    FSyncedXml, FShownCode, FSaveName: String;
    FLoadingCode, FCodeStar: Boolean;
    FDiskTime: UInt64;
    FMenu: TGuiMenuBar;
    FTools: TGuiIconToolBar;
    FLeft, FRight, FCenter: TGuiPanel;
    FLeftWidth, FRightWidth, FPaletteHeight: Single;
    FTitle: TGuiLabel;
    FStatus: TGuiStatusBar;
    FPaletteKinds: TArray<String>;
    FTreeNodes: TFormNodes;
    FTreeIDs: TArray<Integer>;
    { The kind of item below a heading of the structure, or nothing for an element. }
    FTreeGroups: TArray<String>;
    FTreeGroup: String;
    FTreeOwner: Integer;
    FTray: TFormTray;
    FScopeBar: TGuiPanel;
    FScopeText: TGuiLabel;
    FTrayMenu: TDesignerMenu;
    FGridDialog: TGridDialog;
    FFileName, FDropped, FMessage, FTestFolder: String;
    FSample: Boolean;
    FRefresh, FUpdating, FFailed: Boolean;
    FPrompt: TGuiMessageDialog;
    FOverlay: TGuiModalOverlay;
    FAfter: TAfterDiscard;
    FRun: TGuiPanel;
    FRunLoader: TFormLoader;
    FRunEnds: Boolean;
    FImages: TFormImages;
    FQuick: TQuickPanel;
    FQuickIDs: TArray<String>;
    FQuickSignature: String;
    FPropFilter: TGuiEdit;
    FAddMenu, FContextMenu, FTreeMenu: TDesignerMenu;
    FPreview: TFormPreview;
    FFrame: TGuiFrameStyle;
    FSearchBar, FPreviewWanted, FAddWanted, FEditWanted: Boolean;
    FEditProp: TFormProp;
    FEditor: TGuiDialog;
    FEditorText: TGuiMemo;
    FEditorHint: TGuiLabel;
    FEditorOverlay: TGuiModalOverlay;
    FEditorIDs: TArray<Integer>;
    procedure FillAddMenu(Sender: TObject);
    procedure FillContextMenu(Sender: TObject);
    procedure FillTreeMenu(Sender: TObject);
    procedure FillTrayMenu(Sender: TObject);
    procedure TrayPicked(ANode: TFormNode; AToggle: Boolean);
    procedure TrayOpened(Sender: TGuiControl);
    procedure ScopeClosed(Sender: TGuiControl);
    procedure RefreshScope;
    { The heading selected in the structure, such as Columns. }
    function SelectedGroup: String;
    function OptionsFile: String;
    procedure GridChanged(Sender: TObject);
    procedure ShowGridDialog;
    procedure AddCommand(AMenu: TGuiMenuItem; const AID: String);
    procedure MenuCommand(Sender: TObject);
    procedure QuickClicked(Sender: TGuiControl);
    function QuickCommands: TArray<String>;
    function CommandTitle(const AID: String): String;
    procedure ChooseImage;
    procedure RunCommand(const AID: String);
    procedure RefreshQuick;
    procedure SurfaceAdd(Sender: TObject);
    procedure SurfaceOpen(Sender: TObject);
    procedure EditProperty(const AProp: TFormProp);
    procedure InspectorChanged(Sender: TObject);
    procedure PropFilterChanged(Sender: TGuiControl);
    function ControlNames: TArray<String>;
    procedure OpenEditor;
    procedure EditorClosed(Sender: TGuiControl);
    procedure OpenPreview;
    procedure ShowAdd;
    procedure BuildWindow;
    procedure BuildMenu;
    function Action(const AID, ACaption: String; AKey: Integer = 0; AModifiers: TGuiEventModifiers = [];
      AScoped: Boolean = False): TGuiAction;
    procedure FillPalette;
    procedure RefreshTree;
    procedure RefreshAll;
    procedure Say(const AText: String; AFailed: Boolean = False);
    procedure Execute(Sender: TObject);
    procedure SetPreviewTheme(AIndex: Integer);
    procedure Applied;
    procedure SurfaceSelected(Sender: TObject);
    procedure SurfacePlaced(Sender: TObject);
    procedure PaletteChosen(Sender: TGuiControl);
    procedure PalettePressed(Sender: TGuiControl; const Event: TGuiEvent);
    function PaletteDrag(Sender: TGuiControl; const APress: TGuiEvent; var AData: TGuiDragData): Boolean;
    procedure PaletteDragEnd(Sender: TGuiControl; const AData: TGuiDragData; ADropped: Boolean);
    function SurfaceDragOver(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint): Boolean;
    procedure SurfaceDrop(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint);
    procedure FilesDropped(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
    procedure TreeChosen(Sender: TGuiControl);
    procedure SearchChanged(Sender: TGuiControl);
    procedure PaneMoved(Sender: TGuiControl);
    procedure FitPanes;
    function CommitProperty(const AProp: TFormProp; const AValue: String; AReset: Boolean): Boolean;
    function Fallback(ANode: TFormNode; const AName: String): String;
    procedure InsertKind(const AKind: String);
    procedure AddItem(const AKind: String = ''; ABeside: Boolean = False);
    procedure MoveSelection(AStep: Integer);
    procedure DockSelected(const AEdge: String);
    procedure HideSelected(const AEdge: String);
    procedure DeleteSelection;
    procedure CopySelection;
    procedure InsertNodes(ASource: TObjectList<TFormNode>; ABeside: Boolean);
    procedure Paste;
    procedure Duplicate;
    procedure AlignSelection(const AID: String);
    procedure Order(const AID: String);
    procedure Finish(const ACaption: String);
    procedure Discard(AAfter: TAfterDiscard);
    procedure Discarded(Sender: TGuiControl);
    procedure Proceed;
    procedure ChooseFile(AUse: TFileUse);
    procedure UseImage(const AFileName: String);
    procedure CreateHandler(const AEvent: String);
    procedure ShowMethod(const AName: String);
    procedure OpenEvent(const AProp: TFormProp);
    procedure FillMethodMenu(Sender: TObject);
    procedure MethodChosen(Sender: TObject);
    procedure SetEvent(const AEvent, AMethod: String);
    function SignatureOf(const AEvent: String): String;
    function DefaultEvent: String;
    procedure SurfaceDouble(Sender: TObject);
    procedure SetView(AView: TFormView);
    function View: TFormView;
    procedure ViewChosen(Sender: TGuiControl);
    procedure InspectorTabChosen(Sender: TGuiControl);
    procedure CodeChanged(Sender: TGuiControl);
    procedure CodeCreateClicked(Sender: TGuiControl);
    procedure CodeSourceChanged(Sender: TGuiControl);
    procedure RefreshCode;
    { The unit of the form. }
    function HasUnit: Boolean;
    function Modified: Boolean;
    procedure SetUnit(const AMode: String);
    procedure OpenUnit;
    procedure SyncUnit(const AFormFile: String);
    procedure WriteForm(const AName: String);
    procedure UpdateEditActions;
    function TextCommand(const AID: String): Boolean;
    procedure CheckDisk;
    procedure Ask(const ATitle, AText, AButton: String);
    procedure PollFile;
    procedure OpenFile(const AFileName: String; ASample: Boolean = False);
    procedure SaveFile(const AFileName: String; AOverwrite: Boolean = False);
    procedure QueryClose(var ACanClose: Boolean);
    procedure StartRun;
    procedure StopRun(Sender: TGuiControl);
    procedure UpdateScale;
    procedure Tick;
    procedure Pump;
    procedure Render;
    procedure Capture(const AName: String);
    procedure SelfTest;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run;
  end;

procedure DesignerLog(const AText: String);

implementation

uses
  SyncObjs, IOUtils, Winapi.Windows, FormDesigner.Files, PasSDL3.GUI.Loader.Properties, PasSDL3.GUI.Controls.TitleBar;

const
  APP_TITLE = 'PasSDL3 Form Designer';
  { Stands for all elements of the tray in the structure. }
  TRAY_GROUP = '#tray';
  THEMES: array[0..7] of String = ('Studio', 'Dark', 'Reactor', 'Windows 11 light', 'Windows 11 dark', 'Windows 95', 'Wallboard', 'Pixel');

var
  { SDL may answer a file dialog from another thread, even after the window is gone. }
  FileLock: TCriticalSection;
  FileAnswer: String;
  FileReady: Boolean;
  FileUse: TFileUse;

procedure DesignerLog(const AText: String);
var
  Handle: THandle;
  Line: UTF8String;
  Written: DWORD;
begin
  Handle:=GetStdHandle(STD_OUTPUT_HANDLE);
  if (Handle = 0) OR (Handle = INVALID_HANDLE_VALUE) then
    Exit;
  Line:=UTF8String(AText + sLineBreak);
  WriteFile(Handle, Line[1], Length(Line), Written, nil);
end;

procedure FileChosen(userdata: Pointer; filelist: PPAnsiChar; filter: cint); cdecl;
begin
  if NOT Assigned(filelist) OR NOT Assigned(filelist^) then
    Exit;
  FileLock.Enter;
  try
    FileAnswer:=UTF8ToString(filelist^);
    FileUse:=TFileUse(NativeInt(userdata));
    FileReady:=True;
  finally
    FileLock.Leave;
  end;
end;

{ TKindTree }

function TKindTree.IndexAt(const P: TGuiPoint): Integer;
var
  R: TGuiRect;
begin
  for Result:=0 to NodeCount - 1 do
  begin
    R:=CaptionBounds(Result);
    if (R.Height > 0) AND (P.Y >= R.Top) AND (P.Y < R.Top + R.Height) then
      Exit;
  end;
  Result:=-1;
end;

function TKindTree.CaptionIndent(AIndex: Integer): TGuiFloat;
begin
  Result:=0;
  if (AIndex < Length(FKinds)) AND (FKinds[AIndex] <> '') then
    Result:=22;
end;

procedure TKindTree.PaintSelf(ACanvas: TGuiCanvas);
var
  I: Integer;
  R: TGuiRect;
  Ink, Accent: TGuiColor;
begin
  inherited;
  ACanvas.PushClipRect(GuiInflateRect(AbsoluteBounds, GuiBox(2)));
  try
    for I:=0 to Min(NodeCount, Length(FKinds)) - 1 do
    begin
      R:=CaptionBounds(I);
      if (R.Height <= 0) OR (FKinds[I] = '') OR (R.Top > AbsoluteBounds.Top + Bounds.Height) OR (R.Top + R.Height < AbsoluteBounds.Top) then
        Continue;
      Ink:=Style.TextColor;
      Accent:=GuiColor(64, 156, 255);
      if Style.ClassicEdges AND (I = SelectedIndex) then
      begin
        Ink:=GuiColor(255, 255, 255);
        Accent:=Ink;
      end;
      DrawKindIcon(ACanvas, GuiRect(Round(R.Left - 16), Round(R.Top + (R.Height - 16) / 2), 16, 16), FKinds[I], Ink, Accent);
    end;
  finally
    ACanvas.PopClipRect;
  end;
end;

{ TDesignerMenu }

procedure TDesignerMenu.PopupAt(const APoint: TGuiPoint);
begin
  FPoint:=APoint;
  ClearItems;
  if Assigned(FOnFill) then
    FOnFill(Self);
  inherited;
end;

{ TQuickPanel }

procedure TQuickPanel.Arrange(const ABounds: TGuiRect);
var
  I: Integer;
  Width: Single;
begin
  inherited;
  Width:=(ABounds.Width - 6) / 2;
  for I:=0 to ChildCount - 1 do
  begin
    Children[I].Padding:=GuiBox(2);
    Children[I].Bounds:=GuiRect((I MOD 2) * (Width + 6), (I DIV 2) * 32, Width, 28);
  end;
end;

{ TFormDesigner }

function ParentKind(ANode: TFormNode): String;
begin
  Result:='';
  if Assigned(ANode.Parent) then
    Result:=ANode.Parent.Kind;
end;

function HasTitleBar(AForm: TFormNode): Boolean;
var
  I: Integer;
begin
  Result:=False;
  for I:=0 to AForm.Count - 1 do
    Result:=Result OR SameText(AForm.Children[I].Kind, 'titlebar');
end;

{ Pages, columns, nodes and the like, which only exist inside their owner. }
function IsItem(ANode: TFormNode): Boolean;
begin
  Result:=Assigned(ANode.Parent) AND ((KindOf(ANode.Kind).Role = fkrPart) OR
    MatchStr(LowerCase(ANode.Kind), ['page', 'document', 'group', 'expander'])) AND
    MatchStr(LowerCase(ANode.Kind), KindItems(ANode.Parent.Kind, ParentKind(ANode.Parent)));
end;

constructor TFormDesigner.Create;
var
  Area: TSDL_Rect;
  Scale: Single;
  Width, Height: Integer;
  Display: TSDL_DisplayID;
begin
  inherited;
  FActions:=TObjectDictionary<String, TGuiAction>.Create([doOwnsValues]);
  FCommands:=TObjectDictionary<String, TGuiAction>.Create([doOwnsValues]);
  Width:=1320;
  Height:=820;
  if NOT FindCmdLineSwitch('self-test') then
  begin
    Display:=SDL_GetPrimaryDisplay;
    Scale:=Max(1, SDL_GetDisplayContentScale(Display));
    Width:=Round(Width * Scale);
    Height:=Round(Height * Scale);
    if SDL_GetDisplayUsableBounds(Display, @Area) then
    begin
      Width:=Min(Width, Area.w - 40);
      Height:=Min(Height, Area.h - 60);
    end;
  end;
  FApp:=TGuiAppWindow.Create(APP_TITLE, Width, Height, gfsNative,
    SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY OR SDL_WINDOW_HIDDEN);
  FApp.OnCloseQuery:=QueryClose;
  FApp.SetMinimumSize(760, 480);
  FHost:=FApp.Host;
  FRenderer:=FApp.Renderer;
  FFonts:=TGuiSDLTTFFontCollection.Create;
  AddFormFonts(FFonts);
  FHost.Canvas.Fonts:=FFonts;
  if NOT FindCmdLineSwitch('self-test') then
    UpdateScale;

  FDocument:=TFormDocument.Create;
  FUnit:=TFormUnit.Create;
  FImages:=TFormImages.Create(FRenderer);
  FRunLoader:=TFormLoader.Create;
  FRunLoader.Images:=FImages;
  FFrame:=gfsCustom;
  BuildWindow;
  BuildMenu;
  if NOT FindCmdLineSwitch('self-test') then
    try
      FSurface.Options.Load(OptionsFile);
    except
      on E: Exception do Say('Cannot read grid settings: ' + E.Message, True);
    end;
  FTheme:=GuiStudioTheme;
  FHost.ApplyTheme(FTheme);
  FDocument.OnApply:=Applied;
  SetPreviewTheme(0);
  if (ParamCount > 0) AND NOT FindCmdLineSwitch('self-test') then
    OpenFile(ParamStr(1));
  Tick;
end;

destructor TFormDesigner.Destroy;
begin
  { Nobody should watch the parts go away. }
  if Assigned(FApp) then
    SDL_HideWindow(FApp.Window);
  FPreview.Free;
  if Assigned(FHost) then
    FHost.Canvas.Fonts:=nil;
  FFonts.Free;
  if Assigned(FHost) then
    FHost.Context.Shortcuts.Clear;
  { Textures go before their renderer. The window frees every control, including the surface. }
  FImages.Free;
  FApp.Free;
  FRunLoader.Free;
  FCommands.Free;
  FActions.Free;
  FDocument.Free;
  FUnit.Free;
  inherited;
end;

procedure TFormDesigner.BuildWindow;
var
  Root: TGuiControl;
  Splitter: TGuiSplitter;
  Back: TGuiButton;

  function Panel(AAlign: TGuiAlign; AWidth: Single): TGuiPanel;
  begin
    Result:=TGuiPanel.Create;
    Root.Add(Result);
    Result.Align:=AAlign;
    Result.Bounds:=GuiRect(0, 0, AWidth, 0);
    Result.Padding:=GuiBox(6);
  end;

  function Heading(AParent: TGuiControl; const ACaption: String): TGuiLabel;
  begin
    Result:=TGuiLabel.Create;
    AParent.Add(Result);
    Result.Caption:=ACaption;
    Result.FontName:='strong';
    Result.Align:=gaTop;
    Result.Bounds:=GuiRect(0, 0, 0, 26);
    Result.Margin:=GuiBoxLTRB(4, 0, 4, 0);
  end;

  function Split(AParent: TGuiControl; AAlign: TGuiAlign; AOrientation: TGuiOrientation): TGuiSplitter;
  begin
    Result:=TGuiSplitter.Create;
    AParent.Add(Result);
    Result.Align:=AAlign;
    Result.Orientation:=AOrientation;
    Result.MinTargetSize:=140;
    Result.Bounds:=GuiRect(0, 0, 6, 6);
  end;

begin
  Root:=FHost.Context.Root;
  Root.StyleClass:='Window';
  Root.FontName:='body';
  FMenu:=TGuiMenuBar.Create;
  Root.Add(FMenu);
  FMenu.Align:=gaTop;
  FMenu.Bounds:=GuiRect(0, 0, 0, 30);
  FMenu.ItemWidth:=76;
  FTools:=TGuiIconToolBar.Create;
  Root.Add(FTools);
  FTools.Align:=gaTop;
  FTools.Bounds:=GuiRect(0, 0, 0, 40);
  FStatus:=TGuiStatusBar.Create;
  Root.Add(FStatus);
  FStatus.Align:=gaBottom;
  FStatus.FontName:='small';
  FStatus.Bounds:=GuiRect(0, 0, 0, 26);

  FLeftWidth:=236;
  FRightWidth:=316;
  FPaletteHeight:=370;
  FLeft:=Panel(gaLeft, FLeftWidth);
  Splitter:=Split(Root, gaLeft, goVertical);
  Splitter.OnMoved:=PaneMoved;
  FRight:=Panel(gaRight, FRightWidth);
  Splitter:=Split(Root, gaRight, goVertical);
  Splitter.OnMoved:=PaneMoved;
  FCenter:=Panel(gaClient, 0);
  FCenter.Padding:=GuiBox(0);

  Heading(FLeft, 'Components');
  FSearch:=TGuiEdit.Create;
  FLeft.Add(FSearch);
  FSearch.Align:=gaTop;
  FSearch.Bounds:=GuiRect(0, 0, 0, 30);
  FSearch.Margin:=GuiBoxLTRB(0, 0, 0, 6);
  FSearch.Placeholder:='Find a component';
  FSearch.OnChange:=SearchChanged;
  FPalette:=TKindTree.Create;
  FLeft.Add(FPalette);
  FPalette.Align:=gaTop;
  FPalette.Bounds:=GuiRect(0, 0, 0, FPaletteHeight);
  FPalette.Hint:='Click a component, then click or draw on the form. Double-click to insert it.';
  FPalette.OnSelect:=PaletteChosen;
  FPalette.OnMouseDown:=PalettePressed;
  FPalette.OnPrepareDrag:=PaletteDrag;
  FPalette.OnDragEnd:=PaletteDragEnd;
  Splitter:=Split(FLeft, gaTop, goHorizontal);
  Splitter.OnMoved:=PaneMoved;
  Heading(FLeft, 'Structure');
  FTree:=TKindTree.Create;
  FLeft.Add(FTree);
  FTree.Align:=gaClient;
  FTree.OnSelect:=TreeChosen;

  FTitle:=Heading(FRight, 'Properties');
  FQuick:=TQuickPanel.Create;
  FRight.Add(FQuick);
  FQuick.Align:=gaTop;
  FInspectorTabs:=TGuiTabControl.Create;
  FRight.Add(FInspectorTabs);
  FInspectorTabs.Align:=gaTop;
  FInspectorTabs.Bounds:=GuiRect(0, 0, 0, 32);
  FInspectorTabs.Margin:=GuiBoxLTRB(0, 0, 0, 6);
  FInspectorTabs.AddTab('Properties');
  FInspectorTabs.AddTab('Events');
  FInspectorTabs.OnSelect:=InspectorTabChosen;
  FPropFilter:=TGuiEdit.Create;
  FRight.Add(FPropFilter);
  FPropFilter.Align:=gaTop;
  FPropFilter.Bounds:=GuiRect(0, 0, 0, 30);
  FPropFilter.Margin:=GuiBoxLTRB(0, 0, 0, 6);
  FPropFilter.Placeholder:='Find a property';
  FPropFilter.OnChange:=PropFilterChanged;
  FInspector:=TFormInspector.Create;
  FRight.Add(FInspector);
  FInspector.Align:=gaClient;
  FInspector.OnCommit:=CommitProperty;
  FInspector.OnFallback:=Fallback;
  FInspector.OnNames:=ControlNames;
  FInspector.OnEdit:=EditProperty;
  FInspector.OnChanged:=InspectorChanged;
  FInspector.OnOpen:=OpenEvent;

  FViews:=TGuiTabControl.Create;
  FCenter.Add(FViews);
  FViews.Align:=gaTop;
  FViews.Bounds:=GuiRect(0, 0, 0, 32);
  FViews.TabWidth:=90;
  FViews.AddTab('Form');
  FViews.AddTab('Code');
  FViews.AddTab('XML');
  FViews.OnSelect:=ViewChosen;
  FScopeBar:=TGuiPanel.Create;
  FCenter.Add(FScopeBar);
  FScopeBar.Align:=gaTop;
  FScopeBar.Bounds:=GuiRect(0, 0, 0, 40);
  FScopeBar.Padding:=GuiBox(5);
  FScopeBar.Visible:=False;
  Back:=TGuiButton.Create;
  FScopeBar.Add(Back);
  Back.Align:=gaLeft;
  Back.Bounds:=GuiRect(0, 0, 130, 30);
  Back.Caption:='Back to the form';
  Back.TabStop:=False;
  Back.OnClick:=ScopeClosed;
  FScopeText:=TGuiLabel.Create;
  FScopeBar.Add(FScopeText);
  FScopeText.Align:=gaClient;
  FScopeText.Margin:=GuiBoxLTRB(10, 0, 8, 0);
  FTray:=TFormTray.Create(FDocument);
  FCenter.Add(FTray);
  FTray.Align:=gaBottom;
  FTray.Visible:=False;
  FTray.OnPick:=TrayPicked;
  FTray.OnOpen:=TrayOpened;
  FScroll:=TGuiScrollBox.Create;
  FCenter.Add(FScroll);
  FScroll.Align:=gaClient;
  FScroll.OnFileDrop:=FilesDropped;
  FSurface:=TFormSurface.Create(FDocument);
  FScroll.Add(FSurface);
  FSurface.OnSelect:=SurfaceSelected;
  FSurface.OnPlaced:=SurfacePlaced;
  FSurface.OnAdd:=SurfaceAdd;
  FSurface.OnOpen:=SurfaceDouble;
  FSurface.Loader.Images:=FImages;
  FSurface.OnDragOver:=SurfaceDragOver;
  FSurface.OnDragDrop:=SurfaceDrop;
  FXml:=TGuiMemo.Create;
  FCenter.Add(FXml);
  FXml.Align:=gaClient;
  FXml.FontName:='code';
  FXml.ReadOnly:=True;
  FXml.Visible:=False;
  FCodePanel:=TGuiPanel.Create;
  FCenter.Add(FCodePanel);
  FCodePanel.Align:=gaClient;
  FCodePanel.Padding:=GuiBox(0);
  FCodePanel.Visible:=False;
  FCodeBar:=TGuiPanel.Create;
  FCodePanel.Add(FCodeBar);
  FCodeBar.Align:=gaTop;
  FCodeBar.Bounds:=GuiRect(0, 0, 0, 40);
  FCodeBar.Padding:=GuiBox(6);
  FCodeSource:=TGuiSegmentedButton.Create;
  FCodeBar.Add(FCodeSource);
  FCodeSource.Align:=gaRight;
  FCodeSource.Bounds:=GuiRect(0, 0, 240, 0);
  FCodeSource.AddItem('Load from file');
  FCodeSource.AddItem('Embed');
  FCodeSource.Hint:='Whether the program reads the XML file when it runs, or carries the form inside';
  FCodeSource.OnChange:=CodeSourceChanged;
  FCodeCreate:=TGuiButton.Create;
  FCodeBar.Add(FCodeCreate);
  FCodeCreate.Align:=gaRight;
  FCodeCreate.Bounds:=GuiRect(0, 0, 150, 0);
  FCodeCreate.StyleClass:='Primary';
  FCodeCreate.Caption:='Create the unit';
  FCodeCreate.OnClick:=CodeCreateClicked;
  FCodeInfo:=TGuiLabel.Create;
  FCodeBar.Add(FCodeInfo);
  FCodeInfo.Align:=gaClient;
  FCodeInfo.FontName:='small';
  FCode:=TGuiCodeEditor.Create;
  FCodePanel.Add(FCode);
  FCode.Align:=gaClient;
  FCode.FontName:='code';
  FCode.KeepFoldsOnEdit:=True;
  FCode.OnChange:=CodeChanged;
  FMethodMenu:=TDesignerMenu.Create;
  Root.Add(FMethodMenu);
  FMethodMenu.OnFill:=FillMethodMenu;
  FAddMenu:=TDesignerMenu.Create;
  Root.Add(FAddMenu);
  FAddMenu.OnFill:=FillAddMenu;
  FContextMenu:=TDesignerMenu.Create;
  Root.Add(FContextMenu);
  FContextMenu.OnFill:=FillContextMenu;
  FSurface.PopupMenu:=FContextMenu;
  FTreeMenu:=TDesignerMenu.Create;
  Root.Add(FTreeMenu);
  FTreeMenu.OnFill:=FillTreeMenu;
  FTree.PopupMenu:=FTreeMenu;
  FTrayMenu:=TDesignerMenu.Create;
  Root.Add(FTrayMenu);
  FTrayMenu.OnFill:=FillTrayMenu;
  FTray.PopupMenu:=FTrayMenu;
  FillPalette;
end;

function TFormDesigner.Action(const AID, ACaption: String; AKey: Integer; AModifiers: TGuiEventModifiers;
  AScoped: Boolean): TGuiAction;
begin
  Result:=TGuiAction.Create(AID, ACaption, Execute);
  FActions.Add(AID, Result);
  if AKey = 0 then
    Exit;
  Result.SetShortcut(AKey, AModifiers);
  if NOT AScoped then
    FHost.Context.Shortcuts.RegisterAction(Result)
  else
  begin
    { Delete and the clipboard keys must not reach the form from an editor. }
    FHost.Context.Shortcuts.RegisterAction(Result, FSurface);
    FHost.Context.Shortcuts.RegisterAction(Result, FTree);
    FHost.Context.Shortcuts.RegisterAction(Result, FTray);
  end;
end;

function SampleFile(const AName: String): String;
var
  Folder: String;
  Depth: Integer;
begin
  Folder:=ExtractFilePath(ParamStr(0));
  Result:=Folder + 'Samples\' + AName + '.xml';
  if FileExists(Result) then
    Exit;
  for Depth:=0 to 4 do
  begin
    Result:=ExpandFileName(Folder + 'Tools\FormDesigner\' + AName + '.xml');
    if FileExists(Result) then
      Exit;
    Folder:=Folder + '..\';
  end;
  Result:='';
end;

procedure TFormDesigner.BuildMenu;
var
  Menu: TGuiMenuItem;
  I: Integer;

  procedure Item(AAction: TGuiAction);
  begin
    Menu.Add(AAction.Caption).Action:=AAction;
  end;

  procedure Tool(const AID: String; AGlyph: TGuiToolGlyph; AGroup: Integer);
  var
    Button: TGuiToolButton;
  begin
    Button:=FTools.AddTool(FActions[AID].Caption, AGlyph, AGroup);
    Button.Action:=FActions[AID];
    Button.Hint:=Trim(FActions[AID].Caption + '  ' + FActions[AID].ShortcutText);
  end;

begin
  Menu:=FMenu.AddMenu('File');
  Item(Action('new', 'New form', Ord('N'), [gemCtrl]));
  Item(Action('open', 'Open...', Ord('O'), [gemCtrl]));
  Item(Action('save', 'Save', Ord('S'), [gemCtrl]));
  Item(Action('saveas', 'Save as...', Ord('S'), [gemCtrl, gemShift]));
  Menu.AddSeparator;
  Item(Action('sample.Settings', 'Try Settings sample'));
  Item(Action('sample.Studio', 'Try Studio sample'));
  Menu.AddSeparator;
  Item(Action('exit', 'Exit'));

  Menu:=FMenu.AddMenu('Edit');
  Item(Action('undo', 'Undo', Ord('Z'), [gemCtrl]));
  Item(Action('redo', 'Redo', Ord('Y'), [gemCtrl]));
  Menu.AddSeparator;
  Item(Action('cut', 'Cut', Ord('X'), [gemCtrl], True));
  Item(Action('copy', 'Copy', Ord('C'), [gemCtrl], True));
  Item(Action('paste', 'Paste', Ord('V'), [gemCtrl], True));
  Item(Action('duplicate', 'Duplicate', Ord('D'), [gemCtrl], True));
  Item(Action('delete', 'Delete', 127, [], True));
  Item(Action('selectall', 'Select all', Ord('A'), [gemCtrl], True));
  Menu.AddSeparator;
  Item(Action('additem', 'Add page, column or item', Ord('I'), [gemCtrl]));
  Item(Action('edititems', 'Edit entries...', Ord('E'), [gemCtrl]));
  Item(Action('up', 'Move up', $40000052, [gemCtrl], True));
  Item(Action('down', 'Move down', $40000051, [gemCtrl], True));

  Menu:=FMenu.AddMenu('Arrange');
  Item(Action('align.left', 'Align left edges'));
  Item(Action('align.center', 'Align horizontal centers'));
  Item(Action('align.right', 'Align right edges'));
  Item(Action('align.top', 'Align top edges'));
  Item(Action('align.middle', 'Align vertical centers'));
  Item(Action('align.bottom', 'Align bottom edges'));
  Menu.AddSeparator;
  Item(Action('align.width', 'Same width'));
  Item(Action('align.height', 'Same height'));
  Item(Action('align.spreadx', 'Space evenly across'));
  Item(Action('align.spready', 'Space evenly down'));
  Menu.AddSeparator;
  Item(Action('order.front', 'Bring to front'));
  Item(Action('order.later', 'Move forward'));
  Item(Action('order.earlier', 'Move backward'));
  Item(Action('order.back', 'Send to back'));

  Menu:=FMenu.AddMenu('View');
  Item(Action('view.form', 'Form'));
  Item(Action('view.code', 'Code'));
  Item(Action('view.xml', 'XML', $40000045, [gemShift]));
  Item(Action('toggle', 'Switch between form and code', $40000045, []));
  Menu.AddSeparator;
  Item(Action('grid', 'Show the grid'));
  Item(Action('snap', 'Snap to the grid'));
  Item(Action('snapcontrols', 'Line up with other controls'));
  Item(Action('rulers', 'Show the rulers'));
  Item(Action('guides', 'Show guide lines'));
  Item(Action('lockguides', 'Lock guide lines'));
  Item(Action('clearguides', 'Remove all guide lines'));
  Item(Action('gridoptions', 'Grid and guides...', Ord('G'), [gemCtrl]));
  Menu.AddSeparator;
  Item(Action('fold', 'Fold all property groups'));
  Item(Action('unfold', 'Unfold all property groups'));
  Menu.AddSeparator;
  for I:=0 to High(THEMES) do
    Item(Action('theme.' + IntToStr(I), 'Theme: ' + THEMES[I]));

  Menu:=FMenu.AddMenu('Code');
  Item(Action('unit', 'Pascal unit', Ord('U'), [gemCtrl]));
  Item(Action('handler', 'Handle the main event'));
  Menu.AddSeparator;
  Item(Action('source.file', 'Load the form from its file'));
  Item(Action('source.embed', 'Embed the form in the program'));

  Menu:=FMenu.AddMenu('Preview');
  Item(Action('run', 'Show in its own window', $40000042, []));
  Item(Action('runhere', 'Show inside the designer', $40000042, [gemShift]));
  Menu.AddSeparator;
  Item(Action('frame.custom', 'Custom title bar'));
  Item(Action('frame.integrated', 'Integrated title bar'));
  Item(Action('frame.native', 'System title bar'));
  Menu.AddSeparator;
  Item(Action('frame.search', 'Search box in the title bar'));

  Tool('new', gtgNew, 0);
  Tool('save', gtgSave, 0);
  Tool('undo', gtgUndo, 1);
  Tool('redo', gtgRedo, 1);
  Tool('cut', gtgCut, 2);
  Tool('copy', gtgCopy, 2);
  Tool('paste', gtgPaste, 2);
  Tool('delete', gtgDelete, 2);
  Tool('order.later', gtgArrowUp, 3);
  Tool('order.earlier', gtgArrowDown, 3);
  Tool('grid', gtgGrid, 4);
  Tool('run', gtgSearch, 5);
end;

procedure TFormDesigner.FillPalette;
var
  I: Integer;
  Group, Filter: String;
  Info: TFormKind;
begin
  FUpdating:=True;
  try
    Filter:=LowerCase(Trim(FSearch.Text));
    FPalette.ClearNodes;
    FPaletteKinds:=nil;
    Group:='';
    for I:=0 to KindCount - 1 do
    begin
      Info:=KindAt(I);
      if (Info.Group = '') OR ((Filter <> '') AND NOT ContainsText(Info.Title + ' ' + Info.Kind, Filter)) then
        Continue;
      if Info.Group <> Group then
      begin
        Group:=Info.Group;
        FPalette.AddNode(Group);
        FPaletteKinds:=FPaletteKinds + [''];
      end;
      FPalette.AddNode(Info.Title, 1);
      FPaletteKinds:=FPaletteKinds + [Info.Kind];
    end;
    FPalette.Kinds:=FPaletteKinds;
    FPalette.SelectedIndex:=-1;
  finally
    FUpdating:=False;
  end;
end;

procedure TFormDesigner.Say(const AText: String; AFailed: Boolean);
begin
  FMessage:=AText;
  FFailed:=AFailed;
  FRefresh:=True;
end;

procedure TFormDesigner.Applied;
begin
  FSurface.Rebuild;
  FMessage:='';
  FRefresh:=True;
end;

procedure TFormDesigner.Finish(const ACaption: String);
begin
  if NOT FDocument.EndEdit(ACaption) AND (FDocument.Error <> '') then
    Say(FDocument.Error, True);
  FRefresh:=True;
end;

function TFormDesigner.SelectedGroup: String;
begin
  Result:='';
  if (FTreeGroup <> '') AND (Length(FDocument.Selected) = 1) AND (FDocument.Selected[0].ID = FTreeOwner) then
    Result:=FTreeGroup;
end;

procedure TFormDesigner.RefreshTree;
var
  Collapsed: TList<Integer>;
  I: Integer;
  Scroll: Single;
  Selected: TFormNodes;
  Kinds: TArray<String>;

  procedure AddRow(ANode: TFormNode; const ACaption, AKind, AGroup: String; AID, ALevel: Integer);
  begin
    FTree.AddNode(ACaption, ALevel).Expanded:=NOT Collapsed.Contains(AID);
    FTreeNodes:=FTreeNodes + [ANode];
    FTreeIDs:=FTreeIDs + [AID];
    FTreeGroups:=FTreeGroups + [AGroup];
    Kinds:=Kinds + [AKind];
  end;

  procedure Visit(ANode: TFormNode; ALevel: Integer); forward;

  { Columns, Rows and so on, each below a heading of its own. }
  procedure VisitGroup(AOwner: TFormNode; const AKind, ACaption: String; AIndex, ALevel: Integer);
  var
    J, Count: Integer;

    function Belongs(ANode: TFormNode): Boolean;
    begin
      if AKind = TRAY_GROUP then
        Result:=KindTray(ANode.Kind)
      else
        Result:=SameText(ANode.Kind, AKind);
    end;

  begin
    Count:=0;
    for J:=0 to AOwner.Count - 1 do
      if Belongs(AOwner.Children[J]) then
        Inc(Count);
    if (Count = 0) AND (AKind = TRAY_GROUP) then
      Exit;
    { Headings have negative numbers so that they fold apart from their owner. }
    AddRow(AOwner, Format('%s (%d)', [ACaption, Count]), '', AKind, -(AOwner.ID * 16 + AIndex), ALevel);
    for J:=0 to AOwner.Count - 1 do
      if Belongs(AOwner.Children[J]) then
        Visit(AOwner.Children[J], ALevel + 1);
  end;

  procedure Visit(ANode: TFormNode; ALevel: Integer);
  var
    J: Integer;
    Caption: String;
    Items: TArray<String>;
  begin
    if ANode.Kind = COMMENT_KIND then
      Exit;
    Caption:=ANode['name'];
    if Caption = '' then
      Caption:=ANode.ValueDef('caption', ANode.ValueDef('text', ''));
    if (Caption = '') AND SameText(ANode.Kind, 'row') then
      Caption:=ANode['c0'];
    if Caption = '' then
      Caption:=ANode.Kind
    else
      Caption:=Caption + '  ' + ANode.Kind;
    if KindKnown(ANode.Kind) AND (KindOf(ANode.Kind).Role <> fkrPart) AND NOT Assigned(FSurface.ControlOf(ANode)) then
      Caption:=Caption + ' (not shown)';
    AddRow(ANode, Caption, ANode.Kind, '', ANode.ID, ALevel);
    for J:=0 to ANode.Count - 1 do
      if NOT KindTray(ANode.Children[J].Kind) AND NOT KindGrouped(ANode.Kind, ParentKind(ANode), ANode.Children[J].Kind) then
        Visit(ANode.Children[J], ALevel + 1);
    Items:=KindItems(ANode.Kind, ParentKind(ANode));
    for J:=0 to High(Items) do
      if KindGrouped(ANode.Kind, ParentKind(ANode), Items[J]) then
        VisitGroup(ANode, Items[J], KindPlural(Items[J]), J, ALevel + 1);
    VisitGroup(ANode, TRAY_GROUP, 'Dialogs and menus', 15, ALevel + 1);
  end;

begin
  FUpdating:=True;
  Collapsed:=TList<Integer>.Create;
  try
    { FTreeNodes may point at a tree the last change replaced, so go by ID. }
    for I:=0 to FTree.NodeCount - 1 do
      if NOT FTree.Nodes[I].Expanded then
        Collapsed.Add(FTreeIDs[I]);
    Scroll:=FTree.ScrollY;
    FTree.ClearNodes;
    FTreeNodes:=nil;
    FTreeIDs:=nil;
    FTreeGroups:=nil;
    Kinds:=nil;
    Visit(FDocument.Root, 0);
    FTree.Kinds:=Kinds;
    FTree.SelectedIndex:=-1;
    Selected:=FDocument.Selected;
    for I:=0 to High(FTreeNodes) do
      if (Length(Selected) > 0) AND (FTreeNodes[I] = Selected[0]) AND (FTreeGroups[I] = SelectedGroup) then
        FTree.SelectedIndex:=I;
    FTree.ScrollY:=Scroll;
  finally
    Collapsed.Free;
    FUpdating:=False;
  end;
end;

procedure TFormDesigner.RefreshAll;
var
  Selected: TFormNodes;
  Caption, Name: String;
  R: TGuiRect;
  Several, Any: Boolean;
begin
  FRefresh:=False;
  FSurface.FollowSelection;
  RefreshTree;
  RefreshScope;
  Selected:=FDocument.Selected;
  if FInspector.ShowNodes(Selected) then
    GuiApplyTheme(FInspector, FTheme);
  RefreshQuick;
  if Length(Selected) = 1 then
    FTitle.Caption:=Trim(Selected[0]['name'] + '  ' + KindOf(Selected[0].Kind).Title)
  else
    FTitle.Caption:=IntToStr(Length(Selected)) + ' elements';

  { A heading such as Columns stands for its owner, which must not vanish by accident. }
  Any:=NOT FDocument.IsSelected(FDocument.Root) AND (SelectedGroup = '');
  Several:=Length(Selected) > 1;
  FActions['undo'].Enabled:=FDocument.History.CanUndo;
  FActions['redo'].Enabled:=FDocument.History.CanRedo;
  FActions['undo'].Caption:=Trim('Undo ' + LowerCase(FDocument.History.UndoCaption));
  FActions['redo'].Caption:=Trim('Redo ' + LowerCase(FDocument.History.RedoCaption));
  for Name IN FActions.Keys do
    if MatchStr(Name, ['cut', 'copy', 'duplicate', 'delete']) OR StartsStr('order.', Name) then
      FActions[Name].Enabled:=Any
    else
    if StartsStr('align.', Name) then
      FActions[Name].Enabled:=Several;
  FActions['paste'].Enabled:=True;
  FActions['additem'].Enabled:=MatchText('add', [Copy(String.Join(' ', QuickCommands), 1, 3)]);
  FActions['edititems'].Enabled:=MatchStr('entries', QuickCommands);
  FActions['up'].Enabled:=Any;
  FActions['down'].Enabled:=Any;
  FActions['frame.custom'].Checked:=FFrame = gfsCustom;
  FActions['frame.integrated'].Checked:=FFrame = gfsIntegrated;
  FActions['frame.native'].Checked:=FFrame = gfsNative;
  FActions['frame.search'].Checked:=FSearchBar;
  FActions['grid'].Checked:=FSurface.Options.Show;
  FActions['snap'].Checked:=FSurface.Options.Snap;
  FActions['snapcontrols'].Checked:=FSurface.Options.Align;
  FActions['rulers'].Checked:=FSurface.Options.Rulers;
  FActions['guides'].Checked:=FSurface.Options.Guides;
  FActions['lockguides'].Checked:=FSurface.Options.Lock;
  FActions['clearguides'].Enabled:=Length(FSurface.Guides) > 0;
  FActions['view.form'].Checked:=View = fvForm;
  FActions['view.code'].Checked:=View = fvCode;
  FActions['view.xml'].Checked:=View = fvXml;
  FActions['source.file'].Checked:=HasUnit AND NOT SameText(FDocument.Root['unit'], 'embed');
  FActions['source.embed'].Checked:=SameText(FDocument.Root['unit'], 'embed');
  FActions['handler'].Enabled:=DefaultEvent <> '';
  RefreshCode;
  if FXml.Visible then
  begin
    Caption:=FDocument.ToXml;
    if FXml.Text <> Caption then
      FXml.LoadText(Caption);
  end;
  Name:='Untitled';
  if FFileName <> '' then
    Name:=ExtractFileName(FFileName);
  FCodeStar:=Modified;
  if FSample then
    Name:=FDocument.Root['name'] + ' (sample)';
  if FCodeStar then
    Name:=Name + ' *';
  SDL_SetWindowTitle(FApp.Window, PAnsiChar(UTF8String(Name + ' - ' + APP_TITLE)));
  Caption:=FMessage;
  if Caption = '' then
  begin
    Caption:=Name;
    if Assigned(FSurface.ControlOf(Selected[0])) then
    begin
      R:=FSurface.ControlOf(Selected[0]).Bounds;
      Caption:=Caption + Format('    %s   %.0f, %.0f   %.0f x %.0f', [Selected[0]['name'], R.Left, R.Top, R.Width, R.Height]);
    end;
  end;
  FStatus.Caption:=Caption;
  FStatus.TextColor:=FTheme.Text;
  if FFailed then
    FStatus.TextColor:=GuiColor(255, 120, 110);
  FFailed:=False;
  FHost.Context.Root.InvalidateLayout;
end;

procedure TFormDesigner.RefreshScope;
var
  Node: TFormNode;
begin
  FTray.Refresh;
  FTray.Visible:=(View = fvForm) AND (FTray.Count > 0);
  if FTray.Bounds.Height <> FTray.WantedHeight then
    FTray.Bounds:=GuiRect(0, 0, FTray.Bounds.Width, FTray.WantedHeight);
  Node:=FSurface.Base;
  FScopeBar.Visible:=(View = fvForm) AND FSurface.Scoped;
  if SameText(Node.Kind, 'popupmenu') then
    FScopeText.Caption:=Node['name'] + ' opens on a right click of the controls that name it as their popup menu.'
  else
    FScopeText.Caption:='Show it from your code with F' + Node['name'] + '.ShowModal.';
end;

procedure TFormDesigner.TrayPicked(ANode: TFormNode; AToggle: Boolean);
begin
  FTreeGroup:='';
  FDocument.Select(ANode, AToggle);
  FMessage:='';
  FRefresh:=True;
end;

procedure TFormDesigner.TrayOpened(Sender: TGuiControl);
begin
  SurfaceDouble(Sender);
end;

procedure TFormDesigner.ScopeClosed(Sender: TGuiControl);
begin
  RunCommand('close');
end;

procedure TFormDesigner.FillTrayMenu(Sender: TObject);
var
  Node: TFormNode;
begin
  Node:=FTray.NodeAt(FTrayMenu.Point);
  if Assigned(Node) AND NOT FDocument.IsSelected(Node) then
    FDocument.Select(Node);
  FillContextMenu(Sender);
end;

function TFormDesigner.OptionsFile: String;
begin
  Result:=IncludeTrailingPathDelimiter(TPath.GetHomePath) + 'PasSDL3 Form Designer\settings.ini';
end;

procedure TFormDesigner.GridChanged(Sender: TObject);
begin
  if NOT FindCmdLineSwitch('self-test') then
    try
      FSurface.Options.Save(OptionsFile);
    except
      on E: Exception do Say('Cannot save the settings: ' + E.Message, True);
    end;
  FRefresh:=True;
end;

procedure TFormDesigner.ShowGridDialog;
begin
  if Assigned(FHost.Context.ModalControl) then
    Exit;
  if NOT Assigned(FGridDialog) then
  begin
    FGridDialog:=TGridDialog.Create(FSurface.Options);
    FGridDialog.Visible:=False;
    FGridDialog.OnChange:=GridChanged;
    FHost.Context.Root.Add(FGridDialog);
    GuiApplyTheme(FGridDialog, FTheme);
  end;
  FGridDialog.Refresh;
  FGridDialog.ShowModal;
end;

procedure TFormDesigner.SurfaceSelected(Sender: TObject);
begin
  FTreeGroup:='';
  FMessage:='';
  FRefresh:=True;
end;

procedure TFormDesigner.SurfacePlaced(Sender: TObject);
begin
  FSurface.Placing:='';
  FUpdating:=True;
  try
    FPalette.SelectedIndex:=-1;
  finally
    FUpdating:=False;
  end;
  if FDocument.Error <> '' then
    Say(FDocument.Error, True);
  FRefresh:=True;
end;

procedure TFormDesigner.PaletteChosen(Sender: TGuiControl);
var
  Kind: String;
begin
  if FUpdating then
    Exit;
  Kind:='';
  if InRange(FPalette.SelectedIndex, 0, High(FPaletteKinds)) then
    Kind:=FPaletteKinds[FPalette.SelectedIndex];
  FSurface.Placing:=Kind;
  if Kind <> '' then
    Say('Click or draw on the form to place: ' + KindOf(Kind).Title);
end;

procedure TFormDesigner.PalettePressed(Sender: TGuiControl; const Event: TGuiEvent);
var
  I: Integer;
begin
  I:=FPalette.IndexAt(Event.Position);
  if (Event.Button = gmbLeft) AND (Event.Clicks = 2) AND InRange(I, 0, High(FPaletteKinds)) AND (FPaletteKinds[I] <> '') then
    InsertKind(FPaletteKinds[I]);
end;

function TFormDesigner.PaletteDrag(Sender: TGuiControl; const APress: TGuiEvent; var AData: TGuiDragData): Boolean;
var
  I: Integer;
begin
  I:=FPalette.IndexAt(APress.Position);
  Result:=InRange(I, 0, High(FPaletteKinds)) AND (FPaletteKinds[I] <> '');
  if NOT Result then
    Exit;
  AData.Key:=FPaletteKinds[I];
  AData.Caption:=KindOf(FPaletteKinds[I]).Title;
end;

procedure TFormDesigner.PaletteDragEnd(Sender: TGuiControl; const AData: TGuiDragData; ADropped: Boolean);
begin
  SurfacePlaced(Sender);
end;

function TFormDesigner.SurfaceDragOver(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint): Boolean;
begin
  Result:=(ASource = FPalette) AND Assigned(FSurface.NodeAt(APosition));
end;

procedure TFormDesigner.SurfaceDrop(Sender, ASource: TGuiControl; const AData: TGuiDragData; const APosition: TGuiPoint);
begin
  FSurface.Place(AData.Key, GuiRect(APosition.X, APosition.Y, 0, 0), False);
  FHost.Context.SetFocus(FSurface);
end;

procedure TFormDesigner.FilesDropped(Sender: TGuiControl; const APaths: TGuiFilePaths; const APosition: TGuiPoint);
begin
  if Length(APaths) = 0 then
    Exit;
  FInspector.CommitPending(nil);
  FDropped:=APaths[0];
  Discard(adOpenDropped);
end;

procedure TFormDesigner.TreeChosen(Sender: TGuiControl);
begin
  if FUpdating OR NOT InRange(FTree.SelectedIndex, 0, High(FTreeNodes)) then
    Exit;
  FTreeGroup:=FTreeGroups[FTree.SelectedIndex];
  FTreeOwner:=FTreeNodes[FTree.SelectedIndex].ID;
  FDocument.Select(FTreeNodes[FTree.SelectedIndex]);
  FSurface.RevealSelection;
  FMessage:='';
  FRefresh:=True;
end;

procedure TFormDesigner.SearchChanged(Sender: TGuiControl);
begin
  FillPalette;
end;

{ Keep the structure and canvas reachable on laptops and at high display
  scales. Return to the preferred splitter positions when space allows. }
procedure TFormDesigner.FitPanes;
var
  Root, R: TGuiRect;
  Available: Single;
begin
  Root:=FHost.Context.Root.Bounds;
  if (Root.Width <= 0) OR (Root.Height <= 0) then
    Exit;
  Available:=Max(360, Root.Width - 312);
  R:=FRight.Bounds;
  R.Width:=Min(FRightWidth, Available - 140);
  if R.Width <> FRight.Bounds.Width then
    FRight.Bounds:=R;
  R:=FLeft.Bounds;
  R.Width:=Min(FLeftWidth, Available - FRight.Bounds.Width);
  if R.Width <> FLeft.Bounds.Width then
    FLeft.Bounds:=R;
  R:=FPalette.Bounds;
  R.Height:=Min(FPaletteHeight, Max(80, Root.Height - 306));
  if R.Height <> FPalette.Bounds.Height then
    FPalette.Bounds:=R;
end;

procedure TFormDesigner.PaneMoved(Sender: TGuiControl);
var
  Delta, Available: Single;
begin
  Delta:=TGuiSplitter(Sender).Delta;
  Available:=Max(360, FHost.Context.Root.Bounds.Width - 312);
  case Sender.Align of
    gaLeft: FLeftWidth:=EnsureRange(FLeft.Bounds.Width + Delta, 140, Max(140, Available - FRight.Bounds.Width));
    gaRight: FRightWidth:=EnsureRange(FRight.Bounds.Width - Delta, 220, Max(220, Min(560, Available - FLeft.Bounds.Width)));
    gaTop: FPaletteHeight:=EnsureRange(FPalette.Bounds.Height + Delta, 80, Max(80, FHost.Context.Root.Bounds.Height - 306));
  end;
  FitPanes;
end;

function TFormDesigner.CommitProperty(const AProp: TFormProp; const AValue: String; AReset: Boolean): Boolean;
var
  Node: TFormNode;
  Number: Double;
  Whole: Int64;
  Value, Method, Previous: String;
  Prop: TFormProp;

  function Refuse(const AText: String): Boolean;
  begin
    Say(AText, True);
    Result:=False;
  end;

begin
  Value:=AValue;
  if NOT AReset then
    case AProp.Kind of
      fpkName:
      begin
        if NOT IsValidIdent(Value) then
          Exit(Refuse('"' + Value + '" is not a valid name'));
        if NOT FDocument.NameAvailable(Value, FDocument.Selected[0]) then
          Exit(Refuse('Another element is already called ' + Value));
      end;
      fpkEvent:
        if (Value <> '') AND NOT PascalName(Value) then
          Exit(Refuse('"' + Value + '" is not a valid method name'));
      fpkInteger:
        if NOT TryStrToInt64(Trim(Value), Whole) then
          Exit(Refuse(AProp.Name + ' needs a whole number'));
      fpkFloat:
      begin
        { Files always use a decimal point. }
        Value:=StringReplace(Trim(Value), ',', '.', []);
        if NOT TryStrToFloat(Value, Number, TFormatSettings.Invariant) then
          Exit(Refuse(AProp.Name + ' needs a number'));
      end;
    end;
  FDocument.BeginEdit;
  { SaveButtonClick follows when SaveButton gets another name. }
  if (AProp.Kind = fpkName) AND NOT AReset AND (FDocument.Selected[0]['name'] <> '') then
    for Prop IN NodeProps(FDocument.Selected[0]) do
      if (Prop.Kind = fpkEvent) AND (FDocument.Selected[0][Prop.Name] <> '') then
      begin
        Method:=FDocument.Selected[0]['name'] + Copy(Prop.Name, 3, MaxInt);
        if SameText(FDocument.Selected[0][Prop.Name], Method) AND (EventNodes(FDocument.Root, Method) = 1) AND
          (EventNodes(FDocument.Root, Value + Copy(Prop.Name, 3, MaxInt)) = 0) then
          FDocument.Selected[0][Prop.Name]:=Value + Copy(Prop.Name, 3, MaxInt);
      end;
  for Node IN FDocument.Selected do
    if AReset then
      Node.Delete(AProp.Name)
    else
    begin
      Previous:=Node[AProp.Name];
      Node[AProp.Name]:=Value;
      { Whoever names this element follows. }
      if ((AProp.Kind = fpkName) OR (AProp.Name = 'id')) AND (Previous <> '') then
        FDocument.RenameReferences(FDocument.Root, Previous, Value);
      { An edge ends the shared side. }
      if (AProp.Name = 'align') AND Node.Has('splitHost') then
      begin
        Node.Delete('splitHost');
        Node.Delete('splitEdge');
      end;
    end;
  if AProp.Name = 'selected' then
    FSurface.ForgetTabs;
  Finish('Change ' + AProp.Name);
  Result:=FDocument.Error = '';
end;

{ What an absent attribute amounts to, taken from the live control. }
function TFormDesigner.Fallback(ANode: TFormNode; const AName: String): String;
var
  Control: TGuiControl;
begin
  Result:='';
  Control:=FSurface.ControlOf(ANode);
  if NOT Assigned(Control) then
    Exit;
  if AName = 'x' then
    Result:=FormFloat(Control.Bounds.Left)
  else
  if AName = 'y' then
    Result:=FormFloat(Control.Bounds.Top)
  else
  if AName = 'width' then
    Result:=FormFloat(Control.Bounds.Width)
  else
  if AName = 'height' then
    Result:=FormFloat(Control.Bounds.Height);
  if (ANode = FDocument.Root) AND ((AName = 'x') OR (AName = 'y')) then
    Result:='0';
  if (Result = '') AND NOT TGuiXmlProperties.Read(Control, AName, Result) then
    Result:='';
end;

procedure TFormDesigner.InsertKind(const AKind: String);
var
  Parent: TFormNode;
  R: TGuiRect;
  Offset: Integer;
begin
  Parent:=FDocument.Selected[0];
  while Assigned(Parent) AND NOT FSurface.ContainerAccepts(Parent, [AKind]) do
    Parent:=Parent.Parent;
  if NOT Assigned(Parent) then
  begin
    Say(KindOf(AKind).Title + ' does not fit here', True);
    Exit;
  end;
  R:=FSurface.RectOf(Parent);
  Offset:=16 + 16 * (Parent.Count MOD 12);
  FSurface.Place(AKind, GuiRect(R.Left + Offset, R.Top + Offset, 0, 0), False, Parent);
  SurfacePlaced(nil);
end;

procedure TFormDesigner.AddItem(const AKind: String; ABeside: Boolean);
var
  Kinds: TArray<String>;
  Owner: TFormNode;
  R: TGuiRect;
  Kind, Group: String;
begin
  Group:=SelectedGroup;
  Owner:=FDocument.Selected[0];
  Kind:=AKind;
  if Kind = '' then
  begin
    Kinds:=KindItems(Owner.Kind, ParentKind(Owner));
    if Length(Kinds) = 0 then
      Kinds:=[Owner.Kind];
    Kind:=Kinds[0];
  end;
  { Another page beside the selected one, unless the element takes such items itself. }
  if (ABeside OR NOT KindAccepts(Owner.Kind, ParentKind(Owner), Kind)) AND Assigned(Owner.Parent) then
    Owner:=Owner.Parent;
  if NOT KindAccepts(Owner.Kind, ParentKind(Owner), Kind) then
    Exit;
  R:=GuiRect(0, 0, 0, 0);
  if Assigned(FSurface.ControlOf(Owner)) then
    R:=FSurface.RectOf(Owner);
  FSurface.Place(Kind, GuiRect(R.Left + R.Width, R.Top + R.Height, 0, 0), False, Owner);
  { Stay on the owner so that several items follow each other. Items that are
    designed or filled themselves are selected instead. }
  if (KindOf(Kind).Role = fkrPart) AND (Length(KindItems(Kind, Owner.Kind)) = 0) then
  begin
    FDocument.Select(FDocument.Find(Owner.ID));
    { The heading stays selected as well. }
    FTreeGroup:=Group;
  end;
  SurfacePlaced(nil);
end;

procedure TFormDesigner.MoveSelection(AStep: Integer);
var
  Node: TFormNode;
  Target: Integer;
begin
  Node:=FDocument.Selected[0];
  if NOT Assigned(Node.Parent) then
    Exit;
  if SameText(Node.Kind, 'document') then
  begin
    FDocument.BeginEdit;
    StepDocument(Node, TGuiDocumentTabs(FSurface.ControlOf(Node.Parent)), AStep);
    Finish('Move');
    Exit;
  end;
  Target:=Node.Index + AStep;
  { A row moves past other rows, not past the columns between them. }
  if KindGrouped(Node.Parent.Kind, ParentKind(Node.Parent), Node.Kind) then
    while InRange(Target, 0, Node.Parent.Count - 1) AND (Node.Parent.Children[Target].Kind <> Node.Kind) do
      Inc(Target, AStep);
  if NOT InRange(Target, 0, Node.Parent.Count - 1) then
    Exit;
  FDocument.BeginEdit;
  Node.Parent.Insert(Target, Node);
  Finish('Move');
end;

function ToolCommands(ANode: TFormNode): TArray<String>;
var
  Edge: TGuiAlign;
  Current: String;
begin
  Result:=nil;
  Current:=ANode.ValueDef('align', 'none');
  if ANode.Has('splitHost') then
    Current:='split';
  for Edge IN [gaLeft, gaRight, gaTop, gaBottom, gaNone] do
    if NOT SameText(EDGE_NAMES[Edge], Current) then
      Result:=Result + ['dock:' + EDGE_NAMES[Edge]];
end;

procedure TFormDesigner.DockSelected(const AEdge: String);
var
  Node: TFormNode;
  Edge: TGuiAlign;
  Size: Single;
begin
  Node:=FDocument.Selected[0];
  Edge:=TGuiAlign(IndexText(AEdge, EDGE_NAMES));
  FDocument.BeginEdit;
  DockTool(Node, Node.Parent, Edge);
  if Edge = gaNone then
  begin
    if NOT Node.Has('x') AND NOT Node.Has('y') then
    begin
      Node['x']:='40';
      Node['y']:='40';
    end;
  end else
  begin
    Size:=DockThickness(Node, Edge, FSurface.RectOf(Node.Parent));
    if Edge IN [gaLeft, gaRight] then
      Node.SetNumber('width', Size)
    else
      Node.SetNumber('height', Size);
  end;
  Finish('Dock');
end;

procedure TFormDesigner.HideSelected(const AEdge: String);
var
  Node: TFormNode;
begin
  Node:=FDocument.Selected[0];
  FDocument.BeginEdit;
  if AEdge = 'none' then
    Node.Delete('autoHide')
  else
    Node['autoHide']:=AEdge;
  Finish('Auto hide');
end;

{ Quick buttons and context menus share these commands: add:kind, entries, up,
  down, delete, parent. }
function TFormDesigner.QuickCommands: TArray<String>;
var
  Node: TFormNode;
  Kind: String;
  Prop: TFormProp;
begin
  Result:=nil;
  if Length(FDocument.Selected) <> 1 then
    Exit;
  Node:=FDocument.Selected[0];
  if (Node = FDocument.Root) AND NOT HasTitleBar(Node) then
    Result:=['add:titlebar'];
  if KindOpens(Node.Kind) then
  begin
    if Node = FSurface.Base then
      Result:=Result + ['close']
    else
      Result:=Result + ['open'];
  end;
  { Below a heading such as Rows only that kind is offered. }
  if (SelectedGroup <> '') AND (SelectedGroup <> TRAY_GROUP) then
  begin
    Result:=['add:' + SelectedGroup];
    Exit;
  end;
  for Kind IN KindItems(Node.Kind, ParentKind(Node)) do
    Result:=Result + ['add:' + Kind];
  if MatchText(Node.Kind, ['titlebar', 'image']) then
    Result:=['image'] + Result;
  if SameText(Node.Kind, 'toolwindow') then
    Result:=Result + ToolCommands(Node);
  if SameText(Node.Kind, 'document') AND SameText(ParentKind(Node), 'dockspace') then
    Result:=Result + ['split:right', 'split:bottom'];
  if IsItem(Node) then
  begin
    if MatchStr('add:' + Node.Kind, Result) then
      Result:=['beside'] + Result
    else
      Result:=Result + ['add:' + Node.Kind];
    Result:=Result + ['up', 'down', 'delete', 'parent'];
  end;
  for Prop IN KindOf(Node.Kind).Props do
    if (Prop.Kind = fpkList) AND (Prop.Name = 'items') then
      Result:=['entries'] + Result;
end;

function TFormDesigner.CommandTitle(const AID: String): String;
begin
  if StartsStr('add:', AID) then
  begin
    Result:='Add ' + LowerCase(KindOf(Copy(AID, 5, MaxInt)).Title);
    { Menu items and nodes can go below others of their kind. }
    if SameText(FDocument.Selected[0].Kind, Copy(AID, 5, MaxInt)) AND MatchStr('beside', FQuickIDs) then
      Result:=IfThen(SameText(FDocument.Selected[0].Kind, 'menuitem'), 'Add submenu item', 'Add child ' + LowerCase(KindOf(FDocument.Selected[0].Kind).Title));
    Exit;
  end;
  if AID = 'dock:none' then
    Exit('Float');
  if StartsStr('dock:', AID) then
    Exit('Dock ' + Copy(AID, 6, MaxInt));
  if AID = 'split:right' then
    Exit('Split right');
  if AID = 'split:bottom' then
    Exit('Split down');
  if AID = 'hide:none' then
    Exit('Keep visible');
  if StartsStr('hide:', AID) then
    Exit('Auto hide ' + Copy(AID, 6, MaxInt));
  case IndexStr(AID, ['entries', 'up', 'down', 'delete', 'parent', 'image', 'click', 'open', 'close', 'beside']) of
    0: Result:='Edit entries...';
    1: Result:='Move up';
    2: Result:='Move down';
    3: Result:='Delete ' + LowerCase(KindOf(FDocument.Selected[0].Kind).Title);
    4: Result:='Select ' + LowerCase(KindOf(ParentKind(FDocument.Selected[0])).Title);
    5:
    begin
      Result:='Choose image...';
      if SameText(FDocument.Selected[0].Kind, 'titlebar') then
        Result:='Choose logo...';
    end;
    6: Result:=IfThen(FDocument.Selected[0][DefaultEvent] = '', 'Write code for it', 'Show its code');
    7: Result:=IfThen(SameText(FDocument.Selected[0].Kind, 'popupmenu'), 'Edit the menu', 'Design the dialog');
    8: Result:='Back to the form';
    9: Result:='Add ' + LowerCase(KindOf(FDocument.Selected[0].Kind).Title);
    else Result:=AID;
  end;
end;

{ The logo of a title bar or the picture of an image. }
procedure TFormDesigner.ChooseImage;
var
  Prop: TFormProp;
begin
  for Prop IN KindOf(FDocument.Selected[0].Kind).Props do
    if (Prop.Kind = fpkImage) AND MatchStr(Prop.Name, ['icon', 'texture']) then
    begin
      EditProperty(Prop);
      Exit;
    end;
end;

procedure TFormDesigner.RunCommand(const AID: String);
begin
  FInspector.CommitPending(nil);
  FMessage:='';
  if StartsStr('add:', AID) then
    AddItem(Copy(AID, 5, MaxInt))
  else
  if StartsStr('dock:', AID) then
    DockSelected(Copy(AID, 6, MaxInt))
  else
  if StartsStr('hide:', AID) then
    HideSelected(Copy(AID, 6, MaxInt))
  else
  if StartsStr('split:', AID) then
  begin
    FSurface.SplitSide:=Copy(AID, 7, MaxInt);
    try
      AddItem('document', True);
    finally
      FSurface.SplitSide:='';
    end;
  end else
    case IndexStr(AID, ['entries', 'up', 'down', 'delete', 'parent', 'image', 'click', 'open', 'close', 'beside']) of
      0: SurfaceOpen(nil);
      1: MoveSelection(-1);
      2: MoveSelection(1);
      3: DeleteSelection;
      4: FDocument.Select(FDocument.Selected[0].Parent);
      5: ChooseImage;
      6: CreateHandler(DefaultEvent);
      7:
      begin
        SetView(fvForm);
        FSurface.Open(FDocument.Selected[0]);
      end;
      8: FSurface.Close;
      9: AddItem(FDocument.Selected[0].Kind, True);
    end;
  FRefresh:=True;
end;

procedure TFormDesigner.QuickClicked(Sender: TGuiControl);
begin
  RunCommand(FQuickIDs[Sender.Tag]);
end;

procedure TFormDesigner.RefreshQuick;
var
  Button: TGuiButton;
  I: Integer;
  Signature: String;
begin
  FQuickIDs:=QuickCommands;
  Signature:=String.Join(' ', FQuickIDs) + ParentKind(FDocument.Selected[0]);
  if Signature = FQuickSignature then
    Exit;
  FQuickSignature:=Signature;
  while FQuick.ChildCount > 0 do
    FQuick.Children[0].Free;
  for I:=0 to High(FQuickIDs) do
  begin
    Button:=TGuiButton.Create;
    FQuick.Add(Button);
    Button.Caption:=CommandTitle(FQuickIDs[I]);
    Button.Tag:=I;
    Button.TabStop:=False;
    Button.OnClick:=QuickClicked;
  end;
  FQuick.Visible:=Length(FQuickIDs) > 0;
  FQuick.Bounds:=GuiRect(0, 0, 0, ((Length(FQuickIDs) + 1) DIV 2) * 32 + 6);
  GuiApplyTheme(FQuick, FTheme);
end;

procedure TFormDesigner.AddCommand(AMenu: TGuiMenuItem; const AID: String);
var
  Command: TGuiAction;
begin
  if NOT FCommands.TryGetValue(AID, Command) then
  begin
    Command:=TGuiAction.Create(AID, CommandTitle(AID), MenuCommand);
    FCommands.Add(AID, Command);
  end;
  Command.Caption:=CommandTitle(AID);
  AMenu.Add(Command.Caption).Action:=Command;
end;

procedure TFormDesigner.MenuCommand(Sender: TObject);
begin
  RunCommand(TGuiAction(Sender).ID);
end;

procedure TFormDesigner.FillAddMenu(Sender: TObject);
var
  ID: String;
begin
  for ID IN QuickCommands do
    if StartsStr('add:', ID) OR StartsStr('split:', ID) OR MatchStr(ID, ['entries', 'image', 'open', 'close', 'beside']) then
      AddCommand(TDesignerMenu(Sender).Menu, ID);
end;

procedure TFormDesigner.FillContextMenu(Sender: TObject);
var
  Menu: TGuiMenuItem;
  Command: String;

  procedure Add(const AIDs: array of String);
  var
    Name: String;
  begin
    if Menu.Count > 0 then
      Menu.AddSeparator;
    for Name IN AIDs do
      Menu.Add(FActions[Name].Caption).Action:=FActions[Name];
  end;

begin
  if Sender = FContextMenu then
    FSurface.SelectAt(FContextMenu.Point);
  { Enables the actions for the element that was just selected. }
  RefreshAll;
  Menu:=TDesignerMenu(Sender).Menu;
  FillAddMenu(Sender);
  for Command IN QuickCommands do
    if StartsStr('dock:', Command) then
      AddCommand(Menu, Command);
  if SameText(FDocument.Selected[0].Kind, 'document') AND SameText(ParentKind(FDocument.Selected[0]), 'dockspace') then
    if FDocument.Selected[0].Has('autoHide') then
      AddCommand(Menu, 'hide:none')
    else
      for Command IN TArray<String>.Create('hide:left', 'hide:right', 'hide:bottom') do
        AddCommand(Menu, Command);
  if Assigned(FDocument.Selected[0].Parent) then
    AddCommand(Menu, 'parent');
  if DefaultEvent <> '' then
    AddCommand(Menu, 'click');
  Add(['cut', 'copy', 'paste', 'duplicate', 'delete']);
  if Length(FDocument.Selected) > 1 then
    Add(['align.left', 'align.center', 'align.right', 'align.top', 'align.middle', 'align.bottom', 'align.width', 'align.height'])
  else
  if Assigned(FDocument.Selected[0].Parent) AND NOT SameText(FDocument.Selected[0].Kind, 'document') then
    Add(['order.front', 'order.later', 'order.earlier', 'order.back']);
end;

procedure TFormDesigner.FillTreeMenu(Sender: TObject);
var
  I: Integer;
begin
  I:=FTree.IndexAt(FTreeMenu.Point);
  if InRange(I, 0, High(FTreeNodes)) then
  begin
    FTreeGroup:=FTreeGroups[I];
    FTreeOwner:=FTreeNodes[I].ID;
  end;
  if InRange(I, 0, High(FTreeNodes)) AND NOT FDocument.IsSelected(FTreeNodes[I]) then
  begin
    FDocument.Select(FTreeNodes[I]);
    FSurface.RevealSelection;
  end;
  FillContextMenu(Sender);
end;

procedure TFormDesigner.SurfaceAdd(Sender: TObject);
begin
  FAddWanted:=True;
end;

{ A double click edits the entries of a list, or else the caption. }
procedure TFormDesigner.SurfaceOpen(Sender: TObject);
var
  Prop: TFormProp;
  Editor: TGuiControl;
begin
  for Prop IN KindOf(FDocument.Selected[0].Kind).Props do
    if (Prop.Kind = fpkList) AND (Prop.Name = 'items') then
    begin
      EditProperty(Prop);
      Exit;
    end;
  if FAddMenu.PopupOpen then
    Exit;
  Editor:=FInspector.EditorFor('caption');
  if NOT Assigned(Editor) then
    Editor:=FInspector.EditorFor('text');
  if NOT Assigned(Editor) then
    Editor:=FInspector.EditorFor('title');
  if Assigned(Editor) then
    FHost.Context.SetFocus(Editor);
end;

procedure TFormDesigner.EditProperty(const AProp: TFormProp);
var
  Editor: TGuiControl;
begin
  FEditProp:=AProp;
  if AProp.Kind = fpkEvent then
  begin
    FMethodEvent:=AProp;
    Editor:=FInspector.EditorFor(AProp.Name);
    if Assigned(Editor) then
      FMethodMenu.PopupAt(GuiPoint(Editor.AbsoluteBounds.Left, Editor.AbsoluteBounds.Top + Editor.Bounds.Height));
  end else
  if AProp.Kind = fpkImage then
    ChooseFile(fuImage)
  else
    FEditWanted:=True;
end;

procedure TFormDesigner.InspectorChanged(Sender: TObject);
begin
  FRefresh:=True;
end;

procedure TFormDesigner.PropFilterChanged(Sender: TGuiControl);
begin
  FInspector.Filter:=FPropFilter.Text;
end;

function TFormDesigner.ControlNames: TArray<String>;
var
  Names: TArray<String>;

  procedure Visit(ANode: TFormNode);
  var
    I: Integer;
  begin
    if (ANode['name'] <> '') AND Assigned(FSurface.ControlOf(ANode)) then
      Names:=Names + [ANode['name']];
    for I:=0 to ANode.Count - 1 do
      Visit(ANode.Children[I]);
  end;

begin
  Names:=nil;
  Visit(FDocument.Root);
  Result:=Names;
end;

{ One entry per line for lists, the plain text for everything else. }
procedure TFormDesigner.OpenEditor;
var
  Node: TFormNode;
  Value: String;
begin
  if Assigned(FHost.Context.ModalControl) then
    Exit;
  if NOT Assigned(FEditor) then
  begin
    FEditor:=TGuiDialog.Create;
    FEditor.AddButton('Cancel', False, gmrCancel);
    FEditor.AddButton('OK', True, gmrOk);
    FEditor.WindowMode:=gdwmResizable;
    FEditor.OnClose:=EditorClosed;
    FEditorHint:=TGuiLabel.Create;
    FEditor.ClientPanel.Add(FEditorHint);
    FEditorHint.Align:=gaTop;
    FEditorHint.Bounds:=GuiRect(0, 0, 0, 28);
    FEditorText:=TGuiMemo.Create;
    FEditor.ClientPanel.Add(FEditorText);
    FEditorText.Align:=gaClient;
    FEditorOverlay:=TGuiModalOverlay.CreateWithDialog(FEditor);
    FEditorOverlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  end;
  FEditorIDs:=nil;
  for Node IN FDocument.Selected do
    FEditorIDs:=FEditorIDs + [Node.ID];
  Node:=FDocument.Selected[0];
  Value:=Node[FEditProp.Name];
  if FEditProp.Kind = fpkList then
  begin
    Value:=GuiXmlListText(Value);
    FEditorHint.Caption:='One entry per line';
  end else
    FEditorHint.Caption:='Text';
  FEditor.Title:=Trim('Edit ' + FEditProp.Name + ' of ' + Node.ValueDef('name', Node.Kind));
  FEditorText.LoadText(Value);
  FEditor.Bounds:=GuiRect(0, 0, 460, 400);
  FEditor.Visible:=True;
  FEditorOverlay.Bounds:=FHost.Context.Root.Bounds;
  FHost.Context.ShowModal(FEditorOverlay);
  GuiApplyTheme(FEditorOverlay, FTheme);
  FHost.Context.UpdateLayout;
  FEditor.Activate;
  FHost.Context.SetFocus(FEditorText);
end;

procedure TFormDesigner.EditorClosed(Sender: TGuiControl);
var
  Value: String;
  ID: Integer;
begin
  if FEditor.ModalResult <> gmrOk then
    Exit;
  Value:=FEditorText.Text;
  if FEditProp.Kind = fpkList then
    Value:=GuiXmlListValue(Value.TrimRight([#13, #10]));
  FDocument.BeginEdit;
  for ID IN FEditorIDs do
    if Assigned(FDocument.Find(ID)) then
      FDocument.Find(ID)[FEditProp.Name]:=Value;
  Finish('Change ' + FEditProp.Name);
end;

procedure TFormDesigner.DeleteSelection;
var
  Node, Parent, Space: TFormNode;
  Spaces: TArray<Integer>;
  ID: Integer;
begin
  if FDocument.IsSelected(FDocument.Root) then
    Exit;
  if SelectedGroup <> '' then
  begin
    Say('Select the items to delete', True);
    Exit;
  end;
  FDocument.BeginEdit;
  Parent:=FDocument.SelectedRoots[0].Parent;
  Spaces:=nil;
  for Node IN FDocument.SelectedRoots do
  begin
    if SameText(Node.Kind, 'document') then
      Spaces:=Spaces + [Node.Parent.ID];
    Node.Detach;
    Node.Free;
  end;
  { The remaining documents close the gap. }
  for ID IN Spaces do
  begin
    Space:=FDocument.Find(ID);
    if Assigned(Space) then
      ForgetMissing(Space, TGuiDocumentTabs(FSurface.ControlOf(Space)));
  end;
  FDocument.DropDangling(FDocument.Root);
  FDocument.Select(Parent);
  Finish('Delete');
end;

procedure TFormDesigner.CopySelection;
begin
  if NOT FDocument.IsSelected(FDocument.Root) then
    GuiClipboardSetText(TFormDocument.Encode(FDocument.SelectedRoots));
end;

{ Takes the nodes out of ASource. }
procedure TFormDesigner.InsertNodes(ASource: TObjectList<TFormNode>; ABeside: Boolean);
var
  Parent, Node, Sibling: TFormNode;
  Added: TFormNodes;
  Kinds: TArray<String>;
  Moved: Boolean;
  I: Integer;
begin
  if ASource.Count = 0 then
    Exit;
  Parent:=FDocument.Selected[0];
  if ABeside AND Assigned(Parent.Parent) then
    Parent:=Parent.Parent;
  Kinds:=nil;
  for Node IN ASource do
    Kinds:=Kinds + [Node.Kind];
  while Assigned(Parent) AND NOT FSurface.ContainerAccepts(Parent, Kinds) do
    Parent:=Parent.Parent;
  if NOT Assigned(Parent) then
  begin
    Say('These elements do not fit here', True);
    Exit;
  end;
  FDocument.BeginEdit;
  Added:=nil;
  while ASource.Count > 0 do
  begin
    Node:=ASource.Extract(ASource[0]);
    FDocument.RenameDuplicates(Node);
    { Step aside until the copy no longer hides an existing element. }
    if Node.Has('x') then
      repeat
        Moved:=False;
        for I:=0 to Parent.Count - 1 do
        begin
          Sibling:=Parent.Children[I];
          if Sibling.Has('x') AND (Sibling['x'] = Node['x']) AND (Sibling['y'] = Node['y']) then
          begin
            Node.SetNumber('x', Node.Number('x', 0) + 16);
            Node.SetNumber('y', Node.Number('y', 0) + 16);
            Moved:=True;
          end;
        end;
      until NOT Moved;
    { A copied document becomes a tab beside the selected one. }
    if SameText(Node.Kind, 'document') then
    begin
      Node.Delete('target');
      Node.Delete('position');
      Node.Delete('share');
      Node.Delete('autoHide');
      if SameText(Parent.Kind, 'dockspace') AND SameText(FDocument.Selected[0].Kind, 'document') then
        Node['target']:=FDocument.Selected[0]['id'];
    end;
    Parent.Add(Node);
    Added:=Added + [Node];
  end;
  FDocument.DropDangling(FDocument.Root);
  FDocument.SelectMany(Added);
  Finish('Paste');
end;

procedure TFormDesigner.Paste;
var
  Source: TObjectList<TFormNode>;
begin
  Source:=TFormDocument.Decode(GuiClipboardGetText);
  try
    if Source.Count = 0 then
      Say('The clipboard holds no elements', True);
    InsertNodes(Source, Length(FDocument.Selected) > 1);
  finally
    Source.Free;
  end;
end;

procedure TFormDesigner.Duplicate;
var
  Source: TObjectList<TFormNode>;
begin
  if FDocument.IsSelected(FDocument.Root) then
    Exit;
  Source:=TFormDocument.Decode(TFormDocument.Encode(FDocument.SelectedRoots));
  try
    InsertNodes(Source, True);
  finally
    Source.Free;
  end;
end;

procedure TFormDesigner.AlignSelection(const AID: String);
var
  Nodes, Movable: TFormNodes;
  Node: TFormNode;
  Lead, R: TGuiRect;
  I, J: Integer;
  Horizontal: Boolean;
  Total, Gap, Position: Single;

  function Start(ANode: TFormNode): Single;
  begin
    if Horizontal then
      Result:=FSurface.ControlOf(ANode).Bounds.Left
    else
      Result:=FSurface.ControlOf(ANode).Bounds.Top;
  end;

  function Extent(ANode: TFormNode): Single;
  begin
    if Horizontal then
      Result:=FSurface.ControlOf(ANode).Bounds.Width
    else
      Result:=FSurface.ControlOf(ANode).Bounds.Height;
  end;

begin
  Nodes:=FDocument.SelectedRoots;
  Movable:=nil;
  for Node IN Nodes do
    if FSurface.Placed(Node) AND (Node.Parent = Nodes[0].Parent) then
      Movable:=Movable + [Node];
  if Length(Movable) < 2 then
  begin
    Say('Select at least two freely placed elements with the same parent', True);
    Exit;
  end;
  { The element selected first stays where it is. }
  Lead:=FSurface.ControlOf(Movable[0]).Bounds;
  FDocument.BeginEdit;
  if StartsStr('align.spread', AID) then
  begin
    Horizontal:=AID = 'align.spreadx';
    for I:=1 to High(Movable) do
      for J:=I downto 1 do
        if Start(Movable[J]) < Start(Movable[J - 1]) then
        begin
          Node:=Movable[J];
          Movable[J]:=Movable[J - 1];
          Movable[J - 1]:=Node;
        end;
    Total:=0;
    for Node IN Movable do
      Total:=Total + Extent(Node);
    Position:=Start(Movable[0]);
    Gap:=(Start(Movable[High(Movable)]) + Extent(Movable[High(Movable)]) - Position - Total) / High(Movable);
    for Node IN Movable do
    begin
      if Horizontal then
        Node.SetNumber('x', Round(Position))
      else
        Node.SetNumber('y', Round(Position));
      Position:=Position + Extent(Node) + Gap;
    end;
  end else
    for Node IN Movable do
    begin
      R:=FSurface.ControlOf(Node).Bounds;
      case IndexStr(AID, ['align.left', 'align.center', 'align.right', 'align.top', 'align.middle', 'align.bottom',
        'align.width', 'align.height']) of
        0: Node.SetNumber('x', Lead.Left);
        1: Node.SetNumber('x', Round(Lead.Left + (Lead.Width - R.Width) / 2));
        2: Node.SetNumber('x', Lead.Left + Lead.Width - R.Width);
        3: Node.SetNumber('y', Lead.Top);
        4: Node.SetNumber('y', Round(Lead.Top + (Lead.Height - R.Height) / 2));
        5: Node.SetNumber('y', Lead.Top + Lead.Height - R.Height);
        6: Node.SetNumber('width', Lead.Width);
        7: Node.SetNumber('height', Lead.Height);
      end;
    end;
  Finish('Align');
end;

procedure TFormDesigner.Order(const AID: String);
var
  Nodes: TFormNodes;
  I: Integer;
  Node: TFormNode;

  procedure MoveTo(AIndex: Integer);
  var
    Parent: TFormNode;
  begin
    Parent:=Node.Parent;
    Parent.Insert(EnsureRange(AIndex, 0, Parent.Count - 1), Node);
  end;

begin
  Nodes:=FDocument.SelectedRoots;
  { Documents have no front and back. Their order builds the splits. }
  if FDocument.IsSelected(FDocument.Root) OR SameText(Nodes[0].Kind, 'document') then
    Exit;
  FDocument.BeginEdit;
  for I:=0 to High(Nodes) do
  begin
    Node:=Nodes[I];
    case IndexStr(AID, ['order.front', 'order.later', 'order.earlier', 'order.back']) of
      0: MoveTo(Node.Parent.Count - 1);
      1: MoveTo(Node.Index + 1);
      2: MoveTo(Node.Index - 1);
      3: MoveTo(0);
    end;
  end;
  Finish('Reorder');
end;

procedure TFormDesigner.SetPreviewTheme(AIndex: Integer);
var
  I: Integer;
begin
  case AIndex of
    1: FSurface.Theme:=GuiDarkTheme;
    2: FSurface.Theme:=GuiReactorTheme;
    3: FSurface.Theme:=GuiWin11LightTheme;
    4: FSurface.Theme:=GuiWin11DarkTheme;
    5: FSurface.Theme:=GuiWin95Theme;
    6: FSurface.Theme:=GuiWallboardTheme;
    7: FSurface.Theme:=GuiPixelTheme;
    else FSurface.Theme:=GuiStudioTheme;
  end;
  for I:=0 to High(THEMES) do
    FActions['theme.' + IntToStr(I)].Checked:=I = AIndex;
  Applied;
end;

{ The Edit menu and toolbar follow the active page, even when clicking a
  menu has temporarily moved keyboard focus away from the editor. }
procedure TFormDesigner.UpdateEditActions;
var
  Editor: TGuiEdit;
  Writable: Boolean;
begin
  if View = fvForm then
    Exit;
  if View = fvCode then
    Editor:=FCode
  else
    Editor:=FXml;
  Writable:=NOT Editor.ReadOnly;
  FActions['undo'].Caption:='Undo typing';
  FActions['redo'].Caption:='Redo typing';
  FActions['undo'].Enabled:=Editor.CanUndo;
  FActions['redo'].Enabled:=Editor.CanRedo;
  FActions['cut'].Enabled:=Writable AND Editor.HasSelection;
  FActions['copy'].Enabled:=Editor.HasSelection;
  FActions['paste'].Enabled:=Writable;
  FActions['delete'].Enabled:=Writable AND Editor.HasSelection;
  FActions['duplicate'].Enabled:=False;
end;

function TFormDesigner.TextCommand(const AID: String): Boolean;
var
  Editor: TGuiEdit;
  Event: TGuiEvent;
begin
  Result:=False;
  if View = fvForm then
    Exit;
  if View = fvCode then
    Editor:=FCode
  else
    Editor:=FXml;
  case IndexStr(AID, ['cut', 'copy', 'paste', 'delete', 'selectall', 'duplicate']) of
    0: Editor.CutSelectionToClipboard;
    1: Editor.CopySelectionToClipboard;
    2: Editor.PasteFromClipboard;
    3: if Editor.HasSelection then
    begin
      Event:=Default(TGuiEvent);
      Event.Kind:=gekKeyDown;
      Event.KeyCode:=127;
      Editor.DispatchEvent(Event);
    end;
    4: Editor.SelectAll;
    5: Exit(True);
    else Exit;
  end;
  FHost.Context.SetFocus(Editor);
  Result:=True;
end;

procedure TFormDesigner.Execute(Sender: TObject);
var
  ID: String;
  Node: TFormNode;
  Nodes: TFormNodes;
  I: Integer;
begin
  { A value still being typed belongs to the element it was typed for. }
  FInspector.CommitPending(nil);
  ID:=TGuiAction(Sender).ID;
  if TextCommand(ID) then
    Exit;
  if StartsStr('sample.', ID) then
  begin
    FDropped:=SampleFile(Copy(ID, 8, MaxInt));
    if FDropped = '' then
      Say('Cannot find this sample. Extract the Samples folder beside FormDesigner.exe.', True)
    else
      Discard(adSample);
    Exit;
  end;
  if StartsStr('align.', ID) then
    AlignSelection(ID)
  else
  if StartsStr('order.', ID) then
    Order(ID)
  else
  if StartsStr('theme.', ID) then
    SetPreviewTheme(StrToInt(Copy(ID, 7, 1)))
  else
  if StartsStr('view.', ID) then
    SetView(TFormView(IndexStr(ID, ['view.form', 'view.code', 'view.xml'])))
  else
  if StartsStr('source.', ID) then
    SetUnit(Copy(ID, 8, MaxInt))
  else
  if StartsStr('frame.', ID) then
  begin
    case IndexStr(ID, ['frame.custom', 'frame.integrated', 'frame.native']) of
      0: FFrame:=gfsCustom;
      1: FFrame:=gfsIntegrated;
      2: FFrame:=gfsNative;
      else FSearchBar:=NOT FSearchBar;
    end;
    { An open preview changes at once. }
    FPreviewWanted:=Assigned(FPreview);
  end else
    case IndexStr(ID, ['new', 'open', 'save', 'saveas', 'exit', 'undo', 'redo', 'cut', 'copy', 'paste', 'duplicate', 'delete',
      'selectall', 'additem', 'run', 'toggle', 'grid', 'snap', 'stop',
      'runhere', 'edititems', 'up', 'down', 'unit', 'handler', 'snapcontrols', 'rulers', 'guides', 'lockguides', 'clearguides',
      'gridoptions', 'fold', 'unfold']) of
      0: Discard(adNew);
      1: Discard(adOpen);
      2: if FFileName = '' then ChooseFile(fuSave) else SaveFile(FFileName);
      3: ChooseFile(fuSave);
      4: FApp.RequestClose;
      5: if View = fvCode then FCode.Undo else FDocument.Undo;
      6: if View = fvCode then FCode.Redo else FDocument.Redo;
      7:
      begin
        CopySelection;
        DeleteSelection;
      end;
      8: CopySelection;
      9: Paste;
      10: Duplicate;
      11: DeleteSelection;
      12:
      begin
        { Everything next to the selected element, or everything on the form. }
        Node:=FDocument.Selected[0];
        if Node <> FSurface.Base then
          Node:=Node.Parent;
        Nodes:=nil;
        for I:=0 to Node.Count - 1 do
          if Assigned(FSurface.ControlOf(Node.Children[I])) AND NOT KindTray(Node.Children[I].Kind) then
            Nodes:=Nodes + [Node.Children[I]];
        FDocument.SelectMany(Nodes);
      end;
      13: FAddWanted:=True;
      14: FPreviewWanted:=True;
      15:
        if View = fvCode then
          SetView(fvForm)
        else
          SetView(fvCode);
      16: FSurface.Options.Show:=NOT FSurface.Options.Show;
      17: FSurface.Options.Snap:=NOT FSurface.Options.Snap;
      18: StopRun(nil);
      19: StartRun;
      20: SurfaceOpen(nil);
      21: MoveSelection(-1);
      22: MoveSelection(1);
      23:
      begin
        if NOT HasUnit then
          SetUnit('file');
        SetView(fvCode);
      end;
      24: if DefaultEvent <> '' then CreateHandler(DefaultEvent);
      25: FSurface.Options.Align:=NOT FSurface.Options.Align;
      26: FSurface.Options.Rulers:=NOT FSurface.Options.Rulers;
      27: FSurface.Options.Guides:=NOT FSurface.Options.Guides;
      28: FSurface.Options.Lock:=NOT FSurface.Options.Lock;
      29: FSurface.SetGuides(nil, 'Remove guide lines');
      30: ShowGridDialog;
      31: FInspector.FoldAll(True);
      32: FInspector.FoldAll(False);
    end;
  if MatchStr(ID, ['grid', 'snap', 'snapcontrols', 'rulers', 'guides', 'lockguides']) then
    GridChanged(nil);
  FRefresh:=True;
end;

{ Files }

procedure TFormDesigner.Discard(AAfter: TAfterDiscard);
begin
  if Assigned(FHost.Context.ModalControl) then
    Exit;
  FAfter:=AAfter;
  if NOT Modified then
    Proceed
  else
    Ask('Unsaved changes', 'Discard the changes to this form? Cancel to go back and save them.', 'Discard');
end;

procedure TFormDesigner.Ask(const ATitle, AText, AButton: String);
begin
  if NOT Assigned(FPrompt) then
  begin
    FPrompt:=TGuiMessageDialog.Create;
    FPrompt.Confirmation:=True;
    FPrompt.CancelButton.Caption:='Cancel';
    FPrompt.OnClose:=Discarded;
    FOverlay:=TGuiModalOverlay.CreateWithDialog(FPrompt);
    FOverlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  end;
  FPrompt.DefaultButton.Caption:=AButton;
  FPrompt.Title:=ATitle;
  FPrompt.MessageText:=AText;
  FPrompt.Bounds:=GuiRect(0, 0, 440, 190);
  FPrompt.Visible:=True;
  FOverlay.Bounds:=FHost.Context.Root.Bounds;
  FHost.Context.ShowModal(FOverlay);
  GuiApplyTheme(FOverlay, FTheme);
  FHost.Context.UpdateLayout;
  FPrompt.Activate;
  FHost.Context.SetFocus(FPrompt.CancelButton);
end;

procedure TFormDesigner.Discarded(Sender: TGuiControl);
begin
  if FPrompt.ModalResult = gmrYes then
    Proceed;
end;

procedure TFormDesigner.Proceed;
begin
  case FAfter of
    adNew:
    begin
      FDocument.NewForm;
      FFileName:='';
      FSample:=False;
      FreeAndNil(FPreview);
      FImages.Folder:='';
      FSyncedXml:='';
      FShownCode:='';
      FCode.LoadText('');
      FUnit.Clear;
      SetView(fvForm);
      Applied;
    end;
    adOpen: ChooseFile(fuOpen);
    adOpenDropped: OpenFile(FDropped);
    adSample: OpenFile(FDropped, True);
    adOverwrite: SaveFile(FSaveName, True);
    adClose:
    begin
      { Answer the close query with yes the second time. }
      FAfter:=adNone;
      FDocument.NewForm;
      FUnit.Clear;
      FApp.RequestClose;
    end;
  end;
  FRefresh:=True;
end;

procedure TFormDesigner.QueryClose(var ACanClose: Boolean);
begin
  FInspector.CommitPending(nil);
  ACanClose:=NOT Modified;
  if NOT ACanClose then
    Discard(adClose);
end;

const
  XML_FILTER: array[0..1] of TSDL_DialogFileFilter = (
    (name: 'Layout XML'; pattern: 'xml'),
    (name: 'All files'; pattern: '*'));
  IMAGE_FILTER: array[0..1] of TSDL_DialogFileFilter = (
    (name: 'Images'; pattern: 'png;jpg;jpeg;bmp;gif;tif;tiff'),
    (name: 'All files'; pattern: '*'));

procedure TFormDesigner.ChooseFile(AUse: TFileUse);
var
  Path: UTF8String;
  Location: PAnsiChar;
begin
  Path:=UTF8String(FFileName);
  Location:=nil;
  { Suggest the form name when saving an untitled document. }
  if (AUse = fuSave) AND (Path = '') then
    Path:=UTF8String(TPath.Combine(TPath.GetDocumentsPath, FDocument.Root.ValueDef('name', 'Form1') + '.xml'));
  if Path <> '' then
    Location:=PAnsiChar(Path);
  case AUse of
    fuSave: SDL_ShowSaveFileDialog(FileChosen, Pointer(Ord(AUse)), FApp.Window, @XML_FILTER[0], Length(XML_FILTER), Location);
    fuOpen: SDL_ShowOpenFileDialog(FileChosen, Pointer(Ord(AUse)), FApp.Window, @XML_FILTER[0], Length(XML_FILTER), Location, False);
    fuImage: SDL_ShowOpenFileDialog(FileChosen, Pointer(Ord(AUse)), FApp.Window, @IMAGE_FILTER[0], Length(IMAGE_FILTER), Location, False);
  end;
end;

{ Events and the Pascal unit }

{ The event a double click stands for. }
function TFormDesigner.DefaultEvent: String;
var
  Name: String;
  Prop: TFormProp;
begin
  Result:='';
  if Length(FDocument.Selected) = 1 then
    for Name IN ['onChange', 'onSelect', 'onClick'] do
      for Prop IN NodeProps(FDocument.Selected[0]) do
        if (Prop.Kind = fpkEvent) AND (Prop.Name = Name) then
          Exit(Name);
end;

procedure TFormDesigner.SurfaceDouble(Sender: TObject);
var
  Prop: TFormProp;
  Entries: Boolean;
begin
  if KindOpens(FDocument.Selected[0].Kind) AND (FDocument.Selected[0] <> FSurface.Base) then
  begin
    RunCommand('open');
    Exit;
  end;
  Entries:=FDocument.IsSelected(FSurface.Base) OR KindTray(FDocument.Selected[0].Kind) OR FAddMenu.PopupOpen;
  for Prop IN KindOf(FDocument.Selected[0].Kind).Props do
    Entries:=Entries OR ((Prop.Kind = fpkList) AND (Prop.Name = 'items'));
  if Entries OR (DefaultEvent = '') then
    SurfaceOpen(Sender)
  else
    CreateHandler(DefaultEvent);
end;

{ Names a method for the event if it has none, and shows the code. }
procedure TFormDesigner.CreateHandler(const AEvent: String);
var
  Name: String;
begin
  Name:=FDocument.Selected[0][AEvent];
  FDocument.BeginEdit;
  if FDocument.Root['unit'] = '' then
    FDocument.Root['unit']:='file';
  if Name = '' then
  begin
    Name:=HandlerName(FDocument.Root, FDocument.Selected[0], AEvent);
    FDocument.Selected[0][AEvent]:=Name;
  end;
  Finish('Handle ' + AEvent);
  if FDocument.Error = '' then
    ShowMethod(Name);
end;

procedure TFormDesigner.ShowMethod(const AName: String);
var
  Position: Integer;
begin
  SetView(fvCode);
  RefreshCode;
  Position:=FUnit.BodyOf(AName);
  if Position < 0 then
    Exit;
  FCode.CaretIndex:=Position;
  FCode.ClearSelection;
  FHost.Context.SetFocus(FCode);
end;

procedure TFormDesigner.OpenEvent(const AProp: TFormProp);
begin
  if Length(FDocument.Selected) = 1 then
    CreateHandler(AProp.Name);
end;

procedure TFormDesigner.SetEvent(const AEvent, AMethod: String);
var
  Node: TFormNode;
begin
  FDocument.BeginEdit;
  for Node IN FDocument.Selected do
    if AMethod = '' then
      Node.Delete(AEvent)
    else
      Node[AEvent]:=AMethod;
  Finish('Change ' + AEvent);
end;

function TFormDesigner.SignatureOf(const AEvent: String): String;
var
  Listed: TGuiXmlProperty;
  Control: TGuiControl;
  Owner: TClass;
begin
  Result:='';
  Control:=FSurface.ControlOf(FDocument.Selected[0]);
  Owner:=ElementOwner(FDocument.Selected[0], Control);
  if Assigned(Owner) then
    for Listed IN TGuiXmlProperties.List(Owner) do
      if SameText(Listed.Name, AEvent) then
        Exit(Listed.Signature);
end;

{ The methods that fit an event, as in the list of the Delphi inspector. }
procedure TFormDesigner.FillMethodMenu(Sender: TObject);
var
  Name, Current: String;
  Count: Integer;

  procedure Add(const AID, ACaption: String);
  var
    Command: TGuiAction;
  begin
    if NOT FCommands.TryGetValue(AID, Command) then
    begin
      Command:=TGuiAction.Create(AID, ACaption, MethodChosen);
      FCommands.Add(AID, Command);
    end;
    Command.Caption:=ACaption;
    Command.Checked:=SameText(AID, 'method:' + Current) AND (Current <> '');
    FMethodMenu.Menu.Add(ACaption).Action:=Command;
  end;

begin
  Current:=FDocument.Selected[0][FMethodEvent.Name];
  if Length(FDocument.Selected) = 1 then
    if Current = '' then
      Add('method.new', 'New method ' + HandlerName(FDocument.Root, FDocument.Selected[0], FMethodEvent.Name))
    else
      Add('method.new', 'Show the code');
  if Current <> '' then
    Add('method:', 'No method');
  Count:=0;
  if HasUnit then
  begin
    SyncUnit(FFileName);
    for Name IN FUnit.Methods(SignatureOf(FMethodEvent.Name)) do
    begin
      if Count = 0 then
        FMethodMenu.Menu.AddSeparator;
      Add('method:' + Name, Name);
      Inc(Count);
    end;
  end;
end;

procedure TFormDesigner.MethodChosen(Sender: TObject);
var
  ID: String;
begin
  ID:=TGuiAction(Sender).ID;
  if ID = 'method.new' then
    CreateHandler(FMethodEvent.Name)
  else
    SetEvent(FMethodEvent.Name, Copy(ID, 8, MaxInt));
end;

{ Form, code and XML }

function TFormDesigner.View: TFormView;
begin
  Result:=TFormView(Max(0, FViews.SelectedIndex));
end;

procedure TFormDesigner.SetView(AView: TFormView);
begin
  FViews.SelectedIndex:=Ord(AView);
  ViewChosen(FViews);
end;

procedure TFormDesigner.ViewChosen(Sender: TGuiControl);
begin
  FScroll.Visible:=View = fvForm;
  FCodePanel.Visible:=View = fvCode;
  FXml.Visible:=View = fvXml;
  { Keys go to what is visible. }
  if View = fvCode then
    FHost.Context.SetFocus(FCode)
  else
  if View = fvForm then
    FHost.Context.SetFocus(FSurface)
  else
    FHost.Context.SetFocus(FXml);
  FRefresh:=True;
end;

procedure TFormDesigner.InspectorTabChosen(Sender: TGuiControl);
begin
  FPropFilter.Placeholder:=IfThen(FInspectorTabs.SelectedIndex = 1, 'Find an event', 'Find a property');
  FInspector.ShowEvents:=FInspectorTabs.SelectedIndex = 1;
end;

procedure TFormDesigner.CodeCreateClicked(Sender: TGuiControl);
begin
  SetUnit('file');
end;

procedure TFormDesigner.CodeSourceChanged(Sender: TGuiControl);
begin
  if NOT FLoadingCode then
    SetUnit(IfThen(FCodeSource.SelectedIndex = 1, 'embed', 'file'));
end;

procedure TFormDesigner.CodeChanged(Sender: TGuiControl);
begin
  if FLoadingCode OR NOT HasUnit then
    Exit;
  FUnit.Edit(FCode.Text);
  FShownCode:=FUnit.Text;
  { The lists beside the code only change with the form. }
  if FCodeStar <> Modified then
    FRefresh:=True;
end;

{ Brings the code page in line with the unit. The caret stays where it was. }
procedure TFormDesigner.RefreshCode;
var
  Caret: Integer;
  Scroll: Single;
  Name: String;
begin
  FLoadingCode:=True;
  try
    FCodeSource.Visible:=HasUnit;
    FCodeCreate.Visible:=NOT HasUnit;
    FCode.ReadOnly:=NOT HasUnit;
    if View <> fvCode then
      Exit;
    if NOT HasUnit then
    begin
      FCodeInfo.Caption:='This form has no Pascal unit yet.';
      FCode.LoadText('');
      FShownCode:='';
      Exit;
    end;
    SyncUnit(FFileName);
    FCodeSource.SelectedIndex:=Ord(SameText(FDocument.Root['unit'], 'embed'));
    Name:=FUnit.FileName;
    if Name = '' then
      Name:='Saved together with the form';
    FCodeInfo.Caption:=Name;
    FCodeInfo.TextColor:=FTheme.Text;
    if FUnit.Error <> '' then
    begin
      FCodeInfo.Caption:=FUnit.Error;
      FCodeInfo.TextColor:=GuiColor(255, 120, 110);
    end;
    if FShownCode <> FUnit.Text then
    begin
      Caret:=FCode.CaretIndex;
      Scroll:=FCode.ScrollY;
      FCode.LoadText(FUnit.Text);
      FShownCode:=FUnit.Text;
      FCode.CaretIndex:=Min(Caret, Length(FCode.Text));
      FCode.ScrollY:=Scroll;
    end;
  finally
    FLoadingCode:=False;
  end;
end;

{ The Pascal unit }

function TFormDesigner.HasUnit: Boolean;
begin
  Result:=FDocument.Root['unit'] <> '';
end;

function TFormDesigner.Modified: Boolean;
begin
  Result:=FDocument.Modified OR (HasUnit AND FUnit.Modified);
end;

procedure TFormDesigner.SetUnit(const AMode: String);
begin
  FDocument.BeginEdit;
  FDocument.Root['unit']:=AMode;
  Finish('Change unit');
end;

{ Takes the unit beside the form if there is one. }
procedure TFormDesigner.OpenUnit;
var
  Name: String;
begin
  if NOT HasUnit OR (FFileName = '') then
    Exit;
  Name:=ChangeFileExt(FFileName, '.pas');
  { Earlier versions wrote the file name of the unit into the form. }
  if EndsText('.pas', FDocument.Root['unit']) then
  begin
    Name:=ExpandFileName(TPath.Combine(ExtractFilePath(FFileName), FDocument.Root['unit']));
    FDocument.BeginEdit;
    FDocument.Root['unit']:='file';
    Finish('Pair unit');
  end;
  if FileExists(Name) then
    try
      FUnit.Load(Name, FDocument.Root);
      FSyncedXml:='';
    except
      on E: Exception do
      begin
        FUnit.Clear;
        Say('Cannot open ' + ExtractFileName(Name) + ': ' + E.Message, True);
      end;
    end;
end;

{ Follows the form. Without a change of the form the code is left as it is,
  since the user may be in the middle of a word. }
procedure TFormDesigner.SyncUnit(const AFormFile: String);
var
  Name, Xml: String;
begin
  Name:=ChangeFileExt(ExtractFileName(AFormFile), '');
  if AFormFile = '' then
    Name:=FDocument.Root['name'];
  if NOT PascalUnitName(Name) then
    Name:='Form1';
  Xml:=Name + #10 + FDocument.ToXml;
  if (Xml = FSyncedXml) AND ((FUnit.Text <> '') OR FUnit.Edited) then
    Exit;
  FUnit.Adapt(FDocument.Root, FSurface.ControlOf, Name, SameText(FDocument.Root['unit'], 'embed'));
  FSyncedXml:=Xml;
end;

procedure TFormDesigner.WriteForm(const AName: String);
var
  Files: TFormFiles;
  UnitFile, Logo: String;
  UnitBytes, XmlBytes, LogoBytes: TBytes;

  function UsesLogo(ANode: TFormNode): Boolean;
  var
    I: Integer;
  begin
    if SameText(ANode['icon'], 'logo.png') then
      Exit(True);
    for I:=0 to ANode.Count - 1 do
      if UsesLogo(ANode.Children[I]) then
        Exit(True);
    Result:=False;
  end;

begin
  Files:=TFormFiles.Create;
  try
    if FSample AND UsesLogo(FDocument.Root) then
    begin
      Logo:=ExtractFilePath(AName) + 'logo.png';
      LogoBytes:=TFile.ReadAllBytes(FImages.Folder + 'logo.png');
      if FileExists(Logo) AND NOT SameBytes(TFile.ReadAllBytes(Logo), LogoBytes) then
        raise EArgumentException.Create('A different logo.png already exists. Save in a new folder.');
      Files.Add(Logo, LogoBytes);
    end;
    UnitFile:=ChangeFileExt(AName, '.pas');
    if HasUnit then
    begin
      if FUnit.Edited AND (Trim(FUnit.Text) = '') then
        raise EArgumentException.Create('The Pascal unit is empty. Undo the deletion before saving.');
      FSyncedXml:='';
      SyncUnit(AName);
      if FUnit.Error <> '' then
        raise EArgumentException.Create(FUnit.Error);
      UnitBytes:=FUnit.SaveBytes;
      Files.Add(UnitFile, UnitBytes);
      if SameText(FDocument.Root['unit'], 'embed') then
        Files.Add(ChangeFileExt(AName, '.xml.res'), FormResource(FUnit.FormClass, FDocument.ToXml));
    end;
    XmlBytes:=FDocument.SaveBytes;
    Files.Add(AName, XmlBytes);
    Files.Commit;
    FDocument.Saved(XmlBytes);
    if HasUnit then
      FUnit.Saved(UnitFile, UnitBytes);
  finally
    Files.Free;
  end;
end;

{ Another editor, such as the Delphi IDE, may have saved the unit. }
procedure TFormDesigner.CheckDisk;
begin
  if (GetTickCount64 - FDiskTime < 1000) OR NOT HasUnit OR Assigned(FHost.Context.ModalControl) then
    Exit;
  FDiskTime:=GetTickCount64;
  try
    if FUnit.Edited OR NOT FUnit.DiskChanged then
      Exit;
    FUnit.Reload;
    FSyncedXml:='';
    Say('Reloaded ' + ExtractFileName(FUnit.FileName) + ', which was changed outside the designer');
  except
    { The other program may still be writing. Try again a second later. }
    on E: Exception do;
  end;
end;

{ Files below the folder of the form are stored relative to it. }
procedure TFormDesigner.UseImage(const AFileName: String);
var
  Name, Folder: String;
begin
  Name:=AFileName;
  Folder:=ExtractFilePath(FFileName);
  if (Folder <> '') AND StartsText(Folder, Name) then
    Delete(Name, 1, Length(Folder));
  CommitProperty(FEditProp, Name, False);
  if ExtractFileDrive(Name) <> '' then
    Say('The image has a full path. Save the form next to its images to keep the path short.');
end;

procedure TFormDesigner.PollFile;
var
  Path: String;
  Use: TFileUse;
begin
  FileLock.Enter;
  try
    if NOT FileReady then
      Exit;
    FileReady:=False;
    Path:=FileAnswer;
    Use:=FileUse;
  finally
    FileLock.Leave;
  end;
  if Use = fuOpen then
    OpenFile(Path)
  else
  if Use = fuImage then
    UseImage(Path)
  else
  begin
    if ExtractFileExt(Path) = '' then
      Path:=Path + '.xml';
    SaveFile(Path);
  end;
end;

procedure TFormDesigner.OpenFile(const AFileName: String; ASample: Boolean);
var
  Images: TFormImages;
begin
  Images:=TFormImages.Create(FRenderer);
  try
    Images.Folder:=ExtractFilePath(ExpandFileName(AFileName));
    FSurface.Loader.Images:=Images;
    try
      FDocument.LoadFromFile(AFileName);
    except
      FSurface.Loader.Images:=FImages;
      FSurface.Rebuild;
      raise;
    end;
    FImages.Free;
    FImages:=Images;
    Images:=nil;
    FRunLoader.Images:=FImages;
    FreeAndNil(FPreview);
    FSample:=ASample;
    if FSample then
      FFileName:=''
    else
      FFileName:=ExpandFileName(AFileName);
    FUnit.Clear;
    FSyncedXml:='';
    FCode.LoadText('');
    FShownCode:='';
    SetView(fvForm);
    if FSample then
      Say('Sample opened. Press F9 to preview or Ctrl+S to save a copy.')
    else
      Say('Opened ' + AFileName);
    OpenUnit;
  except
    on E: Exception do
    begin
      Images.Free;
      Say('Cannot open ' + ExtractFileName(AFileName) + ': ' + E.Message, True);
    end;
  end;
end;

procedure TFormDesigner.SaveFile(const AFileName: String; AOverwrite: Boolean);
var
  Name, UnitFile, Base, Changes: String;
begin
  Name:=ExpandFileName(AFileName);
  UnitFile:=ChangeFileExt(Name, '.pas');
  Base:=ChangeFileExt(ExtractFileName(Name), '');
  try
    if FSample AND (SameText(Name, SampleFile('Studio')) OR SameText(Name, SampleFile('Settings'))) then
      raise EArgumentException.Create('Choose a different file for your copy of the sample.');
    if MatchText(ExtractFileExt(Name), ['.pas', '.dpr', '.inc', '.res', '.exe', '.dll']) then
      raise EArgumentException.Create('Choose an .xml file for the form.');
    Changes:='';
    if NOT AOverwrite AND SameText(Name, FFileName) AND FDocument.DiskChanged(Name) then
      Changes:=ExtractFileName(Name);
    if HasUnit then
    begin
      if NOT SameText(ExtractFileExt(Name), '.xml') then
        raise EArgumentException.Create('The Pascal unit expects a form with the .xml extension.');
      if NOT PascalUnitName(Base) then
        raise EArgumentException.CreateFmt('the unit takes the name of the file, and "%s" is not a valid unit name', [Base]);
      if SameText(FDocument.Root['unit'], 'embed') AND NOT SameText(Name, FFileName) AND FileExists(Name + '.res') then
        raise EArgumentException.Create('The destination already contains a resource file. Choose a different name.');
      if FileExists(UnitFile) AND NOT SameText(UnitFile, FUnit.FileName) then
        raise EArgumentException.CreateFmt('%s belongs to something else. Choose another name.', [ExtractFileName(UnitFile)]);
      if FUnit.DiskChanged then
        if NOT FUnit.Edited then
          FUnit.Reload
        else if SameText(UnitFile, FUnit.FileName) then
        begin
          if Changes <> '' then
            Changes:=Changes + ' and ';
          Changes:=Changes + ExtractFileName(UnitFile);
        end;
    end;
    if NOT AOverwrite AND (Changes <> '') then
    begin
      FSaveName:=Name;
      FAfter:=adOverwrite;
      Ask('Files changed on disk', Changes + ' changed outside the designer. Overwrite those changes?', 'Overwrite');
      Exit;
    end;
    { A form nobody has named yet takes the name of its first file. }
    if (FFileName = '') AND (FDocument.Root['name'] = 'Form1') AND PascalName(Base) AND FDocument.NameAvailable(Base, FDocument.Root) then
    begin
      FDocument.BeginEdit;
      FDocument.Root['name']:=Base;
      Finish('Name form');
    end;
    WriteForm(Name);
    FFileName:=Name;
    FSample:=False;
    if FImages.Folder <> ExtractFilePath(Name) then
    begin
      FImages.Folder:=ExtractFilePath(Name);
      FSurface.Rebuild;
    end;
    if HasUnit then
      Say('Saved ' + ExtractFileName(Name) + ' and ' + ExtractFileName(UnitFile))
    else
      Say('Saved ' + Name);
  except
    on E: Exception do Say('Cannot save ' + ExtractFileName(Name) + ': ' + E.Message, True);
  end;
end;

{ Preview }

procedure TFormDesigner.StartRun;
var
  Bar: TGuiPanel;
  Text: TGuiLabel;
  Close: TGuiButton;
  Body: TGuiScrollBox;
  Form: TGuiControl;
  Stop: TGuiAction;
begin
  if Assigned(FHost.Context.ModalControl) OR Assigned(FRun) then
    Exit;
  FRun:=TGuiPanel.Create;
  FRun.StyleClass:='Window';
  FRun.FontName:='body';
  Bar:=TGuiPanel.Create;
  FRun.Add(Bar);
  Bar.Align:=gaTop;
  Bar.Bounds:=GuiRect(0, 0, 0, 40);
  Bar.Padding:=GuiBox(5);
  Close:=TGuiButton.Create;
  Bar.Add(Close);
  Close.Align:=gaRight;
  Close.Bounds:=GuiRect(0, 0, 120, 30);
  Close.Caption:='Back to design';
  Close.OnClick:=StopRun;
  Text:=TGuiLabel.Create;
  Bar.Add(Text);
  Text.Align:=gaClient;
  Text.Margin:=GuiBoxLTRB(8, 0, 8, 0);
  Text.Caption:='Preview, loaded from the exported XML. Press Esc to return.';
  Body:=TGuiScrollBox.Create;
  FRun.Add(Body);
  Body.Align:=gaClient;
  GuiApplyTheme(FRun, FTheme);
  Form:=FRunLoader.Load(FDocument.ToXml, Body);
  GuiApplyTheme(Form, FSurface.Theme);
  FRun.Bounds:=FHost.Context.Root.Bounds;
  FRun.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  if NOT FActions.TryGetValue('stop', Stop) then
  begin
    Stop:=TGuiAction.Create('stop', 'Back to design', Execute);
    Stop.SetShortcut(27, []);
    FActions.Add('stop', Stop);
  end;
  FHost.Context.ShowModal(FRun);
  FHost.Context.Shortcuts.RegisterAction(Stop, FRun);
end;

procedure TFormDesigner.OpenPreview;
var
  Title, Dialog: String;
begin
  FreeAndNil(FPreview);
  { The dialog being designed opens above its form. }
  Dialog:='';
  if FSurface.Scoped then
    Dialog:=FSurface.Base['name'];
  Title:=FDocument.Root.ValueDef('caption', FDocument.Root.ValueDef('name', 'Form'));
  try
    FPreview:=TFormPreview.Create(FDocument.ToXml, Title, FImages.Folder, FSurface.Theme, FFrame, FSearchBar, Dialog);
    if NOT FindCmdLineSwitch('self-test') then
      FPreview.Show;
  except
    on E: Exception do Say('Cannot show the preview: ' + E.Message, True);
  end;
end;

procedure TFormDesigner.StopRun(Sender: TGuiControl);
begin
  { The button that ends the preview is part of it. Free it after its event. }
  FRunEnds:=Assigned(FRun);
end;

{ Main loop }

procedure TFormDesigner.UpdateScale;
var
  Scale: Single;
  I: Integer;
  Viewport: TSDL_Rect;
begin
  Scale:=SDL_GetWindowDisplayScale(FApp.Window);
  if Scale <= 0 then
    Scale:=1;
  if NOT SDL_SetRenderScale(FRenderer, Scale, Scale) then
    Exit;
  for I:=0 to FFonts.Count - 1 do
    FFonts[FFonts.Names[I]].RasterScale:=EnsureRange(Scale, 1, 4);
  if SDL_GetRenderViewport(FRenderer, @Viewport) then
    FHost.Resize(Viewport.w, Viewport.h);
end;

{ One kind of item is added at once. Several ask which. }
procedure TFormDesigner.ShowAdd;
var
  Adds: TArray<String>;
  ID: String;
  R: TGuiRect;
begin
  Adds:=nil;
  for ID IN QuickCommands do
    if StartsStr('add:', ID) then
      Adds:=Adds + [ID];
  if Length(Adds) = 1 then
    RunCommand(Adds[0])
  else
  if Length(Adds) > 1 then
  begin
    R:=FQuick.AbsoluteBounds;
    if Assigned(FSurface.ControlOf(FDocument.Selected[0])) then
      R:=FSurface.RectOf(FDocument.Selected[0]);
    FAddMenu.PopupAt(GuiPoint(R.Left + 8, R.Top + 20));
  end;
end;

procedure TFormDesigner.Tick;
begin
  PollFile;
  FitPanes;
  CheckDisk;
  if FPreviewWanted then
  begin
    FPreviewWanted:=False;
    OpenPreview;
  end;
  if Assigned(FPreview) AND FPreview.Closed then
    FreeAndNil(FPreview);
  if FRunEnds then
  begin
    FRunEnds:=False;
    FHost.Context.CloseModal(FRun);
    FHost.Context.Shortcuts.UnregisterAction(FActions['stop'], FRun);
    FreeAndNil(FRun);
    FHost.Context.SetFocus(FSurface);
  end;
  FInspector.CommitPending(FHost.Context.FocusedControl);
  if FRefresh then
    RefreshAll;
  UpdateEditActions;
  if FEditWanted then
  begin
    FEditWanted:=False;
    OpenEditor;
  end;
  if FAddWanted then
  begin
    FAddWanted:=False;
    ShowAdd;
  end;
end;

procedure TFormDesigner.Render;
begin
  SDL_SetRenderDrawColor(FRenderer, FTheme.WindowBackground.R, FTheme.WindowBackground.G, FTheme.WindowBackground.B, 255);
  SDL_RenderClear(FRenderer);
  FApp.Render;
end;

procedure TFormDesigner.Pump;
var
  Event: TSDL_Event;
begin
  while NOT FApp.CloseRequested AND SDL_PollEvent(@Event) do
  begin
    if NOT Assigned(FPreview) OR NOT FPreview.ProcessEvent(Event) then
    begin
      if (Cardinal(Event.type_) = Cardinal(SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED)) AND
        (Event.window.windowID = SDL_GetWindowID(FApp.Window)) then
        UpdateScale;
      FApp.ProcessEvent(Event);
    end;
    { The tree and the inspector follow each change before the next event arrives. }
    Tick;
  end;
end;

procedure TFormDesigner.Run;
var
  Temporary: Boolean;
begin
  if FindCmdLineSwitch('self-test') then
  begin
    FTestFolder:=SysUtils.GetEnvironmentVariable('PSG_DESIGNER_TEST_OUTPUT');
    Temporary:=FTestFolder = '';
    if Temporary then
    begin
      FTestFolder:=TPath.Combine(TPath.GetTempPath, 'PSG-' + TPath.GetRandomFileName);
      if NOT CreateDir(FTestFolder) then
        RaiseLastOSError;
    end;
    FTestFolder:=IncludeTrailingPathDelimiter(FTestFolder);
    DesignerLog('Test output ' + FTestFolder);
    try
      SelfTest;
    finally
      if Temporary then
        TDirectory.Delete(FTestFolder, True);
    end;
    Exit;
  end;
  Render;
  SDL_RenderPresent(FRenderer);
  if NOT SDL_ShowWindow(FApp.Window) then
    raise Exception.Create(String(SDL_GetError));
  while NOT FApp.CloseRequested do
  begin
    Pump;
    Tick;
    Render;
    SDL_RenderPresent(FRenderer);
    if Assigned(FPreview) then
    begin
      FPreview.Render;
      FPreview.Present;
    end;
    SDL_Delay(12);
  end;
end;

{$I FormDesigner.SelfTest.inc}

initialization
  FileLock:=TCriticalSection.Create;

end.
