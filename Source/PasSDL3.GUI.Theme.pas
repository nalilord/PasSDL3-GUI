unit PasSDL3.GUI.Theme;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types;

type
  TGuiThemeDensity = (gtdComfortable, gtdCompact);
  TGuiThemeRole = (
    gtrWindow,
    gtrPanel,
    gtrSurface,
    gtrCard,
    gtrLabel,
    gtrLinkLabel,
    gtrMutedLabel,
    gtrPriceLabel,
    gtrSuccessLabel,
    gtrButton,
    gtrEdit,
    gtrMemo,
    gtrListBox,
    gtrListView,
    gtrHeaderControl,
    gtrTreeView,
    gtrSlider,
    gtrScrollBar,
    gtrSplitter,
    gtrProgressBar,
    gtrSpinEdit,
    gtrComboBox,
    gtrTabControl,
    gtrPageControl,
    gtrMenuBar,
    gtrPrimaryButton,
    gtrQuietButton
  );

  TGuiThemeMetrics = record
  private
    FSpacing: TGuiFloat;
    FSmallSpacing: TGuiFloat;
    FLargeSpacing: TGuiFloat;
    FControlHeight: TGuiFloat;
    FCompactControlHeight: TGuiFloat;
    FItemHeight: TGuiFloat;
    FRowHeight: TGuiFloat;
    FHeaderHeight: TGuiFloat;
    FLineHeight: TGuiFloat;
    FScrollBarSize: TGuiFloat;
    FControlCornerRadius: TGuiFloat;
    FPanelCornerRadius: TGuiFloat;
    FFocusWidth: TGuiFloat;
    FFontSize: TGuiFloat;
    FSliderTrackSize: TGuiFloat;
    FSliderThumbSize: TGuiFloat;
    FScrollThumbSize: TGuiFloat;
    FScrollThumbRadius: TGuiFloat;
    FControlPadding: TGuiBox;
    FTextPadding: TGuiBox;
    FButtonPadding: TGuiBox;
    FCheckPadding: TGuiBox;
  public
    property Spacing: TGuiFloat read FSpacing write FSpacing;
    property SmallSpacing: TGuiFloat read FSmallSpacing write FSmallSpacing;
    property LargeSpacing: TGuiFloat read FLargeSpacing write FLargeSpacing;
    property ControlHeight: TGuiFloat read FControlHeight write FControlHeight;
    property CompactControlHeight: TGuiFloat read FCompactControlHeight write FCompactControlHeight;
    property ItemHeight: TGuiFloat read FItemHeight write FItemHeight;
    property RowHeight: TGuiFloat read FRowHeight write FRowHeight;
    property HeaderHeight: TGuiFloat read FHeaderHeight write FHeaderHeight;
    property LineHeight: TGuiFloat read FLineHeight write FLineHeight;
    property ScrollBarSize: TGuiFloat read FScrollBarSize write FScrollBarSize;
    property ControlCornerRadius: TGuiFloat read FControlCornerRadius write FControlCornerRadius;
    property PanelCornerRadius: TGuiFloat read FPanelCornerRadius write FPanelCornerRadius;
    property FocusWidth: TGuiFloat read FFocusWidth write FFocusWidth;
    property FontSize: TGuiFloat read FFontSize write FFontSize;
    property SliderTrackSize: TGuiFloat read FSliderTrackSize write FSliderTrackSize;
    property SliderThumbSize: TGuiFloat read FSliderThumbSize write FSliderThumbSize;
    property ScrollThumbSize: TGuiFloat read FScrollThumbSize write FScrollThumbSize;
    property ScrollThumbRadius: TGuiFloat read FScrollThumbRadius write FScrollThumbRadius;
    property ControlPadding: TGuiBox read FControlPadding write FControlPadding;
    property TextPadding: TGuiBox read FTextPadding write FTextPadding;
    property ButtonPadding: TGuiBox read FButtonPadding write FButtonPadding;
    property CheckPadding: TGuiBox read FCheckPadding write FCheckPadding;
  end;

  TGuiTheme = record
  private
    FWindowBackground: TGuiColor;
    FPanelBackground: TGuiColor;
    FPanelBorder: TGuiColor;
    FSurfaceBackground: TGuiColor;
    FCardBackground: TGuiColor;
    FCardBorder: TGuiColor;
    FControlBackground: TGuiColor;
    FControlBorder: TGuiColor;
    FPrimaryAccent: TGuiColor;
    FSecondaryAccent: TGuiColor;
    FFocusAccent: TGuiColor;
    FText: TGuiColor;
    FMutedText: TGuiColor;
    FPriceText: TGuiColor;
    FSuccessText: TGuiColor;
    FControlTextOffset: TGuiPoint;
    FControlBorderWidth: TGuiFloat;
    FSurfaceGradientStrength: TGuiFloat;
    FSelectionBackground: TGuiColor;
    FHeaderBackground: TGuiColor;
    FSelectionIndicatorWidth: TGuiFloat;
    FClassicEdges: Boolean;
    FPixelEdges: Boolean;
    FPixelFontScale: Integer;
    FInputUnderline: TGuiColor;
    FFocusHaloStrength: TGuiFloat;
    FSurfaceHighlight: TGuiColor;
    FPopupShadow: TGuiColor;
    FInputBorder: TGuiColor;
    FSliderThumbColor: TGuiColor;
    FSliderTrackColor: TGuiColor;
    FSliderShowFill: Boolean;
    FScrollThumbColor: TGuiColor;
    FScrollThumbBorderColor: TGuiColor;
    FScrollThumbHighlightColor: TGuiColor;
    FMetrics: TGuiThemeMetrics;
  public
    property WindowBackground: TGuiColor read FWindowBackground write FWindowBackground;
    property PanelBackground: TGuiColor read FPanelBackground write FPanelBackground;
    property PanelBorder: TGuiColor read FPanelBorder write FPanelBorder;
    property SurfaceBackground: TGuiColor read FSurfaceBackground write FSurfaceBackground;
    property CardBackground: TGuiColor read FCardBackground write FCardBackground;
    property CardBorder: TGuiColor read FCardBorder write FCardBorder;
    property ControlBackground: TGuiColor read FControlBackground write FControlBackground;
    property ControlBorder: TGuiColor read FControlBorder write FControlBorder;
    property PrimaryAccent: TGuiColor read FPrimaryAccent write FPrimaryAccent;
    property SecondaryAccent: TGuiColor read FSecondaryAccent write FSecondaryAccent;
    property FocusAccent: TGuiColor read FFocusAccent write FFocusAccent;
    property Text: TGuiColor read FText write FText;
    property MutedText: TGuiColor read FMutedText write FMutedText;
    property PriceText: TGuiColor read FPriceText write FPriceText;
    property SuccessText: TGuiColor read FSuccessText write FSuccessText;
    property ControlTextOffset: TGuiPoint read FControlTextOffset write FControlTextOffset;
    property ControlBorderWidth: TGuiFloat read FControlBorderWidth write FControlBorderWidth;
    property SurfaceGradientStrength: TGuiFloat read FSurfaceGradientStrength write FSurfaceGradientStrength;
    { Alpha zero retains the derived palette used by older themes. }
    property SelectionBackground: TGuiColor read FSelectionBackground write FSelectionBackground;
    property HeaderBackground: TGuiColor read FHeaderBackground write FHeaderBackground;
    property SelectionIndicatorWidth: TGuiFloat read FSelectionIndicatorWidth write FSelectionIndicatorWidth;
    property SurfaceHighlight: TGuiColor read FSurfaceHighlight write FSurfaceHighlight;
    property PopupShadow: TGuiColor read FPopupShadow write FPopupShadow;
    property ClassicEdges: Boolean read FClassicEdges write FClassicEdges;
    property PixelEdges: Boolean read FPixelEdges write FPixelEdges;
    property PixelFontScale: Integer read FPixelFontScale write FPixelFontScale;
    property InputUnderline: TGuiColor read FInputUnderline write FInputUnderline;
    property FocusHaloStrength: TGuiFloat read FFocusHaloStrength write FFocusHaloStrength;
    property InputBorder: TGuiColor read FInputBorder write FInputBorder;
    property SliderThumbColor: TGuiColor read FSliderThumbColor write FSliderThumbColor;
    property SliderTrackColor: TGuiColor read FSliderTrackColor write FSliderTrackColor;
    property SliderShowFill: Boolean read FSliderShowFill write FSliderShowFill;
    property ScrollThumbColor: TGuiColor read FScrollThumbColor write FScrollThumbColor;
    property ScrollThumbBorderColor: TGuiColor read FScrollThumbBorderColor write FScrollThumbBorderColor;
    property ScrollThumbHighlightColor: TGuiColor read FScrollThumbHighlightColor write FScrollThumbHighlightColor;
    property Metrics: TGuiThemeMetrics read FMetrics write FMetrics;
  end;

