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

const updateVersion = "1.0.0-rc.14";
const updateName = `celeste-${updateVersion}-macos-arm64.dmg`;
const updateUrl = `https://github.com/pu-shd/celeste/releases/download/v${updateVersion}/${updateName}`;
const updateHash = "a".repeat(64);
const updateSignature = Buffer.alloc(64, 0xa5).toString("base64");

function updateRelease(changes = {}) {
  return release(updateVersion, {
    assets: [{ name: updateName, state: "uploaded", size: 12345, digest: `sha256:${updateHash}`, ...changes }],
  });
}

function updateEvidence(changes = {}) {
  return {
    version: updateVersion,
    architecture: "arm64",
    distribution: [{ name: updateName, size: 12345, sha256: updateHash, url: updateUrl,
      sparkle_ed_signature: updateSignature, ...changes }],
  };
}

test("verified Sparkle signatures enable in-place upgrades for key-bearing builds", async () => {
  const feeds = await generateAppcasts(
    async () => new Response(JSON.stringify([updateRelease()])),
    async () => updateEvidence(),
  );
  const feed = feeds["appcast-rc.xml"];
  assert.match(feed, /<sparkle:belowVersion>1\.0\.0fc13<\/sparkle:belowVersion>/);
  assert.ok(feed.includes(`<enclosure url="${updateUrl}"`));
  assert.ok(feed.includes(`sparkle:edSignature="${updateSignature}" length="12345"`));
  assert.doesNotMatch(feeds["appcast.xml"], /<enclosure/);
});

test("unverified update assets remain announcements", async () => {
  const inputs = [
    [updateRelease(), null],
    [updateRelease({ digest: `sha256:${"e".repeat(64)}` }), updateEvidence()],
    [updateRelease({ size: 12346 }), updateEvidence()],
    [updateRelease(), updateEvidence({ url: "https://example.com/update.dmg" })],
    [updateRelease(), updateEvidence({ sparkle_ed_signature: "bad signature" })],
  ];
  for (const [published, evidence] of inputs) {
    const feeds = await generateAppcasts(
      async () => new Response(JSON.stringify([published])),
      async () => evidence,
    );
    assert.match(feeds["appcast-rc.xml"], /celeste\/releases\/tag\/v1\.0\.0-rc\.14/);
    assert.doesNotMatch(feeds["appcast-rc.xml"], /<enclosure/);
  }
});

test("the signed stable release reaches existing RC13 installations", async () => {
  const version = "1.0.1";
  const name = `celeste-${version}-macos-arm64.dmg`;
  const url = `https://github.com/pu-shd/celeste/releases/download/v${version}/${name}`;
  const published = release(version, {
    assets: [{ name, state: "uploaded", size: 12345, digest: `sha256:${updateHash}` }],
  });
  const evidence = {
    version,
    architecture: "arm64",
    distribution: [{ name, size: 12345, sha256: updateHash, url, sparkle_ed_signature: updateSignature }],
  };
  const feeds = await generateAppcasts(
    async () => new Response(JSON.stringify([release("1.0.0-rc.13"), published])),
    async (releaseVersion) => releaseVersion === version ? evidence : null,
  );
  for (const feed of Object.values(feeds)) {
    assert.match(feed, /<sparkle:version>1\.0\.1<\/sparkle:version>/);
    assert.ok(feed.includes(`<enclosure url="${url}" sparkle:edSignature="${updateSignature}"`));
  }
  assert.match(feeds["appcast-rc.xml"], /<sparkle:version>1\.0\.0fc13<\/sparkle:version>/);
  assert.doesNotMatch(feeds["appcast.xml"], /<sparkle:version>1\.0\.0fc13<\/sparkle:version>/);
});

test("published notes appear inline on the matching Sparkle update", async () => {
  const stable = release("1.0.2", { body: "  ## What's new\r\n\r\n- Fix Light to Dark toolbar icons.\r\n- Open **Settings → Appearance**.  " });
  const candidate = release("1.0.3-rc.1", { body: "Use A & B, <text> and ]]> safely.\u0001" });
  const feeds = await generateAppcasts(async () => new Response(JSON.stringify([candidate, stable])));
  const stableNotes = `<description sparkle:format="markdown">## What's new\n\n- Fix Light to Dark toolbar icons.\n- Open **Settings → Appearance**.</description>`;
  assert.ok(feeds["appcast.xml"].includes(stableNotes));
  assert.ok(feeds["appcast-rc.xml"].includes(stableNotes));
  assert.match(feeds["appcast-rc.xml"], /<description sparkle:format="markdown">Use A &amp; B, &lt;text&gt; and \]\]&gt; safely\.<\/description>/);
  assert.doesNotMatch(feeds["appcast.xml"], /Use A &amp; B/);
  assert.ok(!feeds["appcast-rc.xml"].includes("\u0001"));
});

test("empty and malformed notes leave the published release link available", async () => {
  const feeds = await generateAppcasts(async () => new Response(JSON.stringify([
    release("1.0.2", { body: " \r\n " }),
    release("1.0.3-rc.1", { body: null }),
  ])));
  for (const feed of Object.values(feeds)) {
    assert.match(feed, /<link>https:\/\/github\.com\/pu-shd\/celeste\/releases\/tag\/v1\.0\.2<\/link>/);
    assert.doesNotMatch(feed, /<description sparkle:format=/);
  }
});

function signedRelease(version) {
  const name = `celeste-${version}-macos-arm64.dmg`;
  const url = `https://github.com/pu-shd/celeste/releases/download/v${version}/${name}`;
  return {
    published: release(version, {
      assets: [{ name, state: "uploaded", size: 12345, digest: `sha256:${updateHash}` }],
    }),
    evidence: {
      version,
      architecture: "arm64",
      distribution: [{ name, size: 12345, sha256: updateHash, url, sparkle_ed_signature: updateSignature }],
    },
    url,
  };
}

// Regression: publishing the GitHub release regenerates the appcast before the
// evidence PR lands. The newest release then had no enclosure, Sparkle picked it
// as the newest item, and Check for Updates showed "Learn More" instead of
// Install. An installable release must never be hidden behind an announcement.
test("an unverified newer release never hides an installable update", async () => {
  const older = signedRelease("1.0.9");
  const newer = signedRelease("1.1.0");
  const candidate = release("1.1.1-rc.1");
  const feeds = await generateAppcasts(
    async () => new Response(JSON.stringify([older.published, newer.published, candidate])),
    async (version) => (version === "1.0.9" ? older.evidence : null),
  );
  for (const feed of Object.values(feeds)) {
    assert.ok(feed.includes(`<enclosure url="${older.url}"`));
    assert.doesNotMatch(feed, /<sparkle:version>1\.1\.0<\/sparkle:version>/);
    assert.doesNotMatch(feed, /1\.1\.1fc1/);
  }

  const verified = await generateAppcasts(
    async () => new Response(JSON.stringify([older.published, newer.published])),
    async (version) => ({ "1.0.9": older.evidence, "1.1.0": newer.evidence })[version] ?? null,
  );
  for (const feed of Object.values(verified)) {
    assert.ok(feed.includes(`<enclosure url="${newer.url}"`));
    assert.doesNotMatch(feed, /1\.0\.9/);
  }
});
