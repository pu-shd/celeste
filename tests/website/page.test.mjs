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

  assert.match(page, /<h1>Celeste<\/h1>/);
  assert.match(page, /<p class="intro">A sky atlas for macOS based on SkyChart \/ Cartes du Ciel\.<\/p>/);
  assert.match(page, /NASA\/JPL-Caltech<\/a>/);
  assert.match(style, /url\("\.\/nebula\.webp"\)/);
  assert.equal(image.toString("ascii", 0, 4), "RIFF");
  assert.equal(image.toString("ascii", 8, 12), "WEBP");
});

test("the Celeste heading pairs the app name with the bundled app icon", async () => {
  const site = new URL("../../website/", import.meta.url);
  const [page, icon] = await Promise.all([
    readFile(new URL("index.html", site), "utf8"),
    readFile(new URL("app-icon.png", site)),
  ]);

  assert.match(page, /<div class="app-title">\s*<img\b[^>]*src="\.\/app-icon\.png"[^>]*alt=""[^>]*>\s*<h1>Celeste<\/h1>/);
  assert.equal(icon.toString("ascii", 1, 4), "PNG");
});
