<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# CheckLst Pascal Script compatibility specification

## Scope and evidence

This document specifies the externally visible contract of `skychart/upsi_checklst.pas` for catoastro. It is an independently worded description, not replacement or recording-harness code. Public LCL CheckLst supplies the native checklist API; the compatibility surface here is its Pascal Script adapter. Merely importing the native LCL unit does not supply Pascal Script declarations, runtime bindings, or the adapter's component-registration identity.

Evidence inspected in this worktree: the adapter; `skychart/pu_scriptengine.pas` (control creation, compiler imports, runtime imports, variable binding, and script construction); `skychart/pu_scriptengine.lfm` (plugin configuration); `skychart/cdc.lpr` and `cdc.lpi` references; and checklist uses in `tools/data/script/SolarSystem.cdcps`, `ObserverTool.cdcps`, and `PHDguiding.cdcps`. Other native checklist callers do not establish additional script exports.

Public dependency baseline: **Lazarus 4.8, commit `62c14a4d18c81f222127d42ce9b89b922c63fcbf`**, including its bundled `components/PascalScript/Source` package. The repository's `Dockerfile.compile` pins this commit; `docs/provenance/linux-compile.md` identifies the matching macOS source pin. RemObjects master is not the dependency baseline.

Public references, all at that commit:

