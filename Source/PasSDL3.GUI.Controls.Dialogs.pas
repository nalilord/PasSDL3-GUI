unit PasSDL3.GUI.Controls.Dialogs;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  Math,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Renderer.Canvas,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.Buttons;

type
  TGuiModalResult = (
    gmrNone,
    gmrOk,
    gmrCancel,
    gmrClose,
    gmrYes,
    gmrNo,
    gmrCustom
  );

  TGuiDialogWindowMode = (gdwmEmbedded, gdwmFixed, gdwmMovable, gdwmResizable);
  TGuiDialogButton = (gdbMinimize, gdbMaximize, gdbClose);
  TGuiDialogButtons = set of TGuiDialogButton;
  TGuiDialogState = (gdsNormal, gdsMinimized, gdsMaximized);
  TGuiStandardButton = (gsbOk, gsbCancel, gsbYes, gsbNo, gsbClose);
  TGuiStandardButtons = set of TGuiStandardButton;

  TGuiToolFloatScope = (gtfsWorkspace, gtfsDesktop);

  TGuiDesktopDragStage = (gddsPreview, gddsDrop, gddsCancel, gddsRedock);

  TGuiToolWindowPeer = class
  public
    procedure ReturnToWorkspace; virtual; abstract;
    procedure ReleaseWindow; virtual; abstract;
    function GetPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean; virtual;
    function RestorePlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean; virtual;
  end;

  TGuiDialog = class(TGuiPanel)
  private
    FFloatScope: TGuiToolFloatScope;
    FDesktopPeer: TGuiToolWindowPeer;
    FDesktopOnDemand: Boolean;
    FDesktopRevision: UInt64;
    FWindowMode: TGuiDialogWindowMode;
    FShowTitleBar, FMovable, FResizable: Boolean;
    FTitleBarHeight: TGuiFloat;
    FCustomTitleHeight: Boolean;
    FTitleButtons: TGuiDialogButtons;
    FWindowState, FBeforeMinimize: TGuiDialogState;
    FNormalBounds: TGuiRect;
    FClientWasVisible, FButtonsWereVisible: Boolean;
    FPressedTitleButton: Integer;
    FDragEdges: Integer;
    FDragPoint: TGuiPoint;
    FDragBounds: TGuiRect;
    FUserPlaced: Boolean;
    function GetDesktopFloating: Boolean;
    function RequestDesktop(const AOrigin: TGuiPoint): Boolean;
    procedure SetWindowMode(AValue: TGuiDialogWindowMode);
    procedure SetShowTitleBar(AValue: Boolean);
    procedure UpdateTitleBarHeight(AValue: TGuiFloat);
    procedure SetTitleBarHeight(AValue: TGuiFloat);
    procedure SetMovable(AValue: Boolean);
    procedure SetResizable(AValue: Boolean);
    procedure SetTitleButtons(AValue: TGuiDialogButtons);
    procedure SetWindowState(AValue: TGuiDialogState);
    function TitleButtonRect(AButton: TGuiDialogButton): TGuiRect;
    function TitleButtonAt(const APoint: TGuiPoint): Integer;
    function GetActive: Boolean;
    function DragEdgesAt(const APoint: TGuiPoint): Integer;
  private
    FStandardButtons: TGuiStandardButtons;
    procedure SetStandardButtons(AValue: TGuiStandardButtons);
  private
    FTitle: String;
    FMessage: String;
    FClientPanel: TGuiPanel;
    FButtonPanel: TGuiStackPanel;
    FDefaultButton: TGuiButton;
    FCancelButton: TGuiButton;
    FButtonResults: TList;
    FModalResult: TGuiModalResult;
    FOnClose: TGuiNotifyEvent;
    procedure ArrangeButtons(AWidth: TGuiFloat);
    procedure DialogButtonClicked(Sender: TGuiControl);
    procedure SetTitle(const AValue: String);
    procedure SetMessage(const AValue: String);
    function GetButtonCount: Integer;
    function GetButtonModalResult(AButton: TGuiButton): TGuiModalResult;
  protected
    function DefaultTitleBarHeight: TGuiFloat; virtual;
    function HasWindowCaption: Boolean; virtual;
    procedure SetParent(AParent: TGuiControl); override;
    procedure SetFloatScope(AValue: TGuiToolFloatScope); virtual;
    procedure PaintMessage(ACanvas: TGuiCanvas; const ARect: TGuiRect); virtual;
    procedure PaintWindowSurface(ACanvas: TGuiCanvas; const ARect: TGuiRect;
      const AFrameColor: TGuiColor); virtual;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ApplyTitleMetrics;
    function AddButton(const ACaption: String; ADefault: Boolean = False; AModalResult: TGuiModalResult = gmrClose): TGuiButton;
    procedure Close(AModalResult: TGuiModalResult = gmrClose); virtual;
    { Shows the dialog above everything else, centered, until it closes. The dialog
      may be hidden on a form, where it stays after closing. Returns at once: OnClose
      tells when it is over and ModalResult how. }
    procedure ShowModal;
    { Buttons at the bottom that close the dialog with their result. }
    property StandardButtons: TGuiStandardButtons read FStandardButtons write SetStandardButtons;
    procedure ExecuteDefault;
    procedure ExecuteCancel;
    function DispatchShortcut(var AEvent: TGuiEvent): Boolean; override;
    procedure Activate;
    function FloatOnDesktop: Boolean;
    procedure ReturnToWorkspace;
    procedure AttachDesktopPeer(APeer: TGuiToolWindowPeer);
    function DesktopPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean;
    function RestoreDesktopPlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean;
    function DesktopDock(AStage: TGuiDesktopDragStage; const APoint: TGuiPoint): Boolean; virtual;
    function IsTitleDragPoint(const APoint: TGuiPoint): Boolean;
    function GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean; virtual;
    property FloatScope: TGuiToolFloatScope read FFloatScope write SetFloatScope;
    property DesktopFloating: Boolean read GetDesktopFloating;
    { Static panels may opt in. Invalidate after external model or image changes. }
    procedure InvalidateDesktop;
    property DesktopOnDemand: Boolean read FDesktopOnDemand write FDesktopOnDemand;
    property DesktopRevision: UInt64 read FDesktopRevision;
    function ActivateWindow: Boolean; override;
    function KeepCurrentFocusOnPointerDown: Boolean; override;
    function DefinesFocusScope: Boolean; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure Minimize;
    procedure Maximize;
    procedure Restore;
    function HasUserPlacement: Boolean;
    procedure PlaceAt(const ABounds: TGuiRect);
    property TitleButtons: TGuiDialogButtons read FTitleButtons write SetTitleButtons;
    property WindowState: TGuiDialogState read FWindowState write SetWindowState;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    property WindowMode: TGuiDialogWindowMode read FWindowMode write SetWindowMode;
    property ShowTitleBar: Boolean read FShowTitleBar write SetShowTitleBar;
    property TitleBarHeight: TGuiFloat read FTitleBarHeight write SetTitleBarHeight;
    property Movable: Boolean read FMovable write SetMovable;
    property Resizable: Boolean read FResizable write SetResizable;
    property Active: Boolean read GetActive;
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    property Title: String read FTitle write SetTitle;
    property MessageText: String read FMessage write SetMessage;
    property ClientPanel: TGuiPanel read FClientPanel;
    property ButtonPanel: TGuiStackPanel read FButtonPanel;
    property DefaultButton: TGuiButton read FDefaultButton;
    property CancelButton: TGuiButton read FCancelButton;
    property ButtonCount: Integer read GetButtonCount;
    property ModalResult: TGuiModalResult read FModalResult write FModalResult;
    property OnClose: TGuiNotifyEvent read FOnClose write FOnClose;
  end;

  TGuiDockEdges = set of gaTop..gaRight;

  TGuiToolWindow = class(TGuiDialog)
  private
    FDockedTitleBar: Boolean;
    procedure SetDockedTitleBar(AValue: Boolean);
    procedure ApplyDockHeader;
  private
    FAllowedEdges: TGuiDockEdges;
    FDockThickness, FMinDockThickness, FMaxDockThickness: TGuiFloat;
    FDockResizable, FDockResizing, FDockResizeExplicit: Boolean;
    FStartThickness: TGuiFloat;
    FFloatingSize: TGuiSize;
    FTracking, FDragging: Boolean;
    FStartPoint, FGrabOffset: TGuiPoint;
    FStartBounds: TGuiRect;
    FStartAlign, FTarget, FLastDock: TGuiAlign;
    FAllowSplit, FFloatingResizable: Boolean;
    FMinSplitWidth: TGuiFloat;
    FSplitHost, FHoverHost, FStartHost: TGuiToolWindow;
    FSplitEdge, FStartEdge: TGuiAlign;
    function SplitSibling(AHost: TGuiToolWindow): Boolean;
    function GetSplitHost: TGuiToolWindow;
    function GetDockResizable: Boolean;
    function SplitChild(AEdge: TGuiAlign): TGuiToolWindow;
    function SplitRect(const AColumn: TGuiRect; AEdge: TGuiAlign): TGuiRect;
    procedure SetDockResizable(AValue: Boolean);
    function DockResizeAt(const APoint: TGuiPoint): Boolean;
    procedure ResizeDock(const APoint: TGuiPoint);
    procedure SetAllowedEdges(AValue: TGuiDockEdges);
    procedure SetDockThickness(AValue: TGuiFloat);
    procedure SetFloatingSize(const AValue: TGuiSize);
    function HostRect: TGuiRect;
    function SideDockArea(AWorkspace: TGuiControl): TGuiRect;
    function EdgeRect(AWorkspace: TGuiControl; AEdge: TGuiAlign; AThickness: TGuiFloat): TGuiRect;
    function EdgeAt(const APoint: TGuiPoint): TGuiAlign;
    function GripRect: TGuiRect;
    function DragHandleAt(const APoint: TGuiPoint): Boolean;
    procedure MovePalette(const APoint: TGuiPoint; AContinueDrag: Boolean);
  protected
    procedure ArrangePanel(const R: TGuiRect); virtual;
    function DefaultTitleBarHeight: TGuiFloat; override;
    function HasWindowCaption: Boolean; override;
    procedure SetFloatScope(AValue: TGuiToolFloatScope); override;
    procedure PaintWindowSurface(ACanvas: TGuiCanvas; const ARect: TGuiRect;
      const AFrameColor: TGuiColor); override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    function IsTopBar: Boolean; override;
    constructor Create; override;
    function HitTest(const APoint: TGuiPoint): TGuiControl; override;
    function GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean; override;
    procedure PaintDockTargets(ACanvas: TGuiCanvas; AWorkspace: TGuiControl; ATarget: TGuiAlign);
    function WorkspaceContains(AWorkspace: TGuiControl; const APoint: TGuiPoint): Boolean;
    function DockEdgeAt(AWorkspace: TGuiControl; const APoint: TGuiPoint): TGuiAlign;
    procedure DockTo(AEdge: TGuiAlign);
    // A side column has one optional slot at each end.
    property FloatingResizable: Boolean read FFloatingResizable write FFloatingResizable;
    property AllowSplitDock: Boolean read FAllowSplit write FAllowSplit;
    property MinSplitWidth: TGuiFloat read FMinSplitWidth write FMinSplitWidth;
    property SplitHost: TGuiToolWindow read GetSplitHost;
    property SplitEdge: TGuiAlign read FSplitEdge;
    function DockSplit(AHost: TGuiToolWindow; AEdge: TGuiAlign): Boolean;
    procedure DropDockTarget(AEdge: TGuiAlign);
    procedure RestoreWorkspaceDrag(AAlign: TGuiAlign; const ABounds: TGuiRect);
    procedure FloatAt(const APosition: TGuiPoint);
    procedure Arrange(const ABounds: TGuiRect); override;
    procedure PaintOverlay(ACanvas: TGuiCanvas); override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure DetachedFromContext; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    property AllowedEdges: TGuiDockEdges read FAllowedEdges write SetAllowedEdges;
    // Toolbars keep their compact grip. Panels can retain a draggable caption and close button.
    property DockedTitleBar: Boolean read FDockedTitleBar write SetDockedTitleBar;
    property DockThickness: TGuiFloat read FDockThickness write SetDockThickness;
    // Drag limits apply only to the inner edge. Zero maximum uses the workspace extent.
    property DockResizable: Boolean read GetDockResizable write SetDockResizable;
    property MinDockThickness: TGuiFloat read FMinDockThickness write FMinDockThickness;
    property MaxDockThickness: TGuiFloat read FMaxDockThickness write FMaxDockThickness;
    property FloatingSize: TGuiSize read FFloatingSize write SetFloatingSize;
  end;

  TGuiDialogAnchor = class(TGuiControl)
  public
    function HostedDialog: TGuiDialog; virtual; abstract;
  end;

  TGuiModalOverlay = class(TGuiPanel)
  private
    FDialog: TGuiDialog;
    FDimColor: TGuiColor;
    function GetDialog: TGuiDialog;
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Remove(AControl: TGuiControl); override;
    procedure Add(AControl: TGuiControl); override;
    class function CreateWithDialog(ADialog: TGuiDialog): TGuiModalOverlay;
    procedure Arrange(const ABounds: TGuiRect); override;
    property Dialog: TGuiDialog read GetDialog;
    property DimColor: TGuiColor read FDimColor write FDimColor;
  end;

