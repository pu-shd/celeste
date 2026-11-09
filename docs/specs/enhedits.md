<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# Task #20: Spec for TLongEdit, TFloatEdit and TMouseUpDown from usage

Status: 147 Float/Long resource instances preserved; MouseUpDown source/usage
coverage added; R13B, R08 and M10 recipes corrected after failed reviews. The
refined recording proposal below is **UNAPPROVED**. Independent review of this
revision and all original runtime recordings remain pending.
**No application or original-control runtime execution has occurred in this task.**
Nothing here establishes replacement equivalence, packaging, CI or VM acceptance.
This document is the only file delivered by this authoring session.

## Evidence boundary and provenance

### Historical usage-only boundary

The earlier version used application `.lfm` resources and Pascal callers outside
component directories, with public LCL references. Its author did not consult the
original enhedits implementation and correctly left custom types, defaults and
behavior unconfirmed. The prior [independent review](enhedits-review.md), dated
2026-11-08, evaluated that usage-only version. Its static PASS and evidence boundary
are historical; they do not certify this expanded specification. The earlier linked
plan was unavailable to that author; this expansion does not claim to have read it.

### Current expanded source boundary

This fresh authoring process inspected only this worktree: the existing specification
and review, original [enhedits.pas](../../skychart/component/enhedits/enhedits.pas:65),
[package unit](../../skychart/component/enhedits/enhedit.pas:1),
[package metadata](../../skychart/component/enhedits/enhedit.lpk:1), application
resources/callers, and the direct enhedits consumer
[jdcalendar.pas](../../skychart/component/jdcalendar/jdcalendar.pas:65).
The latter was read as caller evidence for dynamically created edits and their
calendar/time-picker integration. No other checkout, history, fetched application,
secret or credential was read. Activity was static text inspection and document
checking, with no original build, executable, GUI, signing or publishing operation.
Only factual declarations and externally distinguishable behavior are transcribed
into independently worded prose and tables; there is no implementation listing,
private layout, executable example, harness or replacement code in this document.

**S** below means an expectation derived from original declarations/behavior;
**U** means application usage/resource evidence; **R** would mean a measured original
runtime result. There are currently **zero R results**. S resolves earlier static
unknowns but cannot establish platform-specific event counts or RTL output bytes.
The earlier edit-related LCL links remain historical reference context. The new
MouseUpDown section identifies public documentation fetched in this session; that
documentation does not establish the application's actual linked LCL version.

The preserved U inventory contains **147 resource instances: 83 `TFloatEdit`,
64 `TLongEdit`, across 15 files and 73 rows**. `TFloatSpinEdit` and `TSpinEdit` are
separate controls. Additional calendar/time-picker instances are described separately
and do not change those counts. Source searches found no direct application use of
`TRightEdit`, `TNumericType` declarations or the `As…` convenience properties; the
base class and convenience surface are nevertheless specified for API completeness.
Historical comments mention `TRealEdit` and `TRealStr`, but neither is declared by
this unit; those comments do not establish a usable class or type.

### Additional evidence inspected for this revision

The added original component evidence is
[cu_radec.pas](../../skychart/component/radec/cu_radec.pas:1),
[radec.pas](../../skychart/component/radec/radec.pas:1), and
[radec.lpk](../../skychart/component/radec/radec.lpk:1), together with the
[component license notice](../../skychart/component/license.txt:1).
The current spec, `enhedits-api-review.md`, historical `enhedits-review.md`, and
`enhedits-final-review.md` were read. The enhedits unit, package unit and package metadata were re-read;
selected jdcalendar declarations/construction were re-read. This does not claim a
fresh audit of every earlier caller conclusion.

Additional targeted caller/resource reads were the `.pas` and `.lfm` pairs in
`skychart/` named `fu_config_chart`, `fu_config_display`, `fu_config_time`,
`fu_config_solsys`, `pu_main`, `pu_position`, `pu_zoom`, and `pu_mosaic`, plus
`skychart/component/vo/demo/pr_vodetail.pas` and its `.lfm`.
The scaling branches in `skychart/uscaledpi.pas` and `varobs/uscaledpi.pas`
were also inspected. Checkout-wide `.pas`/`.lfm` text searches located matching
class declarations, constructions and resources; they did not execute callers.
The new public references successfully fetched were `TUpDown`, `TCustomUpDown`,
`TCustomUpDown.Increment` and `TComponent.Tag` at the linked documentation URLs
below. Requests for individual constructor, range, position, association, wrap,
orientation, thousands, arrow-key and event-type pages failed; no contents or
missing defaults are attributed to those failed requests.

### Scope of this refinement

This document revision read the specification and all three reviews, and targeted
original edit/arrow declarations and runtime rules plus permitted usage text in
this worktree. Earlier descriptions of fetched public LCL references and prior
static checks describe the earlier authors' sessions; this revision did not fetch
external documentation or run the application. The source-derived S, usage U and
currently absent measured R evidence remain distinct.

### R13B correction and review history

[FWExit](../../skychart/fu_config_chart.pas:929) selects a field by sender Tag;
[ShowField](../../skychart/fu_config_chart.pas:519) writes field 0 back to fw0,
field 1 to fw1, continuing through fw9/field 9. The caller installs FWExit on
fw0–fw9 at construction and does not assign their tags. The resources contain:

| Original control(s) | Streamed Tag | Caller routing expectation (U) |
| --- | --- | --- |
| fw0 | Omitted | Default Tag 0, field 0 |
| fw1, fw2, fw3, fw4, fw5, fw6, fw7, fw8, fw9 | Explicit 1, 2, 3, 4, 5, 6, 7, 8, 9 respectively | Corresponding field 1–9 |
| fw00 | Omitted | Read-only output; no FWExit binding in the inspected constructor |

