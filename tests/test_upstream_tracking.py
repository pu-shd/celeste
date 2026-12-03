from __future__ import annotations

import copy
import json
from pathlib import Path

import pytest

from cartes import tracking
from cartes.errors import CartesError, CommandError
from tests.fakes import FakeRunner

DATA = Path(__file__).parent / "data/upstream"


def test_packaging_pins_the_reviewed_4_3_5065_fork_merge(
    repo_root: Path,
) -> None:
    from cartes import locks

    lock = locks.load_upstream(repo_root)
    assert lock.source("skychart").commit == "c0bace57fa0d932be482b8a82c7c1bb27e3760ab"
    assert lock.raw["based_on"]["commit"] == "9679815d1063e55902353d682d431e5cdd36376c"
    assert lock.upstream_version == "4.3-5065"


def replay() -> tuple[dict[str, object], FakeRunner]:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    runner = FakeRunner().on("git", out="")
    runner.on(
        "ls-remote",
        out=(
            delta["base_commit"]
            + "\trefs/tags/4.3-5054\n"
            + delta["commit"]
            + "\trefs/tags/4.3-5056\n"
        ),
    )
    runner.on("rev-parse", "--verify", "refs/tags/base^{commit}", out=delta["base_commit"])
    runner.on("rev-parse", "--verify", "refs/tags/incoming^{commit}", out=delta["commit"])
    runner.on(
        "log", out="".join(c["commit"] + "\0" + c["message"] + "\0" for c in delta["commits"])
    )
    runner.on(
        "diff",
        out="".join(
            f["added"] + "\t" + f["removed"] + "\t" + f["path"] + "\0" for f in delta["files"]
        ),
    )
    runner.on("gh", "api", out="[[]]")
    runner.on("gh", "issue", "create", out="https://github.com/pu-shd/celeste/issues/124")
    return {
        "url": tracking.UPSTREAM,
        "ref": "refs/tags/4.3-5054",
        "commit": delta["base_commit"],
    }, runner


def test_detector_offline_fixture_through_issue_boundary(repo_root: Path) -> None:
    base, runner = replay()

    def create(args: list[str]) -> tuple[int, str, str]:
        body = Path(args[args.index("--body-file") + 1]).read_text()
        assert body == (DATA / "5054-5056.md").read_text()
        return 0, "https://github.com/pu-shd/celeste/issues/124", ""

    runner.on("gh", "issue", "create", fn=create)
    report = tracking.detect(runner, repo_root, base, "pu-shd/celeste")
    assert report["update"] is True and len(report["notices"]) == 1
    assert report["notices"][0]["issue"]["created"] is True
    assert not runner.called("checkout") and not runner.called("merge")
    assert not runner.called("pr") and not runner.called("push")


def test_no_new_tag_calls_no_issue_api(repo_root: Path) -> None:
    base, runner = replay()
    runner.on("ls-remote", out=str(base["commit"]) + "\t" + str(base["ref"]) + "\n")
    assert tracking.detect(runner, repo_root, base, "pu-shd/celeste")["update"] is False
    assert not runner.called("gh") and not runner.called("fetch")


def test_new_tag_on_same_commit_still_gets_a_notice(repo_root: Path) -> None:
    base, runner = replay()
    commit = str(base["commit"])
    runner.on(
        "ls-remote", out=(commit + "\trefs/tags/4.3-5054\n" + commit + "\trefs/tags/4.3-5056\n")
    )
    runner.on("rev-parse", "--verify", "refs/tags/incoming^{commit}", out=commit)
    runner.on("log", out="")
    runner.on("diff", out="")
    report = tracking.detect(runner, repo_root, base, "pu-shd/celeste")
    assert report["notices"][0]["issue"]["created"]
    body = tracking.issue_body(report["notices"][0], tracking.load_rules(repo_root))
    assert "No commits after current base." in body and "No changed files." in body


def test_retargeted_reported_tag_fails_instead_of_erasing_evidence(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    existing = {
        "number": 123,
        "body": "<!-- fork-upstream:4.3-5056:" + "a" * 40 + " -->",
        "html_url": "https://github.com/pu-shd/celeste/issues/123",
    }
    runner = FakeRunner().on("gh", "api", out=json.dumps([[existing]]))
    with pytest.raises(CartesError, match="moved"):
        tracking.upsert(runner, "pu-shd/celeste", delta, tracking.load_rules(repo_root))
    assert not runner.called("issue", "edit") and not runner.called("issue", "create")


@pytest.mark.parametrize("failure", ["tag moved", "not ancestor", "invalid log", "invalid stat"])
def test_delta_failures_never_open_an_issue(repo_root: Path, failure: str) -> None:
    base, runner = replay()
    if failure == "tag moved":
        runner.on("rev-parse", "--verify", "refs/tags/incoming^{commit}", out="a" * 40)
    elif failure == "not ancestor":
        runner.on("merge-base", rc=1, err="not an ancestor")
    elif failure == "invalid log":
        runner.on("log", out="unparsed")
    else:
        runner.on("diff", out="not a numstat\0")
    with pytest.raises(CartesError):
        tracking.detect(runner, repo_root, base, "pu-shd/celeste")
    assert not runner.called("gh")


def test_cli_api_failure_is_a_visible_nonzero_exit(
    repo_root: Path, monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str]
) -> None:
    from dataclasses import replace

    from cartes import cli, locks

    base, runner = replay()
    lock = locks.load_upstream(repo_root)
    raw = copy.deepcopy(lock.raw)
    raw["based_on"] = base
    monkeypatch.setattr(locks, "load_upstream", lambda _: replace(lock, raw=raw))
    monkeypatch.setattr(cli, "SubprocessRunner", lambda: runner)
    monkeypatch.setenv("CARTES_GITHUB_REPO", "pu-shd/celeste")
    runner.on("gh", "api", rc=1, err="API unavailable")
    assert cli.main(["upstream-check", "--open-issue"]) == 1
    output = capsys.readouterr()
    assert "FAILED:" in output.err and "OK:" not in output.err


