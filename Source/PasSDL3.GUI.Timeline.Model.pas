unit PasSDL3.GUI.Timeline.Model;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, SysUtils, Math, Generics.Collections, PasSDL3.GUI.Types;

const
  GUI_TIMELINE_MAX_TIME = Int64(315360000000);
  GUI_TIMELINE_MIN_DURATION = 1;

type
  TGuiTimelineTime = Int64; // Milliseconds, independent of zoom and frame rate.
  TGuiTimelineTrackKind = (gtkGeneric, gtkVideo, gtkAudio, gtkOverlay, gtkSubtitle, gtkEffect, gtkAutomation);
  TGuiTimelineRulerFormat = (grfMinutes, grfClock);
  TGuiTimelineThumbnailMode = (gtmNone, gtmLeft, gtmStretch, gtmTile);

  TGuiTimelineItem = class
  private
    FID: Int64;
    FCaption, FHint: String;
    FStartTime, FDuration: TGuiTimelineTime;
    FSelected, FLocked, FMuted: Boolean;
    FColor: TGuiColor;
    FThumbnail: TGuiDrawable;
    FPeaks: array of Single;
    FTag: NativeInt;
    procedure SetStartTime(AValue: TGuiTimelineTime);
    procedure SetDuration(AValue: TGuiTimelineTime);
    function GetEndTime: TGuiTimelineTime;
    function GetPeakCount: Integer;
    function GetPeak(AIndex: Integer): Single;
  public
    constructor Create;
    function Clone: TGuiTimelineItem;
    procedure SetSpan(AStartTime, ADuration: TGuiTimelineTime);
    procedure SetPeaks(const AValues: array of Single);
    property ID: Int64 read FID;
    property Caption: String read FCaption write FCaption;
    property Hint: String read FHint write FHint;
    property StartTime: TGuiTimelineTime read FStartTime write SetStartTime;
    property Duration: TGuiTimelineTime read FDuration write SetDuration;
    property EndTime: TGuiTimelineTime read GetEndTime;
    property Selected: Boolean read FSelected write FSelected;
    property Locked: Boolean read FLocked write FLocked;
    property Muted: Boolean read FMuted write FMuted;
    property Color: TGuiColor read FColor write FColor;
    property Thumbnail: TGuiDrawable read FThumbnail write FThumbnail;
    property PeakCount: Integer read GetPeakCount;
    property Peaks[AIndex: Integer]: Single read GetPeak;
    property Tag: NativeInt read FTag write FTag;
  end;

  TGuiTimelineTrack = class
  private
    FID: Int64;
    FCaption, FHint: String;
    FKind: TGuiTimelineTrackKind;
    FHeight: TGuiFloat;
    FLocked, FMuted, FVisible, FCollapsed: Boolean;
    FItems: TObjectList<TGuiTimelineItem>;
    function GetCount: Integer;
    function GetItem(AIndex: Integer): TGuiTimelineItem;
    procedure SetHeight(AValue: TGuiFloat);
  public
    constructor Create;
    destructor Destroy; override;
    function AddItem(const ACaption: String; AStartTime, ADuration: TGuiTimelineTime): TGuiTimelineItem;
    procedure DeleteItem(AItem: TGuiTimelineItem);
    function Clone: TGuiTimelineTrack;
    property ID: Int64 read FID;
    property Caption: String read FCaption write FCaption;
    property Hint: String read FHint write FHint;
    property Kind: TGuiTimelineTrackKind read FKind write FKind;
    property Height: TGuiFloat read FHeight write SetHeight;
    property Locked: Boolean read FLocked write FLocked;
    property Muted: Boolean read FMuted write FMuted;
    property Visible: Boolean read FVisible write FVisible;
    property Collapsed: Boolean read FCollapsed write FCollapsed;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: TGuiTimelineItem read GetItem;
  end;

  TGuiTimelineModel = class
  private
    FTracks: TObjectList<TGuiTimelineTrack>;
    FDuration: TGuiTimelineTime;
    function GetCount: Integer;
    function GetTrack(AIndex: Integer): TGuiTimelineTrack;
    procedure SetDuration(AValue: TGuiTimelineTime);
  public
    constructor Create;
    destructor Destroy; override;
    function AddTrack(const ACaption: String; AKind: TGuiTimelineTrackKind = gtkGeneric): TGuiTimelineTrack;
    procedure DeleteTrack(ATrack: TGuiTimelineTrack);
    procedure Clear;
    procedure Validate;
    function Clone: TGuiTimelineModel;
    procedure Assign(ASource: TGuiTimelineModel);
    function FindItem(AID: Int64; out ATrackIndex: Integer): TGuiTimelineItem;
    function TrackIndex(ATrack: TGuiTimelineTrack): Integer;
    procedure MoveItem(AItem: TGuiTimelineItem; ATarget: TGuiTimelineTrack);
    function DuplicateItem(AItem: TGuiTimelineItem; ATarget: TGuiTimelineTrack): TGuiTimelineItem;
    procedure SaveToStream(AStream: TStream);
    procedure LoadFromStream(AStream: TStream);
    property Duration: TGuiTimelineTime read FDuration write SetDuration;
    property Count: Integer read GetCount;
    property Tracks[AIndex: Integer]: TGuiTimelineTrack read GetTrack;
  end;

