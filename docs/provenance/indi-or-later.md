<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# INDI and system-settings "or later" interpretation (T8.1)

Source paths below refer to the pu-shd/catoastro fork. The source PR is
https://github.com/pu-shd/catoastro/pull/14 . This packaging copy is for owner review.

Owner decision O4 authorizes proceeding with the documented project-wide
GPL-2.0-or-later interpretation. This is the owner's accepted interpretation,
not new wording attributed to Patrick Chevalley: upstream confirmation has not been received.
No legal review was requested. T8.2 removal/reimplementation is explicitly skipped.

The five affected INDI notices are in `indiapi.pas`, `indibaseclient.pas`,
`indibasedevice.pas`, `indiblobclient.pas` and `indicom.pas`, under
`skychart/component/indiclient/`. Each credits Patrick Chevalley, 2014, and ends
its version sentence after "either version 2". The same truncation appears in
`skychart/fu_config_system.pas` and `skychart/pu_config_system.pas`, both credited Patrick Chevalley, 2005. The original
notice bodies remain untouched. Existing GPL-2.0-or-later SPDX tags now have this
explicit interpretation/evidence record; they are not independently new grants.
The first draft overlooked the separate `pu_config_system.pas`; both files are
now included, with an exact-path/hash regression covering all seven notices.

`system_integration/MacOSX/readme.txt` credits Patrick Chevalley, 2019, and
expressly offers version 2 or any later version for the program. Most same-author
application units contain the complete later-version option. `skychart/gpl.txt`
retains GPL version 2 text and its version-choice section. The gpl.txt alone
is a license document, not evidence that every distributed file has a later-version
grant. The interpretation relies on the express same-author project-wide notice
and context, with owner O4 acceptance, while preserving the truncated notices.
It does not override unrelated third-party licenses or establish their authorship.
The hash inventory in `indi-or-later.json` records the exact evidence files.

An additional accuracy correction is separate from that interpretation:
`pu_indigui.pas` already explicitly offers GPL version 3 or later. Its earlier
packaging-added SPDX GPL-2.0-or-later tag was too broad; it is corrected to
GPL-3.0-or-later to match the retained original notice. No original license body
or executable expression changes. A regression test first failed on that wrong tag.

The owner's upstream message draft will ask Patrick to confirm the seven truncated
notices and the intended project-wide later-version option. That message is only
a draft; nothing has been sent. Support/source requests stay in the pu-shd fork.
Static tests and normal CI/VM gates must pass before task closure; manual testing
and owner-only release stages remain unrun.
