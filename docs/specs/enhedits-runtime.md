<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# T6.1 measured enhedits runtime evidence: H1

This measured evidence addendum records the **executed H1 manifest: 1695 cases,
36592 checks, 0 failures** on macOS arm64. A second fresh original process compared
every recorded observation: **38289 checks, 0 failures** (orchestrator-supplied
provenance from its independently inspected VM log). These are original-versus-original repeatability results. No replacement
exists yet. This document is **not final T6.1 acceptance**: a separate runtime review
and Linux/CI gates remain pending. **Linux measurements are pending.**

The independently reviewed [static specification](enhedits.md) and all its historical
reviews remain unchanged. Its statements that runtime results were absent describe
its authoring stage. The [scoped review](enhedits-scoped-review.md) reports 15 static
passes, 0 failures; the historical [API review](enhedits-api-review.md) remains FAIL
(11/1), and [final review](enhedits-final-review.md) remains FAIL (12/3). The earlier
[usage review](enhedits-review.md) retains its historical scoped PASS. None of these
is a review of this runtime addendum. **B1's 2075 cases remain UNAPPROVED and
UNEXECUTED**, with no passes or waivers inferred from H1. H1 is its own revisioned
measurement set, not completion of every B1 recipe.

## Evidence boundary and identity

This fresh separate specification-author correction process read only this addendum,
the independent runtime review, the static specification and the three JSON
evidence files linked below. Python
pathlib/json supplied document reads and metadata inspection; hashlib supplied file
hashes. No original component implementation, other checkout, Git history, secret,
environment file or Keychain was read. No application/Pascal code, original recorder,
build, test command, release stage, CI, commit, push or external contact was run by
this author. Only this document was written. No external subprocess was needed.

The orchestrator supplied provenance from its independently inspected VM log:
repository throwaway **macOS 27.2 arm64 VM**, pinned **FPC 3.2.3**, Lazarus commit
`62c14a4d18c81f222127d42ce9b89b922c63fcbf`, candidate **4.3-5054-c36**, source
revision **7fbcc3b520b35629404dbc3257c5d01183e81ecc**. The orchestrator independently
inspected the candidate c36 fetch/build/native automated pass, unchanged original
source identities, VM-log markers, the actual **1695 cases / 36592 checks / 0 failures**
line and the fresh-process **38289 checks / 0 failures** line. The exact build-log
path is `/Users/bino/cartes-work/sign/4.3-5054-c36/arm64/logs/build.log`; the native
report path is
`/Users/bino/cartes-work/sign/4.3-5054-c36/arm64/reports/native-candidate.json`.
The orchestrator's inspected-log provenance identifies extraction of the frozen JSON
between `CATOASTRO_EDITS_ORACLE_BEGIN` and `CATOASTRO_EDITS_ORACLE_END`.

These environment, build, unchanged-source, log, protocol and repeatability facts
are attributed to the orchestrator's inspection, not to the owner or independent
recovery from JSON. Neither this correction author nor the independent runtime
reviewer inspected those logs or the native report or reran the commands. The JSON
itself records H1, macOS-arm64, sizes, the 1695/36592/0 summary and input/manifest
digests; it does not independently authenticate the build environment or harness
protocol. No second-comparison artifact is among the permitted files.

Exact whole-file SHA-256 identities, computed from the supplied bytes:

| Evidence | SHA-256 |
| --- | --- |
| [inputs.json](../../tests/edits/inputs.json) | `4c5ecf5740af792edc088ac3bcb9e77f230b05a291f12903465fc7ee16675dd8` |
| [ui-manifest.json](../../tests/edits/ui-manifest.json) | `694711fb441460615783aea56dd1738a365725e8b72c49c9e00eb1d9351db1db` |
| [original-aarch64-darwin.json](../../tests/edits/original-aarch64-darwin.json) | `a700d2f785f34b8564a5f12bed725bcb52056029712fa7b20a550971c7697b5c` |

