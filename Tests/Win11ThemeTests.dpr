program Win11ThemeTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.DevTools.Theme, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF;

procedure Check(AOK: Boolean; const AName: String);
begin
  if NOT AOK then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

function Luminance(const AColor: TGuiColor): Double;
  function Linear(AByte: Byte): Double;
  begin
    Result:=AByte / 255;
    if Result <= 0.04045 then Result:=Result / 12.92 else Result:=Power((Result + 0.055) / 1.055, 2.4);
  end;
begin
  Result:=0.2126 * Linear(AColor.R) + 0.7152 * Linear(AColor.G) + 0.0722 * Linear(AColor.B);
end;

function Contrast(const A, B: TGuiColor): Double;
var
  X, Y: Double;
begin
  X:=Luminance(A);
  Y:=Luminance(B);
  Result:=(Max(X, Y) + 0.05) / (Min(X, Y) + 0.05);
end;

procedure CheckPreset(const AName: String; const ATheme: TGuiTheme);
var
  Preview: TGuiPanel;
  Designer: TGuiThemeDesigner;
  S: TGuiStyle;
  Path: String;
begin
  Check((ATheme.Metrics.ControlHeight = 32) AND (ATheme.Metrics.FontSize = 14), AName + ' comfortable');
  Check((Contrast(ATheme.Text, ATheme.SelectionBackground) >= 4.5) AND
    (Contrast(ATheme.MutedText, ATheme.WindowBackground) >= 4.5), AName + ' selected and secondary text');
  S:=GuiThemeStyle(ATheme, gtrPrimaryButton);
  Check((Contrast(S.TextColor, S.BackgroundColor) >= 4.5) AND (Contrast(S.TextColor, S.HoverBackgroundColor) >= 4.5) AND
    (Contrast(S.TextColor, S.PressedBackgroundColor) >= 4.5), AName + ' primary contrast');
  S:=GuiThemeStyle(ATheme, gtrEdit);
  Check((S.FocusWidth >= 2) AND (Contrast(S.FocusedBorderColor, S.BackgroundColor) >= 3), AName + ' input focus');
  Check((S.InputUnderline.A > 0) AND (GuiThemeStyle(ATheme, gtrButton).InputUnderline.A = 0), AName + ' input underline');
  if FindCmdLineSwitch('export') then GuiSaveThemeToIni('Themes/' + AName + '.gui-theme.ini', ATheme);
  Path:=ChangeFileExt(ParamStr(0), '.test.ini');
  Preview:=TGuiPanel.Create;
  try
    Designer:=TGuiThemeDesigner.Create(Preview, GuiReactorTheme);
    try
      Designer.Edit(ATheme);
      Designer.Save(Path);
      Designer.Revert;
      Designer.Load(Path);
      Check((GuiColorToHex(Designer.Current.PrimaryAccent) = GuiColorToHex(ATheme.PrimaryAccent)) AND
        (GuiColorToHex(Preview.BackgroundColor) = GuiColorToHex(ATheme.PanelBackground)) AND
        (Designer.Current.Metrics.ControlHeight = 32) AND (Designer.Current.Metrics.ControlCornerRadius = 4) AND
        (GuiColorToHex(Designer.Current.InputUnderline) = GuiColorToHex(ATheme.InputUnderline)) AND
        (Designer.Current.SurfaceGradientStrength = 0), AName + ' designer INI round trip');
    finally
      Designer.Free;
      DeleteFile(Path);
    end;
  finally
    Preview.Free;
  end;
end;

procedure CheckHost(Host: TGuiSDL3Host);
var
  Event: TSDL_Event;
  List: TGuiListBox;
  Edit: TGuiEdit;
  Dialog: TGuiDialog;
  Popup: TGuiPopupMenu;
  I: Integer;
