<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Reviewed constellation figures and borders

The two historic figure filenames now use the same reviewed set of figures
by Marc van der Sluys. He publishes the line data under CC BY 4.0. The
converter keeps 716 segments whose endpoints resolve through the existing
free star catalog's approved cross-identifications. The set uses 672
distinct star numbers and covers all 88 constellations. The chart still
looks up each endpoint with proper motion. Existing custom figure files
still use the same input format. [Source, attribution and license](https://github.com/MarcvdSluys/ConstellationLines/tree/158ea7c588dd78a295dc977326e72ad29004d8eb)

The boundary overlay uses Olaf Frohn and Diego Hernangómez's BSD-licensed
J2000 representation of the IAU borders. Their original data credit Eugène
Delporte's IAU standard and the Davenhall and Leggett compilation, CDS
VizieR VI/49. The converter changes longitude to hours and emits 269
polylines with 1,066 vertices. The adjacent region identifiers remain in
the published source snapshot. [Publisher's border dataset and license](https://dieghernan.github.io/celestial_data/datasets/constellations.borders/)
[VizieR catalog citation](https://cdsarc.cds.unistra.fr/viz-bin/cite/VI/49)

Both inputs are pinned in the [snapshot manifest](../../data/sources/constellations/geometry-snapshot.json).
The original conversion projects leave corresponding source. Regenerate the
three installed files with `python -m tools.data_pipeline.constellation_geometry`.
