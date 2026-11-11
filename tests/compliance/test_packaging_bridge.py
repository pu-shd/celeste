# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from pathlib import Path


def test_default_branch_scheduled_detector_uses_private_packaging_branch() -> None:
    root = Path(__file__).resolve().parents[2]
    workflow = (root / ".github/workflows/upstream-check.yml").read_text()
    assert 'cron: "17 6 * * 1"' in workflow
    assert "workflow_dispatch:" in workflow
    assert "ref: packaging" in workflow
    assert "persist-credentials: false" in workflow
    assert "contents: read" in workflow and "issues: write" in workflow
    assert "GH_TOKEN: ${{ github.token }}" in workflow
    assert "CARTES_GITHUB_REPO: ${{ github.repository }}" in workflow
    assert "secrets." not in workflow and "pu-shd/cartes" not in workflow
    assert "python -m cartes upstream-check --write --open-issue" in workflow


def test_default_branch_manual_release_validation_uses_reviewed_packaging() -> None:
    root = Path(__file__).resolve().parents[2]
    workflow = (root / ".github/workflows/release-validation.yml").read_text()
    assert "workflow_dispatch:" in workflow and "ref: packaging" in workflow
    assert "persist-credentials: false" in workflow
    assert "contents: read" in workflow and "secrets." not in workflow
    assert "pull_request:" not in workflow and "push:" not in workflow
    assert "python -m cartes check-published" in workflow
