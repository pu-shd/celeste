<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
<!-- Modified by catoastro contributors, 2026. -->
# Breeze-derived theme sources

Mattia Verga's SkyChart theme uses original artwork and icons from KDE Breeze.
`COPYING` identifies the Breeze-derived assets. The two license files contain
the original terms and author credits.

Regenerate the index from the repository root with
`uv run --frozen python -m tools.data_pipeline.theme_icon_index`. Then run
`python3 generateIcons.py` from this directory with Inkscape on `PATH`.
The generator writes the rendered icons under `icons/`.
