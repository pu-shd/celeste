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
The same69 scientific-feature paths remain explicit; only the reviewed Makefile
after-identity changes to add this new mandatory test. Rebrand paths remain17.

This milestone does not implement or accept the consent/download/conversion/UI
flow, installed credits, optional rendering or release eligibility. Those gates
remain open and required. The normal free-default1.0.0-rc.2 build is separate.
