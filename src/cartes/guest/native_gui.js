// SPDX-License-Identifier: GPL-2.0-or-later
// Guest-side helpers for the automated native GUI checks (cartes.native_gui).
//
// Runs only inside the disposable test VM under /usr/bin/osascript -l JavaScript,
// which every macOS install has; the clean test image has no Python, Swift or
// developer tools. Each subcommand prints one JSON object on stdout. Nothing here
// sends input events, captures the screen, or talks to the network.
//
//   bmp <file.bmp>                  size, background and point sources of a chart image
//   diff <a.bmp> <b.bmp>            pixels that differ between two chart images
//   centre <file.bmp> <radius>      brightest compact source near the image centre
//   png <file.png>                  pixel size and sampled colour spread of a picture
//   windows <pid>                   on-screen windows of a process (sizes only; titles
//                                   need Screen Recording, which the guest lacks)
//   dialogs [window list.json]      on-screen windows of the system agents that show
//                                   blocking prompts (Gatekeeper, privacy, authorisation)
//   planets <replies.txt>           FIND 8 replies checked against Keplerian positions
//   fits <file> [ra dec]            FITS primary header keywords; offset of CRVAL from ra/dec
//   report <results dir>            assemble <name>.status/<name>.detail into JSON

ObjC.import("Foundation");
ObjC.import("AppKit");
ObjC.import("CoreGraphics");

const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

function bytesOf(path, limit) {
  let data = $.NSData.dataWithContentsOfFile(path);
  if (!data || data.isNil()) throw new Error("cannot read " + path);
  if (limit && data.length > limit) data = data.subdataWithRange($.NSMakeRange(0, limit));
  const text = data.base64EncodedStringWithOptions(0).js;
  const lookup = new Uint8Array(128);
  for (let i = 0; i < B64.length; i++) lookup[B64.charCodeAt(i)] = i;
  let pad = 0;
  if (text.endsWith("==")) pad = 2;
  else if (text.endsWith("=")) pad = 1;
  const out = new Uint8Array((text.length / 4) * 3 - pad);
  let o = 0;
  for (let i = 0; i < text.length; i += 4) {
    const n =
      (lookup[text.charCodeAt(i)] << 18) |
      (lookup[text.charCodeAt(i + 1)] << 12) |
      (lookup[text.charCodeAt(i + 2)] << 6) |
      lookup[text.charCodeAt(i + 3)];
    if (o < out.length) out[o++] = (n >> 16) & 255;
    if (o < out.length) out[o++] = (n >> 8) & 255;
    if (o < out.length) out[o++] = n & 255;
  }
  return out;
}

function textOf(path) {
  const s = $.NSString.stringWithContentsOfFileEncodingError(path, $.NSUTF8StringEncoding, null);
  if (!s || s.isNil()) {
    const latin = $.NSString.stringWithContentsOfFileEncodingError(
      path,
      $.NSISOLatin1StringEncoding,
      null,
    );
    if (!latin || latin.isNil()) throw new Error("cannot read " + path);
    return latin.js;
  }
  return s.js;
}

function u32(b, i) {
  return (b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24)) >>> 0;
}

function i32(b, i) {
  return b[i] | (b[i + 1] << 8) | (b[i + 2] << 16) | (b[i + 3] << 24);
}

// Uncompressed 24/32-bit Windows bitmap, as the app's SAVEIMG BMP command writes it.
function readBMP(path) {
  const b = bytesOf(path);
  if (b.length < 54 || b[0] !== 66 || b[1] !== 77) throw new Error("not a BMP: " + path);
  const offset = u32(b, 10);
  const width = i32(b, 18);
  const rawHeight = i32(b, 22);
  const bits = b[28] | (b[29] << 8);
  const compression = u32(b, 30);
  const height = Math.abs(rawHeight);
  if (width <= 0 || height <= 0 || width > 8192 || height > 8192) throw new Error("bad BMP size");
  if ((bits !== 24 && bits !== 32) || (compression !== 0 && compression !== 3))
    throw new Error("unsupported BMP format " + bits + "/" + compression);
  const stride = Math.floor((width * bits + 31) / 32) * 4;
  if (offset + stride * height > b.length) throw new Error("truncated BMP");
  const rgb = new Uint8Array(width * height * 3);
  const step = bits / 8;
  for (let y = 0; y < height; y++) {
    const row = offset + (rawHeight > 0 ? height - 1 - y : y) * stride;
    for (let x = 0; x < width; x++) {
      const s = row + x * step;
      const d = (y * width + x) * 3;
      rgb[d] = b[s + 2];
      rgb[d + 1] = b[s + 1];
      rgb[d + 2] = b[s];
    }
  }
  return { width: width, height: height, rgb: rgb };
}

