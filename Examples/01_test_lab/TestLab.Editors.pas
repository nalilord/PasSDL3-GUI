unit TestLab.Editors;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  SysUtils, PasSDL3.GUI.Controls, PasSDL3.GUI.Types, PasSDL3.GUI.Resources, PasSDL3.GUI.Fonts.SDLTTF;

type
  TTestLabPickers = class(TGuiPanel)
  private
    FCalendar: TGuiCalendar;
    FDate: TGuiDatePicker;
    FTime: TGuiTimePicker;
    FFont: TGuiFontPicker;
    FStatus: TGuiLabel;
    FSync: Boolean;
    procedure UpdateDate(Sender: TGuiControl);
  public
    constructor CreatePickers(AFonts: TGuiSDLTTFFontCollection);
    property Calendar: TGuiCalendar read FCalendar;
    property Dates: TGuiDatePicker read FDate;
    property Clock: TGuiTimePicker read FTime;
    property Fonts: TGuiFontPicker read FFont;
  end;

  TTestLabMarkdown = class(TGuiPanel)
  private
    FSource, FPreview: TGuiMarkdown;
    FModes, FSamples: TGuiSegmentedButton;
    FHeadings: TGuiComboBox;
    FDrafts: array[0..1] of String;
    FStatus: TGuiLabel;
    procedure SwitchSample(Sender: TGuiControl);
    procedure ListHeadings;
    procedure JumpToHeading(Sender: TGuiControl);
    procedure Sync(Sender: TGuiControl);
    procedure SwitchMode(Sender: TGuiControl);
    procedure Follow(Sender: TGuiControl; const ATarget: String);
  public
    constructor CreateMarkdown(AFonts: TGuiSDLTTFFontCollection; AResources: TGuiResourceCatalog);
    property Samples: TGuiSegmentedButton read FSamples;
    property Headings: TGuiComboBox read FHeadings;
    property Preview: TGuiMarkdown read FPreview;
    property Source: TGuiMarkdown read FSource;
  end;

  TTestLabDocuments = class(TGuiPanel)
  private
    FCode: TGuiCodeEditor;
    FRich: TGuiRichText;
    FStatus: TGuiLabel;
    FLink: Integer;
    procedure Activate(Sender: TGuiControl; const ATarget: String);
  public
    constructor CreateDocuments(AResources: TGuiResourceCatalog);
    property Code: TGuiCodeEditor read FCode;
    property Rich: TGuiRichText read FRich;
    property Link: Integer read FLink;
  end;

function DemoLabel(AParent: TGuiControl; const AText: String; X, Y, W: Integer; AHeading: Boolean = False): TGuiLabel;

implementation

function DemoLabel(AParent: TGuiControl; const AText: String; X, Y, W: Integer; AHeading: Boolean): TGuiLabel;
begin
  Result:=TGuiLabel.Create;
  Result.Caption:=AText;
  Result.FontName:='inspector';
  if AHeading then Result.FontName:='inspector-heading' else Result.StyleClass:='Muted';
  Result.Bounds:=GuiRect(X, Y, W, 28);
  AParent.Add(Result);
end;

constructor TTestLabPickers.CreatePickers(AFonts: TGuiSDLTTFFontCollection);
  procedure Setup(Cal: TGuiCalendar);
  begin
    Cal.RangeMode:=True;
    Cal.TrySelect(EncodeDate(2028, 2, 14), EncodeDate(2028, 2, 18));
    Cal.SetLimits(EncodeDate(2027, 1, 1), EncodeDate(2029, 12, 31));
    Cal.DisableDate(EncodeDate(2028, 2, 22));
    Cal.DisableDate(EncodeDate(2028, 2, 23));
  end;
begin
  inherited Create;
  Bounds:=GuiRect(18, 82, 972, 504);
  DemoLabel(Self, 'Production calendar', 16, 8, 400, True);
  FCalendar:=TGuiCalendar.Create;
  FCalendar.Bounds:=GuiRect(14, 44, 394, 380);
  Setup(FCalendar);
  Add(FCalendar);
  DemoLabel(Self, '22 and 23 February are unavailable. Try selecting across them.', 16, 438, 410);
  DemoLabel(Self, 'Shoot dates', 442, 8, 240, True);
  DemoLabel(Self, 'Call time', 782, 8, 170, True);
  FDate:=TGuiDatePicker.Create;
  FDate.Bounds:=GuiRect(440, 44, 318, 36);
  Setup(FDate.Calendar);
  Add(FDate);
  FTime:=TGuiTimePicker.Create;
  FTime.Bounds:=GuiRect(780, 44, 174, 36);
  FTime.TrySetTime('09:30:00');
  Add(FTime);
  FStatus:=DemoLabel(Self, '', 442, 94, 510);
  DemoLabel(Self, 'Title typography', 442, 160, 300, True);
  FFont:=TGuiFontPicker.Create;
  FFont.Bounds:=GuiRect(440, 196, 514, 228);
  FFont.AddFamily('body');
  FFont.AddFamily('mono');
  FFont.OnResolveFont:=AFonts.ResolveFont;
  FFont.SelectFont('body', 32, True, False);
  FFont.PreviewText:='Northern Lights';
  Add(FFont);
  DemoLabel(Self, 'Switch font family, type a size or toggle bold and italic.', 442, 438, 514);
  FCalendar.OnChange:=UpdateDate;
  FDate.OnChange:=UpdateDate;
  FTime.OnChange:=UpdateDate;
  UpdateDate(Self);
