<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# Standalone macOS application bundle

Celeste locates its bundled data through the executable's application bundle,
so it can launch from any installation directory. VarObs uses the enclosing
Celeste bundle for shared resources and finds the main executable there.
Dynamic libraries load from Frameworks, and the app finds VarObs and Xplanet
in Helpers. The directory-based layout remains available to historical
packages and build tools.

The changes extend the [startup behavior](startup-behavior.md) and
[offline documentation](reviewed-offline-docs.md) paths without changing the
ownership of preferences and writable catalogs. Those files remain in the
private profile under Application Support.

## Milky Way default in Celeste 1.0.1

The post-4.3-5065 fork edit record for `skychart/pu_main.pas` also covers
turning off Milky Way Line mode in new default charts. The prior reviewed
blob was `d8627c2ec985ba92b7de15837cb832f2f976a21d`. Explicit saved chart
preferences still override the default. [Issue #27](https://github.com/pu-shd/celeste/issues/27)

## macOS appearance

Celeste Settings offers **Light**, **Dark**, and **Auto**. Auto follows macOS
and is the default for a profile with no saved choice. The app preserves
explicit choices from the earlier appearance checkbox. Celeste observes
AppKit's effective appearance, refreshes
Lazarus colors, and swaps the toolbar and menu image lists. The script toolbox
updates its image lists through `Tf_script.ImageNormal`. The prior blobs were
`bee6a19199dbbf5ebe3ed8d627232b07a19c91b6` for `pu_main.pas` and
`4cf87f121203ca718949e14af1de665c8584c96d` for `fu_script.pas`.
[Previous macOS toolbar work](https://github.com/pu-shd/celeste/pull/23)

## SwiftUI Settings build

The Apple Silicon Cocoa build compiles Settings with Apple Swift 6.4.2
from Xcode or Command Line Tools 27.2, using Swift 5 language mode and a
macOS 11 deployment target. Run the regular `configure` and `make` steps
with that toolchain selected. The `cdc` target links the Swift object and
the Swift compatibility libraries into the main executable. The native
`about-credit-check` target exercises the SwiftUI window and the Pascal
preferences bridge in the macOS build VM. Cocoa builds through the Lazarus
project and the Intel make target use the AppKit Settings form.

The prior reviewed `skychart/Makefile.in` blob was
`ce56cf594d6a7ff2a1e5787119eb175ca600307c`.

## SF Symbols toolbar and menu icons

On macOS 13 and later, the Apple Silicon Cocoa build draws SF Symbols over the
theme icons that `docs/specs/sf-symbols-icon-map.md` marks Exact or Close.
`skychart/Makefile.in` compiles `skychart/macos/Symbols.swift` and the
generated `skychart/macos/SymbolMap.swift` into the same Swift object as
Settings. `Tf_main.SetTheme` in `skychart/pu_main.pas` calls `ApplySFSymbols`
on the six theme image lists after the PNG theme is in place, inside an
`LCLCocoa` block. The PNG theme files are unchanged. Linux, Windows, macOS 11
and 12, and native tools that do not link the Swift object keep every PNG icon.
The prior reviewed blobs were `46440c6dc6272b5a4cf491571349d243ac1a444a` for
`pu_main.pas` and `d2b74a362a9870060e95f20d76c9b1b7640cae75` for `Makefile.in`.
[Issue #43](https://github.com/pu-shd/celeste/issues/43)

## Taller macOS toolbar rows

On every Cocoa build, `Tf_main.ResizeBtn` in `skychart/pu_main.pas` makes the
horizontal toolbar rows 6 pixels (at 96 PPI) taller than the button size. The
buttons keep their width, and the vertical toolbars are unchanged. The padding
constant and the extra height are inside `LCLCocoa` blocks, so Linux and Windows
keep the original row height.
The prior reviewed blob was `bab4de001a1031b3ce329457cadf490126b9b7e2` for
`pu_main.pas`.

## SwiftUI toolbar controls

On the Apple Silicon Cocoa build, the search box, the time step and the time unit
selector on the toolbars are SwiftUI controls. `skychart/Makefile.in` compiles
`skychart/macos/Toolbar.swift` into the same Swift object as Settings and makes
`cdc` depend on `skychart/cu_swift_toolbar.pas`. In `skychart/pu_main.pas`,
`Tf_main.InitToolBar` gives the toolbar editor SwiftUI host panels in place of
`quicksearch`, `TimeValPanel` and `TimeU`. The hosts take those component names,
so saved toolbar layouts still find them. The Pascal controls stay hidden and keep
the search history, time step and unit; Celeste pushes their values to SwiftUI, and
SwiftUI edits come back through the same Pascal handlers. `Tf_main.ResizeBtn`
gives the hosts the toolbar row height, so the controls sit in its vertical
centre. All of these changes are inside `LCLCocoa` blocks. Builds and native tools
that do not link the Swift object, Linux and Windows keep the Pascal controls.
The prior reviewed blobs were `8f7202c947dfbe1deb34ddca83bc6430916c9e3f` for
`pu_main.pas` and `6156ce1b4345750474d9aba8f85dac3f934dab9a` for `Makefile.in`.

## Toolbar editor keeps the saved order on wrapped bars

`Tf_edittoolbar.ActivateToolbar` in `skychart/pu_edittoolbar.pas` places each saved
control at the end of the first row. On a bar that wraps, the first row is not the
end, so the last controls came out in reverse order. It now turns wrapping off
while it places the controls and turns it back on after. It also moves a reused
control, such as the search box, back to the first row before placing it. The
left and right bars already wrap, so this applies to them on every system.
The prior reviewed blob was the upstream `skychart/pu_edittoolbar.pas` blob
`7bd690c1ea4de56359fff4b07865b08041115491`.

## Toolbars wrap instead of cutting buttons off

On every system, the toolbars now wrap buttons that do not fit. `Tf_main.FitToolbars`
in `skychart/pu_main.pas` runs from `FormResize`. It turns on wrapping for the main
and object bars and sizes each horizontal bar to the rows its buttons need. It
sizes the left and right panels to the columns their buttons need. Before this, the
horizontal bars did not wrap and the side panels were one button wide, so buttons
past the window edge or below the window were not shown. At 48-pixel buttons the
main bar also moved below the object bar, because bottom-aligned controls stack by
their bottom edge; `FitToolbars` keeps the main bar on top.
`skychart/cu_toolbar.pas` adds `RowsHeight` and `ColumnsWidth` to
`TCelesteToolBar` to measure the wrapped size.
The prior reviewed blob was `c90d6214da822443e4c0611bd8fd35eb78fce1a8` for `pu_main.pas`.

## Traced custom symbols

On the Apple Silicon Cocoa build, the 30 toolbar and menu icons that no SF Symbol
matches are drawn from symbols traced from Celeste's own theme SVGs.
`tools/icons/trace_symbols.py` writes them as SF Symbols templates in
`skychart/macos/Symbols.xcassets` and as path data in
`skychart/macos/CustomSymbols.swift`; each keeps its source icon's licence.
`skychart/Makefile.in` compiles `CustomSymbols.swift` into the same Swift object as
Settings. Linux, Windows and builds without the Swift object keep the PNG theme.
The prior reviewed blob was `b5076af460d7b554ba5fa27a824cb6d27b4517aa` for
`Makefile.in`.

## Toolbar button states

On macOS 13 and later, Celeste's toolbar buttons draw their states as toolbar toggles
in Xcode and Finder. A button that is on shows its symbol in the accent colour on a
light grey capsule. A disabled button is faded. In a window that is not key, the
symbols fade. `skychart/pu_edittoolbar.pas` creates
`TCelesteToolButton` from `skychart/cu_toolbar.pas` in place of `TToolButton` for
action buttons; separators and dividers stay plain. On Linux and Windows,
`TCelesteToolButton` adds nothing to `TToolButton`. On macOS 11 and 12, and in native
tools without the Swift object, it keeps the Lazarus states.
The prior reviewed blob was `af603fd4612fb7ee04385e35d08c8a94abc00a90` for
`pu_edittoolbar.pas`.

## Status bar on one line

On macOS the status bar at the bottom of the main window shows one line.
`Tf_main.InitFonts` in `skychart/pu_main.pas` sizes the bar to one line of text,
centres the text and insets it by `StatusCornerInset` from
`skychart/cu_status_line.pas`, so the window's rounded corners do not clip it.
`SetLPanel0` and `SetLPanel1` join each two-line message with `OneLineStatus`.
The copy command and the server commands that return the status text still return
both lines. Linux and Windows keep the two-line bar.
The prior reviewed blob was `8ad50972ea2aa9c3dcb6c811e1b740dcac5f7cb8` for `pu_main.pas`.

## Wider search box

On macOS the SwiftUI search box in the main toolbar is 340 points wide, twice its
former width, so longer object names and catalogue numbers fit.
`Tf_main.CreateSwiftToolbar` in `skychart/pu_main.pas` passes the width.
The prior reviewed blob was `448d430ab3ec64b9dcbd8c7dd9239129ca12a1ab` for `pu_main.pas`.

`cu_status_line` has its own `uses` line, so the line that names `cu_swift_toolbar`
stays as it was.
The prior reviewed blob was `57a5f5598134476a2427061850a720751f5fec0b` for `pu_main.pas`.

## No File > Exit on macOS

On macOS, Quit in the app menu closes Celeste through the same `CloseQuery`
path, so the main form hides File > Exit and the separator above it. Linux and
Windows keep the item.
The prior reviewed blob was `d9dfba01aca1bb06ee2c23e6e2ab6b2cf227f91d` for `pu_main.pas`.

## Window title without version numbers

The main window title is the product name and the chart name, for example
"Celeste - Chart_1". The Celeste and SkyChart versions stay in About Celeste
and the trace log.
The prior reviewed blob was `b44d46672ba984c93c1d4d447df37fef975928c2` for `pu_main.pas`.

## No Help buttons in macOS windows

On macOS the Help menu reaches the manual, so `skychart/cu_dialog_buttons.pas`
hides each window's Help button when the window becomes visible. The main form
installs the handler and removes it when it is destroyed. A Help button owned by
a frame, such as the inline Help on the SPICE settings page, stays. No upstream
form file is edited.
The prior reviewed blob was `13e1a3cc0878f879e1460552f0d29aa8d81ac162` for `pu_main.pas`.

## Settings panes and the General pane

On macOS, Settings has General, Appearance and Updates panes in a toolbar.
General holds two options from `skychart/cu_general_settings.pas`:

- Native Keyboard Shortcuts turns each menu command's Control shortcut into
  the Command form when the main form reads its configuration or the option
  changes. Control-M and Control-Tab stay, and Close Chart becomes Command-W.
- Prompt for save on exit restores the upstream question at quit. When it is
  off, which is the default, the main form saves the configuration at quit
  without asking. Setup > Save configuration on exit is hidden.

`ReadPrivateConfig` and `SavePrivateConfig` use the `PromptSaveOnExit` and
`NativeKeyboardShortcuts` keys on macOS and ignore the older `SaveConfigOnExit`
and `ConfirmSaveConfig` keys there. Linux and Windows are unchanged.
The prior reviewed blob was `e39ca4ea54ba3c5c60ff147813ba43df3367778b` for `pu_main.pas`.

## Charts in macOS window tabs

New Chart opens the next free `Chart_N` at once, without asking for a name, on
every platform. On macOS each chart is a window in one system tab group, from
`skychart/cu_chart_tabs.pas` and `skychart/macos/ChartTabs.swift`:

- The tab bar's close button closes the chart. Closing the last tab quits, as
  closing the main window did. The + button and Window > New Tab open a chart.
- The toolbars, the left and right bars, the status bar and the script panel
  move to the selected tab, so each tab shows the full set.
- The main window stays hidden and keeps the selected tab's whole frame, so
  the saved window size includes the tab bar.
- The hidden Lazarus tab pages still list the charts that are saved at quit.
- A chart window leaves its tab group before Lazarus frees it. Lazarus clears
  the content view while it destroys a form, and in a tab group that resizes
  the form's scroll view after its scroll bars are freed.
- The tab bar replaces the Lazarus tab strip, the corner close button and the
  double arrow that restored a maximized chart. Window > Cascade, Tile
  Horizontally, Tile Vertically and Maximize are hidden.

Linux and Windows keep the Lazarus tabs and the floating chart windows.
`skychart/Makefile.in` lists `ChartTabs.swift` with the other sources of the
Swift object, so a change to it rebuilds that object.
The prior reviewed blobs were `9551fed0d34a2d3be9a3a5edc9aa2178e3df6b49` for
`pu_main.pas` and `89b6fdccba9bec641df0fb4a2a4edc2c28bc527c` for `Makefile.in`.

### Chart tabs keep each chart's own behavior

Tab mode keeps what a chart did when charts shared the main window:

- Switching tabs resizes no chart. The chart left in a background tab keeps
  its size, so a switch does not redraw it. A redraw adds an undo step, and a
  hidden chart could write its object to the status bar.
- The tab title follows the chart position when Display the chart position in
  the title is on.
- Chart keys typed in a chart tab reach the chart, except while a text field
  is edited or a named toolbar or script control has the focus.
- Selecting a tab focuses its chart.
- Charts save in tab order, so tabs dragged into another order keep it.
- View > Full Screen maximizes the chart window that is shown.
- The toolbars fit their buttons again when a chart window is resized.

The prior reviewed blob was `cdb9b273324bdac8cf501a738c54238ca4e7acb9` for `pu_main.pas`.

### The macOS Window menu while charts are tabs

The Window menu becomes the application's Window menu, laid out as Safari's
(`skychart/macos/ChartTabs.swift`):

- Minimize (Command-M) and Zoom, then the items macOS adds itself: Fill,
  Center, Move & Resize, Full Screen Tile and moving to another display.
- Celeste's Sync chart, Track and Lock chart.
- Show Previous Tab and Show Next Tab (Control-Shift-Tab and Control-Tab),
  Move Tab to New Window, Merge All Windows and Arrange Tabs By (Name or
  Opening Order). The selected tab stays selected when tabs are arranged.
- Bring All to Front, then the list of windows macOS keeps.

Show Next Tab follows the tab bar, so Next chart is hidden and gives up
Control-Tab, and the Lazarus chart list leaves the menu. The full-screen
command stays in the View menu. macOS shows its own items in English, as the
bundle has no localizations; Celeste's added items match them.

The prior reviewed blob was `b6a97340a0786b1c6ce46462f029bf7fbbc82af0` for `pu_main.pas`.

### Settings > Advanced on macOS

Settings gains an Advanced pane (`skychart/macos/Settings.swift`,
`skychart/cu_advanced_settings.pas`). It shows the SQLite database and the
personal data folder, each with a native open panel, and a Check Database
button that reports the same check as Setup did. Screen resolution moves to
the Appearance pane.

- A chosen database must be an SQLite 3 file. Celeste reconnects to it and
  redraws the charts, as applying Setup with a new database did, and keeps
  the choice in `skychart.ini` at once.
- A chosen personal data folder must exist and be writable. Celeste saves its
  configuration and restarts, as Setup did; files are not moved.
- The screen resolution choice asks first, then saves and restarts, as Setup
  did.

On macOS, Setup > General hides the SQLite database, Check, Personal data and
Screen resolution boxes (`skychart/fu_config_system.pas`, `Init`); other
systems keep them.

The prior reviewed blobs were `b29fd702f89bb5345d9958b1d1b849dca17c24b6` for `pu_main.pas` and
`09f98d661702c4bd7a791a2e333934cdf1ee191b` for `fu_config_system.pas`.

### Restarting from any install path

After a change that needs a restart, the main form used to run its own path
through the shell (`ExecNoWait(ParamStr(0))`), unquoted. A path with a space
in it, such as a bundle named "Celeste Test.app" or a folder named "My Apps",
was split by the shell, and Celeste quit without opening again. On Unix it
now starts its executable directly with `RestartProcess`
(`skychart/cu_restart.pas`), which passes the path as one argument and runs
no shell; other systems keep the previous launcher.

The prior reviewed blob was `6520b126c040468a3e192f6adbab8dffe76b4f73` for `pu_main.pas`.

### Language and Network in macOS Settings

Settings gains a language menu on its General pane
(`skychart/cu_language_settings.pas`) and a Network pane
(`skychart/cu_network_settings.pas`) with the Simbad & Vizier mirror and the
TCP/IP server: its use, interface, port and the coordinate system sent to
clients. They are the choices Setup offers, saved under the keys Setup and
startup already use (`language`, `SesameUrlNum`, `AutostartServerOptIn`,
`ServerIPaddr`, `ServerIPport`, `ServerCoordSys`). A server interface must be
an IPv4 address and a port must be from 1 to 65535. As from Setup, server
changes take effect at the next launch; the coordinate system applies at once.

On macOS only, Setup hides what Settings took over, so upstream changes still
merge and other systems keep every page:

- Setup > General hides its Language and Server tabs and the Simbad, Vizier
  mirror box, and opens on its General tab instead of a hidden one
  (`skychart/fu_config_system.pas`, `Init`).
- All configuration hides the Language and Server nodes and numbers the
  remaining General pages again (`skychart/pu_config.pas`, `SetLang`, through
  `skychart/cu_setup_pages.pas`). Its section headings, Next, Previous and the
  remembered page now skip hidden pages; with nothing hidden they land where
  they did before.

The main form assigns the Settings handlers (`skychart/pu_main.pas`).

The prior reviewed blobs were `d18109a1be6bf906b6b4d52b4bbef585a1d9f63d` for `pu_main.pas`,
`6331ec22de14a001a8dfe6bd729dffe348c4e7fe` for `fu_config_system.pas` and
`097ad35b076e043ef235c5647750ec275327b1b0` for `pu_config.pas` (its first fork edit).

### Command-W with another window in front

On macOS, Command-W is the shortcut of Close Chart, and the main menu takes it
from whichever window is in front. With Settings in front, it closed the
current chart. Close Chart now asks `skychart/cu_close_key.pas` first, under
`{$ifdef LCLCocoa}` in `Tf_main.BtnCloseChildClick`. When the front window is
not the main window or a chart tab (`Tf_main.IsChartForm`), it closes that
window, as Command-W does in other Mac apps, or does nothing if the window has
no close button. With a chart in front, Close Chart behaves as upstream.

The prior reviewed blob of `pu_main.pas` was
`5aa0a2609fa54dad24a13fb9d97a3751a4de257e`.

### Setup > General hidden from the Setup menu

On macOS, Setup > General shows only Telescope, an empty General page and
SAMP, since Settings took over the rest. Telescope > Telescope settings and
SAMP setup open those pages, so the Setup menu hides its General item
(`MenuGeneralConfig`, under `{$ifdef LCLCocoa}` in `skychart/pu_main.pas`).
The item, its `SetupSystem` action and the window stay, so other systems
keep them and the toolbar editor still offers the action.

The prior reviewed blob of `pu_main.pas` was `ce53de9f9c532f1905e9f3ea7e94ecf5147adb5f`.

### The main bar as a native window toolbar

On macOS the main bar is a native `NSToolbar` in every chart window
(`skychart/cu_window_toolbar.pas`, `skychart/macos/WindowToolbar.swift`). The
Toolbar Editor still chooses its items and Celeste still lays them out in the
Lazarus bar; the native toolbar reads that bar in order. Its buttons show
their action's enabled and on state and run the action through the Lazarus
button's mouse handlers, so modifier keys and right-click menus behave as
before. The SwiftUI search box, time step and time unit appear in each window
from one shared model.

While the native toolbar shows the main bar, the Lazarus bar waits in the
hidden container instead of being hidden, so the saved `ViewMainBar` setting
keeps the user's choice. Each image of the magnitude panel becomes a native
button that runs the image's click handler; `pu_main.pas` supplies the image
list indexes (52 to 55) it already uses for those images. A bar holding any
other control the native toolbar cannot show yet stays a Lazarus bar.

`skychart/pu_main.pas` creates and frees the toolbar, syncs it at the start of
`ViewTopPanel`, leaves the parked bar out of the top panel's height there, and
syncs it after a chart window joins the tab group, all under
`{$ifdef LCLCocoa}`.

`skychart/Makefile.in` lists `WindowToolbar.swift` with the other sources of the
Swift object, so a change to it rebuilds that object.

The prior reviewed blobs were `64068b04398b8029be591eb554a2251bb309c14c` for
`pu_main.pas` and `08d909d1844dba64f20e9dc20ef7b5cd4d87ddb9` for `Makefile.in`.

### Customize Toolbar for the native main bar

On macOS, View > Tool Bar > Customize Toolbar…, or the toolbar's own context
menu, opens the native Customize Toolbar sheet for the main bar. It offers the
actions and controls the Toolbar Editor offers for the main bar and the
magnitude panel, except the FOV bar, which the native toolbar cannot show. Its
default set is Celeste's default main bar (`defaultmainbar`). A change, in the
sheet or by Command-dragging, comes back as Toolbar Editor lines. Celeste lays
out every bar from them as the editor's OK does and saves them as `mainbar` lines
in `skychart.ini` with the rest of the configuration. `NSToolbar` autosaving and
display mode customization stay off, so the settings file and Show captions remain
the only sources. The Toolbar Editor and its layouts are unchanged and still edit
every bar.

`skychart/pu_main.pas` gives the toolbar its catalog and default set, applies a
customization through `f_edittoolbar`, rebuilds the catalog after a language
change, and adds the menu item, all under `{$ifdef LCLCocoa}`.

The prior reviewed blob of `pu_main.pas` was `ac5290d8681876b5cda3fccdbe2f46219f3f1e7d`.

### Extra Tools and a thinner macOS default toolbar

On macOS the object bar and the left and right bars are called Extra Tools
(Extra Tools: Top, Left and Right in View > Tool Bar), and the main bar is the
Toolbar. View > Customize > Extra Tools…, or Customize Extra Tools… in the menu
a right-click on those bars opens, shows a native sheet
(`skychart/cu_extra_tools.pas`, `skychart/macos/ExtraTools.swift`) in the style
of Customize Toolbar. It offers what the Toolbar Editor offers, keeps the
editor's rule that an item is in one bar only, and on Done sends the bars back as
Toolbar Editor lines, which Celeste lays out and saves as the editor's OK does.
The same right-click menu, whether opened on a button (`ToolButtonMouseUp`, the
FOV and magnitude handlers) or between buttons (`MDEditToolBar`), offers
Customize Toolbar… on the native toolbar's buttons, and the Toolbar Editor where
neither applies. The sheet's tabs follow the bars around the chart: Left, Top,
Right. View > Customize >
Toolbar… replaces View > Tool Bar > Customize Toolbar….

The macOS default toolbar leaves out new chart, open, save and print, which the
File menu and their shortcuts cover; advanced search, Now (the animation group's
reset to the current time) and Redo, which the Edit and Chart menus cover; and
Cascade and Tile Vertically, which window tabs replace. A space sets the search
field apart, and no two spaces meet. The standard layout chosen at first launch
and Customize Toolbar's default set follow this (`ThinMacMainBar`). Existing
layouts, the Toolbar Editor's presets and other systems keep the upstream bar.

Customize Toolbar's sheet cannot grow taller than its window below the toolbar,
and with over a hundred items AppKit squeezed the row with Done to no height, so
a click on Done missed it. `skychart/macos/ToolbarPalette.swift` puts the sheet's
item palette in a scroll view when the sheet opens, and leaves the sheet alone if
its views are not laid out as expected.

A chart window's proxy icon stands for the chart's file. Lazarus made the app
bundle every window's proxy icon; `skychart/cu_chart_tabs.pas` sets the Cocoa
widgetset's `useIcon` switch, which turns that off without changing the
widgetset, and gives each chart window the file it was opened from or saved to.

`skychart/pu_main.pas` adds the menus, names, sheet and chart files under
`{$ifdef LCLCocoa}`, and `skychart/Makefile.in` lists `ExtraTools.swift` and
`ToolbarPalette.swift` with the other Swift sources.

The prior reviewed blobs were `1d753faf830f3419ea492521c76b14d1f2d72324` for
`pu_main.pas` and `11db8474db178a93cb31413dd441586b78e4e765` for `Makefile.in`.

### Hidden menus and the chart close prompt

On macOS other commands cover four menu items, so `skychart/pu_main.pas`
hides them under `{$ifdef LCLCocoa}`:
- View > Full screen (F11): the window's full-screen button and View > Enter
  Full Screen replace it;
- Edit > Edit label: the Edit label toolbar button switches label editing;
- Setup > Toolbar editor: View > Customize replaces it;
- Setup > Reset language: Settings > General chooses the language.

The items stay in the form and their actions stay, so other systems keep them
and the toolbars can still offer the actions.

Closing one chart while others stay open used to discard it. Settings > General >
Prompt for save on chart close, on by default (`skychart/cu_general_settings.pas`,
key `PromptSaveOnChartClose` in the `[main]` section of skychart.ini), now asks
first: Save, Cancel or Don't Save (`SaveChartAlert` in
`skychart/cu_chart_tabs.pas`). The tab and window close buttons and Command-W
reach it through `ChartTabCloseQuery` and `BtnCloseChildClick`. Closing the
last chart quits, which saves the charts with the configuration as before.

The Customize Extra Tools sheet drops its Cancel button, and Done is the way
out. It says the bar is built in the sheet, and it marks the bar as a drop
zone, because unlike Customize Toolbar the items do not go onto the bars
around the chart.

The prior reviewed blob of `pu_main.pas` was `a08a4570135eb14c471b117c73bf0cfe3ba0ecb1`.

### Printing with the macOS print panel

On macOS, File > Print used to open Celeste's own Print window, which sent the
chart straight to the default printer without the system print panel, and
File > Printer setup opened Celeste's own printer window. Now File > Print opens the
system print panel as a sheet on the chart window (`skychart/macos/ChartPrint.swift`,
`skychart/cu_chart_print.pas`). The panel has the system's printer, presets,
copies, paper size, orientation, preview and PDF menu, plus a Celeste section
with the chart's own options: colors (color, black and white, as on screen),
the header and its text, the footer, and the margins. The preview is drawn by
Celeste each time the panel needs the page, so it follows the paper, the
orientation and the Celeste options. `skychart/cu_chart_page.pas` draws the page
as `Tf_chart.PrintChart` draws it for a printer, with the chart's printing copy,
the printable colors, the margins, header and footer, and fonts in points at
300 dots per inch. The Celeste options and the orientation are kept in
skychart.ini when a chart is printed or saved as PDF, not when the panel is
cancelled.

File > Printer setup is hidden, and so is its entry in the Print toolbar
button's menu: the panel chooses the paper and orientation, so macOS needs no
Page Setup either. File > Print Preview is hidden, since the panel previews the
page. PostScript and bitmap
printing are not offered on macOS: the panel's PDF menu saves or opens the page,
and File > Save image saves a picture.

`skychart/pu_main.pas` makes these changes under `{$ifdef LCLCocoa}`, and only when
the Swift object is linked. Without it, and on other systems, the Lazarus Print,
Printer setup and Print preview windows stay. `skychart/Makefile.in` lists
`ChartPrint.swift` with the other Swift sources.

The prior reviewed blobs were `7dbad6f1f08a305efe4dcdcb2587674ce9002301` for
`pu_main.pas` and `f410e6d16e5b370f1acc3269ffdc45682e0f791e` for `Makefile.in`.

### Advanced search as a native Find panel

On macOS, Edit > Advanced search used to open Celeste's modal search window:
two columns of radio buttons for the kind of object, an on-screen keypad with
catalog buttons, a Filter button for comets and asteroids, and an alert, after
which the window opened again, when the object was not found. Now it opens a
floating Find panel (`skychart/macos/AdvancedSearch.swift`,
`skychart/cu_search_panel.pas`) that stays open. A pop-up menu picks the kind,
in groups (deep sky, stars, Solar System, constellations, online), and the
panel shows only that kind's fields:

- a catalog kind has a number field and a catalog pop-up whose prefix (M, NGC,
  HD, ...) replaces the catalog typed; the keypad is gone;
- a name kind has a filter and a list; the panel filters names as you type, and
  Celeste filters comets and asteroids from the database when the typing
  pauses, starting from the window's own filter;
- the online kind has the name, the server pop-up and the source as a
  segmented control, with a spinner while Celeste waits for the server.

Find centers the chart on the object, and Object Info, at the left, opens its
details beside the panel, as the window's Find and Find info buttons do. Object
Info is unavailable until an object is typed or chosen. When the object is not found, the panel says
why under the fields. There is no Help button, as on Celeste's other macOS
windows.

The search window still does the work, hidden (`skychart/cu_search_source.pas`):
its radio group names the kinds, its boxes hold the names, its filters query
the database, and its `GetSearchText` turns the choice into the object to find,
looking it up online when asked. `skychart/pu_search.pas` changes in one way:
`GetSearchText` moves from private to public so the panel can call it.
`skychart/pu_main.pas` opens the panel from `Search1Execute`, after setting up
the proxies and lists as for the window, under `{$ifdef LCLCocoa}` and only
when the Swift object is linked; its `NativeSearchFind` runs the search as
`Search1Execute` and `FindInfo` do, returning the message instead of showing an
alert. Without the Swift object, and on other systems, the search window stays
as it is. `skychart/Makefile.in` lists `AdvancedSearch.swift` with the other
Swift sources.

The details window is called Object Details on macOS, and its buttons Center on
Object and View Neighbor. Its Close button is hidden, since the title bar's
close button and Command-W close it. `skychart/pu_detail.pas` sets these in
`SetLang` under `{$ifdef LCLCocoa}`, after the translated captions, which Linux
and upstream keep (Details, Center Object, Neighbor, Close). Its buttons sit in a bar
along the bottom of the window: `FormCreate` aligns their panel to the bottom
under `{$ifdef LCLCocoa}`.

View Neighbor lists the objects around the one shown in the information window
(`skychart/pu_info.pas`). On macOS that window is titled Neighbor Information
and hides its bottom bar, whose Close button the title bar replaces and whose
Help button is hidden on macOS. `Tf_main.NeighborObj` marks the listing and
`Tf_main.ListInfo` renames the window. `Tf_info.setpage` restores the
Information title and the bar for every other page and list, even while the
window stays open.

Edit > Find (Command-F) puts the cursor in the front chart window's search
field, through `focusSearchIn:` of the native toolbar
(`skychart/macos/WindowToolbar.swift`, `skychart/cu_window_toolbar.pas`).
Without that field it uses the Lazarus bar's search box, or else opens
Advanced search. Advanced search gets Shift-Command-F. Both are Command keys
whatever the keyboard shortcuts setting, since Control-F changes a chart's
saturation.

The prior reviewed blobs were `bdcea7ec99da107bf76884662feeb996d84613ea` for
`pu_main.pas`, `bb2ef34606950c4f3a18863b640b990739291ee9` for `pu_search.pas`,
`c866a7fe8b4b0853bab34e08dc20a2feea5d7c36` for `Makefile.in`,
`b5453a06df8eff9993a045cdfc3900264080d5e9` for `pu_detail.pas` and
`2cf9e12e277a84ea1f09546d5b348229dc069c1d` for `pu_info.pas`.

### Setup windows without OK, Apply and Cancel

On macOS a settings window applies each change as it is made and closes with
its close button or Escape. The Setup windows (Date / time,
Observatory, Chart, coordinates, Catalog, Solar system, Display, Pictures,
Internet, Calendar, and General, which Telescope settings and SAMP setup open)
now work that way. Their bottom bar of OK, Apply, Cancel and Help is hidden,
and `skychart/cu_live_settings.pas` presses Apply for the user: it compares
what the window's controls show at each poll and applies a change once the
controls stop changing, so a number applies when the typing pauses. Closing
the window applies a change the polls had not reached. The windows stay modal,
so the chart they copied their settings from cannot change underneath them.

Each page already keeps a change in its own copy of the settings, and OK did
the same work as Apply, so nothing is lost. Observatory's Apply also saves the
site to the favorites; there, changes apply through `ApplyConfigObservatory`
while editing, and the Apply button's handler runs once at close, so a site
name is not saved at every pause in the typing. The Manage tool box script
window takes each choice at once, so it loses its Close button the same way.
Command-W does not close these windows: while a Lazarus window is modal, the
main menu that owns the shortcut ignores it.

`skychart/pu_main.pas` attaches this to each window where it creates it, under
`{$ifdef LCLCocoa}`. The form files are unchanged, so Linux and upstream keep
the buttons.

The Setup menu also hides Save configuration now, since Celeste saves its
configuration at quit on macOS; All configuration options, which repeats the
Setup windows above it; and Reset chart and options. Their actions stay, so
other systems keep them and the toolbar editor still offers the actions. The
separators before them would end the menu, so they are hidden too.

The prior reviewed blob of `pu_main.pas` was
`e308e2c0ede6bb09a1ffbfd12f2af8bd7e6cbae9`.

### Setup > Date / time laid out with SwiftUI

On macOS, Setup > Date / time is a SwiftUI form (`skychart/macos/NativeSetup.swift`
and `skychart/macos/SetupDateTime.swift`) in three tabs, Time, Simulation and
Animation. Labels sit right-aligned in one column with the controls beside
them, as in the Mac's own settings windows. Dates and times use number fields
with stepper arrows, choices use pop-up menus and segmented controls, the
objects to simulate are check boxes in columns, and ΔT and the start of the
Gregorian calendar show with the other time options rather than behind a More
options button. Folder and program fields open the standard Open panel.

The Lazarus page (`fu_config_time`) stays in the window, hidden, and does the
work. `skychart/cu_native_setup.pas` lets the SwiftUI view read and set its
controls by name: a field hands over its text when editing ends, and setting a
control runs the handler a click or keystroke runs, so the page's rules (date
rollover, time zones, which fields are enabled) stay as they are. The labels
are the page's own translated captions, so the window follows Celeste's
language. Each change is then applied as on the other Setup windows
(`cu_live_settings`).

Buttons and check boxes are AppKit `NSButton`s, which carry their titles, so
the end-to-end tests find them by name. As the Lazarus page is hidden, the form
has no control of its own to focus, so `cu_native_setup` puts the view in the
form's window each time it shows (showing it modally makes a new window) and
makes that window key, and the view closes the window on Escape itself.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; it then opens
the page's More options panel, so the controls on it report themselves shown.
Without it, and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the two Swift sources with the others.

The prior reviewed blobs were `4b1a8915289002baa9604a795a2dd61143fc24a9` for
`pu_main.pas` and `e57dcc32a88511b73eb3e5739d2b2d396805ef87` for `Makefile.in`.

### Setup > Observatory laid out with SwiftUI

On macOS, Setup > Observatory is a SwiftUI form
(`skychart/macos/SetupObservatory.swift`) in two tabs, Observatory and Horizon,
laid out like Date / time and backed the same way by its hidden Lazarus page
(`fu_config_observatory`). Latitude and longitude are degree, minute and second
fields with N/S and W/E segmented controls; favourites, time zone and country
are pop-up menus. The world map is the page's own picture (Celeste's earth map,
or the one chosen with the Map button), so it works offline: the observatory
is marked on it, a click moves it there through the page's latitude and
longitude fields, and zoom buttons enlarge the map around it. Horizon groups
the local horizon line and picture, atmospheric refraction, absorption and the
depressed horizon.

