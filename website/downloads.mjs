const repository = "pu-shd/celeste";
const api = `https://api.github.com/repos/${repository}/releases`;
const releasesPage = `https://github.com/${repository}/releases`;
const tagPattern = /^v?(\d+)\.(\d+)\.(\d+)(?:-rc\.(\d+))?$/;

function newer(version, previous) {
  if (!previous) return true;
  for (const [index, part] of version.entries()) {
    if (part !== previous[index]) return part > previous[index];
  }
  return false;
}

function describe(release, requireDiskImage) {
  if (release.draft || !release.published_at) return null;
  const match = tagPattern.exec(release.tag_name);
  if (!match || (release.prerelease && !match[4])) return null;
  const version = [match[1], match[2], match[3], match[4] ?? 0].map(Number);
  if (!version.every(Number.isSafeInteger)) return null;

  const tag = release.tag_name;
  const assetName = `celeste-${tag.replace(/^v/, "")}-macos-arm64.dmg`;
  const diskImage = release.assets?.find(
    (asset) => asset.name === assetName && asset.state === "uploaded",
  );
  if (requireDiskImage && !diskImage) return null;
  return {
    channel: match[4] ? "candidate" : "stable",
    tag,
    version,
    publishedAt: release.published_at,
    notes: `${releasesPage}/tag/${encodeURIComponent(tag)}`,
    notesMarkdown: typeof release.body === "string" ? release.body : "",
    download: diskImage
      ? `${releasesPage}/download/${encodeURIComponent(tag)}/${assetName}`
      : null,
    diskImage: diskImage ? { name: assetName, size: diskImage.size, digest: diskImage.digest } : null,
  };
}

// Every published release per channel, newest first.
export function rankReleases(releases, { requireDiskImage = false } = {}) {
  const channels = { stable: [], candidate: [] };
  const seen = new Set();
  for (const release of releases) {
    const entry = describe(release, requireDiskImage);
    if (!entry || seen.has(entry.tag)) continue;
    seen.add(entry.tag);
    const { channel, ...rest } = entry;
    channels[channel].push(rest);
  }
  for (const list of Object.values(channels)) {
    list.sort((a, b) => (newer(a.version, b.version) ? -1 : newer(b.version, a.version) ? 1 : 0));
  }
  return channels;
}

export function selectDownloads(releases, options) {
  const { stable, candidate } = rankReleases(releases, options);
  return { stable: stable[0] ?? null, candidate: candidate[0] ?? null };
}

export async function loadReleases(fetchPage = fetch, options) {
  const request = (url) => fetchPage(url, {
    headers: { Accept: "application/vnd.github+json" },
    signal: AbortSignal.timeout(8000),
  });
  const releases = [];
  for (let page = 1; ; page += 1) {
    const response = await request(`${api}?per_page=100&page=${page}`);
    if (!response.ok) throw new Error(`GitHub Releases returned ${response.status}`);
    const entries = await response.json();
    if (!Array.isArray(entries)) throw new Error("Invalid GitHub Releases response");
    releases.push(...entries);
    if (!response.headers.get("link")?.includes('rel="next"')) break;
  }
  if (selectDownloads(releases, options).stable) return releases;

  // GitHub can expose a newly published stable release here before updating its listing.
  const latest = await request(`${api}/latest`).catch(() => null);
  const release = latest?.ok ? await latest.json().catch(() => null) : null;
  if (release?.published_at && !releases.some(({ tag_name }) => tag_name === release.tag_name)) {
    releases.push(release);
  }
  return releases;
}

export async function loadDownloads(fetchPage = fetch, options) {
  return selectDownloads(await loadReleases(fetchPage, options), options);
}

function showChannel(name, release) {
  const channel = document.querySelector(`[data-channel="${name}"]`);
  const status = channel.querySelector(".status");
  if (!release) {
    status.textContent = name === "stable" ? "No stable release yet." : "No release candidate yet.";
    return;
  }

  status.textContent = release.download ? release.tag : `${release.tag} · DMG unavailable`;
  const download = channel.querySelector("[data-download]");
  download.hidden = !release.download;
  if (release.download) download.href = release.download;
  channel.querySelector("[data-notes]").href = release.notes;
  channel.querySelector(".links").hidden = false;
}

if (typeof document !== "undefined") {
  loadDownloads()
    .then(({stable, candidate}) => {
      showChannel("stable", stable);
      showChannel("candidate", candidate);
    })
    .catch(() => {
      for (const status of document.querySelectorAll(".status")) {
        status.textContent = "Check All releases for downloads.";
      }
    });
}