function GuiDefaultThemeMetrics: TGuiThemeMetrics;
function GuiDarkTheme: TGuiTheme;
function GuiReactorTheme: TGuiTheme;
function GuiStudioTheme: TGuiTheme;
function GuiWallboardTheme: TGuiTheme;
function GuiPixelTheme: TGuiTheme;
function GuiWin95Theme: TGuiTheme;
function GuiWin11LightTheme(ADensity: TGuiThemeDensity = gtdComfortable): TGuiTheme;
function GuiWin11DarkTheme(ADensity: TGuiThemeDensity = gtdComfortable): TGuiTheme;
function GuiThemeStyle(const ATheme: TGuiTheme; ARole: TGuiThemeRole): TGuiStyle;
function GuiThemeTextOffset(const ATheme: TGuiTheme; ARole: TGuiThemeRole): TGuiPoint;
procedure GuiApplyThemeMetrics(AControl: TObject; const ATheme: TGuiTheme; ARole: TGuiThemeRole);
function GuiThemeRoleFor(AControl: TObject): TGuiThemeRole;
procedure GuiApplyTheme(AControl: TObject; const ATheme: TGuiTheme);

implementation

uses
  PasSDL3.GUI.Core,
  PasSDL3.GUI.Controls.Containers,
  PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Notifications,
  PasSDL3.GUI.Controls.Timecode,
  PasSDL3.GUI.Controls.Curves,
  PasSDL3.GUI.Controls.Nodes,
  PasSDL3.GUI.Controls.DataGrid,
  PasSDL3.GUI.Controls.Hotkeys,
  PasSDL3.GUI.Controls.Game,
  PasSDL3.GUI.Controls.Tags,
  PasSDL3.GUI.Controls.Breadcrumb,
  PasSDL3.GUI.Controls.Commands,
  PasSDL3.GUI.Controls.Dates,
  PasSDL3.GUI.Controls.FontPicker,
  PasSDL3.GUI.Controls.Code,
  PasSDL3.GUI.Controls.Plots,
  PasSDL3.GUI.Controls.Chat,
  PasSDL3.GUI.Controls.RichText,
  PasSDL3.GUI.Controls.Keyframes,
  PasSDL3.GUI.Controls.Waveform,
  PasSDL3.GUI.Controls.Pads,
  PasSDL3.GUI.Controls.ColorWheel,
  PasSDL3.GUI.Controls.Gradients,
  PasSDL3.GUI.Controls.Files,
  PasSDL3.GUI.Controls.Search,
  PasSDL3.GUI.Controls.Buttons,
  PasSDL3.GUI.Controls.Lists,
  PasSDL3.GUI.Controls.ImageList,
  PasSDL3.GUI.Controls.Thumbnails,
  PasSDL3.GUI.Controls.Pages, PasSDL3.GUI.Controls.Dialogs, PasSDL3.GUI.Controls.Docking,
  PasSDL3.GUI.Controls.Menus,
  PasSDL3.GUI.Controls.Range,
  PasSDL3.GUI.Controls.Progress,
  PasSDL3.GUI.Controls.Charts;

function GuiDefaultThemeMetrics: TGuiThemeMetrics;
begin
  Result.Spacing:=8;
  Result.SmallSpacing:=4;
  Result.LargeSpacing:=16;
  Result.ControlHeight:=34;
  Result.CompactControlHeight:=28;
  Result.ItemHeight:=28;
  Result.RowHeight:=28;
  Result.HeaderHeight:=30;
  Result.LineHeight:=24;
  Result.ScrollBarSize:=12;
  Result.ControlCornerRadius:=6;
  Result.PanelCornerRadius:=8;
  Result.FocusWidth:=2;
  Result.FontSize:=16;
  Result.SliderTrackSize:=4;
  Result.SliderThumbSize:=0;
  Result.ScrollThumbSize:=0;
  Result.ScrollThumbRadius:=-1;
  Result.ControlPadding:=GuiBoxLTRB(8, 4, 8, 4);
  Result.TextPadding:=GuiBoxLTRB(8, 4, 8, 4);
  Result.ButtonPadding:=GuiBoxLTRB(10, 4, 10, 4);
  Result.CheckPadding:=GuiBoxLTRB(30, 4, 8, 4);
end;

function GuiDarkTheme: TGuiTheme;
begin
  Result.SelectionBackground:=GuiColor(0, 0, 0, 0);
  Result.HeaderBackground:=GuiColor(0, 0, 0, 0);
  Result.SelectionIndicatorWidth:=2;
  Result.ClassicEdges:=False;
  Result.PixelEdges:=False;
  Result.PixelFontScale:=0;
  Result.InputUnderline:=GuiColor(0, 0, 0, 0);
  Result.FocusHaloStrength:=0.18;
  Result.SurfaceHighlight:=GuiColor(255, 255, 255, 14);
  Result.PopupShadow:=GuiColor(0, 4, 12, 108);
  Result.InputBorder:=GuiColor(0, 0, 0, 0);
  Result.SliderThumbColor:=GuiColor(0, 0, 0, 0);
  Result.SliderTrackColor:=GuiColor(0, 0, 0, 0);
  Result.SliderShowFill:=True;
  Result.ScrollThumbColor:=GuiColor(0, 0, 0, 0);
  Result.ScrollThumbBorderColor:=GuiColor(0, 0, 0, 0);
  Result.ScrollThumbHighlightColor:=GuiColor(0, 0, 0, 0);
  Result.WindowBackground:=GuiColor(18, 21, 27);
  Result.PanelBackground:=GuiColor(25, 29, 37);
  Result.PanelBorder:=GuiColor(43, 49, 60);
  Result.SurfaceBackground:=GuiColor(21, 25, 32);
  Result.CardBackground:=GuiColor(31, 36, 45);
  Result.CardBorder:=GuiColor(49, 57, 69);
  Result.ControlBackground:=GuiColor(43, 51, 64);
  Result.ControlBorder:=GuiColor(72, 83, 100);
  Result.PrimaryAccent:=GuiColor(99, 194, 174);
  Result.SecondaryAccent:=GuiColor(140, 181, 245);
  Result.FocusAccent:=GuiColor(140, 181, 245);
  Result.Text:=GuiColor(232, 237, 245);
  Result.MutedText:=GuiColor(145, 158, 178);
  Result.PriceText:=GuiColor(255, 214, 102);
  Result.SuccessText:=GuiColor(136, 224, 190);
  Result.ControlTextOffset:=GuiPoint(0, 0);
  Result.ControlBorderWidth:=1;
  Result.SurfaceGradientStrength:=0.045;
  Result.Metrics:=GuiDefaultThemeMetrics;
