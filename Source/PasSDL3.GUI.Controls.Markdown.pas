unit PasSDL3.GUI.Controls.Markdown;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Grapheme,
  PasSDL3.GUI.Markdown, PasSDL3.GUI.Controls.Text, PasSDL3.GUI.Controls.RichText, PasSDL3.GUI.Controls.FontPicker;

type
  TGuiMarkdownMode = (gmmStatic, gmmText, gmmElement, gmmSource, gmmVisual);

  TGuiMarkdown = class(TGuiMemo)
  private type
    TPart = record
      FRun, FElement, FImage, FStart, FStop: Integer;
      FFont: String;
      FRect: TGuiRect;
      FCarets: TGuiCaretPositions;
    end;
    TImage = record
      FName: String;
      FDrawable: TGuiDrawable;
      FWidth, FHeight: TGuiFloat;
    end;
  private
    FMode: TGuiMarkdownMode;
    FOptions: TGuiMarkdownOptions;
    FDoc: TGuiMarkdownDocument;
    FMap: TGuiGraphemeMap;
    FImages: array of TImage;
    FParts: array of TPart;
    FRects: array of TGuiRect;
    FCount, FPressedPart, FLastCaret, FSelected, FFontSize: Integer;
    FHeight, FViewWidth, FViewHeight, FBarWidth, FLineSize: TGuiFloat;
    FKey: String;
    FDirty, FSelecting: Boolean;
    FOnLink: TGuiRichLinkEvent;
    FOnResolve: TGuiResolveFontEvent;
    procedure SetMode(AValue: TGuiMarkdownMode);
    procedure SetOptions(AValue: TGuiMarkdownOptions);
    procedure SetResolve(AValue: TGuiResolveFontEvent);
    procedure SetFontSize(AValue: Integer);
    procedure Rebuild;
    function GetPlainText: String;
    function GetElementCount: Integer;
    function GetElement(AIndex: Integer): TGuiMarkdownElement;
    function GetRun(AIndex: Integer): TGuiMarkdownRun;
    function FindImage(const AName: String): Integer;
    function ResolveFont(const E: TGuiMarkdownElement; const R: TGuiMarkdownRun): String;
    function EnsureLayout(ACanvas: TGuiCanvas): Boolean;
    function Layout(ACanvas: TGuiCanvas; AWidth: TGuiFloat; var AGuard: TGuiControl.TControlGuard): Boolean;
    procedure DrawPart(ACanvas: TGuiCanvas; AIndex, AStart, AStop: Integer);
    function ViewRect(const R: TGuiRect): TGuiRect;
    function Hit(const P: TGuiPoint; out APart: Integer): Integer;
    function CaretRect: TGuiRect;
    procedure Reveal;
    function Anchor: Integer;
    function CurrentElement: Integer;
    procedure NewLine;
    function VisualKey(var AEvent: TGuiEvent): Boolean;
    procedure ActivatePart(AIndex: Integer; AFollow: Boolean);
    function VisualReplace(AStart, AStop: Integer; const AText: String): Boolean;
  protected
    function DocumentHeight: TGuiFloat; override;
    function PointToCaretIndex(const APoint: TGuiPoint): Integer; override;
    procedure SetReadOnly(AValue: Boolean); override;
    procedure DeleteSelection; override;
    procedure DoChange; override;
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure LoadText(const AValue: String); override;
    procedure PrepareTextLayout(ACanvas: TGuiCanvas); override;
    function TextInputRect(ACanvas: TGuiCanvas): TGuiRect; override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    procedure RegisterImage(const AName: String; const ADrawable: TGuiDrawable; AWidth, AHeight: TGuiFloat);
    procedure ClearImages;
    function ElementRect(AIndex: Integer): TGuiRect;
    function RunRect(AIndex: Integer): TGuiRect;
    procedure SelectElement(AIndex: Integer);
    procedure SetPlainSelection(AAnchor, ACaret: Integer);
    function SelectedText: String; override;
    function InsertText(const AText: String): Boolean; override;
    function FormatSelection(AStyle: TGuiMarkdownStyle): Boolean;
    function FormatBlock(AKind: TGuiMarkdownKind; ALevel: Integer = 1): Boolean;
    function SetLink(const ATarget: String): Boolean;
    function ToggleTask(AIndex: Integer): Boolean;
    property Mode: TGuiMarkdownMode read FMode write SetMode;
    property Options: TGuiMarkdownOptions read FOptions write SetOptions;
    property PlainText: String read GetPlainText;
    property ElementCount: Integer read GetElementCount;
    property Elements[AIndex: Integer]: TGuiMarkdownElement read GetElement;
    property Runs[AIndex: Integer]: TGuiMarkdownRun read GetRun;
    property SelectedElement: Integer read FSelected;
    property OnLink: TGuiRichLinkEvent read FOnLink write FOnLink;
    property OnResolveFont: TGuiResolveFontEvent read FOnResolve write SetResolve;
    property FontSize: Integer read FFontSize write SetFontSize;
  end;

implementation

uses SysUtils, Math;

constructor TGuiMarkdown.Create;
begin
  inherited;
  Bounds:=GuiRect(0, 0, 500, 300);
  Padding:=GuiBox(14);
  WordWrap:=True;
  FFontSize:=15;
  FOptions:=[gmoTables, gmoTasks, gmoStrike, gmoAutoLinks, gmoImages, gmoLinks, gmoHighlight, gmoFootnotes];
  SetMode(gmmText);
  Rebuild;
end;

destructor TGuiMarkdown.Destroy;
begin
  FDoc.Free;
  inherited;
end;

procedure TGuiMarkdown.SetReadOnly(AValue: Boolean);
begin
  inherited SetReadOnly(AValue OR NOT (FMode IN [gmmSource, gmmVisual]));
end;

