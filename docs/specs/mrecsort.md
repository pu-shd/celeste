<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->

# W5: fixed-record sorting as observed through catgen

## Evidence and clean-room boundary

This specification was initially written from source for review on 2026-11-08.
The inspected baseline is `2f605438a1c7502c9c68f728e80e25cba0ad7292`, in
`ws/T5.1-sort-spec`. The original spec-author process executed no application, component, build,
test, or recording. Runtime captures were subsequently added by the orchestrator
in the final section below.
Hex bytes and file inventories below are predictions from source inspection,
not files captured from a current executable. The initial content review is recorded separately; runtime and remaining
workstream evidence must be assessed separately.

Evidence was read locally from `skychart/catgen.lpr`, `skychart/pu_catgen.pas`,
`skychart/pu_catgen.lfm`, `skychart/library/catalog/gcatunit.pas`,
`skychart/library/catalog/skylibcat.pas`, the units in
`skychart/component/mrecsort/`, `skychart/Makefile.in`, `scripts/compile.sh`,
`scripts/test.sh`, `Dockerfile.compile`, `docker-compose.yml`, and
`docs/provenance/linux-compile.md`. These paths identify evidence for the
source-access reviewer; they are not material to copy into a replacement.
This document contains no source excerpts or sorting implementation design.

The issue's referenced `docs/plans/catoastro.md` and `docs/licenses.md` are absent
in this worktree. Their linked contents were not fetched. The owner-supplied
clean-room restrictions govern this session. No component is replaced or removed
by this documentation change; replacement provenance belongs to the later change
in `docs/provenance/`. The implementer must receive only approved specification
and approved fixtures/recordings in a worktree without the restricted component.

## Compatibility surface

The catgen caller uses these identifiers and contracts:

| Surface | Caller-visible meaning |
| --- | --- |
| `mwFixedRecSort.TFixRecSort.Create(RecLen: Integer)` | Select a fixed record size in bytes. Catgen supplies positive sizes. |
| `Stable: Boolean` | Catgen always requests `True`: records with equal comparison keys retain input order. |
| `Start(InFile, OutFile: String; Compare: TmSorCompare)` | Synchronous file-to-file sorting; the input consists solely of fixed-size records. The comparison callback receives two record pointers and returns an integer whose sign determines order. |
| `Free` | Release the sorter after `Start` returns. |
| `mwCompFrom.CompSmallAt` | Compare signed 16-bit values at a zero-based byte offset; used for catalog magnitude keys. |
| `mwCompFrom.CompareTextFrom` | Case-insensitive byte-text comparison at a one-based position and requested width; used for indexes. See the equality caveat below. |

Only this surface is required by the inspected caller. Other public helpers,
registration interfaces, buffer variables, and sorting modes are not requirements
for this replacement. Do not require a particular sorting algorithm or memory
arrangement. Calls are serial; the current caller does not establish concurrent
or reentrant safety.

For valid nonempty files, output is a permutation of complete input records,
ordered by the supplied comparator. Payload bytes travel with their key without
conversion. `Start` leaves its input intact when the two paths differ. The output
path is overwritten. Catgen uses `sort.out` in the destination directory, then
replaces the relevant catalog/index file with that output. Successful completion
should leave neither `sort.out` nor `SorTemp.mkw` there. The latter name is an
observable temporary-file collision concern: use separate destination directories
for separate jobs.

