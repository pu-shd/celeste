# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_project_and_locked_metadata_share_the_new_repository_identity() -> None:
    project = tomllib.loads((ROOT / "pyproject.toml").read_text())
    lock = tomllib.loads((ROOT / "uv.lock").read_text())
    assert project["project"]["name"] == "navceleste-compliance"
    assert any(
        p["name"] == project["project"]["name"] and p.get("source", {}).get("virtual") == "."
        for p in lock["package"]
    )


def test_ci_retains_frozen_exception_checks_with_the_new_environment_prefix() -> None:
    workflow = (ROOT / ".github/workflows/checks.yml").read_text()
    for kind in ("REUSE", "DATA", "SCANCODE"):
        assert "NAVCELESTE_" + kind + "_BASELINE=" in workflow
        assert "CATOASTRO_" + kind + "_BASELINE=" not in workflow
    assert "base-known-exceptions.json" in workflow
    assert "base-known-pending.json" in workflow
