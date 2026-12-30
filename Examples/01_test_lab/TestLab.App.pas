unit TestLab.App;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, SDL3,
  PasSDL3.GUI.Video.SDL3,
  PasSDL3.GUI.Types, PasSDL3.GUI.Context, PasSDL3.GUI.Diagnostics, PasSDL3.GUI.Controls, PasSDL3.GUI.Builder,
  PasSDL3.GUI.Host.SDL3, PasSDL3.GUI.Controls.Images,
  PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF, PasSDL3.GUI.Resources,
  PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Clipboard.SDL3, TestLab.Mixer, TestLab.Timeline, TestLab.Designer, TestLab.Displays, TestLab.Gallery, TestLab.Curves,
  TestLab.Nodes, TestLab.Desktop, TestLab.Editors, TestLab.Creative, TestLab.Chat, TestLab.Transform, TestLab.Docking, TestLab.DevTools, TestLab.Plots,
  TestLab.Console, TestLab.Textures, TestLab.Prompts, TestLab.Feedback, TestLab.Ribbon, TestLab.VectorAnimation, TestLab.Game;

const
  LAB_PAGE_COUNT = 33;

type
  TLabControlClass = class of TGuiControl;
  TTestLab = class
  private
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FHost: TGuiSDL3Host;
    FFonts: TGuiSDLTTFFontCollection;
    FResources: TGuiResourceCatalog;
    FAtlas, FSceneAtlas, FStills, FTriggerIcons: PSDL_Texture;
    FGallery: TTestLabGallery;
    FDesignerDemo: TTestLabDesigner;
    FTransform: TTransformDemo;
    FFeedback: TFeedbackDemo;
    FTextureDemo: TTextureDemo;
    FConsoleDemo: TConsoleDemo;
    FPlots: TPlotDemo;
    FVectorDemo: TVectorDemo;
    FAxes: TAxisDemo;
    FWorkspace: TWorkspaceDemo;
    FInspectorDemo: TInspectorDemo;
    FMetadata, FAudio: TGuiExpander;
    FAudioFormat: TGuiComboBox;
    FTagChoice: TGuiSegmentedButton;
    FClipColor: TGuiColorPicker;
    FRotationEdit: TGuiNumericEdit;
    FRotationSlider: TGuiSlider;
    FReorderList: TGuiListBox;
    FActionCombo, FColumnCombo: TGuiComboBox;
    FShowComboIcon: TGuiCheckBox;
    FGameDemo: TGameDemo;
    FPages: array[0..LAB_PAGE_COUNT - 1] of TGuiScrollBox;
    FManual: array[0..LAB_PAGE_COUNT - 1] of String;
    FNavigation: TGuiListBox;
    FInstructions, FLog, FResults, FNotes: TGuiMemo;
    FStatus: TGuiStatusBar;
    FFrameTiming, FFrameCounts, FFrameResources: TGuiLabel;
    FThemeSelect, FFontSelect: TGuiComboBox;
    FEdit, FEmojiTarget, FLimitedEdit, FPasswordEdit, FReadOnlyEdit: TGuiEdit;
    FNotices: TGuiNotificationCenter;
    FRetryID: UInt64;
    FEmojiPicker: TGuiEmojiPicker;
    FEmojiStatus: TGuiLabel;
    FMemo: TGuiMemo;
    FTable: TGuiListView;
    FSlider: TGuiSlider;
    FRangeSlider: TGuiRangeSlider;
    FSpinEditor: TGuiSpinEdit;
    FEditableCombo: TGuiComboBox;
    FActivity: TGuiActivityIndicator;
    FMixer: TTestLabMixer;
    FGridDemo: TTestLabGrid;
    FCommandDemo: TTestLabCommands;
    FFileDemo: TTestLabFiles;
    FPickers: TTestLabPickers;
    FMarkdown: TTestLabMarkdown;
    FDocs: TTestLabDocuments;
    FAnimation: TTestLabAnimation;
    FAudioDemo: TTestLabAudio;
    FGrading: TTestLabGrading;
    FChatDemo: TTestLabChat;
    FMatrixDemo: TTestLabMatrix;
    FNodes: TTestLabNodes;
    FCurves: TTestLabCurves;
    FTimelineDemo: TTestLabTimeline;
    FLabPages: TGuiPageControl;
    FPageIndicator: TGuiPageIndicator;
    FActivitySwitch: TGuiToggleSwitch;
    FProgress: TGuiProgressBar;
    FDial: TGuiDialGauge;
    FWallCPU, FWallRAM: TGuiDialGauge;
    FWallCPUText, FWallRAMText: TGuiLabel;
    FWallBank: TGuiMeterBank;
    FScope: TGuiScope;
    FDynamic: TGuiGridPanel;
    FBuilder: TGuiBuilder;
    FCount: TGuiSpinEdit;
    FStateTarget: TGuiPanel;
    FXmlParent: TGuiPanel;
    FLabMenu: TGuiMenuBar;
    FToolWorkspace: TGuiPanel;
    FToolWindow: TGuiToolWindow;
    FDesktopDialogs: TGuiCheckBox;
    FJob: TGuiProgressDialog;
    FJobStart: UInt64;
    function OpenPrompt(AKind: Integer): TGuiDialog;
  private
    FLabPopup: TGuiPopupMenu;
    FReport, FCoverage: TStringList;
    FClosedDialogs: TList;
    FCurrentPage, FPending, FPasses, FFailures: Integer;
    FFrames, FEvents: UInt64;
    FStarted, FLastStatus: UInt64;
    FAnimate, FRunning, FLogical, FQuiet: Boolean;
    FRenderMs: Double;
    function Place(AClass: TLabControlClass; AParent: TGuiControl; const AName: String;
      AX, AY, AWidth, AHeight: Single): TGuiControl;
    function LabelAt(AParent: TGuiControl; const ACaption: String; AX, AY: Single; AWidth: Single = 920): TGuiLabel;
    function ButtonAt(AParent: TGuiControl; const ACaption: String; AX, AY: Single; AAction: Integer = 0): TGuiButton;
    function MakePage(AIndex: Integer; const ATitle, AInstructions: String; AHeight: Single = 640): TGuiPanel;
    procedure Build;
    procedure BuildWallboard;
    procedure BuildButtons;
    procedure BuildText;
    procedure BuildLists;
    procedure ReorderConnectorChanged(Sender: TGuiControl);
    procedure ShowComboIconChanged(Sender: TGuiControl);
    procedure BuildRanges;
    procedure BuildLayout;
    procedure BuildMenus;
    procedure ScrollBarsChanged(Sender: TGuiControl);
    procedure ResizeToolWorkspace(Sender: TGuiControl);
    procedure ShowTools(Sender: TGuiControl);
    procedure DesktopToolsChanged(Sender: TGuiControl);
    procedure RetryExport(Sender: TGuiControl; AID: UInt64);
    procedure BuildDialogs;
    procedure BuildRendering;
    procedure BuildLifetime;
    procedure BuildChecks;
    procedure CreateAtlas;
    procedure CreateTriggerIcons;
    procedure TriggerCell(Sender: TGuiControl; ARow, AColumn: Integer; var ACell: TGuiComboCell);
    procedure CreateSceneAtlas;
    procedure Changed(Sender: TGuiControl);
    procedure SpinValueModified(Sender: TGuiControl);
    procedure AddComboItem(Sender: TGuiControl);
    procedure ComboAccepted(Sender: TGuiControl);
    procedure ComboTextChanged(Sender: TGuiControl);
    procedure ItemChecked(Sender: TGuiControl; AIndex: Integer);
    procedure RangeMoved(Sender: TGuiControl; AThumb: TGuiRangeThumb);
    procedure KnobWrapped(Sender: TGuiControl; ADirection: TGuiWrapDirection);
    procedure MenuCommand(Sender: TObject);
    procedure Action(Sender: TGuiControl);
    procedure PickEmoji(Sender: TGuiControl);
    procedure FocusChanged(Sender: TObject; OldControl, NewControl: TGuiControl);
    procedure DialogClosed(Sender: TGuiControl);
    procedure OpenStill(Sender: TGuiControl);
    procedure SelectPage(AIndex: Integer);
    function CurrentTheme: TGuiTheme;
    procedure ApplyTheme;
    procedure ExecuteAction(AAction: Integer);
    procedure ToggleDesktopDialog(Sender: TGuiControl);
    procedure OpenDialog(AModal, ANested: Boolean; AMode: TGuiDialogWindowMode = gdwmResizable);
    procedure CollectCoverage(AControl: TGuiControl);
    procedure RunChecks;
    procedure Check(ACondition: Boolean; const AMessage: String);
    procedure Log(const AText: String);
    procedure ExportReport(const AFileName: String);
    procedure Render;
    procedure Tick;
    function CommandValue(const AName: String): String;
  public
    constructor Create;
    destructor Destroy; override;
    function Run: Boolean;
  end;

implementation

uses
  PasSDL3.GUI.Text, PasSDL3.GUI.Input.SDL3, PasSDL3.GUI.Controls.Bars,
  TestLab.Inspector, TestLab.Workspace,
  {$IFNDEF FPC}
  PasSDL3.GUI.Loader.XML, PasSDL3.GUI.Bindings,
  {$ENDIF}
  TestLab.Checks;

type
  TCanvasSample = class(TGuiControl)
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas);
    override;
  end;

procedure SetBoundsWidth(AControl: TGuiControl; AValue: TGuiFloat);
var
  CurrentBounds: TGuiRect;
begin
  CurrentBounds:=AControl.Bounds;
  CurrentBounds.Width:=AValue;
  AControl.Bounds:=CurrentBounds;
end;

procedure SetBoundsHeight(AControl: TGuiControl; AValue: TGuiFloat);
var
  CurrentBounds: TGuiRect;
begin
  CurrentBounds:=AControl.Bounds;
  CurrentBounds.Height:=AValue;
  AControl.Bounds:=CurrentBounds;
end;

procedure SetBoundsPosition(AControl: TGuiControl; ALeft, ATop: TGuiFloat);
var
  CurrentBounds: TGuiRect;
begin
  CurrentBounds:=AControl.Bounds;
  CurrentBounds.Left:=ALeft;
  CurrentBounds.Top:=ATop;
  AControl.Bounds:=CurrentBounds;
end;

procedure SetStyleSurfaces(AControl: TGuiControl; const ADrawable: TGuiDrawable);
var
  CurrentStyle: TGuiStyle;
begin
  CurrentStyle:=AControl.Style;
  CurrentStyle.Background:=ADrawable;
  CurrentStyle.HoverBackground:=ADrawable;
  CurrentStyle.PressedBackground:=ADrawable;
  AControl.Style:=CurrentStyle;
end;

const
  PAGE_NAMES: array[0..LAB_PAGE_COUNT - 1] of String = (
    'Buttons & states', 'Text & editing', 'Lists & selection', 'Ranges & HUD',
    'Layout & scrolling', 'Tabs & menus', 'Dialogs & layers', 'Rendering & themes',
    'Lifetime & stress', 'Checks & reports', 'Studio inspector', 'VU meters & mixer', 'Timeline editor', 'Composition designer',
    'Segment displays', 'Thumbnail gallery', 'Curve editor', 'Node editor', 'Data grid', 'Commands & tags', 'File browser',
    'Date, time & fonts', 'Text & code', 'Keyframes', 'Waveform & pan', 'Colour & position', 'Chat & emoji', 'LED matrix', 'Desktop ribbon',
    'Vector animation', 'Markdown', 'Wallboard', 'Game');
  EXPECTED_CLASSES = 'TGuiControl,TGuiContainer,TGuiLayerControl,TGuiPanel,TGuiFrame,TGuiStackPanel,TGuiGridPanel,' +
    'TGuiScrollBox,TGuiLabel,TGuiLinkLabel,TGuiImage,TGuiIcon,TGuiValueLabel,TGuiEdit,TGuiMemo,TGuiListBox,TGuiImageListBox,TGuiThumbnailList,' +
    'TGuiTreeView,TGuiHeaderControl,TGuiListView,TGuiItemTemplate,TGuiButton,TGuiToggleButton,TGuiCheckBox,' +
    'TGuiRadioButton,TGuiGroupBox,TGuiExpander,TGuiSeparator,TGuiStatusBar,TGuiTransparentPanel,TGuiTransparentStackPanel,' +
    'TGuiDockSpace,TGuiDocumentTabs,TGuiDialog,TGuiModalOverlay,TGuiToolBar,TGuiCommandBar,TGuiSplitter,TGuiSlider,TGuiScrollBar,TGuiProgressBar,' +
    'TGuiDialGauge,TGuiVUMeter,TGuiScope,TGuiSpinEdit,TGuiNumericEdit,TGuiSearchEdit,TGuiEmojiPicker,TGuiComboBox,TGuiImageComboBox,' +
    'TGuiDropDownButton,TGuiTabControl,TGuiPage,TGuiPageControl,' +
    'TGuiMenuBar,TGuiPopupMenu,TGuiActivityIndicator,TGuiToggleSwitch,TGuiPageIndicator,TGuiSpeedButton,TGuiSegmentedButton,' +
    'TGuiTabButton,TGuiRadioGroup,TGuiRoundButton,TGuiKnob,TGuiCheckListBox,TGuiSwitchListBox,TGuiDelayButton,' +
    'TGuiColorPicker,TGuiPropertyInspector,TGuiRangeSlider,TGuiWheelPicker,TGuiTimeline,TGuiDesignerSurface,' +
    'TGuiVectorEdit,TGuiTransformEdit,TGuiAngleEdit,TGuiVectorAnimation,' +
    'TGuiPlot,TGuiHistogram,TGuiSparkline,TGuiMeterBank,' +
    'TGuiRadialMenu,TGuiInventoryGrid,TGuiCarousel,TGuiDialogueChoices,TGuiVirtualJoystick,' +
    'TGuiConsole,TGuiLogView,' +
    'TGuiTextureViewer,' +
    'TGuiMessageDialog,TGuiInputDialog,TGuiProgressDialog,' +
    'TGuiRichToolTip,TGuiStatusIndicator,' +
    'TGuiNotificationCenter,' +
    'TGuiTimecodeEdit,' +
    'TGuiCurveEditor,' +
    'TGuiNodeEditor,' +
    'TGuiDataGrid,' +
    'TGuiHotkeyEdit,' +
    'TGuiTagEdit,' +
    'TGuiBreadcrumb,' +
    'TGuiCommandPalette,' +
    'TGuiCalendar,' +
    'TGuiDatePicker,' +
    'TGuiTimePicker,' +
    'TGuiFontPicker,' +
    'TGuiCodeEditor,' +
    'TGuiRichText,TGuiMarkdown,TGuiChatBox,' +
    'TGuiKeyframeEditor,' +
    'TGuiWaveform,' +
    'TGuiXYPad,' +
    'TGuiPanControl,' +
    'TGuiColorWheel,' +
    'TGuiGradientEditor,' +
    'TGuiFileBrowser,' +
    'TGuiSegmentDisplay,TGuiLEDMatrix,TGuiToolButton,TGuiIconToolBar,TGuiToolWindow,' +
    'TGuiTitleBar,TGuiRibbon,TGuiRibbonGallery,TGuiRibbonGroup';

procedure TCanvasSample.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  I: Integer;
begin
  R:=AbsoluteBounds;
  ACanvas.FillRect(R, GuiColor(15, 22, 30));
  for I:=0 to 4 do
    ACanvas.DrawLine(GuiPoint(R.Left + 12, R.Top + 14 + I * 24), GuiPoint(R.Left + 175, R.Top + 34 + I * 24), I + 1,
      GuiColor(90 + I * 30, 190, 160));
  ACanvas.PushClipRect(GuiRect(R.Left + 210, R.Top + 16, 180, 112));
  try
    ACanvas.FillRect(GuiRect(R.Left + 190, R.Top, 230, 180), GuiColor(180, 80, 120, 180));
    ACanvas.PushClipRect(GuiRect(R.Left + 240, R.Top + 40, 100, 56));
    try
      ACanvas.FillRect(R, GuiColor(80, 190, 230, 210));
    finally
      ACanvas.PopClipRect;
    end;
  finally
    ACanvas.PopClipRect;
  end;
  ACanvas.DrawBorder(R, 2, GuiColor(130, 190, 220));
end;

constructor TTestLab.Create;
var
  HeadingFont: TGuiFontSpec;
begin
  inherited Create;
  FReport:=TStringList.Create;
  FCoverage:=TStringList.Create;
  FClosedDialogs:=TList.Create;
  FCoverage.Sorted:=True;
  FCoverage.Duplicates:=dupIgnore;
  FCurrentPage:=-1;
  FAnimate:=True;
  FStarted:=TThread.GetTickCount64;
  if NOT SDL_Init(SDL_INIT_VIDEO OR SDL_INIT_GAMEPAD) then
    raise Exception.Create(String(SDL_GetError));
  FWindow:=SDL_CreateWindow('PasSDL3-GUI Test Lab', 1280, 900, SDL_WINDOW_RESIZABLE);
  if NOT Assigned(FWindow) then raise Exception.Create(String(SDL_GetError));
  SDL_SetWindowMinimumSize(FWindow, 1000, 760);
  FRenderer:=GuiCreateSDLRenderer(FWindow, nil);
  if NOT Assigned(FRenderer) then raise Exception.Create(String(SDL_GetError));
  FHost:=TGuiSDL3Host.Create(FRenderer);
  FFonts:=TGuiSDLTTFFontCollection.Create;
  FFonts.AddFont(GuiFontSpec('body', GuiDefaultFontFile, 16));
  FFonts.AddFont(GuiFontSpec('inspector', GuiDefaultFontFile, GuiStudioTheme.Metrics.FontSize));
  HeadingFont:=GuiFontSpec('inspector-heading', GuiDefaultFontFile, GuiStudioTheme.Metrics.FontSize);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  FFonts.AddFont(GuiFontSpec('chat-body', GuiDefaultFontFile, 14));
  HeadingFont:=GuiFontSpec('chat-heading', GuiDefaultFontFile, 15);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  HeadingFont:=GuiFontSpec('lab-brand', GuiDefaultFontFile, 17);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  HeadingFont:=GuiFontSpec('lab-title', GuiDefaultFontFile, 21);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  HeadingFont:=GuiFontSpec('lab-caption', GuiDefaultFontFile, 12);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  FFonts.AddFont(GuiFontSpec('lab-output', GuiDefaultFontFile(True), 13));
  HeadingFont:=GuiFontSpec('timeline-time', GuiDefaultFontFile, 17);
  HeadingFont.Weight:=gfwSemiBold;
  FFonts.AddFont(HeadingFont);
  FFonts.AddFont(GuiFontSpec('large', GuiDefaultFontFile, 22));
  FFonts.AddFont(GuiFontSpec('emoji-grid', GuiDefaultFontFile, 28));
  FFonts.AddFont(GuiFontSpec('mono', GuiDefaultFontFile(True), 15));
  FHost.Canvas.Fonts:=FFonts;
  FResources:=TGuiResourceCatalog.Create;
  FFonts.AddFont(GuiFontSpec('scene-detail', GuiDefaultFontFile, 12));
  CreateAtlas;
  CreateTriggerIcons;
  FStills:=LoadTestLabStills(FRenderer, FResources);
  CreateSceneAtlas;
  FQuiet:=True;
  Build;
  ApplyTheme;
  FHost.Context.OnFocusChanged:=FocusChanged;
  if FindCmdLineSwitch('game') then SelectPage(32) else SelectPage(28);
  FQuiet:=False;
  Log('Ready. Choose a section and follow the manual checklist.');
end;

destructor TTestLab.Destroy;
begin
  FBuilder.Free;
  FHost.Free;
  FFonts.Free;
  FResources.Free;
  if Assigned(FAtlas) then SDL_DestroyTexture(FAtlas);
  if Assigned(FTriggerIcons) then SDL_DestroyTexture(FTriggerIcons);
  if Assigned(FSceneAtlas) then SDL_DestroyTexture(FSceneAtlas);
  if Assigned(FStills) then SDL_DestroyTexture(FStills);
  if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
  if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  SDL_Quit;
  FCoverage.Free;
  FClosedDialogs.Free;
  FReport.Free;
  inherited Destroy;
end;

function TTestLab.Place(AClass: TLabControlClass; AParent: TGuiControl; const AName: String;
  AX, AY, AWidth, AHeight: Single): TGuiControl;
begin
  Result:=AClass.Create;
  Result.Name:=AName;
  Result.Caption:=AName;
  Result.Bounds:=GuiRect(AX, AY, AWidth, AHeight);
  Result.OnClick:=Changed;
  AParent.Add(Result);
end;

function TTestLab.LabelAt(AParent: TGuiControl; const ACaption: String; AX, AY: Single; AWidth: Single): TGuiLabel;
begin
  Result:=TGuiLabel(Place(TGuiLabel, AParent, ACaption, AX, AY, AWidth, 26));
end;

function TTestLab.ButtonAt(AParent: TGuiControl; const ACaption: String; AX, AY: Single; AAction: Integer): TGuiButton;
begin
  Result:=TGuiButton(Place(TGuiButton, AParent, ACaption, AX, AY, 176, 34));
  Result.Tag:=AAction;
  if AAction <> 0 then Result.OnClick:=Action;
  Result.Hint:=ACaption + ' - observe the event log below';
end;

function TTestLab.MakePage(AIndex: Integer; const ATitle, AInstructions: String; AHeight: Single): TGuiPanel;
begin
  FPages[AIndex]:=TGuiScrollBox(Place(TGuiScrollBox, FHost.Context.Root, PAGE_NAMES[AIndex], 218, 82, 1046, 642));
  FPages[AIndex].Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  FPages[AIndex].Visible:=False;
  Result:=TGuiPanel(Place(TGuiTransparentPanel, FPages[AIndex], 'Content', 0, 0, 1008, AHeight));
  LabelAt(Result, ATitle, 20, 14).FontName:='lab-title';
  LabelAt(Result, AInstructions, 20, 44, 970).StyleClass:='Muted';
  FManual[AIndex]:='NOT RUN';
end;

procedure TTestLab.Build;
var
  I: Integer;
  Root: TGuiControl;
  B: TGuiButton;
  Inspector: TStudioInspector;
  H: TGuiControl;
  procedure SectionLabel(const AText: String; X, Y, W: Integer; ABottom: Boolean);
  var L: TGuiLabel;
  begin
    L:=LabelAt(Root, AText, X, Y, W);
    L.FontName:='lab-caption';
    L.StyleClass:='Muted';
    if ABottom then L.Anchors:=[ganLeft, ganBottom];
  end;
  procedure HeaderButton(const AText: String; X, W, AAction: Integer);
  begin
    B:=ButtonAt(Root, AText, X, 17, AAction);
    B.FontName:='inspector-heading';
    SetBoundsWidth(B, W);
    B.Anchors:=[ganRight, ganTop];
    if AAction = 1 then B.StyleClass:='Primary';
  end;
begin
  Root:=FHost.Context.Root;
  Root.StyleClass:='Window';
  H:=Place(TLabHeader, Root, 'Test Lab', 0, 0, 1280, 68);
  H.Anchors:=[ganLeft, ganRight, ganTop];
  H.Enabled:=False;
  FThemeSelect:=TGuiComboBox(Place(TGuiComboBox, Root, 'Theme', 224, 17, 114, 34));
  FThemeSelect.FontName:='inspector';
  FThemeSelect.Hint:='Interface theme';
  FThemeSelect.AddItem('Dark');
  FThemeSelect.AddItem('Reactor');
  FThemeSelect.AddItem('Studio');
  FThemeSelect.AddItem('Win11 Light');
  FThemeSelect.AddItem('Win11 Dark');
  FThemeSelect.AddItem('System');
  FThemeSelect.AddItem('Windows 95');
  FThemeSelect.AddItem('Wallboard');
  FThemeSelect.AddItem('Pixel');
  if FindCmdLineSwitch('pixel') OR FindCmdLineSwitch('game') then FThemeSelect.SelectedIndex:=8
  else if FindCmdLineSwitch('win95') then FThemeSelect.SelectedIndex:=6
  else FThemeSelect.SelectedIndex:=2;
  FThemeSelect.OnSelect:=Changed;
  FFontSelect:=TGuiComboBox(Place(TGuiComboBox, Root, 'Font', 346, 17, 136, 34));
  FFontSelect.FontName:='inspector';
  FFontSelect.Hint:='Default font';
  FFontSelect.AddItem('Theme default');
  FFontSelect.AddItem('body');
  FFontSelect.AddItem('mono');
  FFontSelect.AddItem('large');
  FFontSelect.OnSelect:=Changed;
  HeaderButton('Run all checks', 794, 118, 1);
  HeaderButton('Export report', 920, 116, 2);
  HeaderButton('Mark pass', 1052, 102, 3);
  HeaderButton('Mark fail', 1162, 102, 4);
  SectionLabel('SECTIONS', 21, 78, 140, False);
  SectionLabel(IntToStr(LAB_PAGE_COUNT), 178, 78, 28, False);
  FNavigation:=TGuiListBox(Place(TLabNavigation, Root, 'Sections', 16, 108, 188, 616));
  FNavigation.Anchors:=[ganLeft, ganTop, ganBottom];
  FNavigation.FontName:='inspector';
  for I:=0 to LAB_PAGE_COUNT - 1 do FNavigation.AddItem(PAGE_NAMES[I]);
  FNavigation.OnSelect:=Changed;
  SectionLabel('MANUAL CHECKLIST', 21, 731, 240, True);
  SectionLabel('EVENT LOG', 340, 731, 180, True);
  FInstructions:=TGuiMemo(Place(TGuiMemo, Root, 'Checklist', 16, 758, 304, 102));
  FInstructions.ReadOnly:=True;
  FInstructions.FontName:='inspector';
  FInstructions.Anchors:=[ganLeft, ganBottom];
  FLog:=TGuiMemo(Place(TGuiMemo, Root, 'Event log', 334, 758, 930, 102));
  FLog.ReadOnly:=True;
  FLog.FontName:='lab-output';
  FLog.Anchors:=[ganLeft, ganRight, ganBottom];
  FStatus:=TGuiStatusBar(Place(TGuiStatusBar, Root, 'Status', 0, 872, 1280, 28));
  FStatus.Anchors:=[ganLeft, ganRight, ganBottom];
  FStatus.FontName:='scene-detail';
  FStatus.Padding:=GuiBoxLTRB(18, 1, 24, 1);
  FStatus.Caption:='PasSDL3-GUI     /     Interactive control gallery';
  BuildButtons;
  BuildText;
  BuildLists;
  BuildRanges;
  BuildLayout;
  BuildMenus;
  BuildDialogs;
  BuildRendering;
  BuildLifetime;
  BuildChecks;
  Inspector:=TStudioInspector.Create;
  FMetadata:=Inspector.Metadata;
  FAudio:=Inspector.Audio;
  FAudioFormat:=Inspector.AudioFormat;
  FTagChoice:=Inspector.TagChoice;
  FTagChoice.OnChange:=Changed;
  FClipColor:=Inspector.ClipColor;
  FRotationEdit:=Inspector.RotationEdit;
  FRotationSlider:=Inspector.RotationSlider;
  MakePage(10, 'Studio / Inspector',
    'Drag values, Shift for fine steps, double-click to type. Scroll down to edit two layers with bindings and undo.', 1390).Add(Inspector);
  FTransform:=TTransformDemo.Create;
  Inspector.Parent.Add(FTransform);
  FTransform.RegisterShortcuts(FHost.Context);
  FAxes:=TAxisDemo.Create;
  Inspector.Parent.Add(FAxes);
  FMixer:=TTestLabMixer.Create;
  MakePage(11, 'VU meters / Mixer',
    'Drag the limiter from the top of a meter to set a ceiling for the simulated signal. No audio device required.', 610).Add(FMixer);
  FTimelineDemo:=TTestLabTimeline.CreateWithResources(FResources);
  MakePage(12, 'Timeline / Track editor',
    'SDL track editing inspired by AVDesigner. Move, trim, snap, scrub, zoom, and undo.', 610).Add(FTimelineDemo);
  FDesignerDemo:=TTestLabDesigner.CreateWithResources(FResources);
  MakePage(13, 'Designer / Composition',
    'Select a layer to edit its properties. Drag a number to adjust it or click its reset arrow.', 610).Add(FDesignerDemo);
  MakePage(14, 'Segment displays',
    'One control, four layouts. Numeric readouts, timecodes, and alphanumeric instrument panels.', 610).Add(TTestLabDisplays.Create);
  FGallery:=TTestLabGallery.CreateGallery(FResources);
  FGallery.Thumbnails.OnActivate:=OpenStill;
  MakePage(15, 'Thumbnail gallery',
    'Search by name within a collection, resize the previews, or double-click a still to open it.', 610).Add(FGallery);
  FCurves:=TTestLabCurves.Create;
  MakePage(16, 'Curve editor   /   Opacity',
    'Double-click to add a point. Drag points or their handles. Alt bypasses snapping. Select a point to change its outgoing segment.', 610).Add(FCurves);
  FNodes:=TTestLabNodes.Create;
  MakePage(17, 'Node editor   /   Audio routing',
    'Drag between matching sockets. Right-click a socket to disconnect it. Try routing Music bed to Aux through a new Gain node.', 610).Add(FNodes);
  FGridDemo:=TTestLabGrid.Create;
  MakePage(18, 'Data grid   /   Media bin',
    'Click a header to sort. Drag a divider to resize. Press F2 to edit, Enter to save or Escape to cancel.', 610).Add(FGridDemo);
  FCommandDemo:=TTestLabCommands.Create;
  MakePage(19, 'Commands & tags',
    'Assign an approval shortcut, add clip tags and navigate a project. Try searching the palette for green.', 1040).Add(FCommandDemo);
  FConsoleDemo:=TConsoleDemo.Create;
  FCommandDemo.Parent.Add(FConsoleDemo);
  FFileDemo:=TTestLabFiles.CreateBrowser(FRenderer);
  MakePage(20, 'File browser',
    'Explore a directory using the tree or breadcrumb. Switch views to compare previews and sortable file details.', 610).Add(FFileDemo);
  FPickers:=TTestLabPickers.CreatePickers(FFonts);
  MakePage(21, 'Date, time & fonts',
    'Choose two dates for a shoot, type an ISO range or press F4. Click a time segment and enter two digits.', 610).Add(FPickers);
  FDocs:=TTestLabDocuments.CreateDocuments(FResources);
  MakePage(22, 'Rich text & code',
    'Follow the cue link to the Pascal source. Select and copy the notes, fold blocks or edit the script.', 610).Add(FDocs);
  FAnimation:=TTestLabAnimation.Create;
  MakePage(23, 'Keyframes   /   Title animation',
    'Drag a diamond or curve point. Scrub either ruler, double-click a lane to add a key, or press 1, 2 or 3 for interpolation.', 610).Add(FAnimation);
  FAudioDemo:=TTestLabAudio.Create;
  MakePage(24, 'Waveform & pan',
    'Drag to select samples. Right-click to toggle a marker. Scroll to zoom, middle-drag to pan and scrub the ruler to seek.', 610).Add(FAudioDemo);
  FGrading:=TTestLabGrading.Create;
  MakePage(25, 'Colour & position',
    'Drag a stop or double-click to add one. Adjust the wheel and luminance slider. Try grid snapping on the XY pad.', 610).Add(FGrading);
  FChatDemo:=TTestLabChat.Create;
  MakePage(26, 'Chat & emoji',
    'Press Enter to send or Ctrl+C to copy a selected message. Scroll up and simulate a reply to see the unread count.',
    620).Add(FChatDemo);
  FMatrixDemo:=TTestLabMatrix.Create;
  MakePage(27, 'LED matrix',
    'Type a message or reduce the column count to start scrolling. Pick a colour and adjust the LEDs below.', 610).Add(FMatrixDemo);
  MakePage(28, 'Desktop ribbon',
    'Change the preview width, try Alt and H or switch modes. Caption buttons report their commands without changing the window.',
    610).Add(TTestLabRibbon.Create);
  FVectorDemo:=TVectorDemo.Create;
  MakePage(29, 'Vector animation',
    'Replay the entrance, switch palettes or jump to a frame. Only the light sweep repeats after the tiles settle.', 610).Add(FVectorDemo);
  FMarkdown:=TTestLabMarkdown.CreateMarkdown(FFonts, FResources);
  MakePage(30, 'Markdown',
    'Pick a heading to explore the syntax. Edit the source on the left or try the preview modes on the right.', 610).Add(FMarkdown);
  BuildWallboard;
  FGameDemo:=TGameDemo.Create;
  MakePage(32, 'Game  /  Ember Camp',
    'Drag items, cast a spell or talk to Mira. Use arrows to navigate and Enter to confirm.', 638).Add(FGameDemo);
end;

procedure TTestLab.BuildWallboard;
const Names: array[0..2] of String = ('Edge gateway', 'Standby node', 'Backup link');
      States: array[0..2] of TGuiIndicatorState = (gisReady, gisWarning, gisError);
var Page, Card: TGuiPanel;
    Plot: TGuiPlot;
    Bank: TGuiMeterBank;
    Status: TGuiStatusIndicator;
    CPU, RAM: TGuiDialGauge;
    ValueLabel: TGuiLabel;
    Samples, Send, Drops: array[0..100] of TGuiFloat;
    Bands: TGuiValueBands;
    I: Integer;
  function Tile(X, Y, W, H: Integer; const Title: String): TGuiPanel;
  begin
    Result:=TGuiPanel(Place(TGuiPanel, Page, '', X, Y, W, H));
    LabelAt(Result, Title, 16, 11, W - 32).FontName:='lab-brand';
  end;
