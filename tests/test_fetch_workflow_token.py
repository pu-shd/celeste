import base64

import pytest

from cartes import fetch
from cartes.errors import IntegrityError
from tests.fakes import FakeRunner


def test_workflow_token_is_scoped_to_its_own_repository_and_never_in_argv(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("GITHUB_ACTIONS", "true")
    monkeypatch.setenv("GITHUB_REPOSITORY", "pu-shd/navceleste")
    monkeypatch.setenv("GITHUB_SERVER_URL", "https://github.com")
    monkeypatch.setenv("GITHUB_TOKEN", "test-workflow-token")
    monkeypatch.setenv("UNRELATED_SECRET", "must-not-forward")
    runner = FakeRunner().on("ls-remote", out="a" * 40 + "\trefs/heads/main\n")
    fetch.resolve_remote_ref(runner, "https://github.com/pu-shd/navceleste.git", "refs/heads/main")
    env = runner.envs[0]
    assert env is not None
    assert env["GIT_CONFIG_COUNT"] == "1"
    assert env["GIT_CONFIG_KEY_0"] == "http.https://github.com/pu-shd/navceleste.git.extraheader"
    assert (
        env["GIT_CONFIG_VALUE_0"]
        == "AUTHORIZATION: basic "
        + base64.b64encode(b"x-access-token:test-workflow-token").decode()
    )
    assert "GITHUB_TOKEN" not in env and "UNRELATED_SECRET" not in env
    assert "test-workflow-token" not in str(runner.calls)
    assert "core.hooksPath=/dev/null" in runner.calls[0]


@pytest.mark.parametrize(
    ("repository", "server", "token"),
    [
        ("", "https://github.com", "test-token"),
        ("owner/repo/extra", "https://github.com", "test-token"),
        ("../repo", "https://github.com", "test-token"),
        ("owner/repo", "https://foreign.example", "test-token"),
        ("owner/repo", "https://github.com", "bad\nheader"),
    ],
)
def test_invalid_workflow_token_context_fails_before_git(
    monkeypatch: pytest.MonkeyPatch, repository: str, server: str, token: str
) -> None:
    monkeypatch.setenv("GITHUB_ACTIONS", "true")
    monkeypatch.setenv("GITHUB_REPOSITORY", repository)
    monkeypatch.setenv("GITHUB_SERVER_URL", server)
    monkeypatch.setenv("GITHUB_TOKEN", token)
    runner = FakeRunner().on("ls-remote", out="a" * 40 + "\trefs/heads/main\n")
    with pytest.raises(IntegrityError, match="workflow authentication"):
        fetch.resolve_remote_ref(
            runner, "https://github.com/pu-shd/navceleste.git", "refs/heads/main"
        )
    assert not runner.calls


def test_https_operator_fetch_keeps_existing_agent_only_authentication(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.delenv("GITHUB_ACTIONS", raising=False)
    monkeypatch.setenv("GITHUB_TOKEN", "must-not-use-operator-token")
    monkeypatch.setenv("SSH_AUTH_SOCK", "/tmp/existing-agent.sock")
    runner = FakeRunner().on("ls-remote", out="a" * 40 + "\trefs/heads/main\n")
    fetch.resolve_remote_ref(runner, "https://github.com/pu-shd/navceleste.git", "refs/heads/main")
    env = runner.envs[0]
    assert env is not None
    assert env["GIT_CONFIG_KEY_0"] == "url.ssh://git@github.com/.insteadOf"
    assert env["GIT_CONFIG_VALUE_0"] == "https://github.com/"
    assert "IdentityFile=none" in env["GIT_SSH_COMMAND"]
    assert "UseKeychain=no" in env["GIT_SSH_COMMAND"]
    assert "must-not-use-operator-token" not in str(env)
