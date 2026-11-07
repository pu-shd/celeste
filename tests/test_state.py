from __future__ import annotations

from pathlib import Path

import pytest

from cartes.errors import IntegrityError, StateError
from cartes.state import StateStore


def _complete(store: StateStore, stage: str, tmp: Path) -> Path:
    out = tmp / f"{stage}.bin"
    out.write_bytes(stage.encode())
    with store.open(create=True) as st:
        st.begin(stage)
        st.complete(stage, {"artifact": out}, {"stage": stage})
    return out


def test_requires_prepare(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    with pytest.raises(StateError, match="run prepare first"), store.open():
        pass


def test_stages_must_run_in_order(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    _complete(store, "prepared", tmp_path)
    with store.open() as st, pytest.raises(StateError, match="'built' has not completed"):
        st.begin("tested")


def test_changed_artifact_blocks_later_stage(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    _complete(store, "prepared", tmp_path)
    built = _complete(store, "built", tmp_path)
    built.write_bytes(b"tampered")
    with store.open() as st, pytest.raises(IntegrityError, match="changed since"):
        st.begin("tested")
    built.unlink()
    with store.open() as st, pytest.raises(IntegrityError, match="missing"):
        st.begin("tested")


def test_rerun_invalidates_dependent_stages(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    for s in ("prepared", "built", "tested", "signed"):
        _complete(store, s, tmp_path)
    with store.open() as st:
        st.begin("built")
        assert not st.completed("built")
        assert not st.completed("tested")
        assert not st.completed("signed")
        assert st.completed("prepared")
        assert st.doc["history"][-1]["invalidated"] == ["built", "tested", "signed"]


def test_concurrent_operation_rejected(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    _complete(store, "prepared", tmp_path)
    with store.open(), pytest.raises(StateError, match="holds the lock"), store.open():
        pass


def test_state_survives_interruption(tmp_path: Path) -> None:
    store = StateStore(tmp_path / "state", "4.3-5054-c1", "arm64")
    _complete(store, "prepared", tmp_path)
    with pytest.raises(RuntimeError), store.open() as st:
        st.scratch()["notary"] = {"app": {"id": "x", "sha256": "y"}}
        st.save()
        raise RuntimeError("power loss")
    with store.open() as st:
        assert st.scratch()["notary"]["app"]["id"] == "x"
        assert st.completed("prepared")
    assert not list((tmp_path / "state").rglob("*.tmp"))
