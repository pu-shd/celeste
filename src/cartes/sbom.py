"""SPDX 2.3 candidate inventory from exact locks, provenance and passing link maps."""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path
from typing import Any
from urllib.parse import urlsplit

import jsonschema

from cartes import appbundle, branding, config, icons
from cartes.errors import IntegrityError
from cartes.fsutil import sha256_file
from cartes.linkmap import REQUIRED

SCHEMA_SHA256 = "239208b7ac287b3cf5d9a9af23f9d69863971102a5e1587a27a398b43490b89b"


def _identifier(kind: str, name: str) -> str:
    return "SPDXRef-" + kind + "-" + hashlib.sha256(name.encode()).hexdigest()[:24]


def generate(
    candidate: Path,
    lock: dict[str, Any],
    toolchain: dict[str, Any],
    provenance: dict[str, Any],
    map_report: dict[str, Any],
    licenses: Path,
    *,
    version: str,
    created: str,
    kind: str = "candidate",
    product_identity: branding.Identity | None = None,
    original_distribution: Path | None = None,
) -> dict[str, Any]:
    if kind not in {"candidate", "final"}:
        raise IntegrityError("unsupported SBOM subject kind")
    if config.PRODUCT_VERSION_RE.fullmatch(version) and (
        product_identity is None or product_identity.version != version
    ):
        raise IntegrityError("product SBOM requires the canonical candidate version")
    maps = map_report.get("maps", [])
    if (
        map_report.get("result") != "pass"
        or map_report.get("errors") != []
        or map_report.get("forbidden_files") != []
        or not maps
        or any(
            row.get("result") != "pass"
            or row.get("architecture") != "arm64"
            or row.get("errors") != []
            or row.get("forbidden") != []
            for row in maps
        )
        or any(sum(Path(row["path"]).name == name for row in maps) != 1 for name in REQUIRED)
    ):
        raise IntegrityError("SBOM requires passing complete arm64 link-map evidence")
    evidence = [
        {
            "name": Path(row["path"]).name,
            "sha256": row["sha256"],
            "objects": row["objects"],
            "symbols": row["symbols"],
        }
        for row in maps
    ]
    data = {row["path"]: row for row in provenance["files"]}
    if len(data) != len(provenance["files"]):
        raise IntegrityError("duplicate data provenance in SBOM")
    icon_root = original_distribution or candidate
    owned = icons.provenance(icon_root) if (icon_root / icons.MANIFEST).exists() else {}
    if original_distribution is not None:
        if product_identity is None:
            raise IntegrityError("standalone SBOM requires the canonical product identity")
        data = {
            appbundle.bundle_path(Path(name), product_identity).as_posix(): row
            for name, row in data.items()
        }
        owned = {
            appbundle.bundle_path(Path(name), product_identity).as_posix(): row
            for name, row in owned.items()
        }
    if owned:
        if data.keys() & owned.keys():
            raise IntegrityError("product artwork conflicts with upstream data provenance")
        data.update(owned)
    for name, row in data.items():
        path = candidate / name
        if (
            Path(name).is_absolute()
            or ".." in Path(name).parts
            or not path.is_file()
            or not path.resolve().is_relative_to(candidate.resolve())
            or sha256_file(path) != row["sha256"]
        ):
            raise IntegrityError("SBOM data missing or changed: " + name)
    files = []
    sha1s = []
    for path in sorted(candidate.rglob("*")):
        if path.is_symlink() or not path.is_file():
            continue
        name = path.relative_to(candidate).as_posix()
        raw = path.read_bytes()
        sha1s.append(hashlib.sha1(raw, usedforsecurity=False).hexdigest())
        record = data.get(name)
        choice = (
            record["license"] if record and record.get("review") == "approved" else "NOASSERTION"
        )
        files.append(
            {
                "SPDXID": _identifier("File", name),
                "fileName": "./" + name,
                "checksums": [
                    {"algorithm": "SHA256", "checksumValue": hashlib.sha256(raw).hexdigest()}
                ],
                "licenseConcluded": choice,
                "licenseInfoInFiles": ["NOASSERTION"],
                "copyrightText": owned[name]["copyright"] if name in owned else "NOASSERTION",
                "comment": "Installed data review: " + record.get("review", "pending")
                if record
                else "Candidate file; no per-file licensing conclusion asserted.",
            }
        )
    if not files:
        raise IntegrityError("empty SBOM candidate")
    root_id = "SPDXRef-Candidate"
    packages: list[dict[str, Any]] = [
        {
            "SPDXID": root_id,
            "name": product_identity.name if product_identity else "SkyChart / Cartes du Ciel",
            "versionInfo": version,
            "downloadLocation": "NOASSERTION",
            "filesAnalyzed": True,
            "packageVerificationCode": {
                "packageVerificationCodeValue": hashlib.sha1(
                    "".join(sorted(sha1s)).encode(), usedforsecurity=False
                ).hexdigest()
            },
            "licenseDeclared": "GPL-3.0-or-later",
            "licenseConcluded": "NOASSERTION",
            "copyrightText": "NOASSERTION",
            "hasFiles": [f["SPDXID"] for f in files],
            "comment": kind
            + " build. "
            + (
                "Unresolved source/data rights are not approved. "
                "Symlinks/modes are in candidate-manifest.json. Link-map evidence: "
            )
            + json.dumps(evidence, sort_keys=True),
        }
    ]
    relationships = [
        {
            "spdxElementId": "SPDXRef-DOCUMENT",
            "relationshipType": "DESCRIBES",
            "relatedSpdxElement": root_id,
        }
    ]
    for source in lock["sources"]:
        packages.append(
            {
                "SPDXID": _identifier("Source", source["name"]),
                "name": source["name"],
                "versionInfo": source["commit"],
                "downloadLocation": source["url"],
                "filesAnalyzed": False,
                "licenseDeclared": "NOASSERTION",
                "licenseConcluded": "NOASSERTION",
                "copyrightText": "NOASSERTION",
                "sourceInfo": "Pinned Git source at commit " + source["commit"],
            }
        )
    arch = toolchain["architectures"]["arm64"]
    for name, source in (("fpc", arch["fpc"]["git"]), ("lazarus", arch["lazarus"])):
        packages.append(
            {
                "SPDXID": _identifier("Source", name),
                "name": name,
                "versionInfo": source["commit"],
                "downloadLocation": source["url"],
                "filesAnalyzed": False,
                "licenseDeclared": "NOASSERTION",
                "licenseConcluded": "NOASSERTION",
                "copyrightText": "NOASSERTION",
                "sourceInfo": (
                    "Build tool/component source with mixed original grants; "
                    "see full corresponding source and legal assets."
                ),
            }
        )
    for source in lock["archives"]:
        packages.append(
            {
                "SPDXID": _identifier("Archive", source["name"]),
                "name": source["name"],
                "versionInfo": source["version"],
                "downloadLocation": source["url"],
                "checksums": [{"algorithm": "SHA256", "checksumValue": source["sha256"]}],
                "filesAnalyzed": False,
                "licenseDeclared": source["license"],
                "licenseConcluded": "NOASSERTION",
                "copyrightText": "NOASSERTION",
                "sourceInfo": (
                    "Pinned framework distribution with separate corresponding Git source."
                    if source.get("format") == "sparkle-framework"
                    else "Locked source input; checksum identifies the source input. "
                    "Installed products have separate file hashes."
                ),
            }
        )
    for package in packages[1:]:
        relationships.append(
            {
                "spdxElementId": root_id,
                "relationshipType": "GENERATED_FROM",
                "relatedSpdxElement": package["SPDXID"],
            }
        )
    extracted = []
    expressions = [p["licenseDeclared"] for p in packages] + [f["licenseConcluded"] for f in files]
    references = sorted(
        {
            ref
            for expression in expressions
            for ref in re.findall(r"LicenseRef-[A-Za-z0-9.-]+", expression)
        }
    )
    for reference in references:
        path = licenses / (reference + ".txt")
        if (
            not path.is_file()
            or not path.resolve().is_relative_to(licenses.resolve())
            or not path.read_bytes().strip()
        ):
            raise IntegrityError("missing SBOM license reference text: " + reference)
        extracted.append(
            {"licenseId": reference, "extractedText": path.read_text(), "name": reference}
        )
    identity = hashlib.sha256(
        json.dumps(
            {"packages": packages, "files": files, "created": created}, sort_keys=True
        ).encode()
    ).hexdigest()
    repository = urlsplit(next(s["url"] for s in lock["sources"] if s["name"] == "skychart"))
    if not repository.hostname:
        raise IntegrityError("missing source repository host")
    namespace = "https://" + repository.hostname + repository.path.removesuffix(".git") + "/sbom/"
    return {
        "spdxVersion": "SPDX-2.3",
        "dataLicense": "CC0-1.0",
        "SPDXID": "SPDXRef-DOCUMENT",
        "name": (product_identity.name if product_identity else "SkyChart")
        + " "
        + kind
        + " "
        + version,
        "documentNamespace": namespace + version + "/" + identity,
        "creationInfo": {"created": created, "creators": ["Tool: cartes-release-tooling"]},
        "packages": packages,
        "files": files,
        "relationships": relationships,
        "hasExtractedLicensingInfos": extracted,
    }


