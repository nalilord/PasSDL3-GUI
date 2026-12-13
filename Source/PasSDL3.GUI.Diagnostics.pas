unit PasSDL3.GUI.Diagnostics;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

type
  TGuiPaintSampleEvent = procedure(AControl: TObject; ATimeNS: UInt64; APrimitives, ABatches: Integer) of object;
  TGuiClockNS = function: UInt64;
  TGuiRenderPhase = (grpFrame, grpLayout, grpPaint, grpRaster, grpSubmit, grpTransfer);

  { A per-host observer. Time spent in nested phases is included in their parent. }
  TGuiFrameStats = class
  private
    FClock: TGuiClockNS;
    FOnPaintSample: TGuiPaintSampleEvent;
    FTimes: array[TGuiRenderPhase] of UInt64;
    FPrimitives, FBatches, FUploads, FReadbacks, FHits, FMisses, FEvictions: Integer;
    FDesktopCount, FTextTextures, FControlCount, FLayoutPasses: Integer;
    FTextureBytes, FSurfaceBytes, FPeakBytes, FTransientBytes: UInt64;
    function GetTime(APhase: TGuiRenderPhase): UInt64;
    procedure UpdatePeak;
  public
    constructor Create(AClock: TGuiClockNS);
    procedure Reset;
    function Start: UInt64;
    procedure Finish(APhase: TGuiRenderPhase; AStarted: UInt64);
    procedure Submit(AStarted: UInt64; APrimitives: Integer = 1);
    procedure RecordUpload(AStarted: UInt64);
    procedure RecordText(AHit: Boolean; AEvictions: Integer);
    procedure RecordFonts(ACount: Integer; ABytes: UInt64);
    procedure RecordDesktop(ATargetBytes, ASurfaceBytes: UInt64);
    procedure RecordTemporarySurface(ABytes: UInt64);
    procedure RecordReadback;
    procedure RecordControls(ACount: Integer);
    procedure RecordLayout;
    property TimeNS[APhase: TGuiRenderPhase]: UInt64 read GetTime;
    property OnPaintSample: TGuiPaintSampleEvent read FOnPaintSample write FOnPaintSample;
    property Primitives: Integer read FPrimitives;
    property Batches: Integer read FBatches;
    property Uploads: Integer read FUploads;
    property Readbacks: Integer read FReadbacks;
    property CacheHits: Integer read FHits;
    property CacheMisses: Integer read FMisses;
    property Evictions: Integer read FEvictions;
    property DesktopCount: Integer read FDesktopCount;
    property TextTextures: Integer read FTextTextures;
    property ControlCount: Integer read FControlCount;
    property LayoutPasses: Integer read FLayoutPasses;
    property TextureBytes: UInt64 read FTextureBytes;
    property SurfaceBytes: UInt64 read FSurfaceBytes;
    property TransientBytes: UInt64 read FTransientBytes;
    property PeakBytes: UInt64 read FPeakBytes;
  end;

implementation

constructor TGuiFrameStats.Create(AClock: TGuiClockNS);
begin
  inherited Create;
  FClock:=AClock;
end;

procedure TGuiFrameStats.Reset;
begin
  FillChar(FTimes, SizeOf(FTimes), 0);
  FPrimitives:=0;
  FBatches:=0;
  FUploads:=0;
  FReadbacks:=0;
  FHits:=0;
  FMisses:=0;
  FEvictions:=0;
  FDesktopCount:=0;
  FTextTextures:=0;
  FControlCount:=0;
  FLayoutPasses:=0;
  FTextureBytes:=0;
  FSurfaceBytes:=0;
  FTransientBytes:=0;
end;

function TGuiFrameStats.Start: UInt64;
begin
  Result:=FClock();
end;

function TGuiFrameStats.GetTime(APhase: TGuiRenderPhase): UInt64;
begin
  Result:=FTimes[APhase];
end;

procedure TGuiFrameStats.Finish(APhase: TGuiRenderPhase; AStarted: UInt64);
begin
  Inc(FTimes[APhase], FClock() - AStarted);
end;

procedure TGuiFrameStats.Submit(AStarted: UInt64; APrimitives: Integer);
begin
  Finish(grpSubmit, AStarted);
  Inc(FPrimitives, APrimitives);
  Inc(FBatches);
end;

procedure TGuiFrameStats.RecordUpload(AStarted: UInt64);
begin
  Finish(grpSubmit, AStarted);
  Inc(FUploads);
end;

procedure TGuiFrameStats.RecordText(AHit: Boolean; AEvictions: Integer);
begin
  if AHit then Inc(FHits) else Inc(FMisses);
  Inc(FEvictions, AEvictions);
end;

procedure TGuiFrameStats.UpdatePeak;
begin
  if FTextureBytes + FSurfaceBytes + FTransientBytes > FPeakBytes then
    FPeakBytes:=FTextureBytes + FSurfaceBytes + FTransientBytes;
end;

procedure TGuiFrameStats.RecordFonts(ACount: Integer; ABytes: UInt64);
begin
  Inc(FTextTextures, ACount);
  Inc(FTextureBytes, ABytes);
  UpdatePeak;
end;

procedure TGuiFrameStats.RecordDesktop(ATargetBytes, ASurfaceBytes: UInt64);
begin
  Inc(FDesktopCount);
  Inc(FTextureBytes, ATargetBytes);
  Inc(FSurfaceBytes, ASurfaceBytes);
  UpdatePeak;
end;

procedure TGuiFrameStats.RecordTemporarySurface(ABytes: UInt64);
begin
  if ABytes > FTransientBytes then FTransientBytes:=ABytes;
  UpdatePeak;
end;

procedure TGuiFrameStats.RecordReadback;
begin
  Inc(FReadbacks);
end;

procedure TGuiFrameStats.RecordControls(ACount: Integer);
begin
  Inc(FControlCount, ACount);
end;

procedure TGuiFrameStats.RecordLayout;
begin
  Inc(FLayoutPasses);
end;

end.
