<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Dated modification notices

T12.6 implements the owner instruction to retain this task during deferred W12.
CHANGES.md describes the provisional changes from original imported commit
b2e4038f70bdff0cf994846aea39dff2c05a03bc. The frozen baseline records all original
Git blob identities. The checker compares actual current bytes, requires dated
notices for every changed original file and reports retired paths separately.
It cannot be satisfied by adding new SPDX headers only to newly created files.

Valid source comments preserve every existing copyright and grant. Binary data,
serialized forms/project files and data lists retain their exact bytes and use
co-located .license companions carrying the original REUSE license/copyright
metadata and the same dated modification notice. pu_indigui.pas also uses a
companion to preserve the exact whole-file O4 evidence; none of that evidence
or its gate is rebaselined. No data manifest hash or exception hash changes.

The CheckLst third-process implementer independently added its exact metadata
prefix and signed the amendment in checklst.md. The remaining implementation
body SHA256 stays a68d881850df6e1197a646a2ece593c79ab834d355f4171ad9f952555708f02a.
The orchestrator copied that result without editing its implementation.

Local/CI pytest and the explicit modification_notices CLI check both require
these notices. REUSE continues to report its remaining historical exceptions;
this task does not assert that unresolved third-party redistribution is approved.