Input schema version is 1, revision **H1**; oracle revision is **H1**, with
`original_recording` true and `platform` exactly `macOS-arm64`. Oracle
`inputs_sha256` and `ui_manifest_sha256` match the table. The UI manifest has schema
version 1. The original-source identities below are recorded metadata in inputs.json;
the author did not open those sources or recompute their hashes:

| Original file | Recorded SHA-256 |
| --- | --- |
| `skychart/component/enhedits/enhedits.pas` | `5237711cd558de58b157ed0c36f96f403c7ad0a6c94dbd8160b4ffc716a88fce` |
| `skychart/component/enhedits/enhedit.pas` | `d052801d98e2ced53c0563f9fcf20e86876e4198ee5313abcadfaaf92ded93ce` |
| `skychart/component/radec/cu_radec.pas` | `7df7e203f7f6d74b4fd6be6923b4a1d649ff13f6e11f9d75a6350a4ca43be4b3` |

The oracle measures `sizeof_extended = 8` and `sizeof_real = 8` bytes. Float
snapshots expose `value_type` **Double**, integer snapshots **LongInt**
(`H1/construct/A/0002`, `H1/construct/A/0003`). Declared API widths from the static
specification remain distinct from these measurements: LongInt is signed 32-bit,
SmallInt signed 16-bit, Word unsigned 16-bit and Byte unsigned 8-bit. The ObjFPC
target's Integer is 32-bit; H1 contains no separate sizeof_integer measurement.
Double/Single convenience views are 64/32-bit floating types; the measured 8-byte
Real must not be confused with the narrower component acceptance threshold of
AsReal. Do not assume x86 extended precision on this arm64 target.

Locale **A** uses dot decimal and comma thousands, matching application configuration;
**B** uses comma decimal and dot thousands. These are explicit separator
configurations, not named OS locales. The orchestrator's inspected VM-log protocol
provenance states that separators are established before construction and remain
fixed within a case; JSON decimal bytes support the observed behavior but do not
independently authenticate installation timing or fixture-isolation mechanics. Numeric setter arguments are decimal strings with
locale-independent dot spelling; Text/AsString inputs preserve their literal bytes.
Recorded numeric strings can use the active locale (`1,25` in B). H1 has 1261 A
cases and 434 B cases; used-range, mouse-range and mouse-permission run A only.

## Executed manifest and accounting

Family totals count case IDs, not operations, fixtures or assertions. Each case
may contain multiple independent fixtures. The 1695 cases contain **3561 fixtures**.
All input IDs are unique and match oracle IDs in order; every fixture has a result.
The oracle reports planned = completed = 1695, checks = 36592, failures = 0,
result = `pass`. Missing cases, missing fixture output, malformed JSON, hash/revision
mismatch, unsupported/blocked results or failed comparison must be explicit failures
or gaps, never success inferred from silence. No such gap appears in this H1 file.
The second process's extra check count does not add cases or imply a replacement run.

| H1 family | A | B | Total | Measured scope |
| --- | ---: | ---: | ---: | --- |
| construct | 3 | 3 | 6 | Fresh Right/Long/Float construction |
| parse | 44 | 44 | 88 | 22 literal strings × Long/Float; Text and AsString fixtures |
| writes | 13 | 13 | 26 | Repeated numeric writes |
| range | 18 | 18 | 36 | Equal/reversed endpoints and three input paths |
| retained | 32 | 32 | 64 | Text versus retained number, with/without intervening Value reads |
| limits | 14 | 14 | 28 | Overflow, precision and alternative numeric spellings |
| ordering | 6 | 6 | 12 | Range/format setter order |
| events | 2 | 2 | 4 | Repeated same-text and same-value notification |
| state | 6 | 6 | 12 | MaxLength, ReadOnly, Enabled; programmatic writes |
| views | 2 | 2 | 4 | Integer/Word/Byte and Double/Single/Real convenience views |
| format | 18 | 18 | 36 | General/fixed/exponent and negative zero |
| forms | 70 | 70 | 140 | All 70 real application UI resource roots in both locales |
| resources | 187 | 187 | 374 | All 187 direct controls in both locales |
| mouse-construction | 1 | 1 | 2 | Inherited defaults and installed wheel binding |
| mouse-wheel | 12 | 12 | 24 | 12 wheel branch tuples in both locales |
| mouse-state | 6 | 6 | 12 | Six state/association/modifier variants |
| used-range | 735 | 0 | 735 | 147 numeric configurations × five candidates × three fixture paths |
| mouse-range | 80 | 0 | 80 | 40 arrow configurations × two endpoint wheel directions |
| mouse-permission | 12 | 0 | 12 | Two directions × incoming Handled false/true × three permission modes |
| **Total** | **1261** | **434** | **1695** | |

