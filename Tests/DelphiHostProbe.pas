unit DelphiHostProbe;

{ Compile the same imports as an application, including Delphi's optional form loader.
  A successful unit build does not require a linker, SDK or target runtime. }

interface

uses
  PasSDL3.GUI,
  PasSDL3.GUI.Host.SDL3,
  PasSDL3.GUI.Window,
  PasSDL3.GUI.Loader.Form,
  Portable.App,
  Portable.Callbacks;

implementation

end.