The page applies latitude and longitude when a field is left, so
`cu_native_setup` now runs a field's OnExit when the SwiftUI field hands over
its text, and reads an image's picture for the map.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it, and
on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `d35de25f20a1605ccc24dac2fbe191610bde9ffa` for
`pu_main.pas` and `d46225ec1d421e6b059403425041186cd9a54581` for `Makefile.in`.

### Setup > Chart, coordinates laid out with SwiftUI as Chart Features

On macOS, Setup > Chart, coordinates is named Chart Features, in its menu
item, hint and window title, and is a SwiftUI window
(`skychart/macos/SetupChart.swift`) in the page's six tabs: Coordinates
(Chart, coordinates on the page), Field of vision, Projection, Object filter,
Grid spacing and Object list. It
is backed by its hidden Lazarus page (`fu_config_chart`) like Date / time and
Observatory. The per-field settings are tables with one row per field of
vision: the field's range, its projection, its star and nebula magnitude
limits and its grid spacing. Grid spacings are shown in degrees, minutes and
seconds (hours for right ascension) and typed the same way.

The page's grid spacings are angle controls with a published float `Value`,
so `cu_native_setup` now reads a control's published `Text` and sets a
published `Value` and runs its OnChange. A combo box whose text is not in its
list reads the item with that text. `ShowNativeSetup` takes an optional title
for the window, set again each time it shows, since a language change sets
the form's caption.

