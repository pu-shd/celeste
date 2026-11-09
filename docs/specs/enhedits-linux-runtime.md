<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# T6.1 Linux H1 original runtime observations

The frozen Linux ARM64 H1 oracle records **1695 completed cases, 36598 checks,
0 failures, result `pass`**. Metadata inspection found **all 1695 case objects
exactly equal to the frozen macOS oracle**, including ordered observations, events,
types and field presence. These are original-control observations useful for an
independent clean-room implementation; they do not establish replacement equivalence
or final T6.1 acceptance.

## Evidence boundary and provenance

This separate specification author read only [enhedits.md](enhedits.md),
[enhedits-runtime.md](enhedits-runtime.md),
[enhedits-runtime-correction-review.md](enhedits-runtime-correction-review.md), and
the four JSON files below. Only this document was written. Inspection used text
reads and Python pathlib/json/hashlib metadata inspection. No original implementation
files, other checkouts, Git history, logs, secrets or network were inspected; no
application code, recorder, builds, tests, Git mutations or workflows were executed.
Descriptions below state public observations, without implementation expressions
or a prescribed internal algorithm.

**Orchestrator-supplied provenance**, not independently inspected logs: source
`b6f721f7b78a48ba0e51b8ba3cd50127819d302a`, full CI **42556121738 passed**;
isolated Linux ARM64 with pinned **FPC 3.2.3 / Lazarus 4.8**. The reported raw
original run was **1695/36598/0**, and its fresh-process repeat **1695/38295/0**
(cases/checks/failures), with all case objects checked for exact equality. The
orchestrator reports six added harness paint-quiescence assertions and no changes
to original controls, numeric listeners or wheel handlers. The increase in check
count is not additional behavioral case coverage.

The orchestrator also reports macOS **c47 original 36598 / repeat 38295 /
frozen comparison 38295 checks, all 0 failures**, with existing **c36 frozen Mac
bytes unchanged**. These c47 totals are separate provenance: the frozen Mac JSON
still records **36592 checks**, not 36598. The earlier runtime addendum's Linux/CI
pending statements describe its earlier evidence stage. This document adds the
Linux artifact and supplied run provenance without rewriting historical verdicts.

## Exact frozen evidence

Whole-file SHA-256 values independently recomputed from the permitted files:

| File | SHA-256 |
| --- | --- |
| [inputs.json](../../tests/edits/inputs.json) | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| [ui-manifest.json](../../tests/edits/ui-manifest.json) | `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db` |
| [original-aarch64-darwin.json](../../tests/edits/original-aarch64-darwin.json) | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |
| [original-aarch64-linux.json](../../tests/edits/original-aarch64-linux.json) | `d8f43e28debe30ca6eba44fcbe11dba04b4a369e660dbc72f0835bd8f5b10de2` |

The Mac hash matches the previously documented frozen identity exactly. Both
oracles reference the input and UI digests above, revision `H1`, and
`original_recording: true`. Input/UI schema versions are 1; the oracle has no
separate schema-version field. Input metadata records these original-source
identities; no source file was opened or rehashed here:

| Recorded path | Recorded SHA-256 |
| --- | --- |
| `skychart/component/enhedits/enhedits.pas` | `5237711cd558de58b157ed0c36f96f403c7ad0a6c94dbd8160b4ffc716a88fce` |
| `skychart/component/enhedits/enhedit.pas` | `d052801d98e2ced53c0563f9fcf20e86876e4198ee5313abcadfaaf92ded93ce` |
| `skychart/component/radec/cu_radec.pas` | `7df7e203f7f6d74b4fd6be6923b4a1d649ff13f6e11f9d75a6350a4ca43be4b3` |

## Platform comparison and coverage

| Frozen field | Linux | macOS |
| --- | --- | --- |
| `platform` | `Linux-aarch64` | `macOS-arm64` |
| `sizeof_extended`, `sizeof_real` | 8, 8 bytes | 8, 8 bytes |
| `planned`, `completed` | 1695, 1695 | 1695, 1695 |
| `checks`, `failures`, `result` | 36598, 0, `pass` | 36592, 0, `pass` |
| `cases` | All 1695 objects equal across platforms | Same |

Only `platform` and `checks` differ at the top level. No platform-specific API
outcome difference appears in these vectors; this does not establish equivalence
for unmeasured interactions or other toolchains/architectures. In particular,
8-byte Extended/Real observations do not imply x86 extended precision.

