import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const OUT_PATH = path.join(ROOT, 'assets', 'data', 'news_fallback.json');

const ENDPOINTS = {
  es: 'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=es&region=mx&limit=25',
  pt: 'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=pt&region=br&limit=25',
  en: 'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=en&region=us&limit=25',
};

function dedupeArticles(rawArticles = [], cap = 16) {
  const seen = new Set();
  const out = [];
  for (const a of rawArticles) {
    const key = (a.headline || '').toLowerCase().replace(/[^a-z0-9áéíóúñãõâêôç]+/g, ' ').trim();
    if (!key || seen.has(key)) continue;
    seen.add(key);
    out.push(a);
    if (out.length >= cap) break;
  }
  return out;
}

async function main() {
  const payload = {};
  for (const [lang, url] of Object.entries(ENDPOINTS)) {
    const res = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' } });
    if (!res.ok) throw new Error(`HTTP ${res.status} for ${url}`);
    const data = await res.json();
    const cleaned = dedupeArticles(data.articles || [], 16);
    payload[lang] = cleaned;
    console.log(`Fetched ${cleaned.length} fallback ${lang.toUpperCase()} news articles.`);
  }
  payload.savedAt = new Date().toISOString();
  await fs.writeFile(OUT_PATH, JSON.stringify(payload, null, 2) + '\n', 'utf8');
  console.log(`Wrote ${OUT_PATH}`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
