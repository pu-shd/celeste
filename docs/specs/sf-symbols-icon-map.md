<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 Celeste contributors -->

# SF Symbols map for toolbar and menu icons

This table proposes an SF Symbol for each of the 136 theme icons in
`tools/data/Themes/default`. The goal is a macOS toolbar and menu bar that follow
Apple's design language. The index matches the file name (`i<index>.png`) and
`tools/data/Themes/src/corrispondenze.txt`. `Tf_main.LoadTheme` in
`skychart/pu_main.pas` loads the icons by index.

The Tooltip / menu text column is the English text Celeste shows for each control
that uses the icon. `tools/icons/icon_hints.py` reads it from `skychart/pu_main.lfm`,
`skychart/fu_chart.lfm`, the code in `skychart/pu_main.pas`, and the resource strings
in `skychart/u_translation.pas`. Text set in code replaces text stored in a form.
Refresh the column after a source change:

```sh
.venv/bin/python -m tools.icons.icon_map --write
```

The test suite fails if the column is out of date. The other columns are written by hand.

## Summary

| Fit | Count | Meaning |
|---|---:|---|
| Exact | 52 | The symbol shows the same thing as the current icon. |
| Close | 51 | The symbol works, but it changes the picture or loses detail. |
| Custom | 30 | No suitable symbol exists. Celeste draws a symbol traced from the SVG source. |
| Not needed | 3 | Toolbar spacers (100, 101) and an icon no control uses (34). |

## Checks

- Every proposed name was checked against `name_availability.plist` in CoreGlyphs on macOS 27.2.
- No proposed symbol is on Apple's restricted list (`symbol_restrictions.strings`).
- The newest proposed symbol needs macOS 13. Celeste supports macOS 11 (`-mmacosx-version-min=11.0`).
  Use the symbols on macOS 13 and later, and keep the current PNG set on macOS 11 and 12,
  so a toolbar never mixes the two styles.
- Render the symbols at runtime. Apple's licence does not allow shipping rendered symbol images,
  so the PNG theme stays for Linux, Windows and older macOS.
- Night vision: draw the same symbol in red instead of loading a second image set.
- On/off pairs (15/16, 17/18, 92/93) use one symbol each and show the state on the button.
- Some icons serve two commands: 11 (Exit, Close chart), 62 (Show planets, Solar System
  settings), 69 (Show mark, Pole precession), 77 (pictures and DSS image), 111 (Telescope
  settings, INDI control panel) and 115 (All configuration options, Calendar settings).

## Runtime

On macOS 13 and later, Celeste draws the Exact and Close symbols and the traced
Custom symbols at run time:

- `skychart/macos/SymbolMap.swift` lists them. `tools/icons/icon_map.py --write`
  generates it from this table, and the test suite fails if it is out of date.
