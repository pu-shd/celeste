"""Check the reviewed corresponding-source inventories before packaging."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError

LEDGER = "docs/provenance/rights-review-ledger.json"
REUSE = ".reuse/known-exceptions.json"
SCANCODE = "config/scancode-known-exceptions.json"
DATA_PENDING = "data/known-pending.json"
DATA = "data/PROVENANCE.json"
SOURCE_FILES = (LEDGER, REUSE, SCANCODE, DATA_PENDING, DATA)


def check(root: Path) -> dict[str, Any]:
    digests = {}
    documents = {}
    try:
        for name in SOURCE_FILES:
            path = root / name
            if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
                raise ValueError("unsafe inventory: " + name)
            payload = path.read_bytes()
            documents[name] = json.loads(payload)
            digests[name] = hashlib.sha256(payload).hexdigest()
        ledger = documents[LEDGER]
        categories = ("reuse", "scancode", "installed_data")
        if (
            ledger["schema_version"] != 1
            or ledger["release_approved"] is not True
            or ledger["counts"] != dict.fromkeys(categories, 0)
            or ledger["pending"] != {key: [] for key in categories}
            or documents[REUSE]["files"] != {}
            or documents[SCANCODE]["files"] != {}
            or documents[SCANCODE]["release_approved"] is not True
            or documents[DATA_PENDING] != {}
        ):
            raise ValueError("unresolved source or data rights findings")
        rows = documents[DATA]["files"]
        if (
            not rows
            or len(rows) != ledger["installed_data_count"]
            or len({row["path"] for row in rows}) != len(rows)
            or any(row["review"] != "approved" or row["license"] == "NOASSERTION" for row in rows)
        ):
            raise ValueError("installed-data rights are incomplete")
    except (OSError, ValueError, KeyError, TypeError) as error:
        raise IntegrityError(f"invalid source license review evidence: {error}") from error
    return {"sha256": digests, "installed_data_files": len(rows)}
