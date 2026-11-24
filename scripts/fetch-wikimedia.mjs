import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const RAW_PATH = path.join(ROOT, 'assets', 'data', 'fighters.raw.json');
const OUT_DATA_PATH = path.join(ROOT, 'assets', 'data', 'fighters.json');
const OUT_ATTRIBUTIONS_PATH = path.join(ROOT, 'assets', 'data', 'attributions.json');
const ASSETS_DIR = path.join(ROOT, 'assets', 'fighters');

const USER_AGENT =
  'OctaPlayMMAGames/2.0 (https://github.com/octaplay-mma; contact@octaplay.app)';

const DIVISION_WEIGHT_LB = {
  Strawweight: '115 lb',
  Flyweight: '125 lb',
  Bantamweight: '135 lb',
  Featherweight: '145 lb',
  Lightweight: '155 lb',
  Welterweight: '170 lb',
  Middleweight: '185 lb',
  'Light Heavyweight': '205 lb',
  Heavyweight: '265 lb',
};

function stripHtml(value = '') {
  return value.replace(/<[^>]*>/g, '').replace(/\s+/g, ' ').trim();
}

function isFreeLicense(licenseShortName = '') {
  const normalized = licenseShortName.toLowerCase();
  return (
    normalized.includes('cc') ||
    normalized.includes('public domain') ||
    normalized.startsWith('pd')
  );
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
  if (res.status === 429 && attempt < 4) {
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
        pithumbsize: '400',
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
    await new Promise((r) => setTimeout(r, 700));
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
    await new Promise((r) => setTimeout(r, 700));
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
      gsrlimit: '4',
      prop: 'imageinfo',
      iiprop: 'extmetadata|url',
      iiurlwidth: '400',
    });

  const res = await fetchWithRetry(searchUrl);
  const data = await res.json();
  const pages = (data?.query?.pages || []).sort((a, b) => (a.index || 0) - (b.index || 0));

  for (const page of pages) {
    const info = page?.imageinfo?.[0];
    const meta = info?.extmetadata;
    const thumbUrl = info?.thumburl || info?.url;
    if (!meta || !thumbUrl) continue;
    const lowerUrl = thumbUrl.toLowerCase();
    if (lowerUrl.endsWith('.svg') || lowerUrl.endsWith('.gif') || lowerUrl.endsWith('.webp')) {
      // prefer standard raster jpg/png thumbnails from Commons
      if (!info?.thumburl) continue;
    }
    const titleLower = (page.title || '').toLowerCase();
    const firstToken = fighterName.toLowerCase().split(/\s+/)[0];
    const lastToken = fighterName.toLowerCase().split(/\s+/).slice(-1)[0];
    if (!titleLower.includes(lastToken) && !titleLower.includes(firstToken)) {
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

function validateAndNormalizeFighter(fighter) {
  const wins = Number(fighter.wins);
  const losses = Number(fighter.losses);
  const draws = Number(fighter.draws ?? 0);
  const koWins = Number(fighter.koWins);
  const subWins = Number(fighter.subWins);
  const decWins = wins - koWins - subWins;

  if (decWins < 0) {
    throw new Error(`Invalid wins math for ${fighter.id}: ko(${koWins}) + sub(${subWins}) > wins(${wins})`);
  }
  if (fighter.reachCm < 150) {
    throw new Error(`Invalid reachCm for ${fighter.id}: ${fighter.reachCm}`);
  }

  const finishRatePct = Math.round(((koWins + subWins) / Math.max(1, wins)) * 100);
  const totalFights = wins + losses + draws;
  const divisionWeightLb = fighter.divisionWeightLb || DIVISION_WEIGHT_LB[fighter.division];

  return {
    ...fighter,
    draws,
    decWins,
    finishRatePct,
    totalFights,
    divisionWeightLb,
    isDoubleChamp: Boolean(fighter.isDoubleChamp),
  };
}

async function main() {
  await fs.mkdir(ASSETS_DIR, { recursive: true });
  const rawFighters = JSON.parse(await fs.readFile(RAW_PATH, 'utf8')).map(
    validateAndNormalizeFighter
  );

  console.log(`Querying Wikipedia pageimages in batch for ${rawFighters.length} fighters...`);
  const pageImages = await batchFetchPageImages(rawFighters.map((f) => f.wikiTitle));
  console.log(`Found ${pageImages.size} candidate free portraits. Verifying CC licenses on Commons...`);

  const licenseMap = await batchFetchFileLicenses(
    [...pageImages.values()].map((p) => p.fileName)
  );
  console.log(`Verified ${licenseMap.size} primary CC/PD licenses. Checking fallbacks & downloading...`);

  const enriched = [];
  const attributions = [];

  for (const fighter of rawFighters) {
    let candidate = pageImages.get(fighter.wikiTitle);
    let licenseInfo = candidate ? licenseMap.get(candidate.fileName) : null;

    if (!candidate || !licenseInfo) {
      try {
        const fb = await fallbackSearchCommons(fighter.name);
        if (fb) {
          candidate = { fileName: fighter.name, thumbUrl: fb.thumbUrl };
          licenseInfo = { author: fb.author, license: fb.license, sourceUrl: fb.sourceUrl };
          console.log(`↺ Fallback Commons hit for ${fighter.name} (${fb.license})`);
        }
        await new Promise((r) => setTimeout(r, 450));
      } catch (err) {
        console.log(`! Fallback search failed for ${fighter.name}: ${err.message}`);
      }
    }

    if (candidate && licenseInfo) {
      const urlPath = new URL(candidate.thumbUrl).pathname.toLowerCase();
      const ext = urlPath.endsWith('.png') ? '.png' : '.jpg';
      const assetKey = `${fighter.id}${ext}`;
      const destPath = path.join(ASSETS_DIR, assetKey);

      try {
        let exists = false;
        try {
          const stat = await fs.stat(destPath);
          exists = stat.size > 1024;
        } catch {}

        if (!exists) {
          const imgRes = await fetchWithRetry(candidate.thumbUrl);
          const buf = Buffer.from(await imgRes.arrayBuffer());
          await fs.writeFile(destPath, buf);
          await new Promise((r) => setTimeout(r, 500));
        }

        enriched.push({
          ...fighter,
          image: {
            type: 'wikimedia',
            assetKey,
            author: licenseInfo.author,
            license: licenseInfo.license,
            sourceUrl: licenseInfo.sourceUrl,
          },
        });
        attributions.push({
          fighterId: fighter.id,
          fighterName: fighter.name,
          author: licenseInfo.author,
          license: licenseInfo.license,
          sourceUrl: licenseInfo.sourceUrl,
        });
        console.log(`✓ ${fighter.name} -> ${assetKey} (${licenseInfo.license})`);
        continue;
      } catch (err) {
        console.log(`! ${fighter.name} download failed (${err.message}), using stylized fallback`);
      }
    } else {
      console.log(`• ${fighter.name} -> stylized fallback`);
    }

    enriched.push({
      ...fighter,
      image: { type: 'stylized' },
    });
  }

  await fs.writeFile(OUT_DATA_PATH, JSON.stringify(enriched, null, 2) + '\n', 'utf8');
  await fs.writeFile(OUT_ATTRIBUTIONS_PATH, JSON.stringify(attributions, null, 2) + '\n', 'utf8');

  console.log(`\nDone! ${attributions.length}/${enriched.length} fighters have verified CC Wikimedia photos.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
