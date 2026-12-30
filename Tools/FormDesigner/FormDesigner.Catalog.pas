unit FormDesigner.Catalog;

{ Describes the elements and attributes PasSDL3.GUI.Loader.XML understands.
  KINDS holds what needs a title, a default or an order of its own. All other
  properties come from the loader, so new ones show up by themselves. }

interface

type
  TFormPropKind = (fpkText, fpkName, fpkInteger, fpkFloat, fpkBoolean, fpkEnum, fpkColor, fpkList, fpkSet,
    fpkNumbers, fpkDate, fpkImage, fpkAction, fpkControl, fpkEvent);

  TFormProp = record
  private
    FName: String;
    FTitle: String;
    FDefault: String;
    FSection: String;
    FKind: TFormPropKind;
    FChoices: TArray<String>;
  public
    property Name: String read FName write FName;
    { Shown instead of the name when set. }
    property Title: String read FTitle write FTitle;
    property Default: String read FDefault write FDefault;
    property Section: String read FSection write FSection;
    property Kind: TFormPropKind read FKind write FKind;
    property Choices: TArray<String> read FChoices write FChoices;
  end;

  TFormProps = TArray<TFormProp>;

  TFormKindRole = (
    fkrControl,   // A leaf control.
    fkrContainer, // Children keep their own position.
    fkrFlow,      // The parent decides where its children go.
    fkrPart       // Data such as a column. The loader creates no control for it.
  );

  TFormKind = record
  private
    FGroup: String;
    FKind: String;
    FTitle: String;
    FWidth: Integer;
    FHeight: Integer;
    FRole: TFormKindRole;
    FInitial: TArray<String>;
    FProps: TFormProps;
    FComplete: Boolean;
  public
    property Group: String read FGroup write FGroup;
    property Kind: String read FKind write FKind;
    property Title: String read FTitle write FTitle;
    property Width: Integer read FWidth write FWidth;
    property Height: Integer read FHeight write FHeight;
    property Role: TFormKindRole read FRole write FRole;
    { Attributes given to a new element, as name=value pairs. }
    property Initial: TArray<String> read FInitial write FInitial;
    property Props: TFormProps read FProps write FProps;
  end;

function KindCount: Integer;
function KindAt(AIndex: Integer): TFormKind;
function KindOf(const AKind: String): TFormKind;
function KindKnown(const AKind: String): Boolean;
function KindAccepts(const AParent, AGrandParent, AChild: String): Boolean;
{ Elements that Add creates below the given parent, such as columns. }
function KindItems(const AParent: String; const AGrandParent: String = ''): TArray<String>;
{ Dialogs, popup menus and tool tips, which have no place on the form. }
function KindTray(const AKind: String): Boolean;
{ True for attributes that hold the name or id of another element. }
function IsReference(const AKind, AAttribute: String): Boolean;
{ Those that open on the surface to be designed by themselves. }
function KindOpens(const AKind: String): Boolean;
{ True when the structure lists items of this kind below a heading such as Columns.
  Items of different kinds stay together where their common order counts. }
function KindGrouped(const AParent, AGrandParent, AChild: String): Boolean;
function KindPlural(const AKind: String): String;

implementation

uses
  SysUtils, StrUtils, Generics.Collections, PasSDL3.GUI.Loader.XML, PasSDL3.GUI.Loader.Properties,
  PasSDL3.GUI.Controls.Bars;

