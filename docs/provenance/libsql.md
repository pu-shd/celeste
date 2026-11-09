<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# libsql licensing election and SQLite build (T7.1)

The owner authorized use of the original Modified Artistic License section 9a
fork-license permission. This checkout's verbatim grant is retained at
`skychart/component/libsql/ModifiedArtisticLicense.txt`; section 9b also confirms
GPL forks. `NOTICES.txt` makes the catoastro GPL-3.0-or-later election explicit,
without restricting the credited authors' licensing of their originals.
Original copyright notices and disclaimers remain. REUSE metadata records this
fork's election for the existing MAL-governed file set; it does not manufacture
rights for unrelated or unlicensed files.

Zeos-derived `libmysql.pas` and `pasmysql.pas` are deleted. Build and component
registration references no longer instantiate that backend, including the old
Delphi package entries. The legacy database-type enum is retained for persisted
API compatibility; requesting its MySQL choice cannot instantiate a backend.
No database schema or production migration is changed.

Tests were written before these edits. The static scope/notice tests initially
failed, with the real files/backend present. An isolated Pascal harness exercises
actual TLiteDB transactions and actual TCDCdb observatory/comet CRUD, schema
creation, persistence and reopen using synthetic temporary databases. Those
files are generated only in the VM/container and are not shipped or committed.
Native and CI execution are pending; this is not an acceptance claim.