implementation

uses
  PasSDL3.GUI.Classic, PasSDL3.GUI.Controls.Bars;

const
  DockResizeWidth = 6;

constructor TGuiDialog.Create;
begin
  inherited Create;
  FTitle:='Dialog';
  FShowTitleBar:=True;
  FTitleBarHeight:=DefaultTitleBarHeight;
  FPressedTitleButton:=-1;
  FMessage:='';
  StyleClass:='Card';
  Padding:=GuiBoxLTRB(18, FTitleBarHeight + 8, 18, 64);
  ClipChildren:=True;
  MinWidth:=260;
  MinHeight:=160;
  FButtonResults:=TList.Create;
  FModalResult:=gmrNone;

  FClientPanel:=TGuiTransparentPanel.Create;
  FClientPanel.BackgroundColor:=GuiColor(0, 0, 0, 0);
  FClientPanel.BorderColor:=GuiColor(0, 0, 0, 0);
  inherited Add(FClientPanel);

  FButtonPanel:=TGuiTransparentStackPanel.Create;
  FButtonPanel.Orientation:=goHorizontal;
  FButtonPanel.Spacing:=8;
  FButtonPanel.AutoSizeToContent:=False;
  FButtonPanel.BackgroundColor:=GuiColor(0, 0, 0, 0);
  FButtonPanel.BorderColor:=GuiColor(0, 0, 0, 0);
  FButtonPanel.Visible:=False;
  inherited Add(FButtonPanel);
end;

destructor TGuiDialog.Destroy;
begin
  FButtonResults.Free;
  inherited Destroy;
end;

procedure TGuiDialog.SetTitle(const AValue: String);
begin
  FTitle:=AValue;
end;

procedure TGuiDialog.SetMessage(const AValue: String);
begin
  FMessage:=AValue;
end;

function TGuiDialog.GetButtonCount: Integer;
begin
  Result:=FButtonPanel.ChildCount;
end;

function TGuiDialog.GetButtonModalResult(AButton: TGuiButton): TGuiModalResult;
var
  I: Integer;
begin
  Result:=gmrClose;

  if NOT Assigned(AButton) then
    Exit;

  for I:=0 to FButtonPanel.ChildCount - 1 do
    if FButtonPanel.Children[I] = AButton then
    begin
      if I < FButtonResults.Count then
        Result:=TGuiModalResult(NativeInt(FButtonResults[I]));
      Exit;
    end;
end;

procedure TGuiDialog.DialogButtonClicked(Sender: TGuiControl);
begin
  if Sender IS TGuiButton then
    Close(GetButtonModalResult(TGuiButton(Sender)))
  else
    Close(gmrClose);
end;

type
  { Stands in for a dialog on its form while the dialog is above it, and takes the
    dialog along when the form goes away. }
  TGuiDialogHome = class(TGuiControl)
  private
    FDialog: TGuiControlRef;
  public
    constructor CreateFor(ADialog: TGuiDialog);
    destructor Destroy; override;
  end;

constructor TGuiDialogHome.CreateFor(ADialog: TGuiDialog);
begin
  Create;
  Visible:=False;
  FDialog:=TGuiControlRef.Create(ADialog);
end;

destructor TGuiDialogHome.Destroy;
begin
  if Assigned(FDialog) AND Assigned(FDialog.Control) AND (FDialog.Control.Parent IS TGuiModalOverlay) then FDialog.Control.Parent.Free;
  FDialog.Free;
  inherited;
end;

procedure TGuiDialog.ShowModal;
var
  Services: TGuiContextServices;
  Home: TGuiControl;
  Overlay: TGuiModalOverlay;
begin
  Services:=Context;
  if NOT Assigned(Services) then raise EInvalidOperation.Create('The dialog has to be on a form that a window shows');
  { An embedded dialog is part of the form and cannot close. }
  if FWindowMode = gdwmEmbedded then WindowMode:=gdwmMovable;
  if NOT (Parent IS TGuiModalOverlay) then
  begin
    Home:=Parent;
    TGuiModalOverlay.CreateWithDialog(Self);
    if Assigned(Home) then Home.Add(TGuiDialogHome.CreateFor(Self));
  end;
  Overlay:=TGuiModalOverlay(Parent);
  FModalResult:=gmrNone;
  Align:=gaNone;
  Anchors:=[ganLeft, ganTop];
  Visible:=True;
  Overlay.Bounds:=GuiRect(0, 0, Services.Root.Bounds.Width, Services.Root.Bounds.Height);
  Overlay.Anchors:=[ganLeft, ganTop, ganRight, ganBottom];
  Services.ShowModal(Overlay);
  Overlay.Arrange(Overlay.Bounds);
  Activate;
end;

procedure TGuiDialog.SetStandardButtons(AValue: TGuiStandardButtons);
const
  CAPTIONS: array[TGuiStandardButton] of String = ('OK', 'Cancel', 'Yes', 'No', 'Close');
  RESULTS: array[TGuiStandardButton] of TGuiModalResult = (gmrOk, gmrCancel, gmrYes, gmrNo, gmrClose);
  ORDER: array[0..4] of TGuiStandardButton = (gsbYes, gsbNo, gsbOk, gsbCancel, gsbClose);
var
  I: Integer;
  Button: TGuiStandardButton;
  Main: Boolean;
begin
  if FStandardButtons = AValue then Exit;
  FStandardButtons:=AValue;
  FButtonPanel.Clear;
  FButtonPanel.Visible:=False;
  FButtonResults.Clear;
  FDefaultButton:=nil;
  FCancelButton:=nil;
  for I:=0 to High(ORDER) do
  begin
    Button:=ORDER[I];
    if NOT (Button IN AValue) then Continue;
    Main:=NOT Assigned(FDefaultButton) AND (Button IN [gsbOk, gsbYes]);
    AddButton(CAPTIONS[Button], Main, RESULTS[Button]);
    if Main then FDefaultButton.StyleClass:='Primary';
  end;
  InvalidateLayout;
end;

function TGuiDialog.AddButton(const ACaption: String; ADefault: Boolean; AModalResult: TGuiModalResult): TGuiButton;
begin
  Result:=TGuiButton.Create;
  Result.Bounds:=GuiRect(0, 0, 104, 38);
  Result.Caption:=ACaption;
  Result.OnClick:=DialogButtonClicked;

  if ADefault then
    FDefaultButton:=Result;

  if AModalResult IN [gmrCancel, gmrClose] then
    FCancelButton:=Result;

  FButtonPanel.Add(Result);
  FButtonPanel.Visible:=True;
  FButtonResults.Add(Pointer(NativeInt(AModalResult)));
end;

procedure TGuiDialog.Close(AModalResult: TGuiModalResult);
begin
  if Assigned(FDesktopPeer) then
  begin
    if FWindowMode <> gdwmEmbedded then Visible:=False;
    FDesktopPeer.ReturnToWorkspace;
  end;
  FModalResult:=AModalResult;
  FDragEdges:=0;
  if HasWindowCaption then
  begin
    Visible:=False;
    if Assigned(Context) then
    begin
      if Parent IS TGuiModalOverlay then Context.CloseModal(Parent)
      else if Context.ModalControl = Self then Context.CloseModal(Self)
      else Context.RestoreFocus;
    end;
  end;

  if Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TGuiDialog.ExecuteDefault;
begin
  if Assigned(FDefaultButton) AND FDefaultButton.Enabled AND FDefaultButton.Visible then
    FDefaultButton.PerformClick
  else
    Close(gmrOk);
end;

procedure TGuiDialog.ExecuteCancel;
begin
  if Assigned(FCancelButton) AND FCancelButton.Enabled AND FCancelButton.Visible then
    FCancelButton.PerformClick
  else
    Close(gmrCancel);
end;

function TGuiDialog.DispatchShortcut(var AEvent: TGuiEvent): Boolean;
begin
  Result:=inherited DispatchShortcut(AEvent);
  { A focused child or its popup gets first refusal on Escape. }
  if Result OR AEvent.Handled OR (AEvent.Kind <> gekKeyDown) OR (AEvent.KeyCode <> 27) OR
    (AEvent.Modifiers <> []) OR NOT Assigned(FCancelButton) OR NOT Active then Exit;
  HandleEvent(AEvent);
  Result:=AEvent.Handled;
end;