The direct inventory is **83 TFloatEdit + 64 TLongEdit + 40 TMouseUpDown = 187**
controls across 16 resources. Resources are actual streamed objects: all 187 per
locale are represented by `H1/resources/A/0001` through `H1/resources/A/0187`
and `H1/resources/B/0188` through `H1/resources/B/0374`. Each input identifies
resource path/name and records its ordered setup metadata. For example,
`H1/resources/A/0001` loads LongEdit1 with text/value 100 and bounds 100..500.
The 735 used-range cases use fresh numeric controls configured from the 147 numeric
inventory entries, with independent Value, Text and AsString branches. The 80
mouse-range cases similarly test arrow configurations; these counts do not establish
all original application caller policies or physical input delivery.

The **70 real application UI roots** are enumerated by ui-manifest.json, including
path, instance, class, unit, ancestor, minimum_components and resource SHA-256.
Their executed cases are `H1/forms/A/0001`–`H1/forms/A/0070` and
`H1/forms/B/0071`–`H1/forms/B/0140`. Oracle records report `resource_loaded: true`
and `lifecycle_quiesced_after_stream: true` for every root. For example,
`H1/forms/A/0001` identifies Tf_chart. This establishes measured resource loading
with lifecycle quiesced after streaming. It does not establish a full live startup,
all application initialization/caller effects, GUI interaction, resource save/reload,
or the manifest's minimum component counts as independently emitted numeric results.
The oracle root snapshots contain no component-count field.

## Public surface and observed edit behavior

The static specification remains the declaration reference: TRightEdit supplies the
inherited edit surface; TLongEdit adds Value, MinValue, MaxValue, AsString,
AsInteger/AsWord/AsByte and OnExit; TFloatEdit adds the corresponding floating numeric
surface, AsDouble/AsSingle/AsReal, Decimals, Digits, NumericType and OnExit.
TNumericType symbols are ntGeneral, ntExponent and ntFixed (recorded format ordinals
0, 1 and 2). TMouseUpDown supplies the inherited up/down surface and installed wheel
event, separately from the edit classes. H1 is public-operation evidence, not a
complete RTTI dump or independent verification of every inherited API type.

Unless stated otherwise, IDs below are exact H1 IDs in locale A. Text in quotes is
a readable rendering of recorded bytes; the hexadecimal fields remain authoritative.
These observations are bounded to the supplied vectors and platform.