end;

function GuiReactorTheme: TGuiTheme;
begin
  Result:=GuiDarkTheme;
  Result.WindowBackground:=GuiColor(2, 10, 13);
  Result.PanelBackground:=GuiColor(7, 21, 27, 232);
  Result.PanelBorder:=GuiColor(25, 190, 208, 220);
  Result.SurfaceBackground:=GuiColor(4, 17, 22, 235);
  Result.CardBackground:=GuiColor(7, 27, 34, 238);
  Result.CardBorder:=GuiColor(37, 226, 202, 230);
  Result.ControlBackground:=GuiColor(8, 31, 40, 238);
  Result.ControlBorder:=GuiColor(33, 151, 174, 230);
  Result.PrimaryAccent:=GuiColor(84, 239, 165);
  Result.SecondaryAccent:=GuiColor(50, 207, 230);
  Result.FocusAccent:=GuiColor(245, 212, 87);
  Result.Text:=GuiColor(218, 247, 247);
  Result.MutedText:=GuiColor(91, 151, 160);
  Result.PriceText:=GuiColor(245, 212, 87);
  Result.SuccessText:=GuiColor(84, 239, 165);
  Result.ControlTextOffset:=GuiPoint(0, 0);
  Result.ControlBorderWidth:=1;
  Result.SurfaceGradientStrength:=0.025;
  Result.SurfaceHighlight:=GuiColor(95, 231, 236, 28);
  Result.Metrics:=GuiDefaultThemeMetrics;
  Result.FMetrics.ControlHeight:=30;
  Result.FMetrics.ControlCornerRadius:=0;
  Result.FMetrics.PanelCornerRadius:=0;
  Result.FMetrics.CompactControlHeight:=24;
  Result.FMetrics.ItemHeight:=26;
  Result.FMetrics.RowHeight:=26;
  Result.FMetrics.HeaderHeight:=26;
  Result.FMetrics.LineHeight:=22;
  Result.FMetrics.ButtonPadding:=GuiBoxLTRB(8, 3, 8, 3);
end;

function GuiStudioTheme: TGuiTheme;
begin
  Result:=GuiDarkTheme;
  Result.WindowBackground:=GuiColor(20, 22, 27);
  Result.PanelBackground:=GuiColor(35, 38, 46);
  Result.PanelBorder:=GuiColor(17, 19, 25);
  Result.SurfaceBackground:=GuiColor(25, 28, 34);
  Result.CardBackground:=GuiColor(41, 44, 53);
  Result.CardBorder:=GuiColor(21, 23, 30);
  Result.ControlBackground:=GuiColor(55, 59, 69);
  Result.ControlBorder:=GuiColor(26, 28, 35);
  Result.PrimaryAccent:=GuiColor(255, 120, 102);
  Result.SecondaryAccent:=GuiColor(147, 191, 240);
  Result.FocusAccent:=GuiColor(146, 189, 232);
  Result.Text:=GuiColor(233, 235, 241);
  Result.MutedText:=GuiColor(162, 170, 185);
  Result.PriceText:=GuiColor(241, 196, 123);
  Result.SuccessText:=GuiColor(112, 214, 177);
  Result.SelectionBackground:=GuiColor(56, 69, 89);
  Result.HeaderBackground:=GuiColor(48, 51, 60);
  Result.SelectionIndicatorWidth:=0;
  Result.FocusHaloStrength:=0;
  Result.InputBorder:=GuiColor(8, 8, 9);
  Result.SliderTrackColor:=GuiColor(17, 19, 25);
  Result.SliderThumbColor:=GuiColor(143, 155, 174);
  Result.SliderShowFill:=False;
  Result.ScrollThumbColor:=GuiColor(96, 106, 121);
  Result.ScrollThumbBorderColor:=GuiColor(16, 18, 24);
  Result.ScrollThumbHighlightColor:=GuiColor(132, 144, 162);
  Result.SurfaceGradientStrength:=0.045;
  Result.SurfaceHighlight:=GuiColor(255, 255, 255, 15);
  Result.PopupShadow:=GuiColor(3, 5, 10, 124);
  Result.FMetrics.ControlHeight:=22;
  Result.FMetrics.CompactControlHeight:=20;
  Result.FMetrics.ItemHeight:=24;
  Result.FMetrics.RowHeight:=24;
  Result.FMetrics.HeaderHeight:=24;
  Result.FMetrics.LineHeight:=20;
  Result.FMetrics.FontSize:=13;
  Result.FMetrics.SliderTrackSize:=3;
  Result.FMetrics.SliderThumbSize:=9;
  Result.FMetrics.ScrollThumbSize:=8;
  Result.FMetrics.ScrollThumbRadius:=4;
  Result.FMetrics.ScrollBarSize:=12;
  Result.FMetrics.ControlCornerRadius:=4;
  Result.FMetrics.PanelCornerRadius:=0;
  Result.FMetrics.FocusWidth:=1;
  Result.FMetrics.ControlPadding:=GuiBoxLTRB(6, 2, 6, 2);
  Result.FMetrics.TextPadding:=GuiBoxLTRB(8, 1, 8, 1);
  Result.FMetrics.ButtonPadding:=GuiBoxLTRB(8, 1, 8, 1);
  Result.FMetrics.CheckPadding:=GuiBoxLTRB(29, 1, 6, 1);
end;

function GuiWallboardTheme: TGuiTheme;
begin
  Result:=GuiStudioTheme;
  Result.WindowBackground:=GuiColor(20, 22, 24);
  Result.PanelBackground:=GuiColor(32, 34, 36);
  Result.PanelBorder:=GuiColor(56, 59, 62);
  Result.SurfaceBackground:=GuiColor(23, 25, 27);
  Result.CardBackground:=GuiColor(32, 34, 36);
  Result.CardBorder:=GuiColor(56, 59, 62);
  Result.ControlBackground:=GuiColor(36, 40, 43);
  Result.ControlBorder:=GuiColor(65, 69, 73);
  Result.PrimaryAccent:=GuiColor(67, 206, 232);
  Result.SecondaryAccent:=GuiColor(147, 146, 243);
  Result.FocusAccent:=GuiColor(130, 225, 237);
  Result.Text:=GuiColor(232, 235, 237);
  Result.MutedText:=GuiColor(174, 180, 185);
  Result.PriceText:=GuiColor(237, 183, 93);
  Result.SuccessText:=GuiColor(88, 230, 154);
  Result.SelectionBackground:=GuiColor(41, 68, 78);
  Result.HeaderBackground:=GuiColor(23, 25, 27);
  Result.InputBorder:=GuiColor(56, 59, 62);
  Result.SliderThumbColor:=GuiColor(167, 216, 230);
  Result.SliderTrackColor:=GuiColor(50, 54, 58);
  Result.ScrollThumbColor:=GuiColor(96, 106, 113);
  Result.ScrollThumbBorderColor:=GuiColor(56, 59, 62);
  Result.ScrollThumbHighlightColor:=GuiColor(135, 144, 150);
  Result.SurfaceGradientStrength:=0;
  Result.FMetrics.PanelCornerRadius:=6;
  Result.FMetrics.FontSize:=15;
end;

