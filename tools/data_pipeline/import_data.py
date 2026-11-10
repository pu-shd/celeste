# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Install byte-preserved datasets from reviewed source identities; never download."""

from __future__ import annotations

import argparse
import json
import shutil
import tarfile
from pathlib import Path
from typing import Any

from tools.compliance.data_provenance import (
    inventory,
    safe_data_path,
    safe_file,
    source_identity,
    validated_star_recipe,
)


def install(
    root: Path, destination: Path, manifest: dict[str, Any], sources: dict[str, Any]
) -> int:
    expected = inventory(root, sources)
    rows = manifest.get("files", [])
    if not rows or {row["path"] for row in rows} != expected or len(rows) != len(expected):
        raise ValueError("manifest does not cover all installation inputs")
    directories = []
    for name in safe_file(root, "tools/dir.lst").read_text().splitlines():
        if not name:
            continue
        if name not in {"data", "cat", "doc"} and not safe_data_path(name):
            raise ValueError("unsafe installation directory")
        target = destination / name
        if not target.resolve().is_relative_to(destination.resolve()) or target.is_symlink():
            raise ValueError("escaping installation directory")
        directories.append(target)
    star_records = validated_star_recipe(root, rows)
    # Validate every input before changing the destination.
    for row in rows:
        source = safe_file(root, row["source_path"])
        if source_identity(root, row, star_records=star_records) != (row["sha256"], row["size"]):
            raise ValueError("dataset checksum differs: " + row["path"])
        if not safe_data_path(row["path"]):
            raise ValueError("unsafe installation output")
        target = destination / row["path"]
        if not target.resolve().is_relative_to(destination.resolve()) or target.is_symlink():
            raise ValueError("escaping installation destination")
    for directory in directories:
        directory.mkdir(parents=True, exist_ok=True)
        directory.chmod(0o755)
    for row in rows:
        source = root / row["source_path"]
        target = destination / row["path"]
        target.parent.mkdir(parents=True, exist_ok=True)
        if "archive_member" in row:
            with tarfile.open(source) as archive:
                stream = archive.extractfile(row["archive_member"])
                if stream is None:
                    raise ValueError("missing archive member")
                with stream, target.open("wb") as output:
                    shutil.copyfileobj(stream, output)
        else:
            shutil.copyfile(source, target)
        target.chmod(0o644)
    # Documentation entries share the historical installer list, outside dataset scope.
    for name in (root / "tools/data.lst").read_text().splitlines():
        if name.startswith("doc/") and name not in sources.get("unavailable", []):
            source = safe_file(root / "tools", name)
            target = destination / name
            if not target.resolve().is_relative_to(destination.resolve()):
                raise ValueError("escaping documentation destination")
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, target)
            target.chmod(0o644)
    return len(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--destination", type=Path, required=True)
    args = parser.parse_args()
    root = Path.cwd()
    try:
        count = install(
            root,
            args.destination,
            json.loads((root / "data/PROVENANCE.json").read_text()),
            json.loads((root / "data/install-sources.json").read_text()),
        )
    except (OSError, ValueError, KeyError, tarfile.TarError) as error:
        print("FAILED: dataset installation: " + str(error))
        return 1
    print(f"PASS: installed {count} checksum-verified datasets without network access")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
