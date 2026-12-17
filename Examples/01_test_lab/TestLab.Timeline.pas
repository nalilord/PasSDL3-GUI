unit TestLab.Timeline;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, Math, PasSDL3.GUI.Types, PasSDL3.GUI.Controls, PasSDL3.GUI.Resources;

type
  TTestLabTimeline = class(TGuiPanel)
  private
    FResources: TGuiResourceCatalog;
    FTimeline: TGuiTimeline;
    FStatus: TGuiLabel;
    FSnap: TGuiCheckBox;
    FZoom: TGuiSlider;
    FSyncingZoom, FSyncingTime: Boolean;
    FTimecode: TGuiTimecodeEdit;
    procedure TimeEdited(Sender: TGuiControl);
    procedure Command(Sender: TGuiControl);
    procedure Changed(Sender: TGuiControl);
    procedure ItemOpened(Sender: TGuiControl; AItem: TGuiTimelineItem);
    procedure Populate;
    procedure AddButton(const ACaption: String; AX, AWidth: Single; ATag: Integer);
  public
    constructor Create; override;
    constructor CreateWithResources(AResources: TGuiResourceCatalog);
    procedure SyncView;
    property Timeline: TGuiTimeline read FTimeline;
  end;

implementation

procedure TTestLabTimeline.AddButton(const ACaption: String; AX, AWidth: Single; ATag: Integer);
var Button: TGuiSpeedButton;
begin
  Button:=TGuiSpeedButton.Create;
  Button.StyleClass:='Quiet';
  Button.FontName:='inspector';
  Button.Caption:=ACaption;
  Button.Bounds:=GuiRect(AX, 0, AWidth, 28);
  Button.Tag:=ATag;
  Button.OnClick:=Command;
  Add(Button);
end;

constructor TTestLabTimeline.Create;
begin
  CreateWithResources(nil);
end;

constructor TTestLabTimeline.CreateWithResources(AResources: TGuiResourceCatalog);
var Help: TGuiLabel;
    Overlay: TGuiCheckBox;
begin
  inherited Create;
  FResources:=AResources;
  Bounds:=GuiRect(18, 86, 972, 510);
  AddButton('Undo', 0, 50, 0);
  AddButton('Redo', 54, 50, 1);
  AddButton('Select none', 112, 80, 11);
  AddButton('Copy', 198, 50, 2);
  AddButton('Paste', 252, 50, 3);
  AddButton('Delete', 306, 58, 4);
  AddButton('Fit', 382, 40, 5);
  AddButton('-', 428, 24, 6);
  FZoom:=TGuiSlider.Create;
  FZoom.Bounds:=GuiRect(456, 0, 120, 28);
  FZoom.MinValue:=-3;
  FZoom.MaxValue:=5;
  FZoom.Value:=Log10(34);
  FZoom.Hint:='Timeline zoom; Ctrl+wheel also zooms at the pointer';
  FZoom.Tag:=12;
  FZoom.OnChange:=Command;
  Add(FZoom);
  AddButton('+', 580, 24, 7);
  AddButton('Day scale', 620, 80, 8);
  AddButton('Reset demo', 710, 90, 9);
  FSnap:=TGuiCheckBox.Create;
  FSnap.Caption:='Snapping';
  FSnap.Checked:=True;
  FSnap.Bounds:=GuiRect(820, 0, 130, 28);
  FSnap.FontName:='inspector';
  FSnap.OnChange:=Command;
  FSnap.Tag:=10;
  Add(FSnap);
  FTimeline:=TGuiTimeline.Create;
  FTimeline.Name:='Timeline editor';
  FTimeline.OverlayScrollBars:=True;
  FTimeline.FontName:='inspector';
  FTimeline.TimeFontName:='timeline-time';
  FTimeline.TrackHeaderWidth:=184;
  FTimeline.RulerHeight:=38;
  FTimeline.ThumbnailMode:=gtmTile;
  FTimeline.Bounds:=GuiRect(0, 40, 972, 368);
  FTimeline.Anchors:=[ganLeft, ganTop, ganRight];
  FTimeline.OnChange:=Changed;
  FTimeline.OnSelectionChanged:=Changed;
  FTimeline.OnPlayheadChanged:=Changed;
  FTimeline.OnItemDblClick:=ItemOpened;
  Add(FTimeline);
  FTimecode:=TGuiTimecodeEdit.Create;
  FTimecode.SetFrameRate(30000, 1001, True);
  FTimecode.FontName:='inspector-heading';
  FTimecode.Bounds:=GuiRect(0, 416, 162, 28);
  FTimecode.Hint:='29.97 DF. Click a segment, type two digits or use Up / Down.';
  FTimecode.OnChange:=TimeEdited;
  Add(FTimecode);
  FStatus:=TGuiLabel.Create;
  FStatus.Bounds:=GuiRect(174, 418, 614, 24);
  FStatus.FontName:='inspector';
  Add(FStatus);
  Overlay:=TGuiCheckBox.Create;
  Overlay.Caption:='Overlay scrollbars';
  Overlay.Bounds:=GuiRect(800, 416, 172, 28);
  Overlay.Checked:=FTimeline.OverlayScrollBars;
  Overlay.FontName:='inspector';
  Overlay.Tag:=13;
  Overlay.OnChange:=Command;
  Add(Overlay);
  Help:=TGuiLabel.Create;
  Help.Caption:='Use the V1 arrow to fold effects. Drag clips or edges to edit, separators to resize. Alt bypasses snapping.';
  Help.Bounds:=GuiRect(0, 450, 960, 22);
  Help.StyleClass:='Muted';
  Help.FontName:='inspector';
  Add(Help);
  Help:=TGuiLabel.Create;
  Help.Caption:='Drag the ruler to scrub. Ctrl+wheel zooms; Shift+wheel scrolls time; middle-drag pans. Escape cancels.';
  Help.Bounds:=GuiRect(0, 476, 970, 22);
  Help.StyleClass:='Muted';
  Help.FontName:='inspector';
  Add(Help);
  Populate;
