# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2026 catoastro contributors
"""Bound and report the branding delta from the accepted upstream merge."""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import re
from pathlib import Path
from typing import Any

BASELINE_SHA256 = "32fa60938987c3c186d904bd0e726e0dc91362d6350ec15e0eed703413a36502"
MERGE_TAG = re.compile(r"upstream/(\d+)\.(\d+)-(\d+)")
MERGE_ENTRY = {"before", "after", "upstream_before", "upstream_after"}
LCL_ZH_ALIAS = "tools/data/language/lclstrconsts.zh_CN.po"
LCL_ZH_VERIFIED = "tools/data/language/lclstrconsts.zh-cn.po"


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


def is_identity(value: Any) -> bool:
    return (
        isinstance(value, dict)
        and set(value) == {"mode", "git_blob_sha1"}
        and value["mode"] in {"100644", "100755"}
        and isinstance(value["git_blob_sha1"], str)
        and re.fullmatch(r"[0-9a-f]{40}", value["git_blob_sha1"]) is not None
    )


def validate_merges(
    root: Path, files: dict[str, Any], merges: list[dict[str, Any]], errors: list[str]
) -> None:
    """Reject malformed, unordered or unevidenced upstream merge records."""
    previous: tuple[int, ...] = ()
    for record in merges:
        tag = record.get("tag") if isinstance(record, dict) else None
        match = MERGE_TAG.fullmatch(tag) if isinstance(tag, str) else None
        if (
            match is None
            or set(record) != {"tag", "commit", "issues", "evidence", "files"}
            or not isinstance(record["commit"], str)
            or re.fullmatch(r"[0-9a-f]{40}", record["commit"]) is None
            or not isinstance(record["issues"], list)
            or not record["issues"]
            or any(type(issue) is not int or issue <= 0 for issue in record["issues"])
            or not isinstance(record["evidence"], str)
            or not isinstance(record["files"], dict)
            or not record["files"]
        ):
            errors.append("invalid upstream merge record: " + str(tag))
            continue
        tag = str(record["tag"])
        version = tuple(int(part) for part in match.groups())
        if version <= previous:
            errors.append("upstream merge records are not in increasing tag order: " + tag)
        previous = version
        try:
            evidence = safe_path(root, record["evidence"]).is_file()
        except ValueError:
            evidence = False
        if not evidence:
            errors.append("missing upstream merge evidence: " + tag)
        for name, entry in sorted(record["files"].items()):
            if (
                name not in files
                or not isinstance(entry, dict)
                or set(entry) != MERGE_ENTRY
                or not all(is_identity(entry[key]) for key in MERGE_ENTRY)
                or entry["before"] == entry["after"]
                or entry["upstream_before"] == entry["upstream_after"]
            ):
                errors.append(f"invalid upstream merge entry: {tag} {name}")


def edit_entries(value: Any) -> list[Any]:
    """A path's reviewed fork edits: one entry, or a list of them, one after
    each upstream merge they follow."""
    return value if isinstance(value, list) else [value]


def validate_fork_edits(
    root: Path,
    files: dict[str, Any],
    tags: list[str],
    edits: dict[str, Any],
    errors: list[str],
) -> None:
    for name, value in sorted(edits.items()):
        entries = edit_entries(value)
        after_tags = [str(entry.get("after_tag")) for entry in entries if isinstance(entry, dict)]
        # At most one edit after each merge, listed in merge order.
        order = [tags.index(tag) for tag in after_tags if tag in tags]
        if (
            not entries
            or len(after_tags) != len(entries)
            or len(order) != len(after_tags)
            or order != sorted(set(order))
        ):
            errors.append("invalid reviewed fork edit: " + name)
            continue
        for entry in entries:
            validate_fork_edit(root, files, tags, name, entry, errors)


def validate_fork_edit(
    root: Path,
    files: dict[str, Any],
    tags: list[str],
    name: str,
    entry: Any,
    errors: list[str],
) -> None:
    if (
        name not in files
        or not isinstance(entry, dict)
        or set(entry) != {"after_tag", "issue", "evidence", "before", "after"}
        or not isinstance(entry["after_tag"], str)
        or entry["after_tag"] not in tags
        or type(entry["issue"]) is not int
        or entry["issue"] <= 0
        or not isinstance(entry["evidence"], str)
        or not is_identity(entry["before"])
        or (entry["after"] is not None and not is_identity(entry["after"]))
        or entry["before"] == entry["after"]
    ):
        errors.append("invalid reviewed fork edit: " + name)
        return
    if (
        name.endswith(".po")
        and entry["after"] is not None
        and (name != LCL_ZH_ALIAS or entry["after"] != identity(safe_path(root, LCL_ZH_VERIFIED)))
    ):
        errors.append("upstream translation must use an overlay: " + name)
    try:
        evidence = safe_path(root, entry["evidence"]).is_file()
    except ValueError:
        evidence = False
    if not evidence:
        errors.append("missing reviewed fork edit evidence: " + name)


