# Windows 11 themes, application windows and ribbons

**Implemented** · All five phases have code and automated coverage. The [physical desktop checklist](#physical-desktop-checklist) remains open.

[Developer guide](DEVELOPER_GUIDE.md#desktop-windows-and-ribbons) · [Test Lab preview](../Examples/01_test_lab/README.md#desktop-ribbon) · [Validation results](#verification-record)

[Run Folio](../Examples/04_folio/README.md) · [Light preset](../Themes/Win11Light.gui-theme.ini) · [Dark preset](../Themes/Win11Dark.gui-theme.ini)

The **Folio** notebook opens in the custom frame with its ribbon visible. Use `-native` to choose the OS frame and `-simple` for a single row of commands. The everyday client has a notebook sidebar, search and a single row of commands. The document editor uses the same note, commands and search field with a Quick Access Toolbar and ribbon. Both support light, dark and system appearance.

## Independent choices

| Choice | Options | Keep compatible |
| --- | --- | --- |
| Appearance | Win11 Light, Win11 Dark or Follow System | Existing Dark, Studio and Reactor themes and INI files |
| Density | Comfortable or Compact | Application sizing overrides and DPI scaling |
| Main window | System frame, integrated title bar or fully custom frame | Existing renderer supplied to `TGuiSDL3Host` |
| Commands | Menu, simple command bar or ribbon | Shared `TGuiAction`, shortcuts, command palette and toolbars |

A regular app can adopt the themes alone. A Studio app can use the ribbon. Keep window ownership, theme selection and layout independent of one another.

## 1. Establish the look in a real client

- [x] Add `GuiWin11LightTheme` and `GuiWin11DarkTheme` using the existing `TGuiTheme` and `TGuiThemeMetrics`. Round-trip both through INI and the theme designer. Preserve old defaults when new keys are missing.
- [x] Start with 14 logical pixels for body text, 32 for comfortable inputs, 26 for compact inputs, 4 for control corners, 8 for larger surfaces and a 4/8/12/16 spacing scale. Measure actual glyphs. Prefer Segoe UI on Windows when installed and allow the application's font elsewhere.
- [x] Try a pale blue-gray frame and white content in light mode, charcoal and a slightly lighter surface in dark mode. Use a short accent underline on the selected tab, a vertical accent on the selected navigation row and a separate keyboard focus outline. Reserve strong fills for primary actions. Use original line icons sized for small and large commands.
- [x] Add opt-in Follow System via [SDL_GetSystemTheme](https://wiki.libsdl.org/SDL3/SDL_GetSystemTheme) and `SDL_EVENT_SYSTEM_THEME_CHANGED`. Use a configurable fallback for unknown. Preserve explicit choices. Update open popups and detached windows together.
- [x] Build the simple Folio view with a standard OS frame first. Reuse toolbar overflow, list selection, edit controls and existing actions. Start with search, new note, favorite, delete and undo. Add a reusable navigation pane or command bar only where the existing components fall short.

**Ready when** switching theme preserves the note, selection, focus and scroll position. Check normal, hover, pressed, disabled, checked, selected and focused states on light and dark surfaces. Review hard-coded colors in controls, especially menus, editors, tooltips and detached dialogs. Preserve intentional content colors such as swatches and meters.

### Phase 1 evidence

- `Win11ThemeTests` passed on Delphi Win64 and FPC Linux64, covering contrast, designer export and reload, fallback, live switching, retained selection and scroll, popup layers and a detached dialog. The system change was a synthetic SDL event.
- Test Lab passed 1,532 checks on Win64 and 1,281 on Linux64 with six theme choices. The two Windows presets are also available in the runtime theme designer.
- Folio passed nine checks on each platform using SDL's dummy video driver. Reviewed the Win64 light and dark client captures. Its four commands fit as icons at 420 logical pixels. The stock icon toolbar remains available for menus with more commands.
- The first Folio milestone used a native frame and in-memory notes. Phase 4 added file persistence. Physical desktop appearance, system theme changes, snapping and mixed-DPI behavior still need separate checks.

## 2. Make the main window a first-class option

- [ ] Prototype the riskiest behavior first. Try a resizable SDL main window with a working title-bar search box, native caption buttons and working Snap Layouts on Windows. Establish which frame modes the backend can actually support.
- [x] Add an optional `TGuiAppWindow` with explicit ownership. Creation owns the SDL window and renderer it creates. Attaching borrows the caller's renderer and window and must leave them usable after detach. Unregister callbacks and release owned resources in reverse order, including on partial failure.
- [x] Add a retained `TGuiTitleBar` with leading, center and trailing content. Reserve caption buttons and a draggable area. Shorten long titles, collapse search to an icon and overflow low-priority actions before they collide. Keep interactive children and popups out of drag regions.
- [x] Reuse the desktop peer's SDL hit-testing experience for movement and resizing. Cache regions after layout. [SDL_SetWindowHitTest](https://wiki.libsdl.org/SDL3/SDL_SetWindowHitTest) can fail on unsupported platforms. Fall back to the system frame with the command strip inside the client area.
- [x] Isolate native code in a Windows adapter. Prefer retaining OS caption behavior. For custom Win32 captions, handle `WM_NCHITTEST` and `HTMAXBUTTON` for the maximize region as described in [Microsoft's Snap Layouts guidance](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/ui/apply-snap-layout-menu). Preserve existing SDL event processing. Keep the system frame as the default.
- [ ] Cover active and inactive captions, drag to restore, edge and corner resize, double-click, right-click system menu, Alt+Space, minimize, maximize, restore, cancelable close and monitor changes. Follow [Windows title bar behavior](https://learn.microsoft.com/en-us/windows/apps/design/basics/titlebar-design). Use solid backgrounds as the baseline. Treat OS backdrop effects as optional enhancements.

**Ready when** text selection in search never drags the window, the blank title area does, and caption controls remain reachable at small sizes. Verify both owned and borrowed paths. Check real Windows snapping, scaling and taskbar behavior separately from automated geometry tests.

### Phase 2 evidence

- [Application window](../Source/PasSDL3.GUI.Window.pas), [title bar](../Source/PasSDL3.GUI.Controls.TitleBar.pas) and [Win32 adapter](../Source/PasSDL3.GUI.Window.Win32.pas) are available. Folio accepts `-custom` and `-integrated`.
- [AppWindowTests](../Tests/AppWindowTests.dpr) passed with both compilers on SDL dummy and with hidden windows on the Windows video driver. The tests cover 1,021 layout widths, borrowed and owned resources, close veto, off-screen placement, fallback and native hit tests for drag, search and custom maximize.
- The Win32 tests exercise the message handler. They do not verify the visible Snap flyout, integrated caption painting, system menu, physical gestures or multi-monitor transitions. Leave these checks open for a real desktop.

## 3. Build the first usable ribbon

- [x] Introduce `TGuiRibbon` with tabs and labeled groups. Let groups host large buttons, stacked smaller buttons, split buttons, toggles, existing controls and an optional dialog launcher. Use the existing control tree for interaction and focus.
- [x] Build Home with Clipboard, Font, Paragraph and Styles. Include a large Paste action, font and size combos, alignment toggles and a selectable style gallery. Keep right-aligned commands such as Share separate from tabs.
- [x] Bind each command once through `TGuiAction`. A Quick Access button, menu item, keyboard shortcut, command palette result and overflow entry must reflect the same enabled and checked state. Avoid duplicated subscriptions when a group moves.
- [x] Size using measured content and per-group collapse priorities. Narrow the gallery first, use small command presentations next, then collapse whole groups to labeled flyouts. Overflow remaining commands at the smallest size. Reverse the sequence as space returns. Preserve focused edits and avoid oscillating between layouts.

**Ready when** the user can invoke the same command exactly once from each surface, and reach all commands with a narrow window, long translated labels or larger text. Resizing across a threshold must preserve a partially entered value.

### Phase 3 evidence

- The [ribbon unit](../Source/PasSDL3.GUI.Controls.Ribbon.pas) reuses the control tree for focus, hit testing and action links. The [Home tab](../Examples/04_folio/Folio.App.pas) includes a split Paste command, a selectable font gallery, title alignment and wrapping.
- [RibbonTests](../Tests/RibbonTests.dpr) verifies shared state and execution, gallery reduction before command collapse, a live editor moving into a flyout, overflow and restoring the same edit and selection. Groups accept arbitrary editors with a caller-supplied width. Size these for the smallest supported flyout.

## 4. Finish the document workflow

- [x] Add expanded, single-row and tabs-only ribbon modes. In tabs-only mode, open a temporary panel and restore document focus after a command or Escape.
- [x] Add contextual tabs such as Picture when an image is selected. Restore the previous valid tab on deselection. Add a File view for recent notes, open, save and settings.
- [x] Implement Alt key hints, arrows, Tab, Enter and Escape with consistent focus return. Respect text composition and existing shortcut routing. Expose descriptive command names and document any gaps in native assistive technology support.
- [x] Save ribbon mode, pinned action IDs and window placement independently of theme. Ignore missing IDs and recover off-screen windows. Support declarative ribbon layout and action IDs in XML while keeping native resource creation in host code.

**Ready when** keyboard-only editing, popup dismissal and layout restoration work after restart. Removing a contextual tab while its popup is open must leave valid focus.

### Phase 4 evidence

- [Folio](../Examples/04_folio/README.md) saves a local UTF-8 notebook with a backup and checks before discarding edits. File and View are ribbon tabs. Recent reorders the notebook list by visit. Text formatting is a session preference for the whole editor.
- Tests exercise Alt, tab and group hints, Enter, Escape dismissal, contextual tab removal, disconnected actions and restoring saved settings with duplicate or obsolete IDs. [Delphi XML tests](../Tests/RibbonXmlTests.dpr) cover action lookup, a gallery, an embedded edit and cleanup on failure. Native accessibility bridges remain outside the implementation.

## 5. Verify and publish

- [x] Add Test Lab pages for theme states, title-bar regions and ribbon layout. Keep Folio as a standalone example for main-window behavior.
- [x] Automate theme round trips, action lifetime, hit rectangles, fallback, collapse order, keyboard focus and persistence. Capture both layouts in both themes at 100%, 125%, 150% and 200%. Include a simulated narrow window and a long document name. Check real snapping separately.
- [x] Compile and run applicable tests with Delphi Win64 and FPC Linux64. Check existing examples and themes for regressions.
- [x] Record separately which combinations were physically tested on Windows and Linux, including mixed-DPI monitor moves, Snap Layouts, maximized bounds, taskbar restore, system menus and desktop dialogs.
- [x] Publish screenshots and examples for adopting just a theme, creating an application window and binding a full ribbon. Document platform fallbacks and which interactions still need real-device checks.

### Verification record

Checked on 2026-12-13 with the repository binding submodule and SDL3/SDL3_ttf.

| Check | Delphi 37 Win64 | FPC 3.2.2 Linux64 |
| --- | --- | --- |
| [Full runner](../Tests/run-tests.sh) with SDL dummy | 112 builds passed | 111 builds passed in a local Linux copy |
| Test Lab, 29 sections and six appearance choices | 1,548 checks passed | 1,297 checks passed |
| Theme, font density and ribbon tests | 23 theme and 30 ribbon checks | Same tests passed |
| [Application windows](../Tests/AppWindowTests.dpr) | Dummy and hidden Win32 windows, native hit-test messages | Dummy and hidden X11 windows through WSL, custom frame and integrated fallback |
| Folio with `-self-test` | 23 dummy checks, 24 on the Windows driver | 23 dummy and X11 checks |
| XML | Delphi loader and action resolver tested | Delphi-only dependency |
| [Class inventory](../Tests/AllPublicApiTests.dpr) | 121 classes | 121 classes |

The suite includes the existing basic window, shop menu and Reactor HUD smoke tests. The Linux runner skipped the emoji pixel assertion with its default font set. The SDL tests passed with the installed Segoe UI Emoji file supplied explicitly. After the full suites, an additional Escape test caught an embedded edit consuming the key. The enclosing flyout now handles dismissal while the first Escape during composition still cancels only the composition. The focused rerun covered RibbonTests, AppWindowTests, CoreTests, SDLTests, ActionTests, PromptTests, AllPublicApiTests, Folio and Test Lab on both targets. Source style and dependency checks passed.

### Folio and ribbon refinement

- [x] Launch Folio as a GUI application with a custom caption, search and Save, Undo and Redo. Keep `TGuiAppWindow` native by default for other clients. Scale the first window to fit the usable work area. Retain the previous Folio launch flags and migrate the old favorite pin.
- [x] Add tab and caption fonts, colored command icons, a split Paste caption, style previews and note excerpts. Update both Windows presets and round-trip their input underline color.
- [x] Rebuild the ten focused suites on both targets, including Win11ThemeTests, and run hidden Win32 and X11 checks. The Windows tests compare the custom client and window heights, check hit regions and verify size after minimum-size setup and placement restore. Folio also passed with `-native`, `-native -simple`, `-integrated`, `-simple` and `-custom -ribbon -compact -dark`. The full runner counts above precede this refinement.

The [light ribbon](images/folio-ribbon-light.png), [light client](images/folio-light.png), [dark ribbon](images/folio-ribbon.png) and [Test Lab preview](images/test-lab-ribbon-light.png) are SDL captures. Run `Folio.exe -self-test -scales` to reproduce 16 scaled frames and two narrow layouts. These use SDL render targets and a 460 × 680 narrow viewport. The full Test Lab capture run produced 450 BMP files and passed 2,454 checks. Captures demonstrate layout and raster scaling. They cannot establish OS gesture behavior.

## Physical desktop checklist

No hands-on Windows or Linux desktop session was performed. Hidden native windows, synthetic events and offscreen captures are recorded separately above.

- [ ] **Windows 11** — Run Folio with `-integrated` and `-custom`. Check native caption visibility, hover over maximize to open Snap Layouts, select a layout and compare snapped and maximized bounds with the work area. Check taskbar minimize and restore.
- [ ] **Windows input** — Select text in search, drag the blank caption, double-click it, drag down from maximized, use Alt+Space and the right-click system menu. Resize from all edges and corners. Repeat with a modal dialog visible.
- [ ] **Linux desktop** — Check custom drag and resize on X11 and Wayland with a window manager. Confirm normal title-bar behavior on fallback, including maximize, minimize and close.
- [ ] **Both platforms** — Change the OS appearance with System selected, then with an explicit theme. Check an open popup, a detached dialog, inactive windows and keyboard focus.
- [ ] **Mixed DPI** — Move between differently scaled displays at 100%, 125%, 150% and 200%. Check type, pointer alignment, caption buttons and minimum window size. Close on a secondary display, disconnect it and verify restored placement.
