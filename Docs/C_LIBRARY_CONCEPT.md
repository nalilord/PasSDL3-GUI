# Concept: SDL3_pgui, a shared library for other languages

[Overview](../README.md) · [Architecture](ARCHITECTURE.md) · [Developer guide](DEVELOPER_GUIDE.md) · [Form Designer](../Tools/FormDesigner/README.md)

**Status:** proposal. Nothing here is part of the framework yet. A throwaway prototype answered the technical questions below.

**Goal:** a C, C++, C#, Python or Rust program that already uses SDL3 opens a form from the Form Designer, reacts to its
events and changes its controls, without knowing that Pascal is involved.

## Summary

- Ship `SDL3_pgui.dll` and `libSDL3_pgui.so` with one C header, used like SDL3_ttf.
- Do not wrap 117 elements by hand. Expose about 40 general functions: open XML, find a control, set a property by name,
  connect an event by name. New controls and properties then work without a change to the library.
- Generate typed classes for each language from a description that the library writes itself.
- Build with Delphi on both platforms first. It is the only compiler that takes the XML loader and property system as they are.

## What it looks like

```c
#include <SDL3_pgui/SDL_pgui.h>
static void SDLCALL Save(void *userdata, PGUI_Event *event)
{
    PGUI_Control form = *(PGUI_Control *)userdata;
    char *name = PGUI_GetText(PGUI_Find(form, "NameEdit"), "text");
    SDL_Log("Saving %s", name);
    SDL_free(name);
}

int main(int argc, char **argv)
{
    bool running = true;
    SDL_Init(SDL_INIT_VIDEO);
    PGUI_Host *gui = PGUI_CreateWindow("Settings", 640, 440, SDL_WINDOW_RESIZABLE);
    PGUI_Control form = PGUI_LoadXML_IO(PGUI_GetRoot(gui), SDL_IOFromFile("Settings.xml", "r"), true);
    if (!form) SDL_Log("%s", SDL_GetError());
    PGUI_Connect(PGUI_Find(form, "SaveButton"), "onClick", Save, &form);
    while (running) {
        SDL_Event event;
        while (SDL_PollEvent(&event)) {
            if (event.type == SDL_EVENT_QUIT) running = false;
            PGUI_ProcessEvent(gui, &event);
        }
        PGUI_Render(gui);
    }
    PGUI_DestroyHost(gui);
    SDL_Quit();
    return 0;
}
```

`Settings.xml` is the [sample form](../Tools/FormDesigner/Settings.xml) of the designer. A program that owns its window and
renderer calls `PGUI_CreateHost(renderer)` instead, and draws the GUI over its own frame.

## What the prototype showed

| Question | Result |
| --- | --- |
| Can another language drive it? | Yes. C# on Windows, C and Python on Linux: attach to the host's own renderer, click a button, receive the callback. |
| Do XML forms work? | Yes with Delphi on Windows and Linux. Not with Free Pascal 3.2.2. |
| Do they need COM on Windows? | Not with Delphi's OmniXML parser. MSXML, the default, would ask every host to initialize COM. |
| How much does the general interface reach? | 117 elements, 615 properties and 126 events. The events have 37 different signatures. |
| Is a property set as text fast enough? | 1.8 µs per call on this machine. 500 changes in each frame take about 1 ms. |
| What happens with a stale handle or a bad value? | A normal error. `TGuiControlRef` already notices when a control is freed. |
| Does it disturb the host? | Not in what was checked: floating point settings on both platforms, and signal handlers with Free Pascal on Linux. |
| How large is it? | Windows 5.0 MB, Linux 11.3 MB with Delphi. Free Pascal 2.6 MB without XML. |

All runs used SDL's dummy video driver. Real windows, other compilers and long sessions are still untested.

## Architecture

```text
C#, Python, Rust, C++ classes     generated from pgui-api.json
              │
        SDL_pgui.h                about 40 C functions
              │
   library SDL3_pgui              handles, UTF-8, errors, callbacks
              │
 PasSDL3-GUI: loader, properties, controls, host      unchanged
              │
      SDL3 and SDL3_ttf           shared with the host program
```

The library is a thin layer in its own folder, `Library/`. The framework does not depend on it.

### Functions

| Group | Functions |
| --- | --- |
| Start and frame | `Version`, `CreateHost`, `CreateWindow`, `DestroyHost`, `AddFont`, `SetTheme`, `ProcessEvent`, `Render` |
| Input questions | `WantsMouse`, `WantsKeyboard`, `WantsTextInput`, so that a game knows what to ignore |
| Controls | `GetRoot`, `LoadXML`, `LoadXML_IO`, `CreateControl`, `Find`, `DestroyControl`, `SetBounds`, `GetBounds`, `SetFocus`, `ShowModal` |
| Properties | `SetText`, `GetText`, `SetFloat`, `GetFloat`, `SetTexture` |
| Events | `Connect`, `Disconnect`, `PollEvent` |
| Lists, tables, trees | `AddItem`, `SetCell`, `GetCell`, `RemoveItem`, `ClearItems`, `CountItems` |
| Description | `GetAPI`, which returns every element, property, choice and event as JSON |

