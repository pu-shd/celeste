# Approved product icon sources

The owner approved these exact three SVG designs on 2026-11-10; the approval and
source hashes are recorded in [#40](https://github.com/pu-shd/cartes/issues/40#issuecomment-6783485731)
and `config/product-icons.json`. The historical directory name and SVG bytes
are retained so the approved hashes do not change.

Normal product builds export and install one `.icns` into each main, VarObs and
CatGen bundle. Generated files remain build output; the SVGs are preferred
source. No upstream artwork, external image, font or fetched asset is used.
Each fills an opaque 1024px square with no transparent padding or pre-rounded
corners. See [the export and validation procedure](../../docs/provenance/product-icons.md).

- `main.svg`: blue navigation compass and polar grid.
- `varobs.svg`: violet variable-star light curve and bright pulse.
- `catgen.svg`: teal catalog grid and a new-star marker.

The SVGs are editable preferred source, licensed GPL-3.0-or-later. Main and
companion names and application IDs continue to come from cu_branding.pas;
the drafts contain no product-wordmark text. Tests check full canvas coverage,
opaque backgrounds, distinct palettes and absence of external/script content.

| Main | VarObs | CatGen |
| --- | --- | --- |
| ![Main draft](main.svg) | ![VarObs draft](varobs.svg) | ![CatGen draft](catgen.svg) |
