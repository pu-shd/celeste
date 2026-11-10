<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->

# Private profile and explicit upstream import (T12.4)

The macOS default directory references ProductDataDirectoryName in the single
branding unit. The original INI basename remains an internal compatibility
format. The first-run offer appears before that INI is read, only when the new
profile is absent and the upstream profile exists. Explicit --config/--userdir
overrides skip the offer. No is the default button. Acceptance copies settings,
user catalogs and the database; declining records a fresh-profile decision and
copies none. The new marker prevents repeat offers.

A separate unit implements the file operation without a UI or external commands.
It validates separate roots, regular files and directories, rejects symbolic
links/special files, bounds traversal, checks every copied file byte for byte,
and commits a newly owned sibling directory by rename. Failure removes only
its own temporary directory. Existing targets are never merged or overwritten.
Original profile files are never written. Imported INI values inside the old
root are rebased at path boundaries; unrelated external paths are retained and
main.PrivateDir is set to the new root. Source database bytes are copied without
editing schema or tables. The UI asks the user to close the upstream app first.

Test-first native vectors exercise explicit accept/decline, decision persistence,
original file preservation, binary catalog/database copies, path rebasing,
external path boundaries, missing source, existing target, empty directories,
symlink rejection and recursive-root rejection. A separate native test driver
will apply the same unit to a real upstream-created profile in the packaging VM
acceptance gate; it is test evidence, not a shipped automatic-consent mechanism.
Full fork/packaging CI and a full normal VM/native candidate run remain required
before this task can close. The previous existing-profile/no-INI regression
must stay required with an untouched original profile.

No upstream PO, original modification notice, CHANGES, pinned helper source,
clean-room implementation or frozen vector is changed. The upstream allowlist
contains17 files after the network merge; this task adds no upstream paths and only the already allowlisted main/defaults
callers change, and identity/file-operation units are separate.
