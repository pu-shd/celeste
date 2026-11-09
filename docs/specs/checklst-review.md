<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# CheckLst independent specification review

**PASS after documentation corrections for the clean-room specification boundary;
runner provenance remains unresolved.** This independent second-process review
on 2026-11-09 does not certify complete runtime compatibility.

Reviewed `checklst.md`, `tests/checklst/original.json`, `before-script.txt`,
`before-bindings.txt`, both Pascal observer sources (`vectors.pas` and
`bindings.pas`), and `run-macos.sh`. Compared the specification directly with
the original `skychart/upsi_checklst.pas` in this full-source worktree for copied
expressions. No other checkout was read and no upstream native code was executed
in the operator account. This review used existing evidence; it did not repeat
the isolated VM execution or retrieve public dependency files anew.

The specification contains no copied implementation expression, adapter comment,
private helper name/signature, implementation pseudocode, or prescribed internal
structure. Its retained API identifiers, public signatures, inheritance, access
rights, registration effects, behavioral expectations, output formats and recorded
vectors are compatibility facts. The appendix describes observations without
reproducing the adapter's property-helper bodies or registration expressions.
An independent implementer has the necessary adapter surface and pinned public
dependency references; the documented runtime gaps still require validation.

The recorded script count is accurate: 24 cases for each of two routes and two
handle modes (96), plus four runtime-import omission probes, totaling 100.
Each route/handle combination records 16 accepted compilation cases and eight
rejected member/type/arity cases. The omission probes record compile=0 too,
giving 64 compile=1 and 36 compile=0 overall. `TPSScript.Compile` includes
load/import resolution; these fields do not isolate the omission failure stage.
All 100 records have execute=0 and exception=0. The existing arm64 native-call
bridge limitation is not successful execution. No host exception escaping the
observer is likewise not evidence of script execution success. Diagnostic text
is sent to separate build files and is absent from the frozen fixtures; the
specific unsupported-CPU error is supported by the recorded limitation and VM
account, not by an error string in these fixtures.

The direct native-binding observer completed in both handle modes and its
explicit assertions succeeded in the actual isolated macOS VM. It checks both
class registrations, ten custom entries (two methods and eight properties),
property reader/writer access including read-only Count, selected scalar/indexed
values, and native event assignment/readback/sender/index/clearing. Method calls
record Toggle and CheckAll state sequences, flag combinations and an empty-list
bulk operation for fixture comparison. Not every recorded state transition has
its own assertion. Native callbacks are invoked directly; their printed order
does not establish LCL input notification order or script event marshalling.
The supplied VM account and manifest report two independent processes repeating
each fixture exactly, including both handle modes. These successes are credited;
the arm64 script limitation does not invalidate the direct native-binding run.

Cocoa realized controls ignore the recorded Header/ItemEnabled writes; the
script fixture also shows loss of flags set before realization. Indexed binding
checks compare against the native control's actual values rather than assuming
the setter request took effect. The specification now distinguishes these
observations from generic static expectations, defines the fixture tuple formats,
and removes stale claims that no harness or original recording exists or that
every planned row is wholly unrun.

Hash validation passed for the original adapter (the manifest's
`src/upsi_checklst.pas` maps to `skychart/upsi_checklst.pas` here), both Pascal
observer sources, and both fixtures. **The runner hash does not match:**

- Manifest: `711eb4abb4bfaabefa3e6133f7ace35bd45a636febf790e0b65444e2c7170211`.
- Current `tests/checklst/run-macos.sh`:
  `093564124790783bea6c7c02aa34166c00865a2145f17853a87c6e089328142d`.

The cause is not established. The current runner cannot authenticate the exact
recorded build invocation; this is a provenance qualification, not evidence that
the recorded successful VM assertions failed. Neither the manifest nor fixtures
were rewritten to conceal the mismatch. The specification records this caveat
and describes the toolchain identity as reported rather than fully authenticated.

Remaining gaps include successful script execution on a supported bridge,
script callback marshalling/lifetime, exact diagnostics and invalid-index error
presentation, missing-prerequisite behavior, inherited operations and cross-script
host persistence at runtime, ordinary new-item defaults, paired immediate and
after-drain notification snapshots, keyboard/mouse/header interaction and palette
behavior. The broader matrix is not a completed suite. OS version, exhaustive
dependency patch inventory, runner provenance and container packaging remain open.

Validation used explicit assertions for fixture hashes, counts, compile/execute
totals, completion markers and eight property registration records per native
handle mode. Direct source comparison established the copied-expression finding.
Changes are limited to this review and factual specification corrections; no
replacement implementation, observer, fixture or manifest was changed. No commits,
pushes, signing, notarization, publishing or external communications were performed.

### Orchestrator provenance resolution after independent review

The exact recording runner was recovered from the retained original VM input
archive as tests/checklst/record-original-macos.sh. Its SHA256 matches the frozen
manifest711eb4abb4bfaabefa3e6133f7ace35bd45a636febf790e0b65444e2c7170211.
The active run-macos.sh differs because the orchestrator added comparisons
against the now-frozen observations after recording. No observer or observed
fixture was changed. The manifest names both roles explicitly and retains the
original digest. Original diagnostics and the golden toolchain report are now
retained as additional evidence. This resolves the specific runner-hash gap;
the independent copied-expression review and its remaining behavioral limits
are unchanged.