All start with `PGUI_`. Property and event names are those of the XML: `style.cornerRadius`, `onClick`.

Three things need code of their own, because the property system does not cover them today: position and size, the content
of lists and trees after loading, and images from an `SDL_Texture`.

## Rules at the border

| Topic | Rule |
| --- | --- |
| SDL | Host and library use the same shared SDL3 and SDL3_ttf. A host with SDL linked statically cannot share its window. `CreateHost` checks the version. |
| Controls | A 32-bit number, never a pointer. Zero is invalid. Numbers of freed controls are recognized and not reused at once. |
| Errors | Functions return `false`, 0 or `NULL` and set `SDL_GetError`, as SDL does. No Pascal exception leaves the library. |
| Text | UTF-8 in both directions. The caller releases returned text with `SDL_free`. |
| Callbacks | They run inside `ProcessEvent` or `Render`. They may change and destroy controls, including the sender. They must not throw. |
| Languages without easy callbacks | `PollEvent` delivers the same events from a queue. Events that need an answer, such as a close query, need a callback. |
| Threads | One thread for each host, the one that owns the renderer. Others use `SDL_RunOnMainThread`. |
| Growth | Structs that may grow start with their size. Functions are only added within a major version. |
| Unloading | Not supported while the process runs. |

### Events

One callback type serves all 37 signatures. The struct holds the control, the event name, an index, a column, a text and an
answer. Most events only name their sender. Drag and drop, custom painting and sorting pass Pascal objects and come later.

## Compiler

| | Delphi | Free Pascal |
| --- | --- | --- |
| XML and properties | Work as they are | Need extended RTTI, which 3.2.2 lacks. Property tables would have to be generated and the XML reader replaced. |
| Targets | Win64 and Linux x64 proven here | Linux x64 proven here without XML. Could add ARM64. |
| Who can build it | Owners of an edition with the Linux compiler | Everyone, and public CI |

**Recommendation:** Delphi for the first releases. Users of the library only need the binaries. The generated description
from `GetAPI` is also most of what Free Pascal would need, so that road stays open.

Delphi for Linux needs two corrections in the SDL3-for-Pascal fork:

- `ctypes.inc` declares `cint32`, `cuint32` and `DWord` through `LongInt` and `LongWord`. These have 64 bits in Delphi for Linux.
  Every SDL struct is then misread. In the prototype, mouse clicks did not arrive until this was changed.
- `SDL3.pas` uses the units `X` and `XLib`, which only Free Pascal has.

The Linux build must link against the oldest system it should run on. The prototype needs glibc 2.34.

## Language packages

`GetAPI` feeds a generator in `Tools/`. It writes what is tedious and error-prone by hand:

```python
form = gui.load("Settings.xml")
form.SaveButton.on_click = lambda event: save(form.NameEdit.text)
form.VolumeSlider.value = 0.5
```

| Language | Package | Why this order |
| --- | --- | --- |
| C, C++ | Header, import library, CMake files. C++ classes in one header | Base for all others |
| Python | Wheel on `ctypes` | Quickest to try, no compiler needed |
| C# | NuGet package | Large group of desktop developers |
| Rust | `pgui-sys` and a safe layer | Needs the most design for ownership |

The Form Designer needs no change for this: its XML files work in every language. Later its Code page could write C#, Python
or C++ instead of Pascal.

## Steps

| Step | Content | Done when |
| --- | --- | --- |
| 1. Core | Binding fixes, handles, errors, frame functions, XML, properties, simple events | The C program above runs on Windows and Linux with a real window |
| 2. Complete basics | Lists, tables, trees, remaining events, `PollEvent`, textures, dialogs | A Python port of the settings form with a filled table needs no Pascal |
| 3. Description | `GetAPI`, generator, C++, Python and C# packages | Adding a property to a control needs only a new generator run |
| 4. Release | Zip files, CMake, wheel, NuGet, versioning rules | Installs on a machine without Delphi and passes the same tests |
| 5. Extensions | Custom painting and custom controls from other languages, Rust, designer output for other languages | A meter drawn in C# works inside a form |

Each step can stop there and still be useful. Test through the C interface: the same script of calls from C, Python and
C#, 100,000 created and destroyed controls without growth, wrong handles and text in every function, and callbacks that
destroy their sender.

## Risks

- **Promises.** Property names become public in every language. Renaming one then breaks other people's programs. The library
  needs a list of old names or a rule against renaming.
- **Mistakes at run time.** `SetText(c, "captoin", ...)` compiles. The generated classes prevent this, plain C does not.
- **Two SDL copies.** Common in Rust and Go programs that link SDL statically. The error message must say so clearly.
- **The name.** `SDL3_pgui` follows SDL3_ttf and could look official. The README should say that it is a separate project.

## Decisions needed

1. **Compiler:** Delphi first, as recommended, or wait for a Free Pascal build that everyone can repeat?
2. **First language after C:** Python, as recommended, or C#?
3. **Scope of the first release:** steps 1 to 3, as recommended, or already after step 1 as a preview?
