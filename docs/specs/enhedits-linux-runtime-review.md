<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# T6.1 independent Linux H1 specification review

**PASS — 16 PASS, 0 FAIL, 0 PENDING; 16 review checks.** Approve the
corrected unified implementation specification formed by [the static spec](enhedits.md),
[the Mac runtime spec](enhedits-runtime.md) and [the Linux addendum](enhedits-linux-runtime.md)
for the automated public API H1 scope. No blocking factual or specification defect
was found. This is specification approval, not replacement equivalence or final
T6.1/T6.2 acceptance.

This fresh reviewer read only those three documents and
`tests/edits/{inputs.json,ui-manifest.json,original-aarch64-darwin.json,original-aarch64-linux.json}`.
Inspection used text reads and Python pathlib/json/hashlib metadata processing.
No component implementation, other checkout, Git history, linked review, logs,
secrets or network was inspected. No application/code execution, tests, builds,
Git mutation, release action or workflow invocation occurred. Only this review was
written. Historical review verdicts and source-derived declarations are inherited
context reported by the permitted specs, not independently re-audited sources.

| Check | Verdict | Finding |
| --- | --- | --- |
| 1. Artifact identity | PASS | All four whole-file SHA-256 values match the Linux and Mac specifications; exact values below. |
| 2. Metadata identity | PASS | Input/UI schema 1, H1 revisions, original_recording true, and both embedded input/UI digests agree. All three recorded source path/hash pairs agree with both runtime specs; source bytes were not read or rehashed. |
| 3. Platform facts | PASS | Linux-aarch64: 1695 planned/completed, 36598 checks, 0 failures, pass. macOS-arm64: 1695 planned/completed, 36592 checks, 0 failures, pass. Both record Extended/Real sizes 8/8. |
| 4. Cross-platform comparison | PASS | All 1695 parsed case objects are exactly equal, preserving array order, field presence, types, text and events. Only platform and checks differ at the top level. This proves equality of supplied observations, not fresh execution or other-platform equivalence. |
| 5. Complete accounting | PASS | 1695 unique ordered IDs align with both oracles; all 19 family totals match inputs. Every fixture and step/result length aligns: 3561 fixtures, 14164 entries, 3863 snapshots. Non-snapshot acknowledgments report observed with matching operations. |
| 6. Locale coverage | PASS | A/B totals are 1261/434; continuation serials and separator-sensitive results agree. B construction retains literal dot text 0.0. No named OS locale or unmeasured locale support is inferred. |
| 7. Resource coverage | PASS | Each locale covers all 187 inventory path/name identities with matching result classes: 83 Float, 64 Long, 40 MouseUpDown across 16 resources. The 735 used-range and 80 mouse-range cases match the declared families. |
| 8. Root coverage | PASS | Each locale's 70 root paths match the UI manifest in order. All 140 snapshots report resource_loaded and lifecycle_quiesced_after_stream true. No component counts, live initialization, safe caller invocation or save/reload success are inferred. |
| 9. Useful API completeness | PASS | Together the specs describe ancestry, exact custom declarations/visibility/defaults, enums, inherited used surface, Text/Value/AsString, all six convenience views, bounds, formatting, state, notifications, resource requirements and the installed wheel binding. H1 exercises the numeric views in both directions; declaration context is kept separate from runtime/RTTI claims. |
| 10. Parsing and precision | PASS | Cited parse/limits cases support whitespace, hex, separators, invalid fallback, signed overflow, infinity/underflow and differing read/write precision strings. Display strings do not establish binary bits or universal grammar. |
| 11. Range paths | PASS | used-range/A/0001 distinguishes retained 99/read 100 from AsString text 100. Reversed 10/1 cases preserve Text/Value inputs 0,5,11 with reads 10,10,1; AsString stores 10,10,1 with subsequent reads 1,1,10. Equal-bound examples also agree. |
| 12. State, formatting and events | PASS | Retained-state, format, ordering, views, events and state examples agree. Numeric getters can affect later formatting; read_value false omits numeric reads in every numeric snapshot. Repeated same text yields one cumulative change; programmatic MaxLength/ReadOnly/Enabled results imply no physical-input result. |
| 13. Wheel behavior | PASS | Exact cases support sign-only steps including zero delta, endpoint clicks, wrap final Positions 14/−4, permission-before-click, veto and callback mutation, unchanged Handled, association and direct invocation under disabled/hidden states. Physical dispatch is not claimed. |
| 14. Clean-room expression | PASS | The Linux addendum presents public stimuli/results and evidence-consumption rules; no implementation listing, private layout or prescribed internal algorithm appears. API identifiers, exact observable bytes and source identities are necessary facts. This is a document-content assessment, not a source-comparison or legal originality certification. |
| 15. Attribution | PASS | Build/toolchain, source revision, CI, repeat-process results and unchanged-source claims are explicitly external provenance. Artifact metadata does not authenticate those claims. This reviewer inspected no logs. |
| 16. Scope and historical status | PASS | Earlier Linux/CI pending language is historical; corrected reversed-bound and provenance wording is coherent. Historical failures are not erased. B1 and physical manual tests do not block approval of this automated H1 specification. |

Exact frozen identities, independently recomputed:

| File in tests/edits | SHA-256 |
| --- | --- |
| inputs.json | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| ui-manifest.json | `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db` |
| original-aarch64-darwin.json | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |
| original-aarch64-linux.json | `d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2` |

The orchestrator reports Linux CI **42556121738**, original **1695/36598/0**,
fresh repeat **1695/38295/0**, identical case arrays and unchanged original source
hashes; it also reports Mac **c47 frozen comparison 38295/0**, with the **c36 oracle
unchanged**. These are attributed external facts, not independently verified runs.
The supplied frozen files corroborate the original summaries and cross-platform
case equality; the Mac identity matches the documented c36 hash. They contain no
fresh-repeat or c47 comparison artifact. The addendum's further source/toolchain
and harness-change details likewise remain attributed provenance. Check-count
increases add no behavioral cases.

No correction is requested. Replacement comparisons, packaging/CI delivery and
remaining integration acceptance stay separate work. Unrun keyboard, paste/IME,
focus/selection, beep, autorepeat, physical wheel/DPI and internal exit-validation
measurements remain explicit limits; historical B1's 2075 cases remain unapproved
and unexecuted. Neither is counted as a pending prerequisite for this scoped
specification approval. Existing acceptance gates remain intact.
