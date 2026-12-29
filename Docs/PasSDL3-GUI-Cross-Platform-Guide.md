# Cross-platform implementation plan

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Developer guide](DEVELOPER_GUIDE.md) · [Framework roadmap](FRAMEWORK_ROADMAP.md) · [Test evidence](#test-evidence)

**The binding fix is published and pinned.** The same control tree, SDL host,
XML form loader and [Field notes](../Examples/06_portable/README.md) UI now
compile with all six additional Delphi targets. Delphi Linux x86-64 also
links and runs the shared suite, XML tests and generated forms. The
[desktop packages](../Examples/06_portable/README.md#package-field-notes)
and [Android debug builds](../Examples/06_portable/Native.md#android)
have passed the launch and recovery checks described below.

**Goal** — Run the same Pascal UI on desktop and mobile, with one control tree,
one renderer interface and a small platform-specific startup layer.
Preserve existing Windows and Linux APIs, themes, game loops and borrowed
renderers. Applications can use PSG without FMX, a desktop window manager or XML.

## Where we stand

29 December 2026. PSG working tree based on `3bf5b7d`, including Wallboard and
Field notes, with [SDL3-for-Pascal `3e29801`](https://github.com/nalilord/SDL3-for-Pascal/commit/3e298019fdb1f529e2472170ab4dcb5d37d5791f).
The [test evidence](#test-evidence) distinguishes automated checks from physical acceptance.

| Target and compiler | Verified | Next proof required |
| --- | --- | --- |
| Windows x64, Delphi 37 | Full suite, designer and generated forms, Test Lab 2,251/2,251, Direct3D 11 package launch | Preserve baseline and check physical input |
| Linux x86-64, FPC 3.2.2 | Full suite on Gentoo and Ubuntu, Test Lab 1,992/1,992, packaged restarts, X11 and Wayland at 1× and 2× | Physical desktop and mixed DPI |
| Linux x86-64, Delphi 37 | Shared and XML suites, Test Lab 2,251/2,251, packaged restarts, X11 and Wayland at 1× and 2× | Physical desktop and mixed DPI |
| Linux ARM64, FPC 3.2.2 | 122 programs, 520 ABI checks and extracted package on Wayland and X11 under QEMU | Native ARM64 machine, acceleration and physical input |
| macOS ARM64 and x86-64, Delphi 37 | Separate callback archives, 514 ABI checks per CPU, C launchers, framework imports and bundle checks with link fixtures | Link and launch Pascal on each architecture |
| Android ARM64, Delphi 37 | APK installs, 514 ABI checks and journal recovery on Android 11 and 15 emulators, 4 and 16 KiB pages | Physical ARM64 device and release signing |
| iOS device ARM64 and simulator ARM64, Delphi 37 | Separate Pascal archives, 514 ABI checks, C launcher and framework imports per target | Link with Xcode, launch in Simulator and on a signed device |
| macOS, Android and iOS, FPC | Untried | Prove each toolchain separately after the first native host works |

A target earns a support claim after a clean build, a packaged launch outside
the checkout and [interactive validation](#release-checklist) on the named OS and architecture.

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

The [published fixes and tests](https://github.com/nalilord/SDL3-for-Pascal/tree/3e298019fdb1f529e2472170ab4dcb5d37d5791f/tests) are pinned in PSG. The [binding results](#binding-results) list native coverage. The Android checks ran with ARM translation. The Apple cross-compilers agree on layouts. Both Apple platforms still need a native run.

- [x] Add failing compile probes for `SDL3`, `SDL3_ttf` and the fixed-width types. Compare Pascal `SizeOf` and field offsets with a C helper built against **matching** SDL headers for each target. Keep the current Windows and FPC paths in the matrix.
- [x] In `units/ctypes.inc`, give Delphi `cint32`, `cuint32` and `DWord` explicit 32-bit widths. Use a pointer-sized unsigned type for `csize_t` in the same patch. Audit signedness, pointer aliases, C `long`, enum widths, alignment and callback calling conventions. [Delphi integer widths vary by platform](https://docwiki.embarcadero.com/RADStudio/Florence/en/Simple_Types_%28Delphi%29).
- [x] Separate Delphi and FPC imports in `SDL3.pas` and `SDL3_ttf.pas`. Preserve the FPC X11 dependencies where required. Import `SDL3` for the Delphi Apple TTF branch. Provide valid Android declarations and library names. Native export results are tracked by target below.
- [x] Check IDs, the event union, keyboard, text, mouse, wheel, finger, drop, pen and renderer records, surfaces and callback arguments. Run the existing `tests/type-sizes.sh` against the reference version and separately against newer headers. Account for the [new pen fields](#binding-results) before exposing them to PSG.
- [x] Publish the binding revision, then update only the `Lib/SDL3` reference in PSG. Rebuild both baseline suites and the cross-target imports from fresh output directories. Keep the probe sources and versioned results in the corresponding repositories.

**Exit** — No unexplained size or offset differences for a declared version and target. The six Delphi host probes compile without private include files.
Require a native ABI comparison and a real SDL call before promoting each individual port. Cross-compiled probes can unblock work while devices are pending.

## 2. Ship a reproducible Delphi Linux build

- [x] Extend [the build helper](../build-wsl-generic.sh), [test runner](../Tests/run-tests.sh) and [category import runner](../Tests/run-category-import-tests.sh) with an explicit compiler choice. Keep `Linux64` defaulting to FPC and `Win64` to Delphi. Use separate compiler, CPU and target output directories. Reject a mismatched compiler target.
- [x] Document `dcclinux64`, its release RTL, a supported Linux SDK/sysroot, linker search paths and the oldest tested runtime. Verify the executable's dynamic dependencies on a clean machine. Choose system packages or a private library directory with a relative run path. Include SDL3_ttf's dependencies and font licences.
- [x] Centralize XML initialization for the Delphi examples and tests. Keep COM setup on Windows. Select [OmniXML](https://docwiki.embarcadero.com/RADStudio/Florence/en/Using_the_Document_Object_Model) on Linux before loading layouts. Gate the loader, generated form tests and the Form Designer executable separately.
- [x] Run the shared test set plus `LayoutXmlTests`, `LayoutPropertyTests`, `RibbonXmlTests` and `GeneratedUnitTests`. Generate fixtures on Win64, or provide a deterministic fixture build, including the embedded resource and external XML. Report any skipped tests and why.

**Exit** — A clean checkout builds and runs the suite without hand-edited entry points. Basic Window opens, Folio saves and reopens a note, and the same generated form handles clicks on Win64 and Delphi Linux. Record the SDL versions, Linux distribution and display backend.

## 3. Build one portable reference application

[Field notes](../Examples/06_portable/README.md) is the acceptance test. One shared Pascal unit builds a scrollable list with thumbnails, an editable note, a menu, a modal dialog and a save action. Thin launchers provide the SDL window, renderer and platform startup. The code-built UI keeps XML optional. [ViewportTests](../Tests/ViewportTests.dpr) verifies the renderer contract at four scales. [AssetTests](../Tests/AssetTests.dpr) covers input streams and theme data.

| Concern | Existing foundation | Acceptance contract |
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

See [Linux launches](#linux-launches) for the automated evidence and remaining hardware checks.

- [x] Run the staged applications on X11 and Wayland with [PlatformProbe](../Tests/PlatformProbe.dpr). Record the driver, renderer, window size, output pixels, input transfers and display scale separately from dummy runs.
- [ ] Repeat on physical multi-display systems, including a move between differently scaled monitors.
- [x] In [Window.SetBounds](../Source/PasSDL3.GUI.Window.pas), handle size independently of absolute position. A rejected position must still permit resizing and restoring a visible layout. Read back the compositor's result. Add a test with a backend that refuses positioning.
- [x] Exercise [desktop floating](../Source/PasSDL3.GUI.Host.SDL3.Desktop.pas) under Wayland. [AppWindowTests](../Tests/AppWindowTests.dpr) verifies an explicit redock keeps live controls and input without global pointer tracking.
- [ ] Test physical title dragging and fallback on multiple compositors. [Wayland restricts global position and pointer operations](https://wiki.libsdl.org/SDL3/README-wayland). Prefer compositor-managed moves. Use `gtfsWorkspace` and `DockTo` where a desktop drag cannot be supported.
- [ ] Run native FPC on a 64-bit ARM Linux machine with matching development packages, including the current binding's X11 units. Check the ELF architecture, record layouts, acceleration and software fallback. Repeat the suite and packaged sample on the device.

**Exit** — On each claimed backend, resize and restore, open and dismiss a modal, detach or float a tool, redock it without global pointer tracking, paste from another app and drop a file. Verify ARM64 separately before adding an ARM64 badge.

## 5. Package macOS

The [native build instructions](../Examples/06_portable/Native.md#apple) cover separate archives and the Xcode project. [The staging script](../Tools/package-portable-macos.sh) checks a linked desktop executable and both release frameworks. The [Apple evidence](#apple-builds) separates the archive checks from the missing native launch.

- [ ] Start on Apple Silicon with a Mac, Xcode, a compatible Delphi SDK and remote deployment tools. Link a minimal native SDL window and render one TTF string before adding the shared UI. Check the [compiler target list](https://docwiki.embarcadero.com/RADStudio/Florence/en/Supported_Target_Platforms) for the installed release.
- [ ] Build an [SDL macOS app bundle](https://wiki.libsdl.org/SDL3/README-macos). Include resources, SDL3, SDL3_ttf and required dependencies. Match the Pascal import names to framework or dylib install names. Inspect `otool -L`, run paths and slices. Test launch from Finder on a machine without development libraries.
- [ ] Default to native frames. Keep Win32 integration isolated. Check Retina scaling, display moves, menus, trackpad scrolling, text composition, file opening, close and quit.
- [x] Route platform shortcuts through `gemPrimary` in [SDL input](../Source/PasSDL3.GUI.Input.SDL3.pas), menus, actions and editors. Display Command hints on Apple platforms and retain raw Ctrl input.
- [ ] Test Intel separately. Build a universal package only once each executable and dependency has matching tested slices. For distribution, sign nested dependencies and the app, then [notarize and validate](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

**Exit** — The packaged sample and Folio launch from Finder, display crisp text, accept Command shortcuts and restore state. Record architecture, OS and signing status for each build.

## 6. Add a mobile lifecycle and input path

Keep the existing polling API. SDL supports [several entry-point models](https://wiki.libsdl.org/SDL3/README-main-functions).
The [native launcher](../Source/Native/psg_main.c) uses SDL's C headers. The [Pascal adapter](../Source/PasSDL3.GUI.Callbacks.SDL3.pas) is optional. [NativeProbe](../Examples/06_portable/callbacks/NativeProbe.dpr) renders text before [the journal](../Examples/06_portable/Portable.Callbacks.pas) exercises the framework. See [the callback checks](#callback-and-lifecycle-checks).

- [x] For callback hosts, compile one C entry unit with `SDL_MAIN_USE_CALLBACKS` and `SDL_main.h`. Forward initialization, events, one frame and shutdown to Pascal through a small C-compatible interface. Keep SDL's [internal callback handoff](https://wiki.libsdl.org/SDL3/SDL_EnterAppMainCallbacks) in the entry layer. Catch Pascal exceptions before returning to C. Assign one owner for presentation and [shutdown](https://wiki.libsdl.org/SDL3/SDL_AppQuit).
- [x] [SDL_AppEvent can run concurrently](https://wiki.libsdl.org/SDL3/SDL_AppEvent). Serialize UI updates on the owning thread. Copy transient text, editing and drop payloads before deferral. Guard shutdown against late callbacks. Test ordering and partial initialization failure.
- [x] Observe [mobile lifecycle events](https://wiki.libsdl.org/SDL3/SDL_EventType) using [SDL_AddEventWatch](https://wiki.libsdl.org/SDL3/SDL_AddEventWatch) where required. Keep callbacks thread-safe and avoid duplicate delivery. Save incrementally, cancel input on backgrounding, pause rendering and reset elapsed time on resume. Handle low memory and a cold restart without relying on a quit callback.
- [x] On target reset, redraw target contents. On device reset, recreate textures including text caches and notify application texture owners. On device loss, let the owner recreate or replace the renderer. Exercise [ClearCache](../Source/PasSDL3.GUI.Fonts.SDLTTF.pas), reattachment, scale, focus and redraw.
- [x] Use one surface with in-host dialogs, popups and tool windows. Offer touch-sized targets and explicit commands for hover-only actions. Distinguish a tap from a scroll or selection drag. Keep pinch and inertia optional.
- [x] Extend SDL coverage in [ViewportTests](../Tests/ViewportTests.dpr) and [LifecycleTests](../Tests/LifecycleTests.dpr). The host already tracks one finger by device and finger ID, handles cancellation and suppresses touch-generated mouse input. Test the reverse [mouse-generated touch](https://wiki.libsdl.org/SDL3/SDL_HINT_MOUSE_TOUCH_EVENTS) path too. Cover a second finger, interrupted capture, keyboard occlusion, composition, rotation and dismissal.

**Exit** — On the desktop harness, polling and callback launchers run the same actions once each. Repeated suspend, resume, renderer reset and teardown leave no stuck capture, duplicate click or stale texture. Recheck on each mobile device before marking that target ready.

## 7. Run on Android

Use the [Android instructions](../Examples/06_portable/Native.md#android) and [APK checks](../Tests/check-android-package.py). The sample uses the SDLActivity classes from the official SDL Android release and the SDK command-line build tools directly. It has no Gradle dependency.

- [x] Start with the [SDL Android project](https://wiki.libsdl.org/SDL3/README-android) from the same SDL release. Pin JDK, SDK, NDK, API levels and `arm64-v8a`. Prove an installed app can call Pascal, initialize its RTL, render text and shut down before adding PSG.
- [x] Match [SDLActivity's library and entry-point contract](https://github.com/libsdl-org/SDL/blob/release-3.4.4/android-project/app/src/main/java/org/libsdl/app/SDLActivity.java#L265-L304). Start with `libmain.so` and `SDL_main`. Keep SDL's entry point in the native shim. Supply the Java context on the SDL thread before Delphi starts. Check exports, load order and initialization on both emulator images.
- [x] Package SDL3, SDL3_ttf, transitive native dependencies and sample assets. Inspect the final APK, including [16 KB page compatibility](https://developer.android.com/guide/practices/page-sizes) of every native library. Keep signing keys outside the repository.
- [x] On the emulators, test Back with a keyboard, popup and modal open, rotation during a drag, gesture navigation, app switching, process recreation and loss of the render surface. Check startup and resume with `adb logcat`.
- [ ] Repeat on physical ARM64 hardware and test a release-signed build.

**Exit** — Install a fresh APK, edit and save a note, switch away and return, rotate, terminate and relaunch. The note, focus and UI recover as appropriate. Record OS, device, ABI and graphics backend. Verify a release build separately before distribution.

## 8. Run on iOS

The [Xcode project generator](../Examples/06_portable/apple/CMakeLists.txt) selects an ARM64 simulator or device archive from [the WSL build](../Tools/build-apple-archive.sh). Follow [the native instructions](../Examples/06_portable/Native.md#apple) on the Mac.

- [x] Compile the C entry point for both SDKs. Compare the Delphi object layouts against the headers of each framework slice and check that dead stripping preserves the Pascal startup hooks.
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

- [x] **Public automation** — [CI](../.github/workflows/quality.yml) checks the source, builds pinned SDL libraries and runs the FPC suite, native callbacks, X11, Weston at two densities and an extracted-package clipboard check with known fonts.
- [ ] **Licensed automation** — Run Delphi jobs on licensed machines. Separate compile, link, headless run, install and device results. Fail on missing required tests.
- [ ] **Desktop** — Run the [physical desktop checks](WINDOWS_DESKTOP_PLAN.md#physical-desktop-checklist) where applicable. Record windowing backend, multiple display scales, clipboard, IME, cursor, drag and drop, keyboard shortcuts, docking fallback and gamepad hotplug if claimed.
- [ ] **Mobile** — Run the shared scenario on physical devices with touch, soft keyboard, lifecycle interruptions, safe areas and renderer recovery. Test a hardware keyboard where available. Confirm that exposed commands are reachable without hover.
- [ ] **Packaging** — Verify a clean install and upgrade without the checkout, compiler or developer search paths. Record library versions, licences, minimum OS, signing status, storage paths, known limitations and uninstall behavior.
- [ ] **Documentation** — Publish commands, a sample package, screenshots and a capability matrix by OS, CPU and compiler. Mark unavailable features explicitly. Change README support badges only after that platform passes its checks.

For each run, record the PSG and binding revisions, toolchain and SDK, OS and CPU, SDL and TTF versions, video driver, renderer, test counts, manual evidence, failures and skipped checks. Leave untested cells open. Re-run both baselines before merging shared changes.

## Test evidence

The Windows, Free Pascal Linux and Delphi Linux runs used fresh output directories.
[Set up the native libraries](../README.md#quick-start) first. Use a glibc WSL
distribution with Windows interop for the [Delphi Linux setup](DEVELOPER_GUIDE.md#delphi-linux-x86-64).
Prepare the SDK once, or select an existing one with `DELPHI_LINUX_SDK`.

```sh
node Tools/check-pascal-style.js
bash Tests/test-unit-dependencies.sh
bash Tests/test-build-targets.sh
bash Tests/compile-platforms.sh
BDS_VERSION=37.0 bash Tests/run-tests.sh Win64
bash Tools/prepare-delphi-linux-sdk.sh
bash Tests/run-tests.sh Linux64 delphi
bash Tests/run-tests.sh Linux64 fpc
```

| Headless suite | Programs built and run | Test Lab | SDL / SDL3_ttf |
| --- | ---: | ---: | --- |
| Windows x64 Delphi 37 | 127 | 2,251 | 3.4.4 / 3.2.2 |
| Gentoo WSL2 x86-64 Delphi 37 | 126 Linux + 1 Win64 generator | 2,251 | 3.4.20 / 3.2.2 |
| Gentoo WSL2 x86-64 FPC 3.2.2 | 122 | 1,992 | 3.4.20 / 3.2.2 |
| Ubuntu 24.04 x86-64 FPC 3.2.2, isolated userspace | 122 | 1,992 | 3.4.20 and 3.4.4 / 3.2.2 |
| Debian ARM64 FPC 3.2.2, QEMU user mode | 122 | 1,992 | 3.4.22 / 3.2.2 |

The main suites use `SDL_VIDEODRIVER=dummy`. Both Delphi targets load XML
layouts, properties, ribbons and Win64-generated forms with embedded and
external XML and connected callbacks. Both checked 9,468 properties across 119 elements. The designer executable runs on Win64.
FPC skips XML, generated units and the designer. Gentoo and ARM64 runs used a local
emoji font override. Ubuntu used the bundled face and Noto Color Emoji. The [compile-only matrix](../Tests/compile-platforms.sh)
checks Linux x86-64, both macOS CPUs, Android ARM64 and the ARM64 iOS simulator
and device targets with separate release RTLs.

### Binding results

At [the pinned revision](../Lib/SDL3/tests/README.md), Delphi 37 passed three
compile probes on each of eight targets, including Win32 and Win64. Both
Windows architectures and both Linux x86-64 compilers matched all 514 C sizes
and offsets against SDL 3.4.4. Both Linux compilers also matched all 520
comparisons against 3.4.20. Both FPC type-size runs passed 150/150.
SDL runtime calls and the callback smoke test passed on those four builds.
Core, TTF, image and mixer export checks passed. The optional gfx library was
unavailable. The Win32 checks here cover the binding only.

[The import check](../Lib/SDL3/tests/target-imports.sh) also compared each
Delphi target's object files with released Apple and Android binaries.
All 1,145 SDL and 117 TTF imports resolved on each of five targets.
The check caught a duplicated underscore on Apple import names before
the corrected binding was published. Android NDK and Delphi ARM64 layout
comparisons also passed on both [installed probes](#android-builds).

The default pen records target 3.4.4. Define `SDL3_PEN_3_4_16` for the
3.4.16 proximity state or `SDL3_PEN_3_4_18` for the subsequent device type too.
Match the runtime headers and rebuild all units with the same definition.
PSG does not consume pen-specific fields. The binding probes choose the
matching definition from the headers.

### Windows launch

On the Windows host, the native Direct3D 11 probe resized a 480 × 320 window
to 640 × 400 at 1× and reported three displays. The extracted Win64 archive
passed 46 journal checks with that backend, including a separate launch to
reopen the saved file. The native run used a hidden window. Physical input
and movement between differently scaled displays remain open.

### Linux launches

Run these commands after the main Linux suites. Select the corresponding
session from a shell connected to the requested display.

```sh
for compiler in fpc delphi; do
  OUTPUT_ROOT=Bin/Tests bash Tests/check-portable-linux.sh Linux64 "$compiler"
  bash Tests/run-linux-session.sh wayland Linux64 "$compiler"
  bash Tests/run-linux-session.sh x11 Linux64 "$compiler"
done
```

[The virtual runner](../Tests/run-linux-virtual-sessions.sh) starts private
Xvfb and Weston displays on Ubuntu 24.04. It requires Xvfb, xauth, Weston,
Mesa software OpenGL, and an SDL build with both video drivers. See [the
workflow](../.github/workflows/quality.yml) for the complete package list.
Set `LD_LIBRARY_PATH` to the private SDL library directory if needed.

```sh
bash Tests/run-linux-virtual-sessions.sh Linux64 fpc
bash Tests/run-linux-virtual-sessions.sh Linux64 delphi
```

For cross-application input, run `Bin/Tests/Linux64/PlatformProbe -transfer-test`
or its `Linux64-Delphi` counterpart. The probe waits up to 90 seconds. Copy
some text in another app, focus the editor, paste with the keyboard and drop
one file into the editor. Set `PSG_PROBE_TEXT` and `PSG_PROBE_FILE` for exact
comparisons. It does not open the file or print the contents.

The [automated transfer test](../Tests/check-linux-transfers.sh) uses
a [GTK sender](../Tests/transfer-source.py) on a private Xvfb display and
on a nested Weston compositor. It sets a temporary clipboard, pastes Unicode
text and drags a file URI into the PSG memo. It uses Weston's scene graph
to locate both windows after each application switch. On Ubuntu 24.04
install `python3-gi`, `gir1.2-gtk-3.0`, `openbox` and `xdotool` in addition
to the virtual display dependencies. Pass one or both compiled probes.

```sh
bash Tests/check-linux-transfers.sh Bin/Tests/Linux64/PlatformProbe \
  Bin/Tests/Linux64-Delphi/PlatformProbe
```

- **Virtual displays** — Both compilers passed Xvfb and Weston 13 with Mesa
  OpenGL on Ubuntu. The 640 × 400 window produced 640 × 400 pixels at 1× and
  1280 × 800 at 2× on Weston. Both sessions resized, restored placement,
  opened a modal, floated a palette and redocked it. Wayland rejected position
  and always-on-top. The latter is a reported skip when even a direct SDL call
  cannot change the window flag. A separate GTK process supplied Unicode text
  and a file URI on X11 and nested Weston. Both programs matched the expected
  text and decoded path, including spaces and non-ASCII characters.
- **Driver compatibility** — The Linux build uses SDL 3.4.20. With 3.4.4,
  a Weston session lacking `zwp_text_input_v3` refused basic text input.
  [The video helpers](../Source/PasSDL3.GUI.Video.SDL3.pas) also isolate Mesa
  context creation from FPC x86-64 arithmetic traps. This applies to the
  accelerated framebuffer of a detached palette as well as the main window.
- **Desktop packages** — [The package script](../Tools/package-portable-desktop.sh)
  extracted and ran the Win64, Linux64 FPC and Delphi, and LinuxARM64 FPC
  samples. All four saved the same Unicode journal byte for byte in folders
  with spaces and non-ASCII names. Each package reopened all four files in
  separate processes, passing 16 combinations. Both x86-64 Linux builds
  also loaded their bundled SDL libraries from `$ORIGIN` on a clean Ubuntu
  runtime. The [private X11 test](../Tests/check-portable-x11.sh)
  used Ctrl+V, Ctrl+S and Ctrl+C, checked the saved Unicode text and resized
  the editor to 380 × 620.
- **Isolated runtime** — Field notes launched and reopened saved text under
  bubblewrap with a read-only application, temporary home, runtime libraries
  and no system fonts, compiler or source tree. Debian-style or Gentoo package
  names may differ. The Delphi Linux runtime also needs ICU, loaded dynamically.
- **Clean Ubuntu runtime** — A second Ubuntu 24.04 userspace without a
  compiler or checkout ran Field notes, Folio, the platform probe, viewport
  and lifecycle checks with the private SDL 3.4.4 and TTF 3.2.2 build.
  The Delphi executable built on Gentoo also passed layout, property,
  ribbon and generated XML form checks with glibc 2.39 and ICU 74.
- **WSLg** — Both compilers passed Wayland and X11 through XWayland. The
  OpenGL renderer reported a 640 × 400 window, pixel output and viewport at
  1×. Wayland refused absolute positioning but resized from 480 × 320.
  The compositor declined always-on-top, so that assertion was skipped.
  Mesa emitted EGL warnings. Renderer names alone do not prove GPU acceleration.
- **ARM64** — `LinuxARM64` selects AArch64 Linux FPC and rejects a compiler
  reporting x86-64. In an isolated tool directory, the AArch64 FPC 3.2.2
  compiler and generated binaries ran under QEMU user mode with Debian ARM64
  libraries. C and Pascal agreed on 520/520 entries with SDL 3.4.22 headers.
  The SDL probe reported 3.4.22, SDL3_ttf 3.2.2 and the dummy software renderer.
  The full suite passed after correcting the timeline's rounding at whole
  pixel boundaries. Wayland with software Mesa and X11 with the SDL
  software renderer also passed the session checks. The host was WSLg.
  The extracted AArch64 package uses its own SDL 3.4.20 and SDL3_ttf 3.2.2
  libraries. It passed 46 journal checks on each backend with Debian 13
  runtime libraries under QEMU, including a restart outside the source tree.
  A separate, native ARM64 machine is still required. For emulation only,
  `PSG_TEST_RUNNER` takes the absolute path of a wrapper that runs its first
  argument with the remaining test arguments.

### Callback and lifecycle checks

The [native harness](../Tests/run-callback-tests.sh) ran on Linux with FPC,
first with the dummy driver, then with WSLg Wayland and X11. The callback
probe presented a TTF string and received its user event. A missing font
failed cleanly. The callback and polling versions both ran the journal checks
and read the saved Unicode text back in another process. The C queue tests
also passed AddressSanitizer and UndefinedBehaviorSanitizer on Ubuntu and Gentoo.
The latest [lifecycle checks](../Tests/LifecycleTests.dpr) exercise three
suspend and resume cycles, device loss, borrowed renderers, focus removal
and a keyboard dismissed outside PSG.

### Apple builds

For each of macOS arm64, macOS x86-64, iOS ARM64 and iOS simulator ARM64,
[the archive check](../Tests/check-apple-archives.sh) verified all four
exported callbacks in both applications and linked the 1,262 SDL and TTF
imports to the appropriate XCFrameworks. The [layout generator](../Tests/generate-apple-layout.py)
extracted Delphi's sizes and offsets from each target's Mach-O object. Clang
20 with Zig 0.15.2 Darwin libc headers and the corresponding SDL 3.4.4
framework headers agreed on all 514 measurements per target. Changing the
timestamp offset by one byte caused compilation to fail.

The checks also compiled the actual C entry point for each target. Temporary
executable links retained the four callbacks and Pascal initializer and
finalizer sections in both apps. The link leaves Apple system symbols
unresolved. Delphi's native link needs the Apple SDK,
including libiconv. The [desktop bundle helper](../Tools/package-portable-macos.sh)
was tested with Mach-O link fixtures for both architectures and rejected
a mismatched architecture. These checks do not launch Pascal code on Apple hardware.
The Command policy was also exercised on Linux by building action, SDL,
Folio and journal tests with `DELPHI_DEFINES=PSG_COMMAND_SHORTCUTS`.

### Android builds

The [command-line build](../Examples/06_portable/Native.md#android) produced
two ARM64 debug APKs. Both passed signature, ZIP and ELF alignment, callback,
asset and NDK API 23 dependency checks. [The probe](../Tests/run-android-probe.sh)
verified RTL startup, SDL_ttf text presentation, event delivery and shutdown.
The NDK and Delphi computed the same 514 SDL 3.4.4 sizes and field offsets
inside the installed probe on each image.

| Emulator image | Page size | Installed ABI | Journal backend | Input |
| --- | ---: | --- | --- | --- |
| Android 11, API 30, Google APIs | 4 KiB | arm64-v8a | android / opengles2 | Three-button navigation |
| Android 15, API 35, Google APIs | 16 KiB | arm64-v8a | android / opengles2 | Gesture navigation |

Both Windows-hosted emulators used x86-64 images with ARM translation, a
720 × 1440 display at 320 dpi and an on-screen keyboard. The journal
accepted a swipe, selection and multiline edit, kept the draft through
rotation with the keyboard open and continued editing on the next line.
Back dismissed the keyboard, popup and confirmation dialog in turn.
Rotating during a swipe preserved selection. Going Home destroyed the
surface, and returning recreated it in the same process. A cold launch with
a new process and a signed debug upgrade from version code 1 to 2 both
preserved the saved bytes. The upgraded probe passed on each image.
See the [portrait keyboard](images/portable-android-keyboard.png) and
[landscape dialog](images/portable-android-dialog.png). Physical ARM64,
release signing and store distribution are still unverified.

### Historical baseline from 27 December 2026

The original audit used PSG [`bfe5c31`](https://github.com/nalilord/PasSDL3-GUI/tree/bfe5c317c45d51128ccafd824affc08bf88d9ae7)
and [binding `0f457bf`](https://github.com/nalilord/SDL3-for-Pascal/tree/0f457bfec699064c114fb4e28edfce58f32bc3bd).
The Windows and Linux FPC suites ran 121 and 116 programs. At that revision
the Delphi Linux experiment needed temporary XML and binding changes. The
old Delphi C aliases widened 32-bit IDs on the new targets. The old Linux
headers also disagreed with three pen records on SDL 3.4.20. These observations
motivated the versioned binding tests above. FPC XML remains independent work
because both the DOM and the property loader depend on Delphi facilities.
