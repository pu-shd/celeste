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
