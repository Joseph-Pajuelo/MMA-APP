import 'dart:math';
import '../models/fighter.dart';

enum DuelDifficulty { prelims, mainCard, titleFight, undisputed }

DuelDifficulty difficultyForStreak(int streak) {
  if (streak >= 10) return DuelDifficulty.undisputed;
  if (streak >= 6) return DuelDifficulty.titleFight;
  if (streak >= 3) return DuelDifficulty.mainCard;
  return DuelDifficulty.prelims;
}

int difficultyLevelNumber(DuelDifficulty diff) {
  switch (diff) {
    case DuelDifficulty.prelims:
      return 1;
    case DuelDifficulty.mainCard:
      return 2;
    case DuelDifficulty.titleFight:
      return 3;
    case DuelDifficulty.undisputed:
      return 4;
  }
}

enum StatMetricKey {
  koWins,
  subWins,
  decWins,
  wins,
  totalFights,
  finishRatePct,
  titleDefenses,
  reachCm,
  heightCm,
  ageYounger,
  debutEarlier,
  slpm,
  strAccPct,
  strDefPct,
  sapmLower,
  tdAvg,
  tdDefPct,
  subAvg,
  avgFightTimeSec,
}

class HigherLowerMetric {
  final StatMetricKey key;
  final String badgeEs;
  final String badgePt;
  final String badgeEn;
  final String labelEs;
  final String labelPt;
  final String labelEn;
  final String unitEs;
  final String unitPt;
  final String unitEn;
  final bool lowerWins;
  final int decimals;
  final bool isPercent;
  final bool isDuration;

  const HigherLowerMetric({
    required this.key,
    required this.badgeEs,
    required this.badgePt,
    required this.badgeEn,
    required this.labelEs,
    required this.labelPt,
    required this.labelEn,
    required this.unitEs,
    required this.unitPt,
    required this.unitEn,
    this.lowerWins = false,
    this.decimals = 0,
    this.isPercent = false,
    this.isDuration = false,
  });

  String badge(String lang) => lang == 'es' ? badgeEs : (lang == 'pt' ? badgePt : badgeEn);
  String label(String lang) => lang == 'es' ? labelEs : (lang == 'pt' ? labelPt : labelEn);
  String unit(String lang) => lang == 'es' ? unitEs : (lang == 'pt' ? unitPt : unitEn);