implementation

var
  NextTimelineID: Int64 = 0;

function NewTimelineID: Int64;
begin
  Inc(NextTimelineID);
  Result:=NextTimelineID;
end;

constructor TGuiTimelineItem.Create;
begin
  inherited;
  FID:=NewTimelineID;
  FDuration:=1000;
  FColor:=GuiColor(62, 120, 163);
end;

procedure TGuiTimelineItem.SetSpan(AStartTime, ADuration: TGuiTimelineTime);
begin
  if (AStartTime < 0) OR (AStartTime > GUI_TIMELINE_MAX_TIME) OR (ADuration < GUI_TIMELINE_MIN_DURATION) OR
    (ADuration > GUI_TIMELINE_MAX_TIME - AStartTime) then
    raise EArgumentException.Create('Timeline span is outside the supported millisecond range');
  FStartTime:=AStartTime;
  FDuration:=ADuration;
end;

procedure TGuiTimelineItem.SetStartTime(AValue: TGuiTimelineTime);
begin
  SetSpan(AValue, FDuration);
end;

procedure TGuiTimelineItem.SetDuration(AValue: TGuiTimelineTime);
begin
  SetSpan(FStartTime, AValue);
end;

function TGuiTimelineItem.GetEndTime: TGuiTimelineTime;
begin
  Result:=FStartTime + FDuration;
end;

function TGuiTimelineItem.GetPeakCount: Integer;
begin
  Result:=Length(FPeaks);
end;

function TGuiTimelineItem.GetPeak(AIndex: Integer): Single;
begin
  if (AIndex < 0) OR (AIndex >= Length(FPeaks)) then raise EArgumentOutOfRangeException.Create('Peak index');
  Result:=FPeaks[AIndex];
end;

procedure TGuiTimelineItem.SetPeaks(const AValues: array of Single);
var I: Integer;
begin
  if Length(AValues) > 1000000 then raise EArgumentException.Create('Too many timeline peaks');
  for I:=0 to High(AValues) do
    if IsNan(AValues[I]) OR IsInfinite(AValues[I]) OR (AValues[I] < 0) OR (AValues[I] > 1) then
      raise EArgumentException.Create('Timeline peaks must be finite amplitudes in 0..1');
  SetLength(FPeaks, Length(AValues));
  for I:=0 to High(AValues) do FPeaks[I]:=AValues[I];
end;

function TGuiTimelineItem.Clone: TGuiTimelineItem;
begin
  Result:=TGuiTimelineItem.Create;
  Result.FID:=FID;
  Result.FCaption:=FCaption;
  Result.FHint:=FHint;
  Result.FStartTime:=FStartTime;
  Result.FDuration:=FDuration;
  Result.FSelected:=FSelected;
  Result.FLocked:=FLocked;
  Result.FMuted:=FMuted;
  Result.FColor:=FColor;
  Result.FThumbnail:=FThumbnail;
  Result.FPeaks:=Copy(FPeaks);
  Result.FTag:=FTag;
