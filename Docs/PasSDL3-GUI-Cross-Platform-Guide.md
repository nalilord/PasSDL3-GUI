# Cross-Platform Roadmap & Architecture Guide for PasSDL3-GUI

## Overview

Because **PasSDL3-GUI** renders its retained-mode control tree directly into an `SDL_Renderer`, its core rendering pipeline is completely decoupled from native OS widgets. This provides a strong architectural foundation for targeting **macOS, Linux, Android, and iOS** alongside Windows.

To support these platforms seamlessly across both **Delphi** and **Free Pascal (FPC)**, consider the architectural adjustments, compiler strategies, and platform-specific requirements outlined below.

---

## 1. Event Loop Architecture: Main Callbacks vs. Traditional Loops

On desktop platforms (Windows, Linux, macOS), a standard `while Running do` loop works as expected. However, **on iOS and Android (as well as Web/Emscripten), blocking the main thread with a custom loop freezes the OS event pump**, resulting in "Application Not Responding" (ANR) crashes.

### Recommended Approach: SDL3 App Callbacks
SDL3 introduces dedicated application lifecycle callbacks designed specifically to unify desktop and mobile execution models:

* `SDL_AppInit`: Initialize SDL3, create the window/renderer, and build the `TGuiSDL3Host` UI tree.
* `SDL_AppIterate`: Execute one frame update (`Host.Render` and `SDL_RenderPresent`).
* `SDL_AppEvent`: Forward incoming OS/SDL events directly to `Host.ProcessEvent(Event)`.
* `SDL_AppQuit`: Clean up resources and shut down gracefully.

By offering an optional `TGuiApplication` runner or structuring demos around SDL3 Main Callbacks, the exact same application code can run across desktop and mobile without platform-specific loop workarounds.

---

## 2. Target Platforms & Compiler Strategies

| Target Platform | Recommended Compiler | Packaging & Linking Requirements |
| :--- | :--- | :--- |
| **Linux (x64 / ARM64)** | **Free Pascal (FPC 3.2.2+)** or Delphi (FMXLinux / Enterprise) | Link against system-installed `libSDL3` and `libSDL3_ttf` or bundle `.so` files alongside the binary with `RPATH` set. Ideal for desktop Linux and ARM64 devices (e.g., Raspberry Pi). |
| **macOS (Intel & Apple Silicon)** | **Delphi** (macOS ARM64 / Universal) or **FPC** | Package `libSDL3.dylib` and `libSDL3_ttf.dylib` inside the application bundle under `Contents/Frameworks/`, adjust `@rpath`, and code-sign the bundle. |
| **Android** | **Delphi** or **FPC** (via LAMW / `fpcupdeluxe`) | SDL3 provides a standard Java activity (`SDLActivity.java`). Compile the Pascal application as a shared library (`libmain.so`) loaded by SDL3 at startup. |
| **iOS** | **Delphi** (Enterprise / Architect) or **FPC** | iOS restricts third-party dynamic libraries. Compile and **statically link** SDL3 and SDL3_ttf (`.a` static libraries) directly into the app executable. |

---

## 3. Core Framework Adjustments

### A. Touch Input & High-DPI Scaling (Retina / Mobile)
* **Touch Events:** While SDL3 can synthesize mouse events from touch input by default, native mobile responsiveness requires handling `SDL_EVENT_FINGER_DOWN`, `SDL_EVENT_FINGER_MOTION`, and `SDL_EVENT_FINGER_UP` directly inside `TGuiSDL3Host.ProcessEvent` to support multi-touch gestures (pinch-to-zoom, smooth inertial scrolling).
* **DPI / Pixel Density:** Query `SDL_GetWindowDisplayScale` or `SDL_GetWindowPixelDensity` so layout coordinates, hit-testing, and font rendering scale crisply on Retina (macOS/iOS) and high-DPI Android displays.

### B. Virtual On-Screen Keyboard (Mobile Text Input)
* On desktop systems, physical keyboard events arrive automatically.
* On iOS and Android, focusing an editable control (such as a text box or code editor) must explicitly invoke `SDL_StartTextInput(Window)` to raise the virtual keyboard, and `SDL_StopTextInput(Window)` when focus is lost.

### C. Cross-Platform Asset & File Loading
* On Android, bundled resources (themes, icons, `.ttf` fonts) are compressed inside the `.apk` archive rather than exposed on a standard filesystem path.
* Replace direct `TFileStream` or OS file calls with **`SDL_IOFromFile`** (SDL3's I/O stream abstraction). Passing a relative path to `SDL_IOFromFile` automatically resolves files via the Android `AssetManager` on Android and standard filesystem paths on desktop/iOS.

### D. Cross-Compiler XML Layout Support
* Currently, XML layout loading is marked as Delphi-only (typically due to `Xml.XMLDoc` / MSXML dependencies).
* Abstracting the XML parser interface to support Free Pascal's `laz2_DOM` / `XMLRead` units will enable XML-driven UI definitions across Linux, macOS, Android, and iOS under both compilers.

---

## 4. Optional Hybrid Approach: FireMonkey (FMX) as a Mobile Host

For Delphi developers targeting Android and iOS who prefer to avoid maintaining custom Java (`SDLActivity`) glue or Xcode/Gradle overrides:

1. **Use FMX as a Lightweight Window Host:** Let a minimal FireMonkey form handle mobile app lifecycle, permissions, and native surface creation.
2. **Attach SDL3 to the Native View:** Retrieve the underlying native handle from the FMX form (`ANativeWindow` on Android, `UIView` on iOS, or `HWND` on Windows) and pass it into `SDL_CreateWindowWithProperties` using the appropriate SDL3 window property key (`SDL_PROP_WINDOW_CREATE_ANDROID_WINDOW_POINTER`, `SDL_PROP_WINDOW_CREATE_UIKIT_WINDOW_POINTER`, etc.).
3. **Keep Desktop 100% Native SDL3:** Continue using pure SDL3 window creation on Windows, Linux, and macOS with zero FMX dependency.