function GuiPixelTheme: TGuiTheme;
begin
  Result:=GuiDarkTheme;
  Result.PixelEdges:=True;
  Result.PixelFontScale:=2;
  Result.WindowBackground:=GuiColor(18, 15, 37);
  Result.PanelBackground:=GuiColor(42, 37, 73);
  Result.PanelBorder:=GuiColor(147, 132, 203);
  Result.SurfaceBackground:=GuiColor(27, 24, 51);
  Result.CardBackground:=GuiColor(53, 46, 88);
  Result.CardBorder:=GuiColor(188, 162, 226);
  Result.ControlBackground:=GuiColor(79, 69, 127);
  Result.ControlBorder:=GuiColor(148, 135, 205);
  Result.PrimaryAccent:=GuiColor(255, 195, 91);
  Result.SecondaryAccent:=GuiColor(121, 219, 255);
  Result.FocusAccent:=GuiColor(121, 255, 219);
  Result.Text:=GuiColor(255, 244, 218);
  Result.MutedText:=GuiColor(184, 176, 217);
  Result.PriceText:=GuiColor(255, 215, 121);
  Result.SuccessText:=GuiColor(113, 237, 182);
  Result.SelectionBackground:=GuiColor(76, 63, 121);
  Result.HeaderBackground:=GuiColor(60, 51, 99);
  Result.SliderThumbColor:=Result.PrimaryAccent;
  Result.SliderTrackColor:=Result.WindowBackground;
  Result.ScrollThumbColor:=GuiColor(133, 116, 188);
  Result.PopupShadow:=GuiColor(12, 9, 29, 190);
  Result.SurfaceGradientStrength:=0;
  Result.FocusHaloStrength:=0;
  Result.SelectionIndicatorWidth:=3;
  Result.FMetrics.ControlCornerRadius:=0;
  Result.FMetrics.PanelCornerRadius:=0;
  Result.FMetrics.FocusWidth:=1;
  Result.FMetrics.SliderTrackSize:=6;
  Result.FMetrics.SliderThumbSize:=14;
  Result.FMetrics.ScrollThumbRadius:=0;
  Result.FMetrics.ScrollThumbSize:=8;
  Result.FMetrics.ControlHeight:=30;
  Result.FMetrics.ItemHeight:=24;
  Result.FMetrics.RowHeight:=24;
  Result.FMetrics.LineHeight:=20;
  Result.FMetrics.ButtonPadding:=GuiBoxLTRB(6, 3, 6, 4);
  Result.FMetrics.CheckPadding:=GuiBoxLTRB(26, 2, 4, 2);
end;

function GuiWin95Theme: TGuiTheme;
var
  Face, Shadow: TGuiColor;
begin
  Result:=GuiDarkTheme;
  Face:=GuiColor(192, 192, 192);
  Shadow:=GuiColor(128, 128, 128);
  Result.ClassicEdges:=True;
  Result.WindowBackground:=Face;
  Result.PanelBackground:=Face;
  Result.PanelBorder:=Shadow;
  Result.CardBackground:=Face;
  Result.CardBorder:=Shadow;
  Result.SurfaceBackground:=GuiColor(255, 255, 255);
  Result.ControlBackground:=Face;
  Result.ControlBorder:=Shadow;
  Result.InputBorder:=Shadow;
  Result.HeaderBackground:=Face;
  Result.Text:=GuiColor(0, 0, 0);
  Result.MutedText:=GuiColor(64, 64, 64);
  Result.PriceText:=GuiColor(128, 0, 0);
  Result.SuccessText:=GuiColor(0, 96, 0);
  Result.PrimaryAccent:=GuiColor(0, 0, 128);
  Result.SecondaryAccent:=GuiColor(0, 128, 128);
  Result.FocusAccent:=Result.PrimaryAccent;
  Result.SelectionBackground:=GuiColor(184, 204, 232);
  Result.SurfaceGradientStrength:=0;
  Result.SurfaceHighlight:=GuiColor(255, 255, 255);
  Result.SelectionIndicatorWidth:=0;
  Result.FocusHaloStrength:=0;
  Result.PopupShadow:=GuiColor(0, 0, 0, 0);
  Result.ControlBorderWidth:=1;
  Result.SliderThumbColor:=Face;
  Result.SliderTrackColor:=Shadow;
  Result.SliderShowFill:=False;
  Result.ScrollThumbColor:=Face;
  Result.FMetrics.FontSize:=13;
  Result.FMetrics.ControlHeight:=24;
  Result.FMetrics.CompactControlHeight:=22;
  Result.FMetrics.ItemHeight:=22;
  Result.FMetrics.RowHeight:=22;
  Result.FMetrics.HeaderHeight:=24;
  Result.FMetrics.LineHeight:=18;
  Result.FMetrics.ControlCornerRadius:=0;
  Result.FMetrics.PanelCornerRadius:=0;
  Result.FMetrics.FocusWidth:=1;
  Result.FMetrics.ScrollBarSize:=16;
  Result.FMetrics.ScrollThumbSize:=16;
  Result.FMetrics.ScrollThumbRadius:=0;
  Result.FMetrics.SliderTrackSize:=4;
  Result.FMetrics.SliderThumbSize:=16;
  Result.FMetrics.ControlPadding:=GuiBox(4);
  Result.FMetrics.TextPadding:=GuiBoxLTRB(5, 2, 5, 2);
  Result.FMetrics.ButtonPadding:=GuiBoxLTRB(7, 3, 7, 3);
  Result.FMetrics.CheckPadding:=GuiBoxLTRB(21, 1, 4, 1);
end;

function Win11Base(ADensity: TGuiThemeDensity): TGuiTheme;
begin
  Result:=GuiDarkTheme;
  Result.SurfaceGradientStrength:=0;
  Result.SurfaceHighlight:=GuiColor(0, 0, 0, 0);
  Result.SelectionIndicatorWidth:=3;
  Result.FocusHaloStrength:=0;
  Result.FMetrics.FontSize:=14;
  Result.FMetrics.ControlHeight:=32;
  Result.FMetrics.CompactControlHeight:=26;
  Result.FMetrics.ControlCornerRadius:=4;
  Result.FMetrics.ItemHeight:=34;
  Result.FMetrics.RowHeight:=34;
  Result.FMetrics.HeaderHeight:=34;
  Result.FMetrics.LineHeight:=22;
  Result.FMetrics.ScrollThumbSize:=5;
  Result.FMetrics.ScrollThumbRadius:=3;
  Result.FMetrics.SliderTrackSize:=4;
  Result.FMetrics.SliderThumbSize:=14;
  Result.FMetrics.ButtonPadding:=GuiBoxLTRB(12, 4, 12, 4);
  if ADensity = gtdCompact then
  begin
    Result.FMetrics.ControlHeight:=26;
    Result.FMetrics.ItemHeight:=26;
    Result.FMetrics.RowHeight:=26;
    Result.FMetrics.HeaderHeight:=28;
    Result.FMetrics.LineHeight:=20;
    Result.FMetrics.ControlPadding:=GuiBoxLTRB(6, 2, 6, 2);
    Result.FMetrics.TextPadding:=GuiBoxLTRB(8, 2, 8, 2);
    Result.FMetrics.ButtonPadding:=GuiBoxLTRB(8, 2, 8, 2);
    Result.FMetrics.CheckPadding:=GuiBoxLTRB(28, 2, 6, 2);
  end;
end;