The default-zero Tag is also documented by public
[TComponent.Tag](https://lazarus-ccr.sourceforge.io/docs/rtl/classes/tcomponent.tag.html).
R13B now preserves fw0's omitted/default Tag 0 and uses fw1 for the explicit Tag 1
case. Neither case mutates the tag. The prior API review remains **FAIL, 11 PASS /
1 FAIL** (check 11, correction F1); correcting its recipe is not a new review PASS
or a runtime result. Its formatter-link editorial correction is also applied.

## Exact declared API and defaults (S)

The declarations are in [the original interface](../../skychart/component/enhedits/enhedits.pas:74).
All properties in the next table are readable and writable. A constructor value is
not necessarily a Pascal streaming default directive.

| Class / ancestry | Property | Exact declared Pascal type | Visibility | Constructor state / streaming default |
| --- | --- | --- | --- | --- |
| `TRightEdit`, ancestor `TCustomEdit` | `Align` (inherited) | Inherited LCL type, not redeclared here | Inherited | Explicitly sets `alNone`; no right-justification setting is applied |
| `TLongEdit`, ancestor `TRightEdit` | `Value` | `longint` | published | 0, initial text `0`; no default directive |
| same | `MinValue`, `MaxValue` | `longint` each | published | 0 each; each has default directive 0 |
| same | `AsString` | `string` | public, not published | Raw initial text `0` on read; no independent default |
| same | `AsInteger`, `AsWord`, `AsByte` | `integer`, `word`, `byte`, respectively | public, not published | Numeric views, no independent defaults |
| same | `OnExit` | `TNotifyEvent` | published | nil client handler; separate inherited exit hookup performs validation |
| `TFloatEdit`, ancestor `TRightEdit` | `Value` | `extended` | published | 0, initial text exactly `0.0`; no default directive |
| same | `MinValue`, `MaxValue` | `extended` each | published | 0 each; neither has a default directive |
| same | `Decimals` | `word` | published | 1; default directive 1 |
| same | `Digits` | `word` | published | 12; default directive 12 |
| same | `NumericType` | `TNumericType` | published | `ntGeneral` through zero initialization; default directive `ntGeneral` |
| same | `AsString` | `string` | public, not published | Raw initial text `0.0` on read; no independent default |
| same | `AsDouble`, `AsSingle`, `AsReal` | `double`, `single`, `real`, respectively | public, not published | Numeric views, no independent defaults |
| same | `OnExit` | `TNotifyEvent` | published | nil client handler; inherited exit hookup performs validation |

`TNumericType` is an enumeration with `ntGeneral` ordinal 0, `ntExponent` ordinal 1,
and `ntFixed` ordinal 2. `word` spans 0–65535, `byte` 0–255, and `longint` is signed
32-bit (−2147483648–2147483647). These are declarations, not runtime RTTI measurements.
`extended`, `real`, and `integer` storage/precision depend on the actual compiler
and target; do not substitute an assumed bit width. The unit selects ObjFPC mode
and long strings; the exact declared spelling is `string`, not a custom alias.

`TRightEdit` publicly overrides construction with an owner of type `TComponent`
and `SetBounds` with four `integer` geometry arguments. Bounds use ordinary inherited
control sizing; no special height restriction or right alignment is active.
It republishes these inherited properties without changing their declared types:
`BorderStyle`, `Color`, `Constraints`, `Cursor`, `DragMode`, `Enabled`, `Font`,
`Height`, `HelpContext`, `Hint`, `Left`, `MaxLength`, `Name`, `ParentColor`,
`ParentFont`, `ParentShowHint`, `PopupMenu`, `ReadOnly`, `ShowHint`, `TabOrder`,
`Tag`, `Top`, `Visible`, `Width`, `CharCase`, `DragCursor`; and events `OnChange`,
`OnClick`, `OnDblClick`, `OnDragDrop`, `OnDragOver`, `OnEndDrag`, `OnEnter`,
`OnKeyDown`, `OnKeyPress`, `OnKeyUp`, `OnMouseDown`, `OnMouseMove`, `OnMouseUp`.
Both numeric descendants also republish `Constraints`. `Text` is inherited and
not newly published by this unit; it is still available to application code.
Anchor properties in the inventory are also inherited, not numeric extensions.

The unit does not redeclare exact inherited property/event types or defaults:
`Text`, `Tag`, geometry, font, anchors, `ReadOnly`, `Enabled`, `MaxLength`, and
`OnChange`/key event RTTI must be checked against the linked LCL build. U handlers
establish `Sender: TObject` and mutable `Key: word` plus `Shift: TShiftState` for
`OnKeyDown`; the custom key-press override accepts a mutable `char`. The custom
`OnExit` has the exact `TNotifyEvent` declaration, distinct from merely inferring
its type from a compatible handler. No uninspected LCL defaults are invented here.

[Registration](../../skychart/component/enhedits/enhedits.pas:704) exposes
`TLongEdit` and `TFloatEdit` in the CDC palette. `TRightEdit` is declared but not
registered there. The `enhedit` package is run/design-time, uses LCL and FCL, and
registers the `enhedits` unit. This is static registration evidence; successful form
streaming remains a runtime gate.

## Numeric, text, range and error contracts (S)

The following describes public operation outcomes, not a required implementation
strategy. Source anchors: [integer behavior](../../skychart/component/enhedits/enhedits.pas:251),
[float behavior](../../skychart/component/enhedits/enhedits.pas:488),
[convenience views](../../skychart/component/enhedits/enhedits.pas:602).

| Operation | `TLongEdit` expectation | `TFloatEdit` expectation |
| --- | --- | --- |
| Read `Text` / `AsString` | Returns current text unchanged, without numeric validation | Same |
| Assign `Text` | Inherited edit operation; no custom parse or numeric formatting at assignment | Same |
| Read `Value` | Parses current text with RTL `StrToIntDef`, fallback 0; returns range-limited number without rewriting text | Uses RTL `StrToFloatDef`, empty/invalid text yields 0; parse/range exceptions within this getter also fall back to range-limited 0; text is not rewritten |
| Assign `Value` | Formats the assigned number as decimal integer; does **not** enforce edit bounds | Formats assigned number using selected numeric format; does **not** enforce edit bounds |
| Assign `AsString` | Parses with fallback 0, applies edit range, then writes decimal integer text | Parses with fallback 0, applies edit range, then writes selected float format; unlike `Value` getter, no enclosing exception recovery |
| Assign typed convenience property | Writes/formats its numeric argument without enforcing edit bounds | Same for `AsDouble`, `AsSingle`, `AsReal` |
| Read typed convenience property | Ignores edit bounds; returns 0 outside the view's allowed interval | Ignores edit bounds; returns 0 outside the view's allowed interval |

Numeric reads update the number used by later formatting operations. Consequently,
reading `Value` is not a completely passive observation even though it leaves text
unchanged. A later format or bound setter can reveal the parsed number. Typed
convenience reads of blank text or a lone minus sign instead consult the previously
retained number; other text is reparsed with fallback 0. Record runs both with and
without numeric snapshots so observers do not mask this state dependence.

The convenience-read acceptance intervals are inclusive:

| View | Interval, independent of `MinValue` / `MaxValue` |
| --- | --- |
| `AsInteger` | −32768 to 32767, even if target `integer` is wider |
| `AsWord` | 0 to 65535 |
| `AsByte` | 0 to 255 |
| `AsDouble` | −1.7E308 to 1.7E308 |
| `AsSingle` | −3.4E38 to 3.4E38 |
| `AsReal` | −1.7E38 to 1.7E38; this is the component's threshold, not a claim about the target `real` capacity |

For unequal ordered bounds, `Value` reads and `AsString` writes limit numbers to
the inclusive interval. Equal bounds disable this numeric limiting, including
nonzero equal bounds. Reversed bounds are not repaired: numeric reads below the
minimum return the minimum, while other numbers above the maximum return the
maximum. Focus-exit validation has a different rule, described below.

Changing a minimum can raise the previously retained number to that minimum;
changing a maximum can lower it to that maximum. Either changed bound rewrites
text using that retained number, without first parsing a newly assigned `Text`.
No setter automatically adjusts the opposite bound. Reassigning an unchanged
bound does not reformat, but still refreshes hints. Every bound assignment replaces
`Hint` with the two endpoint strings separated by `..` and enables `ShowHint` when
the bounds differ; equal bounds clear the hint and disable it. Integer endpoints
use decimal text, floating endpoints use locale-sensitive RTL float text. Resource
and initialization assignment order therefore matters for text and user hints.

### Formatting and accepted input paths

[Float formatting](../../skychart/component/enhedits/enhedits.pas:674) delegates to
RTL `FloatToStrF`: `ntGeneral` selects `ffGeneral`, `ntExponent` selects `ffExponent`,
and `ntFixed` selects `ffFixed`, with `Digits` as precision and `Decimals` as the
format's digit parameter. General uses significant-digit precision and may choose
exponent notation; exponent uses significant precision with exponent-width control;
fixed uses decimal places. `Digits` is not a text-length cap and `Decimals` does
not quantize arbitrary `Text` before a numeric read. Exact rounding, exponent width,
precision limits and bytes follow the linked RTL, not a bespoke formatter specified
here. There is no extra component validation restricting the `word` format settings.
Changing a format property reformats the retained number; assigning its current
setting does not. Initial `0.0` is literal even in a comma-decimal locale, and can
differ from subsequent formatting of zero.

[Key filtering](../../skychart/component/enhedits/enhedits.pas:439) admits only ASCII
digits, minus, and character codes 0–20 for `TLongEdit`. `TFloatEdit` also admits plus,
`e`, `E` and the current `DefaultFormatSettings.DecimalSeparator`. Allowed characters
reach inherited key processing/client `OnKeyPress`; rejected ones are replaced with
a zero character and request a beep without forwarding that key to inherited
key-press processing. This is a character whitelist, not grammar validation:
repeated signs and exponents may enter through typing. Integer plus is filtered
on typing even if the RTL parser accepts an assigned plus-prefixed string. The
filter does not establish clipboard, IME, selection or whole-text assignment behavior.

Parsing is delegated to RTL routines named above, using current format settings
for floating conversion. No custom sexagesimal or grouping grammar is supplied.
Application initialization explicitly sets dot decimal and comma thousands
separators in [pu_main](../../skychart/pu_main.pas:2740). Whitespace, hexadecimal
integer forms, special floating spellings, exponent overflow and platform rounding
need the finite runtime probes below; do not infer them from the key whitelist.
Malformed numeric text ordinarily falls back to zero, then may be limited to a
nonzero minimum. Convenience parsing/formatting and setters have no general
component exception shield; errors from RTL/widgetset operations may propagate.
No custom exception class, error string, error dialog or validation callback is
introduced. Exact exception classes/messages remain runtime evidence to collect.

## Focus and event contracts (S; ordering/count still needs R)

Source: [integer exit/key behavior](../../skychart/component/enhedits/enhedits.pas:413)
and [float exit behavior](../../skychart/component/enhedits/enhedits.pas:466).

| Focus-exit case | Expected component action / client callback |
| --- | --- |
| Integer, ordered bounds, out of range | Text is replaced by the violated endpoint; beep, select-all and focus recovery are requested; client `OnExit` is suppressed on that attempt |
| Integer, accepted or invalid text mapping to accepted zero | Text becomes canonical decimal integer; client `OnExit` follows that text assignment |
| Float, out of range | Text is retained; beep, select-all and focus recovery are requested; client `OnExit` is suppressed |
| Float, accepted | Client `OnExit` runs after accepting a double-precision numeric view; text is not canonicalized or formatted |

Exit range checks are active whenever either endpoint is nonzero, even when the
endpoints are equal. Thus equal bounds 5/5 disable `Value` limiting but require 5
at exit. Equal zero bounds disable both. With reversed integer bounds, text below
the minimum ends as the minimum, including numbers violating both endpoints;
reversed float bounds reject every finite candidate. Float exit uses the `AsDouble`
view, so blank/minus may retain an earlier number and excessive magnitudes may
be viewed as zero. These effects differ from `Value` reads. Integer rejected exit
corrects text without updating the number used for future formatting until a later
numeric read/accepted exit; do not assume correction synchronizes every view.

The original requests focus recovery; successful focus retention depends on the
widgetset and event context. A second integer exit after endpoint correction may
succeed. Return alone is not custom commit logic in these classes. Observatory
`OnKeyDown` handlers explicitly call application coordinate logic on Return, which
can read/clamp numbers before any focus-exit validation. `OnChange` is inherited;
formatting, range-setter text writes and integer exit normalization can cause it.
Exact counts, same-text suppression, inherited float-exit effects, `OnEditingDone`,
key-down/keypress order, message timing and reentrancy require R observations.
Do not replace the internal exit validation hook with an observer; attach observers
to the public client event and record actual focus, selection and text separately.
Historical LCL context: [TCustomEdit](https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.html),
[OnChange](https://lazarus-ccr.sourceforge.io/docs/lcl/stdctrls/tcustomedit.onchange.html),
[OnExit](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/twincontrol.onexit.html),
[OnKeyDown](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/twincontrol.onkeydown.html),
[OnEditingDone](https://lazarus-ccr.sourceforge.io/docs/lcl/controls/tcontrol.oneditingdone.html).

## Resource inventory and declarative configuration

Every row below describes resource data, not observed runtime state. Names link to
the first applicable resource declaration. Multiple names on a row share the listed
settings. Parentheses give an explicitly streamed `Tag`. A dash means the property
is **omitted**, with its effective default supplied by the S declarations above where available; it never means zero, false, empty,
unbounded, or inherited from another row. `F` means `TFloatEdit`; `L` means
`TLongEdit`. Bounds listed here are requested settings; operation-specific enforcement is specified above.

Formatting cells list only explicitly present `Decimals`, `Digits`, `NumericType`,
and `MaxLength`. State cells list only explicitly present `ReadOnly` and `Enabled`.
Event cells identify the property and exact handler name. Hint text is described
after the tables; it must not supply an omitted bound.

### fu_config_calendar.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [LongEdit1](../../skychart/fu_config_calendar.lfm:44) | L | 100 | 100 | 500 | — | — | OnChange: LongEdit1Change |

### fu_config_catalog.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [maxrows](../../skychart/fu_config_catalog.lfm:836) | L | 50000 | 100 | 50000 | — | — | OnChange: maxrowsChange |
| [dsbase2](../../skychart/fu_config_catalog.lfm:1129) (Tag 11), [dstyc2](../../skychart/fu_config_catalog.lfm:1145) (Tag 12), [dsgsc2](../../skychart/fu_config_catalog.lfm:1161) (Tag 13), [hnbase2](../../skychart/fu_config_catalog.lfm:1308) (Tag 18), [Ftyc2](../../skychart/fu_config_catalog.lfm:1480) (Tag 3), [Ftic2](../../skychart/fu_config_catalog.lfm:1528) (Tag 5), [fgsc2](../../skychart/fu_config_catalog.lfm:1576) (Tag 8), [fmct2](../../skychart/fu_config_catalog.lfm:1624) (Tag 10), [fgscf2](../../skychart/fu_config_catalog.lfm:1752) (Tag 6), [fgscc2](../../skychart/fu_config_catalog.lfm:1768) (Tag 7), [fusn2](../../skychart/fu_config_catalog.lfm:1784) (Tag 9), [Fsky2](../../skychart/fu_config_catalog.lfm:1912) (Tag 2), [funb2](../../skychart/fu_config_catalog.lfm:2003) (Tag 17), [Fty22](../../skychart/fu_config_catalog.lfm:2067) (Tag 4) | L | 0 | — | 10 | — | — | OnChange: CDCStarField2Change |
| [dsgsc1](../../skychart/fu_config_catalog.lfm:1177) (Tag 13), [dstyc1](../../skychart/fu_config_catalog.lfm:1193) (Tag 12), [dsbase1](../../skychart/fu_config_catalog.lfm:1209) (Tag 11), [hnbase1](../../skychart/fu_config_catalog.lfm:1292) (Tag 18), [Ftyc1](../../skychart/fu_config_catalog.lfm:1464) (Tag 3), [Ftic1](../../skychart/fu_config_catalog.lfm:1512) (Tag 5), [fgsc1](../../skychart/fu_config_catalog.lfm:1560) (Tag 8), [fmct1](../../skychart/fu_config_catalog.lfm:1608) (Tag 10), [fusn1](../../skychart/fu_config_catalog.lfm:1800) (Tag 9), [fgscc1](../../skychart/fu_config_catalog.lfm:1816) (Tag 7), [fgscf1](../../skychart/fu_config_catalog.lfm:1832) (Tag 6), [Fsky1](../../skychart/fu_config_catalog.lfm:1928) (Tag 2), [funb1](../../skychart/fu_config_catalog.lfm:1987) (Tag 17), [Fty21](../../skychart/fu_config_catalog.lfm:2051) (Tag 4) | L | 0 | — | 10 | — | — | OnChange: CDCStarField1Change |

### fu_config_chart.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [equinox2](../../skychart/fu_config_chart.lfm:96) | F | — | -20000 | 20000 | Digits: 8; NumericType: ntFixed | — | OnChange: equinox2Change |
| [epoch2](../../skychart/fu_config_chart.lfm:134) | F | — | -20000 | 20000 | Digits: 8; NumericType: ntFixed | — | OnChange: epoch2Change |
| [fw1](../../skychart/fu_config_chart.lfm:416) (Tag 1), [fw2](../../skychart/fu_config_chart.lfm:431) (Tag 2), [fw3](../../skychart/fu_config_chart.lfm:446) (Tag 3), [fw4](../../skychart/fu_config_chart.lfm:461) (Tag 4), [fw5](../../skychart/fu_config_chart.lfm:476) (Tag 5), [fw6](../../skychart/fu_config_chart.lfm:491) (Tag 6), [fw7](../../skychart/fu_config_chart.lfm:506) (Tag 7), [fw8](../../skychart/fu_config_chart.lfm:521) (Tag 8), [fw9](../../skychart/fu_config_chart.lfm:536) (Tag 9) | F | — | — | 360 | NumericType: ntFixed | — | — |
| [fw0](../../skychart/fu_config_chart.lfm:551) | F | — | — | 360 | Decimals: 2; NumericType: ntFixed | — | — |
| [fw00](../../skychart/fu_config_chart.lfm:566) | F | — | — | 360 | Decimals: 2; NumericType: ntFixed | ReadOnly: True | — |
| [ft0](../../skychart/fu_config_chart.lfm:582) | F | — | — | — | Decimals: 2; NumericType: ntFixed | ReadOnly: True | — |
| [ft1](../../skychart/fu_config_chart.lfm:594), [ft2](../../skychart/fu_config_chart.lfm:605), [ft3](../../skychart/fu_config_chart.lfm:616), [ft4](../../skychart/fu_config_chart.lfm:627), [ft5](../../skychart/fu_config_chart.lfm:638), [ft6](../../skychart/fu_config_chart.lfm:649), [ft7](../../skychart/fu_config_chart.lfm:660), [ft8](../../skychart/fu_config_chart.lfm:671), [ft9](../../skychart/fu_config_chart.lfm:682), [ft10](../../skychart/fu_config_chart.lfm:693) | F | — | — | — | NumericType: ntFixed | ReadOnly: True | — |
| [fsmagvis](../../skychart/fu_config_chart.lfm:1156) | F | — | — | 99 | — | — | OnChange: fsmagvisChange |
| [fsmag0](../../skychart/fu_config_chart.lfm:1289) (Tag 1), [fsmag1](../../skychart/fu_config_chart.lfm:1305) (Tag 2), [fsmag2](../../skychart/fu_config_chart.lfm:1321) (Tag 3), [fsmag3](../../skychart/fu_config_chart.lfm:1337) (Tag 4), [fsmag4](../../skychart/fu_config_chart.lfm:1353) (Tag 5), [fsmag5](../../skychart/fu_config_chart.lfm:1369) (Tag 6), [fsmag6](../../skychart/fu_config_chart.lfm:1385) (Tag 7), [fsmag7](../../skychart/fu_config_chart.lfm:1401) (Tag 8), [fsmag8](../../skychart/fu_config_chart.lfm:1417) (Tag 9), [fsmag9](../../skychart/fu_config_chart.lfm:1433) (Tag 10) | F | — | — | 99 | Digits: 1 | — | OnChange: fsmagChange |
| [fmag0](../../skychart/fu_config_chart.lfm:1618) (Tag 1), [fmag1](../../skychart/fu_config_chart.lfm:1634) (Tag 2), [fmag2](../../skychart/fu_config_chart.lfm:1650) (Tag 3), [fmag3](../../skychart/fu_config_chart.lfm:1666) (Tag 4), [fmag4](../../skychart/fu_config_chart.lfm:1682) (Tag 5), [fmag5](../../skychart/fu_config_chart.lfm:1698) (Tag 6), [fmag6](../../skychart/fu_config_chart.lfm:1714) (Tag 7), [fmag7](../../skychart/fu_config_chart.lfm:1842) (Tag 8), [fmag8](../../skychart/fu_config_chart.lfm:1858) (Tag 9), [fmag9](../../skychart/fu_config_chart.lfm:1874) (Tag 10) | F | — | — | 99 | Digits: 1 | — | OnChange: fmagChange |
| [fdim0](../../skychart/fu_config_chart.lfm:1730) (Tag 1), [fdim1](../../skychart/fu_config_chart.lfm:1746) (Tag 2), [fdim2](../../skychart/fu_config_chart.lfm:1762) (Tag 3), [fdim3](../../skychart/fu_config_chart.lfm:1778) (Tag 4), [fdim4](../../skychart/fu_config_chart.lfm:1794) (Tag 5), [fdim5](../../skychart/fu_config_chart.lfm:1810) (Tag 6), [fdim6](../../skychart/fu_config_chart.lfm:1826) (Tag 7), [fdim7](../../skychart/fu_config_chart.lfm:1890) (Tag 8), [fdim8](../../skychart/fu_config_chart.lfm:1906) (Tag 9), [fdim9](../../skychart/fu_config_chart.lfm:1922) (Tag 10) | F | — | — | 1000 | Digits: 2 | — | OnChange: fdimChange |
| [fBigNebLimit](../../skychart/fu_config_chart.lfm:1948) | L | 0 | — | 20000 | — | — | OnChange: fBigNebLimitChange |

### fu_config_display.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [DrawPMy](../../skychart/fu_config_display.lfm:2168) | L | 0 | -99999 | 99999 | — | — | OnChange: DrawPMyChange |

### fu_config_observatory.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [latdeg](../../skychart/fu_config_observatory.lfm:229) | F | — | — | 90 | Decimals: 0; NumericType: ntFixed; MaxLength: 12 | — | OnExit: latdegChange; OnKeyDown: latKeyDown |
| [latmin](../../skychart/fu_config_observatory.lfm:247) | L | 0 | — | 59 | MaxLength: 2 | — | OnExit: latdegChange; OnKeyDown: latKeyDown |
| [latsec](../../skychart/fu_config_observatory.lfm:266) | F | — | — | 59.99 | NumericType: ntFixed | — | OnExit: latdegChange; OnKeyDown: latKeyDown |
| [longdeg](../../skychart/fu_config_observatory.lfm:325) | F | — | — | 180 | Decimals: 0; NumericType: ntFixed; MaxLength: 12 | — | OnExit: longdegChange; OnKeyDown: longKeyDown |
| [longmin](../../skychart/fu_config_observatory.lfm:343) | L | 0 | — | 59 | MaxLength: 2 | — | OnExit: longdegChange; OnKeyDown: longKeyDown |
| [longsec](../../skychart/fu_config_observatory.lfm:362) | F | — | — | 59.99 | NumericType: ntFixed | — | OnExit: longdegChange; OnKeyDown: longKeyDown |
| [altmeter](../../skychart/fu_config_observatory.lfm:402) | F | — | -500 | 15000 | Digits: 7 | — | OnChange: altmeterChange |
| [picturerotation](../../skychart/fu_config_observatory.lfm:616) | F | — | -360 | 360 | — | — | OnChange: picturerotationChange |
| [pictureelevation](../../skychart/fu_config_observatory.lfm:695) | F | — | -20 | 20 | — | — | OnChange: pictureelevationChange |
| [pressure](../../skychart/fu_config_observatory.lfm:772) | F | — | — | 1500 | Decimals: 0; NumericType: ntFixed | — | OnChange: pressureChange |
| [temperature](../../skychart/fu_config_observatory.lfm:788) | F | — | -100 | 100 | NumericType: ntFixed | — | OnChange: temperatureChange |
| [humidity](../../skychart/fu_config_observatory.lfm:804) | F | — | — | 100 | — | — | OnChange: humidityChange |
| [tlrate](../../skychart/fu_config_observatory.lfm:827) | F | 5 | 5 | 7.5 | Decimals: 2 | — | OnChange: tlrateChange |

### fu_config_solsys.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [GRS](../../skychart/fu_config_solsys.lfm:357) | F | — | — | 360 | NumericType: ntFixed | — | OnChange: GRSChange |
| [GRSdrift](../../skychart/fu_config_solsys.lfm:470) | F | — | -90 | 90 | Digits: 5; NumericType: ntFixed | — | OnChange: GRSdriftChange |
| [comlimitmag](../../skychart/fu_config_solsys.lfm:643) | F | — | — | 99 | — | — | OnChange: comlimitmagChange |
| [commagdiff](../../skychart/fu_config_solsys.lfm:692) | F | — | — | 99 | — | — | OnChange: commagdiffChange |
| [astlimitmag](../../skychart/fu_config_solsys.lfm:1404) | F | — | — | 99 | — | — | OnChange: astlimitmagChange |
| [astmagdiff](../../skychart/fu_config_solsys.lfm:1453) | F | — | — | 99 | — | — | OnChange: astmagdiffChange |
| [astlimit](../../skychart/fu_config_solsys.lfm:1565) | L | 5000 | — | 999999 | — | — | — |

### fu_config_system.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [TurnsRa](../../skychart/fu_config_system.lfm:266) | F | — | — | — | — | — | OnChange: TurnsRaChange |
| [TurnsDec](../../skychart/fu_config_system.lfm:277) | F | — | — | — | — | — | OnChange: TurnsDecChange |
| [TurnsAz](../../skychart/fu_config_system.lfm:361) | F | — | — | — | — | — | OnChange: TurnsAzChange |
| [TurnsAlt](../../skychart/fu_config_system.lfm:372) | F | — | — | — | — | — | OnChange: TurnsAltChange |

### fu_config_time.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [dt_ut](../../skychart/fu_config_time.lfm:130) | F | — | -99999999 | 99999999 | — | Enabled: False | OnChange: dt_utChange |
| [GregY](../../skychart/fu_config_time.lfm:157) | L | 0 | — | — | — | — | OnChange: GregChange |
| [GregM](../../skychart/fu_config_time.lfm:168) | L | 1 | 1 | 12 | — | — | OnChange: GregChange |
| [GregD](../../skychart/fu_config_time.lfm:186) | L | 1 | 1 | 31 | — | — | OnChange: GregChange |
| [d_yearEdit](../../skychart/fu_config_time.lfm:602) | L | 1 | 1 | 200000 | — | — | OnChange: DateEditChange |
| [LongEdit2](../../skychart/fu_config_time.lfm:692) | L | 10 | 10 | 60 | — | — | OnChange: LongEdit2Change |
| [LongEdit1](../../skychart/fu_config_time.lfm:757) | L | 2 | 2 | 500 | — | — | OnChange: LongEdit1Change |
| [nbstep](../../skychart/fu_config_time.lfm:965) | L | 1 | 1 | 100 | — | — | OnChange: nbstepChanged |
| [stepsize](../../skychart/fu_config_time.lfm:981) | L | 1 | -999 | 999 | — | — | OnChange: stepsizeChanged |
| [fpsedit](../../skychart/fu_config_time.lfm:1450) | L | 2 | 1 | 60 | — | — | OnChange: fpseditChange |

### pr_vodetail.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [DefSize](../../skychart/pr_vodetail.lfm:319) | L | 60 | — | 36000 | — | — | — |
| [DefMag](../../skychart/pr_vodetail.lfm:373) | L | 12 | — | — | — | — | — |

### pu_calendar.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [step](../../skychart/pu_calendar.lfm:120) | L | 1 | 1 | 9999 | — | — | — |
| [magchart](../../skychart/pu_calendar.lfm:838) | F | 6.5 | — | 99 | — | — | — |
| [maglimit](../../skychart/pu_calendar.lfm:851) | F | 4 | — | 99 | MaxLength: 4 | — | — |
| [MinSatAlt](../../skychart/pu_calendar.lfm:875) | L | 5 | — | 30 | — | — | — |

### pu_catgen.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [FloatEdit1](../../skychart/pu_catgen.lfm:3187), [FloatEdit2](../../skychart/pu_catgen.lfm:3204), [FloatEdit3](../../skychart/pu_catgen.lfm:3221) | F | — | — | — | — | — | — |
| [OutlineLineWidth](../../skychart/pu_catgen.lfm:3271) | L | 0 | — | 99 | — | — | — |
| [NebDefaultSize](../../skychart/pu_catgen.lfm:3386) | L | 0 | — | 3600 | — | — | — |

### pu_observatory_db.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [latdeg](../../skychart/pu_observatory_db.lfm:227) | L | 0 | — | 90 | MaxLength: 2 | — | OnExit: latdegChange |
| [latmin](../../skychart/pu_observatory_db.lfm:243), [latsec](../../skychart/pu_observatory_db.lfm:259) | L | 0 | — | 59 | MaxLength: 2 | — | OnExit: latdegChange |
| [longdeg](../../skychart/pu_observatory_db.lfm:312) | L | 0 | — | 180 | MaxLength: 4 | — | OnExit: longdegChange |
| [longmin](../../skychart/pu_observatory_db.lfm:328), [longsec](../../skychart/pu_observatory_db.lfm:344) | L | 0 | — | 59 | MaxLength: 2 | — | OnExit: longdegChange |

### pu_position.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [rot](../../skychart/pu_position.lfm:213) | F | — | -180 | 180 | Digits: 5 | — | — |

### pu_print.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [LongEdit1](../../skychart/pu_print.lfm:155) | L | 0 | — | 100 | — | — | OnChange: LongEdit1Change |
| [LongEdit2](../../skychart/pu_print.lfm:170) | L | 0 | — | 100 | — | — | OnChange: LongEdit2Change |
| [LongEdit3](../../skychart/pu_print.lfm:185) | L | 0 | — | 100 | — | — | OnChange: LongEdit3Change |
| [LongEdit4](../../skychart/pu_print.lfm:200) | L | 0 | — | 100 | — | — | OnChange: LongEdit4Change |
| [copies](../../skychart/pu_print.lfm:276) | L | 1 | 1 | 999 | — | — | OnChange: copiesChange |

### pu_printsetup.lfm

| Instances | Class | Value | MinValue | MaxValue | Formatting / input length | State | Events |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [prtres](../../skychart/pu_printsetup.lfm:56) | L | 0 | — | 600 | — | — | OnChange: prtresChange |
| [bmpw](../../skychart/pu_printsetup.lfm:193) | L | 0 | — | — | — | — | OnChange: bmpwChange |
| [bmph](../../skychart/pu_printsetup.lfm:202) | L | 0 | — | — | — | — | OnChange: bmphChange |

## Standard resource properties and streaming requirements

The following additional property paths occur on the inventoried objects:
`Left`, `Top`, `Width`, `Height`, `Constraints.MaxHeight`, `Hint`, `ParentFont`,
`ParentShowHint`, `ShowHint`, `TabOrder`, `Tag`, `AnchorSideLeft.Control`,
`AnchorSideLeft.Side`, `AnchorSideTop.Control`, and `AnchorSideTop.Side`.
`ReadOnly`, `Enabled`, and `MaxLength` are included in the numeric tables because
they affect input vectors. Geometry and tab order are integer-valued resource data;
font/hint/state flags are Boolean literals. These are inherited resource paths, not additional custom numeric declarations. Anchor control references name sibling controls; the resource
side symbols used here are `asrBottom` and `asrCenter`.

The resources use `ParentFont` false, `ParentShowHint` false and `ShowHint` true
where specified. Heights, widths, positions, tab order and height constraints vary
by instance and must remain loadable with their original resource values. Some
resources omit these flags. Read-only chart outputs are `fw00` and `ft0`–`ft10`;
`dt_ut` starts explicitly disabled. Callers also change enabled state for date,
simulation and VO controls, change `step.Visible`, and use the height of coordinate
and year edits to size adjacent controls. A replacement must remain usable as a
normal form-owned, parented, focusable control with these resource references.

Hints often advertise a lower bound of zero where `MinValue` is absent. Examples
include catalog field selectors (`0..10`), field widths (`0..360`), magnitudes
(`0..99`), dimensions (`0..1000`), coordinate fields and printer settings. These are
user-facing expectations, not proof of the default minimum or enforcement.
The observatory database latitude degree edit has `MaxLength` 2; its longitude
degree edit has `MaxLength` 4. Their requested maxima are 90 and 180 respectively.
The separate observatory configuration uses floating degree edits with `MaxLength`
12 and `Decimals` 0. Do not merge these distinct configurations.

Required form-streaming outcomes are: both exact class names resolve; all used
property paths and `ntFixed` deserialize; component names, tags, sibling anchors
and method-name event references resolve; application field references point to
the loaded controls; and the existing forms load without unknown-property,
unknown-class or event-binding failures. Omitted properties must be recorded
separately from explicit zeros. Construction, resource loading and subsequent
application initialization must have distinct snapshots: streamed settings can be
superseded by caller assignments. The tables do not prescribe a serialization
implementation, property order independence, or a textual save format.

## Caller input/output expectations

The following requirements describe application data flow. They do not claim that
the original component already satisfies every input case. Exact resulting text,
precision, validation and notification behavior require the runtime vectors below.

| Caller evidence | Declarative input/output expectation |
| --- | --- |
| [fu_config_chart.pas:432](../../skychart/fu_config_chart.pas:432), [519](../../skychart/fu_config_chart.pas:519), [929](../../skychart/fu_config_chart.pas:929) | `fw0`–`fw9` receive programmatic values and runtime `OnExit` assignment to `FWExit`. A positive value at that handler updates the field selected by `Tag`, then refreshes displayed fields. This positivity check is application policy, not a component minimum. Read-only `ft` edits receive values programmatically. |
| [fu_config_chart.pas:468](../../skychart/fu_config_chart.pas:468), [777](../../skychart/fu_config_chart.pas:777) | `equinox2.Text` receives application equinox text with J/B markers removed and the date label replaced by `2000.0`. Nonblank text is retained as the chart equinox; `Value` is also consumed for date calculation. `epoch2` uses both a blank-text check and numeric value. Required recording must compare numeric reads with the retained text. |
| [fu_config_chart.pas:970](../../skychart/fu_config_chart.pas:970) | Magnitude and dimension handlers read `Value`; `Tag` routes `fsmag`, `fmag`, and `fdim` entries to the corresponding filter arrays. Application lock flags suppress initialization updates. `fBigNebLimit` is initialized with an application-rounded value and read back numerically. This does not prove component rounding. |
| [fu_config_catalog.pas:718](../../skychart/fu_config_catalog.pas:718), [1403](../../skychart/fu_config_catalog.pas:1403), [418](../../skychart/fu_config_catalog.pas:418) | Paired selectors exchange numeric catalog field limits with the application; tags choose the catalog row and the two change handlers choose column 1 or 2. `maxrows` exchanges the maximum record count. |
| [fu_config_observatory.pas:308](../../skychart/fu_config_observatory.pas:308), [782](../../skychart/fu_config_observatory.pas:782), [816](../../skychart/fu_config_observatory.pas:816) | Coordinate edits accept application-produced degree/minute/second strings through `Text`. At exit or Return, a degree value with positive fractional part is consumed directly; otherwise the application combines degree, minute/60 and second/3600. Separate selectors supply hemisphere signs. A zero-decimal display request must not be assumed to discard fractional numeric input. These are separate numeric fields, not evidence of a sexagesimal parser. |
| [pu_observatory_db.pas:326](../../skychart/pu_observatory_db.pas:326), [355](../../skychart/pu_observatory_db.pas:355), [391](../../skychart/pu_observatory_db.pas:391) | The database dialog uses six `TLongEdit` coordinate fields, receives string parts, and combines their numeric values at exit; hemisphere selectors supply signs. Integer seconds here differ from the floating seconds in the configuration frame. |
| [fu_config_observatory.pas:370](../../skychart/fu_config_observatory.pas:370), [837](../../skychart/fu_config_observatory.pas:837), [915](../../skychart/fu_config_observatory.pas:915), [1045](../../skychart/fu_config_observatory.pas:1045) | Altitude, pressure, temperature and horizon picture parameters exchange numeric values. Humidity displays the stored fraction multiplied by 100 and writes it divided by 100; lapse rate uses multiplication/division by 1000. These unit conversions belong to callers. |
| [fu_config_solsys.pas:656](../../skychart/fu_config_solsys.pas:656), [1081](../../skychart/fu_config_solsys.pas:1081), [1379](../../skychart/fu_config_solsys.pas:1379) | GRS longitude, magnitude limits and differences exchange values. GRS drift uses multiplication/division by 365.25 in the caller. Asteroid magnitude is read only after a nonblank text check; the asteroid count limit is consumed numerically. |
| [fu_config_system.pas:399](../../skychart/fu_config_system.pas:399), [637](../../skychart/fu_config_system.pas:637) | Telescope-turn edits receive absolute values and write values with a separately selected sign. Omitted resource bounds do not establish support for every signed or floating value. |
| [fu_config_time.pas:493](../../skychart/fu_config_time.pas:493), [837](../../skychart/fu_config_time.pas:837), [859](../../skychart/fu_config_time.pas:859), [1153](../../skychart/fu_config_time.pas:1153) | Date and Gregorian-boundary edits feed integer date calculations. Previous/next-year actions compare `Value` with `MinValue`/`MaxValue` before increment/decrement. `dt_ut` receives a numeric value scaled to seconds and also application-formatted caption text, then returns a value divided by 3600. Simulation count, step size, refresh delay, labels and animation frame rate exchange integer-compatible values. Date validity is not a control contract established here. |
| [fu_config_time.pas:573](../../skychart/fu_config_time.pas:573), [1271](../../skychart/fu_config_time.pas:1271), [u_constant.pas:57](../../skychart/u_constant.pas:57) | `nbstep.MaxValue` changes between 100 and 500, including through `MaxAstSim` and `MaxPlSim`. Record the effect on an existing value/text when the bound changes; do not assume automatic correction. |
| [pu_calendar.pas:1104](../../skychart/pu_calendar.pas:1104), [1229](../../skychart/pu_calendar.pas:1229), [2370](../../skychart/pu_calendar.pas:2370) | Magnitude and altitude text is passed to application consumers, while `step` is consumed both as text (including change comparisons) and as a number for date stepping. Numeric-equivalent text may still be distinguishable to these callers. |
| [pu_catgen.pas:805](../../skychart/pu_catgen.pas:805), [1127](../../skychart/pu_catgen.pas:1127), [3053](../../skychart/pu_catgen.pas:3053) | Equinox, epoch and magnitude are exchanged numerically and persisted via floating-value configuration operations. Equinox outside 1800–2100 produces an application confirmation using `Text`; this is not an edit range. Nebula size and outline width use integer configuration operations. |
| [pu_voconfig.pas:859](../../skychart/pu_voconfig.pas:859), [995](../../skychart/pu_voconfig.pas:995), [pr_vodetail.pas:356](../../skychart/pr_vodetail.pas:356) | VO default magnitude and size receive application configuration values and are saved numerically; size enabled state changes with object selection. |
| [pu_position.pas:148](../../skychart/pu_position.pas:148), [pu_main.pas:4624](../../skychart/pu_main.pas:4624) | Rotation receives degrees converted from application radians; accepted dialog values are converted back to radians in the caller. |
| [pu_print.pas:131](../../skychart/pu_print.pas:131), [179](../../skychart/pu_print.pas:179), [pu_printsetup.pas:172](../../skychart/pu_printsetup.pas:172) | Margins, copies, resolution and bitmap dimensions exchange integer-compatible settings; preset actions also assign values. Recording must not send a print job. |
| [fu_config_calendar.pas:46](../../skychart/fu_config_calendar.pas:46), [fu_config_display.pas:1280](../../skychart/fu_config_display.pas:1280) | Graph height and proper-motion year settings exchange numeric values through their change handlers. |

[pu_main.pas:2740](../../skychart/pu_main.pas:2740) explicitly selects `.` as the
application decimal separator and `,` as the thousands separator. This is U
configuration evidence. S establishes floating conversion uses current RTL settings;
exact accepted grammar and standalone locale defaults still need R.

The historical usage-only version left grammar, ranges, fallback and event policy
open. The S contracts above now resolve component policy, including exponent-key
support, zero fallback, range-limited reads, and focus recovery requests. They do
not claim actual RTL grammar/output or widgetset observations.

## Additional caller-created controls (U/S; outside the 147 resource inventory)

No additional numeric class is declared in enhedits beyond `TRightEdit`, `TLongEdit`
and `TFloatEdit`. Calendar integration creates more instances of the latter two.
The following actual caller classes belong to **jdcalendar**, not enhedits; their
presence must not lead a harness author to count them as new enhedits resources.

| Caller class / exact ancestor | Relevant typed surface and use |
| --- | --- |
| `TJDMonthlyCalendar` / `TPanel` | Published `JD: double`, `Year`, `Month`, `Day: integer`, `onDateSelect`, `onDblClick: TNotifyEvent`; creates year/month integer edits and a floating Julian edit |
| `TJDCalendarDialog` / `TCommonDialog` | Published `JD: double`, `BorderStyle: TFormBorderStyle`, `Caption: string`, `font: TFont`; public `Execute: boolean`; constructs calendar dialog used by time settings and script engine |
| `TJDDatePicker` / `TCustomEditButton` | Published `JD: double`, `Caption: string`, inherited `OnChange`, `Constraints`, and `ReadOnly` default True; creates calendar dialog on button action; used for calendar Date1/Date2 and GRS date |
| `TTimePicker` / `TCustomPanel` | Published `Time: TDateTime`, `OnChange: TNotifyEvent`, `Enabled: boolean`; creates three integer edits; used by calendar Time |

Sources: [caller declarations](../../skychart/component/jdcalendar/jdcalendar.pas:65),
[calendar construction](../../skychart/component/jdcalendar/jdcalendar.pas:254),
[time construction](../../skychart/component/jdcalendar/jdcalendar.pas:892),
[calendar resources](../../skychart/pu_calendar.lfm:135),
[time-settings dialog creation](../../skychart/fu_config_time.pas:367),
[script dialog creation](../../skychart/pu_scriptengine.pas:2673).
These are integration facts, not a full replacement specification for jdcalendar.
Dialog/picker constructor dates depend on the current date; their caption starts
as `JD calendar`, the dialog border as `bsDialog`, and picker read-only state True.
Time-picker construction takes the current time, so no fixed numeric initial time
is claimed. Freeze or record the clock for any integration recording.

| Dynamically created edit | Requested numeric configuration | Other caller requirements |
| --- | --- | --- |
| Calendar year, `TLongEdit` | Maximum 20000, then minimum −20000 | `BorderStyle` `bsNone`; caller appends ` AD/BC` to generated hint; `OnChange` DateChange |
| Calendar month, `TLongEdit` | Maximum 12, then minimum 1 | `BorderStyle` `bsNone`; `OnChange` DateChange |
| Calendar Julian day, `TFloatEdit` | Decimals 1, Digits 5, `ntFixed`; minimum −5583575, then maximum 9026275 | `BorderStyle` `bsNone`; `OnChange` JDChange |
| Time hour, `TLongEdit` | Value 0, minimum 0, maximum 23 | `OnChange` EditChange |
| Time minute/second, two `TLongEdit` | Each Value 0, minimum 0, maximum 59 | `OnChange` EditChange |

Calendar refresh writes values while its caller lock suppresses recursive updates.
Year conversion uses AD/BC display with no year zero and astronomical numbering at
the public year boundary. This conversion belongs to the calendar caller.
Time assignment writes two-digit strings through `Text`. Reading `Time` cleans each
field to at most two ASCII digits and returns hours/minutes/seconds as a day fraction;
that caller-side cleanup is **not** `TLongEdit` parsing or range enforcement. Child
changes forward the time-picker itself as sender when unlocked. Enabled assignments
affect the three child edits and separator labels; the getter reads hour enabled
state. These callers use no `As…` convenience view.

## TMouseUpDown: ownership, used API and behavior (S/U)

### Separate component provenance and removal boundary

`TMouseUpDown` is declared in `cu_radec`, directly descends from LCL `TUpDown`,
and is registered in the CDC palette alongside `TRaDec`. The `radec` package
registers `cu_radec`; its metadata lists that unit and `radec.lrs`, LCL/FCL
requirements and run/design-time use. The enhedit package lists `enhedits.pas`
and does not own this class. The inspected `cu_radec` imports contain no enhedits
dependency. The matching application callers import `cu_radec`.

Thus, if the removal target is `skychart/component/enhedits/`, MouseUpDown is a
**separate retainable dependency** in `skychart/component/radec/`, not another
class to delete with that directory. This is a filename, declaration, import and
package-membership conclusion; no removal was performed. Retaining it still
requires preserving the radec package/unit and inherited LCL dependency. A broader
removal of components would need its own scope decision.

`cu_radec.pas` carries `SPDX-License-Identifier: GPL-2.0-or-later` and a 2005
Patrick Chevalley copyright and GPL notice; `radec.pas` has the same SPDX
identifier. The inspected application Pascal callers also carry
`GPL-2.0-or-later` identifiers. The component-wide notice explicitly directs
readers to individual component files. Package membership, class names, palette
registration, bitmap filenames and this document's GPL-3.0-or-later metadata
supply **no additional license grant**. The enhedits header's historical
public-domain claim about TRightEdit does not apply to MouseUpDown. No license
is inferred for uninspected resources or dependencies from proximity alone.
The original `radec.lrs` and bitmap payloads were not inspected.

### Exact custom surface and inherited used surface

The subclass adds no numeric property, published property, enumeration or event
type. Its public constructor takes `AOwner: TComponent` and overrides inherited
construction; its public destructor overrides inherited destruction. Construction
assigns its own wheel handler to inherited `OnMouseWheel`. Destruction adds no
custom observable action. Its protected wheel handler receives `Sender: TObject`,
`Shift: TShiftState`, `WheelDelta: integer`, `MousePos: TPoint` and mutable
`Handled: boolean`; it is not a new published event.

The following inherited numeric/event types are documented by public
[TUpDown](https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tupdown.html)
and [TCustomUpDown](https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tcustomupdown.html).
They are reference API facts, not measured RTTI from the application binary.

| Used or wheel-relevant property | Inherited type / compatibility role |
| --- | --- |
| Position, Min, Max | `SmallInt`; signed 16-bit position and endpoints |
| Increment | `Integer`; step size |
| Associate | `TWinControl`; linked edit |
| Wrap, Thousands, ArrowKeys | `Boolean`; endpoint wrapping, text separators, associated cursor keys |
| OnClick | `TUDClickEvent`; `Sender: TObject` and `Button: TUDBtnType` |
| OnChangingEx | `TUDChangingEventEx`; `Sender: TObject`, mutable Boolean permission, `NewValue: smallint`, `Direction: TUpDownDirection` (also confirmed by TimeVal caller signature) |
| OnChanging | `TUDChangingEvent`; inherited permission event; not explicitly invoked by the subclass wheel handler |
| OnMouseWheel | `TMouseWheelEvent`; installed by subclass construction |
| Enabled, Visible | `Boolean`; input availability and display |

Button values exercised by the custom wheel path are `btPrev` and `btNext`;
directions are `updDown` and `updUp`. `updNone` also occurs in the source's wheel
setup. These names are API symbols; their numeric ordinals are not established
here. Unlike an edit, MouseUpDown has no custom `Value`, `Text`, `MinValue`,
`MaxValue`, `Decimals`, `NumericType`, validation-on-exit or As… properties.
`Text` in the inventory's associations belongs to the separate edit control.

Used inherited resource paths additionally include `Tag`, `Left`, `Top`, `Width`,
`Height`, `TabOrder`, `Constraints.MaxHeight`, `AnchorSideTop.Control` and
`AnchorSideTop.Side`. Callers read/write `Parent` and `Associate`, assign `Hint`
and `Enabled`, and resize `Height`. These are inherited layout/state metadata,
not subclass declarations. Effective defaults and exact inherited RTTI must be
captured from the linked LCL. Public
[Increment documentation](https://lazarus-ccr.sourceforge.io/docs/lcl/comctrls/tcustomupdown.increment.html)
specifies default step 1. The subclass sets no position/range/increment/wrap or
separator defaults of its own. In particular, UpDown1's omitted Max and all omitted
Wrap/Thousands settings below remain omissions, not newly established defaults.

### Distinguishable value and mouse contracts

The constructor-installed wheel behavior has the following S expectations:

| Stimulus or condition | Source-derived externally distinguishable outcome |
| --- | --- |
| Negative wheel delta | Requests one decrement of Increment; direction updDown and click button btPrev |
| Positive or zero wheel delta | Requests one increment of Increment; direction updUp and click button btNext; zero is not ignored |
| Different magnitudes with the same sign | Same single requested step per delivered handler invocation; no magnitude scaling or residual-delta accumulation |
| Candidate crosses an endpoint, Wrap false | Proposes that endpoint, including a proposal equal to an already reached endpoint |
| Candidate crosses an endpoint, Wrap true | Uses inclusive wrap with overshoot retained. For bounds 0–10 and Increment 3, moving up from 9 proposes 1 and down from 1 proposes 9. Overshoots spanning multiple intervals are not repeatedly normalized by the subclass |
| OnChangingEx attached | Receives self as sender, an initially allowed change, proposed position and direction before the subclass assigns Position |
| Permission vetoed | Subclass makes no subsequent Position assignment or OnClick call; changes already made by the caller inside the permission event remain possible |
| Permission allowed | Subclass assigns Position, then explicitly invokes assigned OnClick with self and the directional button, even for an endpoint proposal that does not move Position |
| Shift, pointer location, Handled | Shift and pointer location do not alter the custom step; the handler leaves Handled unchanged, including on veto |

The wheel path reads the sender's TUpDown settings when the sender is a TUpDown,
but delivers permission/click callbacks on the handler-owning instance. Installed
normal usage has the same sender and owner. A mismatched sender is outside the
caller contract and must not be used as an original-usage baseline.

Position assignment, associated-edit synchronization, direct range setters, arrow
button clicks, held-button repetition, cursor keys, grouping and inherited mouse
processing remain LCL operations. The subclass does not replace their algorithms.
Do not assume an explicit Position write is equivalent to wheel input or directly
calling OnClick. The custom wheel handler does not itself invoke OnChanging or
set Handled true. Inherited dispatch may add notifications or continue wheel
processing; duplicate steps, exact event order/count and parent propagation remain
runtime questions. Replacing OnMouseWheel after construction displaces this hook;
observers must preserve it. Wheel delivery over an associated edit may differ from
delivery over the arrows. No source-derived promise of text parsing, arbitrary
precision, date carry or component-level zero skipping is made for this subclass.

### All direct MouseUpDown resource instances (U)

There are **40 instances: 29 display, 9 time, 1 solar-system, 1 main form**.
The original **147 Float/Long instances remain separate and unchanged**. Their
union is **187 direct resource controls across 16 application form resources**:
the former 15 plus `pu_main.lfm`. Direct MouseUpDown usage adds one form because
the other three resources already contain Float/Long edits.

In the following tables a dash means omitted, not an effective default. Endpoint,
position and increment cells preserve explicit resource values. No direct instance
streams Wrap, ArrowKeys, OnChanging, OnMouseWheel, Enabled or a standalone
MouseUpDown OnChange. No display arrow streams OnClick or OnChangingEx. Only the
two display rotation arrows identified below stream Visible false. The geometry
column is Left/Top/Width/Height followed by TabOrder; CH means explicit
Constraints.MaxHeight. Other omitted layout flags remain omitted.

#### fu_config_display.lfm

| Instance | Tag | Associate | Min | Max | Position | Increment | Thousands | Events / state | Geometry; TabOrder; CH |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [labelmagStar](../../skychart/fu_config_display.lfm:2862) | 1 | Edit1 | 0 | 10 | 1 | — | — | — | 248/20/17/25; 2; 25 |
| [labelmagVar](../../skychart/fu_config_display.lfm:2886) | 2 | Edit2 | 0 | 10 | 1 | — | — | — | 248/45/17/25; 7; 25 |
| [labelmagMult](../../skychart/fu_config_display.lfm:2899) | 3 | Edit3 | 0 | 10 | 1 | — | — | — | 248/71/17/25; 12; 25 |
| [labelmagNeb](../../skychart/fu_config_display.lfm:2923) | 4 | Edit4 | 0 | 10 | 1 | — | — | — | 248/96/17/25; 17; 25 |
| [labelmagSol](../../skychart/fu_config_display.lfm:2947) | 5 | Edit5 | 0 | 10 | 1 | — | — | — | 248/121/17/25; 22; 25 |
| [labelSizeStar](../../skychart/fu_config_display.lfm:2982) | 1 | Edit6 | 4 | 48 | 6 | — | — | — | 386/20/17/25; 4; 25 |
| [labelsizeVar](../../skychart/fu_config_display.lfm:3006) | 2 | Edit7 | 4 | 48 | 6 | — | — | — | 386/45/17/25; 9; 25 |
| [labelsizeMult](../../skychart/fu_config_display.lfm:3030) | 3 | Edit8 | 4 | 48 | 6 | — | — | — | 386/71/17/25; 14; 25 |
| [labelsizeNeb](../../skychart/fu_config_display.lfm:3054) | 4 | Edit9 | 4 | 48 | 6 | — | — | — | 386/96/17/25; 19; 25 |
| [labelsizeSol](../../skychart/fu_config_display.lfm:3078) | 5 | Edit10 | 4 | 48 | 6 | — | — | — | 386/121/17/25; 24; 25 |
| [labelsizeConst](../../skychart/fu_config_display.lfm:3102) | 6 | Edit11 | 4 | 48 | 6 | — | — | — | 386/197/17/25; 27; 25 |
| [labelsizeMisc](../../skychart/fu_config_display.lfm:3126) | 7 | Edit12 | 4 | 48 | 6 | — | — | — | 386/222/17/25; 30; 25 |
| [labelsizeChartInfo](../../skychart/fu_config_display.lfm:3150) | 8 | Edit13 | 4 | 48 | 6 | — | — | — | 386/248/17/25; 33; 25 |
| [labelsizeobslist](../../skychart/fu_config_display.lfm:3203) | 9 | Edit14 | 4 | 48 | 6 | — | — | — | 386/273/17/25; 35; 25 |
| [labelRotStar](../../skychart/fu_config_display.lfm:3336) | 1 | Edit15 | 0 | 360 | 6 | 15 | — | — | 46/20/17/25; 9; 25 |
| [labelRotVar](../../skychart/fu_config_display.lfm:3350) | 2 | Edit16 | 0 | 360 | 6 | 15 | — | — | 46/45/17/25; 10; 25 |
| [labelRotMult](../../skychart/fu_config_display.lfm:3364) | 3 | Edit17 | 0 | 360 | 6 | 15 | — | — | 46/71/17/25; 11; 25 |
| [labelRotNeb](../../skychart/fu_config_display.lfm:3378) | 4 | Edit18 | 0 | 360 | 6 | 15 | — | — | 46/96/17/25; 12; 25 |
| [labelRotSol](../../skychart/fu_config_display.lfm:3392) | 5 | Edit19 | 0 | 360 | 6 | 15 | — | — | 46/121/17/25; 13; 25 |
| [labelRotConst](../../skychart/fu_config_display.lfm:3406) | 6 | Edit20 | 0 | 360 | 6 | 15 | — | — | 46/197/17/25; 14; 25 |
| [labelRotMisc](../../skychart/fu_config_display.lfm:3420) | 7 | Edit21 | 0 | 360 | 6 | 15 | — | — | 46/222/17/25; 15; 25 |
| [labelRotChartInfo](../../skychart/fu_config_display.lfm:3434) | 8 | Edit22 | 0 | 360 | 6 | 15 | — | Visible: False | 46/248/17/25; 16; 25 |
| [labelRotobslist](../../skychart/fu_config_display.lfm:3449) | 9 | Edit23 | 0 | 360 | 6 | 15 | — | Visible: False | 46/273/17/25; 17; 25 |
| [labelRotAst](../../skychart/fu_config_display.lfm:3475) | 10 | Edit28 | 0 | 360 | 6 | 15 | — | — | 46/146/17/25; 19; 25 |
| [labelRotCom](../../skychart/fu_config_display.lfm:3500) | 11 | Edit29 | 0 | 360 | 6 | 15 | — | — | 46/170/17/25; 21; 25 |
| [labelmagAst](../../skychart/fu_config_display.lfm:3534) | 10 | Edit24 | 0 | 10 | 1 | — | — | — | 248/147/17/25; 38; 25 |
| [labelsizeAst](../../skychart/fu_config_display.lfm:3569) | 10 | Edit25 | 4 | 48 | 6 | — | — | — | 386/147/17/25; 41; 25 |
| [labelmagCom](../../skychart/fu_config_display.lfm:3601) | 11 | Edit26 | 0 | 10 | 1 | — | — | — | 248/172/17/25; 43; 25 |
| [labelsizeCom](../../skychart/fu_config_display.lfm:3636) | 11 | Edit27 | 4 | 48 | 6 | — | — | — | 386/172/17/25; 46; 25 |

#### fu_config_time.lfm

| Instance | Tag | Associate | Min | Max | Position | Increment | Thousands | Events / state | Geometry; TabOrder; CH |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [d_year](../../skychart/fu_config_time.lfm:445) | — | — | -32768 | 32767 | 0 | — | False | OnClick: DateClick | 135/20/13/28; 1; — |
| [d_month](../../skychart/fu_config_time.lfm:471) | — | d_monthEdit | 1 | 12 | 1 | — | False | OnClick: DateChange | 194/20/13/28; 3; — |
| [d_day](../../skychart/fu_config_time.lfm:498) | — | d_dayEdit | 1 | 31 | 1 | — | False | OnClick: DateChange | 255/20/13/28; 5; — |
| [t_hour](../../skychart/fu_config_time.lfm:523) | — | t_hourEdit | 0 | 23 | 0 | — | False | OnClick: TimeChange | 114/71/13/28; 8; — |
| [t_min](../../skychart/fu_config_time.lfm:550) | — | t_minEdit | 0 | 59 | 0 | — | False | OnClick: TimeChange | 185/71/13/28; 10; — |
| [t_sec](../../skychart/fu_config_time.lfm:565) | — | t_secEdit | 0 | 59 | 0 | — | False | OnClick: TimeChange | 254/71/13/28; 12; — |
| [UpDown1](../../skychart/fu_config_time.lfm:997) | — | nbstep | 1 | — | 1 | — | — | OnClick: UpDown1Click | 252/47/17/28; 6; — |
| [UpDown2](../../skychart/fu_config_time.lfm:1008) | — | stepsize | -999 | 999 | 1 | — | — | OnClick: UpDown2Click | 392/47/17/28; 7; — |
| [UpDown3](../../skychart/fu_config_time.lfm:1437) | — | fpsedit | 1 | 60 | 2 | — | — | OnClick: UpDown3Click | 241/180/17/28; 5; 28 |

#### fu_config_solsys.lfm

| Instance | Tag | Associate | Min | Max | Position | Increment | Thousands | Events / state | Geometry; TabOrder; CH |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [astnummonth](../../skychart/fu_config_solsys.lfm:1749) | — | astnummonthEdit | 2 | 12 | 2 | — | — | — | 228/41/17/32; 3; — |

#### pu_main.lfm

| Instance | Tag | Associate | Min | Max | Position | Increment | Thousands | Events / state | Geometry; TabOrder; CH |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [TimeVal](../../skychart/pu_main.lfm:3163) | — | EditTimeVal | -999 | 999 | 1 | — | False | OnChangingEx: TimeValChangingEx | 36/0/17/21; 0; — |

In time settings, d_year, d_month and d_day additionally anchor their top to
`d_yearEdit` with side `asrCenter`; t_hour and t_min anchor to `t_hourEdit` with
the same side. t_sec has neither anchor path. astnummonth anchors its top to
`Label207` with side `asrCenter`. These are the only additional explicit paths
on the 40 arrows beyond the table columns.

### Matching callers and association contracts (U)

| Caller evidence | Required integration observations |
| --- | --- |
| [display handlers](../../skychart/fu_config_display.pas:1137), [initialization](../../skychart/fu_config_display.pas:1635) | Each arrow's Associate is an ordinary TEdit. Edit1–Edit5 and Edit24/Edit26 use OnChange `labelmagChange`; Edit6–Edit14 and Edit25/Edit27 use `LabelsizeChange`; Edit15–Edit23 and Edit28/Edit29 use `LabelRotChange`. Each edit has the same explicit tag as its arrow. Handlers parse edit text as an integer and update the corresponding label-magnitude, size or orientation entry only on successful parsing and when LockChange is false. Initialization writes arrow Position from configuration, rounding magnitude/orientation; size uses integer configuration. This is edit OnChange routing, not an arrow OnChange. |
| [time refresh](../../skychart/fu_config_time.pas:480), [year click](../../skychart/fu_config_time.pas:855) | d_year intentionally has no Associate. DateClick uses the button direction to increment/decrement separate d_yearEdit within its 1–200000 edit bounds; its arrow Position stays SmallInt. Refresh writes year to the edit, month/day/hour/minute/second to their arrow Positions. AD/BC is caller policy. |
| [date/time handlers](../../skychart/fu_config_time.pas:841) | d_monthEdit/d_dayEdit have OnChange DateEditChange; t_hourEdit/t_minEdit/t_secEdit have OnChange TimeEditChange. Date logic changes d_day.Max to the selected month's day count. Time logic consumes arrow Positions as hours/minutes/seconds. System-time selection disables all six date/time arrows and edits. DateChange and TimeChange add Darwin-specific refresh behavior. |
| [simulation clicks](../../skychart/fu_config_time.pas:957), [bound changes](../../skychart/fu_config_time.pas:574) | UpDown1 associates with TLongEdit nbstep (OnChange nbstepChanged); its Max changes with nbstep.MaxValue to 100/500 and via MaxAstSim/MaxPlSim. UpDown2 associates with TLongEdit stepsize (OnChange stepsizeChanged). Its click handler replaces Position 0 with 1 for btNext or −1 for btPrev. UpDown3 associates with TLongEdit fpsedit (OnChange fpseditChange). All three click handlers add Darwin-specific edit refreshes. |
| [main time controls](../../skychart/pu_main.pas:2333) | EditTimeVal OnChange is EditTimeValChange: successfully parsed zero text becomes `1`, invalid text gives Position fallback 1. TimeValChangingEx changes current positive Position to −1, otherwise to 1, when proposed NewValue is zero, then vetoes the pending change. It mirrors the current Position to script controls during the permission callback, before any later allowed assignment. Script references here are aliases, not new MouseUpDown constructions. Caller also assigns Hint and toggles Enabled. No scripts are executed for this specification. |
| [solar-system consumer](../../skychart/fu_config_solsys.pas:1412) | astnummonth associates with ordinary TEdit astnummonthEdit, which has no streamed OnChange. The preparation caller reads Position and uses one fewer interval than the month count. Record synthetic argument preparation only; do not run asteroid computation, callbacks, downloads or file actions. |
| [application DPI handling](../../skychart/uscaledpi.pas:121), [varobs counterpart](../../varobs/uscaledpi.pas:112) | Both treat TUpDown descendants through inherited Associate. Scaling detaches and reattaches the same associate. For TRaDec children the application sets lockchange true during reassociation and false afterward; the varobs copy leaves it true. This is a static caller difference, not an executed defect result. No matching varobs resource instances were found. |

**Binding discrepancy requiring recording:** d_month and d_day stream OnClick
`DateChange`, but the inspected declaration/definition of DateChange takes only
Sender. Inherited OnClick uses both Sender and Button. These names and signatures
are retained as actual source/resource facts; the document does not invent a
second parameter or silently rebind them. Whether original resource loading binds
or invokes these safely is unmeasured. TimeChange, DateClick and UpDown1/2/3Click
have the two-argument button signature. No successful binding is claimed.

### Indirect MouseUpDown inventory through TRaDec (U/S)

[TRaDec construction](../../skychart/component/radec/cu_radec.pas:370) creates
three arrows, owned by and parented to each TRaDec: ArrowDeg, ArrowMin, ArrowSec.
They associate with ordinary EditDeg, EditMin, EditSec, each initially text `0`.
Degree is initially Min 0 / Max 23. Kind assignments set its range to 0–23 for
RA, −89–89 for DE or Alt, and 0–359 for Az. Minute/second bounds, step, Wrap,
Thousands and Position are inherited settings, not explicitly configured here;
particularly, do not assume minute/second Max 59. No arrow click or permission
callback is attached by TRaDec. Its edits use EditChange, forwarding TRaDec as
OnChange sender when lockchange is false. Enabled writes affect edits and labels;
the source does not explicitly set the arrows' Enabled. Association-dependent
arrow state remains a runtime observation.

All matching resource parents are enumerated below. Each contributes exactly
three construction sites per loaded instance, not three streamed arrow objects.
Parent tags and events are separate from the child arrows' omitted tags/events.

| Resource / caller pair | TRaDec parents and explicit configuration | Arrows implied by construction |
| --- | --- | --- |
| [fu_config_chart](../../skychart/fu_config_chart.lfm:2195) | RaDec1–RaDec11: DE, OnChange DegSpacingChange, tags omitted for RaDec1 then explicit 1–10. RaDec12–RaDec22: RA, OnChange HourSpacingChange, tags omitted for RaDec12 then explicit 1–10. All Enabled true; Value omitted. Corresponding Pascal fields and tag-based spacing handlers are present. | 66 |
| [pu_position](../../skychart/pu_position.lfm:50) | long: Az, lat: Alt, both CoordChange; ra: RA and de: DE, both EqChange; Fov: Az, no OnChange. All Enabled true; Value and Tag omitted. Pascal caller exchanges coordinate/FOV values, with angular/unit conversions belonging to that caller. | 15 |
| [pu_zoom](../../skychart/pu_zoom.lfm:109) | RaDec1: Az, Value 0, Enabled true, OnChange RaDec1Change, Tag omitted. Caller synchronizes FOV with the trackbar under LockFov. | 3 |
| [pu_mosaic](../../skychart/pu_mosaic.lfm:26) | Ra: RA, OnChange RaChange; De: DE, OnChange DeChange. Both Enabled true; Value and Tag omitted. Corresponding Pascal caller reads/writes center coordinates and marks mosaic updates. | 6 |
| [VO demo pr_vodetail](../../skychart/component/vo/demo/pr_vodetail.lfm:194) | RaDec1: RA, Value 0.71166666666666; RaDec2: DE, Value 41.2641666666666; RaDec3: Az, Value 0.5. All Enabled false; Tag and OnChange omitted. Corresponding demo Pascal fields/import and Enabled consumer match. This is distinct from skychart/pr_vodetail.lfm in the original 147 inventory. | 9 |

The application therefore has **30 TRaDec resource parents implying 90 dynamic
MouseUpDown arrows**. Adding direct arrows gives **130 application MouseUpDown
instances per one load of each relevant resource**, not measured live allocation.
The affected application resource union is **18 forms**: the original 15 plus
`pu_main`, `pu_zoom`, `pu_mosaic` (`pu_position` was already included). The separate
VO demo adds 3 parents / 9 arrows / 1 form: **139 MouseUpDown instances and 19
form resources including that demo**. These totals exclude calendar/time-picker
edits, which remain separately described above, and do not add TRaDec parent
objects to the three requested control-class counts. Thus direct requested-class
resources total 187; with application dynamic arrows they account for 277 controls,
or 286 including demo arrows. Dynamic counts are construction expectations, not
recorded object counts. No other TMouseUpDown construction or TRaDec resource
match was found in the checkout-wide Pascal/LFM search.

## Required runtime recordings: unshipped isolated harness

A separate authorized recording session may compile/link the **UNCHANGED pinned
ORIGINAL enhedits/cu_radec units** with the **SAME pinned compiler** in this
repository's throwaway isolated build VM/container with a graphical widgetset,
then invoke their public API through a separate harness. This is original-implementation
runtime evidence, not a reimplementation. Record source hashes, original commit,
toolchain, platform and exact harness build/invocation commands. Existing opaque
original binaries/artifacts are optional, not required. No application/component
code executes on the operator host. Rewritten/recreated replacement logic or stubs
must never masquerade as the original implementation. This authoring clarification
changes no code or expectations and performs no runtime execution.
The recording environment should have no production account, personal data, host
credential mounts, shared clipboard containing host data, or service/network actions.
Use synthetic configuration and input. Printing, remote catalogs and other external
application actions must remain inactive.

The harness is a measurement instrument, not a shipped replacement. It may create
controls from those unchanged original units or optional opaque artifacts, inspect
their published RTTI, read/write the usage-required properties, resolve public enum
metadata, attach event observers and
load permitted resource fixtures. Do not use RTTI to speculate about internal
algorithms or emit unrelated API as requirements. Record exact property type names,
kind/size where available, enum symbols, readability/writability and published event
types. Distinguish absent metadata, unsupported probes and exceptions from success.
Do not assume a displayed rounded value equals the stored numeric value.

Record fresh construction, parent/handle creation, resource loading, application
initialization, focus entry, each input action, focus exit and message-queue settling
as distinct stages. Compare event-only observation with snapshots that read `Value`:
getters may change state or trigger errors. Event records need sequence numbers,
event name, sender identity, input action and available text/value/bounds snapshots.
Include key/modifier arguments before and after handlers where observable. Record
any exception and its stage, validation feedback and focus movement. Observers must
not silently replace application handlers or alter key arguments; record whether a
run observes standalone controls or real caller handlers with their lock flags.

Every result needs a vector ID, original binary/artifact digest, build identifier,
OS/architecture, LCL/FPC versions when known, widgetset, locale/separators, initial
state, explicit action sequence, observed output and completion status. Preserve
exact text bytes plus readable text, numeric precision sufficient to distinguish
rounding, event order/count and any timeout. Unknown environment fields stay
unknown. Record baseline results before evaluating a replacement. The S expectations above are predictions to compare with measurements; every
observed-output cell is currently **not recorded**. Do not label an S prediction an
original oracle result.

### UNAPPROVED bounded automated recording proposal

This refinement targets task #20's actual used properties/events and original
parsing/range behavior, with deterministic original/replacement comparisons.
The previous **9866 M01–M10 + 48 M11 = 9914-case Cartesian expansion** was an
**agent-authored, unapproved, unexecuted draft**, not a user gate, implemented
test suite, frozen vector set or runtime observation. Its R-family counts were
not materialized. The bounded proposal below supersedes that draft; historical
reviews retain their original findings and counts. No executed gate is redefined,
no original measured observation is removed (there are none), and all existing
repository gates and frozen vectors remain unchanged.

These proposed cases use callable public APIs, resource loading and deterministic
caller fixtures. Exhaustive Cartesian combinations and physical keyboard/mouse,
IME, autorepeat and focus inspection are outside these required automated
recording cases. Useful owner manual observations are listed separately below.
They remain unrun under the user stop condition. Original measured runtime
results must come from a separately authorized harness; static review cannot
complete task #20 or establish runtime acceptance.

**T6.2 still requires actual instantiation of all application forms and value
parsing tests.** Isolated controls, passive streaming stubs and the bounded
proposal do not substitute for or narrow that acceptance. All-application-form
coverage is a separate required manifest, not limited to these 187 direct controls
or the form/resource counts in this inventory.

#### Common deterministic protocol and IDs

Locale A is dot decimal/comma thousands (the application setting); B is comma
decimal/dot thousands. Set locale before construction and never change it within
a case. Unless explicitly limited to A, rows run both locales. Numeric arguments
are locale independent; quoted text keeps its stated bytes. Fresh fixtures start
with constructor defaults, no application handlers, bounds omitted, enabled and
read-write. Resource fixtures preserve original property order, omissions, tags,
associates and event names. Attach observers without replacing validation hooks,
the installed wheel handler or actual caller handlers. Public convenience views
remain API-completeness probes; they are not falsely labeled application usage.

Each table row gives its complete finite expansion. Assign proposal revision
**B1** IDs as family/locale/class-or-resource/tuple-index, using table order,
resource declaration order and listed variant order; use zero-padded indices.
For example B1/R08/A/F/001 differs from any historical R08 product ID. Multiple
explicitly ordered operations within a vector form one case, with an outcome at
every operation. Only factors expressly listed multiply the count; no implied
physical-input, observer, locale or state product is permitted. Duplicate resource
configurations retain separate identities. All observations below are **planned,
not recorded**; counts are plans for this proposal, not approved acceptance totals.

Capture exact Text bytes before any numeric getter, numeric result/error, bounds,
Hint/ShowHint, format/state/tag/associate identity and ordered public notifications
where applicable. Use Text/event snapshots during an action; numeric reads occur
only where stated, since they can alter retained state. Final numeric reads follow
the action/event log. Reset with a fresh fixture between independent branches.
Settle the queue after operations with a five-second timeout; timeout, exception,
unsupported and blocked outcomes are explicit, never inferred passes. Do not
assume a callable original interface from an existing executable: public but
nonpublished properties may be invoked by a separate harness compiled/linked with
the unchanged pinned original units under the isolated execution boundary above.
An opaque-artifact interface is optional. Unavailable original API access or unsafe
event binding blocks the affected cases without substituting replacement logic or stubs.

#### Numeric edits: finite automated vectors

The S contracts above define comparison questions, not measured expected bytes.
The exact 147-control inventory, declared API and provenance remain unchanged.

| Family | Exact proposed vectors and public action sequence | Planned B1 count |
| --- | --- | ---: |
| R01 construction/API | TRightEdit, TLongEdit, TFloatEdit × A/B. Record construction, parenting, handle creation, defaults, declared public/published API availability and enum metadata, then destruction. | 6 |
| R02 resource configurations | Each of 147 original instances × A/B. One isolated passive-binding fixture per case: load, capture all used properties/events including original tags and omissions, save/reload, compare effective state. Stubs are labeled stubs; actual caller binding/initialization remains T6.2 work. | 294 |
| R03 numeric writes | A/B. Long: −1, 0, 1, −2147483648, 2147483647. Float: −1, 0, 1, 6.5, 59.99, 180.25, 2000, 2000.5. Each candidate has a fresh case; write Value twice, capture Text and OnChange after each write, then read Value. | 26 |
| R04 parsing/invalid input | Both classes × A/B × these 22 exact Text strings: empty, one ASCII space, `0`, `00`, `+1`, `-1`, `-0`, `1.25`, `1,25`, ` 1`, `1 `, `-`, `+`, `.`, `abc`, `--1`, `1..2`, `1,234.5`, `1.234,5`, `1e3`, `1E-3`, `$FF`. Assign Text, snapshot, read Value, snapshot; in a fresh companion fixture within the case assign the same AsString and snapshot. Record parsing/fallback, limited return, text retention versus formatted string write and errors; do not infer grammar from key filtering. | 88 |
| R05 used ranges | Each of 147 instances × five candidates, locale A. Reproduce its numeric/format configuration and setter order with passive handlers. Ordered unequal bounds use minimum−step, minimum, midpoint, maximum, maximum+step (step 1 Long, 0.001 Float; Long midpoint rounded down). Equal endpoints use −1, 0, 1, 5, 11. For each candidate use three independent fixtures within the case: Value write then read, Text write then read Value, AsString write then read Value. Generated text uses locale A decimal spelling. Preserve omissions and distinguish unrestricted numeric writes, bounded reads and string writes. | 735 |
| R06 equal/reversed/changed ranges | Both classes × A/B × bounds 0/0, 5/5, 10/1 × candidates 0, 5, 11. Fresh fixtures for Text/read Value, AsString write and Value write. Then independently use bounds 1/100 and Value 101, raise maximum to 500, write 499, lower maximum to 100; capture each setter's Text, Hint and ShowHint before numeric reads. No endpoint repair is assumed. | 36 |
| R07 retained-number formatting | Both locales; Long operations: read Value, read AsString, set MaxValue 10, set MinValue 10, reassign MinValue 0 (five). Float adds change Decimals 2, Digits 5, NumericType ntFixed, and reassign each unchanged constructor format setting (eleven total). Each operation runs independently from Value 7 then Text `42`, once without and once with an intervening Value read. Snapshot immediately after the tested operation before any final getter. | 64 |
| R08 format choices / negative zero | Float × A/B. Fourteen (NumericType, Decimals, Digits, Value) tuples: (general,1,12,1.25), (general,2,12,6.5), (general,1,1,6.5), (general,1,2,123.45), (general,1,5,2000.5), (general,1,7,123456789.25), (general,1,8,0.0000001), (fixed,0,12,−2.5), (fixed,0,12,12.5), (fixed,1,12,59.99), (fixed,2,12,−1.25), (fixed,1,5,2453767.5), (exponent,1,12,2000.5), (fixed,4,12,1.25). Here general/fixed/exponent denote ntGeneral/ntFixed/ntExponent. Set format then Value; record exact bytes without assumed rounding. Add four negative-zero cases per locale, ntFixed/Digits 12, target Decimals 0/1/2/4. **First** set alternate Decimals (1 for target 0, otherwise 0), **then** Text `-0`, read Value, **then** change Decimals to the target and capture bytes/sign. The requested formatting therefore occurs at the advertised target; record whether the parser retained negative zero at all. | 36 |
| R09 convenience API completeness | Both classes × A/B, one ordered sequence per case. For each corresponding typed view, independently retain Value 7, set Text empty then read the view; repeat with `-`; repeat each with an intervening Value read. Long view boundary Text lists: AsInteger −32769/−32768/32767/32768; AsWord −1/0/65535/65536; AsByte −1/0/255/256. Float lists: AsDouble ±1.6e308/±1.8e308; AsSingle ±3.3e38/±3.5e38; AsReal ±1.6e38/±1.8e38. Finally each view writes −1/0/1 where representable (unsigned 0/1) under bounds 1/5. Use fresh fixtures for each operation; record fallback, retained value, view limits and unrestricted typed writes. | 4 |
| R10 parser limits/precision | Both classes × A/B × Text `2147483648`, `-2147483649`, 256 ASCII nines, `0xFF`; Float also `1e4932`, `1e4933`, `1e-4932`, `1e-4933`, `9007199254740993`, `1.2345678901234567890123456789`. Text/read Value and fresh AsString companion per case. Record result, precision, error and process health; no assumed extended width. | 28 |
| R11 programmatic event order | Both classes × A/B. Assign Text `12` twice then Value 12 twice, snapshot OnChange sequence and Text after each. Finally read Value. No simulated key, Tab or focus transition is part of this vector. | 4 |
| R12 used state/length properties | Both classes × A/B × normal/read-only/disabled. Within each case independently set MaxLength 0/2/4/12 and assign Text `1234567890123`, then fresh Value 1234567890 (Long) or 1234567890123 (Float). Snapshot programmatic write/length/event outcomes; restore normal state at end. Original read-only fw00/ft and disabled dt_ut settings also remain covered by R02. | 12 |
| R13A coordinate callers | Observatory floating coordinates / database integer coordinates × A/B × degree 12 or 12.5 (database uses Text `12.5` as an invalid-integer probe). Minutes 30; seconds 15.25 for observatory, 15 for database. Invoke the actual publicly callable caller event with synthetic dependencies; separately initialize each hemisphere selection and each supported lock state within the case. Record fractional-degree handling, combined units and sender. No physical Return/Tab or focus claim. | 8 |
| R13B other callers/tags | A/B × fifteen fixtures: equinox2 Text empty; equinox2 Text `2000.5`; asteroid-magnitude Text empty; same Text `6.5`; dt_ut Text `3600`; humidity Value 50; lapse Value 6.5; GRS drift Value 1; rotation Value 90; fw0 Value 10 with omitted/default Tag 0; fw1 Value 10 with explicit Tag 1; calendar step Text `01` then `1`; fsmag0 Value 5; fmag0 Value 5; fdim0 Value 5. Preserve every original tag. Use actual public caller entry points with synthetic state; independently prepare unlocked/locked branches only where the caller has a lock. Record nonblank policy, tag destination, conversions and refresh notifications. Public client-event invocation measures caller policy, not internal exit validation. | 30 |
| R13C dynamic edit roles | Six dynamic roles above × A/B. Calendar year sequence −1/0/1, month 1/12, Julian −5583575/2453767.5/9026275; time roles use parent times 00:00:00/12:34:56/23:59:59, then target child Text `a1b2`, `345`, empty with a parent Time read after each. Record actual caller cleanup, AD/BC, hints, sender and enabled false→true effects. Freeze/record clock; no arbitrary script execution. | 12 |
| R14 property ordering | Both classes × A/B × bounds-before-Value / Value-before-bounds using minimum 1, maximum 10, Value 20; within bounds order minimum then maximum. Float additionally has A/B × ntFixed/Decimals 2 set before/after Value 1.25. Capture Text before final reads and compare omitted settings with explicit constructor settings in fresh companion fixtures. | 12 |

#### MouseUpDown: finite automated vectors

A wheel action here means **programmatically invoke the callable OnMouseWheel
event installed by construction**, keeping that binding intact. Pass Sender=self,
MousePos=(0,0), Shift empty and incoming Handled=false unless a row specifies
otherwise. This is public-event invocation, not physical wheel dispatch or direct
access to the protected method. Record binding presence first; absent/inaccessible
original binding is blocked, never replaced by a recreated handler. Synthetic
observers on OnChangingEx, OnChanging and OnClick record sequence, sender,
proposal/direction/permission and Position at callback entry/exit. Record associate
Text/events before final numeric reads, then final Position and Handled. Distinguish
the subclass's explicit permission/click sequence from inherited setter callbacks.
Physical dispatch, parent propagation and focus are owner manual observations.

Default synthetic fixture has Min 0, Max 10, Position 5, Increment 1, Wrap false,
no Associate or application callbacks. Establish and record reachable Position
before invoking the installed event; a constrained start is blocked, not assumed.
No inherited default, clamp or association behavior is certified by source alone.

| Family | Exact proposed vectors and public action sequence | Planned B1 count |
| --- | --- | ---: |
| M01 API/construction | A/B; construct, parent, create handle, record inherited used types/defaults, enum metadata and constructor-installed event binding; destroy. | 2 |
| M02 direct streaming | 40 original arrows × A/B; passive binding stubs, load/save/reload, capture all inventory cells and associates. Preserve month/day DateChange signature discrepancy as explicit binding result; unsafe invocation is blocked. Real caller behavior is M08/M11 and T6.2. | 80 |
| M03 each used range | Each of 40 arrows × decrement/increment, locale A. Initialize actual original range/step/associate; start minimum for delta −120 and maximum for +120, then invoke installed wheel event with original caller wiring. Record proposal versus inherited final Position and same-position clicks; omitted UpDown1 maximum must first be measured. | 80 |
| M04 wheel branches | A/B × twelve (Position,Increment,Wrap,delta) tuples listed below. No application handler; allow permission observer and passive click observer. | 24 |
| M05 permission/order | Locale A; default fixture × delta −120/+120 × incoming Handled false/true × permission allow/veto/set Position 7 then veto. Record proposal 4/6 as S prediction, Position seen by permission versus click, callback's own write, suppression on veto and unchanged Handled. | 12 |
| M06 position/associate input | Each direct arrow × three inputs, locale A: requested Position −1; associate Text `abc`; associate Text `1,000`. Text assignments followed by Position observation, no invented associate for d_year (its two text cases explicitly unsupported). Record inherited constraints, Thousands and ordinary versus numeric edit events. | 120 |
| M07 public state/settings | A/B × six independent default-fixture variants: Enabled false, Visible false, Thousands true with ordinary TEdit associate, ArrowKeys false with ordinary TEdit associate, Shift modifier, Ctrl modifier. Invoke installed event with +120. Record programmatic outcomes; these cannot establish whether disabled/hidden controls receive physical input. | 12 |
| M08 actual direct callers | Each of 40 direct arrows × delta −120/+120, locale A. Start at integer midpoint of measured original range; d_year's separate edit starts 40000. Within each case independently initialize actual caller unlocked/locked where supported, then invoke installed event. Preserve all original tags, associated edit OnChange handlers, year direction, main permission veto and simulation click policy. Solar-system consumer records synthetic argument preparation only. No external action. | 80 |
| M09 indirect resources | Each of 99 implied arrows from 33 application/demo parents × requested lock false/true, locale A. Load original parent state first (including disabled demos), initialize parent Value 0 and finish all parent Value/Text snapshots **before** applying requested lock. Invoke child installed event +120; during the protected observation interval use only child Position/Text and event records, not parent Value/Text. Record actual parent sender, state and lock suppression, then separately read parent outputs after the interval. | 198 |
| M10 kind/reassociation sequencing | Locale A × RA/DE/Az/Alt × degree/minute/second child × Enabled false/true × lock false/true. Initialize parent Value 0, Enabled and all parent Value/Text observations **before** the tested operations. Apply requested lock immediately before kind assignment; record child/event-only outcomes. Reinitialize a fresh fixture and apply requested lock immediately before detach/reattach of the same Associate, then wheel −120 for degree, +120 for minute/second; do not read parent Value/Text until after the wheel observation interval. Finally use a third fresh fixture with kind/reassociation setup and all parent snapshots completed, apply the requested lock immediately before an isolated wheel input in the same direction, and capture child/event-only outcomes. These are three separate operation branches within each case. Record caller-induced lock changes separately; destroy each fixture. | 48 |
| M11 caller boundaries | A/B × twelve fixtures below, one programmatic installed-wheel input in the stated direction, actual caller handlers and original lock state. Record callback-time and post-action state separately. No button-input product. | 24 |

M04's twelve explicit tuples (in ID order) and **S proposals**, not observed final
Positions, are:

| Tuple | Start | Increment | Wrap | Delta | S proposal / explicit click if permitted |
| --- | ---: | ---: | --- | ---: | --- |
| 01 | 5 | 1 | false | −240 | 4 / btPrev |
| 02 | 5 | 1 | false | −1 | 4 / btPrev |
| 03 | 5 | 1 | false | 0 | 6 / btNext |
| 04 | 5 | 1 | false | 1 | 6 / btNext |
| 05 | 5 | 1 | false | 240 | 6 / btNext |
| 06 | 10 | 1 | false | 120 | 10 / btNext |
| 07 | 0 | 1 | false | −120 | 0 / btPrev |
| 08 | 9 | 3 | true | 120 | 1 / btNext |
| 09 | 1 | 3 | true | −120 | 9 / btPrev |
| 10 | 10 | 15 | true | 120 | 14 before inherited assignment / btNext |
| 11 | 0 | 15 | true | −120 | −4 before inherited assignment / btPrev |
| 12 | 5 | 0 | false | 120 | 5 / btNext |

M11 fixtures, in ID order: TimeVal 1/down; TimeVal −1/up; UpDown2 1/down;
UpDown2 −1/up; d_year edit 1/down; d_year edit 200000/up; d_day 28/up in
February 2023; d_day 28/up in February 2024; d_day 30/up in April 2024;
UpDown1 101 then maximum 100/up; UpDown1 499 then maximum 500/up;
astnummonth 2/down. For the UpDown1 decrease first establish predecessor maximum
500; for the increase establish predecessor maximum 499. Set matching nbstep maximum to the
same predecessor, then establish starting Position and associate state. Record
reachability before changing both maxima to the stated target in original caller
order. A start constrained by setters is blocked. Increasing to
500 and decreasing to 100 remain distinct observations. TimeVal script holders
must alias the same arrow/edit objects as the original wiring; independent mirror
controls are not baseline evidence. Do not execute scripts or repair DateChange
binding to produce a successful month/day result.

**M09/M10 lock discipline (final-review F2):** parent Value assignment and public
Value/Text getters finish with lockchange false in the original. They cannot be
passive snapshots while preserving a requested true lock. Finish setup and those
reads first, explicitly apply the requested lock immediately before each operation
under observation, and use child/event-only observations until it finishes. For
an isolated wheel branch reapply the requested lock after kind/reassociation setup;
for the sequential reassociation→wheel branch retain actual state and report any
caller-induced lock change. Do not let recorder reads erase either distinction.
The historical 192-case M10 recipe lacked this sequence; it was not an executed
locked/unlocked measurement.

#### Owner manual observations and pending measurements

The finite tables plan **1395 R cases + 680 M cases = 2075 B1 automated cases**,
with **0 executed, 0 measured results and 0 observed runtime failures**. The
historical failed runtime gate denotes missing evidence. This count excludes the
separate T6.2 all-application-form manifest and owner manual observations.

Useful owner-only manual checks, all **unrun**, are keyboard whitelist and beep
behavior, selection replacement/deletion, clipboard paste, IME composition,
MaxLength under actual editing, Return/Tab/Shift+Tab, focus recovery and rejected
exit behavior (including equal/reversed bounds), physical wheel targeting and
Handled/parent propagation, associated arrow keys, button clicks and autorepeat,
hidden/disabled input availability, actual DPI reassociation, and platform-specific
date/time refresh. Inspect integer exit canonicalization/correction and float
retained text/callback suppression separately. These are outside the required B1
automated cases; any independent existing acceptance requirement remains intact.
No manual success, automated exit-validation measurement or physical delivery is
claimed by calling a public client event or installed wheel event.

Before execution the separate harness must emit every planned B1 ID and operation,
plus explicit planned/executed/completed/failed/unsupported/blocked/missing counts.
A required missing result fails; silence, unsupported and blocked never count as
passes. Both original and replacement must receive identical deterministic actions
and fixture identities. Record and investigate disagreement with S rather than
editing an original observation into agreement. All B1 cases currently have zero
executions and zero measured results; original runtime acceptance remains pending.
The document-only restriction precludes writing tests, harnesses, Dockerfiles or
CI here; this table specifies future tests, not shipped tests.

Runtime priority follows macOS, Linux, web, WSL for Windows, Microsoft Windows,
Android wherever the application/widgetset actually supports the target. A Linux
container observation must not be reported as a macOS result. A macOS VM is needed
for macOS-specific observations. The future recorder's local/CI test package must
provide a pinned container image and dependencies, explicit result counts and a
nonzero exit on failure or missing required recordings; Compose invocation, if
used, is `docker-compose`. That package and its Dockerfile are not part of this
document-only task. No test/build/runtime gates are waived by this specification.

## Static-check provenance

The prior document reports read-only inventory assertions: 147/147 Float/Long
instances, 73 rows, 15 resources; 40/40 direct MouseUpDown rows; 33 TRaDec
parents/99 implied arrows; resource unions 16/18/19. It reports no missing, extra,
duplicate or checked-cell mismatches, and an initial zero-row checker corrected
before its passing rerun. Its arithmetic assertion of 9866+48 concerned the
superseded draft only. These historical static observations are retained, not
new runtime evidence or a fresh inventory audit. This refinement preserves the
API/inventory sections verbatim and checks document consistency only.

Only this Markdown file is delivered. No application/component execution,
implementation, harness, test file, container file, workflow, commit, publication
or external contact is part of this revision. The failed reviews remain unchanged.

## Review and acceptance boundary

Static acceptance requires declaration and behavioral claims to trace to the linked
original source, and inventory/caller claims to the application resources and callers.
The original 147-control inventory is preserved; historical review does not cover
this expansion. An independent reviewer must assess this expanded source-derived
specification in a separate session. The [expanded API review](enhedits-api-review.md)
returned **FAIL (11 PASS, 1 FAIL)**: check 11 / F1 identified the erroneous
R13B assignment of Tag 1 to fw0. This revision corrects that recipe, retaining
the historical failure. The [final review](enhedits-final-review.md) remains historically **FAIL: 12 PASS,
3 FAIL, 15 checks** (static 12 PASS/2 FAIL; task #20 runtime 0 PASS/1 FAIL).
Its R08/F1 negative-zero error and M10/F2 lock-sequencing error are corrected in
the proposed recipes above, without changing that review or claiming a subsequent
independent PASS. Its task #20 runtime failure records missing evidence, not an
observed component failure. No static review may claim task #20 complete before
original-current-build measurements of all three controls are available.

Remaining gaps are measured RTL grammar, exact formatted output/rounding on the
actual targets, inherited LCL type/default metadata, successful resource streaming,
focus recovery, widgetset key/paste/length behavior, and event counts/order/reentrancy.
All proposed B1 R01–R14 (including R13A–C) and M01–M11 results are **not recorded**. The new MouseUpDown
gaps include inherited defaults/RTTI, month/day handler binding, association and
range-setter behavior, button repetition, actual wheel dispatch/Handled propagation,
and indirect TRaDec state and notifications. Component-declared types/defaults and the
S range/fallback/event policies are no longer usage-only unknowns. Disagreement
between S predictions and measured originals must be retained and investigated,
not silently edited into a passing result.

The [scoped review](enhedits-scoped-review.md) records a historical static PASS
and pending runtime acceptance; its opaque-artifact prerequisite is superseded by
the recording execution boundary above. Review of this clarification and measured
original-runtime evidence remain pending. The **2075-case B1 table remains
UNAPPROVED draft coverage**, not an implemented gate or a user acceptance expansion.
Before replacement, the orchestrator must freeze an explicit deterministic manifest
of actually executed original-runtime cases covering observed parsing/range rules
and the used API. That manifest and its original-runtime results are the final
recorded oracle. The draft-wide emission/accounting proposal above does not make
every draft case mandatory: retain unexecuted draft cases as unexecuted, never as
passed or waived. **T6.2 all-application-form instantiation and value parsing and
every existing gate remain mandatory.**

Replacement code, a harness, container packaging, CI lint/format/type/test gates,
and original-versus-replacement comparisons remain separate authorized work. No
runtime, deployment or acceptance gate is waived by this document-only delivery.
