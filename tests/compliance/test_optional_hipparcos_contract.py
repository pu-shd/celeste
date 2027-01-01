# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 NavCeleste contributors
from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_production_original_source_contract_matches_pinned_metadata() -> None:
    doc = json.loads((ROOT / "data/optional/hipparcos.json").read_text())
    source = (ROOT / "skychart/cu_hipparcos.pas").read_text()
    factory = source.split("function ProductionHipparcosSource: THipSourceSpec;", 2)[2].split(
        "\nend;", 1
    )[0]
    for field, key in [
        ("SourceBytes", "bytes"),
        ("SourceRows", "records"),
        ("SelectedRows", "selected_rows"),
        ("MissingPositionRows", "missing_position_rows"),
        ("MissingMagnitudeRows", "missing_vmag_rows"),
        ("SkippedRows", "skipped_rows"),
    ]:
        match = re.search(r"Result\." + field + r" := ([0-9]+);", factory)
        assert match and int(match[1]) == doc[key]
    assert "Result.URL := '" + doc["source_urls"][0] + "';" in factory
    assert "Result.SourceSHA256 := '" + doc["sha256"] + "';" in factory
    assert doc["records"] - doc["skipped_rows"] == doc["selected_rows"] == 117955
    assert doc["missing_vmag_within_missing_position"] is True
    assert doc["distributed_data"] is False and doc["terms"]["accept_before_download"] is True


def test_production_source_falls_back_to_declared_mirrors() -> None:
    """A single unreachable host must not block the optional install.

    CfA answered every hip_main.dat request with a redirect to itself, and the
    installer had no other source, so installs and the release check failed
    while China-VO served the identical pinned file. The installer must try the
    declared mirrors in order and accept only bytes matching the pinned SHA-256.
    """
    doc = json.loads((ROOT / "data/optional/hipparcos.json").read_text())
    factory = (ROOT / "skychart/cu_hipparcos.pas").read_text()
    factory = factory.split("function ProductionHipparcosSource: THipSourceSpec;", 2)[2]
    factory = factory.split("\nend;", 1)[0]
    mirrors = re.findall(r"Result\.Mirrors\[(\d+)\] := '([^']+)';", factory)
    assert [int(index) for index, _ in mirrors] == list(range(len(mirrors)))
    assert f"SetLength(Result.Mirrors, {len(mirrors)});" in factory
    assert [url for _, url in mirrors] == doc["source_urls"][1:]
    assert mirrors and all(url.startswith("https://") for _, url in mirrors)
    assert len(set(doc["source_urls"])) == len(doc["source_urls"])

    install = (ROOT / "skychart/cu_optionalstars.pas").read_text()
    loop = install.split("function DownloadPinnedSource(", 1)[1].split("\nend;", 1)[0]
    assert "for I := -1 to High(Spec.Mirrors) do" in loop
    assert "FileSHA256(Destination) <> Spec.SourceSHA256" in loop
    assert "Used := DownloadPinnedSource(Download, Spec, Scratch + '/hip_main.dat');" in install
    assert "'Downloaded from: ' + Used" in install
    assert "Unsafe original-source mirror URL" in install


def test_only_the_users_cancel_stops_the_original_download() -> None:
    """A failed source must still lead to the next mirror (#118).

    The first cancel fix treated an empty response text as a cancel. But
    the download dialog clears that text when it follows a redirect, so
    CfA's redirect loop looked like a cancel and the install stopped
    instead of trying VizieR. The release candidate's real download caught
    it. Only the dialog's own record of the user's Cancel may stop it.
    """
    root = Path(__file__).resolve().parents[2]
    dialog = (root / "skychart/component/downloaddialog/downloaddialog.pas").read_text(
        encoding="latin1"
    )
    assert "property Cancelled: boolean read FCancelled;" in dialog
    cancel = dialog[dialog.index("procedure TDownloadDialog.BtnCancel(") :]
    assert cancel.index("FCancelled := True;") < cancel.index("end;")
    close = dialog[dialog.index("procedure TDownloadDialog.FormClose(") :]
    assert close.index("if not okButton.Visible then") < close.index("FCancelled := True;")
    assert close.index("FCancelled := True;") < close.index("end;")
    assert dialog.count("FCancelled := True;") == 2
    assert "FCancelled := False;" in dialog

    ui = (root / "skychart/cu_optionalstars_ui.pas").read_text(encoding="utf-8")
    assert "if Dialog.Cancelled then Abort;" in ui
    assert "ResponseText = ''" not in ui
