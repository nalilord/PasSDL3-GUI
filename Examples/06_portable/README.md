# Field notes

[Examples](../../README.md) · [Native callbacks, Android and Apple](Native.md) · [Window ownership and safe areas](../../Docs/DEVELOPER_GUIDE.md#portable-layout-and-resources) · [Platform evidence](../../Docs/PasSDL3-GUI-Cross-Platform-Guide.md#test-evidence)

Choose a lake view, edit its note and press **Save notes**. The journal remembers
all twelve entries and the selected view at the last save. Scroll with the wheel,
drag the scrollbar or swipe over the previews. **Menu** lets you restore the
original text of one entry. Closing with unsaved edits asks before discarding them.
Use Ctrl+S or Command+S to save. Back dismisses a popup, dialog or active
keyboard before requesting a close.

[![Field notes with thumbnail navigation and an editable observation](../../Docs/images/portable-field-notes.png)](../../Docs/images/portable-field-notes.png)

The [compact layout](../../Docs/images/portable-compact.png) moves the list above
the editor. The header keeps both commands visible. Pictures give way to the
editor when space is tight.

## Build and launch

Follow the [native library setup](../../README.md#quick-start) first. Use one of
these pairs from the repository root. The build helper copies `Portable.assets`
beside the executable.

```sh
bash build-wsl-generic.sh Examples/06_portable/Portable.dpr Linux64
./Bin/Linux64/Portable

bash build-wsl-generic.sh Examples/06_portable/Portable.dpr Linux64 delphi
./Bin/Linux64-Delphi/Portable

BDS_VERSION=37.0 bash build-wsl-generic.sh Examples/06_portable/Portable.dpr Win64
./Bin/Win64/Portable.exe
```

| Switch or environment variable | Behavior |
| --- | --- |
| `-compact` | Start at 360 × 640 instead of 1040 × 720. Resize at any time. |
| `-borrowed` | Let the launcher own the window and renderer and attach PSG to the renderer. The launcher remains responsible for scale, presentation and teardown. |
| `PSG_PORTABLE_DATA` | Directory for `Lake.notes`. Defaults to SDL's private preferences path for PasSDL3-GUI / FieldNotes. |
| `PSG_PORTABLE_ASSETS` | Parent directory of `Portable.assets/`. Defaults to the SDL application resource location. |
| `PSG_PORTABLE_CAPTURE` | Render one hidden frame to the specified PNG file, then exit. |

## Package Field notes

Run the [packager](../../Tools/package-portable-desktop.sh) from the root of
a checkout with the binding submodule initialized. It stages the application,
assets, runtime libraries and licences in one directory, extracts the archive
to a temporary path with spaces, runs two processes and checks that the
installation is unchanged. Output goes to `Bin/Releases` with SHA-256 files.
Set `PSG_RELEASE_DIR` to choose another directory.

```sh
# Windows x64 from WSL. The script downloads the pinned DLLs and notices.
BDS_VERSION=37.0 bash Tools/package-portable-desktop.sh Win64

# Linux. Build SDL once in a new private prefix.
bash Tools/prepare-linux-sdl.sh
DELPHI_DEFINES=SDL3_PEN_3_4_18 bash Tools/package-portable-desktop.sh Linux64 fpc
DELPHI_DEFINES=SDL3_PEN_3_4_18 bash Tools/package-portable-desktop.sh Linux64 delphi
```

The Windows build needs Delphi, WSL interop, curl, zip and unzip. On Linux,
use a glibc system with CMake, Ninja, a C compiler, pkg-config, FreeType,
HarfBuzz, X11, Wayland and OpenGL development headers. The [CI
workflow](../../.github/workflows/quality.yml) lists Ubuntu packages.
The [SDL build](../../Tools/prepare-linux-sdl.sh) verifies SDL 3.4.20 and
SDL3_ttf 3.2.2 archives. To use a different installation, set `PSG_SDL_PREFIX`
to a prefix with the same library and licence layout. Match the pen layout
definition to the [SDL headers](../../Docs/PasSDL3-GUI-Cross-Platform-Guide.md#binding-results).
Delphi also requires the [Linux SDK](../../Docs/DEVELOPER_GUIDE.md#delphi-linux-x86-64).

To install, extract the whole archive. Follow [QuickStart.txt](QuickStart.txt)
inside the application folder. The Linux packages resolve both SDL libraries
relative to the executable. Install the system FreeType and HarfBuzz runtimes,
graphics drivers and, for Delphi, ICU. The x86-64 runs used Ubuntu 24.04 or
newer glibc. The FPC packages also need the X11 client library, even on
Wayland. For a native ARM64 package use `LinuxARM64 fpc` and an ARM64 SDL
prefix. The extracted ARM64 archive passed under QEMU with a Debian 13
userspace. The Windows ZIP and Linux archives are unsigned samples.

To exercise keyboard shortcuts against an external clipboard on a private
X server, install Xvfb, xauth, openbox, xclip and xdotool. Pass one or both
extracted executables. With two, the second build also opens the first save.

```sh
bash Tests/check-portable-x11.sh /tmp/FieldNotes-Linux64/FieldNotes \
  /tmp/FieldNotes-Linux64-Delphi/FieldNotes
```

## How it works

[Portable.App](Portable.App.pas) builds the controls in Pascal. It uses a single
window for the list, editor, popup and confirmation dialog, with no XML dependency.
[Portable.dpr](Portable.dpr) initializes SDL, dispatches events and presents each
frame. Both entry points register the SDL clipboard provider. The
[callback launcher](Native.md) shares that UI and saves a dirty entry after
500 ms without an edit.
The journal saves edits before suspension, releases the atlas on low memory
or a renderer reset and restores the pictures from its assets on the next
drawable frame. It frees its textures and fonts before the launcher detaches PSG.

The journal reads [Liberation Sans](Portable.assets/OFL.txt) directly from bytes.
Keep the font and its licence with the application. Missing illustrations and
theme data fall back to a text list and the built-in light palette. A missing
font produces a startup error. The twelve original views share one PNG atlas.

[Portable.Store](Portable.Store.pas) writes a complete temporary file before
rotating the previous save to `.bak`. Each note is limited to 1 MiB of UTF-8.
A failed write leaves edits in memory. An invalid or missing main file can be
recovered from the backup. A replacement keeps a damaged original under
`.damaged`. Use a separate data folder for each running instance.

## Verify the installed files

`-self-test` uses a temporary journal and checks scrolling, taps, mouse clicks,
four render scales, Unicode editing, a popup, modal dismissal, saving, recovery,
keyboard dismissal, suspension, renderer loss, portrait resizing and detach.
To test a **second process**, supply a fresh
directory and keep it for `-verify-restart`. The normal test runner does both.

```sh
export PSG_PORTABLE_TEST_DIR="$(mktemp -d)"
export SDL_VIDEODRIVER=dummy
./Bin/Linux64/Portable -self-test
./Bin/Linux64/Portable -verify-restart
```

On Linux the [isolation check](../../Tests/check-portable-linux.sh) uses
`bubblewrap`, binutils, `ldd` and user namespaces. It starts the app with a
read-only install, an empty home, the runtime objects and no system fonts.
For a real display, first build [the suite](../../Tests/run-tests.sh) and then
run the matching session check from a shell connected to that display.

```sh
bash Tests/check-portable-linux.sh Linux64 fpc
bash Tests/run-tests.sh Linux64 fpc
bash Tests/run-linux-session.sh wayland Linux64 fpc
bash Tests/run-linux-session.sh x11 Linux64 fpc
```

Use `delphi` in place of `fpc` to check the Delphi Linux build. The session
runner requires the requested driver and reports the actual renderer. A WSLg
X11 session exercises XWayland. Native desktop and device checks are tracked
separately in the platform guide.
