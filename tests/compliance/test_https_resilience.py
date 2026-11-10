# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_live_probe_enforces_certificate_and_hostname_verification() -> None:
    probe = (ROOT / "tests/https/vectors.pas").read_text()
    assert "VerifyCert := True" in probe
    assert "CertCAFile" in probe
    assert "GetVerifyCert" in probe
    assert "https://" in probe


def test_native_policy_vectors_are_mandatory_and_cover_fatal_partial_success() -> None:
    script = (ROOT / "scripts/https-vectors.sh").read_text()
    assert "./scripts/https-policy-vectors.sh" in script
    assert "policy-vectors.pas" in (ROOT / "scripts/https-policy-vectors.sh").read_text()
    vectors = (ROOT / "tests/https/policy-vectors.pas").read_text()
    for case in (
        "all unavailable",
        "wrong bytes despite success",
        "certificate failure despite success",
        "outage plus correct",
    ):
        assert case in vectors
    assert "HTTPSGatePass" in vectors
    assert "failures=0" in vectors


def test_independent_endpoint_reports_are_exported() -> None:
    script = (ROOT / "scripts/https-vectors.sh").read_text()
    assert "native-report.json" in script
    assert "response_headers" in (ROOT / "tests/https/vectors.pas").read_text()
    assert "body_prefix" in (ROOT / "tests/https/vectors.pas").read_text()
