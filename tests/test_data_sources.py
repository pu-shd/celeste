from pathlib import Path

from cartes import locks
from cartes.sourcebundle import REQUIRED


def test_sun_source_is_the_reviewed_recipe_in_corresponding_source(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    assert all(archive.name != "spicesun" for archive in lock.archives)
    assert "data/ephemerides/sun-de440s.json" in REQUIRED["skychart"]
