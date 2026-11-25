import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const FIGHTERS_PATH = path.join(ROOT, 'assets', 'data', 'fighters.json');
const ATTRIBUTIONS_PATH = path.join(ROOT, 'assets', 'data', 'attributions.json');
const ASSETS_DIR = path.join(ROOT, 'assets', 'fighters');
const RAW_DIR = path.join(ASSETS_DIR, '_stance_raw');
const MANIFEST_PATH = path.join(ASSETS_DIR, '_stance_manifest.json');

const HEADERS = {
  'User-Agent': 'Mozilla/5.0',
};

function normalizeImgUrl(raw) {
  if (!raw) return null;
  let url = raw.replace(/&amp;/g, '&').trim();
  if (url.startsWith('//')) url = `https:${url}`;
  if (url.startsWith('/')) url = `https://www.ufc.com${url}`;
  if (!url.startsWith('http')) return null;
  if (url.toLowerCase().includes('no-profile-image')) return null;
  return url;
}

function extractImageFromHtml(html) {
  const fullMatches = html.match(
    /(?:https?:\/\/[^\s"'<>\\]+)?\/[^\s"'<>\\]*athlete_bio_full_body[^\s"'<>\\]+/g
  );
  if (fullMatches && fullMatches.length > 0) {
    for (const m of fullMatches) {
      const normalized = normalizeImgUrl(m);
      if (normalized) return { url: normalized, style: 'full_body' };
    }
  }

  const headMatches = html.match(
    /(?:https?:\/\/[^\s"'<>\\]+)?\/[^\s"'<>\\]*event_results_athlete_headshot[^\s"'<>\\]+/g
  );
  if (headMatches && headMatches.length > 0) {
    for (const m of headMatches) {
      const normalized = normalizeImgUrl(m);
      if (normalized) return { url: normalized, style: 'portrait' };
    }
  }

  return null;
}

async function fetchWithRetry(url, attempt = 0) {
  const res = await fetch(url, { headers: HEADERS });
  if ((res.status === 429 || res.status >= 500) && attempt < 3) {
    await new Promise((r) => setTimeout(r, (attempt + 1) * 1200));
    return fetchWithRetry(url, attempt + 1);
  }
  return res;
}

async function mapConcurrent(items, limit, worker) {
  const results = new Array(items.length);
  let nextIdx = 0;
  async function run() {
    while (true) {
      const i = nextIdx++;
      if (i >= items.length) break;
      results[i] = await worker(items[i], i);
    }
  }
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, () => run()));
  return results;
}

async function downloadPhase() {
  await fs.rm(RAW_DIR, { recursive: true, force: true });
  await fs.mkdir(RAW_DIR, { recursive: true });

  const fighters = JSON.parse(await fs.readFile(FIGHTERS_PATH, 'utf8'));
  const manifest = {};
  let fullBodyCount = 0;
  let headshotCount = 0;
  let missCount = 0;

  console.log(`Fetching UFC combat-stance images for ${fighters.length} fighters...`);
  await mapConcurrent(fighters, 8, async (fighter) => {
    const slug = fighter.id;
    const pageUrl = `https://www.ufc.com/athlete/${slug}`;
    try {
      const res = await fetchWithRetry(pageUrl);
      if (!res.ok) {
        missCount += 1;
        return;
      }
      const html = await res.text();
      const found = extractImageFromHtml(html);
      if (!found) {
        missCount += 1;
        return;
      }
      const imgRes = await fetchWithRetry(found.url);
      if (!imgRes.ok) {
        missCount += 1;
        return;
      }
      const buf = Buffer.from(await imgRes.arrayBuffer());
      if (buf.length < 1500) {
        missCount += 1;
        return;
      }
      const extMatch = new URL(found.url).pathname.toLowerCase().match(/\.(png|jpg|jpeg|webp)$/);
      const ext = extMatch ? `.${extMatch[1]}` : '.png';
      await fs.writeFile(path.join(RAW_DIR, `${slug}${ext}`), buf);
      manifest[slug] = { style: found.style, sourceUrl: pageUrl };
      if (found.style === 'full_body') fullBodyCount += 1;
      else headshotCount += 1;
    } catch {
      missCount += 1;
    }
  });

  await fs.writeFile(MANIFEST_PATH, JSON.stringify(manifest, null, 2) + '\n', 'utf8');
  console.log(
    `Downloaded ${fullBodyCount + headshotCount}/${fighters.length} raw UFC stance/headshot images (full_body=${fullBodyCount}, headshot=${headshotCount}, missed=${missCount}).`
  );
}

