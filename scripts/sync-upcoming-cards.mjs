import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const FIGHTERS_PATH = path.join(ROOT, 'assets', 'data', 'fighters.json');
const ASSETS_CARDS_PATH = path.join(ROOT, 'assets', 'data', 'upcoming_cards.json');
const DOCS_CARDS_PATH = path.join(ROOT, 'docs', 'data', 'upcoming_cards.json');
const DOCS_META_PATH = path.join(ROOT, 'docs', 'data', 'sync_meta.json');

const MONTHS_ES = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
const MONTHS_EN = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

const ALIAS_TO_ID = {
  'sharabutdin magomedov': 'shara-magomedov',
  'shara magomedov': 'shara-magomedov',
  'mairon santos': 'mairon-santos-alves',
  'bruno silva': 'bruno-korea-0',
  'carlos prates': 'carlos-prates',
};

function normName(s) {
  return String(s || '')
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();
}

function fmtYmd(date) {
  const y = date.getUTCFullYear();
  const m = String(date.getUTCMonth() + 1).padStart(2, '0');
  const d = String(date.getUTCDate()).padStart(2, '0');
  return `${y}${m}${d}`;
}

function normalizeAmerican(val, fallback) {
  let n = null;
  if (typeof val === 'number' && Number.isFinite(val)) {
    n = Math.round(val);
  } else if (typeof val === 'string') {
    const cleaned = val.trim().replace(/^\+/, '');
    if (/^-?\d+$/.test(cleaned)) {
      n = parseInt(cleaned, 10);
    }
  }
  if (n !== null && (n <= -100 || n >= 100)) {
    return n;
  }
  return fallback;
}

function extractRefId(ref) {
  if (!ref || typeof ref !== 'string') return null;
  const match = ref.match(/\/athletes\/(\d+)/);
  return match ? match[1] : null;
}

function americanToImplied(american) {
  if (american >= 100) return 100 / (american + 100);
  if (american <= -100) return Math.abs(american) / (Math.abs(american) + 100);
  return 0.5;
}

function probToAmerican(prob) {
  const p = Math.min(0.88, Math.max(0.03, prob));
  if (p >= 0.5) {
    const raw = -Math.round((p / (1 - p)) * 100);
    return Math.min(-105, raw);
  }
  const raw = Math.round(((1 - p) / p) * 100);
  return Math.max(105, Math.min(2400, raw));
}

function deriveMethodOdds(f, moneyline) {
  const mlProb = americanToImplied(moneyline);
  const wins = Math.max(1, f.wins || 1);
  const koShare = Math.max(0.12, (f.koWins || 0) / wins);
  const subShare = Math.max(0.08, (f.subWins || 0) / wins);
  const decShare = Math.max(0.15, (f.decWins || 0) / wins);
  const sum = koShare + subShare + decShare;

  const koOdds = Math.max(110, Math.min(2400, probToAmerican(mlProb * (koShare / sum))));
  const subOdds = Math.max(130, Math.min(2400, probToAmerican(mlProb * (subShare / sum))));
  const decOdds = Math.max(110, Math.min(1800, probToAmerican(mlProb * (decShare / sum))));
  return { koOdds, subOdds, decOdds };
}

function deriveStatScore(f) {
  const total = Math.max(1, f.totalFights || f.wins + f.losses + f.draws || 1);
  const winRate = (f.wins || 0) / total;
  const strikeDiff = (f.slpm || 3.5) - (f.sapm || 3.0);
  return (
    winRate * 32 +
    strikeDiff * 3.8 +
    (f.strAccPct || 46) * 0.28 +
    (f.tdDefPct || 65) * 0.22 +
    (f.tdAvg || 1.2) * 1.9 +
    (f.wasChampion ? 5.5 : 0) +
    (f.reachCm || 180) * 0.06
  );
}