`skychart/pu_main.pas` shows the layout where it creates the window, and
renames the menu item and the first tab, under `{$ifdef LCLCocoa}`; the tab
is renamed again after a language change sets it back. Without the Swift
object, and on other systems, the Lazarus page shows as before under its
upstream names. `skychart/Makefile.in` lists the Swift source with the others.

The prior reviewed blobs were `a01dcaa223e49880484cbcf94e71c729bb156652` for
`pu_main.pas` and `5ce8e3352e7483ac3b8fc2f6585225f63f3c8464` for `Makefile.in`.

### Setup folded into the Chart menu on macOS

"Setup" is not a Mac menu name, and the windows it lists set up the chart.
On macOS, `skychart/pu_main.pas` moves the Setup window items, in their
upstream order, to the end of the Chart menu after a separator, and moves
Manage tool box script to the end of View > Tool box, beside the tool boxes
it edits. The Setup menu, left with only items already hidden on macOS, is
hidden. The items are moved at run time, under `{$ifdef LCLCocoa}`, so they
keep their actions and captions and `pu_main.lfm` keeps upstream's Setup
menu; Linux is unchanged.

Date / time is named Date & Time, in its menu item and window title, in Mac
title case; the menu caption doubles the ampersand so it shows.

The prior reviewed blobs were `26a4a0facd24d7e039e036bb137ce54e231cf0a9` for
`pu_main.pas` and `1a44254609a2fd5d0be681594bd1f5191035252b` for `Makefile.in`.

