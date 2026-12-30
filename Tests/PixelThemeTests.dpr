program PixelThemeTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI, PasSDL3.GUI.Core, PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files,
  PasSDL3.GUI.Pixel, PasSDL3.GUI.Fonts.Pixel, DataTestCanvas;

type
  TProbe = class(TDataTestCanvas)
    FTop, FBottom: Byte;
    FScale: Integer;
    procedure FillRect(const ARect: TGuiRect; const AColor: TGuiColor); override;
  end;

procedure TProbe.FillRect(const ARect: TGuiRect; const AColor: TGuiColor);
begin
  inherited;
  FScale:=PixelFontScale;
  if GuiRectContains(ARect, GuiPoint(30, 2)) then FTop:=AColor.R;
  if GuiRectContains(ARect, GuiPoint(30, 21)) then FBottom:=AColor.R;
end;

procedure Check(OK: Boolean; const Msg: String);
begin
  if NOT OK then raise Exception.Create(Msg);
  WriteLn('PASS: ', Msg);
end;

var
  Theme, Loaded: TGuiTheme;
  Path: String;
  Button: TGuiButton;
  C: TProbe;
  R, S: TGuiRect;
  I, J: Integer;
begin
  Check((GuiButtonStyle.PixelFontScale = 0) AND NOT GuiButtonStyle.PixelEdges, 'Unthemed controls keep renderer fonts');
  Theme:=GuiPixelTheme;
  Check(Theme.PixelEdges AND NOT Theme.ClassicEdges AND (Theme.PixelFontScale = 2), 'Pixel preset');
  if FindCmdLineSwitch('export') then GuiSaveThemeToIni('Themes/Pixel.gui-theme.ini', Theme);
  Path:=ChangeFileExt(ParamStr(0), '.test.ini');
  try
    GuiSaveThemeToIni(Path, Theme);
    Loaded:=GuiLoadThemeFromIni(Path, GuiWin95Theme);
    Check(Loaded.PixelEdges AND NOT Loaded.ClassicEdges AND (Loaded.PixelFontScale = 2) AND
      (Loaded.PrimaryAccent.G = Theme.PrimaryAccent.G), 'Pixel theme INI round trip');
    GuiSaveThemeToIni(Path, GuiStudioTheme);
    Loaded:=GuiLoadThemeFromIni(Path, Theme);
    Check(NOT Loaded.PixelEdges AND (Loaded.PixelFontScale = 0), 'Modern theme resets pixel mode');
  finally
    DeleteFile(Path);
  end;
  R:=GuiPixelRect(GuiRect(2.4, 0, 3.2, 1));
  S:=GuiPixelRect(GuiRect(5.6, 0, 3.2, 1));
  Check(R.Left + R.Width = S.Left, 'Adjacent snapped edges meet');
  for I:=32 to 126 do
    for J:=1 to 7 do
      if GUI_PIXEL_GLYPHS[I, J] >= 1 SHL GUI_PIXEL_GLYPHS[I, 0] then
        raise Exception.Create('Invalid pixel glyph width');
  Check((GuiPixelTextSize('ii', 2).Width = 6) AND (GuiPixelTextSize('W', 1).Width = 5) AND
    (GuiPixelTextSize('p', 2).Height = 14) AND (GuiPixelGlyphIndex($1F600) = Ord('?')), 'Pixel type metrics');
  C:=TProbe.Create;
  Button:=TGuiButton.Create;
  try
    Button.Bounds:=GuiRect(0, 0, 60, 24);
    GuiApplyTheme(Button, Theme);
    Button.Paint(C);
    Check((C.FScale = 2) AND (C.PixelFontScale = 0), 'Subtree font scale is scoped to the paint call');
    Check(Button.Style.PixelEdges AND (C.FTop > C.FBottom), 'Raised pixel face');
    Button.Pressed:=True;
    Button.Hovered:=True;
    Button.Paint(C);
    Check((C.FTop < C.FBottom) AND (C.ClipDepth = 0), 'Pressed face reverses highlight');
    GuiApplyTheme(Button, GuiWin95Theme);
    Check(Button.Style.ClassicEdges AND NOT Button.Style.PixelEdges, 'Switching to classic removes pixel edges');
  finally
    Button.Free;
    C.Free;
  end;
end.
