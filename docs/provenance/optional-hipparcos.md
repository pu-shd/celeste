<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Optional original Hipparcos implementation (in progress)

This follows the public CDS I/239 fixed-width format pinned in
`data/optional/hipparcos.json`, with the owner's explicit prior-consent and
private-conversion requirements. It copies no original converter implementation.
The original53,316,318-byte input stays outside the repository and distributed
artifacts. The source spec is `docs/specs/optional-hipparcos.md`.

The recorded native test initially failed to compile because the new parser
unit did not exist. The implementation then passed33 explicit checks in a fresh
Apple Silicon golden-derived VM, using only owned synthetic observations:
source pins/count overlap, coordinate/negative-parallax/measured-zero retention,
original bytes unchanged, V/1991.25 and complete text-ID project format, explicit
mas scaling, wrong SHA/size/width, duplicate/nonfinite/out-of-range/partial data,
count mismatch, source/ancestor links and existing-output collisions. Logs:
`work/catoastro-execution/117-optional-parser-first-red-compile.log` and
`117-optional-parser-native-1-{compile,vectors}.log`.

The parser validates original size and SHA before preparing any converter input,
uses owned atomic staging, preserves all measured source values and rejects
unparsed/count-mismatched data. The263 position-missing rows include the one
magnitude-missing row, leaving117955 usable records, maximum V14.08. No default
Gaia validator is broadened to permit Hipparcos; this is a separate optional path.
Mandatory VM/container parser checks use synthetic fixtures, with no NC payload.
The scientific-feature footprint now contains71 explicitly reviewed upstream
paths, including the catalog-settings and conditional About hooks. Rebrand paths
remain17, and original translations, legal notices and scientific oracles remain
unchanged.

The private installation core passed24 native checks using owned observations
and the actual bundled ARM64 Catgen, including paths containing spaces. The first
header check failed against the recorded on-disk format; the corrected reader
uses TFileHeader rather than its in-memory expansion. New tampering vectors
failed before strict SHA/date/root-inventory checks were added. Exact terms are
written before the download callback; decline returns before filesystem or
network work. Reuse validates the complete installation and never overwrites a
damaged existing catalog. Logs:117-optional-core-native-6-{compile,vectors}.log.

The real Cocoa terms dialog passed18 native widget checks. Queued button clicks
exercise both modal decisions; decline is the default and cancel action, the
full exact terms remain visible and the license link has an action. A failing
UTF-8 assertion preceded the explicit source-codepage fix. Logs:
117-optional-terms-native-5-{compile,vectors}.log.

Seven additional native checks verify explicit bundled free-star HR fallback
when a private primary catalog has no HR mapping, including restoration of the
original primary header and failure when fallback is disabled. All original
2853 identifier vectors and epoch checks still pass. Logs:
117-free-fallback-native-1-{compile,legacy-vectors,own-vectors-1}.log.

Mandatory VM/container checks now run the parser, private conversion, terms
widgets and HR fallback with owned synthetic fixtures. Original-source download,
full117955-row conversion, conditional credits and optional chart rendering
remain open acceptance gates; these synthetic checks do not claim completion.
The accepted free-default1.0.0-rc.2 build is separate.

The opt-in original-source probe now passed in a fresh VM with real network and
the production TDownloadDialog. Actual decline and accept actions preceded the
private conversion. Every117955 native observation matched the original:
4196 negative parallaxes and67 measured zero-motion cases retained; maximum
position error0.000000138889 degree, V error0, motion error0.000000234070
arcsec/year and parallax error0.000000027542 arcsec. Only aggregate text left
the VM. First probe failure was test-only missing cthreads; no runtime gate
was relaxed. Logs:117-optional-original-native-2-{compile,vectors}.log.

