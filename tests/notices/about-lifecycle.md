<!-- SPDX-License-Identifier: GPL-3.0-or-later -->
<!-- SPDX-FileCopyrightText: 2026 NavCeleste contributors -->
# Actual Cocoa About lifecycle regression

The normalrc4 VM build completed all15 About branding assertions, then exited134
while finalizing widgets. The stack shows CocoaWSScrollers' queued
TASyncLCLControlAdjustSizer.doAdjustSize calling a destroyed control. Its raw
control pointer is retained until Application processes the async queue; the
fixture refreshes language/memo layout then frees the form without returning
to the event loop. The gate correctly rejected the nonzero exit after PASS text.

Recorded failing log:1.0.0-rc.4/arm64/logs/build.log; no assertions are removed.
Reproduce with the actual form and legacy Always scrollbars in a throwaway VM.
Drain native messages while controls remain alive after language refresh and
before destroying forms, and process after destruction to expose any remaining
callback. Require all15 unchanged assertions and normal exit; repeat under
Always and Automatic scrollbar styles. No widgetset, production UI, baseline,
license exception or gate is changed by the fixture correction.
