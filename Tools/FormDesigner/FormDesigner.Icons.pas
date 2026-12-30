unit FormDesigner.Icons;

{ Small vector icons for the elements of a form. They follow the theme colors and
  stay sharp at every display scale. }

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.Canvas;

procedure DrawKindIcon(ACanvas: TGuiCanvas; const R: TGuiRect; const AKind: String; const AInk, AAccent: TGuiColor);
function HasKindIcon(const AKind: String): Boolean;

implementation

uses
  SysUtils, Generics.Collections;

type
  TIconShape = record
  private
    FCode: Char;
    FNumbers: TArray<Single>;
  end;

const
  { Shapes on a grid of 16 by 16. Lower case draws in the text color, upper case
    in the accent color: r x,y,w,h frame, f filled rectangle, l x1,y1,x2,y2 line,
    c x,y,radius circle, d disc, o x,y,w,h,radius rounded frame. }
  ICONS_SOURCE: array[0..158] of String = (
    'gui=r1,2,14,12 F1,2,14,3',
    'root=r1,2,14,12 F1,2,14,3',
    'label=l3,13,8,3 l8,3,13,13 L5,10,11,10',
    'button=o1,4,14,8,2 F4,7,8,2',
    'edit=r1,4,14,8 L4,6,4,10',
    'memo=r1,2,14,12 l4,5,12,5 l4,8,12,8 L4,11,9,11',
    'checkbox=r2,2,12,12 L5,8,7,11 L7,11,12,5',
    'radiobutton=c8,8,6 D8,8,3',
    'toggleswitch=o1,4,14,8,4 D11,8,3',
    'combobox=r1,4,14,8 L9,7,11,9 L11,9,13,7',
    'listbox=r2,1,12,14 F4,3,8,3 l4,8,12,8 l4,11,12,11',
    'radiogroup=c4,4,2.5 D4,4,1 c4,11,2.5 l8,4,14,4 l8,11,14,11',
    'segmentedbutton=r1,4,14,8 F1,4,5,8 l10,4,10,12',
    'linklabel=L2,8,14,8 L2,11,14,11 l10,2,14,2 l14,2,14,6 l14,2,9,7',
    'panel=r1,2,14,12',
    'transparentpanel=l1,2,4,2 l7,2,10,2 l13,2,15,2 l1,14,4,14 l7,14,10,14 l13,14,15,14 l1,2,1,5 l1,8,1,11 l15,2,15,5 l15,8,15,11',
    'frame=r1,1,14,14 F1,1,14,3 f1,12,14,3',
    'groupbox=l1,4,3,4 l9,4,15,4 l1,4,1,14 l15,4,15,14 l1,14,15,14 L4,4,8,4',
    'scrollbox=r1,2,14,12 F12,4,2,5',
    'stackpanel=r2,1,12,3 r2,6,12,3 R2,11,12,3',
    'gridpanel=r1,1,6,6 r9,1,6,6 r1,9,6,6 R9,9,6,6',
    'splitter=r1,2,5,12 r10,2,5,12 L8,2,8,14',
    'expander=r1,2,14,12 l1,6,15,6 L3,3,5,5 L5,5,7,3',
    'pagecontrol=r1,5,14,9 F1,2,5,3 r6,2,5,3',
    'page=r2,1,12,14 L5,4,11,4',
    'tabcontrol=F1,5,5,6 r6,5,5,6 l11,11,15,11',
    'toolbar=r1,4,14,8 F3,6,3,4 f8,6,2,4 f12,6,2,4',
    'icontoolbar=r1,4,14,8 D4,8,1.8 d8,8,1.8 d12,8,1.8',
    'commandbar=r1,4,14,8 F3,7,4,2 l9,5,9,11 f11,7,3,2',
    'statusbar=r1,1,14,14 F1,11,14,4',
    'separator=L1,8,15,8',
    'propertyinspector=r1,1,14,14 l7,1,7,15 L9,4,13,4 L9,8,13,8 l1,6,15,6 l1,10,15,10',
    'header=r1,4,14,7 l6,4,6,11 l11,4,11,11 L2,7,5,7',
    'speedbutton=o1,4,14,8,2 L8,5,6,8 L6,8,10,8 L10,8,8,11',
    'togglebutton=o1,4,14,8,2 F2,5,6,6',
    'tabbutton=l1,12,3,4 l3,4,13,4 l13,4,15,12 L1,12,15,12',
    'delaybutton=o1,4,14,8,2 F2,9,8,2',
    'roundbutton=c8,8,6.5 L8,5,8,11 L5,8,11,8',
    'dropdownbutton=o1,4,14,8,2 l10,4,10,12 L11,7,12.5,9 L12.5,9,14,7',
    'numericedit=r1,4,14,8 L5,6,5,10 L4,7,5,6 l8,10,11,10 l8,6,11,6 l11,6,11,8 l11,8,8,10',
    'spinedit=r1,4,14,8 l10,4,10,12 L11,7,12.5,5 L12.5,5,14,7 L11,9,12.5,11 L12.5,11,14,9',
    'slider=l1,8,15,8 D6,8,3',
    'rangeslider=l1,8,15,8 D5,8,2.5 D11,8,2.5 L5,8,11,8',
    'knob=c8,8,6 L8,8,11,4',
    'searchedit=c7,7,4.5 L10,10,14,14',
    'tagedit=o1,5,6,6,3 O8,5,7,6,3',
    'colorpicker=r1,4,14,8 F3,6,5,4 l10,7,11.5,9 l11.5,9,13,7',
    'datepicker=r1,3,14,11 F1,3,14,3 f4,8,2,2 f8,8,2,2',
    'timepicker=c8,8,6.5 L8,4,8,8 L8,8,11,9',
    'calendar=r1,2,14,13 F1,2,14,3 f3,7,2,2 f7,7,2,2 f11,7,2,2 f3,11,2,2 f7,11,2,2',
    'wheelpicker=r3,1,10,14 F3,6,10,4 l6,3,10,3 l6,13,10,13',
    'radialmenu=c8,8,7 l3,3,13,13 l3,13,13,3 D8,8,3',
    'carousel=L4,5,1,8 L1,8,4,11 L12,5,15,8 L15,8,12,11 r6,4,4,8',
    'inventorygrid=R1,1,6,6 r9,1,6,6 r1,9,6,6 r9,9,6,6',
    'virtualjoystick=c8,8,7 D10,6,4',
    'dialoguechoices=L1,3,4,5 L4,5,1,7 R6,3,9,4 r6,9,9,4',
    'hotkeyedit=o1,3,6,6,1 o9,3,6,6,1 O4,10,8,5,1',
    'timecodeedit=r1,4,14,8 D5,7,0.8 D5,9.5,0.8 D10,7,0.8 D10,9.5,0.8',
    'angleedit=l2,13,14,13 l2,13,11,3 L8,13,6.5,9',
    'vectoredit=r1,4,6,8 r9,4,6,8 L3,8,5,8 L11,8,13,8',
    'transformedit=r5,5,6,6 L8,1,8,4 L8,12,8,15 L1,8,4,8 L12,8,15,8',
    'xypad=r1,1,14,14 l8,1,8,15 l1,8,15,8 D11,5,2',
    'pancontrol=l1,8,15,8 l8,4,8,12 D11,8,2.5',
    'colorwheel=c8,8,6.5 D8,4,1.5 d5,10,1.5 d11,10,1.5',
    'fontpicker=l2,13,6,3 l6,3,10,13 l4,10,8,10 L11,8,14,8 L14,8,14,13 L11,11,14,11',
    'emojipicker=c8,8,6.5 D6,6,1 D10,6,1 l5,10,8,12 l8,12,11,10',
    'codeeditor=l5,4,1,8 l1,8,5,12 l11,4,15,8 l15,8,11,12 L9,3,7,13',
    'checklistbox=r1,2,4,4 L2,4,3,5 L3,5,5,2 l7,4,15,4 r1,10,4,4 l7,12,15,12',
    'switchlistbox=l1,4,8,4 O9,2,6,4,2 l1,12,8,12 o9,10,6,4,2',
    'imagelistbox=F1,2,4,4 l7,4,15,4 f1,10,4,4 l7,12,15,12',
    'imagecombobox=r1,4,14,8 F3,6,4,4 l10,7,11.5,9 l11.5,9,13,7',
    'treeview=f1,1,4,3 l3,4,3,13 l3,8,7,8 l3,13,7,13 F8,6,6,3 F8,12,6,3',
    'listview=r1,2,14,12 F1,2,14,3 l6,2,6,14 l1,9,15,9',
    'datagrid=r1,2,14,12 l1,6,15,6 l1,10,15,10 l6,2,6,14 l11,2,11,14 F6,6,5,4',
    'thumbnaillist=F1,1,6,5 f9,1,6,5 l1,8,7,8 l9,8,15,8 f1,10,6,4 f9,10,6,4',
    'itemtemplate=r1,3,14,10 F3,5,4,6 l9,6,13,6 l9,10,12,10',
    'breadcrumb=f1,7,3,2 L6,5,8,8 L8,8,6,11 f9,7,3,2 L13,5,15,8 L15,8,13,11',
    'progressbar=r1,5,14,6 F2,6,8,4',
    'activityindicator=d8,2,1.4 d13,6,1.2 d13,11,1 D3,11,1.6 D3,5,1.6 d8,14,1',
    'busyindicator=d8,2,1.4 d13,6,1.2 d13,11,1 D3,11,1.6 D3,5,1.6 d8,14,1',
    'statusindicator=D4,8,3 l9,8,15,8',
    'pageindicator=d3,8,1.6 D8,8,2.2 d13,8,1.6',
    'valuelabel=l1,8,6,8 L9,5,14,5 L9,8,14,8 L9,11,12,11',
    'icon=o2,2,12,12,2 D8,8,3',
    'image=r1,2,14,12 D5,6,1.5 l2,13,7,8 l7,8,9,10 l9,10,11,7 l11,7,14,12',
    'vectoranimation=l2,13,8,2 l8,2,14,13 l14,13,2,13 L6,10,11,10 L11,10,9,8',
    'ledmatrix=d3,4,1.3 D8,4,1.3 d13,4,1.3 D3,8,1.3 D8,8,1.3 D13,8,1.3 d3,12,1.3 D8,12,1.3 d13,12,1.3',
    'segmentdisplay=L5,2,11,2 L4,3,4,7 l12,3,12,7 L5,8,11,8 l4,9,4,13 L12,9,12,13 L5,14,11,14',
    'vumeter=f3,8,3,6 F3,2,3,2 f3,5,3,2 f9,5,3,9 F9,2,3,2',
    'dialgauge=l2,12,3,7 l3,7,8,3 l8,3,13,7 l13,7,14,12 L8,12,11,6',
    'scope=c8,8,6.5 l8,2,8,14 l2,8,14,8 L8,8,12,4',
    'plot=l2,2,2,14 l2,14,15,14 L3,11,6,6 L6,6,9,9 L9,9,14,3',
    'histogram=l1,14,15,14 f2,9,3,5 F6,4,3,10 f10,7,3,7',
    'meterbank=L2,13,2,7 L6,13,6,2 L10,13,10,9 L14,13,14,5',
    'sparkline=L1,10,4,6 L4,6,7,11 L7,11,10,4 L10,4,15,8',
    'waveform=l2,7,2,9 l4,5,4,11 L6,2,6,14 L8,4,8,12 l10,6,10,10 l12,3,12,13 l14,7,14,9',
    'textureviewer=r1,1,14,14 f2,2,4,4 F6,6,4,4 f10,2,4,4 f2,10,4,4 f10,10,4,4',
    'menubar=r1,2,14,4 F2,3,4,2 r2,6,8,8 l4,9,8,9 l4,11,8,11',
    'popupmenu=r3,1,10,14 F3,3,10,3 l5,8,11,8 l5,11,11,11',
    'titlebar=r1,2,14,12 F1,2,14,4 l12,3,14,5 l14,3,12,5',
    'ribbon=r1,2,14,12 F2,2,4,2 l1,5,15,5 f3,7,3,5 f8,7,2,2 f8,10,2,2 f12,7,2,5',
    'documenttabs=r1,5,14,9 F1,2,6,3 l9,3,11,3',
    'dockspace=r1,1,14,14 l6,1,6,15 l6,10,15,10 F7,2,7,7',
    'dialog=r1,3,14,10 F1,3,14,3 f9,9,4,2',
    'toolwindow=r2,2,12,12 F2,2,12,2 l4,7,12,7 l4,10,12,10',
    'messagedialog=r1,2,14,9 l5,11,5,14 l5,14,8,11 L8,4,8,7 D8,9,0.8',
    'inputdialog=r1,3,14,10 F1,3,14,2 r3,7,10,3',
    'progressdialog=r1,3,14,10 F1,3,14,2 r3,8,10,2 F3,8,6,2',
    'richtooltip=o1,2,14,9,2 l6,11,8,14 l8,14,10,11 L4,5,12,5 l4,8,10,8',
    'notificationcenter=l4,11,4,7 l4,7,8,3 l8,3,12,7 l12,7,12,11 l2,11,14,11 D8,13,1.5',
    'commandpalette=r1,2,14,12 L3,5,5,7 L5,7,3,9 l7,9,12,9',
    'markdown=r1,3,14,10 L3,10,3,6 L3,6,6,9 L6,9,9,6 L9,6,9,10 l12,6,12,10 l10,8,12,10 l12,10,14,8',
    'richtext=L2,3,8,3 L5,3,5,8 l10,4,14,4 l10,8,14,8 l2,11,14,11 l2,14,10,14',
    'chatbox=o1,1,10,6,2 O5,9,10,6,2',
    'logview=r1,2,14,12 D4,5,1 l6,5,12,5 d4,8,1 l6,8,13,8 d4,11,1 l6,11,11,11',
    'console=r1,2,14,12 L3,5,6,8 L6,8,3,11 l8,11,12,11',
    'filebrowser=l1,4,1,13 l1,13,15,13 l15,13,15,5 l15,5,8,5 l8,5,6,3 l6,3,1,3 L4,9,12,9',
    'gradienteditor=r1,4,14,5 F2,5,4,3 f10,5,4,3 L4,14,4,11 L12,14,12,11',
    'curveeditor=r1,1,14,14 L2,13,6,11 L6,11,9,5 L9,5,14,3 D7.5,8,1.5',
    'keyframeeditor=l1,5,15,5 l1,11,15,11 D4,5,2 D11,5,2 D7,11,2',
    'nodeeditor=r1,2,5,5 r10,9,5,5 L6,4,10,11',
    'timeline=l1,2,15,2 F2,5,7,3 f10,5,4,3 f4,10,8,3 L7,1,7,15',
    'designer=r3,3,10,10 F2,2,2,2 F12,2,2,2 F2,12,2,2 F12,12,2,2',
    'column=r5,1,6,14 F5,1,6,3',
    'row=r1,5,14,6 F1,5,4,6',
    'item=F2,6,3,3 l7,8,14,8',
    'node=F2,6,3,3 l7,8,14,8',
    'graphnode=r3,3,10,10 F3,3,10,3 D3,9,1.5 D13,9,1.5',
    'input=D4,8,2.5 l8,8,14,8',
    'output=l2,8,8,8 D12,8,2.5',
    'link=d3,12,2 d13,4,2 L4,11,12,5',
    'menu=r1,4,14,8 F3,7,7,2',
    'menuitem=l3,8,13,8 L1,8,2,8',
    'tool=o2,2,12,12,2 D8,8,2.5',
    'tag=O2,5,12,6,3',
    'point=c8,8,5 D8,8,2',
    'marker=l8,2,8,14 l2,8,14,8 D8,8,2.5',
    'entry=D3,8,1.5 l6,8,14,8',
    'polygon=l8,2,14,7 l14,7,11,14 l11,14,5,14 l5,14,2,7 L2,7,8,2',
    'track=r1,5,14,6 F3,7,6,2',
    'subtrack=r4,6,11,4 F6,7,4,2',
    'clip=F3,5,10,6',
    'key=l8,3,13,8 l13,8,8,13 l8,13,3,8 L3,8,8,3',
    'span=l2,5,14,5 L2,9,9,9',
    'incoming=o1,3,10,8,2 L3,7,9,7',
    'outgoing=O5,3,10,8,2 l7,7,13,7',
    'color=r4,2,8,8 F5,3,6,6 l8,10,8,14',
    'opacity=r4,2,8,8 f4,2,4,4 f8,6,4,4 l8,10,8,14',
    'light=D8,8,3 l8,1,8,3 l8,13,8,15 l1,8,3,8 l13,8,15,8',
    'command=r1,4,14,8 L3,6,5,8 L5,8,3,10 l7,10,11,10',
    'launcher=l2,2,2,13 l2,13,13,13 L6,6,11,11 L11,11,11,7 L11,11,7,11',
    'gallery=r1,4,14,8 F3,6,3,4 f7,6,3,4 l11,4,11,12',
    'guide=L8,1,8,4 L8,6,8,10 L8,12,8,15 l1,8,5,8 l11,8,15,8',
    'br=l13,3,13,9 l13,9,3,9 L3,9,6,6 L3,9,6,12',
    'notice=l1,8,4,8 L6,8,10,8 l12,8,15,8',
    'document=l3,1,10,1 l10,1,13,4 l13,4,13,15 l13,15,3,15 l3,15,3,1 L5,7,11,7',
    'tab=l1,12,3,4 l3,4,13,4 l13,4,15,12 L1,12,15,12',
    'group=r1,2,14,12 L4,11,12,11',
    'element=r2,3,12,10 F1,2,2,2 F13,12,2,2'
  );