function lum(rgb, i) {
  return (rgb[i] * 299 + rgb[i + 1] * 587 + rgb[i + 2] * 114) / 1000;
}

function background(img) {
  const counts = new Map();
  for (let p = 0; p < img.width * img.height; p += 7) {
    const i = p * 3;
    const key = (img.rgb[i] << 16) | (img.rgb[i + 1] << 8) | img.rgb[i + 2];
    counts.set(key, (counts.get(key) || 0) + 1);
  }
  let bg = 0;
  let best = -1;
  counts.forEach((v, k) => {
    if (v > best) {
      best = v;
      bg = k;
    }
  });
  return { rgb: bg, colours: counts.size };
}

// Connected groups of pixels that clearly differ from the background. A point source
// is at most 12 px across and 120 px in area: a star, not a grid line or a label row.
function components(img, bgLum, x0, y0, x1, y1) {
  const w = img.width;
  const fg = new Uint8Array(w * img.height);
  for (let y = y0; y < y1; y++)
    for (let x = x0; x < x1; x++) {
      const p = y * w + x;
      if (Math.abs(lum(img.rgb, p * 3) - bgLum) > 40) fg[p] = 1;
    }
  const seen = new Uint8Array(w * img.height);
  const stack = new Int32Array(w * img.height);
  const found = [];
  for (let y = y0; y < y1; y++)
    for (let x = x0; x < x1; x++) {
      const start = y * w + x;
      if (!fg[start] || seen[start]) continue;
      let top = 0;
      stack[top++] = start;
      seen[start] = 1;
      let area = 0;
      let peak = 0;
      let sx = 0;
      let sy = 0;
      let minX = 1e9;
      let maxX = -1;
      let minY = 1e9;
      let maxY = -1;
      while (top > 0) {
        const p = stack[--top];
        const px = p % w;
        const py = (p - px) / w;
        area++;
        sx += px;
        sy += py;
        peak = Math.max(peak, lum(img.rgb, p * 3));
        if (px < minX) minX = px;
        if (px > maxX) maxX = px;
        if (py < minY) minY = py;
        if (py > maxY) maxY = py;
        const next = [
          px > x0 ? p - 1 : -1,
          px < x1 - 1 ? p + 1 : -1,
          py > y0 ? p - w : -1,
          py < y1 - 1 ? p + w : -1,
        ];
        for (const q of next) {
          if (q < 0 || seen[q] || !fg[q]) continue;
          seen[q] = 1;
          stack[top++] = q;
        }
      }
      found.push({
        area: area,
        peak: Math.round(peak),
        x: Math.round(sx / area),
        y: Math.round(sy / area),
        point: maxX - minX <= 12 && maxY - minY <= 12 && area <= 120,
      });
    }
  return found;
}

function bgLuminance(rgb) {
  return (((rgb >> 16) & 255) * 299 + ((rgb >> 8) & 255) * 587 + (rgb & 255) * 114) / 1000;
}

function bmpStats(path) {
  const img = readBMP(path);
  const bg = background(img);
  const parts = components(img, bgLuminance(bg.rgb), 0, 0, img.width, img.height);
  return {
    width: img.width,
    height: img.height,
    background: "#" + bg.rgb.toString(16).padStart(6, "0"),
    colours_sampled: bg.colours,
    point_sources: parts.filter((c) => c.point).length,
    other_shapes: parts.filter((c) => !c.point).length,
  };
}

