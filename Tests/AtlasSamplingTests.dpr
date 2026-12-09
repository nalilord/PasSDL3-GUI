program AtlasSamplingTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.SDL3;

procedure Check(ACondition: Boolean; const AMessage: String);
begin
  if NOT ACondition then raise Exception.Create(AMessage);
end;

procedure TestRegion(Renderer: PSDL_Renderer; Canvas: TGuiSDL3Canvas; AWidth, AHeight: Integer);
const
  WIDTHS: array[0..4] of Single = (5, 16, 29.5, 80.75, 223);
  OFFSET = 240;
var Atlas, Still, Pixels: PSDL_Surface;
    AtlasTexture, StillTexture: PSDL_Texture;
    Region: TSDL_Rect;
    Source, Dest: TGuiRect;
    Color, Reference: TGuiColor;
    I, X, Y, Left, Top, Right, Bottom: Integer;
begin
  Atlas:=nil;
  Still:=nil;
  AtlasTexture:=nil;
  StillTexture:=nil;
  try
    Atlas:=SDL_CreateSurface(AWidth + 4, AHeight + 4, SDL_PIXELFORMAT_RGBA8888);
    Still:=SDL_CreateSurface(AWidth, AHeight, SDL_PIXELFORMAT_RGBA8888);
    Check(Assigned(Atlas) AND Assigned(Still), 'Create test surfaces');
    SDL_FillSurfaceRect(Atlas, nil, SDL_MapSurfaceRGB(Atlas, 255, 0, 255));
    for Y:=0 to AHeight - 1 do
      for X:=0 to AWidth - 1 do
        SDL_WriteSurfacePixel(Still, X, Y, 0, 64 + (X * 7 + Y * 5) MOD 180, 0, 255);
    Region.x:=2;
    Region.y:=2;
    Region.w:=AWidth;
    Region.h:=AHeight;
    Check(SDL_BlitSurface(Still, nil, Atlas, @Region), 'Copy isolated image into magenta atlas');
    AtlasTexture:=SDL_CreateTextureFromSurface(Renderer, Atlas);
    StillTexture:=SDL_CreateTextureFromSurface(Renderer, Still);
    Check(Assigned(AtlasTexture) AND Assigned(StillTexture), 'Upload test textures');
    SDL_SetTextureScaleMode(AtlasTexture, SDL_SCALEMODE_LINEAR);
    SDL_SetTextureScaleMode(StillTexture, SDL_SCALEMODE_LINEAR);
    SDL_SetTextureColorMod(AtlasTexture, 255, 199, 255);
    SDL_SetTextureColorMod(StillTexture, 255, 199, 255);
    SDL_SetTextureBlendMode(AtlasTexture, SDL_BLENDMODE_BLEND);
    SDL_SetTextureBlendMode(StillTexture, SDL_BLENDMODE_BLEND);
    SDL_SetTextureAlphaMod(AtlasTexture, 212);
    SDL_SetTextureAlphaMod(StillTexture, 212);
    Source:=GuiRect(2, 2, AWidth, AHeight);
    for I:=Low(WIDTHS) to High(WIDTHS) do
    begin
      SDL_SetRenderDrawColor(Renderer, 0, 0, 0, 255);
      SDL_RenderClear(Renderer);
      Dest:=GuiRect(4.25, 4.25, WIDTHS[I], WIDTHS[I] * 0.5625);
      Canvas.DrawDrawable(GuiImageDrawable(AtlasTexture, Source), Dest);
      Dest.Left:=Dest.Left + OFFSET;
      Canvas.DrawImage(StillTexture, Dest);
      Left:=Ceil(Dest.Left - OFFSET - 0.5);
      Top:=Ceil(Dest.Top - 0.5);
      Right:=Ceil(Dest.Left - OFFSET + Dest.Width - 0.5) - 1;
      Bottom:=Ceil(Dest.Top + Dest.Height - 0.5) - 1;
      Pixels:=SDL_RenderReadPixels(Renderer, nil);
      Check(Assigned(Pixels), 'Read scaled image');
      try
        for Y:=Top to Bottom do
          for X:=Left to Right do
          begin
            Check(SDL_ReadSurfacePixel(Pixels, X, Y, @Color.R, @Color.G, @Color.B, @Color.A), 'Read atlas pixel');
            Check(SDL_ReadSurfacePixel(Pixels, X + OFFSET, Y, @Reference.R, @Reference.G, @Reference.B, @Reference.A), 'Read reference pixel');
            if (Color.R > 0) OR (Color.B > 0) OR (Abs(Integer(Color.G) - Reference.G) > 2) then
              raise Exception.CreateFmt('Atlas differs from isolated image at (%d,%d), width %.2f: RGB %d,%d,%d vs %d,%d,%d',
                [X, Y, Dest.Width, Color.R, Color.G, Color.B, Reference.R, Reference.G, Reference.B]);
          end;
        Check(SDL_ReadSurfacePixel(Pixels, (Left + Right) DIV 2, (Top + Bottom) DIV 2, nil, @Color.G, nil, nil) AND
          (Color.G > 0), 'Image has visible pixels');
      finally
        SDL_DestroySurface(Pixels);
      end;
    end;
  finally
    SDL_DestroyTexture(StillTexture);
    SDL_DestroyTexture(AtlasTexture);
    SDL_DestroySurface(Still);
    SDL_DestroySurface(Atlas);
  end;
end;

procedure Run;
var Window: PSDL_Window;
    Renderer: PSDL_Renderer;
    Canvas: TGuiSDL3Canvas;
begin
  Check(SDL_Init(SDL_INIT_VIDEO), 'Initialize SDL');
  Renderer:=nil;
  Canvas:=nil;
  Window:=SDL_CreateWindow('Atlas sampling test', 480, 150, SDL_WINDOW_HIDDEN);
  try
    Check(Assigned(Window), 'Create hidden window');
    Renderer:=SDL_CreateRenderer(Window, nil);
    Check(Assigned(Renderer), 'Create renderer');
    Canvas:=TGuiSDL3Canvas.Create(Renderer);
    TestRegion(Renderer, Canvas, 16, 9);
    TestRegion(Renderer, Canvas, 1, 1);
    WriteLn('PASS: scaled atlas pixels match isolated textures on ', String(SDL_GetRendererName(Renderer)));
  finally
    Canvas.Free;
    SDL_DestroyRenderer(Renderer);
    SDL_DestroyWindow(Window);
    SDL_Quit;
  end;
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      WriteLn(E.Message);
      ExitCode:=1;
    end;
  end;
end.