def compare(
    root: Path,
    baseline: dict[str, Any],
    allowed: dict[str, str],
    *,
    feature_changes: dict[str, Any] | None = None,
    upstream_merges: list[dict[str, Any]] | None = None,
    fork_edits: dict[str, Any] | None = None,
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
    merges = upstream_merges or []
    edits = fork_edits or {}
    merge_errors: list[str] = []
    validate_merges(root, files, merges, merge_errors)
    if not merge_errors:
        validate_fork_edits(root, files, [merge["tag"] for merge in merges], edits, merge_errors)
    errors.extend(merge_errors)
    merged: list[str] = []
    for name, record in sorted(files.items()):
        current = identity(safe_path(root, name))
        latest_upstream = record["upstream"]
        chain: list[tuple[str, dict[str, Any]]] = []
        fork_edit = edit_entries(edits[name]) if name in edits else []
        merged_path = False
        for merge in [] if merge_errors else merges:
            if name in merge["files"]:
                entry = merge["files"][name]
                if entry["upstream_before"] != latest_upstream:
                    errors.append(f"upstream merge does not continue upstream history: {name}")
                latest_upstream = entry["upstream_after"]
                chain.append((f"upstream merge {merge['tag']}", entry))
                merged_path = True
            for edit in fork_edit:
                if edit["after_tag"] == merge["tag"]:
                    chain.append((f"reviewed fork edit #{edit['issue']}", edit))
        if current is None:
            retired.append(name)
        elif current != latest_upstream:
            upstream.append(name)
        if merged_path:
            merged.append(name)
        # Rewind exact reviewed edits before applying the original branding checks.
        for description, entry in reversed(chain):
            if current != entry["after"]:
                errors.append(f"unreviewed edit after {description}: {name}")
            current = entry["before"]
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
        "upstream_tag": merges[-1].get("tag")
        if merges and isinstance(merges[-1], dict)
        else baseline.get("upstream_tag"),
        "upstream_commit": merges[-1].get("commit")
        if merges and isinstance(merges[-1], dict)
        else baseline.get("upstream_commit"),
        "baseline_upstream_tag": baseline.get("upstream_tag"),
        "prebrand_fork_commit": baseline.get("prebrand_fork_commit"),
        "rebrand_modified": changed,
        "feature_modified": features,
        "feature_allowlist": feature_changes,
        "fork_edits": edits if not merge_errors else {},
        "upstream_modified": upstream,
        "merge_modified": merged,
        "merge_paths": {
            str(merge.get("tag")): sorted(merge["files"])
            for merge in merges
            if isinstance(merge, dict) and isinstance(merge.get("files"), dict)
        },
        "upstream_merges": [
            {key: merge.get(key) for key in ("tag", "commit", "issues", "evidence")}
            for merge in merges
            if isinstance(merge, dict)
        ],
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
    merge_path = root / "config/upstream-merges.json"
    merges: list[dict[str, Any]] = []
    edits: dict[str, Any] = {}
    if merge_path.exists():
        merge_doc = json.loads(merge_path.read_text())
        if (
            not isinstance(merge_doc, dict)
            or set(merge_doc) - {"schema_version", "merges", "fork_edits"}
            or type(merge_doc.get("schema_version")) is not int
            or merge_doc["schema_version"] != 1
            or not isinstance(merge_doc.get("merges"), list)
            or not merge_doc["merges"]
            or not isinstance(merge_doc.get("fork_edits", {}), dict)
        ):
            raise ValueError("missing or unparsed upstream merge records")
        merges = merge_doc["merges"]
        edits = merge_doc.get("fork_edits", {})
    return compare(
        root,
        json.loads(raw),
        allowed["files"],
        feature_changes=features,
        upstream_merges=merges,
        fork_edits=edits,
    )


def readable_report(result: dict[str, Any]) -> str:
    """Render every changed/retired upstream path without relaxing the JSON gate."""
    lines = [
        "# Celeste upstream footprint",
        "",
        "Gate: " + str(result["result"]).upper(),
        "",
        "Upstream: " + str(result.get("upstream_tag")),
        "Commit: " + str(result.get("upstream_commit")),
        "Frozen prebrand baseline: " + str(result.get("baseline_upstream_tag")),
        "",
        "Rebrand paths require the canonical identity unit and unchanged PO overlays.",
        "Scientific-feature edits keep their exact before/after identities and evidence.",
        "Upstream merges keep exact fork and upstream before/after identities and evidence.",
        "Earlier remediation includes SPDX/dates, dependency replacements and build fixes;",
        "see CHANGES.md and docs/provenance for component-specific history.",
        "This report grants no license rights and creates no allowlist entries.",
        "",
    ]

    def entry(path: str, reason: str) -> None:
        lines.append("<pre>" + html.escape(path + " — " + reason) + "</pre>")

    merge_paths = result.get("merge_paths", {})
    fork_edits = result.get("fork_edits", {})
    sections = (
        ("Branding", result.get("rebrand_modified", [])),
        ("Scientific features", result.get("feature_modified", [])),
        ("Upstream merges", result.get("merge_modified", [])),
        ("Reviewed fork edits", sorted(fork_edits)),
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
            if path in fork_edits:
                for edit in edit_entries(fork_edits[path]):
                    reasons.append(
                        f"#{edit['issue']} after {edit['after_tag']} ({edit['evidence']})"
                    )
            for merge in result.get("upstream_merges", []):
                if path in result.get("merge_modified", []) and path in merge_paths.get(
                    str(merge.get("tag")), set()
                ):
                    issues = ", ".join("#" + str(issue) for issue in merge.get("issues") or [])
                    reasons.append(f"Merged {merge['tag']} ({issues}; {merge['evidence']})")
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
