<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Planet symbols and Xplanet profiles

NavCeleste draws ten traditional astronomical symbols from original geometric
paths. The corresponding source includes the paths and a standard-library
rasterizer. It makes 20 by 20 grayscale artwork in RGB PNGs so the existing
chart compositor can still invert or blend the glyphs against the selected
background. The old bitmap sources leave both the installer and corresponding
source.

Three short Xplanet profiles preserve the application's chart, planet details,
and through-Earth planet detail views. The chart suppresses body labels and
reduces the Sun. Both details views allow labels. The through-Earth profile
reduces the Earth to keep the target visible. The profiles use the renderer's
defaults for other visual settings. The application still loads the same
reviewed planet texture maps. [Xplanet configuration reference](https://xplanet.sourceforge.net/FAQ.php)

Regenerate both the PNGs and configuration files from the repository root
with `python -m tools.data_pipeline.planet_display`. All generated files use
GPL-3.0-or-later.
