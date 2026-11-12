from __future__ import annotations

import json
from pathlib import Path


def test_retirement_index_covers_every_original_record(repo_root: Path) -> None:
    mapping = json.loads((repo_root / "config/cartes-retirement-map.json").read_text())
    assert len(mapping["issues"]) == 58
    assert len(mapping["pulls"]) == 89
    assert len(mapping["runs"]) == 245
    assert len(mapping["artifacts"]) == 23
    assert len(mapping["supplements"]) == 2
    assert all("/pu-shd/navceleste/issues/" in value for value in mapping["issues"].values())
    assert all("/pu-shd/navceleste/issues/" in value for value in mapping["pulls"].values())
    for key, filename in (("runs", "runs.md"), ("artifacts", "artifacts.md")):
        text = (repo_root / "docs/evidence/cartes" / filename).read_text()
        for number in mapping[key]:
            heading = "## Run " if key == "runs" else "## Artifact "
            assert heading + number + "\n" in text


def test_current_docs_have_no_retired_repository_urls(repo_root: Path) -> None:
    paths = [repo_root / "README.md", *sorted((repo_root / "docs").rglob("*.md"))]
    remaining = [
        str(path.relative_to(repo_root))
        for path in paths
        if "https://github.com/pu-shd/cartes" in path.read_text()
    ]
    assert remaining == [], "Retired evidence URLs remain in: " + ", ".join(remaining)
