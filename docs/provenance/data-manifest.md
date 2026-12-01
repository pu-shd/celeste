<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Dataset inventory and unresolved rights (T10.1)

`data/PROVENANCE.json` identifies each installed non-executable file under
`data/` and `cat/`: destination, source identity, SHA-256, size, origin, pipeline,
and rights status. The manifest itself is source metadata, not installed data.
The inventory independently reads both installer lists and complete regular-file
members of declared archives. Four old xplanet Mach-O files are explicitly
separated from datasets and remain subject to native dependency gates (T11.2).
No binary or dataset is exempted from both categories.

The initial inventory contains 1,226 datasets. The three independently generated
DE441 ephemerides retain their existing reviewed NAIF terms. The other 1,223
are explicitly `NOASSERTION`, pending the W10 replacements and attribution
review. These are **not approved redistribution rights**. Existing packaging
license-review gates remain open. `--require-approved` fails until all pending
rights are resolved. Normal CI checks complete inventory and byte integrity and
reports `release_approved: false`; it never equates coverage with legal approval.

`data/known-pending.json` freezes those original file hashes. CI preserves the
base branch inventory: entries may be removed, never added or rehashed. This is
a new data coverage check, not a change to existing REUSE or ScanCode exceptions.
Unknown, absent, duplicate, stale or unlisted files fail. Installed-tree mode
also rejects additional files and changed bytes. Tests cover these failures.

The legacy installer silently ignored failed copies and downloaded the Sun
kernel via unpinned HTTP. Its macOS replacement is a new, minimal GPL-3.0-or-later wrapper and the old
unknown-license wrapper is removed from the REUSE exception inventory (no rehash).
The dataset importer validates every input before
copying and performs no network access. The installer lists remain byte-identical to the accepted build's lists.
Directory entries are created as needed. Ten references were already missing
from the original source and candidate c52; these are explicitly frozen as
unavailable, must remain absent, and cannot grow. Generated ephemeris references
remain mandatory. No previously installed dataset was removed. Existing frozen
DSS and ephemeris list tests caught an attempted list cleanup; the original lists
were restored without changing those tests.

The published Sun archive was independently fetched over HTTPS:
`https://downloads.sourceforge.net/project/skychart/4-source_data/data_spicesun.tgz`
(1,204,762 bytes; SHA-256
`6af3e926ef8be4d8cb76ad66b087f4724fb366fe282c6f3f79da4ab3a52c0418`).
Its `data/spice_eph/cdcsun.bsp` is 1,276,928 bytes, SHA-256
`b85c3de8c48d7bb9309014ba8150fe928f3650b2e6c53bc0b41c0d5790b36199`,
identical to candidate c52. This identifies bytes and origin, not a grant.
The first coverage pass required that historical archive during preparation.
The current installer instead uses the [reviewed DE440s Sun extract](sun-kernel.md).

Commands (in the project environment):

```
python -m tools.compliance.data_provenance
python -m tools.compliance.data_provenance --require-approved
python -m tools.compliance.data_provenance --installed /path/to/staged/skychart
```

Local, fork CI, packaging and VM evidence will be added after validation.