begin
  Page:=MakePage(31, 'Wallboard',
    'Hover over a sample, ring or meter segment. Change the load to see the readings ease into place.', 610);
  ButtonAt(Page, 'Change load', 812, 12, 33);
  for I:=0 to 100 do
  begin
    Samples[I]:=9 + 1.5 * Sin(I * 2.6) + 2 * Sin(I * 0.6) + 12 * Power(Max(0, Sin(I * 0.12)), 8);
    Send[I]:=3 + Sin(I * 0.75) + 5 * Power(Max(0, Sin(I * 0.15)), 6);
    Drops[I]:=Round(7 * Power(Max(0, Sin(I * 0.16)), 30));
  end;
  Card:=Tile(18, 82, 728, 207, 'WAN    /    5 min');
  LabelAt(Card, Format('RX   %.1f Mbit/s      TX   %.1f Mbit/s', [Samples[100], Send[100]]), 256, 12, 453).TextHorizontalAlign:=ghtaRight;
  Plot:=TGuiSparkline(Place(TGuiSparkline, Card, 'WAN', 15, 46, 698, 144));
  Plot.GridRows:=4;
  Plot.GridColumns:=12;
  Plot.ShowDataHints:=True;
  Plot.ValueSuffix:=' Mbit/s';
  Plot.SampleIntervalSeconds:=3;
  Plot.SetRange(0, 25);
  Plot.AddSeries('Receive', GuiColor(67, 206, 232));
  Plot.AddSeries('Send', GuiColor(147, 146, 243));
  Plot.SetSeriesStyle(0, 72, False, 1);
  Plot.SetSeriesStyle(1, 36, True, 1);
  Plot.SetSeriesBands(0, GuiValueBands(8, 16, 22, GuiColor(67, 206, 232), GuiColor(130, 225, 237), GuiColor(237, 183, 93), GuiColor(239, 121, 116)));
  Plot.SetSamples(Samples);
  Plot.SetSamples(Send, 1);
  Card:=Tile(18, 301, 552, 210, 'Logical CPUs');
  Bank:=TGuiMeterBank(Place(TGuiMeterBank, Card, 'Processors', 15, 48, 522, 145));
  FWallBank:=Bank;
  Bank.TransitionMs:=480;
  Bank.ShowDataHints:=True;
  Bank.Caption:='CPU';
  Bank.FontName:='lab-output';
  Bands:=GuiValueBands(30, 65, 85, GuiColor(98, 174, 255), GuiColor(150, 202, 255), GuiColor(237, 183, 93), GuiColor(239, 121, 116));
  Bank.Bands:=Bands;
  Bank.SetValues([32, 11, 42, 67, 30, 94, 15, 14, 41, 23, 35, 20]);
  Card:=Tile(758, 82, 232, 207, 'SVR0');
  RAM:=TGuiDialGauge(Place(TGuiDialGauge, Card, 'Memory', 37, 39, 158, 158));
  FWallRAM:=RAM;
  RAM.TransitionMs:=480;
  RAM.ShowDataHints:=True;
  RAM.ValueSuffix:='%';
  RAM.StartAngle:=225;
  RAM.EndAngle:=-45;
  RAM.ShowValue:=False;
  RAM.ShowText:=False;
  RAM.TickCount:=33;
  RAM.RingWidth:=4.8;
  RAM.FillColor:=GuiColor(187, 145, 239);
  RAM.Value:=64;
  FWallRAMText:=LabelAt(Card, FormatFloat('"RAM "0"%"', RAM.Value), 100, 11, 116);
  FWallRAMText.TextHorizontalAlign:=ghtaRight;
  CPU:=TGuiDialGauge(Place(TGuiDialGauge, Card, 'Processor', 60, 62, 112, 112));
  FWallCPU:=CPU;
  CPU.TransitionMs:=480;
  CPU.ShowDataHints:=True;
  CPU.ValueSuffix:='%';
  CPU.StartAngle:=225;
  CPU.EndAngle:=-45;
  CPU.ShowValue:=False;
  CPU.ShowText:=False;
  CPU.TickCount:=0;
  CPU.RingWidth:=8.4;
  CPU.Bands:=Bands;
  CPU.Value:=38;
  ValueLabel:=LabelAt(Card, FormatFloat('0"%"', CPU.Value), 65, 98, 102);
  FWallCPUText:=ValueLabel;
  ValueLabel.FontName:='lab-title';
  ValueLabel.TextHorizontalAlign:=ghtaCenter;
  LabelAt(Card, 'CPU', 65, 127, 102).TextHorizontalAlign:=ghtaCenter;
  Card:=Tile(582, 301, 408, 210, 'Dropped frames');
  Plot:=TGuiHistogram(Place(TGuiHistogram, Card, 'Drops', 15, 48, 378, 145));
  Plot.Compact:=True;
  Plot.GridRows:=2;
  Plot.ShowDataHints:=True;
  Plot.SampleIntervalSeconds:=3;
  Plot.SetRange(0, 8);
  Plot.SetSamples(Drops);
  Plot.SetSeriesBands(0, GuiValueBands(1, 3, 6, GuiColor(157, 168, 176), GuiColor(222, 182, 117), GuiColor(237, 183, 93), GuiColor(239, 121, 116)));
  Card:=Tile(18, 523, 972, 59, 'Availability');
  for I:=0 to 2 do
  begin
    Status:=TGuiStatusIndicator(Place(TGuiStatusIndicator, Card, Names[I], 213 + I * 257, 15, 225, 26));
    Status.State:=States[I];
    Status.Compact:=True;
  end;
end;

procedure TTestLab.BuildButtons;
const
  ICON_NAMES: array[0..3] of String = ('Icon left', 'Icon right', 'Icon above', 'Icon below');
var
  P: TGuiPanel;
  B: TGuiButton;
  R: TGuiRadioButton;
  Switch: TGuiToggleSwitch;
  CheckBox: TGuiCheckBox;
  Channels: TGuiSegmentedButton;
  DelayButton: TGuiDelayButton;
  I: Integer;