const
  { name[:type][=default]. Types: n name, i integer, f float, b boolean, c color,
    l list separated by |, e(a,b,c) choice. No type means text. }
  PLACEMENT = 'x:f y:f width:f height:f align:e(none,top,bottom,left,right,client)=none ' +
    'minWidth:f=0 minHeight:f=0 maxWidth:f=0 maxHeight:f=0';
  BEHAVIOUR = 'visible:b=true enabled:b=true canFocus:b tabStop:b autoSize:b overlayScrollBars:b=false hint tag:i=0 ' +
    'class:e(Window,Surface,Card,Muted,Price,Success,Primary,Quiet) font';

  HOLD = ' autoRepeat:b=false repeatDelay:i=300 repeatInterval:i=100 pressAndHoldInterval:i=800';
  DIRECTION = ' orientation:e(horizontal,vertical)=';
  SLIDE = ' minValue:f=0 maxValue:f=100 value:f=50 stepSize:f=0 snapMode:e(none,always,release)=none live:b=true';
  NUMBER = ' value:f=0 minValue:f=0 maxValue:f decimals:i=2 increment:f=1 defaultValue:f=0 suffix readOnly:b=false placeholder';
  DATES = ' date minDate=0001-01-01 maxDate=9999-12-31 range:b=false endDate disabledDates:l';
  CHECKS = 'items:l states:l itemEnabled:l selectedIndex:i=-1 itemHeight:f=34 allowGrayed:b=false ' +
    'reorderEnabled:b=false showReorderConnector:b=false editable:b=false';
  COMBO = 'items:l columns columnSeparator showSelectedIcon:b=true ' +
    'selectedIndex:i=0 editable:b=false placeholder itemHeight:f dropDownCount:i dropDownWidth:f actionCaption ' +
    'autoComplete:b=false searchCaseSensitive:b=false typeAhead:b=true typeAheadTimeout:i=1000';
  GRID = ' columnLayout:b=false frozenColumns:i=0 frozenRows:i=0';
  DATA_DISPLAY = ' transitionMs:i=0 showDataHints:b=false valueSuffix';
  PLOT = 'samples history:i minValue:f maxValue:f caption compact:b gridRows:i gridColumns:i showEndpoint:b ' +
    'fillAlpha:i dashed:b lineWidth:f sampleIntervalSeconds:i=0' + DATA_DISPLAY;

  { group;kind;title;width;height;role;initial attributes;properties
    Roles: - control, c container, f flow container, p part. An empty group keeps
    the element out of the palette. }
  KINDS: array[0..157] of String = (
    ';gui;Form;640;440;c;;caption unit:e(file,embed)=none',
    ';root;Form;640;440;c;;caption unit:e(file,embed)=none',
    'Standard;label;Label;120;24;-;caption=Label;caption',
    'Standard;button;Button;110;32;-;caption=Button;caption' + HOLD,
    'Standard;edit;Edit;180;32;-;;text placeholder readOnly:b=false',
    'Standard;memo;Memo;240;120;-;;text placeholder readOnly:b=false',
    'Standard;checkbox;Check box;160;28;-;caption=Check box;caption checked:b=false allowGrayed:b=false state:e(unchecked,checked,grayed)',
    'Standard;radiobutton;Radio button;160;28;-;caption=Radio button;caption checked:b=false groupName',
    'Standard;toggleswitch;Toggle switch;52;28;-;;caption checked:b=false',
    'Standard;combobox;Combo box;180;32;-;items=One|Two|Three;' + COMBO,
    'Standard;listbox;List box;200;150;-;items=One|Two|Three;items:l selectedIndex:i=-1 reorderEnabled:b=false showReorderConnector:b=false editable:b=false',
    'Standard;radiogroup;Radio group;180;104;-;items=One|Two|Three;items:l itemIndex:i=0 itemHeight:f=34',
    'Standard;segmentedbutton;Segmented button;240;32;-;items=One|Two|Three;' +
      'items:l selectedIndex:i multiSelect:b=false selected:l itemEnabled:l',
    'Standard;linklabel;Link label;140;24;-;caption=Link;caption',

    'Containers;panel;Panel;240;160;c;;caption',
    'Containers;groupbox;Group box;240;160;c;caption=Group;caption',
    'Containers;scrollbox;Scroll box;240;180;c;;',
    'Containers;stackpanel;Stack panel;200;200;f;spacing=8;orientation:e(horizontal,vertical)=vertical spacing:f autoSizeToContent:b',
    'Containers;gridpanel;Grid panel;260;180;f;columns=2~cellWidth=120~cellHeight=80;columns:i=2 cellWidth:f cellHeight:f ' +
      'columnSpacing:f rowSpacing:f autoSizeToContent:b',
    'Containers;transparentpanel;Transparent panel;240;160;c;;',
    'Containers;frame;Frame;260;180;c;title=Frame;title showHeader:b showFooter:b headerHeight:f footerHeight:f',
    'Containers;splitter;Splitter;6;160;-;align=left;targetControl minTargetSize:f' + DIRECTION,
    'Containers;expander;Expander;240;180;c;caption=Details;' +
      'caption expanded:b=true headerHeight:f contentHeight:f animated:b=false animationDuration:i',
    'Containers;pagecontrol;Page control;360;240;f;;selectedIndex:i=0',
    ';page;Page;360;208;c;caption=Page;caption',
    'Containers;tabcontrol;Tab strip;300;32;-;items=One|Two|Three;' +
      'items:l selectedIndex:i tabHeight:f=32 tabPosition:e(top,bottom)=top tabWidth:f=0 minTabWidth:f=0 autoSizeTabs:b=false ' +
      'itemWidths:l tabEnabled:l dragScroll:b=true flickEnabled:b=true deceleration:f=2500 scrollOffset:f',
    'Containers;toolbar;Tool bar;360;40;f;align=top;spacing:f autoSizeToContent:b',
    'Containers;commandbar;Command bar;360;40;f;align=top;spacing:f autoSizeToContent:b',
    'Containers;icontoolbar;Icon tool bar;360;40;-;align=top;',
    'Containers;statusbar;Status bar;360;28;c;align=bottom;caption',
    'Containers;separator;Separator;200;8;-;;thickness:f=1' + DIRECTION + 'horizontal',
    'Containers;propertyinspector;Property inspector;280;300;f;;labelWidth:f=88 rowHeight:f=30',

    'Buttons;speedbutton;Speed button;110;32;-;caption=Speed;' +
      'caption checkable:b allowAllUp:b=false groupIndex:i=0 down:b=false' + HOLD,
    'Buttons;togglebutton;Toggle button;110;32;-;caption=Toggle;caption' + HOLD,
    'Buttons;tabbutton;Tab button;110;32;-;caption=Tab;caption checkable:b allowAllUp:b=false groupIndex:i down:b=false' + HOLD,
    'Buttons;delaybutton;Delay button;140;36;-;caption=Hold;caption delay:i=3000 checked:b=false' + HOLD,
    'Buttons;roundbutton;Round button;48;48;-;caption=+;caption radius:f=-1' + HOLD,
    'Buttons;dropdownbutton;Drop-down button;150;32;-;caption=Choose;caption' + HOLD,

    'Input;numericedit;Numeric edit;130;32;-;;' + NUMBER,
    'Input;spinedit;Spin edit;130;32;-;;value:i=0 minValue:i=0 maxValue:i=100 increment:i=1 wrap:b=false editable:b readOnly:b=false ' +
      'live:b=false autoRepeat:b=true repeatDelay:i=400 repeatInterval:i=75',
    'Input;slider;Slider;220;28;-;;' + SLIDE + DIRECTION + 'horizontal',
    'Input;rangeslider;Range slider;220;28;-;;minValue:f=0 maxValue:f=100 lowerValue:f=25 upperValue:f=75 stepSize:f=0 live:b=true ' +
      'snapMode:e(none,always,release)=none activeThumb:e(lower,upper)=lower' + DIRECTION + 'horizontal',
    'Input;knob;Knob;80;80;-;;' + SLIDE + ' inputMode:e(circular,horizontal,vertical)=circular startAngle:f=135 endAngle:f=405 ' +
      'dragDistance:f=150 wrap:b=false',
    'Input;searchedit;Search edit;200;32;-;;text placeholder suggestions:l searchDelay:i dropDownCount:i readOnly:b=false',
    'Input;tagedit;Tag edit;260;32;-;;tags:l tagColor:c placeholder suggestions:l searchDelay:i dropDownCount:i',
    'Input;colorpicker;Color picker;160;32;-;;selectedColor:c showAlpha:b=true',
    'Input;datepicker;Date picker;160;32;-;;' + DATES,
    'Input;timepicker;Time picker;160;32;-;;time=00:00:00',
    'Input;calendar;Calendar;280;260;-;;' + DATES,
    'Input;wheelpicker;Wheel picker;120;180;-;items=One|Two|Three;items:l itemIndex:i=0 visibleItemCount:i=5 ' +
      'wrap:e(auto,true,false)=auto flickEnabled:b=true deceleration:f=20 settleDuration:i=150',
    'Game;radialmenu;Radial menu;216;216;-;items=Fire|Ice|Bolt|Wind;items:l selectedIndex:i',
    'Game;carousel;Carousel;224;36;-;items=Low|Medium|High;items:l selectedIndex:i',
    'Game;dialoguechoices;Dialogue choices;320;132;-;items=Trade|Rest|Leave;items:l selectedIndex:i',
    'Game;inventorygrid;Inventory grid;288;144;-;;columns:i=4 slotCount:i=8 selectedIndex:i=0',
    'Game;virtualjoystick;Virtual joystick;180;180;-;;dpad:b=false deadZone:f=0.15',
    'Input;hotkeyedit;Hotkey edit;160;32;-;;shortcut allowDeviceButtons:b=false',
    'Input;timecodeedit;Timecode edit;160;32;-;;timecode frame:i=0 numerator:i=25 denominator:i=1 dropFrame:b=false',
    'Input;angleedit;Angle edit;130;32;-;;wrap:b=true' + NUMBER,
    'Input;vectoredit;Vector edit;260;32;-;;dimensions:i=2 valueX:f=0 valueY:f=0 valueZ:f=0 valueW:f=0',
    'Input;transformedit;Transform edit;300;140;-;;translateX:f=0 translateY:f=0 rotation:f=0 scaleX:f=1 scaleY:f=1 linkedScale:b=true',
    'Input;xypad;XY pad;180;180;-;;valueX:f=0.5 valueY:f=0.5 gridDivisions:i=8 snap:b=false',
    'Input;pancontrol;Pan control;180;32;-;;value:f=0 centerDetent:f=0.045',
    'Input;colorwheel;Color wheel;200;200;-;;selectedColor:c',
    'Input;fontpicker;Font picker;300;220;-;;family=body families:l size:i=18 bold:b=false italic:b=false preview',
    'Input;emojipicker;Emoji picker;320;300;-;;emojiFont recentLimit:i query category:e(smileys,people,nature,food,travel,activities,' +
      'objects,symbols,flags,favourites,recent)=smileys',
    'Input;codeeditor;Code editor;320;200;-;;text indentSize:i=2 plainColor:c keywordColor:c numberColor:c stringColor:c commentColor:c ' +
      'readOnly:b=false',

    'Lists;checklistbox;Check list box;200;140;-;items=One|Two|Three;' + CHECKS,
    'Lists;switchlistbox;Switch list box;220;140;-;items=One|Two|Three;' + CHECKS,
    'Lists;imagelistbox;Image list box;220;160;-;items=One|Two|Three;items:l selectedIndex:i=-1 itemHeight:f ' +
      'reorderEnabled:b=false showReorderConnector:b=false editable:b=false',
    'Lists;imagecombobox;Image combo box;200;32;-;items=One|Two|Three;' + COMBO,
    'Lists;treeview;Tree view;220;200;-;;selectedIndex:i=0 editable:b=false',
    'Lists;listview;List view;320;200;-;;editable:b=false' + GRID,
    'Lists;header;Header;320;30;-;;',
    'Lists;datagrid;Data grid;360;220;-;;readOnly:b=false filter' + GRID,
    'Lists;thumbnaillist;Thumbnail list;320;220;-;;selectedIndex:i=-1 thumbnailWidth:f thumbnailHeight:f subTextHeight:f ' +
      'captionBesideImage:b=false touchScroll:b=false editable:b=false',
    'Lists;itemtemplate;Item template;280;64;-;caption=Item;caption',
    'Lists;breadcrumb;Breadcrumb;280;32;-;items=Home|Folder;items:l',

    'Display;progressbar;Progress bar;220;20;-;value=40;value:f=0 minValue:f=0 maxValue:f=100 showText:b=false reverse:b=false ' +
      'segmentCount:i=0 segmentGap:f=3 showTicks:b=false tickCount:i=0 showThreshold:b=false thresholdValue:f=0 marquee:b=false ' +
      'marqueeInterval:i=1500' + DIRECTION + 'horizontal' + DATA_DISPLAY,
    'Display;activityindicator;Activity indicator;40;40;-;;animate:b=true frameInterval:i=80',
    'Display;statusindicator;Status indicator;160;28;-;caption=Status;caption state:e(offline,ready,busy,warning,error)=offline accent:c compact:b',
    'Display;pageindicator;Page indicator;140;24;-;count=3;count:i=0 selectedIndex:i=0 interactive:b=false dotSize:f=10 spacing:f=8 ' +
      'maxVisibleDots:i=9',
    'Display;valuelabel;Value label;160;28;-;caption=Value;caption',
    'Display;icon;Icon;32;32;-;;caption',
    'Display;image;Image;120;90;-;;texture',
    'Display;vectoranimation;Vector animation;120;120;-;;',
    'Display;ledmatrix;LED matrix;360;60;-;text=READY;text columnCount:i=59 dotShape:e(round,square)=round ' +
      'textAlign:e(left,center,right)=center dotSize:f=0.76 brightness:f=1 glow:f=0.45 autoScroll:b=false scrollSpeed:f=12 ' +
      'showInactive:b=true lampTest:b=false activeColor:c inactiveColor:c displayColor:c',
    'Display;segmentdisplay;Segment display;220;60;-;text=1234;text digitCount:i=6 displayType:e(7,9,14,16)=7 brightness:f=1 ' +
      'segmentThickness:f=0.055 digitSpacing:f=0.12 slant:f=0.07 showInactive:b=true lampTest:b=false',
    'Display;vumeter;VU meter;60;200;-;level=-18;channelCount:i=2 level:f minDecibels:f=-60 maxDecibels:f=0 warningDecibels:f ' +
      'criticalDecibels:f releaseRate:f=24 peakDecayRate:f=18 peakHoldTime:i=1000 segmentCount:i=60 segmentGap:f=1 segmentSize:f ' +
      'tickCount:i=6 channelGap:f=2 channelWidth:f showScale:b=true showPeak:b=true showClip:b=true showClipBorder:b=false ' +
      'clipBorderStyle:e(none,rectangle,rounded) showLimiter:b=false limiterDecibels:f limiterColor:c lowColor:c warningColor:c ' +
      'criticalColor:c peakColor:c trackColor:c unlitColor:c scaleColor:c tickColor:c' + DIRECTION + 'vertical',
    'Display;dialgauge;Dial gauge;160;160;-;caption=Gauge;caption ringWidth:f value:f' + DATA_DISPLAY,
    'Display;scope;Scope;240;140;-;;caption',
    'Display;plot;Plot;260;140;-;samples=1,4,2,6,3;' + PLOT,
    'Display;histogram;Histogram;260;140;-;samples=1,4,2,6,3;' + PLOT,
    'Display;meterbank;Meter bank;320;126;-;values=15,40,70,25,90,55;values segments:i showValues:b trackColor:c fillColor:c' + DATA_DISPLAY,
    'Display;sparkline;Sparkline;160;40;-;samples=1,4,2,6,3;' + PLOT,
    'Display;waveform;Waveform;300;100;-;samples=0,0.4,-0.4,0.8,-0.8,0.3,-0.3,0;samples sampleRate:i=48000',
    'Display;textureviewer;Texture viewer;260;200;-;;showGrid:b=true channel:e(rgba,red,green,blue,alpha)=rgba',

    'Editors;markdown;Markdown;380;240;-;text=# Markdown;text mode:e(static,text,element,source,visual)=text',
    'Editors;richtext;Rich text;300;160;-;;',
    'Editors;chatbox;Chat box;300;260;-;;selectable:b=true showSelection:b=true showTails:b=true showAvatars:b=true ' +
      'showPattern:b=false selectionColor:c incomingColor:c outgoingColor:c senderFont detailFont emojiFont',
    'Editors;logview;Log view;360;180;-;;capacity:i=4096 paused:b=false filter',
    'Editors;console;Console;360;220;-;;commands:l historyLimit:i=100 placeholder',
    'Editors;filebrowser;File browser;420;280;-;;directory view:e(details,thumbnails)=details',
    'Editors;gradienteditor;Gradient editor;320;140;-;;',
    'Editors;curveeditor;Curve editor;300;220;-;;gridDivisions:i=10 snapEnabled:b=false showPreview:b=false previewTime:f=0',
    'Editors;keyframeeditor;Keyframe editor;480;220;-;;duration:i=10000 snapInterval:i=100 playhead:i=0 showCurve:b=true',
    'Editors;nodeeditor;Node editor;420;260;-;;gridSize:i=24 showGrid:b=true',
    'Editors;timeline;Timeline;520;220;-;;duration:i=60000 pixelsPerSecond:f=80 trackHeaderWidth:f=150 rulerHeight:f=32 ' +
      'snapInterval:i=100 snapEnabled:b=true readOnly:b=false playheadTime:i=0 rulerFormat:e(minutes,clock)=minutes ' +
      'thumbnailMode:e(none,left,stretch,tile)=left scrollX:f=0 scrollY:f=0',
    'Editors;designer;Composition designer;420;260;-;;surfaceWidth:f=1920 surfaceHeight:f=1080 gridSize:f=20 snapDistance:f=8 ' +
      'zoom:f=0.35 offsetX:f=20 offsetY:f=20 showRulers:b=false showGuides:b=true showGrid:b=true clampToSurface:b=true ' +
      'readOnly:b=false snapEnabled:b=true zoomToFit:b=false',

    'Windows and menus;menubar;Menu bar;360;30;-;align=top;',
    'Windows and menus;popupmenu;Popup menu;160;30;-;;',
    'Windows and menus;ribbon;Ribbon;480;140;-;align=top;mode:e(expanded,single,tabs)=expanded',
    'Windows and menus;titlebar;Title bar;480;46;f;align=top~caption=Title;caption icon:g iconSize:f=24 captionFontName ' +
      'centerCaption:b=false showTitle:b=true showSearch:b=false appInitial',
    'Windows and menus;documenttabs;Document tabs;360;240;-;;floatScope:e(workspace,desktop)=workspace tabWidth:f headerHeight:f selected',
    'Windows and menus;dockspace;Dock space;420;280;-;;floatScope:e(workspace,desktop)=workspace selected',
    'Windows and menus;dialog;Dialog;360;240;c;title=Dialog~windowMode=movable~standardButtons=ok,cancel~visible=false;title message desktopOnDemand:b=false',
    'Windows and menus;toolwindow;Tool window;220;260;c;title=Tools;title desktopOnDemand:b=false splitHost:o splitEdge:e(top,bottom)=bottom',
    'Windows and menus;messagedialog;Message dialog;360;180;-;title=Message~message=Text~visible=false;title message confirmation:b=false',
    'Windows and menus;inputdialog;Input dialog;360;200;-;title=Input~visible=false;title message value required:b=true numeric:b=false minValue:f maxValue:f',
    'Windows and menus;progressdialog;Progress dialog;360;200;-;title=Progress~visible=false;title message value:f marquee:b=false',
    'Windows and menus;notificationcenter;Notification center;320;200;-;;defaultTimeout:i=4000',
    'Windows and menus;commandpalette;Command palette;420;300;-;;',
    'Windows and menus;richtooltip;Rich tool tip;300;90;-;caption=Tip;caption shortcut titleFont preferredWidth:f=300',

    ';column;Column;0;0;p;caption=Column;caption width:f=120 type:e(text,integer,float,boolean)=text id visible:b=true readOnly:b=false ' +
      'kind:e(text,image,badge,visibility,lock)=text clickable:b',
    ';item;Item;0;0;p;caption=Item;caption subText image:g',
    ';row;Row;0;0;p;;selected:b=false',
    ';node;Node;0;0;p;caption=Node;caption expanded:b=true',
    ';menu;Menu;0;0;p;caption=Menu;caption',
    ';menuitem;Menu item;0;0;p;caption=Item;caption shortcut action:a onClick:v checked:b=false autoCheck:b=false enabled:b=true separator:b=false ' +
      'icon:g',
    ';tool;Tool;0;0;p;caption=Tool~glyph=new;name caption glyph:t group:i=0 action:a onClick:v checkable:b allowAllUp:b down:b groupIndex:i ' +
      'showCaption:b enabled:b=true visible:b=true hint icon:g',
    ';tag;Tag;0;0;p;text=Tag;text color:c',
    ';point;Curve point;0;0;p;time=0.5~value=0.5;time:f=0 value:f=0 mode:e(hold,linear,bezier)=bezier',
    ';marker;Marker;0;0;p;;caption x:f=0 y:f=0 size:f=5 color:c sample:i=0',
    ';entry;Log entry;0;0;p;text=Entry;text level:e(debug,info,warning,error)=info',
    ';polygon;Polygon;0;0;p;points=10,90 50,10 90,90~color=#4090E0;points color:c',
    ';light;Light pass;0;0;p;first=0,0~last=100,100~normal=1,0;start:i=0 duration:i=1000 first last normal width:f=10 radius:f=20 ' +
      'strength:f=1 color:c repeating:b=false',
    ';graphnode;Graph node;0;0;p;caption=Node~x=40~y=40;id caption x:f=0 y:f=0',
    ';input;Input socket;0;0;p;caption=In~type=value;caption type color:c',
    ';output;Output socket;0;0;p;caption=Out~type=value;caption type color:c',
    ';link;Link;0;0;p;;from to output:i=0 input:i=0',
    ';command;Command;0;0;p;caption=Command;id caption shortcut keywords enabled:b=true',
    ';document;Document;0;0;c;caption=Document;id caption modified:b=false visible:b=true minWidth:f=80 minHeight:f=48 target ' +
      'position:e(center,left,right,top,bottom)=center share:f=0.5 autoHide:e(left,right,top,bottom)',
    ';tab;Ribbon tab;0;0;p;caption=Tab;caption keyTip contextual:b=false visible:b=true active:b=false',
    ';group;Ribbon group;0;0;f;caption=Group;name caption priority:i=0',
    ';launcher;Launcher;0;0;p;action=settings;name action:a',
    ';gallery;Gallery;270;0;p;items=One|Two|Three;name items:l width:f=270',
    ';guide;Guide;0;0;p;;orientation:e(horizontal,vertical)=horizontal position:f=0',
    ';element;Element;0;0;p;name=Element~x=100~y=100~width=400~height=300;name caption kind:e(rectangle,text,image)=rectangle x:f=0 y:f=0 ' +
      'width:f=100 height:f=80 font hint locked:b=false visible:b=true selected:b=false preventOverlap:b=false opacity:f=1 ' +
      'imageMode:e(stretch,contain,center,tile)=stretch drawable:g',
    ';br;Line break;0;0;p;;',
    ';notice;Notice;0;0;p;text=Today;text',
    ';opacity;Opacity stop;0;0;p;position=0;position:f value:i=255 mode:e(linear,hold,smooth)=linear',
    ';subtrack;Sub track;0;0;p;caption=Effects;caption kind:e(generic,video,audio,overlay,subtitle,effect,automation)=effect height:f ' +
      'visible:b=true locked:b=false muted:b=false collapsed:b=false hint',
    ';clip;Clip;0;0;p;caption=Clip~start=0~duration=5000;caption start:i=0 duration:i=1000 locked:b=false muted:b=false hint',
    ';key;Key;0;0;p;time=0~value=0;time:i=0 value:f=0 mode:e(bezier,hold,linear)=bezier',
    ';span;Text span;0;0;p;text=Text;text font color:c link underline:b=false',
    ';incoming;Incoming message;0;0;p;text=Hello;text sender time',
    ';outgoing;Outgoing message;0;0;p;text=Hi;text time status:e(none,sent,delivered,read)=none',
    ';color;Color stop;0;0;p;position=0;position:f value:c mode:e(linear,hold,smooth)=linear',
    ';track;Track;0;0;p;caption=Track;caption kind:e(generic,video,audio,overlay,subtitle,effect,automation)=generic height:f ' +
      'visible:b=true locked:b=false muted:b=false collapsed:b=false hint'
  );


