unit FormDesigner.Preview;

{ Shows a form in a window of its own, loaded from the exported XML the way an
  application would. }

interface

uses
  SysUtils, SDL3, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Host.SDL3, PasSDL3.GUI.Window, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF,
  FormDesigner.Surface, FormDesigner.Images;

type
  TFormPreview = class
  private
    FApp: TGuiAppWindow;
    FFonts: TGuiSDLTTFFontCollection;
    FImages: TFormImages;
    FLoader: TFormLoader;
    FForm: TGuiControl;
    FTheme: TGuiTheme;
    FClose: TGuiAction;
    procedure CloseChosen(Sender: TObject);
    procedure UpdateScale;
    function GetClosed: Boolean;
  public
    { AFrame picks the window decoration: the one of the system, or a title bar
      drawn in the theme of the form. }
    constructor Create(const AXml, ATitle, AFolder: String; const ATheme: TGuiTheme; AFrame: TGuiFrameStyle; ASearch: Boolean;
      const ADialog: String = '');
    destructor Destroy; override;
    procedure Show;
    { True when the event belongs to this window. }
    function ProcessEvent(const AEvent: TSDL_Event): Boolean;
    procedure Render;
    procedure Present;
    property App: TGuiAppWindow read FApp;
    property Form: TGuiControl read FForm;
    property Closed: Boolean read GetClosed;
  end;

{ The font roles that themes and forms refer to. }
procedure AddFormFonts(AFonts: TGuiSDLTTFFontCollection);

implementation

uses
  Math, PasSDL3.GUI.Loader.Properties;

procedure AddFormFonts(AFonts: TGuiSDLTTFFontCollection);
var
  Spec: TGuiFontSpec;
begin
  AFonts.AddFont(GuiFontSpec('body', GuiDefaultFontFile, 14));
  AFonts.AddFont(GuiFontSpec('small', GuiDefaultFontFile, 12));
  AFonts.AddFont(GuiFontSpec('code', GuiDefaultFontFile(True), 13));
  Spec:=GuiFontSpec('strong', GuiDefaultFontFile, 13);
  Spec.Weight:=gfwSemiBold;
  AFonts.AddFont(Spec);
  Spec.Name:='heading';
  Spec.PointSize:=17;
  AFonts.AddFont(Spec);
  Spec.Name:='title';
  Spec.PointSize:=26;
  AFonts.AddFont(Spec);
end;

constructor TFormPreview.Create(const AXml, ATitle, AFolder: String; const ATheme: TGuiTheme; AFrame: TGuiFrameStyle; ASearch: Boolean;
  const ADialog: String);
var
  Dialog: TGuiControl;
begin
  inherited Create;
  FTheme:=ATheme;
  FApp:=TGuiAppWindow.Create(ATitle, 640, 480, AFrame, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIGH_PIXEL_DENSITY OR SDL_WINDOW_HIDDEN);
  FFonts:=TGuiSDLTTFFontCollection.Create;
  AddFormFonts(FFonts);
  FApp.Host.Canvas.Fonts:=FFonts;
  FApp.Root.FontName:='body';
  FApp.TitleBar.ShowSearch:=ASearch;
  FImages:=TFormImages.Create(FApp.Renderer);
  FImages.Folder:=AFolder;
  FLoader:=TFormLoader.Create;
  FLoader.Images:=FImages;
  FForm:=FLoader.Load(AXml, FApp.Root);
  FClose:=TGuiAction.Create('close', 'Close the preview', CloseChosen);
  FClose.SetShortcut(27, []);
  FApp.Host.Context.Shortcuts.RegisterAction(FClose);
  FApp.Host.ApplyTheme(FTheme);
  UpdateScale;
  FApp.UseForm(FForm);
  UpdateScale;
  Dialog:=nil;
  if ADialog <> '' then
    Dialog:=GuiXmlFindControl(FForm, ADialog);
  if Dialog IS TGuiDialog then
    TGuiDialog(Dialog).ShowModal;
end;

destructor TFormPreview.Destroy;
begin
  if Assigned(FApp) then
  begin
    { The form takes its title bar along, so the window goes first. }
    SDL_HideWindow(FApp.Window);
    FApp.Host.Canvas.Fonts:=nil;
    FApp.Host.Context.Shortcuts.Clear;
  end;
  FClose.Free;
  FFonts.Free;
  { Controls let go of the actions and textures before those go away. }
  if Assigned(FForm) then
    FForm.Free;
  FLoader.Free;
  FImages.Free;
  FApp.Free;
  inherited;
end;

procedure TFormPreview.CloseChosen(Sender: TObject);
begin
  FApp.RequestClose;
end;

function TFormPreview.GetClosed: Boolean;
begin
  Result:=FApp.CloseRequested;
end;

procedure TFormPreview.UpdateScale;
var
  Scale: Single;
  I: Integer;
  Viewport: TSDL_Rect;
begin
  Scale:=SDL_GetWindowDisplayScale(FApp.Window);
  if Scale <= 0 then
    Scale:=1;
  if NOT SDL_SetRenderScale(FApp.Renderer, Scale, Scale) then
    Exit;
  for I:=0 to FFonts.Count - 1 do
    FFonts[FFonts.Names[I]].RasterScale:=EnsureRange(Scale, 1, 4);
  if SDL_GetRenderViewport(FApp.Renderer, @Viewport) then
    FApp.Host.Resize(Viewport.w, Viewport.h);
end;

procedure TFormPreview.Show;
begin
  Render;
  Present;
  SDL_ShowWindow(FApp.Window);
  SDL_RaiseWindow(FApp.Window);
end;

function TFormPreview.ProcessEvent(const AEvent: TSDL_Event): Boolean;
begin
  Result:=SDL_GetWindowFromEvent(@AEvent) = FApp.Window;
  if NOT Result then
    Exit;
  if Cardinal(AEvent.type_) = Cardinal(SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED) then
    UpdateScale;
  FApp.ProcessEvent(AEvent);
end;

procedure TFormPreview.Render;
begin
  SDL_SetRenderDrawColor(FApp.Renderer, FTheme.WindowBackground.R, FTheme.WindowBackground.G, FTheme.WindowBackground.B, 255);
  SDL_RenderClear(FApp.Renderer);
  FApp.Render;
end;

procedure TFormPreview.Present;
begin
  SDL_RenderPresent(FApp.Renderer);
end;

end.
