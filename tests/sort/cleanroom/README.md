<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
# Independent sorter tests

The initial behavior tests were written before the replacement units, from the
approved spec and runtime JSON alone. Helper tests and packaging were added
afterward. Run in an isolated ARM64 macOS VM first, or ARM64 Linux
container. No tests or compiler have been run by the implementer on the operator
host. Compilation enables assertions, range, overflow and I/O checks.

The project compiler image pins FPC 3.2.3 and Python dependencies through the
repository lockfiles. Build with `docker-compose build compiler`, then run
`docker-compose run --rm compiler`. The standard isolated compile invokes
`scripts/sort-vectors.sh`, which runs this Python suite only in the Linux ARM64
container, with no runtime network. No packages install into system Python.

The native Apple Silicon VM runs the checked Pascal comparison suite and all
recorded catgen fixtures through `scripts/sort-vectors.sh`. It does not require
a new guest Python environment. Both paths require explicit completion evidence.

The suite requires explicit completion markers, nonzero test counts, exact
recorded bytes/SHA-256, input preservation, output overwrite, scratch cleanup,
multiple external merge passes, equal-key order, signed/unaligned keys, typed
and untyped pointer argument contracts, bounded text comparisons and failures.
All subprocesses have deadlines and checked exit status. Source F1/F3 record
order is reconstructed from the approved spec, not existing application code.
F4 is checked against its recorded size and SHA-256. F5 bypasses the sorter and
is reserved for the orchestrator's full catgen tests. These unit-level tests do
not establish catgen integration or the complete F1–F5 file inventories.

Integration must replace caller imports with `cdcRecordSort` and
`cdcRecordCompare` and add `skychart/component/recordsort` to unit search paths.
There are deliberately no compatibility units with the restricted unit names.
The orchestrator must inspect the final catgen link map for the absence of both
old unit names. No existing caller/build file was inspected or modified here.

`Stable=False` also uses the stable algorithm. Empty direct inputs, identical
expanded input/output paths, invalid constructor sizes and nil callbacks raise
exceptions; these are defensive replacement policies outside the characterized
catgen contract. Other filesystem aliases are not detected. Comparators must
receive valid record pointers and key ranges and define a consistent ordering.
Memory use is bounded by two 256 KiB chunk buffers or two full records for
records larger than that budget; disk passes hold two record buffers. Runtime is
O(n log n) comparisons and external passes use O(n) scratch disk space.

Text comparison deliberately reads only Count bytes. The original extra-byte
equality caveat is not an approved deterministic oracle. Duplicate text keys
therefore have stable bounded-key order here; equivalence to uncharacterized
original duplicate-key/non-ASCII behavior is not claimed.

F4 investigation diagnostic (2026-11-08): `record_vectors.pas` now includes
`record_mismatch.inc` and prints `SORT_RECORD_MISMATCH` after a catalog-byte
failure. Offsets and record indexes are zero-based. Each line contains only the
first mismatching 14-byte record, both file lengths, and the first differing
byte offset; `<eof>` identifies an absent record. A partial record prints its
available bytes. Existing comparisons and acceptance counts are unchanged.

The standalone `diagnostic_tests.pas` checks this reporting helper, including a
420,000-byte buffer and the 262,136-byte chunk boundary. In the orchestrator's
existing pinned compiler container or ARM64 macOS VM, compile it with FPC
`-B -Mobjfpc -Sh -Cr -Co -Ci -Sa -gl`, directing unit/executable output to an
isolated scratch directory with `-FU` and `-FE`, then run that executable with
a bounded timeout. Require exit zero and the explicit marker
`PASS catalog diagnostic suite: 9 checks`. It requires only the RTL and the
adjacent include. This diagnostic test is additional handoff work; the existing
suite runner and all acceptance gates are unchanged. Neither the diagnostic
test nor the modified recording harness has been compiled or executed by this
investigator.

Scratch-name collision regression (2026-11-08): the Python suite now requires
**eight passing, unskipped tests**, retaining all seven previous cases. The new
case supplies an `OnGetTempFile` callback that repeats an unused name until a
file is created, then checks the complete F4 output bytes and frozen size/hash.
It was authored before changing the sorter and is expected to fail against the
previous two-unreserved-names implementation; it has not been executed against
either version. The replacement now reserves an owned directory using
`CreateGUID` and `CreateDir`, places two distinct run paths inside it, and
attempts both file removals and directory removal on success or failure.
Failure to reserve a directory raises without deleting the unowned candidate.

`external_sort_tests.pas` is a native Pascal regression requiring no Python. It
uses 80,001 uniquely tagged 14-byte records (five chunks, three merge passes),
checks every output byte including equal-key stability, input preservation,
repeat sorting, and cleanup after success and an intentional comparison failure
during disk merging. It explicitly demonstrates the collision-prone callback
contract before sorting. It must finish with exit zero and the exact marker
`PASS external sort suite: 10 checks`. The Linux container runner compiles and
runs it in addition to the unchanged nine comparator checks and the now-eight
Python tests.

For the isolated native Apple Silicon VM, the orchestrator should compile this
new program with the same pinned compiler and checked flags as the comparator
suite, adding `-Fu` for `skychart/component/recordsort` and directing `-FU`/`-FE`
to an isolated build directory. Run `external_sort_tests ABSOLUTE-SCRATCH-PARENT`
with a 120-second deadline and require its ten-check marker and zero exit.
The parent must already exist; the test reserves and removes its own child.
Existing native integration scripts are outside this follow-up's edit boundary,
so native invocation is handed off explicitly here. The full F1–F5 twice-run
acceptance gate, all frozen vectors and diagnostic checks remain required.
All added/changed tests and compiler/container/VM runs are **UNEXECUTED** by
this implementer; only manual source review was performed.
