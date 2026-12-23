# Form Designer

The form designer of PasSDL3-GUI. Draw a form with the mouse and save it as XML that
[`TGuiXmlLoader`](../../Docs/DEVELOPER_GUIDE.md#xml-layouts) opens in your application.

![Form Designer with the sample form](../../Docs/images/form-designer.png)

## Try the Windows x64 preview

[Download the portable ZIP and SHA-256 checksum](https://github.com/nalilord/PasSDL3-GUI/releases/tag/form-designer-v0.1.0).
Extract the whole ZIP, keep both DLLs and the Samples folder beside `FormDesigner.exe`,
then launch it. You can draw, save and preview forms without installing Delphi.

1. Choose **File → Try Settings sample** for common controls or **Try Studio sample** for a custom title bar and menus.
2. Select a control and change its caption in **Properties**. Press **F9** to try the result in a new window.
3. Press **Ctrl+S** and save a copy as `MainForm.xml` in a writable folder. Studio copies its logo there too.
4. Open your copy with **Ctrl+O** or drag the XML onto the design surface. **Ctrl+N** starts a blank form.

Use a copy of existing work while evaluating this preview. Event handlers run
in your compiled application. The preview only runs the controls.

## Build from source

The designer and the XML loader build with Delphi on Windows. From WSL run

```bash
bash build-wsl-generic.sh Tools/FormDesigner/FormDesigner.dpr Win64
./Bin/Win64/FormDesigner.exe
```

`SDL3.dll` and `SDL3_ttf.dll` belong beside the program. Pass a file name to open it at once, for example [Settings.xml](Settings.xml).

## Build a form

1. Click a component on the left, then click or draw on the form. You can also drag it there or double-click it.
2. Drag to move, use the handles to resize. Drop a control on a panel, group or page to put it inside.
3. Set its name, caption and other attributes on the right. An empty field means the loader's default. **x** returns to that default.
4. Press **F9** to try the form in its own window. **Esc** closes it.
5. Save with **Ctrl+S**. **Shift+F12** shows the XML.

| Keys | Action |
| --- | --- |
| Shift+click, or drag over empty space | Select several elements |
| Arrow keys, with Shift for a grid step | Move the selection |
| Esc | Cancel a drag or select the parent |
| Ctrl+Z / Ctrl+Y | Undo / redo |
| Ctrl+X / C / V / D, Delete | Cut, copy, paste, duplicate, delete |
| Ctrl+I | Add a page, column, node or other item |
| Ctrl+E, or double-click a list | Edit the entries, one per line |
| Double-click another control | Write the code of its main event |
| F12 / Shift+F12 | Switch between form and code / show the XML |
| Ctrl+Up / Down | Move a page, item or control among its siblings |
| Ctrl+G | Grid and guide settings |
| F9 / Shift+F9 | Preview in its own window / inside the designer |

**Arrange** aligns and spaces a selection relative to the element selected first. **View** switches the theme of the
preview. The theme is not saved: your application applies its own.

## Grid, rulers and guide lines

Drag from the ruler above the form for a horizontal guide line and from the ruler on the left for a vertical one.
Drag a line back off the form to remove it. Controls snap to guide lines, to the edges and centers of other controls and
their container, and to the grid. This works for a single control, a selection of several and while resizing.
Hold **Alt** to place freely.

**Ctrl+G** opens the settings: dots, crosses or lines, the width and height of a step, and what to show and snap to.
**View** has the same switches and also locks or removes the guide lines. The settings are kept for the next start.
Guide lines are stored with the form as `designGuides`, which the loader ignores.

## Dialogs and popup menus

Dialogs, popup menus and rich tool tips have no place on the form. They wait in the tray below it.
Double-click one to design it by itself. **Back to the form** or **Esc** returns. **F9** shows an open dialog above its form.

![A dialog open in the designer](../../Docs/images/form-designer-dialog.png)

New dialogs start with `visible="false"` and **OK** and **Cancel**. **Standard buttons** picks others.
Open a dialog from your code and read the result when it closes:

```pascal
procedure TMainForm.AboutClick(Sender: TGuiControl);
begin
  FDialog1.ShowModal;
end;

procedure TMainForm.Dialog1Close(Sender: TGuiControl);
begin
  if FDialog1.ModalResult = gmrOk then
    Save;
end;
```

`ShowModal` returns at once. `Dialog1Close` is the `onClose` event of the dialog.
Assign a popup menu to a control with its **Popup menu** property.

## Docking

A **tool window** is a small panel that floats on the form or docks to one of its edges. With an icon tool bar inside it is
a movable tool bar, with other controls a side panel.

- Drag it to an edge. The blue area shows where it will dock. Hold **Alt** to keep it floating.
- Drop it on the upper or lower third of a tool window docked left or right, and the two share that side.
- Drag it away from the edge to let it float again.
- **Dock left**, **Float** and the like are also above the properties and in the context menu.

At the sides it keeps its caption. **Docked title bar** changes that.

A **dock space** holds documents as tabs that can be split:

- Click a tab to show its document. Drag it to reorder the tabs, onto another group, or to the side of a group to split it.
- Drag the line between two groups to resize them.
- **Split right** and **Split down** add a new document there. The context menu hides a document at an edge.

This sets up where everything starts. Users of your application can move it in the same way.

![A dock space with three documents](../../Docs/images/form-designer-docking.png)

## Pages, columns, nodes and entries

Select a page control, grid, tree, menu, ribbon or timeline. Add to it in any of these ways:

- the **+** beside the selected control on the form
- the buttons above the properties, which also move and delete an item
- the context menu on the form or in the structure tree

Items of different kinds have headings in the structure tree, such as **Columns** and **Rows** below a list view.
Select a heading to add to it. Select an item there to edit its properties. Lists of text, such as list and
combo boxes, have **Edit entries...** instead. A row of a grid has one property for each column.

## Properties

The panel offers every property the loader can set. Click a heading to fold a group. Colors for each state,
background images and scroll bars start folded. **View** folds or unfolds all groups. Type in **Find a property** to search all groups. **...** opens a text editor or an image file.

**Border and bevel** holds the border, corner radius and `bevel`: raised, lowered, etched or ridge.
Bevels have square corners, so set the corner radius to 0.

The form has a **Window** group:

| Property | Effect |
| --- | --- |
| Border style | `sizeable`, `single` (fixed size), `dialog`, `toolwindow` or `none` |
| Border icons | Minimize, maximize and close buttons |
| Frame | The title bar of the system, one integrated with it, a custom one, or what the application chose |
| Position, window state | Centered or placed by the system; normal, minimized or maximized |
| Stay on top | Above other windows |

These take effect when the application calls `App.UseForm`, and in the preview window.
Dialogs have a similar group with their title buttons and whether they move and resize.

Images below the folder of the XML file are stored relative to it, so save the form first.

## Title bar

Select the form and press **Add title bar**. The controls already on the form move down to make room.
Select the bar to choose a logo or add a main menu, tool bar, button, image or search field.
Any other component can be dropped on it too. Drag a control to the left or right half to dock it there.
The bar keeps free space for moving the window.

[Studio.xml](Studio.xml) is an example:

![Title bar with logo, main menu and button](../../Docs/images/form-designer-titlebar.png)

In your application, `UseForm` fills the window with the form and takes over its title bar, size and window settings:

```pascal
App:=TGuiAppWindow.Create('Studio', 760, 420, gfsCustom, SDL_WINDOW_RESIZABLE OR SDL_WINDOW_HIDDEN);
Form:=Loader.LoadFromFile('Studio.xml', App.Root);
App.UseForm(Form);
SDL_ShowWindow(App.Window);
```

## Events and the Pascal unit

The **Events** tab beside **Properties** lists the events of the selected control. Double-click one, or double-click the
control on the form, to name a method such as `SaveButtonClick` and write its code. **...** offers the methods that fit.

![Code page with the Events tab](../../Docs/images/form-designer-code.png)

**Form**, **Code** and **XML** above the form switch the view. **F12** goes back and forth between form and code.
A form has no unit until you create one there, handle an event or press **Ctrl+U**.

A form and its unit belong together, like a DFM and its unit in Delphi:

| Part | Name |
| --- | --- |
| Form file | `MainForm.xml` |
| Unit | `MainForm.pas` in the same folder |
| Class | `T` and the name of the form |
| Embedded form | `MainForm.xml.res`, written by the designer |

- **Ctrl+S** saves the XML, paired unit and any embedded resource together. **Save as** gives the copy a new unit name.
  Pick a valid Pascal unit name such as `MainForm.xml`. If a write fails, the designer attempts to restore the previous files.
- If the XML has changed on disk, the designer asks before overwriting it. Choose **Cancel** and **Save as** to keep both versions.
- Rename a control, a method or the form in the designer, and the unit follows. Text in strings and comments stays.
  Other units that use the old name do not change.
- The designer rewrites the list of controls and the line that loads the form. It adds missing methods and leaves your
  other code alone. Keep the `Form Designer` comments: the unit cannot be updated without them.
- Methods that no event uses any more stay in the unit.
- Changes you save in Delphi appear in the designer. If both sides changed, the designer asks before it overwrites.
- Forms with actions or image files get a `ResolveAction` or `ResolveImage` method to fill in.

**Load from file** or **Embed** on the code page decides where the program finds the form:

- **Load from file**: `MainForm.xml` beside the program. Copy it there. Override `FormFile` for another place.
- **Embed**: inside the program. Save in the designer and compile again after a change. Image files are not embedded.

The code in your application is the same for both:

```pascal
Main:=TMainForm.Create;
Main.Load(App.Root);
App.UseForm(Main.Form);
```

Free `Main` after the window, because the controls call its methods. Override `Loaded` to set up controls
once all fields are filled.

## Preview window

The **Preview** menu picks the title bar: custom, drawn in the theme of the form, integrated with the system frame, or the
system's own. Resize the window to check anchors and alignment. A form without a title bar gets a plain one with its
caption. The **Frame** property of the form wins over this menu.

## Open the form

```pascal
procedure TMyApp.ControlCreated(Sender: TObject; AControl: TGuiControl; const ANode: IXMLNode);
begin
  if AControl.Name = 'SaveButton' then
    TGuiButton(AControl).OnClick:=SaveClicked;
end;

procedure TMyApp.LoadForm;
var
  Loader: TGuiXmlLoader;
  Form: TGuiControl;
begin
  Loader:=TGuiXmlLoader.Create;
  try
    Loader.OnControlCreated:=ControlCreated;
    Form:=Loader.LoadFromFile('Settings.xml', FHost.Context.Root);
  finally
    Loader.Free;
  end;
  GuiApplyTheme(Form, GuiStudioTheme);
end;
```

`IXMLNode` comes from the `Xml.XMLIntf` unit. Instead of connecting handlers in code, you can enter the name of a public
method as `onClick` in the designer and set `Loader.EventTarget:=Self` before loading. Set `OnResolveImage` when the form uses
image files and `OnResolveAction` when it uses actions.

## Limits

- The preview runs no application code. Events and actions named in the form do nothing there.
- Dialogs in older files that do not say `visible="false"` still show when the form loads. Set **Visible** to false.
- Comments, unknown elements and unknown attributes are kept when a file is saved.

## Testing and packaging

Run `FormDesigner.exe -self-test` to exercise the designer and its previews. Test forms,
generated code and screenshots go into a temporary directory that is removed on exit.
For diagnostics, point `PSG_DESIGNER_TEST_OUTPUT` at a dedicated scratch directory.
Tests replace files with known test names there. `Tests/run-tests.sh Win64` also
compiles and runs the generated units.

Build a portable ZIP and checksum from the repository root in WSL with the
SDL3-for-Pascal submodule checked out, Delphi installed and `curl`, `zip`, `unzip`
and `sha256sum` available. Set `BDS_VERSION` to match your local compiler.

```bash
BDS_VERSION=37.0 bash Tools/FormDesigner/package-win64.sh
```

The script verifies upstream DLL archives and dependency notices, builds the
designer, then runs the extracted ZIP's self-test in the Windows temporary
directory before copying the artifacts into `Bin/Releases`. When changing
versions, update the package script, quick start and `FormDesigner.rc`, then
run the Windows SDK's `rc.exe FormDesigner.rc` in this directory to refresh
the checked-in resource.
