unit PasSDL3.GUI.Theme.Files;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes,
  SysUtils,
  IniFiles,
  PasSDL3.GUI.Types,
  PasSDL3.GUI.Theme;

function GuiColorToHex(const AColor: TGuiColor): String;
function GuiColorFromHex(const AValue: String; const ADefault: TGuiColor): TGuiColor;
function GuiLoadThemeFromIni(const AFileName: String; const ABaseTheme: TGuiTheme): TGuiTheme;
function GuiLoadThemeFromString(const AText: String; const ABaseTheme: TGuiTheme): TGuiTheme;
procedure GuiSaveThemeToIni(const AFileName: String; const ATheme: TGuiTheme);

implementation

function GuiColorToHex(const AColor: TGuiColor): String;
begin
  Result:=Format('#%.2x%.2x%.2x%.2x', [AColor.R, AColor.G, AColor.B, AColor.A]);
end;

function GuiColorFromHex(const AValue: String; const ADefault: TGuiColor): TGuiColor;
var
  Value: String;
begin
  Result:=ADefault;
  Value:=Trim(AValue);

  if (Value <> '') AND (Value[1] = '#') then
    Delete(Value, 1, 1);

  if Length(Value) = 6 then
  begin
    Result.R:=StrToIntDef('$' + Copy(Value, 1, 2), ADefault.R);
    Result.G:=StrToIntDef('$' + Copy(Value, 3, 2), ADefault.G);
    Result.B:=StrToIntDef('$' + Copy(Value, 5, 2), ADefault.B);
    Result.A:=255;
  end else
  if Length(Value) = 8 then
  begin
    Result.R:=StrToIntDef('$' + Copy(Value, 1, 2), ADefault.R);
    Result.G:=StrToIntDef('$' + Copy(Value, 3, 2), ADefault.G);
    Result.B:=StrToIntDef('$' + Copy(Value, 5, 2), ADefault.B);
    Result.A:=StrToIntDef('$' + Copy(Value, 7, 2), ADefault.A);
  end;
end;

function ReadColor(AIni: TCustomIniFile; const AName: String; const ADefault: TGuiColor): TGuiColor;
begin
  Result:=GuiColorFromHex(AIni.ReadString('Colors', AName, GuiColorToHex(ADefault)), ADefault);
end;

{ Files are portable between locales. Older themes used the local separator. }
function ReadMetric(AIni: TCustomIniFile; const ASection, AName: String; ADefault: TGuiFloat): TGuiFloat;
var
  Settings: TFormatSettings;
  Value: String;
begin
  Settings:=FormatSettings;
  Settings.DecimalSeparator:='.';
  Value:=StringReplace(AIni.ReadString(ASection, AName, ''), ',', '.', []);
  Result:=StrToFloatDef(Value, ADefault, Settings);
end;

procedure WriteMetric(AIni: TCustomIniFile; const ASection, AName: String; AValue: TGuiFloat);
var
  Settings: TFormatSettings;
begin
  Settings:=FormatSettings;
  Settings.DecimalSeparator:='.';
  AIni.WriteString(ASection, AName, FloatToStrF(AValue, ffGeneral, 9, 0, Settings));
end;

function ReadBox(AIni: TCustomIniFile; const ASection, AName: String; const ADefault: TGuiBox): TGuiBox;
begin
  Result.Left:=ReadMetric(AIni, ASection, AName + 'Left', ADefault.Left);
  Result.Top:=ReadMetric(AIni, ASection, AName + 'Top', ADefault.Top);
  Result.Right:=ReadMetric(AIni, ASection, AName + 'Right', ADefault.Right);
  Result.Bottom:=ReadMetric(AIni, ASection, AName + 'Bottom', ADefault.Bottom);
end;

procedure WriteColor(AIni: TCustomIniFile; const AName: String; const AColor: TGuiColor);
begin
  AIni.WriteString('Colors', AName, GuiColorToHex(AColor));
