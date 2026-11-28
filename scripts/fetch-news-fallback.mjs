import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const OUT_PATH = path.join(ROOT, 'assets', 'data', 'news_fallback.json');

const CANONICAL_ENDPOINT =
  'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=en&region=us&limit=25';

function dedupeArticles(rawArticles = [], cap = 16) {
  const seen = new Set();
  const out = [];
  for (const a of rawArticles) {
    const key = (a.headline || '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
    if (!key || seen.has(key)) continue;
    seen.add(key);
    out.push(a);
    if (out.length >= cap) break;
  }
  return out;
}

async function translateText(text, targetLang) {
  const clean = (text || '').trim();
  if (!clean || targetLang === 'en') return clean;
  const url =
    'https://translate.googleapis.com/translate_a/single?' +
    new URLSearchParams({
      client: 'gtx',
      sl: 'en',
      tl: targetLang,
      dt: 't',
      q: clean,
    });
  try {
    const res = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' } });
    if (!res.ok) return clean;
    const data = await res.json();
    const out = (data?.[0] || []).map((chunk) => chunk?.[0] || '').join('').trim();
    return out || clean;
  } catch {
    return clean;
  }
}

async function main() {
  const res = await fetch(CANONICAL_ENDPOINT, { headers: { 'User-Agent': 'Mozilla/5.0' } });
  if (!res.ok) throw new Error(`HTTP ${res.status} for ${CANONICAL_ENDPOINT}`);
  const data = await res.json();
  const canonical = dedupeArticles(data.articles || [], 16);

  const enriched = [];
  for (const article of canonical) {
    const h = (article.headline || '').trim();
    const d = (article.description || '').trim();
    const [headlineEs, descriptionEs, headlinePt, descriptionPt] = await Promise.all([
      translateText(h, 'es'),
      translateText(d, 'es'),
      translateText(h, 'pt'),
      translateText(d, 'pt'),
    ]);
    enriched.push({
      ...article,
      headlineEs,
      descriptionEs,
      headlinePt,
      descriptionPt,
    });
    await new Promise((r) => setTimeout(r, 120));
  }

  const payload = {
    savedAt: new Date().toISOString(),
    articles: enriched,
  };
  await fs.writeFile(OUT_PATH, JSON.stringify(payload, null, 2) + '\n', 'utf8');
  console.log(`Saved ${enriched.length} canonical news articles with ES & PT translations -> ${OUT_PATH}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
