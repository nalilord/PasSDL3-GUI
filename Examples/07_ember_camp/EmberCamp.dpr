program EmberCamp;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Controls, PasSDL3.GUI.Theme, Camp.Scene;

type
  TWidget = class of TGuiControl;
  TCamp = class
  private
    FWindow: PSDL_Window;
    FRenderer: PSDL_Renderer;
    FScene: PSDL_Texture;
    FHost: TGuiSDL3Host;
    FPanel: TGuiPanel;
    FRest, FView, FOpen: TGuiButton;
    FHealth: TGuiProgressBar;
    FFlame: TGuiSlider;
    FLights: TGuiCheckBox;
    FTime, FPoints, FPower: TGuiLabel;
    FDawn, FTest: Boolean;
    FDay: Integer;
    procedure Build;
    procedure Rest(Sender: TGuiControl);
    procedure Toggle(Sender: TGuiControl);
    procedure Render(ATick: UInt64);
    procedure Check;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Run;
  end;

procedure Require(AOk: Boolean);
begin
  if NOT AOk then raise Exception.Create(String(SDL_GetError));
end;

constructor TCamp.Create;
var Flags: UInt64;
begin
  inherited;
  FTest:=FindCmdLineSwitch('self-test');
  Require(SDL_Init(SDL_INIT_VIDEO));
  Flags:=SDL_WINDOW_RESIZABLE;
  if FTest then Flags:=Flags OR SDL_WINDOW_HIDDEN;
  FWindow:=SDL_CreateWindow('Ember Camp', CAMP_WIDTH * 3, CAMP_HEIGHT * 3, Flags);
  Require(Assigned(FWindow));
  SDL_SetWindowMinimumSize(FWindow, CAMP_WIDTH, CAMP_HEIGHT);
  FRenderer:=GuiCreateSDLRenderer(FWindow);
  Require(Assigned(FRenderer));
  Require(SDL_SetRenderLogicalPresentation(FRenderer, CAMP_WIDTH, CAMP_HEIGHT, SDL_LOGICAL_PRESENTATION_INTEGER_SCALE));
  FHost:=TGuiSDL3Host.Create(FRenderer);
  Build;
end;

destructor TCamp.Destroy;
begin
  FHost.Free;
  if Assigned(FScene) then SDL_DestroyTexture(FScene);
  if Assigned(FRenderer) then SDL_DestroyRenderer(FRenderer);
  if Assigned(FWindow) then SDL_DestroyWindow(FWindow);
  SDL_Quit;
  inherited;
end;

procedure TCamp.Build;
var
  Theme: TGuiTheme;
  S: TGuiStyle;
  Root, Clock: TGuiControl;
  function Put(Owner: TGuiControl; Kind: TWidget; X, Y, W, H: Integer; const Caption: String = ''): TGuiControl;
  begin
    Result:=Kind.Create;
    Owner.Add(Result);
    Result.Bounds:=GuiRect(X, Y, W, H);
    Result.Caption:=Caption;
    Result.Padding:=GuiBox(0);
    Result.FontName:='psg-pixel';
  end;
  function LabelAt(X, Y, W: Integer; const Text, Role: String): TGuiLabel;
  begin
    Result:=TGuiLabel(Put(FPanel, TGuiLabel, X, Y, W, 10, Text));
    Result.StyleClass:=Role;
  end;
begin
  FDay:=4;
  Root:=FHost.Context.Root;
  FPanel:=TGuiPanel(Put(Root, TGuiPanel, 21, 29, 168, 194));
  with Put(FPanel, TGuiLabel, 4, 9, 160, 22, 'Ember Camp') do
  begin
    StyleClass:='Price';
    FontName:='';
    TextHorizontalAlign:=ghtaCenter;
  end;
  LabelAt(15, 41, 58, 'HEALTH', 'Muted');
  FPoints:=LabelAt(82, 41, 71, '', 'Success');
  FPoints.TextHorizontalAlign:=ghtaRight;
  FHealth:=TGuiProgressBar(Put(FPanel, TGuiProgressBar, 14, 53, 140, 12));
  FHealth.MaxValue:=60;
  FHealth.Value:=42;
  FHealth.SegmentCount:=10;
  FHealth.SegmentGap:=2;
  FHealth.Padding:=GuiBox(2);
  LabelAt(15, 75, 96, 'FIRE INTENSITY', 'Muted');
  FPower:=LabelAt(105, 75, 48, '', 'Price');
  FPower.TextHorizontalAlign:=ghtaRight;
  FFlame:=TGuiSlider(Put(FPanel, TGuiSlider, 14, 87, 140, 18));
  FFlame.MaxValue:=100;
  FFlame.Value:=70;
  FLights:=TGuiCheckBox(Put(FPanel, TGuiCheckBox, 11, 109, 143, 20, 'Fireflies'));
  FLights.Checked:=True;
  FRest:=TGuiButton(Put(FPanel, TGuiButton, 12, 137, 144, 26, 'Rest until dawn'));
  FRest.StyleClass:='Primary';
  FRest.FontName:='';
  FRest.OnClick:=Rest;
  FView:=TGuiButton(Put(FPanel, TGuiButton, 12, 167, 144, 17, 'View valley'));
  FView.OnClick:=Toggle;
  FOpen:=TGuiButton(Put(Root, TGuiButton, 14, 217, 92, 22, 'Camp menu'));
  FOpen.Visible:=False;
  FOpen.OnClick:=Toggle;
  Clock:=Put(Root, TGuiPanel, 339, 12, 96, 20);
  Clock.StyleClass:='Card';
  FTime:=TGuiLabel(Put(Clock, TGuiLabel, 0, 0, 96, 20, 'DAY 04  /  NIGHT'));
  FTime.TextHorizontalAlign:=ghtaCenter;
  Theme:=GuiPixelTheme;
  FHost.ApplyTheme(Theme);
  { Leave the game visible behind the controls. }
  Root.BackgroundColor:=Default(TGuiColor);
  Root.BorderColor:=Default(TGuiColor);
  S:=FHealth.Style;
  S.Thumb:=GuiColorDrawable(Theme.SuccessText);
  FHealth.Style:=S;