end;

constructor TGuiTimelineTrack.Create;
begin
  inherited;
  FID:=NewTimelineID;
  FVisible:=True;
  FHeight:=76;
  FItems:=TObjectList<TGuiTimelineItem>.Create(True);
end;

destructor TGuiTimelineTrack.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TGuiTimelineTrack.GetCount: Integer;
begin
  Result:=FItems.Count;
end;

function TGuiTimelineTrack.GetItem(AIndex: Integer): TGuiTimelineItem;
begin
  Result:=FItems[AIndex];
end;

procedure TGuiTimelineTrack.SetHeight(AValue: TGuiFloat);
begin
  if IsNan(AValue) OR IsInfinite(AValue) OR (AValue < 28) OR (AValue > 2000) then
    raise EArgumentException.Create('Track height must be in 28..2000');
  FHeight:=AValue;
end;

function TGuiTimelineTrack.AddItem(const ACaption: String; AStartTime, ADuration: TGuiTimelineTime): TGuiTimelineItem;
begin
  Result:=TGuiTimelineItem.Create;
  try
    Result.SetSpan(AStartTime, ADuration);
    Result.Caption:=ACaption;
    FItems.Add(Result);
  except
    Result.Free;
    raise;
  end;
end;

procedure TGuiTimelineTrack.DeleteItem(AItem: TGuiTimelineItem);
begin
  FItems.Remove(AItem);
end;

function TGuiTimelineTrack.Clone: TGuiTimelineTrack;
var Item: TGuiTimelineItem;
begin
  Result:=TGuiTimelineTrack.Create;
  try
    Result.FID:=FID;
    Result.FCaption:=FCaption;
    Result.FHint:=FHint;
    Result.FKind:=FKind;
    Result.FHeight:=FHeight;
    Result.FLocked:=FLocked;
    Result.FMuted:=FMuted;
    Result.FVisible:=FVisible;
    Result.FCollapsed:=FCollapsed;
    for Item IN FItems do Result.FItems.Add(Item.Clone);
  except
    Result.Free;
    raise;
  end;
end;

constructor TGuiTimelineModel.Create;
begin
  inherited;
  FTracks:=TObjectList<TGuiTimelineTrack>.Create(True);
  FDuration:=60000;
end;

destructor TGuiTimelineModel.Destroy;
begin
  FTracks.Free;
  inherited;
end;

function TGuiTimelineModel.GetCount: Integer;
begin
  Result:=FTracks.Count;
end;

function TGuiTimelineModel.GetTrack(AIndex: Integer): TGuiTimelineTrack;
begin
  Result:=FTracks[AIndex];
end;

procedure TGuiTimelineModel.SetDuration(AValue: TGuiTimelineTime);
var Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
begin
  if (AValue < 1) OR (AValue > GUI_TIMELINE_MAX_TIME) then raise EArgumentException.Create('Invalid timeline duration');
  for Track IN FTracks do
    for Item IN Track.FItems do
      if Item.EndTime > AValue then raise EArgumentException.Create('Duration would exclude a clip');
  FDuration:=AValue;
end;

function TGuiTimelineModel.AddTrack(const ACaption: String; AKind: TGuiTimelineTrackKind): TGuiTimelineTrack;
begin
  Result:=TGuiTimelineTrack.Create;
  Result.Caption:=ACaption;
  Result.Kind:=AKind;
  FTracks.Add(Result);
end;

procedure TGuiTimelineModel.DeleteTrack(ATrack: TGuiTimelineTrack);
begin
  FTracks.Remove(ATrack);
end;

procedure TGuiTimelineModel.Clear;
begin
  FTracks.Clear;
end;

