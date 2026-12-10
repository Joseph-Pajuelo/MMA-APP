import '../models/fight_card.dart';
import '../models/fighter.dart';

class RecommendedPlay {
  final String id;
  final bool isSafe;
  final String labelEs;
  final String labelPt;
  final String labelEn;
  final String reasonEs;
  final String reasonPt;
  final String reasonEn;
  final int americanOdds;
  final int confidencePct;

  const RecommendedPlay({
    required this.id,
    required this.isSafe,
    required this.labelEs,
    required this.labelPt,
    required this.labelEn,
    required this.reasonEs,
    required this.reasonPt,
    required this.reasonEn,
    required this.americanOdds,
    required this.confidencePct,
  });

  String label(String lang) =>
      lang == 'es' ? labelEs : (lang == 'pt' ? labelPt : labelEn);
  String reason(String lang) =>
      lang == 'es' ? reasonEs : (lang == 'pt' ? reasonPt : reasonEn);
}

class BoutAnalysis {
  final double impliedProbA;
  final double impliedProbB;
  final double modelProbA;
  final double modelProbB;
  final double edgeA;
  final double edgeB;
  final String valuePickFighterId;
  final double koProb;
  final double subProb;
  final double decProb;
  final double overProb;
  final double underProb;
  final RecommendedPlay safePlay;
  final RecommendedPlay riskyPlay;

  const BoutAnalysis({
    required this.impliedProbA,
    required this.impliedProbB,
    required this.modelProbA,
    required this.modelProbB,
    required this.edgeA,
    required this.edgeB,
    required this.valuePickFighterId,
    required this.koProb,
    required this.subProb,
    required this.decProb,
    required this.overProb,
    required this.underProb,
    required this.safePlay,
    required this.riskyPlay,
  });

  double get bestEdge => edgeA >= edgeB ? edgeA : edgeB;
}

class ParlaySummary {
  final double decimalOdds;
  final int equivalentAmericanOdds;
  final double payout;
  final double profit;

  const ParlaySummary({
    required this.decimalOdds,
    required this.equivalentAmericanOdds,
    required this.payout,
    required this.profit,
  });
}

double americanToDecimal(int americanOdds) {
  if (americanOdds >= 100) {
    return 1.0 + (americanOdds / 100.0);
  }
  if (americanOdds <= -100) {
    return 1.0 + (100.0 / americanOdds.abs());
  }
  return 2.0;
}

double impliedProbabilityPct(int americanOdds) {
  final dec = americanToDecimal(americanOdds);
  return (100.0 / dec).clamp(1.0, 99.0);
}

String formatOdds(int americanOdds, {required bool decimalMode}) {
  if (decimalMode) {
    return americanToDecimal(americanOdds).toStringAsFixed(2);
  }
  return americanOdds > 0 ? '+$americanOdds' : '$americanOdds';
}

double _parseFightTimeMinutes(String mmSs) {
  final parts = mmSs.split(':');
  if (parts.length != 2) return 11.0;
  final mins = int.tryParse(parts[0].trim()) ?? 11;
  final secs = int.tryParse(parts[1].trim()) ?? 0;
  return (mins + (secs / 60.0)).clamp(3.0, 24.0);
}

