# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""The toolbar editor keeps the saved button order on bars that wrap."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COCOA_ONLY = (
    'if [ "$widget" = cocoa ]; then\n'
    '  "$compiler" "${flags[@]}" -Cr -Co -Ci tests/notices/toolbar-tooltips.pas'
)


def test_toolbar_editor_places_controls_before_wrapping() -> None:
    editor = (ROOT / "skychart" / "pu_edittoolbar.pas").read_text(errors="replace")
    body = editor[editor.index("procedure Tf_edittoolbar.ActivateToolbar;") :]
    body = body[: body.index("\nend;")]
    off = body.index("editbar[p].Wrapable := False;")
    assert body.index("wrapable := editbar[p].Wrapable;") < off
    assert off < body.index("editbar[p].BeginUpdate;")
    assert body.rindex("editbar[p].EndUpdate;") < body.index("editbar[p].Wrapable := wrapable;")
    assert "editControl[n].Top := 0;" in body


def test_native_suite_checks_the_editor_on_every_system() -> None:
    suite = (ROOT / "scripts" / "about-credit.sh").read_text()
    assert suite.index("tests/notices/toolbar-layout.pas") < suite.index(COCOA_ONLY)
    assert suite.count('grep -Fx "PASS: 6 toolbar layout checks"') == 2