procedure TGuiDialog.ArrangeButtons(AWidth: TGuiFloat);
var
  Desired: TGuiSize;
  Panel, R: TGuiRect;
  I, First: Integer;
  RowStart, RowEnd, RowTop, RowStep, RightEdge: TGuiFloat;

  procedure AlignRow(ALast: Integer);
  var J: Integer;
      Item: TGuiRect;
  begin
    for J:=First to ALast do
      if FButtonPanel.Children[J].Visible then
      begin
        Item:=FButtonPanel.Children[J].Bounds;
        Item.Left:=Item.Left + RightEdge - RowEnd;
        Item.Top:=Item.Top + RowTop;
        FButtonPanel.Children[J].Bounds:=Item;
      end;
  end;

begin
  FButtonPanel.Measure(GuiSize(AWidth, Bounds.Height), Desired);
  Panel:=GuiRect(0, 0, AWidth, Max(38, Desired.Height));
  if Desired.Width > 0 then Panel.Width:=Min(AWidth, Desired.Width);
  GuiClampControlBounds(FButtonPanel, Panel);
  Panel.Left:=Bounds.Width - Padding.Right - Panel.Width;
  Panel.Top:=Bounds.Height - 12 - Panel.Height;
  FButtonPanel.Arrange(Panel);
  if NOT FButtonPanel.Visible OR (Desired.Width <= Panel.Width) OR (FButtonPanel.Orientation <> goHorizontal) then Exit;

  { Split the stack at button boundaries. Keep the requested widths intact across resizes. }
  RightEdge:=Panel.Width - FButtonPanel.Padding.Right;
  RowStep:=Panel.Height - FButtonPanel.Padding.Top - FButtonPanel.Padding.Bottom + FButtonPanel.Spacing;
  RowTop:=0;
  First:=-1;
  RowEnd:=0;
  RowStart:=0;
  for I:=0 to FButtonPanel.ChildCount - 1 do
    if FButtonPanel.Children[I].Visible then
    begin
      R:=FButtonPanel.Children[I].Bounds;
      if (First >= 0) AND (R.Left + R.Width + FButtonPanel.Children[I].Margin.Right - RowStart >
        RightEdge - FButtonPanel.Padding.Left) then
      begin
        AlignRow(I - 1);
        RowTop:=RowTop + RowStep;
        First:=-1;
      end;
      if First < 0 then
      begin
        First:=I;
        RowStart:=R.Left - FButtonPanel.Children[I].Margin.Left;
      end;
      RowEnd:=R.Left + R.Width + FButtonPanel.Children[I].Margin.Right;
    end;
  if First >= 0 then AlignRow(FButtonPanel.ChildCount - 1);
  Panel.Top:=Panel.Top - RowTop;
  Panel.Height:=Panel.Height + RowTop;
  FButtonPanel.Bounds:=Panel;
end;

procedure TGuiDialog.Arrange(const ABounds: TGuiRect);
var
  ChildBounds: TGuiRect;
  DialogBounds: TGuiRect;
begin
  Bounds:=ABounds;
  if (FWindowState = gdsMaximized) AND Assigned(Parent) then
    Bounds:=GuiRect(0, 0, Parent.Bounds.Width, Parent.Bounds.Height);
  if FWindowState = gdsMinimized then
  begin
    DialogBounds:=Bounds;
    DialogBounds.Height:=FTitleBarHeight + 2;
    Bounds:=DialogBounds;
  end;
  ChildBounds:=GuiRect(Padding.Left, Padding.Top, Bounds.Width - Padding.Left - Padding.Right,
    Bounds.Height - Padding.Top - Padding.Bottom);
  ArrangeButtons(Max(0, ChildBounds.Width));
  if FButtonPanel.Visible then
    ChildBounds.Height:=Max(0, ChildBounds.Height - (FButtonPanel.Bounds.Height - 38));
  GuiClampControlBounds(FClientPanel, ChildBounds);
  FClientPanel.Bounds:=ChildBounds;
  FClientPanel.Arrange(ChildBounds);

  CompleteArrange;
end;

procedure TGuiDialog.SetWindowMode(AValue: TGuiDialogWindowMode);
begin
  if (AValue = gdwmEmbedded) AND Assigned(FDesktopPeer) then FDesktopPeer.ReturnToWorkspace;
  if (AValue = gdwmEmbedded) AND (FWindowState <> gdsNormal) then SetWindowState(gdsNormal);
  FWindowMode:=AValue;
  ApplyTitleMetrics;
  FDragEdges:=0;
  FMovable:=AValue IN [gdwmMovable, gdwmResizable];
  FResizable:=AValue = gdwmResizable;
  CanFocus:=AValue <> gdwmEmbedded;
  TabStop:=CanFocus;
end;

procedure TGuiDialog.SetShowTitleBar(AValue: Boolean);
var
  CurrentPadding: TGuiBox;
begin
  if FShowTitleBar = AValue then Exit;
  if (NOT AValue) AND (FWindowState = gdsMinimized) then Restore;
  CurrentPadding:=Padding;
  if AValue then CurrentPadding.Top:=CurrentPadding.Top + FTitleBarHeight
  else CurrentPadding.Top:=Max(0, CurrentPadding.Top - FTitleBarHeight);
  Padding:=CurrentPadding;
  FShowTitleBar:=AValue;
  FDragEdges:=0;
  InvalidateLayout;
end;

function TGuiDialog.DefaultTitleBarHeight: TGuiFloat;
begin
  Result:=32;
end;

function TGuiDialog.HasWindowCaption: Boolean;
begin
  Result:=FWindowMode <> gdwmEmbedded;
end;

procedure TGuiDialog.ApplyTitleMetrics;
begin
  if FCustomTitleHeight then Exit;
  if Style.ClassicEdges AND (FWindowMode <> gdwmEmbedded) then UpdateTitleBarHeight(GuiClassicTitleHeight)
  else UpdateTitleBarHeight(DefaultTitleBarHeight);
end;

procedure TGuiDialog.SetTitleBarHeight(AValue: TGuiFloat);
begin
  FCustomTitleHeight:=True;
  UpdateTitleBarHeight(Max(20, AValue));
end;

procedure TGuiDialog.UpdateTitleBarHeight(AValue: TGuiFloat);
var
  CurrentPadding: TGuiBox;
begin
  if FTitleBarHeight = AValue then Exit;
  if FShowTitleBar then
  begin
    CurrentPadding:=Padding;
    CurrentPadding.Top:=Max(0, CurrentPadding.Top + AValue - FTitleBarHeight);
    Padding:=CurrentPadding;
  end;
  FTitleBarHeight:=AValue;
  FDragEdges:=0;
  InvalidateLayout;
end;

procedure TGuiDialog.SetTitleButtons(AValue: TGuiDialogButtons);
begin
  FTitleButtons:=AValue;
  FPressedTitleButton:=-1;
end;

function TGuiDialog.TitleButtonRect(AButton: TGuiDialogButton): TGuiRect;
var
  B: TGuiDialogButton;
  Offset, Size: TGuiFloat;
  R: TGuiRect;
  Index: Integer;
begin
  R:=AbsoluteBounds;
  Result:=GuiRect(0, 0, 0, 0);
  if NOT HasWindowCaption OR NOT FShowTitleBar OR NOT (AButton IN FTitleButtons) then Exit;
  Size:=Max(20, FTitleBarHeight - 4);
  Offset:=4;
  Index:=0;
  for B:=High(TGuiDialogButton) downto Low(TGuiDialogButton) do
    if B IN FTitleButtons then
    begin
      if B = AButton then
      begin
        if Style.ClassicEdges then
          Exit(GuiClassicButtonRect(GuiClassicCaptionRect(R, FTitleBarHeight), Index, gdbClose IN FTitleButtons));
        Result:=GuiRect(R.Left + R.Width - Offset - Size, R.Top + 2, Size, FTitleBarHeight - 4);
        Exit;
      end;
      Inc(Index);
      Offset:=Offset + Size + 2;
    end;
end;

function TGuiDialog.TitleButtonAt(const APoint: TGuiPoint): Integer;
var B: TGuiDialogButton;
begin
  Result:=-1;
  for B:=Low(TGuiDialogButton) to High(TGuiDialogButton) do
    if GuiRectContains(TitleButtonRect(B), APoint) then
    begin
      Result:=Ord(B);
      Exit;
    end;
end;

procedure TGuiDialog.SetWindowState(AValue: TGuiDialogState);
var R: TGuiRect;
begin
  if (AValue = FWindowState) OR (FWindowMode = gdwmEmbedded) OR (Align <> gaNone) then Exit;
  if (AValue = gdsMinimized) AND NOT FShowTitleBar then Exit;
  if FWindowState = gdsNormal then FNormalBounds:=Bounds;
  if FWindowState = gdsMinimized then
  begin
    FClientPanel.Visible:=FClientWasVisible;
    FButtonPanel.Visible:=FButtonsWereVisible;
  end;
  if AValue = gdsMinimized then
  begin
    FBeforeMinimize:=FWindowState;
    FClientWasVisible:=FClientPanel.Visible;
    FButtonsWereVisible:=FButtonPanel.Visible;
    FClientPanel.Visible:=False;
    FButtonPanel.Visible:=False;
  end;
  R:=Bounds;
  if AValue = gdsNormal then R:=FNormalBounds;
  FWindowState:=AValue;
  FDragEdges:=0;
  FPressedTitleButton:=-1;
  FUserPlaced:=True;
  Arrange(R);
  if Assigned(Context) AND Active AND (AValue = gdsMinimized) then Context.SetFocus(Self);
end;

procedure TGuiDialog.Minimize;
begin
  SetWindowState(gdsMinimized);
end;

procedure TGuiDialog.Maximize;
begin
  SetWindowState(gdsMaximized);
end;

procedure TGuiDialog.Restore;
begin
  if FWindowState = gdsMinimized then SetWindowState(FBeforeMinimize)
  else SetWindowState(gdsNormal);
  if Assigned(Context) AND (Context.FocusedControl = Self) then
    Context.RestoreFocusWithin(Self, Self);
  Activate;
end;

procedure TGuiDialog.PlaceAt(const ABounds: TGuiRect);
begin
  FUserPlaced:=True;
  Arrange(ABounds);
end;

function TGuiDialog.HasUserPlacement: Boolean;
begin
  Result:=FUserPlaced;
end;

procedure TGuiDialog.SetMovable(AValue: Boolean);
begin
  FMovable:=AValue;
  FDragEdges:=0;
end;

procedure TGuiDialog.SetResizable(AValue: Boolean);
begin
  FResizable:=AValue;
  FDragEdges:=0;
end;

function TGuiDialog.GetActive: Boolean;
begin
  Result:=Assigned(Context) AND Context.ControlContains(Self, Context.FocusedControl);
end;

