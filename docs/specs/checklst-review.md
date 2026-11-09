<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# CheckLst independent specification review

**PASS after revision — specification boundary and implementability only.**
Reviewed on 2026-11-09 in this full-source worktree. No native recording has
occurred; this verdict does not certify runtime compatibility.

Compared `checklst.md` with `skychart/upsi_checklst.pas`, the script engine's
Pascal and form-resource callers, application unit/package references, the
three named bundled scripts, and native one-argument `CheckAll` callers.
Checked public dependency files at Lazarus 4.8 commit
`62c14a4d18c81f222127d42ce9b89b922c63fcbf`, retrieved as individual files
from the public fpc/Lazarus mirror. No other checkout was inspected.

Revisions remove adapter-private helper ABI details and application layout/
numbering mechanics, remove an unsupported issue-authorization claim, and
replace moving RemObjects references and unresolved-package wording with the
actual pinned Lazarus dependency, including `components/PascalScript/Source`.
The recording matrix is explicitly an unexecuted plan, not a test suite.

The revised spec contains no copied adapter comments, implementation
expressions, replacement code, implementation pseudocode, private helper names,
or prescribed internal structure. Retained identifiers, signatures, inheritance,
access rights, registration effects, and behavioral inputs are compatibility
facts. State transitions are expressed as observable expectations, not algorithms.

An independent implementer can build the adapter from the revised public surface
and pinned LCL/Pascal Script APIs: prerequisites, compiler/runtime separation,
indexed and event property types, required script arity, plugin entry routes,
global `Register` identity/calling convention, and host instance binding are
specified. Public dependency APIs supply binding conventions. Event marshalling
and platform results still require validation.

Remaining recording gaps (all matrix rows remain unrun):

- Actual original binary/toolchain identity, dependency resolution, local patches,
  compile defines, and widgetset; prioritize macOS, then Linux.
- Compilation diagnostics, runtime import failures, exception propagation, and
  invalid-index presentation.
- Defaults and state/flag/bulk vectors before and after widget realization;
  inherited item/selection operations and shared host instance persistence.
- Script event assignment/readback, sender/index identity, callback order,
  programmatic delivery before/after pending events, and keyboard/mouse/header
  interaction. Callback safety across script disposal is not established.
- Both public plugin routes and isolated palette registration behavior.

Validation: explicit document checks passed for SPDX metadata, immutable public
links, complete adapter exports/member matrix, planned-vector labeling, and
absence of implementation fences/private helper identifiers. Whitespace checks
passed. No implementation, harness, application, or test code was written; only
the spec and this review were changed by this review task.