function deriveBalancedMoneyline(fA, fB) {
  const diff = deriveStatScore(fA) - deriveStatScore(fB);
  const pA = Math.min(0.8, Math.max(0.2, 0.5 + diff * 0.015));
  const pB = 1 - pA;
  // ~4% vig
  return {
    oddsA: probToAmerican(Math.min(0.84, pA * 1.04)),
    oddsB: probToAmerican(Math.min(0.84, pB * 1.04)),
  };
}

function deriveLastFive(f) {
  const total = Math.max(1, (f.wins || 0) + (f.losses || 0));
  const winPct = (f.wins || 0) / total;
  if ((f.losses || 0) === 0 || winPct >= 0.88) return ['W', 'W', 'W', 'W', 'W'];
  if (winPct >= 0.72) return ['W', 'L', 'W', 'W', 'W'];
  if (winPct >= 0.58) return ['L', 'W', 'W', 'L', 'W'];
  return ['L', 'W', 'L', 'W', 'L'];
}

function formatShortTab(ev, dateIso) {
  const [, mmStr, ddStr] = dateIso.split('-');
  const mIdx = Math.max(0, Math.min(11, parseInt(mmStr, 10) - 1));
  const dd = parseInt(ddStr, 10);
  const name = ev.name || '';
  const numMatch = name.match(/UFC\s+(\d{3})/i);
  const numTag = numMatch ? ` ${numMatch[1]}` : '';

  const venue = ev.venues?.[0] || ev.competitions?.[0]?.venue || {};
  let city = venue?.address?.city || '';
  if (city.toLowerCase() === 'riyadh') {
    return {
      shortTabEs: `${dd} ${MONTHS_ES[mIdx]} • Riad${numTag}`,
      shortTabEn: `${MONTHS_EN[mIdx]} ${dd} • Riyadh${numTag}`,
    };
  }
  if (!city) {
    const colonParts = name.split(':');
    city = colonParts.length > 1 ? colonParts[1].trim().split(/\s+vs\.?\s+/i)[0] : 'UFC';
  }
  return {
    shortTabEs: `${dd} ${MONTHS_ES[mIdx]} • ${city}${numTag}`,
    shortTabEn: `${MONTHS_EN[mIdx]} ${dd} • ${city}${numTag}`,
  };
}

function translateEventTitleEs(name) {
  return String(name || 'UFC Fight Night')
    .replace(/^UFC Fight Night:/i, 'Fight Night:')
    .replace('Riyadh', 'Riad');
}

function formatVenue(ev) {
  const venue = ev.venues?.[0] || ev.competitions?.[0]?.venue;
  if (!venue) return 'UFC Arena';
  const parts = [venue.fullName, venue.address?.city, venue.address?.country].filter(Boolean);
  return parts.join(', ') || 'UFC Arena';
}

