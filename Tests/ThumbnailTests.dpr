program ThumbnailTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, PasSDL3.GUI.Types, PasSDL3.GUI.Controls, DataTestCanvas
  {$IFNDEF FPC}, Winapi.ActiveX, PasSDL3.GUI.Loader.XML{$ENDIF};

type
  TCaptionProbe = class(TDataTestCanvas)
    FTitle, FDetail: TGuiRect;
    FDetailColor: TGuiColor;
    procedure DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
      AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign); override;
  end;

procedure TCaptionProbe.DrawText(const AText: String; const ARect: TGuiRect; const AColor: TGuiColor;
  AHorizontalAlign: TGuiHorizontalTextAlign; AVerticalAlign: TGuiVerticalTextAlign);
begin
  if AText = 'Clip' then FTitle:=ARect;
  if (AText = 'Video') OR (AText = 'Edited') then
  begin
    FDetail:=ARect;
    FDetailColor:=AColor;
  end;
end;

procedure Check(OK: Boolean; const Msg: String);
begin
  if NOT OK then raise Exception.Create(Msg);
end;

{$IFNDEF FPC}
procedure CheckXml;
var
  Loader: TGuiXmlLoader;
  Parent: TGuiPanel;
  View: TGuiThumbnailList;
begin
  CoInitialize(nil);
  try
    Loader:=TGuiXmlLoader.Create;
    Parent:=TGuiPanel.Create;
    try
      View:=Loader.LoadFromString('<thumbnaillist subTextHeight="18" captionBesideImage="true">' +
        '<item caption="Clip" subText="Video"/></thumbnaillist>', Parent) AS TGuiThumbnailList;
      Check(View.CaptionBesideImage AND (View.SubTextHeight = 18) AND (View[0].SubText = 'Video'), 'XML details');
    finally
      Parent.Free;
      Loader.Free;
    end;
  finally
    CoUninitialize;
  end;
end;
{$ENDIF}

var
  Context: TGuiContext;
  Canvas: TCaptionProbe;
  Gallery: TGuiThumbnailList;
  R: TGuiRect;
  I: Integer;
begin
  {$IFNDEF FPC}CheckXml;{$ENDIF}
  Context:=TGuiContext.Create;
  Canvas:=TCaptionProbe.Create;
  try
    Context.Resize(280, 150);
    Gallery:=TGuiThumbnailList.Create;
    Context.Root.Add(Gallery);
    Gallery.Bounds:=GuiRect(0, 0, 280, 150);
    Gallery.ThumbnailWidth:=100;
    Gallery.ThumbnailHeight:=56;
    Gallery.AddItem('Clip', GuiEmptyDrawable).SubText:='Video';
    Gallery[0].SubTextColor:=GuiColor(91, 82, 73);
    for I:=1 to 5 do Gallery.AddItem(IntToStr(I), GuiEmptyDrawable);
    Context.UpdateLayout;
    Context.Paint(Canvas);
    Check((Gallery.ItemRect(0).Height = 82) AND (Canvas.FDetail.Height = 0), 'Default caption layout');
    Gallery.SubTextHeight:=18;
    Context.Paint(Canvas);
    R:=Gallery.ItemRect(0);
    Check((R.Height = 100) AND (Gallery.ItemRect(1).Top = R.Top) AND
      (Canvas.FTitle.Height > 0) AND (Canvas.FDetail.Top >= Canvas.FTitle.Top + Canvas.FTitle.Height) AND
      (Canvas.FDetailColor.R = 91), 'Distinct subtext line with item colour');
    Check((Gallery.ItemIndexAtPoint(GuiPoint(R.Left + 5, R.Top + 97)) = 0) AND
      (Gallery.ItemIndexAtPoint(GuiPoint(R.Left + 5, R.Top + 102)) = -1), 'Subtext is clickable, gap is empty');
    Gallery[0].SubText:='Edited';
    Canvas.FDetail:=GuiRect(0, 0, 0, 0);
    Context.Paint(Canvas);
    Check(Canvas.FDetail.Height > 0, 'Edits invalidate fitted subtext');
    Gallery.SelectedIndex:=5;
    Gallery.CaptionBesideImage:=True;
    R:=Gallery.ItemRect(5);
    Check((Gallery.SelectedIndex = 5) AND (Gallery.ScrollY = Gallery.MaxScrollY) AND
      (R.Top > Gallery.ItemRect(4).Top) AND (R.Height = 56) AND
      (Gallery.ItemIndexAtPoint(GuiPoint(R.Left + 180, R.Top + 40)) = 5), 'Selected row visible after switching');
    Gallery.SelectedIndex:=0;
    Context.Paint(Canvas);
    Check((Canvas.FTitle.Left > Gallery.ItemRect(0).Left + 100) AND
      (Canvas.FTitle.Left = Canvas.FDetail.Left) AND (Canvas.ClipDepth = 0), 'Both lines beside preview');
    Gallery.Padding:=GuiBox(0);
    R:=Gallery.ItemRect(0);
    Gallery.OverlayScrollBars:=True;
    Check((Gallery.ItemRect(0).Width > R.Width) AND (Gallery.ItemIndexAtPoint(GuiPoint(274, 25)) = -1),
      'Overlay widens thumbnail rows and keeps thumb presses out of tile hit testing');
    Gallery.CaptionBesideImage:=False;
    Gallery.ThumbnailWidth:=84;
    Gallery.SelectedIndex:=5;
    Check(Gallery.ItemRect(2).Top = Gallery.ItemRect(0).Top, 'Overlay permits a third tile per row');
    Gallery.OverlayScrollBars:=False;
    Check((Gallery.ItemRect(2).Top > Gallery.ItemRect(0).Top) AND (Gallery.ScrollY = Gallery.MaxScrollY),
      'Restoring the gutter reflows tiles and reveals the selected item');
    Writeln('PASS thumbnail captions, compact rows, hit testing and scrolling');
  finally
    Canvas.Free;
    Context.Free;
  end;
end.