BoutAnalysis computeBoutAnalysis(Fighter a, Fighter b, FightBout bout) {
  // Normalized implied market probabilities (removing vig)
  final rawImpA = impliedProbabilityPct(bout.fighterA.americanOdds);
  final rawImpB = impliedProbabilityPct(bout.fighterB.americanOdds);
  final vigSum = rawImpA + rawImpB;
  final normImpA = (rawImpA / vigSum) * 100.0;
  final normImpB = (rawImpB / vigSum) * 100.0;

  // Quantitative fighter differential score
  double scoreFighter(Fighter f, BoutFighterMetrics m) {
    final winRate = f.wins / (f.totalFights > 0 ? f.totalFights : 1);
    final strikeDiff = m.slpm - m.sapm;
    final recentWins = m.lastFive.where((r) => r == 'W').length;
    return (winRate * 32.0) +
        (strikeDiff * 3.8) +
        (m.strAccPct * 0.28) +
        (m.tdDefPct * 0.22) +
        (m.tdAvg * 1.9) +
        (recentWins * 3.2) +
        (f.wasChampion ? 5.5 : 0.0) +
        (f.reachCm * 0.06);
  }

  final sA = scoreFighter(a, bout.fighterA);
  final sB = scoreFighter(b, bout.fighterB);
  final diff = sA - sB;

  // Blend market prior (60%) with statistical differential (40%) for calibrated model probability
  final statProbA = (50.0 + (diff * 1.45)).clamp(15.0, 85.0);
  final modelProbA = ((normImpA * 0.60) + (statProbA * 0.40)).clamp(12.0, 88.0);
  final modelProbB = 100.0 - modelProbA;

  final edgeA = modelProbA - normImpA;
  final edgeB = modelProbB - normImpB;
  final valuePickFighterId = edgeA >= edgeB ? a.id : b.id;

  // Method probabilities normalized from combined finish rates & metrics
  final avgFinish = ((a.finishRatePct + b.finishRatePct) / 2.0).clamp(25.0, 92.0);
  final koWeight = (a.koWins + b.koWins + 2).toDouble();
  final subWeight = (a.subWins + b.subWins + 1).toDouble();
  final finWeightSum = koWeight + subWeight;

  final koProb = avgFinish * (koWeight / finWeightSum);
  final subProb = avgFinish * (subWeight / finWeightSum);
  final decProb = (100.0 - avgFinish).clamp(8.0, 75.0);

  // Over / Under rounds probability blending market O/U odds (55%) + pace/finish duration (45%)
  final rawOverImp = impliedProbabilityPct(bout.overOdds);
  final rawUnderImp = impliedProbabilityPct(bout.underOdds);
  final ouSum = rawOverImp + rawUnderImp;
  final normMarketOver = (rawOverImp / ouSum) * 100.0;

  final avgMins =
      (_parseFightTimeMinutes(bout.fighterA.avgFightTime) +
          _parseFightTimeMinutes(bout.fighterB.avgFightTime)) /
      2.0;
  final finishPenalty = ((avgFinish - 55.0) / 100.0) * 0.7;
  final expectedRounds = ((avgMins / 5.0) - finishPenalty).clamp(1.2, bout.rounds.toDouble());
  final statOverProb =
      (50.0 + ((expectedRounds - bout.overUnderRounds) * 18.0)).clamp(18.0, 82.0);
  final overProb = ((normMarketOver * 0.55) + (statOverProb * 0.45)).clamp(15.0, 85.0);
  final underProb = 100.0 - overProb;

  // Identify model favorite & safer rounds direction
  final favIsA = modelProbA >= modelProbB;
  final fav = favIsA ? a : b;
  final favMetrics = favIsA ? bout.fighterA : bout.fighterB;
  final favProb = favIsA ? modelProbA : modelProbB;
  final dog = favIsA ? b : a;
  final dogMetrics = favIsA ? bout.fighterB : bout.fighterA;
  final dogProb = favIsA ? modelProbB : modelProbA;
  final dogEdge = favIsA ? edgeB : edgeA;

  final overIsSafer = overProb >= underProb;
  final safeRoundsProb = overIsSafer ? overProb : underProb;
  final safeRoundsOdds = overIsSafer ? bout.overOdds : bout.underOdds;
  final riskyRoundsOdds = overIsSafer ? bout.underOdds : bout.overOdds;
  final riskyRoundsProb = overIsSafer ? underProb : overProb;
  final ou = bout.overUnderRounds;

  // 1) SAFE PLAY: Prioritize clear Moneyline favorite when odds are not excessively steep, else safer O/U line
  final RecommendedPlay safePlay;
  if (favProb >= safeRoundsProb && favProb >= 55.0) {
    final pct = favProb.round();
    final strikeEdge = (favMetrics.slpm - (favIsA ? bout.fighterB.slpm : bout.fighterA.slpm));
    final detailEs = strikeEdge >= 0.35
        ? 'Ventaja en volumen (+${strikeEdge.toStringAsFixed(2)} SLpM) y probabilidad del $pct%.'
        : 'Modelo proyecta $pct% de victoria con ${favMetrics.tdDefPct}% defensa de derribo.';
    final detailPt = strikeEdge >= 0.35
        ? 'Vantagem em volume (+${strikeEdge.toStringAsFixed(2)} SLpM) e probabilidade de $pct%.'
        : 'Modelo projeta $pct% de vitória com ${favMetrics.tdDefPct}% defesa de queda.';
    final detailEn = strikeEdge >= 0.35
        ? 'Output edge (+${strikeEdge.toStringAsFixed(2)} SLpM) with $pct% win projection.'
        : 'Model projects $pct% win probability backed by ${favMetrics.tdDefPct}% TD defense.';
    safePlay = RecommendedPlay(
      id: 'safe_ml_${fav.id}',
      isSafe: true,
      labelEs: '${fav.name} gana',
      labelPt: '${fav.name} vence',
      labelEn: '${fav.name} ML',
      reasonEs: detailEs,
      reasonPt: detailPt,
      reasonEn: detailEn,
      americanOdds: favMetrics.americanOdds,
      confidencePct: pct,
    );
  } else {
    final pct = safeRoundsProb.round();
    final avgMinStr = avgMins.toStringAsFixed(1);
    safePlay = RecommendedPlay(
      id: overIsSafer ? 'safe_over_$ou' : 'safe_under_$ou',
      isSafe: true,
      labelEs: overIsSafer ? 'Más de ${ou}R' : 'Menos de ${ou}R',
      labelPt: overIsSafer ? 'Mais de ${ou}R' : 'Menos de ${ou}R',
      labelEn: overIsSafer ? 'Over ${ou}R' : 'Under ${ou}R',
      reasonEs: overIsSafer
          ? 'Ritmo táctico: promedio conjunto de $avgMinStr min por pelea ($pct%).'
          : 'Alta tasa de finalización combinada (${avgFinish.round()}%) apunta a menos de ${ou}R ($pct%).',
      reasonPt: overIsSafer
          ? 'Ritmo tático: média conjunta de $avgMinStr min por luta ($pct%).'
          : 'Alta taxa de finalização combinada (${avgFinish.round()}%) favorece menos de ${ou}R ($pct%).',
      reasonEn: overIsSafer
          ? 'Measured pace: combined $avgMinStr min average fight time ($pct%).'
          : 'Combined ${avgFinish.round()}% finish rate points to Under ${ou}R ($pct%).',
      americanOdds: safeRoundsOdds,
      confidencePct: pct,
    );
  }

  // 2) RISKY / HIGH-PAYOUT PLAY: Distinct plus-money play (method of victory, value underdog, or aggressive O/U)
  final methodCandidates = <_MethodCandidate>[
    _MethodCandidate(
      key: 'ko',
      odds: favMetrics.koOdds,
      weight: fav.koWins.toDouble(),
      probPct: (favProb * (koProb / 100.0)).round().clamp(14, 58),
      labelEs: '${fav.name} por KO/TKO',
      labelPt: '${fav.name} por KO/TKO',
      labelEn: '${fav.name} by KO/TKO',
      reasonEs: 'Suma ${fav.koWins} nocauts y el combate proyecta ${koProb.round()}% por golpes.',
      reasonPt: 'Soma ${fav.koWins} nocautes e o duelo projeta ${koProb.round()}% via golpes.',
      reasonEn: 'Holds ${fav.koWins} knockouts with ${koProb.round()}% projected KO path.',
    ),
    _MethodCandidate(
      key: 'sub',
      odds: favMetrics.subOdds,
      weight: fav.subWins.toDouble(),
      probPct: (favProb * (subProb / 100.0)).round().clamp(12, 54),
      labelEs: '${fav.name} por Sumisión',
      labelPt: '${fav.name} por Finalização',
      labelEn: '${fav.name} by Submission',
      reasonEs: 'Tiene ${fav.subWins} sumisiones (${favMetrics.tdAvg.toStringAsFixed(1)} derribos/15m).',
      reasonPt: 'Tem ${fav.subWins} finalizações (${favMetrics.tdAvg.toStringAsFixed(1)} quedas/15m).',
      reasonEn: 'Owns ${fav.subWins} submissions (${favMetrics.tdAvg.toStringAsFixed(1)} TD/15m).',
    ),
    _MethodCandidate(
      key: 'dec',
      odds: favMetrics.decOdds,
      weight: fav.decWins.toDouble() + (overIsSafer ? 2.0 : 0.0),
      probPct: (favProb * (decProb / 100.0)).round().clamp(16, 56),
      labelEs: '${fav.name} por Decisión',
      labelPt: '${fav.name} por Decisão',
      labelEn: '${fav.name} by Decision',
      reasonEs: '${fav.decWins} victorias en tarjetas y probabilidad de ${overProb.round()}% de superar ${ou}R.',
      reasonPt: '${fav.decWins} vitórias por decisão e ${overProb.round()}% de passar de ${ou}R.',
      reasonEn: '${fav.decWins} decision wins with ${overProb.round()}% Over ${ou}R probability.',
    ),
  ];

  methodCandidates.sort((x, y) => y.weight.compareTo(x.weight));
  final bestPlusMethod = methodCandidates.firstWhere(
    (c) => c.odds >= 115 && c.odds <= 550,
    orElse: () => methodCandidates.firstWhere(
      (c) => c.odds >= 105,
      orElse: () => methodCandidates.first,
    ),
  );

  final RecommendedPlay riskyPlay;
  if (dogEdge >= 4.0 && dogMetrics.americanOdds >= 120 && 'risk_dog_${dog.id}' != safePlay.id) {
    riskyPlay = RecommendedPlay(
      id: 'risk_dog_${dog.id}',
      isSafe: false,
      labelEs: 'Sorpresa: ${dog.name} gana',
      labelPt: 'Zebra de valor: ${dog.name}',
      labelEn: 'Value Dog: ${dog.name} ML',
      reasonEs: 'Valor de +${dogEdge.toStringAsFixed(1)}% frente al mercado (${dogMetrics.slpm.toStringAsFixed(2)} SLpM).',
      reasonPt: 'Valor de +${dogEdge.toStringAsFixed(1)}% vs mercado (${dogMetrics.slpm.toStringAsFixed(2)} SLpM).',
      reasonEn: '+${dogEdge.toStringAsFixed(1)}% model edge over market (${dogMetrics.slpm.toStringAsFixed(2)} SLpM).',
      americanOdds: dogMetrics.americanOdds,
      confidencePct: dogProb.round(),
    );
  } else if (bestPlusMethod.odds >= 110) {
    riskyPlay = RecommendedPlay(
      id: 'risk_${bestPlusMethod.key}_${fav.id}',
      isSafe: false,
      labelEs: bestPlusMethod.labelEs,
      labelPt: bestPlusMethod.labelPt,
      labelEn: bestPlusMethod.labelEn,
      reasonEs: bestPlusMethod.reasonEs,
      reasonPt: bestPlusMethod.reasonPt,
      reasonEn: bestPlusMethod.reasonEn,
      americanOdds: bestPlusMethod.odds,
      confidencePct: bestPlusMethod.probPct,
    );
  } else {
    final riskOver = !overIsSafer;
    final pct = riskyRoundsProb.round();
    riskyPlay = RecommendedPlay(
      id: riskOver ? 'risk_over_$ou' : 'risk_under_$ou',
      isSafe: false,
      labelEs: riskOver ? 'Más de ${ou}R' : 'Menos de ${ou}R',
      labelPt: riskOver ? 'Mais de ${ou}R' : 'Menos de ${ou}R',
      labelEn: riskOver ? 'Over ${ou}R' : 'Under ${ou}R',
      reasonEs: riskOver
          ? 'Pelea puede extenderse a decisión con cuota atractiva ($pct%).'
          : 'Ambos promedian ${avgFinish.round()}% de finalización antes de ${ou}R ($pct%).',
      reasonPt: riskOver
          ? 'Luta pode ir para a decisão com odd atrativa ($pct%).'
          : 'Ambos têm ${avgFinish.round()}% de finalizações antes de ${ou}R ($pct%).',
      reasonEn: riskOver
          ? 'Durable chin profile offers plus-money upside past ${ou}R ($pct%).'
          : '${avgFinish.round()}% combined finish rate creates early stoppage upside ($pct%).',
      americanOdds: riskyRoundsOdds,
      confidencePct: pct,
    );
  }

  return BoutAnalysis(
    impliedProbA: normImpA,
    impliedProbB: normImpB,
    modelProbA: modelProbA,
    modelProbB: modelProbB,
    edgeA: edgeA,
    edgeB: edgeB,
    valuePickFighterId: valuePickFighterId,
    koProb: koProb,
    subProb: subProb,
    decProb: decProb,
    overProb: overProb,
    underProb: underProb,
    safePlay: safePlay,
    riskyPlay: riskyPlay,
  );
}