function buildMetrics(fighter, moneyline, curatedMetrics) {
  const methodFallback = deriveMethodOdds(fighter, moneyline);
  if (curatedMetrics) {
    return {
      ...curatedMetrics,
      americanOdds: moneyline,
      koOdds: normalizeAmerican(curatedMetrics.koOdds, methodFallback.koOdds),
      subOdds: normalizeAmerican(curatedMetrics.subOdds, methodFallback.subOdds),
      decOdds: normalizeAmerican(curatedMetrics.decOdds, methodFallback.decOdds),
    };
  }

  const gymEs = fighter.trainingGym
    ? `Campamento en ${fighter.trainingGym} enfocado en ${fighter.style || 'MMA integral'}.`
    : `Campamento completo de ${fighter.style || 'MMA'} con énfasis táctico en 3/5 rounds.`;
  const gymEn = fighter.trainingGym
    ? `Training camp at ${fighter.trainingGym} sharpening ${fighter.style || 'all-around MMA'}.`
    : `Full ${fighter.style || 'MMA'} fight camp tuned for distance and pace control.`;
  const rec = `${fighter.wins}-${fighter.losses}${fighter.draws > 0 ? `-${fighter.draws}` : ''}`;

  return {
    fighterId: fighter.id,
    americanOdds: moneyline,
    koOdds: methodFallback.koOdds,
    subOdds: methodFallback.subOdds,
    decOdds: methodFallback.decOdds,
    slpm: Number((fighter.slpm > 0 ? fighter.slpm : 4.1).toFixed(2)),
    strAccPct: fighter.strAccPct > 0 ? fighter.strAccPct : 47,
    sapm: Number((fighter.sapm > 0 ? fighter.sapm : 3.3).toFixed(2)),
    strDefPct: fighter.strDefPct > 0 ? fighter.strDefPct : 54,
    tdAvg: Number((fighter.tdAvg || 1.1).toFixed(2)),
    tdDefPct: fighter.tdDefPct > 0 ? fighter.tdDefPct : 66,
    avgFightTime: fighter.avgFightTime || '11:20',
    campPrepEs: gymEs,
    campPrepEn: gymEn,
    layoffEs: `Activo en la cartelera actual • Récord ${rec}`,
    layoffEn: `Active roster contender • Record ${rec}`,
    lastFightEs: `Récord profesional ${rec} (${fighter.koWins} KO, ${fighter.subWins} SUB, ${fighter.decWins} DEC).`,
    lastFightEn: `Pro record ${rec} (${fighter.koWins} KO, ${fighter.subWins} SUB, ${fighter.decWins} DEC).`,
    lastFive: deriveLastFive(fighter),
  };
}

async function fetchJsonWithTimeout(url, timeoutMs = 10000) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const res = await fetch(url, {
      headers: { 'User-Agent': 'OctaPlay-DailySync/1.0' },
      signal: controller.signal,
    });
    if (!res.ok) return null;
    return await res.json();
  } catch {
    return null;
  } finally {
    clearTimeout(timer);
  }
}

