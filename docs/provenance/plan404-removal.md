<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 catoastro contributors -->
# Removal of plan404

T4.3 removes the complete unlicensed `skychart/library/plan404` directory,
its dynamic loader, ABI declarations, four fallback branches, and packaging
references. No implementation or coefficients are retained in the application.
The original source remains available only as historical Git objects.

The primary CALCEPH provider and catoastro's independently written DE441 fitted
model already cover the supported dates. Their recorded 520-state and 2,121-state
numerical tests remain mandatory in the macOS VM and Linux compiler container.
Out-of-range calls keep the existing unavailable-provider behavior.

Only exceptions for deleted files are removed from REUSE and ScanCode inventories;
no exception hashes or license policies change. Native candidate inventory must
reject plan404 artifacts, and the link-map gate continues to forbid plan404.
Runtime and map evidence will be recorded in the task issue and progress log.
