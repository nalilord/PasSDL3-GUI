unit PasSDL3.GUI.Loader.XML;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils,
  Classes,
  Variants,
  Generics.Collections,
  Xml.XMLDoc,
  Xml.XMLIntf,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Loader.Properties,
  PasSDL3.GUI.Controls.Animation,
  PasSDL3.GUI.Controls.Ribbon,
  PasSDL3.GUI.Controls.TitleBar,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.CaptionEdit,
  PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Transforms,
  PasSDL3.GUI.Controls.DataDisplay,
  PasSDL3.GUI.Controls.Plots,
  PasSDL3.GUI.Controls.Console,
  PasSDL3.GUI.Controls.Textures,
  PasSDL3.GUI.Controls.Prompts,
  PasSDL3.GUI.Controls.Feedback,
  PasSDL3.GUI.Controls.Numeric,
  PasSDL3.GUI.Controls.Notifications,
  PasSDL3.GUI.Controls.Timecode,
  PasSDL3.GUI.Controls.Curves,
  PasSDL3.GUI.Controls.Nodes,
  PasSDL3.GUI.Columns, PasSDL3.GUI.Controls.DataGrid,
  PasSDL3.GUI.Controls.Hotkeys,
  PasSDL3.GUI.Controls.Game,
  PasSDL3.GUI.Controls.Tags,
  PasSDL3.GUI.Controls.Breadcrumb,
  PasSDL3.GUI.Controls.Commands,
  PasSDL3.GUI.Controls.Dates,
  PasSDL3.GUI.Controls.FontPicker,
  PasSDL3.GUI.Controls.Code,
  PasSDL3.GUI.Controls.Chat,
  PasSDL3.GUI.Controls.Markdown,
  PasSDL3.GUI.Controls.RichText,
  PasSDL3.GUI.Controls.Keyframes,
  PasSDL3.GUI.Controls.Waveform,
  PasSDL3.GUI.Controls.Pads,
  PasSDL3.GUI.Controls.ColorWheel,
  PasSDL3.GUI.Controls.Gradients,
  PasSDL3.GUI.Controls.Files,
  PasSDL3.GUI.Controls.Search,
  PasSDL3.GUI.Controls.Emoji,
  PasSDL3.GUI.Controls.Colors,
  PasSDL3.GUI.Controls.Inspector,
  PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Controls.ImageList,
  PasSDL3.GUI.Controls.Thumbnails,
  PasSDL3.GUI.Controls.Pages,
  PasSDL3.GUI.Controls.Menus,
  PasSDL3.GUI.Controls.Bars,
  PasSDL3.GUI.Controls.Dialogs,
  PasSDL3.GUI.Controls.Forms,
  PasSDL3.GUI.Docking.Model,
  PasSDL3.GUI.Controls.Docking,
  PasSDL3.GUI.Controls.Range,
  PasSDL3.GUI.Controls.Images,
  PasSDL3.GUI.Controls.Progress,
  PasSDL3.GUI.Controls.Charts,
  PasSDL3.GUI.Controls.Displays,
  PasSDL3.GUI.Controls.Timeline,
  PasSDL3.GUI.Controls.Designer;

type
  TGuiXmlActionResolver = PasSDL3.GUI.Loader.Properties.TGuiXmlActionResolver;
  TGuiXmlImageResolver = PasSDL3.GUI.Loader.Properties.TGuiXmlImageResolver;
  TGuiXmlControlCreatedEvent = procedure(Sender: TObject; AControl: TGuiControl; const ANode: IXMLNode) of object;

  TGuiControlClass = class of TGuiControl;

  TGuiXmlLoader = class
  private type
    TElement = record
      FName: String;
      FControl: TGuiControlClass;
    end;
    TToolSplit = record
      FTool: TGuiToolWindow;
      FHost: String;
      FEdge: TGuiAlign;
    end;
  private
    { Attributes with rules of their own. The rest go to the property writer. }
    FHandled: TDictionary<String, Boolean>;
    FSplits: TArray<TToolSplit>;
    FProperties: TGuiXmlProperties;
    FOnControlCreated: TGuiXmlControlCreatedEvent;
    function GetResolveAction: TGuiXmlActionResolver;
    procedure SetResolveAction(AValue: TGuiXmlActionResolver);
    function GetResolveImage: TGuiXmlImageResolver;
    procedure SetResolveImage(AValue: TGuiXmlImageResolver);
    function GetEventTarget: TObject;
    procedure SetEventTarget(AValue: TObject);
    function HandledKey(const ANode: IXMLNode; const AName: String): String;
    procedure WriteProperties(AObject: TObject; const ANode: IXMLNode);
    function LoadDocument(const ADocument: IXMLDocument; AParent: TGuiControl): TGuiControl;
    function LoadParts(AParent: TGuiControl; const ANode: IXMLNode): Boolean;
    procedure LoadTree(ATree: TGuiTreeView; const ANode: IXMLNode; ALevel: Integer);
    procedure LoadMenu(AMenu: TGuiMenuItem; const ANode: IXMLNode);
    procedure LoadGraph(AEditor: TGuiNodeEditor; const ANode: IXMLNode);
    procedure LoadContent(AParent: TGuiControl; const ANode: IXMLNode);

    procedure LoadRibbon(ARibbon: TGuiRibbon; const ANode: IXMLNode);
    function Attr(const ANode: IXMLNode; const AName, ADefault: String): String;
    function AttrColor(const ANode: IXMLNode; const AName: String; const ADefault: TGuiColor): TGuiColor;
    function AttrFloat(const ANode: IXMLNode; const AName: String; ADefault: TGuiFloat): TGuiFloat;
    function AttrBool(const ANode: IXMLNode; const AName: String; ADefault: Boolean): Boolean;
    procedure SplitToolWindows(ARoot: TGuiControl);
    procedure PlaceToolWindow(ATool: TGuiToolWindow; const ANode: IXMLNode);
    procedure ApplyCommonAttributes(AControl: TGuiControl; const ANode: IXMLNode);
    procedure LoadDocuments(ATabs: TGuiDocumentTabs; const ANode: IXMLNode);
    procedure LoadChildren(AParent: TGuiControl; const ANode: IXMLNode);
  protected
    function CreateControlForNode(const ANode: IXMLNode): TGuiControl; virtual;
  public
    constructor Create;
    destructor Destroy; override;
    { The elements that create a control, and the class behind each. }
    class function ElementNames: TArray<String>; static;
    class function ElementClass(const AName: String): TGuiControlClass; static;
    function LoadFromFile(const AFileName: String; AParent: TGuiControl = nil): TGuiControl;
    function LoadFromString(const AXml: String; AParent: TGuiControl = nil): TGuiControl;
    { Returns the action behind an ID. An action attribute without one fails. }
    property OnResolveAction: TGuiXmlActionResolver read GetResolveAction write SetResolveAction;
    { Returns the image behind a name, usually a file name. }
    property OnResolveImage: TGuiXmlImageResolver read GetResolveImage write SetResolveImage;
    { Public methods of this object answer attributes such as onClick. Fields named
      after a control, with or without a leading F, receive it. Without a target the
      event attributes are ignored. }
    property EventTarget: TObject read GetEventTarget write SetEventTarget;
    property OnControlCreated: TGuiXmlControlCreatedEvent read FOnControlCreated write FOnControlCreated;
  end;

implementation

uses Math, TypInfo, PasSDL3.GUI.Theme.Files;

{ Layout files use a decimal point on every system. Values written with the
  local separator still load. }
function StrToFloat(const S: String): Extended;
var
  Settings: TFormatSettings;
begin
  Settings:=FormatSettings;
  Settings.DecimalSeparator:='.';
  Settings.ThousandSeparator:=#0;
  if NOT TryStrToFloat(S, Result, Settings) then
    Result:=SysUtils.StrToFloat(S);
end;

function TGuiXmlLoader.Attr(const ANode: IXMLNode; const AName, ADefault: String): String;
begin
  Result:=ADefault;

  if Assigned(ANode) AND ANode.HasAttribute(AName) then
  begin
    Result:=VarToStr(ANode.Attributes[AName]);
    FHandled.AddOrSetValue(HandledKey(ANode, AName), True);
  end;
end;

constructor TGuiXmlLoader.Create;
begin
  inherited;
  FHandled:=TDictionary<String, Boolean>.Create;
  FProperties:=TGuiXmlProperties.Create;
end;

destructor TGuiXmlLoader.Destroy;
begin
  FProperties.Free;
  FHandled.Free;
  inherited;
end;

function TGuiXmlLoader.GetResolveAction: TGuiXmlActionResolver;
begin
  Result:=FProperties.OnResolveAction;
end;

procedure TGuiXmlLoader.SetResolveAction(AValue: TGuiXmlActionResolver);
begin
  FProperties.OnResolveAction:=AValue;
end;

function TGuiXmlLoader.GetResolveImage: TGuiXmlImageResolver;
begin
  Result:=FProperties.OnResolveImage;
end;

procedure TGuiXmlLoader.SetResolveImage(AValue: TGuiXmlImageResolver);
begin
  FProperties.OnResolveImage:=AValue;
end;

function TGuiXmlLoader.GetEventTarget: TObject;
begin
  Result:=FProperties.EventTarget;
end;

procedure TGuiXmlLoader.SetEventTarget(AValue: TObject);
begin
  FProperties.EventTarget:=AValue;
end;

function TGuiXmlLoader.HandledKey(const ANode: IXMLNode; const AName: String): String;
begin
  { The document keeps its nodes alive until loading ends. }
  Result:=IntToHex(NativeInt(Pointer(ANode.DOMNode)), 16) + LowerCase(AName);
end;

{ Sets every attribute the loader has not read itself. Selections and scroll
  positions come last because they depend on the other values. }
procedure TGuiXmlLoader.WriteProperties(AObject: TObject; const ANode: IXMLNode);
const
  LATE = '|selectedindex|itemindex|value|scrollx|scrolly|';
var
  I: Integer;
  Last: Boolean;
  Attribute: IXMLNode;
  Name: String;
begin
  for Last:=False to True do
    for I:=0 to ANode.AttributeNodes.Count - 1 do
    begin
      Attribute:=ANode.AttributeNodes[I];
      Name:=Attribute.NodeName;
      if (Pos('|' + LowerCase(Name) + '|', LATE) > 0) = Last then
        FProperties.Write(AObject, Name, VarToStr(Attribute.NodeValue), FHandled.ContainsKey(HandledKey(ANode, Name)));
    end;
end;

function TGuiXmlLoader.AttrFloat(const ANode: IXMLNode; const AName: String; ADefault: TGuiFloat): TGuiFloat;
begin
  Result:=ADefault;

  try
    if Assigned(ANode) AND ANode.HasAttribute(AName) then
      Result:=StrToFloat(Attr(ANode, AName, ''));
  except
    on EConvertError do Result:=ADefault;
  end;
end;

function TGuiXmlLoader.AttrBool(const ANode: IXMLNode; const AName: String; ADefault: Boolean): Boolean;
var
  Value: String;
begin
  Value:=LowerCase(Attr(ANode, AName, ''));

  if (Value = 'true') OR (Value = '1') OR (Value = 'yes') then
    Result:=True
  else
  if (Value = 'false') OR (Value = '0') OR (Value = 'no') then
    Result:=False
  else
    Result:=ADefault;
end;

function TGuiXmlLoader.AttrColor(const ANode: IXMLNode; const AName: String; const ADefault: TGuiColor): TGuiColor;
var
  Value: String;
  I: Integer;
begin
  if NOT ANode.HasAttribute(AName) then Exit(ADefault);
  Value:=Trim(Attr(ANode, AName, ''));
  if SameText(Value, 'auto') then Exit(ADefault);
  if (Length(Value) <> 7) AND (Length(Value) <> 9) then
    raise EArgumentException.Create('Expected a color in #RRGGBB or #RRGGBBAA format');
  if Value[1] <> '#' then raise EArgumentException.Create('Expected # before color');
  for I:=2 to Length(Value) do
    if NOT CharInSet(Value[I], ['0'..'9', 'a'..'f', 'A'..'F']) then
      raise EArgumentException.Create('Invalid color digit');
  Result:=GuiColorFromHex(Value, GuiColor(0, 0, 0, 0));
end;

function DecimalValue(const S: String): TGuiFloat;
var Settings: TFormatSettings;
begin
  Settings:=FormatSettings;
  Settings.DecimalSeparator:='.';
  Settings.ThousandSeparator:=#0;
  if NOT TryStrToFloat(S, Result, Settings) OR IsNan(Result) OR IsInfinite(Result) then raise EArgumentException.Create('Expected a finite decimal');
end;

function ParseDate(const S: String): TDateTime;
begin
  if NOT GuiTryParseDate(S, Result) then raise EArgumentException.Create('Expected a valid yyyy-mm-dd date');
end;

{ Tool windows that share a side with another one. The other may come later in the file. }
procedure TGuiXmlLoader.SplitToolWindows(ARoot: TGuiControl);
var
  Split: TToolSplit;
  Host: TGuiControl;
begin
  for Split IN FSplits do
  begin
    Host:=GuiXmlFindControl(ARoot, Split.FHost);
    if NOT (Host IS TGuiToolWindow) then
      raise EArgumentException.CreateFmt('splitHost: there is no tool window called "%s"', [Split.FHost]);
    Split.FTool.AllowSplitDock:=True;
    { It keeps floating beside a tool window that is not docked left or right with a title bar. }
    Split.FTool.DockSplit(TGuiToolWindow(Host), Split.FEdge);
  end;
  FSplits:=nil;
end;

{ A tool window with a position floats there. An edge docks it, as thick as its size
  across that edge. Without either it keeps its usual place at the top. }
procedure TGuiXmlLoader.PlaceToolWindow(ATool: TGuiToolWindow; const ANode: IXMLNode);
var
  Edge: TGuiAlign;
  Side: String;
  Size: TGuiSize;
  Split: TToolSplit;
begin
  Edge:=ATool.Align;
  if ANode.HasAttribute('align') then
  begin
    if Edge = gaClient then Exit;
  end
  else if ANode.HasAttribute('x') OR ANode.HasAttribute('y') OR ANode.HasAttribute('splitHost') then Edge:=gaNone
  else Exit;
  if ANode.HasAttribute('splitHost') then
  begin
    Split.FTool:=ATool;
    Split.FHost:=Attr(ANode, 'splitHost', '');
    Side:=LowerCase(Attr(ANode, 'splitEdge', 'bottom'));
    if (Side <> 'top') AND (Side <> 'bottom') then raise EArgumentException.Create('splitEdge must be top or bottom');
    Split.FEdge:=gaBottom;
    if Side = 'top' then Split.FEdge:=gaTop;
    FSplits:=FSplits + [Split];
    Edge:=gaNone;
  end;
  if Edge = gaNone then
  begin
    Size:=GuiSize(AttrFloat(ANode, 'width', ATool.FloatingSize.Width), AttrFloat(ANode, 'height', ATool.FloatingSize.Height));
    ATool.FloatAt(GuiPoint(AttrFloat(ANode, 'x', 0), AttrFloat(ANode, 'y', 0)));
    if (Size.Width > 0) AND (Size.Height > 0) then ATool.FloatingSize:=Size;
    Exit;
  end;
  Side:='height';
  if Edge IN [gaLeft, gaRight] then Side:='width';
  if AttrFloat(ANode, Side, 0) > 0 then ATool.DockThickness:=AttrFloat(ANode, Side, 0);
  ATool.DockTo(Edge);
end;

procedure LoadComboColumns(ACombo: TGuiComboBox; const ASpec: String);
var
  Spec, Width: String;
  Parts: TArray<String>;
  Alignment: TGuiHorizontalTextAlign;
begin
  if Trim(ASpec) = '' then Exit;
  for Spec IN ASpec.Split([',']) do
  begin
    Parts:=Spec.Split([':']);
    if (Length(Parts) < 1) OR (Length(Parts) > 2) then
      raise EArgumentException.CreateFmt('Invalid combo column "%s"', [Spec]);
    Alignment:=ghtaLeft;
    if Length(Parts) = 2 then
      Alignment:=TGuiHorizontalTextAlign(GuiXmlChoice(TypeInfo(TGuiHorizontalTextAlign), Trim(Parts[1])));
    Width:=Trim(Parts[0]);
    if Width = '*' then ACombo.AddColumn(0, Alignment)
    else ACombo.AddColumn(SysUtils.StrToFloat(Width, TFormatSettings.Invariant), Alignment);
  end;
end;

