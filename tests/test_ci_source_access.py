from pathlib import Path

from cartes import locks


def test_ci_cannot_reinstall_the_retired_source_deploy_key(repo_root: Path) -> None:
    workflow = (repo_root / ".github/workflows/checks.yml").read_text()
    for retired in (
        "NAVCELESTE_SOURCE_SSH_KEY",
        "CATOASTRO_SOURCE_SSH_KEY",
        "IdentityFile ~/.ssh/navceleste-source",
    ):
        assert retired not in workflow, "CI must not require the retired deploy key"
    assert "python -m cartes verify-inputs" in workflow


def test_source_transport_supports_https_access_without_the_retired_ssh_key(
    repo_root: Path,
) -> None:
    upstream = locks.load_upstream(repo_root)
    source = upstream.source("skychart")
    assert source.url == "https://github.com/pu-shd/navceleste.git"
    assert source.ref == "refs/heads/main"
    assert source.commit == "686b1048d231023293411150e765253ef7219dcc"
    assert upstream.upstream_version == "4.3-5056"
