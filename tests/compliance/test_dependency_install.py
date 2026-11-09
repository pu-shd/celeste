# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import platform
from pathlib import Path
from subprocess import CompletedProcess

import pytest

from tools.compliance.install_locked import install


def test_hash_locked_dependency_download_retries_only_transient_failure() -> None:
    calls: list[list[str]] = []
    waits: list[int] = []

    def run(argv: list[str]) -> CompletedProcess[str]:
        calls.append(argv)
        return CompletedProcess(
            argv, 1 if len(calls) == 1 else 0, "", "HTTP Error 504" if len(calls) == 1 else ""
        )

    assert (
        install(Path("/work/.venv/bin/python"), Path("requirements-dev.lock"), run, waits.append)
        == 0
    )
    assert len(calls) == 2 and waits == [2]
    assert (
        calls[0]
        == calls[1]
        == [
            "/work/.venv/bin/python",
            "-m",
            "pip",
            "install",
            "--require-hashes",
            "--no-deps",
            "-r",
            "requirements-dev.lock",
        ]
    )


@pytest.mark.parametrize(
    "message, attempts",
    [
        ("HTTP Error 504", 4),
        ("hash mismatch", 1),
        ("HTTP Error 504; hash mismatch", 1),
        ("invalid configuration", 1),
    ],
)
def test_dependency_failure_never_becomes_success(message: str, attempts: int) -> None:
    calls: list[list[str]] = []

    def run(argv: list[str]) -> CompletedProcess[str]:
        calls.append(argv)
        return CompletedProcess(argv, 7, "", message)

    assert (
        install(Path("/work/.venv/bin/python"), Path("requirements-dev.lock"), run, lambda _: None)
        == 7
    )
    assert len(calls) == attempts


def test_every_container_uses_the_same_hash_locked_bootstrap() -> None:
    root = Path(__file__).resolve().parents[2]
    for name in ["Dockerfile.tests", "Dockerfile.scan", "Dockerfile.compile"]:
        text = (root / name).read_text()
        assert "COPY tools/compliance/install_locked.py" in text
        assert "python /tmp/install-locked.py" in text


def test_bootstrap_refuses_the_operator_account(monkeypatch: pytest.MonkeyPatch) -> None:
    from tools.compliance import install_locked

    monkeypatch.setattr(install_locked, "container_allowed", lambda: False)
    assert install_locked.main([]) == 2


def test_buildkit_bootstrap_requires_explicit_container_marker(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    from tools.compliance import install_locked

    monkeypatch.setattr(platform, "system", lambda: "Linux")
    monkeypatch.setattr(platform, "machine", lambda: "aarch64")
    monkeypatch.setenv("CATOASTRO_CONTAINER_BOOTSTRAP", "1")
    assert install_locked.container_allowed() is True
    monkeypatch.delenv("CATOASTRO_CONTAINER_BOOTSTRAP")
    assert install_locked.container_allowed() is False
    monkeypatch.setenv("CATOASTRO_CONTAINER_BOOTSTRAP", "1")
    monkeypatch.setattr(platform, "system", lambda: "Darwin")
    assert install_locked.container_allowed() is False
