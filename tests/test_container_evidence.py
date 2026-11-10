from __future__ import annotations

import sys
from pathlib import Path

import pytest

from cartes.runner import SubprocessRunner


@pytest.mark.parametrize("exports_report", [False, True])
def test_container_success_requires_an_exported_report(
    repo_root: Path, tmp_path: Path, exports_report: bool
) -> None:
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    for name in ("test.sh", "lib.sh"):
        (scripts / name).write_bytes((repo_root / "scripts" / name).read_bytes())
    binaries = tmp_path / "bin"
    binaries.mkdir()
    docker = binaries / "docker-compose"
    docker.write_text(
        "#!/usr/bin/env python3\n"
        "import sys\nfrom pathlib import Path\n"
        f"if {exports_report!r} and sys.argv[1] == 'run':\n"
        "    output = Path('build/test-results/junit.xml')\n"
        "    output.parent.mkdir(parents=True, exist_ok=True)\n"
        "    output.write_text('<testsuites/>')\n"
    )
    docker.chmod(0o755)
    stale = tmp_path / "build/test-results/junit.xml"
    stale.parent.mkdir(parents=True)
    stale.write_text("stale report from an earlier run")
    result = SubprocessRunner().run(
        ["/bin/bash", str(scripts / "test.sh"), "--container"],
        env={
            "PATH": f"{binaries}:{Path(sys.executable).parent}:/usr/bin:/bin",
            "CARTES_ENV_FILE": "/dev/null",
        },
        check=False,
    )
    assert (result.returncode == 0) is exports_report
    if not exports_report:
        assert "container test report missing" in result.stderr