def validate(document: dict[str, Any], repo_root: Path) -> None:
    path = repo_root / "config/spdx-2.3.schema.json"
    if sha256_file(path) != SCHEMA_SHA256:
        raise IntegrityError("official SPDX schema changed")
    try:
        jsonschema.Draft7Validator(json.loads(path.read_text())).validate(document)
    except jsonschema.ValidationError as error:
        raise IntegrityError("invalid SPDX 2.3 document: " + error.message) from error
    if document.get("spdxVersion") != "SPDX-2.3" or document.get("dataLicense") != "CC0-1.0":
        raise IntegrityError("invalid SPDX version or metadata license")
    identifiers = [document["SPDXID"]] + [
        row["SPDXID"] for kind in ("packages", "files") for row in document.get(kind, [])
    ]
    if len(identifiers) != len(set(identifiers)):
        raise IntegrityError("duplicate SPDX identifier")
    for row in document.get("relationships", []):
        if row["spdxElementId"] not in identifiers or row["relatedSpdxElement"] not in identifiers:
            raise IntegrityError("dangling SPDX relationship")
    defined = {
        row["licenseId"]
        for row in document.get("hasExtractedLicensingInfos", [])
        if row.get("extractedText", "").strip()
    }
    for kind in ("packages", "files"):
        for row in document.get(kind, []):
            for key in ("licenseDeclared", "licenseConcluded"):
                if not set(re.findall(r"LicenseRef-[A-Za-z0-9.-]+", row.get(key, ""))) <= defined:
                    raise IntegrityError("undefined SPDX license reference")
