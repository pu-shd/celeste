from __future__ import annotations

import hashlib
import io
import json
import tarfile
from pathlib import Path

import pytest

from cartes import xplanet
from cartes.errors import IntegrityError
from cartes.native_images import PREVIEW_NAMES
from tests.test_native_images import bmp
from tests.test_vm import _build, _build_world, _candidate_tar


def candidate(*, evidence: bool) -> bytes:
    output = io.BytesIO()
    with tarfile.open(fileobj=output, mode="w") as target:
        with tarfile.open(fileobj=io.BytesIO(_candidate_tar(native_evidence=False))) as original:
            for member in original:
                target.addfile(member, original.extractfile(member) if member.isfile() else None)
        if evidence:
            rows = []
            for name in sorted(PREVIEW_NAMES):
                raw = b"\x89PNG\r\n\x1a\nfixture" if name.endswith("png") else b"\xff\xd8fixture"
                for filename, data in [(name, raw), (name.replace(".", "-") + ".bmp", bmp())]:
                    member = tarfile.TarInfo("native-tests/" + filename)
                    member.size = len(data)
                    target.addfile(member, io.BytesIO(data))
                rows.append(
                    {
                        "image": name,
                        "width": 128,
                        "height": 128,
                        "colours": 16384,
                        "sha256": hashlib.sha256(raw).hexdigest(),
                    }
                )
            report = json.dumps({"result": "pass", "renders": rows}).encode()
            member = tarfile.TarInfo("native-tests/report.json")
            member.size = len(report)
            target.addfile(member, io.BytesIO(report))
    return output.getvalue()


@pytest.mark.parametrize("evidence", [True, False])
def test_vm_exports_required_native_render_evidence(
    tmp_path: Path, repo_root: Path, monkeypatch: pytest.MonkeyPatch, evidence: bool
) -> None:
    monkeypatch.setattr(xplanet, "source_inputs", lambda _: True)
    monkeypatch.setattr(xplanet, "build_xplanet", lambda *args: Path("/source-built/renderer"))
    world, _, _ = _build_world(tmp_path, candidate_tar=candidate(evidence=evidence))
    if evidence:
        result = _build(world, tmp_path, repo_root)
        assert result.native_render_report == tmp_path / "out/staged/native-tests/report.json"
        assert any("native-tests" in " ".join(a) for a in world.remote if "/usr/bin/tar" in a)
    else:
        with pytest.raises(IntegrityError, match="native render evidence"):
            _build(world, tmp_path, repo_root)
    assert not any(name.startswith("cartes-build-") for name in world.vms)
