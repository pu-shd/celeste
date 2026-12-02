import assert from "node:assert/strict";
import test from "node:test";
import { loadDownloads, selectDownloads } from "../../website/downloads.mjs";

function release(tag, changes = {}) {
  return {
    tag_name: tag,
    prerelease: tag.includes("-"),
    draft: false,
    published_at: "2026-12-01T15:24:10Z",
    assets: [{ name: `celeste-${tag.slice(1)}-macos-arm64.dmg`, state: "uploaded" }],
    ...changes,
  };
}

test("finds stable and candidate versions independently in numeric order", () => {
  const {stable, candidate} = selectDownloads([
    release("v1.0.0-rc.9"), release("v1.0.0"), release("v1.0.0-rc.10"),
    release("v2.0.0"), release("v1.9.0"), release("v0.9.0-rc.99"),
  ]);
  assert.equal(stable.tag, "v2.0.0");
  assert.equal(candidate.tag, "v1.0.0-rc.10");
  assert.equal(candidate.download,
    "https://github.com/pu-shd/celeste/releases/download/v1.0.0-rc.10/celeste-1.0.0-rc.10-macos-arm64.dmg");
});

test("does not present drafts, unpublished tags, or other prereleases", () => {
  const {stable, candidate} = selectDownloads([
    release("v1.0.0-rc.9"),
    release("v1.0.0-rc.10", { draft: true }),
    release("v1.0.0", { published_at: null }),
    release("v2.0.0-beta.1"),
  ]);
  assert.equal(stable, null);
  assert.equal(candidate.tag, "v1.0.0-rc.9");
});

test("uses release notes while the latest Mac asset is unavailable", () => {
  const {stable} = selectDownloads([release("v1.0.0", {
    assets: [
      { name: "celeste-1.0.0-macos-x86_64.dmg", state: "uploaded" },
      { name: "celeste-1.0.0-macos-arm64.dmg", state: "new" },
    ],
  })]);
  assert.equal(stable.download, null);
  assert.equal(stable.notes, "https://github.com/pu-shd/celeste/releases/tag/v1.0.0");
});

test("shows empty channels for a repository with no matching releases", () => {
  assert.deepEqual(selectDownloads([]), { stable: null, candidate: null });
});

test("looks on later pages for both release channels", async () => {
  const seen = [];
  const {stable, candidate} = await loadDownloads(async (url) => {
    seen.push(url);
    if (seen.length === 1) {
      return new Response(JSON.stringify([release("v2.0.0-rc.2")]), {
        headers: { link: '<https://api.github.com/repositories/1479481015/releases?page=2>; rel="next"' },
      });
    }
    return new Response(JSON.stringify([release("v1.0.0")]));
  });
  assert.equal(seen.length, 2);
  assert.match(seen[1], /repos\/pu-shd\/celeste\/releases\?per_page=100&page=2$/);
  assert.equal(stable.tag, "v1.0.0");
  assert.equal(candidate.tag, "v2.0.0-rc.2");
});

test("reports REST errors so the interface can point to the release listing", async () => {
  await assert.rejects(loadDownloads(async () => new Response("", { status: 403 })), /403/);
});

test("uses the latest endpoint when the release listing has not indexed the stable release", async () => {
  const { stable, candidate } = await loadDownloads(async (url) => new Response(
    JSON.stringify(url.endsWith("/releases/latest")
      ? release("v1.0.1")
      : [release("v1.0.0-rc.13")]),
  ), { requireDiskImage: true });
  assert.equal(stable.tag, "v1.0.1");
  assert.equal(candidate.tag, "v1.0.0-rc.13");
});

test("keeps candidate downloads when the latest stable endpoint is unavailable", async () => {
  const { stable, candidate } = await loadDownloads(async (url) => {
    if (url.endsWith("/releases/latest")) return new Response("", { status: 404 });
    return new Response(JSON.stringify([release("v1.0.0-rc.13")]));
  });
  assert.equal(stable, null);
  assert.equal(candidate.tag, "v1.0.0-rc.13");
});
