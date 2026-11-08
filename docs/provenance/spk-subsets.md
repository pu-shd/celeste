# Pinned SPK subset inputs (T4.1)

The independently authored `cartes.spk_subset` module implements only numeric
DAF/SPK type-2 subsetting from the public NAIF format specification:
https://naif.jpl.nasa.gov/pub/naif/toolkit_docs/C/req/spk.html . No SPICE
implementation or plan404 source was used. Original coefficient records are
copied exactly; directories, descriptors, file identity and modifier metadata
are regenerated for the selected bodies and time span.

A recipe records the complete parent size and SHA-256, every required index and
coefficient range with its own SHA-256, and the complete derived kernel SHA-256.
The parent SHA-256 is measured when authoring from the entire downloaded parent.
Builds fetch only selected ranges: they verify every range and the complete
output, and do not claim to reverify the entire parent from partial bytes.
Missing or malformed indexes, body coverage gaps, wrong range responses, changed
bytes, nonfinite values and mismatched output hashes fail closed. Existing
archive hash/extraction checks are unchanged. The lock also pins the recipe hash,
URL and derived output hash, and source-tree containment is checked before writes.

The NAIF kernel redistribution and modification rules are published at
https://naif.jpl.nasa.gov/naif/rules.html . Modified kernels identify the catoastro
project as their last modifier and retain the parent identity in provenance;
the application must separately ship the producer credit and applicable terms.
No SPICE Toolkit software is bundled by this change.

Tests first recorded missing-module failures, malformed-type failures, linked
summary coverage failures, range/lock integration failures and modified-attribution
failures before implementation. Analytic fixtures exercise independent polynomial
records, repeated body IDs, discontinuities, remote index chains and multiple
summary records. `./scripts/test.sh --local`: 316 passed, zero skipped, with
shellcheck, ruff, mypy and schema validation passing. T4.1 application integration,
real native regression tests and the final pinned recipes are still in progress.
