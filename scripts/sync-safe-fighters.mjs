import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const FIGHTERS_PATH = path.join(ROOT, 'assets', 'data', 'fighters.json');
const ATTRIBUTIONS_PATH = path.join(ROOT, 'assets', 'data', 'attributions.json');
const ASSETS_DIR = path.join(ROOT, 'assets', 'fighters');
const RAW_TMP_DIR = path.join(ASSETS_DIR, '_raw');

const USER_AGENT =
  'MMAQuizNewsApp/2.0 (https://github.com/Joseph-Pajuelo/MMA-APP; josephpajuelo886@gmail.com)';

function stripHtml(value = '') {
  return value.replace(/<[^>]*>/g, '').replace(/\s+/g, ' ').trim();
}

function normalizeNameTokens(value = '') {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .split(/\s+/)
    .filter((t) => t.length >= 2);
}

function isFreeLicense(licenseShortName = '') {
  const n = licenseShortName.toLowerCase();
  if (!n) return false;
  if (n.includes('non-free') || n.includes('fair use') || n.includes('copyrighted')) {
    return false;
  }
  return n.includes('cc') || n.includes('public domain') || n.startsWith('pd');
}

function chunk(arr, size) {
  const out = [];
  for (let i = 0; i < arr.length; i += size) out.push(arr.slice(i, i + size));
  return out;
}

async function fetchWithRetry(url, attempt = 0) {
  const res = await fetch(url, {
    headers: { 'User-Agent': USER_AGENT, Accept: 'application/json,image/*' },
  });
  if ((res.status === 429 || res.status >= 500) && attempt < 4) {
    const retryAfter = Number(res.headers.get('retry-after')) || (attempt + 1) * 2;
    await new Promise((r) => setTimeout(r, retryAfter * 1000));
    return fetchWithRetry(url, attempt + 1);
  }
  if (!res.ok) {
    throw new Error(`HTTP ${res.status} for ${url}`);
  }
  return res;
}

async function batchFetchPageImages(titles) {
  const resultByTitle = new Map();
  for (const batch of chunk(titles, 45)) {
    const url =
      'https://en.wikipedia.org/w/api.php?' +
      new URLSearchParams({
        action: 'query',
        format: 'json',
        formatversion: '2',
        redirects: '1',
        titles: batch.join('|'),
        prop: 'pageimages',
        piprop: 'name|thumbnail',
        pithumbsize: '320',
        pilicense: 'free',
      });
    const res = await fetchWithRetry(url);
    const data = await res.json();

    const normalizedMap = new Map();
    for (const n of data?.query?.normalized || []) normalizedMap.set(n.from, n.to);
    const redirectMap = new Map();
    for (const r of data?.query?.redirects || []) redirectMap.set(r.from, r.to);

    const pageByTitle = new Map();
    for (const page of data?.query?.pages || []) {
      pageByTitle.set(page.title, page);
    }

    for (const orig of batch) {
      let cur = normalizedMap.get(orig) || orig;
      cur = redirectMap.get(cur) || cur;
      const page = pageByTitle.get(cur);
      if (page?.pageimage && page?.thumbnail?.source) {
        resultByTitle.set(orig, {
          fileName: page.pageimage,
          thumbUrl: page.thumbnail.source,
        });
      }
    }
    await new Promise((r) => setTimeout(r, 400));
  }
  return resultByTitle;
}

async function batchFetchFileLicenses(fileNames) {
  const infoByFile = new Map();
  const unique = [...new Set(fileNames)];
  for (const batch of chunk(unique, 45)) {
    const url =
      'https://commons.wikimedia.org/w/api.php?' +
      new URLSearchParams({
        action: 'query',
        format: 'json',
        formatversion: '2',
        titles: batch.map((f) => `File:${f}`).join('|'),
        prop: 'imageinfo',
        iiprop: 'extmetadata|url',
      });
    const res = await fetchWithRetry(url);
    const data = await res.json();

    const normalizedMap = new Map();
    for (const n of data?.query?.normalized || []) normalizedMap.set(n.from, n.to);

    const pageByTitle = new Map();
    for (const page of data?.query?.pages || []) {
      pageByTitle.set(page.title, page);
    }

    for (const fileName of batch) {
      const key = `File:${fileName}`;
      const norm = normalizedMap.get(key) || key;
      const page = pageByTitle.get(norm) || pageByTitle.get(key.replace(/_/g, ' '));
      const imageInfo = page?.imageinfo?.[0];
      const meta = imageInfo?.extmetadata;
      if (!meta) continue;
      const license = stripHtml(meta.LicenseShortName?.value || '');
      if (!isFreeLicense(license)) continue;
      const author = stripHtml(
        meta.Artist?.value || meta.Credit?.value || 'Wikimedia Commons Contributor'
      );
      const sourceUrl =
        imageInfo.descriptionurl ||
        `https://commons.wikimedia.org/wiki/File:${encodeURIComponent(fileName)}`;
      infoByFile.set(fileName, { author, license, sourceUrl });
    }
    await new Promise((r) => setTimeout(r, 400));
  }
  return infoByFile;
}

