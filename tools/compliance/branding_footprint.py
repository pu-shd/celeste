# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Bound and report the branding delta from the accepted upstream merge."""

from __future__ import annotations

import argparse
import hashlib
import html
import json
from pathlib import Path
from typing import Any

BASELINE_SHA256 = "32fa60938987c3c186d904bd0e726e0dc91362d6350ec15e0eed703413a36502"


def safe_path(root: Path, name: str) -> Path:
    relative = Path(name)
    if relative.is_absolute() or ".." in relative.parts or str(relative) != name:
        raise ValueError("unsafe branding inventory path")
    path = root / relative
    if path.is_symlink() or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("branding inventory contains an escaping path or symlink")
    return path


def identity(path: Path) -> dict[str, str] | None:
    if not path.exists():
        return None
    if not path.is_file():
        raise ValueError("branding inventory path is not a regular file")
    raw = path.read_bytes()
    digest = hashlib.sha1(
        b"blob " + str(len(raw)).encode() + b"\0" + raw, usedforsecurity=False
    ).hexdigest()
    return {"mode": "100755" if path.stat().st_mode & 0o100 else "100644", "git_blob_sha1": digest}


def compare(
    root: Path,
    baseline: dict[str, Any],
    allowed: dict[str, str],
    *,
    feature_changes: dict[str, Any] | None = None,
) -> dict[str, Any]:
    errors: list[str] = []
    changed: list[str] = []
    features: list[str] = []
    feature_changes = feature_changes or {}
    upstream: list[str] = []
    retired: list[str] = []
    files = baseline.get("files")
    frozen = baseline.get("frozen")
    if not isinstance(files, dict) or not files or not isinstance(frozen, dict) or not frozen:
        raise ValueError("missing or empty branding inventory")
    for name, record in sorted(files.items()):
        current = identity(safe_path(root, name))
        if current is None:
            retired.append(name)
        elif current != record["upstream"]:
            upstream.append(name)
        if current != record["prebrand"]:
            feature = feature_changes.get(name)
            if name in allowed or feature is None:
                changed.append(name)
            if feature is not None:
                features.append(name)
                if (
                    not isinstance(feature, dict)
                    or set(feature) != {"before", "after", "issue", "reason", "evidence"}
                    or feature.get("before") != record["prebrand"]
                    or feature.get("after") != current
                    or record["prebrand"] is None
                    or type(feature.get("issue")) is not int
                    or feature.get("issue") != 117
                    or not isinstance(feature.get("reason"), str)
                    or len(feature.get("reason", "").strip()) < 10
                    or feature.get("evidence") != "docs/provenance/default-star-inputs.md"
                ):
                    errors.append("invalid or changed upstream feature edit: " + name)
            if name not in allowed and feature is None:
                errors.append("unallowlisted upstream branding edit: " + name)
            if name.endswith(".po"):
                errors.append("upstream translation must use an overlay: " + name)
    for name, reason in sorted(allowed.items()):
        safe_path(root, name)
        if name not in files or not isinstance(reason, str) or len(reason.strip()) < 10:
            errors.append("invalid upstream branding allowlist entry: " + name)
        if name not in changed:
            errors.append("stale upstream branding allowlist entry: " + name)
    for name in sorted(feature_changes):
        safe_path(root, name)
        if name not in features:
            errors.append("stale or unknown upstream feature entry: " + name)
    for name, digest in sorted(frozen.items()):
        path = safe_path(root, name)
        if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            errors.append("frozen modification notice evidence changed: " + name)
    return {
        "result": "fail" if errors else "pass",
        "upstream_tag": baseline.get("upstream_tag"),
        "upstream_commit": baseline.get("upstream_commit"),
        "prebrand_fork_commit": baseline.get("prebrand_fork_commit"),
        "rebrand_modified": changed,
        "feature_modified": features,
        "feature_allowlist": feature_changes,
        "upstream_modified": upstream,
        "retired": retired,
        "allowlist": allowed,
        "errors": errors,
    }


def check(root: Path) -> dict[str, Any]:
    raw = (root / "docs/provenance/branding-baseline.json").read_bytes()
    if hashlib.sha256(raw).hexdigest() != BASELINE_SHA256:
        raise ValueError("frozen prebrand inventory changed")
    allowed = json.loads((root / "config/branding-upstream-allowlist.json").read_text())
    if allowed.get("schema_version") != 1 or not isinstance(allowed.get("files"), dict):
        raise ValueError("missing or unparsed branding allowlist")
    feature_path = root / "config/nonbranding-upstream-allowlist.json"
    features = {}
    if feature_path.exists():
        feature_doc = json.loads(feature_path.read_text())
        if (
            set(feature_doc) != {"schema_version", "files"}
            or type(feature_doc.get("schema_version")) is not int
            or feature_doc["schema_version"] != 1
            or not isinstance(feature_doc.get("files"), dict)
            or not feature_doc["files"]
        ):
            raise ValueError("missing or unparsed upstream feature allowlist")
        features = feature_doc["files"]
    return compare(root, json.loads(raw), allowed["files"], feature_changes=features)


def readable_report(result: dict[str, Any]) -> str:
    """Render every changed/retired upstream path without relaxing the JSON gate."""
    lines = [
        "# NavCeleste upstream footprint",
        "",
        "Gate: " + str(result["result"]).upper(),
        "",
        "Upstream: " + str(result.get("upstream_tag")),
        "Commit: " + str(result.get("upstream_commit")),
        "",
        "Rebrand paths require the canonical identity unit and unchanged PO overlays.",
        "Scientific-feature edits keep their exact before/after identities and evidence.",
        "Earlier remediation includes SPDX/dates, dependency replacements and build fixes;",
        "see CHANGES.md and docs/provenance for component-specific history.",
        "This report grants no license rights and creates no allowlist entries.",
        "",
    ]

    def entry(path: str, reason: str) -> None:
        lines.append("<pre>" + html.escape(path + " — " + reason) + "</pre>")

    sections = (
        ("Branding", result.get("rebrand_modified", [])),
        ("Scientific features", result.get("feature_modified", [])),
        ("All modified upstream files", result.get("upstream_modified", [])),
        ("Retired upstream files", result.get("retired", [])),
    )
    for title, paths in sections:
        lines.extend(["## " + title + f" ({len(paths)})", ""])
        for path in paths:
            reasons = []
            if path in result.get("allowlist", {}):
                reasons.append(result["allowlist"][path])
            if path in result.get("feature_allowlist", {}):
                feature = result["feature_allowlist"][path]
                reasons.append(f"#{feature['issue']}: {feature['reason']} ({feature['evidence']})")
            if not reasons:
                reasons.append(
                    "Prebrand retirement/replacement; see CHANGES.md and docs/provenance."
                    if path in result.get("retired", [])
                    else "Prebrand licensing metadata/build/replacement remediation; "
                    "see CHANGES.md and docs/provenance."
                )
            entry(path, " ".join(reasons))
        lines.append("")
    lines.extend(["## Gate errors", ""])
    for error in result.get("errors", []):
        entry("error", error)
    if not result.get("errors"):
        lines.append("none")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    args = parser.parse_args()
    try:
        result = check(args.root)
    except (OSError, ValueError, KeyError, TypeError) as error:
        result = {"result": "fail", "errors": [str(error)]}
    output = args.root / "build/branding-footprint.json"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(result, indent=2) + "\n")
    output.with_suffix(".md").write_text(readable_report(result))
    print(json.dumps(result, indent=2))
    return int(result["result"] != "pass")


if __name__ == "__main__":
    raise SystemExit(main())
