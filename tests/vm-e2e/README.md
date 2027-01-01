<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->
# Settings end-to-end check (build VM only)

`settings-e2e.zsh` opens a test copy of the real Celeste app and checks, from
inside it:

- the Setup menu no longer shows General on macOS; its telescope page is a
  SwiftUI window with no tabs over the hidden Lazarus page, Telescope >
  Telescope Settings, so its Language, Server and empty General pages are
  gone; choosing Manual mount shows the knob settings (it is then turned
  back), the window is saved as `telescope.png` and `telescope-manual.png`,
  and Escape closes it;
- Telescope > Telescope Connection is a SwiftUI window over the hidden
  Lazarus form; choosing ASCOM Alpaca shows Discover (it is then turned
  back), Connect automatically on startup is unavailable since no telescope
  has connected, the window is saved as `telescope-connection.png` and
  `telescope-connection-alpaca.png`, and back on INDI the layout fills the
  window at its own height (`telescope-connection-indi.png`);
- Settings has the General, Appearance, Data, Network, Sharing, Updates and
  Advanced panes, the language menu, the Network pane's mirror, and the
  Sharing pane's server and SAMP's nine choices; General's Connect
  telescope automatically on startup is unavailable while no telescope has
  connected;
- View > TCP/IP Server (Server information elsewhere) is unavailable while
  the server is off in Settings > Sharing; turned on there, it opens the
  server's own window, titled TCP/IP Server and with no Close button, which
  lists no programs (`tcp-server.png`), and the server is turned off again;
- with no telescope connected and no INDI server running, the Telescope menu
  shows one Slew item, no Abort Slew, and Sync, Track telescope and INDI
  Control panel unavailable;
- the Window menu has no lock item, and Lock chart position follows Position
  in the View menu;
- the View menu has no Trajectories, Change mouse mode or Distance
  measurement item and no doubled separator, and View > Tool Bar has no Edit
  tool bar (View > Customize edits the bars);
- View > Clock opens the clock without LCL's "Can not focus" error while the
  charts are in window tabs, as a standard window showing the SwiftUI clock
  rather than a tool window (`clock.png`); View > Tool box has no All
  configuration options, and Data's Update Jupiter GRS Longitude has no colon;
- Calendar, Mosaic and Object List have no Close button, Mosaic has no Clear
  and keeps Load and Save, and Pole precession's button reads Draw;
- Set FOV and Position have no OK, Apply or Cancel, and moving Set FOV's
  slider changes the chart's field of view without another click;
- a Simbad & Vizier mirror chosen in Settings is kept after a restart;
- turning "Adjust the window size to the screen DPI" on or off and choosing
  Restart quits Celeste and opens it again from the same path, with the new
  choice.
- the main bar is a native window toolbar with the default items, and clicking
  its finder rectangle button turns the rectangle on and off;
- File > Print opens the macOS print panel as a sheet on the chart window,
  with a Celeste section and a preview Celeste draws, and Cancel closes it;
  the chart written to a PDF (kept as `print.pdf`) has the chart on it; File >
  Print Preview and File > Printer setup are hidden, with no Page Setup;
- Edit > Advanced search opens a floating Find panel instead of a modal
  window; Jupiter, chosen in the planets' filtered list, is found with the
  panel left open; Object Info opens Object Details, with Center on Object and
  View Neighbor and no Close button, and is unavailable with no number typed;
  a catalog number that does not exist is said in the panel, with no alert;
  the panel closes;
- Data > Manage Object Catalog (no longer Install object catalog) opens a
  SwiftUI window with a sidebar of the seven kinds and no Close or Open
  Catalog Setup button (`manage-catalogs.png`); SH 2 is installed with its
  row's Install button and its files appear, then Remove… asks in a sheet "Remove
  “SH 2”?" and, confirmed, its files go (`manage-catalogs-dso.png`,
  `manage-catalogs-installed.png`);
- Data > Update Delta T, Update Jupiter GRS Longitude and Update Artificial
  Satellites each show one "Updating …" window, open neither Solar System nor
  the Calendar, and end with an alert that says what was updated (the
  diagnostics log says so too); Stop on Update Asteroids closes its window
  with no alert and logs that the user stopped it. These need the network.
  www.ap-i.net's host can answer any client with a browser security check (a
  captcha page); when it does, the Delta T and Great Red Spot checks are
  reported as skipped, and the summary counts them. Don't loop this run
  against it;
- A local server (127.0.0.1:8765) sends a security check page as the first
  Data > Update Artificial Satellites source: within 12 s, with no retry, an
  alert says the server is asking for a browser security check and offers
  Open in Browser, Choose File… and Cancel, with steps naming `check.txt`;
  Cancel closes the window with no failure alert and logs both. The driver
  then serves a real TLE as `check.txt`, so the satellite update after it
  finishes;
