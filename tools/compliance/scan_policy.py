# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Fail closed on new unknown/incompatible ScanCode findings in compiled directories."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from typing import Any

from tools.compliance import bgrabitmap_grant, library_grants, license_documents, source_grants
from tools.compliance.interpretations import AUTHORIZED, load_interpretations, notice_digest
from tools.compliance.poly_license import resolve as resolve_poly_license

APPROVED = frozenset(
    {
        "GPL-2.0-or-later",
        "GPL-3.0-or-later",
        "LGPL-2.0-or-later",
        "LGPL-2.1-or-later",
        "LGPL-3.0-or-later",
        bgrabitmap_grant.LICENSE,
        "BSD-2-Clause",
        "Apache-2.0",
        "BSD-3-Clause",
        "MIT",
        "FSFULLRWD",
        "NTP-0",
        "CECILL-2.1",
        "MPL-2.0",
        "CC-BY-4.0",
        "CC-BY-SA-4.0",
        "IJG",
        "Libpng",
        "Zlib",
        "LicenseRef-LGPL-2.0-or-later-with-linking-exception",
        "GPL-3.0-or-later WITH Font-exception-2.0",
    }
)
_SOURCE = {".pas", ".pp", ".lpr", ".inc", ".c", ".h", ".cpp", ".cc", ".cxx"}


class _Expression:
    def __init__(self, text: str, approved: frozenset[str]) -> None:
        self.tokens: list[str] = re.findall(r"[A-Za-z0-9.+:-]+|[()]", text)
        if not self.tokens or "".join(self.tokens) != re.sub(r"\s+", "", text):
            raise ValueError("unparsed SPDX expression")
        self.position = 0
        self.approved = approved

    def take(self) -> str:
        if self.position >= len(self.tokens):
            raise ValueError("truncated SPDX expression")
        token = self.tokens[self.position]
        self.position += 1
        return token

    def peek(self) -> str:
        return self.tokens[self.position] if self.position < len(self.tokens) else ""

    def atom(self) -> bool:
        token = self.take()
        if token == "(":
            value = self.either()
            if self.take() != ")":
                raise ValueError("unclosed SPDX group")
            return value
        if token in {"AND", "OR", "WITH", ")"}:
            raise ValueError("missing SPDX license identifier")
        if self.peek() == "WITH":
            self.take()
            permission = self.take()
            if permission in {"AND", "OR", "WITH", "(", ")"}:
                raise ValueError("missing SPDX exception identifier")
            token += " WITH " + permission
        return token in self.approved

    def both(self) -> bool:
        result = self.atom()
        while self.peek() == "AND":
            self.take()
            right = self.atom()
            result = result and right
        return result

    def either(self) -> bool:
        result = self.both()
        while self.peek() == "OR":
            self.take()
            right = self.both()
            result = result or right
        return result


def compatible(expression: str, approved: frozenset[str] = APPROVED) -> bool:
    try:
        parser = _Expression(expression, approved)
        result = parser.either()
        return result and parser.position == len(parser.tokens)
    except ValueError:
        return False


