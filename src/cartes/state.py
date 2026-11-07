"""Resumable release state.

prepared -> built -> tested -> signed -> notarized -> verified -> published

Each completed stage records the hashes of the files it produced. Starting a stage checks
that every earlier stage is complete and that its recorded files still hash to the same
values. Completing or re-running a stage discards every later stage, so a changed artifact
always invalidates the results that depended on it. Writes are atomic and an exclusive lock
prevents concurrent operations on the same release.
"""

from __future__ import annotations

import fcntl
import os
from collections.abc import Iterator
from contextlib import contextmanager
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError, StateError
from cartes.fsutil import atomic_write_json, load_json, sha256_file

STAGES = ("prepared", "built", "tested", "signed", "notarized", "verified", "published")


def now() -> str:
    return datetime.now(UTC).strftime("%Y-%m-%dT%H:%M:%SZ")


@dataclass
class ReleaseState:
    path: Path
    doc: dict[str, Any]

    @property
    def version(self) -> str:
        return str(self.doc["version"])

    @property
    def arch(self) -> str:
        return str(self.doc["arch"])

    def completed(self, stage: str) -> bool:
        return stage in self.doc["stages"]

    def stage(self, stage: str) -> dict[str, Any]:
        if stage not in self.doc["stages"]:
            raise StateError(f"stage {stage!r} has not completed for {self.version}")
        result: dict[str, Any] = self.doc["stages"][stage]
        return result

    def output(self, stage: str, key: str) -> Path:
        return Path(self.stage(stage)["outputs"][key]["path"])

    def data(self, stage: str) -> dict[str, Any]:
        result: dict[str, Any] = self.stage(stage)["data"]
        return result

    def begin(self, stage: str) -> None:
        """Validate prerequisites, then discard this stage and all later ones."""
        if stage not in STAGES:
            raise StateError(f"unknown stage {stage!r}")
        index = STAGES.index(stage)
        for earlier in STAGES[:index]:
            if not self.completed(earlier):
                raise StateError(
                    f"cannot run {stage!r}: earlier stage {earlier!r} has not completed"
                )
            self._verify_outputs(earlier)
        dropped = [s for s in STAGES[index:] if self.completed(s)]
        for later in dropped:
            del self.doc["stages"][later]
        self.doc.setdefault("history", []).append(
            {"at": now(), "event": f"begin {stage}", "invalidated": dropped}
        )
        self.save()

    def _verify_outputs(self, stage: str) -> None:
        for key, rec in self.stage(stage)["outputs"].items():
            path = Path(rec["path"])
            if not path.is_file():
                raise IntegrityError(f"{stage} output {key} is missing: {path}")
            actual = sha256_file(path)
            if actual != rec["sha256"]:
                raise IntegrityError(
                    f"{stage} output {key} changed since it was recorded: {path}\n"
                    f"  recorded {rec['sha256']}\n  actual   {actual}"
                )

    def complete(self, stage: str, outputs: dict[str, Path], data: dict[str, Any]) -> None:
        if stage not in STAGES:
            raise StateError(f"unknown stage {stage!r}")
        index = STAGES.index(stage)
        for later in STAGES[index + 1 :]:
            self.doc["stages"].pop(later, None)
        self.doc["stages"][stage] = {
            "completed_at": now(),
            "outputs": {
                k: {"path": str(p), "sha256": sha256_file(p)} for k, p in sorted(outputs.items())
            },
            "data": data,
        }
        self.doc.setdefault("history", []).append({"at": now(), "event": f"complete {stage}"})
        self.save()

    def scratch(self) -> dict[str, Any]:
        """Persistent in-progress data (e.g. notarization submission IDs) for resumption."""
        result: dict[str, Any] = self.doc.setdefault("scratch", {})
        return result

    def save(self) -> None:
        atomic_write_json(self.path, self.doc)


class StateStore:
    def __init__(self, root: Path, version: str, arch: str) -> None:
        self.dir = root / version / arch
        self.version = version
        self.arch = arch

    @contextmanager
    def open(self, *, create: bool = False) -> Iterator[ReleaseState]:
        self.dir.mkdir(parents=True, exist_ok=True, mode=0o700)
        lock_path = self.dir / "state.lock"
        fd = os.open(lock_path, os.O_RDWR | os.O_CREAT, 0o600)
        try:
            try:
                fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except BlockingIOError as exc:
                raise StateError(
                    f"another operation holds the lock for {self.version}/{self.arch}"
                ) from exc
            state_path = self.dir / "state.json"
            if state_path.exists():
                doc = load_json(state_path)
                if doc.get("version") != self.version or doc.get("arch") != self.arch:
                    raise IntegrityError(f"{state_path} belongs to a different release")
            elif create:
                doc = {"version": self.version, "arch": self.arch, "stages": {}, "history": []}
            else:
                raise StateError(
                    f"no release state for {self.version}/{self.arch}; run prepare first"
                )
            state = ReleaseState(state_path, doc)
            yield state
        finally:
            fcntl.flock(fd, fcntl.LOCK_UN)
            os.close(fd)