async function applyPhase() {
  const fighters = JSON.parse(await fs.readFile(FIGHTERS_PATH, 'utf8'));
  const existingAttrs = JSON.parse(await fs.readFile(ATTRIBUTIONS_PATH, 'utf8'));
  const existingAttrById = new Map(existingAttrs.map((a) => [a.fighterId, a]));
  const manifest = JSON.parse(await fs.readFile(MANIFEST_PATH, 'utf8'));

  const updatedFighters = [];
  const updatedAttrs = [];
  let ufcCount = 0;
  let preservedWikiCount = 0;
  let stylizedCount = 0;

  for (const fighter of fighters) {
    const webpPath = path.join(ASSETS_DIR, `${fighter.id}.webp`);
    let hasWebp = false;
    try {
      const st = await fs.stat(webpPath);
      hasWebp = st.size > 500;
    } catch {}

    const entry = manifest[fighter.id];
    if (entry && hasWebp) {
      ufcCount += 1;
      const sourceUrl = entry.sourceUrl || `https://www.ufc.com/athlete/${fighter.id}`;
      updatedFighters.push({
        ...fighter,
        image: {
          type: 'ufc_stance',
          style: entry.style,
          assetKey: `${fighter.id}.webp`,
          author: 'UFC Athlete Roster',
          license: 'Official Athlete Render',
          sourceUrl,
        },
      });
      updatedAttrs.push({
        fighterId: fighter.id,
        fighterName: fighter.name,
        author: 'UFC Athlete Roster',
        license: 'Official Athlete Render',
        sourceUrl,
      });
    } else if (hasWebp && fighter.image?.assetKey) {
      preservedWikiCount += 1;
      updatedFighters.push(fighter);
      const prevAttr = existingAttrById.get(fighter.id);
      if (prevAttr) {
        updatedAttrs.push(prevAttr);
      } else if (fighter.image.sourceUrl) {
        updatedAttrs.push({
          fighterId: fighter.id,
          fighterName: fighter.name,
          author: fighter.image.author || 'Wikimedia Commons Contributor',
          license: fighter.image.license || 'CC',
          sourceUrl: fighter.image.sourceUrl,
        });
      }
    } else {
      stylizedCount += 1;
      updatedFighters.push({
        ...fighter,
        image: { type: 'stylized', style: 'stylized' },
      });
    }
  }

  await fs.writeFile(FIGHTERS_PATH, JSON.stringify(updatedFighters, null, 2) + '\n', 'utf8');
  await fs.writeFile(ATTRIBUTIONS_PATH, JSON.stringify(updatedAttrs, null, 2) + '\n', 'utf8');
  await fs.rm(RAW_DIR, { recursive: true, force: true });
  await fs.rm(MANIFEST_PATH, { force: true });

  console.log(
    `Applied fighters.json & attributions.json: ufc_stance=${ufcCount}, preserved_wikimedia=${preservedWikiCount}, stylized=${stylizedCount}, total_with_webp=${ufcCount + preservedWikiCount}/${updatedFighters.length}`
  );
}

const mode = process.argv.includes('--apply') ? 'apply' : 'download';
if (mode === 'apply') {
  applyPhase().catch((err) => {
    console.error(err);
    process.exit(1);
  });
} else {
  downloadPhase().catch((err) => {
    console.error(err);
    process.exit(1);
  });
}
