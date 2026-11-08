<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# ScanCode baseline and differential gate (T0.6)

ScanCode Toolkit 32.5.0 runs natively in the pinned Linux AArch64 Docker image.
Its Python dependency lock pins the available ARM64 extraction/typecode plugins
and pluggy 1.6.0. The documented system libarchive/libmagic overrides select the
container's ARM64 libraries. The scanner runs as an unprivileged account with
no network; cache/temp files stay in the project's ignored build directory.
No compiler source or fetched application code executes on the operator account.

The complete `skychart/` and `varobs/` trees are scanned with license, copyright
and file-info analysis. The gate verifies the full source-file set, per-file
SHA-256, scan errors and parsed SPDX expressions. Missing files, changed bytes,
unparsed output, new unknown/unapproved findings and stale exception records
fail. AND/OR/parenthesized expressions are evaluated structurally against the
explicit compatible-license allowlist. Invalid allowlist configuration fails
before scanning. Explicit zero-byte resources are handled as empty data only
when their size/type/hash fields match the observed ScanCode format; an empty
source tree cannot pass.

## Recorded baseline

The initial native ARM64 scan covers 1,130 files (33.17 MB), with zero tool
errors, in 266.76 seconds. It has 221 conservative review findings, recorded in
`config/scancode-known-exceptions.json` by exact source hash, raw expression,
reason and task issue. Future inventories may only shrink and cannot change a
source hash/expression. Neither this baseline nor a successful differential
check is release license approval. Results explicitly say
`pass-with-known-exceptions` and `release_approved: false` while findings remain.

The raw report is never rewritten or hidden. Some findings are known classifier
false positives: HEALPix's actual notice includes the or-later sentence although
ScanCode reports GPL-2.0-only; CALCEPH explicitly offers CeCILL v2.1 as one of
three choices, while the detected expression conflates choices and versions.
Other findings are the known encumbered components and missing inline metadata.
Per-component provenance and the final license closure task must distinguish
confirmed grants from unresolved rights before release approval.

The CI artifact contains the complete raw report, structured gate summary and
image-build log. Unit tests were written first for expression logic, complete
coverage, source binding, new/changed findings, immutable baselines, malformed
configuration and missing/unparsed evidence. A real scan is required in CI.

References: [ScanCode license detection](https://scancode-toolkit.readthedocs.io/en/stable/explanation/scancode-license-detection.html),
[license index CLI](https://scancode-toolkit.readthedocs.io/en/stable/reference/scancode-cli/cli-scancode-reindex-licenses.html),
[the pinned published toolkit](https://pypi.org/project/scancode-toolkit/32.5.0/).