function centre(path, radius) {
  const img = readBMP(path);
  const bg = background(img);
  const cx = Math.floor(img.width / 2);
  const cy = Math.floor(img.height / 2);
  const parts = components(
    img,
    bgLuminance(bg.rgb),
    Math.max(0, cx - radius),
    Math.max(0, cy - radius),
    Math.min(img.width, cx + radius),
    Math.min(img.height, cy + radius),
  );
  parts.sort((a, b) => b.peak * b.area - a.peak * a.area);
  const best = parts[0] || null;
  return {
    width: img.width,
    height: img.height,
    sources: parts.length,
    brightest: best && {
      area: best.area,
      peak: best.peak,
      offset: Math.round(Math.hypot(best.x - cx, best.y - cy)),
    },
  };
}

function bmpDiff(a, b) {
  const x = readBMP(a);
  const y = readBMP(b);
  if (x.width !== y.width || x.height !== y.height)
    return { changed_pixels: -1, error: "images differ in size" };
  let changed = 0;
  for (let i = 0; i < x.rgb.length; i += 3) {
    if (x.rgb[i] !== y.rgb[i] || x.rgb[i + 1] !== y.rgb[i + 1] || x.rgb[i + 2] !== y.rgb[i + 2])
      changed++;
  }
  return { width: x.width, height: x.height, changed_pixels: changed };
}

function pngInfo(path) {
  const data = $.NSData.dataWithContentsOfFile(path);
  if (!data || data.isNil()) throw new Error("cannot read " + path);
  const rep = $.NSBitmapImageRep.imageRepWithData(data);
  if (!rep || rep.isNil()) throw new Error("not an image: " + path);
  const w = rep.pixelsWide;
  const h = rep.pixelsHigh;
  const colours = new Set();
  let lo = 1e9;
  let hi = -1;
  let lit = 0;
  const steps = 40;
  for (let j = 0; j < steps; j++)
    for (let i = 0; i < steps; i++) {
      const c = rep.colorAtXY(Math.floor(((i + 0.5) * w) / steps), Math.floor(((j + 0.5) * h) / steps));
      if (!c || c.isNil()) continue;
      const s = c.colorUsingColorSpace($.NSColorSpace.sRGBColorSpace);
      const r = Math.round(s.redComponent * 255);
      const g = Math.round(s.greenComponent * 255);
      const bl = Math.round(s.blueComponent * 255);
      colours.add((r << 16) | (g << 8) | bl);
      const l = (r * 299 + g * 587 + bl * 114) / 1000;
      lo = Math.min(lo, l);
      hi = Math.max(hi, l);
      if (l > 40) lit++;
    }
  return {
    width: +w,
    height: +h,
    colours_sampled: colours.size,
    luminance_range: Math.round(hi - lo),
    lit_fraction: Math.round((lit / (steps * steps)) * 1000) / 1000,
  };
}

function windows(pid) {
  const ref = $.CGWindowListCopyWindowInfo(1 | 16, 0);
  const list = ObjC.deepUnwrap(ObjC.castRefToObject(ref)) || [];
  return {
    windows: list
      .filter(
        (w) =>
          String(w.kCGWindowOwnerPID) === String(pid) &&
          w.kCGWindowLayer >= 0 &&
          w.kCGWindowLayer < 24 &&
          w.kCGWindowBounds.Width > 40 &&
          w.kCGWindowBounds.Height > 40,
      )
      .map((w) => ({
        id: w.kCGWindowNumber,
        layer: w.kCGWindowLayer,
        width: Math.round(w.kCGWindowBounds.Width),
        height: Math.round(w.kCGWindowBounds.Height),
      })),
  };
}

