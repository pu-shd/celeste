<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Tracking records and historical evidence

Issue tracking now lives in private `pu-shd/celeste` alongside application
source (`main`) and packaging (`packaging`). The owner authorized migration of
the old Cartes records and retirement of that repository.

- Rights review: [Celeste #109](https://github.com/pu-shd/celeste-archive/issues/109).
- SBOM release attachment: [Celeste #107](https://github.com/pu-shd/celeste-archive/issues/107).
- Owner release steps: [Celeste #110](https://github.com/pu-shd/celeste-archive/issues/110).
- [Complete issue, PR, run and artifact index](https://github.com/pu-shd/celeste/blob/packaging/docs/evidence/cartes/README.md).
- [Verified evidence snapshot and retirement receipt](https://github.com/pu-shd/celeste-archive/issues/61).

Approved clean-room specifications and review documents keep their original
bytes and are checked by SHA256. Their original tracking references resolve
through the central migration index.

Original provenance fields, historical commits, source archives and candidate
hashes retain their recorded identities. Resolve original Cartes issue numbers
through the migration map. The live ScanCode exception links and this ledger's
`tracking_issue` use the migrated records; `original_tracking_issue` stays an
original identity. The map also resolves historical PR and workflow evidence.

This maintenance changes tracking references only. It approves no additional
rights, alters no application implementation or installed data, and expands no
license allowlist. All 20 ScanCode findings, 469 REUSE exceptions and 109 pending
data records remain unresolved. The previously tested packaging source pin and
candidate artifacts stay unchanged. No signing, notarization, verification,
publication or release creation is part of repository retirement.