function GuiWin11LightTheme(ADensity: TGuiThemeDensity): TGuiTheme;
begin
  Result:=Win11Base(ADensity);
  Result.WindowBackground:=GuiColor(242, 244, 249);
  Result.PanelBackground:=GuiColor(255, 255, 255);
  Result.PanelBorder:=GuiColor(222, 226, 233);
  Result.SurfaceBackground:=GuiColor(255, 255, 255);
  Result.CardBackground:=GuiColor(255, 255, 255);
  Result.CardBorder:=GuiColor(220, 226, 234);
  Result.ControlBackground:=GuiColor(253, 253, 254);
  Result.ControlBorder:=GuiColor(207, 212, 221);
  Result.InputBorder:=GuiColor(214, 218, 226);
  Result.InputUnderline:=GuiColor(133, 139, 151);
  Result.PrimaryAccent:=GuiColor(13, 81, 170);
  Result.SecondaryAccent:=GuiColor(12, 86, 164);
  Result.FocusAccent:=GuiColor(20, 98, 194);
  Result.Text:=GuiColor(32, 36, 44);
  Result.MutedText:=GuiColor(88, 98, 116);
  Result.PriceText:=GuiColor(135, 80, 0);
  Result.SuccessText:=GuiColor(13, 108, 72);
  Result.SelectionBackground:=GuiColor(219, 233, 254);
  Result.HeaderBackground:=GuiColor(242, 246, 251);
  Result.PopupShadow:=GuiColor(32, 36, 44, 44);
  Result.ScrollThumbColor:=GuiColor(117, 129, 146);
  Result.SliderThumbColor:=Result.PrimaryAccent;
  Result.SliderTrackColor:=GuiColor(156, 169, 186);
end;

function GuiWin11DarkTheme(ADensity: TGuiThemeDensity): TGuiTheme;
begin
  Result:=Win11Base(ADensity);
  Result.WindowBackground:=GuiColor(25, 27, 32);
  Result.PanelBackground:=GuiColor(42, 44, 49);
  Result.PanelBorder:=GuiColor(53, 56, 63);
  Result.SurfaceBackground:=GuiColor(35, 37, 42);
  Result.CardBackground:=GuiColor(45, 47, 52);
  Result.CardBorder:=GuiColor(63, 65, 72);
  Result.ControlBackground:=GuiColor(55, 58, 65);
  Result.ControlBorder:=GuiColor(77, 81, 90);
  Result.InputBorder:=GuiColor(74, 77, 86);
  Result.InputUnderline:=GuiColor(137, 142, 152);
  Result.PrimaryAccent:=GuiColor(121, 188, 255);
  Result.SecondaryAccent:=GuiColor(147, 203, 255);
  Result.FocusAccent:=GuiColor(128, 195, 255);
  Result.Text:=GuiColor(246, 247, 249);
  Result.MutedText:=GuiColor(190, 196, 207);
  Result.PriceText:=GuiColor(251, 206, 126);
  Result.SuccessText:=GuiColor(119, 222, 176);
  Result.SelectionBackground:=GuiColor(43, 65, 92);
  Result.HeaderBackground:=GuiColor(47, 49, 54);
  Result.PopupShadow:=GuiColor(0, 0, 0, 100);
  Result.ScrollThumbColor:=GuiColor(152, 157, 167);
  Result.SliderThumbColor:=Result.PrimaryAccent;
  Result.SliderTrackColor:=GuiColor(106, 111, 121);
end;

function GuiThemeStyle(const ATheme: TGuiTheme; ARole: TGuiThemeRole): TGuiStyle;
var
  MixedColor: TGuiColor;
  function Surface(const AColor: TGuiColor; APressed: Boolean = False): TGuiDrawable;
  var TopColor, BottomColor: TGuiColor;
  begin
    Result:=GuiColorDrawable(AColor);
    if (ATheme.SurfaceGradientStrength <= 0) OR (AColor.A = 0) then Exit;
    TopColor:=GuiMixColor(AColor, GuiColor(255, 255, 255, AColor.A), ATheme.SurfaceGradientStrength);
    BottomColor:=GuiMixColor(AColor, GuiColor(0, 0, 0, AColor.A), ATheme.SurfaceGradientStrength);
    if APressed then Result:=GuiGradientDrawable(BottomColor, AColor)
    else Result:=GuiGradientDrawable(TopColor, BottomColor);
  end;