Metadata alignment explicitly passed: 1695 unique input IDs match both oracle ID
sequences; fixture counts and each fixture's step/result lengths match. Linux has
**3561 fixtures, 14164 step/result entries and 3863 snapshots**. Coverage includes
70 UI roots in both locales (140 cases), 187 direct controls in both locales
(374 cases), 735 used-range cases and 80 mouse-range cases. The direct inventory
is 83 Float, 64 Long and 40 MouseUpDown controls. All 140 root snapshots record
`resource_loaded: true` and `lifecycle_quiesced_after_stream: true`, for example
`H1/forms/A/0001`. Root snapshots do not emit component counts or establish full
live application initialization, callback integration or resource round trips.

Locale A denotes dot decimal/comma thousands; B denotes comma decimal/dot
thousands, as described by the existing runtime addendum. These are separator
configurations, not named OS locales. H1 has 1261 A and 434 B cases. B serials
continue after A within families; do not infer B IDs by merely replacing A.

## Measured API examples

Every example below is present in the Linux frozen results and equal in the Mac
results. IDs are exact; text is decoded for readability. The JSON's hex bytes and
ordered fixture steps remain authoritative. The static specification supplies
declaration context, rather than additional Linux runtime measurements.

| Public operation / edge | Observed outcome | Case IDs |
| --- | --- | --- |
| Construction | Right text empty; Long `0`, bounds 0/0; Float `0.0`, bounds 0/0, Decimals 1, Digits 12, format 0. B Float also starts with dot `0.0`. | `H1/construct/A/0001`–`0003`; `H1/construct/B/0006` |
| Long Text then Value read | `+1` and leading-space ` 1` give 1; trailing-space `1 ` gives 0; `$FF` and `0xFF` give 255; decimal `1.25` gives 0. Text remains unchanged by the getter. | `H1/parse/A/0005`, `0010`, `0011`, `0022`, `0008`; `H1/limits/A/0004` |
| Float separator sensitivity | A `1.25` gives `1.25`, A `1,25` gives 0; B dot input gives 0, B comma input gives numeric string `1,25`. | `H1/parse/A/0030`, `0031`; `H1/parse/B/0074`, `0075` |
| Float grammar samples | `1e3` gives 1000, `1E-3` gives 0.001; `1,234.5` and `1.234,5` give 0 in A. A thousands setting does not imply acceptance of grouped text. | `H1/parse/A/0042`, `0043`, `0040`, `0041` |
| Invalid Text versus AsString write | Empty, lone minus and `abc` read as 0 while Text is preserved; companion AsString writes replace the input with formatted zero. | `H1/parse/A/0001`, `0012`, `0015`, `0023`, `0034`, `0037` |
| Long overflow samples | `2147483648` reads −2147483648; `-2147483649` reads 2147483647. AsString stores those resulting decimal strings. A 256-digit all-nine string instead gives 0. | `H1/limits/A/0001`–`0003` |
| Float extreme magnitudes | `1e4932` and `1e4933` give `+Inf`, including AsString text; `1e-4932` and `1e-4933` give 0. | `H1/limits/A/0009`–`0012` |
| Precision / formatting distinction | Text `9007199254740993` reads `9.00719925474099E15`; AsString writes `9.00719925474E15`. These strings do not measure stored binary bits. | `H1/limits/A/0013` |
| Bounds 100..500, candidate 99 | Value and Text writes retain `99`, following Value returns 100; AsString write stores `100`. | `H1/used-range/A/0001`, three fixtures |
| Equal bounds 5/5 | Candidates 0 and 11 remain permitted by Value reads; Hint empty. This does not measure exit validation. | `H1/range/A/0004`, `0006`, `0013`, `0015` |
| Retained numeric state | Value 7, Text `42`, changed MaxValue 10 gives text `7`; inserting a Value read before the bound change gives `10`. | `H1/retained/A/0005`, `0006` |
| Retained float formatting | Value 7, Text `42`, changed NumericType ntFixed gives `7.0`; an intervening Value read gives `42.0`. | `H1/retained/A/0025`, `0026` |
| Convenience reads | Blank/minus after Value 7 yields retained 7; an intervening Value read makes the subsequent view 0. AsInteger accepts −32768/32767, rejects outside samples to 0; AsWord 65535/65536 gives 65535/0; AsByte 255/256 gives 255/0. | `H1/views/A/0001`; floating retained-state counterparts in `H1/views/A/0002` |
| Float formatting samples | General Digits 2, Value 123.45 stores `1.2E2`, then Value reads 120; Fixed Decimals 0 formats −2.5/12.5 as `-3`/`13`; Exponent Digits 12, Decimals 1 formats 2000.5 as `2.00050000000E+3`. | `H1/format/A/0004`, `0008`, `0009`, `0013` |
| Repeated notifications | Text `12` twice, then Value 12 twice accumulates only one change event. | `H1/events/A/0001`, `0002` |
| Programmatic state | MaxLength 2 retains Long Text `1234567890123` in full; Value reads 1912276171. ReadOnly/disabled fixtures also retain programmatic assignments. | `H1/state/A/0001`–`0006` |

