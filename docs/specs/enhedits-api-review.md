<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent expanded enhedits API review

Reviewed 2026-11-08 in a separate review session against this worktree.
**Static verdict: FAIL — 11 PASS, 1 FAIL, 12 checks total.**
The blocking correction concerns a caller-recording recipe. No copied
implementation expression or implementation structure was identified. The
147-control resource inventory is accurate and must remain intact.

## Evidence boundary

Inspected the current [expanded specification](enhedits.md), the historical
[usage-only review](enhedits-review.md), original
[enhedits declarations and implementation](../../skychart/component/enhedits/enhedits.pas:74),
[package unit](../../skychart/component/enhedits/enhedit.pas:1),
[package metadata](../../skychart/component/enhedits/enhedit.lpk:1), application
LFM resources, Pascal declarations/callers, and the direct
[jdcalendar consumer](../../skychart/component/jdcalendar/jdcalendar.pas:65).
This review deliberately includes original implementation inspection for static
comparison; it is not a usage-only or opaque-runtime review.

Only this worktree supplied evidence. No other checkout or history was read;
no external documentation was fetched and no third party was contacted. No
secrets, environment files, keys or Keychain data were read. No application or
component code was built or executed on the host or elsewhere. No signing,
notarization, verification, publishing, commit or push operation occurred.
Host-side text checks inspect documents/resources only. The sole written artifact
is this review; no replacement, harness, test implementation, Dockerfile or CI
configuration was created under this document-only authorization.

The specification correctly changes its evidence boundary from historical U-only
analysis to current S/U analysis. S denotes source-derived expectations, U denotes
caller/resource facts, and R denotes measured original runtime results. **R results
remain zero.** The earlier review does not certify the expansion. Author access
claims and claims about earlier sessions cannot be independently authenticated by
reading the present files. This report assesses the present text and its support,
not an author's access history or future replacement provenance.

## Check results

| Check | Result | Finding |
| --- | --- | --- |
| 1. Current evidence boundary | PASS | Original-source inspection and jdcalendar caller inspection are expressly disclosed. Historical usage-only conclusions are distinguished from the expanded analysis. |
| 2. Copied expressions | PASS | No source body, copied executable expression, source excerpt or pseudocode transcription was identified. API identifiers, numeric limits, enum symbols and resource literals serve factual compatibility descriptions. Naming RTL conversion/formatting services and their public parameter roles does not reproduce a call expression. |
| 3. Implementation structure | PASS | The document organizes externally distinguishable operations, observations and input vectors. It does not prescribe private field layout, helper-method decomposition, a formatter implementation or a parser implementation. Retained-value effects, unequal-bound behavior and rejected-exit differences describe observable outcomes, rather than requiring the original control flow. Caller conversions remain attributed to callers. |
| 4. Exported API | PASS | Class ancestry, constructor/geometry surface, public convenience-property types, published numeric/event types, enum members/order and inherited-property republication agree with the original declarations. Obsolete comment-only types are correctly excluded. Inherited LCL metadata is not presented as newly verified. |
| 5. Defaults and registration | PASS | Constructor text/numeric/format states, explicit streaming defaults versus missing directives, custom exit event type and CDC registration agree with source. Package metadata supports run/design-time status and LCL/FCL dependencies; streaming success remains unmeasured. |
| 6. Numeric and text behavior | PASS | Read/write range differences, zero fallback, equal/reversed bounds, stale text/number effects, convenience-view limits, bound-generated hints and float formatting selection match the inspected source as S expectations. Actual RTL grammar, precision and formatting bytes remain runtime questions. |
| 7. Key and exit behavior | PASS | Character acceptance, rejected-key handling, integer correction versus float text retention, callback suppression and focus-recovery requests agree with source. The spec appropriately leaves actual focus, beep observability, inherited effects and event timing/counts unresolved. |
| 8. Inventory membership | PASS | Independently enumerated 147 application resource controls: 83 float and 64 integer edits, in 15 files and 73 specification rows. Every original instance appears exactly once; missing 0, extra 0, duplicate 0. Dynamically created calendar/time edits are separate. |
| 9. Inventory cells | PASS | All 147 declaration anchors/classes, explicit or omitted Value/MinValue/MaxValue, Decimals/Digits/NumericType/MaxLength, ReadOnly/Enabled, streamed events and tags match the LFM text. Numeric literals were compared numerically where spelling differed; omission was checked separately. Total mismatches: 0. |
| 10. Caller data flow and dynamic integration | PASS | Inspected callers support text/numeric exchange, tags, lock flags, coordinate and unit conversions, runtime FWExit binding, changing simulation bounds, calendar text distinctions and dynamic calendar/time edit configurations. jdcalendar ancestry/types and caller-side time cleanup are accurately separated from enhedits behavior. |
| 11. Runtime recipe fidelity to callers | FAIL | R13B requests fw0 with Tag 1, which alters the original caller routing. Required correction F1 below. This defect is in the recording recipe, not in the preserved resource inventory. |
| 12. Runtime and delivery acceptance labels | PASS | All R families remain unrecorded; S predictions are not called oracle results. The document requires explicit completed/failed/unsupported/blocked outcomes and missing-result failures. Replacement equivalence, form streaming, target acceptance, container packaging and CI are expressly outstanding. |

