<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# NASA Blue Marble Earth textures (T10.2)

The previous Earth maps are replaced by independently regenerated1024x512 and
4096x2048textures from NASA's Blue Marble: Next Generation July2004 **base map**.
The base product is used rather than the topography/bathymetry composite.
This is a factual scientific globe texture, with no insignia, identifiable people,
promotional endorsement or generative image synthesis.

Credit: NASA Earth Observatory / NASA Goddard Space Flight Center, Blue Marble:
Next Generation, July2004. Resampling and packaging: catoastro contributors2026.
No NASA review, sponsorship or endorsement is implied.

Primary product page:
https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-map/

Its July5400x2700JPEG link identifies the retained original input:
https://assets.science.nasa.gov/content/dam/science/esd/eo/images/bmng/bmng-base/july/world.200407.3x5400x2700.jpg

Input1617810bytes, SHA256
`f55226d46d27e05511f2118dc6aa24f5dbf9b6b2cddc87cc6e0e7dd067c00b11`.
The original bytes and a sidecar are committed under data/sources, so regeneration
and CI need no network access. This original input is source material, not an
additional installed texture. Image geometry is5400x2700, RGB/equirectangular,
north up, longitude-180to180. No rotation or longitude shift is introduced.

Rights evidence: NASA's own imagery guidelines,
https://www.nasa.gov/nasa-brand-center/images-and-media/ , retrieved for this
review with HTML SHA256
`e5025f2a831f3d90e384111e10dafc3c7510a58cc4c12d857a7bc5ef65e1e0a2`.
The guidelines describe NASA imagery as generally not subject to U.S. copyright
and permit factual/informational scientific use with source acknowledgement and
without endorsement. Third-party marked material is excluded from that rule;
none is identified for this NASA base-map product. LicenseRef-NASA-Public-Domain
is limited to this documented image use, not NASA identifiers, other third-party
content or JPL kernels. It is not a new blanket claim about all agency material.

Pipeline: tools/data_pipeline/earthmaps.py, pinned Pillow13.0.0, LANCZOS reduction,
JPEG quality95/4:4:4, no optimization/progressive encoding or inherited EXIF.
Exact source/output sizes and hashes, projection and encoder versions are in
`data/images/earth.json`. All hashes are validated before outputs are changed.

```
uv sync --frozen --group dev
.venv/bin/python -m tools.data_pipeline.earthmaps
.venv/bin/python -m tools.data_pipeline.earthmaps --write
```

Tests precede replacement: orientation, dimensions, deterministic regeneration,
wrong hashes/formats/sizes and unsafe destinations. The actual two committed
outputs must be reproduced byte-for-byte offline. CI/native acceptance pending.

Prior undocumented image hashes, retained as history:
- `data/earthmap/earthmap1k.jpg`: `a68ca2e06954cf320938bb3c5013f3345fb2875c780a2316216a314ea05539d0`
- `data/earthmap/earthmap4k.jpg`: `7e8b1889dc3a02c69cbd4044b65d3742644114fc419a7d8a591de2dda232a0a0`
