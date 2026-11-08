# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Materialize the committed scientific recipe, without compiling or running fetched code."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from .spk_download import range_loader
from .spk_subset import materialize


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True, type=Path)
    args = parser.parse_args()
    root = args.root.resolve()
    for number in (1, 2):
        name = f"default-de441-{number}"
        recipe = json.loads((root / f"data/ephemerides/{name}.json").read_text())
        output = root / f"tools/data/jpleph/{name}.bsp"
        digest = materialize(
            recipe,
            range_loader(
                recipe["source_url"], recipe["source_size"], root / "build/ephemeris/ranges"
            ),
            output,
        )
        print(f"PASS: verified primary ephemeris {output.name}; SHA-256={digest}", flush=True)


if __name__ == "__main__":
    main()
