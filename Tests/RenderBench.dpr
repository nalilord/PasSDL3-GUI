program RenderBench;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI, PasSDL3.GUI.Theme, PasSDL3.GUI.Fonts, PasSDL3.GUI.Fonts.SDLTTF;

type
  TWorkload = (bwLabels, bwLive, bwButtons, bwLayout, bwScroll, bwDesktop, bwIdle);
  TTimings = array of UInt64;

const
  WIDTH = 1280;
  HEIGHT = 720;
  LABELS: array[TWorkload] of String = ('labels', 'live', 'buttons', 'layout', 'scroll', 'desktop', 'idle');

var
  Window: PSDL_Window;
  Renderer: PSDL_Renderer;
  FontFile: String;
  Runs, Frames, Warmup: Integer;

procedure Require(AOk: Boolean; const AOperation: String);
begin
  if NOT AOk then
    raise Exception.Create(AOperation + ' failed. ' + String(SDL_GetError));
end;

procedure Sort(var A: TTimings; L, R: Integer);
var
  I, J: Integer;
  Pivot, Temp: UInt64;
begin
  I:=L;
  J:=R;
  Pivot:=A[(L + R) DIV 2];
  repeat
    while A[I] < Pivot do Inc(I);
    while A[J] > Pivot do Dec(J);
    if I <= J then
    begin
      Temp:=A[I];
      A[I]:=A[J];
      A[J]:=Temp;
      Inc(I);
      Dec(J);
    end;
  until I > J;
  if L < J then Sort(A, L, J);
  if I < R then Sort(A, I, R);
end;

procedure Prepare(AHost: TGuiSDL3Host; AWork: TWorkload; ACount, AUnique: Integer);
var
  Control: TGuiControl;
  List: TGuiListBox;
  Tool: TGuiToolWindow;
  I: Integer;
begin
  case AWork of
    bwScroll:
    begin
      List:=TGuiListBox.Create;
      AHost.Context.Root.Add(List);
      List.Bounds:=GuiRect(8, 8, 400, 680);
      for I:=0 to ACount - 1 do List.AddItem('Asset ' + IntToStr(I));
    end;
    bwDesktop, bwIdle:
    begin
      for I:=1 to ACount do
      begin
        Tool:=TGuiToolWindow.Create;
        AHost.Context.Root.Add(Tool);
        Tool.Title:='Palette ' + IntToStr(I);
        Tool.FloatingSize:=GuiSize(320, 240);
        Tool.FloatScope:=gtfsDesktop;
        Tool.DesktopOnDemand:=AWork = bwIdle;
        Control:=TGuiLabel.Create;
        Tool.ClientPanel.Add(Control);
        Control.Align:=gaClient;
        Control.Caption:='Inspector';
        GuiApplyTheme(Tool, GuiStudioTheme);
        AHost.Context.UpdateLayout;
        Require(AHost.FloatOnDesktop(Tool, GuiPoint(350 * I, 50)), 'Desktop placement');
      end;
    end;
    else
      for I:=0 to ACount - 1 do
      begin
        if AWork = bwButtons then Control:=TGuiButton.Create
        else Control:=TGuiLabel.Create;
        AHost.Context.Root.Add(Control);
        Control.Bounds:=GuiRect(4 + (I MOD 16) * 80, 8 + (I DIV 16) * 44, 72, 30);
        Control.Caption:='ID' + IntToStr(100 + (I MOD AUnique));
        if AWork = bwLayout then Control.Anchors:=[ganRight, ganTop];
      end;
  end;
  GuiApplyTheme(AHost.Context.Root, GuiStudioTheme);
end;

procedure Measure(AWork: TWorkload; ACount, AUnique: Integer);
var
  Host: TGuiSDL3Host;
  Font: TGuiSDLTTFFontRenderer;
  Started, Hits, Before, Misses, Evictions, Uploads, BeforeMisses, BeforeEvictions, BeforeUploads: UInt64;
  Peak, Retained: Int64;
  I, Frame, Run: Integer;
  Times: TTimings;
  Median, P95: Double;