Reversed bounds require path-specific outcomes. With MinValue 10 then MaxValue 1,
both Long and Float retain bounds 10/1 and Hint `10..1`:

| Candidate | Text or Value write: stored text / following Value | AsString write: stored text / following Value |
| --- | --- | --- |
| 0 | `0` / 10 | `10` / 1 |
| 5 | `5` / 10 | `10` / 1 |
| 11 | `11` / 1 | `1` / 10 |

Cases: `H1/range/A/0007`–`0009`, `H1/range/A/0016`–`0018`;
B counterparts `H1/range/B/0025`–`0027`, `H1/range/B/0034`–`0036`.
Every following getter preserves the stored text. The prior correction review's
F1/F2 scoped PASS remains distinct from full acceptance.

## Installed wheel binding

These observations concern programmatic invocation of the installed public wheel
binding. They do not establish physical OS wheel delivery.

| Operation | Observed outcome | Case IDs |
| --- | --- | --- |
| Fresh MouseUpDown | Position 0, Min 0, Max 100, Increment 1, Wrap false, Thousands/ArrowKeys true, Tag 0, no Associate, wheel bound, no events. | `H1/mouse-construction/A/0001` |
| Position 5 in 0..10 | Deltas −240/−1 give 4; 0/1/240 give 6. Magnitude does not multiply steps. | `H1/mouse-wheel/A/0001`–`0005` |
| Endpoint or Increment 0 | Position unchanged, permission and click still recorded. | `H1/mouse-wheel/A/0006`, `0007`, `0012` |
| Wrap true | Increment 3: 9 increasing gives 1, 1 decreasing gives 9. Increment 15: 10 increasing gives **14**, 0 decreasing gives **−4**. These are final Positions. | `H1/mouse-wheel/A/0008`–`0011` |
| Permission and veto | Allowed decrement sees proposed 4/current 5, then click at 4. Veto retains 5 without click; setting Position 7 then vetoing retains 7 without click. Incoming Handled remains unchanged for both boolean values/directions. | `H1/mouse-permission/A/0001`–`0012` |
| State / association | Disabled or hidden direct-binding invocation still increments; associated ordinary edit becomes `6`; ArrowKeys false and Shift/Ctrl samples also increment. | `H1/mouse-state/A/0001`–`0006` |

For example, `H1/mouse-wheel/A/0001` records
`changing-ex:4:2:5` then `click:1:4`. Increment samples use direction ordinal 1
and button ordinal 0; decrement uses 2 and 1. Preserve callback order and observed
final positions rather than assuming every operation clamps into bounds.

## Evidence consumption and remaining limits

Use the exact ordered input fixtures and their `set`, `get`, `snapshot`,
`associate`, `wheel` operations. Snapshot `read_value: false` deliberately omits
a numeric read: inserting one can change later observable state. Preserve numeric
strings, field presence, JSON types, array/event order and text hex bytes; for
example `312e3235` is `1.25`, while `312c3235` is `1,25`. Edit event lists are
cumulative and use `change:<class>:<text hex>`. JSON object ordering/whitespace is
not behavioral evidence; the hashes additionally pin exact artifact bytes.
Missing or mismatched observations are gaps or failures, never silent success.

This author performed metadata inspection only, not runtime validation or
independent authentication of execution provenance. Historical failed reviews and
builds remain retained; the scoped correction PASS does not overturn them.
**Final reviewed frozen comparisons and CI remain required** despite the supplied
successful run provenance. Replacement implementation/comparison, containerized
test delivery, lint/format/type gates and remaining integration acceptance are
separate work; this document adds no code, tests or Dockerfiles.

**B1's 2075 cases remain unapproved and unexecuted. Physical keyboard, paste, IME,
focus/selection and manual GUI tests remain unrun.** H1 does not measure internal
exit validation, beep, autorepeat, physical wheel/DPI behavior or full live caller
effects. No acceptance, issue closure, waiver or further execution authorization
is claimed.
