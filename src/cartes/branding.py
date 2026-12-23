"""Read the canonical Pascal identity as data; never execute application source."""

from __future__ import annotations

import hashlib
import json
import plistlib
import re
from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path
from types import MappingProxyType
from urllib.parse import urlsplit

from cartes import config
from cartes.errors import IntegrityError
from cartes.fsutil import atomic_write_json

IDENTITY_FILENAME = "PRODUCT-IDENTITY.json"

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
    "VarObsName",
    "CatGenName",
    "MainBundleName",
    "VarObsBundleName",
    "CatGenBundleName",
    "MainExecutable",
    "VarObsExecutable",
    "CatGenExecutable",
    "AboutContributors",
    "AboutAttribution",
    "AboutDisclaimer",
)
TOKEN = re.compile(r"\s*(?:('(?:''|[^'])*')|([A-Za-z_][A-Za-z0-9_]*)|([=+;]))")


@dataclass(frozen=True)
class ApplicationIdentity:
    role: str
    name: str
    bundle_name: str
    executable: str
    bundle_id: str


@dataclass(frozen=True)
class Identity:
    constants: Mapping[str, str]
    source_unit_sha256: str

    @property
    def name(self) -> str:
        return self.constants["ProductName"]

    @property
    def slug(self) -> str:
        return self.constants["ProductSlug"]

    @property
    def version(self) -> str | None:
        return self.constants.get("ProductVersion")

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

    @property
    def applications(self) -> tuple[ApplicationIdentity, ...]:
        keys = (
            ("main", "ProductName", "MainBundleName", "MainExecutable", "ProductBundleID"),
            ("varobs", "VarObsName", "VarObsBundleName", "VarObsExecutable", "VarObsBundleID"),
            ("catgen", "CatGenName", "CatGenBundleName", "CatGenExecutable", "CatGenBundleID"),
        )
        return tuple(
            ApplicationIdentity(
                role,
                self.constants[name],
                self.constants[bundle],
                self.constants[executable],
                self.constants[identifier],
            )
            for role, name, bundle, executable, identifier in keys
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


CONFIG_VERSION_RE = re.compile(r"^\s*cdcver\s*=\s*'([0-9]+\.[0-9]+[a-z]?)'\s*;", re.M)


def config_version(source_root: Path) -> str:
    """Celeste's settings version, cdcver, read as data from skychart/cdc_version.inc."""
    path = source_root / "skychart/cdc_version.inc"
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 4096:
        raise IntegrityError("missing or unsafe settings version unit")
    try:
        found = CONFIG_VERSION_RE.findall(path.read_bytes().decode("utf-8"))
    except UnicodeError as error:
        raise IntegrityError("unparsed settings version unit") from error
    if len(found) != 1:
        raise IntegrityError("the settings version unit must define cdcver exactly once")
    return str(found[0])


def check_config_version(source_root: Path) -> None:
    """The test profiles must carry the source's cdcver. With an older one Celeste treats
    each test run as an upgrade and holds startup on its modal Release Notes window, so
    the native chart checks fail with a 10x10 chart instead of naming the cause."""
    source = config_version(source_root)
    if source != config.PROFILE_CONFIG_VERSION:
        raise IntegrityError(
            f"the source's settings version is {source} but the test profiles use "
            f"{config.PROFILE_CONFIG_VERSION}; update config.PROFILE_CONFIG_VERSION"
        )


def load(source_root: Path) -> Identity:
    path = source_root / "skychart/cu_branding.pas"
    if path.is_symlink() or not path.is_file() or not 0 < path.stat().st_size <= 16384:
        raise IntegrityError("missing or unsafe canonical branding unit")
    try:
        raw = path.read_bytes()
        constants = _constants(raw.decode("utf-8"))
    except UnicodeError as error:
        raise IntegrityError("unparsed canonical branding unit") from error
    return _identity(constants, hashlib.sha256(raw).hexdigest())


def _identity(constants: dict[str, str], source_unit_sha256: str) -> Identity:
    if re.fullmatch(r"[0-9a-f]{64}", source_unit_sha256) is None:
        raise IntegrityError("invalid canonical source identity hash")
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
    version_keys = {
        "ProductVersion",
        "ProductShortVersion",
        "ProductBundleVersion",
        "ProductUpstreamVersion",
    }
    if version_keys & constants.keys():
        if not version_keys <= constants.keys():
            raise IntegrityError("incomplete canonical product version")
        match = config.PRODUCT_VERSION_RE.fullmatch(constants["ProductVersion"])
        if (
            match is None
            or int(match["n"] or "0") > config.MAX_PRODUCT_RC
            or constants["ProductShortVersion"] != match["base"]
            or constants["ProductBundleVersion"]
            != match["base"] + (f"fc{match['n']}" if match["n"] else "")
            or config.VERSION_RE.fullmatch(constants["ProductUpstreamVersion"] + "-c1") is None
        ):
            raise IntegrityError("inconsistent canonical product version")
    identity = Identity(MappingProxyType(constants), source_unit_sha256)
    for app in identity.applications:
        if (
            re.fullmatch(r"[A-Za-z][A-Za-z0-9 ]{1,79}", app.name) is None
            or app.bundle_name != app.name + ".app"
            or re.fullmatch(r"[a-z][a-z0-9-]{1,49}", app.executable) is None
        ):
            raise IntegrityError("unsafe canonical application name or executable")
    if (
        len({app.bundle_name for app in identity.applications}) != 3
        or len({app.executable for app in identity.applications}) != 3
    ):
        raise IntegrityError("duplicate canonical application names")
    return identity


def apply_to_distribution(dist: Path, identity: Identity) -> list[Path]:
    """Rename installed build products and plist identity without executing binaries.

    The upstream compiler/install names are stable build interfaces. Product names
    and IDs come only from the canonical source identity, after compilation.
    """
    if not dist.is_dir() or dist.is_symlink() or any(p.is_symlink() for p in dist.rglob("*")):
        raise IntegrityError("unsafe distribution for product identity transformation")
    if (dist / IDENTITY_FILENAME).exists():
        raise IntegrityError("unexpected preexisting product identity metadata")
    if {path.name for path in dist.glob("*.app")} != {"skychart.app", "varobs.app"}:
        raise IntegrityError("unexpected upstream application bundle set")
    catgen = dist / "catgen"
    if not catgen.is_file():
        raise IntegrityError("compiled catalog generator is missing")
    plans = [
        (original, app.name, app.executable, app.bundle_id, app.bundle_name)
        for original, app in zip(
            ("skychart", "varobs", "catgen"), identity.applications, strict=True
        )
    ]
    documents: dict[str, dict[str, object]] = {}
    for original, name, executable, identifier, bundle_name in plans:
        target = dist / bundle_name
        source = dist / (original + ".app")
        if target.exists() and target != source:
            raise IntegrityError("product application destination already exists")
        if original == "catgen":
            info: dict[str, object] = {
                "CFBundleInfoDictionaryVersion": "6.0",
                "CFBundlePackageType": "APPL",
                "LSMinimumSystemVersion": "11.0",
                "NSHighResolutionCapable": True,
            }
        else:
            plist = source / "Contents/Info.plist"
            if not plist.is_file() or plist.stat().st_size > 1048576:
                raise IntegrityError("missing or unsafe upstream bundle metadata")
            try:
                loaded = plistlib.loads(plist.read_bytes())
            except (ValueError, plistlib.InvalidFileException) as error:
                raise IntegrityError("unparsed upstream bundle metadata") from error
            if not isinstance(loaded, dict) or loaded.get("CFBundleExecutable") != original:
                raise IntegrityError("unexpected upstream executable metadata")
            info = loaded
            if not (source / "Contents/MacOS" / original).is_file():
                raise IntegrityError("upstream application executable is missing")
        info.update(
            {
                "CFBundleName": name,
                "CFBundleDisplayName": name,
                "CFBundleExecutable": executable,
                "CFBundleIdentifier": identifier,
                "CFBundleGetInfoString": name + "; " + identity.constants["AboutAttribution"],
                "NSHumanReadableCopyright": identity.constants.get(
                    "AboutCopyright", identity.constants["AboutContributors"]
                )
                + "; "
                + identity.constants["AboutAttribution"],
                "LSArchitecturePriority": ["arm64"],
            }
        )
        if identity.version is not None:
            info["CFBundleShortVersionString"] = identity.constants["ProductShortVersion"]
            info["CFBundleVersion"] = identity.constants["ProductBundleVersion"]
        info.pop("CFBundleSignature", None)
        documents[original] = info
    outputs = []
    for original, _name, executable, _identifier, bundle_name in plans:
        target = dist / bundle_name
        if original == "catgen":
            (target / "Contents/MacOS").mkdir(parents=True)
            (target / "Contents/Resources").mkdir()
            catgen.rename(target / "Contents/MacOS" / executable)
        else:
            source = dist / (original + ".app")
            if source != target:
                source.rename(target)
            binary = target / "Contents/MacOS" / original
            renamed = binary.with_name(executable)
            if binary != renamed:
                binary.rename(renamed)
        (target / "Contents/Info.plist").write_bytes(plistlib.dumps(documents[original]))
        outputs.append(target)
    atomic_write_json(
        dist / IDENTITY_FILENAME,
        {
            "schema_version": 1,
            "source_unit_sha256": identity.source_unit_sha256,
            "constants": dict(identity.constants),
        },
    )
    validate_distribution(dist, expected=identity)
    return outputs


def read_distribution_identity(dist: Path) -> Identity:
    """Read generated data that is covered by the candidate's file manifest."""
    path = dist / IDENTITY_FILENAME
    if dist.is_symlink() or path.is_symlink() or not path.is_file() or path.stat().st_size > 32768:
        raise IntegrityError("missing or unsafe distribution identity metadata")
    try:
        document = json.loads(path.read_text(encoding="utf-8"))
    except (ValueError, UnicodeError) as error:
        raise IntegrityError("unparsed distribution identity metadata") from error
    if (
        not isinstance(document, dict)
        or set(document) != {"schema_version", "source_unit_sha256", "constants"}
        or type(document["schema_version"]) is not int
        or document["schema_version"] != 1
        or not isinstance(document["source_unit_sha256"], str)
        or not isinstance(document["constants"], dict)
        or not all(
            isinstance(key, str) and isinstance(value, str)
            for key, value in document["constants"].items()
        )
    ):
        raise IntegrityError("invalid distribution identity document")
    return _identity(document["constants"], document["source_unit_sha256"])


def validate_distribution(dist: Path, *, expected: Identity | None = None) -> Identity:
    identity = read_distribution_identity(dist)
    if expected is not None and (
        identity.constants != expected.constants
        or identity.source_unit_sha256 != expected.source_unit_sha256
    ):
        raise IntegrityError("distribution identity differs from canonical preferred source")
    if {path.name for path in dist.glob("*.app")} != {
        app.bundle_name for app in identity.applications
    }:
        raise IntegrityError("product application set differs from canonical identity")
    for app in identity.applications:
        contents = dist / app.bundle_name / "Contents"
        plist = contents / "Info.plist"
        executable = contents / "MacOS" / app.executable
        if (
            plist.is_symlink()
            or not plist.is_file()
            or plist.stat().st_size > 1048576
            or executable.is_symlink()
            or not executable.is_file()
            or executable.stat().st_mode & 0o111 == 0
        ):
            raise IntegrityError("canonical application metadata or executable is missing")
        try:
            info = plistlib.loads(plist.read_bytes())
        except (ValueError, plistlib.InvalidFileException) as error:
            raise IntegrityError("unparsed product application metadata") from error
        if (
            not isinstance(info, dict)
            or info.get("CFBundleName") != app.name
            or info.get("CFBundleDisplayName") != app.name
            or info.get("CFBundleIdentifier") != app.bundle_id
            or info.get("CFBundleExecutable") != app.executable
        ):
            raise IntegrityError("application metadata differs from canonical identity")
        if identity.version is not None and (
            info.get("CFBundleShortVersionString") != identity.constants["ProductShortVersion"]
            or info.get("CFBundleVersion") != identity.constants["ProductBundleVersion"]
        ):
            raise IntegrityError("application version differs from canonical identity")
    return identity


def validate_release_version(identity: Identity, version: str, upstream_version: str) -> None:
    """Bind the candidate name to both the preferred source and original upstream."""
    if identity.version is not None:
        if (
            identity.version != version
            or identity.constants["ProductUpstreamVersion"] != upstream_version
        ):
            raise IntegrityError(
                "candidate version differs from canonical product/upstream identity"
            )
    elif (
        config.VERSION_RE.fullmatch(version) is None
        or config.parse_version(version)[0] != upstream_version
    ):
        raise IntegrityError("product versions require the canonical versioned branding unit")


def release_record(identity: Identity) -> dict[str, object]:
    if identity.version is None:
        raise IntegrityError("product evidence requires canonical version metadata")
    return {
        "name": identity.name,
        "slug": identity.slug,
        "version": identity.version,
        "short_version": identity.constants["ProductShortVersion"],
        "bundle_version": identity.constants["ProductBundleVersion"],
        "upstream_version": identity.constants["ProductUpstreamVersion"],
        "bundle_identifiers": list(identity.bundle_ids),
        "branding_source_sha256": identity.source_unit_sha256,
    }