var
  Catalog: TArray<TFormKind>;

function ToolGlyphs: TArray<String>;
var
  Prop: TGuiXmlProperty;
begin
  Result:=nil;
  for Prop IN TGuiXmlProperties.List(TGuiToolButton) do
    if Prop.Name = 'glyph' then
      Exit(Prop.Choices);
end;

function ParseProps(const ASpec, ASection: String): TFormProps;
var
  Token, Rest: String;
  Prop: TFormProp;
  P: Integer;
begin
  Result:=nil;
  for Token IN ASpec.Split([' '], TStringSplitOptions.ExcludeEmpty) do
  begin
    Prop:=Default(TFormProp);
    Prop.Section:=ASection;
    Rest:=Token;
    P:=Rest.IndexOf('=');
    if P >= 0 then
    begin
      Prop.Default:=Rest.Substring(P + 1);
      Rest:=Rest.Substring(0, P);
    end;
    P:=Rest.IndexOf(':');
    Prop.Name:=Rest;
    if P >= 0 then
    begin
      Prop.Name:=Rest.Substring(0, P);
      Rest:=Rest.Substring(P + 1);
      case Rest[1] of
        'n': Prop.Kind:=fpkName;
        'i': Prop.Kind:=fpkInteger;
        'f': Prop.Kind:=fpkFloat;
        'b': Prop.Kind:=fpkBoolean;
        'c': Prop.Kind:=fpkColor;
        'l': Prop.Kind:=fpkList;
        'g': Prop.Kind:=fpkImage;
        'a': Prop.Kind:=fpkAction;
        'v': Prop.Kind:=fpkEvent;
        'o': Prop.Kind:=fpkControl;
        't':
        begin
          Prop.Kind:=fpkEnum;
          Prop.Choices:=ToolGlyphs;
        end;
        'e':
        begin
          Prop.Kind:=fpkEnum;
          Prop.Choices:=Rest.Substring(2, Rest.Length - 3).Split([',']);
        end;
      end;
    end;
    Result:=Result + [Prop];
  end;
