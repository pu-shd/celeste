# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import hashlib
import json
from pathlib import Path

from tools.compliance import scan_policy, source_grants

ROOT = Path(__file__).resolve().parents[2]
LIBSQL = {
    "demo/project1.lpr",
    "demo/unit1.pas",
    "libsql.pas",
    "libsqlite.pas",
    "libsqlite3.pas",
    "libsqlversion.inc",
    "lsdatasetbase.pas",
    "lsdatasetquery.pas",
    "pasjansql.pas",
    "passql.pas",
    "passqlite.pas",
    "pasthreadedsqlite.pas",
    "readme.txt",
    "sqlsupport.pas",
    "staticsqlite3.pas",
    "utf8util.pas",
    "vclsql.pas",
}
GROUPS = {
    "skychart/component/libsql/": LIBSQL,
    "skychart/component/multiframe/": {
        "ChildFrame.pas",
        "MultiFrame.pas",
        "childbutton.inc",
        "multiframepackage.pas",
        "readme.txt",
    },
    "skychart/component/uniqueinstance/": {
        "registeruniqueinstance.pas",
        "uniqueinstance.pas",
        "uniqueinstance_package.pas",
        "uniqueinstancebase.pas",
        "uniqueinstanceraw.pas",
    },
    "skychart/component/synapse/": {"jedi.inc", "kylix.inc", "laz_synapse.pas"},
    "skychart/library/wcs/": {"fortwcs.c", "imhfile.c", "webread.c", "worldpos.c"},
    "skychart/": {"pu_about.lfm", "pu_splash.lfm"},
    "varobs/": {"splashunit.lfm"},
}
PATHS = {prefix + name for prefix, names in GROUPS.items() for name in names}


def test_reviewed_component_grants_resolve_exact_preexisting_findings() -> None:
    grants = source_grants.load(ROOT, required=True)
    exceptions = json.loads((ROOT / "config/scancode-known-exceptions.json").read_text())["files"]
    assert len(PATHS) == 37
    assert PATHS <= grants.keys()
    assert PATHS.isdisjoint(exceptions)
    rows = []
    for path in sorted(PATHS):
        content = (ROOT / path).read_bytes()
        record = grants[path]
        assert (
            hashlib.sha256(content.removeprefix(source_grants.MODIFICATION_NOTICE)).hexdigest()
            == (record["original_sha256"])
        )
        assert record["reason"] and record["supporting_evidence"]
        rows.append(
            {
                "type": "file",
                "path": path,
                "sha256": hashlib.sha256(content).hexdigest(),
                "scan_errors": [],
                "detected_license_expression_spdx": record["scan_expression"],
            }
        )
    report = {
        "headers": [{"tool_name": "scancode-toolkit", "tool_version": "32.5.0", "errors": []}],
        "files": rows,
    }
    result = scan_policy.check(ROOT, report, {}, expected=PATHS)
    assert result["result"] == "pass", result
    assert result["exceptions"] == []
    assert {row["path"] for row in result["interpretations"]} == PATHS


def test_package_grants_preserve_separately_licensed_or_unresolved_material() -> None:
    grants = source_grants.load(ROOT, required=True)
    for name in (
        "skychart/component/libsql/ModifiedArtisticLicense.txt",
        "skychart/component/libsql/quickstart tutorial.sxw.license",
        "skychart/component/synapse/tzutil.pas",
        "skychart/library/wcs/nut1981.c",
        "skychart/library/wcs/nut2006.c",
        "skychart/library/wcs/ucacread.c20130208",
    ):
        assert name not in grants
    assert "LicenseRef-scancode-other-copyleft" not in scan_policy.APPROVED
    assert "LicenseRef-scancode-public-domain" not in scan_policy.APPROVED
    assert "MPL-1.1" not in scan_policy.APPROVED


def test_libsql_election_and_component_license_declarations_are_retained() -> None:
    libsql = (ROOT / "skychart/component/libsql/readme.txt").read_text(errors="replace")
    assert "LibSQL is distributed under Modified Artistic Licensing conditions" in libsql
    assert (
        "catoastro distributes its fork of the libsql package" in (ROOT / "NOTICES.txt").read_text()
    )
    multiframe = (ROOT / "skychart/component/multiframe/readme.txt").read_text()
    assert "any later version" in multiframe and "As a special exception" in multiframe
    package = (ROOT / "skychart/component/uniqueinstance/uniqueinstance_package.lpk").read_text()
    assert '<License Value="Modified LGPL"/>' in package
    synapse = (ROOT / "skychart/component/synapse/README.md").read_text()
    assert "Redistribution and use in source and binary forms" in synapse
