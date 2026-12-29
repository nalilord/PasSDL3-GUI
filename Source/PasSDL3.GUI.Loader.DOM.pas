unit PasSDL3.GUI.Loader.DOM;

{ Opt-in XML startup for standalone Delphi programs. Include this unit in the
  program uses clause. Hosts with an existing DOM or COM apartment can keep
  their own initialization. Neither the loader nor the GUI facade imports it. }

interface

implementation

{$IFDEF MSWINDOWS}
uses
  Winapi.ActiveX, System.Win.ComObj;

initialization
  OleCheck(CoInitialize(nil));

finalization
  CoUninitialize;
{$ELSE}
uses
  Xml.xmldom, Xml.omnixmldom;

initialization
  DefaultDOMVendor:=sOmniXmlVendor;
{$ENDIF}

end.
