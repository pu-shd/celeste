# Approved NavCeleste application icons

The owner approved all three original designs in
[#40](https://github.com/pu-shd/cartes/issues/40#issuecomment-6783485731).
No design change or new artwork is introduced by production export. These
preferred sources are GPL-3.0-or-later, copyright 2026 NavCeleste contributors:

| Role | Preferred source | Approved SHA256 |
| --- | --- | --- |
| Main | `assets/icon-drafts/main.svg` | `2ff3b030391545f547249ccdd7184755a50aae01048c0a74f2e79438acd54912` |
| VarObs | `assets/icon-drafts/varobs.svg` | `eeb325c363dd4bb64d3e4be407f119fac14963b7d1a76dd15e627b2f598cf8b2` |
| CatGen | `assets/icon-drafts/catgen.svg` | `b2ab1d4c1d262d0836f64c378ce54fb560ed37d49e3f422e75cefc30d2cecebe` |

The historical `icon-drafts` directory and SVG titles remain byte-identical to
the review assets. All shapes, paths and colours are retained. No upstream or
external artwork, fonts, photo inputs or Apple design-template artwork is used.

## Export and installation

The packaging layer owns the artwork export; upstream icon files remain
unchanged in the fork and its preferred-source archive. On Darwin, all three
launchers clear the embedded MAINICON loaded by Lazarus so Cocoa restores
the bundle icon. Those launchers already belong to the frozen 17-file rebrand
footprint. No new upstream rebrand path is required. The canonical source identity reserves `1.0.0-rc.6` / `1.0.0fc6` so
the changed bundle artwork has a distinct candidate identity. Prior rc.5 owner
outputs remain preserved.

`cartes.icons` reads only the approved SVGs, versioned recipe and export code
from the manifest-bound packaging Git snapshot. It never executes archive code.
Source hashes, safe archive paths, required files and recipe fields are checked
before rendering. A changed approved source, even a trailing newline, fails.

On Apple Silicon macOS, the exporter uses the system Quick Look SVG renderer,
normalizes pixels to sRGB with `sips`, and produces the ten
[standard and Retina iconset sizes](https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/IconSetType.html):
16, 32, 128, 256 and 512 points, each at 1x and 2x. The largest is 1024px.
All external commands use `cartes.runner` argument lists. PNG decoding checks
dimensions, CRCs, compression bounds, scanline filters and opaque alpha. The
approved background colours must reach the canvas corners at every size.
White/transparent padding, blank frames, missing/duplicate sizes, malformed
containers and extra image data fail closed.

The generated ICNS uses native planar ARGB resources for the 16/32px standard
entries and canonical sRGB PNGs for the eight other entries. Each role is
exported twice; complete ICNS bytes must match. The exact macOS/Python/zlib,
system-tool and sRGB-profile fingerprints are retained in
`icon-export/approved/environment.json`, which is bound to the built state.
Generated PNG previews and ICNS files are ignored build output.

Native verification has two independent paths. Apple's `iconutil` encoder
receives the canonical iconset, and every pixel of all ten native-encoded
representations must match. The generated ICNS is also read back by `iconutil`:
all ten names, sizes and opaque canvases are required, and the eight PNG entries
must retain every pixel. On the current macOS, `iconutil` read-back zeroes the
last blue component of a small ARGB entry, including its own unmodified native
exports. Those two entries therefore use the independent native **encoder**
reference for complete pixel equality. No pixel is changed in the installed
icon to accommodate the read-back defect, and no mismatch tolerance is used.
Regression vectors reject changing even that final component in either small
entry. Native control/failed prototype evidence is retained locally under
`work/catoastro-execution/T12.2/`.

After compilation and canonical bundle naming, normal packaging installs
`Contents/Resources/AppIcon.icns` in all three bundles and sets
`CFBundleIconFile=AppIcon`. It removes only the previous explicitly referenced
icon resource; conflicting catalog-icon keys are removed. Executables and
scientific data are not changed. The source/destination identity and hashes are
recorded in `PRODUCT-ICONS.json`; preferred SVGs, recipe and a separate copyright
notice are installed under `branding/icons/`. Original NOTICES, CHANGES and full
component license texts remain intact. The existing GPL-3.0-or-later text is
retained in `LICENSES/skychart/`.

The built-state report is `reports/product-icons.json`. Candidate structural
checks require the icon manifest, all three plist references, preferred-source
hashes and all ten opaque representations in every icon before native launch.
Tampered/missing icons, changed sources, stale plist references and invalid
metadata fail. The SBOM gives only these validated original artwork/metadata
files their GPL-3.0-or-later conclusion and copyright; unrelated rights remain
unapproved. The complete packaging snapshot, including SVGs and recipe, is in
the corresponding-source archive.

The opaque square follows Apple's
[unmasked app-icon guidance](https://developer.apple.com/design/human-interface-guidelines/app-icons).
It leaves the Tahoe-and-later system mask a full canvas without transparent
insets or baked-in rounded corners. It does not claim a newly designed layered
Liquid Glass icon or approve any release stage.

## Validation

Local and Docker CI run the PNG/ARGB/ICNS vectors, malformed-input and opacity
tests, exact approved-source checks, bundle/plist binding and SBOM assertions.
Native exports additionally run on the Mac during every full product build.
The isolated Cocoa build also requires four icon-restoration checks with the
real embedded MAINICON, plus a deliberate missing-restoration run that must
fail for that exact reason. Restored native TIFF bytes must match the original
bundle default. The three launchers have mandatory startup-order assertions.
The [T12.2 handoff](../plans/t12.2-icons-handoff.md) links passing fork/packaging
CI, native exports, real prior bundle-layout installation and Cocoa runtime
vectors. Full rc.6 candidate acceptance is blocked: guest outbound HTTPS times
out even in a fresh VM, and the full build fails closed at its HTTPS gate.
The complete candidate, SBOM/maps and automated native acceptance remain pending.
Signing, notarization, final verification and publication remain separate owner work.