var
  Icons: TDictionary<String, TArray<TIconShape>>;

procedure LoadIcons;
var
  Entry, Token, Number: String;
  Parts: TArray<String>;
  Shape: TIconShape;
  Shapes: TArray<TIconShape>;
begin
  Icons:=TDictionary<String, TArray<TIconShape>>.Create;
  for Entry IN ICONS_SOURCE do
  begin
    Parts:=Entry.Split(['=']);
    Shapes:=nil;
    for Token IN Parts[1].Split([' ']) do
    begin
      Shape:=Default(TIconShape);
      Shape.FCode:=Token[1];
      for Number IN Token.Substring(1).Split([',']) do
        Shape.FNumbers:=Shape.FNumbers + [StrToFloat(Number, TFormatSettings.Invariant)];
      Shapes:=Shapes + [Shape];
    end;
    Icons.Add(Parts[0], Shapes);
  end;
end;

function HasKindIcon(const AKind: String): Boolean;
begin
  Result:=Icons.ContainsKey(LowerCase(AKind));
end;

procedure DrawKindIcon(ACanvas: TGuiCanvas; const R: TGuiRect; const AKind: String; const AInk, AAccent: TGuiColor);
var
  Shapes: TArray<TIconShape>;
  Shape: TIconShape;
  Color: TGuiColor;
  Scale: Single;
  N: TArray<Single>;

  function X(AValue: Single): Single;
  begin
    Result:=R.Left + AValue * Scale;
  end;

  function Y(AValue: Single): Single;
  begin
    Result:=R.Top + AValue * Scale;
  end;