end;

procedure TTestLabPickers.UpdateDate(Sender: TGuiControl);
begin
  if FSync then Exit;
  FSync:=True;
  try
    if Sender = FCalendar then FDate.Calendar.TrySelect(FCalendar.SelectedDate, FCalendar.EndDate)
    else if Sender = FDate then FCalendar.TrySelect(FDate.SelectedDate, FDate.Calendar.EndDate);
    FStatus.Caption:=FormatDateTime('ddd, dd mmm yyyy', FDate.SelectedDate) + '   /   ' +
      IntToStr(Trunc(FDate.Calendar.EndDate - FDate.SelectedDate) + 1) + ' days   /   ' + FTime.TimeText;
  finally
    FSync:=False;
  end;
end;

constructor TTestLabDocuments.CreateDocuments(AResources: TGuiResourceCatalog);
begin
  inherited Create;
  Bounds:=GuiRect(18, 82, 972, 504);
  DemoLabel(Self, 'Production notes', 16, 8, 310, True);
  FRich:=TGuiRichText.Create;
  FRich.Bounds:=GuiRect(14, 44, 370, 400);
  FRich.AddText('Northern Lights'#10, 'large');
  FRich.AddSpan('EPISODE 03    /    COAST'#10#10, 'inspector-heading', GuiColor(89, 190, 185));
  FRich.AddImage(AResources.ImageDrawable('Lighthouse'), 320, 154, '[Lighthouse]');
  FRich.AddText(#10#10'Fade in the title over ');
  FRich.AddSpan('48 frames', 'mono', GuiColor(242, 171, 109));
  FRich.AddText(' as the lighthouse comes into view.'#10#10);
  FLink:=FRich.AddSpan('Select the title cue', '', GuiColor(108, 183, 252), 'cue');
  FRich.OnLink:=Activate;
  Add(FRich);
  DemoLabel(Self, 'TitleCue.pas', 404, 8, 320, True);
  FCode:=TGuiCodeEditor.Create;
  FCode.Bounds:=GuiRect(402, 44, 554, 400);
  FCode.Text:='procedure ShowTitle(Frame: Integer);'#10'const'#10'  FadeFrames = 48;'#10'begin'#10 +
    '  // Bring the title in after the cut.'#10'  if Frame < FadeFrames then'#10'  begin'#10 +
    '    Title.Caption:=''Northern Lights'';'#10'    Title.Opacity:=Frame / FadeFrames;'#10'  end'#10 +
    '  else'#10'    Title.Opacity:=1.0;'#10'end;';
  Add(FCode);
  FStatus:=DemoLabel(Self, 'Drag to select text or follow the link.', 16, 458, 370);
  DemoLabel(Self, 'Click a chevron to fold. Tab indents, Shift+Tab outdents and Escape leaves the editor.', 404, 458, 550);
end;

procedure TTestLabDocuments.Activate(Sender: TGuiControl; const ATarget: String);
var I: Integer;
begin
  if ATarget <> 'cue' then Exit;
  I:=Pos('Title.Caption', FCode.Text);
  if I = 0 then
  begin
    FStatus.Caption:='Cue removed from the source.';
    Exit;
  end;
  FCode.ExpandAll;
  FCode.SetSelection(I - 1, I + 12);
  Context.SetFocus(FCode);
  FStatus.Caption:='Selected Title.Caption in the source.';
end;

const
  ALL_ELEMENTS = '# A day on the coast'#10 +
    '![Beacon](light) ![Cliffs][coast]'#10 +
    '**Lighthouse** and *Headland* at low tide.[^1]'#10#10 +
    '## Text styles'#10 +
    '**Bold**, *italic* and ***both together***.'#10 +
    '__Strong__ and _emphasis_ with underscores.'#10 +
    '~~Postponed~~  ==Confirmed==  `Take 04`'#10#10 +
    '> Wait for the beam to cross the water.'#10 +
    '> > Then roll the camera.'#10#10 +
    '---'#10#10 +
    '## Lists and tasks'#10 +
    '1. Scout the headland.'#10 +
    '2. Pack the camera bag.'#10 +
    '  - Wide lens'#10 +
    '  + Spare batteries'#10 +
    '  * Filters'#10 +
    '    - Polarizer'#10 +
    '1) Set up the tripod.'#10 +
    '2) Check the framing.'#10 +
    '- [x] Record the foghorn'#10 +
    '- [ ] Film the returning boats'#10#10 +
    '## Tables'#10 +
    '| Subject | Lens | Takes |'#10 +
    '| :--- | :---: | ---: |'#10 +
    '| **Beacon** | 85 mm | 4 |'#10 +
    '| Pier \| dusk | 35 mm | 12 |'#10 +
    '| *Waves* | `50 mm` | 3 |'#10#10 +
    '## Code'#10 +
    'Inline code keeps `**stars**` literal.'#10 +
    'Double backticks can hold ``a ` mark``.'#10#10 +
    '```pascal'#10 +
    'for Frame:=1 to 48 do'#10 +
    '  FadeTitle(Frame);'#10 +
    '```'#10#10 +
    '~~~text'#10 +
    '# This stays inside the fence.'#10 +
    '~~~'#10#10 +
    '    Four spaces start an indented block.'#10#10 +
    '## Links and images'#10 +
    '[Open the cue sheet](cue "Scene 08")'#10 +
    '[Full reference][map] and [tides][].'#10 +
    'Shortcut reference to the [crew].'#10 +
    '<https://example.org/coast>'#10 +
    'https://example.org/weather'#10 +
    '<crew@example.org>'#10#10 +
    '[![View the lighthouse](light)](cue)'#10 +
    '![Alt text for a missing still](missing)'#10#10 +
    '## Escapes and entities'#10 +
    '\*Literal stars\* and \[brackets\]'#10 +
    'A hard break after this line\'#10 +
    'puts these words on the next line.'#10 +
    '&#169; 2026 &#x2014; Wind &amp; waves'#10 +
    '&copy; Ada&apos;s log &ndash; 6&nbsp;AM'#10 +
    '&lt;shore&gt; &quot;Dawn&quot; &hellip;'#10 +
    '<b>HTML tags stay visible.</b>'#10#10 +
    '## Heading levels'#10 +
    '### Level 3'#10 +
    '#### Level 4'#10 +
    '##### Level 5'#10 +
    '###### Level 6'#10#10 +
    'Setext level 1'#10 +
    '=============='#10#10 +
    'Setext level 2'#10 +
    '--------------'#10#10 +
    '***'#10#10 +
    '## Footnotes'#10 +
    'The beacon flashed twice.[^2]'#10#10 +
    '[^1]: Both photos are in the gallery.'#10 +
    '[^2]: The flashes were *six seconds* apart.'#10#10 +
    '[coast]: headland'#10 +
    '[map]: location "West coast"'#10 +
    '[tides]: tides'#10 +
    '[crew]: mailto:crew@example.org';

constructor TTestLabMarkdown.CreateMarkdown(AFonts: TGuiSDLTTFFontCollection; AResources: TGuiResourceCatalog);
begin
  inherited Create;
  Bounds:=GuiRect(18, 82, 972, 504);
  FSamples:=TGuiSegmentedButton.Create;
  FSamples.Bounds:=GuiRect(14, 10, 220, 32);
  FSamples.AddItem('All elements');
  FSamples.AddItem('Field notes');
  FSamples.SelectedIndex:=0;
  Add(FSamples);
  FHeadings:=TGuiComboBox.Create;
  FHeadings.Bounds:=GuiRect(244, 10, 176, 32);
  FHeadings.DropDownCount:=10;
  FHeadings.DropDownWidth:=240;
  FHeadings.OnAccept:=JumpToHeading;
  Add(FHeadings);
  FModes:=TGuiSegmentedButton.Create;
  FModes.Bounds:=GuiRect(434, 10, 522, 32);
  FModes.AddItem('Static');
  FModes.AddItem('Text');
  FModes.AddItem('Element');
  FModes.AddItem('Visual edit');
  FModes.SelectedIndex:=3;
  FModes.OnChange:=SwitchMode;
  Add(FModes);
  FSource:=TGuiMarkdown.Create;
  FSource.Bounds:=GuiRect(14, 54, 406, 396);
  FSource.Mode:=gmmSource;
  FSource.FontName:='lab-output';
  FDrafts[0]:=ALL_ELEMENTS;
  FDrafts[1]:='# Northern Lights'#10 +
    '## Day 3 / West coast'#10 +
    'Meet **by the pier** at *blue hour*.'#10 +
    '> Keep the horizon level.'#10#10 +
    '| Shot | Lens | Take |'#10 +
    '| :--- | :---: | ---: |'#10 +
    '| Lighthouse | 35 mm | 2 |'#10 +
    '| Fishing boats | 50 mm | 4 |'#10#10 +
    '- [x] Check the tide'#10 +
    '- [ ] Record ambient sound'#10 +
    'Open the [cue sheet](cue) for `Scene 08`.';
  Add(FSource);
  FPreview:=TGuiMarkdown.Create;
  FPreview.Bounds:=GuiRect(434, 54, 522, 396);
  FPreview.FontName:='body';
  FPreview.OnResolveFont:=AFonts.ResolveFont;
  FPreview.Mode:=gmmVisual;
  FPreview.RegisterImage('light', AResources.ImageDrawable('Lighthouse'), 232, 130.5);
  FPreview.RegisterImage('headland', AResources.ImageDrawable('Headland'), 232, 130.5);
  FPreview.OnLink:=Follow;
  Add(FPreview);
  FSource.OnChange:=Sync;
  FPreview.OnChange:=Sync;
  FStatus:=DemoLabel(Self, '', 16, 462, 934);
  FSamples.OnChange:=SwitchSample;
  SwitchSample(Self);
end;

procedure TTestLabMarkdown.SwitchSample(Sender: TGuiControl);
begin
  FSource.LoadText(FDrafts[FSamples.SelectedIndex]);
  FPreview.LoadText(FSource.Text);
  ListHeadings;
  SwitchMode(Self);
end;

procedure TTestLabMarkdown.ListHeadings;
var I: Integer;
    E: TGuiMarkdownElement;
begin
  FHeadings.Items.BeginUpdate;
  try
    FHeadings.Items.Clear;
    FHeadings.AddItem('Jump to heading');
    for I:=0 to FPreview.ElementCount - 1 do
    begin
      E:=FPreview.Elements[I];
      if E.Kind = gmkHeading then
        FHeadings.AddItem(Copy(FPreview.Text, E.ContentStart + 1, E.ContentStop - E.ContentStart));
    end;
  finally
    FHeadings.Items.EndUpdate;
  end;
  FHeadings.SelectedIndex:=0;
end;

procedure TTestLabMarkdown.JumpToHeading(Sender: TGuiControl);
var I, N, Line, Offset: Integer;
    E: TGuiMarkdownElement;
begin
  N:=FHeadings.SelectedIndex;
  if N <= 0 then Exit;
  for I:=0 to FPreview.ElementCount - 1 do
  begin
    E:=FPreview.Elements[I];
    if E.Kind <> gmkHeading then Continue;
    Dec(N);
    if N <> 0 then Continue;
    Line:=0;
    for Offset:=1 to E.Start do
      if FSource.Text[Offset] = #10 then Inc(Line);
    FSource.SetSelection(E.Start, E.Start);
    if FPreview.Mode = gmmElement then FPreview.SelectElement(I)
    else if FPreview.Mode <> gmmStatic then FPreview.SetSelection(E.ContentStart, E.ContentStart);
    FSource.ScrollY:=Line * FSource.LineHeight;
    FPreview.ScrollY:=FPreview.ElementRect(I).Top - FPreview.ElementRect(0).Top;
    Exit;
  end;
end;

procedure TTestLabMarkdown.Sync(Sender: TGuiControl);
var Other: TGuiMarkdown;
    Scroll: TGuiFloat;
begin
  if Sender = FSource then Other:=FPreview else Other:=FSource;
  FDrafts[FSamples.SelectedIndex]:=TGuiMarkdown(Sender).Text;
  Scroll:=Other.ScrollY;
  Other.LoadText(FDrafts[FSamples.SelectedIndex]);
  Other.ScrollY:=Scroll;
  ListHeadings;
end;

procedure TTestLabMarkdown.SwitchMode(Sender: TGuiControl);
begin
  case FModes.SelectedIndex of
    0: FPreview.Mode:=gmmStatic;
    1: FPreview.Mode:=gmmText;
    2: FPreview.Mode:=gmmElement;
    3: FPreview.Mode:=gmmVisual;
  end;
  case FPreview.Mode of
    gmmStatic: FStatus.Caption:='Edit the source on the left. The preview ignores clicks.';
    gmmText: FStatus.Caption:='Drag to select rendered text, press Ctrl+C to copy or follow a link.';
    gmmElement: FStatus.Caption:='Click a heading, paragraph or table row. Move between elements with the arrow keys.';
    gmmVisual: FStatus.Caption:='Select text and try Ctrl+B, Ctrl+I or Ctrl+E. Click a task to toggle it. Ctrl+click a link or footnote.';
  end;
end;

procedure TTestLabMarkdown.Follow(Sender: TGuiControl; const ATarget: String);
begin
  FStatus.Caption:='Link target "' + ATarget + '" received by the application.';
end;

end.
