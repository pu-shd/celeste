<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Upstream 4.3-5056 merge

Imported annotated tag45ede704df0a2917361e1c71af3a441b2763d2f8, peeled commit
96b9810c6a5058fa32ee307c64f409e59752800c. Since original4.3-5054/b2e4038f,
there are exactly two upstream commits:13d22dfa and96b9810c. They touch only
skychart/pu_search.pas and skychart/u_constant.pas: Sesame mirror request formats,
XML Accept header/status reporting, and the Celestrak visual-TLE URL.

The original grants/author notices remain. No removed component is reintroduced;
no clean-room implementation or frozen input/oracle changes. The modification
baseline remains the original imported tree; it is historical evidence.

Before merging, the exact URL construction block/constant declarations from the
current application compiled in an Apple Silicon build VM and produced25 checks/
13 expected failures. The new fixture covers all three mirrors, all four source
selections, simple/spaced names, and the Celestrak endpoint. The generator fails
closed if source boundaries disappear or become ambiguous; it executes actual
Pascal source instead of a second URL implementation. The required build target
runs the same fixed expected cases after the merge. XML negotiation is also
checked by a local regression. Native after-merge/full-build evidence follows
in packaging progress and issue92.
