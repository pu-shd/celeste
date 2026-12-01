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
    monkeypatch.setenv("CELESTE_CONTAINER_BOOTSTRAP", "1")
    assert install_locked.container_allowed() is True
    monkeypatch.delenv("CELESTE_CONTAINER_BOOTSTRAP")
    assert install_locked.container_allowed() is False
    monkeypatch.setenv("CELESTE_CONTAINER_BOOTSTRAP", "1")
    monkeypatch.setattr(platform, "system", lambda: "Darwin")
    assert install_locked.container_allowed() is False


def test_shellcheck_preinstall_keeps_original_hashes_and_changes_only_release_request(
    tmp_path: Path,
) -> None:
    from tools.compliance.install_locked import prepare_shellcheck

    block = (
        "shellcheck-py==0.11.0.1 " + chr(92) + chr(10) + "    --hash=sha256:" + "a" * 64 + chr(10)
    )
    requirements = tmp_path / "requirements-dev.lock"
    requirements.write_text("other==1 --hash=sha256:" + "b" * 64 + "\n" + block)
    calls: list[list[str]] = []

    def run(argv: list[str]) -> CompletedProcess[str]:
        calls.append(argv)
        child = Path(argv[argv.index("-r") + 1])
        assert child.read_text() == block
        assert "--require-hashes" in argv and "--no-deps" in argv
        assert any("--download-scripts=" in value and "?download=1" in value for value in argv)
        assert any(
            "12b331c1d2db6b9eb13cfca64306b1b157a86eb69db83023e261eaa7e7c14588" in value
            for value in argv
        )
        return CompletedProcess(argv, 0, "installed", "")

    assert (
        prepare_shellcheck(Path("/work/.venv/bin/python"), requirements, run, lambda _: None) == 0
    )
    assert len(calls) == 1 and requirements.read_text().endswith(block)
    requirements.write_text("shellcheck-py==0.12.0 --hash=sha256:" + "a" * 64 + "\n")
    with pytest.raises(ValueError, match="pinned shellcheck"):
        prepare_shellcheck(Path("/work/.venv/bin/python"), requirements, run, lambda _: None)


def test_generated_data_baseline_is_kept_in_the_mounted_build_output() -> None:
    root = Path(__file__).resolve().parents[2]
    workflow = (root / ".github/workflows/checks.yml").read_text()
    assert "build/data-base-known-pending.json" in workflow
    assert "CELESTE_DATA_BASELINE=build/data-base-known-pending.json" in workflow
    assert "data/base-known-pending.json" not in workflow
    assert "./build:/work/build" in (root / "docker-compose.yml").read_text()


def test_scan_lock_does_not_include_development_tools() -> None:
    root = Path(__file__).resolve().parents[2]
    scan = (root / "requirements-scan.lock").read_text()
    dev = (root / "requirements-dev.lock").read_text()
    assert "scancode-toolkit==" in scan
    assert "shellcheck-py==" not in scan
    assert "shellcheck-py==" in dev


def test_scanner_installs_its_lock_without_bootstrapping_shellcheck(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    from tools.compliance import install_locked

    interpreter = tmp_path / ".venv/bin/python"
    interpreter.parent.mkdir(parents=True)
    interpreter.touch()
    requirements = tmp_path / "requirements-scan.lock"
    requirements.touch()
    observed: list[tuple[Path, Path]] = []

    def install(python: Path, lock: Path, *_: object) -> int:
        observed.append((python, lock))
        return 0

    def shellcheck(*_: object) -> int:
        raise AssertionError("scanner tried to install ShellCheck")

    monkeypatch.setattr(install_locked, "container_allowed", lambda: True)
    monkeypatch.setattr(install_locked, "install", install)
    monkeypatch.setattr(install_locked, "prepare_shellcheck", shellcheck)
    assert (
        install_locked.main(["--python", str(interpreter), "--requirements", str(requirements)])
        == 0
    )
    assert observed == [(interpreter, requirements)]


def test_shellcheck_retries_expired_release_redirect_with_the_same_hash() -> None:
    calls: list[list[str]] = []
    delays: list[int] = []

    def run(argv: list[str]) -> CompletedProcess[str]:
        calls.append(argv)
        if len(calls) == 1:
            return CompletedProcess(argv, 1, "", "error: HTTP Error 618: jwt:expired")
        return CompletedProcess(argv, 0, "", "")

    assert (
        install(
            Path("/work/.venv/bin/python"),
            Path("shellcheck.lock"),
            run,
            delays.append,
            build_options=True,
        )
        == 0
    )
    assert delays == [2]
    first, retry = (argv[-1] for argv in calls)
    assert first != retry
    assert "?download=1&retry=" in retry
    assert first.split("sha256=")[1] == retry.split("sha256=")[1]