def check(
    root: Path,
    report: dict[str, Any],
    allowed: dict[str, Any],
    *,
    expected: set[str],
    approved: frozenset[str] = APPROVED,
    baseline: dict[str, Any] | None = None,
    interpretations: dict[str, dict[str, str]] | None = None,
) -> dict[str, Any]:
    errors: list[str] = []
    exceptions: list[str] = []
    findings: list[dict[str, Any]] = []
    interpreted: list[dict[str, str]] = []
    try:
        source_records = source_grants.load(root)
        library_records = library_grants.load(root)
        bgra_records = bgrabitmap_grant.load(root)
        document_records = license_documents.load(root)
    except (OSError, ValueError) as error:
        source_records = {}
        library_records = {}
        bgra_records = {}
        document_records = {}
        errors.append(str(error))
    headers, rows = report.get("headers"), report.get("files")
    if (
        not isinstance(headers, list)
        or not headers
        or any(
            not isinstance(h, dict)
            or h.get("tool_name") != "scancode-toolkit"
            or h.get("tool_version") != "32.5.0"
            or h.get("errors") != []
            for h in headers
        )
    ):
        errors.append("missing, failed or unsupported ScanCode header")
    if not isinstance(rows, list) or not rows:
        errors.append("missing or empty ScanCode file results")
        rows = []
    substantive_sources = 0
    seen: set[str] = set()
    for row in rows:
        if not isinstance(row, dict) or row.get("type") not in {"file", "directory"}:
            errors.append("unparsed ScanCode resource")
            continue
        if row["type"] == "directory":
            continue
        path = row.get("path")
        if (
            not isinstance(path, str)
            or not path
            or Path(path).is_absolute()
            or ".." in Path(path).parts
        ):
            errors.append("unsafe or missing ScanCode path")
            continue
        if path in seen:
            errors.append(f"duplicate ScanCode path: {path}")
        seen.add(path)
        if path not in expected:
            errors.append(f"unexpected ScanCode path: {path}")
            continue
        source = root / path
        if not source.is_file() or not source.resolve().is_relative_to(root.resolve()):
            errors.append(f"source file missing or unsafe: {path}")
            continue
        content = source.read_bytes()
        digest = hashlib.sha256(content).hexdigest()
        if content and source.suffix.lower() in _SOURCE:
            substantive_sources += 1
        explicit_empty = (
            not content
            and type(row.get("size")) is int
            and row["size"] == 0
            and row.get("file_type") == "empty"
            and "sha256" in row
            and row["sha256"] is None
        )
        if row.get("sha256") != digest and not explicit_empty:
            errors.append(f"missing or mismatched scan source hash: {path}")
        if row.get("scan_errors") != []:
            errors.append(f"missing or failed scan result: {path}")
        if "detected_license_expression_spdx" not in row:
            errors.append(f"unparsed license results: {path}")
            continue
        expression = row["detected_license_expression_spdx"]
        if expression is not None and not isinstance(expression, str):
            errors.append(f"unparsed SPDX expression: {path}")
            continue
        if expression:
            try:
                parsed = _Expression(expression, approved)
                parsed.either()
                if parsed.position != len(parsed.tokens):
                    raise ValueError("trailing tokens")
            except ValueError:
                errors.append(f"unparsed SPDX expression cannot be excepted: {path}")
                continue
        # A lack of inline text in binary artwork/documents is handled by REUSE/data
        # provenance. Source code and explicit unknown detections always need evidence.
        needs_review = (
            isinstance(expression, str)
            and bool(expression)
            and not compatible(expression, approved)
        ) or (not expression and bool(content) and source.suffix.lower() in _SOURCE)
        if not needs_review:
            continue
        record = allowed.get(path)
        finding = {"path": path, "sha256": digest, "expression": expression}
        findings.append(finding)
        # A pinned license text's copying permission concerns the document itself.
        # It never grants permission to compile code under an unapproved license.
        document_grant = license_documents.resolve(document_records, path, content, expression)
        if document_grant and source.suffix.lower() not in _SOURCE:
            interpreted.append(document_grant)
            continue
        poly_grant = resolve_poly_license(path, content, expression)
        if poly_grant and compatible(poly_grant["effective_expression"], approved):
            interpreted.append(poly_grant)
            continue
        bgra_grant = bgrabitmap_grant.resolve(bgra_records, path, content, expression)
        if bgra_grant and compatible(bgra_grant["effective_expression"], approved):
            interpreted.append(bgra_grant)
            continue
        library_grant = library_grants.resolve(library_records, path, content, expression)
        if library_grant and compatible(library_grant["effective_expression"], approved):
            interpreted.append(library_grant)
            continue
        explicit_grant = source_grants.resolve(source_records, path, content, expression)
        if explicit_grant and compatible(explicit_grant["effective_expression"], approved):
            interpreted.append(explicit_grant)
            continue
        resolved = (interpretations or {}).get(path)
        if (
            resolved
            and path in AUTHORIZED
            and isinstance(expression, str)
            and expression == resolved.get("scan_expression")
        ):
            try:
                unchanged_notice = notice_digest(content) == resolved.get("notice_sha256")
            except ValueError:
                unchanged_notice = False
            if (
                unchanged_notice
                and resolved.get("choice") == "GPL-2.0-or-later"
                and compatible(resolved.get("effective_expression", ""), approved)
            ):
                interpreted.append(
                    {
                        "path": path,
                        "sha256": digest,
                        "raw_expression": expression,
                        "effective_expression": resolved["effective_expression"],
                        "notice_sha256": resolved["notice_sha256"],
                        "authorization": "O4",
                    }
                )
                continue
        if (
            isinstance(record, dict)
            and record.get("sha256") == digest
            and "expression" in record
            and record["expression"] == expression
            and isinstance(record.get("issue"), str)
            and re.fullmatch(
                r"https://github\.com/pu-shd/(?:cartes|navceleste|catoastro)/issues/[1-9][0-9]*",
                record["issue"],
            )
        ):
            exceptions.append(path)
        else:
            errors.append(f"new or changed unknown/incompatible license: {path}: {expression}")
    for path in sorted(expected - seen):
        errors.append(f"source missing from ScanCode report: {path}")
    if not expected:
        errors.append("compiled-directory input inventory is empty")
    if not substantive_sources:
        errors.append("compiled-directory scan has no nonempty source code")
    if baseline is not None:
        for path, record in allowed.items():
            if path not in baseline:
                errors.append(f"new exception cannot be added: {path}")
            elif any(record.get(k) != baseline[path].get(k) for k in ("sha256", "expression")):
                errors.append(f"baseline ScanCode exception cannot change: {path}")
    for path in sorted(allowed.keys() - set(exceptions)):
        errors.append(f"stale ScanCode exception must be removed: {path}")
    state = "fail" if errors else ("pass-with-known-exceptions" if exceptions else "pass")
    return {
        "result": state,
        "release_approved": state == "pass",
        "files": len(seen),
        "exceptions": sorted(exceptions),
        "findings": findings,
        "interpretations": interpreted,
        "errors": errors,
    }


