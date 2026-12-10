import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const OUT_PATH = path.join(ROOT, 'assets', 'data', 'news_fallback.json');

const CANONICAL_ENDPOINT =
  'https://site.api.espn.com/apis/site/v2/sports/mma/ufc/news?lang=en&region=us&limit=25';

const NON_MMA_LEAGUES = new Set([
  'nfl', 'nba', 'mlb', 'nhl', 'mls', 'ncaa football',
  "ncaa men's basketball", "ncaa women's basketball", 'wnba',
  'soccer', 'golf', 'pga tour', 'tennis', 'f1', 'formula 1',
  'nascar', 'cricket', 'rugby', 'boxing',
]);
const NON_MMA_URL_PATHS = [
  '/espn/betting/', '/nfl/', '/nba/', '/mlb/', '/nhl/',
  '/soccer/', '/college-football/', '/mens-college-basketball/',
  '/womens-college-basketball/', '/golf/', '/tennis/', '/f1/', '/boxing/',
];
const MMA_KEYWORDS = [
  'ufc', 'mma', 'pfl', 'bellator', 'octagon', 'dana white', 'bmf',
  'fight night', 'knockout', 'submission', 'strawweight', 'flyweight',
  'bantamweight', 'featherweight', 'lightweight', 'welterweight',
  'middleweight', 'light heavyweight', 'heavyweight', 'mixed martial',
];

function isStrictMmaArticle(a) {
  const url = String(a?.links?.web?.href || '').toLowerCase();
  const hasMmaUrl = url.includes('/mma/') || url.includes('/ufc/');
  if (!hasMmaUrl && NON_MMA_URL_PATHS.some((p) => url.includes(p))) {
    return false;
  }
  const head = String(a?.headline || '').toLowerCase();
  const desc = String(a?.description || '').toLowerCase();
  const body = `${head} ${desc}`;
  const cats = Array.isArray(a?.categories) ? a.categories : [];
  const nonMma = new Set();
  let hasMmaLeague = false;
  for (const c of cats) {
    const cType = String(c?.type || '').toLowerCase();
    const cDesc = String(c?.description || '').trim().toLowerCase();
    if (cDesc === 'ufc' || cDesc === 'mma' || cDesc === 'professional fighters league') {
      hasMmaLeague = true;
    } else if (cType === 'league' && NON_MMA_LEAGUES.has(cDesc)) {
      nonMma.add(cDesc);
    }
  }
  const hasExplicitHead = head.includes('ufc') || head.includes('mma');
  if (nonMma.size >= 2 && !hasExplicitHead) return false;
  if (hasMmaUrl) return true;
  if (hasMmaLeague && nonMma.size === 0) return true;
  return MMA_KEYWORDS.some((kw) => body.includes(kw));
}

function dedupeArticles(rawArticles = [], cap = 16) {
  const seen = new Set();
  const out = [];
  for (const a of rawArticles) {
    if (!isStrictMmaArticle(a)) continue;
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
