unit PasSDL3.GUI.Loader.XML;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils,
  Classes,
  Variants,
  Xml.XMLDoc,
  Xml.XMLIntf,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Actions,
  PasSDL3.GUI.Controls.Ribbon,
  PasSDL3.GUI.Controls.TitleBar,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.CaptionEdit,
  PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Transforms,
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
  PasSDL3.GUI.Controls.Tags,
  PasSDL3.GUI.Controls.Breadcrumb,
  PasSDL3.GUI.Controls.Commands,
  PasSDL3.GUI.Controls.Dates,
  PasSDL3.GUI.Controls.FontPicker,
  PasSDL3.GUI.Controls.Code,
  PasSDL3.GUI.Controls.Chat,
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
  TGuiXmlActionResolver = function(const AID: String): TGuiAction of object;
  TGuiXmlControlCreatedEvent = procedure(Sender: TObject; AControl: TGuiControl; const ANode: IXMLNode) of object;

  TGuiXmlLoader = class
  private
    FOnResolveAction: TGuiXmlActionResolver;
    FOnControlCreated: TGuiXmlControlCreatedEvent;
    procedure LoadRibbon(ARibbon: TGuiRibbon; const ANode: IXMLNode);
    function Attr(const ANode: IXMLNode; const AName, ADefault: String): String;
    function AttrColor(const ANode: IXMLNode; const AName: String; const ADefault: TGuiColor): TGuiColor;
    function AttrFloat(const ANode: IXMLNode; const AName: String; ADefault: TGuiFloat): TGuiFloat;
    function AttrBool(const ANode: IXMLNode; const AName: String; ADefault: Boolean): Boolean;
    procedure ApplyCommonAttributes(AControl: TGuiControl; const ANode: IXMLNode);
    procedure LoadDocuments(ATabs: TGuiDocumentTabs; const ANode: IXMLNode);
    procedure LoadChildren(AParent: TGuiControl; const ANode: IXMLNode);
  protected
    function CreateControlForNode(const ANode: IXMLNode): TGuiControl; virtual;
  public
    function LoadFromFile(const AFileName: String; AParent: TGuiControl = nil): TGuiControl;
    function LoadFromString(const AXml: String; AParent: TGuiControl = nil): TGuiControl;
    property OnResolveAction: TGuiXmlActionResolver read FOnResolveAction write FOnResolveAction;
    property OnControlCreated: TGuiXmlControlCreatedEvent read FOnControlCreated write FOnControlCreated;
  end;

implementation

uses Math, TypInfo, PasSDL3.GUI.Theme.Files;

function TGuiXmlLoader.Attr(const ANode: IXMLNode; const AName, ADefault: String): String;
begin
  Result:=ADefault;

  if Assigned(ANode) AND ANode.HasAttribute(AName) then
    Result:=VarToStr(ANode.Attributes[AName]);
end;