def source_files(root: Path) -> set[str]:
    return {
        path.relative_to(root).as_posix()
        for directory in (root / "skychart", root / "varobs")
        for path in directory.rglob("*")
        if path.is_file()
    }


def load_allowlist(path: Path) -> frozenset[str]:
    document = json.loads(path.read_text())
    if not isinstance(document, dict) or document.get("schema_version") != 1:
        raise ValueError("missing or unsupported compatible-license policy version")
    licenses = document.get("licenses")
    if (
        not isinstance(licenses, list)
        or not licenses
        or not all(isinstance(item, str) and item in APPROVED for item in licenses)
        or len(set(licenses)) != len(licenses)
    ):
        raise ValueError("invalid or unreviewed compatible-license allowlist")
    return frozenset(licenses)


def load_exceptions(path: Path) -> dict[str, Any]:
    document = json.loads(path.read_text())
    if not isinstance(document, dict) or document.get("schema_version") != 1:
        raise ValueError("missing or unsupported ScanCode exception inventory version")
    files = document.get("files")
    if not isinstance(files, dict):
        raise ValueError("ScanCode exception inventory must be an object")
    for name, record in files.items():
        relative = Path(name)
        if (
            relative.is_absolute()
            or ".." in relative.parts
            or not relative.parts
            or relative.parts[0] not in {"skychart", "varobs"}
            or not isinstance(record, dict)
            or not isinstance(record.get("sha256"), str)
            or not re.fullmatch(r"[0-9a-f]{64}", record["sha256"])
            or "expression" not in record
            or (record["expression"] is not None and not isinstance(record["expression"], str))
            or not isinstance(record.get("issue"), str)
            or not re.fullmatch(
                r"https://github\.com/pu-shd/(?:cartes|navceleste|catoastro)/issues/[1-9][0-9]*",
                record["issue"],
            )
            or not isinstance(record.get("reason"), str)
            or not record["reason"]
        ):
            raise ValueError("invalid ScanCode exception inventory record")
    return files


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--report", type=Path)
    parser.add_argument("--exceptions", type=Path)
    parser.add_argument("--allowlist", type=Path, required=True)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--check-config", action="store_true")
    args = parser.parse_args()
    approved = load_allowlist(args.allowlist)
    allowed = load_exceptions(args.exceptions) if args.exceptions else {}
    if args.check_config:
        print(f"OK: {len(approved)} reviewed compatible-license policy entries")
        return 0
    if not all((args.report, args.exceptions, args.output)):
        parser.error("--report, --exceptions and --output are required for a scan gate")
    source_grants.load(args.root, required=True)
    library_grants.load(args.root, required=True)
    bgrabitmap_grant.load(args.root, required=True)
    report = json.loads(args.report.read_text())
    baseline = load_exceptions(args.baseline) if args.baseline else None
    result = check(
        args.root,
        report,
        allowed,
        expected=source_files(args.root),
        approved=approved,
        baseline=baseline,
        interpretations=load_interpretations(args.root),
    )
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(
        json.dumps(
            {k: v for k, v in result.items() if k not in {"findings", "exceptions"}}, indent=2
        )
    )
    print(f"explicit known ScanCode exceptions: {len(result['exceptions'])}")
    return 1 if result["errors"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