The frozen24-row old-catalog comparison also passed against1.0.0-rc.1 inside
an isolated VM. Twelve Gaia and12 BSC identifiers resolved exactly. Maximum
common-epoch separation0.839106215 arcsec, BSC-V/legacy-V difference0.05 and
absolute Gaia-G/legacy-V difference0.599. BSC input rounding and source epochs
explain positional differences; G/V are distinct bands, and the same-band
sample agrees more tightly. Bounds and sample were recorded before reading old
observations in tests/data/free-star-old-sample.{json,md}. Logs:
117-old-star-sample-native-1-{compile,vectors}.log. Neither old NC observations
nor the old catalog are committed or shipped.

The complete b094ae9a Linux compile and original native gates passed, but ScanCode
correctly rejected two implementation files containing quoted data terms/license
URLs as combined GPL/NC expressions. No scanner scope, compatibility rule,
exception or data right was changed. Quoted legal declarations now remain in
readable data/optional/hipparcos.json, installed as
metadata/optional-hipparcos.json and checked by a fixed full-file SHA before
loading. Code remains GPL; those declarations describe the optional source data,
not a grant on implementation code. Missing/altered/linked declarations fail.
The exact accepted-terms SHA remains unchanged. Metadata full SHA:
80989f6692d8e961edc8481163436afaa2dd9a42742acc3a78377ad8e15b3c5a.
The scientific-feature footprint now explicitly includes72 upstream paths;
rebrand footprint stays17, with no changes to frozen notices/PO/science oracles.

A separate actual settings-frame regression exposed an installation integration
bug: ApplyConfigCatalog reconstructs settings from the visible grid and would
restore the old primary. Refresh the actual grid before invoking Apply, then
retain the private selection and disabled supplement on later OK/Apply. The
first native regression compile failed before that hook existed; the corrected
Delphi callback passed8 actual frame checks (117-optional-frame-native-3).

Integrated fresh-VM probe117-optional-integrated-native-7 passed the original
117955-observation comparison, visible actual About/consent, metadata-bound
private installer29 checks, terms widgets19 checks, settings frame8 checks and
optional-only actual app rendering37375 changed pixels/34889 outside legend.
The five additional installer checks cover legal declaration load, missing,
changed and linked inputs; the terms parameter contract adds one widget check.
The first real-network original probe is retained as independent download proof;
probe7 used the authorized original-source mirror with production hashes.
All original inputs/converted catalogs remained private in the VM; no optional
NC observations or binaries are in source or candidate assets. Final normalrc3
VM/native and exact-head CI still precede acceptance.

## Mirror failover (Celeste 1.1.0)

In December 2026 vizier.cfa.harvard.edu answered every hip_main.dat request
with a 301 redirect to the same URL. The installer had no other source, so
every optional install failed, and so did the required
catalog.optional_original release check. CDS (cdsarc and vizier.cds.unistra.fr)
returned 404 for every I/239 path. The China-VO VizieR mirror served
53316318 bytes whose SHA-256 is the pinned
58ceabb104d647160d9437ce6e513a02a036bb4ad9f8879a5a22fd52943616e0.

The installer now tries the CfA primary, then each mirror in
`ProductionHipparcosSource.Mirrors`, in order. It accepts a download only if
its size and SHA-256 match the pin, so a mirror changes where the bytes come
from, never which bytes are converted. The manifest keeps the CfA URL as
`source_url`, so existing installations still validate. NOTICES.txt adds a
"Downloaded from:" line that names the host actually used. The dead CDS URL in
`source_urls` was replaced by the China-VO URL. The metadata full SHA is now
f232b746b9800fbb330bdfaa139215dcc3687ff3cd66ff973ec1375ba9b6252f.
The prior reviewed blob was
80989f6692d8e961edc8481163436afaa2dd9a42742acc3a78377ad8e15b3c5a.

The download dialog reports a cancel and a failure the same way. A user who
cancels the CfA download therefore sees the China-VO download next and can
cancel that one too. The installer checks grew from 29 to 40: unreachable
primary, wrong-bytes primary (a captcha page, for example) and every source
failing, which must leave no installation or staging behind.