// --------------------------------------------------------------------- ephemeris
// Approximate Keplerian elements (Standish, JPL; valid 1800-2050): a [au], e, I, L,
// longitude of perihelion, longitude of the node [deg], and their rates per century.
// Independent of the app's DE441 kernel and good to a few arcminutes for these bodies:
// enough to catch a wrong date, time scale, frame or kernel.
const ELEMENTS = {
  Mercury: [
    [0.38709927, 0.20563593, 7.00497902, 252.2503235, 77.45779628, 48.33076593],
    [0.00000037, 0.00001906, -0.00594749, 149472.67411175, 0.16047689, -0.12534081],
  ],
  Venus: [
    [0.72333566, 0.00677672, 3.39467605, 181.9790995, 131.60246718, 76.67984255],
    [0.0000039, -0.00004107, -0.0007889, 58517.81538729, 0.00268329, -0.27769418],
  ],
  EMB: [
    [1.00000261, 0.01671123, -0.00001531, 100.46457166, 102.93768193, 0],
    [0.00000562, -0.00004392, -0.01294668, 35999.37244981, 0.32327364, 0],
  ],
  Mars: [
    [1.52371034, 0.0933941, 1.84969142, -4.55343205, -23.94362959, 49.55953891],
    [0.00001847, 0.00007882, -0.00813131, 19140.30268499, 0.44441088, -0.29257343],
  ],
  Jupiter: [
    [5.202887, 0.04838624, 1.30439695, 34.39644051, 14.72847983, 100.47390909],
    [-0.00011607, -0.00013253, -0.00183714, 3034.74612775, 0.21252668, 0.20469106],
  ],
  Saturn: [
    [9.53667594, 0.05386179, 2.48599187, 49.95424423, 92.59887831, 113.66242448],
    [-0.0012506, -0.00050991, 0.00193609, 1222.49362201, -0.41897216, -0.28867794],
  ],
  Uranus: [
    [19.18916464, 0.04725744, 0.77263783, 313.23810451, 170.9542763, 74.01692503],
    [-0.00196176, -0.00004397, -0.00242939, 428.48202785, 0.40805281, 0.04240589],
  ],
  Neptune: [
    [30.06992276, 0.00859048, 1.77004347, -55.12002969, 44.96476227, 131.78422574],
    [0.00026291, 0.00005105, 0.00035372, 218.45945325, -0.32241464, -0.00508664],
  ],
};
const RAD = Math.PI / 180;

// Processes that put up modal prompts a test run cannot answer: Gatekeeper's
// first-launch and malware alerts (CoreServicesUIAgent), privacy consent prompts
// (UserNotificationCenter, universalAccessAuthWarn), authorisation (SecurityAgent,
// coreautha).
const DIALOG_OWNERS = [
  "CoreServicesUIAgent",
  "UserNotificationCenter",
  "universalAccessAuthWarn",
  "SecurityAgent",
  "coreautha",
];

function dialogsIn(list) {
  return list
    .filter(
      (w) =>
        DIALOG_OWNERS.indexOf(String(w.kCGWindowOwnerName)) >= 0 &&
        w.kCGWindowBounds.Width > 40 &&
        w.kCGWindowBounds.Height > 40,
    )
    .map((w) => ({
      owner: String(w.kCGWindowOwnerName),
      pid: w.kCGWindowOwnerPID,
      layer: w.kCGWindowLayer,
      width: Math.round(w.kCGWindowBounds.Width),
      height: Math.round(w.kCGWindowBounds.Height),
      // Only readable with Screen Recording, which the test image does not grant.
      title: w.kCGWindowName ? String(w.kCGWindowName) : "",
    }));
}

function dialogs(path) {
  let list;
  if (path) {
    list = JSON.parse(textOf(path)); // a saved window list, for tests
  } else {
    const ref = $.CGWindowListCopyWindowInfo(1 | 16, 0);
    list = ObjC.deepUnwrap(ObjC.castRefToObject(ref)) || [];
  }
  return { dialogs: dialogsIn(list) };
}

function heliocentric(name, t) {
  const base = ELEMENTS[name][0];
  const rate = ELEMENTS[name][1];
  const el = base.map((b, i) => b + rate[i] * t);
  const a = el[0];
  const e = el[1];
  const inc = el[2] * RAD;
  const peri = el[4];
  const node = el[5];
  const m = ((((el[3] - peri + 180) % 360) + 360) % 360 - 180) * RAD;
  let ecc = m + e * Math.sin(m);
  for (let k = 0; k < 30; k++) ecc -= (ecc - e * Math.sin(ecc) - m) / (1 - e * Math.cos(ecc));
  const xp = a * (Math.cos(ecc) - e);
  const yp = a * Math.sqrt(1 - e * e) * Math.sin(ecc);
  const w = (peri - node) * RAD;
  const o = node * RAD;
  const cw = Math.cos(w);
  const sw = Math.sin(w);
  const co = Math.cos(o);
  const so = Math.sin(o);
  const ci = Math.cos(inc);
  const si = Math.sin(inc);
  return [
    (cw * co - sw * so * ci) * xp + (-sw * co - cw * so * ci) * yp,
    (cw * so + sw * co * ci) * xp + (-sw * so + cw * co * ci) * yp,
    sw * si * xp + cw * si * yp,
  ];
}

