unit Wallboard.Data;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses PasSDL3.GUI.Types;

const
  HISTORY_SECONDS = 300;
  DROP_SECONDS = 3;
  DROP_COUNT = HISTORY_SECONDS DIV DROP_SECONDS;

type
  TSignal = (sigCPU, sigMemory, sigGPU, sigEncode, sigReceive, sigSend, sigRate, sigDrops, sigPing, sigDNS, sigHTTP, sigPower, sigLoad, sigTemp);
  THistory = array of TGuiFloat;
  THostInfo = record
    FName, FRole: String;
    FCPU, FMemory, FCores, FTemp: Integer;
    FStat, FValue, FExtra, FReading: String;
  end;

const
  MACHINES: array[0..8] of THostInfo = (
    (FName:'SVR0'; FRole:'Core services'; FCPU:19; FMemory:24; FCores:12; FTemp:43;
      FStat:'ZFS pool'; FValue:'Online'; FExtra:'Hottest SAS disk'; FReading:'33 C'),
    (FName:'SVR1'; FRole:'Intel S1200SPL'; FCPU:7; FMemory:13; FCores:8; FTemp:36;
      FStat:'Hardware health'; FValue:'Normal'; FExtra:'Uptime'; FReading:'42 days'),
    (FName:'SVR2'; FRole:'Dual Xeon'; FCPU:54; FMemory:40; FCores:72; FTemp:67;
      FStat:'10 GbE link'; FValue:'Up'; FExtra:'NIC errors'; FReading:'0'),
    (FName:'SVR3'; FRole:'Gentoo dev'; FCPU:0; FMemory:0; FCores:0; FTemp:0;
      FStat:'Reachability'; FValue:'Unknown'; FExtra:'Telemetry age'; FReading:''),
    (FName:'SVR4'; FRole:'Proxmox'; FCPU:34; FMemory:62; FCores:16; FTemp:51;
      FStat:'Guests online'; FValue:'6 / 6'; FExtra:'Storage use'; FReading:'42%'),
    (FName:'SVR5'; FRole:'Server'; FCPU:11; FMemory:19; FCores:8; FTemp:39;
      FStat:'Uptime'; FValue:'12 days'; FExtra:'Storage use'; FReading:'31%'),
    (FName:'STATS'; FRole:'Metrics VM'; FCPU:14; FMemory:31; FCores:4; FTemp:0;
      FStat:'Ingest lag'; FValue:'2 s'; FExtra:'Disk use'; FReading:'38%'),
    (FName:'Pi-hole'; FRole:'DNS resolver'; FCPU:3; FMemory:8; FCores:4; FTemp:42;
      FStat:'DNS queries'; FValue:'24 / s'; FExtra:'Queries blocked'; FReading:'16%'),
    (FName:'PC5'; FRole:'Workstation'; FCPU:29; FMemory:47; FCores:16; FTemp:53;
      FStat:'GPU load'; FValue:''; FExtra:'Encoder'; FReading:''));

function RGB(AHex: Cardinal): TGuiColor;
function Bands(AKind: TSignal): TGuiValueBands;
function Noise(T, Seed: Integer): Double;
function History(AKind: TSignal; AStep, AIndex: Integer; AStreaming: Boolean; ABuffered: Integer = 0): THistory;

implementation

uses Math;

function RGB(AHex: Cardinal): TGuiColor;
begin
  Result:=GuiColor(AHex SHR 16, (AHex SHR 8) AND 255, AHex AND 255);
end;

function Bands(AKind: TSignal): TGuiValueBands;
  function Scale(A, B, C: TGuiFloat; Low, Raised: Cardinal): TGuiValueBands;
  begin
    Result:=GuiValueBands(A, B, C, RGB(Low), RGB(Raised), RGB($EDB75D), RGB($EF7974));
  end;
begin
  case AKind of
    sigCPU: Result:=Scale(30, 65, 85, $62AEFF, $96CAFF);
    sigMemory: Result:=Scale(55, 75, 90, $BB91EF, $D1AFFB);
    sigGPU: Result:=Scale(30, 65, 85, $E881C4, $F1A8DA);
    sigEncode: Result:=Scale(30, 65, 85, $72D7CE, $A5ECE1);
    sigReceive: Result:=Scale(8, 16, 22, $43CEE8, $82E1ED);
    sigSend: Result:=Scale(8, 16, 22, $9392F3, $B2B1FF);
    sigRate: Result:=Scale(7.5, 6.5, 5, $53CFB7, $8CE3C8);
    sigDrops: Result:=Scale(1, 3, 6, $9DA8B0, $DEB675);
    sigPing: Result:=Scale(12, 20, 45, $43CEE8, $82E1ED);
    sigDNS: Result:=Scale(10, 18, 40, $BB91EF, $D1AFFB);
    sigHTTP: Result:=Scale(150, 250, 450, $62AEFF, $96CAFF);
    sigPower: Result:=Scale(300, 500, 600, $82B7CF, $A7D8E6);
    sigLoad: Result:=Scale(45, 75, 90, $82B7CF, $A7D8E6);
    else Result:=Scale(45, 65, 80, $6FC4DC, $ACC2EF);
  end;