  String formatValue(double value) {
    if (isDuration) {
      final totalSec = max(0, value.round());
      final mins = totalSec ~/ 60;
      final secs = totalSec % 60;
      return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    if (decimals > 0) {
      return value.toStringAsFixed(decimals);
    }
    if (isPercent) {
      return '${value.round()}%';
    }
    return '${value.round()}';
  }
}

const List<HigherLowerMetric> higherLowerMetrics = [
  HigherLowerMetric(
    key: StatMetricKey.koWins,
    badgeEs: 'DUELO DE NOQUEADORES • KO / TKO',
    badgePt: 'DUELO DE NOCAUTEADORES • KO / TKO',
    badgeEn: 'KNOCKOUT ARTISTS • KO / TKO',
    labelEs: '¿Quién tiene más KOs?',
    labelPt: 'Quem tem mais KOs?',
    labelEn: 'Who has more KOs?',
    unitEs: 'KOs',
    unitPt: 'KOs',
    unitEn: 'KOs',
  ),
  HigherLowerMetric(
    key: StatMetricKey.subWins,
    badgeEs: 'ESPECIALISTAS EN LONA • SUMISIONES',
    badgePt: 'MESTRES DO CHÃO • FINALIZAÇÕES',
    badgeEn: 'SUBMISSION HUNTERS • SUBS',
    labelEs: '¿Quién tiene más sumisiones?',
    labelPt: 'Quem tem mais finalizações?',
    labelEn: 'Who has more submissions?',
    unitEs: 'Subs',
    unitPt: 'Subs',
    unitEn: 'Subs',
  ),
  HigherLowerMetric(
    key: StatMetricKey.decWins,
    badgeEs: 'CONTROL EN TARJETAS • DECISIONES',
    badgePt: 'PONTUAÇÃO DOS JUÍZES • DECISÕES',
    badgeEn: 'JUDGES SCORECARDS • DECISIONS',
    labelEs: '¿Quién ganó más veces por decisión?',
    labelPt: 'Quem venceu mais vezes por decisão?',
    labelEn: 'Who won more bouts by decision?',
    unitEs: 'Dec',
    unitPt: 'Dec',
    unitEn: 'Dec',
  ),
  HigherLowerMetric(
    key: StatMetricKey.wins,
    badgeEs: 'RÉCORD PROFESIONAL • VICTORIAS',
    badgePt: 'CARTEL PROFISSIONAL • VITÓRIAS',
    badgeEn: 'PRO RECORD • TOTAL WINS',
    labelEs: '¿Quién suma más victorias pro?',
    labelPt: 'Quem soma mais vitórias no cartel?',
    labelEn: 'Who has more pro wins?',
    unitEs: 'Victorias',
    unitPt: 'Vitórias',
    unitEn: 'Wins',
  ),
  HigherLowerMetric(
    key: StatMetricKey.totalFights,
    badgeEs: 'EXPERIENCIA EN LA JAULA • PELEAS',
    badgePt: 'EXPERIÊNCIA NO OCTÓGONO • LUTAS',
    badgeEn: 'CAGE EXPERIENCE • PRO BOUTS',
    labelEs: '¿Quién disputó más peleas pro?',
    labelPt: 'Quem fez mais lutas profissionais?',
    labelEn: 'Who fought more pro bouts?',
    unitEs: 'Peleas',
    unitPt: 'Lutas',
    unitEn: 'Fights',
  ),
  HigherLowerMetric(
    key: StatMetricKey.finishRatePct,
    badgeEs: 'PELIGRO CONSTANTE • FINALIZACIÓN',
    badgePt: 'PERIGO CONSTANTE • VIA RÁPIDA',
    badgeEn: 'FINISHING INSTINCT • FINISH RATE',
    labelEs: '¿Quién tiene mayor tasa de finalización?',
    labelPt: 'Quem tem maior taxa de finalização?',
    labelEn: 'Who has the higher finish rate?',
    unitEs: 'FIN %',
    unitPt: 'FIN %',
    unitEn: 'FIN %',
    isPercent: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.titleDefenses,
    badgeEs: 'REINADO EN LA DIVISIÓN • DEFENSAS',
    badgePt: 'REINADO NA DIVISÃO • DEFESAS',
    badgeEn: 'CHAMPIONSHIP REIGN • DEFENSES',
    labelEs: '¿Quién tiene más defensas titulares?',
    labelPt: 'Quem tem mais defesas de cinturão?',
    labelEn: 'Who has more title defenses?',
    unitEs: 'Defensas',
    unitPt: 'Defesas',
    unitEn: 'Defenses',
  ),
  HigherLowerMetric(
    key: StatMetricKey.reachCm,
    badgeEs: 'VENTAJA FÍSICA • ENVERGADURA',
    badgePt: 'VANTAGEM FÍSICA • ENVERGADURA',
    badgeEn: 'PHYSICAL EDGE • WINGSPAN',
    labelEs: '¿Quién tiene mayor alcance (cm)?',
    labelPt: 'Quem tem maior envergadura (cm)?',
    labelEn: 'Who has the longer reach (cm)?',
    unitEs: 'cm',
    unitPt: 'cm',
    unitEn: 'cm',
  ),
  HigherLowerMetric(
    key: StatMetricKey.heightCm,
    badgeEs: 'TALE OF THE TAPE • ESTATURA',
    badgePt: 'TALE OF THE TAPE • ALTURA',
    badgeEn: 'TALE OF THE TAPE • HEIGHT',
    labelEs: '¿Quién es más alto (cm)?',
    labelPt: 'Quem é mais alto (cm)?',
    labelEn: 'Who is taller (cm)?',
    unitEs: 'cm',
    unitPt: 'cm',
    unitEn: 'cm',
  ),
  HigherLowerMetric(
    key: StatMetricKey.ageYounger,
    badgeEs: 'PRIMERAS GENERACIONES • EDAD',
    badgePt: 'JANELA DE AUGE • IDADE',
    badgeEn: 'PRIME WINDOW • AGE',
    labelEs: '¿Quién es MÁS JOVEN?',
    labelPt: 'Quem é MAIS JOVEM?',
    labelEn: 'Who is YOUNGER?',
    unitEs: 'Años',
    unitPt: 'Anos',
    unitEn: 'Yrs',
    lowerWins: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.debutEarlier,
    badgeEs: 'VETERANÍA EN EL OCTÁGONO • DEBUT',
    badgePt: 'VETERANIA NO OCTÓGONO • ESTREIA',
    badgeEn: 'OCTAGON VETERANCY • DEBUT',
    labelEs: '¿Quién debutó ANTES en el Octágono?',
    labelPt: 'Quem estreou ANTES no Octógono?',
    labelEn: 'Who debuted EARLIER in the Octagon?',
    unitEs: 'Año',
    unitPt: 'Ano',
    unitEn: 'Year',
    lowerWins: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.slpm,
    badgeEs: 'RITMO OFENSIVO • GOLPES / MIN',
    badgePt: 'VOLUME OFENSIVO • GOLPES / MIN',
    badgeEn: 'STRIKING OUTPUT • SLPM',
    labelEs: '¿Quién conecta MÁS golpes por minuto?',
    labelPt: 'Quem conecta MAIS golpes por minuto?',
    labelEn: 'Who lands MORE sig. strikes per min?',
    unitEs: 'SLpM',
    unitPt: 'SLpM',
    unitEn: 'SLpM',
    decimals: 2,
  ),
  HigherLowerMetric(
    key: StatMetricKey.strAccPct,
    badgeEs: 'PUNTERÍA CLÍNICA • PRECISIÓN',
    badgePt: 'PRECISÃO CIRÚRGICA • GOLPES',
    badgeEn: 'SNIPER PRECISION • ACCURACY',
    labelEs: '¿Quién tiene MAYOR precisión de golpeo?',
    labelPt: 'Quem tem MAIOR precisão de golpes?',
    labelEn: 'Who has higher striking accuracy?',
    unitEs: 'Prec.',
    unitPt: 'Prec.',
    unitEn: 'Acc.',
    isPercent: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.strDefPct,
    badgeEs: 'ESQUIVA Y GUARDIA • DEFENSA EN PIE',
    badgePt: 'ESQUIVA E GUARDA • DEFESA EM PÉ',
    badgeEn: 'HEAD MOVEMENT • STRIKING DEF',
    labelEs: '¿Quién tiene MEJOR defensa de golpes (%)?',
    labelPt: 'Quem tem MELHOR defesa de golpes (%)?',
    labelEn: 'Who has better striking defense (%)?',
    unitEs: 'StrDef',
    unitPt: 'StrDef',
    unitEn: 'StrDef',
    isPercent: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.sapmLower,
    badgeEs: 'ELUSIVIDAD • MENOS DAÑO RECIBIDO',
    badgePt: 'ESQUIVA • MENOS GOLPES SOFRIDOS',
    badgeEn: 'DEFENSIVE SHELL • FEWEST HITS TAKEN',
    labelEs: '¿Quién recibe MENOS golpes por minuto?',
    labelPt: 'Quem sofre MENOS golpes por minuto?',
    labelEn: 'Who absorbs FEWER strikes per min?',
    unitEs: 'SApM',
    unitPt: 'SApM',
    unitEn: 'SApM',
    lowerWins: true,
    decimals: 2,
  ),
  HigherLowerMetric(
    key: StatMetricKey.tdAvg,
    badgeEs: 'PRESIÓN DE LUCHA • DERRIBOS / 15M',
    badgePt: 'PRESSÃO NO WRESTLING • QUEDAS / 15M',
    badgeEn: 'CHAIN WRESTLING • TAKEDOWNS / 15M',
    labelEs: '¿Quién logra MÁS derribos cada 15 min?',
    labelPt: 'Quem aplica MAIS quedas a cada 15 min?',
    labelEn: 'Who averages MORE takedowns / 15 min?',
    unitEs: 'TD/15m',
    unitPt: 'TD/15m',
    unitEn: 'TD/15m',
    decimals: 2,
  ),
  HigherLowerMetric(
    key: StatMetricKey.tdDefPct,
    badgeEs: 'MURO ANTIDERRIBO • SPRAWL',
    badgePt: 'DEFESA DE QUEDAS • SPRAWL',
    badgeEn: 'ANTI-WRESTLING WALL • TD DEFENSE',
    labelEs: '¿Quién tiene MEJOR defensa de derribo (%)?',
    labelPt: 'Quem tem MELHOR defesa de queda (%)?',
    labelEn: 'Who has higher takedown defense (%)?',
    unitEs: 'TD Def',
    unitPt: 'TD Def',
    unitEn: 'TD Def',
    isPercent: true,
  ),
  HigherLowerMetric(
    key: StatMetricKey.subAvg,
    badgeEs: 'AMENAZA DE LLAVE • INTENTOS / 15M',
    badgePt: 'AMEAÇA DE FINALIZAÇÃO • / 15M',
    badgeEn: 'SUBMISSION THREAT • ATTEMPTS / 15M',
    labelEs: '¿Quién intenta MÁS sumisiones / 15 min?',
    labelPt: 'Quem tenta MAIS finalizações / 15 min?',
    labelEn: 'Who attempts MORE submissions / 15 min?',
    unitEs: 'Sub/15m',
    unitPt: 'Sub/15m',
    unitEn: 'Sub/15m',
    decimals: 2,
  ),
  HigherLowerMetric(
    key: StatMetricKey.avgFightTimeSec,
    badgeEs: 'CARDIO EN LA JAULA • DURACIÓN',
    badgePt: 'GÁS NO OCTÓGONO • DURAÇÃO',
    badgeEn: 'OCTAGON STAMINA • FIGHT TIME',
    labelEs: '¿Quién tiene peleas MÁS LARGAS en promedio?',
    labelPt: 'Quem tem lutas MAIS LONGAS em média?',
    labelEn: 'Who averages LONGER fight duration?',
    unitEs: 'Prom.',
    unitPt: 'Média',
    unitEn: 'Avg',
    isDuration: true,
  ),
];

class HigherLowerMatchup {
  final Fighter fighterA;
  final Fighter fighterB;
  final HigherLowerMetric metric;
  final DuelDifficulty difficulty;
  final String similarityTagEs;
  final String similarityTagPt;
  final String similarityTagEn;

