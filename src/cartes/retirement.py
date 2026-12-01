"""Restore private issue-backed evidence and validate the Cartes retirement ledger."""

from __future__ import annotations

import argparse
import base64
import binascii
import hashlib
import json
import re
from pathlib import Path
from typing import Any
from urllib.parse import urlsplit

from cartes.errors import IntegrityError

MARKER = "<!-- cartes-evidence:v1 -->"
OLD = "https://github.com/pu-shd/cartes"
NEW = "https://github.com/pu-shd/celeste"
PREVIOUS = "https://github.com/pu-shd/navceleste"


def canonical_repository_links(text: str) -> str:
    return re.sub(re.escape(PREVIOUS) + r"(?![\w-])", NEW, text)


def normalize_tracking_text(
    value: str | None,
    *,
    moved_issues: dict[str, str] | None = None,
    comment_ids: dict[str, str] | None = None,
) -> str:
    """Compare original text while allowing only captured GitHub ID rewrites."""
    result = canonical_repository_links(value or "")
    for old, url in (moved_issues or {}).items():
        number = url.rsplit("/", 1)[-1]
        result = re.sub(
            r"pu-shd/(?:celeste|navceleste)#" + re.escape(number) + r"\b", "#" + old, result
        )
        result = re.sub(
            re.escape(canonical_repository_links(url)) + r"(?!\d)", OLD + "/issues/" + old, result
        )
    result = re.sub(
        r"issuecomment-(\d+)",
        lambda m: "issuecomment-" + (comment_ids or {}).get(m[1], m[1]),
        result,
    )
    return re.sub(r"pu-shd/cartes#(\d+)", r"#\1", result)


def verify_transfer(
    original: dict[str, Any],
    current: dict[str, Any],
    original_comments: list[dict[str, Any]],
    current_comments: list[dict[str, Any]],
    *,
    moved_issues: dict[str, str] | None = None,
    moved_comments: dict[str, str] | None = None,
) -> dict[str, str]:
    comment_ids = {
        url.rsplit("#issuecomment-", 1)[-1]: old for old, url in (moved_comments or {}).items()
    }
    comment_ids.update(
        {
            str(after["id"]): str(before["id"])
            for before, after in zip(original_comments, current_comments, strict=False)
        }
    )

    def content(value: str | None) -> str:
        return normalize_tracking_text(value, moved_issues=moved_issues, comment_ids=comment_ids)

    for key in ("title", "state", "created_at"):
        if original[key] != current[key]:
            raise IntegrityError("native transfer changed issue " + key)
    if (
        original["user"]["login"] != current["user"]["login"]
        or content(original.get("body")) != content(current.get("body"))
        or not canonical_repository_links(current["html_url"]).startswith(NEW + "/issues/")
        or len(original_comments) != len(current_comments)
    ):
        raise IntegrityError("native transfer changed issue content or lost comments")
    result = {}
    for before, after in zip(original_comments, current_comments, strict=True):
        if (
            content(before["body"]) != content(after["body"])
            or before["user"]["login"] != after["user"]["login"]
            or before["created_at"] != after["created_at"]
        ):
            raise IntegrityError("native transfer changed a comment")
        result[str(before["id"])] = after["html_url"]
    return result


def encode_evidence(name: str, data: bytes, *, chunk_size: int = 48000) -> list[str]:
    if not name or Path(name).name != name or not 4 <= chunk_size <= 48000:
        raise IntegrityError("invalid evidence filename or chunk size")
    encoded = base64.b64encode(data).decode("ascii")
    parts = [encoded[i : i + chunk_size] for i in range(0, len(encoded), chunk_size)] or [""]
    digest = hashlib.sha256(data).hexdigest()
    return [
        MARKER
        + "\n"
        + json.dumps(
            {"name": name, "sha256": digest, "size": len(data), "part": i, "parts": len(parts)},
            sort_keys=True,
        )
        + "\n```base64\n"
        + part
        + "\n```\n"
        for i, part in enumerate(parts)
    ]


