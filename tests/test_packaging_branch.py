from pathlib import Path

from cartes import gitcheck
from tests.fakes import FakeRunner


def test_release_membership_checks_packaging_branch_in_consolidated_repository(
    tmp_path: Path,
) -> None:
    commit = "a" * 40
    runner = (
        FakeRunner()
        .on("git", "status")
        .on("git", "rev-parse", out=commit)
        .on("git", "fetch")
        .on(
            "git",
            "merge-base",
            fn=lambda argv: (0 if argv[-1] == "origin/packaging" else 1, "", ""),
        )
    )
    assert gitcheck.clean_head(runner, tmp_path) == commit