begin
  if NOT Icons.TryGetValue(LowerCase(AKind), Shapes) then
    Shapes:=Icons['panel'];
  Scale:=R.Width / 16;
  for Shape IN Shapes do
  begin
    N:=Shape.FNumbers;
    Color:=AInk;
    if CharInSet(Shape.FCode, ['A'..'Z']) then
      Color:=AAccent;
    case Shape.FCode of
      'r', 'R': ACanvas.DrawBorder(GuiRect(X(N[0]), Y(N[1]), N[2] * Scale, N[3] * Scale), 1, Color);
      'f', 'F': ACanvas.FillRect(GuiRect(X(N[0]), Y(N[1]), N[2] * Scale, N[3] * Scale), Color);
      'l', 'L': ACanvas.DrawLine(GuiPoint(X(N[0]), Y(N[1])), GuiPoint(X(N[2]), Y(N[3])), 1.2, Color);
      'o', 'O': ACanvas.DrawRoundedBorder(GuiRect(X(N[0]), Y(N[1]), N[2] * Scale, N[3] * Scale), N[4] * Scale, 1, Color);
      'c', 'C': ACanvas.DrawRoundedBorder(GuiRect(X(N[0] - N[2]), Y(N[1] - N[2]), 2 * N[2] * Scale, 2 * N[2] * Scale), N[2] * Scale, 1.2, Color);
      'd', 'D': ACanvas.FillRoundedRect(GuiRect(X(N[0] - N[2]), Y(N[1] - N[2]), 2 * N[2] * Scale, 2 * N[2] * Scale), N[2] * Scale, Color);
    end;
  end;
end;

initialization
  LoadIcons;

finalization
  Icons.Free;

end.
