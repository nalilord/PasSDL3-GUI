unit PasSDL3.GUI.Controls.FontPicker;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Controls.Text,
  PasSDL3.GUI.Controls.Lists, PasSDL3.GUI.Controls.Buttons;

type
  TGuiResolveFontEvent = function(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean): String of object;

  TGuiFontPicker = class(TGuiContainer)
  private
    FFamily: TGuiComboBox;
    FSize: TGuiSpinEdit;
    FStyles: TGuiSegmentedButton;
    FPreviewText, FPreviewFont: String;
    FResolve: TGuiResolveFontEvent;
    FOnChange: TGuiNotifyEvent;
    FSync: Boolean;
    function GetFamily: String;
    function GetPointSize: Integer;
    function GetBold: Boolean;
    function GetItalic: Boolean;
    procedure SetResolve(AValue: TGuiResolveFontEvent);
    procedure RefreshPreview;
    procedure Changed(Sender: TGuiControl);
  protected
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    function AddFamily(const AName: String): Integer;
    procedure SelectFont(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean);
    procedure Arrange(const ABounds: TGuiRect); override;
    property Family: String read GetFamily;
    property PointSize: Integer read GetPointSize;
    property Bold: Boolean read GetBold;
    property Italic: Boolean read GetItalic;
    property PreviewText: String read FPreviewText write FPreviewText;
    property PreviewFont: String read FPreviewFont;
    property FamilyBox: TGuiComboBox read FFamily;
    property SizeEdit: TGuiSpinEdit read FSize;
    property StyleButtons: TGuiSegmentedButton read FStyles;
    property OnResolveFont: TGuiResolveFontEvent read FResolve write SetResolve;
    property OnChange: TGuiNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses SysUtils, Math;

constructor TGuiFontPicker.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 400, 126);
  FPreviewText:='The quick brown fox';
  FFamily:=TGuiComboBox.Create;
  FFamily.OnSelect:=Changed;
  Add(FFamily);
  FSize:=TGuiSpinEdit.Create;
  FSize.MaxValue:=144;
  FSize.MinValue:=6;
  FSize.Value:=18;
  FSize.OnChange:=Changed;
  Add(FSize);
  FStyles:=TGuiSegmentedButton.Create;
  FStyles.MultiSelect:=True;
  FStyles.AddItem('B');
  FStyles.AddItem('I');
  FStyles.Selected[0]:=False;
  FStyles.OnChange:=Changed;
  Add(FStyles);
end;

function TGuiFontPicker.GetFamily: String;
begin
  Result:=FFamily.Text;
end;

function TGuiFontPicker.GetPointSize: Integer;
begin
  Result:=FSize.Value;
end;

function TGuiFontPicker.GetBold: Boolean;
begin
  Result:=FStyles.Selected[0];
end;

function TGuiFontPicker.GetItalic: Boolean;
begin
  Result:=FStyles.Selected[1];
end;

function TGuiFontPicker.AddFamily(const AName: String): Integer;
begin
  if Trim(AName) = '' then raise EArgumentException.Create('A font family needs a name');
  Result:=FFamily.Items.IndexOf(AName);
  if Result >= 0 then Exit;
  Result:=FFamily.AddItem(AName);
  if Result = 0 then FFamily.SelectedIndex:=0;
end;

procedure TGuiFontPicker.SetResolve(AValue: TGuiResolveFontEvent);
begin
  FResolve:=AValue;
  RefreshPreview;
end;

procedure TGuiFontPicker.RefreshPreview;
begin
  FPreviewFont:=Family;
  if Assigned(FResolve) AND (Family <> '') then FPreviewFont:=FResolve(Family, PointSize, Bold, Italic);
end;

procedure TGuiFontPicker.Changed(Sender: TGuiControl);
begin
  if FSync then Exit;
  RefreshPreview;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TGuiFontPicker.SelectFont(const AFamily: String; ASize: Integer; ABold, AItalic: Boolean);
var I: Integer;
begin
  I:=FFamily.Items.IndexOf(AFamily);
  if (I < 0) OR (ASize < FSize.MinValue) OR (ASize > FSize.MaxValue) then raise EArgumentException.Create('Unknown family or invalid size');
  FSync:=True;
  try
    FFamily.SelectedIndex:=I;
    FSize.Value:=ASize;
    FStyles.Selected[0]:=ABold;
    FStyles.Selected[1]:=AItalic;
  finally
    FSync:=False;
  end;
  Changed(Self);
end;

procedure TGuiFontPicker.Arrange(const ABounds: TGuiRect);
var W, SW, BW: TGuiFloat;
begin
  W:=Max(0, ABounds.Width - 32);
  SW:=Min(92, W * 0.3);
  BW:=Min(88, W * 0.28);
  FFamily.Bounds:=GuiRect(8, 8, W - SW - BW, 32);
  FSize.Bounds:=GuiRect(W - SW - BW + 16, 8, SW, 32);
  FStyles.Bounds:=GuiRect(W - BW + 24, 8, BW, 32);
  inherited;
end;

procedure TGuiFontPicker.PaintSelf(ACanvas: TGuiCanvas);
var R: TGuiRect;
    Saved: String;
begin
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  R:=GuiInflateRect(AbsoluteBounds, GuiBoxLTRB(8, 48, 8, 8));
  if (R.Width <= 0) OR (R.Height <= 0) then Exit;
  ACanvas.FillRoundedRect(R, 3, GuiMixColor(Style.BackgroundColor, Style.BorderColor, 0.45));
  Saved:=ACanvas.FontName;
  ACanvas.PushClipRect(R);
  try
    ACanvas.FontName:=FPreviewFont;
    ACanvas.DrawText(FPreviewText, R, Style.TextColor, ghtaCenter);
  finally
    ACanvas.FontName:=Saved;
    ACanvas.PopClipRect;
  end;
end;

end.