procedure TGuiDialog.Activate;
begin
  if (FWindowMode = gdwmEmbedded) OR NOT Visible OR NOT Enabled OR NOT Assigned(Context) then Exit;
  if Assigned(Context.ModalControl) AND NOT Context.ControlContains(Context.ModalControl, Self) then Exit;
  BringToFront;
  if Active then Exit;
  if Context.RestoreFocusWithin(Self, nil) then Exit;
  if Assigned(FDefaultButton) AND Context.SetFocus(FDefaultButton) then Exit;
  Context.SetFocus(Self);
end;

function TGuiDialog.DragEdgesAt(const APoint: TGuiPoint): Integer;
var
  R: TGuiRect;
  Edge: TGuiFloat;
  Hit: TGuiControl;
begin
  Result:=0;
  R:=AbsoluteBounds;
  if FWindowMode = gdwmEmbedded then Exit;
  if (TitleButtonAt(APoint) >= 0) OR (FWindowState = gdsMaximized) then Exit;
  if (Align <> gaNone) OR NOT GuiRectContains(R, APoint) then Exit;
  if FResizable AND (FWindowState = gdsNormal) then
  begin
    if Style.ClassicEdges then Edge:=GuiClassicFrameSize else Edge:=6;
    if APoint.X < R.Left + Edge then Result:=Result OR 1;
    if APoint.X >= R.Left + R.Width - Edge then Result:=Result OR 2;
    if APoint.Y < R.Top + Edge then Result:=Result OR 4;
    if APoint.Y >= R.Top + R.Height - Edge then Result:=Result OR 8;
  end;
  if (Result = 0) AND FMovable AND FShowTitleBar AND
    (APoint.Y < R.Top + FTitleBarHeight) then
  begin
    // Keep caption controls clickable in both workspace and desktop hit tests.
    // The frame, resize edges and system buttons retain priority.
    Hit:=inherited HitTest(APoint);
    if (Hit = nil) OR (Hit = Self) then Result:=16;
  end;
end;

function TGuiDialog.HitTest(const APoint: TGuiPoint): TGuiControl;
begin
  Result:=inherited HitTest(APoint);
  if Assigned(Result) AND ((DragEdgesAt(APoint) <> 0) OR (TitleButtonAt(APoint) >= 0)) then Result:=Self;
end;

procedure TGuiDialog.HandleEvent(var AEvent: TGuiEvent);
var R, Area: TGuiRect;
DX, DY, W, H: TGuiFloat;
ButtonIndex: Integer;
begin
  if AEvent.Kind = gekCancel then FPressedTitleButton:=-1;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    FPressedTitleButton:=TitleButtonAt(AEvent.Position);
    if FPressedTitleButton >= 0 then
    begin
      Activate;
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND (FPressedTitleButton >= 0) then
  begin
    ButtonIndex:=FPressedTitleButton;
    FPressedTitleButton:=-1;
    AEvent.Handled:=True;
    if ButtonIndex = TitleButtonAt(AEvent.Position) then
      case TGuiDialogButton(ButtonIndex) of
        gdbClose: Close(gmrClose);
        gdbMinimize: if FWindowState = gdsMinimized then Restore else Minimize;
        gdbMaximize: if FWindowState = gdsMaximized then Restore else Maximize;
      end;
    Exit;
  end;
  if (AEvent.Kind = gekKeyDown) AND (AEvent.Modifiers = [gemAlt]) AND
    (AEvent.KeyCode = $4000003D) AND (gdbClose IN FTitleButtons) then
  begin
    AEvent.Handled:=True;
    Close(gmrClose);
    Exit;
  end;
  if AEvent.Kind = gekCancel then FDragEdges:=0;
  if (FDragEdges <> 0) AND (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode = 27) then
  begin
    Arrange(FDragBounds);
    FDragEdges:=0;
    AEvent.Handled:=True;
    Exit;
  end;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    FDragEdges:=DragEdgesAt(AEvent.Position);
    if FDragEdges <> 0 then
    begin
      Activate;
      FDragPoint:=AEvent.Position;
      FDragBounds:=Bounds;
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  if (AEvent.Kind = gekMouseMove) AND (FDragEdges <> 0) then
  begin
    R:=FDragBounds;
    DX:=AEvent.Position.X - FDragPoint.X;
    DY:=AEvent.Position.Y - FDragPoint.Y;
    if FDragEdges = 16 then
    begin
      R.Left:=R.Left + DX;
      R.Top:=R.Top + DY;
      if (FFloatScope = gtfsDesktop) AND NOT DesktopFloating AND Assigned(Parent) AND (FWindowState = gdsNormal) then
      begin
        Area:=Parent.AbsoluteBounds;
        if (R.Left < 0) OR (R.Top < 0) OR (R.Left + R.Width > Area.Width) OR (R.Top + R.Height > Area.Height) then
          if RequestDesktop(GuiPoint(AbsoluteBounds.Left - Bounds.Left + R.Left, AbsoluteBounds.Top - Bounds.Top + R.Top)) then
          begin
            FDragEdges:=0;
            AEvent.Handled:=True;
            Exit;
          end;
      end;
    end
    else
    begin
      W:=R.Width;
      H:=R.Height;
      if (FDragEdges AND 1) <> 0 then W:=W - DX;
      if (FDragEdges AND 2) <> 0 then W:=W + DX;
      if (FDragEdges AND 4) <> 0 then H:=H - DY;
      if (FDragEdges AND 8) <> 0 then H:=H + DY;
      W:=Max(Max(1, MinWidth), W);
      H:=Max(Max(1, MinHeight), H);
      if MaxWidth > 0 then W:=Min(W, MaxWidth);
      if MaxHeight > 0 then H:=Min(H, MaxHeight);
      if (FDragEdges AND 1) <> 0 then R.Left:=R.Left + R.Width - W;
      if (FDragEdges AND 4) <> 0 then R.Top:=R.Top + R.Height - H;
      R.Width:=W;
      R.Height:=H;
    end;
    if Assigned(Parent) then
    begin
      R.Left:=EnsureRange(R.Left, 0, Max(0, Parent.Bounds.Width - R.Width));
      R.Top:=EnsureRange(R.Top, 0, Max(0, Parent.Bounds.Height - R.Height));
    end;
    PlaceAt(R);
    AEvent.Handled:=True;
    Exit;
  end;
  if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND (FDragEdges <> 0) then
  begin
    FDragEdges:=0;
    AEvent.Handled:=True;
    Exit;
  end;
  inherited HandleEvent(AEvent);

  if AEvent.Handled OR (AEvent.Kind <> gekKeyDown) then
    Exit;

  case AEvent.KeyCode of
    13:
    begin
      ExecuteDefault;
      AEvent.Handled:=True;
    end;

    27:
    begin
      ExecuteCancel;
      AEvent.Handled:=True;
    end;
  end;
end;

procedure TGuiDialog.PaintWindowSurface(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  const AFrameColor: TGuiColor);
begin
  if (WindowMode <> gdwmEmbedded) AND NOT DesktopFloating then PaintPopupShadow(ACanvas, ARect);
  ACanvas.DrawSurface(Style.Background, ARect, Style.CornerRadius);
  if Style.ClassicEdges AND (WindowMode <> gdwmEmbedded) AND (BorderWidth <> 0) then
    GuiClassicWindowEdge(ACanvas, ARect)
  else DrawControlBorder(ACanvas, ARect, AFrameColor);
end;

procedure TGuiDialog.PaintMessage(ACanvas: TGuiCanvas; const ARect: TGuiRect);
begin
  DrawControlText(ACanvas, FMessage, ARect, Style.TextColor, ghtaLeft, gvtaTop);
end;

procedure TGuiDialog.PaintSelf(ACanvas: TGuiCanvas);
var
  Rect: TGuiRect;
  TitleRect: TGuiRect;
  MessageRect: TGuiRect;
  SeparatorRect: TGuiRect;
  FrameColor: TGuiColor;
  Glyph: TGuiClassicGlyph;
  I: Integer;
  B: TGuiDialogButton;
  ButtonRect: TGuiRect;
  X, Y, CaptionRight: TGuiFloat;
  Hot: Boolean;