begin
  Event:=Default(TSDL_Event);
  Event.type_:=SDL_EVENT_SYSTEM_THEME_CHANGED;
  Check(NOT Host.ProcessEvent(Event), 'system theme is opt-in');
  List:=TGuiListBox.Create;
  Host.Context.Root.Add(List);
  List.Bounds:=GuiRect(0, 0, 160, 120);
  for I:=0 to 29 do List.Items.Add(IntToStr(I));
  Edit:=TGuiEdit.Create;
  Host.Context.Root.Add(Edit);
  Edit.Bounds:=GuiRect(170, 0, 145, 32);
  Edit.Text:='a selection';
  Popup:=TGuiPopupMenu.Create;
  Host.Context.Layers[glkPopup].Add(Popup);
  Popup.Menu.Add('Copy');
  Dialog:=TGuiDialog.Create;
  Host.Context.Root.Add(Dialog);
  Dialog.Bounds:=GuiRect(40, 50, 260, 140);
  Dialog.WindowMode:=gdwmResizable;
  Dialog.FloatScope:=gtfsDesktop;
  Host.UseWin11Theme(gwmLight);
  Host.Context.UpdateLayout;
  Check(Host.FloatOnDesktop(Dialog, GuiPoint(30, 30)), 'detach a themed dialog');
  List.SelectedIndex:=9;
  List.ScrollY:=256;
  Host.Context.SetFocus(Edit);
  Edit.SetSelection(2, 11);
  Host.UseWin11Theme(gwmDark);
  Host.Context.UpdateLayout;
  Check((List.SelectedIndex = 9) AND (List.ScrollY = 256) AND (Edit.SelectedText = 'selection') AND
    (Host.Context.FocusedControl = Edit), 'selection, scroll and focus survive theme switch');
  Check((Popup.Style.TextColor.R = GuiWin11DarkTheme.Text.R) AND (Dialog.Style.TextColor.R = Popup.Style.TextColor.R) AND
    (Host.Context.Layers[glkPopup].BackgroundColor.A = 0) AND (Host.Context.Peers[0].TooltipStyle.BackgroundColor.A = 255),
    'popup, tooltip and detached dialog update with transparent layer');
  Check(NOT Host.ProcessEvent(Event) AND (Edit.Style.TextColor.R = GuiWin11DarkTheme.Text.R), 'explicit mode ignores system change');
  Host.UseWin11Theme(gwmSystem, gtdCompact, True);
  Check(Host.ProcessEvent(Event) AND (List.ItemHeight = 26), 'system change preserves density');
  Host.ApplyTheme(GuiStudioTheme);
  Check(NOT Host.ProcessEvent(Event) AND (List.ItemHeight = 24), 'applying Studio stops following system');
end;

procedure CheckRaster(ARenderer: PSDL_Renderer);
var
  Font: TGuiSDLTTFFontRenderer;
  Original: TGuiSize;
  Bytes: Int64;
  procedure Draw;
  begin
    Font.DrawText(ARenderer, 'Folio', GuiRect(2, 2, 150, 40), GuiColor(0, 0, 0), ghtaLeft, gvtaCenter);
  end;
begin
  Font:=TGuiSDLTTFFontRenderer.Create(GuiDefaultFontFile, 14);
  try
    Original:=Font.MeasureText('Folio');
    Draw;
    Bytes:=Font.TextureBytes;
    Font.RasterScale:=1.5;
    Check((Bytes > 0) AND (Font.TextureBytes = 0), 'scale change drops old text textures');
    Draw;
    Check((Font.TextureBytes > Bytes) AND (Font.MeasureText('Folio').Width = Original.Width), 'denser glyphs retain logical width');
    Font.RasterScale:=1;
    Draw;
    Check(Font.TextureBytes = Bytes, 'return to original raster density');
  finally
    Font.Free;
  end;
end;

var
  Window: PSDL_Window;
  Renderer: PSDL_Renderer;
  Host: TGuiSDL3Host;
begin
  CheckPreset('Win11Light', GuiWin11LightTheme);
  CheckPreset('Win11Dark', GuiWin11DarkTheme);
  Check((GuiResolveWin11Theme(gwmSystem, SDL_SYSTEM_THEME_UNKNOWN).Text.R = GuiWin11LightTheme.Text.R) AND
    (GuiResolveWin11Theme(gwmSystem, SDL_SYSTEM_THEME_UNKNOWN, gtdCompact, True).Text.R = GuiWin11DarkTheme.Text.R) AND
    (GuiResolveWin11Theme(gwmLight, SDL_SYSTEM_THEME_DARK).Text.R = GuiWin11LightTheme.Text.R) AND
    (GuiResolveWin11Theme(gwmSystem, SDL_SYSTEM_THEME_DARK).Text.R = GuiWin11DarkTheme.Text.R), 'system mode and fallback');
  if NOT SDL_Init(SDL_INIT_VIDEO) then raise Exception.Create(String(SDL_GetError));
  try
    Window:=SDL_CreateWindow('Themes', 400, 200, SDL_WINDOW_HIDDEN);
    if NOT Assigned(Window) then raise Exception.Create(String(SDL_GetError));
    Renderer:=GuiCreateSDLRenderer(Window, nil);
    if NOT Assigned(Renderer) then raise Exception.Create(String(SDL_GetError));
    Host:=TGuiSDL3Host.Create(Renderer);
    CheckHost(Host);
    CheckRaster(Renderer);
  finally
    Host.Free;
    SDL_DestroyRenderer(Renderer);
    SDL_DestroyWindow(Window);
    SDL_Quit;
  end;
end.
