from __future__ import annotations

import pytest

from cartes import build
from cartes.errors import IntegrityError


def test_source_snapshot_build_revision_is_nonempty_and_preserves_notices() -> None:
    original = (
        "{ Modified by catoastro contributors, 2026. }\n"
        "// SPDX-License-Identifier: GPL-2.0-or-later\n"
        "// git revision\nconst RevisionStr = '';\n"
    )
    result = build.revision_include(original, "4.3-5054-c72", "a" * 40)
    assert result == original.replace(
        "const RevisionStr = '';", "const RevisionStr = '5054-c72 gaaaaaaaaaaaa';"
    )
    assert build.revision_include(result, "4.3-5054-c72", "a" * 40) == result


@pytest.mark.parametrize(
    "text,version,commit",
    [
        ("const RevisionStr = '';\n", "bad'\n", "a" * 40),
        ("const RevisionStr = '';\n", "4.3-5054-c72", "not-a-commit"),
        ("unit no_revision;\n", "4.3-5054-c72", "a" * 40),
        ("const RevisionStr = '';\nconst RevisionStr = '';\n", "4.3-5054-c72", "a" * 40),
    ],
)
def test_revision_stamp_rejects_ambiguous_or_untrusted_inputs(
    text: str, version: str, commit: str
) -> None:
    with pytest.raises(IntegrityError):
        build.revision_include(text, version, commit)