end;

procedure WriteBox(AIni: TCustomIniFile; const ASection, AName: String; const ABox: TGuiBox);
begin
  WriteMetric(AIni, ASection, AName + 'Left', ABox.Left);
  WriteMetric(AIni, ASection, AName + 'Top', ABox.Top);
  WriteMetric(AIni, ASection, AName + 'Right', ABox.Right);
  WriteMetric(AIni, ASection, AName + 'Bottom', ABox.Bottom);
end;

function LoadTheme(const AFileName, AText: String; const ABaseTheme: TGuiTheme): TGuiTheme;
var
  Ini: TMemIniFile;
  Lines: TStringList;
  Metrics: TGuiThemeMetrics;
  TextOffset: TGuiPoint;
begin
  Result:=ABaseTheme;
  Metrics:=Result.Metrics;
  TextOffset:=Result.ControlTextOffset;
  Ini:=TMemIniFile.Create(AFileName);
  try
    if AText <> '' then
    begin
      Lines:=TStringList.Create;
      try
        Lines.Text:=AText;
        Ini.SetStrings(Lines);
      finally
        Lines.Free;
      end;
    end;
    Result.WindowBackground:=ReadColor(Ini, 'WindowBackground', Result.WindowBackground);
    Result.PanelBackground:=ReadColor(Ini, 'PanelBackground', Result.PanelBackground);
    Result.PanelBorder:=ReadColor(Ini, 'PanelBorder', Result.PanelBorder);
    Result.SurfaceBackground:=ReadColor(Ini, 'SurfaceBackground', Result.SurfaceBackground);
    Result.CardBackground:=ReadColor(Ini, 'CardBackground', Result.CardBackground);
    Result.CardBorder:=ReadColor(Ini, 'CardBorder', Result.CardBorder);
    Result.ControlBackground:=ReadColor(Ini, 'ControlBackground', Result.ControlBackground);
    Result.ControlBorder:=ReadColor(Ini, 'ControlBorder', Result.ControlBorder);
    Result.PrimaryAccent:=ReadColor(Ini, 'PrimaryAccent', Result.PrimaryAccent);
    Result.SecondaryAccent:=ReadColor(Ini, 'SecondaryAccent', Result.SecondaryAccent);
    Result.FocusAccent:=ReadColor(Ini, 'FocusAccent', Result.FocusAccent);
    Result.Text:=ReadColor(Ini, 'Text', Result.Text);
    Result.MutedText:=ReadColor(Ini, 'MutedText', Result.MutedText);
    Result.PriceText:=ReadColor(Ini, 'PriceText', Result.PriceText);
    Result.SuccessText:=ReadColor(Ini, 'SuccessText', Result.SuccessText);
    Result.SelectionBackground:=ReadColor(Ini, 'SelectionBackground', Result.SelectionBackground);
    Result.SurfaceHighlight:=ReadColor(Ini, 'SurfaceHighlight', Result.SurfaceHighlight);
    Result.PopupShadow:=ReadColor(Ini, 'PopupShadow', Result.PopupShadow);
    Result.HeaderBackground:=ReadColor(Ini, 'HeaderBackground', Result.HeaderBackground);
    Result.InputBorder:=ReadColor(Ini, 'InputBorder', Result.InputBorder);
    Result.InputUnderline:=ReadColor(Ini, 'InputUnderline', Result.InputUnderline);
    Result.SliderThumbColor:=ReadColor(Ini, 'SliderThumbColor', Result.SliderThumbColor);
    Result.SliderTrackColor:=ReadColor(Ini, 'SliderTrackColor', Result.SliderTrackColor);
    Result.ScrollThumbColor:=ReadColor(Ini, 'ScrollThumbColor', Result.ScrollThumbColor);
    Result.ScrollThumbBorderColor:=ReadColor(Ini, 'ScrollThumbBorderColor', Result.ScrollThumbBorderColor);
    Result.ScrollThumbHighlightColor:=ReadColor(Ini, 'ScrollThumbHighlightColor', Result.ScrollThumbHighlightColor);

    TextOffset.X:=ReadMetric(Ini, 'Theme', 'ControlTextOffsetX', TextOffset.X);
    TextOffset.Y:=ReadMetric(Ini, 'Theme', 'ControlTextOffsetY', TextOffset.Y);
    Result.ControlTextOffset:=TextOffset;
    Result.ControlBorderWidth:=ReadMetric(Ini, 'Theme', 'ControlBorderWidth', Result.ControlBorderWidth);
    Result.SurfaceGradientStrength:=ReadMetric(Ini, 'Theme', 'SurfaceGradientStrength', Result.SurfaceGradientStrength);
    Result.SelectionIndicatorWidth:=ReadMetric(Ini, 'Theme', 'SelectionIndicatorWidth', Result.SelectionIndicatorWidth);
    Result.FocusHaloStrength:=ReadMetric(Ini, 'Theme', 'FocusHaloStrength', Result.FocusHaloStrength);
    Result.ClassicEdges:=Ini.ReadBool('Theme', 'ClassicEdges', Result.ClassicEdges);
    { Older complete palettes predate the pixel edge setting. }
    Result.PixelEdges:=Ini.ReadBool('Theme', 'PixelEdges', Result.PixelEdges AND NOT Ini.ValueExists('Theme', 'ClassicEdges'));
    if Ini.ValueExists('Theme', 'ClassicEdges') then Result.PixelFontScale:=0;
    Result.PixelFontScale:=Ini.ReadInteger('Theme', 'PixelFontScale', Result.PixelFontScale);
    Result.SliderShowFill:=Ini.ReadBool('Theme', 'SliderShowFill', Result.SliderShowFill);

    Metrics.Spacing:=ReadMetric(Ini, 'Metrics', 'Spacing', Metrics.Spacing);
    Metrics.SmallSpacing:=ReadMetric(Ini, 'Metrics', 'SmallSpacing', Metrics.SmallSpacing);
    Metrics.LargeSpacing:=ReadMetric(Ini, 'Metrics', 'LargeSpacing', Metrics.LargeSpacing);
    Metrics.ControlHeight:=ReadMetric(Ini, 'Metrics', 'ControlHeight', Metrics.ControlHeight);
    Metrics.CompactControlHeight:=ReadMetric(Ini, 'Metrics', 'CompactControlHeight', Metrics.CompactControlHeight);
    Metrics.ItemHeight:=ReadMetric(Ini, 'Metrics', 'ItemHeight', Metrics.ItemHeight);
    Metrics.RowHeight:=ReadMetric(Ini, 'Metrics', 'RowHeight', Metrics.RowHeight);
    Metrics.HeaderHeight:=ReadMetric(Ini, 'Metrics', 'HeaderHeight', Metrics.HeaderHeight);
    Metrics.LineHeight:=ReadMetric(Ini, 'Metrics', 'LineHeight', Metrics.LineHeight);
    Metrics.ScrollBarSize:=ReadMetric(Ini, 'Metrics', 'ScrollBarSize', Metrics.ScrollBarSize);
    Metrics.ControlCornerRadius:=ReadMetric(Ini, 'Metrics', 'ControlCornerRadius', Metrics.ControlCornerRadius);
    Metrics.PanelCornerRadius:=ReadMetric(Ini, 'Metrics', 'PanelCornerRadius', Metrics.PanelCornerRadius);
    Metrics.FocusWidth:=ReadMetric(Ini, 'Metrics', 'FocusWidth', Metrics.FocusWidth);
    Metrics.FontSize:=ReadMetric(Ini, 'Metrics', 'FontSize', Metrics.FontSize);
    Metrics.SliderTrackSize:=ReadMetric(Ini, 'Metrics', 'SliderTrackSize', Metrics.SliderTrackSize);
    Metrics.SliderThumbSize:=ReadMetric(Ini, 'Metrics', 'SliderThumbSize', Metrics.SliderThumbSize);
    Metrics.ScrollThumbSize:=ReadMetric(Ini, 'Metrics', 'ScrollThumbSize', Metrics.ScrollThumbSize);
    Metrics.ScrollThumbRadius:=ReadMetric(Ini, 'Metrics', 'ScrollThumbRadius', Metrics.ScrollThumbRadius);
    Metrics.ControlPadding:=ReadBox(Ini, 'Metrics', 'ControlPadding', Metrics.ControlPadding);
    Metrics.TextPadding:=ReadBox(Ini, 'Metrics', 'TextPadding', Metrics.TextPadding);
    Metrics.ButtonPadding:=ReadBox(Ini, 'Metrics', 'ButtonPadding', Metrics.ButtonPadding);
    Metrics.CheckPadding:=ReadBox(Ini, 'Metrics', 'CheckPadding', Metrics.CheckPadding);
    Result.Metrics:=Metrics;
  finally
    Ini.Free;
  end;