An input byte count not divisible by the record size raises an exception with
the message ``File can`t be divided through N``, where `N` is the decimal record
size. Output/temporary files may already have been created or truncated when a
failure occurs. File-open failures follow filesystem exceptions. No atomic
replacement or failure cleanup guarantee is established. Zero record lengths,
aliased paths, empty direct sorter inputs, invalid pointers, and oversized
records are outside the ordinary catgen contract and need characterization,
not invented success behavior.

## Observable catalog behavior

Binary stars, variable stars, double stars, and nebulae are sorted within each
region file by ascending signed 16-bit magnitude: respectively visual magnitude,
maximum magnitude, first-component magnitude, and nebular magnitude. The key
location is recorded by the header's field positions. Empty and single-record
catalog files bypass sorting. Equal keys preserve source file-list order and
line order within each input file. Append mode includes existing records before
new records in this order. It checks header version, number of files, and record
length for compatibility. It does not establish complete header equivalence.

Magnitudes in these binary records use thousandths of a magnitude. Conversion
rounds to an integer and saturates to the signed 16-bit range, -32768 through
32767. Invalid star magnitude text uses a default of 99 magnitudes, therefore
becomes 32767. The maximum-magnitude setting describes the catalog; it does not
filter out the 40-magnitude fixture below. Strings occupy their configured byte
width, with spaces to the right when necessary. No line delimiters separate
binary records. Integers use the target's native representation; the exact hex
vectors here target little-endian ARM64 macOS and Linux.

Coordinates in binary files are unsigned 32-bit milliarcseconds: right ascension
in degrees and declination measured northward from the south pole. Both have
four bytes. Text coordinates may be decimal degrees or other project-selected
formats. A record with both coordinates zero, or coordinates outside right
ascension 0 through 360 and declination -90 through +90, is rejected. Rejections
are written as original input lines to `reject.txt`; its line endings require
platform recording. Exact upper boundaries also require characterization of
region assignment and must not be inferred from the range check alone.

Binary outlines are not magnitude sorted and hide the normal search-index
option. Text-catalog mode writes descriptor files (`.hdr` and `.info2`) rather
than a sorted binary catalog. Neither is an alternative route for exercising
the two active sort calls.

Search indexes are built from the finished, magnitude-sorted catalog files in
ascending file-number order. A record's locator is its zero-based position in
that finished file. Main identifiers have ASCII spaces removed and are
uppercased. Empty identifiers are omitted. Optional catalog-name prefixes and
alternate-name entries enlarge the key width; the stored width is at most 255
bytes. Entries are padded with spaces and sorted case-insensitively by key.
The default active format is `.ixr`:

| Zero-based offset | Width | Meaning |
| --- | --- | --- |
| 0 | 2 | Signed 16-bit region file number, starting at 1 |
| 2 | 4 | Signed 32-bit record position, starting at 0 |
| 6 | `IxKeylen` | Fixed-width search text, no length byte or terminator |

Thus index record size is six bytes plus `IxKeylen`. Catgen requests the text
comparison at position 7. The conditional `build_old_index` path additionally
uses `.idx` records with two four-byte floating-point coordinates followed by
the key, and comparison at position 9. This define is absent from the inspected
normal build options; legacy recordings must be separately labeled if requested.

**Equality caveat:** source inspection indicates that when all requested text
bytes match, the comparison can also inspect the immediately following byte.
That byte is outside the logical index record. An exact ordering of duplicate
normalized keys is therefore not safely derivable from the index format alone.
Record repeated runs and platform differences before deciding compatibility
policy. Do not substitute a fabricated deterministic duplicate-key vector.
The distinct-key fixtures below avoid this issue. ASCII fixtures also avoid
unverified locale-dependent case conversion.

## Fixture project and input definitions

The following are declarative fixture data, not executable harness code. Each
case has a fresh process and empty output directory. Use plain ASCII, LF input
lines with a final LF, and no byte-order mark. All cases use binary stars,
string identifiers, and decimal-degree coordinates. Materialize a `.prj` INI
file beside each input file using the following settings. Preserve the spelling
`ouputdir`, which is the key consumed by catgen.

| INI section | Required entries |
| --- | --- |
| `Page1` | `binarycat=0`, `type=0`, `shortname=W5A`, `longname=W5 sort fixture`, `numfiles=1`, `inputfiles0=input.txt`, empty `caturl` |
| `Page2` | `ratype=3`, `dectype=1`, `equinox=2000`, `epoch=2000`, `magmax=20`, `identifierformat=0`, `highprecpm=0`, `stardrawing=0`, `stardrawingsize=15` |
| `Page3` | `numitem=33`; fields 0, 1, 2, 3 enabled; fields 4 through 32 disabled; `idprefix=0` |
| `Page3` | Field 0: `fieldindex0=1`, `fieldlength0=5`; field 1: `fieldindex1=7`, `fieldlength1=5`; field 2: `fieldindex2=13`, `fieldlength2=4`; field 3: `fieldindex3=18`, `fieldlength3=7` |
| `Page3` | For fields 4 through 40, index and length are 0. For every field 0 through 40, `calcA` is 1 and `calcB` is 0. Each numbered property uses its decimal field suffix. |
| `Page3` | `label1=RA`, `label2=DEC`, `label3=Id`, `label4=mV`; labels 5 through 35 are `NA`. `altname1` through `altname10` and `altprefix1` through `altprefix10` are all 0. |
| `Page4` | `numfile=0`, `ouputdir=out`, `index=1`, `altindex=0`, `prefname=0`, `append=0` |

Boolean entries are INI false/true numeric values 0/1. Settings not listed for
nebulae, outlines, and color controls are unused by these star fixtures. The
recorder must confirm the loaded field list has exactly the specified meanings;
GUI property events must not silently change fixture interpretation.

The six-line principal fixture, F1, is exactly:

```text
010.0 +10.0 B001 001.500
010.0 +10.0 A001 -01.000
010.0 +10.0 C001 001.500
010.0 +10.0 D001 000.000
010.0 +10.0 E001 040.000
010.0 +10.0 F001 invalid
```

Each line has 24 bytes before LF. All six belong in region 1 of the 50-file
layout. Their shared coordinate prefix in output is the eight bytes
`00 51 25 02 00 2a 75 15` (36,000,000 and 360,000,000 respectively).

## Exact source-derived output vectors

For F1, the complete output directory is `w5a.hdr`, `w5a.ixr`, and all 50 files
`w5a01.dat` through `w5a50.dat`. Files 02 through 50 are exactly zero bytes.
There is no `reject.txt`, `.idx`, `.info2`, `sort.out`, or `SorTemp.mkw` after
successful completion. `w5a01.dat` is exactly 84 bytes: the following six
14-byte records in table order. Concatenate hex bytes without separators;
the table's whitespace is only notation.

| ID | Entire output record in hex |
| --- | --- |
| A001 | `00 51 25 02 00 2a 75 15 41 30 30 31 18 fc` |
| D001 | `00 51 25 02 00 2a 75 15 44 30 30 31 00 00` |
| B001 | `00 51 25 02 00 2a 75 15 42 30 30 31 dc 05` |
| C001 | `00 51 25 02 00 2a 75 15 43 30 30 31 dc 05` |
| E001 | `00 51 25 02 00 2a 75 15 45 30 30 31 ff 7f` |
| F001 | `00 51 25 02 00 2a 75 15 46 30 30 31 ff 7f` |

The complete `w5a.ixr` is 60 bytes, the following 10-byte entries in order:

| Key | Entire index entry in hex |
| --- | --- |
| A001 | `01 00 00 00 00 00 41 30 30 31` |
| B001 | `01 00 02 00 00 00 42 30 30 31` |
| C001 | `01 00 03 00 00 00 43 30 30 31` |
| D001 | `01 00 01 00 00 00 44 30 30 31` |
| E001 | `01 00 04 00 00 00 45 30 30 31` |
| F001 | `01 00 05 00 00 00 46 30 30 31` |

The following table defines the **entire predicted 1,251-byte header** for a
fresh F1 process. Offsets are zero-based. Signed integers use two's complement,
floating values use IEEE 754 binary64, and numeric fields are little-endian.
Text is raw ASCII without a length byte. Any byte not explicitly nonzero in
this table is zero. This last requirement is a prediction about fresh-process
initialization and must be checked against recordings, especially unused fields.

| Offset | Width | Expected value |
| --- | --- | --- |
| 0 | 4 | Header length 1251 |
| 4 | 8 | `CDCSTAR1` |
| 12 | 4 | `W5A` followed by one space |
| 16 | 50 | `W5 sort fixture`, right-padded with spaces to 50 bytes |
| 66 | 4 | Record length 14 |
| 70 | 4 | File count 50 |
| 74 | 8 | Equinox 2000 |
| 82 | 8 | Epoch 2000 |
| 90 | 8 | Maximum magnitude 20 |
| 98 | 16 | Size, units, object type, logarithmic-size flag: all zero |
| 114 | 1 | Prefix mode 0 |
| 115 | 1 | Key length 4 |
| 116 | 66 | Alternate-name flags, alternate-prefix values, identifier format, high-precision-motion flag, ID-prefix flag, and star drawing type: all zero |
| 182 | 24 | Reserved, all zero |
| 206 | 160 | Forty 32-bit field positions: first four are 1, 5, 9, 13; remaining 36 are zero |
| 366 | 60 | Reserved, all zero |
| 426 | 160 | Forty 32-bit field widths: first four are 4, 4, 4, 2; remaining 36 are zero |
| 586 | 60 | Reserved, all zero |
| 646 | 385 | Thirty-five 11-byte labels. Labels 1–4 are `RA`, `DEC`, `Id`, `mV`; 5–13 are `NA`; 14 is blank; 15–35 are `NA`. Every label is right-padded with spaces. |
| 1031 | 220 | Unused text filename, coordinate-mode bytes, and reserved bytes: all zero |

F2 tests the single-record bypass. Use only F1's first line as `input.txt`.
The output file set and header are identical to F1. `w5a01.dat` is exactly the
14-byte B001 record above, `w5a.ixr` is exactly
`01 00 00 00 00 00 42 30 30 31`, and the other 49 data files are empty.

F3 tests file-list tie order. Put F1 lines 1–2 into `input.txt`, lines 3–6 into
`second.txt`, and set `Page1.numfiles=2`, `Page1.inputfiles1=second.txt`.
All output bytes and names must equal F1. This includes stable E001/F001 order
after magnitude saturation. Use the project file list, without an input override.

F4 tests larger files without duplicate search-key ambiguity. Set `index=0`.
The input is 10,000 consecutive copies of the three-line block consisting of
F1 lines 1, 2, 3 in that order. The input has 30,000 lines and 750,000 bytes.
The output file set omits `.ixr`; header bytes remain as above, including key
length 4. `w5a01.dat` is 420,000 bytes: 10,000 A001 records, followed by 10,000
copies of the ordered pair B001, C001. All records have exactly the hex bytes
above. This tests both ordering and retention of equal-key payload order beyond
the small-file case without imposing an internal sorting strategy.

F5 tests rejected input without invoking an empty index sort. Set `index=0`.
Use exactly one line, `000.0 +00.0 Z001 001.000`, followed by LF. All 50 data
files are empty; the header is unchanged. `reject.txt` contains that original
line and one platform-native text line ending. The expected LF-platform bytes
are ASCII for the displayed line followed by `0a`; confirm macOS and Linux
separately. No `.ixr` is expected. This is an all-rejected catalog case, not an
empty text input case.

## Recording by the orchestrator, outside the shipped product

The harness is future orchestration work and is not supplied or executed here.
Prefer a throwaway macOS VM using the owner's repository tooling; the isolated
ARM64 Linux compiler container is an allowed second target. Never execute the
restricted source or fetched toolchains on the operator host. Keep source,
fixture generation, build, launch, and output inspection inside the selected
environment. Export only approved evidence, never credentials or executable
build output to the clean-room implementer.

The local repository has a usable Linux route: `scripts/compile.sh --container`
uses `docker-compose` and `Dockerfile.compile`; its container-local route
requires Linux, AArch64, and FPC 3.2.3. The compiler service is unprivileged and
has networking disabled for the application stage. Its default action builds
catgen but does not record these fixtures. The orchestrator can use an
**unshipped** container-local harness, supplied read-only, with fixture outputs
under the mounted `build/` directory. Ensure Docker actually runs ARM64 Linux;
do not bypass architecture or compiler checks. Prepare any required toolchain
image in the permitted environment under the owner's dependency policy.

After the existing build succeeds, launch the built `skychart/catgen` directly
inside that environment with the single argument `--project=ABSOLUTE_PATH`.
The separate-argument long-option form failed in the macOS baseline run; the
explicit equals form produced the complete expected outputs.
The equivalent short option is `-p`. `--input`/`-i` optionally replaces the
project's complete input file list with one file; it must not be used for F3.
The program still needs an LCL graphical environment despite automatic mode.
Use the compiler image's Xvfb support on Linux and an automated logged-in GUI
session in the macOS VM. No UI automation should change fixture settings after
loading. A bounded timeout must fail on an unexpected dialog or hang.

Run one new process per fixture, with an isolated home/config directory, fixed
ASCII locale, absolute project path, and freshly empty destination. Preserve
the input/project bytes before launch. Automatic mode closes after conversion;
some conversion exceptions are logged and caught, so exit code zero alone is
not success. Capture stdout/stderr and require the full expected file inventory,
lengths, record counts, exact bytes, and absence of temporary files. Report
explicit PASS/FAIL per fixture and a nonzero test count. Missing evidence,
skipped cases, partial output, timeout, and comparison failure must fail the run.

Record at least F1–F5 twice on each target. Preserve raw output files, relative
path manifests including zero-byte files, SHA-256 digests, decoded record
vectors, executable digest, baseline commit, compiler/Lazarus versions, target
architecture, widgetset, locale, invocation, exit status, and logs. Hashes must
be computed from actual recorded files, never substituted with the predictions
in this document. Keep source-derived expectations and runtime observations in
separately labeled artifacts. Any mismatch requires source-author/reviewer
analysis before a revised vector is approved; do not silently regenerate an
oracle to make a replacement pass.

The issue additionally requires a VM build and `test.sh --native
--automated-only`. This checkout contains only `scripts/test.sh` with
`--container`/`--local`, and no identified VM runner or root `test.sh` providing
those flags. The orchestrator must supply the owner's existing VM tooling and
retain that gate; the Linux compile/compliance route is not evidence of its
completion. No signing, notarization, verification, or publishing stage is part
of fixture recording. No GitHub workflow was initiated in this session.

## Remaining characterization and review

F1–F5 supply source-derived exact file vectors before any replacement. Still
needed are actual complete file captures, header-byte confirmation, platform
comparison, and independent spec review in a separate session. Broader coverage
should record duplicate/space-normalized search names, alternate names and
prefixes, numeric identifiers, non-ASCII keys, append compatibility and equal
keys across old/new data, multiple populated regions, other catalog types,
boundary coordinates, malformed fixed-size direct inputs, and interrupted or
failed sorts. Empty direct inputs and empty generated indexes particularly
need timeout-protected recording; no successful behavior is promised here.

Those recordings must use the existing catgen path wherever it can express the
case. Direct component-only edge tests, if needed, belong solely in the
unshipped source-access harness in the allowed VM/container. They must not
expose source expressions, implementation structure, or component code to the
implementer. A later shipped replacement test suite must run locally and in a
container, report explicit results, and use approved fixtures without depending
on the restricted component. This document does not waive CI, packaging, native
automation, provenance, or review requirements and does not claim they passed.

## Runtime captures added after the independent content review

The original sorting component and catgen implementation remain unchanged from
source main `961c7ad53db4bddba6f0a6afd930b3525cfe5057`. The recorder is independently
authored test code based on this reviewed specification. Actual recording source
is `ee5132dfa5c677261a0898c61b69533d3f2d1811`.

`tests/sort/recorded-vectors.json` freezes the actual full relative path list,
byte count and SHA-256 for every F1–F5 output, including all zero-byte files,
plus exact hex for small files. Each fixture ran twice in the macOS c27 build
VM and twice in the Linux AArch64 compiler container. All four manifests for
each fixture are identical, and every source-derived byte prediction above
was confirmed, including the complete header. F4 preserves 30,000 records and
stable equal-key payload order. No output expectation was changed to obtain a
pass. These are runtime-recorded interoperability facts, not implementation code.

The original macOS c26 attempt failed before conversion when the separate-argument
long option produced a nonzero status and no outputs. c27 uses the explicit
equals form and passes the five fixtures twice, 552 fixture checks plus the
nonempty-run guard, and the repository VM/native automated candidate gates.
The c27 catgen executable SHA-256 is
`f0c1b402b96390b44ab6334808284b6ae2a6655bc78418cf091a68cd0090c66d`.
Log: `/Users/bino/cartes-work/sign/4.3-5054-c27/arm64/logs/build.log`; candidate
report: the sibling `reports/native-candidate.json`.

Linux run https://github.com/pu-shd/catoastro/actions/runs/42530378659 passed
all native fixture comparisons, but artifact upload failed because a private
`mktemp` directory blocked host-runner traversal. That upload gate was not waived;
the recorder script now makes the public synthetic evidence directory traversable,
and a fully green CI rerun remains required. No unrelated paths or permissions
are changed. The complete captured file manifests are retained locally. Successful subsequent
CI artifact upload and retrieval are still required and have not yet been
verified; compiled executables and binary catalog output are not committed. The JSON manifests are the requested recorded test vectors.

The earlier remaining-characterization list describes additional cases outside
F1–F5 and remains explicitly unconfirmed. The implementer must not receive or
read restricted source, other checkouts, or original source history. Only this
approved specification, the approved fixture data, public mathematical/API
references and the issue requirements may inform the replacement.

## Typed API clarification for the used caller surface

The following describes parameter contracts, not source declarations. Argument
numbers give positional order. On the supported targets, Pascal `Integer` is
signed 32-bit, `PtrInt` is a signed pointer-sized integer, and `Pointer` is an
untyped native address. Here `String` means the managed `AnsiString` type used
by these units, not a short string or a null-terminated character pointer.

| Entry | Arguments or property value, in order | Result and indexing semantics |
| --- | --- | --- |
| `TFixRecSort.Create` | 1: `RecLen`, an `Integer` passed by value, giving the positive fixed record length in bytes. | Constructs a `TFixRecSort` instance. This is the only sorter constructor used: catalog callers supply the header's record length; active index callers supply six locator bytes plus key width; conditional legacy index callers supply eight coordinate bytes plus key width. Length is a byte count, not an index. |
| `Stable` | Read/write, non-indexed `Boolean` instance property; no positional arguments. Catgen sets it to `True` before `Start`. | Reading yields the stability setting; assignment has no return value. `True` requests input-order retention for records the callback compares equal. No default-setting requirement or behavior for `False` is added here. |
| `TFixRecSort.Start` | 1: `InFile`, input path as a by-value `String`; 2: `OutFile`, output path as a by-value `String`; 3: `Compare`, a by-value `TmSorCompare` function reference. | Synchronous instance procedure with no return value; normal return means the sorting call completed. Failure follows the exception qualifications above. Paths and the callback reference have no numeric indexing convention. |
| `TmSorCompare` callback | 1: `Item1`, by-value `Pointer` to the first record; 2: `Item2`, by-value `Pointer` to the second record. Each points to the record's first byte (byte offset zero), not to a record number or a pointer variable. | Returns `Integer`: negative places the first record before the second, zero denotes comparison equality, positive places it after. Only the sign is required; equality does not require identical payload bytes. |
| `mwCompFrom.CompSmallAt` | 1: `Item1`, typed constant `Pointer` for the first record; 2: `Item2`, typed constant `Pointer` for the second record; 3: `P`, by-value `PtrInt`, the zero-based byte offset of the key in each record. | Returns `Integer`, specifically -1, 0 or +1 for the first signed 16-bit key being less than, equal to or greater than the second. The caller converts its one-based header field position to this zero-based offset. The first two parameters carry record addresses, not untyped constant record buffers. |
| `mwCompFrom.CompareTextFrom` | 1: `Item1`, an untyped constant parameter; 2: `Item2`, an untyped constant parameter; 3: `P`, by-value `Integer`, the one-based starting byte position; 4: `Count`, by-value `Integer`, the requested comparison width in bytes. The used callbacks pass their pointer-valued record variables as the first two actual arguments. | Returns `Integer`, specifically -1, 0 or +1 for case-insensitive text order, equality or reverse order. Position 1 denotes the first record byte; active index callers use position 7, conditional legacy callers position 9. `Count` is a length, not an ending position. The existing equality caveat still applies; this does not promise comparison confined to exactly that width. |

`TmSorCompare` is a plain function type using the compiler's default calling
convention, with no explicit calling-convention directive. It is not a method
pointer (`of object`): no bound instance or hidden object argument is part of
the callback contract. The used callbacks are standalone functions, including
when `Start` is invoked from a form method. `Create` and `Start` themselves are
instance operations; the two comparison helpers are standalone functions and
also have no explicit calling-convention directive. In particular, the untyped
constant parameters of `CompareTextFrom` must remain distinct from both the
typed constant pointers of `CompSmallAt` and the by-value pointers of the
callback. This clarification adds no runtime evidence or review status.