begin
  Result:=GuiButtonStyle;
  Result.SelectionIndicatorWidth:=ATheme.SelectionIndicatorWidth;
  Result.FocusHaloStrength:=ATheme.FocusHaloStrength;
  Result.SurfaceHighlight:=ATheme.SurfaceHighlight;
  Result.PopupShadow:=ATheme.PopupShadow;
  Result.SliderTrackSize:=ATheme.Metrics.SliderTrackSize;
  Result.SliderThumbSize:=ATheme.Metrics.SliderThumbSize;
  Result.SliderShowFill:=ATheme.SliderShowFill;
  Result.ScrollThumbSize:=ATheme.Metrics.ScrollThumbSize;
  Result.ScrollThumbRadius:=ATheme.Metrics.ScrollThumbRadius;
  Result.ScrollThumbBorderColor:=ATheme.ScrollThumbBorderColor;
  Result.ScrollThumbHighlightColor:=ATheme.ScrollThumbHighlightColor;
  if ATheme.HeaderBackground.A > 0 then
    Result.HeaderBackground:=GuiColorDrawable(ATheme.HeaderBackground);
  Result.FocusWidth:=ATheme.Metrics.FocusWidth;
  Result.ScrollBarSize:=ATheme.Metrics.ScrollBarSize;
  Result.ScrollTrackColor:=GuiMixColor(ATheme.SurfaceBackground, ATheme.PanelBackground, 0.5);
  Result.ScrollThumbColor:=GuiMixColor(ATheme.ControlBorder, ATheme.MutedText, 0.4);
  Result.ScrollHoverColor:=ATheme.MutedText;
  Result.ScrollPressedColor:=ATheme.PrimaryAccent;
  if ATheme.ScrollThumbColor.A > 0 then
  begin
    Result.ScrollThumbColor:=ATheme.ScrollThumbColor;
    Result.ScrollHoverColor:=GuiMixColor(ATheme.ScrollThumbColor, ATheme.Text, 0.22);
    Result.ScrollPressedColor:=GuiMixColor(ATheme.ScrollThumbColor, ATheme.Text, 0.35);
  end;
  Result.CornerRadius:=ATheme.Metrics.ControlCornerRadius;
  Result.BorderWidth:=ATheme.ControlBorderWidth;
  Result.FocusedBorderColor:=ATheme.FocusAccent;

  case ARole of
    gtrWindow:
    begin
      Result.BackgroundColor:=ATheme.WindowBackground;
      Result.HoverBackgroundColor:=ATheme.WindowBackground;
      Result.PressedBackgroundColor:=ATheme.WindowBackground;
      Result.CheckedBackgroundColor:=ATheme.WindowBackground;
      Result.BorderColor:=GuiColor(0, 0, 0, 0);
      Result.CheckedBorderColor:=GuiColor(0, 0, 0, 0);
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrPanel:
    begin
      Result.BackgroundColor:=ATheme.PanelBackground;
      Result.HoverBackgroundColor:=ATheme.PanelBackground;
      Result.PressedBackgroundColor:=ATheme.PanelBackground;
      Result.CheckedBackgroundColor:=ATheme.PanelBackground;
      Result.BorderColor:=ATheme.PanelBorder;
      Result.CheckedBorderColor:=ATheme.PanelBorder;
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrSurface:
    begin
      Result.BackgroundColor:=ATheme.SurfaceBackground;
      Result.HoverBackgroundColor:=ATheme.SurfaceBackground;
      Result.PressedBackgroundColor:=ATheme.SurfaceBackground;
      Result.CheckedBackgroundColor:=ATheme.SurfaceBackground;
      Result.BorderColor:=ATheme.PanelBorder;
      Result.CheckedBorderColor:=ATheme.PanelBorder;
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrCard:
    begin
      Result.BackgroundColor:=ATheme.CardBackground;
      Result.HoverBackgroundColor:=ATheme.CardBackground;
      Result.PressedBackgroundColor:=ATheme.CardBackground;
      Result.CheckedBackgroundColor:=ATheme.CardBackground;
      Result.BorderColor:=ATheme.CardBorder;
      Result.CheckedBorderColor:=ATheme.CardBorder;
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrLabel:
    begin
      Result.BackgroundColor:=GuiColor(0, 0, 0, 0);
      Result.HoverBackgroundColor:=GuiColor(0, 0, 0, 0);
      Result.PressedBackgroundColor:=GuiColor(0, 0, 0, 0);
      Result.CheckedBackgroundColor:=GuiColor(0, 0, 0, 0);
      Result.BorderColor:=GuiColor(0, 0, 0, 0);
      Result.CheckedBorderColor:=GuiColor(0, 0, 0, 0);
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrMutedLabel:
    begin
      Result:=GuiThemeStyle(ATheme, gtrLabel);
      Result.TextColor:=ATheme.MutedText;
    end;

    gtrLinkLabel:
    begin
      Result:=GuiThemeStyle(ATheme, gtrLabel);
      Result.TextColor:=ATheme.SecondaryAccent;
      Result.CheckedBorderColor:=ATheme.PrimaryAccent;
      Result.FocusedBorderColor:=ATheme.FocusAccent;
    end;

    gtrPriceLabel:
    begin
      Result:=GuiThemeStyle(ATheme, gtrLabel);
      Result.TextColor:=ATheme.PriceText;
    end;

    gtrSuccessLabel:
    begin
      Result:=GuiThemeStyle(ATheme, gtrLabel);
      Result.TextColor:=ATheme.SuccessText;
    end;

    gtrPrimaryButton:
    begin
      Result:=GuiThemeStyle(ATheme, gtrButton);
      Result.BackgroundColor:=ATheme.PrimaryAccent;
      Result.HoverBackgroundColor:=GuiMixColor(ATheme.PrimaryAccent, ATheme.Text, 0.15);
      Result.PressedBackgroundColor:=GuiMixColor(ATheme.PrimaryAccent, ATheme.WindowBackground, 0.18);
      Result.CheckedBackgroundColor:=Result.PressedBackgroundColor;
      Result.TextColor:=ATheme.WindowBackground;
      Result.BorderColor:=ATheme.PrimaryAccent;
      Result.FocusedBorderColor:=ATheme.WindowBackground;
    end;

    gtrQuietButton:
    begin
      Result:=GuiThemeStyle(ATheme, gtrButton);
      Result.BackgroundColor:=GuiColor(0, 0, 0, 0);
      Result.BorderColor:=GuiColor(0, 0, 0, 0);
    end;

    gtrButton:
    begin
      Result.BackgroundColor:=ATheme.ControlBackground;
      Result.HoverBackgroundColor:=GuiMixColor(ATheme.ControlBackground, ATheme.Text, 0.08);
      Result.PressedBackgroundColor:=GuiMixColor(ATheme.ControlBackground, ATheme.WindowBackground, 0.4);
      Result.CheckedBackgroundColor:=GuiMixColor(ATheme.ControlBackground, ATheme.PrimaryAccent, 0.22);
      Result.BorderColor:=ATheme.ControlBorder;
      Result.CheckedBorderColor:=ATheme.PrimaryAccent;
      Result.FocusedBorderColor:=ATheme.FocusAccent;
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;

    gtrEdit,
    gtrMemo,
    gtrListBox,
    gtrListView,
    gtrHeaderControl,
    gtrTreeView,
    gtrSlider,
    gtrScrollBar,
    gtrSplitter,
    gtrProgressBar,
    gtrSpinEdit,
    gtrComboBox,
    gtrTabControl,
    gtrPageControl,
    gtrMenuBar:
    begin
      Result.BackgroundColor:=ATheme.SurfaceBackground;
      Result.HoverBackgroundColor:=GuiMixColor(ATheme.SurfaceBackground, ATheme.Text, 0.05);
      Result.PressedBackgroundColor:=ATheme.WindowBackground;
      Result.CheckedBackgroundColor:=GuiMixColor(ATheme.SurfaceBackground, ATheme.PrimaryAccent, 0.22);
      Result.BorderColor:=ATheme.ControlBorder;
      Result.CheckedBorderColor:=ATheme.PrimaryAccent;
      Result.FocusedBorderColor:=ATheme.FocusAccent;
      Result.TextColor:=ATheme.Text;
      Result.DisabledTextColor:=ATheme.MutedText;
    end;
  end;

  case ARole of
    gtrWindow, gtrLabel, gtrLinkLabel, gtrMutedLabel, gtrPriceLabel,
    gtrSuccessLabel, gtrHeaderControl, gtrSplitter, gtrMenuBar:
      Result.CornerRadius:=0;
    gtrPanel, gtrSurface, gtrCard, gtrPageControl:
      Result.CornerRadius:=ATheme.Metrics.PanelCornerRadius;
  end;
  if (ARole IN [gtrEdit, gtrMemo, gtrSpinEdit, gtrComboBox]) AND (ATheme.InputBorder.A > 0) then
  begin
    Result.BorderColor:=ATheme.InputBorder;
    Result.InputUnderline:=ATheme.InputUnderline;
    if Result.InputUnderline.A > 0 then
    begin
      Result.BackgroundColor:=ATheme.ControlBackground;
      Result.HoverBackgroundColor:=GuiMixColor(ATheme.ControlBackground, ATheme.Text, 0.035);
      Result.PressedBackgroundColor:=ATheme.SurfaceBackground;
    end;
  end;
  if (ARole = gtrSlider) AND (ATheme.SliderThumbColor.A > 0) then
  begin
    Result.BackgroundColor:=ATheme.SliderThumbColor;
    Result.HoverBackgroundColor:=GuiMixColor(ATheme.SliderThumbColor, ATheme.Text, 0.25);
    Result.PressedBackgroundColor:=ATheme.Text;
    if ATheme.SliderTrackColor.A > 0 then
      Result.BorderColor:=ATheme.SliderTrackColor;
  end;
  if (ARole = gtrHeaderControl) AND (ATheme.HeaderBackground.A > 0) then
  begin
    Result.BackgroundColor:=ATheme.HeaderBackground;
    Result.HoverBackgroundColor:=GuiMixColor(ATheme.HeaderBackground, ATheme.Text, 0.08);
  end;
  Result.PixelEdges:=ATheme.PixelEdges AND NOT ATheme.ClassicEdges;
  Result.PixelFontScale:=ATheme.PixelFontScale;
  if Result.PixelEdges then
  begin
    Result.Sunken:=ARole IN [gtrSurface, gtrEdit, gtrMemo, gtrListBox, gtrTreeView, gtrListView, gtrSpinEdit, gtrComboBox, gtrProgressBar];
    if ARole = gtrPrimaryButton then Result.BorderColor:=ATheme.PriceText;
  end;
  if ATheme.ClassicEdges then
  begin
    Result.ClassicEdges:=True;
    Result.Sunken:=ARole IN [gtrSurface, gtrEdit, gtrMemo, gtrListBox, gtrTreeView, gtrListView, gtrSpinEdit, gtrComboBox, gtrProgressBar];
    if ARole IN [gtrButton, gtrPrimaryButton, gtrQuietButton, gtrSlider, gtrScrollBar, gtrProgressBar,
      gtrMenuBar, gtrTabControl, gtrPageControl, gtrHeaderControl] then
    begin
      Result.BackgroundColor:=ATheme.ControlBackground;
      Result.BorderColor:=ATheme.ControlBorder;
      Result.CheckedBackgroundColor:=GuiMixColor(ATheme.ControlBackground, ATheme.SurfaceBackground, 0.45);
      Result.CheckedBorderColor:=ATheme.PrimaryAccent;
      Result.TextColor:=ATheme.Text;
      Result.FocusedBorderColor:=ATheme.FocusAccent;
    end;
    if ARole IN [gtrButton, gtrPrimaryButton, gtrQuietButton, gtrComboBox, gtrEdit, gtrSpinEdit, gtrMemo, gtrSlider] then
    begin
      Result.HoverBackgroundColor:=Result.BackgroundColor;
      Result.PressedBackgroundColor:=Result.BackgroundColor;
    end;
    if ARole = gtrLinkLabel then Result.TextColor:=ATheme.PrimaryAccent;
    Result.ScrollTrackColor:=ATheme.SurfaceBackground;
  end;
  GuiUpdateStyleDrawables(Result);
  if (ARole = gtrHeaderControl) AND (Result.HeaderBackground.Kind <> gdkNone) then
    Result.Background:=Result.HeaderBackground;
  if ARole IN [gtrButton, gtrPrimaryButton, gtrQuietButton] then
  begin
    Result.Background:=Surface(Result.BackgroundColor);
    Result.HoverBackground:=Surface(Result.HoverBackgroundColor);
    Result.PressedBackground:=Surface(Result.PressedBackgroundColor, True);
    Result.CheckedBackground:=Surface(Result.CheckedBackgroundColor);
  end;
  if ARole = gtrProgressBar then Result.Thumb:=Surface(Result.CheckedBorderColor);
  if ARole IN [gtrListBox, gtrTreeView, gtrListView, gtrComboBox] then
    Result.Selection:=Surface(Result.CheckedBackgroundColor);
  if ATheme.SelectionBackground.A > 0 then
    Result.Selection:=GuiColorDrawable(ATheme.SelectionBackground);
  MixedColor:=GuiMixColor(ATheme.SurfaceBackground, ATheme.ControlBackground, 0.3);
  MixedColor.A:=Result.BackgroundColor.A;
  Result.DisabledBackgroundColor:=MixedColor;
  if ATheme.ClassicEdges AND (ARole IN [gtrButton, gtrPrimaryButton, gtrQuietButton]) then
    Result.DisabledBackgroundColor:=ATheme.ControlBackground;
  if Result.InputUnderline.A > 0 then MixedColor:=GuiMixColor(Result.BorderColor, ATheme.Text, 0.10)
  else MixedColor:=GuiMixColor(Result.BorderColor, ATheme.Text, 0.25);
  MixedColor.A:=Result.BorderColor.A;
  Result.HoverBorderColor:=MixedColor;
  if Result.PixelEdges AND (Result.BorderColor.A > 0) then Result.HoverBorderColor:=ATheme.FocusAccent;
