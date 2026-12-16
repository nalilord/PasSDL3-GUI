# Folio

Folio is a small editable notebook built with PasSDL3-GUI. On launch it requests a custom window with a Home ribbon. Save, Undo, Redo and search share the title bar with the current note. Choose Light, Dark, System or Windows 95 at the bottom right. Narrow the window to see the ribbon groups collapse and the note previews give way to titles.

[![Folio light client](../../Docs/images/folio-ribbon-light.png)](../../Docs/images/folio-ribbon-light.png)

Run the following from the repository root in WSL with the [build prerequisites](../../README.md) installed.

```bash
BDS_VERSION=37.0 bash build-wsl-generic.sh Examples/04_folio/Folio.dpr Win64
Bin/Win64/Folio.exe
Bin/Win64/Folio.exe -dark
Bin/Win64/Folio.exe -win95 -simple
Bin/Win64/Folio.exe -native -simple -system
bash build-wsl-generic.sh Examples/04_folio/Folio.dpr Linux64
Bin/Linux64/Folio -dark -compact
```

Search titles and bodies, create a note with Ctrl+N, edit its title and text, or toggle its favorite flag with Ctrl+D. Undo acts on the last edited field. Delete offers a one-note restore until the next deletion. Press **Ctrl+S** to save. On the next launch, Folio reads `Notes.folio` from the SDL preference directory for `PasSDL3-GUI/Folio`. The previous save is kept as `Notes.folio.bak`. Changes stay in memory until you save. Opening the saved copy or closing the window prompts before discarding edits.

For a [Windows 95 notebook](../../Docs/images/folio-win95.png), use `-win95`. Add
`-simple` for a single toolbar. The custom frame draws a navy active caption
and a grey inactive caption. The `-native` option leaves the title bar to the OS.

## Document view

[![Folio with the Home ribbon and Quick Access](../../Docs/images/folio-ribbon.png)](../../Docs/images/folio-ribbon.png)

Select **Simple client** or launch with `-simple` for the [single-row layout](../../Docs/images/folio-light.png). **Show ribbon** returns to the document view. The `-ribbon` and `-custom` switches still work.

- **File** creates or deletes a note, saves the notebook or reloads it. **Recent** clears the filter and lists recently visited notes first.
- **Home** has a split Paste command. Click its icon to paste or its caption and arrow to paste as a new note. The other groups offer clipboard commands, font and size, title alignment, line spacing, wrapping and a preview gallery. This is a plain-text example. Formatting affects the view for this session. The notebook stores titles, bodies, cover visibility and favorites.
- **View** switches between expanded, single row and tabs only. Try **Pin Favorite** to add it to Quick Access. Folio scales the first window to fit the desktop work area. Ribbon mode, Quick Access IDs and window placement are saved in `Window.ini` on normal exit. Startup switches still choose the theme and client layout.
- **Picture** appears when you click the cover. Choose Done or remove the cover to return to the last tab.
- Tap Alt or F10, press H and then a group number. Use Tab to move among commands, Enter to invoke and Escape to dismiss. With the split button focused, Down opens its menu.

See the [framework guide](../../Docs/DEVELOPER_GUIDE.md#desktop-windows-and-ribbons) for the corresponding Pascal and Delphi XML.

`-self-test` uses a hidden window, writes test files prefixed `Folio-test-` beside the executable and captures both layouts in Light, Dark and Windows 95. Add `-scales` for render-target captures at 100%, 125%, 150% and 200% plus the two narrow layouts. These captures exercise renderer scaling. The [desktop checklist](../../Docs/WINDOWS_DESKTOP_PLAN.md#physical-desktop-checklist) covers hardware checks. For a headless Linux run use `SDL_VIDEODRIVER=dummy Bin/Linux64/Folio -self-test`.

## Adopting the themes

Use `PasSDL3.GUI.Theme` for the presets. The application owns the font collection. Folio loads the default UI font at 14 logical pixels, with a larger heading and note body. The preset's metrics leave application-supplied bounds intact.

```pascal
GuiApplyTheme(Panel, GuiWin11LightTheme);
GuiApplyTheme(Inspector, GuiWin11DarkTheme(gtdCompact));
```

For host-wide updates include `PasSDL3.GUI.Host.SDL3` and forward SDL events to `Host.ProcessEvent`. Opt in after building the controls.

```pascal
Host.UseWin11Theme(gwmSystem, gtdComfortable, False);
```

The third argument chooses the fallback for an unknown system theme, with False for light and True for dark. Use `gwmLight`, `gwmDark` or `Host.ApplyTheme(GuiStudioTheme)` to stop following the system. The host updates existing layers, tooltips and detached dialogs. Apply the theme again after adding new controls. `OnWin11ThemeChanged` lets an application reapply custom styling after each automatic or explicit Win11 switch. See [Folio.App.pas](Folio.App.pas) for an example.

## Application window

Folio draws its own title bar and window buttons by default. Windows still handles dragging, sizing and snapping. Use `-integrated` for the Windows caption buttons with the Folio title strip, or `-native` for the standard OS frame. Either switch works with `-simple`. The Delphi executable uses the Windows GUI subsystem. Redirect `-self-test` output to a file to keep the check log.

Include `PasSDL3.GUI.Window` and initialize SDL video in the application. `TGuiAppWindow.Create` owns the window and renderer. `TGuiAppWindow.Attach(Renderer, gfsNative)` borrows them and creates a new host. Free any application-owned fonts and renderer textures before freeing an owning window. The application still controls event polling, clear and present.

```pascal
App:=TGuiAppWindow.Create('Notes', 1100, 760, gfsCustom);
try
  App.SetMinimumSize(420, 400);
  App.TitleBar.AppInitial:='N';
  App.TitleBar.ShowSearch:=True;
  App.TitleBar.QuickAccess.AddTool('Save', gtgSave).Action:=SaveAction;
  App.Host.UseWin11Theme(gwmSystem);
  while NOT App.CloseRequested do
  begin
    while SDL_PollEvent(@Event) do App.ProcessEvent(Event);
    SDL_RenderClear(App.Renderer);
    App.Render;
    SDL_RenderPresent(App.Renderer);
    SDL_Delay(16);
  end;
finally
  App.Free;
end;
```

`OnCloseQuery` can veto a close. Keep the title bar attached to the root for the lifetime of the frame. `SavePlacement` and `RestorePlacement` take a caller-owned INI file and section. Restore uses the same work area and scaling recovery as docked workspaces.

Check `App.FrameStyle` for the effective mode. The Win32 adapter uses a [custom frame with DWM](https://learn.microsoft.com/en-us/windows/win32/dwm/customframe) and chains messages to SDL. The Linux custom mode uses SDL hit testing on owned windows. Linux integrated mode, borrowed Linux windows and backends without hit testing retain the OS frame and display the command strip inside it. The dummy video driver exercises this fallback. OS-controlled gestures, caption rendering and snapping require interactive desktop verification.