procedure TGuiXmlLoader.ApplyCommonAttributes(AControl: TGuiControl; const ANode: IXMLNode);
var
  AlignValue: String;
  CaptionValue: String;
  RowValues: TStringList;
  DelayValue: Int64;
  Meter: TGuiVUMeter;
  ChannelColors: TGuiVUChannelColors;
  Suffix: String;
  Matrix: TGuiLEDMatrix;
  Segment: TGuiSegmentDisplay;
  Segments: TGuiSegmentedButton;
  Expander: TGuiExpander;
  Timeline: TGuiTimeline;
  Designer: TGuiDesignerSurface;
  Modifiers: TGuiEventModifiers;
  Token: TGuiCodeToken;
  Cal: TGuiCalendar;
  StartDate, LastDate: TDateTime;
  Picker: TGuiFontPicker;
  Timecode: TGuiTimecodeEdit;
  Vector: TGuiVectorEdit;
  Plot: TGuiPlot;
  Points: TArray<String>;
  Samples: array of TGuiFloat;
  Transform: TGuiTransformEdit;
  Numeric: TGuiNumericEdit;
  Search: TGuiSearchEdit;
  Emoji: TGuiEmojiPicker;
  Category: TGuiEmojiCategory;
  NumberFormat: TFormatSettings;
  I: Integer;