begin
  Rect:=AbsoluteBounds;
  FrameColor:=Style.BorderColor;
  if (FWindowMode <> gdwmEmbedded) AND Active then FrameColor:=Style.FocusedBorderColor;
  PaintWindowSurface(ACanvas, Rect, FrameColor);
  TitleRect:=GuiRect(Rect.Left + 1, Rect.Top + 1, Max(0, Rect.Width - 2),
    Max(0, Min(FTitleBarHeight - 1, Rect.Height - 2)));
  if HasWindowCaption AND FShowTitleBar then
  begin
    if Style.ClassicEdges then
    begin
      TitleRect:=GuiClassicCaptionRect(Rect, FTitleBarHeight);
      GuiClassicCaption(ACanvas, TitleRect, Style.FocusedBorderColor, Active);
    end else
    if Style.HeaderBackground.Kind <> gdkNone then
      ACanvas.DrawSurface(Style.HeaderBackground, TitleRect, Style.CornerRadius)
    else if Active then ACanvas.FillRoundedGradient(TitleRect, Style.CornerRadius,
      GuiMixColor(Style.BackgroundColor, FrameColor, 0.18),
      GuiMixColor(Style.BackgroundColor, FrameColor, 0.06))
    else ACanvas.DrawSurface(Style.HoverBackground, TitleRect, Style.CornerRadius);
    if NOT Style.ClassicEdges then
      ACanvas.FillRect(GuiRect(Rect.Left + 1, TitleRect.Top + TitleRect.Height, Max(0, Rect.Width - 2), 1), FrameColor);
  end;
  if NOT (Self IS TGuiToolWindow) AND NOT Style.ClassicEdges AND (FWindowMode <> gdwmEmbedded) AND
    FResizable AND (FWindowState = gdsNormal) then
  begin
      for I:=0 to 2 do
        ACanvas.DrawLine(GuiPoint(Rect.Left + Rect.Width - 6 - I * 4, Rect.Top + Rect.Height - 6),
          GuiPoint(Rect.Left + Rect.Width - 6, Rect.Top + Rect.Height - 6 - I * 4), 1, FrameColor);
  end;

  if FShowTitleBar then
  begin
    CaptionRight:=TitleRect.Left + TitleRect.Width;
    for B:=Low(TGuiDialogButton) to High(TGuiDialogButton) do
    begin
      ButtonRect:=TitleButtonRect(B);
      if ButtonRect.Width <= 0 then Continue;
      CaptionRight:=Min(CaptionRight, ButtonRect.Left - 2);
      Hot:=Assigned(Context) AND (Context.HoveredControl = Self) AND
        GuiRectContains(ButtonRect, Context.MousePosition);
      if Style.ClassicEdges then
      begin
        Glyph:=gcgClose;
        case B of
          gdbMinimize: if FWindowState = gdsMinimized then Glyph:=gcgRestore else Glyph:=gcgMinimize;
          gdbMaximize: if FWindowState = gdsMaximized then Glyph:=gcgRestore else Glyph:=gcgMaximize;
        end;
        GuiClassicCaptionButton(ACanvas, ButtonRect, Glyph, Hot AND (FPressedTitleButton = Ord(B)));
        Continue;
      end;
      if Hot then
      begin
        if FPressedTitleButton = Ord(B) then ACanvas.DrawSurface(Style.Selection, ButtonRect, 3)
        else ACanvas.DrawSurface(Style.HoverBackground, ButtonRect, 3);
      end;
      X:=Floor(ButtonRect.Left + ButtonRect.Width / 2 - 4);
      Y:=Floor(ButtonRect.Top + ButtonRect.Height / 2 - 4);
      case B of
        gdbClose:
        begin
          ACanvas.DrawLine(GuiPoint(X, Y), GuiPoint(X + 8, Y + 8), 1.5, Style.TextColor);
          ACanvas.DrawLine(GuiPoint(X + 8, Y), GuiPoint(X, Y + 8), 1.5, Style.TextColor);
        end;
        gdbMinimize:
          if FWindowState = gdsMinimized then ACanvas.DrawBorder(GuiRect(X, Y, 9, 9), 1, Style.TextColor)
          else ACanvas.DrawLine(GuiPoint(X, Y + 7), GuiPoint(X + 8, Y + 7), 1.5, Style.TextColor);
        gdbMaximize:
        begin
          if FWindowState = gdsMaximized then
          begin
            ACanvas.DrawBorder(GuiRect(X + 2, Y, 8, 7), 1, Style.TextColor);
            ACanvas.DrawBorder(GuiRect(X, Y + 3, 8, 7), 1, Style.TextColor);
          end
          else
            ACanvas.DrawBorder(GuiRect(X, Y, 9, 9), 1, Style.TextColor);
        end;
      end;
    end;
    TitleRect.Width:=Max(0, CaptionRight - TitleRect.Left);
    if Style.ClassicEdges AND HasWindowCaption then
      GuiClassicCaptionText(ACanvas, GuiInflateRect(TitleRect, GuiBoxLTRB(3, 0, 0, 0)), FTitle, Active)
    else
    begin
      ACanvas.PushClipRect(TitleRect);
      try
        DrawControlText(ACanvas, FTitle, GuiInflateRect(TitleRect, GuiBoxLTRB(12, 0, 12, 0)),
          Style.TextColor, ghtaLeft, gvtaCenter);
      finally
        ACanvas.PopClipRect;
      end;
    end;
  end;

  if FWindowState = gdsMinimized then Exit;
  if FMessage <> '' then
  begin
    MessageRect:=GuiRect(Rect.Left + Padding.Left, Rect.Top + Padding.Top, Rect.Width - Padding.Left - Padding.Right, 48);
    PaintMessage(ACanvas, MessageRect);
  end;

  if FButtonPanel.Visible AND NOT Style.ClassicEdges then
  begin
    SeparatorRect:=GuiRect(Rect.Left, Rect.Top + FButtonPanel.Bounds.Top - 12, Rect.Width, 1);
    ACanvas.FillRect(SeparatorRect, Style.BorderColor);
  end;
end;

function TGuiToolWindow.DefaultTitleBarHeight: TGuiFloat;
begin
  Result:=24;
end;

function TGuiToolWindow.IsTopBar: Boolean;
begin
  Result:=(Align = gaTop) AND NOT FDockedTitleBar;
end;

constructor TGuiToolWindow.Create;
begin
  inherited;
  MinWidth:=0;
  MinHeight:=0;
  Title:='Tools';
  TitleButtons:=[gdbClose];
  FAllowedEdges:=[gaTop, gaBottom, gaLeft, gaRight];
  FDockThickness:=36;
  FMinDockThickness:=32;
  FFloatingSize:=GuiSize(220, 60);
  DockTo(gaTop);
end;

function TGuiToolWindowPeer.GetPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean;
begin
  Result:=False;
end;

function TGuiToolWindowPeer.RestorePlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean;
begin
  Result:=False;
end;

function TGuiDialog.DesktopPlacement(out ABounds: TGuiRect; out AScale: TGuiFloat): Boolean;
begin
  Result:=Assigned(FDesktopPeer) AND FDesktopPeer.GetPlacement(ABounds, AScale);
end;

function TGuiDialog.RestoreDesktopPlacement(const ABounds: TGuiRect; AScale: TGuiFloat): Boolean;
begin
  Result:=DesktopFloating AND FDesktopPeer.RestorePlacement(ABounds, AScale);
end;

function TGuiDialog.DesktopDock(AStage: TGuiDesktopDragStage; const APoint: TGuiPoint): Boolean;
begin
  Result:=False;
end;

function TGuiDialog.GetDesktopFloating: Boolean;
begin
  Result:=Assigned(FDesktopPeer);
end;

function TGuiDialog.FloatOnDesktop: Boolean;
var
  R: TGuiRect;
begin
  if DesktopFloating then Exit(True);
  R:=AbsoluteBounds;
  Result:=RequestDesktop(GuiPoint(R.Left, R.Top));
end;

procedure TGuiDialog.InvalidateDesktop;
begin
  Inc(FDesktopRevision);
end;

procedure TGuiDialog.ReturnToWorkspace;
begin
  if Assigned(FDesktopPeer) then FDesktopPeer.ReturnToWorkspace;
end;

function TGuiDialog.GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean;
var
  R: TGuiRect;
begin
  Result:=FDragEdges = 16;
  AStartAlign:=Align;
  AStartBounds:=FDragBounds;
  R:=AbsoluteBounds;
  AOffset:=GuiPoint(FDragPoint.X - R.Left + Bounds.Left - FDragBounds.Left,
    FDragPoint.Y - R.Top + Bounds.Top - FDragBounds.Top);
end;

procedure TGuiDialog.SetFloatScope(AValue: TGuiToolFloatScope);
begin
  FFloatScope:=AValue;
  if (AValue = gtfsWorkspace) AND Assigned(FDesktopPeer) then FDesktopPeer.ReturnToWorkspace;
end;

function TGuiToolWindow.GetWorkspaceDrag(out AStartAlign: TGuiAlign; out AStartBounds: TGuiRect; out AOffset: TGuiPoint): Boolean;
begin
  Result:=FTracking AND FDragging;
  AStartAlign:=FStartAlign;
  AStartBounds:=FStartBounds;
  AOffset:=FGrabOffset;
end;

procedure TGuiDialog.AttachDesktopPeer(APeer: TGuiToolWindowPeer);
begin
  FDesktopPeer:=APeer;
end;

procedure TGuiDialog.SetParent(AParent: TGuiControl);
begin
  if Assigned(FDesktopPeer) AND (AParent <> Parent) then FDesktopPeer.ReleaseWindow;
  inherited;
end;

procedure TGuiToolWindow.SetFloatScope(AValue: TGuiToolFloatScope);
begin
  FFloatScope:=AValue;
  if (AValue = gtfsWorkspace) AND Assigned(FDesktopPeer) then
  begin
    FDesktopPeer.ReturnToWorkspace;
    if FLastDock IN FAllowedEdges then DockTo(FLastDock)
    else FloatAt(GuiPoint(0, 0));
  end;
end;

function TGuiDialog.RequestDesktop(const AOrigin: TGuiPoint): Boolean;
begin
  Result:=(FFloatScope = gtfsDesktop) AND Assigned(Context) AND Assigned(Context.OnDesktopFloat);
  if Result then Result:=Context.OnDesktopFloat(Self, AOrigin);
end;

procedure TGuiToolWindow.SetAllowedEdges(AValue: TGuiDockEdges);
var
  Edge: TGuiAlign;
begin
  FAllowedEdges:=AValue;
  if NOT (FLastDock IN AValue) then
    for Edge:=gaTop to gaRight do
      if Edge IN AValue then
      begin
        FLastDock:=Edge;
        Break;
      end;
  if ((Align IN [gaTop..gaRight]) AND NOT (Align IN AValue)) OR
    (Assigned(FSplitHost) AND NOT (FSplitEdge IN AValue)) then
    FloatAt(GuiPoint(Bounds.Left, Bounds.Top));
end;

procedure TGuiToolWindow.SetDockThickness(AValue: TGuiFloat);
var
  R: TGuiRect;
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue <= 0) then
    raise EArgumentException.Create('Dock thickness must be positive and finite');
  FDockThickness:=AValue;
  if NOT (Align IN [gaTop..gaRight]) then Exit;
  // DockTo would reorder siblings and move the divider under the pointer.
  R:=Bounds;
  if Align IN [gaTop, gaBottom] then R.Height:=AValue else R.Width:=AValue;
  Bounds:=R;
  InvalidateLayout;
end;

procedure TGuiToolWindow.SetFloatingSize(const AValue: TGuiSize);
begin
  if IsNan(AValue.Width) OR IsInfinite(AValue.Width) OR (AValue.Width <= 0) OR
    IsNan(AValue.Height) OR IsInfinite(AValue.Height) OR (AValue.Height <= 0) then
    raise EArgumentException.Create('Floating size must be positive and finite');
  FFloatingSize:=AValue;
  if SplitHost <> nil then Parent.InvalidateLayout
  else if Align = gaNone then FloatAt(GuiPoint(Bounds.Left, Bounds.Top));
end;

function TGuiToolWindow.HasWindowCaption: Boolean;
begin
  Result:=inherited HasWindowCaption OR FDockedTitleBar OR (FSplitHost <> nil);
end;

procedure TGuiToolWindow.SetDockedTitleBar(AValue: Boolean);
begin
  if FDockedTitleBar = AValue then Exit;
  FDockedTitleBar:=AValue;
  if Align IN [gaTop..gaRight] then ApplyDockHeader
  else if SplitHost <> nil then Parent.InvalidateLayout;
end;

function TGuiToolWindow.GetDockResizable: Boolean;
begin
  if FDockResizeExplicit then Result:=FDockResizable
  else Result:=FDockedTitleBar OR (SplitHost <> nil);
end;

procedure TGuiToolWindow.SetDockResizable(AValue: Boolean);
begin
  if FDockResizeExplicit AND (FDockResizable = AValue) then Exit;
  FDockResizeExplicit:=True;
  FDockResizable:=AValue;
  FDockResizing:=False;
  if Align IN [gaTop..gaRight] then ApplyDockHeader
  else if SplitHost <> nil then Parent.InvalidateLayout;
end;

procedure TGuiToolWindow.ApplyDockHeader;
var
  P: TGuiBox;
