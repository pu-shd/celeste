from __future__ import annotations

import shutil
from pathlib import Path

import pytest

REPO_ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture
def repo_root() -> Path:
    return REPO_ROOT


@pytest.fixture
def repo_copy(tmp_path: Path) -> Path:
    """A copy of the repository's config and locks that tests may modify."""
    root = tmp_path / "repo"
    root.mkdir()
    shutil.copytree(REPO_ROOT / "config", root / "config")
    (root / "patches").mkdir()
    (root / "releases").mkdir()
    for name in ("upstream.lock.json", "toolchain.lock.json"):
        shutil.copy(REPO_ROOT / name, root / name)
    return root


def pytest_terminal_summary(terminalreporter: pytest.TerminalReporter) -> None:
    skipped = len(terminalreporter.stats.get("skipped", []))
    passed = len(terminalreporter.stats.get("passed", []))
    terminalreporter.write_line(f"cartes: passed={passed} skipped={skipped}")


def pytest_sessionfinish(session: pytest.Session, exitstatus: int) -> None:
    # Silence is not success: skipped tests or an empty collection fail the run.
    reporter = session.config.pluginmanager.get_plugin("terminalreporter")
    skipped = len(reporter.stats.get("skipped", [])) if reporter else 0
    if skipped:
        session.exitstatus = pytest.ExitCode.TESTS_FAILED
    if session.testscollected == 0:
        session.exitstatus = pytest.ExitCode.NO_TESTS_COLLECTED