### Setup > Catalog laid out with SwiftUI

On macOS, Setup > Catalog (Chart > Catalog) is a SwiftUI window
(`skychart/macos/SetupCatalog.swift`) in three tabs: Catalog, VO Catalog and
User defined objects. It is backed by its hidden Lazarus page
(`fu_config_catalog`) like the other Setup windows. The Other software
(Deepsky 2000, HNSKY) and Obsolete stars tabs are left out on macOS; the
page keeps them for Linux and upstream.

The page's grids become lists. The Catalog tab shows one kind of object at
a time, chosen with a segmented control: each catalog has a pop-up for on,
search only or off, its fields of vision as pop-ups listing each field's
range, its folder with a Choose button, a color swatch and a download
button. The VO Catalog and User defined objects tabs list their tables and
objects the same way, with + and − buttons below.

A control in a list clicks the grid's cell, so the page's rules apply: a
catalog without its files stays off, a click on the folder opens the page's
header-file dialog, and the color and download open the page's own dialogs.
`cu_native_setup` now reads a string grid's rows, cells, column titles and
pick lists, sets a cell through the grid's OnValidateEntry and
OnSetEditText, runs the grid's mouse handlers at a cell (scrolling the row
into view first, since the handlers find the cell from the point), selects
a row, and chooses a page control's page.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it,
and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `d6a37e05314d015294ed5fad83710be6c998f430` for
`pu_main.pas` and `1a44254609a2fd5d0be681594bd1f5191035252b` for `Makefile.in`.