async function main() {
  const fighters = JSON.parse(await fs.readFile(FIGHTERS_PATH, 'utf8'));
  const byId = new Map(fighters.map((f) => [f.id, f]));
  const byNorm = new Map();
  const byCompact = new Map();

  for (const f of fighters) {
    const n = normName(f.name);
    if (!byNorm.has(n)) byNorm.set(n, f);
    const c = n.replace(/\s+/g, '');
    if (!byCompact.has(c)) byCompact.set(c, f);
  }

  function resolveFighter(displayName) {
    const n = normName(displayName);
    if (!n) return null;
    if (ALIAS_TO_ID[n] && byId.has(ALIAS_TO_ID[n])) {
      return byId.get(ALIAS_TO_ID[n]);
    }
    if (byNorm.has(n)) return byNorm.get(n);
    const c = n.replace(/\s+/g, '');
    if (byCompact.has(c)) return byCompact.get(c);
    return null;
  }

  let existingCards = [];
  try {
    existingCards = JSON.parse(await fs.readFile(ASSETS_CARDS_PATH, 'utf8'));
  } catch {
    existingCards = [];
  }

  const curatedEventByDate = new Map();
  const curatedBoutByPair = new Map();
  for (const ev of existingCards) {
    if (ev.dateIso) curatedEventByDate.set(ev.dateIso, ev);
    for (const b of ev.bouts || []) {
      const aId = b?.fighterA?.fighterId;
      const bId = b?.fighterB?.fighterId;
      if (aId && bId) {
        curatedBoutByPair.set([aId, bId].sort().join('__'), b);
      }
    }
  }

  const now = new Date();
  const todayIso = now.toISOString().slice(0, 10);
  const startWindow = new Date(now.getTime() - 24 * 3600 * 1000);
  const endWindow = new Date(now.getTime() + 120 * 24 * 3600 * 1000);
  const scoreboardUrl = `https://site.api.espn.com/apis/site/v2/sports/mma/ufc/scoreboard?dates=${fmtYmd(startWindow)}-${fmtYmd(endWindow)}`;

  const scoreboard = await fetchJsonWithTimeout(scoreboardUrl, 12000);
  if (!scoreboard || !Array.isArray(scoreboard.events)) {
    console.error('Failed to fetch valid ESPN UFC scoreboard payload. Keeping existing files untouched.');
    process.exit(1);
  }

  const cutoffMs = now.getTime() - 12 * 3600 * 1000;
  const upcomingRaw = scoreboard.events
    .filter((ev) => {
      if (ev?.status?.type?.completed === true) return false;
      const ms = Date.parse(ev?.date || '');
      return Number.isFinite(ms) && ms >= cutoffMs;
    })
    .sort((a, b) => Date.parse(a.date) - Date.parse(b.date));

  const syncedEvents = [];
  let totalBouts = 0;
  let liveOddsCount = 0;

  for (const ev of upcomingRaw) {
    if (syncedEvents.length >= 6) break;
    const dateIso = String(ev.date).slice(0, 10);
    const curatedEv = curatedEventByDate.get(dateIso);
    const comps = [...(ev.competitions || [])].reverse(); // Main event first

    const matchedComps = [];
    for (const comp of comps) {
      const c0 = comp?.competitors?.[0];
      const c1 = comp?.competitors?.[1];
      if (!c0 || !c1) continue;
      const f0 = resolveFighter(c0.athlete?.displayName);
      const f1 = resolveFighter(c1.athlete?.displayName);
      if (!f0 || !f1 || f0.id === f1.id) continue;
      matchedComps.push({ comp, c0, c1, f0, f1 });
      if (matchedComps.length >= 6) break;
    }

    if (matchedComps.length === 0) continue;

    // Preserve curated bout ordering within same event if curated main event exists
    const builtBouts = [];
    for (let idx = 0; idx < matchedComps.length; idx++) {
      const { comp, c0, c1, f0, f1 } = matchedComps[idx];
      const pairKey = [f0.id, f1.id].sort().join('__');
      const curatedBout = curatedBoutByPair.get(pairKey);

      // Order fighterA / fighterB consistently with curated bout when available, else c0/c1
      let fighterA = f0;
      let espnIdA = String(c0.id || '');
      let fighterB = f1;
      let espnIdB = String(c1.id || '');

      if (curatedBout && curatedBout.fighterA?.fighterId === f1.id) {
        fighterA = f1;
        espnIdA = String(c1.id || '');
        fighterB = f0;
        espnIdB = String(c0.id || '');
      }

      const curatedMetricsA =
        curatedBout?.fighterA?.fighterId === fighterA.id
          ? curatedBout.fighterA
          : curatedBout?.fighterB?.fighterId === fighterA.id
            ? curatedBout.fighterB
            : null;
      const curatedMetricsB =
        curatedBout?.fighterA?.fighterId === fighterB.id
          ? curatedBout.fighterA
          : curatedBout?.fighterB?.fighterId === fighterB.id
            ? curatedBout.fighterB
            : null;

      // Fetch live competition odds from ESPN Core API
      const oddsUrl = `https://sports.core.api.espn.com/v2/sports/mma/leagues/ufc/events/${ev.id}/competitions/${comp.id}/odds`;
      const oddsJson = await fetchJsonWithTimeout(oddsUrl, 8000);
      const primaryItem = oddsJson?.items?.[0] || null;

      const balanced = deriveBalancedMoneyline(fighterA, fighterB);
      let oddsA = curatedMetricsA?.americanOdds ?? balanced.oddsA;
      let oddsB = curatedMetricsB?.americanOdds ?? balanced.oddsB;
      let ou = curatedBout?.overUnderRounds ?? (comp?.format?.regulation?.periods === 5 || idx === 0 ? 3.5 : 2.5);
      let overOdds = curatedBout?.overOdds ?? -115;
      let underOdds = curatedBout?.underOdds ?? -110;

      if (primaryItem) {
        const oddsByEspnAthleteId = new Map();
        for (const side of [primaryItem.homeAthleteOdds, primaryItem.awayAthleteOdds]) {
          if (!side) continue;
          const athId = extractRefId(side.athlete?.$ref);
          const ml = normalizeAmerican(
            side.moneyLine ?? side.current?.moneyLine?.american,
            null,
          );
          if (athId && ml !== null) {
            oddsByEspnAthleteId.set(athId, ml);
          }
        }

        if (oddsByEspnAthleteId.has(espnIdA) && oddsByEspnAthleteId.has(espnIdB)) {
          oddsA = oddsByEspnAthleteId.get(espnIdA);
          oddsB = oddsByEspnAthleteId.get(espnIdB);
          liveOddsCount++;
        }

        if (typeof primaryItem.overUnder === 'number' && primaryItem.overUnder > 0) {
          ou = primaryItem.overUnder;
        }
        overOdds = normalizeAmerican(primaryItem.overOdds, overOdds);
        underOdds = normalizeAmerican(primaryItem.underOdds, underOdds);
      }

      const rounds = comp?.format?.regulation?.periods || curatedBout?.rounds || (idx === 0 ? 5 : 3);
      const isMainEvent = idx === 0;
      const division = fighterA.division || fighterB.division || comp?.type?.abbreviation || 'Catchweight';
      const weightLb = fighterA.divisionWeightLb || fighterB.divisionWeightLb || '170 lb';
      const slotEs =
        curatedBout?.slotEs ||
        (idx === 0
          ? `MAIN EVENT • ${rounds} ROUNDS`
          : idx === 1
            ? `CO-MAIN EVENT • ${rounds} ROUNDS`
            : `MAIN CARD • ${rounds} ROUNDS`);
      const slotEn =
        curatedBout?.slotEn ||
        (idx === 0
          ? `MAIN EVENT • ${rounds} ROUNDS`
          : idx === 1
            ? `CO-MAIN EVENT • ${rounds} ROUNDS`
            : `MAIN CARD • ${rounds} ROUNDS`);

      const metricsA = buildMetrics(fighterA, oddsA, curatedMetricsA);
      const metricsB = buildMetrics(fighterB, oddsB, curatedMetricsB);

      const scoreA = deriveStatScore(fighterA);
      const scoreB = deriveStatScore(fighterB);
      const advFighter = scoreA >= scoreB ? fighterA : fighterB;
      const otherFighter = advFighter.id === fighterA.id ? fighterB : fighterA;

      const builtBout = curatedBout
        ? {
            ...curatedBout,
            slotEs,
            slotEn,
            rounds,
            isMainEvent,
            overUnderRounds: ou,
            overOdds,
            underOdds,
            fighterA: metricsA,
            fighterB: metricsB,
          }
        : {
            id: `${fighterA.id}-vs-${fighterB.id}`,
            slotEs,
            slotEn,
            division,
            weightLb,
            rounds,
            isMainEvent,
            isTitleOrSpecialEs: isMainEvent ? `Estelar ${division}` : `Choque en ${division}`,
            isTitleOrSpecialEn: isMainEvent ? `${division} Main Event` : `${division} Clash`,
            overUnderRounds: ou,
            overOdds,
            underOdds,
            styleMatchupTitleEs: `${fighterA.style || 'Striker'} vs. ${fighterB.style || 'Grappler'}`,
            styleMatchupTitleEn: `${fighterA.style || 'Striker'} vs. ${fighterB.style || 'Grappler'}`,
            styleAdvantageFighterId: advFighter.id,
            styleAdvantageReasonEs: `${advFighter.name} llega con ventaja estadística en ritmo (${advFighter.slpm.toFixed(2)} SLpM) y defensa de derribo (${advFighter.tdDefPct}%) frente a ${otherFighter.name}.`,
            styleAdvantageReasonEn: `${advFighter.name} brings stronger statistical output (${advFighter.slpm.toFixed(2)} SLpM) and ${advFighter.tdDefPct}% takedown defense into this matchup against ${otherFighter.name}.`,
            keyFactorsEs: [
              `Volumen de golpeo: ${fighterA.name} (${fighterA.slpm.toFixed(2)} SLpM) vs ${fighterB.name} (${fighterB.slpm.toFixed(2)} SLpM).`,
              `Lucha y defensa: ${fighterA.tdDefPct}% vs ${fighterB.tdDefPct}% de defensa de derribos.`,
              `Envergadura: ${fighterA.reachCm} cm frente a ${fighterB.reachCm} cm en ${rounds} asaltos.`,
            ],
            keyFactorsEn: [
              `Striking volume: ${fighterA.name} (${fighterA.slpm.toFixed(2)} SLpM) vs ${fighterB.name} (${fighterB.slpm.toFixed(2)} SLpM).`,
              `Grappling defense: ${fighterA.tdDefPct}% vs ${fighterB.tdDefPct}% takedown defense.`,
              `Reach battle: ${fighterA.reachCm} cm vs ${fighterB.reachCm} cm scheduled for ${rounds} rounds.`,
            ],
            fighterA: metricsA,
            fighterB: metricsB,
            tacticalAngleEs: `Cuota en vivo: ${fighterA.name} (${oddsA > 0 ? `+${oddsA}` : oddsA}) vs ${fighterB.name} (${oddsB > 0 ? `+${oddsB}` : oddsB}). Con línea O/U en ${ou} rounds, el ritmo de golpeo y los intentos de derribo marcarán el valor en vivo.`,
            tacticalAngleEn: `Live line: ${fighterA.name} (${oddsA > 0 ? `+${oddsA}` : oddsA}) vs ${fighterB.name} (${oddsB > 0 ? `+${oddsB}` : oddsB}). With the total set at ${ou} rounds, pace and takedown defense will dictate the edge.`,
          };

      builtBouts.push(builtBout);
      totalBouts++;
    }

    const tabs = formatShortTab(ev, dateIso);
    syncedEvents.push({
      id: curatedEv?.id || `ufc-${ev.id}`,
      titleEs: curatedEv?.titleEs || translateEventTitleEs(ev.name),
      titleEn: curatedEv?.titleEn || ev.name || 'UFC Fight Night',
      shortTabEs: curatedEv?.shortTabEs || tabs.shortTabEs,
      shortTabEn: curatedEv?.shortTabEn || tabs.shortTabEn,
      dateIso,
      venue: curatedEv?.venue || formatVenue(ev),
      updatedAt: todayIso,
      bouts: builtBouts,
    });
  }

  if (syncedEvents.length < 2 || totalBouts < 4) {
    console.error(
      `Aborting overwrite: insufficient synced data (events=${syncedEvents.length}, bouts=${totalBouts}).`,
    );
    process.exit(1);
  }

  const formattedCards = JSON.stringify(syncedEvents, null, 2);
  await fs.mkdir(path.dirname(DOCS_CARDS_PATH), { recursive: true });
  await fs.writeFile(ASSETS_CARDS_PATH, formattedCards, 'utf8');
  await fs.writeFile(DOCS_CARDS_PATH, formattedCards, 'utf8');

  const meta = {
    updatedAt: now.toISOString(),
    date: todayIso,
    eventCount: syncedEvents.length,
    boutCount: totalBouts,
    liveOddsUpdated: liveOddsCount,
    source: 'ESPN MMA + DraftKings',
  };
  await fs.writeFile(DOCS_META_PATH, JSON.stringify(meta, null, 2), 'utf8');

  console.log(
    `Synced ${syncedEvents.length} events, ${totalBouts} bouts (${liveOddsCount} with live ESPN/DraftKings odds) -> assets/data/upcoming_cards.json & docs/data/upcoming_cards.json`,
  );
  for (const e of syncedEvents) {
    console.log(`  - [${e.dateIso}] ${e.titleEn} (${e.bouts.length} bouts)`);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
