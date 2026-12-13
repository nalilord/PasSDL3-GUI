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

end.
