unit PasSDL3.GUI.Controls.RichText;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  PasSDL3.GUI.Types, PasSDL3.GUI.Core, PasSDL3.GUI.Renderer.Canvas, PasSDL3.GUI.Grapheme;

type
  TGuiRichLinkEvent = procedure(Sender: TGuiControl; const ATarget: String) of object;

  TGuiRichText = class(TGuiControl)
  private type
    TSpan = record
      FStart, FStop: Integer;
      FFont, FLink: String;
      FColor: TGuiColor;
      FUnderline: Boolean;
      FImage: TGuiDrawable;
      FWidth, FHeight: TGuiFloat;
    end;
    TFragment = record
      FSpan, FStart, FStop: Integer;
      FRect: TGuiRect;
      FCarets: TGuiCaretPositions;
    end;
  private
    FSpans: array of TSpan;
    FParts: array of TFragment;
    FCount, FAnchor, FCaret, FPressed: Integer;
    FText, FKey: String;
    FMap: TGuiGraphemeMap;
    FDirty, FSelecting, FDragging: Boolean;
    FWidth, FHeight, FScrollWidth, FScroll, FContentHeight, FStartY, FStartScroll: TGuiFloat;
    FOnLink: TGuiRichLinkEvent;
    function GetCount: Integer;
    function GetSelectedText: String;
    function GetMaxScroll: TGuiFloat;
    procedure SetScroll(AValue: TGuiFloat);
    procedure Layout(ACanvas: TGuiCanvas; AWidth: TGuiFloat);
    function PartRect(I: Integer): TGuiRect;
    function Track: TGuiRect;
    function Thumb: TGuiRect;
    function Hit(const P: TGuiPoint; out ASpan: Integer): Integer;
    procedure Reveal;
  protected
    function MeasureBody(ACanvas: TGuiCanvas; AWidth: TGuiFloat): TGuiFloat;
    procedure DrawBody(ACanvas: TGuiCanvas; const View: TGuiRect);
    procedure PaintSelf(ACanvas: TGuiCanvas); override;
  public
    constructor Create; override;
    procedure Clear; override;
    function AddText(const AText: String; const AFont: String = ''): Integer;
    function AddSpan(const AText, AFont: String; const AColor: TGuiColor; const ALink: String = ''; AUnderline: Boolean = False): Integer;
    function AddImage(const AImage: TGuiDrawable; AWidth, AHeight: TGuiFloat; const AAlt: String = ''): Integer;
    procedure SetSelection(AAnchor, ACaret: Integer);
    procedure SelectAll;
    function SpanRect(AIndex: Integer): TGuiRect;
    procedure HandleEvent(var AEvent: TGuiEvent); override;
    function MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor; override;
    property PlainText: String read FText;
    property SpanCount: Integer read GetCount;
    property SelectedText: String read GetSelectedText;
    property ScrollY: TGuiFloat read FScroll write SetScroll;
    property MaxScrollY: TGuiFloat read GetMaxScroll;
    property OnLink: TGuiRichLinkEvent read FOnLink write FOnLink;
  end;

implementation

uses SysUtils, Math, PasSDL3.GUI.Clipboard;

constructor TGuiRichText.Create;
begin
  inherited;
  CanFocus:=True;
  TabStop:=True;
  Bounds:=GuiRect(0, 0, 440, 240);
  Padding:=GuiBox(14);
  Clear;
end;

procedure TGuiRichText.Clear;
begin
  inherited;
  FText:='';
  FSpans:=nil;
  FParts:=nil;
  FCount:=0;
  FAnchor:=0;
  FCaret:=0;
  FPressed:=-1;
  FSelecting:=False;
  FDragging:=False;
  FContentHeight:=0;
  FScroll:=0;
  FDirty:=True;
end;

function TGuiRichText.GetCount: Integer;
begin
  Result:=Length(FSpans);
end;

function TGuiRichText.AddText(const AText, AFont: String): Integer;
begin
  Result:=AddSpan(AText, AFont, GuiColor(0, 0, 0, 0));
end;

