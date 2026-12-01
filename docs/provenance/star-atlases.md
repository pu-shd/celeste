<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Procedural star atlases

The eight legacy star sprites and the default-theme fallback lacked an
established artwork grant. One of those original bitmaps was also embedded in
the chart's Lazarus form. NavCeleste now generates all nine on-disk BMPs and
the embedded fallback from `tools/data_pipeline/star_atlases.py`.

The generator uses original colour palettes and radial profiles. The compact
star mode has an antialiased edge and the photographic mode has a smoothly
fading halo. Each has grayscale, colour, saturated and pastel palettes. The
renderer still receives its 209 × 133 atlas with seven spectral rows, eleven
size columns, and a black background for transparency. User-supplied star
shapes can still be selected. The new images and their preferred generation
source are distributed under GPL-3.0-or-later.

Run `uv run --frozen python -m tools.data_pipeline.star_atlases` from the
checkout to regenerate the files. The Python checks compare the generated
bytes with every shipped BMP and the Lazarus form, and verify the image
geometry and ordering. The old and new data hashes are in the rights ledger.