### Setup > Solar System laid out with SwiftUI

On macOS, Setup > Solar System (Chart > Solar System) is a SwiftUI window
(`skychart/macos/SetupSolarSystem.swift`) backed by its hidden Lazarus page
(`fu_config_solsys`), like the other Setup windows. It keeps all five tabs:
Solar System, Planet, Comet, Asteroid and SPICE ephemeris. The Comet and
Asteroid tabs' own tabs become a segmented control bound to the page's tab
controls, so the page can still turn to one itself, as it does after
loading asteroid elements. The page hides one asteroid tab (Data
Maintenance); the window leaves it out too.

Loading, downloading, computing and deleting still run on the page, which
writes its messages to its memos during the button's action. The window
shows each memo scrolled to its end and reads the page again twice a second
while it shows, so the messages appear as they are written. The SPICE file
list reads the page's list view; each file's check box checks its item, and
a file's Refresh and Delete open the page's context menu at the item first,
so the page's menu items act on that file as after a right click.

`cu_native_setup` now reads and sets a date edit's and a Julian day
picker's day, an up-down arrow's position and range, a spin field's value
(set directly, since a spin field on the hidden page may have no handle to
read its text), a list view's rows, cells and check boxes, opens a list
view's context menu at an item, and clicks a menu item.
`cu_live_settings` now counts a list's items in its fingerprint, so adding
an ephemeris or restoring the default order applies at once.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it,
and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `64640e2b919fa24704d1ebdcfc8b1c0be8ee2557` for
`pu_main.pas` and `58ad314e622452efb6ad5951c8f2bb26993da5da` for `Makefile.in`.

### Setup > Display laid out with SwiftUI

On macOS, Setup > Display (Chart > Display) is a SwiftUI window
(`skychart/macos/SetupDisplay.swift`) backed by its hidden Lazarus page
(`fu_config_display`), like the other Setup windows. Its ten tabs become a
sidebar, as in System Settings, bound to the page's tab control so Celeste
can still open the window at a given page. Every setting stays: stars and
nebulae, colors, deep-sky colors, sky color, grids, lines, labels, fonts
and the finder circles and rectangles.

Colors are the page's own swatches: a click runs the shape's mouse handler,
so the page opens its color dialog and keeps its rules (a sky color that
also sets the background and text colors, the deep-sky brightness preview).
Fonts show the page's font names, and Choose presses the page's button,
which opens its font dialog. Label sizes, magnitude steps and rotations
step within their up-down arrows' ranges. The finder lists read the page's
grids: a row's check box clicks the grid's cell, its fields set cells
through the grid, and Compute acts on the selected row.

`cu_native_setup` now reads a color swatch's color and clicks it.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it,
and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `e601d62494262c7c24b1a43349c5f9998722c9e3` for
`pu_main.pas` and `3619f0f7cf2a97e8a339f0e3913252a4397368cc` for `Makefile.in`.

### Setup > Pictures laid out with SwiftUI

On macOS, Setup > Pictures is a SwiftUI window
(`skychart/macos/SetupPictures.swift`) backed by its hidden Lazarus page
(`fu_config_pictures`), like the other Setup windows. Its four tabs stay
tabs, bound to the page's tab control: object pictures, the background
picture, online DSS and the image archive. Every setting stays.

The Background tab shows the page's own preview of the picture. The page
draws it a moment after a slider moves, so the window reads the page again
twice a second while it is open. A preview is made again only when its
bytes change. The image archive is a list of the page's grid rows: a check
box clicks the grid's cell, the folder field sets the cell, and Choose picks
a folder and turns the row on, as the page's folder button does.

The archive grid reads its cells into the settings only as it draws them.
Behind the SwiftUI view the page is hidden and never draws, so
`cu_native_setup` now draws a changed row of a hidden grid on a bitmap, off
screen, for the page to read. It also reads a grid's column titles from its
`Columns`, which the grid's title cells do not hold.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it,
and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `9d837b9717bc5193d03734e4ea6e291a9bedce15` for
`pu_main.pas` and `b6c0149072e88bc1435b60c08838aacc775b9e5b` for `Makefile.in`.

### Setup > Update laid out with SwiftUI

On macOS, Setup > Update is a SwiftUI window
(`skychart/macos/SetupUpdate.swift`) backed by its hidden Lazarus page
(`fu_config_internet`), like the other Setup windows. Its four tabs stay
tabs, bound to the page's tab control, so Celeste can still open the window
at a given tab: orbital elements, online DSS, artificial satellites and the
proxy. Every setting stays.

The lists of URLs are Mac text views. Smart quotes, dashes and links are
off in them, so a URL stays as typed. Each change goes to the page's memo
as it is typed, so closing the window keeps it. The page's buttons still
fill the lists in. The online DSS servers are a list of the page's grid
rows, a name and a URL each. The proxy's server fields show only with a
proxy on, as on the page, and its password is a secure field.

The online DSS grid keeps its cells in the settings only when editing ends.
`cu_native_setup` now ends editing when it sets a cell, as leaving the cell
does.

`skychart/pu_main.pas` shows the layout where it creates the window, under
`{$ifdef LCLCocoa}`, and only when the Swift object is linked; without it,
and on other systems, the Lazarus page shows as before. `skychart/Makefile.in`
lists the Swift source with the others.

The prior reviewed blobs were `5485b9a92e9ba4471aebc54aa11a4a784c43c17f` for
`pu_main.pas` and `b5932e356ad57ec6457e7a88a4c500f47d87c4be` for `Makefile.in`.

### Calendar's setting moved to Date, Time, & Calendar

On macOS, with the SwiftUI Setup windows, Setup > Calendar's one setting,
the height of the calendar's graphs, is set in Date & Time, renamed Date,
Time, & Calendar, in a Calendar tab after its own three
(`skychart/macos/SetupDateTime.swift`). Calendar is hidden from the Chart
menu, and its action opens Date, Time, & Calendar instead.

The Date & Time page (`fu_config_time`) has no field for the setting, and
its form file stays upstream's. `skychart/cu_setup_calendar.pas` adds a
hidden field to the page as the window is made, with Setup > Calendar's
captions and range (100 to 500), for the SwiftUI layout to reach by name.
The page's own chart settings hold the value, so applying the page applies
it, and the page's live settings see the field change. `cu_native_setup`
gains `NativeSetupLinked`, which tells whether the SwiftUI windows are
linked, and the new window name.

Linux, and macOS without the Swift object, keep Setup > Calendar and the
name Date & Time: every change in `skychart/pu_main.pas` is under
`{$ifdef LCLCocoa}` and asks `NativeSetupLinked`. `Tf_configcalendar` is
unchanged. `skychart/Makefile.in` is unchanged.

The prior reviewed blobs were `0b74d094b1f2f47fe74738a9244e49bc2d96172d` for
`pu_main.pas` and `2fa90793e9e9c0dc105bfa8fd32e153d1c56c53f` for `Makefile.in`.

### SAMP confirmation boxes keep their own settings

In `skychart/fu_config_system.pas`, the handlers for the SAMP boxes "Ask
for confirmation before to load the image" and "... the table" set
`SampConfirmImage` and `SampConfirmTable` from the coordinates box,
`CheckBox1`, so neither box's own click was kept. Each handler now reads
its own box. This fixes Celeste on every system; the page shows each
setting in its own box already.

The prior reviewed blob was `7f2b7a19e1badb3a3ecb08f4f50369a930f5bd70` for `fu_config_system.pas`.

### Telescope Settings and SAMP Settings laid out with SwiftUI

On macOS, Setup > General is hidden, and its window held only the
telescope and SAMP pages: the language, server and every group of its
General page moved to Settings. That General page, left with just its
heading, is now hidden too (`skychart/fu_config_system.pas`, `Init`, under
`{$ifdef darwin}`), and a hidden page falls back to the telescope page.