def test_rebrand_rules_match_exactly_the_17_reviewed_paths(repo_root: Path) -> None:
    rules = tracking.load_rules(repo_root)
    paths = json.loads((repo_root / "tests/data/upstream/rebrand-paths.json").read_text())
    assert len(paths) == 17
    assert tracking.flags([{"path": path} for path in paths], rules)["rebrand"] == sorted(paths)
    assert tracking.flags([{"path": paths[0] + ".unrelated"}], rules)["rebrand"] == []


def test_recorded_delta_golden(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    rules = tracking.load_rules(repo_root)
    assert tracking.flags(delta["files"], rules) == {
        "replaced": [],
        "data": [],
        "security": ["skychart/pu_search.pas", "skychart/u_constant.pas"],
        "rebrand": ["skychart/u_constant.pas"],
    }
    assert tracking.issue_body(delta, rules) == (DATA / "5054-5056.md").read_text()


@pytest.mark.parametrize(
    "category,path",
    [
        ("replaced", "component/ipro/iphtml.pas"),
        ("replaced", "component/vo/xmlparser.pas"),
        ("replaced", "component/mrecsort.pas"),
        ("replaced", "component/enhedits.pas"),
        ("replaced", "skychart/upsi_checklst.pas"),
        ("replaced", "library/getdss/getdss.c"),
        ("replaced", "library/plan404/plan404.c"),
        ("replaced", "library/sofa/epv00.c"),
        ("replaced", "varobs/GRAPPAVar.pas"),
        ("replaced", "library/wcs/poly.c"),
        ("replaced", "data/stars/xhip/catalog.dat"),
        ("replaced", "data/stars/hipparcos/catalog.dat"),
        ("replaced", "data/stars/tycho/catalog.dat"),
        ("data", "data/textures/mars.jpg"),
        ("data", "data/milkyway/contour.dat"),
        ("data", "data/constellation/figures.dat"),
        ("data", "cat/stars/catalog.dat"),
        ("data", "sample/chart.cdc"),
        ("security", "library/synapse/ssl_openssl.pas"),
        ("security", "component/vo/cu_vodata.pas"),
        ("security", "skychart/cu_catalog.pas"),
    ],
)
def test_rule_coverage(repo_root: Path, category: str, path: str) -> None:
    assert path in tracking.flags([{"path": path}], tracking.load_rules(repo_root))[category]


def test_escape_all_untrusted_text(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    delta["commits"][0]["message"] = "</pre><script> @owner ![x](url) `code` &\n# title"
    delta["files"][0]["path"] = "<img>\n@owner|[link](url)"
    body = tracking.issue_body(delta, tracking.load_rules(repo_root))
    assert "<script>" not in body and "@owner" not in body
    assert "&lt;/pre&gt;" in body and "&#64;owner" in body and "&amp;" in body


def test_every_new_tag_and_no_new_tag() -> None:
    base = {"ref": "refs/tags/4.3-5054", "commit": "a" * 40}
    runner = FakeRunner().on(
        "git",
        "ls-remote",
        out=(
            "a" * 40
            + "\trefs/tags/4.3-5054\n"
            + "b" * 40
            + "\trefs/tags/4.3-5056\n"
            + "c" * 40
            + "\trefs/tags/4.3-5057\n"
        ),
    )
    assert [tag for tag, _ in tracking.new_tags(runner, base)] == ["4.3-5056", "4.3-5057"]
    base = {"ref": "refs/tags/4.3-5057", "commit": "c" * 40}
    assert tracking.new_tags(runner, base) == []


@pytest.mark.parametrize("existing", [True, False])
def test_upsert_updates_including_closed_issues(repo_root: Path, existing: bool) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    pages = (
        [
            [
                {
                    "number": 123,
                    "body": "<!-- fork-upstream:4.3-5056:old -->",
                    "html_url": "https://github.com/pu-shd/celeste/issues/123",
                }
            ]
        ]
        if existing
        else [[]]
    )
    runner = FakeRunner().on("gh", "api", out=json.dumps(pages))
    runner.on("gh", "issue", "create", out="https://github.com/pu-shd/celeste/issues/124\n")
    runner.on("gh", "issue", "edit", out="updated")
    result = tracking.upsert(runner, "pu-shd/celeste", delta, tracking.load_rules(repo_root))
    assert result["created"] is not existing
    assert bool(runner.called("issue", "edit")) is existing
    assert bool(runner.called("issue", "create")) is not existing
    assert not runner.called("pr") and not runner.called("push")


def test_api_failure_and_unparsed_responses_are_errors(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    rules = tracking.load_rules(repo_root)
    runner = FakeRunner().on("gh", "api", rc=1, err="API unavailable")
    with pytest.raises(CommandError):
        tracking.upsert(runner, "pu-shd/celeste", delta, rules)
    for output in ["null", "{}", "[]", "[{}]", "[[{}]]", "not JSON"]:
        runner = FakeRunner().on("gh", "api", out=output)
        with pytest.raises((CartesError, ValueError)):
            tracking.upsert(runner, "pu-shd/celeste", delta, rules)


@pytest.mark.parametrize("operation", ["create", "edit"])
def test_issue_write_failure_propagates(repo_root: Path, operation: str) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    existing = [
        {
            "number": 123,
            "body": "<!-- fork-upstream:4.3-5056:old -->",
            "html_url": "https://github.com/pu-shd/celeste/issues/123",
        }
    ]
    runner = FakeRunner().on("gh", "api", out=json.dumps([existing if operation == "edit" else []]))
    runner.on("gh", "issue", operation, rc=1, err="GitHub write failed")
    with pytest.raises(CommandError):
        tracking.upsert(runner, "pu-shd/celeste", delta, tracking.load_rules(repo_root))


def test_issue_deduplication_reads_every_page(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    existing = {
        "number": 123,
        "body": "<!-- fork-upstream:4.3-5056:old -->",
        "html_url": "https://github.com/pu-shd/celeste/issues/123",
    }
    runner = FakeRunner().on("gh", "api", out=json.dumps([[], [existing]]))
    runner.on("gh", "issue", "edit", out="updated")
    assert tracking.upsert(runner, "pu-shd/celeste", delta, tracking.load_rules(repo_root))[
        "updated"
    ]
    assert not runner.called("issue", "create")
    runner.on("gh", "api", out=json.dumps([[existing], [existing]]))
    with pytest.raises(CartesError, match="duplicate"):
        tracking.upsert(runner, "pu-shd/celeste", delta, tracking.load_rules(repo_root))


def test_unknown_rules_and_large_body_fail_closed(repo_root: Path, tmp_path: Path) -> None:
    rules = copy.deepcopy(tracking.load_rules(repo_root))
    delta = json.loads((DATA / "5054-5056.json").read_text())
    delta["commits"][0]["message"] = "x" * 70000
    with pytest.raises(CartesError, match="large"):
        tracking.issue_body(delta, rules)
    (tmp_path / "config").mkdir()
    (tmp_path / "config/upstream-tracking.json").write_text('{"schema_version": 99}')
    with pytest.raises(CartesError):
        tracking.load_rules(tmp_path)


def test_weekly_minimal_permissions_and_visible_failures(repo_root: Path) -> None:
    text = (repo_root / ".github/workflows/upstream-check.yml").read_text()
    assert "17 6 * * 1" in text
    assert "issues: write" in text and "contents: read" in text
    assert "pull-requests:" not in text and "secrets." not in text
    assert "set -euo pipefail" in text and "if: always()" in text


def test_notices_target_the_consolidated_repository_only(repo_root: Path) -> None:
    """Regression: the weekly detector runs in pu-shd/celeste after Cartes retired."""
    base, runner = replay()
    runner.on("gh", "issue", "create", out="https://github.com/pu-shd/celeste/issues/124\n")
    report = tracking.detect(runner, repo_root, base, "pu-shd/celeste")
    assert report["notices"][0]["issue"]["url"] == "https://github.com/pu-shd/celeste/issues/124"
    create = runner.called("issue", "create")
    assert create and "pu-shd/celeste" in create[0]
    for retired in ["pu-shd/cartes", "other/celeste", ""]:
        base, runner = replay()
        with pytest.raises(CartesError, match="restricted to pu-shd/celeste"):
            tracking.detect(runner, repo_root, base, retired)
        assert not runner.called("issue", "create")


def test_issue_body_links_the_merge_procedure_on_packaging(repo_root: Path) -> None:
    delta = json.loads((DATA / "5054-5056.json").read_text())
    body = tracking.issue_body(delta, tracking.load_rules(repo_root))
    assert "(../blob/packaging/docs/upstream-merge.md)" in body
    assert (Path(__file__).parents[1] / "docs/upstream-merge.md").is_file()
    assert "blob/celeste/" not in body
    assert "separate review clone" in body
    assert "adapt approved changes" in body
    assert "whole tags through a fork PR" not in body
