import assert from "node:assert/strict";
import test from "node:test";
import { generateAppcasts } from "../../scripts/generate-appcasts.mjs";

function release(tag, changes = {}) {
  return {
    tag_name: `v${tag}`,
    draft: false,
    prerelease: tag.includes("-"),
    published_at: "2026-12-01T15:24:10Z",
    assets: [{ name: `celeste-${tag}-macos-arm64.dmg`, state: "uploaded" }],
    ...changes,
  };
}

test("stable and candidate appcasts follow the latest published Mac releases", async () => {
  const feeds = await generateAppcasts(async () => new Response(JSON.stringify([
    release("1.0.0-rc.9"), release("1.0.0-rc.11"), release("1.0.0"),
    release("1.1.0", { assets: [] }), release("1.2.0", { draft: true }),
    release("1.1.0-rc.1", { assets: [{ name: "celeste-1.1.0-rc.1-macos-arm64.dmg", state: "new" }] }),
  ])));
  assert.match(feeds["appcast.xml"], /<sparkle:version>1\.0\.0<\/sparkle:version>/);
  assert.doesNotMatch(feeds["appcast.xml"], /rc\.11|1\.1\.0|1\.2\.0/);
  assert.match(feeds["appcast-rc.xml"], /releases\/tag\/v1\.0\.0-rc\.11/);
  assert.match(feeds["appcast-rc.xml"], /<sparkle:version>1\.0\.0fc11<\/sparkle:version>/);
  assert.doesNotMatch(feeds["appcast-rc.xml"], /rc\.9|1\.1\.0|1\.2\.0|<enclosure/);
});

test("a repository without stable releases serves a valid empty stable feed", async () => {
  const feeds = await generateAppcasts(async () => new Response(JSON.stringify([
    release("1.0.0-rc.11"),
  ])));
  assert.doesNotMatch(feeds["appcast.xml"], /<item>/);
  assert.match(feeds["appcast-rc.xml"], /1\.0\.0fc11/);
});

test("a Releases API error stops generation before writing either feed", async () => {
  await assert.rejects(generateAppcasts(async () => new Response("", { status: 503 })), /503/);
});