end;

procedure BuildCatalog;
var
  I: Integer;
  Fields: TArray<String>;
  Entry: TFormKind;
  Name, Own, Common: TFormProps;
  Prop, Other: TFormProp;
  Duplicate: Boolean;
begin
  SetLength(Catalog, Length(KINDS));
  for I:=0 to High(KINDS) do
  begin
    Fields:=KINDS[I].Split([';']);
    Entry:=Default(TFormKind);
    Entry.Group:=Fields[0];
    Entry.Kind:=Fields[1];
    Entry.Title:=Fields[2];
    Entry.Width:=StrToInt(Fields[3]);
    Entry.Height:=StrToInt(Fields[4]);
    case Fields[5][1] of
      'c': Entry.Role:=fkrContainer;
      'f': Entry.Role:=fkrFlow;
      'p': Entry.Role:=fkrPart;
      else Entry.Role:=fkrControl;
    end;
    Entry.Initial:=Fields[6].Split(['~'], TStringSplitOptions.ExcludeEmpty);
    Own:=ParseProps(Fields[7], Entry.Title);
    if Entry.Role = fkrPart then
      Entry.Props:=Own
    else
    begin
      Name:=ParseProps('name:n', Entry.Title);
      Common:=ParseProps(PLACEMENT, 'Placement');
      { Nothing in the tray has a place on the form. The first five are x, y, width, height and align. }
      if KindTray(Entry.Kind) then
      begin
        Delete(Common, 4, 1);
        Delete(Common, 0, 2);
      end;
      { A document fills its place in the dock space. }
      if Entry.Kind = 'document' then
        Common:=nil;
      Entry.Props:=Name;
      { A vector edit shares x and y with its position. Show them once. }
      for Prop IN Own do
      begin
        Duplicate:=False;
        for Other IN Common do
          Duplicate:=Duplicate OR (Other.Name = Prop.Name);
        if NOT Duplicate then
          Entry.Props:=Entry.Props + [Prop];
      end;
      Entry.Props:=Entry.Props + Common;
      if Entry.Kind <> 'document' then
        Entry.Props:=Entry.Props + ParseProps(BEHAVIOUR, 'Behaviour');
    end;
    Catalog[I]:=Entry;
  end;