end;

function GuiLoadThemeFromIni(const AFileName: String; const ABaseTheme: TGuiTheme): TGuiTheme;
begin
  Result:=LoadTheme(AFileName, '', ABaseTheme);
end;

function GuiLoadThemeFromString(const AText: String; const ABaseTheme: TGuiTheme): TGuiTheme;
begin
  Result:=LoadTheme('', AText, ABaseTheme);
end;

procedure GuiSaveThemeToIni(const AFileName: String; const ATheme: TGuiTheme);
var
  Ini: TMemIniFile;
begin
  Ini:=TMemIniFile.Create(AFileName);
  try
    WriteColor(Ini, 'WindowBackground', ATheme.WindowBackground);
    WriteColor(Ini, 'PanelBackground', ATheme.PanelBackground);
    WriteColor(Ini, 'PanelBorder', ATheme.PanelBorder);
    WriteColor(Ini, 'SurfaceBackground', ATheme.SurfaceBackground);
    WriteColor(Ini, 'CardBackground', ATheme.CardBackground);
    WriteColor(Ini, 'CardBorder', ATheme.CardBorder);
    WriteColor(Ini, 'ControlBackground', ATheme.ControlBackground);
    WriteColor(Ini, 'ControlBorder', ATheme.ControlBorder);
    WriteColor(Ini, 'PrimaryAccent', ATheme.PrimaryAccent);
    WriteColor(Ini, 'SecondaryAccent', ATheme.SecondaryAccent);
    WriteColor(Ini, 'FocusAccent', ATheme.FocusAccent);
    WriteColor(Ini, 'Text', ATheme.Text);
    WriteColor(Ini, 'MutedText', ATheme.MutedText);
    WriteColor(Ini, 'PriceText', ATheme.PriceText);
    WriteColor(Ini, 'SuccessText', ATheme.SuccessText);
    WriteColor(Ini, 'SelectionBackground', ATheme.SelectionBackground);
    WriteColor(Ini, 'SurfaceHighlight', ATheme.SurfaceHighlight);
    WriteColor(Ini, 'PopupShadow', ATheme.PopupShadow);
    WriteColor(Ini, 'HeaderBackground', ATheme.HeaderBackground);
    WriteColor(Ini, 'InputBorder', ATheme.InputBorder);
    WriteColor(Ini, 'InputUnderline', ATheme.InputUnderline);
    WriteColor(Ini, 'SliderThumbColor', ATheme.SliderThumbColor);
    WriteColor(Ini, 'SliderTrackColor', ATheme.SliderTrackColor);
    WriteColor(Ini, 'ScrollThumbColor', ATheme.ScrollThumbColor);
    WriteColor(Ini, 'ScrollThumbBorderColor', ATheme.ScrollThumbBorderColor);
    WriteColor(Ini, 'ScrollThumbHighlightColor', ATheme.ScrollThumbHighlightColor);

    WriteMetric(Ini, 'Theme', 'ControlTextOffsetX', ATheme.ControlTextOffset.X);
    WriteMetric(Ini, 'Theme', 'ControlTextOffsetY', ATheme.ControlTextOffset.Y);
    WriteMetric(Ini, 'Theme', 'ControlBorderWidth', ATheme.ControlBorderWidth);
    WriteMetric(Ini, 'Theme', 'SurfaceGradientStrength', ATheme.SurfaceGradientStrength);
    WriteMetric(Ini, 'Theme', 'SelectionIndicatorWidth', ATheme.SelectionIndicatorWidth);
    WriteMetric(Ini, 'Theme', 'FocusHaloStrength', ATheme.FocusHaloStrength);
    Ini.WriteBool('Theme', 'ClassicEdges', ATheme.ClassicEdges);
    Ini.WriteBool('Theme', 'PixelEdges', ATheme.PixelEdges);
    Ini.WriteInteger('Theme', 'PixelFontScale', ATheme.PixelFontScale);
    Ini.WriteBool('Theme', 'SliderShowFill', ATheme.SliderShowFill);

    WriteMetric(Ini, 'Metrics', 'Spacing', ATheme.Metrics.Spacing);
    WriteMetric(Ini, 'Metrics', 'SmallSpacing', ATheme.Metrics.SmallSpacing);
    WriteMetric(Ini, 'Metrics', 'LargeSpacing', ATheme.Metrics.LargeSpacing);
    WriteMetric(Ini, 'Metrics', 'ControlHeight', ATheme.Metrics.ControlHeight);
    WriteMetric(Ini, 'Metrics', 'CompactControlHeight', ATheme.Metrics.CompactControlHeight);
    WriteMetric(Ini, 'Metrics', 'ItemHeight', ATheme.Metrics.ItemHeight);
    WriteMetric(Ini, 'Metrics', 'RowHeight', ATheme.Metrics.RowHeight);
    WriteMetric(Ini, 'Metrics', 'HeaderHeight', ATheme.Metrics.HeaderHeight);
    WriteMetric(Ini, 'Metrics', 'LineHeight', ATheme.Metrics.LineHeight);
    WriteMetric(Ini, 'Metrics', 'ScrollBarSize', ATheme.Metrics.ScrollBarSize);
    WriteMetric(Ini, 'Metrics', 'ControlCornerRadius', ATheme.Metrics.ControlCornerRadius);
    WriteMetric(Ini, 'Metrics', 'PanelCornerRadius', ATheme.Metrics.PanelCornerRadius);
    WriteMetric(Ini, 'Metrics', 'FocusWidth', ATheme.Metrics.FocusWidth);
    WriteMetric(Ini, 'Metrics', 'FontSize', ATheme.Metrics.FontSize);
    WriteMetric(Ini, 'Metrics', 'SliderTrackSize', ATheme.Metrics.SliderTrackSize);
    WriteMetric(Ini, 'Metrics', 'SliderThumbSize', ATheme.Metrics.SliderThumbSize);
    WriteMetric(Ini, 'Metrics', 'ScrollThumbSize', ATheme.Metrics.ScrollThumbSize);
    WriteMetric(Ini, 'Metrics', 'ScrollThumbRadius', ATheme.Metrics.ScrollThumbRadius);
    WriteBox(Ini, 'Metrics', 'ControlPadding', ATheme.Metrics.ControlPadding);
    WriteBox(Ini, 'Metrics', 'TextPadding', ATheme.Metrics.TextPadding);
    WriteBox(Ini, 'Metrics', 'ButtonPadding', ATheme.Metrics.ButtonPadding);
    WriteBox(Ini, 'Metrics', 'CheckPadding', ATheme.Metrics.CheckPadding);
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
end;

end.