end;

procedure TCamp.Rest(Sender: TGuiControl);
begin
  FDawn:=NOT FDawn;
  if FDawn then
  begin
    Inc(FDay);
    FHealth.Value:=60;
    FRest.Caption:='Wait for dusk';
    FTime.Caption:=Format('DAY %.2d  /  DAWN', [FDay]);
  end else
  begin
    FHealth.Value:=42;
    FRest.Caption:='Rest until dawn';
    FTime.Caption:=Format('DAY %.2d  /  NIGHT', [FDay]);
  end;
  if Assigned(FScene) then SDL_DestroyTexture(FScene);
  FScene:=nil;
end;

procedure TCamp.Toggle(Sender: TGuiControl);
begin
  FPanel.Visible:=NOT FPanel.Visible;
  FOpen.Visible:=NOT FPanel.Visible;
  if FPanel.Visible then FHost.Context.SetFocus(FRest) else FHost.Context.SetFocus(FOpen);
end;

procedure TCamp.Render(ATick: UInt64);
begin
  if NOT Assigned(FScene) then
  begin
    FScene:=SDL_CreateTexture(FRenderer, SDL_PIXELFORMAT_RGBA8888, SDL_TEXTUREACCESS_TARGET, CAMP_WIDTH, CAMP_HEIGHT);
    Require(Assigned(FScene));
    Require(SDL_SetTextureScaleMode(FScene, SDL_SCALEMODE_NEAREST));
    Require(SDL_SetRenderTarget(FRenderer, FScene));
    try
      DrawValley(FHost.Canvas, FDawn);
    finally
      Require(SDL_SetRenderTarget(FRenderer, nil));
    end;
  end;
  SDL_SetRenderDrawColor(FRenderer, 12, 10, 25, 255);
  SDL_RenderClear(FRenderer);
  Require(SDL_RenderTexture(FRenderer, FScene, nil, nil));
  DrawCamp(FHost.Canvas, ATick, Round(FFlame.Value), FLights.Checked);
  FPoints.Caption:=IntToStr(Round(FHealth.Value)) + ' / 60';
  FPower.Caption:=IntToStr(Round(FFlame.Value)) + '%';
  FHost.Render;
end;

procedure TCamp.Check;
  procedure Snapshot(const Name: String);
  var Surface: PSDL_Surface;
      Path: UTF8String;
  begin
    Render(830);
    if NOT FindCmdLineSwitch('capture') then Exit;
    Path:=UTF8String(ExtractFilePath(ParamStr(0)) + Name + '.bmp');
    Surface:=SDL_RenderReadPixels(FRenderer, nil);
    Require(Assigned(Surface));
    try
      Require(SDL_SaveBMP(Surface, PAnsiChar(Path)));
    finally
      SDL_DestroySurface(Surface);
    end;
  end;
  procedure Click(X, Y: Integer);
  var E: TSDL_Event;
  begin
    E:=Default(TSDL_Event);
    E.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
    E.button.windowID:=SDL_GetWindowID(FWindow);
    E.button.button:=SDL_BUTTON_LEFT;
    E.button.x:=X * 3;
    E.button.y:=Y * 3;
    FHost.ProcessEvent(E);
    E.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
    FHost.ProcessEvent(E);
  end;
begin
  Snapshot('EmberCamp');
  Click(66, 149);
  if FLights.Checked then raise Exception.Create('Checkbox hit test failed');
  Click(66, 125);
  if FFlame.Value >= 40 then raise Exception.Create('Slider hit test failed');
  Click(100, 177);
  if NOT FDawn OR (FHealth.Value <> 60) then raise Exception.Create('Rest action failed');
  Snapshot('Dawn');
  Click(91, 205);
  if FPanel.Visible then raise Exception.Create('Menu did not close');
  Snapshot('Valley');
  Click(44, 226);
  if NOT FPanel.Visible then raise Exception.Create('Menu did not reopen');
  WriteLn('PASS: Ember Camp integer scaling, fire, health, time and menu');
end;

procedure TCamp.Run;
var E: TSDL_Event;
begin
  if FTest then
  begin
    Check;
    Exit;
  end;
  repeat
    Render(SDL_GetTicks);
    SDL_RenderPresent(FRenderer);
    if SDL_WaitEventTimeout(@E, 33) then
      repeat
        if E.type_ = SDL_EVENT_QUIT then Exit;
        if (E.type_ = SDL_EVENT_KEY_DOWN) AND (E.key.key = 27) then Toggle(nil)
        else FHost.ProcessEvent(E);
      until NOT SDL_PollEvent(@E);
  until False;
end;

var App: TCamp;
begin
  try
    App:=TCamp.Create;
    try
      App.Run;
    finally
      App.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln(E.Message);
      ExitCode:=1;
    end;
  end;
end.
