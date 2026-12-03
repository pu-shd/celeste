import { readFile, writeFile } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { loadDownloads } from "../website/downloads.mjs";

const homepage = "https://pu-shd.github.io/celeste/";
const updateConfig = JSON.parse(await readFile(new URL("../config/sparkle-updates.json", import.meta.url), "utf8"));
const firstVersion = /^(\d+\.\d+\.\d+)-rc\.(\d+)$/.exec(updateConfig.first_version);
if (!firstVersion) throw new Error("Invalid first Sparkle installation version");
const firstBundleVersion = `${firstVersion[1]}fc${firstVersion[2]}`;

async function readReleaseEvidence(version) {
  const path = new URL(`../releases/${version}/arm64.json`, import.meta.url);
  try {
    return JSON.parse(await readFile(path, "utf8"));
  } catch (error) {
    if (error.code === "ENOENT") return null;
    throw error;
  }
}

function embeddedReleaseNotes(markdown) {
  const notes = markdown.replace(/\r\n?/g, "\n")
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]/g, "")
    .trim();
  if (!notes) return "";
  const escaped = notes.replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");
  return `\n      <description sparkle:format="markdown">${escaped}</description>`;
}

async function appcastItem(release, readEvidence) {
  const [major, minor, patch, candidate] = release.version;
  const version = `${major}.${minor}.${patch}${candidate ? `fc${candidate}` : ""}`;
  const display = release.tag.replace(/^v/, "");
  const published = new Date(release.publishedAt).toUTCString();
  const enclosure = await signedEnclosure(release, display, readEvidence);
  return `    <item>
      <title>Celeste ${display}</title>
      <link>${release.notes}</link>${embeddedReleaseNotes(release.notesMarkdown)}
      <pubDate>${published}</pubDate>
      <sparkle:version>${version}</sparkle:version>
      <sparkle:shortVersionString>${display}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>12.0</sparkle:minimumSystemVersion>${enclosure}
    </item>`;
}

async function signedEnclosure(release, display, readEvidence) {
  const { diskImage } = release;
  if (!diskImage || !Number.isSafeInteger(diskImage.size) || diskImage.size <= 0
    || !/^sha256:[a-f0-9]{64}$/.test(diskImage.digest ?? "")) return "";

  const evidence = await readEvidence(display);
  if (evidence?.version !== display || evidence.architecture !== "arm64"
    || !Array.isArray(evidence.distribution)) return "";

  const asset = evidence.distribution.find(({ name }) => name === diskImage.name);
  if (!asset || asset.size !== diskImage.size || `sha256:${asset.sha256}` !== diskImage.digest
    || asset.url !== release.download || !/^[A-Za-z0-9+/]{86}==$/.test(asset.sparkle_ed_signature ?? "")) return "";

  return `
      <sparkle:informationalUpdate>
        <sparkle:belowVersion>${firstBundleVersion}</sparkle:belowVersion>
      </sparkle:informationalUpdate>
      <enclosure url="${release.download}" sparkle:edSignature="${asset.sparkle_ed_signature}" length="${asset.size}" type="application/octet-stream" />`;
}

function appcast(items) {
  return `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Celeste updates</title>
    <link>${homepage}</link>
    <description>Published Celeste releases for macOS.</description>
${items.filter(Boolean).join("\n")}
  </channel>
</rss>
`;
}

export async function generateAppcasts(fetchPage = fetch, readEvidence = readReleaseEvidence) {
  const { stable, candidate } = await loadDownloads(fetchPage, { requireDiskImage: true });
  const [stableItem, candidateItem] = await Promise.all(
    [stable, candidate].map(release => release && appcastItem(release, readEvidence)),
  );
  return {
    "appcast.xml": appcast([stableItem]),
    "appcast-rc.xml": appcast([stableItem, candidateItem]),
  };
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const output = process.argv[2];
  if (!output) throw new Error("Usage: node scripts/generate-appcasts.mjs <output-directory>");
  const fetchPage = (url, options) => {
    const token = process.env.GH_TOKEN;
    const headers = token ? { ...options.headers, Authorization: `Bearer ${token}` } : options.headers;
    return fetch(url, { ...options, headers });
  };
  const appcasts = await generateAppcasts(fetchPage);
  await Promise.all(
    Object.entries(appcasts).map(([name, content]) => writeFile(join(output, name), content)),
  );
}
