unit PasSDL3.GUI.DevTools.Resources;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF}

interface

uses
  Classes, PasSDL3.GUI.Resources, PasSDL3.GUI.Fonts.SDLTTF;

{ One-shot metadata snapshot. Texture handles are borrowed, never dereferenced
  or retained. The catalog and font collection can be freed after the call. }
procedure GuiDescribeResources(ACatalog: TGuiResourceCatalog; AFonts: TGuiSDLTTFFontCollection;
  ADefault: TGuiSDLTTFFontRenderer; ALines: TStrings);

implementation

uses
  SysUtils, PasSDL3.GUI.Types;

procedure GuiDescribeResources(ACatalog: TGuiResourceCatalog; AFonts: TGuiSDLTTFFontCollection;
  ADefault: TGuiSDLTTFFontRenderer; ALines: TStrings);
var
  Textures: TList;
  I, Index: Integer;
  Region: TGuiResourceRegion;
  R: TGuiRect;
  procedure DescribeFont(const AName: String; Font: TGuiSDLTTFFontRenderer);
  begin
    if NOT Assigned(Font) then Exit;
    ALines.Add(Format('%s    %.1f pt    %d entries    %d / %d KiB    %d hits    %d misses',
      [AName, Font.Spec.PointSize, Font.CacheCount, Font.CacheBytes DIV 1024, Font.CacheLimit DIV 1024, Font.CacheHits, Font.CacheMisses]));
  end;
begin
  ALines.Clear;
  Textures:=TList.Create;
  try
    if Assigned(ACatalog) then
      for I:=0 to ACatalog.RegionCount - 1 do
      begin
        Region:=ACatalog.Regions[I];
        R:=Region.SourceRect;
        Index:=Textures.IndexOf(Region.Texture);
        if (Index < 0) AND Assigned(Region.Texture) then Index:=Textures.Add(Region.Texture);
        ALines.Add(Format('Texture %d     %s    %.0f, %.0f    %.0f x %.0f',
          [Index + 1, Region.Name, R.Left, R.Top, R.Width, R.Height]));
      end;
    ALines.Insert(0, Format('%d textures    %d registered regions', [Textures.Count, ALines.Count]));
  finally
    Textures.Free;
  end;
  if Assigned(AFonts) then
  begin
    if NOT Assigned(ADefault) then ADefault:=AFonts.DefaultFont;
    for I:=0 to AFonts.Count - 1 do DescribeFont(AFonts.Names[I], AFonts.FindFont(AFonts.Names[I]));
  end;
  DescribeFont('Default', ADefault);
end;

end.