procedure TGuiMarkdown.SetMode(AValue: TGuiMarkdownMode);
begin
  if FMode = AValue then Exit;
  CancelComposition;
  FMode:=AValue;
  ReadOnly:=NOT (FMode IN [gmmSource, gmmVisual]);
  CanFocus:=FMode <> gmmStatic;
  TabStop:=CanFocus;
  UseDefaultPopup:=FMode IN [gmmText, gmmVisual, gmmSource];
  FPressedPart:=-1;
  FSelecting:=False;
  FSelected:=-1;
  FLastCaret:=-1;
  if FMode IN [gmmStatic, gmmElement] then ClearSelection
  else if (FMode = gmmVisual) AND Assigned(FDoc) AND NOT HasSelection then
    SetPlainSelection(FDoc.PlainOffset(CaretIndex), FDoc.PlainOffset(CaretIndex));
  InvalidateRows;
  InvalidateLayout;
end;

procedure TGuiMarkdown.SetOptions(AValue: TGuiMarkdownOptions);
begin
  if FOptions = AValue then Exit;
  FOptions:=AValue;
  Rebuild;
end;

procedure TGuiMarkdown.SetResolve(AValue: TGuiResolveFontEvent);
begin
  FOnResolve:=AValue;
  FDirty:=True;
end;

procedure TGuiMarkdown.SetFontSize(AValue: Integer);
begin
  FFontSize:=EnsureRange(AValue, 1, 256);
  FDirty:=True;
end;

procedure TGuiMarkdown.Rebuild;
var Doc: TGuiMarkdownDocument;
begin
  Doc:=TGuiMarkdownDocument.Create(Text, FOptions);
  FDoc.Free;
  FDoc:=Doc;
  FDirty:=True;
  FCount:=0;
  FRects:=nil;
  FLastCaret:=-1;
  FPressedPart:=-1;
  FSelecting:=False;
  FSelected:=-1;
end;

procedure TGuiMarkdown.LoadText(const AValue: String);
begin
  inherited;
  Rebuild;
end;

procedure TGuiMarkdown.DoChange;
begin
  Rebuild;
  inherited;
end;

function TGuiMarkdown.GetPlainText: String;
begin
  Result:=FDoc.PlainText;
end;

function TGuiMarkdown.GetElementCount: Integer;
begin
  Result:=FDoc.ElementCount;
end;

function TGuiMarkdown.GetElement(AIndex: Integer): TGuiMarkdownElement;
begin
  Result:=FDoc.Elements[AIndex];
end;

function TGuiMarkdown.GetRun(AIndex: Integer): TGuiMarkdownRun;
begin
  Result:=FDoc.Runs[AIndex];
end;

function TGuiMarkdown.FindImage(const AName: String): Integer;
var I: Integer;
begin
  for I:=0 to High(FImages) do
    if FImages[I].FName = AName then Exit(I);
  Result:=-1;
end;

procedure TGuiMarkdown.RegisterImage(const AName: String; const ADrawable: TGuiDrawable; AWidth, AHeight: TGuiFloat);
var I: Integer;
begin
  if (AName = '') OR (AWidth < 1) OR (AHeight < 1) OR IsNan(AWidth) OR IsNan(AHeight) OR IsInfinite(AWidth) OR IsInfinite(AHeight) then
    raise EArgumentException.Create('A Markdown image requires a name and positive dimensions');
  I:=FindImage(AName);
  if I < 0 then
  begin
    I:=Length(FImages);
    SetLength(FImages, I + 1);
  end;
  FImages[I].FName:=AName;
  FImages[I].FDrawable:=ADrawable;
  FImages[I].FWidth:=AWidth;
  FImages[I].FHeight:=AHeight;
  FDirty:=True;
end;

procedure TGuiMarkdown.ClearImages;
begin
  FImages:=nil;
  FCount:=0;
  FDirty:=True;
end;

function TGuiMarkdown.ResolveFont(const E: TGuiMarkdownElement; const R: TGuiMarkdownRun): String;
const
  SCALE: array[1..6] of Integer = (180, 155, 135, 120, 110, 100);
var Size: Integer;
begin
  Result:=FontName;
  if gmsCode IN R.Styles then Result:='mono';
  if Assigned(FOnResolve) then
  begin
    if Result = '' then Result:='body';
    Size:=FFontSize;
    if E.Kind = gmkHeading then Size:=Max(1, Size * SCALE[E.Level] DIV 100);
    Result:=FOnResolve(Result, Size, gmsBold IN R.Styles, gmsItalic IN R.Styles);
  end else
  if E.Kind = gmkHeading then Result:='large'
  else if gmsBold IN R.Styles then Result:='bold'
  else if gmsItalic IN R.Styles then Result:='italic';
end;

function TGuiMarkdown.DocumentHeight: TGuiFloat;
begin
  if FMode = gmmSource then Result:=inherited DocumentHeight else Result:=FHeight;
end;