- [LCL CheckLst](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/lcl/checklst.pas).
- [LCL StdCtrls](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/lcl/stdctrls.pp).
- [LCL list-box behavior](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/lcl/include/customlistbox.inc).
- [Pascal Script compiler API](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSCompiler.pas).
- [Pascal Script runtime API](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSRuntime.pas).
- [Pascal Script component/plugin lifecycle and host variable API](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSComponent.pas).
- [Standard-control compiler imports](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSC_stdctrls.pas).
- [Standard-control runtime imports and public binding conventions](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSR_stdctrls.pas).
- [Standard-control plugin configuration](https://gitlab.com/freepascal.org/lazarus/lazarus/-/blob/62c14a4d18c81f222127d42ce9b89b922c63fcbf/components/PascalScript/Source/uPSComponent_StdCtrls.pas).

The pinned compiler/runtime APIs define registration types and calling conventions; the paired standard-control imports demonstrate their supported scalar, indexed, and event binding conventions. Use those public dependency contracts for ABI details. No adapter-private helper names, helper signatures, storage design, or implementation sequence are specified here.

All behavior below is a **static expectation** unless explicitly marked as an open recording question. The adapter and caller contracts were checked in this full-source worktree; native expectations were checked against public files at the pinned commit. **Original observations are now recorded before replacement:** see the appended recording section and `tests/checklst/original.json`. The source pin establishes the intended dependency baseline, not the identity or behavior of an uninspected installed executable. Record actual compiler, package, build settings, and widgetset with future runs.

## Native public adapter API

Every entry in this table is a procedure with no result. Names and types are compatibility identifiers. Parameter names in descriptions do not prescribe implementation.

| Export | Parameters | Public effect |
| --- | --- | --- |
| `SIRegister_TCustomCheckListBox` | `CL`: `TPSPascalCompiler` | Makes the custom checklist class and its explicitly listed script members available, using the previously registered list-box base. |
| `SIRegister_TCheckListBox` | `CL`: `TPSPascalCompiler` | Makes the concrete script checklist class available with the custom checklist as its base; adds no members of its own. |
| `SIRegister_CheckLst` | `CL`: `TPSPascalCompiler` | Supplies the checklist callback type, both checklist classes, and the script-visible global `Register`. |
| `RIRegister_TCustomCheckListBox` | `CL`: `TPSRuntimeClassImporter` | Supplies native bindings for the custom checklist class's two methods and eight properties. |
| `RIRegister_TCheckListBox` | `CL`: `TPSRuntimeClassImporter` | Supplies native class identity for the concrete checklist; adds no local method or property bindings. |
| `RIRegister_CheckLst` | `CL`: `TPSRuntimeClassImporter` | Supplies both checklist class bindings. Does not bind the global routine. |
| `RIRegister_CheckLst_Routines` | `S`: `TPSExec` | Binds the script name `Register` to this adapter's native registration procedure with Pascal Script calling convention `cdRegister`. |
| `Register` | None | Registers `TPSImport_CheckLst` in the component palette category `Pascal Script`. This is not LCL CheckLst's registration of a checklist control in category `Additional`. |

`TPSImport_CheckLst` is a public descendant of `TPSPlugin`. Its public `CompileImport1` override accepts `CompExec: TPSScript`; its public `ExecImport1` override accepts `CompExec: TPSScript` and a const `ri: TPSRuntimeClassImporter`. They provide the aggregate compiler import and both runtime class and routine imports, respectively. Its inherited plugin/component API is outside this unit's additions.

The individual class registration procedures are independently callable but do not establish their prerequisites. Nil arguments, missing prerequisites, duplicate imports, and conflicting global names have no adapter-specific recovery contract. Do not assume registration is idempotent or silently repairs an incomplete environment.

## Script types and members

The script inheritance chain added here is `TCustomListBox` → `TCustomCheckListBox` → `TCheckListBox`. The first class must already exist. Existing registrations must also provide `TObject`, `Boolean`, `Integer`, `TNotifyEvent`, and `TCheckBoxState` with compatible runtime meanings.

| Type | Meaning and origin |
| --- | --- |
| `TCheckBoxState` | Standard-control enum; ordered values `cbUnchecked` (0), `cbChecked` (1), `cbGrayed` (2). CheckLst's adapter consumes this type rather than declaring it. |
| `TNotifyEvent` | Existing script callback type taking `Sender: TObject`, with no result. Native LCL uses an object-method event. |
| `TCheckListClicked` | Callback type added by the aggregate compiler import: `Sender: TObject`, then `Index: Integer`, both input parameters, no result. Native LCL's counterpart is an object-method event. |

Pascal Script's callback representation must bridge to these native event types. A plain script callback type declaration does not imply that a raw native procedure pointer is interchangeable with it.

The following members are declared on `TCustomCheckListBox` and inherited by script `TCheckListBox`. There are no adapter-added overloads or optional arguments.

| Member | Parameter/index types | Result or property type | Access |
| --- | --- | --- | --- |
| `Toggle` | `AIndex`: `Integer`, input | No result | Method |
| `CheckAll` | `AState`: `TCheckBoxState`; `aAllowGrayed`: `Boolean`; `aAllowDisabled`: `Boolean`; all input | No result | Method; all three arguments required in scripts |
| `AllowGrayed` | None | `Boolean` | Read/write |
| `Checked` | One `Integer` index | `Boolean` | Read/write |
| `Header` | One `Integer` index | `Boolean` | Read/write |
| `ItemEnabled` | One `Integer` index | `Boolean` | Read/write |
| `State` | One `Integer` index | `TCheckBoxState` | Read/write |
| `Count` | None | `Integer` | Read only |
| `OnClickCheck` | None | `TNotifyEvent` | Read/write |
| `OnItemClick` | None | `TCheckListClicked` | Read/write |

No indexed property is marked as the default property. `Count` is a scalar, not an indexed property. The global script routine `Register` takes no arguments and has no result.

Inherited script availability comes from the registered ancestors, not from automatically exporting every native published property. In the pinned standard-control import, relevant inherited members include `Items: TStrings`, `ItemIndex: Integer`, read-only `SelCount: Integer`, and indexed read/write `Selected: Boolean` with an `Integer` index. `Clear` is available in the non-minimal standard-control configuration. General control members and string-list operations require their respective imports. Checklist selection and check state are distinct concepts.

In particular, the adapter does not add native CheckLst's `Exchange`, `HeaderColor`, or `HeaderBackgroundColor`, and it does not enumerate the concrete native class's published properties. Do not infer script access merely from native LCL visibility. Constructors and lifetime operations, where exposed, come from other imports. Existing catoastro use passes host-owned instances and does not need a new checklist constructor declaration from this adapter.

## Registration and application contract

The pinned Pascal Script compiler API represents named classes with `AddClassN` and `FindClass`, callback types with `AddTypeS`, method declarations with `RegisterMethod`, property declarations and access rights with `RegisterProperty`, and external routine declarations with `AddDelphiFunction`. Compiler visibility is separate from runtime executability. The runtime class importer associates native class identities with names; its method and property-helper APIs supply callable native endpoints. `RegisterDelphiFunction` separately supplies a global routine endpoint.

Every member in the script table requires a matching executable binding to the corresponding native LCL member. Reads and writes must preserve the declared value and event types, indexed access must preserve the integer index, and `Count` must remain read only. The adapter adds no index clamping, exception translation, event policy, item storage, or ownership transfer. How the replacement fulfills those obligations is an implementation choice governed by the public Pascal Script APIs above.

Catoastro's template script plugin sequence loads Classes, Controls, StdCtrls, Forms, DateUtils, DLL support, then a custom plugin. Controls has its stream/graphics/control imports enabled; Classes enables its class and stream imports; StdCtrls enables extended controls and buttons. The custom plugin's compiler hook imports CheckLst and translation declarations. Its runtime hook imports CheckLst classes and CheckLst routines. The template does not install a `TPSImport_CheckLst` instance; that class remains a separate supported native entry route. Scripts created for the script engine copy the template plugin collection and attach the engine's compile/execute handlers.

The engine supplies host-owned native `TCheckListBox` instances, parented to a group and named `CheckList_` followed by a configured number. Its creation path assigns neither checklist event. Layout, configuration parsing, and component numbering are application responsibilities, outside the adapter contract.

At compile time the engine exposes each checklist under its component name with script type `TCheckListBox`, using `AddRegisteredVariable`. At execution time `SetVarToInstance` binds that variable to the existing control. Script mutations therefore affect the host's control, rather than a script-owned copy. The binding itself does not reset state. Normal host ownership remains in effect; scripts must not free these supplied objects.

The shipped SolarSystem scripts use `Clear`, `Items` assignment, `Items` indexing, `Selected`, `Count`, `Checked`, and bulk checked/unchecked operations with both Boolean flags supplied. ObserverTool adds and relabels items and reads checked flags; PHDguiding adds an item and explicitly clears its checked flag. These are static usage facts, not evidence that the scripts have executed successfully in this task. Native callers using a one-argument LCL `CheckAll` do not justify accepting that arity in scripts.

## LCL behavior and its limits

The following expectations belong to public LCL behavior at the fixed reference revision. The adapter only exposes and forwards them.

| Operation | Static expected observable behavior |
| --- | --- |
| Initial control | Empty items imply `Count` 0. `AllowGrayed` defaults to false. Event handlers are initially unassigned. New ordinary items are expected unchecked, enabled, and not headers; verify these item defaults on the resolved widgetset. |
| `Count` | Tracks the number of items, including headers and disabled items. |
| `Checked` read | False only for unchecked state; both checked and grayed read true. |
| `Checked` write | True selects the checked state; false selects unchecked. It does not preserve a grayed state. |
| `State` write | Directly accepts each declared state; `AllowGrayed` does not prevent explicitly setting grayed. Disabled and header flags do not impose a public setter prohibition. |
| `AllowGrayed` write | Changes subsequent toggle behavior; does not itself rewrite existing states. |
| `Header` and `ItemEnabled` | Independent indexed flags. Direct state writes and direct toggles do not apply the user-input enabled-item guard. Header rendering and mouse interaction additionally depend on the widgetset. |
| `Toggle`, graying off | Unchecked becomes checked; checked becomes unchecked; grayed becomes checked. |
| `Toggle`, graying on | Unchecked becomes grayed; grayed becomes checked; checked becomes unchecked. |
| `CheckAll` | Applies the requested state to eligible items. A false gray flag excludes items that are already grayed. A false disabled flag excludes disabled items. A true flag removes its corresponding exclusion. These flags do not restrict which target state may be requested. Headers have no separate exclusion. Empty lists are unchanged. |
| Native argument defaults | Native CheckLst supplies true defaults for the last two `CheckAll` arguments. The script declaration supplies neither default. |
| Same-state assignment | Leaves the state unchanged. No adapter-generated event accompanies it. |
| Invalid index | Indexed access requires a zero-based index below the item count. Native public list-box validation raises an index-out-of-bounds exception on violations. `Toggle` also accesses indexed state and is subject to that validation. |

Native exception propagation, localized message, and Pascal Script error code/message must be recorded against the resolved runtime; this specification does not invent those strings. There is no adapter-defined fallback return value for invalid indices, no documented behavior for an invalid enum ordinal, and no nil-receiver recovery promise. Compiler diagnostics for wrong argument types/arity, assignment to `Count`, and unknown members are likewise package-version observations to capture rather than hardcoded diagnostic text.

Public LCL check notifications pass the control as sender. An LCL change notification invokes `OnClickCheck` before the deprecated `OnItemClick`, which also receives the changed index. The fixed reference retains `OnItemClick` despite its deprecation. For an unmodified Space key, LCL toggles the selected enabled item and calls these events in that order. With no selection but nonempty items, that path first selects item zero and invokes the ordinary click path. Disabled selected items are not toggled through that keyboard path. Other inherited keyboard handlers and native mouse delivery can affect a realized control and need recording.

Calling `Toggle`, assigning a property, or calling `CheckAll` does not explicitly emit either checklist event in the public method contract inspected here. Widgetset delivery may introduce notifications; event counts after programmatic mutations must therefore be recorded both before and after processing pending GUI events. Directly calling an assigned callback would test callback invocation only, not LCL input notification behavior. Replacing or clearing an event handler changes the event binding, not the item's state. Callback lifetime across script unload/recompile is not established by this adapter and must not be assumed safe.

## Smallest meaningful original-runtime recording setup

Use one native LCL test application with the original adapter, the actual Pascal Script package, one owning form/group, and one host-created `TCheckListBox` named `CheckList_1`. Use Classes, Controls, and StdCtrls imports with the application settings above, plus a custom plugin invoking the same CheckLst entry points. Register and bind the named object through the same compile/execute lifecycle. Translation, astronomy services, menus, network operations, and the full catoastro application are unnecessary for checklist semantics. A separate fresh script context can exercise the public `TPSImport_CheckLst` plugin route against the same fixture. These are broader recording requirements; the supplied observers and their limited executed coverage are documented in the appendix.

For each case, host-side setup supplies items and flags, and the script input performs only the operations described in the matrix. Use script output variables or a narrowly scoped recording callback to expose typed results. Record compilation success and all diagnostics, load/import success, execution success and errors, resulting native and script-visible values, object/sender identity, ordered callback labels and indices, and any host exception. Capture a snapshot immediately and another after draining pending GUI events. Every vector needs an explicit result record, including successful no-op and expected-failure cases; silence is never success.

Run each applicable semantic vector on a fresh control in two modes: no allocated widget handle, and parented/realized with a functioning GUI event loop. Do not accidentally realize the first fixture while inspecting it. GUI input vectors require the realized mode. Clear script event bindings before releasing a script context. An additional run without those bindings verifies host safety independently of script callback lifetime.

Record OS, architecture, FPC/Lazarus/Pascal Script versions or revisions, widgetset, relevant compile defines (especially minimal-import settings), handle mode, original-adapter identity, input/vector ID, expected outcome, actual outcome, and verdict. Prioritize macOS, then Linux. A Linux container with a pinned toolchain and virtual display can later package CI recording, but cannot establish macOS widgetset observations. The full matrix is a recording plan, not a passing test suite. The appendix identifies the supplied executable observers; container packaging remains future work.

## Finite original-runtime vector matrix

These rows specify **planned full coverage**, not completed results. Some compilation and native-binding observations now cover portions of this plan; see the appendix for exact coverage and limitations. Script inputs below are specified in prose, not executable source. Unless stated otherwise, start each row fresh. U, C, and G denote the three enum states, in their declared order. For bulk rows the four item texts, in index order, are Amber, Birch, Cedar, and Dune. Initial states are U/G/C/G, enabled flags true/true/false/false, and header flags true/false/false/false. Target state is C. Record all four states and both flag arrays after each bulk case.

| ID | Concrete script input or host stimulus | Static expected observation / recording question |
| --- | --- | --- |
| C01 | Compile a script that declares each checklist type and each event type, reads all properties, assigns all writable properties, and invokes both methods with correct arguments. | Compilation succeeds with prerequisites; runtime load and execution resolve each referenced binding. Use two items and valid indices 0 and 1. |
| C02 | Separately attempt to assign integer 1 to `Count`, invoke `CheckAll` with only its state, invoke `Toggle` without an index, and access `HeaderColor`. | Four separate compiler rejections; capture diagnostics. No execution. |
| C03 | In separate scripts supply text instead of an integer index, a text value instead of the target state, a one-parameter callback for `OnItemClick`, and a two-parameter callback for `OnClickCheck`. | Four separate type/signature rejections; capture diagnostics. |
| C04 | Declare and use lowercase spellings of the checklist class/member and enum names. | Normal Pascal case-insensitive resolution; actual outcome recorded. |
| C05 | Compile references to `Toggle`, `State`, and global `Register` with full compiler imports; separately omit runtime class imports and runtime routine imports when loading their respective scripts. | Full configuration resolves. Missing required binding prevents a usable execution; record exact load/execute failure stage, without assuming unused imports must fail. |
| C06 | Use the complete public plugin route instead of custom hooks; separately compile with the standard-control prerequisite absent. | Complete route exposes the same additions. Missing prerequisites are unsupported; record registration/compile failure, not a fabricated fallback. |
| R01 | Read empty `Count`, `AllowGrayed`, and event-assignment status, then request bulk C with both flags true. Add two ordinary items and read every indexed property. | Empty count 0, graying false, no handlers; empty bulk no-op. Expected item defaults U, checked false, header false, enabled true; capture resolved-platform result. |
| R02 | On one item set State successively to U, C, G and read State and Checked each time, leaving graying false. Then write Checked false and true. | State/Checked pairs U/false, C/true, G/true; Boolean writes produce U then C. |
| R03 | On one item with graying false, set each initial state U, C, G separately, then toggle once. Repeat with graying true. | Six outputs: C/U/C with graying false; G/U/C with graying true. |
| R04 | Set G, change graying from false to true and back, reading state at each step. | State remains G throughout; no implicit normalization. |
| R05 | Set header true and enabled false on one item. Read flags, set State to C, toggle with graying false, then set header false and enabled true. | State C then U despite flags; flag writes round-trip independently. |
| B01 | Bulk C with gray flag false and disabled flag false. | C/G/C/G. |
| B02 | Bulk C with gray flag true and disabled flag false. | C/C/C/G. |
| B03 | Bulk C with gray flag false and disabled flag true. | C/G/C/G. Distinguish disabled eligibility additionally in B05. |
| B04 | Bulk C with both flags true. | C/C/C/C. Header at index 0 is included; flags themselves remain unchanged. |
| B05 | Same initial fixture, target U, gray flag false and disabled flag true; repeat fresh with both flags false. | U/G/U/G versus U/G/C/G, proving disabled filtering independently of unchanged target states. |
| B06 | Same initial fixture, graying false, target G, both flags true. | G/G/G/G: graying policy does not reject the target state. |
| E01 | Install correctly typed script handlers for both checklist events; read their assignment status, replace each, then clear each. Mutate state between these stages. | Property binding works without mutating state by itself. Record callback presence/readback support and notification counts; no adapter-created notifications expected. |
| E02 | With both handlers installed, perform a Checked write, a State write, a Toggle, a CheckAll, and a repeated same-state write as separate subcases. | Record ordered callbacks immediately and after event processing. Public operations do not explicitly emit checklist events; widgetset effects remain an observation question. |
| E03 | Realized fixture: select enabled ordinary item 1 in U, graying false, deliver one unmodified Space through the native input path. | State C; checklist callbacks in check-then-item order, same receiver, item index 1. Record inherited click/selection callbacks separately. |
| E04 | Repeat E03 with item 1 disabled. Separately use no selection with two enabled items, then use an empty list. | Disabled item unchanged with no checklist callback from this path. No-selection case selects/toggles item 0 and takes ordinary click path; empty case has no toggle. |
| E05 | Realized fixture: click the checkbox area of enabled item 1, then repeat fresh on disabled item 1 and on header item 0. | Record actual state changes, sender, callback order/index, and selection. Mouse/header outcomes are widgetset-specific open observations. |
| X01 | Two-item fixture: separately read and write each of Checked, Header, ItemEnabled, and State at indices -1 and 2; separately Toggle each invalid index. | Eighteen isolated invalid-access cases. Expect native bounds rejection, no valid-item mutation; capture exact compiler/runtime/native errors. |
| X02 | Empty fixture: separately read State at index 0 and Toggle index 0. | Two isolated bounds failures; bulk operations on empty list remain covered by R01. |
| A01 | Add texts Quartz and Willow through inherited Items, set the second checked, read Count and texts, select the first independently, then Clear. | Counts 2 then 0; text order preserved; checking the second does not mean selecting it. Record inherited selection behavior separately. |
| A02 | Bind `CheckList_1`, change the second item's checked flag from a script, then execute a second script context bound to the same host instance and read it. | Host identity is preserved and second script sees the mutation absent a host reset. |
| A03 | Through inherited Items assign a host-supplied two-string list containing Maple and Sable; bulk-check with all three script arguments, then enumerate checked texts. | Count 2 and both supplied texts returned, in item order. Exercises the bundled SolarSystem usage shape without running astronomy scripts. |
| G01 | In an isolated fresh process, execute a script referencing global `Register`; independently inspect native component registration through public facilities. | Binding denotes adapter plugin registration in `Pascal Script`, not native checklist registration in `Additional`. Record whether the runtime environment permits the palette operation and any exception. Do not infer GUI output. |

Each listed alternative or subcase is a separate named record. This makes the matrix finite while preventing one expected failure from suppressing later inputs. Do not label skipped GUI cases as passes. Original recordings must precede replacement comparison; they must not be synthesized from these expectations.

## Remaining evidence gaps

The appendix records dependency/compiler identity, widgetset, and partial handle-state observations. The exact recording runner is retained and hash-matched as described below. An exhaustive dependency patch inventory and OS version are absent. Script event marshalling/readback and exception presentation, ordinary new-item defaults, paired immediate/after-drain programmatic notification delivery, native mouse/keyboard/header interaction, and palette-registration behavior remain unverified. No compatibility result is claimed for those unrecorded details. Event callbacks surviving script disposal, malformed enum values, nil receivers, duplicate registration, and arbitrary inherited APIs have no new guarantee here.

The documented public LCL control can supply checklist state, flags, toggling, bulk mutation, and native events. The adapter's script names/types/access rights, runtime bindings, plugin lifecycle, and distinct `Register` identity still require a compatible adapter surface. Catoastro's named-instance binding and component layout remain application responsibilities.

## Original VM recordings (2026-11-09)

The original adapter was compiled in the boundary-checked Apple Silicon build VM
with the pinned Lazarus source, FPC3.2.3 and Cocoa widgetset. The observer source,
original adapter SHA256, fixture hashes and reported toolchain identity are recorded in
`tests/checklst/original.json`. The adapter, both Pascal observer sources and both
fixtures match their recorded hashes. The exact runner used for recording is retained as
`tests/checklst/record-original-macos.sh`, matching the manifest's original
SHA256 `711eb4abb4bfaabefa3e6133f7ace35bd45a636febf790e0b65444e2c7170211`.
It was recovered byte-exactly from the original VM input archive. The current
`run-macos.sh` adds only comparisons against these frozen observations; this
post-recording addition explains its different hash. Original diagnostics are
also retained with a hash in the manifest, alongside the golden toolchain report.
The recorded isolated-VM runs used two independent processes producing byte-identical
`before-script.txt` (100 cases) and `before-bindings.txt` (both handle states).
These observations supplement static expectations; they do not promise unsupported
features or replace owner manual GUI testing. The script fixture has 24 cases
per route/handle combination (96), plus four runtime-import omission probes.
Route 0 uses custom hooks; route 1 uses `TPSImport_CheckLst`. Overall, 64 records
have compile=1 and 36 have compile=0; all 100 have execute=0. The eight rejected
member/type/arity cases per combination account for 32 failures; the other four
are omission probes. `TPSScript.Compile` includes load/import resolution, so the
omission records' compile=0 does not alone identify a compiler rejection stage.

The script compiler accepts the observer's positive cases and rejects eight
invalid member/type/arity cases in each route/handle combination. Native script execution
cannot be credited: the pinned runtime's native-call bridge raises its existing
unsupported-CPU error on arm64. The fixture retains execute=false explicitly.
The fixture's exception=0 means no host exception escaped the observer's inner
call, not successful execution. Error text was written to separate build
diagnostics, not frozen in these fixtures; their contents do not independently
establish the exact unsupported-CPU diagnostic.
To exercise actual adapter code despite this runtime limitation, a separate
observer invokes the registered native property and method pointers directly.
It checks all eight property registrations, getter/setter access, Count read-only,
Toggle, CheckAll flag combinations, event assignment/readback/sender/index/clear,
and empty-list bulk operations, in separate unrealized and realized controls.
Registration/access and selected value/event checks are explicit assertions;
Toggle and bulk state sequences are snapshots for fixture comparison, not
separate assertions of every static expectation. Both observers completed and
both fixtures repeated exactly in the isolated macOS VM.
The replacement must match both fixtures exactly.

Script records report handle allocation before/after the case, native count,
graying policy, selected index, and per-item tuples ordered State ordinal,
Checked, Header, ItemEnabled, Selected; handler presence and emitted events follow.
Native-binding tuples omit Selected. Boolean fields use 0/1. The script observer
records one final snapshot after processing pending messages, not paired
immediate/after-drain snapshots.

Cocoa observations differ from some generic expectations above: after handle
realization the original native Header/ItemEnabled properties ignore writes;
the realized script setup also loses its pre-realization header/disabled flags.
Fixture output records the actual native values. The adapter must continue to
delegate to LCL rather than invent storage or impose alternate behavior. Native
callback invocation here proves binding and sender/index forwarding; mouse and
keyboard delivery, palette UI and unsupported script callback execution remain
unrun. No skipped GUI case is represented as a pass.