end;

function Noise(T, Seed: Integer): Double;
var A: Double;
begin
  A:=Sin(T * 23.63 + Seed * 11.41) * 24839.71;
  Result:=A - Floor(A);
end;

function SignalValue(AKind: TSignal; T, AIndex: Integer; AStreaming: Boolean): TGuiFloat;
const
  PROBES: array[0..8] of Integer = (9, 9, 8, 9, 11, 9, 198, 99, 258);
  LINK: array[0..3] of Double = (9.6, 0.6, 0.8, 9.3);
  SEED: array[0..3] of Integer = (42, 81, 73, 42);
var Phase: Integer;
    Pulse, Base, V: Double;
begin
  V:=0;
  case AKind of
    sigCPU:
    begin
      Base:=MACHINES[AIndex].FCPU;
      Phase:=(T + 31 * AIndex + 142) MOD 71;
      Pulse:=0;
      if (Phase > 28) AND (Phase < 49) then Pulse:=Sin((Phase - 28) * Pi / 21);
      V:=Base * (0.64 + 0.47 * Noise(T, AIndex + 6) + 0.16 * Sin(T * 0.16 + AIndex)) +
        Pulse * (8 + Base * 0.72) + Power(Noise(T, 42 + AIndex), 8) * (Base * 0.32 + 3);
    end;
    sigMemory: V:=MACHINES[AIndex].FMemory + 2 * Sin((T + AIndex * 6) * 0.035) + Noise(Floor((T + 4 * AIndex) / 17), AIndex) * 1.8;
    sigGPU: V:=18 + Max(0, Sin(T * 0.12 + 0.6)) * 17 + Noise(T, 87) * 6 + Ord(AStreaming) * 9;
    sigEncode: if AStreaming then V:=30 + 7 * Sin(T * 0.09) + 8 * Noise(T, 13);
    sigReceive, sigSend:
    begin
      Base:=LINK[AIndex];
      Pulse:=Power(Max(0, Sin((T + 37) * 0.12)), 8);
      V:=Base * (0.68 + 0.46 * Noise(T, SEED[AIndex]) + 0.12 * Sin(T * 0.18)) + IfThen(Base > 5, 13.0, 0.95) * Pulse;
    end;
    sigRate, sigDrops:
    begin
      Phase:=(T + 114) MOD 83;
      Pulse:=0;
      if (Phase >= 34) AND (Phase <= 40) then Pulse:=Sin((Phase - 34) * Pi / 6);
      if AKind = sigDrops then V:=Round(Sqr(Pulse) * 7)
      else V:=8.2 + 0.22 * Sin(T * 0.31) + 0.38 * (Noise(T, 23) - 0.5) - 3.4 * Pulse;
    end;
    sigPing, sigDNS, sigHTTP: V:=PROBES[AIndex] * (0.91 + 0.14 * Noise(T, AIndex) + 0.45 * Power(Noise(T, 9 + AIndex MOD 3), 12));
  end;
  if AKind IN [sigCPU, sigMemory, sigGPU, sigEncode] then V:=EnsureRange(V, 0.0, 100.0);
  Result:=V;
end;

function History(AKind: TSignal; AStep, AIndex: Integer; AStreaming: Boolean; ABuffered: Integer): THistory;
var I, T, Second, Offset: Integer;
    A, B: TGuiFloat;
begin
  Result:=nil;
  if AKind = sigDrops then
  begin
    // The first DROP_COUNT buckets are complete. The rest scroll in from the right.
    SetLength(Result, DROP_COUNT + ABuffered);
    for I:=0 to High(Result) do
      Result[I]:=SignalValue(AKind, AStep DIV DROP_SECONDS - DROP_COUNT + 1 + I, AIndex, AStreaming);
    Exit;
  end;

  // Sample the simulated signal once per second between three-second anchors.
  // Each timestamp has the same value regardless of the polling cadence.
  SetLength(Result, HISTORY_SECONDS + 1 + ABuffered);
  Second:=AStep - HISTORY_SECONDS;
  T:=Floor(Second / 3);
  A:=SignalValue(AKind, T, AIndex, AStreaming);
  B:=SignalValue(AKind, T + 1, AIndex, AStreaming);
  for I:=0 to High(Result) do
  begin
    Offset:=Second + I - T * 3;
    if Offset = 3 then
    begin
      Inc(T);
      A:=B;
      B:=SignalValue(AKind, T + 1, AIndex, AStreaming);
      Offset:=0;
    end;
    Result[I]:=A + (B - A) * (Offset / 3);
  end;
end;

end.
