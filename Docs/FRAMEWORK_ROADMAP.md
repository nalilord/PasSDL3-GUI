# Framework roadmap

[Overview](../README.md) · [Control roadmap](CONTROL_ROADMAP.md) · [Cross-platform plan](PasSDL3-GUI-Cross-Platform-Guide.md) · [Architecture](ARCHITECTURE.md) · [Test Lab](../Examples/01_test_lab/README.md)

**Goal** — Make it quick to build a live tool in Pascal and practical to grow it into a polished SDL3 desktop application. Keep the existing retained control tree, ownership model and event API. Developers can opt into the new convenience APIs and diagnostics.

The reference workflow is a media editor. Edit a selected layer, undock its inspector, inspect a layout problem, browse a large asset library and restore the workspace after restarting. Use this same workflow to check that the parts work together.

| Order | Priority | Observable outcome |
| --- | --- | --- |
| 1 | [Performance and diagnostics](#1-performance-and-diagnostics) | Reproduce frame costs and remove avoidable work |
| 2 | [Developer experience](#2-developer-experience) | Create a live inspector with safe bindings and common commands |
| 3 | [Professional docking](#3-professional-docking) | Rearrange, save and recover the editor workspace |
| 4 | [Runtime developer tools](#4-runtime-developer-tools) | Diagnose a control inside the running application |
| 5 | [Advanced data handling](#5-advanced-data-handling) | Navigate, edit and import large collections responsively |
| 6 | [Control collection](#6-control-collection) | Deliver all sixteen controls through the public API |

## Delivery status

All six priorities and all 16 controls are implemented. The [control index](CONTROLS.md)
now includes the [desktop additions](WINDOWS_DESKTOP_PLAN.md). See the [interactive examples](GALLERY.md#more-controls-in-test-lab),
[verification record](#verification-and-evidence) and [renderer measurements](#rendering-measurements).

| Final checks | Delphi 37 Win64 | Free Pascal 3.2.2 Linux64 |
| --- | --- | --- |
| Test programs, category imports and example runs | 107 passed | 107 passed |
| Test Lab, 28 sections across three themes | 983 passed | 732 passed |
| XML declarations | Passed | Delphi only |
| Additional screenshot run | — | 1,179 passed |

The suites used SDL dummy video. Linux ran from a fixed copy with a local emoji font.
The Linux shell was terminated twice during compilation. Execution resumed at the
interrupted projects, and the 107 distinct project names matched the Windows run in order.
The new controls use the existing retained tree and public facades. Development tools
remain opt-in. The [control roadmap](CONTROL_ROADMAP.md#existing-control-improvements)
lists separate follow-up ideas.

### Physical checks still needed

- Move windows between monitors at different scales. Disconnect one display and
  restore the saved layout. Confirm native focus and placement after reconnecting.
- Drag files from a desktop file manager to both the main and detached windows,
  then repeat with Escape and by leaving the target before releasing the pointer.
- Check animated detached windows on an accelerated renderer. The Windows
  Direct3D 11 measurements below cover the main window.

## 1. Performance and diagnostics

- [x] **Reproducible baseline.** Add a repeatable benchmark for static and changing captions, buttons, layout, scrolling and detached windows. Report median and p95 frame time, warm-up, sample count, compiler, driver and resolution.
- [x] **Rendering statistics.** Separate layout, paint, text rasterization, submission and desktop transfer costs. Count primitives, batches, texture uploads and readbacks. Keep instrumentation optional.
- [x] **Text and texture caching.** Use fast lookup, bounded memory and eviction. Preserve text, colour and renderer identity, font invalidation, emoji alignment and caller ownership of textures.
- [x] **Layout and dirty rendering.** Measure tree traversal and avoid redundant layout and painting where beneficial. Cover moving, hiding, resizing, overlapping, scrolling, animation, caret blinking and arbitrary game backgrounds. Preserve full repaint when the destination cannot be reused.
- [x] **Geometry and draw batching.** Combine compatible draws without changing order, clipping, texture state, transparency or custom paint behaviour. Compare output and submission counts.
- [x] **Resource monitoring.** Report live objects, estimated texture and surface bytes, peak usage, cache hits, misses and evictions. Check repeated create, detach, destroy and renderer replacement cycles.
- [x] **Desktop windows.** Measure one and two detached palettes. Avoid unnecessary pixel transfers while preserving live updates, redocking and access to application textures.

**Acceptance** — Repeat the 256-label benchmark at 16, 128, 129 and 256 distinct captions plus 64 changing values. Compare frame times and memory before and after. Aim for a warm p95 below 2 ms at 256 unique captions on the original software setup. Treat this as a reference target specific to that machine. Verify the accelerated Windows path independently.

## 2. Developer experience

- [x] **Optional UI builder.** Build a compact panel with stable control identities, predictable ownership and no duplicate handlers. Preserve focus and uncommitted edits when updating a dynamic panel.
- [x] **Two-way bindings.** Support typed reads and writes, validation, silent model refresh, cancellation and safe disposal. Handle a selection change during a drag or text edit.
- [x] **Actions and commands.** Share caption, icon, enabled and checked state and execution across menus, toolbars, buttons and the command palette.
- [x] **Shortcut routing.** Resolve conflicts across focused editors, popups, modals, workspaces and application shortcuts. Respect disabled actions and key repeat.
- [x] **Undo and redo.** Group continuous edits into a single operation. Allow cancellation and per-document histories. Integrate with existing editor histories without recording an edit twice.
- [x] **Input capture queries.** Expose mouse, keyboard and text capture to the host application. Cover drag release, focus loss and desktop peers.
- [x] **Automatic forms.** Generate a labelled inspector from explicit property descriptions including bounds, choices, defaults, help, formatting and read-only state.

**Acceptance** — Implement a Transform inspector with position, opacity, visibility and colour. Switch between layers, reject invalid values, cancel with Escape, undo one drag in one step and remove a selected layer safely. Invoke the same action by menu, toolbar, shortcut and palette. Compare setup code and interaction steps with the original Test Lab example.

## 3. Professional docking

- [x] **Docking model.** Implement `TGuiDockSpace` with stable panel IDs, tab groups and nested horizontal and vertical splits. Preserve existing tool window edges and workspace or desktop scope.
- [x] **Tab interaction.** Reorder tabs, detach and redock them, move between groups and retain focus. Share the tab behaviour with `TGuiDocumentTabs`.
- [x] **Drop previews.** Show valid center and edge targets, respect minimum sizes, preview the final bounds and restore the original layout on Escape.
- [x] **Named workspaces.** Serialize and restore split ratios, tab order, active tabs, visibility, floating bounds and panel state. Handle missing panels, duplicate IDs and invalid files safely.
- [x] **Monitor recovery.** Keep windows reachable after display removal, scale changes and negative desktop coordinates.
- [x] **Auto-hide and maximize.** Pin and reveal edge panels, maximize a pane and restore its previous position without losing sibling state.

**Acceptance** — Save two distinct layouts, restart, switch layouts and restore a two-monitor layout on one display. Verify focus, menus, modal input, drag cancellation and bounds at 100%, 150% and 200% when those displays are available.

## 4. Runtime developer tools

- [x] **Picker and hierarchy.** Select a live control by pointing at it or browsing its parent tree. Handle detached windows and disappearing controls safely.
- [x] **Layout inspector.** Overlay local and absolute bounds, padding, margins, anchors, clipping and hit regions.
- [x] **Style editor.** Inspect resolved colours, fonts, roles and metrics. Preview changes and revert individual edits.
- [x] **Event monitor.** Trace event routing and handling with filters. Avoid recording passwords and private text.
- [x] **Focus inspector.** Show focus, hover, pressed and captured controls, active popups and modal ownership.
- [x] **Render profiler.** Connect the first priority's counters to per-frame and per-control views.
- [x] **Resource inspector.** Browse textures, fonts and cache usage while respecting renderer and resource lifetimes.
- [x] **Theme designer.** Edit and compare presets, undo changes and round-trip themes through INI export and import.

**Acceptance** — Locate a clipped label and a swallowed shortcut in a running application. Correct the style and reload the exported theme. Closing the inspected window must release references safely. Verify that tools can be disabled in production builds.

## 5. Advanced data handling

- [x] **Shared selection.** Use stable item keys across lists, grids, trees and thumbnails. Support keyboard ranges, Ctrl toggles, rectangle selection, edge scrolling and cancellation.
- [x] **Column layout.** Reorder, resize, hide, show and persist columns by stable ID. Freeze rows and columns. Keep the editor, hit tests and header aligned during two-axis scrolling.
- [x] **Sorting and filtering.** Add multi-column sorting, stable ordering and provider-side sort and filter requests. Preserve selection through view changes.
- [x] **Embedded controls.** Host editable cells in grids and list views. Handle focus, validation, commit, cancellation and reuse during scrolling.
- [x] **Virtualization.** Support large lists and trees and skip offscreen grid columns. Share data access contracts where practical.
- [x] **Asynchronous providers.** Load pages on demand, show loading and error states, cancel obsolete requests and apply results on the UI thread. Ignore stale results after destruction or a query change.
- [x] **Desktop drops.** Receive external file drops, preview the target and route paths to the correct workspace or detached window. Keep existing internal drag operations working.

**Acceptance** — Scroll a million virtual rows by 100 columns and count provider calls against visible cells plus documented overscan. Sort, filter, edit and reorder selected records. Deliver delayed responses out of order. Import multiple files into a detached asset browser and verify cancellation.

## 6. Control collection

The two docking controls from priority 3 are included once. The [control index](CONTROLS.md) links each class to its source, guide and interactive example.

| Done | Public class | Test Lab interaction |
| --- | --- | --- |
| [x] | `TGuiVectorEdit` | Edit two to four axes, step values and reset one component |
| [x] | `TGuiTransformEdit` | Adjust translation, rotation and linked scale in one inspector |
| [x] | `TGuiAngleEdit` | Drag through the wrap point and type an exact angle |
| [x] | `TGuiPlot` | Stream multiple lines and inspect a sample |
| [x] | `TGuiHistogram` | Compare bins and colour channels with empty and constant input |
| [x] | `TGuiSparkline` | Draw compact trends in a dashboard and a scrolling row |
| [x] | `TGuiConsole` | Submit application commands with history and completion |
| [x] | `TGuiLogView` | Filter severity, copy entries and pause automatic scrolling |
| [x] | `TGuiTextureViewer` | Zoom, pan, inspect pixels and isolate colour and alpha channels |
| [x] | `TGuiDockSpace` | Split, tab, detach and restore a workspace |
| [x] | `TGuiDocumentTabs` | Reorder and detach documents, show modified state and veto closing |
| [x] | `TGuiMessageDialog` | Show information and confirmation prompts with default and cancel results |
| [x] | `TGuiInputDialog` | Validate text and numeric input before accepting |
| [x] | `TGuiProgressDialog` | Show determinate and indeterminate progress and request cancellation |
| [x] | `TGuiRichToolTip` | Present formatted help, imagery and shortcuts with reliable dismissal |
| [x] | `TGuiStatusIndicator` | Show labelled status changes that remain clear without colour alone |

**Acceptance** — Construct every control through its owning unit and the public facade. Demonstrate common, empty, disabled, resized and keyboard-driven states where relevant. Check Dark, Reactor and Studio, and both embedded and desktop modes for dialogs.

## Verification and evidence

Use the [contribution checks](../CONTRIBUTING.md) and [Test Lab capture workflow](../Examples/01_test_lab/README.md#unattended-runs) to reproduce the runs. Each row records a milestone, so the counts grow as the suite gains coverage.

| Milestone | Evidence and observations |
| --- | --- |
| Starting point | `71164c4` has 101 public visual classes and 28 Test Lab sections. The earlier comparison measured a 128-entry cache with zero warm hits for 256 unique captions in cyclic order. |
| Reference measurement | Linux64 under WSL, SDL 3.4.20 software renderer, SDL_ttf 3.2.2, FPC 3.2.2 at O2, 1280 × 720, Liberation Sans 16. Three runs of 300 frames after 60 warm-up frames each. Static labels at 128, 129 and 256 distinct captions took 0.97, 2.54 and 3.93 ms median respectively. |
| Experimental control | An isolated 512-entry build reduced the 256-caption median from 3.89 to 1.19 ms in a separate run. This establishes a test case. The measurements below supersede this experiment. |
| Automated verification | Priority 1 and the builder passed all 86 builds and runs per platform in `Tests/run-tests.sh` with dummy video, including example smoke tests. Test Lab reported 895 passes on Delphi 37 Win64 and 668 on FPC 3.2.2 Linux64 with zero failures. Linux used a fixed copy of the workspace and a local emoji font. XML tests run on Delphi. Style, dependency and documentation link checks passed. |
| Keyed panel | [Builder usage](DEVELOPER_GUIDE.md#building-a-dynamic-panel) and [regressions](../Tests/BuilderTests.dpr) cover initial values, refresh, reordering, cancellation, external deletion, focus, draft preservation and single execution. Test Lab exposes **Refresh panel** on **Lifetime & stress**. |
| Developer experience | Both native suites passed all 88 builds and runs per target with dummy video, including standalone imports, examples and the palette layout regression. Test Lab reported 900 passes on Delphi 37 Win64 and 671 on FPC 3.2.2 Linux64 with zero failures. The Linux run used a source snapshot and local emoji font. Delphi also checked two-way binding and reset of an XML-loaded editor. |
| Transform workflow | [Binding tests](../Tests/BindingTests.dpr) cover typed edits, validation, cancellation, layer changes and removal during capture, history boundaries, undo after editor disposal and disconnect. [Action tests](../Tests/ActionTests.dpr) exercise the same action via menu, toolbar, button, shortcut and palette. [SDL tests](../Tests/SDLTests.dpr) check capture and owner routing for detached windows and modals. |
| Visual checks | [Test Lab](../Examples/01_test_lab/README.md#inspector-and-buttons) exercised both layers in Dark, Reactor and Studio. All three Linux software captures were reviewed. See the [Studio capture](images/test-lab-transform-studio.png). Native display scaling and physical multi-monitor behaviour remain manual checks. |
| Docking | Both suites passed all 91 builds and runs per platform with dummy video. Test Lab reported 913 passes on Delphi 37 Win64 and 676 on FPC 3.2.2 Linux64 with zero failures. Delphi covered nested XML and invalid declarations. The Linux suite used a source snapshot and local emoji font. Style, dependency and documentation checks passed. |
| Layout persistence | [34 model checks](../Tests/DockLayoutTests.dpr) per platform cover splits, minima, missing panels, duplicate IDs and all truncated prefixes. Separate processes exchanged Editing and Mix files via `-write FILE` and `-read FILE` in both directions. The 510-byte archives were identical. Simulated 100%, 150% and 200% work areas cover a removed display and negative origins. |
| Interaction | [31 control checks](../Tests/DockingTests.dpr) per platform cover preview, cancellation, reordering, close veto, focus, pinning and empty-workspace redocking. [SDL checks](../Tests/SDLTests.dpr) cover live native tear-off, scaled title drag, detached Ctrl+W and recovery. The [Test Lab workspace](../Examples/01_test_lab/README.md#docking-and-tabs) was reviewed in Dark, Reactor and [Studio](images/test-lab-docking-studio.png). Physical mixed-DPI displays, OS focus and hot-plug remain manual checks. |
| Runtime developer tools | Both dummy-video suites passed all 92 builds and runs per target. Test Lab reported 916 passes on Delphi 37 Win64 and 679 on FPC 3.2.2 Linux64 with zero failures. Linux used a fixed snapshot and local emoji font. Style, dependency and documentation checks passed. The FPC facade-only build omitted all three DevTools units. |
| Inspector acceptance | [31 focused checks](../Tests/DevToolsTests.dpr) per target include a clipped label, Ctrl+S swallowed by a control, redacted password input, modal and popup state, destruction, theme preview, undo, export and reload. [SDL checks](../Tests/SDLTests.dpr) pick a detached editor and verify paint cost, atlas grouping and hook removal. FPC heap tracing reported no leaks for the inspector and docking interaction tests. |
| Live preview | [Usage and profiling limits](DEVELOPER_GUIDE.md#runtime-developer-tools) · [Test Lab steps](../Examples/01_test_lab/README.md#runtime-inspector) · [Studio capture](images/test-lab-devtools-studio.png). Reviewed Dark, Reactor and Studio software captures. The Linux capture run reported 1,078 passes and zero failures. Hardware input and display behaviour remain manual checks. |
| Shared selection and virtual rows | [19 focused checks](../Tests/SelectionTests.dpr) per target covered five views, reordered and hidden keys, collapsed nodes, rubber-band selection, scrolling, rollback and disposal. A 230 × 160 viewport at the last of a million records needed at most seven list reads or eight tree reads per paint. [Usage](DEVELOPER_GUIDE.md#shared-selection-and-virtual-rows) · [Gallery](../Examples/01_test_lab/README.md#thumbnail-gallery). |
| Columns and editing | [24 checks](../Tests/ColumnTests.dpr) on each platform. A 420 × 230 grid with 1,000,000 rows, 100 columns, a frozen row and a frozen column fetched zero values to jump to the last cell and 28 to paint. No extra overscan. Tests cover two-axis editing, stable multi-sort, query forwarding, validation and layout migration. [Usage](DEVELOPER_GUIDE.md#column-layouts-and-cell-editing). Test Lab reported 924 passes on Delphi and 685 on Linux, including XML checks on Delphi. |
| Asynchronous data | [15 page checks](../Tests/PageTests.dpr) on both targets use a worker thread to deliver the second page first. UI-thread checks, retries, filtering, eviction, changed providers and completion after grid disposal passed. [Page provider guide](DEVELOPER_GUIDE.md#asynchronous-grid-pages). |
| File drops | [SDL tests](../Tests/SDLTests.dpr) injected events into a 2× renderer and a separate native asset window on each platform. Preview, veto, UTF-8 paths, multi-file order, Escape, window leave and target disposal passed. [Manual Test Lab steps](../Examples/01_test_lab/README.md#docking-and-tabs) cover real file managers and physical displays. |
| Advanced data handling | All 95 builds and runs per target passed with dummy SDL video, including internal transfers, standalone imports and examples. Test Lab reported 930 passes on Delphi 37 Win64 and 691 on FPC Linux64, zero failures. FPC used a fixed snapshot and a local emoji font. FPC heap tracing reported no leaks for selection, columns or pages. Style, dependency and documentation checks passed. Physical file-manager drops remain manual. |
| Component editors | [16 checks](../Tests/TransformTests.dpr) per platform include wrapping, linked scale, axis resets and narrow layout. Test Lab passed 940 checks on Delphi and 697 on FPC with XML on Delphi. Reviewed all three themes and adjusted the Reactor preview contrast. |
| Plots | [18 checks](../Tests/PlotTests.dpr) per platform cover history, range, empty and constant signals, histogram boundaries, keyboard and disabled inspection. Test Lab passed 947 checks on Delphi and 703 on FPC with the [streaming dashboard](../Examples/01_test_lab/TestLab.Plots.pas). |
| Commands and logs | [22 checks](../Tests/ConsoleTests.dpr) per target include Tab traversal, draft recall, submission that closes the console, filtered copy and viewport stability during eviction. Test Lab passed 954 checks on Delphi and 708 on FPC with [application callbacks](../Examples/01_test_lab/TestLab.Console.pas). |
| Texture inspection | [18 checks](../Tests/TextureViewerTests.dpr) per target include zoom anchoring, channel caching, clipping, copy ownership and release order. [SDL tests](../Tests/SDLTests.dpr) verified original RGBA bytes, renderer state restoration and reupload after canvas destruction with software rendering. Test Lab passed 959 checks on Delphi and 712 on FPC. |
| Standard dialogs | [22 prompt checks](../Tests/PromptTests.dpr) per target plus [SDL desktop events](../Tests/SDLTests.dpr) verified acceptance, focus, numeric validation and cancellation. Test Lab passed 974 checks on Delphi and 724 on FPC. The Linux capture run passed 1,165 checks. Reviewed all three themes for confirmation, validation errors and progress. |
| Feedback | [22 checks](../Tests/FeedbackTests.dpr) per target include viewport edges, dismissal, owner disposal, plain hints and label changes. Test Lab passed 983 checks on Delphi and 732 on FPC. The Linux capture run passed 1,179 checks. Reviewed all six new groups in Dark, Reactor and Studio. |
| Integration | The [public API test](../Tests/AllPublicApiTests.dpr) constructed 117 classes. Both [suite runs](../Tests/run-tests.sh) included all seven new standalone category imports. Style, dependency, documentation and whitespace checks passed. |
| Memory checks | FPC heap tracing with `-gl -gh` reported zero unfreed blocks in each of the six new priority 6 test executables. |

### Inspector comparison

| Task | [Original Studio inspector](../Examples/01_test_lab/TestLab.Inspector.pas) | [Bound Transform inspector](../Examples/01_test_lab/TestLab.Transform.pas) |
| --- | --- | --- |
| Connect a slider, number and reset | Configure both ranges and defaults, assign tags and provide three callbacks for synchronization and reset | Define one numeric property, call `BuildForm` once for the section and `Bind` the extra slider. No synchronization callbacks |
| Adjust opacity | One drag updates the paired value. One reset click restores the default | Same gestures. Escape cancels the preview and one Undo reverses an entire completed drag |
| Edit two layers | The original pairs represent one local set of values | One selector click changes the model while retaining the editors. Each layer has its own defaults and history |
| Toggle a view setting | The original form has no shared grid command | One click on the tool or button, two clicks through the Layer menu, Ctrl+G, or select the palette entry. All reflect one checked state |

### Rendering measurements

[Benchmark and profiling instructions](DEVELOPER_GUIDE.md#reproducing-the-benchmark) · [SDL tests](../Tests/SDLTests.dpr) · [Pixel comparisons](../Tests/AtlasSamplingTests.dpr)

The following runs compare `71164c4` with the priority 1 working tree. Both used the Linux software setup above, the dummy video driver and 900 timed frames per workload. Timings include CPU submission and flush. They exclude main-window present. Memory is a separate sample after 60 frames. The original implementation retained SDL surface pitch × height plus four bytes per texture pixel. The new implementation retains just four bytes per texture pixel. Both estimates exclude metadata and allocator overhead.

| Workload | Median ms before → after | p95 ms before → after | Retained text pixel bytes before → after |
| --- | --- | --- | --- |
| 256 labels, 16 captions | 0.763 → 0.719 | 0.900 → 0.803 | 112,824 → 48,600 |
| 256 labels, 128 captions | 0.948 → 0.785 | 1.104 → 0.857 | 910,440 → 394,632 |
| 256 labels, 129 captions | 2.356 → 0.784 | 2.700 → 0.870 | 910,440 → 397,728 |
| 256 labels, 256 captions | 3.782 → 0.824 | 4.193 → 0.894 | 912,240 → 790,776 |
| 64 changing values | 1.225 → 1.162 | 1.350 → 1.248 | 912,240 → 1,583,064 |
| 256 buttons | 12.947 → 8.561 | 13.838 → 9.346 | — |
| 256 anchored labels, alternating width | 0.770 → 0.717 | 0.921 → 0.775 | — |
| Scrolling 10,000 rows | 0.758 → 0.715 | 0.892 → 0.793 | — |

The 256 unique captions went from zero to 230,400 warm hits out of 230,400 draws. A continuously changing sequence cycles through 900 values, so all 57,600 timed draws still miss. The larger cache retains more of that stream. Use a smaller per-font budget for data without reuse.

One and two continuously updated 320 × 240 palettes took 0.509 and 0.657 ms median respectively. The same static palettes with `DesktopOnDemand` took 0.359 and 0.358 ms. Profiling confirmed zero idle readbacks versus one per continuously rendered peer. SDL regression checks cover external invalidation, layout, hover, focused text, borrowed atlas pixels and redocking. Persistent-target tests compare overlapping changes with a full repaint and verify backbuffer fallback.

Windows measurements used Delphi 37, SDL Direct3D 11, Segoe UI 16, 1280 × 720, 900 samples and `-auto -no-desktop`. The updated 256-caption median was 0.154 ms with p95 0.173 ms. Isolating rounded geometry batching after the cache change reduced 256-button submissions from 21,506 to 1,026 and median time from 5.539 to 2.778 ms (p95 6.324 to 2.990 ms). Pixel comparison against separate fills passed at 1×, 1.5× and 2× render scale. The changing-text median remained 3.625 ms. Physical mixed-DPI displays and accelerated desktop transfers remain manual checks.