begin
  ShowTitleBar:=FDockedTitleBar;
  if FDockedTitleBar then P:=GuiBoxLTRB(1, TitleBarHeight + 1, 1, 1)
  else if Align IN [gaTop, gaBottom] then P:=GuiBoxLTRB(14, 1, 1, 1)
  else P:=GuiBoxLTRB(1, 14, 1, 1);
  // Keep the grab area clear of client controls, especially scrollbars.
  if DockResizable then
    case Align of
      gaLeft: P.Right:=DockResizeWidth;
      gaRight: P.Left:=DockResizeWidth;
      gaTop: P.Bottom:=DockResizeWidth;
      gaBottom: P.Top:=Max(P.Top, DockResizeWidth);
    end;
  Padding:=P;
  InvalidateLayout;
end;

procedure TGuiToolWindow.DockTo(AEdge: TGuiAlign);
var
  R: TGuiRect;
begin
  if NOT (AEdge IN FAllowedEdges) then
    raise EArgumentException.Create('Unsupported docking edge');
  if Assigned(FDesktopPeer) then FDesktopPeer.ReturnToWorkspace;
  FDockResizing:=False;
  FSplitHost:=nil;
  FSplitEdge:=gaNone;
  Align:=AEdge;
  FLastDock:=AEdge;
  WindowMode:=gdwmEmbedded;
  ApplyDockHeader;
  CanFocus:=True;
  TabStop:=True;
  R:=Bounds;
  if AEdge IN [gaTop, gaBottom] then R.Height:=FDockThickness
  else R.Width:=FDockThickness;
  SendToBack;
  Bounds:=R;
  InvalidateLayout;
  if Assigned(Parent) then Parent.InvalidateLayout;
end;

procedure TGuiToolWindow.FloatAt(const APosition: TGuiPoint);
begin
  FDockResizing:=False;
  FSplitHost:=nil;
  FSplitEdge:=gaNone;
  Align:=gaNone;
  if FFloatingResizable then WindowMode:=gdwmResizable else WindowMode:=gdwmMovable;
  ShowTitleBar:=True;
  Padding:=GuiBoxLTRB(2, TitleBarHeight + 1, 2, 2);
  BringToFront;
  Arrange(GuiRect(APosition.X, APosition.Y, FFloatingSize.Width, FFloatingSize.Height));
  if Assigned(Parent) then Parent.InvalidateLayout;
end;

// The side dock alone reserves width. Both tools stay children of the
// workspace, so drag capture, close buttons and desktop peers keep working.
function TGuiToolWindow.SplitSibling(AHost: TGuiToolWindow): Boolean;
begin
  Result:=Assigned(AHost) AND (AHost <> Self) AND Assigned(Parent) AND
    (Parent.IndexOfChild(AHost) >= 0) AND (AHost IS TGuiToolWindow) AND
    (AHost.Align IN [gaLeft, gaRight]) AND AHost.DockedTitleBar;
end;

function TGuiToolWindow.GetSplitHost: TGuiToolWindow;
begin
  if SplitSibling(FSplitHost) then Result:=FSplitHost else Result:=nil;
end;

function TGuiToolWindow.SplitChild(AEdge: TGuiAlign): TGuiToolWindow;
var I: Integer;
begin
  if Assigned(Parent) then
    for I:=0 to Parent.ChildCount - 1 do
      if (Parent.Children[I] IS TGuiToolWindow) AND
        (TGuiToolWindow(Parent.Children[I]).FSplitHost = Self) AND
        (TGuiToolWindow(Parent.Children[I]).FSplitEdge = AEdge) then
        Exit(TGuiToolWindow(Parent.Children[I]));
  Result:=nil;
end;

function TGuiToolWindow.SplitRect(const AColumn: TGuiRect; AEdge: TGuiAlign): TGuiRect;
begin
  Result:=AColumn;
  Result.Height:=Min(FFloatingSize.Height, Max(0, AColumn.Height - 64));
  if AEdge = gaBottom then Result.Top:=AColumn.Top + AColumn.Height - Result.Height;
end;

function TGuiToolWindow.DockSplit(AHost: TGuiToolWindow; AEdge: TGuiAlign): Boolean;
var Other: TGuiToolWindow;
begin
  Result:=False;
  if NOT Assigned(AHost) OR NOT FAllowSplit OR NOT (AEdge IN [gaTop, gaBottom]) OR NOT (AEdge IN FAllowedEdges) then Exit;
  if Assigned(FDesktopPeer) then FDesktopPeer.ReturnToWorkspace;
  if NOT SplitSibling(AHost) then Exit;
  Other:=AHost.SplitChild(AEdge);
  if Assigned(Other) AND (Other <> Self) then Exit;
  FloatAt(GuiPoint(Bounds.Left, Bounds.Top));
  FSplitHost:=AHost;
  FSplitEdge:=AEdge;
  Parent.InvalidateLayout;
  Result:=True;
end;

procedure TGuiToolWindow.DropDockTarget(AEdge: TGuiAlign);
begin
  if NOT Assigned(FHoverHost) OR NOT DockSplit(FHoverHost, AEdge) then DockTo(AEdge);
  FHoverHost:=nil;
end;

procedure TGuiToolWindow.RestoreWorkspaceDrag(AAlign: TGuiAlign; const ABounds: TGuiRect);
begin
  FHoverHost:=nil;
  if Assigned(FStartHost) AND DockSplit(FStartHost, FStartEdge) then Exit;
  if AAlign IN FAllowedEdges then DockTo(AAlign)
  else FloatAt(GuiPoint(ABounds.Left, ABounds.Top));
end;

procedure TGuiToolWindow.Arrange(const ABounds: TGuiRect);
var
  R, Slot: TGuiRect;
  Tool, Upper, Lower: TGuiToolWindow;
  Scale, Total: TGuiFloat;
  procedure PlaceSplit(Child: TGuiToolWindow);
  var P: TGuiBox;
  begin
    if NOT Assigned(Child) OR NOT Child.Visible then Exit;
    if Child.WindowMode <> gdwmEmbedded then
    begin
      Child.WindowMode:=gdwmEmbedded;
      Child.CanFocus:=True;
      Child.TabStop:=True;
    end;
    P:=GuiBoxLTRB(1, Child.TitleBarHeight + 1, 1, 1);
    if DockResizable then
      if Align = gaLeft then P.Right:=DockResizeWidth else P.Left:=DockResizeWidth;
    if Child.DockResizable AND (Child.FSplitEdge = gaTop) then P.Bottom:=DockResizeWidth;
    Child.Padding:=P;
    Slot:=R;
    Slot.Height:=Min(R.Height, Round(Child.FFloatingSize.Height * Scale));
    if Child.FSplitEdge = gaTop then R.Top:=R.Top + Slot.Height
    else Slot.Top:=R.Top + R.Height - Slot.Height;
    R.Height:=R.Height - Slot.Height;
    Child.ArrangePanel(Slot);
  end;
begin
  R:=ABounds;
  if (Align IN [gaLeft, gaRight]) AND FDockedTitleBar then
  begin
    Upper:=SplitChild(gaTop);
    Lower:=SplitChild(gaBottom);
    Total:=0;
    if Assigned(Upper) AND Upper.Visible then Total:=Upper.FFloatingSize.Height;
    if Assigned(Lower) AND Lower.Visible then Total:=Total + Lower.FFloatingSize.Height;
    // Keep room for the host when restoring onto a smaller display.
    Scale:=Min(1, Max(0, R.Height - Max(64, MinHeight)) / Max(1, Total));
    PlaceSplit(Upper);
    PlaceSplit(Lower);
  end
  else if (Align = gaNone) AND Assigned(Parent) then
  begin
    // The host lays out both rectangles regardless of sibling z-order.
    Tool:=SplitHost;
    if Assigned(Tool) AND Tool.Visible then Exit;
    if Assigned(FSplitHost) AND (WindowMode = gdwmEmbedded) then
    begin
      Padding:=GuiBoxLTRB(2, TitleBarHeight + 1, 2, 2);
      if FFloatingResizable then WindowMode:=gdwmResizable else WindowMode:=gdwmMovable;
    end;
    if FFloatingResizable AND (FDragEdges IN [1..15]) then
      FFloatingSize:=GuiSize(Min(R.Width,Parent.Bounds.Width),Min(R.Height,Parent.Bounds.Height));
    R.Width:=Min(FFloatingSize.Width, Parent.Bounds.Width);
    R.Height:=Min(FFloatingSize.Height, Parent.Bounds.Height);
    R.Left:=EnsureRange(R.Left, 0, Parent.Bounds.Width - R.Width);
    R.Top:=EnsureRange(R.Top, 0, Parent.Bounds.Height - R.Height);
  end;
  ArrangePanel(R);
end;

procedure TGuiToolWindow.ArrangePanel(const R: TGuiRect);
var
  I: Integer;
  Bar: TGuiIconToolBar;
begin
  for I:=0 to ClientPanel.ChildCount - 1 do
    if ClientPanel.Children[I] IS TGuiIconToolBar then
    begin
      Bar:=TGuiIconToolBar(ClientPanel.Children[I]);
      if Align IN [gaLeft, gaRight] then Bar.Orientation:=goVertical
      else Bar.Orientation:=goHorizontal;
    end;
  inherited Arrange(R);
end;

function TGuiToolWindow.HostRect: TGuiRect;
begin
  Result:=GuiInflateRect(Parent.AbsoluteBounds, Parent.Padding);
end;

function TGuiToolWindow.SideDockArea(AWorkspace: TGuiControl): TGuiRect;
var
  I: Integer;
  Row: TGuiControl;
  Size: TGuiFloat;
begin
  Result:=GuiInflateRect(AWorkspace.AbsoluteBounds, AWorkspace.Padding);
  for I:=0 to AWorkspace.ChildCount - 1 do
  begin
    Row:=AWorkspace.Children[I];
    if (Row = Self) OR NOT Row.Visible OR NOT Row.IsTopBar then Continue;
    Size:=Min(Result.Height, Max(0, Row.Bounds.Height + Row.Margin.Top + Row.Margin.Bottom));
    Result.Top:=Result.Top + Size;
    Result.Height:=Result.Height - Size;
  end;
end;

function TGuiToolWindow.EdgeRect(AWorkspace: TGuiControl; AEdge: TGuiAlign; AThickness: TGuiFloat): TGuiRect;
begin
  if AEdge IN [gaLeft, gaRight] then
  begin
    Result:=SideDockArea(AWorkspace);
    AThickness:=Min(AThickness, Result.Width);
    if AEdge = gaRight then Result.Left:=Result.Left + Result.Width - AThickness;
    Result.Width:=AThickness;
  end else
  begin
    Result:=GuiInflateRect(AWorkspace.AbsoluteBounds, AWorkspace.Padding);
    AThickness:=Min(AThickness, Result.Height);
    if AEdge = gaBottom then Result.Top:=Result.Top + Result.Height - AThickness;
    Result.Height:=AThickness;
  end;
end;

function TGuiToolWindow.EdgeAt(const APoint: TGuiPoint): TGuiAlign;
begin
  Result:=DockEdgeAt(Parent, APoint);
end;

function TGuiToolWindow.WorkspaceContains(AWorkspace: TGuiControl; const APoint: TGuiPoint): Boolean;
var
  Node: TGuiControl;