end;

function Section(const AProp: TGuiXmlProperty; const ATitle: String): String;
const
  LOOK = '|backgroundcolor|textcolor|texthorizontalalign|textverticalalign|textoffset|cursor|caption|';
  BORDER = '|bevel|bevelwidth|borderwidth|bordercolor|style.cornerradius|style.bordercolor|style.hoverbordercolor|' +
    'style.checkedbordercolor|style.focusedbordercolor|style.sunken|style.classicedges|style.surfacehighlight|style.inputunderline|' +
    'style.popupshadow|';
  WINDOW = '|windowmode|titlebuttons|showtitlebar|titlebarheight|movable|resizable|windowstate|floatscope|desktopondemand|standardbuttons|';
var
  Name: String;

  function Listed(const AList: String): Boolean;
  begin
    Result:=Pos('|' + Name + '|', AList) > 0;
  end;

begin
  Name:=LowerCase(AProp.Name);
  if AProp.Kind = gxkEvent then
    Exit('Events');
  if Listed(BORDER) then
    Exit('Border and bevel');
  if (AProp.Owner = 'TGuiForm') OR ((AProp.Owner = 'TGuiDialog') AND Listed(WINDOW)) then
    Exit('Window');
  if Name.StartsWith('style.scroll') then
    Exit('Scroll bar');
  if Name.StartsWith('style.slider') OR (Name = 'style.track') OR (Name = 'style.thumb') then
    Exit('Slider');
  if Name.StartsWith('style.') then
  begin
    if AProp.Kind = gxkImage then
      Exit('Background images');
    if AProp.Kind = gxkColor then
      Exit('State colors');
    Exit('Focus and selection');
  end;
  if AProp.Owner <> 'TGuiControl' then
    Exit(ATitle);
  if Listed(LOOK) then
    Exit('Appearance');
  if (AProp.Name = 'anchors') OR (AProp.Name = 'margin') OR (AProp.Name = 'padding') then
    Exit('Placement');
  Result:='Behaviour';
