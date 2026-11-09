# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Materialize pinned scientific inputs and verify the canonical fitted output."""

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT))


def main() -> None:
    from tools.data_pipeline.planfit_inputs import materialize_fit

    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, default=ROOT)
    args = parser.parse_args()
    root = args.root.resolve(strict=True)
    recipe = root / "data/ephemerides/planfit.json"
    dest = root / "tools/data/jpleph/catoastro-planfit.bin"
    actual = materialize_fit(
        json.loads(recipe.read_text()), recipe.parent, root / "build/planfit-cache", dest
    )
    print(
        f"PASS: canonical fitted ephemeris sha256={actual}; bytes={dest.stat().st_size}", flush=True
    )


if __name__ == "__main__":
    main()