end;

function GuiThemeTextOffset(const ATheme: TGuiTheme; ARole: TGuiThemeRole): TGuiPoint;
begin
  Result:=GuiPoint(0, 0);

  case ARole of
    gtrButton,
    gtrPrimaryButton,
    gtrQuietButton,
    gtrEdit,
    gtrMemo,
    gtrListBox,
    gtrListView,
    gtrHeaderControl,
    gtrTreeView,
    gtrProgressBar,
    gtrSpinEdit,
    gtrComboBox,
    gtrTabControl,
    gtrPageControl,
    gtrMenuBar:
      Result:=ATheme.ControlTextOffset;
  end;
end;

procedure GuiApplyThemeMetrics(AControl: TObject; const ATheme: TGuiTheme; ARole: TGuiThemeRole);
var
  Control: TGuiControl;
begin
  if NOT (AControl IS TGuiControl) then
    Exit;

  Control:=TGuiControl(AControl);
  if Control IS TGuiDialog then TGuiDialog(Control).ApplyTitleMetrics;

  case ARole of
    gtrButton, gtrPrimaryButton, gtrQuietButton:
      if Control IS TGuiButton then
      begin
        if Control IS TGuiRoundButton then
          TGuiButton(Control).Padding:=GuiBox(4)
        else if Control IS TGuiTabButton then
          TGuiButton(Control).Padding:=ATheme.Metrics.ButtonPadding
        else if (Control IS TGuiSpeedButton) OR (Control IS TGuiSegmentedButton) then
          TGuiButton(Control).Padding:=GuiBoxLTRB(4, 1, 4, 1)
        else if (Control IS TGuiCheckBox) OR (Control IS TGuiRadioButton) then
          TGuiButton(Control).Padding:=ATheme.Metrics.CheckPadding
        else
          TGuiButton(Control).Padding:=ATheme.Metrics.ButtonPadding;
      end;

    gtrEdit:
      if Control IS TGuiEdit then
        TGuiEdit(Control).Padding:=ATheme.Metrics.TextPadding;

    gtrMemo:
      if Control IS TGuiMemo then
      begin
        TGuiMemo(Control).Padding:=ATheme.Metrics.TextPadding;
        TGuiMemo(Control).LineHeight:=ATheme.Metrics.LineHeight;
      end;

    gtrListBox:
      if Control IS TGuiListBox then
      begin
        TGuiListBox(Control).Padding:=ATheme.Metrics.ControlPadding;
        if NOT (Control IS TGuiImageListBox) then TGuiListBox(Control).ItemHeight:=ATheme.Metrics.ItemHeight;
      end;

    gtrTreeView:
      if Control IS TGuiTreeView then
      begin
        TGuiTreeView(Control).Padding:=ATheme.Metrics.ControlPadding;
        TGuiTreeView(Control).ItemHeight:=ATheme.Metrics.ItemHeight;
      end;

    gtrListView:
      if Control IS TGuiListView then
      begin
        TGuiListView(Control).Padding:=GuiBox(ATheme.Metrics.SmallSpacing);
        TGuiListView(Control).RowHeight:=ATheme.Metrics.RowHeight;
        TGuiListView(Control).HeaderHeight:=ATheme.Metrics.HeaderHeight;
      end;

    gtrSpinEdit:
      if Control IS TGuiSpinEdit then
        TGuiSpinEdit(Control).Padding:=ATheme.Metrics.TextPadding;

    gtrComboBox:
      if Control IS TGuiComboBox then
      begin
        TGuiComboBox(Control).Padding:=ATheme.Metrics.TextPadding;
        if NOT (Control IS TGuiImageComboBox) then TGuiComboBox(Control).ItemHeight:=ATheme.Metrics.ItemHeight;
      end;

    gtrTabControl:
      if Control IS TGuiTabControl then
        TGuiTabControl(Control).Padding:=ATheme.Metrics.ControlPadding;
  end;
end;

function GuiThemeRoleFor(AControl: TObject): TGuiThemeRole;
var
  Control: TGuiControl;