// Geocentric RA [h] and Dec [deg], mean equator and equinox of date (IAU 1976 precession).
function radecOfDate(name, jdTT) {
  const t = (jdTT - 2451545.0) / 36525;
  const p = heliocentric(name, t);
  const earth = heliocentric("EMB", t);
  const v = [p[0] - earth[0], p[1] - earth[1], p[2] - earth[2]];
  const eps = 23.43928 * RAD;
  const eq = [
    v[0],
    v[1] * Math.cos(eps) - v[2] * Math.sin(eps),
    v[1] * Math.sin(eps) + v[2] * Math.cos(eps),
  ];
  const as = RAD / 3600;
  const zeta = (2306.2181 * t + 0.30188 * t * t + 0.017998 * t * t * t) * as;
  const z = (2306.2181 * t + 1.09468 * t * t + 0.018203 * t * t * t) * as;
  const th = (2004.3109 * t - 0.42665 * t * t - 0.041833 * t * t * t) * as;
  const rz = (g, q) => [
    Math.cos(g) * q[0] - Math.sin(g) * q[1],
    Math.sin(g) * q[0] + Math.cos(g) * q[1],
    q[2],
  ];
  const ry = (g, q) => [
    Math.cos(g) * q[0] + Math.sin(g) * q[2],
    q[1],
    -Math.sin(g) * q[0] + Math.cos(g) * q[2],
  ];
  const r = rz(z, ry(-th, rz(zeta, eq)));
  const ra = ((Math.atan2(r[1], r[0]) / RAD + 360) % 360) / 15;
  const dec = Math.atan2(r[2], Math.hypot(r[0], r[1])) / RAD;
  return [ra, dec];
}

function separation(ra1, de1, ra2, de2) {
  const a1 = ra1 * 15 * RAD;
  const a2 = ra2 * 15 * RAD;
  const d1 = de1 * RAD;
  const d2 = de2 * RAD;
  const c = Math.sin(d1) * Math.sin(d2) + Math.cos(d1) * Math.cos(d2) * Math.cos(a1 - a2);
  return Math.acos(Math.max(-1, Math.min(1, c))) / RAD;
}

function julianDate(y, mo, d, hours) {
  if (mo <= 2) {
    y -= 1;
    mo += 12;
  }
  const a = Math.floor(y / 100);
  const b = 2 - a + Math.floor(a / 4);
  return (
    Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (mo + 1)) + d + b - 1524.5 + hours / 24
  );
}

const POSITION =
  /(\d{1,2})h(\d{2})m(\d{2}(?:\.\d+)?)s\s+([+-])(\d{1,2})°(\d{2})'(\d{2}(?:\.\d+)?)"\s+(\S+)\s+([^\t]+)\t/;
const TT = /TT:(\d{4})-(\d{2})-(\d{2}) (\d{2})h(\d{2})m(\d{2})s/;

// A FIND/SEARCH reply line such as
//   >\tChart_1 :\t 07h06m19.74s\t+22°55'41.5"\t  P\tJupiter\tm: -2.3 ... TT:2026-03-20 20h01m09s
function parseFound(line) {
  const m = POSITION.exec(line);
  if (!m) return null;
  const ra = +m[1] + +m[2] / 60 + +m[3] / 3600;
  const dec = (+m[5] + +m[6] / 60 + +m[7] / 3600) * (m[4] === "-" ? -1 : 1);
  const t = TT.exec(line);
  const eph = /ephemeris:(\S+)/.exec(line);
  return {
    kind: m[8],
    name: m[9].trim(),
    ra: ra,
    dec: dec,
    jd: t ? julianDate(+t[1], +t[2], +t[3], +t[4] + +t[5] / 60 + +t[6] / 3600) : null,
    ephemeris: eph ? eph[1] : null,
  };
}