function TGuiMarkdown.Layout(ACanvas: TGuiCanvas; AWidth: TGuiFloat; var AGuard: TGuiControl.TControlGuard): Boolean;
var Doc: TGuiMarkdownDocument;
    E: TGuiMarkdownElement;
    R: TGuiMarkdownRun;
    I, J, K, First, Col, ImageIndex, Start, Stop, Row: Integer;
    X, Y, H, Left, Right, Cell, Bottom, Top, FontHeight, W, Scale, Gap: TGuiFloat;
    Rows: TGuiTextRows;
    S: String;
  procedure FinishLine;
  var Index: Integer;
      Shift: TGuiFloat;
  begin
    Shift:=0;
    if Col > 0 then
      case E.Alignment[Col] of
        'C': Shift:=Max(0, (Right - X) / 2);
        'R': Shift:=Max(0, Right - X);
      end;
    for Index:=First to FCount - 1 do
    begin
      FParts[Index].FRect.Top:=Y + (H - FParts[Index].FRect.Height) / 2;
      FParts[Index].FRect.Left:=FParts[Index].FRect.Left + Shift;
    end;
    First:=FCount;
    Y:=Y + H + 3;
    Bottom:=Max(Bottom, Y);
    X:=Left;
    H:=0;
  end;
  procedure Append(AStart, AStop: Integer; AWidth, AHeight: TGuiFloat; const ACarets: TGuiCaretPositions);
  begin
    if (X > Left) AND (X + AWidth > Right) then FinishLine;
    if FCount = Length(FParts) then SetLength(FParts, Max(16, 2 * FCount));
    FParts[FCount].FElement:=I;
    FParts[FCount].FRun:=J;
    FParts[FCount].FImage:=ImageIndex;
    FParts[FCount].FStart:=AStart;
    FParts[FCount].FStop:=AStop;
    FParts[FCount].FFont:=ACanvas.FontName;
    FParts[FCount].FRect:=GuiRect(X, Y, AWidth, AHeight);
    FParts[FCount].FCarets:=ACarets;
    Inc(FCount);
    X:=X + AWidth;
    H:=Max(H, AHeight);
  end;
begin
  Result:=False;
  Doc:=FDoc;
  FCount:=0;
  Bottom:=0;
  SetLength(FRects, ElementCount);
  for I:=0 to ElementCount - 1 do
  begin
    E:=Elements[I];
    Gap:=0;
    if E.Kind IN [gmkTableHeader, gmkTableRow, gmkCode, gmkHeading, gmkQuote] then Gap:=3;
    Top:=Bottom;
    Y:=Top + Gap;
    H:=0;
    First:=FCount;
    Col:=0;
    Cell:=AWidth / Max(1, Length(E.Alignment));
    Left:=E.Indent * 15;
    if E.Kind IN [gmkTask, gmkList] then Left:=Left + (E.Level - 1) * 18;
    if E.Kind = gmkCode then Left:=10;
    Left:=Min(Left, AWidth / 2);
    Right:=AWidth;
    X:=Left;
    for J:=E.FirstRun to E.FirstRun + E.RunCount - 1 do
    begin
      R:=Runs[J];
      if R.Column <> Col then
      begin
        if First < FCount then FinishLine;
        Col:=R.Column;
        Left:=(Col - 1) * Cell + Min(7, Cell / 5);
        Right:=Col * Cell - Min(7, Cell / 5);
        X:=Left;
        Y:=Top + Gap;
      end;
      ACanvas.FontName:=ResolveFont(E, R);
      if NOT AGuard.Alive OR (FDoc <> Doc) then Exit;
      FontHeight:=Max(LineHeight, ACanvas.MeasureText('Mg').Height);
      ImageIndex:=-1;
      if gmsImage IN R.Styles then ImageIndex:=FindImage(R.Image);
      if (ImageIndex >= 0) OR (gmsMarker IN R.Styles) then
      begin
        W:=22;
        if ImageIndex >= 0 then
        begin
          Scale:=Min(1.0, Max(1, Right - Left) / FImages[ImageIndex].FWidth);
          W:=Scale * FImages[ImageIndex].FWidth;
          FontHeight:=Scale * FImages[ImageIndex].FHeight;
        end else
        if E.Kind = gmkRule then W:=AWidth
        else if E.Kind = gmkList then W:=Max(W, ACanvas.MeasureText(Copy(PlainText, R.PlainStart + 1, R.PlainStop - R.PlainStart)).Width);
        Append(R.PlainStart, R.PlainStop, W, FontHeight, nil);
        if E.Kind IN [gmkList, gmkTask] then Left:=Min(X, AWidth / 2);
        Continue;
      end;
      Start:=R.PlainStart;
      repeat
        Stop:=Start;
        while Stop < R.PlainStop do
        begin
          Inc(Stop);
          if PlainText[Stop] = ' ' then Break;
        end;
        S:=Copy(PlainText, Start + 1, Stop - Start);
        Rows:=GuiLayoutText(ACanvas, S, Max(1, Right - Left), True);
        for Row:=0 to High(Rows) do
        begin
          if Row > 0 then FinishLine;
          K:=Start + Rows[Row].StartIndex;
          Append(K, K + Rows[Row].TextLength, Rows[Row].Width, FontHeight, Rows[Row].CaretX);
        end;
        Start:=Stop;
      until Start >= R.PlainStop;
    end;
    if First < FCount then FinishLine;
    Bottom:=Bottom + Gap;
    FRects[I]:=GuiRect(0, Top, AWidth, Bottom - Top);
  end;
  FHeight:=Bottom;
  SetLength(FParts, FCount);
  Result:=True;
end;

procedure TGuiMarkdown.PrepareTextLayout(ACanvas: TGuiCanvas);
begin
  if FMode = gmmSource then inherited else EnsureLayout(ACanvas);
end;

function TGuiMarkdown.EnsureLayout(ACanvas: TGuiCanvas): Boolean;
var View: TGuiRect;
    Saved, Key: String;
    Guard: TControlGuard;
begin
  Result:=False;
  if NOT Assigned(ACanvas) then Exit;
  BeginGuard(Guard);
  View:=ScrollContentRect(False);
  Saved:=ACanvas.FontName;
  try
    ACanvas.FontName:=FontName;
    Key:=ACanvas.TextMetricsKey;
    if NOT FDirty AND (FViewWidth = View.Width) AND (FViewHeight = View.Height) AND
      (FBarWidth = ScrollContentRect(True).Width) AND (FLineSize = LineHeight) AND (FKey = Key) then Exit(True);
    FBarWidth:=ScrollContentRect(True).Width;
    if NOT Layout(ACanvas, Max(1, View.Width), Guard) then Exit;
    if (MaxScrollY > 0) AND (FBarWidth < View.Width) AND NOT Layout(ACanvas, Max(1, FBarWidth), Guard) then Exit;
    FViewWidth:=View.Width;
    FViewHeight:=View.Height;
    FLineSize:=LineHeight;
    FKey:=Key;
    FDirty:=False;
    ScrollY:=ScrollY;
    Result:=True;
  finally
    if Guard.Alive then EndGuard(Guard);
    ACanvas.FontName:=Saved;
  end;