begin
  P:=MakePage(0, 'Buttons, state transitions, and activation', 'Mouse, Tab / Shift+Tab, Enter / Space. Disabled controls must never activate.', 1350);
  B:=ButtonAt(P, 'Primary action', 20, 100);
  B.StyleClass:='Primary';
  SetBoundsWidth(B, 224);
  B:=ButtonAt(P, 'Disabled button', 268, 100);
  SetBoundsWidth(B, 224);
  B.Enabled:=False;
  Place(TGuiToggleButton, P, 'Toggle', 516, 100, 224, 34);
  TGuiCheckBox(Place(TGuiCheckBox, P, 'Checkbox', 764, 100, 224, 34)).Checked:=True;
  CheckBox:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Mixed state', 764, 198, 224, 34));
  CheckBox.AllowGrayed:=True;
  CheckBox.State:=gcbGrayed;
  CheckBox.OnChange:=Changed;
  CheckBox.Hint:='Three-state cycle: unchecked, mixed, checked. Space or Enter changes state.';
  LabelAt(P, 'Single selection', 20, 160).FontName:='inspector-heading';
  for I:=0 to 2 do
  begin
    R:=TGuiRadioButton(Place(TGuiRadioButton, P, 'Option ' + IntToStr(I + 1), 20 + I * 248, 198, 224, 34));
    R.GroupName:='lab';
    R.Checked:=I = 0;
    R.OnChange:=Changed;
    R.Hint:='Arrow keys select the next option; Space/Enter keep it selected.';
  end;
  LabelAt(P, 'Icon placement', 20, 260).FontName:='inspector-heading';
  for I:=0 to 3 do
  begin
    B:=ButtonAt(P, ICON_NAMES[I], 20 + I * 248, 304);
    SetBoundsWidth(B, 224);
    SetBoundsHeight(B, 72);
    B.Icon:=FResources.ImageDrawable('atlas');
    B.IconSize:=GuiSize(20, 20);
    B.IconPlacement:=TGuiIconPlacement(I);
  end;
  Place(TGuiLinkLabel, P, 'Link label (logs only)', 20, 404, 310, 30);
  B:=TGuiButton(Place(TGuiRoundButton,P,'+',360,396,44,44));
  B.OnClick:=Action;
  B:=TGuiButton(Place(TGuiRoundButton,P,'Pill action',430,396,170,44));
  B.OnClick:=Action;
  B:=TGuiButton(Place(TGuiRoundButton,P,'',630,396,44,44));
  B.Icon:=GuiColorDrawable(GuiColor(90,200,160));
  B.OnClick:=Action;
  B.Hint:='Icon-only round button';
  B:=TGuiButton(Place(TGuiRoundButton,P,'Disabled',764,396,224,44));
  B.Enabled:=False;
  FStateTarget:=TGuiPanel(Place(TGuiPanel, P, 'State group', 20, 452, 720, 120));
  ButtonAt(FStateTarget, 'Child 1', 16, 24);
  ButtonAt(FStateTarget, 'Quiet action', 220, 24).StyleClass:='Quiet';
  Channels:=TGuiSegmentedButton(Place(TGuiSegmentedButton, FStateTarget, 'Channels', 16, 70, 384, 30));
  Channels.MultiSelect:=True;
  Channels.AddItem('Red');
  Channels.AddItem('Green');
  Channels.AddItem('Blue');
  Channels.AddItem('Alpha');
  Channels.Selected[0]:=True;
  Channels.Selected[2]:=True;
  Channels.ItemEnabled[3]:=False;
  Channels.Hint:='Use the arrows to move and Space to toggle each channel.';
  Channels.OnChange:=Changed;
  SetBoundsWidth(ButtonAt(P, 'Enable / disable group', 764, 456, 10), 224);
  SetBoundsWidth(ButtonAt(P, 'Show / hide group', 764, 502, 11), 224);
  LabelAt(P, 'Alignment checks: odd/even heights, capitals, and descenders', 20, 610);
  for I:=0 to 3 do
  begin
    B:=ButtonAt(P, 'HAMBURG 123', 20 + I * 220, 654);
    SetBoundsHeight(B, 28 + I);
    LabelAt(P, IntToStr(28 + I) + ' px', 20 + I * 220, 692, 176).StyleClass:='Muted';
  end;
  ButtonAt(P, 'Apply', 20, 744);
  B:=ButtonAt(P, String(UTF8Encode(UnicodeString(#$2699#$FE0F + ' Settings'))), 240, 744);
  B.Hint:=String(UTF8Encode(UnicodeString(#$2699#$FE0F + ' Open settings')));
  ButtonAt(P, 'gyp / H', 460, 744);
  ButtonAt(P, 'Tab to see focus', 680, 744);
  FActivitySwitch:=TGuiToggleSwitch(Place(TGuiToggleSwitch,P,'Background activity',20,840,280,38));
  FActivitySwitch.Checked:=True;
  FActivitySwitch.OnChange:=Changed;
  Switch:=TGuiToggleSwitch(Place(TGuiToggleSwitch,P,'Disabled switch',340,840,280,38));
  Switch.Checked:=True;
  Switch.Enabled:=False;
  Switch:=TGuiToggleSwitch(Place(TGuiToggleSwitch,P,'Switch off',660,840,260,38));
  Switch.OnChange:=Changed;
  LabelAt(P,'Drag the thumb or click the caption. Space toggles; Left/Right choose a state.',20,894);
  LabelAt(P,'Hold to confirm. Release early or Escape cancels; next press resets a confirmed button.',20,944);
  DelayButton:=TGuiDelayButton(Place(TGuiDelayButton,P,'Hold 1.5s to confirm',20,986,280,44));
  DelayButton.Delay:=1500;
  DelayButton.OnActivated:=Changed;
  DelayButton.Hint:='Hold mouse, Space or Enter until the progress strip fills. Activation logs once.';
  DelayButton:=TGuiDelayButton(Place(TGuiDelayButton,P,'Confirmed / click to reset',340,986,280,44));
  DelayButton.Checked:=True;
  DelayButton.OnActivated:=Changed;
  DelayButton:=TGuiDelayButton(Place(TGuiDelayButton,P,'Disabled confirmation',660,986,260,44));
  DelayButton.Enabled:=False;
  B:=ButtonAt(P,'Hold to repeat',20,1090);
  B.AutoRepeat:=True;
  B.RepeatDelay:=400;
  B.RepeatInterval:=150;
  B.Hint:='Hold mouse, Space, Enter or gamepad confirm; each repeat logs an activation.';
  B:=ButtonAt(P,'Hold for alternate action',260,1090);
  B.PressAndHoldInterval:=900;
  B.Bounds:=GuiRect(260,1090,260,34);
  B.OnPressAndHold:=Changed;
  B.Hint:='A 900 ms mouse hold logs the alternate action and consumes the release click.';
  FFeedback:=TFeedbackDemo.CreateDemo(FResources.ImageDrawable('Lighthouse'));
  P.Add(FFeedback);
end;

procedure TTestLab.BuildText;
var
  P: TGuiPanel;
  E: TGuiEdit;
  V: TGuiValueLabel;
  I: Integer;
begin
  P:=MakePage(1, 'Text & editing', 'Select text in the title or memo, then click an emoji. Right-click a favourite or press Space in the grid.', 830);
  FEdit:=TGuiEdit(Place(TGuiEdit, P, 'Editable text', 20, 104, 552, 36));
  FEdit.Text:=String(UTF8Encode(UnicodeString(#$D83C#$DFAE + ' Sub Count')));
  FEdit.OnChange:=Changed;
  FEdit.OnSubmit:=Changed;
  ButtonAt(P, 'Load Unicode', 20, 150, 20);
  for I:=0 to 2 do
  begin
    E:=TGuiEdit(Place(TGuiEdit, P, 'Edit variant ' + IntToStr(I), 20, 198 + I * 40, 552, 32));
    E.OnChange:=Changed;
    case I of
      0:
      begin
        FReadOnlyEdit:=E;
        E.Text:='Read-only: selection and copy are allowed';
        E.ReadOnly:=True;
      end;
      1:
      begin
        FPasswordEdit:=E;
        E.Text:='secret';
        E.PasswordChar:='*';
      end;
      2:
      begin
        FLimitedEdit:=E;
        E.MaxLength:=8;
        E.Placeholder:='Maximum 8 string units';
      end;
    end;
  end;
  SetBoundsWidth(ButtonAt(P, 'Undo', 206, 150, 21), 108);
  SetBoundsWidth(ButtonAt(P, 'Redo', 324, 150, 22), 108);
  SetBoundsWidth(ButtonAt(P, 'Select all', 442, 150, 23), 130);
  FMemo:=TGuiMemo(Place(TGuiMemo, P, 'Multiline editor', 20, 326, 552, 230));
  FMemo.WordWrap:=True;
  FMemo.Text:=FEdit.Text + #10 +
    'This is one long source line. Resize the window to reflow it, drag a selection across its visual rows, ' +
    'and try Home, End, Up and Down. Wrapping should never insert line breaks into the text you copy or undo.' + #10#10 +
    'Hard line breaks remain separate from wrapping. Ctrl+Home and Ctrl+End navigate the document; Shift extends selection.';
  FMemo.OnChange:=Changed;
  FEmojiTarget:=FEdit;
  FEmojiStatus:=LabelAt(P, 'Emoji   /   Insert into title', 592, 74, 390);
  FEmojiStatus.FontName:='inspector-heading';
  FEmojiPicker:=TGuiEmojiPicker.Create;
  FEmojiPicker.Name:='Emoji picker';
  FEmojiPicker.Bounds:=GuiRect(592, 104, 394, 452);
  FEmojiPicker.FontName:='inspector';
  FEmojiPicker.EmojiFontName:='emoji-grid';
  FEmojiPicker.OnPick:=PickEmoji;
  P.Add(FEmojiPicker);
  SetBoundsWidth(ButtonAt(P, 'Toggle memo wrapping', 650, 640, 24), 270);
  FMemo.Hint:='This multiline editor wraps at word boundaries. Hovering this long tooltip demonstrates the same layout helper, ' +
    'while the editor also maps selection, caret movement, scrolling, and undo back to the unchanged source text.';
  for I:=0 to 2 do
  begin
    LabelAt(P, 'Alignment sample', 20 + I * 300, 588, 270).TextHorizontalAlign:=TGuiHorizontalTextAlign(I);
  end;
  V:=TGuiValueLabel(Place(TGuiValueLabel, P, 'Value readout', 20, 640, 500, 42));
  V.ValueText:='42';
  V.UnitText:='units';
  LabelAt(P, 'Unicode input and grapheme-safe editing; native IME needs manual validation.', 20, 716);
  SetBoundsWidth(ButtonAt(P,'Simulate IME preview',20,758,27), 260);
  LabelAt(P,'Simulation only: Escape cancels. This is not a native IME test.',300,764,620);
end;

procedure TTestLab.ReorderConnectorChanged(Sender: TGuiControl);
begin
  FReorderList.ShowReorderConnector:=TGuiCheckBox(Sender).Checked;
end;

procedure TTestLab.ShowComboIconChanged(Sender: TGuiControl);
begin
  FColumnCombo.ShowSelectedIcon:=FShowComboIcon.Checked;
end;

procedure TTestLab.BuildLists;
var
  P: TGuiPanel;
  L: TGuiListBox;
  Connector: TGuiCheckBox;
  Radio: TGuiRadioGroup;
  Checks: TGuiCheckListBox;
  Switches: TGuiSwitchListBox;
  Wheel: TGuiWheelPicker;
  C: TGuiComboBox;
  D: TGuiDropDownButton;
  T: TGuiTreeView;
  V: TGuiListView;
  H: TGuiHeaderControl;
  Item: TGuiItemTemplate;
  I: Integer;
begin
  P:=MakePage(2, 'Lists, trees, headers, and popups',
    'Press F2 to rename a selected item. Enter saves, Escape cancels. Drag rows in the first list to reorder.', 1600);
  L:=TGuiListBox(Place(TGuiListBox, P, 'ListBox / 20 items', 20, 102, 270, 194));
  FReorderList:=L;
  L.Editable:=True;
  L.ReorderEnabled:=True;
  Connector:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Show drag connector', 20, 299, 270, 30));
  Connector.OnChange:=ReorderConnectorChanged;
  Connector.Checked:=True;
  L.Hint:='Drag a row to reorder. Hold near the top or bottom to scroll. Escape cancels.';
  L.OnSelect:=Changed;
  C:=TGuiComboBox(Place(TGuiComboBox, P, 'ComboBox / 20 items', 330, 104, 280, 36));
  C.OnSelect:=Changed;
  C.OnAccept:=ComboAccepted;
  C.DropDownCount:=6;
  FActionCombo:=C;
  C.ActionCaption:='+ New item';
  C.OnAction:=AddComboItem;
  C.Hint:='Type a label prefix to search; repeated letters cycle matches. ' +
    'F4 opens/closes, Enter accepts a popup preview, Escape cancels. Search resets after one second.';
  D:=TGuiDropDownButton(Place(TGuiDropDownButton, P, 'Dropdown / 20 items', 660, 104, 280, 36));
  D.OnSelect:=Changed;
  for I:=0 to 19 do
  begin
    if I = 3 then
    begin
      L.AddSeparator;
      C.AddSeparator;
      D.AddSeparator;
    end;
    L.AddItem('List item ' + IntToStr(I));
    C.AddItem('Combo item ' + IntToStr(I));
    D.AddItem('Action ' + IntToStr(I));
  end;
  L.SelectedIndex:=1;
  Place(TGuiComboBox, P, 'Empty combo', 330, 170, 280, 36);
  C:=TGuiComboBox(Place(TGuiComboBox, P, 'Single item combo', 660, 170, 280, 36));
  C.AddItem(String(UTF8Encode(UnicodeString(#$D83C#$DFAE + ' Gamepad'))));
  C:=TGuiComboBox(Place(TGuiComboBox, P, 'Trigger and category', 330, 228, 492, 36));
  FColumnCombo:=C;
  C.OnGetCell:=TriggerCell;
  C.DropDownCount:=8;
  C.AddColumn;
  C.AddColumn(114);
  C.AddRow(['Any chat message', 'Viewers']);
  C.AddRow(['A command is waiting', 'Viewers']);
  C.AddRow(['A viewer joins', 'Viewers']);
  C.AddRow(['A clip is created', 'Viewers']);
  C.AddRow(['Stream goes live', 'Stream']);
  C.AddRow(['Stream ends', 'Stream']);
  C.AddRow(['Title or category changes', 'Stream']);
  C.AddRow(['Recording starts', 'Studio']);
  C.AddRow(['Recording stops', 'Studio']);
  C.AddRow(['Active scene changes', 'Studio']);
  C.OnSelect:=Changed;
  C.Hint:='Choose a trigger by clicking either column. Type to search the first column.';
  FShowComboIcon:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Field icon', 836, 231, 126, 30));
  FShowComboIcon.Checked:=C.ShowSelectedIcon;
  FShowComboIcon.OnChange:=ShowComboIconChanged;
  FShowComboIcon.Hint:='Show the selected trigger icon in the field. The popup always shows both icon columns.';
  LabelAt(P, 'Headers: click to sort, drag dividers to resize. Ctrl/Shift selects rows.', 354, 292, 600);
  T:=TGuiTreeView(Place(TGuiTreeView, P, 'Tree', 20, 334, 300, 300));
  T.Editable:=True;
  T.OnSelect:=Changed;
  for I:=0 to 7 do
  begin
    T.AddNode('Branch ' + IntToStr(I));
    T.AddNode('Child A', 1);
    T.AddNode('Child B', 1);
    T.AddNode('Grandchild', 2);
  end;
  T.SelectedIndex:=1;
  V:=TGuiListView(Place(TGuiListView, P, 'Table / 100 rows', 354, 334, 580, 300));
  V.OnSelect:=Changed;
  FTable:=V;
  V.AddColumn('Name', 270);
  V.AddColumn('Count', 100);
  V.AddColumn('State', 160);
  V.MultiSelect:=True;
  V.Editable:=True;
  V.ColumnSortKind[1]:=gcskNumber;
  V.Hint:='Ctrl+A selects all; Shift+arrows extends selection; Ctrl+Space toggles. Alt+Left/Right chooses a header; Alt+Up/Down sorts it.';
  for I:=0 to 99 do V.AddRow(['Row ' + IntToStr(I), IntToStr(I * 3), 'Ready']);
  V.SelectedIndex:=1;
  H:=TGuiHeaderControl(Place(TGuiHeaderControl, P, 'Standalone header', 20, 668, 560, 34));
  H.AddColumn('Header A', 180);
  H.AddColumn('Header B', 180);
  H.AddColumn('Header C', 180);
  Item:=TGuiItemTemplate(Place(TGuiItemTemplate, P, 'Item template', 20, 738, 600, 72));
  Item.Title:='Selected inventory row';
  Item.Subtitle:='Icon / title / detail / swatch';
  Item.DetailText:='120';
  Item.Selected:=True;
  Item.ShowSwatch:=True;
  Item.SwatchColor:=GuiColor(220, 160, 80);
  Item.Icon:=FResources.ImageDrawable('atlas');
  Radio:=TGuiRadioGroup(Place(TGuiRadioGroup,P,'Radio options',650,668,284,142));
  Radio.Editable:=True;
  for I:=0 to 11 do Radio.AddItem('Delivery option '+IntToStr(I+1));
  Radio.ItemIndex:=1;
  Radio.OnChange:=Changed;
  Radio.Hint:='Full-row exclusive options; arrows, Home/End, PageUp/PageDown, and wheel.';
  Checks:=TGuiCheckListBox(Place(TGuiCheckListBox,P,'Checklist / mixed and disabled rows',20,866,440,190));
  Checks.Editable:=True;
  for I:=0 to 19 do Checks.AddItem('Feature '+IntToStr(I+1));
  Checks.Items[0]:='Enabled feature';
  Checks.Items[1]:='Partially enabled feature';
  Checks.Items[2]:='Locked feature (selectable, not toggleable)';
  Checks.Checked[0]:=True;
  Checks.State[1]:=gcbGrayed;
  Checks.Checked[2]:=True;
  Checks.ItemEnabled[2]:=False;
  Checks.AllowGrayed:=True;
  Checks.SelectedIndex:=1;
  Checks.OnSelect:=Changed;
  Checks.OnCheck:=ItemChecked;
  Checks.Hint:='Click a row or press Space/Enter to cycle its check state; arrows only select. Scroll to check more rows.';
  Switches:=TGuiSwitchListBox(Place(TGuiSwitchListBox,P,'Switch list / click or drag indicators',500,866,434,190));
  Switches.Editable:=True;
  for I:=0 to 19 do Switches.AddItem('Setting '+IntToStr(I+1));
  Switches.Items[0]:='Notifications';
  Switches.Items[1]:='Background updates';
  Switches.Items[2]:='Managed setting (locked)';
  Switches.Checked[0]:=True;
  Switches.Checked[2]:=True;
  Switches.ItemEnabled[2]:=False;
  Switches.SelectedIndex:=1;
  Switches.OnSelect:=Changed;
  Switches.OnCheck:=ItemChecked;
  Switches.Hint:='Click row or Space/Enter to toggle; drag a switch to preview and release to commit. Left/Right sets off/on; Escape cancels.';
  LabelAt(P,'Hours / wraps',20,1110,160);
  Wheel:=TGuiWheelPicker(Place(TGuiWheelPicker,P,'Hours',20,1150,160,190));
  for I:=0 to 23 do Wheel.AddItem(Format('%.2d',[I]));
  Wheel.ItemIndex:=12;
  Wheel.OnChange:=Changed;
  Wheel.Hint:='Drag and release to flick. Wheel/arrows select, Escape stops motion.';
  LabelAt(P,'Minutes / wraps',210,1110,160);
  Wheel:=TGuiWheelPicker(Place(TGuiWheelPicker,P,'Minutes',210,1150,160,190));
  for I:=0 to 59 do Wheel.AddItem(Format('%.2d',[I]));
  Wheel.ItemIndex:=30;
  Wheel.OnChange:=Changed;
  LabelAt(P,'Quality / no wrap',400,1110,180);
  Wheel:=TGuiWheelPicker(Place(TGuiWheelPicker,P,'Quality',400,1150,180,190));
  Wheel.VisibleItemCount:=3;
  Wheel.Items.Text:='Low'+#10+'Medium'+#10+'High';
  Wheel.ItemIndex:=1;
  Wheel.Wrap:=False;
  Wheel.OnChange:=Changed;
  LabelAt(P,'Empty wheel',620,1110,140);
  Place(TGuiWheelPicker,P,'Empty wheel',620,1150,140,190);
  LabelAt(P,'Disabled / single',800,1110,160);
  Wheel:=TGuiWheelPicker(Place(TGuiWheelPicker,P,'Disabled wheel',800,1150,140,190));
  Wheel.AddItem('Locked');
  Wheel.Enabled:=False;
  LabelAt(P,'Editable combo: type a label or a custom value, then Enter',20,1410,680);
  FEditableCombo:=TGuiComboBox(Place(TGuiComboBox,P,'Editable sizes',20,1450,360,38));
  FEditableCombo.Items.Text:='Small'+#10+'Medium'+#10+'Large';
  FEditableCombo.SelectedIndex:=1;
  FEditableCombo.Editable:=True;
  FEditableCombo.AutoComplete:=True;
  FEditableCombo.OnSelect:=Changed;
  FEditableCombo.OnChange:=ComboTextChanged;
  FEditableCombo.OnAccept:=ComboAccepted;
  FEditableCombo.Hint:='Type sm, me or la to complete a label. The suffix is selected for replacement; ' +
    'Enter accepts and Escape restores. Custom values are not inserted into Items.';
  C:=TGuiComboBox(Place(TGuiComboBox,P,'Empty editable combo',420,1450,360,38));
  C.Editable:=True;
  C.Placeholder:='Type a custom value';
  C.OnChange:=ComboTextChanged;
  C.OnAccept:=ComboAccepted;
end;

procedure TTestLab.BuildRanges;
var
  P: TGuiPanel;
  S: TGuiSlider;
  Range: TGuiRangeSlider;
  B: TGuiScrollBar;
  Spin: TGuiSpinEdit;
  Progress: TGuiProgressBar;
  Activity: TGuiActivityIndicator;
  Knob: TGuiKnob;
  I: Integer;
begin
  P:=MakePage(3, 'Ranges, instruments, and animation',
    'Drag beyond bounds, use arrow keys, and verify min/max clamping. The main slider drives the gauges.', 1710);
  FSlider:=TGuiSlider(Place(TGuiSlider, P, 'Main range', 20, 112, 560, 36));
  FSlider.MinValue:=0;
  FSlider.MaxValue:=100;
  FSlider.Value:=45;
  FSlider.OnChange:=Changed;
  S:=TGuiSlider(Place(TGuiSlider, P, 'Vertical range', 630, 100, 34, 220));
  S.Orientation:=goVertical;
  S.OnChange:=Changed;
  Spin:=TGuiSpinEdit(Place(TGuiSpinEdit, P, 'Spin / step 5', 710, 106, 200, 36));
  Spin.MinValue:=-20;
  Spin.MaxValue:=120;
  Spin.Increment:=5;
  Spin.OnChange:=Changed;
  B:=TGuiScrollBar(Place(TGuiScrollBar, P, 'Horizontal scrollbar', 20, 180, 560, 28));
  B.Orientation:=goHorizontal;
  B.PageSize:=20;
  B.OnChange:=Changed;
  B:=TGuiScrollBar(Place(TGuiScrollBar, P, 'Vertical scrollbar', 942, 100, 24, 220));
  B.Orientation:=goVertical;
  B.OnChange:=Changed;
  FProgress:=TGuiProgressBar(Place(TGuiProgressBar, P, 'Progress', 20, 250, 560, 36));
  FProgress.ShowText:=True;
  FProgress.Value:=45;
  FProgress.SegmentCount:=10;
  FProgress.ShowTicks:=True;
  FProgress.ShowThreshold:=True;
  FProgress.ThresholdValue:=70;
  Progress:=TGuiProgressBar(Place(TGuiProgressBar, P, 'Reverse vertical', 710, 164, 72, 154));
  Progress.Value:=65;
  Progress.Orientation:=goVertical;
  Progress.Reverse:=True;
  S:=TGuiSlider(Place(TGuiSlider, P, 'Zero range', 20, 314, 300, 32));
  S.MinValue:=0;
  S.MaxValue:=0;
  Progress:=TGuiProgressBar(Place(TGuiProgressBar,P,'Indeterminate progress',350,314,230,24));
  Progress.Marquee:=True;
  Progress.Hint:='Unknown progress: animated marquee, no percentage.';
  S:=TGuiSlider(Place(TGuiSlider,P,'Release-only step slider',20,354,560,28));
  S.StepSize:=10;
  S.SnapMode:=gsmSnapOnRelease;
  S.Live:=False;
  S.OnChange:=Changed;
  S.Hint:='Steps of 10 on release. Value stays unchanged during drag; Escape cancels.';
  FDial:=TGuiDialGauge(Place(TGuiDialGauge, P, 'Dial', 20, 386, 340, 248));
  FDial.Value:=45;
  FDial.ShowValue:=True;
  FScope:=TGuiScope(Place(TGuiScope, P, 'Scope', 402, 386, 320, 248));
  FScope.ShowSweep:=True;
  for I:=0 to 7 do FScope.AddMarker(Cos(I) * 0.7, Sin(I) * 0.7, GuiColor(100, 230, 170), 5, IntToStr(I));
  ButtonAt(P, 'Pause / resume sweep', 754, 406, 30);
  ButtonAt(P, 'Set minimum', 754, 458, 31);
  ButtonAt(P, 'Set maximum', 754, 510, 32);
  Knob:=TGuiKnob(Place(TGuiKnob,P,'Stepped knob',754,566,80,80));
  Knob.StepSize:=10;
  Knob.SnapMode:=gsmSnapAlways;
  Knob.OnChange:=Changed;
  Knob.Hint:='Circular knob, steps of 10; arrows and wheel also work.';
  Knob:=TGuiKnob(Place(TGuiKnob,P,'Wrapping knob',850,566,80,80));
  Knob.Wrap:=True;
  Knob.OnChange:=Changed;
  Knob.OnWrapped:=KnobWrapped;
  Knob.Hint:='Wrapping circular knob; cross the lower gap to wrap.';
  Knob:=TGuiKnob(Place(TGuiKnob,P,'Horizontal drag knob',754,730,80,80));
  Knob.InputMode:=gkiHorizontal;
  Knob.SetAngles(180,360);
  Knob.OnChange:=Changed;
  Knob.Hint:='Horizontal relative drag; custom upper semicircle.';
  Knob:=TGuiKnob(Place(TGuiKnob,P,'Vertical drag knob',850,730,80,80));
  Knob.InputMode:=gkiVertical;
  Knob.Live:=False;
  Knob.OnChange:=Changed;
  Knob.Hint:='Vertical relative drag; value commits on release.';
  FActivity:=TGuiActivityIndicator(Place(TGuiActivityIndicator,P,'Activity indicator',20,680,40,40));
  LabelAt(P,'Background activity (switch on Buttons page)',80,686,500);
  Activity:=TGuiActivityIndicator(Place(TGuiActivityIndicator,P,'Disabled activity indicator',620,680,40,40));
  Activity.Enabled:=False;
  LabelAt(P,'Disabled / static',680,686,220);
  LabelAt(P,'Range selection: Tab visits both handles; Space switches the active handle.',20,864,870);
  Range:=TGuiRangeSlider(Place(TGuiRangeSlider,P,'Live interval',20,910,550,40));
  FRangeSlider:=Range;
  LabelAt(P,'Live interval',20,886,550);
  Range.OnChange:=Changed;
  Range.OnMoved:=RangeMoved;
  Range.Hint:='Drag either handle; they cannot cross. Arrows, Home/End and wheel adjust the active endpoint.';
  Range:=TGuiRangeSlider(Place(TGuiRangeSlider,P,'Deferred interval / step 10',20,980,550,40));
  LabelAt(P,'Deferred interval / step 10',20,956,550);
  Range.Live:=False;
  Range.StepSize:=10;
  Range.SnapMode:=gsmSnapOnRelease;
  Range.OnChange:=Changed;
  Range.OnMoved:=RangeMoved;
  Range.Hint:='Continuous preview; values commit in steps of 10 on release. Escape cancels.';
  Range:=TGuiRangeSlider(Place(TGuiRangeSlider,P,'Disabled interval',20,1050,550,40));
  Range.Enabled:=False;
  LabelAt(P,'Disabled interval',20,1026,550);
  LabelAt(P,'Vertical',630,886,110);
  Range:=TGuiRangeSlider(Place(TGuiRangeSlider,P,'Vertical interval',650,910,40,180));
  Range.Orientation:=goVertical;
  Range.OnChange:=Changed;
  Range.OnMoved:=RangeMoved;
  Range:=TGuiRangeSlider(Place(TGuiRangeSlider,P,'Coincident endpoints',750,940,180,40));
  Range.SetValues(50,50);
  LabelAt(P,'Coincident endpoints',750,910,220);
  Range.OnChange:=Changed;
  Range.OnMoved:=RangeMoved;
  Range.Hint:='Overlapping handles: grab either side or use Tab to separate them.';
  LabelAt(P,'Type and Enter / Escape',20,1160,240);
  FSpinEditor:=TGuiSpinEdit(Place(TGuiSpinEdit,P,'Deferred numeric input',20,1200,220,38));
  FSpinEditor.MinValue:=-100;
  FSpinEditor.Value:=42;
  FSpinEditor.OnChange:=Changed;
  FSpinEditor.OnValueModified:=SpinValueModified;
  FSpinEditor.Hint:='Type a signed integer. Enter or focus loss commits; Escape restores. ' +
    'Hold either arrow to repeat after 400 ms; moving off the arrow cancels.';
  LabelAt(P,'Live numeric input',280,1160,220);
  Spin:=TGuiSpinEdit(Place(TGuiSpinEdit,P,'Live numeric input',280,1200,220,38));
  Spin.MinValue:=-100;
  Spin.Live:=True;
  Spin.Value:=25;
  Spin.OnChange:=Changed;
  Spin.OnValueModified:=SpinValueModified;
  LabelAt(P,'Single-click only',540,1160,180);
  Spin:=TGuiSpinEdit(Place(TGuiSpinEdit,P,'Stepping only',540,1200,180,38));
  Spin.Editable:=False;
  Spin.AutoRepeat:=False;
  Spin.Value:=50;
  Spin.OnChange:=Changed;
  Spin.OnValueModified:=SpinValueModified;
  Spin.Hint:='One step per click. Focus this field to step with the arrow keys or mouse wheel.';
  LabelAt(P,'Wrapping 0..9',760,1160,180);
  Spin:=TGuiSpinEdit(Place(TGuiSpinEdit,P,'Wrapping digits',760,1200,180,38));
  Spin.MaxValue:=9;
  Spin.Value:=9;
  Spin.Wrap:=True;
  Spin.OnChange:=Changed;
  Spin.OnValueModified:=SpinValueModified;
  Spin.RepeatDelay:=250;
  Spin.RepeatInterval:=150;
  FPlots:=TPlotDemo.Create;
  P.Add(FPlots);
  Spin.Hint:='Hold an arrow to wrap digits. Custom repeat: 250 ms delay, 150 ms interval.';
end;

procedure TTestLab.BuildLayout;
var
  P, Dock, Target: TGuiPanel;
  Stack: TGuiStackPanel;
  Grid: TGuiGridPanel;
  Scroll: TGuiScrollBox;
  Overlay: TGuiCheckBox;
  CompareMemo: TGuiMemo;
  CompareTree: TGuiTreeView;
  CompareList: TGuiListView;
  Frame: TGuiFrame;
  Splitter: TGuiSplitter;
  C: TGuiControl;
  I: Integer;
begin
  P:=MakePage(4, 'Layout, clipping, anchors, and scrolling',
    'Resize the window; scroll in both directions; drag the splitter; inspect docked child alignment.', 1320);
  Dock:=TGuiPanel(Place(TGuiPanel, P, 'Nested dock panel', 20, 108, 460, 250));
  Dock.Padding:=GuiBox(12);
  C:=Place(TGuiLabel, Dock, 'Top / margin', 0, 0, 100, 38);
  C.Align:=gaTop;
  C.Margin:=GuiBox(4);
  C:=Place(TGuiPanel, Dock, 'Left dock', 0, 0, 96, 40);
  C.Align:=gaLeft;
  LabelAt(C, 'Left', 8, 8, 80);
  C:=Place(TGuiButton, Dock, 'Client fill', 0, 0, 100, 30);
  C.Align:=gaClient;
  C.Margin:=GuiBox(6);
  Frame:=TGuiFrame(Place(TGuiFrame, P, 'Frame', 514, 108, 450, 250));
  Frame.Title:='Header + footer frame';
  Frame.ShowFooter:=True;
  ButtonAt(Frame, 'Anchored child', 220, 174).Anchors:=[ganRight, ganBottom];
  Stack:=TGuiStackPanel(Place(TGuiStackPanel, P, 'Vertical stack', 20, 394, 290, 140));
  Stack.Spacing:=8;
  Stack.AutoSizeToContent:=False;
  for I:=0 to 2 do ButtonAt(Stack, 'Stack ' + IntToStr(I), 0, 0);
  Grid:=TGuiGridPanel(Place(TGuiGridPanel, P, 'Grid', 352, 394, 600, 140));
  Grid.Columns:=3;
  Grid.CellWidth:=180;
  Grid.CellHeight:=48;
  Grid.ColumnSpacing:=8;
  Grid.RowSpacing:=8;
  for I:=0 to 5 do ButtonAt(Grid, 'Cell ' + IntToStr(I), 0, 0);
  Scroll:=TGuiScrollBox(Place(TGuiScrollBox, P, 'Both-axis scrolling', 20, 564, 460, 250));
  for I:=0 to 23 do ButtonAt(Scroll, 'Scrollable ' + IntToStr(I), 12 + (I MOD 4) * 200, 12 + (I DIV 4) * 70);
  Target:=TGuiPanel(Place(TGuiPanel, P, 'Splitter target', 516, 564, 200, 250));
  Target.MinWidth:=100;
  Target.MaxWidth:=390;
  LabelAt(Target, 'Drag the divider', 10, 10, 180);
  Splitter:=TGuiSplitter(Place(TGuiSplitter, P, 'Splitter', 722, 564, 12, 250));
  Splitter.Orientation:=goVertical;
  Splitter.TargetControl:=Target;
  Splitter.OnMoved:=Changed;
  Place(TGuiGroupBox, P, 'Group box', 20, 852, 230, 90);
  C:=Place(TGuiTransparentPanel, P, 'Transparent panel', 276, 852, 250, 90);
  LabelAt(C, 'Transparent panel', 8, 18, 230);
  Stack:=TGuiTransparentStackPanel(Place(TGuiTransparentStackPanel, P, 'Transparent stack', 560, 852, 400, 90));
  Stack.Orientation:=goHorizontal;
  Stack.AutoSizeToContent:=False;
  ButtonAt(Stack, 'A', 0, 0);
  ButtonAt(Stack, 'B', 0, 0);
  // Base classes have explicit samples as well as their derived controls.
  Place(TGuiContainer, P, 'Base container', 970, 100, 20, 20);
  C:=Place(TGuiControl, P, 'Base control', 970, 130, 20, 20);
  C.BackgroundColor:=GuiColor(200, 120, 80);
  LabelAt(P, 'Scrollbars share edge insets. The list view starts below its header.', 20, 980, 710);
  Overlay:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Overlay scrollbars', 740, 978, 216, 30));
  LabelAt(P, 'Scroll box', 20, 1020, 216);
  LabelAt(P, 'Memo', 260, 1020, 216);
  LabelAt(P, 'Tree view', 500, 1020, 216);
  LabelAt(P, 'List view', 740, 1020, 216);
  Scroll:=TGuiScrollBox(Place(TGuiScrollBox, P, 'Geometry scroll box', 20, 1060, 216, 210));
  CompareMemo:=TGuiMemo(Place(TGuiMemo, P, 'Geometry memo', 260, 1060, 216, 210));
  CompareMemo.ReadOnly:=True;
  CompareTree:=TGuiTreeView(Place(TGuiTreeView, P, 'Geometry tree', 500, 1060, 216, 210));
  CompareList:=TGuiListView(Place(TGuiListView, P, 'Geometry list', 740, 1060, 216, 210));
  CompareList.AddColumn('Rows', 176);
  Overlay.Checked:=True;
  Overlay.OnChange:=ScrollBarsChanged;
  ScrollBarsChanged(Overlay);
  for I:=0 to 19 do
  begin
    LabelAt(Scroll, 'Row ' + IntToStr(I), 8, 4 + I * 28, 208);
    CompareMemo.AddLine('Row ' + IntToStr(I));
    CompareTree.AddNode('Row ' + IntToStr(I));
    CompareList.AddRow(['Row ' + IntToStr(I)]);
  end;
  CompareTree.SelectedIndex:=2;
  CompareList.SelectedIndex:=2;
end;

procedure TTestLab.ScrollBarsChanged(Sender: TGuiControl);
begin
  Sender.Parent.ApplyOverlayScrollBars(TGuiCheckBox(Sender).Checked);
end;

procedure TTestLab.ResizeToolWorkspace(Sender: TGuiControl);
begin
  SetBoundsWidth(FToolWorkspace, TGuiSlider(Sender).Value);
end;

procedure TTestLab.DesktopToolsChanged(Sender: TGuiControl);
begin
  if TGuiCheckBox(Sender).Checked then FToolWindow.FloatScope:=gtfsDesktop
  else FToolWindow.FloatScope:=gtfsWorkspace;
end;

procedure TTestLab.ShowTools(Sender: TGuiControl);
begin
  FToolWindow.Visible:=True;
  FToolWindow.DockTo(gaTop);
end;

procedure TTestLab.BuildMenus;
var
  P: TGuiPanel;
  Pages: TGuiPageControl;
  Page: TGuiPage;
  Tabs: TGuiTabControl;
  Menu: TGuiMenuBar;
  RootMenu, SubMenu, Entry: TGuiMenuItem;
  Popup: TGuiPopupMenu;
  Toolbar: TGuiToolBar;
  Speed: TGuiSpeedButton;
  TabButton: TGuiTabButton;
  Sep: TGuiSeparator;
  Command: TGuiCommandBar;
  IconBar: TGuiIconToolBar;
  WorkspaceWidth: TGuiSlider;
  DesktopTools: TGuiCheckBox;
  I: Integer;
begin
  P:=MakePage(5, 'Pages, menus, and command bars', 'Alt+F / F10 opens menus; Ctrl+S logs Save. Right-click this page for context actions.', 1650);
  FWorkspace:=TWorkspaceDemo.Create;
  P.Add(FWorkspace);
  Menu:=TGuiMenuBar(Place(TGuiMenuBar, P, 'Menu bar', 20, 104, 930, 32));
  FLabMenu:=Menu;
  RootMenu:=Menu.AddMenu('&File');
  RootMenu.Add('&New document', MenuCommand);
  SubMenu:=RootMenu.Add('&Recent files');
  SubMenu.Add(String(UTF8Encode(UnicodeString(#$D83D#$DCC1 + ' Example project'))), MenuCommand);
  SubMenu.Add('Style test', MenuCommand);
  SubMenu:=SubMenu.Add('More examples');
  SubMenu.Add('Nested command', MenuCommand);
  RootMenu.AddSeparator;
  Entry:=RootMenu.Add('&Save', MenuCommand);
  Entry.ShortcutKey:=Ord('s');
  Entry.ShortcutModifiers:=[gemCtrl];
  RootMenu.Add('Unavailable command', MenuCommand).Enabled:=False;
  RootMenu:=Menu.AddMenu('&Edit');
  RootMenu.Add('Undo', MenuCommand);
  RootMenu.Add('Redo', MenuCommand);
  RootMenu:=Menu.AddMenu('&View');
  Entry:=RootMenu.Add('Show guides', MenuCommand);
  Entry.AutoCheck:=True;
  Entry.Checked:=True;
  RootMenu:=Menu.AddMenu('&Help');
  RootMenu.Add('&About this lab', MenuCommand);
  Menu.OnSelect:=Changed;
  Popup:=TGuiPopupMenu.Create;
  P.Add(Popup);
  P.PopupMenu:=Popup;
  FLabPopup:=Popup;
  Popup.Menu.Add('&Inspect selection', MenuCommand);
  Popup.Menu.Add('A longer command caption with automatic menu sizing', MenuCommand);
  Popup.Menu.AddSeparator;
  Entry:=Popup.Menu.Add('Show &guides', MenuCommand);
  Entry.AutoCheck:=True;
  Popup.Menu.Add('Unavailable', MenuCommand).Enabled:=False;
  Popup.Menu.Add('More actions').Add('Nested context command', MenuCommand);
  Toolbar:=TGuiToolBar(Place(TGuiToolBar, P, 'Toolbar', 20, 372, 930, 48));
  ButtonAt(Toolbar, 'New', 0, 0);
  ButtonAt(Toolbar, 'Save', 0, 0);
  ButtonAt(Toolbar, 'Inspect', 0, 0);
  Sep:=TGuiSeparator(Place(TGuiSeparator,Toolbar,'Toolbar separator',0,0,12,32));
  Sep.Orientation:=goVertical;
  Speed:=TGuiSpeedButton(Place(TGuiSpeedButton,Toolbar,'Grid',0,0,68,32));
  Speed.GroupIndex:=1;
  Speed.Down:=True;
  Speed.OnChange:=Changed;
  Speed:=TGuiSpeedButton(Place(TGuiSpeedButton,Toolbar,'List',0,0,68,32));
  Speed.GroupIndex:=1;
  Speed.OnChange:=Changed;
  Speed:=TGuiSpeedButton(Place(TGuiSpeedButton,Toolbar,'',0,0,32,32));
  Speed.Icon:=GuiColorDrawable(GuiColor(90,200,160));
  Speed.Checkable:=True;
  Speed.Hint:='Icon-only toggle';
  Speed.OnChange:=Changed;
  TGuiSearchEdit(Place(TGuiSearchEdit, Toolbar, 'Toolbar search', 0, 0, 150, 32)).OnSearch:=Changed;
  Tabs:=TGuiTabControl(Place(TGuiTabControl, P, 'Standalone tabs', 20, 442, 450, 38));
  for I:=0 to 3 do Tabs.AddTab('Tab ' + IntToStr(I + 1));
  Tabs.OnSelect:=Changed;
  Tabs.Items[1]:='Disabled';
  Tabs.TabEnabled[1]:=False;
  Tabs.MinTabWidth:=140;
  Tabs.Hint:='Drag/flick the strip, or use end arrows and the wheel. A click selects on release; keyboard selection reveals its tab.';
  for I:=0 to 2 do
  begin
    TabButton:=TGuiTabButton(Place(TGuiTabButton,P,'View '+IntToStr(I+1),500+I*150,442,150,38));
    TabButton.OnChange:=Changed;
    TabButton.Down:=I=0;
    TabButton.Enabled:=I<>2;
    if I=0 then TabButton.Icon:=GuiColorDrawable(GuiColor(90,200,160));
    TabButton.Hint:='Standalone icon-capable tab; arrow keys select peers.';
  end;
  Pages:=TGuiPageControl(Place(TGuiPageControl, P, 'Page control', 20, 502, 930, 224));
  Pages.OnSelect:=Changed;
  FLabPages:=Pages;
  for I:=0 to 2 do
  begin
    Page:=Pages.AddPage('Page ' + IntToStr(I + 1));
    LabelAt(Page, 'Only this page should accept focus.', 16, 14, 800);
    ButtonAt(Page, 'Page action ' + IntToStr(I + 1), 16, 62);
    TGuiEdit(Place(TGuiEdit, Page, 'Page edit ' + IntToStr(I + 1), 260, 62, 360, 36)).Placeholder:='Focusable text input';
  end;
  FPageIndicator:=TGuiPageIndicator(Place(TGuiPageIndicator,P,'Page indicator',20,728,260,28));
  FPageIndicator.Count:=Pages.PageCount;
  FPageIndicator.SelectedIndex:=Pages.SelectedIndex;
  FPageIndicator.Interactive:=True;
  FPageIndicator.OnSelect:=Changed;
  LabelAt(P,'Dots follow tabs; click or use arrows, Home/End and wheel.',320,728,620);
  Command:=TGuiCommandBar(Place(TGuiCommandBar, P, 'Command bar', 20, 762, 930, 48));
  Command.Title:='Commands';
  Command.ShowSectionSeparators:=True;
  ButtonAt(Command, 'Run', 0, 0);
  ButtonAt(Command, 'Stop', 0, 0);
  Place(TGuiSeparator, P, 'Separator', 20, 826, 930, 6);
  Place(TGuiStatusBar, P, 'Embedded status bar / resize grip', 20, 860, 930, 32);
  Tabs:=TGuiTabControl(Place(TGuiTabControl,P,'Bottom tabs',20,912,600,100));
  Tabs.TabPosition:=gtpBottom;
  Tabs.AutoSizeTabs:=True;
  Tabs.AddTab(String(UTF8Encode(UnicodeString(#$D83D#$DCCB + ' Overview'))));
  Tabs.AddTab('Details');
  Tabs.AddTab('Unavailable');
  Tabs.AddTab('Change history and revisions');
  Tabs.ItemWidths[1]:=160;
  Tabs.TabEnabled[2]:=False;
  Tabs.OnSelect:=Changed;
  LabelAt(Tabs,'Content-sized tabs; Details has an explicit 160-unit width.',12,12,560);

  LabelAt(P, 'Drag the grip outside the workspace to open a desktop palette. Drop its title bar on a workspace edge to dock.', 20, 148, 920);
  LabelAt(P, 'Workspace width', 20, 182, 140);
  WorkspaceWidth:=TGuiSlider(Place(TGuiSlider, P, 'Workspace width', 158, 182, 200, 30));
  WorkspaceWidth.MinValue:=70;
  WorkspaceWidth.MaxValue:=500;
  WorkspaceWidth.Value:=400;
  ButtonAt(P, 'Restore tools', 380, 178).OnClick:=ShowTools;
  FToolWorkspace:=TGuiPanel(Place(TGuiPanel, P, 'Tool workspace', 20, 220, 400, 136));
  WorkspaceWidth.OnChange:=ResizeToolWorkspace;
  FToolWindow:=TGuiToolWindow.Create;
  FToolWindow.Title:='Editing tools';
  FToolWindow.FloatScope:=gtfsDesktop;
  DesktopTools:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Allow desktop floating', 580, 178, 210, 32));
  DesktopTools.Checked:=True;
  DesktopTools.OnChange:=DesktopToolsChanged;
  FToolWindow.FloatingSize:=GuiSize(144, 60);
  FToolWindow.DockResizable:=True;
  FToolWindow.DockThickness:=42;
  FToolWindow.MinDockThickness:=38;
  FToolWorkspace.Add(FToolWindow);
  FToolWindow.DockTo(gaTop);
  IconBar:=TGuiIconToolBar.Create;
  IconBar.Align:=gaClient;
  FToolWindow.ClientPanel.Add(IconBar);
  Speed:=IconBar.AddTool('Move', gtgMove, 1);
  Speed.Down:=True;
  Speed.OnClick:=Changed;
  IconBar.AddTool('Crop', gtgCrop, 1).OnClick:=Changed;
  Speed:=IconBar.AddTool('Show grid', gtgGrid);
  Speed.Checkable:=True;
  Speed.OnClick:=Changed;
  IconBar.AddTool('Zoom in', gtgZoomIn).OnClick:=Changed;
  IconBar.AddTool('Zoom out', gtgZoomOut).OnClick:=Changed;
end;

procedure TTestLab.RetryExport(Sender: TGuiControl; AID: UInt64);
begin
  if AID <> FRetryID then Exit;
  FRetryID:=0;
  FNotices.Post('Export completed', gnkSuccess);
end;

procedure TTestLab.BuildDialogs;
var
  P: TGuiPanel;
  Dialog, Preview: TGuiDialog;
  Overlay: TGuiModalOverlay;
begin
  P:=MakePage(6, 'Dialogs, modal focus, and rendering layers',
    'Open a modal; verify background input is blocked; test Enter / Escape and nested modal closure.', 830);
  ButtonAt(P, 'Open modal', 20, 108, 40);
  ButtonAt(P, 'Nested modals', 236, 108, 41);
  ButtonAt(P, 'Open non-modal', 452, 108, 42);
  ButtonAt(P, 'Toggle debug layer', 668, 108, 43);
  FDesktopDialogs:=TGuiCheckBox(Place(TGuiCheckBox, P, 'Allow desktop dialogs', 20, 148, 212, 30));
  LabelAt(P, 'Open a window, then drag its title bar past the workspace edge.', 242, 151, 700);
  Dialog:=TGuiDialog(Place(TGuiDialog, P, 'Embedded dialog', 20, 190, 440, 250));
  Dialog.Title:='Non-modal preview';
  Dialog.MessageText:='Buttons log their result.';
  Dialog.AddButton('OK', True, gmrOk);
  Dialog.AddButton('Cancel', False, gmrCancel);
  Dialog.OnClose:=Changed;
  Preview:=TGuiDialog.Create;
  Preview.Bounds:=GuiRect(0, 0, 370, 190);
  Preview.Title:='Overlay preview';
  Preview.MessageText:='The surrounding region is dimmed.';
  Overlay:=TGuiModalOverlay.CreateWithDialog(Preview);
  Overlay.Bounds:=GuiRect(500, 190, 460, 250);
  P.Add(Overlay);
  LabelAt(P, 'Notifications', 20, 464, 390).FontName:='inspector-heading';
  ButtonAt(P, 'Timed notice', 20, 498, 48);
  ButtonAt(P, 'Persistent error', 210, 498, 49);
  LabelAt(P, 'Retry the export or dismiss with the close button.', 20, 542, 450);
  FNotices:=TGuiNotificationCenter.Create;
  FNotices.Bounds:=GuiRect(500, 466, 460, 110);
  FNotices.OnAction:=RetryExport;
  P.Add(FNotices);
  FRetryID:=FNotices.Post('Media export failed', gnkError, 0, 'Retry');
  LabelAt(P, 'Test pointer capture outside the window, app switching and gamepad hotplug.', 20, 660);
  ButtonAt(P, 'Open fixed window', 20, 612, 44);
  ButtonAt(P, 'Open movable window', 270, 612, 45);
  ButtonAt(P, 'Titleless window', 520, 612, 46);
  ButtonAt(P, 'Resize only', 770, 612, 47);
  LabelAt(P, 'Standard prompts use the desktop option above.', 20, 708, 760);
  ButtonAt(P, 'Information', 20, 748, 80);
  ButtonAt(P, 'Confirmation', 212, 748, 81);
  ButtonAt(P, 'Rename', 404, 748, 82);
  ButtonAt(P, 'Playback rate', 596, 748, 83);
  ButtonAt(P, 'Export progress', 788, 748, 84);
end;

procedure TTestLab.BuildRendering;
var
  P: TGuiPanel;
  Icon: TGuiIcon;
  B: TGuiButton;
  I: Integer;
begin
  P:=MakePage(7, 'Rendering, resources, fonts, and theme files',
    'Inspect clipping, alpha, lines, image fit, and text alignment under all three themes and each font.', 1280);
  if Assigned(FStills) then FTextureDemo:=TTextureDemo.CreateViewer(FHost.Canvas, FStills)
  else FTextureDemo:=TTextureDemo.CreateViewer(FHost.Canvas, FSceneAtlas);
  P.Add(FTextureDemo);
  TGuiImage(Place(TGuiImage, P, 'Image', 20, 108, 128, 100)).Texture:=FAtlas;
  for I:=0 to 2 do
  begin
    Icon:=TGuiIcon(Place(TGuiIcon, P, 'Fit ' + IntToStr(I), 220 + I * 220, 108, 180, 100));
    Icon.Drawable:=FResources.ImageDrawable('atlas');
    Icon.Fit:=TGuiImageFit(I);
    LabelAt(P, 'Fit mode ' + IntToStr(I), 220 + I * 220, 222, 180);
  end;
  B:=ButtonAt(P, 'Nine-slice skin', 20, 270);
  B.Name:='Nine-slice skin';
  SetBoundsWidth(B, 380);
  SetBoundsHeight(B, 72);
  Place(TCanvasSample, P, 'Canvas primitives', 450, 270, 470, 154);
  LabelAt(P, 'Nested clip rectangles must stay inside their borders.', 450, 438, 500);
  LabelAt(P, 'Body font: 0123456789 AaBbCc', 20, 476).FontName:='body';
  LabelAt(P, 'Monospace: 0123456789 AaBbCc', 20, 518).FontName:='mono';
  LabelAt(P, 'Large font: 0123456789 AaBbCc', 20, 560).FontName:='large';
  ButtonAt(P, 'Theme INI roundtrip', 20, 620, 50);
  ButtonAt(P, 'Clear font caches', 236, 620, 51);
  ButtonAt(P, 'Toggle logical size', 452, 620, 52);
  LabelAt(P, 'Logical presentation switches to a 1280 x 900 canvas. Resize to test letterboxing and hit testing.', 20, 678);
  LabelAt(P, 'PNG / image loading is not needed: this atlas is generated by SDL at startup.', 20, 720);
end;

procedure TTestLab.BuildLifetime;
var
  P: TGuiPanel;
  Scroll: TGuiScrollBox;
begin
  P:=MakePage(8, 'Dynamic ownership, focus, and stress',
    'Create / clear controls repeatedly, focus a generated item, then remove it. Inspect log and timing.', 1330);
  FInspectorDemo:=TInspectorDemo.CreateDemo(FHost, FResources);
  P.Add(FInspectorDemo);
  FCount:=TGuiSpinEdit(Place(TGuiSpinEdit, P, 'Generated count', 20, 104, 170, 36));
  FCount.MinValue:=1;
  FCount.MaxValue:=1000;
  FCount.Value:=100;
  FCount.Increment:=25;
  ButtonAt(P, 'Create controls', 220, 104, 60);
  ButtonAt(P, 'Clear controls', 436, 104, 61);
  ButtonAt(P, 'Focus then remove', 652, 104, 62);
  ButtonAt(P, 'Window 1000 x 760', 20, 160, 63);
  ButtonAt(P, 'Window 1280 x 900', 236, 160, 64);
  ButtonAt(P, 'Refresh panel', 452, 160, 65).Hint:='Change the count and refresh. The draft and toggle survive.';
  Scroll:=TGuiScrollBox(Place(TGuiScrollBox, P, 'Generated scroll area', 20, 226, 936, 300));
  FDynamic:=TGuiGridPanel(Place(TGuiGridPanel, Scroll, 'Generated grid', 0, 0, 900, 10));
  FBuilder:=TGuiBuilder.Create(FDynamic);
  FDynamic.Columns:=4;
  FDynamic.CellWidth:=210;
  FDynamic.CellHeight:=42;
  FDynamic.ColumnSpacing:=8;
  FDynamic.RowSpacing:=8;
  FFrameTiming:=LabelAt(P, 'Sampling frame times...', 20, 544, 970);
  FFrameCounts:=LabelAt(P, '', 20, 574, 970);
  FFrameResources:=LabelAt(P, '', 20, 604, 970);
  LabelAt(P, 'CPU timings include nested work. Memory estimates cover text and detached windows.', 20, 646).StyleClass:='Muted';
end;

procedure TTestLab.BuildChecks;
var
  P: TGuiPanel;
begin
  P:=MakePage(9, 'Automated checks and human observations',
    'Run checks, review PASS / FAIL output, and export the report. Manual sections start as NOT RUN.', 1260);
  ButtonAt(P, 'Run all checks', 20, 104, 1);
  ButtonAt(P, 'Export report', 236, 104, 2);
  ButtonAt(P, 'Load XML sample', 452, 104, 70);
  FResults:=TGuiMemo(Place(TGuiMemo, P, 'Check results', 20, 164, 936, 398));
  FResults.ReadOnly:=True;
  FResults.FontName:='mono';
  FXmlParent:=TGuiPanel(Place(TGuiPanel, P, 'XML sample area', 20, 594, 936, 220));
  LabelAt(P, 'XML is Delphi-only. Unsupported functionality is reported as SKIP, never as PASS.', 20, 846);
  LabelAt(P, 'Use -self-test for an unattended run; -report=path writes its report; -capture-dir=path saves page BMPs.', 20, 886);
  LabelAt(P, 'Manual notes (included in the report): OS, input method, controller, reproduction steps', 20, 950);
  FNotes:=TGuiMemo(Place(TGuiMemo, P, 'Manual notes', 20, 992, 936, 200));
end;

procedure TTestLab.CreateTriggerIcons;
const
  Glyphs: array[1..9] of TGuiToolGlyph = (gtgWaveform, gtgNew, gtgCut, gtgArrowUp, gtgArrowDown,
    gtgGrid, gtgTimeline, gtgSave, gtgCopy);
var
  OldTarget: PSDL_Texture;
  Canvas: TGuiCanvas;
  White: TGuiColor;
  I: Integer;
begin
  FTriggerIcons:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 176, 16);
  if NOT Assigned(FTriggerIcons) then raise Exception.Create(String(SDL_GetError));
  SDL_SetTextureBlendMode(FTriggerIcons, SDL_BLENDMODE_BLEND);
  OldTarget:=SDL_GetRenderTarget(FRenderer);
  if NOT SDL_SetRenderTarget(FRenderer, FTriggerIcons) then raise Exception.Create(String(SDL_GetError));
  try
    Canvas:=FHost.Canvas;
    White:=GuiColor(255, 255, 255);
    SDL_SetRenderDrawColor(FRenderer, 0, 0, 0, 0);
    SDL_RenderClear(FRenderer);
    Canvas.DrawRoundedBorder(GuiRect(1, 2, 14, 10), 2, 1, White);
    Canvas.DrawLine(GuiPoint(4, 12), GuiPoint(4, 14), 1, White);
    Canvas.DrawLine(GuiPoint(4, 14), GuiPoint(7, 11), 1, White);
    for I:=0 to 2 do Canvas.FillRect(GuiRect(4 + I * 3, 6, 2, 2), White);
    for I:=Low(Glyphs) to High(Glyphs) do
      GuiDrawToolGlyph(Canvas, Glyphs[I], GuiRect(I * 16, 0, 16, 16), White);
    Canvas.FillRoundedRect(GuiRect(160, 0, 16, 16), 8, White);
  finally
    SDL_SetRenderTarget(FRenderer, OldTarget);
  end;
end;

procedure TTestLab.TriggerCell(Sender: TGuiControl; ARow, AColumn: Integer; var ACell: TGuiComboCell);
var
  Category: String;
  Accent: TGuiColor;
begin
  Category:=FColumnCombo.CellText[ARow, 1];
  if Category = 'Viewers' then Accent:=GuiColor(169, 140, 255)
  else if Category = 'Stream' then Accent:=GuiColor(45, 196, 160)
  else Accent:=GuiColor(85, 165, 255);
  if AColumn = 0 then
  begin
    ACell.Icon:=GuiImageDrawable(FTriggerIcons, GuiRect(ARow * 16, 0, 16, 16));
    ACell.IconColor:=GuiMixColor(Accent, ACell.TextColor, 0.38);
    ACell.IconSpacing:=9;
  end else
  begin
    ACell.Icon:=GuiImageDrawable(FTriggerIcons, GuiRect(160, 0, 16, 16));
    ACell.IconSize:=GuiSize(8, 8);
    ACell.IconColor:=Accent;
    ACell.IconSpacing:=8;
    ACell.TextColor:=GuiMixColor(ACell.TextColor, Accent, 0.26);
  end;
end;

procedure TTestLab.CreateAtlas;
var
  OldTarget: PSDL_Texture;
  Rect: TSDL_FRect;
  I: Integer;
begin
  FAtlas:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, 64, 64);
  if NOT Assigned(FAtlas) then raise Exception.Create(String(SDL_GetError));
  OldTarget:=SDL_GetRenderTarget(FRenderer);
  if NOT SDL_SetRenderTarget(FRenderer, FAtlas) then raise Exception.Create(String(SDL_GetError));
  try
    SDL_SetRenderDrawColor(FRenderer, 45, 75, 98, 255);
    SDL_RenderClear(FRenderer);
    for I:=0 to 3 do
    begin
      SDL_SetRenderDrawColor(FRenderer, 80 + I * 40, 210 - I * 25, 160, 255);
      Rect.x:=8 + (I MOD 2) * 26;
      Rect.y:=8 + (I DIV 2) * 26;
      Rect.w:=22;
      Rect.h:=22;
      SDL_RenderFillRect(FRenderer, @Rect);
    end;
    SDL_SetRenderDrawColor(FRenderer, 160, 235, 215, 255);
    Rect.x:=0;
    Rect.y:=0;
    Rect.w:=64;
    Rect.h:=64;
    SDL_RenderRect(FRenderer, @Rect);
  finally
    SDL_SetRenderTarget(FRenderer, OldTarget);
  end;
  FResources.RegisterRegion('atlas', FAtlas, GuiRect(0, 0, 64, 64));
end;

procedure TTestLab.CreateSceneAtlas;
const
  WIDTH = 320;
  HEIGHT = 180;
var
  Canvas: TGuiCanvas;
  OldTarget: PSDL_Texture;
  OldFont, Caption: String;
  Wide, Detail: TGuiDrawable;
  I, Y: Integer;

  procedure DrawCamera(const AImage: TGuiDrawable; const ARect: TGuiRect);
  var Dest: TGuiRect;
  begin
    Dest:=GuiFitRect(GuiSize(AImage.SourceRect.Width, AImage.SourceRect.Height), ARect, gifCover);
    Canvas.PushClipRect(ARect);
    try
      Canvas.DrawDrawable(AImage, Dest);
    finally
      Canvas.PopClipRect;
    end;
  end;

begin
  Wide:=FResources.ImageDrawable('Alpenglow');
  Detail:=FResources.ImageDrawable('Window seat');
  if Wide.Kind = gdkNone then Wide:=GuiGradientDrawable(GuiColor(117, 165, 181), GuiColor(40, 88, 85));
  if Detail.Kind = gdkNone then Detail:=GuiGradientDrawable(GuiColor(147, 100, 79), GuiColor(44, 49, 74));
  FSceneAtlas:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, WIDTH, HEIGHT * 4);
  if NOT Assigned(FSceneAtlas) then raise Exception.Create(String(SDL_GetError));
  OldTarget:=SDL_GetRenderTarget(FRenderer);
  if NOT SDL_SetRenderTarget(FRenderer, FSceneAtlas) then raise Exception.Create(String(SDL_GetError));
  Canvas:=FHost.Canvas;
  OldFont:=Canvas.FontName;
  try
    Canvas.FontName:='inspector-heading';
    for I:=0 to 3 do
    begin
      Y:=I * HEIGHT;
      Canvas.FillRect(GuiRect(0, Y, WIDTH, HEIGHT), GuiColor(24, 25, 28));
      case I of
        0:
        begin
          DrawCamera(Wide, GuiRect(0, Y, WIDTH, HEIGHT));
          Canvas.FillRect(GuiRect(12, Y + 137, 182, 30), GuiColor(28, 38, 49));
          Canvas.DrawText('LIVE / FIELD CAMERA', GuiRect(19, Y + 137, 170, 30), GuiColor(240, 241, 245), ghtaLeft, gvtaCenter);
        end;
        1:
        begin
          DrawCamera(Wide, GuiRect(16, Y + 16, 180, 108));
          DrawCamera(Detail, GuiRect(205, Y + 16, 98, 108));
          Canvas.FillRect(GuiRect(16, Y + 132, 287, 32), GuiColor(38, 43, 51));
          Canvas.FillRect(GuiRect(16, Y + 132, 3, 32), GuiColor(233, 94, 68));
          Canvas.DrawText('STUDIO / COMPOSITION', GuiRect(26, Y + 132, 270, 32), GuiColor(243, 244, 250), ghtaLeft, gvtaCenter);
        end;
        2, 3:
        begin
          if I = 2 then Caption:='Starting soon' else Caption:='Thanks for watching';
          Canvas.FillRect(GuiRect(0, Y, WIDTH, HEIGHT), GuiColor(35, 38, 65));
          Canvas.FillRect(GuiRect(107, Y + 54, 106, 3), GuiColor(164, 112, 218));
          Canvas.FontName:='large';
          Canvas.DrawText(Caption, GuiRect(4, Y + 67, WIDTH - 8, 48), GuiColor(243, 244, 250), ghtaCenter, gvtaCenter);
          Canvas.FontName:='inspector-heading';
        end;
      end;
      FResources.RegisterRegion('scene-' + IntToStr(I), FSceneAtlas, GuiRect(0, Y, WIDTH, HEIGHT));
    end;
  finally
    Canvas.FontName:=OldFont;
    SDL_SetRenderTarget(FRenderer, OldTarget);
  end;
end;

procedure TTestLab.Log(const AText: String);
begin
  if FQuiet then Exit;
  if Assigned(FLog) then
  begin
    FLog.Lines.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + AText);
    while FLog.Lines.Count > 120 do FLog.Lines.Delete(0);
    FLog.ScrollY:=FLog.MaxScrollY;
  end;
end;

procedure TTestLab.MenuCommand(Sender: TObject);
begin
  Log('Menu command: ' + TGuiMenuItem(Sender).Caption);
end;

procedure TTestLab.KnobWrapped(Sender: TGuiControl; ADirection: TGuiWrapDirection);
begin
  if ADirection=gwdClockwise then Log(Sender.Name+' wrapped clockwise')
  else Log(Sender.Name+' wrapped counterclockwise');
end;

procedure TTestLab.ItemChecked(Sender: TGuiControl; AIndex: Integer);
begin
  Log(Format('%s row %d check state=%d',[Sender.Name,AIndex,Ord(TGuiCheckListBox(Sender).State[AIndex])]));
end;

procedure TTestLab.RangeMoved(Sender: TGuiControl; AThumb: TGuiRangeThumb);
begin
  Log(Format('%s thumb %d preview=%.2f',[Sender.Name,Ord(AThumb),TGuiRangeSlider(Sender).PreviewValue[AThumb]]));
end;

procedure TTestLab.AddComboItem(Sender: TGuiControl);
var Combo: TGuiComboBox;
begin
  Combo:=TGuiComboBox(Sender);
  Combo.SelectedIndex:=Combo.AddItem('Combo item ' + IntToStr(Combo.Items.Count - 1));
end;

procedure TTestLab.ComboAccepted(Sender: TGuiControl);
begin
  Log('Accepted ['+Sender.Name+'] index='+IntToStr(TGuiComboBox(Sender).SelectedIndex)+' text='+TGuiComboBox(Sender).Text);
end;

procedure TTestLab.ComboTextChanged(Sender: TGuiControl);
begin
  Log('Draft ['+Sender.Name+'] '+TGuiComboBox(Sender).Text);
end;

procedure TTestLab.SpinValueModified(Sender: TGuiControl);
begin
  Log('User modified ['+Sender.Name+'] value='+IntToStr(TGuiSpinEdit(Sender).Value));
end;

procedure TTestLab.Changed(Sender: TGuiControl);
var
  I: Integer;
  Value: String;
begin
  if Sender = FNavigation then
  begin
    SelectPage(FNavigation.SelectedIndex);
    Exit;
  end;
  if Sender = FThemeSelect then
  begin
    ApplyTheme;
    Exit;
  end;
  if Sender = FFontSelect then
  begin
    ApplyTheme;
    Log('Default font changed; observe alignment and caret placement.');
    Exit;
  end;
  Value:='';
  if Sender IS TGuiDelayButton then Value:=' confirmed='+BoolToStr(TGuiDelayButton(Sender).Checked,True);
  if Sender IS TGuiRadioButton then Value:=' checked='+BoolToStr(TGuiRadioButton(Sender).Checked,True);
  if Sender IS TGuiSegmentedButton then
  begin
    for I:=0 to TGuiSegmentedButton(Sender).Items.Count - 1 do
      if TGuiSegmentedButton(Sender).Selected[I] then Value:=Value + ' ' + TGuiSegmentedButton(Sender).Items[I];
    if Value = '' then Value:=' (none)';
  end;
  if Sender IS TGuiSpeedButton then Value:=' down='+BoolToStr(TGuiSpeedButton(Sender).Down,True);
  if (Sender=FLabPages) AND Assigned(FPageIndicator) then FPageIndicator.SelectedIndex:=FLabPages.SelectedIndex;
  if (Sender=FPageIndicator) AND Assigned(FLabPages) then FLabPages.SelectedIndex:=FPageIndicator.SelectedIndex;
  if Sender IS TGuiPageIndicator then Value:=' index='+IntToStr(TGuiPageIndicator(Sender).SelectedIndex);
  if Sender IS TGuiEdit then Value:=' length=' + IntToStr(Length(TGuiEdit(Sender).Text));
  if Sender IS TGuiSpinEdit then Value:=' value='+IntToStr(TGuiSpinEdit(Sender).Value);
  if Sender IS TGuiComboBox then Value:=' index=' + IntToStr(TGuiComboBox(Sender).SelectedIndex);
  if Sender IS TGuiListView then Value:=' row=' + IntToStr(TGuiListView(Sender).SelectedIndex);
  if Sender IS TGuiListBox then Value:=' index=' + IntToStr(TGuiListBox(Sender).SelectedIndex);
  if Sender IS TGuiSlider then Value:=' value=' + FloatToStr(TGuiSlider(Sender).Value);
  if Sender IS TGuiWheelPicker then Value:=' item='+IntToStr(TGuiWheelPicker(Sender).ItemIndex);
  if Sender IS TGuiRangeSlider then Value:=Format(' interval=%.2f..%.2f',
    [TGuiRangeSlider(Sender).LowerValue,TGuiRangeSlider(Sender).UpperValue]);
  if Sender IS TGuiCheckBox then Value:=' checked=' + BoolToStr(TGuiCheckBox(Sender).Checked, True);
  if Sender IS TGuiToggleSwitch then Value:=' checked='+BoolToStr(TGuiToggleSwitch(Sender).Checked,True);
  if (Sender=FActivitySwitch) AND Assigned(FActivity) then FActivity.Animate:=FActivitySwitch.Checked;
  if Sender = FSlider then
  begin
    FProgress.Value:=FSlider.Value;
    FDial.Value:=FSlider.Value;
  end;
  Log(Sender.ClassName + ' [' + Sender.Name + ']' + Value);
end;

procedure TTestLab.Action(Sender: TGuiControl);
begin
  FPending:=Sender.Tag;
end;

procedure TTestLab.PickEmoji(Sender: TGuiControl);
begin
  if FEmojiTarget.ReadOnly then FEmojiStatus.Caption:='Emoji   /   This field is read-only'
  else if FEmojiPicker.InsertSelected(FEmojiTarget) then FHost.Context.SetFocus(FEmojiTarget)
  else FEmojiStatus.Caption:='The emoji does not fit in this field';
end;

procedure TTestLab.FocusChanged(Sender: TObject; OldControl, NewControl: TGuiControl);
begin
  if Assigned(NewControl) AND ((NewControl = FEdit) OR (NewControl = FMemo) OR (NewControl = FLimitedEdit) OR
    (NewControl = FReadOnlyEdit) OR (NewControl = FPasswordEdit)) then
  begin
    FEmojiTarget:=TGuiEdit(NewControl);
    if NewControl = FEdit then FEmojiStatus.Caption:='Emoji   /   Insert into title'
    else if NewControl = FLimitedEdit then FEmojiStatus.Caption:='Emoji   /   Insert into limited field'
    else if NewControl = FReadOnlyEdit then FEmojiStatus.Caption:='Emoji   /   This field is read-only'
    else if NewControl = FPasswordEdit then FEmojiStatus.Caption:='Emoji   /   Insert into masked field'
    else FEmojiStatus.Caption:='Emoji   /   Insert into memo';
  end;
  if Assigned(NewControl) then Log('Focus -> ' + NewControl.Name) else Log('Focus cleared');
end;

procedure TTestLab.SelectPage(AIndex: Integer);
var
  I: Integer;
  Lines: String;
begin
  if (AIndex < 0) OR (AIndex >= LAB_PAGE_COUNT) OR (FCurrentPage = AIndex) then Exit;
  FHost.Context.CancelInput;
  for I:=0 to LAB_PAGE_COUNT - 1 do
  begin
    FPages[I].ClosePopups(nil);
    FPages[I].Visible:=I = AIndex;
  end;
  FCurrentPage:=AIndex;
  if AIndex <> 8 then FInspectorDemo.Activate(False);
  if AIndex = 27 then FMatrixDemo.RestartTicker;
  if AIndex = 29 then FVectorDemo.Restart;
  FNavigation.SelectedIndex:=AIndex;
  Lines:=PAGE_NAMES[AIndex] + '     /     ' + FManual[AIndex] + #10;
  case AIndex of
    0: Lines:=Lines + 'Click / release' + #10 + 'Drag outside' + #10 + 'Tab / Shift+Tab' + #10 +
      'Space / Enter' + #10 + 'Disabled parent' + #10 + 'Hidden parent' + #10 + 'Radio exclusivity';
    1: Lines:=Lines + 'Select / drag' + #10 + 'Clipboard' + #10 + 'Undo / redo' + #10 + 'Read-only' + #10 +
      'Password masking' + #10 + 'Pick / favourite emoji' + #10 + 'Emoji deletion' + #10 + 'Native IME' + #10 + 'Multiline selection';
    2: Lines:=Lines + 'Empty / one item' + #10 + 'Last item' + #10 + 'Popup wheel' + #10 +
      'Keyboard arrows' + #10 + 'Expand / collapse' + #10 + 'Table scrolling';
    3: Lines:=Lines + 'Min / max' + #10 + 'Zero range' + #10 + 'Horizontal drag' + #10 +
      'Vertical drag' + #10 + 'Keyboard arrows' + #10 + 'Gauge labels' + #10 + 'Sweep animation';
    4: Lines:=Lines + 'Resize window' + #10 + 'Nested docking' + #10 + 'Anchors / margins' + #10 +
      'Both scroll axes' + #10 + 'Shift+wheel' + #10 + 'Drag splitter';
    5: Lines:=Lines + 'Page switching' + #10 + 'Focus skips pages' + #10 + 'Tab arrow keys' + #10 + 'Menu selection' + #10 + 'Toolbar actions';
    6: Lines:=Lines + 'Background blocked' + #10 + 'Enter / Escape' + #10 + 'Nested modals' + #10 +
      'Non-modal close' + #10 + 'Layer ordering' + #10 + 'App focus loss' + #10 + 'Gamepad hotplug' + #10 + 'Retry / dismiss';
    7: Lines:=Lines + 'All three themes' + #10 + 'Each font' + #10 + 'Nested clipping' + #10 +
      'Alpha blending' + #10 + 'Image fit modes' + #10 + 'Nine-slice border' + #10 + 'Logical sizing';
    8: Lines:=Lines + 'Create 100 / 1000' + #10 + 'Clear repeatedly' + #10 + 'Focus + remove' + #10 + 'Resize under load' + #10 + 'Watch event log';
    9: Lines:=Lines + 'Run checks' + #10 + 'Inspect failures' + #10 + 'Export report' + #10 + 'XML (Delphi)' + #10 + 'Manual != auto';
    10: Lines:=Lines + 'Drag slider dots' + #10 + 'Edit value + Enter' + #10 + 'Reset each value' + #10 +
      'Collapse Metadata' + #10 + 'Reset audio in header' + #10 + 'Scroll / drag thumb' + #10 + 'Compare themes';
    11: Lines:=Lines + 'Adjust gain faders' + #10 + 'Mute either strip' + #10 + 'Watch peak hold' + #10 +
      'Raise gain to clip' + #10 + 'Reset clip lights' + #10 + 'Pause animation' + #10 + 'Compare themes';
    12: Lines:=Lines + 'Fold V1 effects' + #10 + 'Move / trim clips' + #10 + 'Resize tracks' + #10 + 'Drag zoom slider' + #10 + 'Lock / mute tracks' + #10 +
      'Undo / redo / Escape' + #10 + 'Zoom / pan / scroll' + #10 + 'Copy / paste / delete' + #10 + 'Day-scale ruler';
    13: Lines:=Lines + 'Switch scenes / inspect layers' + #10 + 'Create an empty scene' + #10 +
      'Move / resize layers' + #10 + 'All eight handles' + #10 + 'Ctrl+click / marquee' + #10 +
      'Shift aspect ratio' + #10 + 'Grid / edge snapping' + #10 + 'Undo / redo / Escape' + #10 +
      'Lock / hide / overlap' + #10 + 'Save / load layout';
    14: Lines:=Lines + 'Switch 7 / 9 / 14 / 16' + #10 + 'Numbers / letters' + #10 + 'Decimal / colon' + #10 +
      'Cell count / overflow' + #10 + 'Dim / lamp test' + #10 + 'Inactive / disabled' + #10 + 'Compare themes';
    15: Lines:=Lines + 'Search / suggestions' + #10 + 'Clear search' + #10 + 'Switch collections' + #10 +
      'Resize thumbnails' + #10 + 'Scroll / drag thumb' + #10 +
      'Navigate with arrows' + #10 + 'Double-click / Enter to open';
    16: Lines:=Lines + 'Add / drag / delete' + #10 + 'Tangent handles' + #10 + 'Hold / linear / Bezier' + #10 + 'Preview playback';
    17: Lines:=Lines + 'Create / delete' + #10 + 'Connect / disconnect' + #10 + 'Group / ungroup' + #10 + 'Pan / zoom';
    18: Lines:=Lines + 'Edit / validate' + #10 + 'Sort / filter' + #10 + 'Resize columns' + #10 + 'Virtual scrolling';
    19: Lines:=Lines + 'Capture a shortcut' + #10 + 'Tag suggestions' + #10 + 'Hidden ancestors' + #10 + 'Invoke a command';
    20: Lines:=Lines + 'Tree / breadcrumb' + #10 + 'Open a folder' + #10 + 'Sort details' + #10 + 'Switch file views';
    21: Lines:=Lines + 'Select a range' + #10 + 'Open popup' + #10 + 'Step time' + #10 + 'Preview styles';
    22: Lines:=Lines + 'Select spans' + #10 + 'Follow link' + #10 + 'Fold a block' + #10 + 'Indent lines';
    23: Lines:=Lines + 'Drag diamonds' + #10 + 'Scrub timeline' + #10 + 'Change interpolation' + #10 + 'Move curve point';
    24: Lines:=Lines + 'Seek / select' + #10 + 'Add markers' + #10 + 'Zoom / pan' + #10 + 'Centre balance';
    29: Lines:=Lines + 'Replay / pause' + #10 + 'Scrub and resume' + #10 + 'Change palette and size' + #10 + 'Toggle light sweep';
    30: Lines:=Lines + 'Jump to a heading' + #10 + 'Edit both panes' + #10 + 'Toggle a task' + #10 + 'Switch samples';
    32: Lines:=Lines + 'Stack the red elixirs' + #10 + 'Try D-pad mode' + #10 + 'Rebind Cast spell' + #10 + 'Choose a reply';
    31: Lines:=Lines + 'Inspect both traces' + #10 + 'Check meter colors' + #10 + 'Switch themes';
    28: Lines:=Lines + 'Drag width slider' + #10 + 'Try all three modes' + #10 + 'Save and revert' + #10 + 'Alt, H, 1, Enter';
    27: Lines:=Lines + 'Edit the sign' + #10 + 'Change shape and glow' + #10 + 'Scroll a long message' + #10 + 'Test every LED';
    26: Lines:=Lines + 'Send / Enter' + #10 + 'Insert emoji' + #10 + 'Select / copy' + #10 + 'Scroll up / simulate reply';
    25: Lines:=Lines + 'Move puck' + #10 + 'Snap X / Y' + #10 + 'Edit gradient' + #10 + 'Set opacity';
  end;
  FInstructions.LoadText(Lines);
  Log('Section: ' + PAGE_NAMES[AIndex]);
end;

function TTestLab.CurrentTheme: TGuiTheme;
begin
  Result:=GuiDarkTheme;
  case FThemeSelect.SelectedIndex of
    1: Result:=GuiReactorTheme;
    2: Result:=GuiStudioTheme;
    3: Result:=GuiWin11LightTheme;
    4: Result:=GuiWin11DarkTheme;
    5: Result:=GuiResolveWin11Theme(gwmSystem, SDL_GetSystemTheme);
    6: Result:=GuiWin95Theme;
    7: Result:=GuiWallboardTheme;
    8: Result:=GuiPixelTheme;
  end;
end;

procedure TTestLab.ApplyTheme;
var
  Theme: TGuiTheme;
  Layer: TGuiLayerKind;
  S: TGuiStyle;
  procedure Skin(AControl: TGuiControl);
  var I: Integer;
  begin
    if (AControl IS TGuiDialGauge) AND (TGuiDialGauge(AControl).RingWidth > 0) then
    begin
      AControl.Style:=GuiThemeStyle(Theme, gtrLabel);
      AControl.Padding:=GuiBox(0);
      TGuiDialGauge(AControl).ArcColor:=GuiMixColor(Theme.PanelBackground, Theme.Text, 0.12);
      TGuiDialGauge(AControl).TickColor:=Theme.MutedText;
    end;
    if AControl IS TTestLabChat then TTestLabChat(AControl).StyleChat(Theme);
    if AControl IS TLabHeader then
    begin
      S:=AControl.Style;
      S.CheckedBorderColor:=Theme.PrimaryAccent;
      AControl.Style:=S;
    end;
    if AControl.Name = 'Nine-slice skin' then
    begin
      SetStyleSurfaces(AControl, FResources.NineSliceDrawable('atlas', GuiBox(8)));
    end;
    for I:=0 to AControl.ChildCount - 1 do Skin(AControl.Children[I]);
  end;
begin
  Theme:=CurrentTheme;
  if FFontSelect.SelectedIndex <= 0 then
  begin
    if FThemeSelect.SelectedIndex IN [2, 6] then FFonts.DefaultFont:=FFonts.FindFont('inspector')
    else if FThemeSelect.SelectedIndex >= 3 then FFonts.DefaultFont:=FFonts.FindFont('chat-body')
    else FFonts.DefaultFont:=FFonts.FindFont('body');
  end else
    FFonts.DefaultFont:=FFonts.FindFont(FFontSelect.Items[FFontSelect.SelectedIndex]);
  if FFontSelect.SelectedIndex > 0 then Theme.PixelFontScale:=0;
  FHost.ApplyTheme(Theme);
  for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do Skin(FHost.Context.Layers[Layer]);
  S:=FNavigation.Style;
  if NOT Theme.ClassicEdges AND NOT Theme.PixelEdges then
  begin
    S.SelectionIndicatorWidth:=3;
    S.CornerRadius:=4;
  end;
  FNavigation.Style:=S;
  FNavigation.Padding:=GuiBox(4);
  FNavigation.ItemHeight:=32;
  FLog.LineHeight:=18;
  FLog.Padding:=GuiBoxLTRB(12, 6, 8, 6);
  FInstructions.LineHeight:=18;
  FInstructions.Padding:=FLog.Padding;
  S:=FLog.Style;
  S.TextColor:=GuiMixColor(Theme.Text, Theme.MutedText, 0.4);
  FLog.Style:=S;
  if FThemeSelect.SelectedIndex = 5 then
    FInspectorDemo.ResetTheme(Theme, 3 + Ord(SDL_GetSystemTheme = SDL_SYSTEM_THEME_DARK))
  else if FThemeSelect.SelectedIndex >= 7 then FInspectorDemo.ResetTheme(Theme, FThemeSelect.SelectedIndex - 1)
  else if Theme.ClassicEdges then FInspectorDemo.ResetTheme(Theme, 5)
  else FInspectorDemo.ResetTheme(Theme, FThemeSelect.SelectedIndex);
  Log('Theme applied.');
end;

procedure TTestLab.ToggleDesktopDialog(Sender: TGuiControl);
var
  Dialog: TGuiDialog;
begin
  Dialog:=TGuiDialog(Sender.Parent.Parent);
  if Dialog.DesktopFloating then Dialog.ReturnToWorkspace
  else if NOT Dialog.FloatOnDesktop then Log('Desktop window unavailable.');
end;

function TTestLab.OpenPrompt(AKind: Integer): TGuiDialog;
var Overlay: TGuiModalOverlay;
begin
  Result:=CreateLabPrompt(AKind);
  Result.OnClose:=DialogClosed;
  Overlay:=TGuiModalOverlay.CreateWithDialog(Result);
  Overlay.Bounds:=FHost.Context.Root.Bounds;
  Overlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  FHost.Context.ShowModal(Overlay);
  ApplyTheme;
  FHost.Context.UpdateLayout;
  Result.Activate;
  if Result IS TGuiInputDialog then FHost.Context.SetFocus(TGuiInputDialog(Result).Edit);
  if Result IS TGuiProgressDialog then
  begin
    FJob:=TGuiProgressDialog(Result);
    FJobStart:=TThread.GetTickCount64;
  end;
  if FDesktopDialogs.Checked then
  begin
    Result.FloatScope:=gtfsDesktop;
    if NOT Result.FloatOnDesktop then Log('Desktop unavailable. Showing prompt in the workspace.');
  end;
end;

procedure TTestLab.OpenDialog(AModal, ANested: Boolean; AMode: TGuiDialogWindowMode);
var
  Dialog: TGuiDialog;
  Overlay: TGuiModalOverlay;
begin
  Dialog:=TGuiDialog.Create;
  Dialog.Name:='Live dialog';
  Dialog.Bounds:=GuiRect(250, 180, 510, 300);
  Dialog.WindowMode:=AMode;
  if FDesktopDialogs.Checked then Dialog.FloatScope:=gtfsDesktop;
  Dialog.TitleButtons:=[gdbMinimize, gdbMaximize, gdbClose];
  Dialog.Title:='Dialog interaction test';
  Dialog.MessageText:='Drag title or edges; Enter / Escape closes. Inspect the event log.';
  Dialog.AddButton('OK', True, gmrOk);
  Dialog.AddButton('Cancel', False, gmrCancel);
  Dialog.OnClose:=DialogClosed;
  if FDesktopDialogs.Checked then
    ButtonAt(Dialog.ClientPanel, 'Toggle desktop window', 12, 72, 0).OnClick:=ToggleDesktopDialog;
  if ANested then ButtonAt(Dialog.ClientPanel, 'Open nested modal', 12, 24, 40);
  if AModal then
  begin
    Overlay:=TGuiModalOverlay.CreateWithDialog(Dialog);
    Overlay.Name:='Live modal overlay';
    Overlay.Bounds:=FHost.Context.Root.Bounds;
    Overlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
    FHost.Context.ShowModal(Overlay);
  end else
    FHost.Context.Layers[glkDialog].Add(Dialog);
  ApplyTheme;
  Dialog.Activate;
  Log('Opened dialog; modal=' + BoolToStr(AModal, True));
end;

procedure TTestLab.OpenStill(Sender: TGuiControl);
var Dialog: TGuiDialog;
    Overlay: TGuiModalOverlay;
    Preview: TGuiIcon;
    Item: TGuiThumbnailItem;
begin
  if FGallery.Thumbnails.SelectedIndex < 0 then Exit;
  Item:=FGallery.Thumbnails[FGallery.Thumbnails.SelectedIndex];
  Dialog:=TGuiDialog.Create;
  Dialog.Bounds:=GuiRect(320, 190, 560, 390);
  Dialog.WindowMode:=gdwmMovable;
  Dialog.Title:=Item.Caption;
  Dialog.AddButton('Close', True, gmrClose);
  Dialog.OnClose:=DialogClosed;
  Preview:=TGuiIcon.Create;
  Preview.Drawable:=Item.Image;
  Preview.Fit:=gifContain;
  Preview.Align:=gaClient;
  Dialog.ClientPanel.Add(Preview);
  Overlay:=TGuiModalOverlay.CreateWithDialog(Dialog);
  Overlay.Bounds:=FHost.Context.Root.Bounds;
  Overlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  FHost.Context.ShowModal(Overlay);
  GuiApplyTheme(Overlay, CurrentTheme);
  Dialog.Activate;
  FHost.Context.SetFocus(Dialog);
end;

procedure TTestLab.DialogClosed(Sender: TGuiControl);
var
  Closed: TGuiControl;
begin
  if Sender = FJob then FJob:=nil;
  if (Sender IS TGuiInputDialog) AND (TGuiDialog(Sender).ModalResult = gmrOk) then
    Log('Accepted ' + TGuiInputDialog(Sender).Edit.Text);
  Log('Dialog result=' + IntToStr(Ord(TGuiDialog(Sender).ModalResult)));
  if Sender.Parent IS TGuiModalOverlay then
  begin
    FHost.Context.CloseModal(Sender.Parent);
    Sender.Parent.Visible:=False;
    Closed:=Sender.Parent;
  end else
  begin
    Sender.Visible:=False;
    Closed:=Sender;
  end;
  if FClosedDialogs.IndexOf(Closed) < 0 then FClosedDialogs.Add(Closed);
end;

procedure TTestLab.ExecuteAction(AAction: Integer);
var
  I, OldPage: Integer;
  FileName: String;
  Theme, Loaded: TGuiTheme;
  C: TGuiControl;
  CompositionEvent: TGuiEvent;
  {$IFNDEF FPC}
  XmlModel: TGuiPropertyModel;
  XmlBindings: TGuiBindings;
  Loader: TGuiXmlLoader;
  XmlTab: TGuiTabControl;
  XmlBar: TGuiToolBar;
  XmlDialog: TGuiDialog;
  procedure RejectTabXml(const Xml,Description: String);
  var Rejected: Boolean;
  Control: TGuiControl;
  CountBefore: Integer;
  begin
    Rejected:=False;
    Control:=nil;
    CountBefore:=FXmlParent.ChildCount;
    try
      try
        Control:=Loader.LoadFromString(Xml,FXmlParent);
      except
        on E: EArgumentException do Rejected:=True;
        on E: EConvertError do Rejected:=True;
        end;
    finally
      Control.Free;
    end;
    Check(Rejected AND (FXmlParent.ChildCount=CountBefore),Description);
  end;
  {$ENDIF}
begin
  case AAction of
    1: RunChecks;
    2: ExportReport(ExtractFilePath(ParamStr(0)) + 'TestLab-report-' + FormatDateTime('yyyymmdd-hhnnss-zzz', Now) + '.txt');
    3, 4:
    begin
      if AAction = 3 then FManual[FCurrentPage]:='PASS (human)' else FManual[FCurrentPage]:='FAIL (human)';
      OldPage:=FCurrentPage;
      FCurrentPage:=-1;
      SelectPage(OldPage);
    end;
    10: FStateTarget.Enabled:=NOT FStateTarget.Enabled;
    11: FStateTarget.Visible:=NOT FStateTarget.Visible;
    20:
    begin
      FHost.Context.SetFocus(FEdit);
      FEdit.Text:=String(UTF8Encode(UnicodeString('Gr' + #$00FC + #$00DF + 'e  a' + #$0301 +
        '  ' + #$D83D#$DC69#$200D#$D83D#$DCBB + '  ' + #$D83C#$DDE9#$D83C#$DDEA + '  ' + #$65E5#$672C)));
    end;
    21: FEmojiTarget.Undo;
    22: FEmojiTarget.Redo;
    23:
    begin
      FHost.Context.SetFocus(FEmojiTarget);
      FEmojiTarget.SelectAll;
    end;
    24:
    begin
      FMemo.WordWrap:=NOT FMemo.WordWrap;
      Log('Memo wrapping=' + BoolToStr(FMemo.WordWrap, True));
    end;
    27:
    begin
      FHost.Context.SetFocus(FMemo);
      FMemo.SetSelection(0,Min(20,Length(FMemo.Text)));
      CompositionEvent:=Default(TGuiEvent);
      CompositionEvent.Kind:=gekTextEditing;
      CompositionEvent.Text:=UTF8Encode(UnicodeString('Preview '+#$00FC+#$00DF+' 123 replacement text'));
      CompositionEvent.HasCompositionRange:=True;
      CompositionEvent.CompositionStart:=8;
      CompositionEvent.CompositionLength:=3;
      FMemo.HandleEvent(CompositionEvent);
      Log('Simulated composition preview; Escape cancels. Native IME behavior is not tested.');
    end;
    30: FAnimate:=NOT FAnimate;
    31: FSlider.Value:=FSlider.MinValue;
    32: FSlider.Value:=FSlider.MaxValue;
    33:
    begin
      if FWallCPU.Value < 50 then
      begin
        FWallCPU.Value:=83;
        FWallRAM.Value:=42;
        FWallBank.SetValues([92, 63, 54, 80, 91, 73, 89, 49, 80, 67, 94, 80]);
      end else
      begin
        FWallCPU.Value:=38;
        FWallRAM.Value:=64;
        FWallBank.SetValues([32, 11, 42, 67, 30, 94, 15, 14, 41, 23, 35, 20]);
      end;
    end;
    80..84: OpenPrompt(AAction);
    40: OpenDialog(True, False);
    41: OpenDialog(True, True);
    42: OpenDialog(False, False);
    48: FNotices.Post('Project saved', gnkInfo);
    49:
    begin
      FNotices.Dismiss(FRetryID);
      FRetryID:=FNotices.Post('Media export failed', gnkError, 0, 'Retry');
    end;
    44: OpenDialog(False, False, gdwmFixed);
    45: OpenDialog(False, False, gdwmMovable);
    46, 47:
    begin
      OpenDialog(False, False, gdwmResizable);
      C:=FHost.Context.Layers[glkDialog].Children[FHost.Context.Layers[glkDialog].ChildCount - 1];
      TGuiDialog(C).Movable:=False;
      TGuiDialog(C).ShowTitleBar:=AAction <> 46;
      TGuiDialog(C).MessageText:='Resize edges; this window cannot move. Escape or Cancel closes.';
    end;
    43:
    begin
      C:=FHost.Context.Layers[glkDebug];
      if C.ChildCount > 0 then C.Clear else LabelAt(C, 'DEBUG LAYER - above dialogs', 770, 8, 470);
    end;
    50:
    begin
      FileName:=ExtractFilePath(ParamStr(0)) + 'TestLab-theme-' + FormatDateTime('yyyymmdd-hhnnss-zzz', Now) + '.ini';
      Theme:=CurrentTheme;
      GuiSaveThemeToIni(FileName, Theme);
      Loaded:=GuiLoadThemeFromIni(FileName, GuiDarkTheme);
      Check(GuiColorToHex(Loaded.PrimaryAccent) = GuiColorToHex(Theme.PrimaryAccent), 'Theme INI accent roundtrip');
      Check((Loaded.Metrics.ControlCornerRadius = Theme.Metrics.ControlCornerRadius) AND
        (Loaded.Metrics.PanelCornerRadius = Theme.Metrics.PanelCornerRadius), 'Theme INI geometry roundtrip');
      Log('Theme saved and reloaded: ' + FileName);
    end;
    51:
    begin
      FFonts.FindFont('body').ClearCache;
      FFonts.FindFont('mono').ClearCache;
      FFonts.FindFont('large').ClearCache;
      Log('Font caches cleared.');
    end;
    52:
    begin
      FLogical:=NOT FLogical;
      if FLogical then SDL_SetRenderLogicalPresentation(FRenderer, 1280, 900, SDL_LOGICAL_PRESENTATION_LETTERBOX)
      else SDL_SetRenderLogicalPresentation(FRenderer, 0, 0, SDL_LOGICAL_PRESENTATION_DISABLED);
      if FLogical then FHost.Resize(1280, 900) else
      begin
        SDL_GetWindowSize(FWindow, @I, @OldPage);
        FHost.Resize(I, OldPage);
      end;
      Log('Logical presentation=' + BoolToStr(FLogical, True));
    end;
    60:
    begin
      FDynamic.Clear;
      for I:=1 to FCount.Value do ButtonAt(FDynamic, 'Generated ' + IntToStr(I), 0, 0);
      ApplyTheme;
      Log('Created ' + IntToStr(FDynamic.ChildCount) + ' controls.');
    end;
    61:
    begin
      FDynamic.Clear;
      Log('Generated controls freed.');
    end;
    62:
    begin
      if FDynamic.ChildCount = 0 then ButtonAt(FDynamic, 'Temporary', 0, 0);
      C:=FDynamic.Children[0];
      FHost.Context.SetFocus(C);
      C.Free;
      Check(FHost.Context.FocusedControl = nil, 'Focused dynamic control removal clears context reference');
    end;
    63: SDL_SetWindowSize(FWindow, 1000, 760);
    64: SDL_SetWindowSize(FWindow, 1280, 900);
    65:
    begin
      if NOT Assigned(FBuilder.Find('draft')) then FDynamic.Clear;
      FBuilder.BeginUpdate;
      try
        FBuilder.Edit('draft', 'Type here, then refresh', GuiRect(0, 0, 180, 34));
        FBuilder.CheckBox('visible', 'Visible', True, GuiRect(0, 0, 180, 34), Changed);
        for I:=1 to FCount.Value do
          FBuilder.Button('slot' + IntToStr(I), 'Slot ' + IntToStr(I), GuiRect(0, 0, 176, 34), Changed);
      except
        FBuilder.CancelUpdate;
        raise;
      end;
      FBuilder.EndUpdate;
      GuiApplyTheme(FDynamic, CurrentTheme);
      Log('Refreshed panel. Edit the draft, change the count and refresh again.');
    end;
    70:
    begin
      {$IFDEF FPC}
      Log('SKIP: XML loader requires Delphi.');
      FReport.Add('SKIP: XML loader requires Delphi.');
      {$ELSE}
      FXmlParent.Clear;
      Loader:=TGuiXmlLoader.Create;
      try
        Loader.LoadFromString('<panel width="900" height="200"><label x="16" y="12" width="700" height="28" caption="Loaded from XML"/>' +
          '<edit x="16" y="58" width="550" height="36" text="XML text value" hint="XML tooltip"/>'+
          '<toggleswitch x="16" y="108" width="250" height="36" caption="XML switch" checked="true"/>'+
          '<activityindicator x="300" y="108" width="32" height="32" animate="false" frameInterval="120"/>'+
          '<checkbox x="370" y="108" width="230" height="36" caption="Mixed XML checkbox" allowGrayed="true" state="grayed"/>'+
          '<pageindicator x="620" y="108" width="180" height="36" count="5" selectedIndex="2" interactive="true" ' +
          'dotSize="12" spacing="6" maxVisibleDots="3"/>'+
          '<progressbar x="16" y="158" width="550" height="20" marquee="true" marqueeInterval="2000" ' +
          'minValue="-20" maxValue="80" value="30" orientation="vertical" reverse="true" showText="true" ' +
          'segmentCount="5" segmentGap="2" showTicks="true" tickCount="6" showThreshold="true" thresholdValue="60"/>'+
          '<speedbutton x="620" y="154" width="100" height="32" caption="XML tool" checkable="true" down="true" groupIndex="3" allowAllUp="true"/>'+
          '<tabbutton x="740" y="154" width="120" height="32" caption="XML tab" down="true"/>'+
          '<radiobutton x="620" y="58" width="110" height="32" caption="Radio A" groupName="xml" checked="true"/>'+
          '<radiobutton x="740" y="58" width="120" height="32" caption="Radio B" groupName="xml" checked="true"/>'+
          '<radiogroup visible="false" items="Standard|Express|Pickup" itemIndex="1" itemHeight="36"/>'+
          '<slider visible="false" minValue="-20" maxValue="80" value="35" orientation="vertical" stepSize="5" live="false" snapMode="release"/>'+
          '<roundbutton visible="false" radius="7" caption="Round XML"/>'+
          '<knob visible="false" inputMode="horizontal" startAngle="180" endAngle="360" dragDistance="200" wrap="true" stepSize="5" live="false"/>'+
          '<checklistbox visible="false" items="One|Two|Three" states="checked|grayed|unchecked" ' +
          'itemEnabled="true|false|true" selectedIndex="1" allowGrayed="true" itemHeight="36"/>'+
          '<switchlistbox visible="false" items="Sound|Updates" states="checked|unchecked" itemEnabled="true|false" selectedIndex="0"/>'+
          '<delaybutton visible="false" delay="1500" checked="true" caption="Confirm"/>'+
          '<rangeslider visible="false" minValue="-20" maxValue="80" lowerValue="10" upperValue="60" stepSize="5" ' +
          'snapMode="release" live="false" orientation="vertical" activeThumb="upper"/>'+
          '<wheelpicker visible="false" items="Low|Medium|High" itemIndex="1" visibleItemCount="3" wrap="false" ' +
          'flickEnabled="false" deceleration="30" settleDuration="200"/>'+
          '<spinedit visible="false" caption="Not numeric text" minValue="-20" maxValue="120" value="35" increment="5" ' +
          'wrap="true" editable="false" live="true" autoRepeat="false" repeatDelay="250" repeatInterval="150"/>'+
          '<combobox visible="false" items="A|B|C|D|E" selectedIndex="3" itemHeight="24" dropDownCount="4" ' +
          'editable="true" text="Draft" autoComplete="true" searchCaseSensitive="true" typeAhead="false" typeAheadTimeout="250"/>'+
          '<tabcontrol visible="false" width="300" height="40" items="First|Disabled|Last|Extra" ' +
          'tabEnabled="true|false|true|true" selectedIndex="2" tabHeight="28" tabWidth="120" minTabWidth="100" ' +
          'tabPosition="bottom"/>'+
          '<button visible="false" autoRepeat="true" repeatDelay="450" repeatInterval="120" pressAndHoldInterval="950"/>'+
          '</panel>', FXmlParent);
        Check(FXmlParent.ChildCount = 1, 'XML creates a control tree');
        Check((FXmlParent.Children[0].Children[2] IS TGuiToggleSwitch) AND
          TGuiToggleSwitch(FXmlParent.Children[0].Children[2]).Checked,'XML creates a checked toggle switch');
        Check((FXmlParent.Children[0].Children[3] IS TGuiActivityIndicator) AND
          NOT TGuiActivityIndicator(FXmlParent.Children[0].Children[3]).Animate AND
          (TGuiActivityIndicator(FXmlParent.Children[0].Children[3]).FrameInterval=120),
          'XML creates and configures an activity indicator');
        C:=Loader.LoadFromString('<busyindicator frameInterval="4294967295"/>');
        try
          Check((C IS TGuiActivityIndicator) AND
            (TGuiActivityIndicator(C).FrameInterval=High(Cardinal)),
            'XML busy-indicator alias preserves the full Cardinal interval');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<activityindicator frameInterval="0"/>');
        try
          Check(TGuiActivityIndicator(C).FrameInterval=1,'XML zero activity interval matches the property clamp');
        finally
          C.Free;
        end;
        RejectTabXml('<activityindicator frameInterval="bad"/>','XML rejects malformed activity interval');
        RejectTabXml('<activityindicator frameInterval="-1"/>','XML rejects negative activity interval');
        RejectTabXml('<activityindicator frameInterval="4294967296"/>','XML rejects overflowing activity interval');
        Check((FXmlParent.Children[0].Children[4] IS TGuiCheckBox) AND
          TGuiCheckBox(FXmlParent.Children[0].Children[4]).AllowGrayed AND
          (TGuiCheckBox(FXmlParent.Children[0].Children[4]).State=gcbGrayed),
          'XML creates and configures a three-state checkbox');
        Check((FXmlParent.Children[0].Children[5] IS TGuiPageIndicator) AND
          (TGuiPageIndicator(FXmlParent.Children[0].Children[5]).Count=5) AND
          (TGuiPageIndicator(FXmlParent.Children[0].Children[5]).SelectedIndex=2) AND
          TGuiPageIndicator(FXmlParent.Children[0].Children[5]).Interactive,
          'XML creates and configures a page indicator');
        Check((TGuiPageIndicator(FXmlParent.Children[0].Children[5]).DotSize=12) AND
          (TGuiPageIndicator(FXmlParent.Children[0].Children[5]).Spacing=6) AND
          (TGuiPageIndicator(FXmlParent.Children[0].Children[5]).MaxVisibleDots=3),
          'XML configures page indicator geometry and visible window');
        RejectTabXml('<pageindicator count="bad"/>','XML rejects malformed page count');
        RejectTabXml('<pageindicator selectedIndex="bad"/>','XML rejects malformed selected page');
        RejectTabXml('<pageindicator dotSize="bad"/>','XML rejects malformed dot size');
        RejectTabXml('<pageindicator spacing="bad"/>','XML rejects malformed dot spacing');
        RejectTabXml('<pageindicator maxVisibleDots="bad"/>','XML rejects malformed visible-dot count');
        Check((FXmlParent.Children[0].Children[6] IS TGuiProgressBar) AND
          TGuiProgressBar(FXmlParent.Children[0].Children[6]).Marquee AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).MarqueeInterval=2000),
          'XML creates and configures marquee progress');
        Check((TGuiProgressBar(FXmlParent.Children[0].Children[6]).MinValue=-20) AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).MaxValue=80) AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).Value=30) AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).Orientation=goVertical) AND
          TGuiProgressBar(FXmlParent.Children[0].Children[6]).Reverse AND
          TGuiProgressBar(FXmlParent.Children[0].Children[6]).ShowText AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).SegmentCount=5) AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).SegmentGap=2) AND
          TGuiProgressBar(FXmlParent.Children[0].Children[6]).ShowTicks AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).TickCount=6) AND
          TGuiProgressBar(FXmlParent.Children[0].Children[6]).ShowThreshold AND
          (TGuiProgressBar(FXmlParent.Children[0].Children[6]).ThresholdValue=60),
          'XML preserves determinate progress configuration alongside marquee mode');
        RejectTabXml('<progressbar orientation="diagonal"/>','XML rejects invalid progress orientation');
        RejectTabXml('<progressbar value="bad"/>','XML rejects invalid progress value');
        RejectTabXml('<progressbar marqueeInterval="4294967296"/>','XML rejects overflowing marquee interval');
        C:=Loader.LoadFromString('<colorpicker selectedColor="#40a2c1C0" showAlpha="false"/>');
        try
          Check((C IS TGuiColorPicker) AND (TGuiColorPicker(C).Text = '#40A2C1') AND
            (TGuiColorPicker(C).SelectedColor.A = 192), 'XML creates an RGB picker preserving its supplied alpha');
        finally
          C.Free;
        end;
        RejectTabXml('<colorpicker selectedColor="#1x3456"/>', 'XML rejects invalid picker colour');
        C:=Loader.LoadFromString('<datagrid filter="Coast"><column caption="Bin"/><column caption="Frames" type="integer" width="90"/>' +
          '<row c0="Coast" c1="120"/><row c0="City" c1="15"/></datagrid>');
        try
          Check((TGuiDataGrid(C).RowCount = 2) AND (TGuiDataGrid(C).VisibleCount = 1) AND
            (TGuiDataGrid(C).Columns[1].DataType = ggdInteger), 'XML creates filtered typed rows');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<listview editable="true" frozenRows="1" frozenColumns="1"><column id="name" caption="Name"/>' +
          '<column caption="Rating" visible="false"/><row c0="Beach" c1="5"/></listview>');
        try
          Check(TGuiListView(C).Editable AND (TGuiListView(C).ColumnLayout.ID[0] = 'name') AND
            (TGuiListView(C).ColumnLayout.FrozenRows = 1) AND NOT TGuiListView(C).ColumnLayout.Visible[1] AND
            (TGuiListView(C).CellText[0, 0] = 'Beach'), 'XML restores keyed columns and editable list view rows');
        finally
          C.Free;
        end;
        RejectTabXml('<datagrid><column id="a"/><column id="a"/></datagrid>', 'XML rejects duplicate column IDs');
        RejectTabXml('<datagrid><column type="date"/></datagrid>', 'XML rejects unrecognised column types');
        RejectTabXml('<datagrid><column type="integer"/><row c0="bad"/></datagrid>', 'XML rejects mistyped cells');
        C:=Loader.LoadFromString('<hotkeyedit key="112" ctrl="true" shift="true"/>');
        try
          Check(TGuiHotkeyEdit(C).ShortcutText = 'Ctrl+Shift+P', 'XML shortcut binding');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<tagedit tags="Red|Blue" tagColor="#2255AA" suggestions="Green|Yellow"/>');
        try
          Check((TGuiTagEdit(C).TagColors[1].B = 170) AND (TGuiTagEdit(C).Suggestions.Count = 2), 'XML tags, colour and suggestions');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<breadcrumb items="Home|Projects|Media"/>');
        try
          Check(TGuiBreadcrumb(C).Items[2] = 'Media', 'XML breadcrumb items');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<commandpalette><command id="new" caption="New" enabled="false"/>' +
          '<command id="open" caption="Open" keywords="file" shortcut="Ctrl+O"/></commandpalette>');
        try
          Check((TGuiCommandPalette(C).Count = 2) AND (TGuiCommandPalette(C).SelectedID = 'open'), 'XML commands skip disabled entries');
        finally
          C.Free;
        end;
        RejectTabXml('<commandpalette><command id="empty"/></commandpalette>', 'XML rejects incomplete commands');
        C:=Loader.LoadFromString('<filebrowser view="thumbnails" directory="."/>');
        try
          Check((TGuiFileBrowser(C).View = gfvThumbnails) AND DirectoryExists(TGuiFileBrowser(C).Directory), 'XML file view and directory');
        finally
          C.Free;
        end;
        RejectTabXml('<filebrowser view="filmstrip"/>', 'XML rejects invalid file view');
        C:=Loader.LoadFromString('<calendar date="2028-02-28" range="true" endDate="2028-02-29"/>');
        try
          Check(TGuiCalendar(C).EndDate = EncodeDate(2028, 2, 29), 'XML calendar range');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<datepicker date="2028-01-01" disabledDates="2028-02-01"/>');
        try
          Check(NOT TGuiDatePicker(C).Calendar.IsEnabledDate(EncodeDate(2028, 2, 1)), 'XML date exclusions');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<timepicker time="23:12:34"/>');
        try
          Check(TGuiTimePicker(C).TimeText = '23:12:34', 'XML time picker');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<fontpicker families="body|mono" family="mono" size="21" italic="true"/>');
        try
          Check((TGuiFontPicker(C).PointSize = 21) AND TGuiFontPicker(C).Italic, 'XML font styles');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<chatbox showTails="false" showAvatars="false" showPattern="true" ' +
          'selectable="false" showSelection="false" selectionColor="#52D3A980" ' +
          'senderFont="inspector-heading" emojiFont="emoji-grid"><notice>Today</notice><incoming sender="Maya">Hello</incoming>' +
          '<outgoing time="10:05" status="read" text="Hi"/></chatbox>');
        try
          Check(TGuiChatBox(C).ShowPattern AND NOT TGuiChatBox(C).ShowAvatars AND
            (TGuiChatBox(C).SenderFontName = 'inspector-heading'), 'XML chat appearance');
          Check(NOT TGuiChatBox(C).Selectable AND NOT TGuiChatBox(C).ShowSelection AND
            (TGuiChatBox(C).SelectionColor.R = $52) AND (TGuiChatBox(C).SelectionColor.A = $80), 'XML chat selection options');
          Check((C IS TGuiChatBox) AND (TGuiChatBox(C).MessageCount = 3) AND NOT TGuiChatBox(C).ShowTails AND
            (TGuiChatBox(C).Messages[1].Sender = 'Maya') AND (TGuiChatBox(C).Messages[2].Status = gcsRead), 'XML chat transcript');
        finally
          C.Free;
        end;
        RejectTabXml('<chatbox><outgoing status="unknown"/></chatbox>', 'Reject invalid chat delivery state');
        C:=Loader.LoadFromString('<markdown mode="visual"># **Hello**</markdown>');
        try
          Check((TGuiMarkdown(C).PlainText = 'Hello') AND NOT TGuiMarkdown(C).ReadOnly, 'XML editable Markdown');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<richtext><span text="Hello"/><br/><span link="x">World</span></richtext>');
        try
          Check(TGuiRichText(C).PlainText = 'Hello'#10'World', 'XML rich text runs');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<codeeditor text="begin" indentSize="4"/>');
        try
          Check((TGuiCodeEditor(C).IndentSize = 4) AND (TGuiCodeEditor(C).TokenAt(0) = gctKeyword), 'XML source editor');
        finally
          C.Free;
        end;
        RejectTabXml('<calendar date="2027-02-29"/>', 'Reject invalid leap day');
        RejectTabXml('<timepicker time="12:61:00"/>', 'Reject invalid minutes');
        RejectTabXml('<fontpicker size="0"/>', 'Reject invalid font size');
        RejectTabXml('<codeeditor indentSize="0"/>', 'Reject zero indent');
        C:=Loader.LoadFromString('<waveform sampleRate="44100"/>');
        try
          Check(TGuiWaveform(C).SampleRate = 44100, 'XML wave rate');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<xypad snap="true" valueX="0.75"/>');
        try
          Check(TGuiXYPad(C).SnapEnabled AND (TGuiXYPad(C).Value.X = 0.75), 'XML pad grid');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<colorwheel selectedColor="#00ff00"/>');
        try
          Check(TGuiColorWheel(C).SelectedColor.G = 255, 'XML wheel colour');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<pancontrol value="-0.5"/>');
        try
          Check(TGuiPanControl(C).Value = -0.5, 'XML pan value');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<keyframeeditor><track caption="Y"><key time="700" value="0.5" mode="hold"/></track></keyframeeditor>');
        try
          Check(TGuiKeyframeEditor(C).KeyTime(0, 0) = 700, 'XML key time');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<gradienteditor><opacity position="0.7" value="42" mode="hold"/></gradienteditor>');
        try
          Check(TGuiGradientEditor(C).Evaluate(0.75).A = 42, 'XML opacity stop');
        finally
          C.Free;
        end;
        RejectTabXml('<waveform sampleRate="0"/>', 'Reject zero sample rate');
        RejectTabXml('<keyframeeditor duration="-1"/>', 'Reject negative duration');
        RejectTabXml('<gradienteditor><opacity position="1" value="256"/></gradienteditor>', 'Reject alpha overflow');
        RejectTabXml('<xypad gridDivisions="0"/>', 'Reject empty grid');
        C:=Loader.LoadFromString('<notificationcenter defaultTimeout="850"/>');
        try
          Check((C IS TGuiNotificationCenter) AND (TGuiNotificationCenter(C).DefaultTimeout = 850), 'XML notification timeout');
        finally
          C.Free;
        end;
        RejectTabXml('<notificationcenter defaultTimeout="-1"/>', 'Reject a negative timeout');
        C:=Loader.LoadFromString('<timecodeedit numerator="30000" denominator="1001" dropFrame="true" timecode="00:01:00;02"/>');
        try
          Check((C IS TGuiTimecodeEdit) AND (TGuiTimecodeEdit(C).FrameNumber = 1800), 'XML drop-frame timecode');
        finally
          C.Free;
        end;
        RejectTabXml('<timecodeedit numerator="25" dropFrame="true"/>', 'Reject unsupported drop-frame rate');
        RejectTabXml('<timecodeedit timecode="00:01:00:25"/>', 'Reject invalid frame number');
        C:=Loader.LoadFromString('<curveeditor gridDivisions="20" snapEnabled="true" showPreview="true" previewTime="0.5"/>');
        try
          Check((C IS TGuiCurveEditor) AND TGuiCurveEditor(C).SnapEnabled AND (TGuiCurveEditor(C).GridDivisions = 20) AND
            TGuiCurveEditor(C).ShowPreview AND (TGuiCurveEditor(C).PreviewTime = 0.5), 'XML curve grid and preview');
        finally
          C.Free;
        end;
        RejectTabXml('<curveeditor gridDivisions="0"/>', 'Reject empty curve grid');
        C:=Loader.LoadFromString('<nodeeditor gridSize="30" showGrid="false"/>');
        try
          Check((C IS TGuiNodeEditor) AND NOT TGuiNodeEditor(C).ShowGrid AND (TGuiNodeEditor(C).GridSize = 30), 'XML routing canvas');
        finally
          C.Free;
        end;
        RejectTabXml('<nodeeditor gridSize="0"/>', 'Reject invalid node grid size');
        C:=Loader.LoadFromString('<emojipicker category="activities" recentLimit="10" emojiFont="emoji-grid" query="video game"/>');
        try
          Check((C IS TGuiEmojiPicker) AND (TGuiEmojiPicker(C).Category = gecActivities) AND
            (TGuiEmojiPicker(C).RecentLimit = 10) AND (TGuiEmojiPicker(C).EmojiFontName = 'emoji-grid') AND
            (TGuiEmojiPicker(C).SelectedName = 'video game'), 'XML loads a searchable emoji picker');
        finally
          C.Free;
        end;
        RejectTabXml('<emojipicker category="unknown"/>', 'Reject an unknown emoji group');
        RejectTabXml('<emojipicker recentLimit="-1"/>', 'Reject a negative emoji history limit');
        C:=Loader.LoadFromString('<searchedit text="lake" placeholder="Find" searchDelay="125" dropDownCount="3" suggestions="Lake|Falls"/>');
        try
          Check((C IS TGuiSearchEdit) AND (TGuiSearchEdit(C).Text = 'lake') AND (TGuiSearchEdit(C).Placeholder = 'Find') AND
            (TGuiSearchEdit(C).SearchDelay = 125) AND (TGuiSearchEdit(C).DropDownCount = 3) AND
            (TGuiSearchEdit(C).Suggestions.Count = 2), 'XML loads a search editor with suggestions');
        finally
          C.Free;
        end;
        RejectTabXml('<searchedit searchDelay="-1"/>', 'Search delay must be nonnegative');
        RejectTabXml('<searchedit dropDownCount="0"/>', 'Search requires a positive popup row count');
        C:=Loader.LoadFromString('<dockspace selected="view" floatScope="desktop" headerHeight="28">' +
          '<document id="view" caption="Viewer" modified="true"><edit text="Draft"/></document>' +
          '<document id="tools" target="view" position="right" share="0.3" autoHide="right" minWidth="155"/></dockspace>');
        try
          Check((C IS TGuiDockSpace) AND (TGuiDockSpace(C).SelectedID = 'view') AND (TGuiDockSpace(C).FloatScope = gtfsDesktop) AND
            (TGuiDockSpace(C).HeaderHeight = 28) AND TGuiDockSpace(C).Modified['view'] AND
            (TGuiEdit(TGuiDockSpace(C).Windows['view'].ClientPanel.Children[0]).Text = 'Draft') AND
            (TGuiDockSpace(C).Panels['tools'].Mode = gdmAutoHide) AND (TGuiDockSpace(C).Panels['tools'].Minimum.Width = 155),
            'XML creates document controls, splits and auto-hidden tools');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<documenttabs><document id="a"/><document id="b" visible="false"/></documenttabs>');
        try
          Check((C IS TGuiDocumentTabs) AND (TGuiDocumentTabs(C).Count = 2) AND (TGuiDocumentTabs(C).SelectedID = 'a'),
            'XML creates a document strip with a closed tab');
        finally
          C.Free;
        end;
        RejectTabXml('<dockspace><document id="a"/><document id="a"/></dockspace>', 'XML rejects duplicate panels');
        RejectTabXml('<dockspace><document id="a" target="other"/></dockspace>', 'XML rejects unknown targets');
        RejectTabXml('<dockspace><document id="a" share="1"/></dockspace>', 'XML rejects invalid split ratios');
        RejectTabXml('<dockspace><document id="a" autoHide="center"/></dockspace>', 'XML rejects invalid auto-hide edge');
        RejectTabXml('<documenttabs><document id="a" position="left"/></documenttabs>', 'XML rejects split in tab strip');
        RejectTabXml('<documenttabs><edit/></documenttabs>', 'XML requires document wrappers');
        C:=Loader.LoadFromString('<propertyinspector labelWidth="74" rowHeight="26"><expander caption="Layer">' +
          '<numericedit name="x" label="Left" value="10" defaultValue="3"/><edit name="caption" text="Hello"/><toggleswitch name="visible" checked="true"/>' +
          '<segmentedbutton name="mode" items="Fit|Fill" selectedIndex="1"/><colorpicker name="fill" selectedColor="#AB1234"/>' +
          '</expander></propertyinspector>');
        try
          Check((C IS TGuiPropertyInspector) AND (TGuiPropertyInspector(C).LabelWidth = 74) AND (TGuiPropertyInspector(C).RowHeight = 26) AND
            (TGuiNumericEdit(TGuiPropertyInspector(C).FindEditor('x')).Value = 10) AND (TGuiEdit(TGuiPropertyInspector(C).FindEditor('caption')).Text = 'Hello')
            AND TGuiToggleSwitch(TGuiPropertyInspector(C).FindEditor('visible')).Checked AND
            (TGuiSegmentedButton(TGuiPropertyInspector(C).FindEditor('mode')).SelectedIndex = 1) AND
            (TGuiColorPicker(TGuiPropertyInspector(C).FindEditor('fill')).SelectedColor.R = $AB), 'XML binds five property editor types');
          TGuiPropertyInspector(C).ResetProperty('x');
          Check(TGuiNumericEdit(TGuiPropertyInspector(C).FindEditor('x')).Value = 3, 'XML inspector respects explicit numeric reset defaults');
          XmlModel:=TGuiPropertyModel.Create;
          try
            XmlModel.AddNumber('x', 'Position', 16, -100, 100, 0);
            XmlBindings:=TGuiBindings.Create(XmlModel);
            try
              XmlBindings.Bind('x', TGuiPropertyInspector(C).FindEditor('x'));
              TGuiNumericEdit(TGuiPropertyInspector(C).FindEditor('x')).Value:=24;
              Check(XmlModel['x'].Value.Number = 24, 'A loaded XML editor writes to a bound property');
              TGuiPropertyInspector(C).ResetProperty('x');
              Check(XmlModel['x'].Value.Number = 16, 'A bound XML editor uses the current model default');
            finally
              XmlBindings.Free;
            end;
          finally
            XmlModel.Free;
          end;
        finally
          C.Free;
        end;
        RejectTabXml('<propertyinspector><button/></propertyinspector>', 'Inspector expects expander sections');
        RejectTabXml('<propertyinspector><expander><edit/></expander></propertyinspector>', 'Inspector requires property keys');
        RejectTabXml('<propertyinspector><expander><edit name="x"/><edit name="X"/></expander></propertyinspector>', 'Reject duplicate keys');
        RejectTabXml('<propertyinspector rowHeight="0"/>', 'Inspector rejects unusable row height');
        C:=Loader.LoadFromString('<expander caption="Audio" expanded="false" animated="true" animationDuration="120" ' +
          'headerHeight="28" contentHeight="90"><headerActions><button caption="Reset"/></headerActions><edit/></expander>');
        try
          Check((C IS TGuiExpander) AND NOT TGuiExpander(C).Expanded AND NOT TGuiExpander(C).Animating AND
            TGuiExpander(C).Animated AND (TGuiExpander(C).AnimationDuration = 120) AND (TGuiExpander(C).HeaderHeight = 28) AND
            (TGuiExpander(C).ContentHeight = 90) AND (TGuiExpander(C).Content.Children[0] IS TGuiEdit) AND
            (TGuiExpander(C).HeaderActions.Children[0] IS TGuiButton), 'XML creates a collapsed section with independent header actions');
        finally
          C.Free;
        end;
        RejectTabXml('<expander headerHeight="0"/>', 'XML rejects zero expander header height');
        RejectTabXml('<expander contentHeight="-2"/>', 'XML rejects invalid expander content height');
        RejectTabXml('<expander animationDuration="0"/>', 'XML rejects zero expander duration');
        C:=Loader.LoadFromString('<segmentedbutton items="A|B|C" selectedIndex="1"/>');
        try
          Check((C IS TGuiSegmentedButton) AND (TGuiSegmentedButton(C).SelectedIndex = 1), 'XML selects a single segment');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<segmentedbutton items="A|B|C" multiSelect="true" itemEnabled="true|false|true" selected="true|false|true"/>');
        try
          Check(TGuiSegmentedButton(C).Selected[0] AND TGuiSegmentedButton(C).Selected[2] AND
            NOT TGuiSegmentedButton(C).ItemEnabled[1], 'XML selects multiple segments and disables a choice');
        finally
          C.Free;
        end;
        RejectTabXml('<segmentedbutton items="A" selectedIndex="1"/>', 'XML rejects nonexistent segments');
        RejectTabXml('<segmentedbutton items="A" itemEnabled="false" selectedIndex="0"/>', 'XML rejects a disabled selection');
        RejectTabXml('<segmentedbutton items="A|B" multiSelect="true" selected="true"/>', 'XML rejects missing selection flags');
        RejectTabXml('<segmentedbutton items="A" selected="true"/>', 'XML requires multi-select for selection flags');
        C:=Loader.LoadFromString('<numericedit minValue="-60" maxValue="12" value="-3.25" increment="0.5" decimals="2" suffix=" dB" defaultValue="-6"/>');
        try
          Check((C IS TGuiNumericEdit) AND (TGuiNumericEdit(C).Text = '-3.25') AND (TGuiNumericEdit(C).Suffix = ' dB') AND
            (TGuiNumericEdit(C).Increment = 0.5) AND (TGuiNumericEdit(C).DefaultValue = -6), 'XML creates a floating-point numeric editor');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<transformedit translateX="2" rotation="-10" scaleX="2" scaleY="3" linkedScale="false"/>');
        try
          Check((TGuiTransformEdit(C).Translation[0] = 2) AND (TGuiTransformEdit(C).Rotation.Value = 350) AND
            (TGuiTransformEdit(C).Scale[1] = 3) AND NOT TGuiTransformEdit(C).LinkedScale, 'XML transform components');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<statusindicator state="busy" caption="Cache">' +
          '<richtooltip caption="Building" shortcut="Enter"><span text="Details"/></richtooltip></statusindicator>');
        try
          Check((TGuiStatusIndicator(C).State = gisBusy) AND (TGuiRichToolTip(C.Children[0]).Shortcut = 'Enter') AND
            (TGuiRichToolTip(C.Children[0]).PlainText = 'Details'), 'XML status and rich help');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<messagedialog title="Save" message="Continue?" confirmation="true" floatScope="desktop"/>');
        try
          Check(TGuiMessageDialog(C).Confirmation AND (TGuiDialog(C).Title = 'Save') AND (TGuiDialog(C).FloatScope = gtfsDesktop),
            'XML message dialog');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<inputdialog value="42" minValue="1" maxValue="50"/>');
        try
          Check(TGuiInputDialog(C).Validate AND (TGuiInputDialog(C).Number = 42), 'XML input dialog range');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<progressdialog marquee="true"/>');
        try
          Check(TGuiProgressDialog(C).Progress.Marquee, 'XML progress dialog marquee');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<textureviewer channel="alpha" showGrid="false"/>');
        try
          Check((TGuiTextureViewer(C).Channel = gtcAlpha) AND NOT TGuiTextureViewer(C).ShowGrid, 'XML viewer channel and grid');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<console commands="clear|render" historyLimit="2"/>');
        try
          Check((TGuiConsole(C).Commands.Count = 2) AND (TGuiConsole(C).HistoryLimit = 2), 'XML console commands');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<logview paused="true" capacity="20" filter="warning"/>');
        try
          Check(TGuiLogView(C).Paused AND (TGuiLogView(C).Capacity = 20) AND (TGuiLogView(C).Filter = 'warning'), 'XML log view');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<meterbank values="12,45,91" segments="18" showValues="false" transitionMs="480" showDataHints="true"/>');
        try
          Check((TGuiMeterBank(C).Count = 3) AND (TGuiMeterBank(C).Values[1] = 45) AND
            (TGuiMeterBank(C).Segments = 18) AND NOT TGuiMeterBank(C).ShowValues, 'XML meter bank');
          Check((TGuiMeterBank(C).TransitionMs = 480) AND TGuiMeterBank(C).ShowDataHints, 'XML display transitions and hints');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<plot history="2" samples="1,2.5,3" minValue="0" maxValue="5" sampleIntervalSeconds="3" valueSuffix="%"/>');
        try
          Check((TGuiPlot(C).Samples[0, 0] = 2.5) AND NOT TGuiPlot(C).AutoRange, 'XML plot history and range');
          Check((TGuiPlot(C).SampleIntervalSeconds = 3) AND (TGuiPlot(C).ValueSuffix = '%'), 'XML plot sample ages and units');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<angleedit value="370"/>');
        try
          Check(TGuiAngleEdit(C).Value = 10, 'XML angle preserves wrapping defaults');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<vectoredit dimensions="4" z="7" w="2"/>');
        try
          Check((TGuiVectorEdit(C)[2] = 7) AND (TGuiVectorEdit(C)[3] = 2), 'XML vector components');
        finally
          C.Free;
        end;
        RejectTabXml('<vectoredit dimensions="5"/>', 'XML rejects invalid dimensions');
        RejectTabXml('<numericedit increment="0"/>', 'XML rejects zero numeric increments');
        RejectTabXml('<numericedit decimals="13"/>', 'XML rejects excessive numeric precision');
        RejectTabXml('<numericedit value="invalid"/>', 'XML rejects malformed numeric input');
        C:=Loader.LoadFromString('<vumeter channelCount="3" minDecibels="-72" maxDecibels="6" ' +
          'warningDecibels="-18" criticalDecibels="-6" level0="-8" level1="-15" level2="9" ' +
          'releaseRate="0" peakDecayRate="12" peakHoldTime="1500" orientation="horizontal" ' +
          'segmentCount="48" segmentGap="2" channelGap="3" tickCount="4" showScale="false" showPeak="false" ' +
          'showClip="false" showClipBorder="true"/>');
        try
          Check((C IS TGuiVUMeter) AND (TGuiVUMeter(C).ChannelCount = 3) AND
            (TGuiVUMeter(C).Levels[0] = -8) AND (TGuiVUMeter(C).Levels[1] = -15) AND
            (TGuiVUMeter(C).Levels[2] = 6) AND TGuiVUMeter(C).Clipped[2], 'XML creates independently fed VU channels');
          Check((TGuiVUMeter(C).Orientation = goHorizontal) AND (TGuiVUMeter(C).MinDecibels = -72) AND
            (TGuiVUMeter(C).WarningDecibels = -18) AND (TGuiVUMeter(C).CriticalDecibels = -6) AND
            (TGuiVUMeter(C).ReleaseRate = 0) AND (TGuiVUMeter(C).PeakHoldTime = 1500) AND
            (TGuiVUMeter(C).PeakDecayRate = 12) AND (TGuiVUMeter(C).SegmentCount = 48) AND
            (TGuiVUMeter(C).SegmentGap = 2) AND (TGuiVUMeter(C).ChannelGap = 3) AND
            (TGuiVUMeter(C).TickCount = 4) AND NOT TGuiVUMeter(C).ShowScale AND
            NOT TGuiVUMeter(C).ShowPeak AND NOT TGuiVUMeter(C).ShowClip AND TGuiVUMeter(C).ShowClipBorder,
            'XML preserves VU scale, appearance and timing');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<vumeter clipBorderStyle="rectangle" showClipBorder="false" ' +
          'showLimiter="true" limiterDecibels="-18" limiterColor="#FFCF39" ' +
          'clipBorderColor="#000000" segmentSize="5" channelWidth0="11" lowColor1="#40B7DB" peakThickness="3"/>');
        try
          Check(TGuiVUMeter(C).LimiterActive AND (TGuiVUMeter(C).LimiterDecibels = -18) AND
            (GuiColorToHex(TGuiVUMeter(C).LimiterColor) = '#FFCF39FF'), 'XML configures the VU limiter');
          Check((TGuiVUMeter(C).ClipBorderStyle = vcbsRectangle) AND TGuiVUMeter(C).ShowClipBorder AND
            (GuiColorToHex(TGuiVUMeter(C).ClipBorderColor) = '#000000FF') AND (TGuiVUMeter(C).SegmentSize = 5) AND
            (TGuiVUMeter(C).ChannelWidths[0] = 11) AND (TGuiVUMeter(C).ChannelColors[1].LowColor.G = 183) AND
            (TGuiVUMeter(C).PeakThickness = 3), 'XML configures VU clip style, dimensions and channel colors');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<timeline overlayScrollBars="true" duration="86400000" pixelsPerSecond="0.01" rulerFormat="clock" ' +
          'snapInterval="1000" thumbnailMode="tile"><track caption="Video" kind="video" locked="true" height="90">' +
          '<clip caption="Programme" start="3600000" duration="7200000" muted="true"/>' +
          '<subtrack caption="Colour"><clip caption="Grade" start="3600000"/></subtrack></track></timeline>');
        try
          Check((C IS TGuiTimeline) AND C.OverlayScrollBars AND (TGuiTimeline(C).Model.Count = 2) AND
            (TGuiTimeline(C).Model.Tracks[0].Items[0].StartTime = 3600000), 'XML creates timeline tracks and clips');
          Check((TGuiTimeline(C).Duration = 86400000) AND (TGuiTimeline(C).RulerFormat = grfClock) AND
            (TGuiTimeline(C).ThumbnailMode = gtmTile) AND TGuiTimeline(C).Model.Tracks[0].Locked AND
            TGuiTimeline(C).Model.Tracks[0].Items[0].Muted, 'XML preserves timeline options and track state');
          Check((TGuiTimeline(C).Model.Tracks[0].SubTracks[0] = TGuiTimeline(C).Model.Tracks[1]) AND
            (TGuiTimeline(C).Model.Tracks[1].Kind = gtkEffect) AND TGuiTimeline(C).Model.Tracks[1].EffectiveLocked AND
            (TGuiTimeline(C).Model.Tracks[1].Items[0].Caption = 'Grade'), 'XML creates child effects under a video track');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<thumbnaillist thumbnailWidth="96" thumbnailHeight="54" selectedIndex="1">' +
          '<item caption="Lake"/><item caption="Coast"/></thumbnaillist>');
        try
          Check((C IS TGuiThumbnailList) AND (TGuiThumbnailList(C).ThumbnailWidth = 96) AND (TGuiThumbnailList(C).ThumbnailHeight = 54) AND
            (TGuiThumbnailList(C).SelectedIndex = 1) AND (TGuiThumbnailList(C)[1].Caption = 'Coast'), 'XML loads a thumbnail gallery');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<imagelistbox editable="true" items="Logo|Camera" itemHeight="34" selectedIndex="1">' +
          '<column kind="visibility" width="22"/><column kind="image" width="50"/><column kind="text"/><column kind="badge" width="38"/></imagelistbox>');
        try
          Check((C IS TGuiImageListBox) AND (TGuiImageListBox(C).Columns.Count = 4) AND (TGuiImageListBox(C).Columns[0].Clickable) AND
            (TGuiImageListBox(C).Columns[1].Kind = gicImage) AND (TGuiImageListBox(C).Columns[2].Width = 0) AND
            (TGuiImageListBox(C).SelectedIndex = 1) AND TGuiImageListBox(C).Editable, 'XML creates an editable image list with ordered columns and rows');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<designer surfaceWidth="1280" surfaceHeight="720" zoom="0.5" showGrid="false" ' +
          'gridSize="10" snapEnabled="false" offsetX="30" showRulers="true"><guide orientation="vertical" position="96.5"/>' +
          '<element name="Title" kind="text" x="100" y="40" width="200" height="80" ' +
          'locked="true" selected="true" opacity="0.5" preventOverlap="true" imageMode="contain"/></designer>');
        try
          Check((C IS TGuiDesignerSurface) AND (TGuiDesignerSurface(C).Model.Count = 1) AND
            (TGuiDesignerSurface(C).SurfaceWidth = 1280) AND (TGuiDesignerSurface(C).Zoom = 0.5) AND
            (TGuiDesignerSurface(C).ViewOffset.X = 30) AND (TGuiDesignerSurface(C).SnapOptions = []) AND
            NOT TGuiDesignerSurface(C).ShowGrid, 'XML creates a configured designer surface');
          Check((TGuiDesignerSurface(C).Model[0].Kind = gdeText) AND TGuiDesignerSurface(C).Model[0].Locked AND
            TGuiDesignerSurface(C).Model[0].Selected AND TGuiDesignerSurface(C).Model[0].PreventOverlap AND
            (TGuiDesignerSurface(C).Model[0].Opacity = 0.5) AND (TGuiDesignerSurface(C).Model[0].Bounds.Left = 100),
            'XML preserves designer elements and editing flags');
          Check(TGuiDesignerSurface(C).ShowRulers AND (TGuiDesignerSurface(C).Model.GuideCount = 1) AND
            (TGuiDesignerSurface(C).Model.Guides[0].Orientation = goVertical) AND (TGuiDesignerSurface(C).Model.Guides[0].Position = 96.5),
            'XML defines exact guide coordinates alongside elements');
        finally
          C.Free;
        end;
        C:=Loader.LoadFromString('<ledmatrix text="ON AIR" columnCount="29" dotShape="square" dotSize="0.5" glow="0.2" ' +
          'autoScroll="true" scrollSpeed="15" textAlign="left" brightness="0.75" activeColor="#EF5032" showInactive="false"/>');
        try
          Check((C IS TGuiLEDMatrix) AND (TGuiLEDMatrix(C).TextColumns = 35) AND TGuiLEDMatrix(C).Overflow AND
            (TGuiLEDMatrix(C).DotShape = glsSquare) AND (TGuiLEDMatrix(C).DotSize = 0.5) AND (TGuiLEDMatrix(C).Brightness = 0.75) AND
            (TGuiLEDMatrix(C).TextHorizontalAlign = ghtaLeft) AND TGuiLEDMatrix(C).AutoScroll AND (TGuiLEDMatrix(C).ScrollSpeed = 15) AND
            (TGuiLEDMatrix(C).ActiveColor.R = $EF) AND NOT TGuiLEDMatrix(C).ShowInactive, 'XML configures LED matrix');
        finally
          C.Free;
        end;
        RejectTabXml('<ledmatrix dotShape="triangle"/>', 'XML rejects invalid LED shape');
        RejectTabXml('<ledmatrix columnCount="0"/>', 'XML rejects zero LED columns');
        RejectTabXml('<ledmatrix glow="1.5"/>', 'XML rejects excessive LED glow');
        C:=Loader.LoadFromString('<segmentdisplay text="12.3" digitCount="3" displayType="16" brightness="0.5" ' +
          'showInactive="false" lampTest="true" segmentThickness="0.06" digitSpacing="0.2" slant="0"/>');
        try
          Check((C IS TGuiSegmentDisplay) AND (TGuiSegmentDisplay(C).DisplayType = gsdSixteen) AND
            (TGuiSegmentDisplay(C).Text = '12.3') AND (TGuiSegmentDisplay(C).DigitCount = 3) AND
            (TGuiSegmentDisplay(C).Brightness = 0.5) AND NOT TGuiSegmentDisplay(C).ShowInactive AND
            TGuiSegmentDisplay(C).LampTest AND NOT TGuiSegmentDisplay(C).Overflow, 'XML configures a segment display');
        finally
          C.Free;
        end;
        RejectTabXml('<segmentdisplay displayType="12"/>', 'XML rejects invalid segment type');
        RejectTabXml('<segmentdisplay digitCount="0"/>', 'XML rejects invalid segment cell count');
        RejectTabXml('<segmentdisplay brightness="2"/>', 'XML rejects invalid segment brightness');
        RejectTabXml('<segmentdisplay slant="-1"/>', 'XML rejects invalid segment slant');
        RejectTabXml('<segmentdisplay segmentThickness="0"/>', 'XML rejects invalid segment thickness');
        RejectTabXml('<segmentdisplay digitSpacing="bad"/>', 'XML rejects malformed segment spacing');
        RejectTabXml('<designer surfaceWidth="0"/>', 'XML rejects invalid designer size');
        RejectTabXml('<designer zoom="0"/>', 'XML rejects invalid designer zoom');
        RejectTabXml('<designer gridSize="-1"/>', 'XML rejects invalid designer grid');
        RejectTabXml('<designer><element width="-1"/></designer>', 'XML rejects invalid element bounds');
        RejectTabXml('<designer><element opacity="2"/></designer>', 'XML rejects invalid element opacity');
        RejectTabXml('<designer><element kind="wrong"/></designer>', 'XML rejects unknown designer element kinds');
        RejectTabXml('<designer><element imageMode="wrong"/></designer>', 'XML rejects unknown designer image modes');
        RejectTabXml('<designer><button/></designer>', 'XML rejects unsupported designer children');
        RejectTabXml('<timeline><track><subtrack><subtrack/></subtrack></track></timeline>', 'XML rejects nested subtracks');
        RejectTabXml('<timeline duration="-1"/>', 'XML rejects negative timeline duration');
        RejectTabXml('<timeline pixelsPerSecond="0"/>', 'XML rejects invalid timeline zoom');
        RejectTabXml('<timeline rulerFormat="wrong"/>', 'XML rejects invalid timeline ruler');
        RejectTabXml('<timeline><track kind="wrong"/></timeline>', 'XML rejects invalid timeline track kind');
        RejectTabXml('<timeline><track><clip duration="-1"/></track></timeline>', 'XML rejects invalid clip duration');
        RejectTabXml('<timeline duration="500"><track><clip duration="1000"/></track></timeline>', 'XML rejects clips beyond timeline');
        RejectTabXml('<timeline><button/></timeline>', 'XML rejects unsupported timeline child');
        RejectTabXml('<vumeter limiterDecibels="bad"/>', 'XML rejects a malformed limiter threshold');
        RejectTabXml('<vumeter channelCount="0"/>', 'XML rejects empty VU channels');
        RejectTabXml('<vumeter level0="bad"/>', 'XML rejects malformed VU level');
        RejectTabXml('<vumeter releaseRate="-1"/>', 'XML rejects negative VU release rate');
        RejectTabXml('<vumeter peakHoldTime="4294967296"/>', 'XML rejects overflowing VU hold time');
        RejectTabXml('<vumeter minDecibels="0" maxDecibels="0"/>', 'XML rejects empty VU range');
        RejectTabXml('<vumeter warningDecibels="-3" criticalDecibels="-12"/>', 'XML rejects unordered VU thresholds');
        RejectTabXml('<vumeter orientation="diagonal"/>', 'XML rejects invalid VU orientation');
        RejectTabXml('<vumeter clipBorderStyle="triangle"/>', 'XML rejects unknown VU border styles');
        RejectTabXml('<vumeter clipBorderColor="#12zz89"/>', 'XML rejects malformed VU colors');
        Check((FXmlParent.Children[0].Children[7] IS TGuiSpeedButton) AND
          TGuiSpeedButton(FXmlParent.Children[0].Children[7]).Down AND
          TGuiSpeedButton(FXmlParent.Children[0].Children[7]).Checkable AND
          TGuiSpeedButton(FXmlParent.Children[0].Children[7]).AllowAllUp AND
          (TGuiSpeedButton(FXmlParent.Children[0].Children[7]).GroupIndex=3),
          'XML creates and configures a speed button');
        Check((FXmlParent.Children[0].Children[8] IS TGuiTabButton) AND
          TGuiTabButton(FXmlParent.Children[0].Children[8]).Down AND
          TGuiTabButton(FXmlParent.Children[0].Children[8]).Checkable AND
          (TGuiTabButton(FXmlParent.Children[0].Children[8]).GroupIndex=1),
          'XML tab button retains exclusive defaults');
        Check((FXmlParent.Children[0].Children[9] IS TGuiRadioButton) AND
          NOT TGuiRadioButton(FXmlParent.Children[0].Children[9]).Checked AND
          TGuiRadioButton(FXmlParent.Children[0].Children[10]).Checked AND
          (TGuiRadioButton(FXmlParent.Children[0].Children[10]).GroupName='xml'),
          'XML radio state is exclusive after attachment to parent');
        Check((FXmlParent.Children[0].Children[11] IS TGuiRadioGroup) AND
          (TGuiRadioGroup(FXmlParent.Children[0].Children[11]).Items.Count=3) AND
          (TGuiRadioGroup(FXmlParent.Children[0].Children[11]).ItemIndex=1) AND
          (TGuiRadioGroup(FXmlParent.Children[0].Children[11]).ItemHeight=36),
          'XML creates radio options and selection');
        RejectTabXml('<radiogroup itemHeight="bad"/>','XML rejects malformed radio row height');
        RejectTabXml('<radiogroup itemIndex="bad"/>','XML rejects malformed radio selection');
        Check((FXmlParent.Children[0].Children[12] IS TGuiSlider) AND
          NOT TGuiSlider(FXmlParent.Children[0].Children[12]).Live AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).StepSize=5) AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).MinValue=-20) AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).MaxValue=80) AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).Value=35) AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).Orientation=goVertical) AND
          (TGuiSlider(FXmlParent.Children[0].Children[12]).SnapMode=gsmSnapOnRelease),
          'XML configures slider range, value, orientation and deferred stepping');
        RejectTabXml('<slider orientation="diagonal"/>','XML rejects invalid slider orientation');
        RejectTabXml('<slider minValue="bad"/>','XML rejects malformed slider minimum');
        RejectTabXml('<slider maxValue="bad"/>','XML rejects malformed slider maximum');
        RejectTabXml('<slider value="bad"/>','XML rejects malformed slider value');
        RejectTabXml('<slider stepSize="bad"/>','XML rejects malformed slider step');
        RejectTabXml('<slider stepSize="-1"/>','XML rejects negative slider step');
        RejectTabXml('<slider snapMode="bad"/>','XML rejects unknown slider snap mode');
        Check((FXmlParent.Children[0].Children[13] IS TGuiRoundButton) AND
          (TGuiRoundButton(FXmlParent.Children[0].Children[13]).Radius=7),
          'XML configures round button radius');
        Check((FXmlParent.Children[0].Children[14] IS TGuiKnob) AND
          (TGuiKnob(FXmlParent.Children[0].Children[14]).InputMode=gkiHorizontal) AND
          (TGuiKnob(FXmlParent.Children[0].Children[14]).StartAngle=180) AND
          (TGuiKnob(FXmlParent.Children[0].Children[14]).EndAngle=360) AND
          (TGuiKnob(FXmlParent.Children[0].Children[14]).DragDistance=200) AND
          TGuiKnob(FXmlParent.Children[0].Children[14]).Wrap AND
          NOT TGuiKnob(FXmlParent.Children[0].Children[14]).Live,
          'XML configures knob angles, input mode and drag behavior');
        RejectTabXml('<knob startAngle="bad"/>','XML rejects malformed knob start angle');
        RejectTabXml('<knob endAngle="bad"/>','XML rejects malformed knob end angle');
        RejectTabXml('<knob dragDistance="bad"/>','XML rejects malformed knob drag distance');
        RejectTabXml('<knob dragDistance="0"/>','XML rejects zero knob drag distance');
        RejectTabXml('<knob startAngle="180" endAngle="180"/>','XML rejects empty knob arc');
        Check((FXmlParent.Children[0].Children[15] IS TGuiCheckListBox) AND
          (TGuiCheckListBox(FXmlParent.Children[0].Children[15]).Items.Count=3) AND
          TGuiCheckListBox(FXmlParent.Children[0].Children[15]).Checked[0] AND
          (TGuiCheckListBox(FXmlParent.Children[0].Children[15]).State[1]=gcbGrayed) AND
          NOT TGuiCheckListBox(FXmlParent.Children[0].Children[15]).ItemEnabled[1] AND
          (TGuiCheckListBox(FXmlParent.Children[0].Children[15]).SelectedIndex=1) AND
          TGuiCheckListBox(FXmlParent.Children[0].Children[15]).AllowGrayed AND
          (TGuiCheckListBox(FXmlParent.Children[0].Children[15]).ItemHeight=36),
          'XML configures checklist rows, states, enabled flags and selection');
        Check((FXmlParent.Children[0].Children[16] IS TGuiSwitchListBox) AND
          TGuiSwitchListBox(FXmlParent.Children[0].Children[16]).Checked[0] AND
          NOT TGuiSwitchListBox(FXmlParent.Children[0].Children[16]).ItemEnabled[1] AND
          (TGuiSwitchListBox(FXmlParent.Children[0].Children[16]).ThumbPosition[0]=1),
          'XML configures switch-list rows and states');
        Check((FXmlParent.Children[0].Children[17] IS TGuiDelayButton) AND
          (TGuiDelayButton(FXmlParent.Children[0].Children[17]).Delay=1500) AND
          TGuiDelayButton(FXmlParent.Children[0].Children[17]).Checked AND
          (TGuiDelayButton(FXmlParent.Children[0].Children[17]).Progress=1),
          'XML configures delay button interval and checked state');
        Check((FXmlParent.Children[0].Children[18] IS TGuiRangeSlider) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).LowerValue=10) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).UpperValue=60) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).MinValue=-20) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).MaxValue=80) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).StepSize=5) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).SnapMode=gsmSnapOnRelease) AND
          NOT TGuiRangeSlider(FXmlParent.Children[0].Children[18]).Live AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).Orientation=goVertical) AND
          (TGuiRangeSlider(FXmlParent.Children[0].Children[18]).ActiveThumb=grtUpper),
          'XML configures range slider endpoints, orientation and drag policy');
        RejectTabXml('<rangeslider minValue="bad"/>','XML rejects malformed range minimum');
        RejectTabXml('<rangeslider maxValue="bad"/>','XML rejects malformed range maximum');
        RejectTabXml('<rangeslider lowerValue="bad"/>','XML rejects malformed lower endpoint');
        RejectTabXml('<rangeslider upperValue="bad"/>','XML rejects malformed upper endpoint');
        RejectTabXml('<rangeslider stepSize="bad"/>','XML rejects malformed range step');
        RejectTabXml('<rangeslider stepSize="-1"/>','XML rejects negative range step');
        RejectTabXml('<rangeslider orientation="bad"/>','XML rejects invalid range orientation');
        RejectTabXml('<rangeslider snapMode="bad"/>','XML rejects invalid range snap mode');
        RejectTabXml('<rangeslider activeThumb="bad"/>','XML rejects invalid range active thumb');
        Check((FXmlParent.Children[0].Children[19] IS TGuiWheelPicker) AND
          (TGuiWheelPicker(FXmlParent.Children[0].Children[19]).Items.Count=3) AND
          (TGuiWheelPicker(FXmlParent.Children[0].Children[19]).ItemIndex=1) AND
          (TGuiWheelPicker(FXmlParent.Children[0].Children[19]).VisibleItemCount=3) AND
          NOT TGuiWheelPicker(FXmlParent.Children[0].Children[19]).Wrap AND
          NOT TGuiWheelPicker(FXmlParent.Children[0].Children[19]).FlickEnabled AND
          (TGuiWheelPicker(FXmlParent.Children[0].Children[19]).Deceleration=30) AND
          (TGuiWheelPicker(FXmlParent.Children[0].Children[19]).SettleDuration=200),
          'XML configures wheel items, selection, wrapping and motion');
        RejectTabXml('<wheelpicker deceleration="bad"/>','XML rejects malformed wheel deceleration');
        RejectTabXml('<wheelpicker deceleration="0"/>','XML rejects zero wheel deceleration');
        RejectTabXml('<wheelpicker visibleItemCount="4"/>','XML rejects even wheel row count');
        RejectTabXml('<wheelpicker visibleItemCount="103"/>','XML rejects oversized wheel row count');
        RejectTabXml('<wheelpicker wrap="bad"/>','XML rejects invalid wheel wrap policy');
        RejectTabXml('<wheelpicker settleDuration="-1"/>','XML rejects negative wheel settling duration');
        RejectTabXml('<wheelpicker settleDuration="4294967296"/>','XML rejects overflowing wheel settling duration');
        Check((FXmlParent.Children[0].Children[20] IS TGuiSpinEdit) AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Value=35) AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Text='35') AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).MinValue=-20) AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).MaxValue=120) AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Increment=5) AND
          TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Wrap AND
          TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Live AND
          NOT TGuiSpinEdit(FXmlParent.Children[0].Children[20]).Editable AND
          NOT TGuiSpinEdit(FXmlParent.Children[0].Children[20]).AutoRepeat AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).RepeatDelay=250) AND
          (TGuiSpinEdit(FXmlParent.Children[0].Children[20]).RepeatInterval=150),
          'XML configures numeric spin state independently of caption');
        RejectTabXml('<spinedit value="bad"/>','XML rejects malformed spin value');
        RejectTabXml('<spinedit minValue="-2147483649"/>','XML rejects overflowing spin minimum');
        RejectTabXml('<spinedit maxValue="2147483648"/>','XML rejects overflowing spin maximum');
        RejectTabXml('<spinedit increment="0"/>','XML rejects zero spin increment');
        RejectTabXml('<spinedit repeatDelay="-1"/>','XML rejects negative spin repeat delay');
        RejectTabXml('<spinedit repeatInterval="0"/>','XML rejects zero spin repeat interval');
        RejectTabXml('<spinedit repeatInterval="4294967296"/>','XML rejects overflowing spin repeat interval');
        Check((FXmlParent.Children[0].Children[21] IS TGuiComboBox) AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).Items.Count=5) AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).SelectedIndex=3) AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).ItemHeight=24) AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).DropDownCount=4) AND
          TGuiComboBox(FXmlParent.Children[0].Children[21]).Editable AND
          TGuiComboBox(FXmlParent.Children[0].Children[21]).AutoComplete AND
          TGuiComboBox(FXmlParent.Children[0].Children[21]).SearchCaseSensitive AND
          NOT TGuiComboBox(FXmlParent.Children[0].Children[21]).TypeAhead AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).TypeAheadTimeout=250) AND
          (TGuiComboBox(FXmlParent.Children[0].Children[21]).Text='Draft'),
          'XML configures combo items, selection and popup row sizing');
        RejectTabXml('<combobox itemHeight="bad"/>','XML rejects malformed combo row height');
        RejectTabXml('<combobox itemHeight="0"/>','XML rejects zero combo row height');
        RejectTabXml('<combobox dropDownCount="0"/>','XML rejects zero combo popup row count');
        RejectTabXml('<combobox selectedIndex="bad"/>','XML rejects malformed combo selection');
        RejectTabXml('<combobox typeAheadTimeout="0"/>','XML rejects zero combo search timeout');
        RejectTabXml('<combobox typeAheadTimeout="4294967296"/>','XML rejects overflowing combo search timeout');
        XmlTab:=TGuiTabControl(FXmlParent.Children[0].Children[22]);
        Check(TGuiButton(FXmlParent.Children[0].Children[23]).AutoRepeat AND
          (TGuiButton(FXmlParent.Children[0].Children[23]).RepeatDelay=450) AND
          (TGuiButton(FXmlParent.Children[0].Children[23]).RepeatInterval=120) AND
          (TGuiButton(FXmlParent.Children[0].Children[23]).PressAndHoldInterval=950),
          'XML configures button repeat timing');
        RejectTabXml('<button pressAndHoldInterval="0"/>','XML rejects zero button hold interval');
        XmlDialog:=TGuiDialog(Loader.LoadFromString('<dialog desktopOnDemand="true"/>'));
        try
          Check(XmlDialog.DesktopOnDemand, 'XML enables on-demand desktop presentation');
        finally
          XmlDialog.Free;
        end;
        XmlBar:=TGuiToolBar(Loader.LoadFromString(
          '<toolbar width="200" height="120" orientation="vertical" spacing="7" autoSizeToContent="false">' +
          '<speedbutton width="60" height="24"/><separator width="80" height="3" orientation="horizontal" thickness="2"/>' +
          '<edit width="100" height="24"/></toolbar>'));
        try
          XmlBar.Arrange(XmlBar.Bounds);
          Check((XmlBar.Orientation=goVertical) AND (XmlBar.Spacing=7) AND NOT XmlBar.AutoSizeToContent AND
            (XmlBar.Children[2].Bounds.Top>=XmlBar.Children[1].Bounds.Top+XmlBar.Children[1].Bounds.Height+7),
            'XML vertical toolbar arranges embedded controls with configured spacing');
          Check((TGuiSeparator(XmlBar.Children[1]).Thickness=2) AND
            (TGuiSeparator(XmlBar.Children[1]).Orientation=goHorizontal),
            'XML configures separator orientation and thickness');
        finally
          XmlBar.Free;
        end;
        RejectTabXml('<toolbar orientation="diagonal"/>','XML rejects unknown toolbar orientation');
        RejectTabXml('<toolbar spacing="bad"/>','XML rejects malformed toolbar spacing');
        RejectTabXml('<separator orientation="diagonal"/>','XML rejects unknown separator orientation');
        RejectTabXml('<separator thickness="-1"/>','XML rejects negative separator thickness');
        RejectTabXml('<button repeatInterval="0"/>','XML rejects zero button repeat interval');
        RejectTabXml('<button repeatDelay="-1"/>','XML rejects negative button repeat delay');
        RejectTabXml('<button repeatDelay="4294967296"/>','XML rejects overflowing button repeat delay');
        RejectTabXml('<button repeatInterval="4294967296"/>','XML rejects overflowing button repeat interval');
        RejectTabXml('<button pressAndHoldInterval="4294967296"/>','XML rejects overflowing button hold interval');
        RejectTabXml('<delaybutton autoRepeat="true"/>','XML rejects repeating hold-to-confirm button');
        Check((XmlTab.Items.Count=4) AND (XmlTab.SelectedIndex=2) AND NOT XmlTab.TabEnabled[1] AND
          (XmlTab.TabHeight=28) AND (XmlTab.TabWidth=120) AND (XmlTab.MinTabWidth=100) AND
          (XmlTab.ScrollOffset>0) AND (XmlTab.TabPosition=gtpBottom) AND
          (XmlTab.HeaderViewport.Top=XmlTab.AbsoluteBounds.Top+12),
          'XML configures tab state, sizing, position and selection reveal');
        XmlTab:=TGuiTabControl(Loader.LoadFromString('<tabcontrol items="A|B" tabEnabled="false|true"/>'));
        try
          Check((XmlTab.SelectedIndex=1) AND (XmlTab.TabWidth=0) AND (XmlTab.MinTabWidth=0),
          'XML tab defaults select first enabled tab and retain equal widths');
          finally
            XmlTab.Free;
          end;
        XmlTab:=TGuiTabControl(Loader.LoadFromString('<tabcontrol items="A|B" tabEnabled="false|false"/>'));
        try
          Check(XmlTab.SelectedIndex=-1,'XML all-disabled tabs remain unselected');
        finally
          XmlTab.Free;
        end;
        XmlTab:=TGuiTabControl(Loader.LoadFromString('<tabcontrol width="200" items="A|B|C" tabWidth="100" selectedIndex="-1" scrollOffset="9999"/>'));
        try
          Check((XmlTab.SelectedIndex=-1) AND (XmlTab.ScrollOffset=XmlTab.MaxScrollOffset),
          'XML supports explicit tab deselection and clamped initial scroll');
          finally
            XmlTab.Free;
          end;
        XmlTab:=TGuiTabControl(Loader.LoadFromString('<tabcontrol/>'));
        try
          Check((XmlTab.Items.Count=0) AND (XmlTab.SelectedIndex=-1),
          'XML empty tab control retains empty selection');
          finally
            XmlTab.Free;
          end;
        RejectTabXml('<tabcontrol items="A|B" tabEnabled="true"/>','XML rejects mismatched tab enabled flags');
        RejectTabXml('<tabcontrol items="A" tabEnabled="maybe"/>','XML rejects malformed tab enabled flags');
        RejectTabXml('<tabcontrol tabHeight="0"/>','XML rejects nonpositive tab height');
        RejectTabXml('<tabcontrol tabPosition="sideways"/>','XML rejects unknown tab position');
        XmlTab:=TGuiTabControl(Loader.LoadFromString(
          '<tabcontrol items="A|Long caption" autoSizeTabs="true" itemWidths="80|0" dragScroll="false" ' +
          'flickEnabled="false" deceleration="1800"/>'));
        try
          Check(XmlTab.AutoSizeTabs AND (XmlTab.ItemWidths[0]=80) AND (XmlTab.ItemWidths[1]=0) AND
          NOT XmlTab.DragScroll AND NOT XmlTab.FlickEnabled AND (XmlTab.Deceleration=1800),
          'XML configures per-tab widths and drag/flick policy');
          finally
            XmlTab.Free;
          end;
        RejectTabXml('<tabcontrol deceleration="0"/>','XML rejects nonpositive tab deceleration');
        RejectTabXml('<tabcontrol items="A|B" itemWidths="80"/>','XML rejects mismatched per-tab widths');
        RejectTabXml('<tabcontrol items="A" itemWidths="-1"/>','XML rejects negative per-tab widths');
        RejectTabXml('<tabcontrol items="A" itemWidths="bad"/>','XML rejects malformed per-tab widths');
        RejectTabXml('<tabcontrol tabWidth="-1"/>','XML rejects negative tab width');
        RejectTabXml('<tabcontrol minTabWidth="bad"/>','XML rejects malformed minimum tab width');
        RejectTabXml('<tabcontrol scrollOffset="bad"/>','XML rejects malformed tab scroll offset');
        RejectTabXml('<panel><label/><tabcontrol tabWidth="-1"/></panel>',
          'Failed child configuration removes the partial XML tree from its parent');
        ApplyTheme;
      finally
        Loader.Free;
      end;
      {$ENDIF}
    end;
  end;