- Data > Update Comets gets the same page from the local server and falls
  back to the NASA/JPL Small-Body Database: no browser alert, no failure,
  and a done alert that names NASA/JPL (needs the network);
- Data > Update Spacecraft downloads the Horizons tables; Chart > Show
  objects > Show spacecraft turns the layer off and on; Data > Add from JPL
  Horizons, an ordinary window with no Done button, finds Eros, and Add
  downloads its table at once with the window left open; Remove deletes the
  file at once, and the close button closes the window (needs the network);
- The menu bar reads File, Edit, View, Chart, Telescope, Data, Window, Help.
  The Data menu (upstream's Update) lists Update All (Shift-Command-U), the
  solar system refreshes, the time refreshes, Add from JPL Horizons and
  Manage Object Catalog, then Data Status, in groups; there is no Update
  menu. Data Status, an ordinary window with no Done button that the close
  button closes, lists eight rows, with Update and Open Source unavailable
  until a row is selected; a click on the Data header sorts the rows by name
  with an arrow, and a second reverses them; data-sources.ini holds the sources the updates
  above recorded (`data-status.png`); Update on Artificial Satellites runs
  with the window left open, and after its alert the close button closes
  it. Update All shows one "Updating All
  Data" window; Stop ends it with a single "Update All was stopped" alert
  and no other;
- Help > Copy Diagnostic Report puts a report on the clipboard and says so;
  the report gives the Celeste and macOS versions and the always-on log,
  which records each launch, and shows the home folder only as `~`;
- Object Details has its buttons in a bar along the bottom, and View Neighbor
  opens Neighbor Information without a Close button;
- Edit > Find has Command-F and puts the cursor in the chart window's search
  field; Edit > Advanced search has Shift-Command-F;
- View > Solar System Information has a sidebar beside the picture with a
  13-view list and the time bar's buttons; choosing Jupiter keeps it chosen,
  and Play reads Pause while time plays and Play again once stopped (kept as
  `planet-info.png`, `planet-info-jupiter.png` and `planet-info-playing.png`);
- View > Customize > Toolbar opens the native sheet with the Toolbar Editor's
  items and the macOS default bar (without new, open, save, print, Cascade,
  Tile Vertically, Redo, advanced search and Now, and with a space before the
  search field) as the default set; a mouse click on Done closes it; an item
  removed from the toolbar stays removed after the restart;
- View > Customize > Extra Tools opens the Extra Tools sheet with the editor's
  items; an item added to the left bar is kept after the restart;
- View > Full screen, Edit > Edit label, Setup > Toolbar editor, Setup >
  Reset language, Setup > Save configuration now, Setup > All configuration
  options and Setup > Reset chart and options are hidden, and so is View >
  Toolbar > Main menu, which would empty the Mac menu bar;
- the Setup menu is folded into Chart: Chart ends with a separator and Date,
  Time, & Calendar, Observatory, Chart Features, Catalog, Solar System,
  Display and Pictures (Update is hidden: Settings > Data holds it), Setup is
  hidden, and View > Tool box ends with
  a separator and Manage tool box script; Calendar is hidden, as its one
  setting is in Date, Time, & Calendar;
- Chart > Display and Chart > Date, Time, & Calendar show no OK, Apply or
  Cancel; turning Show coordinates grid off redraws the chart while the
  window is open, and turning it back on redraws it again; the close button
  closes Display and Escape closes Date, Time, & Calendar;
- Chart > Date, Time, & Calendar is a SwiftUI form in four tabs over the
  hidden Lazarus page; with Use system time turned off its 0h button redraws
  the chart while the window is open, the Calendar tab shows the calendar's
  graph height (saved as `datetime-calendar.png`), and Escape closes the
  window;
- View > Tool box > Manage tool box script has no Close button, and Escape closes it;
- Chart > Observatory is a SwiftUI form in two tabs over the hidden Lazarus
  page; choosing the other hemisphere redraws the chart while the window is
  open (it is then turned back), and Escape closes the window;
- Chart > Chart Features (Setup > Chart, coordinates elsewhere) is a SwiftUI
  window in six tabs over the hidden Lazarus page; Show the compass rose
  redraws the chart while the window is open (it is then turned back), each tab is saved as
  `chart-1.png` to `chart-6.png`, and Escape closes the window;
- Chart > Catalog is a SwiftUI window in three tabs (Catalog, VO Catalog,
  User defined objects) over the hidden Lazarus page; on the Stars list,
  turning Gaia - Hipparcos off redraws the chart while the window is open (it
  is then turned back on), the tabs are saved as `catalog-*.png`, and Escape
  closes the window;
- Chart > Display is a SwiftUI window with a sidebar of its ten sections
  over the hidden Lazarus page; each section is saved as `display-*.png` and
  must fit beside the sidebar without pushing it off the window, and
  Show coordinates grid, in the Grids section, redraws the chart;
- Chart > Solar System is a SwiftUI window in five tabs (Solar System,
  Planet, Comet, Asteroid, SPICE ephemeris) over the hidden Lazarus page;
  turning off Show Planet on the Chart redraws the chart while the window is
  open (it is then turned back on), the Asteroid tab's segmented control
  turns the page's own tabs (Prepare Monthly Data shows Compute), the tabs
  are saved as `solsys-*.png`, and Escape closes the window;
- Chart > Pictures is a SwiftUI window in four tabs (DSO Catalog pictures,
  Background, DSS RealSky, Image archive) over the hidden Lazarus page; the
  archive tab lists the page's ten folder rows, and its Adjust the visualisation scale button turns the
  window to Background; the tabs are saved as `pictures-*.png`, and Escape
  closes the window;
- Chart > Update is hidden; Settings > Data shows its page in three tabs
  (Orbital elements, Artificial satellites, Online DSS) with Confirm before
  downloading. Each list is a table: + adds a comet URL, edited in place;
  the Default preset then asks before removing it (`data-replace.png`), and
  Cancel keeps it; − removes it again. The First 5000 + NEO + TNO preset
  fills the asteroid list with four URLs, which phase 2 finds kept and turns
  back to the default; the tabs are saved as `data-*.png`. Settings > Network shows the mirror and the
  proxy, whose server fields and password show only with Use HTTP Proxy on
  (it is then turned off, `network-proxy.png`, `network.png`), and no
  switches of the server or SAMP. Settings > Sharing shows the server and
  SAMP, whose Keep tables is turned on and found kept in phase 2
  (`sharing.png`); Telescope > SAMP Settings opens Settings at Sharing;
- Settings > Appearance holds Chart > Display's app-wide choices: night
  vision's colour (Red or Orange), with no icon theme, and switches for the
  menu bar icon, the chart's position in the title bar and text-only object
  details; text-only is turned on and found kept in phase 2
  (`appearance.png`). The menu bar icon, turned on, opens a panel with the
  chart's details, the field of view among them (`menu-bar-panel.png`), and
  is shown again after the restart;
- Settings > Advanced holds the picture archive and movie recording that
  Chart > Pictures and Chart > Date, Time, & Calendar held: the recording
  size menu has six sizes, the archive has its two switches, and the pane
  is saved as `advanced.png`;
- Settings > General has Prompt for save on chart close, on by default;
- Command-W with Settings in front closes Settings and leaves every chart;
  with a chart in front it asks to save that chart: Cancel keeps it and
  Don't Save closes it. The driver opens a second chart first, because
  Celeste never closes its last chart.

Run it only in the disposable build VM, never on a workstation. It loads
`settings-driver.m`, built at run time, into the app with
`DYLD_INSERT_LIBRARIES`. The driver works the app's own menus and controls
in-process. It sends nothing through the window server and captures no
screen, so the VM needs no Accessibility or Screen Recording permission.

## Run

1. Build Celeste in the VM and put the binary in an ad-hoc signed test bundle
   whose name has a space, such as `Celeste Test.app`. The restart once failed
   on such paths.
2. Copy this folder to the VM and start the check detached:

   ```zsh
   CELESTE_SOURCE=~/build/sf/src nohup /bin/zsh tests/vm-e2e/settings-e2e.zsh \
     ~/e2e/run ~/e2e/app/"Celeste Test.app" > ~/e2e/harness.log 2>&1 < /dev/null &
   ```

   `CELESTE_SOURCE` is the source tree; the check reads the config version from
   it, so the test profile skips first-time setup and release notes.
3. Poll for `~/e2e/run/done` with short SSH calls. Then read
   `~/e2e/run/summary`, `report.tsv` (one check per line) and `driver.log`.

The run is bounded by `CELESTE_E2E_BUDGET` seconds (600 by default). It uses a
fresh profile under the work folder, with a made-up observing location.

## Pitfalls

- Start the app directly, not through `nohup`, `timeout` or another system
  binary. dyld drops `DYLD_*` variables when it starts a protected binary, so
  the app would run without the driver.
- Celeste is never the active app in the VM: loginwindow stays in front, so
  AppKit reports no key window and activation requests are refused. For the
  Command-W check the driver makes `-[NSApplication keyWindow]` report the
  window it puts in front; the key itself still goes through
  `-[NSApplication sendEvent:]` and the main menu.
- SwiftUI builds its accessibility tree only for an assistive app, so the
  driver finds the controls by their AppKit views. A SwiftUI `Toggle` reacts
  only to a click sent through its window; `performClick:` changes the
  checkbox but not the setting.