| Observed fact | Supporting case IDs |
| --- | --- |
| Fresh TRightEdit text is empty; Long text is `0`, bounds 0/0; Float text is `0.0`, bounds 0/0, Decimals 1, Digits 12, format 0. All three have Enabled true, ReadOnly false, MaxLength 0, empty Hint, ShowHint false, Tag 0 and empty event lists. B Float construction still retains literal dot text `0.0`. | `H1/construct/A/0001`, `H1/construct/A/0002`, `H1/construct/A/0003`, `H1/construct/B/0006` |
| Long accepts `+1`, leading-space ` 1`, `$FF` and `0xFF` as 1, 1, 255 and 255. Trailing-space `1 ` yields 0; decimal `1.25` and exponent `1e3` yield 0. | `H1/parse/A/0005`, `H1/parse/A/0010`, `H1/parse/A/0022`, `H1/limits/A/0004`, `H1/parse/A/0011`, `H1/parse/A/0008`, `H1/parse/A/0020` |
| Float accepts `1.25` in A and rejects `1,25` to 0; B reverses these outcomes, returning recorded numeric string `1,25` for the comma input. Float accepts both leading and trailing space around 1. | `H1/parse/A/0030`, `H1/parse/A/0031`, `H1/parse/B/0074`, `H1/parse/B/0075`, `H1/parse/A/0032`, `H1/parse/A/0033` |
| Float exponent inputs `1e3` and `1E-3` return 1000 and 0.001. Grouped-looking `1,234.5` and `1.234,5`, and `$FF`, return 0 in A. The configured thousands separator does not establish a grouping grammar. | `H1/parse/A/0042`, `H1/parse/A/0043`, `H1/parse/A/0040`, `H1/parse/A/0041`, `H1/parse/A/0044` |
| Empty, lone minus and `abc` fall back to 0. Text/read Value retains original text; the companion AsString write replaces invalid text with formatted zero. | `H1/parse/A/0001`, `H1/parse/A/0012`, `H1/parse/A/0015`, `H1/parse/A/0023`, `H1/parse/A/0034`, `H1/parse/A/0037` |
| Long overflow is unexpectedly not uniformly zero: `2147483648` returns −2147483648; `-2147483649` returns 2147483647. AsString writes the wrapped decimal result. A 256-digit all-nine input instead returns 0. | `H1/limits/A/0001`, `H1/limits/A/0002`, `H1/limits/A/0003` |
| Float `1e4932` and `1e4933` produce `+Inf`; corresponding AsString text is `+Inf`. `1e-4932` and `1e-4933` produce 0. Preserve these outcomes rather than imposing a blanket overflow-to-zero expectation. | `H1/limits/A/0009`–`H1/limits/A/0012` |
| Precision is finite: raw text `9007199254740993` reads as `9.00719925474099E15`; its AsString branch formats `9.00719925474E15`. Raw `1.2345678901234567890123456789` reads `1.23456789012346` and AsString formats `1.23456789012`. These strings do not expose exact stored binary bits. | `H1/limits/A/0013`, `H1/limits/A/0014` |
| At bounds 100..500, Value or Text write 99 retains text `99` while Value reads 100; AsString write 99 produces text `100`. Numeric writes are not automatically range-clamped. | `H1/used-range/A/0001`, all three fixtures |
| Equal bounds 5/5 permit Value results 0 and 11 and empty hints. | `H1/range/A/0004`, `H1/range/A/0006`, `H1/range/A/0013`, `H1/range/A/0015` |
| Reversed bounds 10/1 are retained with Hint `10..1`. Text/read-Value and Value-write/read-Value fixtures preserve input text: inputs 0 and 5 return 10, input 11 returns 1. Long and Float agree. | `H1/range/A/0007`–`H1/range/A/0009`, `H1/range/A/0016`–`H1/range/A/0018`; B counterparts `H1/range/B/0025`–`H1/range/B/0027`, `H1/range/B/0034`–`H1/range/B/0036` |
| At reversed bounds 10/1, AsString-write fixtures clamp into stored text `10` for inputs 0/5 and `1` for input 11. The following Value read returns 1 for stored `10` and 10 for stored `1`; that getter preserves stored text. Long and Float agree. | `H1/range/A/0007`–`H1/range/A/0009`, `H1/range/A/0016`–`H1/range/A/0018`; B counterparts `H1/range/B/0025`–`H1/range/B/0027`, `H1/range/B/0034`–`H1/range/B/0036` |
| Setter order is observable. Float bounds 1..10 followed by Value 20 leaves text `20`, Value read 10; Value 20 followed by those bounds yields text `10`. | `H1/ordering/A/0003`, `H1/ordering/A/0004` |

Retained text and numeric observation must be modeled separately. Starting with Value
7 and then Text `42`, changing MaxValue to 10 produces text `7` without an intervening
Value read, but `10` with that read (`H1/retained/A/0005`, `0006` in the same family).
Changing MinValue to 10 gives `10` versus `42` (`H1/retained/A/0007`, `0008`). The
corresponding Float cases are `H1/retained/A/0015`–`0018`. Float changing Decimals to
2 or Digits to 5 gives `7` without the read and `42` with it
(`H1/retained/A/0021`–`0024`); changing NumericType to ntFixed gives `7.0` versus
`42.0` (`H1/retained/A/0025`, `0026`). Reassigning unchanged MinValue or format
settings preserves text `42` (`H1/retained/A/0009`, `0010`, `0027`–`0032`). Numeric
getters therefore cannot be inserted into a supposedly passive snapshot without
changing the measured sequence. A clamped Value return must not be assumed to
replace every retained numeric effect.

