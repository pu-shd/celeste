<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# T6.1 independent F1/F2 correction review

Reviewed 2026-11-08 in a fresh independent reviewer process, separate from the correction author. **Scoped remediation verdict: PASS — 2 PASS, 0 FAIL for the two exact blocking corrections F1/F2.** Supporting reversed-bounds metadata checks: **36 PASS, 0 FAIL**. This closes those document corrections only; **full T6.1/task acceptance remains PENDING**.

Only [enhedits-runtime.md](enhedits-runtime.md), [enhedits-runtime-review.md](enhedits-runtime-review.md), [inputs.json](../../tests/edits/inputs.json) and [original-aarch64-darwin.json](../../tests/edits/original-aarch64-darwin.json) were read. Only this correction review was written. Python pathlib/json/hashlib supplied document and frozen-metadata inspection; external Python invocations used cartes.runner.SubprocessRunner argument lists through /Users/bino/Downloads/cartes/.venv/bin/python. Assertions emitted explicit PASS results; silence was not treated as success. No original implementation, other checkout, history, environment/secrets or Keychain was inspected. No application/Pascal code, recorder, build, runtime comparison, commit, push, CI or contact was executed. No implementation code or test/container/workflow change is delivered under this document-only scope.

The reviewed revised addendum SHA-256 is
`3a4528364421f5b5a53f2feea83c4b7f0fbd8db011722077e3cf6e1ff4270eae`.
The unchanged prior review SHA-256 is
`401bec8cb2193bcabe0c8d42b895d1756ae8f832efc5a00da411e388d455be5c`.

| Blocking correction | Result | Finding |
| --- | --- | --- |
| F1: supplied provenance attribution | PASS | The revised evidence, locale/protocol and invocation sections explicitly attribute environment, build/native validation, unchanged-source identities, extraction markers, commands, setup/isolation protocol and repeatability to the orchestrator's independently inspected VM log. They neither attribute these to the owner nor claim they were independently inferred from JSON or verified by this reviewer. |
| F2: reversed-bounds path specificity | PASS | The corrected observation table separates Text/read-Value and Value-write/read-Value from AsString-write/read-Value. All 36 affected fixtures agree with both frozen inputs and oracle outputs, including text before/after the getter. |

For F1, candidate **4.3-5054-c36**, source revision
`7fbcc3b520b35629404dbc3257c5d01183e81ecc`, **macOS 27.2 arm64 VM**, pinned **FPC 3.2.3** and Lazarus
`62c14a4d18c81f222127d42ce9b89b922c63fcbf`
are supplied toolchain/build provenance, not independently verified here. The oracle itself records original_recording true, platform macOS-arm64, planned/completed **1695**, **36592 checks, 0 failures**, result pass. Those fields were checked as metadata. The second fresh original comparison's **38289 checks, 0 failures** remains orchestrator-supplied inspected-log provenance; there is no second-comparison artifact among these four files. Neither original run was repeated here. The revised prose correctly distinguishes the JSON's recorded observations from authentication of the executing environment or hidden harness protocol.

For F2, the independently checked input/output mapping is:

| Bounds 10/1; input | Text or Value write: retained text | Following Value | AsString write: stored text | Following Value |
| --- | --- | --- | --- | --- |
| 0 | `0` | `10` | `10` | `1` |
| 5 | `5` | `10` | `10` | `1` |
| 11 | `11` | `1` | `1` | `10` |

The getter preserves the text in every path. Bounds remain 10/1 and Hint remains `10..1`. Coverage is **12 cases × 3 independent fixtures = 36 fixtures**, divided equally between locales A/B and Long/Float:

| Locale | Long case IDs | Float case IDs | Fixture results |
| --- | --- | --- | --- |
| A | H1/range/A/0007–0009 | H1/range/A/0016–0018 | 18 PASS, 0 FAIL |
| B | H1/range/B/0025–0027 | H1/range/B/0034–0036 | 18 PASS, 0 FAIL |

B family serials continue after A; these are the B counterparts of the requested A ranges. Each fixture check validated the kind, ordered MinValue/MaxValue/write/snapshot input sequence, matching operation acknowledgments, observer label, bounds, Hint, exact text_hex, text_after_read_hex and Value result. These are checks of frozen observations, not execution of component behavior.

Both independently recomputed whole-file identities equal the prior review and revised addendum:

| Frozen evidence | SHA-256 |
| --- | --- |
| inputs.json | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| original-aarch64-darwin.json | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |

The two hash checks passed; the oracle input-digest reference and recorded summary check also passed. Matching whole-file hashes establish that no input or oracle expectation changed relative to the frozen identities in the prior review. The UI-manifest digest remains recorded as `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db`; that file was outside this review's permitted reads and was not independently rehashed.

The corrected prose contains no identified copied implementation expression, implementation excerpt or algorithm transcription. API identifiers, finite numeric mappings, observation sequences and attributed invocation commands are permissible factual descriptions. No source comparison was performed, so this screen does not authenticate sentence provenance or implementation independence beyond the permitted prose.

Historical verdicts remain unchanged: the prior runtime review is **FAIL — 16 PASS, 2 FAIL, 4 PENDING; 22 checklist items**. Its 16 passing checks were **not rerun as a suite** and are not added to this review's remediation count. Its reported 3561 fixtures, 14164 step/result entries, 3863 snapshots and 9909 hex fields remain historical accounting, not fresh recounts here. As reported in the permitted documents, the static scoped review remains **15 PASS, 0 FAIL**, API review **FAIL (11/1)**, final review **FAIL (12/3)** and usage review its historical scoped PASS. Those historical files were not opened. This separate correction verdict does not rewrite any prior review.

Linux original measurements, CI lint/format/type validation and containerized test delivery remain pending. Future Compose invocation remains docker-compose. Replacement equivalence and remaining integration acceptance, including full live initialization/caller effects, safe callback invocation, resource round trips and remaining T6.2 work, are not established here. Physical keyboard/paste/IME, beep, focus/selection, autorepeat and wheel/DPI observations remain owner-only and unrun; H1 does not measure internal exit validation.

B1's **2075 cases remain UNAPPROVED and UNEXECUTED**, without a new mandatory draft gate or inferred waiver. No opaque-artifact restriction is imposed: unchanged pinned original units may be compiled/linked within a separately authorized isolated VM/container; opaque artifacts remain optional. This review grants no execution authorization. The F1/F2 remediation is accepted within this four-file correction scope; issue closure and full task acceptance remain pending.
