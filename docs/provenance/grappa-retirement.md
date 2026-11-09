<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Optional GRAPPAVar integration retired

Modified by catoastro contributors,2026.

The owner expressly authorized removing GRAPPAVar-derived examples rather than
waiting for a grant. Original u_grappavar.pas and seven relevant source identities
were recorded in tests/origins/grappa-before.json before removal. The unit was
used for optional Gaia variable-catalog loading, object details and neighbor lists;
it was not a replacement for the normal Gaia star catalog.

The unit, project entry and all executable callers are removed. The optional
neighbor button remains hidden; existing LFM/numeric-widget files are unchanged.
The catalog installer omits only special variable-star catalog ID4 after validating
its row length. Other standard and user-supplied variable catalogs remain supported.
Previously installed user catalog files are left untouched. No replacement based
on the encumbered expression was written. Gaia DR3 public star catalog support
and independently regenerated Milky Way data are separate and remain available.

Only the removed source's exact REUSE exception is removed. Native compilation,
script vectors, link-map, data and license gates remain required before acceptance.