The convenience-view cases contain many fixtures under one ID. In
`H1/views/A/0001`, AsInteger/AsWord/AsByte return retained 7 for blank or lone-minus
text after Value 7; an intervening Value read changes the following view result to
0. AsInteger accepts −32768 and 32767 but gives 0 outside that interval; AsWord
accepts 65535 and rejects 65536 to 0; AsByte accepts 255 and rejects 256 to 0.
`H1/views/A/0002` similarly records retained 7 versus 0 for floating views, AsDouble
±1.6E308 versus rejected larger inputs, AsSingle ±3.3E38 rendered as
±3.299999965E38, and AsReal ±1.6E38 versus rejected larger inputs. Convenience writes
can retain out-of-edit-range text: the AsReal −1 fixture with bounds 1..5 ends in
text `-1`. These are observed sample limits, not measurements of all representable
values or proofs of exact threshold endpoints.

## Formatting, notifications and programmatic state

| Configuration/input | Observed text | Case ID |
| --- | --- | --- |
| ntGeneral, Digits 1, Value 6.5 | `6.5` | `H1/format/A/0003` |
| ntGeneral, Digits 2, Value 123.45 | `1.2E2` (following Value read 120) | `H1/format/A/0004` |
| ntGeneral, Digits 7, Value 123456789.25 | `1.234568E8` | `H1/format/A/0006` |
| ntFixed, Decimals 0, Value −2.5 / 12.5 | `-3` / `13` | `H1/format/A/0008`, `H1/format/A/0009` |
| ntFixed, Decimals 1, Value 59.99 | `60.0` | `H1/format/A/0010` |
| ntExponent, Digits 12, Decimals 1, Value 2000.5 | `2.00050000000E+3` | `H1/format/A/0013` |
| ntFixed, Decimals 4, Value 1.25 | `1.2500` | `H1/format/A/0014` |
| Text `-0`, Value read, then changed ntFixed Decimals 0/1/2/4 | `0`, `0.0`, `0.00`, `0.0000`; getter records `0` | `H1/format/A/0015`–`H1/format/A/0018` |

The negative-zero fixtures prepare a different decimal setting before text/read and
then select the advertised target. The serialized getter and formatted text show no
minus; this is not a separate sign-bit measurement. B counterparts retain locale
spelling in the oracle; consumers must compare exact bytes rather than normalize
commas to dots in text.

`H1/events/A/0001` and `H1/events/A/0002` assign Text `12` twice and Value 12 twice.
Only one change record accumulates. Numeric reads do not add changes there. Float
format order can expose intermediate text: in `H1/ordering/A/0006`, Value 1.25,
ntFixed, then Decimals 2 yields change texts `1.25`, `1.3`, `1.25`, whereas
`H1/ordering/A/0005` formats zero to `0.00` before writing `1.25`.

`H1/state/A/0001`–`H1/state/A/0006` each contain eight fixtures: MaxLength 0, 2, 4,
12 crossed with programmatic Text and Value assignment, under normal, ReadOnly or
disabled state for both numeric classes. Long Text `1234567890123` is retained
in full even with MaxLength 2; its Value read records 1912276171. ReadOnly and
disabled variants retain the same programmatic text. This says nothing about
physical key/paste enforcement. No H1 operation invokes key validation, internal
exit validation, focus recovery, selection, clipboard or IME. OnExit behavior in
the static specification therefore remains an expectation rather than a newly
measured H1 fact.

## Inherited up/down and installed-wheel observations