begin
  if NOT (AControl IS TGuiControl) then Exit(gtrPanel);
  Control:=TGuiControl(AControl);
  if Control.StyleClass = 'Window' then
    Result:=gtrWindow
  else
  if Control.StyleClass = 'Surface' then
    Result:=gtrSurface
  else
  if Control.StyleClass = 'Card' then
    Result:=gtrCard
  else
  if Control.StyleClass = 'Muted' then
    Result:=gtrMutedLabel
  else
  if Control.StyleClass = 'Price' then
    Result:=gtrPriceLabel
  else
  if Control.StyleClass = 'Success' then
    Result:=gtrSuccessLabel
  else
  if (Control IS TGuiButton) AND (Control.StyleClass = 'Primary') then
    Result:=gtrPrimaryButton
  else
  if (Control IS TGuiButton) AND (Control.StyleClass = 'Quiet') then
    Result:=gtrQuietButton
  else
  if (Control IS TGuiButton) OR (Control IS TGuiGameControl) then
    Result:=gtrButton
  else
  if Control IS TGuiTimecodeEdit then
    Result:=gtrEdit
  else
  if Control IS TGuiCurveEditor then
    Result:=gtrListBox
  else
  if Control IS TGuiNodeEditor then
    Result:=gtrListBox
  else
  if Control IS TGuiDataGrid then
    Result:=gtrListView
  else
  if Control IS TGuiHotkeyEdit then
    Result:=gtrEdit
  else
  if Control IS TGuiTagEdit then
    Result:=gtrEdit
  else
  if Control IS TGuiBreadcrumb then
    Result:=gtrEdit
  else
  if Control IS TGuiCommandPalette then
    Result:=gtrCard
  else
  if Control IS TGuiCalendar then
    Result:=gtrListBox
  else
  if Control IS TGuiDatePicker then
    Result:=gtrEdit
  else
  if Control IS TGuiTimePicker then
    Result:=gtrEdit
  else
  if Control IS TGuiFontPicker then
    Result:=gtrCard
  else
  if Control IS TGuiCodeEditor then
    Result:=gtrMemo
  else
  if (Control IS TGuiRichText) OR (Control IS TGuiChatBox) then
    Result:=gtrListBox
  else
  if Control IS TGuiKeyframeEditor then
    Result:=gtrListBox
  else
  if Control IS TGuiWaveform then
    Result:=gtrListBox
  else
  if Control IS TGuiXYPad then
    Result:=gtrListBox
  else
  if Control IS TGuiPanControl then
    Result:=gtrSlider
  else
  if Control IS TGuiColorWheel then
    Result:=gtrListBox
  else
  if Control IS TGuiGradientEditor then
    Result:=gtrCard
  else
  if Control IS TGuiFileBrowser then
    Result:=gtrPanel
  else
  if Control IS TGuiNotificationCenter then
    Result:=gtrCard
  else
  if Control IS TGuiLinkLabel then
    Result:=gtrLinkLabel
  else
  if Control IS TGuiMemo then
    Result:=gtrMemo
  else
  if (Control IS TGuiEdit) AND NOT (Control IS TGuiSpinEdit) AND NOT (Control IS TGuiComboBox) then
    Result:=gtrEdit
  else
  if (Control IS TGuiListBox) OR (Control IS TGuiWheelPicker) OR (Control IS TGuiThumbnailList) then
    Result:=gtrListBox
  else
  if Control IS TGuiListView then
    Result:=gtrListView
  else
  if (Control IS TGuiHeaderControl) OR (Control IS TGuiExpander) then
    Result:=gtrHeaderControl
  else
  if Control IS TGuiTreeView then
    Result:=gtrTreeView
  else
  if (Control IS TGuiSlider) OR (Control IS TGuiRangeSlider) then
    Result:=gtrSlider
  else
  if Control IS TGuiScrollBar then
    Result:=gtrScrollBar
  else
  if Control IS TGuiSplitter then
    Result:=gtrSplitter
  else
  if (Control IS TGuiProgressBar) OR (Control IS TGuiActivityIndicator) OR (Control IS TGuiMeterBank) OR (Control IS TGuiVUMeter) then
    Result:=gtrProgressBar
  else
  if Control IS TGuiSpinEdit then
    Result:=gtrSpinEdit
  else
  if Control IS TGuiComboBox then
    Result:=gtrComboBox
  else
  if (Control IS TGuiTabControl) OR (Control IS TGuiPageIndicator) OR (Control IS TGuiDocumentTabs) then
    Result:=gtrTabControl
  else
  if Control IS TGuiPageControl then
    Result:=gtrPageControl
  else
  if Control IS TGuiMenuBar then
    Result:=gtrMenuBar
  else
  if Control IS TGuiLabel then
    Result:=gtrLabel
  else
  if Control IS TGuiPanel then
    Result:=gtrPanel
  else
    Result:=gtrPanel;
end;

procedure GuiApplyTheme(AControl: TObject; const ATheme: TGuiTheme);
var
  Control: TGuiControl;
  I: Integer;
  Role: TGuiThemeRole;
  CurrentStyle: TGuiStyle;
begin
  if NOT (AControl IS TGuiControl) then
    Exit;

  Control:=TGuiControl(AControl);

  Role:=GuiThemeRoleFor(Control);
  CurrentStyle:=GuiThemeStyle(ATheme, Role);
  if Control IS TGuiGradientEditor then CurrentStyle.CheckedBorderColor:=ATheme.FocusAccent;
  if (Control IS TGuiCheckBox) OR (Control IS TGuiRadioButton) OR (Control IS TGuiToggleSwitch) then
  begin
    CurrentStyle.BorderColor:=GuiMixColor(ATheme.ControlBorder, ATheme.MutedText, 0.56);
    CurrentStyle.HoverBorderColor:=ATheme.FocusAccent;
    CurrentStyle.Background:=GuiColorDrawable(ATheme.SurfaceBackground);
    CurrentStyle.CheckedBackgroundColor:=GuiMixColor(ATheme.SurfaceBackground, ATheme.PrimaryAccent, 0.32);
    CurrentStyle.CheckedBackground:=GuiColorDrawable(CurrentStyle.CheckedBackgroundColor);
  end;
  if (Control IS TGuiTabControl) OR (Control IS TGuiPageControl) OR (Control IS TGuiTabButton) then
  begin
    CurrentStyle.CheckedBackgroundColor:=GuiMixColor(ATheme.PanelBackground, ATheme.Text, 0.08);
    CurrentStyle.CheckedBackground:=GuiColorDrawable(CurrentStyle.CheckedBackgroundColor);
  end;
  if ATheme.ClassicEdges AND (Control IS TGuiScrollBox) then CurrentStyle.Sunken:=True;
  if ATheme.ClassicEdges AND ((Control IS TGuiCheckBox) OR (Control IS TGuiRadioButton)) then
  begin
    CurrentStyle.Sunken:=True;
    CurrentStyle.CheckedBackground:=CurrentStyle.Background;
    CurrentStyle.HoverBackground:=CurrentStyle.Background;
    CurrentStyle.PressedBackground:=CurrentStyle.Background;
  end;
  Control.Style:=CurrentStyle;
  Control.BackgroundColor:=Control.Style.BackgroundColor;
  Control.BorderColor:=Control.Style.BorderColor;
  Control.TextColor:=Control.Style.TextColor;
  Control.TextOffset:=GuiThemeTextOffset(ATheme, Role);

  if Control IS TGuiSearchEdit then
    TGuiSearchEdit(Control).SuggestionStyle:=GuiThemeStyle(ATheme, gtrListBox);
  if Control IS TGuiFrame then
  begin
    TGuiFrame(Control).HeaderColor:=ATheme.CardBackground;
    TGuiFrame(Control).FooterColor:=ATheme.SurfaceBackground;
    TGuiFrame(Control).HeaderTextColor:=ATheme.SuccessText;
    if ATheme.HeaderBackground.A > 0 then
    begin
      TGuiFrame(Control).HeaderColor:=ATheme.HeaderBackground;
      TGuiFrame(Control).HeaderTextColor:=ATheme.Text;
    end;
  end;

  GuiApplyThemeMetrics(Control, ATheme, Role);

  for I:=0 to Control.ChildCount - 1 do
    GuiApplyTheme(Control.Children[I], ATheme);
  if Assigned(Control.Overrides) then
    Control.Overrides.Apply(Control);
end;

end.
