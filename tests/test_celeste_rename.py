import argparse
from pathlib import Path

import pytest

from cartes import cli, locks
from cartes.branding import apply_to_distribution, load
from tests.branding_fixtures import upstream_distribution, write_source
from tests.fakes import FakeRunner


def test_packaging_uses_the_celeste_repository(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    assert lock.source("skychart").url == "https://github.com/pu-shd/celeste.git"
    assert "CARTES_GITHUB_REPO=pu-shd/celeste\n" in (repo_root / "example.env").read_text()


def test_local_launch_opens_the_main_bundle_from_candidate_identity(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    source = write_source(tmp_path)
    unit = source / "skychart/cu_branding.pas"
    unit.write_text(unit.read_text().replace("Example Observatory", "Celeste"))
    dist = upstream_distribution(tmp_path)
    apply_to_distribution(dist, load(source))
    runner = FakeRunner().on("/usr/bin/open")
    monkeypatch.setattr(cli, "SubprocessRunner", lambda: runner)
    result = cli.cmd_open_app(argparse.Namespace(dist=dist, wait=False))
    app = dist / "Celeste.app"
    assert result["app"] == str(app)
    assert runner.called("/usr/bin/open", "-n", str(app))
