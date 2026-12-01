import { writeFile } from "node:fs/promises";
import { join } from "node:path";
import { pathToFileURL } from "node:url";
import { loadDownloads } from "../website/downloads.mjs";

const homepage = "https://pu-shd.github.io/celeste/";

function appcastItem(release) {
  const [major, minor, patch, candidate] = release.version;
  const version = `${major}.${minor}.${patch}${candidate ? `fc${candidate}` : ""}`;
  const display = release.tag.replace(/^v/, "");
  const published = new Date(release.publishedAt).toUTCString();
  return `    <item>
      <title>Celeste ${display}</title>
      <link>${release.notes}</link>
      <pubDate>${published}</pubDate>
      <sparkle:version>${version}</sparkle:version>
      <sparkle:shortVersionString>${display}</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>12.0</sparkle:minimumSystemVersion>
    </item>`;
}

function appcast(releases) {
  return `<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Celeste updates</title>
    <link>${homepage}</link>
    <description>Published Celeste releases for macOS.</description>
${releases.filter(Boolean).map(appcastItem).join("\n")}
  </channel>
</rss>
`;
}

export async function generateAppcasts(fetchPage = fetch) {
  const { stable, candidate } = await loadDownloads(fetchPage, { requireDiskImage: true });
  return {
    "appcast.xml": appcast([stable]),
    "appcast-rc.xml": appcast([stable, candidate]),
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
