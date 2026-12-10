# Automated native GUI checks

With the VM backend, `scripts/test.sh --native` (candidate) and
`scripts/verify.sh` (final, clean image) need no answers from the operator.
The module `cartes.nativeui` drives the test clone's display and records
evidence for every check that was a manual question before 1.0.4.

## How it works

- `tart run --no-graphics --vnc-experimental` serves the clone's display on the
  host loopback only. `cartes.vm.wait_for_vnc` reads the address from the tart
  log and refuses any address that is not `127.0.0.1`/`localhost`. No window
  opens on the operator's screen.
- `cartes.vnc` is a small RFB client. It reads the 3200x2000 framebuffer and
  sends keys and clicks. The X11 Alt key is Command in the guest.
- `cartes.screen_ocr` reads screenshots with the host's Vision framework. The
  Swift helper is compiled once into `$CARTES_VM_ROOT/tools/screen-ocr-<hash>`
  with `xcrun swiftc`, so the host needs the Xcode Command Line Tools (already
  needed for signing).
- After the first launch, the checks quit the app and turn on its command
  server (`[main] AutostartServerOptIn=1`, loopback port 3292, inside the
  disposable guest only). Then they relaunch it and use `FIND`, `SETRA`,
  `SAVEIMG`, `IDCENTER`, `PLANETINFO`, `PDSS` and the other server commands.
  `nc` in the guest sends the commands.
- In the final test, a watcher clicks **Open** in the first-launch Gatekeeper
  dialog. The launch check records that click.
- Screenshots (half resolution) go to
  `$CARTES_SIGN_ROOT/<version>/arm64/reports/native-<candidate|final>-ui/`.
  Each check's detail in the report names the SHA-256 of the screenshots it
  used. The report schema is unchanged. Every check now has `kind: automated`.

## Checks

| Check | Evidence |
| --- | --- |
| `ui.first_run` (extra) | The first-run assistant (release notes, observatory, toolbar layout, catalog installer) completes and the chart window appears. |
| `render.default_chart` | On a fixed date (2026-03-20 21:00, default observatory), the chart has at least 150 point stars, 3 or more constellation names and 2 or more grid labels. |
| `ephemeris.planets` | `FIND 8` returns all seven planets. Mars, Jupiter and Saturn are within 0.15° of an independent Keplerian model (`nativeui.approximate_radec_of_date`). A chart centred on Jupiter shows a disk and the label "Jupiter". |
| `catalog.stars` | Zooming from 20° to 4° shows at least twice as many stars in the same area, and the info box star limit gets deeper. |
| `details.html` | The Jupiter Details pane shows data lines and no raw HTML tags. Dragging the scroll bar reaches "Rise". For M 42: select-all highlights text, the copied text pastes into Safari, and the Simbad link opens Safari. |
| `xplanet.planet_image` | The planet pictures in the app's `tmp/info.png` (Details pane thumbnail) and `tmp/info2.png` (Solar System Information) are each found on screen with a normalised cross-correlation of at least 0.8. |
| `telescope.indi_or_ascom_dialog` | `CONNECTTELESCOPE` opens the Telescope interface with its INDI/ASCOM fields, and the app keeps running. |
| `network.https_download` | A DSS request for M 42 downloads a FITS file from `https://skyview.gsfc.nasa.gov`. Its `CRVAL1/2` are within 0.5° of M 42. |
| `dss.html_dialog` | A 90° DSS request makes the server time out. The status dialog shows the HTML message as text (no raw tags), and the app keeps running. |
| `launch.varobs` | **View › Variable stars...** starts the VarObs process and its window appears. |

A failed check does not stop the others. Any failed check fails the stage, as
before.

## Manual fallback

`scripts/run.sh report …` (user backend, a real Mac session without the VM
backend) still asks the old questions (`nativetest.MANUAL_PROMPTS`). It is the
only path that is still manual. Use it only when the VM backend is not
available. `--launch-only` (old name `--automated-only`) skips the GUI checks.
It never completes a stage.

## Known result on 1.0.3

The 1.0.3 notarized DMG fails `xplanet.planet_image`. The Details pane
thumbnail scores 0.58 because of issue #47 (the thumbnail does not load). The
Solar System picture scores 1.00. The 1.0.4 fix is expected to make this
check pass.