end;

procedure TTestLabTimeline.Populate;
const
  Stills: array[0..5] of String = ('Alpenglow', 'Window seat', 'Lake mirror', 'Forest mist', 'Headland', 'Last light');
var Track, FX: TGuiTimelineTrack;
    Item: TGuiTimelineItem;
    I, J: Integer;
    Peaks: array[0..511] of Single;
begin
  FTimeline.CancelEdit;
  FTimeline.Model.Clear;
  FTimeline.Duration:=90000;
  FTimeline.RulerFormat:=grfMinutes;
  Track:=FTimeline.AddTrack('V2 / Titles', gtkOverlay);
  Track.Height:=72;
  Item:=FTimeline.AddItem(Track, 'Opening title', 2500, 6000);
  Item.Color:=GuiColor(26, 105, 135);
  Item.Selected:=True;
  Item.Hint:='Title overlay - drag or trim';
  Track:=FTimeline.AddTrack('V1 / Video', gtkVideo);
  Track.Height:=90;
  for I:=0 to 5 do
  begin
    Item:=FTimeline.AddItem(Track, 'Camera ' + IntToStr(I + 1), I * 11500, 10500);
    Item.Color:=GuiColor(65 + I * 3, 98 + I * 3, 122 + I * 3);
    if Assigned(FResources) then Item.Thumbnail:=FResources.ImageDrawable(Stills[I]);
    if Item.Thumbnail.Kind = gdkNone then Item.Thumbnail:=GuiColorDrawable(GuiColor(25 + I * 2, 31 + I * 2, 36 + I * 2));
    Item.Hint:=Stills[I];
  end;
  FX:=FTimeline.AddSubTrack(Track, 'Colour');
  FX.Hint:='Colour effects for V1';
  Item:=FTimeline.AddItem(FX, 'Warm highlights', 0, 10500);
  Item.Color:=GuiColor(115, 78, 159);
  Item:=FTimeline.AddItem(FX, 'Cool shadows', 11500, 10500);
  Item.Color:=GuiColor(89, 84, 159);
  FX:=FTimeline.AddSubTrack(Track, 'Motion');
  FX.Hint:='Motion effects for V1';
  Item:=FTimeline.AddItem(FX, 'Slow zoom', 2400, 6400);
  Item.Color:=GuiColor(143, 80, 132);
  Item:=FTimeline.AddItem(FX, 'Stabilise', 13700, 7200);
  Item.Color:=GuiColor(143, 80, 132);
  Track:=FTimeline.AddTrack('A1 / Dialogue', gtkAudio);
  Track.Height:=80;
  for I:=0 to 4 do
  begin
    Item:=FTimeline.AddItem(Track, 'Dialogue ' + IntToStr(I + 1), I * 14000 + 1800, 10000);
    Item.Color:=GuiColor(51, 117, 86);
    for J:=0 to High(Peaks) do Peaks[J]:=0.1 + 0.85 * Abs(Sin(J * 0.13 + I) * Sin(J * 0.71)) * Abs(Sin(J * 0.021));
    Item.SetPeaks(Peaks);
  end;
  Track:=FTimeline.AddTrack('A2 / Music', gtkAudio);
  Track.Height:=80;
  Item:=FTimeline.AddItem(Track, 'Music bed', 0, 80000);
  Item.Color:=GuiColor(56, 108, 95);
  for J:=0 to High(Peaks) do Peaks[J]:=0.2 + 0.5 * Abs(Sin(J * 1.34)) + 0.25 * Abs(Sin(J * 0.04));
  Item.SetPeaks(Peaks);
  Track:=FTimeline.AddTrack('A3 / Effects', gtkAudio);
  Item:=FTimeline.AddItem(Track, 'Impact', 7000, 2200);
  Item.Color:=GuiColor(125, 114, 66);
  Item.SetPeaks(Peaks);
  Track:=FTimeline.AddTrack('V3 / Locked', gtkVideo);
  FTimeline.AddItem(Track, 'Reference - locked track', 0, 90000);
  Track.Locked:=True;
  FTimeline.PixelsPerSecond:=34;
  FTimeline.ScrollX:=0;
  FTimeline.ScrollY:=0;
  FTimeline.PlayheadTime:=6200;
  Changed(FTimeline);