function TGuiXmlLoader.AttrFloat(const ANode: IXMLNode; const AName: String; ADefault: TGuiFloat): TGuiFloat;
begin
  Result:=StrToFloatDef(Attr(ANode, AName, ''), ADefault);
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
    if AlignValue='always' then TGuiRangeSlider(AControl).SnapMode:=gsmSnapAlways
    else if AlignValue='release' then TGuiRangeSlider(AControl).SnapMode:=gsmSnapOnRelease
    else if AlignValue<>'none' then raise EArgumentException.Create('Invalid range-slider snap mode');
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
    if AlignValue='always' then TGuiSlider(AControl).SnapMode:=gsmSnapAlways
    else if AlignValue='release' then TGuiSlider(AControl).SnapMode:=gsmSnapOnRelease
    else if AlignValue='none' then TGuiSlider(AControl).SnapMode:=gsmNoSnap
    else raise EArgumentException.Create('Invalid slider snap mode');
  end;
  if AControl IS TGuiCheckListBox then
  begin
    TGuiCheckListBox(AControl).Items.Text:=StringReplace(Attr(ANode,'items',''),'|',#10,[rfReplaceAll]);
    TGuiCheckListBox(AControl).ItemHeight:=Max(1,AttrFloat(ANode,'itemHeight',34));
    TGuiCheckListBox(AControl).AllowGrayed:=AttrBool(ANode,'allowGrayed',False);
    TGuiCheckListBox(AControl).SelectedIndex:=StrToIntDef(Attr(ANode,'selectedIndex','-1'),-1);
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=StringReplace(Attr(ANode,'states',''),'|',#10,[rfReplaceAll]);
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiCheckListBox(AControl).Items.Count) then
        raise EArgumentException.Create('Checklist states must match item count');
      for I:=0 to RowValues.Count-1 do
      begin
        AlignValue:=LowerCase(Trim(RowValues[I]));
        if AlignValue='checked' then TGuiCheckListBox(AControl).State[I]:=gcbChecked
        else if AlignValue='grayed' then TGuiCheckListBox(AControl).State[I]:=gcbGrayed
        else if AlignValue<>'unchecked' then raise EArgumentException.Create('Invalid checklist state');
      end;
      RowValues.Text:=StringReplace(Attr(ANode,'itemEnabled',''),'|',#10,[rfReplaceAll]);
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
    TGuiRadioGroup(AControl).Items.Text:=StringReplace(Attr(ANode,'items',''),'|',#10,[rfReplaceAll]);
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
    TGuiWheelPicker(AControl).Items.Text:=StringReplace(Attr(ANode,'items',''),'|',#10,[rfReplaceAll]);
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
    Segments.Items.Text:=StringReplace(Attr(ANode, 'items', ''), '|', #10, [rfReplaceAll]);
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=StringReplace(Attr(ANode, 'itemEnabled', ''), '|', #10, [rfReplaceAll]);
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
        RowValues.Text:=StringReplace(Attr(ANode, 'selected', ''), '|', #10, [rfReplaceAll]);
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
    AlignValue:=Attr(ANode, 'displayType', '7');
    if AlignValue = '7' then Segment.DisplayType:=gsdSeven
    else if AlignValue = '9' then Segment.DisplayType:=gsdNine
    else if AlignValue = '14' then Segment.DisplayType:=gsdFourteen
    else if AlignValue = '16' then Segment.DisplayType:=gsdSixteen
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
  if AControl IS TGuiEdit then
  begin
    if NOT (AControl IS TGuiSpinEdit) AND NOT (AControl IS TGuiComboBox) AND
      NOT (AControl IS TGuiColorPicker) AND NOT (AControl IS TGuiNumericEdit) AND NOT (AControl IS TGuiDatePicker) then
      TGuiEdit(AControl).Text:=CaptionValue;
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
      RowValues.Text:=StringReplace(Attr(ANode, 'disabledDates', ''), '|', #10, [rfReplaceAll]);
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
      RowValues.Text:=StringReplace(Attr(ANode, 'families', Attr(ANode, 'family', 'body')), '|', #10, [rfReplaceAll]);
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
    TGuiCodeEditor(AControl).TokenColors[gctKeyword]:=AttrColor(ANode, 'keywordColor', TGuiCodeEditor(AControl).TokenColors[gctKeyword]);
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
  if AControl IS TGuiHotkeyEdit then
  begin
    Modifiers:=[];
    if AttrBool(ANode, 'ctrl', False) then Include(Modifiers, gemCtrl);
    if AttrBool(ANode, 'shift', False) then Include(Modifiers, gemShift);
    if AttrBool(ANode, 'alt', False) then Include(Modifiers, gemAlt);
    TGuiHotkeyEdit(AControl).SetShortcut(StrToInt(Attr(ANode, 'key', '0')), Modifiers);
  end;
  if AControl IS TGuiTagEdit then
  begin
    RowValues:=TStringList.Create;
    try
      RowValues.Text:=StringReplace(Attr(ANode, 'tags', ''), '|', #10, [rfReplaceAll]);
      TGuiTagEdit(AControl).DefaultColor:=AttrColor(ANode, 'tagColor', TGuiTagEdit(AControl).DefaultColor);
      for I:=0 to RowValues.Count - 1 do TGuiTagEdit(AControl).AddTag(RowValues[I]);
    finally
      RowValues.Free;
    end;
  end;
  if AControl IS TGuiBreadcrumb then
    TGuiBreadcrumb(AControl).Items.Text:=StringReplace(Attr(ANode, 'items', ''), '|', #10, [rfReplaceAll]);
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
    TGuiCurveEditor(AControl).PreviewTime:=StrToFloat(Attr(ANode, 'previewTime', '0'), NumberFormat);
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
    Search.Suggestions.Text:=StringReplace(Attr(ANode, 'suggestions', ''), '|', #10, [rfReplaceAll]);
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
    TGuiConsole(AControl).Commands.Text:=StringReplace(Attr(ANode, 'commands', ''), '|', #10, [rfReplaceAll]);
    TGuiConsole(AControl).HistoryLimit:=StrToInt(Attr(ANode, 'historyLimit', '100'));
    TGuiConsole(AControl).Input.Placeholder:=Attr(ANode, 'placeholder', TGuiConsole(AControl).Input.Placeholder);
  end;
  if AControl IS TGuiLogView then
  begin
    TGuiLogView(AControl).Capacity:=StrToInt(Attr(ANode, 'capacity', '4096'));
    TGuiLogView(AControl).Paused:=AttrBool(ANode, 'paused', False);
    TGuiLogView(AControl).Filter:=Attr(ANode, 'filter', '');
  end;
  if AControl IS TGuiPlot then
  begin
    Plot:=TGuiPlot(AControl);
    if ANode.HasAttribute('samples') then
    begin
      Points:=Attr(ANode, 'samples', '').Split([','], TStringSplitOptions.ExcludeEmpty);
      SetLength(Samples, Length(Points));
      for I:=0 to High(Points) do Samples[I]:=DecimalValue(Trim(Points[I]));
      Plot.SetSamples(Samples);
    end;
    Plot.History:=StrToInt(Attr(ANode, 'history', IntToStr(Plot.History)));
    if ANode.HasAttribute('minValue') OR ANode.HasAttribute('maxValue') then
      Plot.SetRange(DecimalValue(Attr(ANode, 'minValue', '0')), DecimalValue(Attr(ANode, 'maxValue', '1')));
  end;
  if AControl IS TGuiVectorEdit then
  begin
    Vector:=TGuiVectorEdit(AControl);
    Vector.Dimensions:=StrToInt(Attr(ANode, 'dimensions', '2'));
    for I:=0 to Vector.Dimensions - 1 do Vector[I]:=DecimalValue(Attr(ANode, Copy('xyzw', I + 1, 1), '0'));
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
    Numeric.SetRange(StrToFloat(Attr(ANode, 'minValue', '0'), NumberFormat),
      StrToFloat(Attr(ANode, 'maxValue', FloatToStr(Numeric.MaxValue, NumberFormat)), NumberFormat));
    Numeric.Decimals:=StrToInt(Attr(ANode, 'decimals', '2'));
    Numeric.Increment:=StrToFloat(Attr(ANode, 'increment', '1'), NumberFormat);
    Numeric.Suffix:=Attr(ANode, 'suffix', Numeric.Suffix);
    Numeric.DefaultValue:=StrToFloat(Attr(ANode, 'defaultValue', '0'), NumberFormat);
    Numeric.Value:=StrToFloat(Attr(ANode, 'value', '0'), NumberFormat);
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
  if AControl IS TGuiImageListBox then
  begin
    if ANode.HasAttribute('itemHeight') then TGuiImageListBox(AControl).ItemHeight:=StrToFloat(Attr(ANode, 'itemHeight', ''));
    TGuiImageListBox(AControl).Items.Text:=StringReplace(Attr(ANode, 'items', ''), '|', #10, [rfReplaceAll]);
    TGuiImageListBox(AControl).SelectedIndex:=StrToInt(Attr(ANode, 'selectedIndex', '-1'));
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
    TGuiComboBox(AControl).Items.Text:=StringReplace(Attr(ANode,'items',''),'|',#10,[rfReplaceAll]);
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
    TGuiTabControl(AControl).Items.Text:=StringReplace(Attr(ANode,'items',''),'|',#10,[rfReplaceAll]);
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
      RowValues.Text:=StringReplace(Attr(ANode,'itemWidths',''),'|',#10,[rfReplaceAll]);
      if (RowValues.Count<>0) AND (RowValues.Count<>TGuiTabControl(AControl).Items.Count) then
        raise EArgumentException.Create('Tab widths must match item count');
      for I:=0 to RowValues.Count-1 do TGuiTabControl(AControl).ItemWidths[I]:=StrToFloat(RowValues[I]);
      RowValues.Text:=StringReplace(Attr(ANode,'tabEnabled',''),'|',#10,[rfReplaceAll]);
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
end;

function TGuiXmlLoader.CreateControlForNode(const ANode: IXMLNode): TGuiControl;
var
  Kind: String;
begin
  Result:=nil;
  Kind:=LowerCase(ANode.NodeName);

  if (Kind = 'gui') OR (Kind = 'root') then
    Result:=TGuiPanel.Create
  else
  if Kind = 'panel' then
    Result:=TGuiPanel.Create
  else
  if Kind = 'propertyinspector' then
    Result:=TGuiPropertyInspector.Create
  else
  if Kind = 'scrollbox' then
    Result:=TGuiScrollBox.Create
  else
  if Kind = 'stackpanel' then
    Result:=TGuiStackPanel.Create
  else
  if Kind = 'gridpanel' then
    Result:=TGuiGridPanel.Create
  else
  if Kind = 'label' then
    Result:=TGuiLabel.Create
  else
  if Kind = 'linklabel' then
    Result:=TGuiLinkLabel.Create
  else
  if Kind = 'icon' then
    Result:=TGuiIcon.Create
  else
  if Kind = 'valuelabel' then
    Result:=TGuiValueLabel.Create
  else
  if Kind = 'notificationcenter' then
    Result:=TGuiNotificationCenter.Create
  else
  if Kind = 'timecodeedit' then
    Result:=TGuiTimecodeEdit.Create
  else
  if Kind = 'curveeditor' then
    Result:=TGuiCurveEditor.Create
  else
  if Kind = 'nodeeditor' then
    Result:=TGuiNodeEditor.Create
  else
  if Kind = 'datagrid' then
    Result:=TGuiDataGrid.Create
  else
  if Kind = 'hotkeyedit' then
    Result:=TGuiHotkeyEdit.Create
  else
  if Kind = 'tagedit' then
    Result:=TGuiTagEdit.Create
  else
  if Kind = 'breadcrumb' then
    Result:=TGuiBreadcrumb.Create
  else
  if Kind = 'commandpalette' then
    Result:=TGuiCommandPalette.Create
  else
  if Kind = 'calendar' then
    Result:=TGuiCalendar.Create
  else
  if Kind = 'datepicker' then
    Result:=TGuiDatePicker.Create
  else
  if Kind = 'timepicker' then
    Result:=TGuiTimePicker.Create
  else
  if Kind = 'fontpicker' then
    Result:=TGuiFontPicker.Create
  else
  if Kind = 'codeeditor' then
    Result:=TGuiCodeEditor.Create
  else
  if Kind = 'chatbox' then
    Result:=TGuiChatBox.Create
  else
  if Kind = 'richtext' then
    Result:=TGuiRichText.Create
  else
  if Kind = 'keyframeeditor' then
    Result:=TGuiKeyframeEditor.Create
  else
  if Kind = 'waveform' then
    Result:=TGuiWaveform.Create
  else
  if Kind = 'xypad' then
    Result:=TGuiXYPad.Create
  else
  if Kind = 'pancontrol' then
    Result:=TGuiPanControl.Create
  else
  if Kind = 'colorwheel' then
    Result:=TGuiColorWheel.Create
  else
  if Kind = 'gradienteditor' then
    Result:=TGuiGradientEditor.Create
  else
  if Kind = 'filebrowser' then
    Result:=TGuiFileBrowser.Create
  else
  if Kind = 'emojipicker' then
    Result:=TGuiEmojiPicker.Create
  else
  if Kind = 'searchedit' then
    Result:=TGuiSearchEdit.Create
  else
  if Kind = 'edit' then
    Result:=TGuiEdit.Create
  else
  if Kind = 'button' then
    Result:=TGuiButton.Create
  else
  if Kind = 'delaybutton' then
    Result:=TGuiDelayButton.Create
  else
  if Kind = 'roundbutton' then
    Result:=TGuiRoundButton.Create
  else
  if Kind = 'segmentedbutton' then
    Result:=TGuiSegmentedButton.Create
  else
  if Kind = 'speedbutton' then
    Result:=TGuiSpeedButton.Create
  else
  if Kind = 'tabbutton' then
    Result:=TGuiTabButton.Create
  else
  if Kind = 'togglebutton' then
    Result:=TGuiToggleButton.Create
  else
  if Kind = 'toggleswitch' then
    Result:=TGuiToggleSwitch.Create
  else
  if (Kind = 'activityindicator') OR (Kind = 'busyindicator') then
    Result:=TGuiActivityIndicator.Create
  else
  if Kind = 'checkbox' then
    Result:=TGuiCheckBox.Create
  else
  if Kind = 'radiobutton' then
    Result:=TGuiRadioButton.Create
  else
  if Kind = 'expander' then
    Result:=TGuiExpander.Create
  else
  if Kind = 'groupbox' then
    Result:=TGuiGroupBox.Create
  else
  if Kind = 'thumbnaillist' then
    Result:=TGuiThumbnailList.Create
  else
  if Kind = 'imagelistbox' then
    Result:=TGuiImageListBox.Create
  else
  if Kind = 'listbox' then
    Result:=TGuiListBox.Create
  else
  if Kind = 'colorpicker' then
    Result:=TGuiColorPicker.Create
  else
  if Kind = 'wheelpicker' then
    Result:=TGuiWheelPicker.Create
  else
  if Kind = 'checklistbox' then
    Result:=TGuiCheckListBox.Create
  else
  if Kind = 'switchlistbox' then
    Result:=TGuiSwitchListBox.Create
  else
  if Kind = 'radiogroup' then
    Result:=TGuiRadioGroup.Create
  else
  if Kind = 'memo' then
    Result:=TGuiMemo.Create
  else
  if Kind = 'treeview' then
    Result:=TGuiTreeView.Create
  else
  if Kind = 'listview' then
    Result:=TGuiListView.Create
  else
  if Kind = 'itemtemplate' then
    Result:=TGuiItemTemplate.Create
  else
  if Kind = 'slider' then
    Result:=TGuiSlider.Create
  else
  if Kind = 'rangeslider' then
    Result:=TGuiRangeSlider.Create
  else
  if Kind = 'knob' then
    Result:=TGuiKnob.Create
  else
  if Kind = 'scrollbar' then
    Result:=TGuiScrollBar.Create
  else
  if Kind = 'progressbar' then
    Result:=TGuiProgressBar.Create
  else
  if Kind = 'dialgauge' then
    Result:=TGuiDialGauge.Create
  else
  if Kind = 'designer' then
    Result:=TGuiDesignerSurface.Create
  else
  if Kind = 'timeline' then
    Result:=TGuiTimeline.Create
  else
  if Kind = 'ledmatrix' then
    Result:=TGuiLEDMatrix.Create
  else
  if Kind = 'segmentdisplay' then
    Result:=TGuiSegmentDisplay.Create
  else
  if Kind = 'vumeter' then
    Result:=TGuiVUMeter.Create
  else
  if Kind = 'scope' then
    Result:=TGuiScope.Create
  else
  if Kind = 'vectoredit' then
    Result:=TGuiVectorEdit.Create
  else
  if Kind = 'transformedit' then
    Result:=TGuiTransformEdit.Create
  else
  if Kind = 'angleedit' then
    Result:=TGuiAngleEdit.Create
  else
  if Kind = 'plot' then
    Result:=TGuiPlot.Create
  else
  if Kind = 'histogram' then
    Result:=TGuiHistogram.Create
  else
  if Kind = 'sparkline' then
    Result:=TGuiSparkline.Create
  else
  if Kind = 'console' then
    Result:=TGuiConsole.Create
  else
  if Kind = 'logview' then
    Result:=TGuiLogView.Create
  else
  if Kind = 'textureviewer' then
    Result:=TGuiTextureViewer.Create
  else
  if Kind = 'messagedialog' then
    Result:=TGuiMessageDialog.Create
  else
  if Kind = 'inputdialog' then
    Result:=TGuiInputDialog.Create
  else
  if Kind = 'progressdialog' then
    Result:=TGuiProgressDialog.Create
  else
  if Kind = 'richtooltip' then
    Result:=TGuiRichToolTip.Create
  else
  if Kind = 'statusindicator' then
    Result:=TGuiStatusIndicator.Create
  else
  if Kind = 'numericedit' then
    Result:=TGuiNumericEdit.Create
  else
  if Kind = 'spinedit' then
    Result:=TGuiSpinEdit.Create
  else
  if Kind = 'imagecombobox' then
    Result:=TGuiImageComboBox.Create
  else
  if Kind = 'combobox' then
    Result:=TGuiComboBox.Create
  else
  if Kind = 'dropdownbutton' then
    Result:=TGuiDropDownButton.Create
  else
  if Kind = 'ribbon' then
    Result:=TGuiRibbon.Create
  else
  if Kind = 'titlebar' then
    Result:=TGuiTitleBar.Create
  else
  if Kind = 'documenttabs' then
    Result:=TGuiDocumentTabs.Create
  else
  if Kind = 'dockspace' then
    Result:=TGuiDockSpace.Create
  else
  if Kind = 'tabcontrol' then
    Result:=TGuiTabControl.Create
  else
  if Kind = 'pageindicator' then
    Result:=TGuiPageIndicator.Create
  else
  if Kind = 'pagecontrol' then
    Result:=TGuiPageControl.Create
  else
  if Kind = 'page' then
    Result:=TGuiPage.Create
  else
  if Kind = 'menubar' then
    Result:=TGuiMenuBar.Create
  else
  if Kind = 'popupmenu' then
    Result:=TGuiPopupMenu.Create
  else
  if Kind = 'toolbar' then
    Result:=TGuiToolBar.Create
  else
  if Kind = 'commandbar' then
    Result:=TGuiCommandBar.Create
  else
  if Kind = 'separator' then
    Result:=TGuiSeparator.Create
  else
  if Kind = 'statusbar' then
    Result:=TGuiStatusBar.Create
  else
  if Kind = 'dialog' then
    Result:=TGuiDialog.Create;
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
  if Mode = 'single' then ARibbon.Mode:=grmSingleRow
  else if Mode = 'tabs' then ARibbon.Mode:=grmTabsOnly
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
          if Assigned(FOnResolveAction) AND (ID <> '') then Command:=FOnResolveAction(ID);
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

procedure TGuiXmlLoader.LoadChildren(AParent: TGuiControl; const ANode: IXMLNode);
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
    end;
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
        if Assigned(Grid) then Grid.AddRow(Values) else Table.AddRow(Values);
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
    for I:=0 to ANode.ChildNodes.Count - 1 do
    begin
      ChildNode:=ANode.ChildNodes[I];
      if ChildNode.NodeType <> ntElement then Continue;
      if NOT SameText(ChildNode.NodeName, 'item') then raise EArgumentException.Create('Thumbnail list expects item children');
      Thumbnails.AddItem(Attr(ChildNode, 'caption', ''), GuiEmptyDrawable).SubText:=Attr(ChildNode, 'subText', '');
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

    if (AParent IS TGuiExpander) AND SameText(ChildNode.NodeName, 'headerActions') then
    begin
      LoadChildren(TGuiExpander(AParent).HeaderActions, ChildNode);
      Continue;
    end;
    Inspector:=nil;
    if (AParent IS TGuiExpander) AND (AParent.Parent IS TGuiPropertyInspector) then
      Inspector:=TGuiPropertyInspector(AParent.Parent);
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
      else AParent.Add(ChildControl);
    except
      ChildControl.Free;
      raise;
    end;
    if Assigned(FOnControlCreated) then
      FOnControlCreated(Self, ChildControl, ChildNode);

    LoadChildren(ChildControl, ChildNode);
  end;
end;

function TGuiXmlLoader.LoadFromFile(const AFileName: String; AParent: TGuiControl): TGuiControl;
var
  Document: IXMLDocument;
begin
  Document:=TXMLDocument.Create(nil);
  Document.LoadFromFile(AFileName);
  Document.Active:=True;

  Result:=CreateControlForNode(Document.DocumentElement);
  try
  ApplyCommonAttributes(Result, Document.DocumentElement);

  if Assigned(AParent) then
    AParent.Add(Result);

  if Assigned(FOnControlCreated) then
    FOnControlCreated(Self, Result, Document.DocumentElement);

  LoadChildren(Result, Document.DocumentElement);
  except
    Result.Free;
    raise;
  end;
end;

function TGuiXmlLoader.LoadFromString(const AXml: String; AParent: TGuiControl): TGuiControl;
var
  Document: IXMLDocument;
begin
  Document:=TXMLDocument.Create(nil);
  Document.LoadFromXML(AXml);
  Document.Active:=True;

  Result:=CreateControlForNode(Document.DocumentElement);
  try
  ApplyCommonAttributes(Result, Document.DocumentElement);

  if Assigned(AParent) then
    AParent.Add(Result);

  if Assigned(FOnControlCreated) then
    FOnControlCreated(Self, Result, Document.DocumentElement);

  LoadChildren(Result, Document.DocumentElement);
  except
    Result.Free;
    raise;
  end;
end;

end.
