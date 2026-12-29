program AssetTests;

{$IFDEF FPC}
  {$MODE DELPHI}
{$ELSE}
  {$APPTYPE CONSOLE}
{$ENDIF}

uses
  SysUtils, Classes, SDL3, PasSDL3.GUI.Assets.SDL3,
  PasSDL3.GUI.Theme, PasSDL3.GUI.Theme.Files;

type
  TShortReads = class(TMemoryStream)
    FReads: Integer;
    function Read(var Buffer; Count: LongInt): LongInt; override;
  end;

function TShortReads.Read(var Buffer; Count: LongInt): LongInt;
begin
  Inc(FReads);
  if Count > 2 then Count:=2;
  Result:=inherited Read(Buffer, Count);
end;

procedure Check(AOK: Boolean; const AName: String);
begin
  if NOT AOK then raise Exception.Create(AName);
  WriteLn('PASS: ', AName);
end;

procedure CheckStreams;
const
  Data: array[0..8] of Byte = ($EF, $BB, $BF, $43, $61, $66, $C3, $A9, $21);
var
  Stream: TShortReads;
  Encoded: UTF8String;
  Bytes: TBytes;
  Rejected: Boolean;

  function Rejects(ALength, ALimit: Integer): Boolean;
  begin
    Stream.Position:=0;
    try
      GuiReadStreamBytes(Stream, ALength, ALimit);
      Result:=False;
    except
      on E: EReadError do Result:=True;
    end;
  end;

begin
  Stream:=TShortReads.Create;
  try
    Check(Length(GuiReadStreamBytes(Stream)) = 0, 'empty input');
    Stream.WriteBuffer(Data, SizeOf(Data));
    Stream.Position:=0;
    Bytes:=GuiReadStreamBytes(Stream, SizeOf(Data));
    Check((Stream.FReads >= 5) AND (Length(Bytes) = SizeOf(Data)) AND CompareMem(@Data, @Bytes[0], Length(Bytes)),
      'read short chunks to completion and leave ownership with the caller');
    Encoded:=UTF8String(GuiUtf8Text(Bytes));
    Check((Length(Encoded) = 6) AND CompareMem(@Data[3], @Encoded[1], 6), 'decode UTF-8 and skip the BOM');
    Encoded:=UTF8String(GuiUtf8Text(Bytes, False));
    Check((Length(Encoded) = 9) AND CompareMem(@Data, @Encoded[1], 9), 'preserve an initial Unicode character inside a document');
    Stream.Position:=3;
    Check(Length(GuiReadStreamBytes(Stream)) = 6, 'read from the current stream position without seeking');
    Check(Rejects(10, 32) AND Rejects(8, 32), 'reject short and oversized declared data');
    Check(Rejects(-1, 8), 'cap a stream with unknown length');
    SetLength(Bytes, 7);
    Rejected:=False;
    try
      GuiUtf8Text(Bytes);
    except
      on E: EReadError do Rejected:=True;
    end;
    Check(Rejected, 'reject a truncated UTF-8 sequence');
  finally
    Stream.Free;
  end;
end;

procedure CheckAssets;
var
  Rejected: Boolean;
  Bytes: TBytes;
  Theme, Base: TGuiTheme;
  Name: String;
begin
  Name:=ExtractFileName(ParamStr(0));
  Rejected:=False;
  try
    GuiReadAsset(Name, '', 1);
  except
    on E: EReadError do Rejected:=True;
  end;
  Check(Rejected, 'reject an oversized SDL asset');
  Bytes:=GuiReadAsset(Name);
  Check(Length(Bytes) > 1024, 'reopen a bundled file through SDL base path after an error');
  Rejected:=False;
  try
    GuiReadAsset('missing/../file');
  except
    on E: EArgumentException do Rejected:=True;
  end;
  Check(Rejected, 'reject parent paths in bundle names');
  Rejected:=False;
  try
    GuiReadAsset('psg-test-missing.asset');
  except
    on E: EReadError do Rejected:=True;
  end;
  Check(Rejected, 'report a missing SDL asset');
  Base:=GuiDarkTheme;
  Theme:=GuiLoadThemeFromString('[Colors]' + #10 + 'PrimaryAccent=#10A3F2' + #10 + '[Metrics]' + #10 + 'ItemHeight=37.5', Base);
  Check((Theme.PrimaryAccent.R = 16) AND (Theme.PrimaryAccent.G = 163) AND (Theme.Metrics.ItemHeight = 37.5) AND
    (Theme.Text.R = Base.Text.R), 'load a theme from memory and keep the base defaults');
end;

begin
  CheckStreams;
  CheckAssets;
end.