begin
  if NOT Assigned(AControl) then
    Exit;

  AControl.Name:=Attr(ANode, 'name', AControl.Name);
  AControl.StyleClass:=Attr(ANode, 'class', AControl.StyleClass);
  AControl.FontName:=Attr(ANode, 'font', AControl.FontName);
  AControl.Hint:=Attr(ANode, 'hint', AControl.Hint);
  AControl.Visible:=AttrBool(ANode, 'visible', AControl.Visible);
  AControl.OverlayScrollBars:=AttrBool(ANode, 'overlayScrollBars', AControl.OverlayScrollBars);
  AControl.Enabled:=AttrBool(ANode, 'enabled', AControl.Enabled);
  AControl.CanFocus:=AttrBool(ANode, 'canFocus', AControl.CanFocus);
  AControl.TabStop:=AttrBool(ANode, 'tabStop', AControl.TabStop);
  AControl.AutoSize:=AttrBool(ANode, 'autoSize', AControl.AutoSize);
  AControl.Tag:=StrToInt64Def(Attr(ANode, 'tag', IntToStr(AControl.Tag)), AControl.Tag);

  CaptionValue:=Attr(ANode, 'caption', Attr(ANode, 'text', AControl.Caption));
  AControl.Caption:=CaptionValue;
  if AControl IS TGuiDialog then
  begin
    TGuiDialog(AControl).DesktopOnDemand:=AttrBool(ANode, 'desktopOnDemand', TGuiDialog(AControl).DesktopOnDemand);
    TGuiDialog(AControl).Title:=Attr(ANode, 'title', TGuiDialog(AControl).Title);
    TGuiDialog(AControl).MessageText:=Attr(ANode, 'message', TGuiDialog(AControl).MessageText);
    if SameText(Attr(ANode, 'floatScope', ''), 'desktop') then TGuiDialog(AControl).FloatScope:=gtfsDesktop;
  end;
  if AControl IS TGuiMessageDialog then TGuiMessageDialog(AControl).Confirmation:=AttrBool(ANode, 'confirmation', False);
  if AControl IS TGuiInputDialog then
  begin
    TGuiInputDialog(AControl).Required:=AttrBool(ANode, 'required', True);
    TGuiInputDialog(AControl).Edit.Text:=Attr(ANode, 'value', '');
    TGuiInputDialog(AControl).Numeric:=AttrBool(ANode, 'numeric', False);
    if ANode.HasAttribute('minValue') OR ANode.HasAttribute('maxValue') then
      TGuiInputDialog(AControl).SetNumericRange(DecimalValue(Attr(ANode, 'minValue', '0')), DecimalValue(Attr(ANode, 'maxValue', '100')));
  end;
  if AControl IS TGuiProgressDialog then
  begin
    TGuiProgressDialog(AControl).Start(AttrBool(ANode, 'marquee', False));
    if ANode.HasAttribute('value') then TGuiProgressDialog(AControl).Report(DecimalValue(Attr(ANode, 'value', '0')));
  end;
  if AControl IS TGuiPropertyInspector then
  begin
    if ANode.HasAttribute('labelWidth') then TGuiPropertyInspector(AControl).LabelWidth:=StrToFloat(Attr(ANode, 'labelWidth', ''));
    if ANode.HasAttribute('rowHeight') then TGuiPropertyInspector(AControl).RowHeight:=StrToFloat(Attr(ANode, 'rowHeight', ''));
  end;
  if AControl IS TGuiExpander then
  begin
    Expander:=TGuiExpander(AControl);
    if ANode.HasAttribute('headerHeight') then Expander.HeaderHeight:=StrToFloat(Attr(ANode, 'headerHeight', ''));
    if ANode.HasAttribute('contentHeight') then Expander.ContentHeight:=StrToFloat(Attr(ANode, 'contentHeight', ''));
    DelayValue:=StrToInt64(Attr(ANode, 'animationDuration', IntToStr(Expander.AnimationDuration)));
    if (DelayValue <= 0) OR (DelayValue > High(Cardinal)) then
      raise EArgumentException.Create('Invalid expander animation duration');
    Expander.AnimationDuration:=Cardinal(DelayValue);
    Expander.Expanded:=AttrBool(ANode, 'expanded', True);
    Expander.Animated:=AttrBool(ANode, 'animated', False);
  end;
  if AControl IS TGuiStackPanel then
  begin
    if ANode.HasAttribute('orientation') then
    begin
      AlignValue:=LowerCase(Trim(Attr(ANode,'orientation','')));
      if AlignValue='horizontal' then TGuiStackPanel(AControl).Orientation:=goHorizontal
      else if AlignValue='vertical' then TGuiStackPanel(AControl).Orientation:=goVertical
      else raise EArgumentException.Create('Invalid stack orientation');
    end;
    if ANode.HasAttribute('spacing') then TGuiStackPanel(AControl).Spacing:=StrToFloat(Attr(ANode,'spacing','0'));
    TGuiStackPanel(AControl).AutoSizeToContent:=AttrBool(ANode,'autoSizeToContent',TGuiStackPanel(AControl).AutoSizeToContent);
  end;
  if AControl IS TGuiSeparator then
  begin
    AlignValue:=LowerCase(Trim(Attr(ANode,'orientation','horizontal')));
    if AlignValue='horizontal' then TGuiSeparator(AControl).Orientation:=goHorizontal
    else if AlignValue='vertical' then TGuiSeparator(AControl).Orientation:=goVertical
    else raise EArgumentException.Create('Invalid separator orientation');
    TGuiSeparator(AControl).Thickness:=StrToFloat(Attr(ANode,'thickness','1'));
  end;
  if AControl IS TGuiKnob then
  begin
    TGuiKnob(AControl).Wrap:=AttrBool(ANode,'wrap',False);
    TGuiKnob(AControl).SetAngles(StrToFloat(Attr(ANode,'startAngle','135')),StrToFloat(Attr(ANode,'endAngle','405')));
    TGuiKnob(AControl).DragDistance:=StrToFloat(Attr(ANode,'dragDistance','150'));
    AlignValue:=LowerCase(Attr(ANode,'inputMode','circular'));
    if AlignValue='horizontal' then TGuiKnob(AControl).InputMode:=gkiHorizontal
    else if AlignValue='vertical' then TGuiKnob(AControl).InputMode:=gkiVertical
    else if AlignValue='circular' then TGuiKnob(AControl).InputMode:=gkiCircular
    else raise EArgumentException.Create('Invalid knob input mode');
    { Range/value/step/live/snap are configured by the shared slider block below. }
  end;
  if AControl IS TGuiRoundButton then
    TGuiRoundButton(AControl).Radius:=AttrFloat(ANode,'radius',-1);
  if AControl IS TGuiRangeSlider then
  begin
    TGuiRangeSlider(AControl).MinValue:=StrToFloat(Attr(ANode,'minValue','0'));
    TGuiRangeSlider(AControl).MaxValue:=StrToFloat(Attr(ANode,'maxValue','100'));
    TGuiRangeSlider(AControl).SetValues(StrToFloat(Attr(ANode,'lowerValue','25')),StrToFloat(Attr(ANode,'upperValue','75')));
    TGuiRangeSlider(AControl).StepSize:=StrToFloat(Attr(ANode,'stepSize','0'));
    TGuiRangeSlider(AControl).Live:=AttrBool(ANode,'live',True);
    AlignValue:=LowerCase(Attr(ANode,'orientation','horizontal'));
    if AlignValue='vertical' then TGuiRangeSlider(AControl).Orientation:=goVertical
    else if AlignValue<>'horizontal' then raise EArgumentException.Create('Invalid range-slider orientation');
    AlignValue:=LowerCase(Attr(ANode,'snapMode','none'));
    if (AlignValue='always') OR (AlignValue='snapalways') then TGuiRangeSlider(AControl).SnapMode:=gsmSnapAlways
    else if (AlignValue='release') OR (AlignValue='snaponrelease') then TGuiRangeSlider(AControl).SnapMode:=gsmSnapOnRelease
    else if (AlignValue<>'none') AND (AlignValue<>'nosnap') then raise EArgumentException.Create('Invalid range-slider snap mode');
    AlignValue:=LowerCase(Attr(ANode,'activeThumb','lower'));
    if AlignValue='upper' then TGuiRangeSlider(AControl).ActiveThumb:=grtUpper
    else if AlignValue<>'lower' then raise EArgumentException.Create('Invalid range-slider active thumb');
  end;
  if AControl IS TGuiDelayButton then
  begin
    DelayValue:=StrToInt64(Attr(ANode,'delay','3000'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then
      raise EArgumentException.Create('Delay must be between 0 and 4294967295 milliseconds');
    TGuiDelayButton(AControl).Delay:=Cardinal(DelayValue);
    TGuiDelayButton(AControl).Checked:=AttrBool(ANode,'checked',False);
  end;
  if AControl IS TGuiSlider then
  begin
    TGuiSlider(AControl).MinValue:=StrToFloat(Attr(ANode,'minValue','0'));
    TGuiSlider(AControl).MaxValue:=StrToFloat(Attr(ANode,'maxValue','100'));
    TGuiSlider(AControl).Value:=StrToFloat(Attr(ANode,'value','50'));
    TGuiSlider(AControl).StepSize:=StrToFloat(Attr(ANode,'stepSize','0'));
    AlignValue:=LowerCase(Trim(Attr(ANode,'orientation','horizontal')));
    if AlignValue='vertical' then TGuiSlider(AControl).Orientation:=goVertical
    else if AlignValue='horizontal' then TGuiSlider(AControl).Orientation:=goHorizontal
    else raise EArgumentException.Create('Invalid slider orientation');
    TGuiSlider(AControl).Live:=AttrBool(ANode,'live',True);
    AlignValue:=LowerCase(Attr(ANode,'snapMode','none'));
    if (AlignValue='always') OR (AlignValue='snapalways') then TGuiSlider(AControl).SnapMode:=gsmSnapAlways
    else if (AlignValue='release') OR (AlignValue='snaponrelease') then TGuiSlider(AControl).SnapMode:=gsmSnapOnRelease
    else if (AlignValue='none') OR (AlignValue='nosnap') then TGuiSlider(AControl).SnapMode:=gsmNoSnap
    else raise EArgumentException.Create('Invalid slider snap mode');
  end;
  if AControl IS TGuiListBox then TGuiListBox(AControl).SeparatorText:=Attr(ANode, 'separatorText', '');
  if AControl IS TGuiCheckListBox then
  begin
    TGuiCheckListBox(AControl).Items.Text:=GuiXmlListText(Attr(ANode,'items',''));
    TGuiCheckListBox(AControl).ItemHeight:=Max(1,AttrFloat(ANode,'itemHeight',34));
    TGuiCheckListBox(AControl).AllowGrayed:=AttrBool(ANode,'allowGrayed',False);
    TGuiCheckListBox(AControl).SelectedIndex:=StrToIntDef(Attr(ANode,'selectedIndex','-1'),-1);
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode,'states',''));
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiCheckListBox(AControl).Items.Count) then
        raise EArgumentException.Create('Checklist states must match item count');
      for I:=0 to RowValues.Count-1 do
      begin
        AlignValue:=LowerCase(Trim(RowValues[I]));
        if AlignValue='checked' then TGuiCheckListBox(AControl).State[I]:=gcbChecked
        else if AlignValue='grayed' then TGuiCheckListBox(AControl).State[I]:=gcbGrayed
        else if AlignValue<>'unchecked' then raise EArgumentException.Create('Invalid checklist state');
      end;
      RowValues.Text:=GuiXmlListText(Attr(ANode,'itemEnabled',''));
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiCheckListBox(AControl).Items.Count) then
        raise EArgumentException.Create('Checklist itemEnabled must match item count');
      for I:=0 to RowValues.Count-1 do
      begin
        AlignValue:=LowerCase(Trim(RowValues[I]));
        if AlignValue='false' then TGuiCheckListBox(AControl).ItemEnabled[I]:=False
        else if AlignValue<>'true' then raise EArgumentException.Create('Invalid checklist itemEnabled value');
      end;
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiRadioGroup then
  begin
    TGuiRadioGroup(AControl).Items.Text:=GuiXmlListText(Attr(ANode,'items',''));
    TGuiRadioGroup(AControl).ItemHeight:=StrToFloat(Attr(ANode,'itemHeight','34'));
    TGuiRadioGroup(AControl).ItemIndex:=StrToInt(Attr(ANode,'itemIndex','0'));
  end;
  if AControl IS TGuiColorPicker then
  begin
    TGuiColorPicker(AControl).ShowAlpha:=AttrBool(ANode, 'showAlpha', True);
    TGuiColorPicker(AControl).SelectedColor:=AttrColor(ANode, 'selectedColor', TGuiColorPicker(AControl).SelectedColor);
  end;
  if AControl IS TGuiWheelPicker then
  begin
    TGuiWheelPicker(AControl).Items.Text:=GuiXmlListText(Attr(ANode,'items',''));
    TGuiWheelPicker(AControl).VisibleItemCount:=StrToInt(Attr(ANode,'visibleItemCount','5'));
    TGuiWheelPicker(AControl).ItemIndex:=StrToInt(Attr(ANode,'itemIndex','0'));
    AlignValue:=LowerCase(Attr(ANode,'wrap','auto'));
    if AlignValue='true' then TGuiWheelPicker(AControl).Wrap:=True
    else if AlignValue='false' then TGuiWheelPicker(AControl).Wrap:=False
    else if AlignValue<>'auto' then raise EArgumentException.Create('Invalid wheel wrapping policy');
    TGuiWheelPicker(AControl).FlickEnabled:=AttrBool(ANode,'flickEnabled',True);
    TGuiWheelPicker(AControl).Deceleration:=StrToFloat(Attr(ANode,'deceleration','20'));
    DelayValue:=StrToInt64(Attr(ANode,'settleDuration','150'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid wheel settle duration');
    TGuiWheelPicker(AControl).SettleDuration:=Cardinal(DelayValue);
  end;
  if AControl IS TGuiRadioButton then
  begin
    TGuiRadioButton(AControl).GroupName:=Attr(ANode,'groupName','');
    TGuiRadioButton(AControl).Checked:=AttrBool(ANode,'checked',False);
  end;
  if AControl IS TGuiSegmentedButton then
  begin
    Segments:=TGuiSegmentedButton(AControl);
    Segments.MultiSelect:=AttrBool(ANode, 'multiSelect', False);
    Segments.Items.Text:=GuiXmlListText(Attr(ANode, 'items', ''));
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode, 'itemEnabled', ''));
      if ANode.HasAttribute('itemEnabled') AND (RowValues.Count <> Segments.Items.Count) then
        raise EArgumentException.Create('Segment enabled flags must match the item count');
      for I:=0 to RowValues.Count - 1 do
      begin
        AlignValue:=LowerCase(Trim(RowValues[I]));
        if AlignValue = 'false' then Segments.ItemEnabled[I]:=False
        else if AlignValue <> 'true' then raise EArgumentException.Create('Invalid segment enabled flag');
      end;
      if ANode.HasAttribute('selectedIndex') then
      begin
        I:=StrToInt(Attr(ANode, 'selectedIndex', ''));
        if NOT Segments.ItemEnabled[I] AND NOT (Segments.MultiSelect AND (I = -1)) then
          raise EArgumentException.Create('Invalid or disabled segment index');
        Segments.SelectedIndex:=I;
      end;
      if ANode.HasAttribute('selected') then
      begin
        if NOT Segments.MultiSelect OR ANode.HasAttribute('selectedIndex') then
          raise EArgumentException.Create('Segment selection flags require multiSelect without selectedIndex');
        RowValues.Text:=GuiXmlListText(Attr(ANode, 'selected', ''));
        if RowValues.Count <> Segments.Items.Count then
          raise EArgumentException.Create('Segment selection flags must match the item count');
        for I:=0 to RowValues.Count - 1 do
        begin
          AlignValue:=LowerCase(Trim(RowValues[I]));
          if (AlignValue = 'true') AND Segments.ItemEnabled[I] then Segments.Selected[I]:=True
          else if AlignValue <> 'false' then raise EArgumentException.Create('Invalid segment selection');
        end;
      end;
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiSpeedButton then
  begin
    TGuiSpeedButton(AControl).Checkable:=AttrBool(ANode,'checkable',TGuiSpeedButton(AControl).Checkable);
    TGuiSpeedButton(AControl).AllowAllUp:=AttrBool(ANode,'allowAllUp',False);
    TGuiSpeedButton(AControl).GroupIndex:=StrToIntDef(
      Attr(ANode,'groupIndex',IntToStr(TGuiSpeedButton(AControl).GroupIndex)),
      TGuiSpeedButton(AControl).GroupIndex);
    TGuiSpeedButton(AControl).Down:=AttrBool(ANode,'down',False);
  end;
  if AControl IS TGuiDesignerSurface then
  begin
    Designer:=TGuiDesignerSurface(AControl);
    Designer.SurfaceWidth:=StrToFloat(Attr(ANode, 'surfaceWidth', '1920'));
    Designer.SurfaceHeight:=StrToFloat(Attr(ANode, 'surfaceHeight', '1080'));
    Designer.GridSize:=StrToFloat(Attr(ANode, 'gridSize', '20'));
    Designer.SnapDistance:=StrToFloat(Attr(ANode, 'snapDistance', '8'));
    Designer.Zoom:=StrToFloat(Attr(ANode, 'zoom', '0.35'));
    Designer.ViewOffset:=GuiPoint(StrToFloat(Attr(ANode, 'offsetX', '20')), StrToFloat(Attr(ANode, 'offsetY', '20')));
    Designer.ShowRulers:=AttrBool(ANode, 'showRulers', False);
    Designer.ShowGuides:=AttrBool(ANode, 'showGuides', True);
    Designer.ShowGrid:=AttrBool(ANode, 'showGrid', True);
    Designer.ClampToSurface:=AttrBool(ANode, 'clampToSurface', True);
    Designer.ReadOnly:=AttrBool(ANode, 'readOnly', False);
    if NOT AttrBool(ANode, 'snapEnabled', True) then Designer.SnapOptions:=[];
  end;
  if AControl IS TGuiTimeline then
  begin
    Timeline:=TGuiTimeline(AControl);
    Timeline.Duration:=StrToInt64(Attr(ANode, 'duration', '60000'));
    Timeline.PixelsPerSecond:=StrToFloat(Attr(ANode, 'pixelsPerSecond', '80'));
    Timeline.TrackHeaderWidth:=StrToFloat(Attr(ANode, 'trackHeaderWidth', '150'));
    Timeline.RulerHeight:=StrToFloat(Attr(ANode, 'rulerHeight', '32'));
    Timeline.SnapInterval:=StrToInt64(Attr(ANode, 'snapInterval', '100'));
    Timeline.SnapEnabled:=AttrBool(ANode, 'snapEnabled', True);
    Timeline.ReadOnly:=AttrBool(ANode, 'readOnly', False);
    Timeline.PlayheadTime:=StrToInt64(Attr(ANode, 'playheadTime', '0'));
    AlignValue:=LowerCase(Attr(ANode, 'rulerFormat', 'minutes'));
    if AlignValue = 'clock' then Timeline.RulerFormat:=grfClock
    else if AlignValue <> 'minutes' then raise EArgumentException.Create('Invalid timeline ruler format');
    AlignValue:=LowerCase(Attr(ANode, 'thumbnailMode', 'left'));
    if AlignValue = 'none' then Timeline.ThumbnailMode:=gtmNone
    else if AlignValue = 'stretch' then Timeline.ThumbnailMode:=gtmStretch
    else if AlignValue = 'tile' then Timeline.ThumbnailMode:=gtmTile
    else if AlignValue <> 'left' then raise EArgumentException.Create('Invalid timeline thumbnail mode');
  end;
  if AControl IS TGuiLEDMatrix then
  begin
    Matrix:=TGuiLEDMatrix(AControl);
    Matrix.Text:=Attr(ANode, 'text', Matrix.Caption);
    Matrix.ColumnCount:=StrToInt(Attr(ANode, 'columnCount', '59'));
    AlignValue:=LowerCase(Attr(ANode, 'dotShape', 'round'));
    if AlignValue = 'round' then Matrix.DotShape:=glsRound
    else if AlignValue = 'square' then Matrix.DotShape:=glsSquare
    else raise EArgumentException.Create('Expected round or square LED dots');
    AlignValue:=LowerCase(Attr(ANode, 'textAlign', 'center'));
    if AlignValue = 'left' then Matrix.TextHorizontalAlign:=ghtaLeft
    else if AlignValue = 'center' then Matrix.TextHorizontalAlign:=ghtaCenter
    else if AlignValue = 'right' then Matrix.TextHorizontalAlign:=ghtaRight
    else raise EArgumentException.Create('Expected left, center or right LED alignment');
    Matrix.DotSize:=DecimalValue(Attr(ANode, 'dotSize', '0.76'));
    Matrix.Brightness:=DecimalValue(Attr(ANode, 'brightness', '1'));
    Matrix.Glow:=DecimalValue(Attr(ANode, 'glow', '0.45'));
    Matrix.ScrollSpeed:=DecimalValue(Attr(ANode, 'scrollSpeed', '12'));
    Matrix.AutoScroll:=AttrBool(ANode, 'autoScroll', False);
    Matrix.ShowInactive:=AttrBool(ANode, 'showInactive', True);
    Matrix.LampTest:=AttrBool(ANode, 'lampTest', False);
    Matrix.ActiveColor:=AttrColor(ANode, 'activeColor', Matrix.ActiveColor);
    Matrix.InactiveColor:=AttrColor(ANode, 'inactiveColor', Matrix.InactiveColor);
    Matrix.DisplayColor:=AttrColor(ANode, 'displayColor', Matrix.DisplayColor);
  end;
  if AControl IS TGuiSegmentDisplay then
  begin
    Segment:=TGuiSegmentDisplay(AControl);
    Segment.Text:=Attr(ANode, 'text', Segment.Caption);
    Segment.DigitCount:=StrToInt(Attr(ANode, 'digitCount', '6'));
    AlignValue:=LowerCase(Attr(ANode, 'displayType', '7'));
    if (AlignValue = '7') OR (AlignValue = 'seven') then Segment.DisplayType:=gsdSeven
    else if (AlignValue = '9') OR (AlignValue = 'nine') then Segment.DisplayType:=gsdNine
    else if (AlignValue = '14') OR (AlignValue = 'fourteen') then Segment.DisplayType:=gsdFourteen
    else if (AlignValue = '16') OR (AlignValue = 'sixteen') then Segment.DisplayType:=gsdSixteen
    else raise EArgumentException.Create('Segment display type must be 7, 9, 14, or 16');
    Segment.Brightness:=StrToFloat(Attr(ANode, 'brightness', '1'));
    Segment.SegmentThickness:=StrToFloat(Attr(ANode, 'segmentThickness', '0.055'));
    Segment.DigitSpacing:=StrToFloat(Attr(ANode, 'digitSpacing', '0.12'));
    Segment.Slant:=StrToFloat(Attr(ANode, 'slant', '0.07'));
    Segment.ShowInactive:=AttrBool(ANode, 'showInactive', True);
    Segment.LampTest:=AttrBool(ANode, 'lampTest', False);
  end;
  if AControl IS TGuiVUMeter then
  begin
    Meter:=TGuiVUMeter(AControl);
    Meter.ChannelCount:=StrToInt(Attr(ANode, 'channelCount', '2'));
    Meter.SetRange(StrToFloat(Attr(ANode, 'minDecibels', '-60')), StrToFloat(Attr(ANode, 'maxDecibels', '0')));
    Meter.SetThresholds(StrToFloat(Attr(ANode, 'warningDecibels', FloatToStr(Meter.WarningDecibels))),
      StrToFloat(Attr(ANode, 'criticalDecibels', FloatToStr(Meter.CriticalDecibels))));
    Meter.ReleaseRate:=StrToFloat(Attr(ANode, 'releaseRate', '24'));
    Meter.PeakDecayRate:=StrToFloat(Attr(ANode, 'peakDecayRate', '18'));
    DelayValue:=StrToInt64(Attr(ANode, 'peakHoldTime', '1000'));
    if (DelayValue < 0) OR (DelayValue > High(Cardinal)) then raise EArgumentException.Create('Invalid VU peak hold time');
    Meter.PeakHoldTime:=Cardinal(DelayValue);
    Meter.SegmentCount:=StrToInt(Attr(ANode, 'segmentCount', '60'));
    Meter.TickCount:=StrToInt(Attr(ANode, 'tickCount', '6'));
    Meter.SegmentGap:=StrToFloat(Attr(ANode, 'segmentGap', '1'));
    if ANode.HasAttribute('segmentSize') then Meter.SegmentSize:=StrToFloat(Attr(ANode, 'segmentSize', ''));
    Meter.ChannelGap:=StrToFloat(Attr(ANode, 'channelGap', '2'));
    Meter.ShowScale:=AttrBool(ANode, 'showScale', True);
    Meter.ShowPeak:=AttrBool(ANode, 'showPeak', True);
    Meter.ShowLimiter:=AttrBool(ANode, 'showLimiter', False);
    if ANode.HasAttribute('limiterDecibels') then Meter.LimiterDecibels:=StrToFloat(Attr(ANode, 'limiterDecibels', ''));
    Meter.LimiterColor:=AttrColor(ANode, 'limiterColor', Meter.LimiterColor);
    Meter.ShowClip:=AttrBool(ANode, 'showClip', True);
    Meter.ShowClipBorder:=AttrBool(ANode, 'showClipBorder', False);
    if ANode.HasAttribute('clipBorderStyle') then
    begin
      AlignValue:=LowerCase(Trim(Attr(ANode, 'clipBorderStyle', '')));
      if AlignValue = 'none' then Meter.ClipBorderStyle:=vcbsNone
      else if AlignValue = 'rectangle' then Meter.ClipBorderStyle:=vcbsRectangle
      else if AlignValue = 'rounded' then Meter.ClipBorderStyle:=vcbsRounded
      else raise EArgumentException.Create('Invalid VU clip border style');
    end;
    if ANode.HasAttribute('channelWidth') then Meter.ChannelWidth:=StrToFloat(Attr(ANode, 'channelWidth', ''));
    if ANode.HasAttribute('channelBorderWidth') then Meter.ChannelBorderWidth:=StrToFloat(Attr(ANode, 'channelBorderWidth', ''));
    if ANode.HasAttribute('peakThickness') then Meter.PeakThickness:=StrToFloat(Attr(ANode, 'peakThickness', ''));
    if ANode.HasAttribute('clipSize') then Meter.ClipSize:=StrToFloat(Attr(ANode, 'clipSize', ''));
    if ANode.HasAttribute('clipGap') then Meter.ClipGap:=StrToFloat(Attr(ANode, 'clipGap', ''));
    if ANode.HasAttribute('clipBorderWidth') then Meter.ClipBorderWidth:=StrToFloat(Attr(ANode, 'clipBorderWidth', ''));
    if ANode.HasAttribute('clipCornerRadius') then Meter.ClipCornerRadius:=StrToFloat(Attr(ANode, 'clipCornerRadius', ''));
    Meter.LowColor:=AttrColor(ANode, 'lowColor', Meter.LowColor);
    Meter.WarningColor:=AttrColor(ANode, 'warningColor', Meter.WarningColor);
    Meter.CriticalColor:=AttrColor(ANode, 'criticalColor', Meter.CriticalColor);
    Meter.PeakColor:=AttrColor(ANode, 'peakColor', Meter.PeakColor);
    Meter.TrackColor:=AttrColor(ANode, 'trackColor', Meter.TrackColor);
    Meter.ChannelBorderColor:=AttrColor(ANode, 'channelBorderColor', Meter.ChannelBorderColor);
    Meter.UnlitColor:=AttrColor(ANode, 'unlitColor', Meter.UnlitColor);
    Meter.LowStartColor:=AttrColor(ANode, 'lowStartColor', Meter.LowStartColor);
    Meter.SegmentGapColor:=AttrColor(ANode, 'segmentGapColor', Meter.SegmentGapColor);
    Meter.ChannelEdgeColor:=AttrColor(ANode, 'channelEdgeColor', Meter.ChannelEdgeColor);
    Meter.ClipColor:=AttrColor(ANode, 'clipColor', Meter.ClipColor);
    Meter.ClipOffColor:=AttrColor(ANode, 'clipOffColor', Meter.ClipOffColor);
    Meter.ClipBorderColor:=AttrColor(ANode, 'clipBorderColor', Meter.ClipBorderColor);
    Meter.ScaleColor:=AttrColor(ANode, 'scaleColor', Meter.ScaleColor);
    Meter.TickColor:=AttrColor(ANode, 'tickColor', Meter.TickColor);
    AlignValue:=LowerCase(Attr(ANode, 'orientation', 'vertical'));
    if AlignValue = 'vertical' then Meter.Orientation:=goVertical
    else if AlignValue = 'horizontal' then Meter.Orientation:=goHorizontal
    else raise EArgumentException.Create('Invalid VU orientation');
    for I:=0 to Meter.ChannelCount - 1 do
    begin
      Suffix:=IntToStr(I);
      if ANode.HasAttribute('channelWidth' + Suffix) then
        Meter.ChannelWidths[I]:=StrToFloat(Attr(ANode, 'channelWidth' + Suffix, ''));
      ChannelColors:=Meter.ChannelColors[I];
      ChannelColors.LowColor:=AttrColor(ANode, 'lowColor' + Suffix, ChannelColors.LowColor);
      ChannelColors.WarningColor:=AttrColor(ANode, 'warningColor' + Suffix, ChannelColors.WarningColor);
      ChannelColors.CriticalColor:=AttrColor(ANode, 'criticalColor' + Suffix, ChannelColors.CriticalColor);
      ChannelColors.PeakColor:=AttrColor(ANode, 'peakColor' + Suffix, ChannelColors.PeakColor);
      ChannelColors.ClipColor:=AttrColor(ANode, 'clipColor' + Suffix, ChannelColors.ClipColor);
      Meter.ChannelColors[I]:=ChannelColors;
      Meter.Levels[I]:=StrToFloat(Attr(ANode, 'level' + Suffix, Attr(ANode, 'level', FloatToStr(Meter.MinDecibels))));
    end;
  end;
  if AControl IS TGuiDataDisplay then
  begin
    DelayValue:=StrToInt64(Attr(ANode, 'transitionMs', '0'));
    if (DelayValue < 0) OR (DelayValue > High(Cardinal)) then raise EArgumentException.Create('Invalid transition duration');
    TGuiDataDisplay(AControl).TransitionMs:=Cardinal(DelayValue);
    TGuiDataDisplay(AControl).ShowDataHints:=AttrBool(ANode, 'showDataHints', False);
    TGuiDataDisplay(AControl).ValueSuffix:=Attr(ANode, 'valueSuffix', TGuiDataDisplay(AControl).ValueSuffix);
  end;
  if AControl IS TGuiProgressBar then
  begin
    TGuiProgressBar(AControl).MinValue:=StrToFloat(Attr(ANode,'minValue','0'));
    TGuiProgressBar(AControl).MaxValue:=StrToFloat(Attr(ANode,'maxValue','100'));
    TGuiProgressBar(AControl).Value:=StrToFloat(Attr(ANode,'value','0'));
    TGuiProgressBar(AControl).ShowText:=AttrBool(ANode,'showText',False);
    AlignValue:=LowerCase(Attr(ANode,'orientation','horizontal'));
    if AlignValue='horizontal' then TGuiProgressBar(AControl).Orientation:=goHorizontal
    else if AlignValue='vertical' then TGuiProgressBar(AControl).Orientation:=goVertical
    else raise EArgumentException.Create('Invalid progress orientation');
    TGuiProgressBar(AControl).Reverse:=AttrBool(ANode,'reverse',False);
    TGuiProgressBar(AControl).SegmentCount:=StrToInt(Attr(ANode,'segmentCount','0'));
    TGuiProgressBar(AControl).SegmentGap:=StrToFloat(Attr(ANode,'segmentGap','3'));
    TGuiProgressBar(AControl).ShowTicks:=AttrBool(ANode,'showTicks',False);
    TGuiProgressBar(AControl).TickCount:=StrToInt(Attr(ANode,'tickCount','0'));
    TGuiProgressBar(AControl).ShowThreshold:=AttrBool(ANode,'showThreshold',False);
    TGuiProgressBar(AControl).ThresholdValue:=StrToFloat(Attr(ANode,'thresholdValue','0'));
    TGuiProgressBar(AControl).Marquee:=AttrBool(ANode,'marquee',False);
    DelayValue:=StrToInt64(Attr(ANode,'marqueeInterval','1500'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid marquee interval');
    TGuiProgressBar(AControl).MarqueeInterval:=Cardinal(DelayValue);
  end;
  if AControl IS TGuiPageIndicator then
  begin
    TGuiPageIndicator(AControl).Count:=StrToInt(Attr(ANode,'count','0'));
    TGuiPageIndicator(AControl).SelectedIndex:=StrToInt(Attr(ANode,'selectedIndex','0'));
    TGuiPageIndicator(AControl).Interactive:=AttrBool(ANode,'interactive',False);
    TGuiPageIndicator(AControl).DotSize:=StrToFloat(Attr(ANode,'dotSize','10'));
    TGuiPageIndicator(AControl).Spacing:=StrToFloat(Attr(ANode,'spacing','8'));
    TGuiPageIndicator(AControl).MaxVisibleDots:=StrToInt(Attr(ANode,'maxVisibleDots','9'));
  end;
  if AControl IS TGuiCheckBox then
  begin
    TGuiCheckBox(AControl).AllowGrayed:=AttrBool(ANode,'allowGrayed',False);
    TGuiCheckBox(AControl).Checked:=AttrBool(ANode,'checked',False);
    AlignValue:=LowerCase(Attr(ANode,'state',''));
    if AlignValue='grayed' then TGuiCheckBox(AControl).State:=gcbGrayed
    else if AlignValue='checked' then TGuiCheckBox(AControl).State:=gcbChecked
    else if AlignValue='unchecked' then TGuiCheckBox(AControl).State:=gcbUnchecked
    else if AlignValue<>'' then raise EArgumentException.Create('Invalid checkbox state: '+AlignValue);
  end;
  if AControl IS TGuiToggleSwitch then
    TGuiToggleSwitch(AControl).Checked:=AttrBool(ANode,'checked',False);
  if AControl IS TGuiActivityIndicator then
  begin
    TGuiActivityIndicator(AControl).Animate:=AttrBool(ANode,'animate',True);
    DelayValue:=StrToInt64(Attr(ANode,'frameInterval','80'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then
      raise EArgumentException.Create('Invalid activity frame interval');
    TGuiActivityIndicator(AControl).FrameInterval:=Cardinal(DelayValue);
  end;
  if AControl IS TGuiMarkdown then
  begin
    if ANode.HasAttribute('mode') then
      TGuiMarkdown(AControl).Mode:=TGuiMarkdownMode(GuiXmlChoice(TypeInfo(TGuiMarkdownMode), Attr(ANode, 'mode', 'text')))
    else if NOT AttrBool(ANode, 'readOnly', True) then TGuiMarkdown(AControl).Mode:=gmmVisual;
    CaptionValue:=Attr(ANode, 'text', Attr(ANode, 'caption', ANode.Text));
  end;
  if AControl IS TGuiEdit then
  begin
    if NOT (AControl IS TGuiSpinEdit) AND NOT (AControl IS TGuiComboBox) AND
      NOT (AControl IS TGuiColorPicker) AND NOT (AControl IS TGuiNumericEdit) AND NOT (AControl IS TGuiDatePicker) then
      TGuiEdit(AControl).Text:=CaptionValue;
    TGuiEdit(AControl).UseDefaultPopup:=AttrBool(ANode, 'useDefaultPopup', TGuiEdit(AControl).UseDefaultPopup);
    TGuiEdit(AControl).CaretBlink:=AttrBool(ANode, 'caretBlink', True);
    TGuiEdit(AControl).ReadOnly:=AttrBool(ANode, 'readOnly', TGuiEdit(AControl).ReadOnly);
    TGuiEdit(AControl).Placeholder:=Attr(ANode, 'placeholder', TGuiEdit(AControl).Placeholder);
  end;
  if (AControl IS TGuiCalendar) OR (AControl IS TGuiDatePicker) then
  begin
    if AControl IS TGuiDatePicker then Cal:=TGuiDatePicker(AControl).Calendar else Cal:=TGuiCalendar(AControl);
    Cal.RangeMode:=AttrBool(ANode, 'range', False);
    Cal.SetLimits(ParseDate(Attr(ANode, 'minDate', '0001-01-01')), ParseDate(Attr(ANode, 'maxDate', '9999-12-31')));
    StartDate:=Cal.SelectedDate;
    if ANode.HasAttribute('date') then StartDate:=ParseDate(Attr(ANode, 'date', ''));
    LastDate:=StartDate;
    if ANode.HasAttribute('endDate') then LastDate:=ParseDate(Attr(ANode, 'endDate', ''));
    if NOT Cal.TrySelect(StartDate, LastDate) then raise EArgumentException.Create('Invalid date selection');
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode, 'disabledDates', ''));
      for I:=0 to RowValues.Count - 1 do Cal.DisableDate(ParseDate(RowValues[I]));
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiTimePicker then
    if NOT TGuiTimePicker(AControl).TrySetTime(Attr(ANode, 'time', '00:00:00')) then raise EArgumentException.Create('Invalid time');
  if AControl IS TGuiFontPicker then
  begin
    Picker:=TGuiFontPicker(AControl);
    Picker.PreviewText:=Attr(ANode, 'preview', Picker.PreviewText);
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode, 'families', Attr(ANode, 'family', 'body')));
      for I:=0 to RowValues.Count - 1 do Picker.AddFamily(RowValues[I]);
      Picker.SelectFont(Attr(ANode, 'family', Picker.Family), StrToInt(Attr(ANode, 'size', '18')),
        AttrBool(ANode, 'bold', False), AttrBool(ANode, 'italic', False));
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiCodeEditor then
  begin
    TGuiCodeEditor(AControl).IndentSize:=StrToInt(Attr(ANode, 'indentSize', '2'));
    for Token:=Low(TGuiCodeToken) to High(TGuiCodeToken) do
      TGuiCodeEditor(AControl).TokenColors[Token]:=AttrColor(ANode, LowerCase(Copy(GetEnumName(TypeInfo(TGuiCodeToken), Ord(Token)), 4, MaxInt)) +
        'Color', TGuiCodeEditor(AControl).TokenColors[Token]);
  end;
  if AControl IS TGuiXYPad then
  begin
    TGuiXYPad(AControl).GridDivisions:=StrToInt(Attr(ANode, 'gridDivisions', '8'));
    TGuiXYPad(AControl).SnapEnabled:=AttrBool(ANode, 'snap', False);
    TGuiXYPad(AControl).Value:=GuiPoint(DecimalValue(Attr(ANode, 'valueX', '0.5')), DecimalValue(Attr(ANode, 'valueY', '0.5')));
  end;
  if AControl IS TGuiPanControl then
  begin
    TGuiPanControl(AControl).CenterDetent:=DecimalValue(Attr(ANode, 'centerDetent', '0.045'));
    TGuiPanControl(AControl).Value:=DecimalValue(Attr(ANode, 'value', '0'));
  end;
  if AControl IS TGuiColorWheel then
    TGuiColorWheel(AControl).SelectedColor:=AttrColor(ANode, 'selectedColor', TGuiColorWheel(AControl).SelectedColor);
  if AControl IS TGuiKeyframeEditor then
  begin
    TGuiKeyframeEditor(AControl).Duration:=StrToInt64(Attr(ANode, 'duration', '10000'));
    TGuiKeyframeEditor(AControl).SnapInterval:=StrToInt64(Attr(ANode, 'snapInterval', '100'));
    TGuiKeyframeEditor(AControl).PlayheadTime:=StrToInt64(Attr(ANode, 'playhead', '0'));
    TGuiKeyframeEditor(AControl).ShowCurve:=AttrBool(ANode, 'showCurve', True);
  end;
  if AControl IS TGuiWaveform then
  begin
    TGuiWaveform(AControl).SetSamples([], StrToInt(Attr(ANode, 'sampleRate', '48000')));
  end;
  if AControl IS TGuiGameChoices then
  begin
    TGuiGameChoices(AControl).Items.Text:=GuiXmlListText(Attr(ANode, 'items', ''));
    if ANode.HasAttribute('selectedIndex') then
      TGuiGameChoices(AControl).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '0'));
  end;
  if AControl IS TGuiInventoryGrid then
  begin
    TGuiInventoryGrid(AControl).Columns:=StrToInt(Attr(ANode, 'columns', '4'));
    TGuiInventoryGrid(AControl).SlotCount:=StrToInt(Attr(ANode, 'slotCount', '8'));
    TGuiInventoryGrid(AControl).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '0'));
  end;
  if AControl IS TGuiVirtualJoystick then
  begin
    TGuiVirtualJoystick(AControl).DPad:=AttrBool(ANode, 'dpad', False);
    TGuiVirtualJoystick(AControl).DeadZone:=DecimalValue(Attr(ANode, 'deadZone', '0.15'));
  end;
  if AControl IS TGuiHotkeyEdit then
  begin
    TGuiHotkeyEdit(AControl).AllowDeviceButtons:=AttrBool(ANode, 'allowDeviceButtons', False);
    Modifiers:=[];
    if AttrBool(ANode, 'ctrl', False) then Include(Modifiers, gemCtrl);
    if AttrBool(ANode, 'shift', False) then Include(Modifiers, gemShift);
    if AttrBool(ANode, 'alt', False) then Include(Modifiers, gemAlt);
    I:=StrToInt(Attr(ANode, 'key', '0'));
    if ANode.HasAttribute('shortcut') AND NOT GuiXmlParseShortcut(Attr(ANode, 'shortcut', ''), I, Modifiers) then
      raise EArgumentException.Create('Unknown shortcut');
    TGuiHotkeyEdit(AControl).SetShortcut(I, Modifiers);
  end;
  if AControl IS TGuiTagEdit then
  begin
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode, 'tags', ''));
      TGuiTagEdit(AControl).DefaultColor:=AttrColor(ANode, 'tagColor', TGuiTagEdit(AControl).DefaultColor);
      for I:=0 to RowValues.Count - 1 do TGuiTagEdit(AControl).AddTag(RowValues[I]);
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiBreadcrumb then
    TGuiBreadcrumb(AControl).Items.Text:=GuiXmlListText(Attr(ANode, 'items', ''));
  if AControl IS TGuiFileBrowser then
  begin
    AlignValue:=LowerCase(Attr(ANode, 'view', 'details'));
    if AlignValue = 'thumbnails' then TGuiFileBrowser(AControl).View:=gfvThumbnails
    else if AlignValue <> 'details' then raise EArgumentException.Create('Unknown file view');
    if ANode.HasAttribute('directory') then TGuiFileBrowser(AControl).Directory:=Attr(ANode, 'directory', '');
  end;
  if AControl IS TGuiNotificationCenter then
  begin
    DelayValue:=StrToInt64(Attr(ANode, 'defaultTimeout', '4000'));
    if (DelayValue < 0) OR (DelayValue > High(Cardinal)) then raise EArgumentException.Create('Invalid notification timeout');
    TGuiNotificationCenter(AControl).DefaultTimeout:=Cardinal(DelayValue);
  end;
  if AControl IS TGuiTimecodeEdit then
  begin
    Timecode:=TGuiTimecodeEdit(AControl);
    Timecode.SetFrameRate(StrToInt(Attr(ANode, 'numerator', '25')), StrToInt(Attr(ANode, 'denominator', '1')), AttrBool(ANode, 'dropFrame', False));
    if ANode.HasAttribute('timecode') then
    begin
      if NOT Timecode.TrySetTimecode(Attr(ANode, 'timecode', '')) then raise EArgumentException.Create('Invalid timecode');
    end
    else Timecode.FrameNumber:=StrToInt64(Attr(ANode, 'frame', '0'));
  end;
  if AControl IS TGuiCurveEditor then
  begin
    TGuiCurveEditor(AControl).GridDivisions:=StrToInt(Attr(ANode, 'gridDivisions', '10'));
    TGuiCurveEditor(AControl).SnapEnabled:=AttrBool(ANode, 'snapEnabled', False);
    TGuiCurveEditor(AControl).ShowPreview:=AttrBool(ANode, 'showPreview', False);
    NumberFormat:=FormatSettings;
    NumberFormat.DecimalSeparator:='.';
    NumberFormat.ThousandSeparator:=#0;
    TGuiCurveEditor(AControl).PreviewTime:=SysUtils.StrToFloat(Attr(ANode, 'previewTime', '0'), NumberFormat);
  end;
  if AControl IS TGuiNodeEditor then
  begin
    TGuiNodeEditor(AControl).GridSize:=StrToInt(Attr(ANode, 'gridSize', '24'));
    TGuiNodeEditor(AControl).ShowGrid:=AttrBool(ANode, 'showGrid', True);
  end;
  if AControl IS TGuiEmojiPicker then
  begin
    Emoji:=TGuiEmojiPicker(AControl);
    Emoji.EmojiFontName:=Attr(ANode, 'emojiFont', '');
    Emoji.RecentLimit:=StrToInt(Attr(ANode, 'recentLimit', IntToStr(Emoji.RecentLimit)));
    AlignValue:=LowerCase(Attr(ANode, 'category', 'smileys'));
    if AlignValue = 'smileys' then Category:=gecSmileys
    else if AlignValue = 'people' then Category:=gecPeople
    else if AlignValue = 'nature' then Category:=gecNature
    else if AlignValue = 'food' then Category:=gecFood
    else if AlignValue = 'travel' then Category:=gecTravel
    else if AlignValue = 'activities' then Category:=gecActivities
    else if AlignValue = 'objects' then Category:=gecObjects
    else if AlignValue = 'symbols' then Category:=gecSymbols
    else if AlignValue = 'flags' then Category:=gecFlags
    else if AlignValue = 'favourites' then Category:=gecFavourites
    else if AlignValue = 'recent' then Category:=gecRecent
    else raise EArgumentException.Create('Unknown emoji category');
    Emoji.Category:=Category;
    Emoji.Search.Text:=Attr(ANode, 'query', '');
  end;
  if AControl IS TGuiSearchEdit then
  begin
    Search:=TGuiSearchEdit(AControl);
    DelayValue:=StrToInt64(Attr(ANode, 'searchDelay', IntToStr(Search.SearchDelay)));
    if (DelayValue < 0) OR (DelayValue > High(Cardinal)) then raise EArgumentException.Create('Invalid search delay');
    Search.SearchDelay:=Cardinal(DelayValue);
    Search.DropDownCount:=StrToInt(Attr(ANode, 'dropDownCount', IntToStr(Search.DropDownCount)));
    Search.Suggestions.Text:=GuiXmlListText(Attr(ANode, 'suggestions', ''));
  end;
  if AControl IS TGuiButton then
  begin
    TGuiButton(AControl).AutoRepeat:=AttrBool(ANode,'autoRepeat',False);
    DelayValue:=StrToInt64(Attr(ANode,'repeatDelay','300'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid button repeat delay');
    TGuiButton(AControl).RepeatDelay:=Cardinal(DelayValue);
    DelayValue:=StrToInt64(Attr(ANode,'repeatInterval','100'));
    if (DelayValue<=0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid button repeat interval');
    TGuiButton(AControl).RepeatInterval:=Cardinal(DelayValue);
    DelayValue:=StrToInt64(Attr(ANode,'pressAndHoldInterval','800'));
    if (DelayValue<=0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid button hold interval');
    TGuiButton(AControl).PressAndHoldInterval:=Cardinal(DelayValue);
  end;
  if AControl IS TGuiRichToolTip then
  begin
    TGuiRichToolTip(AControl).Shortcut:=Attr(ANode, 'shortcut', '');
    TGuiRichToolTip(AControl).TitleFont:=Attr(ANode, 'titleFont', '');
    TGuiRichToolTip(AControl).PreferredWidth:=AttrFloat(ANode, 'preferredWidth', 300);
  end;
  if AControl IS TGuiStatusIndicator then
  begin
    if SameText(Attr(ANode, 'state', ''), 'ready') then TGuiStatusIndicator(AControl).State:=gisReady
    else if SameText(Attr(ANode, 'state', ''), 'busy') then TGuiStatusIndicator(AControl).State:=gisBusy
    else if SameText(Attr(ANode, 'state', ''), 'warning') then TGuiStatusIndicator(AControl).State:=gisWarning
    else if SameText(Attr(ANode, 'state', ''), 'error') then TGuiStatusIndicator(AControl).State:=gisError
    else if NOT SameText(Attr(ANode, 'state', 'offline'), 'offline') then raise EArgumentException.Create('Unknown indicator state');
    TGuiStatusIndicator(AControl).Compact:=AttrBool(ANode, 'compact', False);
    TGuiStatusIndicator(AControl).Accent:=AttrColor(ANode, 'accent', GuiColor(0, 0, 0, 0));
  end;
  if AControl IS TGuiTextureViewer then
  begin
    TGuiTextureViewer(AControl).ShowGrid:=AttrBool(ANode, 'showGrid', True);
    if SameText(Attr(ANode, 'channel', ''), 'red') then TGuiTextureViewer(AControl).Channel:=gtcRed
    else if SameText(Attr(ANode, 'channel', ''), 'green') then TGuiTextureViewer(AControl).Channel:=gtcGreen
    else if SameText(Attr(ANode, 'channel', ''), 'blue') then TGuiTextureViewer(AControl).Channel:=gtcBlue
    else if SameText(Attr(ANode, 'channel', ''), 'alpha') then TGuiTextureViewer(AControl).Channel:=gtcAlpha
    else if NOT SameText(Attr(ANode, 'channel', 'rgba'), 'rgba') then raise EArgumentException.Create('Unknown texture channel');
  end;
  if AControl IS TGuiConsole then
  begin
    TGuiConsole(AControl).Commands.Text:=GuiXmlListText(Attr(ANode, 'commands', ''));
    TGuiConsole(AControl).HistoryLimit:=StrToInt(Attr(ANode, 'historyLimit', '100'));
    TGuiConsole(AControl).Input.Placeholder:=Attr(ANode, 'placeholder', TGuiConsole(AControl).Input.Placeholder);
  end;
  if AControl IS TGuiLogView then
  begin
    TGuiLogView(AControl).Capacity:=StrToInt(Attr(ANode, 'capacity', '4096'));
    TGuiLogView(AControl).Paused:=AttrBool(ANode, 'paused', False);
    TGuiLogView(AControl).Filter:=Attr(ANode, 'filter', '');
  end;
  if AControl IS TGuiDialGauge then
  begin
    TGuiDialGauge(AControl).RingWidth:=DecimalValue(Attr(ANode, 'ringWidth', '0'));
    if ANode.HasAttribute('value') then TGuiDialGauge(AControl).Value:=DecimalValue(Attr(ANode, 'value', '0'));
  end;
  if AControl IS TGuiMeterBank then
  begin
    TGuiMeterBank(AControl).Segments:=StrToInt(Attr(ANode, 'segments', '24'));
    TGuiMeterBank(AControl).ShowValues:=AttrBool(ANode, 'showValues', True);
    TGuiMeterBank(AControl).FillColor:=AttrColor(ANode, 'fillColor', Default(TGuiColor));
    TGuiMeterBank(AControl).TrackColor:=AttrColor(ANode, 'trackColor', Default(TGuiColor));
    Points:=Attr(ANode, 'values', '').Split([','], TStringSplitOptions.ExcludeEmpty);
    SetLength(Samples, Length(Points));
    for I:=0 to High(Points) do Samples[I]:=DecimalValue(Trim(Points[I]));
    TGuiMeterBank(AControl).SetValues(Samples);
  end;
  if AControl IS TGuiPlot then
  begin
    Plot:=TGuiPlot(AControl);
    DelayValue:=StrToInt64(Attr(ANode, 'sampleIntervalSeconds', '0'));
    if (DelayValue < 0) OR (DelayValue > High(Cardinal)) then raise EArgumentException.Create('Invalid sample interval');
    Plot.SampleIntervalSeconds:=Cardinal(DelayValue);
    Plot.Compact:=AttrBool(ANode, 'compact', Plot.Compact);
    Plot.GridRows:=StrToInt(Attr(ANode, 'gridRows', IntToStr(Plot.GridRows)));
    Plot.GridColumns:=StrToInt(Attr(ANode, 'gridColumns', '0'));
    Plot.ShowEndpoint:=AttrBool(ANode, 'showEndpoint', True);
    if ANode.HasAttribute('samples') then
    begin
      Points:=Attr(ANode, 'samples', '').Split([','], TStringSplitOptions.ExcludeEmpty);
      SetLength(Samples, Length(Points));
      for I:=0 to High(Points) do Samples[I]:=DecimalValue(Trim(Points[I]));
      Plot.SetSamples(Samples);
      Plot.SetSeriesStyle(0, StrToInt(Attr(ANode, 'fillAlpha', '0')), AttrBool(ANode, 'dashed', False),
        DecimalValue(Attr(ANode, 'lineWidth', '1.6')));
    end;
    Plot.History:=StrToInt(Attr(ANode, 'history', IntToStr(Plot.History)));
    if ANode.HasAttribute('minValue') OR ANode.HasAttribute('maxValue') then
      Plot.SetRange(DecimalValue(Attr(ANode, 'minValue', '0')), DecimalValue(Attr(ANode, 'maxValue', '1')));
  end;
  if AControl IS TGuiVectorEdit then
  begin
    Vector:=TGuiVectorEdit(AControl);
    Vector.Dimensions:=StrToInt(Attr(ANode, 'dimensions', '2'));
    { x and y also position the control. valueX and valueY set the numbers alone. }
    for I:=0 to Vector.Dimensions - 1 do
      Vector[I]:=DecimalValue(Attr(ANode, 'value' + Copy('XYZW', I + 1, 1), Attr(ANode, Copy('xyzw', I + 1, 1), '0')));
  end;
  if AControl IS TGuiTransformEdit then
  begin
    Transform:=TGuiTransformEdit(AControl);
    Transform.Translation.SetValues([DecimalValue(Attr(ANode, 'translateX', '0')), DecimalValue(Attr(ANode, 'translateY', '0'))]);
    Transform.Rotation.Value:=DecimalValue(Attr(ANode, 'rotation', '0'));
    Transform.Scale.SetValues([DecimalValue(Attr(ANode, 'scaleX', '1')), DecimalValue(Attr(ANode, 'scaleY', '1'))]);
    Transform.LinkedScale:=AttrBool(ANode, 'linkedScale', True);
  end;
  if AControl IS TGuiNumericEdit then
  begin
    Numeric:=TGuiNumericEdit(AControl);
    NumberFormat:=FormatSettings;
    NumberFormat.DecimalSeparator:='.';
    NumberFormat.ThousandSeparator:=#0;
    if Numeric IS TGuiAngleEdit then TGuiAngleEdit(Numeric).Wrap:=AttrBool(ANode, 'wrap', True);
    Numeric.SetRange(SysUtils.StrToFloat(Attr(ANode, 'minValue', '0'), NumberFormat),
      SysUtils.StrToFloat(Attr(ANode, 'maxValue', FloatToStr(Numeric.MaxValue, NumberFormat)), NumberFormat));
    Numeric.Decimals:=StrToInt(Attr(ANode, 'decimals', '2'));
    Numeric.Increment:=SysUtils.StrToFloat(Attr(ANode, 'increment', '1'), NumberFormat);
    Numeric.Suffix:=Attr(ANode, 'suffix', Numeric.Suffix);
    Numeric.DefaultValue:=SysUtils.StrToFloat(Attr(ANode, 'defaultValue', '0'), NumberFormat);
    Numeric.Value:=SysUtils.StrToFloat(Attr(ANode, 'value', '0'), NumberFormat);
  end;
  if AControl IS TGuiSpinEdit then
  begin
    TGuiSpinEdit(AControl).MinValue:=StrToInt(Attr(ANode,'minValue','0'));
    TGuiSpinEdit(AControl).MaxValue:=StrToInt(Attr(ANode,'maxValue','100'));
    TGuiSpinEdit(AControl).Increment:=StrToInt(Attr(ANode,'increment','1'));
    TGuiSpinEdit(AControl).Wrap:=AttrBool(ANode,'wrap',False);
    TGuiSpinEdit(AControl).Value:=StrToInt(Attr(ANode,'value','0'));
    TGuiSpinEdit(AControl).Editable:=AttrBool(ANode,'editable',NOT TGuiSpinEdit(AControl).ReadOnly);
    TGuiSpinEdit(AControl).Live:=AttrBool(ANode,'live',False);
    TGuiSpinEdit(AControl).AutoRepeat:=AttrBool(ANode,'autoRepeat',True);
    DelayValue:=StrToInt64(Attr(ANode,'repeatDelay','400'));
    if (DelayValue<0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid spin repeat delay');
    TGuiSpinEdit(AControl).RepeatDelay:=Cardinal(DelayValue);
    DelayValue:=StrToInt64(Attr(ANode,'repeatInterval','75'));
    if (DelayValue<=0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid spin repeat interval');
    TGuiSpinEdit(AControl).RepeatInterval:=Cardinal(DelayValue);
  end;
  if (AControl IS TGuiListBox) AND NOT (AControl IS TGuiCheckListBox) AND NOT (AControl IS TGuiRadioGroup) then
  begin
    if ANode.HasAttribute('itemHeight') then TGuiListBox(AControl).ItemHeight:=StrToFloat(Attr(ANode, 'itemHeight', ''));
    TGuiListBox(AControl).Items.Text:=GuiXmlListText(Attr(ANode, 'items', ''));
    TGuiListBox(AControl).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '-1'));
  end;
  if AControl IS TGuiDropDownButton then
  begin
    TGuiDropDownButton(AControl).SeparatorText:=Attr(ANode, 'separatorText', '');
    TGuiDropDownButton(AControl).Items.Text:=GuiXmlListText(Attr(ANode, 'items', ''));
    TGuiDropDownButton(AControl).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '-1'));
  end;
  if AControl IS TGuiCaptionList then
    TGuiCaptionList(AControl).Editable:=AttrBool(ANode, 'editable', False);
  if AControl IS TGuiListBox then
  begin
    TGuiListBox(AControl).ReorderEnabled:=AttrBool(ANode, 'reorderEnabled', False);
    TGuiListBox(AControl).ShowReorderConnector:=AttrBool(ANode, 'showReorderConnector', False);
  end;
  if AControl IS TGuiComboBox then
  begin
    TGuiComboBox(AControl).ShowSelectedIcon:=AttrBool(ANode, 'showSelectedIcon', True);
    TGuiComboBox(AControl).ColumnSeparator:=Attr(ANode, 'columnSeparator', #9);
    LoadComboColumns(TGuiComboBox(AControl), Attr(ANode, 'columns', ''));
    TGuiComboBox(AControl).SeparatorText:=Attr(ANode, 'separatorText', '');
    TGuiComboBox(AControl).Items.Text:=GuiXmlListText(Attr(ANode,'items',''));
    if ANode.HasAttribute('itemHeight') then TGuiComboBox(AControl).ItemHeight:=StrToFloat(Attr(ANode, 'itemHeight', ''));
    if ANode.HasAttribute('dropDownWidth') then TGuiComboBox(AControl).DropDownWidth:=StrToFloat(Attr(ANode, 'dropDownWidth', ''));
    TGuiComboBox(AControl).ActionCaption:=Attr(ANode, 'actionCaption', '');
    TGuiComboBox(AControl).DropDownCount:=StrToInt(Attr(ANode,'dropDownCount',IntToStr(TGuiComboBox(AControl).DropDownCount)));
    TGuiComboBox(AControl).SelectedIndex:=StrToInt(Attr(ANode,'selectedIndex','0'));
    TGuiComboBox(AControl).Editable:=AttrBool(ANode,'editable',NOT TGuiComboBox(AControl).ReadOnly);
    TGuiComboBox(AControl).Text:=Attr(ANode,'text',TGuiComboBox(AControl).Text);
    TGuiComboBox(AControl).AutoComplete:=AttrBool(ANode,'autoComplete',False);
    TGuiComboBox(AControl).SearchCaseSensitive:=AttrBool(ANode,'searchCaseSensitive',False);
    TGuiComboBox(AControl).TypeAhead:=AttrBool(ANode,'typeAhead',True);
    DelayValue:=StrToInt64(Attr(ANode,'typeAheadTimeout','1000'));
    if (DelayValue<=0) OR (DelayValue>High(Cardinal)) then raise EArgumentException.Create('Invalid combo type-ahead timeout');
    TGuiComboBox(AControl).TypeAheadTimeout:=Cardinal(DelayValue);
  end;

  AControl.Bounds:=GuiRect(
    AttrFloat(ANode, 'x', AControl.Bounds.Left),
    AttrFloat(ANode, 'y', AControl.Bounds.Top),
    AttrFloat(ANode, 'width', AControl.Bounds.Width),
    AttrFloat(ANode, 'height', AControl.Bounds.Height));

  if AControl IS TGuiTabControl then
  begin
    TGuiTabControl(AControl).Items.Text:=GuiXmlListText(Attr(ANode,'items',''));
    TGuiTabControl(AControl).TabHeight:=StrToFloat(Attr(ANode,'tabHeight','32'));
    AlignValue:=LowerCase(Trim(Attr(ANode,'tabPosition','top')));
    if AlignValue='top' then TGuiTabControl(AControl).TabPosition:=gtpTop
    else if AlignValue='bottom' then TGuiTabControl(AControl).TabPosition:=gtpBottom
    else raise EArgumentException.Create('Invalid tab position');
    TGuiTabControl(AControl).TabWidth:=StrToFloat(Attr(ANode,'tabWidth','0'));
    TGuiTabControl(AControl).MinTabWidth:=StrToFloat(Attr(ANode,'minTabWidth','0'));
    TGuiTabControl(AControl).AutoSizeTabs:=AttrBool(ANode,'autoSizeTabs',False);
    TGuiTabControl(AControl).DragScroll:=AttrBool(ANode,'dragScroll',True);
    TGuiTabControl(AControl).FlickEnabled:=AttrBool(ANode,'flickEnabled',True);
    TGuiTabControl(AControl).Deceleration:=StrToFloat(Attr(ANode,'deceleration','2500'));
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=GuiXmlListText(Attr(ANode,'itemWidths',''));
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiTabControl(AControl).Items.Count) then
        raise EArgumentException.Create('Tab widths must match item count');
      for I:=0 to RowValues.Count-1 do TGuiTabControl(AControl).ItemWidths[I]:=StrToFloat(RowValues[I]);
      RowValues.Text:=GuiXmlListText(Attr(ANode,'tabEnabled',''));
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiTabControl(AControl).Items.Count) then
        raise EArgumentException.Create('Tab enabled flags must match item count');
      for I:=0 to RowValues.Count-1 do
      begin
        AlignValue:=LowerCase(Trim(RowValues[I]));
        if AlignValue='false' then TGuiTabControl(AControl).TabEnabled[I]:=False
        else if AlignValue<>'true' then raise EArgumentException.Create('Invalid tab enabled flag');
      end;
    finally
      RowValues.Free;
    end;
    if ANode.HasAttribute('selectedIndex') then
      TGuiTabControl(AControl).SelectedIndex:=StrToInt(Attr(ANode,'selectedIndex','-1'));
    if ANode.HasAttribute('scrollOffset') then
      TGuiTabControl(AControl).ScrollOffset:=StrToFloat(Attr(ANode,'scrollOffset','0'));
  end;

  AControl.MinWidth:=AttrFloat(ANode, 'minWidth', AControl.MinWidth);
  AControl.MinHeight:=AttrFloat(ANode, 'minHeight', AControl.MinHeight);
  AControl.MaxWidth:=AttrFloat(ANode, 'maxWidth', AControl.MaxWidth);
  AControl.MaxHeight:=AttrFloat(ANode, 'maxHeight', AControl.MaxHeight);

  AlignValue:=LowerCase(Attr(ANode, 'align', ''));
  if AlignValue = 'top' then
    AControl.Align:=gaTop
  else
  if AlignValue = 'bottom' then
    AControl.Align:=gaBottom
  else
  if AlignValue = 'left' then
    AControl.Align:=gaLeft
  else
  if AlignValue = 'right' then
    AControl.Align:=gaRight
  else
  if AlignValue = 'client' then
    AControl.Align:=gaClient
  else
  if AlignValue = 'none' then
    AControl.Align:=gaNone;
  if AControl IS TGuiToolWindow then PlaceToolWindow(TGuiToolWindow(AControl), ANode);
end;

const
  ELEMENTS: array[0..123] of TGuiXmlLoader.TElement = (
    (FName: 'gui'; FControl: TGuiForm),
    (FName: 'root'; FControl: TGuiForm),
    (FName: 'panel'; FControl: TGuiPanel),
    (FName: 'splitter'; FControl: TGuiSplitter),
    (FName: 'frame'; FControl: TGuiFrame),
    (FName: 'transparentpanel'; FControl: TGuiTransparentPanel),
    (FName: 'image'; FControl: TGuiImage),
    (FName: 'vectoranimation'; FControl: TGuiVectorAnimation),
    (FName: 'header'; FControl: TGuiHeaderControl),
    (FName: 'icontoolbar'; FControl: TGuiIconToolBar),
    (FName: 'toolwindow'; FControl: TGuiToolWindow),
    (FName: 'propertyinspector'; FControl: TGuiPropertyInspector),
    (FName: 'scrollbox'; FControl: TGuiScrollBox),
    (FName: 'stackpanel'; FControl: TGuiStackPanel),
    (FName: 'gridpanel'; FControl: TGuiGridPanel),
    (FName: 'label'; FControl: TGuiLabel),
    (FName: 'linklabel'; FControl: TGuiLinkLabel),
    (FName: 'icon'; FControl: TGuiIcon),
    (FName: 'valuelabel'; FControl: TGuiValueLabel),
    (FName: 'notificationcenter'; FControl: TGuiNotificationCenter),
    (FName: 'timecodeedit'; FControl: TGuiTimecodeEdit),
    (FName: 'curveeditor'; FControl: TGuiCurveEditor),
    (FName: 'nodeeditor'; FControl: TGuiNodeEditor),
    (FName: 'datagrid'; FControl: TGuiDataGrid),
    (FName: 'radialmenu'; FControl: TGuiRadialMenu),
    (FName: 'inventorygrid'; FControl: TGuiInventoryGrid),
    (FName: 'carousel'; FControl: TGuiCarousel),
    (FName: 'dialoguechoices'; FControl: TGuiDialogueChoices),
    (FName: 'virtualjoystick'; FControl: TGuiVirtualJoystick),
    (FName: 'hotkeyedit'; FControl: TGuiHotkeyEdit),
    (FName: 'tagedit'; FControl: TGuiTagEdit),
    (FName: 'breadcrumb'; FControl: TGuiBreadcrumb),
    (FName: 'commandpalette'; FControl: TGuiCommandPalette),
    (FName: 'calendar'; FControl: TGuiCalendar),
    (FName: 'datepicker'; FControl: TGuiDatePicker),
    (FName: 'timepicker'; FControl: TGuiTimePicker),
    (FName: 'fontpicker'; FControl: TGuiFontPicker),
    (FName: 'codeeditor'; FControl: TGuiCodeEditor),
    (FName: 'chatbox'; FControl: TGuiChatBox),
    (FName: 'markdown'; FControl: TGuiMarkdown),
    (FName: 'richtext'; FControl: TGuiRichText),
    (FName: 'keyframeeditor'; FControl: TGuiKeyframeEditor),
    (FName: 'waveform'; FControl: TGuiWaveform),
    (FName: 'xypad'; FControl: TGuiXYPad),
    (FName: 'pancontrol'; FControl: TGuiPanControl),
    (FName: 'colorwheel'; FControl: TGuiColorWheel),
    (FName: 'gradienteditor'; FControl: TGuiGradientEditor),
    (FName: 'filebrowser'; FControl: TGuiFileBrowser),
    (FName: 'emojipicker'; FControl: TGuiEmojiPicker),
    (FName: 'searchedit'; FControl: TGuiSearchEdit),
    (FName: 'edit'; FControl: TGuiEdit),
    (FName: 'button'; FControl: TGuiButton),
    (FName: 'delaybutton'; FControl: TGuiDelayButton),
    (FName: 'roundbutton'; FControl: TGuiRoundButton),
    (FName: 'segmentedbutton'; FControl: TGuiSegmentedButton),
    (FName: 'speedbutton'; FControl: TGuiSpeedButton),
    (FName: 'tabbutton'; FControl: TGuiTabButton),
    (FName: 'togglebutton'; FControl: TGuiToggleButton),
    (FName: 'toggleswitch'; FControl: TGuiToggleSwitch),
    (FName: 'activityindicator'; FControl: TGuiActivityIndicator),
    (FName: 'busyindicator'; FControl: TGuiActivityIndicator),
    (FName: 'checkbox'; FControl: TGuiCheckBox),
    (FName: 'radiobutton'; FControl: TGuiRadioButton),
    (FName: 'expander'; FControl: TGuiExpander),
    (FName: 'groupbox'; FControl: TGuiGroupBox),
    (FName: 'thumbnaillist'; FControl: TGuiThumbnailList),
    (FName: 'imagelistbox'; FControl: TGuiImageListBox),
    (FName: 'listbox'; FControl: TGuiListBox),
    (FName: 'colorpicker'; FControl: TGuiColorPicker),
    (FName: 'wheelpicker'; FControl: TGuiWheelPicker),
    (FName: 'checklistbox'; FControl: TGuiCheckListBox),
    (FName: 'switchlistbox'; FControl: TGuiSwitchListBox),
    (FName: 'radiogroup'; FControl: TGuiRadioGroup),
    (FName: 'memo'; FControl: TGuiMemo),
    (FName: 'treeview'; FControl: TGuiTreeView),
    (FName: 'listview'; FControl: TGuiListView),
    (FName: 'itemtemplate'; FControl: TGuiItemTemplate),
    (FName: 'slider'; FControl: TGuiSlider),
    (FName: 'rangeslider'; FControl: TGuiRangeSlider),
    (FName: 'knob'; FControl: TGuiKnob),
    (FName: 'scrollbar'; FControl: TGuiScrollBar),
    (FName: 'progressbar'; FControl: TGuiProgressBar),
    (FName: 'dialgauge'; FControl: TGuiDialGauge),
    (FName: 'designer'; FControl: TGuiDesignerSurface),
    (FName: 'timeline'; FControl: TGuiTimeline),
    (FName: 'ledmatrix'; FControl: TGuiLEDMatrix),
    (FName: 'segmentdisplay'; FControl: TGuiSegmentDisplay),
    (FName: 'vumeter'; FControl: TGuiVUMeter),
    (FName: 'scope'; FControl: TGuiScope),
    (FName: 'vectoredit'; FControl: TGuiVectorEdit),
    (FName: 'transformedit'; FControl: TGuiTransformEdit),
    (FName: 'angleedit'; FControl: TGuiAngleEdit),
    (FName: 'meterbank'; FControl: TGuiMeterBank),
    (FName: 'plot'; FControl: TGuiPlot),
    (FName: 'histogram'; FControl: TGuiHistogram),
    (FName: 'sparkline'; FControl: TGuiSparkline),
    (FName: 'console'; FControl: TGuiConsole),
    (FName: 'logview'; FControl: TGuiLogView),
    (FName: 'textureviewer'; FControl: TGuiTextureViewer),
    (FName: 'messagedialog'; FControl: TGuiMessageDialog),
    (FName: 'inputdialog'; FControl: TGuiInputDialog),
    (FName: 'progressdialog'; FControl: TGuiProgressDialog),
    (FName: 'richtooltip'; FControl: TGuiRichToolTip),
    (FName: 'statusindicator'; FControl: TGuiStatusIndicator),
    (FName: 'numericedit'; FControl: TGuiNumericEdit),
    (FName: 'spinedit'; FControl: TGuiSpinEdit),
    (FName: 'imagecombobox'; FControl: TGuiImageComboBox),
    (FName: 'combobox'; FControl: TGuiComboBox),
    (FName: 'dropdownbutton'; FControl: TGuiDropDownButton),
    (FName: 'ribbon'; FControl: TGuiRibbon),
    (FName: 'titlebar'; FControl: TGuiTitleBar),
    (FName: 'documenttabs'; FControl: TGuiDocumentTabs),
    (FName: 'dockspace'; FControl: TGuiDockSpace),
    (FName: 'tabcontrol'; FControl: TGuiTabControl),
    (FName: 'pageindicator'; FControl: TGuiPageIndicator),
    (FName: 'pagecontrol'; FControl: TGuiPageControl),
    (FName: 'page'; FControl: TGuiPage),
    (FName: 'menubar'; FControl: TGuiMenuBar),
    (FName: 'popupmenu'; FControl: TGuiPopupMenu),
    (FName: 'toolbar'; FControl: TGuiToolBar),
    (FName: 'commandbar'; FControl: TGuiCommandBar),
    (FName: 'separator'; FControl: TGuiSeparator),
    (FName: 'statusbar'; FControl: TGuiStatusBar),
    (FName: 'dialog'; FControl: TGuiDialog));

class function TGuiXmlLoader.ElementNames: TArray<String>;
var
  Element: TElement;
begin
  Result:=nil;
  for Element IN ELEMENTS do
    Result:=Result + [Element.FName];
end;

class function TGuiXmlLoader.ElementClass(const AName: String): TGuiControlClass;
var
  Element: TElement;
begin
  Result:=nil;
  for Element IN ELEMENTS do
    if SameText(Element.FName, AName) then
      Exit(Element.FControl);
end;

function TGuiXmlLoader.CreateControlForNode(const ANode: IXMLNode): TGuiControl;
var
  Kind: TGuiControlClass;
begin
  Result:=nil;
  Kind:=ElementClass(ANode.NodeName);
  if Assigned(Kind) then
    Result:=Kind.Create;
end;

procedure TGuiXmlLoader.LoadDocuments(ATabs: TGuiDocumentTabs; const ANode: IXMLNode);
var
  I: Integer;
  Node: IXMLNode;
  ID, Caption, Target, Scope, Selected: String;
  Client: TGuiPanel;
  Position: TGuiDockPosition;
  Share: TGuiFloat;
  Minimum: TGuiSize;
  function ParsePosition(const S: String): TGuiDockPosition;
  begin
    if SameText(S, 'center') then Exit(gdpCenter);
    if SameText(S, 'left') then Exit(gdpLeft);
    if SameText(S, 'right') then Exit(gdpRight);
    if SameText(S, 'top') then Exit(gdpTop);
    if SameText(S, 'bottom') then Exit(gdpBottom);
    raise EArgumentException.Create('Unknown dock position ' + S);
  end;
begin
  Scope:=LowerCase(Attr(ANode, 'floatScope', 'workspace'));
  if Scope = 'desktop' then ATabs.FloatScope:=gtfsDesktop
  else if Scope <> 'workspace' then raise EArgumentException.Create('Unknown document float scope');
  if ANode.HasAttribute('tabWidth') then ATabs.TabWidth:=DecimalValue(Attr(ANode, 'tabWidth', ''));
  if ANode.HasAttribute('headerHeight') then ATabs.HeaderHeight:=DecimalValue(Attr(ANode, 'headerHeight', ''));
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    Node:=ANode.ChildNodes[I];
    if Node.NodeType <> ntElement then Continue;
    if NOT SameText(Node.NodeName, 'document') then raise EArgumentException.Create('Expected a document');
    ID:=Attr(Node, 'id', '');
    Caption:=Attr(Node, 'caption', ID);
    if ATabs IS TGuiDockSpace then
    begin
      Target:=Attr(Node, 'target', '');
      Position:=ParsePosition(Attr(Node, 'position', 'center'));
      Share:=DecimalValue(Attr(Node, 'share', '0.5'));
      if (Share <= 0) OR (Share >= 1) OR ((Position <> gdpCenter) AND (Target = '')) then
        raise EArgumentException.Create('Invalid document split');
      Client:=TGuiDockSpace(ATabs).AddPanel(ID, Caption, Target, Position, Share);
      if Node.HasAttribute('autoHide') then TGuiDockSpace(ATabs).AutoHide(ID, ParsePosition(Attr(Node, 'autoHide', '')));
    end else
    begin
      if Node.HasAttribute('target') OR Node.HasAttribute('position') OR Node.HasAttribute('share') OR Node.HasAttribute('autoHide') then
        raise EArgumentException.Create('Document splits and auto-hide require a dockspace');
      Client:=ATabs.AddDocument(ID, Caption);
    end;
    Minimum:=GuiSize(DecimalValue(Attr(Node, 'minWidth', '80')), DecimalValue(Attr(Node, 'minHeight', '48')));
    ATabs.Panels[ID].Minimum:=Minimum;
    ATabs.Windows[ID].MinWidth:=Minimum.Width;
    ATabs.Windows[ID].MinHeight:=Minimum.Height;
    ATabs.Modified[ID]:=AttrBool(Node, 'modified', False);
    if Assigned(FOnControlCreated) then FOnControlCreated(Self, Client, Node);
    LoadChildren(Client, Node);
    if NOT AttrBool(Node, 'visible', True) then ATabs.CloseDocument(ID);
  end;
  Selected:=Attr(ANode, 'selected', '');
  if Selected <> '' then ATabs.Select(Selected);
end;

procedure TGuiXmlLoader.LoadRibbon(ARibbon: TGuiRibbon; const ANode: IXMLNode);
var
  I, J, K: Integer;
  TabNode, GroupNode, Item: IXMLNode;
  Tab: TGuiRibbonTab;
  Group: TGuiRibbonGroup;
  Mode, Kind, ID: String;
  Command: TGuiAction;
  Control: TGuiControl;
  Glyph: Integer;
begin
  Mode:=LowerCase(Attr(ANode, 'mode', 'expanded'));
  if (Mode = 'single') OR (Mode = 'singlerow') then ARibbon.Mode:=grmSingleRow
  else if (Mode = 'tabs') OR (Mode = 'tabsonly') then ARibbon.Mode:=grmTabsOnly
  else if Mode <> 'expanded' then raise EArgumentException.Create('Unknown ribbon mode ' + Mode);
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    TabNode:=ANode.ChildNodes[I];
    if TabNode.NodeType <> ntElement then Continue;
    if NOT SameText(TabNode.NodeName, 'tab') then raise EArgumentException.Create('Expected a ribbon tab');
    Tab:=ARibbon.AddTab(Attr(TabNode, 'caption', ''), Attr(TabNode, 'keyTip', ''), AttrBool(TabNode, 'contextual', False));
    Tab.Visible:=AttrBool(TabNode, 'visible', Tab.Visible);
    if AttrBool(TabNode, 'active', False) then ARibbon.ActiveTab:=Tab;
    for J:=0 to TabNode.ChildNodes.Count - 1 do
    begin
      GroupNode:=TabNode.ChildNodes[J];
      if GroupNode.NodeType <> ntElement then Continue;
      if NOT SameText(GroupNode.NodeName, 'group') then raise EArgumentException.Create('Expected a ribbon group');
      Group:=Tab.AddGroup(Attr(GroupNode, 'caption', ''), StrToInt(Attr(GroupNode, 'priority', '0')));
      Group.Name:=Attr(GroupNode, 'name', '');
      if Assigned(FOnControlCreated) then FOnControlCreated(Self, Group, GroupNode);
      for K:=0 to GroupNode.ChildNodes.Count - 1 do
      begin
        Item:=GroupNode.ChildNodes[K];
        if Item.NodeType <> ntElement then Continue;
        Kind:=LowerCase(Item.NodeName);
        if (Kind = 'button') OR (Kind = 'launcher') then
        begin
          ID:=Attr(Item, 'action', '');
          Command:=nil;
          if Assigned(OnResolveAction) AND (ID <> '') then Command:=OnResolveAction(ID);
          if NOT Assigned(Command) then raise EArgumentException.Create('Unknown ribbon action "' + ID + '"');
          if Kind = 'launcher' then
          begin
            Group.Launcher.Action:=Command;
            Control:=Group.Launcher;
          end else
          begin
            Glyph:=GetEnumValue(TypeInfo(TGuiToolGlyph), 'gtg' + Attr(Item, 'glyph', 'None'));
            if Glyph < 0 then raise EArgumentException.Create('Unknown ribbon glyph');
            Control:=Group.AddButton(Command, TGuiToolGlyph(Glyph), AttrBool(Item, 'large', False));
          end;
          Control.Name:=Attr(Item, 'name', '');
        end else
        if Kind = 'gallery' then
          Control:=Group.AddGallery(Attr(Item, 'items', '').Split(['|'], TStringSplitOptions.ExcludeEmpty), AttrFloat(Item, 'width', 270))
        else
        begin
          Control:=CreateControlForNode(Item);
          if NOT Assigned(Control) then raise EArgumentException.Create('Unknown ribbon child ' + Kind);
          try
            ApplyCommonAttributes(Control, Item);
            Group.AddControl(Control, AttrFloat(Item, 'width', 120));
          except
            Control.Free;
            raise;
          end;
          LoadChildren(Control, Item);
        end;
        if Assigned(FOnControlCreated) then FOnControlCreated(Self, Control, Item);
      end;
    end;
  end;
end;

procedure TGuiXmlLoader.LoadTree(ATree: TGuiTreeView; const ANode: IXMLNode; ALevel: Integer);
var
  I: Integer;
  Child: IXMLNode;
  Node: TGuiTreeNode;
begin
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    Child:=ANode.ChildNodes[I];
    if Child.NodeType <> ntElement then
      Continue;
    if NOT SameText(Child.NodeName, 'node') then
      raise EArgumentException.Create('Tree view expects node children');
    Node:=ATree.AddNode(Attr(Child, 'caption', Attr(Child, 'text', '')), ALevel);
    LoadTree(ATree, Child, ALevel + 1);
    Node.Expanded:=AttrBool(Child, 'expanded', True);
  end;
end;

procedure TGuiXmlLoader.LoadMenu(AMenu: TGuiMenuItem; const ANode: IXMLNode);
var
  I, Key: Integer;
  Child: IXMLNode;
  Item: TGuiMenuItem;
  Modifiers: TGuiEventModifiers;
begin
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    Child:=ANode.ChildNodes[I];
    if Child.NodeType <> ntElement then
      Continue;
    if SameText(Child.NodeName, 'separator') then
    begin
      AMenu.AddSeparator;
      Continue;
    end;
    if NOT SameText(Child.NodeName, 'menuitem') AND NOT SameText(Child.NodeName, 'item') then
      raise EArgumentException.Create('Menu expects menuitem and separator children');
    Item:=AMenu.Add('');
    { An explicit caption outranks the one of the action. }
    WriteProperties(Item, Child);
    if Child.HasAttribute('caption') then
      Item.Caption:=Attr(Child, 'caption', '');
    if Child.HasAttribute('shortcut') then
    begin
      if NOT GuiXmlParseShortcut(Attr(Child, 'shortcut', ''), Key, Modifiers) then
        raise EArgumentException.CreateFmt('Unknown shortcut "%s"', [Attr(Child, 'shortcut', '')]);
      Item.ShortcutKey:=Key;
      Item.ShortcutModifiers:=Modifiers;
    end;
    LoadMenu(Item, Child);
  end;
end;

procedure TGuiXmlLoader.LoadGraph(AEditor: TGuiNodeEditor; const ANode: IXMLNode);
var
  Nodes: TDictionary<String, TGuiGraphNode>;
  I, J: Integer;
  Child, Socket: IXMLNode;
  Node: TGuiGraphNode;
  Color: TGuiColor;

  function Named(const AAttribute: String): TGuiGraphNode;
  begin
    if NOT Nodes.TryGetValue(LowerCase(Attr(Child, AAttribute, '')), Result) then
      raise EArgumentException.CreateFmt('There is no graph node "%s"', [Attr(Child, AAttribute, '')]);
  end;

begin
  Nodes:=TDictionary<String, TGuiGraphNode>.Create;
  try
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      Child:=ANode.ChildNodes[I];
      if Child.NodeType <> ntElement then
        Continue;
      if SameText(Child.NodeName, 'link') then
      begin
        if NOT AEditor.Connect(Named('from'), StrToInt(Attr(Child, 'output', '0')), Named('to'), StrToInt(Attr(Child, 'input', '0'))) then
          raise EArgumentException.Create('Graph link does not fit its sockets');
        Continue;
      end;
      if NOT SameText(Child.NodeName, 'graphnode') then
        raise EArgumentException.Create('Node editor expects graphnode and link children');
      Node:=AEditor.AddNode(Attr(Child, 'caption', ''), AttrFloat(Child, 'x', 0), AttrFloat(Child, 'y', 0));
      Nodes.AddOrSetValue(LowerCase(Attr(Child, 'id', Attr(Child, 'caption', ''))), Node);
      for J:=0 to Child.ChildNodes.Count - 1 do
      begin
        Socket:=Child.ChildNodes[J];
        if Socket.NodeType <> ntElement then
          Continue;
        Color:=AttrColor(Socket, 'color', GuiColor(120, 170, 230));
        if SameText(Socket.NodeName, 'input') then
          Node.AddInput(Attr(Socket, 'caption', ''), Attr(Socket, 'type', ''), Color)
        else
        if SameText(Socket.NodeName, 'output') then
          Node.AddOutput(Attr(Socket, 'caption', ''), Attr(Socket, 'type', ''), Color)
        else
          raise EArgumentException.Create('Graph node expects input and output children');
      end;
    end;
  finally
    Nodes.Free;
  end;
end;

{ Content that is no control of its own. Returns False for other parents. }
function TGuiXmlLoader.LoadParts(AParent: TGuiControl; const ANode: IXMLNode): Boolean;
var
  I, Index: Integer;
  Child: IXMLNode;
  Kind: String;
  Tool: TGuiToolButton;
  Points: TArray<String>;
  Polygon: array of TGuiPoint;
  Samples: array of Single;

  procedure Expect(const AName: String);
  begin
    if Kind <> AName then
      raise EArgumentException.CreateFmt('Expected %s instead of %s', [AName, Kind]);
  end;

  function PointAttr(const AName: String): TGuiPoint;
  var
    Parts: TArray<String>;
  begin
    Parts:=Attr(Child, AName, '0,0').Split([',']);
    if Length(Parts) <> 2 then
      raise EArgumentException.Create('Expected a point such as 10,20');
    Result:=GuiPoint(DecimalValue(Trim(Parts[0])), DecimalValue(Trim(Parts[1])));
  end;

begin
  Result:=True;
  if AParent IS TGuiTreeView then
  begin
    LoadTree(TGuiTreeView(AParent), ANode, 0);
    Exit;
  end;
  if AParent IS TGuiPopupMenu then
  begin
    LoadMenu(TGuiPopupMenu(AParent).Menu, ANode);
    Exit;
  end;
  if AParent IS TGuiNodeEditor then
  begin
    LoadGraph(TGuiNodeEditor(AParent), ANode);
    Exit;
  end;
  Result:=(AParent IS TGuiMenuBar) OR (AParent IS TGuiCurveEditor) OR (AParent IS TGuiScope) OR (AParent IS TGuiLogView) OR
    (AParent IS TGuiTagEdit) OR (AParent IS TGuiHeaderControl) OR (AParent IS TGuiVectorAnimation) OR (AParent IS TGuiWaveform);
  if NOT Result AND NOT (AParent IS TGuiIconToolBar) then
    Exit;
  if (AParent IS TGuiWaveform) AND ANode.HasAttribute('samples') then
  begin
    Points:=Attr(ANode, 'samples', '').Split([','], TStringSplitOptions.ExcludeEmpty);
    SetLength(Samples, Length(Points));
    for I:=0 to High(Points) do
      Samples[I]:=DecimalValue(Trim(Points[I]));
    TGuiWaveform(AParent).SetSamples(Samples, StrToInt(Attr(ANode, 'sampleRate', '48000')));
  end;
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    Child:=ANode.ChildNodes[I];
    if Child.NodeType <> ntElement then
      Continue;
    Kind:=LowerCase(Child.NodeName);
    if AParent IS TGuiMenuBar then
    begin
      Expect('menu');
      LoadMenu(TGuiMenuBar(AParent).AddMenu(Attr(Child, 'caption', '')), Child);
    end else
    if AParent IS TGuiCurveEditor then
    begin
      Expect('point');
      if TGuiCurveEditor(AParent).AddPoint(DecimalValue(Attr(Child, 'time', '0')), DecimalValue(Attr(Child, 'value', '0')),
        TGuiCurveInterpolation(GuiXmlChoice(TypeInfo(TGuiCurveInterpolation), Attr(Child, 'mode', 'bezier')))) < 0 then
        raise EArgumentException.Create('Curve points are too close together');
    end else
    if AParent IS TGuiScope then
    begin
      Expect('marker');
      TGuiScope(AParent).AddMarker(DecimalValue(Attr(Child, 'x', '0')), DecimalValue(Attr(Child, 'y', '0')),
        AttrColor(Child, 'color', GuiColor(84, 239, 165)), AttrFloat(Child, 'size', 5), Attr(Child, 'caption', ''));
    end else
    if AParent IS TGuiLogView then
    begin
      Expect('entry');
      TGuiLogView(AParent).Append(Attr(Child, 'text', Child.Text),
        TGuiLogLevel(GuiXmlChoice(TypeInfo(TGuiLogLevel), Attr(Child, 'level', 'info'))));
    end else
    if AParent IS TGuiTagEdit then
    begin
      Expect('tag');
      Index:=TGuiTagEdit(AParent).AddTag(Attr(Child, 'text', ''));
      if (Index >= 0) AND Child.HasAttribute('color') then
        TGuiTagEdit(AParent).TagColors[Index]:=AttrColor(Child, 'color', TGuiTagEdit(AParent).DefaultColor);
    end else
    if AParent IS TGuiHeaderControl then
    begin
      Expect('column');
      TGuiHeaderControl(AParent).AddColumn(Attr(Child, 'caption', ''), AttrFloat(Child, 'width', 120));
    end else
    if AParent IS TGuiWaveform then
    begin
      Expect('marker');
      TGuiWaveform(AParent).AddMarker(StrToInt(Attr(Child, 'sample', '0')), Attr(Child, 'caption', ''));
    end else
    if AParent IS TGuiVectorAnimation then
    begin
      if Kind = 'light' then
      begin
        TGuiVectorAnimation(AParent).AddLightPass(StrToInt(Attr(Child, 'start', '0')), StrToInt(Attr(Child, 'duration', '1000')),
          PointAttr('first'), PointAttr('last'), PointAttr('normal'), AttrFloat(Child, 'width', 10), AttrFloat(Child, 'radius', 20),
          AttrFloat(Child, 'strength', 1), AttrColor(Child, 'color', GuiColor(255, 255, 255)), AttrBool(Child, 'repeating', False));
        Continue;
      end;
      Expect('polygon');
      Points:=Attr(Child, 'points', '').Split([' ', ','], TStringSplitOptions.ExcludeEmpty);
      if Odd(Length(Points)) then
        raise EArgumentException.Create('Polygon points come in pairs');
      SetLength(Polygon, Length(Points) DIV 2);
      for Index:=0 to High(Polygon) do
        Polygon[Index]:=GuiPoint(DecimalValue(Points[2 * Index]), DecimalValue(Points[2 * Index + 1]));
      WriteProperties(TGuiVectorAnimation(AParent).AddPolygon(Polygon, AttrColor(Child, 'color', GuiColor(255, 255, 255))), Child);
    end else
    if Kind = 'tool' then
    begin
      Tool:=TGuiIconToolBar(AParent).AddTool(Attr(Child, 'caption', ''),
        TGuiToolGlyph(GuiXmlChoice(TypeInfo(TGuiToolGlyph), Attr(Child, 'glyph', 'none'))), StrToInt(Attr(Child, 'group', '0')));
      { The common attributes would reset the caption and the group. }
      Tool.Name:=Attr(Child, 'name', '');
      WriteProperties(Tool, Child);
      if Assigned(FOnControlCreated) then
        FOnControlCreated(Self, Tool, Child);
    end;
  end;
end;

procedure TGuiXmlLoader.LoadChildren(AParent: TGuiControl; const ANode: IXMLNode);
begin
  { Selected rows need this before they load. }
  if ANode.HasAttribute('multiSelect') AND NOT (AParent IS TGuiSegmentedButton) then
    FProperties.Write(AParent, 'multiSelect', Attr(ANode, 'multiSelect', ''));
  if NOT LoadParts(AParent, ANode) then
    LoadContent(AParent, ANode);
  WriteProperties(AParent, ANode);
end;

procedure TGuiXmlLoader.LoadContent(AParent: TGuiControl; const ANode: IXMLNode);
var
  I, J: Integer;
  ChildNode, ItemNode: IXMLNode;
  Keys: TGuiKeyframeEditor;
  Gradient: TGuiGradientEditor;
  Index: Integer;
  Position: TGuiFloat;
  CurveMode: TGuiCurveInterpolation;
  GradientMode: TGuiGradientMode;
  Palette: TGuiCommandPalette;
  Grid: TGuiDataGrid;
  Table: TGuiListView;
  Layout: TGuiColumnLayout;
  GridType: TGuiGridDataType;
  Values: array of String;
  ChildControl: TGuiControl;
  Timeline: TGuiTimeline;
  Designer: TGuiDesignerSurface;
  Element: TGuiDesignerElement;
  Kind: String;
  Column: TGuiImageListColumn;
  ColumnKind: TGuiImageListColumnKind;
  Thumbnails: TGuiThumbnailList;
  Inspector: TGuiPropertyInspector;
  Status: TGuiChatStatus;
  procedure LoadTrack(const ATrackNode: IXMLNode; AOwner: TGuiTimelineTrack);
  var
    Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    Entry: IXMLNode;
    N: Integer;
    Kind: String;
  begin
    if AOwner = nil then
    begin
      Track:=Timeline.AddTrack(Attr(ATrackNode, 'caption', 'Track'));
      Track.SubTracksExpanded:=AttrBool(ATrackNode, 'subTracksExpanded', True);
      Kind:=LowerCase(Attr(ATrackNode, 'kind', 'generic'));
    end else
    begin
      Track:=Timeline.AddSubTrack(AOwner, Attr(ATrackNode, 'caption', 'Effects'));
      Kind:=LowerCase(Attr(ATrackNode, 'kind', 'effect'));
    end;
    Track.Height:=StrToFloat(Attr(ATrackNode, 'height', FloatToStr(Track.Height)));
    Track.Visible:=AttrBool(ATrackNode, 'visible', True);
    Track.Locked:=AttrBool(ATrackNode, 'locked', False);
    Track.Muted:=AttrBool(ATrackNode, 'muted', False);
    Track.Collapsed:=AttrBool(ATrackNode, 'collapsed', False);
    Track.Hint:=Attr(ATrackNode, 'hint', '');
    if Kind = 'video' then Track.Kind:=gtkVideo
    else if Kind = 'audio' then Track.Kind:=gtkAudio
    else if Kind = 'overlay' then Track.Kind:=gtkOverlay
    else if Kind = 'subtitle' then Track.Kind:=gtkSubtitle
    else if Kind = 'effect' then Track.Kind:=gtkEffect
    else if Kind = 'automation' then Track.Kind:=gtkAutomation
    else if Kind = 'generic' then Track.Kind:=gtkGeneric
    else raise EArgumentException.Create('Invalid timeline track kind');
    for N:=0 to ATrackNode.ChildNodes.Count - 1 do
    begin
      Entry:=ATrackNode.ChildNodes[N];
      if Entry.NodeType <> ntElement then Continue;
      if SameText(Entry.NodeName, 'subtrack') AND (AOwner = nil) then
      begin
        LoadTrack(Entry, Track);
        Continue;
      end;
      if NOT SameText(Entry.NodeName, 'clip') then raise EArgumentException.Create('Invalid timeline track child');
      Item:=Timeline.AddItem(Track, Attr(Entry, 'caption', 'Clip'),
        StrToInt64(Attr(Entry, 'start', '0')), StrToInt64(Attr(Entry, 'duration', '1000')));
      Item.Locked:=AttrBool(Entry, 'locked', False);
      Item.Muted:=AttrBool(Entry, 'muted', False);
      Item.Hint:=Attr(Entry, 'hint', '');
      WriteProperties(Item, Entry);
    end;
    WriteProperties(Track, ATrackNode);
  end;
begin
  if AParent IS TGuiTitleBar then TGuiTitleBar(AParent).ShowSearch:=AttrBool(ANode, 'showSearch', False);
  if AParent IS TGuiRibbon then
  begin
    LoadRibbon(TGuiRibbon(AParent), ANode);
    Exit;
  end;
  if AParent IS TGuiDocumentTabs then
  begin
    LoadDocuments(TGuiDocumentTabs(AParent), ANode);
    Exit;
  end;
  if AParent IS TGuiChatBox then
  begin
    TGuiChatBox(AParent).Selectable:=AttrBool(ANode, 'selectable', True);
    TGuiChatBox(AParent).ShowSelection:=AttrBool(ANode, 'showSelection', True);
    TGuiChatBox(AParent).SelectionColor:=AttrColor(ANode, 'selectionColor', GuiColor(0, 0, 0, 0));
    TGuiChatBox(AParent).ShowTails:=AttrBool(ANode, 'showTails', True);
    TGuiChatBox(AParent).ShowAvatars:=AttrBool(ANode, 'showAvatars', True);
    TGuiChatBox(AParent).ShowPattern:=AttrBool(ANode, 'showPattern', False);
    TGuiChatBox(AParent).SenderFontName:=Attr(ANode, 'senderFont', '');
    TGuiChatBox(AParent).DetailFontName:=Attr(ANode, 'detailFont', '');
    TGuiChatBox(AParent).EmojiFontName:=Attr(ANode, 'emojiFont', '');
    TGuiChatBox(AParent).IncomingColor:=AttrColor(ANode, 'incomingColor', GuiColor(0, 0, 0, 0));
    TGuiChatBox(AParent).OutgoingColor:=AttrColor(ANode, 'outgoingColor', GuiColor(0, 0, 0, 0));
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      Kind:=LowerCase(ChildNode.NodeName);
      if Kind = 'incoming' then
        TGuiChatBox(AParent).AddIncoming(Attr(ChildNode, 'text', ChildNode.Text), Attr(ChildNode, 'sender', ''), Attr(ChildNode, 'time', ''))
      else if Kind = 'outgoing' then
      begin
        Kind:=LowerCase(Attr(ChildNode, 'status', 'none'));
        if Kind = 'sent' then Status:=gcsSent
        else if Kind = 'delivered' then Status:=gcsDelivered
        else if Kind = 'read' then Status:=gcsRead
        else if Kind = 'none' then Status:=gcsNone
        else raise EArgumentException.Create('Invalid delivery status');
        TGuiChatBox(AParent).AddOutgoing(Attr(ChildNode, 'text', ChildNode.Text), Attr(ChildNode, 'time', ''), Status);
      end
      else if Kind = 'notice' then TGuiChatBox(AParent).AddNotice(Attr(ChildNode, 'text', ChildNode.Text))
      else raise EArgumentException.Create('Chat box expects incoming, outgoing or notice children');
    end;
    Exit;
  end;
  if AParent IS TGuiRichText then
  begin
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if SameText(ChildNode.NodeName, 'br') then TGuiRichText(AParent).AddText(#10)
      else if SameText(ChildNode.NodeName, 'span') then
        TGuiRichText(AParent).AddSpan(Attr(ChildNode, 'text', ChildNode.Text), Attr(ChildNode, 'font', ''),
          AttrColor(ChildNode, 'color', GuiColor(0, 0, 0, 0)), Attr(ChildNode, 'link', ''), AttrBool(ChildNode, 'underline', False))
      else raise EArgumentException.Create('Rich text expects span and br children');
    end;
    Exit;
  end;
  if AParent IS TGuiKeyframeEditor then
  begin
    Keys:=TGuiKeyframeEditor(AParent);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if NOT SameText(ChildNode.NodeName, 'track') then raise EArgumentException.Create('Expected a keyframe track');
      Index:=Keys.AddTrack(Attr(ChildNode, 'caption', ''));
      for J:=0 to ChildNode.ChildNodes.Count - 1 do
      begin
        ItemNode:=ChildNode.ChildNodes[J];
        if ItemNode.NodeType <> ntElement then Continue;
        if NOT SameText(ItemNode.NodeName, 'key') then raise EArgumentException.Create('Expected a key');
        Kind:=LowerCase(Attr(ItemNode, 'mode', 'bezier'));
        if Kind = 'bezier' then CurveMode:=gciBezier
        else if Kind = 'hold' then CurveMode:=gciHold
        else if Kind = 'linear' then CurveMode:=gciLinear
        else raise EArgumentException.Create('Unknown keyframe interpolation');
        if Keys.AddKey(Index, StrToInt64(Attr(ItemNode, 'time', '0')), DecimalValue(Attr(ItemNode, 'value', '0')), CurveMode) < 0 then
          raise EArgumentException.Create('Overlapping keyframes');
      end;
    end;
    Exit;
  end;
  if AParent IS TGuiGradientEditor then
  begin
    Gradient:=TGuiGradientEditor(AParent);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      Kind:=LowerCase(Attr(ChildNode, 'mode', 'linear'));
      if Kind = 'linear' then GradientMode:=ggmLinear
      else if Kind = 'hold' then GradientMode:=ggmHold
      else if Kind = 'smooth' then GradientMode:=ggmSmooth
      else raise EArgumentException.Create('Unknown gradient interpolation');
      Position:=DecimalValue(Attr(ChildNode, 'position', ''));
      if (Position < 0) OR (Position > 1) then raise EArgumentException.Create('Stop outside gradient');
      if SameText(ChildNode.NodeName, 'color') then
        Gradient.AddColor(Position, AttrColor(ChildNode, 'value', GuiColor(0, 0, 0)), GradientMode)
      else if SameText(ChildNode.NodeName, 'opacity') then
      begin
        Index:=StrToInt(Attr(ChildNode, 'value', '255'));
        if (Index < 0) OR (Index > 255) then raise EArgumentException.Create('Opacity outside 0..255');
        Gradient.AddOpacity(Position, Index, GradientMode);
      end
      else raise EArgumentException.Create('Expected a colour or opacity stop');
    end;
    Exit;
  end;
  if AParent IS TGuiCommandPalette then
  begin
    Palette:=TGuiCommandPalette(AParent);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if NOT SameText(ChildNode.NodeName, 'command') then raise EArgumentException.Create('Palette expects command children');
      J:=Palette.AddCommand(Attr(ChildNode, 'id', ''), Attr(ChildNode, 'caption', ''), Attr(ChildNode, 'shortcut', ''), Attr(ChildNode, 'keywords', ''));
      Palette.CommandEnabled[J]:=AttrBool(ChildNode, 'enabled', True);
    end;
    Exit;
  end;
  if (AParent IS TGuiDataGrid) OR (AParent IS TGuiListView) then
  begin
    Grid:=nil;
    Table:=nil;
    Layout:=nil;
    if AParent IS TGuiDataGrid then
    begin
      Grid:=TGuiDataGrid(AParent);
      Grid.ReadOnly:=AttrBool(ANode, 'readOnly', False);
      Grid.Filter:=Attr(ANode, 'filter', '');
    end
    else
    begin
      Table:=TGuiListView(AParent);
      Table.Editable:=AttrBool(ANode, 'editable', False);
    end;
    if AttrBool(ANode, 'columnLayout', False) OR ANode.HasAttribute('frozenRows') OR ANode.HasAttribute('frozenColumns') then
    begin
      if Assigned(Grid) then Layout:=Grid.ColumnLayout else Layout:=Table.ColumnLayout;
      Layout.FrozenColumns:=StrToInt(Attr(ANode, 'frozenColumns', '0'));
      Layout.FrozenRows:=StrToInt(Attr(ANode, 'frozenRows', '0'));
    end;
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if SameText(ChildNode.NodeName, 'column') then
      begin
        Kind:=LowerCase(Attr(ChildNode, 'type', 'text'));
        if Kind = 'text' then GridType:=ggdText
        else if Kind = 'integer' then GridType:=ggdInteger
        else if Kind = 'float' then GridType:=ggdFloat
        else if Kind = 'boolean' then GridType:=ggdBoolean
        else raise EArgumentException.Create('Unknown grid column type');
        if Assigned(Grid) then
          Index:=Grid.AddColumn(Attr(ChildNode, 'caption', ''), StrToInt(Attr(ChildNode, 'width', '120')), GridType, AttrBool(ChildNode, 'readOnly', False))
        else
        begin
          Index:=Table.AddColumn(Attr(ChildNode, 'caption', ''), StrToInt(Attr(ChildNode, 'width', '120')));
          if GridType IN [ggdInteger, ggdFloat] then Table.ColumnSortKind[Index]:=gcskNumber;
        end;
        if ChildNode.HasAttribute('id') OR ChildNode.HasAttribute('visible') then
        begin
          if Assigned(Grid) then Layout:=Grid.ColumnLayout else Layout:=Table.ColumnLayout;
          if ChildNode.HasAttribute('id') then Layout.ID[Index]:=Attr(ChildNode, 'id', '');
          Layout.Visible[Index]:=AttrBool(ChildNode, 'visible', True);
        end;
      end
      else if SameText(ChildNode.NodeName, 'row') then
      begin
        if Assigned(Grid) then SetLength(Values, Grid.ColumnCount) else SetLength(Values, Table.ColumnCount);
        for J:=0 to High(Values) do Values[J]:=Attr(ChildNode, 'c' + IntToStr(J), '');
        if Assigned(Grid) then Grid.AddRow(Values)
        else
        begin
          Index:=Table.AddRow(Values);
          if AttrBool(ChildNode, 'selected', False) then Table.RowSelected[Index]:=True;
        end;
      end
      else raise EArgumentException.Create('Grid expects columns and rows');
    end;
    Exit;
  end;
  if AParent IS TGuiThumbnailList then
  begin
    Thumbnails:=TGuiThumbnailList(AParent);
    if ANode.HasAttribute('thumbnailWidth') then Thumbnails.ThumbnailWidth:=StrToFloat(Attr(ANode, 'thumbnailWidth', ''));
    if ANode.HasAttribute('thumbnailHeight') then Thumbnails.ThumbnailHeight:=StrToFloat(Attr(ANode, 'thumbnailHeight', ''));
    if ANode.HasAttribute('subTextHeight') then Thumbnails.SubTextHeight:=StrToFloat(Attr(ANode, 'subTextHeight', ''));
    Thumbnails.CaptionBesideImage:=AttrBool(ANode, 'captionBesideImage', False);
    Thumbnails.TouchScroll:=AttrBool(ANode, 'touchScroll', False);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if NOT SameText(ChildNode.NodeName, 'item') then raise EArgumentException.Create('Thumbnail list expects item children');
      WriteProperties(Thumbnails.AddItem(Attr(ChildNode, 'caption', ''), GuiEmptyDrawable), ChildNode);
    end;
    Thumbnails.SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '-1'));
    Exit;
  end;
  if AParent IS TGuiImageListBox then
  begin
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if NOT SameText(ChildNode.NodeName, 'column') then raise EArgumentException.Create('Image list expects column children');
      Kind:=LowerCase(Attr(ChildNode, 'kind', 'text'));
      if Kind = 'visibility' then ColumnKind:=gicVisibility
      else if Kind = 'lock' then ColumnKind:=gicLock
      else if Kind = 'image' then ColumnKind:=gicImage
      else if Kind = 'badge' then ColumnKind:=gicBadge
      else if Kind = 'text' then ColumnKind:=gicText
      else raise EArgumentException.Create('Invalid image list column kind');
      Column:=TGuiImageListBox(AParent).AddColumn(ColumnKind, StrToFloat(Attr(ChildNode, 'width', '0')));
      Column.Clickable:=AttrBool(ChildNode, 'clickable', Column.Clickable);
      WriteProperties(Column, ChildNode);
    end;
    Exit;
  end;
  if AParent IS TGuiDesignerSurface then
  begin
    Designer:=TGuiDesignerSurface(AParent);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if SameText(ChildNode.NodeName, 'guide') then
      begin
        Kind:=LowerCase(Attr(ChildNode, 'orientation', 'horizontal'));
        if Kind = 'vertical' then Designer.Model.AddGuide(goVertical, StrToFloat(Attr(ChildNode, 'position', '0')))
        else if Kind = 'horizontal' then Designer.Model.AddGuide(goHorizontal, StrToFloat(Attr(ChildNode, 'position', '0')))
        else raise EArgumentException.Create('Invalid designer guide orientation');
        Continue;
      end;
      if NOT SameText(ChildNode.NodeName, 'element') then raise EArgumentException.Create('Designer expects element or guide children');
      Element:=Designer.AddElement(Attr(ChildNode, 'name', 'Element'),
        GuiRect(StrToFloat(Attr(ChildNode, 'x', '0')), StrToFloat(Attr(ChildNode, 'y', '0')),
          StrToFloat(Attr(ChildNode, 'width', '100')), StrToFloat(Attr(ChildNode, 'height', '80'))));
      Element.Caption:=Attr(ChildNode, 'caption', Element.Name);
      Element.FontName:=Attr(ChildNode, 'font', '');
      Element.Hint:=Attr(ChildNode, 'hint', '');
      Element.Locked:=AttrBool(ChildNode, 'locked', False);
      Element.Visible:=AttrBool(ChildNode, 'visible', True);
      Element.Selected:=AttrBool(ChildNode, 'selected', False);
      Element.PreventOverlap:=AttrBool(ChildNode, 'preventOverlap', False);
      Element.Opacity:=StrToFloat(Attr(ChildNode, 'opacity', '1'));
      Kind:=LowerCase(Attr(ChildNode, 'kind', 'rectangle'));
      if Kind = 'text' then Element.Kind:=gdeText
      else if Kind = 'image' then Element.Kind:=gdeImage
      else if Kind <> 'rectangle' then raise EArgumentException.Create('Invalid designer element kind');
      Kind:=LowerCase(Attr(ChildNode, 'imageMode', 'stretch'));
      if Kind = 'contain' then Element.ImageMode:=gdiContain
      else if Kind = 'center' then Element.ImageMode:=gdiCenter
      else if Kind = 'tile' then Element.ImageMode:=gdiTile
      else if Kind <> 'stretch' then raise EArgumentException.Create('Invalid designer image mode');
      WriteProperties(Element, ChildNode);
    end;
    if AttrBool(ANode, 'zoomToFit', False) then Designer.ZoomToFit;
    Exit;
  end;
  if AParent IS TGuiTimeline then
  begin
    Timeline:=TGuiTimeline(AParent);
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if LowerCase(ChildNode.NodeName) <> 'track' then raise EArgumentException.Create('Timeline expects track elements');
      LoadTrack(ChildNode, nil);
    end;
    Timeline.ScrollX:=StrToFloat(Attr(ANode, 'scrollX', '0'));
    Timeline.ScrollY:=StrToFloat(Attr(ANode, 'scrollY', '0'));
    Exit;
  end;
  for I:=0 to ANode.ChildNodes.Count - 1 do
  begin
    ChildNode:=ANode.ChildNodes[I];

    if ChildNode.NodeType <> ntElement then
      Continue;

    if (AParent IS TGuiIconToolBar) AND SameText(ChildNode.NodeName, 'tool') then
      Continue;
    if (AParent IS TGuiExpander) AND SameText(ChildNode.NodeName, 'headerActions') then
    begin
      LoadChildren(TGuiExpander(AParent).HeaderActions, ChildNode);
      Continue;
    end;
    Inspector:=nil;
    if (AParent IS TGuiExpander) AND (AParent.Parent IS TGuiPropertyInspector) then
      Inspector:=TGuiPropertyInspector(AParent.Parent);
    { Pages register with their owner on creation. }
    if (AParent IS TGuiPageControl) AND SameText(ChildNode.NodeName, 'page') then
      ChildControl:=TGuiPageControl(AParent).AddPage('')
    else
      ChildControl:=CreateControlForNode(ChildNode);
    if NOT Assigned(ChildControl) then
    begin
      if Assigned(Inspector) OR (AParent IS TGuiPropertyInspector) then raise EArgumentException.Create('Unknown inspector child');
      Continue;
    end;

    try
      ApplyCommonAttributes(ChildControl, ChildNode);
      if Assigned(Inspector) then
      begin
        if (ChildControl IS TGuiNumericEdit) AND NOT ChildNode.HasAttribute('defaultValue') then
          TGuiNumericEdit(ChildControl).DefaultValue:=TGuiNumericEdit(ChildControl).Value;
        Inspector.AddProperty(TGuiExpander(AParent), ChildControl.Name, Attr(ChildNode, 'label', ChildControl.Name), ChildControl);
        if NOT ChildControl.Visible then Inspector.SetPropertyVisible(ChildControl.Name, False);
      end
      else
      if ChildControl.Parent <> AParent then
        AParent.Add(ChildControl);
    except
      ChildControl.Free;
      raise;
    end;
    if Assigned(FOnControlCreated) then
      FOnControlCreated(Self, ChildControl, ChildNode);

    LoadChildren(ChildControl, ChildNode);
  end;
  if (AParent IS TGuiPageControl) AND ANode.HasAttribute('selectedIndex') then
    TGuiPageControl(AParent).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '0'));
