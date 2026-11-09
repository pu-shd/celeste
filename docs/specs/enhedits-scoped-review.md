<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Independent scoped enhedits specification review

Reviewed 2026-11-08. **STATIC: PASS — 15 PASS, 0 FAIL, 15 checks.**
**Task #20 runtime acceptance: PENDING**, separately from the static verdict.
Executed runtime cases: **0**; measured results: **0**; observed runtime failures:
**0**. Task #20 cannot close until the required original-current-build observations
for all three controls and their review are present.

The reviewed [specification](enhedits.md) has SHA-256
`d0975f11cf2036d1baee1c9fc14a019711e00092147290baee2af640907fc51f`.
Evidence was limited to that file, the three historical reviews, original
declarations, caller/resource/package facts in this checkout, and public LCL
references. A fresh separate reviewer process independently examined the corrected
recipes and scope; separate read-only text-check processes checked inventories.
Historical reviews supplied context, not inherited PASS results. This is a scoped
document/declaration/caller review, not a fresh audit of every original numeric
implementation body or authentication of earlier authors' access histories.

Only this review file is delivered. No application/component execution, replacement,
harness, implementation or source excerpt, other checkout/history, commit/push,
workflow, external contact, credential/Keychain access or release operation formed
part of this review. Public documentation retrieval was the only external lookup.
The document-only instruction excludes shipping tests, Dockerfiles and CI changes;
the checks below are static document/resource checks, not a shipped runtime suite.

| Static check | Result | Finding |
| --- | --- | --- |
| 1. Evidence and historical boundaries | PASS | S expectations, U resource/caller facts and absent R measurements remain distinct. Historical failed reviews are preserved and do not certify this revision. |
| 2. Executable-expression screen | PASS | No executable expression, implementation excerpt, code block or pseudocode transcription was identified in the spec. API symbols, declared types, resource literals and test tuples describe compatibility facts. This limited screen does not certify the provenance of every sentence. |
| 3. Implementation independence | PASS | Observable operations and recording questions do not require private field layout, helper decomposition or an implementation algorithm. Retained-number and lock side effects are relevant observation constraints. |
| 4. Declared API and ownership | PASS | Numeric public/published types, enum order, ancestry and streaming-default directives match declarations. MouseUpDown is separately owned by cu_radec/radec and inherits its numeric surface from LCL; package boundaries and individual license attribution remain explicit. Effective linked-build metadata remains pending. |
| 5. fw0/fw1 correction | PASS | fw0 omits Tag; fw1 explicitly streams Tag 1. FWExit is installed without changing those tags and routes by sender Tag. R13B preserves default 0 versus explicit 1 and their corresponding field destinations. |
| 6. R08 negative zero | PASS | Alternate Decimals is established before Text and Value observation; the final change requests formatting at the advertised target 0/1/2/4. Parser retention of the sign and formatted bytes remain measurements. |
| 7. M09/M10 lock sequence | PASS | Parent setup and Value/Text observations precede requested lock assignment. Child/event-only observations protect each tested interval. Fresh kind, sequential reassociation/wheel, and isolated wheel branches distinguish recorder effects from caller-induced lock changes. |
| 8. Float/Long inventory | PASS | 147 controls: 83 Float, 64 Long, 15 resources, 73 rows. Classes, anchors, numeric/format/length/state/event/tag cells and omissions match; missing 0, extra 0, duplicate 0. |
| 9. Direct arrow inventory | PASS | All 40 arrows match: display 29, time 9, solar-system 1, main 1. Checked ranges, associates, tags, events, state, geometry and anchors match. The direct union is 187 controls in 16 resources. |
| 10. Transitive inventory | PASS | 33 TRaDec parents in five resources match kind/value/state/tag/event facts: 30 application parents imply 90 arrows; three demo parents imply nine. Direct plus dynamic arrows total 277 requested controls for the application, 286 including the demo. Resource unions are 18 and 19 respectively. These are construction counts, not measured allocations. |
| 11. Dynamic numeric roles | PASS | Calendar year/month/Julian and time hour/minute/second are six separately described caller-created roles. Their requested configurations agree with caller construction and do not inflate the 147 resource-instance count. |
| 12. Caller and binding boundaries | PASS | Original tags, year direction, simulation maximum order, script object aliases and DPI lock differences are preserved. The month/day DateChange signature discrepancy is explicit; unsafe binding and unreachable starting states must be blocked, never repaired into baseline success. |
| 13. Bounded matrix and identities | PASS | The 16 R rows total 1395 cases; 11 M rows total 680; combined B1 plan 2075. Explicit factors, ordered branches, locale rules, revisioned IDs, fresh fixtures and timeout rules bound the proposal. Operation subresults do not silently multiply case counts. The superseded Cartesian draft is unapproved history. |
| 14. Public actions and manual observations | PASS | Installed wheel-event invocation preserves the original binding; public client-event invocation measures caller policy. Neither establishes physical delivery, internal exit validation or focus behavior. Keyboard, paste/IME, beep, selection, focus, autorepeat and physical wheel/DPI observations are explicitly manual-only and unrun under this scope. |
| 15. Source gates and outcome accounting | PASS | Missing/unsupported/blocked outcomes cannot become passes. Opaque original artifacts and callable interfaces remain prerequisites. T6.2 still requires all application forms and value-parsing tests; replacement comparison, container/local/CI checks and target acceptance remain separate gates. No exhaustive Cartesian or additional manual product is imposed here. |

