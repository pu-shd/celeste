from pathlib import Path

import pytest

from cartes import locks
from cartes.errors import StateError
from cartes.stages import _require_license_clearance


def test_current_packaging_license_review_is_complete(repo_root: Path) -> None:
    lock = locks.load_upstream(repo_root)
    assert lock.licenses_approved
    assert len(lock.raw["license_review"]) == 6
    assert all(item["evidence"].startswith("https://") for item in lock.raw["license_review"])
    _require_license_clearance(repo_root)


def test_publish_clearance_checks_the_prepared_source_commit_and_inventories(
    repo_copy: Path,
) -> None:
    import json

    from cartes import rights_review

    path = repo_copy / "upstream.lock.json"
    lock = json.loads(path.read_text())
    for item in lock["license_review"]:
        item.update(status="approved", evidence="https://example.com/rights-evidence")
    path.write_text(json.dumps(lock))
    commit = lock["sources"][0]["commit"]
    source = {"name": "skychart", "commit": commit}
    proof = {"sha256": dict.fromkeys(rights_review.SOURCE_FILES, "a" * 64)}
    with pytest.raises(StateError, match="prepared inputs"):
        _require_license_clearance(repo_copy, {"sources": [source]})
    prepared = {"sources": [source], "source_license_review": proof}
    _require_license_clearance(repo_copy, prepared)
    source["commit"] = "b" * 40
    with pytest.raises(StateError, match="prepared inputs"):
        _require_license_clearance(repo_copy, prepared)


@pytest.mark.parametrize(
    ("inventory", "mutation"),
    [
        (
            "ledger",
            {
                "schema_version": 1,
                "release_approved": False,
                "counts": {"reuse": 0, "scancode": 0, "installed_data": 0},
                "pending": {"reuse": [], "scancode": [], "installed_data": []},
                "installed_data_count": 1,
            },
        ),
        ("reuse", {"files": {"x": {}}}),
        ("pending", {"x": "a"}),
        ("data", {"files": [{"path": "x", "review": "pending", "license": "NOASSERTION"}]}),
    ],
)
def test_pinning_source_approval_rejects_open_inventory_items(
    tmp_path: Path, inventory: str, mutation: dict[str, object]
) -> None:
    import json

    from cartes import rights_review as rights
    from cartes.errors import IntegrityError

    categories = ("reuse", "scancode", "installed_data")
    documents = {
        "ledger": (
            rights.LEDGER,
            {
                "schema_version": 1,
                "release_approved": True,
                "counts": dict.fromkeys(categories, 0),
                "pending": {key: [] for key in categories},
                "installed_data_count": 1,
            },
        ),
        "reuse": (rights.REUSE, {"files": {}}),
        "scancode": (rights.SCANCODE, {"files": {}, "release_approved": True}),
        "pending": (rights.DATA_PENDING, {}),
        "data": (rights.DATA, {"files": [{"path": "x", "review": "approved", "license": "MIT"}]}),
    }
    for name, doc in documents.values():
        path = tmp_path / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(doc))
    assert rights.check(tmp_path)["installed_data_files"] == 1
    (tmp_path / documents[inventory][0]).write_text(json.dumps(mutation))
    with pytest.raises(IntegrityError, match="source license review evidence"):
        rights.check(tmp_path)
