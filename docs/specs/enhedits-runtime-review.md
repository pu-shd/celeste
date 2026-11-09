<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent clean-room H1 runtime evidence review

Reviewed 2026-11-08 for pu-shd/cartes#20, T6.1, in a fresh reviewer process
separate from the prior authors and reviewers. **Bounded document verdict: FAIL —
16 PASS, 2 FAIL, 4 PENDING; 22 checklist items.** Two document corrections are
required below. The frozen macOS observations remain usable; neither correction
is an observed component-test failure. **Full T6.1/task acceptance remains PENDING.**

Evidence was restricted to [enhedits.md](enhedits.md),
[enhedits-runtime.md](enhedits-runtime.md), the four historical
[usage](enhedits-review.md), [API](enhedits-api-review.md),
[final](enhedits-final-review.md) and [scoped](enhedits-scoped-review.md) reviews,
and the three JSON files below. Historical verdicts were read as context, not
inherited as this review's results. Original component implementations, linked
source references, other checkouts, history, secrets, environment files and
Keychains were not read. No application/Pascal code, recorder, build, workflow,
contact or release operation was executed; no commit or push occurred.

Independent metadata code used Python pathlib/json/hashlib through
`/Users/bino/Downloads/cartes/.venv/bin/python`. It launched no external subprocess.
Only this review file was written. No implementation, test file, Dockerfile or CI
change is delivered under this document-only scope. Metadata assertions emitted
explicit results; they are neither a runtime rerun nor a shipped runtime suite.

The reviewed specification SHA-256 is
`f6b42f23497c57eec95ec3f6f8de01b69311b566f2af75aa7d10a2c88ba7d035`;
the reviewed runtime addendum SHA-256 is
`3fcbd57edfb23cbdcb32e4db5255449712ec384c61cc67cf73e60445cc7174a4`.

| Frozen evidence | Independently recomputed whole-file SHA-256 |
| --- | --- |
| [inputs.json](../../tests/edits/inputs.json) | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| [ui-manifest.json](../../tests/edits/ui-manifest.json) | `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db` |
| [original-aarch64-darwin.json](../../tests/edits/original-aarch64-darwin.json) | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |

These match all three addendum digests. The oracle's input and UI-manifest digest
references match the actual bytes. All three recorded original-source hashes match
the addendum's table as metadata; the corresponding source files were not opened
or hashed by this reviewer.

