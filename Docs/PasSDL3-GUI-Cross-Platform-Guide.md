# Cross-platform implementation plan

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Developer guide](DEVELOPER_GUIDE.md) · [Framework roadmap](FRAMEWORK_ROADMAP.md) · [Test evidence](#test-evidence)

**Start with Delphi on Linux x86-64.** A temporary build already ran Test Lab there, including its XML tests.
The first change belongs in [SDL3-for-Pascal](https://github.com/nalilord/SDL3-for-Pascal).
The Delphi control tree compiled for all six additional targets we tried. The pinned SDL bindings blocked every full host build.
The most serious finding is an application binary interface (ABI) error. On those targets, two types that should occupy four bytes actually occupy eight. Even a successful build could read input events at the wrong offsets.

**Goal** — Run the same Pascal UI on desktop and mobile, with one control tree, one renderer interface and a small platform-specific startup layer.
Preserve existing Windows and Linux APIs, themes, game loops and borrowed renderers. An application should be able to use PSG without FMX, a desktop window manager or the XML loader.

## Where we stand

Audit of PSG `bfe5c317` with `Lib/SDL3` at `0f457bfe`, 27 December 2026. Only the first two rows have repository test runners.
The experiments below used disposable copies. They made no changes to the shipped bindings or runtime.

| Target and compiler | Result with the pinned sources | Best evidence so far | Next proof required |
| --- | --- | --- | --- |
| Windows x64, Delphi 37 | Passed | 121 programs built and ran, Test Lab 2,006/2,006 | Keep green on every change |
| Linux x86-64, FPC 3.2.2 | Passed | 116 programs built and ran, Test Lab 1,750/1,750 | Real X11 and Wayland sessions |
| Linux x86-64, Delphi 37 | Missing `X` unit | Linked and ran with temporary binding and DOM changes, Test Lab 2,006/2,006 | Reproducible build and packaged desktop run |
| Linux ARM64, FPC | Untried | Existing Linux script uses the host compiler | Native ARM64 build, ABI checks and device run |
| macOS ARM64 and x86-64, Delphi 37 | Missing C aliases in `SDL3_ttf` | Unit compilation after temporary binding fixes on both targets | Link, bundle and launch on each architecture |
| Android ARM64, Delphi 37 | Missing library constant and invalid declarations | Unit compilation after temporary binding fixes | Load Pascal code from an installed APK |
| iOS device ARM64 and simulator ARM64, Delphi 37 | Same `SDL3_ttf` failure as macOS | Unit compilation after temporary binding fixes on both targets | Link each slice, launch in Simulator and on a signed device |
| macOS, Android and iOS, FPC | Untried | No build or packaging evidence | Prove each toolchain separately after the first native host works |

All suite runs above used SDL's dummy video driver. A compiled unit establishes Pascal source compatibility only.
A target earns a support claim after a clean build, a packaged launch outside the checkout and [interactive validation](#release-checklist) on the named OS and architecture.

## Delivery order

| Step | Deliverable | Depends on | Main risk |
| --- | --- | --- | --- |
| [1](#1-fix-and-test-the-bindings) | Verified C and Pascal layouts and imports | Existing pin | Silent event corruption |
| [2](#2-ship-a-reproducible-delphi-linux-build) | Delphi Linux runner with XML | 1 | Linker inputs, runtime libraries and DOM selection |
| [3](#3-build-one-portable-reference-application) | One reusable sample and host contracts | 1, test first on existing desktops | Scaling twice or losing application-owned state |
| [4](#4-qualify-linux-desktops-and-arm64) | X11, Wayland and native FPC ARM64 evidence | 2, 3 | Compositor rules and hardware |
| [5](#5-package-macos) | Launchable macOS application | 1, 3, Mac with Xcode | Library discovery, signing and input conventions |
| [6](#6-add-a-mobile-lifecycle-and-input-path) | Optional mobile startup and recovery path | 3 | Event lifetime, suspension and renderer loss |
| [7](#7-run-on-android) | Android ARM64 APK | 1, 6, SDK/NDK and phone | Native entry point and Java integration |
| [8](#8-run-on-ios) | iOS simulator and device builds | 1, 6, Xcode and device | Entry point, linking and provisioning |

Work through the table in order by default. Steps 4 and 5 can proceed independently when hardware is available.
The two mobile ports share step 6. [FPC XML support](#independent-work) can progress separately from all native launches.

## 1. Fix and test the bindings

**First pull request** — Work in the binding repository. Keep the existing submodule pinned until the corrected revision is available upstream, as described in [Contributing](../CONTRIBUTING.md).

- [ ] Add failing compile probes for `SDL3`, `SDL3_ttf` and the fixed-width types. Compare Pascal `SizeOf` and field offsets with a C helper built against **matching** SDL headers for each target. Keep the current Windows and FPC paths in the matrix.
- [ ] In `units/ctypes.inc`, give Delphi `cint32`, `cuint32` and `DWord` explicit 32-bit widths. Use a pointer-sized unsigned type for `csize_t` in the same patch. Audit signedness, pointer aliases, C `long`, enum widths, alignment and callback calling conventions. [Delphi integer widths vary by platform](https://docwiki.embarcadero.com/RADStudio/Florence/en/Simple_Types_%28Delphi%29).
- [ ] Separate Delphi and FPC imports in `SDL3.pas` and `SDL3_ttf.pas`. Preserve the FPC X11 dependencies where required. Import `SDL3` for the Delphi Apple TTF branch. Provide valid Android declarations and library names. Test the actual exported names at link time on each platform.
- [ ] Check IDs, the event union, keyboard, text, mouse, wheel, finger, drop, pen and renderer records, surfaces and callback arguments. Run the existing `tests/type-sizes.sh` against the reference version and separately against newer headers. Account for the [new pen fields](#binding-results) before exposing them to PSG.
- [ ] Publish the binding revision, then update only the `Lib/SDL3` reference in PSG. Rebuild both baseline suites and the cross-target imports from fresh output directories. Keep the probe sources and versioned results in the corresponding repositories.

**Exit** — No unexplained size or offset differences for a declared version and target. The six Delphi host probes compile without private include files.
Require a native ABI comparison and a real SDL call before promoting each individual port. Cross-compiled probes can unblock work while devices are pending.

## 2. Ship a reproducible Delphi Linux build

- [ ] Extend [the build helper](../build-wsl-generic.sh), [test runner](../Tests/run-tests.sh) and [category import runner](../Tests/run-category-import-tests.sh) with an explicit compiler choice. Keep `Linux64` defaulting to FPC and `Win64` to Delphi. Use separate compiler, CPU and target output directories. Reject a mismatched compiler target.
- [ ] Document `dcclinux64`, its release RTL, a supported Linux SDK/sysroot, linker search paths and the oldest tested runtime. Verify the executable's dynamic dependencies on a clean machine. Choose system packages or a private library directory with a relative run path. Include SDL3_ttf's dependencies and font licences.
- [ ] Centralize XML initialization for the Delphi examples and tests. Keep COM setup on Windows. Select [OmniXML](https://docwiki.embarcadero.com/RADStudio/Florence/en/Using_the_Document_Object_Model) on Linux before loading layouts. Gate the loader, generated form tests and the Form Designer executable separately.
- [ ] Run the shared test set plus `LayoutXmlTests`, `LayoutPropertyTests`, `RibbonXmlTests` and `GeneratedUnitTests`. Generate fixtures on Win64, or provide a deterministic fixture build, including the embedded resource and external XML. Report any skipped tests and why.

**Exit** — A clean checkout builds and runs the suite without hand-edited entry points. Basic Window opens, Folio saves and reopens a note, and the same generated form handles clicks on Win64 and Delphi Linux. Record the SDL versions, Linux distribution and display backend.

## 3. Build one portable reference application

Create a small `Examples/05_portable` as a proposed acceptance test. One shared Pascal unit builds a scrollable list with thumbnails, an editable note, a menu, a modal dialog and a save action. Thin launchers provide the SDL window, renderer and platform startup. Start with a code-built UI so XML remains optional.

| Concern | Reuse today | Work to add and verify |
| --- | --- | --- |
| Ownership | [TGuiAppWindow](../Source/PasSDL3.GUI.Window.pas) has `Create` and `Attach` | Exercise owned and borrowed renderers. Only the owner destroys SDL objects or changes global settings. A borrowed renderer must still draw after PSG is detached. |
| Layout | [Folio.UpdateScale](../Examples/04_folio/Folio.App.pas) sets render and font scales. [The host](../Source/PasSDL3.GUI.Host.SDL3.pas) synchronizes its viewport and translates input. | Offer opt-in logical sizing. Recompute on window, display, pixel size, scale and safe-area changes. Apply insets once in render coordinates, including popup placement, clipping and hit testing. |
| Text | `SyncTextInput` starts and stops text input, clears composition and reports the input rectangle. | Preserve `ManageTextInput` and `ManageMouseCursor`. Track the caret through scrolling, focus changes and keyboard appearance. Test editable, read-only and type-ahead controls. |
| Assets | [The font renderer](../Source/PasSDL3.GUI.Fonts.SDLTTF.pas) already copies font bytes in `CreateFromMemory`. [Themes](../Source/PasSDL3.GUI.Theme.Files.pas) and some examples expect paths. | Add a small byte/stream loader for bundled fonts, pictures, themes and optional XML. Keep existing file APIs for real files. Package a redistributable font and image with notices. |
| Storage | Folio uses a preferences directory. [Workspaces](../Source/PasSDL3.GUI.Docking.Workspaces.pas) support streams. | Store writable settings separately. Allow a host-supplied location. Save and reopen Unicode text after relaunch. Handle unwritable storage, missing assets and corrupt files gracefully. |

Use SDL's [high-DPI model](https://wiki.libsdl.org/SDL3/README-highdpi) to distinguish window units, output pixels and display scale.
Query [the render safe area](https://wiki.libsdl.org/SDL3/SDL_GetRenderSafeArea) after configuring the renderer.
Convert the caret rectangle back to window coordinates for [SDL_SetTextInputArea](https://wiki.libsdl.org/SDL3/SDL_SetTextInputArea).
Avoid changing a game's logical presentation or applying both an application scale and a host scale.

For installed data, resolve [bundle resources](https://wiki.libsdl.org/SDL3/SDL_GetBasePath) or open Android assets through [SDL_IOFromFile](https://wiki.libsdl.org/SDL3/SDL_IOFromFile).
Read streams to completion, close on failure and test truncated input. Use [SDL_GetPrefPath](https://wiki.libsdl.org/SDL3/SDL_GetPrefPath) for private settings.
Keep [filesystem browsing](../Source/PasSDL3.GUI.Controls.Files.pas) separate from sandboxed document selection. Expose host-provided document bytes or streams where a native picker returns a URI.

**Exit** — Launch from an unrelated working directory without the source tree or system fonts. Test 1×, 1.25×, 1.5× and 2×, nonzero viewport origins, asymmetric insets, rotation and a small window. The same visible row receives a mouse click and a touch, menus stay visible, and the saved note survives restart.

## 4. Qualify Linux desktops and ARM64

- [ ] Run the packaged sample and Folio with native X11 and Wayland sessions. Record the actual driver, renderer, window size, output pixels and scale using an extended [PlatformProbe](../Tests/PlatformProbe.dpr). Keep dummy runs separate.
- [ ] In [Window.SetBounds](../Source/PasSDL3.GUI.Window.pas), handle size independently of absolute position. A rejected position must still permit resizing and restoring a visible layout. Read back the compositor's result. Add a test with a backend that refuses positioning.
- [ ] Exercise the existing Wayland-specific handling in [desktop floating](../Source/PasSDL3.GUI.Host.SDL3.Desktop.pas). [Wayland restricts global position and pointer operations](https://wiki.libsdl.org/SDL3/README-wayland). Prefer compositor-managed moves, native decorations and explicit redock commands. Fall back to `gtfsWorkspace` and `DockTo` when a desktop drag cannot be supported.
- [ ] Run native FPC on a 64-bit ARM Linux machine with matching development packages, including the current binding's X11 units. Check the ELF architecture, record layouts, acceleration and software fallback. Repeat the suite and packaged sample on the device.

**Exit** — On each claimed backend, resize and restore, open and dismiss a modal, detach or float a tool, redock it without global pointer tracking, paste from another app and drop a file. Verify ARM64 separately before adding an ARM64 badge.

## 5. Package macOS

- [ ] Start on Apple Silicon with a Mac, Xcode, a compatible Delphi SDK and remote deployment tools. Link a minimal native SDL window and render one TTF string before adding the shared UI. Check the [compiler target list](https://docwiki.embarcadero.com/RADStudio/Florence/en/Supported_Target_Platforms) for the installed release.
- [ ] Build an [SDL macOS app bundle](https://wiki.libsdl.org/SDL3/README-macos). Include resources, SDL3, SDL3_ttf and required dependencies. Match the Pascal import names to framework or dylib install names. Inspect `otool -L`, run paths and slices. Test launch from Finder on a machine without development libraries.
- [ ] Default to native frames. Keep Win32 integration isolated. Check Retina scaling, display moves, menus, trackpad scrolling, text composition, file opening, close and quit. Add a platform shortcut policy in [SDL input](../Source/PasSDL3.GUI.Input.SDL3.pas) and the action layer so Command shortcuts and displayed hints agree without changing raw Ctrl input.
- [ ] Test Intel separately. Build a universal package only once each executable and dependency has matching tested slices. For distribution, sign nested dependencies and the app, then [notarize and validate](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

**Exit** — The packaged sample and Folio launch from Finder, display crisp text, accept Command shortcuts and restore state. Record architecture, OS and signing status for each build.

## 6. Add a mobile lifecycle and input path

Keep the existing polling API. SDL supports [several entry-point models](https://wiki.libsdl.org/SDL3/README-main-functions).
The binding has callback types, but the pinned units lack the startup helpers. Prove a tiny native launcher before adding a framework runner.

- [ ] For callback hosts, compile one C entry unit with `SDL_MAIN_USE_CALLBACKS` and `SDL_main.h`. Forward initialization, events, one frame and shutdown to Pascal through a small C-compatible interface. Keep SDL's [internal callback handoff](https://wiki.libsdl.org/SDL3/SDL_EnterAppMainCallbacks) in the entry layer. Catch Pascal exceptions before returning to C. Assign one owner for presentation and [shutdown](https://wiki.libsdl.org/SDL3/SDL_AppQuit).
- [ ] [SDL_AppEvent can run concurrently](https://wiki.libsdl.org/SDL3/SDL_AppEvent). Serialize UI updates on the owning thread. Copy transient text, editing and drop payloads before deferral. Guard shutdown against late callbacks. Test ordering and partial initialization failure.
- [ ] Observe [mobile lifecycle events](https://wiki.libsdl.org/SDL3/SDL_EventType) using [SDL_AddEventWatch](https://wiki.libsdl.org/SDL3/SDL_AddEventWatch) where required. Keep callbacks thread-safe and avoid duplicate delivery. Save incrementally, cancel input on backgrounding, pause rendering and reset elapsed time on resume. Handle low memory and a cold restart without relying on a quit callback.
- [ ] On target reset, redraw target contents. On device reset, recreate textures including text caches and notify application texture owners. On device loss, let the owner recreate or replace the renderer. Exercise [ClearCache](../Source/PasSDL3.GUI.Fonts.SDLTTF.pas), reattachment, scale, focus and redraw.
- [ ] Use one surface with in-host dialogs, popups and tool windows. Offer touch-sized targets and explicit commands for hover-only actions. Distinguish a tap from a scroll or selection drag. Keep pinch and inertia optional.
- [ ] Extend [SDLTests](../Tests/SDLTests.dpr). The host already tracks one finger by device and finger ID, handles cancellation and suppresses touch-generated mouse input. Test the reverse [mouse-generated touch](https://wiki.libsdl.org/SDL3/SDL_HINT_MOUSE_TOUCH_EVENTS) path too. Cover a second finger, interrupted capture, keyboard occlusion, composition, rotation and dismissal.

**Exit** — On the desktop harness, polling and callback launchers run the same actions once each. Repeated suspend, resume, renderer reset and teardown leave no stuck capture, duplicate click or stale texture. Recheck on each mobile device before marking that target ready.

## 7. Run on Android

- [ ] Start with the [SDL Android project](https://wiki.libsdl.org/SDL3/README-android) from the same SDL release. Pin JDK, Gradle, SDK, NDK, API levels and `arm64-v8a`. Prove an installed app can call Pascal, initialize its RTL, render text and shut down before adding PSG.
- [ ] Match [SDLActivity's library and entry-point contract](https://github.com/libsdl-org/SDL/blob/release-3.4.4/android-project/app/src/main/java/org/libsdl/app/SDLActivity.java#L265-L304). Start with `libmain.so` and `SDL_main`. If the Delphi library requires its own startup code, keep SDL's entry point in a native shim and load the Pascal library behind it. Verify exports, load order and initialization on the device.
- [ ] Package SDL3, SDL3_ttf, transitive native dependencies and sample assets. Inspect the final APK, including [16 KB page compatibility](https://developer.android.com/guide/practices/page-sizes) of every native library. Verify on a physical ARM64 device. Keep signing keys outside the repository.
- [ ] Test Back with a keyboard, popup and modal open, rotation during a drag, gesture navigation, app switching, process recreation and loss of the render surface. Capture startup and resume errors with `adb logcat`.

**Exit** — Install a fresh APK, edit and save a note, switch away and return, rotate, terminate and relaunch. The note, focus and UI recover as appropriate. Record OS, device, ABI and graphics backend. Verify a release build separately before distribution.

## 8. Run on iOS

- [ ] Use [SDL's iOS integration](https://wiki.libsdl.org/SDL3/README-ios) and an Xcode project with one owner of the executable entry point. Prove Pascal RTL initialization and shutdown against that launcher. Confirm the compiler can supply compatible objects or a library before expanding the port.
- [ ] Start with `SDL3.xcframework`. Verify SDL3_ttf and its dependencies independently. Choose static or embedded frameworks based on actual artifacts. Link and inspect **separate** ARM64 simulator and device slices. Package resources and set deployment targets consistently.
- [ ] Run the shared UI in Simulator. Provision, sign and install on an iPhone or iPad. Test safe areas, orientation, keyboard dismissal, background and foreground, memory pressure and restoring private documents. Add iPad resizing to the checklist if enabled.

**Exit** — Repeat the Android save and recovery scenario on the simulator and a signed physical build. Record OS, hardware, SDK and any unsupported capabilities. Keep simulator evidence separate from device evidence.

## Independent work

| Work | First decision or experiment | Completion criterion |
| --- | --- | --- |
| FPC XML layouts | [Loader.XML](../Source/PasSDL3.GUI.Loader.XML.pas) needs a DOM adapter, for example FCL-XML `DOM` and `XMLRead`. [Loader.Properties](../Source/PasSDL3.GUI.Loader.Properties.pas) also relies on Delphi RTTI and `TValue`. Prototype typed property setters and event bindings for an edit, button and action. | Share the property schema. Verify conversions, field wiring, event signatures, errors, resource/file loading and generated code against Delphi fixtures. Enable the facade only when parity tests pass. |
| Form Designer | Separate Windows APIs, image import, file dialogs, resource compilation and code generation from [loading a generated form](../Source/PasSDL3.GUI.Loader.Form.pas). | The editor creates, saves, reopens and generates a working application on each advertised OS. |
| Additional FPC targets | Reuse the native launchers. Probe FPC Darwin and mobile bindings, RTL startup, linking and exception handling one target at a time. | Run the same ABI, package and device checks per compiler. |
| FMX embedding | The proposed Android and UIKit native-window property keys are absent from the pinned bindings and [SDL's documented window properties](https://wiki.libsdl.org/SDL3/SDL_CreateWindowWithProperties). Defer until a supported surface bridge is demonstrated. | A hosted renderer survives detach, resize and resume without competing event loops. |
| Browser | First establish a viable Pascal-to-WebAssembly toolchain, SDL3_ttf linkage, [browser scheduling](https://wiki.libsdl.org/SDL3/README-emscripten) and persistent storage. | Run a separate feasibility demo before adding a web target. |

## Release checklist

- [ ] **Automation** — Keep the [source checks](../.github/workflows/quality.yml). Add a Linux FPC job with pinned native dependencies and a known font. Run Delphi jobs on licensed machines. Separate compile, link, headless run, install and device results. Fail on missing required tests.
- [ ] **Desktop** — Run the [physical desktop checks](WINDOWS_DESKTOP_PLAN.md#physical-desktop-checklist) where applicable. Record windowing backend, multiple display scales, clipboard, IME, cursor, drag and drop, keyboard shortcuts, docking fallback and gamepad hotplug if claimed.
- [ ] **Mobile** — Run the shared scenario on physical devices with touch, soft keyboard, lifecycle interruptions, safe areas and renderer recovery. Test a hardware keyboard where available. Confirm that exposed commands are reachable without hover.
- [ ] **Packaging** — Verify a clean install and upgrade without the checkout, compiler or developer search paths. Record library versions, licences, minimum OS, signing status, storage paths, known limitations and uninstall behavior.
- [ ] **Documentation** — Publish commands, a sample package, screenshots and a capability matrix by OS, CPU and compiler. Mark unavailable features explicitly. Change README support badges only after that platform passes its checks.

For each run, record the PSG and binding revisions, toolchain and SDK, OS and CPU, SDL and TTF versions, video driver, renderer, test counts, manual evidence, failures and skipped checks. Leave untested cells open. Re-run both baselines before merging shared changes.

## Test evidence

The audit used clean exports of [PSG](https://github.com/nalilord/PasSDL3-GUI/tree/bfe5c317c45d51128ccafd824affc08bf88d9ae7) and its [binding revision](https://github.com/nalilord/SDL3-for-Pascal/tree/0f457bfec699064c114fb4e28edfce58f32bc3bd). To repeat the baseline, follow [setup](../README.md#quick-start) and run the applicable commands from the repository root.

```sh
node Tools/check-pascal-style.js
bash Tests/test-unit-dependencies.sh
bash Tests/run-tests.sh Linux64
BDS_VERSION=37.0 bash Tests/run-tests.sh Win64
```

- **Windows** — Delphi 37 Win64, SDL 3.4.4, SDL3_ttf 3.2.2. All 121 builds and runs passed, including Form Designer, generated units and XML.
- **Linux** — WSL2 x86-64, FPC 3.2.2, SDL 3.4.20, SDL3_ttf 3.2.2. All 116 builds and runs passed. The linker warned about missing `crtbegin.o` and `crtend.o`. Check the build environment before using it for distribution.
- **Scope** — Counts reflect the programs selected by the runners at this revision. Both use `SDL_VIDEODRIVER=dummy`. These runs do not establish native desktop or mobile behavior.

### Binding results

For each Delphi 37 target, rebuild a minimal unit with `-B`, target release RTL, `Source` and `Lib/SDL3/units` on the search path and a fresh output directory. First import `PasSDL3.GUI.Context` and `PasSDL3.GUI.Controls`. Then import `PasSDL3.GUI`, `PasSDL3.GUI.Host.SDL3` and `PasSDL3.GUI.Window`. Probe `sdl.inc` and `ctypes.inc` in isolation so a missing unit cannot hide an incorrect type width.

| Delphi compiler | First stock host failure |
| --- | --- |
| `dcclinux64` | `SDL3.pas:33` requires `X` in the Unix branch |
| `dccosxarm64`, `dccosx64`, `dcciosarm64`, `dcciossimarm64` | `SDL3_ttf.pas:112` cannot resolve `cint`, followed by `pcint` |
| `dccaarm64` | Empty constant block before `ctypes.inc:24` and missing `SDL_LibName` at `SDL_log.inc:136` |

All six reported **8 bytes** for both `cint32` and `cuint32`. The binding declares them as `LongInt` and `LongWord`. Its non-Win64 Delphi branch also maps `csize_t` to `cuint32`, so changing the latter alone would shrink `size_t` to four bytes.

The temporary copy used `Int32`, `UInt32` and `NativeUInt`, omitted the X11 imports for Delphi and imported `SDL3` in the TTF unit. It used `libSDL3.so.0` and `libSDL3_ttf.so.0` on Linux, unversioned `.so` names on Android and placeholder library names on Apple targets. The full imports plus `PasSDL3.GUI.Loader.Form` compiled on all six. Only Linux was linked and executed.

On Linux x86-64, stock FPC and the adapted Delphi build agreed with C against the installed SDL 3.4.20 headers for these probes. All values are bytes.

| Sizes or offsets in probe order | Observed values |
| --- | --- |
| Sizes of `SDL_Event`, `SDL_WindowID`, `SDL_TouchFingerEvent`, `SDL_TextInputEvent`, `SDL_DropEvent`, `SDL_MouseWheelEvent`, `SDL_KeyboardEvent`, `SDL_Surface` | 128, 4, 56, 32, 48, 56, 40, 48 |
| Offsets within `SDL_Event` of `tfinger.windowID`, `text.text`, `drop.data`, `wheel.mouse_x`, `key.mod` | 52, 24, 40, 36, 32 |

The broader FPC comparison passed **150/150** against the matching [SDL 3.4.4 headers](https://github.com/libsdl-org/SDL/blob/release-3.4.4/include/SDL3/SDL_events.h#L826-L922).
With [SDL 3.4.20 headers](https://github.com/libsdl-org/SDL/blob/release-3.4.20/include/SDL3/SDL_events.h#L826-L928), the same comparison reported **three size differences**. Pascal and C sizes were 40/48 for `SDL_PenButtonEvent`, 24/32 for `SDL_PenProximityEvent` and 40/48 for `SDL_PenTouchEvent`. SDL added proximity state in 3.4.16 and device type in 3.4.18. Some new fields occupy padding, so also check offsets and API coverage when updating bindings.

To compare header versions on Linux, set `SDL_REFERENCE` to the extracted SDL 3.4.4 source directory. The second command uses the system headers.

```sh
C_INCLUDE_PATH="$SDL_REFERENCE/include" bash Lib/SDL3/tests/type-sizes.sh
bash Lib/SDL3/tests/type-sizes.sh
```

### Delphi Linux experiment

A temporary linker directory supplied Linux libraries to `dcclinux64` alongside the release RTL. The test entry points and Test Lab used `Xml.omnixmldom` in place of Windows COM initialization. The manual run covered the Linux runner's programs plus the XML layout, property, ribbon and generated unit tests. The property test exercised 9,352 properties across 118 elements. Win64-generated fixtures loaded from both embedded resources and external XML, with connected event handlers.

This experiment reused compiled units and staged libraries. A clean, maintained build with a documented SDK is the next proof. The Windows Form Designer executable itself was only tested on Windows.

Direct FPC 3.2.2 imports failed on `Xml.XMLDoc` in the XML loader and `System.Rtti` in the property loader. The Delphi DOM change leaves both of those FPC dependencies unresolved.