async function fallbackSearchCommons(fighterName) {
  const searchUrl =
    'https://commons.wikimedia.org/w/api.php?' +
    new URLSearchParams({
      action: 'query',
      format: 'json',
      formatversion: '2',
      generator: 'search',
      gsrsearch: `filetype:bitmap ${fighterName}`,
      gsrnamespace: '6',
      gsrlimit: '5',
      prop: 'imageinfo',
      iiprop: 'extmetadata|url',
      iiurlwidth: '320',
    });

  const res = await fetchWithRetry(searchUrl);
  const data = await res.json();
  const pages = (data?.query?.pages || []).sort((a, b) => (a.index || 0) - (b.index || 0));

  const tokens = normalizeNameTokens(fighterName);
  const firstToken = tokens[0] || '';
  const lastToken = tokens[tokens.length - 1] || '';

  for (const page of pages) {
    const info = page?.imageinfo?.[0];
    const meta = info?.extmetadata;
    const thumbUrl = info?.thumburl || info?.url;
    if (!meta || !thumbUrl) continue;

    const lowerUrl = thumbUrl.toLowerCase();
    if ((lowerUrl.endsWith('.svg') || lowerUrl.endsWith('.gif')) && !info?.thumburl) {
      continue;
    }

    const titleNorm = normalizeNameTokens(page.title || '').join(' ');
    if (tokens.length >= 2 && (!titleNorm.includes(firstToken) || !titleNorm.includes(lastToken))) {
      continue;
    }

    const license = stripHtml(meta.LicenseShortName?.value || '');
    if (!isFreeLicense(license)) continue;

    const author = stripHtml(
      meta.Artist?.value || meta.Credit?.value || 'Wikimedia Commons Contributor'
    );
    const sourceUrl =
      info.descriptionurl ||
      `https://commons.wikimedia.org/wiki/${encodeURIComponent(page.title)}`;
    return { thumbUrl, author, license, sourceUrl };
  }
  return null;
}

async function mapConcurrent(items, limit, worker) {
  const results = new Array(items.length);
  let nextIdx = 0;

  async function runWorker() {
    while (true) {
      const i = nextIdx++;
      if (i >= items.length) break;
      results[i] = await worker(items[i], i);
    }
  }

  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, () => runWorker()));
  return results;
}

async function main() {
  await fs.rm(RAW_TMP_DIR, { recursive: true, force: true });
  await fs.mkdir(RAW_TMP_DIR, { recursive: true });

  const rawFighters = JSON.parse(await fs.readFile(FIGHTERS_PATH, 'utf8'));
  const wikiTitles = rawFighters.map((f) => f.wikiTitle || f.name);

  console.log(`Querying Wikipedia free pageimages for ${rawFighters.length} fighters...`);
  const pageImages = await batchFetchPageImages(wikiTitles);
  console.log(`Found ${pageImages.size} Wikipedia free portraits. Checking Commons licenses...`);

  const licenseMap = await batchFetchFileLicenses(
    [...pageImages.values()].map((p) => p.fileName)
  );
  console.log(`Verified ${licenseMap.size} primary CC/PD licenses. Searching fallbacks & downloading...`);

  const resolved = await mapConcurrent(rawFighters, 4, async (fighter) => {
    const wikiKey = fighter.wikiTitle || fighter.name;
    let candidate = pageImages.get(wikiKey);
    let licenseInfo = candidate ? licenseMap.get(candidate.fileName) : null;

    if (!candidate || !licenseInfo) {
      try {
        const fb = await fallbackSearchCommons(fighter.name);
        if (fb) {
          candidate = { fileName: fighter.name, thumbUrl: fb.thumbUrl };
          licenseInfo = { author: fb.author, license: fb.license, sourceUrl: fb.sourceUrl };
        }
      } catch (err) {
        console.log(`! Fallback failed for ${fighter.name}: ${err.message}`);
      }
    }

    if (candidate && licenseInfo) {
      const urlPath = new URL(candidate.thumbUrl).pathname.toLowerCase();
      const ext = urlPath.endsWith('.png') ? '.png' : '.jpg';
      const rawPath = path.join(RAW_TMP_DIR, `${fighter.id}${ext}`);
      try {
        const imgRes = await fetchWithRetry(candidate.thumbUrl);
        const buf = Buffer.from(await imgRes.arrayBuffer());
        if (buf.length > 1024) {
          await fs.writeFile(rawPath, buf);
          return {
            fighter: {
              ...fighter,
              image: {
                type: 'wikimedia',
                style: 'portrait',
                assetKey: `${fighter.id}.webp`,
                author: licenseInfo.author,
                license: licenseInfo.license,
                sourceUrl: licenseInfo.sourceUrl,
              },
            },
            attribution: {
              fighterId: fighter.id,
              fighterName: fighter.name,
              author: licenseInfo.author,
              license: licenseInfo.license,
              sourceUrl: licenseInfo.sourceUrl,
            },
          };
        }
      } catch (err) {
        console.log(`! Download failed for ${fighter.name}: ${err.message}`);
      }
    }

    return {
      fighter: {
        ...fighter,
        image: {
          type: 'stylized',
          style: 'stylized',
        },
      },
      attribution: null,
    };
  });

  const enriched = resolved.map((r) => r.fighter);
  const attributions = resolved.map((r) => r.attribution).filter(Boolean);

  await fs.writeFile(FIGHTERS_PATH, JSON.stringify(enriched, null, 2) + '\n', 'utf8');
  await fs.writeFile(ATTRIBUTIONS_PATH, JSON.stringify(attributions, null, 2) + '\n', 'utf8');

  console.log(
    `Downloaded ${attributions.length}/${enriched.length} verified CC/PD images into assets/fighters/_raw.`
  );
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