end;

function TGuiMarkdown.ViewRect(const R: TGuiRect): TGuiRect;
var View: TGuiRect;
begin
  View:=GetContentRect;
  Result:=GuiRect(View.Left + R.Left, View.Top + R.Top - ScrollY, R.Width, R.Height);
end;

function TGuiMarkdown.ElementRect(AIndex: Integer): TGuiRect;
begin
  Result:=GuiRect(0, 0, 0, 0);
  if (AIndex >= 0) AND (AIndex < Length(FRects)) then Result:=ViewRect(FRects[AIndex]);
end;

function TGuiMarkdown.RunRect(AIndex: Integer): TGuiRect;
var I: Integer;
begin
  for I:=0 to FCount - 1 do
    if FParts[I].FRun = AIndex then Exit(ViewRect(FParts[I].FRect));
  Result:=GuiRect(0, 0, 0, 0);
end;

function TGuiMarkdown.Hit(const P: TGuiPoint; out APart: Integer): Integer;
var I, J, K, BestPart: Integer;
    R: TGuiRect;
    DX, DY, Distance, Best: TGuiFloat;
    Part: TPart;
begin
  Result:=0;
  APart:=-1;
  BestPart:=-1;
  Best:=MaxSingle;
  for I:=0 to FCount - 1 do
  begin
    R:=ViewRect(FParts[I].FRect);
    DX:=Max(0, Max(R.Left - P.X, P.X - R.Left - R.Width));
    DY:=Max(0, Max(R.Top - P.Y, P.Y - R.Top - R.Height));
    Distance:=DY * 1024 + DX;
    if Distance >= Best then Continue;
    Best:=Distance;
    BestPart:=I;
    if Distance = 0 then
    begin
      APart:=I;
      Break;
    end;
  end;
  if BestPart < 0 then Exit;
  Part:=FParts[BestPart];
  R:=ViewRect(Part.FRect);
  K:=Part.FStart;
  if Length(Part.FCarets) = 0 then
  begin
    if P.X >= R.Left + R.Width / 2 then K:=Part.FStop;
  end else
  while K < Part.FStop do
  begin
    J:=Min(Part.FStop, FMap.Next(PlainText, K));
    DX:=Part.FCarets[K - Part.FStart] + Part.FCarets[J - Part.FStart];
    if P.X < R.Left + DX / 2 then Break;
    K:=J;
  end;
  Result:=FDoc.SourceOffset(K, K = Part.FStart);
end;

function TGuiMarkdown.PointToCaretIndex(const APoint: TGuiPoint): Integer;
var I: Integer;
begin
  if FMode = gmmSource then Result:=inherited PointToCaretIndex(APoint) else Result:=Hit(APoint, I);
end;

function TGuiMarkdown.CaretRect: TGuiRect;
var I, K: Integer;
    Part: TPart;
begin
  Result:=ViewRect(GuiRect(0, 0, 1, LineHeight));
  K:=FDoc.PlainOffset(CaretIndex);
  for I:=0 to FCount - 1 do
  begin
    Part:=FParts[I];
    if (K > Part.FStop) OR ((K = Part.FStop) AND (I + 1 < FCount) AND (FParts[I + 1].FStart = K)) then Continue;
    Result:=ViewRect(Part.FRect);
    if Length(Part.FCarets) > 0 then Result.Left:=Result.Left + Part.FCarets[Max(0, K - Part.FStart)]
    else if K = Part.FStop then Result.Left:=Result.Left + Result.Width;
    Result.Width:=1;
    Break;
  end;
end;

procedure TGuiMarkdown.Reveal;
var R, B: TGuiRect;
begin
  if (FLastCaret = CaretIndex) OR (FCount = 0) then Exit;
  FLastCaret:=CaretIndex;
  R:=CaretRect;
  B:=GetContentRect;
  if R.Top < B.Top then ScrollY:=ScrollY + R.Top - B.Top
  else if R.Top + R.Height > B.Top + B.Height then ScrollY:=ScrollY + R.Top + R.Height - B.Top - B.Height;
end;

function TGuiMarkdown.TextInputRect(ACanvas: TGuiCanvas): TGuiRect;
begin
  if FMode = gmmSource then Exit(inherited TextInputRect(ACanvas));
  if NOT EnsureLayout(ACanvas) then Exit(GuiRect(0, 0, 0, 0));
  Reveal;
  Result:=CaretRect;
end;

procedure TGuiMarkdown.DrawPart(ACanvas: TGuiCanvas; AIndex, AStart, AStop: Integer);
var Part: TPart;
    R: TGuiMarkdownRun;
    E: TGuiMarkdownElement;
    B, Box: TGuiRect;
    C: TGuiColor;
    A, Z: Integer;
    X, W: TGuiFloat;
    S: String;
