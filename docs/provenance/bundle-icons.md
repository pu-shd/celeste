<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Cocoa bundle icon selection

The owner approved the three original Celeste icons in [cartes #40](https://github.com/pu-shd/celeste-archive/issues/100#issuecomment-6824128191). The packaging recipe installs AppIcon.icns and selects it through CFBundleIconFile. Preferred SVGs and their exact hashes remain in the packaging repository. Upstream artwork and resources remain unchanged in this fork.

Lazarus initializes Application.Icon from the embedded MAINICON resource. Cocoa then uses that runtime image in preference to the application bundle icon. All three Darwin launchers now clear Application.Icon immediately after initialization. Lazarus calls Cocoa with a nil image, restoring the native bundle icon. Other platforms retain their existing startup behavior. These three launchers already belong to the frozen 17-file rebrand footprint; no upstream path is added.

Tests were recorded before implementation: all three startup assertions and the mandatory native-vector assertion failed. The isolated Apple Silicon VM probe uses the real cdc.res MAINICON, proves it overrides the native default, and compares the restored TIFF bytes with the original native default. Its deliberate --without-restore run must fail specifically because the embedded icon remains set. The restored run must pass all four checks. scripts/about-credit.sh requires both results during every Cocoa build, alongside all existing About, attribution and version vectors. Linux CI runs the existing GTK vectors and validates the Darwin startup guards.

No scientific code, catalog, component license, original attribution or upstream modification notice changes. No rights exception is added. The new native probe and compliance tests carry GPL-3.0-or-later metadata.
