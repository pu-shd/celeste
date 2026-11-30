<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# INDI and system-settings "or later" interpretation (T8.1)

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


## Notice integrity during later code integration

The original full-file SHA256 inventory remains historical and unchanged. It
must not prevent ordinary caller edits that preserve the license notice, such
as replacing a component import. Each authorized unit now also pins the exact
original brace-comment notice bytes. All three original program-wide/GUI
supporting evidence files retained full-file hash checks until the GUI notice
pin below. Missing, altered or
duplicate notices, changed supporting evidence, changed authorization and any
newly added path fail closed. This is enforcement of the existing owner O4
interpretation, not a new interpretation or upstream confirmation.

The ScanCode policy keeps every raw detection and checks the current full source
hash against the scan. For the exact seven O4 paths only, a validated unchanged
notice permits the recorded GPL portion to be read as GPL-2.0-or-later. The
report includes raw and effective expressions, current source/notice hashes and
O4 authorization for each resolved finding. Changed scanner expressions or
unrelated files are not covered. Global compatible-license policy is unchanged;
GPL-2.0-only remains rejected outside this exact evidenced election.

In indibasedevice, the additional NTP-0 detection is preserved in the effective
expression and remains unresolved under the existing global policy. Its exact
existing exception is retained unchanged. Six GPL-only classifier findings are
resolved and removed from the exception inventory; no exception is added or
rehashed. The previous whole-file test failed on T6.2's two import edits despite
unchanged notices; this correction has its own focused PR and negative tests.

## GUI evidence notice pin (2026-11-30)

Upstream 4.3-5059 changes code in `pu_indigui.pas`: the INDI panel caption and
a renamed destroy event. Its GPL-3.0-or-later notice is byte-identical. The owner
chose on 2026-11-30 to treat this file like the seven authorized units. Its
evidence is its notice, so the gate now pins the exact original notice bytes.
The digest was computed from the original file, whose recorded full-file
SHA256 still matched. That full-file SHA256 stays in the inventory as the
historical identity. It is not rebaselined.

The other two supporting evidence files, `skychart/gpl.txt` and
`system_integration/MacOSX/readme.txt`, keep their full-file hash checks. A
changed version, later-version option or author line, a duplicate notice, or a
missing notice pin fails closed. This changes how the existing O4 evidence is
enforced. It is not a new interpretation, grant or upstream confirmation.