begin
  Part:=FParts[AIndex];
  B:=ViewRect(Part.FRect);
  R:=Runs[Part.FRun];
  E:=Elements[Part.FElement];
  if (gmsCode IN R.Styles) AND (E.Kind <> gmkCode) then
    ACanvas.FillRect(B, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.13));
  if gmsHighlight IN R.Styles then ACanvas.FillRect(B, GuiMixColor(Style.BackgroundColor, GuiColor(245, 180, 34), 0.42));
  A:=Max(AStart, Part.FStart);
  Z:=Min(AStop, Part.FStop);
  if (Z > A) AND (FMode <> gmmElement) then
  begin
    X:=0;
    W:=B.Width;
    if Length(Part.FCarets) <> 0 then
    begin
      X:=Part.FCarets[A - Part.FStart];
      W:=Part.FCarets[Z - Part.FStart] - X;
    end;
    ACanvas.DrawDrawable(Style.Selection, GuiRect(B.Left + X, B.Top, W, B.Height));
  end;
  C:=Style.TextColor;
  if (R.Target <> '') OR (gmsMarker IN R.Styles) then C:=Style.CheckedBorderColor;
  if NOT Enabled then C:=Style.DisabledTextColor;
  if Part.FImage >= 0 then
  begin
    ACanvas.DrawDrawable(FImages[Part.FImage].FDrawable, B);
    if Z > A then ACanvas.DrawBorder(B, 2, Style.CheckedBorderColor);
    Exit;
  end;
  if E.Kind = gmkRule then
  begin
    ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height / 2, B.Width, 1), Style.BorderColor);
    Exit;
  end;
  if (E.Kind = gmkTask) AND (gmsMarker IN R.Styles) then
  begin
    Box:=GuiRect(B.Left, B.Top + (B.Height - 15) / 2, 15, 15);
    ACanvas.DrawBorder(Box, 1, C);
    if Text[E.TaskOffset + 1] <> ' ' then ACanvas.DrawCheckMark(Box, C);
    Exit;
  end;
  ACanvas.FontName:=Part.FFont;
  S:=Copy(PlainText, Part.FStart + 1, Part.FStop - Part.FStart);
  ACanvas.DrawText(S, B, C);
  if R.Target <> '' then ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height - 1, B.Width, 1), C);
  if gmsStrike IN R.Styles then ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height / 2, B.Width, 1), C);
end;

procedure TGuiMarkdown.PaintSelf(ACanvas: TGuiCanvas);
var I, J, A, Z: Integer;
    E: TGuiMarkdownElement;
    B, View: TGuiRect;
    Saved: String;
    States: TGuiControlVisualStates;
begin
  if FMode = gmmSource then
  begin
    inherited;
    Exit;
  end;
  if NOT EnsureLayout(ACanvas) then Exit;
  if Focused AND (FMode <> gmmStatic) then Reveal;
  View:=GetContentRect;
  States:=[gcvsNormal];
  if Focused AND CanFocus then Include(States, gcvsFocused);
  if NOT Enabled then Include(States, gcvsDisabled);
  PaintField(ACanvas, AbsoluteBounds, States);
  A:=FDoc.PlainOffset(SelectionStart);
  Z:=FDoc.PlainOffset(SelectionEnd);
  if FMode = gmmStatic then Z:=A;
  Saved:=ACanvas.FontName;
  ACanvas.PushClipRect(View);
  try
    for I:=0 to High(FRects) do
    begin
      B:=ElementRect(I);
      if B.Top + B.Height < View.Top then Continue;
      if B.Top > View.Top + View.Height then Break;
      E:=Elements[I];
      if E.Kind IN [gmkCode, gmkTableHeader, gmkQuote] then
        ACanvas.FillRect(B, GuiMixColor(Style.BackgroundColor, Style.TextColor, 0.08));
      for J:=1 to E.Indent do
        ACanvas.FillRect(GuiRect(B.Left + 15 * (J - 1), B.Top, 3, B.Height), Style.CheckedBorderColor);
      if E.Alignment <> '' then
      begin
        ACanvas.DrawBorder(B, 1, Style.BorderColor);
        for J:=1 to Length(E.Alignment) - 1 do
          ACanvas.FillRect(GuiRect(B.Left + B.Width * J / Length(E.Alignment), B.Top, 1, B.Height), Style.BorderColor);
      end;
      if FSelected = I then ACanvas.DrawDrawable(Style.Selection, B);
    end;
    for I:=0 to FCount - 1 do
    begin
      B:=ViewRect(FParts[I].FRect);
      if (B.Top + B.Height >= View.Top) AND (B.Top <= View.Top + View.Height) then DrawPart(ACanvas, I, A, Z);
    end;
    if Focused AND NOT ReadOnly AND Enabled then
    begin
      B:=CaretRect;
      if CaretVisible then ACanvas.FillRect(B, Style.TextColor);
      if CompositionText <> '' then
      begin
        ACanvas.FontName:=Saved;
        B.Width:=ACanvas.MeasureText(CompositionText).Width;
        ACanvas.FillRect(B, Style.BackgroundColor);
        ACanvas.DrawText(CompositionText, B, Style.TextColor);
        ACanvas.FillRect(GuiRect(B.Left, B.Top + B.Height - 1, B.Width, 1), Style.TextColor);
      end;
    end;
  finally
    ACanvas.FontName:=Saved;
    ACanvas.PopClipRect;
  end;
  if MaxScrollY > 0 then PaintScrollBar(ACanvas, GetScrollBarRect, GetScrollThumbRect, goVertical, DraggingScrollBar, OverlayScrollBars);
end;

function TGuiMarkdown.Anchor: Integer;
begin
  if CaretIndex = SelectionStart then Result:=SelectionEnd else Result:=SelectionStart;
end;

procedure TGuiMarkdown.SelectElement(AIndex: Integer);
var E: TGuiMarkdownElement;
begin
  if FMode = gmmStatic then Exit;
  E:=Elements[AIndex];
  if FMode = gmmElement then FSelected:=AIndex;
  SetSelection(E.Start, E.Stop);
end;