`H1/mouse-construction/A/0001` records Position 0, Min 0, Max 100, Increment 1,
Wrap false, Thousands true, ArrowKeys true, Tag 0, no Associate, installed wheel
binding true and no events. These are linked-build inherited defaults, not new
numeric properties of the subclass. The wheel operation invokes the installed
public event binding programmatically; physical delivery and event propagation
through an OS wheel stack are outside this measurement.

| Observed wheel outcome | Supporting case IDs |
| --- | --- |
| From 5 in 0..10, delta −240 or −1 gives 4; delta 0, 1 or 240 gives 6. Delta magnitude does not multiply steps; zero takes the increment direction. | `H1/mouse-wheel/A/0001`–`H1/mouse-wheel/A/0005` |
| At the nonwrapping endpoint, Position stays 10 or 0, but permission and click records still appear. Increment 0 likewise leaves Position 5 with both records. | `H1/mouse-wheel/A/0006`, `H1/mouse-wheel/A/0007`, `H1/mouse-wheel/A/0012` |
| With Wrap true and Increment 3, 9 increasing becomes 1, and 1 decreasing becomes 9. With Increment 15, 10 increasing becomes **14**, and 0 decreasing becomes **−4**, despite bounds 0..10. These are observed final Positions, not only proposed callback arguments. | `H1/mouse-wheel/A/0008`–`H1/mouse-wheel/A/0011` |
| Permission sees proposal 4 while current Position is 5; allowed decrement then records click at 4. Veto leaves 5 and suppresses click. The permission observer that sets Position 7 then vetoes leaves 7 and suppresses click. | `H1/mouse-permission/A/0001`–`H1/mouse-permission/A/0003` |
| Incoming Handled true remains true even when movement occurs; false stays false. Increment and decrement permission variants cover both incoming values. | `H1/mouse-permission/A/0001`–`H1/mouse-permission/A/0012` |
| Disabled and hidden fixtures still move from 5 to 6 when the installed binding is directly invoked. Associated ordinary edit becomes text `6`; ArrowKeys false and Shift/Ctrl variants still increment. | `H1/mouse-state/A/0001`–`H1/mouse-state/A/0006` |

The inherited assignment and association results are part of the measured public
outcome. Do not replace surprising final positions with an assumed clamp. The
endpoint arrow-configuration family includes `H1/mouse-range/A/0001`: Tag 1,
Position 0, range 0..10, decrement leaves 0 and records both permission and click.
Actual caller locks, simulation corrections, TRaDec reassociation, dynamic
calendar/time roles and full application interactions are not established merely
by this configuration family or by successful root streaming.

## Deterministic data contract

inputs.json is the authoritative ordered stimulus manifest. Its top level contains
schema_version, revision, planned, original_sources, controls, families and cases.
Controls identify resource, name, kind and ordered setup operations. Each case has
an exact unique ID, locale and ordered fixtures. IDs have revision/family/locale/
four-digit-family-serial components; serials continue across locales and need not
follow numerical order in the overall file. Fixtures specify kind, optional
resource/name, and ordered steps. The only H1 operation names are **set, get,
snapshot, associate, wheel**. Property/value pairs describe public assignments;
get identifies the numeric or string observer. Snapshot has a label and explicit
read_value flag. Associate installs the synthetic ordinary edit represented as
TestAssociate in results. Wheel records delta and optional incoming handled,
permission or shift variant. Permission names are allow, veto and set7-veto.
Preserve the listed sequence and independent fixture boundaries.

The oracle top level contains revision, planned, original_recording, platform,
sizeof_extended, sizeof_real, ui_manifest_sha256, inputs_sha256, cases, completed,
checks, failures and result. It has no separate schema_version field. Each case
contains id and fixtures; each fixture result is an ordered array of operation
acknowledgments and snapshots. Acknowledgments carry zero-based operation index,
op and result `observed`; get additionally records property and string value;
wheel records outgoing handled. Snapshots carry label/class and relevant fields.
Do not add a Value read when read_value is false: absence of value is intentional.