| Bounded checklist | Result | Finding |
| --- | --- | --- |
| 1. Review evidence boundary | PASS | Only permitted documents and frozen JSON supplied inspected evidence; historical source-access accounts are not independently authenticated. |
| 2. Copied-expression screen | PASS | No implementation excerpt, executable expression or pseudocode transcription identified in either specification document. API declarations, numeric facts, mathematical relations, finite input tuples and observation sequences are legitimate compatibility descriptions. No source comparison was performed, so this does not authenticate sentence provenance. |
| 3. Implementation independence | PASS | No private layout, parser algorithm, helper decomposition or replacement implementation is prescribed. Getter effects and event sequencing describe observable distinctions. |
| 4. Artifact identities | PASS | All three file digests and both oracle digest references agree; recorded source hashes are accurately transcribed. |
| 5. Schema and measured identity | PASS | Input/UI schema versions are 1; input/oracle revisions are H1; oracle has no schema_version. original_recording is true, platform is macOS-arm64, measured Extended/Real sizes are both 8. Float/Long snapshots report Double/LongInt. Other width statements are declaration/reference facts, not additional sizeof measurements. |
| 6. Case, fixture and operation completeness | PASS | 1695 unique ordered input IDs equal oracle IDs; planned/completed are 1695. All 3561 fixtures and 14164 ordered step/result entries align, with no missing output. Snapshot labels, acknowledgment indices, get properties and observed status agree. Runtime checks=36592, failures=0 and result=pass are recorded oracle fields, not counts of assertions rerun here. |
| 7. Family, locale and serial accounting | PASS | All 19 family totals and A/B splits match the table below. Every family's serials cover 1 through its total without gaps; full IDs carry H1/family/locale/four-digit serial. |
| 8. Direct inventory and configured-range coverage | PASS | Exactly 83 Float, 64 Long and 40 MouseUpDown controls; 187 unique resource/name pairs in 16 resources, numeric subset in 15. Each locale's resource cases matches the inventory in order. All 147 numeric setup configurations, including duplicate configuration multiplicities, have five candidates and three independent Value/Text/AsString fixtures; all 40 arrow setups have two endpoint-direction cases. |
| 9. Application UI roots | PASS | Exactly 70 unique manifest paths, each represented once per locale; input paths and observed classes match. All 140 snapshots report resource_loaded and lifecycle_quiesced_after_stream true. Tf_chart and the cited first/last form/resource IDs agree. No component count is emitted. Repository-wide completeness and resource hashes cannot be re-audited without opening excluded resources; coverage is exact relative to the frozen manifest. |
| 10. Parsing and sign coverage | PASS | All 22 literals per numeric class and locale, companion AsString fixtures and cited parse IDs agree. Positive, negative and zero inputs are present for both classes/locales. Dot/comma, whitespace, exponent, invalid and hexadecimal examples agree byte-for-byte. A/B are separator-protocol labels, not OS locale identities. |
| 11. Overflow and precision | PASS | Cited limits IDs agree: integer wrap, 256 nines returning zero, +Inf, underflow-to-zero, and both precision examples. Contrary observations are retained without imposing zero fallback on every overflow. |
| 12. Range-summary path specificity | FAIL | Equal/reversed cases exist and bounds are retained, but the reversed-bounds prose omits the input-path qualification needed for its multi-fixture case IDs. AsString followed by Value differs from Text/Value followed by Value; correction F2. |
| 13. Getter text and retained-number effects | PASS | All requested numeric snapshots preserve text_hex in text_after_read_hex. Retained pairs show 7 versus 10, 10 versus 42, 7 versus 42, and 7.0 versus 42.0 as cited; unchanged settings preserve 42. Numeric observers are explicitly nonpassive. |
| 14. Convenience API | PASS | Integer/Word/Byte and Double/Single/Real fixtures support every stated retained-value, sampled-limit, single-precision rendering and unrestricted-write example. These establish sample outcomes, not a complete RTTI or representable-range proof. |
| 15. Format and negative-zero examples | PASS | All format table IDs/configurations/text match. Negative-zero setup changes from an alternate Decimals setting after the getter to the advertised 0/1/2/4 target. Text and serialized numeric zero lose the minus; no sign-bit measurement is claimed. |
| 16. Edit events, state and data contract | PASS | Same-text/value cases accumulate one change; ordering cases have the stated intermediate texts. State cases have eight fixtures each and retain the cited programmatic text/overflow result. Operation vocabulary is exactly set/get/snapshot/associate/wheel. All 9909 hex fields are lowercase valid byte encodings. Conditional value fields, JSON types, cumulative event lists and documented event grammar agree. |
| 17. Wheel defaults, stepping and permission | PASS | Constructor defaults, all 12 wheel tuples per locale, state/associate/modifier cases and all 12 permission combinations match. Final Positions 14 and -4 are actual snapshots. Veto suppresses click, callback write-to-7 persists, and outgoing Handled equals incoming Handled. Direction/button ordinals and cited event order agree. Physical delivery is not inferred. |
| 18. Supplied provenance attribution | FAIL | The addendum says “The owner supplied” the environment. The current instruction identifies these build fields as orchestrator-supplied evidence, not an owner message; correction F1. |
| 19. Linux original measurements | PENDING | No Linux artifact or measurement is among the permitted evidence; no Linux pass claimed. |
| 20. CI and container test delivery | PENDING | No CI run, lint/format/type result or containerized test delivery was inspected or executed. Future Compose invocation remains docker-compose. |
| 21. Owner physical UI observations | PENDING | Owner-only and unrun: physical input, key/paste/IME, beep, focus/selection, autorepeat, wheel propagation and DPI behavior. H1 does not invoke internal exit validation. |
| 22. Replacement and remaining integration acceptance | PENDING | No replacement exists. Equivalence, full live initialization/caller effects, safe callback invocation, round-trip resources and remaining T6.2 acceptance are not established by quiesced root streaming. B1 is UNAPPROVED and UNEXECUTED, neither a mandatory gate nor a waiver. |

The family census was recomputed from actual IDs, rather than trusting the
input families object or addendum table. Both agree:

