<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent final enhedits specification review

Reviewed 2026-11-08 against this worktree after the R13B correction and
MouseUpDown supplement. **Overall verdict: FAIL — 12 PASS, 3 FAIL, 15 checks.**
Static specification readiness: **12 PASS, 2 FAIL**. The separate Task #20
runtime-completion gate: **0 PASS, 1 FAIL**. These are review-check counts,
not executed component-test counts.

The tag correction and inventories pass. Two recording recipes need correction
or explicit sequencing. Original-current-build value/range observations for all
three controls remain absent; this review cannot complete Task #20.

Only [enhedits.md](enhedits.md), its two earlier reviews, original component and
package text, and declarations/resources/callers in this worktree supplied
evidence. Original source was read solely for review. Checkout-wide Pascal/LFM
searches and read-only document/resource assertions were performed. No other
checkout/history, external documentation, application/component execution,
implementation/harness writing, commit/push, CI, contact, secrets/Keychain,
signing, notarization, verification service or publishing was used. This review
is the only written artifact. Prior authors' access histories cannot be
authenticated from the present documents.

| Check | Result | Finding |
| --- | --- | --- |
| 1. Evidence boundary | PASS | S/U/R are distinguished throughout. Source expectations and static assertions are not falsely labeled runtime evidence. All R and M recordings are explicitly pending. |
| 2. Copied executable expressions | PASS | No copied executable expression, source excerpt, code block or pseudocode transcription identified. API identifiers, signatures, limits, resource literals and independent behavior tables are factual descriptions. |
| 3. Implementation structure | PASS | No private field layout, helper decomposition or implementation structure is prescribed. Retained-number effects and wheel proposals describe distinguishable behavior. Source access is disclosed; this is not a source-naive runtime review. |
| 4. Float/Long declared API | PASS | Ancestry, public convenience-property types, published types, enum order, constructors, inherited republication, streaming-default distinctions and registration match the original unit/package declarations. |
| 5. Float/Long behavior | PASS | Range-limited reads versus unrestricted numeric writes, equal/reversed bounds, stale-number effects, hints, formatting selection, key filtering and distinct exit policies agree with source as expectations. RTL bytes and actual widgetset behavior remain unmeasured. |
| 6. R13B tag correction | PASS | fw0 has omitted/default Tag 0; fw1 explicitly streams Tag 1. The chart constructor installs FWExit without changing their tags. FWExit routes by Tag and ShowField maps the corresponding fields back to fw0/fw1. The corrected recipe preserves both identities. |
| 7. Preserved Float/Long inventory | PASS | 147 instances: 83 Float, 64 Long, 15 resource files, 73 table rows. Missing 0, extra 0, duplicate 0. All checked anchors/classes, numeric/format/input/state/event/tag cells and omissions match. |
| 8. MouseUpDown custom API and ownership | PASS | TMouseUpDown belongs to cu_radec/radec, descends from TUpDown, adds public overriding construction/destruction and a protected wheel handler, and adds no numeric/published properties or event types. It is separately registered and has no enhedits import dependency. |
| 9. Direct MouseUpDown inventory | PASS | All 40 instances match: display 29, time 9, solar-system 1, main 1. Missing 0, extra 0, duplicate 0; checked property/event/state/geometry cells and anchors have 0 mismatches. The additional anchor paths agree with resources. |
| 10. MouseUpDown behavior and callers | PASS | Sign-only stepping, zero-delta increment, inclusive single-wrap proposals, permission veto, explicit click and unchanged Handled match the subclass. Display associations/tags, year-direction handling, simulation zero correction, main permission callback, solar-system consumption and both DPI reassociation callers are covered. Script references are aliases, not additional constructions. |
| 11. Indirect and dynamic inventories | PASS | 33 TRaDec resource parents: 30 application and 3 demo, implying 90 and 9 arrows respectively. All five resource/caller pairs are represented. The six calendar/time edit roles are separately documented. Direct requested-class total 187; including application dynamic arrows 277, or 286 with demo arrows. Resource unions 16/18/19 reconcile. |
| 12. Planned M arithmetic and outcome labels | PASS | M01–M10 total 9866; M11 adds 48, total 9914. Unsupported, blocked and missing outcomes are explicitly distinguished from passes. These totals are plans, not observations. |
| 13. R08 negative-zero product fidelity | FAIL | The negative-zero recipe changes Decimals away from the declared product setting before requesting formatting. It does not measure that branch at all four advertised settings; see F1. |
| 14. M10 lock-state reproducibility | FAIL | The action sequence does not establish when the requested lock state is applied relative to parent Value initialization and observations that reset it; see F2. |
| 15. Task #20 original-current-build runtime evidence | FAIL | TFloatEdit, TLongEdit and TMouseUpDown have zero recorded original-runtime value/range observations. No measured build identity, target results or completed runtime manifest establishes this acceptance requirement. |