Edit snapshots retain text_hex before a requested numeric read, and, when requested,
value plus text_after_read_hex. Hint is hint_hex; numeric min/max/value are strings.
Other fields include enabled, readonly, maxlength, showhint, tag, decimals, digits,
format, value_type and events. Arrow position/min/max/increment are JSON integers;
wrap/thousands/arrowkeys/wheel_bound are booleans; associate is an identity string,
with associate_text_hex when present. Root snapshots carry resource_loaded and
lifecycle_quiesced_after_stream. Conditional fields are not interchangeable with
empty strings, zero or false.

Hex strings encode exact text bytes as lowercase hexadecimal, two digits per byte;
empty text is the empty hex string. For example `312e3235` represents `1.25` and
`312c3235` represents `1,25`. Retain exact bytes and case, including exponent signs
and special numeric strings such as `+Inf`; do not coerce all numeric strings into
JSON numbers. JSON whitespace/object member order is not the observation contract;
array order, IDs, field presence, types, string contents and event order are.
The file SHA-256 identities above additionally pin the exact frozen artifact bytes.

Event lists are cumulative within a fixture. Edit records use
`change:<class>:<text hex>`. Arrow records use
`changing-ex:<proposed position>:<direction ordinal>:<current position>` followed,
when allowed, by `click:<button ordinal>:<position at click>`. Decrement samples
record direction 2/button 1; increment samples direction 1/button 0. For example
`H1/mouse-wheel/A/0001` records `changing-ex:4:2:5`, then `click:1:4`.
Veto samples retain only the permission record. These ordinals and ordering are
measured event facts, not a requirement to reproduce any private implementation
structure. Snapshot labels and operation indices permit alignment without inventing
separate case counts for intermediate records.

## Invocation and outstanding gates

The orchestrator's inspected VM-log protocol provenance identifies the exact recorder
command as **`scripts/edit-vectors.sh --record-original`** and the fresh-process
comparison command as **`scripts/edit-vectors.sh --compare`**. These are attributed
protocol facts, not commands independently recovered from JSON. They refer to invocation from the repository root **inside the authorized isolated
VM** with the pinned original units/toolchain. The macOS oracle is the frozen
recording identified above. Host execution of either command or application/Pascal
code is prohibited under this authoring scope. Listing these commands grants no
new execution authorization. Neither was run here; the recorder script was not read.
Any external command in a separately authorized operator process must use
cartes.runner.SubprocessRunner argument lists through
`/Users/bino/Downloads/cartes/.venv/bin/python`; shell interpolation is not part of
this evidence contract.

The metadata inspection for this document checks counts, identity matching, family
accounting, coverage and hashes only. It is not a new runtime test, fresh comparison,
CI run or independent authentication of the orchestrator's inspected VM provenance.
Fresh runtime re-review, Linux measurements and CI validation are still required. Replacement comparison,
container test delivery and applicable lint/format/type gates remain separate work;
no Dockerfile, test implementation or workflow is delivered by this document-only
process. Where future Compose tests are authorized, the project command is
docker-compose. Platform priority remains macOS, Linux, web, WSL, Windows, Android.

**Physical GUI manual observations remain owner-only and unrun**: keyboard and
paste/IME behavior, beep, focus/selection, autorepeat, physical wheel/DPI delivery
and related GUI effects are not inferred from these programmatic vectors. B1
remains unapproved/unexecuted. This addendum preserves contrary observations and
provides measured facts for a clean-room implementer; it does not close issue #20
or certify final T6.1 acceptance.


Correction note (F1/F2): this revision attributes environment/build/log/protocol/
repeatability provenance to the orchestrator's independently inspected VM log and
qualifies reversed-bounds results by fixture path. The independent
[runtime review](enhedits-runtime-review.md) remains historically **FAIL: 16 PASS,
2 FAIL, 4 PENDING; 22 checklist items**. **Fresh independent re-review is pending**;
this correction does not convert that verdict into a PASS. Frozen JSON bytes and
case IDs, all other observations, static inventories, API facts and oracle hashes
remain unchanged. Linux/CI remain pending, B1's 2075 cases remain UNAPPROVED and
UNEXECUTED, and physical UI manual observations remain unrun. No acceptance scope
is expanded and no opaque-artifact restriction is introduced.
