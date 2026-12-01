# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
import shutil
from pathlib import Path

import pytest

from tools.compliance.star_retirement import check


def test_noncommercial_star_payloads_and_full_research_input_are_retired() -> None:
    root = Path(__file__).resolve().parents[2]
    report = check(root)
    assert report["result"] == "pass", report["errors"]
    assert report["retired_files"] == 60
    assert report["retained_connection_files"] == 2
    assert report["required_endpoints"] == 672 and report["replacement_files"] == 107


@pytest.mark.parametrize(
    "mutation",
    ["resurrection", "retirement_manifest", "frozen_oracle", "connection", "installer", "input"],
)
def test_star_retirement_and_replacement_checks_fail_closed(tmp_path: Path, mutation: str) -> None:
    original = Path(__file__).resolve().parents[2]
    for folder in (
        "data/stars",
        "data/sources",
        "docs/provenance",
        "tools/data/constellation",
        "tests/constellations",
    ):
        (tmp_path / folder).mkdir(parents=True, exist_ok=True)
    files = [
        "data/PROVENANCE.json",
        "data/known-pending.json",
        "docs/provenance/rights-review-ledger.json",
        "data/sources/gaia-dr3-g8.csv",
        "tools/cat.lst",
        "tools/data.lst",
        "tools/data/constellation/IAU_ConstL.cln",
        "tools/data/constellation/DefaultConstL.cln",
        "tests/constellations/retirement.json",
    ]
    files += [
        str(path.relative_to(original))
        for path in (original / "data/stars").iterdir()
        if path.is_file()
    ]
    for name in files:
        shutil.copyfile(original / name, tmp_path / name)
    assert check(tmp_path)["result"] == "pass"
    if mutation == "resurrection":
        path = tmp_path / "tools/cat/xhip/star.hdr"
        path.parent.mkdir(parents=True)
        path.write_bytes(b"owned synthetic forbidden-path fixture")
    elif mutation == "retirement_manifest":
        (tmp_path / "data/stars/retired-inputs.json").write_text("{}")
    elif mutation == "frozen_oracle":
        (tmp_path / "tests/constellations/retirement.json").write_text("{}")
    elif mutation == "connection":
        (tmp_path / "tools/data/constellation/IAU_ConstL.cln").write_text("changed")
    elif mutation == "installer":
        with (tmp_path / "tools/cat.lst").open("a") as stream:
            stream.write("cat/xhip/star.hdr\n")
    else:
        (tmp_path / "data/sources/gaia-dr3-g8.csv").write_text("changed")
    result = check(tmp_path)
    assert result["result"] == "fail" and result["errors"]