function TGuiRichText.AddSpan(const AText, AFont: String; const AColor: TGuiColor; const ALink: String; AUnderline: Boolean): Integer;
begin
  Result:=SpanCount;
  SetLength(FSpans, Result + 1);
  FSpans[Result].FStart:=Length(FText);
  FText:=FText + StringReplace(StringReplace(AText, #13#10, #10, [rfReplaceAll]), #13, #10, [rfReplaceAll]);
  FSpans[Result].FStop:=Length(FText);
  FSpans[Result].FFont:=AFont;
  FSpans[Result].FColor:=AColor;
  FSpans[Result].FLink:=ALink;
  FSpans[Result].FUnderline:=AUnderline OR (ALink <> '');
  FDirty:=True;
end;

function TGuiRichText.AddImage(const AImage: TGuiDrawable; AWidth, AHeight: TGuiFloat; const AAlt: String): Integer;
begin
  if IsNan(AWidth) OR IsNan(AHeight) OR IsInfinite(AWidth) OR IsInfinite(AHeight) OR (AWidth < 1) OR (AHeight < 1) then
    raise EArgumentException.Create('Image dimensions must be positive');
  if AAlt = '' then Result:=AddText('[image]') else Result:=AddText(AAlt);
  FSpans[Result].FImage:=AImage;
  FSpans[Result].FWidth:=AWidth;
  FSpans[Result].FHeight:=AHeight;
end;

function TGuiRichText.GetSelectedText: String;
begin
  Result:=Copy(FText, Min(FAnchor, FCaret) + 1, Abs(FCaret - FAnchor));
end;

procedure TGuiRichText.SetSelection(AAnchor, ACaret: Integer);
begin
  FAnchor:=FMap.Boundary(FText, EnsureRange(AAnchor, 0, Length(FText)));
  FCaret:=FMap.Boundary(FText, EnsureRange(ACaret, 0, Length(FText)));
end;

procedure TGuiRichText.SelectAll;
begin
  SetSelection(0, Length(FText));
end;

function TGuiRichText.GetMaxScroll: TGuiFloat;
begin
  Result:=Max(0, FContentHeight - ScrollContentRect(False).Height);
end;

procedure TGuiRichText.SetScroll(AValue: TGuiFloat);
begin
  FScroll:=EnsureRange(AValue, 0.0, MaxScrollY);
end;

function TGuiRichText.Track: TGuiRect;
begin
  Result:=VerticalScrollTrack(AbsoluteBounds);
end;

function TGuiRichText.Thumb: TGuiRect;
begin
  Result:=GuiVerticalScrollThumbRect(GuiScrollLane(Track, Style.ClassicEdges), ScrollContentRect(True).Height, FContentHeight, FScroll);
end;

procedure TGuiRichText.Layout(ACanvas: TGuiCanvas; AWidth: TGuiFloat);
var I, A, B, First, K: Integer;
    X, Y, H, W, Height, Scale: TGuiFloat;
    Span: TSpan;
    Saved: String;
    Metrics: TGuiSize;
  procedure NewLine;
  var Index: Integer;
  begin
    for Index:=First to FCount - 1 do
      FParts[Index].FRect.Top:=Y + (H - FParts[Index].FRect.Height) / 2;
    First:=FCount;
    X:=0;
    Y:=Y + H + 5;
    H:=0;
  end;
  procedure AppendPart;
  var P, J, Next: Integer;
      Extent: TGuiFloat;
  begin
    if (X > 0) AND (X + W > AWidth) then NewLine;
    if Length(FParts) <= FCount then SetLength(FParts, Max(16, 2 * FCount));
    FParts[FCount].FSpan:=I;
    FParts[FCount].FStart:=A;
    FParts[FCount].FStop:=B;
    FParts[FCount].FRect:=GuiRect(X, Y, W, Height);
    SetLength(FParts[FCount].FCarets, B - A + 1);
    FParts[FCount].FCarets[0]:=0;
    P:=A;
    while P < B do
    begin
      if Span.FWidth > 0 then Next:=B else Next:=Min(B, FMap.Next(FText, P));
      if Next = B then Extent:=W else Extent:=ACanvas.MeasureText(Copy(FText, A + 1, Next - A)).Width;
      for J:=P + 1 to Next do FParts[FCount].FCarets[J - A]:=Extent;
      P:=Next;
    end;
    X:=X + W;
    H:=Max(H, Height);
    Inc(FCount);
  end;
begin
  Saved:=ACanvas.FontName;
  X:=0;
  Y:=0;
  H:=0;
  FCount:=0;
  First:=0;
  try
    for I:=0 to High(FSpans) do
    begin
      Span:=FSpans[I];
      A:=Span.FStart;
      B:=Span.FStop;
      if Span.FWidth > 0 then
      begin
        Scale:=Min(1.0, AWidth / Span.FWidth);
        W:=Span.FWidth * Scale;
        Height:=Span.FHeight * Scale;
        AppendPart;
        Continue;
      end;
      ACanvas.FontName:=Span.FFont;
      if Span.FFont = '' then ACanvas.FontName:=Saved;
      Height:=Max(1, ACanvas.MeasureText('Mg').Height);
      while A < Span.FStop do
      begin
        if FText[A + 1] = #10 then
        begin
          H:=Max(H, Height);
          NewLine;
          Inc(A);
          Continue;
        end;
        B:=A;
        repeat
          K:=Min(Span.FStop, FMap.Next(FText, B));
          Metrics:=ACanvas.MeasureText(Copy(FText, A + 1, K - A));
          if (B > A) AND (Metrics.Width > AWidth) then Break;
          B:=K;
          W:=Metrics.Width;
        until (B >= Span.FStop) OR (FText[B] = ' ') OR (FText[B + 1] = #10);
        AppendPart;
        A:=B;
      end;
    end;
    if First < FCount then NewLine;
    FContentHeight:=Y;
  finally
    ACanvas.FontName:=Saved;
  end;
end;

function TGuiRichText.PartRect(I: Integer): TGuiRect;
var R: TGuiRect;
begin
  R:=ScrollContentRect(False);
  Result:=FParts[I].FRect;
  Result.Left:=R.Left + Result.Left;
  Result.Top:=R.Top + Result.Top - FScroll;
end;

function TGuiRichText.SpanRect(AIndex: Integer): TGuiRect;
var I: Integer;
begin
  for I:=0 to FCount - 1 do
    if FParts[I].FSpan = AIndex then Exit(PartRect(I));
  Result:=GuiRect(0, 0, 0, 0);
end;

function TGuiRichText.Hit(const P: TGuiPoint; out ASpan: Integer): Integer;
var I, J, K: Integer;
    R: TGuiRect;
    DX, DY, Distance, Best: TGuiFloat;
begin
  Result:=0;
  ASpan:=-1;
  Best:=MaxSingle;
  for I:=0 to FCount - 1 do
  begin
    R:=PartRect(I);
    DX:=Max(0, Max(R.Left - P.X, P.X - R.Left - R.Width));
    DY:=Max(0, Max(R.Top - P.Y, P.Y - R.Top - R.Height));
    Distance:=DY * 1024 + DX;
    if Distance >= Best then Continue;
    Best:=Distance;
    if Distance = 0 then ASpan:=FParts[I].FSpan;
    K:=FParts[I].FStart;
    if FSpans[FParts[I].FSpan].FWidth > 0 then
    begin
      if P.X >= R.Left + R.Width / 2 then K:=FParts[I].FStop;
    end
    else
      while K < FParts[I].FStop do
      begin
        J:=Min(FParts[I].FStop, FMap.Next(FText, K));
        DX:=FParts[I].FCarets[K - FParts[I].FStart] + FParts[I].FCarets[J - FParts[I].FStart];
        if P.X < R.Left + DX / 2 then Break;
        K:=J;
      end;
    Result:=K;
    if Distance = 0 then Exit;
  end;
end;

procedure TGuiRichText.Reveal;
var I: Integer;
    R, B: TGuiRect;
begin
  B:=ScrollContentRect(False);
  for I:=0 to FCount - 1 do
    if FCaret <= FParts[I].FStop then
    begin
      R:=PartRect(I);
      if R.Top < B.Top then SetScroll(FScroll + R.Top - B.Top)
      else if R.Top + R.Height > B.Top + B.Height then SetScroll(FScroll + R.Top + R.Height - B.Top - B.Height);
      Exit;
    end;
end;

function TGuiRichText.MeasureBody(ACanvas: TGuiCanvas; AWidth: TGuiFloat): TGuiFloat;
begin
  if FDirty OR (FWidth <> AWidth) OR (FKey <> ACanvas.TextMetricsKey) then
  begin
    Layout(ACanvas, Max(1, AWidth));
    FDirty:=False;
    FKey:=ACanvas.TextMetricsKey;
    FWidth:=AWidth;
    FHeight:=-1;
  end;
  Result:=FContentHeight;
end;

procedure TGuiRichText.DrawBody(ACanvas: TGuiCanvas; const View: TGuiRect);
var I, A, B: Integer;
    R: TGuiRect;
    X, W: TGuiFloat;
    Span: TSpan;
    C: TGuiColor;
    Saved: String;
begin
  Saved:=ACanvas.FontName;
  ACanvas.PushClipRect(View);
  try
    for I:=0 to FCount - 1 do
    begin
      R:=FParts[I].FRect;
      R.Left:=R.Left + View.Left;
      R.Top:=R.Top + View.Top - FScroll;
      if R.Top + R.Height < View.Top then Continue;
      if R.Top > View.Top + View.Height + R.Height then Continue;
      Span:=FSpans[FParts[I].FSpan];
      A:=Max(FParts[I].FStart, Min(FAnchor, FCaret));
      B:=Min(FParts[I].FStop, Max(FAnchor, FCaret));
      if B > A then
      begin
        X:=FParts[I].FCarets[A - FParts[I].FStart];
        W:=FParts[I].FCarets[B - FParts[I].FStart] - X;
        ACanvas.DrawDrawable(Style.Selection, GuiRect(R.Left + X, R.Top, W, R.Height));
      end;
      if Span.FWidth > 0 then
      begin
        ACanvas.DrawDrawable(Span.FImage, R);
        if B > A then ACanvas.DrawBorder(R, 2, Style.CheckedBorderColor);
        Continue;
      end;
      C:=Span.FColor;
      if C.A = 0 then C:=Style.TextColor;
      if NOT Enabled then C:=Style.DisabledTextColor;
      ACanvas.FontName:=Span.FFont;
      if Span.FFont = '' then ACanvas.FontName:=Saved;
      ACanvas.DrawText(Copy(FText, FParts[I].FStart + 1, FParts[I].FStop - FParts[I].FStart), R, C);
      if Span.FUnderline then ACanvas.FillRect(GuiRect(R.Left, R.Top + R.Height - 1, R.Width, 1), C);
    end;
  finally
    ACanvas.FontName:=Saved;
    ACanvas.PopClipRect;
  end;
end;

procedure TGuiRichText.PaintSelf(ACanvas: TGuiCanvas);
var View: TGuiRect;
begin
  View:=ScrollContentRect(False);
  if FDirty OR (FWidth <> View.Width) OR (FHeight <> View.Height) OR
    (FScrollWidth <> ScrollContentRect(True).Width) OR (FKey <> ACanvas.TextMetricsKey) then
  begin
    Layout(ACanvas, Max(1, View.Width));
    FScrollWidth:=ScrollContentRect(True).Width;
    if (MaxScrollY > 0) AND (FScrollWidth < View.Width) then Layout(ACanvas, Max(1, FScrollWidth));
    FDirty:=False;
    FKey:=ACanvas.TextMetricsKey;
    FWidth:=View.Width;
    FHeight:=View.Height;
  end;
  SetScroll(FScroll);
  View:=ScrollContentRect(MaxScrollY > 0);
  ACanvas.DrawSurface(Style.Background, AbsoluteBounds, Style.CornerRadius);
  DrawControlBorder(ACanvas, AbsoluteBounds, Style.BorderColor);
  DrawBody(ACanvas, View);
  if MaxScrollY > 0 then PaintScrollBar(ACanvas, Track, Thumb, goVertical, FDragging, OverlayScrollBars);
  if Focused AND FocusVisible then GuiPaintFocusIndicator(ACanvas, AbsoluteBounds, Style);
end;

function TGuiRichText.MouseCursorAt(const APoint: TGuiPoint): TGuiMouseCursor;
var I: Integer;
begin
  if (MaxScrollY > 0) AND GuiRectContains(Track, APoint) then Exit(gmcArrow);
  Hit(APoint, I);
  if (I >= 0) AND (FSpans[I].FLink <> '') then Result:=gmcHand else Result:=gmcText;
end;

procedure TGuiRichText.HandleEvent(var AEvent: TGuiEvent);
var I, K, A: Integer;
    P: TGuiPoint;
    Target: String;
begin
  if AEvent.Kind IN [gekCancel, gekBlur] then
  begin
    FSelecting:=False;
    FDragging:=False;
  end;
  if NOT Enabled then Exit;
  P:=AEvent.Position;
  if (AEvent.Kind = gekMouseDown) AND (AEvent.Button = gmbLeft) then
  begin
    AEvent.Handled:=True;
    if (MaxScrollY > 0) AND GuiRectContains(Track, P) then
    begin
      if Style.ClassicEdges AND NOT GuiRectContains(Thumb, P) then
      begin
        SetScroll(FScroll + GuiScrollStep(Track, Thumb, P, 18, ScrollContentRect(True).Height));
        Exit;
      end;
      if NOT GuiRectContains(Thumb, P) then SetScroll(FScroll + Sign(P.Y - Thumb.Top) * ScrollContentRect(True).Height);
      FStartY:=P.Y;
      FStartScroll:=FScroll;
      FDragging:=True;
      Exit;
    end;
    K:=Hit(P, FPressed);
    if gemShift IN AEvent.Modifiers then SetSelection(FAnchor, K) else SetSelection(K, K);
    FSelecting:=True;
    Exit;
  end;
  if (AEvent.Kind = gekMouseMove) AND (FSelecting OR FDragging) then
  begin
    AEvent.Handled:=True;
    if FDragging then SetScroll(FStartScroll + GuiScrollOffsetFromThumbDelta(P.Y - FStartY,
      GuiScrollLane(Track, Style.ClassicEdges).Height, Thumb.Height, MaxScrollY))
    else
    begin
      SetSelection(FAnchor, Hit(P, I));
      Reveal;
    end;
    Exit;
  end;
  if (AEvent.Kind = gekMouseUp) AND (FSelecting OR FDragging) then
  begin
    AEvent.Handled:=True;
    FDragging:=False;
    if NOT FSelecting then Exit;
    FSelecting:=False;
    SetSelection(FAnchor, Hit(P, I));
    if (FCaret = FAnchor) AND (I >= 0) AND (FPressed = I) AND Assigned(FOnLink) then
    begin
      Target:=FSpans[I].FLink;
      if Target <> '' then FOnLink(Self, Target);
    end;
    Exit;
  end;
  if AEvent.Kind = gekMouseWheel then
  begin
    SetScroll(FScroll - AEvent.Delta.Y * 52);
    AEvent.Handled:=MaxScrollY > 0;
    Exit;
  end;
  if AEvent.Kind = gekKeyDown then
  begin
    K:=FCaret;
    AEvent.Handled:=True;
    case AEvent.KeyCode of
      65, 97: if gemPrimary IN AEvent.Modifiers then SelectAll else AEvent.Handled:=False;
      67, 99: if gemPrimary IN AEvent.Modifiers then GuiClipboardSetText(SelectedText) else AEvent.Handled:=False;
      $40000050, $4000004F, $4000004A, $4000004D:
      begin
        case AEvent.KeyCode of
          $40000050: K:=FMap.Previous(FText, K);
          $4000004F: K:=FMap.Next(FText, K);
          $4000004A: K:=0;
          $4000004D: K:=Length(FText);
        end;
        A:=K;
        if gemShift IN AEvent.Modifiers then A:=FAnchor;
        SetSelection(A, K);
        Reveal;
      end;
    else
      AEvent.Handled:=False;
    end;
    if AEvent.Handled then Exit;
  end;
  inherited;
end;

end.