With the Swift object linked, the window is laid out with SwiftUI
(`skychart/macos/SetupTelescope.swift`) over its hidden Lazarus page, like
the other Setup windows, and shows the one page it was opened at, without
tabs: Telescope > Telescope Settings shows the telescope page, and SAMP
Settings the SAMP page. `skychart/pu_main.pas` names the window for that
page each time it opens, and names both menu items the same way, in Mac
title case; the names are in `cu_native_setup`. The page's rules still
apply: choosing Manual mount shows the knob settings, and each SAMP option
follows its box.

Every change in `pu_main.pas` is under `{$ifdef LCLCocoa}` and asks
`NativeSetupLinked`; without the Swift object, and on other systems, the
Lazarus window shows as before. `skychart/Makefile.in` lists the Swift
source with the others.

The prior reviewed blobs were `a2b2b0a7389e849c790db76fdb2c8249aa31a3da` for
`pu_main.pas`, `2fa90793e9e9c0dc105bfa8fd32e153d1c56c53f` for `Makefile.in`
and `b2467e10c251b433014f531461f6adb07ce09d51` for `fu_config_system.pas`.

## The Mac menu bar cannot be hidden

View > Toolbar > Main menu, and its Control-Shift-M shortcut, set the main
form's menu to nil, which on macOS empties the Mac menu bar and leaves no
menu to turn it back on with. A `NoMenu` key in `skychart.ini` did the same
at startup. On macOS, `skychart/pu_main.pas` now hides the item, makes the
action do nothing so the shortcut does nothing, and ignores `NoMenu`. Each
change is under `{$ifdef LCLCocoa}`, so other systems keep the option.

The prior reviewed blob was `6259493f37facffe20a99270080231a2f9663ca0` for
`pu_main.pas`.

## Telescope Connection laid out with SwiftUI, with Connect automatically on startup

On macOS, Telescope > Connect telescope is named Telescope Connection, as is
its window, `skychart/pu_mount.pas`. With the Swift object linked, the form
moves its own controls into a panel that stays hidden and keeps driving the
mount, and the window is laid out with SwiftUI
(`skychart/macos/SetupTelescopeConnection.swift`). The layout reads the form
twice a second for the position, lights and messages. `cu_native_setup` lets
a layout name the controls a form owns, not only a frame's, and hold a
control down and let it go, as the handpad arrows need.

Connect automatically on startup is offered only for a telescope that has
connected (`skychart/cu_telescope_autoconnect.pas`). When the mount
connects, the form remembers its setup: the interface and that interface's
driver, server and device. Celeste keeps it in `ConnectedTelescope` in the
`[main]` section of `skychart.ini` at once. The check box in Telescope
Connection, and the same option in Settings > General, are available only
while the chart's setup is that one, and show the option off otherwise. A
chart connects at startup only when the option is on and its setup is ready.
So a changed driver, server or interface, or Celeste's default INDI
simulator, must connect once first. Settings > General applies the option
to every chart, to each open Setup window's copy of the chart settings, and
to `skychart.ini` at once.

Every change in `pu_mount.pas` and `pu_main.pas` is under
`{$ifdef LCLCocoa}`. Without the Swift object the form keeps its Lazarus
layout, and on other systems Celeste connects at startup as before.
`skychart/Makefile.in` lists the Swift source with the others.

The prior reviewed blobs were `92e809b63ca36d06dbdd392133d2d48d82b37280` for
`pu_main.pas`, `1344e091a71d590d7b9e098456eedd6b5bd7f101` for `Makefile.in`
and `541b5adb356306da1fcd3ab066135b41affbdf30` for `pu_mount.pas`.

## The Telescope menu offers only what the telescope can do now

On macOS, `skychart/pu_main.pas` feeds the Telescope menu the active
chart's telescope state (`skychart/cu_telescope_menu.pas`) as the chart
changes and as the menu opens. Sync and Track telescope are available only
while the telescope is connected. Slew and Abort Slew are one item, which is
Abort Slew only while a slew is under way, so a second slew cannot be
started by mistake. INDI Control panel is available only while an INDI
server can answer: on this Mac, while an `indiserver` process runs; the
processes of another computer cannot be seen, so for a remote server it
stays available. Each change is under `{$ifdef LCLCocoa}`, so other
systems keep the menu as it was.

The prior reviewed blob was `bcc3de2e46bd3b29442aca71453496f2ab8b4e78` for `pu_main.pas`.

## The Window menu loses its lock item and Lock chart position moves to View

On macOS the Window menu's lock item read "No object to lock on" whenever no
object was chosen, and Lock chart position sat among the window commands.
`skychart/pu_main.pas` now hides the lock item, as the chart's menu and the
toolbar still lock on an object, and moves Lock chart position after
Position in the View menu. Both changes are in the LCLCocoa set-up, so other
systems keep the menu as it was.

The prior reviewed blob was `f91b15bfc06300d89c4877236140dbca0fa8cf26` for `pu_main.pas`.

## View > Server information is View > TCP/IP Server, a window of its own

On macOS, View > Server information opened the shared Info window, titled
"Info", with a Close button and a list of numbered slots that did not say
which server it meant. `skychart/pu_main.pas` now names the item TCP/IP
Server, as Settings > Network names the server, offers it only while the
server is turned on there, and opens the server's own window
(`skychart/cu_server_window.pas`, laid out by
`skychart/macos/SetupServer.swift`). The window says where the server
listens, or that it starts the next time Celeste opens, and lists the
programs connected, each with Disconnect. It has no Close button; the
window's close button and Command-W close it. `pu_main.pas` records the
port the server listens on and gathers the server's state for the window.
Each change is under `{$ifdef LCLCocoa}`, and a build without the Swift
object keeps the Info window, so other systems keep the item as it was.
`skychart/Makefile.in` lists the Swift source with the others.

The prior reviewed blobs were `a85208296aa03dc9e0e24c6e38ec42799e28fad8` for
`pu_main.pas` and `1a6c9d6ccfef9d98d5ff489a7a988fb35dd64ad3` for `Makefile.in`.

## View drops Edit tool bar, Trajectories and the two mouse modes

On macOS, View > Customize edits the toolbars, so View > Tool Bar's Edit tool
bar item and the separator under it are hidden. Trajectories, Change mouse
mode and Distance measurement are hidden from View too, with the separator
that set the two modes apart. `skychart/pu_main.pas` hides the items in the
LCLCocoa set-up, so other systems keep the menus as they were.

The prior reviewed blob was `e6b871d9e0844d6df97ec50027d90f9d7e7245b1` for `pu_main.pas`.

## View > Clock gives the focus back to the chart's tab

On macOS, View > Clock showed LCL's "Can not focus" error. Once the charts
move into window tabs the main form is hidden, and focusing a hidden form
raises. `skychart/pu_main.pas` now selects the active chart's window after
showing the clock while the tabs are on. The change is under LCLCocoa, so
other systems still focus the main form as before.

The prior reviewed blob was `ec1be1064a2f839de8ac14e74ad0d2588f15f037` for `pu_main.pas`.

## Calendar, Mosaic, Pole precession and Object List buttons

On macOS, windows close from the title bar or with Command-W. In
`skychart/pu_calendar.pas` the calendar now hides its Close button. In
`skychart/pu_mosaic.pas` the mosaic hides Close and Clear. Clear only blanked
the frames until the next change redrew them, and closing the window already
restores the chart. Load and Save move to the right and gain an ellipsis, as
both open a file dialog. Closing from the title bar stops a pending redraw,
as Close did. In `skychart/pu_precession.pas` the Apply button reads Draw.
In `skychart/pu_main.pas` View > Object list is titled Object List and shows
no bottom bar, as Neighbor Information already does. Each change is under
LCLCocoa, so other systems keep the windows as they were.

The prior reviewed blobs were `a7b386b9df095a1a9e3ce94e69c5cc6f85d32884` for
`pu_main.pas`, `52188a2cb1a2f45c684350204ecbc33be0440777` for
`pu_calendar.pas`, `689c9c60cbd94e0e75aea5547084d8064b558c3c` for
`pu_mosaic.pas` and `4ce6a9ed687e90609972c1baaf3f2e3cd87a09a5` for
`pu_precession.pas`.

## Set FOV and Position apply each change as it is made

On macOS, View > Set FOV and View > Position have no OK, Apply or Cancel. The
chart follows each change once typing or dragging pauses, and the title bar
closes the window. `skychart/pu_main.pas` attaches TLiveSettings, the helper
the Setup windows already use, when each window first opens. It hides
Position's button bar, and Set FOV's OK, Apply and Cancel, which sit on the
form itself, and shortens Set FOV to its slider and field. The upstream forms
are unchanged and the code is under LCLCocoa, so other systems keep the
buttons.

The prior reviewed blob was `5a7df98270d6a6db33b56369323dd82e4d9dd87c` for `pu_main.pas`.

## Solar System Information gets a native sidebar

On macOS, View > Solar System Information showed an icon bar, a time bar
drawn in a paint box, and radio groups and check boxes in a side panel.
`skychart/cu_planet_info_native.pas` keeps Celeste's own picture and puts a
SwiftUI sidebar (`skychart/macos/PlanetInfoSidebar.swift`) beside it, with a
view list, the time bar's buttons as SF Symbols, and the window's own
options. The sidebar sets the window's controls by name and presses hidden
buttons that run the window's actions and time-bar buttons, so the window
keeps doing the work. `skychart/pu_planetinfo.pas` moves the body of the
time bar's click handler into `NavButton`, which the click still calls, and
adds `NavLit` to read which buttons are lit; nothing else in the window
changes, so other systems keep it as it was. `skychart/pu_main.pas` shows
the sidebar under `{$ifdef LCLCocoa}` outside kiosk mode, and a build without
the Swift object keeps the window as it was. `skychart/Makefile.in` lists the
Swift source with the others.

