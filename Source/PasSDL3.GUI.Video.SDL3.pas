unit PasSDL3.GUI.Video.SDL3;

{$IFDEF FPC}
  {$MODE DELPHI}
  {$IFDEF LINUX}
    {$IFDEF CPUX86_64}
      {$DEFINE PSG_MASK_DRIVER_EXCEPTIONS}
    {$ENDIF}
  {$ENDIF}
{$ENDIF}

interface

uses
  SDL3;

{ These keep SDL's ownership and error reporting. The caller still destroys
  the renderer and window, including when a PSG host borrows them. }
function GuiCreateSDLRenderer(AWindow: PSDL_Window; AName: PAnsiChar = nil): PSDL_Renderer;
function GuiCreateSDLWindowAndRenderer(ATitle: PAnsiChar; AWidth, AHeight: Integer; AFlags: TSDL_WindowFlags;
  AWindow: PPSDL_Window; ARenderer: PPSDL_Renderer): Boolean;

{ The first surface request can create an accelerated framebuffer. }
function GuiGetSDLWindowSurface(AWindow: PSDL_Window): PSDL_Surface;

implementation

type
  { GLX and EGL may compare NaNs while loading Mesa. Keep the driver's
    non-trapping environment local to this thread and this call. }
  TDriverEnvironment = record
    {$IFDEF PSG_MASK_DRIVER_EXCEPTIONS}
    FState: array[0..3] of UInt64;
    FSaved: Boolean;
    {$ENDIF}
    procedure Enter; inline;
    procedure Leave; inline;
  end;

{$IFDEF PSG_MASK_DRIVER_EXCEPTIONS}
{ Linux x86-64 fenv_t is 32 bytes. Preserve both x87 and SSE settings,
  including status flags, without changing FPC's defaults for new threads. }
function HoldExceptions(AState: Pointer): Integer; cdecl; external 'm' name 'feholdexcept';
function RestoreEnvironment(AState: Pointer): Integer; cdecl; external 'm' name 'fesetenv';
{$ENDIF}

procedure TDriverEnvironment.Enter;
begin
  {$IFDEF PSG_MASK_DRIVER_EXCEPTIONS}
  FSaved:=HoldExceptions(@FState) = 0;
  {$ENDIF}
end;

procedure TDriverEnvironment.Leave;
begin
  {$IFDEF PSG_MASK_DRIVER_EXCEPTIONS}
  if FSaved then RestoreEnvironment(@FState);
  {$ENDIF}
end;

function GuiCreateSDLRenderer(AWindow: PSDL_Window; AName: PAnsiChar): PSDL_Renderer;
var
  Env: TDriverEnvironment;
begin
  Env.Enter;
  try
    Result:=SDL_CreateRenderer(AWindow, AName);
  finally
    Env.Leave;
  end;
end;

function GuiCreateSDLWindowAndRenderer(ATitle: PAnsiChar; AWidth, AHeight: Integer; AFlags: TSDL_WindowFlags;
  AWindow: PPSDL_Window; ARenderer: PPSDL_Renderer): Boolean;
var
  Env: TDriverEnvironment;
begin
  Env.Enter;
  try
    Result:=SDL_CreateWindowAndRenderer(ATitle, AWidth, AHeight, AFlags, AWindow, ARenderer);
  finally
    Env.Leave;
  end;
end;

function GuiGetSDLWindowSurface(AWindow: PSDL_Window): PSDL_Surface;
var
  Env: TDriverEnvironment;
begin
  Env.Enter;
  try
    Result:=SDL_GetWindowSurface(AWindow);
  finally
    Env.Leave;
  end;
end;

end.