def decode_evidence(comments: list[str], digest: str) -> bytes:
    chunks: dict[int, str] = {}
    expected: dict[str, Any] | None = None
    try:
        for comment in comments:
            if not comment.startswith(MARKER + "\n"):
                continue
            lines = comment.splitlines()
            header = json.loads(lines[1])
            if header.get("sha256") != digest:
                continue
            if len(lines) != 5 or lines[2] != "```base64" or lines[4] != "```":
                raise ValueError("unparsed chunk")
            part = header.pop("part")
            if not isinstance(part, int) or part in chunks:
                raise ValueError("duplicate or invalid part")
            if expected is not None and expected != header:
                raise ValueError("inconsistent headers")
            expected = header
            chunks[part] = lines[3]
        if expected is None or set(chunks) != set(range(expected["parts"])):
            raise ValueError("missing parts")
        data = base64.b64decode("".join(chunks[i] for i in range(expected["parts"])), validate=True)
        if len(data) != expected["size"] or hashlib.sha256(data).hexdigest() != digest:
            raise ValueError("changed evidence")
        return data
    except (ValueError, KeyError, TypeError, binascii.Error) as error:
        raise IntegrityError("incomplete or invalid archived evidence") from error


def rewrite_links(text: str, mapping: dict[str, Any]) -> str:
    def replace(original: str) -> str:
        exact = mapping.get("urls", {}).get(original)
        if exact:
            return str(exact)
        current_namespace = original.startswith(NEW)
        suffix = original[len(NEW if current_namespace else OLD) :]
        parts = urlsplit("https://placeholder" + suffix)
        path = parts.path.strip("/")
        if not path:
            return NEW
        comment = re.fullmatch(r"issuecomment-(\d+)", parts.fragment)
        if comment and comment[1] in mapping.get("comments", {}):
            return str(mapping["comments"][comment[1]])
        if current_namespace:
            return original
        for prefix, kind in (("issues/", "issues"), ("pull/", "pulls"), ("actions/runs/", "runs")):
            if path.startswith(prefix):
                number = path[len(prefix) :].split("/")[0]
                target = mapping.get(kind, {}).get(number)
                if target is None:
                    raise IntegrityError("unmapped retired evidence URL: " + original)
                return str(target)
        for prefix in ("blob/", "tree/", "raw/"):
            if path.startswith(prefix):
                rest = path[len(prefix) :]
                for ref, commit in sorted(
                    mapping.get("refs", {}).items(), key=lambda x: -len(x[0])
                ):
                    if rest == ref or rest.startswith(ref + "/"):
                        tail = rest[len(ref) :]
                        fragment = "#" + parts.fragment if parts.fragment else ""
                        return NEW + "/" + prefix + str(commit) + tail + fragment
                if re.match(r"[0-9a-f]{7,40}(?:/|$)", rest):
                    return NEW + "/" + path + ("#" + parts.fragment if parts.fragment else "")
        if path.startswith("commit/"):
            return NEW + "/" + path + ("#" + parts.fragment if parts.fragment else "")
        exact = mapping.get("urls", {}).get(original)
        if exact:
            return str(exact)
        raise IntegrityError("unmapped retired URL: " + original)

    return re.sub(
        "(?:" + re.escape(OLD) + "|" + re.escape(NEW) + r")[^\s<>\)\]\"\x27`]*",
        lambda m: replace(m[0].rstrip(".,;!")) + m[0][len(m[0].rstrip(".,;!")) :],
        canonical_repository_links(text),
    )


