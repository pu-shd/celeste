# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_unzip_preserves_original_zlib_grant_and_modified_origin() -> None:
    text = (ROOT / "skychart/u_unzip.pas").read_text()
    assert "SPDX-License-Identifier: GPL-2.0-or-later AND Zlib" in text
    assert "Copyright (C) 1998,1999,2000 by Jacques Nomssi Nzali" in text
    assert "3. This notice may not be removed or altered from any source distribution." in text
    assert "Modified SkyChart adapter" in text
    manifest = json.loads((ROOT / "docs/provenance/small-origins.json").read_text())
    item = next(x for x in manifest["files"] if x["path"] == "skychart/u_unzip.pas")
    original = text.split("// CATOASTRO_ORIGIN_NOTICE_END\n", 1)[1]
    assert hashlib.sha256(original.encode()).hexdigest() == item["historical_sha256"]
    assert (
        item["primary"][0]["sha256"]
        == "0b8361cf9b0502a594a5c7007967e27ddaba7551df2ee9716ca26ecfcd8c6552"
    )
