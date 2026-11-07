"""JSON Schema validation for locks, test reports, and release records."""

from __future__ import annotations

from pathlib import Path
from typing import Any

import jsonschema

from cartes.errors import ConfigError
from cartes.fsutil import load_json

SCHEMAS = {
    "upstream": "upstream.schema.json",
    "toolchain": "toolchain.schema.json",
    "release": "release.schema.json",
    "native-test": "native-test.schema.json",
}


def schema_dir(repo_root: Path) -> Path:
    return repo_root / "config"


def validate(kind: str, document: Any, repo_root: Path, *, label: str) -> None:
    """Validate a document; raise ConfigError naming every violation."""
    if kind not in SCHEMAS:
        raise ConfigError(f"unknown schema {kind!r}")
    schema = load_json(schema_dir(repo_root) / SCHEMAS[kind])
    validator_cls = jsonschema.validators.validator_for(schema)
    validator_cls.check_schema(schema)
    validator = validator_cls(schema)
    errors = sorted(validator.iter_errors(document), key=lambda e: list(e.absolute_path))
    if errors:
        details = "\n".join(
            f"  {'/'.join(str(p) for p in err.absolute_path) or '<root>'}: {err.message}"
            for err in errors
        )
        raise ConfigError(f"{label} does not match {SCHEMAS[kind]}:\n{details}")


def load_validated(kind: str, path: Path, repo_root: Path) -> Any:
    if not path.is_file():
        raise ConfigError(f"missing required file {path}")
    try:
        document = load_json(path)
    except ValueError as exc:
        raise ConfigError(f"{path} is not valid JSON: {exc}") from exc
    validate(kind, document, repo_root, label=str(path))
    return document