end;

procedure TTestLab.CollectCoverage(AControl: TGuiControl);
var I: Integer;
begin
  FCoverage.Add(AControl.ClassName);
  for I:=0 to AControl.ChildCount - 1 do CollectCoverage(AControl.Children[I]);
end;

procedure TTestLab.Check(ACondition: Boolean; const AMessage: String);
var Line: String;
begin
  if ACondition then
  begin
    Inc(FPasses);
    Line:='PASS: ';
  end
  else
  begin
    Inc(FFailures);
    Line:='FAIL: ';
  end;
  Line:=Line + AMessage;
  FReport.Add(Line);
  Writeln(Line);
  if Assigned(FResults) then FResults.Lines.Add(Line);
end;

procedure TTestLab.RunChecks;
var
  Prompt: TGuiDialog;
  Names: TStringList;
  I: Integer;
  Layer: TGuiLayerKind;
begin
  FPasses:=0;
  FFailures:=0;
  FReport.Clear;
  FResults.ClearLines;
  FCoverage.Clear;
  { These dialogs are created on demand by the page actions. }
  for I:=80 to 84 do
  begin
    Prompt:=CreateLabPrompt(I);
    try
      CollectCoverage(Prompt);
    finally
      Prompt.Free;
    end;
  end;
  for Layer:=Low(TGuiLayerKind) to High(TGuiLayerKind) do CollectCoverage(FHost.Context.Layers[Layer]);
  Names:=TStringList.Create;
  try
    Names.CommaText:=EXPECTED_CLASSES;
    for I:=0 to Names.Count - 1 do Check(FCoverage.IndexOf(Names[I]) >= 0, 'Gallery includes ' + Names[I]);
  finally
    Names.Free;
  end;
  RunLabChecks(Check);
  Check(FResources.FindRegion('atlas') <> nil, 'SDL atlas registered');
  Check(FFonts.FindFont('large').MeasureText('ABC').Width > FFonts.FindFont('body').MeasureText('ABC').Width, 'Font roles use distinct sizes');
  Log(Format('Automated checks finished: %d passed, %d failed. Manual results unchanged.', [FPasses, FFailures]));