The prior reviewed blobs were `1ec8566259c1ec3b02a5735a37b533e86be9fcc3` for
`pu_main.pas`, `69ea73e717df6b60ccfb5168fdb3f9886a2f229e` for
`pu_planetinfo.pas` and `f88c08a1c1f9b3f5795245b9132b0c179fb7dba6` for
`Makefile.in`.

## Release notes no longer open at launch

Upstream opens the Info window modally with its release notes on the first
launch and on any launch after the profile's version falls behind the
app's. Each upstream merge raises that version, so every Celeste update
opened upstream's notes before the chart. On macOS the changelog and the
update window carry the release notes, so `skychart/pu_main.pas` makes
`ShowReleaseNotes` close the splash and return under `{$ifdef LCLCocoa}`.
The profile is still migrated, and other systems keep upstream's window.

The prior reviewed blob was `c5a6fe8dac2ae4a7e1be71a83f54751edd78216b` for `pu_main.pas`.

## Errors offer a diagnostic report

A failure while unpacking or adding a downloaded catalog escaped
`Tf_updcatalog.DownloadComplete`, which the download thread runs through
`Synchronize`. The thread caught it and reported it as "Download error"
although the download had worked, and nothing was recorded unless verbose
tracing was on. On macOS, under `{$ifdef LCLCocoa}`,
`skychart/pu_updcatalog.pas` now names the failed step (download, unpack,
add to charts) through `cu_diagnostics_ui`, and a user's Abort is logged
rather than reported. `skychart/cu_httpdownload.pas` adds the exception
class to the error text. `skychart/pu_main.pas` starts the always-on log in
the profile folder once it is known, routes unhandled and startup errors to
the same alert, and adds Help > Copy Diagnostic Report. The report holds
versions, the problem and recent log lines. It never reads the settings
file, and it writes the home folder as `~`. Other systems keep upstream's
messages.

The prior reviewed blob was `1fefc4ab49a8a1bbebf0dc7335b694b1e1efaa6e` for `pu_main.pas`.

## Manage Object Catalog is a SwiftUI window

Update > Install object catalog installs, updates and removes catalogs, and
its window spreads them over seven grids whose state shows only as a
colored cell, with Yes/No questions and Open Catalog Setup and Close
buttons. On macOS, under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` names
the menu item Manage Object Catalog and attaches `cu_updcatalog_native`,
which shows the window as `skychart/macos/ManageCatalogs.swift`: a sidebar
of kinds, a row per catalog with Install, Update or Remove…, an info
popover with its versions and web page, and a progress bar with Stop. The
Lazarus window stays, hidden, and does the work through
`Tf_updcatalog.NativeAction`, added to `skychart/pu_updcatalog.pas`;
Install and Update start at once and only Remove asks. The window title
follows the menu, and Open Catalog Setup and Close are not offered.
`skychart/Makefile.in` builds the new Swift file. Other systems keep the
Lazarus window and its buttons.

The prior reviewed blobs were `b16c7afd1acf35aa4456b892e4b2d48ef82de23a` for
`pu_main.pas` and `647f67445b20ad9c130fff8bad3d71c2656f6f8f` for `Makefile.in`.

## macOS picks the toolbar layout

On first use upstream asks for a button layout in a Layout selection
window, and asks again, with Cancel, for a profile older than 4.3a. On
macOS, under `{$ifdef LCLCocoa}`, `Tf_main.SelectLayout` in
`skychart/pu_main.pas` doesn't show the window: a new profile gets the
standard layout, which the native toolbar is built around, and an older
profile keeps its own. Other systems keep the prompt.

The prior reviewed blob was `0dcced29620b1daf823ccc9283802f334ac3470b` for `pu_main.pas`.

## Update's data items show one progress window

Update > DeltaT recent value, Jupiter GRS longitude, Comet elements,
Asteroid elements and Artificial satellites open Solar System or the
Calendar, press their download buttons and close them again, with a
download dialog for each file and, for some, no message at the end. On
macOS, under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` runs each in
the window of the new `cu_update_progress` unit
(`skychart/macos/UpdateProgress.swift`, which `skychart/Makefile.in`
builds): a step, a progress bar and Stop, on the threaded downloader. A
download lands beside the file it replaces, so a failure keeps the old
data, and a native alert then says what was updated, or the diagnostic
alert what failed. Comets, asteroids and the Great Red Spot still load
through the Solar System page, which stays hidden. The diagnostic alert
and the catalog window's prerequisite notice become native alerts
(`skychart/pu_updcatalog.pas`). ap-i.net's host answers 503 to bursts of
requests, so on macOS `skychart/cu_httpdownload.pas` reads a file's size
from its GET rather than a HEAD request first, one request a file, and a
busy server is retried after 15 and 45 seconds. Other systems keep
upstream's path.

The prior reviewed blobs were `227fd3197c6f49718f6117fdee33f6fbfff9db19` for
`pu_main.pas` and `f6c4a81e5e2033695c69e813e310aa63ec224c85` for `Makefile.in`.

## Update's data items get past the server's security check by hand

ap-i.net's host can answer a download with o2switch's browser security
check, a captcha page titled "Test de sécurité / Security check", for any
client, protocol or network. Waiting and asking again doesn't pass a check
made for a person. On macOS `cu_update_progress` recognises the page,
doesn't retry it, and offers Open in Browser and Choose File…: the user
passes the check in a browser, saves the file, and the update goes on with
it. Optional files are skipped rather than asked for, so under
`{$ifdef LCLCocoa}` `skychart/pu_main.pas` marks the asteroid light curves
and the satellite magnitudes optional, and uses a satellite file a browser
already unpacked as it is. Other systems keep upstream's path.

The prior reviewed blob was `5a9e73e1fac356954ad511e22abddfad63d1919d` for
`pu_main.pas`.

## The Clock is a native window, and two menu items are tidied

QA found View > Clock a red-on-black tool window under a light title bar,
its proportional digits shifting as the seconds changed. On macOS, under
`{$ifdef LCLCocoa}`, `skychart/pu_clock.pas` moves its labels to a panel
shown as the new SwiftUI layout `skychart/macos/ClockFace.swift` (which
`skychart/Makefile.in` builds): a standard window in the system's colours
with monospaced digits. The colour box for the red face is hidden there. In
`skychart/pu_main.pas` the Update menu's Jupiter GRS longitude item drops the
colon its caption shares with Solar System's label, and View > Tool box >
All configuration options, upstream's panel of settings that macOS keeps in
Settings and the Chart menu, is hidden with its F9 key. Other systems keep
upstream's clock and menus.

The prior reviewed blobs were `bbeda2407a37d5b44a932ad401ec5a62db0eec55` for
`pu_clock.pas`, `197264a7af65f8d339366b757a74d8b91b6e7eec` for `pu_main.pas`
and `219ba15c693000be7bb1d7a7e8729c6b16f126b5` for `Makefile.in`.

## Comet and asteroid updates fall back to NASA/JPL

Update > Asteroid elements downloads `mpc5000.dat` from www.ap-i.net. That
host has answered with a browser security check and, in December 2026,
with TLS errors. Update > Comet elements also relies on a single host. On
macOS both updates now try their configured sources first. If those give
nothing usable, they download the same kind of elements from the NASA/JPL
Small-Body Database query API, which is public domain:
- comets: every comet, with the query and fields of the pinned
  `data/sources/jpl-ssd` snapshot;
- asteroids: the 5,000 brightest numbered asteroids, without Pluto, which
  Celeste already draws as a planet.

The new unit `skychart/cu_sbdb.pas` converts the result to the MPC comet
one-line format and to MPCORB, the formats Celeste already loads. The comet
conversion is a port of the reviewed `tools/data_pipeline/comet_samples.py`
and gives the same lines for all 2,252 pinned rows
(`tests/notices/sbdb-elements.pas`). It rounds decimals half to even, as
Python does. With a fallback to follow, a security check page no longer
leads to the browser route, and a failure alert appears only when JPL fails
too. The done message then says the elements came from NASA/JPL.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` calls
`TUpdateProgress.DownloadElements` in place of `DownloadList` for these two
items. Other systems keep upstream's path.

The prior reviewed blob was `44f539426325204ec309d05127b27536b9a53f22` for
`pu_main.pas`.

## Leap seconds and Earth orientation fall back to IERS, IANA and USNO

Update > Delta T downloads `leap-seconds.list`, `finals.data` and
`deltat.txt` from www.ap-i.net, the same host that has answered with a
browser security check and TLS errors. On macOS each file now has
secondary sources:
- `leap-seconds.list`: the IERS copy at hpiers.obspm.fr, then the IANA
  time zone database copy at data.iana.org;
- `finals.data`: the US Naval Observatory `finals.daily.extended`, then the
  IERS `finals.all.iau2000.txt`;
- `deltat.txt`: no public source keeps this table, so Celeste derives it
  from the Earth orientation and leap second files it just loaded.

The new unit `skychart/cu_time_data.pas` checks every file before it
replaces the current copy. A leap second list must match its own SHA-1
line and must not have expired. Earth orientation records must reach today
and start before 2000. A Delta T table must reach the current year with
plausible values. A fallback finals file keeps only the rapid solution
columns, as `tools/data_pipeline` does for the bundled copy, and the Delta T
derivation is a port of `derive_delta_t`. `tests/notices/time-data.pas`
shows the derivation gives the bundled `deltat.txt` byte for byte, and that
pages, expired lists, altered lists, gaps and stale records are refused.
The done message says when a secondary source was used.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` calls
`TUpdateProgress.DownloadTimeFile` in place of `Download` for these three
files. Other systems keep upstream's path.