begin
  Result:=False;
  if NOT Assigned(AWorkspace) OR NOT GuiRectContains(GuiInflateRect(AWorkspace.AbsoluteBounds, AWorkspace.Padding), APoint) then Exit;
  Node:=AWorkspace;
  while Assigned(Node) do
  begin
    if NOT Node.Visible OR NOT Node.Enabled OR NOT GuiRectContains(Node.AbsoluteBounds, APoint) then Exit;
    Node:=Node.Parent;
  end;
  Result:=True;
end;

function TGuiToolWindow.DockEdgeAt(AWorkspace: TGuiControl; const APoint: TGuiPoint): TGuiAlign;
var
  R: TGuiRect;
  I: Integer;
  Tool: TGuiToolWindow;
  Band: TGuiFloat;
begin
  FHoverHost:=nil;
  Result:=gaNone;
  if NOT WorkspaceContains(AWorkspace, APoint) then Exit;
  if FAllowSplit then
    for I:=AWorkspace.ChildCount - 1 downto 0 do
    begin
      if NOT (AWorkspace.Children[I] IS TGuiToolWindow) then Continue;
      Tool:=TGuiToolWindow(AWorkspace.Children[I]);
      if (Tool = Self) OR NOT Tool.Visible OR NOT Tool.Enabled OR NOT Tool.DockedTitleBar OR
        NOT (Tool.Align IN [gaLeft, gaRight]) then Continue;
      R:=Tool.AbsoluteBounds;
      if NOT GuiRectContains(R, APoint) OR (R.Height < Min(FFloatingSize.Height, Max(140, MinHeight)) + 64) OR
        (R.Width < Max(MinWidth, FMinSplitWidth)) then Continue;
      Band:=Min(FFloatingSize.Height, R.Height / 3);
      if (gaTop IN FAllowedEdges) AND (APoint.Y < R.Top + Band) then Result:=gaTop
      else if (gaBottom IN FAllowedEdges) AND (APoint.Y >= R.Top + R.Height - Band) then Result:=gaBottom;
      if (Result <> gaNone) AND (Tool.SplitChild(Result) <> nil) then Result:=gaNone;
      if Result <> gaNone then
      begin
        FHoverHost:=Tool;
        Exit;
      end;
    end;
  R:=GuiInflateRect(AWorkspace.AbsoluteBounds, AWorkspace.Padding);
  if (gaTop IN FAllowedEdges) AND (APoint.Y < R.Top + 18) then Exit(gaTop);
  if (gaBottom IN FAllowedEdges) AND (APoint.Y >= R.Top + R.Height - 18) then Exit(gaBottom);
  if APoint.Y < SideDockArea(AWorkspace).Top then Exit;
  if (gaLeft IN FAllowedEdges) AND (APoint.X < R.Left + 18) then Exit(gaLeft);
  if (gaRight IN FAllowedEdges) AND (APoint.X >= R.Left + R.Width - 18) then Exit(gaRight);
end;

function TGuiToolWindow.GripRect: TGuiRect;
begin
  Result:=AbsoluteBounds;
  if Align IN [gaLeft, gaRight] then Result.Height:=Min(14, Result.Height)
  else Result.Width:=Min(14, Result.Width);
end;

function TGuiDialog.IsTitleDragPoint(const APoint: TGuiPoint): Boolean;
begin
  Result:=DragEdgesAt(APoint) = 16;
end;

function TGuiToolWindow.DragHandleAt(const APoint: TGuiPoint): Boolean;
var
  R: TGuiRect;
begin
  if (Align = gaNone) AND (WindowMode <> gdwmEmbedded) then Result:=DragEdgesAt(APoint) = 16
  else if FDockedTitleBar OR Assigned(FSplitHost) then
  begin
    R:=AbsoluteBounds;
    R.Height:=Min(R.Height, TitleBarHeight);
    Result:=GuiRectContains(R, APoint) AND (TitleButtonAt(APoint) < 0);
  end
  else Result:=GuiRectContains(GripRect, APoint);
end;

function TGuiToolWindow.DockResizeAt(const APoint: TGuiPoint): Boolean;
var
  R: TGuiRect;
  function InSlot(AEdge: TGuiAlign): Boolean;
  var Child: TGuiToolWindow;
  begin
    Child:=SplitChild(AEdge);
    Result:=Assigned(Child) AND Child.Visible AND Child.Enabled AND GuiRectContains(Child.AbsoluteBounds, APoint) AND
      (Child.TitleButtonAt(APoint) < 0);
  end;
begin
  Result:=False;
  if NOT DockResizable OR NOT Enabled then Exit;
  R:=AbsoluteBounds;
  if GuiRectContains(R, APoint) then
  begin
    if TitleButtonAt(APoint) >= 0 then Exit;
  end
  else if NOT (Align IN [gaLeft, gaRight]) OR NOT FDockedTitleBar OR NOT (InSlot(gaTop) OR InSlot(gaBottom)) then Exit;
  if (Align = gaNone) AND (SplitHost <> nil) AND SplitHost.Visible then
  begin
    if FSplitEdge=gaTop then Result:=APoint.Y >= R.Top + R.Height - DockResizeWidth
    else Result:=APoint.Y < R.Top + DockResizeWidth;
    Exit;
  end;
  case Align of
    gaLeft: Result:=APoint.X >= R.Left + R.Width - DockResizeWidth;
    gaRight: Result:=APoint.X < R.Left + DockResizeWidth;
    gaTop: Result:=APoint.Y >= R.Top + R.Height - DockResizeWidth;
    gaBottom: Result:=APoint.Y < R.Top + DockResizeWidth;
  end;
end;

procedure TGuiToolWindow.ResizeDock(const APoint: TGuiPoint);
var
  Delta, Size, Limit, Target, Minimum: TGuiFloat;
  Tool: TGuiToolWindow;
begin
  if (Align=gaNone) AND (SplitHost<>nil) then
  begin
    Delta:=APoint.Y - FStartPoint.Y;
    if FSplitEdge=gaBottom then Delta:=-Delta;
    Limit:=Bounds.Height + SplitHost.Bounds.Height - Max(64, SplitHost.MinHeight);
    if FMaxDockThickness > 0 then Limit:=Min(Limit, FMaxDockThickness);
    Minimum:=Max(FMinDockThickness, MinHeight);
    if Delta = 0 then FFloatingSize.Height:=FStartThickness
    else FFloatingSize.Height:=Min(Max(1, Limit), Max(Minimum, FStartBounds.Height + Delta));
    Parent.InvalidateLayout;
    Exit;
  end;
  Minimum:=FMinDockThickness;
  if Align IN [gaLeft, gaRight] then
  begin
    Minimum:=Max(Minimum, MinWidth);
    Tool:=SplitChild(gaTop);
    if Assigned(Tool) AND Tool.Visible then Minimum:=Max(Minimum, Tool.MinSplitWidth);
    Tool:=SplitChild(gaBottom);
    if Assigned(Tool) AND Tool.Visible then Minimum:=Max(Minimum, Tool.MinSplitWidth);
    Delta:=APoint.X - FStartPoint.X;
    Size:=FStartBounds.Width;
    Limit:=HostRect.Width;
  end else
  begin
    Minimum:=Max(Minimum, MinHeight);
    Delta:=APoint.Y - FStartPoint.Y;
    Size:=FStartBounds.Height;
    Limit:=HostRect.Height;
  end;
  if Align IN [gaRight, gaBottom] then Delta:=-Delta;
  if FMaxDockThickness > 0 then Limit:=Min(Limit, FMaxDockThickness);
  Target:=Max(1, Min(Limit, Max(Minimum, Size + Delta)));
  if (Delta = 0) OR (Target = Size) then
  begin
    // A click or a cancelled drag must preserve a temporarily constrained preference.
    FDockThickness:=FStartThickness;
    Bounds:=FStartBounds;
    InvalidateLayout;
  end else
    DockThickness:=Target;
end;

function TGuiToolWindow.HitTest(const APoint: TGuiPoint): TGuiControl;
var Host: TGuiToolWindow;
begin
  Result:=inherited HitTest(APoint);
  if Result = nil then Exit;
  { The host owns the continuous column divider, even alongside a split child. }
  Host:=SplitHost;
  if Assigned(Host) AND Host.Visible AND Host.DockResizeAt(APoint) then Result:=Host
  else if DockResizeAt(APoint) then Result:=Self;
end;

function TGuiToolWindow.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
begin
  if FTracking then Result:=gmcMove
  else if FDockResizing OR DockResizeAt(APoint) then
  begin
    if Align IN [gaLeft, gaRight] then Result:=gmcSizeWE else Result:=gmcSizeNS;
  end
  else if DragHandleAt(APoint) then Result:=gmcMove
  else Result:=inherited MouseCursorAt(APoint);
end;

procedure TGuiToolWindow.PaintWindowSurface(ACanvas: TGuiCanvas; const ARect: TGuiRect;
  const AFrameColor: TGuiColor);
var Host: TGuiToolWindow;
begin
  Host:=SplitHost;
  if NOT (Align IN [gaTop..gaRight]) AND NOT (Assigned(Host) AND Host.Visible) then
  begin
    inherited;
    Exit;
  end;
  ACanvas.DrawSurface(Style.Background, ARect, 0);
  if (BorderWidth <> 0) AND ((BorderWidth > 0) OR (Style.BorderWidth > 0)) then
    if Assigned(Host) then
    begin
      GuiDrawToolBarDivider(ACanvas, ARect, Host.Align, AFrameColor);
      GuiDrawToolBarDivider(ACanvas, ARect, FSplitEdge, AFrameColor);
    end
    else GuiDrawToolBarDivider(ACanvas, ARect, Align, AFrameColor);
end;

procedure TGuiToolWindow.PaintSelf(ACanvas: TGuiCanvas);
var
  R: TGuiRect;
  Ink: TGuiColor;
  I: Integer;
  X, Y: TGuiFloat;
  Host: TGuiToolWindow;