  const HigherLowerMatchup({
    required this.fighterA,
    required this.fighterB,
    required this.metric,
    required this.difficulty,
    required this.similarityTagEs,
    this.similarityTagPt = '',
    required this.similarityTagEn,
  });

  String similarityTag(String lang) => lang == 'es'
      ? similarityTagEs
      : (lang == 'pt'
          ? (similarityTagPt.isNotEmpty ? similarityTagPt : _adaptTagEsToPt(similarityTagEs))
          : similarityTagEn);

  static String _adaptTagEsToPt(String tag) {
    return tag
        .replaceAll('Misma división', 'Mesma divisão')
        .replaceAll('Mismo estilo', 'Mesmo estilo')
        .replaceAll('Cifras cerradas', 'Números equilibrados')
        .replaceAll('Duelo parejo', 'Duelo equilibrado')
        .replaceAll('Choque de campeones', 'Duelo de campeões')
        .replaceAll('Cifras cercanas', 'Números próximos')
        .replaceAll('Comparativa reñida', 'Comparação acirrada')
        .replaceAll('Duelo cerrado', 'Duelo fechado');
  }
}

class DuelEvaluation {
  final bool correct;
  final String winnerId;
  final double valueA;
  final double valueB;

  const DuelEvaluation({
    required this.correct,
    required this.winnerId,
    required this.valueA,
    required this.valueB,
  });
}

double getMetricValue(Fighter fighter, StatMetricKey key) {
  switch (key) {
    case StatMetricKey.koWins:
      return fighter.koWins.toDouble();
    case StatMetricKey.subWins:
      return fighter.subWins.toDouble();
    case StatMetricKey.decWins:
      return fighter.decWins.toDouble();
    case StatMetricKey.wins:
      return fighter.wins.toDouble();
    case StatMetricKey.totalFights:
      return fighter.totalFights.toDouble();
    case StatMetricKey.finishRatePct:
      return fighter.finishRatePct.toDouble();
    case StatMetricKey.titleDefenses:
      return fighter.titleDefenses.toDouble();
    case StatMetricKey.reachCm:
      return fighter.reachCm.toDouble();
    case StatMetricKey.heightCm:
      return fighter.heightCm.toDouble();
    case StatMetricKey.ageYounger:
      return fighter.age().toDouble();
    case StatMetricKey.debutEarlier:
      return fighter.debutYear.toDouble();
    case StatMetricKey.slpm:
      return fighter.slpm;
    case StatMetricKey.strAccPct:
      return fighter.strAccPct.toDouble();
    case StatMetricKey.strDefPct:
      return fighter.strDefPct.toDouble();
    case StatMetricKey.sapmLower:
      return fighter.sapm;
    case StatMetricKey.tdAvg:
      return fighter.tdAvg;
    case StatMetricKey.tdDefPct:
      return fighter.tdDefPct.toDouble();
    case StatMetricKey.subAvg:
      return fighter.subAvg;
    case StatMetricKey.avgFightTimeSec:
      return fighter.avgFightTimeSec.toDouble();
  }
}

bool _hasValidMetricData(Fighter f, StatMetricKey key) {
  switch (key) {
    case StatMetricKey.slpm:
    case StatMetricKey.sapmLower:
      return f.slpm > 0.2 && f.sapm > 0.2 && f.totalFights >= 6;
    case StatMetricKey.strAccPct:
      return f.strAccPct > 10 && f.totalFights >= 6;
    case StatMetricKey.strDefPct:
      return f.strDefPct > 15 && f.totalFights >= 6;
    case StatMetricKey.tdAvg:
      return f.tdAvg > 0.1 && f.totalFights >= 6;
    case StatMetricKey.tdDefPct:
      return f.tdDefPct > 15 && f.totalFights >= 6;
    case StatMetricKey.subAvg:
      return f.subAvg > 0.05 && f.totalFights >= 6;
    case StatMetricKey.avgFightTimeSec:
      return f.avgFightTimeSec >= 120 && f.totalFights >= 6;
    case StatMetricKey.titleDefenses:
      return f.wasChampion;
    case StatMetricKey.debutEarlier:
      return f.debutYear >= 1993 && f.debutYear <= 2026;
    default:
      return f.totalFights >= 5;
  }
}

String pairKeyFor(String idA, String idB, StatMetricKey metric) {
  final sorted = [idA, idB]..sort();
  return '${sorted[0]}|${sorted[1]}|${metric.name}';
}

HigherLowerMatchup pickCloseDuelMatchup(
  List<Fighter> fighters, {
  int streak = 0,
  Set<String> recentPairKeys = const {},
  List<String> recentFighterIds = const [],
  List<StatMetricKey> recentMetrics = const [],
  Random? rng,
}) {
  if (fighters.length < 2) {
    throw StateError('Need at least 2 fighters for Duelo Cara a Cara');
  }

  final rand = rng ?? Random();
  final difficulty = difficultyForStreak(streak);
  final recentFighterSet = recentFighterIds.toSet();
  final recentMetricSet = recentMetrics.toSet();

  // Strictly prefer metrics NOT seen in the last few rounds
  final freshMetrics = higherLowerMetrics.where((m) => !recentMetricSet.contains(m.key)).toList()
    ..shuffle(rand);
  final staleMetrics = higherLowerMetrics.where((m) => recentMetricSet.contains(m.key)).toList()
    ..shuffle(rand);
  final metricOrder = [...freshMetrics, ...staleMetrics];

  for (final metric in metricOrder) {
    final eligible = fighters.where((f) => _hasValidMetricData(f, metric.key)).toList();
    if (eligible.length < 2) continue;

    // Sample up to 65 fighters if roster is huge so pair scoring stays instantaneous
    final pool = eligible.length > 65 ? ([...eligible]..shuffle(rand)).take(65).toList() : eligible;
    final scoredPairs = <_ScoredPair>[];

    for (var i = 0; i < pool.length; i++) {
      for (var j = i + 1; j < pool.length; j++) {
        final a = pool[i];
        final b = pool[j];
        final valA = getMetricValue(a, metric.key);
        final valB = getMetricValue(b, metric.key);
        final diff = (valA - valB).abs();
        if (diff < 0.005) continue;

        final pk = pairKeyFor(a.id, b.id, metric.key);
        if (recentPairKeys.contains(pk)) continue;

        final minVal = min(valA, valB);
        if (!_matchesDifficultySpread(metric.key, difficulty, diff, minVal)) continue;

        var score = 100;
        if (a.gender == b.gender) score += 35;

        final divDiff = (a.divisionOrder - b.divisionOrder).abs();
        if (divDiff == 0 && a.gender == b.gender) {
          score += 42;
        } else if (divDiff == 1 && a.gender == b.gender) {
          score += 22;
        } else if (divDiff == 2) {
          score += 6;
        }

        if (a.style == b.style) score += 26;
        if (a.wasChampion == b.wasChampion) score += 12;

        // Heavily favor ranked Top-15 / stars and fresh unseen fighters
        if (a.rankNumber != null && b.rankNumber != null) score += 14;
        if (recentFighterSet.contains(a.id)) score -= 70;
        if (recentFighterSet.contains(b.id)) score -= 70;

        score += rand.nextInt(36);

        scoredPairs.add(
          _ScoredPair(a, b, score, divDiff == 0 && a.gender == b.gender, a.style == b.style),
        );
      }
    }

    if (scoredPairs.isNotEmpty) {
      scoredPairs.sort((x, y) => y.score.compareTo(x.score));
      final topBand = scoredPairs.take(min(18, scoredPairs.length)).toList();
      final pick = topBand[rand.nextInt(topBand.length)];
      final swap = rand.nextBool();
      final a = swap ? pick.b : pick.a;
      final b = swap ? pick.a : pick.b;

      return HigherLowerMatchup(
        fighterA: a,
        fighterB: b,
        metric: metric,
        difficulty: difficulty,
        similarityTagEs: _buildSimilarityTagEs(a, b, pick.sameDivision, pick.sameStyle),
        similarityTagEn: _buildSimilarityTagEn(a, b, pick.sameDivision, pick.sameStyle),
      );
    }
  }

  // Fallback avoiding recentPairKeys as much as possible
  final metric = metricOrder.first;
  final pool = fighters.where((f) => !recentFighterSet.contains(f.id)).toList();
  final source = pool.length >= 2 ? [...pool] : [...fighters];
  source.shuffle(rand);
  final a = source.first;
  final b = source.firstWhere(
    (f) =>
        f.id != a.id &&
        (getMetricValue(f, metric.key) - getMetricValue(a, metric.key)).abs() >= 0.01 &&
        !recentPairKeys.contains(pairKeyFor(a.id, f.id, metric.key)),
    orElse: () => source.firstWhere(
      (f) =>
          f.id != a.id &&
          (getMetricValue(f, metric.key) - getMetricValue(a, metric.key)).abs() >= 0.01,
      orElse: () => source[1],
    ),
  );

  return HigherLowerMatchup(
    fighterA: a,
    fighterB: b,
    metric: metric,
    difficulty: difficulty,
    similarityTagEs: 'Duelo parejo aleatorio',
    similarityTagEn: 'Random balanced duel',
  );
}

bool _matchesDifficultySpread(
  StatMetricKey key,
  DuelDifficulty difficulty,
  double diff,
  double minVal,
) {
  final lvl = difficultyLevelNumber(difficulty); // 1..4
  switch (key) {
    case StatMetricKey.koWins:
      if (lvl == 1) return diff >= 4 && diff <= 11 && minVal >= 2;
      if (lvl == 2) return diff >= 2 && diff <= 6 && minVal >= 3;
      if (lvl == 3) return diff >= 1 && diff <= 3 && minVal >= 4;
      return diff >= 1 && diff <= 2 && minVal >= 5;
    case StatMetricKey.subWins:
      if (lvl == 1) return diff >= 3 && diff <= 9 && minVal >= 1;
      if (lvl == 2) return diff >= 2 && diff <= 5 && minVal >= 2;
      if (lvl == 3) return diff >= 1 && diff <= 3 && minVal >= 3;
      return diff >= 1 && diff <= 2 && minVal >= 4;
    case StatMetricKey.decWins:
      if (lvl == 1) return diff >= 4 && diff <= 10 && minVal >= 2;
      if (lvl == 2) return diff >= 2 && diff <= 6 && minVal >= 3;
      if (lvl == 3) return diff >= 1 && diff <= 3 && minVal >= 4;
      return diff >= 1 && diff <= 2 && minVal >= 4;
    case StatMetricKey.wins:
    case StatMetricKey.totalFights:
      if (lvl == 1) return diff >= 5 && diff <= 13;
      if (lvl == 2) return diff >= 2 && diff <= 7;
      if (lvl == 3) return diff >= 1 && diff <= 4;
      return diff >= 1 && diff <= 2;
    case StatMetricKey.titleDefenses:
      if (lvl == 1) return diff >= 2 && diff <= 6 && minVal >= 1;
      if (lvl == 2) return diff >= 1 && diff <= 4 && minVal >= 1;
      if (lvl == 3) return diff >= 1 && diff <= 3 && minVal >= 1;
      return diff >= 1 && diff <= 2 && minVal >= 1;
    case StatMetricKey.finishRatePct:
    case StatMetricKey.strAccPct:
    case StatMetricKey.strDefPct:
    case StatMetricKey.tdDefPct:
      if (lvl == 1) return diff >= 9 && diff <= 24;
      if (lvl == 2) return diff >= 5 && diff <= 14;
      if (lvl == 3) return diff >= 2 && diff <= 8;
      return diff >= 1 && diff <= 4;
    case StatMetricKey.reachCm:
    case StatMetricKey.heightCm:
      if (lvl == 1) return diff >= 6 && diff <= 15;
      if (lvl == 2) return diff >= 3 && diff <= 9;
      if (lvl == 3) return diff >= 1 && diff <= 5;
      return diff >= 1 && diff <= 3;
    case StatMetricKey.ageYounger:
    case StatMetricKey.debutEarlier:
      if (lvl == 1) return diff >= 4 && diff <= 11;
      if (lvl == 2) return diff >= 2 && diff <= 6;
      if (lvl == 3) return diff >= 1 && diff <= 3;
      return diff >= 1 && diff <= 2;
    case StatMetricKey.slpm:
    case StatMetricKey.sapmLower:
    case StatMetricKey.tdAvg:
      if (lvl == 1) return diff >= 1.1 && diff <= 3.6;
      if (lvl == 2) return diff >= 0.5 && diff <= 1.8;
      if (lvl == 3) return diff >= 0.25 && diff <= 0.9;
      return diff >= 0.08 && diff <= 0.45;
    case StatMetricKey.subAvg:
      if (lvl == 1) return diff >= 0.7 && diff <= 2.5;
      if (lvl == 2) return diff >= 0.4 && diff <= 1.3;
      if (lvl == 3) return diff >= 0.2 && diff <= 0.7;
      return diff >= 0.05 && diff <= 0.35;
    case StatMetricKey.avgFightTimeSec:
      if (lvl == 1) return diff >= 140 && diff <= 420;
      if (lvl == 2) return diff >= 70 && diff <= 220;
      if (lvl == 3) return diff >= 30 && diff <= 110;
      return diff >= 10 && diff <= 55;
  }
}

String _buildSimilarityTagEs(Fighter a, Fighter b, bool sameDiv, bool sameStyle) {
  if (sameDiv && sameStyle) return 'Misma división (${a.divisionWeightLb}) • Mismo estilo';
  if (sameDiv) return 'Misma división (${a.divisionWeightLb}) • Cifras cerradas';
  if (sameStyle) return 'Mismo estilo • Duelo parejo';
  if (a.wasChampion && b.wasChampion) return 'Choque de campeones • Cifras cercanas';
  return 'Comparativa reñida • Duelo cerrado';
}

String _buildSimilarityTagEn(Fighter a, Fighter b, bool sameDiv, bool sameStyle) {
  if (sameDiv && sameStyle) return 'Same division (${a.divisionWeightLb}) • Same style';
  if (sameDiv) return 'Same division (${a.divisionWeightLb}) • Close stats';
  if (sameStyle) return 'Same fighting style • Close duel';
  if (a.wasChampion && b.wasChampion) return 'Clash of Champions • Close numbers';
  return 'Close statistical matchup';
}

class _ScoredPair {
  final Fighter a;
  final Fighter b;
  final int score;
  final bool sameDivision;
  final bool sameStyle;
  const _ScoredPair(this.a, this.b, this.score, this.sameDivision, this.sameStyle);
}

DuelEvaluation evaluateDuelPick(
  HigherLowerMatchup matchup, {
  required String chosenFighterId,
}) {
  final valA = getMetricValue(matchup.fighterA, matchup.metric.key);
  final valB = getMetricValue(matchup.fighterB, matchup.metric.key);

  if ((valA - valB).abs() < 0.005) {
    return DuelEvaluation(
      correct: true,
      winnerId: chosenFighterId,
      valueA: valA,
      valueB: valB,
    );
  }

  final aWins = matchup.metric.lowerWins ? valA < valB : valA > valB;
  final winnerId = aWins ? matchup.fighterA.id : matchup.fighterB.id;
  return DuelEvaluation(
    correct: chosenFighterId == winnerId,
    winnerId: winnerId,
    valueA: valA,
    valueB: valB,
  );
}