procedure TGuiTimelineModel.Validate;
var Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    Count: Integer;
begin
  if FTracks.Count > 10000 then raise EArgumentException.Create('Too many timeline tracks');
  Count:=0;
  for Track IN FTracks do
  begin
    Inc(Count, Track.Count);
    if Count > 100000 then raise EArgumentException.Create('Too many timeline clips');
    if (Ord(Track.Kind) < Ord(Low(TGuiTimelineTrackKind))) OR (Ord(Track.Kind) > Ord(High(TGuiTimelineTrackKind))) then
      raise EArgumentException.Create('Invalid timeline track kind');
    for Item IN Track.FItems do
      if Item.EndTime > FDuration then raise EArgumentException.Create('Clip exceeds timeline duration');
  end;
end;

function TGuiTimelineModel.Clone: TGuiTimelineModel;
begin
  Result:=TGuiTimelineModel.Create;
  try
    Result.Assign(Self);
  except
    Result.Free;
    raise;
  end;
end;

procedure TGuiTimelineModel.Assign(ASource: TGuiTimelineModel);
var Tracks: TObjectList<TGuiTimelineTrack>;
    Track: TGuiTimelineTrack;
begin
  if ASource = nil then raise EArgumentNilException.Create('Timeline source');
  ASource.Validate;
  if ASource = Self then Exit;
  Tracks:=TObjectList<TGuiTimelineTrack>.Create(True);
  try
    for Track IN ASource.FTracks do Tracks.Add(Track.Clone);
  except
    Tracks.Free;
    raise;
  end;
  FTracks.Free;
  FTracks:=Tracks;
  FDuration:=ASource.FDuration;
end;

function TGuiTimelineModel.FindItem(AID: Int64; out ATrackIndex: Integer): TGuiTimelineItem;
var I, J: Integer;
begin
  Result:=nil;
  ATrackIndex:=-1;
  for I:=0 to Count - 1 do
    for J:=0 to Tracks[I].Count - 1 do
      if Tracks[I].Items[J].ID = AID then
      begin
        ATrackIndex:=I;
        Exit(Tracks[I].Items[J]);
      end;
end;

function TGuiTimelineModel.TrackIndex(ATrack: TGuiTimelineTrack): Integer;
begin
  Result:=FTracks.IndexOf(ATrack);
end;

procedure TGuiTimelineModel.MoveItem(AItem: TGuiTimelineItem; ATarget: TGuiTimelineTrack);
var Index: Integer;
begin
  if (AItem = nil) OR (TrackIndex(ATarget) < 0) then raise EArgumentException.Create('Invalid timeline target');
  if FindItem(AItem.ID, Index) <> AItem then raise EArgumentException.Create('Foreign timeline item');
  if Tracks[Index] = ATarget then Exit;
  ATarget.FItems.Add(AItem);
  Tracks[Index].FItems.Extract(AItem);
end;

function TGuiTimelineModel.DuplicateItem(AItem: TGuiTimelineItem; ATarget: TGuiTimelineTrack): TGuiTimelineItem;
begin
  if (AItem = nil) OR (TrackIndex(ATarget) < 0) then raise EArgumentException.Create('Invalid timeline duplicate');
  Result:=AItem.Clone;
  Result.FID:=NewTimelineID;
  ATarget.FItems.Add(Result);
end;

procedure WriteNumber(AStream: TStream; AValue: Int64);
begin
  AStream.WriteBuffer(AValue, SizeOf(AValue));
end;

function ReadNumber(AStream: TStream; AMin, AMax: Int64): Int64;
begin
  AStream.ReadBuffer(Result, SizeOf(Result));
  if (Result < AMin) OR (Result > AMax) then raise EReadError.Create('Invalid timeline data');
end;

procedure WriteText(AStream: TStream; const AText: String);
var Text: UTF8String;
begin
  Text:=UTF8Encode(UnicodeString(AText));
  WriteNumber(AStream, Length(Text));
  if Length(Text) > 0 then AStream.WriteBuffer(Text[1], Length(Text));
end;

function ReadText(AStream: TStream): String;
var Text: UTF8String;
    Count: Integer;
