# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
"""On macOS every window's Help button is hidden; the Help menu reaches the manual."""

from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAIN = (ROOT / "skychart/pu_main.pas").read_text(encoding="latin-1")


def test_cocoa_installs_and_removes_the_help_button_hider() -> None:
    match = re.search(r"\{\$ifdef LCLCocoa\}\n    ApplyMacAppearance;.*?\{\$endif\}", MAIN, re.S)
    assert match and "InstallHelpButtonHider;" in match.group(0)
    destroy = re.search(r"\nprocedure Tf_main\.FormDestroy\b.*?\nend;\n", MAIN, re.S)
    assert destroy and "RemoveHelpButtonHider;" in destroy.group(0)
    assert "  {$ifdef LCLCocoa}cu_dialog_buttons,{$endif}\n" in MAIN


def _help_buttons() -> list[tuple[Path, str]]:
    found = []
    for form in sorted((ROOT / "skychart").glob("*.lfm")):
        current = None
        for line in form.read_text(encoding="latin-1").splitlines():
            match = re.match(r"\s*object (\w+): T(?:Button|BitBtn)\b", line)
            if match:
                current = match.group(1)
            elif current and re.match(r"\s*Caption = '&?Help'$", line):
                found.append((form, current))
                current = None
    return found


def test_every_window_help_button_keeps_the_help_caption() -> None:
    """The hider matches by caption, so no form may relabel its Help button."""
    buttons = _help_buttons()
    assert len(buttons) >= 25
    for form, name in buttons:
        source = form.with_suffix(".pas").read_text(encoding="latin-1")
        for caption in re.findall(rf"\b{name}\.Caption := ([^;]+);", source):
            assert caption.strip() == "rsHelp", (form.name, name, caption)
