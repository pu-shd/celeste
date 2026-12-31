import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

test("the download page uses the Celeste introduction and bundles its credited background", async () => {
  const site = new URL("../../website/", import.meta.url);
  const [page, style, image] = await Promise.all([
    readFile(new URL("index.html", site), "utf8"),
    readFile(new URL("style.css", site), "utf8"),
    readFile(new URL("nebula.webp", site)),
  ]);

  assert.match(page, /<p class="intro">A sky atlas for macOS based on SkyChart \/ Cartes du Ciel\.<\/p>/);
  assert.match(page, /NASA\/JPL-Caltech<\/a>/);
  assert.match(style, /url\("\.\/nebula\.webp"\)/);
  assert.equal(image.toString("ascii", 0, 4), "RIFF");
  assert.equal(image.toString("ascii", 8, 12), "WEBP");
});

test("the Celeste heading contains the bundled macOS icon and the app name", async () => {
  const site = new URL("../../website/", import.meta.url);
  const [page, icon] = await Promise.all([
    readFile(new URL("index.html", site), "utf8"),
    readFile(new URL("app-icon-macos.png", site)),
  ]);

  assert.match(page, /<h1>\s*<img\b[^>]*src="\.\/app-icon-macos\.png"[^>]*alt=""[^>]*>\s*<span>Celeste<\/span>\s*<\/h1>/);
  assert.equal(icon.toString("ascii", 1, 4), "PNG");
  assert.equal(icon[25], 6); // PNG truecolor with alpha
});

// The download page advertises only the stable release. Release candidates stay
// on GitHub Releases, and the RC appcast keeps serving existing RC installs.
test("the download page does not advertise release candidates", async () => {
  const site = new URL("../../website/", import.meta.url);
  const [page, script, style] = await Promise.all([
    readFile(new URL("index.html", site), "utf8"),
    readFile(new URL("downloads.mjs", site), "utf8"),
    readFile(new URL("style.css", site), "utf8"),
  ]);
  assert.doesNotMatch(page, /candidate/i);
  assert.equal(page.match(/data-channel=/g)?.length, 1);
  assert.match(page, /data-channel="stable"/);
  assert.doesNotMatch(script, /showChannel\("candidate"|release candidate/i);
  assert.doesNotMatch(style, /repeat\(2,/);
});
