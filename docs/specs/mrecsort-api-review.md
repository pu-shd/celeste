<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Typed API clarification review

Result: **PASS — 15 checks passed, 0 failed, 0 skipped.**

Reviewed on 2026-11-08 in an independent reviewer process. Scope is solely
“Typed API clarification for the used caller surface” appended to
`docs/specs/mrecsort.md`. Earlier specification sections and their runtime,
provenance, and approval claims are not reviewed or endorsed here.

Evidence is limited to this worktree: the public declarations and relevant
behavior in `skychart/component/mrecsort/mwFixedRecSort.pas` and
`skychart/component/mrecsort/mwCompFrom.pas`, the callbacks and call sites in
`skychart/pu_catgen.pas`, and package settings in
`skychart/component/mrecsort/mrecsort.lpk`. No source excerpts are reproduced.

| Check | Result | Finding |
| --- | --- | --- |
| 1. Scalar and string types | PASS | The stated supported-target integer widths, pointer-sized signed offset type, and untyped address meaning agree with the API. The units enable managed long strings; `String` here denotes `AnsiString`. |
| 2. Constructor signature | PASS | The constructor takes one by-value `Integer` record length and constructs a sorter instance. Positive length describes the used caller contract, not constructor validation. |
| 3. Constructor use | PASS | Catalog callers supply the header record length. Active index callers supply six locator bytes plus key width; conditional legacy callers supply eight coordinate bytes plus key width. These are byte lengths. |
| 4. Property contract | PASS | `Stable` is a non-indexed, readable and writable Boolean instance property. Every inspected sorting call assigns true first. The addition imposes neither a default nor a false-setting behavior requirement. |
| 5. Start arguments | PASS | Input path, output path, and comparator appear in that order, with two by-value strings followed by the by-value callback reference. |
| 6. Start operation | PASS | `Start` is a synchronous instance procedure without a return value. The addition preserves the earlier exception qualifications and adds no atomicity or cleanup guarantee. |
| 7. Callback signature | PASS | The comparator receives two by-value pointers in first-record, second-record order and returns `Integer`. Addresses identify record beginnings rather than record numbers or pointer variables. |
| 8. Callback ordering | PASS | Negative, zero, and positive results express ascending order, comparison equality, and descending order respectively. Equal comparison keys need not have identical payloads. Stability is stated in terms of callback equality. |
| 9. Numeric helper parameters | PASS | `CompSmallAt` takes two typed constant pointer parameters followed by a by-value `PtrInt` offset, and returns `Integer`. Typed constant pointers are accurately distinguished from untyped constant parameters. |
| 10. Numeric helper behavior and indexing | PASS | The key is signed 16-bit; the offset is zero-based in bytes. The magnitude callback converts the caller's one-based field position. The helper's stated result values are accurate. |
| 11. Text helper parameters | PASS | `CompareTextFrom` takes two untyped constant parameters, then by-value `Integer` position and count, and returns `Integer`. The used callbacks supply pointer-valued variables as the first two actual arguments. |
| 12. Text helper behavior and indexing | PASS | Position is one-based and count is a byte width. Active and conditional legacy callers use positions 7 and 9 respectively. Case-insensitive ordering and the stated result values agree with the helper. Retaining the equality caveat avoids an unsupported exact-width guarantee. |
| 13. Callback category and convention | PASS | The callback type is a plain function type without `of object` or an explicit calling-convention directive. Used callbacks are standalone functions. Calling them from a form method does not bind an instance to the callback. The compiler-default description avoids claiming a universal machine ABI. |
| 14. Other operation categories | PASS | Constructor and sorting procedure are instance operations; comparison helpers are standalone functions without explicit calling-convention directives. The three different pointer parameter contracts remain distinct. |
| 15. Clean-room content boundary | PASS | The addition contains factual API and interoperability data and independently worded behavioral descriptions. Identifiers, parameter names, types, positional facts, and required numeric results serve compatibility. No executable expression, source body, algorithm, control-flow sequence, or implementation structure is copied into the addition. |

These are explicit manual static review checks, not runtime tests. No application
or component code was executed on the operator host or elsewhere for this review.
No automated suite, container build, workflow, signing, notarization, verification,
or publishing operation was run. The review creates no replacement or test harness;
the instruction that only this report may be written limits validation to static
checks recorded above.

Only this review file was written. The specification and application were not
edited. No other checkout, source history, secret material, or external service
was consulted, and no commit, push, or third-party contact was made.