The resource checks were executable, read-only text comparisons with explicit
PASS output: **147/147 matched, 0 differences**. Other rows above are manual static
review results, not component tests. A caller-context text read initially stopped
on a legacy non-UTF-8 file; the remaining caller reads were completed with an
explicit encoding fallback. That interrupted read was not treated as success.

## Required correction

**F1 — Preserve the original tag in R13B.** At
[the R13B recipe](enhedits.md:605), the requested tag for fw0 conflicts with
[its resource declaration](../../skychart/fu_config_chart.lfm:551).
fw0 has no explicitly streamed Tag, and the inspected chart caller does not assign
one. [fw1](../../skychart/fu_config_chart.lfm:416) explicitly has Tag 1.
[FWExit](../../skychart/fu_config_chart.pas:929) routes updates by the sender's tag;
changing it changes the field that is updated, and the subsequent
[display refresh](../../skychart/fu_config_chart.pas:519) uses the original field
association. Use fw0 with its original omitted Tag, or use fw1 for the explicit
Tag 1 case. Any deliberately modified-tag probe needs a separate synthetic-case
label. Preserve all 147 inventory entries and their omission distinctions.

An editorial source-link correction is also advisable: the
[float-formatting paragraph](enhedits.md:167) points to a format-property setter;
the direct formatting evidence starts at
[the formatter](../../skychart/component/enhedits/enhedits.pas:674).
The prose's formatting mapping is accurate; this link issue does not add another
failed acceptance check.

## Remaining runtime acceptance gaps

- Original opaque artifacts and a suitable isolated recording environment are
  prerequisites. No original-runtime cases have been executed. R01–R14, including
  R13A–R13C, need explicit case expansion and planned/executed/failed/missing
  counts; an unavailable artifact or probe must produce a blocked/unsupported
  record with a reason.
- Measure actual inherited LCL defaults/types, target numeric storage and
  precision, locale parsing, overflow/special values, formatting/rounding bytes,
  and errors. Source-declared view thresholds are not measurements of the
  target's full floating-point capacity.
- Record retained-number effects both with and without numeric observers. In
  particular, a range-limited Value result must not be assumed to be the number
  subsequently exposed by a formatting operation. Measure focus/selection,
  notifications, same-text suppression, reentrancy, clipboard/IME behavior,
  read-only/disabled/length handling and actual event order/counts.
- Load, bind and round-trip all 147 original resource instances, separately from
  caller initialization; also record the six dynamic calendar/time edit roles.
  Apply F1 before using the caller recipes as an original baseline. Static text
  agreement establishes neither successful form streaming nor caller execution.
- A future authorized suite must provide pinned container packaging and
  dependencies, explicit failures for missing results, and lint/format/type/test
  gates. Use docker-compose where Compose is needed. Target priority remains
  macOS, Linux, web, WSL for Windows, Microsoft Windows, Android where supported;
  container observations do not establish macOS widgetset acceptance.
- Original-versus-replacement comparison and delivery acceptance remain separate
  work. This source-comparison review provides no runtime or deployment approval.