class _MethodCandidate {
  final String key;
  final int odds;
  final double weight;
  final int probPct;
  final String labelEs;
  final String labelPt;
  final String labelEn;
  final String reasonEs;
  final String reasonPt;
  final String reasonEn;

  const _MethodCandidate({
    required this.key,
    required this.odds,
    required this.weight,
    required this.probPct,
    required this.labelEs,
    required this.labelPt,
    required this.labelEn,
    required this.reasonEs,
    required this.reasonPt,
    required this.reasonEn,
  });
}

ParlaySummary calculateParlay(List<BettingSlipSelection> picks, double stake) {
  if (picks.isEmpty) {
    return ParlaySummary(
      decimalOdds: 1.0,
      equivalentAmericanOdds: 100,
      payout: stake,
      profit: 0.0,
    );
  }

  var combinedDec = 1.0;
  for (final p in picks) {
    combinedDec *= americanToDecimal(p.americanOdds);
  }

  final int eqAmerican;
  if (combinedDec >= 2.0) {
    eqAmerican = ((combinedDec - 1.0) * 100.0).round();
  } else {
    eqAmerican = (-100.0 / (combinedDec - 1.0)).round();
  }

  final payout = stake * combinedDec;
  return ParlaySummary(
    decimalOdds: combinedDec,
    equivalentAmericanOdds: eqAmerican,
    payout: payout,
    profit: payout - stake,
  );
}