end;

procedure TTestLabTimeline.Command(Sender: TGuiControl);
var Track: TGuiTimelineTrack;
    I: Integer;
begin
  if FSyncingZoom then Exit;
  case Sender.Tag of
    0: FTimeline.Undo;
    1: FTimeline.Redo;
    2: FTimeline.CopySelected;
    3: FTimeline.Paste;
    4: FTimeline.DeleteSelected;
    5: FTimeline.ZoomToFit;
    6: FTimeline.ZoomAt(1 / 1.4, FTimeline.LaneRect.Left + FTimeline.LaneRect.Width / 2);
    7: FTimeline.ZoomAt(1.4, FTimeline.LaneRect.Left + FTimeline.LaneRect.Width / 2);
    8:
    begin
      FTimeline.CancelEdit;
      FTimeline.Model.Clear;
      FTimeline.Duration:=86400000;
      FTimeline.RulerFormat:=grfClock;
      for I:=0 to 5 do
      begin
        Track:=FTimeline.AddTrack('Day ' + IntToStr(I + 1), gtkVideo);
        FTimeline.AddItem(Track, 'Morning programme', 21600000, 7200000);
        FTimeline.AddItem(Track, 'Afternoon programme', 43200000, 10800000);
        FTimeline.AddItem(Track, 'Evening programme', 64800000, 14400000);
      end;
      FTimeline.ZoomToFit;
      FTimeline.ScrollY:=0;
    end;
    9: Populate;
    10: FTimeline.SnapEnabled:=FSnap.Checked;
    11: FTimeline.ClearSelection;
    13: FTimeline.OverlayScrollBars:=TGuiCheckBox(Sender).Checked;
    12: FTimeline.ZoomAt(Power(10, FZoom.Value) / FTimeline.PixelsPerSecond,
      FTimeline.LaneRect.Left + FTimeline.LaneRect.Width / 2);
  end;
  Changed(FTimeline);
end;

procedure TTestLabTimeline.TimeEdited(Sender: TGuiControl);
begin
  if FSyncingTime then Exit;
  FTimeline.PlayheadTime:=FTimecode.Milliseconds;
  Changed(FTimeline);
end;

procedure TTestLabTimeline.Changed(Sender: TGuiControl);
begin
  SyncView;
  FSyncingTime:=True;
  try
    FTimecode.Milliseconds:=FTimeline.PlayheadTime;
  finally
    FSyncingTime:=False;
  end;
  FStatus.Caption:=Format('29.97 DF     Frame %d     %d ms     %d selected     Undo: %s     Redo: %s',
    [FTimecode.FrameNumber, FTimeline.PlayheadTime, FTimeline.SelectedCount,
      BoolToStr(FTimeline.CanUndo, True), BoolToStr(FTimeline.CanRedo, True)]);
end;

procedure TTestLabTimeline.SyncView;
begin
  // Assigning Value cancels a slider gesture, even if the value is unchanged.
  if FZoom.Pressed OR (Abs(FZoom.Value - Log10(FTimeline.PixelsPerSecond)) < 0.0001) then Exit;
  FSyncingZoom:=True;
  try
    FZoom.Value:=Log10(FTimeline.PixelsPerSecond);
  finally
    FSyncingZoom:=False;
  end;
end;

procedure TTestLabTimeline.ItemOpened(Sender: TGuiControl; AItem: TGuiTimelineItem);
begin
  FStatus.Caption:=Format('Opened "%s"     Start: %d ms     Duration: %d ms', [AItem.Caption, AItem.StartTime, AItem.Duration]);
end;

end.