begin
  inherited;
  Host:=SplitHost;
  if Assigned(Host) AND Host.Visible AND (Host.FDockResizing OR (Assigned(Context) AND
    (Context.HoveredControl = Host) AND Host.DockResizeAt(Context.MousePosition))) then
    GuiDrawToolBarDivider(ACanvas, AbsoluteBounds, Host.Align, Style.FocusedBorderColor);
  if FDockResizing OR (Assigned(Context) AND (Context.HoveredControl = Self) AND
    DockResizeAt(Context.MousePosition)) then
  begin
    if Align=gaNone then GuiDrawToolBarDivider(ACanvas, AbsoluteBounds, FSplitEdge, Style.FocusedBorderColor)
    else GuiDrawToolBarDivider(ACanvas, AbsoluteBounds, Align, Style.FocusedBorderColor);
  end;
  if FDockedTitleBar OR NOT (Align IN [gaTop..gaRight]) then Exit;
  R:=GripRect;
  X:=Floor(R.Left + (R.Width - 2) / 2);
  Y:=Floor(R.Top + (R.Height - 2) / 2);
  if FTracking OR (Assigned(Context) AND (Context.HoveredControl = Self) AND
    GuiRectContains(R, Context.MousePosition)) then
    Ink:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.70)
  else Ink:=GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.42);
  ACanvas.PushClipRect(R);
  try
    for I:=-1 to 1 do
      if Align IN [gaLeft, gaRight] then
        ACanvas.FillRoundedRect(GuiRect(X + I * 4, Y, 2, 2), 1, Ink)
      else
        ACanvas.FillRoundedRect(GuiRect(X, Y + I * 4, 2, 2), 1, Ink);
  finally
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiToolWindow.PaintOverlay(ACanvas: TGuiCanvas);
begin
  inherited;
  if Visible AND FDragging AND Assigned(Parent) then PaintDockTargets(ACanvas, Parent, FTarget);
end;

procedure TGuiToolWindow.PaintDockTargets(ACanvas: TGuiCanvas; AWorkspace: TGuiControl; ATarget: TGuiAlign);
var
  Edge: TGuiAlign;
  R: TGuiRect;
  Tint: TGuiColor;
begin
  Tint:=Style.FocusedBorderColor;
  for Edge:=gaTop to gaRight do
    if Edge IN FAllowedEdges then
    begin
      if Edge = ATarget then
      begin
        if Assigned(FHoverHost) AND (AWorkspace.IndexOfChild(FHoverHost) >= 0) then
          R:=SplitRect(FHoverHost.AbsoluteBounds, Edge)
        else R:=EdgeRect(AWorkspace, Edge, FDockThickness);
        Tint.A:=55;
        ACanvas.FillRect(R, Tint);
        ACanvas.DrawBorder(R, 1, Style.FocusedBorderColor);
      end else
      begin
        Tint.A:=140;
        ACanvas.FillRect(EdgeRect(AWorkspace, Edge, 2), Tint);
      end;
    end;
end;

procedure TGuiToolWindow.MovePalette(const APoint: TGuiPoint; AContinueDrag: Boolean);
var
  R, Area: TGuiRect;
  Origin: TGuiPoint;
begin
  if NOT FDragging then
  begin
    if (Abs(APoint.X - FStartPoint.X) < 4) AND (Abs(APoint.Y - FStartPoint.Y) < 4) then Exit;
    FDragging:=True;
  end;
  Origin:=GuiPoint(APoint.X - FGrabOffset.X, APoint.Y - FGrabOffset.Y);
  if AContinueDrag AND (FFloatScope = gtfsDesktop) then
  begin
    Area:=HostRect;
    if (Origin.X < Area.Left) OR (Origin.Y < Area.Top) OR
      (Origin.X + FFloatingSize.Width > Area.Left + Area.Width) OR (Origin.Y + FFloatingSize.Height > Area.Top + Area.Height) then
      if RequestDesktop(Origin) then Exit;
  end;
  R:=AbsoluteBounds;
  FloatAt(GuiPoint(Origin.X - (R.Left - Bounds.Left), Origin.Y - (R.Top - Bounds.Top)));
  FTarget:=EdgeAt(APoint);
end;

procedure TGuiToolWindow.HandleEvent(var AEvent: TGuiEvent);
var
  R: TGuiRect;
begin
  if FDockResizing then
  begin
    case AEvent.Kind of
      gekMouseMove: ResizeDock(AEvent.Position);
      gekMouseUp:
        begin
          if AEvent.Button <> gmbLeft then Exit;
          ResizeDock(AEvent.Position);
          FDockResizing:=False;
        end;
      gekCancel, gekKeyDown:
        begin
          if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode <> 27) then Exit;
          ResizeDock(FStartPoint);
          FDockResizing:=False;
        end;
      else Exit;
    end;
    AEvent.Handled:=True;
    Exit;
  end;
  if Assigned(Parent) AND (AEvent.Kind = gekMouseDown) AND
    (AEvent.Button = gmbLeft) AND DockResizeAt(AEvent.Position) then
  begin
    FDockResizing:=True;
    FStartPoint:=AEvent.Position;
    FStartBounds:=Bounds;
    if Align=gaNone then FStartThickness:=FFloatingSize.Height else FStartThickness:=FDockThickness;
    if Assigned(Context) then Context.SetFocus(Self);
    AEvent.Handled:=True;
    Exit;
  end;
  if Assigned(Parent) AND Enabled AND (AEvent.Kind = gekMouseDown) AND
    (AEvent.Button = gmbLeft) AND DragHandleAt(AEvent.Position) then
  begin
    FTracking:=True;
    FDragging:=False;
    FTarget:=gaNone;
    FStartPoint:=AEvent.Position;
    FStartAlign:=Align;
    FStartHost:=SplitHost;
    FStartEdge:=FSplitEdge;
    FStartBounds:=Bounds;
    R:=AbsoluteBounds;
    FGrabOffset:=GuiPoint(Min(FStartPoint.X - R.Left, FFloatingSize.Width / 2), Min(FStartPoint.Y - R.Top, TitleBarHeight / 2));
    if Align = gaNone then FGrabOffset:=GuiPoint(FStartPoint.X - R.Left, FStartPoint.Y - R.Top);
    if Assigned(Context) then Context.SetFocus(Self);
    AEvent.Handled:=True;
    Exit;
  end;
  if FTracking then
  begin
    case AEvent.Kind of
      gekMouseMove: MovePalette(AEvent.Position, True);
      gekMouseUp:
      begin
        if AEvent.Button <> gmbLeft then Exit;
        MovePalette(AEvent.Position, False);
        FTracking:=False;
        if FDragging AND (FTarget <> gaNone) then DropDockTarget(FTarget)
        else if FDragging AND NOT GuiRectContains(HostRect, AEvent.Position) then
          RequestDesktop(GuiPoint(AEvent.Position.X - FGrabOffset.X, AEvent.Position.Y - FGrabOffset.Y));
        FDragging:=False;
      end;
      gekCancel, gekKeyDown:
      begin
        if (AEvent.Kind = gekKeyDown) AND (AEvent.KeyCode <> 27) then Exit;
        FTracking:=False;
        if FDragging then RestoreWorkspaceDrag(FStartAlign, FStartBounds);
        FDragging:=False;
      end;
      else
      begin
        inherited;
        Exit;
      end;
    end;
    AEvent.Handled:=True;
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    if ((AEvent.KeyCode = 13) OR (AEvent.KeyCode = 32)) AND (AEvent.Modifiers = []) AND Assigned(Parent) then
    begin
      AEvent.Handled:=True;
      if AEvent.KeyRepeat then Exit;
      if (Align <> gaNone) OR (SplitHost <> nil) then
      begin
        R:=AbsoluteBounds;
        if NOT RequestDesktop(GuiPoint(R.Left + 20, R.Top + 20)) then
          FloatAt(GuiPoint(Bounds.Left + 20, Bounds.Top + 20));
      end
      else if FLastDock IN FAllowedEdges then DockTo(FLastDock);
      Exit;
    end;
    if Align <> gaNone then Exit;
  end;
  inherited;
end;

procedure TGuiToolWindow.DetachedFromContext;
begin
  inherited;
  FDockResizing:=False;
  FTracking:=False;
  FDragging:=False;
end;

constructor TGuiModalOverlay.Create;
begin
  inherited Create;
  FDialog:=nil;
  FDimColor:=GuiColor(3, 6, 10, 150);
  BorderColor:=GuiColor(0, 0, 0, 0);
  BackgroundColor:=GuiColor(0, 0, 0, 0);
  ClipChildren:=False;
end;

function TGuiModalOverlay.GetDialog: TGuiDialog;
var
  I: Integer;
begin
  Result:=FDialog;
  if Assigned(Result) then Exit;
  for I:=0 to ChildCount - 1 do
    if Children[I] IS TGuiDialogAnchor then
    begin
      Result:=TGuiDialogAnchor(Children[I]).HostedDialog;
      if Assigned(Result) then Exit;
    end;
end;

procedure TGuiModalOverlay.Add(AControl: TGuiControl);
begin
  inherited;
  if (FDialog = nil) AND (AControl IS TGuiDialog) then FDialog:=TGuiDialog(AControl);
end;

procedure TGuiModalOverlay.Remove(AControl: TGuiControl);
begin
  if FDialog = AControl then FDialog:=nil;
  inherited;
end;

class function TGuiModalOverlay.CreateWithDialog(ADialog: TGuiDialog): TGuiModalOverlay;
begin
  Result:=TGuiModalOverlay.Create;
  if Assigned(ADialog) then
  begin
    Result.FDialog:=ADialog;
    Result.Add(ADialog);
  end;
end;

procedure TGuiModalOverlay.Arrange(const ABounds: TGuiRect);
var
  DialogBounds: TGuiRect;
begin
  Bounds:=ABounds;

  if Assigned(FDialog) then
  begin
    DialogBounds:=FDialog.Bounds;
    if NOT FDialog.HasUserPlacement then
    begin
      DialogBounds.Left:=(Bounds.Width - DialogBounds.Width) / 2;
      DialogBounds.Top:=(Bounds.Height - DialogBounds.Height) / 2;
    end else
    begin
      DialogBounds.Left:=EnsureRange(DialogBounds.Left, 0, Max(0, Bounds.Width - DialogBounds.Width));
      DialogBounds.Top:=EnsureRange(DialogBounds.Top, 0, Max(0, Bounds.Height - DialogBounds.Height));
    end;
    FDialog.Arrange(DialogBounds);
  end;

  CompleteArrange;
end;

procedure TGuiModalOverlay.PaintSelf(ACanvas: TGuiCanvas);
begin
  ACanvas.DrawBrush(GuiColorBrush(FDimColor), AbsoluteBounds);
end;

function TGuiDialog.ActivateWindow: Boolean;
begin
  Activate;
  Result:=True;
end;

function TGuiDialog.KeepCurrentFocusOnPointerDown: Boolean;
begin
  Result:=Active;
end;

function TGuiDialog.DefinesFocusScope: Boolean;
begin
  Result:=WindowMode <> gdwmEmbedded;
end;

function TGuiDialog.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var
  Edges: Integer;
begin
  Result:=inherited MouseCursorAt(APoint);
  if NOT Enabled OR (Cursor <> gmcAuto) then
    Exit;
  Edges:=FDragEdges;
  if Edges = 0 then
    Edges:=DragEdgesAt(APoint);
  case Edges of
    1, 2: Result:=gmcSizeWE;
    4, 8: Result:=gmcSizeNS;
    5, 10: Result:=gmcSizeNWSE;
    6, 9: Result:=gmcSizeNESW;
    16: Result:=gmcMove;
  end;
end;

end.