| Family | A | B | Total |
| --- | ---: | ---: | ---: |
| construct | 3 | 3 | 6 |
| parse | 44 | 44 | 88 |
| writes | 13 | 13 | 26 |
| range | 18 | 18 | 36 |
| retained | 32 | 32 | 64 |
| limits | 14 | 14 | 28 |
| ordering | 6 | 6 | 12 |
| events | 2 | 2 | 4 |
| state | 6 | 6 | 12 |
| views | 2 | 2 | 4 |
| format | 18 | 18 | 36 |
| forms | 70 | 70 | 140 |
| resources | 187 | 187 | 374 |
| mouse-construction | 1 | 1 | 2 |
| mouse-wheel | 12 | 12 | 24 |
| mouse-state | 6 | 6 | 12 |
| used-range | 735 | 0 | 735 |
| mouse-range | 80 | 0 | 80 |
| mouse-permission | 12 | 0 | 12 |
| **Total** | **1261** | **434** | **1695** |

The independent alignment checks covered 3863 snapshots. The addendum's examples
were checked against both their inputs and observed outputs, including their exact
case IDs and relevant fixtures, rather than interpreting case presence as success.
An initial configuration checker incorrectly assumed used-range groups followed
inventory order; comparison by configuration multiplicity resolved that assumption.
A subsequent overbroad reversed-bounds assertion failed on AsString fixtures and
exposed F2; path-specific checks then matched every range fixture in both locales.
Neither failed assertion was counted as a passing check or an original runtime failure.

**F1 — Correct the provenance attribution.** In the addendum's “Evidence boundary
and identity” section, replace the owner attribution with orchestrator-supplied
provenance. The supplied build is candidate c36 (addendum spelling 4.3-5054-c36),
source `7fbcc3b520b35629404dbc3257c5d01183e81ecc`, built in this repository's pinned
macOS 27.2 arm64 VM with FPC 3.2.3 and Lazarus
`62c14a4d18c81f222127d42ce9b89b922c63fcbf`. These fields are supplied evidence,
not facts independently recovered from JSON. The original 1695-case / 36592-check /
0-failure summary is present in JSON. The second fresh process's exact comparison,
38289 checks / 0 failures, is supplied recording provenance only; there is no second
comparison artifact here and this reviewer did not rerun it.

The addendum also describes normal fetch/build/native validation passing, VM-log
extraction markers and exact recorder/comparison commands. Those assertions cannot
be verified from the permitted JSON. Keep them explicitly attributed to their
recording source or unverified operator protocol; the current build-fields message
alone does not prove a broader native-validation pass. The same limitation applies
to actual separator installation timing, fixture-isolation mechanics and unchanged
original-unit execution: JSON records stimuli/results and source identities, not an
audit of the executing harness. Observed decimal bytes support the stated A/B
behavior, but do not authenticate hidden setup. None of these limitations requires
access to prohibited source or execution during this review.

**F2 — Qualify the reversed-bounds observation by fixture path.** In the addendum's
“Public surface and observed edit behavior” table, restrict “inputs 0 and 5 return
10, input 11 returns 1; text stays unchanged” to Text/read-Value and
Value-write/read-Value fixtures. Add the separate AsString outcome:

| Bounds 10/1; AsString input | Stored text | Following Value result |
| --- | --- | --- |
| 0 or 5 | `10` | `1` |
| 11 | `1` | `10` |

For example, `H1/range/A/0007` fixture 1 (zero-based) assigns AsString `0`,
records text hex `3130` (`10`), and records Value `1`; fixture 0 instead retains
text `0` and returns `10`. Cases `H1/range/A/0008`–`0009` and Float
`H1/range/A/0016`–`0018` show the corresponding distinction, as do their B
counterparts. Getter text itself remains unchanged in every path. This correction
preserves frozen results and prevents an implementer from treating all three
fixtures under an ID as interchangeable.

No copied implementation expression was identified within the permitted material.
The combined documents cover the usage API, original parsing/range observations,
formatting and measured change/permission/click events. Exit/key behavior remains
explicitly static expectation or owner-only unrun work. The review imposes no new
opaque-binary-only restriction: compiling/linking the **UNCHANGED pinned original
units** inside the authorized isolated VM/container is expressly permitted; opaque
artifacts are optional. No replacement or recreated logic may stand in for original
observations.

The user's acceptance target is a reviewed usage specification with recorded
original parsing/range behavior. H1 supplies bounded macOS evidence toward that
target; the two document corrections prevent an unconditional addendum PASS today.
Linux and CI remain pending, and an intentionally macOS-scoped evidence review does
not constitute full task acceptance. No B1 draft case or owner manual observation
is silently passed, waived or promoted to a new mandatory gate. Historical reviews
remain untouched.
