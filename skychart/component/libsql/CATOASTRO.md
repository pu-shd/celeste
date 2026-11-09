<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# catoastro libsql fork

This fork uses the original MAL section 9a licensing election, stated in the top-level
NOTICES.txt. Original author notices and the complete MAL text remain retained.

Only SQLite is registered in the native FPC package. libmysql.pas and pasmysql.pas
are removed. The historical readme and Delphi-era documentation describe upstream
features and are retained for attribution/history; their MySQL examples do not
apply to this fork. No MySQL backend is available.

The standard build runs the actual SQLite/application CRUD harness documented in
`tests/sqlite/vectors.pas` in the isolated ARM64 VM/compiler container. It creates
only synthetic temporary databases, never copies a user database, and leaves
production schema/migration behavior unchanged.