end;

{ Adds what the loader can set and KINDS does not mention. }
procedure Complete(var AEntry: TFormKind);
const
  SECTIONS: array[0..11] of String = ('', 'Window', 'Placement', 'Behaviour', 'Appearance', 'Border and bevel', 'State colors',
    'Background images', 'Scroll bar', 'Slider', 'Focus and selection', 'Events');
  KIND_OF: array[TGuiXmlPropertyKind] of TFormPropKind = (fpkText, fpkInteger, fpkFloat, fpkBoolean, fpkEnum, fpkSet, fpkColor,
    fpkList, fpkDate, fpkNumbers, fpkImage, fpkAction, fpkControl, fpkEvent);
var
  Known: TDictionary<String, Integer>;
  All, Sorted: TFormProps;
  Prop: TFormProp;
  Found: TGuiXmlProperty;
  Name: String;
  I: Integer;
begin
  if NOT Assigned(TGuiXmlLoader.ElementClass(AEntry.Kind)) then
    Exit;
  Known:=TDictionary<String, Integer>.Create;
  try
    All:=AEntry.Props;
    for I:=0 to High(All) do
      Known.AddOrSetValue(LowerCase(All[I].Name), I);
    { A second name for the caption, and state that a file cannot hold. }
    Known.TryAdd('text', -1);
    Known.TryAdd('droppeddown', -1);
    { The control has a border width and a text offset of its own. }
    Known.TryAdd('style.borderwidth', -1);
    Known.TryAdd('style.textoffset', -1);
    if Known['text'] >= 0 then
      Known.TryAdd('caption', -1);
    if KindTray(AEntry.Kind) then
    begin
      Known.TryAdd('align', -1);
      Known.TryAdd('anchors', -1);
    end;
    if AEntry.Kind = 'titlebar' then
    begin
      { The window sets these while it runs. }
      Known.TryAdd('active', -1);
      Known.TryAdd('maximized', -1);
      Known.TryAdd('nativehot', -1);
      Known.TryAdd('oncommand', -1);
      Known.TryAdd('onrelease', -1);
    end;
    { These buttons hold in their own way and refuse the general settings. }
    if (AEntry.Kind = 'delaybutton') OR (AEntry.Kind = 'segmentedbutton') then
    begin
      Known.TryAdd('autorepeat', -1);
      Known.TryAdd('onpressandhold', -1);
    end;
    if AEntry.Kind = 'hotkeyedit' then
      Known.TryAdd('key', -1);
    for Found IN TGuiXmlProperties.List(TGuiXmlLoader.ElementClass(AEntry.Kind)) do
    begin
      if Known.TryGetValue(LowerCase(Found.Name), I) then
      begin
        { The loader knows best which properties take an image or a control. }
        if (I >= 0) AND (Found.Kind IN [gxkImage, gxkControl]) then
          All[I].Kind:=KIND_OF[Found.Kind];
        Continue;
      end;
      Prop:=Default(TFormProp);
      Prop.Name:=Found.Name;
      Prop.Kind:=KIND_OF[Found.Kind];
      Prop.Choices:=Found.Choices;
      Prop.Section:=Section(Found, AEntry.Title);
      { Colors that exist both for the control and for its normal state. }
      if SameText(Found.Name, 'style.backgroundColor') then
        Prop.Title:='Normal background'
      else
      if SameText(Found.Name, 'style.borderColor') then
        Prop.Title:='Normal border'
      else
      if SameText(Found.Name, 'style.textColor') then
        Prop.Title:='Normal text'
      else
      if SameText(Found.Name, 'style.popupShadow') then
        Prop.Title:='Shadow';
      All:=All + [Prop];
    end;
    Sorted:=nil;
    for Name IN SECTIONS do
      for Prop IN All do
        if (Prop.Section = Name) OR ((Name = '') AND (Prop.Section = AEntry.Title)) then
          Sorted:=Sorted + [Prop];
    AEntry.Props:=Sorted;
  finally
    Known.Free;
  end;
