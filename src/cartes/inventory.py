"""Bundle inventory: file manifest, Mach-O detection, architectures, and linked libraries."""

from __future__ import annotations

import os
import stat
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from cartes.errors import IntegrityError
from cartes.fsutil import atomic_write_json, sha256_file
from cartes.runner import Runner

MACHO_MAGICS = {
    b"\xfe\xed\xfa\xce",
    b"\xce\xfa\xed\xfe",  # 32-bit
    b"\xfe\xed\xfa\xcf",
    b"\xcf\xfa\xed\xfe",  # 64-bit
    b"\xca\xfe\xba\xbe",
    b"\xca\xfe\xba\xbf",  # universal
}
ALLOWED_DEP_PREFIXES = (
    "/usr/lib/",
    "/System/Library/",
    "@rpath/",
    "@loader_path/",
    "@executable_path/",
)


def is_macho(path: Path) -> bool:
    with path.open("rb") as fh:
        head = fh.read(8)
    if head[:4] not in MACHO_MAGICS:
        return False
    if head[:4] in (b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf"):
        # Java class files share 0xcafebabe; universal binaries have a small arch count.
        return 0 < int.from_bytes(head[4:8], "big") < 20
    return True


@dataclass(frozen=True)
class Entry:
    path: str
    kind: str  # file | dir | symlink
    mode: int
    size: int
    sha256: str
    macho: bool
    target: str

    def as_dict(self) -> dict[str, Any]:
        return {
            "path": self.path,
            "kind": self.kind,
            "mode": oct(self.mode),
            "size": self.size,
            "sha256": self.sha256,
            "macho": self.macho,
            "target": self.target,
        }


def scan(root: Path, *, top_level: str | None = None) -> list[Entry]:
    """Walk root; reject special files and symlinks that escape the tree."""
    if not root.is_dir():
        raise IntegrityError(f"bundle root {root} does not exist")
    real_root = root.resolve()
    entries: list[Entry] = []
    for dirpath, dirnames, filenames in os.walk(root):
        if top_level is not None and Path(dirpath) == root:
            dirnames[:] = [name for name in dirnames if name == top_level]
            filenames = [name for name in filenames if name == top_level]
        dirnames.sort()
        for name in sorted(dirnames) + sorted(filenames):
            path = Path(dirpath) / name
            rel = path.relative_to(root).as_posix()
            st = path.lstat()
            if stat.S_ISLNK(st.st_mode):
                target = str(path.readlink())
                resolved = (path.parent / target).resolve()
                if Path(target).is_absolute() or (
                    resolved != real_root and real_root not in resolved.parents
                ):
                    raise IntegrityError(f"symlink escapes bundle: {rel} -> {target}")
                entries.append(Entry(rel, "symlink", 0o777, 0, "", False, target))
            elif stat.S_ISDIR(st.st_mode):
                entries.append(Entry(rel, "dir", stat.S_IMODE(st.st_mode), 0, "", False, ""))
            elif stat.S_ISREG(st.st_mode):
                entries.append(
                    Entry(
                        rel,
                        "file",
                        stat.S_IMODE(st.st_mode),
                        st.st_size,
                        sha256_file(path),
                        is_macho(path),
                        "",
                    )
                )
            else:
                raise IntegrityError(f"special file in bundle: {rel}")
    entries.sort(key=lambda e: e.path)
    return entries


def write_manifest(root: Path, entries: list[Entry], dest: Path, extra: dict[str, Any]) -> str:
    atomic_write_json(dest, {"root": root.name, **extra, "entries": [e.as_dict() for e in entries]})
    return sha256_file(dest)


def compare_trees(
    expected: list[Entry], actual: list[Entry], *, ignore_modes: bool = False
) -> list[str]:
    """Return human-readable differences between two scans."""

    def key(e: Entry) -> tuple[str, int, str, str]:
        return (e.kind, 0 if ignore_modes else e.mode, e.sha256, e.target)

    exp = {e.path: key(e) for e in expected}
    act = {a.path: key(a) for a in actual}
    diffs = [f"missing: {p}" for p in sorted(exp.keys() - act.keys())]
    diffs += [f"unexpected: {p}" for p in sorted(act.keys() - exp.keys())]
    diffs += [f"changed: {p}" for p in sorted(exp.keys() & act.keys()) if exp[p] != act[p]]
    return diffs


def archs(runner: Runner, path: Path) -> list[str]:
    out = runner.run(["/usr/bin/lipo", "-archs", str(path)]).stdout.split()
    return sorted(out)


def linked_libraries(runner: Runner, path: Path) -> list[str]:
    out = runner.run(["/usr/bin/otool", "-L", str(path)]).stdout.splitlines()
    libs = []
    for line in out[1:]:
        line = line.strip()
        if not line or line.endswith(":"):
            continue
        libs.append(line.split(" (compatibility", 1)[0].strip())
    return libs


def dependency_problems(rel: str, libs: list[str], install_name: str | None = None) -> list[str]:
    problems = []
    for lib in libs:
        if install_name and lib == install_name:
            continue
        if not lib.startswith(ALLOWED_DEP_PREFIXES):
            problems.append(f"{rel} links {lib} outside the bundle and system locations")
    return problems