begin
  Count:=ReadNumber(AStream, 0, 1048576);
  SetLength(Text, Count);
  if Count > 0 then AStream.ReadBuffer(Text[1], Count);
  Result:=String(UTF8ToString(Text));
end;

procedure TGuiTimelineModel.SaveToStream(AStream: TStream);
var Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    Color: TGuiColor;
begin
  Validate;
  WriteNumber(AStream, $31544C534150); // PASLT1; UTF-8 strings, little-endian Int64 fields.
  WriteNumber(AStream, FDuration);
  WriteNumber(AStream, Count);
  for Track IN FTracks do
  begin
    WriteText(AStream, Track.Caption);
    WriteText(AStream, Track.Hint);
    WriteNumber(AStream, Ord(Track.Kind));
    WriteNumber(AStream, Round(Track.Height * 1000));
    WriteNumber(AStream, Ord(Track.Locked) + Ord(Track.Muted) * 2 + Ord(Track.Visible) * 4 + Ord(Track.Collapsed) * 8);
    WriteNumber(AStream, Track.Count);
    for Item IN Track.FItems do
    begin
      WriteText(AStream, Item.Caption);
      WriteText(AStream, Item.Hint);
      WriteNumber(AStream, Item.StartTime);
      WriteNumber(AStream, Item.Duration);
      WriteNumber(AStream, Ord(Item.Locked) + Ord(Item.Muted) * 2);
      Color:=Item.Color;
      WriteNumber(AStream, Int64(Color.R) + Int64(Color.G) * 256 + Int64(Color.B) * 65536 + Int64(Color.A) * 16777216);
    end;
  end;
end;

procedure TGuiTimelineModel.LoadFromStream(AStream: TStream);
var Model: TGuiTimelineModel;
    Track: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    I, J, TrackCount, ItemCount, Total: Integer;
    Flags, Color, StartTime, Duration: Int64;
    Caption, Hint: String;
begin
  ReadNumber(AStream, $31544C534150, $31544C534150);
  Model:=TGuiTimelineModel.Create;
  try
    Model.Duration:=ReadNumber(AStream, 1, GUI_TIMELINE_MAX_TIME);
    TrackCount:=ReadNumber(AStream, 0, 10000);
    Total:=0;
    for I:=0 to TrackCount - 1 do
    begin
      Track:=Model.AddTrack(ReadText(AStream));
      Track.Hint:=ReadText(AStream);
      Track.Kind:=TGuiTimelineTrackKind(ReadNumber(AStream, 0, Ord(High(TGuiTimelineTrackKind))));
      Track.Height:=ReadNumber(AStream, 28000, 2000000) / 1000;
      Flags:=ReadNumber(AStream, 0, 15);
      Track.Locked:=(Flags AND 1) <> 0;
      Track.Muted:=(Flags AND 2) <> 0;
      Track.Visible:=(Flags AND 4) <> 0;
      Track.Collapsed:=(Flags AND 8) <> 0;
      ItemCount:=ReadNumber(AStream, 0, 100000 - Total);
      Inc(Total, ItemCount);
      for J:=0 to ItemCount - 1 do
      begin
        Caption:=ReadText(AStream);
        Hint:=ReadText(AStream);
        StartTime:=ReadNumber(AStream, 0, Model.Duration - 1);
        Duration:=ReadNumber(AStream, 1, Model.Duration - StartTime);
        Item:=Track.AddItem(Caption, StartTime, Duration);
        Item.Hint:=Hint;
        Flags:=ReadNumber(AStream, 0, 3);
        Item.Locked:=(Flags AND 1) <> 0;
        Item.Muted:=(Flags AND 2) <> 0;
        Color:=ReadNumber(AStream, 0, $FFFFFFFF);
        Item.Color:=GuiColor(Color AND 255, (Color SHR 8) AND 255, (Color SHR 16) AND 255, (Color SHR 24) AND 255);
      end;
    end;
    Assign(Model);
  finally
    Model.Free;
  end;
end;

end.