end;

function TGuiXmlLoader.LoadDocument(const ADocument: IXMLDocument; AParent: TGuiControl): TGuiControl;
var
  Root: IXMLNode;
begin
  ADocument.Active:=True;
  Root:=ADocument.DocumentElement;
  FHandled.Clear;
  FProperties.ClearReferences;
  FSplits:=nil;
  Result:=CreateControlForNode(Root);
  if NOT Assigned(Result) then
    raise EArgumentException.CreateFmt('Unknown element "%s"', [Root.NodeName]);
  try
    ApplyCommonAttributes(Result, Root);
    if Assigned(AParent) then
      AParent.Add(Result);
    if Assigned(FOnControlCreated) then
      FOnControlCreated(Self, Result, Root);
    LoadChildren(Result, Root);
    FProperties.ResolveReferences(Result);
    SplitToolWindows(Result);
    { Anchors keep the distances of the size in the file, whatever size comes next. }
    if (Result.Bounds.Width > 0) AND (Result.Bounds.Height > 0) then
      Result.Arrange(Result.Bounds);
    FProperties.AssignFields(Result);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiXmlLoader.LoadFromFile(const AFileName: String; AParent: TGuiControl): TGuiControl;
var
  Document: IXMLDocument;
begin
  Document:=TXMLDocument.Create(nil);
  Document.LoadFromFile(AFileName);
  Result:=LoadDocument(Document, AParent);
end;

function TGuiXmlLoader.LoadFromString(const AXml: String; AParent: TGuiControl): TGuiControl;
var
  Document: IXMLDocument;
begin
  Document:=TXMLDocument.Create(nil);
  Document.LoadFromXML(AXml);
  Result:=LoadDocument(Document, AParent);
end;

end.