The inventory checks were host-side text assertions, with explicit nonzero counts
and **0 checked cell/anchor mismatches**. They did not execute original controls.
MouseUpDown's exact custom handler parameters agree with its declaration:
Sender is TObject, Shift is TShiftState, WheelDelta is integer, MousePos is
TPoint, and Handled is a mutable boolean. Inherited SmallInt position/range,
Integer increment, association and event types are identified as reference API
facts in the spec. The actual linked LCL's inherited RTTI/defaults cannot be
certified from the custom unit alone and remain a runtime/build prerequisite.

**F1 — Measure negative zero at the advertised format setting.**
[R08](enhedits.md:895) advertises Decimals 0/1/2/4, but its negative-zero branch
changes 0 to 1 and every other setting to 0. Thus the requested formatting occurs
at 1/0/0/0, with no requested negative-zero formatting at 2 or 4. The initial
default-format zero is not a substitute. Prepare an alternate decimal setting
before supplying the negative-zero text and numeric read, then change to the
intended product setting to request formatting. Record whether the actual parser
retains negative zero; do not assume it. Alternatively relabel this branch as a
transition probe and add the missing product observations.

**F2 — Preserve the intended lock state at the operation under observation.**
[M10](enhedits.md:937) initializes parent Value before kind/reassociation/wheel
actions. The original [TRaDec Value setter](../../skychart/component/radec/cu_radec.pas:484)
finishes with lockchange false. Its public
[Value getter](../../skychart/component/radec/cu_radec.pas:540) and
[Text getter](../../skychart/component/radec/cu_radec.pas:588) also finish with
lockchange false. Applying the locked variant before initialization, or reading
parent Value/Text in a supposedly passive pre-action snapshot, loses that state.
The matrix must place initialization and such observations before explicitly
applying the requested lock state, and preserve that state until the tested
transition/input. Distinguish later caller-induced changes from recorder effects.
Apply the same observation discipline to M09. The stated 192 M10 combinations
are arithmetically correct but are not yet a reproducible locked/unlocked recipe.

Other vector limitations must remain explicit when preparing a recorder:

- **M11 script aliases:** [original wiring](../../skychart/pu_main.pas:13790)
  gives script holders the same edit and arrow objects. Synthetic holders must
  preserve those identities. Independent “mirror” controls would change caller
  topology and could exhibit stale post-callback values that the actual aliases
  cannot retain independently. Observe callback time and post-action time
  separately; do not present an independent-mirror experiment as the baseline.
- **M11 maximum transitions:** explicitly establish and record the predecessor
  range that permits UpDown1 to reach 101 or 499 before applying the requested
  maximum change. A requested starting Position is insufficient if the inherited
  setter has already constrained it. Increasing maximum to 500 and decreasing
  it to 100 are different probes. Preserve the original associate and caller
  effects; a start that cannot be reached is blocked, not a successful boundary
  recording.
- **Binding and physical input:** the month/day DateChange signature discrepancy
  is real and correctly disclosed. M02/M11 cannot assume safe binding or repair
  it into success. M06's d_year associate paths are unavailable; hidden/disabled
  M07 actions cannot succeed merely because nothing happens. M04's large-wrap
  proposals 14 and −4 are correct source predictions before inherited assignment,
  not promised final Position values.
- **Opaque-artifact feasibility:** an existing application executable alone does
  not establish a callable component-construction/property/event interface for
  an isolated recorder. Public nonpublished convenience properties cannot be
  assumed available through published RTTI. Identify compatible opaque control
  artifacts and an authorized callable interface, or record affected cases as
  blocked. Likewise, actual caller fixtures require usable original caller
  artifacts and synthetic dependencies. No such availability is established by
  this review. Source-recreated callers or controls cannot serve as original
  runtime evidence. R-family IDs/counts also still need materialization.

Remaining runtime gaps cover all three controls on an identified current original
build: construction/streaming/binding, effective inherited defaults/types,
locale parsing and formatted bytes, precision/overflow/errors, actual range and
association setters, focus/selection/rejected exits, keyboard/paste/length/state
behavior, wheel dispatch and propagation, callbacks/order/reentrancy, button
repetition, TRaDec state and real caller integration. **Executed runtime cases 0;
measured runtime results 0; observed runtime failures 0.** The failed runtime gate
above denotes missing required evidence, not an observed component failure.

R01–R14 and M01–M11 remain unrecorded. A later authorized suite must emit explicit
planned/completed/failed/unsupported/blocked/missing counts and fail required
missing results. Container packaging and CI/local test delivery remain separate
work under the present document-only restriction. Preserve platform priority
macOS, Linux, web, WSL, Windows, Android where supported; Linux container results
cannot certify macOS behavior. Replacement equivalence and delivery acceptance
remain unestablished.
