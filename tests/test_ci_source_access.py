import re
from pathlib import Path

from cartes import locks


def test_packaging_checks_ignore_pages_only_changes(repo_root: Path) -> None:
    workflow = (repo_root / ".github/workflows/checks.yml").read_text()
    filters = re.findall(r"^    paths-ignore:\n((?:      - '[^'\n]+'\n)+)", workflow, re.MULTILINE)
    assert len(filters) == 2  # PRs and pushes to packaging
    pages_paths = {
        "website/**",
        "tests/website/**",
        "scripts/generate-appcasts.mjs",
        ".github/workflows/pages.yml",
    }
    for block in filters:
        assert pages_paths <= set(re.findall(r"'([^']+)'", block))


def test_ci_cannot_reinstall_the_retired_source_deploy_key(repo_root: Path) -> None:
    workflow = (repo_root / ".github/workflows/checks.yml").read_text()
    for retired in (
        "CELESTE_SOURCE_SSH_KEY",
        "CATOASTRO_SOURCE_SSH_KEY",
        "IdentityFile ~/.ssh/celeste-source",
    ):
        assert retired not in workflow, "CI must not require the retired deploy key"
    assert "python -m cartes verify-inputs" in workflow


def test_source_transport_supports_https_access_without_the_retired_ssh_key(
    repo_root: Path,
) -> None:
    upstream = locks.load_upstream(repo_root)
    source = upstream.source("skychart")
    assert source.url == "https://github.com/pu-shd/celeste.git"
    assert source.ref == "refs/heads/main"
    assert source.commit == "90871c03bfd611bb583963db87a8e6d9baa49c8a"
    assert upstream.upstream_version == "4.3-5065"
