program AtlasSamplingTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Math, SDL3, PasSDL3.GUI.Video.SDL3, PasSDL3.GUI.Types, PasSDL3.GUI.Renderer.SDL3;

type
  TReferenceCanvas = class(TGuiSDL3Canvas);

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
    { Render the same atlas region twice to check that tint and alpha stay local to one cell. }
    SDL_SetRenderDrawColor(Renderer, 0, 0, 0, 255);
    SDL_RenderClear(Renderer);
    SDL_SetTextureColorMod(AtlasTexture, 200, 190, 180);
    Dest:=GuiRect(8, 8, 32, 32);
    Canvas.DrawDrawableTinted(GuiImageDrawable(AtlasTexture, Source), Dest, GuiColor(255, 128, 255, 128));
    Dest.Left:=48;
    Canvas.DrawDrawable(GuiImageDrawable(AtlasTexture, Source), Dest);
    Pixels:=SDL_RenderReadPixels(Renderer, nil);
    Check(Assigned(Pixels), 'Read tinted atlas');
    try
      Check(SDL_ReadSurfacePixel(Pixels, 24, 24, nil, @Color.G, nil, nil) AND
        SDL_ReadSurfacePixel(Pixels, 64, 24, nil, @Reference.G, nil, nil), 'Read tinted and normal pixels');
      Check((Reference.G > 24) AND (Abs(Color.G * 4 - Reference.G) <= 10), 'Texture tint and opacity combine');
      Check(SDL_GetTextureColorMod(AtlasTexture, @Color.R, @Color.G, @Color.B) AND SDL_GetTextureAlphaMod(AtlasTexture, @Color.A) AND
        (Color.R = 200) AND (Color.G = 190) AND (Color.B = 180) AND (Color.A = 212), 'Atlas modulation restored');
    finally
      SDL_DestroySurface(Pixels);
    end;
  finally
    SDL_DestroyTexture(StillTexture);
    SDL_DestroyTexture(AtlasTexture);
    SDL_DestroySurface(Still);
    SDL_DestroySurface(Atlas);
  end;
end;

procedure TestRoundedShapes(Renderer: PSDL_Renderer; Canvas: TGuiSDL3Canvas);
var
  Reference: TReferenceCanvas;
  Expected, Actual: PSDL_Surface;
  Scale: Integer;

  function RenderShapes(ACanvas: TGuiSDL3Canvas): PSDL_Surface;
  begin
    SDL_SetRenderDrawColor(Renderer, 21, 33, 54, 255);
    SDL_RenderClear(Renderer);
    ACanvas.PushClipRect(GuiRect(7, 3, 210, 68));
    try
      ACanvas.FillRoundedGradient(GuiRect(2.5, 6, 148, 50), 8, GuiColor(24, 80, 197), GuiColor(241, 130, 77, 194));
      ACanvas.DrawRoundedBorder(GuiRect(4, 1, 150, 73), 12, 3, GuiColor(35, 182, 91, 128));
      ACanvas.DrawBubble(GuiRect(118, 7.25, 99, 60), 5, -9, GuiColor(120, 35, 47, 144), GuiColor(10, 91, 89));
    finally
      ACanvas.PopClipRect;
    end;
    Result:=SDL_RenderReadPixels(Renderer, nil);
  end;

begin
  Reference:=TReferenceCanvas.Create(Renderer);
  try
    for Scale:=2 to 4 do
    begin
      SDL_SetRenderScale(Renderer, Scale / 2, Scale / 2);
      Expected:=RenderShapes(Reference);
      try
        Actual:=RenderShapes(Canvas);
        try
          Check(Assigned(Expected) AND Assigned(Actual) AND (Expected.pitch = Actual.pitch) AND
            CompareMem(Expected.pixels, Actual.pixels, Expected.pitch * Expected.h),
            'Rounded shapes differ from individual fills at scale ' + FloatToStr(Scale / 2));
        finally
          SDL_DestroySurface(Actual);
        end;
      finally
        SDL_DestroySurface(Expected);
      end;
    end;
    WriteLn('PASS: clipped rounded shapes match individual fills at 100%, 150% and 200%');
  finally
    SDL_SetRenderScale(Renderer, 1, 1);
    Reference.Free;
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
    Renderer:=GuiCreateSDLRenderer(Window, nil);
    Check(Assigned(Renderer), 'Create renderer');
    Canvas:=TGuiSDL3Canvas.Create(Renderer);
    TestRoundedShapes(Renderer, Canvas);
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