def rewrite_references(text: str, mapping: dict[str, Any], *, legacy_numbers: set[str]) -> str:
    def target(number: str) -> str:
        value = mapping.get("issues", {}).get(number) or mapping.get("pulls", {}).get(number)
        if value is None:
            raise IntegrityError("unmapped legacy reference: " + number)
        return str(value)

    def prose(part: str) -> str:
        def bare(match: re.Match[str]) -> str:
            number = match[1]
            prefix = part[: match.start()]
            if (
                number not in legacy_numbers
                or re.search(r"\[[^\]]*$", prefix)
                or re.search(r"(?:source|fork|(?:Nav)?Celeste)\s+PR\s*$", prefix, re.I)
                or (
                    number in mapping.get("issues", {})
                    and re.search(r"(?:PR|pull request)\s*$", prefix, re.I)
                )
            ):
                return match[0]
            return f"[Cartes #{number}]({target(number)})"

        part = re.sub(r"(?<![\w/])#(\d+)\b", bare, part)
        part = re.sub(r"\[pu-shd/cartes#(\d+)\]", r"[Cartes #\1]", part)
        return re.sub(
            r"pu-shd/cartes#(\d+)",
            lambda m: f"[Cartes #{m[1]}]({target(m[1])})",
            part,
        )

    output = []
    fence: str | None = None
    for line in text.splitlines(keepends=True):
        marker = re.match(r"^\s*(`{3,}|~{3,})", line)
        if marker:
            if fence is None:
                fence = marker[1][0]
            elif marker[1][0] == fence:
                fence = None
            output.append(line)
        elif fence is not None:
            output.append(line)
        else:
            pieces = re.split(r"(`[^`\n]*`)", line)
            output.append("".join(p if p.startswith("`") else prose(p) for p in pieces))
    return rewrite_links("".join(output), mapping)


def historical_references(text: str) -> str:
    """Keep historical PR link edits from issuing new automatic close directives."""
    return re.sub(
        r"\b(?:close[sd]?|fix(?:e[sd])?|resolve[sd]?)([\s*_`:]*)"
        r"(?=(?:pu-shd/cartes#|https://github\.com/pu-shd/cartes/))",
        lambda m: "Historical reference:" + m[1],
        text,
        flags=re.I,
    )


def require_complete(report: dict[str, Any], *, expected_source_id: int) -> None:
    if (
        report.get("source_id") != expected_source_id
        or report.get("source_repository") != "pu-shd/cartes"
        or report.get("target_repository") not in {"pu-shd/celeste", "pu-shd/navceleste"}
        or report.get("open_source_prs") != 0
    ):
        raise IntegrityError("repository retirement identity or PR precondition failed")
    for key in (
        "target_private",
        "target_independent",
        "git_reachable",
        "wiki_preserved",
        "links_verified",
    ):
        if report.get(key) is not True:
            raise IntegrityError("retirement evidence missing: " + key)
    for key in ("source_ci", "packaging_ci"):
        if report.get(key) != "success":
            raise IntegrityError("retirement CI did not pass: " + key)
    for kind in ("issues", "pulls", "runs", "artifacts"):
        expected = report.get("inventories", {}).get(kind)
        actual = report.get("verified", {}).get(kind)
        if (
            not isinstance(expected, list)
            or not isinstance(actual, list)
            or len(set(actual)) != len(actual)
            or set(expected) != set(actual)
        ):
            raise IntegrityError("retirement inventory incomplete: " + kind)


def main() -> None:
    from cartes.runner import SubprocessRunner

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--issue", type=int, required=True)
    parser.add_argument("--sha256", required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    if args.issue < 1 or not re.fullmatch(r"[a-f0-9]{64}", args.sha256):
        parser.error("a positive issue number and full SHA256 are required")
    result = SubprocessRunner().run(
        [
            "gh",
            "api",
            "--paginate",
            "--slurp",
            f"repos/pu-shd/celeste/issues/{args.issue}/comments?per_page=100",
        ]
    )
    comments = [row["body"] for page in json.loads(result.stdout) for row in page]
    data = decode_evidence(comments, args.sha256)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with args.output.open("xb") as stream:
        stream.write(data)
    print(f"PASS: restored {len(data)} bytes with SHA256 {args.sha256}")


if __name__ == "__main__":
    main()