end;

function KindCount: Integer;
begin
  Result:=Length(Catalog);
end;

function KindAt(AIndex: Integer): TFormKind;
begin
  Result:=Catalog[AIndex];
end;

function KindIndex(const AKind: String): Integer;
begin
  Result:=High(Catalog);
  while (Result >= 0) AND NOT SameText(Catalog[Result].Kind, AKind) do
    Dec(Result);
end;

function KindOf(const AKind: String): TFormKind;
var
  I: Integer;
begin
  Result:=Default(TFormKind);
  I:=KindIndex(AKind);
  if I >= 0 then
  begin
    if NOT Catalog[I].FComplete then
    begin
      Catalog[I].FComplete:=True;
      Complete(Catalog[I]);
    end;
    Exit(Catalog[I]);
  end;
  Result.Kind:=AKind;
  Result.Title:=AKind;
  Result.Role:=fkrPart;
  if NOT KindKnown(AKind) then
    Exit;
  Result.Role:=fkrControl;
  Result.Props:=ParseProps('name:n caption', AKind) + ParseProps(PLACEMENT, 'Placement') + ParseProps(BEHAVIOUR, 'Behaviour');
  Complete(Result);
end;

function KindKnown(const AKind: String): Boolean;
var
  I: Integer;
begin
  I:=KindIndex(AKind);
  Result:=((I >= 0) AND (Catalog[I].Role <> fkrPart)) OR Assigned(TGuiXmlLoader.ElementClass(AKind));
