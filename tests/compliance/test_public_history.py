# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 Celeste contributors
import subprocess
from pathlib import Path

from tools.compliance.public_history import history_conflicts


def test_retired_history_is_rejected_even_after_a_path_is_deleted(tmp_path: Path) -> None:
    def git(*args: str) -> str:
        return subprocess.check_output(
            [
                "git",
                "-c",
                "user.name=Test Author",
                "-c",
                "user.email=author@example.test",
                "-c",
                "commit.gpgSign=false",
                "-c",
                "core.hooksPath=/dev/null",
                *args,
            ],
            cwd=tmp_path,
            text=True,
        ).strip()

    git("init", "-q")
    git("commit", "--allow-empty", "-qm", "Published root")
    (tmp_path / "retired.txt").write_text("historical fixture\n")
    git("add", "retired.txt")
    blob = git("rev-parse", ":retired.txt")
    assert history_conflicts(tmp_path, {"retired.txt"}, {blob}) == []
    git("commit", "-qm", "Historical copy")
    git("mv", "retired.txt", "renamed.txt")
    git("commit", "-qm", "Renamed copy")
    git("rm", "-q", "renamed.txt")
    git("commit", "-qm", "Remove the copy")
    assert history_conflicts(tmp_path, {"retired.txt"}, {blob}) == [
        "retired path: retired.txt",
        f"retired Git blob: {blob}",
    ]
