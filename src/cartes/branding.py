"""Read the canonical Pascal identity as data; never execute application source."""

from __future__ import annotations

import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path
from types import MappingProxyType
from urllib.parse import urlsplit

from cartes.errors import IntegrityError

REQUIRED = (
    "ProductName",
    "ProductSlug",
    "ProductBundleID",
    "VarObsBundleID",
    "CatGenBundleID",
    "ProductHomeURL",
    "ProductSupportURL",
    "ProductHelpURL",
    "ProductReleasesURL",
    "ProductDataDirectoryName",
    "AboutContributors",
    "AboutAttribution",
    "AboutDisclaimer",
)
TOKEN = re.compile(r"\s*(?:('(?:''|[^'])*')|([A-Za-z_][A-Za-z0-9_]*)|([=+;]))")


@dataclass(frozen=True)
class Identity:
    constants: Mapping[str, str]

    @property
    def name(self) -> str:
        return self.constants["ProductName"]

    @property
    def slug(self) -> str:
        return self.constants["ProductSlug"]

    @property
    def data_directory(self) -> str:
        return self.constants["ProductDataDirectoryName"]

    @property
    def bundle_ids(self) -> tuple[str, str, str]:
        return (
            self.constants["ProductBundleID"],
            self.constants["VarObsBundleID"],
            self.constants["CatGenBundleID"],
        )


def _constants(text: str) -> dict[str, str]:
    section = re.search(r"(?ms)^const\s*\n(.*?)^function\s", text)
    if section is None:
        raise IntegrityError("canonical branding constants are missing")
    remaining = section.group(1).strip()
    tokens: list[tuple[str, str]] = []
    while remaining:
        match = TOKEN.match(remaining)
        if match is None:
            raise IntegrityError("unparsed canonical branding constant")
        quoted, name, symbol = match.groups()
        tokens.append(
            ("string", quoted[1:-1].replace("''", "'"))
            if quoted is not None
            else ("name", name)
            if name is not None
            else ("symbol", symbol)
        )
        remaining = remaining[match.end() :]
    constants: dict[str, str] = {}
    position = 0
    try:
        while position < len(tokens):
            kind, name = tokens[position]
            if kind != "name" or name in constants or tokens[position + 1] != ("symbol", "="):
                raise IntegrityError("duplicate or malformed canonical branding definition")
            position += 2
            value = ""
            while True:
                kind, part = tokens[position]
                if kind == "string":
                    value += part
                elif kind == "name" and part in constants:
                    value += constants[part]
                else:
                    raise IntegrityError(
                        "branding expressions must be literal strings or earlier constants"
                    )
                position += 1
                if tokens[position] == ("symbol", ";"):
                    position += 1
                    break
                if tokens[position] != ("symbol", "+"):
                    raise IntegrityError("unparsed canonical branding expression")
                position += 1
            constants[name] = value
    except IndexError as error:
        raise IntegrityError("incomplete canonical branding expression") from error
    return constants


def load(source_root: Path) -> Identity:
    path = source_root / "skychart/cu_branding.pas"
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 16384:
        raise IntegrityError("missing or unsafe canonical branding unit")
    try:
        constants = _constants(path.read_text(encoding="utf-8"))
    except UnicodeError as error:
        raise IntegrityError("unparsed canonical branding unit") from error
    if any(key not in constants for key in REQUIRED):
        raise IntegrityError("incomplete canonical product identity")
    if any(
        not value or any(ord(character) < 32 for character in value) for value in constants.values()
    ):
        raise IntegrityError("empty or unsafe product identity value")
    for key in ("ProductName", "ProductDataDirectoryName"):
        if re.fullmatch(r"[A-Za-z][A-Za-z0-9 ]{1,63}", constants[key]) is None:
            raise IntegrityError("unsafe product directory or display name")
    if re.fullmatch(r"[a-z][a-z0-9-]{1,39}", constants["ProductSlug"]) is None:
        raise IntegrityError("unsafe product executable name")
    ids = [constants[key] for key in ("ProductBundleID", "VarObsBundleID", "CatGenBundleID")]
    if (
        len(set(ids)) != 3
        or re.fullmatch(r"[a-z][a-z0-9-]*(?:\.[a-z][a-z0-9-]*){2,}", ids[0]) is None
        or ids[1:] != [ids[0] + ".varobs", ids[0] + ".catgen"]
    ):
        raise IntegrityError("invalid product bundle identifiers")
    for key in ("ProductHomeURL", "ProductSupportURL", "ProductHelpURL", "ProductReleasesURL"):
        url = urlsplit(constants[key])
        if (
            url.scheme != "https"
            or not url.hostname
            or url.username is not None
            or url.password is not None
        ):
            raise IntegrityError("unsafe product URL")
    return Identity(MappingProxyType(constants))