procedure TGuiMarkdown.SetPlainSelection(AAnchor, ACaret: Integer);
begin
  if FMode = gmmStatic then Exit;
  AAnchor:=FMap.Boundary(PlainText, EnsureRange(AAnchor, 0, Length(PlainText)));
  ACaret:=FMap.Boundary(PlainText, EnsureRange(ACaret, 0, Length(PlainText)));
  if AAnchor = ACaret then
  begin
    AAnchor:=FDoc.SourceOffset(AAnchor, True);
    SetSelection(AAnchor, AAnchor);
  end else
  SetSelection(FDoc.SourceOffset(AAnchor, AAnchor < ACaret), FDoc.SourceOffset(ACaret, AAnchor > ACaret));
end;

function TGuiMarkdown.SelectedText: String;
var A, Z: Integer;
begin
  if FMode = gmmSource then Exit(inherited SelectedText);
  if FMode = gmmStatic then Exit('');
  A:=FDoc.PlainOffset(SelectionStart);
  Z:=FDoc.PlainOffset(SelectionEnd);
  Result:=Copy(PlainText, A + 1, Z - A);
end;

function TGuiMarkdown.VisualReplace(AStart, AStop: Integer; const AText: String): Boolean;
var Prefix, Suffix, Value: String;
    K: Integer;
