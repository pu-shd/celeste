# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import re
from pathlib import Path

import pytest

from tools.testing.upstream_urls import generate

ROOT = Path(__file__).resolve().parents[2]


def test_upstream_search_requests_xml_and_reports_server_status() -> None:
    text = (ROOT / "skychart/pu_search.pas").read_text()
    assert re.search(r"Headers\.add\('Accept: application/xml'\)", text, re.IGNORECASE)
    assert "HTTPRequest.http.ResultCode" in text


def test_vectors_use_actual_application_code_and_all_mirrors() -> None:
    driver = generate(ROOT)
    assert "EncodeURLElement(num)" in driver
    assert driver.count("Check(ActualURL(") == 24
    assert "Celestrak visual TLE endpoint" in driver


def test_generator_fails_on_missing_source(tmp_path: Path) -> None:
    with pytest.raises(FileNotFoundError):
        generate(tmp_path)