function planets(path) {
  const found = {};
  for (const line of textOf(path).split(/\r?\n/)) {
    const f = parseFound(line);
    if (f && f.kind === "P" && ELEMENTS[f.name] && !found[f.name]) found[f.name] = f;
  }
  const rows = [];
  for (const name of Object.keys(ELEMENTS)) {
    if (name === "EMB") continue;
    const f = found[name];
    if (!f) {
      rows.push({ name: name, found: false });
      continue;
    }
    const model = f.jd === null ? null : radecOfDate(name, f.jd);
    rows.push({
      name: name,
      found: true,
      ephemeris: f.ephemeris,
      ra_hours: Math.round(f.ra * 1e5) / 1e5,
      dec_degrees: Math.round(f.dec * 1e4) / 1e4,
      error_degrees: model ? Math.round(separation(f.ra, f.dec, model[0], model[1]) * 1e4) / 1e4 : null,
    });
  }
  return { planets: rows };
}

function searchResult(path) {
  for (const line of textOf(path).split(/\r?\n/)) {
    const f = parseFound(line);
    if (f) return { found: f };
  }
  return { found: null };
}

function separationOf(ra1, de1, ra2, de2) {
  return { degrees: Math.round(separation(+ra1, +de1, +ra2, +de2) * 1e4) / 1e4 };
}

function fits(path, ra, dec) {
  const b = bytesOf(path, 2880 * 12);
  const attrs = ObjC.deepUnwrap($.NSFileManager.defaultManager.attributesOfItemAtPathError(path, null));
  const out = { bytes: attrs ? attrs.NSFileSize : null };
  for (let i = 0; i + 80 <= b.length; i += 80) {
    let card = "";
    for (let k = 0; k < 80; k++) card += String.fromCharCode(b[i + k]);
    const key = card.slice(0, 8).trim();
    if (key === "END") break;
    if (card[8] !== "=") continue;
    let value = card.slice(10).split("/")[0].trim();
    if (value.startsWith("'")) value = value.replace(/^'|'\s*$/g, "").trim();
    out[key] = value;
  }
  if (ra !== undefined && out.CRVAL1 !== undefined && out.CRVAL2 !== undefined) {
    const c1 = parseFloat(String(out.CRVAL1).replace("D", "E"));
    const c2 = parseFloat(String(out.CRVAL2).replace("D", "E"));
    out.offset_degrees = Math.round(separation(c1 / 15, c2, +ra / 15, +dec) * 1e4) / 1e4;
  }
  return out;
}

function report(dir) {
  const fm = $.NSFileManager.defaultManager;
  const names = ObjC.deepUnwrap(fm.contentsOfDirectoryAtPathError(dir, null)) || [];
  const checks = [];
  for (const file of names.sort()) {
    if (!file.endsWith(".status")) continue;
    const name = file.slice(0, -7);
    const status = textOf(dir + "/" + file).trim();
    let detail = "";
    try {
      detail = textOf(dir + "/" + name + ".detail").trim();
    } catch (e) {
      detail = "";
    }
    checks.push({
      name: name,
      result: status === "pass" ? "pass" : "fail",
      detail: detail.slice(0, 1800),
    });
  }
  return { schema_version: 1, checks: checks };
}

function run(argv) {
  const cmd = argv[0];
  let result;
  try {
    if (cmd === "bmp") result = bmpStats(argv[1]);
    else if (cmd === "diff") result = bmpDiff(argv[1], argv[2]);
    else if (cmd === "centre") result = centre(argv[1], +argv[2]);
    else if (cmd === "png") result = pngInfo(argv[1]);
    else if (cmd === "windows") result = windows(argv[1]);
    else if (cmd === "dialogs") result = dialogs(argv[1]);
    else if (cmd === "planets") result = planets(argv[1]);
    else if (cmd === "search") result = searchResult(argv[1]);
    else if (cmd === "separation") result = separationOf(argv[1], argv[2], argv[3], argv[4]);
    else if (cmd === "fits") result = fits(argv[1], argv[2], argv[3]);
    else if (cmd === "report") result = report(argv[1]);
    else throw new Error("unknown command " + cmd);
    result.ok = true;
  } catch (e) {
    result = { ok: false, error: String(e && e.message ? e.message : e) };
  }
  return JSON.stringify(result);
}
