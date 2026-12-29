# Native entry points for Field notes

[Desktop build](README.md) · [Platform status](../../Docs/PasSDL3-GUI-Cross-Platform-Guide.md#test-evidence) · [Host contract](../../Docs/DEVELOPER_GUIDE.md#suspension-and-renderer-recovery)

Use **NativeProbe** first. It opens a window, renders one string from the
bundled font, pushes an event, presents for 800 ms and exits. Check the SDL
log for `PASS: Pascal received the event and presented SDL_ttf text` followed
by `PASS: native text shutdown`. Then build **PortableCallbacks**. It uses
the same [journal](Portable.App.pas) as the desktop polling example. The
callback version also saves 500 ms after editing stops, on suspension and
on a close request. A failed write keeps the draft open.

## Callback contract

Compile [psg_main.c](../../Source/Native/psg_main.c) once into the launcher.
It includes SDL's [callback entry point](https://wiki.libsdl.org/SDL3/README-main-functions).
The Pascal library exports the four functions in [psg_app.h](../../Source/Native/psg_app.h)
with the C calling convention. [PortableCallbacks.dpr](callbacks/PortableCallbacks.dpr)
uses [the optional adapter](../../Source/PasSDL3.GUI.Callbacks.SDL3.pas) to
keep Pascal exceptions inside that boundary. The library owns its control tree,
textures, renderer and window. It presents one frame per iteration. SDL owns
the pump and calls [SDL_Quit after shutdown](https://wiki.libsdl.org/SDL3/SDL_AppQuit).

[SDL_AppEvent can run concurrently](https://wiki.libsdl.org/SDL3/SDL_AppEvent).
The C entry point calls Pascal directly on the owner thread when possible.
It queues producer-thread and reentrant events, copying text, editing
candidates, clipboard formats and drop strings. A callback may use those
pointers only until it returns. Use an integer ID for application messages.
An opaque user-event pointer cannot be deferred safely. The bridge returns
failure for such events, malformed payloads or an overfull 8 MiB queue.
SDL's callback loop already watches mobile lifecycle events. Adding another
watch for the same events would deliver them twice.

On Linux, install the SDL development headers, pkg-config, a C11 compiler and
FPC. Run the bridge, the independent probe, failed asset startup and the
journal restart checks from the repository root.

```sh
PSG_SANITIZE=1 bash Tests/run-callback-tests.sh
SDL_VIDEODRIVER=wayland bash Tests/run-callback-tests.sh
SDL_VIDEODRIVER=x11 bash Tests/run-callback-tests.sh
```

The sanitizer switch instruments the threaded C tests. The last two commands
require access to those display sessions.

## Android

These are **ARM64 debug builds**. The build uses the Android SDK tools
directly, the [SDL Android entry point](https://wiki.libsdl.org/SDL3/README-android)
and the SDLActivity classes included with SDL 3.4.4. It does not require
Gradle or FMX. A Windows-hosted Delphi 37 ARM64 compiler and release RTL
are required. Use a WSL checkout on a Windows drive and set the variables
below to installed **Windows** tools using absolute WSL paths.

| Variable | Tested value |
| --- | --- |
| `ANDROID_SDK_ROOT` | SDK containing `platforms/android-36.1/android.jar` |
| `ANDROID_NDK_ROOT` | SDK `ndk/27.1.12297006` with LLVM 18 |
| `ANDROID_BUILD_TOOLS` | SDK Build Tools 36.0.0 directory with aapt2, D8, zipalign and apksigner |
| `JAVA_HOME` | JDK 21.0.7 directory |
| `CMAKE_WINDOWS`, `NINJA_WINDOWS` | Full paths to `cmake.exe` and `ninja.exe` (4.3.1 and 1.13.2 tested) |

Install Bash, Python 3, curl, binutils, coreutils, tar, zip and unzip in WSL.
Set `ANDROID_PLATFORM` for another compatible platform folder. The sample
targets Android API 35 and links against the API 23 NDK libraries.

```sh
export ANDROID_NDK_ROOT="$ANDROID_SDK_ROOT/ndk/27.1.12297006"
export ANDROID_BUILD_TOOLS="$ANDROID_SDK_ROOT/build-tools/36.0.0"
bash Tools/prepare-portable-android.sh
bash Tools/build-portable-android.sh probe
bash Tools/build-portable-android.sh journal
```

The preparation step needs a new directory. Set `PSG_ANDROID_DEPS` to change
the default `Bin/SDK/Android64`. It verifies the SDL archive, SDL3_ttf 3.2.2
and its exact FreeType, HarfBuzz, PlutoVG and PlutoSVG sources. The stock
3.2.2 TTF Android binary has 4 KiB load segments. Rebuilding with flexible
page sizes preserves the release version and enables [16 KiB alignment](https://developer.android.com/guide/practices/page-sizes).

[FieldNotesActivity](android/FieldNotesActivity.java) loads SDL3, SDL3_ttf
and libmain. The latter depends on the selected Pascal library and provides
`SDL_main`. [The linker script](android/delphi.ld) keeps the Delphi startup
and shutdown hooks out of the loader's automatic constructors. The
[JNI bridge](android/psg_android.c) supplies the Java VM and a retained
activity on SDL's thread **before** starting the Delphi RTL. The
[Pascal adapter](android/Portable.Android.pas) selects UTF-8 for SDL paths
and arguments. Shutdown runs the finalizer and releases the activity reference.
This ordering matters because Delphi initializes its locale using Java.

The build checks the final ZIP paths, signatures, page alignment, library
names, native symbols and dependencies. Under `Bin/Android64`, `NativeProbe.apk`
installs as **PSG text probe** and `PortableCallbacks.apk` as **Field notes**.
The probe closes automatically after presenting text. The journal stays open.
By default the build generates a temporary debug key outside the checkout
and discards it afterwards. For an in-place debug update, set
`PSG_ANDROID_DEBUG_KEY` **before the first build** to an absolute WSL path
outside the checkout. Supply a dedicated existing keystore with alias
`androiddebugkey` and the standard debug passwords `android`. Never use a
release key. Keep the same key for the replacement and use `adb install -r`.
A fresh temporary signature requires a fresh profile. Uninstalling removes
private notes.

### Check the Android ABI

For the optional on-device layout check, first generate the paired probes
from the pinned [binding tests](../../Lib/SDL3/tests/README.md) with the
3.4.4 headers. The following example uses Delphi and C++Builder Win64.
The layout generator can also consume the corresponding `linux/src` files
from an FPC binding run against those headers.

```sh
deps="${PSG_ANDROID_DEPS:-$PWD/Bin/SDK/Android64}"
SDL3_INCLUDE_DIR="$deps/sdl/include" BDS_VERSION=37.0 bash Lib/SDL3/tests/abi-layout.sh Win64
PSG_ANDROID_LAYOUT_SRC="$PWD/Lib/SDL3/.build/abi-layout/win64/src" \
  bash Tools/build-portable-android.sh probe
```

[The generator](../../Tests/generate-android-layout.py) checks that the two
lists match. Clang and Delphi compute the 514 sizes and offsets for ARM64
when building the APK. No desktop measurement enters the comparison.

### Launch on a test device

Choose a serial explicitly. The [probe runner](../../Tests/run-android-probe.sh)
starts the installed probe and checks its own process log from that launch.
Set `ADB` to an executable path if needed. If using the Windows `adb.exe` from
WSL, pass Windows paths to `install` using `wslpath -w`. Add `--layout` to
the probe command below when testing the instrumented build.

```sh
adb -s "$SERIAL" install Bin/Android64/NativeProbe.apk
bash Tests/run-android-probe.sh "$SERIAL"

adb -s "$SERIAL" install Bin/Android64/PortableCallbacks.apk
adb -s "$SERIAL" shell am start -W -n org.passdl3.fieldnotes/org.passdl3.fieldnotes.FieldNotesActivity
```

1. Swipe the previews, select another entry and type a line. Wait half a
   second for the idle save. Rotate while composing and continue typing.
2. Dismiss the keyboard with Back. Open **Menu** and dismiss it with Back.
   Open **Restore original entry** and cancel the dialog. Check the draft.
3. Switch to Home and back. Rotate during a swipe, then tap a different
   entry to check that the drag ended. Save, stop the test process and launch
   the app again. Verify the last entry and its text.
4. Check `adb -s "$SERIAL" shell getconf PAGE_SIZE` and record the renderer
   from the `Field notes video=` line in logcat. Record the device ABI and
   any translation layer separately.

| Keyboard and safe area | Confirmation after rotation |
| --- | --- |
| [<img src="../../Docs/images/portable-android-keyboard.png" width="216" alt="Android showing the editor over its software keyboard">](../../Docs/images/portable-android-keyboard.png) | [<img src="../../Docs/images/portable-android-dialog.png" width="432" alt="Landscape field notes with the restore confirmation dialog">](../../Docs/images/portable-android-dialog.png) |

Both screenshots come from the Android 15 emulator. See the [run
matrix](../../Docs/PasSDL3-GUI-Cross-Platform-Guide.md#android-builds) for
coverage and the remaining physical device checks.

## Apple

The same [C entry point](../../Source/Native/psg_main.c) lives in the executable
on [iOS](https://wiki.libsdl.org/SDL3/README-ios) and [macOS](https://wiki.libsdl.org/SDL3/README-macos).
The archive step on Windows needs Delphi 37, the selected Apple compilers
and release RTLs, Win64 Delphi, and Windows LLVM tools. Set `PSG_APPLE_AR`
to the absolute WSL path of `llvm-ar.exe` with `llvm-nm.exe` alongside it.
The LLVM tools in NDK r27b also work. Choose each target independently.

For a compile-time ABI check, generate the paired [3.4.4 layout sources](#check-the-android-abi)
first. Set `PSG_APPLE_LAYOUT_SRC` to that source directory before building
the probe, for example `export PSG_APPLE_LAYOUT_SRC="$PWD/Lib/SDL3/.build/abi-layout/win64/src"`.
This option needs Python 3. [The generator](../../Tests/generate-apple-layout.py)
reads a table of sizes and field offsets from a Delphi object compiled for
each Apple target. It places `NativeProbeLayout.c` beside each probe archive.
Copy both to the Mac. Xcode will check all 514 measurements against the
selected framework headers when building the probe.

```sh
for target in iosdevice64 iossimarm64 osxarm64 osx64; do
  bash Tools/build-apple-archive.sh "$target" probe
  bash Tools/build-apple-archive.sh "$target" journal
done
```

[AppleArchive](../../Tools/Apple/AppleArchive.dpr) adapts Delphi's linker file
list to a Darwin static archive with the selected RTL. Keep the output under
`Bin/Apple` private to the development team. Use the same source revision
and the matching archives on the Mac. Obtain the SDL3 3.4.4 and SDL3_ttf
3.2.2 release XCFrameworks. Set `SDL3_XCFRAMEWORK` and `SDL3_TTF_XCFRAMEWORK`
to the respective absolute `.xcframework` directories.

With CMake 3.28+ and LLVM 20 on the PATH, run the optional archive check.
It resolves SDL imports against each framework slice. With Xcode installed
it also compiles the C entry point and any generated layout checks, links
the actual callbacks and checks the Pascal initializer and finalizer sections.
On Linux, set `PSG_DARWIN_INCLUDE` to a Darwin libc header directory to run
the same checks using Clang. The tested path was Zig 0.15.2's
`lib/libc/include/any-macos-any`. Clang selects the target OS and CPU using
the appropriate target triple. The temporary link tests leave Apple system
symbols unbound. Only the subsequent Xcode build resolves them.

```sh
bash Tests/check-apple-archives.sh Bin/Apple "$SDL3_XCFRAMEWORK" "$SDL3_TTF_XCFRAMEWORK"
```

The [CMake project](apple/CMakeLists.txt) generates one Xcode project per
build tree. On the Mac select a row from the table. Use separate output
directories for the two iOS SDKs even though both use ARM64.

| Delphi target | CMake system | SDK | Architecture | Deployment target |
| --- | --- | --- | --- | --- |
| `iossimarm64` | iOS | iphonesimulator | arm64 | 15.0 |
| `iosdevice64` | iOS | iphoneos | arm64 | 15.0 |
| `osxarm64` | Darwin | macosx | arm64 | 11.0 |
| `osx64` | Darwin | macosx | x86_64 | 11.0 |

```sh
cmake -S Examples/06_portable/apple -B Bin/Apple-Simulator -G Xcode \
  -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphonesimulator \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
  -DPSG_APP=NativeProbe -DSDL3_XCFRAMEWORK="$SDL3_XCFRAMEWORK" \
  -DSDL3_TTF_XCFRAMEWORK="$SDL3_TTF_XCFRAMEWORK"
open Bin/Apple-Simulator/FieldNotes.xcodeproj
```

Select the FieldNotes scheme and the matching destination. After the probe
passes, configure the same target with `-DPSG_APP=PortableCallbacks`. For
a physical device select your own development team and bundle identifier
before signing. Check the embedded frameworks and their signatures, then
run the [device checklist](../../Docs/PasSDL3-GUI-Cross-Platform-Guide.md#release-checklist).
The Windows and Linux checks leave Xcode, Simulator, Finder and device
launches open.

For a separately linked macOS desktop executable, the following helper
stages an unsigned bundle, validates the requested CPU and checks run paths
and embedded libraries with `otool` and `lipo`.

```sh
bash Tools/package-portable-macos.sh arm64 /path/to/Portable \
  "$SDL3_XCFRAMEWORK" "$SDL3_TTF_XCFRAMEWORK" "Bin/Field notes.app"
```