end;

function IsReference(const AKind, AAttribute: String): Boolean;
var
  Prop: TFormProp;
begin
  Result:=IndexText(AKind + '.' + AAttribute, ['document.target', 'dockspace.selected', 'documenttabs.selected', 'link.from', 'link.to']) >= 0;
  if NOT Result then
    for Prop IN KindOf(AKind).Props do
      if (Prop.Kind = fpkControl) AND (Prop.Name = AAttribute) then
        Exit(True);
end;

function KindAccepts(const AParent, AGrandParent, AChild: String): Boolean;
var
  Item: String;
begin
  Result:=False;
  for Item IN KindItems(AParent, AGrandParent) do
    if SameText(Item, AChild) then
      Exit(True);
  if KindTray(AChild) then
    Exit(SameText(AParent, 'gui') OR SameText(AParent, 'root'));
  if SameText(AParent, 'pagecontrol') OR SameText(AParent, 'propertyinspector') OR SameText(AChild, 'page') OR
    SameText(AChild, 'gui') OR SameText(AChild, 'root') OR (KindOf(AChild).Role = fkrPart) then
    Exit;
  if SameText(AParent, 'titlebar') AND SameText(AChild, 'titlebar') then
    Exit;
  { A group belongs to a ribbon tab and a document to its tabs. }
  if SameText(AChild, 'group') OR SameText(AChild, 'document') then
    Exit;
  { Sections of a property inspector turn their children into labelled rows. }
  if SameText(AParent, 'expander') AND SameText(AGrandParent, 'propertyinspector') then
    Exit('|edit|numericedit|angleedit|colorpicker|toggleswitch|segmentedbutton|'.Contains('|' + LowerCase(AChild) + '|'));
  Result:=KindOf(AParent).Role IN [fkrContainer, fkrFlow];
end;

function KindItems(const AParent, AGrandParent: String): TArray<String>;
const
  OWNERS: array[0..36] of String = ('titlebar=menubar,icontoolbar,button,image,searchedit',
    'pagecontrol=page', 'propertyinspector=expander', 'listview=column,row', 'datagrid=column,row',
    'imagelistbox=column', 'header=column', 'thumbnaillist=item', 'treeview=node', 'node=node', 'menubar=menu', 'menu=menuitem',
    'popupmenu=menuitem', 'menuitem=menuitem', 'icontoolbar=tool', 'tagedit=tag', 'richtext=span,br', 'chatbox=incoming,outgoing,notice',
    'gradienteditor=color,opacity', 'curveeditor=point', 'scope=marker', 'waveform=marker', 'logview=entry',
    'vectoranimation=polygon,light', 'nodeeditor=graphnode,link', 'graphnode=input,output', 'commandpalette=command',
    'documenttabs=document', 'dockspace=document', 'ribbon=tab', 'tab=group', 'group=button,launcher,gallery', 'designer=element,guide',
    'timeline=track', 'keyframeeditor=track', 'track@timeline=clip,subtrack', 'track@keyframeeditor=key');
var
  Entry, Owner: String;
begin
  Result:=nil;
  if SameText(AParent, 'subtrack') then
    Exit(TArray<String>.Create('clip'));
  Owner:=LowerCase(AParent);
  if Owner = 'track' then
    Owner:=Owner + '@' + LowerCase(AGrandParent);
  for Entry IN OWNERS do
    if Entry.StartsWith(Owner + '=') then
      Exit(Entry.Substring(Length(Owner) + 1).Split([','], TStringSplitOptions.ExcludeEmpty));
end;

function KindTray(const AKind: String): Boolean;
begin
  Result:=KindOpens(AKind) OR SameText(AKind, 'richtooltip');
end;

function KindOpens(const AKind: String): Boolean;
begin
  Result:=SameText(AKind, 'dialog') OR SameText(AKind, 'messagedialog') OR SameText(AKind, 'inputdialog') OR
    SameText(AKind, 'progressdialog') OR SameText(AKind, 'popupmenu');
end;

function KindGrouped(const AParent, AGrandParent, AChild: String): Boolean;
var
  Items: TArray<String>;
  Item: String;
begin
  Result:=False;
  Items:=KindItems(AParent, AGrandParent);
  if (Length(Items) < 2) OR SameText(AParent, 'titlebar') OR SameText(AParent, 'group') OR SameText(AParent, 'richtext') OR
    SameText(AParent, 'chatbox') then
    Exit;
  for Item IN Items do
    Result:=Result OR SameText(Item, AChild);
end;

function KindPlural(const AKind: String): String;
begin
  Result:=KindOf(AKind).Title;
  if Result.EndsWith('s') then
    Result:=Result + 'es'
  else
    Result:=Result + 's';
end;

initialization
  BuildCatalog;

end.
