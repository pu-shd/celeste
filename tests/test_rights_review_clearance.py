from pathlib import Path

import pytest

from cartes import locks
from cartes.errors import StateError
from cartes.stages import _require_license_clearance


def test_partial_rights_progress_keeps_application_and_data_release_reviews_open(
    repo_root: Path,
) -> None:
    review = locks.load_upstream(repo_root).raw["license_review"]
    assert {row["component"] for row in review if row["status"] == "open"} == {
        "SkyChart application and libraries",
        "Base data installed by install_data and install_doc",
    }
    with pytest.raises(StateError, match="license review has open items"):
        _require_license_clearance(repo_root)
