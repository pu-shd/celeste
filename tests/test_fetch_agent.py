from __future__ import annotations

import pytest

from cartes import fetch
from tests.fakes import FakeRunner


def test_source_fetch_passes_only_agent_socket_with_keychain_and_files_disabled(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("SSH_AUTH_SOCK", "/tmp/source-agent.sock")
    monkeypatch.setenv("UNRELATED_ENV_VALUE", "must-not-propagate")
    monkeypatch.setenv("GIT_SSH_COMMAND", "untrusted override must-not-run")
    runner = FakeRunner().on("ls-remote", out="a" * 40 + "\trefs/heads/main\n")
    assert (
        fetch.resolve_remote_ref(
            runner, "ssh://git@github.com/pu-shd/navceleste.git", "refs/heads/main"
        )
        == "a" * 40
    )
    environment = runner.envs[0]
    assert environment is not None
    assert environment["SSH_AUTH_SOCK"] == "/tmp/source-agent.sock"
    assert "UNRELATED_ENV_VALUE" not in environment
    command = environment["GIT_SSH_COMMAND"]
    for option in [
        "-F /dev/null",
        "IdentityFile=none",
        "UseKeychain=no",
        "ForwardAgent=no",
        "StrictHostKeyChecking=yes",
        "BatchMode=yes",
    ]:
        assert option in command
    assert "untrusted override" not in command


def test_macos_without_agent_fails_closed_without_host_keychain_or_key_files(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.delenv("SSH_AUTH_SOCK", raising=False)
    monkeypatch.setattr("cartes.fetch.sys.platform", "darwin")
    runner = FakeRunner().on("ls-remote", out="b" * 40 + "\trefs/heads/main\n")
    fetch.resolve_remote_ref(
        runner, "ssh://git@github.com/pu-shd/navceleste.git", "refs/heads/main"
    )
    environment = runner.envs[0]
    assert environment is not None and "SSH_AUTH_SOCK" not in environment
    assert "UseKeychain=no" in environment["GIT_SSH_COMMAND"]
    assert "IdentityFile=none" in environment["GIT_SSH_COMMAND"]


def test_linux_ci_without_agent_keeps_its_configured_read_only_source_key(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.delenv("SSH_AUTH_SOCK", raising=False)
    monkeypatch.setattr("cartes.fetch.sys.platform", "linux")
    runner = FakeRunner().on("ls-remote", out="c" * 40 + "\trefs/heads/main\n")
    fetch.resolve_remote_ref(
        runner, "ssh://git@github.com/pu-shd/navceleste.git", "refs/heads/main"
    )
    assert runner.envs[0] == fetch.GIT_ENV