- `skychart/macos/CustomSymbols.swift` holds the traced Custom symbols. See
  [Custom symbols](#custom-symbols).
- `skychart/macos/Symbols.swift` (`CDCSymbolImages`) draws one symbol as a PNG,
  dark for the daylight lists, light for the night lists, and red for off-state icons.
  It draws a Custom symbol's light grey layer at half opacity and keeps its accent
  layers in their system colours.
- `skychart/cu_sf_symbols.pas` replaces those icons in each theme image list at 1x and
  2x, so toolbars stay sharp on Retina screens. `Tf_main.SetTheme` calls it on Cocoa
  after the PNG theme is in place.
- Toolbar buttons (`TCelesteToolButton` in `skychart/cu_toolbar.pas`) draw their states
  as toolbar toggles in Xcode and Finder. The faded opacity and the hover and inactive
  fills were measured from a SwiftUI reference toolbar on macOS 27. SwiftUI's
  accent-filled capsule was too strong in a row of toggles, so an on button uses the
  accent colour on its symbol instead:

  | State | Key window | Other windows |
  |---|---|---|
  | Off | Symbol | Symbol at 30% opacity |
  | On | Accent-colour symbol on a light grey capsule | Symbol at 30% on a light grey capsule |
  | Disabled | Symbol at 30% opacity | Symbol at 30% opacity |
  | Disabled and on | Symbol at 30% on a faint grey capsule | Symbol at 30% on a faint grey capsule |
  | Pointer over / pressed | Faint grey capsule | No change |

  `cu_sf_symbols.pas` builds the accent and faded image lists on first use.
  `Symbols.swift` takes the accent colour and the capsule fills from AppKit, so they
  follow the light or dark appearance. A change of accent colour shows after a
  restart.

Every other icon keeps its PNG. Linux, Windows and macOS 11 and 12 use the PNG theme
unchanged, and so do native tools that do not link the Swift object.

## Custom symbols

`tools/icons/trace_symbols.py` traces a symbol for each Custom row. It renders the
22 px daylight SVG from `tools/data/Themes/src` with AppKit at 704 px and splits it
into layers:

- dark grey artwork (primary);
- light grey or translucent fills (secondary), such as the bands of Jupiter in 127;
- one layer for each accent colour, named after the nearest system colour.

White parts stay open. potrace traces each layer. The tracer writes an SF Symbols
template for each icon to `skychart/macos/Symbols.xcassets`, named after the theme
icon (`telescope-move` becomes `celeste.telescope.move`). Each template carries the
licence and copyright of its source SVG from `.reuse/dep5`. You can open the
templates in the SF Symbols app.

The build machines have the Command Line Tools but not Xcode's `actool`, so they cannot
compile the asset catalog. The tracer therefore also writes the template paths to
`skychart/macos/CustomSymbols.swift`, and Celeste draws them itself. A traced symbol
fills the icon box as its source does, so icons the theme draws smaller stay smaller.

Rendering needs AppKit, so run the tracer on macOS after you change a Custom row or its
SVG source:

```sh
.venv/bin/python -m tools.icons.trace_symbols --write
.venv/bin/python -m tools.icons.trace_symbols --sheet build/icon-review/traced-symbols.png
```

The sheet shows each current icon next to its traced symbol. `scripts/test.sh --local`
runs `--check` on macOS, which fails if the catalog or the Swift file is out of date.
The compliance tests check on every system that the Swift file matches the catalog.

## Review sheets

![Current icons with their index](sf-symbols-icon-contact-sheet.png)

The contact sheet above shows the current daylight icons at 32 px with their index.
`tools/icons/review_sheets.py` builds it, and on macOS it also builds a comparison sheet.
That sheet shows each current icon next to its proposed symbol, with the fit and the tooltip.

```sh
.venv/bin/python -m tools.icons.review_sheets --out build/icon-review
```

Do not commit the comparison sheet. It contains rendered SF Symbols, which Apple's licence
does not allow us to redistribute. The script renders them on the local Mac with
`tools/icons/render_symbols.swift`.

## Table

| # | Theme name | Purpose | Tooltip / menu text | SF Symbol | Min macOS | Fit | Note |
|---:|---|---|---|---|---|---|---|
| 0 | `document-new` | New chart | New / Create a new chart / New chart | `doc.badge.plus` | 11.0 | Exact |  |
| 1 | `document-open` | Open | Open / Open a chart | `folder` | 10.15 | Exact |  |
| 2 | `document-save-as` | Save as | Save the current chart / Save as... | `square.and.arrow.down.on.square` | 10.15 | Close |  |
| 3 | `document-print` | Print | Print the chart / Print… | `printer` | 10.15 | Exact |  |
| 4 | `window-list` | Cascade windows | Cascade | `rectangle.stack` | 10.15 | Close |  |
| 5 | `window-split-top-bottom` | Tile top/bottom | Tile horizontally | `rectangle.split.1x2` | 11.0 | Exact |  |
| 6 | `view-zoom-in` | Zoom in | Zoom In / Zoom + / Zoom + Centre | `plus.magnifyingglass` | 10.15 | Exact |  |
| 7 | `view-zoom-out` | Zoom out | Zoom Out / Zoom - / Zoom - Centre | `minus.magnifyingglass` | 10.15 | Exact |  |
| 8 | `view-FOV` | Field of view | Set FOV | `viewfinder` | 10.15 | Close |  |
| 9 | `document-print-preview` | Print preview | Print Preview | `doc.text.magnifyingglass` | 10.15 | Exact |  |
| 10 | `configure` | Settings | Configure the program | `gearshape` | 11.0 | Exact |  |
| 11 | `application-exit` | Quit; also the Close chart menu item | Exit / Close chart | `power` | 10.15 | Close | Shared by Quit and Close chart. macOS menus usually show no icon for Quit. |
| 12 | `help` | Help | Help contents | `questionmark.circle` | 10.15 | Exact | Current icon shows an i; macOS Help uses a question mark. |
| 13 | `document-close` | Close chart | Close Chart | `xmark.square` | 10.15 | Close |  |
| 14 | `window-split-left-right` | Tile left/right | Tile Vertically | `rectangle.split.2x1` | 11.0 | Exact |  |
| 15 | `chart-flip-horizontal` | Flip horizontal | Mirror Horizontally | `arrow.left.and.right.righttriangle.left.righttriangle.right` | 11.0 | Exact |  |
| 16 | `chart-flip-horizontal-off` | Flip horizontal (off) | Mirror Horizontally | `arrow.left.and.right.righttriangle.left.righttriangle.right` | 11.0 | Close | Same symbol as 15; the button's off state replaces the red icon. |
| 17 | `chart-flip-vertical` | Flip vertical | Mirror Vertically | `arrow.up.and.down.righttriangle.up.righttriangle.down` | 11.0 | Exact |  |
| 18 | `chart-flip-vertical-off` | Flip vertical (off) | Mirror Vertically | `arrow.up.and.down.righttriangle.up.righttriangle.down` | 11.0 | Close | Same symbol as 17; the button's off state replaces the red icon. |
| 19 | `edit-undo` | Undo | Undo Last Change / Undo | `arrow.uturn.backward` | 11.0 | Exact |  |
| 20 | `edit-redo` | Redo | Redo Last Change / Redo | `arrow.uturn.forward` | 11.0 | Exact |  |
| 21 | `chart-rotate-right` | Rotate right | Rotate Right | `rotate.right` | 10.15 | Exact |  |
| 22 | `chart-rotate-left` | Rotate left | Rotate Left | `rotate.left` | 10.15 | Exact |  |
| 23 | `show-custom-objects` | User-defined deep-sky objects | — | `square.on.circle` | 10.15 | Close | No tooltip. Toggles the user's own deep-sky catalog. |
| 24 | `show-eq-grid` | Equatorial grid | Add Equatorial Grid | `globe` | 10.15 | Close |  |
| 25 | `show-grid` | Grid | Show Coordinate Grid / Show coordinates grid | `grid` | 10.15 | Exact |  |
| 26 | `view-varobs` | Variable stars | Variable stars… | `waveform.path` | 10.15 | Close |  |
| 27 | `view-trajectories-simulation` | Trajectories | Trajectories simulation | `point.topleft.down.curvedto.point.bottomright.up` | 11.0 | Close | Renamed in later releases; the old name still resolves. |
| 28 | `view-connect-SAMP` | SAMP connect | Connect to SAMP hub | `antenna.radiowaves.left.and.right` | 10.15 | Close |  |
| 29 | `view-disconnect-SAMP` | SAMP disconnect | Disconnect from SAMP | `antenna.radiowaves.left.and.right.slash` | 12.0 | Close |  |
| 30 | `view-SAMP-status` | SAMP status | SAMP status | `antenna.radiowaves.left.and.right.circle` | 12.0 | Close |  |
| 31 | `view-SAMP-setup` | SAMP setup | SAMP setup | — | — | Custom |  |
| 32 | `FOV-bar` | FOV toolbar | FOV bar | — | — | Custom |  |
| 33 | `view-observer-tools` | Tool box menu | Tool box | `wrench.and.screwdriver` | 11.0 | Exact |  |
| 34 | `chart-style` | Not used by any control | — | — | — | Not needed | No form or code refers to this index. |
| 35 | `sky-color` | Sky colour | Sky Background Color / Sky background colour | `paintpalette` | 11.0 | Close |  |
| 36 | `document-save-image` | Save image | Save image... | `square.and.arrow.down` | 10.15 | Close |  |
| 37 | `go-east` | Look east | East | `e.circle` | 10.15 | Close | Letter in a circle; 38–41 follow the same pattern. |
| 38 | `go-north` | Look north | North | `n.circle` | 10.15 | Close |  |
| 39 | `go-south` | Look south | South | `s.circle` | 10.15 | Close |  |
| 40 | `go-west` | Look west | West | `w.circle` | 10.15 | Close |  |
| 41 | `go-zenith` | Look at zenith | Zenith | `z.circle` | 10.15 | Close |  |
| 42 | `chart-FOV-allsky` | All-sky view | Show All Sky | `circle.dotted` | 12.0 | Close |  |
| 43 | `animation-step-back` | Step back | Decrement Time | `backward.frame` | 11.0 | Exact |  |
| 44 | `animation-step-forward` | Step forward | Increment Time | `forward.frame` | 11.0 | Exact |  |
| 45 | `set-date-time` | Set date and time | Set date and time / Date / time… | `calendar.badge.clock` | 11.0 | Exact |  |
| 46 | `view-object-list` | Object list | Object List | `list.bullet` | 10.15 | Exact |  |
| 47 | `document-print-settings` | Print settings | Printer setup | `doc.badge.gearshape` | 11.0 | Close |  |
| 48 | `telescope-connect-off` | Telescope disconnected | Connect telescope | — | — | Custom |  |
| 49 | `telescope-connect-on` | Telescope connected | Connect telescope | — | — | Custom |  |
| 50 | `telescope-move` | Slew telescope | Slew | — | — | Custom |  |
| 51 | `telescope-synch` | Sync telescope | Sync | — | — | Custom |  |
| 52 | `show-stars-more` | More stars | More stars | — | — | Custom |  |
| 53 | `show-stars-less` | Fewer stars | Less stars | — | — | Custom |  |
| 54 | `show-dso-more` | More deep-sky objects | More deep sky | — | — | Custom |  |
| 55 | `show-dso-less` | Fewer deep-sky objects | Less deep sky | — | — | Custom |  |
| 56 | `show-stars` | Stars | Show Stars | `star` | 10.15 | Exact |  |
| 57 | `show-dso` | Deep-sky objects | Show Nebulae / Show deep sky objects | `hurricane` | 10.15 | Close | A spiral that reads as a galaxy. |
| 58 | `show-images` | Images | Pictures / Show Pictures | `photo` | 10.15 | Exact |  |
| 59 | `show-dso-lines` | Deep-sky outlines | Show Lines / Show nebulae outlines | — | — | Custom |  |
| 60 | `show-asteroids` | Asteroids | Show Asteroids | `sparkles` | 10.15 | Close |  |
| 61 | `show-comets` | Comets | Show Comets | — | — | Custom |  |
| 62 | `show-planets` | Planets | Solar System / Show Planets | `smallcircle.filled.circle` | 12.0 | Close | Also used for Solar System settings. |
| 63 | `show-milkyway` | Milky Way | Show Milky Way | — | — | Custom |  |
| 64 | `show-labels` | Labels | Show Labels | `tag` | 10.15 | Close |  |
| 65 | `show-constellation-lines` | Constellation lines | Show Constellation Line / Show constellation lines | `point.3.connected.trianglepath.dotted` | 12.0 | Close |  |
| 66 | `show-constellations-boundaries` | Constellation boundaries | Show Constellation Limit / Show constellation limits | — | — | Custom |  |
| 67 | `show-galactic-equator` | Galactic equator | Show Galactic Equator | — | — | Custom |  |
| 68 | `show-ecliptic` | Ecliptic | Show Ecliptic | — | — | Custom |  |
| 69 | `show-fields` | Field circles | Pole precession / Show Mark | `scope` | 10.15 | Close | Also used for Pole precession. |
| 70 | `show-below-horizon` | Below horizon | Show Object below the horizon / Show objects below the horizon | `circle.bottomhalf.filled` | 12.0 | Exact |  |
| 71 | `chart-eq-coords` | Equatorial coordinates | Equatorial Coordinate / Equatorial coordinates | — | — | Custom |  |
| 72 | `chart-az-coords` | Alt-az coordinates | Alt-Az Coordinate / Alt-Az coordinates | — | — | Custom |  |
| 73 | `chart-ec-coords` | Ecliptic coordinates | Ecliptic Coordinate / Ecliptic coordinates | — | — | Custom |  |
| 74 | `chart-gl-coords` | Galactic coordinates | Galactic Coordinate / Galactic coordinates | — | — | Custom |  |
| 75 | `view-calendar` | Calendar | Ephemeris Calendar / Calendar… | `calendar` | 10.15 | Exact |  |
| 76 | `edit-find` | Find | Search / Advanced search… | `magnifyingglass` | 10.15 | Exact |  |
| 77 | `show-fits-image` | FITS image | Change pictures display / Show the images on the map / Show/hide DSS image | `camera` | 10.15 | Close |  |
| 78 | `view-position` | Position | Position… | `mappin.and.ellipse` | 10.15 | Exact |  |
| 79 | `window-link` | Link windows | Link All Chart / Link all charts | `link` | 10.15 | Exact |  |
| 80 | `anchor` | Lock the chart on an object | Unlock chart / Lock on <object> / No object to lock on | `target` | 11.0 | Close | Tooltip: Lock on <object> / Unlock chart. The current anchor picture does not match the action. |
| 81 | `get-dss-images` | Get DSS images | Get DSS Image / Get the DSS image… | `photo.on.rectangle` | 10.15 | Close | No download badge before macOS 14. |
| 82 | `night-vision` | Night vision | Night vision | `moon.fill` | 10.15 | Close | Current icon is a red bulb; a moon is the usual macOS night cue. |
| 83 | `edit-label` | Edit label | Edit Labels | `character.cursor.ibeam` | 11.3 | Exact |  |
| 84 | `animation-now` | Now | Now | `clock.arrow.circlepath` | 11.0 | Close |  |
| 85 | `set-observer` | Observer location | Set observatory location / Observatory… | `globe.europe.africa` | 12.0 | Exact |  |
| 86 | `show-fits-image-flashing` | Blink FITS image | Blinking Picture | `rectangle.on.rectangle.angled` | 10.15 | Close |  |
| 87 | `window-maximize` | Maximize chart window | Maximize | `macwindow` | 10.15 | Close | Pairs with 122. 106 already uses the expand arrows for full screen. |
| 88 | `animation-forward` | Play forward | Animation forward | `play` | 10.15 | Exact |  |
| 89 | `show-virtual-observatory` | Virtual Observatory | Show Virtual Observatory data | — | — | Custom |  |
| 90 | `view-ruler` | Ruler | Distance measurement | `ruler` | 11.0 | Exact |  |
| 91 | `compass` | Show compass rose | Show the compass rose | `location.north.circle` | 12.0 | Exact |  |
| 92 | `chart-rotate-180` | Rotate 180° | Rotate by 180 degrees | `arrow.triangle.2.circlepath` | 11.0 | Close |  |
| 93 | `chart-rotate-180-off` | Rotate 180° (off) | Rotate by 180 degrees | `arrow.triangle.2.circlepath` | 11.0 | Close | Same symbol as 92; the button's off state replaces the red icon. |
| 94 | `view-solar-system-info` | Solar system | Solar System Information | `sun.max` | 10.15 | Close |  |
| 95 | `telescope-stop-move` | Stop telescope | Abort Slew | — | — | Custom |  |
| 96 | `mouse-zoom` | Mouse zoom | Change mouse mode | `arrow.up.left.and.down.right.magnifyingglass` | 11.0 | Close |  |
| 97 | `mouse-move` | Mouse move | Change mouse mode | `arrow.up.and.down.and.arrow.left.and.right` | 11.0 | Exact |  |
| 98 | `view-observing-list` | Observing list | Observing list… | `list.bullet.clipboard` | 13.0 | Exact |  |
| 99 | `stars-nebulae-limits` | Magnitude limits | Star and nebula limit | — | — | Custom |  |
| 100 | `divider` | Toolbar divider | — | — | — | Not needed | Toolbar spacer; keep the current image or draw a native separator. |
| 101 | `separator` | Toolbar separator | — | — | — | Not needed | Toolbar spacer; keep the current image or draw a native separator. |
| 102 | `search-box` | Search box | Search box | `character.textbox` | 11.3 | Exact |  |
| 103 | `animation-edit-time-increment` | Time step | Edit time increment | `plusminus.circle` | 10.15 | Close |  |
| 104 | `animation-edit-time-units` | Time units | Select time units | `timer` | 10.15 | Close |  |
| 105 | `edit-copy` | Copy | Copy | `doc.on.doc` | 10.15 | Exact |  |
| 106 | `view-fullscreen` | Full screen | Full screen | `arrow.up.left.and.arrow.down.right` | 10.15 | Exact |  |
| 107 | `view-server-info` | Server info | Server information | `server.rack` | 11.0 | Close |  |
| 108 | `view-clock` | Clock | Clock | `stopwatch` | 10.15 | Exact |  |
| 109 | `view-image-list` | Image list | Image list | `photo.stack` | 13.0 | Exact |  |
| 110 | `telescope-follow` | Follow with telescope | Track telescope | — | — | Custom |  |
| 111 | `telescope-control-panel` | Telescope panel | Telescope settings / INDI Control panel | — | — | Custom |  |
| 112 | `show-chart-info` | Chart info | Chart information | `info.circle` | 10.15 | Exact |  |
| 113 | `show-chart-legend` | Legend | Chart legend | `list.bullet.rectangle` | 11.0 | Close |  |
| 114 | `chart-rotate-reset` | Reset rotation | Reset rotation | `arrow.counterclockwise` | 10.15 | Close |  |
| 115 | `configure-all` | All settings | All configuration options / Calendar | `slider.horizontal.3` | 10.15 | Exact | Also used for Calendar settings. |
| 116 | `configure-save` | Save settings | Save configuration now | `tray.and.arrow.down` | 10.15 | Close |  |
| 117 | `chart-style-line` | Star drawing mode: line | Change Drawing Mode | `pencil.line` | 13.0 | Close | One button cycles through 117–119 (tooltip: Change drawing mode). |
| 118 | `chart-style-photo` | Star drawing mode: photo | Change Drawing Mode | `photo.artframe` | 12.0 | Close | One button cycles through 117–119 (tooltip: Change drawing mode). |
| 119 | `chart-style-parametric` | Star drawing mode: parametric | Change Drawing Mode | `chart.xyaxis.line` | 12.0 | Close | One button cycles through 117–119 (tooltip: Change drawing mode). |
| 120 | `animation-back` | Play backward | Animation backward | `backward` | 10.15 | Close |  |
| 121 | `window-close` | Close chart window | Close chart | `xmark.circle` | 10.15 | Exact |  |
| 122 | `window-list-reverse` | Restore chart window | Cascade | `arrow.down.right.and.arrow.up.left` | 10.15 | Exact | Theme name is misleading; the code uses it for the button that restores a maximized chart (tooltip: Cascade). |
| 123 | `update-comets` | Update comets | Comet elements / Update Comets | — | — | Custom |  |
| 124 | `update-asteroids` | Update asteroids | Asteroid elements / Update Asteroids | — | — | Custom |  |
| 125 | `update-artificial-satellites` | Update satellites | Artificial satellites / Update Artificial Satellites | — | — | Custom |  |
| 126 | `view-mosaic` | Mosaic | Mosaic | `square.grid.3x3` | 11.0 | Exact |  |
| 127 | `update-grs` | Update GRS longitude | Jupiter GRS longitude: / Update Jupiter GRS Longitude | — | — | Custom |  |
| 128 | `update-deltat` | Update ΔT | DeltaT recent value / Update Delta T | — | — | Custom |  |
| 129 | `set-display` | Display settings | Display | `eye` | 10.15 | Exact |  |
| 130 | `set-chart` | Chart settings | Chart, coordinates | `map` | 10.15 | Close |  |
| 131 | `set-catalog` | Catalog settings | Catalog | `book.closed` | 11.0 | Exact |  |
| 132 | `set-general` | General settings | General | `laptopcomputer` | 11.0 | Exact |  |
| 133 | `set-internet` | Internet and update settings | Update | `cloud` | 10.15 | Exact | Tooltip is Update. |
| 134 | `lock-magnitude` | Lock magnitude | Lock the magnitude filter | `lock` | 10.15 | Exact |  |
| 135 | `edit-rename` | Rename | Rename the current chart / Rename chart | `pencil` | 10.15 | Exact |  |