Read-only comparisons explicitly reported **187/187 direct controls**, **2791
checked inventory cells**, **40/40 arrow anchor records**, **33/33 transitive
parent configurations**, and **220/220 field/import/event-declaration records**
(187 direct controls plus 33 parents), with **0 final differences**. Declaration
checks establish handler names, not safe runtime event binding. Resource unions
15/16/18/19 and both B1 row totals were asserted with nonempty expected counts.
An initial supplemental checker treated property spelling case-sensitively and
reported four false Value differences; its corrected case-insensitive rerun passed.
That failed check was not counted as success or a component failure.

The precise historical corrections are now present:

- **R08 / final-review F1:** [the corrected vector](enhedits.md:942) prepares an
  alternate setting first, then applies the intended target after parsing negative
  zero. No sign preservation or rounding outcome is assumed.
- **M10 / final-review F2, also M09:** [the recipes](enhedits.md:981) and
  [lock discipline](enhedits.md:1017) put lock-resetting parent reads before the
  tested lock assignment. Isolated wheel input reapplies the requested lock;
  sequential reassociation retains and reports actual intervening state.
- **R13B / API-review F1:** [the recipe](enhedits.md:948) uses fw0 with its
  omitted/default Tag 0 and fw1 with explicit Tag 1. The resource/caller routing
  is retained without a synthetic tag mutation.

**Further required static corrections: none identified in this scope.** The
historical reviews retain their original verdicts. This static PASS accepts the
corrected specification and bounded proposal for the reviewed scope; it does not
approve execution, establish a runtime oracle, or certify replacement equivalence.

Public [TUpDown](https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tupdown.html)
and [TCustomUpDown](https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tcustomupdown.html)
references support the inherited range/position, increment, association and event
type names. [TComponent.Tag](https://lazarus-ccr.sourceforge.io/docs/rtl/classes/tcomponent.tag.html)
documents default zero. [TCustomEdit.OnChange](https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.onchange.html)
describes text-change notification. These public references do not identify the
application's linked LCL or establish its event counts. Individual Increment and
event-signature pages were unavailable during this review; no fresh confirmation
of their contents is claimed.

Runtime acceptance remains **PENDING by design** for original build identity,
parsing/ranges, formatting/precision/errors, inherited defaults, streaming/binding,
association and notifications. The 2075 cases are an **unapproved, unexecuted
proposal**, not measured passes or a newly frozen user acceptance total. Manual
observations remain separately unrun; existing requirements are preserved without
expanding the user stop condition. Future authorized test delivery still requires
pinned container packaging, explicit missing-result failures and the existing
lint/format/type/test gates, with `docker-compose` where used. Platform priority
remains macOS, Linux, web, WSL, Windows, Android where supported; Linux container
results cannot certify macOS. Original observations and their review are still
required before Task #20 can close.