begin
  if ReadOnly OR (FMode <> gmmVisual) then Exit(False);
  Value:=NormalizeText(AText);
  if AStart = AStop then
  begin
    K:=FDoc.PlainOffset(AStart);
    if AStart <> FDoc.SourceOffset(K, False) then AStart:=FDoc.SourceOffset(K, True);
    FDoc.PrepareInsertion(AStart, Value, Prefix, Suffix);
    AStop:=AStart;
  end else
  FDoc.BalanceSelection(AStart, AStop, Value <> '', Prefix, Suffix);
  if (AStart > AStop) OR ((AStart = AStop) AND (Value = '')) then Exit(False);
  K:=AStart + Length(Prefix) + Length(Value);
  if (AStart = AStop) AND (Value = #10) then Inc(K, Length(Suffix));
  Result:=ReplaceRange(AStart, AStop, Prefix + Value + Suffix, K, K);
end;

function TGuiMarkdown.InsertText(const AText: String): Boolean;
begin
  if FMode = gmmSource then Exit(inherited InsertText(AText));
  if AText = '' then Exit(False);
  if HasSelection then Result:=VisualReplace(SelectionStart, SelectionEnd, AText)
  else Result:=VisualReplace(CaretIndex, CaretIndex, AText);
end;

procedure TGuiMarkdown.DeleteSelection;
begin
  if FMode = gmmSource then inherited
  else if HasSelection then VisualReplace(SelectionStart, SelectionEnd, '');
end;

function TGuiMarkdown.FormatSelection(AStyle: TGuiMarkdownStyle): Boolean;
var A, B, N: Integer;
    Mark, S: String;
begin
  Result:=False;
  if ReadOnly OR NOT HasSelection then Exit;
  case AStyle of
    gmsBold: Mark:='**';
    gmsItalic: Mark:='*';
    gmsStrike: if gmoStrike IN FOptions then Mark:='~~' else Exit;
    gmsCode: Mark:='`';
    gmsHighlight: if gmoHighlight IN FOptions then Mark:='==' else Exit;
    else Exit;
  end;
  A:=SelectionStart;
  B:=SelectionEnd;
  if FMode = gmmVisual then
  begin
    A:=FDoc.SourceOffset(FDoc.PlainOffset(A), True);
    B:=FDoc.SourceOffset(FDoc.PlainOffset(B), False);
  end;
  while (A < B) AND (Text[A + 1] = ' ') do Inc(A);
  while (A < B) AND (Text[B] = ' ') do Dec(B);
  if A >= B then Exit;
  S:=Copy(Text, A + 1, B - A);
  if Pos(#10, S) > 0 then Exit;
  N:=Length(Mark);
  if (AStyle = gmsItalic) AND (A >= 2) AND (Copy(Text, A - 1, 2) = '**') AND
    (Copy(Text, B + 1, 2) = '**') AND ((A < 3) OR (Text[A - 2] <> '*')) then
    Exit(ReplaceRange(A, B, Mark + S + Mark, A + N, B + N));
  if (A >= N) AND (Copy(Text, A - N + 1, N) = Mark) AND (Copy(Text, B + 1, N) = Mark) then
    Result:=ReplaceRange(A - N, B + N, S, A - N, B - N)
  else Result:=ReplaceRange(A, B, Mark + S + Mark, A + N, B + N);
end;

function TGuiMarkdown.CurrentElement: Integer;
var I: Integer;
begin
  for I:=0 to ElementCount - 1 do
    if (CaretIndex >= Elements[I].Start) AND (CaretIndex <= Elements[I].Stop) then Exit(I);
  Result:=-1;
end;

procedure TGuiMarkdown.NewLine;
var I, K: Integer;
    E: TGuiMarkdownElement;
    Prefix: String;
begin
  if ReadOnly then Exit;
  I:=CurrentElement;
  if (I < 0) OR HasSelection then
  begin
    InsertText(#10);
    Exit;
  end;
  E:=Elements[I];
  if FDoc.PlainOffset(CaretIndex) <> FDoc.PlainOffset(E.Stop) then
  begin
    InsertText(#10);
    Exit;
  end;
  Prefix:='';
  if E.Kind IN [gmkTask, gmkList, gmkQuote] then
  begin
    if E.ContentStart = E.ContentStop then
    begin
      FormatBlock(gmkParagraph);
      Exit;
    end;
    Prefix:=Copy(Text, E.Start + 1, E.ContentStart - E.Start);
    if E.Kind = gmkTask then Prefix[E.TaskOffset - E.Start + 1]:=' ';
  end;
  K:=E.Stop + 1 + Length(Prefix);
  ReplaceRange(E.Stop, E.Stop, #10 + Prefix, K, K);
end;

function TGuiMarkdown.FormatBlock(AKind: TGuiMarkdownKind; ALevel: Integer): Boolean;
var Index, NewStart, Last: Integer;
    E: TGuiMarkdownElement;
    Prefix, Value: String;
begin
  Result:=False;
  Index:=CurrentElement;
  if ReadOnly OR (Index < 0) then Exit;
  E:=Elements[Index];
  if (E.Kind IN [gmkCode, gmkRule, gmkTableHeader, gmkTableRow, gmkFootnote]) OR
    (HasSelection AND ((SelectionStart < E.Start) OR (SelectionEnd > E.Stop))) then Exit;
  case AKind of
    gmkParagraph: Prefix:='';
    gmkHeading: Prefix:=StringOfChar('#', EnsureRange(ALevel, 1, 6)) + ' ';
    gmkQuote: Prefix:='> ';
    gmkList: Prefix:='- ';
    gmkTask: if gmoTasks IN FOptions then Prefix:='- [ ] ' else Exit;
    else Exit;
  end;
  Value:=Prefix + Copy(Text, E.ContentStart + 1, E.ContentStop - E.ContentStart);
  NewStart:=E.Start + Length(Prefix);
  Last:=E.Start + Length(Value);
  Result:=ReplaceRange(E.Start, E.Stop, Value, EnsureRange(NewStart + Anchor - E.ContentStart, NewStart, Last),
    EnsureRange(NewStart + CaretIndex - E.ContentStart, NewStart, Last));
end;

function TGuiMarkdown.SetLink(const ATarget: String): Boolean;
var A, B, K: Integer;
    LabelText, Value: String;
begin
  Result:=False;
  if ReadOnly OR NOT HasSelection OR NOT (gmoLinks IN FOptions) OR (Pos(#10, ATarget) > 0) OR (Pos(#13, ATarget) > 0) then Exit;
  A:=SelectionStart;
  B:=SelectionEnd;
  LabelText:=Copy(Text, A + 1, B - A);
  if Pos(#10, LabelText) > 0 then Exit;
  if NOT FDoc.ExpandLink(A, B) AND (ATarget = '') then Exit;
  K:=A;
  Value:=LabelText;
  if ATarget <> '' then
  begin
    Value:='[' + LabelText + '](' + StringReplace(ATarget, ' ', '%20', [rfReplaceAll]) + ')';
    Inc(K);
  end;
  Result:=ReplaceRange(A, B, Value, K, K + Length(LabelText));
end;

function TGuiMarkdown.ToggleTask(AIndex: Integer): Boolean;
var Offset: Integer;
    C: Char;
begin
  Offset:=Elements[AIndex].TaskOffset;
  if ReadOnly OR (Offset < 0) then Exit(False);
  if Text[Offset + 1] = ' ' then C:='x' else C:=' ';
  Result:=ReplaceRange(Offset, Offset + 1, C, Anchor, CaretIndex);
end;

function TGuiMarkdown.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var I: Integer;
begin
  if FMode = gmmSource then Exit(inherited MouseCursorAt(APoint));
  if (FMode = gmmStatic) OR ((MaxScrollY > 0) AND GuiRectContains(GetScrollBarRect, APoint)) then Exit(gmcArrow);
  Hit(APoint, I);
  if (I >= 0) AND ((Runs[FParts[I].FRun].Target <> '') OR ((FMode = gmmVisual) AND
    (Elements[FParts[I].FElement].Kind = gmkTask) AND (gmsMarker IN Runs[FParts[I].FRun].Styles))) then Exit(gmcHand);
  if FMode = gmmElement then Result:=gmcArrow else Result:=gmcText;
end;

procedure TGuiMarkdown.ActivatePart(AIndex: Integer; AFollow: Boolean);
var R: TGuiMarkdownRun;
    I: Integer;
    Target: String;
begin
  R:=Runs[FParts[AIndex].FRun];
  I:=FParts[AIndex].FElement;
  if (FMode = gmmVisual) AND (Elements[I].Kind = gmkTask) AND (gmsMarker IN R.Styles) then
  begin
    ToggleTask(I);
    Exit;
  end;
  Target:=R.Target;
  if NOT AFollow OR (Target = '') then Exit;
  if (gmoFootnotes IN FOptions) AND (Copy(Target, 1, 4) = '#fn-') then
    for I:=0 to ElementCount - 1 do
      if Elements[I].ID = Target then
      begin
        ScrollY:=FRects[I].Top;
        Exit;
      end;
  if Assigned(FOnLink) then FOnLink(Self, Target);
end;

function TGuiMarkdown.VisualKey(var AEvent: TGuiEvent): Boolean;
var A, B, K, N, I: Integer;
    Ctrl, Shift, Back: Boolean;
    R: TGuiRect;
    P: TGuiPoint;
    Delta: TGuiFloat;
begin
  Result:=True;
  Ctrl:=gemCtrl IN AEvent.Modifiers;
  Shift:=gemShift IN AEvent.Modifiers;
  if Ctrl AND NOT ReadOnly then
    case AEvent.KeyCode of
      48: Exit(FormatBlock(gmkParagraph));
      49..54: Exit(FormatBlock(gmkHeading, AEvent.KeyCode - 48));
      66, 98: Exit(FormatSelection(gmsBold));
      73, 105: Exit(FormatSelection(gmsItalic));
      83, 115: if Shift then Exit(FormatSelection(gmsStrike));
      69, 101: Exit(FormatSelection(gmsCode));
    end;
  if FMode = gmmElement then
  begin
    case AEvent.KeyCode of
      $40000052: I:=Max(0, FSelected - 1);
      $40000051: I:=Min(ElementCount - 1, FSelected + 1);
      $4000004A: I:=0;
      $4000004D: I:=ElementCount - 1;
      65, 97: Exit(Ctrl);
      67, 99: Exit(False);
      27:
      begin
        FSelected:=-1;
        ClearSelection;
        Exit;
      end;
      $40000050, $4000004F: Exit(True);
      else Exit(False);
    end;
    if ElementCount > 0 then SelectElement(I);
    Exit;
  end;
  A:=FDoc.PlainOffset(Anchor);
  K:=FDoc.PlainOffset(CaretIndex);
  N:=Length(PlainText);
  case AEvent.KeyCode of
    8, 127, $40000050, $4000004F:
    begin
      Back:=(AEvent.KeyCode = 8) OR (AEvent.KeyCode = $40000050);
      B:=K;
      if Back then
      begin
        if Ctrl then
        begin
          while (B > 0) AND (PlainText[B] <= ' ') do B:=FMap.Previous(PlainText, B);
          while (B > 0) AND (PlainText[B] > ' ') do B:=FMap.Previous(PlainText, B);
        end else
        B:=FMap.Previous(PlainText, K);
      end else
      if Ctrl then
      begin
        while (B < N) AND (PlainText[B + 1] > ' ') do B:=FMap.Next(PlainText, B);
        while (B < N) AND (PlainText[B + 1] <= ' ') do B:=FMap.Next(PlainText, B);
      end else
      B:=FMap.Next(PlainText, K);
      // Images, task markers and decoded entities are indivisible in the preview.
      B:=FDoc.PlainOffset(FDoc.SourceOffset(B, NOT Back));
      if (AEvent.KeyCode = 8) OR (AEvent.KeyCode = 127) then
      begin
        if HasSelection then DeleteSelection
        else if B <> K then VisualReplace(FDoc.SourceOffset(Min(B, K), True), FDoc.SourceOffset(Max(B, K), False), '');
        Exit;
      end;
      if HasSelection AND NOT Shift then
      begin
        if Back then B:=Min(A, K) else B:=Max(A, K);
      end;
      if NOT Shift then
      begin
        B:=FDoc.SourceOffset(B, NOT Back);
        SetSelection(B, B);
      end else
      SetPlainSelection(A, B);
    end;
    $40000051, $40000052, $4000004A, $4000004D, $4000004B, $4000004E:
    begin
      R:=CaretRect;
      P:=GuiPoint(R.Left, R.Top + R.Height / 2);
      Delta:=R.Height + 4;
      if (AEvent.KeyCode = $4000004B) OR (AEvent.KeyCode = $4000004E) then Delta:=GetContentRect.Height;
      case AEvent.KeyCode of
        $40000051, $4000004E: P.Y:=P.Y + Delta;
        $40000052, $4000004B: P.Y:=P.Y - Delta;
        $4000004A: P.X:=GetContentRect.Left;
        $4000004D: P.X:=GetContentRect.Left + GetContentRect.Width;
      end;
      B:=Hit(P, I);
      if Ctrl AND (AEvent.KeyCode = $4000004A) then B:=0;
      if Ctrl AND (AEvent.KeyCode = $4000004D) then B:=Length(Text);
      if Shift then SetSelection(Anchor, B) else SetSelection(B, B);
    end;
    13: NewLine;
    else Result:=False;
  end;
end;

procedure TGuiMarkdown.HandleEvent(var AEvent: TGuiEvent);
var I, K, Down: Integer;
    Guard: TControlGuard;
    Follow: Boolean;
begin
  if FMode = gmmSource then
  begin
    inherited;
    Exit;
  end;
  if NOT Enabled then Exit;
  if AEvent.Kind IN [gekBlur, gekCancel] then
  begin
    FPressedPart:=-1;
    FSelecting:=False;
    CancelComposition;
  end;
  if HandleScrollEvent(AEvent) then Exit;
  if FMode = gmmStatic then Exit;
  if (AEvent.Kind = gekKeyDown) AND (CompositionText = '') then
  begin
    if VisualKey(AEvent) then
    begin
      AEvent.Handled:=True;
      Exit;
    end;
  end;
  if AEvent.Kind IN [gekMouseDown, gekMouseMove, gekMouseUp] then
  begin
    BeginGuard(Guard);
    try
      HandleControlEvent(AEvent);
      if NOT Guard.Alive then Exit;
      if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
      begin
        AEvent.Handled:=True;
        CancelComposition;
        FSelecting:=True;
        K:=Hit(AEvent.Position, FPressedPart);
        if FMode = gmmElement then
        begin
          for I:=0 to High(FRects) do
            if GuiRectContains(ElementRect(I), AEvent.Position) then
            begin
              SelectElement(I);
              Break;
            end;
        end else
        if gemShift IN AEvent.Modifiers then SetSelection(Anchor, K)
        else SetSelection(K, K);
      end else
      if (AEvent.Kind = gekMouseMove) AND FSelecting AND (FMode <> gmmElement) then
      begin
        AEvent.Handled:=True;
        SetSelection(Anchor, Hit(AEvent.Position, I));
        Reveal;
      end else
      if (AEvent.Kind = gekMouseUp) AND (AEvent.Button = gmbLeft) AND FSelecting then
      begin
        FSelecting:=False;
        Down:=FPressedPart;
        FPressedPart:=-1;
        K:=Hit(AEvent.Position, I);
        if FMode <> gmmElement then SetSelection(Anchor, K);
        if (I >= 0) AND (Down = I) AND ((FMode = gmmElement) OR (NOT HasSelection AND (K = CaretIndex))) then
        begin
          AEvent.Handled:=True;
          Follow:=(FMode <> gmmVisual) OR (gemCtrl IN AEvent.Modifiers);
          ActivatePart(I, Follow);
        end;
      end;
    finally
      if Guard.Alive then EndGuard(Guard);
    end;
    Exit;
  end;
  HandleEditEvent(AEvent);
end;

end.