end;

procedure TTestLab.ExportReport(const AFileName: String);
var
  Report: TStringList;
  I: Integer;
begin
  Report:=TStringList.Create;
  try
    Report.Add('PasSDL3-GUI Test Lab / ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
    {$IFDEF FPC}
    Report.Add('Compiler: FPC / UTF-8 String');
    {$ELSE}
    Report.Add('Compiler: Delphi / UTF-16 String');
    {$ENDIF}
    Report.Add(Format('Automated results: %d PASS, %d FAIL', [FPasses, FFailures]));
    if FReport.Count = 0 then Report.Add('Automated checks: NOT RUN');
    Report.AddStrings(FReport);
    Report.Add('');
    Report.Add('Manual observations (not inferred from automated checks):');
    for I:=0 to LAB_PAGE_COUNT - 1 do Report.Add(PAGE_NAMES[I] + ': ' + FManual[I]);
    Report.Add('');
    Report.Add('Manual notes:');
    Report.Add(FNotes.Text);
    Report.Add('');
    Report.Add('Known limits: native IME candidate behavior and real-device interactions need separate review.');
    Report.Add('XML is Delphi-only. Frame timings are observations, not benchmark assertions.');
    Report.SaveToFile(AFileName);
  finally
    Report.Free;
  end;
  Log('Report exported: ' + AFileName);
end;

procedure TTestLab.Render;
var Started: UInt64;
begin
  if FCurrentPage = 10 then FTransform.UpdateCommands;
  if FCurrentPage = 29 then FVectorDemo.Sync;
  FHost.Profiling:=FCurrentPage = 8;
  if FHost.Profiling then FInspectorDemo.Activate(FPages[8].ScrollY + FPages[8].Bounds.Height > FInspectorDemo.Bounds.Top);
  Started:=SDL_GetPerformanceCounter;
  SDL_SetRenderDrawColor(FRenderer, 15, 18, 23, 255);
  SDL_RenderClear(FRenderer);
  FHost.Render;
  FRenderMs:=(SDL_GetPerformanceCounter - Started) * 1000.0 / SDL_GetPerformanceFrequency;
end;

procedure TTestLab.Tick;
var
  NowTime: UInt64;
  Focus, Hover, Capture: String;
  Stats: TGuiFrameStats;
begin
  while FClosedDialogs.Count > 0 do
  begin
    TObject(FClosedDialogs[0]).Free;
    FClosedDialogs.Delete(0);
  end;
  NowTime:=TThread.GetTickCount64;
  if Assigned(FJob) then UpdateLabProgress(FJob, NowTime - FJobStart);
  FMixer.UpdateDemo(NowTime);
  FCurves.Tick(NowTime);
  if (FCurrentPage = 3) AND FAnimate then FPlots.Tick(NowTime);
  if FCurrentPage = 31 then
  begin
    FWallCPUText.Caption:=FormatFloat('0"%"', FWallCPU.DisplayValue);
    FWallRAMText.Caption:=FormatFloat('"RAM "0"%"', FWallRAM.DisplayValue);
  end;
  FTimelineDemo.SyncView;
  if FAnimate then FScope.SweepAngle:=((NowTime - FStarted) MOD 6000) * 0.06;
  if NowTime - FLastStatus < 250 then Exit;
  FLastStatus:=NowTime;
  if (FCurrentPage = 8) AND FHost.Profiling then
  begin
    FInspectorDemo.Refresh;
    Stats:=FHost.FrameStats;
    FFrameTiming.Caption:=Format('Frame %.2f ms    Layout %.2f    Paint %.2f    Raster %.2f    Submit %.2f    Transfer %.2f',
      [Stats.TimeNS[grpFrame] / 1E6, Stats.TimeNS[grpLayout] / 1E6, Stats.TimeNS[grpPaint] / 1E6,
       Stats.TimeNS[grpRaster] / 1E6, Stats.TimeNS[grpSubmit] / 1E6, Stats.TimeNS[grpTransfer] / 1E6]);
    FFrameCounts.Caption:=Format('%d controls    %d layout passes    %d primitives    %d batches    %d uploads    %d readbacks',
      [Stats.ControlCount, Stats.LayoutPasses, Stats.Primitives, Stats.Batches, Stats.Uploads, Stats.Readbacks]);
    FFrameResources.Caption:=Format('%d text textures    %d hits    %d misses    %d evictions    %.2f MiB resident    %.2f MiB peak',
      [Stats.TextTextures, Stats.CacheHits, Stats.CacheMisses, Stats.Evictions,
       (Stats.TextureBytes + Stats.SurfaceBytes) / 1048576, Stats.PeakBytes / 1048576]);
  end;
  Focus:='none';
  Hover:='none';
  Capture:='none';
  if Assigned(FHost.Context.FocusedControl) then Focus:=FHost.Context.FocusedControl.Name;
  if Assigned(FHost.Context.HoveredControl) then Hover:=FHost.Context.HoveredControl.Name;
  if Assigned(FHost.Context.CapturedControl) then Capture:=FHost.Context.CapturedControl.Name;
  FStatus.Caption:=Format('Render %.2f ms | Events %d | Focus: %s | Hover: %s | Capture: %s | Cache hits %d',
    [FRenderMs, FEvents, Focus, Hover, Capture, FFonts.FindFont('body').CacheHits]);
end;

function TTestLab.CommandValue(const AName: String): String;
var I: Integer;
Prefix: String;
begin
  Result:='';
  Prefix:='-' + AName + '=';
  for I:=1 to ParamCount do if Pos(Prefix, ParamStr(I)) = 1 then Result:=Copy(ParamStr(I), Length(Prefix) + 1, MaxInt);
end;

function TTestLab.Run: Boolean;
var
  Event: TSDL_Event;
  MenuEvent, GameInput: TGuiEvent;
  WindowA, WindowB: TGuiDialog;
  Draft: TGuiEdit;
  SavedTooltipDelay: Cardinal;
  I, J, ActionCode: Integer;
  SelfTest: Boolean;
  CaptureDir, FileName, SavedMemoText: String;
  Surface: PSDL_Surface;
  Path: UTF8String;
  procedure ClickAt(AX, AY: TGuiFloat; AClicks: Byte = 1);
  var
    ClickEvent: TSDL_Event;
  begin
    ClickEvent:=Default(TSDL_Event);
    ClickEvent.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
    ClickEvent.button.windowID:=SDL_GetWindowID(FWindow);
    ClickEvent.button.button:=SDL_BUTTON_LEFT;
    ClickEvent.button.clicks:=AClicks;
    ClickEvent.button.x:=AX;
    ClickEvent.button.y:=AY;
    FHost.ProcessEvent(ClickEvent);
    ClickEvent.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
    FHost.ProcessEvent(ClickEvent);
  end;
  procedure CheckVectorAnimation;
  var
    R: TGuiRect;
    V: TGuiVectorAnimation;
    Input: TGuiEvent;
    procedure Press(C: TGuiControl; Fraction: Single = 0.5);
    begin
      R:=C.AbsoluteBounds;
      ClickAt(R.Left + R.Width * Fraction, R.Top + R.Height / 2);
    end;
  begin
    V:=FVectorDemo.Mark;
    Press(FVectorDemo.PlayButton);
    Check(NOT V.Playing, 'Pause the vector entrance');
    R:=FVectorDemo.Timeline.AbsoluteBounds;
    Input:=Default(TGuiEvent);
    Input.Kind:=gekMouseDown;
    Input.Button:=gmbLeft;
    Input.Position:=GuiPoint(R.Left + R.Width * 0.2, R.Top + R.Height / 2);
    FHost.Context.ProcessEvent(Input);
    Render;
    Input.Handled:=False;
    Input.Kind:=gekMouseMove;
    Input.Position:=GuiPoint(R.Left + R.Width * 0.55, R.Top + R.Height / 2);
    FHost.Context.ProcessEvent(Input);
    Render;
    Check((FHost.Context.CapturedControl = FVectorDemo.Timeline) AND (V.Position > 1500), 'Scrub continuously across repaint');
    Input.Handled:=False;
    Input.Kind:=gekMouseUp;
    FHost.Context.ProcessEvent(Input);
    Check(NOT V.Playing AND (V.Position > 1500) AND (V.Position < 1800), 'Seek into the vector light sweep');
    Press(FVectorDemo.SizeSlider, 0.3);
    Check(V.Bounds.Width < 200, 'Resize the paused vector artwork');
    Press(FVectorDemo.Palette, 0.86);
    Check((FVectorDemo.Palette.SelectedIndex = 2) AND NOT V.Playing AND (V.Position > 1500), 'Recolour without resetting playback');
    Press(FVectorDemo.RepeatLight, 0.06);
    Check((V.LoopDuration = 0) AND NOT FVectorDemo.SweepButton.Enabled, 'Disable the repeating light pass');
    Press(FVectorDemo.RepeatLight, 0.06);
    Press(FVectorDemo.Palette, 0.14);
    FVectorDemo.SizeSlider.Value:=78;
    Press(FVectorDemo.PlayButton);
    Check(V.Playing AND (V.Position > 1500) AND (V.LoopDuration > 0), 'Resume from the scrubbed frame');
    Press(FVectorDemo.ReplayButton);
    Check(V.Playing AND (V.Position = 0), 'Restart the entrance from the first frame');
    Press(FVectorDemo.SweepButton);
    Check(NOT V.Playing AND (V.Position = 1650), 'Jump to the light sweep bookmark');
    FHost.Context.CancelInput;
    Render;
  end;
  procedure CheckChat;
  var
    N: Integer;
    S: String;
    E: TGuiEvent;
    R: TGuiRect;
    EmojiHeight: TGuiFloat;
  begin
    N:=FChatDemo.Chat.MessageCount;
    R:=FChatDemo.Draft.AbsoluteBounds;
    ClickAt(R.Left + 20, R.Top + 18);
    Check(FHost.Context.FocusedControl = FChatDemo.Picker.Search, 'Composer smile opens emoji search');
    FChatDemo.Picker.SelectedIndex:=0;
    S:=FChatDemo.Picker.SelectedEmoji;
    FChatDemo.Picker.PickSelected;
    Check((S <> '') AND (FChatDemo.Draft.Text = S) AND (FHost.Context.FocusedControl = FChatDemo.Draft), 'Insert emoji into chat draft');
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=13;
    FHost.Context.ProcessEvent(E);
    Render;
    Check((FChatDemo.Chat.MessageCount = N + 1) AND (FChatDemo.Draft.Text = '') AND
      (FChatDemo.Chat.Messages[N].Text = S), 'Enter sends the emoji message exactly once');
    EmojiHeight:=FChatDemo.Chat.MessageRect(N).Height;
    FChatDemo.Chat.EmojiFontName:='';
    Render;
    Check(EmojiHeight > FChatDemo.Chat.MessageRect(N).Height, 'Emoji-only messages can use a larger font');
    FChatDemo.Chat.EmojiFontName:='emoji-grid';
    Render;
    R:=FChatDemo.Chat.MessageRect(N);
    ClickAt(R.Left + 12, R.Top + 12);
    Check(FChatDemo.Chat.SelectedIndex = N, 'Click the latest outgoing bubble');
    FChatDemo.Chat.ScrollY:=0;
    R:=FChatDemo.ReplyButton.AbsoluteBounds;
    ClickAt(R.Left + 18, R.Top + 12);
    Render;
    Check((FChatDemo.Chat.Messages[N].Status = gcsRead) AND (FChatDemo.Chat.UnreadCount = 1) AND
      (FChatDemo.Chat.ScrollY = 0), 'Simulated reply marks the outgoing message read and preserves scroll');
    FChatDemo.Draft.InsertText('  ');
    Check(NOT FChatDemo.SendButton.Enabled, 'Blank chat drafts cannot be sent');
    FChatDemo.Draft.InsertText('Hello');
    R:=FChatDemo.SendButton.AbsoluteBounds;
    ClickAt(R.Left + 18, R.Top + 12);
    Render;
    Check((FChatDemo.Chat.MessageCount = N + 3) AND (FChatDemo.Chat.UnreadCount = 0) AND
      (FChatDemo.Chat.ScrollY = FChatDemo.Chat.MaxScrollY), 'Send button returns to the latest message');
    FChatDemo.Reset;
    Render;
  end;
  procedure CheckPickers;
  var R: TGuiRect;
  begin
    R:=FPickers.Calendar.DayRect(EncodeDate(2028, 2, 12));
    ClickAt(R.Left + 14, R.Top + 12);
    R:=FPickers.Calendar.DayRect(EncodeDate(2028, 2, 16));
    ClickAt(R.Left + 14, R.Top + 12);
    Check(FPickers.Dates.Text = '2028-02-12 .. 2028-02-16', 'Inline range updates date field');
    FPickers.Dates.DroppedDown:=True;
    Render;
    R:=FPickers.Dates.Calendar.DayRect(EncodeDate(2028, 2, 14));
    ClickAt(R.Left + 14, R.Top + 12);
    R:=FPickers.Dates.Calendar.DayRect(EncodeDate(2028, 2, 18));
    ClickAt(R.Left + 14, R.Top + 12);
    Check((FPickers.Calendar.SelectedDate = EncodeDate(2028, 2, 14)) AND NOT FPickers.Dates.DroppedDown, 'Popup range sync');
    FPickers.Fonts.SelectFont('mono', 20, False, True);
    Check(Assigned(FFonts.FindFont(FPickers.Fonts.PreviewFont)), 'SDL font variant registered');
    FPickers.Fonts.SelectFont('body', 32, True, False);
    Render;
  end;
  procedure CaptureFrame(const AName: String); forward;
  procedure CheckMarkdown;
  var
    Preview: TGuiMarkdown;
    Kinds: set of TGuiMarkdownKind;
    Styles: TGuiMarkdownStyles;
    Levels: set of 1..6;
    Block: TGuiMarkdownElement;
    Run: TGuiMarkdownRun;
    Index, Part, Task, Photos: Integer;
    R: TGuiRect;
    Original: String;
  begin
    Preview:=FMarkdown.Preview;
    Kinds:=[];
    Styles:=[];
    Levels:=[];
    Task:=-1;
    Photos:=0;
    for Index:=0 to Preview.ElementCount - 1 do
    begin
      Block:=Preview.Elements[Index];
      Include(Kinds, Block.Kind);
      if Block.Kind = gmkHeading then Include(Levels, Block.Level);
      if Block.Kind = gmkTask then Task:=Index;
      for Part:=Block.FirstRun to Block.FirstRun + Block.RunCount - 1 do
      begin
        Run:=Preview.Runs[Part];
        Styles:=Styles + Run.Styles;
        if (Run.Image <> '') AND (Preview.RunRect(Part).Height > 110) then Inc(Photos);
      end;
    end;
    Check(Kinds = [Low(TGuiMarkdownKind)..High(TGuiMarkdownKind)], 'All Markdown block types in the sample');
    Check((Levels = [1..6]) AND (Styles = [Low(TGuiMarkdownStyle)..High(TGuiMarkdownStyle)]), 'All heading levels and inline styles');
    Check((Photos = 3) AND (Pos('Alt text for a missing still', Preview.PlainText) > 0), 'Inline, reference and linked images with alt text');
    R:=FMarkdown.Headings.AbsoluteBounds;
    ClickAt(R.Left + R.Width - 12, R.Top + R.Height / 2);
    Check(FMarkdown.Headings.DroppedDown, 'Open the Markdown heading menu');
    Index:=FMarkdown.Headings.Items.IndexOf('Lists and tasks');
    R:=FMarkdown.Headings.PopupBounds;
    ClickAt(R.Left + 18, R.Top + (Index + 0.5) * FMarkdown.Headings.ItemHeight);
    Render;
    Check((FMarkdown.Source.ScrollY > 0) AND (Preview.ScrollY > 0), 'Jump to a heading in both panes');
    if CaptureDir <> '' then
    begin
      CaptureFrame(Format('markdown-lists-theme-%d', [J]));
      FMarkdown.Headings.SelectedIndex:=FMarkdown.Headings.Items.IndexOf('Tables');
      FMarkdown.Headings.AcceptSelection;
      CaptureFrame(Format('markdown-table-theme-%d', [J]));
      FMarkdown.Headings.SelectedIndex:=FMarkdown.Headings.Items.IndexOf('Code');
      FMarkdown.Headings.AcceptSelection;
      CaptureFrame(Format('markdown-code-theme-%d', [J]));
      FMarkdown.Headings.SelectedIndex:=FMarkdown.Headings.Items.IndexOf('Text styles');
      FMarkdown.Headings.AcceptSelection;
      CaptureFrame(Format('markdown-text-theme-%d', [J]));
    end;
    Original:=Preview.Text;
    Check((Task >= 0) AND Preview.ToggleTask(Task) AND (Preview.Text = FMarkdown.Source.Text), 'Markdown task synchronizes with source');
    Preview.Undo;
    Check((Preview.Text = Original) AND (Preview.Text = FMarkdown.Source.Text), 'Markdown preview undo synchronizes with source');
    FMarkdown.Source.SetSelection(0, 0);
    FMarkdown.Source.InsertText('## Draft'#10);
    Check(FMarkdown.Headings.Items.IndexOf('Draft') = 1, 'Editing the source updates the heading menu');
    R:=FMarkdown.Samples.SegmentRect(1);
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check(Pos('# Northern Lights', Preview.Text) = 1, 'Field notes remain available');
    FMarkdown.Samples.SelectedIndex:=0;
    Check((Preview.Text = '## Draft'#10 + Original) AND (FMarkdown.Source.Text = Preview.Text), 'Switch samples without losing edits');
    FMarkdown.Source.Text:=Original;
    Render;
  end;
  procedure CheckDocuments;
  var R: TGuiRect;
      Input: TGuiEvent;
  begin
    R:=FDocs.Rich.SpanRect(0);
    Input:=Default(TGuiEvent);
    Input.Button:=gmbLeft;
    Input.Kind:=gekMouseDown;
    Input.Position:=GuiPoint(R.Left, R.Top + 8);
    FHost.Context.ProcessEvent(Input);
    R:=FDocs.Rich.SpanRect(1);
    Input.Handled:=False;
    Input.Kind:=gekMouseMove;
    Input.Position:=GuiPoint(R.Left + R.Width - 1, R.Top + 8);
    FHost.Context.ProcessEvent(Input);
    Input.Handled:=False;
    Input.Kind:=gekMouseUp;
    FHost.Context.ProcessEvent(Input);
    Check(Pos('Northern Lights'#10'EPISODE', FDocs.Rich.SelectedText) = 1, 'Select across styled lines with the mouse');
    FDocs.Rich.ScrollY:=FDocs.Rich.MaxScrollY;
    R:=FDocs.Rich.SpanRect(FDocs.Link);
    ClickAt(R.Left + 6, R.Top + 8);
    Check(FDocs.Code.Focused AND (FDocs.Code.SelectedText = 'Title.Caption'), 'Activate link to source');
    R:=FDocs.Code.AbsoluteBounds;
    Input:=Default(TGuiEvent);
    Input.Button:=gmbRight;
    Input.Kind:=gekMouseDown;
    Input.Position:=GuiPoint(R.Left + 262, R.Top + 158);
    FHost.Context.ProcessEvent(Input);
    Check(FDocs.Code.Focused AND (FDocs.Code.ActiveChildPopup <> nil), 'Default menu keeps the code editor focused');
    if CaptureDir <> '' then CaptureFrame(Format('edit-menu-theme-%d', [J]));
    Input:=Default(TGuiEvent);
    Input.Kind:=gekKeyDown;
    Input.KeyCode:=27;
    FHost.Context.ProcessEvent(Input);
    Check(FDocs.Code.Focused AND FDocs.Code.HasSelection, 'Menu Escape keeps the source selection');
    ClickAt(R.Left + 48, R.Top + FDocs.Code.Padding.Top + 3.5 * FDocs.Code.LineHeight);
    Check(FDocs.Code.IsFolded(3) AND (FDocs.Code.VisualLineCount = 4), 'Fold Pascal source through gutter');
    FDocs.Code.ExpandAll;
    R:=FDocs.Rich.SpanRect(FDocs.Link);
    ClickAt(R.Left + 6, R.Top + 8);
    FDocs.Rich.ScrollY:=0;
    Render;
  end;
  procedure CheckAnimation;
  var K: TGuiKeyframeEditor;
      P: TGuiPoint;
  begin
    K:=FAnimation.Keys;
    FAnimation.Timeline.PlayheadTime:=6100;
    Check((K.PlayheadTime = 6100) AND (Abs(K.Tracks[0].PreviewTime - 0.61) < 0.001), 'Timeline drives keyframes and active curve');
    P:=K.KeyCenter(0, 2);
    ClickAt(P.X, K.AbsoluteBounds.Top + 12);
    Check(FAnimation.Timeline.PlayheadTime = 4500, 'Key ruler seeks timeline');
    K.PlayheadTime:=3200;
    Render;
  end;
  procedure CheckAudio;
  var W: TGuiWaveform;
      X: TGuiFloat;
  begin
    W:=FAudioDemo.Wave;
    X:=W.SampleToX(96000);
    ClickAt(X, W.AbsoluteBounds.Top + 14);
    Check(FAudioDemo.Timeline.PlayheadTime = 2000, 'Wave ruler seeks timeline');
    FAudioDemo.Timeline.PlayheadTime:=4900;
    Check(W.Playhead = 235200, 'Timeline seeks waveform by sample');
    W.ZoomAt(X, 2);
    Render;
    W.SetView(0, W.SampleCount);
    Render;
  end;
  procedure CheckGrading;
  var R: TGuiRect;
      P: TGuiPoint;
      Wheel: TGuiColorWheel;
      G: TGuiGradientEditor;
  begin
    Wheel:=FGrading.Wheel;
    G:=FGrading.Gradient;
    R:=Wheel.LuminanceRect;
    ClickAt(R.Left + R.Width * 0.25, R.Top + 4);
    Check((Abs(Wheel.Luminance - 0.25) < 0.001) AND (G.Stops[gglColor, 2].Color.R < 190), 'Wheel updates colour stop');
    G.SetColor(GuiColor(231, 82, 93));
    P:=G.StopCenter(gglOpacity, 1);
    ClickAt(P.X, P.Y);
    Check(G.OpacityEditor.Visible AND NOT G.ColorEditor.Visible, 'Opacity handles switch editors');
    G.SelectStop(gglColor, 2);
    Render;
  end;
  procedure CheckGridDemo;
  var G: TGuiDataGrid;
      R: TGuiRect;
      Before: Integer;
      Saved: String;
  begin
    G:=FGridDemo.Grid;
    R:=G.CellRect(3, 3);
    Saved:=G.Cells[3, 3];
    ClickAt(R.Left + 12, R.Top + 10, 2);
    Check(G.Editing AND G.Editor.Focused, 'Double-click opens in-place grid editor');
    G.Editor.Text:='504';
    Check(G.CommitEdit AND (G.Cells[3, 3] = '504'), 'Commit frames to the correct clip');
    G.Cells[3, 3]:=Saved;
    G.SelectCell(3, 1);
    R:=FGridDemo.Source.AbsoluteBounds;
    ClickAt(R.Left + R.Width * 0.75, R.Top + 14);
    G:=FGridDemo.VirtualGrid;
    Before:=FGridDemo.Reads;
    G.SelectCell(999999, 99);
    Render;
    Check(G.Visible AND (G.SelectedRow = 999999) AND (FGridDemo.Reads > Before) AND (FGridDemo.Reads - Before < 110),
      'Render final viewport of a million records with fewer than 110 cell reads');
    Check((G.ColumnCount = 100) AND (G.ColumnLayout.ScrollX > 0) AND (G.CellRect(0, 0).Left = G.CellRect(-1, 0).Left),
      'Horizontal scroll keeps the ID column aligned');
    FGridDemo.Paged.Checked:=True;
    Render;
    Check(Assigned(G.Pages) AND (G.Pages.PageCount > 0) AND (G.Cells[0, 0] = 'Loading...'), 'Grid queues delayed pages on demand');
    FGridDemo.Paged.Checked:=False;
    Check(NOT Assigned(G.Pages), 'Switching data sources cancels pending pages');
    ClickAt(R.Left + R.Width * 0.25, R.Top + 14);
    Render;
  end;
  procedure CheckCommandsDemo;
  var Palette: TGuiCommandPalette;
      R: TGuiRect;
  begin
    Palette:=FCommandDemo.Palette;
    Check(FCommandDemo.Breadcrumb.HiddenCount > 0, 'Long project path has overflow');
    FCommandDemo.Shortcut.SetShortcut(112, [gemCtrl]);
    Palette.Search.Text:='ctrl+p';
    Check((Palette.MatchCount = 1) AND (Palette.SelectedID = 'approve'), 'Shortcut edit updates command search');
    R:=Palette.Results.AbsoluteBounds;
    ClickAt(R.Left + 50, R.Top + 14);
    Check(FCommandDemo.Tags.Count = 3, 'Clicking approval command adds a tag');
    Palette.Search.Text:='reset';
    Palette.ExecuteSelected;
    Palette.Search.Text:='';
    FCommandDemo.Shortcut.SetShortcut(13, [gemCtrl]);
    FCommandDemo.Breadcrumb.Navigate(FCommandDemo.Breadcrumb.Items.Count - 1);
    Check(FCommandDemo.Tags.Count = 2, 'Reset command restores tags');
    Render;
  end;
  procedure CheckFileDemo;
  var Browser: TGuiFileBrowser;
      Selected: String;
  begin
    Browser:=FFileDemo.Browser;
    Check((Browser.Count > 0) AND (Browser.Thumbnails.Count = Browser.Count), 'Browse real sample files');
    Browser.Thumbnails.SelectedIndex:=0;
    Selected:=Browser.SelectedPath;
    Browser.View:=gfvDetails;
    Render;
    Check((Selected <> '') AND (Browser.SelectedPath = Selected), 'Keep the selected file across view changes');
    Browser.View:=gfvThumbnails;
    Render;
  end;
  procedure CheckCurveDemo;
  var
    R: TGuiRect;
    P: TGuiPoint;
    Editor: TGuiCurveEditor;
  begin
    Editor:=FCurves.Editor;
    R:=FCurves.AbsoluteBounds;
    ClickAt(R.Left + 40, R.Top + 16);
    Check((Editor.Points[2].Interpolation = gciHold) AND (Abs(Editor.Evaluate(0.7) - 0.4) < 0.001), 'Hold preview follows selected segment');
    ClickAt(R.Left + 248, R.Top + 16);
    Check((Editor.Points[2].Interpolation = gciBezier) AND (Editor.Evaluate(0.7) > 0.6), 'Switch back to Bezier');
    P:=Editor.CurveToScreen(GuiPoint(0.7, 0.2));
    ClickAt(P.X, P.Y, 2);
    Check((Editor.Count = 6) AND (Editor.SelectedIndex = 3), 'SDL double-click inserts a point');
    ClickAt(R.Left + 900, R.Top + 16);
    Check((Editor.Count = 5) AND (Editor.SelectedIndex = 2), 'Reset opacity curve');
    ClickAt(R.Left + 8, R.Top + 434);
    FCurves.Tick(10000);
    FCurves.Tick(10500);
    Check(Abs(Editor.PreviewTime - 0.45) < 0.001, 'Playing advances the preview by half a second');
    ClickAt(R.Left + 8, R.Top + 434);
    FCurves.ResetPreview;
    Render;
  end;
  procedure CheckNodeDemo;
  var
    R: TGuiRect;
    P, Q: TGuiPoint;
    E: TGuiEvent;
    Graph: TGuiNodeEditor;
  begin
    Graph:=FNodes.Editor;
    R:=FNodes.AbsoluteBounds;
    ClickAt(R.Left + 46, R.Top + 16);
    Check((Graph.NodeCount = 7) AND (Graph.Nodes[6].InputCount = 2), 'Create gain processor from toolbar');
    P:=Graph.SocketPosition(Graph.Nodes[6], False, 0);
    Q:=Graph.SocketPosition(Graph.Nodes[4], True, 3);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Position:=P;
    E.Button:=gmbLeft;
    FHost.Context.ProcessEvent(E);
    E.Handled:=False;
    E.Kind:=gekMouseMove;
    E.Position:=Q;
    FHost.Context.ProcessEvent(E);
    Render;
    E.Handled:=False;
    E.Kind:=gekMouseUp;
    FHost.Context.ProcessEvent(E);
    Check((Graph.LinkCount = 6) AND (Graph.Links[5].InputIndex = 3), 'Route gain to auxiliary input');
    ClickAt(R.Left + 348, R.Top + 16);
    Check((Graph.NodeCount = 6) AND (Graph.LinkCount = 5), 'Delete gain and its link');
    ClickAt(R.Left + 900, R.Top + 16);
    Check((Graph.LinkCount = 5) AND (Graph.NodeCount = 6) AND (Graph.Nodes[0].Group > 0), 'Restore grouped audio graph');
    Render;
  end;
  procedure CheckNotifications;
  var R: TGuiRect;
  begin
    FNotices.DismissAll;
    ExecuteAction(49);
    R:=FNotices.ActionRect(0);
    ClickAt(R.Left + 20, R.Top + 12);
    Check((FRetryID = 0) AND (FNotices.Count = 1), 'Retry replaces the error with a timed success notice');
    R:=FNotices.CloseRect(0);
    ClickAt(R.Left + 14, R.Top + 14);
    Check(FNotices.Count = 0, 'Dismiss a notification');
    ExecuteAction(49);
    ExecuteAction(48);
    Check(FNotices.Count = 2, 'Stack persistent and timed notifications');
    Render;
  end;
  procedure CheckDesignerScenes;
  var
    Picker: TGuiImageComboBox;
    Original, Created: TGuiDesignerSurface;
    Details: TGuiImageComboDetails;
    R: TGuiRect;
    Before, Selected, LayerCount: Integer;
  begin
    Picker:=FDesignerDemo.ScenePicker;
    Original:=FDesignerDemo.ActiveSurface;
    Before:=Picker.Items.Count;
    Selected:=Picker.SelectedIndex;
    LayerCount:=Original.Model.Count;
    Original.DeleteSelected;
    Details:=Default(TGuiImageComboDetails);
    Picker.OnGetItemDetails(Picker, Selected, Details);
    Check((FDesignerDemo.Layers.Items.Count = LayerCount - 1) AND
      (Details.Subtitle = IntToStr(LayerCount - 1) + ' layers'), 'Deleting a layer updates the inspector and scene picker');
    R:=Picker.AbsoluteBounds;
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check(Picker.DroppedDown, 'Designer scene picker opens from the collapsed field');
    R:=Picker.PopupBounds;
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height - 12);
    Created:=FDesignerDemo.ActiveSurface;
    Check((Picker.Items.Count = Before + 1) AND (Picker.SelectedIndex = Before) AND NOT Picker.DroppedDown AND
      (Created <> Original) AND (Created.Model.Count = 0) AND (FDesignerDemo.Layers.Items.Count = 0),
      'New scene footer opens an empty composition and clears the inspector');
    Picker.SelectedIndex:=0;
    Check((FDesignerDemo.ActiveSurface.Model.Count > 0) AND
      (FDesignerDemo.Layers.Items.Count = FDesignerDemo.ActiveSurface.Model.Count),
      'Switching to Live restores its canvas and layers');
    Picker.SelectedIndex:=Selected;
    Check((FDesignerDemo.ActiveSurface = Original) AND (Original.Model.Count = LayerCount - 1) AND Original.CanUndo,
      'Returning to Talk preserves edits and undo history');
    Original.Undo;
    Check(FDesignerDemo.Layers.Items.Count = LayerCount, 'Undo restores the layer in Talk');
    Picker.SelectedIndex:=0;
    Original.ClearHistory;
    if Picker.Items.Count > Before then
    begin
      Picker.Items.Delete(Before);
      Created.Free;
    end;
    Picker.SelectedIndex:=Selected;
  end;
  procedure CaptureFrame(const AName: String);
  begin
    Render;
    Surface:=SDL_RenderReadPixels(FRenderer, nil);
    Check(Assigned(Surface), 'Capture ' + AName);
    if Assigned(Surface) then
    try
      Path:=UTF8String(IncludeTrailingPathDelimiter(CaptureDir) + AName + '.bmp');
      Check(SDL_SaveBMP(Surface, PAnsiChar(Path)), 'Save screenshot');
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
  procedure CheckLayerProperties;
  var
    Inspector: TGuiPropertyInspector;
    Designer: TGuiDesignerSurface;
    Layers: TGuiImageListBox;
    X, Opacity: TGuiNumericEdit;
    CaptionEdit: TGuiEdit;
    Color: TGuiColorPicker;
    Fit: TGuiSegmentedButton;
    TitleID: Int64;
    TitleIndex: Integer;
    R: TGuiRect;
    E: TGuiEvent;
    OldCaption, OldName: String;
    OldColor: TGuiColor;
    StartX: TGuiFloat;

    procedure DragField(const Bounds: TGuiRect);
    begin
      E:=Default(TGuiEvent);
      E.Kind:=gekMouseDown;
      E.Button:=gmbLeft;
      E.Position:=GuiPoint(Bounds.Left + 22, Bounds.Top + 16);
      FHost.Context.ProcessEvent(E);
      E.Kind:=gekMouseMove;
      E.Handled:=False;
      E.Position:=GuiPoint(Bounds.Left + 28, Bounds.Top + 16);
      FHost.Context.ProcessEvent(E);
      E.Handled:=False;
      E.Position:=GuiPoint(Bounds.Left + 38, Bounds.Top + 16);
      FHost.Context.ProcessEvent(E);
      E.Kind:=gekMouseUp;
      E.Handled:=False;
      FHost.Context.ProcessEvent(E);
    end;

  begin
    Inspector:=FDesignerDemo.Inspector;
    Designer:=FDesignerDemo.ActiveSurface;
    Layers:=FDesignerDemo.Layers;
    TitleIndex:=Layers.SelectedIndex;
    TitleID:=Designer.Model[Designer.Model.Count - 1 - TitleIndex].ID;
    X:=TGuiNumericEdit(Inspector.FindEditor('x'));
    Opacity:=TGuiNumericEdit(Inspector.FindEditor('opacity'));
    CaptionEdit:=TGuiEdit(Inspector.FindEditor('caption'));
    Color:=TGuiColorPicker(Inspector.FindEditor('textColor'));
    Fit:=TGuiSegmentedButton(Inspector.FindEditor('imageMode'));
    StartX:=Designer.Model.FindElement(TitleID).Bounds.Left;
    OldCaption:=Designer.Model.FindElement(TitleID).Caption;
    FHost.Context.UpdateLayout;
    Check(Inspector.Visible AND (X.Value = StartX) AND (CaptionEdit.Text = OldCaption) AND NOT Fit.Parent.Visible,
      'The title inspector shows the selected layer and hides image properties');
    OldName:=Layers.Items[TitleIndex];
    FHost.Context.SetFocus(Layers);
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=$4000003B;
    FHost.Context.ProcessEvent(E);
    if CaptureDir <> '' then CaptureFrame(Format('rename-layer-theme-%d', [J]));
    Check(Layers.Editing AND Layers.Editor.Focused AND (Layers.Editor.SelectedText = OldName), 'F2 selects the layer name');
    if Layers.Editing then
    begin
      Layers.Editor.Text:='Renamed title';
      E.Handled:=False;
      E.KeyCode:=13;
      FHost.Context.ProcessEvent(E);
      Check((Designer.Model.FindElement(TitleID).Name = 'Renamed title') AND (Layers.Items[TitleIndex] = 'Renamed title') AND
        (Designer.Model.FindElement(TitleID).Caption = OldCaption), 'Renaming changes only the layer name');
      Designer.Undo;
      Check((Layers.Items[TitleIndex] = OldName) AND (CaptionEdit.Text = OldCaption), 'Undo restores the layer name');
    end;
    R:=X.AbsoluteBounds;
    DragField(R);
    Check((Designer.Model.FindElement(TitleID).Bounds.Left = StartX + 16) AND Designer.CanUndo, 'Numeric drag updates the designer layer live');
    Designer.Undo;
    Check((X.Value = StartX) AND NOT Designer.CanUndo, 'One undo restores a complete numeric drag and rebinds the editor');
    Designer.Redo;
    R:=Inspector.ResetButton('x').AbsoluteBounds;
    ClickAt(R.Left + 10, R.Top + 10);
    Check((X.Value = StartX) AND (Designer.Model.FindElement(TitleID).Bounds.Left = StartX), 'SDL reset restores the selection baseline');
    X.Value:=Designer.SurfaceWidth;
    Check(X.Value = StartX, 'The inspector rolls back an invalid layer position');
    Designer.MoveSelected(7, 0);
    Check((Abs(X.Value - StartX - 7) < 0.001) AND (X.Value = Designer.Model.FindElement(TitleID).Bounds.Left),
      'A canvas command updates the inspector');
    Designer.Undo;
    OldColor:=Color.SelectedColor;
    R:=Color.AbsoluteBounds;
    ClickAt(R.Left + 12, R.Top + R.Height / 2);
    Check(Color.DroppedDown, 'A nested inspector swatch opens its picker');
    DragField(Color.PopupBounds);
    Check(Color.DroppedDown AND (Designer.Model.FindElement(TitleID).TextColor.R <> OldColor.R), 'Dragging in the popup recolours the layer live');
    ClickAt(R.Left + 12, R.Top + R.Height / 2);
    Designer.Undo;
    Check((Color.SelectedColor.R = OldColor.R) AND (Color.SelectedColor.G = OldColor.G) AND (Color.SelectedColor.B = OldColor.B),
      'One undo restores a complete colour drag');
    FHost.Context.SetFocus(CaptionEdit);
    CaptionEdit.Text:='First';
    CaptionEdit.Text:='Second';
    Designer.Undo;
    Check((CaptionEdit.Text = OldCaption) AND (Designer.Model.FindElement(TitleID).Caption = OldCaption), 'One undo restores a caption edit session');
    CaptionEdit.Text:='Edited title';
    Opacity.Value:=50;
    Color.SelectedColor:=GuiColor(25, 50, 75, 96);
    Check((Designer.Model.FindElement(TitleID).Caption = 'Edited title') AND (Designer.Model.FindElement(TitleID).Opacity = 0.5) AND
      (Designer.Model.FindElement(TitleID).TextColor.A = 96), 'Caption, opacity and RGBA changes reach the active model');
    Inspector.ResetProperty('caption');
    Inspector.ResetProperty('opacity');
    Inspector.ResetProperty('textColor');
    Designer.SetElementLocked(Designer.Model.FindElement(TitleID), True);
    Check(NOT X.Enabled AND NOT Inspector.ResetButton('x').Enabled AND Inspector.FindEditor('locked').Enabled,
      'Locked geometry and reset actions are disabled while the lock switch remains usable');
    TGuiToggleSwitch(Inspector.FindEditor('locked')).Checked:=False;
    Check(X.Enabled AND NOT Designer.Model.FindElement(TitleID).Locked, 'Inspector unlock restores editing');
    Designer.ReadOnly:=True;
    X.Value:=StartX + 5;
    Check((X.Value = StartX) AND NOT X.Enabled AND NOT Inspector.FindEditor('locked').Enabled, 'Read-only mode rejects edits and disables layer actions');
    Designer.ReadOnly:=False;
    Layers.SelectedIndex:=Layers.Items.Count - 1;
    FHost.Context.UpdateLayout;
    CaptionEdit.Undo;
    Check(Fit.Parent.Visible AND (CaptionEdit.Text = Designer.Model[0].Caption), 'Selecting a camera reveals its image mode');
    R:=Fit.SegmentRect(1);
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check(Designer.Model[0].ImageMode = gdiContain, 'Selecting Fit updates the camera image');
    if CaptureDir <> '' then CaptureFrame(Format('camera-properties-theme-%d', [J]));
    Inspector.ResetProperty('imageMode');
    Designer.SelectAll;
    Check(NOT Inspector.Visible, 'Multiple selection hides single-layer editors');
    Designer.ClearSelection;
    Check(NOT Inspector.Visible, 'Clearing the selection hides the inspector');
    Layers.SelectedIndex:=TitleIndex;
    Layers.ScrollY:=0;
    Check((CaptionEdit.Text = OldCaption) AND (X.Value = StartX), 'Returning to the title restores the original values');
    Designer.ClearHistory;
    FHost.Context.UpdateLayout;
  end;
  procedure CheckMixerAppearance;
  var
    N: Integer;
    Meter: TGuiVUMeter;
    Choice: TGuiComboBox;
    R: TGuiRect;
    E: TGuiEvent;
  begin
    Meter:=nil;
    for N:=0 to FMixer.ChildCount - 1 do
      if FMixer.Children[N].Name = 'Mixer Four channels' then Meter:=TGuiVUMeter(FMixer.Children[N])
      else if FMixer.Children[N] IS TGuiComboBox then
      begin
        Choice:=TGuiComboBox(FMixer.Children[N]);
        if (Choice.Name = 'Mixer Bar colors') OR (Choice.Name = 'Mixer Bar size') then Choice.SelectedIndex:=2
        else if (Choice.Name = 'Mixer Clip border') OR (Choice.Name = 'Mixer Border color') then Choice.SelectedIndex:=1;
      end;
    try
      Check(Assigned(Meter) AND (Meter.ClipBorderStyle = vcbsRectangle) AND (Meter.ClipBorderColor.A = 255) AND
        (Meter.ClipBorderColor.R = 0) AND (Meter.ChannelWidths[0] <> Meter.ChannelWidths[1]) AND
        (Meter.ChannelColors[0].LowColor.G <> Meter.ChannelColors[1].LowColor.G),
        'Mixer choices apply black rectangular clip lights and individual bar widths and colors');
      R:=Meter.AbsoluteBounds;
      E:=Default(TGuiEvent);
      E.Kind:=gekMouseDown;
      E.Button:=gmbLeft;
      E.Position:=GuiPoint(R.Left + R.Width * 0.65, R.Top + 48);
      FHost.Context.ProcessEvent(E);
      E.Handled:=False;
      E.Kind:=gekMouseMove;
      E.Position:=GuiPoint(E.Position.X, E.Position.Y + 50);
      FHost.Context.ProcessEvent(E);
      Check(Meter.Focused AND (Meter.LimiterDecibels < -30), 'Drag a shared limiter over the four meters');
      E.Handled:=False;
      E.Kind:=gekKeyDown;
      E.KeyCode:=27;
      FHost.Context.ProcessEvent(E);
      Check((Meter.LimiterDecibels = -24) AND (FHost.Context.CapturedControl = nil), 'Escape restores the limiter');
      FHost.Context.CancelInput;
      if CaptureDir <> '' then CaptureFrame(Format('custom-meters-theme-%d', [J]));
    finally
      for N:=0 to FMixer.ChildCount - 1 do
        if FMixer.Children[N] IS TGuiComboBox then TGuiComboBox(FMixer.Children[N]).SelectedIndex:=0;
    end;
  end;
  procedure CheckEmojiPicker;
  var
    R: TGuiRect;
    OldText, Joined, Glyph: String;
    E: TGuiEvent;
  begin
    FHost.Context.SetFocus(FEdit);
    OldText:=FEdit.Text;
    FEdit.SetSelection(Length(OldText) - 5, Length(OldText));
    R:=FEmojiPicker.Search.AbsoluteBounds;
    ClickAt(R.Left + 44, R.Top + 12);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextInput;
    E.Text:='woman technologist';
    FHost.Context.ProcessEvent(E);
    Joined:=String(UTF8Encode(UnicodeString(#$D83D#$DC69#$200D#$D83D#$DCBB)));
    Check((FEmojiPicker.Count = 6) AND (FEmojiPicker.SelectedEmoji = Joined), 'Emoji search finds joined sequences and skin tones');
    if CaptureDir <> '' then CaptureFrame(Format('emoji-search-theme-%d', [J]));
    R:=FEmojiPicker.ItemRect(0);
    ClickAt(R.Left + 15, R.Top + 15);
    Check(FEdit.Focused AND (FEdit.Text = Copy(OldText, 1, Length(OldText) - 5) + Joined), 'Click inserts a whole sequence into the title selection');
    FEdit.Undo;
    Check((FEdit.Text = OldText) AND (FEdit.SelectedText = 'Count'), 'One undo restores the title and its selection');
    FEdit.ClearSelection;
    FEmojiPicker.Category:=gecRecent;
    Check((FEmojiPicker.Count = 1) AND (FEmojiPicker.SelectedEmoji = Joined), 'Recent emoji include the selected sequence');
    FHost.Context.SetFocus(FMemo);
    OldText:=FMemo.Text;
    FMemo.SetSelection(0, Pos('Sub', OldText) - 1);
    FEmojiPicker.Category:=gecSmileys;
    Glyph:=FEmojiPicker.EmojiAt(1);
    R:=FEmojiPicker.ItemRect(1);
    E:=Default(TGuiEvent);
    E.Kind:=gekMouseDown;
    E.Button:=gmbRight;
    E.Position:=GuiPoint(R.Left + 14, R.Top + 14);
    FHost.Context.ProcessEvent(E);
    E.Kind:=gekMouseUp;
    E.Handled:=False;
    FHost.Context.ProcessEvent(E);
    Check(FEmojiPicker.IsFavourite(Glyph) AND (FMemo.Text = OldText), 'Right-click marks a favourite without editing the memo');
    FEmojiPicker.Category:=gecFavourites;
    E:=Default(TGuiEvent);
    E.Kind:=gekKeyDown;
    E.KeyCode:=13;
    FHost.Context.ProcessEvent(E);
    Check(FMemo.Focused AND (FMemo.Text = Glyph + Copy(OldText, Pos('Sub', OldText), MaxInt)), 'Enter inserts a favourite into the memo');
    FMemo.Undo;
    FMemo.ClearSelection;
    Check(FMemo.Text = OldText, 'Memo undo restores the original text');
    FHost.Context.SetFocus(FLimitedEdit);
    FLimitedEdit.Text:='12345678';
    FLimitedEdit.SetSelection(7, 8);
    FEmojiPicker.PickSelected;
    Check((FLimitedEdit.Text = '12345678') AND (FLimitedEdit.SelectedText = '8'), 'A full limited edit keeps its selection on a rejected pick');
    FLimitedEdit.LoadText('');
    FEmojiPicker.SetFavourite(Glyph, False);
    FEmojiPicker.ClearRecent;
    FEmojiPicker.Category:=gecSmileys;
    FHost.Context.SetFocus(FEdit);
  end;
  procedure CheckGallerySearch;
  var
    Search: TGuiSearchEdit;
    List: TGuiThumbnailList;
    R: TGuiRect;
    E: TGuiEvent;
    Delay: Cardinal;
  begin
    Search:=FGallery.Search;
    List:=FGallery.Thumbnails;
    Delay:=Search.SearchDelay;
    Search.SearchDelay:=60000;
    Check(List.BeginEdit(5), 'A gallery caption opens for editing');
    if List.Editing then
    begin
      if CaptureDir <> '' then CaptureFrame(Format('rename-still-theme-%d', [J]));
      List.Editor.Text:='Sea light';
      List.CommitEdit;
      FGallery.Collections.SelectedIndex:=2;
      Check((List[1].Caption = 'Sea light') AND (Search.Suggestions[1] = 'Sea light'), 'Renamed still follows its collection');
      if List.BeginEdit(1) then
      begin
        List.Editor.Text:='Lighthouse';
        List.CommitEdit;
      end;
      FGallery.Collections.SelectedIndex:=0;
      List.SelectedIndex:=5;
    end;
    R:=Search.AbsoluteBounds;
    ClickAt(R.Left + 42, R.Top + 12);
    E:=Default(TGuiEvent);
    E.Kind:=gekTextInput;
    E.Text:='LiGhT';
    FHost.Context.ProcessEvent(E);
    Check(Search.SearchPending AND (List.Count = 16) AND Search.DroppedDown, 'Suggestions appear before the delayed gallery filter');
    Search.SearchDelay:=0;
    Render;
    Check((List.Count = 2) AND (List[0].Caption = 'Lighthouse') AND (List[1].Caption = 'Last light') AND
      (List.SelectedIndex = 0), 'The gallery filters by a case-insensitive substring and keeps the selected still');
    if CaptureDir <> '' then CaptureFrame(Format('gallery-search-theme-%d', [J]));
    R:=Search.PopupBounds;
    ClickAt(R.Left + 35, R.Top + R.Height - 12);
    Check((Search.Text = 'Last light') AND NOT Search.DroppedDown AND (List.Count = 1) AND (List[0].Caption = 'Last light'),
      'Clicking a search result selects its name and filters the gallery immediately');
    Search.Text:='not present';
    Check((List.Count = 0) AND (List.SelectedIndex = -1) AND (List.ScrollY = 0), 'Zero results reset the thumbnail viewport');
    if CaptureDir <> '' then CaptureFrame(Format('gallery-empty-theme-%d', [J]));
    R:=Search.ClearBounds;
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check((List.Count = 16) AND (List.SelectedIndex = 5) AND (Search.Text = '') AND Search.Focused,
      'The clear action restores the full collection and previous selection without moving focus');
    Search.Text:='i';
    FGallery.Collections.SelectedIndex:=2;
    Check((List.Count = 3) AND (List[0].Caption = 'Lighthouse') AND (Search.Suggestions.Count = 4),
      'Changing collection keeps the query and scopes suggestions to Coast');
    Search.ClearSearch;
    Check(List.Count = 4, 'Clearing within Coast restores just that collection');
    FGallery.Collections.SelectedIndex:=0;
    Search.SearchDelay:=Delay;
    Search.LoadText('');
    List.SelectedIndex:=5;
    FHost.Context.SetFocus(List);
  end;
  procedure CheckThumbnails;
  var
    List: TGuiThumbnailList;
    R: TGuiRect;
    Key: TSDL_Event;
    OriginalHeight, OriginalWidth: TGuiFloat;
  begin
    List:=FGallery.Thumbnails;
    R:=List.AbsoluteBounds;
    ClickAt(R.Left + R.Width / 2 - 60, R.Top + 35);
    Check((List.Count = 16) AND (List.SelectedIndex = 1), 'Click selects a still in the first gallery row');
    Key:=Default(TSDL_Event);
    Key.type_:=SDL_EVENT_KEY_DOWN;
    Key.key.windowID:=SDL_GetWindowID(FWindow);
    Key.key.key:=$40000051;
    FHost.ProcessEvent(Key);
    Check(List.SelectedIndex = 5, 'Down moves one row within the current thumbnail layout');
    Key.key.mod_:=SDL_KMOD_LSHIFT;
    Key.key.key:=$4000004F;
    FHost.ProcessEvent(Key);
    Check((List.Selection.Count = 2) AND List.IsSelected(5) AND List.IsSelected(6), 'Gallery extends a keyed selection');
    Key.key.mod_:=0;
    Key.key.key:=$4000004D;
    FHost.ProcessEvent(Key);
    Check((List.SelectedIndex = 15) AND (List.ScrollY > 0), 'End reveals the last still');
    Key:=Default(TSDL_Event);
    Key.type_:=SDL_EVENT_MOUSE_WHEEL;
    Key.wheel.windowID:=SDL_GetWindowID(FWindow);
    Key.wheel.mouse_x:=R.Left + 40;
    Key.wheel.mouse_y:=R.Top + 35;
    Key.wheel.y:=4;
    FHost.ProcessEvent(Key);
    Check((List.ScrollY = 0) AND (List.SelectedIndex = 15), 'Wheel scrolling leaves the selected still unchanged');
    ClickAt(R.Left + R.Width - 5, R.Top + R.Height - 8);
    Check((List.ScrollY > 0) AND (List.SelectedIndex = 15), 'The thumbnail scrollbar scrolls without selecting a tile');
    Key:=Default(TSDL_Event);
    Key.type_:=SDL_EVENT_KEY_DOWN;
    Key.key.windowID:=SDL_GetWindowID(FWindow);
    OriginalWidth:=List.ThumbnailWidth;
    OriginalHeight:=List.ThumbnailHeight;
    List.ThumbnailWidth:=220;
    List.ThumbnailHeight:=124;
    Key.key.key:=$40000052;
    FHost.ProcessEvent(Key);
    Check(List.SelectedIndex = 12, 'Up follows the new column count after resizing thumbnails');
    List.ThumbnailWidth:=OriginalWidth;
    List.ThumbnailHeight:=OriginalHeight;
    Key.key.key:=13;
    FHost.ProcessEvent(Key);
    Check(Assigned(FHost.Context.ModalControl), 'Enter opens the selected still');
    Key.key.key:=27;
    FHost.ProcessEvent(Key);
    Check(NOT Assigned(FHost.Context.ModalControl), 'Escape closes the still preview');
    List.SelectedIndex:=0;
    ClickAt(R.Left + R.Width / 2 - 60, R.Top + 35, 2);
    Check(Assigned(FHost.Context.ModalControl), 'Double-click opens the clicked still');
    FHost.ProcessEvent(Key);
    ClickAt(R.Left - 60, R.Top + 2.5 * FGallery.Collections.ItemHeight + FGallery.Collections.Padding.Top);
    Check((List.Count = 4) AND (List[0].Caption = 'Headland') AND (List.MaxScrollY = 0), 'Choosing Coast filters the gallery and removes the scrollbar');
    List.SelectedIndex:=2;
    List.DeleteItem(0);
    Check((List.SelectedIndex = 1) AND (List[1].Caption = 'Low tide'), 'Deleting an earlier thumbnail keeps the selected item');
    List.DeleteItem(1);
    Check(List.SelectedIndex = -1, 'Deleting the selected thumbnail clears selection');
    List.ClearItems;
    Check((List.Count = 0) AND (List.ScrollY = 0) AND (List.MaxScrollY = 0), 'Clearing a thumbnail list resets the viewport');
    ClickAt(R.Left - 60, R.Top + 14);
    List.SelectedIndex:=5;
    List.Selection.Select(List[5].Caption);
  end;
  procedure CheckNumericEdit;
  var
    R: TGuiRect;
    PointerEvent: TSDL_Event;
    SavedMods: TSDL_Keymod;
  begin
    R:=FRotationEdit.AbsoluteBounds;
    SavedMods:=SDL_GetModState;
    try
      SDL_SetModState(0);
      PointerEvent:=Default(TSDL_Event);
      PointerEvent.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
      PointerEvent.button.windowID:=SDL_GetWindowID(FWindow);
      PointerEvent.button.button:=SDL_BUTTON_LEFT;
      PointerEvent.button.x:=R.Left + 10;
      PointerEvent.button.y:=R.Top + R.Height / 2;
      FHost.ProcessEvent(PointerEvent);
      PointerEvent:=Default(TSDL_Event);
      PointerEvent.type_:=SDL_EVENT_MOUSE_MOTION;
      PointerEvent.motion.windowID:=SDL_GetWindowID(FWindow);
      PointerEvent.motion.x:=R.Left + 30;
      PointerEvent.motion.y:=R.Top + R.Height / 2;
      FHost.ProcessEvent(PointerEvent);
      SDL_SetModState(SDL_KMOD_LSHIFT);
      PointerEvent.motion.x:=R.Left + 40;
      FHost.ProcessEvent(PointerEvent);
      Check(FRotationEdit.Dragging AND (Abs(FRotationSlider.Value - 2.1) < 0.0001), 'SDL Shift-drag updates the linked inspector slider');
      PointerEvent:=Default(TSDL_Event);
      PointerEvent.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
      PointerEvent.button.windowID:=SDL_GetWindowID(FWindow);
      PointerEvent.button.button:=SDL_BUTTON_LEFT;
      PointerEvent.button.x:=R.Left + 40;
      PointerEvent.button.y:=R.Top + R.Height / 2;
      FHost.ProcessEvent(PointerEvent);
      FRotationSlider.Value:=-15.25;
      Check(NOT FRotationEdit.Dragging AND (FRotationEdit.Text = '-15.25'), 'Slider updates the numeric display after release');
      SDL_SetModState(SDL_KMOD_LCTRL);
      ClickAt(R.Left + 10, R.Top + 10);
      Check((FRotationEdit.Value = 0) AND (FRotationSlider.Value = 0), 'Ctrl-click resets both inspector controls');
    finally
      SDL_SetModState(SavedMods);
    end;
  end;
  procedure CheckExpanders;
  var
    R: TGuiRect;
    OriginalTop: TGuiFloat;
  begin
    OriginalTop:=FAudio.HeaderRect.Top;
    FMetadata.Animated:=False;
    FAudio.Animated:=False;
    try
      R:=FMetadata.HeaderRect;
      ClickAt(R.Left + 14, R.Top + R.Height / 2);
      FHost.Context.UpdateLayout;
      Check(NOT FMetadata.Expanded AND (FAudio.HeaderRect.Top = R.Top + R.Height), 'SDL collapses Metadata and reflows Audio');
      FAudioFormat.SelectedIndex:=1;
      R:=FAudio.HeaderActions.Children[0].AbsoluteBounds;
      ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
      Check(FAudio.Expanded AND (FAudioFormat.SelectedIndex = 0), 'Audio reset acts independently of the expander');
      R:=FAudio.HeaderRect;
      ClickAt(R.Left + 48, R.Top + R.Height / 2);
      Check(NOT FAudio.Expanded, 'SDL collapses Audio from its caption');
      FAudioFormat.SelectedIndex:=1;
      R:=FAudio.HeaderActions.Children[0].AbsoluteBounds;
      ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
      Check(NOT FAudio.Expanded AND (FAudioFormat.SelectedIndex = 0), 'Audio reset also works while the section is closed');
      if CaptureDir <> '' then CaptureFrame(Format('expanders-theme-%d', [J]));
    finally
      FMetadata.Expanded:=True;
      FAudio.Expanded:=True;
      FMetadata.Animated:=True;
      FAudio.Animated:=True;
      FHost.Context.UpdateLayout;
    end;
    Check(FAudio.HeaderRect.Top = OriginalTop, 'Reopening the inspector restores the section layout');
  end;
  procedure CheckTagChoice;
  var
    R: TGuiRect;
  begin
    R:=FTagChoice.SegmentRect(2);
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check((FTagChoice.SelectedIndex = 2) AND NOT FTagChoice.Selected[1], 'SDL selects Rejected in the inspector');
    R:=FTagChoice.SegmentRect(1);
    ClickAt(R.Left + R.Width / 2, R.Top + R.Height / 2);
    Check(FTagChoice.SelectedIndex = 1, 'SDL restores Untagged in the inspector');
  end;
  procedure CheckClipColor;
  var
    R: TGuiRect;
  begin
    R:=FClipColor.AbsoluteBounds;
    ClickAt(R.Left + 12, R.Top + R.Height / 2);
    Check(FClipColor.DroppedDown, 'Inspector swatch opens its picker through SDL input');
    if CaptureDir <> '' then CaptureFrame(Format('color-picker-theme-%d', [J]));
    ClickAt(R.Left + 12, R.Top + R.Height / 2);
    Check(NOT FClipColor.DroppedDown, 'Inspector swatch closes the picker');
  end;
  procedure CheckRowDrag;
  var
    R: TGuiRect;
    FromY, ToY: TGuiFloat;
    Input: TGuiEvent;
  begin
    R:=FReorderList.AbsoluteBounds;
    FromY:=R.Top + FReorderList.Padding.Top + FReorderList.ItemHeight * 4.5;
    ToY:=FromY - FReorderList.ItemHeight * 2.3;
    Input:=Default(TGuiEvent);
    Input.Button:=gmbLeft;
    Input.Kind:=gekMouseDown;
    Input.Position:=GuiPoint(R.Left + R.Width / 2, FromY);
    FHost.Context.ProcessEvent(Input);
    Input.Handled:=False;
    Input.Kind:=gekMouseMove;
    Input.Position:=GuiPoint(R.Left + R.Width / 2, ToY);
    FHost.Context.ProcessEvent(Input);
    Check(FReorderList.InsertIndex = 2, 'List drag targets the gap above the third row');
    if CaptureDir <> '' then CaptureFrame(Format('list-insert-theme-%d', [J]));
    FHost.Context.CancelInput;
    Check(FReorderList.InsertIndex = -1, 'Cancelling the list drag clears its insert marker');
    R:=FActionCombo.AbsoluteBounds;
    ClickAt(R.Left + 20, R.Top + R.Height / 2);
    Check(FActionCombo.DroppedDown AND FActionCombo.IsSeparator(3), 'Standard combo shows grouped items');
    if CaptureDir <> '' then CaptureFrame(Format('combo-action-theme-%d', [J]));
    R:=FActionCombo.PopupBounds;
    ClickAt(R.Left + 30, R.Top + R.Height - 14);
    Check((FActionCombo.Items.Count = 22) AND (FActionCombo.SelectedIndex = 21), 'Footer action adds and selects an item');
    FActionCombo.SelectedIndex:=0;
    FActionCombo.Items.Delete(21);
    R:=FColumnCombo.AbsoluteBounds;
    ClickAt(R.Left + 20, R.Top + R.Height / 2);
    Check(FColumnCombo.DroppedDown, 'Multi-column combo opens');
    if CaptureDir <> '' then CaptureFrame(Format('combo-columns-theme-%d', [J]));
    R:=FColumnCombo.PopupBounds;
    ClickAt(R.Left + R.Width - 70, R.Top + FColumnCombo.ItemHeight * 1.5);
    Check((FColumnCombo.SelectedIndex = 1) AND (FColumnCombo.Text = 'A command is waiting'), 'Category click selects the caption');
    R:=FShowComboIcon.AbsoluteBounds;
    ClickAt(R.Left + 10, R.Top + R.Height / 2);
    Check(NOT FColumnCombo.ShowSelectedIcon AND (FColumnCombo.SelectedIndex = 1), 'Field icon toggle keeps the selection');
    ClickAt(R.Left + 10, R.Top + R.Height / 2);
    Check(FColumnCombo.ShowSelectedIcon, 'Restore the selected trigger icon');
    FColumnCombo.SelectedIndex:=0;
  end;
begin
  SelfTest:=FindCmdLineSwitch('self-test') OR FindCmdLineSwitch('smoke-test');
  CaptureDir:=CommandValue('capture-dir');
  if CaptureDir <> '' then ForceDirectories(CaptureDir);
  if SelfTest then
  begin
    FQuiet:=True;
    RunChecks;
    for J:=0 to FThemeSelect.Items.Count - 1 do
    begin
      FThemeSelect.SelectedIndex:=J;
      ApplyTheme;
      for I:=0 to LAB_PAGE_COUNT - 1 do
      begin
        // Navigate through the host, exercising the same input route as a user.
        FillChar(Event, SizeOf(Event), 0);
        Event.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
        Event.button.windowID:=SDL_GetWindowID(FWindow);
        Event.button.button:=SDL_BUTTON_LEFT;
        FNavigation.ScrollY:=Max(0, (I + 1) * FNavigation.ItemHeight - FNavigation.Bounds.Height +
          FNavigation.Padding.Top + FNavigation.Padding.Bottom);
        Event.button.x:=FNavigation.Bounds.Left + 20;
        Event.button.y:=FNavigation.Bounds.Top + FNavigation.Padding.Top + (I + 0.5) * FNavigation.ItemHeight - FNavigation.ScrollY;
        FHost.ProcessEvent(Event);
        Event.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
        FHost.ProcessEvent(Event);
        Check(FCurrentPage = I, 'Navigate by SDL mouse event: ' + PAGE_NAMES[I]);
        Render;
        Check(SDL_RenderPresent(FRenderer), 'Render ' + PAGE_NAMES[I] + ' theme ' + IntToStr(J));
        if I = 0 then
        begin
          FPages[0].ScrollY:=FPages[0].MaxScrollY;
          Render;
          SavedTooltipDelay:=FHost.Context.TooltipDelay;
          FHost.Context.TooltipDelay:=0;
          Check(FFeedback.Exercise(FHost.Context), 'Status transition and illustrated help target');
          Render;
          Check(FFeedback.Tip.LastBounds.Width > 0, 'Illustrated help visible');
          if CaptureDir <> '' then CaptureFrame(Format('feedback-theme-%d', [J]));
          FHost.Context.TooltipDelay:=SavedTooltipDelay;
          FHost.Context.CancelInput;
          FPages[0].ScrollY:=0;
          Render;
        end;
        if I = 1 then CheckEmojiPicker;
        if I = 2 then CheckRowDrag;
        if I = 5 then
        begin
          FPages[5].ScrollY:=1040;
          Render;
          Check(FWorkspace.Exercise, 'Switch layouts, reveal cues and reopen a nested document');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('docking-theme-%d', [J]));
          FHost.Context.CancelInput;
          FPages[5].ScrollY:=0;
          Render;
        end;
        if I = 6 then
        begin
          CheckNotifications;
          WindowA:=OpenPrompt(81);
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('confirmation-theme-%d', [J]));
          WindowA.ExecuteCancel;
          Check(WindowA.ModalResult = gmrNo, 'Confirmation declines');
          WindowA:=OpenPrompt(83);
          TGuiInputDialog(WindowA).Edit.Text:='0';
          WindowA.ExecuteDefault;
          Check(WindowA.Visible AND (TGuiInputDialog(WindowA).ErrorText <> ''), 'Prompt rejects invalid speed');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('input-dialog-theme-%d', [J]));
          WindowA.ExecuteCancel;
          WindowA:=OpenPrompt(84);
          UpdateLabProgress(FJob, 3600);
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('progress-dialog-theme-%d', [J]));
          WindowA.ExecuteCancel;
          UpdateLabProgress(FJob, 3700);
          Check((FJob = nil) AND (WindowA.ModalResult = gmrCancel), 'Prompt cancellation acknowledged');
          Render;
        end;
        if I = 7 then
        begin
          FPages[7].ScrollY:=FPages[7].MaxScrollY;
          Render;
          Check(FTextureDemo.Exercise, 'Texture inspection and zoom anchor');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('texture-theme-%d', [J]));
          FPages[7].ScrollY:=0;
          Render;
        end;
        if I = 8 then Check(FHost.Profiling AND NOT Assigned(FHost.Context.Observer) AND (FHost.FrameStats.Batches > 0) AND (FHost.FrameStats.TextTextures > 0),
          'Stress page collects frame statistics');
        if I = 8 then
        begin
          FPages[8].ScrollY:=716;
          Render;
          Render;
          Check(FInspectorDemo.Exercise, 'Pick clipped label, trace shortcut, inspect control cost and browse texture and font metadata');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('devtools-theme-%d', [J]));
          FHost.Context.CancelInput;
          FPages[8].ScrollY:=0;
          Render;
        end;
        if I = 9 then Check(NOT FHost.Profiling AND NOT Assigned(FHost.Context.Observer), 'Profiling and tools stop on leaving stress page');
        if I = 16 then CheckCurveDemo;
        if I = 17 then CheckNodeDemo;
        if I = 18 then CheckGridDemo;
        if I = 19 then
        begin
          CheckCommandsDemo;
          FPages[19].ScrollY:=FPages[19].MaxScrollY;
          Check(FConsoleDemo.Exercise, 'Console Tab completion and severity / message filters');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('console-theme-%d', [J]));
          FPages[19].ScrollY:=0;
          Render;
        end;
        if I = 20 then CheckFileDemo;
        if I = 21 then CheckPickers;
        if I = 22 then CheckDocuments;
        if I = 23 then CheckAnimation;
        if I = 24 then CheckAudio;
        if I = 25 then CheckGrading;
        if I = 26 then CheckChat;
        if I = 29 then CheckVectorAnimation;
        if I = 30 then CheckMarkdown;
        if I = 3 then
        begin
          FPages[3].ScrollY:=FPages[3].MaxScrollY;
          Check(FPlots.Exercise, 'Stream inspection, constant channels and row trends');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('plots-theme-%d', [J]));
          FPages[3].ScrollY:=0;
          Render;
        end;
        if I = 10 then
        begin
          CheckExpanders;
          CheckTagChoice;
          CheckNumericEdit;
          CheckClipColor;
          FPages[10].ScrollY:=500;
          Render;
          Check(FTransform.Exercise(FHost.Context), 'Transform bindings, layer switch during drag, removal, undo and grid command');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('transform-theme-%d', [J]));
          FPages[10].ScrollY:=FPages[10].MaxScrollY;
          Check(FAxes.Exercise, 'Linked transform, angle wrap and axis reset');
          Render;
          if CaptureDir <> '' then CaptureFrame(Format('axes-theme-%d', [J]));
          FHost.Context.CancelInput;
          FPages[10].ScrollY:=0;
          Render;
        end;
        if I = 11 then CheckMixerAppearance;
        if I = 13 then
        begin
          CheckLayerProperties;
          CheckDesignerScenes;
        end;
        if I = 15 then
        begin
          CheckThumbnails;
          CheckGallerySearch;
        end;
        if CaptureDir <> '' then
        begin
          CaptureFrame(Format('page-%.2d-theme-%d', [I, J]));
          if I = 12 then
          begin
            FTimelineDemo.Timeline.ScrollY:=10000;
            CaptureFrame(Format('timeline-bottom-theme-%d', [J]));
            FTimelineDemo.Timeline.ScrollY:=0;
          end;
          if I = 26 then
          begin
            FChatDemo.Chat.SelectedIndex:=FChatDemo.Chat.MessageCount - 1;
            CaptureFrame(Format('chat-outgoing-theme-%d', [J]));
            FChatDemo.Chat.SelectedIndex:=FChatDemo.Chat.MessageCount - 2;
            CaptureFrame(Format('chat-incoming-theme-%d', [J]));
            FChatDemo.Chat.SelectedIndex:=-1;
          end;
          if I = 13 then
          begin
            FDesignerDemo.ScenePicker.DroppedDown:=True;
            CaptureFrame(Format('scene-picker-theme-%d', [J]));
            FDesignerDemo.ScenePicker.DroppedDown:=False;
          end;
          if I = 2 then
          begin
            FTable.SortByColumn(1, gsdDescending);
            FTable.SelectedIndex:=1;
            FTable.RowSelected[2]:=True;
            FTable.RowSelected[4]:=True;
            FHost.Context.SetFocus(FTable);
            CaptureFrame(Format('table-selection-theme-%d', [J]));
            FTable.SortByColumn(1, gsdAscending);
            FTable.SelectedIndex:=1;
            FPages[2].ScrollY:=10000;
            FPages[2].ScrollY:=600;
            CaptureFrame(Format('radio-group-theme-%d',[J]));
            FPages[2].ScrollY:=10000;
            CaptureFrame(Format('wheel-picker-theme-%d',[J]));
            FHost.Context.SetFocus(FEditableCombo);
            FEditableCombo.SelectAll;
            CaptureFrame(Format('editable-combo-theme-%d',[J]));
            Event:=Default(TSDL_Event);
            Event.type_:=SDL_EVENT_TEXT_INPUT;
            Event.text.windowID:=SDL_GetWindowID(FWindow);
            Event.text.text:='me';
            FHost.ProcessEvent(Event);
            CaptureFrame(Format('autocomplete-combo-theme-%d',[J]));
            FEditableCombo.DroppedDown:=True;
            CaptureFrame(Format('combo-popup-theme-%d',[J]));
            FEditableCombo.DroppedDown:=False;
            FEditableCombo.CancelEdit;
            FEditableCombo.ClearSelection;
            FPages[2].ScrollY:=0;
          end;
          if I = 0 then
          begin
            FHost.Context.SetFocus(FThemeSelect);
            FillChar(Event, SizeOf(Event), 0);
            Event.type_:=SDL_EVENT_KEY_DOWN;
            Event.key.windowID:=SDL_GetWindowID(FWindow);
            if J = 6 then
            begin
              CaptureFrame('classic-combo-focus');
              FThemeSelect.DroppedDown:=True;
              Event.key.key:=SDLK_UP;
              FHost.ProcessEvent(Event);
              CaptureFrame('classic-combo-highlight');
              FThemeSelect.DroppedDown:=False;
            end;
            Event.key.key:=9; // Tab: font selector, then primary action.
            FHost.ProcessEvent(Event);
            FHost.ProcessEvent(Event);
            Check(Assigned(FHost.Context.FocusedControl) AND FHost.Context.FocusedControl.FocusVisible,
              'Keyboard navigation exposes focus treatment');
            CaptureFrame(Format('focus-theme-%d', [J]));
            FPages[0].ScrollY:=FPages[0].MaxScrollY - 150;
            CaptureFrame(Format('alignment-theme-%d', [J]));
            FPages[0].ScrollY:=FPages[0].MaxScrollY - 150;
            CaptureFrame(Format('delay-button-theme-%d',[J]));
            FPages[0].ScrollY:=0;
          end;
          if I = 3 then
          begin
            FPages[3].ScrollY:=500;
            CaptureFrame(Format('activity-indicator-theme-%d',[J]));
            CaptureFrame(Format('knob-theme-%d',[J]));
            FPages[3].ScrollY:=FPages[3].MaxScrollY - 410;
            CaptureFrame(Format('range-slider-theme-%d',[J]));
            FHost.Context.SetFocus(FRangeSlider);
            FillChar(Event,SizeOf(Event),0);
            Event.type_:=SDL_EVENT_KEY_DOWN;
            Event.key.windowID:=SDL_GetWindowID(FWindow);
            Event.key.key:=32;
            FHost.ProcessEvent(Event);
            CaptureFrame(Format('range-slider-focus-theme-%d',[J]));
            FHost.Context.SetFocus(FSpinEditor);
            FSpinEditor.SelectAll;
            CaptureFrame(Format('spin-editor-theme-%d',[J]));
            FPages[3].ScrollY:=0;
          end;
          if I = 4 then
          begin
            FPages[4].ScrollY:=370;
            CaptureFrame(Format('scroll-area-theme-%d', [J]));
            FPages[4].ScrollY:=10000;
            CaptureFrame(Format('scrollbar-comparison-theme-%d', [J]));
            FPages[4].ScrollY:=0;
          end;
          if I = 1 then
          begin
            SavedMemoText:=FMemo.Text;
            ExecuteAction(27);
            CaptureFrame(Format('memo-composition-theme-%d',[J]));
            FHost.Context.CancelInput;
            FMemo.Text:=SavedMemoText;
            FMemo.ClearSelection;
            FHost.Context.SetFocus(FMemo);
            FMemo.SetSelection(25, 170);
            CaptureFrame(Format('wrapped-selection-theme-%d', [J]));
            FHost.Context.SetFocus(FThemeSelect);
            FMemo.ClearSelection;
            SavedTooltipDelay:=FHost.Context.TooltipDelay;
            FHost.Context.TooltipDelay:=0;
            MenuEvent:=Default(TGuiEvent);
            MenuEvent.Kind:=gekMouseMove;
            MenuEvent.Position:=GuiPoint(FMemo.AbsoluteBounds.Left + 100, FMemo.AbsoluteBounds.Top + 30);
            FHost.Context.ProcessEvent(MenuEvent);
            CaptureFrame(Format('wrapped-tooltip-theme-%d', [J]));
            FHost.Context.TooltipDelay:=SavedTooltipDelay;
            FHost.Context.CancelInput;
          end;
          if I = 5 then
          begin
            FToolWindow.FloatAt(GuiPoint(92, 48));
            CaptureFrame(Format('floating-tools-theme-%d', [J]));
            FToolWindow.DockTo(gaTop);
            FPages[I].ScrollY:=FPages[I].MaxScrollY;
            CaptureFrame(Format('bottom-tabs-theme-%d',[J]));
            FPages[I].ScrollY:=0;
            FHost.Context.SetFocus(FLabMenu);
            MenuEvent:=Default(TGuiEvent);
            MenuEvent.Kind:=gekKeyDown;
            MenuEvent.KeyCode:=$40000051;
            FLabMenu.HandleEvent(MenuEvent);
            MenuEvent.Handled:=False;
            FLabMenu.HandleEvent(MenuEvent);
            MenuEvent.KeyCode:=$4000004F;
            MenuEvent.Handled:=False;
            FLabMenu.HandleEvent(MenuEvent);
            CaptureFrame(Format('menus-theme-%d', [J]));
            FHost.Context.SetFocus(FThemeSelect);
            FLabPopup.PopupAt(GuiPoint(500, 350));
            CaptureFrame(Format('context-menu-theme-%d', [J]));
            MenuEvent:=Default(TGuiEvent);
            MenuEvent.Kind:=gekKeyDown;
            MenuEvent.KeyCode:=27;
            FLabPopup.HandleEvent(MenuEvent);
          end;
          if I = 6 then
          begin
            OpenDialog(False, False);
            WindowA:=TGuiDialog(FHost.Context.Layers[glkDialog].Children[FHost.Context.Layers[glkDialog].ChildCount - 1]);
            SetBoundsPosition(WindowA, 320, 200);
            OpenDialog(False, False);
            WindowB:=TGuiDialog(FHost.Context.Layers[glkDialog].Children[FHost.Context.Layers[glkDialog].ChildCount - 1]);
            SetBoundsPosition(WindowB, 520, 330);
            CaptureFrame(Format('dialog-windows-theme-%d', [J]));
            WindowB.Close;
            WindowA.Close;
          end;
        end;
      end;
    end;
    SelectPage(32);
    Check(FGameDemo.Exercise, 'Game inventory, spell wheel, dialogue and bindings');
    SelectPage(31);
    ExecuteAction(33);
    Tick;
    Render;
    Check((FWallCPU.Value = 83) AND (FWallRAM.Value = 42) AND (FWallBank.Values[0] = 92), 'Change wallboard load');
    ExecuteAction(33);
    Tick;
    Render;
    Check((FWallCPU.Value = 38) AND (FWallRAM.Value = 64) AND (FWallBank.Values[0] = 32), 'Retarget wallboard load');
    SelectPage(8);
    FCount.Value:=1000;
    ExecuteAction(60);
    Render;
    FReport.Add(Format('OBSERVATION: 1000-control frame submission %.2f ms (not a benchmark assertion)', [FRenderMs]));
    Check(FDynamic.ChildCount = 1000, 'Create and render 1000 dynamic controls');
    ExecuteAction(62);
    ExecuteAction(61);
    Check(FDynamic.ChildCount = 0, 'Clear stress controls');
    FCount.Value:=4;
    ExecuteAction(65);
    Draft:=TGuiEdit(FBuilder.Find('draft'));
    Draft.Text:='Unsaved layer';
    FHost.Context.SetFocus(Draft);
    FCount.Value:=2;
    ExecuteAction(65);
    Render;
    Check((FBuilder.Find('draft') = Draft) AND (Draft.Text = 'Unsaved layer') AND (FHost.Context.FocusedControl = Draft) AND
      (FDynamic.ChildCount = 4), 'Refreshing the builder panel retains focus and draft while trimming slots');
    ExecuteAction(61);
    SelectPage(6);
    FDesktopDialogs.Checked:=True;
    OpenDialog(True, True);
    Render;
    WindowA:=TGuiModalOverlay(FHost.Context.ModalControl).Dialog;
    WindowA.ClientPanel.Children[0].PerformClick;
    Check(WindowA.DesktopFloating, 'Test Lab desktop button opens the live modal on the desktop');
    WindowA.ClientPanel.Children[0].PerformClick;
    Check(NOT WindowA.DesktopFloating AND (WindowA.Parent = FHost.Context.ModalControl),
      'Test Lab desktop button recalls the same modal');
    WindowA.ClientPanel.Children[0].PerformClick;
    OpenDialog(True, False);
    Render;
    WindowB:=TGuiModalOverlay(FHost.Context.ModalControl).Dialog;
    WindowB.ExecuteDefault;
    Check(WindowA.DesktopFloating AND (TGuiModalOverlay(FHost.Context.ModalControl).Dialog = WindowA),
      'Closing nested dialog reveals the detached parent modal');
    WindowA.ExecuteCancel;
    Check(FHost.Context.ModalControl = nil, 'Close nested modal stack');
    FDesktopDialogs.Checked:=False;
    SelectPage(9);
    ExecuteAction(70);
    FileName:=CommandValue('report');
    if FileName <> '' then ExportReport(FileName);
    Result:=FFailures = 0;
    Writeln(Format('Test Lab finished: %d passed, %d failed.', [FPasses, FFailures]));
    Exit;
  end;
  FRunning:=True;
  while FRunning do
  begin
    while SDL_PollEvent(@Event) do
    begin
      Inc(FEvents);
      if (Event.type_ = SDL_EVENT_QUIT) OR ((Event.type_ = SDL_EVENT_WINDOW_CLOSE_REQUESTED) AND
        (Event.window.windowID = SDL_GetWindowID(FWindow))) then FRunning:=False
      else if (Event.type_ = SDL_EVENT_SYSTEM_THEME_CHANGED) AND (FThemeSelect.SelectedIndex = 5) then ApplyTheme
      else if NOT FHost.ProcessEvent(Event) AND (FCurrentPage = 32) AND GuiEventFromSDL3(Event, GameInput) then
        FGameDemo.TryCast(GameInput);
    end;
    if FPending <> 0 then
    begin
      ActionCode:=FPending;
      FPending:=0;
      try
        ExecuteAction(ActionCode);
      except
        on E: Exception do
      begin
        Log('ERROR: ' + E.Message);
        Check(False, E.Message);
      end;
      end;
    end;
    Tick;
    Render;
    SDL_RenderPresent(FRenderer);
    Inc(FFrames);
    SDL_Delay(16);
  end;
  FileName:=CommandValue('report');
  if FileName <> '' then ExportReport(FileName);
  Result:=True;
end;

end.