The prior reviewed blob was `90026c665ffb845490bfa3f502e2b3625249d595` for
`pu_main.pas`.

## The download dialog records the user's Cancel

`skychart/component/downloaddialog/downloaddialog.pas` gains a read-only
`Cancelled` property. It is set when the user presses Cancel, or closes the
dialog while a transfer runs, and cleared when a download starts. Upstream
callers don't read it, so their behaviour is unchanged.

The optional Hipparcos download needs it to tell a cancel from a failure
(#118). The first fix took an empty response text for a cancel, but the
dialog clears that text when it follows a redirect. CfA's redirect loop
then looked like a cancel, and the install stopped instead of trying the
VizieR mirror. The 1.1.1 release candidate's real download test caught it.

## Spacecraft from JPL Horizons

Update > Spacecraft is a new macOS item. It downloads state vector tables
for a curated list of spacecraft from the JPL Horizons API, such as JWST,
Parker Solar Probe, Europa Clipper and the Voyagers. Horizons makes SPK
files for comets and asteroids only, so the new unit
`skychart/cu_horizons.pas` writes each table as a small SPK file (type 13,
Hermite interpolation, heliocentric J2000 states). The files go to the
private `spk` folder and are added to the SPICE body list, the same path
Solar System > SPICE uses. The curated list, with each spacecraft's NAIF
identifier and table step, is in `skychart/cu_spacecraft.pas`. When
Horizons' predictions for a spacecraft end inside the requested span, the
request is repeated up to that day. Nothing is bundled; the files are
downloaded on request.

`tests/ephemeris/horizons_spk.pas` writes an SPK file from a synthetic
two-body orbit and reads it back through CALCEPH. Positions between table
rows agree with the exact orbit to within 1 m.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` adds the menu item after
Update > Artificial satellites and the `UpdateSpacecraftNative` handler.
Other systems keep upstream's menus.

The prior reviewed blob was `182467d25004f4daac2ddd9bf2ecfc078c60821f` for
`pu_main.pas`.

## Spacecraft as their own layer, and bodies added from Horizons

Spacecraft drawn through the SPICE body layer looked like asteroids and
could not be hidden. On macOS they are now their own layer:

- `skychart/cu_plot.pas` adds `PlotSpacecraft`, a body between two solar
  panels, used by `skychart/cu_skychart.pas` for bodies with negative NAIF
  identifiers.
- `skychart/u_constant.pas` adds the chart setting `ShowSpacecraft`,
  default on, which `skychart/pu_main.pas` reads, saves and toggles from
  Chart > Show objects > Show spacecraft. Hidden spacecraft are not drawn,
  and `skychart/cu_planet.pas` does not find them at their place. Find
  shows a spacecraft it finds by name, as it does a comet.
- `skychart/cu_planet.pas` adds the mission and the data's source, fetch
  date and covered dates to a tracked body's details.

Update > Add from JPL Horizons, a new macOS item, searches the Horizons
lookup API for a spacecraft, asteroid or comet and adds it to the bodies
Update > Spacecraft downloads, or removes one added before. The window is
the new unit `skychart/cu_horizons_ui.pas`; the list is kept in the
private `spk` folder. A comet's name holds a '/', so its file name uses a
division slash, and `skychart/cu_calceph.pas` turns it back into '/' for
the label. Every value in a Horizons request is percent-encoded, and
characters a number, record or designation does not need are refused.

`tests/ephemeris/horizons_spk.pas` checks the requests, the lookup
parsing, the file names, the saved list and the details' dates.

All of these edits are under `{$ifdef LCLCocoa}`, so other systems keep
upstream's layer and menus.

The prior reviewed blob was `856f1932532cc3c5019b384531236b1d107ccf9c` for
`pu_main.pas`.

## The Data menu, Update All and Data Status

QA found that the Update menu mixed refreshes of data that goes stale with
adding and installing objects, that "Update" read as software updates
(which are in the Celeste menu on macOS), that its items were bare nouns
such as "Comet elements", and that there was no single place to see how
current the data was.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas`:

- names the menu Data and its refreshes Update Comets, Update Asteroids,
  Update Artificial Satellites, Update Spacecraft, Update Delta T and
  Update Jupiter GRS Longitude, and gives Manage Object Catalog an
  ellipsis;
- orders the menu in groups: Update All, the solar system refreshes, the
  time refreshes, Add from JPL Horizons and Manage Object Catalog, then
  Data Status;
- adds Update All (Shift-Command-U), which runs every refresh in one
  progress window and ends with one alert, and Data Status, a window
  listing each kind of data with its state, date, span and source.

The progress window, the status readers and the status window are the
fork's own units `skychart/cu_update_progress.pas`,
`skychart/cu_data_status.pas` and `skychart/cu_data_status_ui.pas`. Each
update records its source and time in the profile's `data-sources.ini`.

Other systems keep upstream's Update menu and its items.

The prior reviewed blob was `173069f56506ffb5cd89f04acd4b305df88678cd` for
`pu_main.pas`.

## Data Status and Add from JPL Horizons as ordinary windows

QA asked what the Done buttons of Data Status and Add from JPL Horizons did
beyond closing the window: nothing. As modal dialogs, they also kept the
progress window's Stop from working, so Data Status closed and reopened
around each update, and Horizons downloaded what was added only once the
window closed.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` now shows both as
ordinary windows, closed with Command-W or the close button, without Done
buttons. Data Status stays open while updates run and reads its rows again
when each ends. In Add from JPL Horizons, Add downloads the body at once
and Remove deletes its file at once. The Data menu moves before Window, so
the menu bar reads File, Edit, View, Chart, Telescope, Data, Window, Help,
with Window and Help last as in other Mac apps.

The prior reviewed blob was `8a27a7e26db3964258427084fe6822f3964a6d71` for
`pu_main.pas`.

## Settings > Data, and the proxy and SAMP in Settings > Network

Where Celeste downloads orbital elements, satellite elements and DSS
pictures, whether it asks first, the proxy, and SAMP's choices apply to the
whole app and are set once, but were reached from Chart > Update and
Telescope > SAMP Settings beside settings of the chart.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` now hides Chart > Update
and links Settings > Data, and the proxy and SAMP in Settings > Network, to
the running configuration; Telescope > SAMP Settings opens Settings at
Network. Settings > Data lays out a Chart > Update page that is never shown,
so its preset buttons and rules stay. Only the fields these panes hold are
copied back to the running configuration, and each change is written to the
configuration file at once, as in the other Settings panes. The fork's own
units `skychart/cu_data_settings.pas` and `skychart/cu_data_settings_ui.pas`
do the copying and saving.

Other systems keep Chart > Update and SAMP Settings.

The prior reviewed blob was `9db27e6883a96af28948b694dc27843ae8860ed5` for
`pu_main.pas`.

## The TCP/IP server and SAMP in Settings > Sharing

QA found Settings > Network, in two columns, unbalanced and twice as wide
as the other panes. It held two kinds of setting: how Celeste reaches the
internet (the Simbad & Vizier mirror, the proxy and FTP), and how other
programs reach Celeste (the TCP/IP server and SAMP). Network keeps the
first, in one column; a new Settings > Sharing pane holds the second.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` now opens Settings at
Sharing for Telescope > SAMP Settings, and its comments name Sharing for
the server. Other systems are unchanged.

The prior reviewed blob was `39804163ced4ba4cf690caa7edb61d6a1462a595` for
`pu_main.pas`.

## Chart > Display's app-wide choices in Settings > Appearance

The icon theme, night vision's colour, the chart information in the menu
bar, the chart's position in the title bar and text-only object details
apply to every chart, but were set in Chart > Display among the settings
of the chart in front.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` now applies each as it
changes in Settings > Appearance, as applying Chart > Display did: a new
theme is loaded, night vision is turned off and on again for its colour,
and the charts are redrawn for the menu bar and title. Chart > Display's
SwiftUI layout leaves these controls out; its Lazarus page keeps them, so
other systems keep them there. The fork's own units
`skychart/cu_app_settings.pas`, `skychart/cu_data_settings.pas` and
`skychart/cu_data_settings_ui.pas` save each change to the configuration
file at once.

The prior reviewed blob was `7097abcdcc19d80ea9e1cbd854f45af630d67096` for `pu_main.pas`.

## The chart's details in a menu bar icon on macOS

QA found the chart information written in the menu bar crowded most menu
bars, and asked for a menu bar icon whose panel shows the details instead.
macOS also has one icon set, so the icon theme is no longer offered.

Under `{$ifdef LCLCocoa}`, `skychart/pu_main.pas` now sends the chart in
front's details, one per line, to the menu bar icon's panel, and leaves
them out of the menu bar. The fork's own units `skychart/cu_chart_status.pas`
and `skychart/macos/ChartStatus.swift` show the icon and its panel;
Settings > Appearance turns the icon on, saved as `[main] MenuBarIcon`.
Other systems keep Show chart information as it was.

`skychart/Makefile.in` lists `macos/ChartStatus.swift` among the Swift
object's sources. The prior reviewed blob was `a9e46b6942669e232a441c3e22582e351db9541e` for
`Makefile.in`.

The prior reviewed blob was `8e9e36b60d1fddfd457f3e73c3b1f0633391467a` for `pu_main.pas`.