begin
  SetLength(Times, Runs * Frames);
  Hits:=0;
  Misses:=0;
  Evictions:=0;
  Uploads:=0;
  Peak:=0;
  Retained:=0;
  for Run:=0 to Runs - 1 do
  begin
    Font:=TGuiSDLTTFFontRenderer.Create(FontFile, 16);
    Host:=nil;
    try
      Host:=TGuiSDL3Host.Create(Renderer);
      Host.FontRenderer:=Font;
      Host.Profiling:=FindCmdLineSwitch('profile');
      Prepare(Host, AWork, ACount, AUnique);
      Before:=0;
      BeforeMisses:=0;
      BeforeEvictions:=0;
      BeforeUploads:=0;
      for Frame:=-Warmup to Frames - 1 do
      begin
        SDL_PumpEvents;
        if Frame = 0 then
        begin
          Before:=Font.CacheHits;
          BeforeMisses:=Font.CacheMisses;
          BeforeEvictions:=Font.CacheEvictions;
          BeforeUploads:=Font.TextureUploads;
        end;
        Started:=SDL_GetTicksNS;
        SDL_SetRenderDrawColor(Renderer, 32, 33, 36, 255);
        Require(SDL_RenderClear(Renderer), 'Clear');
        case AWork of
          bwLive:
            for I:=0 to ACount - 1 do
              Host.Context.Root.Children[I].Caption:='ID' + IntToStr(100 + (I + (Frame + Warmup) * ACount) MOD 900);
          bwLayout: Host.Resize(WIDTH - ((Frame + Warmup) MOD 2), HEIGHT);
          bwScroll: TGuiListBox(Host.Context.Root.Children[0]).ScrollY:=(Frame + Warmup) * 8;
        end;
        Host.Render;
        Require(SDL_FlushRenderer(Renderer), 'Flush');
        if Frame >= 0 then Times[Run * Frames + Frame]:=SDL_GetTicksNS - Started;
      end;
      if Host.Profiling AND (Run = Runs - 1) then
        WriteLn('# final frame primitives=', Host.FrameStats.Primitives, ' batches=', Host.FrameStats.Batches,
          ' readbacks=', Host.FrameStats.Readbacks, ' peak_bytes=', Host.FrameStats.PeakBytes,
          ' layout_ns=', Host.FrameStats.TimeNS[grpLayout], ' paint_ns=', Host.FrameStats.TimeNS[grpPaint],
          ' transfer_ns=', Host.FrameStats.TimeNS[grpTransfer]);
      Inc(Hits, Font.CacheHits - Before);
      Inc(Misses, Font.CacheMisses - BeforeMisses);
      Inc(Evictions, Font.CacheEvictions - BeforeEvictions);
      Inc(Uploads, Font.TextureUploads - BeforeUploads);
      if Font.PeakCacheBytes > Peak then Peak:=Font.PeakCacheBytes;
      if Font.TextureBytes > Retained then Retained:=Font.TextureBytes;
    finally
      Host.Free;
      Font.Free;
    end;
  end;
  Sort(Times, 0, High(Times));
  Median:=(Times[High(Times) DIV 2] + Times[Length(Times) DIV 2]) / 2000000;
  P95:=Times[(95 * Length(Times) + 99) DIV 100 - 1] / 1000000;
  WriteLn(LABELS[AWork], ',', ACount, ',', AUnique, ',', Median:0:4, ',', P95:0:4, ',', Hits,
    ',', Misses, ',', Evictions, ',', Uploads, ',', Peak, ',', Retained);
  Flush(Output);
end;

procedure RunBench;
var
  Driver: PAnsiChar;
begin
  Runs:=3;
  Frames:=300;
  Warmup:=60;
  if FindCmdLineSwitch('quick') then
  begin
    Runs:=1;
    Frames:=30;
    Warmup:=5;
  end;
  Driver:='software';
  if FindCmdLineSwitch('auto') then Driver:=nil;
  FontFile:=GuiDefaultFontFile;
  Require(SDL_Init(SDL_INIT_VIDEO), 'SDL_Init');
  try
    Window:=SDL_CreateWindow('PasSDL3-GUI benchmark', WIDTH, HEIGHT, SDL_WINDOW_HIDDEN);
    Require(Assigned(Window), 'Window');
    Renderer:=GuiCreateSDLRenderer(Window, Driver);
    Require(Assigned(Renderer), 'Renderer');
    {$IFDEF FPC}
    Write('# FPC ', {$I %FPCVERSION%});
    {$ELSE}
    Write('# Delphi ', CompilerVersion:0:1);
    {$ENDIF}
    WriteLn(' video=', String(SDL_GetCurrentVideoDriver), ' renderer=', String(SDL_GetRendererName(Renderer)),
      ' size=', WIDTH, 'x', HEIGHT, ' font=', FontFile, ' size=16');
    WriteLn('# runs=', Runs, ' warmup=', Warmup, ' frames=', Frames, ' samples=', Runs * Frames);
    WriteLn('workload,count,distinct_captions,median_ms,p95_ms,cache_hits,cache_misses,evictions,uploads,peak_cache_bytes,final_texture_bytes');
    Measure(bwLabels, 64, 64);
    Measure(bwLive, 64, 64);
    Measure(bwLabels, 256, 16);
    Measure(bwLabels, 256, 128);
    Measure(bwLabels, 256, 129);
    Measure(bwLabels, 256, 256);
    Measure(bwButtons, 64, 64);
    Measure(bwButtons, 256, 256);
    Measure(bwLayout, 256, 16);
    Measure(bwScroll, 10000, 0);
    if NOT FindCmdLineSwitch('no-desktop') then
    begin
      Measure(bwDesktop, 1, 0);
      Measure(bwDesktop, 2, 0);
      Measure(bwIdle, 1, 0);
      Measure(bwIdle, 2, 0);
    end;
  finally
    if Assigned(Renderer) then SDL_DestroyRenderer(Renderer);
    if Assigned(Window) then SDL_DestroyWindow(Window);
    SDL_Quit;
  end;
end;

begin
  try
    RunBench;
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ' ', E.Message);
      ExitCode:=1;
    end;
  end;
end.
